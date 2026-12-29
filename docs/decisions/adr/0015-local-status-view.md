---
kind: decision
date: 2026-12-22
status: current
---

# ADR-0015: A read-only viewer on the user's own machine shows where the work stands

- **Status:** Accepted (2026-12-22), amended 2026-12-25
- **Date:** 2026-12-22
- **Work record:** [Agent run status](../../records/2026/2026-12-22-agent-run-status.md)
- **Builds on:** [DDR-0002](../ddr/0002-agent-run-log.md) (the run log, where the viewer gets agent
  runs); [ADR-0019](./0019-one-step-evaluator.md) (the evaluator, whose judgement
  of the missing steps the viewer shows).

## Context

The state of an effort is spread over several files. To see where it stands, the user opens
`plan.md`, `log.md` and `decisions.md` by hand. The steps still missing before a commit, and the
agents that run, are in logs in the git directory that nobody reads by hand. The need is
greatest while autopilot is busy, when the user cannot ask Claude in that conversation.

The plugin so far is skills, hooks and a template: text Claude reads, and scripts that run for
a moment and end. A program the user leaves running, with a page in the browser, is a new
kind of part that the Architecture's Style did not include, so it needs a decision.

This decision serves [R13](../../reference/requirements.md) (watching changes nothing) and
[R14](../../reference/requirements.md) (no repository data leaves the machine).

## Decision

In the context of following work that goes on without the user, facing state spread over
several files, we decided for a read-only viewer that runs on the user's own machine, as a
command and a live page (and against a hosted page, a terminal UI library, reading Claude
Code's own files, and watching files), to show in one place where the work stands,
accepting a new kind of part to maintain.

1. **A read-only viewer.** `plugin/status/` is dependency-free Node. One collector turns a
   repository path into one status model, from the efforts' files, git, both logs and, when
   it is there, `claude agents --json`. The terminal command and the web page both show that
   model, so they cannot disagree. To meet R13, neither writes to the repository or its git
   directory, and neither can stop, approve or change
   anything. A source that is missing leaves a gap
   that the view names: without a run log it still shows the efforts and the gate steps.
2. **A server for this machine only.** The page is served by Node's `http` on 127.0.0.1
   (R14). It needs a random token made at each start, accepts only GET, and shows repository
   text as text, never as HTML. The page asks for the model again every few seconds. The
   server exits by itself when no page has asked for a while.
3. **Started by a person.** The user or a skill starts the viewer. No hook does, and no gate
   or skill step depends on it.

### Alternatives considered

- **A hosted page.** It would break R14.
- **A terminal UI library.** It would be an npm dependency, which the Constraints rule out.
- **Reading Claude Code's transcripts or job files.** They hold more, but their format is not
  a stable interface.
- **Watching files instead of asking again.** File watching differs between Linux and macOS.

## Consequences

- **Positive:** the user sees session status, open questions, agent runs and missing steps in
  one place. The viewer reuses the evaluator, so it names the same missing steps as the commit
  gate.
- **Negative / accepted trade-offs:**
  - The viewer reads the efforts' files by their format, so a change to the `plan.md` or
    `decisions.md` template may need a change here.
  - Any process of the same user could read the token and so the page. It shows nothing that
    process could not read from disk.
- **Invariants this protects:** the viewer never writes to the repository (R13); the server never
  listens beyond this machine (R14);
  nothing in the method needs the viewer to run.

## References

- `plugin/status/`, `plugin/skills/status/SKILL.md`
- [status-view.md](../../reference/status-view.md): how it works now

## Amendment (2026-12-25, written here 2026-12-29): the viewer uses the hooks' plan parser

The viewer reads `plan.md` with a parser that the hooks own, and can say that an unfinished effort has
nothing ready (item 1). ADR-0017 made this change, and [ADR-0020](./0020-autopilot-run-with-an-owner.md), item 2,
now says it. Nothing depends on the viewer, as before.
