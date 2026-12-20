# PR review loop — working memory

Started 2026-12-19. An opt-in harness feature for projects that integrate through pull
requests: a GitHub Actions workflow reviews each new pull request with a pinned model and
effort, the session that opened it answers the review, and the user merges. Scope: the
plugin (template, installer, skills, commit gate) and its docs; this repository keeps its
own local-merge integration.

**Setup:** Committed: this folder is committed; all sessions are commits on branch
`claude/eloquent-hopper-0ifgug`.
It carries the work across context clears. Workflow: the `multi-session` skill.
Autopilot: on (2026-12-20), mother branch `claude/eloquent-hopper-0ifgug`.

The user resumes with: **"Read .sessions/2026-12-19-pr-review-loop/README.md and continue autopilot."**

## Files

- `spec.md` — what must be true when the work is done (only for new behaviour).
- `plan.md` — sessions, their tasks, status, and where to clear context.
- `findings.md` — what the analysis found, with file:line references. Why each task exists.
- `decisions.md` — questions for the user and their answers. Check before asking again.
- `log.md` — one entry per session: what was done, commits, what is left, surprises.
- `docs.md` — the docs ledger: every change a durable doc must reflect, and whether it is
  done. Close-out works from it.
- `report.md` — autopilot only: the report of the whole effort, written at the end.
