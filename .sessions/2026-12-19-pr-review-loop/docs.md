# Docs ledger

Every change a durable doc must reflect, logged by the session that made it. Close-out
works through this file; nothing here may be left `open` when the folder is deleted.

Status values: `done` (the doc was changed in that session), `open` (still to do; say who
does it), `none` (checked; no doc needs it, and why).

## Changes

| Session | What changed | Doc that owns it | Status |
|---|---|---|---|
| S1 | The review loop decided: opt-in workflow, pinned model and effort, author answers, at most two reviews, user merges, `Review-skipped: pr-review`, security rules | `docs/decisions/0014-pr-review-loop.md` (new) and its row in `docs/decisions/README.md` | done |
| S1 | The commit gate restated with the `pr-review` exception to the review rule (D8); ADR-0010 superseded | `docs/decisions/0015-commit-gate-and-pr-review-fixes.md` (new), ADR-0010's Status line and front-matter, the index in `docs/decisions/README.md`, ADR-0014 item 6 and "Builds on" | done |
| S1 | Links to ADR-0010 as the current rule, in `docs/` | `docs/reference/hooks.md`, `docs/reference/rules-and-enforcers.md`, `docs/backlog.md` (now ADR-0015) | done |
| S1 | Links to ADR-0010 as the current rule, outside `docs/`: `README.md:152`, `CLAUDE.md:154`, `:171`, and `plugin/hooks/` (`pre-bash-git.sh:9`, `:196` refusal message, `steps.mjs:2`, `:230`, `steps.json` `$comment`, `stop-check-ran.sh:4`, `post-edit-mark.sh:3`, `record-event.sh:2`, `lib.sh:52`) | each file named | open (S6; the plugin ones may go with S4's `pre-bash-git.sh` change) |
| S1 | `docs/reference/hooks.md`, commit gate: the trailer's uses list `trivial` and the release bump, not yet `pr-review` | `docs/reference/hooks.md` | open (S4, with the refusal message) |
| S1 | CLAUDE.md's Style line gains a clause for a template workflow that runs a model in CI | `CLAUDE.md`, Architecture, Style | open (S6) |
| S2 | New project-owned template file `.github/workflows/review.yml`, copied like `check.yml` | `README.md` "Each repository" inventory; `plugin/reference/upgrades.md` (0.43.0 entry); `site/get-started.html` "What gets installed"; `CHANGELOG.md` Unreleased | done |
| S2 | The installer prints a next step naming the review secret and the Claude GitHub App | `plugin/install.sh` header comment; `README.md` Install section | done (install.sh); open (S6, README Install) |
| S2 | `setup` reports the file, `doctor` names it on the CI line | `plugin/skills/setup/SKILL.md`, `plugin/skills/doctor/SKILL.md`; `site/skills.html` doctor card (checked: its summary still holds) | done |
| S2 | This repository opts out of `review.yml` (the GitHub App cannot push workflow files) | `.claude/yotamake/skip` | done |
| S2 | The workflow needs the Claude GitHub App installed, besides the secret (the action's documented form posts as `claude[bot]` through `id-token: write`) | ADR-0014 does not say so; `plugin/reference/pr-review.md` (S4) and `README.md` Install (S6) should | open (S4, S6) |
| S2 | `review.yml` holds four unconfirmed points, each marked in the file: empty second auth input, `--effort` through `claude_args`, `/code-review` not used (the documented review prompt is), `author_association` of a session's comment | `review.yml` itself, after the spike | open (S3) |
| S2 | Review fixes to `review.yml`: checks out the default branch, not the pull request; the gate allows one `/final-review` per pull request (allowed authors only) and an exact phrase match. Open: whether the Claude GitHub App token can be held to comment-only rights (ADR-0014 item 7) | `review.yml` itself (done); the App token question goes to the S3 spike | open (S3) |

## Renames and removals

Old names that docs may still use. Close-out greps `docs/` and CLAUDE.md for each one.

| Session | Old name | New name, or "removed" |
|---|---|---|
| S1 | ADR-0010 (`docs/decisions/0010-commit-gate-by-step-table.md`) | superseded by ADR-0015 (`docs/decisions/0015-commit-gate-and-pr-review-fixes.md`) |

## For close-out

- **Record:** S0: planned an opt-in review loop for projects that integrate through pull
  requests, after the user asked for a pinned-model review on every new pull request.
- **Backlog:** an eval case for the loop, when the eval sandbox can reach GitHub (F20);
  switching this repository to pull requests (D7); the cost of two reviews per change (P6);
  a YAML lint for template workflows (F18).
- **ADR candidates:** the review loop itself (S1, ADR-0014).
