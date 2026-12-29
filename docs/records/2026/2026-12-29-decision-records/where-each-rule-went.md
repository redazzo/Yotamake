---
kind: record
date: 2026-12-29
status: current
---

# Where each rule of the split decisions went

ADR-0015, ADR-0021 and ADR-0022 each mixed an architecture decision with design decisions, and were split
into seven records ([the work](./README.md)). These tables give the new home of every numbered item,
probe, alternative, trade-off and amendment, and of the rules that ADR-0022 carried from ADR-0013 and
ADR-0020. "0021" and the like name the old record.

| Old record | Words | New records | Words |
|---|---|---|---|
| ADR-0015 | 2,171 | ADR-0025, DDR-0026 | 1,789 |
| ADR-0021 | 2,666 | ADR-0027, DDR-0028 | 1,791 |
| ADR-0022 | 5,643 | ADR-0029, ADR-0030, DDR-0031 | 2,689 |

## ADR-0015

| Old | What | New home |
|---|---|---|
| Item 1 | One step table | ADR-0025, item 1 |
| Item 2 | One evaluator, used by both gates | ADR-0025, item 2 |
| Item 3 | An events log per worktree, and which log an event goes to | ADR-0025, item 3 |
| Item 4 | Event sources: edit, review, prompt, check | ADR-0025, item 4; the machine prompts in full in `hooks.md`, "The commit gate" |
| Item 5 | The review rule and its window; one review per effort (local) or per session (committed) | DDR-0026, items 2 and 3 |
| Item 6 | The check rule, for a turn's end and for a commit | DDR-0026, item 1 |
| Item 7 | Skips: docs-only, and the `Review-skipped:` trailer with its reasons | DDR-0026, item 4 |
| Item 8 | Where the gate sits, how it refuses, which message it reads, merges not gated | ADR-0025, item 5; the message forms in `hooks.md`, "The commit gate" |
| "Failing open" | The gate refuses only when it can decide | ADR-0025, item 7 |
| "Readers" (amends 0008, item 4) | One reader of `project.conf` per language; the short-cut in `record-event.sh` | ADR-0025, item 6 |
| "Relation": 0008 | Events are runtime state, not facts, so not in `project.conf` | Left out of the new records, as it follows from where the log is: ADR-0025, item 3 |
| "Relation": 0013, 0014 | `git commit` is under `allow`; the final review | ADR-0025, Builds on; DDR-0026, item 4. ADR-0029, item 2, and DDR-0031, item 6, hold the two rules |
| Context: the probes | What Claude Code tells the hooks | `hooks.md`, "What Claude Code tells the hooks" |
| Alternatives | Framework, bash, session key, transcript | ADR-0025 |
| Alternatives | Reviews after the last edit, or once per commit; a step for the pull request review | DDR-0026 |
| Alternatives | A fourth amendment to ADR-0010 | Dropped: only about how 0015 was written |
| Trade-offs | Bash edits, plugin off, the checkout a review counts for | ADR-0025; `hooks.md`, "Known gaps" |
| Trade-offs | A change after the review in the same turn; trust in events and trailer | DDR-0026; `hooks.md`, "Known gaps" |
| Invariants | Order only in `steps.json`; refuses only when it can decide; `scripts/check` unchanged | ADR-0025 |
| Invariants | No skip waives the check | DDR-0026 |

## Amendments to ADR-0015

| Old | What | New home |
|---|---|---|
| 0021 to items 1, 2 and 6 | The `stop` action also has the run rule | ADR-0025, item 1, which points to ADR-0027, item 4 |
| 0021 to item 5; its item 14 | Checkpoints and a move back start no window | DDR-0026, item 3 |
| 0021 to item 7 | The reason `checkpoint` | DDR-0026, item 4 |
| 0022 to item 7 (as 0020 did) | A final review follows a `pr-review` fix only when 0022, item 16, says so | DDR-0026, item 4, and DDR-0031, item 6 |
| 0023 to item 4 | The `without-harness` event, which the gates do not read | ADR-0025, item 4 |
| 0023 to item 7 | The reason `no harness` | DDR-0026, item 4 |

## ADR-0021

