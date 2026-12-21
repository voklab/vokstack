---
name: codebase-navigation
description: Trace unfamiliar behavior across files, locate an unclear owner or diagnose a failure with an unknown cause.
---

# Codebase navigation

Start with the symptom, entry point or exact symbol. Search the relevant tracked files,
trace one path to its owner and check the contract at the caller or test. Stop when
further reading would not change the decision. Keep investigations read-only unless
changes are requested. Avoid secrets and unrelated environment or harness files.

## Debugging

- Compare the exact failure with expected behavior. Use existing evidence first.
  Reproduce safely when needed and permitted. Never run a prohibited command to gather proof.
- Test one explanation at a time against the relevant code, recent changes or a working
  example. Check versions and runtime settings before adding workarounds.
- If reproduction is unavailable, continue with static evidence. Identify what is known,
  what remains hypothetical and which observation would distinguish the causes.
- Fix only a supported cause. After three unsuccessful fixes, stop and reassess the
  design and environment before asking to try another.

Use `references/debugging-trace.md` only for difficult reproductions or
`references/command-recipes.md` for an unfamiliar search operation.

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
