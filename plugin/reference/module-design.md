# Module design

A short vocabulary and a few rules for shaping a new module, and for judging whether an existing
one earns its place. Skills read it when they design new work, and when they review or reshape
existing code. It adapts ideas from John Ousterhout's book *A Philosophy of Software Design*, and
Michael Feathers' seams.

It works alongside the project's **Architecture** section in `CLAUDE.md`, never instead of
it. There, **Boundaries** are the project's rules about which parts may depend on which. A
**seam**, below, is where one module's interface sits. Keep both words, and don't swap one
for the other.

## Words

- **Module:** anything with an interface and an implementation, at any size: a function, a
  file, a package, a service.
- **Interface:** everything a caller must know to use the module correctly. That is the
  signature, and also its rules about order, its errors, the config it needs and how fast it
  is.
- **Implementation:** the code inside the module.
- **Deep:** a lot of behaviour behind a small interface. **Shallow:** the interface is
  nearly as big as what is behind it, so callers learn almost as much as if they read the
  code.
- **Seam:** a place where behaviour can be changed without editing that place. The
  module's interface sits at one.
- **Adapter:** something that fills a seam, such as the real database client or an
  in-memory fake.
- **Leverage:** what callers gain from a deep module: more behaviour for each thing they
  must learn.
- **Locality:** what maintainers gain from it: a change, a bug or a test sits in one place,
  not spread across the callers.
- **Leak:** one piece of knowledge, such as a file format or a business rule, that two modules
  must both have. When it changes, both must change.

## What a bad design costs

A design is too complex when one of these shows. Use them to say what is wrong with a design, or
what a new one would cost:

- **One change, many places.** A simple change means edits all over the code.
- **Too much to know.** You must learn a lot before you can change a little safely.
- **Hidden effects.** Nothing tells you what else must change, or what you should have known.
  This is the worst of the three, since you find out from a bug.

Each comes from parts that depend on each other, or from something important that is not plain to see.
It builds up in small steps, so a small shortcut counts too.

## Rules

- **The deletion test.** Imagine deleting the module and putting its code back in its
  callers. If the complexity disappears, the module was only passing calls through: a
  candidate to remove or merge. If the same complexity comes back in several callers, the
  module earns its place.
- **The interface is the test surface.** Tests call the module the way its callers do. A
  test that has to reach past the interface into the internals means the module is the
  wrong shape.
- **One adapter is a guess, two make a seam.** Only add a seam (an interface, a port, an
  injected dependency) when two things will fill it, typically the real one and a test one.
  With one, it is extra indirection.
- **Depth is about the interface.** A deep module may be built from small parts inside. They
  stay out of its interface.
- **One owner for each piece of knowledge.** Split the work by what each module knows, not by the
  order in which things happen. A reader and a writer of one file format, in two modules, leak the
  format: put both in one. When knowledge must sit in two places, write that down, with a test that
  compares them.
- **Pull complexity down.** When something is hard, let the module deal with it, not each caller.
  A module has one inside and many callers. Before you add a setting, a required order of calls or
  an error, ask whether the module can work it out itself.
- **Define errors away.** The best error is one that cannot happen. Where it is true to what the
  caller wants, give the edge case a normal result: deleting what is already gone succeeds, and a
  search with no match gives an empty list. Else deal with it low down, or in one place for many.
  Never hide a failure the caller needs to know about.
- **Replace, don't layer.** Once tests exist at the deepened module's interface, delete the
  old tests on the shallow parts it absorbed. Don't keep both.

## Signs of a shallow module

- To understand one idea, you jump between many small files.
- A function or class only forwards its arguments to another one.
- A pure helper was pulled out to make it testable, but the bugs are in how it is called.
- Two modules always change together, or one reaches into the other's internals: a leak.
- Code that is untested, or that can only be tested by reaching past its interface.
- A hidden state machine: the states live in loose flags or a status field, and each caller
  checks and sets them itself. One module should own the states and the moves between them.

## Designing something new

For a new module, or a new interface that other code will call:

1. Say in a sentence what it hides. If you cannot, it may not be a module of its own.
2. Write the interface first, as its callers will see it, with a comment that says what they must
   know. A comment that is long or hard to write is a sign that the interface is wrong.
3. Try the interface on the uses you have now. Make it no more special than they need, and add
   nothing for uses you only imagine.
4. Check it against the rules above, and against the project's **Architecture** section.

## Design it twice

The first design you think of is seldom the best one, and you cannot see what it costs until you have
another beside it. So for a **major choice**, compare two.

**What is major.** A choice with real alternatives, that someone who does not know the reason could undo
by mistake. That is close to the bar for a decision record, which `docs/decisions/README.md` owns, but
it also holds in a project that keeps none. Most changes have no such choice, and a docs-only or
trivial one never does. Skip this too where an accepted decision or the **Architecture** section
already gives the answer.

1. **Sketch two designs that really differ:** the parts are split in another place, or each hides
   something else. For a choice of policy, such as what happens after a failed payment, they are the
   two best options. The same design with other names is not a second one. A few lines each: the parts,
   what callers see, and one use.
2. **Compare them** on what callers must know, what each hides, which likely changes stay in one
   place, and what happens when something fails. A design that breaks a rule of the project is not a way
   round that rule: the design-conflict stop in `simple-session`, "Design and reuse", applies.
3. **Choose one,** or a third that takes the best of both.
4. **Write down both, and why one lost,** in a sentence or two: in the plan's Design section when
   there is a plan, and in the decision record, as an alternative considered. With neither, in the
   session's report.

## Dependencies, and how to test a deepened module

Sort what the module depends on. The kind decides how its tests reach it:

1. **In-process:** pure code or in-memory state, no input or output. Merge freely and test
   through the new interface. No adapter is needed.
2. **Local stand-in:** something with a local substitute, such as an embedded database or an
   in-memory file system. Test with the stand-in. The seam stays inside the module.
3. **Owned, remote:** the project's own service across a network. Put a port at the seam,
   with a network adapter for production and an in-memory one for tests.
4. **Third-party:** a service you don't control, such as payments or email. Inject it at the
   seam, and give the tests a fake adapter.

A port in a project that has none is a new pattern: the design-conflict stop in
`simple-session`, "Design and reuse", applies.
