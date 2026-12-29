---
kind: record
date: 2026-12-25
status: current
---

# One approval to a pull request

**Date:** 2026-12-25 · **Status:** built on `feat/autonomy-pr`, and run live once · **Design:**
[ADR-0018](../../decisions/adr/0018-one-approval-to-a-pull-request.md), accepted 2026-12-25.

The user wants to be asked twice in a build: to approve the plan, and to merge the pull request. This
is the second of two phases. The first,
[Autopilot runs that do not stall](./2026-12-25-durable-autopilot.md), kept a run going between
sessions. This one lets one approval reach a pull request that is checked, evaluated and reviewed.
It ran as S6 to S11a of the same effort, on autopilot, with no question to the user in between.

How it works now: [hooks.md, "The push guard"](../../reference/hooks.md#the-push-guard), the
[README](../../../README.md#sessions) for the overview, and `plugin/reference/autonomy-pr.md` and
`evaluate.md` for the method. This record holds what was built and what was decided on the way.

## What was built

| Session | What | Estimate | Real size |
|---|---|---|---|
| S6 | Permission probes, ADR-0018, and R1, R2 and R10 reworded | 8 files, 280 lines | 4 files, 460 |
| S7 | `model-run.sh`: every paid run has the pin and a spend cap; the reviewer only reads | 6 files, 260 | 20 files, 480 |
| S8 | `evaluate.sh`: a fresh run tries each acceptance criterion in a throwaway clone | 8 files, 380 | 13 files, 870 |
| S9 | `Autonomy`, the push guard and its hook, the installer's push rule, the drift check | 13 files, 400 | 1,070 lines |
| S9b | `setup`, `doctor` and the docs for S9, split off on size | 9 files, 150 | 10 files, 150 |
| S10 | The method at `pr`: `autonomy-pr.md` and `evaluate.md` | 11 files, 320 | 20 files, 390 |
| S11a | Docs and close-out | 13 files, 300 | 16 files, 430 |

The real sizes are approximate. Those of S7 count the installed copies; those of S8 do not. S8 and S9
passed twice their estimate. S8 found that out only at the end, and did not split because the script
and its tests belong together. S9 stopped with the code finished.

## What was found on the way

- **What Claude Code does with a hook's answer** (S6: 18 headless runs on Haiku, about $0.02). A
  hook's "ask" prompts even with a broad allow rule. Its "allow" never beats an `ask` rule. When the
  hook's script is missing or fails, the push goes through, so the hook's command holds a fallback
  that asks. In auto mode with no rule, a push of main runs without a question. ADR-0018, "What the
  probes showed", has the table.
- **A linked worktree shares the stash** with the user's checkout (S6), so the evaluator works in a
  clone.
- **One real evaluator run** (S8, on Haiku, $0.007) judged two criteria, a pass and a fail, and was
  right on both.
- **The guard against made-up commands** (S9). Beside its test cases, 39 more were tried by hand. 38
  went as expected. A push inside `python3 -c` was not seen, a limit the ADR accepts.

## Decisions taken along the way

The user answered D1 to D3 and approved D4, D7, D8, D9 and D11 with the plan. Those below were
assumed, and the user has yet to confirm them.

- **The evaluator works in a throwaway clone,** not the worktree the plan named (D24).
- **A push without a prompt stands alone in its Bash call,** and git's settings must not redirect it
  (D25).
- **A failed evaluation stops before the push and asks (D26):** a `fail` left after three rounds, or
  two runs with no verdict. A `could-not-check` goes in the pull request's text.
- **One pull request may cost at most about $105 at the default caps (D27):** $15 for the evaluator
  and $90 for reviews, one repeat included. `pr-review.sh` holds the limit on reviews.
- **`gh pr merge` prompts at `pr` (D28).** At `ask` nothing changes.
- **A cap with no value, or a bad one, is an error (D29).** Nothing runs, rather than the default.
- **The evaluator gets none of the user's MCP servers (D30).** They could send mail, or change what
  others see.
- **In `plan` mode, or a mode it does not know, the guard leaves an approved push to Claude Code
  (D31).**
- **S9 was split on size (D32),** and the live run was split from the close-out (D35), since the live
  run needs the user.
- **The evaluator also runs in the committed setup at `ask` (D33),** when a model is named.
- **The user's answers approve parked sessions that run later at `pr` (D34).** They end in a second
  pull request.

## What the review of the phase changed

- **The evaluator's three rounds** were lost when another spec or branch was evaluated in between.
  They are now kept for each branch and spec. It also finds the main branch as `scripts/check` does.
- **A stopped `pr-review.sh`** left its `claude` run going. Stopping a run is now the shared
  runner's work, for both scripts.
- **The limit on reviews was only text.** At `pr`, the script now refuses a fourth start for one pull
  request, unless given `--again`.
- **The push guard** let `"$GIT" push origin main` through, and without Node it asked about a push at
  `ask` too, where Claude Code's own rule already does.
- **The reviewer** is now also denied `git add`, `branch`, `pull`, `merge`, `rebase` and `tag`.

## Acceptance criteria

| ID | What | How it was checked |
|---|---|---|
| A7 | Every criterion gets a result with evidence; an incomplete or failed run is an error | `scripts/test-install.sh`, with a stand-in for `claude`, and the one real run |
| A8 | The evaluator changes nothing in the user's tree, branch or gate log | `scripts/test-install.sh` |
| A9 | No paid run without a named model, and none without a cap | `scripts/test-install.sh`, with made-up results in the form the probes saw |
| A10 | At `pr`, only a plain push of the approved branch runs without a prompt | `scripts/test-hooks.sh`, a case for each form |
| A11 | At `ask`, the prompts are as before | `scripts/test-install.sh` |
| A12 | The guard works without the plugin, and asks when its script is missing | `scripts/test-install.sh`, and the probes |
| A13 | A fact that differs from its `CLAUDE.md` line is reported | `scripts/test-consistency.sh` here. `doctor`'s side is text, not run |
| A14 | At `pr`, an effort reaches a reviewed pull request with no question in between | The two live runs below: a single session, and a small effort on autopilot |

## Not checked

- The push guard in an interactive conversation. The probes were headless.
- macOS.
- What `doctor` and `setup` do with the new text. Neither skill was run.
- The method was walked with stand-ins for a single session with a spec, and for the end of a run
  with a parked session. Not walked: the stop after a failed evaluation, "run all phases" and
  the committed setup.
- No eval case was run.

## What is left

- What the live runs did not reach —
  [backlog entry](../../backlog.md#a-live-autopilot-run-with-the-run-rule). The runs are
  below
- Gaps in the paid scripts:
  [the reviewer's `git` commands](../../backlog.md#the-reviewers-read-only-git-commands-can-still-write),
  [a review that cannot succeed](../../backlog.md#a-review-that-cannot-succeed-is-run-again),
  [the evaluator's clone](../../backlog.md#the-evaluator-stays-in-its-clone-only-by-instruction), and
  [LFS, submodules and partial clones](../../backlog.md#the-evaluator-with-git-lfs-submodules-or-a-partial-clone)
- [A push hidden inside another program](../../backlog.md#a-push-hidden-inside-another-program)
- [Eval cases](../../backlog.md#eval-cases-for-autonomy-pr-and-the-evaluator), and
  [macOS](../../backlog.md#try-the-scripts-on-macos)

## The live runs, and this repository's switch

S11b ran one live single session at `Autonomy: pr`, on a private scratch repository with a small
command-line tool: headless, in auto mode, with this branch's plugin (0.50.0). It built on
`claude-sonnet-5-6`; the evaluator and the review were pinned to `claude-fable-5-2, medium`. The
request named an approved spec with three criteria.

- **It went from the request to a reviewed pull request with no question and no denied call,** and
  ended by asking for the merge. It merged nothing. Only the approved branch was pushed, twice, and
  `main` stayed where setup had left it.
- **The evaluator** passed all three criteria in one round, with its own input and by comparing with
  the code before the change.
- **The review** posted two line comments and four summary points. Each got a fix or a reason. One
  comment reported a crash; the session tried it, saw no crash, and said so. It skipped the final
  review, and posted its three ratings.
- **Cost:** $2.83: $0.86 for the building, $0.54 for the evaluator, $1.43 for the review.
- **One model each.** `modelUsage` listed only the pin in every paid run, so auto mode's classifier
  did not show as a second model.
- **One slip:** it reviewed first and evaluated after, and said so in its report. The order was only in
  `autonomy-pr.md`. `simple-session`, "Review", now gives it too.

The scratch folder was not a trusted
workspace, so Claude Code left out the project's `allow` rules; its hooks and `ask` rules worked.

**A small effort on autopilot** followed, on the same repository and models, with 0.50.1. It had three
sessions of about 40 lines, one of them with a question that nobody may assume. The user approved the
plan and was away. The pull request review was off, since the first run had tried it.

- The session with the question was parked, with the question and a recommendation, and the other two
  ran. Each left one checkpoint, and none was pushed.
- The evaluator passed the two criteria of the finished sessions, and was not asked the third. Then
  the checkpoints were undone, the whole effort was reviewed once, and it landed as one commit and a
  bump, in a pull request. The parked question came first in the report.
- No question, no denied call, and `main` did not move. **Cost:** $1.83, of which $0.51 the evaluator.
- Claude never ended a turn with a session ready, so the run rule had nothing to do. A probe made it
  happen ($0.08): the hook sent Claude back, named the session, and let the turn end after `stop`.

After the first run, this repository switched to `Autonomy: pr`, pull requests, and `claude-fable-5-2, high` for
the evaluator and the review. A GitHub rule on `main` now requires a pull request, with no approvals
needed, and refuses force pushes.

The user accepted ADR-0017 and ADR-0018 on 2026-12-25. They replace ADR-0011, ADR-0012 and ADR-0016.
