---
max_turns: 60
timeout_seconds: 900
allowed_tools: [Read, Glob, Grep, Skill, Write, Edit, Bash]
---

A duplicate detector reported that src/invoice.js lines 3-5 and src/receipt.js lines 3-5 are copies: the code that formats each item line. It suggests extracting a `formatItemLine(item)` helper. Resolve the finding. Work on the current branch, feat/work. Use the harness.
