'use strict';
const test = require('node:test');
const assert = require('node:assert/strict');
const { Session, SessionError } = require('../src/session');
const { SessionStore } = require('../src/session-store');
const { PERSONAS, tempDir, processFactory } = require('./helpers');

const ID = '11111111-2222-3333-4444-555555555555';
const MODES = ['default', 'acceptEdits', 'plan'];

function makeSession({ store = new SessionStore(tempDir()), started = false } = {}) {
  const factory = processFactory();
  const meta = { id: ID, title: 'T', cwd: '/repo', permissionMode: 'default', started, createdAt: 1, updatedAt: 1 };
  store.saveMeta(meta);
  const session = new Session({ meta, store, personaSet: PERSONAS, createProcess: factory.create, permissionModes: MODES });
  const seen = [];
  session.subscribe((e) => seen.push(e));
  return { session, factory, store, seen };
}

const permissionRequest = {
  type: 'control_request',
  request_id: 'req-1',
  request: { subtype: 'can_use_tool', tool_name: 'Bash', input: { command: 'ls' }, permission_suggestions: [{ type: 'addRules' }] },
};
const questionRequest = {
  type: 'control_request',
  request_id: 'q-1',
  request: { subtype: 'can_use_tool', tool_name: 'AskUserQuestion', input: { questions: [{ question: 'Color?', options: [] }] } },
};

test('first message starts a new process, later restarts resume it', () => {
  const { session, factory } = makeSession();
  session.sendMessage('hi');
  assert.equal(factory.created[0].options.resume, false);
  assert.deepEqual(factory.created[0].sent, [{ type: 'user', text: 'hi' }]);
  assert.equal(session.status, 'working');
  assert.equal(session.meta.started, true);

  factory.created[0].exit(0);
  assert.equal(session.status, 'offline');
  session.sendMessage('again');
  assert.equal(factory.created[1].options.resume, true);
});

test('rejects empty messages', () => {
  const { session } = makeSession();
  assert.throws(() => session.sendMessage('   '), SessionError);
});

test('persists events with sequence numbers but not streaming fragments', () => {
  const { session, factory, store, seen } = makeSession();
  session.sendMessage('hi');
  const proc = factory.created[0];
  proc.push({ type: 'stream_event', event: { type: 'content_block_delta', delta: { type: 'text_delta', text: 'x' } } });
  proc.push({ type: 'assistant', message: { content: [{ type: 'text', text: 'x' }] } });
  proc.push({ type: 'result', stop_reason: 'end_turn' });

  assert.ok(seen.some((e) => e.kind === 'draft_delta' && e.seq === undefined));
  const stored = store.loadEvents(ID).map((e) => e.kind);
  assert.deepEqual(stored, ['user', 'status', 'message', 'turn_end', 'status']);
  assert.equal(session.status, 'idle');
  assert.deepEqual(session.replay(2).map((e) => e.kind), ['message', 'turn_end', 'status']);
});

test('stays working until every queued message has had its turn', () => {
  const { session, factory } = makeSession();
  session.sendMessage('first');
  session.sendMessage('second, sent while busy');
  factory.created[0].push({ type: 'result', stop_reason: 'end_turn' });
  assert.equal(session.status, 'working');
  factory.created[0].push({ type: 'result', stop_reason: 'end_turn' });
  assert.equal(session.status, 'idle');
});

test('allow, always and deny send the matching control response', () => {
  const { session, factory } = makeSession();
  session.sendMessage('go');
  const proc = factory.created[0];

  proc.push(permissionRequest);
  session.resolvePermission('req-1', 'always');
  assert.deepEqual(proc.sent.at(-1).response, {
    behavior: 'allow',
    updatedInput: { command: 'ls' },
    updatedPermissions: [{ type: 'addRules' }],
  });

  proc.push({ ...permissionRequest, request_id: 'req-2' });
  session.resolvePermission('req-2', 'deny', 'too risky');
  assert.deepEqual(proc.sent.at(-1).response, { behavior: 'deny', message: 'The user denied this action: too risky' });

  assert.throws(() => session.resolvePermission('req-2', 'allow'), (e) => e.status === 409);
  assert.throws(() => session.resolvePermission('req-x', 'maybe'), (e) => e.status === 400);
});

