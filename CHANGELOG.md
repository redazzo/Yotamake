# Changelog

What changed in each release of the Yotamake plugin, newest first. Get the latest with
`claude plugin update yotamake@yotamake --scope user` (`README.md`, "Updating", covers a
repository with its own copy). Releases from 0.35.0 on are tagged `vX.Y.Z`,
except 0.49.0 and 0.50.0, which came out as part of 0.50.1.

Each change adds its line under `## Unreleased`; CLAUDE.md, "Branching and releases", says
how a release closes it.

## 0.55.0 — 2026-12-29

- **Claude merges a pull request when you say yes.** Before, you did the merge on GitHub. Claude asks once
  the pull request is checked, reviewed and answered, and merges only on your yes to that merge: an
  approval of the work or the plan never covers it. It never merges past a failing check or a rule on
  GitHub. You can still merge it yourself, and a project can say on its `Integration` line that Claude
  never does.
- **Examples for TypeScript, Python and Java.** The files a new project gets now hold example commands for
  all three, in `scripts/check` and the CI workflow, and a Java linter for the per-edit checks.
  `/yotamake:setup` also looks in build files, uses the project's own wrapper or package manager, and
  keeps slow-starting build tools out of the pre-commit and per-edit checks.
- **`/yotamake:new-migration` fits more migration tools.** It follows version numbers, such as Flyway's
  `V7__add_index.sql`, not only dates. For a tool that makes the file itself, such as Alembic or Drizzle,
  name its command on the new `Create with` line in `CLAUDE.md`, **Migrations**. Older installs get
  the line from `upgrades.md`.
- **The per-edit check skips files git ignores,** so build output of any stack is left alone. Every
  other folder named `build` is now checked; before, they were all skipped.

## 0.54.1 — 2026-12-29

- **The design document tells one story first.** Its template now starts with the system's main flow, from
  start to end, with a diagram and its important steps marked. Variations and the parts follow, and the
  tables to look things up in come last. A design document you already have stays as it is.

## 0.54.0 — 2026-12-29

- **Two kinds of decision record in your projects.** Next to an ADR, for the system's structure, there is
  now a DDR (design decision record), for a choice within it. One bar covers both, with a test
  for the kind, in your project's `docs/decisions/README.md`. The bar is new: a real choice that someone could undo by mistake. That it is costly to
  reverse is only a sign. Claude asks before it writes an ADR; it may write a DDR as Proposed, and the report
  asks for your yes. A new project gets a folder for each. In an existing project the upgrade offers the
  change and leaves your ADRs where they are, with their numbers.
- **A template for a design document.** `docs/reference/design.md` can say what the parts of your system
  are, what each hides and how they work together. It is not installed: ask for it when you want one.
  `/yotamake:setup` offers to draft it, and so does the plan of an effort that adds or moves a part. Once
  you have one, sessions keep it up to date, and the design read reports what a change makes wrong in it.
- **Two designs for a major choice.** When a choice would earn a decision record, a session or a plan now
  compares two really different designs and writes down why one lost. Smaller changes skip this.
  `module-design.md`, which says how, now also covers new modules, not only existing code.
- **The skills follow both kinds of record.** A change that goes against an accepted DDR stops and asks,
  as for an ADR, and the design read reports it.

## 0.53.1 — 2026-12-29

- **More in the texts Claude reads about paid runs.** `evaluate.md` now says where the evaluator works,
  what it is given and what it may do. `pr-review.md` lists the `git` commands the reviewer gets. Both
  behave as before.
- **New names for decisions in comments and one message.** Yotamake now keeps two kinds of decision
  record: an ADR for its structure, and a DDR (design decision record) for a choice within it. It split
  three long ones. Each kind now has its own numbers, so **every decision was renumbered on 2026-12-29**,
  here in older entries too; `docs/decisions/README.md` has a table of old and new numbers. The commit
  gate's refusal names DDR-0007, where 0.53.0 said "0015". It refuses the same commits.

## 0.53.0 — 2026-12-29

