---
type: regex
target: { source: file, path: "src/receipt.js" }
pattern: "padEnd|padStart|Thank you for your business"
match: not_contains
---
