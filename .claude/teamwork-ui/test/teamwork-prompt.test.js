'use strict';
const test = require('node:test');
const assert = require('node:assert/strict');
const { parseTeamworkPrompt } = require('../src/teamwork-prompt');

test('recognizes a typed /teamwork with arguments', () => {
  assert.equal(parseTeamworkPrompt('/teamwork Feature: X\nAs a user'), '/teamwork Feature: X\nAs a user');
});

test('recognizes a bare /teamwork', () => {
  assert.equal(parseTeamworkPrompt('  /teamwork  '), '/teamwork');
});

test('recognizes the expanded command-tag form', () => {
  const prompt = '<command-message>teamwork</command-message>\n<command-name>/teamwork</command-name>\n<command-args>Feature: Y</command-args>';
  assert.equal(parseTeamworkPrompt(prompt), '/teamwork Feature: Y');
});

test('skips the editor context blocks VS Code prepends', () => {
  const prompt =
    '<ide_opened_file>The user opened the file c:\\repo\\HELP.md in the IDE.</ide_opened_file>\n' +
    '<ide_selection>some code</ide_selection>\n/teamwork Feature: Z';
  assert.equal(parseTeamworkPrompt(prompt), '/teamwork Feature: Z');
});

test('ignores a /teamwork that is not at the start of the typed text', () => {
  assert.equal(parseTeamworkPrompt('<ide_opened_file>x</ide_opened_file>\nwhat does /teamwork do?'), null);
});

test('ignores anything else', () => {
  assert.equal(parseTeamworkPrompt('please run /teamwork later'), null);
  assert.equal(parseTeamworkPrompt('/teamworkx'), null);
  assert.equal(parseTeamworkPrompt(undefined), null);
  assert.equal(parseTeamworkPrompt('<command-name>/other</command-name>'), null);
});
