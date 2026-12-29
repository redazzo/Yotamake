# Autopilot

The `multi-session` skill sends you here ("Autopilot") when autopilot starts, resumes or is
turned off partway.

Autopilot runs every session after S0 without the user, one at a time, on one mother branch.
A session that needs the user is parked, and the run goes on with the others. When no session
is ready, it writes one report and asks one question: commit and merge, or push and open a
pull request. ADR-0020 and DDR-0008 have the reasons.

This file is written for `Autonomy: ask`. When the `Autonomy` line in CLAUDE.md, **Branching and
releases**, says `pr`, also read `autonomy-pr.md`, beside this file, before you start, resume or
end a run: "An effort" there changes what the approval covers and how the run ends.

Each session still does the `simple-session` work and checks. What goes is the stop, the report
and the `/clear` between sessions. Commits and the review depend on the setup:

- **Local:** when a session's check passes, you save its work as a **checkpoint**, a commit on
  the mother branch that is not yet reviewed. At the end you undo the checkpoints but keep the
  work, review the whole effort once, and it lands as one commit.
- **Committed:** its container can be thrown away, so each session is reviewed, committed as
  `(S<N>)` and pushed. There are no checkpoints.

The steps below say "local only" or "committed only" where the two differ.

**What the user's approval covers.** Approving the plan is the yes for the checkpoint commits
and, in the committed setup, for each session's commit. Without a further yes, never merge into
the main branch, tag or deploy, and in the local setup never push. Every `git merge` and
`git push` still prompts.

## The run command

A Stop hook keeps the run going: when your turn ends while a session is ready, it sends you
back. It knows the run from a file that only this command writes:

```bash
node "<this file's folder>/../hooks/autopilot.mjs" <command>
```

Fill in the full path, and run it from the repository's root in the worktree the run works in.

| Command | When |
|---|---|
| `start "<folder>"` | Once, when autopilot is turned on. Records the branch and the commit the run started from. If the run file was lost, add that commit, from `log.md`, as a second argument |
| `attempt S<N>` | Before each agent you start for a session. It refuses a third. Close-out counts as a session, `close-out` |
| `reset S<N>` | After the user has answered what held a session up |
| `stop "<reason>"` | Before you stop to ask the user, at the end, and before S1 when the user said "approve, clear first". The reason is a few words, never a quote or a secret. `stop "landed"` once the run's work is committed |
| `resume "<folder>"` | When you go on after a stop, a `/clear` or in a new conversation |
| `show` | To see the run, the commit it `started from`, and the session that is next |

If it refuses, read why: the message says what to do instead. If it says
`CLAUDE_CODE_SESSION_ID` is not set, do not make one up. Go on without the run file: write each
attempt in `log.md` and keep to two yourself. Nothing sends you back then, so do not end your
turn while a session is ready. The same holds when the plugin's hooks are not loaded.

A background task that never ends, such as a development server, looks like waiting to the
hook. Stop one a session started when that session ends.

## Turning it on

Autopilot is on by default. It starts when the user approves S0's spec and plan
(`multi-session`, "Starting a new effort"), unless they turn it off in that same answer (for
example, "approve, step through"). It never starts before that approval. In this order:

1. **The mother branch.** If the environment assigns a branch, that is the one. Otherwise cut
   one from an up-to-date main branch, as in `simple-session`, "Branch", named
   `<prefix>/<effort-slug>` with the project's prefix for the effort's main kind of change
   (**Branching and releases**). No session gets a branch of its own.
2. **The folder.** Write `Autopilot: on (<yyyy-mm-dd>), mother branch <branch>.` under
   **Setup** in its `README.md`, and switch the resume line to the autopilot one. Add a row to
   `decisions.md` saying it is on. Write the branch's first commit (`git rev-parse HEAD`) in
   `log.md` as `Run started from <hash>`.
3. **The run.** Run `start "<folder>"`.

**"Approve, clear first".** The user approves, but wants S1 to start in a fresh context. Do the
three steps above, then run `stop "clear before S1"`. Committed only: run
`scripts/check`, then commit the folder's updates alone on the mother branch, with
`Review-skipped: trivial`, and push, since the container may be gone before they resume. Start
no session.

Either way, say in one line how to follow the run: in a second terminal,
`node <this file's folder>/../status/cli.mjs <repository> --serve`, with both full paths filled
in, or `/yotamake:status` when this conversation is free. Then go on to the first session or,
after "approve, clear first", end your turn with the line to type after `/clear`:
**"Read <folder>/README.md and continue autopilot."**

## Which session is next

