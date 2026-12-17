---
name: codebase-navigation
description: Load automatically when entering an unfamiliar repo, locating relevant code, tracing behavior, auditing implicit state machines, working in a large or chaotic codebase, or debugging a bug or failure whose cause is not obvious from the error. Builds task-scoped understanding without reading the whole repository; no fix without a root cause.
---

# Codebase navigation

The repository is never read whole. Every read carries a hypothesis it will confirm or kill, and exploration stops when the next file is unlikely to change the plan. The descent target is named file(s) and line region(s); reading past that is scope creep.

## Evidence ranks

Docs are evidence, not truth: they record what someone once intended. Code is evidence, not architecture: it shows what exists, not how it behaves when run. Runtime behavior beats both. A claim about the codebase inherits the rank of the evidence behind it.

## Hard rules

- **No edits before the ownership path is located:** the named file(s) and line region(s) that own the behavior. The first edit then enters through a declared change mode (`code-change`).
- **No architecture claims from docs or filenames alone.** Code or runtime evidence stands behind every claim.
- **Build, run, and test commands are observed, never guessed.** Execute them and record the exit status; "it's probably `make test`" is a hypothesis, not a result.
- **Git is a navigation instrument, not just storage.** Churn hotspots name the load-bearing files; `git log -S`/`-L` and `git bisect` localize when and where behavior changed faster than reading ever will.
- **Harness tools first, shell as fallback.** Where the runtime provides dedicated search and read tools (content search, file-pattern search, ranged reads, read-only subagents), those replace the raw grep/sed equivalents. The recipes in `references/command-recipes.md` are for CLI-only runtimes. Installing search or index tooling to navigate is a new dependency: ask first.

## Debugging is navigation under a failure

The bug narrows the search for free, but only once it is reproduced. Build a fast, deterministic pass/fail feedback loop for the bug before hypothesizing; if none can be built, stop and say so. Then: reproduce, check recent changes first, search the exact error text, trace one path inward, change one cause. The sequence: `references/debugging-trace.md`.

- No fix before a root cause. A symptom patch is a failure, even when it turns the test green.
- Profile or inspect the runtime environment (OS state, running processes, flags, versions) before stacking speculative workarounds.
- Read the error literally: the exact message, line, and code word identify one cause.
- Look before you ask. If the state is readable, read it; ask only for what you cannot see.
- Never blame a value that worked before the change. Find your own break first.
- Compare with a working example of the same pattern in the repo; list every difference.
- One hypothesis at a time, stated as "X is the cause because Y", tested with the smallest change.
- After three failed fixes, stop. The design is the suspect; say so and ask before a fourth.

## Auditing implicit state machines

When failures cascade without a clear cause, get stuck, or depend on timing and call
order, map the implicit state before patching symptoms:

1. List every flag, status field, timer, cache, or nullable value that tracks a shared
   lifecycle across the affected modules.
2. List every place each variable is read or mutated, and trace the transitions between
   them (especially error, retry, cancel, and reconnect paths).
3. Flag impossible combinations, states with no exit, and transitions split across
   multiple owners. Propose collapsing them into one explicit state model before fixing
   individual edge cases.

## Before claiming understanding

A claim of understanding rests on files actually read and commands actually run. Say what is still unknown in one line.