| Old | What | New home |
|---|---|---|
| Item 1 | On by default; what S0's last message says; where the choice is recorded | DDR-0028, item 1; the phrase "approve, step through" in `autopilot.md`, "Turning it on" |
| Item 2 | One mother branch, one agent per session, one at a time; the check runs again | ADR-0027, item 1; the steps of a session in `autopilot.md`, "Each session" |
| Item 3 | The ready rule | DDR-0028, item 2 |
| Item 3, last bullet | One plan parser on the hooks' side; the session-start script is tested against it | ADR-0027, item 2 |
| Item 4 | Decide and log | DDR-0028, item 3 |
| Item 5 | Park: when, the stash, the patch, back to `todo` | DDR-0028, item 4; the commands in `autopilot.md`, "When something is in the way" |
| Item 6 | Two attempts, counted in the run file | DDR-0028, item 5; the count in ADR-0027, item 3 |
| Item 7 | Four stops; never merges, tags, deploys or (local) pushes without a yes | DDR-0028, item 6 |
| Item 8 | The run file and its owner | ADR-0027, item 3; the fields and commands in `hooks.md`, "The run rule" |
| Item 9 | The run rule | ADR-0027, item 4 |
| Item 10 | The no-progress cap of three | ADR-0027, item 5; why three in `hooks.md`, "The run rule" |
| Item 11 | It fails open | ADR-0027, item 6 |
| Item 12 | Local checkpoints | DDR-0028, item 7 |
| Item 13 | Local: reset, review, commit, in that order | DDR-0028, item 8 |
| Item 14 | The window rule | DDR-0026, item 3 (moved in S2) |
| Item 15 | Committed setup | DDR-0028, item 9 |
| Item 16 | One end, also with parked sessions | DDR-0028, item 10 |
| Item 17 | Turned off partway | DDR-0028, item 11 |
| Context: the probes | What Claude Code does with a Stop hook, `background_tasks`, the session id | `hooks.md`, "What Claude Code tells the hooks" |
| Context: the squash test | Before the window rule, a test with two checkpoints and a reset left no step missing, though no review had run | Here; the rule is DDR-0026, item 3 |
| "Tested" | In an agent, `/simplify` ran without its parallel reviewers | `hooks.md`, "What Claude Code tells the hooks"; the rule it led to is in DDR-0028, item 8 |
| Alternatives | Outside loop, `/goal`, any conversation, owner from an edit, a branch per session | ADR-0027 |
| Alternatives | Pausing, uncommitted work, a review for each checkpoint | DDR-0028 (the first two in its Context) |
| Alternatives | Judging the squash by its message | DDR-0026 |
| Alternatives | A skipped session that blocks | DDR-0028, item 2, as the reason `skipped` counts |
| Trade-offs | What the run rule does not see; no cap in money; plugin off | ADR-0027; `hooks.md`, "Known gaps" |
| Trade-offs | More decided alone; a weaker review; a merge of checkpoints | DDR-0028 |
| Trade-offs | Trust in the `checkpoint` trailer; an early review still counts | DDR-0026 |
| Invariants | A hook never holds a conversation that does not own the run | ADR-0027 |
| Invariants | No checkpoint reaches main or a remote; the effort's commit is reviewed and has a yes | DDR-0028, items 7 and 8 |
| Invariants | A session is sized by "Check the size" | DDR-0018, which now names DDR-0028 and ADR-0027, not 0012 |

## What ADR-0021 amended, and what amended it

| Old | What | New home |
|---|---|---|
| 0021 to 0015 | Items 1, 2, 5, 6 and 7 | See "Amendments to ADR-0015" above; the run rule is now ADR-0027, item 4 |
| 0021 to 0017, item 1 | The viewer uses the hooks' parser and can say nothing is ready | ADR-0027, item 2; an amendment section in 0017 |
| 0021 to 0013, item 4 | The plan's approval is the yes for checkpoints | DDR-0028, item 7; ADR-0029, item 2 |
| 0021 to 0005, rule 3 | A session may start when one it needs is `skipped` | DDR-0028, item 2; an amendment section in 0005 |
| 0007 to 0005 (through 0012 and 0021) | One conversation may drive session agents, under autopilot | ADR-0027, item 1; a pointer in 0005 |
| 0022 to items 1, 7, 13, 15 and 16, at `pr` | What the approval covers and the question at the end | DDR-0031, items 3 and 7 |
| 0022 to item 12 | A single session with a spec may be a checkpoint | DDR-0031, item 5 |
| 0022 to items 13 and 15 | The evaluator runs before the review | DDR-0031, item 5; DDR-0028 names it under Builds on |
| DDR-0026 to item 14 | The rule moved | DDR-0026, item 3 |

## ADR-0022

`hooks.md`, `evaluate.md`, `pr-review.md` and `autonomy-pr.md` are the reference docs that own the detail.

