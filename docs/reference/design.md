---
kind: reference
status: current
updated: 2026-12-29
owns: [design]
---

# Design

What the parts of the harness are, what each one hides from the others, and how they work together
now. It stays high level: each part links to the doc that owns its detail. The rules a change must
follow are in [CLAUDE.md](../../CLAUDE.md), **Architecture**. The reasons are in the
[decision records](../decisions/README.md). What must stay true whatever the design is in
[requirements.md](./requirements.md), and the words used here are in the [glossary](./glossary.md).

## The design in one paragraph

Yotamake gives a repository a working method. **Skills** tell Claude the method, **hooks** refuse or
ask when a step is missed, and **`scripts/check`** is the one gate that Claude, git and CI all run. The
skills and most hooks come in a plugin, installed once per machine. An **installer** copies the rest into
each repository: the project's facts, its gate, and the few scripts that must work without the plugin.
What happened in a session is kept in small files in the git directory, so that a hook judges what
Claude did, not what it says.

```mermaid
flowchart LR
  subgraph plugin["The plugin (plugin/)"]
    skills["skills/ and reference/<br/>the method"]
    hooks["hooks/*.sh<br/>enforcement"]
    steps["steps.mjs and steps.json<br/>step evaluator and step order"]
    status["status/<br/>the status view, read-only"]
    install["install.sh and template/"]
    hooks --> steps
    status --> steps
    skills --> status
  end

  subgraph repo["Each repository"]
    claudemd["CLAUDE.md<br/>project facts"]
    conf[".claude/yotamake/*.conf<br/>facts and settings for hooks"]
    check["scripts/check<br/>the one gate"]
    callers[".githooks/pre-commit<br/>and the CI workflow"]
    settings[".claude/settings.json<br/>ask rules, project hooks"]
    scripts[".claude/yotamake/*.sh<br/>session scripts, push guard, paid runs"]
  end

  state[("git directory<br/>stamp, logs, run file")]

  install -.->|copies| repo
  skills -->|read named sections| claudemd
  skills -->|run| check
  callers -->|run| check
  hooks -->|read| conf
  settings -->|runs| scripts
  scripts -->|read| conf
  check -->|stamps a pass| state
  steps <-->|log and judge| state
```

## The parts

| Part | What it is for | What it hides from the others |
|---|---|---|
| Skills, `plugin/skills/` | The method, one folder per skill | How a kind of work is done. Others name a skill's step by its heading |
| Reference texts, `plugin/reference/` | Text that several skills share, or that few sessions need | Paths most sessions never take, so the skills stay short |
| Bash hooks, `plugin/hooks/*.sh` | Meet each event of Claude Code, and block or let through | The form of the hook input, and how to find the git command in a shell line |
| Step evaluator, `steps.mjs` with `steps.json` | Logs what happened, and says which steps are missing | The log's format, the review window, and what counts as a doc. A hook only gets the missing steps |
| Autopilot run, `run-file.mjs` and `autopilot.mjs` | Knows which conversation owns a run, and when to send it back | The run file. Claude changes it only through the command |
| Plan parser, `plan.mjs` | Reads the sessions in a `plan.md`, and which are ready | The plan's Markdown |
| Status view, `plugin/status/` | Shows where the work stands | Where all the state is. One collector reads it, and the text and the page show its model |
| Installer, `install.sh` with `template/` | Sets up or refreshes a repository | Which files belong to the harness, and how settings are merged |
| Project scripts, `.claude/yotamake/*.sh` | What must work without the plugin | Each its own job. `model-run.sh` hides how a paid run is started, capped and checked |
| The gate, `scripts/check` | All the project's checks behind one command | The project's stack. Callers see only `PASS`, `FAIL` and the stamp |

`CLAUDE.md` is the interface between the method and a project: skills read facts only from its named
sections ([ADR-0002](../decisions/adr/0002-project-facts-in-named-claude-md-sections.md)). Hooks and scripts
read a copy of a few of them from `project.conf`
([ADR-0007](../decisions/adr/0007-facts-hooks-read-in-project-conf.md)).

