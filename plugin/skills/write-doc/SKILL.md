---
name: write-doc
description: Add or change project documentation under docs/ using the four kinds (reference, guide, decision, record) plus the backlog — pick the kind, place and name the file, write its front-matter, link it, and run the docs linter. Use when writing a work record, a decision record (an ADR or a DDR), the design document, a backlog entry, or a reference or guide doc, or when a session needs to update the doc that owns a subject.
---

# Writing docs

`docs/README.md` is the rulebook and the index. Read its tables before adding anything. This
skill is the short form, plus the templates.

If the repository has no `docs/README.md`, it has no docs system (a lite install, or one
never set up). Say so and ask where the doc should go; do not create the skeleton yourself.
The exception is a requirement: it goes in `CLAUDE.md` (step 3), so do not ask.

## 1. Pick the kind

| Writing about | Kind | Where | How it changes later |
|---|---|---|---|
| How the system works now | reference | `docs/reference/<name>.md` | Corrected in place, `updated:` bumped |
| How to do a task | guide | `docs/guides/<name>.md` | Corrected in place, `updated:` bumped |
| The design as a whole: the parts, and how they work together | reference | `docs/reference/design.md` | Corrected in place, `updated:` bumped |
| What must stay true, however it is built | reference | `docs/reference/requirements.md` | Corrected in place, with the user's yes |
| A choice that later work must follow | decision (ADR or DDR) | `docs/decisions/`, in the folder its `README.md` names for the kind | Never edited; superseded, given a dated amendment, or withdrawn |
| Work you did, and why | record | `docs/records/<year>/<YYYY-MM-DD>-<slug>.md` | Written once; only `status:` changes |
| Something that needs doing | backlog entry | a `##` entry in `docs/backlog.md` | Deleted when the work lands |

When two docs disagree: **code > decisions > reference > records.** That order says
what the system does today. Requirements sit outside it: code that breaks one is wrong.

## 2. Check nothing already owns the subject

Search the "Owns" table in `docs/README.md`. If a reference doc covers the subject, extend it
rather than adding a second one. Two docs explaining the same thing is a bug.

**Overviews.** A root `README.md`, an index or a landing page owns what exists and how the
parts fit, never how a part works. Sum each part up in a line or two and link to the doc
that owns it; if none does, write one rather than growing the overview. Its lists of files
go in inventory blocks (step 4).

## 3. Write it

Names are kebab-case. Every doc carries `kind:` front-matter, plus `updated:` (reference,
guides) or `date:` (decisions, records), as `YYYY-MM-DD`. The one exception is a backlog
detail doc (`docs/backlog/<slug>.md`), which has none: its entry in `docs/backlog.md` carries
the dates.

Start from the template for the kind, in `templates/` in this skill's directory:
`reference.md`, `design.md`, `requirements.md`, `guide.md`, `record.md`, `decision.md`, and
`backlog-detail.md` for `docs/backlog/<slug>.md`. Each holds the front-matter,
the sections that usually fit, and a comment under each heading saying what goes there. Copy what is inside its `~~~markdown` fence (the fence keeps the
placeholder links out of the docs linter). Drop the sections that do not fit, and delete
every comment before you save.

**Reference.** Add a row to the "Owns" table in `docs/README.md`. The glossary
(where the **Domain language** line of `CLAUDE.md` points; `docs/reference/glossary.md` by
default) has a format of its own: follow
`<this skill's directory>/../../reference/domain-language.md`.

**Design document.** One per project, `docs/reference/design.md`: what the parts are, what each
hides, and how they work together now. No project needs one, and it is one more doc to keep true, so
create it only when the user asks for it or says yes to an offer. Start from its template and add
its "Owns" row. If another doc already gives the whole design, extend that one. Keep it high level:
a part's detail goes in the doc that owns the part. The rules a change must follow stay in
`CLAUDE.md`, **Architecture**, and the reasons in the decision records.

**Requirement.** A statement of what must stay true that names no mechanism. The test: would
we still want this if we threw the design away? If not, it is a choice: a decision record, or a
detail of the doc that owns the subject. Most of a spec's criteria end with the work; only one that
passes the test becomes a requirement.

- Add a row to `docs/reference/requirements.md`, with the next unused ID (R1, R2, …). The
  first requirement creates that doc from its template, with its "Owns" row. Without a `docs/README.md`, use a
  short `## Requirements` list in `CLAUDE.md`.
- Each one needs the user's yes. Write a new one on the branch and quote it in the report for
  that yes; take it out on a no. Ask before you change or drop one.
- Leave platform limits and design rules in `CLAUDE.md`, **Constraints** and **Boundaries**.

**Guide.** Add it to the guides list in `docs/README.md`.

**Record.** Date it when the work started. Use a directory with a `README.md` when the work
spans several documents. `status: current` while open, `historical` when complete. Then run
`node scripts/docs/generate-records-index.mjs`. Never edit `docs/records/README.md` by hand,
unless the generator says it is the project's own: then link the record from it.

**Decision (ADR or DDR).** Read `docs/decisions/README.md` first, and follow it. It owns the bar for
a record, the test for its kind, the folder of each kind, and who says yes. In short: a real choice that
someone could undo by mistake gets a record. An **ADR** (architecture decision record) changes the
system's parts, their boundaries or what they depend on. A **DDR** (design decision record) is a choice
within that structure.

- **Use only the kinds and folders that README names.** One that knows only ADRs gets only ADRs: DDRs
  come with a harness upgrade the user agrees to. Never move or renumber the records that are there.
- **Its number** is one above the highest of its kind. Add a row to that kind's index, under "In force"
  where it has one.
- **The user's yes.** Where the README does not say who is asked, ask before you write any record. One
  written before the yes is Proposed, in its Status line and its index row. On a yes, set both to
  Accepted. On a no, withdraw it, and ask what to do with the code that follows it. Then run
  `scripts/check`.
- **One that would break a requirement stops:** ask the user first.

**Changing a decision record.** Amend or supersede as "Supersede or amend" in
`docs/decisions/README.md` says; the decision template's last comment has the Status line wording for
each case.

**Avoid**, in every kind:

- plans, roadmaps or "future enhancements" in a reference doc or a guide (they go in
  `docs/backlog.md`);
- a table of contents, emoji in headings, or "(added YYYY-MM-DD)" in a heading (Git
  holds the dates);
- a reference doc that tells the story of how the system got this way (that goes in a
  record).

**Backlog entry.** One `##` heading per item in `docs/backlog.md`:

```markdown
## <Short title>

**Added:** YYYY-MM-DD · **Trigger to act:** <the observable condition that should make
someone pick this up>

<Enough to decide whether to open it. Longer analysis goes in docs/backlog/<slug>.md, linked
from here.>
```

An item with no trigger is a wish, not a backlog entry. The entry must say enough on its
own to decide whether to read the detail doc. Delete the detail doc with the entry when the
work lands.

## 4. Lint

```bash
node scripts/docs/lint-docs.mjs
```

Fix every finding before reporting; the linter's header comment lists its rules. A list of
files on disk (skills, hooks, scripts) goes in an inventory block, so the linter keeps it
true: `<!-- inventory: <glob> -->`, the list, then `<!-- /inventory -->`.
