# Requirements doc template

For `docs/reference/requirements.md`: what must stay true, however the project is built. The
first requirement creates it, and there is one per project. Copy what is inside the fence.

~~~markdown
---
kind: reference
status: current
updated: YYYY-MM-DD
owns: [requirements]
---

# Requirements

What must stay true of <the project>, however it is built. The test for one: would we still
want this if we threw the design away? If not, it is a choice, and goes in a
[decision record](../decisions/README.md) or in the doc that owns the subject.

Platform limits and the design's boundaries are in [CLAUDE.md](../../CLAUDE.md), Architecture
(**Constraints** and **Boundaries**). This doc does not repeat them.

## How to use this list

- **Code that breaks a requirement is a bug.** A change or a decision that would break one stops,
  and the user decides.
- **Only the user's yes** adds, changes or drops a requirement. The text is corrected in
  place, and Git keeps the history.
- **IDs are permanent.** A dropped requirement's number is not used again.
- **Hard cases.** A requirement may name a part of the system, but not how the promise is
  kept. If another limit or way of working would do, it is a choice, even when the user
  strongly prefers it. Split a statement that mixes both.
- **Served by** names the decision records that chose how to meet it, or "None".
- **Checked by** names the test or check that would fail if it broke. "Nothing" means only
  the text holds it.
- **Open** names what that check does not cover, and any place where the system is known to
  break the requirement today.

## The list

<!-- One row each. One statement, with no mechanism in it. Open the test you name under
"Checked by" before you write it down. Split the table under `##` headings only when groups
appear on their own. -->

| ID | Requirement | Served by | Checked by | Open |
|---|---|---|---|---|
| R1 | <What must stay true, e.g. "A customer is never charged twice for one order"> | [<kind>-NNNN](../decisions/<path>) | `<test or check>` | — |
~~~
