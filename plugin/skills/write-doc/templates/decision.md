# Decision record template

For an ADR or a DDR, `NNNN-<kebab-slug>.md` in the folder that `docs/decisions/README.md` names for its
kind: a choice that later work must follow. The sections are the same for both. Copy what is inside
the fence.

~~~markdown
---
kind: decision
date: YYYY-MM-DD
status: current
---

# <ADR or DDR>-NNNN: <Decision as a short statement>

<!-- Keep the lines that apply. Status is Proposed until the user has said yes to this record, then
Accepted; later it may be Superseded or Withdrawn. The
index row in docs/decisions/README.md shows the same word. The Status line may add "live in
<version> since YYYY-MM-DD" when that differs from the Date. "Amends" is for a new record
that corrects or adds a detail to an older one; a small change to this record goes in an amendment
section at the end instead; "Supersede or amend" in docs/decisions/README.md says when a
change needs a new record instead. Always name a record with its kind, e.g. DDR-0003. -->

- **Status:** Proposed
- **Date:** YYYY-MM-DD
- **Work record:** <link>
- **Supersedes:** <links to records, of either kind>
- **Amends:** <links to records, each with what it changes>
- **Builds on:** <links to records, each with what it relies on>

## Context

<!-- What forced a choice. The constraints, with numbers where you measured them. Say so if
the rationale is inferred from the code. Cite each requirement this serves by its ID, with
a few words on what it asks, e.g. "no double charge (R1)"; do not restate it. -->

## Decision

In the context of <use case or component>, facing <concern>, we decided for <option> (and
against <alternatives>) to achieve <quality>, accepting that <downside>.

<!-- Only the choice, and of one kind: a part that belongs to the other kind goes in a record of
its own, and the two link each other. What must stay true whatever you choose is a requirement, and goes in
docs/reference/requirements.md. When the decision holds several choices, number them here,
one paragraph each, starting with the choice in bold. -->

### Alternatives considered

<!-- One line each for the alternatives the sentence above names: why each was rejected. -->

- **<Option.>** <Why it was rejected.>

## Consequences

- **Positive:** <what becomes easier>
- **Negative / accepted trade-offs:** <what becomes harder>
- **Invariants this protects:** <the rules this choice needs the code to keep; cite a
  requirement by its ID, do not restate it>

## References

<!-- Files, records, issues. -->

<!-- Later changes. When a later record replaces this one, set `status: superseded` in the
front-matter and make the Status line "Superseded by [<kind>-NNNN](<path>)". When a
proposal is dropped, set `status: historical` and make the Status line "Withdrawn
(YYYY-MM-DD): <why>". Either way, move its index row out of "In force". When a detail
changes but the decision stands, add a section here, "## Amendment (YYYY-MM-DD) — <what
changed>", and add "amended YYYY-MM-DD" to the Status line. Never rewrite the sections
above. -->
~~~
