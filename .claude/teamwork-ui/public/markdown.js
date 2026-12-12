// Safe, dependency-free Markdown renderer for chat messages.
// Safety model: every piece of source text is HTML-escaped before any markup
// is added, and only http(s) and vscode://file links are ever emitted, so
// model or tool output can never inject HTML or script into the page.
// Loaded as a plain <script> in the browser (window.TeamworkMarkdown) and
// required by the Node unit tests (module.exports).
(function (root, factory) {
  const api = factory();
  if (typeof module === 'object' && module.exports) module.exports = api;
  else root.TeamworkMarkdown = api;
})(typeof self !== 'undefined' ? self : this, function () {
  'use strict';

  const FILE_EXTENSIONS =
    'dart|js|mjs|cjs|ts|tsx|jsx|json|ya?ml|md|html|css|scss|kt|kts|swift|java|xml|gradle|sh|ps1|py|txt|toml|lock|plist|properties|cc|cpp|h|cmake|rc|iss|conf|dockerfile';
  // path/to/file.ext, optionally followed by :line or #Lline
  const FILE_REF = new RegExp(`^((?:\\.{0,2}/)?(?:[\\w.@-]+/)*[\\w.@-]+\\.(?:${FILE_EXTENSIONS}))(?:(?::|#L)(\\d+)(?:-L?\\d+)?)?$`, 'i');
  const FILE_REF_IN_TEXT = new RegExp(`(^|[\\s(\\[])((?:[\\w.@-]+/)+[\\w.@-]+\\.(?:${FILE_EXTENSIONS}):(\\d+))(?=$|[\\s),.;:\\]])`, 'gi');
  const PLACEHOLDER = /\u0000(\d+)\u0000/g;

  function escapeHtml(text) {
    return String(text)
      .replace(/&/g, '&amp;')
      .replace(/</g, '&lt;')
      .replace(/>/g, '&gt;')
      .replace(/"/g, '&quot;')
      .replace(/'/g, '&#39;');
  }

  // vscode://file/<absolute path>[:line] opens the file in VS Code.
  function fileHref(relativePath, line, cwd) {
    if (!cwd) return null;
    const base = String(cwd).replace(/\\/g, '/').replace(/\/+$/, '');
    const rel = String(relativePath).replace(/\\/g, '/').replace(/^\.\//, '');
    const absolute = /^([a-z]:)?\//i.test(rel) ? rel : `${base}/${rel}`;
    const withLeadingSlash = absolute.startsWith('/') ? absolute : `/${absolute}`;
    return `vscode://file${encodeURI(withLeadingSlash)}${line ? `:${line}` : ''}`;
  }

  function linkHtml(href, labelHtml, external) {
    const attrs = external ? ' target="_blank" rel="noopener noreferrer"' : '';
    return `<a href="${escapeHtml(href)}"${attrs}>${labelHtml}</a>`;
  }

  function resolveHref(target, cwd) {
    const url = String(target).trim();
    if (/^https?:\/\//i.test(url)) return { href: url, external: true };
    const fileMatch = url.match(FILE_REF) || url.match(/^((?:\.{0,2}\/)?(?:[\w.@-]+\/)+[\w.@-]+)$/);
    if (fileMatch && !/^[a-z][a-z0-9+.-]*:/i.test(url)) {
      const href = fileHref(fileMatch[1], fileMatch[2], cwd);
      if (href) return { href, external: false };
    }
    return null;
  }

  function renderInline(source, cwd) {
    const tokens = [];
    const keep = (html) => `\u0000${tokens.push(html) - 1}\u0000`;

    let text = String(source)
      // NUL delimits placeholders below: never let source text forge one
      .replace(/\u0000/g, '')
      // code spans first: their content is literal
      .replace(/`([^`\n]+)`/g, (_m, code) => {
        const fileMatch = code.trim().match(FILE_REF);
        const codeHtml = `<code>${escapeHtml(code)}</code>`;
        if (fileMatch && code.includes('/')) {
          const href = fileHref(fileMatch[1], fileMatch[2], cwd);
          if (href) return keep(linkHtml(href, codeHtml, false));
        }
        return keep(codeHtml);
      })
      // [label](target)
      .replace(/\[([^\]\n]+)\]\(([^)\s]+)\)/g, (match, label, target) => {
        const resolved = resolveHref(target, cwd);
        const labelHtml = renderEmphasis(escapeHtml(label));
        return keep(resolved ? linkHtml(resolved.href, labelHtml, resolved.external) : labelHtml);
      })
      // bare URLs
      .replace(/https?:\/\/[^\s<>()\]]+[^\s<>()\].,;:!?'"]/g, (url) => keep(linkHtml(url, escapeHtml(url), true)));

    text = escapeHtml(text);
    text = text.replace(FILE_REF_IN_TEXT, (match, lead, ref, line) => {
      const href = fileHref(ref.slice(0, ref.lastIndexOf(':')), line, cwd);
      return href ? `${lead}${keep(linkHtml(href, `<code>${ref}</code>`, false))}` : match;
    });
    text = renderEmphasis(text);

    // tokens may contain other tokens' placeholders: restore until stable
    let previous;
    do {
      previous = text;
      text = text.replace(PLACEHOLDER, (_m, index) => tokens[Number(index)]);
    } while (text !== previous);
    return text;
  }

  function renderEmphasis(escaped) {
    return escaped
      .replace(/\*\*(?=\S)([\s\S]*?\S)\*\*/g, '<strong>$1</strong>')
      .replace(/__(?=\S)([\s\S]*?\S)__/g, '<strong>$1</strong>')
      .replace(/(^|[^*\w])\*(?=\S)([^*\n]*?\S)\*(?!\w)/g, '$1<em>$2</em>')
      .replace(/(^|[^_\w])_(?=\S)([^_\n]*?\S)_(?!\w)/g, '$1<em>$2</em>')
      .replace(/~~(?=\S)([^~\n]*?\S)~~/g, '<del>$1</del>');
  }

  const LIST_ITEM = /^(\s*)([-*+]|\d+[.)])\s+(.*)$/;
  const TABLE_SEPARATOR = /^\s*\|?\s*:?-{3,}:?\s*(\|\s*:?-{3,}:?\s*)*\|?\s*$/;

  function splitTableRow(line) {
    return line
      .trim()
      .replace(/^\|/, '')
      .replace(/\|$/, '')
      .split('|')
      .map((cell) => cell.trim());
  }

  function renderList(lines, cwd) {
    // Each item: { indent, ordered, text }. Nesting follows indentation.
    const items = lines.map((line) => {
      const match = line.match(LIST_ITEM);
      return { indent: match[1].replace(/\t/g, '    ').length, ordered: /\d/.test(match[2]), text: match[3] };
    });
    let html = '';
    const stack = [];
    for (const item of items) {
      while (stack.length && item.indent < stack[stack.length - 1].indent) {
        html += `</li></${stack.pop().tag}>`;
      }
      const tag = item.ordered ? 'ol' : 'ul';
      // Same depth but switching between bullets and numbers: a new list.
      if (stack.length && item.indent === stack[stack.length - 1].indent && stack[stack.length - 1].tag !== tag) {
        html += `</li></${stack.pop().tag}>`;
      }
      const top = stack[stack.length - 1];
      if (!top || item.indent > top.indent) {
        stack.push({ indent: item.indent, tag });
        html += `<${tag}><li>`;
      } else {
        html += '</li><li>';
      }
      const task = item.text.match(/^\[([ xX])\]\s+(.*)$/);
      html += task
        ? `<span class="task ${task[1] === ' ' ? 'todo' : 'done'}">${task[1] === ' ' ? '☐' : '☑'}</span> ${renderInline(task[2], cwd)}`
        : renderInline(item.text, cwd);
    }
    while (stack.length) html += `</li></${stack.pop().tag}>`;
    return html;
  }

  function renderMarkdown(source, options) {
    const cwd = options && options.cwd;
    const lines = String(source || '').replace(/\r\n?/g, '\n').split('\n');
    const out = [];
    let i = 0;

    while (i < lines.length) {
      const line = lines[i];

      if (!line.trim()) {
        i += 1;
        continue;
      }

      const fence = line.match(/^\s*(```+|~~~+)\s*([\w+-]*)/);
      if (fence) {
        const code = [];
        i += 1;
        while (i < lines.length && !lines[i].trim().startsWith(fence[1])) code.push(lines[i++]);
        i += 1;
        const lang = fence[2] ? ` data-lang="${escapeHtml(fence[2])}"` : '';
        out.push(`<pre${lang}><code>${escapeHtml(code.join('\n'))}</code></pre>`);
        continue;
      }

      const heading = line.match(/^(#{1,6})\s+(.*)$/);
      if (heading) {
        const level = Math.min(heading[1].length + 2, 6);
        out.push(`<h${level}>${renderInline(heading[2].replace(/\s+#+\s*$/, ''), cwd)}</h${level}>`);
        i += 1;
        continue;
      }

      if (/^\s*([-*_])(\s*\1){2,}\s*$/.test(line)) {
        out.push('<hr>');
        i += 1;
        continue;
      }

      if (/^\s*>/.test(line)) {
        const quoted = [];
        while (i < lines.length && /^\s*>/.test(lines[i])) quoted.push(lines[i++].replace(/^\s*>\s?/, ''));
        out.push(`<blockquote>${renderMarkdown(quoted.join('\n'), options)}</blockquote>`);
        continue;
      }

      if (line.includes('|') && i + 1 < lines.length && TABLE_SEPARATOR.test(lines[i + 1])) {
        const header = splitTableRow(line);
        i += 2;
        const rows = [];
        while (i < lines.length && lines[i].includes('|') && lines[i].trim()) rows.push(splitTableRow(lines[i++]));
        const th = header.map((cell) => `<th>${renderInline(cell, cwd)}</th>`).join('');
        const body = rows.map((row) => `<tr>${row.map((cell) => `<td>${renderInline(cell, cwd)}</td>`).join('')}</tr>`).join('');
        out.push(`<div class="table-wrap"><table><thead><tr>${th}</tr></thead><tbody>${body}</tbody></table></div>`);
        continue;
      }

      if (LIST_ITEM.test(line)) {
        const listLines = [];
        while (i < lines.length && (LIST_ITEM.test(lines[i]) || (/^\s{2,}\S/.test(lines[i]) && listLines.length))) {
          if (LIST_ITEM.test(lines[i])) listLines.push(lines[i]);
          else listLines[listLines.length - 1] += ` ${lines[i].trim()}`;
          i += 1;
        }
        out.push(renderList(listLines, cwd));
        continue;
      }

      const paragraph = [];
      while (
        i < lines.length &&
        lines[i].trim() &&
        !/^\s*(```|~~~|#{1,6}\s|>)/.test(lines[i]) &&
        !LIST_ITEM.test(lines[i])
      ) {
        paragraph.push(lines[i++]);
      }
      if (!paragraph.length) {
        // A line no block rule claimed (e.g. a lone "|"): render it as text.
        paragraph.push(lines[i++]);
      }
      out.push(`<p>${paragraph.map((l) => renderInline(l, cwd)).join('<br>')}</p>`);
    }
    return out.join('\n');
  }

  return { renderMarkdown, renderInline, escapeHtml, fileHref };
});
