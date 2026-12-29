---
kind: decision
date: 2026-12-29
status: current
---

# DDR-0008: Autopilot decides, parks and checkpoints instead of pausing

- **Status:** Accepted (2026-12-29)
- **Date:** 2026-12-29
- **Supersedes:** [ADR-0017](../adr/0017-autopilot-runs-to-the-end.md), together with
  [ADR-0020](../adr/0020-autopilot-run-with-an-owner.md). Its item 14 already stands in
  [DDR-0007](./0007-what-a-commit-needs.md), item 3. No behaviour changes.
- **Amends:** [DDR-0001](./0001-parallel-sessions-in-worktrees.md), rule 3, as ADR-0017 did: a `skipped`
  session no longer blocks those that need it (item 2).
- **Builds on:** ADR-0020 (what drives runs); [DDR-0009](./0009-one-approval-to-a-reviewed-pull-request.md): at
  `Autonomy: pr`, items 3 and 7 change what the approval covers and how a run ends; item 5 puts any
  evaluator run before the review.

## Context

If every question pauses the run, one can cost the night. While all work is uncommitted, a cut-off
session cannot be told from finished ones.

This decision serves [R1](../../reference/requirements.md) and [R2](../../reference/requirements.md) (the
user's yes), and [R5](../../reference/requirements.md) (check and review).

## Decision

In the context of an approved effort, facing runs that stall and work easily lost, we decided for
parking blocked sessions and checkpointing local ones (and against pausing the run or leaving work
uncommitted), to get far alone, accepting more decisions without the user.

1. **On by default.** Approving S0's spec and plan starts autopilot, unless that answer turns it off.
   S0's last message says so, gives the recommendation a run will take for each open decision, and says
   that a local run makes checkpoint commits. The folder's `README.md` and `decisions.md` record the
   choice. The user can switch it when resuming.
2. **The ready rule.** A session is ready when it is `todo` or `in progress`, not in progress in another
   worktree, and every session it `Needs:` is `done` or `skipped`. No such line, or `none`, means it
   needs nothing.
   - `skipped` counts: it will never deliver. Before you skip one, change those that relied on it.
   - `parked`, `waiting for review` and a name not in the plan do not count.
   - The first in plan order goes next, so one left `in progress` comes before later ones.
3. **Decide and log.** An open question stops no run. The session takes the recommendation, or
   the best choice it can defend, and logs it in `decisions.md` as `assumed`, with what it costs if
   wrong. The report lists each.
4. **Park.** A session is marked `parked: <reason>`, and the run goes on, when it meets a design
   conflict, needs a requirement changed or an answer nobody may assume (such as a yes to paid runs), or
   fails its second attempt.
   - Its changes, new files too but not the working folder, go into a `git stash` that `log.md` names;
     the committed setup also saves a patch in that folder.
   - The user's answer makes it `todo` again, with no attempts counted.
5. **Two attempts.** An attempt is one agent, with two fixes for a failing check. It fails unless the
   session is finished and the check passes. The run file keeps the count.
6. **Four stops.** Only these stop the whole run and ask: an action that cannot be undone; a
   security-sensitive action; an effect outside the branch that the approval does not cover; a plan so
   broken that every way forward is a guess. Without a yes, autopilot never merges into the main branch,
   tags or deploys, nor, in the local setup, pushes (R1).
7. **Local: checkpoints.** When a session's `scripts/check` passes, which is never waived, the main
   conversation commits it with `Review-skipped: checkpoint`. The approval in item 1 is the yes (R2).
   Checkpoints are unreviewed, so never pushed or merged.
8. **Local: reset, review, commit, in order.** After close-out comes the evaluator, if on (DDR-0009, item
   5). Then `log.md` gets the last checkpoint's hash; `git reset --soft` to the commit the run started
   from; one review (`/simplify`, the design read, `/code-review`) of the whole effort, by the main
   conversation, and `scripts/check` after its fixes; and, on the user's yes, one commit for the effort
   and one for the version bump.
9. **Committed setup.** Its container may go, so each session is reviewed, committed as `(S<N>)` and
   pushed; no checkpoints. At the end the folder is deleted in a commit of its own, before the bump.
10. **One end, also with parked sessions.** When none is ready, the run closes out and reviews what is
    done, writes one report and asks one question (at `pr`, DDR-0009, item 7): commit and merge, or
    commit, push and open a pull request. On no, nothing is committed, deleted or bumped.
    - The report starts with the parked sessions: what each waits for, and which wait for it. If none
      finished, it gives only those.
    - On yes, finished work lands with its own bump. Parked sessions run later, from an updated main
      branch.
    - The folder goes only when every session is `done` or `skipped`.
11. **Turned off partway.** The run is marked stopped, local work goes through item 8, and the effort
    goes on session by session.

### Alternatives considered

- **A review for each checkpoint.** It costs more.

## Consequences

- **Positive:** a blocked session costs only itself and its dependents. A finished one survives a crash.
- **Negative / accepted trade-offs:** one review of a whole effort is weaker, and the effort is
  reverted as a whole. Only the merge prompt and the skill stop a merge of checkpoints.
- **Invariants this protects:** the effort's commit is reviewed (R5) and has the user's yes (R2).

## References

- `plugin/reference/autopilot.md`
