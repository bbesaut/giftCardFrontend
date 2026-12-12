'use strict';
// A session = one conversation shown on one page (/s/<id>). It owns the
// Claude process (started lazily, resumed after a server restart), turns its
// raw events into UI events, keeps them in order with a sequence number,
// persists them, and fans them out to every open browser tab.
const { createEventMapper } = require('./event-mapper');

// Streaming fragments are only useful live: the final `message` event
// carries the full text, so these are never persisted or replayed.
const TRANSIENT_KINDS = new Set(['draft_start', 'draft_delta', 'thinking']);
const REQUEST_KINDS = new Set(['permission', 'question']);
const STDERR_TAIL_CHARS = 2000;

class Session {
  constructor({ meta, store, personaSet, createProcess, permissionModes, idleTimeoutMs = 0 }) {
    this.meta = meta;
    this.idleTimeoutMs = idleTimeoutMs;
    this.reapTimer = null;
    this.store = store;
    this.personaSet = personaSet;
    this.createProcess = createProcess;
    this.permissionModes = permissionModes;
    this.mapper = createEventMapper({ personaSet });
    this.process = null;
    this.status = 'offline';
    this.subscribers = new Set();
    this.pendingRequests = new Map();
    this.queuedTurns = 0;
    this.stderrTail = '';

    this.events = store.loadEvents(meta.id);
    this.seq = this.events.length ? this.events[this.events.length - 1].seq : 0;
    this.expireOrphanedRequests();
  }

  // Requests still open in the log belong to a process that no longer
  // exists (server restarted mid-question): close them so the page does not
  // show buttons that can never be answered.
  expireOrphanedRequests() {
    const open = new Set();
    for (const event of this.events) {
      if (REQUEST_KINDS.has(event.kind)) open.add(event.requestId);
      if (event.kind === 'request_resolved') open.delete(event.requestId);
    }
    for (const requestId of open) this.emit({ kind: 'request_resolved', requestId, outcome: 'expired' });
  }

  summary() {
    return { ...this.meta, status: this.status };
  }

  emit(event) {
    const stamped = { ...event, ts: Date.now() };
    if (!TRANSIENT_KINDS.has(event.kind)) {
      stamped.seq = ++this.seq;
      this.events.push(stamped);
      this.store.appendEvent(this.meta.id, stamped);
    }
    for (const subscriber of this.subscribers) subscriber(stamped);
  }

  setStatus(status) {
    if (this.status === status) return;
    this.status = status;
    this.emit({ kind: 'status', status });
    this.scheduleReap();
  }

  // True while something keeps this session alive: an open page or a process.
  isActive() {
    return this.subscribers.size > 0 || this.process !== null;
  }

  // Stops the Claude process after idleTimeoutMs with no page open and no
  // turn running. Never interrupts work in progress: a turn waiting on a
  // permission or a question counts as running and is left alone. The next
  // message resumes the session (--resume), so nothing is lost.
  scheduleReap() {
    clearTimeout(this.reapTimer);
    this.reapTimer = null;
    if (!this.idleTimeoutMs || !this.process || this.subscribers.size > 0 || this.status === 'working') return;
    this.reapTimer = setTimeout(() => {
      this.reapTimer = null;
      if (!this.process || this.subscribers.size > 0 || this.status === 'working') return;
      const delay =
        this.idleTimeoutMs >= 60000 ? `${Math.round(this.idleTimeoutMs / 60000)} min` : `${Math.round(this.idleTimeoutMs / 1000)} s`;
      this.emit({ kind: 'notice', text: `Claude Code was paused after ${delay} with no page open. Your next message resumes the session.` });
      this.process.stop();
    }, this.idleTimeoutMs);
    this.reapTimer.unref();
  }

  // Metadata (title, dates, resume flag) is bookkeeping: failing to save it
  // must never fail the user's action, which has already reached Claude.
  touch() {
    this.meta.updatedAt = Date.now();
    try {
      this.store.saveMeta(this.meta);
    } catch (error) {
      process.stderr.write(`teamwork-ui: could not save session ${this.meta.id} metadata: ${error.message}\n`);
    }
  }

  // Events after `afterSeq`, for a tab that (re)connects mid-conversation.
  replay(afterSeq = 0) {
    return this.events.filter((event) => event.seq > afterSeq);
  }

  subscribe(subscriber) {
    this.subscribers.add(subscriber);
    this.scheduleReap();
    return () => {
      this.subscribers.delete(subscriber);
      this.scheduleReap();
    };
  }

