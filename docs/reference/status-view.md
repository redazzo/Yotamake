---
kind: reference
status: current
updated: 2026-12-25
owns: [status-view]
---

# Status view

The status view shows where a repository's work stands: what waits on you, each multi-session
effort and its sessions, agent runs, and the gate steps missing in each worktree. It only
reads ([ADR-0017](../decisions/0017-local-status-view.md)).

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

## The page

`--serve` starts a server and prints the page's full address, token included. Open that address
in a browser on the same machine. The port is a free one unless `--port` names it. Ctrl-C stops
the server. The page and the text get their wording from `plugin/status/view.mjs`, so they say
the same.

**The page.** It asks for the status again 2 seconds after each answer, never with two requests
open. It changes only what differs, so scroll position and selected text stay. The line at the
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
| `efforts` | Each effort's sessions, `next` session, `blocked` sessions, decisions, last three log headings, `autopilot`, `stopped` and `problems` |
| `runs`, `runLog` | Agent runs, those running first, then the newest 50 others; whether the log could be read |
| `worktrees` | Each worktree's path, branch, number of `uncommitted` files (untracked ones included) and `gate` |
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
- `next` is the first session that is ready, by the ready rule of
  [ADR-0021](../decisions/0021-autopilot-runs-to-the-end.md), item 3. A session's `needs` are
  the names in the `Needs:` lines of its section, without HTML comments and text in round
  brackets. Commas or "and" separate them. Anything else, such as "S1–S3", is taken as one name
  the plan does not have, so the session is not ready.
- `blocked` has each session that is neither ready nor over, and `why`: it is parked, waits for
  its review, is in progress in another worktree, needs other sessions, or has no known status.
  When no session is ready, the view says "nothing is ready" and gives this list. The effort is
  finished only when every session is `done` or `skipped`.
- The session-start script `session-context.sh` names the same next session, and gives the same
  list, in the same words.
- A decision is `open` when its answer is empty or a dash, else `assumed` or `answered`. An open
  one waits on the user when it belongs to the next session, or to one in progress or parked. This
  holds under autopilot too, although autopilot then takes the recommendation itself.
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
| `plugin/status/cli.mjs` | The command: text or JSON, and `--serve` |
| `plugin/status/serve.mjs`, `page.html` | The page's server, and the page: one file, no build step |
| `plugin/hooks/plan.mjs` | The parser of `plan.md`, and the ready rule |
| `plugin/hooks/steps.mjs` | The evaluator the gate steps come from |
| `scripts/test-status.sh` | The tests, with a fake `claude` |