Run `show`: it names the first ready session, or says why each one that is left is not ready.
`multi-session`, "Resuming", says what ready means, for when you must read the plan yourself, and
what to do before you skip a session. When no session is ready, go to "The end".

## Each session

In the main conversation:

1. **Decisions.** Look at the session's questions in `decisions.md` that have no answer. If one
   needs a real answer (see "When something is in the way"), park the session. For the others,
   take the recommendation, or the best choice you can defend, and write
   `assumed (<yyyy-mm-dd>): <the choice>. If wrong, <what it costs>` as the answer.
2. **Start it.** Run `attempt S<N>`, and set its status in `plan.md` to `in progress`. If the
   session was parked before, restore its stash (`git stash apply`, by the name in `log.md`), or,
   when the stash is gone, its patch (`git apply --index <folder>/s<N>-parked.patch`).
   Start one built-in `general-purpose` agent in the foreground, so its permission prompts reach
   the user, with the brief below. Its fresh context stands in for `/clear`.
3. **Read what it returns.** `PARK`, `STOP` and `SIZE` are in "When something is in the way".
   Write each decision it reports in `decisions.md` in the form **Decisions** gives.
4. **Check.** Run `scripts/check` yourself, saving its output as `multi-session`, "Rules for
   every session", says: the agent's report is not proof. When it fails, or the agent did not
   finish, this attempt has failed. Go back to **Start it** with a new agent. Keep the work in the
   tree, and add to the brief what failed. When `attempt` refuses, park the session.
5. **Review (committed only).** Run the review as `simple-session`, "Review", says, on this
   session's uncommitted diff. The docs-only and trivial tests apply to that diff, and the
   design read's brief uses `git diff HEAD`. A design conflict that you cannot fix inside the
   session parks it.
6. **Save the work.** Local: make the checkpoint, as below. Committed: do **Record** first, run
   `scripts/check` again, since those edits count too, then
   commit on the mother branch as `simple-session`, "On yes: commit, bump, integrate", says,
   with the folder's updates and `(S<N>)` at the end of the summary, and push. No version bump
   and no merge yet.
7. **Record.** Set the session's status in `plan.md` to `done` and append its `log.md` entry;
   the report is built from these. The entry gives the estimate and the real size, and the
   checkpoint's hash (local) or what the review found, fixed and left (committed).
8. Go on to the next ready session.

**A checkpoint (local only).** Stage the session's files by name, new ones included, and commit:

```
<type>(<scope>): save S<N> of <effort-slug>

Review-skipped: checkpoint
<attribution lines, if the environment asks for any>
```

The `Review-skipped: checkpoint` line waives the review, never the check. Never push a checkpoint
or merge it into another branch.

**Do not merge the main branch into the mother branch during a run.** Its changes would become
part of the effort's one commit. If main has moved, bring it in after that commit, when you
integrate. If a merge has happened anyway, the review runs again after it.

**The session brief.** Write it for the agent, filled in:

> You run session S<N> of the multi-session effort in `<folder>`, under autopilot, on branch
> `<mother branch>`. The user is away. Read the folder's `README.md`, `plan.md`, `spec.md` (if
> any), `decisions.md`, `docs.md` and the last entry of `log.md`, then the parts of
> `findings.md` that S<N> names. Do S<N>'s tasks by the `simple-session` skill's "Design and
> reuse", "Do the work" and "Run the checks" (its file is `<path to simple-session/SKILL.md>`).
> If the working tree already holds part of S<N>'s work, carry on from it. Add this session's
> rows to `docs.md`, as the `multi-session` skill's "Rules for every session" says. Every answer
> in `decisions.md` counts, `assumed` ones too. Do not switch branches, commit, push, merge,
> stash, run `/simplify`, `/code-review` or `toki check`, or start agents of your own. Do not
> edit `plan.md`, `decisions.md` or `log.md`.
>
> Where a step or skill says to ask the user, decide instead: take the recommendation, or the
> best choice you can defend from the spec, the plan and the findings. Report each decision with
> what it costs if it is wrong. Do not go on, and return one of these as your first line, only
> when it fits:
>
> - `STOP: <reason>` before an action that cannot be undone; before a security-sensitive action;
>   before an effect outside this branch that `decisions.md` does not cover; or when the plan is
>   so broken that every way forward is a guess.
> - `PARK: <reason>` for a design conflict with no way round it that keeps the rule and still
>   does the task (quote the rule); when a requirement would have to change; when you need a yes
>   nobody may assume, such as one to spend money; or when `scripts/check` still fails after two
>   fixes.
> - `SIZE: <reason>` when a size signal holds partway (`simple-session`, "Do the work", its
>   "Stop partway"). For the diff's size, use about twice S<N>'s `Estimate:` in `plan.md` (no
>   estimate: the `Session size` limit). First bring the work to a point that stands alone, with
>   its tests, and where `scripts/check` passes. If there is no such point, finish the session
>   and say so.
>
> After `STOP` or `PARK`, leave the work in the tree as it is, and add: what is done and what is
> left, the question for the user with your recommendation, and what you tried. After `SIZE`,
> give the report below and what is left. Otherwise return, in under 30 lines, what
> `simple-session`, "Stop and report", lists, leaving out the review and the commit message;
> then your decisions, the `docs.md` rows added and anything surprising.

