---
name: setup
description: Set up the current repository for the Yotamake harness, or refresh its harness files after a plugin update — installs CLAUDE.md sections, scripts/check, the pre-commit hook, the docs skeleton and settings, then helps fill in the project facts. Use when the user says "set up yotamake", "install the harness", or "update the harness files".
disable-model-invocation: true
---

# Set up the harness in this repository

The method comes from this plugin. Each repository keeps its own facts and gates. This skill
installs those per-repo files with the plugin's `install.sh`.

## 1. Install

Run the installer that sits two directories above this skill (the plugin root), against the
repository root:

```bash
bash "<this skill's directory>/../../install.sh" "$(git rev-parse --show-toplevel)"
```

If the repository already has its own version of a template file (most often a docs linter
or records-index script), list the harness path in `.claude/yotamake/skip`, one per line,
before running. The installer never writes a listed path, on this run or later ones. List
both docs scripts, even when it has only one: the harness's linter needs its own generator.
Then point `scripts/check` at the repository's own script.

The installer also keeps, and names, a file it finds at a harness path that the harness did
not write. Deal with each one it names:

- `.githooks/pre-commit`: ask the user whether to add a `scripts/check --staged` call to it.
- `scripts/docs/generate-records-index.mjs`: do as above, and delete the harness's linter if it
  was added. The project's own linter alone needs nothing.

For a small repository that does not want the docs system (decision records, work records, backlog), offer
lite mode: add `--lite` to the command. It leaves out `docs/` and `scripts/docs/`, and
records them in `.claude/yotamake/skip` so later runs leave them out too. Ask which the user
wants when the repository has no `docs/` folder yet and is small; otherwise install the full
set.

If the working tree has uncommitted changes, ask before running it. If the repository has
commits and is on its main branch, cut `chore/yotamake-harness` first: the plugin's hook
blocks edits on the main branch, so filling in the facts below would fail there.

Before running it on a repository already set up, note the version in
`.claude/yotamake/version` (or that the file is missing): the installer overwrites it, and
step 2 needs the old one.

Report what it printed: files copied, harness files refreshed, project files kept. Do not
re-run with `--force` unless the user asks: it overwrites every project file, `CLAUDE.md` too. To
swap one file for the harness's, delete it and re-run.

## 2. Fill in the facts

On a refresh of an existing install, read `<this skill's directory>/../../reference/upgrades.md`
first. Run the **Check** of each entry newer than the version `.claude/yotamake/version` held
before the installer ran (no file: before 0.11.0). Do the **Apply** of each one that fails,
oldest first, and list them in the report.

On a fresh install, offer to fill in the `FILL IN` placeholders. Work from the repository, not
from guesses:

- **`scripts/check`** — find the project's real type-check, lint and test commands (package
  scripts, a build file, a Makefile, CI config). Call them the way the
  repository does: through the build tool's wrapper script, or the package manager its lockfile
  names. Add each as a `run` line. Put a check that takes more than a few seconds (usually the
  test suite, and anything a slow-starting build tool runs) behind `full`, so the pre-commit hook
  skips it. Run `scripts/check --all` and show the result.
- **`CLAUDE.md`** — Project overview, Commands, Branching and releases. For its `Docs-only`
  line, look at the Markdown outside `docs/`: name docs folders (a `guides/`, say) in the
  line, and leave out of it root files that hold prompts or agent instructions (an
  `AGENTS.md`, say). Tell the user that Markdown holding prompts or skills counts as code. For
  its `Worktree setup` line, name the git-ignored files the checks need (`.env`, installed
  dependencies) and how a new worktree gets them, or "none". Its `Session size` line keeps the
  template's default unless the user names another limit for one session's diff. For the
  `Test-first` line in **Checks**, ask whether a change in behaviour should start with a
  failing test; `no` unless the user says yes. Fill in Migrations and Deploying only from
  what the repository shows, with the filename pattern its existing migrations follow and, when a
  tool makes the files, the command that creates one and leaves every database alone
  (`Create with`; delete that line when no tool does). If it shows nothing, ask
  whether to delete those sections.
