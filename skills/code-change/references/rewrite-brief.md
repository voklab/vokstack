# Rewrite brief

Mandatory before any Rewrite or Replacement. Show it to me for approval; do not save it in the tree. Depth scales with blast radius: a caller-less private unit answers most fields in a phrase; anything with callers, persisted state, or a public contract answers all of them in full. The brief is the contract the new design is verified against; without one, a rewrite is retyping with extra confidence.

    Problem:            <why the existing design is the defect, not merely old or ugly>
    Required behavior:  <what the replacement must do, stated as observations>
    Implicit behavior:  <undocumented behavior callers depend on, found by reading and characterizing>
    Must not change:    <interfaces, formats, schemas, persisted state>
    Migration path:     <cutover, or strangler slices (replacement.md), and the first slice>
    Verification:       <the checks that prove required behavior, run before anything is deleted>

## Rules

- **Old code is a requirements source and a behavioral oracle, never a blueprint.** Translating it structure by structure reproduces its design along with its defects; the spec is re-derived, not transcribed.
- **Characterize before deleting underspecified behavior.** Where behavior is undocumented, pin what the code actually does in golden-master tests first. Characterization tests document actual behavior, not desired correctness (Michael Feathers). Then decide explicitly which characterized behaviors are requirements and which are accidents.
- **Preserve only behavior that is explicitly required or deliberately characterized.** Everything else is a decision made in this brief: kept or dropped on purpose, never discovered in production.
- **Delete accidental structure.** Abstractions, indirection, and coupling that served the old design earn no place in the new one by incumbency.
- **Cleaner is a contract, not a feeling.** Fewer states, fewer concepts, smaller API, clearer failure behavior. If none of these holds, the rewrite bought nothing and the brief should have said so before the first edit.