- **A graphical status page.** The live page of `/yotamake:status` now starts with one headline:
  something waits on you, Claude is working, or all is quiet. Each effort is a route of sessions with a
  progress bar. Click a session for its tasks, branch, decisions and what happened in it. The page also shows
  the steps left before a commit and a timeline of agents. Old runs are in a fold at the bottom.
- **A clearer status in the terminal.** The text has the same order as the page, with a symbol and
  words for each state, a progress bar, the details of the current session, and what Claude assumed
  and what that costs if it is wrong. Finished agents take one line. It has colours on a terminal; set
  `NO_COLOR` to turn them off.
- **More in `--json`.** It now has each effort's title, goal and criteria, each session's branch, estimate,
  tasks and log entries, and each worktree's commits, changed files and gate steps.

## 0.52.1 — 2026-12-27

- **Plainer choices when you approve a multi-session plan.** The planning session now ends with
  three answers and what each one does: "approve" starts the first session at once, "approve, clear
  first" records your approval and waits until you have cleared the context, and "approve, step
  through" runs the sessions one at a time.

## 0.52.0 — 2026-12-25

- **A duplicate check with toki, if you have it.** When [toki](https://github.com/redazzo/toki) is
  installed, Claude runs `toki check` once on the complete work, as the last thing a single session
  or a multi-session effort runs before its report. It lists what it finds in the report and changes
  nothing for a finding without your yes. It runs in every repository with the harness once toki is on your machine;
  to turn it off for a project, add the line `**Duplicate check:** off` under **Checks** in its
  `CLAUDE.md`. Claude asks first where the project's toki
  settings send code to a hosted service. Without toki, nothing changes.

## 0.51.0 — 2026-12-25

- **Small changes without the harness.** For a change of a few lines that is easy to undo and touches
  nothing risky, Claude may now skip the session: no required branch, design step, review or paid pull
  request review. It says so in one line before it starts, and `scripts/check` still runs. Say "use the
  harness" for a full session, or "without the harness" to ask for this yourself. Claude does this on
  its own only once the project's `CLAUDE.md` mentions it; a session offers that upgrade.

## 0.50.1 — 2026-12-25

- At `Autonomy: pr`, with a spec and the evaluator on, `simple-session` now says at its review step
  to evaluate first. In a live run Claude did the two in the wrong order.
- Since 0.50.0, `simple-session` and `multi-session` no longer repeat some sentences they, or the
  skill they point to, already say elsewhere, such as "Never work on the main branch". No rule changed.

## 0.50.0 — 2026-12-25

One approval can now reach a pull request that is ready to merge. This is off by default: until you
set it, Claude asks as before. Two changes reach every project that uses the pull request review:
its spend cap, and what its reviewer may run.

**New: `Autonomy`**

- A new `Autonomy` line in `CLAUDE.md` says how far one approval reaches. `ask` is the default. At
  `pr`, your yes to a plan, or your request for a single-session change, covers the commits, pushing
  that branch, opening its pull request and answering its review. Claude then asks only for the
  merge. Before you approve a plan, it says what your yes covers, what others will see before you
  do, and the largest cost.
- An action that cannot be undone, a design conflict or a failed evaluation still stops the work
  before the push.
- At `pr`, a hook, the push guard, takes the place of the `ask` rule for `git push`. A plain push of
  an approved branch goes ahead. Any other push asks, and so does `gh pr merge`. It works without
  the plugin. It stops mistakes, not bad faith, so also protect the main branch on GitHub.
- **To turn it on:** update the plugin, then run `/yotamake:setup` in the repository and choose `pr`.
  The project must work through pull requests (the `Integration` line). By hand: set `Autonomy` in
  `CLAUDE.md` and `autonomy` in `.claude/yotamake/project.conf`, then run the installer again, which
  removes the `ask` rule. Use auto mode, or Claude Code still prompts for other commands.

**New: the evaluator**

- `.claude/yotamake/evaluate.sh <spec>` starts a fresh run that did not write the change. It tries
  each acceptance criterion in a throwaway clone, and says pass, fail or could-not-check, with
  evidence. Off until the new `Evaluator` line in `CLAUDE.md` names a model. $5 a run unless you name
  another cap, and three runs for a spec on one branch, whatever else you evaluate in between.
- When it is on, an autopilot run with a spec evaluates its work before the review, at either
  `Autonomy` setting, and fixes what fails. At `pr`, a single session with a spec does too. The
  report gives the result of every criterion.

**Changed**

- Each of the two model runs of a pull request review now stops at a spend cap: $15, or what you
  name on the `Pull request review` line and as `pr-review-budget` in `project.conf`. A run that hits
  its cap fails, and the message names the key to raise.
- The pull request reviewer gets only the `git` commands that read, in place of all of them.
- Stopping `pr-review.sh` now also stops the model run it started.
- At `Autonomy: pr`, `pr-review.sh` refuses a fourth start for one pull request. `--again` allows
  one more, and Claude uses it only after your yes.
- `/yotamake:doctor` compares every key in `project.conf` with its `CLAUDE.md` line, and says when
  the push rule, the push guard or the `Integration` line does not fit the `Autonomy` setting.
- Run the installer again to get the new scripts. `pr-review.sh` now needs one of them,
  `model-run.sh`.

## 0.49.0 — 2026-12-25

- An autopilot run no longer stops at the first question. Claude decides what it can, and lists
  each decision in the report with what it costs if wrong. A session that needs you is parked,
  and the run goes on with the others. Only four things stop the whole run: an action that cannot
  be undone, a security-sensitive one, an effect outside the branch that you did not approve, and
  a plan too broken to follow.
- In the local setup, each finished session is saved as a checkpoint commit on the effort's
  branch, so a run that is cut off loses only the session it was in. Approving the plan covers
  these commits. At the end they become one reviewed commit, after your yes. They are never
  pushed or merged.
- The `Stop` hook sends Claude back to its own autopilot run while a session is ready, at most
  three times in a row with the plan unchanged. Other conversations are left alone.
- A session gets two attempts, then it is parked. With parked sessions, the finished work can
  still land, and the folder stays for the rest.
- The commit gate asks for a review of squashed checkpoints. A move back to an earlier commit no
  longer starts a new review window.
- The status view and the session-start message follow each session's `Needs:` line. When nothing
  is ready, they say what each session waits for. The status view also says when an autopilot run
  has stopped, and why.

## 0.48.1 — 2026-12-25

- The installer no longer replaces a file of your own that sits where the harness has one: a
  `.githooks/pre-commit`, a docs script or a records index. It keeps the file and names it.
  To use the harness's, delete yours and re-run.
- The records index generator leaves an index you wrote yourself alone, and the docs check
  passes it.
- `doctor` warns when your own pre-commit hook does not call `scripts/check`.

## 0.48.0 — 2026-12-24

- Requirements, what must stay true however the project is built, now have a place of their
  own: `docs/reference/requirements.md`, or a short list in `CLAUDE.md` in a
  lite install. The first requirement creates it. When a spec's work is done, its lasting
  criteria go there and its choices go in ADRs. Only your yes adds, changes or drops one.
- A session stops and asks before a change that would break a requirement, and the design read
  looks for one. `improve-architecture` drops such a change.
- An older install is offered the new rules in `CLAUDE.md` and the docs READMEs. Existing ADRs
  stay as they are.
- The `CLAUDE.md` template now says what the hook does: Claude never uses `--no-verify`, even
  when asked. You run that command yourself.

## 0.47.0 — 2026-12-24

- With the pull request review on, the final review is now your choice. After the first review
  is answered, Claude rates its fixes on complexity, size and testing, recommends running or
  skipping the final review with its likely cost, and asks. A skip is noted on the pull request.

## 0.46.0 — 2026-12-24

- Autopilot in the local setup no longer pauses when a session passes the `Session size`
  limit. The plan gives each session an estimate, which you approve with it, and autopilot
  pauses on size alone at about twice that estimate. The other pauses are unchanged.
- S0's last message gives each session's estimate and the total that the one review will read.
  The final report gives the real sizes beside them.
- `multi-session` never splits code from its own tests to get under the limit.

## 0.45.2 — 2026-12-23

- `doctor` names the scope to update when the plugin is older than the repository. Without
  `--scope`, the update could change a different copy from the one the session loads.

## 0.45.1 — 2026-12-23

- `simple-session` takes every later code change through "Design and reuse" before the edit:
  fixes for review findings, pull request reviews included, and changes you ask for after the
  report.

## 0.45.0 — 2026-12-23

- New skill `status`: ask "how is the effort going?" or type `/yotamake:status` to see what
  waits on you, each effort's sessions, the agents that ran, and the steps missing before a
  commit in each worktree. It only reads (ADR-0015).
- Ask it for the live page to see the same in your browser, kept up to date. The page is served
  on your machine only. It stops when you ask, by itself after 30 minutes with no page in
  view, or when the Claude Code session that started it ends.
- The skill also gives you the command to run either view in a second terminal, for example
  while autopilot is busy. Autopilot says how to follow the run when it starts.
- To show agent runs, the plugin now logs each start and stop of an agent to `yotamake-runs` in
  the repository's git directory: ids, agent type, worktree and time, and no conversation text.
  No gate reads it (DDR-0002). Agents that ran before this release are not in it.
- At session start, the next session of an effort is named correctly when an earlier status has
  text after it, such as `` `done` (split) ``, or is `skipped`. Re-run `/yotamake:setup` in a
  repository to get this fix.

## 0.44.0 — 2026-12-22

- `simple-session` and `multi-session` read a new reference, `resolving-duplicates.md`, when
  a change merges code that sits in two places: share what the callers repeat, not only the
  matched lines, and leave out code that can never run.

## 0.43.0 — 2026-12-20

- A new `CLAUDE.md` line, `Pull request review:` in **Branching and releases**, turns on the
  review loop: with a model and an effort (for example `claude-fable-5-2, high`), a session
  that opens a pull request runs `.claude/yotamake/pr-review.sh`, which reviews it with them
  and posts line comments and a summary. The session answers every finding with a fix or a
  reply, pushes after your yes, runs one final review (`--final`) when it pushed a fix,
  asks you to merge, and asks before deleting the branch after the merge. The default,
  `none`, keeps today's path. `project.conf` copies the line as `pr-review-model` and
  `pr-review-effort` (`plugin/reference/upgrades.md` has both).
- New harness-owned `.claude/yotamake/pr-review.sh <pr> [--final]`: anyone can run it on a
  pull request. It needs `gh` and `claude`, costs money per run, and exits non-zero when a
  run fails, posts nothing, or used another model than the pin.
- Fix commits that answer the pull request review carry `Review-skipped: pr-review`. The
  commit gate's refusal names it beside `trivial` and `release bump` (ADR-0014, which
  supersedes ADR-0009).
