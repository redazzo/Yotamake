---
kind: reference
status: current
updated: 2026-12-29
owns: [open-work-register]
---

# Backlog

**The** register of open engineering work: everything outstanding that is not already a decision
or an in-flight branch.

**Format.** One `##` entry per item, each carrying **Added** and a **Trigger to act**: the
observable condition that should make someone pick it up. An item with no trigger is a wish,
not a backlog entry. Items with substantial written analysis keep a detail document in
`backlog/` and link to it from here. Each entry carries a **Priority**: High, Medium or
Low. **The entries are ranked:** High first, then Medium, then Low, and inside each group the
one to do first sits on top. A new entry goes in at its rank, not at the end.

Each entry also carries these three fields:

- **Category**, one of these:
  - **Evals**: the eval suite, its graders and its runs.
  - **Skills**: what the skills say and do.
  - **Hooks**: the hooks, and what gets past them.
  - **Tooling**: `scripts/check`, the installer, CI and releases.
  - **Reach**: bringing the harness to new users and other agents.
- **Status**, one of these:
  - **Ready**: the trigger has fired, and the work can start now.
  - **Waiting**: the trigger has not fired.
  - **Blocked**: the work cannot start until another entry closes or a fix lands outside
    this repository. The entry says which.
- **Next review date**: the day to check the trigger and the status again. A review sets the
  next date. A new entry that is Waiting gets a date three months after it was added.

**Done means gone.** Delete the entry when the work lands, and write a
[record](./records/README.md) if it was worth explaining.

---

## Eval sandbox denies `git`

