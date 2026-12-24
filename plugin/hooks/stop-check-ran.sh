#!/usr/bin/env bash
# Stop hook, with two rules. The step evaluator (steps.mjs, ADR-0015) decides both, by the
# "stop" row of steps.json, and one message covers both.
#
# The check rule blocks the end of a turn once when Claude edited code in this session after
# the last passing scripts/check (`simple-session`, "Run the checks"): post-edit-mark.sh logs
# each edit in the edited tree's git directory, and the project's scripts/check touches the
# stamp there when it passes. Besides the project's own tree, it looks in the repository's
# other worktrees, since an edit by absolute path into a linked worktree is logged in that
# worktree, not this one (ADR-0005). The message names each tree still to check.
#
# It lets the turn end when Claude Code is already continuing from this hook
# (stop_hook_active), when the project is not a git repository, and when no tree has a code
# edit from this session after its passing check (a question, a docs-only change, or a
# tree whose scripts/check has no stamp line). A gate with the stamp line but no checks never
# writes it, so it blocks once; the message says what to do then. A worktree whose folder is
# gone is skipped.
#
# The run rule sends Claude back while this conversation's own autopilot run has a session
# ready (ADR-0021, items 9 to 11; sendBack in run-file.mjs has the conditions). It ignores
# stop_hook_active, and gives up after a few times in a row with plan.md unchanged.
#
# If the evaluator cannot decide, the turn ends.
# Exit 2 blocks the stop and sends stderr back to Claude.

here=${BASH_SOURCE[0]%/*}
[[ "${BASH_SOURCE[0]}" == */* ]] || here=.
. "$here/lib.sh"

in=$(cat)
root=$(hook_root "$in")
common=$(git -C "$root" rev-parse --git-common-dir 2>/dev/null) || exit 0
[[ "$common" == /* ]] || common="$root/$common"
# Cheap first: on many turns no tree has an events log or an autopilot run.
found=
for f in "$common"/yotamake-{events,autopilot} "$common"/worktrees/*/yotamake-{events,autopilot}; do
    [[ -f "$f" ]] && { found=1; break; }
done
[[ -n "$found" ]] || exit 0
out=$(node "$here/steps.mjs" decide stop <<<"$in" 2>/dev/null) || exit 0
[[ -n "$out" ]] || exit 0

trees="" run="" msg=""
while IFS=$'\t' read -r tree folder session count most; do
    if [[ "$tree" == run ]]; then run=1; break; fi
    trees+="${trees:+, }$tree"
done <<<"$out"
if [[ -n "$trees" ]]; then
    msg="BLOCKED: code was edited in this session after the last passing scripts/check. Run scripts/check in $trees (cd there first)"
    # Under autopilot the review can wait for the end of the run, and the turn may not end twice.
    if [[ -n "$run" ]]; then msg+=" (simple-session, \"Run the checks\")."; else
        msg+=", and the review if it has not run, before you report (simple-session, \"Run the checks\"). If you are stopping to ask the user something first, say so and end the turn again: this hook blocks only once. If the check says no check ran, it cannot pass: say so in the report and end the turn."
    fi
fi
if [[ -n "$run" ]]; then
    msg+="${msg:+ After that, go on with the run. }AUTOPILOT: this conversation started or resumed the autopilot run of $folder, and its session $session is ready, so the turn should not end here. Go on with $session as that folder's README.md and plan.md say (multi-session, \"Autopilot\"). To end the run instead, because the user asked or it must stop for them, run: node \"$(cd "$here" && pwd)/autopilot.mjs\" stop \"<short reason>\", then end the turn. (Sent back $count of at most $most times while plan.md stays the same.)"
fi
echo "$msg" >&2
exit 2
