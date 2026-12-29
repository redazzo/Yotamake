---
kind: decision
date: 2026-12-25
status: superseded
---

# ADR-0021: An autopilot run parks what is blocked, saves each session as a checkpoint, and is kept going until nothing is ready

- **Status:** Superseded by [ADR-0027](./0027-autopilot-run-with-an-owner.md) and [DDR-0028](./0028-autopilot-parks-and-checkpoints.md) (2026-12-29). Was Accepted (2026-12-25), amended 2026-12-25 by ADR-0022 and 2026-12-29 by DDR-0026.
- **Date:** 2026-12-25
- **Work record:** [Autopilot runs that do not stall](../records/2026/2026-12-25-durable-autopilot.md)
- **Supersedes:** [ADR-0012](./0012-autopilot-one-commit-per-effort.md) (with its amendment).
  This ADR restates autopilot as a
  whole. It changes when a run stops, adds checkpoint commits, and adds a hook that keeps the
  run going.
- **Amends:** [ADR-0015](./0015-commit-gate-and-pr-review-fixes.md): item 5, a checkpoint commit
  or a move back to an ancestor starts no new review window; item 7, one more trailer reason,
  `checkpoint`; items 1, 2 and 6, the `stop` action also has the run rule (item 9 below).
  ADR-0015 is superseded: [DDR-0026](./0026-what-a-commit-needs.md), items 3 and 4,
  and [ADR-0025](./0025-one-step-evaluator.md), item 1, now say this.
  [ADR-0017](./0017-local-status-view.md), item 1: the viewer reads `plan.md` with a parser that
  the hooks own, and can say that an unfinished effort has nothing ready. Nothing depends on the
  viewer, as before.
  [ADR-0013](./0013-commit-gated-not-prompted.md), item 4: approving the plan is the user's yes
  for the checkpoint commits; the effort's own commit still waits for the yes to the report.
  [DDR-0005](./0005-parallel-sessions-in-worktrees.md), rule 3: a session may also start when one
  it needs is `skipped`, not only `done`.
- **Builds on:** [DDR-0005](./0005-parallel-sessions-in-worktrees.md) (the `Needs:` line);
  [DDR-0016](./0016-agent-run-log.md) (an agent's hook calls carry its parent's session id);
  [DDR-0018](./0018-session-size-principle.md) (how a session is sized; where it names
  ADR-0012, this one applies).

## Context

ADR-0012 lets an approved effort run without the user between sessions. In practice a run
stalls. Every step that says "ask the user" pauses the whole run, even when later sessions do
not depend on the answer. Nothing notices when Claude simply ends its turn with sessions left.
An overnight run in December 2026 stopped after 11 minutes at a question.

Its work is also fragile. In the local setup everything stays uncommitted until the end, so a
session that was cut off cannot be told from the finished ones.

Saving each session as a commit raises two problems. Both review skills read `git diff HEAD`,
which hides committed work. And the commit gate starts a new review window whenever HEAD moves.

### What the probes showed

On 2026-12-25, with Claude Code 2.1.358, in headless runs (`claude -p`, Haiku) with a hook that
logged every event:

- **A Stop hook can keep a run going.** A hook that exits 2 sends Claude back, also when
  `stop_hook_active` is true. With a tool call in most turns, 11 blocks in a row all worked.
- **The cap counts turns without a tool call.** With no tool call, 8 blocks worked, and Claude
  Code ended the turn at the ninth. This matches the documentation: the cap is 8, any tool call
  resets the count, and `CLAUDE_CODE_STOP_HOOK_BLOCK_CAP` changes it.
- **Claude doubts a hook that repeats itself.** After a few identical messages it refused the
  instruction twice and read the hook's source.
- **`background_tasks` tells waiting from stopping.** While a background agent ran, the Stop
  input listed it, with `type` `subagent` and `status` `running`. After its report the list was
  empty.
- **The session id is stable.** `PostToolUse` for an Edit and for a Bash command, and the later
  `Stop`, all carried one `session_id`. It stayed the same after `--resume` and after `/compact`,
  and changed with `--fork-session`. A Bash command sees the same id in
  `CLAUDE_CODE_SESSION_ID`, which is documented to match the hooks' field and to change on
  `/clear`.
- **Squashing passes unreviewed work (no model needed).** With the evaluator as it is, two
  checkpoints followed by `git reset --soft` left no step missing, though no review had run.

Not probed: an interactive conversation, automatic compaction, and `/clear`.

