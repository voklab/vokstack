---
name: code-change
description: Design and implement complex features, refactors or migrations. Skip routine edits and reviews.
---

# Code change

Find the code that owns the behavior and the check that proves the requested change.
Follow local conventions. Preserve unrelated work and keep behavior changes separate
from restructuring. Use existing code, native features or the standard library first.

- For a tested bug, confirm the failure before editing when safe and permitted.
  Cover the failing case. For an extension, preserve existing callers.
- For a refactor, compare the same observable behavior before and after, including errors.
- Get approval for new dependencies, public interface changes, rewrites and unrequested
  deletions of meaningful data. Agree on compatibility, verification, rollback and eventual
  removal before a replacement.
- Keep plans and reviews read-only. Ask before sudo, remote changes, or irreversible
  actions on real data; clean up your own temp files and footprint without asking and
  without `rm -rf`. Keep any command that needs approval short, simple, and standalone
  (one action, no chained setup or cleanup). Never expose secrets or bypass security controls.

## Make state explicit

Do not spread one lifecycle across independent booleans or nullable fields (`isLoading`,
`hasError`, `isSubmitted`, `data`). Loose flags allow impossible combinations, missed
resets on error or cancel paths, and cascading failures across callers. Model the
lifecycle as one explicit state value (an enum, discriminated union, or state table) with
one owner for transitions, so illegal states cannot be represented.

## Keep the change small

Avoid speculative layers, pass-through wrappers and configuration without a real choice.
Wait for repeated use before extracting an abstraction unless a concrete boundary
such as access control already requires it. Validate external inputs, propagate errors,
bound network calls and subprocesses, and clean up on failure.

Use names to clarify dense expressions. Keep every distinct behavior and security
case covered. Ask for explicit approval before weakening a security check, fail-closed
default or security test assertion.

## Verify the result

Routine verification needs no separate skill. Review the diff and run the narrowest authorized check that exercises the changed path.
Check the real user-facing surface when affected. For risky changes, establish rollback
and verify one approved target before expanding. Distinguish observed results from
proposed steps and name any important gap.

Consult a specific file in `references/` only for an unresolved design question,
such as compatibility during a migration (`replacement.md`) or rewrite (`rewrite-brief.md`).