test('answers a question with the original input plus answers', () => {
  const { session, factory, seen } = makeSession();
  session.sendMessage('go');
  const proc = factory.created[0];
  proc.push(questionRequest);

  assert.throws(() => session.answerQuestion('q-1', { 'Color?': ' ' }), (e) => e.status === 400);
  session.answerQuestion('q-1', { 'Color?': 'Blue' });
  assert.deepEqual(proc.sent.at(-1).response, {
    behavior: 'allow',
    updatedInput: { questions: [{ question: 'Color?', options: [] }], answers: { 'Color?': 'Blue' } },
  });
  assert.deepEqual(seen.at(-1), { ...seen.at(-1), kind: 'request_resolved', outcome: 'answered' });
});

test('pending requests expire when the process exits, and on reload', () => {
  const store = new SessionStore(tempDir());
  const { session, factory } = makeSession({ store });
  session.sendMessage('go');
  factory.created[0].push(permissionRequest);
  factory.created[0].exit(1);
  const kinds = store.loadEvents(ID).map((e) => `${e.kind}:${e.outcome || ''}`);
  assert.ok(kinds.includes('request_resolved:expired'));
  assert.ok(store.loadEvents(ID).some((e) => e.kind === 'error'));

  // a log that ends with an open request (crash) is closed on reload
  store.appendEvent(ID, { kind: 'question', requestId: 'q-9', seq: 99 });
  const reloaded = makeSession({ store, started: true }).session;
  assert.ok(reloaded.events.some((e) => e.kind === 'request_resolved' && e.requestId === 'q-9'));
});

test('interrupt only while working; permission mode is validated and forwarded', () => {
  const { session, factory } = makeSession();
  assert.throws(() => session.interrupt(), (e) => e.status === 409);
  session.sendMessage('go');
  session.interrupt();
  assert.deepEqual(factory.created[0].sent.at(-1), { type: 'interrupt' });

  session.setPermissionMode('plan');
  assert.deepEqual(factory.created[0].sent.at(-1), { type: 'mode', mode: 'plan' });
  assert.throws(() => session.setPermissionMode('bypassPermissions'), (e) => e.status === 400);
});

test('pauses an idle process once no page is open, and resumes on the next message', async () => {
  const factory = processFactory();
  const store = new SessionStore(tempDir());
  const meta = { id: ID, title: 'T', cwd: '/repo', permissionMode: 'default', started: false, createdAt: 1, updatedAt: 1 };
  const session = new Session({ meta, store, personaSet: PERSONAS, createProcess: factory.create, permissionModes: MODES, idleTimeoutMs: 20 });
  const wait = (ms) => new Promise((resolve) => setTimeout(resolve, ms));

  const unsubscribe = session.subscribe(() => {});
  session.sendMessage('hi');
  factory.created[0].push({ type: 'result', stop_reason: 'end_turn' });
  await wait(40);
  assert.equal(factory.created[0].stopped, false, 'a page is open: keep it');

  unsubscribe();
  session.sendMessage('long task');
  await wait(40);
  assert.equal(factory.created[0].stopped, false, 'a turn is running: never interrupt it');

  factory.created[0].push({ type: 'result', stop_reason: 'end_turn' });
  await wait(40);
  assert.equal(factory.created[0].stopped, true);
  assert.ok(session.events.some((e) => e.kind === 'notice'));

  factory.created[0].exit(0);
  assert.equal(session.isActive(), false);
  session.sendMessage('back');
  assert.equal(factory.created[1].options.resume, true);
});

test('a failing metadata save never fails the user message', () => {
  const store = new SessionStore(tempDir());
  const { session, factory } = makeSession({ store });
  store.saveMeta = () => {
    throw Object.assign(new Error('EPERM: rename refused'), { code: 'EPERM' });
  };
  const originalWrite = process.stderr.write;
  process.stderr.write = () => true;
  try {
    session.sendMessage('hi');
  } finally {
    process.stderr.write = originalWrite;
  }
  assert.deepEqual(factory.created[0].sent, [{ type: 'user', text: 'hi' }]);
  assert.equal(session.status, 'working');
});

test('close stops the running process', () => {
  const { session, factory } = makeSession();
  session.sendMessage('go');
  session.close();
  assert.equal(factory.created[0].stopped, true);
});
