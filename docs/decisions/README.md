# Decision records (ADRs and DDRs)

This directory records the **decisions** behind the project that later work must follow. Each
record captures one decision, the alternatives considered, and the trade-offs accepted, so future
contributors can see which choices are deliberate.
[DDR-0024](./0024-two-kinds-of-decision-record.md) says why there are two kinds.

**The bar.** Write a record only when both hold:

1. **A real choice:** there were real alternatives, and one was chosen for a reason.
2. **Easy to undo by mistake:** someone who does not know the reason might change it back, or ask
   why it was done this way.

Anything less belongs in the doc that owns the subject, or in the work record. That a choice is costly
to reverse is a strong sign that it needs a record, but it is not the test.

## Which kind

Ask: **does it change the system's parts, their boundaries, or what they depend on?**

| Answer | Kind | Example |
|---|---|---|
| Yes | **ADR**, architecture decision record | [ADR-0017](./0017-local-status-view.md) adds a part, the viewer |
| No, it is a choice within that structure | **DDR**, design decision record | [DDR-0018](./0018-session-size-principle.md) says what a session is sized by |
| Some of it does | Two records, one of each kind, that link each other | |

Both kinds share one number series and the rules below, and a change must follow both. Cite a record
by its kind and number, e.g. DDR-0018.

This page owns the bar and the test for this repository. The `write-doc` skill still has an older bar
and only the name ADR, until the second phase of DDR-0024's work changes it. Where they differ, this page
wins.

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

**Two one-off edits.** Records in force were edited in place twice, each time with the user's yes. No
decision or item number changed, and Git holds the earlier text. Neither is a precedent: the rule above
stands.

- **2026-12-24:** to cite requirements ([DDR-0019](./0019-requirements-apart-from-decisions.md), item 5).
- **2026-12-29:** to rename those that hold a design choice from ADR to DDR: 0005, 0016, 0018, 0019 and
  0023, in their headings and wherever a live file cites them. Superseded records, work records and old
  changelog entries still say ADR.

On 2026-12-29, 0005, 0008 and 0017 also got a section, and a word on their Status line, for an amendment of
2026-12-25. It stood only in records that were superseded that day.

## Index

Each row's number, kind and status match the record's file name, heading and Status line.
`scripts/check` fails when they differ (`decision index`), and when a live file cites a record by
the wrong kind (`decision citations`).

### In force

| No. | Title | Status | Kind |
|-----|-------|--------|------|
| [0001](./0001-harness-owned-and-project-owned-files.md) | Template files are either harness-owned or project-owned | Accepted | ADR |
| [0002](./0002-project-facts-in-named-claude-md-sections.md) | Skills read project facts only from named CLAUDE.md sections | Accepted | ADR |
| [0004](./0004-project-session-start-hook-sets-hooks-path.md) | A project SessionStart hook points git at .githooks/ when nothing else is set | Accepted | ADR |
| [0005](./0005-parallel-sessions-in-worktrees.md) | Independent sessions of one effort may run in parallel worktrees | Accepted | DDR |
| [0008](./0008-facts-hooks-read-in-project-conf.md) | Hooks and scripts read their project facts from `.claude/yotamake/project.conf` | Accepted | ADR |
| [0016](./0016-agent-run-log.md) | Hooks log each agent run in a file of its own, one per repository | Accepted | DDR |
| [0017](./0017-local-status-view.md) | A read-only viewer on the user's own machine shows where the work stands | Accepted | ADR |
| [0018](./0018-session-size-principle.md) | A session is sized by review, revert and decisions; the limits are details of the skills | Accepted | DDR |
| [0019](./0019-requirements-apart-from-decisions.md) | Lasting requirements have a reference doc of their own, apart from the ADRs | Accepted | DDR |
| [0023](./0023-small-changes-without-the-harness.md) | Claude may make a small change without the harness, and says so | Accepted | DDR |
| [0024](./0024-two-kinds-of-decision-record.md) | Decisions are recorded as architecture or design decisions, beside one design document | Proposed | DDR |
| [0025](./0025-one-step-evaluator.md) | One evaluator judges the gated steps, from one step table and an events log per worktree | Accepted | ADR |
| [0026](./0026-what-a-commit-needs.md) | A commit needs a check after the last edit and both reviews in its window, or a stated waiver | Accepted | DDR |
| [0027](./0027-autopilot-run-with-an-owner.md) | The main conversation drives an autopilot run, and a Stop hook continues it from an owned run file | Accepted | ADR |
| [0028](./0028-autopilot-parks-and-checkpoints.md) | Autopilot decides, parks and checkpoints instead of pausing | Accepted | DDR |
| [0029](./0029-stop-points-and-push-guard.md) | Stop points are permission rules, and a project hook guards pushes at `Autonomy: pr` | Accepted | ADR |
| [0030](./0030-paid-runs-as-capped-project-scripts.md) | Paid model runs are project scripts with a pin and a cap, and the evaluator works in a throwaway clone | Accepted | ADR |
| [0031](./0031-one-approval-to-a-reviewed-pull-request.md) | At `Autonomy: pr`, one approval reaches a reviewed pull request | Accepted | DDR |

