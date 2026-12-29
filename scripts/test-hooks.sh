#!/usr/bin/env bash
# Feeds fake tool calls to the plugin's hooks and checks each exit code
# (0 lets the edit through, 2 blocks it). Prints failures only; exit 1 if any.
set -uo pipefail
# Run from the pre-commit hook, git exports these for this repository; the test repositories
# below must not inherit them.
unset GIT_DIR GIT_INDEX_FILE GIT_WORK_TREE GIT_PREFIX
hooks="$(cd "$(dirname "$0")/../plugin/hooks" && pwd)"
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
failed=0

# expect <exit code> <hook> <file path or whole JSON input> [env assignments...]
expect() {
    local want=$1 hook=$2 fp=$3; shift 3
    local got input=$fp
    [[ "$fp" == \{* ]] || input=$(printf '{"tool_input":{"file_path":"%s"}}' "$fp")
    printf '%s' "$input" | env "$@" bash "$hooks/$hook" >/dev/null 2>&1
    got=$?
    if [[ $got != "$want" ]]; then
        echo "FAIL $hook ${fp#"$tmp"/}: want $want, got $got"
        failed=1
    fi
}

# --- pre-edit-protect.sh ------------------------------------------------------
p=$tmp/protect
mkdir -p "$p/.claude/yotamake"
cp "$hooks/../template/.claude/yotamake/protected-paths.conf" "$p/.claude/yotamake/"
printf 'config/secrets/*\n!config/secrets/README.md\n' >> "$p/.claude/yotamake/protected-paths.conf"
export CLAUDE_PROJECT_DIR=$p
expect 2 pre-edit-protect.sh "$p/.env"
expect 2 pre-edit-protect.sh "$p/sub/.env.local"
expect 0 pre-edit-protect.sh "$p/.env.example"
expect 2 pre-edit-protect.sh "$p/keys/server.pem"
expect 2 pre-edit-protect.sh "$p/.claude/yotamake/allow-edits-on-main"
expect 2 pre-edit-protect.sh "$p/config/secrets/db.txt"
expect 2 pre-edit-protect.sh "$p/config/secrets/a/b.txt"
expect 0 pre-edit-protect.sh "$p/config/secrets/README.md"
expect 0 pre-edit-protect.sh "$p/other/config/secrets/db.txt"
expect 0 pre-edit-protect.sh "/elsewhere/config/secrets/db.txt"
expect 0 pre-edit-protect.sh "$p/id_rsa_dir/notes.txt"
expect 0 pre-edit-protect.sh "$p/src/app.js"
expect 2 pre-edit-protect.sh "/x/.env" CLAUDE_PROJECT_DIR="$tmp/none"   # the template's list
expect 0 pre-edit-protect.sh ""                               # no path: let it through
read_call() { printf '{"tool_name":"Read","tool_input":{"file_path":"%s"}}' "$1"; }
expect 2 pre-edit-protect.sh "$(read_call "$p/.env")"          # reads are refused too
expect 0 pre-edit-protect.sh "$(read_call "$p/.env.example")"
expect 0 pre-edit-protect.sh "$(read_call "$p/src/app.js")"

# --- pre-edit-main-branch.sh --------------------------------------------------
unset CLAUDE_PROJECT_DIR
r=$tmp/repo
git init -q -b main "$r"
git -C "$r" -c user.name=t -c user.email=t@example.invalid commit -q --allow-empty -m init
printf '.scratchpad/\n' > "$r/.gitignore"
expect 2 pre-edit-main-branch.sh "$r/src/new-dir/file.js"     # on main, file not there yet
expect 0 pre-edit-main-branch.sh "$r/.scratchpad/plan.md"     # git-ignored
expect 0 pre-edit-main-branch.sh "$tmp/outside.txt"           # not in a repository
git -C "$r" switch -q -c feat/x
expect 0 pre-edit-main-branch.sh "$r/a.js"                    # on a feature branch
git -C "$r" switch -q --detach main
expect 2 pre-edit-main-branch.sh "$r/a.js"                    # detached at main's tip
git -C "$r" switch -q main
mkdir -p "$r/.claude/yotamake" && touch "$r/.claude/yotamake/allow-edits-on-main"
expect 0 pre-edit-main-branch.sh "$r/a.js"                    # opted out
rm "$r/.claude/yotamake/allow-edits-on-main"
printf -- '- **Main branch:** `trunk`\n' > "$r/CLAUDE.md"
expect 0 pre-edit-main-branch.sh "$r/a.js"                    # CLAUDE.md names another main
git -C "$r" switch -q -c trunk
expect 2 pre-edit-main-branch.sh "$r/a.js"
# project.conf's main-branch wins over CLAUDE.md (ADR-0007); a broken line is skipped.
printf -- '# facts\nmain-branch feat/x # comment\n' > "$r/.claude/yotamake/project.conf"
expect 0 pre-edit-main-branch.sh "$r/a.js"                    # conf names another main
git -C "$r" switch -q feat/x
expect 2 pre-edit-main-branch.sh "$r/a.js"                    # on the conf's main
printf 'main-branch\nmain-branch a b\n' > "$r/.claude/yotamake/project.conf"
git -C "$r" switch -q trunk
expect 2 pre-edit-main-branch.sh "$r/a.js"                    # no usable key: CLAUDE.md's line
rm "$r/.claude/yotamake/project.conf"
git init -q -b main "$tmp/empty"
expect 0 pre-edit-main-branch.sh "$tmp/empty/a.js"            # no commits yet

# --- pre-bash-git.sh -----------------------------------------------------------
# bash_call <command> [cwd]: the hook input for a Bash call.
bash_call() { node -e 'process.stdout.write(JSON.stringify({cwd: process.argv[2] || undefined, tool_input: {command: process.argv[1]}}))' "$1" "${2:-}"; }
b=$tmp/bash
# git_expect <exit code> <command> [cwd, default $b]
git_expect() { expect "$1" pre-bash-git.sh "$(bash_call "$2" "${3:-$b}")"; }
git init -q -b main "$b" && git -C "$b" -c user.name=t -c user.email=t@t commit -q --allow-empty -m init
mkdir -p "$b/sub"
git_expect 2 'git commit -m x'                  # on main
git_expect 2 'git add a && git commit -am "x"' "$b/sub"   # compound, subfolder
git_expect 2 "git -C $b commit -m x" "$tmp"          # git -C
git_expect 2 "cd $b && git commit -m x" "$tmp"       # cd first
# The push guard has a command reader of its own (ADR-0021), so it reads the same forms below:
# COMMAND stands for the git command, which runs in the first list and not in the second.
runs=('{ COMMAND; }' 'if true; then COMMAND; fi' 'for f in a; do COMMAND; done' 'time COMMAND' 'time -p COMMAND'
    'nohup COMMAND' '! COMMAND' 'env A=1 COMMAND' 'env -u HOME COMMAND' 'bash -c "COMMAND"'
    "sh -c 'cd sub && COMMAND'" "/bin/bash -lc 'git add a; COMMAND'")   # wrapped forms (backlog, 2026-11-16)
runs_not=('bash -c "echo COMMAND"' 'echo "COMMAND"')
for form in "${runs[@]}"; do git_expect 2 "${form//COMMAND/git commit -m x}"; done
for form in "${runs_not[@]}"; do git_expect 0 "${form//COMMAND/git commit}"; done
git_expect 0 'bash script.sh commit'              # no -c: not read
git_expect 2 "bash -c 'cd $tmp'; git commit -m x"   # a cd inside the script stays there
git_expect 0 'command -v git && echo commit'      # a lookup, not a git call
git_expect 0 'git status'                       # not a commit
git_expect 0 'git commit -m x' "$tmp"                # not a repository
git -C "$b" switch -q -c feat/x
git_expect 0 'git commit -m x'                  # on a branch
git_expect 2 'git commit --no-verify -m x'      # skips the hook
git_expect 2 'git commit -anm x'                # -n in a cluster
git_expect 2 'git push --no-verify'
git_expect 2 'git merge --squash --no-verify x'   # --squash takes no value here
git_expect 2 'git status; git -c a=b commit -n'
git_expect 2 'env git commit --no-verify -m x'
git_expect 2 'bash -c "git commit --no-verify -m x"'
git_expect 2 "bash -c 'bash -c \"git push --no-verify\"'"   # nested
git_expect 0 'bash -c "unclosed'                 # cannot read the script: let through
git_expect 0 'git commit -m "docs: mention --no-verify"'   # in the message
git_expect 0 'git commit -mn'                   # n is the message
git_expect 0 'git commit -m -n'                 # so is -n here
git_expect 0 'git push -n'                      # push -n is a dry run
git_expect 0 'git commit -m "unclosed'          # cannot read: let through
git -C "$b" switch -q main
mh=$(git -C "$b" rev-parse --absolute-git-dir)/MERGE_HEAD
git -C "$b" rev-parse HEAD > "$mh"
git_expect 0 'git commit --no-edit'             # finishing a merge
rm "$mh"
mkdir -p "$b/.claude/yotamake" && touch "$b/.claude/yotamake/allow-edits-on-main"
git_expect 0 'git commit -m x'                  # opted out
git_expect 2 'git commit --no-verify -m x'      # but never --no-verify
git_expect 0 'git commit -m x' "$tmp/empty"     # no commits yet

# --- push-guard.sh, in the template (ADR-0021; spec A10) ---------------------------
guard=$hooks/../template/.claude/yotamake/push-guard.sh
pg=$tmp/guard-repo
git init -q --bare "$tmp/remote.git"
git init -q -b main "$pg"
git -C "$pg" config user.name t; git -C "$pg" config user.email t@t
mkdir -p "$pg/.claude/yotamake" "$pg/sub"
printf 'main-branch main\nautonomy pr\n' > "$pg/.claude/yotamake/project.conf"
printf '{"permissions":{"ask":["Bash(git merge:*)"]}}\n' > "$pg/.claude/settings.json"
echo x > "$pg/sub/x"; git -C "$pg" add -A; git -C "$pg" commit -q -m init
git -C "$pg" remote add origin "$tmp/remote.git"; git -C "$pg" push -q origin main
for b in feat/a feat/b feat/tagged; do git -C "$pg" branch "$b"; done
git -C "$pg" switch -q feat/a
pg_file=$pg/.git/yotamake-approval
# guard_cmd <exit code> <text in its output> <argument>...: run a command of the guard in $pg.
guard_cmd() {
    local want=$1 text=$2 out got; shift 2
    out=$(cd "$pg" && bash "$guard" "$@" 2>&1); got=$?
    [[ $got == "$want" && "$out" == *"$text"* ]] || { echo "FAIL push-guard.sh $*: want $want '$text', got $got '$out'"; failed=1; }
}
# guard_is <ask|allow|-> <command> [mode, default "default"] [cwd]: the hook's answer; - is none.
# The cases run side by side, so call guard_wait before you change the repository.
guard_n=0
guard_is() {
    guard_n=$((guard_n + 1))
    (( guard_n % 24 )) || wait
    guard_one "$@" >> "$tmp/guard-fails" &
}
guard_wait() { wait; [[ ! -s "$tmp/guard-fails" ]] || { cat "$tmp/guard-fails"; : > "$tmp/guard-fails"; failed=1; }; }
guard_one() {
    local want=$1 c=$2 mode=${3-default} out got=-
    c=${c//\\/\\\\}; c=${c//\"/\\\"}; c=${c//$'\n'/\\n}
    out=$(printf '{"cwd":"%s","permission_mode":"%s","tool_input":{"command":"%s"}}' "${4:-$pg}" "$mode" "$c" |
        CLAUDE_PROJECT_DIR=$pg bash "$guard" 2>&1) || got="exit $?"
    case "$out" in
        '') ;;
        '{"hookSpecificOutput":{"hookEventName":"PreToolUse","permissionDecision":"ask",'*'}}') got=ask ;;
        '{"hookSpecificOutput":{"hookEventName":"PreToolUse","permissionDecision":"allow",'*'}}') got=allow ;;
        *) got=$out ;;
    esac
    [[ "$got" == "$want" ]] || echo "FAIL push-guard.sh, $mode, '$2': want $want, got $got: $out"
}

