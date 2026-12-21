# Pull request review

`integrate.md` sends you here after you open a pull request, when the `Pull request review`
line in CLAUDE.md, **Branching and releases**, says `review workflow`. The project's
`.github/workflows/review.yml` reviews the pull request once it is opened or marked ready
for review. You opened it, so you answer that review. The user merges.

Never merge, approve or close the pull request, and never mark it ready for review.

## Say what comes next

Do not finish at the pull request link. Tell the user the link, that the workflow will post
a review on it, and how you will pick the review up:

- If the environment can deliver pull request events to this session, ask it to deliver
  this pull request's comments and reviews, and wait for them.
- Otherwise, ask the user to tell you when the review is in.

Then end your turn. Do not poll in a loop. A draft pull request gets no review until it is
marked ready.

## Read the review

When an event arrives, or the user says the review is in, read it: one inline comment per
finding, on the line it is about, and one summary comment that says how many findings there
are. Use the GitHub tools the environment provides, or `gh pr view <number> --comments` and
`gh api repos/<owner>/<repo>/pulls/<number>/comments`. Events may come one comment at a
time: wait for the summary before you answer. If it says there are none, go on to "Merge,
or one final review".

If no review comes, the workflow may have ended without one: the pull request's checks show
its `review` run and why. The header of `review.yml` names what the workflow needs. A run
that stops because a bot account opened the pull request or posted the comment needs that
bot named in the workflow, as its note on `allowed_bots` says. Tell the user what is missing;
never set a secret, a variable or a repository setting yourself.

## Answer every finding

Each finding gets a fix or a reply on its thread saying why not:

- **Fix it**, keeping to what the finding asks. Every pushed fix gets the final review
  (below).
- **Do not fix it** when you judge it wrong, or when it lies outside this pull request's
  concern. A real problem outside the concern is also a finding not acted on: write it
  where `findings-not-acted-on.md`, beside this file, says, in this branch.

Then run `scripts/check` (`simple-session`, "Run the checks"). The in-session review does
not run again: these commits answer the pull request review, and the in-session review
already ran on the branch before it was opened. Report the fixes and the replies you will
post, and ask whether to commit and push.

## On yes: commit, push, reply

Stage the files by name and commit, as `integrate.md` says. End each commit message with
the trailer line `Review-skipped: pr-review`, then any attribution lines the environment
asks for. The commit gate accepts the trailer in place of the in-session review; it still
needs the check. No second version bump: the pull request already has its bump, if the
project has one. With no fix to commit, go straight to the replies.

Push with `git push`. Claude Code asks first; that is expected.

Then reply on each finding's thread: for a fix, what changed and the commit's short hash;
otherwise, why not, in a sentence or two. Use the GitHub tools the environment provides, or
`gh api`. If the one you use asks first, let it ask; do not switch to another command to
avoid the prompt. Leave resolving the threads to the user.

## Merge, or one final review

Ask the user to merge only when the review had no findings, or you pushed no fix and agreed
with every finding you did not fix. Otherwise ask for one final review: post a comment on
the pull request whose first line is exactly `/final-review`, and wait for it as in "Say
what comes next". The workflow takes it only from the repository's owners, members and
collaborators, and runs one final review per pull request (one that fails before its
summary may run again). If no review starts, your comment
may not count as one of theirs: ask the user to post `/final-review` themselves. If you
cannot post comments, ask the user to post it.

When the final review is in, answer it as above, from "Read the review" on. Then ask the
user to merge, whatever its result; say what is still open, if anything, and that fixes
made for the final review are not reviewed again. Never ask for a second final review.

## After the merge

When the user says the pull request is merged:

```bash
git switch <main-branch>
git pull --ff-only
```

Then ask before you delete the local branch, and on yes run `git branch -d <branch>`. If git
refuses because it does not see the branch as merged (as after a squash merge), say so and
leave the branch; never force the delete. Leave the remote branch to the user or the
repository's settings: deleting it is a push. Tags and releases are the user's.

## Without GitHub access

If you cannot read the pull request (no tool, no access), ask the user to paste the review's
findings, and answer them as above. If you cannot post replies, give them to the user as a
list, one per finding, to post.
