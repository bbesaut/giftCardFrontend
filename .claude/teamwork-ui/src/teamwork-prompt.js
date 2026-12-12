'use strict';
// Recognizes a /teamwork invocation in a UserPromptSubmit payload and
// normalizes it to the plain `/teamwork <arguments>` form the UI's own Claude
// session will receive. Depending on the client, the prompt arrives either as
// typed (`/teamwork Feature: ...`) or already expanded into command tags
// (`<command-name>/teamwork</command-name> ... <command-args>...</command-args>`).
// Returns null for anything that is not a /teamwork invocation.

const TYPED = /^\s*\/teamwork(?:\s+([\s\S]*))?$/;
// The VS Code extension prepends editor context (open file, selection) as
// <ide_...>...</ide_...> blocks before what the user actually typed.
const LEADING_IDE_CONTEXT = /^(\s*<(ide_[a-z_]+)>[\s\S]*?<\/\2>)+\s*/;
const TAGGED_NAME = /<command-name>\s*\/?teamwork\s*<\/command-name>/;
const TAGGED_ARGS = /<command-args>([\s\S]*?)<\/command-args>/;

function parseTeamworkPrompt(prompt) {
  const text = String(prompt || '').replace(LEADING_IDE_CONTEXT, '');
  let args;
  if (TAGGED_NAME.test(text)) {
    const match = text.match(TAGGED_ARGS);
    args = match ? match[1] : '';
  } else {
    const match = text.match(TYPED);
    if (!match) return null;
    args = match[1] || '';
  }
  const trimmed = args.trim();
  return trimmed ? `/teamwork ${trimmed}` : '/teamwork';
}

module.exports = { parseTeamworkPrompt };
