---
kind: decision
date: 2026-12-20
status: superseded
---

# ADR-0014: A plugin hook refuses `git commit` until the check and the review are done, and a fix that answers a pull request review may skip the review

- **Status:** Superseded by [ADR-0019](./0019-one-step-evaluator.md) and [DDR-0007](../ddr/0007-what-a-commit-needs.md) (2026-12-29). Was Accepted (2026-12-20), amended 2026-12-25 by ADR-0017, ADR-0018 and DDR-0005.
- **Date:** 2026-12-20
- **Work record:** [PR review loop](../../records/2026/2026-12-19-pr-review-loop.md)
- **Supersedes:** [ADR-0009](./0009-commit-gate-by-step-table.md) and its three amendments
  (2026-11-20: a subagent's hand-back is not a prompt; autopilot reviews once per effort;
  the `ask` rule on `git commit` is gone). This ADR restates the commit gate as it stands
  and adds one rule: a commit that answers a finding of the pull request review may skip
  the in-session review (item 7).
- **Amends:** [ADR-0007](./0007-facts-hooks-read-in-project-conf.md), item 4 ("Readers"),
  as ADR-0009 did: `plugin/hooks/steps.mjs` is a second reader of `project.conf` inside
  the plugin, in Node. See "Readers" below.
- **Builds on:** [ADR-0013](./0013-pr-review-loop.md) (the review loop: the author session
  answers the pull request review, and every pushed fix is followed by the final
  review); [ADR-0011](./0011-autopilot-one-commit-per-effort.md) (autopilot's local setup
  reviews once per effort); [ADR-0012](./0012-commit-gated-not-prompted.md) (`git commit` is
  allowed, with no `ask` rule behind the gate); [ADR-0007](./0007-facts-hooks-read-in-project-conf.md)
  (the gate reads `main-branch` and `docs` from `project.conf`).

## Context

A session should run `scripts/check` and both review skills (`/simplify`, `/code-review`)
on the final diff before it commits. Sessions sometimes committed before one of these had
run, and each miss was fixed by adding wording to a skill, which made the next miss more
likely. ADR-0009 (2026-11-18) moved the order into a step table and a hook. It has since
been amended three times, and a fourth change is needed, so this ADR states the whole
decision in one file, as `docs/decisions/README.md`, "Supersede or amend", asks.

The fourth change comes from the review loop (ADR-0013). Each commit starts a new review
window (item 5), so every fix commit that answers a pull request review would need both
review skills again, though the in-session review already ran on the branch and the pull
request review is what the fix answers.

Before ADR-0009, a probe (2026-11-18, Claude Code 2.1.327, four headless runs with a hook
that logged every event) found what hooks can see:

- A Skill call made by Claude fires `PreToolUse` with `tool_name` `Skill` and `tool_input`
  `{"skill":"simplify"}` or `{"skill":"code-review","args":"low"}`. Built-in skills have no
  prefix; a plugin skill is `"<plugin>:<name>"`.
- A command the user types (`/simplify`) fires no `PreToolUse`. It fires
  `UserPromptExpansion` with `"command_name":"simplify"`.
- Hook calls from a subagent carry the parent's `session_id`, plus `agent_id` and
  `agent_type`. This holds for Agent-tool subagents and for the fork `/code-review` starts.
- `cwd` is the folder `claude` started in, even after a `cd`. Only a subagent with
  `isolation: worktree` has its worktree as `cwd`.
- A failing Bash command fires `PostToolUseFailure`, not `PostToolUse`.
- `/simplify` runs inline and Claude applies its fixes with Edit afterwards. `/code-review`
  forks, and Claude fixes its findings when the fork ends. So after any fix, the last review
  is older than the last edit. A rule of "both reviews after the last edit" would refuse
  every reviewed commit that fixed something.

A subagent's report reaches the main conversation as a prompt starting
`<agent-message from="…">`, and `UserPromptSubmit` fires for it with no field that says it
is not the user's (found 2026-11-20).

This decision serves [R5](../../reference/requirements.md) (check and review before a
commit) and [R8](../../reference/requirements.md) (work goes on when the harness cannot
decide).

## Decision

