# Spec — Sign-in rework

Agreed 2026-01-01. What must be true when this work is done.

## Scope

- **Not a criterion** — a bold word in a list.

## Acceptance criteria

Tasks, tests and the report cite the IDs, such as A1.

- **A1** — When a user signs in, they stay
  signed in for 30 days. _Check:_ `test-sign-in`.
  <!-- If the check reads a value: _Now:_ <the value before the change>. -->
- **A2** — When a refresh fails, the user is logged out.
  _Check:_ one manual step. _Now:_ an error page.
