# At `Autonomy: pr`: one approval to a pull request

Read this when the `Autonomy` line in CLAUDE.md, **Branching and releases**, says `pr`. The skills
are written for `ask`, where the user says yes before each commit and push. This file holds all
that changes at `pr`; everything it does not name stays the same. DDR-0011 has the reasons.

In short: the user's one approval carries the work to a pull request that is checked, reviewed and
answered. Then you ask for one thing, the merge (`pr-review.md`, "The merge").

## When it counts

Only when the work ends in a pull request: the `Integration` line says to open one, or the
environment assigns the branch. Otherwise act as at `ask`, record no approval, and say so once in
the report. The same holds:

- in a parallel session's worktree (`parallel-sessions.md`);
- when `push-guard.sh approve` refuses, or is not there. Give the user its reason.

## The approval

- **For an effort,** it is the user's yes to S0's plan.
- **For a single-session change,** it is the user's request, or their yes to a spec. Propose no
  plan first. Ask before you start only when the request is ambiguous in a way that changes what
  you build, or on a design conflict (`simple-session`, "Design and reuse").
- **For an effort they step through,** it is their request to start each session, for that session.

**What the user says wins.** After "do not push", "show me first" or "do not commit", stop where
they said and ask, as at `ask`. If they rule out the push, record no approval, or revoke it.

**When you cut a branch and record no approval for it,** for this or any other reason, first run
`.claude/yotamake/push-guard.sh revoke <branch>`: an old approval of the same name may be there.

**It covers,** for this work's branch: its commits, checkpoints and version bump; the push; opening
its pull request, also where the environment opens one only when asked; the evaluator and the pull
request review, when the project has them on; and committing, pushing and posting the answers to
that review.

**It never covers** the main branch, a merge, a tag, a release, a deploy, a force push, deleting a
branch, a rebase, a hard reset, or another branch. Each of those still needs its own yes.

**Record it** as soon as the branch is cut, or at once on an assigned branch:

```bash
.claude/yotamake/push-guard.sh approve <branch>
```

The push guard, a hook, then lets a plain push of that branch go ahead, and asks about every other
push. The record is in this worktree's git directory. In a new container, record it again, from the
row in `decisions.md`.

**Push in a Bash call of its own,** with nothing else in it:

```bash
git push -u origin <branch>
```

If the guard asks, its reason says what is wrong with the command or the branch. Never look for
another command that avoids the question.

## What still stops the work before the push

- one of the four things in `autopilot.md`, "Stop the run", in a single session too;
- a design conflict the review found and you cannot fix;
- work the evaluator has not passed (`evaluate.md`, "What it means for the rest");
- a `scripts/check` that you cannot get to pass.

Then push nothing. Give the full report that `ask` has, with the reason first, and ask. Commit
nothing more before the answer, but for the folder's updates after the last evaluation
(`evaluate.md`, "Evaluate, fix, evaluate"). On a yes to go on as it is, the pull request's text names the
problem too.

## A single session

Follow `simple-session`, with these changes:

1. **Branch.** Record the approval.
2. **Checks.** With a spec, and the evaluator on, evaluate once `scripts/check` passes:
   1. Note the commit the work started from (`git rev-parse HEAD`).
   2. Save the work as a checkpoint: stage its files by name, and commit with a last paragraph that
      holds `Review-skipped: checkpoint`, then any attribution lines.
   3. Follow `evaluate.md`. Each round of fixes is another checkpoint.
   4. `git reset --soft <that commit>`. The work is uncommitted again, which the review needs.

   In an effort they step through, evaluate only in its last session, with every criterion.
3. **Review,** and `scripts/check` again if it changed a file.
4. **Do not stop to report.** Commit, bump and push as `integrate.md` says, and open the pull
   request. Delete a committed spec file, in a commit of its own, before the push; a
   git-ignored one stays until the merge.
5. **Answer the review** (below), when the project has it on.
6. **Report and ask for the merge.** Do `simple-session`, "Stop and report", now, its duplicate check
   first, with the pull request's link in place of the commit message.

A change the user asks for after that is approved by their asking, while the pull request is open:
make it on the branch, check and review it, commit, and push.

## An effort

**S0's last message** (`multi-session`, "Starting a new effort") tells the user, in place of what it
says there about commits, pushes and the question at the end:

- **What the one approval covers,** all of "The approval" above: "Your yes covers, for `<branch>`:
  every commit, with the checkpoints and the version bump; pushing it; opening its pull request;
  running the evaluator and the pull request review, if the project has them on; and committing,
  pushing and posting the answers to that review. I will not ask again before the merge, unless
  something stops the work. It never covers the main branch, a merge, a tag, a release, a deploy, a
  force push, deleting a branch, a rebase, a hard reset, or another branch. Each of those still needs
  its own yes."
- **What others see before they do:** the code, the pull request's text and the answers to the
  review are visible to everyone who can see the repository before the user has looked at them. A
  pull request can be closed, but not unseen.
