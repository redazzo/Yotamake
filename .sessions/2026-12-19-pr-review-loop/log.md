# Log

## 2026-12-19 — S0: analysis and planning

- Checked the docs for three ways to start a review (a `claude-code-action` workflow, a
  scheduled task with a GitHub trigger, Claude Ship). Only the first two let the model and
  effort be chosen; the workflow was picked because the pin lives in the repository.
- Three read-only agents analysed the skills, the commit gate, and the installer, template
  and docs. Findings are in `findings.md` (F1–F24). F21–F24 are not confirmed by the docs;
  the spike (S3) settles them.
- Surprise: the commit gate accepts any `Review-skipped:` reason (F9), so the new trailer
  needs no gate code. And this repository's own refresh would try to write the new workflow
  (F14).
- Wrote `spec.md` (A1–A10), `plan.md` (S1–S6) and `decisions.md` (P1–P11 settled, D1–D7
  open).
- The user approved the spec and the plan on 2026-12-20; autopilot is on.
- Next: S1.

## 2026-12-20 — S1: ADR-0014 and ADR-0015

- An agent wrote `docs/decisions/0014-pr-review-loop.md` (Accepted) and its index row.
  `scripts/check` passes. Review: `/simplify` (one pass, prose only) took the D4 answer out
  of item 1; `/code-review` low found nothing.
- The design read raised two conflicts. Fixed: item 5 now asks before deleting the branch
  (`git branch -d` would skip the `ask` rule on `--delete`), and the file's opt-in is
  explained (the file comes with every install; the secret and the CLAUDE.md line opt in).
- **Paused:** item 6 (`Review-skipped: pr-review` on fix commits) makes an exception to
  ADR-0010 item 5 (a later change needs a new review). ADR-0010 already has three
  amendments, so `docs/decisions/README.md` asks for a superseding ADR. Asked the user.
- The user chose to supersede (D8). The agent wrote ADR-0015, which restates the commit gate
  (ADR-0010 and its three amendments) and adds the `pr-review` trailer as the one exception
  to the review rule. ADR-0010 is marked superseded; links in `docs/reference/hooks.md`,
  `rules-and-enforcers.md` and `backlog.md` now point to ADR-0015.
- Second review round on the new changes: `/simplify` and `/code-review` low found nothing.
  `scripts/check` passes (6/6).
- Left: links to ADR-0010 outside `docs/` (README, CLAUDE.md, plugin hook comments) are
  `open` rows in `docs.md` for S4/S6. `hooks.md` must list `pr-review` (S4).
- Surprise: the session grew to about 400 lines (two ADRs), at the size limit but prose only.
- Next: S2.

## 2026-12-20 — S2: the workflow template and the installer

- An agent wrote `plugin/template/.github/workflows/review.yml` (from the action's documented
  review example), the installer's next step, a `test-install.sh` case (A1, A2, `--lite`),
  the 0.43.0 `upgrades.md` entry, README and `get-started.html` rows, `setup` and `doctor`
  lines, a CHANGELOG Unreleased line, and this repository's skip entry (F14).