Two parts serve only this repository: `plugin/evals/`, paid tests of the skills, and `site/`, the landing
site. No other part needs them.

## The main flows

### A session, from request to merge

1. At the start, project hooks set git's hooks path, if nothing else uses it, and tell Claude the branch and the
   active efforts. Plugin hooks add a line when the harness is out of date or toki is installed.
2. `simple-session` sizes the change and cuts a branch. Work too big for one session goes to
   `multi-session`, which splits it and keeps a working folder.
3. **Design comes before code.** The skill looks for code to reuse, and stops to ask when the change
   would break the **Architecture** section, a requirement or a decision. For a major choice it compares two
   designs first ([module-design.md](../../plugin/reference/module-design.md)).
4. Claude edits code and the doc that owns it, then runs `scripts/check` and the review.
5. At `Autonomy: ask` it reports and waits for a yes to commit. At `pr` the first approval already covers
   the commits, the push and the pull request
   ([DDR-0009](../decisions/ddr/0009-one-approval-to-a-reviewed-pull-request.md)). The merge always waits for
   the user.

A [small change](../decisions/ddr/0005-small-changes-without-the-harness.md) skips the branch and the review,
but not the check.

### The gates on the way

| Moment | What decides | What it wants |
|---|---|---|
| Read or edit a file | `pre-edit-protect.sh` | A file that is not on the protected list |
| Edit a file | `pre-edit-main-branch.sh` | A branch other than main, or a small change |
| After an edit | `post-edit-check.sh`, `post-edit-mark.sh` | Nothing: one runs the project's check for that file and shows Claude a failure, the other logs the edit |
| `git commit` | `pre-bash-git.sh`, which asks the step evaluator; then git's own pre-commit hook | A branch other than main, a passing check after the last edit, and both reviews, unless only docs changed or the message states a waiver; then the fast checks |
| `git push` | An `ask` rule, or at `Autonomy: pr` the push guard | The user's yes, given now or for this branch |
| Merge, rebase, hard reset, tag | `ask` rules | The user's yes |
| End of a turn | `stop-check-ran.sh`, which asks the step evaluator | A passing check after this session's last code edit, and no ready session in this conversation's own autopilot run |
| A push to the server | The CI workflow | Every check |

[hooks.md](./hooks.md) says how each one decides, and what gets past it. A hook that cannot decide lets
the work go on. There are two exceptions: the push guard asks, and the main-branch rule holds when a hook
cannot tell whether a change is a small one.

### An autopilot run

The main conversation drives the run and does not do the sessions itself. It takes the next ready
session from `plan.md`, starts a fresh agent for it, runs `scripts/check` on the result and saves it as
a checkpoint commit. A session that needs the user is parked. The Stop hook sends the conversation back
while a session is ready. At the end the evaluator tries the work, if the project has it on. The
checkpoints then become one change again, which gets one review and one commit. An effort with a committed
folder has no checkpoints: each session is reviewed, committed and pushed.
[ADR-0020](../decisions/adr/0020-autopilot-run-with-an-owner.md) and
[DDR-0008](../decisions/ddr/0008-autopilot-parks-and-checkpoints.md) say why;
[autopilot.md](../../plugin/reference/autopilot.md) has the steps.

### The paid runs

`pr-review.sh` reviews a pull request, and `evaluate.sh` tries each criterion of a spec in a throwaway
clone. Both are off until the project names a model. Claude or a person starts them, never a hook or CI.
Both go through `model-run.sh`, which sets the model and the spend cap, and fails when a run did not do
what was asked. So a failed run never looks like a clean one
([ADR-0022](../decisions/adr/0022-paid-runs-as-capped-project-scripts.md),
[pr-review.md](../../plugin/reference/pr-review.md), [evaluate.md](../../plugin/reference/evaluate.md)).

