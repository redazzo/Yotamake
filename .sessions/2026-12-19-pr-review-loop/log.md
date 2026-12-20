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
