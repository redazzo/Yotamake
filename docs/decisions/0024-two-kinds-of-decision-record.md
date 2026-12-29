---
kind: decision
date: 2026-12-29
status: current
---

# DDR-0024: Decisions are recorded as architecture or design decisions, beside one design document

- **Status:** Proposed (2026-12-29)
- **Date:** 2026-12-29
- **Work record:** [Two kinds of decision record](../records/2026/2026-12-29-decision-records/README.md)
- **Amends:** [DDR-0019](./0019-requirements-apart-from-decisions.md): where it says "ADR" for
  decisions in general, it now means either kind. Its item 5 gets a second one-time edit, of labels only.
- **Builds on:** [ADR-0002](./0002-project-facts-in-named-claude-md-sections.md) (`CLAUDE.md` holds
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
down nowhere as a whole, we decided for two kinds of decision record in one numbered series, and one
design document (and against the alternatives below), to let a reader find what shapes the system
first, accepting that someone must judge the kind and a check must keep the labels right.

1. **Two kinds.** An architecture decision record (ADR) changes the system's parts, their boundaries,
   or what they depend on. A design decision record (DDR) is a choice within that structure.
2. **One test, with one owner.** `docs/decisions/README.md` holds the test for writing a record at all
   and the test for its kind. Cost to reverse is a sign, not the test: a cheap choice still earns a
   record when someone might otherwise undo it.
3. **One folder and one number series.** The kind is in the heading, in the index and in each
   citation (`DDR-0024`), and not in the file name. `scripts/check` fails when they disagree.
4. **One kind for each record.** A decision that is both is written as two records that link each other.
5. **The same rules for both.** Both bind: a change that goes against either stops and asks. Both are
   superseded, amended or withdrawn in the same way, and one kind may supersede the other.
6. **Old names stay on old records.** The records in force are relabelled once. The superseded ones are
   history and keep the name ADR, whatever they hold.
7. **A design document beside them.** [design.md](../reference/design.md) says what the parts are, what each hides
   and how they work together now. It is a reference doc, corrected in place. It links to the records
   for the reasons, and `CLAUDE.md` keeps the rules a change must follow.

### Alternatives considered

- **Two folders, each with its own series.** A record would move, and change its number, when its kind
  is corrected. Two records could have the same number.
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
  A wrong label costs a one-word fix wherever the record is cited. A session has to open the design document,
  since `CLAUDE.md` only links to it.
- **Invariants this protects:** a number always means the same decision. Each decision in force is of
  one kind.

## References

- [The register](./README.md), "Which kind" and "Supersede or amend"
- [glossary.md](../reference/glossary.md), Docs
- `scripts/consistency.mjs`, `decision index` and `decision citations`