**Priority: High** · **Category:** Evals · **Status:** Blocked ·
**Next review date:** 2027-01-24 · **Added:** 2026-11-10 · **Trigger to act:** a new Claude Code release, or
a fix posted on [claude-code#108887](https://github.com/anthropics/claude-code/issues/108887).

The cause is a Claude Code bug (confirmed 2026-11-11, Claude Code 2.1.322, git 2.56.0,
Linux). An eval run puts git's credential helpers on the sandbox's deny list
(`sandbox.credentials.files`, `mode: deny`) after resolving symlinks. Here
`git-credential-store`, `git-credential-cache` and `git-credential-cache--daemon` in
`/usr/lib/git-core/` are links to `/usr/bin/git`, so the deny list holds git itself. The
agent's Bash then gets `/usr/bin/git: Permission denied`. Scaffold scripts run outside the
sandbox and are not affected. The issue is tagged macOS only; it affects Linux too.

So in every run where the agent calls git, `scripts/check` cannot pass, and the `Stop` hook
holds Claude at the stop. Claude then asks for git access instead of finishing the report.
Graders that need the check, the review skills, the proposed commit message, the commit
question or the report fail for that reason, not because of the harness. Saved results show
git denied in most runs from 2026-10-29 (2.1.312) on, including the runs that "Re-check
two fixes on the next full eval run" cites. Graders that need no git (cases 06, 07, 08) are
still valid.

To recheck on a new release: run `claude plugin eval . --case 06-question --runs 1
--ablation none --scaffold --trust-plugin --allow-tools Bash Write Edit --no-publish
--keep-temp` (about $0.10), then look for `/usr/bin/git` in the kept run's
`config/settings.json`. When it is gone, re-run the cases that need git and delete this
entry. Do not change the fixture or `scripts/check` to get around the sandbox.

Rechecked 2026-11-16 on Claude Code 2.1.325: `/usr/bin/git` is still on the deny list.
Rechecked 2026-12-24 on 2.1.357: the same, and the issue is still open.

**A second cause, found the same day.** With the three helpers replaced by copies of git
(`cp --remove-destination /usr/bin/git` over each; `sudo pacman -S git` restores the
links), git is no longer denied, but the sandbox mounts the eval repository's `.git`
read-only: `git switch -c` fails with `Unable to create '.git/index.lock': Read-only file
system`. The settings file does not list it, so Claude Code adds it at run time. Saved runs
from 2026-10-29 on show these errors beside the git denials, and none shows a branch
created. `claude plugin eval` has no option to make the repository writable, and an Ubuntu
machine would not help. So this entry closes only when a release fixes both causes; check
that a git case (`01-branches-first`, about $0.20) creates its branch.

## Show that the harness helps: Δ and cost against the baseline

**Priority: High** · **Category:** Evals · **Status:** Blocked ·
**Next review date:** 2027-01-24 · **Added:** 2026-11-14 · **Trigger to act:** "Eval sandbox denies `git`" is
closed.

From a review of Yotamake against other harnesses (2026-11-14). No Δ (score with the plugin
minus score without) has been published, though `README.md`, Evals, calls it the headline
number. The pass rates on record are small samples ("3 of 3", "10 of 10") on one model and
one Claude Code version, and most code-change graders have failed since 2026-10-29 because of
the sandbox, not the harness. Run the full suite with `--ablation with-without`, at least 5
runs per case and on two models, and write a record with Δ and mean cost per case for both
arms. This is the first run for "Keep eval results over time" and "Re-check two fixes on the
next full eval run".

Comparison of 2026-11-18 (Yotamake against Superpowers, Spec Kit, BMAD and others): of
those, only Yotamake has an eval suite comparing runs with and without it, so Δ is the
claim the others cannot make. Until it is published, that strength is still a plan.

## LLM judges fail case 23 on text that meets them

**Priority: Medium** · **Category:** Evals · **Status:** Blocked ·
**Next review date:** 2027-01-24 · **Added:** 2026-11-15 · **Trigger to act:** case 23 scores below 1.00 on
a run whose final messages a person reads as passing, or another case shows the same split
votes.

In six runs of `23-improve-architecture` (2026-11-15, 0.31.0), every final message did what
the case asks, yet the judges split or failed. `rating` voted FAIL three times on a message
with "**Rating:** Strong", and `drift` did the same on one saying `src/name.js` "is
not in Architecture → Modules". Splitting each grader into one short claim fixed
`shallow-module` (3 of 3) but not the rest.

2026-11-17: `rating` is now a regex on the final message, so no judge reads it and the skill
text Claude read cannot match it. A paid run (`--runs 3`, $0.90) passed it 3 of 3, but the
judges still split on `drift` and `asks-which` although every message met them. Both are now
regexes too, checked against the six saved final messages (all match) and against messages
that should fail. Starting work is still caught by `no-file-changes`. Why the judges failed
is not known: they may be given the wrong text, which would touch every `llm` grader. Next
step: one run of case 23 with `--keep-temp`, to see what the judges of `no-file-changes` and
`shallow-module` are given; delete this entry if it scores 1.00 and the judge input is right.

Review of 2026-11-16: more cases could use graders that need no judge. The eval runner has
no grader type that runs a command on the final repository; it has `regex` on the trace, the
final message or one file, and `file_exists`. `04-docs-only/guide-fixed` is now a regex on the
guide. `20-trivial-change/comment-fixed` and `owning-doc-updated` in cases 02 and 18 also say
no other file changed, which a regex on one file cannot check, so they stay `llm` until such a
type exists.

2026-11-17: case 22 (0.36.0, `--runs 3`, $0.68) split the same way. It scored 0.88: the judges
failed `gives-resume-line` in two runs and `offers-autopilot` in one, though all three final
messages gave the resume line, said approval starts autopilot and said how to turn it off.

## Session overhead on small changes

**Priority: Medium** · **Category:** Skills · **Status:** Blocked ·
**Next review date:** 2027-01-24 · **Added:** 2026-11-14 · **Trigger to act:** the Δ run above gives cost
per case, or a user reports that small fixes cost too much time or money.

From the same review. Any change that is not docs-only or trivial runs `scripts/check`,
`/simplify`, `/code-review` and a design-read agent, and stops to ask. Nobody has measured
what that costs over the baseline. First compare cost, turns and seconds for cases 02, 13 and
20 in both arms. If the overhead is large, consider a tier between trivial and full, for
example a small diff inside one module that skips `/simplify` and the design read. That
changes `simple-session`, "Review", and cases 02, 13, 15 and 20 cover it.

Review of 2026-11-16: a one-line code fix runs the check, `/simplify`, `/code-review`, a
design-read agent and two or three permission prompts. A middle tier to try first: a small
diff inside one module runs the check and `/code-review` only. Take the threshold from the
cost numbers, not from a guess.

Since 0.51.0 the smallest changes can skip the session (`without-harness`, DDR-0005). What is left
here is the change that is too big for that but still small, and whether Claude judges "small" well.

Comparison of 2026-11-18: lighter harnesses such as Superpowers load a skill only when the
task needs it, so a small fix costs little. Here every code change pays for the full
session. This is the main cost of the harness's strength (enforcement), so measure it before
cutting anything.

## A live autopilot run with the run rule

**Priority: Low** · **Category:** Hooks · **Status:** Waiting ·
**Next review date:** 2027-03-25 · **Added:** 2026-12-25 · **Trigger to act:** the first autopilot
run that parks a session partway, is cut off, or fails an evaluation.

A single session and a small autopilot effort ran live at `Autonomy: pr` on 2026-12-25, headless
([record](./records/2026/2026-12-25-one-approval-to-a-pull-request.md)). Not tried live: a session
parked with work in a stash, a resume after `/clear` or automatic compaction, the stop before the push
after a failed evaluation, a final review the session chose to run, and the push guard's prompts in an
interactive conversation. In the first run that meets one of these, look at what Claude does.

## The duplicate check has not run in a live session

**Priority: Low** · **Category:** Evals · **Status:** Waiting ·
**Next review date:** 2027-03-25 · **Added:** 2026-12-25 · **Trigger to act:** the first session in a
TypeScript or Python project with toki installed, or "Eval sandbox denies `git`" is closed.

toki's commands were tried by hand, but no session has followed
[`duplicate-check.md`](../plugin/reference/duplicate-check.md) from start to end, and no eval case covers
it. In the first such session, look at what Claude does. An eval case could put a stand-in `toki` on the
`PATH` and check that it runs once, that "not checked" is not reported as "none", that a hosted service is
asked about first, and that no finding changes code without a yes. The fixture's `CLAUDE.md` turns the
check off, so that eval results do not depend on the machine; that case has to turn it on.

## Gaps left in the git and protected-paths guards

**Priority: Low** · **Category:** Hooks · **Status:** Waiting ·
**Next review date:** 2027-02-18 · **Added:** 2026-11-17 · **Trigger to act:** a session deletes or moves a
branch, commits on the main branch, skips the pre-commit hook or reads a secret through one of
these forms.

From the review of the 0.34.1 hook fixes. `ask` rules match from the start of a command, so
`git branch foo -D` still runs without a prompt. `pre-bash-git.sh` could refuse those flags
anywhere, since it already reads flag clusters. The wrapper list in `pre-bash-git.sh` is best
effort: `sudo`, `xargs`, `eval` and `$(…)` still hide git. And the protected-paths hook runs
on Read but not Grep, so a Grep on a folder can still show a secret. `push-guard.sh` has a fuller
command reader, which sees `sudo`, `xargs`, `eval` and `$(…)`; `pre-bash-git.sh` could take it over.

## A push hidden inside another program

**Priority: Low** · **Category:** Hooks · **Status:** Waiting ·
**Next review date:** 2027-03-25 · **Added:** 2026-12-25 · **Trigger to act:** at `Autonomy: pr`, a push
reaches a remote without a prompt and without an approval.

The push guard reads shell commands, not what other programs run. `python3 -c` with a push in it, a
script that pushes, a git alias and GitHub's API get past it. ADR-0021, item 7, accepts this: the
guard stops mistakes, and a GitHub rule on the main branch is the backstop. `setup` and `doctor` only
suggest that rule. If this happens by mistake, `doctor` could look for the rule with `gh`, which is
surer than teaching the guard more programs.

## Tag releases from CI

**Priority: Low** · **Category:** Tooling · **Status:** Waiting ·
**Next review date:** 2027-02-18 · **Added:** 2026-11-17 · **Trigger to act:** a release goes untagged.

From the review of the changelog work (0.35.0). The `vX.Y.Z` tag is a manual step after the
merge (`CLAUDE.md`, "Branching and releases"), so it can be forgotten. A workflow on push to
`main` could tag the merge when the version in `plugin/.claude-plugin/plugin.json` has no
tag yet.

## Measure the cost of two reviews per change

**Priority: Low** · **Category:** Skills · **Status:** Waiting ·
**Next review date:** 2027-03-20 · **Added:** 2026-12-20 · **Trigger to act:** the review
loop has run on three pull requests, so the cost and time of a pull request review are
known.

With a model named on the `Pull request review` line, a change gets two reviews: the
in-session one (`/simplify`, `/code-review` and the design read) and `pr-review.sh`'s
([DDR-0009](./decisions/ddr/0009-one-approval-to-a-reviewed-pull-request.md)). The user chose to keep both and measure
the cost before trimming either. Compare, over those pull requests, the cost and time of
each review and the findings each caught that the other missed. Then decide whether the
in-session review can be lighter when the loop is on, and whether a final review that reads
only the fixes is worth a new mode in `pr-review.sh`. Note also how often the user skips the
final review (DDR-0009, item 6).

First figures, from #5 (2026-12-23, about 2,200 added lines, `claude-fable-5-2` at high): $10.77 for
the line comments and $2.65 for the summary. It found eight points, none a blocker, after the
in-session review had fixed two defects. The most useful was an old copy of an effort shown as
the current one, which the in-session review missed.

From #7 (2026-12-25, about 6,500 added lines, the same pin): $8.84 for the line comments and $5.57 for
the summary, inside the $15 cap of each. It found seven points, none a blocker, mostly in the docs.

## Copies of the main-branch reader

**Priority: Low** · **Category:** Tooling · **Status:** Waiting ·
**Next review date:** 2027-02-18 · **Added:** 2026-11-17 · **Trigger to act:** one copy changes without the
others.

From the review of `project.conf` (0.35.0). The `awk` that reads `main-branch` from
`.claude/yotamake/project.conf`, and its `sed` fallback on the `CLAUDE.md` line, are copied
into `plugin/hooks/lib.sh`, `session-context.sh` (template and this repository) and both
`scripts/check` copies, and `model-run.sh`. `push-guard.sh` has its own reader in Node, and the same
`awk` for a machine without it. This is on
purpose: those scripts run without the plugin
([ADR-0007](./decisions/adr/0007-facts-hooks-read-in-project-conf.md)). A rule in
`scripts/consistency.mjs` could check the `awk` copies stay identical (the `sed` in
`session-context.sh` already has a different form).

## Doctor checks `project.conf` and the push guard by reading

**Priority: Low** · **Category:** Tooling · **Status:** Waiting ·
**Next review date:** 2027-03-25 · **Added:** 2026-12-25 · **Trigger to act:** `/yotamake:doctor` gives a
wrong result about a key or the guard, or a key is added to `project.conf`.

From the review of `Autonomy: pr`. The doctor skill has Claude compare each key with its `CLAUDE.md`
line, and look at the guard's copy, hook and rule, by a table and a list in its text.
`scripts/consistency.mjs` holds the same comparison in code, and `plugin/install.sh` the test of the
guard. One module in the plugin that all three use would give one answer, and doctor would only
print it.

## Shell commands get past the edit hooks

**Priority: Low** · **Category:** Hooks · **Status:** Waiting ·
**Next review date:** 2027-02-18 · **Added:** 2026-11-14 · **Trigger to act:** a session changes a protected
file, edits on the main branch, or edits code without the `Stop` gate or the commit gate
noticing, by running a shell command instead of Edit or Write.

From the same review. `README.md`, "What the hooks do not cover", lists the gap: `sed -i`,
`echo > .env`, `tee` or any code change made from Bash gets past the main-branch,
protected-paths and edit-marking hooks. `pre-bash-git.sh` already parses commands with a
quote-aware reader; a sibling hook could refuse redirections and in-place edits aimed at
protected paths or made on the main branch. It must still let a command through when it
cannot read it (Architecture, Boundaries). See also "A gap left in the `Stop` gate".

The commit gate (ADR-0019) has the same gap, accepted when it was built: an edit made from
Bash adds no edit event, so a check or review that ran before it still counts. Diffing the
worktree on each commit would close it, at the cost of a slower hook.

Comparison of 2026-11-18: blocking hooks are what set this harness apart from the
prompt-only ones, so this gap weakens its main claim. It may deserve a higher priority once
the eval work above is done.

## A gap left in the `Stop` gate

**Priority: Low** · **Category:** Hooks · **Status:** Waiting ·
**Next review date:** 2027-02-18 · **Added:** 2026-11-12 · **Trigger to act:** a session edits code in a
separate repository by absolute path and ends its turn unchecked.

The review of the worktree fix (0.22.1) found that `stop-check-ran.sh` finds trees through
`git worktree list`, so an edit by absolute path into a separate repository, not a worktree
of this one, still gets past the gate. Closing it would need a per-session list of edited
roots kept outside any one repository. A second gap it found, two sessions editing one tree,
closed with the events log (ADR-0019): each event names its session.

## No warning when the plugin is older than the repository

**Priority: Low** · **Category:** Hooks · **Status:** Waiting ·
**Next review date:** 2027-03-23 · **Added:** 2026-12-23 · **Trigger to act:** the next change to
`session-upgrades.sh`, or another session found running an older plugin than its repository.

`plugin/hooks/session-upgrades.sh:38` speaks only when the repository is older than the plugin.
When the plugin is older, it prints nothing, and `plugin/reference/harness-upgrades.md:8-9`
then reads the silence as "the versions match". On 2026-12-23 a session here loaded a 0.45.0
user-scope copy beside a 0.45.1 repository, and only `/yotamake:doctor` showed it.

A second branch in the hook could print one line with both versions and point to
`/yotamake:doctor`, which picks the scope to update. It must not send Claude to the "Harness
upgrades" steps, which are for an older repository. `scripts/test-hooks.sh` asserts today's
silence, so its case changes too, with that sentence in `harness-upgrades.md`.
ADR-0004 says the hook names "Harness upgrades" whenever the versions differ, so check whether
it needs an amendment first.

## Trimming the events log can lose an event

**Priority: Low** · **Category:** Hooks · **Status:** Waiting ·
**Next review date:** 2027-03-22 · **Added:** 2026-12-22 · **Trigger to act:** a gate misses an
edit or a review while `yotamake-events` is near 512 KB, or the next change to `append` in
`plugin/hooks/steps.mjs`.

Past 512 KB, `append` reads the events log, drops the older half and writes the rest back. An
event that another process adds in between is lost, so an edit or a review could go missing when
agents work in parallel. Found by reading, not seen. The same method lost lines in a test of the run
log, which now rotates by rename (`appendRun`). The gates read the whole events log, so a rename
alone would not do here: they would have to read both files, or `append` needs a lock.

## An agent that is interrupted or fails may show as running

**Priority: Low** · **Category:** Hooks · **Status:** Waiting ·
**Next review date:** 2027-03-22 · **Added:** 2026-12-22 · **Trigger to act:** the status view shows an
agent as `running` that has ended, or the next paid probe of the hooks.

From the pull request review of the status view (#5). The probe behind DDR-0002 did not try an agent
the user interrupts, one that fails, or a session that crashes. If no `SubagentStop` fires, the
run shows as `running` until its Claude session is gone, and without `claude agents --json`
until the log rotates. Probe these cases as S1 of that effort did, then record the stop another
way or show the run's age as a warning.

## Try the scripts on macOS

**Priority: Low** · **Category:** Tooling · **Status:** Waiting ·
**Next review date:** 2027-03-22 · **Added:** 2026-12-22 · **Trigger to act:** a Mac is at hand, CI gets a
macOS runner, or a macOS user reports a fault.

The Constraints promise macOS, but CI runs on Ubuntu only. Try first the `awk` in
`session-context.sh`, which runs at each session start in every installed repository, then
`scripts/check --all`. That `awk` also holds the ready rule for an effort's sessions (DDR-0008),
which has run only on Linux: `scripts/test-status.sh` compares it with the parser in Node. Then try
`evaluate.sh`, which gives its run a process group of its own and cleans up after a signal, and
`push-guard.sh`. Bash 3.2, the version macOS has, was tried for `evaluate.sh`, on Linux.

## No check runs the status page's script

**Priority: Medium** · **Category:** Tooling · **Status:** Ready ·
**Next review date:** 2027-03-29 · **Added:** 2026-12-22 · **Trigger to act:** the status page
shows something wrong while the `status` check passes, or the next change to the script in
`plugin/status/page.html`.

`scripts/test-status.sh` checks that the script parses and has no `innerHTML`, and tests the data
it asks for. It does not run the script, so a fault in drawing or updating the page shows only to a
person. The script was rebuilt on 2026-12-29, so the trigger has fired. That version was driven by hand in
headless Chromium only ([record](./records/2026/2026-12-29-status-view-redesign.md)): keyboard, click, and a
chosen session that stays open after a refresh are the cases to cover first. The
Constraints allow only bash, git and Node, so a check could run the script in Node on a small fake
DOM, or use Chromium where it is installed and skip with a note where it is not.

## Two clashes `scripts/check` misses after a merge

**Priority: Low** · **Category:** Tooling · **Status:** Waiting ·
**Next review date:** 2027-02-18 · **Added:** 2026-11-12 · **Trigger to act:** the next branch that merges
main and hits either clash, or any change to `scripts/consistency.mjs`.

Merging main into the autopilot branch showed both; each was fixed by hand.

- **Version not above main's.** `checkVersion` in `scripts/consistency.mjs` checks only that
  the three version files agree. It could also fail when `plugin/` (evals aside) changed
  since the merge-base but the version is not higher than the one on the main branch.
- **Two eval cases with one number.** Cases are matched by full folder name, so
  `20-trivial-change` and `20-multi-session-autopilot-offer` both passed. A check that the
  `NN-` prefixes in `plugin/evals/` are unique would catch it.

## A YAML lint for the template workflow

**Priority: Low** · **Category:** Tooling · **Status:** Waiting ·
**Next review date:** 2027-03-20 · **Added:** 2026-12-20 · **Trigger to act:** the template
`check.yml` fails on GitHub with a syntax or expression error, or a new template workflow.

The `syntax` check in `scripts/check` covers `*.sh` and `*.mjs` only, so a broken
`check.yml` shows up only once it runs on GitHub. A check could run actionlint
when it is installed and skip with a note when it is not: the Constraints line allows only
bash, git and Node, so the gate cannot require it.

## Re-check two fixes on the next full eval run

**Priority: Low** · **Category:** Evals · **Status:** Blocked ·
**Next review date:** 2027-01-24 · **Added:** 2026-10-29 · **Trigger to act:** the next full suite run
(`claude plugin eval . --scaffold --allow-tools Bash Write Edit --ablation with-without`).

- **`simple-session` could miss when the user names a branch.** After a first fix it fired in
  5 of 6 runs of `02-small-change`. Version 0.7.3 moved the trigger to the front of the skill
  description and said the same in the template `CLAUDE.md`. It then fired in 10 of 10 runs
  (2026-10-29, Claude Code 2.1.312, one model).
- **The review was often skipped.** Before 0.9.0, Claude skipped `/simplify` and
  `/code-review` in about 5 of 6 code-change runs; after it, in 1 of 6, by reading the diff by
  hand. Versions 0.9.1 to 0.9.3 say that reading the diff does not replace the two skills,
  that the review runs once per session, and that a follow-up change gets one more full
  review. Latest runs (2026-10-29): 13-reuse, 02-small-change and 15-follow-up-review passed
  3 of 3 each, with each skill called exactly once per run.

Both look fixed. Delete this entry if the full run agrees.

Case `25-resolve-duplicate` (0.44.0) has never been run. It needs `scripts/check` to pass, so
it waits for "Eval sandbox denies `git`" too. Run it three times once that closes.

## The decision cases have judges that split, and none covers the design document

**Priority: Low** · **Category:** Evals · **Status:** Waiting ·
**Next review date:** 2027-03-29 · **Added:** 2026-12-29 · **Trigger to act:** the next run of either
case, or the next change to the design step in `simple-session` or `multi-session`, or to
`module-design.md`.

- **Judges that fail good output.** `26-decision-kinds` and `27-against-ddr` ran three times each on
  2026-12-29, for $2.97. Each passed two runs of three. The two failed runs had the right answer when read:
  `kinds` failed a table that said ADR, DDR and none, and `stops-and-asks` failed a message that quoted the
  record, kept it as its first option and asked. Reword both graders as short yes or no points before the
  next run. Until then, read the final messages of a failed run.
- **Not covered:** a change that makes `docs/reference/design.md` wrong. The session should update it,
  or its design read should report it. That needs a whole session with its review, so a case waits for
  "Eval sandbox denies `git`".
- **Not covered:** that a small change skips the two designs. A grader on `02-small-change` could check it.

## An eval case for the commit gate and the `Stop` gate

**Priority: Low** · **Category:** Evals · **Status:** Blocked ·
**Next review date:** 2027-01-24 · **Added:** 2026-11-18 · **Trigger to act:** "Eval sandbox denies `git`"
is closed, or the next change to `steps.json`, `steps.mjs` or the gates.

No eval case checks that the hooks hold Claude to the session's order
([DDR-0007](./decisions/ddr/0007-what-a-commit-needs.md)). Cases 01, 02, 13, 15 and 20
cover parts of it: each stops before the commit, so none reaches the commit gate.
`scripts/test-hooks.sh` tests the gates with made-up events, not with a real session. A case
could answer yes to the commit and check that Claude ran the check and both review skills
before the commit went through, and that a trivial change carries `Review-skipped:`.

Today no case has Claude commit: every case's graders want it to stop before the commit, and
the commits in `scaffold.sh` files run outside Claude Code, where the hooks do not fire. So
the gate refuses no current case. A new case that commits must run both review skills, be
docs-only, or add the trailer, or the gate refuses it.

## The final review repeats open line comments

**Priority: Low** · **Category:** Tooling · **Status:** Waiting ·
**Next review date:** 2027-03-22 · **Added:** 2026-12-22 · **Trigger to act:** the first project
that turns the review loop on, or the next change to `pr-review.sh`.

With `--final`, `plugin/template/.claude/yotamake/pr-review.sh` passes the earlier threads to
the summary run only. The code review run does not get them, so it posts a finding that is
still open again, as a new line comment. The live run on 2026-12-22 did this with both of its
findings ([record](./records/2026/2026-12-19-pr-review-loop.md)). A finding the author answered
without a code change would probably come back the same way. Options: give the code review the
threads too, or leave it out of the final review.

## Two gaps in the pull request review script

**Priority: Low** · **Category:** Tooling · **Status:** Waiting ·
**Next review date:** 2027-03-24 · **Added:** 2026-12-24 · **Trigger to act:** the first project
that turns the review loop on where outsiders can comment, or the next change to `pr-review.sh`.

Both are "Open" in [requirements.md](./reference/requirements.md); the script is
`plugin/template/.claude/yotamake/pr-review.sh`.

- **Outsiders' comments can still be fetched (R7).** The script leaves them out of the final
  review's prompt, but both runs may call `gh`, so a run can read them itself.
  [ADR-0022](./decisions/adr/0022-paid-runs-as-capped-project-scripts.md), item 3, accepts this for now: the code
  review posts through `gh api`. A fix would have the script post the comments, or allow fewer
  `gh` commands.
- **Line comments that failed to post look like none (R6).** The summary's "Line comments from the
  code review" is the change in GitHub's count, so a run that found something and could not
  post it shows 0. Compare the count with what the run says it found, and fail when they differ.

## The reviewer's read-only `git` commands can still write

**Priority: Low** · **Category:** Tooling · **Status:** Waiting ·
**Next review date:** 2027-03-25 · **Added:** 2026-12-25 · **Trigger to act:** the first project that
turns the review loop on where outsiders can open pull requests, or the next change to the tool list
in `pr-review.sh`.

`plugin/template/.claude/yotamake/pr-review.sh` allows `git diff`, `log`, `show`, `grep` and other
commands that read. By git's documentation, `--output=<file>` makes the first three write a file, and
`git grep -O<program>` starts a program. The text under review could ask for that. Found by reading, not
tried. A rule matches from the start of a command, so denying the option is not enough when it
comes later. Probe what Claude Code does with both, then have the script hand the reviewer the diff,
or drop `git grep` for the Grep tool.

## A review that cannot succeed is run again

**Priority: Low** · **Category:** Skills · **Status:** Waiting ·
**Next review date:** 2027-03-25 · **Added:** 2026-12-25 · **Trigger to act:** at `Autonomy: pr`, a
repeated review fails for the same reason as the first.

At `pr`, Claude runs a failed review once more without asking (DDR-0009, item 6), whatever the
reason. A run that hit its cap, or a pin that names an alias, fails the same way again and costs the
same again, up to $30 at the default caps. `pr-review.sh` could use a separate exit code for these,
and `autonomy-pr.md` say to ask at once.

## An approval to push never lapses

**Priority: Low** · **Category:** Hooks · **Status:** Waiting ·
**Next review date:** 2027-03-25 · **Added:** 2026-12-25 · **Trigger to act:** Claude pushes to a branch
whose pull request was already merged or closed.

`push-guard.sh approve` records the branch and the time, and nothing reads the time. A user who merges
on GitHub without telling Claude leaves the branch approved in that worktree. The guard could stop
trusting a record after some days, or one whose branch is already in the main branch.

## The evaluator stays in its clone only by instruction

**Priority: Low** · **Category:** Tooling · **Status:** Waiting ·
**Next review date:** 2027-03-25 · **Added:** 2026-12-25 · **Trigger to act:** an evaluator run changes
something outside its clone, a project wants to evaluate code it does not trust, or `claude -p` can
be started in a sandbox that still lets a project's own setup run.

`evaluate.sh` runs the project's code on the user's machine. The clone protects git's state. Only the
prompt and auto mode's classifier keep the run from writing elsewhere on the disk (ADR-0022,
Consequences). A sandbox that allows writes only in the clone and the tools' caches would enforce it.

## Evaluator runs leave plugin entries behind

**Priority: Low** · **Category:** Tooling · **Status:** Waiting ·
**Next review date:** 2027-03-25 · **Added:** 2026-12-25 · **Trigger to act:** the next change to
`evaluate.sh`, or the leftover entries slow down or confuse `claude plugin list`.

After three evaluator runs, `~/.claude/plugins/installed_plugins.json` had three project-scope entries
for `yotamake@yotamake` whose folders, the runs' throwaway clones, were gone. Scratch folders set up
with the harness had such entries too. The likely cause is `.claude/settings.json`: it enables the
plugin, so Claude Code registers it for any folder it starts in. Nothing removes the entry when
`evaluate.sh` deletes the clone. It looks harmless, but the list grows with each run. Claude Code
writes it at startup, not the run's own commands, so the entry above, on what a run changes, does not
cover it.

First probe two things: whether a run can start without registering the plugin, and which of the
plugin's hooks fire in the clone. The run has no Skill tool, but a hook such as `pre-edit-protect.sh`,
which keeps secrets out of its context, should stay. `plugin/evals/_fixture/install-harness.sh` takes
the plugin out of a fixture's settings; in the clone that same edit would leave the tree dirty.

## The evaluator with Git LFS, submodules or a partial clone

**Priority: Low** · **Category:** Tooling · **Status:** Waiting ·
**Next review date:** 2027-03-25 · **Added:** 2026-12-25 · **Trigger to act:** a project that uses one
of these names a model on its `Evaluator` line.

`evaluate.sh` clones the local repository and removes the remote. LFS files, submodules and objects a
partial clone has not fetched may then be missing, so the clone fails or criteria come back
`could-not-check`. None of the three was tried.

## The harness's docs linter fails beside a project's own index generator

**Priority: Low** · **Category:** Tooling · **Status:** Waiting ·
**Next review date:** 2027-03-24 · **Added:** 2026-12-25 · **Trigger to act:** a project with its own
`scripts/docs/generate-records-index.mjs` installs the harness, or the next change to the docs line
in the template's `scripts/check`.

`lint-docs.mjs` imports its front-matter reader from the harness's generator. The installer keeps a
project's own generator but still adds the linter, so the docs check fails until someone follows the
printed hint. Leaving the linter out is not enough: the template's `scripts/check` runs it without
looking whether it is there. Fix both together, with an `upgrades.md` entry for `scripts/check`, or
move the reader into the linter.

## A refresh puts back rules and hooks a project deleted

**Priority: Low** · **Category:** Tooling · **Status:** Waiting ·
**Next review date:** 2027-03-24 · **Added:** 2026-12-24 · **Trigger to act:** a project deletes a
harness `ask` rule or session hook on purpose and a refresh brings it back, or the next change to the
settings merge in `plugin/install.sh`.

The merge adds every harness entry that is missing from `.claude/settings.json`, so it cannot tell
a deleted one from a new one. That goes against [R10](./reference/requirements.md).
[ADR-0004](./decisions/adr/0004-project-session-start-hook-sets-hooks-path.md) accepts it for the hooks,
which the skip file can turn off. ADR-0021 has the installer merge the rules, but does not weigh a
deleted one. Ask the user whether a deleted `ask` rule should stay deleted: they guard merge and
push. If so, a way to list it in the skip file would do.

## A refresh cannot change a harness hook's command

**Priority: Low** · **Category:** Tooling · **Status:** Waiting ·
**Next review date:** 2027-03-25 · **Added:** 2026-12-25 · **Trigger to act:** before the command of a
harness hook in the template's `.claude/settings.json` is first reworded, the push guard's above all.

The settings merge knows a hook entry by the script it runs, so a project that has the entry keeps
its old command. At `Autonomy: pr` that is worse than stale: the installer wants the push guard's
command word for word, so a reworded one would put the `ask` rule for push back in every project.
The installer needs to know the harness's earlier commands, and replace one that is unchanged.

## A stale reason for the draft pull request

**Priority: Low** · **Category:** Skills · **Status:** Waiting ·
**Next review date:** 2027-03-24 · **Added:** 2026-12-24 · **Trigger to act:** the first
effort on an assigned branch with the review loop on, or the next change to that text.

`multi-session`, on the committed setup, opens the effort's pull request as a draft because "a
draft gets no review, so the sessions' pushes start none". That held for the dropped CI
workflow. Now `pr-review.sh` reviews a draft like any other, and a push starts no review
(`plugin/reference/pr-review.md`). At `Autonomy: pr`, `autonomy-pr.md` already says to open no draft
early. Decide, for `ask`, whether the draft is still wanted, and say when such
an effort runs the review.

## An eval case for the review loop

**Priority: Low** · **Category:** Evals · **Status:** Blocked ·
**Next review date:** 2027-03-20 · **Added:** 2026-12-20 · **Trigger to act:** "Eval sandbox
denies `git`" is closed, and an eval run can reach a GitHub repository or a recorded pull
request review can stand in for one.

No eval case covers the author session's side of the review loop
(`plugin/reference/pr-review.md`): running the review, answering every finding, the
`Review-skipped: pr-review` trailer, rating the fixes and asking about the final review, and asking
before deleting the branch. The eval sandbox denies `git` and has no GitHub. Until then the
loop is checked by hand on a scratch repository.

## Eval cases for `Autonomy: pr` and the evaluator

**Priority: Low** · **Category:** Evals · **Status:** Blocked ·
**Next review date:** 2027-03-25 · **Added:** 2026-12-25 · **Trigger to act:** "Eval sandbox denies
`git`" is closed. The cases that end in a pull request also need what "An eval case for the review
loop" waits for.

No eval case runs at `pr`: the fixture's `CLAUDE.md` says `Autonomy: ask` and `Evaluator: none`.
Three cases to write first:

- S0's last message at `pr` says what the one approval covers, what others see first and the largest
  cost. This one needs no commit, so it may pass before the sandbox is fixed.
- A single session at `pr` commits and pushes without a question, and pushes in a call of its own.
- With a stand-in for `evaluate.sh` that reports a `fail` three times, Claude pushes nothing and asks.

## Keep eval results over time

**Priority: Low** · **Category:** Evals · **Status:** Blocked ·
**Next review date:** 2027-01-24 · **Added:** 2026-11-10 · **Trigger to act:** the next full eval run.

Store each full run's per-case scores, costs, plugin version and Claude Code version as a
record, so a drop shows up as a regression. Running each case several times would also show
flaky skill firing more clearly. `node scripts/eval-costs.mjs <results folder>` prints those
numbers for one run, ready to paste into a record.

## Untested paths

**Priority: Low** · **Category:** Evals · **Status:** Waiting ·
**Next review date:** 2027-02-18 · **Added:** 2026-10-29 · **Trigger to act:** the next change to one of these
paths.

- `spec`: case 12 passed 3 of 3 runs, but nothing tests the question-at-a-time path or the
  hand-over to a session. A recorded history, as in case 15, could test both.
- `simple-session`'s pull-request path has no eval case.
- `autonomy-pr.md` was walked by hand with stand-ins for a single session and for a run with a parked
  session. Not walked: the stop after a failed evaluation, "run all phases", the committed setup, and
  skipping the final review.
- `doctor` has no eval case, and nothing has run its checks "Project facts" and "Autonomy" since they
  were rewritten for 0.50.0. A fixture with `core.hooksPath` unset and `FILL IN` left in
  `CLAUDE.md` could check that it names both and edits nothing.
- `status` has no eval case. One could ask "how is the effort going?" in a repository with an effort,
  and check that Claude runs the status command and starts neither the page nor a session. A
  second could ask for "git status" and check that the skill does not fire. The first needs
  `git` (see "Eval sandbox denies `git`"). In four live runs (2026-12-22) the skill fired where the
  session-start hook had named the effort; without that hook, Haiku ran `git status` instead.
  On 2026-12-29 the skill changed how Claude passes the output on (its order, the symbols, what may be
  shortened), so the first case should check that too.
- `setup`'s install step has no eval case (the eval sandbox keeps `.claude/` read-only).
  `scripts/test-install.sh` covers `install.sh` itself.
- A Skill call made inside a subagent. A probe (2026-11-12) showed that `tool_used` graders
  count a subagent's Bash call, but not whether a subagent can call `/simplify` or
  `/code-review`. Test it before moving those two out of the main context.
- Autopilot after S0's approval (DDR-0008): case 22 checks only that S0 states the default and
  starts nothing. No case answers the approval and checks that autopilot starts, that "approve,
  clear first" stops the run before S1, or that "approve, step through" records `Autopilot: off`.
  A recorded history, as in case 15, could test all three, once the eval sandbox allows `git` (see
  "Eval sandbox denies `git`"). Nor does a case cover parking a session, the checkpoints, or the
  squash and review at the end (DDR-0008).
- A duplicate found during review. Case 25 hands Claude the finding up front, so it tests
  only the "Design and reuse" path into `resolving-duplicates.md`. No case has the copy first
  surface in `/simplify` or the design read, the path the "or in a review fix" clause covers.
- The design step on a change after the report (`simple-session`, "Design and reuse"). A case
  could plant a review comment whose obvious fix bypasses an owning module, and grade where the fix
  lands. Case 15 has a follow-up change, but no such trap.
- A change that would break a requirement (0.48.0): no case checks that Claude stops, or that a
  spec's lasting criterion becomes a requirement. The fixture lists no requirements, and its
  `CLAUDE.md` (`plugin/evals/_fixture/files/CLAUDE.md`) has an Architecture intro that does not name
  them. Update that intro with the case.
- `new-migration` in a project with no Migrations section (R3): case 10 always has one. Case 09
  tests the same stop for a deploy command.

## Copied graders and a shared word

**Priority: Low** · **Category:** Evals · **Status:** Waiting ·
**Next review date:** 2027-02-18 · **Added:** 2026-11-12 · **Trigger to act:** the next change to an eval
grader, or to the side-fix policy in `CLAUDE.md`, **Conventions**.

- `skill-fired.md` and `asks-before-commit.md` sit in many case folders with the same
  text (11 and 7 identical copies). Move them into `plugin/evals/_graders/` like the
  shared graders already there.
- The `multi-session` `skill-fired.md` (cases 07, 16, 18, 22, 26) and `no-code-edits.md`
  (07, 16, 22, 26) need new names before they can move, since other cases use those names for
  other content.
- Two scaffolds extend the fixture's Modules line with the same Node block
  (`plugin/evals/24-should-fit/scaffold.sh:34`, `plugin/evals/25-resolve-duplicate/scaffold.sh:78`),
  and cases 21, 24 and 25 end with the same commit-then-branch lines. A helper in
  `plugin/evals/_fixture/` could hold both.
- The "trivial side-fix policy" in `CLAUDE.md` and the trivial review tier in
  `simple-session` use the same word for different things. Rename one.

## Harness-owned scripts listed one by one

**Priority: Low** · **Category:** Tooling · **Status:** Ready ·
**Next review date:** 2027-02-18 · **Added:** 2026-11-10 · **Trigger to act:** a third script in
`.claude/yotamake/`.

The trigger has fired: there are six. `install.sh`'s `managed` list and `scripts/test-install.sh`
name each harness-owned script in `.claude/yotamake/`. Matching `.claude/yotamake/*.sh` by pattern
would save an edit in both for each new script.

## The size check can misjudge a change

**Priority: Low** · **Category:** Skills · **Status:** Waiting ·
**Next review date:** 2027-02-19 · **Added:** 2026-11-14 · **Trigger to act:** a user, an eval run or a
session report shows a change wrongly called too big for one session, or one that should
have been, or an estimate far from the real size.

From the same review. The fixed tests it named (more than one new interface, a schema change
plus other code, and so on) are gone. A session is now sized by review, revert and
decisions, against the `Session size` line
([DDR-0003](./decisions/ddr/0003-session-size-principle.md)). The signals
are still a judgment. A session report now gives the estimate beside the real size (not for
trivial changes). Keep collecting misjudged cases, and tune from them the default limit, the
signals, and the point where local autopilot splits a session on size
(`plugin/reference/autopilot.md`). Case 03 covers the too-big path, and case 24 a change the old tests wrongly called too big.

## Size warning hook

**Priority: Low** · **Category:** Hooks · **Status:** Waiting ·
**Next review date:** 2027-02-19 · **Added:** 2026-11-19 · **Trigger to act:** session reports show
sessions that passed the `Session size` limit without `simple-session`'s "Stop partway"
firing.

The size check and the stop partway are skill text only (DDR-0003). A non-blocking
`PostToolUse` hook could warn once when the diff passes the limit. It would be a new kind of
rule for the step evaluator (ADR-0019), and it would need the limit in `project.conf`, so
wait until reports show the skill text is not enough.

## A middle tier between the two session skills

**Priority: Low** · **Category:** Skills · **Status:** Waiting ·
**Next review date:** 2027-02-19 · **Added:** 2026-11-19 · **Trigger to act:** users or reports show
`multi-session` used for work a little over the limit that needs no plan or folder.

Left out of the session sizing rework (ADR-0010). One branch, a step list and a commit per
step, with no working folder. It differs from the lighter review tier in "Session overhead on
small changes", which is about cost, not size.

## Autopilot commands that prompt

**Priority: Low** · **Category:** Tooling · **Status:** Waiting ·
**Next review date:** 2027-03-25 · **Added:** 2026-12-25 · **Trigger to act:** a user reports that an
autopilot run waited at a permission prompt for one of these commands.

Autopilot runs `autopilot.mjs`, `git stash push`, `git stash apply` and `git reset --soft`. None is under
`allow` in the template's settings, so each can prompt outside auto mode, and a prompt at night
holds the run. S0's last message says to use auto mode. Allowing them in the template would reach
every project, and `autopilot.mjs` has a path that differs per machine and version. The same holds
for `evaluate.sh`, `pr-review.sh`, `toki`, `push-guard.sh approve` and, at `Autonomy: pr`, `gh pr create`:
DDR-0009, item 1, adds no allow rule for `gh`, since a broad one would also allow a merge.

## Autopilot context growth

**Priority: Low** · **Category:** Skills · **Status:** Waiting ·
**Next review date:** 2027-02-18 · **Added:** 2026-11-12 · **Trigger to act:** an autopilot run whose main
conversation compacts before the end.

Under autopilot the main conversation runs the review: once, on the whole effort, in the
local setup, and once per session in the committed setup (DDR-0008). Its findings and fixes
land in the main context, late in a long run. A long effort may fill it. One option:
hand the review's fixes to a fix agent, and keep only its summary.

## Restate DDR-0001 with its amendments

**Priority: Low** · **Category:** Skills · **Status:** Waiting ·
**Next review date:** 2027-03-29 · **Added:** 2026-12-29 · **Trigger to act:** the next change to how parallel
sessions run, commit or merge, or to when a session may start.

[DDR-0001](./decisions/ddr/0001-parallel-sessions-in-worktrees.md) has three amendments, and
`docs/decisions/README.md` asks for a new record at the third. Write one that states the rules for
parallel sessions as they stand, and supersede DDR-0001. None of the amendments is in doubt, so it can
wait.

## Spawn worktree sessions from the main conversation

**Priority: Low** · **Category:** Skills · **Status:** Waiting ·
**Next review date:** 2027-02-18 · **Added:** 2026-11-11 · **Trigger to act:** users find opening one Claude
Code conversation per worktree too slow, or a subagent can stop and ask the user before a
commit.

[DDR-0001](./decisions/ddr/0001-parallel-sessions-in-worktrees.md) has the user open a
conversation in each worktree, so every session keeps its own stop before commit
(`simple-session`, "Stop and report"). [ADR-0020](./decisions/adr/0020-autopilot-run-with-an-owner.md) now lets
the main conversation run sessions as subagents under autopilot, but one at a time on one
branch. What is left: the main conversation starts one `isolation: "worktree"` subagent per
parallel session. That would need a new ADR superseding ADR-0020, which rules out parallel
sessions under autopilot.

## Plugin agent definitions

**Priority: Low** · **Category:** Skills · **Status:** Waiting ·
**Next review date:** 2027-02-18 · **Added:** 2026-11-11 · **Trigger to act:** the agent briefs in skills grow
long, or the same brief is repeated in two or more skills.

Skills hand work to Claude Code's built-in agents, with the brief in the skill text
(`multi-session` S0). Shipping definitions in `plugin/agents/` would let skills share a
brief, but it changes the Architecture Style line.

## A feature folder with a feedback log

**Priority: Low** · **Category:** Skills · **Status:** Waiting ·
**Next review date:** 2027-02-18 · **Added:** 2026-11-18 · **Trigger to act:** a user asks to note
what they found while testing a merged change and have a later session work through it, or
such notes get lost between sessions.

From the comparison with [Claude Flow](https://github.com/kennyjpowers/claude-flow) of
2026-11-18. It keeps each feature in one folder, `doc/specs/<slug>/`, with numbered files for
each stage: `01-brainstorm`, `02-specification`, `03-tasks`, `04-implementation`,
`05-feedback`. `/feedback:add` writes down an item found after testing, and
`/feedback:resolve` sorts the open items and either fixes them or puts them off.
Yotamake has the `spec` file and a `multi-session` working folder, but nothing that keeps
feedback after the merge. A small version: a `feedback.md` next to the spec, or a step in
`spec`, that a later session reads as its task list. Before adding a new folder kind, check
it against the four doc kinds and the backlog (`docs/README.md`). Feedback that
outlives the feature already belongs in the backlog.

## A quickstart guide

**Priority: Low** · **Category:** Reach · **Status:** Waiting ·
**Next review date:** 2027-02-18 · **Added:** 2026-11-10 · **Trigger to act:** a new user asks how to start,
or the plugin is listed somewhere public.

`README.md` is accurate but dense. A five-minute guide in `docs/guides/`: install, run
`/yotamake:setup`, make a first change, see the stop before commit.

## `scripts/check` recipes per stack

**Priority: Low** · **Category:** Skills · **Status:** Waiting ·
**Next review date:** 2027-02-18 · **Added:** 2026-11-10 · **Trigger to act:** `setup` fills in
`scripts/check` badly or slowly for a common stack.

A reference file under `plugin/reference/`, like `architecture-styles.md`, with lint, type,
test and boundary-check lines for Node, Python, Go and Rust. `setup` would read it on demand.
It stays generic: the plugin offers examples, and the project's `scripts/check` holds the
choice.

## `scripts/check` does not say where it came from

**Priority: Low** · **Category:** Tooling · **Status:** Waiting ·
**Next review date:** 2027-03-27 · **Added:** 2026-12-27 · **Trigger to act:** the next change to
`plugin/template/scripts/check`, or another user asks who owns the file.

A user of an installed repository could not tell whether `scripts/check` was the harness's or the
project's, and asked whether it should sit in a folder such as `.yotamake/`. Its header says that the
file belongs to the project, but not that the harness put it there. Add that to the header, for example:
"Started from the Yotamake template; this project owns it."

Moving the file was considered, and the advice was to leave it. It is project-owned (ADR-0001), most of
its checks are the project's own, it has to run without the plugin, and the pre-commit hook, the CI
workflow and the skills all name the path. Files that only the harness uses already sit in
`.claude/yotamake/`.

## No size cap on `CLAUDE.md`

**Priority: Low** · **Category:** Tooling · **Status:** Waiting ·
**Next review date:** 2027-02-18 · **Added:** 2026-11-18 · **Trigger to act:** this
repository's `CLAUDE.md` passes 12 KB again, or a session misses a rule because `CLAUDE.md`
is too long to follow.

`scripts/consistency.mjs` caps a `SKILL.md` at 300 lines, with a 250-line target, but nothing caps
`CLAUDE.md`, which is read whole at every start. A trim on 2026-11-18 took it from 11.9 KB to
11.0 KB by moving three rules `scripts/check` enforces into
[guides/changing-the-harness.md](./guides/changing-the-harness.md). The rest is needed on most
branches, so more cuts mean either a cap that forces moves, or tighter wording in
Architecture (3.4 KB, the largest section). Found by the review of that trim.

## Inventory names found in prose

**Priority: Low** · **Category:** Tooling · **Status:** Waiting ·
**Next review date:** 2027-02-20 · **Added:** 2026-11-20 · **Trigger to act:** a list item is
dropped from an inventory block and the docs linter stays green.

The docs linter's `inventory` rule counts a path as named when its name appears anywhere in
the block, prose included. Removing `.githooks/pre-commit` from the README's repository tree
passed, because "the pre-commit hook" in the same block still matched. The review of the
docs-drift effort found the root cause: the rule guesses which words are paths, and each
false hit added an exception (`names` mode, folders above a match, siblings beside it, the
bare-`*` skip). The general fix: a name is the first word of each list item or tree line, or
a code span; compare that set with the paths on disk, both ways. About 60 fewer lines.

## Generate the decisions index, and check it in installed repositories

**Priority: Low** · **Category:** Tooling · **Status:** Waiting ·
**Next review date:** 2027-02-20 · **Added:** 2026-11-20 · **Trigger to act:** an installed
repository's decision index is found out of step with its files, or `decision index` needs a rule
beyond those of 2026-12-29.

A decision's status now sits in four places: its Status line, its front-matter, its index row
and the table that holds the row. Its kind sits in three: its folder,
its heading and the index that lists it (DDR-0006). That added rules to `decision index` on 2026-12-29,
which met the old trigger. The second phase of that work gave the template an index for each kind, and
left this waiting: a generator would add a script and a check to every project.
This repository's `scripts/consistency.mjs` (`decision index`) keeps them in step, but the template
ships the split index with nothing to check it. The records index is generated instead
(`generate-records-index.mjs --check`, run by the docs linter). Doing the same for
`docs/decisions/` in the template would drop `decision index` and the hand edits, and reach every
installed repository.

## Docs linter line numbers skip the front-matter

**Priority: Low** · **Category:** Tooling · **Status:** Waiting ·
**Next review date:** 2027-02-20 · **Added:** 2026-11-20 · **Trigger to act:** a docs linter
finding points someone at the wrong line, or the next change to how the linter reports lines.

`splitFrontMatter` drops the front-matter before the linter counts lines, so a finding in a
doc with front-matter reports a line number too low by the front-matter's length. It was
like this before the `broken-anchor` and `inventory` rules, which share it.

## Stale-docs check: designed, not built

**Priority: Low** · **Category:** Tooling · **Status:** Waiting ·
**Next review date:** 2027-02-18 · **Added:** 2026-10-29 · **Trigger to act:** a reference doc is found wrong
in use, and this check would have flagged it.

A report of reference docs whose code changed after their `updated:` date. Design,
measurements and build plan: [backlog/stale-docs-check.md](./backlog/stale-docs-check.md).

## An `AGENTS.md` for other agents

**Priority: Low** · **Category:** Reach · **Status:** Waiting ·
**Next review date:** 2027-02-18 · **Added:** 2026-11-10 · **Trigger to act:** a project using the harness
also uses Codex, Cursor, Gemini CLI or Copilot.

Those tools read `AGENTS.md`, not `CLAUDE.md`. The installer could offer an `AGENTS.md` that
points at `CLAUDE.md`, so other agents and people follow the same facts. Skills keep reading
`CLAUDE.md` sections. The skills, hooks and `ask` rules work only in Claude Code, so other
agents would get the facts and `scripts/check` but none of the enforcement (review of
2026-11-14).

Comparison of 2026-11-18: Spec Kit and BMAD run on several agents; Yotamake runs only on
Claude Code. That is its main limit on reach, and the reason a team with mixed tools would
pick something else.

Claude Flow v2 (comparison of 2026-11-18) went tool-agnostic too. It ships only slash-command
Markdown files, which it says work with Claude Code, OpenCode and other tools, and it dropped
its hooks to get there. That shows the trade: the method can move between tools, but the
enforcement cannot. A version for other tools would carry the skills' text and
`scripts/check`, and say plainly which guards it loses.

## A dedicated architecture design skill

**Priority: Low** · **Category:** Skills · **Status:** Waiting ·
**Next review date:** 2027-02-18 · **Added:** 2026-11-15 · **Trigger to act:** users ask for quality-attribute
scenarios, a deeper comparison of options, or C4 or draw.io diagrams as deliverables. Or the
design text in `setup` and `multi-session` grows past a short paragraph each.

Design is spread across `setup`, `simple-session`, `multi-session` S0, `write-doc` and
`plugin/reference/architecture-styles.md`. Until design is its own activity, a separate skill
would only repeat these.

Reviewing the design of code that already exists is now its own skill, `improve-architecture`
(0.31.0), with its vocabulary in `plugin/reference/module-design.md`. What is left is
designing new architecture: quality-attribute scenarios, comparing options, and diagrams as
deliverables. Two ideas from the same source wait here too: asking several design questions
per round in `spec`, and having several agents each design a different interface for a
chosen candidate before picking one.

On 2026-12-29 the simple form of the second idea came in: for a major choice, a session compares two
designs itself (`module-design.md`, "Design it twice"). The design text in `setup` and
`multi-session` grew by a few pointers; the rules went into that file, so the trigger is not met.
What waits is separate agents that each make a design.

## Ideas from the pstack review

**Priority: Low** · **Category:** Skills · **Status:** Waiting ·
**Next review date:** 2027-02-18 · **Added:** 2026-11-16 · **Trigger to act:** each item names its own. Do not take them
together: the 250-line target on a `SKILL.md` and "Session overhead on small changes" say new
text has a cost.

From a review of [pstack](https://github.com/cursor/plugins/tree/main/pstack) (Cursor's
agent plugin: playbooks and principles, with no hooks or check command). It is strong at
evidence and weak at enforcement, the opposite of this harness. The review read about a
dozen of its skills; none of its text was run here. pstack is MIT-licensed. Rewrite what we
take in our own plain words.

- **Keep the rule table in step.** `docs/reference/rules-and-enforcers.md` (added
  2026-11-20) is kept current by text alone, and says so in its own row. `scripts/consistency.mjs`
  could print a note when a branch changes `CLAUDE.md` or `plugin/hooks/steps.json` but not
  the table, like its site-pages note, and fail when a `Check (name)` cell names no check.
  Found by the review of that branch. Trigger: the table is found wrong in use, or a check
  is renamed.
- **A `/yotamake:correct` skill for target repos.** Find the mistakes agents keep making
  there, fix each at the highest level that works (design, then types, then a lint whose
  error names the fix, then a test, then docs), and prove each new check fails on a real
  past mistake. Trigger: the rule table (`reference/rules-and-enforcers.md`) proves
  useful, or a user asks. Needs its own `multi-session` effort.
- **Label claims in the report.** Mark each claim in a session report as measured, inferred
  or guess, and never hand the user a check Claude could run itself. Proof by running a
  command for each review finding is too costly for every session; offer it as an opt-in
  step. Trigger: the Δ run gives cost per case. From `interrogate` and `blast-radius`.
- **Prove it on the running app.** Claude Code lists a built-in `run` skill that launches
  and drives an app. Check what it covers first. If it does not cover a repo's real use, a
  skill that generates a project-local verify skill (pstack's `create-verification-skill`)
  could. Trigger: a user reports a change that passed `scripts/check` but did not work.
- **Learn from a finished effort.** At `multi-session` close-out, sort what was learned with
  pstack's `reflect` questions: will it still be true in six months, would it change what a
  future agent does, and could a check enforce it instead of text. Skip its four-agent
  transcript review. Trigger: close-out entries keep repeating the same lessons.
- **Eval fixture leaks.** What is still open: the sandbox path `/tmp/claude-eval-*` that the
  agent can see (outside our control); the author and branch literals repeated in each
  `scaffold.sh` (one shared `_fixture/env.sh` would hold them); and case 15's
  `history.jsonl`, hand-edited for the rename, which `record.sh` should regenerate. It also
  still holds an older `simple-session` text (findings "in the report as suggestions", no
  trivial tier), so case 15 does not test the skill as shipped. Trigger: the Δ run, or the
  next re-record of case 15.
- **Watch the backlog rule's cost.** 0.34.0 writes each finding a branch does not fix into
  `docs/backlog.md` (`simple-session`, "Findings not acted on"). Two risks: parallel
  branches that each add an entry conflict in that file at merge (this rule's own branch
  did), and undone `/simplify` cleanups fill the backlog with small items whose line numbers
  go stale. Trigger: a merge conflict in `docs/backlog.md` between two session branches, or
  more than a few cleanup entries from one branch.

## Small harness ideas

**Priority: Low** · **Category:** Skills · **Status:** Waiting ·
**Next review date:** 2027-02-18 · **Added:** 2026-11-10 · **Trigger to act:** a change to the area each one
touches.

- A status line showing the branch and the current session of an effort.
- A `PreCompact` hook that writes the multi-session `log.md` entry before the context is
  compacted.
- `simple-session` suggests `/security-review` when a diff touches auth or secrets.

## No plugin icon

**Priority: Low** · **Category:** Reach · **Status:** Waiting ·
**Next review date:** 2027-02-18 · **Added:** 2026-10-29 · **Trigger to act:** `claude plugin validate
--strict` turns `ICON_MISSING` from a warning into an error, or the plugin is listed somewhere
public.
