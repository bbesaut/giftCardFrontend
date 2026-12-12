'use strict';
// Translates Claude Code's `--output-format stream-json` events into the small
// set of UI events the browser renders. Pure and stateful per session: it
// remembers which tool_use id belongs to which subagent so every later
// message from that subagent is attributed to the right persona.
//
// Observed protocol facts this relies on (claude 2.1.x, verified by hand):
// - The orchestrator streams text as `stream_event` deltas (parent null),
//   then emits one `assistant` event per finished content block.
// - Subagent messages arrive as whole `assistant`/`user` events carrying
//   `parent_tool_use_id` = the id of the Agent tool_use that spawned them.
// - The spawn tool is named `Agent` (older builds: `Task`).
// - Permission prompts and AskUserQuestion arrive as `control_request`
//   (subtype `can_use_tool`) and wait for a `control_response` on stdin.
const { ORCHESTRATOR_ID, personaIdForAgent, describePersona } = require('./personas');

const AGENT_TOOL_NAMES = new Set(['Agent', 'Task']);
// Tools whose call and result are already shown another way: AskUserQuestion
// is rendered as an interactive question card from its control_request.
const HIDDEN_TOOL_NAMES = new Set(['AskUserQuestion']);
const MAX_RESULT_CHARS = 4000;
const MAIN_LANE = 'main';

// The harness wraps a subagent's final report in a fixed preamble and indents
// every line by two spaces; strip both so the report reads as written.
const HANDBACK_PREAMBLE = /^\[Subagent hand-back\][\s\S]*?The report follows:\n/;

function truncate(text, max = MAX_RESULT_CHARS) {
  if (text.length <= max) return { text, truncated: false };
  return { text: `${text.slice(0, max)}\n…`, truncated: true };
}

function textOfToolResult(content) {
  if (typeof content === 'string') return content;
  if (!Array.isArray(content)) return '';
  return content
    .filter((block) => block && block.type === 'text' && typeof block.text === 'string')
    .map((block) => block.text)
    .join('\n');
}

function unwrapHandback(text) {
  if (!HANDBACK_PREAMBLE.test(text)) return text;
  return text
    .replace(HANDBACK_PREAMBLE, '')
    .split('\n')
    .map((line) => line.replace(/^ {2}/, ''))
    .join('\n')
    .trim();
}

// One-line human summary of a tool call, shown on the collapsed tool row.
function summarizeToolInput(name, input) {
  const value = input || {};
  const first = (...keys) => keys.map((k) => value[k]).find((v) => typeof v === 'string' && v.trim());
  switch (name) {
    case 'Bash':
    case 'PowerShell':
      return first('description', 'command') || '';
    case 'Read':
    case 'Write':
    case 'Edit':
    case 'NotebookEdit':
      return first('file_path', 'notebook_path') || '';
    case 'Grep':
    case 'Glob':
      return [first('pattern'), first('path')].filter(Boolean).join(' in ');
    case 'WebFetch':
      return first('url') || '';
    case 'WebSearch':
      return first('query') || '';
    default:
      return first('description', 'command', 'file_path', 'query', 'prompt') || '';
  }
}

