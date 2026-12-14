'use strict';
// Personas: who is speaking (the user, the orchestrator, or a named subagent)
// and how they look. Loaded from the target repo's own
// `.claude/teamwork-ui/personas.json` when it has one, so every repo can name
// and color its own team; this tool's bundled personas.json is the fallback.
const fs = require('fs');
const path = require('path');

const ORCHESTRATOR_ID = 'orchestrator';
const USER_ID = 'user';

const HEX_COLOR = /^#[0-9a-f]{6}$/i;

// "Léa" -> "lea": subagent_type values come from agent frontmatter `name:`,
// which may carry accents or capitals; persona keys are plain ASCII.
function normalizeKey(value) {
  return String(value || '')
    .normalize('NFD')
    .replace(/[̀-ͯ]/g, '')
    .toLowerCase()
    .replace(/[^a-z0-9]+/g, '-')
    .replace(/^-|-$/g, '');
}

function sanitizePersona(raw, defaults) {
  const source = raw && typeof raw === 'object' ? raw : {};
  const pick = (key) => (typeof source[key] === 'string' && source[key].trim() ? source[key].trim() : defaults[key]);
  const color = pick('color');
  return {
    name: pick('name'),
    role: pick('role'),
    emoji: pick('emoji'),
    color: HEX_COLOR.test(color) ? color : defaults.color,
  };
}

function buildPersonaSet(raw) {
  const data = raw && typeof raw === 'object' ? raw : {};
  const orchestrator = sanitizePersona(data.orchestrator, { name: 'Claude', role: 'Orchestrator', emoji: '✳️', color: '#d97757' });
  const user = sanitizePersona(data.user, { name: 'You', role: '', emoji: '', color: '#9ca3af' });
  const fallbackAgent = sanitizePersona(data.fallbackAgent, { name: 'Agent', role: 'Agent', emoji: '🤖', color: '#7dd3fc' });

  const agents = {};
  for (const [key, value] of Object.entries(data.agents || {})) {
    const id = normalizeKey(key);
    if (id) agents[id] = sanitizePersona(value, { ...fallbackAgent, name: key });
  }

  return {
    [ORCHESTRATOR_ID]: orchestrator,
    [USER_ID]: user,
    agents,
    fallbackAgent,
  };
}

function loadPersonaSet(repoDir, defaultFile) {
  const candidates = [path.join(repoDir, '.claude', 'teamwork-ui', 'personas.json'), defaultFile];
  for (const file of candidates) {
    try {
      return buildPersonaSet(JSON.parse(fs.readFileSync(file, 'utf8')));
    } catch {
      // missing or invalid file: try the next candidate
    }
  }
  return buildPersonaSet({});
}

// Persona id for a subagent: its configured key when known, otherwise a
// stable id derived from the subagent type, e.g. "agent:explore".
function personaIdForAgent(personaSet, subagentType) {
  const key = normalizeKey(subagentType);
  if (key && personaSet.agents[key]) return key;
  return `agent:${key || 'unknown'}`;
}

// Everything the browser needs to draw a persona id it has never seen.
function describePersona(personaSet, personaId, subagentType) {
  if (personaId === ORCHESTRATOR_ID || personaId === USER_ID) return personaSet[personaId];
  if (personaSet.agents[personaId]) return personaSet.agents[personaId];
  return { ...personaSet.fallbackAgent, name: subagentType || personaSet.fallbackAgent.name };
}

module.exports = {
  ORCHESTRATOR_ID,
  USER_ID,
  normalizeKey,
  buildPersonaSet,
  loadPersonaSet,
  personaIdForAgent,
  describePersona,
};
