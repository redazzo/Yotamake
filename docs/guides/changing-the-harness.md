---
kind: guide
status: current
updated: 2026-12-29
---

# Changing the harness

Six rules for keeping this repository in step when you change the plugin's template, a
harness-owned file's header, a working-folder template, a `CLAUDE.md` section name, or a
pointer between skills. `CLAUDE.md` points here. `scripts/check` enforces the first five, so a miss
shows up as a `FAIL` line. The other rules for changing the plugin (tests, version bump,
release, site pages) stay in `CLAUDE.md`, because most plugin branches need them.

## Project-owned template files

`plugin/template/` is what `plugin/install.sh` copies into a target repository. The files
`install.sh` lists as `managed` are harness-owned, and the installer refreshes them on every
run. Everything else there is project-owned, and the installer copies it only when it is
missing.

When you change a project-owned file, add an entry to `plugin/reference/upgrades.md`: how to
check it is applied, and how to apply it. Older installs get the change from there.
`scripts/check` (`upgrades`) fails when the entry is missing.

Do not add a file under `plugin/template/docs/`. A refresh would copy it into older projects, where
nothing links it and the docs linter then fails. Give `write-doc` a template instead, so that the file
is made on first use, as for `requirements.md` and `design.md`. `scripts/check` (`install`) holds a frozen
list of the files.

## Header lines of harness-owned files

The installer knows a harness-owned file by a header line (`harness_wrote` in `install.sh`).
Never reword that line, and give each new file one. Without it, copies are taken for the
project's own and never refreshed. `scripts/check` (`install`) holds a frozen copy of each
line, so add a new file's line to `old_headers_still_refreshed` in `scripts/test-install.sh`.

## Working-folder templates

The status view and `session-context.sh` read `plan.md`, `decisions.md` and the `Autopilot:` line
of `README.md` by their format (ADR-0015). The status view also reads the title and the "Started" line of
`README.md`, the criteria in `spec.md` and the entries of `log.md`
([what it takes from each](../reference/status-view.md#efforts)). When you change one of these in
`plugin/skills/multi-session/templates/`, change its readers too. `plan.md` has two:
`plugin/hooks/plan.mjs`, and the awk program in the template's `session-context.sh`, which must
work without the plugin. The others are read by `plugin/status/collect.mjs`. `scripts/check`
(`status`) reads the templates with all of them, and fails when they no longer fit or when the
two readers of `plan.md` give different answers.

## Section names

A skill that needs a project fact names the `CLAUDE.md` section it reads. If you rename a
section in `plugin/template/CLAUDE.md`, update every skill that names it, the eval fixture's
`CLAUDE.md` (`plugin/evals/_fixture/files/CLAUDE.md`) and `README.md`, and add an
`upgrades.md` entry, since the template's `CLAUDE.md` is project-owned. `scripts/check`
(`consistency`) fails when a skill names a section the template lacks.

## Pointers between skills

A skill, hook or reference doc that points at another skill's step names its heading without
the number, as `simple-session`, "Design and reuse", so renumbering that skill cannot break
the pointer. Steps inside one skill may use numbers. `scripts/check` (`consistency`) fails on
a numbered pointer or a heading that does not exist.

## Knowledge held in two places

Some knowledge is in two files on purpose, mostly because one of them must work without the plugin.
When you change one side, change the other. The table in
[design.md](../reference/design.md#knowledge-held-in-two-places-on-purpose) lists each pair and what keeps
it equal. For some pairs nothing does, so compare those by hand.
