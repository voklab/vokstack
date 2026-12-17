---
name: testing-strategy
description: Load automatically when designing, writing, changing, or skipping tests; when fixing any bug; when choosing between unit, integration, and end-to-end coverage; when introducing mocks or fakes; or when diagnosing a flaky test.
---

# Testing strategy

Tests are designed, not accumulated. Each one exists because a named risk needs a named oracle at the cheapest level that would catch it; coverage is a side effect, never the goal.

## Select by risk, not by habit

Test effort follows blast radius: what breaks, for whom, how visibly, how reversibly? New branching logic, state transitions (including illegal transitions, retries, and cancellations), boundary conditions, money/data/security paths, and integration seams rank high; accessors, framework plumbing, and what the compiler already proves rank near zero. Write the high-rank tests first, and say what was deliberately left untested. The pyramid is a budget, not a dogma: put the test where the risk is, at the cheapest level that would actually catch it. For changes affecting a user-facing surface (UI, audio/media, CLI, daemon), verify the real surface rather than trusting synthetic unit checks alone. Detail: `references/test-selection.md`.

## Regression first: bug fixes in tested code

A bug is a missing test that got found the hard way. Where a test harness reaches the bug, before fixing: write the test that reproduces it and observe it fail; then fix; then observe it pass. A regression test never seen failing proves nothing about the bug. Where a test is cheap, new behavior earns the same fail-first sequence: one behavior at a time, never bulk-written. Detail: `references/regression-first.md`.

## Seams over mocks

Prefer the real thing where it is cheap: real functions, in-memory stores, temporary files. Mock only at hard boundaries: network, clock, randomness, paid third-party APIs, fault injection. Never mock what you own and can run; a test of mocks tests the mocks. Never encode unverified third-party, OS, or SDK signatures into mocks from memory: verify exact names, parameter order, and units against official docs or installed headers first. Detail: `references/mocks-and-seams.md`.

## Name the oracle

Every test states what would make it fail: the expected value, invariant, or observable effect. A test whose failure condition cannot be stated is an execution, not a check; assertion-free "it runs" tests license nothing. Detail: `references/oracles.md`.

## What not to test: an explicit list

Framework internals, third-party libraries, generated code, trivial accessors, language guarantees, private detail behind a stable contract. Not testing them is a decision, written down so it is reviewable. Detail: `references/what-not-to-test.md`.

## Checks that are not tests

Config, infrastructure, and automation code is checked by the tool itself: its syntax check, its linter, its dry run or plan, then one real target. These follow the same rules as tests: named up front, observed, and matched to the risk (global rules, Verification).

## Outcomes stay distinct

Passed, failed, errored, not run, flaky. Only an observed pass is reported as a pass. If an existing gate or E2E test was rewritten or only syntax-checked without running against its real target, report it as not run.

## Flaky discipline

A flaky test is a defect report about the test, the code, or the infrastructure, never noise. Diagnose it and remove the nondeterminism; if it cannot be fixed this session, get approval before skipping it in code (with the reason and observed failure rate), and report it as its own outcome. Auto-retry-until-green converts a signal into silence; a suite that lies green is worse than a red one. Detail: `references/flaky-discipline.md`.
