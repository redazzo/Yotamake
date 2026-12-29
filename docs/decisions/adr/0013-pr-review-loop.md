---
kind: decision
date: 2026-12-20
status: superseded
---

# ADR-0013: An opt-in script reviews each pull request, the author session answers it, and the user merges

- **Status:** Superseded by [ADR-0016](./0016-optional-final-pr-review.md) (2026-12-24). Was Accepted (2026-12-20).
- **Date:** 2026-12-20
- **Work record:** [PR review loop](../../records/2026/2026-12-19-pr-review-loop.md)
- **Builds on:** [ADR-0001](./0001-harness-owned-and-project-owned-files.md) (the script
  is a harness-owned template file, refreshed on every install);
  [ADR-0002](./0002-project-facts-in-named-claude-md-sections.md) (skills learn that the
  loop is on from a named `CLAUDE.md` section);
  [ADR-0007](./0007-facts-hooks-read-in-project-conf.md) (the script reads the pin from
  `project.conf`, a copy of the `CLAUDE.md` line);
- **Amends:** [ADR-0007](./0007-facts-hooks-read-in-project-conf.md) items 1 and 4:
  `project.conf` also holds `pr-review-model` and `pr-review-effort`, read by a
  harness-owned script rather than a hook, and `pr-review.sh` reads them with its own copy
  of the reader's `awk`, since it runs without the plugin;
  [ADR-0014](./0014-commit-gate-and-pr-review-fixes.md), item 7 (the commit gate's skips:
  a `Review-skipped: pr-review` trailer waives the review, not the check);
  [ADR-0012](./0012-commit-gated-not-prompted.md) (`git push` stays under `ask`, and the
  `ask` rules are not worked around).

## Context

A project that integrates through pull requests gets no review after the pull request is
opened. The pull request path in `plugin/reference/integrate.md` pushes, opens the pull
request and finishes with one line. Nothing reads a review, answers it or cleans up after
the merge. The user wants each new pull request reviewed by a model and effort the project
chooses, answered by the session that opened it, and merged by the user.

Three ways to start such a review were compared on 2026-12-19: a GitHub Actions workflow
that runs Claude Code in CI, a scheduled task with a GitHub trigger, and Claude Ship's Code
Review. Only the first two let the project choose the model and effort, and only the
workflow keeps that choice in the repository, under review like any other file.

The workflow was built first. Its live test on a scratch repository failed (2026-12-21):
three paid runs ended green and posted nothing. Claude's shell could not start on the
runner, the action hid the reason, and a failed review looked like a pass. Most open
questions were about the action's parts: its sandbox, its token's rights, its check on bot
actors. A probe then ran the same review with `claude -p` from a clone: the review skill
posted line comments, and `--output-format json` named every model that ran. So the
review can run from a script, with nothing between it and the user that hides a failure.

The commit gate (ADR-0009, restated by ADR-0014) refuses a commit until `scripts/check` and
both review skills have run in the review window, and each commit starts a new window. So
every fix commit that answers a pull request review would need the in-session review again,
unless it carries a `Review-skipped:` trailer. The gate accepts any non-empty reason (`steps.mjs` tests
`/^Review-skipped:[ \t]*\S/m`); the reasons in use, `trivial` and `release bump`, are named
only in prose.