- Autopilot's closing question names the pull request path too. With the review loop on,
  it answers the effort's pull request review after the pull request opens.

## 0.42.0 — 2026-11-20

- `git commit` no longer prompts: it moves from `ask` to `allow` in `.claude/settings.json`.
  The skills still ask before committing, and the commit gate still refuses a commit until
  `scripts/check` and the review have run. A refresh removes the old `ask` rule; merge, push,
  rebase, `reset --hard` and tag still prompt (ADR-0012).

## 0.41.0 — 2026-11-20

- The docs linter fails a link whose `#anchor` names no heading in its target, or in its
  own page (`broken-anchor`). A refreshed repository with such links sees `docs` fail: fix
  them, or run `node scripts/docs/lint-docs.mjs --update-baseline` once to record them.
- The docs linter checks inventory blocks: a list of files written between
  `<!-- inventory: <glob> -->` and `<!-- /inventory -->` must name every path the glob
  matches, and nothing that is not on disk (`inventory`).
- `simple-session`: a docs-only branch gets a fit read. It re-reads each changed section
  whole, moves detail that has outgrown the doc to the doc that owns it, and the report
  says what moved.
- `write-doc` and the template `docs/README.md`: an overview owns what exists and how the
  parts fit, never how a part works.
- The plugin page (`plugin/README.md`) names every skill and hook again; it had missed
  `improve-architecture` and five hooks.
