---
kind: record
date: 2026-12-22
status: current
---

# Agent run status

**Date:** 2026-12-22 · **Status:** built on `feat/agent-run-status`, not yet merged when this
was written · **Design:** [DDR-0002](../../decisions/ddr/0002-agent-run-log.md) (the run log)
and [ADR-0015](../../decisions/adr/0015-local-status-view.md) (the status view).

Autopilot runs an effort's sessions in agents, without the user. To see where it stood, the user
had to open `plan.md`, `log.md` and `decisions.md`, and nothing recorded which agents ran. The
user asked for a status command and a live web view of it. It ran as a multi-session effort (S0
to S6) on autopilot, on one branch and for one commit
([ADR-0011](../../decisions/adr/0011-autopilot-one-commit-per-effort.md)).

How it works now: [status-view.md](../../reference/status-view.md) and
[hooks.md, "The run log"](../../reference/hooks.md#the-run-log). This record holds what was
built, in what order, and what was decided on the way.

## What was built

| Session | What |
|---|---|
| S0 | Analysis (F1–F11), spec (A1–A13) and plan |
| S1 | A paid probe of the agent hooks, the decision (one ADR then, now DDR-0002 and ADR-0015), and the Architecture lines in `CLAUDE.md` |
| S2 | The run log: three entries in `hooks.json`, `record-event.sh run`, `steps.mjs record run` |
| S3 | The status model and command: `plugin/status/collect.mjs` and `cli.mjs`; `scripts/test-status.sh`; `session-context.sh` reads a status with text after it |
| S4 | The live page: `serve.mjs`, `page.html`, and `view.mjs`, the wording both views share |
| S5 | The `status` skill, the overviews, the site pages, and a line in `autopilot.md` |
| S6 | Close-out, the ADR split in two, and two fixes: open decisions wait on the user when no session is left; importing `steps.mjs` no longer throws when the process's first argument is not a path |

## What was found on the way

- **The hooks fire for every kind of agent tried, with three traps** (S1, Claude Code 2.1.354).
  An isolated agent's worktree is deleted, and a log in it would go too. A resumed agent keeps
  its id. `TaskStop` fires no `SubagentStop`. So there is one log per repository, a later start
  is a new run, and a `TaskStop` call counts as a stop.
- **Trimming a log in place loses lines** when agents start in parallel; a test showed it. The run
  log rotates by rename instead. A logged event costs about 35 ms, and about 5 ms in a repository
  without the harness.
- **`git diff` rewrites a stale index even with `GIT_OPTIONAL_LOCKS=0`** (git 2.56.1). The view
  promises to write nothing, so git works on a temporary copy of the index.
- **`claude agents --json` took about 50 ms.** The list is still reused for 4 seconds, since the
  page asks every 2.
- **`${CLAUDE_PLUGIN_ROOT}` is filled in only in a skill's own text,** so `autopilot.md` gives the
  command's path from its own folder.

## Decisions taken along the way

- **Both a command and a page (D0).** The user chose this over a command only.
- **No conversation text in the log (D2, assumed).** Ids, type, worktree and times only. The
  price: a run does not say which session it belongs to.
- **The page stops with Ctrl-C, or by itself after 30 minutes with no page asking (D3, assumed).**
- **Claude may use the skill when asked, not only when it is typed (D4, assumed).** It only reads.
- **S3 and S4 finished as one session each, over the size limit (D9, D10),** and S5 the same if
  needed (D11). The user decided. The only split was code from its own tests.
- **One ADR became two (D14).** The first draft held both the run log and the viewer. The
  user had it split before accepting it, since those are two decisions.
- **A stop for the user's check before close-out (D8).** The missing decisions that S6 fixed were found there.

## Changes from the plan

- The probe changed the design in three places (D7, assumed): one run log per repository rather than
  per worktree, `TaskStop` as a stop, and a resumed agent as a new run.
- The view also counts uncommitted files. Edits made through the shell are not logged, so
  "no step missing" alone could read as ready.
- A7 grew in S6: with no session left, every open decision waits on the user.

## Acceptance criteria

The cases are in `scripts/test-status.sh` unless another file is named.

| ID | What | How it was checked |
|---|---|---|
| A1 | Starts and stops are logged | `scripts/test-hooks.sh`, "the run log"; one live run |
| A2 | Gate decisions stay the same, bad input never blocks | `scripts/test-hooks.sh`: each step sequence runs again with run events; the unreadable-input cases |
| A3 | Every session's number, title and status | "the real plan", "a status with text after it", "odd statuses" |
| A4 | The same from a linked worktree | "from a linked worktree", "each worktree's branch" |
| A5 | Missing steps, as the commit gate names them | The "Gate steps" cases |
| A6 | Run states | The "Agent runs" cases |
| A7 | What waits on the user comes first | "what waits", "open decisions with no session left", "an open decision of no numbered session", "the page gets a decision of no numbered session" |
| A8 | `--json` prints the whole model | Every `want` case parses it |
| A9 | Nothing there, or a malformed file | "empty repository", "outside a repository", "a malformed plan" and the cases beside them |
| A10 | A change shows within 5 seconds | "a change shows, hostile text stays text", and the 2-second interval; the user looked at the page in Firefox and Chrome |
| A11 | 127.0.0.1, token, GET only, text as text | "the token, on every path and method", "only GET", "listens on 127.0.0.1 only", and the search for `innerHTML` and the like |
| A12 | The idle exit | "the idle exit" |
| A13 | Neither view writes | The snapshots before and after the command and the server |

S4 put seven faults in the server on purpose, such as another address and no token check. Each
one failed a test. In four live runs the skill worked typed, and asked for on Haiku and Sonnet; in a
repository without the harness's session-start hook, Haiku ran `git status` instead. All paid
test runs together cost about $0.14.

Not checked: Safari, macOS, a screen reader, a session that crashes with agents running, and an
agent the user interrupts.

## What the in-session review changed

- The commit gate and the viewer share one `judge` in `steps.mjs`; before, the viewer rebuilt
  part of the gate's rules.
- The session-start hook and the viewer name the same next session, with a test that compares
  them.
- The viewer wrote a submodule's index, which broke A13. Fixed, with a test.
- An unusable temporary folder crashed the view. It now says what it cannot know. Fixed, with a
  test.

## What is left

- The size pause under local autopilot — done 2026-12-24, see [DDR-0003](../../decisions/ddr/0003-session-size-principle.md)
- Trimming the events log can lose an event — [backlog entry](../../backlog.md#trimming-the-events-log-can-lose-an-event)
- No check runs the page's script — [backlog entry](../../backlog.md#no-check-runs-the-status-pages-script)
- No eval case for the `status` skill — [backlog entry](../../backlog.md#untested-paths)
