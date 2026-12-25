---
name: doctor
description: Check that the Yotamake harness is set up and working in the current repository — the pre-commit hook, the harness version and pending upgrades, FILL IN placeholders left in CLAUDE.md, whether scripts/check runs any project checks, whether CI runs it, whether .claude/yotamake/project.conf agrees with CLAUDE.md, and whether the push rule and the push guard fit the Autonomy setting — and print one screen of results with a fix for each problem. Read-only. Use when the user runs /yotamake:doctor or asks whether the harness is set up right.
disable-model-invocation: true
---

# Doctor

Check the harness in this repository and report on one screen. This skill only reads: it
edits no file, changes no git config and installs nothing. Each problem it finds comes with
the fix, and the user decides whether to run it.

Run every check from the repository root (`git rev-parse --show-toplevel`). Gather what the
checks need in as few commands as you can: one Bash call can read the version files,
`.claude/yotamake/project.conf` and `.claude/settings.json`,
`git config --get core.hooksPath`, and grep `CLAUDE.md`, `scripts/check` and the CI files.
If the directory is not a git repository, say so and stop. If it has no `scripts/check` and
no `.claude/yotamake/`, the harness is not installed: say so, suggest `/yotamake:setup`, and
stop.

Each check gets one of three results:

- **ok** — nothing to do.
- **warn** — works, but something is missing or left half done.
- **fail** — a part of the harness is not working.

## The checks

1. **Pre-commit hook.** If `.githooks/pre-commit` is listed in `.claude/yotamake/skip`: ok,
   opted out on purpose. Otherwise read
   `<this skill's directory>/../../template/.claude/yotamake/set-hooks-path.sh` and sort the
   repository the way it does. Do not run it: without `--install` it sets `core.hooksPath`.
   - `core.hooksPath` is `.githooks`, and `.githooks/pre-commit` exists and is executable:
     ok, unless it is the project's own and never calls `scripts/check`. Then warn. Fix: add
     `scripts/check --staged` to it.
   - Another hook tool or folder is in use (pre-commit, lefthook, a hook in `.git/hooks`, or
     another `core.hooksPath`): ok if its config or hook calls `scripts/check`, or a
     `.githooks/pre-commit` that does. Otherwise warn. Fix: the snippet the script prints for
     that case with `--install`.
   - Neither: fail. Commits skip `scripts/check --staged`. Fix:
     `git config core.hooksPath .githooks`.

2. **Harness version.** Run the plugin's own version hook, which prints nothing when the
   repository is up to date:
   `CLAUDE_PROJECT_DIR="$PWD" bash "<this skill's directory>/../../hooks/session-upgrades.sh"`.
   - Silent: ok, unless `.claude/yotamake/version` is newer than the plugin's version (in
     `<this skill's directory>/../../.claude-plugin/plugin.json`). Then warn. Run
     `claude plugin list --json` and look at the `yotamake@yotamake` entries at user scope or
     with this repository as `projectPath`. Fix:
     `claude plugin update yotamake@yotamake --scope <its scope>` for each one older than the
     repository's version, if any, then `/reload-plugins`. Always give `--scope`: without it
     the update may miss the copy this session loaded.
   - It prints a line: read `<this skill's directory>/../../reference/upgrades.md` and run
     the **Check** of each entry newer than the repository's version, as
     `simple-session`, "Harness upgrades" does, all in one Bash call where you can. Warn if
     none fails, fail if any does, and list each failing entry by its heading. Fix:
     `/yotamake:setup`.

3. **CLAUDE.md placeholders.** List each section (the `##` heading above it) of `CLAUDE.md`
   that still holds `FILL IN`, on one line. None: ok. Some in a section `simple-session`
   names at its top as one it reads: fail, because the sessions read those as rules. Others:
   warn. A placeholder that says "or delete" can be met by deleting its section. Fix:
   `/yotamake:setup` fills them in from the repository. No `CLAUDE.md`: fail.

4. **Project checks.** Count the `run` lines in `scripts/check` that are not commented out,
   leaving out the docs linter between the `yotamake:docs` markers.
   - At least one: ok. Name them in one line. If the Architecture section lists Boundaries
     and no `run` line checks them (a boundary or duplicate-code tool), say so on that line.
   - None: fail. The gate runs only the docs linter, or nothing, so it passes whatever the
     code does. Fix: `/yotamake:setup` finds the project's type-check, lint and test
     commands.
   - `scripts/check` is missing or not executable: fail.

   Do not run `scripts/check` here: a full run can be slow, and this skill only reads. Say
   that `scripts/check --all` shows whether the checks pass.

