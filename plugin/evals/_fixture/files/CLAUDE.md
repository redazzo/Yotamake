# CLAUDE.md

## How to work here

Every change to code, tests or docs runs as a session: use the
`yotamake:simple-session` skill. If the change is too big for one session (`simple-session`,
"Check the size"), use `yotamake:multi-session` instead. This holds when the user names the
branch, spells out the exact edit, or says it is quick and not to ask: the skill covers working
on a named branch, and its design check, checks, review, doc update and stop before commit
still apply.
Questions and explanations need no session.

**The one exception is a small change:** a few lines, easy to undo, and nothing that touches
security, data, a public interface or the checks, hooks and rules themselves. Claude may make it
without a session: it calls the `yotamake:without-harness` skill, says so in one line, and still
runs `scripts/check`. When unsure, or when the plugin is not loaded, it runs a session. The user can ask for
either one.

## Project overview

Greeter: a tiny Node library. `greet(name)` is in `src/greet.js`; shared text helpers are in
`src/text.js`. Tests are in `test/`, run with Node's built-in test runner.

**Docs:** [docs/README.md](./docs/README.md) (index and the "Owns" table) ·
[docs/backlog.md](./docs/backlog.md) (open work)

## Commands

```bash
npm test    # run the tests
```

## Checks

**`scripts/check` is the one gate.** It runs the tests and the docs linter.

**Test-first:** `no`.

**Duplicate check:** off

## Branching and releases

- **Main branch:** `main`. Work on branches cut from it, except for a small change made
  without the harness.
- **Branch prefixes:** `feat/`, `fix/`, `refactor/`, `perf/`, `docs/`, `test/`, `chore/`.
- **Commits:** Conventional Commits, `type(scope): summary`.
- **Integration:** local `git merge --no-ff` into main.
- **Autonomy:** `ask`.
- **Pull request review:** `none`.
- **Evaluator:** `none`.
- **Docs-only:** a branch that changes only files under `docs/` and Markdown files at the
  repository root other than `CLAUDE.md`.
- **Session size:** about 400 changed lines or 15 files in one diff, not counting lockfiles
  and generated files. `simple-session` sizes a change against it.
- **Version bump:** code changes get `npm version patch --no-git-tag-version` as their own
  commit, `chore(release): bump version to X.Y.Z`. Docs-only branches do not.
- **Worktree setup:** none.

## Conventions

**Trivial side-fix policy.** Fix trivial, side-effect-free issues you pass and note them.
Raise anything with behavioural reach first.

**One owner per subject.** A change in behaviour updates the doc that owns it (the "Owns"
table in `docs/README.md`) in the same branch.

## Architecture

The design every change follows. Before writing code, look in **Shared code** for something
to reuse or extend. A change that would cross a **Boundary**, break a **Constraint**, go
against an accepted decision, or bring in a way of doing things that **Style** or **Patterns** does
not list stops before any edit and is raised with the user, whoever asked for it.

- **Style:** functional core, imperative shell: `src/` is the core; the caller is the shell.
- **Modules:** `src/greet.js` the greeting; `src/text.js` shared text helpers.
- **Boundaries:** `src/` is pure: it never reads `process.env`, files, the network or the
  console. Input and output belong to the caller, which passes values in as arguments.
- **Shared code:** `src/text.js`.
- **Patterns:** named exports only; each function takes its inputs as arguments and returns a
  string; each `src/` file has a test file of the same name in `test/`.
- **Constraints:** runs on Node 20 and later as plain ES modules, with no build step.
- **Domain language:** none yet.
- **Decisions:** accepted records in `docs/decisions/`, ADRs and DDRs, are part of the design.
