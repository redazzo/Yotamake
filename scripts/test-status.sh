#!/usr/bin/env bash
# Tests the status command and the model behind it (plugin/status/, ADR-0017) in throwaway
# repositories, with a fake `claude` on the PATH. Prints failures only; exit 1 if any.
# fixtures/status/ is cut down from the plan and decisions of a real effort (01ff485^);
# fixtures/status/effort/ is a made-up effort with all that the view reads.
set -uo pipefail
unset CLAUDE_CODE_SESSION_ID GIT_DIR GIT_INDEX_FILE GIT_WORK_TREE GIT_PREFIX CLAUDE_PROJECT_DIR
here="$(cd "$(dirname "$0")" && pwd)"
cli=$here/../plugin/status/cli.mjs
steps=$here/../plugin/hooks/steps.mjs
tmp=$(cd "$(mktemp -d)" && pwd -P)
server=
stop_server() { [[ -z $server ]] || { kill "$server"; wait "$server"; } 2>/dev/null; server=; }
trap 'stop_server; rm -rf "$tmp"' EXIT
failed=0
fail() { echo "FAIL $1"; failed=1; }

# The PATH has only the programs the command may need, so the real claude is never run.
mkdir "$tmp/bin" "$tmp/tmp"
# node by its real path: a version manager puts a script there that needs more programs.
ln -s "$(node -p process.execPath)" "$tmp/bin/node"; ln -s "$(command -v git)" "$tmp/bin/git"
status() { PATH=$tmp/bin TMPDIR=$tmp/tmp node "$cli" "$@"; }
# fake_claude <shell code>: what `claude` does; no_claude: there is none.
fake_claude() { printf '#!/bin/sh\nPATH=/usr/bin:/bin\necho "$*" >> "%s/calls"\n%s\n' "$tmp" "$1" > "$tmp/bin/claude"; chmod +x "$tmp/bin/claude"; }
no_claude() { rm -f "$tmp/bin/claude"; }

# want <name> <dir> <JavaScript>: the expression holds for the --json model m of dir.
want() {
    status "$2" --json > "$tmp/m.json" 2>"$tmp/err" || { fail "$1: exit $? ($(cat "$tmp/err"))"; return; }
    node -e '
const m = JSON.parse(require("fs").readFileSync(process.argv[1], "utf8"));
let ok = false;
try { ok = eval(process.argv[2]); } catch (e) { console.log(e.message); }
process.exit(ok ? 0 : 1);' "$tmp/m.json" "$3" || fail "$1: not true: $3"
}
# text_has / text_lacks <name> <dir> <regex>: the text exits 0 and does or does not match.
text_check() {
    local yes=$1 found=no out; shift
    out=$(status "$2" 2>&1) || fail "$1: exit $?"
    grep -qE -- "$3" <<<"$out" && found=yes
    [[ $found == "$yes" ]] || fail "$1: text '$out'"
}
text_has() { text_check yes "$@"; }
text_lacks() { text_check no "$@"; }
commit() { git -C "$1" add -A && git -C "$1" -c user.name=t -c user.email=t@t commit -q --allow-empty -m "$2"; }

# --- A repository with nothing in it, and none at all (A9) ---------------------
e=$tmp/empty
git init -q -b main "$e"; commit "$e" init
no_claude
want "empty repository" "$e" 'm.efforts.length === 0 && m.runs.length === 0 && m.runLog.state === "none" && m.waiting.length === 0'
text_has "says there is no effort" "$e" '^  none$'
text_has "says there is no run log" "$e" 'no run log yet'
text_has "says there is no gate" "$e" 'no gate here'
text_has "says there is no claude" "$e" 'claude is not on the PATH'
git init -q "$tmp/unborn"
text_has "a repository without a commit" "$tmp/unborn" '^Worktrees'
mkdir "$tmp/none"
out=$(status "$tmp/none" 2>&1); st=$?
[[ $st -eq 1 && "$out" == *"is not in a git repository"* ]] || fail "outside a repository: exit $st, '$out'"
status "$e" --nope >/dev/null 2>&1; st=$?
[[ $st -eq 2 ]] || fail "an unknown option: exit $st"

# --- Efforts, from the main worktree and a linked one (A3, A4, A8) -------------
r=$tmp/repo w=$tmp/linked
git init -q -b main "$r" && mkdir -p "$r/scripts" "$r/sub" "$r/.scratchpad/loop"
printf '# yotamake-check-passed\n' > "$r/scripts/check"
printf '.scratchpad/\n' > "$r/.gitignore"
printf 'x\n' > "$r/a.js"
commit "$r" init
git -C "$r" worktree add -q -b feat/y "$w"
cp "$here/fixtures/status/"*.md "$r/.scratchpad/loop/"
sessions='m.efforts[0].sessions.map((s) => s.id + ":" + s.status).join() === "S0:done,S1:done,S2:done,S3:done,S3b:todo,S4:done,S5:done,S6:done"'
want "the real plan" "$r/sub" "m.efforts.length === 1 && $sessions && m.efforts[0].next === 'S3b'"
want "a status with text after it" "$r" 'm.efforts[0].sessions[3].note === "split: S3a done, S3b below" && m.efforts[0].sessions[3].title === "The spike (F21–F24; A3, A4, A5)"'
text_has "lists a session" "$r" 'sessions done · 1 ready: S3b$'
want "from a linked worktree" "$w" "m.efforts.length === 1 && $sessions && m.efforts[0].path === '$r/.scratchpad/loop'"
want "each worktree's branch" "$w" "m.worktrees.map((t) => [t.path, t.branch, t.current].join()).join(' ') === '$r,main,false $w,feat/y,true'"
want "decisions by column name" "$r" 'm.efforts[0].decisions.map((d) => d.id + ":" + d.state).join() === "P1:answered,P12:answered,D1:answered,D2:assumed,D8:answered"'

# An effort's details, from files made as the templates say. The real plan above is from an
# older effort: it has only a plan and decisions, so what is missing is null or empty, and no
# problem.
d=$tmp/details
git init -q -b main "$d"; mkdir -p "$d/.scratchpad/new" "$d/.scratchpad/old"
cp "$here/fixtures/status/effort/"*.md "$d/.scratchpad/new/"
cp "$here/fixtures/status/plan.md" "$d/.scratchpad/old/"
effort() { want "$1" "$d" "((e, same) => $2)(m.efforts[0], (a, b) => JSON.stringify(a) === JSON.stringify(b))"; }
effort "an effort's title and goal" 'e.title === "Sign-in rework" && e.goal === "Users stay signed in safely, and can log out on every device."'
effort "an effort's criteria" 'same(e.criteria, [{ id: "A1", text: "When a user signs in, they stay signed in for 30 days." }, { id: "A2", text: "When a refresh fails, the user is logged out." }])'
effort "a session's branch, estimate and needs" 'same(e.sessions.map((s) => [s.branch, s.estimate, s.needs]), [[null, null, []], ["feat/log-in-form", "6 files, about 180 changed lines", []], ["the mother branch", "5 files, about 220 changed lines", ["S1"]], [null, null, ["S1", "S2"]]])'
effort "a session's tasks" 'same(e.sessions.map((s) => s.tasks), [[], ["Build the form, with an error for a wrong password. - Keep the error texts in one file.", "Update the guide."], ["Add the store.", "Delete expired tokens."], []])'
effort "a session's log entries" 'same(e.sessions.map((s) => s.log), [[{ heading: "2026-01-01 — S0: analysis, and the plan for S1 to S3", items: ["Wrote the plan.", "Next: S1."] }], [{ heading: "2026-01-02 — S1: log-in form", items: ["The form is merged; its error texts moved to one file.", "Left over: nothing."] }, { heading: "2026-01-03 — S1 and S2: a fix", items: ["Both use the new error texts."] }], [{ heading: "2026-01-03 — S1 and S2: a fix", items: ["Both use the new error texts."] }], []])'
effort "the last log headings" 'same(e.log.map((h) => h.slice(0, 10)), ["2026-01-02", "2026-01-03", "2026-01-04"]) && !e.problems.length'
want "an older effort without the details" "$d" '((e) => e.title === null && e.goal === null && !e.criteria.length && !e.problems.length && e.sessions.length === 8 && e.sessions.every((s) => s.branch === null && s.estimate === null && !s.tasks.length && !s.log.length))(m.efforts[1])'
text_lacks "no problem line for missing details" "$d" 'problem:'

