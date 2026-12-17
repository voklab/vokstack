# Oracles

The oracle is what decides pass or fail. Every test names one; a test that cannot state what would make it fail is an execution, not a check.

## Good oracles, in preference order

1. **Exact expected value:** output equals this; the file contains this; the response is 200 with this body.
2. **Invariant / property:** sorted output is a permutation of the input; the balance never goes negative; `decode(encode(x))` is `x`.
3. **Observable effect:** the row exists, the file is gone, the handler ran once (asserted at the boundary, not on internals).
4. **Golden / snapshot:** legitimate for complex stable output, but every snapshot update is reviewed; a rubber-stamped update is oracle deletion.

## Weak and false oracles

- "It does not throw": licenses almost nothing; acceptable only as smoke coverage, labeled as such.
- Computing the expected value with the same logic under test: a tautology that can never fail.
- Over-precise assertions on incidental detail (ordering, whitespace, formatting): they fail on refactors and teach people to ignore red.
- Assertion-free tests written for coverage numbers: presence is not pass.

## Failure-mode oracles

Error paths need oracles too: the exception type, the exit code, the actionable core of the message, the cleanup that must have happened. "It failed somehow" is not an oracle.
