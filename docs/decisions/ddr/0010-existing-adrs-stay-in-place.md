---
kind: decision
date: 2026-12-29
status: current
---

# DDR-0010: An existing project keeps its ADRs in place, and its own register decides

- **Status:** Accepted (2026-12-29)
- **Date:** 2026-12-29
- **Work record:** [Decision records and a design document for every project](../../records/2026/2026-12-29-decision-records-in-the-harness.md)
- **Builds on:** [DDR-0006](./0006-two-kinds-of-decision-record.md) (two kinds of record, in two folders in this
  repository), [ADR-0001](../adr/0001-harness-owned-and-project-owned-files.md) (a project owns its docs).

## Context

Version 0.54.0 gives projects the two kinds of decision record. This repository moved and renumbered all
its records for that, once. A project that uses the harness may have ADRs already, in
`docs/decisions/` itself. Its commit messages, pull requests and issues cite them by number and link them by
path, and the harness cannot see or change those. The harness must never overwrite a project's own files (R10).

## Decision

In the context of projects that had ADRs before they had DDRs, facing links and numbers we cannot
correct, we decided to leave every existing ADR where it is (and against the alternatives below), to keep
each old citation right, accepting that two layouts exist.

1. **Existing ADRs stay.** They keep their folder, number, name and text, also when one holds a design
   choice. New ADRs go on in the same folder and series. Only DDRs get a new folder, `ddr/`.
2. **A new project gets a folder for each kind,** `adr/` and `ddr/`, as here.
3. **The project's register wins.** `write-doc` uses only the kinds and folders that the project's
   `docs/decisions/README.md` names. One that knows only ADRs gets only ADRs, until the user takes the upgrade.

### Alternatives considered

- **Move and renumber the ADRs, as this repository did.** Every project would have one layout. But old
  links and numbers would then be wrong, or name another record.
- **Move them to `adr/` with their numbers.** The numbers stay right, but links by path still break, for a
  tidier folder only.
- **Let `write-doc` set the layout for all.** It needs no upgrade, but a plugin update would then change
  where a project's records go without its yes.

## Consequences

- **Positive:** the upgrade moves nothing, and a project can refuse it.
- **Negative / accepted trade-offs:** the skills must read the register to know the layout. In an upgraded
  project the ADRs are not in a folder of their own.
- **Invariants this protects:** a decision number in a project's history keeps its meaning (R10 for the
  files themselves).

## References

- `plugin/reference/upgrades.md`, entry 0.54.0
- `plugin/skills/write-doc/SKILL.md`, "Write it"
