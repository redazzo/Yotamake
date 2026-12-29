---
kind: decision
date: 2026-12-29
status: current
---

# DDR-0026: A commit needs a check after the last edit and both reviews in its window, or a stated waiver

- **Status:** Accepted (2026-12-29)
- **Date:** 2026-12-29
- **Supersedes:** [ADR-0015](./0015-commit-gate-and-pr-review-fixes.md), together with
  [ADR-0025](./0025-one-step-evaluator.md), and with the changes that ADR-0021, ADR-0022 and DDR-0023
  made to it. No gate decides differently.
- **Amends:** [ADR-0021](./0021-autopilot-runs-to-the-end.md), item 14: that rule now stands here,
  unchanged (item 3).
- **Builds on:** ADR-0025 (the parts that apply these rules);
  [DDR-0031](./0031-one-approval-to-a-reviewed-pull-request.md) (the pull request review).

## Context

The commit gate has to say when a check and a review are recent enough to count. "After the last edit"
is right for the check and wrong for the reviews: Claude applies the fixes of `/simplify` and
`/code-review` after they ran, so after any fix the last review is older than the last edit.

Some commits need no review of their own, such as a docs-only change, a fix that answers the pull request
review, or a checkpoint of an autopilot run, which is reviewed once at its end.

This decision serves [R5](../reference/requirements.md) (check and review before a commit).

## Decision

In the context of a commit, and of the end of a turn, facing reviews that lead to edits, we decided for a
check after the last edit and reviews inside a window that starts at the last commit or user prompt,
with a few stated waivers (and against reviews after the last edit, or once per commit), to let a
reviewed change commit and send a new request back to review, accepting that the gate sees that a review
was called, not what came of it.

1. **The check rule.**
   - **For a commit,** `scripts/check` must have passed after the last edit of any kind. Docs and
     subagents' edits count, so a docs-only branch is checked too.
   - **For a turn's end,** it must have passed after this session's last code edit. A subagent's edits
     do not count, so an agent in the background does not block the conversation's turns. The hook
     blocks once, so Claude can still stop to ask.
2. **The review rule.** `/simplify` and `/code-review` must both have run in the review window, after its
   first code edit. It starts at the later of the last commit and the last user prompt before
   the last code edit. So fixes made in the review's own turn count as reviewed, and a change asked for
   in a later turn needs a new review.
3. **Two moves of HEAD start no new window.** One is a move to a commit when every commit in between
   has the `checkpoint` reason. The other is a move back to an ancestor. Any other move starts one, and so
   does one git cannot explain. So when a local autopilot run squashes its checkpoints, the effort's
   commit still needs one review. In the committed setup, each session's commit starts a window and
   needs its own.
4. **Waivers.** Each waives the review rule, never the check rule.
   - **Docs-only.** Every file the branch changes against the main branch is a doc, by the `docs` globs
     in `project.conf`. Untracked files count, so a code file about to be added is seen.
   - **A `Review-skipped: <reason>` line** in the commit message. It puts the reason in the history. The
     gate takes any reason that is not empty. The skills use five:

     | Reason | For |
     |---|---|
     | `trivial` | A trivial branch (`simple-session`) |
     | `release bump` | The version bump, which comes after the review (`integrate.md`) |
     | `pr-review` | A fix that answers a finding of the pull request review. The branch had its own review before that, and DDR-0031, item 6, says when a final review follows |
     | `checkpoint` | A session of an autopilot run (DDR-0028, item 7), or a single session the evaluator is to try (DDR-0031, item 5). It is reviewed before it lands |
     | `no harness, <why>` | A small change without the harness ([DDR-0023](./0023-small-changes-without-the-harness.md)) |

### Alternatives considered

- **Both reviews after the last code edit.** It would refuse every commit whose review led to a fix.
- **Both reviews after any edit since the last commit.** A change asked for in a later turn would pass on
  the old review.
- **A step for the pull request review, in place of `pr-review`.** The gate cannot see GitHub.
- **Judging the squashed commit by its message.** It would trust Claude to say that a review is needed,
  which is what the gate checks.

## Consequences

- **Positive:** a commit without a check, or code without its reviews, is refused with the missing step
  named.
- **Negative / accepted trade-offs:**
  - A new change made in the same turn, after the review, passes unreviewed. The window does not end at
    the review.
  - The gate trusts the message: it does not check that a `pr-review` commit only answers findings. Nor
    does it see whether findings were fixed.
  - In an autopilot run, a review that ran early still counts. The run's order, not the gate, puts it last.
- **Invariants this protects:** no waiver lifts the check. A waiver by message leaves its reason in the
  history (R5).

## References

- `plugin/hooks/steps.json`, `plugin/hooks/steps.mjs`, `plugin/hooks/pre-bash-git.sh`,
  `scripts/test-hooks.sh`
- `plugin/skills/simple-session/SKILL.md`, "Review"; `plugin/reference/integrate.md`
- [PR review loop](../records/2026/2026-12-19-pr-review-loop.md), the work record of ADR-0015
