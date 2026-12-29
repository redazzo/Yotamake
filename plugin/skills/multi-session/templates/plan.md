# Plan

<N> sessions after S0. Clear context between them (marked ✂). Each session is one branch
(or, on an assigned branch, one set of commits), sized by `simple-session`, "Check the size".
Order: <why this order>.

Status values: `todo`, `in progress`, `waiting for review: <link>` (an open pull request
with the review loop on), `parked: <reason>` (set aside until the user answers), `done`,
`skipped` (first change the sessions that needed it).

## Design

<!-- For an effort that changes code. Agreed with the user before S1. Delete for a review or
  docs-only effort. Read CLAUDE.md's Architecture section, any requirements, the accepted
  decision records and the design document, if there is one, first. -->

- **Style:** <the Architecture style the new parts follow, and how; or a change to it, with
  its ADR>
- **Modules touched:** <which modules change, and what each change is>
- **Reused:** <existing code to reuse or extend, and where it lives>
- **New:** <new interfaces, modules or shared code, and why nothing existing fits>
- **Two designs compared:** <for each major choice: both designs in a line
  each, the one chosen, and why the other lost; or "no major choice">
- **Boundaries and constraints at risk:** <Architecture boundaries, constraints, requirements or decision
  records this work comes near, and how it keeps them; or "none">

---

## S0 — Analysis and planning — `in progress`

## S1 — <title> (<finding IDs>, <criterion IDs if there is a spec>) — `todo`

Branch: `<type>/<slug>` <!-- or "the assigned branch" in a committed setup -->
Needs: none <!-- or the sessions this one depends on, each by name: "S1, S2", not "S1–S2" -->
Estimate: <N> files, about <M> changed lines

Ask <decision IDs> first.

1. Verify <finding> still holds (read <files>).
2. <task>
3. Update the docs that own what changed, and add this session's rows to `docs.md`.
4. `scripts/check` and the review, then propose commit, version bump (if the project uses
   one) and merge or pull request. With the review loop on, the session ends after the
   pull request's review is answered and it is merged, on the user's yes.
   <!-- At `Autonomy: pr`, write instead: "`scripts/check`, the review, commit, pull request." -->

User involvement: <approvals, manual tests; name what autopilot cannot decide alone>.

✂ **Clear context.**
