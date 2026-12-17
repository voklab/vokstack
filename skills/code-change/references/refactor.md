# Refactor discipline

Refactoring changes structure, never behavior. If behavior changes, it is not a refactor; it is a patch or a rewrite, and it runs in that mode.

- **Behavior-preserving by definition.** The observable contract before and after is identical (Fowler), including the errors, ordering, and edge behavior callers depend on.
- **Tests green before AND after, with the same assertions.** Renames and moves may update symbols and import paths; any change to an asserted value, error, or ordering means behavior moved, so stop and re-declare.
- **One named transformation per step:** extract function, inline variable, move module, rename. A sequence of small steps beats one large restructuring. Run the checks before the first step and after the last, and in between only when a step is risky.
- **Refactor commits never share a diff with behavior changes.** Structure first (green), then behavior on top (or the reverse), never interleaved.
- **Characterization first on untested code.** Pin current behavior before restructuring it (see `rewrite-brief.md`), so preservation is provable rather than asserted.
- **Reuse before rewrite; edit before add.** Many refactors are reuse opportunities in disguise: find the existing abstraction before minting a new one.

## When NOT to refactor

- **Working code that does not impede the current task.** Leave it. An offense to taste is not a work order (global rules, Scope).
- **Speculative generality.** Restructuring for imagined future needs installs the wrong abstraction early; wait for the demonstrated pressure.
- **Mid-patch.** Finish the fix in patch mode; offer the refactor as its own task.
- **No net.** No tests and no cheap way to characterize means restructuring is gambling, not refactoring; build the net or stay out.