guard_is ask 'git push'; guard_is ask 'git push origin feat/a'      # nothing approved yet
guard_wait
guard_cmd 0 "approved feat/a" approve feat/a
guard_cmd 0 "approved feat/tagged" approve feat/tagged
guard_cmd 1 "main branch" approve main
guard_cmd 1 "no local branch" approve nope
for args in "" "approve" "approve a b" "show a" "revoke a b" "toString"; do
    [[ -z "$args" ]] || guard_cmd 2 "usage" $args
done
grep -Eq $'^feat/a\t[0-9]{4}-[0-9]{2}-[0-9]{2}T[0-9:.]+Z$' "$pg_file" || { echo "FAIL push-guard.sh: the approval line"; failed=1; }

# A plain push of the approved branch.
for c in 'git push' 'git push origin' 'git push origin feat/a' 'git push -u origin HEAD' 'git push origin HEAD:feat/a' \
    'git push --set-upstream -v --progress --porcelain origin feat/a:feat/a' "git -C $pg push -q" "cd $pg && git push --quiet" \
    'git push 2>&1' 'git push origin feat/a 2>&1 | tail -5' 'git push | head -n 3' 'git push "origin" '"'feat/a'" \
    'cd sub && git push --verbose' $'git push\n'; do
    guard_is allow "$c"
    guard_is - "$c" auto                              # the classifier still reads it
done
for m in acceptEdits dontAsk bypassPermissions; do guard_is allow 'git push' $m; done
guard_is - 'git push' plan; guard_is - 'git push' ''; guard_is - 'git push' new-mode

# Every other push asks, in auto mode too.
for c in 'git push origin main' 'git push origin feat/a:main' 'git push origin HEAD:main' 'git push origin HEAD:refs/heads/main' \
    'git push origin main:feat/a' 'git push origin feat/b' 'git push origin refs/heads/feat/a' 'git push origin feat/a:refs/heads/feat/a' \
    'git push origin HEAD:HEAD' 'git push origin @' 'git push origin feat/a main' 'git push origin feat/a:' \
    'git push -f' 'git push --force origin feat/a' 'git push --force-with-lease' 'git push --force-if-includes' 'git push origin +feat/a' \
    'git push -uf origin feat/a' 'git push origin feat/a -f' 'git push --all' 'git push --mirror' 'git push --tags' 'git push --follow-tags' \
    'git push origin v1' 'git push origin tag v1' 'git push --delete origin feat/a' 'git push -d origin feat/a' \
    'git push origin :feat/a' 'git push --prune' 'git push --no-verify' 'git push -o ci.skip' 'git push --recurse-submodules=on-demand' \
    'git push --receive-pack=x' 'git push --repo=x' 'git push -- origin feat/a' 'git push --dry-run' \
    'git push upstream feat/a' "git push $tmp/remote.git feat/a" 'git push https://example.invalid/x.git feat/a' 'git push .' \
    'git push origin $b' 'git push $r feat/a' 'git push origin "$b"' 'git push origin $(cat b)' 'git push origin `cat b`' \
    'git push origin feat/{a,b}' 'git push origin feat/*' 'git push origin feat/a > out' 'git push origin feat/a2>&1' \
    'git push; git push origin main' 'git push && gh pr create' 'git push || true' 'git push & true' $'git push\ngit tag v1' \
    'git add a && git push' 'git switch main && git push' 'git push | tee log' 'git push | tail -f' 'git push | tail 5' 'git push | sh' \
    'cd $d && git push' 'cd - && git push' 'cd ~/x && git push' 'cd sub; git push' 'cd nope && git push' "cd $tmp/remote.git && git push" \
    "git -C $b push" "cd $b && git push" 'git -C nope push' 'git -C sub -C .. push' \
    'git -c push.default=upstream push' 'git -c alias.p=push p' 'git --git-dir=x push' 'git --no-pager push' 'git -p push' \
    'GIT_DIR=x git push' 'GIT_DIR=x; git push' 'export GIT_DIR=x && git push' 'env git push' 'command git push' 'sudo git push' \
    'sudo -u me git push' 'timeout 9 git push' 'echo origin main | xargs git push' 'echo push | xargs git' 'echo push | xargs -I{} git {}' \
    'find . -exec git push origin main \;' '\git push' '"git" push' "git 'push'" 'git $'"'push'" '/usr/bin/git push' 'git pu""sh; echo push' \
    '$GIT push; git status' 'git $sub; echo push' 'c="git push"; $c' '$(which git) push' 'eval "git push"' 'eval "$c"; echo git push' \
    '(git push)' 'f() { git push; }; f' 'x=$(git push)' 'echo "$(git push)"' 'echo "a `git push`"' 'echo ${x:-$(git push)}' \
    'cat <(git push)' 'git commit -m "$(git push)"' $'cat <<EOF\n$(git push)\nEOF' $'cat <<\'EOF\'\nx\nEOF\ngit push' \
    $'bash <<EOF\ngit push\nEOF' 'echo "git push" | bash' 'bash <<< "git push"' 'bash <(echo git push)' "bash -c 'bash -c \"git push\"'" \
    'bash -c "$c"; echo git push' '"$GIT" push origin main' '$GH pr merge 5' "trap 'git push' EXIT" "alias p='git push'" "ssh h 'git push'" "env -S 'git push'" 'git subtree push -P x origin main' \
    "git submodule foreach 'git push'" 'git submodule foreach git push' "git rebase --exec 'git push' main" 'git for-each-repo --config=x push' \
    $'git \\\npush' $'echo $((1<<2))\ngit push' $'((x<<2))\ngit push' $'echo a # it\'s\ngit push' $'echo $\'it\\\'s\'; git push' \
    'echo "$(case x in x) git push;; esac)"' 'git push "unclosed' 'case x in x) git push;; esac' 'git log 2>&1 >&2; git push' \
    'gh pr merge' 'gh pr merge 5 --auto --squash' 'gh -R o/r pr merge 5' 'gh pr -R o/r merge 5' 'gh pr --repo=o/r merge' 'cd x && gh pr merge' \
    'bash -c "gh pr merge"' 'sudo gh pr merge' 'gh pr $x; echo merge'; do
    guard_is ask "$c" auto
done
for form in "${runs[@]}"; do guard_is ask "${form//COMMAND/git push}" auto; done

# No push and no merge: nothing.
for form in "${runs_not[@]}"; do guard_is - "${form//COMMAND/git push}"; done
for c in 'git stash push -m x' 'git status' 'git commit -m "docs: say when git push asks"' "git commit -m 'gh pr merge'" 'git merge feat/b' \
    'git config push.default' 'grep -rn "git push" docs' 'git log --grep push' 'command -v git && git stash push' 'echo hi # git push' \
    $'git commit -F - <<\'EOF\'\nwhen git push asks, $(git push)\nEOF' $'git commit -m "$(cat <<\'EOF\'\nit\'s git push\nEOF\n)"' \
    'gh pr create --title "merge it"' 'gh pr view 5; git merge x' 'bash push.sh' 'git branch pushed' 'cat push.md > push.txt'; do
    guard_is - "$c"
done
guard_is ask 'git push' auto "$tmp/none"
guard_wait

# Git's own settings that change what a push sends.
for kv in push.default=upstream push.default=matching push.default=nothing remote.origin.push=refs/heads/feat/a:refs/heads/main \
    remote.origin.mirror=true push.followTags=true push.recurseSubmodules=on-demand submodule.recurse=true push.pushOption=x \
    remote.pushDefault=other branch.feat/a.pushRemote=. branch.feat/a.remote=gone; do
    git -C "$pg" config "${kv%%=*}" "${kv#*=}"
    guard_one ask 'git push' >> "$tmp/guard-fails"
    git -C "$pg" config --unset "${kv%%=*}"
done
git -C "$pg" config push.default current; git -C "$pg" config push.followTags false
guard_one allow 'git push' >> "$tmp/guard-fails"
git -C "$pg" config branch.feat/a.remote origin; git -C "$pg" config branch.feat/a.merge refs/heads/main
guard_one allow 'git push origin feat/a' >> "$tmp/guard-fails"
got=$(cd "$pg" && git push -q origin feat/a 2>&1; git -C "$tmp/remote.git" branch --format='%(refname:short)' | paste -sd, -)
[[ $got == feat/a,main ]] || { echo "FAIL push-guard.sh: an allowed push sent $got"; failed=1; }

# Where HEAD is, other worktrees, and branches that changed.
git -C "$pg" tag feat/tagged
git -C "$pg" switch -q feat/tagged 2>/dev/null; guard_is ask 'git push'; guard_is ask 'git push origin feat/tagged'; guard_wait
git -C "$pg" switch -q main; guard_is ask 'git push' auto; guard_is allow 'git push origin feat/a'; guard_is ask 'git push origin HEAD:feat/a'; guard_wait
git -C "$pg" switch -q --detach; guard_is ask 'git push' auto; guard_is ask 'git push origin HEAD:feat/a'; guard_wait
git -C "$pg" worktree add -q "$tmp/guard-wt" feat/b
guard_is ask 'git push' auto "$tmp/guard-wt"; guard_is ask 'git push origin feat/a' auto "$tmp/guard-wt"
guard_is ask "git -C $tmp/guard-wt push" auto; guard_wait
(cd "$tmp/guard-wt" && bash "$guard" approve feat/b >/dev/null)
guard_is allow 'git push' default "$tmp/guard-wt"; guard_is allow "cd $tmp/guard-wt && git push"; guard_is ask 'git push origin feat/b'; guard_wait
git -C "$pg" switch -q feat/a
git clone -q "$pg" "$tmp/guard-clone"                 # another repository, with an approval of its own
(cd "$tmp/guard-clone" && bash "$guard" approve feat/a >/dev/null)
guard_is ask 'git push' auto "$tmp/guard-clone"; guard_is ask "cd $tmp/guard-clone && git push"
guard_is ask "git -C $tmp/guard-clone push" auto; guard_wait
git -C "$pg" commit -q --allow-empty -m $'S1\n\nReview-skipped: checkpoint\nCo-Authored-By: x <x@x>'
git -C "$pg" commit -q --allow-empty -m later
guard_is ask 'git push' auto; guard_is ask 'git push origin feat/a' auto; guard_wait
git -C "$pg" reset -q --soft HEAD~2
printf 'main-branch feat/a\nautonomy pr\n' > "$pg/.claude/yotamake/project.conf"; guard_is ask 'git push' auto; guard_wait
printf 'autonomy pr\n' > "$pg/.claude/yotamake/project.conf"
git -C "$pg" branch master
guard_cmd 1 "main branch" approve main; guard_cmd 1 "main branch" approve master
printf -- '- **Main branch:** `feat/a`.\n' > "$pg/CLAUDE.md"; guard_is ask 'git push' auto; guard_wait; rm "$pg/CLAUDE.md"
git -C "$pg" branch -q -m feat/a feat/new; guard_is ask 'git push' auto; guard_is ask 'git push origin feat/a' auto; guard_wait
guard_cmd 0 "approved feat/new" approve feat/new      # drops the renamed branch's line
guard_cmd 0 $'feat/new\t' show
grep -q '^feat/a' "$pg_file" && { echo "FAIL push-guard.sh approve kept a branch that is gone"; failed=1; }
guard_is allow 'git push'; guard_wait
guard_cmd 0 "revoked" revoke feat/new; guard_is ask 'git push' auto; guard_wait
guard_cmd 0 "approved" approve feat/new; guard_cmd 0 "revoked every" revoke
[[ -s "$pg_file" ]] && { echo "FAIL push-guard.sh revoke left an approval"; failed=1; }
guard_cmd 0 "approved" approve feat/new

