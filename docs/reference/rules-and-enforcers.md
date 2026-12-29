---
kind: reference
status: current
updated: 2026-12-29
owns: [rule-enforcers]
---

# Rules and what enforces them

Each rule in this repository's [CLAUDE.md](../../CLAUDE.md) and what enforces it. A rule
held only by text depends on Claude remembering it, and that is where repeated mistakes come
from.

The enforcers, strongest first:

- **Hook:** a plugin hook in `plugin/hooks/` blocks the action as it happens. How each one
  works, and what gets past them (edits made from the shell), is in
  [hooks.md](./hooks.md). One hook is the project's, not the plugin's, and asks instead of
  blocking: the push guard, `.claude/yotamake/push-guard.sh`.
- **Permission:** the `ask` list in `.claude/settings.json`, so a person approves the command.
- **Check:** `scripts/check` fails. The name in brackets is the check's name in its output,
  or the rule name `scripts/consistency.mjs` prints.
- **GitHub:** a rule in the repository's settings refuses it on the server, whoever pushes.
- **Review:** a reviewer reads the diff (`simple-session`, "Review"). A judgment, not a
  guarantee.
- **Nothing:** only the text.

`scripts/check` also enforces rules that `CLAUDE.md` does not state. Their list is in the
header comments of `scripts/consistency.mjs` and `scripts/docs/lint-docs.mjs`, not here.

## How to use this table

- **A new or changed rule**, or a step in `plugin/hooks/steps.json` (ADR-0019), updates its
  row in the same branch, naming its enforcer or "Nothing".
- **A mistake corrected twice:** find its row. If it says "Nothing" or "Review", add an
  enforcer higher up the list: a hook, then a check, then a clearer line of text. Then change
  the row.

## Sessions and branches

| Rule | Enforcer |
|---|---|
| Every change to code, tests or docs runs as a session, except a small one without the harness (DDR-0005) | Nothing, and nothing checks that such a change is small. `session-context.sh` restates it at session start. The rows below cover its checks and review |
| No edits while the main branch is checked out | Hook: `pre-edit-main-branch.sh`, except for a small change without the harness, until the user's next prompt |
| No commits on the main branch | Hook: `pre-bash-git.sh`, except for a small change without the harness |
| `main` changes only by a pull request, and is never force-pushed | GitHub: the "Protect main" ruleset of this repository, with no exceptions and no approvals needed. At `Autonomy: pr`, Hook: `push-guard.sh` asks first |
| Leave the files in `.claude/yotamake/protected-paths.conf` alone | Hook: `pre-edit-protect.sh` |
| Branch names use one of the prefixes | Nothing |
| A change fits in one session (about 400 lines or 15 files) | Nothing. `simple-session`, "Check the size", is a judgment. Under local autopilot, `autopilot.md` sets when size splits a session |
| Commits follow Conventional Commits | Nothing |

## Checks and review

| Rule | Enforcer |
|---|---|
| Run `scripts/check` after the last code edit, before the turn ends | Hook: `stop-check-ran.sh`, for this session's own edits. The commit gate catches the rest |
| An autopilot run goes on while a session is ready (ADR-0020) | Hook: `stop-check-ran.sh`, for the conversation that owns the run, at most three times in a row with `plan.md` unchanged |
| A session gets two attempts under autopilot | `autopilot.mjs attempt` refuses a third. Nothing makes Claude count one |
| Under autopilot, a session that needs the user is parked, and only four things stop the run (DDR-0008) | Nothing. `autopilot.md` lists both |
| The evaluator, when it is on, runs before the review; work it has not passed is not pushed without the user's yes (DDR-0011) | `evaluate.sh` refuses a fourth round for a spec on one branch. Nothing for the rest: `evaluate.md` and `autonomy-pr.md` say it |
| At `Autonomy: pr`, one repeat of a failed pull request review, and the final review skipped only by the criteria | `pr-review.sh` refuses a second first or final review, and a fourth start for one pull request without `--again`. Nothing for the rest: that `--again` follows the user's yes, or how the final review is decided |
| A checkpoint is never pushed or merged | Permission, for the push and the merge; it does not see that a commit is a checkpoint. At `Autonomy: pr`, Hook: `push-guard.sh` asks about a push that would send one |
| `scripts/check` passes before a commit | Hook: `pre-bash-git.sh` (the commit gate). The git pre-commit hook also runs `scripts/check --staged` |
| Both review skills run before a commit | Hook: `pre-bash-git.sh` (the commit gate), except on a docs-only branch or with a `Review-skipped:` trailer. Squashed autopilot checkpoints still need them |
| Never skip the git hook with `--no-verify` | Hook: `pre-bash-git.sh` |
| Stop and ask before merge, push, rebase, `reset --hard` and tag | Permission. At `Autonomy: pr`, for a push, Hook: `push-guard.sh` asks about any but a plain one of an approved branch, and about `gh pr merge` (ADR-0021). At `ask`, only the skill asks before `gh pr merge` |
| At `Autonomy: pr`, an approval is recorded only after the user's yes | Nothing. `push-guard.sh approve` refuses only the main branch, a branch that does not exist, and a project at `ask` |
| Stop and ask before commit; approving an autopilot plan is the yes for its checkpoints, and at `Autonomy: pr` one approval is the yes for the work's commits | Nothing for the question itself. Hook: `pre-bash-git.sh` (the commit gate) refuses a commit before the check and the review; `git commit` is allowed without a prompt (ADR-0021) |
| The installer removes nothing from `.claude/settings.json` but the retired `git commit` `ask` rule and, at `Autonomy: pr` with the push guard in place, the `git push` one | Check (`install`) |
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
| Every key in `project.conf` matches its `CLAUDE.md` line | Check (`project conf`), here and in the template; its cases are in `scripts/test-consistency.sh`. In other projects, `/yotamake:doctor` when someone runs it |
| A project-owned template change, a section rename, a pointer to another skill's step: [changing-the-harness.md](../guides/changing-the-harness.md) | Check (`upgrades`, `sections`, `step refs`) |
| A harness-owned file keeps its header line, and a new one gets one | Check (`install`): the lines are frozen in `test-install.sh` |
| No new file goes under `plugin/template/docs/`, since a refresh would copy it into older projects | Check (`install`): the list of files is frozen in `test-install.sh` |
| A branch that changes something a site page sums up updates that page | Nothing. `scripts/check` names the pages to read |
| The plugin and the marketplace pass `claude plugin validate --strict` | Check (`validate`) |
| A new or changed rule, or `steps.json` step, updates its row in this table | Nothing |

