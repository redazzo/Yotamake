# Spec — PR review loop

Agreed 2026-12-20. What must be true when this work is
done. One page at most.

## Problem

A project that works through pull requests gets no independent review from the harness: the
session opens the pull request and stops. The user wants each new pull request reviewed by a
pinned model at high effort, answered by the session that opened it, and merged by the user.

## Scope

- A project-owned workflow, `.github/workflows/review.yml`, shipped by the template: it
  reviews a pull request when it is opened and once more when asked by a comment.
- The pull request path of a session: wait for the review, answer every finding, then ask
  the user to merge or ask for one final review; clean up after the merge.
- A `Review-skipped:` reason for fix commits that answer the review.
- The installer, upgrade entry, ADR, docs and site pages that go with these.

## Not in scope

- Merging, approving or tagging by Claude. The user merges.
- Changing this repository's own integration (local merge). A backlog entry covers it.
- Changing the in-session review. Both reviews stay.
- A review on every push, or of pull requests from forks.
- An eval case for the loop: the eval sandbox has no GitHub.

## States

`opened → reviewed → answered → (merge asked | final review asked → final reviewed → merge
asked) → merged → cleaned up`. Not allowed: a second final review asked by the session, and
any move to `merged` made by the session.

## Acceptance criteria

Tasks, tests and the report cite the IDs. "Spike" means a manual step on a scratch
repository: no command here can see GitHub or the secret.

- **A1** — When `install.sh` runs on a repository with no `.github/workflows/review.yml`,
  it copies the file and prints a next step that names the secret. _Check:_ a new case in
  `scripts/test-install.sh`. _Now:_ no such file or message.
- **A2** — When the repository has changed `review.yml`, or lists it in
  `.claude/yotamake/skip`, a refresh leaves it as it is, or does not copy it. _Check:_ the
  same test case.
- **A3** — When a pull request from a branch of the same repository is opened or marked
  ready, and the secret is set, the workflow posts a review made with the model and effort
  named in the file. _Check:_ spike; the run log shows the model and effort.
- **A4** — If the secret is not set, the pull request is a draft, or it comes from a fork,
  the workflow ends green and posts nothing. _Check:_ spike for no secret and draft; a read
  of the `if:` conditions for forks.
- **A5** — When an owner, member or collaborator posts the trigger phrase on a pull request,
  the workflow runs one more review. A comment without the phrase, or from anyone else,
  starts none. _Check:_ spike.
- **A6** — When a session opens a pull request in a project whose `CLAUDE.md` turns the
  loop on, it does not finish at the link: it says a review is coming and how it will pick
  it up. With the loop off, the path is as it is today. _Check:_ manual, on the spike
  repository; no paid eval can run it.
- **A7** — When the review is in, the session answers every finding: a fix, or a reply on
  the thread saying why not. It runs `scripts/check`, and pushes only after the user's yes.
  _Check:_ manual, on the spike repository.
- **A8** — When a fix commit answers the review, the commit gate lets it through with
  `Review-skipped: pr-review`, and the gate's refusal message names that reason. _Check:_ a
  new case in `scripts/test-hooks.sh`. _Now:_ the gate accepts it; the message names only
  `trivial` and the release bump.
- **A9** — After its fixes, the session asks the user to merge, or asks for one final
  review when a fix went beyond its finding or it disagreed with one. After a final review
  it asks the user to merge, whatever the result. It never merges. _Check:_ manual.
- **A10** — When the user says the pull request is merged, the session switches to the main
  branch, pulls, and deletes the local branch with `git branch -d`. If that refuses, it
  says so and does not force it. _Check:_ manual.

## Terms

- **Review loop:** the steps between opening a pull request and its merge: the workflow's
  review, the author's answer, and at most one final review. _Avoid:_ "PR bot", "auto-merge".
- **Author session:** the Claude session that opened the pull request. _Avoid:_ "poster".
