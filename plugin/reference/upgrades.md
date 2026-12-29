# Upgrades

Changes a plugin version makes to the files each repository owns (`CLAUDE.md`,
`scripts/check`). The installer never overwrites those, so a repository set up with an older
version does not get them on its own. The sessions read this file at their start
(`simple-session`, "Harness upgrades") and offer to apply what is missing.

`.claude/yotamake/version` in the repository holds the version its harness files were last
installed or upgraded to. The installer writes it. A repository without it was set up before
0.11.0.

Each entry has:

- **Check:** how to tell it is already applied. An entry whose check passes is skipped,
  whatever the version file says.
- **Apply:** what to do. Propose the filled-in lines from the repository, as
  `/yotamake:setup` does, and get the user's confirmation before writing a rule the sessions
  stop on.

Newest first; apply pending entries oldest first. Add an entry whenever a version changes a
project-owned template file.

## 0.55.0 — Claude merges a pull request on the user's yes

Until now the user did the merge. Each merge still needs a yes of its own.

- **Check:** the `Autonomy`, `Integration` and `Pull request review` lines in `CLAUDE.md` do not say that
  the user merges, or the `Integration` line says "the user does the merge on GitHub, not Claude".
- **Apply:** tell the user what changes, and ask whether they want it. If so, on the `Autonomy` line
  put "Each merge needs a yes of its own; Claude then does it." in place of "The user merges.", and
  change the other two lines the same way. If they would rather merge themselves, write on the
  `Integration` line "the user does the merge on GitHub, not Claude"; the skills follow that line.

## 0.55.0 — Migration tools that create the file; examples for three languages

The other template changes are comments: example commands for TypeScript, Python and Java in
`scripts/check` and `.github/workflows/check.yml`, and a Java linter in
`.claude/yotamake/post-edit-checks.conf`. A project whose own commands are filled in needs none of
them. The header of `scripts/check` now also says that the file started from the Yotamake template;
an older copy can stay as it is.

- **Check:** `CLAUDE.md` has no **Migrations** section, or that section has a `**Create with:**`
  line with a command in it, or no tool creates the project's migration files.
- **Apply:** add a `**Create with:**` line after `Filename pattern`, from the plugin's
  `template/CLAUDE.md`, with the command that creates a migration and leaves every database alone.
  Confirm the command with the user. Check too that `Filename pattern` is the one the
  existing migrations follow.

## 0.54.0 — Design decision records and a design document

Yotamake now knows two kinds of decision record: an ADR for the system's structure, and a DDR (design
decision record) for a choice within it.

- **Check:** the intro of **Architecture** in `CLAUDE.md` does not say "accepted ADR". Where
  `docs/README.md` exists, it names `reference/design.md`. Where `docs/decisions/README.md` exists,
  it has a "Which kind" section, or says "This project keeps one kind of decision record".
- **Apply:** tell the user what changes, and that their ADRs stay as they are, and ask whether they
  want the second kind. **Leave every existing ADR alone:** do not move, renumber, rename or edit one,
  and do not offer to, also when it holds a design choice. Copy each piece from the plugin's
  `template/`, in the project's own words where it has reworded the text around it:
  - In `CLAUDE.md`, **Architecture**: "an accepted decision" in place of "an accepted ADR" in the
    intro and, where there is a `Decisions` line, the template's line. In the **Docs** line, if there
    is one: "decision records" in place of "ADRs".
  - In `docs/README.md`: the paragraph that starts "The design as a whole", the text under
    "Decisions", and the "Decide the kind" step of "Adding a document". Elsewhere on the page, "ADR"
    becomes "decision record" where it means any decision. The same goes for the intro of
    `docs/backlog.md`.
  - In `docs/decisions/README.md`, for a project with ADRs: they stay in `docs/decisions/`, new ones go
    on in the same folder and number series, and only DDRs get a folder, `docs/decisions/ddr/`, numbered
    from 0001. Take the template's title, its text from there down to and including "Requirements go
    elsewhere", and its "Status legend" and "Supersede or amend" sections. In the "Which kind" table, write "in this folder" for the ADR, not
    `adr/`. Take its "Template" section as it is. Keep the ADR index with its rows as it is, under the
    heading "Architecture decisions (ADR)", and add the template's "Design decisions (DDR)" section
    after it. If the bar was the project's own, show the user the difference and ask before you
    replace it.
  - A project with no ADR yet can take the template's whole `docs/decisions/README.md`, with a folder
    for each kind.
  - Do not create the `ddr/` folder: the first DDR does. Do not create `docs/reference/design.md`
    either. Tell the user that they can ask for one, and that `write-doc` has its template.
  - If the user does not want DDRs, change only `CLAUDE.md` and `docs/README.md`, leave DDRs out of both,
    and add "This project keeps one kind of decision record, the ADR." to `docs/decisions/README.md`.
    `write-doc` then writes only ADRs.

