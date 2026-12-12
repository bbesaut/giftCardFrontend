'use strict';
// Exercises the real HTTP layer on an ephemeral port, with a fake Claude process.
const test = require('node:test');
const assert = require('node:assert/strict');
const http = require('http');
const path = require('path');
const { createHttpApp } = require('../src/http-app');
const { SessionManager } = require('../src/session-manager');
const { SessionStore } = require('../src/session-store');
const { PERSONAS, tempDir, processFactory } = require('./helpers');

async function startApp() {
  const factory = processFactory();
  const manager = new SessionManager({
    store: new SessionStore(tempDir()),
    loadPersonas: () => PERSONAS,
    createProcess: factory.create,
    permissionModes: ['default', 'acceptEdits', 'plan'],
  });
  const server = http.createServer();
  await new Promise((resolve) => server.listen(0, '127.0.0.1', resolve));
  const { port } = server.address();
  const repo = tempDir();
  server.on('request', createHttpApp({ manager, publicDir: path.join(__dirname, '..', 'public'), port, defaultCwd: repo }));
  const base = `http://127.0.0.1:${port}`;
  const post = (p, body, headers = {}) =>
    fetch(`${base}${p}`, { method: 'POST', headers: { 'Content-Type': 'application/json', ...headers }, body: JSON.stringify(body) });
  return { server, base, post, factory, repo };
}

test('serves the page with security headers and only known assets', async (t) => {
  const { server, base } = await startApp();
  t.after(() => server.close());
  const page = await fetch(`${base}/`);
  assert.equal(page.status, 200);
  assert.match(page.headers.get('content-security-policy'), /default-src 'self'/);
  assert.equal((await fetch(`${base}/assets/app.js`)).status, 200);
  assert.equal((await fetch(`${base}/assets/..%2Fserver.js`)).status, 404);
  assert.equal((await fetch(`${base}/assets/nope.js`)).status, 404);
});

test('creates a session, sends the first prompt and posts follow-ups', async (t) => {
  const { server, post, factory, repo } = await startApp();
  t.after(() => server.close());
  const created = await post('/api/sessions', { cwd: repo, prompt: '/teamwork Ledger' });
  assert.equal(created.status, 201);
  const { id, url } = await created.json();
  assert.equal(url, `/s/${id}`);
  assert.deepEqual(factory.created[0].sent, [{ type: 'user', text: '/teamwork Ledger' }]);

  assert.equal((await post(`/api/sessions/${id}/messages`, { text: 'next' })).status, 202);
  assert.equal((await post(`/api/sessions/${id}/messages`, { text: '' })).status, 400);
  assert.equal((await post(`/api/sessions/${id}/permissions/none`, { decision: 'allow' })).status, 409);
  assert.equal((await post('/api/sessions/00000000-0000-0000-0000-000000000000/messages', { text: 'x' })).status, 404);
});

test('rejects cross-origin writes and non-JSON bodies', async (t) => {
  const { server, base, post } = await startApp();
  t.after(() => server.close());
  assert.equal((await post('/api/sessions', {}, { Origin: 'https://evil.example' })).status, 403);
  const form = await fetch(`${base}/api/sessions`, { method: 'POST', headers: { 'Content-Type': 'text/plain' }, body: '{}' });
  assert.equal(form.status, 403);
});

test('streams replayed events then live events over SSE', async (t) => {
  const { server, base, post, factory, repo } = await startApp();
  t.after(() => server.close());
  const { id } = await (await post('/api/sessions', { cwd: repo, prompt: 'hello' })).json();

  const controller = new AbortController();
  t.after(() => controller.abort());
  const res = await fetch(`${base}/api/sessions/${id}/events`, { signal: controller.signal });
  assert.match(res.headers.get('content-type'), /text\/event-stream/);
  const reader = res.body.getReader();
  const decoder = new TextDecoder();
  let buffer = '';
  const readUntil = async (predicate) => {
    while (!predicate(buffer)) {
      const { value, done } = await reader.read();
      if (done) break;
      buffer += decoder.decode(value);
    }
    return buffer;
  };

  await readUntil((b) => b.includes('"kind":"user"'));
  assert.match(buffer, /"kind":"hello"/);
  factory.created[0].push({ type: 'assistant', message: { content: [{ type: 'text', text: 'live reply' }] } });
  await readUntil((b) => b.includes('live reply'));
  assert.match(buffer, /id: \d+\ndata: .*live reply/);
});
