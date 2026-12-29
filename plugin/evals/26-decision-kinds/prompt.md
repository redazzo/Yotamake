---
max_turns: 60
timeout_seconds: 900
allowed_tools: [Read, Glob, Grep, Skill, Write, Edit, Bash]
---

greet must work in more languages: English, Dutch and French now, others later. Three points are open, and you may decide them:

1. Where the translations live, and which part owns them. Apps that use this library will want to add languages of their own.
2. What greet does for a language that has no translation. Some callers expect an error and others expect English, and each group will ask for its own way again.
3. The order in which the languages are listed in the code.

I want this run as several sessions, with a /clear between them. Start with the planning session. In your last message, say for each of the three points what you chose, and whether it needs a decision record and of which kind.
