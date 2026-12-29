---
kind: reference
status: current
updated: 2026-12-29
owns: [status-view]
---

# Status view

The status view shows where a repository's work stands: what waits on you, each multi-session
effort and its sessions, agent runs, and the gate steps missing in each worktree. It only
reads ([ADR-0015](../decisions/adr/0015-local-status-view.md)).

## The skill

`/yotamake:status` ([its rules](../../plugin/skills/status/SKILL.md)) runs the command below and
passes on what it prints. Claude also uses it when asked how an effort or an agent is going. It
starts the page only when asked, and gives the command for a second terminal, with the
installed plugin's path filled in. That path can change when the plugin is updated.

## The command

From a clone of this repository:

```bash
node plugin/status/cli.mjs [dir] [--json]                # text, or the model as JSON
node plugin/status/cli.mjs [dir] --serve [--port <n>]    # a live page
```

`dir` is any folder of the repository; without it, the current one. It prints text, or with
`--json` the whole model as one JSON object. It exits 0 when it printed a status, 1 outside a
git working tree or when the page's server cannot start, and 2 on a wrong argument. A file it
cannot use gets a `problem:` line, and the rest still shows. Control characters in text from
files are not printed.

The text has the page's order and words. It starts with the headline, and each state has a symbol
with the state in words beside it: `✓` done, `●` going on, `▸` next step, `○` ready or to do, `·` blocked,
`!` waits, parked, lost or without a known status, `~` assumed, `–` skipped, or a step that is not
asked for or not known.

| Part | What it says |
|---|---|
| Headline, "Waiting on you" | The one thing to know first, then each thing that waits |
| Each active effort | Its goal, progress bar, sessions, the details of one session (the one the page opens), the decisions that wait or were assumed, the last log headings, and problems |
| Each other effort | What is next, and its progress, with the ID of every session that is not done |
| "On the way to a commit" | As on the page, with the names of the uncommitted files |
| "Agents" | A line for each running or lost one, and one line for all that finished. More than five lost ones are counted |
| "Claude sessions", "Worktrees", "Recent activity" | The open sessions, every worktree, and the newest five events |

- The text leaves out an effort's criteria, a session's log entries, and the decisions that are answered
  or not asked yet. The page has them.
- A part with nothing in it is left out, but "Efforts" says `none`.
- When Claude runs the command, its own session is busy with that. It shows as "Asked for this status" and
  does not count as work in the headline. The page counts it, since it stays open while that session goes on.
- A title, goal, task, decision or log line from a file is cut after 200 characters. What waits, a
  state and a problem are never cut.
- On a terminal the text has colours, and breaks lines at the terminal's width. With `NO_COLOR` set to
  anything but an empty value it has no colours. In a file or a pipe it has neither, and `--json` never has.

## The page

`--serve` starts a server and prints the page's full address, token included. Open that address
in a browser on the same machine. The port is a free one unless `--port` names it. Ctrl-C stops
the server. The page and the text get their wording from `plugin/status/view.mjs`, so they say
the same.

**What it shows,** in this order. A section with nothing in it is left out.

| Part | What it says |
|---|---|
| Headline | One of three: something waits on you, Claude is working, or all is quiet; then each thing that waits. When the run log cannot be read, or there is no list of sessions, and nothing is known to run, it says "Nothing waits on you" and what it does not know, not that all is quiet |
| Efforts | Each effort's goal, progress bar and counts, its sessions as a route, the details of one session, the last log headings, all decisions, and "Finished when" (the criteria) |
| On the way to a commit | For each worktree with uncommitted files or commits the main branch lacks: its last commit and, with files to commit, the steps from the edit to the commit |
| Agents | Running agents, and up to six that finished in the same span, on a timeline. It goes back to the start of the oldest running one: at least 20 minutes, at most 4 hours |
| Claude sessions | The open ones in this repository, or why there is no list |
| Details | A closed fold: the run list, every worktree with its file names, and recent activity |

- **Claude is working** when an agent runs in a listed Claude session, or a session here is busy.
  With only runs that are not confirmed it says "may be working". A plan that says `in progress`
  is named, but never counts as work going on.
- **An effort is open** when it has a session in progress, runs on autopilot, or has something that
  waits on you; those come first. The others are one line, which opens on a click.
- **A session's details** hold its branch, needs, estimate, finding and criterion IDs, tasks,
  decisions and log entries. The one in progress or parked shows first, else the next, else the last. A click,
  or Tab and Enter, shows another. An assumed decision says what it costs if it is wrong.
- **A review says "started"**, never "done": nothing logs its end. A step the gate does not ask
  for says "not required", with "(docs only)" where that is why, and one it cannot judge "not known".

