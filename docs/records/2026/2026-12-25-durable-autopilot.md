---
kind: record
date: 2026-12-25
status: current
---

# Autopilot runs that do not stall

**Date:** 2026-12-25 · **Status:** built on `feat/durable-autopilot`, not yet reviewed or merged
when this was written · **Design:**
[ADR-0017](../../decisions/adr/0017-autopilot-runs-to-the-end.md), Proposed.

The user wants to be involved in a build as little as possible. A comparison with other
frameworks, and a read of this project's saved sessions, showed where the harness asked too
often. An overnight autopilot run had stopped after 11 minutes at a question, and nothing sent
Claude back when it ended its turn with sessions left. This is the first of two phases: a run that
does not stall. The second, still to do, is one approval up to a pull request that is ready to
merge. Phase 1 ran as S0 to S5 of a multi-session effort, on autopilot.

How it works now: [hooks.md, "The run rule"](../../reference/hooks.md#the-run-rule) and
[its commit gate](../../reference/hooks.md#the-commit-gate),
[status-view.md](../../reference/status-view.md), and `plugin/reference/autopilot.md` for the
method. This record holds what was built, in what order, and what was decided on the way.

## What was built

| Session | What |
|---|---|
| S0 | Analysis (F1–F24), spec (A1–A14, of which A1–A6 are this phase) and plan |
| S1 | Probes of the `Stop` hook, and ADR-0017 |
| S2 | `plugin/hooks/plan.mjs`, the parser with the ready rule; parked and waiting sessions in the status view and at session start |
| S3 | The commit gate's window rule, and the `Review-skipped: checkpoint` trailer |
| S4 | The run file, its command `autopilot.mjs`, and the run rule in the `Stop` hook |
| S5 | The method: `autopilot.md` rewritten, `multi-session` and its templates; the overviews and close-out |

## What was found on the way

- **A `Stop` hook can keep a run going** (S1, Claude Code 2.1.358). Eleven blocks in a row worked
  with a tool call in most turns. Without one, Claude Code ends the turn at the ninth. The probes
  cost about $0.02; ADR-0017, "What the probes showed", has them all.
- **Claude doubts a hook that repeats itself.** After a few identical messages it refused and
  read the hook's source. So the message names the effort and the session, and says how to stop
  the run.
- **Squashed checkpoints passed the commit gate with no review** (S1, confirmed without a model).
  `git reset --soft` moves HEAD, and a moved HEAD used to start a new review window.
- **`git stash` refuses a file added with `git add -N`** (S5, in a scratch repository), so
  `autopilot.md` says to `git add` it first.

## Decisions taken along the way

The user answered D5, D6, D10 and D12. The others were assumed, and the user has yet to confirm
them.

- **Four things stop a run, and a design conflict parks its session (D5).**
- **Finished work lands without the parked sessions (D6, D16),** with a version bump of its own.
- **Notifications use Claude Code's own tool (D10).** No new hook.
- **A `skipped` session satisfies `Needs:` (D13).** Otherwise what needs it could never start.
- **A parked session's changes go into a named `git stash` (D14).**
- **Three send-backs with an unchanged plan, and two attempts at a session (D15).**
- **The last conversation to claim a run owns it (D17),** by `CLAUDE_CODE_SESSION_ID`.
- **A `Needs:` item that is not a session's name blocks the session, and says why (D18).**
- **The gate and the window rule read a checkpoint's line with one function (D19).** If they
  differed, a commit could pass as a checkpoint, and the squash would need no review.
- **The `Stop` hook looks only in the conversation's own worktree (D20).**
- **Autopilot splits a session on size without asking (S5).** ADR-0017 lets only four things stop a
  run, and size is not one of them.

## Changes from the plan

- S1's ADR needed no change to ADR-0014 or ADR-0015: its **Amends** line covers them.
- The review of the whole phase found gaps in how a run ends and resumes. A run can now be marked
  `landed` (D23), `show` names the next session, and the status view says when a run is stopped.
- S4 was larger than planned: about 500 lines in 14 files, against 360 in 8.
- The `Starts at:` line in `plan.md` is gone. It gave the size of earlier uncommitted work, and
  checkpoints leave none.

## Acceptance criteria

| ID | What | How it was checked |
|---|---|---|
| A1 | A blocked session is parked, and the next ready one starts | The ready rule in `scripts/test-status.sh`. The method is text, not run |
| A2 | The `Stop` hook sends Claude back to its own run | `scripts/test-hooks.sh`, with made-up hook input |
| A3 | Another conversation, an unreadable plan or no progress ends the turn | `scripts/test-hooks.sh` |
| A4 | When nothing is ready, both views say what each session waits for | `scripts/test-status.sh`, which compares the two readers |
| A5 | A session is saved as a checkpoint, and the effort is one commit | `scripts/test-hooks.sh`, for the gate. The whole path has not been run |
| A6 | Squashed checkpoints without a review are refused | `scripts/test-hooks.sh` |

Not checked: a real autopilot run with any of this. This effort ran on an older plugin, which
had none of these hooks. Nor macOS's own `awk`, or an eval case.

## What is left

- The user's yes to ADR-0017. Until then ADR-0011 is in force.
- A live run — [backlog entry](../../backlog.md#a-live-autopilot-run-with-the-run-rule)
- Commands that prompt outside auto mode —
  [backlog entry](../../backlog.md#autopilot-commands-that-prompt)
- macOS — [backlog entry](../../backlog.md#try-the-scripts-on-macos)
- No eval case for parking or checkpoints — [backlog entry](../../backlog.md#untested-paths)
