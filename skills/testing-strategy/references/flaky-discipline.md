# Flaky discipline

A test that passes only sometimes is a defect report. The defect is in the test, the code, or the infrastructure; the one place it never is, is nowhere.

## Rules

- **Never retry into green.** Auto-retry-until-pass converts a signal into silence; the failure rate is data about a race, a leak, or an order dependency.
- **Diagnose by class:** shared state and test-order dependence; time and timezone assumptions; unawaited async and sleep-as-synchronization; port or temp-file collisions; real network in unit scope; resource exhaustion in CI.
- **Deflake by removing the nondeterminism:** inject the clock, await the condition, isolate the state. Never by widening timeouts until the race usually loses.
- **Not fixable this session:** get approval before skipping it in code; when skipped, record the reason and observed failure rate and hand back a tracking entry to file. Quarantine ownership, tickets, and expiries are the team's process; the agent's job is to make the flake impossible to ignore, never to hide it.
- **A deleted flaky test is a coverage decision:** state what is no longer checked.

## Reporting

An intermittent pass is not a pass. Report flaky outcomes as their own condition, with the rate when known: "3 of 50 runs failed" beats "sometimes fails".
