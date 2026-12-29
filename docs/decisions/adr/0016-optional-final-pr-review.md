---
kind: decision
date: 2026-12-24
status: superseded
---

# ADR-0016: An opt-in script reviews each pull request, the author session answers it, and the user decides on a final review and merges

- **Status:** Superseded by [ADR-0018](./0018-one-approval-to-a-pull-request.md) (2026-12-25). Was Accepted (2026-12-24)
- **Date:** 2026-12-24
- **Work record:** none; the context is below. The loop itself:
  [PR review loop](../../records/2026/2026-12-19-pr-review-loop.md)
- **Supersedes:** [ADR-0013](./0013-pr-review-loop.md). This ADR restates
  the review loop as it stands and changes one rule: the user decides whether the final
  review runs (item 3). Item 8 also says more exactly what the script keeps out.
- **Amends:** [ADR-0014](./0014-commit-gate-and-pr-review-fixes.md), item 7: a fix answering
  the first review is followed by the final review only when the user chooses it. The
  `pr-review` trailer and the gate do not change. Also
  [ADR-0007](./0007-facts-hooks-read-in-project-conf.md) items 1 and 4, as ADR-0013 did:
  `project.conf` also holds `pr-review-model` and `pr-review-effort`, read by a harness-owned
  script rather than a hook, and `pr-review.sh` reads them with its own copy of the reader's
  `awk`, since it runs without the plugin.
- **Builds on:** [ADR-0001](./0001-harness-owned-and-project-owned-files.md) (the script is a
  harness-owned template file, refreshed on every install);
  [ADR-0002](./0002-project-facts-in-named-claude-md-sections.md) (skills learn that the loop
  is on from a named `CLAUDE.md` section);
  [ADR-0012](./0012-commit-gated-not-prompted.md) (`git push` stays under `ask`, and the
  `ask` rules are not worked around).

## Context

ADR-0013 set up the review loop: a script reviews a pull request with the model and effort the
project pins, the session that opened it answers, and the user merges. Its Context says why it
is a script and not a workflow in CI. All of that has held.

One rule did not. ADR-0013 ran a second, final review of the whole pull request whenever the
session had pushed a fix or disagreed with a finding. On the first real pull request, #5
(2026-12-23, about 2,200 added lines), the first review cost $13.42. Its fixes were 94 lines,
most of them docs and tests, and a final review would probably have cost about the same. The
user skipped it. Whether a final review is worth its price depends on the fixes, and a fixed
rule cannot weigh that.

