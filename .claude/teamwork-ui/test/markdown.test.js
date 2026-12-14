'use strict';
const test = require('node:test');
const assert = require('node:assert/strict');
const { renderMarkdown, renderInline, fileHref, escapeHtml } = require('../public/markdown');

const CWD = 'C:\\repo';

test('escapes raw HTML everywhere', () => {
  const html = renderMarkdown('<script>alert(1)</script> **<b>x</b>**\n\n`<i>`');
  assert.ok(!html.includes('<script>'));
  assert.ok(!html.includes('<b>'));
  assert.ok(html.includes('&lt;script&gt;'));
  assert.ok(html.includes('<code>&lt;i&gt;</code>'));
});

test('never emits javascript: or data: links', () => {
  const html = renderInline('[click](javascript:alert(1)) [d](data:text/html,x)', CWD);
  assert.ok(!html.includes('href'));
});

test('source text cannot forge an internal placeholder', () => {
  const html = renderInline('a\u00000\u0000b `c`', CWD);
  assert.ok(!html.includes('\u0000'));
  assert.ok(html.startsWith('a0b'));
});

test('renders headings, emphasis, lists and code fences', () => {
  const html = renderMarkdown('## Title\n\n**bold** and *it*\n\n- one\n- two\n  - nested\n1. first\n\n```js\nconst a = 1 < 2;\n```');
  assert.ok(html.includes('<h4>Title</h4>'));
  assert.ok(html.includes('<strong>bold</strong>'));
  assert.ok(html.includes('<em>it</em>'));
  assert.ok(html.includes('<ul><li>one</li><li>two<ul><li>nested</li></ul></li></ul>'));
  assert.ok(html.includes('<ol><li>first</li></ol>'));
  assert.ok(html.includes('<pre data-lang="js"><code>const a = 1 &lt; 2;</code></pre>'));
});

test('renders tables and blockquotes', () => {
  const html = renderMarkdown('| A | B |\n|---|---|\n| 1 | `x` |\n\n> quoted');
  assert.ok(html.includes('<th>A</th>'));
  assert.ok(html.includes('<td><code>x</code></td>'));
  assert.ok(html.includes('<blockquote><p>quoted</p></blockquote>'));
});

test('external links open in a new tab', () => {
  const html = renderInline('see https://example.com/a?b=1&c=2.', CWD);
  assert.ok(html.includes('href="https://example.com/a?b=1&amp;c=2"'));
  assert.ok(html.includes('target="_blank"'));
  assert.ok(html.endsWith('</a>.'));
});

test('file references become vscode links', () => {
  assert.ok(renderInline('`lib/app.dart:42`', CWD).includes('href="vscode://file/C:/repo/lib/app.dart:42"'));
  assert.ok(renderInline('[app](lib/app.dart#L7)', CWD).includes('href="vscode://file/C:/repo/lib/app.dart:7"'));
  assert.ok(renderInline('fixed in lib/core/x.dart:3 today', CWD).includes('href="vscode://file/C:/repo/lib/core/x.dart:3"'));
});

test('plain code spans without a path stay plain code', () => {
  assert.equal(renderInline('`flutter test`', CWD), '<code>flutter test</code>');
});

test('fileHref handles absolute paths, missing cwd and spaces', () => {
  assert.equal(fileHref('/abs/x.dart', 1, CWD), 'vscode://file/abs/x.dart:1');
  assert.equal(fileHref('lib/x.dart', null, null), null);
  assert.equal(fileHref('a b/x.dart', null, '/r'), 'vscode://file/r/a%20b/x.dart');
});

test('escapeHtml escapes quotes', () => {
  assert.equal(escapeHtml(`"'`), '&quot;&#39;');
});

test('empty input renders nothing', () => {
  assert.equal(renderMarkdown(''), '');
  assert.equal(renderMarkdown(null), '');
});
