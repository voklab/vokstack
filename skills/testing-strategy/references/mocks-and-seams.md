# Mocks and seams

Prefer reality where reality is cheap. Every mock is a claim about a contract, and an unverified claim unless something else checks it.

## Use the real thing when

- It is deterministic and fast: pure functions, in-memory stores, temporary files and directories, in-process databases.
- The seam is owned by the project: your own modules, your own schema.
- Setup is a fixture away.

## Mock only at hard boundaries

- Network and remote services; paid or rate-limited third-party APIs.
- Clock, randomness, environment: anything nondeterministic by nature.
- Faults reality will not produce on demand: timeouts, error replies, partial writes. Fault injection is the most legitimate mock use there is.

## Rules at the boundary

- Mock the *boundary interface*, not three layers of internals. Deep mock graphs test nothing but themselves.
- Verify external API names, parameter order, return shapes, and units against official docs or installed headers before writing mocks or stubs; never encode third-party, OS, or SDK contracts from memory.
- Keep the mocked contract honest: one contract or integration test somewhere exercises the real dependency, or the mocks drift from reality unnoticed.
- Never mock the unit under test or its plain value objects.
- A test that only asserts "the mock was called with X" restates the implementation. Assert the observable outcome instead.

## The smell

If the test file is mostly mock setup, the design has no seam. Fix the seam (inject the dependency, narrow the interface) rather than piling on patching.
