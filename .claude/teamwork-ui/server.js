#!/usr/bin/env node
'use strict';
// Entry point of the teamwork UI: a local web chat that drives Claude Code.
//   node .claude/teamwork-ui/server.js            start the server
//   node .claude/teamwork-ui/server.js --open     start it and open the browser
// Usually started for you by the /teamwork launcher hook. See README.md.
const http = require('http');
const { config } = require('./src/config');
const { SessionStore } = require('./src/session-store');
const { SessionManager } = require('./src/session-manager');
const { ClaudeProcess, buildArgs } = require('./src/claude-process');
const { loadPersonaSet } = require('./src/personas');
const { createHttpApp } = require('./src/http-app');
const { openBrowser } = require('./src/launcher');
const { createIdleWatchdog } = require('./src/idle-watchdog');

function createProcess({ sessionId, cwd, resume, permissionMode }) {
  return new ClaudeProcess({
    bin: config.claudeBin,
    cwd,
    args: buildArgs({ sessionId, resume, permissionMode, systemPromptFile: config.systemPromptFile }),
    env: { ...process.env, [config.sessionEnvVar]: sessionId },
  });
}

function main() {
  // A stray key in the environment would silently switch Claude Code from
  // the user's subscription to pay-as-you-go API billing for every session.
  if (process.env.ANTHROPIC_API_KEY) {
    process.stderr.write('teamwork-ui: ANTHROPIC_API_KEY is set, Claude Code would bill the API instead of your subscription. Unset it and restart.\n');
    process.exit(1);
  }

  const manager = new SessionManager({
    store: new SessionStore(config.dataDir),
    loadPersonas: (cwd) => loadPersonaSet(cwd, config.defaultPersonasFile),
    createProcess,
    permissionModes: config.permissionModes,
    sessionIdleMs: config.sessionIdleMs,
  });

  const handle = createHttpApp({ manager, publicDir: config.publicDir, port: config.port, defaultCwd: process.cwd() });
  const server = http.createServer(handle);
  const baseUrl = `http://${config.host}:${config.port}`;

  server.on('error', (error) => {
    if (error.code === 'EADDRINUSE') {
      process.stderr.write(`teamwork-ui: port ${config.port} is already in use (another teamwork-ui is probably running at ${baseUrl}).\n`);
      process.exit(0);
    }
    throw error;
  });

  server.listen(config.port, config.host, () => {
    process.stdout.write(`${new Date().toISOString()} teamwork-ui listening on ${baseUrl}\n`);
    if (process.argv.includes('--open')) openBrowser(baseUrl);
  });

  const shutdown = () => {
    manager.closeAll();
    server.close(() => process.exit(0));
    setTimeout(() => process.exit(0), 4000).unref();
  };
  createIdleWatchdog({
    isActive: () => manager.isActive(),
    idleMs: config.serverIdleMs,
    onIdle: () => {
      process.stdout.write('teamwork-ui: nothing open or running, shutting down.\n');
      shutdown();
    },
  });

  process.on('SIGINT', shutdown);
  process.on('SIGTERM', shutdown);
}

main();