This decision serves [R1](../../reference/requirements.md) (the user merges),
[R4](../../reference/requirements.md) (no paid run without the project's choice),
[R6](../../reference/requirements.md) (a review that did not run is seen),
[R7](../../reference/requirements.md) (no outsiders' comments) and
[R9](../../reference/requirements.md) (any stack).

## Decision

In the context of a project that integrates through pull requests, facing a pull request
that no one reviews after it is opened, we decided for an opt-in script that reviews
each pull request with a pinned model and effort, run and answered by the session that
opened it, with a final review when the user chooses one, and merged by the user (and
against the alternatives below), to get an independent review whose settings live in the
repository, whose failures are seen and whose cost fits the change, accepting that fixes may
merge with no second review, a prompt on each push of fix commits, and a review that runs
only when someone runs it.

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
3. **When it runs: once, and once more if the user says so.** The author session runs it once
   after opening the pull request. When it then pushed a fix, or disagreed with a finding, it
   rates its answer, recommends running or skipping the final review with its likely cost,
   and asks. The user decides; the session
   never runs or skips it by itself. A skip is written on the pull request with its reason.
   `pr-review.md` holds the criteria (at first complexity, size and testing) and what to
   recommend, which may be tuned without a new ADR. The final review is the script with `--final`, and reads the whole pull request. The
   summary comment carries a marker for its kind, and the script refuses a second first
   review and a second final one. A run that fails before its summary is posted may run
   again. Fixes made after the final review get no third review; that is the cap. A person
   can run it on any pull request.
4. **The author session runs it and answers.** The session that opened the pull request
   runs the script in the background and waits for it to end, so no pull request events
   are needed. It answers every finding with a fix or a reply on the finding's thread saying why
   not. It runs `scripts/check` and pushes the fixes only after the user's yes, since
   `git push` stays under `ask` (ADR-0012). It does not post or push through another command
   to avoid the prompt.
5. **The user merges.** Claude never merges (R1), approves or tags the pull request. After
   the first review is answered and any final review is settled, whatever its result, the
   session asks the user to merge. Once the user says it is merged, the session switches to the main
   branch, pulls, and asks before it deletes the local branch. It deletes only a merged
   branch, and never forces the delete; if git refuses, it says so.
6. **Fix commits carry `Review-skipped: pr-review`.** A commit that answers a finding of
   the pull request review carries this trailer in place of the in-session review, which
   already ran on the branch before the pull request was opened. It is an exception to the
   gate's review rule, recorded in [ADR-0014](./0014-commit-gate-and-pr-review-fixes.md),
   item 7. It holds whether or not a final review follows, and the check is still required.
7. **It fails loudly (R6).** The script exits non-zero, and says why,
   when a run fails, returns no text to post, or used a model other than the pin, read from
   the run's `modelUsage`, which names every model that ran, subagents included. Then the
   summary is not posted.
8. **Trusted text only (R7).** The script hands the final review the threads and replies from
   the repository's owners, members, collaborators and bots only. The runs get no tool that edits files, and
   are denied `git push`, `git commit`, `gh pr merge`, `gh pr review` and
   `gh pr close`. They keep `gh api`, which the code review posts its comments with, so
   a run could still fetch other people's comments (the open part of R7) and reach any action
   the `gh` login may take; the broad review's prompt forbids posting, pushing, approving and
   merging.

### Alternatives considered

- **A workflow in CI** (built first, then dropped). It would review every pull request
  without anyone running it, but its live test failed in ways the action hid, it needs a
  secret, an App and a repository variable, and the review's failure looked like a pass.
- **A scheduled task with a GitHub trigger.** It can choose the model and effort, but the
  choice lives in one person's account, not in the repository, and other contributors
  cannot see or review it.
- **Claude Ship's Code Review.** The model and effort cannot be chosen.
- **A final review after every pushed fix** (ADR-0013's rule). It costs about as much as the
  first review however small the fixes are.
- **No final review at all.** Fixes that change logic or security would then merge with no
  second look, even when the user wants one.
- **The session decides alone.** It would judge its own fixes and spend, or save, the user's
  money unasked.
- **A final review that reads only the fixes.** It would cost less, but needs a new mode in the
  script and a paid live run to prove it. Left in the backlog until the costs are known.
- **A review on every push.** Each fix push would start a full review: more cost and more
  comments, and the loop need not end. One final review at most bounds it at two.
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
    answers review findings. Fixes answering the first review are reviewed only when the
    user chooses the final review; fixes answering the final review are reviewed by no one.
  - The session rates its own fixes, so it may rate them too kindly. The ratings are
    written out for the user to judge, and a skip can be undone: the script still accepts
    `--final` until the pull request is closed.
  - A final review costs about as much as the first, and one more question is asked.
  - A pull request is reviewed only when someone runs the script: the author session, or a
    person. A pull request opened by hand gets no review on its own.
  - The script needs `gh` and `claude` where it runs, both signed in, and it runs with the
    pull request's code checked out, as the author session already has it. A person who
    runs it on someone else's pull request runs that code's `.claude/` settings and
    `CLAUDE.md` too.
  - The script rests on `claude` CLI behaviour a probe saw (version 2.1.353; ADR-0013,
    Context): the review skill posting with `--comment` from `claude -p`, and `modelUsage` in
    the JSON result. If that changes, the script fails loudly rather than passing.
- **Invariants this protects:** only the user merges (R1); the model and effort live in the
  project's `CLAUDE.md` and `project.conf`, never in the plugin; a failed review never
  looks like a pass (R6); no final review runs or is skipped without the user's word, and a
  skip is written on the pull request; at most two finished reviews per pull request; `git push` still
  prompts; the commit gate's logic and step table do not change.

## References

- `plugin/reference/integrate.md` (the pull request path)
- `plugin/template/.claude/yotamake/pr-review.sh` (the review), `plugin/install.sh`
  (harness-owned files), `scripts/test-install.sh` (its tests, with stub `gh` and `claude`)
- `plugin/reference/pr-review.md` (the author session's side)
- `plugin/hooks/steps.mjs` (the trailer test), `plugin/hooks/pre-bash-git.sh` (the refusal
  message)
- `plugin/template/.claude/settings.json` (the `ask` rule on `git push`)
- `plugin/reference/upgrades.md`
- [Measure the cost of two reviews per change](../../backlog.md#measure-the-cost-of-two-reviews-per-change)
  (the figures from #5)