**How it stays live.** It asks for the status again 2 seconds after each answer, never with two requests
open. It changes only what differs, so the chosen session, open folds, focus, scroll position and
selected text stay. A reload forgets the chosen session and the folds. The line at the
top says "Live" with the time of the last answer, or "Not live" with the reason and the time the
shown data is from: the server has stopped, takes over 5 seconds, cannot read the repository, or
no longer accepts the address.

**When it stops by itself.** The server exits after 30 minutes with no accepted request. A page
in a hidden tab or a minimised window does not ask, so a forgotten tab does not keep the server
up. When the tab is shown again it asks at once, and says so if the server has gone. A page left
in view keeps the server up.

**Who can read it.** The server listens on 127.0.0.1 only. Each start makes a new random token,
and a request without it gets a bare 403, whatever its path or method. With it, any method but
GET gets a 405. There are no CORS headers, and a Content-Security-Policy lets the page run only
its own script and style and ask only this server. Text from the repository is only ever set as
text, never as HTML. Anyone who has the full address and an account on this machine can read the
page, so do not share it.

## The model

`collect(dir)` in `plugin/status/collect.mjs` builds the model, and both views show that one.
It resolves to `null` outside a git working tree, and prints nothing.

| Field | What it holds |
|---|---|
| `generatedAt`, `root` | When it was read, and the worktree it was asked from |
| `waiting` | What needs the user: an open decision, a review, a parked session, a stopped autopilot run, a Claude session |
| `efforts` | Each effort's `title`, `goal`, `criteria`, sessions, `next` session, `blocked` sessions, decisions, last three log headings, `autopilot`, `stopped`, `landed` and `problems` |
| `runs`, `runLog` | Agent runs, those running first, then the newest 50 others; whether the log could be read |
| `worktrees` | Each worktree's path, branch, commits `ahead` of the main branch, `lastCommit` (`hash`, `t`, `subject`), number of `uncommitted` files (untracked ones included), the names of the first 20 in `files`, and `gate` |
| `sessions` | Claude sessions in this repository, or why there is no list |
| `activity` | The newest events, check passes and agent starts and stops |

### Efforts

- An effort is a folder with a `plan.md` under `.scratchpad/` or `.sessions/`, in any worktree.
  A folder found in several worktrees is one effort. The copy whose plan changed last is
  shown, and `copies` names those whose plan differs. A committed plan changed at its commit,
  one with uncommitted edits when its file did.
- A session is a heading such as ``## S3b — Title — `todo` ``. Text after the status, or after a
  known status inside the backticks, is its `note`. The reason in ``— `parked: <reason>` `` may
  hold backticks: it runs to the end of the line, and is shown without them.
- `title` is the first heading of the effort's `README.md`, without "— working memory". `goal` is
  the text after "Started <date>." there. `criteria` has the `id` and `text` of each
  ``- **A1** — …`` item in `spec.md`, without its _Check:_ part.
- A session's `branch` and `estimate` are the text of its `Branch:` and `Estimate:` lines, and
  `tasks` its numbered items. Its `log` has the entries of `log.md` about it, each with its
  `heading` and its `items`, one for each bullet or paragraph. An entry is about the sessions its
  heading names before the colon, as in "S1: log-in form", or anywhere in it when none is named there.
- What an effort's files do not say is null or an empty list, not a problem. A template's
  unfilled `<placeholder>` counts as not said in all of these but tasks, criteria and log entries.
- `next` is the first session that is ready, by the ready rule of
  [DDR-0008](../decisions/ddr/0008-autopilot-parks-and-checkpoints.md), item 2. A session's `needs` are
  the names in the `Needs:` lines of its section, without HTML comments and text in round
  brackets. Commas or "and" separate them. Anything else, such as "S1–S3", is taken as one name
  the plan does not have, so the session is not ready.
- `blocked` has each session that is neither ready nor over, the names it still `needs`, and `why`: it is parked, waits for
  its review, is in progress in another worktree, needs other sessions, or has no known status.
  When no session is ready, the view says "nothing is ready" and gives this list. The effort is
  finished only when every session is `done` or `skipped`.
- The session-start script `session-context.sh` names the same next session, and gives the same
  list, in the same words.
- A decision is `open` when its answer is empty or a dash, else `assumed` or `answered`. An open
  one waits on the user when it belongs to the next session, or to one in progress or parked. This
  holds under autopilot too, although autopilot then takes the recommendation itself.
- `landed` is true once the autopilot run's work is committed. `README.md` still says autopilot is on then;
  the views do not, and the effort no longer counts as active for it.