# At ask, a missing key or another value: Claude Code's own rule does the work, or the guard asks.
for conf in 'autonomy ask' 'main-branch main' 'autonomy PR' 'autonomy pr now' ''; do
    printf '%s\n' "$conf" > "$pg/.claude/yotamake/project.conf"
    guard_cmd 1 "not pr" approve feat/new
    guard_is ask 'git push' auto; guard_is ask 'bash -c "git push"'; guard_is - 'gh pr merge 5'; guard_is - 'git stash push'
    guard_wait
done
echo '{' > "$pg/.claude/settings.json"; guard_is ask 'git push' auto; guard_wait
for kind in ask deny; do
    printf '{"permissions":{"%s":["Bash(git push:*)"]}}\n' "$kind" > "$pg/.claude/settings.json"
    guard_is - 'git push'; guard_is - 'git push -f' auto; guard_is - 'bash -c "git push"' auto; guard_wait
done
rm "$pg/.claude/settings.json"; guard_is ask 'git push' auto; guard_wait
# Input it cannot read, and a machine without Node.
printf 'autonomy pr\n' > "$pg/.claude/yotamake/project.conf"
mkdir "$tmp/no-node"; printf '#!/bin/sh\nexit 127\n' > "$tmp/no-node/node"; chmod +x "$tmp/no-node/node"
for in in 'not json: git push' '{"tool_input":{"command":"git push"}}' '{"tool_input":{"command":"gh pr merge"}}'; do
    out=$(printf '%s' "$in" | CLAUDE_PROJECT_DIR=$pg PATH="$tmp/no-node:$PATH" bash "$guard") || out="exit $?"
    [[ $out == *'"permissionDecision":"ask"'* ]] || { echo "FAIL push-guard.sh without Node, '$in': '$out'"; failed=1; }
done
# no_node <ask|-> <autonomy> <settings.json> <command>: the answer without Node.
no_node() {
    local out got=-
    printf 'autonomy %s\n' "$2" > "$pg/.claude/yotamake/project.conf"; printf '%s\n' "$3" > "$pg/.claude/settings.json"
    out=$(printf '{"tool_input":{"command":"%s"}}' "$4" | CLAUDE_PROJECT_DIR=$pg PATH="$tmp/no-node:$PATH" bash "$guard") || got="exit $?"
    [[ $out != *'"permissionDecision":"ask"'* ]] || got=ask
    [[ $got == "$1" ]] || { echo "FAIL push-guard.sh without Node, autonomy $2, '$3', '$4': want $1, got $got"; failed=1; }
}
for kind in ask deny; do
    rule='{"permissions":{"allow":["Bash(ls:*)"],"'$kind'": [ "Bash(git tag:*)",'$'\n''  "Bash(git push:*)" ]}}'
    no_node - ask "$rule" 'git push'; no_node - 'pr now' "$rule" 'git push'
    no_node ask pr "$rule" 'git push'
done
no_node ask ask '{"permissions":{"ask":["Bash(git tag:*)"],"allow":["Bash(git push:*)"]}}' 'git push'
no_node ask ask '{}' 'git push'; no_node - ask '{}' 'gh pr merge 5'; no_node - pr '{}' 'git status'
no_node ask pr '{}' '$GIT push'
rm "$pg/.claude/settings.json"

# --- post-edit-check.sh -------------------------------------------------------
c=$tmp/check
mkdir -p "$c/.claude/yotamake"
printf 'x\n' > "$c/a.bad"; printf 'x\n' > "$c/a.good"; printf 'x\n' > "$c/a.other"
printf '# comment\n*.bad false {file}\n*.good test -f {file}\n*.good false\n' \
    > "$c/.claude/yotamake/post-edit-checks.conf"
export CLAUDE_PROJECT_DIR=$c
expect 2 post-edit-check.sh "$c/a.bad"              # failing check
expect 0 post-edit-check.sh "$c/a.good"             # first match wins
expect 0 post-edit-check.sh "$c/a.other"            # no rule
expect 0 post-edit-check.sh "$c/missing.bad"        # file gone
expect 0 post-edit-check.sh "$c/a.bad" CLAUDE_PROJECT_DIR="$tmp/none"   # no conf
git init -q "$c"
printf '/out/\n' > "$c/.gitignore"
mkdir -p "$c/out" "$c/src/build"
printf 'x\n' > "$c/out/a.bad"; printf 'x\n' > "$c/src/build/a.bad"
# Without the user's own git settings: a global ignore file may list build/.
expect 0 post-edit-check.sh "$c/out/a.bad" GIT_CONFIG_GLOBAL=/dev/null GIT_CONFIG_NOSYSTEM=1 XDG_CONFIG_HOME="$tmp/none"         # git ignores it
expect 2 post-edit-check.sh "$c/src/build/a.bad" GIT_CONFIG_GLOBAL=/dev/null GIT_CONFIG_NOSYSTEM=1 XDG_CONFIG_HOME="$tmp/none"   # a source package named build

# --- post-edit-mark.sh and stop-check-ran.sh -----------------------------------
edit() { printf '{"session_id":"%s","tool_input":{"file_path":"%s"}}' "$1" "$2"; }
stop() { printf '{"session_id":"%s","stop_hook_active":%s}' "$1" "${2:-false}"; }
g=$tmp/gate
git init -q -b feat/x "$g"
mkdir -p "$g/scripts" "$g/docs" "$g/src" "$g/.scratchpad"
printf 'touch "$(git rev-parse --git-path yotamake-check-passed)"\n' > "$g/scripts/check"
printf '.scratchpad/\n' > "$g/.gitignore"
for f in src/a.js docs/x.md README.md CLAUDE.md .scratchpad/plan.md; do printf 'x\n' > "$g/$f"; done
export CLAUDE_PROJECT_DIR=$g
events=$g/.git/yotamake-events stamp=$g/.git/yotamake-check-passed
# code_edit <session>: the events log holds a code edit (not marked doc) by that session.
code_edit() { grep '"event":"edit"' "$events" 2>/dev/null | grep -v '"doc":true' | grep -q "\"session\":\"$1\""; }
expect 0 stop-check-ran.sh "$(stop s1)"                   # nothing edited: a question
for f in docs/x.md README.md .scratchpad/plan.md; do
    expect 0 post-edit-mark.sh "$(edit s1 "$g/$f")"
done
ln -s "$g" "$tmp/gate-link"
expect 0 post-edit-mark.sh "$(edit s1 "$tmp/gate-link/docs/x.md")"   # a doc through a symlink
code_edit s1 && { echo "FAIL post-edit-mark.sh: a doc or ignored file was marked"; failed=1; }
expect 0 post-edit-mark.sh "$(edit s1 "$g/CLAUDE.md")"   # CLAUDE.md is code
code_edit s1 || { echo "FAIL post-edit-mark.sh: CLAUDE.md not marked"; failed=1; }
rm -f "$events"
printf '{}\n' > "$g/src/n.ipynb"
expect 0 post-edit-mark.sh "$(printf '{"session_id":"s1","tool_input":{"notebook_path":"%s"}}' "$g/src/n.ipynb")"
code_edit s1 || { echo "FAIL post-edit-mark.sh: a notebook edit not marked"; failed=1; }
rm -f "$events"
expect 0 post-edit-mark.sh "$(edit s1 "$g/src/a.js")"
expect 2 stop-check-ran.sh "$(stop s1)"                   # code edited, no check yet
expect 0 stop-check-ran.sh "$(stop s1 true)"              # already continuing: block once
expect 0 stop-check-ran.sh "$(stop s2)"                   # another session's edit
sleep 0.05; (cd "$g" && bash scripts/check)
expect 0 stop-check-ran.sh "$(stop s1)"                   # check passed after the edit
sleep 0.05; expect 0 post-edit-mark.sh "$(edit s1 "$g/src/a.js")"
expect 2 stop-check-ran.sh "$(stop s1)"                   # edited again after the pass
# project.conf's docs globs replace the default rule (ADR-0007).
rm -f "$events"
mkdir -p "$g/.claude/yotamake" "$g/guides/sub" && printf 'x\n' > "$g/guides/sub/g.md"
printf 'x\n' > "$g/AGENTS.md"
printf 'docs guides/*\ndocs *.md\ndocs !AGENTS.md\n' > "$g/.claude/yotamake/project.conf"
for f in guides/sub/g.md README.md CLAUDE.md; do
    expect 0 post-edit-mark.sh "$(edit s1 "$g/$f")"
done
code_edit s1 && { echo "FAIL post-edit-mark.sh: a doc by project.conf was marked"; failed=1; }
expect 0 post-edit-mark.sh "$(edit s1 "$g/docs/x.md")"   # docs/ is not in this conf's globs
code_edit s1 || { echo "FAIL post-edit-mark.sh: docs/x.md not marked by project.conf"; failed=1; }
rm -f "$events"
expect 0 post-edit-mark.sh "$(edit s1 "$g/AGENTS.md")"   # an exception wins
code_edit s1 || { echo "FAIL post-edit-mark.sh: a ! exception not marked"; failed=1; }
rm -f "$events"
# The template's conf gives the same answers as the built-in default rule.
cp "$hooks/../template/.claude/yotamake/project.conf" "$g/.claude/yotamake/project.conf"
for f in docs/x.md README.md; do expect 0 post-edit-mark.sh "$(edit s1 "$g/$f")"; done
code_edit s1 && { echo "FAIL post-edit-mark.sh: a doc by the template conf was marked"; failed=1; }
expect 0 post-edit-mark.sh "$(edit s1 "$g/CLAUDE.md")"
code_edit s1 || { echo "FAIL post-edit-mark.sh: CLAUDE.md not marked by the template conf"; failed=1; }
rm -f "$events" "$g/.claude/yotamake/project.conf"
: > "$g/scripts/check"
expect 0 stop-check-ran.sh "$(stop s1)"                   # an older scripts/check: no stamp
expect 0 stop-check-ran.sh "$(stop s1)" CLAUDE_PROJECT_DIR="$tmp/none"   # not a repository
unset CLAUDE_PROJECT_DIR

# --- autopilot.mjs and the run rule of stop-check-ran.sh (ADR-0020; spec A2, A3) ----
a=$tmp/auto run_file=$tmp/auto/.git/yotamake-autopilot
git init -q -b feat/x "$a"
mkdir -p "$a/scripts" "$a/src" "$a/.scratchpad/e"
printf 'touch "$(git rev-parse --git-path yotamake-check-passed)"\n' > "$a/scripts/check"
printf '.scratchpad/\n' > "$a/.gitignore"
git -C "$a" add -A && git -C "$a" -c user.name=t -c user.email=t@t commit -q -m init
e=$a/.scratchpad/e
ap_plan() { printf '## S1 — One — `%s`\n\nNeeds: none\n\n## S2 — Two — `%s`\n\nNeeds: S1\n' "$1" "$2" > "$e/plan.md"; }
ap_readme() { printf '# E\n\nAutopilot: %s (2026-01-01), mother branch `feat/x`.\n' "$1" > "$e/README.md"; }
# ap <session id> <argument>...: run the command in $ap_in as Claude does; its output in ap_out.
ap_in=$a
ap() {
    local id=$1; shift
    ap_out=$(cd "$ap_in" && CLAUDE_CODE_SESSION_ID=$id node "$hooks/autopilot.mjs" "$@" 2>&1)
}
ap_ok() { ap "$@" || { echo "FAIL autopilot.mjs ${*:2}: refused: '$ap_out'"; failed=1; }; }
# ap_no <text> <session id> <argument>...: the command refuses, and says <text>.
ap_no() {
    local text=$1; shift
    ap "$@" && { echo "FAIL autopilot.mjs ${*:2}: not refused: '$ap_out'"; failed=1; }
    grep -qF -- "$text" <<<"$ap_out" || { echo "FAIL autopilot.mjs ${*:2}: no '$text' in '$ap_out'"; failed=1; }
}
# ap_stop <exit code> <what> [session id] [more fields] [background_tasks field]: end a turn in
# $ap_in, with stop_hook_active true, so that the check rule stays quiet unless a case sets it.
ap_stop() {
    local got tasks=${5-',"background_tasks":[]'}
    ap_out=$(printf '{"hook_event_name":"Stop","session_id":"%s","cwd":"%s"%s%s}' "${3:-s1}" "$ap_in" \
        "${4:-,\"stop_hook_active\":true}" "$tasks" | bash "$hooks/stop-check-ran.sh" 2>&1)
    got=$?
    [[ $got == "$1" ]] || { echo "FAIL stop-check-ran.sh, autopilot, $2: want $1, got $got: '$ap_out'"; failed=1; }
}
ap_says() { grep -qF -- "$1" <<<"$ap_out" || { echo "FAIL stop-check-ran.sh, autopilot: no '$1' in '$ap_out'"; failed=1; }; }
ap_fresh() { rm -f "$run_file"; ap_plan "todo" "todo"; ap_readme on; ap_ok s1 start "$e"; }

