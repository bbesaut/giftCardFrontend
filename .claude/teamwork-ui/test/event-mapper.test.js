'use strict';
// Fixtures mirror real `claude -p --output-format stream-json` events
// captured by hand against claude 2.1.x (trimmed to the fields used).
const test = require('node:test');
const assert = require('node:assert/strict');
const { createEventMapper, summarizeToolInput, unwrapHandback } = require('../src/event-mapper');
const { PERSONAS } = require('./helpers');

const mapper = () => createEventMapper({ personaSet: PERSONAS });

const agentCall = {
  type: 'assistant',
  parent_tool_use_id: null,
  message: {
    content: [
      {
        type: 'tool_use',
        id: 'toolu_agent',
        name: 'Agent',
        input: { description: 'Plan tests', subagent_type: 'Léa', prompt: 'Write the plan' },
      },
    ],
  },
};

test('streams orchestrator text as draft events', () => {
  const m = mapper();
  const [start] = m.map({ type: 'stream_event', parent_tool_use_id: null, event: { type: 'content_block_start', content_block: { type: 'text' } } });
  const [delta] = m.map({ type: 'stream_event', parent_tool_use_id: null, event: { type: 'content_block_delta', delta: { type: 'text_delta', text: 'Hel' } } });
  assert.equal(start.kind, 'draft_start');
  assert.equal(start.speaker.name, 'Chef');
  assert.deepEqual(delta, { kind: 'draft_delta', lane: 'main', text: 'Hel' });
});

test('ignores stream deltas from subagents and non-text deltas', () => {
  const m = mapper();
  assert.deepEqual(m.map({ type: 'stream_event', parent_tool_use_id: 'x', event: { type: 'content_block_delta', delta: { type: 'text_delta', text: 'a' } } }), []);
  assert.deepEqual(m.map({ type: 'stream_event', parent_tool_use_id: null, event: { type: 'content_block_delta', delta: { type: 'input_json_delta', partial_json: '{' } } }), []);
});

test('maps a final orchestrator text block to a message', () => {
  const [event] = mapper().map({ type: 'assistant', parent_tool_use_id: null, message: { content: [{ type: 'text', text: 'Done.' }] } });
  assert.equal(event.kind, 'message');
  assert.equal(event.lane, 'main');
  assert.equal(event.speaker.id, 'orchestrator');
  assert.equal(event.text, 'Done.');
});

test('attributes subagent messages to the configured persona of the Agent call', () => {
  const m = mapper();
  const [call] = m.map(agentCall);
  assert.equal(call.kind, 'agent_call');
  assert.equal(call.agent.id, 'lea');
  assert.equal(call.agent.name, 'Léa');
  assert.equal(call.description, 'Plan tests');

  const [msg] = m.map({ type: 'assistant', parent_tool_use_id: 'toolu_agent', message: { content: [{ type: 'text', text: 'Here is my plan' }] } });
  assert.equal(msg.speaker.id, 'lea');
  assert.equal(msg.speaker.color, '#ec4899');
  assert.equal(msg.lane, 'toolu_agent');
});

test('accepts the legacy Task tool name and falls back for unknown agents', () => {
  const [call] = mapper().map({
    type: 'assistant',
    message: { content: [{ type: 'tool_use', id: 't1', name: 'Task', input: { subagent_type: 'Explore' } }] },
  });
  assert.equal(call.agent.id, 'agent:explore');
  assert.equal(call.agent.name, 'Explore');
});

test('maps regular tool calls and results with a summary', () => {
  const m = mapper();
  const [call] = m.map({
    type: 'assistant',
    message: { content: [{ type: 'tool_use', id: 'b1', name: 'Bash', input: { command: 'ls', description: 'List files' } }] },
  });
  assert.equal(call.kind, 'tool_call');
  assert.equal(call.summary, 'List files');
  const [result] = m.map({ type: 'user', message: { content: [{ type: 'tool_result', tool_use_id: 'b1', content: 'a\nb', is_error: false }] } });
  assert.deepEqual(result, { kind: 'tool_result', toolUseId: 'b1', isError: false, text: 'a\nb', truncated: false });
});

test('truncates long tool results', () => {
  const m = mapper();
  m.map({ type: 'assistant', message: { content: [{ type: 'tool_use', id: 'r1', name: 'Read', input: {} }] } });
  const [result] = m.map({ type: 'user', message: { content: [{ type: 'tool_result', tool_use_id: 'r1', content: 'x'.repeat(5000) }] } });
  assert.equal(result.truncated, true);
  assert.ok(result.text.length < 4100);
});

test('maps the Agent tool result to an agent_result with the hand-back frame removed', () => {
  const m = mapper();
  m.map(agentCall);
  const wrapped = '[Subagent hand-back] The text below is the final report. The report follows:\n  Line one\n  Line two';
  const [result] = m.map({ type: 'user', message: { content: [{ type: 'tool_result', tool_use_id: 'toolu_agent', content: [{ type: 'text', text: wrapped }] }] } });
  assert.equal(result.kind, 'agent_result');
  assert.equal(result.agent.id, 'lea');
  assert.equal(result.text, 'Line one\nLine two');
});