This decision serves [R1](../../reference/requirements.md) (the user merges),
[R4](../../reference/requirements.md) (no paid run without the project's choice),
[R6](../../reference/requirements.md) (a failed review is seen),
[R7](../../reference/requirements.md) (no outsiders' comments) and
[R9](../../reference/requirements.md) (any stack).

## Decision

In the context of a project that integrates through pull requests, facing a pull request
that no one reviews after it is opened, we decided for an opt-in script that reviews
each pull request with a pinned model and effort, run and answered by the session that
opened it and merged by the user (and against a workflow in CI, a scheduled task, Claude
Ship's Code Review, a review on every push, or a merge by Claude), to get an independent
review whose settings live in the repository and whose failures are seen, accepting the
cost of a second review per change, a prompt on each push of fix commits, and a review
that runs only when someone runs it.

1. **An opt-in script runs the review.** The template ships a harness-owned
   `.claude/yotamake/pr-review.sh <pr> [--final]`, refreshed on every install so fixes
   reach every project. It is bash, with a few lines of Node for JSON. It makes two fresh
   `claude -p` runs, each with only the tools it needs: `/code-review <effort> --comment
   <pr>`, which posts line comments, and a fixed prompt whose text the script posts as one
   summary comment with `gh`. Comments show as the person whose `gh` login it is. It
   needs `gh` and `claude`, both signed in; the harness itself still needs only bash, git
   and Node. With no pin it does nothing and exits 0, so the file comes with every install
   and still meets R4.
2. **The model and effort are pinned in the project.** The `Pull request review:` line in
   `CLAUDE.md`, **Branching and releases**, names them (for example
   `claude-fable-5-2, high`), or says `none`, the default. `project.conf` copies it as
   `pr-review-model` and `pr-review-effort`, the way the hooks' other facts are copied
   (ADR-0007), and the script reads them there and passes both to every run. No skill, hook
   or reference names a model or an effort (R9).
3. **When it runs: at most two reviews per pull request.** The author session runs it once
   after opening the pull request, and once more with `--final` whenever it pushed a fix
   in answer to the first review, or disagreed with a finding. The summary comment carries
   a marker for its kind, and the script refuses a second first review and a second final
   one. A run that fails before its summary is posted may run again. Fixes made after the
   final review get no third review; that is the cap. A person can run it on any pull
   request.
4. **The author session runs it and answers.** The session that opened the pull request
   runs the script in the background and waits for it to end, so no pull request events
   are needed. It answers every finding with a fix or a reply on the finding's thread saying why
   not. It runs `scripts/check` and pushes the fixes only after the user's yes, since
   `git push` stays under `ask` (ADR-0012). It does not post or push through another command
   to avoid the prompt.
5. **The user merges.** Claude never merges (R1), approves or tags the pull request. After
   the fixes, or after the final review whatever its result, the session asks the user to
   merge. Once the user says it is merged, the session switches to the main
   branch, pulls, and asks before it deletes the local branch. It deletes only a merged
   branch, and never forces the delete; if git refuses, it says so.
6. **Fix commits carry `Review-skipped: pr-review`.** A commit that answers a finding of
   the pull request review carries this trailer in place of the in-session review, which
   already ran on the branch before the pull request was opened. It is an exception to the
   gate's review rule, recorded in [ADR-0014](./0014-commit-gate-and-pr-review-fixes.md),
   item 7, which supersedes ADR-0009. The gate already accepts any reason, so no gate code
   or `steps.json` row changes, and the check is still required. The gate's refusal message
   names the new reason beside the other two.
7. **It fails loudly (R6).** The script exits non-zero, and says why,
   when a run fails, returns no text to post, or used a model other than the pin, read from
   the run's `modelUsage`, which names every model that ran, subagents included. Then the
   summary is not posted.
8. **Trusted text only (R7).** The final review gets the threads and replies from the
   repository's owners, members, collaborators and bots only, passed in by the script, so
   text from anyone else never reaches the run. The runs get no tool that edits files, and
   are denied `git push`, `git commit`, `gh pr merge`, `gh pr review` and
   `gh pr close`. They keep `gh api`, which the code review posts its comments with, so
   a run could still reach any action the `gh` login may take; the broad review's prompt
   forbids posting, pushing, approving and merging.

### Alternatives considered

- **A workflow in CI** (built first, then dropped). It would review every pull request
  without anyone running it, but its live test failed in ways the action hid, it needs a
  secret, an App and a repository variable, and the review's failure looked like a pass.
- **A scheduled task with a GitHub trigger.** It can choose the model and effort, but the
  choice lives in one person's account, not in the repository, and other contributors
  cannot see or review it.
- **Claude Ship's Code Review.** The model and effort cannot be chosen.
- **A review on every push.** Each fix push would start a full review: more cost and more
  comments, and the loop need not end. A final review on request bounds it at two.
- **Claude merges once the review is clean.** The user chose to merge every pull request
  themselves (2026-12-19).
- **On by default.** R4 rules it out; the project opts in.
- **A gate step for the pull request review.** The gate cannot see GitHub, so it could not
  tell whether the review ran. The trailer keeps the skip in history without new gate code.

## Consequences

- **Positive:** each pull request gets an independent review whose model and effort the
  project chose and can see in its own repository. The session that wrote the change
  answers it while it still has the context. Every finding gets an answer on GitHub.
- **Negative / accepted trade-offs:**
  - Two reviews per change, the in-session one and the pull request one. Their cost is not
    yet measured; it is measured before either is trimmed.
  - Each push of fix commits prompts the user.
  - The commit gate trusts the trailer: it does not check that a `pr-review` commit only
    answers review findings. The final review covers the fixes answering the first
    review; fixes answering the final review are reviewed by no one.
  - A pull request with fixes costs a second paid review.
  - A pull request is reviewed only when someone runs the script: the author session, or a
    person. A pull request opened by hand gets no review on its own.
  - The script needs `gh` and `claude` where it runs, both signed in, and it runs with the
    pull request's code checked out, as the author session already has it. A person who
    runs it on someone else's pull request runs that code's `.claude/` settings and
    `CLAUDE.md` too.
  - The script rests on `claude` CLI behaviour the probe saw (version 2.1.353): the review
    skill posting with `--comment` from `claude -p`, and `modelUsage` in the JSON result.
    If that changes, the script fails loudly rather than passing.
- **Invariants this protects:** only the user merges (R1); the model and effort live in the
  project's `CLAUDE.md` and `project.conf`, never in the plugin; a failed review never
  looks like a pass (R6); at most two finished reviews
  per pull request; `git push` still prompts; the commit gate's logic and step table do not
  change.

## References

- `plugin/reference/integrate.md` (the pull request path)
- `plugin/template/.claude/yotamake/pr-review.sh` (the review), `plugin/install.sh`
  (harness-owned files), `scripts/test-install.sh` (its tests, with stub `gh` and `claude`)
- `plugin/reference/pr-review.md` (the author session's side)
- `plugin/hooks/steps.mjs` (the trailer test), `plugin/hooks/pre-bash-git.sh` (the refusal
  message)
- `plugin/template/.claude/settings.json` (the `ask` rule on `git push`)
- `plugin/reference/upgrades.md`
