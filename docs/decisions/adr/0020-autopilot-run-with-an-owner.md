---
kind: decision
date: 2026-12-29
status: current
---

# ADR-0020: The main conversation drives an autopilot run, and a Stop hook continues it from an owned run file

- **Status:** Accepted (2026-12-29)
- **Date:** 2026-12-29
- **Supersedes:** [ADR-0017](./0017-autopilot-runs-to-the-end.md), together with
  [DDR-0008](../ddr/0008-autopilot-parks-and-checkpoints.md), which holds what a run decides, saves and asks.
  No behaviour changes.
- **Amends:** [ADR-0015](./0015-local-status-view.md), item 1, as ADR-0017 did: the viewer reads
  `plan.md` with the hooks' parser (item 2), and can say that an unfinished effort has nothing ready.
  [DDR-0001](../ddr/0001-parallel-sessions-in-worktrees.md), as its amendment of 2026-11-12 says: under
  autopilot, one conversation may drive session agents (item 1).
- **Builds on:** [ADR-0019](./0019-one-step-evaluator.md) (the evaluator, which the Stop hook asks);
  [DDR-0002](../ddr/0002-agent-run-log.md) (an agent's hook calls carry its parent's session id).

## Context

Autopilot runs an approved effort without the user. Something has to start each session, and to notice
when Claude ends its turn with sessions left. An overnight run in December 2026 stopped after 11
minutes.

Probes (2026-12-25) found that a Stop hook can send Claude back repeatedly, that its input tells waiting
for an agent from stopping, and that the session id is stable enough to name an owner
([details](../../reference/hooks.md#what-claude-code-tells-the-hooks)).

This decision serves [R8](../../reference/requirements.md) (work goes on when the harness cannot decide)
and [R15](../../reference/requirements.md) (no conversation text logged).

## Decision

In the context of an autopilot run, facing turns that end with work left, we decided for a main
conversation that starts one agent per session, and a Stop hook that sends it back while it owns a run
with a ready session (and against an outside loop, `/goal`, or holding any conversation), to keep a run
going where the user can still answer it, accepting that it catches only the turns the hook sees.

1. **One mother branch, one agent per session.** No session gets a branch. The main conversation starts
   one built-in agent per session, one at a time; its fresh context stands in for `/clear`. Each session
   follows `simple-session`, up to its check, and keeps the docs ledger. The main conversation runs
   `scripts/check` again when the agent returns.
2. **One plan parser on the hooks' side.** `plugin/hooks/plan.mjs` reads `plan.md` and holds the ready
   rule ([DDR-0008](../ddr/0008-autopilot-parks-and-checkpoints.md), item 2). The Stop hook and the status
   view use it. The session-start script, which must work without the plugin, has a copy in awk, and a
   test compares them. Still nothing depends on the viewer.
3. **The run has an owner.** `yotamake-autopilot`, a JSON file in the worktree's git directory, records
   the working folder, the session id of the conversation that owns the run, the mother branch, the
   commit the run started from, the attempts for each session, and whether the run is stopped and why.
   - Claude writes it only with the plugin's command, `autopilot.mjs`, which takes the owner from
     `CLAUDE_CODE_SESSION_ID`.
   - The last conversation to claim the run owns it, so resuming after `/clear` moves it.
   - A run whose work is committed is marked landed. The next on that branch starts from the new commit.
   - There is one run per worktree. The file holds no conversation text (R15).
4. **The run rule.** When a turn ends, the Stop hook sends Claude back if all of these hold: this
   conversation owns the run, the run is not stopped, `README.md` still says autopilot is on,
   `background_tasks` is present and empty, and the plan has a ready session. The message names the
   effort, the session and the way to stop the run, so it does not read as a stray instruction. This rule
   ignores `stop_hook_active`; the check rule ([DDR-0007](../ddr/0007-what-a-commit-needs.md), item 1) still
   blocks once only.
5. **The no-progress cap.** The hook sends Claude back at most three times while `plan.md` stays the
   same. Then the turn ends, until the plan changes. Three is under Claude Code's own cap of 8, which
   stays.
6. **It fails open (R8).** When the run file, the plan or the hook input cannot be read, when
   `background_tasks` is missing, or when Node is missing, the turn ends. Better a run that stops than a
   conversation that cannot.

### Alternatives considered

- **An outside loop of `claude -p` runs.** It has a spend cap, but nobody could answer a permission
  prompt.
- **Claude Code's `/goal`.** The user must type it, `/clear` removes it, and a model judges what the
  plan already states.
- **Holding any conversation while an effort has autopilot on.** It would trap unrelated ones.
- **Taking the owner from the hook's view of an edit to `README.md`.** A resumed run may not edit it,
  and any conversation that does would take the run over.
- **A branch per session.** More merges for the same safety.

## Consequences

- **Positive:** a lost turn does not end the run.
- **Negative / accepted trade-offs:**
  - The rule covers only the plan's sessions, not close-out, the review or the report. Nor does it see a
    turn that ended on an API error or a usage limit.
  - A background task that never ends looks like waiting.
  - A run has no cap in money: Claude Code offers that only for `claude -p`.
  - With the plugin off, nothing keeps the run going.
- **Invariants this protects:** a hook never holds a conversation that does not own the run.

## References

- `plugin/hooks/plan.mjs`, `run-file.mjs`, `autopilot.mjs`, `stop-check-ran.sh`
- [hooks.md](../../reference/hooks.md#the-run-rule), the run rule
- [Autopilot runs that do not stall](../../records/2026/2026-12-25-durable-autopilot.md)