ap_plan "todo" "todo"; ap_readme on
ap_stop 0 "no run file"
ap_no "CLAUDE_CODE_SESSION_ID" "" start "$e"
[[ -e "$run_file" ]] && { echo "FAIL autopilot.mjs start wrote a run with no owner"; failed=1; }
ap_no "no autopilot run" s1 resume "$e"
ap_no "plan.md" s1 start "$a/src"
ap_readme off; ap_no "Autopilot: on" s1 start "$e"
ap_fresh
ap_no "resume" s2 start "$e"                         # a run is there already
ap_stop 2 "a ready session"
ap_says "$e"; ap_says "S1"; ap_says "autopilot.mjs\" stop"
ap_stop 0 "another conversation" s2
ap_stop 0 "a subagent's stop" s1 ',"agent_id":"a1","stop_hook_active":false'
ap_stop 0 "a background task" s1 "" ',"background_tasks":[{"id":"b","type":"subagent","status":"running"}]'
ap_stop 0 "background_tasks missing" s1 "" ""
ap_stop 0 "background_tasks not a list" s1 "" ',"background_tasks":null'
ap_stop 2 "second time, the plan unchanged"
ap_stop 2 "third time"
ap_stop 0 "a fourth time"
ap_stop 0 "a fifth time"
ap_plan "done" "todo"
ap_stop 2 "the plan changed, so the count starts again"; ap_says "S2"
ap_stop 2 "again"; ap_stop 2 "again"; ap_stop 0 "the cap again"
ap_ok s2 resume "$e"                                 # another conversation takes the run over
ap_stop 0 "the former owner" s1
ap_stop 2 "the new owner" s2
for plan in "done:done" "parked: a question:todo" "in progress (in worktree x):todo"; do
    ap_fresh; ap_plan "${plan%:*}" "${plan##*:}"; ap_stop 0 "nothing ready ($plan)"
done
ap_fresh; ap_readme off; ap_stop 0 "README.md says off"
ap_fresh; rm "$e/README.md"; ap_stop 0 "no README.md"
ap_fresh; rm "$e/plan.md"; ap_stop 0 "no plan.md"
ap_fresh; echo '{"folder":' > "$run_file"; ap_stop 0 "an unreadable run file"
ap_no "cannot be read" s1 show
ap_ok s1 start "$e"                                  # start replaces an unreadable one
echo null > "$run_file"; ap_stop 0 "a run file with no run"
ap_fresh; printf 'not json' | bash "$hooks/stop-check-ran.sh" >/dev/null 2>&1 || { echo "FAIL autopilot: bad input"; failed=1; }
if [[ $(id -u) != 0 ]]; then                         # a count that cannot be saved must not loop
    ap_fresh; chmod a-w "$a/.git"; ap_stop 0 "the count cannot be saved"; chmod u+w "$a/.git"
fi