## 0.53.1 — A harness decision number out of a comment

- **Check:** the comment at the top of `.claude/yotamake/project.conf` does not say
  `(ADR-0008)`. A missing file passes.
- **Apply:** in that comment, delete ` (ADR-0008)`. It names a decision of the harness itself,
  not of this project, and its number has changed. Nothing reads it.

## 0.51.0 — Small changes without the harness

- **Check:** `CLAUDE.md`, **How to work here**, mentions `without-harness`.
- **Apply:** tell the user what the option does: for a small change, Claude skips the session, says
  so in one line, and still runs `scripts/check`, so no one reviews it. If they want it, copy the
  paragraph "The one exception is a small change" from the plugin's `template/CLAUDE.md`, and take
  "however small" out of the first sentence. In **Branching and releases**, copy the exception on
  the `Main branch` line. If they do not, add "The `without-harness` skill is used
  only when the user asks for it." instead, which also passes the check.

## 0.50.0 — Spend cap for the pull request review; the evaluator; Autonomy

Three parts, each with its own check.

- **Check (cap):** `.claude/yotamake/project.conf` mentions `pr-review-budget`, and so does the
  `Pull request review` line in `CLAUDE.md`, **Branching and releases**.
- **Apply (cap):** add the template's `pr-review-budget` comment lines to `project.conf`, and the
  template's sentence on the cap to the `CLAUDE.md` line, keeping the project's own value. Tell
  the user that each of the review's two model runs now stops at $15, and fails, when no other
  cap is named. If they want another, write it on the `CLAUDE.md` line ("at most `$20` a run")
  and in `project.conf` (`pr-review-budget 20`).
- **Check (evaluator):** `CLAUDE.md`, **Branching and releases**, has a line starting
  `**Evaluator:**`, and `project.conf` has an `evaluator-model` line.
- **Apply (evaluator):** add that line from the plugin's `template/CLAUDE.md` after the
  `Pull request review` line, with `none`, and add `evaluator-model none` to `project.conf`,
  with the template's comment lines for the three `evaluator-` keys. Leave it at `none` unless
  the user asks for it: each run costs money, up to $5 when no other cap is named, and runs the
  project's code. With a model named, `CLAUDE.md` says for example `<model-id>, high`, and
  `project.conf` has `evaluator-model` and `evaluator-effort` to match.
- **Check (autonomy):** `CLAUDE.md`, **Branching and releases**, has a line starting
  `**Autonomy:**`, and `project.conf` has an `autonomy` line.
- **Apply (autonomy):** add that line from the plugin's `template/CLAUDE.md` before the
  `Pull request review` line, with `ask`, which changes nothing, and add `autonomy ask` to
  `project.conf` with the template's comment lines. In **Conventions**, copy the sentence on
  `push-guard.sh` into "Stop points are enforced". In **How to work here**, copy what the
  template says about `Autonomy`, in the first paragraph and in the last numbered step. Set `pr` in both only when the user asks for it
  and **Integration** says to open a pull request; then run the installer again.

## 0.48.0 — Requirements apart from decisions; `--no-verify` is the user's to run

- **Check:** in `CLAUDE.md`, the intro of **Architecture** says "or a listed requirement", and
  **Checks** does not say Claude uses `--no-verify` when the user asks. Where
  `docs/README.md` exists, its "When two documents disagree" section says requirements sit
  outside the order, and `docs/decisions/README.md` has a "Requirements go elsewhere"
  paragraph.