function createEventMapper({ personaSet }) {
  // Agent tool_use id -> { personaId, agentType }
  const agentsByToolUseId = new Map();
  // Tool names by tool_use id, so a result knows what it answers.
  const toolNamesById = new Map();
  // Orchestrator text streamed so far but not yet confirmed by its final
  // `assistant` block: flushed as a message if the turn ends first (interrupt).
  let pendingDraft = '';

  function speakerFor(parentToolUseId) {
    const agent = parentToolUseId ? agentsByToolUseId.get(parentToolUseId) : null;
    const personaId = agent ? agent.personaId : ORCHESTRATOR_ID;
    return {
      id: personaId,
      ...describePersona(personaSet, personaId, agent && agent.agentType),
      lane: parentToolUseId || MAIN_LANE,
    };
  }

  function mapStreamEvent(raw) {
    if (raw.parent_tool_use_id) return [];
    const event = raw.event || {};
    if (event.type === 'content_block_start' && event.content_block && event.content_block.type === 'text') {
      pendingDraft = '';
      return [{ kind: 'draft_start', lane: MAIN_LANE, speaker: speakerFor(null) }];
    }
    if (event.type === 'content_block_delta' && event.delta && event.delta.type === 'text_delta') {
      pendingDraft += event.delta.text;
      return [{ kind: 'draft_delta', lane: MAIN_LANE, text: event.delta.text }];
    }
    if (event.type === 'content_block_start' && event.content_block && event.content_block.type === 'thinking') {
      return [{ kind: 'thinking', lane: MAIN_LANE }];
    }
    return [];
  }

  function mapAssistant(raw) {
    const content = (raw.message && raw.message.content) || [];
    const parent = raw.parent_tool_use_id || null;
    const out = [];
    for (const block of content) {
      if (!block) continue;
      if (block.type === 'text' && block.text && block.text.trim()) {
        if (!parent) pendingDraft = '';
        out.push({ kind: 'message', lane: parent || MAIN_LANE, speaker: speakerFor(parent), text: block.text });
      } else if (block.type === 'tool_use' && AGENT_TOOL_NAMES.has(block.name)) {
        const input = block.input || {};
        const agentType = input.subagent_type || 'general-purpose';
        const personaId = personaIdForAgent(personaSet, agentType);
        agentsByToolUseId.set(block.id, { personaId, agentType });
        toolNamesById.set(block.id, block.name);
        out.push({
          kind: 'agent_call',
          toolUseId: block.id,
          caller: speakerFor(parent),
          agent: { id: personaId, ...describePersona(personaSet, personaId, agentType), lane: block.id },
          description: input.description || '',
          prompt: input.prompt || '',
          background: Boolean(input.run_in_background),
        });
      } else if (block.type === 'tool_use' && HIDDEN_TOOL_NAMES.has(block.name)) {
        toolNamesById.set(block.id, block.name);
      } else if (block.type === 'tool_use') {
        toolNamesById.set(block.id, block.name);
        out.push({
          kind: 'tool_call',
          toolUseId: block.id,
          speaker: speakerFor(parent),
          name: block.name,
          summary: summarizeToolInput(block.name, block.input),
          input: block.input || {},
        });
      }
    }
    return out;
  }

  function mapUser(raw) {
    const content = raw.message && raw.message.content;
    if (!Array.isArray(content)) return [];
    const out = [];
    for (const block of content) {
      if (!block || block.type !== 'tool_result') continue;
      const name = toolNamesById.get(block.tool_use_id);
      const text = textOfToolResult(block.content);
      if (HIDDEN_TOOL_NAMES.has(name)) continue;
      if (AGENT_TOOL_NAMES.has(name)) {
        const agent = agentsByToolUseId.get(block.tool_use_id);
        const report = truncate(unwrapHandback(text), 20000);
        out.push({
          kind: 'agent_result',
          toolUseId: block.tool_use_id,
          agent: agent ? { id: agent.personaId, ...describePersona(personaSet, agent.personaId, agent.agentType) } : null,
          isError: Boolean(block.is_error),
          text: report.text,
        });
      } else {
        const preview = truncate(text);
        out.push({
          kind: 'tool_result',
          toolUseId: block.tool_use_id,
          isError: Boolean(block.is_error),
          text: preview.text,
          truncated: preview.truncated,
        });
      }
    }
    return out;
  }

  function mapControlRequest(raw) {
    const request = raw.request || {};
    if (request.subtype !== 'can_use_tool') return [];
    if (request.tool_name === 'AskUserQuestion') {
      return [
        {
          kind: 'question',
          requestId: raw.request_id,
          input: request.input || {},
          questions: (request.input && request.input.questions) || [],
        },
      ];
    }
    return [
      {
        kind: 'permission',
        requestId: raw.request_id,
        toolName: request.tool_name,
        description: request.description || summarizeToolInput(request.tool_name, request.input),
        input: request.input || {},
        suggestions: Array.isArray(request.permission_suggestions) ? request.permission_suggestions : [],
      },
    ];
  }

  function mapSystem(raw) {
    switch (raw.subtype) {
      case 'init':
        return [{ kind: 'session_info', model: raw.model || null, permissionMode: raw.permissionMode || null }];
      case 'status':
        return raw.permissionMode ? [{ kind: 'mode', mode: raw.permissionMode }] : [];
      case 'task_notification':
        return raw.tool_use_id ? [{ kind: 'agent_status', toolUseId: raw.tool_use_id, status: raw.status || 'completed' }] : [];
      default:
        return [];
    }
  }

  function mapResult(raw) {
    const out = [];
    if (pendingDraft.trim()) {
      out.push({ kind: 'message', lane: MAIN_LANE, speaker: speakerFor(null), text: pendingDraft, interrupted: true });
    }
    pendingDraft = '';
    out.push({
      kind: 'turn_end',
      isError: Boolean(raw.is_error),
      interrupted: raw.stop_reason === null || raw.stop_reason === undefined,
      durationMs: raw.duration_ms || raw.duration_api_ms || null,
    });
    return out;
  }

  function mapRateLimit(raw) {
    const info = raw.rate_limit_info || {};
    const windows = info.unifiedWindows || {};
    const pick = (w) => (w && typeof w.utilization === 'number' ? { utilization: w.utilization, resetsAt: w.resetsAt || null } : null);
    return [{ kind: 'quota', fiveHour: pick(windows.five_hour), sevenDay: pick(windows.seven_day) }];
  }

  // Maps one raw stream-json event to zero or more UI events.
  function map(raw) {
    if (!raw || typeof raw !== 'object') return [];
    switch (raw.type) {
      case 'stream_event':
        return mapStreamEvent(raw);
      case 'assistant':
        return mapAssistant(raw);
      case 'user':
        return mapUser(raw);
      case 'control_request':
        return mapControlRequest(raw);
      case 'system':
        return mapSystem(raw);
      case 'result':
        return mapResult(raw);
      case 'rate_limit_event':
        return mapRateLimit(raw);
      default:
        return [];
    }
  }

  return { map };
}

module.exports = { createEventMapper, summarizeToolInput, unwrapHandback, MAIN_LANE };
