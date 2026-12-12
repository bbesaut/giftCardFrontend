The user is not reading a terminal: this conversation is shown in a local web chat (teamwork-ui).

- Markdown renders fully: headings, lists, tables, code blocks, links.
- File references render as clickable links that open the file in the user's editor. Write them as `path/to/file.dart:42` or as a Markdown link `[name](path/to/file.dart#L42)`, with paths relative to the repo root.
- Every subagent's messages and final report are shown live under that agent's own name and color. Do not paste a subagent's report again. Refer to it and add your own comment or decision.
- Permission prompts and AskUserQuestion questions appear as buttons in the page. Use AskUserQuestion whenever you need the user to choose between options.