# The same committed effort in two worktrees is one; the plan that changed last is shown.
mkdir -p "$r/.sessions/both" "$w/.sessions/both"
printf '## S1 — A — `todo`\n' > "$r/.sessions/both/plan.md"
printf '## S1 — A — `done`\n' > "$w/.sessions/both/plan.md"
touch -t 202001010000 "$r/.sessions/both/plan.md"
want "one effort in two worktrees" "$r" 'm.efforts.length === 2 && m.efforts[1].sessions[0].status === "done" && m.efforts[1].copies.length === 1'
rm -r "$r/.sessions" "$w/.sessions"

# git dates a file at checkout, so a worktree made later has the newer file and may have the
# older plan. Committed copies go by their commit; an uncommitted edit goes by its file.
c=$tmp/committed
git init -q -b main "$c" && mkdir -p "$c/.sessions/x"
at() { GIT_COMMITTER_DATE="$1" GIT_AUTHOR_DATE="$1" commit "$c" plan; }
printf '## S1 — A — `todo`\n' > "$c/.sessions/x/plan.md"; at 2020-01-01T00:00:00Z
printf '## S1 — A — `done`\n' > "$c/.sessions/x/plan.md"; at 2020-01-02T00:00:00Z
touch -t 202001020000 "$c/.sessions/x/plan.md"
git -C "$c" worktree add -q -b old "$tmp/committed-old" HEAD~1
want "a later checkout of an older plan" "$c" 'm.efforts.length === 1 && m.efforts[0].sessions[0].status === "done" && m.efforts[0].copies.length === 1'
printf '## S1 — A — `in progress`\n' > "$tmp/committed-old/.sessions/x/plan.md"
want "an uncommitted edit is the newest" "$c" 'm.efforts[0].sessions[0].status === "in progress"'

# --- What waits on the user comes first (A7) -----------------------------------
mkdir "$r/.scratchpad/odd"
cat > "$r/.scratchpad/odd/plan.md" <<'P'
```
## S9 — In a code block — `todo`
```
## S1 — Merge `a` — `b` — `waiting for review: https://example.invalid/pr/1`
## S2 — Now — `in progress (worktree ../x)`
## S3 — Later — `todo`
Needs: S2
## S4 — No status
P
printf '| ID | Session | Question | Answer |\n|---|---|---|---|\n| D1 | S2 | Use a \\| b? | — |\n| D2 | S3 | Not yet asked | — |\n| D3 | S2 | Old | yes |\n' > "$r/.scratchpad/odd/decisions.md"
fake_claude "echo '[{\"sessionId\":\"s1\",\"cwd\":\"$r/sub\",\"name\":\"one\",\"status\":\"waiting\",\"waitingFor\":\"input needed\"},{\"sessionId\":\"s2\",\"cwd\":\"$w\",\"status\":\"busy\"},{\"sessionId\":\"s3\",\"cwd\":\"/elsewhere\",\"state\":\"blocked\"}]'"
want "odd statuses" "$r" 'm.efforts[1].sessions.map((s) => [s.id, s.status, s.note].join("|")).join() === "S1|waiting for review|https://example.invalid/pr/1,S2|in progress|worktree ../x,S3|todo|,S4||"'
want "what waits" "$r" 'm.waiting.map((x) => [x.kind, x.session, x.id, x.text].join("|")).join(" ; ") === "decision|S2|D1|Use a | b? ; review|S1||https://example.invalid/pr/1 ; session|s1||one: input needed"'
want "sessions of this repository only" "$r" 'm.sessions.available && m.sessions.list.map((s) => s.id).join() === "s1,s2"'
[[ $(status "$r" | sed -n '1p;4,5p') == $'! 3 things wait on you\nWaiting on you\n  ! D1 (.scratchpad/odd, S2): Use a | b?' ]] || fail "what waits is not listed first"
text_has "names a session with no status" "$r" 'problem: S4 has no status'

# A parked session waits on the user, and so does its open decision; one for a session that
# needs it does not yet.
mkdir "$r/.scratchpad/parked"
printf '## S1 — A — `parked: a yes to `paid` runs`\n## S2 — B — `todo`\nNeeds: S1\n' > "$r/.scratchpad/parked/plan.md"
printf '| ID | Session | Question | Answer |\n|---|---|---|---|\n| D1 | S1 | Pay? | — |\n| D2 | S2 | Later? | — |\n| D3 | Close-out | End? | — |\n' > "$r/.scratchpad/parked/decisions.md"
want "what a parked session waits for" "$r" 'm.waiting.filter((x) => x.effort === ".scratchpad/parked").map((x) => [x.kind, x.session, x.id, x.text].join("|")).join(" ; ") === "decision|S1|D1|Pay? ; parked|S1||a yes to paid runs"'
text_has "a parked session waits on the user" "$r" '^  ! parked S1 \(\.scratchpad/parked\): a yes to paid runs$'
rm -r "$r/.scratchpad/parked"

# With no session left, every open decision waits, one for no numbered session too.
mkdir "$r/.scratchpad/over"
printf '## S1 — A — `done`\n## S2 — B — `todo`\n' > "$r/.scratchpad/over/plan.md"
printf '| ID | Session | Question | Answer |\n|---|---|---|---|\n| D1 | S1 | Left open? | — |\n| D2 | Close-out | Go on? | |\n| D3 | | Merge? | — |\n| D4 | Close-out | Old | yes |\n| D5 | Close-out | Taken | assumed (2026-01-01): yes |\n' > "$r/.scratchpad/over/decisions.md"
over='m.waiting.filter((x) => x.effort === ".scratchpad/over").map((x) => [x.session, x.id, x.text].join("|")).join(" ; ")'
want "a decision for later does not wait yet" "$r" "$over === ''"
sed -i.bak 's/`todo`/`skipped`/' "$r/.scratchpad/over/plan.md"
want "open decisions with no session left" "$r" "$over === 'S1|D1|Left open? ; |D2|Go on? ; |D3|Merge?'"
text_has "an open decision of a session that is over" "$r" '^  ! D1 \(\.scratchpad/over, S1\): Left open\?$'
text_has "an open decision of no numbered session" "$r" '^  ! D2 \(\.scratchpad/over\): Go on\?$'

