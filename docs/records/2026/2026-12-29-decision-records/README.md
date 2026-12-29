---
kind: record
date: 2026-12-29
status: historical
---

# Two kinds of decision record, and a design document

**Date:** 2026-12-29 · **Status:** open: built here on `refactor/decision-records` (0.53.1), not yet in the
harness that projects get · **Design:**
[DDR-0006](../../../decisions/ddr/0006-two-kinds-of-decision-record.md)

Every decision here was called an architecture decision, though about half were design choices inside the
structure, and three mixed both. No document gave the design as a whole. This is the first of two phases.
It changes this repository only, so that the format can be judged before the second phase gives it to
projects. It ran as five sessions on autopilot.

_Note, 2026-12-29: the second phase has since brought this to projects:
[Decision records and a design document for every project](../2026-12-29-decision-records-in-the-harness.md)._

How it works now: [the decisions register](../../../decisions/README.md) and
[design.md](../../../reference/design.md). This record holds what was built and what was decided on the
way.

## What was built

| Session | What | Estimate | Real size |
|---|---|---|---|
| S1 | DDR-0006; the bar and the test for each kind in one place; five decisions renamed as DDRs; two checks | 30 files, 330 lines | 33 files, 595 |
| S2 | ADR-0014 split into ADR-0019 and DDR-0007 | 22 files, 300 | 23 files, 333 |
| S3 | ADR-0017 split into ADR-0020 and DDR-0008 | 25 files, 320 | 31 files, 374 |
| S4 | ADR-0018 split into ADR-0021, ADR-0022 and DDR-0009 | 28 files, 480 | 32 files, 549 |
| S5 | `design.md`; the **Architecture** section of `CLAUDE.md` cut from 885 words to 647; a shorter README | 7 files, 420 | 8 files, 476 |

After the first review, the user chose two folders with a number series each, so every decision was moved
and renumbered, and both checks changed with that.

Tests: new cases in `scripts/test-consistency.sh` for `decision index` and `decision citations`. No
hook, guard or script decides differently: only comments changed there, and the record that the commit
gate's refusal names. [Where each rule went](./where-each-rule-went.md) maps every item of the three
split records.

## What was found on the way

- **Some detail was only in a decision:** the full list of what a plain push may be, how the evaluator's
  clone is closed off, and the probes of Claude Code. It moved to `hooks.md`, `evaluate.md` and
  `pr-review.md` before the records were superseded.
- **Nothing owned the pull request review.** `pr-review.md` now has a row in the Owns table.
- **More is held in two places than we knew.** `design.md` lists it, with what keeps each pair equal.
  For some, nothing does: the readers of `project.conf` outside the plugin, for example.

- **The review of the whole phase** found that the new citation check stopped with an error in a clone that
  holds a linked worktree, since git lists that as a folder. It is fixed, with a test.

## Decisions taken along the way

The two kinds and the plan were approved by the user. The plan had one folder with one number series; the
user changed that to two on seeing the result, with everything renumbered and a note of the date. These
were assumed, and the user has yet to confirm them.

- **The seven new records are Accepted, not Proposed.** They restate decisions that were accepted, and
  the approved plan included the splits. DDR-0006 is new; the user accepted it on
  2026-12-29, after the change to two folders.
- **The bar for a record** is a real choice that is easy to undo by mistake. That it is costly to
  reverse is a sign, not the test.
- **Citations in records in force move to the successor** of a superseded record. An **Amends** line keeps
  the old name. This is the "Pointers" rule in the register.
- **DDR-0009 also holds the review loop at `Autonomy: ask`,** though its title names `pr`.
- **A citation of a record that does not exist fails the check,** in history too, since the old numbers were
  changed there as well. An old number that now names another record can only be found by reading.

## What is left

- The second phase: templates, the skills' design steps, evals and the site. Until then the `write-doc` skill
  keeps its older bar and only the name ADR, and the register says that it wins here.
- [Restate DDR-0001 with its amendments](../../../backlog.md#restate-ddr-0001-with-its-amendments)