  ensureProcess() {
    if (this.process) return this.process;
    const proc = this.createProcess({
      sessionId: this.meta.id,
      cwd: this.meta.cwd,
      resume: this.meta.started,
      permissionMode: this.meta.permissionMode,
    });
    this.process = proc;
    this.stderrTail = '';
    proc.on('event', (raw) => this.onRawEvent(raw));
    proc.on('stderr', (chunk) => {
      this.stderrTail = (this.stderrTail + chunk).slice(-STDERR_TAIL_CHARS);
    });
    proc.on('exit', ({ code, error }) => this.onProcessExit(proc, code, error));
    if (!this.meta.started) {
      this.meta.started = true;
      this.touch();
    }
    return proc;
  }

  onRawEvent(raw) {
    for (const event of this.mapper.map(raw)) {
      if (REQUEST_KINDS.has(event.kind)) this.pendingRequests.set(event.requestId, event);
      if (event.kind === 'mode') this.meta.permissionMode = event.mode;
      this.emit(event);
      if (event.kind === 'turn_end') {
        // A message sent while Claude was busy is queued by Claude and
        // answered in its own turn: stay "working" until every one is done.
        this.queuedTurns = Math.max(0, this.queuedTurns - 1);
        if (this.queuedTurns === 0) this.setStatus('idle');
        this.touch();
      }
    }
  }

  onProcessExit(proc, code, error) {
    if (this.process !== proc) return;
    this.process = null;
    for (const requestId of this.pendingRequests.keys()) {
      this.emit({ kind: 'request_resolved', requestId, outcome: 'expired' });
    }
    this.pendingRequests.clear();
    this.queuedTurns = 0;
    if (error || (code !== 0 && code !== null)) {
      const detail = error || this.stderrTail.trim() || `exit code ${code}`;
      this.emit({ kind: 'error', text: `Claude Code stopped unexpectedly: ${detail}` });
    }
    this.setStatus('offline');
    clearTimeout(this.reapTimer);
    this.reapTimer = null;
  }

  sendMessage(text) {
    const message = String(text || '').trim();
    if (!message) throw new SessionError('Message is empty', 400);
    this.ensureProcess().sendUserMessage(message);
    this.queuedTurns += 1;
    this.emit({ kind: 'user', text: message });
    this.setStatus('working');
    this.touch();
  }

  takePendingRequest(requestId, expectedKind) {
    const request = this.pendingRequests.get(requestId);
    if (!request || request.kind !== expectedKind || !this.process) {
      throw new SessionError('This request is no longer pending', 409);
    }
    this.pendingRequests.delete(requestId);
    return request;
  }

  resolvePermission(requestId, decision, note) {
    if (!['allow', 'always', 'deny'].includes(decision)) throw new SessionError('Unknown decision', 400);
    const request = this.takePendingRequest(requestId, 'permission');
    if (decision === 'deny') {
      const reason = note && String(note).trim() ? `The user denied this action: ${String(note).trim()}` : 'The user denied this action.';
      this.process.sendControlResponse(requestId, { behavior: 'deny', message: reason });
    } else {
      const response = { behavior: 'allow', updatedInput: request.input };
      if (decision === 'always' && request.suggestions.length) response.updatedPermissions = request.suggestions;
      this.process.sendControlResponse(requestId, response);
    }
    this.emit({ kind: 'request_resolved', requestId, outcome: decision });
  }

  answerQuestion(requestId, answers) {
    const request = this.pendingRequests.get(requestId);
    if (!request || request.kind !== 'question') throw new SessionError('This request is no longer pending', 409);
    const cleaned = {};
    for (const question of request.questions) {
      const answer = answers && answers[question.question];
      if (typeof answer !== 'string' || !answer.trim()) throw new SessionError(`Missing answer for: ${question.question}`, 400);
      cleaned[question.question] = answer.trim();
    }
    this.takePendingRequest(requestId, 'question');
    this.process.sendControlResponse(requestId, { behavior: 'allow', updatedInput: { ...request.input, answers: cleaned } });
    this.emit({ kind: 'request_resolved', requestId, outcome: 'answered', answers: cleaned });
  }

  interrupt() {
    if (!this.process || this.status !== 'working') throw new SessionError('Nothing to stop', 409);
    this.process.interrupt();
  }

  setPermissionMode(mode) {
    if (!this.permissionModes.includes(mode)) throw new SessionError('Unknown permission mode', 400);
    this.meta.permissionMode = mode;
    this.touch();
    if (this.process) this.process.setPermissionMode(mode);
    else this.emit({ kind: 'mode', mode });
  }

  close() {
    clearTimeout(this.reapTimer);
    if (this.process) this.process.stop();
  }
}

class SessionError extends Error {
  constructor(message, status) {
    super(message);
    this.status = status;
  }
}

module.exports = { Session, SessionError };
