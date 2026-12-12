'use strict';
// Owns every session the server knows about: creates new ones, reloads past
// ones from disk on demand, and hands out the right one per page. One server
// can serve sessions for any number of repos: each session carries its own
// working directory and loads that repo's personas.
const fs = require('fs');
const path = require('path');
const { randomUUID } = require('crypto');
const { Session, SessionError } = require('./session');
const { SESSION_ID } = require('./session-store');

const TITLE_MAX = 60;

function deriveTitle(text) {
  const firstLine = String(text || '')
    .replace(/^\s*\/[\w-]+\s*/, '')
    .split('\n')
    .map((line) => line.replace(/^[#>*\-\s]+/, '').trim())
    .find(Boolean);
  if (!firstLine) return 'New session';
  return firstLine.length > TITLE_MAX ? `${firstLine.slice(0, TITLE_MAX - 1)}…` : firstLine;
}

class SessionManager {
  constructor({ store, loadPersonas, createProcess, permissionModes, sessionIdleMs = 0 }) {
    this.sessionIdleMs = sessionIdleMs;
    this.store = store;
    this.loadPersonas = loadPersonas;
    this.createProcess = createProcess;
    this.permissionModes = permissionModes;
    this.sessions = new Map();
  }

  build(meta) {
    const session = new Session({
      meta,
      store: this.store,
      personaSet: this.loadPersonas(meta.cwd),
      createProcess: this.createProcess,
      permissionModes: this.permissionModes,
      idleTimeoutMs: this.sessionIdleMs,
    });
    this.sessions.set(meta.id, session);
    return session;
  }

  create({ cwd, title, permissionMode }) {
    const resolvedCwd = path.resolve(String(cwd || ''));
    let isDirectory = false;
    try {
      isDirectory = fs.statSync(resolvedCwd).isDirectory();
    } catch {
      // reported below
    }
    if (!isDirectory) throw new SessionError(`Not a directory: ${resolvedCwd}`, 400);
    const mode = permissionMode || 'default';
    if (!this.permissionModes.includes(mode)) throw new SessionError('Unknown permission mode', 400);

    const now = Date.now();
    const meta = {
      id: randomUUID(),
      title: deriveTitle(title),
      cwd: resolvedCwd,
      permissionMode: mode,
      started: false,
      createdAt: now,
      updatedAt: now,
    };
    this.store.saveMeta(meta);
    return this.build(meta);
  }

  get(id) {
    if (!SESSION_ID.test(String(id))) return null;
    if (this.sessions.has(id)) return this.sessions.get(id);
    const meta = this.store.listMeta().find((m) => m.id === id);
    return meta ? this.build(meta) : null;
  }

  list() {
    const byId = new Map(this.store.listMeta().map((meta) => [meta.id, { ...meta, status: 'offline' }]));
    for (const session of this.sessions.values()) byId.set(session.meta.id, session.summary());
    return [...byId.values()].sort((a, b) => b.updatedAt - a.updatedAt);
  }

  // True while any page is open or any Claude process is running.
  isActive() {
    return [...this.sessions.values()].some((session) => session.isActive());
  }

  closeAll() {
    for (const session of this.sessions.values()) session.close();
  }
}

module.exports = { SessionManager, deriveTitle };
