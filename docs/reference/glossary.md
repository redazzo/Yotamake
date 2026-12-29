---
kind: reference
status: current
updated: 2026-12-29
owns: [domain-language]
---

# Glossary

Yotamake is a harness for Claude Code: a working method for a repository, held in skills,
enforced by hooks, and installed into each repository. These are its own words. The words
for module design (module, seam, deep, deletion test) are in
[module-design.md](../../plugin/reference/module-design.md); the rules for this glossary are
in [domain-language.md](../../plugin/reference/domain-language.md). A path appears only
where the thing is that file or folder.

## Parts of the harness

- **Harness:** the whole method a repository gets: the plugin's skills and hooks, and the
  files the installer copies in. _Avoid:_ framework, toolkit.
- **Plugin:** the Claude Code plugin in `plugin/`, which users install once per machine.
  It holds the skills, hooks and template. _Avoid:_ extension.
- **Skill:** one part of the method, written as Markdown that Claude follows, such as
  `simple-session` or `spec`. _Avoid:_ command, prompt.
- **Hook:** a small shell script Claude Code or git runs at a set moment, which enforces part
  of the method or adds context.
- **Template:** the files in `plugin/template/` that the installer copies into a
  repository.
- **Harness-owned file:** a template file the installer refreshes on every run. The
  repository does not edit it. A header line marks it: a file without that line is the
  project's own. _Avoid:_ managed file (the installer's word for its list).
- **Project-owned file:** a template file the installer copies only when it is missing. The
  repository owns and edits it, so a later change to it reaches older installs only through
  an upgrade entry.
- **Upgrade entry:** a section of `plugin/reference/upgrades.md` that says how to check
  whether a change to a project-owned file is in place, and how to apply it.
- **Lite install:** an install without the docs system: no `docs/` folder and no docs
  checks. _Avoid:_ minimal install.
- **Project fact:** something a skill needs to know about one repository, such as its check
  command or main branch. Skills read project facts only from named sections of its
  `CLAUDE.md`. Hooks and scripts read a copy of some of them from
  `.claude/yotamake/project.conf`: the main branch, the doc paths, Autonomy, and the models,
  efforts and spend caps of the pull request review and the evaluator.

## Working

- **Session:** one change on one branch with one merge, small enough to review as one diff
  and revert on its own, with its decisions settled first. Every change to code, tests or docs runs as one, except a small change.
  `simple-session`, "Check the size", owns the rule. _Avoid:_ task, job.
- **Small change:** a change of a few lines that Claude makes without a session, because one would
  cost more than it protects. `scripts/check` still runs. The `without-harness` skill says what
  counts. _Avoid:_ quick fix. Not a trivial branch, which is a session.
- **Multi-session effort:** work too big for one session, run as numbered sessions that share
  a working folder. _Avoid:_ project, epic.
- **S0, S1, …:** the numbered sessions of a multi-session effort. S0 analyses the work and
  writes the plan, and changes no code. It is numbered zero because it comes before the work
  the plan lists, which starts at S1.
- **Working folder:** the folder a multi-session effort keeps its plan, findings and log in,
  so the work survives a `/clear`.
- **Autopilot run:** the stretch in which Claude works through an effort's sessions without the
  user between them, from the approved plan to one report. Not an agent run, of which it has
  many.
- **Ready:** said of a session that can start or go on now: it is not finished, parked or under
  way elsewhere, and every session it needs is done or skipped. _Avoid:_ unblocked.
- **Parked:** said of a session set aside because it needs the user, while the autopilot run goes
  on with the others. _Avoid:_ blocked, paused.
- **Checkpoint:** a commit on a work branch that saves checked but unreviewed work: a session's
  during an autopilot run, or a single session's for the evaluator to try. The checkpoints become
  one reviewed commit before the work lands. _Avoid:_ snapshot, WIP commit.
- **Autonomy:** how far one approval by the user reaches in a project: `ask`, where Claude
  asks again before the work is committed, pushed or merged, or `pr`, where the yes to a plan or a
  request reaches a reviewed pull request, and only the merge needs another yes. _Avoid:_ auto-merge, trust level.
- **Agent run:** one stretch of a subagent's work, from a start to its next stop, as the hooks
  saw it. An agent resumed later is a new run. _Avoid:_ job, task.