- **`CLAUDE.md`, Autonomy** — ask which setting the user wants for the `Autonomy` line; `ask`
  unless they choose `pr`. Explain it like this: "With `ask`, Claude asks again before it commits,
  pushes or merges. With `pr`, your yes to a plan, or your request for a single-session change, also covers
  the commits, pushing that branch and opening its pull request; Claude still asks before it merges. A hook then asks
  about any other push, in place of the rule that asks about every one."
  - `pr` needs an `Integration` line that says to push and open a pull request. If the project
    merges locally, say so and keep `ask`, unless the user changes that line too.
  - After you change the setting in `CLAUDE.md` and `project.conf`, run the installer of step 1
    again: it adds or removes the `ask` rule for `git push`. Pass on what it says about that rule.
  - At `pr`, suggest a GitHub rule on the main branch that requires a pull request and blocks force
    pushes, because the hook stops mistakes, not bad faith. Do not check for one or set it up.
- **`CLAUDE.md`, Architecture** — read the layout, the imports between top-level folders and
  any existing design docs or decision records. Propose each line: **Style** (the style or styles the code
  follows and where, named from the "Signs in code" entries in
  `<this skill's directory>/../../reference/architecture-styles.md`), **Modules** (the main
  parts and what each owns), **Boundaries** (which parts never import which, as the code shows
  them today), **Shared code** (where the reused helpers live), **Patterns** (how the code
  already handles errors, config, logging and data access) and **Constraints** (limits the repository
  states, such as the runtime version in `package.json` `engines` or the build file, the CI
  matrix, or the licence). Use the style's entry in the catalogue to check the Boundaries and
  Patterns lines for rules the style implies that the code keeps but the lines leave out. Show the proposal
  and ask the user to confirm it: these lines become rules the sessions stop on, so a wrong
  boundary blocks real work. A boundary the code already breaks goes in the report, not in the
  line. For **Domain language**, follow "Where the glossary lives" in
  `<this skill's directory>/../../reference/domain-language.md`.

  **No code yet** (a new project): choose the design with the user. Ask what the project is
  for, unless they have said, then follow "Choosing a style" in the catalogue. Once the user
  picks, fill in Style, Modules (the parts planned so far), Boundaries and Patterns from that
  style's entry, using the paths the user plans, and any Constraints they state. Leave Shared
  code as a placeholder until there is code. When the catalogue says the choice gets an ADR
  and the install has a `docs/` folder, offer to write it with the `write-doc` skill.
- **`docs/reference/design.md`, the design document** — with a `docs/` folder, code to describe and
  no doc that gives the whole design yet, offer to draft one: "It says what the main parts are, what
  each hides and how they work together. It helps most when a change often touches several parts, and it
  is one more doc to keep true." On a yes, write it from the code with the `write-doc` skill, and ask
  the user to check it. On a no, leave it.
- **`scripts/check`, design gates** — if the repository already has a boundary or
  duplicate-code tool configured, add it as a `run` line. Otherwise leave the placeholders and
  mention them in the report, with the rules the style's "Gate" entry says a tool would
  check.
- **`.github/workflows/check.yml`** — the toolchain setup steps, or ask whether to delete it.
- **`.claude/yotamake/post-edit-checks.conf`** — one fast per-file linter line per language.
  Leave a language out when its only linter runs through a slow-starting build tool.
- **`.claude/yotamake/project.conf`** — the facts the hooks read, copied from what you wrote
  in `CLAUDE.md`: `main-branch` is the `Main branch` name, and the `docs` lines are the globs
  of the `Docs-only` line (one per line; a glob with no `/` matches only root files; a `!`
  line is an exception), `autonomy` is the value of the `Autonomy` line, and `pr-review-model` and `pr-review-effort` are the model and
  effort of the `Pull request review` line (`pr-review-model none` when it says `none`), and
  `pr-review-budget` its cap, if it names one. `evaluator-model`, `evaluator-effort` and
  `evaluator-budget` copy the `Evaluator` line the same way.
  Keep the review and evaluator lines `none` unless the user asks for these runs: each costs money.
  `CLAUDE.md` stays the source: when the two differ, change the conf.

Leave a placeholder in place, and list it in the report, wherever the repository does not
answer the question.

## 3. Report

List what was installed, what you filled in, and what is still `FILL IN`. Propose a commit
message, then ask before committing, at `Autonomy: pr` too: setup is not a session, so no earlier
approval covers it.
