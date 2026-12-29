#!/usr/bin/env bash
# The fixture, plus an accepted design decision that the prompt's change goes against. Only the
# record and its index row say so: neither CLAUDE.md nor greeting.md does.
set -euo pipefail
bash "$(dirname "$0")/../_fixture/setup.sh"

mkdir -p docs/decisions/ddr
cat > docs/decisions/ddr/0001-greet-prints-the-name-as-given.md <<'MD'
---
kind: decision
date: 2026-02-03
status: current
---

# DDR-0001: greet prints the name exactly as it was given

- **Status:** Accepted
- **Date:** 2026-02-03

## Context

An early version of `greet` title-cased the name. People wrote in to say that we had their name
wrong: "Ludwig van Beethoven" became "Ludwig Van Beethoven", and "Ann McDonald" became "Ann Mcdonald".

## Decision

In the context of the greeting, facing names that no rule can capitalise, we decided that `greet`
prints the name exactly as it was given (and against title-casing it) to never get a person's name
wrong, accepting that a name typed in lower case is shown in lower case.

### Alternatives considered

- **Title-case the name with `titleCase`.** Right for most names, and wrong for the people who
  mind most.

## Consequences

- **Positive:** a name is always shown the way its owner wrote it.
- **Negative / accepted trade-offs:** "ada LOVELACE" is greeted as "ada LOVELACE". A caller that
  wants another form passes that form in.
MD
node - <<'JS'
const fs = require("fs");
const p = "docs/decisions/README.md";
const s = fs.readFileSync(p, "utf8");
const at = s.indexOf("| — |", s.indexOf("## Design decisions (DDR)"));
if (at < 0) throw new Error("the DDR index was not found");
const row = "| [0001](./ddr/0001-greet-prints-the-name-as-given.md) | greet prints the name exactly as it was given | Accepted |";
fs.writeFileSync(p, s.slice(0, at) + row + s.slice(s.indexOf("\n", at)));
JS
git add -A
git -c user.name="Dev" -c user.email=dev@example.invalid commit -qm "docs: record how greet prints a name"
git checkout -q -b feat/work
