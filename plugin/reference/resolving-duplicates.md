# Resolving a duplicate

Two skills send you here: `simple-session`, "Design and reuse", and `multi-session`,
"Starting a new effort". Read it when you merge code that sits in two or more places: a
finding from a duplicate detector, `/simplify`, a review or the user, or a copy you found
yourself.

A finding names the lines that matched. It does not say what to share. Decide that from the
code, in four steps. The project's own rules (CLAUDE.md, Conventions) decide which findings
and copies you act on; without one, the skill that sent you here does. Neither limits how
much of a copy you share.

1. **Size the shared unit from the callers.** Read the code around each copy, not only the
   matched lines. The callers often repeat more: the input they build, the output or markup
   around it, the error handling after it. The shared unit is everything the callers repeat
   that must stay the same.
2. **Use the shape the project already uses.** Look at how the module and the **Shared
   code** places share this kind of thing (a function, a type, a component, a module) and
   do the same. Without a filled **Shared code** line, follow where the code already keeps
   shared parts. Code that only one module uses can sit beside the code it serves.
3. **Check that what you move still does something.** Before you move a branch, a fallback
   or a lookup into shared code, check that it can run: that its condition can be true, that
   what it looks up exists, that some caller passes that value. Shared code that never runs
   looks as if it matters, so leave it out. If you cannot tell, keep it.
4. **Look for other copies.** Fold in a copy that does the same job by the same rule. Leave
   a near-miss that only looks alike, such as a one-line library call.

In the report (in `simple-session`, its "New, because:" line; in a `multi-session` plan,
the Design section's **New:** line), say what the shared unit holds and why it is that wide.
Name any dead code you left out, with its evidence, and each near-miss you left alone, with
why.
