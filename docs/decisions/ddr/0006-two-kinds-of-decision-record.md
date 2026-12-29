---
kind: decision
date: 2026-12-29
status: current
---

# DDR-0006: Decisions are recorded as architecture or design decisions, beside one design document

- **Status:** Accepted (2026-12-29)
- **Date:** 2026-12-29
- **Work record:** [Two kinds of decision record](../../records/2026/2026-12-29-decision-records/README.md)
- **Amends:** [DDR-0004](./0004-requirements-apart-from-decisions.md): where it says "ADR" for
  decisions in general, it now means either kind. Its item 5 gets a second one-time edit, of
  names and numbers only.
- **Builds on:** [ADR-0002](../adr/0002-project-facts-in-named-claude-md-sections.md) (`CLAUDE.md` holds
  the facts skills read, so it keeps the design rules).

## Context

Every decision here was called an architecture decision record (ADR). Of the 13 in force on
2026-12-29, five change the structure of the harness, five are choices inside it, and three mix
both. So the name did not tell a reader which decisions shape the system. The mixed ones are also the
longest, and later decisions amend them most.

The bar for writing one was given twice, in two ways. `docs/decisions/README.md` asked whether the
choice is costly to reverse. The `write-doc` skill asked for three things, and that was only one.

No document gave the design as a whole. It was spread over **Architecture** in `CLAUDE.md`,
`README.md` and `docs/reference/hooks.md`. The decisions say why each part is there, but a reader had to
put the parts together from all of them.

## Decision

In the context of the docs system, facing decisions of two sorts under one name and a design written
down nowhere as a whole, we decided for two kinds of decision record, each in a folder and a number
series of its own, and one design document (and against the alternatives below), to let a reader find what
shapes the system first, accepting that someone must judge the kind and that a wrong one is costly to
correct.

1. **Two kinds.** An architecture decision record (ADR) changes the system's parts, their boundaries,
   or what they depend on. A design decision record (DDR) is a choice within that structure.
2. **One test, with one owner.** `docs/decisions/README.md` holds the test for writing a record at all
   and the test for its kind.
3. **Two folders, each with its own number series.** `docs/decisions/adr/` and `docs/decisions/ddr/` both
   count from 0001. One `README.md` above them holds the rules and an index for each. A number alone names
   two records, so a citation always has the kind (`DDR-0006`). `scripts/check` keeps the
   folder, heading, index and citations in step.
4. **One kind for each record.** A decision that is both is written as two records that link each other.
5. **The same rules for both.** Both bind: a change that goes against either stops and asks. Both are
   superseded, amended or withdrawn in the same way, and one kind may supersede the other.
6. **Everything is renumbered once, on 2026-12-29.** That covers superseded records too, and every citation
   in this repository. The register keeps a table of old and new numbers for what cannot be changed:
   commit messages, pull requests and older releases. Superseded records are history and all stay
   ADRs, whatever they hold.
7. **A design document beside them.** [design.md](../../reference/design.md) says what the parts are, what each hides
   and how they work together now. It is a reference doc, corrected in place. It links to the records
   for the reasons, and `CLAUDE.md` keeps the rules a change must follow.

### Alternatives considered

- **One folder and one number series, with the kind as a label.** A number would name one record only, and
  a wrong kind would be a one-word fix. But the folder would not show which decisions shape the system.
- **Two series that keep the old numbers.** Old citations would stay right, but both series would have gaps
  that a reader cannot explain.
- **Only ADRs, with design choices left to work records.** A work record is a snapshot that nothing
  later has to follow, so a choice there is easily undone by accident.
- **Keep one name for both.** It costs nothing, but a reader still cannot tell which decisions shape
  the system.
- **Put the whole design in `CLAUDE.md`.** Claude reads that file in every session, so each line costs
  in all of them.

## Consequences

- **Positive:** a reader can start with the few records that shape the system. A mixed decision gets
  split, so each record is shorter.
- **Negative / accepted trade-offs:** the kind is a judgment, and some records sit close to the line.
  Correcting a kind means a new number and a moved file, with every citation. A citation with the wrong kind
  is only caught when that kind has no such number. An old number read without the table names another
  record. A session has to open the design document, since `CLAUDE.md` only links to it.
- **Invariants this protects:** a kind and a number together always mean the same decision. Each decision in
  force is of one kind.

## References

- [The register](../README.md), "Which kind" and "Supersede or amend"
- [glossary.md](../../reference/glossary.md), Docs
- `scripts/consistency.mjs`, `decision index` and `decision citations`