# Without a temp folder there is no index copy, and git must not touch the real index: the
# gate and the count are not known, and the rest still shows (A9).
out=$(PATH=$tmp/bin TMPDIR=$tmp/no-such-folder node "$cli" "$r" 2>&1); st=$?
[[ $st -eq 0 && "$out" == *"Effort .scratchpad/loop: next is S3b"* && "$out" == *"uncommitted files not counted"* &&
    "$out" == *"the missing steps are not known: the index cannot be copied (ENOENT)"* ]] ||
    fail "no temp folder: exit $st, '$out'"

# git runs its own status in a submodule, on that submodule's own index: that one is not
# written either (A13). The touched file makes the index stale.
sm=$tmp/super
git init -q -b main "$sm"; git init -q -b main "$tmp/inner"; printf 'x\n' > "$tmp/inner/f"; commit "$tmp/inner" init
git -C "$sm" -c protocol.file.allow=always submodule --quiet add "$tmp/inner" sub 2>/dev/null || fail "submodule add"
commit "$sm" init
touch -t 202001010000 "$sm/sub/f"
cp "$sm/.git/modules/sub/index" "$tmp/index.before"
text_has "a repository with a submodule" "$sm" '0 uncommitted files'
cmp -s "$sm/.git/modules/sub/index" "$tmp/index.before" || fail "the view wrote a submodule's index"

# The session-start hook has its own reader of plan.md, since it runs without Node. Both give
# the same answer: the same next session, or the same words when there is none (ADR-0021).
n=$tmp/next
git init -q -b main "$n"; mkdir -p "$n/.scratchpad/p"
same_answer() { # <name> <what both say of the effort>; the plan is on stdin
    local hook view
    cat > "$n/.scratchpad/p/plan.md"
    hook=$(bash "$here/../plugin/template/.claude/yotamake/session-context.sh" "$n" | sed -n 's/^  \.scratchpad\/p: //p')
    # The hook adds the title to a next session.
    [[ $hook == "$2" || ( $2 == "next is "* && $hook == "$2 — "* ) ]] || fail "session-context.sh, $1: '$hook'"
    view=$(status "$n" | sed -n 's/^Effort \.scratchpad\/p: //p')
    [[ $view == "$2" ]] || fail "the status view, $1: '$view'"
}
same_next() { same_answer "$1" "next is $2"; }
all_done='every session is done; close-out is next'
same_next "next in the real plan" S3b < "$here/fixtures/status/plan.md"
# The templates multi-session copies, as they are: a change of format shows here.
templates=$here/../plugin/skills/multi-session/templates
same_next "next in the plan template" S0 < "$templates/plan.md"
cp "$templates/"{decisions,spec,log}.md "$n/.scratchpad/p/"
sed 's/.*"\(Autopilot: on (\)<yyyy-mm-dd>\(), mother branch\).*/\12026-01-01\2/' "$templates/README.md" > "$n/.scratchpad/p/README.md"
want "the templates" "$n" 'm.efforts[0].problems.length === 0 && m.efforts[0].sessions.map((s) => s.id + ":" + s.status).join() === "S0:in progress,S1:todo" && m.efforts[0].decisions.map((d) => d.id + ":" + d.state).join() === "D1:open" && m.efforts[0].autopilot === "on" && [m.efforts[0].title, m.efforts[0].goal, m.efforts[0].sessions[1].branch, m.efforts[0].sessions[1].estimate].every((x) => x === null)'
want "the spec and log templates" "$n" '((e) => e.criteria.map((c) => c.id).join() === "A1,A2" && !e.criteria.some((c) => /_Check:_|<!--/.test(c.text)) && e.sessions.map((s) => s.log.length).join() === "1,0")(m.efforts[0])'
run_file=$(git -C "$n" rev-parse --absolute-git-dir)/yotamake-autopilot
stopped() { printf '{"folder":"%s","owner":"s1","stopped":%s}' "$n/.scratchpad/p" "$1" > "$run_file"; }
stopped '"finished"'
want "a stopped run" "$n" 'm.efforts[0].stopped === "finished" && m.waiting.some((w) => w.kind === "stopped" && w.text === "finished")'
for why in null '"landed"'; do
    stopped "$why"; want "a run that is not waiting ($why)" "$n" 'm.efforts[0].stopped === null && !m.waiting.some((w) => w.kind === "stopped")'
done
want "a run that has landed" "$n" 'm.efforts[0].landed && m.efforts[0].autopilot === "on"'
echo '{' > "$run_file"; want "an unreadable run file" "$n" 'm.efforts[0].stopped === null'
rm "$run_file"
rm "$n/.scratchpad/p/"{decisions,spec,log,README}.md
printf '```\n## S0 — An example — `todo`\n```\n## S1 — A — `done: early`\n## S2 - B - `done` (note)\n## S3 — C — `todo`\n' | same_next "next past odd forms" S3
printf '## S1 — A — `skipped`\n## S2 — B — `done`  \n' | same_answer "next when all is over" "$all_done"
printf '## S1 — The `done` flag — `in progress`\n' | same_next "next with a status word in the title" S1

# The ready rule (ADR-0021, item 3).
same_next "past a session whose needs are not met" S3 <<'P'
## S1 — A — `parked: a yes`
## S2 — B — `todo`
Needs: S1
## S3 — C — `todo`
Needs: S4, S5 <!-- or "S1" -->
## S4 — D — `done`
## S5 — E — `skipped`
P
same_next "needs in other forms" S9 <<'P'
## S1 — A — `todo`
**Needs:** `S5` (the parser) and S6.
## S2 — B — `todo`
<!-- Needs: none -->
- Needs: S5
## S3 — C — `todo`
Needs: S1–S5
## S5 — D — `waiting for review: x`
## S6 — E — `done`
## S9 — F — `todo`
Needs: S6 and S6 (done), S6. <!-- e.g.
Needs: S5 -->
```
Needs: S5
```
# Phase 2
Needs: S5
P
printf '## S1 — A — `todo`\nNeeds: None yet\n' | same_next "needs none" S1
printf '## S1 — A — `todo`\nNeeds: <!-- S5 -->\n' | same_next "needs only a comment" S1
printf '## S1 — A — `todo`\nNeeds: —\n' | same_next "needs a dash" S1
printf '## S1 — A — `todo`\r\nNeeds: S2\r\n## S2 — B — `todo`\r\n' | same_next "Windows line ends" S2
printf '## S1 — Strip `<!--` — `done`\n<!-- never closed\n## S2 — B — `todo`\n' | same_next "a comment that is never closed" S2
printf '## S1 — A — `todo` <!-- S0 — `done` -->\n' | same_next "a comment in a heading" S1
printf '## S1 — A — `in progress (worktree ../x)`\n## S2 — B — `todo`\n' | same_next "past one in another worktree" S2
printf '## S1 — A — `todo`\n## S2 — B — `in progress`\n' | same_next "in plan order" S1
printf '## S1 — A — `parked: choose — `done` or `todo``\n## S2 — B — `todo`\n' | same_next "a status inside a parked reason" S2

