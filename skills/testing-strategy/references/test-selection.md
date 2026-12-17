# Test selection by risk

The question is never "is this covered?" but "what breaks, for whom, how visibly, how reversibly, and which check catches it cheapest?"

## Rank the risk

High rank (test first):

- New or changed branching logic; boundary and off-by-one conditions.
- Anything touching money, user data, authentication/authorization, deletion, or migration.
- Integration seams: schemas, serialization, API contracts, encodings, time and timezone handling.
- Error paths the caller depends on: retry, fallback, cleanup.
- State shared across threads, processes, or requests.

Near-zero rank (usually skip, and say so):

- Trivial accessors, pass-through delegation, framework plumbing.
- What the type system or compiler already proves.
- Third-party internals (`what-not-to-test.md`).

## Budgeting

- One precise test at the risk site beats five vague tests around it.
- New tests target the *changed* behavior; the existing suite already guards the rest.
- If a risk cannot be tested cheaply, say so and name the manual check instead. An untestable risk hidden behind easy tests elsewhere is the worst outcome: the suite looks thorough exactly where it is thin.

## When a test plan is asked for

It names: the risks selected, the level chosen for each (unit / integration / end-to-end, by blast radius), the oracle for each, and what was deliberately not tested.
