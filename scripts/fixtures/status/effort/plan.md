# Plan

3 sessions after S0.

## Design

1. Not a task: no session's section.

---

## S0 — Analysis and planning — `done`

## S1 — Log-in form (F1; A1) — `done`

Branch: `feat/log-in-form` <!-- or "the assigned branch" in a committed setup -->
Needs: none <!-- or the sessions this one depends on -->
Estimate: 6 files, about 180 changed lines

Ask D1 first.

1. Build the form, with an error
   for a wrong password.
   <!-- a note for the author -->
   - Keep the error texts in one file.
2. Update the guide.
<!--
3. A task in a comment.
-->
```
4. A task in a code block.
```

User involvement: none.
   1. Not a task: indented under other text.

✂ **Clear context.**

## S2 — Token store — `in progress`

- **Branch:** the mother branch
- **Needs:** S1
- **Estimate:** 5 files, about 220 changed lines

1. Add the store.

2. Delete expired tokens.

## S3 — Clean-up — `todo`

Branch: `<type>/<slug>`
Needs: S1, S2
Estimate: <N> files, about <M> changed lines
