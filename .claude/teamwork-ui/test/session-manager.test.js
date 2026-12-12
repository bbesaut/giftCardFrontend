'use strict';
const test = require('node:test');
const assert = require('node:assert/strict');
const { SessionManager, deriveTitle } = require('../src/session-manager');
const { SessionStore } = require('../src/session-store');
const { PERSONAS, tempDir, processFactory } = require('./helpers');

function makeManager(store = new SessionStore(tempDir())) {
  return new SessionManager({
    store,
    loadPersonas: () => PERSONAS,
    createProcess: processFactory().create,
    permissionModes: ['default', 'acceptEdits', 'plan'],
  });
}

test('deriveTitle drops the slash command and markup', () => {
  assert.equal(deriveTitle('/teamwork Feature: Gift card ledger\nAs a user'), 'Feature: Gift card ledger');
  assert.equal(deriveTitle('/teamwork'), 'New session');
  assert.equal(deriveTitle('# Heading'), 'Heading');
  assert.equal(deriveTitle('x'.repeat(100)).length, 60);
});

test('creates a session in an existing directory only', () => {
  const manager = makeManager();
  const session = manager.create({ cwd: tempDir(), title: '/teamwork Ledger' });
  assert.equal(session.meta.title, 'Ledger');
  assert.equal(session.meta.permissionMode, 'default');
  assert.throws(() => manager.create({ cwd: '/definitely/not/here' }), (e) => e.status === 400);
  assert.throws(() => manager.create({ cwd: tempDir(), permissionMode: 'bypassPermissions' }), (e) => e.status === 400);
});

test('reloads sessions from disk and rejects malformed ids', () => {
  const store = new SessionStore(tempDir());
  const id = makeManager(store).create({ cwd: tempDir(), title: 'A' }).meta.id;
  const fresh = makeManager(store);
  assert.equal(fresh.get(id).meta.title, 'A');
  assert.equal(fresh.get('../../etc/passwd'), null);
  assert.equal(fresh.get('00000000-0000-0000-0000-000000000000'), null);
});

test('lists sessions most recent first with live status', () => {
  const manager = makeManager();
  const a = manager.create({ cwd: tempDir(), title: 'A' });
  const b = manager.create({ cwd: tempDir(), title: 'B' });
  b.meta.updatedAt = a.meta.updatedAt + 1000;
  b.sendMessage('hi');
  const list = manager.list();
  assert.deepEqual(list.map((s) => s.title), ['B', 'A']);
  assert.equal(list[0].status, 'working');
});
