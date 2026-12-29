---
kind: reference
status: current
updated: 2026-12-29
owns: [requirements]
---

# Requirements

What must stay true of the harness, however it is built. The [glossary](./glossary.md) says
what a requirement is and gives the test for one. A choice goes in a
[decision record](../decisions/README.md).
[DDR-0004](../decisions/ddr/0004-requirements-apart-from-decisions.md) says why they are apart.

Platform limits and the design's boundaries are in [CLAUDE.md](../../CLAUDE.md), Architecture
(**Constraints** and **Boundaries**), where the skills read them. This doc does not repeat the
limits. How each guard works is in [hooks.md](./hooks.md).

## How to use this list

- **Code that breaks a requirement is a bug.** A change or a decision that would break one stops,
  and the user decides.
- **Only the user's yes** adds, changes or drops a requirement. The text is corrected in
  place, and Git keeps the history.
- **IDs are permanent.** A dropped requirement's number is not used again.
- **Hard cases.** A requirement may name a part (a log, the installer), but not how the
  promise is kept. If another limit or way of working would do, it is a choice, even when the
  user strongly prefers it. Split a statement that mixes both.
- **Served by** names the decisions that chose how to meet it, or "None".
- **Checked by** names what would fail if it broke, in the words of
  [rules-and-enforcers.md](./rules-and-enforcers.md). "Nothing" means only the text holds it.
- **Open** names what that check does not cover, and any place where the harness is known to
  break the requirement today.

## The user decides

| ID | Requirement | Served by | Checked by | Open |
|---|---|---|---|---|
| R1 | Nothing that is hard to undo, or that reaches other people, happens without the user's yes: merge, push, rebase, hard reset, tag, release and deploy. Each merge needs a yes of its own, for that merge; no approval of the work or the plan covers it. Turning on pull request reviews is the yes for the comments they post. Where the project sets `Autonomy: pr`, the user's approval of a plan, or their request for a single-session change, is the yes for pushing that work's branch, opening its pull request, and pushing and posting the answers to its review. It never covers main, a tag, a force push or a deletion | [DDR-0001](../decisions/ddr/0001-parallel-sessions-in-worktrees.md), [DDR-0008](../decisions/ddr/0008-autopilot-parks-and-checkpoints.md), [ADR-0021](../decisions/adr/0021-stop-points-and-push-guard.md), [DDR-0011](../decisions/ddr/0011-claude-merges-on-the-users-yes.md) | Permission, for the git commands. At `Autonomy: pr`, Hook: `push-guard.sh`, for a push and for `gh pr merge`, with its cases in `test-hooks.sh`. `test-install.sh` checks that a refresh keeps the rule for merge, and the one for push unless the project is at `pr` with the guard in place | A project's deploy command until the project adds it, a merge made on GitHub (at `pr` the guard asks about `gh pr merge`; at `ask` only the skill does), and another command with the same effect. At `pr`, nothing checks that a recorded approval had the user's yes, and a person who turns hooks off has no guard ([known gaps](./hooks.md#known-gaps-and-concerns)). In a committed autopilot effort each session pushes, and only the prompt asks for that yes (DDR-0008, item 9) |
| R2 | A commit waits for the user's yes. The yes is for that commit, or given once for all the commits of an effort or, at `Autonomy: pr`, of a session | [DDR-0001](../decisions/ddr/0001-parallel-sessions-in-worktrees.md), [DDR-0008](../decisions/ddr/0008-autopilot-parks-and-checkpoints.md), [ADR-0021](../decisions/adr/0021-stop-points-and-push-guard.md), [DDR-0011](../decisions/ddr/0011-claude-merges-on-the-users-yes.md) | Nothing | — |
| R3 | The harness never guesses a command that deploys or that changes a database. When the project does not name one, it stops and asks | [ADR-0002](../decisions/adr/0002-project-facts-in-named-claude-md-sections.md) | Nothing in the gate. Eval case 09, which is paid, for deploy | A missing database command |
| R4 | Installing or updating the harness never starts a paid model run. A project turns such runs on itself | [ADR-0022](../decisions/adr/0022-paid-runs-as-capped-project-scripts.md) | `test-install.sh`: the pull request review and the evaluator call no model until the project names one | Nothing checks that the installer itself calls none |

## Checks and reviews

