# Overbuild catalog

Named shapes to recognize, and their correctives. Passing tests is necessary but
not sufficient: a change that passes tests while adding needless structure has
failed.

## The shapes

- **Speculative generality:** parameters, hooks, and options for callers that do
  not exist. The requirement is imagined; the maintenance is real.
- **Wrapper inflation:** a class around a function, a service around the class,
  an interface around the service; each layer restates the one below it.
- **Configuration creep:** a config flag where a constant would do; every flag
  doubles the state space and someone must test both halves.
- **Pattern for the pattern's sake:** a factory for one product, an interface
  with one implementation, a strategy with one strategy; the pattern's name is
  doing all the justifying.
- **Framework envy:** rebuilding what the platform, standard library, or an
  installed dependency already provides. Apply own less first.
- **Premature carve-up:** helpers and modules extracted before a third real
  call site exists; structure invented ahead of use.
- **Implicit state soup:** multiple independent flags or nullable fields tracking one
  lifecycle (`isLoading`, `isRetrying`, `hasError`, `result`). Every added flag doubles
  the state space, creates impossible combinations, and drops cleanup on error or cancel
  paths. Collapse them into one explicit state value with valid transitions.

## Rule of three

When unsure whether an abstraction is warranted, do not build it. Wait for the
third repetition. Two occurrences are duplication; the shared concept is not yet
proven, and the wrong abstraction costs more than the duplication it replaced.
**Exceptions (design the seam up front where the boundary itself is the proven
need):** public API surfaces, security boundaries, test seams. Everywhere else,
wait.

## DRY is about knowledge, not textual similarity

Every piece of knowledge has one authoritative representation, but two blocks
that look alike while encoding different decisions are not duplication.
Deduplicating them creates false coupling that bites when the two reasons to
change diverge.

## The correctives

Inline it. Delete the layer. Hard-code the constant until a second value exists.
Wait for the third repetition. When a gate fires on someone else's request, name
the gate and propose the smaller version.