# Stopping, attempts, and what the file holds.
ap_fresh
ap_no "reason" s1 stop
ap_ok s1 show; grep -qF "Next: S1." <<<"$ap_out" || { echo "FAIL autopilot.mjs show: no next session: '$ap_out'"; failed=1; }
ap_no "one line" s1 stop "$(printf 'x%.0s' {1..81})"
ap_no "one line" s1 stop $'two\nlines'
ap_ok "" stop "user asked"                           # stopping needs no session id
ap_stop 0 "the run is stopped"
ap_no "stopped" s1 attempt S1
ap_no "resume" s1 start "$e"                         # start would lose where the run began
ap_ok s1 resume "$e"; grep -qF "user asked" <<<"$ap_out" || { echo "FAIL autopilot.mjs resume: no old reason: '$ap_out'"; failed=1; }
ap_stop 2 "resumed after a stop"
ap_ok s1 attempt S1; grep -qF "attempt 1 of 2" <<<"$ap_out" || { echo "FAIL attempt 1: '$ap_out'"; failed=1; }
ap_ok s2 resume "$e"
ap_no "does not own" s1 attempt S1
ap_ok s2 attempt S1; grep -qF "attempt 2 of 2" <<<"$ap_out" || { echo "FAIL attempt 2: '$ap_out'"; failed=1; }
ap_no "park" s2 attempt S1
ap_ok s2 attempt S2
ap_ok s2 reset S1; ap_ok s2 attempt S1
ap_no "S9" s2 attempt S9
ap_ok s2 attempt close-out; ap_ok s2 attempt close-out; ap_no "park" s2 attempt close-out
base=$(git -C "$a" rev-parse HEAD)
git -C "$a" -c user.name=t -c user.email=t@t commit -q --allow-empty -m later
ap_ok s2 resume "$e"; ap_ok s2 show                  # resuming keeps the first commit
grep -qF "$base" <<<"$ap_out" || { echo "FAIL autopilot.mjs show: no base commit: '$ap_out'"; failed=1; }
out=$(node -p 'Object.keys(JSON.parse(require("fs").readFileSync(process.argv[1]))).sort().join()' "$run_file")
[[ $out == attempts,base,branch,folder,owner,sentBack,stopped ]] || { echo "FAIL the run file's keys: $out"; failed=1; }
ap_ok s2 stop landed; ap_no "landed" s2 resume "$e"  # a new run, from the landed commit
ap_ok s2 start "$e"; grep -qF "$(git -C "$a" rev-parse HEAD)" <<<"$ap_out" || { echo "FAIL autopilot.mjs start after landing: '$ap_out'"; failed=1; }
rm "$run_file"; ap_no "not a commit" s2 start "$e" 0123456
ap_ok s2 start "$e" "$base"; grep -qF "from $base" <<<"$ap_out" || { echo "FAIL autopilot.mjs start <commit>: '$ap_out'"; failed=1; }
git -C "$a" switch -q -c feat/other; ap_no "feat/x" s2 resume "$e"
ap_ok s2 stop finished; ap_ok s2 start "$e"          # the same effort's next branch
git -C "$a" switch -q feat/x
mkdir "$a/.scratchpad/f"; cp "$e"/*.md "$a/.scratchpad/f/"
ap_no "$e" s1 start "$a/.scratchpad/f"               # another effort's run still goes
(cd "$e" && CLAUDE_CODE_SESSION_ID=s1 node "$hooks/autopilot.mjs" stop finished >/dev/null) || { echo "FAIL autopilot.mjs in a subfolder"; failed=1; }
ap_ok s1 start .scratchpad/f; ap_stop 2 "a relative folder"; ap_says "$a/.scratchpad/f"

# The check rule and the run rule together: one message, then the run rule alone.
ap_fresh
echo x > "$a/src/a.js"
expect 0 post-edit-mark.sh "$(edit s1 "$a/src/a.js")"
ap_stop 2 "both rules" s1 ',"stop_hook_active":false'
ap_says "scripts/check in $a"; ap_says "S1"
[[ $(grep -c . <<<"$ap_out") == 1 && $ap_out != *"blocks only once"* ]] || { echo "FAIL both rules: not one clear message: '$ap_out'"; failed=1; }
ap_stop 2 "the run rule alone"
[[ $ap_out != *"last passing scripts/check"* ]] || { echo "FAIL the check rule blocked twice: '$ap_out'"; failed=1; }
ap_ok s1 stop "user asked"
ap_stop 2 "the check rule alone" s1 ',"stop_hook_active":false'
ap_says "blocks only once"; [[ $ap_out != *autopilot* ]] || { echo "FAIL a stopped run is in the message: '$ap_out'"; failed=1; }
rm "$a/.git/yotamake-events"

# A linked worktree has a run of its own; the folder can be in the main worktree.
ap_fresh; ap_ok s1 stop finished
git -C "$a" worktree add -q -b feat/w "$tmp/auto-wt"
ap_in=$tmp/auto-wt
ap_ok s3 start "$e"
ap_stop 2 "a linked worktree" s3
ap_in=$a; ap_stop 0 "the main worktree, whose run is stopped" s3

# --- steps.mjs: the step evaluator, fed event sequences (ADR-0019) ------------------
# seq <name> <step>...: in a fresh repository on feat/x, with no events yet, run the steps
# in order and check each decision. Session s1 throughout. Steps:
#   edit[:path]         an Edit of path (default src/a.js)       rm:<path>  delete it by shell
#   prompt | notify     a user prompt | a background agent's <task-notification> prompt
#   handback            a subagent's <agent-message> hand-back prompt
#   review:<skill>      a Skill call                              typed:<skill>  a typed command
#   check               scripts/check passes                      commit[:<message>]  commit everything
#   checkpoint          commit everything as an autopilot checkpoint (DDR-0008)
#   reset:<rev>         git reset --soft                          forget  drop the commits no branch holds
#   msg:<text>          the commit message later decisions get    corrupt  a bad line in the log
#   nobase              delete the main branch, so no merge base
#   allow:<action>      the evaluator lets the action through
#   refuse:<action>=<s> it names the missing steps <s> (a comma list)
# A step ending in +agent comes from a subagent (agent_id set; A8).
# Each sequence also runs a second time, in the background, with an agent start or stop
# logged before every step: the decisions must be the same (DDR-0002). wait_seqs collects those.
steps_mjs=$hooks/steps.mjs
seq_pids=()
seq() {
    run_seq "" "$@"
    ( failed=0; run_seq runs "$@"; exit $failed ) &
    seq_pids+=($!)
}
wait_seqs() { local p; for p in "${seq_pids[@]}"; do wait "$p" || failed=1; done; }
run_seq() {
    local runs=$1 name=$2${1:+ (with run events)} r step agent extra out action want msg="" n=0 f; shift 2
    r=$(mktemp -d "$tmp/seq.XXXX")
    git init -q -b main "$r" && mkdir -p "$r/scripts"
    printf 'touch "$(git rev-parse --git-path yotamake-check-passed)"\n' > "$r/scripts/check"
    git -C "$r" add -A && git -C "$r" -c user.name=t -c user.email=t@t commit -q -m init
    git -C "$r" switch -q -c feat/x
    for step in "$@"; do
        n=$((n + 1)) agent="" extra=""
        [[ $step == *+agent ]] && { agent=a1; step=${step%+agent}; }
        sj() { printf '{"session_id":"s1","cwd":"%s"%s%s}' "$r" \
            "${agent:+,\"agent_id\":\"$agent\",\"agent_type\":\"general-purpose\"}" "$1"; }
        if [[ -n $runs ]]; then
            f=SubagentStart; ((n % 2)) || f=SubagentStop
            printf '{"session_id":"s1","cwd":"%s","agent_id":"r1","agent_type":"Explore","hook_event_name":"%s"}' "$r" $f |
                bash "$hooks/record-event.sh" run
        fi
        case $step in
            edit|edit:*) f=src/a.js; [[ $step == edit:* ]] && f=${step#edit:}
                mkdir -p "$(dirname "$r/$f")" && echo "$n" >> "$r/$f"
                sj ",\"hook_event_name\":\"PostToolUse\",\"tool_name\":\"Edit\",\"tool_input\":{\"file_path\":\"$r/$f\"}" |
                    bash "$hooks/post-edit-mark.sh" ;;
            rm:*) rm "$r/${step#rm:}" ;;
            prompt) sj ',"hook_event_name":"UserPromptSubmit","prompt":"go on"' | bash "$hooks/record-event.sh" prompt ;;
            notify) sj ',"hook_event_name":"UserPromptSubmit","prompt":"<task-notification>done</task-notification>"' |
                bash "$hooks/record-event.sh" prompt ;;
            handback) sj ',"hook_event_name":"UserPromptSubmit","prompt":"<agent-message from=\"a1\">\n[Subagent hand-back] done\n</agent-message>"' |
                bash "$hooks/record-event.sh" prompt ;;
            review:*) sj ",\"hook_event_name\":\"PreToolUse\",\"tool_name\":\"Skill\",\"tool_input\":{\"skill\":\"${step#review:}\"}" |
                bash "$hooks/record-event.sh" review ;;
            typed:*) sj ",\"hook_event_name\":\"UserPromptExpansion\",\"expansion_type\":\"slash_command\",\"command_name\":\"${step#typed:}\"" |
                bash "$hooks/record-event.sh" review ;;
            check) (cd "$r" && bash scripts/check) ;;
            commit|commit:*|checkpoint)
                f=s$n; [[ $step == commit:* ]] && f=${step#commit:}
                [[ $step == checkpoint ]] && f+=$'\n\nReview-skipped: checkpoint\nCo-Authored-By: t <t@t>'
                git -C "$r" add -A && git -C "$r" -c user.name=t -c user.email=t@t commit -q --allow-empty -m "$f" ;;
            reset:*) git -C "$r" reset -q --soft "${step#reset:}" ;;
            forget) git -C "$r" reflog expire --expire=now --all && git -C "$r" gc -q --prune=now ;;
            msg:*) msg=${step#msg:} ;;
            corrupt) echo 'not json' >> "$(git -C "$r" rev-parse --absolute-git-dir)/yotamake-events" ;;
            nobase) git -C "$r" branch -q -D main ;;
            allow:*|refuse:*)
                action=${step#*:} want=""
                [[ $step == refuse:* ]] && { want=${action#*=}; action=${action%%=*}; }
                out=$(sj ',"stop_hook_active":false' | node "$steps_mjs" decide "$action" --message "$msg")
                [[ $? -eq 0 && "$(cut -f2 <<<"$out")" == "$want" && ( -n "$want" || -z "$out" ) ]] ||
                    { echo "FAIL steps.mjs '$name' step $n ($step): got '$out'"; failed=1; } ;;
            *) echo "FAIL seq '$name': unknown step $step"; failed=1 ;;
        esac
    done
    [[ -z $runs || $(wc -l < "$r/.git/yotamake-runs") -eq $n ]] ||
        { echo "FAIL seq '$name': not every run event was logged"; failed=1; }
}
seq "check after edit" edit refuse:commit=check,simplify,code-review refuse:stop=check \
    check allow:stop refuse:commit=simplify,code-review review:simplify review:code-review allow:commit
seq "edit after check" prompt edit review:simplify review:code-review check allow:commit \
    edit refuse:commit=check refuse:stop=check check allow:stop allow:commit
seq "fixes after the review count as reviewed" prompt edit review:simplify edit review:code-review edit \
    check allow:commit
seq "a new prompt then an edit needs a new review" prompt edit review:simplify review:code-review check \
    prompt allow:commit edit check refuse:commit=simplify,code-review review:simplify typed:code-review allow:commit
seq "a task notification is not a prompt" prompt edit review:simplify review:code-review notify edit check allow:commit
seq "a subagent hand-back is not a prompt" prompt edit review:simplify review:code-review handback edit check allow:commit
seq "a commit resets the window" prompt edit review:simplify review:code-review check commit allow:commit \
    edit check refuse:commit=simplify,code-review review:code-review review:simplify allow:commit
seq "a review before the first edit does not count" prompt review:simplify review:code-review edit check \
    refuse:commit=simplify,code-review
seq "a plugin's x:simplify is another skill" prompt edit check review:x:simplify typed:x:code-review review:code-review \
    refuse:commit=simplify
seq "a docs edit needs the check, not the review" edit:docs/x.md edit:README.md allow:stop refuse:commit=check \
    check allow:commit
seq "a docs-only branch needs no review" prompt edit:docs/x.md edit check refuse:commit=simplify,code-review \
    rm:src/a.js allow:commit
seq "a Review-skipped trailer waives the review, not the check" prompt edit check refuse:commit=simplify,code-review \
    'msg:chore(release): bump

Review-skipped: release bump' allow:commit edit refuse:commit=check 'msg:x Review-skipped: no' \
    refuse:commit=check,simplify,code-review 'msg:Review-skipped:' check refuse:commit=simplify,code-review
seq "a subagent's edit and review count for the commit, not the stop" prompt edit+agent allow:stop \
    refuse:commit=check,simplify,code-review review:simplify+agent review:code-review check allow:commit \
    edit refuse:stop=check edit+agent check edit+agent allow:stop refuse:commit=check
# Checkpoints and the review window (DDR-0007, item 3; spec A5, A6).
both=refuse:commit=simplify,code-review
seq "squashed checkpoints need a review" prompt edit check checkpoint edit check checkpoint reset:main $both \
    review:simplify review:code-review allow:commit edit refuse:commit=check check allow:commit \
    prompt edit check $both
seq "a review of the squashed effort starts the next window at its commit" prompt edit check checkpoint edit check \
    checkpoint reset:main review:simplify review:code-review check commit allow:commit edit check $both
seq "checkpoints with no later event" prompt edit check checkpoint $both checkpoint checkpoint $both reset:main $both
seq "several checkpoints between two events" prompt edit check checkpoint checkpoint notify edit:docs/x.md check $both
seq "an ordinary commit among checkpoints starts a window" prompt edit check checkpoint edit review:simplify \
    review:code-review check commit allow:commit edit check $both checkpoint $both
seq "a mixed range starts a window" prompt edit check checkpoint commit checkpoint allow:commit edit check $both
seq "a remade checkpoint starts no window" prompt edit check checkpoint edit check reset:HEAD~1 checkpoint $both
seq "a move back past a reviewed commit" prompt edit review:simplify review:code-review check commit edit check \
    reset:main $both review:simplify review:code-review allow:commit
seq "commits git no longer knows start a window" prompt edit check checkpoint edit check reset:main $both forget allow:commit
seq "a Review-skipped line anywhere marks a checkpoint, whatever follows the word" prompt edit check \
    $'commit:x\n\nReview-skipped: checkpoint S1\n\nMore text.' $both \
    $'commit:x\n\nReview-skipped: trivial' allow:commit
seq "the checkpoint reason waives the review, not the check" prompt edit \
    $'msg:x\n\nReview-skipped: checkpoint\n\nCo-Authored-By: t <t@t>' refuse:commit=check check allow:commit \
    'msg:x Review-skipped: checkpoint' $both
seq "no events: nothing to decide" allow:commit allow:stop
seq "an unreadable log lets everything through" edit corrupt allow:commit allow:stop
seq "no merge base lets the commit through" prompt edit check nobase allow:commit
wait_seqs
# Unreadable input: record and decide print nothing, exit 0 and write no log.
s=$(mktemp -d "$tmp/seq.XXXX") && git init -q "$s" && mkdir "$s/scripts" &&
    printf 'yotamake-check-passed\n' > "$s/scripts/check"
for args in "record edit" "record review" "record prompt" "record run" "decide stop" "decide commit" "decide nothing" "nothing"; do
    out=$(cd "$s" && printf 'not json' | node "$steps_mjs" $args 2>&1); st=$?
    [[ $st -eq 0 && -z "$out" ]] || { echo "FAIL steps.mjs $args on bad input: status $st, output '$out'"; failed=1; }
done
[[ -e "$s/.git/yotamake-events" || -e "$s/.git/yotamake-runs" ]] && { echo "FAIL steps.mjs wrote events from bad input"; failed=1; }
out=$(cd "$s" && printf '{"session_id":"s1","prompt":"x"}' | node "$steps_mjs" record prompt && cat .git/yotamake-events)
grep -q '"event":"prompt"' <<<"$out" || { echo "FAIL steps.mjs record prompt without cwd: '$out'"; failed=1; }
# The status view imports it: that runs nothing, whatever the process's first argument is.
for arg in "" "/no/such/path"; do
    out=$(MJS=$steps_mjs node --input-type=module -e 'const path = process.env.MJS;
if (typeof (await import(path)).judge !== "function") console.log("no export");' ${arg:+"$arg"} 2>&1 < /dev/null) && [[ -z "$out" ]] ||
        { echo "FAIL importing steps.mjs with first argument '$arg': '$(head -c 300 <<<"$out")'"; failed=1; }
done
# The docs classifier: the default rule and project.conf globs.
out=$(STEPS_MJS=$steps_mjs node --input-type=module -e '
const { isDoc } = await import("file://" + process.env.STEPS_MJS);
const g = ["guides/*", "*.md", "!AGENTS.md", "src/[ab].txt"];
console.log([isDoc("docs/a/b.md"), isDoc("README.md"), isDoc("CLAUDE.md"), isDoc("sub/README.md"), isDoc("docs.md/x.js"),
    isDoc("guides/x/y.js", g), isDoc("AGENTS.md", g), isDoc("src/b.txt", g), isDoc("src/c.txt", g), isDoc("x.md.js", g)].join(" "));
' </dev/null)
[[ $out == "true true false false false true false true false false" ]] ||
    { echo "FAIL steps.mjs isDoc: '$out'"; failed=1; }
# readFact in steps.mjs and read_fact in lib.sh read project.conf the same way (ADR-0007).
f=$(mktemp -d "$tmp/facts.XXXX") && mkdir -p "$f/.claude/yotamake"
printf 'docs guides/*  # a comment\ndocs *.md\nmain-branch trunk\ndocs too many words\n#docs hidden\n  docs   !AGENTS.md\n' \
    > "$f/.claude/yotamake/project.conf"
for k in docs main-branch absent; do
    want=$(bash -c '. "$1/lib.sh"; read_fact "$2" "$3"' _ "$hooks" "$f" "$k" | paste -sd ' ' -)
    got=$(STEPS_MJS=$steps_mjs node --input-type=module -e '
const { readFact } = await import("file://" + process.env.STEPS_MJS);
console.log((readFact(process.argv[1], process.argv[2]) ?? []).join(" "));
' "$f" "$k" </dev/null)
    [[ "$got" == "$want" ]] || { echo "FAIL readFact '$k': steps.mjs '$got', lib.sh '$want'"; failed=1; }
done

# record-event.sh starts no Node while the tree has no events log, and writes none.
s=$(mktemp -d "$tmp/seq.XXXX") && git init -q "$s" && mkdir "$s/scripts" &&
    printf 'yotamake-check-passed\n' > "$s/scripts/check"
out=$(printf '{"session_id":"s1","cwd":"%s","prompt":"x"}' "$s" | bash "$hooks/record-event.sh" prompt 2>&1); st=$?
[[ $st -eq 0 && -z "$out" && ! -e "$s/.git/yotamake-events" ]] ||
    { echo "FAIL record-event.sh with no events log: status $st, output '$out'"; failed=1; }

# --- a small change without the harness (DDR-0005) ----------------------------------
# wh <event JSON, no braces> <hook> [args]: send an event of session s1 in $w to a hook.
w=$tmp/without && git init -q -b main "$w" && mkdir -p "$w/scripts" "$w/src"
printf 'touch "$(git rev-parse --git-path yotamake-check-passed)"\n' > "$w/scripts/check"
wg() { git -C "$w" -c user.name=t -c user.email=t@t "$@"; }
wg add -A && wg commit -q -m init
wh_sid=s1
wh() { local e=$1 h=$2; shift 2
    printf '{"session_id":"%s","cwd":"%s",%s}' "$wh_sid" "$w" "$e" | bash "$hooks/$h" "$@" >/dev/null 2>&1; }
wh_call() { wh "\"hook_event_name\":\"PreToolUse\",\"tool_name\":\"Skill\",\"tool_input\":{\"skill\":\"$1\"}${2:-}" record-event.sh review; }
wh_prompt() { wh '"hook_event_name":"UserPromptSubmit","prompt":"yes"' record-event.sh prompt; }
# wh_is <edit|commit> <want> <what>: the hook's exit code for an edit, or a commit, on main.
wh_is() {
    local got
    if [[ $1 == edit ]]; then wh "\"tool_input\":{\"file_path\":\"$w/src/a.js\"}" pre-edit-main-branch.sh; got=$?
    else wh '"tool_input":{"command":"git commit -m \"fix: x\" -m \"Review-skipped: no harness, typo\""}' pre-bash-git.sh; got=$?; fi
    [[ $got == "$2" ]] || { echo "FAIL without the harness, $1 on main, $3: want $2, got $got"; failed=1; }
}
wh_is edit 2 "no call yet"; wh_is commit 2 "no call yet"
wh_call x:without-harness; wh_is edit 2 "another plugin's skill"
wh_call yotamake:without-harness ',"agent_id":"a1"'; wh_is edit 2 "a subagent's call"
printf '{"folder":"/x","owner":"s1","stopped":null}' > "$w/.git/yotamake-autopilot"
wh_call yotamake:without-harness; wh_is edit 2 "an autopilot run under way"
rm "$w/.git/yotamake-autopilot"
wh_call yotamake:without-harness; wh_is edit 0 "after the call"
wh_sid=s2; wh_is edit 2 "another conversation"; wh_is commit 2 "another conversation"; wh_sid=s1
echo 1 > "$w/src/a.js"
wh "\"tool_input\":{\"file_path\":\"$w/src/a.js\"}" post-edit-mark.sh
wh_is commit 2 "the check has not run"
wh '"hook_event_name":"Stop"' stop-check-ran.sh; [[ $? == 2 ]] ||
    { echo "FAIL without the harness: the turn ended without the check"; failed=1; }
sleep 0.02; (cd "$w" && bash scripts/check)
wh_is commit 0 "checked"
wh_prompt; wh_is edit 2 "after the user's next prompt"; wh_is commit 0 "the user's yes to the commit"
wg add -A && wg commit -q -m x; wh_is commit 2 "after its commit"
wh_call yotamake:without-harness; wh_prompt; wh_is commit 0 "one prompt after the call"
wh_prompt; wh_is commit 2 "a second prompt: the user did not say yes"
# On a branch and back: local main is still where it was.
wh_call yotamake:without-harness; wh_prompt; wg switch -q -c fix/y; wg commit -q --allow-empty -m y
wh "\"tool_input\":{\"file_path\":\"$w/src/a.js\"}" post-edit-mark.sh
wg switch -q main; (cd "$w" && bash scripts/check); wh_is commit 2 "after a commit on another branch"
# A project without the stamp: the call and the prompt that ends it count too.
printf 'true\n' > "$w/scripts/check"; rm "$w/.git/yotamake-events"
wh_prompt; [[ ! -e "$w/.git/yotamake-events" ]] || { echo "FAIL no stamp: a prompt started a log"; failed=1; }
wh_call yotamake:without-harness; wh_is edit 0 "no stamp"; wh_prompt; wh_is edit 2 "no stamp, after a prompt"
echo bad >> "$w/.git/yotamake-events"; wh_is edit 2 "a log that cannot be read"

# --- record-event.sh run: the run log (DDR-0002; spec A1, A2) ----------------------
rl=$tmp/run-log rw=$tmp/run-log-wt
git init -q -b main "$rl" && mkdir -p "$rl/scripts" "$rl/sub"
printf '# yotamake-check-passed\n' > "$rl/scripts/check"
git -C "$rl" add -A && git -C "$rl" -c user.name=t -c user.email=t@t commit -q -m init
git -C "$rl" worktree add -q --detach "$rw"
runs=$rl/.git/yotamake-runs
# rl_run <event> <cwd> [more JSON fields]: a hook call; it must exit 0 and print nothing.
rl_run() {
    local out st
    out=$(printf '{"session_id":"s1","cwd":"%s","hook_event_name":"%s"%s}' "$2" "$1" "${3:-}" |
        bash "$hooks/record-event.sh" run 2>&1); st=$?
    [[ $st -eq 0 && -z "$out" ]] || { echo "FAIL record-event.sh run ($1 $2): status $st, output '$out'"; failed=1; }
}
# rl_expect <name> <lines>: the whole log, with each valid time as T.
rl_expect() {
    local got
    got=$(sed -E 's/"t":"[0-9]{4}-[0-9]{2}-[0-9]{2}T[0-9:.]+Z"/"t":"T"/' "$runs" 2>/dev/null)
    [[ "$got" == "$2" ]] || { echo "FAIL run log, $1: got '$got'"; failed=1; }
}
ag=',"agent_id":"a1","agent_type":"Explore"'
task_stop() { printf ',"tool_name":"TaskStop","tool_input":{"task_id":"%s"},"tool_response":{"task_id":"%s","task_type":"%s"}%s' "$1" "$1" "$2" "${3:-}"; }
start_line='{"event":"start","t":"T","session":"s1","agent":"a1","type":"Explore","worktree":"'$rl'"}'
stop_line=${start_line/start/stop}
# A start and a stop, from a subfolder too; no conversation text is kept.
rl_run SubagentStart "$rl/sub" "$ag"
rl_run SubagentStop "$rl" "$ag"',"last_assistant_message":"secret \"cwd\":\"/x\"","agent_transcript_path":"/t/secret"'
want=$start_line$'\n'$stop_line
rl_expect "start and stop" "$want"
# From a linked worktree: the same log, naming that worktree.
rl_run SubagentStart "$rw" "$ag"
want+=$'\n'${start_line/"$rl"/$rw}
rl_expect "linked worktree" "$want"
# TaskStop: the agent stopped, not the one that called it.
rl_run PostToolUse "$rl" "$(task_stop b2 local_agent ',"agent_id":"a1","agent_type":"Explore"')"
want+=$'\n''{"event":"stop","t":"T","session":"s1","agent":"b2","worktree":"'$rl'"}'
rl_expect "TaskStop of an agent" "$want"
# Not a run: another kind of task (one whose text names an agent too), no agent id, other events.
rl_run PostToolUse "$rl" "$(task_stop b3 local_bash)"
rl_run PostToolUse "$rl" "$(task_stop b3 local_bash ',"note":"local_agent SubagentStop"')"
rl_run PostToolUse "$rl" ',"tool_name":"TaskStop","tool_response":"local_agent"'
rl_run PostToolUse "$rl" ',"tool_name":"Agent","tool_response":{"task_id":"b3","task_type":"local_agent"}'
rl_run SubagentStart "$rl"
rl_run SubagentStart "$rl" ',"agent_id":{"x":1}'
rl_run Stop "$rl" "$ag"',"note":"SubagentStop"'
rl_expect "events that are not runs" "$want"
# The worktree is gone when its agent stops: the project directory's repository gets the stop.
CLAUDE_PROJECT_DIR=$rl rl_run SubagentStop "$tmp/no-such-worktree" "$ag"
want+=$'\n'$stop_line
rl_expect "a stop from a removed worktree" "$want"
[[ -e "$rl/.git/yotamake-events" ]] && { echo "FAIL a run event went to yotamake-events"; failed=1; }
# No stamp in scripts/check: no log, by the shell check and by steps.mjs.
s=$(mktemp -d "$tmp/seq.XXXX") && git init -q "$s"
rl_run SubagentStart "$s" "$ag"
printf '{"cwd":"%s","hook_event_name":"SubagentStart"%s}' "$s" "$ag" | node "$steps_mjs" record run
rl_run SubagentStart "$tmp" "$ag"                             # not in a repository
[[ -e "$s/.git/yotamake-runs" ]] && { echo "FAIL a run was logged in a repository without the stamp"; failed=1; }
# rl_parallel <prefix>: 24 agents start at the same moment.
rl_parallel() {
    local i pids=()
    for ((i = 0; i < 24; i++)); do rl_run SubagentStart "$rl" ",\"agent_id\":\"$1$i\"" & pids+=($!); done
    wait "${pids[@]}"
}
# rl_whole <name> <old lines> <prefix>: over both files, every line parses, and each old line
# and each of the 24 starts is there once.
rl_whole() {
    node -e '
const fs = require("fs"), [, f, old, prefix] = process.argv;
const read = (p) => { try { return fs.readFileSync(p, "utf8").split("\n").filter(Boolean).map((l) => JSON.parse(l)); } catch (e) { if (e.code === "ENOENT") return []; throw e; } };
const all = [...read(f + ".1"), ...read(f)].map((e) => e.agent).sort();
const want = [...Array(+old).fill("old"), ...Array.from({ length: 24 }, (_, i) => prefix + i)].sort();
if (all.join() !== want.join()) { console.log(`${all.length} lines, want ${want.length}`); process.exit(1); }
' "$runs" "$2" "$3" 2>&1 || { echo "FAIL run log, $1"; failed=1; }
}
rm "$runs"; rl_parallel p
rl_whole "parallel starts" 0 p
# The same while the log passes its size limit: a rotation loses and splits no line.
fill() { node -e 'const l = JSON.stringify({ event: "start", agent: "old", pad: "x".repeat(970) }) + "\n"; process.stdout.write(l.repeat(+process.argv[1]))' "$1"; }
old=$((512 * 1024 / $(fill 1 | wc -c)))
fill $old > "$runs"; rl_parallel q
rl_whole "parallel starts during a rotation" $old q
[[ -s "$runs.1" && ! -e "$runs.lock" ]] || { echo "FAIL the full run log was not rotated, or its lock was left"; failed=1; }
# A lock left by a dead process: the run is still logged, and the event after it rotates.
rm "$runs.1"; fill $((old + 1)) > "$runs"; touch -t 202001010000 "$runs.lock"
rl_run SubagentStart "$rl" "$ag"
[[ ! -e "$runs.1" && ! -e "$runs.lock" && $(wc -l < "$runs") -eq $((old + 2)) ]] ||
    { echo "FAIL run log with a stale lock"; failed=1; }
rl_run SubagentStop "$rl" "$ag"
[[ $(wc -l < "$runs.1") -eq $((old + 3)) && ! -e "$runs" ]] || { echo "FAIL the run log did not rotate after a stale lock"; failed=1; }

# --- pre-bash-git.sh: the commit gate (DDR-0007; spec A1-A4, A9) -----------------
cg=$tmp/commit-gate
git init -q -b main "$cg" && mkdir -p "$cg/scripts" "$cg/src" "$cg/docs"
printf 'touch "$(git rev-parse --git-path yotamake-check-passed)"\n' > "$cg/scripts/check"
git -C "$cg" add -A && git -C "$cg" -c user.name=t -c user.email=t@t commit -q -m init
git -C "$cg" switch -q -c feat/x
cg_ev() { printf '{"session_id":"s1","cwd":"%s"%s}' "$cg" "$1"; }
cg_edit() { mkdir -p "$(dirname "$cg/$1")" && echo x >> "$cg/$1"; cg_ev ",\"tool_name\":\"Edit\",\"tool_input\":{\"file_path\":\"$cg/$1\"}" | bash "$hooks/post-edit-mark.sh"; }
cg_review() { cg_ev ",\"tool_name\":\"Skill\",\"tool_input\":{\"skill\":\"$1\"}" | bash "$hooks/record-event.sh" review; }
cg_prompt() { cg_ev ',"prompt":"go on"' | bash "$hooks/record-event.sh" prompt; }
cg_check() { (cd "$cg" && bash scripts/check); }
cg_commit() { git -C "$cg" add -A && git -C "$cg" -c user.name=t -c user.email=t@t commit -q -m "$1"; }
# cg_expect <exit code> <command> [text stderr must contain] [cwd, default $cg]
cg_expect() {
    local out st
    out=$(bash_call "$2" "${4:-$cg}" | bash "$hooks/pre-bash-git.sh" 2>&1 >/dev/null); st=$?
    [[ $st == "$1" && "$out" == *"${3:-}"* ]] ||
        { echo "FAIL commit gate: $2: want $1${3:+ and '$3'}, got $st: '$out'"; failed=1; }
}
heredoc_msg() { printf 'git commit -m "$(cat <<%sEOF%s\n%s\n\n%s\nEOF\n)"' "'" "'" "$1" "$2"; }
cg_prompt; cg_edit src/a.js
cg_expect 2 'git commit -m x' 'scripts/check, /simplify, /code-review ('              # A1, A2
cg_expect 2 'git add src/a.js && git commit -m x' 'run it from'
cg_expect 2 "git -C $cg commit -m x" 'scripts/check' "$tmp"
cg_expect 0 'git merge --no-ff feat/y'                                   # merges are not gated
cg_check
cg_expect 2 'git commit -m x' ': /simplify, /code-review ('
cg_review simplify
cg_expect 2 'git commit -m x' ': /code-review ('
cg_ev ',"hook_event_name":"UserPromptExpansion","command_name":"code-review"' | bash "$hooks/record-event.sh" review
cg_expect 0 'git commit -m x'                                            # a typed command counts
cg_edit src/a.js                                                         # a fix after the review
cg_expect 2 "cd $cg && git commit -m x" ': scripts/check (' "$tmp"
cg_check
cg_expect 0 'git commit -m x'
cg_commit one
# A4: after a commit, a new edit needs a new review; the trailer waives it, not the check.
cg_edit src/a.js
cg_expect 2 'git commit -m x -m "Review-skipped: trivial"' ': scripts/check ('
cg_check
cg_expect 2 'git commit -m "x Review-skipped: no"' '/simplify'
# A8 (PR review loop): the refusal names the pr-review reason, and a fix that answers the
# pull request review commits with it, once the check has passed.
cg_expect 2 'git commit -m x' "'trivial', 'release bump', 'pr-review', 'checkpoint' or"
cg_expect 0 "$(heredoc_msg 'fix(api): answer review on #12' 'Review-skipped: pr-review')"
cg_expect 2 "echo 'Review-skipped: x'; git commit -m y" '/simplify'    # only the commit's message
cg_expect 0 'git commit -m x -m "Review-skipped: a typo"'
cg_expect 0 'git commit -am x --message="Review-skipped: a typo"'
cg_expect 0 'git commit -m"Review-skipped: a typo"'
cg_expect 0 "$(heredoc_msg 'fix: a "quoted" typo' 'Review-skipped: a typo')"
cg_expect 0 "$(printf 'git commit -F - <<EOF\nx\n\nReview-skipped: a typo\nEOF')"
printf 'x\n\nReview-skipped: a typo\n' > "$cg/.git/MSG"
cg_expect 0 'git commit -F .git/MSG'
cg_expect 0 "git -C $cg commit --file=.git/MSG" '' "$tmp"
cg_expect 2 'git commit -F .git/none' '/simplify'                        # unreadable: no trailer
cg_expect 2 'git commit -m "$MSG"' '/simplify'
cg_expect 2 'git commit --amend --no-edit' '/simplify'
# A9: the release bump as integrate.md describes it: after the reviewed commit, the bump's
# edits, then scripts/check, then a commit with the trailer.
cg_review simplify; cg_review code-review; cg_commit two
cg_prompt; cg_edit src/version.json; cg_edit CHANGELOG.md
bump=$(heredoc_msg 'chore(release): bump version to 1.2.0' 'Review-skipped: release bump')
cg_expect 2 "$bump" ': scripts/check ('
cg_check
cg_expect 0 "$bump"
cg_commit three
# DDR-0007: checkpoints pass with the check alone; squashed, they need the review.
start=$(git -C "$cg" rev-parse HEAD)
for i in 1 2; do
    cg_edit src/a.js
    cg_expect 2 "$(heredoc_msg "feat: s$i" 'Review-skipped: checkpoint')" ': scripts/check ('
    cg_check
    cg_expect 0 "$(heredoc_msg "feat: s$i" 'Review-skipped: checkpoint')"
    cg_commit "feat: s$i"$'\n\nReview-skipped: checkpoint'
done
cg_expect 2 "git reset --soft $start && git commit -m x" ': /simplify, /code-review ('
git -C "$cg" reset -q --soft "$start"
cg_expect 2 'git commit -m x' ': /simplify, /code-review ('
cg_review simplify; cg_review code-review
cg_expect 0 'git commit -m x'
cg_commit four
# Finishing a merge is not gated; neither is a log it cannot read.
cg_edit src/a.js
cg_expect 2 'git commit --no-edit' 'scripts/check'
git -C "$cg" rev-parse HEAD > "$cg/.git/MERGE_HEAD"
cg_expect 0 'git commit --no-edit'
rm "$cg/.git/MERGE_HEAD"
echo 'not json' >> "$cg/.git/yotamake-events"
cg_expect 0 'git commit -m x'
# A3: a branch that changes only docs needs the check, not the review. An untracked code
# file counts as a change, so `git add x && git commit` cannot slip one past.
git -C "$cg" checkout -q -- . && git -C "$cg" switch -q -c docs/y main && rm "$cg/.git/yotamake-events"
cg_prompt; cg_edit docs/x.md
cg_expect 2 'git commit -m x' ': scripts/check ('
cg_check
cg_expect 0 'git commit -m x'
cg_edit src/b.js; cg_check
cg_expect 2 'git add src/b.js && git commit -m x' ': /simplify, /code-review ('
rm "$cg/src/b.js"
cg_expect 0 'git commit -m x'

# --- set-hooks-path.sh: the template's SessionStart hook (ADR-0004) -------------
shp="$hooks/../template/.claude/yotamake/set-hooks-path.sh"
# hp_case <name> <want: set|unset|keep> <want output: notice[ text]|none> [setup commands...]
# Runs the hook in a fresh repository with .githooks/pre-commit, after the setup.
hp_case() {
    local name=$1 want=$2 say=$3 r out status value; shift 3
    r=$(mktemp -d "$tmp/hp.XXXX")
    git init -q "$r" && mkdir -p "$r/.githooks" && : > "$r/.githooks/pre-commit"
    (cd "$r" && for c in "$@"; do eval "$c"; done)
    out=$(cd "$r/.githooks" && bash "$shp" 2>&1); status=$?   # from a subfolder too
    value=$(git -C "$r" config --get core.hooksPath)
    local ok=1
    [[ $status -eq 0 ]] || ok=0
    case $want in
        set) [[ "$value" == .githooks && "$(git -C "$r" config --local --get core.hooksPath)" == .githooks ]] || ok=0 ;;
        unset) [[ -z "$value" ]] || ok=0 ;;
        keep) [[ "$value" == mine ]] || ok=0 ;;
    esac
    if [[ $say == notice* ]]; then
        [[ $(wc -l <<<"$out") -eq 1 && "$out" == *"${say#notice}"* ]] && grep -q '"systemMessage".*git config --unset core.hooksPath' <<<"$out" || ok=0
    else
        [[ -z "$out" ]] || ok=0
    fi
    [[ $ok -eq 1 ]] || { echo "FAIL set-hooks-path.sh $name: status $status, value '$value', output '$out'"; failed=1; }
}
export GIT_CONFIG_GLOBAL=$tmp/gitconfig GIT_CONFIG_NOSYSTEM=1
: > "$GIT_CONFIG_GLOBAL"
hp_case "sets it in a clean clone" set 'notice run scripts/check --staged.' 'echo scripts/check > .githooks/pre-commit'
hp_case "does not claim the checks run from the project's own hook" set "notice run the project's own .githooks/pre-commit."
hp_case "does not take a script with a longer name for the checks" set "notice run the project's own .githooks/pre-commit." \
    'echo scripts/check-format.sh > .githooks/pre-commit'
hp_case "does not take a comment for a call" set "notice run the project's own .githooks/pre-commit." \
    'echo "  # was scripts/check --staged" > .githooks/pre-commit'
hp_case "sees a quoted call" set 'notice run scripts/check --staged.' \
    "echo 'exec \"\$root/scripts/check\" --staged' > .githooks/pre-commit"
hp_case "leaves a local value" keep none 'git config core.hooksPath mine'
hp_case "leaves a global value" keep none 'git config --global core.hooksPath mine'
git config --global --unset core.hooksPath
hp_case "leaves pre-commit alone" unset none ': > .pre-commit-config.yaml'
hp_case "leaves lefthook alone" unset none ': > lefthook.yml'
hp_case "leaves a hook in .git/hooks alone" unset none ': > .git/hooks/pre-commit'
hp_case "needs .githooks/pre-commit" unset none 'rm .githooks/pre-commit'
hp_case "is quiet on a second run" set none 'git config core.hooksPath .githooks'
# session_start_basics <script>: what every SessionStart script in the template must do.
# Quiet outside a repository; its hook command exits 0 and prints nothing when the
# script is missing; it does not need the plugin.
session_start_basics() {
    local name=${1##*/} out status cmd
    out=$(cd "$tmp" && bash "$1" 2>&1); status=$?
    [[ $status -eq 0 && -z "$out" ]] || { echo "FAIL $name outside a repository: status $status, output '$out'"; failed=1; }
    cmd=$(node -p 'require(process.argv[1]).hooks.SessionStart.flatMap((e) => e.hooks)
        .find((h) => h.command.includes(process.argv[2])).command' "$hooks/../template/.claude/settings.json" "$name")
    out=$(CLAUDE_PROJECT_DIR="$tmp/none" bash -c "$cmd" 2>&1); status=$?
    [[ $status -eq 0 && -z "$out" ]] || { echo "FAIL $name hook command with no script: status $status, output '$out'"; failed=1; }
    grep -q CLAUDE_PLUGIN_ROOT "$1" && { echo "FAIL $name must not need the plugin"; failed=1; }
}
session_start_basics "$shp"
unset GIT_CONFIG_GLOBAL GIT_CONFIG_NOSYSTEM

