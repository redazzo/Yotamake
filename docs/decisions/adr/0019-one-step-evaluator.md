---
kind: decision
date: 2026-12-29
status: current
---

# ADR-0019: One evaluator judges the gated steps, from one step table and an events log per worktree

- **Status:** Accepted (2026-12-29)
- **Date:** 2026-12-29
- **Supersedes:** [ADR-0014](./0014-commit-gate-and-pr-review-fixes.md), together with
  [DDR-0007](../ddr/0007-what-a-commit-needs.md), which holds what the gates ask for. No gate decides
  differently.
- **Amends:** [ADR-0007](./0007-facts-hooks-read-in-project-conf.md), item 4, as ADR-0014 did: the
  plugin has a second reader, in Node (item 6).
- **Builds on:** [ADR-0021](./0021-stop-points-and-push-guard.md), item 2 (`git commit` is under `allow`,
  so no prompt stands behind the gate).

## Context

A session runs `scripts/check` and both review skills before it commits. Sometimes one was missed. Each
miss was fixed with more wording in a skill, which made the next more likely. So the order had to move
into something that can refuse.

A probe (2026-11-18) found that hooks see enough: each edit, a review skill that Claude calls
or the user types, and which calls a subagent made
([details](../../reference/hooks.md#what-claude-code-tells-the-hooks)).

This decision serves [R5](../../reference/requirements.md) (check and review before a commit) and
[R8](../../reference/requirements.md) (work goes on when the harness cannot decide).

## Decision

In the context of steps due before a commit or the end of a turn, facing skill wording that does not
reliably enforce them, we decided for hooks that ask one evaluator, which reads one step table
and one events log per worktree (and against a workflow framework, a bash evaluator, or state keyed by
session), to keep the order in one place and out of skill text, accepting that the gates see only what
Claude Code reports to hooks.

1. **One step table.** `plugin/hooks/steps.json` lists what each gated action, `commit` and `stop`,
   needs: the steps after the last edit, the steps in the review window, and what waives them. The
   order lives only there. A new step is a change to the table, not a new hook. The table also has the
   settings of two rules decided elsewhere: the autopilot run rule, part of `stop`
   ([ADR-0020](./0020-autopilot-run-with-an-owner.md), item 4), and the small change without the harness
   ([DDR-0005](../ddr/0005-small-changes-without-the-harness.md)).
2. **One evaluator.** `plugin/hooks/steps.mjs`, dependency-free Node, appends the events and answers
   for an action. The Stop hook and the commit gate both ask it, so they cannot disagree.
3. **An events log per worktree.** `yotamake-events` in the worktree's git directory has one JSON line
   per event, in the order written, with the HEAD it saw. It is keyed by worktree, not by session, so
   a subagent's edits and reviews count for the checkout they touched. An edit goes to the edited
   file's worktree. A review or a prompt has no path, so it goes to that of the hook's `cwd`.
4. **Four sources.**
   - **Edits**, from the edit tools. Docs are marked, and git-ignored files left out.
   - **Reviews**, from a Skill call or a typed command with exactly the name `simplify` or
     `code-review`. A plugin's `x:simplify` is another skill.
   - **The user's prompts.** Those Claude Code sends itself, an agent's finish notice and its hand-back,
     are left out by how they start. An unknown kind counts as the user's, so a gap in that list costs
     an extra review, never a missed one.
   - **The check**, from the `yotamake-check-passed` stamp that the project's own `scripts/check`
     writes when a full run passes.

   A `without-harness` event is logged too (DDR-0005, item 4). The gates do not read it.
5. **The commit gate is in the plugin's Bash hook,** `pre-bash-git.sh`, which already recognises a
   `git commit`. It refuses with exit 2 and names the missing step and the waivers. It reads only the
   commit's own message, and one it cannot read counts as having no waiver. A commit that finishes a
   merge is not gated, as `git merge` is not.
6. **One reader of `project.conf` per language, in the plugin.** `read_fact` in `lib.sh` serves the bash hooks, and
   `readFact` in `steps.mjs` the evaluator. Passing the facts in from bash would start Node once more
   for each hook call. A test checks that both agree. To save a start too, `record-event.sh`
   first drops events that cannot count, by a text match.
7. **It fails open (R8).** The gates refuse only when they can read their input, the log and git, and
   see a step missing. After an error, or without Node, the action goes through. For a commit, only the
   pre-commit hook is then left.

### Alternatives considered

- **A workflow framework.** It would be an npm dependency, which the Constraints rule out, and seeing
  the events is the hard part, not ordering them.
- **An evaluator in bash.** Comparing positions in JSON lines there is fragile.
- **State keyed by session.** It ties the gates to how Claude Code gives out ids.
- **Reading the transcript to tell whose prompt it is.** Its format is undocumented, and it may not be
  written yet when the hook fires.

## Consequences

- **Positive:** skills need not repeat the order, and both gates follow one table.
- **Negative / accepted trade-offs:**
  - The gates do not see an edit made through Bash.
  - Without the plugin, or with hooks off, nothing refuses.
  - A review counts for the checkout of the hook's `cwd`, which may not be the one it read.
- **Invariants this protects:** the step order lives only in `steps.json`. A gate refuses only when it
  can decide. The project-owned `scripts/check` does not change.

## References

- `plugin/hooks/`, `scripts/test-hooks.sh`
- [Commit gate on session steps](../../records/2026/2026-11-18-commit-gate.md)
