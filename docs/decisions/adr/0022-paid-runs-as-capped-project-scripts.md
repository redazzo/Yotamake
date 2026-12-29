---
kind: decision
date: 2026-12-29
status: current
---

# ADR-0022: Paid model runs are project scripts with a pin and a cap, and the evaluator works in a throwaway clone

- **Status:** Accepted (2026-12-29)
- **Date:** 2026-12-29
- **Supersedes:** [ADR-0018](./0018-one-approval-to-a-pull-request.md), together with
  [ADR-0021](./0021-stop-points-and-push-guard.md) and
  [DDR-0009](../ddr/0009-one-approval-to-a-reviewed-pull-request.md). No script behaves differently.
- **Amends:** [ADR-0007](./0007-facts-hooks-read-in-project-conf.md), items 1, 4 and 6, as ADR-0018 did:
  more keys, more readers, and a drift check for every key (item 8).
- **Builds on:** [ADR-0001](./0001-harness-owned-and-project-owned-files.md);
  [ADR-0002](./0002-project-facts-in-named-claude-md-sections.md).

## Context

The session that wrote a change is a poor judge of it: a separate reviewer found defects after the
in-session review had passed. But an independent run costs money. One review cost $13.42, with no cap.

This decision serves [R4](../../reference/requirements.md) (no paid run without the project's choice),
[R6](../../reference/requirements.md) (a review that did not run is seen), [R7](../../reference/requirements.md)
(no outsiders' comments) and [R9](../../reference/requirements.md) (any project).

## Decision

In the context of judging work independently, facing runs that cost money and can fail unseen, we decided
for opt-in scripts in the project that start fresh `claude -p` runs through one capped runner, with the
evaluator in a throwaway clone (and against CI or a hosted review), to get verdicts whose settings, cost
and failures are visible, accepting that a run happens only when someone starts it.

1. **Opt-in, with a pin.** `pr-review.sh` and `evaluate.sh` each have a line in `CLAUDE.md` that says
   `none`, the default, or a full model ID and an effort. With `none`, no model runs. No skill, hook or
   reference names a model or an effort (R9).
2. **One runner.** `model-run.sh` starts every paid run. Without it, neither script starts one.
   - **Each run has a cap:** $15 for each of the review's two runs, $5 for an evaluation, or what the line
     names. With any cap but a positive number, nothing runs. A run can end a little over its cap.
   - **It fails loudly:** when the run fails, hits its cap, returns nothing, or used any model but the
     pin, subagents included. Then no summary is posted and nothing passes (R6).
   - A script that is stopped ends its run too.
3. **The pull request review** is two runs: `/code-review`, which posts line comments, and a fixed prompt,
   whose text the script posts as one summary. They show as the person whose `gh` login it is.
   - **It only reads.** The runs get no edit tools and only the `git` commands that
     [pr-review.md](../../../plugin/reference/pr-review.md) lists. They may not push, commit, or merge,
     approve or close a pull request.
   - **Trusted text only (R7).** The final review is handed only comments from owners, members,
     collaborators and bots. The runs keep `gh api`, to post comments, so they could still fetch others.
4. **The evaluator** is one fresh run that tries each acceptance criterion of a spec. It is never handed
   the plan, the log or the author's report.
5. **A throwaway clone.** The script refuses a tree with uncommitted changes. It clones the repository
   into a temporary folder, detached at HEAD, with no remote, and deletes it at the end. So git there
   touches nothing of the user's.
   - The run uses auto mode, which judges each Bash command. No flag skips permissions. `Edit`, `Write`,
     `NotebookEdit`, `Agent`, `Skill`, `git push` and `gh` are denied, and the user's MCP servers are kept
     out.
6. **A verdict a loop can act on.** Each criterion asked for comes back exactly once, as `pass`, `fail` or
   `could-not-check`, with evidence. Anything else is no verdict ([exit
   codes](../../../plugin/reference/evaluate.md)).
7. **The scripts hold the limits on repeats.**
   - **Three evaluation rounds** for one spec on one branch, failed ones too, counted in
     `yotamake-evaluation.json` in the worktree's git directory. If it cannot be read, nothing runs.
   - **One first review and one final one** for a pull request. At `Autonomy: pr`, also at most three
     starts, noted in `yotamake-pr-reviews` in the git directory all worktrees share.
   - `--reset` starts the rounds again, and `--again` allows one more review: only after the user's yes. A
     new clone or container starts at zero.
8. **Facts.** `project.conf` also holds `autonomy`, and the model, effort and budget of each script. The
   scripts and the push guard read them without the plugin. The drift check covers every key, by the table
   in the `doctor` skill; here `scripts/consistency.mjs` runs it.

### Alternatives considered

- **A workflow in CI.** Built first: a failed review looked like a pass, and it needs a secret and an App.
- **A scheduled task, or Claude Ship's Code Review.** The settings live in one person's account, or the
  model cannot be chosen.
- **A linked worktree for the evaluator.** It shares branches, the stash and settings with the user's.
- **A code review as the evaluator.** It reads the diff and does not try the criteria.
- **One pin for both.** A project may want one without the other.

## Consequences

- **Positive:** a project that sets nothing pays nothing.
- **Negative / accepted trade-offs:**
  - The evaluator runs the project's code on the user's machine. Only auto mode's classifier guards the
    disk.
  - A review runs under the `.claude/` settings of the code it reads.
- **Invariants this protects:** no paid run without a pin and a cap (R4). A failed or missing run never
  reads as a pass (R6).

## References

- `plugin/template/.claude/yotamake/`, `scripts/test-install.sh`
- [One approval to a pull request](../../records/2026/2026-12-25-one-approval-to-a-pull-request.md), [PR
  review loop](../../records/2026/2026-12-19-pr-review-loop.md)
