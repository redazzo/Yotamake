#!/usr/bin/env bash
# Checks rules of consistency.mjs on made-up files. "project conf": each project.conf key
# against its CLAUDE.md line (ADR-0030, item 8). "decision index" and "decision citations": the
# number and kind of each decision, and how other files cite it (DDR-0024). Exit 1 if any case fails.
set -uo pipefail
# The pre-commit hook sets these, and they would point git at this repository.
unset GIT_DIR GIT_INDEX_FILE GIT_WORK_TREE GIT_PREFIX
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

# --- the kind and number of each decision ------------------------------------------
# decisions_are <ok, or text in the failure> <what is wrong> <file> <its new text>: a made-up
# repository whose decisions agree, with one file replaced or added. 0001 is an ADR and 0002 a DDR,
# both in force; 0003 is a superseded ADR. Kinds are kept apart from numbers here, since the rule
# reads this file too.
repo="$tmp/repo"
decision() {   # decision <kind> <number> <Status line> <front-matter status>
    printf -- '---\nkind: decision\ndate: 2026-01-01\nstatus: %s\n---\n\n# %s-%s: Title\n\n- **Status:** %s\n' "$4" "$1" "$2" "$3"
}
index() {      # index <row of 0002>
    printf '# Decisions\n\n### In force\n\n| No. | Title | Status | Kind |\n|---|---|---|---|\n'
    printf '| [0001](./0001-a.md) | A | Accepted | ADR |\n%s\n' "$1"
    printf '\n### Superseded and withdrawn\n\n| No. | Title | Status | Kind |\n|---|---|---|---|\n'
    printf '| [0003](./0003-c.md) | C | Superseded by [0002](./0002-b.md) | ADR |\n'
}
decisions_are() {
    local want=$1 out got=0 d="$repo/docs/decisions"
    rm -rf "$repo"
    mkdir -p "$d" "$repo/docs/records/2026"
    git init -q "$repo"
    decision ADR 0001 Accepted current > "$d/0001-a.md"
    decision DDR 0002 Accepted current > "$d/0002-b.md"
    decision ADR 0003 'Superseded by [0002](./0002-b.md)' superseded > "$d/0003-c.md"
    index '| [0002](./0002-b.md) | B | Accepted | DDR |' > "$d/README.md"
    [[ -z "${3:-}" ]] || printf '%s\n' "$4" > "$repo/$3"
    out=$(node "$script" decisions --root "$repo" 2>&1) || got=1
    if [[ $want == ok ]]; then [[ $got == 0 && -z "$out" ]]; else [[ $got == 1 && "$out" == *"$want"* ]]; fi ||
        { echo "FAIL decisions, $2: want '$want', got '$out'"; failed=1; }
}
cite() { printf 'First line.\nSee %s-%s, item 1.' "$1" "$2"; }   # the citation is on line 2
b=docs/decisions/0002-b.md
list=docs/decisions/README.md
adr=ADR ddr=DDR

decisions_are ok "everything agrees"
decisions_are "$list says the kind of 0002-b.md is DDR, its heading says ADR" "the heading has the other kind" \
    $b "$(decision ADR 0002 Accepted current)"
decisions_are "$list says the kind of 0002-b.md is ADR, its heading says DDR" "the row has the other kind" \
    $list "$(index '| [0002](./0002-b.md) | B | Accepted | ADR |')"
decisions_are "$list says the kind of 0002-b.md is missing" "the row has no kind" \
    $list "$(index '| [0002](./0002-b.md) | B | Accepted |')"
decisions_are "$b has the number 0004 in its heading" "the heading has another number" \
    $b "$(decision DDR 0004 Accepted current)"
decisions_are "$list gives 0002-b.md the number 0004" "the row has another number" \
    $list "$(index '| [0004](./0002-b.md) | B | Accepted | DDR |')"
decisions_are "$b has no heading starting" "the heading names no kind" $b "$(decision Decision 0002 Accepted current)"
decisions_are "$list says 0002-b.md is Proposed" "the row has another status" \
    $list "$(index '| [0002](./0002-b.md) | B | Proposed | DDR |')"
decisions_are "$list has no row for 0004-d.md" "a decision has no row" \
    docs/decisions/0004-d.md "$(decision DDR 0004 Accepted current)"

decisions_are ok "a live file cites the right kind" notes.md "$(cite DDR 0002)"
decisions_are "notes.md:2 cites $adr-0002, which is $ddr-0002" "a live file cites a DDR as an ADR" notes.md "$(cite ADR 0002)"
decisions_are "hook.sh:2 cites $ddr-0001, which is $adr-0001" "a script cites an ADR as a DDR" hook.sh "$(cite DDR 0001)"
decisions_are "docs/decisions/0001-a.md:11 cites $adr-0002" "a decision in force cites the wrong kind" \
    docs/decisions/0001-a.md "$(decision ADR 0001 Accepted current; cite ADR 0002)"
decisions_are ok "a superseded decision keeps its wording" \
    docs/decisions/0003-c.md "$(decision ADR 0003 'Superseded by [0002](./0002-b.md)' superseded; cite ADR 0002)"
decisions_are ok "a work record keeps its wording" docs/records/2026/2026-01-01-x.md "$(cite ADR 0002)"
decisions_are ok "the changelog keeps its wording" CHANGELOG.md "$(cite ADR 0002)"
# git lists a repository inside this one, such as a linked worktree, as a folder. $repo is the last
# case's, which agrees.
git init -q "$repo/nested" && echo x > "$repo/nested/a.md"
git -C "$repo/nested" add a.md && git -C "$repo/nested" -c user.name=t -c user.email=t@example.com commit -qm x
out=$(node "$script" decisions --root "$repo" 2>&1) ||
    { echo "FAIL decisions, a repository inside this one: ${out:0:300}"; failed=1; }

exit $failed
