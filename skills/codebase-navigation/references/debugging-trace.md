# Debugging trace

Navigation under a failure: the bug narrows the search for free, but only once
it is reproduced. No patching from stack-trace vibes.

## Build the feedback loop first

A fast, deterministic, agent-runnable pass/fail signal for the bug is the whole
game: bisection, hypothesis-testing, and instrumentation all just consume it.
Construct one, roughly in this order: a failing test at whatever seam reaches the
bug; a CLI or HTTP invocation with a fixture input diffed against known-good; a
replayed captured artifact (request, payload, event log) through the code path in
isolation; a throwaway harness exercising just the failing path; a bisection
harness when the bug appeared between two known states. Then iterate on the loop
itself: faster (narrow the scope, skip unrelated init), sharper (assert the
specific symptom, not "didn't crash"), more deterministic (pin time, seed RNG,
isolate filesystem). For non-deterministic bugs the goal is a higher reproduction
rate, not perfection: loop the trigger, add stress, narrow timing windows until
the rate is debuggable. **If no loop can be built, stop and say so:** list what
was tried, ask for a reproducing environment or a captured artifact.
Hypothesizing without a loop is guessing.

## The trace

1. **Reproduce first.** Run the loop; watch the failure the user described, not
   a nearby different one. Capture the exact failing command and output.
2. **Check recent changes first.** `git diff`/`git log` on the failing region is
   the cheapest hypothesis: what changed last is the leading suspect.
3. **Search the exact error text or symbol,** find the nearest failing boundary,
   trace one path inward from it, not every path that might relate.
4. **Read the tests covering the region before its implementation.** Tests state
   the intended contract; implementation states an attempt at it.
5. **Instrument boundaries when the failing layer is unknown:** log data entering
   and leaving each layer once, run the loop, read where the data goes wrong.
   Tag every debug line with one greppable prefix so cleanup is a single grep.
   Never "log everything and grep".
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
9. **Re-run the original failing command, then the regression check.** Observed,
   not inferred (global rules); the fix earns a regression test observed
   failing before it (testing-strategy). Remove every tagged debug line and grep
   the prefix to prove it.
