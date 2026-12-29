---
name: status
description: Show where this repository's work stands — what waits on the user, each multi-session effort and its sessions, agent runs, and the gate steps missing in each worktree — and, when asked, start the same view as a live local web page. Read-only. Use when the user runs /yotamake:status, or asks how an effort, a session, autopilot or an agent is going, what is waiting on them, or for the status page. Not for plain git status or a diff, and not for starting, resuming or continuing a session (multi-session does that).
---

# Status

Show the status view of this repository. It only reads, and so does this skill: it edits
nothing, and it does not start, resume or stop a session or an agent.

## Show the status

Run this from any folder of the repository:

```bash
node "<this skill's directory>/../../status/cli.mjs"
```

- Pass on what it prints, in its order: the headline, what waits on the user, the efforts, the way
  to a commit, agents, Claude sessions, worktrees, recent activity. When the user asked something,
  answer it right after what waits.
- Keep the symbols, progress bars and line breaks: put an effort's sessions in a code block. You may
  shorten decisions, tasks, "Worktrees" and "Recent activity"; leave out no `problem:` or `note:`
  line, and nothing that waits.
- Say only what it shows. It has an agent's type, state and times, not its task or how far it
  has got, so do not guess those. Keep "not confirmed" and "lost" as printed.
- If it exits with an error, show the message and stop.

What each state means, and what the view cannot know, is in
[the status view doc](https://github.com/redazzo/Yotamake/blob/main/docs/reference/status-view.md).

## The live page

Start the page only when the user asks for it. You may say that it exists.

1. If you started one in this conversation and it still runs, give its address again.
   Otherwise run the command above with `--serve` added, as a background task.
2. Read the task's output and give the user the full address it prints, with its token. The
   page opens only in a browser on this machine, and the address should not be shared.
3. Say how it stops: when the user asks you to stop it, by itself after 30 minutes with no page
   in view, or when this Claude Code session ends. To stop it, stop that background task and
   nothing else.

To run it without Claude, for example while autopilot is busy, give the user this command for
a second terminal, with both full paths filled in. Ctrl-C stops it there. Without
`--serve` it prints the status once.

```bash
node "<this skill's directory>/../../status/cli.mjs" "<full path of the repository>" --serve
```
