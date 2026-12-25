---
name: testing-strategy
description: Design regression coverage, choose test boundaries or diagnose flaky tests. Skip routine verification.
---

# Testing strategy

Choose the cheapest check that detects the actual risk. Follow required project gates.
Stay within the requested scope and reserve time for a final check and report.

- Test observable values, invariants or effects. Prioritize security, data loss, boundaries,
  error handling and state transitions such as retries and cancellation. Skip framework internals.
- For a bug in tested code, use an existing failing result or reproduce it safely before
  editing. Confirm the failure matches the symptom. Add missing regression coverage and
  check the fixed behavior after the edit. If reproduction is unsafe or unavailable,
  identify the gap and use the strongest permitted evidence.
- For new behavior, group related cases. No preliminary failure is required.
- Prefer real local dependencies. Mock only hard boundaries such as time, network or
  fault injection. Verify external signatures and units against installed docs or headers.
- Exercise affected user-facing surfaces when permitted. Syntax checks alone cannot
  establish runtime behavior. Respect plan-only and no-run requests, including dry runs.
  Get approval before sudo, remote changes or irreversible operations on real data, using
  one short, standalone command per approval. Clean up your own test temp files and
  footprint without asking and without `rm -rf`.

Keep setup and recovery checks separate from expected failures. Preserve exit status.
Report what each result shows, distinguishing reproduction, pass, failure, setup error
and checks not run. Cite only evidence you observed. Never weaken a security assertion
without explicit approval.

## Flaky discipline

Investigate nondeterminism instead of retrying until green. Report intermittent failures
separately and get approval before skipping a test. Record the reason and observed rate.

Use a single reference only if needed, such as `references/flaky-discipline.md` for
intermittent failures or `references/mocks-and-seams.md` for boundary design.
