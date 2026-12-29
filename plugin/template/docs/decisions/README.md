# Decision records (ADRs and DDRs)

This directory records the **decisions** behind the project that later work must follow. Each
record captures one decision, the alternatives considered, and the trade-offs accepted, so
future contributors can see which choices are deliberate.

**The bar.** Write a record only when both hold:

1. **A real choice:** there were real alternatives, and one was chosen for a reason.
2. **Easy to undo by mistake:** someone who does not know the reason might change it back, or
   ask why it was done this way.

Anything less belongs in the doc that owns the subject, or in the work record. That a choice is
costly to reverse is a strong sign that it needs a record, but it is not the test.

## Which kind

Ask: **does it change the system's parts, their boundaries, or what they depend on?**

| Answer | Kind, and its folder | Example |
|---|---|---|
| Yes | **ADR**, architecture decision record, in `adr/` | Orders reach billing through a queue, not by a direct call |
| No, it is a choice within that structure | **DDR**, design decision record, in `ddr/` | A failed payment is tried three times, then waits for a person |
| Some of it does | Two records, one of each kind, that link each other | |

The rules below are the same for both kinds, and a change must follow both. Each kind counts from
0001, so a number alone can name two records. Always cite the kind too, e.g. DDR-0003.

**The user's yes.** Ask the user before writing an ADR. A DDR may be written as Proposed on the
branch, and the session's report asks for the yes.

**Requirements go elsewhere.** What must stay true, however the system is built, goes in
`docs/reference/requirements.md`. A record holds a choice between ways to meet it: its Context
cites the requirements it serves by ID (R1), and does not restate them.

## Status legend

- **Accepted** — in force; the system is built this way today.
- **Proposed** — under discussion. Listed with the records in force until it is accepted or
  withdrawn.
- **Superseded** — replaced by a later record, which its Status line links. The old one stays.
- **Withdrawn** — a proposal dropped before it was accepted. It stays, and its Status line
  says why.

## Supersede or amend

A record is never edited to reflect a change of mind. A dated amendment section at the end,
or a later record's **Amends** line, may correct a detail or add one. Write a new record that
states the whole decision as it now stands, and supersedes the old one, when the change
would:

- replace one of the old record's numbered decisions; or
- be its third amendment.

Then a reader finds the decision in one file, not spread over several amendments. The new record
may be of the other kind, and a record that mixes both kinds is superseded by one of each.

## Architecture decisions (ADR)

### In force

| No. | Title | Status |
|-----|-------|--------|
| — | _None yet._ | — |

### Superseded and withdrawn

| No. | Title | Status |
|-----|-------|--------|
| — | _None yet._ | — |

## Design decisions (DDR)

### In force

| No. | Title | Status |
|-----|-------|--------|
| — | _None yet._ | — |

### Superseded and withdrawn

| No. | Title | Status |
|-----|-------|--------|
| — | _None yet._ | — |

## Template

File: `NNNN-<kebab-slug>.md` in the folder of its kind ("Which kind"), numbered one above the highest
there. The first record of a kind creates its folder. Add a row under "In force" of its kind.
Start from the decision template of the `write-doc` skill (`templates/decision.md` in the skill). It
says how to supersede or amend a record later. The heading starts with the kind and the number,
`# ADR-NNNN:` or `# DDR-NNNN:`.
When a record is superseded or withdrawn, move its row to the second table of its kind with its new
status, e.g. `Superseded by [DDR-NNNN](./ddr/NNNN-<slug>.md)`.

Older records may have one `**Supersedes / amends:**` line. It means the same as the template's
separate **Supersedes** and **Amends** lines.
