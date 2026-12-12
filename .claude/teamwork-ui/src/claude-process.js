'use strict';
// One long-lived `claude -p` process driven over stream-json on stdin/stdout.
// This runs the user's own, unmodified Claude Code binary with their own
// login (subscription), exactly as `claude -p` is documented to be used: no
// API key, no SDK. Messages and control responses go in on stdin, one JSON
// object per line; every stdout line is one JSON event.
const { spawn: nodeSpawn, execFile } = require('child_process');
const { EventEmitter } = require('events');
const { randomUUID } = require('crypto');

// cmd.exe (shell: true on Windows) needs paths with spaces quoted. Values
// passed here are server-controlled (session ids, our own prompt file
// path), never user text, which only ever travels over stdin.
function quoteArg(value) {
  const text = String(value);
  if (/^[\w\-.:/\\=]+$/.test(text)) return text;
  if (text.includes('"')) throw new Error(`Refusing to pass an argument containing a double quote: ${text}`);
  return `"${text}"`;
}

function buildArgs({ sessionId, resume, permissionMode, systemPromptFile }) {
  const args = [
    '-p',
    '--input-format', 'stream-json',
    '--output-format', 'stream-json',
    '--verbose',
    '--include-partial-messages',
    '--forward-subagent-text',
    '--permission-prompt-tool', 'stdio',
    '--permission-mode', permissionMode,
  ];
  args.push(resume ? '--resume' : '--session-id', sessionId);
  if (systemPromptFile) args.push('--append-system-prompt-file', systemPromptFile);
  return args;
}

class ClaudeProcess extends EventEmitter {
  constructor({ bin, cwd, args, env, spawn = nodeSpawn, platform = process.platform }) {
    super();
    this.platform = platform;
    this.exited = false;
    this.buffer = '';
    this.child = spawn(bin, args.map(quoteArg), {
      cwd,
      env,
      shell: true,
      windowsHide: true,
      stdio: ['pipe', 'pipe', 'pipe'],
    });
    this.child.stdout.setEncoding('utf8');
    this.child.stdout.on('data', (chunk) => this.onStdout(chunk));
    this.child.stderr.setEncoding('utf8');
    this.child.stderr.on('data', (chunk) => this.emit('stderr', chunk));
    this.child.stdin.on('error', () => {
      // EPIPE after the process died: the 'exit' handler reports it.
    });
    this.child.on('error', (error) => this.onExit(null, error));
    this.child.on('exit', (code) => this.onExit(code, null));
  }

  onStdout(chunk) {
    this.buffer += chunk;
    let newline;
    while ((newline = this.buffer.indexOf('\n')) >= 0) {
      const line = this.buffer.slice(0, newline).trim();
      this.buffer = this.buffer.slice(newline + 1);
      if (!line) continue;
      try {
        this.emit('event', JSON.parse(line));
      } catch {
        this.emit('stderr', `${line}\n`);
      }
    }
  }

  onExit(code, error) {
    if (this.exited) return;
    this.exited = true;
    this.emit('exit', { code, error: error ? error.message : null });
  }

  write(message) {
    if (this.exited) return false;
    this.child.stdin.write(`${JSON.stringify(message)}\n`);
    return true;
  }

  sendUserMessage(text) {
    return this.write({
      type: 'user',
      message: { role: 'user', content: text },
      parent_tool_use_id: null,
      session_id: '',
    });
  }

  sendControlResponse(requestId, response) {
    return this.write({ type: 'control_response', response: { subtype: 'success', request_id: requestId, response } });
  }

  sendControlRequest(request) {
    return this.write({ type: 'control_request', request_id: randomUUID(), request });
  }

  interrupt() {
    return this.sendControlRequest({ subtype: 'interrupt' });
  }

  setPermissionMode(mode) {
    return this.sendControlRequest({ subtype: 'set_permission_mode', mode });
  }

  // Graceful first (closing stdin lets claude finish and exit), then the
  // whole tree: with shell: true on Windows the direct child is cmd.exe, and
  // killing only that would orphan the real claude process.
  stop({ graceMs = 3000 } = {}) {
    if (this.exited) return;
    this.child.stdin.end();
    setTimeout(() => {
      if (this.exited) return;
      if (this.platform === 'win32') {
        execFile('taskkill', ['/pid', String(this.child.pid), '/T', '/F'], () => {});
      } else {
        this.child.kill('SIGTERM');
      }
    }, graceMs).unref();
  }
}

module.exports = { ClaudeProcess, buildArgs, quoteArg };