- **Apply:** copy each piece from the plugin's `template/`, in the project's own words where
  it has reworded the text around it:
  - In `CLAUDE.md`, **Architecture**: the intro's "break a **Constraint** or a listed requirement",
    and, where there is a `Decisions` line, its last sentence. In **Checks**: the sentence that
    says Claude never uses `--no-verify`, even when asked. The plugin's hook already refuses it.
  - In `docs/README.md`: the paragraph "Requirements sit outside that order", the exception in
    the intro of "Reference", and the "What must stay true" sentence in "Adding a document".
  - In `docs/decisions/README.md`: the "Requirements go elsewhere" paragraph.
  - If the project already keeps its requirements somewhere else, ask whether to move them to
    where the skills look: `docs/reference/requirements.md` where `docs/README.md` exists, else a
    `## Requirements` list in `CLAUDE.md`.
  - Do not create `docs/reference/requirements.md`: the project's first requirement does
    (`write-doc`, "Write it"). Do not edit existing ADRs, and do not offer to: they stay as
    they are.
  - Tell the user that a session now stops when a change would break a requirement, and that
    only their yes adds, changes or drops one.

## 0.43.0 — Pull request review line

- **Check:** `CLAUDE.md`, **Branching and releases**, has a line starting
  `**Pull request review:**`, and `.claude/yotamake/project.conf` has a
  `pr-review-model` line.
- **Apply:** add that line from the plugin's `template/CLAUDE.md` after the `Integration`
  line, with `none`, and add `pr-review-model none` to `project.conf`, with the
  template's comment lines for both keys. Propose a model and an effort only when the
  project works through pull requests, and ask the user first: each review costs money.
  Then the `CLAUDE.md` line names both (for example `<model-id>, high`), and
  `project.conf` has `pr-review-model` and `pr-review-effort` to match. Tell the user
  that `simple-session` reads it: with a model named, a session that opens a pull request
  runs `.claude/yotamake/pr-review.sh` (the installer adds it), answers the review, and
  waits for the user to merge.

## 0.42.0 — Commits no longer prompt

- **Check:** the `allow` list in `.claude/settings.json` has `Bash(git commit:*)` and its
  `ask` list does not, and the "Stop points are enforced" paragraph in `CLAUDE.md`,
  Conventions, does not list `git commit` among the `ask` rules.
- **Apply:** re-run the plugin's `install.sh` on the repository. It moves
  `Bash(git commit:*)` from `ask` to `allow`. In `CLAUDE.md`, replace the "Stop points are
  enforced" paragraph with the template's, which says `git commit` is allowed and gated by
  the skill and the commit gate. If the user wants the commit prompt kept, put
  `Bash(git commit:*)` under `ask` in `.claude/settings.local.json` instead, and leave the
  paragraph saying so.

## 0.41.0 — Docs linter anchors and inventory blocks; what an overview owns; ADR index by status

- **Check:** `node scripts/docs/lint-docs.mjs` passes, the linter line under "Adding a
  document" in `docs/README.md` names broken anchors, and `docs/README.md` has a paragraph
  starting "An overview". Where `docs/decisions/README.md` exists, it has a "Supersede or
  amend" section and its index has "In force" and "Superseded and withdrawn" tables.
- **Apply:**
  - The refreshed linter fails a link whose `#fragment` names no heading in its target
    (`broken-anchor`). For each finding, point the link at the heading's anchor as it is
    now, or drop the fragment. When there are many, ask the user whether to run
    `node scripts/docs/lint-docs.mjs --update-baseline` once to record them as debt.
  - In `docs/README.md`, "Adding a document", make the linter line's list read "a broken link or anchor, a stale
    records index, an inventory block that does not match the disk, or a document in
    `docs/` that nothing links to", as in the plugin's `template/docs/README.md`.
  - In `docs/README.md`, after the paragraph that ends "a bug in the docs", add the
    template's paragraph on overviews: an overview owns what exists and how the parts fit,
    never how a part works. If its Owns table makes an overview own detailed subjects, tell
    the user; moving that detail out is its own docs-only branch.
  - In `docs/decisions/README.md`, replace the "Status legend" section with the template's
    "Status legend" (it adds **Withdrawn**) and "Supersede or amend" sections. Split the
    index into the two tables of the template's ADR index: Accepted and Proposed rows under "In force",
    Superseded and Withdrawn rows under "Superseded and withdrawn". Keep each row as it is.
    If a row's status differs from its ADR's Status line, tell the user rather than change
    the ADR. Copy the template's "When a record is superseded or withdrawn" sentence into
    "Template".

## 0.38.0 — Session size line and session definition

- **Check:** `CLAUDE.md`, **Branching and releases**, has a line starting
  `**Session size:**`; "How to work here" no longer says "will not fit one branch and one
  context"; and **Conventions** no longer says "Work that spans several contexts".
