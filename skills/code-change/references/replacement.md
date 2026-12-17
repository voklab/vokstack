# Replacement (strangler) mechanics

Replacement migrates a live responsibility from old to new gradually. Without a deletion plan it is not a migration; it is two systems, forever.

- **One vertical slice at a time, behind a facade or adapter.** Callers see a single interface while old and new coexist behind it; each slice is a complete path, not a layer.
- **Route incrementally.** Shift callers or traffic slice by slice (by feature, endpoint, or data segment), each shift observable and individually reversible.
- **Anti-corruption layer when the old model is contaminated.** Translate at the boundary so the old design's concepts cannot leak in and bend the new one; the ACL is scaffolding and dies with the migration.
- **Deletion plan is mandatory, stated up front in the brief.** Which old paths die after which slice, verified how, by when. Every completed slice deletes its old counterpart; a strangler that stops squeezing is permanent duplication.
- **Rollback path per slice.** Each routing shift can be reversed on its own; a failed slice never forces a full-system revert.
- **The brief governs** (`rewrite-brief.md`): required behavior, compatibility constraints, and the verification plan are settled before the first slice ships.
- **Done means the old system is gone.** Facade removed or reduced to nothing, old code deleted, deletion plan discharged: verified, not assumed.