# --- session-context.sh: the template's SessionStart context lines (ADR-0004) ---
scx="$hooks/../template/.claude/yotamake/session-context.sh"
c=$tmp/context
git init -q -b main "$c" && git -C "$c" -c user.name=t -c user.email=t@t commit -q --allow-empty -m init && mkdir "$c/sub"
# ctx_has / ctx_lacks <name> <regex>: the script, run from a subfolder, exits 0 and its
# output does or does not match.
ctx_check() {
    local want=$1 name=$2 out status found=no; shift 2
    out=$(cd "$c/sub" && bash "$scx" 2>&1); status=$?
    grep -qE -- "$1" <<<"$out" && found=yes
    [[ $status -eq 0 && $found == "$want" ]] ||
        { echo "FAIL session-context.sh $name: status $status, output '$out'"; failed=1; }
}
ctx_has() { ctx_check yes "$@"; }
ctx_lacks() { ctx_check no "$@"; }
ctx_has "says main is main without CLAUDE.md" '^Branch: main, the main branch'
git -C "$c" switch -q -c master
ctx_has "counts master too without CLAUDE.md" '^Branch: master, the main branch'
printf -- '- **Main branch:** `trunk`. Work on branches.\n' > "$c/CLAUDE.md"
ctx_has "reads the main branch from CLAUDE.md" '^Branch: master \(not the main branch, trunk\)'
git -C "$c" switch -q -c trunk
ctx_has "knows the CLAUDE.md main branch" '^Branch: trunk, the main branch'
expect 2 pre-edit-main-branch.sh "$c/a.txt"   # the edit hook agrees on the main branch
mkdir -p "$c/.claude/yotamake" && printf 'main-branch master\n' > "$c/.claude/yotamake/project.conf"
ctx_has "reads the main branch from project.conf first" '^Branch: trunk \(not the main branch, master\)'
rm "$c/.claude/yotamake/project.conf"
git -C "$c" switch -q -c feat/x
ctx_has "names a feature branch" '^Branch: feat/x \(not the main branch, trunk\)'
git -C "$c" switch -q --detach
ctx_has "says when HEAD is detached" '^Branch: none \(detached HEAD at [0-9a-f]+\)'
ctx_lacks "prints nothing about efforts without one" 'efforts'
ctx_has "prints the session rule" 'yotamake:simple-session.*yotamake:multi-session'
mkdir -p "$c/.scratchpad/2026-01-01-a" "$c/.sessions/2026-01-02-b" "$c/.scratchpad/no-plan"
printf '## Design\n\n## S1 — First (F1) — `done`\n\n## S2 — Second (F2) — `todo`\n\n## S3 — Third — `todo`\n' \
    > "$c/.scratchpad/2026-01-01-a/plan.md"
