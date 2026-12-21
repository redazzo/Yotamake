# Spec: the pull request review runs from a script, not CI

Written 2026-12-21 as a handoff before a `/clear`. Branch `claude/eloquent-hopper-0ifgug`,
draft pull request https://github.com/redazzo/Yotamake/pull/4 (version 0.43.0, unreleased).

## Why

The live test of `review.yml` (S3b, on the private repository `redazzo/review-spike`) failed:
three paid runs ended green and posted nothing. Claude's shell could not start on the runner
(the env scrub required a sandbox, and `socat` was missing), the action hid the reason, and a
failed review looked like a pass. Most open questions were about the action's parts (sandbox,
App token rights, bot-actor check). The user chose to drop the CI workflow and run the review
from a script instead (2026-12-21).

## Decisions (user, 2026-12-21)

- **A bash script, with a few lines of Node for JSON.** No Python, no `jq`: CLAUDE.md,
  Constraints, allows only bash, git and Node 18+.
- **Harness-owned**, so fixes reach users on refresh: `.claude/yotamake/pr-review.sh
  <pr-number> [--final]`, installed by `install.sh` like the other harness-owned scripts.
- **The pin lives in the project:** the CLAUDE.md line `Pull request review:` gives the model
  and effort (for example `claude-fable-5-2, high`; `none` turns it off), copied into
  `.claude/yotamake/project.conf` as other hook facts are (ADR-0008). The plugin stays generic.
- **Two fresh `claude -p` runs**, each with `--model` and `--effort` from the pin and only the
  tools it needs:
  1. code review: `/code-review <effort> --comment <pr>` (inline comments);
  2. broad review: a fixed prompt; Claude returns text and the script posts it as the
     summary comment with `gh`. With `--final`, the script passes in the threads and replies
     from owners, members, collaborators and bots only, and marks the summary as the final
     review.
- **Fails loudly:** non-zero exit if a run fails, posts nothing, or ran another model than
  the pin.
- **Who runs it:** the author session, after opening the pull request, in the background;
  `pr-review.md` keeps the answering part. A person can run it on any pull request.
- **Kept from the CI design:** at most two reviews (first, and one final after fixes that
  answer the first), the user merges, `Review-skipped: pr-review` on fix commits (ADR-0015),
  ask before deleting the branch, the multi-session and autopilot changes.

## Tasks, in order

1. **GitHub cleanup (user):** on `review-spike`, set `PR_REVIEW` off and delete the
   `ANTHROPIC_API_KEY` secret. Check this is done before step 2.
