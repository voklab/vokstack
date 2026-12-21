# Debugging trace

Use the relevant steps below. Prefer a recorded failure or a focused test.
For an intermittent issue, isolate state, pin random inputs and bound attempts.
Replay only sanitized fixtures in an isolated environment when authorized.
If no safe reproduction exists, trace the code and report uncertainty.

## The trace

1. **Confirm the symptom.** Match the exact failure to the reported behavior.
   Keep a sanitized record of the relevant inputs and result.
2. **Check recent changes first.** `git diff`/`git log` on the failing region is
   the cheapest hypothesis: what changed last is the leading suspect.
3. **Search the exact error text or symbol,** find the nearest failing boundary,
   trace one path inward from it, not every path that might relate.
4. **Read the tests covering the region before its implementation.** Tests state
   the intended contract; implementation states an attempt at it.
5. **Instrument only when authorized.** Capture safe metadata at the uncertain
   boundary, excluding secrets and personal data. Remove temporary diagnostics.
6. **History as localization.** `git log -S "<string>"` for when a string
   appeared or vanished; `git log -L` on the suspect region; `git bisect run
   <cmd>` when a regression window exists (the loop makes bisect automatic).
7. **Map implicit state on cascading or stuck bugs.** If the bug only triggers after
   retries, cancellations, out-of-order events, or specific sequences, list every boolean
   flag and lifecycle field involved, every writer, and every combination that should be
   impossible. Fixing one missing reset hides the broken state model; surface the state
   machine first.
8. **Change one cause, not many symptoms.** No fixing nearby code without
   connecting evidence; adjacency is not causality.
9. **Verify any fix.** Run the smallest permitted check that exercises the
   original symptom. Report residual gaps and remove temporary instrumentation.
