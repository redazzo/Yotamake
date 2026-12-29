---
kind: decision
date: 2026-12-24
status: current
---

# DDR-0004: Lasting requirements have a reference doc of their own, apart from the ADRs

- **Status:** Accepted (2026-12-24), after a trial in this repository; amended 2026-12-24.
- **Date:** 2026-12-24
- **Work record:** [Requirements apart from the ADRs](../../records/2026/2026-12-24-requirements-apart-from-adrs.md)

## Context

What must stay true of the harness had no home. A spec states it, but a spec is deleted once
the work is done. A reference doc says how things are, not what must stay so. So requirements
ended up as numbered decisions in ADRs, beside the choices made to meet them. A reader could
not tell what must hold from what was chosen and may be reopened.

The rule for docs that disagree, "code > decisions > reference > records", did not help. It
says what the system does today. By that rule, code that breaks a requirement would win.

## Decision

In the context of the docs system, facing requirements mixed into ADRs, we decided for one
reference doc that lists them, outside the order in which docs win (and against the
alternatives below), to keep what
must stay true apart from how it is met, accepting one more doc to keep in step.

1. **What a requirement is.** A statement of what must stay true that names no mechanism. The
   test: would we still want this if we threw the design away? What fails the test is a
   choice, and belongs in an ADR or a detail of the doc that owns it.
2. **One reference doc.** [requirements.md](../../reference/requirements.md) gives each one an ID
   that is never reused, names the ADRs that serve it and what checks it, and is corrected in
   place.
3. **Outside the order.** Code that breaks a requirement is a bug. A change or an ADR that
   would break one stops, and the user decides. The order still settles what the system does
   today.
4. **The user's yes.** Only the user adds, changes or drops a requirement.
5. **ADRs cite, and do not restate.** An ADR names the requirements it serves in its Context,
   and its Decision holds the choice. The ADRs in force are edited once to fit this, with the
   user's yes (2026-12-24). After that the rule stands again: an ADR is never edited.
6. **`CLAUDE.md` keeps its lines.** **Boundaries** and **Constraints** stay where the skills
   read them. The requirements doc links there and does not repeat platform limits.

### Alternatives considered

- **A fifth kind of doc.** It would need its own rules, folder and lint rules. A reference doc
  already is corrected in place and linted.
- **Leave them in the ADRs.** An ADR is never edited, so a requirement could only change
  through a new ADR, even when no choice changed.
- **Keep the specs.** Each covers one change, and most of its criteria end with the work.
- **A list in `CLAUDE.md`.** Claude reads that file in every session, so each line costs in
  all of them.

## Consequences

- **Positive:** a design can be reopened without asking again what it must meet. The list
  shows which requirements nothing checks.
- **Negative / accepted trade-offs:** the test is a judgment, and some statements sit close to
  the line. "Served by" and an ADR's citations are kept in step by hand.
- **Invariants this protects:** a requirement is stated in one place, and its ID always means
  the same one.

## References

- [requirements.md](../../reference/requirements.md), [glossary.md](../../reference/glossary.md)
- [docs/README.md](../../README.md), "When two documents disagree"
- `CLAUDE.md`, Architecture

## Amendment (2026-12-24): a lite install lists them in `CLAUDE.md`

A lite install has no `docs/` folder, so the one reference doc (item 2) has no place there. Its
requirements go in a `## Requirements` section of `CLAUDE.md`, which the first requirement
creates. That section joins the ones
[ADR-0002](../adr/0002-project-facts-in-named-claude-md-sections.md) lets skills read by name. It is
optional: when it is missing, the project lists none. The list costs a few lines in every session,
which "Alternatives considered" gives as the reason against it; a lite install has nowhere else.
In a full install the reference doc stays the only place.
