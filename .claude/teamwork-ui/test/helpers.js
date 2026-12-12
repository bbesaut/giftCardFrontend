'use strict';
// Shared test doubles: a fake Claude process and a throwaway data directory.
const fs = require('fs');
const os = require('os');
const path = require('path');
const { EventEmitter } = require('events');
const { buildPersonaSet } = require('../src/personas');

const PERSONAS = buildPersonaSet({
  orchestrator: { name: 'Chef', role: 'Orchestrator', emoji: '💼', color: '#ef4444' },
  user: { name: 'You', color: '#9ca3af' },
  agents: { lea: { name: 'Léa', role: 'Test planner', emoji: '🧪', color: '#ec4899' } },
});

class FakeProcess extends EventEmitter {
  constructor(options) {
    super();
    this.options = options;
    this.sent = [];
    this.stopped = false;
  }
  sendUserMessage(text) {
    this.sent.push({ type: 'user', text });
    return true;
  }
  sendControlResponse(requestId, response) {
    this.sent.push({ type: 'control_response', requestId, response });
    return true;
  }
  interrupt() {
    this.sent.push({ type: 'interrupt' });
    return true;
  }
  setPermissionMode(mode) {
    this.sent.push({ type: 'mode', mode });
    return true;
  }
  stop() {
    this.stopped = true;
  }
  // test side: simulate stdout events / exit
  push(raw) {
    this.emit('event', raw);
  }
  exit(code = 0, error = null) {
    this.emit('exit', { code, error });
  }
}

function tempDir() {
  return fs.mkdtempSync(path.join(os.tmpdir(), 'teamwork-ui-test-'));
}

function processFactory() {
  const created = [];
  const create = (options) => {
    const proc = new FakeProcess(options);
    created.push(proc);
    return proc;
  };
  return { create, created };
}

module.exports = { PERSONAS, FakeProcess, tempDir, processFactory };
