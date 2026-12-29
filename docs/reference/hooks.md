---
kind: reference
status: current
updated: 2026-12-29
owns: [hooks, ask-rules, run-log]
---

# Hooks

How the harness's hooks and `ask` rules work: what each one blocks, how the `Stop` gate and
the commit gate decide, and what gets past them. Each rule in `CLAUDE.md` and what enforces
it is in [rules-and-enforcers.md](./rules-and-enforcers.md). How the hooks fit with
the other parts is in [design.md](./design.md). The [README](../../README.md) has a line per hook, and
each skill's `SKILL.md` owns its own rules.

## Hooks in one paragraph

The plugin's hooks live in `plugin/hooks/`, registered in `hooks.json`. Some block one action
as it happens: an edit on the main branch, an edit or read of a protected file, a git command
with `--no-verify`. Two gate a step: the `Stop` hook and the commit gate ask one step
evaluator, `steps.mjs`, which reads the step order from `steps.json` and the session's event
log (ADR-0019). The `Stop` hook also keeps an autopilot run going (ADR-0020). One only records: it logs each start and stop of an agent, for the status view
(DDR-0002). Beside them, the repository's `.claude/settings.json` puts risky git commands
under `ask` (not `git commit`, which the commit gate covers), and `.githooks/pre-commit` runs `scripts/check --staged`. At `Autonomy: pr` a project hook,
the [push guard](#the-push-guard), takes the place of the `ask` rule for push. A hook that cannot
decide lets the action through, except the push guard, which asks. One that cannot tell whether a
small change goes without the harness keeps the main-branch rule.

```
  Edit / Write ──► post-edit-mark ──►  yotamake-events  ◄── record-event (reviews, prompts)
  scripts/check passes ──────────────► yotamake-check-passed
  end of turn, git commit ──► steps.mjs (steps.json + events + stamp) ──► block or allow
  autopilot.mjs ──► yotamake-autopilot ──► end of turn: send back or allow

  agent starts, stops ──► record-event ──► yotamake-runs (no gate reads it)
```

## How it works

### The check stamp and the event log

When `scripts/check` passes (not with `--staged`), it touches `yotamake-check-passed` in the
git directory. A run in which no check ran (an empty gate, as in a lite install before
`/yotamake:setup`) writes no stamp and says so. When Claude edits a file with Edit or Write, a
hook appends an edit event to `yotamake-events` there: one JSON line per event, with the
session, the HEAD and the stamp it saw. Git-ignored files are not logged, and a doc edit is
marked as one. The hook reads which files are docs from the `docs` globs in
`.claude/yotamake/project.conf`, a copy of the `Docs-only` line
([ADR-0007](../decisions/adr/0007-facts-hooks-read-in-project-conf.md)); without them it uses the
default rule (files under `docs/`, and Markdown at the root other than `CLAUDE.md`). The log
keeps only its newer half once it passes 512 KB.

### The run log

When an agent (a subagent) starts or stops, `record-event.sh run` adds one JSON line to
`yotamake-runs` ([DDR-0002](../decisions/ddr/0002-agent-run-log.md)). The file is
in the common git directory, which all worktrees share, so the runs of an isolated agent
outlive its worktree. Like the other events, runs are logged only where `scripts/check`
writes the stamp. No gate reads this log, so it cannot change what a gate decides.

```json
{"event":"start","t":"2026-12-22T09:15:02.123Z","session":"<session id>","agent":"<agent id>","type":"Explore","worktree":"/path/to/worktree"}
{"event":"stop","t":"2026-12-22T09:17:40.456Z","session":"<session id>","agent":"<agent id>","type":"Explore","worktree":"/path/to/worktree"}
```

- **What writes a line:** `SubagentStart` writes a `start`, and `SubagentStop` a `stop`. An
  agent stopped with the `TaskStop` tool fires no `SubagentStop`, so the end of that tool call
  writes the `stop`. That line has no `type`. A `TaskStop` of anything else, such as a
  background shell command, writes nothing.
- **How to read it:** a run goes from a start to the next stop with the same `agent`. A resumed
  agent keeps its id, so a later start is a new run. Take the worktree from the start: a stop
  names the folder its hook ran in, which can be another one.
- **What it leaves out:** the agent's messages, its transcript path and its task description.
- **Size:** once the file passes 512 KB it is renamed to `yotamake-runs.1`, replacing the older
  one, and the next line starts a new file. A run can start in one and stop in the other, so
  read both, `.1` first. Agents start in parallel, so the file is never rewritten in place:
  that could lose a line another agent was adding.

### The Stop gate

Claude cannot end a turn with unchecked code. When Claude ends a turn, a `Stop` hook asks the
step evaluator (`plugin/hooks/steps.mjs`), which reads the `stop` row of `steps.json`
([DDR-0007](../decisions/ddr/0007-what-a-commit-needs.md), item 1): if this session's last
code edit came after the last passing check, the hook blocks once and tells Claude to run the check. A
second stop goes through, so Claude can still stop to ask a question. A turn that edited no
code, such as a question or a docs-only change, is never blocked, and neither is a repository
whose `scripts/check` does not write the stamp (one set up before 0.15.0). Edits a subagent
made (its events carry an `agent_id`) do not count for the stop, so a background agent's edits
do not block the main conversation's turns; the commit gate below still counts them. When the
evaluator cannot read its input, the log or git, the turn ends.

### The run rule

Claude cannot let its own autopilot run end by accident. The same `Stop` hook sends Claude back
([ADR-0020](../decisions/adr/0020-autopilot-run-with-an-owner.md), items 3 to 6) when all of these
hold:

- this conversation owns the run in the worktree it works in, and the run is not marked stopped;
- the effort's `README.md` says `Autopilot: on (<date>)`, and its `plan.md` has a ready session;
- the hook input has `background_tasks`, and the list is empty. A running agent means Claude is
  waiting, not stopping;
- Claude has not been sent back three times already with `plan.md` unchanged (`sendBacks` in
  `steps.json`). Any change to the plan starts the count again, and so does resuming the run. Three
  is under Claude Code's own cap ([probes](#what-claude-code-tells-the-hooks)), so this rule ends a run
  that gets nowhere before Claude Code does.

The message names the effort's folder and the session, and gives the command that stops the run.
This rule ignores `stop_hook_active`; the check rule above still blocks once. When both apply,
one message says to run the check and then go on with the run. When a file or the input cannot
be read, or the count cannot be saved, the turn ends. An agent's own stop fires `SubagentStop`,
which this hook does not run on.

The run is in `yotamake-autopilot`, a JSON file in the worktree's git directory:

| Field | What it holds |
|---|---|
| `folder` | The effort's working folder, as a full path |
| `owner` | The session id of the conversation that owns the run |
| `branch`, `base` | The mother branch, and the commit the run started from |
| `attempts` | The number of attempts at each session, by its id |
| `sentBack` | A hash of `plan.md` and how often Claude was sent back while it stayed the same |
| `stopped` | Why the run was stopped, or null |

Claude writes it only with `plugin/hooks/autopilot.mjs`, run inside the worktree. The command
takes the owner from `CLAUDE_CODE_SESSION_ID`. Without that variable `start`, `resume`,
`attempt` and `reset` refuse and say so. When it refuses, it exits 1 and changes nothing.

| Command | What it does |
|---|---|
| `start <folder> [<commit>]` | Starts a run on the branch checked out, from its commit, or from `<commit>` when the run file was lost. It refuses when `README.md` does not say autopilot is on, when another run is not stopped, or when this effort already has a run on this branch that has not landed |
| `resume <folder>` | Makes this conversation the owner and unmarks a stopped run. It keeps the first commit and the attempts, and says why the run was stopped. It refuses on another branch, and when the run has landed |
| `attempt <S1>` | Counts an attempt at a session, or at `close-out`, and refuses a third. Only the owner can |
| `reset <S1>` | Forgets a session's attempts, once the user has answered. Only the owner can |
| `stop "<reason>"` | Marks the run stopped. Any conversation can. `landed` says its work is committed |
| `show` | Prints the run, with the commit it started from, and the next session or why none is ready |

**What may go in the reason:** a word or short phrase that names the kind of stop, such as
`finished`, `user turned it off` or `security-sensitive action in S3`. It is one line of at most
80 characters. Never quote the conversation or put a secret in it
([R15](./requirements.md)): the details go in the effort's `log.md`. The command checks only the
length and the single line.

### The commit gate

Claude cannot commit before the check and the review. The Bash hook asks the same evaluator
about each `git commit`, by the `commit` row of `steps.json`
([DDR-0007](../decisions/ddr/0007-what-a-commit-needs.md)). It refuses the commit,
and names what is missing and how to fix it, unless `scripts/check` passed after the last edit, code or
doc, and both `/simplify` and `/code-review` ran in the review window. A review counts when it
came after the window's first code edit. The window starts at the later of the last commit and
the last user prompt before the last code edit, so fixes made in the review's own turn count
as reviewed, and a change asked for in a later turn needs a new review. A hook records each
review: a Skill call by Claude, or the command typed by the user (exact names only; a plugin's
`x:simplify` is another skill). Another records each user prompt.

Two kinds of prompt come from Claude Code and not from the user: the notice that a background agent
finished, and the report a subagent hands back. If they counted, a fix made after an agent answered
would start a new review window, and a reviewed change would need a second review. No field in the hook
input tells them apart, so the hook goes by how the text starts: `<task-notification>` or
`<agent-message `. The list is `MACHINE_PROMPTS` in `steps.mjs`, and `record-event.sh` mirrors it. A
kind that is not in the list counts as the user's, so a gap costs an extra review, never a missed one.

Two moves of HEAD start no new window
([DDR-0007](../decisions/ddr/0007-what-a-commit-needs.md), item 3): one that adds only
checkpoint commits, and one back to an ancestor. So when an autopilot run squashes its
checkpoints with `git reset --soft`, the effort's commit still needs its review. The evaluator
sees a commit only as a change of HEAD between two events, or since the last one, and asks
`git log` which commits the move added. One ordinary commit among them starts a new window. So
does a commit git no longer has. A checkpoint is a commit whose message has a line that starts
with `Review-skipped: checkpoint`.

Two cases need the check but no review: a branch
whose changes against the main branch are all docs (untracked files count, so a code file
about to be `git add`ed is seen), and a commit message with a `Review-skipped: <reason>`
trailer line. The gate accepts any reason; the refusal names five:
`trivial` for a trivial branch, `release bump` for the version bump commit, which comes
after the review, `pr-review` for a commit that answers a finding of the pull request
review ([DDR-0009](../decisions/ddr/0009-one-approval-to-a-reviewed-pull-request.md)), `checkpoint` for a
checkpoint, of an autopilot run or of a single session the evaluator tries, and `no harness` for a
small change made without the harness. The gate and the window rule read these lines with the same function. The hook reads the message from `-m`, `--message`, `-F`/`--file` and the
`"$(cat <<'EOF' … EOF)"` form; one it cannot read counts as having no trailer. A commit that
finishes a merge is not gated, nor is `git merge`. When the evaluator cannot read its input,
the log or git, the commit goes through, and nothing else asks: `git commit` is under
`allow` ([ADR-0021](../decisions/adr/0021-stop-points-and-push-guard.md)).

### What Claude Code tells the hooks

The gates, the run rule and the push guard rest on what these probes saw. A new version of Claude Code could change
any of it.

For the gates (2026-11-18, Claude Code 2.1.327, and 2026-11-20 for the hand-back):

- A Skill call by Claude fires `PreToolUse`, with the skill's name in `tool_input.skill`. A built-in
  skill has no prefix, and a plugin's is `<plugin>:<name>`. A command the user types fires
  `UserPromptExpansion` instead, with the name in `command_name`.
- A subagent's hook calls carry its parent's `session_id`, plus an `agent_id` and `agent_type`. This
  holds for the fork `/code-review` starts too.
- `cwd` does not follow a `cd` in Bash. A subagent has its own only with `isolation: worktree`.
- A Bash command that fails fires `PostToolUseFailure`, not `PostToolUse`.
- `/simplify` runs inline and Claude applies its fixes afterwards. `/code-review` forks, and Claude
  fixes its findings when the fork ends. So after a fix, the last review is older than the last edit.
- A subagent's report reaches the conversation as a prompt that starts `<agent-message from="…">`, and
  `UserPromptSubmit` fires for it.

For the run rule (2026-12-25, Claude Code 2.1.358, headless runs with Haiku and a hook that logged
every event):

- A `Stop` hook that exits 2 sends Claude back, also when `stop_hook_active` is true. With a tool call
  in most turns, 11 blocks in a row all worked.
- Claude Code has a cap of its own, 8 blocks in a row without a tool call: it ended the turn at the
  ninth. Any tool call resets the count, and `CLAUDE_CODE_STOP_HOOK_BLOCK_CAP` changes the cap.
- After a few identical messages, Claude refused the instruction twice and read the hook's source.
- While a background agent runs, the `Stop` input lists it in `background_tasks`, with `type` `subagent`
  and `status` `running`. After its report the list is empty.
- `PostToolUse` and the later `Stop` carry one `session_id`. It stays the same after `--resume` and
  `/compact`, and changes with `--fork-session`. A Bash command sees it in `CLAUDE_CODE_SESSION_ID`,
  which by the documentation changes on `/clear`.
- Not probed: an interactive conversation, automatic compaction, and `/clear`.

For the push guard (2026-12-25, Claude Code 2.1.358, headless runs with Haiku against a local bare
repository, with the hook in the project's `.claude/settings.json`). A headless run denies what would
prompt, so "asks" means a denial there.

| The hook, and the rules | Default mode | Auto mode |
|---|---|---|
| Says "ask", with no allow rule | asks, as with no hook | asks |
| Says "ask", with `Bash(git push:*)` or `Bash` allowed | asks | asks |
| Says "allow", with no allow or `ask` rule | runs | runs |
| Says "allow", with an `ask` rule on push | asks | asks |
| Says nothing, with no rule | asks | runs, also for `main` |
| Its script is missing, or it exits 1 with no output (push allowed) | runs | runs |
| It passes its timeout (push allowed) | runs | not probed |
| The guard's hook command, its script missing (push allowed) | asks | asks |
| The same, with a script that prints and then fails | not probed | asks |

- `"onFailure": "block"` on a hook refused the call after an exit 1 and after a timeout. Versions before
  2.1.295 do not have it.
- A project's own allow rules are ignored in a folder the user has not trusted. Its hooks ran.
- Not probed: the prompt in an interactive conversation, where the documentation says a hook's "ask"
  shows it, and the `acceptEdits`, `plan` and `dontAsk` modes.

An agent can call `/simplify` and `/code-review`, but `/simplify` ran there without its parallel
reviewers (2026-11-12, Claude Code 2.1.322). So the main conversation runs the review of an autopilot
run.

### Stop points: the ask rules

Stop points are enforced, not just asked for. The skills stop before commit, version bump,
merge and deploy; at `Autonomy: pr`, one earlier approval covers the commits and the push of its
branch. The repo's settings also put `git merge`, `push`, `rebase`,
`reset --hard` and `tag` under `ask`, so Claude Code asks every time, whatever a skill says (at `pr`, not for push: see below).
Add your deploy command there too. `git commit` is under `allow`, so it does not prompt: the
skill has already asked, and the commit gate above refuses a commit before the check and the
review ([ADR-0021](../decisions/adr/0021-stop-points-and-push-guard.md)). Older versions put it
under `ask`; the installer removes that rule when it merges the settings. The only other rule it
removes is the one for push, at `Autonomy: pr` ([the push guard](#the-push-guard)). To keep the prompt, put `Bash(git commit:*)` under `ask` in
`.claude/settings.local.json` or your user settings. An `ask` rule wins over a matching `allow` rule, including
a broad one such as `Bash(git:*)` and one from a higher-priority settings source (tested
2026-10-28 with Claude Code 2.1.312, in the same file and across sources). Cutting or
switching branches with `git switch`, staging files and a fast-forward pull are under
`allow`, so they do not prompt. `git switch` with `-f`, `--force`, `--discard-changes`, `-C`
or `--force-create` first in its options is under `ask`, since it drops uncommitted work or
resets a branch. Listing branches with `git branch` is under `allow`, but `git branch` with
`-D`, `-f`, `--force`, `-M`, `-C` or `--delete` first is under `ask`, since it deletes, moves
or overwrites a branch. The rules match from the start of the command, so the same flag later
on is not caught.

### The push guard

At `Autonomy: pr`, one approval covers pushing the work's branch, so an `ask` rule for every push
would be in the way: a hook cannot lift one. The installer takes `Bash(git push:*)` out of
`.claude/settings.json`, and `.claude/yotamake/push-guard.sh` decides instead
([ADR-0021](../decisions/adr/0021-stop-points-and-push-guard.md)). It is a
project hook on Bash, so it works without the plugin. It never refuses a call.

| The Bash call, at `pr` | Answer |
|---|---|
| One [plain push](#a-plain-push) of an approved branch, alone in its call | Goes ahead. In auto mode the guard says nothing, so Claude Code's classifier still reads what it holds. In `default`, `acceptEdits`, `dontAsk` and `bypassPermissions` mode it says "allow". In `plan` mode, or one it does not know, it says nothing and Claude Code decides |
| Any other push: the main branch, another branch, a tag, a deletion, a force push, or one joined to other commands | Asks, with the reason |
| A `gh pr merge` | Asks |
| Has the words `git` and `push`, in upper or lower case, but cannot be read, such as `"$GIT" push`, or a git or Node call fails | Asks |
| Anything else, such as `git stash push` or a commit message that names `git push` | Nothing |

At `ask` the guard says nothing about a push while the `ask` rule, or a `deny` one, is there. When
both are missing, every push asks. It says nothing about `gh pr merge` there.

**Finding a push.** The guard reads a command as the [Bash hook below](#no-skipped-hooks-no-commits-on-main)
does, and also looks inside `$(…)` and backticks. The text of a quoted argument or a heredoc is not a
command, unless a shell runs it.

#### A plain push

A push goes ahead without a question only when all of these hold. Any other asks.

- **It is the only command in the call.** Allowed around it are `cd <path> &&` before it, and `2>&1`
  and one `| tail` or `| head` with a line count after it. Any other command would be covered by the
  same "allow", and an earlier `git switch` would change what is pushed.
- **Its options are harmless.** Before `push`, only `-C <path>`. After it, only `-u`, `--set-upstream`,
  `-v`, `--verbose`, `-q`, `--quiet`, `--progress` and `--porcelain`. So `-f`, `--force*`, `--all`,
  `--mirror`, `--tags` and `--delete` ask.
- **It is in this project's repository:** the same git common directory as `$CLAUDE_PROJECT_DIR`, with
  `autonomy` at `pr` there, and no variable such as `GIT_DIR` set that points git elsewhere.
- **The remote is git's own choice.** It is left out, or is the name git would choose for the branch:
  `branch.<b>.pushRemote`, else `remote.pushDefault`, `branch.<b>.remote`, `origin`. A URL or a path
  asks, and so does a name with no address in git's settings.
- **It sends one approved branch to its own name.** The refspec is left out, `HEAD`, `<b>`, `HEAD:<b>` or
  `<b>:<b>`, at most one, where `<b>` is a local branch approved in this worktree and not the main branch.
  Without a refspec, or with `HEAD`, `<b>` must be checked out. No tag has the same name. The main branch is
  `main-branch` in `project.conf`; without that key, `main`, `master` and the one `CLAUDE.md` names all
  count.
- **Git's settings do not redirect it.** `push.default` is unset, `simple` or `current`;
  `remote.<r>.push`, `remote.<r>.mirror` and `push.pushOption` are unset; `push.followTags` and
  `submodule.recurse` are not true; `push.recurseSubmodules` is unset, `no` or `check`. With
  `push.default` at `upstream`, for example, `git push origin feat` updates main when `feat` tracks
  `origin/main`.
- **It sends no checkpoint.** No commit of `<b>` that is on none of the remote's branches has a line that
  starts with `Review-skipped: checkpoint`.

#### The approval and the installer

**The approval.** `push-guard.sh approve <branch>` adds the branch and the time to
`yotamake-approval` in the worktree's git directory, so an approval counts in that worktree only.
It refuses the main branch, a branch that does not exist, and any branch when `autonomy` is not
`pr`. It also drops the lines of branches that are gone. `revoke [<branch>]` removes one line or all, and
`show` prints them.

**When the guard is missing.** Claude Code lets a call through when a hook's script is missing or
fails, so the command in `.claude/settings.json` holds the fallback: it asks when the script
fails or prints anything but a decision. It looks only at calls with the word "push" or "merge", so
without the script a `git stash push` asks too. It sets no `timeout` and no `onFailure`: the guard reads
only local files and git, never the network.

**The installer** reads `autonomy` from the project's `project.conf` on each run, so run it again
after a change. At `pr` it removes that one rule, and only when the guard is the harness's own copy
and its hook is in the settings unchanged, with `disableAllHooks` not on there; otherwise it keeps the
rule and says why. At `ask` it
puts the rule back. Other push rules, and `.claude/settings.local.json`, are left alone.

### No edits on the main branch

A hook refuses Edit and Write while the file's repository is on its main branch
(`main-branch` in `.claude/yotamake/project.conf`, else the `Main branch` line in
`CLAUDE.md`, else `main` or `master`). Claude has to cut a branch first, even when a skill did
not fire. Files outside a repository are not affected, nor are git-ignored ones (such as a
multi-session `.scratchpad/` folder). A repository that works on main on purpose opts out
with an empty file at `.claude/yotamake/allow-edits-on-main`. The protected-paths list stops
Claude creating it with Edit or Write; a person makes it.

**A small change without the harness**
([DDR-0005](../decisions/ddr/0005-small-changes-without-the-harness.md)) may be made on the main branch.
When Claude calls the `without-harness` skill, `record-event.sh` logs a `without-harness` event in
`yotamake-events`. The edit hook then lets that conversation edit there until the user's next prompt.
The commit hook lets it commit there after that prompt too, since the prompt may be the user's yes,
until HEAD moves or the user sends another. This works also where `scripts/check` writes no stamp. A subagent's call, and one in a worktree with an autopilot run under way, are not
logged. When the log cannot be read, the edit is refused as usual. The Stop gate and the commit gate
do not change.

### No reading secrets

The same protected-paths hook also runs on Read, so a protected file such as `.env` or a key
does not land in Claude's context. The `!` exceptions, such as `.env.example`, can still be
read. A project that wants Claude to read a listed file takes its line out of the list, which
lets Claude edit it too.

### No skipped hooks, no commits on main

A hook on Bash refuses any git command with `--no-verify` (or `git commit -n`), so Claude
cannot step past the gate, even in a repository that opted out above. A person who wants to
skip it runs the command themselves with `! <command>`. The same hook refuses `git commit`
while the repository is on its main branch, read as above, unless a merge is being finished,
the repository has no commits yet, or it opted out. It reads the command with a small
quote-aware parser and follows `cd <dir>` and `git -C <dir>`; text inside quotes, such as a
commit message, does not count. It skips shell keywords and wrappers in front of git (`{`,
`if`, `then`, `do`, `!`, `time`, `env`, `nohup`, `command`, `exec`), and reads the script
given to `bash -c` or `sh -c` the same way. A command it cannot read goes through.

### The pre-commit hook in a clone

A person's commit passes the same gate as Claude's, with one catch: `core.hooksPath` is a
local git setting and is not cloned. The project's `SessionStart` hook sets it at a
teammate's first Claude Code session in the clone, with or without the plugin loaded, and
says so in one line. A teammate who never opens Claude Code there must run
`git config core.hooksPath .githooks` themselves. CI covers everyone.

### The per-file check

`post-edit-check.sh` runs the first line of `post-edit-checks.conf` that matches the edited file. It
skips files git ignores, so a project's build output is left alone whatever its folder is called. It
also skips `node_modules`, `dist`, `.venv` and `vendor` folders when they are committed. A failing
check does not undo the edit: it shows Claude the output.

### Worktrees

Every hook acts on the repository of the file being edited, else on the session's own
directory (the `cwd` in the hook's input), and only then on `CLAUDE_PROJECT_DIR`, which stays
at the main checkout after `EnterWorktree`. So the protected-paths list, the per-file checks,
the `Stop` gate and the upgrade notice work the same in a linked worktree (DDR-0001). The
`Stop` gate also looks in the repository's other worktrees, so an edit made by absolute path
into a linked worktree from the main checkout still needs a passing `scripts/check` in that
worktree. In a linked worktree, `session-context.sh` also lists the efforts in the main
worktree's `.scratchpad/`, by full path, because a worktree has no copy of that git-ignored
folder.

## Known gaps and concerns

What the hooks do not cover. The main-branch, protected-paths and edit-marking hooks watch
Edit, Write and NotebookEdit only (the protected-paths hook Read too, but not Grep). The Bash
hook above watches git commands only. A shell command gets past them: `sed -i`,
`echo > .env`, `touch` on the opt-out file, or a code change made from the shell, which
neither the `Stop` hook nor the commit gate sees (a known limit, ADR-0019). Claude Code's own
permission prompt for Bash is the guard there. The commit gate sees that a review skill was
called, not that its findings were fixed, and it trusts the reason in a `Review-skipped:` line. A new
change made in the same turn, after the review, passes unreviewed. A review counts for the worktree of
the hook's `cwd`, whatever it read. The `ask` rules are separate, and `git -C . commit`
still asked in a test (one run, Claude Code 2.1.312).

The push guard stops mistakes, not bad faith. A git alias, a script that pushes, a call to
GitHub's API, a push started inside another program (such as `python3 -c`), or a remote whose
address was changed gets past it, and Claude could write the approval itself. A rule on GitHub that protects the main branch is the real backstop. A call is
also not seen when the word "push" is split up, as in `git pu""sh`, and `git send-pack` and a push
in `npx -c` are not recognised. A push started with the Monitor tool meets a `Bash` hook only from
Claude Code 2.1.314 on. A person who sets
`disableAllHooks` in their own settings has no guard, and at `pr` no `ask` rule for push. The
guard was tested with made-up hook input; what was probed in Claude Code is
[above](#what-claude-code-tells-the-hooks).

Nothing checks that a change made without the harness is small: Claude judges it. The user's prompt
ends the exception only in the worktree the conversation is in, so one sent after Claude moved to
another worktree leaves it open in the first. The `no harness` line waives the review for the whole
commit, so only the skill's text keeps other work out of it. A commit logs no event, so HEAD moving
away and back is seen only when something was logged in between; the second prompt ends it anyway.

The run log holds only what Claude Code reports to hooks. An agent that ends any other way
leaves a start with no stop (DDR-0002). Not tested: an agent the user interrupts, one that
fails, and a session that crashes with agents running.

The run rule covers only turns that end while a session is ready. A turn lost during close-out or
the review is not sent back, nor is one that ended on an API error or a usage limit, where no
`Stop` hook runs. A background task that never ends, such as a development server, looks like
waiting. The hook looks for a run only in the worktree of the conversation's current directory.
The cap and the owner were tested with made-up hook input; in a real conversation only the
probes [above](#what-claude-code-tells-the-hooks) were run.

## Key files

| File | What it holds |
|---|---|
| `plugin/hooks/hooks.json` | Which hook runs on which tool call or session event |
| `plugin/hooks/steps.json` | The steps each gated action needs, in order |
| `plugin/hooks/steps.mjs` | The step evaluator: logs events and agent runs, decides, classifies docs |
| `plugin/hooks/plan.mjs` | The parser of an effort's `plan.md`, which the run rule and the status view use |
| `plugin/hooks/run-file.mjs` | The autopilot run file, and the run rule |
| `plugin/hooks/autopilot.mjs` | The command that writes the run file |
| `plugin/hooks/lib.sh` | Shared by the bash hooks: reads the hook input and `project.conf` |
| `.claude/settings.json` | The `ask` and `allow` rules, the project `SessionStart` hooks, and the push guard's hook with its fallback |
| `.claude/yotamake/push-guard.sh` | The push guard, and the command that records an approval |
| `.claude/yotamake/protected-paths.conf` | Files Claude may not read or edit |
| `.claude/yotamake/project.conf` | The facts the hooks read: the main branch, the doc paths and `autonomy` |

## Where to go next

| You want | Read |
|---|---|
| Each `CLAUDE.md` rule and what enforces it | [rules-and-enforcers.md](./rules-and-enforcers.md) |
| Why stop points are `ask` rules, `git commit` is not, and a hook guards pushes at `Autonomy: pr` | [ADR-0021](../decisions/adr/0021-stop-points-and-push-guard.md) |
| What one approval covers at `Autonomy: pr` | [DDR-0009](../decisions/ddr/0009-one-approval-to-a-reviewed-pull-request.md) |
| Why agent runs have a log of their own | [DDR-0002](../decisions/ddr/0002-agent-run-log.md) |
| Why a run is kept going, and who owns it | [ADR-0020](../decisions/adr/0020-autopilot-run-with-an-owner.md) |
| Why a run parks, and saves checkpoints | [DDR-0008](../decisions/ddr/0008-autopilot-parks-and-checkpoints.md) |
| When a small change may go without a session | [DDR-0005](../decisions/ddr/0005-small-changes-without-the-harness.md) |
| Why the gates read a step table | [ADR-0019](../decisions/adr/0019-one-step-evaluator.md) |
| Why a commit needs what it needs | [DDR-0007](../decisions/ddr/0007-what-a-commit-needs.md) |
| Why hooks read facts from `project.conf` | [ADR-0007](../decisions/adr/0007-facts-hooks-read-in-project-conf.md) |
| How the hooks behave in worktrees | [DDR-0001](../decisions/ddr/0001-parallel-sessions-in-worktrees.md) |
| To change a hook | [changing-the-harness.md](../guides/changing-the-harness.md) and `scripts/test-hooks.sh` |
