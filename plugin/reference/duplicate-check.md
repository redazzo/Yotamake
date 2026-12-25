# The duplicate check (toki)

Three places send you here when a session-start hook (`session-tools.sh`) has said that toki is
installed: `simple-session`, "Stop and report"; the report step in `autopilot.md`, "The end"; and
`pr-review.md`.
[toki](https://github.com/redazzo/toki) is an optional tool that finds new code which copies or
re-writes code already in the repository.

What turns the check on is toki on this machine, not a setting in the project: it runs in every
repository that has the harness, also one where nobody ran `toki setup`. Do not run it when the user
says so, or when the **Checks** section of CLAUDE.md has the line `**Duplicate check:** off`. Without
that line, it is on.

## When

Once, as the last thing you run before the report: the review is done, its fixes are in, and
`scripts/check` has passed. Where a pull request review follows (`pr-review.md`), wait until it is
answered, and run the check just before you ask for the merge.

- An effort has one check, at its end, not one in each session. Its last session runs it even when
  that session changes only docs.
- A single session that is docs-only or trivial has none. Nor has a run in which no session finished.
- When code changes after the check, run it once more, last again, before the next report.

Run `toki check --main <main branch>`, with the name from the `Main branch` line in CLAUDE.md,
**Branching and releases** (`main` without one). It compares the branch, uncommitted work included,
with the commit where it left that branch. So when an effort's sessions are already merged, it would
not see them. Then run `toki check --main <A>`, where `<A>` is the main branch's commit from just before
the effort's first session was merged (`log.md` has the sessions' commits). That also takes in what
others merged meanwhile: leave out a finding whose new side is not the effort's.

For a phase that is reported on its own and was cut from the phase before it, run
`toki check --main <that branch>`. Phases that share one report get one check, on the last one's branch.

## First: `toki status`

Before the first check, run `toki status`, which calls no service.

- **Is it toki?** When the output does not start with `toki status:`, another program has that name, or
  toki is broken. Run nothing more of it, and report the check as "not run".
- **Does code leave the machine?** A repository's `.toki/config.toml` can name a hosted embedding
  service. The check then sends code to the address it gives, with a key from the environment variable
  it names, and costs money. When the status names such a service, do not run the check until the user
  has said yes to its host, its address and its key variable, all three, for this repository. Ask again
  when one changes. An approval of the work is not that yes. Report the check as "not run", and ask;
  under autopilot, nobody may assume it.

This holds whatever the project's own toki section says.

## How

**The project's own rule wins.** With a `toki-check` skill or a toki section in `CLAUDE.md`
(`## Duplicate check (toki)`), follow that for how to run the check and judge a finding.

Otherwise run `toki instructions` and follow what it prints: how to run the check, and how to
decide, record and report each finding. Either text may say to run the check beside the review, or to
report before it ends. "When" above wins over that, unless the user says otherwise. If the
command fails, say so in the report and go on. Do not run `toki setup`: whether the project adopts toki
is the user's choice.

Run one toki at a time: two at once can use up the GPU's memory.

## What the harness adds to toki's rules

- **It blocks nothing.** Wait for its result, then report. A finding, or a check that did not run,
  does not hold up the report or the merge.
- **An approval of the work or of a plan is not a yes to a finding.** "Findings not acted on" in
  `simple-session` does not apply before the user answers, and under autopilot the question waits
  for the report. After a yes, fix it as a change asked for after the report; when the code is
  already merged, in a session of its own.
- **Its questions are optional.** List them with the check's result, apart from the report's closing
  question, and say that they do not hold up the merge.
- **"Not checked" is never "none".** toki reads only some languages. Give its reason.
- **Quote no code from a saved run** in a pull request or in an effort's `log.md`: give the
  finding's id, its files and lines, and your decision.
