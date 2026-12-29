---
kind: decision
date: 2026-12-25
status: superseded
---

# ADR-0022: A project can let one approval reach a reviewed pull request, with a push guard and an independent evaluator

- **Status:** Superseded by [ADR-0029](./0029-stop-points-and-push-guard.md), [ADR-0030](./0030-paid-runs-as-capped-project-scripts.md) and [DDR-0031](./0031-one-approval-to-a-reviewed-pull-request.md) (2026-12-29). Was Accepted (2026-12-25).
- **Date:** 2026-12-25
- **Work record:** [One approval to a pull request](../records/2026/2026-12-25-one-approval-to-a-pull-request.md)
- **Supersedes:** [ADR-0013](./0013-commit-gated-not-prompted.md) and
  [ADR-0020](./0020-optional-final-pr-review.md).
  "What carries over" goes through their rules one by one. With `Autonomy: ask`, the
  default, every one of them holds as before, but for a spend cap on the pull request review and
  a narrower tool list for its reviewer.
- **Amends:** [ADR-0008](./0008-facts-hooks-read-in-project-conf.md): items 1 and 4, more keys
  and readers (this takes the place of ADR-0020's amendment to them); item 6, the drift check
  covers every key.
  [ADR-0015](./0015-commit-gate-and-pr-review-fixes.md), item 7, as ADR-0020 did: a fix that
  answers the first review is followed by the final review only when item 16 below says so. ADR-0015 is
  superseded: [DDR-0026](./0026-what-a-commit-needs.md), item 4, now says this.
  [ADR-0021](./0021-autopilot-runs-to-the-end.md), at `Autonomy: pr` only: items 1, 7, 13, 15 and
  16, what the plan's approval covers and what the run asks at its end; item 12, a single session
  with a spec may be saved as a checkpoint too. At either setting, items 13 and 15: the
  evaluator, when it is on, runs before the review. ADR-0021 is superseded: these are
  changes to [DDR-0028](./0028-autopilot-parks-and-checkpoints.md) now, in the same order to its items
  1, 6, 8, 9 and 10, to item 7, and to items 8 and 9.
- **Builds on:** [ADR-0001](./0001-harness-owned-and-project-owned-files.md) (the new scripts are
  harness-owned); [ADR-0002](./0002-project-facts-in-named-claude-md-sections.md) (skills read the
  setting from a named `CLAUDE.md` section);
  [DDR-0005](./0005-parallel-sessions-in-worktrees.md) (parallel worktree sessions, which stay as
  they are); DDR-0028 (parking, checkpoints and the squash).

## Context

The user wants to be asked twice in a build: to approve the plan, and to merge the pull request.
In saved sessions of 20–24 December 2026, about 18 of 83 prompts only approved a commit, merge,
push, tag or branch deletion. ADR-0027 keeps a run going between sessions. It still ends in a
question before the push, and the pull request review adds more: to commit and push the fixes, on
each push, and about the final review.

Three things stand in the way of dropping those questions:

- **An `ask` rule cannot be lifted for one branch.** A hook's "allow" does not override it.
  Without the rule, nothing asks before a push to main: in auto mode Claude Code lets Claude push
  any branch of the repository.
- **Nobody but the author judges the result against the spec.** The user's look at the report did
  that. On an earlier pull request, a separate reviewer found defects after the full in-session
  review had passed.
- **No paid run has a cap.** The first review of one pull request cost $13.42.

### What the probes showed

On 2026-12-25, with Claude Code 2.1.358 and Haiku, in headless runs (`claude -p`) against a local
bare repository. The hook was in the project's `.claude/settings.json`. A headless run denies
what would prompt, so "asks" below means a denial there.

| Question | Default mode | Auto mode |
|---|---|---|
| The hook says "ask", with no allow rule | asks, as with no hook | asks |
| The hook says "ask", with `Bash(git push:*)` or `Bash` allowed | asks | asks |
| The hook says "allow", with no allow or `ask` rule | runs | runs |
| The hook says "allow", with an `ask` rule on push | asks | asks |
| The hook says nothing, with no rule | asks | runs, also for `main` |
| The hook's script is missing, or it exits 1 with no output (push allowed) | runs | runs |
| The hook passes its timeout (push allowed) | runs | not probed |
| The hook command of item 6, its script missing (push allowed) | asks | asks |
| The same, with a script that prints and then fails | not probed | asks |

- `"onFailure": "block"` on the hook refused the call after an exit 1 and after a timeout.
- A project's own allow rules are ignored in a folder the user has not trusted; its hooks ran.
- `--json-schema` returns the object in `structured_output`. A run that passes `--max-budget-usd`
  exits 1 with `subtype` `error_max_budget_usd`. The cap is checked between turns, so a run can
  end a little over it.
- With plain git, no model: `git push origin feat` updates **main** when `push.default` is
  `upstream` and the branch tracks `origin/main`, or when `remote.origin.push` maps it there.

Not probed: the prompt in an interactive conversation, where the documentation says a hook's
"ask" shows it; and `acceptEdits`, `plan` and `dontAsk` modes.

This decision serves [R1](../reference/requirements.md) (the user's yes for what reaches others),
[R2](../reference/requirements.md) (the user's yes for a commit),
[R4](../reference/requirements.md) (no paid run without the project's choice),
[R6](../reference/requirements.md) (a review that did not run is seen),
[R7](../reference/requirements.md) (no outsiders' comments),
[R8](../reference/requirements.md) (work goes on when the harness cannot decide),
[R9](../reference/requirements.md) (any project) and
[R10](../reference/requirements.md) (a project's edits are kept).

## Decision

In the context of a project that works through pull requests, facing a yes at every commit, push
and review step, we decided for an opt-in `Autonomy: pr` under which one approval reaches a
reviewed pull request, a project hook that guards pushes, and an independent evaluator with its
own pin and cap (and against dropping the push rule everywhere, a guard in the plugin, and
letting the author judge its own work), to ask the user only for the plan and the merge,
accepting that a hook guards against mistakes and not bad faith, and that more is spent and
published before the user looks.

**How far an approval reaches**

1. **The setting.** The `**Autonomy:**` line in `CLAUDE.md`, **Branching and releases**, is `ask`
   or `pr`. `project.conf` copies it as `autonomy`. `ask` is the default, and a missing line, a
   missing key or any other value means `ask`. At `ask`, the skills ask and Claude Code prompts
   as today.
   - `pr` works only where the work ends in a pull request: the `Integration` line says so, or the
     environment assigns the branch. Otherwise the skills act as at `ask` and record no approval,
     so the guard asks about every push. `doctor` reports that mismatch.
   - `pr` is meant for auto mode. In other modes Claude Code still prompts for commands no rule
     allows, such as `gh pr create`. The harness adds no allow rule for `gh`, since a broad one
     would also allow a merge.
2. **What counts as the approval.** For an effort, the user's yes to S0's plan. For a
   single-session change, the user's request: no plan is approved first. Claude asks before it
   starts only when the request is ambiguous in a way that changes what is built, or on a design
   conflict. What the user says always narrows it: "do not push" wins.
3. **What it covers.** For that work's branch: its commits, checkpoints and version bump;
   pushing it; opening its pull request; and committing, pushing and posting the answers to the
   review. With the evaluator or the review on, it covers running them, within items 12 and 16.
4. **What it never covers.** The main branch, a merge, a tag, a release, a deploy, a force push,
   deleting a branch, a rebase, a hard reset, or another branch. Merging the pull request is the
   user's. The other `ask` rules stay in place at `pr`.
5. **How it is recorded.** After the yes, once the branch is cut, Claude runs
   `.claude/yotamake/push-guard.sh approve <branch>`. An effort also has a dated row in
   `decisions.md`; in a new container, Claude records the approval again from that row.
   - The file is `yotamake-approval` in the worktree's git directory
     (`git rev-parse --git-path`), one line for each branch: the branch, a tab, and the time (ISO
     8601). It holds nothing else.
   - `approve` refuses (exit 1, reason on stderr) when `autonomy` is not `pr`, when there is no
     such local branch, or when it is the main branch. It drops lines whose branch is gone.
   - `revoke [<branch>]` removes one line or all of them. Claude runs it when the pull request is
     merged or closed, when the user withdraws the approval, and before it uses a new branch it
     records no approval for, since an old one of the same name may be there. `show` prints the file. Wrong
     usage exits 2.
   - Claude could write the file without a yes. See item 9.

**The push guard**

6. **A project hook, not a plugin hook.** `.claude/yotamake/push-guard.sh` is harness-owned. The
   template's `.claude/settings.json` runs it as a `PreToolUse` hook with the matcher `Bash`, so
   it works for everyone who opens the clone, with or without the plugin. The hook's command holds
   the fallback, since Claude Code lets a call through when a hook's script is missing or fails:

   ```sh
   i=$(cat); case "$i" in *push*|*merge*) ;; *) exit 0 ;; esac
   o=$(printf '%s' "$i" | bash "$CLAUDE_PROJECT_DIR/.claude/yotamake/push-guard.sh" 2>/dev/null) &&
     case "$o" in ''|'{"hookSpecificOutput":'*'}') printf '%s' "$o"; exit 0 ;; esac
   printf '%s' '<the "ask" JSON, saying the guard is missing or failed>'
   ```

   It sets no `timeout` and no `onFailure`. The guard reads only local files and git, never the
   network. As a hook it always exits 0, and prints one JSON object with `permissionDecision`, or
   nothing. Any other exit or output makes the wrapper ask.
7. **What it answers at `pr`.** It never refuses.

   | The Bash call | Answer |
   |---|---|
   | Holds no `git push` and no `gh pr merge` | nothing |
   | Holds a `gh pr merge` | "ask": the merge is the user's (item 4) |
   | One plain push of an approved branch, as below, in auto mode | nothing: Claude Code's classifier still reads what the push holds |
   | The same in `default`, `acceptEdits`, `dontAsk` or `bypassPermissions` mode | "allow" |
   | The same in `plan` mode, or in one the guard does not know | nothing: Claude Code decides |
   | Any other push | "ask", with the reason |
   | Has the words `git` and `push`, in upper or lower case, but cannot be read, or a git or Node call fails | "ask", with the reason |

   **Finding a push.** It reads the command as `pre-bash-git.sh` does: simple commands, quotes,
   wrappers such as `env`, `cd`, `git -C`, and the script of `bash -c`. It also reads inside
   `$(…)` and backticks. The text of a quoted argument or a heredoc is not a command, unless a
   shell runs it, so a commit message that mentions `git push` does not ask.

   **A plain push** meets all of these:
   - It is the only command in the call. Allowed around it are `cd <path> &&` before it, and
     `2>&1` and one `| tail` or `| head` with a line count after it. Other commands in the same
     call ask, because an "allow" would cover them too, and because an earlier `git switch` would
     change what is pushed. The skills tell Claude to push in a call of its own.
   - The only option before `push` is `-C <path>`. After it, only `-u`, `--set-upstream`, `-v`,
     `--verbose`, `-q`, `--quiet`, `--progress` and `--porcelain`.
   - It is in this project's repository: the same git common directory as `$CLAUDE_PROJECT_DIR`.
   - The remote is left out, or is the name git would choose for the branch:
     `branch.<b>.pushRemote`, else `remote.pushDefault`, `branch.<b>.remote`, `origin`. A URL or a
     path asks, and so does a name with no address in git's settings.
   - The refspec is left out, `HEAD`, `<b>`, `HEAD:<b>` or `<b>:<b>`, at most one, where `<b>` is
     approved in this worktree and is not the main branch. Without a refspec, or with `HEAD`, the
     branch checked out must be `<b>`. No tag has the same name. The main branch is `main-branch`
     in `project.conf`; with no such key, `main`, `master` and the one `CLAUDE.md` names count.
   - Git's settings do not redirect it: `push.default` is unset, `simple` or `current`;
     `remote.<r>.push` and `remote.<r>.mirror` are unset; `push.followTags` is not true;
     `push.recurseSubmodules` is unset, `no` or `check`; `submodule.recurse` is not true;
     `push.pushOption` is unset.
   - No commit it would send, those of `<b>` on none of the remote's branches, has a line that
     starts with `Review-skipped: checkpoint` (DDR-0028, item 7: no checkpoint reaches a remote).

   So a push of main, a tag, a deletion, a force push (`-f`, `--force*`, `+`), `--all`, `--mirror`,
   `--tags` and another branch all ask.
8. **What it answers at `ask`.** Nothing about `gh pr merge`, which has no rule today either. About
   a push, nothing when `.claude/settings.json` has `Bash(git push:*)`
   under `ask` or `deny`: Claude Code's own rule does the work. When it has neither, any push it
   finds asks. That covers a project that changed `autonomy` back to `ask` and has not run the
   installer. The same holds where there is no Node to read the call.
9. **Mistakes, not bad faith.** The guard stops Claude from pushing the wrong thing by accident.
   It does not stop someone who means to: Claude can write the approval file, use a git alias, put
   the push in a script, or call GitHub's API. It does not notice a remote whose address was
   changed. The real backstop is a GitHub rule on the main branch that requires a pull request and
   blocks force pushes. `setup` and `doctor` suggest one at `pr`. They do not check for it.
10. **The installer.** It reads `autonomy` from the target's own `project.conf`, after it has
    copied the files.
    - At `pr`, it removes the exact rule `Bash(git push:*)` from the `ask` list and does not add
      it back. It does so only when `push-guard.sh` is the harness's own copy and its hook is in
      the settings, word for word, with `disableAllHooks` not on there. Otherwise it leaves the
      rule and says why.
    - At `ask`, it adds the rule back when it is missing and not under `deny`, as today.
    - It prints a line when it removes the rule or puts it back. The hook is installed at both
      settings and never removed.
    - Any other push rule is the project's and stays, such as `Bash(git push --force:*)`. A person
      who wants every push to prompt puts the rule in `.claude/settings.local.json`.
    - After a change to the `Autonomy` line, the installer must run again. Until then the prompts
      are too many, never too few (item 8). `doctor` reports a rule that does not fit the setting.

**The evaluator**

11. **What it is.** `.claude/yotamake/evaluate.sh <spec> [--only A2,A5] [--reset]`, harness-owned:
    one fresh `claude -p` run that did not write the change, and judges each acceptance criterion
    by trying it. It is not the *step evaluator* of ADR-0025. It works at either `Autonomy`.
12. **Its pin and cap.** The `**Evaluator:**` line in `CLAUDE.md`, **Branching and releases**, says
    `none`, the default, or a full model ID and an effort, as in `claude-fable-5-2, high`. It may
    add a cap: "at most `$8` a run". `project.conf` copies them as `evaluator-model`,
    `evaluator-effort` and `evaluator-budget`. The pin is separate from the pull request review's.
    - The cap is $5 a run when none is named. A value that is not a positive number is an error,
      and no run starts.
    - **At most three rounds** for one spec on one branch, so $15 by default. Every run that
      starts counts, a failed one too. `--reset` starts the count again, and Claude uses it only
      after the user has answered.
13. **Input and place.** The script refuses a tree with uncommitted changes. It copies the
    committed work into a throwaway clone: `git clone` of the repository into a `mktemp -d`
    folder, detached at HEAD, with its remote removed. The clone is deleted at the end. It has its
    own refs, stash, settings and gate log, so nothing the run does with git there touches the
    user's.
    - The run gets the text of the spec, the criteria to judge, the commit where the branch left
      the main branch, and the path of the original checkout, only to copy what `Worktree setup`
      names. It does not get the plan, the log or the author's report. In the committed setup, the
      script deletes these three from the clone.
    - The clone's own main branch is set to that commit, so `scripts/check` finds its base there.
    - It is told to do the `Worktree setup` line in the clone first, and to find how to run the
      project under **Commands**. There is no key for a run command: `project.conf` values are one
      word.
    - It runs with `--permission-mode auto`, `--json-schema`, `--max-budget-usd` and
      `--no-session-persistence`. `Read`, `Grep` and `Glob` are allowed. Auto mode judges each
      Bash command. `Edit`, `Write`, `NotebookEdit`, `Agent`, `Skill`, `git push` and `gh` are
      denied. No flag skips permissions. `--strict-mcp-config` keeps out the user's MCP servers,
      which could send mail or change what others see.
14. **Output.** The run returns
    `{"criteria": [{"id": "A1", "result": "pass", "evidence": "…"}]}`, where `result` is `pass`,
    `fail` or `could-not-check`. The script takes the IDs from the spec's `- **A1** —` lines, and
    `--only` picks from them. Every ID asked for must come back exactly once, with evidence, and
    no other. It prints one line for each criterion. With `--only`, it lists the others with their
    last result and the commit it was for, or "not evaluated".

    | Exit | Meaning |
    |---|---|
    | 0 | Every criterion asked for passed |
    | 1 | No verdict: the run failed, hit its cap, used another model, left out a criterion or returned bad output; the tree has uncommitted changes; or the spec has no criteria |
    | 2 | Wrong usage, or an ID the spec does not have |
    | 3 | Off: no model is named. Nothing ran |
    | 4 | A verdict, with at least one `fail` or `could-not-check` |
    | 5 | Refused: the three rounds are used |

    The result is kept in `yotamake-evaluation.json` in the worktree's git directory. It has an
    entry for each branch and spec's path, so evaluating another one in between does not start the
    count again. For each round an entry has the commit, model, effort, cost, time, the IDs asked
    for, and the results or the error. An entry goes when its branch is gone. In a new container
    the file is not there, so Claude counts the rounds in `log.md`.
    After `--reset`, the earlier rounds stay in it but no longer count. When it cannot be read,
    nothing runs until `--reset`.
15. **When it runs, and what follows.** After the last session, before the review, so that the
    review reads its fixes too.
    - **Local autopilot**, at either setting: after close-out's checkpoint and before
      `git reset --soft`. Each round of fixes is another checkpoint.
    - **A single session at `pr`** that has a spec: the change is saved as a checkpoint once its
      check passes, then evaluated, then `git reset --soft` to the commit the branch started from,
      reviewed and committed. At `ask`, a single session is not evaluated: a checkpoint would need
      a yes of its own.
    - **The committed setup:** after the last session's commit and before the working folder is
      deleted. A fix is reviewed and committed like a session.
    - **The loop.** Fix each `fail`, run `scripts/check`, and evaluate again with `--only` the
      criteria that did not pass, for three rounds at most. A `could-not-check` is tried again
      only when Claude can supply what was missing. Otherwise it goes first in the report and the
      pull request's text, for the user to check. It is never shown as a pass. After the third
      round nothing more is fixed, since nobody would evaluate it.
    - **If a `fail` is left after the third round, or two runs gave no verdict,** nothing is
      pushed. The work is reported with those criteria first, and the user is asked.
    - **With parked sessions,** only the criteria that finished sessions deliver are asked for.
      The report names the rest.
    - **No spec, no evaluator.** The report says it did not run, and why. The same holds for
      exit 3.

**The pull request review**

16. **The script and the loop stay as ADR-0020 set them, with these changes.**
    - **Caps.** Each of the script's two model runs is capped at $15, or at `pr-review-budget`,
      copied from "at most `$N` a run" on the `Pull request review` line. A run that hits its cap
      fails loudly, and names the key to raise.
    - **One shared runner.** `.claude/yotamake/model-run.sh`, harness-owned, is sourced by both
      paid scripts. It holds the fact reader, the check of the pin and the cap, and the function
      that runs `claude -p` and fails when the run fails, hits its cap, returns nothing or used a
      model other than the pin. It starts each run in a process group of its own, so a script that
      is stopped ends its run too. A script that cannot find it exits 1 before any run.
    - **A reviewer that only reads.** In place of all `git` commands, its runs get `git diff`,
      `log`, `show`, `status`, `blame`, `grep`, `ls-files`, `cat-file`, `merge-base` and
      `rev-parse`.
    - **Who decides on the final review.** At `ask`, the user, as before. At `pr`, Claude, by the
      criteria in `pr-review.md`: it runs the final review unless every condition there for
      skipping holds. Either way it posts the ratings and its choice on the pull request. A skip
      there reads "Final review skipped by the session", so nobody takes it for the user's.
    - **A failed review.** At `pr`, Claude runs it once more without asking, at most once for each
      pull request. If it fails again, it asks. So a pull request costs at most three script runs,
      $90 with the default caps.
    - **The script holds that limit.** At `pr` it notes each start, by pull request number, in
      `yotamake-pr-reviews` in the git directory all worktrees share. It refuses a fourth start
      for one pull request before it calls anything, unless given `--again`, which Claude uses only
      after the user's yes. A start is noted just before the first model run, so one refused earlier
      does not count. A new clone or container starts at zero. At `ask` nothing is noted or refused,
      since the user is asked each time.
    - **The answers.** At `pr`, fixes that pass `scripts/check` are committed, pushed and answered
      on their threads without a question.

**At `pr`, from the approval to the merge**

17. **The question at the end of a run.** DDR-0028 ends a run with one question: commit and merge,
    or push and open a pull request. **At `pr` that question is not asked.** The plan's approval
    already answered it with "push and open a pull request". The order is:
    1. Close out, evaluate, `git reset --soft`, review, `scripts/check` (item 15).
    2. Commit the effort, then the version bump. In the committed setup, delete the working folder
       in a commit of its own first. In the local setup the folder stays until the merge, since
       deleting it cannot be undone.
    3. Push, and open the pull request. Its text holds the evaluator's result for each criterion,
       and the assumed decisions.
    4. Run and answer the review (item 16), when it is on.
    5. Write the report, and ask the user for one thing: to merge the pull request. With parked
       sessions, the report starts with them and their questions, as DDR-0028 says.

    The run still stops before the push, and asks, on DDR-0028's four stops, on a design conflict
    the review found and Claude cannot fix, and on item 15's failed evaluation. If no session
    finished, there is no pull request.
    - **A single session** goes the same way from its own commit on. Its report comes with the
      pull request, not before the commit.
    - **"Run all phases":** each phase is approved with the plan and ends in its own pull request.
      The next phase's branch is cut from it once its review is answered, and its pull request is
      opened against that branch, so the user merges them in order.
    - **In the committed setup** the plan's approval is the yes for each session's push.
18. **After the merge.** When the user says it is merged, Claude switches to the main branch,
    pulls and revokes the approval. It then asks once before deleting the local branch and, in the
    local setup, the working folder. The folder stays while a session is parked.
19. **Parallel worktree sessions (DDR-0005) stay as they are.** The approval is kept per worktree,
    and Claude records none in a parallel session's, so a push there asks.

**Facts**

20. **The drift check covers every key.** `CLAUDE.md` is the source. In this repository,
    `scripts/consistency.mjs` (`project conf`) fails when a key differs from its line. Elsewhere
    `doctor` compares them by the same table: a fail for `main-branch`, `docs` and `autonomy`, a
    warning for the others.

    | Key | Its `CLAUDE.md` line, under **Branching and releases** | When both are missing |
    |---|---|---|
    | `main-branch` | `Main branch`: the first value in backticks | an error here |
    | `docs` | `Docs-only`: each folder or file a glob names is in backticks on the line, and `*.md` goes with the word "Markdown" | the default rule |
    | `autonomy` | `Autonomy`: the first value in backticks, `ask` or `pr` | `ask` |
    | `pr-review-model`, `pr-review-effort` | `Pull request review`: the first value in backticks, `none` or `<model>, <effort>` | `none` |
    | `pr-review-budget` | the same line: "at most `$N` a run" | 15 |
    | `evaluator-model`, `evaluator-effort` | `Evaluator`: as for the review | `none` |
    | `evaluator-budget` | the same line: "at most `$N` a run" | 5 |

    A missing key and a line that states the default agree. Budgets are written without the `$` in
    `project.conf`. A key that is not in this table fails the check. An example on a line comes
    after its value, and an example cap never uses the words "at most".
    The scripts that run without the plugin read their keys with the same `awk` as today.

### What carries over

| Rule | Now |
|---|---|
| ADR-0013, item 1: `ask` rules for merge, push, rebase, `reset --hard`, tag and the forced `switch` and `branch` forms; projects add their deploy command; `ask` wins over a matching `allow` | Holds, except that the push rule goes at `pr`, where the guard takes its place (items 6 to 10). The probes saw `ask` win again |
| ADR-0013, item 2: `git commit` is under `allow`; the commit gate, the main-branch rule and the pre-commit hook still refuse | Holds |
| ADR-0013, item 3: the installer removes the retired commit rule on every run; a local or user setting brings the prompt back | Holds. It is no longer the only rule the installer removes (item 10) |
| ADR-0013, item 4: a worktree effort's opt-in is the yes for its commits, and its merges ask; an autopilot effort's commit waits for the yes to the report | The first half holds. The second holds at `ask`, as DDR-0028, item 7, says for checkpoints. At `pr`, the plan's approval is that yes (item 3) |
| ADR-0013, item 5: no working around the `ask` rules with another command | Holds, and covers the guard too |
| ADR-0020, item 1: an opt-in, harness-owned script; two fresh runs; comments show as the `gh` login; without a pin it does nothing and exits 0 | Holds, with caps, the shared runner and fewer `git` commands |
| ADR-0020, item 2: model and effort are pinned in `CLAUDE.md` and copied to `project.conf`; no skill or hook names one | Holds, for the evaluator too |
| ADR-0020, item 3: one first review and at most one final one; the user decides on the final one; a failed run may run again; a person can run it on any pull request | Holds at `ask`. At `pr`, Claude decides, and may repeat one failed run (item 16) |
| ADR-0020, item 4: the author session runs the review in the background and answers every finding; fixes are pushed after the user's yes | Holds. At `pr`, the approval is that yes. No other command is used to avoid a prompt |
| ADR-0020, item 5: Claude never merges, approves or tags; after the merge it asks before it deletes the local branch, and never forces it | Holds at both settings |
| ADR-0020, item 6: fix commits carry `Review-skipped: pr-review`, and the check is still required | Holds |
| ADR-0020, item 7: it fails loudly, and then posts no summary | Holds, for the cap too |
| ADR-0020, item 8: only trusted people's comments reach the final review; no run edits, pushes, commits, merges, approves or closes | Holds. The runs keep `gh api`, so the open part of R7 stays open |

### Alternatives considered

- **Drop the push rule for every project.** It would take the prompt from those that chose
  nothing, and leave auto mode free to push main.
- **Keep the rule and have a hook allow the approved branch.** The rule wins, as probed.
- **A guard in the plugin.** The settings are committed, so a teammate without the plugin would
  have neither the rule nor the guard.
- **Narrower `ask` rules** (`git push origin main`, `--force`). They match text from its start, so
  a bare `git push` on main, or one that git's settings redirect, would pass.
- **`"onFailure": "block"` on the hook.** It covers a timeout too, but it refuses rather than
  asks, against R8, and versions before 2.1.295 do not have it.
- **A guard that refuses what it does not know.** The user could not say yes at the prompt.
- **A guard that always allows an approved push.** In auto mode that would skip the classifier,
  which looks for secrets in what is pushed.
- **More values, such as `commit` or `merge`.** Nobody asked for them. R1 rules out a merge by
  Claude.
- **A plan approval for single sessions too.** It puts back a question for work that is small by
  definition.
- **Evaluating in a linked worktree** (the plan's first idea). It shares branches, tags, the
  stash and git's settings with the user's checkout. A probe saw a stash made in one appear in the
  other. A clone shares none of them.
- **`/code-review`, or the pull request review, as the evaluator.** They read the diff for
  defects. They do not try the criteria.
- **The author session judges the criteria.** It knows what it meant, so it tends to pass itself.
- **A free-text verdict.** A loop cannot act on it safely.
- **A pin shared with the pull request review.** A project may want one without the other.
- **Keep the user's say on the final review at `pr`.** It is one more question between the
  approval and the merge, about a cost that now has a cap.
- **A new ADR in place of ADR-0008.** This is its second amendment in force, not a third: it
  replaces ADR-0020's, as that one replaced ADR-0014's. No numbered decision of it is replaced.

## Consequences

- **Positive:** at `pr` the user approves a plan and merges a pull request that has been checked,
  evaluated and reviewed. A teammate without the plugin has the same guard. Every paid run a
  harness script starts has a cap. A project that sets nothing sees no change in its prompts.
- **Negative / accepted trade-offs:**
  - The guard can be got round (item 9). Without a rule on GitHub, nothing else protects main.
  - The guard asks when it cannot read a push. That is no breach of R8: the work goes on with one
    keypress. In a run nobody watches, though, it waits. A Claude who joins the push to other
    commands meets this, so the skills say to push alone.
  - When the guard's script is missing, any command that contains the word "push" or "merge" asks, such
    as `git stash push`.
  - Work and review replies are public before the user has seen them. A pull request can be
    closed, but not unseen.
  - Claude judges whether its own fixes need the final review, and may be too kind. The ratings on
    the pull request let the user see that and ask for the review before the merge.
  - A pull request can cost up to $105 by default: $15 for the evaluator and $90 for reviews. The
    building itself has no cap (ADR-0027).
  - A criterion that passed in round 1 is not tried again after later fixes. `scripts/check` and
    the review cover those.
  - The evaluator runs the project's code on the user's machine, as the author session does. The
    clone protects git's state, not the rest of the disk. Auto mode's classifier is the guard
    there. Where auto mode is not available, commands are denied, and the result is
    `could-not-check`.
  - The guard holds a second copy of the command reader in `pre-bash-git.sh`, since it must run
    without the plugin. The same test cases run against both.
  - Every Bash call starts one more small shell.
- **Invariants this protects:** Claude never merges, tags or pushes main without a yes (R1). No
  checkpoint is pushed. The push rule is never gone without the guard's hook in place. At `ask`
  the prompts are as before. No paid run starts without the project's pin (R4), and none without
  a cap. A run that failed, was capped or did not happen never reads as a pass (R6). No model or
  effort is named in the plugin (R9).

## References

- `plugin/template/.claude/yotamake/`: `push-guard.sh`, `evaluate.sh`, `model-run.sh`,
  `pr-review.sh`, `project.conf`
- `plugin/template/.claude/settings.json`, `plugin/install.sh`, `scripts/test-install.sh`,
  `scripts/test-hooks.sh`, `scripts/consistency.mjs`
- `plugin/hooks/pre-bash-git.sh` (the command reader, the commit gate)
- `plugin/reference/autopilot.md`, `integrate.md` and `pr-review.md`;
  `plugin/skills/simple-session/`, `multi-session/`, `spec/`, `setup/` and `doctor/`
- [ADR-0006](./0006-commit-stop-by-project-hook.md) (an earlier design, never built, for a project
  hook that asks)
- Claude Code documentation, read 2026-12-25: hooks ("PreToolUse decision control", "Block the
  action when a hook fails"), permissions ("Precedence among rules, hooks, and mods"), permission
  modes
