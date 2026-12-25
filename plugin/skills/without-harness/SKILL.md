---
name: without-harness
description: Make a small change like plain Claude Code, without a session — no required branch, design step, review or pull request review, but still with scripts/check. Where CLAUDE.md allows it, use instead of simple-session when the change is a few lines, easy to undo, and touches no security, data, public interface, or the checks and hooks themselves, or when the user says "without the harness", "skip the harness" or similar. Call it before the first edit, since the hooks step aside only once it is called. Not when unsure, not when the user asked for the harness or a session, and not during an autopilot run.
user-invocable: false
---

# Without the harness

For a change so small that a session would cost more than it protects.

## Is it small?

All of these must hold. When unsure, use `simple-session`.

- It is a few lines, and one commit undoes it.
- It touches none of: security (sign-in, permissions, secrets), stored data or its schema, a
  public interface (an API, a command, a format or any output that others rely on), or the checks,
  hooks and rules themselves (`scripts/check`, CI, `.claude/`, `.githooks/`, `CLAUDE.md`).
- It is not a bug whose cause you still have to find (`debugging`, in a session), nor a change in
  behaviour where **Checks** says `Test-first: yes`. Other logic may be small.
- It goes against nothing in `CLAUDE.md`, **Architecture**, that you know of.
- No autopilot run is under way, and the change is not part of a multi-session effort.
- A session has left no uncommitted work here, and no file this change touches has other uncommitted
  edits (`git status --short`). The commit's trailer would take that work past its review.

**When the user asks for it** ("without the harness"), do it even if a point above fails, and name
that point in the line below. Never during an autopilot run, over uncommitted work as in the last
point, or for the checks, hooks or rules: those run as a session. Without that request, use this skill only if `CLAUDE.md`, "How to work
here", lets you.

## Do it

1. **Say so in one line, before the first edit:** "Doing this without the harness: <reason>. Say
   'use the harness' for a full session." Do not wait for an answer.
2. **Branch only if the project needs one.** Stay on the branch that is checked out, the main
   branch included. Cut a branch when **Branching and releases** says that changes reach the main
   branch by a pull request, when it asks for a version bump for this change, or when the current
   branch holds other work.
3. **Make the change.** Fix a test or a doc line it makes wrong. If it grows past small, stop, say
   so, and go on with `simple-session`.
4. **Run `scripts/check`** and fix what fails. If it cannot run, say so.
5. **Report in a few lines:** what changed, and that the check passed. Skip `/simplify`,
   `/code-review`, the design read, the evaluator and the pull request review.
6. **Commit only when the user asked for it or says yes,** also at `Autonomy: pr`. Ask once for all
   that is left: the commit and, where the project uses them, the push and the pull request. Stage
   the files of this change by name, never `git add -A` or `commit -a`. End the message with this trailer line, which the commit gate needs and which keeps the reason:

   ```
   Review-skipped: no harness, <reason>
   ```

   A version bump the project asks for still applies. With the yes, at `Autonomy: pr`, record the
   branch with `.claude/yotamake/push-guard.sh approve <branch>` before the push.

A merge, a push to the main branch, a tag and a force push each still need their own yes.
Protected files stay protected.

## It covers one request

Calling this skill lets you edit on the main branch until the user's next message, and commit there
until the one after, so that they can say yes. If their yes to the commit comes later than that, call it again; never
after a no. For another
small change after that, judge again and call it again. If the user says "use the harness", run
`simple-session` on what is there: on the main branch, first move the uncommitted work to a
branch with `git switch -c`.
