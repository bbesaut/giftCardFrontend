'use strict';
// HTTP layer: a tiny router over node:http. JSON API under /api, live events
// over Server-Sent Events, and the static single-page UI. No framework on
// purpose: the surface is small and this keeps the tool dependency-free.
const fs = require('fs');
const path = require('path');
const { rejectReason, SECURITY_HEADERS } = require('./security');
const { SessionError } = require('./session');

const MAX_BODY_BYTES = 1024 * 1024;
const HEARTBEAT_MS = 25000;
const STATIC_TYPES = {
  '.html': 'text/html; charset=utf-8',
  '.js': 'text/javascript; charset=utf-8',
  '.css': 'text/css; charset=utf-8',
  '.png': 'image/png',
  '.svg': 'image/svg+xml',
};

function sendJson(res, status, body) {
  res.writeHead(status, { ...SECURITY_HEADERS, 'Content-Type': 'application/json; charset=utf-8', 'Cache-Control': 'no-store' });
  res.end(JSON.stringify(body));
}

function readJsonBody(req) {
  return new Promise((resolve, reject) => {
    let size = 0;
    const chunks = [];
    req.on('data', (chunk) => {
      size += chunk.length;
      if (size > MAX_BODY_BYTES) {
        reject(new SessionError('Request body too large', 413));
        req.destroy();
        return;
      }
      chunks.push(chunk);
    });
    req.on('end', () => {
      if (!chunks.length) return resolve({});
      try {
        resolve(JSON.parse(Buffer.concat(chunks).toString('utf8')));
      } catch {
        reject(new SessionError('Invalid JSON body', 400));
      }
    });
    req.on('error', reject);
  });
}

function createHttpApp({ manager, publicDir, port, defaultCwd }) {
  // Only files that exist in public/ at startup can ever be served: the
  // requested name is looked up in this map, never joined into a path.
  const staticFiles = new Map(
    fs.readdirSync(publicDir)
      .filter((name) => STATIC_TYPES[path.extname(name)])
      .map((name) => [name, path.join(publicDir, name)])
  );

  function serveStatic(res, name) {
    const file = staticFiles.get(name);
    if (!file) return sendJson(res, 404, { error: 'Not found' });
    res.writeHead(200, { ...SECURITY_HEADERS, 'Content-Type': STATIC_TYPES[path.extname(name)], 'Cache-Control': 'no-cache' });
    fs.createReadStream(file).pipe(res);
  }

  function requireSession(id) {
    const session = manager.get(id);
    if (!session) throw new SessionError('Session not found', 404);
    return session;
  }

  function streamEvents(req, res, session, url) {
    res.writeHead(200, {
      ...SECURITY_HEADERS,
      'Content-Type': 'text/event-stream; charset=utf-8',
      'Cache-Control': 'no-store',
      Connection: 'keep-alive',
    });
    const write = (event) => {
      const idLine = event.seq ? `id: ${event.seq}\n` : '';
      res.write(`${idLine}data: ${JSON.stringify(event)}\n\n`);
    };
    // Browsers resend Last-Event-ID on auto-reconnect: replay only the gap.
    const after = Number(req.headers['last-event-id'] || url.searchParams.get('after') || 0) || 0;
    write({ kind: 'hello', session: session.summary(), user: session.personaSet.user, replayFrom: after });
    for (const event of session.replay(after)) write(event);
    write({ kind: 'status', status: session.status });
    const unsubscribe = session.subscribe(write);
    const heartbeat = setInterval(() => res.write(': ping\n\n'), HEARTBEAT_MS);
    req.on('close', () => {
      clearInterval(heartbeat);
      unsubscribe();
    });
  }

  const routes = [
    ['GET', /^\/$/, (req, res) => serveStatic(res, 'index.html')],
    ['GET', /^\/s\/[^/]+$/, (req, res) => serveStatic(res, 'index.html')],
    ['GET', /^\/assets\/([\w.-]+)$/, (req, res, [name]) => serveStatic(res, name)],
    ['GET', /^\/favicon\.png$/, (req, res) => serveStatic(res, 'favicon.png')],
    ['GET', /^\/api\/health$/, (req, res) => sendJson(res, 200, { ok: true, app: 'teamwork-ui', defaultCwd })],
    ['GET', /^\/api\/sessions$/, (req, res) => sendJson(res, 200, { sessions: manager.list() })],
    [
      'POST',
      /^\/api\/sessions$/,
      async (req, res) => {
        const body = await readJsonBody(req);
        const prompt = typeof body.prompt === 'string' ? body.prompt : '';
        const session = manager.create({ cwd: body.cwd || defaultCwd, title: body.title || prompt, permissionMode: body.permissionMode });
        if (prompt.trim()) session.sendMessage(prompt);
        sendJson(res, 201, { id: session.meta.id, url: `/s/${session.meta.id}` });
      },
    ],
    ['GET', /^\/api\/sessions\/([^/]+)\/events$/, (req, res, [id], url) => streamEvents(req, res, requireSession(id), url)],
    [
      'POST',
      /^\/api\/sessions\/([^/]+)\/messages$/,
      async (req, res, [id]) => {
        const body = await readJsonBody(req);
        requireSession(id).sendMessage(body.text);
        sendJson(res, 202, { ok: true });
      },
    ],
    [
      'POST',
      /^\/api\/sessions\/([^/]+)\/permissions\/([^/]+)$/,
      async (req, res, [id, requestId]) => {
        const body = await readJsonBody(req);
        requireSession(id).resolvePermission(requestId, body.decision, body.note);
        sendJson(res, 200, { ok: true });
      },
    ],
    [
      'POST',
      /^\/api\/sessions\/([^/]+)\/questions\/([^/]+)$/,
      async (req, res, [id, requestId]) => {
        const body = await readJsonBody(req);
        requireSession(id).answerQuestion(requestId, body.answers);
        sendJson(res, 200, { ok: true });
      },
    ],
    [
      'POST',
      /^\/api\/sessions\/([^/]+)\/interrupt$/,
      async (req, res, [id]) => {
        await readJsonBody(req);
        requireSession(id).interrupt();
        sendJson(res, 202, { ok: true });
      },
    ],
    [
      'POST',
      /^\/api\/sessions\/([^/]+)\/mode$/,
      async (req, res, [id]) => {
        const body = await readJsonBody(req);
        requireSession(id).setPermissionMode(body.mode);
        sendJson(res, 200, { ok: true });
      },
    ],
  ];

  return async function handle(req, res) {
    const reason = rejectReason(req, port);
    if (reason) return sendJson(res, 403, { error: reason });

    const url = new URL(req.url || '/', `http://${req.headers.host}`);
    const route = routes.find(([method, pattern]) => method === req.method && pattern.test(url.pathname));
    if (!route) return sendJson(res, 404, { error: 'Not found' });

    const params = route[1].exec(url.pathname).slice(1).map(decodeURIComponent);
    try {
      await route[2](req, res, params, url);
    } catch (error) {
      if (res.headersSent) return res.end();
      if (error instanceof SessionError) return sendJson(res, error.status, { error: error.message });
      process.stderr.write(`teamwork-ui: ${error.stack || error}\n`);
      sendJson(res, 500, { error: 'Internal error' });
    }
  };
}

module.exports = { createHttpApp };
