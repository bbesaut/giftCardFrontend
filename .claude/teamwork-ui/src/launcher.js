'use strict';
// Client side of the server, used by the /teamwork hook: make sure a server
// is running, create a session, open it in the default browser.
const { spawn } = require('child_process');
const fs = require('fs');
const path = require('path');
const { config } = require('./config');

const BASE_URL = `http://${config.host}:${config.port}`;
const START_TIMEOUT_MS = 8000;
const POLL_MS = 200;

async function isServerUp(fetchImpl = fetch) {
  try {
    const res = await fetchImpl(`${BASE_URL}/api/health`, { signal: AbortSignal.timeout(800) });
    const body = await res.json();
    return body && body.app === 'teamwork-ui';
  } catch {
    return false;
  }
}

// The detached server has no console: its output goes to data/server.log,
// the first place to look when something fails.
function startServerDetached() {
  fs.mkdirSync(config.dataDir, { recursive: true });
  const log = fs.openSync(path.join(config.dataDir, 'server.log'), 'a');
  const child = spawn(process.execPath, [path.join(config.toolDir, 'server.js')], {
    detached: true,
    stdio: ['ignore', log, log],
    windowsHide: true,
  });
  child.unref();
  fs.closeSync(log);
}

async function ensureServer() {
  if (await isServerUp()) return;
  startServerDetached();
  const deadline = Date.now() + START_TIMEOUT_MS;
  while (Date.now() < deadline) {
    await new Promise((resolve) => setTimeout(resolve, POLL_MS));
    if (await isServerUp()) return;
  }
  throw new Error(`teamwork-ui did not start on ${BASE_URL} within ${START_TIMEOUT_MS / 1000}s`);
}

async function createSession({ cwd, prompt }) {
  const res = await fetch(`${BASE_URL}/api/sessions`, {
    method: 'POST',
    headers: { 'Content-Type': 'application/json' },
    body: JSON.stringify({ cwd, prompt }),
    signal: AbortSignal.timeout(5000),
  });
  const body = await res.json();
  if (!res.ok) throw new Error(body.error || `HTTP ${res.status}`);
  return `${BASE_URL}${body.url}`;
}

function openBrowser(url) {
  const [command, args] =
    process.platform === 'win32'
      ? ['rundll32', ['url.dll,FileProtocolHandler', url]]
      : process.platform === 'darwin'
        ? ['open', [url]]
        : ['xdg-open', [url]];
  spawn(command, args, { detached: true, stdio: 'ignore', windowsHide: true }).unref();
}

module.exports = { BASE_URL, isServerUp, ensureServer, createSession, openBrowser };
