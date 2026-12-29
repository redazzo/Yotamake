---
kind: decision
date: 2026-12-29
status: current
---

# ADR-0021: Stop points are permission rules, and a project hook guards pushes at `Autonomy: pr`

- **Status:** Accepted (2026-12-29)
- **Date:** 2026-12-29
- **Supersedes:** [ADR-0018](./0018-one-approval-to-a-pull-request.md), together with
  [ADR-0022](./0022-paid-runs-as-capped-project-scripts.md) and
  [DDR-0009](../ddr/0009-one-approval-to-a-reviewed-pull-request.md). No guard decides differently.
- **Amends:** [DDR-0001](../ddr/0001-parallel-sessions-in-worktrees.md), rule 6, as ADR-0012 did: worktree
  commits do not prompt (item 2).
- **Builds on:** [ADR-0001](./0001-harness-owned-and-project-owned-files.md);
  [ADR-0019](./0019-one-step-evaluator.md) (the commit gate); DDR-0009 (what an approval covers).

## Context

A skill's words do not stop Claude from pushing or merging. Claude Code's `ask` rules do, but two got in
the way:

- **Commit.** The user had said yes in the chat, so the prompt asked twice.
- **Push.** At `Autonomy: pr`, one approval covers pushing the work's branch, but a hook's "allow" does
  not override an `ask` rule. Without the rule, auto mode lets Claude push any branch, main too.

Probes (2026-12-25) found that a hook's "ask" wins over an `allow` rule, and that a call goes through when
the hook's script is missing or fails ([details](../../reference/hooks.md#what-claude-code-tells-the-hooks)).

It serves [R1](../../reference/requirements.md) and [R2](../../reference/requirements.md) (the user's yes), and
[R10](../../reference/requirements.md) (a project's edits are kept).

## Decision

In the context of git actions that reach others or lose work, facing a push rule without exceptions, we
decided for `ask` rules in the project's settings, with a project hook in place of the push rule at `pr`
(and against a guard in the plugin, or no push rule), to ask only where a yes is missing, accepting that a
hook guards against mistakes and not bad faith.

1. **The `ask` rules.** The installer merges them into `.claude/settings.json` for `git merge`, `push`,
   `rebase`, `reset --hard`, `tag`, and the forced forms of `switch` and `branch`. Projects add their
   deploy command. `ask` wins over any `allow`.
2. **`git commit` is under `allow`.** The yes comes in the chat, or earlier, by an effort's opt-in to
   worktree commits or an approved plan. The commit gate, the main-branch rule and the pre-commit hook
   still refuse.
3. **The guard is a project hook.** `.claude/yotamake/push-guard.sh` runs before each Bash call, with or
   without the plugin. The hook's command holds the fallback: for a call with "push" or "merge" in it, it
   asks when the script is missing, fails or prints anything but a decision.
4. **At `pr` it never refuses.** It asks about `gh pr merge`, and every push but one.
   - The one is a **plain push** of a branch approved in this worktree: alone in its call, to the remote
     git would choose, with nothing in the command or git's settings that sends anything else ([full
     list](../../reference/hooks.md#a-plain-push)).
   - So main, another branch, a tag, a deletion and a force push ask. So does a branch that holds a
     checkpoint: none reaches a remote.
   - For a plain push it says nothing in auto mode, so that Claude Code's classifier still reads what is
     pushed, nor in `plan` or an unknown mode. In the others it says "allow".
   - When it cannot read a call with the words `git` and `push`, or a git or Node call fails, it asks.
5. **At `ask`** it is silent while the push rule is under `ask` or `deny`. With neither, every push asks.
6. **The approval is a line in a file.** `push-guard.sh approve <branch>` adds it to `yotamake-approval`
   in the worktree's git directory. It refuses the main branch, one that does not exist, and any when
   `autonomy` is not `pr`. `revoke` removes it.
7. **Mistakes, not bad faith.** Claude could write that file, use an alias or a script, or call GitHub's
   API. It is told not to work around the rules or the guard. The real backstop is a GitHub rule on the
   main branch that requires a pull request and blocks force pushes. `setup` and `doctor` suggest one.
8. **The installer removes two rules only** (R10).
   - `Bash(git commit:*)` leaves `ask` on every run.
   - `Bash(git push:*)` leaves `ask` at `pr`, only when the guard is the harness's own copy, its hook is
     in the settings word for word, and `disableAllHooks` is not on there. At `ask` it comes back, unless
     denied.
   - Other rules stay. A person who wants a prompt back adds the rule to `.claude/settings.local.json`.
   - After a change to `Autonomy`, run the installer again. Until then there are too many prompts, never
     too few.

### Alternatives considered

- **No push rule in any project.** Projects that chose nothing would lose the prompt.
- **A guard in the plugin.** A teammate without it would have neither the rule nor the guard.
- **Narrower `ask` rules,** such as `git push origin main`. A bare `git push` on main would pass.
- **A guard that refuses.** The user could not say yes at the prompt.
- **A guard that always "allows".** It would skip the classifier, which looks for secrets.

## Consequences

- **Positive:** everyone who opens the clone has the guard.
- **Negative / accepted trade-offs:**
  - Without a GitHub rule, nothing backs the guard. Without the plugin, only the pre-commit hook refuses a
    commit.
  - A push it cannot read waits for a yes, also when nobody is there (R8).
  - It has its own command reader, beside `pre-bash-git.sh`'s.
- **Invariants this protects:** the push rule never goes without the guard's hook in place.

## References

- `plugin/template/.claude/settings.json`, `plugin/install.sh`, `scripts/test-hooks.sh`,
  `scripts/test-install.sh`
- [One approval to a pull request](../../records/2026/2026-12-25-one-approval-to-a-pull-request.md)