- `write-doc` and the template `docs/decisions/README.md`: an ADR change that replaces one
  of its numbered decisions, or would be its third amendment, is a new ADR that supersedes
  it. A dropped proposal is **Withdrawn**. The index lists the ADRs in force apart from the
  superseded and withdrawn ones.

## 0.40.0 — 2026-11-20

- `multi-session` autopilot makes one commit per effort, not one per session, and reviews
  the whole effort once at the end. A committed setup still reviews and commits each
  session (ADR-0011, which supersedes ADR-0006 and ADR-0008).

## 0.39.1 — 2026-11-20

- The commit gate no longer counts a subagent's hand-back message as a user prompt, so a
  fix made after a background reviewer reports no longer asks for the review again.

## 0.39.0 — 2026-11-20

- `spec`: each acceptance criterion names a check that fails until it is met. An optional
  ordered **Tasks** list follows, which `simple-session` works down and `multi-session` moves
  into `plan.md`.

## 0.38.0 — 2026-11-19

- `CLAUDE.md` gains a `**Session size:**` line in **Branching and releases**: the largest diff
  one session takes (default about 400 changed lines or 15 files). "How to work here" now
  points to `simple-session`, "Check the size", instead of "one branch and one context".
  Older installs get both from the upgrade entry.
- `simple-session`, "Check the size", sizes a session by review, revert and settled
  decisions, against the `Session size` limit and a few signals. Schema plus code, several
  interfaces, several packages or an ADR are no longer too big by themselves (an ADR is written
  first). A step that cannot be undone counts only beside work that could ship separately.
  Docs-only changes get the estimate and the limit too; only trivial changes skip them. A
  session stops partway when it outgrows the limit, and its report gives the estimate beside
  the real size.
