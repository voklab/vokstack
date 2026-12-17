---
name: memory-curation
description: Load automatically whenever a recalled memory drives an action or answer, when asked to remember something, when reflecting on completed work, when reviewing or pruning memory files, or when a user correction looks like a durable rule to promote.
---

# Memory curation

A stale memory is worse than no memory: it is wrong with confidence. Memory is a hint to
check, never a fact to trust. It holds only what is durable and not visible in the code,
git history, or the global rules.

## Where things live

- Global rules (`AGENTS.md` or the harness's global instructions file): durable global rules and preferences.
- Project memory (the harness's per-project memory directory): one fact per file, indexed in `MEMORY.md`.
- Project instructions (`AGENTS.md` in the repo): repo facts for that project.

## Verify before use

- Before a recalled memory drives an action or an answer, check every checkable claim in it
  against the live state: the file, path, flag, binary, version, service, or config it names.
  Read-only checks (secret files excepted) need no approval.
- Checked and true: use it. If it carries a `checked` date, refresh it.
- Checked and false: do not act on it. Correct or delete the memory in the same turn, and say
  so in one line.
- Not checkable here (remote host, an outside system, a preference): say "from memory, not
  checked" when it matters, and ask me before acting on it for anything high-impact.
- Two memories, or a memory and the global rules or a skill, disagree: the live state wins. If the
  live state cannot decide, ask me which one holds. Never pick silently.
- A memory that names a session, an incident date, or "currently" is a snapshot. Treat it as
  history unless re-checked.

## Never store

Secrets, vault content, tokens, keys, passwords, customer or personal data, raw logs,
incident-sensitive details, one-off details, anything derivable from the repo.

## Write

- Only stable, reusable observations: a preference, a convention, a repeated mistake, a
  gotcha that cost time.
- One fact per file. Update the existing file before creating a new one.
- State facts in present tense and mark volatile ones with how to check them and when they
  were last checked (`checked YYYY-MM-DD: <command>`).
- A small, clearly requested write ("remember X") is done directly.
- Unclear what to keep, or a leftover with no clear owner: ask me, do not guess.

## Review (consolidate)

1. Read the memory index and every file.
2. Verify each checkable claim live. Find repeats, contradictions, stale facts, and index lines
   that no longer match their file.
3. Fix what is wrong, delete what is dead, merge what repeats.
4. Promote a fact that applies everywhere into the global rules; delete the memory file after.
5. List what could not be verified and ask me about each one.

Changes to the global rules, skills, hooks, or approval gates are proposed as a diff and wait for
my approval. Report what was verified, corrected, deleted, promoted, and
what is still open.