- **The largest cost of the paid runs,** as one sum from the project's caps, leaving out what is
  off: three evaluator runs, plus six review runs (at most three reviews of two runs each). With
  the default caps of $5 and $15 that is $15 + $90 = $105. Multiply it by the number of pull
  requests: each phase has one, and parked sessions that run later get another. A run can end a
  little over its cap, and the building itself has no cap.

If they step through instead, each session ends in its own pull request, or in a push on an
assigned branch, and the cost is for each pull request.

**On approval,** add the branch to the `decisions.md` row: "Approved <yyyy-mm-dd>, up to a reviewed
pull request, branch `<branch>`". Record the approval once the mother branch is checked out.

**During the run,** follow `autopilot.md`. In the committed setup, the approval is the yes for each
session's push. Open no draft pull request early.

**The end of the run.** Do "The end" of `autopilot.md` up to its report step. Then, unless something
above stops the work, do not write the report or ask its question yet:

1. **Write the pull request's text** (below) in a file outside the repository, while the folder is
   there to read.
2. **Commit.** Local: the effort as one commit, then the bump. The folder stays until the merge.
   Committed: delete the folder in a commit of its own, unless a session is parked, then the bump.
3. **Mark it.** Run `stop "landed"`. If there is a folder, write in `log.md`: the work is
   committed, and the pull request is not open yet. In the committed setup, do both before the
   bump, so that the log is in a commit.
4. **Push, and open the pull request.** Write its link in `log.md`; in the committed setup, only
   with a later commit. If the branch has an open pull request already, update its text.
5. **Answer the review** (below), when the project has it on.
6. **Report.** First the duplicate check, as the report step of "The end" says. The run is already
   stopped, so do not `stop` it again. Fill in `report.md` as that step says, with the pull request's
   link, and notify the user. If the folder is gone, give the report in the chat only. Parked sessions
   and their questions come first. Ask for one thing, the merge, as `pr-review.md`,
   "The merge", says. Proposed decision records and new requirements stay proposed until the user
   confirms them. Take their answer into the branch before the merge: for a record as `write-doc`,
   "Write it", says; a refused requirement comes out. Commit and push that like any change they ask for.

- **No session finished:** there is no pull request. Report what is parked, and ask only for those
  answers.
- **Parked sessions later:** when the user has answered, and the pull request is merged, follow
  "The parked sessions, later" in `autopilot.md`. Tell the user that it ends in a second pull
  request; with their answers, that is the approval for its branch. Record it.
- **Phases.** Without "run all phases", the run ends after each phase, as above. With it, the
  approval covers a branch and a pull request for each phase. Do all of the above but the report for
  a phase, then cut the next phase's branch from its branch, add it to the `decisions.md` row, record
  the approval, and `start` the next run there.
  Open that pull request against the branch before it (`gh pr create --base <that branch>`), and
  use that branch, not the main one, in the design read. Report once, after the last phase, with the
  links in the order to merge them. After each merge, if GitHub has not done so, point the next
  pull request at the main branch.
- **Cut off after "landed":** `git log` and `log.md` show which of these steps is next. Go on there.
  Do not start the parked sessions before the merge.
- **Turned off partway:** follow `autopilot.md`, with its question.

## The pull request's text

What `integrate.md` lists, and also:

- first, each criterion that did not pass or could not be checked, and what the user should do;
- the evaluator's last result for every criterion, or that it did not run, and why;
- the assumed decisions, each with what it costs if wrong;
- the sessions still parked, by name.

Others read it: no secrets, no quotes from the conversation, and nothing the user marked private.

## Answering the pull request review

Follow `pr-review.md`, with these changes:

- **A failed review.** Run the same command once more without asking, at most once for each pull
  request, first and final review together. If it fails again, ask. A message that the first review
  was already done is not a failure.
- **Three starts.** The script notes each start in `yotamake-pr-reviews`, in the git directory all
  worktrees share, and refuses a fourth for one pull request: a first review, one repeat and a final one. Then ask, and only after the user's yes
  add `--again`, which allows one more. A start refused before its first model run does not count. A new container starts the count again, so there count the
  starts in `log.md` or on the pull request first.
- **Fixes and answers.** Once `scripts/check` passes, commit, push and post the answers without
  asking.
- **The final review is yours to decide,** by the same ratings. Skip it only when every condition
  there for skipping holds; otherwise, or when unsure, run it. Either way, first post one comment
  with the three ratings and your choice. A skip starts "Final review skipped by the session"; the
  other starts "Final review to follow, decided by the session".

## After the merge

When the pull request is merged, by you or by the user:

```bash
git switch <main-branch>
git pull --ff-only
.claude/yotamake/push-guard.sh revoke <branch>
```

Then ask once, for all of it: may you delete the local branch and, in the local setup, the working
folder or the spec file? The folder stays while a session is parked. Delete the branch as
`pr-review.md`, "After the merge", says.

If the pull request is closed without a merge, or the user takes the approval back, only revoke it.
