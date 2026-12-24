---
kind: record
date: 2026-12-24
status: historical
---

# Requirements apart from the ADRs

**Date:** 2026-12-24 · **Status:** done on `feat/requirements-doc`; released as 0.48.0 on merge ·
**Design:** [ADR-0019](../../decisions/0019-requirements-apart-from-decisions.md).

Lasting requirements had no home. A spec is deleted after the work, so they ended up as numbered
decisions in ADRs, and a reader could not tell what must stay true from what was chosen and may
be reopened. The user asked for a place of their own, tried here before it shipped to other
projects.

How it works now: [requirements.md](../../reference/requirements.md) for this repository's list,
and [`write-doc`](../../../plugin/skills/write-doc/SKILL.md), "Write it", for the method that
ships. This record holds what was built, in what order, and what was decided on the way.

## What was built

| Step | Branch | Commit | What |
|---|---|---|---|
| S1 | `docs/requirements-and-adrs` | `e591538`, merge `9338c1d` | `requirements.md`, ADR-0019 (Proposed), the glossary term, and the rule that code which breaks a requirement is wrong |
| S2 | the same | the same | 11 ADRs in force cite requirement IDs and no longer restate them |
| Trial | `feat/optional-final-review` | merge `fb2ffef` (0.47.0) | A real change written against the requirements: [ADR-0020](../../decisions/0020-optional-final-pr-review.md) makes the final pull request review the user's choice, and supersedes ADR-0014 |
| Acceptance | `docs/accept-adr-0019` | `8919282`, merge `865ed6f` | The user accepted ADR-0019 |
| S3 | `feat/requirements-doc` | this release | The method in `write-doc` (with a template for the doc), `spec`, `multi-session` and `simple-session`; the template's docs and `CLAUDE.md`; an `upgrades.md` entry |
| Close-out | the same | the same | This record, the backlog entries, a check of every criterion |

Tests: no new ones. A script checked that `requirements.md` and the ADRs name each other, and
another that no ADR item changed its number. A fresh agent given only the glossary entry sorted 12 of
12 statements as `requirements.md` does; its context also held `CLAUDE.md`, so the test was not
fully blind. Another compared the ADR edit with the new doc; it found one small
loss and one small change of meaning, both fixed. **No eval case was run,** so nothing has tested how Claude follows the new skill text.

## Decisions taken along the way

Those marked "assumed" took the recommended answer under autopilot.

- **Existing ADRs were edited once (user).** The rule that an ADR is never edited stands, and
  `docs/decisions/README.md` notes the exception. Superseded ADRs were left alone (assumed), and
  other projects are not offered the edit.
- **`CLAUDE.md` keeps Constraints and Boundaries (assumed).** The skills read them there.
- **The template ships no empty requirements doc (assumed).** A project's first requirement
  creates it.
- **A new requirement is written on the branch and quoted in the report (S3).** It stands only on
  the user's yes. Changing or dropping one asks before the edit.
- **R3 and R16 were added (user).** The first draft missed both: never guess a deploy or database
  command, and secrets stay out of Claude's context.
- **The wording of R1, R7, R8, R10 and R12 stays (user).** The review asked whether they still
  held a design choice.

## Changes from the plan

- S3 also corrected a rule in `CLAUDE.md`, here and in the template: Claude never uses
  `--no-verify`, even when asked. The hook already refused it.
- S3 changed 21 files, not the 14 estimated.
- The spec let a lite install list requirements in `CLAUDE.md` or `README.md`. The review cut it to
  `CLAUDE.md`: a README often has a "Requirements" heading that lists what to install.
  ADR-0019 is amended to allow that list (user).
- The review also made `improve-architecture` drop a candidate that would break a requirement.

## What is left

- The installer replaces a project's own files, which breaks R10 —
  [backlog entry](../../backlog.md#the-installer-replaces-a-projects-own-files)
- Two gaps in the pull request review script (R6, R7) —
  [backlog entry](../../backlog.md#two-gaps-in-the-pull-request-review-script)
- No eval case for a requirement conflict, or for a missing Migrations section (R3) —
  [backlog entry](../../backlog.md#untested-paths)