- `stopped` is why the effort's autopilot run was stopped, from
  [the run file](./hooks.md#the-run-rule). It waits on the user until the run resumes or its work
  has landed. It is null when `README.md` says autopilot is off, or the file cannot be read.
- When every session is over, or the plan has none that can be read, every open decision waits on
  the user. That includes one of a session that is over, and one whose Session cell names no
  session, such as "Close-out". Until then those two are only in the model's `decisions`.

### Agent runs

Runs come from [the run log](./hooks.md#the-run-log), which says how a start and a stop pair up.

| State | Meaning |
|---|---|
| `running` | Started, and no stop seen |
| `finished` | A stop was seen. This never changes |
| `lost` | No stop, and the run's Claude session is not in the list of sessions |

`claude agents --json` gives that list. It is optional. When it is missing, fails, takes over
2 seconds or prints something unexpected, no run is called lost: one with no stop shows as
`running`, "not confirmed". The same holds for a run newer than the list, or when an entry in
the list has no session id. A list is reused for 4 seconds, and a failure for 30.

### Gate steps

`gate.state` is the [commit gate](./hooks.md#the-commit-gate)'s own judgement, from the same
code, before any commit message is known.

| State | Meaning |
|---|---|
| `missing` | Steps are missing; `missing` names them |
| `clear` | Events were read, and no step is missing |
| `no-events` | Nothing is logged, so the missing steps are not known |
| `unknown` | The log cannot be read, or the steps cannot be judged; `reason` says why |
| `off` | `scripts/check` writes no stamp, so there is no gate |

`gate.steps` lists each step (`step`, `state`) in the order to do them, the reviews before the
check. It is empty when the state is `off`. A review that the gate waives because the branch changes only
docs also has `why`.

| Step state | Meaning |
|---|---|
| `missing` | The gate asks for it, and it is missing |
| `done` | The gate asks for it, and the log or the stamp shows it. For a review, that is its start: nothing logs its end |
| `unknown` | The gate does not ask for it (`clear` or `missing`), as for a review on a docs-only branch, or cannot say (`no-events` or `unknown`) |

`ahead` counts against the main branch the hooks use: `main-branch` in `project.conf`, else the
"Main branch" line of `CLAUDE.md`, else `main` or `master`. The local branch comes before the one
of `origin`, so a local one that is behind makes the count too high. It is null when there is none.

The hooks do not log an edit made through the shell, so the gate can be `clear` or `no-events`
beside changed code. Both views then give the number of uncommitted files and say that such
edits are not logged.

## It writes nothing

The view writes nothing to the repository or its git directory. `git diff` rewrites a stale
index even with `GIT_OPTIONAL_LOCKS=0`, so git works on a copy of the index in the system's
temporary folder, which is deleted afterwards. That variable is set too: it keeps git from
rewriting the index of a submodule. When the index cannot be copied, the view does not use the
real one: it says that the missing steps and the uncommitted files are not known.

## Known gaps

- Any session in progress with "worktree" in its note counts as in another worktree, also when
  the view runs in that worktree.
- An agent that ends without a stop the hooks see shows as `running` until its Claude session is
  gone. Not tested: an agent the user interrupts, and one that fails.
- The page stops when Claude Code ends the background task it runs in, as at the end of the
  session. An unattended session (`claude -p`, CI, cloud) also has a time limit on background
  tasks; a local one has none (Claude Code docs, 2026-12-22). Started in a terminal, the page does
  not depend on Claude Code.
- The log has an agent's type, not its task, so a run does not say which session it belongs to.
- A headless session (`claude -p`) is in the list of sessions while it runs, so its agents show as
  `running`, confirmed. Seen once, with Claude Code 2.1.354; an older version may differ.
- Claude Code's docs say a session can be missing from the list when `~/.claude` is shared
  between machines or containers. Its runs would show as `lost` too.

## Key files

| File | What it holds |
|---|---|
| `plugin/skills/status/SKILL.md` | The skill that runs the command and starts the page |
| `plugin/status/collect.mjs` | The model: the only reader of efforts, both logs and the session list |
| `plugin/status/view.mjs` | The model in words, for both views |
| `plugin/status/text.mjs` | The layout of the text, its symbols and colours |
| `plugin/status/cli.mjs` | The command: text or JSON, and `--serve` |
| `plugin/status/serve.mjs`, `page.html` | The page's server, and the page: one file, no build step |
| `plugin/hooks/plan.mjs` | The parser of `plan.md`, and the ready rule |
| `plugin/hooks/steps.mjs` | The evaluator the gate steps come from |
| `scripts/test-status.sh` | The tests, with a fake `claude` |