## When something is in the way

An open question does not stop a run: decide it and log it, as **Decisions** above says. The
report lists every one. Only the cases below are different.

**Park the session.** One that cannot go on without the user is set aside, and the run goes on.
Park it when:

- it meets a design conflict, or needs a requirement changed;
- it needs a real answer that nobody may assume, such as a yes to paid runs;
- its second attempt failed.

Check an agent's `PARK` against this list. If the matter is one you may decide, decide it and
start the session again. A `PARK` because the check fails is a failed attempt: go back to
**Start it**. To park:

1. **Set its changes aside,** if there are any, so the next session starts from a clean tree:
   - Local: `git stash push -u -m "S<N> parked: <reason>"`. The git-ignored folder stays.
   - Committed: stage the session's files by name, and save them in the folder, since the
     container may go: `git diff --cached --binary > <folder>/s<N>-parked.patch`. Then
     `git stash push -u -m "S<N> parked: <reason>" -- . ':(exclude).sessions'`.

   If git refuses because of a file added with `git add -N`, `git add` that file and try again.
   Look at `git status` after: only the folder may still show changes.
2. **Say so in the folder.** Set the status in `plan.md` to `parked: <reason>`. Put the question
   and your recommendation in `decisions.md`, with no answer. In `log.md`, write what is done,
   what is left and the stash's name. Committed: run `scripts/check`, then commit the folder's
   updates alone, with `Review-skipped: trivial`, and push.
3. **Notify the user** (below), and take the next ready session.

When the user answers, now or later, record it in `decisions.md`, set the session back to
`todo`, and run `reset S<N>` (after `resume`, if the run is stopped; a new run needs no reset). It takes its turn in plan order. Leave the stash until the user
says to drop it.

**Stop the run.** Four things, and only these, stop the whole run:

- an action that cannot be undone;
- a security-sensitive action;
- an effect outside the branch that the approval does not cover;
- a plan so broken that every way forward is a guess.

Leave the session `in progress`. Put the question in `decisions.md`, with no answer and starting
"Needs your answer:". Write the reason and what is done in `log.md`, run
`stop "<reason>"`, notify the user, and ask. On the answer, record it in `decisions.md`, run
`resume "<folder>"` and `reset S<N>`, and send the answer to the same agent. If that agent can
no longer be reached, start a new one with the brief and one more line: what was settled.

**Split on size.** After `SIZE`, you make the split in `plan.md`, not the agent, as
`multi-session`, "Rules for every session", says. It needs no yes: log it as an assumed
decision. Then go on with "Check" for the part that is done.

**Notify the user** at a park, a stop and the end, with Claude Code's push notification tool, if
you have one. One line: the effort, what happened, and what it needs from them. No code,
secrets or quotes. Without the tool, do nothing instead.

## The end

When no session is ready:

1. **Close out.** Run `multi-session`, "Closing out", as one more session, by the same steps and
   brief, unless the plan's own close-out session is `done`. Count it with `attempt close-out`.
   A close-out session that waits for a parked one stays in the plan, for the later run.
   Any decision record it writes, ADR or DDR, is **Proposed**, for the user to accept. It keeps
   the folder. With parked sessions, it covers the finished ones only: rows and criteria of the others stay open. If
   both attempts fail, set its changes aside as "Set its changes aside" says, go on, and say
   in the report what is not closed out and where its changes are.
2. **Evaluate.** Follow `evaluate.md`, beside this file, when the project has the evaluator on and
   the effort has a `spec.md`. A round of fixes is one more checkpoint, with the summary
   `<type>(<scope>): save evaluation fixes of <effort-slug>`; committed: one more commit, reviewed
   and pushed like a session's. After the third round, fix nothing more. In the committed setup,
   the last round's results in `log.md` are committed before you go on.
