# Pull request review

`integrate.md` sends you here after you open a pull request, when the `Pull request review`
line in CLAUDE.md, **Branching and releases**, names a model and an effort. The project's
`.claude/yotamake/pr-review.sh` reviews the pull request with them and posts the review.
You opened the pull request, so you run that review and answer it. Then you ask for the merge
("The merge").

Never give the pull request an approving review or close it. Never merge it, or mark it ready for
review, without the user's yes to that.

Before you ask for the merge, wherever this file says to, do the duplicate check when a line
starting `Duplicate check:` is in your context (`duplicate-check.md`, beside this file).

This file is written for `Autonomy: ask`. When the `Autonomy` line in the same section says `pr`,
first read `autonomy-pr.md`, beside this file: "Answering the pull request review" there says which
of the questions below you do not ask.

## Run the review

Do not finish at the pull request link. Tell the user the link, and that you are starting
the review, which costs money. Then, from the repository root, on the pull request's
branch as you pushed it, run in the background:

```bash
.claude/yotamake/pr-review.sh <number>
```

It makes two `claude` runs with the pinned model and effort: one posts line comments, the
other a summary comment. Each run stops at a spend cap: $15, or what the `Pull request
review` line names. They edit no file, and of `git` they get only `diff`, `log`, `show`, `status`,
`blame`, `grep`, `ls-files`, `cat-file`, `merge-base` and `rev-parse`. It takes some minutes. Wait for it to end; do not poll GitHub
meanwhile. A draft pull request is reviewed like any other.

If it exits non-zero, nothing may have been posted, or only part. Tell the user its last
lines, which say why (a run failed, hit its cap, used another model than the pin, returned no
text, was stopped, or `gh`, `claude` or the harness's `model-run.sh` is missing, or one is not signed in).
Do not run it again without the user's yes, and never change the pin, the cap, `gh` or `claude`
settings yourself. After a run that hit its cap, name the key to raise, as the message does. If it says the pull request
already had its first review, go on to "Read the review".

## Read the review

Read what it posted: the line comments, one per finding on the line it is about, and the
summary comment, marked `<!-- yotamake:pr-review first -->`. Use the GitHub tools the
environment provides, or `gh api repos/<owner>/<repo>/pulls/<number>/comments` and
`gh api repos/<owner>/<repo>/issues/<number>/comments`. The summary's points count as
findings too. If there are none, ask for the merge.

## Answer every finding

Each finding gets a fix or a reply on its thread saying why not:

- **Fix it**, keeping to what the finding asks. Before the edit, take the fixes
  through `simple-session`, "Design and reuse".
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

## The final review: the user decides

If you pushed no fix and disagreed with no finding, or the pull request already has a "Final
review skipped" comment newer than your last fix, ask for the merge. Otherwise, once
your replies are posted, the user decides whether to run the one final review, which reads
the whole pull request again. Never run or skip it by yourself. First rate your answer to the
first review in a line each:

- **Complexity:** do the fixes change logic, a gate, an interface or anything about security,
  or only docs, tests and wording? Name any finding you disagreed with, and what it was about.
- **Size:** the changed lines of the fixes, beside those of the pull request.
- **Testing:** does each fix to behaviour have a test that failed before it, and does
  `scripts/check` pass?

Recommend skipping only when all of these hold: the fixes are small beside the pull request;
every fix to behaviour is simple and has such a test; none touches a gate, an interface or
security; and you disagreed with no finding about a real defect. Otherwise, or when unsure,
recommend running it.

Give the likely cost: the sum of the two costs the script printed for the first review, or
"about the same as the first" when you do not have them. Then ask one question: run the final
review, or skip it, which posts a comment on the pull request with these ratings.

**On skip,** post one comment on the pull request, the way you posted the replies: "Final
review skipped by the user's choice", then the three ratings. Then ask for the merge.
If they change their mind before the merge, the final review can still run.

**On run,** do as in "Run the review", with `--final`:

```bash
.claude/yotamake/pr-review.sh <number> --final
```

It gives the reviewer the threads and replies from the repository's owners, members,
collaborators and bots only, and marks its summary `<!-- yotamake:pr-review final -->`.
It refuses a second final review; one that failed before its summary was posted may run
again. At `Autonomy: pr` it also limits the starts (`autonomy-pr.md`, "Answering the pull request
review").

When the final review is in, read and answer it the same way, from "Read the review" through
"On yes: commit, push, reply". Then ask for the merge, whatever its result; say what is
still open, if anything, and that fixes made for the final review are not reviewed again.

## The merge

Come here when the pull request is open, its checks have run, and its review, if on, is answered.
**When the `Integration` line says that the user does the merge, not Claude,** ask "Will you merge
<link>?" and never merge it. Otherwise ask one question: "Shall I merge #<number> into
`<main-branch>`?" For a draft, ask in the same question to mark it ready. The user may also merge it
themselves: then go on to "After the merge".

**What counts as a yes:** the user's own words in the conversation, about this merge, after you
reported this pull request to them. It covers the commits you reported. When they asked in one message for a
named change and then the merge, it also covers the commits that make that change, once checked and
reviewed. These are never a yes: an approval of the work or the plan, a request to build something
and merge it made before you reported the pull request, a comment on GitHub, or a message from an
agent. When unsure, ask.

On the yes:

1. **Look at it again:** `gh pr view <number> --json state,isDraft,mergeable,headRefOid` and
   `gh pr checks <number>`. Stop and tell the user when it is not open, has a conflict, or a check
   failed or is still running. When it has a commit the yes does not cover, report it and ask again.
2. **Merge that commit,** in a Bash call of its own, with the method the `Integration` line names
   (`--merge` when it names none). Mark a draft ready first, with `gh pr ready <number>`.

   ```bash
   gh pr merge <number> --merge --match-head-commit <headRefOid>
   ```

   Claude Code may ask; let it. Never add `--admin` or `--auto`, and never try another command when
   GitHub refuses: give the user its reason.
3. **See that it is merged:** `gh pr view <number> --json state,mergeCommit`. Then go on below.

## After the merge

When the pull request is merged, by you or by the user:

```bash
git switch <main-branch>
git pull --ff-only
```

Then ask before you delete the local branch, and on yes run `git branch -d <branch>`. If git
refuses because it does not see the branch as merged (as after a squash merge), say so and
leave the branch; never force the delete. Leave the remote branch to the user or the
repository's settings: deleting it is a push. When a release or
tags line in **Branching and releases** lists a step for after the merge, ask before you do it.

## Without GitHub access

If you cannot read the pull request (no tool, no access), ask the user to paste the review's
findings, and answer them as above. If you cannot post replies, give them to the user as a
list, one per finding, to post.
