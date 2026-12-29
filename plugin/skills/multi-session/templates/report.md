# Report — <Effort title>

Autopilot run, <yyyy-mm-dd>. Mother branch `<branch>`; the work is uncommitted until your yes
(in a committed setup: <N> commits ahead of `<main-branch>`).
<At `Autonomy: pr`, instead: Mother branch `<branch>`, pull request <link>.>
<One or two sentences: what the effort set out to do, and whether it did.>

## Parked: needs your answer

<Leave out this section when no session is parked. A design conflict the final review found and
could not fix goes here too, above the table.>

| Session | What it waits for, with a recommendation | Sessions waiting for it | Its work so far |
|---|---|---|---|
| S3 | <question> | S5 | <stash name, or "none"> |

The finished work can land without these. The folder stays, and they run later, from an
up-to-date main branch.

## Decisions and design

- **Decision records added or changed:** <each ADR and DDR with its status; new ones are Proposed, and
  the user says yes or no to each> or "none".
- **Requirements added:** <each one quoted, with its ID. The user confirms
  or refuses each> or "none".
- **Architecture section of CLAUDE.md:** <what changed> or "unchanged".
- **The plan's Design:** <where the work differed from it, and why> or "followed as agreed".

## Changes

Each with `git diff --stat <main-branch> -- <paths>` (uncommitted work included; new files
count once the review's `git add -N` has run).

- **Code:** <a few lines>
  ```
  <diffstat>
  ```
- **Tests:** <a few lines>
  ```
  <diffstat>
  ```
- **Docs:** <a few lines>
  ```
  <diffstat>
  ```

## Acceptance criteria

<Leave out this section when the effort has no `spec.md`.>

| ID | Met? | How it was checked |
|---|---|---|
| A1 | yes | <test name, check or manual step> |

**Evaluator:** <its last result for each criterion, with the evidence in a line and the rounds
used. `fail` first, then `could-not-check`, with what the user should do to check it. Or "did not
run", and why.>

## Checks and review

- **`scripts/check`:** <the summary lines from the last run>
- **Review:** <the one review of the whole effort, from `log.md`: what each part of
  `simple-session`, "Review", found, fixed and left and why, or why it was skipped
  (docs-only, trivial)>
- **Duplicate check:** <only when toki is installed: the result, and its question for each
  finding, as `duplicate-check.md` says. Otherwise leave this line out.>
- **Pull request review:** <only at `Autonomy: pr`, with the review on: what it found, what was
  fixed or not and why, and whether the final review ran. Otherwise leave this line out.>
- **Size:** <per session, the estimate beside the real size, from `log.md`; then the total>
- **From the sessions' reports:** <tests seen failing first (Test-first), root causes of bug
  fixes> or "none"

## Assumed decisions

Questions decided without asking you. Confirm or change each.

| ID | Session | Question | Assumed answer | What it costs if wrong |
|---|---|---|---|---|

## Commits

<Local setup: the commits your yes will make (the effort, the bump, the merge), and the last
checkpoint's hash, which holds the work as it was before the review. Committed setup:
`git log --oneline <main-branch>..HEAD`.>

## Left open

<Stops, sessions split on size, findings no session fixed, backlog entries added, stashes left,
anything for the user to do.>

---

**Merge `<branch>` into `<main-branch>`?** <Or: push `<branch>` and open a pull request?>
<When the `Pull request review` line in CLAUDE.md names a model, add that you will then
run the pull request review, which costs money, and answer it.>
<At `Autonomy: pr`, ask only this instead: **Shall I merge <link> into `<main-branch>`?**
(**Will you merge <link>?** where the `Integration` line says that the user does it.) When something stopped the
work before the push, keep the question above, and say what stopped it.>