2. **Close `review-spike` pull requests A, B, C, E** (#1, #2, #3, #5); keep D (#4). Needs
   `redazzo/review-spike` added to the session (`add_repo`, push access for comments). The
   user said yes.
3. **Probe** on `review-spike` pull request #4 (the planted `average` bug in `calc.js`),
   from the cloud session (nested `claude` is signed in, OAuth). Costs a few dollars; the
   user said yes. Settle:
   - Q1: does `/code-review high --comment <pr>` work in `claude -p` and post inline
     comments?
   - Q2: does `--output-format json` name the model that ran, so the script can check it?
   - Q3: does the broad-review prompt return text the script can post?
   - which `--allowedTools` each run needs.
   Write the results into this file before building.

## Progress

- Task 1: done (user confirmed 2026-12-21; the proxy blocks the Actions API, so not checked).
- Task 2: done. #1, #2, #3, #5 closed; #4 open.
- Task 3: done (2026-12-21, `claude` 2.1.353, `claude-fable-5-2`, effort `high`, run from a
  clone of `review-spike` with the pull request's branch checked out). Results:
  - **Q1: yes.** `claude -p "/code-review high --comment 4"` posted 5 inline comments,
    including the planted bug at `calc.js:3`. Exit 0, $0.53. The inline-comment MCP tool is
    not there, so it posted with `gh api .../pulls/4/comments`; comments show as the person
    whose `gh` login it is. The review runs in a subagent (`Agent`). `gh pr view` fails here
    (GraphQL is blocked in cloud sessions); it fell back to `gh api` by itself.
  - **Q2: yes.** With `--output-format json`, the result's `modelUsage` has one key per model
    that ran, subagents included (here only `claude-fable-5-2`). The script fails if any key
    is not the pin. Also there: `is_error`, `subtype`, `total_cost_usd`,
    `permission_denials`. (Stream events carry a `<synthetic>` model too; use `modelUsage`.)
  - **Q3: yes.** The broad prompt (below) returned clean Markdown in `result`: a verdict
    line, then points. Exit 0, $0.28. It still repeated the planted bug once, as context.
  - **Tools.** Code review: `Bash(gh:*) Bash(git:*) Read Grep Glob Agent Skill` was enough;
    no denials (`ls` and `find` ran without being listed). Broad review: `Bash(gh:*)
    Bash(git:*) Read Grep Glob`. `--max-budget-usd` caps a run.
  - Broad prompt used: "You are reviewing pull request #N in this repository. Read the change
    with `gh pr diff N` and `gh api repos/{owner}/{repo}/pulls/N`, and read any files you
    need. A separate review already posts line-level bug findings, so do not repeat them line
    by line. Look at the change as a whole: does it do what its description says, does it fit
    the design and the rules in CLAUDE.md (if there is one), are tests and docs updated where
    they should be, and is anything missing. Do not post anything to GitHub, edit files, push,
    approve or merge. Reply with only the review text in Markdown, ready to post as one pull
    request comment: a one-line verdict first, then the points, most important first. If you
    find nothing, say so in one line."
  - `review-spike` #4 now has the 5 probe comments; A3's run will add to them.
- Task 4 split in two sessions (user, 2026-12-21). **Session A (removal): done**
  (`review.yml`, its installer step and test, upgrades entry, inventory and site rows, setup
  and doctor lines, README and CHANGELOG text, the skip line; a status note on ADR-0014).
  The installer test now checks `check.yml` the same way. **Session B (script)** also
  rewrites these, left by A: README "Review" paragraph, `pr-review.md`, `upgrades.md` 0.43.0
  line entry, template `CLAUDE.md` line, the CHANGELOG 0.43.0 bullet ("waits for that
  review"), the glossary's review-loop entry, the backlog entries "Two reviews" and "Switch
  this repository to pull requests", ADR-0014 (drop the rework note), the record.
- **Session B (script): done, committed and pushed** (2026-12-21). `pr-review.sh`, the
  `pr-review-model`/`pr-review-effort` keys, the stub-based tests (A1, A2, A4, the A3
  refusals), the skill and doc rewrites listed above. Review done: the runs also get a
  `--disallowedTools` list (no edits, commits, pushes, merges, approvals or closes; `gh api`
  stays, since the code review posts with it), and ADR-0014 amends ADR-0008 items 1 and 4.
  **Next: the live A3 run** on `review-spike` #4. The user said yes (2026-12-21): add
  `redazzo/review-spike` to the session (push access), clone it, check out #4's head, copy
  in `pr-review.sh`, pin `pr-review-model claude-fable-5-2` and `pr-review-effort high` in
  its `project.conf`, run the script, then `--final`, then `--final` again (must refuse).
  Write the results (cost, models in `modelUsage`, what was posted) here and in the record.
4. **Rework session** (`yotamake:simple-session`, on the assigned branch):
   - Commit 1, removal: `plugin/template/.github/workflows/review.yml`, its installer next
     step and `test-install.sh` case, its `upgrades.md` entry, inventory and site rows,
     `setup` and `doctor` lines, `PR_REVIEW` text in README and CHANGELOG, the `review.yml`
     line in this repository's `.claude/yotamake/skip`.
   - Commit 2, the script: `pr-review.sh`, its `install.sh` entry (harness-owned) and a
     `test-install.sh` case; the `Pull request review:` line's new value format in the
     template CLAUDE.md, the eval fixture and this repository's CLAUDE.md (`none` here), and
     `project.conf`; `pr-review.md`'s "Say what comes next" and "Read the review" for the
     script (it posts; the session waits for it, no events needed); ADR-0014 rewritten in
     place for the script (unmerged, so allowed); README, CHANGELOG, glossary, record,
     site pages the check names; a `upgrades.md` entry only if a project-owned file
     changes.
   - Then `scripts/check`, the review, and ask before the push.
5. **Pull request #4:** keep the review threads and replies. Post one comment saying the CI
   approach was dropped after the spike, linking the issues, and what replaces it. Update
   the description after the rework. The user resolves threads.
6. **Delete this file** in the last commit before the merge.

## Done when

- A1: `install.sh` installs and refreshes `pr-review.sh`; with the CLAUDE.md line `none`,
  the script exits 0 and does nothing (test in `test-install.sh`).
- A2: the script reads model and effort from `project.conf` and passes both to every
  `claude` run; it fails if a run used another model (probe Q2 decides how).
- A3: on `review-spike` #4 the script posts inline comments and one summary; `--final`
  posts one final review that sees the threads; a second `--final` refuses.
- A4: a run that posts nothing exits non-zero.
- A5: `review.yml` and every `PR_REVIEW` mention are gone from the branch;
  `scripts/check` passes.

Resume with: **"Read .sessions/spec-pr-review-script.md and continue from the first task
not done."**