- **Apply:**
  - Add that line from the plugin's `template/CLAUDE.md`, before the `Version bump` line or at
    the end of the section. Propose the template's default, and ask whether the project's
    reviews call for another limit.
  - In "How to work here", replace "If the change will not fit one branch and one context"
    with the template's pointer to `simple-session`, "Check the size".
  - In **Conventions**, replace "**Work that spans several contexts**" with "**Work too big
    for one session**".

## 0.35.0 — Hooks read the main branch and doc paths from project.conf

- **Check:** `.claude/yotamake/project.conf` exists, its `main-branch` line names the branch
  of the `Main branch` line in `CLAUDE.md`, and `main_branches()` in `scripts/check` reads
  `project.conf` (or `scripts/check` has no `main_branches()`).
- **Apply:** copy the plugin's `template/.claude/yotamake/project.conf` into
  `.claude/yotamake/`. Set `main-branch` to the `Main branch` name in `CLAUDE.md`, and the
  `docs` lines to the paths its `Docs-only` line names (one glob per line; a glob with no `/`
  matches only root files; a `!` line is an exception). In `scripts/check`, make
  `main_branches()` read the conf before `CLAUDE.md`: put these lines in place of its `m=$(sed
  …)` line, keeping that line as the fallback:

  ```bash
  m=$(awk '{ sub(/#.*/, "") } $1 == "main-branch" && NF == 2 { print $2; exit }' .claude/yotamake/project.conf 2>/dev/null)
  [[ -n "$m" ]] ||
      m=$(sed -n 's/^[-*][[:space:]]*\*\*Main branch:\*\*[[:space:]]*`\([^`]*\)`.*/\1/p' CLAUDE.md 2>/dev/null | head -n1)
  ```

  In `CLAUDE.md`, end the `Main branch` line with "Hooks read the name from `main-branch` in
  `.claude/yotamake/project.conf`; change both together." in place of "it reads the name
  from this line", and tell the user that a change to the `Main branch` or `Docs-only` line
  now needs the same change in `project.conf` (`/yotamake:doctor` checks they agree).

## 0.35.0 — An empty gate writes no pass stamp

- **Check:** `scripts/check` writes `yotamake-check-passed` only when at least one check ran
  (the block below), or does not contain `yotamake-check-passed` at all.
- **Apply:** replace the stamp lines at the end of `scripts/check`, just before its final
  `exit $failed`, with these (and drop the old `no checks configured` note line):

  ```bash
  # A passing run outside the pre-commit hook leaves a stamp in the git directory. The
  # plugin's Stop hook reads it: Claude may not end a turn with code edited after the last
  # pass. A run in which no check ran leaves none. Keep these lines when you edit the file.
  if [[ $ran -eq 0 && "$mode" != --staged ]]; then
      echo "note: no check ran for this change, so no pass stamp was written. If scripts/check has no checks yet, add them (/yotamake:setup finds them)." >&2
  elif [[ $ran -gt 0 && $failed -eq 0 && "$mode" != --staged ]]; then
      touch "$(git rev-parse --git-path yotamake-check-passed)"
  fi
  ```

  If the script has no `ran` counter, add `ran=0` beside `failed=0` and `ran=$((ran + 1))`
  as the first line of `run()`. If it names its variables differently, use its names. Tell
  the user that a run with no checks now leaves the `Stop` hook unsatisfied, so a session
  that edits code says the gate is empty instead of counting it as checked.

## 0.34.1 — Protected paths are not read either

- **Check:** the first comment line of `.claude/yotamake/protected-paths.conf` says "read or
  edit". A missing file, or one whose comments the project has rewritten, passes.
- **Apply:** in that comment, change "Files Claude may not edit" to "Files Claude may not
  read or edit", and "pre-edit-protect.sh hook." to "pre-edit-protect.sh hook, on Edit,
  Write and Read." The hook reads the list on Read from this version on, whatever the
  comment says; take out a line whose file Claude needs to read.

## 0.32.0 — Domain language line

- **Check:** the Architecture section of `CLAUDE.md` has a `**Domain language:**` line.
- **Apply:** add a `**Domain language:**` line after Constraints, filled in as "Where the
  glossary lives" in `domain-language.md` (this folder) says. In the section's comment,
  change "FILL IN each line. Keep the six labels" to "FILL IN each line but Domain language.
  Keep the labels".

## 0.29.0 — ADRs may be amended

- **Check:** `CLAUDE.md`'s **Docs** line says "only superseded or amended", and the
  **Decisions** row of the first table in `docs/README.md` mentions a dated amendment. A
  missing file, or a `CLAUDE.md` with no **Docs** line (a lite install), passes.
- **Apply:** in `CLAUDE.md`, change "(ADRs — never edited, only superseded)" to "(ADRs —
  never edited, only superseded or amended)". In `docs/README.md`, change the **Decisions**
  row's update rule to "Never edited — superseded by a later ADR, or given a dated amendment".
  Where the project has reworded either line, make the same change in its words.

## 0.29.0 — ADR template moves into write-doc

- **Check:** the `## Template` section of `docs/decisions/README.md` names `write-doc`'s
  `templates/decision.md`, or the repository has no `docs/decisions/README.md` (a lite
  install).
- **Apply:** replace everything from the `## Template` heading to the end of
  `docs/decisions/README.md` with the same part of the plugin's
  `template/docs/decisions/README.md`. Keep the index and anything above that heading. If
  there is no `## Template` heading, or the project changed its template, show the user the
  difference and ask before replacing it. Do not edit existing ADRs. Tell the user the ADR
  template now lives in the `write-doc` skill, so later changes to it arrive with plugin
  updates.

## 0.24.0 — Test-first line

- **Check:** `CLAUDE.md`, **Checks**, has a line starting `**Test-first:**`.
- **Apply:** add that line from the plugin's `template/CLAUDE.md` at the end of the section.
  Ask the user whether a change in behaviour should start with a failing test, and write
  `yes` or `no` (the default). Tell the user that `simple-session` and `spec` read it.

## 0.22.0 — Worktree setup line

- **Check:** `CLAUDE.md`, **Branching and releases**, has a line starting
  `**Worktree setup:**`.
- **Apply:** add that line from the plugin's `template/CLAUDE.md` before the
  `Release branch / tags` line, or at the end of the section if it has none, and propose its
  value as `/yotamake:setup` does. Tell the user that parallel sessions in worktrees
  (`multi-session`, "Running sessions in parallel") read it.

## 0.20.1 — CLAUDE.md says what to do without the plugin

- **Check:** `CLAUDE.md`, "How to work here", has a paragraph starting
  `**If the plugin is not loaded**`.
- **Apply:** copy that paragraph, its list and the short paragraph after it from the plugin's
  `template/CLAUDE.md` to the end of "How to work here". If the repository has no
  `scripts/check`, name its check commands instead. Tell the user that a session without the
  plugin now has steps to follow.

## 0.17.0 — SessionStart hook tells Claude where it is

- **Check:** `.claude/settings.json` has a `SessionStart` hook whose command names
  `session-context.sh`, or `.claude/yotamake/session-context.sh` is listed in
  `.claude/yotamake/skip`.
- **Apply:** re-run the plugin's `install.sh` against the repository root. It installs
  `.claude/yotamake/session-context.sh` and merges its `SessionStart` entry into
  `.claude/settings.json`, keeping the repository's own hooks. Tell the user that each
  session now starts with a few lines in Claude's context: the branch and whether it is the
  main branch, any active multi-session effort and its next session, and the session rule
  (ADR-0004, amendment). The person does not see them. To opt out, list the script in
  `.claude/yotamake/skip` and delete it.

## 0.16.0 — SessionStart hook sets core.hooksPath

- **Check:** `.claude/settings.json` has a `SessionStart` hook whose command names
  `set-hooks-path.sh`, or `.claude/yotamake/set-hooks-path.sh` is listed in
  `.claude/yotamake/skip`.
- **Apply:** re-run the plugin's `install.sh` against the repository root. It installs
  `.claude/yotamake/set-hooks-path.sh` and merges the `SessionStart` entry into
  `.claude/settings.json`, keeping the repository's own hooks. Tell the user that, from now
  on, a clone without `core.hooksPath` gets it set to `.githooks` at the first Claude Code
  session, unless another hook tool is in use, and that the person sees one line when it
  happens (ADR-0004). To opt out, list the script in `.claude/yotamake/skip` and delete it.

## 0.15.0 — scripts/check stamps a passing run

- **Check:** `scripts/check` contains `yotamake-check-passed`, or the repository chose to go
  without the `Stop` hook on purpose.
- **Apply:** add these lines to `scripts/check`, just before its final `exit $failed`, as in
  the plugin's `template/scripts/check`:

  ```bash
  # A passing run outside the pre-commit hook leaves a stamp in the git directory. The
  # plugin's Stop hook reads it: Claude may not end a turn with code edited after the last
  # pass. Keep this line when you edit the file.
  [[ $failed -eq 0 && "$mode" != --staged ]] && touch "$(git rev-parse --git-path yotamake-check-passed)"
  ```

  If the script names its mode or failure variables differently, use its names. Tell the
  user that, from now on, Claude cannot end a turn with code edited since the last passing
  run (`README.md` explains the hook).

## 0.14.0 — Switching branches without a prompt

- **Check:** the `allow` list in `.claude/settings.json` has `Bash(git switch:*)`, and the
  `ask` list has `Bash(git switch -f:*)`, `Bash(git switch --force:*)`,
  `Bash(git switch --discard-changes:*)`, `Bash(git switch -C:*)` and
  `Bash(git switch --force-create:*)`, or the repository chose otherwise on purpose.
- **Apply:** re-run the plugin's `install.sh` on the repository. It merges the new rules into
  `.claude/settings.json` and keeps everything else. An old `Bash(git switch -c:*)` rule
  can stay; `Bash(git switch:*)` covers it.

## 0.13.0 — Session steps allowed without a prompt

- **Check:** the `allow` list in `.claude/settings.json` has `Bash(git checkout -b:*)`,
  `Bash(git switch -c:*)`, `Bash(git add:*)` and `Bash(git pull --ff-only:*)`, or the
  repository has put them under `ask` or `deny` on purpose.
- **Apply:** re-run the plugin's `install.sh` on the repository. It merges the four rules
  into `.claude/settings.json` and keeps everything else. The `ask` rules are unchanged.

## 0.12.0 — Docs-only line

- **Check:** the Branching and releases section of `CLAUDE.md` has a `**Docs-only:**` line.
- **Apply:** add a `**Docs-only:**` line to Branching and releases, after `Integration`,
  from the plugin's `template/CLAUDE.md`. Before 0.12.0 any Markdown, `CLAUDE.md` included,
  counted as docs. If other Markdown is docs (a `guides/` folder, say), name its paths in the
  line. Tell the user that `CLAUDE.md`, and any Markdown that holds prompts, skills or
  templates, now gets design and review.

## 0.11.3 — Paths from the project root in protected-paths.conf

- **Check:** the comment at the top of `.claude/yotamake/protected-paths.conf` says a glob
  with a `/` is also matched against the path from the project root, or the repository has
  no such file.
- **Apply:** replace the first comment paragraph with the one in the plugin's
  `template/.claude/yotamake/protected-paths.conf`. Then look for a glob in the list that
  holds a `/` but starts with neither `/` nor `*`: before 0.11.3 it never matched anything,
  so tell the user it now protects those files.

## 0.11.0 — Style line

- **Check:** the Architecture section of `CLAUDE.md` has a `**Style:**` line.
- **Apply:** add a `**Style:**` line first in the Architecture list, naming the style or
  styles the code follows and where, from the "Signs in code" entries in
  `architecture-styles.md` (this folder). In the section's intro, change "that **Patterns**
  does not list" to "that **Style** or **Patterns** does not list"; in its comment, "five
  labels" to "six labels". Then use the style's catalogue entry to suggest Boundaries and
  Patterns rules the code keeps but the lines leave out.

## 0.10.0 — Constraints line

- **Check:** the Architecture section of `CLAUDE.md` has a `**Constraints:**` line.
- **Apply:** add a `**Constraints:**` line after Patterns: limits from outside the code that
  the repository states, such as the runtime version in `package.json` `engines`, the CI
  matrix, or the licence. In the intro, add "break a **Constraint**," after "cross a
  **Boundary**,".

## 0.9.0 — Architecture section and design gates

- **Check:** `CLAUDE.md` has an `## Architecture` section with `**Modules:**`,
  `**Boundaries:**`, `**Shared code:**` and `**Patterns:**` lines; `scripts/check` has a
  "Design gates" comment or a boundary or duplicate-code `run` line.
- **Apply:** add the `## Architecture` section from the plugin's `template/CLAUDE.md`, after
  Conventions, with every line the repository's version lacks, and fill each line in as
  `/yotamake:setup` does. Add "Architecture" to the list of section names in the comment at
  the top of `CLAUDE.md`. Add the "Design gates" comment block from `template/scripts/check`
  before the docs lines, and a `run` line for any boundary or duplicate-code tool the
  repository already has.
