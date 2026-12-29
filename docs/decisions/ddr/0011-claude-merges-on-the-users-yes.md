---
kind: decision
date: 2026-12-29
status: current
---

# DDR-0011: One approval reaches a reviewed pull request, and Claude merges it on the user's yes

- **Status:** Accepted (2026-12-29)
- **Date:** 2026-12-29
- **Supersedes:** [DDR-0009](./0009-one-approval-to-a-reviewed-pull-request.md). Only item 8 changes: there
  the user merged. The other items are restated as they were.
- **Amends:** [DDR-0008](./0008-autopilot-parks-and-checkpoints.md), as DDR-0009 did. At `pr`, its items
  1, 6, 8, 9 and 10 (by items 3 and 7 here) and 7 (by item 5). At either setting, items 8 and 9: the
  evaluator runs before the review (item 5).
- **Builds on:** ADR-0021 (the push guard); ADR-0022 (the scripts).

## Context

The user wants to be asked twice in a build: to approve the plan, and to merge. In saved sessions, about
18 of 83 prompts only approved a git step.

Under DDR-0009 the user also had to do the merge on GitHub. On 2026-12-29 the user asked to approve each
merge, and to have Claude do it.

A final review costs about as much as the first, however small the fixes.

It serves [R1](../../reference/requirements.md) and [R2](../../reference/requirements.md) (the user's yes) and
[R6](../../reference/requirements.md) (a review that did not run is seen).

## Decision

In the context of work that ends in a pull request, facing a yes at every step, we decided for an opt-in
`Autonomy: pr` under which one approval reaches a reviewed pull request (and against more settings, or a
plan for small work), to ask only for the plan and the merge, accepting that others may see work first.

1. **The setting.** The `Autonomy` line in `CLAUDE.md` is `ask` or `pr`. Anything else means `ask`: the
   skills ask and Claude Code prompts.
   - `pr` counts only where the work ends in a pull request, by the `Integration` line or because the
     environment assigns the branch. Otherwise it works as `ask`, with no approval recorded.
   - It is meant for auto mode. No `allow` rule for `gh` is added: it would allow a merge too.
2. **What counts as the approval.** For an effort, the yes to S0's plan. For a single-session change, the
   request itself: Claude asks first only on a design conflict or an ambiguity that matters. What the user
   says narrows it: "do not push" wins.
3. **What it covers,** for its branch: commits, checkpoints and the version bump; the push; the pull
   request; the evaluator and review runs, within their limits; and committing, pushing and posting the
   answers.
4. **What it never covers:** the main branch, a merge, a tag, a release, a deploy, a force push, deleting
   a branch, a rebase, a hard reset, or another branch. Nor a parallel worktree session (DDR-0001), whose
   pushes ask.
5. **Evaluate before the review,** which then reads the fixes.
   - **When** the evaluator is on and there is a spec: at the end of an autopilot run, at either setting;
     and at `pr`, in a single session, saved as a checkpoint and reset before its review. If it did not
     run, the report says so.
   - **The loop:** fix each `fail`, check, and evaluate again what did not pass, three rounds at most,
     with no fixes after the third.
   - **A `could-not-check`** is never shown as a pass (R6).
   - **A `fail` left, or two runs without a verdict:** nothing is pushed, and the user is asked.
6. **The pull request review,** when it is on. The session that opened the pull request runs it, and
   answers every finding with a fix or a reason. Fixes carry `Review-skipped: pr-review` and need the
   check. After a fix or a disagreement, one final review may follow, never a third.
   - **At `ask`** the user decides on each push, each repeat of a failed run, and the final review.
   - **At `pr`** Claude pushes and answers without asking. It repeats a failed run once per pull request,
     then asks. It skips the final review only when every condition in `pr-review.md` holds.
   - A skip goes on the pull request, with the ratings of the fixes and whose choice it was. At `pr` a run
     does too.
7. **The end.** At `pr` DDR-0008's closing question is not asked. The run evaluates, resets, reviews,
   checks and commits; opens the pull request, with each criterion's result and the assumed decisions;
   answers the review; then reports and asks for the merge.
   - A single session goes the same way. In the committed setup the approval covers each session's push.
   - **It still stops before the push** on DDR-0008's four stops, a design conflict it cannot fix, or item
     5's failed evaluation.
8. **The user approves the merge, and Claude does it,** at either setting (R1).
   - **The yes** is the user's own, in the conversation, for that pull request as it was reported. An
     approval of the work or the plan is never that yes, nor is a comment on GitHub.
   - **"Do this, then merge"** in one message, about a pull request already reported, covers the commits that
     make the named change, once checked and reviewed.
   - **Any other commit pushed after the report** needs a new yes. The merge names the commit, so GitHub refuses
     another one.
   - **Never by force:** not past a failing check or a rule on GitHub, and not queued to merge later.
   - The user may still merge it themselves. Claude never gives a pull request an approving review.
   - After the merge Claude revokes the approval, and asks before it tags, or deletes the local branch
     (never by force) or the working folder.

### Alternatives considered

- **More values, such as `merge`.** R1 rules that one out: one approval would then cover a merge nobody
  has seen the result of.
- **The user merges, as in DDR-0009.** Safest, but the yes and the click say the same thing twice.
- **A plan approval for single sessions.** One more question for small work.
- **A final review always, or never.** Too costly, or risky fixes go unread.

## Consequences

- **Positive:** two questions, for checked and reviewed work.
- **Negative / accepted trade-offs:**
  - Claude may take a vague answer for a yes. At `pr` the push guard also asks about `gh pr merge`; at
    `ask` only the skill does.
  - Work and replies are public before the user sees them.
  - Claude may rate its own fixes too kindly.
  - A pull request can cost $105 by default, $90 of it for reviews. Building has no cap.
  - A passed criterion is not tried again after later fixes.
- **Invariants this protects:** no merge, tag or push of main without the user's yes (R1).

## References

- `plugin/reference/autonomy-pr.md`, `evaluate.md`, `pr-review.md`
- [One approval to a pull request](../../records/2026/2026-12-25-one-approval-to-a-pull-request.md)
