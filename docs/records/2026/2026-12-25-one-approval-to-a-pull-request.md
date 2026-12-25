---
kind: record
date: 2026-12-25
status: current
---

# One approval to a pull request

**Date:** 2026-12-25 · **Status:** built on `feat/autonomy-pr`, not yet reviewed, merged or run live
when this was written · **Design:**
[ADR-0022](../../decisions/0022-one-approval-to-a-pull-request.md), Proposed.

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
| S6 | Permission probes, ADR-0022, and R1, R2 and R10 reworded | 8 files, 280 lines | 4 files, 460 |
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
  that asks. In auto mode with no rule, a push of main runs without a question. ADR-0022, "What the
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
| A14 | At `pr`, an effort reaches a reviewed pull request with no question in between | Not checked: it needs the live run |

## Not checked

- **No live run yet.** It is still to come, as S11b, on a scratch repository and with the user there.
  Its result will be added here as a dated note.
- The push guard in an interactive conversation. The probes were headless.
- macOS.
- What `doctor` and `setup` do with the new text. Neither skill was run.
- The method was walked with stand-ins for a single session with a spec, and for the end of a run
  with a parked session. Not walked: the stop after a failed evaluation, "run all phases", the
  committed setup, and skipping the final review.
- No eval case was run.

## What is left

- The user's yes to ADR-0022. Until then ADR-0013 and ADR-0020 are in force.
- A live run of a whole effort on autopilot —
  [backlog entry](../../backlog.md#a-live-autopilot-run-with-the-run-rule). The rest is
  done: see the update below
- Gaps in the paid scripts:
  [the reviewer's `git` commands](../../backlog.md#the-reviewers-read-only-git-commands-can-still-write),
  [a review that cannot succeed](../../backlog.md#a-review-that-cannot-succeed-is-run-again),
  [the evaluator's clone](../../backlog.md#the-evaluator-stays-in-its-clone-only-by-instruction), and
  [LFS, submodules and partial clones](../../backlog.md#the-evaluator-with-git-lfs-submodules-or-a-partial-clone)
- [A push hidden inside another program](../../backlog.md#a-push-hidden-inside-another-program)
- [Eval cases](../../backlog.md#eval-cases-for-autonomy-pr-and-the-evaluator), and
  [macOS](../../backlog.md#try-the-scripts-on-macos)

## Update, 2026-12-25: the live run, and this repository's switch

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

This checks A14 for a single session; the
[backlog entry](../../backlog.md#a-live-autopilot-run-with-the-run-rule) lists what is still untried. The scratch folder was not a trusted
workspace, so Claude Code left out the project's `allow` rules; its hooks and `ask` rules worked.

After it, this repository switched to `Autonomy: pr`, pull requests, and `claude-fable-5-2, high` for
the evaluator and the review. A GitHub rule on `main` now requires a pull request, with no approvals
needed, and refuses force pushes.

The user accepted ADR-0021 and ADR-0022 on 2026-12-25. They replace ADR-0012, ADR-0013 and ADR-0020.