| Old | What | New home |
|---|---|---|
| Item 1 | `Autonomy` is `ask` or `pr`, `ask` by default; `pr` only where the work ends in a pull request; meant for auto mode; no `allow` rule for `gh` | DDR-0031, item 1; `doctor` reports the mismatch in its own skill |
| Item 2 | What counts as the approval; what the user says narrows it | DDR-0031, item 2 |
| Item 3 | What it covers | DDR-0031, item 3 |
| Item 4 | What it never covers; the other `ask` rules stay | DDR-0031, item 4; ADR-0029, items 1 and 8 |
| Item 5 | How it is recorded: `approve`, `revoke`, `show`, `yotamake-approval` | ADR-0029, item 6; `hooks.md`, "The approval and the installer"; when Claude revokes, and the row in `decisions.md`, in `autonomy-pr.md` |
| Item 6 | A project hook; the fallback in its command; no timeout, no network | ADR-0029, item 3; `hooks.md`, "The approval and the installer"; the command itself in the template's `settings.json` |
| Item 7, table | What the guard answers at `pr`, by mode | ADR-0029, item 4; in full in `hooks.md`, "The push guard" |
| Item 7, finding a push | What it reads as a command | `hooks.md`, "The push guard" |
| Item 7, a plain push | The full list, with no checkpoint in it | `hooks.md`, "A plain push"; summed up in ADR-0029, item 4 |
| Item 8 | What it answers at `ask` | ADR-0029, item 5; `hooks.md`, "The push guard" |
| Item 9 | Mistakes, not bad faith; the GitHub rule | ADR-0029, item 7; `hooks.md`, "Known gaps" |
| Item 10 | What the installer adds and removes, and when | ADR-0029, item 8; `hooks.md`, "The approval and the installer" |
| Item 11 | The evaluator: a fresh run that tries each criterion, at either `Autonomy` | ADR-0030, item 4; DDR-0031, item 5 |
| Item 12 | Its pin and cap; three rounds; `--reset` only after the user's answer | ADR-0030, items 1, 2 and 7 |
| Item 13 | Committed work only; the clone; what the run gets, may do and may not | ADR-0030, items 4 and 5; in full in `evaluate.md`, "Where it works, and what it may do" |
| Item 14 | The verdict, the exit codes, the state file | ADR-0030, items 6 and 7; `evaluate.md`, "Run it"; the fields in `evaluate.sh` |
| Item 15 | When it runs, the loop, what stops the push, parked sessions, no spec | DDR-0031, item 5; the steps for each setup in `evaluate.md`, `autopilot.md` and `autonomy-pr.md` |
| Item 16, caps | $15 a run, or the line's cap; hitting it fails loudly | ADR-0030, item 2 |
| Item 16, one shared runner | `model-run.sh`; a stopped script ends its run | ADR-0030, item 2 |
| Item 16, a reviewer that only reads | The `git` commands it gets | ADR-0030, item 3; the list in `pr-review.md`, "Run the review" |
| Item 16, the final review | The user decides at `ask`, Claude at `pr` by the criteria; ratings and choice posted | DDR-0031, item 6; the wording of the comment in `autonomy-pr.md` |
| Item 16, a failed review | One repeat at `pr`, then ask | DDR-0031, item 6 |
| Item 16, the script holds that limit | Three starts, `yotamake-pr-reviews`, `--again` | ADR-0030, item 7; `autonomy-pr.md`, "Answering the pull request review" |
| Item 16, the answers | Fixes that pass the check are pushed and answered at `pr` | DDR-0031, item 6 |
| Item 17 | The end of a run at `pr`; single session; phases; committed setup; what still stops it | DDR-0031, item 7; the steps, and "no session finished", in `autonomy-pr.md`, "An effort" |
| Item 18 | After the merge | DDR-0031, item 8; `autonomy-pr.md`, "After the merge" |
| Item 19 | Parallel sessions: no approval, so a push asks | DDR-0031, item 4 |
| Item 20 | The drift check covers every key; the table | ADR-0030, item 8; the table in the `doctor` skill, "Project facts" |
| Context: the probes | What Claude Code does with a hook's "ask" and "allow", a missing script, a timeout, `onFailure`, an untrusted folder; what was not probed | `hooks.md`, "What Claude Code tells the hooks" |
| Context: the probes | `structured_output`, `error_max_budget_usd`, a cap checked between turns | ADR-0030, item 2, for the cap; the header and comments of `model-run.sh` |
| Context: the probes | `git push origin feat` can update main | `hooks.md`, "A plain push" |
| Context | 18 of 83 prompts; the cost of a review; what a separate reviewer found | DDR-0031 and ADR-0030, Context |
| Alternatives | Drop the push rule; a guard in the plugin; narrower rules; a guard that refuses, or always allows | ADR-0029 |
| Alternatives | Keep the rule and have a hook allow the branch; `"onFailure": "block"` | ADR-0029, Context, for the first; `hooks.md`, the probes, for the second |
| Alternatives | A linked worktree; a code review as the evaluator; one pin for both | ADR-0030 |
| Alternatives | The author judges the criteria; a free-text verdict | ADR-0030, Context, for the first; its item 6 for the second |
| Alternatives | More values; a plan approval for single sessions | DDR-0031 |
| Alternatives | The user's say on the final review at `pr` | Left out: it follows from DDR-0031's aim, two questions |
| Alternatives | A new ADR in place of ADR-0008 | Dropped: only about how 0022 was written |
| Trade-offs | The guard can be got round; it asks when it cannot read; a second command reader | ADR-0029 |
| Trade-offs | Any call with "push" asks when the script is missing | `hooks.md`, "The approval and the installer" |
| Trade-offs | Public before it is seen; Claude judges its own fixes; $105; a passed criterion is not tried again | DDR-0031 |
| Trade-offs | The evaluator runs code on the user's machine; `could-not-check` without auto mode | ADR-0030; `evaluate.md` |
| Trade-offs | One more small shell for each Bash call | Left out: no rule rests on it |
| Invariants | No merge, tag or push of main without a yes | DDR-0031 |
| Invariants | No checkpoint is pushed; the push rule never goes without the guard's hook; at `ask` the prompts are as before | ADR-0029, items 4, 5 and 8 |
| Invariants | A pin and a cap for each paid run; a failed run is never a pass; no model named in the plugin | ADR-0030 |

