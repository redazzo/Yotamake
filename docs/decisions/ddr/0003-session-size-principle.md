---
kind: decision
date: 2026-12-24
status: current
---

# DDR-0003: A session is sized by review, revert and decisions; the limits are details of the skills

- **Status:** Accepted (2026-12-24)
- **Date:** 2026-12-24
- **Work record:** none; the context is below.
- **Supersedes:** [ADR-0010](../adr/0010-session-sized-by-review-revert-and-decisions.md) (with its
  two amendments). This DDR restates the parts that last, and leaves the rest to the skills.
- **Builds on:** [ADR-0002](../adr/0002-project-facts-in-named-claude-md-sections.md), for the limit
  as a fact in a named `CLAUDE.md` line;
  [DDR-0008](./0008-autopilot-parks-and-checkpoints.md), item 8, which reviews and reverts a local
  autopilot effort as one diff. Where ADR-0011 names ADR-0010, this one
  now holds the rule; ADR-0010's Context still gives the reasons.

## Context

ADR-0010 replaced "fits in one context" and a list of fixed tests with a judgment on review,
revert and decisions. That basis has held. But the ADR also fixed details: the list of
signals, the estimate line, and a stop whenever the diff passes the limit, under autopilot too.

One of those details did not fit. Under local autopilot, sessions are not reviewed, committed
or reverted alone, so a stop on size protects little. In the
[agent run status effort](../../records/2026/2026-12-22-agent-run-status.md), S3 (about 900
changed lines) and S4 (about 630) both paused at the 400-line limit. Each time the only split
on offer was code from its own tests and docs, and the user said to finish as one session.

Changing that one rule meant superseding an ADR. The user's view (2026-12-24) is that size
limits are design details, below the bar for an ADR.

## Decision

In the context of deciding how much work one session takes, facing limits that need tuning as
cases come in, we decided to record here only what a session is sized by, and to leave the
limits and what happens at them to the skills (and against restating ADR-0010 in full with a
new number, or keeping its stop under local autopilot) to achieve a stable basis with limits
that are cheap to change, accepting that a reader must open the skills to see the limits.

1. **The basis.** A session is one change that can be reviewed as one diff and reverted on its
   own, with its decisions settled before it starts. It runs on one branch with one merge.
   Under autopilot in the local setup, the effort is what is reviewed and reverted (DDR-0008).
2. **Context is a backstop.** Work that clearly will not fit in one context is too big, but
   fitting does not make it small enough.
3. **A judgment on signals, not fixed tests.** What a change touches (a schema, several
   packages, an ADR) does not make it too big by itself.
4. **The project sets its limit** in a named `CLAUDE.md` line, and the skill has a default.
5. **The rest is a design detail.** The signals, the default limit, the estimate, when a
   running session pauses, how a needed ADR lands first, and any limit on a whole effort belong to `simple-session`,
   `multi-session` and `autopilot.md`. Changing them needs no ADR while 1 to 4 hold.

### Alternatives considered

- **Restate all of ADR-0010 with the new autopilot rule.** The next change to a limit would
  need another ADR.
- **Amend ADR-0010.** It would replace a numbered decision, and be the third amendment.
- **Keep the stop at the limit under local autopilot.** It interrupts the user for a split
  that gains nothing.
- **Fixed tests, a token budget, or a hook that blocks on size.** Rejected in ADR-0010 for
  reasons that still hold.

## Consequences

- **Positive:** limits can be tuned from real cases in the skill that owns them.
- **Negative / accepted trade-offs:** a change to a limit leaves no ADR, only its commit and
  changelog line. The limits are still judgments, not measurements.
- **Invariants this protects:** a session is one branch and one merge, except that autopilot's
  sessions share a branch (ADR-0020). Every change runs as a session. The skills stay generic.

## References

- `plugin/skills/simple-session/SKILL.md`, "Check the size" and "Do the work"
- `plugin/skills/multi-session/SKILL.md`, `plugin/reference/autopilot.md`
- [Backlog](../../backlog.md), "The size check can misjudge a change"