- Assumed: D2 `/final-review`, D3 `--lite` gets it, D6 no path filter.
- Review: `/simplify` and `/code-review` low found nothing. The design read found six
  points. Fixed: the job checked out the pull request, so its `.claude/` hooks could run
  with the secret; it now checks out the default branch and reads the change with
  `gh pr diff`. The gate now allows one `/final-review` per pull request (counting only
  owners', members' and collaborators' comments) and matches the phrase exactly. The
  installer and `upgrades.md` point to the file's header instead of naming the vendor
  secret and App. Left: secret names appear on several lines (unavoidable); the App
  token's rights may exceed "comments only" — open for S3.
- Unconfirmed in the file, for S3: empty auth input beside a set one; `--effort` through
  `claude_args`; `/code-review` from the action (used the documented prompt instead); the
  `author_association` of a session's comment; the App token's rights; gojq's `IN`.
- `scripts/check` passes (7/7).
- Next: S3, the spike. It needs the user (D1).

## 2026-12-20 — S3: the spike (paused for the user)

- D1: a new private scratch repository (user). Wrote `spike.md`, the steps for the user.
- Waiting for the user's results from steps 4–9. Then: record them here, fix `review.yml`,
  check, review, commit.
- The user went to bed and said to run the spike myself. `gh api user/repos` and
  `gh repo create` both got HTTP 403 (the session's GitHub access cannot create
  repositories), and there is no API key for the secret, so the live run cannot happen
  here. Split S3 (D9): S3a now, S3b (the live run) for the user.
- S3a results:
  - actionlint 1.7.12 on `review.yml`: no findings.
  - The gate step, run against a stub `gh` for 12 cases: no secret, comment without the
    phrase, `/final-reviewer`, a fork, a draft, a closed pull request, a second
    `/final-review`, and a body with quotes all end with "no review"; a pull request with
    the secret, the first `/final-review`, the phrase followed by a newline, and a
    collaborator's comment after an outsider's all go on. The body comes in through `env`,
    so quotes in it cannot run.
  - gh's built-in jq (gojq) supports `IN` and the `\s` regex: tested through `gh --jq`.
  - Still open for S3b: F21 (`--effort` through `claude_args`, model in the log), F22
    (inline comments from the documented prompt), F23 (a session's comment's
    `author_association`), F24 (time and cost), the empty auth input, the App's rights.

## 2026-12-20 — S4: the author's side of the loop

- Assumed: D4 (`Pull request review:` line in **Branching and releases**, `none` or
  `review workflow`), D5 (every commit answering a finding carries `pr-review`).
- An agent wrote `plugin/reference/pr-review.md`, pointed `integrate.md` and
  `simple-session` to it, fixed F2's wording ("the user merges"), added the fact line to
  the template, the eval fixture and this repository's CLAUDE.md (`none`), with its
  upgrades entry. The gate's refusal names `trivial`, `release bump`, `pr-review`, with a
  `test-hooks.sh` case (A8). The plugin's ADR-0010 comments now name ADR-0015. The F23
  fallback is written: if the session's `/final-review` starts no run, the user posts it.
- Review: `/simplify` fixed a pointer to a "step 8" that `pr-review.md` does not have;
  `/code-review` low found nothing; the design read found two: a sentence offering to tag
  after the merge (ADR-0014 item 5 keeps tags with the user; dropped), and
  `findings-not-acted-on.md` restating `pr-review.md`'s rule (now a link). `scripts/check`
  passes (8/8).
- Size: 24 files, about 210 lines; eight files are one-token ADR link swaps.
- Left: task 8 (walk A6, A7, A9, A10 on the spike repository) goes with S3b.
- Surprise: spec A10 deletes the branch without asking; ADR-0014 item 5 asks first. The
  ADR wins; close-out checks A10 against it. `simple-session/SKILL.md` is 256 lines, over
  its 250 target (253 before).
- Next: S5.

## 2026-12-20 — S5: multi-session and autopilot

- An agent made autopilot's closing question name the pull request path (F7), sent
  autopilot to `pr-review.md` after the effort's pull request, with findings not acted on
  going to the backlog since the folder is gone (F6), and aligned `multi-session`, its
  `plan.md` and `report.md` templates, and `parallel-sessions.md`.
- Review: `/simplify` and `/code-review` low found nothing. The design read found three,
  all fixed: a session with the loop on ends after the merge, not when the review is
  answered; in a worktree, remove the worktree before asking to delete the branch (git
  refuses while it is checked out); a later pull request still merges in a moved main
  branch and re-checks before the push (ADR-0005). `scripts/check` passes (8/8).
- Left for S6: `README.md:294` and `site/how-it-works.html:80` still say "commit and merge"
  only.
- Next: S6, close-out.

## 2026-12-20 — S6: docs, site and close-out

- Assumed: D7 (this repository stays on local merge; backlog entry).
- An agent worked through `docs.md`: CLAUDE.md's Style clause and ADR-0015 links, README
  (install paragraph, autopilot), `how-it-works.html`, `get-started.html`, the glossary's two
  terms, four backlog entries (F18, P6, D7, F20), three CHANGELOG lines, and the record
  `docs/records/2026/2026-12-19-pr-review-loop.md`. Criteria: A1, A2, A8 tested; A4, A5
  partly by S3a's stub run; A3, A6, A7, A9, A10 wait for S3b.
- Review: `/simplify` and `/code-review` low found nothing. The design read found six, all
  fixed: a `rules-and-enforcers.md` row outside that doc's scope (removed); README and
  `get-started.html` said the App switches the workflow off (only the secret does); the
  record said "one commit per session" (S3 has two); the backlog's switch steps left out
  the App; the CHANGELOG said the session asks the user for the final review (it posts it).
  `scripts/check` passes (8/8).
- Left for the user: S3b (`spike.md`) before the merge; then the version bump to 0.43.0,
  the push, the pull request or merge, the tag, and deleting this folder.