- `multi-session` sizes the sessions it plans by the same check, not by what fits in one
  context. A session that stops partway can be split in `plan.md` once you agree, and
  autopilot pauses on the same signals.

## 0.37.1 — 2026-11-18

- `multi-session`: S0, the planning session, is now defined, and `plan.md` lists it. It
  starts `in progress` and becomes `done` when you approve the plan, so a resume never skips
  an unapproved S0.

## 0.37.0 — 2026-11-18

- A commit gate: the plugin's Bash hook refuses `git commit` until `scripts/check` has
  passed since the last edit and both `/simplify` and `/code-review` have run on the change.
  A docs-only branch, or a commit message with a `Review-skipped: <reason>` trailer line
  (used for a trivial branch and for the release bump), needs the check but no review
  (ADR-0009). `simple-session` now proposes that line for a trivial branch.
- A new hook, `record-event.sh`, logs review skill calls (called or typed) and user prompts
  for the gate.
- The `Stop` hook no longer blocks the main conversation over edits a subagent made; the
  commit gate still counts them.

## 0.36.1 — 2026-11-18

- `simple-session` is shorter: what to do when a project has no `scripts/check`, an empty
  gate or an unfilled Architecture section, or a review tool is missing, moved to
  `plugin/reference/missing-setup.md`, read only when needed.

## 0.36.0 — 2026-11-17

- `multi-session`: autopilot is the default. Approving S0's spec and plan starts it, unless
  you say "approve, step through". S0's last message lists the open decisions with the
  recommendation autopilot will take for each (ADR-0008).

## 0.35.0 — 2026-11-17

- A changelog, release tags and a check that each version has an entry. `simple-session`
  does the project's after-merge release steps, such as a tag. CI also runs weekly on the
  latest Claude Code.
- `scripts/check` writes no pass stamp when no check ran, and its note names
  `/yotamake:setup`; `simple-session` reports an empty gate. Older installs get it from
  `upgrades.md`.
- `multi-session` is shorter: its autopilot and parallel-session rules moved to
  `plugin/reference/`, which it reads only when they apply.