- **Status view:** the read-only picture of a repository's efforts, agent runs and gate
  steps, in the terminal or on a local web page. _Avoid:_ dashboard, monitor.
- **Spec:** a short agreement, made before any code, on what a change must do, as numbered
  acceptance criteria. It covers one change and is deleted when the work is done. A criterion
  that must hold after that becomes a requirement. _Avoid:_ design, plan.
- **Gate:** `scripts/check`, the one check command that Claude, the pre-commit hook and CI
  all run. _Avoid:_ linter, test suite.
- **Stop point:** a step Claude takes only after the user says yes, such as a merge. A commit and a
  push are stop points too; at `Autonomy: pr`, one earlier approval is the yes for those of its
  branch.
- **Commit gate:** the plugin hook that refuses `git commit` until the session's steps are
  done: `scripts/check` passed since the last edit, and both review skills ran in the review
  window. Not the gate itself, which it only asks about. _Avoid:_ commit check.
- **Review window:** the stretch of a session a review must cover, from the later of the
  last commit and the last user prompt before the last code edit. A checkpoint, or a move back
  to an earlier commit, does not start a new one.
- **Docs-only branch:** a branch where every changed file is a doc, as the `Docs-only` line
  of `CLAUDE.md` names them. `simple-session` says what it may skip.
- **Fit read:** a docs-only branch's review: re-read each changed section whole, and move
  detail that has outgrown the doc to the doc that owns it. `simple-session`, "Review".
- **Trivial branch:** a branch that changes code, but where every changed line is a comment
  or a prose typo fix. `simple-session` says what it may skip.
- **Side-fix:** a trivial, harmless fix outside the current task, made without asking and
  named in the report.
- **Review loop:** with the pull request review on, the steps between opening a pull
  request and its merge: the review `pr-review.sh` posts, the author session's answer,
  and at most one final review, if the user chooses it or, at `Autonomy: pr`, the author session
  does. _Avoid:_ PR bot, auto-merge.
- **Evaluator:** a separate run that did not write a change and judges it against the acceptance
  criteria of its spec, one by one. Not the *step evaluator*, the program that decides for the
  commit gate. _Avoid:_ reviewer, grader.
- **Author session:** the Claude session that opened a pull request, and answers its
  review. _Avoid:_ poster.

## Design review

- **Candidate:** a change `improve-architecture` reports for the user to take on: a
  deepening, a drift or a naming drift.
- **Drift:** a place where the code and the Architecture section of `CLAUDE.md` disagree.
- **Naming drift:** a place where the code names a domain idea against the glossary.

## Docs

- **Doc kind:** one of the four kinds of doc, each kept up in its own way: reference,
  guide, decision and record.
- **Owner:** the one doc that owns a subject. Other docs link to it rather than restate it.
- **Requirement:** a statement of what must stay true, however the thing is built. The test:
  would we still want this if we threw the design away? It names no mechanism, and only the
  user's yes changes it. "A commit waits for the user's yes" is one. The hook that refuses an
  unchecked commit is a choice, so a decision record holds it. The programs you must install first are
  not requirements in this sense.
- **Decision record:** a doc that holds one choice between ways to meet the requirements, which
  may be reopened. It is never edited, only superseded or amended. It is an ADR or a DDR,
  each with its own numbers; [the register](../decisions/README.md) has the test for each.
- **ADR (architecture decision record):** a decision that changes the system's parts, their
  boundaries, or what they depend on.
- **DDR (design decision record):** a choice within that structure that had real alternatives, and
  that someone might otherwise undo. _Avoid:_ design doc.
- **Design document:** the reference doc that says what the parts are, what each hides and how they
  work together, now: [design.md](./design.md). Not a DDR, which holds one choice and its reasons.
- **Major choice:** a choice that would earn a decision record. A session compares two really
  different designs before it makes one.
- **Record:** a dated account of work done and why, written once.
- **Backlog entry:** an item of open work in `docs/backlog.md`, with the trigger that should
  make someone pick it up. _Avoid:_ ticket, todo.

## Evals

- **Eval case:** a scripted Claude Code run that checks a skill behaves as written. It costs money, so it is not part of the gate.
- **Fixture:** the small repository each eval case starts from.