# Nothing is ready, and it is not finished: both say what each session waits for.
same_answer "all that is left is parked" 'nothing is ready: S2 is parked: needs foo & a \d decision (see log.md); S3 is parked, with no reason given; S4 is parked: a yes; S5 is parked: ask the user' <<'P'
## S1 — A — `done`
## S2 — B — `parked: needs `foo` & a \d  decision` (see `log.md`)
## S3 — C — `parked`
## S4 — D — `parked` (a yes)
## S5 — E — `parked (ask)` (the user)
P
same_answer "each reason a session is not ready" 'nothing is ready: S1 waits for its review; S2 needs S1, S8 (not in the plan); S3 is in progress in another worktree; S4 is in progress in another worktree; S5 has no status; S6 has an unknown status (blocked); S7 needs S7' <<'P'
## S1 — A — `waiting for review: https://example.invalid/pr/1`
## S2 — B — `todo`
Needs: S0, S1, S8
## S3 — C — `in progress (worktree ../x)`
## S4 — D — `in progress` (worktree ../y)
## S5 — E
## S6 — F — `blocked`
## S7 — G — `todo`
Needs: S7
## S0 — Z — `done`
P
same_answer "needs that cannot be read" 'nothing is ready: S1 is parked: x; S2 needs S1–S3 (not in the plan)' <<'P'
## S1 — A — `parked: x`
## S2 — B — `todo`
Needs: S1–S3
P

# A plan or a decisions file it cannot use: a line for it, and the rest still shows (A9).
printf 'no headings\n' > "$r/.scratchpad/odd/plan.md"; printf 'no table\n' > "$r/.scratchpad/odd/decisions.md"
text_has "a malformed plan" "$r" 'problem: plan.md has no session headings'
text_has "a malformed decisions file" "$r" 'problem: decisions.md has no table'
text_has "the effort beside a malformed one" "$r" '^Effort .scratchpad/loop: next is S3b'
rm "$r/.scratchpad/odd/plan.md" && mkdir "$r/.scratchpad/odd/plan.md"
text_has "a plan that cannot be read" "$r" 'problem: plan.md cannot be read'
rm -r "$r/.scratchpad/odd"

# --- Control characters from files do not reach the terminal ---------------------
mkdir "$r/.scratchpad/esc"
printf '## S1 — a\033[31mb\302\233c\342\200\256d\re — `todo`\n' > "$r/.scratchpad/esc/plan.md"
for opt in "" --json; do
    status "$r" $opt | node -e '
