#!/usr/bin/env bash
# Checks the "project conf" rule of consistency.mjs on made-up files: each project.conf key
# against its CLAUDE.md line (ADR-0022, item 20). Exit 1 if any case fails.
set -uo pipefail
script="$(cd "$(dirname "$0")" && pwd)/consistency.mjs"
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
failed=0

# conf_is <ok, or text in the failure> <CLAUDE.md lines> <project.conf lines>. Both start with a
# main branch that agrees.
conf_is() {
    local want=$1 out got=0
    printf '## Branching and releases\n\n- **Main branch:** `main`. Text.\n%b\n## Next\n\n- **Autonomy:** `x`\n' "$2" > "$tmp/CLAUDE.md"
    printf 'main-branch main\n%b\n' "$3" > "$tmp/project.conf"
    out=$(node "$script" project-conf "$tmp/CLAUDE.md" "$tmp/project.conf" 2>&1) || got=1
    if [[ $want == ok ]]; then [[ $got == 0 ]]; else [[ $got == 1 && "$out" == *"$want"* ]]; fi ||
        { echo "FAIL project conf, '$2' and '$3': want '$want', got '$out'"; failed=1; }
}
docs='- **Docs-only:** files under `docs/` and Markdown files at the\n  root other than `CLAUDE.md`.\n'
review='- **Pull request review:** `m-1, high`, at most `$20` a run.\n'
judge='- **Evaluator:** `m-2, low`. <!-- at most `$9` a run -->\n'

conf_is ok "" ""                                      # every default
conf_is ok "- **Autonomy:** \`ask\` or \`pr\`.\n$docs" ""
conf_is ok "" "autonomy ask\npr-review-model none\nevaluator-model none\nevaluator-budget 5"
conf_is ok "- **Autonomy:** \`pr\`.\n$docs$review$judge" "autonomy pr # why\ndocs docs/*\ndocs *.md\ndocs !CLAUDE.md
pr-review-model m-1\npr-review-effort high\npr-review-budget 20.0\nevaluator-model m-2\nevaluator-effort low"
conf_is "main-branch is there 2 times" "" "main-branch trunk"
conf_is "autonomy is missing" "- **Autonomy:** \`pr\`.\n" "autonomy missing"
conf_is "autonomy is ask" "- **Autonomy:** \`pr\`.\n" ""
conf_is "autonomy is pr" "" "autonomy pr"
conf_is "it is ask or pr" "- **Autonomy:** \`merge\`.\n" "autonomy merge"
conf_is "pr-review-model is none" "$review" "pr-review-effort high\npr-review-budget 20"
conf_is "pr-review-model is m-1" "" "pr-review-model m-1"
conf_is "pr-review-effort is low" "$review" "pr-review-model m-1\npr-review-effort low\npr-review-budget 20"
conf_is "pr-review-budget is 15" "$review" "pr-review-model m-1\npr-review-effort high"
conf_is "evaluator-model is m-1" "$judge" "evaluator-model m-1\nevaluator-effort low"
conf_is "evaluator-effort is missing" "$judge" "evaluator-model m-2"
conf_is "evaluator-budget is 9" "$judge" "evaluator-model m-2\nevaluator-effort low\nevaluator-budget 9"
conf_is "docs guides/*" "$docs" "docs guides/*"
conf_is "does not name Markdown" "- **Docs-only:** files under \`docs/\`.\n" "docs docs/*\ndocs *.md"
conf_is "docs !AGENTS.md" "$docs" "docs docs/*\ndocs !AGENTS.md"
conf_is "docs docs/*" "- **Docs-only:** \`guides/\`.\n" ""   # no docs key means the default
conf_is "not a key" "" "autonmy pr"
printf 'x\n' > "$tmp/CLAUDE.md"; : > "$tmp/project.conf"
node "$script" project-conf "$tmp/CLAUDE.md" "$tmp/project.conf" >/dev/null 2>&1 && { echo "FAIL project conf: no main branch anywhere"; failed=1; }

exit $failed