This decision serves [R1](../reference/requirements.md) (the user's yes for what is hard to undo
or reaches others), [R2](../reference/requirements.md) (the user's yes for a commit),
[R5](../reference/requirements.md) (check and review before a commit) and
[R8](../reference/requirements.md) (work goes on when the harness cannot decide).

## Decision

In the context of a multi-session effort whose spec and plan the user approved, facing runs that
stall at a question or a lost turn, we decided for parking blocked sessions, a checkpoint commit
for each local session, and a Stop hook that sends the run's own conversation back while a
session is ready (and against pausing the run, uncommitted work, and an outside loop), to let an
approved effort run as far as it can alone, accepting that more is decided without the user and
that the one review still reads the whole effort at once.

**Starting and running**

1. **On by default.** Approving S0's spec and plan starts autopilot, unless the user turns it off
   in the same answer ("approve, step through"). S0's last message says so. It lists each open
   decision with the recommendation autopilot will take, and says that a local run makes
   checkpoint commits. The folder's `README.md` records `Autopilot: on` or `off`, and
   `decisions.md` has a row for the choice. The user can switch it when resuming.
2. **One mother branch, one agent per session.** No session gets a branch. The main conversation
   starts one built-in agent per session, one at a time; its fresh context stands in for
   `/clear`. Each session follows `simple-session`: design check, work, owning doc,
   `scripts/check`, the docs ledger. The main conversation runs `scripts/check` again when the
   agent returns.
3. **The ready rule.** A session is ready when its status is `todo` or `in progress`, it is not
   in progress in another worktree, and every session in its `Needs:` line is `done` or
   `skipped`. `Needs: none`, or no such line, means it needs nothing.
   - `skipped` counts, because a skipped session will never deliver anything to wait for. Whoever
     skips a session first changes the sessions that relied on it.
   - `parked` and `waiting for review` do not count, nor does a name the plan does not have.
   - The run takes the first ready session in plan order. One left `in progress` therefore comes
     before later ones.
   - One parser on the hooks' side holds this rule. The hook and the status view use it, and the
     session-start script, which must work without the plugin, is tested against it.

**When something is in the way**

4. **Decide and log.** An open question does not stop a run. The session takes the
   recommendation, or the best choice it can defend from the spec, the plan and the findings. It
   writes it in `decisions.md` as `assumed`, with what it costs if wrong. The report lists every
   one.
5. **Park.** A session that cannot go on is marked `parked: <reason>`, and the run takes the next
   ready one. A session is parked when:
   - it meets a design conflict, or needs a requirement changed: the rule is the project's, and
     only the user changes it;
   - it needs a real answer that nobody may assume, such as a yes to paid runs;
   - its second attempt failed (item 6).

   Its uncommitted changes go into a named `git stash`, new files included and the working folder
   left out, so the next session starts from a clean tree. `log.md` names the stash. In the
   committed setup the changes are also saved as a patch in the working folder, since the
   container may go. When the user answers, the session goes back to `todo` with its attempts
   reset.
6. **Two attempts.** An attempt is one agent given the session. Inside it, a failing check gets
   two fixes. The session is parked when its second attempt also ends without a finished session
   and a passing check. The attempts are counted in the run file (item 8), so they survive a
   compaction or a new conversation.
7. **Four stops.** Only these stop the whole run and ask the user:
   - an action that cannot be undone;
   - a security-sensitive action;
   - an effect outside the branch that the approval does not cover;
   - a plan so broken that every way forward is a guess.

   Autopilot never merges into the main branch, tags or deploys without a yes, and in the local
   setup never pushes without one (R1).

**Keeping the run going**

8. **The run has an owner.** `yotamake-autopilot`, a JSON file in the worktree's git directory,
   records the working folder, the session id of the conversation that owns the run, the mother
   branch, the commit the run started from, the attempts for each session, and whether the run is
   stopped and why. Claude writes it with a command of the plugin, when it starts or resumes
   autopilot. The command takes the owner from `CLAUDE_CODE_SESSION_ID`. The last conversation to
   claim the run owns it, so resuming after `/clear` moves it. A run whose work is committed is
   marked landed, and the next one on that branch starts from the new commit. There is one run per worktree. The
   file holds no conversation text (R15).
9. **The run rule.** When a turn ends, the Stop hook sends Claude back if all of these hold: this
   conversation owns the run, the run is not stopped, `README.md` still says autopilot is on,
   `background_tasks` is present and empty, and the plan has a ready session. The message says
   which effort this is, names the session, and says how to stop the run properly, so that it
   does not read as a stray instruction. This rule ignores `stop_hook_active`; the check rule of
   DDR-0026, item 1, still blocks once only.
10. **The no-progress cap.** The hook sends Claude back at most three times while `plan.md` stays
    the same. After that the turn ends, until the plan changes. Three is under Claude Code's own
    cap of 8, which stays as it is.
11. **It fails open (R8).** When the run file, the plan or the hook input cannot be read, when
    `background_tasks` is missing, or when Node is missing, the turn ends. A run that stops is
    better than a conversation that cannot.

**Saving the work, and the review**

12. **Local setup: checkpoints.** When a session's `scripts/check` passes, the main conversation
    commits its work to the mother branch, with the trailer `Review-skipped: checkpoint`. The
    check is never waived. The approval in item 1 is the yes for these commits (R2). They are
    never pushed or merged: they are unreviewed, and exist only until the end of the run.
13. **Local setup: reset, review, commit, in that order.** After close-out, the main conversation
    writes the last checkpoint's hash in `log.md`, so that nothing is lost if the run is cut off.
    Then:
    1. `git reset --soft` to the commit the run started from. The whole effort is uncommitted
       again, so the reviews can read it.
    2. The review (`/simplify`, the design read, `/code-review`), once, on the whole effort, and
       `scripts/check` again after its fixes.
    3. After the user's yes, one commit for the effort, then the version bump as its own.
14. **The window rule.** For the commit gate, two moves of HEAD start no new review window: to a
    commit when every commit in between has the `checkpoint` reason, and back to an ancestor.
    Any other move starts one, as before. So the squashed commit still needs a review that came
    after the first code edit of the effort, or after the last prompt before its last code edit.
    When git cannot say what a move was, the evaluator treats it as it does today.
15. **Committed setup.** Its container can be thrown away, so each session is reviewed, committed
    as `(S<N>)` and pushed, with no checkpoints. At the end it deletes its folder in a commit of
    its own, then bumps.

**The end**

16. **One end, also with parked sessions.** When no session is ready, the run closes out what is
    done, reviews it, writes one report and asks one question: commit and merge, or commit, push
    and open a pull request. On no, nothing is committed, deleted or bumped.
    - With parked sessions, the report starts with them: what each waits for, and which sessions
      wait for it. On yes the finished work lands with its own version bump, and the working
      folder stays. The parked sessions run later, from an up-to-date main branch.
    - When no session finished, there is nothing to land: the report gives only what is parked.
    - The folder is deleted only when every session is `done` or `skipped`.
17. **Turned off partway.** The run is marked stopped. In the local setup, the work so far goes
    through item 13. Then the effort goes on session by session.

### Alternatives considered

- **Pausing the whole run at any question (ADR-0012).** One question at night costs the night.
- **Leaving the work uncommitted (ADR-0012).** A cut-off session cannot be told from the finished
  ones, and a parked one cannot be set aside.
- **A review for each checkpoint.** It re-reads little, but costs a full review per session, and
  the user asked for one commit per effort.
- **A branch per session.** Merges on top of checkpoints, for the same safety.
- **Letting the gate judge the squash by its message.** It would trust Claude to say a review is
  needed, which is what the gate exists to check.
- **Holding any conversation while an effort has autopilot on.** It would trap an unrelated
  conversation in the same repository.
- **Taking the owner from the hook's view of an edit to `README.md`.** The probe shows it would
  work. But a resumed run may not edit that file, and any conversation that corrects it would
  take the run over.
- **Claude Code's `/goal`.** The user must type it, `/clear` removes it, and a model judges from
  the conversation what the plan already states.
- **An outside loop of `claude -p` runs.** It has a spend cap, but nobody could answer a
  permission prompt, and it would be a second way to run an effort.
- **A skipped session that blocks the ones needing it.** They could never start, with no question
  left for the user to answer.

## Consequences

- **Positive:** one blocked session costs only itself and what needs it. A finished local session
  survives a crash. A lost turn does not end the night. The commit gate covers squashed work.
- **Negative / accepted trade-offs:**
  - More is decided without the user, and found out at the report.
  - The review reads a diff over the session limit, so it is weaker than one per session, and
    the effort is reverted as a whole.
  - Unreviewed commits exist on the mother branch during a run. The gate trusts the `checkpoint`
    trailer, as it does the others. It does not stop a merge of checkpoints: the merge prompt and
    the skill do.
  - A longer review window accepts a review that ran early in the effort. The order in item 13,
    not the gate, puts the review after the last session.
  - The rule covers only the plan's sessions: a turn lost during close-out, the review or the
    report is not sent back. Nor is one that ended on an API error or a usage limit, where no
    Stop hook runs.
  - A background task that never ends, such as a development server, looks like waiting, so the
    run is not sent back.
  - A run is not capped in money: Claude Code offers that only for `claude -p`.
  - With the plugin off, nothing keeps the run going, and the user resumes it by hand.
- **Invariants this protects:** each session is sized by `simple-session`, "Check the size", runs
  in one agent at a time and passes `scripts/check`. A hook never holds a conversation that does
  not own the run. No checkpoint reaches the main branch or a remote (R1). The effort's commit is
  reviewed (R5) and waits for the user's yes (R2).

## Tested

The probes above. From ADR-0012: a built-in agent can call `/simplify` and `/code-review`, but
`/simplify` ran there without its parallel reviewers, so the main conversation runs the review
(2026-11-12, Claude Code 2.1.322).

## References

- `plugin/reference/autopilot.md`, `plugin/skills/multi-session/SKILL.md`,
  `plugin/skills/multi-session/templates/`
- `plugin/hooks/steps.json`, `plugin/hooks/steps.mjs`, `plugin/hooks/stop-check-ran.sh`,
  `plugin/hooks/pre-bash-git.sh`
- `plugin/status/collect.mjs`, `plugin/template/.claude/yotamake/session-context.sh`
- Claude Code documentation, read 2026-12-25: hooks ("Stop input"), environment variables
