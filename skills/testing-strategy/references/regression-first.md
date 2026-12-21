# Regression first

1. Identify the observable symptom and the smallest input that triggers it.
   Choose a level that reaches the actual caller, including any relevant state.
2. Confirm the original failure from an existing result or a safe, permitted run
   before the fix. Check the assertion and cause. Setup errors prove nothing about
   the defect. Keep expected failures separate from unrelated checks.
3. Reuse the test or add coverage for the missing case. Assert the contract in
   terms of the result, including any required cleanup or rejected input.
4. Run the focused check after the fix. Include adjacent cases when they share
   the changed behavior. Report the baseline and final outcome separately.

If reproduction is unsafe, prohibited or infeasible, explain the limitation. Use
available evidence and identify the remaining verification step. Never undo a
working fix or disturb local changes just to create a failing run.

For new behavior, related cases can share setup and run together. Choose cases
that distinguish correct behavior from plausible mistakes.