5. **CI.** Find the CI files that run `scripts/check` with one search:
   `grep -rl scripts/check .github/workflows .gitlab-ci.yml .circleci azure-pipelines.yml bitbucket-pipelines.yml Jenkinsfile 2>/dev/null`.
   - Found, without a `FILL IN` line: ok. Name the file.
   - Found but still holding a `FILL IN` line (the template's toolchain step), or CI exists
     but none runs `scripts/check`: warn, and say which.
   - No CI: warn. Fix: the template's `.github/workflows/check.yml`, filled in by
     `/yotamake:setup`.

6. **Project facts.** Compare every key in `.claude/yotamake/project.conf` (one `key value` per
   line, `#` starts a comment) with its line in `CLAUDE.md`, **Branching and releases**, which is
   the source. Skip HTML comments there. "First value" is the first text in backticks after the
   label; what follows it may be an example.

   | Key | Its `CLAUDE.md` line | Missing means | Differs |
   |---|---|---|---|
   | `main-branch` | `Main branch`: the first value | see below | fail |
   | `docs`, one per glob | `Docs-only`: names each folder or file in backticks; `*.md` goes with the word "Markdown" | `docs/*`, `*.md`, `!CLAUDE.md` | fail |
   | `autonomy` | `Autonomy`: the first value, `ask` or `pr` | `ask` | fail |
   | `pr-review-model`, `pr-review-effort` | `Pull request review`: the first value, `none` or `<model>, <effort>` | `none` | warn |
   | `pr-review-budget` | the same line: "at most `$N` a run", without the `$` in the conf | 15 | warn |
   | `evaluator-model`, `evaluator-effort` | `Evaluator`: as for the review | `none` | warn |
   | `evaluator-budget` | the same line, as for the review | 5 | warn |

   - All agree: ok. A missing key agrees with a line that is missing or states the default. Show
     the main branch, the globs and `autonomy` on the line.
   - The file or its `main-branch` is missing: warn. The hooks fall back to the `CLAUDE.md` line.
     Fix: copy `<this skill's directory>/../../template/.claude/yotamake/project.conf` if the file
     is missing, and set its lines from `CLAUDE.md`. Still compare the other keys.
   - A key differs: the result in the table. The hooks and scripts act on the conf, so they guard
     the wrong branch, count docs as code, ask about the wrong pushes, or run with another model
     or cap. Fix: change the conf to match `CLAUDE.md`; for `autonomy`, then run the installer
     again (`/yotamake:setup`).
   - An `Autonomy` value other than `ask` or `pr`: fail. It works as `ask`.
   - A key that is not in the table: warn. Nothing reads it, so it may be a typing mistake.

7. **Autonomy.** Take `autonomy` from `project.conf`, as the hook and the installer do: anything
   but `pr` is `ask`. The push rule is `Bash(git push:*)` in `.claude/settings.json`. The fix is to
   run the installer again (`/yotamake:setup`) unless a line names another: it adds or removes the
   rule to fit, restores a missing hook, and says why when it keeps the rule at `pr`.

   At `ask`: ok if the push rule is under `ask` or `deny`. Otherwise warn: the rule does not fit
   the setting, and only the push guard, if its hook is there, asks before a push.

   At `pr`: ok if none of these holds. Otherwise the worst of them:
   - **The work does not end in a pull request:** the `Integration` line does not say to open one.
     Warn: except on a branch the environment assigns, the setting does nothing but make every
     push ask. Fix: change `Integration`, or set `Autonomy` back to `ask`.
   - **The push rule is still under `ask`, or is under `deny`:** warn. Every push prompts, or is
     refused. The installer leaves a `deny` rule alone: the user removes it.
   - **The guard is not in place:** the `PreToolUse` hook that runs
     `.claude/yotamake/push-guard.sh` is missing from `.claude/settings.json`, or its command is
     not the one in `<this skill's directory>/../../template/.claude/settings.json`. Fail if the
     push rule is gone: nothing is then sure to ask before a push of the main branch. Otherwise warn. If
     only the script is missing, or is not the harness's own: warn.
   - **`disableAllHooks` is `true`** in `.claude/settings.json`, `.claude/settings.local.json` or
     the user's `~/.claude/settings.json` (read only that key there). It turns the guard off. Fail
     if the push rule is gone, otherwise warn. Fix: remove the setting, or set `Autonomy` back to
     `ask` and run the installer again.

   At `pr`, whatever the result, add one line under the fixes: the guard stops mistakes, not bad
   faith, so suggest a GitHub rule on the main branch that requires a pull request and blocks force
   pushes. Say that this check does not look for one.

## Report

One screen, in this shape:

```
Yotamake doctor — <repo name>, harness <repo version>, plugin <plugin version>

ok    pre-commit hook   core.hooksPath is .githooks
fail  version           0.16.0 < 0.19.0; pending: 0.17.0 SessionStart hook tells Claude where it is
warn  CLAUDE.md         FILL IN left in: Deploying, Conventions
ok    project checks    lint, type-check, tests
warn  CI                none found
ok    project facts     main-branch main; docs docs/*, *.md, !CLAUDE.md; autonomy ask
ok    autonomy          ask; the push rule is there

Fixes
- version: /yotamake:setup
- CLAUDE.md: /yotamake:setup, or delete the sections you do not need
- CI: copy the template's .github/workflows/check.yml (/yotamake:setup fills it in)
```

List fixes only for the checks that did not pass, fails first. When every check passes, say
so in one line after the table. Then offer to apply the fixes. Change nothing until the user
says yes. A fix that edits files runs as a session (`simple-session`), like any other change.
