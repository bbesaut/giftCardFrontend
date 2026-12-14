// Teamwork UI client: renders one session's event stream and sends the
// user's messages and decisions back. Plain DOM, no framework.
// Every piece of untrusted text reaches the DOM either through textContent
// or through TeamworkMarkdown.renderMarkdown, which escapes everything.
(() => {
  'use strict';

  const { renderMarkdown } = window.TeamworkMarkdown;
  const { Attention } = window.TeamworkAttention;
  const $ = (id) => document.getElementById(id);
  const MODE_LABELS = { default: 'Ask before acting', acceptEdits: 'Auto-accept edits', plan: 'Plan only' };

  // ---------- small helpers ----------

  function el(tag, options = {}, ...children) {
    const node = document.createElement(tag);
    if (options.className) node.className = options.className;
    if (options.text !== undefined) node.textContent = options.text;
    if (options.html !== undefined) node.innerHTML = options.html;
    for (const [key, value] of Object.entries(options.attrs || {})) node.setAttribute(key, value);
    for (const [key, value] of Object.entries(options.data || {})) node.dataset[key] = value;
    for (const [type, handler] of Object.entries(options.on || {})) node.addEventListener(type, handler);
    if (options.color) node.style.setProperty('--c', options.color);
    for (const child of children.flat()) {
      if (child === null || child === undefined || child === false) continue;
      node.append(child instanceof Node ? child : document.createTextNode(String(child)));
    }
    return node;
  }

  async function request(method, path, body) {
    const res = await fetch(path, {
      method,
      headers: body === undefined ? {} : { 'Content-Type': 'application/json' },
      body: body === undefined ? undefined : JSON.stringify(body),
    });
    const payload = await res.json().catch(() => ({}));
    if (!res.ok) throw new Error(payload.error || `HTTP ${res.status}`);
    return payload;
  }
  const api = {
    get: (path) => request('GET', path),
    post: (path, body = {}) => request('POST', path, body),
  };

  function relativeTime(ts) {
    const seconds = Math.round((Date.now() - ts) / 1000);
    if (seconds < 60) return 'just now';
    if (seconds < 3600) return `${Math.floor(seconds / 60)} min ago`;
    if (seconds < 86400) return `${Math.floor(seconds / 3600)} h ago`;
    return new Date(ts).toLocaleDateString();
  }

  function basename(dir) {
    return String(dir || '').replace(/[\\/]+$/, '').split(/[\\/]/).pop();
  }

  function prettyJson(value, max = 6000) {
    const text = typeof value === 'string' ? value : JSON.stringify(value, null, 2);
    return text.length > max ? `${text.slice(0, max)}\n…` : text;
  }

  // ---------- routing ----------

  const route = location.pathname.match(/^\/s\/([0-9a-f-]+)$/i);
  const currentSessionId = route ? route[1] : null;

  // ---------- sidebar ----------

  async function refreshSessions() {
    let sessions;
    try {
      ({ sessions } = await api.get('/api/sessions'));
    } catch {
      return;
    }
    const list = $('session-list');
    list.replaceChildren(
      ...sessions.map((s) =>
        el(
          'a',
          { className: `session-link${s.id === currentSessionId ? ' active' : ''}`, attrs: { href: `/s/${s.id}`, title: s.cwd } },
          el('div', { className: 'title' }, el('span', { className: 'dot', data: { status: s.status } }), el('span', { text: s.title })),
          el('div', { className: 'meta', text: `${basename(s.cwd)} · ${relativeTime(s.updatedAt)}` })
        )
      )
    );
  }

  // ---------- start screen ----------

  async function openStart() {
    $('start-view').hidden = false;
    const cwdInput = $('start-cwd');
    try {
      const health = await api.get('/api/health');
      cwdInput.value = health.defaultCwd || '';
    } catch {
      // leave empty, user types it
    }
    const prompt = $('start-prompt');
    prompt.focus();
    prompt.setSelectionRange(prompt.value.length, prompt.value.length);

    $('start-form').addEventListener('submit', async (event) => {
      event.preventDefault();
      const error = $('start-error');
      error.hidden = true;
      try {
        const { url } = await api.post('/api/sessions', {
          cwd: cwdInput.value.trim(),
          prompt: prompt.value,
          permissionMode: $('start-mode').value,
        });
        location.assign(url);
      } catch (e) {
        error.textContent = e.message;
        error.hidden = false;
      }
    });
  }

  // ---------- chat screen ----------

  class ChatView {
    constructor(sessionId) {
      this.sessionId = sessionId;
      this.base = `/api/sessions/${sessionId}`;
      this.timeline = $('timeline');
      this.scroller = $('timeline-scroll');
      this.cwd = '';
      this.userPersona = { name: 'You', color: '#9ca3af' };
      this.attention = new Attention({ faviconHref: '/favicon.png', toggleButton: $('notify-toggle') });
      // Only events emitted after the page connected may alert: the history
      // replayed on load must stay silent.
      this.connectedAt = Date.now();
      this.workingSince = null;
      this.lastStatus = null;
      this.lastReplyText = '';
      this.reset();
      this.bindControls();
    }

    reset() {
      this.timeline.replaceChildren();
      this.agentRuns = new Map();
      this.tools = new Map();
      this.cards = new Map();
      this.draft = null;
      this.pendingRender = false;
    }

    bindControls() {
      const input = $('composer-input');
      const autosize = () => {
        input.style.height = 'auto';
        input.style.height = `${Math.min(input.scrollHeight, 240)}px`;
      };
      input.addEventListener('input', autosize);
      input.addEventListener('keydown', (event) => {
        if (event.key === 'Enter' && !event.shiftKey && !event.isComposing) {
          event.preventDefault();
          $('composer').requestSubmit();
        }
      });
      $('composer').addEventListener('submit', async (event) => {
        event.preventDefault();
        const text = input.value.trim();
        if (!text) return;
        $('send-button').disabled = true;
        try {
          await api.post(`${this.base}/messages`, { text });
          input.value = '';
          autosize();
          this.scrollToBottom();
        } catch (e) {
          this.showError(`Could not send: ${e.message}`);
        } finally {
          $('send-button').disabled = false;
          input.focus();
        }
      });
      $('stop-button').addEventListener('click', () => api.post(`${this.base}/interrupt`).catch((e) => this.showError(e.message)));
      $('mode-select').addEventListener('change', (event) =>
        api.post(`${this.base}/mode`, { mode: event.target.value }).catch((e) => this.showError(e.message))
      );
      this.scroller.addEventListener('scroll', () => {
        if (this.isNearBottom()) $('jump-button').hidden = true;
      });
      $('jump-button').addEventListener('click', () => this.scrollToBottom());
    }

    connect() {
      const source = new EventSource(`${this.base}/events`);
      source.onmessage = (message) => {
        const stick = this.isNearBottom();
        this.handle(JSON.parse(message.data));
        if (stick) this.scrollToBottom();
        else $('jump-button').hidden = false;
      };
      source.onerror = () => this.setStatus('offline');
    }

    // ----- scrolling and attention -----

    isNearBottom() {
      const s = this.scroller;
      return s.scrollHeight - s.scrollTop - s.clientHeight < 120;
    }

    scrollToBottom() {
      this.scroller.scrollTop = this.scroller.scrollHeight;
      $('jump-button').hidden = true;
    }

    // Decides whether an event deserves the user's attention, then lets
    // Attention pick the channels (notification, sound, blinking tab).
    alertIfNeeded(event) {
      if (event.kind === 'message' && event.lane === 'main') this.lastReplyText = event.text;
      if (event.kind === 'status') {
        const wasWorking = this.lastStatus === 'working';
        this.lastStatus = event.status;
        if (event.status === 'working' && !wasWorking) this.workingSince = event.ts || Date.now();
        if (!this.isLive(event) || !wasWorking || event.status !== 'idle') return;
        this.attention.signal({
          title: 'Claude is done',
          body: this.lastReplyText.replace(/[#*`>_-]+/g, ' ').trim() || 'Your turn.',
          workedMs: Date.now() - (this.workingSince || Date.now()),
        });
        return;
      }
      if (!this.isLive(event)) return;
      const workedMs = Date.now() - (this.workingSince || Date.now());
      if (event.kind === 'question') {
        const first = event.questions[0];
        this.attention.signal({ title: 'Question for you', body: first ? first.question : '', workedMs });
      } else if (event.kind === 'permission') {
        this.attention.signal({ title: 'Permission needed', body: `${event.toolName}: ${event.description || ''}`, workedMs });
      }
    }

    isLive(event) {
      return typeof event.ts === 'number' && event.ts >= this.connectedAt - 1000;
    }

    // ----- event dispatch -----

    handle(event) {
      this.alertIfNeeded(event);
      switch (event.kind) {
        case 'hello': return this.onHello(event);
        case 'user': return this.addUserMessage(event.text);
        case 'draft_start': return this.startDraft(event);
        case 'draft_delta': return this.appendDraft(event.text);
        case 'thinking': return this.setWorkingText('Thinking…');
        case 'message': return this.addMessage(event);
        case 'agent_call': return this.addAgentRun(event);
        case 'agent_status': return this.finishAgentRun(event.toolUseId, event.status === 'completed' ? 'done' : 'error');
        case 'agent_result': return this.onAgentResult(event);
        case 'tool_call': return this.addTool(event);
        case 'tool_result': return this.finishTool(event);
        case 'permission': return this.addPermission(event);
        case 'question': return this.addQuestion(event);
        case 'request_resolved': return this.resolveCard(event);
        case 'turn_end': return this.onTurnEnd(event);
        case 'status': return this.setStatus(event.status);
        case 'mode': return this.setMode(event.mode);
        case 'quota': return this.setQuota(event);
        case 'error': return this.showError(event.text);
        case 'notice': return this.timeline.append(el('div', { className: 'notice', text: event.text }));
        default: return undefined;
      }
    }

    onHello({ session, user, replayFrom }) {
      if (!replayFrom) this.reset();
      this.cwd = session.cwd;
      if (user) this.userPersona = user;
      this.attention.setBaseTitle(session.title);
      $('chat-title').textContent = session.title;
      $('chat-repo').textContent = session.cwd;
      this.setMode(session.permissionMode);
    }

    // ----- containers: agent messages nest inside their agent run -----

    containerFor(lane) {
      const run = lane && lane !== 'main' ? this.agentRuns.get(lane) : null;
      return run ? run.body : this.timeline;
    }

    md(text) {
      return el('div', { className: 'md', html: renderMarkdown(text, { cwd: this.cwd }) });
    }

    messageNode(speaker, contentNode, { isUser = false, after } = {}) {
      const previous = after === undefined ? null : after;
      const continues =
        previous && previous.classList.contains('msg') && previous.dataset.speaker === speaker.id && !isUser;
      const bubble = el('div', { className: 'bubble' }, contentNode);
      const name = el(
        'div',
        { className: 'name' },
        el('strong', { text: speaker.name }),
        speaker.role ? el('span', { className: 'role', text: speaker.role }) : null
      );
      const body = el('div', { className: 'msg-body' }, name, bubble);
      const avatar = isUser ? null : el('div', { className: 'avatar', text: speaker.emoji || '•' });
      return el(
        'div',
        { className: `msg${isUser ? ' user' : ''}${continues ? ' cont' : ''}`, color: speaker.color, data: { speaker: speaker.id } },
        avatar,
        body
      );
    }

    addUserMessage(text) {
      const speaker = { id: 'user', name: this.userPersona.name, color: this.userPersona.color };
      this.timeline.append(this.messageNode(speaker, this.md(text), { isUser: true }));
    }

    startDraft({ speaker }) {
      this.removeDraft();
      const content = el('div', { className: 'md' });
      const node = this.messageNode(speaker, content, { after: this.timeline.lastElementChild });
      node.querySelector('.bubble').classList.add('draft');
      this.timeline.append(node);
      this.draft = { node, content, text: '' };
      this.setWorkingText(`${speaker.name} is writing…`);
    }

    appendDraft(text) {
      if (!this.draft) return;
      this.draft.text += text;
      if (this.pendingRender) return;
      this.pendingRender = true;
      requestAnimationFrame(() => {
        this.pendingRender = false;
        if (this.draft) this.draft.content.innerHTML = renderMarkdown(this.draft.text, { cwd: this.cwd });
      });
    }

    removeDraft() {
      if (this.draft) this.draft.node.remove();
      this.draft = null;
    }

    addMessage({ speaker, lane, text, interrupted }) {
      const container = this.containerFor(lane);
      const replacing = lane === 'main' && this.draft;
      const anchor = replacing ? this.draft.node.previousElementSibling : container.lastElementChild;
      const content = this.md(text);
      if (interrupted) content.append(el('div', { className: 'note', text: '(interrupted)' }));
      const node = this.messageNode(speaker, content, { after: anchor });
      if (replacing) {
        this.draft.node.replaceWith(node);
        this.draft = null;
      } else {
        container.append(node);
      }
    }

    // ----- agent runs -----

    addAgentRun({ toolUseId, caller, agent, description, prompt, background }) {
      const state = el('span', { className: 'state', text: background ? 'running in background…' : 'running…' });
      const body = el('div', { className: 'agent-run-body' });
      const root = el(
        'section',
        { className: 'agent-run', color: agent.color, data: { state: 'running' } },
        el(
          'div',
          { className: 'agent-run-header' },
          el('span', { text: agent.emoji || '🤖' }),
          el('span', { className: 'who', text: agent.name }),
          el('span', { className: 'what', text: description, attrs: { title: description } }),
          state
        ),
        prompt
          ? el('details', { className: 'brief' }, el('summary', { text: `Brief from ${caller.name}` }), this.md(prompt))
          : null,
        body
      );
      this.containerFor(caller.lane).append(root);
      this.agentRuns.set(toolUseId, { root, body, state, agent, background });
      this.setWorkingText(`${agent.name} is working…`);
    }

    finishAgentRun(toolUseId, outcome) {
      const run = this.agentRuns.get(toolUseId);
      if (!run || run.root.dataset.state !== 'running') return;
      run.root.dataset.state = outcome;
      run.state.textContent = outcome === 'done' ? 'done ✓' : 'failed ✗';
    }

    onAgentResult({ toolUseId, agent, isError, text }) {
      const run = this.agentRuns.get(toolUseId);
      // The report normally already arrived as the agent's last message;
      // show it here only when nothing was streamed (e.g. after a replay).
      if (run && !run.body.querySelector('.msg') && text) {
        const speaker = { id: agent ? agent.id : 'agent', ...(agent || run.agent) };
        run.body.append(this.messageNode(speaker, this.md(text)));
      }
      this.finishAgentRun(toolUseId, isError ? 'error' : 'done');
    }

    // ----- tools -----

    addTool({ toolUseId, speaker, name, summary, input }) {
      const container = this.containerFor(speaker.lane);
      let group = container.lastElementChild;
      if (!group || !group.classList.contains('tools')) {
        group = el('div', { className: 'tools' });
        container.append(group);
      }
      const icon = el('span', { className: 'tool-icon', text: '⋯' });
      const details = el(
        'details',
        { className: 'tool', data: { state: 'running' } },
        el('summary', {}, icon, el('span', { className: 'tool-name', text: name }), el('span', { className: 'tool-summary', text: summary })),
        el('pre', { text: prettyJson(input) })
      );
      group.append(details);
      this.tools.set(toolUseId, { details, icon });
      this.setWorkingText(`${speaker.name}: ${name}…`);
    }

    finishTool({ toolUseId, isError, text }) {
      const tool = this.tools.get(toolUseId);
      if (!tool) return;
      tool.details.dataset.state = isError ? 'error' : 'ok';
      tool.icon.textContent = isError ? '✗' : '✓';
      if (text) tool.details.append(el('pre', { text }));
    }

    // ----- permission and question cards -----

    addPermission({ requestId, toolName, description, input }) {
      const preview = input.command || input.file_path || prettyJson(input);
      const note = el('input', { attrs: { placeholder: 'Optional reason if you deny…' } });
      const decide = (decision) => this.submit(requestId, `${this.base}/permissions/${requestId}`, { decision, note: note.value });
      const actions = el(
        'div',
        { className: 'card-actions' },
        el('button', { className: 'primary', text: 'Allow', on: { click: () => decide('allow') } }),
        el('button', { text: 'Always allow', on: { click: () => decide('always') } }),
        el('button', { className: 'danger', text: 'Deny', on: { click: () => decide('deny') } }),
        note
      );
      const root = el(
        'div',
        { className: 'card permission' },
        el('div', { className: 'card-title' }, '🔐', el('span', { text: `Permission needed · ${toolName}` })),
        description ? el('div', { text: description }) : null,
        el('pre', { text: preview }),
        actions
      );
      this.timeline.append(root);
      this.cards.set(requestId, { root, actions });
      this.setWorkingText('Waiting for your decision…');
    }

    addQuestion({ requestId, questions }) {
      const state = questions.map(() => ({ selected: new Set(), other: '' }));
      const blocks = questions.map((q, index) => {
        const other = el('input', { attrs: { placeholder: 'Other answer…' }, on: { input: (e) => (state[index].other = e.target.value) } });
        const options = (q.options || []).map((option) => {
          const button = el(
            'button',
            { className: 'q-option', attrs: { type: 'button' } },
            el('span', { text: option.label }),
            option.description ? el('small', { text: option.description }) : null
          );
          button.addEventListener('click', () => {
            const selected = state[index].selected;
            if (q.multiSelect) {
              if (selected.has(option.label)) selected.delete(option.label);
              else selected.add(option.label);
            } else {
              selected.clear();
              selected.add(option.label);
            }
            for (const sibling of button.parentElement.children) {
              sibling.classList.toggle('selected', selected.has(sibling.firstChild.textContent));
            }
          });
          return button;
        });
        return el(
          'div',
          { className: 'q-block' },
          q.header ? el('div', { className: 'q-header', text: q.header }) : null,
          el('div', { className: 'q-text', text: q.question }),
          el('div', { className: 'q-options' }, options),
          other
        );
      });
      const submit = () => {
        const answers = {};
        questions.forEach((q, index) => {
          const parts = [...state[index].selected];
          if (state[index].other.trim()) parts.push(state[index].other.trim());
          answers[q.question] = parts.join(', ');
        });
        this.submit(requestId, `${this.base}/questions/${requestId}`, { answers });
      };
      const actions = el('div', { className: 'card-actions' }, el('button', { className: 'primary', text: 'Send answer', on: { click: submit } }));
      const root = el('div', { className: 'card question' }, el('div', { className: 'card-title' }, '❓', el('span', { text: 'Question for you' })), blocks, actions);
      this.timeline.append(root);
      this.cards.set(requestId, { root, actions });
      this.setWorkingText('Waiting for your answer…');
    }

    async submit(requestId, path, body) {
      const card = this.cards.get(requestId);
      const buttons = card ? card.root.querySelectorAll('button') : [];
      buttons.forEach((b) => (b.disabled = true));
      try {
        await api.post(path, body);
      } catch (e) {
        buttons.forEach((b) => (b.disabled = false));
        this.showError(e.message);
      }
    }

    resolveCard({ requestId, outcome, answers }) {
      const card = this.cards.get(requestId);
      if (!card) return;
      const labels = { allow: 'Allowed', always: 'Always allowed', deny: 'Denied', answered: 'Answered', expired: 'Expired (session restarted)' };
      card.root.classList.add('resolved');
      card.root.querySelectorAll('button, input').forEach((node) => (node.disabled = true));
      const summary = answers ? `: ${Object.values(answers).join(' · ')}` : '';
      card.actions.replaceChildren(el('span', { className: `outcome ${outcome}`, text: `${labels[outcome] || outcome}${summary}` }));
    }

    // ----- turn, status, header -----

    onTurnEnd({ interrupted, isError }) {
      this.removeDraft();
      // Foreground agents always finish within their turn; background ones
      // may legitimately keep running, so leave those alone.
      for (const [toolUseId, run] of this.agentRuns) {
        if (!run.background) this.finishAgentRun(toolUseId, interrupted ? 'error' : 'done');
      }
      if (interrupted) this.timeline.append(el('div', { className: 'notice interrupted', text: '⏹ Interrupted' }));
      else if (isError) this.timeline.append(el('div', { className: 'notice interrupted', text: 'Turn ended with an error' }));
    }

    setStatus(status) {
      const pill = $('status-pill');
      pill.dataset.status = status;
      pill.textContent = status === 'working' ? 'working' : status === 'idle' ? 'ready' : 'offline';
      $('stop-button').hidden = status !== 'working';
      $('working-indicator').hidden = status !== 'working';
      if (status === 'working' && !$('working-text').textContent) this.setWorkingText('Working…');
      if (status !== 'working') $('working-text').textContent = '';
    }

    setWorkingText(text) {
      $('working-text').textContent = text;
    }

    setMode(mode) {
      if (mode && MODE_LABELS[mode]) $('mode-select').value = mode;
    }

    setQuota({ fiveHour, sevenDay }) {
      const paint = (id, window) => {
        const item = $(id);
        if (!window) return;
        const pct = Math.round(window.utilization * 100);
        const meter = item.querySelector('.meter');
        meter.firstElementChild.style.width = `${Math.min(pct, 100)}%`;
        meter.classList.toggle('high', pct >= 70 && pct < 90);
        meter.classList.toggle('full', pct >= 90);
        item.querySelector('.quota-value').textContent = `${pct}%`;
        item.title = window.resetsAt ? `Resets ${new Date(window.resetsAt * 1000).toLocaleString()}` : '';
      };
      paint('quota-5h', fiveHour);
      paint('quota-7d', sevenDay);
      $('quota').hidden = !fiveHour && !sevenDay;
    }

    showError(text) {
      this.timeline.append(el('div', { className: 'error-card', text }));
    }
  }

  // ---------- boot ----------

  refreshSessions();
  setInterval(refreshSessions, 8000);

  if (currentSessionId) {
    $('chat-view').hidden = false;
    const view = new ChatView(currentSessionId);
    view.connect();
    $('composer-input').focus();
  } else {
    openStart();
  }
})();