printf '## S1 — Only — `done`\n' > "$c/.sessions/2026-01-02-b/plan.md"
ctx_has "names an effort's next session" '^  \.scratchpad/2026-01-01-a: next is S2 — Second \(F2\)$'
ctx_has "names a committed effort that is all done" '^  \.sessions/2026-01-02-b: every session is done'
ctx_lacks "skips a folder without plan.md" 'no-plan'
mkdir "$c/.scratchpad/2026-01-03-c"
printf '## S1 — A — `done` (split: S1a done, S1b below)\n## S2 — B — `skipped`\n## S3 — C — `in progress` (since Monday)\n' \
    > "$c/.scratchpad/2026-01-03-c/plan.md"
ctx_has "reads a status with text after it, and skipped" '^  \.scratchpad/2026-01-03-c: next is S3 — C$'
rm -r "$c/.scratchpad/2026-01-03-c"
for i in 1 2 3 4 5 6 7; do mkdir -p "$c/.scratchpad/x$i" && cp "$c/.sessions/2026-01-02-b/plan.md" "$c/.scratchpad/x$i/"; done
lines=$(cd "$c/sub" && bash "$scx" | wc -l)
[[ $lines -le 10 ]] || { echo "FAIL session-context.sh prints $lines lines with many efforts"; failed=1; }
ctx_has "says how many efforts it left out" '^  and 4 more$'
session_start_basics "$scx"

