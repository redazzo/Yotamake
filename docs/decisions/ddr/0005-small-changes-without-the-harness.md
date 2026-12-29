---
kind: decision
date: 2026-12-25
status: current
---

# DDR-0005: Claude may make a small change without the harness, and says so

- **Status:** Accepted (2026-12-25)
- **Date:** 2026-12-25
- **Amends:** [ADR-0004](../adr/0004-project-session-start-hook-sets-hooks-path.md), amendment, item 3:
  the fixed line now names the exception. [DDR-0003](./0003-session-size-principle.md): its
  invariant "every change runs as a session" gets this one exception; what a session is stays.
  [ADR-0014](../adr/0014-commit-gate-and-pr-review-fixes.md): item 4, one more event, which the gates do
  not read; item 7, one more trailer reason, `no harness`. ADR-0014 is superseded:
  [ADR-0019](../adr/0019-one-step-evaluator.md), item 4, and [DDR-0007](./0007-what-a-commit-needs.md), item 4, now say this.
- **Builds on:**
  [ADR-0020](../adr/0020-autopilot-run-with-an-owner.md) (the run file).

## Context

Until now every change ran as a session, however small. A one-line fix got a branch, a design
read by an agent, two review skills and, where a project turned it on, a paid pull request review.
The user asked for a way to leave the harness out when Claude thinks a change does not need it
(2026-12-25), and chose that Claude decides and says so. They first chose to drop every step, then
to keep `scripts/check`. So R5 holds as written: the check always runs, and a skipped review leaves
its reason in the history.

## Decision

In the context of small changes, facing a session that costs more than it protects, we decided for
a skill that Claude calls on its own judgment and that makes the hooks step aside for one request
(and against asking each time, a setting per project, or dropping the check) to make small changes
cheap, accepting that a wrong judgment reaches a commit without a review.

1. **Claude decides, and says so.** It names the reason in one line before the first edit, and does
   not wait. The user can answer "use the harness", or ask for "without the harness" themselves.
2. **What is small** belongs to the `without-harness` skill: a few lines, easy to undo, and nothing
   that touches security, data, a public interface or the checks, hooks and rules themselves. Its
   wording may change without an ADR while that holds. It is wider than a trivial branch: a few lines
   of logic count, and go without a review. A bug whose cause is not known yet does not, nor does a
   change in behaviour where the project says `Test-first: yes`.
3. **`scripts/check` stays.** The Stop gate and the commit gate still ask for it. The branch, the
   design step, the reviews, the evaluator and the pull request review go.
4. **The skill call is the switch.** The hook that sees Skill calls logs a `without-harness` event
   in the worktree's events log. No second command can be forgotten, and the log shows when it was
   used. A subagent's call, and one in a worktree with an autopilot run under way, are not logged. The call counts also
   where `scripts/check` writes no stamp, since the main-branch rule holds there too.
5. **It covers one request.** The edit hook lets the conversation edit on the main branch until the
   user's next prompt. A commit on the main branch is let through after that prompt too, because the
   prompt may be the user's yes to it, until HEAD moves or they send another. Another conversation is not covered.
6. **The commit carries `Review-skipped: no harness, <reason>`.** The commit gate already accepts
   that line, so its rules do not change.
7. **The user's yes stays.** A commit the user did not ask for waits for it (R2), also at
   `Autonomy: pr`. So do a push, a merge and the rest of R1.

### Alternatives considered

- **Asking the user each time.** For a one-line fix, the question costs as much as the steps.
- **A setting per project.** The size of the change matters, not the project. A project that does
  not want this leaves the line out of `CLAUDE.md`, and the skill then waits to be asked.
- **Dropping `scripts/check` too.** It is cheap, and the only thing left that catches a mistake. It
  would also change R5.
- **A command that turns the harness off until it is turned on again.** It would be forgotten, and
  the next, larger change would go unreviewed.
- **A trailer of its own.** The gate would need a second waiver with the same effect.

## Consequences

- **Positive:** a small change costs one check and a short report. `git log --grep 'no harness'`
  lists every one.
- **Negative / accepted trade-offs:**
  - Claude judges the size, and nothing checks that judgment. Nor does the gate see whether the
    commit holds other, unreviewed work: the skill says not to start over it, and to stage by name.
  - A project's `CLAUDE.md` is its own file, so an older install gets the option by an upgrade.
  - This is ADR-0014's third amendment, after ADR-0017 and ADR-0018, where the
    [rule](../README.md#supersede-or-amend) asks for a new ADR that restates it. The two details do not
    change what the gates decide, so the restatement waited until
    2026-12-29 ([ADR-0019](../adr/0019-one-step-evaluator.md) and
    [DDR-0007](./0007-what-a-commit-needs.md)).
  - A prompt is logged in the worktree the conversation is in. One sent after Claude moved to
    another worktree does not end the exception in the first.
- **Invariants this protects:** the check before a commit, and a reason for each skipped review
  (R5); the user's yes (R1, R2); when the hooks cannot read the log, the main-branch rule holds, as
  for any other change.

## References

- `plugin/skills/without-harness/SKILL.md`, `plugin/hooks/steps.mjs`, and the cases in
  `scripts/test-hooks.sh`.
