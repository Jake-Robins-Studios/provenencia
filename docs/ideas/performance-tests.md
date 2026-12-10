# Performance tests

**Status:** idea, not on the roadmap. What shipped is in S20-23: Go timing checks run only in `scripts/perf.sh` on the Mac, through `core/perftest`; algorithm guards are counts (`core/workcount`, the rows a write reports); every figure is recorded and reported. The rule is in [`.cursor/rules/go-tests.mdc`](../../.cursor/rules/go-tests.mdc#timing-tests). This file keeps what did not ship.

## Direction (user, 2026-12-07)

The full performance check runs on the user’s MacBook, in `scripts/perf.sh` (run by `scripts/gate.sh`), and CI runs the same tests small and checks no time. This holds while every PR passes `gate.sh` on the Mac before merge. What S20-23 left out:

- **The Swift timing tests** (on the map as [S20-28](../deployment-plan/spike-20/deployment-plan.md#s20-28--the-swift-timing-tests-check-time-only-in-the-perf-step), 2026-12-10). `Timing.swift`, `CatalogListMergeTests` and `L10nResolutionTests` still time by hand. The follow-up mirrors the Go helper: the same decision rule (the median of 7, then of 21 when over), a small fixture outside the perf step, a test marked so the ordinary run checks no time, and the load check. `CatalogListMergeTests.listRowsLargeWriteTakesTheOnePass` failed once on the gate and passed on the next run (S18-12, 2026-12-03).
- **`graphcache`'s per-graph test hooks** (`SetQueryCounterForTest` and its neighbours) are still hooks on one graph. They could count on `core/workcount` too, once a test needs a count that spans graphs.
- **Change-point detection** over the history file (`provenencia-perf.jsonl`), or an A/B run of the base commit and the branch with `benchstat` for a PR that touches a hot path. `perf-report.py` prints the last figure on `main` and the change; it gates nothing.
- **A self-hosted Mac runner** (a Mac mini) that runs `go-perf` and `xcode-test`. If a PR is ever merged without the Mac (a second contributor, a phone-only fix, agents in the cloud), the honest move is this runner, not time budgets on the Linux runner.
- **A guard the kinship count cannot see** (S20-23 review, CON-5). `kinship.Work` adds one per association read, so a regression in `associationsOf` back to a `slices.ContainsFunc` dedupe (quadratic comparisons, reverted in 728e0e944) reads the same count, and `TestDeriveManyAssociations`' `perftest.Linear` passes: 40,040 steps at n=2,000, 80,040 at n=4,000 with the old dedupe. The old 1 s timing missed it too, since the whole test ran in 0.62 s. A count sees only the work it is placed on, so the guard needs either a count on the dedupe's comparisons or a `…Perf` companion that runs Derive at a size where quadratic work shows.
- **Shared fixtures at the map's Scale** (persons, events with one large place, households, one large organization), so a budget test states the Scale it holds and review does not have to check it by hand. Promote's `realisticShape` and `largeOptions` are the starting point; `bulkWriter` and `graphcachetest.Canon` could share one writer.

## Budgets the organization work has none of

From the [2026-12-07 app-wide audit](../deployment-plan/spike-20/app-audit.md) (L16), parked 2026-12-07. Spike 17 shipped these paths with no timing test:

- the Organizations list and an organization search at 2,000 organizations;
- Promote's Done on a census Source of 60 household graphs;
- un-promoting a hub, a person or an organization with hundreds of links ([what it costs today](performance-possibilities.md#un-promoting-a-hub-and-a-new-spelling-on-a-busy-organization));
- a person's Timeline where every one of 20 organizations has events inside the membership window ([`person-page-performance.md`](person-page-performance.md#the-timeline-reads-each-organization-apart-audit-l3)).

Each is a `…Perf` test on `core/perftest`; a "does not touch N rows" claim is a count.
