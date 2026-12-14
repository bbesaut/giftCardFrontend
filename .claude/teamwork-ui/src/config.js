'use strict';
// Static configuration for the teamwork UI server. Everything overridable by
// environment variable so the same tool works from any repo without edits.
const path = require('path');

const TOOL_DIR = path.resolve(__dirname, '..');

function minutes(raw, fallback) {
  const value = raw === undefined || raw === '' ? fallback : Number(raw);
  return Number.isFinite(value) && value >= 0 ? value * 60000 : fallback * 60000;
}

const config = Object.freeze({
  host: '127.0.0.1',
  port: Number(process.env.TEAMWORK_UI_PORT) || 47633,
  toolDir: TOOL_DIR,
  publicDir: path.join(TOOL_DIR, 'public'),
  dataDir: process.env.TEAMWORK_UI_DATA_DIR || path.join(TOOL_DIR, 'data'),
  systemPromptFile: path.join(TOOL_DIR, 'system-prompt.md'),
  defaultPersonasFile: path.join(TOOL_DIR, 'personas.json'),
  // Command used to start Claude Code. A bare name is resolved through PATH
  // by the shell (on Windows `claude` is a .cmd/.ps1 shim, hence shell: true).
  claudeBin: process.env.TEAMWORK_UI_CLAUDE_BIN || 'claude',
  // Set in the environment of every Claude process this server spawns, so the
  // /teamwork launcher hook can tell "I am the UI's own session" apart from an
  // interactive editor session and let the prompt through instead of
  // re-launching the UI.
  sessionEnvVar: 'TEAMWORK_UI_SESSION',
  permissionModes: Object.freeze(['default', 'acceptEdits', 'plan']),
  // Auto-stop. A session's Claude process is stopped after this long with no
  // page open and nothing running (the next message resumes it); the whole
  // server exits after this long with no page open and no Claude process.
  // 0 disables either one.
  sessionIdleMs: minutes(process.env.TEAMWORK_UI_SESSION_IDLE_MINUTES, 15),
  serverIdleMs: minutes(process.env.TEAMWORK_UI_SERVER_IDLE_MINUTES, 30),
});

module.exports = { config };
