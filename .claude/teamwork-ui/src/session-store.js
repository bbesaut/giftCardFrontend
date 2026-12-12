'use strict';
// Disk persistence for sessions: one metadata JSON file plus one append-only
// JSONL event log per session, so a page reload or a server restart replays
// the whole conversation. Local, gitignored, never leaves the machine.
const fs = require('fs');
const path = require('path');

const SESSION_ID = /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i;

// On Windows, renaming over a file fails with EPERM/EBUSY/EACCES while
// another process holds it open for a moment (antivirus scanning the file
// just written, a concurrent reader). Transient: retry briefly.
const TRANSIENT_FS_ERRORS = new Set(['EPERM', 'EBUSY', 'EACCES']);
const RENAME_ATTEMPTS = 5;

function sleepSync(ms) {
  Atomics.wait(new Int32Array(new SharedArrayBuffer(4)), 0, 0, ms);
}

class SessionStore {
  constructor(dataDir, fsImpl = fs) {
    this.fs = fsImpl;
    this.dir = path.join(dataDir, 'sessions');
    this.fs.mkdirSync(this.dir, { recursive: true });
    this.tmpCounter = 0;
  }

  // Ids reach this class from URLs: never build a path from anything else.
  pathFor(id, suffix) {
    if (!SESSION_ID.test(id)) throw new Error(`Invalid session id: ${id}`);
    return path.join(this.dir, `${id}${suffix}`);
  }

  // Write-then-rename so a reader never sees a half-written file. If the
  // rename keeps being refused, fall back to writing in place: slightly less
  // atomic, but metadata is small and a lost update beats a failed request.
  saveMeta(meta) {
    const file = this.pathFor(meta.id, '.json');
    const content = JSON.stringify(meta, null, 2);
    const tmp = `${file}.${process.pid}.${++this.tmpCounter}.tmp`;
    this.fs.writeFileSync(tmp, content);
    for (let attempt = 1; attempt <= RENAME_ATTEMPTS; attempt += 1) {
      try {
        this.fs.renameSync(tmp, file);
        return;
      } catch (error) {
        if (!TRANSIENT_FS_ERRORS.has(error.code)) {
          this.safeUnlink(tmp);
          throw error;
        }
        if (attempt < RENAME_ATTEMPTS) sleepSync(15 * attempt);
      }
    }
    this.safeUnlink(tmp);
    this.fs.writeFileSync(file, content);
  }

  safeUnlink(file) {
    try {
      this.fs.unlinkSync(file);
    } catch {
      // already gone or still locked: a stray .tmp is harmless (never listed)
    }
  }

  appendEvent(id, event) {
    this.fs.appendFileSync(this.pathFor(id, '.events.jsonl'), `${JSON.stringify(event)}\n`);
  }

  loadEvents(id) {
    let raw;
    try {
      raw = this.fs.readFileSync(this.pathFor(id, '.events.jsonl'), 'utf8');
    } catch {
      return [];
    }
    const events = [];
    for (const line of raw.split('\n')) {
      if (!line.trim()) continue;
      try {
        events.push(JSON.parse(line));
      } catch {
        // a torn last line after a crash: skip it, keep the rest
      }
    }
    return events;
  }

  listMeta() {
    const metas = [];
    for (const name of this.fs.readdirSync(this.dir)) {
      if (!name.endsWith('.json')) continue;
      try {
        metas.push(JSON.parse(this.fs.readFileSync(path.join(this.dir, name), 'utf8')));
      } catch {
        // unreadable metadata: ignore that session rather than fail the list
      }
    }
    return metas;
  }
}

module.exports = { SessionStore, SESSION_ID };
