# teamwork-ui

A local web chat that **drives Claude Code**. It is not a mirror of another chat: the page *is* the conversation. You type in the browser, Claude Code runs in your repo, and everything it does streams back live, one color per agent.

- Runs your own, unmodified `claude` binary with **your own login (Pro/Max subscription)**. It needs no API key and no SDK.
- **One URL per session** (`/s/<id>`), so several conversations never mix. History survives reloads and server restarts.
- **The orchestrator's text streams word by word.** Subagents (Léa, Matt, Nathan, Sacha…) get their own colored block with their brief, tool calls and final report.
- **Permission prompts and `AskUserQuestion` become buttons.** There is also a Stop button, a permission-mode switch, and 5-hour/7-day quota meters.
- **Alerts when Claude needs you.** A question, a permission prompt or a finished reply triggers a Windows notification, a short sound and a blinking tab with a dot on its icon. That happens when the tab is not in front; when it is, you only get the sound, and only after a turn longer than 30 s. The 🔔 button mutes all of it. The browser asks once for notification permission, on your first click in the page.
- **File references are clickable links** (`lib/foo.dart:42`) that open the file in VS Code.
- **No dependencies:** Node ≥ 20 standard library only.

## Use

| From | What happens |
|---|---|
| `/teamwork <feature>` in Claude Code (VS Code or terminal) | A hook starts the server if needed, creates a session with that prompt and opens it in your browser. The editor session does nothing else. |
| `node .claude/teamwork-ui/server.js --open` | Opens the start page. Pick a repo, write the first message (any prompt, not only `/teamwork`). |

The server listens on `http://127.0.0.1:47633` only. It runs in the background and is reused by the next `/teamwork`. Closing the tab does not stop a turn in progress: reopen the session to find everything, including what happened meanwhile.

**Auto-stop.** Nothing keeps running forever:
- **A session's Claude process** is paused after **15 min** with no page open and no turn running. A turn waiting on your permission or answer counts as running and is never cut. Your next message resumes the session with its full memory.
- **The server** exits after **30 min** with no page open and no Claude process. The next `/teamwork` starts it again.
- **Tuning.** Change the delays with `TEAMWORK_UI_SESSION_IDLE_MINUTES` / `TEAMWORK_UI_SERVER_IDLE_MINUTES`; `0` disables either one.
- **Stopping by hand.** Ctrl+C, or end the `node` process.

## How it works

```
browser ──POST /api/sessions/:id/messages──▶ server ──stdin (stream-json)──▶ claude -p
browser ◀──────── SSE /api/sessions/:id/events ─── server ◀──stdout (stream-json)── claude -p
```

- **One long-lived Claude process per session.** The server starts `claude -p --input-format stream-json --output-format stream-json --include-partial-messages --forward-subagent-text --permission-prompt-tool stdio`, in the session's repo, with `--session-id`. After a server restart, the next message resumes the session with `--resume`.
- **Permission prompts and questions** arrive as `control_request` events. The page answers them with a `control_response` (see `src/session.js`).
- **Event translation.** `src/event-mapper.js` turns raw events into the UI's events. Subagent messages are attributed through `parent_tool_use_id` → the `Agent` call's `subagent_type`.
- **History.** Each session is stored in `data/sessions/<id>.json` + `.events.jsonl` (gitignored, local only).
- **The `/teamwork` hook** is `hooks/teamwork-launcher.js`, registered in `.claude/settings.json`. Sessions started by the UI carry `TEAMWORK_UI_SESSION` in their environment, so the same hook lets their `/teamwork` prompt through instead of re-launching the UI.

## Personas

Colors and names come from `.claude/teamwork-ui/personas.json` in the **target repo**, falling back to the bundled one. Agent keys match the agent's `name:` frontmatter, case- and accent-insensitive (`Léa` → `lea`). Unknown agents (e.g. `Explore`) get the `fallbackAgent` style.

## Using it in another repo

Copy `.claude/teamwork-ui/` and the hook entry of `.claude/settings.json`, then adjust `personas.json`. One running server can serve sessions for any repo: each session carries its own working directory.

## Security

- **Loopback only.** The server binds `127.0.0.1` and only accepts `Host: 127.0.0.1:<port>` / `localhost:<port>`, which defeats DNS rebinding.
- **No cross-site writes.** Every write must be JSON, and must either carry our own `Origin` or none (non-browser callers such as the hook).
- **Locked-down page.** A strict CSP is applied, and the page renders all model output through an escape-first Markdown renderer (`public/markdown.js`). Only `http(s)` and `vscode://file` links are emitted.
- **Subscription billing guard.** The server refuses to start if `ANTHROPIC_API_KEY` is set, because Claude Code would then bill the API instead of your subscription.
- **Same permission rules as Claude Code.** Permissions behave exactly as in Claude Code: the project's settings and allow rules apply, and anything else asks you in the page. `bypassPermissions` is not offered.
- **Personal use only.** This is a personal tool for your own machine and your own login: do not host it for other people.

## Limits

- **Subagent text arrives one whole message at a time.** Only the orchestrator streams word by word.
- **Interactive-only slash commands are unavailable.** Commands that need the interactive terminal (`/config`, `/login`…) do not exist in `-p` mode. Custom commands from `.claude/commands/` do work.
- **The protocol is undocumented.** The `control_request`/`control_response` protocol was verified by hand against Claude Code 2.1.x, so a future CLI version could change it. `test/event-mapper.test.js` documents the shapes relied on.

## Tests

```bash
cd .claude/teamwork-ui && node --test test/
```
