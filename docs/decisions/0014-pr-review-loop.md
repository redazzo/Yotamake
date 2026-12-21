---
kind: decision
date: 2026-12-20
status: current
---

# ADR-0014: An opt-in workflow reviews each pull request, the author session answers it, and the user merges

- **Status:** Accepted (2026-12-20)
- **Rework, before release:** the live test of the workflow failed (2026-12-21), so the
  template no longer ships `review.yml`. A script will run the review instead; this ADR is
  rewritten for it before the merge
  ([spec](../../.sessions/spec-pr-review-script.md)). Until then, read the workflow parts
  below as replaced.
- **Date:** 2026-12-20
- **Work record:** [PR review loop](../records/2026/2026-12-19-pr-review-loop.md)
- **Builds on:** [ADR-0001](./0001-harness-owned-and-project-owned-files.md) (the workflow
  is a project-owned template file, copied once, with the skip file to leave it out);
  [ADR-0002](./0002-project-facts-in-named-claude-md-sections.md) (skills learn that the
  loop is on from a named `CLAUDE.md` section);
  [ADR-0015](./0015-commit-gate-and-pr-review-fixes.md), item 7 (the commit gate's skips:
  a `Review-skipped: pr-review` trailer waives the review, not the check);
  [ADR-0013](./0013-commit-gated-not-prompted.md) (`git push` stays under `ask`, and the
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

The harness already ships one workflow, `.github/workflows/check.yml`. It is project-owned:
the installer copies it only when it is missing and leaves it out when
`.claude/yotamake/skip` lists it. Its handling is the model for a second one.

The commit gate (ADR-0010, restated by ADR-0015) refuses a commit until `scripts/check` and
both review skills have run in the review window, and each commit starts a new window. So
every fix commit that answers a pull request review would need the in-session review again,
unless it carries a `Review-skipped:` trailer. The gate accepts any non-empty reason (`steps.mjs` tests
`/^Review-skipped:[ \t]*\S/m`); the reasons in use, `trivial` and `release bump`, are named
only in prose.

Some facts about the action are not confirmed by its docs: that it takes an effort flag,
that the review skill can post inline comments from it, which `author_association` a comment
from a cloud session's GitHub identity gets, and what one review costs. A spike on a scratch
repository settles them before the loop is released; the skills describe the loop
from the docs, with a fallback where a fact is open.

## Decision

In the context of a project that integrates through pull requests, facing a pull request
that no one reviews after it is opened, we decided for an opt-in workflow in CI that reviews
each pull request with a pinned model and effort, answered by the session that opened it
and merged by the user (and against a scheduled task, Claude Ship's Code Review, a review on
every push, or a merge by Claude), to get an independent review whose settings live in the
repository, accepting the cost of a second review per change and a prompt on each push of
fix commits.

1. **An opt-in workflow runs the review.** The template ships a project-owned
   `.github/workflows/review.yml`, handled as `check.yml` is: copied once, never
   overwritten, left out when the skip file lists it. It runs only when the repository
   variable `PR_REVIEW` is `on`, a switch nothing else uses, and ends green and posts
   nothing without its secret. A secret alone does not turn it on, since a repository may
   hold one with the same name for something else. So the file comes with every install,
   but the project opts in twice: by setting the variable and the secret, and by the line
   that turns on the skills' part. The skills follow the loop only when a line in a
   named `CLAUDE.md` section turns it on; it is off by default, and the
   local merge stays the default integration.
2. **The model and effort are pinned in that file.** They sit on one visible line of the
   project-owned workflow, as does the name of the secret, which may hold an API key or an
   OAuth token. No skill, hook or reference names a model, an effort or a vendor tool for
   watching a pull request, so the plugin stays generic. A project changes the pin by
   editing its own file.
3. **When it runs: at most two reviews per pull request.** The workflow reviews a pull
   request when it is opened or marked ready for review, not on each push, and skips
   drafts. It runs once more when an allowed person comments the trigger phrase (item 7).
   The author session asks for that final review whenever it pushed a fix in answer to
   the first review, or disagreed with a finding. The workflow runs one final review per
   pull request that finishes: a run that fails before its summary may run again. Fixes
   made after the final review get no third review; that is the cap.
4. **The author session answers.** The session that opened the pull request picks the
   review up when the environment delivers pull request events, or when the user says it
   is in. It answers every finding with a fix or a reply on the finding's thread saying why
   not. It runs `scripts/check` and pushes the fixes only after the user's yes, since
   `git push` stays under `ask` (ADR-0013). It does not post or push through another command
   to avoid the prompt.
5. **The user merges.** Claude never merges, approves or tags the pull request. After the
   fixes, or after the final review whatever its result, the session asks the user to
   merge. Once the user says it is merged, the session switches to the main branch, pulls,
   and asks before it deletes the local branch. It deletes only a merged branch, and never
   forces the delete; if git refuses, it says so.
6. **Fix commits carry `Review-skipped: pr-review`.** A commit that answers a finding of
   the pull request review carries this trailer in place of the in-session review, which
   already ran on the branch before the pull request was opened. It is an exception to the
   gate's review rule, recorded in [ADR-0015](./0015-commit-gate-and-pr-review-fixes.md),
   item 7, which supersedes ADR-0010. The gate already accepts any reason, so no gate code
   or `steps.json` row changes, and the check is still required. The gate's refusal message
   names the new reason beside the other two.
7. **Security.** The workflow:
   - runs on the `pull_request` event, never `pull_request_target`, and checks out the
     default branch, so the code and `.claude/` settings that run with the secret never come
     from the pull request. A pull request that edits the workflow file runs its own
     version, so a change to that file needs a person's review;
   - skips pull requests from forks, including, for a comment, a check that the pull request
     comes from the same repository before anything is checked out;
   - asks for read-only access to the repository contents and write access to pull request
     comments, and lets the reviewer run only the tools it lists, denying the rest. The
     token the action posts with may hold more rights; the spike checks them;
   - gives the final review only comments from owners, members, collaborators and bots, so
     text from anyone else never reaches a run that holds the secret;
   - accepts the trigger comment only from the repository's owners, members and
     collaborators; a comment from anyone else, or without the phrase, starts nothing.

### Alternatives considered

- **A scheduled task with a GitHub trigger.** It can choose the model and effort, but the
  choice lives in one person's account, not in the repository, and other contributors
  cannot see or review it.
- **Claude Ship's Code Review.** The model and effort cannot be chosen.
- **A review on every push.** Each fix push would start a full review: more cost and more
  comments, and the loop need not end. A final review on request bounds it at two.
- **Claude merges once the review is clean.** The user chose to merge every pull request
  themselves (2026-12-19).
- **On by default.** A workflow that calls a paid model should not start running because
  the harness was installed; the project opts in.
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
  - Pull requests from forks get no review.
  - The workflow brings a GitHub Action into the template. It runs only in CI and only once
    the project turns it on; nothing local depends on it, so the harness itself still needs only
    bash, git and Node.
  - The loop's text rests on facts the spike settles. What the spike disproves changes the
    workflow and the skill text, not this decision.
- **Invariants this protects:** only the user merges; the model and effort live in the
  project-owned workflow, never in the plugin; the code checked out with the secret never comes
  from the pull request; at most two finished reviews per pull request; `git push` still prompts; the commit gate's
  logic and step table do not change.

## References

- `plugin/reference/integrate.md` (the pull request path)
- `plugin/template/.github/workflows/check.yml`, `plugin/install.sh` (project-owned files,
  the skip file)
- `plugin/hooks/steps.mjs` (the trailer test), `plugin/hooks/pre-bash-git.sh` (the refusal
  message)
- `plugin/template/.claude/settings.json` (the `ask` rule on `git push`)
- `plugin/reference/upgrades.md`