### Install and refresh

`install.sh` does both, and can be run again at any time. It refreshes harness-owned files, which it knows
by a header line, and copies project-owned files only when they are missing. It merges its entries into
`.claude/settings.json`, and records the plugin's version
([ADR-0001](../decisions/adr/0001-harness-owned-and-project-owned-files.md)). When a new version needs a
change in a project-owned file, the installer does not make it. A session-start hook sees that the
recorded version is older, and Claude offers the [upgrade](../../plugin/reference/upgrades.md).

## Where state is kept

**In the git directory.** Nothing here is committed, so a new clone starts with none of it: the Stop
and commit gates have nothing to judge before the first edit, no push is approved, and the counts are at
zero. Each worktree has its own
files, except where the table says "shared".

| File | Holds | Written by | Read by |
|---|---|---|---|
| `yotamake-check-passed` | Nothing; its time is the last pass | `scripts/check` | Step evaluator, status view |
| `yotamake-events` | Edits, reviews, prompts, and calls of `without-harness` | Step evaluator, for `post-edit-mark.sh` and `record-event.sh` | Step evaluator, for the Stop gate, the commit gate and the main-branch rule; status view |
| `yotamake-autopilot` | The run: its folder, owner, first commit and attempts | `autopilot.mjs`; the Stop hook, for its count | Both of these; the step evaluator, which allows no small change during a run; status view |
| `yotamake-runs`, `yotamake-runs.1` (shared) | Starts and stops of agents | Step evaluator, for `record-event.sh` | Status view. No gate reads it |
| `yotamake-approval` | The branches the user approved for a push | `push-guard.sh approve` and `revoke` | Push guard |
| `yotamake-evaluation.json` | The evaluator's rounds and results | `evaluate.sh` | `evaluate.sh`, to limit the rounds |
| `yotamake-pr-reviews` (shared) | Each start of a review, at `Autonomy: pr` | `pr-review.sh` | `pr-review.sh`, to limit the starts |

Other names that start with `yotamake-` are not state: `yotamake-status-…` is a temporary folder of the
status view, and `chore/yotamake-harness` and `chore/yotamake-upgrade` are branch names.

**Elsewhere.**

| State | Written by | Read by |
|---|---|---|
| `core.hooksPath`, in the clone's git settings | `set-hooks-path.sh`, at install and session start, only when it is empty | git; `doctor` |
| `.claude/yotamake/version` | Installer | `session-upgrades.sh`, `session-tools.sh`, the upgrade steps of the skills |
| `.claude/yotamake/skip`, the paths never to install | The project; the installer, with `--lite` | Installer, `doctor` |
| `project.conf`, `protected-paths.conf` and `post-edit-checks.conf` in `.claude/yotamake/` | The project | Hooks and project scripts; the installer, for `autonomy` |
| `.claude/yotamake/allow-edits-on-main`, an opt-out | A person | The main-branch rule |
| The working folder of an effort, in `.scratchpad/` or `.sessions/` | Claude, by `multi-session` | Claude, `session-context.sh`, the Stop hook, the status view; `evaluate.sh` reads its spec |
| A `Review-skipped:` line in a commit message | Claude | The commit gate; the push guard, for checkpoints |
| A hidden marker in a pull request comment | `pr-review.sh` | `pr-review.sh`, to know which reviews were done |

## With and without the plugin

A clone can be opened by someone without the plugin, or in a cloud session. This decides where a guard
sits.

| Side | What is there | Why |
|---|---|---|
| The repository | `scripts/check`, the pre-commit hook and CI | People who do not use Claude Code need them too |
| | The session scripts | A clone without the plugin most needs its git hook set and the session rule told ([ADR-0004](../decisions/adr/0004-project-session-start-hook-sets-hooks-path.md)) |
| | The `ask` rules and the push guard | The guard replaces a rule in the repository's settings. If it were in the plugin, a teammate without that would have neither ([ADR-0021](../decisions/adr/0021-stop-points-and-push-guard.md)) |
| | The paid scripts | Their model and cap are the project's choice, and a person can run them by hand |
| The plugin | The skills, the step evaluator with its two gates, the main-branch and protected-file rules, the refusal of `--no-verify`, the logs, the autopilot run, the status view | They change together with the method, and reach every project in one update |
| | The upgrade notice | Only the plugin knows its own version |

