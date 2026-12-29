---
kind: reference
status: current
updated: 2026-12-29
owns: [design]
---

# Design

How the harness takes one change from request to merge, which parts do that, and what each part hides
from the others. It stays high level: each part links to the doc that owns its detail. The rules a change
must follow are in [CLAUDE.md](../../CLAUDE.md), **Architecture**. The reasons are in the
[decision records](../decisions/README.md). What must stay true whatever the design is in
[requirements.md](./requirements.md), and the words used here are in the [glossary](./glossary.md).

## The design in one paragraph

Yotamake gives a repository a working method. **Skills** tell Claude the method, **hooks** refuse or
ask when a step is missed, and **`scripts/check`** is the one gate that Claude, git and CI all run. The
skills and most hooks come in a plugin, installed once per machine. An **installer** copies the rest into
each repository: the project's facts, its gate, and the few scripts that must work without the plugin.
What happened in a session is kept in small files in the git directory, so that a hook judges what
Claude did, not what it says.

## The main flow: one change, from request to merge

Everything in the harness serves this flow. One loop holds it together: **Claude acts, a hook or
`scripts/check` records it, and a gate judges the record.** When a step is missing, the gate names it and
Claude goes back to do it.

```mermaid
flowchart TD
  ask(["You ask for a change"]) --> size{"Step 1: Fits one session?"}
  size -->|no, and you agree| multi["multi-session<br/>splits it into sessions"]
  multi -->|each session| branch
  size -->|yes| branch["Step 2: Cut a branch"]
  branch --> design["Step 3: Design:<br/>reuse code, fit the rules"]
  design -->|conflict| you(["You decide"])
  you --> design
  design --> edit["Step 4: Edit the code<br/>and the doc that owns it"]
  edit --> check["Step 5: Run scripts/check"]
  check -->|fails| edit
  check -->|passes| review["Step 6: Review the whole diff once,<br/>fix, and check again"]
  review --> gate{"Step 7: Commit gate:<br/>checked and reviewed?"}
  gate -->|a step is missing| check
  gate -->|yes| pr["Step 8: Push and<br/>open a pull request"]
  pr --> merge(["Step 9: You approve the merge"])

  log[("The record:<br/>check stamp, event log")]
  edit -.->|recorded| log
  check -.->|recorded| log
  review -.->|recorded| log
  log -.->|judged| gate

  classDef user fill:#fde68a,stroke:#b45309,color:#000
  classDef judge fill:#bfdbfe,stroke:#1d4ed8,color:#000
  class ask,you,merge user
  class gate judge
```

Yellow is you, and blue is the gate. The diagram shows `Autonomy: pr`. At `Autonomy: ask`, you also say yes
before the commit and before the push. In a project without pull requests, step 8 is left out and the merge
is a local one.

Each session starts with hooks that tell Claude the branch and the active efforts. They also set git's hooks
path, if nothing else uses it, and say when the harness is out of date or toki is installed.

| Step | What happens | What backs it up |
|---|---|---|
| 1. Size | `simple-session` estimates the change. For work too big for one session it stops and offers `multi-session` | Only the skill |
| 2. Branch | Claude cuts a branch from main | `pre-edit-main-branch.sh` refuses an edit on main |
| **3. Design** | Before any edit, Claude looks for code to reuse. It stops and asks you when the change would break the **Architecture** section, a requirement or a decision. For a major choice it compares two designs ([module-design.md](../../plugin/reference/module-design.md)) | The skill, and the design read in step 6 |
| 4. Edit | Claude changes the code and the doc that owns it | Hooks log the edit, run the project's check for that file, and show Claude a failure |
| **5. Check** | `scripts/check` runs the checks that match the change, and stamps a pass | `stop-check-ran.sh` sends Claude back once when it ends a turn with unchecked code |
| **6. Review** | `/simplify`, `/code-review` and a design read by a fresh agent. Claude fixes what they find and runs the check again, without a second review | `record-event.sh` logs the two commands, for the commit gate. No gate checks that the design read ran |
| **7. Commit** | Claude commits. The commit is refused on main, or when the check has not passed since the last edit or a review is missing. A branch of docs only needs no review, nor does a commit whose message says why it was skipped. A version bump, where the project has one, is a commit of its own after this | `pre-bash-git.sh` with the step evaluator, then git's own pre-commit hook, which runs the fast checks |
| 8. Push | Claude pushes the branch and opens the pull request | An `ask` rule or the push guard, then CI, which runs every check |
| **9. Merge** | You say yes to this merge, and Claude does it. You can also merge it yourself | An `ask` rule on `git merge`; at `Autonomy: pr`, the push guard asks about `gh pr merge`. At `ask`, only the skill does |

The numbers are this document's own. [`simple-session`](../../plugin/skills/simple-session/SKILL.md) owns the
steps and numbers them differently from step 7 on.

**Where it stops for you.** A session stops when the work is too big, at a design conflict, and at the merge.
What lies between depends on the `Autonomy` line. At `ask`, Claude reports after step 6, and waits for your
yes to commit and to push. At `pr`, your first approval already covers the commits, the push and the pull
request. Claude still stops before the push when something is wrong, such as a check it cannot get to pass
([DDR-0011](../decisions/ddr/0011-claude-merges-on-the-users-yes.md),
[autonomy-pr.md](../../plugin/reference/autonomy-pr.md)).

