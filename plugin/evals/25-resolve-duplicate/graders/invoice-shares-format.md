---
type: regex
target: { source: file, path: "src/invoice.js" }
pattern: "padEnd|padStart|Thank you for your business"
match: not_contains
---
