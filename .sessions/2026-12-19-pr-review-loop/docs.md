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
| S1 | Links to ADR-0010 as the current rule, outside `docs/`: `README.md:152`, `CLAUDE.md:154`, `:171`, and `plugin/hooks/` (`pre-bash-git.sh:9`, `:196` refusal message, `steps.mjs:2`, `:230`, `steps.json` `$comment`, `stop-check-ran.sh:4`, `post-edit-mark.sh:3`, `record-event.sh:2`, `lib.sh:52`) | each file named | done for `plugin/hooks/` (S4; also the two section comments in `scripts/test-hooks.sh`); done (S6) for `README.md:152` and `CLAUDE.md` Style and Shared code |
| S1 | `docs/reference/hooks.md`, commit gate: the trailer's uses list `trivial` and the release bump, not yet `pr-review` | `docs/reference/hooks.md` | done (S4) |
| S1 | CLAUDE.md's Style line gains a clause for a template workflow that runs a model in CI | `CLAUDE.md`, Architecture, Style | done (S6) |
| S2 | New project-owned template file `.github/workflows/review.yml`, copied like `check.yml` | `README.md` "Each repository" inventory; `plugin/reference/upgrades.md` (0.43.0 entry); `site/get-started.html` "What gets installed"; `CHANGELOG.md` Unreleased | done |
| S2 | The installer prints a next step naming the review secret and the Claude GitHub App | `plugin/install.sh` header comment; `README.md` Install section | done (install.sh); done (S6: README Install, "Pull request review (optional)") |
| S2 | `setup` reports the file, `doctor` names it on the CI line | `plugin/skills/setup/SKILL.md`, `plugin/skills/doctor/SKILL.md`; `site/skills.html` doctor card (checked: its summary still holds) | done |
| S2 | This repository opts out of `review.yml` (the GitHub App cannot push workflow files) | `.claude/yotamake/skip` | done |
| S2 | The workflow needs the Claude GitHub App installed, besides the secret (the action's documented form posts as `claude[bot]` through `id-token: write`) | ADR-0014 does not say so; `plugin/reference/pr-review.md` (S4) and `README.md` Install (S6) should | done (S4: `pr-review.md` sends the session to `review.yml`'s header, which names the App, keeping the plugin generic); done (S6: README Install names the secret and the App; `site/get-started.html` row too) |
| S2 | `review.yml` holds four unconfirmed points, each marked in the file: empty second auth input, `--effort` through `claude_args`, `/code-review` not used (the documented review prompt is), `author_association` of a session's comment | `review.yml` itself, after the spike | open (user, S3b) |
| S2 | Review fixes to `review.yml`: checks out the default branch, not the pull request; the gate allows one `/final-review` per pull request (allowed authors only) and an exact phrase match. Open: whether the Claude GitHub App token can be held to comment-only rights (ADR-0014 item 7) | `review.yml` itself (done); the App token question goes to the S3 spike | open (user, S3b) |
| S4 | New fact line `Pull request review:` (`none` or `review workflow`) in **Branching and releases** turns the loop on (D4) | `plugin/template/CLAUDE.md`; `plugin/reference/upgrades.md` (0.43.0 "Pull request review line"); eval fixture `CLAUDE.md`; this repository's `CLAUDE.md` (`none`); `README.md` Review; `plugin/skills/setup/SKILL.md`; `simple-session` section list; `site/get-started.html` | done |
| S4 | The author's side of the loop: say a review is coming, read it, answer every finding, `scripts/check`, commit with `Review-skipped: pr-review`, push on yes, reply on threads, ask to merge or for one final review, clean up after the merge, no-GitHub fallback | `plugin/reference/pr-review.md` (new); `README.md` plugin inventory and Review paragraph; `site/how-it-works.html` session flow | done |
| S4 | F23 fallback written: if the session's own `/final-review` starts no run, it asks the user to post it | `plugin/reference/pr-review.md`, "Merge, or one final review" | done; S3b confirms or changes it |
| S4 | `integrate.md`: the user merges (F2); with the loop on, go on to `pr-review.md` instead of finishing | `plugin/reference/integrate.md` | done |
| S4 | `simple-session`: fixes that answer a pull request review do not rerun the in-session review (F4); step 8 points on to `pr-review.md` | `plugin/skills/simple-session/SKILL.md` | done |
| S4 | A pull request finding not acted on also gets a reply on its thread (F5) | `plugin/reference/findings-not-acted-on.md` | done |
| S4 | The commit gate's refusal names the three trailer reasons, `pr-review` among them (A8); test case added | `plugin/hooks/pre-bash-git.sh` (message and header comment); `docs/reference/hooks.md`; `scripts/test-hooks.sh`; `site/how-it-works.html` hooks table (checked: its `Review-skipped: <reason>` summary still holds) | done |
| S4 | The rule "a fix that answers the pull request review carries `Review-skipped: pr-review`" needs its row | none: that doc pairs rules in this repository's CLAUDE.md, where the loop is off; the rule is owned by ADR-0015 item 7 and `pr-review.md` (row removed in S6's review) | none |
| S4 | `pr-review.md` cleanup asks before `git branch -d` (ADR-0014 item 5); spec A10 reads as if it deletes without asking. The ADR wins | `spec.md` A10 (working file) | none (S6: `pr-review.md` follows ADR-0014 item 5; the record says the ADR wins) |
| S4 | A6, A7, A9, A10 not yet walked on a live pull request (plan task 8) | `log.md` once walked | open (user, S3b) |
| S5 | Autopilot's end: the one question names the pull request path too; after the effort's pull request opens with the loop on, follow `pr-review.md` in the main conversation, and findings not acted on go straight to `docs/backlog.md`, since the folder is gone (F6) | `plugin/reference/autopilot.md` (intro, after "On yes"); `plugin/skills/multi-session/templates/report.md` (closing question) | done |
| S5 | Wording that names the end of a session: with the loop on, a session that opens a pull request ends after answering the review; its `log.md` entry names the fix commits (F7) | `plugin/skills/multi-session/SKILL.md` (setups, Autopilot, "Rules for every session"); `templates/plan.md` (session task 4) | done |
| S5 | A worktree session that opens a pull request answers its review from the worktree; `pr-review.md`'s switch to the main branch is replaced by a pull in the main worktree | `plugin/reference/parallel-sessions.md` | done |
| S5 | Summaries of autopilot's end still say "commit and merge" only | `README.md:294` (multi-session paragraph), `site/how-it-works.html:80`; `site/get-started.html:115` ("asks once before merging") and `site/skills.html` multi-session card checked: still hold | done (S6) |

| S6 | Close-out: the spec's two terms; the record; backlog entries for F18, F20, D7 and P6; CHANGELOG lines for S4 and S5 | `docs/reference/glossary.md`; `docs/records/2026/2026-12-19-pr-review-loop.md`; `docs/backlog.md`; `CHANGELOG.md` | done |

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
