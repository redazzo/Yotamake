# Decisions

Questions for the user. Ask each at the start of the session that needs it, record the answer
here with the date, and do not ask again.

Under autopilot, a question with no answer is not asked; its answer is marked `assumed`
(see `multi-session`, "Autopilot").

## Settled before S0

The user asked for recommendations, then started the plan "on that basis" (2026-12-19).

| ID | Decision | Answer |
|---|---|---|
| P1 | Scope | A harness feature, not only this repository (user, 2026-12-19). |
| P2 | Who merges | The user, always (user, 2026-12-19). |
| P3 | Reviewer model and effort | `claude-fable-5-2` at `high`, as the default in the template's workflow (user's request, 2026-12-19). |
| P4 | On by default? | No: opt-in. Local merge stays the default (accepted 2026-12-19). |
| P5 | This repository | Stays on local merge until the loop has worked on a scratch repository (accepted 2026-12-19). |
| P6 | Two reviews | The in-session review and the pull request review both stay; measure cost before trimming (accepted 2026-12-19). |
| P7 | Loop limits | Review on open and on ready-for-review, not on push; skip drafts; at most one final review (accepted 2026-12-19). |
| P8 | Security | `pull_request` event, read-only contents, no fork pull requests, trigger comment only from owners, members and collaborators (accepted 2026-12-19). |
| P9 | Workflow file | Project-owned, with opt-out through the skip file (accepted 2026-12-19). |
| P10 | Auth | The workflow accepts an API key or an OAuth token; the project picks (accepted 2026-12-19). |
| P11 | ADR | Written before the code (accepted 2026-12-19). |
| P12 | Spec and plan | Approved (user, 2026-12-20). |
| P13 | Autopilot | On: the user approved S0 without turning it off (2026-12-20). It pauses at S3, which needs the user. |

## Open

| ID | Session | Question (with recommendation) | Answer |
|---|---|---|---|
| D1 | S3 | Where does the spike run? You would add the workflow and a secret by hand, and it costs money. Recommendation: a private scratch repository you create, so failed runs leave no noise here. | a new private scratch repository the user creates (user, 2026-12-20) |
| D2 | S2 | The comment that asks for the final review. `@claude review` also starts Claude Ship's Code Review where that is on. Recommendation: `/final-review`. | assumed (2026-12-20): `/final-review` as the trigger phrase |
| D3 | S2 | Do `--lite` installs get `review.yml`? Recommendation: yes, like `check.yml`; it does nothing without the secret. | assumed (2026-12-20): yes, `--lite` installs get `review.yml`, like `check.yml` |
| D4 | S4 | How does a project turn the loop on? Recommendation: a new line in CLAUDE.md, **Branching and releases**, `Pull request review:` with `none` (default) or `review workflow`. Not a third `Integration` value: an assigned branch uses the pull request path whatever `Integration` says. | assumed (2026-12-20): a line in CLAUDE.md, **Branching and releases**, `Pull request review:` with `none` (default) or `review workflow` |
| D5 | S4 | Which fix commits may carry `Review-skipped: pr-review`? Recommendation: every commit that answers a review finding. A fix that goes beyond its finding must be followed by the final review. | assumed (2026-12-20): every commit that answers a review finding carries `Review-skipped: pr-review`; a fix beyond its finding is followed by the final review |
| D6 | S2 | Should the workflow skip docs-only pull requests? Recommendation: no filter in the first version; a comment in the file shows where a project adds `paths-ignore`. | assumed (2026-12-20): no path filter in the first version; a comment in the file shows where to add `paths-ignore` |
| D7 | S6 | Switch this repository to pull requests once the loop works? Recommendation: not in this effort; a backlog entry with the trigger "the loop has run on three pull requests elsewhere". | assumed (2026-12-20): not in this effort; a backlog entry with the trigger "the loop has run on three pull requests elsewhere" |

## Settled during the run

| ID | Session | Question | Answer |
|---|---|---|---|
| D8 | S1 | The `pr-review` trailer is an exception to ADR-0010 item 5, which has three amendments already. How to record it? | Supersede ADR-0010 with a new ADR that restates the commit gate with the exception (user, 2026-12-20). |
| D9 | S3 | The session cannot create the scratch repository (403) or set a secret. Stop, or split S3 and go on? | Split: S3a (local checks) now, S3b (the live run) for the user before the merge; S4 writes fallbacks for open results. Taken by Claude under the user's "keep going until the morning" (2026-12-20); the user can undo it. |
