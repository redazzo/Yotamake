---
kind: record
date: 2026-12-19
status: current
---

# Pull request review loop

**Date:** 2026-12-19 to 2026-12-22 · **Status:** done: pull request #4 merged and released
as 0.43.0 · **Design:** [ADR-0013](../../decisions/adr/0013-pr-review-loop.md) and
[ADR-0014](../../decisions/adr/0014-commit-gate-and-pr-review-fixes.md).

A project that works through pull requests got no review from the harness once the pull
request was open: the session pushed, opened it and stopped. The user asked for each new
pull request to be reviewed by a pinned model at high effort, answered by the session that
opened it, and merged by the user. It ran as a multi-session effort (S0 to S6) on autopilot,
with each session's commits on the assigned branch `claude/eloquent-hopper-0ifgug`.

How it works now: [`plugin/reference/pr-review.md`](../../../plugin/reference/pr-review.md) (the
author session's side), the header of
[`pr-review.sh`](../../../plugin/template/.claude/yotamake/pr-review.sh) (the review), and
[README.md](../../../README.md), "Install" and "Review". This record holds what was built,
in what order, and what was decided on the way.

## What was built

| Step | Branch | Commit | What |
|---|---|---|---|
| S0 | `claude/eloquent-hopper-0ifgug` | `0bb5d5a` | Analysis (F1–F24), spec (A1–A10) and plan. Three ways to start a review compared: a `claude-code-action` workflow, a scheduled task with a GitHub trigger, Claude Ship's Code Review. Only the workflow keeps the model and effort in the repository |
| S1 | same | `78a898b` | ADR-0013 (the loop) and ADR-0014, which supersedes ADR-0009 and restates the commit gate with the `pr-review` exception |
| S2 | same | `144c646` | `plugin/template/.github/workflows/review.yml` (project-owned, copied like `check.yml`); the installer's next step; a `test-install.sh` case; the 0.43.0 `upgrades.md` entry; `setup` and `doctor` name the file; this repository skips it |
| S3 | same | `dd41d61`, `2563fd3` | The spike steps (`spike.md`), and S3a: actionlint and a stubbed run of the workflow's gate step. The live run split off as S3b |
| S4 | same | `9fe480f` | `plugin/reference/pr-review.md`; `integrate.md` and `simple-session` point to it; the `Pull request review:` line in the template, the eval fixture and this repository's `CLAUDE.md` (`none`); the gate's refusal names `pr-review`; hook comments cite ADR-0014 |
| S5 | same | `766c3d5` | `autopilot.md`, `multi-session`, its `plan.md` and `report.md` templates, and `parallel-sessions.md` follow the loop |
| S6 | same | — | Close-out: README Install and autopilot lines, `CLAUDE.md` Style, glossary, rules table, site pages, changelog, backlog, this record |

Tests: `scripts/test-install.sh`, "review.yml is copied once, kept when changed, and left
out when skipped" (spec A1, A2, and `--lite`). `scripts/test-hooks.sh`, the A8 case: the
commit gate's refusal names `pr-review`, and a commit with `Review-skipped: pr-review`
passes. S3a ran actionlint 1.7.12 on `review.yml` (no findings) and the gate step against a
stub `gh` in 12 cases (no secret, wrong phrase, fork, draft, closed, a second
`/final-review`, quotes in the body; and the cases that go on).

## Decisions taken along the way

Under autopilot, D2 to D7 took the recommended answer (`assumed`). The user answered D1 and
D8; D9 was taken by Claude under the user's "keep going".

- **Supersede ADR-0009 rather than amend it again (D8).** The `pr-review` trailer is an
  exception to its review rule, and it already had three amendments.
- **`/final-review` as the trigger phrase (D2).** `@claude review` also starts Claude Ship's
  Code Review where that is on.
- **`--lite` installs get `review.yml` (D3)**, like `check.yml`: it does nothing without the
  secret. **No path filter (D6):** a comment in the file shows where to add one.
- **A `Pull request review:` line turns the loop on (D4)**, not a third `Integration` value:
  an assigned branch takes the pull request path whatever `Integration` says.
- **Every commit that answers a finding carries `Review-skipped: pr-review` (D5).** A fix
  answering the first review is followed by the final review (changed after the pull request
  review, below).
- **The workflow checks out the default branch, not the pull request**, and reads the change
  with `gh pr diff`, so the pull request's own `.claude/` hooks never run with the secret
  (S2 review).
- **The installer points to the file's header** instead of naming the secret and the App, so
  the plugin names no vendor (S2 review).
- **Ask before deleting the branch after the merge (ADR-0013, item 5).** `git branch -d`
  runs without a prompt, so the skill asks first.
- **Split the spike (D9).** This session could not create the scratch repository (HTTP 403)
  and has no API key, so S3a did the local checks and S3b, the live run, is the user's.
  S4 wrote a fallback for each open result: if a session's `/final-review` starts no run, it
  asks the user to post it.

## Changes from the plan

- **Spec A10 and ADR-0013 disagree; the ADR wins.** A10 has the session delete the local
  branch after the merge without asking. ADR-0013 item 5, and `pr-review.md`, ask first,
  then run `git branch -d` and never force it. The code follows the ADR.
- **Spec A1** asks for a next step that names the secret. The installer's next step points
  to the header of `review.yml`, which names both secrets and the Claude GitHub App. The
  test checks the pointer.
- **The workflow needs the Claude GitHub App** as well as the secret: the action's
  documented form posts through it. The plan did not know this; the file's header, README
  and the get-started page say so.
- **The review prompt is the action's documented one**, not `/code-review high --comment`,
  which no doc showed working from the action (F22).
- **S3 split into S3a and S3b**, and S4's walk of A6, A7, A9 and A10 on a live pull request
  moved to S3b with it.

## Acceptance criteria

| ID | How it was checked |
|---|---|
| A1, A2 | `scripts/test-install.sh` (A1 through the header pointer, above) |
| A3 | Waits for S3b: needs a live run with the secret |
| A4 | Fork: a read of the job's `if:` and the gate step. No secret and draft: the gate step in S3a's stub run; the live check waits for S3b |
| A5 | The job's `if:` and the gate step, in S3a's stub run; the live check waits for S3b |
| A6, A7, A9 | `pr-review.md` and `integrate.md` say it. The walk on a live pull request waits for S3b |
| A8 | `scripts/test-hooks.sh` |
| A10 | `pr-review.md` says it, asking first as ADR-0013 item 5 requires. The walk waits for S3b |

## After the pull request review

The review of pull request #4 (2026-12-21) changed, with the user's answers:

- **A repository variable turns the workflow on** (`PR_REVIEW` set to `on`), not the secret
  alone: a repository that already holds a secret with the same name would otherwise get paid
  reviews after a harness refresh.
- **Every fix answering the first review gets the final review**, not only a fix that went
  beyond its finding. Fixes answering the final review are not reviewed again: the cap.
- **The final review counts only a review that ran:** its summary comment carries a marker,
  so a `/final-review` that started nothing does not use it up.
- **The final review gets the first review's threads and the author's replies** from a step
  that keeps only comments from owners, members, collaborators and bots. The reviewer no
  longer reads comments itself.
- **`--permission-mode default`**, so a tool the list does not allow is denied, and
  `CLAUDE_CODE_SUBPROCESS_ENV_SCRUB`, so commands the reviewer runs do not see the key.
- **ADR-0013's security wording** now says what the workflow does, not more: the checkout,
  not the workflow file, never comes from the pull request, and the App token's rights are
  for the spike to check.
- **Multi-session:** a local session records its open pull request in `plan.md`, so
  resuming picks up the review; a committed setup writes its updates before asking for the
  merge, and with an assigned branch opens the effort's pull request as a draft, answered
  once after close-out.

## The live test failed, and a script replaced the workflow

S3b ran `review.yml` on a private scratch repository (2026-12-21). Three paid runs ended
green and posted nothing: Claude's shell could not start on the runner (the env scrub
needed a sandbox, and `socat` was missing), the action hid the reason, and a failed review
looked like a pass. Most open questions were about the action's parts, so the user dropped
the workflow for a script (its spec sat in `.sessions/` until the live run below):