In the context of a session's commit, facing steps that skill wording does not reliably
enforce, we decided for a plugin hook that refuses `git commit` while a step is missing,
driven by one step table and one evaluator over a per-worktree events log (and against a
workflow framework, a bash evaluator, state keyed by session, or "review after the last
edit"), to move the commit order out of skill text, accepting that the hook sees only what
Claude Code reports to it.

1. **One step table.** `plugin/hooks/steps.json` lists, for each gated action (`commit` and
   `stop`), the events that must come after the last `edit`, the events that must fall in
   the review window (item 5), and the skips (item 7). The order lives in this one file.
   Adding a step is a table change, not a new hook.
2. **One evaluator.** `plugin/hooks/steps.mjs`, dependency-free Node (hooks already need
   Node 18+). It parses the hook input once, appends events, and answers allow or refuse
   for an action. `stop-check-ran.sh` uses it too, so the Stop gate and the commit gate
   share the same rules.
3. **An events log per worktree.** `yotamake-events` in the worktree's git dir. One JSON
   line per event, in the order written, each with the HEAD it saw. It is keyed by worktree,
   not by session: a subagent's edits and reviews count for the checkout they touched. An
   edit event uses the git dir of the edited file; a Skill or prompt event, which has no
   path, uses the git dir of `cwd`.
4. **Event sources.**
   - `edit`: `PostToolUse` on the edit tools. A doc edit is marked `doc` (the `docs` globs
     in `project.conf`); git-ignored files are left out.
   - `review`: `PreToolUse` on `Skill` whose `skill` is exactly `simplify` or
     `code-review`, and `UserPromptExpansion` whose `command_name` is one of those. A
     plugin's `x:simplify` is a different skill and does not count.
   - `prompt`: `UserPromptSubmit`, skipping the prompts Claude Code sends itself: those
     that start with `<task-notification>` (a background agent finishing) or
     `<agent-message ` (a subagent's hand-back). The list is `MACHINE_PROMPTS` in
     `steps.mjs`; `record-event.sh` mirrors it. A prompt of a kind not yet listed counts as
     the user's, so a gap costs an extra review, never a missed one.
   - `check`: the `yotamake-check-passed` stamp that `scripts/check` writes on a passing
     full run. The project-owned `scripts/check` does not change.
5. **The review rule.** Both review skills must have run inside the review window, after
   the window's first code edit, unless a skip in item 7 holds. The window starts at the
   later of two points: the last commit (the first event whose HEAD differs from the one
   before), and the last user prompt before the last code edit. Fixes made in the review's
   own turn therefore count as reviewed. A change asked for in a later turn needs a new
   review, as `simple-session`, "Review", says. Because a commit starts a new window, each
   autopilot session in the committed setup needs its own review. In the local setup,
   autopilot sessions do not commit, and one review after close-out covers the whole
   effort (ADR-0011); the rule accepts that unchanged.
6. **The check rule.** For a turn's end, the check must have passed after this session's
   last code edit; edits a subagent made (`agent_id` set) do not count, so a background
   agent's edits do not block the main conversation's turns. For a commit, it must have
   passed after the last edit of any kind, docs and subagents' edits included, so a
   docs-only branch is checked too.
7. **Skips.** Each waives the review rule (item 5), never the check rule (item 6).
   - **Docs-only.** On a branch whose changes against the main branch are all docs (the
     `docs` globs in `project.conf`), the commit needs no review. Untracked files count as
     changes, so a code file about to be added by `git add x && git commit` is seen.
   - **A `Review-skipped: <reason>` trailer.** A commit message with this line needs no
     review events, and puts the reason in history (R5). The gate accepts any non-empty reason; the
     reasons the skills use are:
     - `trivial`: a trivial branch (`simple-session`);
     - `release bump`: the version bump commit in `plugin/reference/integrate.md`, which
       edits version files after the review;
     - `pr-review`: a commit that answers a finding of the pull request review
       (ADR-0013). The in-session review already ran on the branch before the pull request
       was opened, and the pull request review is the review this commit answers. This is
       the one exception to item 5 this ADR adds. A fix answering the first review is followed
       by the final review, as ADR-0013 item 3 says. The gate does not check that
       a `pr-review` commit only answers findings; it trusts the trailer.
8. **Where.** In the plugin's `pre-bash-git.sh`, which already recognises a `git commit`.
   It refuses with exit 2 and names the missing step on stderr, as the other hooks do. The
   refusal names the trailer reasons the skills use. It reads the message from `-m`,
   `--message`, `-F`/`--file` and the heredoc forms; a message it cannot read counts as
   having no trailer, and only the commit's own message counts. A commit that finishes a
   merge (`MERGE_HEAD` exists) is not gated, as `git merge` is not.

**Failing open (R8, and `CLAUDE.md`, Boundaries).** The gate
refuses only when it can decide: it read its input, the events log and git, and sees a step
missing. A parse error, a missing or unreadable log, a git error or a missing Node lets the
commit through. Since ADR-0012, no `ask` rule stands behind the gate, so when it cannot
decide, nothing else stops the commit but the pre-commit hook. ADR-0012 accepts that.

**Relation to other ADRs.**

- [ADR-0012](./0012-commit-gated-not-prompted.md): `git commit` is under `allow`. The gate
  and the main-branch rule in `pre-bash-git.sh` are the hook checks on a commit; the skills
  ask the user before it.
- [ADR-0013](./0013-pr-review-loop.md): the `pr-review` reason (item 7) and the final
  review that follows every pushed fix.
- [ADR-0007](./0007-facts-hooks-read-in-project-conf.md): events are runtime state in the
  git dir, not facts. They do not go in `project.conf`.
- **Readers (amends ADR-0007 item 4).** The evaluator reads `project.conf` (`docs`,
  `main-branch`), the main branch and the edited path in Node, rather than having the bash
  hooks resolve them with `lib.sh` and pass them in. That would cost one more Node start per
  hook call, since `lib.sh`'s reader starts Node too. So the plugin has one reader per
  language: `read_fact` in `lib.sh` for bash hooks, `readFact` in `steps.mjs` for the
  evaluator. `scripts/test-hooks.sh` checks that both read the same file the same way.
  Chosen by the user on 2026-11-18. One short-cut stays in bash: `record-event.sh` reads
  `cwd` with a text match and drops events that cannot count (no events log yet, a Skill
  that names neither review skill, a machine prompt) before starting Node. Anything it does
  not drop goes to `steps.mjs`, which decides exactly.

### Alternatives considered

- **A DAG or workflow framework.** It would bring an npm dependency, which the Constraints
  rule out, and the hard part is not ordering steps but seeing the events.
- **The evaluator in bash.** Reading JSON lines and comparing positions in bash is fragile,
  and the hooks already call Node.
- **State keyed by `session_id`.** It ties the gate to how Claude Code assigns ids. Keying
  by worktree covers subagents whatever their id.
- **Both reviews after the last code edit.** The probe showed it refuses every reviewed
  commit whose review led to a fix.
- **Both reviews after any edit since the last commit.** Simpler, but a change asked for in
  a later turn would pass on the old review.
- **Reading the transcript to tell machine prompts from the user's.** Each entry has an
  `origin.kind` and the `prompt_id` the hook gets, but the format is undocumented, may not
  be written yet when the hook fires, and would mean reading a file on every prompt.
- **A gate step for the pull request review, in place of the `pr-review` reason.** The gate
  cannot see GitHub, so it could not tell whether that review ran.
- **A fourth amendment to ADR-0009.** The decisions README asks for a new ADR once an ADR
  would have three amendments; the user chose this one (2026-12-20).

## Consequences

- **Positive:** a commit without a passing check, or without both reviews on a code branch,
  is refused with the missing step named. Skill wording that only repeats the order can be
  cut. The Stop gate and the commit gate share one table and one evaluator. A fix that
  answers a pull request review commits without a second in-session review.
- **Negative / accepted trade-offs:**
  - Edits made through Bash (`sed`, heredocs, scripts) fire no edit event, so the gate does
    not see them. This is a known limit with a backlog entry.
  - A new change made in the same turn after the review passes unreviewed, because the
    window does not end at the review.
  - With the plugin off (a cloud session without it, or hooks disabled), nothing refuses.
  - A review called from the main conversation counts for the checkout `claude` started
    in, because a Skill event has no path.
  - The gate trusts the events and the trailer. It sees that a review skill was called, not
    that its findings were fixed, and it does not check what a `Review-skipped:` commit
    holds.
- **Invariants this protects:** the step order lives only in `steps.json`; the gate
  refuses only when it can decide; no skip waives the check; the project-owned
  `scripts/check` does not change.

## References

- `plugin/hooks/steps.json`, `plugin/hooks/steps.mjs`, `plugin/hooks/pre-bash-git.sh`,
  `plugin/hooks/stop-check-ran.sh`, `plugin/hooks/post-edit-mark.sh`,
  `plugin/hooks/record-event.sh`, `plugin/hooks/lib.sh`, `plugin/hooks/hooks.json`
- `scripts/check` (the `yotamake-check-passed` stamp), `scripts/test-hooks.sh`
- `plugin/reference/integrate.md` (the release bump commit)
- `plugin/skills/simple-session/SKILL.md`, "Review"
- [Commit gate on session steps](../../records/2026/2026-11-18-commit-gate.md), ADR-0009's
  work record
