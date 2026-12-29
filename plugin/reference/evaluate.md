# Evaluating the work against its spec

`autopilot.md` sends you here at the end of a run, and `autonomy-pr.md` for a single session.
`.claude/yotamake/evaluate.sh` starts a fresh run that did not write the change and tries each
acceptance criterion in a throwaway clone (ADR-0022). It costs money.

**It runs only when** the `Evaluator` line in CLAUDE.md, **Branching and releases**, names a model
and an effort, and the work has a spec with criteria. Otherwise skip this, and say in the report
that the evaluator did not run, and why.

## Run it

It reads committed work only, so save the work first: a checkpoint, or in the committed setup the
last session's commit. The tree must be clean, new files included. Then, from the repository root,
in the background, since it can take many minutes:

```bash
.claude/yotamake/evaluate.sh <spec>
```

Add `--only A2,A5` when some criteria are not for this run: with parked sessions, or in one phase
of several, name only those the finished sessions deliver. The report names the rest. Change
nothing in the tree until it ends, and read its exit code:

| Exit | Meaning | What you do |
|---|---|---|
| 0 | Every criterion asked for passed | Go on |
| 1 | No verdict | If it says that nothing ran, put right what it names and start it again. If it says `no verdict`, a round is used: run it once more |
| 2 | Wrong usage, or an ID the spec does not have | Correct the command |
| 3 | Off: no model is named | Go on; the report says so |
| 4 | At least one `fail` or `could-not-check` | Go through the loop below |
| 5 | The three rounds are used; nothing ran | It has not passed (below) |

A round is one run that started, a failed one too. A spec has three rounds on one branch. The
script counts them in `yotamake-evaluation.json` in this worktree's git directory, which keeps each
round's commit, model, cost and results. When it cannot read that file, nothing runs. In a new
container, count the rounds in `log.md` first: with three there, start no more.

## Where it works, and what it may do

The script clones the repository into a temporary folder, detached at HEAD and with no remote, and
deletes the clone at the end. The clone has its own refs, stash, settings and gate log, so git there
touches nothing here. Its main branch is the commit where this branch began, so `scripts/check` finds
its base.

- **It gets** the text of the spec, the criteria to judge, that commit, and the path of this checkout,
  only to copy what `Worktree setup` names. It never gets the plan, the log or your report: in the
  committed setup, the script deletes these from the clone.
- **It finds** how to run the project under **Commands** in CLAUDE.md. `project.conf` has no key for it.
- **It may** read files, and run what auto mode allows, one Bash command at a time. No flag skips
  permissions. Where auto mode is not available, commands are denied and the result is
  `could-not-check`.
- **It may not** use `Edit`, `Write`, `NotebookEdit`, `Agent`, `Skill`, `git push` or `gh`, and gets none
  of the user's MCP servers.
- **It runs the project's code on this machine.** The clone protects git's state. Only its
  instructions and auto mode keep it from changing the rest of the disk.

## Evaluate, fix, evaluate

1. **Fix each `fail`.** Take the fixes through `simple-session`, "Design and reuse". When you are
   sure the verdict is wrong, do not argue with it: write a test that shows the behaviour, or leave
   it as a fail for the user. Never change a criterion to make it pass.
2. **Try a `could-not-check` again only when you can supply what was missing,** such as a line
   under **Commands** in CLAUDE.md. Otherwise it stays, for the user to check by hand.
3. **Save the fixes.** Run `scripts/check`, then make another checkpoint. Committed setup: review
   and commit them like a session, with the folder's updates in the same commit.
4. **Evaluate again,** with `--only` and the criteria that did not pass, leaving out a
   `could-not-check` you can supply nothing for. Stop when no `fail` is left and nothing more can
   be supplied.

**After the third round, stop.** Fix nothing more: nobody would evaluate it. Go on to the review and
the report with what is left.

Write each round's results in `log.md`, if there is one, before you save the fixes. After the last
round there may be no fixes to save, so write its results too. In the committed setup, then run
`scripts/check` and commit the folder's updates alone, with `Review-skipped: trivial`: `git rm -r`
refuses to delete a folder with uncommitted changes. Push that commit only when the work has passed.

## What it means for the rest

- **Report every criterion** with its last result and the evidence in a line. The script lists the
  ones you did not ask for again. Put each `fail` first, then each `could-not-check`, with what the
  user should do to check it. Never show either as a pass.
- **It has not passed** when a `fail` is left after the third round, or two runs gave no verdict.
  Go on to the review, so that the report is complete, but put those criteria at its top. Push
  nothing more before the user has answered, at `Autonomy: pr` too.
- **`--reset`** gives a spec three new rounds. Use it only after the user has said yes to more
  runs, never by yourself.