| ID | Requirement | Served by | Checked by | Open |
|---|---|---|---|---|
| R5 | Work is checked, and code is reviewed, before it is committed. Claude never skips the check. A code review that is skipped leaves its reason in the history | [DDR-0005](../decisions/ddr/0005-small-changes-without-the-harness.md), [ADR-0019](../decisions/adr/0019-one-step-evaluator.md), [DDR-0007](../decisions/ddr/0007-what-a-commit-needs.md), [DDR-0008](../decisions/ddr/0008-autopilot-parks-and-checkpoints.md) | Hook: the commit gate, with its cases in `test-hooks.sh` | Code changed from the shell, a session without the plugin, and whether the review's findings were fixed ([known gaps](./hooks.md#known-gaps-and-concerns)) |
| R6 | A review that failed or did not run never looks like one that found nothing | [ADR-0022](../decisions/adr/0022-paid-runs-as-capped-project-scripts.md), [DDR-0011](../decisions/ddr/0011-claude-merges-on-the-users-yes.md) | `test-install.sh`, for a pull request review that fails, hits its spend cap, returns no text or uses another model, and for an evaluation that does so or leaves out a criterion | Line comments that were not posted ([backlog](../backlog.md#two-gaps-in-the-pull-request-review-script)), and a review inside a session, where the commit gate sees only that it was called |
| R7 | A pull request review is never handed comments from people outside the project. The pull request's own text and code are not covered: they are what is reviewed | [ADR-0022](../decisions/adr/0022-paid-runs-as-capped-project-scripts.md) | `test-install.sh`, for the comments the final review is given | Both reviewing runs can read GitHub, and nothing stops them from fetching the other comments ([backlog](../backlog.md#two-gaps-in-the-pull-request-review-script)) |
| R8 | When the harness cannot tell whether a step is allowed, it lets the user's work go on | [ADR-0004](../decisions/adr/0004-project-session-start-hook-sets-hooks-path.md), [ADR-0007](../decisions/adr/0007-facts-hooks-read-in-project-conf.md), [DDR-0002](../decisions/ddr/0002-agent-run-log.md), [ADR-0019](../decisions/adr/0019-one-step-evaluator.md), [ADR-0020](../decisions/adr/0020-autopilot-run-with-an-owner.md) | `test-hooks.sh`: input or a log that cannot be read, and no common history with the main branch | A machine without Node. One known conflict: the commit gate refuses a commit whose message it cannot read, when the review is missing (ADR-0019, item 5). When the log cannot be read, a small change without the harness is refused on the main branch, as any other edit there is (DDR-0005). The push guard asks when it cannot read a push, so a run nobody watches waits there (ADR-0021) |

## Projects and people's machines

| ID | Requirement | Served by | Checked by | Open |
|---|---|---|---|---|
| R9 | The harness fits any project, whatever its stack | [ADR-0002](../decisions/adr/0002-project-facts-in-named-claude-md-sections.md), [ADR-0022](../decisions/adr/0022-paid-runs-as-capped-project-scripts.md) | Review (the design read) | — |
| R10 | Installing or refreshing the harness never loses a project's edits to its own files. There are two exceptions: a person asks the installer to overwrite, and permission rules that the harness itself added and has retired, or that the project's `Autonomy` line turns off, are removed | [ADR-0001](../decisions/adr/0001-harness-owned-and-project-owned-files.md), [ADR-0021](../decisions/adr/0021-stop-points-and-push-guard.md) | `test-install.sh`, for the settings, the push rule at each `Autonomy` value, the project-owned files, and a project's own file where the harness has one | A project's change to a file the harness wrote and refreshes. Known conflict ([backlog](../backlog.md#a-refresh-puts-back-rules-and-hooks-a-project-deleted)): a refresh puts back harness permission rules and session hooks the project deleted (ADR-0004 chose this for the hooks) |
| R11 | The harness never overrides a setting a person chose on their machine, and tells them when it fills in an empty one | [ADR-0004](../decisions/adr/0004-project-session-start-hook-sets-hooks-path.md) | `test-hooks.sh` and `test-install.sh`, for git's hooks setting, the only one it fills in | — |
| R12 | Everyone who opens a clone in Claude Code gets the fast checks on commit and is told the session rule, with nothing to set up by hand, with or without the plugin. A clone that uses another hook tool keeps that tool, and a project can opt out | [ADR-0004](../decisions/adr/0004-project-session-start-hook-sets-hooks-path.md) | `test-hooks.sh` for both parts, and `test-install.sh` that an install includes them | An older install, until it is refreshed. A project whose own `.githooks/pre-commit` does not call `scripts/check`: the installer and `doctor` say so, but commits there are unchecked until someone adds the call |
| R16 | Secrets in a project's files stay out of Claude's context | None | Hook: `pre-edit-protect.sh`, on reads, with its cases in `test-hooks.sh` | A search or a shell command that prints the file, a secret in a file the project has not listed, and a session without the plugin |

## Watching the work

| ID | Requirement | Served by | Checked by | Open |
|---|---|---|---|---|
| R13 | Watching the work never changes it | [ADR-0015](../decisions/adr/0015-local-status-view.md) | `test-status.sh` compares every file of the repository, Git's own included, before and after | — |
| R14 | Watching the work sends no repository data off the user's machine | [ADR-0015](../decisions/adr/0015-local-status-view.md) | `test-status.sh`: no other address of the machine answers, a request needs the token, and the page names no outside address | Nothing checks that the program behind the page calls out to no one |
| R15 | What the harness logs by itself holds no conversation text | [DDR-0002](../decisions/ddr/0002-agent-run-log.md), [ADR-0020](../decisions/adr/0020-autopilot-run-with-an-owner.md) | `test-hooks.sh`, for the log of agent runs | No case checks the log of edits, reviews and prompts, which today holds none |
