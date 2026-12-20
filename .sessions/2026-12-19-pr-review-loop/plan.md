# Plan

6 sessions after S0. Clear context between them (marked ✂). Each session is one set of
commits on the assigned branch, sized by `simple-session`, "Check the size".
Order: the decision first (ADR), then the workflow so the spike has something to run, then
the spike, because its answers shape the skill text, then the skills, and docs last so they
describe the final state.

Status values: `todo`, `in progress`, `done`, `skipped`.

## Design

- **Style:** unchanged in kind: Markdown skills hold the method, the template holds
  per-repository files. One new kind of part: a template workflow that runs a model in CI.
  ADR-0014 (S1) records it, and CLAUDE.md's Style line gains a clause for it (S6).
- **Modules touched:**
  - `plugin/template/`: a new project-owned `.github/workflows/review.yml`; one new fact
    line in `CLAUDE.md`.
  - `plugin/install.sh`: one next-step message for the workflow's secret.
  - `plugin/reference/`: `integrate.md` (pull request path), a new `pr-review.md` (the
    author's side of the loop), `findings-not-acted-on.md`, `autopilot.md`, `upgrades.md`.
  - `plugin/skills/`: `simple-session` and `multi-session` (pointers and wording), `setup`
    and `doctor` (name the new file).
  - `plugin/hooks/pre-bash-git.sh`: the refusal message names the new trailer reason. No
    gate logic changes (F9).
  - `scripts/`: one case each in `test-install.sh` and `test-hooks.sh`.
  - `docs/`, `README.md`, `site/`, this repository's `CLAUDE.md` and `.claude/yotamake/skip`.
- **Reused:** the handling of `check.yml` (copied once, skip file, next-step message, F12);
  the upgrade-entry mechanism (F13); the `Review-skipped:` trailer (F9); "Findings not acted
  on" (F5); the pull request path in `integrate.md` and its "GitHub tools the environment
  provides" wording (F1).
- **New:**
  - `review.yml`: nothing existing reviews a pull request.
  - `plugin/reference/pr-review.md`: the loop is read only by sessions that open a pull
    request with the loop on, so it stays out of `integrate.md`, which every session reads.
  - A `CLAUDE.md` fact that turns the loop on (D4): skills may read project facts only
    from named sections, and `Integration` cannot carry it, since an assigned branch uses
    the pull request path whatever that line says.
  - Trailer reason `pr-review` (D5): the two existing reasons do not fit.
- **Boundaries and constraints at risk:**
  - *The plugin stays generic.* The model, effort and secret name sit in the project-owned
    workflow, not in a skill. The skill text names no vendor tool for watching a pull
    request; it says "if the environment can deliver pull request events".
  - *Needs only bash, git and Node.* The workflow uses a GitHub Action, but only in CI and
    only when the secret is set; nothing local depends on it. ADR-0014 states this.
  - *ADR-0013.* `git push` stays under `ask`; the session does not push or post through
    another command to avoid the prompt, and never merges.
  - *Project-owned files are never overwritten.* `review.yml` is copied once.
  - *ADR-0010.* No new gated action and no change to `steps.json`.

---

## S0 — Analysis and planning — `done`

## S1 — ADR-0014: the review loop — `done`

Branch: the assigned branch
Needs: none

1. Write `docs/decisions/0014-pr-review-loop.md` with the `write-doc` skill. It records:
   an opt-in workflow in CI runs the review; the model and effort are pinned in a
   project-owned file; the author session answers; at most two reviews; the user merges;
   fix commits carry `Review-skipped: pr-review` (this amends ADR-0010 item 7); the
   security rules. Keep flags and the trigger phrase out of it: they live in `review.yml`.
2. Update `docs/decisions/README.md` and add this session's rows to `docs.md`.
3. `scripts/check` and the review, then commit.

User involvement: none beyond approving S0.

✂ **Clear context.**

## S2 — The workflow template and the installer (F12–F16, F18; A1, A2) — `done`

Branch: the assigned branch
Needs: S1

Ask D2, D3 first.

1. Verify F12–F15 still hold (read `plugin/install.sh`, `.claude/yotamake/skip`,
   `README.md` "Each repository").
2. Write `plugin/template/.github/workflows/review.yml`: runs on `pull_request` (`opened`,
   `ready_for_review`) and on `issue_comment` with the trigger phrase; skips drafts, forks
   and a missing secret, ending green; read-only contents, write access to pull request
   comments; model and effort in one visible line; either secret accepted. For
   `issue_comment`, check the pull request is not from a fork before checkout.
3. `install.sh`: the next-step message for the secret. `test-install.sh`: one case (A1, A2).
4. `plugin/reference/upgrades.md`: the entry for the new file. `README.md`: the inventory
   line. `setup` and `doctor`: name the file. This repository's `.claude/yotamake/skip`:
   add `review.yml` (F14).
5. Update the docs that own what changed, read the site pages `scripts/check` names, and
   add this session's rows to `docs.md`.
6. `scripts/check` and the review, then commit and push.

User involvement: none.

✂ **Clear context.**

## S3 — The spike (F21–F24; A3, A4, A5) — `done` (split: S3a done, S3b below)

Branch: the assigned branch
Needs: S2

Ask D1 first. The user runs this: a session here cannot push a workflow file or set a secret.

1. Write the steps for the user: copy `review.yml` to the scratch repository's main
   branch, add the secret, open a test pull request with a planted bug.
2. With the user, check and write down in `log.md`:
   - the run log shows the model and `high` effort (F21);
   - `/code-review high --comment` works, or which form does (F22);
   - inline comments appear on the pull request;
   - no secret, and a draft, each end green with no review (A4);
   - the trigger comment from the user starts one more review; one from a Claude session's
     identity does or does not (F23); a comment without the phrase starts none (A5);
   - the time and cost of one review (F24).
3. Fix `review.yml` from the results. If a session's comment cannot start the final review,
   record that the user posts it, for S4.
4. `scripts/check` and the review, then commit and push.

User involvement: all of step 2. It costs money.

✂ **Clear context.**

## S3b — The live spike run (F21–F24; A3, A4, A5) — `todo`

Branch: the assigned branch
Needs: S3, and the user

Split from S3 on 2026-12-20 (D9): this session could not create the scratch repository
(HTTP 403) and holds no API key for the secret. The user runs `spike.md` steps 1–9; then
record the results in `log.md`, fix `review.yml` and, if they disagree with the fallbacks
S4 wrote, `pr-review.md`. Run before the effort's merge.

User involvement: all of it. It costs money.

✂ **Clear context.**

## S4 — The author's side of the loop (F1–F5, F8–F11, F17; A6–A10) — `todo`

Branch: the assigned branch
Needs: S3 (S3a). Where a spike result is still open, write the fallback (for F23: the
user posts `/final-review` if the session's comment starts no run).

Ask D4, D5 first.

1. Verify F1–F5 and F9 still hold (read `integrate.md`, `simple-session/SKILL.md`,
   `findings-not-acted-on.md`, `pre-bash-git.sh:201`).
2. Template `CLAUDE.md`: the fact that turns the loop on (D4), with its upgrades entry, the
   eval fixture's `CLAUDE.md`, `README.md`, and this repository's `CLAUDE.md` (set to off).
3. New `plugin/reference/pr-review.md`: how the review reaches the session (events the
   environment delivers, or the user says it is in); answer every finding; `scripts/check`;
   the fix commit and its trailer; push on yes; ask to merge or ask for one final review
   (A9's rule); after the merge, clean up (A10); what to do with no GitHub access.
4. `integrate.md`: with the loop on, go on to `pr-review.md` instead of finishing; fix
   F2's wording. `simple-session`: a short pointer after "On yes", and F4's rule.
   `findings-not-acted-on.md`: the reply on the thread (F5).
5. `pre-bash-git.sh`: the refusal message names `pr-review`. `test-hooks.sh`: one case (A8).
6. Update the docs that own what changed and add this session's rows to `docs.md`.
7. `scripts/check` and the review, then commit and push.
8. With the user, walk A6, A7, A9 and A10 once on the spike repository, using
   `claude --plugin-dir ./plugin`.

User involvement: step 8.

✂ **Clear context.**

## S5 — Multi-session and autopilot (F6, F7) — `todo`

Branch: the assigned branch
Needs: S4

1. Verify F6 and F7 still hold (read `autopilot.md`, `multi-session/SKILL.md`, its
   `templates/report.md` and `plan.md`, `parallel-sessions.md`).
2. `autopilot.md`: after the effort's pull request is opened, follow `pr-review.md`; the
   folder is already deleted, so findings not acted on go to the backlog.
3. Align the wording in `multi-session/SKILL.md`, the two templates and
   `parallel-sessions.md`.
4. Add this session's rows to `docs.md`; `scripts/check` and the review; commit and push.

User involvement: none.

✂ **Clear context.**

## S6 — Docs, site and close-out (F19, F20) — `todo`

Branch: the assigned branch
Needs: S5

1. Work through `docs.md` row by row, as `multi-session`, "Closing out", says.
2. `README.md` (Install, Review), `site/get-started.html`, `site/how-it-works.html`,
   `docs/reference/rules-and-enforcers.md`, `docs/reference/glossary.md` (the spec's two
   terms), CLAUDE.md's Style line.
3. Backlog: an eval case for the loop (F20); switching this repository to pull requests
   (D7); measuring the cost of two reviews; a YAML lint for template workflows (F18).
4. A record in `docs/records/`. Check each criterion in `spec.md` is met.
5. `scripts/check`; then the report, and ask before the version bump (0.43.0, with its
   `CHANGELOG.md` entry and `./plugin/install.sh .`), the push and deleting this folder.
   The user then opens or merges the pull request and tags `v0.43.0`.

User involvement: the yes for the bump and push; the merge and the tag.
