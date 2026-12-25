# Shared by the plugin's hooks, which source it from their own directory.

# hook_field <key>...: print the first non-empty of the given keys from the hook input on
# stdin, or nothing when none is set or the JSON cannot be read. A key may be a dotted path
# (tool_input.file_path).
hook_field() {
    node -e '
let d = {};
try { d = JSON.parse(require("fs").readFileSync(0, "utf8")) || {}; } catch {}
for (const k of process.argv.slice(1)) {
    const v = k.split(".").reduce((o, p) => (o && typeof o === "object" ? o[p] : undefined), d);
    if (v !== undefined && v !== null && v !== "") { process.stdout.write(String(v)); break; }
}
' "$@" 2>/dev/null
}

# tool_file_path: print the path the tool call on stdin edits (its file_path or
# notebook_path), or nothing when there is none or the JSON cannot be read.
tool_file_path() { hook_field tool_input.file_path tool_input.notebook_path; }

# repo_path_of <path>: print the repository's top level and the path from it, one per line.
# The file and its directories need not exist yet; it starts from the nearest existing
# directory. Fails when the path is not in a git repository.
repo_path_of() {
    local dir rest=${1##*/} out prefix=""
    dir=$(dirname "$1")
    while [[ ! -d "$dir" && "$dir" != / && "$dir" != . ]]; do
        rest="${dir##*/}/$rest"
        dir=$(dirname "$dir")
    done
    [[ -d "$dir" ]] || return 1
    out=$(git -C "$dir" rev-parse --show-toplevel --show-prefix 2>/dev/null) || return 1
    [[ "$out" == *$'\n'* ]] && prefix=${out#*$'\n'}
    printf '%s\n%s%s\n' "${out%%$'\n'*}" "$prefix" "$rest"
}

# hook_root <hook input>: print the project directory the hook runs for: the top level of
# the first set of the input's cwd, CLAUDE_PROJECT_DIR and the current directory, or that
# directory itself when it is not in a git repository. The input's cwd comes first because
# it follows EnterWorktree and CLAUDE_PROJECT_DIR does not (ADR-0005). Hooks that edit a
# file use that file's repository first (repo_path_of), and this only as the fallback.
hook_root() {
    local d
    d=$(hook_field cwd <<<"$1")
    d=${d:-${CLAUDE_PROJECT_DIR:-$PWD}}
    git -C "$d" rev-parse --show-toplevel 2>/dev/null || printf '%s' "$d"
}

# gate_file <repo root> <name>: print the absolute path of <name> in the repository's git
# directory (per worktree). The gate files:
#   yotamake-check-passed  touched by the project's scripts/check when it passes
#   yotamake-events        the step evaluator's events log (steps.mjs, ADR-0015)
#   yotamake-autopilot     the autopilot run and its owner (run-file.mjs, ADR-0021)
gate_file() {
    local p
    p=$(git -C "$1" rev-parse --git-path "$2" 2>/dev/null) || return 1
    [[ "$p" == /* ]] || p="$1/$p"
    printf '%s' "$p"
}

# uses_gate_stamp <repo root>: true when the repository's scripts/check writes the stamp.
# Older installs do not, and then the gate hooks stay out of the way.
uses_gate_stamp() { grep -qs 'yotamake-check-passed' "$1/scripts/check"; }

# read_fact <repo root> <key>: print each value of <key> in the repository's
# .claude/yotamake/project.conf (ADR-0008), one per line, and succeed; fail when the file or
# the key is missing. A line is "key value"; "#" starts a comment; a line with any other
# number of words is skipped. session-context.sh, scripts/check and model-run.sh read
# facts with the same awk, since they run without the plugin.
read_fact() {
    awk -v k="$2" '{ sub(/#.*/, "") } $1 == k && NF == 2 { print $2; n++ } END { exit !n }' \
        "$1/.claude/yotamake/project.conf" 2>/dev/null
}

# guarded_main_branch <repo root>: print the main branch the repository is on, and succeed;
# fail (printing nothing) when it is on another branch, has no commits yet, or works on main
# on purpose (an empty file at .claude/yotamake/allow-edits-on-main). The main branch is
# project.conf's main-branch, else CLAUDE.md's "- **Main branch:** `<name>`" line; without
# either, both main and master count. A detached HEAD counts when it sits at a main
# branch's tip.
guarded_main_branch() {
    local main m branch head
    [[ -f "$1/.claude/yotamake/allow-edits-on-main" ]] && return 1
    git -C "$1" rev-parse --verify -q HEAD >/dev/null || return 1
    main=$(read_fact "$1" main-branch) && main=${main%%$'\n'*}
    [[ -n "$main" ]] ||
        main=$(sed -n 's/^[-*][[:space:]]*\*\*Main branch:\*\*[[:space:]]*`\([^`]*\)`.*/\1/p' "$1/CLAUDE.md" 2>/dev/null | head -n1)
    if branch=$(git -C "$1" symbolic-ref --short -q HEAD); then
        for m in ${main:-main master}; do
            [[ "$branch" == "$m" ]] && { printf '%s' "$m"; return 0; }
        done
    else
        head=$(git -C "$1" rev-parse HEAD)
        for m in ${main:-main master}; do
            [[ "$(git -C "$1" rev-parse -q --verify "refs/heads/$m")" == "$head" ]] &&
                { printf '%s (detached HEAD at its tip)' "$m"; return 0; }
        done
    fi
    return 1
}

# main_branch_blocks <edit|commit> <repo root> <hook input>: print the main branch when it blocks
# the action, and succeed. It does not when Claude is making a small change without the harness
# (ADR-0023). When steps.mjs cannot tell, it blocks. Needs $here, the hooks' directory.
main_branch_blocks() {
    local on
    on=$(guarded_main_branch "$2") || return 1
    [[ -z "$(node "$here/steps.mjs" without-harness "$1" --tree "$2" <<<"$3" 2>/dev/null)" ]] || return 1
    printf '%s' "$on"
}

# MAIN_OPT_OUT: the sentence both main-branch hooks end their message with.
MAIN_OPT_OUT="If this repository works on main on purpose, the user can create .claude/yotamake/allow-edits-on-main."
