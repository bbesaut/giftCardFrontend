'use strict';
const test = require('node:test');
const assert = require('node:assert/strict');
const fs = require('fs');
const path = require('path');
const { normalizeKey, buildPersonaSet, loadPersonaSet, personaIdForAgent, describePersona } = require('../src/personas');
const { tempDir, PERSONAS } = require('./helpers');

test('normalizeKey strips accents and casing', () => {
  assert.equal(normalizeKey('Léa'), 'lea');
  assert.equal(normalizeKey('General Purpose'), 'general-purpose');
  assert.equal(normalizeKey(undefined), '');
});

test('buildPersonaSet rejects invalid colors and fills defaults', () => {
  const set = buildPersonaSet({ orchestrator: { name: 'Boss', color: 'red' }, agents: { 'Léa': { color: '#123456' } } });
  assert.equal(set.orchestrator.name, 'Boss');
  assert.equal(set.orchestrator.color, '#d97757');
  assert.equal(set.agents.lea.color, '#123456');
  assert.equal(set.agents.lea.name, 'Léa');
});

test('loadPersonaSet prefers the repo file, then the default file', () => {
  const repo = tempDir();
  const defaults = path.join(tempDir(), 'personas.json');
  fs.writeFileSync(defaults, JSON.stringify({ orchestrator: { name: 'Default' } }));
  assert.equal(loadPersonaSet(repo, defaults).orchestrator.name, 'Default');

  fs.mkdirSync(path.join(repo, '.claude', 'teamwork-ui'), { recursive: true });
  fs.writeFileSync(path.join(repo, '.claude', 'teamwork-ui', 'personas.json'), JSON.stringify({ orchestrator: { name: 'Repo' } }));
  assert.equal(loadPersonaSet(repo, defaults).orchestrator.name, 'Repo');
});

test('loadPersonaSet survives missing and invalid files', () => {
  const repo = tempDir();
  const bad = path.join(repo, 'bad.json');
  fs.writeFileSync(bad, '{nope');
  assert.equal(loadPersonaSet(repo, bad).orchestrator.name, 'Claude');
});

test('personaIdForAgent and describePersona resolve known and unknown agents', () => {
  assert.equal(personaIdForAgent(PERSONAS, 'Léa'), 'lea');
  assert.equal(personaIdForAgent(PERSONAS, 'Explore'), 'agent:explore');
  assert.equal(describePersona(PERSONAS, 'lea').name, 'Léa');
  assert.equal(describePersona(PERSONAS, 'agent:explore', 'Explore').name, 'Explore');
  assert.equal(describePersona(PERSONAS, 'user').name, 'You');
});
