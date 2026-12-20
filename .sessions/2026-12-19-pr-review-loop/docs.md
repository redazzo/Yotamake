# Docs ledger

Every change a durable doc must reflect, logged by the session that made it. Close-out
works through this file; nothing here may be left `open` when the folder is deleted.

Status values: `done` (the doc was changed in that session), `open` (still to do; say who
does it), `none` (checked; no doc needs it, and why).

## Changes

| Session | What changed | Doc that owns it | Status |
|---|---|---|---|

## Renames and removals

Old names that docs may still use. Close-out greps `docs/` and CLAUDE.md for each one.

| Session | Old name | New name, or "removed" |
|---|---|---|

## For close-out

- **Record:** S0: planned an opt-in review loop for projects that integrate through pull
  requests, after the user asked for a pinned-model review on every new pull request.
- **Backlog:** an eval case for the loop, when the eval sandbox can reach GitHub (F20);
  switching this repository to pull requests (D7); the cost of two reviews per change (P6);
  a YAML lint for template workflows (F18).
- **ADR candidates:** the review loop itself (S1, ADR-0014).
