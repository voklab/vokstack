# What not to test

Not testing something is a decision. Make it explicitly and write it down; the list is reviewable scope, not a shrug.

## The standing list

- **Framework and standard-library internals:** the router routes, the ORM saves; that is their suite's job.
- **Third-party libraries:** test your *use* of them at the seam, not their behavior.
- **Generated code:** test the generator's inputs and outputs, or the schema, not each artifact.
- **Trivial accessors and pass-throughs:** no branching, no transformation, nothing the compiler misses.
- **Language guarantees:** arithmetic, assignment, dispatch.
- **Private implementation detail behind a stable contract:** test the contract; testing internals welds the refactor shut.
- **Exhaustive input matrices** where one invariant or property check covers the space more honestly.

## Boundary cases

- Configuration: test the loading and validation logic once, not every value.
- Logging: assert only where a log line is a contract (audit trails, alert triggers).
- UI cosmetics: pixels are review concerns; test behavior and accessibility hooks.

## Keep it honest

When something risky is left untested, say so and why in one line. "Did not get to it" never belongs on this list; that is unfinished work, reported as not run.
