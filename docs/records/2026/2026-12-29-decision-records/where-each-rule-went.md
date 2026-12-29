---
kind: record
date: 2026-12-29
status: current
---

# Where each rule of the split decisions went

ADR-0014, ADR-0017 and ADR-0018 each mixed an architecture decision with design decisions, and were split
into seven records ([the work](./README.md)). These tables give the new home of every numbered item,
probe, alternative, trade-off and amendment, and of the rules that ADR-0018 carried from ADR-0012 and
ADR-0016. All numbers here are those given on 2026-12-29; the
[register](../../../decisions/README.md#old-and-new-numbers) has the ones from before.

| Old record | Words | New records | Words |
|---|---|---|---|
| ADR-0014 | 2,171 | ADR-0019, DDR-0007 | 1,776 |
| ADR-0017 | 2,666 | ADR-0020, DDR-0008 | 1,791 |
| ADR-0018 | 5,643 | ADR-0021, ADR-0022, DDR-0009 | 2,689 |

## ADR-0014

| Old | What | New home |
|---|---|---|
| Item 1 | One step table | ADR-0019, item 1 |
| Item 2 | One evaluator, used by both gates | ADR-0019, item 2 |
| Item 3 | An events log per worktree, and which log an event goes to | ADR-0019, item 3 |
| Item 4 | Event sources: edit, review, prompt, check | ADR-0019, item 4; the machine prompts in full in `hooks.md`, "The commit gate" |
| Item 5 | The review rule and its window; one review per effort (local) or per session (committed) | DDR-0007, items 2 and 3 |
| Item 6 | The check rule, for a turn's end and for a commit | DDR-0007, item 1 |
| Item 7 | Skips: docs-only, and the `Review-skipped:` trailer with its reasons | DDR-0007, item 4 |
| Item 8 | Where the gate sits, how it refuses, which message it reads, merges not gated | ADR-0019, item 5; the message forms in `hooks.md`, "The commit gate" |
| "Failing open" | The gate refuses only when it can decide | ADR-0019, item 7 |
| "Readers" (amends ADR-0007, item 4) | One reader of `project.conf` per language; the short-cut in `record-event.sh` | ADR-0019, item 6 |
| "Relation": ADR-0007 | Events are runtime state, not facts, so not in `project.conf` | Left out of the new records, as it follows from where the log is: ADR-0019, item 3 |
| "Relation": ADR-0012, ADR-0013 | `git commit` is under `allow`; the final review | ADR-0019, Builds on; DDR-0007, item 4. ADR-0021, item 2, and DDR-0009, item 6, hold the two rules |
| Context: the probes | What Claude Code tells the hooks | `hooks.md`, "What Claude Code tells the hooks" |
| Alternatives | Framework, bash, session key, transcript | ADR-0019 |
| Alternatives | Reviews after the last edit, or once per commit; a step for the pull request review | DDR-0007 |
| Alternatives | A fourth amendment to ADR-0009 | Dropped: only about how ADR-0014 was written |
| Trade-offs | Bash edits, plugin off, the checkout a review counts for | ADR-0019; `hooks.md`, "Known gaps" |
| Trade-offs | A change after the review in the same turn; trust in events and trailer | DDR-0007; `hooks.md`, "Known gaps" |
| Invariants | Order only in `steps.json`; refuses only when it can decide; `scripts/check` unchanged | ADR-0019 |
| Invariants | No skip waives the check | DDR-0007 |

## Amendments to ADR-0014

| Old | What | New home |
|---|---|---|
| ADR-0017 to items 1, 2 and 6 | The `stop` action also has the run rule | ADR-0019, item 1, which points to ADR-0020, item 4 |
| ADR-0017 to item 5; its item 14 | Checkpoints and a move back start no window | DDR-0007, item 3 |
| ADR-0017 to item 7 | The reason `checkpoint` | DDR-0007, item 4 |
| ADR-0018 to item 7 (as ADR-0016 did) | A final review follows a `pr-review` fix only when ADR-0018, item 16, says so | DDR-0007, item 4, and DDR-0009, item 6 |
| DDR-0005 to item 4 | The `without-harness` event, which the gates do not read | ADR-0019, item 4 |
| DDR-0005 to item 7 | The reason `no harness` | DDR-0007, item 4 |

## ADR-0017

| Old | What | New home |
|---|---|---|
| Item 1 | On by default; what S0's last message says; where the choice is recorded | DDR-0008, item 1; the phrase "approve, step through" in `autopilot.md`, "Turning it on" |
| Item 2 | One mother branch, one agent per session, one at a time; the check runs again | ADR-0020, item 1; the steps of a session in `autopilot.md`, "Each session" |
| Item 3 | The ready rule | DDR-0008, item 2 |
| Item 3, last bullet | One plan parser on the hooks' side; the session-start script is tested against it | ADR-0020, item 2 |
| Item 4 | Decide and log | DDR-0008, item 3 |
| Item 5 | Park: when, the stash, the patch, back to `todo` | DDR-0008, item 4; the commands in `autopilot.md`, "When something is in the way" |
| Item 6 | Two attempts, counted in the run file | DDR-0008, item 5; the count in ADR-0020, item 3 |
| Item 7 | Four stops; never merges, tags, deploys or (local) pushes without a yes | DDR-0008, item 6 |
| Item 8 | The run file and its owner | ADR-0020, item 3; the fields and commands in `hooks.md`, "The run rule" |
| Item 9 | The run rule | ADR-0020, item 4 |
| Item 10 | The no-progress cap of three | ADR-0020, item 5; why three in `hooks.md`, "The run rule" |
| Item 11 | It fails open | ADR-0020, item 6 |
| Item 12 | Local checkpoints | DDR-0008, item 7 |
| Item 13 | Local: reset, review, commit, in that order | DDR-0008, item 8 |
| Item 14 | The window rule | DDR-0007, item 3 (moved in S2) |
| Item 15 | Committed setup | DDR-0008, item 9 |
| Item 16 | One end, also with parked sessions | DDR-0008, item 10 |
| Item 17 | Turned off partway | DDR-0008, item 11 |
| Context: the probes | What Claude Code does with a Stop hook, `background_tasks`, the session id | `hooks.md`, "What Claude Code tells the hooks" |
| Context: the squash test | Before the window rule, a test with two checkpoints and a reset left no step missing, though no review had run | Here; the rule is DDR-0007, item 3 |
| "Tested" | In an agent, `/simplify` ran without its parallel reviewers | `hooks.md`, "What Claude Code tells the hooks"; the rule it led to is in DDR-0008, item 8 |
| Alternatives | Outside loop, `/goal`, any conversation, owner from an edit, a branch per session | ADR-0020 |
| Alternatives | Pausing, uncommitted work, a review for each checkpoint | DDR-0008 (the first two in its Context) |
| Alternatives | Judging the squash by its message | DDR-0007 |
| Alternatives | A skipped session that blocks | DDR-0008, item 2, as the reason `skipped` counts |
| Trade-offs | What the run rule does not see; no cap in money; plugin off | ADR-0020; `hooks.md`, "Known gaps" |
| Trade-offs | More decided alone; a weaker review; a merge of checkpoints | DDR-0008 |
| Trade-offs | Trust in the `checkpoint` trailer; an early review still counts | DDR-0007 |
| Invariants | A hook never holds a conversation that does not own the run | ADR-0020 |
| Invariants | No checkpoint reaches main or a remote; the effort's commit is reviewed and has a yes | DDR-0008, items 7 and 8 |
| Invariants | A session is sized by "Check the size" | DDR-0003, which now names DDR-0008 and ADR-0020, not ADR-0011 |

## What ADR-0017 amended, and what amended it

| Old | What | New home |
|---|---|---|
| ADR-0017 to ADR-0014 | Items 1, 2, 5, 6 and 7 | See "Amendments to ADR-0014" above; the run rule is now ADR-0020, item 4 |
| ADR-0017 to ADR-0015, item 1 | The viewer uses the hooks' parser and can say nothing is ready | ADR-0020, item 2; an amendment section in ADR-0015 |
| ADR-0017 to ADR-0012, item 4 | The plan's approval is the yes for checkpoints | DDR-0008, item 7; ADR-0021, item 2 |
| ADR-0017 to DDR-0001, rule 3 | A session may start when one it needs is `skipped` | DDR-0008, item 2; an amendment section in DDR-0001 |
| ADR-0006 to DDR-0001 (through ADR-0011 and ADR-0017) | One conversation may drive session agents, under autopilot | ADR-0020, item 1; a pointer in DDR-0001 |
| ADR-0018 to items 1, 7, 13, 15 and 16, at `pr` | What the approval covers and the question at the end | DDR-0009, items 3 and 7 |
| ADR-0018 to item 12 | A single session with a spec may be a checkpoint | DDR-0009, item 5 |
| ADR-0018 to items 13 and 15 | The evaluator runs before the review | DDR-0009, item 5; DDR-0008 names it under Builds on |
| DDR-0007 to item 14 | The rule moved | DDR-0007, item 3 |

## ADR-0018

`hooks.md`, `evaluate.md`, `pr-review.md` and `autonomy-pr.md` are the reference docs that own the detail.

| Old | What | New home |
|---|---|---|
| Item 1 | `Autonomy` is `ask` or `pr`, `ask` by default; `pr` only where the work ends in a pull request; meant for auto mode; no `allow` rule for `gh` | DDR-0009, item 1; `doctor` reports the mismatch in its own skill |
| Item 2 | What counts as the approval; what the user says narrows it | DDR-0009, item 2 |
| Item 3 | What it covers | DDR-0009, item 3 |
| Item 4 | What it never covers; the other `ask` rules stay | DDR-0009, item 4; ADR-0021, items 1 and 8 |
| Item 5 | How it is recorded: `approve`, `revoke`, `show`, `yotamake-approval` | ADR-0021, item 6; `hooks.md`, "The approval and the installer"; when Claude revokes, and the row in `decisions.md`, in `autonomy-pr.md` |
| Item 6 | A project hook; the fallback in its command; no timeout, no network | ADR-0021, item 3; `hooks.md`, "The approval and the installer"; the command itself in the template's `settings.json` |
| Item 7, table | What the guard answers at `pr`, by mode | ADR-0021, item 4; in full in `hooks.md`, "The push guard" |
| Item 7, finding a push | What it reads as a command | `hooks.md`, "The push guard" |
| Item 7, a plain push | The full list, with no checkpoint in it | `hooks.md`, "A plain push"; summed up in ADR-0021, item 4 |
| Item 8 | What it answers at `ask` | ADR-0021, item 5; `hooks.md`, "The push guard" |
| Item 9 | Mistakes, not bad faith; the GitHub rule | ADR-0021, item 7; `hooks.md`, "Known gaps" |
| Item 10 | What the installer adds and removes, and when | ADR-0021, item 8; `hooks.md`, "The approval and the installer" |
| Item 11 | The evaluator: a fresh run that tries each criterion, at either `Autonomy` | ADR-0022, item 4; DDR-0009, item 5 |
| Item 12 | Its pin and cap; three rounds; `--reset` only after the user's answer | ADR-0022, items 1, 2 and 7 |
| Item 13 | Committed work only; the clone; what the run gets, may do and may not | ADR-0022, items 4 and 5; in full in `evaluate.md`, "Where it works, and what it may do" |
| Item 14 | The verdict, the exit codes, the state file | ADR-0022, items 6 and 7; `evaluate.md`, "Run it"; the fields in `evaluate.sh` |
| Item 15 | When it runs, the loop, what stops the push, parked sessions, no spec | DDR-0009, item 5; the steps for each setup in `evaluate.md`, `autopilot.md` and `autonomy-pr.md` |
| Item 16, caps | $15 a run, or the line's cap; hitting it fails loudly | ADR-0022, item 2 |
| Item 16, one shared runner | `model-run.sh`; a stopped script ends its run | ADR-0022, item 2 |
| Item 16, a reviewer that only reads | The `git` commands it gets | ADR-0022, item 3; the list in `pr-review.md`, "Run the review" |
| Item 16, the final review | The user decides at `ask`, Claude at `pr` by the criteria; ratings and choice posted | DDR-0009, item 6; the wording of the comment in `autonomy-pr.md` |
| Item 16, a failed review | One repeat at `pr`, then ask | DDR-0009, item 6 |
| Item 16, the script holds that limit | Three starts, `yotamake-pr-reviews`, `--again` | ADR-0022, item 7; `autonomy-pr.md`, "Answering the pull request review" |
| Item 16, the answers | Fixes that pass the check are pushed and answered at `pr` | DDR-0009, item 6 |
| Item 17 | The end of a run at `pr`; single session; phases; committed setup; what still stops it | DDR-0009, item 7; the steps, and "no session finished", in `autonomy-pr.md`, "An effort" |
| Item 18 | After the merge | DDR-0009, item 8; `autonomy-pr.md`, "After the merge" |
| Item 19 | Parallel sessions: no approval, so a push asks | DDR-0009, item 4 |
| Item 20 | The drift check covers every key; the table | ADR-0022, item 8; the table in the `doctor` skill, "Project facts" |
| Context: the probes | What Claude Code does with a hook's "ask" and "allow", a missing script, a timeout, `onFailure`, an untrusted folder; what was not probed | `hooks.md`, "What Claude Code tells the hooks" |
| Context: the probes | `structured_output`, `error_max_budget_usd`, a cap checked between turns | ADR-0022, item 2, for the cap; the header and comments of `model-run.sh` |
| Context: the probes | `git push origin feat` can update main | `hooks.md`, "A plain push" |
| Context | 18 of 83 prompts; the cost of a review; what a separate reviewer found | DDR-0009 and ADR-0022, Context |
| Alternatives | Drop the push rule; a guard in the plugin; narrower rules; a guard that refuses, or always allows | ADR-0021 |
| Alternatives | Keep the rule and have a hook allow the branch; `"onFailure": "block"` | ADR-0021, Context, for the first; `hooks.md`, the probes, for the second |
| Alternatives | A linked worktree; a code review as the evaluator; one pin for both | ADR-0022 |
| Alternatives | The author judges the criteria; a free-text verdict | ADR-0022, Context, for the first; its item 6 for the second |
| Alternatives | More values; a plan approval for single sessions | DDR-0009 |
| Alternatives | The user's say on the final review at `pr` | Left out: it follows from DDR-0009's aim, two questions |
| Alternatives | A new ADR in place of ADR-0007 | Dropped: only about how ADR-0018 was written |
| Trade-offs | The guard can be got round; it asks when it cannot read; a second command reader | ADR-0021 |
| Trade-offs | Any call with "push" asks when the script is missing | `hooks.md`, "The approval and the installer" |
| Trade-offs | Public before it is seen; Claude judges its own fixes; $105; a passed criterion is not tried again | DDR-0009 |
| Trade-offs | The evaluator runs code on the user's machine; `could-not-check` without auto mode | ADR-0022; `evaluate.md` |
| Trade-offs | One more small shell for each Bash call | Left out: no rule rests on it |
| Invariants | No merge, tag or push of main without a yes | DDR-0009 |
| Invariants | No checkpoint is pushed; the push rule never goes without the guard's hook; at `ask` the prompts are as before | ADR-0021, items 4, 5 and 8 |
| Invariants | A pin and a cap for each paid run; a failed run is never a pass; no model named in the plugin | ADR-0022 |

## What ADR-0018 amended

No later record amended ADR-0018.

| Old | What | New home |
|---|---|---|
| ADR-0018 to ADR-0007, items 1, 4 and 6 | More keys and readers; the drift check covers every key | ADR-0022, item 8; an amendment section in ADR-0007 |
| ADR-0018 to ADR-0014, item 7 | When a final review follows a fix | DDR-0007, item 4; DDR-0009, item 6 |
| ADR-0018 to ADR-0017 | Items 1, 7, 12, 13, 15 and 16 | DDR-0009, items 3, 5 and 7, whose Amends line names DDR-0008's items |

## The rules of ADR-0012 and ADR-0016 that ADR-0018 carried

| Old | What | New home |
|---|---|---|
| ADR-0012, item 1 | The `ask` rules; the deploy command; `ask` wins over `allow` | ADR-0021, item 1; the tests of precedence in `hooks.md`, "Stop points: the ask rules" |
| ADR-0012, item 2 | `git commit` under `allow`; the gate, the main-branch rule and the pre-commit hook still refuse | ADR-0021, item 2 |
| ADR-0012, item 3 | The installer removes the retired commit rule; how to bring the prompt back | ADR-0021, item 8 |
| ADR-0012, item 4 | A worktree effort's opt-in is the yes for its commits; an autopilot effort's commit waits for the yes to the report | ADR-0021, item 2, and DDR-0001 (its amendment of 2026-11-20); DDR-0008, item 8, and at `pr` DDR-0009, item 3 |
| ADR-0012, item 5 | No working around the rules, now also the guard | ADR-0021, item 7; `CLAUDE.md`, Conventions |
| ADR-0016, item 1 | An opt-in, harness-owned script; two fresh runs; the `gh` login; off without a pin | ADR-0022, items 1 and 3 |
| ADR-0016, item 2 | The pin is in `CLAUDE.md`, copied to `project.conf`; no skill or hook names a model | ADR-0022, items 1 and 8 |
| ADR-0016, item 3 | One first and at most one final review; who decides; a failed run may run again; a person can run it on any pull request | ADR-0022, item 7; DDR-0009, item 6; the last part in `README.md`, "Pull request review" |
| ADR-0016, item 4 | The author session runs it and answers every finding; pushes after the yes | DDR-0009, item 6; in the background, and no other command to avoid a prompt, in `pr-review.md` |
| ADR-0016, item 5 | Claude never merges, approves or tags; asks before it deletes the branch, never by force | DDR-0009, item 8 |
| ADR-0016, item 6 | `Review-skipped: pr-review`, and the check | DDR-0009, item 6; DDR-0007, item 4 |
| ADR-0016, item 7 | It fails loudly and then posts no summary | ADR-0022, item 2 |
| ADR-0016, item 8 | Trusted comments only; no edit, push, commit, merge, approval or close; `gh api` stays | ADR-0022, item 3 |
| ADR-0016, alternatives | CI, a scheduled task, Claude Ship; a final review always or never | ADR-0022; DDR-0009 |
| ADR-0016, alternatives | A gate step for the pull request review | DDR-0007 |
| ADR-0016, alternatives | A final review of the fixes only; a review on every push; on by default; Claude merges | The backlog entry "Measure the cost of two reviews per change" for the first; the rest are ruled out by DDR-0009, items 6 and 8, and ADR-0022, item 1 |
