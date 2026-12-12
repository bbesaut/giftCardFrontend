'use strict';
const test = require('node:test');
const assert = require('node:assert/strict');
const fs = require('fs');
const path = require('path');
const { SessionStore } = require('../src/session-store');
const { tempDir } = require('./helpers');

const ID = '11111111-2222-3333-4444-555555555555';
const meta = (title) => ({ id: ID, title, cwd: '/r', createdAt: 1, updatedAt: 1 });

// Real fs, except renameSync fails with `code` for the first `failures` calls,
// the way Windows refuses a rename while an antivirus holds the file open.
function flakyFs(failures, code = 'EPERM') {
  let calls = 0;
  return {
    ...fs,
    renameSync(from, to) {
      calls += 1;
      if (calls <= failures) throw Object.assign(new Error(`${code}: rename refused`), { code });
      return fs.renameSync(from, to);
    },
  };
}

function strayTmpFiles(dataDir) {
  return fs.readdirSync(path.join(dataDir, 'sessions')).filter((name) => name.endsWith('.tmp'));
}

test('saves, lists and reloads metadata and events', () => {
  const store = new SessionStore(tempDir());
  store.saveMeta(meta('A'));
  store.saveMeta(meta('B'));
  store.appendEvent(ID, { kind: 'user', seq: 1 });
  assert.deepEqual(store.listMeta().map((m) => m.title), ['B']);
  assert.deepEqual(store.loadEvents(ID), [{ kind: 'user', seq: 1 }]);
});

test('retries a rename refused for a moment by Windows (EPERM)', () => {
  const dataDir = tempDir();
  const store = new SessionStore(dataDir, flakyFs(2));
  store.saveMeta(meta('saved after retries'));
  assert.equal(store.listMeta()[0].title, 'saved after retries');
  assert.deepEqual(strayTmpFiles(dataDir), []);
});

test('falls back to writing in place when the rename never succeeds', () => {
  const dataDir = tempDir();
  const store = new SessionStore(dataDir, flakyFs(Infinity, 'EBUSY'));
  store.saveMeta(meta('written in place'));
  assert.equal(store.listMeta()[0].title, 'written in place');
  assert.deepEqual(strayTmpFiles(dataDir), []);
});

test('does not retry a non-transient error', () => {
  const dataDir = tempDir();
  const store = new SessionStore(dataDir, flakyFs(1, 'ENOSPC'));
  assert.throws(() => store.saveMeta(meta('x')), /ENOSPC/);
  assert.deepEqual(strayTmpFiles(dataDir), []);
});

test('tolerates a torn last line and rejects ids that are not uuids', () => {
  const dataDir = tempDir();
  const store = new SessionStore(dataDir);
  store.appendEvent(ID, { kind: 'user', seq: 1 });
  fs.appendFileSync(path.join(dataDir, 'sessions', `${ID}.events.jsonl`), '{"kind":"mes');
  assert.equal(store.loadEvents(ID).length, 1);
  assert.throws(() => store.saveMeta({ id: '../evil' }), /Invalid session id/);
});