# --- session-tools.sh: one line when toki is installed ---
st=$tmp/tools
mkdir -p "$st/with" "$st/bin" "$st/plain" "$st/repo/scripts" && touch "$st/repo/scripts/check"
printf '#!/bin/sh\n' > "$st/with/toki" && chmod +x "$st/with/toki"
for t in bash cat git node; do ln -s "$(command -v "$t")" "$st/bin/$t"; done
# st_check <want output> <name> <PATH> <project dir>
st_check() {
    local out status
    out=$(PATH=$3 CLAUDE_PROJECT_DIR=$4 bash "$hooks/session-tools.sh" </dev/null 2>&1); status=$?
    [[ $status -eq 0 && $out == "$1" ]] ||
        { echo "FAIL session-tools.sh $2: status $status, output '$out'"; failed=1; }
}
st_check "Duplicate check: toki is installed." "speaks when toki is there" "$st/with:$st/bin" "$st/repo"
st_check "" "is quiet without toki" "$st/bin" "$st/repo"
st_check "" "is quiet in a project without the harness" "$st/with:$st/bin" "$st/plain"

# --- session-upgrades.sh: one line when the repo's harness is older (ADR-0004) ---
u=$tmp/upgrades
git init -q "$u" && mkdir -p "$u/.claude/yotamake" "$u/sub"
pv=$(node -p 'require(process.argv[1]).version' "$hooks/../.claude-plugin/plugin.json")
# up_check <want lines> <name> [project dir]: the hook exits 0, prints that many lines, and
# any line names the step. Leaves the output in $up_out.
up_check() {
    local status n
    up_out=$(CLAUDE_PROJECT_DIR="${3:-$u/sub}" bash "$hooks/session-upgrades.sh" </dev/null 2>&1); status=$?
    n=$(grep -c . <<<"$up_out")
    [[ $status -eq 0 && $n == "$1" ]] && { [[ $1 == 0 ]] || grep -qF 'simple-session, "Harness upgrades"' <<<"$up_out"; } ||
        { echo "FAIL session-upgrades.sh $2: status $status, output '$up_out'"; failed=1; }
}
up_check 0 "is quiet in a repo without the harness"
mkdir -p "$u/scripts" && touch "$u/scripts/check"
up_check 1 "speaks when the version file is missing"
echo 0.1.0 > "$u/.claude/yotamake/version"
up_check 1 "speaks when the repo is older"
grep -qF "is 0.1.0; the plugin is $pv" <<<"$up_out" ||
    { echo "FAIL session-upgrades.sh does not name both versions"; failed=1; }
echo "$pv" > "$u/.claude/yotamake/version"
up_check 0 "is quiet when the versions match"
echo 999.0.0 > "$u/.claude/yotamake/version"
up_check 0 "is quiet when the repo is newer"
echo 0.9.0 > "$u/.claude/yotamake/version"
up_check 1 "compares numbers, not text"
echo 1.x > "$u/.claude/yotamake/version"
up_check 1 "speaks when it cannot compare"
grep -qF "could not compare" <<<"$up_out" || { echo "FAIL session-upgrades.sh unclear when it cannot compare"; failed=1; }
up_check 0 "is quiet outside a repository" "$tmp/none"
mkdir -p "$tmp/nogit" && printf '#!/bin/sh\nexit 128\n' > "$tmp/nogit/git" && chmod +x "$tmp/nogit/git"
echo 0.1.0 > "$u/.claude/yotamake/version"
PATH="$tmp/nogit:$PATH" up_check 1 "falls back to the project directory without git" "$u"

# --- From a linked worktree (DDR-0001) -----------------------------------------
# Claude Code's CLAUDE_PROJECT_DIR stays at the main worktree after EnterWorktree, while the
# hook input's cwd follows the worktree. The hooks must act on the worktree.
m=$tmp/wt-main w=$tmp/wt-feat
git init -q -b main "$m"
mkdir -p "$m/.claude/yotamake" "$m/scripts" "$m/.scratchpad/2026-02-02-e"
printf 'config/secrets/*\n' > "$m/.claude/yotamake/protected-paths.conf"
printf 'touch "$(git rev-parse --git-path yotamake-check-passed)"\n' > "$m/scripts/check"
printf '.scratchpad/\n' > "$m/.gitignore"
git -C "$m" add -A && git -C "$m" -c user.name=t -c user.email=t@t commit -q -m init
printf '## S1 — Shared — `todo`\n' > "$m/.scratchpad/2026-02-02-e/plan.md"
git -C "$m" worktree add -q -b feat/y "$w"
mkdir -p "$w/src" "$w/sub"
printf 'x\n' > "$w/src/a.bad"
printf '*.bad false {file}\n' > "$w/.claude/yotamake/post-edit-checks.conf"   # this tree only
export CLAUDE_PROJECT_DIR=$m
# wt_call <session id> [file]: hook input from the worktree, for that session and file.
wt_call() { node -e 'const [s, c, f] = process.argv.slice(1); process.stdout.write(JSON.stringify({session_id: s, cwd: c, stop_hook_active: false, tool_input: f ? {file_path: f} : undefined}))' "$1" "$w" "${2:-}"; }
expect 2 pre-edit-protect.sh "$w/config/secrets/db.txt"         # slash pattern, other tree
expect 2 pre-edit-protect.sh "$(wt_call s1 "$w/config/secrets/db.txt")"
expect 2 post-edit-check.sh "$(wt_call s1 "$w/src/a.bad")"     # the worktree's conf
expect 0 post-edit-mark.sh "$(wt_call s1 "$w/src/a.bad")"
expect 2 stop-check-ran.sh "$(wt_call s1)"                     # the worktree's edit
sleep 0.05; (cd "$w" && bash scripts/check)
expect 0 stop-check-ran.sh "$(wt_call s1)"                     # the worktree's stamp
# From the main tree, an edit by absolute path into the worktree marks the worktree.
main_stop() { printf '{"session_id":"%s","cwd":"%s","stop_hook_active":false}' "$1" "$m"; }
sleep 0.05; expect 0 post-edit-mark.sh "$(edit s2 "$w/src/a.bad")"
expect 2 stop-check-ran.sh "$(main_stop s2)"                   # the other tree's edit
out=$(main_stop s2 | bash "$hooks/stop-check-ran.sh" 2>&1)
grep -qF "$w" <<<"$out" || { echo "FAIL stop-check-ran.sh does not name the worktree: '$out'"; failed=1; }
expect 0 stop-check-ran.sh "$(main_stop s3)"                   # another session's edit there
sleep 0.05; (cd "$w" && bash scripts/check)
expect 0 stop-check-ran.sh "$(main_stop s2)"                   # checked in the worktree
git -C "$m" worktree add -q -b feat/z "$tmp/wt-gone"
sleep 0.05; expect 0 post-edit-mark.sh "$(edit s2 "$tmp/wt-gone/scripts/check")"
expect 2 stop-check-ran.sh "$(main_stop s2)"
rm -rf "$tmp/wt-gone"
expect 0 stop-check-ran.sh "$(main_stop s2)"                   # its folder is gone
plugin_version=$(node -p 'require(process.argv[1]).version' "$hooks/../.claude-plugin/plugin.json")
printf '%s\n' "$plugin_version" > "$m/.claude/yotamake/version"
printf '0.1.0\n' > "$w/.claude/yotamake/version"
out=$(wt_call s1 | bash "$hooks/session-upgrades.sh" 2>&1)
grep -qF "harness is 0.1.0" <<<"$out" ||
    { echo "FAIL session-upgrades.sh does not read the worktree's version: '$out'"; failed=1; }
out=$(cd "$w/sub" && bash "$scx" 2>&1)
grep -qF "Worktree of $m;" <<<"$out" && grep -qxF "  $m/.scratchpad/2026-02-02-e: next is S1 — Shared" <<<"$out" ||
    { echo "FAIL session-context.sh from a worktree: '$out'"; failed=1; }
out=$(cd "$m" && bash "$scx" 2>&1)
grep -qF "Worktree of" <<<"$out" &&
    { echo "FAIL session-context.sh calls the main worktree a worktree: '$out'"; failed=1; }
unset CLAUDE_PROJECT_DIR

# --- hooks.json registers each hook for every tool it covers --------------------
node -e '
const h = require(process.argv[1]).hooks;
const has = (ev, hook, tool) => (h[ev] || []).some((e) =>
    (e.matcher === undefined || new RegExp("^(" + e.matcher + ")$").test(tool)) &&
    e.hooks.some((k) => k.command.includes(hook)));
const want = [["PreToolUse", "pre-edit-protect.sh", "Read"], ["PreToolUse", "record-event.sh\" review", "Skill"],
    ["UserPromptExpansion", "record-event.sh\" review"], ["UserPromptSubmit", "record-event.sh\" prompt"],
    ["SubagentStart", "record-event.sh\" run"], ["SubagentStop", "record-event.sh\" run"],
    ["PostToolUse", "record-event.sh\" run", "TaskStop"], ["Stop", "stop-check-ran.sh"]];
for (const t of ["Edit", "Write", "MultiEdit", "NotebookEdit"]) {
    for (const k of ["pre-edit-protect.sh", "pre-edit-main-branch.sh"]) want.push(["PreToolUse", k, t]);
    for (const k of ["post-edit-check.sh", "post-edit-mark.sh"]) want.push(["PostToolUse", k, t]);
}
const miss = want.filter((w) => !has(...w));
if (has("SubagentStop", "stop-check-ran.sh")) { console.log("FAIL hooks.json: stop-check-ran.sh runs for a subagent"); process.exit(1); }
for (const m of miss) console.log("FAIL hooks.json: " + m[1] + " not registered for " + m[2]);
process.exit(miss.length ? 1 : 0);' "$hooks/hooks.json" || failed=1

# --- Every hook lets the edit through when it cannot read the tool call ---------
for hook in pre-edit-protect.sh pre-edit-main-branch.sh pre-bash-git.sh post-edit-check.sh post-edit-mark.sh stop-check-ran.sh \
    "record-event.sh review" "record-event.sh prompt" "record-event.sh run"; do  # steps.mjs: above
    echo 'not json' | bash "$hooks"/$hook >/dev/null 2>&1 ||
        { echo "FAIL $hook: unreadable input should exit 0"; failed=1; }
done

exit $failed
