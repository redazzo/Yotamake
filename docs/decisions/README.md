# Architecture Decision Records (ADRs)

This directory records the **architecturally significant decisions** behind the project: the
choices that are load-bearing, costly to reverse, and that constrain how the rest of the
system is built. Each ADR captures one decision, the alternatives considered, and the
trade-offs accepted, so future contributors can see which invariants are deliberate.

**The bar.** Write an ADR when reversing the choice later would mean touching many files,
migrating data, or breaking callers. A local implementation choice belongs in a record, not
here. Ask the user before writing one.

**Requirements go elsewhere.** What must stay true, however the system is built, goes in
[requirements.md](../reference/requirements.md). An ADR holds a choice between ways to meet
it: its Context cites the requirements it serves by ID (R1), and does not restate them.

## Status legend

- **Accepted** — in force; the system is built this way today.
- **Proposed** — under discussion. Listed with the ADRs in force until it is accepted or
  withdrawn.
- **Superseded** — replaced by a later ADR, which its Status line links. The old one stays.
- **Withdrawn** — a proposal dropped before it was accepted. It stays, and its Status line
  says why.

## Supersede or amend

An ADR is never edited to reflect a change of mind. A dated amendment section at the end,
or a later ADR's **Amends** line, may correct a detail or add one. Write a new ADR that
states the whole decision as it now stands, and supersedes the old one, when the change
would:

- replace one of the old ADR's numbered decisions; or
- be its third amendment.

Then a reader finds the decision in one file, not spread over several amendments.

**One-off edit (2026-12-24).** ADRs in force were edited in place once, with the user's yes, to
cite requirements ([ADR-0019](./0019-requirements-apart-from-decisions.md), item 5). No
decision, status, date or item number changed, and Git holds the earlier text. This is no
precedent: the rule above stands.

## Index

Each row's status matches the ADR's Status line. `scripts/check` fails when they differ
(`adr index`).

### In force

| ADR | Title | Status |
|-----|-------|--------|
| [0001](./0001-harness-owned-and-project-owned-files.md) | Template files are either harness-owned or project-owned | Accepted |
| [0002](./0002-project-facts-in-named-claude-md-sections.md) | Skills read project facts only from named CLAUDE.md sections | Accepted |
| [0004](./0004-project-session-start-hook-sets-hooks-path.md) | A project SessionStart hook points git at .githooks/ when nothing else is set | Accepted |
| [0005](./0005-parallel-sessions-in-worktrees.md) | Independent sessions of one effort may run in parallel worktrees | Accepted |
| [0008](./0008-facts-hooks-read-in-project-conf.md) | Hooks and scripts read their project facts from `.claude/yotamake/project.conf` | Accepted |
| [0015](./0015-commit-gate-and-pr-review-fixes.md) | A plugin hook refuses `git commit` until the check and the review are done, and a fix that answers a pull request review may skip the review | Accepted |
| [0016](./0016-agent-run-log.md) | Hooks log each agent run in a file of its own, one per repository | Accepted |
| [0017](./0017-local-status-view.md) | A read-only viewer on the user's own machine shows where the work stands | Accepted |
| [0018](./0018-session-size-principle.md) | A session is sized by review, revert and decisions; the limits are details of the skills | Accepted |
| [0019](./0019-requirements-apart-from-decisions.md) | Lasting requirements have a reference doc of their own, apart from the ADRs | Accepted |
| [0021](./0021-autopilot-runs-to-the-end.md) | An autopilot run parks what is blocked, saves each session as a checkpoint, and is kept going until nothing is ready | Accepted |
| [0022](./0022-one-approval-to-a-pull-request.md) | A project can let one approval reach a reviewed pull request, with a push guard and an independent evaluator | Accepted |
| [0023](./0023-small-changes-without-the-harness.md) | Claude may make a small change without the harness, and says so | Accepted |

### Superseded and withdrawn

| ADR | Title | Status |
|-----|-------|--------|
| [0003](./0003-stop-points-enforced-by-ask-rules.md) | Stop points are enforced by permission ask rules | Superseded by [0013](./0013-commit-gated-not-prompted.md) |
| [0006](./0006-commit-stop-by-project-hook.md) | A project hook asks before commits, in place of the `ask` rule | Superseded by [0013](./0013-commit-gated-not-prompted.md) |
| [0007](./0007-autopilot-runs-sessions-in-subagents.md) | Autopilot runs an approved effort's sessions in subagents on one branch | Superseded by [0012](./0012-autopilot-one-commit-per-effort.md) |
| [0009](./0009-autopilot-is-the-default.md) | Autopilot is the default for a multi-session effort once S0 is approved | Superseded by [0012](./0012-autopilot-one-commit-per-effort.md) |
| [0010](./0010-commit-gate-by-step-table.md) | A plugin hook refuses `git commit` until the check and the review are done, by one step table | Superseded by [0015](./0015-commit-gate-and-pr-review-fixes.md) |
| [0011](./0011-session-sized-by-review-revert-and-decisions.md) | A session is sized by review, revert and decisions, with context as a backstop | Superseded by [0018](./0018-session-size-principle.md) |
| [0012](./0012-autopilot-one-commit-per-effort.md) | Autopilot runs an approved effort in subagents, and commits and reviews it once | Superseded by [0021](./0021-autopilot-runs-to-the-end.md) |
| [0013](./0013-commit-gated-not-prompted.md) | `git commit` is gated by the hook, not prompted; other stop points keep their `ask` rules | Superseded by [0022](./0022-one-approval-to-a-pull-request.md) |
| [0014](./0014-pr-review-loop.md) | An opt-in script reviews each pull request, the author session answers it, and the user merges | Superseded by [0020](./0020-optional-final-pr-review.md) |
| [0020](./0020-optional-final-pr-review.md) | An opt-in script reviews each pull request, the author session answers it, and the user decides on a final review and merges | Superseded by [0022](./0022-one-approval-to-a-pull-request.md) |

## Template

File: `docs/decisions/NNNN-<kebab-slug>.md`, numbered one above the highest here. Add a row
under "In force" above. Start from the decision template of the `write-doc` skill
(`templates/decision.md` in the skill). It says how to supersede or amend an ADR later.
When an ADR is superseded or withdrawn, move its row to the second table with its new
status, e.g. `Superseded by [NNNN](./NNNN-<slug>.md)`.

Older ADRs may have one `**Supersedes / amends:**` line. It means the same as the template's
separate **Supersedes** and **Amends** lines.
