'use strict';
const test = require('node:test');
const assert = require('node:assert/strict');
const { EventEmitter } = require('events');
const { PassThrough } = require('stream');
const { ClaudeProcess, buildArgs, quoteArg } = require('../src/claude-process');

function fakeSpawn() {
  const calls = [];
  const spawn = (bin, args, options) => {
    const child = new EventEmitter();
    child.stdin = new PassThrough();
    child.stdout = new PassThrough();
    child.stderr = new PassThrough();
    child.pid = 1234;
    child.written = '';
    child.stdin.on('data', (d) => (child.written += d));
    child.kill = () => {};
    calls.push({ bin, args, options, child });
    return child;
  };
  return { spawn, calls };
}

test('buildArgs starts a new session or resumes an existing one', () => {
  const fresh = buildArgs({ sessionId: 'id-1', resume: false, permissionMode: 'default', systemPromptFile: '/p.md' });
  assert.ok(fresh.includes('--session-id'));
  assert.ok(!fresh.includes('--resume'));
  assert.ok(fresh.includes('--forward-subagent-text'));
  assert.deepEqual(fresh.slice(-2), ['--append-system-prompt-file', '/p.md']);

  const resumed = buildArgs({ sessionId: 'id-1', resume: true, permissionMode: 'plan' });
  assert.equal(resumed[resumed.indexOf('--resume') + 1], 'id-1');
  assert.equal(resumed[resumed.indexOf('--permission-mode') + 1], 'plan');
  assert.ok(!resumed.includes('--bare'));
});

test('quoteArg quotes paths with spaces and refuses embedded quotes', () => {
  assert.equal(quoteArg('--verbose'), '--verbose');
  assert.equal(quoteArg('C:\\My Repo\\p.md'), '"C:\\My Repo\\p.md"');
  assert.throws(() => quoteArg('a"b'));
});

test('parses stdout line by line, across chunk boundaries', () => {
  const { spawn, calls } = fakeSpawn();
  const proc = new ClaudeProcess({ bin: 'claude', cwd: '/r', args: ['-p'], env: {}, spawn });
  const events = [];
  const stderr = [];
  proc.on('event', (e) => events.push(e));
  proc.on('stderr', (s) => stderr.push(s));
  const { child } = calls[0];
  child.stdout.write('{"type":"a"}\n{"ty');
  child.stdout.write('pe":"b"}\nnot json\n\n');
  assert.deepEqual(events, [{ type: 'a' }, { type: 'b' }]);
  assert.deepEqual(stderr, ['not json\n']);
  assert.equal(calls[0].options.shell, true);
  assert.equal(calls[0].options.cwd, '/r');
});

test('writes user messages and control messages as JSON lines', () => {
  const { spawn, calls } = fakeSpawn();
  const proc = new ClaudeProcess({ bin: 'claude', cwd: '/r', args: [], env: {}, spawn });
  proc.sendUserMessage('hello');
  proc.sendControlResponse('req-1', { behavior: 'allow' });
  proc.interrupt();
  proc.setPermissionMode('plan');
  const lines = calls[0].child.written.trim().split('\n').map((l) => JSON.parse(l));
  assert.deepEqual(lines[0].message, { role: 'user', content: 'hello' });
  assert.deepEqual(lines[1], { type: 'control_response', response: { subtype: 'success', request_id: 'req-1', response: { behavior: 'allow' } } });
  assert.equal(lines[2].request.subtype, 'interrupt');
  assert.deepEqual(lines[3].request, { subtype: 'set_permission_mode', mode: 'plan' });
});

test('reports exit once and refuses writes afterwards', () => {
  const { spawn, calls } = fakeSpawn();
  const proc = new ClaudeProcess({ bin: 'claude', cwd: '/r', args: [], env: {}, spawn });
  const exits = [];
  proc.on('exit', (e) => exits.push(e));
  calls[0].child.emit('exit', 1);
  calls[0].child.emit('error', new Error('late'));
  assert.deepEqual(exits, [{ code: 1, error: null }]);
  assert.equal(proc.sendUserMessage('x'), false);
});