## Design and code

| Rule | Enforcer |
|---|---|
| The plugin stays generic: nothing specific to one stack or project, but for toki, an optional tool | Review (the design read) |
| Skills read project facts only from named `CLAUDE.md` sections | Check (`sections`) for the names. Review for the rest |
| Hooks let the edit through (exit 0) when they cannot decide; the push guard asks | Review, and the cases in `scripts/test-hooks.sh` |
| The local viewer only reads, listens only on 127.0.0.1, and is never started by a hook (ADR-0015) | Check (`status`) that neither view writes, that no other address of the machine answers, that a request needs the token and GET, and that the page has no `innerHTML`, inline style or handler, or outside address. Review (the design read) that no hook starts it |
| Only `bash`, `git` and Node 18+; no npm dependencies. The paid review scripts and toki are extras nothing requires | Nothing. Check (`syntax`) only sees that files parse |
| Every paid run a harness script starts has a spend cap, and one that hits it fails (ADR-0022) | Check (`install`), for `pr-review.sh` and `evaluate.sh`. Review that a new script starts its runs through `model-run.sh` |
| The evaluator changes nothing in the user's tree, branch, stash or gate log, and only a complete verdict counts (ADR-0022) | Check (`install`), with a stand-in for `claude`. Nothing stops a real run from changing files outside its clone but its instructions and auto mode |
| Use `sed -i.bak`, not `sed -i` | Check (`portable sed`) |
| Look in Shared code before writing new code | Review (`/simplify` and the design read) |
| A change that crosses a Boundary or goes against an accepted decision stops and asks | Review (the design read), after the change is made |
| A major choice, one that would earn a decision record, compares two really different designs, and why one lost is written down | Nothing. `module-design.md` says how; the plan, the record or the session's report shows it |
| A change that would break a requirement stops and asks | Review (the design read), after the change is made. What checks each one is in [requirements.md](./requirements.md) |
| Only the user's yes adds, changes or drops a requirement | Nothing. `write-doc` and the session's report ask for it |

## Docs

| Rule | Enforcer |
|---|---|
| A change in behaviour updates the doc that owns it | Review. A docs-only branch gets no review, only the fit read (`simple-session`, "Review"): an instruction, with no hook or check |
| `README.md` owns the overview: what exists, not how each part works. `design.md` owns how the parts work together | Nothing. The design read reports a statement in `design.md` that a change makes wrong; else the fit read and the review are the only reads of them |
| Decision records are never edited, only superseded or amended | Nothing |
| The user says yes before an ADR is written; a DDR may be Proposed on the branch, and the report asks | Nothing |
| Knowledge held in two places is changed on both sides ([changing-the-harness.md](../guides/changing-the-harness.md#knowledge-held-in-two-places)) | Tests for some pairs, by the table in [design.md](./design.md#knowledge-held-in-two-places-on-purpose); nothing for the rest |
| A decision record is an ADR or a DDR, by the test in `docs/decisions/README.md` | Nothing for the choice. Check (`decision index`) that its folder, number, heading and index row agree, and (`decision citations`) that a cited record exists and a link goes to the record it names; the cases are in `scripts/test-consistency.sh` |
| A change to a decision record that replaces a numbered decision, or would be its third amendment, is a new record that supersedes it | Nothing. `write-doc` and `docs/decisions/README.md` say so |
| A decision's index row has the status of its Status line and sits in the right table, and a Superseded one links its successor | Check (`decision index`) |
| Plain English and short sentences | Nothing |
