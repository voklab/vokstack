# Regression first

Every bug fix carries a test that failed before the fix and passes after. Both observations, in that order, are the point. When that is genuinely not reachable (no seam deep enough below, or the risk cannot be tested cheaply per `test-selection.md`), the fix still ships with the gap named and the manual check that replaces it stated. Silence is the failure, not the missing test.

## The sequence

1. Reproduce the bug as a test: the smallest input that triggers it, at the cheapest level that shows it.
2. Run it. **Observe it fail for the bug's reason.** A test failing on a setup error has not reproduced anything yet.
3. Fix.
4. Run it. Observe it pass. Run the neighbors too, since a fix can move a bug instead of removing it.

## Why the red run is mandatory

A regression test written after the fix and only ever seen green may test nothing: wrong layer, wrong input, an assertion the code satisfies by accident. The observed red run is the only evidence the test can catch the bug it is named after.

## The seam must be correct

The test exercises the real bug pattern as it occurs at the call site. If the only
available seam is too shallow to replicate the chain that triggered the bug, a
regression test there gives false confidence, **and the missing seam is itself a
finding**: report it instead of writing the false test.

## Fail-first generalizes beyond bugs

Where a test is cheap, new behavior earns the same sequence: write the test,
observe it fail (no implementation yet), implement, observe it pass. Write
tests one behavior at a time alongside the code, never all tests up front in
bulk (which tests imagined behavior) and never all code first with tests
back-filled green.

## Scope

- The test pins the *behavior*, not the patch, so it survives a refactor of the fix.
- Name it after the symptom or the issue reference, so the next person finds it from the report.
- A bug that recurs had a regression test that was deleted, skipped, or never written. Treat recurrence as a process failure, not bad luck.
