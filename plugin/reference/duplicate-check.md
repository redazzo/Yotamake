# The duplicate check (toki)

Three places send you here when a session-start hook (`session-tools.sh`) has said that toki is
installed: `simple-session`, "Review"; `multi-session`, "Closing out"; and `autopilot.md`, "The end".
[toki](https://github.com/redazzo/toki) is an optional tool that finds new code which copies or
re-writes code already in the repository.

What turns the check on is toki on this machine, not a setting in the project: it runs in every
repository that has the harness, also one where nobody ran `toki setup`. When the project's
`CLAUDE.md` or the user says not to run it, do not.

## When

Once, on the complete work, when `/simplify`'s fixes are in: in a single session's review, or at
the end of an effort, not in each of its sessions. A docs-only or trivial single session has none.

Run `toki check`. It compares the branch, uncommitted work included, with the main branch. So when
an effort's sessions are already merged, it would not see them: run
`toki check --commits <A>..HEAD` instead.

- `<A>` is the main branch's commit from just before the effort's first session was merged;
  `log.md` has the sessions' commits.
- The range also holds what others merged meanwhile. Leave out a finding whose new side is not the
  effort's.
- `HEAD` leaves out uncommitted work. If this session changed code, run it after the commit and
  before the merge.

For a phase whose branch was cut from the phase before it, run `toki check --main <that branch>`.

## First: does code leave the machine?

A repository's `.toki/config.toml` can name a hosted embedding service. The check then sends code
there, with a key from the user's environment, and costs money. So before the first check, run
`toki status`, which calls no service. When it names a hosted service, do not run the check until the
user has said yes to that service for this repository. An approval of the work is not that yes.
Report the check as "not run", with the service, and ask; under autopilot, nobody may assume it.

This holds whatever the project's own toki section says.

## How

**The project's own rule wins.** With a `toki-check` skill or a toki section in `CLAUDE.md`
(`## Duplicate check (toki)`), follow that, for when to run the check as well as how, and do not
repeat it here on work it has covered.

Otherwise run `toki instructions` and follow what it prints: how to run the check, and how to
decide, record and report each finding. If that command fails, say so in the report and go on. Do
not run `toki setup`: whether the project adopts toki is the user's choice.

Run one toki at a time: two at once can use up the GPU's memory.

## What the harness adds to toki's rules

- **It blocks nothing.** Go on with the review, the commit and, at `Autonomy: pr`, the pull request.
  Give its result before you ask for the merge, if you can.
- **An approval of the work or of a plan is not a yes to a finding.** "Findings not acted on" in
  `simple-session` does not apply before the user answers, and under autopilot the question waits
  for the report. After a yes, fix it as a change asked for after the report; when the code is
  already merged, in a session of its own.
- **Its questions are optional.** List them with the check's result, apart from the report's closing
  question, and say that they do not hold up the merge.
- **"Not checked" is never "none".** toki reads only some languages. Give its reason.
- **Quote no code from a saved run** in a pull request or in an effort's `log.md`: give the
  finding's id, its files and lines, and your decision.
