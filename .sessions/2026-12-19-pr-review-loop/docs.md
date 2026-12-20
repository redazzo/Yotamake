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
