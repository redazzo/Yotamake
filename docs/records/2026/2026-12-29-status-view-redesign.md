---
kind: record
date: 2026-12-29
status: current
---

# A graphical status view that explains each effort

**Date:** 2026-12-29 · **Status:** built on `feat/status-view-redesign`, not yet merged when this
was written · **Design:** [ADR-0015](../../decisions/adr/0015-local-status-view.md), unchanged ·
**Before it:** [Agent run status](./2026-12-22-agent-run-status.md).

The status view led with old agent runs and said little about an effort beyond each session's title
and status. The user asked for a view that is more graphical and tells more about each effort, and
agreed to a mockup. It ran as a multi-session effort (S0 to S3) on autopilot, on one branch.

How it works now: [status-view.md](../../reference/status-view.md). This record holds what was
built, in what order, and what was decided on the way.

## What was built

| Session | What |
|---|---|
| S0 | Analysis (F1–F10), spec (A1–A10) and plan |
| S1 | The model: each effort's title, goal and criteria; each session's branch, estimate, tasks and log entries; each worktree's commits, file names and gate steps. In `collect.mjs`, `plan.mjs` and `steps.mjs` |
| S2 | The page, rebuilt: a headline, each effort as a route of sessions, the way to a commit, a timeline of agents, and a closed fold for the rest. The words and counts are in `view.mjs` |
| S3 | The terminal text in the page's order (new file `text.mjs`), the `status` skill, the README, two site pages and the changelog |
| Close-out | The docs read again against the code, a test that reads the `spec.md` and `log.md` templates, and another look at the page |

Tests: `scripts/test-status.sh`, with a made-up effort in `scripts/fixtures/status/effort/`.

## What was found on the way

- **The page's policy blocks inline styles,** so a bar cannot get its width from a `style` attribute.
  Bars are SVG or equal blocks instead, and the policy stayed as strict as it was.
- **The page redraws every 2 seconds.** What the reader chose (a session, a fold) is kept in the script
  and not in the page's nodes, so a redraw cannot undo it.
- **The events log has only the start of a review.** Both views say "started", never "done".
- **A plan that says `in progress` is no proof that Claude works.** The headline goes by agent runs
  and the list of Claude sessions alone. When one of those cannot be read, it says so, and not "All quiet".

- **`README.md` says autopilot is on after the run has landed,** and the session that asks for the status is
  itself busy. The pull request review found both; neither counts as work now.

## Decisions taken along the way

All were assumed under autopilot. These are the ones that shape the result:

- **The gate's own judge says which steps it asks for (D6).** `judge` in `steps.mjs` also returns
  `asked`, so the view does not judge twice, and a step nobody asked for never shows as done.
- **A log entry belongs to the sessions its heading names before the colon (D7),** since a title may
  name others.
- **"Ahead" counts against the local main branch first, as the hooks do (D8).** A local main that is
  behind makes the count too high.
- **Active efforts come first and open; the others are one line (D4, D10).**
- **Old runs, file names and activity are in a closed fold (D3).**
- **A parked session and its open question are two things that wait (D11),** so that a different reason
  is never hidden.
- **A reload forgets the chosen session (D16);** only the live refresh keeps it.
- **The text's layout is a pure function in its own file (D17),** so it can be tested without a terminal.
  The command decides on colour and width: both only on a terminal, and no colour with `NO_COLOR` (D5, D18).
- **The text leaves out what only the page has room for (D20):** criteria, a session's log and answered decisions.

## Changes from the plan

- S2 was about 655 changed lines against an estimate of 450, and S3 about 356 against 250. Neither was
  split: the page and its words are one change.
- S3 added `text.mjs`, which the plan did not have.

## Acceptance criteria

The cases are in `scripts/test-status.sh`.

| ID | What | How it was checked |
|---|---|---|
| A1 | Title, goal, criteria, and each session's details in the JSON | "an effort's title and goal", "an effort's criteria", "a session's branch, estimate and needs", "a session's tasks" |
| A2 | Each session has what the log says of it | "a session's log entries", "the spec and log templates" |
| A3 | An older effort shows without a problem line | "an older effort without the details", "no problem line for missing details" |
| A4 | Files, commits ahead and gate steps of a worktree | "names the uncommitted files", "commits ahead" and the "steps" cases |
| A5 | One headline of three kinds | The "headline" cases |
| A6 | Counts, states in words and decisions | "the counts", "each state in words", "the decisions" |
| A7 | The route, and details that survive a refresh | By hand in headless Chromium, in S2 and again at close-out: a click and the keyboard open a session, it stays open and focused after a refresh, and there are no script or policy errors |
| A8 | The policy, and text as text | "the headers of every answer", "a change shows, hostile text stays text" and the scan of `page.html` |
| A9 | Colour only on a terminal, headline first, progress and states | "an active effort", "colour on a terminal", "no colour with NO_COLOR", "no colour in a pipe" |
| A10 | Neither view writes | The snapshots before and after the command and the server |

Not checked: a screen reader, reduced motion, any browser other than Chromium, macOS, and a real
terminal (the test uses a pipe marked as one). No eval case was run.

## What is left

- No check runs the page's script —
  [backlog entry](../../backlog.md#no-check-runs-the-status-pages-script)
- macOS — [backlog entry](../../backlog.md#try-the-scripts-on-macos)
- No eval case for the `status` skill — [backlog entry](../../backlog.md#untested-paths)