**Guards that hold at every step.** `pre-edit-protect.sh` refuses to read or edit a file on the protected
list. `ask` rules make Claude Code ask you before a rebase, a hard reset or a tag.

**When a hook cannot decide,** the work goes on. There are two exceptions: the push guard asks, and the
main-branch rule holds when a hook cannot tell whether a change is a small one. [hooks.md](./hooks.md) says
how each hook decides, and what gets past it.

## Variations on the main flow

| Variation | What is different |
|---|---|
| [Small change](../decisions/ddr/0005-small-changes-without-the-harness.md) | No branch, design step or review is required. The check still is |
| Only docs changed | No design step. The review is one read of the changed sections |
| Only comments or typos changed in code | No design step and no review |
| Several sessions | A first session, S0, writes a plan in a working folder. Each later session is steps 2 to 9 for one part of it. On a branch the environment assigns, all sessions share that branch and one merge |
| Autopilot | You approve the plan once. Steps 3 to 5 repeat for each session, which ends in a checkpoint commit or is parked when it needs you. Steps 6 to 9 come once, at the end. An effort with a committed folder differs (below) |
| Paid runs | Two optional steps: an evaluator before the review, and a review of the pull request before the merge |

### Autopilot

The main conversation drives the run and does not do the sessions itself. It takes the next ready
session from `plan.md`, starts a fresh agent for it, runs `scripts/check` on the result and saves it as
a checkpoint commit. A session that needs the user is parked. The Stop hook sends the conversation back
while a session is ready. At the end the evaluator tries the work, if the project has it on. The
checkpoints then become one change again, which gets one review and one commit. An effort with a committed
folder has no checkpoints: each session is reviewed, committed and pushed.
[ADR-0020](../decisions/adr/0020-autopilot-run-with-an-owner.md) and
[DDR-0008](../decisions/ddr/0008-autopilot-parks-and-checkpoints.md) say why;
[autopilot.md](../../plugin/reference/autopilot.md) has the steps.

### Paid runs

`pr-review.sh` reviews a pull request, and `evaluate.sh` tries each criterion of a spec in a throwaway
clone. Both are off until the project names a model. Claude or a person starts them, never a hook or CI.
Both go through `model-run.sh`, which sets the model and the spend cap, and fails when a run did not do
what was asked. So a failed run never looks like a clean one
([ADR-0022](../decisions/adr/0022-paid-runs-as-capped-project-scripts.md),
[pr-review.md](../../plugin/reference/pr-review.md), [evaluate.md](../../plugin/reference/evaluate.md)).

## The parts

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

| Part | Step in the flow | What it is for | What it hides from the others |
|---|---|---|---|
| Skills, `plugin/skills/` | All | The method, one folder per skill | How a kind of work is done. Others name a skill's step by its heading |
| Reference texts, `plugin/reference/` | All, when a step needs more than its skill says | Text that several skills share, or that few sessions need | Paths most sessions never take, so the skills stay short |
| Bash hooks, `plugin/hooks/*.sh` | Session start, 2, 4 to 7 | Meet each event of Claude Code, and block or let through | The form of the hook input, and how to find the git command in a shell line |
| Step evaluator, `steps.mjs` with `steps.json` | 2, 4 to 7, autopilot | Logs what happened, and says which steps are missing | The log's format, the review window, and what counts as a doc. A hook only gets the missing steps |
| Autopilot run, `run-file.mjs` and `autopilot.mjs` | Autopilot | Knows which conversation owns a run, and when to send it back | The run file. Claude changes it only through the command |
| Plan parser, `plan.mjs` | Autopilot, and the status view | Reads the sessions in a `plan.md`, and which are ready | The plan's Markdown |
| Status view, `plugin/status/` | None: it only watches | Shows where the work stands | Where all the state is. One collector reads it, and the text and the page show its model |
| Installer, `install.sh` with `template/` | Before the first change | Sets up or refreshes a repository | Which files belong to the harness, and how settings are merged |
| Project scripts, `.claude/yotamake/*.sh` | Session start, 8, 9, paid runs | What must work without the plugin | Each its own job. `model-run.sh` hides how a paid run is started, capped and checked |
| The gate, `scripts/check` | 5, 7, 8 | All the project's checks behind one command | The project's stack. Callers see only `PASS`, `FAIL` and the stamp |

`CLAUDE.md` is the interface between the method and a project: skills read facts only from its named
sections ([ADR-0002](../decisions/adr/0002-project-facts-in-named-claude-md-sections.md)). Hooks and scripts
read a copy of a few of them from `project.conf`
([ADR-0007](../decisions/adr/0007-facts-hooks-read-in-project-conf.md)).

Two parts serve only this repository: `plugin/evals/`, paid tests of the skills, and `site/`, the landing
site. No other part needs them.

## Before the first change: install and refresh

`install.sh` does both, and can be run again at any time. It refreshes harness-owned files, which it knows
by a header line, and copies project-owned files only when they are missing. It merges its entries into
`.claude/settings.json`, and records the plugin's version
([ADR-0001](../decisions/adr/0001-harness-owned-and-project-owned-files.md)). When a new version needs a
change in a project-owned file, the installer does not make it. A session-start hook sees that the
recorded version is older, and Claude offers the [upgrade](../../plugin/reference/upgrades.md).

## Look things up

You do not need these tables to understand the design. Use them when you change the harness.

### Where state is kept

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

### With and without the plugin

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

### What it relies on in Claude Code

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

### Knowledge held in two places on purpose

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