- **`.claude/yotamake/pr-review.sh <pr> [--final]`**, harness-owned, so fixes reach users
  on refresh. Bash, with Node for JSON. Two fresh `claude -p` runs with the pinned model
  and effort: `/code-review <effort> --comment <pr>` posts line comments; a fixed prompt
  returns the summary, which the script posts with `gh`. `--final` passes in the trusted
  threads and replies.
- **The pin moved to the project's `CLAUDE.md` line** (`Pull request review:` names a
  model and an effort, or `none`), copied into `project.conf` as `pr-review-model` and
  `pr-review-effort` (ADR-0007).
- **It fails loudly:** non-zero when a run fails, returns no text, or used another model
  than the pin, read from the run's `modelUsage`.
- **The author session runs it** after opening the pull request and waits for it, so no
  pull request events are needed. A person can run it on any pull request.

A probe on the scratch repository first settled what the script relies on (`claude`
2.1.353): `/code-review high --comment <pr>` works in `claude -p` and posted 5 line
comments, the planted bug among them, through `gh api` ($0.53); `--output-format json`
names every model that ran, subagents included, in `modelUsage`; the summary prompt
returned postable Markdown ($0.28); and the tools each run needs.

Removed in one commit (`5932b05`), built in the next: ADR-0013 rewritten in place (it was
not merged yet), `pr-review.md` runs the script, and `scripts/test-install.sh` checks the
script with stub `gh` and `claude`: off with `none`, the pin passed to both runs, a
failure for another model, no text or a failed run, and the cap of a first and one final
review with only trusted comments.

## The script's live run

Run on 2026-12-22, after the merge, from a local machine (`claude` 2.1.354) on the scratch
repository's pull request with the planted bug, pinned to `claude-fable-5-2` at `high`:

| Run | Result | Cost |
|---|---|---|
| first | exit 0: 2 line comments, the planted bug among them, and one summary | $1.21 |
| `--final` | exit 0: 2 line comments and one summary marked final | $0.99 |
| `--final` again | exit 1 before any paid run: "already had its final review" | none |

Every run used only the pinned model. The final summary shows that it read the threads: it
names a point that only an earlier line comment had raised.

Not covered: the pull request had no replies and no fix between the two reviews, so how the
final review judges an author's answers is still untested on a live pull request. So is the
author session's side (A6, A7, A9 and A10 above). The final code review also posted the two
open findings again as new line comments, because only the summary run gets the threads.

## What is left

- The final review repeats open line comments — [backlog entry](../../backlog.md#the-final-review-repeats-open-line-comments)

- An eval case for the loop — [backlog entry](../../backlog.md#an-eval-case-for-the-review-loop)
- Switching this repository to pull requests: done on 2026-12-25
  ([record](./2026-12-25-one-approval-to-a-pull-request.md))
- The cost of two reviews per change — [backlog entry](../../backlog.md#measure-the-cost-of-two-reviews-per-change)
- A YAML lint for the template workflow — [backlog entry](../../backlog.md#a-yaml-lint-for-the-template-workflow)