- `simple-session` is shorter: "Harness upgrades", "Findings not acted on" and the commit
  and merge or pull-request step read their detail from `plugin/reference/` when they apply.
  `scripts/check` fails when a `SKILL.md` passes 250 lines.
- Hooks and `scripts/check` read the main branch and doc paths from a new project-owned
  `.claude/yotamake/project.conf` (ADR-0007), falling back to `CLAUDE.md`; the edit-marking
  hook follows a project's own doc paths. `setup` fills the file and `doctor` checks it
  against `CLAUDE.md`. Older installs get it from `upgrades.md`.

## 0.34.1 — 2026-11-17

- Hooks: close permission holes and catch wrapped git commands.

## 0.34.0 — 2026-11-16

- `simple-session` records review findings it does not act on, in a section every branch
  reads.
- `debugging` tests the shared premise after two failed fixes.

## 0.33.0 — 2026-11-16

- Specs prompt for states, and skills flag hidden state machines.

## 0.32.0 — 2026-11-15

- A domain glossary, and checks for naming drift.

## 0.31.0 — 2026-11-15

- New skill `improve-architecture`: a read-only review of the code's design.

## 0.30.0 — 2026-11-15

- `setup` chooses a style in a repository with no code; "Changing the style" added.

## 0.29.0 — 2026-11-15

- `write-doc`: an ADR template; ADRs may be amended.

## 0.28.0 — 2026-11-15

- `write-doc`: a template for each kind of doc.

## 0.27.0 — 2026-11-13

- `multi-session` autopilot: runs an approved effort's sessions one after another.

## 0.26.0 — 2026-11-12

- `simple-session` hands the review's design read to an agent.

## 0.25.0 — 2026-11-12

- New skill `debugging`, for bug fixes inside a session.

## 0.24.0 — 2026-11-12

- `simple-session`: Test-first as a project choice.

## 0.23.0 — 2026-11-12

- `simple-session`: a trivial review tier for comment-only changes.

## 0.22.1 — 2026-11-12

- Hooks: the Stop gate checks edits in other worktrees.

## 0.22.0 — 2026-11-11

- `multi-session`: rules for running independent sessions in parallel worktrees.

## 0.21.1 — 2026-11-11

- Hooks find the project root from the edited file or the hook's folder, so they work in
  worktrees.

## 0.21.0 — 2026-11-11

- Skills hand S0 analysis to subagents and keep the review inline.

## 0.20.1 — 2026-11-11

- Template: `CLAUDE.md` says what to do when the plugin is not loaded.

## 0.20.0 — 2026-11-10

- New skill `/yotamake:doctor`: a read-only health check of the harness.

## 0.19.0 — 2026-11-10

- Hooks block `--no-verify` and commits on the main branch from Bash.

## 0.18.0 — 2026-11-10

- A `SessionStart` hook flags an outdated harness.

## 0.17.0 — 2026-11-10

- A `SessionStart` hook tells Claude the branch and the active efforts.

## 0.16.0 — 2026-11-10

- A project `SessionStart` hook sets `core.hooksPath`.

## 0.15.0 — 2026-11-10

- Hooks block the end of a turn when code changed since the last passing check.

## 0.14.0 — 2026-11-10

- Skills switch branches with `git switch`, so sessions do not prompt.

## 0.13.0 — 2026-11-10

- Template: branch, stage and fast-forward pull without a prompt.

## 0.12.0 — 2026-11-09

- `simple-session` counts only `docs/` and root Markdown other than `CLAUDE.md` as
  docs-only; a Docs-only line in `CLAUDE.md`.

## 0.11.5 — 2026-11-09

- Skills point at another skill's step by its heading, not its number. Hooks share one
  tool-call reader and one protected-paths list.

## 0.11.4 — 2026-11-09

- This repository installs its own harness.

## 0.11.3 — 2026-11-08

- One docs front-matter reader; the stale records index regenerated; protected paths match
  project-relative paths.

## Before 0.11.3

- Earlier versions had no release commits. See `git log`.