So without the plugin nothing refuses an unreviewed commit or an edit on main. `CLAUDE.md` then tells
Claude which steps to follow by hand.

## What it relies on in Claude Code

The harness has no control over these. The probes behind them, with dates and versions, are in
[hooks.md](./hooks.md#what-claude-code-tells-the-hooks).

- **Hook events.** They fire before and after a tool call, at a prompt, at the start of a session, when
  an agent starts or stops, and at the end of a turn. Exit 2 blocks, and its message reaches Claude. So
  does what a session-start hook prints.
- **What the input holds:** the `session_id`, an `agent_id` for a subagent's calls, the `cwd`, and the list
  of background tasks. Some prompts are not the user's, and only their first words show it.
- **Permission rules.** `ask` wins over `allow`, also over a hook that says "allow". A hook whose script
  is missing lets the call through, so the push guard's fallback is in the hook's command itself.
- **Names:** the built-in skills `/simplify` and `/code-review`, and the variable
  `CLAUDE_CODE_SESSION_ID`.
- **The `claude` program:** `claude -p` with a spend cap and JSON output, `claude agents --json`, and
  `claude plugin validate`.

CI runs the checks each week on the newest Claude Code. That finds a plugin that is no longer valid. It
does not find a changed hook event, since the hook tests use made-up input.

## Knowledge held in two places on purpose

Mostly, one side must work without the plugin, so it cannot share code with the other. Change both sides
together ([the rule](../guides/changing-the-harness.md#knowledge-held-in-two-places)).

| Knowledge | Places | What keeps them equal |
|---|---|---|
| The format of `plan.md`, and which session is ready | `plan.mjs`; awk in `session-context.sh` | `test-status.sh` compares their answers |
| Finding a git command in a shell line | `pre-bash-git.sh`; `push-guard.sh`, which looks deeper | `test-hooks.sh` gives both the same wrapped forms |
| Reading `project.conf`, in the plugin | `read_fact` in `lib.sh`; `readFact` in `steps.mjs` | `test-hooks.sh` compares them |
| The same, without the plugin | `session-context.sh`, `scripts/check`, `model-run.sh`, `push-guard.sh` | Tests of each alone; nothing compares them |
| The main branch when `project.conf` does not name it | The six files in the two rows above; the push guard protects more names on purpose | One case in `test-hooks.sh` compares two of them; the others have tests of their own at most |
| Project facts | `CLAUDE.md`, the source; `project.conf`, the copy | `scripts/check` here; `/yotamake:doctor` in a project |
| The default rule for docs | `steps.mjs`; the template's `project.conf` | `test-hooks.sh` tries both |
| Which prompts are not the user's | `steps.mjs`; `record-event.sh`, to save a start of Node | `test-hooks.sh` tries them through both |
| What marks a checkpoint | `steps.mjs`; `push-guard.sh` | Tests of each alone |
| A hook's repository, and whether its gate writes the stamp | `lib.sh`; `steps.mjs` | Nothing compares them |
| Harness-owned files | `plugin/template/`; this repository's own copies | `scripts/check` |

## Where to go next

| You want | Read |
|---|---|
| How a hook, gate or guard decides | [hooks.md](./hooks.md) |
| Each rule and what enforces it | [rules-and-enforcers.md](./rules-and-enforcers.md) |
| The status view and its model | [status-view.md](./status-view.md) |
| What to change together | [changing-the-harness.md](../guides/changing-the-harness.md) |
| What is in each folder, and how to install | [README.md](../../README.md) |