const t = require("fs").readFileSync(0, "utf8");
process.exit(/a.{0,6}\[31mb.{0,6}c.{0,6}d.{0,2}e/.test(t) && !/[\x00-\x09\x0b-\x1f\x7f-\x9f\u202e]/.test(t) ? 0 : 1)' || fail "control characters in the output ($opt)"
done
rm -r "$r/.scratchpad/esc"

# --- Gate steps (A5) -------------------------------------------------------------
gate() { want "$1" "$r" "((g) => $2)(m.worktrees[0].gate)"; }
shell_note='edits made through the shell are not logged'
gate "no events" 'g.state === "no-events" && !g.missing.length'
# steps <name> <step:state,...>: each step, in the order to do them (A4).
steps_are() { gate "$1" "g.steps.map((s) => s.step + ':' + s.state).join() === '$2'"; }
steps_are "steps with no events" simplify:unknown,code-review:unknown,check:unknown
want "no gate, no steps" "$e" 'm.worktrees[0].gate.state === "off" && !m.worktrees[0].gate.steps.length'
text_has "says there are no events" "$r" 'no events logged, so the missing steps are not known'
text_lacks "no events, nothing uncommitted" "$r" "$shell_note"
printf 'y\n' > "$r/new file.js"
text_has "no events, but an uncommitted file" "$r" "$shell_note"
event() { printf '{"session_id":"s1","cwd":"%s","tool_input":{"file_path":"%s","skill":"%s"}}' "$r" "$r/a.js" "${2:-}" | node "$steps" record "$1"; }
event edit
gate "after an edit" 'g.state === "missing" && g.missing.join() === "check,simplify,code-review"'
steps_are "steps after an edit" simplify:missing,code-review:missing,check:missing
event review simplify
steps_are "steps after a review" simplify:done,code-review:missing,check:missing
decided=$(printf '{"cwd":"%s"}' "$r" | node "$steps" decide commit)
text_has "names the steps the commit gate does" "$r" "missing before a commit: $(cut -f2 <<<"$decided" | sed 's/,/, /g')\$"
text_lacks "steps missing need no note" "$r" "$shell_note"
event review code-review
touch -t 203001010000 "$r/.git/yotamake-check-passed"
gate "after every step" 'g.state === "clear" && !g.missing.length'
steps_are "steps after every step" simplify:done,code-review:done,check:done
# A clear gate beside files the hooks may not have seen does not read as ready.
printf 'z\n' >> "$r/a.js"; mkdir "$r/dir"; touch "$r/dir/1" "$r/dir/2"
want "counts uncommitted files, untracked ones too" "$r" 'm.worktrees[0].uncommitted === 4 && m.worktrees[1].uncommitted === 0 && m.worktrees[0].gate.state === "clear"'
text_has "a clear gate with uncommitted files" "$r" "but there are 4 uncommitted files, and $shell_note"
want "names the uncommitted files" "$r" 'm.worktrees[0].files.join() === "a.js,dir/1,dir/2,new file.js" && !m.worktrees[1].files.length'
git -C "$r" mv scripts/check scripts/check2
want "a renamed file is one file" "$r" 'm.worktrees[0].uncommitted === 5 && m.worktrees[0].files.includes("scripts/check2") && !m.worktrees[0].files.some((f) => /check$/.test(f))'
git -C "$r" mv scripts/check2 scripts/check
for i in {1..30}; do : > "$r/dir/many$i"; done
want "many uncommitted files" "$r" 'm.worktrees[0].uncommitted === 34 && m.worktrees[0].files.length === 20'
rm -r "$r/dir" "$r/new file.js"; git -C "$r" checkout -q a.js
text_lacks "a clear gate with nothing uncommitted" "$r" "$shell_note"
text_has "a clear gate" "$r" 'no step missing before a commit, by the logged events'
# A docs-only branch needs no review, so the log does not say that one was done.
mkdir "$r/docs"; : > "$r/docs/a.md"; cp "$r/.git/yotamake-events" "$tmp/events"
printf '{"event":"edit","path":"docs/a.md","doc":true,"head":"%s","stamp":null}\n' "$(git -C "$r" rev-parse HEAD)" > "$r/.git/yotamake-events"
steps_are "steps after a doc edit" simplify:unknown,code-review:unknown,check:done
rm -r "$r/docs"; cp "$tmp/events" "$r/.git/yotamake-events"
# Commits the main branch lacks, by the name in project.conf, and the last commit.
want "no commits ahead" "$r" 'm.worktrees.every((t) => t.ahead === 0 && t.lastCommit.subject === "init")'
a=$tmp/ahead
git init -q -b trunk "$a"; mkdir -p "$a/.claude/yotamake"; commit "$a" init
want "no main branch to compare with" "$a" 'm.worktrees[0].ahead === null'
printf 'main-branch trunk\n' > "$a/.claude/yotamake/project.conf"
git -C "$a" switch -q -c feat/z; commit "$a" one; commit "$a" "two | three"
want "commits ahead" "$a" '((t) => t.ahead === 2 && t.lastCommit.subject === "two | three" && t.lastCommit.hash === t.head && !Number.isNaN(Date.parse(t.lastCommit.t)))(m.worktrees[0])'
want "no commit at all" "$tmp/unborn" 'm.worktrees[0].ahead === null && m.worktrees[0].lastCommit === null'
echo '{"event":' >> "$r/.git/yotamake-events"
gate "a broken line in the events log" 'g.state === "unknown" && !g.missing.length'
text_has "says the log cannot be read" "$r" 'not known: yotamake-events has a line that cannot be read'
rm "$r/.git/yotamake-events" && mkdir "$r/.git/yotamake-events"
gate "an events log that cannot be opened" 'g.state === "unknown"'
rmdir "$r/.git/yotamake-events"; cp "$tmp/events" "$r/.git/yotamake-events"

# --- Agent runs (A6) ---------------------------------------------------------------
log=$r/.git/yotamake-runs
# run_line <event> <agent> <session> [minute]
run_line() { printf '{"event":"%s","t":"2026-01-01T00:%02d:00.000Z","session":"%s","agent":"%s","type":"Explore","worktree":"%s"}\n' "$1" "${4:-0}" "$3" "$2" "$r"; }
# runs <name> <agent:state:confirmed,...>: the runs, sorted.
runs() { want "$1" "$r" "m.runs.map((x) => [x.agent, x.state, x.confirmed].join(':')).sort().join() === '$2'"; }
run_line start a s1 > "$log"; run_line start b gone >> "$log"
runs "running and lost" "a:running:true,b:lost:true"
run_line stop b gone 1 >> "$log"; run_line stop a s1 2 >> "$log"
runs "a stop, a late one too" "a:finished:true,b:finished:true"
run_line stop a s1 3 >> "$log"; run_line stop never s1 3 >> "$log"
runs "a second stop, and one with no start" "a:finished:true,b:finished:true"
want "the first stop counts" "$r" 'm.runs.find((x) => x.agent === "a").stop.includes("00:02")'
run_line start a s1 4 >> "$log"
runs "a resumed agent is a new run" "a:finished:true,a:running:true,b:finished:true"
# A run can start in the rotated file and stop in the new one.
run_line start c s1 > "$log.1"; { run_line stop c s1 1; echo 'not json'; run_line start d gone; } > "$log"
runs "over a rotation" "c:finished:true,d:lost:true"
text_has "says a line cannot be read" "$r" '1 line\(s\) of the run log cannot be read'
rm "$log.1"
{ run_line start d gone; run_line start e gone | sed 's/2026-/2999-/'; } > "$log"
runs "a run newer than the listing is not lost" "d:lost:true,e:running:false"
# Without a listing it can trust, no run is lost.
run_line start d gone > "$log"
no_listing() { runs "$1" "d:running:false"; text_has "$1, text" "$r" "running .*2026-01-01T00:00:00.000Z.*not confirmed"; text_has "$1, note" "$r" "note: $2"; }
no_claude;                                      no_listing "no claude" 'claude is not on the PATH'
fake_claude 'echo oops; exit 3';                no_listing "claude fails" 'claude agents --json failed'
fake_claude 'echo "no sessions"';               no_listing "not JSON" '.*something unexpected'
fake_claude "echo '{\"sessions\":[]}'";         no_listing "not a list" '.*something unexpected'
fake_claude "echo '[{\"cwd\":\"/x\"}]'";        runs "a session without an id" "d:running:false"
fake_claude 'exec sleep 30'; SECONDS=0
runs "claude hangs" "d:running:false"
[[ $SECONDS -lt 15 ]] || fail "a claude that hangs held the command for $SECONDS s"
fake_claude "echo '[]'";                        runs "no sessions at all" "d:lost:true"

# --- The words of both views (view.mjs) ----------------------------------------------
# view <name> <dir> <JavaScript>: the expression holds for v, which is what /data answers.
view() {
    local out
    out=$(PATH=$tmp/bin TMPDIR=$tmp/tmp node --input-type=module -e '
const [collect, view, dir, code] = process.argv.slice(1);
const v = (await import(view)).view(await (await import(collect)).collect(dir));
if (!eval(code)) console.log(JSON.stringify(v).slice(0, 1500));' \
        "$here/../plugin/status/collect.mjs" "$here/../plugin/status/view.mjs" "$2" "$3" 2>&1) && [[ -z $out ]] || fail "$1: not true: $3: $out"
}
v=$tmp/view vlog=$tmp/view/.git/yotamake-runs
git init -q -b main "$v"; commit "$v" init
sessions_of() { fake_claude "echo '[{\"sessionId\":\"s1\",\"cwd\":\"$v\",\"name\":\"one\",\"status\":\"$1\"}]'"; }
headline() { view "$1" "$v" "((h) => $2)(v.headline)"; }

# The headline says one of three things, and never more than is known (A5).
sessions_of idle
headline "a quiet headline" 'h.kind === "quiet" && h.title === "All quiet" && h.text === "Nothing needs you. No agent is running."'
view "an empty repository in words" "$v" '!v.waiting.length && !v.efforts.length && !v.runs.timeline.rows.length && !v.worktrees[0].active && v.claude[0].kind === "idle"'
mkdir -p "$v/.scratchpad/e"; printf '.scratchpad/\n' > "$v/.git/info/exclude"
printf '## S1 — One (F1; A1–A3) — `in progress`\n' > "$v/.scratchpad/e/plan.md"
headline "a plan in progress is not Claude at work" 'h.kind === "quiet" && h.text.endsWith("In progress in the plan: S1, One.")'
sessions_of busy
headline "a busy session" 'h.kind === "working" && h.title === "Claude is working" && h.text.startsWith("1 Claude session is busy.")'
# The session that runs the command is busy with it; that is not work to report.
for id in s1 s2; do
    out=$(CLAUDE_CODE_SESSION_ID=$id status "$v" | head -1)
    [[ $id:$out == "s1:✓ All quiet" || $id:$out == "s2:● Claude is working" ]] || fail "asked by session $id: '$out'"
done
sessions_of idle; run_line start a s1 > "$vlog"
headline "a running agent" 'h.title === "Claude is working" && h.text.startsWith("1 agent is running.")'
view "a run older than the timeline" "$v" '((t) => t.since === "4 h 0 min ago, or earlier" && t.rows[0].from === 0 && t.rows[0].to === 100)(v.runs.timeline)'
no_claude
headline "a run that is not confirmed" 'h.kind === "working" && h.title === "Claude may be working" && h.text.includes("not confirmed: claude is not on the PATH")'
rm "$vlog"
headline "without a list of sessions, not quiet" 'h.kind === "unsure" && h.title === "Nothing waits on you" && h.text.includes("is not known: claude is not on the PATH") && v.runs.noList.startsWith("note: claude is not")'
sessions_of waiting
headline "a session that waits" 'h.kind === "waiting" && h.title === "One thing waits on you" && v.claude[0].kind === "waits"'
sessions_of idle; mkdir "$vlog"
headline "a run log that cannot be read is not quiet" 'h.kind === "unsure" && h.title === "Nothing waits on you" && h.text.startsWith("Whether an agent is running is not known") && v.runs.problems.length === 1'
rmdir "$vlog"
# README.md still says autopilot is on once the run has landed; the view does not (A6).
printf 'Autopilot: on (2026-01-01), mother branch `x`.\n' > "$v/.scratchpad/e/README.md"
printf '## S1 — One — `done`\n' > "$v/.scratchpad/e/plan.md"
for why in null landed; do
    [[ $why == null ]] && active=true || active=false
    printf '{"folder":"%s","owner":"s1","stopped":%s}' "$v/.scratchpad/e" "$([[ $why == null ]] && echo null || echo '"landed"')" > "$v/.git/yotamake-autopilot"
    view "autopilot, stopped: $why" "$v" "v.efforts[0].active === $active && Boolean(v.efforts[0].autopilot) === $active"
done
rm "$v/.git/yotamake-autopilot" "$v/.scratchpad/e/README.md"

# Every session is of one kind, with its state in words, and the counts add up (A6).
cat > "$v/.scratchpad/e/plan.md" <<'P'
## S0 — Zero — `done` (early)
## S1 — One (F1, F2; A1–A3) — `in progress`
Branch: feat/one
Needs: S0, S0
Estimate: 2 files

1. Build it.
2. Test it.
## S2 — Two (of three) — `parked: a yes`
## S3 — Three — `todo`
Needs: S1, S9
## S4 — Four — `todo`
## S5 — Five — `waiting for review: x`
## S6 — Six — `skipped`
## S7 — Seven
## S8 — Eight — `in progress`
Needs: S4
P
printf '| ID | Session | Question | Answer |\n|---|---|---|---|\n| D1 | S1 | Now? | — |\n| D2 | S3 | Later? | — |\n| D3 | S1 | Which? | assumed (2026-01-01): this one. If wrong, a day |\n| D4 | S1 | Old? | yes |\n' > "$v/.scratchpad/e/decisions.md"
mkdir "$v/.scratchpad/a"; printf '## S1 — A — `todo`\n' > "$v/.scratchpad/a/plan.md"
sessions_of idle
ve() { view "$1" "$v" "((e, same) => $2)(v.efforts[0], (a, b) => JSON.stringify(a) === JSON.stringify(b))"; }
view "the active effort first" "$v" 'v.efforts.map((e) => e.folder + e.active).join() === ".scratchpad/etrue,.scratchpad/afalse" && v.efforts[1].line === "Next: S1, A"'
ve "the counts" 'same(e.counts, { done: 1, progress: 2, review: 1, parked: 1, ready: 1, blocked: 1, skipped: 1, unknown: 1, total: 9 })'
ve "the progress in words" 'e.progress.join(" · ") === "1 of 9 sessions done · 2 in progress · 1 waiting for review · 1 parked · 1 ready · 1 blocked · 1 skipped · 1 with no known status"'
ve "each state in words" 'same(e.sessions.map((s) => s.state), ["Done (early)", "In progress", "Parked: a yes", "Blocked: needs S1, S9 (not in the plan)", "Ready to start", "Waits for review: x", "Skipped", "No status in the plan", "In progress, but it needs S4"])'
ve "IDs apart from the title" 'same(e.sessions.slice(1, 3).map((s) => [s.name, s.facts.find((f) => f.key === "refs")?.text ?? null]), [["One", "F1, F2; A1–A3"], ["Two (of three)", null]])'
ve "what a session needs" 'same([1, 3, 0].map((i) => e.sessions[i].facts.find((f) => f.key === "needs")?.text ?? null), ["S0 (done)", "S1 (in progress), S9 (not in the plan)", null])'
ve "the decisions" 'same(e.decisions.map((d) => [d.id, d.state, d.text, d.cost]), [["D1", "open", "Waits for your answer", null], ["D2", "open", "Open, not asked yet", null], ["D3", "assumed", "Claude assumed (2026-01-01): this one.", "If wrong, a day"], ["D4", "answered", "Answered: yes", null]]) && e.sessions[1].decisions.length === 3'
headline "several things wait" 'h.title === "3 things wait on you"'
view "the session whose details show" "$v" 'v.efforts.map((e) => e.current).join() === "S1,S1"'

# The text has the page's order, a mark and the state in words for each session, and what an
# inactive effort has in two lines (A9).
printf '# Rework — working memory\n\nStarted 2026-01-01. Make it **work**.\n' > "$v/.scratchpad/e/README.md"
printf '# Log\n\n## 2026-01-01 — S0: zero\n\n- Done.\n' > "$v/.scratchpad/e/log.md"
printf 'x\n' > "$v/new.js"
{ run_line start a s1; run_line start b gone; run_line start c s1; run_line stop c s1 2; } > "$vlog"
shown() { # <name> <text>: the text has these lines, one below the other.
    [[ $'\n'$(status "$v")$'\n' == *$'\n'"$2"$'\n'* ]] || fail "the text, $1: $(status "$v")"
}
order=$(status "$v" | grep -E '^[^ ]' | tr '\n' '|')
[[ $order == '! 3 things wait on you|Waiting on you|Effort .scratchpad/e: next is S1|Effort .scratchpad/a: next is S1|On the way to a commit|Agents|Claude sessions|Worktrees|Recent activity|' ]] || fail "the order of the text: $order"
shown "an active effort" 'Effort .scratchpad/e: next is S1
  Rework
  Make it **work**.
  ████▓▓▓▓▓░░░░░░░░░░░ 1 of 9 sessions done · 2 in progress · 1 waiting for review · 1 parked · 1 ready · 1 blocked · 1 skipped · 1 with no known status

  ✓ S0 Zero            Done (early)
  ● S1 One             In progress
  ! S2 Two (of three)  Parked: a yes
  · S3 Three           Blocked: needs S1, S9 (not in the plan)
  ○ S4 Four            Ready to start
  ! S5 Five            Waits for review: x
  – S6 Six             Skipped
  ! S7 Seven           No status in the plan
  ● S8 Eight           In progress, but it needs S4

  Details of S1
    Branch: feat/one
    Needs: S0 (done)
    Estimate: 2 files
    IDs: F1, F2; A1–A3
    Tasks in the plan:
      1. Build it.
      2. Test it.

  All decisions: 2 open, 1 assumed, 1 answered
    ! D1 Now?
      Waits for your answer
    ~ D3 Which?
      Claude assumed (2026-01-01): this one. If wrong, a day

  Latest from the log
    2026-01-01 — S0: zero

  problem: S7 has no status in plan.md'
shown "an inactive effort" 'Effort .scratchpad/a: next is S1
  ░░░░░░░░░░░░░░░░░░░░ 0 of 1 session done · 1 ready: S1
'
text_has "the way to a commit" "$v" '^  main \(here\)  1 file changed$'
text_has "the names of the files" "$v" '^    Files: new\.js$'
text_has "a running agent" "$v" '^  ● running  Explore  a  started '
text_has "a lost agent" "$v" '^  ! lost     Explore  b  started '
text_has "the finished agents in one line" "$v" '^  1 finished; the newest, Explore, ran 2 min, ended '
text_has "a Claude session" "$v" "^  ○ one  Idle  $v\$"
# A long text is cut, but a state is not.
long=$(printf 'word %.0s' {1..99})
printf '# %s\n' "$long" > "$v/.scratchpad/e/README.md"
printf '## S1 — One — `parked: %send`\n' "$long" > "$v/.scratchpad/e/plan.md"
text_has "a long title is cut" "$v" '^  (word ){39}word…$'
text_has "a long state is not" "$v" '^  ! S1 One  Parked: (word ){99}end$'

# Colour and line breaks are for a terminal only (A9). A pipe stands in for one: the command
# sees what a terminal would give it.
as_terminal() { # <options of the command>; NO_COLOR is the caller's
    PATH=$tmp/bin TMPDIR=$tmp/tmp node --input-type=module -e '
Object.assign(process.stdout, { isTTY: true, columns: 60 });
const [cli, ...args] = process.argv.slice(1);
process.argv = [process.execPath, cli, ...args];
await import(cli);' "$cli" "$@"
}
# codes <name> <yes|no> <JavaScript>: stdin has colour codes or not, no other control character,
# and the expression holds for it without them.
codes() {
    node -e '
const t = require("fs").readFileSync(0, "utf8"), text = t.replace(/\x1b\[\d+m/g, "");
process.exit((t !== text) === (process.argv[1] === "yes") && !/[\x00-\x09\x0b-\x1f\x7f-\x9f]/.test(text) && eval(process.argv[2]) ? 0 : 1)' "$2" "$3" || fail "$1"
}
printf '## S1 — a\033[31mb — `in progress`\n' > "$v/.scratchpad/e/plan.md"
narrow='text.split("\n").every((l) => [...l].length <= 60 || !l.trim().includes(" ")) && text.includes("a[31mb")'
(unset NO_COLOR; as_terminal "$v") | codes "colour on a terminal" yes "$narrow"
NO_COLOR='' as_terminal "$v" | codes "an empty NO_COLOR" yes "$narrow"
NO_COLOR=1 as_terminal "$v" | codes "no colour with NO_COLOR" no "$narrow"
(unset NO_COLOR; status "$v") | codes "no colour in a pipe" no 'text.includes("a[31mb")'
(unset NO_COLOR; as_terminal "$v" --json) | codes "no colour in the JSON" no 'JSON.parse(text)'
rm "$vlog" "$v/new.js" "$v/.scratchpad/e/README.md" "$v/.scratchpad/e/log.md"
rm -r "$v/.scratchpad/a"; printf '## S1 — One — `todo`\n' > "$v/.scratchpad/e/plan.md"
headline "only questions wait" 'h.title === "One question for you"'

# The way to a commit. A review says "started", never "done"; a step the gate does
# not ask for says so, with the reason only where it is known.
way() { view "$1" "$2" "v.worktrees[0].steps.map((s) => s.name + ':' + s.kind + ':' + s.state).join() === '$3'"; }
way "nothing to commit" "$r" ''
mv "$r/.git/yotamake-events" "$tmp/events"; printf 'new\n' >> "$r/a.js"
rm "$r/.git/yotamake-check-passed"; event edit; event review simplify
way "a review and no check" "$r" 'Edit:done:1 file,Simplify:started:started,Code review:now:next,Check:todo:to do,Commit:todo:to do'
event review code-review; touch -t 203001010000 "$r/.git/yotamake-check-passed"
way "every step" "$r" 'Edit:done:1 file,Simplify:started:started,Code review:started:started,Check:done:passed,Commit:now:next'
rm "$r/.git/yotamake-events"
way "steps that are not known" "$r" 'Edit:done:1 file,Simplify:off:not known,Code review:off:not known,Check:off:not known,Commit:todo:to do'
git -C "$r" checkout -q a.js; mkdir "$r/docs"; : > "$r/docs/a.md"
printf '{"event":"edit","path":"docs/a.md","doc":true,"head":"%s","stamp":null}\n' "$(git -C "$r" rev-parse HEAD)" > "$r/.git/yotamake-events"
way "reviews of docs only" "$r" 'Edit:done:1 file,Simplify:off:not required (docs only),Code review:off:not required (docs only),Check:done:passed,Commit:now:next'
printf 'new\n' >> "$r/a.js" # code that no edit event tells of, as from a shell command
way "reviews not required, reason not known" "$r" 'Edit:done:2 files,Simplify:off:not required,Code review:off:not required,Check:done:passed,Commit:now:next'
git -C "$r" checkout -q a.js
git -C "$r" branch -m main odd # no main branch to compare with
way "reviews without a merge base" "$r" 'Edit:done:1 file,Simplify:off:not required,Code review:off:not required,Check:done:passed,Commit:now:next'
git -C "$r" branch -m odd main
rm -r "$r/docs"; mv "$tmp/events" "$r/.git/yotamake-events"
fake_claude "echo '[]'"

# --- collect.mjs in a server: silent, and one listing for many calls ---------------
rm -f "$tmp/calls"
out=$(PATH=$tmp/bin node --input-type=module -e '
const { collect } = await import(process.argv[1]);
const all = [...await Promise.all([collect(process.argv[2]), collect(process.argv[2])]), await collect(process.argv[2])];
if (!all.every((m) => m.runs.length === 1) || await collect(process.argv[3]) !== null) process.exit(1);' \
    "$here/../plugin/status/collect.mjs" "$r" "$tmp/none" 2>&1) && [[ -z "$out" ]] || fail "collect from a module: '$out'"
[[ $(cat "$tmp/calls") == "agents --json" ]] || fail "claude calls for four collects: $(cat "$tmp/calls")"

# --- Nothing is written (A13) --------------------------------------------------------
# Every file's path, time and content, git directory included. The files are made to look
# changed to git, which makes a plain `git diff` or `git status` rewrite the index.
snapshot() {
    node -e '
const fs = require("fs"), path = require("path");
const walk = (p) => {
    const s = fs.lstatSync(p);
    console.log(p, s.mtimeMs, s.isFile() ? require("crypto").createHash("sha1").update(fs.readFileSync(p)).digest("hex") : "");
    if (s.isDirectory()) fs.readdirSync(p).sort().forEach((n) => walk(path.join(p, n)));
};
process.argv.slice(1).forEach(walk);' "$r" "$w"
}
rm "$r/.git/yotamake-check-passed"
printf '{"event":"edit","t":"2026-01-01T00:00:00Z","session":"s1","path":"a.js","head":"%s","stamp":null}\n' "$(git -C "$w" rev-parse HEAD)" |
    tee "$r/.git/yotamake-events" > "$(git -C "$w" rev-parse --absolute-git-dir)/yotamake-events"
touch -t 202001010000 "$r/a.js" "$w/a.js"
snapshot > "$tmp/before"
status "$r" >/dev/null; status "$w" --json >/dev/null
snapshot > "$tmp/after"
cmp -s "$tmp/before" "$tmp/after" || fail "the command wrote to the repository: $(diff "$tmp/before" "$tmp/after" | head -5)"
[[ -z $(ls -A "$tmp/tmp") ]] || fail "temporary files were left: $(ls "$tmp/tmp")"

# --- The page and its server (A10 to A13) ----------------------------------------------
page=$here/../plugin/status/page.html
for args in "--serve --json" "--port 0" "--serve --port x" "--serve --port 65536" "--serve --port"; do
    status "$r" $args >/dev/null 2>&1; st=$?
    [[ $st -eq 2 ]] || fail "wrong arguments '$args': exit $st"
done
status "$tmp/none" --serve >/dev/null 2>&1; st=$?
[[ $st -eq 1 ]] || fail "a server outside a repository: exit $st"

# Run directly, not through status(), so that $! is the server itself.
PATH=$tmp/bin TMPDIR=$tmp/tmp node "$cli" "$r" --serve > "$tmp/served" 2>&1 &
server=$!
for _ in {1..100}; do grep -q '^Status page' "$tmp/served" && break; sleep 0.1; done
url=$(sed -n 's/^Status page: //p' "$tmp/served")
[[ $url =~ ^http://127\.0\.0\.1:[0-9]+/\?token=[A-Za-z0-9_-]{32}$ ]] || fail "the address: $(cat "$tmp/served")"

# in_node <name> <JavaScript> [args]: the code runs with `url`, `args`, and ask(path, options),
# which resolves to { status, headers, body }. It fails when the code throws or prints.
in_node() {
    local name=$1 code=$2 out; shift 2
    out=$(URL_SERVED=$url PATH=$tmp/bin TMPDIR=$tmp/tmp node --input-type=module -e '
import http from "node:http";
import net from "node:net";
import os from "node:os";
import fs from "node:fs";
import assert from "node:assert/strict";
const url = process.env.URL_SERVED;
const args = process.argv.slice(1);
const ask = (path, { method = "GET", base = url } = {}) => new Promise((resolve, reject) => {
    const { hostname, port } = new URL(base);
    http.request({ hostname, port, path, method, agent: false }, (res) => {
        let body = "";
        res.on("data", (d) => { body += d; }).on("end", () => resolve({ status: res.statusCode, headers: res.headers, body }));
    }).on("error", reject).end();
});
const query = new URL(url).search;
'"$code" "$@" 2>&1) && [[ -z $out ]] || fail "$name: $(head -c 1500 <<<"$out")"
}

in_node "the token, on every path and method" '
const token = new URL(url).searchParams.get("token");
const wrong = ["", "?token=", "?token=x", `?token=${token}x`, `?token=${token.slice(1)}`, `?token=x&token=${token}`, `?Token=${token}`];
for (const path of ["/", "/data", "/nope", "//"]) for (const q of wrong) for (const method of ["GET", "POST"]) {
    const res = await ask(path + q, { method });
    assert.equal(`${res.status} ${res.body}`, "403 Forbidden\n", `${method} ${path}${q}`);
}'
in_node "only GET" '
for (const method of ["POST", "PUT", "DELETE", "PATCH", "OPTIONS", "HEAD"]) for (const path of ["/", "/data"]) {
    assert.equal((await ask(path + query, { method })).status, 405, `${method} ${path}`);
}
assert.equal((await ask("/../cli.mjs" + query)).status, 404);'
in_node "the headers of every answer" '
for (const path of ["/" + query, "/data" + query, "/nope" + query, "/"]) {
    const { headers: h } = await ask(path);
    assert.match(h["content-security-policy"], /^default-src .none.;/);
    assert.doesNotMatch(h["content-security-policy"], /unsafe|\*|https?:/);
    assert.deepEqual([h["referrer-policy"], h["x-content-type-options"], h["cache-control"]], ["no-referrer", "nosniff", "no-store"]);
    assert.deepEqual(Object.keys(h).filter((k) => k.startsWith("access-control")), []);
}'
# Every other address of this machine refuses the port; 127.0.0.2 is one on Linux only.
in_node "listens on 127.0.0.1 only" '
const port = new URL(url).port;
const opens = (host) => new Promise((resolve) => {
    const s = net.connect({ host, port, timeout: 2000 });
    const end = (yes) => { s.destroy(); resolve(yes); };
    s.on("connect", () => end(true)).on("error", () => end(false)).on("timeout", () => end(false));
});
assert.equal(await opens("127.0.0.1"), true);
const others = Object.values(os.networkInterfaces()).flat().filter((i) => i.address !== "127.0.0.1" && !i.scopeid).map((i) => i.address);
for (const host of ["127.0.0.2", "::1", ...others]) assert.equal(await opens(host), false, host);'

# A changed file is in the next answer; the page asks every 2 seconds (A10). Hostile text
# arrives as data, and the page that shows it is the file, unchanged (A11).
in_node "a change shows, hostile text stays text" '
const [plan, page] = args;
const hostile = "<img src=x onerror=alert(1)></script><script>alert(2)</script>";
const titles = async () => {
    const res = await ask("/data" + query);
    assert.equal(res.headers["content-type"], "application/json; charset=utf-8");
    return JSON.parse(res.body).efforts.find((e) => e.folder.endsWith("/loop")).sessions.map((s) => s.name);
};
assert.ok(!(await titles()).includes(hostile));
fs.appendFileSync(plan, `\n## S99 — ${hostile} — \`todo\`\n`);
const start = Date.now();
assert.ok((await titles()).includes(hostile));
assert.ok(Date.now() - start < 3000, "the answer took too long");
const res = await ask("/" + query);
assert.equal(res.headers["content-type"], "text/html; charset=utf-8");
assert.equal(res.body, fs.readFileSync(page, "utf8"));' "$r/.scratchpad/loop/plan.md" "$page"
in_node "the page gets a decision of no numbered session" '
const { waiting } = JSON.parse((await ask("/data" + query)).body);
assert.deepEqual(waiting.filter((w) => w.what === "D2"), [{ what: "D2", where: ".scratchpad/over", text: "Go on?", from: "Decision D2 · .scratchpad/over" }]);'
rm -r "$r/.scratchpad/over"
grep -q '^const EVERY_MS = 2000;' "$page" || fail "the page does not ask every 2 seconds"
grep -nE 'style=|\.style\b|cssText|[{ ,]style:|onclick|innerHTML|outerHTML|insertAdjacentHTML|document\.write|DOMParser|createContextualFragment|setHTML|srcdoc|eval\(|new Function|https?://|@import|url\(' "$page" &&
    fail "the page has markup from strings, an inline style or handler, or an outside address"
sed -n '/^<script>$/,/^<\/script>$/p' "$page" | sed '1d;$d' > "$tmp/page.js"
[[ -s $tmp/page.js ]] && node --check "$tmp/page.js" || fail "the page's script does not parse"

port=${url#http://127.0.0.1:}; port=${port%%/*}
out=$(status "$r" --serve --port "$port" 2>&1); st=$?
[[ $st -eq 1 && $out == *"port $port is in use"* ]] || fail "a port in use: exit $st, '$out'"

# Serving writes nothing (A13).
snapshot > "$tmp/before"
in_node "asks for the page and the data" 'for (const p of ["/", "/data", "/data"]) assert.equal((await ask(p + query)).status, 200);'
snapshot > "$tmp/after"
cmp -s "$tmp/before" "$tmp/after" || fail "the server wrote to the repository: $(diff "$tmp/before" "$tmp/after" | head -5)"
stop_server
[[ -z $(ls -A "$tmp/tmp") ]] || fail "the server left temporary files: $(ls "$tmp/tmp")"

# The idle exit (A12): an answered request puts it off, a refused one does not. The last
# line also shows that nothing keeps the process alive once the server has closed.
in_node "the idle exit" '
const { serve, IDLE_MS } = await import(args[0]);
assert.equal(IDLE_MS, 30 * 60_000);
const wait = (ms) => new Promise((r) => setTimeout(r, ms));
const { server, url: base } = await serve(args[1], { idleMs: 2000 });
let closed = false;
server.on("close", () => { closed = true; });
await wait(1200);
assert.equal((await ask("/data" + new URL(base).search, { base })).status, 200);
await wait(1200);
assert.equal(closed, false, "closed although a page asked");
const start = Date.now();
while (!closed && Date.now() - start < 10_000) { await ask("/data", { base }).catch(() => {}); await wait(100); }
if (!closed) { server.close(); server.closeAllConnections?.(); assert.fail("refused requests keep it up"); }' \
    "$here/../plugin/status/serve.mjs" "$r"

exit $failed
