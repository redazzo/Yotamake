#!/usr/bin/env bash
# Checks rules of consistency.mjs on made-up files. "project conf": each project.conf key
# against its CLAUDE.md line (ADR-0022, item 8). "decision index" and "decision citations": the
# number and kind of each decision, and how other files cite it (DDR-0006). Exit 1 if any case fails.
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
# repository whose decisions agree, with one file replaced or added. ADR-0001 and DDR-0001 are in
# force; ADR-0002 is superseded by DDR-0001. A record that does not exist is written as a kind and
# a number apart, since the rule reads this file too.
repo="$tmp/repo"
decision() {   # decision <kind> <number> <Status line> <front-matter status>
    printf -- '---\nkind: decision\ndate: 2026-01-01\nstatus: %s\n---\n\n# %s-%s: Title\n\n- **Status:** %s\n' "$4" "$1" "$2" "$3"
}
index() {      # index <row of DDR-0001> <row to add to the ADRs in force>
    local head='| No. | Title | Status |\n|---|---|---|\n'
    printf "# Decisions\n\n## Architecture decisions (ADR)\n\n### In force\n\n$head"
    printf '| [0001](./adr/0001-a.md) | A | Accepted |\n%s\n' "${2:-}"
    printf "\n### Superseded and withdrawn\n\n$head"
    printf '| [0002](./adr/0002-c.md) | C | Superseded by [DDR-0001](./ddr/0001-b.md) |\n'
    printf "\n## Design decisions (DDR)\n\n### In force\n\n$head%s\n" "$1"
}
row='| [0001](./ddr/0001-b.md) | B | Accepted |'
decisions_are() {
    local want=$1 out got=0 d="$repo/docs/decisions"
    rm -rf "$repo"
    mkdir -p "$d/adr" "$d/ddr" "$repo/docs/records/2026"
    git init -q "$repo"
    decision ADR 0001 Accepted current > "$d/adr/0001-a.md"
    decision DDR 0001 Accepted current > "$d/ddr/0001-b.md"
    decision ADR 0002 'Superseded by [DDR-0001](../ddr/0001-b.md)' superseded > "$d/adr/0002-c.md"
    index "$row" > "$d/README.md"
    [[ -z "${3:-}" ]] || printf '%s\n' "$4" > "$repo/$3"
    out=$(node "$script" decisions --root "$repo" 2>&1) || got=1
    if [[ $want == ok ]]; then [[ $got == 0 && -z "$out" ]]; else [[ $got == 1 && "$out" == *"$want"* ]]; fi ||
        { echo "FAIL decisions, $2: want '$want', got '$out'"; failed=1; }
}
cite() { printf 'First line.\nSee %s-%s, item 1.' "$1" "$2"; }   # the citation is on line 2
b=docs/decisions/ddr/0001-b.md
c=docs/decisions/adr/0002-c.md
list=docs/decisions/README.md
ddr=DDR

decisions_are ok "everything agrees, with one number in both kinds"
decisions_are "$b has no heading starting" "the heading has the other kind" $b "$(decision ADR 0001 Accepted current)"
decisions_are "$b has no heading starting" "the heading names no kind" $b "$(decision Decision 0001 Accepted current)"
decisions_are "$b has the number 0004 in its heading" "the heading has another number" \
    $b "$(decision DDR 0004 Accepted current)"
decisions_are "$list lists ddr/0001-b.md in the index of ADR, not DDR" "the row is in the other index" \
    $list "$(index '' "$row")"
decisions_are "$list gives ddr/0001-b.md the number 0004" "the row has another number" $list "$(index "${row/0001/0004}")"
decisions_are "$list says ddr/0001-b.md is Proposed" "the row has another status" $list "$(index "${row/Accepted/Proposed}")"
decisions_are "$list has no row for ddr/0004-d.md" "a decision has no row" \
    docs/decisions/ddr/0004-d.md "$(decision DDR 0004 Accepted current)"
decisions_are "ddr/0001-b.md and ddr/0001-d.md are both DDR-0001" "two of a kind have one number" \
    docs/decisions/ddr/0001-d.md "$(decision DDR 0001 Accepted current)"
decisions_are "docs/decisions/0004-d.md is in neither adr/ nor ddr/" "a decision is in neither folder" \
    docs/decisions/0004-d.md "$(decision DDR 0004 Accepted current)"
decisions_are "$c is superseded by ddr/0009-x.md" "the successor does not exist" \
    $c "$(decision ADR 0002 'Superseded by [it](../ddr/0009-x.md)' superseded)"
decisions_are "its Status line links no decision" "the successor is not linked" $c "$(decision ADR 0002 Superseded superseded)"

decisions_are ok "a file cites one of each kind" notes.md "$(cite DDR 0001; cite ADR 0002)"
decisions_are "notes.md:2 cites $ddr-0002, which does not exist" "a file cites a kind that has no such number" \
    notes.md "$(cite DDR 0002)"
decisions_are "hook.sh:2 cites $ddr-0002" "a script does" hook.sh "$(cite DDR 0002)"
decisions_are "$c:11 cites $ddr-0002" "a superseded decision does" \
    $c "$(decision ADR 0002 'Superseded by [DDR-0001](../ddr/0001-b.md)' superseded; cite DDR 0002)"
decisions_are "2026-01-01-x.md:2 cites $ddr-0002" "a work record does" docs/records/2026/2026-01-01-x.md "$(cite DDR 0002)"
decisions_are "CHANGELOG.md:2 cites $ddr-0002" "the changelog does" CHANGELOG.md "$(cite DDR 0002)"
decisions_are "notes.md:1 has a link named ADR-0001 that goes to DDR-0001" "a link names the other kind" \
    notes.md '[ADR-0001](docs/decisions/ddr/0001-b.md)'
decisions_are "notes.md:1 has a link named 0001 that" "a link names no kind" notes.md '[0001](docs/decisions/ddr/0001-b.md)'
decisions_are "$b:11 has a link named DDR-0001 that goes to ADR-0001" "a decision links the other folder" \
    $b "$(decision DDR 0001 Accepted current; printf '\n[DDR-0001](../adr/0001-a.md)')"
decisions_are "0001-a.md:11 has a link named DDR-0001 that goes to ADR-0002" "a decision links its own folder" \
    docs/decisions/adr/0001-a.md "$(decision ADR 0001 Accepted current; printf '\n[DDR-0001](./0002-c.md)')"
decisions_are "notes.md:1 has a link named ADR-0001 that goes to DDR-0001" "a link with more words names the other kind" \
    notes.md '[ADR-0001, item 2](docs/decisions/ddr/0001-b.md)'
decisions_are ok "a numbered file elsewhere is no decision" notes.md '[0001](./0001-step.md)'
decisions_are ok "a link goes to the record it names" notes.md '[DDR-0001](docs/decisions/ddr/0001-b.md)'
# git lists a repository inside this one, such as a linked worktree, as a folder. $repo is the last
# case's, which agrees.
git init -q "$repo/nested" && echo x > "$repo/nested/a.md"
git -C "$repo/nested" add a.md && git -C "$repo/nested" -c user.name=t -c user.email=t@example.com commit -qm x
out=$(node "$script" decisions --root "$repo" 2>&1) ||
    { echo "FAIL decisions, a repository inside this one: ${out:0:300}"; failed=1; }

exit $failed
