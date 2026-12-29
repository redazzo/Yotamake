# Design document template

For `docs/reference/design.md`: what the parts of the system are, what each hides, and how they work
together now. There is one per project. Copy what is inside the fence.

~~~markdown
---
kind: reference
status: current
updated: YYYY-MM-DD
owns: [design]
---

# Design

<!-- Keep it high level, about what a new colleague reads on the first day. When a section grows
into a manual, move the detail to the doc that owns the part, and link to it. Check each
statement in the code. Drop the sections that do not fit. -->

What the parts of <the project> are, what each one hides from the others, and how they work together
now. Each part links to the doc that owns its detail. The rules a change must follow are in
[CLAUDE.md](../../CLAUDE.md), **Architecture**. The reasons are in the
[decision records](../decisions/README.md).

## The design in one paragraph

<!-- What the system does, its main parts, and the one idea that holds them together. Then a small
diagram of the parts and the arrows between them: Mermaid or ASCII. -->

## The parts

<!-- One row for each main part, not for each folder or class. The last column matters most: the
knowledge that only this part has, such as a file format, a protocol or a business rule, so that it
can change without the others. If you cannot fill it in, ask whether it is a part of its own.
Below the table, name the interfaces the parts share. -->

| Part | What it is for | What it hides from the others |
|---|---|---|
| <Name>, `<path>` | <one line> | <what the others need not know> |

## The main flows

<!-- One `###` for each of the few flows that explain the system, such as a request, a nightly job
or a release. Say which part does what, in order, and what happens when a step fails. Link the
decision record behind a step that looks odd. -->

### <Flow, from start to end>

1. <Part> <does what>.

## Where state is kept

<!-- Everything that outlives one request or run: databases, files, caches, queues, settings. State
with two writers needs a word on what keeps them from clashing. -->

| State | Holds | Written by | Read by |
|---|---|---|---|
| <table, file or store> | <what> | <part> | <parts> |

## Where each part runs

<!-- Only when parts run in different places or are released apart: which part is where, why it is on
that side, and what still works when another is missing or older. -->

## What it relies on outside

<!-- The behaviour of other systems, platforms and libraries that the design needs and cannot
control, and what would break if it changed. Not a list of every dependency. Limits a change must
stay within go in CLAUDE.md, Constraints. -->

- **<System or platform>:** <what we count on>.

## Knowledge held in two places on purpose

<!-- Only when there is some: a rule or format that two parts both know, why they cannot share it, and
the test that keeps them equal, or "nothing". -->

| Knowledge | Places | What keeps them equal |
|---|---|---|
| <rule or format> | <both files> | <test, or "nothing"> |

## Where to go next

| You want | Read |
|---|---|
| How <part> works | [<doc>](./<name>.md) |
~~~
