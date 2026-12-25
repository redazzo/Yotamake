#!/usr/bin/env bash
# Hook for the step evaluator (steps.mjs, ADR-0015): record a session step that is not an
# edit, or an agent run. Called as:
#   record-event.sh review   PreToolUse on Skill, and UserPromptExpansion (a typed /simplify
#                            or /code-review)
#   record-event.sh prompt   UserPromptSubmit
#   record-event.sh run      SubagentStart, SubagentStop, and PostToolUse on TaskStop, which
#                            stops an agent without a SubagentStop (ADR-0016)
# A call of the without-harness skill comes in as a review too; steps.mjs logs it as an event of
# its own (ADR-0023), and it starts the events log when there is none.
# steps.mjs keeps only the exact review skills in steps.json, and skips the prompts Claude
# Code sends itself (MACHINE_PROMPTS: a background agent's <task-notification>, a subagent's
# <agent-message> hand-back). A review or prompt goes to the events log of the hook's cwd, a
# run to the repository's run log, which no gate reads. It never blocks.
#
# It fires on every prompt, Skill call and agent, so it stays cheap. Text checks in bash drop
# a Skill call that names none of these skills, those machine prompts and a TaskStop of
# something other than an agent; steps.mjs decides exactly. While the tree has no events log
# yet, a prompt or a review changes no decision (the review window starts at the first
# edit), so it exits before starting Node; a run does so where scripts/check writes no stamp.

here=${BASH_SOURCE[0]%/*}
[[ "${BASH_SOURCE[0]}" == */* ]] || here=.
. "$here/lib.sh"

in=$(cat)
case $1 in
    review) [[ $in == *simplify* || $in == *code-review* || $in == *without-harness* ]] || exit 0 ;;
    prompt) [[ $in != *'"prompt":"<task-notification>'* && $in != *'"prompt":"<agent-message '* ]] || exit 0 ;;
    run) [[ $in == *Subagent* || $in == *local_agent* ]] || exit 0 ;;
esac
if [[ $in =~ \"cwd\":[[:space:]]*\"([^\"\\]*)\" ]]; then
    cwd=${BASH_REMATCH[1]}
    if [[ $1 != run ]]; then
        log=$(gate_file "$cwd" yotamake-events) && [[ -f "$log" || ( $1 == review && $in == *without-harness* ) ]] || exit 0
    elif [[ -d "$cwd" ]]; then
        root=$(git -C "$cwd" rev-parse --show-toplevel 2>/dev/null) && uses_gate_stamp "$root" || exit 0
    fi
fi
node "$here/steps.mjs" record "$1" <<<"$in" >/dev/null 2>&1
exit 0
