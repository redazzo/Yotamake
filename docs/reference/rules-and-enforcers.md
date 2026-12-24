---
kind: reference
status: current
updated: 2026-12-25
owns: [rule-enforcers]
---

# Rules and what enforces them

Each rule in this repository's [CLAUDE.md](../../CLAUDE.md) and what enforces it. A rule
held only by text depends on Claude remembering it, and that is where repeated mistakes come
from.

The enforcers, strongest first:

- **Hook:** a plugin hook in `plugin/hooks/` blocks the action as it happens. How each one
  works, and what gets past them (edits made from the shell), is in
  [hooks.md](./hooks.md).
- **Permission:** the `ask` list in `.claude/settings.json`, so a person approves the command.
- **Check:** `scripts/check` fails. The name in brackets is the check's name in its output,
  or the rule name `scripts/consistency.mjs` prints.
- **Review:** a reviewer reads the diff (`simple-session`, "Review"). A judgment, not a
  guarantee.
- **Nothing:** only the text.

`scripts/check` also enforces rules that `CLAUDE.md` does not state. Their list is in the
header comments of `scripts/consistency.mjs` and `scripts/docs/lint-docs.mjs`, not here.

## How to use this table

- **A new or changed rule**, or a step in `plugin/hooks/steps.json` (ADR-0015), updates its
  row in the same branch, naming its enforcer or "Nothing".
- **A mistake corrected twice:** find its row. If it says "Nothing" or "Review", add an
  enforcer higher up the list: a hook, then a check, then a clearer line of text. Then change
  the row.

## Sessions and branches

| Rule | Enforcer |
|---|---|
| Every change to code, tests or docs runs as a session | Nothing. `session-context.sh` restates it at session start. The rows below cover its checks and review |
| No edits while the main branch is checked out | Hook: `pre-edit-main-branch.sh` |
| No commits on the main branch | Hook: `pre-bash-git.sh` |
| Leave the files in `.claude/yotamake/protected-paths.conf` alone | Hook: `pre-edit-protect.sh` |
| Branch names use one of the prefixes | Nothing |
| A change fits in one session (about 400 lines or 15 files) | Nothing. `simple-session`, "Check the size", is a judgment. Under local autopilot, `autopilot.md` sets when size splits a session |
| Commits follow Conventional Commits | Nothing |

## Checks and review

| Rule | Enforcer |
|---|---|
| Run `scripts/check` after the last code edit, before the turn ends | Hook: `stop-check-ran.sh`, for this session's own edits. The commit gate catches the rest |
| An autopilot run goes on while a session is ready (ADR-0021) | Hook: `stop-check-ran.sh`, for the conversation that owns the run, at most three times in a row with `plan.md` unchanged |
| A session gets two attempts under autopilot | `autopilot.mjs attempt` refuses a third. Nothing makes Claude count one |
| Under autopilot, a session that needs the user is parked, and only four things stop the run (ADR-0021) | Nothing. `autopilot.md` lists both |
| A checkpoint is never pushed or merged | Permission, for the push and the merge. Nothing sees that a commit is a checkpoint |
| `scripts/check` passes before a commit | Hook: `pre-bash-git.sh` (the commit gate). The git pre-commit hook also runs `scripts/check --staged` |
| Both review skills run before a commit | Hook: `pre-bash-git.sh` (the commit gate), except on a docs-only branch or with a `Review-skipped:` trailer. Squashed autopilot checkpoints still need them |
| Never skip the git hook with `--no-verify` | Hook: `pre-bash-git.sh` |
| Stop and ask before merge, push, rebase, `reset --hard` and tag | Permission |
| Stop and ask before commit; approving an autopilot plan is the yes for its checkpoints | Nothing for the question itself. Hook: `pre-bash-git.sh` (the commit gate) refuses a commit before the check and the review; `git commit` is allowed without a prompt (ADR-0013) |
| The installer removes nothing from `.claude/settings.json` but the retired `git commit` `ask` rule | Check: `scripts/test-install.sh` |
| A hook, installer or status view change adds a case to `scripts/test-hooks.sh`, `scripts/test-install.sh` or `scripts/test-status.sh` | Nothing. `scripts/check` runs the tests but does not see a missing case |
| Ask before running the eval cases | Nothing. `scripts/check` notes which cases cover the change |

## Releases

| Rule | Enforcer |
|---|---|
| The version files agree, and the version has a `CHANGELOG.md` entry | Check (`version`) |
| A change under `plugin/` that reaches users bumps the version | Nothing. The check only sees that the files agree |
| Tag the merge commit `vX.Y.Z` | Nothing |

## Keeping the repository in step

| Rule | Enforcer |
|---|---|
| `main-branch` in `project.conf` matches the Main branch line | Check (`project conf`) |
| A project-owned template change, a section rename, a pointer to another skill's step: [changing-the-harness.md](../guides/changing-the-harness.md) | Check (`upgrades`, `sections`, `step refs`) |
| A harness-owned file keeps its header line, and a new one gets one | Check (`install`): the lines are frozen in `test-install.sh` |
| A branch that changes something a site page sums up updates that page | Nothing. `scripts/check` names the pages to read |
| The plugin and the marketplace pass `claude plugin validate --strict` | Check (`validate`) |
| A new or changed rule, or `steps.json` step, updates its row in this table | Nothing |

## Design and code

| Rule | Enforcer |
|---|---|
| The plugin stays generic: nothing specific to one stack or project | Review (the design read) |
| Skills read project facts only from named `CLAUDE.md` sections | Check (`sections`) for the names. Review for the rest |
| Hooks let the edit through (exit 0) when they cannot decide | Review, and the cases in `scripts/test-hooks.sh` |
| The local viewer only reads, listens only on 127.0.0.1, and is never started by a hook (ADR-0017) | Check (`status`) that neither view writes, that no other address of the machine answers, that a request needs the token and GET, and that the page has no `innerHTML`. Review (the design read) that no hook starts it |
| Only `bash`, `git` and Node 18+; no npm dependencies | Nothing. Check (`syntax`) only sees that files parse |
| Use `sed -i.bak`, not `sed -i` | Check (`portable sed`) |
| Look in Shared code before writing new code | Review (`/simplify` and the design read) |
| A change that crosses a Boundary or goes against an ADR stops and asks | Review (the design read), after the change is made |
| A change that would break a requirement stops and asks | Review (the design read), after the change is made. What checks each one is in [requirements.md](./requirements.md) |
| Only the user's yes adds, changes or drops a requirement | Nothing. `write-doc` and the session's report ask for it |

## Docs

| Rule | Enforcer |
|---|---|
| A change in behaviour updates the doc that owns it | Review. A docs-only branch gets no review, only the fit read (`simple-session`, "Review"): an instruction, with no hook or check |
| `README.md` owns the overview: what exists and how it fits, not how each part works | Nothing. The fit read and the review are the only reads of it |
| ADRs are never edited, only superseded or amended | Nothing |
| An ADR change that replaces a numbered decision, or would be its third amendment, is a new ADR that supersedes it | Nothing. `write-doc` and `docs/decisions/README.md` say so |
| The ADR index row's status matches the ADR's Status line, sits in the right table, and a Superseded ADR links its successor | Check (`adr index`) |
| Plain English and short sentences | Nothing |
