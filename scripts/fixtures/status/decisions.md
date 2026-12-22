# Decisions

## Settled before S0

| ID | Decision | Answer |
|---|---|---|
| P1 | Scope | A harness feature, not only this repository (user, 2026-12-19). |
| P12 | Spec and plan | Approved (user, 2026-12-20). |

## Open

| ID | Session | Question (with recommendation) | Answer |
|---|---|---|---|
| D1 | S3 | Where does the spike run? You would add the workflow and a secret by hand, and it costs money. Recommendation: a private scratch repository you create, so failed runs leave no noise here. | a new private scratch repository the user creates (user, 2026-12-20) |
| D2 | S2 | The comment that asks for the final review. `@claude review` also starts Claude Ship's Code Review where that is on. Recommendation: `/final-review`. | assumed (2026-12-20): `/final-review` as the trigger phrase |

## Settled during the run

| ID | Session | Question | Answer |
|---|---|---|---|
| D8 | S1 | The `pr-review` trailer is an exception to ADR-0010 item 5, which has three amendments already. How to record it? | Supersede ADR-0010 with a new ADR that restates the commit gate with the exception (user, 2026-12-20). |
