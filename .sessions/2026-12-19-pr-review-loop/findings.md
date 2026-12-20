# Findings

Source of truth for why each task exists. Verify a cited line before editing it; code moves.
From three read-only agents on 2026-12-19 (skills, hooks, installer and docs), spot-checked
where marked "checked".

## After a pull request is opened

**F1 — Nothing happens after the pull request is opened (high).**
`plugin/reference/integrate.md:38-53` is the only text for the pull request path. It pushes,
opens the pull request, and finishes with one line (checked). If one is already open it says
"stop there: the push updated it" (`:42`). `plugin/skills/simple-session/SKILL.md:245-253`
hands off to it and stops. There is no step to read a review, answer it, or ask for another.

**F2 — "Do not merge the pull request yourself; that is the reviewer's or the user's call"
(medium).** `integrate.md:49`. With a workflow as the reviewer, only the user merges.

**F3 — No clean-up after a pull request merges (high).** `integrate.md:35-36` says "Do not
push or delete the branch unless the user asks", for local merges only.
`plugin/reference/parallel-sessions.md:47-48` removes the worktree and deletes the branch
only if asked. Nothing covers switching back to the main branch and pulling after a pull
request merges, or a remote branch.

**F4 — The in-session review "runs once" (medium).**
`simple-session/SKILL.md:183-185`: fixing its findings does not start another review, but
more changes after the report get "the full review once more". Fix commits that answer a
pull request review need a stated rule.

**F5 — Findings not acted on assume the answer goes in the report (medium).**
`simple-session/SKILL.md:39-46` and `plugin/reference/findings-not-acted-on.md:1-13`: drop a
wrong finding with a one-line reason, or write a backlog entry. A pull request finding also
needs a reply on its thread. A backlog write is a new edit, so `scripts/check` runs again.

**F6 — Autopilot ends on the merge-or-pull-request question (high).**
`plugin/reference/autopilot.md:101-114` (checked): on yes it deletes the folder, commits,
bumps and integrates, then stops. `multi-session/templates/report.md:66` ends the same way.
The folder is gone by then, so pull request findings cannot go in the ledger.

**F7 — Other wording that names the end of a session (low).**
`multi-session/SKILL.md:28-29` and `:185`, `autopilot.md:5-10`,
`multi-session/templates/plan.md:36-37`.

## The commit gate

**F8 — Every commit after the first needs the review again, or a trailer (high).** A commit
resets the review window (`plugin/hooks/steps.mjs:259-265`; test "a commit resets the
window", `scripts/test-hooks.sh:282-283`, and section A4, `:378-384`). So each fix commit
needs `/simplify` and `/code-review`, or a `Review-skipped:` line.

**F9 — The trailer accepts any reason (medium).** `steps.mjs:272` tests
`/^Review-skipped:[ \t]*\S/m`. No gate code changes for a new value. The values in use are
named only in prose: `trivial` (`simple-session/SKILL.md:242`), `release bump`
(`integrate.md:22-23`), the refusal message (`plugin/hooks/pre-bash-git.sh:201`) and
ADR-0010 item 7 (`docs/decisions/0010-commit-gate-by-step-table.md:101-104`).

**F10 — Push still asks; `gh` has no rules (medium).** The template's
`.claude/settings.json:29-46` puts `git push` under `ask` (ADR-0013, `:58-61`), so each push
of fix commits prompts. `git branch -d` runs without a prompt (`Bash(git branch:*)` is
allowed; only `-D`, `--delete` and the forced forms ask). `gh` commands have no rule and
fall to Claude Code's default prompt. ADR-0013 item 5 (`:78-79`) says not to work around
the `ask` rules with other commands.

**F11 — A pull request event counts as a user prompt (low).** Only `<task-notification>` and
`<agent-message ` are machine prompts (`steps.mjs:33`, checked). A review delivered into
the session starts a new review window. Harmless with the trailer.

## The installer and the template

**F12 — `check.yml` is the model for a second workflow (high).** It is project-owned: not in
`managed` (`plugin/install.sh:53-54`), copied only when missing (`:105-110`), skipped when
listed in `.claude/yotamake/skip` (`:69`, `:98-100`), and named in one next-step message
(`:250-251`). The copy loop takes any file under `template/`. `--lite` skips only `docs/*`
and `scripts/docs/*` (`:78`).

**F13 — A refresh copies a new project-owned file to existing installs (high).** It needs an
entry in `plugin/reference/upgrades.md` (format `:12-18`; the 0.17.0 entry, `:186-197`, is
the model). `scripts/consistency.mjs:451-462` fails the `upgrades` check without one.

**F14 — This repository's own refresh would try to write the workflow (high).**
`.claude/yotamake/skip` lists `.github/workflows/check.yml` because the GitHub App cannot
push under `.github/workflows/` (checked). `review.yml` must be added to it in the same
session, or `./plugin/install.sh .` writes a file a cloud session cannot push.

**F15 — The README inventory fails `docs` until the new file is listed (high).**
`README.md:173` globs `plugin/template/.github/workflows/*` (checked); the block lists
`check.yml` at `:178`.

**F16 — No installer test covers `check.yml` (medium).** `scripts/test-install.sh` has none.
A case is a function registered with `step "<name>" fn` (`:15-24`, `:228-251`);
`project_conf_seeded_and_kept` (`:166-176`) is the shape for "copied once, kept on refresh".

**F17 — `Integration` has two values and no hook reads it (high).**
`plugin/template/CLAUDE.md:76` (checked). It is not in `project.conf`. Turning the loop on
needs a fact the skills can read. A new fact line needs an upgrades entry, the eval fixture
(`plugin/evals/_fixture/files/CLAUDE.md:38`) and `README.md`
(`docs/guides/changing-the-harness.md:22-39`).

**F18 — `scripts/check` does not lint workflow YAML (low).** `syntax` covers `*.sh` and
`*.mjs` only (`scripts/check:75-78`). A broken `review.yml` shows up only on GitHub.

## Docs, site and evals

**F19 — Places that sum up what gets installed and the session flow (medium).**
`README.md` Install (`:14-75`), "Each repository" (`:171-192`), Review (`:270-278`);
`site/get-started.html:74-89`; `site/how-it-works.html:61-72`, `:117-121`;
`plugin/skills/doctor/SKILL.md:72-76`, `:109`; `plugin/skills/setup/SKILL.md:92`;
`docs/reference/rules-and-enforcers.md:57`, `:69`, `:76-79`. The Owns table
(`docs/README.md:49-54`) has no row for integration or CI.

**F20 — The pull request path has no eval case (low).** `docs/backlog.md:296`. The eval
sandbox denies `git` (`docs/backlog.md:41`) and has no GitHub, so the loop cannot get one
now.

## Not confirmed by the docs — the spike settles these

**F21 — `--effort high` through `claude_args` (probable, not shown).** The action's docs say
`claude_args` takes any CLI argument and `--effort` is a CLI flag, but no example shows both.

**F22 — `/code-review high --comment` in the action (not confirmed).** The docs show the
plugin form `/code-review:code-review --comment`, with no effort level.

**F23 — Who may trigger the final review (not confirmed).** The workflow would accept the
trigger comment only from owners, members and collaborators. I do not know what
`author_association` a comment posted by a cloud session's GitHub App identity gets, or
whether it would pass.

**F24 — Cost and time of one review (unknown).** The docs say Fable may need usage credits.
