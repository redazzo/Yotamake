#!/usr/bin/env bash
# SessionStart hook: print one line to Claude's context when toki, an optional duplicate
# checker, is installed, so that the skills need not run a command to find out: without toki
# nothing is said and nothing is asked. Silent too in a project without the harness. It always
# exits 0.

here=${BASH_SOURCE[0]%/*}
[[ "${BASH_SOURCE[0]}" == */* ]] || here=.
. "$here/lib.sh"

command -v toki >/dev/null 2>&1 || exit 0
root=$(hook_root "$(cat)")
[[ -f "$root/.claude/yotamake/version" || -f "$root/scripts/check" ]] || exit 0
echo "Duplicate check: toki is installed."
exit 0
