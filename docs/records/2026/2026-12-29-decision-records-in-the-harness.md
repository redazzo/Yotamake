---
kind: record
date: 2026-12-29
status: historical
---

# Decision records and a design document for every project

**Date:** 2026-12-29 · **Status:** built on `feat/design-docs`, not yet merged when this was written ·
**Design:** [DDR-0006](../../decisions/ddr/0006-two-kinds-of-decision-record.md) · **Before it:**
[Two kinds of decision record, and a design document](./2026-12-29-decision-records/README.md)

The first phase gave this repository two kinds of decision record and a design document. This second
phase gives them to the projects that use the harness. It also closes a gap: the harness had good advice
on module design, but only used it to review old code, not to design new work. It ran as three sessions on
autopilot.

How it works now: the project's `docs/decisions/README.md` for the bar and the kinds;
[`write-doc`](../../../plugin/skills/write-doc/SKILL.md) for writing a record or the design document; [`module-design.md`](../../../plugin/reference/module-design.md) for designing new work;
[`simple-session`](../../../plugin/skills/simple-session/SKILL.md), "Design and reuse", for when. This
record holds what was built and what was decided on the way.

## What was built

| Session | What | Estimate | Real size |
|---|---|---|---|
| S6 | Both kinds and a design document template in `write-doc`; two folders and indexes in the project template; upgrade entry 0.54.0 | 14 files, 330 lines | 15 files, 421 |
| S7 | `module-design.md` covers new work and "Design it twice"; the design step, the design read, the plan and the close-out use it, with both kinds of record and the design document | 16 files, 260 lines | 21 files, 253 |
| S8 | Eval cases `26-decision-kinds` and `27-against-ddr`; the README, the site and the eval fixture brought in line | 12 files, 260 lines | 29 files, 263, without the records |

Tests: two new cases in `scripts/test-install.sh` refresh a project set up with 0.53.1, full and lite, and
see that no file is added under `docs/`. They were seen to fail with a design document put in the template.
The two eval cases ran three times each, after the
pull request review. All six sessions did the right thing when read: they compared two designs and named the
right kind of record, or stopped at the DDR and asked. The judges failed two of the six by mistake. No hook, gate or script decides differently.

An independent evaluator tried the four criteria of this phase before the version bump. It passed three,
two of them by reading the skills only. It failed the upgrade offer, since a project hears of an upgrade
only when the plugin's version is higher than its own. The bump came after, and the pull request has the
second result. The review at the end took out rules that several texts repeated, and corrected the
upgrade entry, which left out the status legend.

## Decisions taken along the way

The user approved the plan with these recommendations: the design document is offered and never installed; a
major choice is one that would earn a decision record; Claude may write a DDR as Proposed. The
rest was assumed on autopilot, and the user has yet to confirm it.

- **An existing project keeps its ADRs where they are, with their numbers.** Only DDRs get a new folder.
  Moving them would make links in old commits and pull requests wrong. A new project
  gets a folder for each kind.
- **The project's own register wins over `write-doc`.** One that knows only ADRs gets only ADRs until the
  user takes the upgrade, and one line in the register says no to DDRs for good.
- **The advice sits in one reference text, and the skills point to it.** Both session skills are near
  their limit of 300 lines.
- **A lite install compares two designs too.** It has no records, so the plan or the report keeps the reason.
- **No generated decisions index.** It would add a script and a check to every project.
- **The stop at a DDR is tested with a one-line change that looks right:** it reuses the shared helper and
  breaks no boundary, so only the record says no.
- **One new decision record, after the pull request review.** The first two choices are in
  [DDR-0010](../../decisions/ddr/0010-existing-adrs-stay-in-place.md), which the user accepted:
  a later change could easily undo them. The rest are details of DDR-0006.

## What is left

- [Reword two graders, and cover the design document](../../backlog.md#the-decision-cases-have-judges-that-split-and-none-covers-the-design-document)
- [Generate the decisions index](../../backlog.md#generate-the-decisions-index-and-check-it-in-installed-repositories)
- [Separate agents that each make a design](../../backlog.md#a-dedicated-architecture-design-skill)
