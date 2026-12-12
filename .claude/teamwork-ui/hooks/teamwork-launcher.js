#!/usr/bin/env node
'use strict';
// UserPromptSubmit hook. When `/teamwork ...` is typed in an interactive
// Claude Code session (VS Code, terminal), this does not let the editor
// session run the workflow: it opens the teamwork web UI, starts a new
// session there with the same prompt, and blocks the prompt here. The
// conversation then lives in the browser.
//
// The UI's own Claude processes run with TEAMWORK_UI_SESSION set, and inherit
// this same hook: for them the prompt is let through untouched, otherwise the
// UI would endlessly re-launch itself.
//
// Any other prompt is ignored immediately (no output = proceed normally).
const { config } = require('../src/config');
const { ensureServer, createSession, openBrowser } = require('../src/launcher');
const { parseTeamworkPrompt } = require('../src/teamwork-prompt');

function readStdin() {
  return new Promise((resolve) => {
    let data = '';
    process.stdin.setEncoding('utf8');
    process.stdin.on('data', (chunk) => (data += chunk));
    process.stdin.on('end', () => resolve(data));
    process.stdin.on('error', () => resolve(data));
  });
}

function block(reason) {
  process.stdout.write(JSON.stringify({ decision: 'block', reason }));
}

(async () => {
  if (process.env[config.sessionEnvVar]) return;

  let input = {};
  try {
    input = JSON.parse(await readStdin());
  } catch {
    return;
  }

  const prompt = parseTeamworkPrompt(input.prompt);
  if (prompt === null) return;

  try {
    await ensureServer();
    const url = await createSession({ cwd: input.cwd || process.cwd(), prompt });
    openBrowser(url);
    block(`Teamwork session opened in your browser: ${url}\nThe conversation continues there.`);
  } catch (error) {
    block(`Could not open the teamwork UI: ${error.message}\nStart it by hand with: node .claude/teamwork-ui/server.js --open`);
  }
})();
