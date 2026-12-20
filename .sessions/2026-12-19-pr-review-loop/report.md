# Report — PR review loop

Autopilot run, 2026-12-20. Mother branch `claude/eloquent-hopper-0ifgug`, committed setup:
8 commits ahead of `main`, all pushed.
The effort set out to add an opt-in loop: a workflow reviews each pull request with a pinned
model and effort, the session that opened it answers, and the user merges. The harness side
is built and checked. The live run on GitHub (S3b) has not happened, so the workflow is
untested against the real action.

## Decisions and design

- **ADRs:** ADR-0014 (the review loop) and ADR-0015 (the commit gate restated, with the
  `pr-review` exception), both Accepted in S1. ADR-0015 supersedes ADR-0010, by your choice
  (D8), because ADR-0010 already had three amendments.
- **Architecture section of CLAUDE.md:** Style names the template workflow that runs a model
  in CI (ADR-0014); gate references now cite ADR-0015.
- **The plan's Design:** followed, with three changes. S3 split into S3a (local checks) and
  S3b (the live run, yours), because this session cannot create a repository or set a
  secret (D9). `review.yml` checks out the default branch, not the pull request, so the
  pull request's own `.claude/` files never run with the secret (S2's design read). The
  workflow itself caps `/final-review` at one per pull request.

## Changes

- **Code:** `review.yml` template; `pr-review.md`; pointers in `integrate.md`,
  `simple-session`, `multi-session`, `autopilot.md`, `parallel-sessions.md`; the
  `Pull request review:` line; the gate's refusal message; installer next step; `setup`,
  `doctor`, `upgrades.md`.
  ```
  24 files changed, 324 insertions(+), 24 deletions(-)
  ```
- **Tests:** a `test-install.sh` case (copied once, kept, skipped, `--lite`) and a
  `test-hooks.sh` case (the `pr-review` trailer).
  ```
  3 files changed, 28 insertions(+), 2 deletions(-)
  ```
- **Docs:** two ADRs, the record, backlog, glossary, hooks reference, README, CHANGELOG,
  two site pages.
  ```
  14 files changed, 592 insertions(+), 27 deletions(-)
  ```

## Acceptance criteria

| ID | Met? | How it was checked |
|---|---|---|
| A1 | yes | `test-install.sh`, `review_workflow_copied_once` (the next step points to the file's header) |
| A2 | yes | same test: kept when changed, left out when skipped |
| A3 | waits for S3b | needs a live run with the secret |
| A4 | partly | fork: the job's `if:`; no secret, draft: S3a's stub run of the gate. Live: S3b |
| A5 | partly | exact phrase match and one-per-PR cap: S3a's stub run (12 cases). Live: S3b |
| A6, A7, A9 | text only | `pr-review.md` and `integrate.md` say it; the walk on a live PR waits for S3b |
| A8 | yes | `test-hooks.sh` case |
| A10 | text only, changed | `pr-review.md` asks before `git branch -d` (ADR-0014 item 5), where the spec deleted without asking. Walk waits for S3b |

## Checks and review

- **`scripts/check`:** syntax, consistency, docs, site, hooks, upgrades, validate, install:
  all PASS (last run after S6).
- **Review:** each session ran `/simplify`, `/code-review` (low) and a design read.
  `/code-review` found nothing in any session. The design reads found the substantive
  issues, all fixed in the session: ADR-0014 bypassed ADR-0010's amendment limit (S1, led
  to ADR-0015); a `git branch -d` that skipped an `ask` rule (S1); the workflow running the
  pull request's own files with the secret, an uncapped `/final-review`, a loose phrase
  match, vendor names in the plugin text (S2); a tag step beyond the ADR, a restated rule
  (S4); where a session ends, the worktree branch delete, a later PR's merge-in (S5); five
  doc/code mismatches (S6). Left: the secret names appear on several lines of
  `review.yml` (unavoidable); the Claude GitHub App token's rights (S3b).
- **From the sessions' reports:** S3a ran actionlint 1.7.12 (no findings), and checked through
  `gh --jq` that gh's built-in jq handles `IN` and the regex.

## Assumed decisions

| ID | Session | Question | Assumed answer |
|---|---|---|---|
| D2 | S2 | Trigger phrase | `/final-review` |
| D3 | S2 | `--lite` gets `review.yml`? | yes |
| D4 | S4 | How a project turns the loop on | `Pull request review:` line in **Branching and releases**, `none` or `review workflow` |
| D5 | S4 | Which fix commits carry `pr-review` | every commit that answers a finding |
| D6 | S2 | Skip docs-only pull requests? | no filter; a comment shows `paths-ignore` |
| D7 | S6 | Switch this repository to pull requests? | not now; backlog entry |
| D9 | S3 | Split S3 when the session could not run it | S3a now, S3b yours (taken by Claude under "keep going") |

## Commits

```
7492717 docs: close out the PR review loop effort (S6)
766c3d5 feat(skills): multi-session and autopilot follow the review loop (S5)
9fe480f feat(skills): the author session answers the pull request review (S4)
2563fd3 chore(sessions): S3a local spike checks; split off S3b (S3)
dd41d61 chore(sessions): S3 spike steps; D1 answered
144c646 feat(template): opt-in pull request review workflow (S2)
78a898b docs(adr): ADR-0014 PR review loop; ADR-0015 supersedes ADR-0010 (S1)
0bb5d5a chore(sessions): plan the PR review loop (S0)
```

## Left open

- **S3b, the live spike** (`spike.md`): create a private repository, add `review.yml`, the
  secret and the Claude GitHub App, and run the tests. It settles F21–F24, the empty auth
  input, the App token's rights, and the walk of A6, A7, A9, A10. Recommended before the
  merge: the workflow has never run against the real action.
- Backlog entries added: an eval case for the loop (F20), switching this repository to pull
  requests (D7), the cost of two reviews (P6), a YAML lint for template workflows (F18).
- `simple-session/SKILL.md` is 256 lines, over its 250 target (253 before); no entry added.
- Eval cases 01–24 cover the plugin change; none were run (they cost money).

---

**Push `claude/eloquent-hopper-0ifgug` and open a pull request?** On yes: delete this folder
(its own commit), bump to 0.43.0 (with the CHANGELOG heading and `./plugin/install.sh .`),
push, and open the pull request. My recommendation: run S3b first, or open the pull request
as a draft until it has run.