3. **Undo the checkpoints (local only).** Write the last checkpoint's hash in `log.md` as
   `Last checkpoint <hash>`, so nothing is lost if the run is cut off here. Then run
   `git reset --soft <started from>`, with the commit `show` gives (with no run file, `log.md`'s). The whole
   effort is uncommitted again, which the review needs.
4. **Review (local only).** Run the review as `simple-session`, "Review", says, once, on the
   whole effort. Fix what it finds and run `scripts/check` again. Add what it found, fixed and
   left to `log.md`. A design conflict you cannot fix goes at the top of the report, as part of
   the question.
5. **Report.** When a line starting `Duplicate check:` is in your context, first follow
   `duplicate-check.md`, beside this file, on the whole effort. Then run `stop "finished"`.
   Copy `report.md` from the `multi-session` skill's `templates/` into the folder, fill it in, show
   it, and notify the user. Parked sessions come first: what each waits for, and which sessions wait
   for it.
6. **One question.** End the report with it: commit the effort and merge the mother branch into
   the main branch, or, if the `Integration` line says pull requests or the environment assigns
   the branch, commit, push it and open a pull request. Change nothing before the answer.

If no session finished, there is nothing to land: go straight to the report, without the
duplicate check, give only what is parked, and ask only for those answers. Then go on, on the same
branch: record them, `resume`, and `reset` each session.

**On yes,** in this order:

1. If every session in `plan.md` is `done` or `skipped`, delete the folder. Its lasting parts are
   already in the record and the docs. Committed only: `git rm -r` it, in a commit of its own.
   Otherwise the folder stays.
2. Local only: commit the whole effort as one commit, as `simple-session`, "On yes: commit,
   bump, integrate", says. Its summary names the effort; its body lists the sessions, one line
   each. It has no `Review-skipped:` line: the review has run.
3. Bump and integrate as that step says, the bump as its own commit. It is the only bump of this
   landing, and the last commit on the mother branch. If the folder stays, run `stop "landed"`, and
   write in `log.md` that the work has landed.

If that opened a pull request and the `Pull request review` line in CLAUDE.md names a model,
`integrate.md` sends you on to `pr-review.md`: follow it here, in the main conversation, with no
agents. If the folder is gone by then, a finding not acted on goes straight into
`docs/backlog.md`, as `findings-not-acted-on.md` says outside an effort, not into the ledger.

**On no,** leave the branch and the folder as they are, and ask what to change.

**The parked sessions, later.** Once the finished work has landed and the user has answered, cut
a new mother branch from an up-to-date main branch (for example `<prefix>/<effort-slug>-2`), and
turn autopilot on again as above, with that branch. On an assigned branch, stay on it. Either
way it is a new run, with `start`, so that the landed commits are not undone at its end.

**Phases.** In a plan with phases that land one by one, the run ends after each phase, as above.
If the user said "run all phases", ask nothing in between: review and commit each phase on its
own branch, run `stop "landed"` and then `start` on a branch cut from it for the next phase, and ask the
one question after the last.

## Resuming autopilot

The user resumes with: **"Read <folder>/README.md and continue autopilot."** Do
`multi-session`, "Resuming", as far as reading `findings.md`. Check that the mother branch is
checked out, then run `show`. If there is no run in this worktree, as in a new container, run
`start "<folder>" <hash>`, with the last `Run started from` in `log.md`. Otherwise run
`resume "<folder>"`, after these two cases:

- **The run's work has landed** (`show` or `log.md` says so): do "The parked sessions, later".
- **The run was stopped to ask something** that has no answer in `decisions.md` yet: ask it, and
  record the answer, before you run `resume` or start an agent. A run stopped with
  `clear before S1` asked nothing: `resume` it and go on, and leave open decisions to "Each session".

Then go on from where the run was:

- **A session left `in progress`** was cut off, and is the first ready one. Local: if
  `git log` has its checkpoint, only its **Record** is missing: do that. Otherwise what the
  tree holds is its work alone, since the finished sessions are checkpoints. A new agent carries
  on from it.
- **`log.md` has a `Last checkpoint` after its last `Run started from`:** the end had begun. Go
  on there, from the step the log and `git log` show.
- **`log.md` has the close-out entry but no `Last checkpoint`:** go on at **Evaluate** in "The end".
- **Finished sessions with no checkpoint** (local; an effort an older plugin started, or whose
  log has no `Run started from`): their work is uncommitted. If no session is `in progress`, run
  `scripts/check` and save it all as one checkpoint. If one is, let it finish, and the
  checkpoint then covers them all.

## Turning it off partway

Run `stop "user turned it off"`. `multi-session`, "Autopilot", says what to write in the folder.
Local only: the work so far is in checkpoints, which must not stay. Do **Undo the checkpoints**
and **Review** in "The end" on it, report (without the duplicate check, which the effort's last
session runs), and commit it after the user's yes, as one session. Then run `stop "landed"`.
Then ask whether the next sessions build on that branch or it is merged first.