### Superseded and withdrawn

These are history. Those from before 2026-12-29 are all named ADR, whatever they hold.

| No. | Title | Status | Kind |
|-----|-------|--------|------|
| [0003](./0003-stop-points-enforced-by-ask-rules.md) | Stop points are enforced by permission ask rules | Superseded by [0013](./0013-commit-gated-not-prompted.md) | ADR |
| [0006](./0006-commit-stop-by-project-hook.md) | A project hook asks before commits, in place of the `ask` rule | Superseded by [0013](./0013-commit-gated-not-prompted.md) | ADR |
| [0007](./0007-autopilot-runs-sessions-in-subagents.md) | Autopilot runs an approved effort's sessions in subagents on one branch | Superseded by [0012](./0012-autopilot-one-commit-per-effort.md) | ADR |
| [0009](./0009-autopilot-is-the-default.md) | Autopilot is the default for a multi-session effort once S0 is approved | Superseded by [0012](./0012-autopilot-one-commit-per-effort.md) | ADR |
| [0010](./0010-commit-gate-by-step-table.md) | A plugin hook refuses `git commit` until the check and the review are done, by one step table | Superseded by [0015](./0015-commit-gate-and-pr-review-fixes.md) | ADR |
| [0011](./0011-session-sized-by-review-revert-and-decisions.md) | A session is sized by review, revert and decisions, with context as a backstop | Superseded by [0018](./0018-session-size-principle.md) | ADR |
| [0012](./0012-autopilot-one-commit-per-effort.md) | Autopilot runs an approved effort in subagents, and commits and reviews it once | Superseded by [0021](./0021-autopilot-runs-to-the-end.md) | ADR |
| [0013](./0013-commit-gated-not-prompted.md) | `git commit` is gated by the hook, not prompted; other stop points keep their `ask` rules | Superseded by [0022](./0022-one-approval-to-a-pull-request.md) | ADR |
| [0014](./0014-pr-review-loop.md) | An opt-in script reviews each pull request, the author session answers it, and the user merges | Superseded by [0020](./0020-optional-final-pr-review.md) | ADR |
| [0015](./0015-commit-gate-and-pr-review-fixes.md) | A plugin hook refuses `git commit` until the check and the review are done, and a fix that answers a pull request review may skip the review | Superseded by [0025](./0025-one-step-evaluator.md) and [0026](./0026-what-a-commit-needs.md) | ADR |
| [0020](./0020-optional-final-pr-review.md) | An opt-in script reviews each pull request, the author session answers it, and the user decides on a final review and merges | Superseded by [0022](./0022-one-approval-to-a-pull-request.md) | ADR |
| [0021](./0021-autopilot-runs-to-the-end.md) | An autopilot run parks what is blocked, saves each session as a checkpoint, and is kept going until nothing is ready | Superseded by [0027](./0027-autopilot-run-with-an-owner.md) and [0028](./0028-autopilot-parks-and-checkpoints.md) | ADR |
| [0022](./0022-one-approval-to-a-pull-request.md) | A project can let one approval reach a reviewed pull request, with a push guard and an independent evaluator | Superseded by [0029](./0029-stop-points-and-push-guard.md), [0030](./0030-paid-runs-as-capped-project-scripts.md) and [0031](./0031-one-approval-to-a-reviewed-pull-request.md) | ADR |

## Template

File: `docs/decisions/NNNN-<kebab-slug>.md`, numbered one above the highest here. Add a row
under "In force" above. Start from the decision template of the `write-doc` skill
(`templates/decision.md` in the skill). It says how to supersede or amend a record later. Its
heading starts with the kind and the number, `# ADR-NNNN:` or `# DDR-NNNN:`.
When a record is superseded or withdrawn, move its row to the second table with its new
status, e.g. `Superseded by [NNNN](./NNNN-<slug>.md)`.

Older records may have one `**Supersedes / amends:**` line. It means the same as the template's
separate **Supersedes** and **Amends** lines.