test('maps a permission control_request', () => {
  const [event] = mapper().map({
    type: 'control_request',
    request_id: 'req-1',
    request: {
      subtype: 'can_use_tool',
      tool_name: 'PowerShell',
      input: { command: 'echo hi' },
      description: 'Say hi',
      permission_suggestions: [{ type: 'addRules' }],
    },
  });
  assert.equal(event.kind, 'permission');
  assert.equal(event.requestId, 'req-1');
  assert.equal(event.toolName, 'PowerShell');
  assert.equal(event.description, 'Say hi');
  assert.equal(event.suggestions.length, 1);
});

test('maps AskUserQuestion to a question event', () => {
  const questions = [{ question: 'Color?', header: 'Color', multiSelect: false, options: [{ label: 'Red' }] }];
  const [event] = mapper().map({
    type: 'control_request',
    request_id: 'q-1',
    request: { subtype: 'can_use_tool', tool_name: 'AskUserQuestion', input: { questions } },
  });
  assert.equal(event.kind, 'question');
  assert.deepEqual(event.questions, questions);
});

test('hides the AskUserQuestion tool call and result (the question card shows it)', () => {
  const m = mapper();
  assert.deepEqual(m.map({ type: 'assistant', message: { content: [{ type: 'tool_use', id: 'ask', name: 'AskUserQuestion', input: {} }] } }), []);
  assert.deepEqual(m.map({ type: 'user', message: { content: [{ type: 'tool_result', tool_use_id: 'ask', content: 'answered' }] } }), []);
});

test('ignores control requests that are not tool permission prompts', () => {
  assert.deepEqual(mapper().map({ type: 'control_request', request_id: 'x', request: { subtype: 'other' } }), []);
});

test('flushes an unfinished draft as an interrupted message at turn end', () => {
  const m = mapper();
  m.map({ type: 'stream_event', event: { type: 'content_block_start', content_block: { type: 'text' } } });
  m.map({ type: 'stream_event', event: { type: 'content_block_delta', delta: { type: 'text_delta', text: 'partial' } } });
  const events = m.map({ type: 'result', stop_reason: null, duration_ms: 10 });
  assert.equal(events[0].kind, 'message');
  assert.equal(events[0].interrupted, true);
  assert.equal(events[0].text, 'partial');
  assert.equal(events[1].kind, 'turn_end');
  assert.equal(events[1].interrupted, true);
});

test('does not flush a draft already confirmed by its final block', () => {
  const m = mapper();
  m.map({ type: 'stream_event', event: { type: 'content_block_delta', delta: { type: 'text_delta', text: 'full' } } });
  m.map({ type: 'assistant', message: { content: [{ type: 'text', text: 'full' }] } });
  const events = m.map({ type: 'result', stop_reason: 'end_turn' });
  assert.deepEqual(events.map((e) => e.kind), ['turn_end']);
  assert.equal(events[0].interrupted, false);
});

test('maps system events: init, permission mode and task notification', () => {
  const m = mapper();
  assert.deepEqual(m.map({ type: 'system', subtype: 'init', model: 'claude-x', permissionMode: 'default' }), [
    { kind: 'session_info', model: 'claude-x', permissionMode: 'default' },
  ]);
  assert.deepEqual(m.map({ type: 'system', subtype: 'status', permissionMode: 'plan' }), [{ kind: 'mode', mode: 'plan' }]);
  assert.deepEqual(m.map({ type: 'system', subtype: 'status', status: 'requesting' }), []);
  assert.deepEqual(m.map({ type: 'system', subtype: 'task_notification', tool_use_id: 't', status: 'completed' }), [
    { kind: 'agent_status', toolUseId: 't', status: 'completed' },
  ]);
});

test('maps subscription rate-limit windows to quota', () => {
  const [event] = mapper().map({
    type: 'rate_limit_event',
    rate_limit_info: { unifiedWindows: { five_hour: { utilization: 0.3, resetsAt: 1 }, seven_day: { utilization: 0.28 } } },
  });
  assert.deepEqual(event, { kind: 'quota', fiveHour: { utilization: 0.3, resetsAt: 1 }, sevenDay: { utilization: 0.28, resetsAt: null } });
});

test('returns nothing for unknown or malformed events', () => {
  const m = mapper();
  assert.deepEqual(m.map(null), []);
  assert.deepEqual(m.map({ type: 'mystery' }), []);
  assert.deepEqual(m.map({ type: 'user', message: { content: 'plain text' } }), []);
});

test('summarizeToolInput picks the most useful field per tool', () => {
  assert.equal(summarizeToolInput('Read', { file_path: 'lib/a.dart' }), 'lib/a.dart');
  assert.equal(summarizeToolInput('Grep', { pattern: 'foo', path: 'lib' }), 'foo in lib');
  assert.equal(summarizeToolInput('WebSearch', { query: 'q' }), 'q');
  assert.equal(summarizeToolInput('Custom', {}), '');
});

test('unwrapHandback leaves plain text untouched', () => {
  assert.equal(unwrapHandback('  plain'), '  plain');
});
