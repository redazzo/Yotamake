---
kind: decision
date: 2026-12-22
status: current
---

# DDR-0002: Hooks log each agent run in a file of its own, one per repository

- **Status:** Accepted (2026-12-22)
- **Date:** 2026-12-22
- **Work record:** [Agent run status](../../records/2026/2026-12-22-agent-run-status.md)
- **Builds on:** [ADR-0019](../adr/0019-one-step-evaluator.md) (the events log, which
  this leaves alone; the evaluator that writes both; hooks that fail open);
  [ADR-0020](../adr/0020-autopilot-run-with-an-owner.md), item 1 (autopilot runs an effort's sessions in
  subagents); [DDR-0001](./0001-parallel-sessions-in-worktrees.md) (sessions in linked
  worktrees).

## Context

Autopilot runs an effort's sessions in agents, without the user, and nothing records which
agents ran. `yotamake-events` holds edits, reviews and prompts, so an agent that edits nothing
leaves no trace.

A probe (2026-12-22, Claude Code 2.1.354, four headless runs with hooks that logged their raw
input) found what hooks can see of an agent:

- `SubagentStart` and `SubagentStop` both fire for foreground agents, background agents, an
  agent started by another agent, and the fork `/code-review` starts. Both carry
  `session_id`, `agent_id`, `agent_type` and `cwd`. The stop adds `last_assistant_message`
  and `agent_transcript_path`. Neither has a field for the task description.
- An agent resumed with `SendMessage` fires both again, with the same `agent_id`.
- An agent stopped with the `TaskStop` tool fires no `SubagentStop`. `PostToolUse` on
  `TaskStop` fires, and its response has the `agent_id` as `task_id`, with `task_type`
  `local_agent`.
- `cwd` is the session's folder, except for an agent with `isolation: worktree`, whose `cwd`
  is its own worktree. Claude Code removes that worktree when the agent changed nothing, and
  its git directory goes with it.
- The description and the `agent_id` appear together in `PostToolUse` on `Agent`: at launch
  for a background agent, but only at the end for a foreground one. A background agent is
  also named in the `background_tasks` list of `Stop` and `SubagentStop`. Nothing ties the
  two together while a foreground agent runs.

This decision serves [R15](../../reference/requirements.md) (no conversation text in logs)
and [R8](../../reference/requirements.md) (work goes on when the harness cannot decide).

## Decision

In the context of agents that work without the user, facing runs that leave no trace, we
decided for a log of agent starts and stops, written by hooks to one file per repository (and
against adding them to the events log, or a log in each worktree), to know which agents ran and
which still run, accepting that the log sees only what Claude Code reports to hooks.

1. **A log of its own.** Hooks append agent starts and stops to `yotamake-runs`, one JSON
   line each. They do not go in `yotamake-events`: the gates read positions and HEAD changes
   from that whole log, and more lines would trim it earlier. `steps.json` and the gate rules
   do not change.
2. **One log per repository.** The file is in the common git directory, which all worktrees
   share, and each line names the worktree it came from. When it is full it is renamed to
   `yotamake-runs.1`, replacing the older one, so the oldest runs are dropped in time.
3. **What it holds.** Each line has the event, the agent's id and type, the Claude session,
   the worktree and the time. To meet R15, it leaves out the agent's last message, its
   transcript path and its task description.
4. **What makes a run.** A run goes from a start to the next stop with the same `agent_id`. A
   start after a stop is a new run of the same agent. A stop is a `SubagentStop`, or a
   `TaskStop` call that names the agent. A run with neither is lost once its Claude session
   is known to be gone.
5. **The same rules as the other hooks.** The recorder is `steps.mjs`. It writes only in a
   repository whose `scripts/check` writes the gate stamp, never blocks (R8), and records
   nothing when it cannot decide.

### Alternatives considered

- **Run events in `yotamake-events`.** One log fewer, but it could change what the gates
  decide.
- **A run log in each worktree's git directory,** as the events log is. It would be deleted
  with an isolated agent's worktree, and its runs with it.
- **Logging the task description too.** It would say what a run is for, but it is conversation
  text, and for a foreground agent hooks can tie it to the id only once the agent has ended.

## Consequences

- **Positive:** every agent run Claude Code reports leaves a trace that outlives the agent's
  worktree. Anything that shows agent runs reads one log.
- **Negative / accepted trade-offs:**
  - The log has an agent's type, not its task. Every autopilot session runs in the same
    type of agent, so the log alone does not say which session a run belongs to.
  - An agent that ends in a way hooks do not report leaves a start with no stop. It counts as
    running until its Claude session is gone.
  - With the plugin off, no runs are recorded.
- **Invariants this protects:** run events never change a gate decision; no conversation text
  is copied into the run log (R15).

## References

- `plugin/hooks/steps.mjs`, `plugin/hooks/record-event.sh`, `plugin/hooks/hooks.json`
- [hooks.md, "The run log"](../../reference/hooks.md#the-run-log): the format and how to read it