## What ADR-0022 amended

No later record amended 0022.

| Old | What | New home |
|---|---|---|
| 0022 to 0008, items 1, 4 and 6 | More keys and readers; the drift check covers every key | ADR-0030, item 8; an amendment section in 0008 |
| 0022 to 0015, item 7 | When a final review follows a fix | DDR-0026, item 4; DDR-0031, item 6 |
| 0022 to 0021 | Items 1, 7, 12, 13, 15 and 16 | DDR-0031, items 3, 5 and 7, whose Amends line names DDR-0028's items |

## The rules of ADR-0013 and ADR-0020 that 0022 carried

| Old | What | New home |
|---|---|---|
| 0013, item 1 | The `ask` rules; the deploy command; `ask` wins over `allow` | ADR-0029, item 1; the tests of precedence in `hooks.md`, "Stop points: the ask rules" |
| 0013, item 2 | `git commit` under `allow`; the gate, the main-branch rule and the pre-commit hook still refuse | ADR-0029, item 2 |
| 0013, item 3 | The installer removes the retired commit rule; how to bring the prompt back | ADR-0029, item 8 |
| 0013, item 4 | A worktree effort's opt-in is the yes for its commits; an autopilot effort's commit waits for the yes to the report | ADR-0029, item 2, and DDR-0005 (its amendment of 2026-11-20); DDR-0028, item 8, and at `pr` DDR-0031, item 3 |
| 0013, item 5 | No working around the rules, now also the guard | ADR-0029, item 7; `CLAUDE.md`, Conventions |
| 0020, item 1 | An opt-in, harness-owned script; two fresh runs; the `gh` login; off without a pin | ADR-0030, items 1 and 3 |
| 0020, item 2 | The pin is in `CLAUDE.md`, copied to `project.conf`; no skill or hook names a model | ADR-0030, items 1 and 8 |
| 0020, item 3 | One first and at most one final review; who decides; a failed run may run again; a person can run it on any pull request | ADR-0030, item 7; DDR-0031, item 6; the last part in `README.md`, "Pull request review" |
| 0020, item 4 | The author session runs it and answers every finding; pushes after the yes | DDR-0031, item 6; in the background, and no other command to avoid a prompt, in `pr-review.md` |
| 0020, item 5 | Claude never merges, approves or tags; asks before it deletes the branch, never by force | DDR-0031, item 8 |
| 0020, item 6 | `Review-skipped: pr-review`, and the check | DDR-0031, item 6; DDR-0026, item 4 |
| 0020, item 7 | It fails loudly and then posts no summary | ADR-0030, item 2 |
| 0020, item 8 | Trusted comments only; no edit, push, commit, merge, approval or close; `gh api` stays | ADR-0030, item 3 |
| 0020, alternatives | CI, a scheduled task, Claude Ship; a final review always or never | ADR-0030; DDR-0031 |
| 0020, alternatives | A gate step for the pull request review | DDR-0026 |
| 0020, alternatives | A final review of the fixes only; a review on every push; on by default; Claude merges | The backlog entry "Measure the cost of two reviews per change" for the first; the rest are ruled out by DDR-0031, items 6 and 8, and ADR-0030, item 1 |
