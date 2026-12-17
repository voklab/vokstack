---
name: code-change
description: Load automatically before implementing code, config, or automation changes in any language or tool; when starting a new project; when deciding on an abstraction, layer, helper, or dependency; when a diff outgrows its task; when simplifying; or when fixing, refactoring, rewriting, migrating, replacing, or porting.
---

# Code change

The principles live in the global rules (`AGENTS.md`). This skill is how to apply them to a change. The same
ideas shown in several tools: `references/examples.md`.

## Shape the task before the first edit

Before editing, settle four things: one-sentence goal (two goals are two tasks), the check
that proves done, the change mode, and the expected files (any file outside that set is a
scope tripwire). Keep this mental for small fixes; state it out loud only when scope is in
doubt. If the goal, files, or mode shift mid-task, re-shape and say so. Open questions are
settled by reading, not by trial edits.

## One mode per diff

| Mode | Meaning | Rule |
|---|---|---|
| Patch | Small behavior fix | Minimal diff. No restructuring. |
| Extend | New behavior on an existing responsibility | Additive. Existing paths keep their behavior. |
| Refactor | Structure change, same behavior | Checks green before and after. `references/refactor.md` |
| Rewrite | New design for an existing responsibility | Needs my approval and `references/rewrite-brief.md` first. |
| Replacement | Gradual move from old to new | Needs my approval and a deletion plan. `references/replacement.md` |

Default: Patch for a fix, Extend for new behavior. "The code is ugly" selects no mode.
When the mode drifts: stop, name the new mode, then continue.

## Make state explicit

Do not spread one lifecycle across independent booleans or nullable fields (`isLoading`,
`hasError`, `isSubmitted`, `data`). Loose flags allow impossible combinations, missed
resets on error or cancel paths, and cascading failures across callers. Model the
lifecycle as one explicit state value (an enum, discriminated union, or state table) with
one owner for transitions, so illegal states cannot be represented.

## Overbuild gates

Reject the change if it adds any of these: an interface with one implementation, a wrapper
that only delegates, config for a value that never changes, a helper before a third call
site, scaffolding "for later", handling for a case that cannot happen, or behavior nobody
asked for. Shapes and fixes: `references/overbuild-catalog.md`.

## The balance

Lean is not short. Each cut must leave the reader with less to hold in their head.

- Fewer lines by cramming logic into one expression is not simpler. If a line needs a
  second read, give the piece a name.
- More lines are fine when a tool carries the logic for you (a module, a resource, a
  constraint, a library call with named arguments).
- An intermediate name earns its place when it is used twice or says something the
  expression does not. Otherwise use the value where it is produced.
- Between two same-size options, take the one that is right on the edge cases. A shorter
  version that mishandles empty input is not smaller, it is unfinished.
- Watch file sprawl: once a file grows past roughly 800 to 1,000 lines, check whether an
  existing boundary should be split rather than appending another responsibility.
- Never chase arbitrary percentage line-count reduction quotas when consolidating code or
  tests; keep every distinct behavior and security case covered.
- Never silently weaken a security check, fail-closed default, or existing security test
  assertion during a refactor, cleanup, or availability fix; flag the tradeoff and ask
  first.

## A deliberate shortcut carries its limit

    # shortcut: global lock; move to per-account locks if throughput matters

It names the limit and what should trigger the upgrade. Alongside outside constraints,
doc comments, and tool directives, this is the only comment the principles allow.
Convention: `references/shortcut-convention.md`.

## Starting a new project

Build the smallest thing that runs end to end, then grow it. `references/new-project.md`.
