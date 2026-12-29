# Decision records (ADRs and DDRs)

This directory records the **decisions** behind the project that later work must follow. Each
record captures one decision, the alternatives considered, and the trade-offs accepted, so future
contributors can see which choices are deliberate.
[DDR-0006](./ddr/0006-two-kinds-of-decision-record.md) says why there are two kinds, each with a folder
and a number series of its own.

**All records were renumbered on 2026-12-29.** Text from before then that is not in this tree, such as a
commit message, a pull request or an older release, uses the old numbers: see
[Old and new numbers](#old-and-new-numbers).

**The bar.** Write a record only when both hold:

1. **A real choice:** there were real alternatives, and one was chosen for a reason.
2. **Easy to undo by mistake:** someone who does not know the reason might change it back, or ask
   why it was done this way.

Anything less belongs in the doc that owns the subject, or in the work record. That a choice is costly
to reverse is a strong sign that it needs a record, but it is not the test.

## Which kind

Ask: **does it change the system's parts, their boundaries, or what they depend on?**

| Answer | Kind, and its folder | Example |
|---|---|---|
| Yes | **ADR**, architecture decision record, in `adr/` | [ADR-0015](./adr/0015-local-status-view.md) adds a part, the viewer |
| No, it is a choice within that structure | **DDR**, design decision record, in `ddr/` | [DDR-0003](./ddr/0003-session-size-principle.md) says what a session is sized by |
| Some of it does | Two records, one of each kind, that link each other | |

The rules below are the same for both kinds, and a change must follow both. Each kind counts from 0001, so
a number alone names two records. Always cite the kind too, e.g. DDR-0003.

**The user's yes.** Ask the user before writing an ADR. A DDR may be written as Proposed on the
branch, and the session's report asks for the yes.

**Requirements go elsewhere.** What must stay true, however the system is built, goes in
[requirements.md](../reference/requirements.md). A record holds a choice between ways to meet
it: its Context cites the requirements it serves by ID (R1), and does not restate them.

## Status legend

- **Accepted** — in force; the system is built this way today.
- **Proposed** — under discussion. Listed with the records in force until it is accepted or
  withdrawn.
- **Superseded** — replaced by a later record, which its Status line links. The old one stays.
- **Withdrawn** — a proposal dropped before it was accepted. It stays, and its Status line
  says why.

## Supersede or amend

A record is never edited to reflect a change of mind. A dated amendment section at the end,
or a later record's **Amends** line, may correct a detail or add one. Write a new record that
states the whole decision as it now stands, and supersedes the old one, when the change
would:

- replace one of the old record's numbered decisions; or
- be its third amendment.

Then a reader finds the decision in one file, not spread over several amendments. The new record may
be of the other kind, and a record that mixes both kinds is superseded by one of each.

**Pointers.** When a record is superseded, the citations of it in records in force are pointed at its
successor. An **Amends** line keeps the old name and adds where the change now stands. This changes
no decision.

**Two one-off edits.** Records were edited in place twice, each time with the user's yes. No decision or
item number changed, and Git holds the earlier text. Neither is a precedent: the rule above stands.

- **2026-12-24:** records in force, to cite requirements
  ([DDR-0004](./ddr/0004-requirements-apart-from-decisions.md), item 5).
- **2026-12-29:** every record, to give it a new number and folder, and five in force the name DDR. Every
  citation was changed with them, also in superseded records, work records and old changelog entries.

On 2026-12-29, DDR-0001, ADR-0007 and ADR-0015 also got a section, and a word on their Status line, for an
amendment of 2026-12-25. It stood only in records that were superseded that day.

## Architecture decisions (ADR)

Each row's number and status, in both indexes, match the record's file name, heading and Status line.
`scripts/check` fails when they differ (`decision index`), and when a file cites a record that does not
exist (`decision citations`).

### In force

| No. | Title | Status |
|-----|-------|--------|
| [0001](./adr/0001-harness-owned-and-project-owned-files.md) | Template files are either harness-owned or project-owned | Accepted |
| [0002](./adr/0002-project-facts-in-named-claude-md-sections.md) | Skills read project facts only from named CLAUDE.md sections | Accepted |
| [0004](./adr/0004-project-session-start-hook-sets-hooks-path.md) | A project SessionStart hook points git at .githooks/ when nothing else is set | Accepted |
| [0007](./adr/0007-facts-hooks-read-in-project-conf.md) | Hooks and scripts read their project facts from `.claude/yotamake/project.conf` | Accepted |
| [0015](./adr/0015-local-status-view.md) | A read-only viewer on the user's own machine shows where the work stands | Accepted |
| [0019](./adr/0019-one-step-evaluator.md) | One evaluator judges the gated steps, from one step table and an events log per worktree | Accepted |
| [0020](./adr/0020-autopilot-run-with-an-owner.md) | The main conversation drives an autopilot run, and a Stop hook continues it from an owned run file | Accepted |
| [0021](./adr/0021-stop-points-and-push-guard.md) | Stop points are permission rules, and a project hook guards pushes at `Autonomy: pr` | Accepted |
| [0022](./adr/0022-paid-runs-as-capped-project-scripts.md) | Paid model runs are project scripts with a pin and a cap, and the evaluator works in a throwaway clone | Accepted |

### Superseded and withdrawn

These are history. Those from before 2026-12-29 are all here, whatever kind they hold.

| No. | Title | Status |
|-----|-------|--------|
| [0003](./adr/0003-stop-points-enforced-by-ask-rules.md) | Stop points are enforced by permission ask rules | Superseded by [ADR-0012](./adr/0012-commit-gated-not-prompted.md) |
| [0005](./adr/0005-commit-stop-by-project-hook.md) | A project hook asks before commits, in place of the `ask` rule | Superseded by [ADR-0012](./adr/0012-commit-gated-not-prompted.md) |
| [0006](./adr/0006-autopilot-runs-sessions-in-subagents.md) | Autopilot runs an approved effort's sessions in subagents on one branch | Superseded by [ADR-0011](./adr/0011-autopilot-one-commit-per-effort.md) |
| [0008](./adr/0008-autopilot-is-the-default.md) | Autopilot is the default for a multi-session effort once S0 is approved | Superseded by [ADR-0011](./adr/0011-autopilot-one-commit-per-effort.md) |
| [0009](./adr/0009-commit-gate-by-step-table.md) | A plugin hook refuses `git commit` until the check and the review are done, by one step table | Superseded by [ADR-0014](./adr/0014-commit-gate-and-pr-review-fixes.md) |
| [0010](./adr/0010-session-sized-by-review-revert-and-decisions.md) | A session is sized by review, revert and decisions, with context as a backstop | Superseded by [DDR-0003](./ddr/0003-session-size-principle.md) |
| [0011](./adr/0011-autopilot-one-commit-per-effort.md) | Autopilot runs an approved effort in subagents, and commits and reviews it once | Superseded by [ADR-0017](./adr/0017-autopilot-runs-to-the-end.md) |
| [0012](./adr/0012-commit-gated-not-prompted.md) | `git commit` is gated by the hook, not prompted; other stop points keep their `ask` rules | Superseded by [ADR-0018](./adr/0018-one-approval-to-a-pull-request.md) |
| [0013](./adr/0013-pr-review-loop.md) | An opt-in script reviews each pull request, the author session answers it, and the user merges | Superseded by [ADR-0016](./adr/0016-optional-final-pr-review.md) |
| [0014](./adr/0014-commit-gate-and-pr-review-fixes.md) | A plugin hook refuses `git commit` until the check and the review are done, and a fix that answers a pull request review may skip the review | Superseded by [ADR-0019](./adr/0019-one-step-evaluator.md) and [DDR-0007](./ddr/0007-what-a-commit-needs.md) |
| [0016](./adr/0016-optional-final-pr-review.md) | An opt-in script reviews each pull request, the author session answers it, and the user decides on a final review and merges | Superseded by [ADR-0018](./adr/0018-one-approval-to-a-pull-request.md) |
| [0017](./adr/0017-autopilot-runs-to-the-end.md) | An autopilot run parks what is blocked, saves each session as a checkpoint, and is kept going until nothing is ready | Superseded by [ADR-0020](./adr/0020-autopilot-run-with-an-owner.md) and [DDR-0008](./ddr/0008-autopilot-parks-and-checkpoints.md) |
| [0018](./adr/0018-one-approval-to-a-pull-request.md) | A project can let one approval reach a reviewed pull request, with a push guard and an independent evaluator | Superseded by [ADR-0021](./adr/0021-stop-points-and-push-guard.md), [ADR-0022](./adr/0022-paid-runs-as-capped-project-scripts.md) and [DDR-0009](./ddr/0009-one-approval-to-a-reviewed-pull-request.md) |

## Design decisions (DDR)

### In force

| No. | Title | Status |
|-----|-------|--------|
| [0001](./ddr/0001-parallel-sessions-in-worktrees.md) | Independent sessions of one effort may run in parallel worktrees | Accepted |
| [0002](./ddr/0002-agent-run-log.md) | Hooks log each agent run in a file of its own, one per repository | Accepted |
| [0003](./ddr/0003-session-size-principle.md) | A session is sized by review, revert and decisions; the limits are details of the skills | Accepted |
| [0004](./ddr/0004-requirements-apart-from-decisions.md) | Lasting requirements have a reference doc of their own, apart from the ADRs | Accepted |
| [0005](./ddr/0005-small-changes-without-the-harness.md) | Claude may make a small change without the harness, and says so | Accepted |
| [0006](./ddr/0006-two-kinds-of-decision-record.md) | Decisions are recorded as architecture or design decisions, beside one design document | Accepted |
| [0007](./ddr/0007-what-a-commit-needs.md) | A commit needs a check after the last edit and both reviews in its window, or a stated waiver | Accepted |
| [0008](./ddr/0008-autopilot-parks-and-checkpoints.md) | Autopilot decides, parks and checkpoints instead of pausing | Accepted |
| [0010](./ddr/0010-existing-adrs-stay-in-place.md) | An existing project keeps its ADRs in place, and its own register decides | Accepted |
| [0011](./ddr/0011-claude-merges-on-the-users-yes.md) | One approval reaches a reviewed pull request, and Claude merges it on the user's yes | Accepted |

### Superseded and withdrawn

| DDR | Decision | Status |
|---|---|---|
| [0009](./ddr/0009-one-approval-to-a-reviewed-pull-request.md) | At `Autonomy: pr`, one approval reaches a reviewed pull request | Superseded by [DDR-0011](./ddr/0011-claude-merges-on-the-users-yes.md) |

## Template

File: `adr/NNNN-<kebab-slug>.md` or `ddr/NNNN-<kebab-slug>.md`, numbered one above the highest in that
folder. Add a row under "In force" of its kind. Start from the decision template of the `write-doc` skill
(`templates/decision.md` in the skill). It says how to supersede or amend a record later. The
heading starts with the kind and the number, `# ADR-NNNN:` or `# DDR-NNNN:`.
When a record is superseded or withdrawn, move its row to the second table of its kind with its new
status, e.g. `Superseded by [DDR-NNNN](./ddr/NNNN-<slug>.md)`.

Older records may have one `**Supersedes / amends:**` line. It means the same as the template's
separate **Supersedes** and **Amends** lines.

## Old and new numbers

Before 2026-12-29 all records were in this folder, in one series, and were named ADR. The old numbers from
0024 on were only used in pull request #17.

| Old | New |
|-----|-----|
| 0001 | [ADR-0001](./adr/0001-harness-owned-and-project-owned-files.md) |
| 0002 | [ADR-0002](./adr/0002-project-facts-in-named-claude-md-sections.md) |
| 0003 | [ADR-0003](./adr/0003-stop-points-enforced-by-ask-rules.md) |
| 0004 | [ADR-0004](./adr/0004-project-session-start-hook-sets-hooks-path.md) |
| 0005 | [DDR-0001](./ddr/0001-parallel-sessions-in-worktrees.md) |
| 0006 | [ADR-0005](./adr/0005-commit-stop-by-project-hook.md) |
| 0007 | [ADR-0006](./adr/0006-autopilot-runs-sessions-in-subagents.md) |
| 0008 | [ADR-0007](./adr/0007-facts-hooks-read-in-project-conf.md) |
| 0009 | [ADR-0008](./adr/0008-autopilot-is-the-default.md) |
| 0010 | [ADR-0009](./adr/0009-commit-gate-by-step-table.md) |
| 0011 | [ADR-0010](./adr/0010-session-sized-by-review-revert-and-decisions.md) |
| 0012 | [ADR-0011](./adr/0011-autopilot-one-commit-per-effort.md) |
| 0013 | [ADR-0012](./adr/0012-commit-gated-not-prompted.md) |
| 0014 | [ADR-0013](./adr/0013-pr-review-loop.md) |
| 0015 | [ADR-0014](./adr/0014-commit-gate-and-pr-review-fixes.md) |
| 0016 | [DDR-0002](./ddr/0002-agent-run-log.md) |
| 0017 | [ADR-0015](./adr/0015-local-status-view.md) |
| 0018 | [DDR-0003](./ddr/0003-session-size-principle.md) |
| 0019 | [DDR-0004](./ddr/0004-requirements-apart-from-decisions.md) |
| 0020 | [ADR-0016](./adr/0016-optional-final-pr-review.md) |
| 0021 | [ADR-0017](./adr/0017-autopilot-runs-to-the-end.md) |
| 0022 | [ADR-0018](./adr/0018-one-approval-to-a-pull-request.md) |
| 0023 | [DDR-0005](./ddr/0005-small-changes-without-the-harness.md) |
| 0024 | [DDR-0006](./ddr/0006-two-kinds-of-decision-record.md) |
| 0025 | [ADR-0019](./adr/0019-one-step-evaluator.md) |
| 0026 | [DDR-0007](./ddr/0007-what-a-commit-needs.md) |
| 0027 | [ADR-0020](./adr/0020-autopilot-run-with-an-owner.md) |
| 0028 | [DDR-0008](./ddr/0008-autopilot-parks-and-checkpoints.md) |
| 0029 | [ADR-0021](./adr/0021-stop-points-and-push-guard.md) |
| 0030 | [ADR-0022](./adr/0022-paid-runs-as-capped-project-scripts.md) |
| 0031 | [DDR-0009](./ddr/0009-one-approval-to-a-reviewed-pull-request.md) |
