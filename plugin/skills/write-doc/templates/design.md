# Design document template

For `docs/reference/design.md`: what the parts of the system are, what each hides, and how they work
together now. There is one per project. It tells one story first, the main flow, and then the parts that
carry it. Tables that a reader only looks things up in come last. Copy what is inside the fence.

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

How <the project> takes <one request, order or job> from start to end, which parts do that, and what each
part hides from the others. Each part links to the doc that owns its detail. The rules a change must
follow are in [CLAUDE.md](../../CLAUDE.md), **Architecture**. The reasons are in the
[decision records](../decisions/README.md).

## The design in one paragraph

<!-- What the system does, its main parts, and the one idea that holds them together. -->

## The main flow: <from start to end>

<!-- The one flow that explains the system best, such as a request, an order or a nightly job. Start
with one or two sentences: what the flow does, and the idea or loop behind it. Then a diagram of the
steps in order, in Mermaid or ASCII: number the steps, draw the loops back when one fails, and mark
where a person decides and where the system checks or refuses. In Mermaid, write "Step 1: …" in a label,
not "1. …", which some versions take for a list and do not show. Keep it to about ten steps. Leave setup
and other side matters out of it. A library or a set of tools may have no such flow: then follow its
most common use, and say so in the opening lines. -->

<!-- One row for each step in the diagram, with the same numbers. Put the steps that matter most in bold.
Link the decision record behind a step that looks odd. -->

| Step | What happens | Which part does it | When it fails |
|---|---|---|---|
| 1. <Step> | <one line> | <part> | <what happens then> |

## Variations on the main flow

<!-- Only when there are some. Do not tell the whole flow again. A flow that shares nothing with the main
one gets a `##` section of its own after The parts. A variation that needs more than its row gets a `###`
section below the table. -->

| Variation | What is different |
|---|---|
| <Variation> | <what it leaves out, repeats or adds> |

## The parts

<!-- One row for each main part, not for each folder or class. The last column matters most: the
knowledge that only this part has, such as a file format, a protocol or a business rule, so that it
can change without the others. If you cannot fill it in, ask whether it is a part of its own.
Above the table, a small diagram of the parts, the main data stores, the outside systems and the arrows
between them: Mermaid or ASCII. Below it, name the interfaces the parts share. -->

| Part | Step in the flow | What it is for | What it hides from the others |
|---|---|---|---|
| <Name>, `<path>` | <step numbers, or a variation> | <one line> | <what the others need not know> |

## Look things up

<!-- When nobody can understand the design without one of these sections, such as the main data store or
where the parts run, move it up, after The parts. -->

You do not need these tables to understand the design. Use them when you change the system.

### Where state is kept

<!-- Everything that outlives one request or run: databases, files, caches, queues, settings. State
with two writers needs a word on what keeps them from clashing. -->

| State | Holds | Written by | Read by |
|---|---|---|---|
| <table, file or store> | <what> | <part> | <parts> |

### Where each part runs

<!-- Only when parts run in different places or are released apart: which part is where, why it is on
that side, and what still works when another is missing or older. -->

### What it relies on outside

<!-- The behaviour of other systems, platforms and libraries that the design needs and cannot
control, and what would break if it changed. Not a list of every dependency. Limits a change must
stay within go in CLAUDE.md, Constraints. -->

- **<System or platform>:** <what we count on>.

### Knowledge held in two places on purpose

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
