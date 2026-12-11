# Review — S20-28 The Swift timing tests check time only in the perf step

**Verdict:** Fits — Ready with changes (fixed)
**Rounds:** 2. **Reviewers:** maintainability (opus), executability (sonnet)

## To user
- M-1: the two merge guards (`listRowsLargeWriteTakesTheOnePass`, `listRowsAtScaleStaysUnderCeiling`) are guards on an algorithm; Batch 8 says such a guard counts. Recommended: count them. **Answered (user, 2026-12-11): count them.**

## Writer's own calls
- The path guard is a value `merge` returns (`MergePath`, `@discardableResult`), not a counter: no shared state under parallel Swift tests. It makes the PR a patch bump (app code changes, nothing a researcher sees).
- `mergeSorted`'s 120 ms budget stays a timed budget; counting a slip to O(n × k) inside the one pass is parked in the idea file.
- The Swift timings stay in the Debug build `xcode-test` makes; no Release build.
- The provenance sheet's layout figure stays a `measure` with no budget, in its own file (not moved to a `…PerfTests` file), so it prints and is not recorded, as a Go `Measure` outside a `Perf` test.
- `perf.sh` owns which timing step runs (one `perf_scripts` array); `gate.sh` always calls it.
- `check-patterns.py`'s `test-clock` rule widens to the Swift tests.

## Round 1

### M-1 · blocker · The two algorithm guards are still timed
Batch 8: a guard on an algorithm counts work. `listRowsLargeWriteTakesTheOnePass` (the GATE-1 test) and `listRowsAtScaleStaysUnderCeiling` guard `CatalogListRows.merge`'s path choice.
**Answer:** Fixed (user, 2026-12-11) — D-5: `merge` returns `MergePath`; T-1 asserts it in every run; their figures become `measure`s; US-2; STEP-1. `withinRatio` loses its only caller and is not ported.

### M-2 · major · Take the marker from `Test.current`, not a `fileID:` parameter
**Answer:** Fixed — D-2 reads `Test.current`'s `sourceLocation.fileID`; the `fileID:` parameters go; T-6 calls from `TimingRuleTests.swift` inside `withKnownIssue`.

### M-3 · major · Two copies of the wait/run/busy block in `perf.sh`
**Answer:** Fixed — D-10 `perf_step <name> <fn>`, with `go-perf` and `swift-perf` as callers.

### M-4 · major · Share `personRow` and `SplitMix` through a fixtures file
**Answer:** Fixed — `CatalogListMergeFixtures.swift` (`catalogListPersonRow`, `SplitMix`), Codebase fit, STEP-1.

### M-5 · minor · `measure` checks the marker and Go's `Measure` does not
**Answer:** Fixed — mirrors Go: only `within` checks (D-2). `PVProvenanceSheetLayoutTests` keeps its name and file.

### M-6 · minor · Next adds misreads the idea file; `withinRatio` has one caller
**Answer:** Fixed — Next adds: none named; `withinRatio` not ported (Out).

### M-7 · minor · One perf-script list; `swift_changed` has one caller
**Answer:** Fixed — D-9: one `perf_scripts` array in `perf.sh`; the Swift test is inline; no `swift_changed`.

### M-8 · minor · The Swift `test-clock` pattern misses common forms
**Answer:** Fixed — D-12 takes the reviewer's pattern.

### X-1 · blocker · Who sets `PROVENENCIA_PERF` for `swift-perf`
**Answer:** Fixed — D-1: `swift-perf` always passes `TEST_RUNNER_PROVENENCIA_PERF=1` and copies the log variables when set; STEP-5, STEP-8 and the manual check run it bare.

### X-2 · blocker · `test`, `what` and the printed lines
**Answer:** Fixed — D-6 (every printed line; `what` is fixed and never carries the run size), D-7 (`test` = file name without `.swift` / name without `()`).

### X-3 · major · The layout test and the `Timed` API under `@MainActor`
**Answer:** Fixed — D-3 (synchronous, not actor-isolated, closures not `@Sendable`); the macOS table says how the layout test reads its heights.

### X-4 · major · What happens when the marker fails; how T-6 reads the text
**Answer:** Fixed — AC-3.4 (the work still runs once); T-6 uses `withKnownIssue … matching:` and a named `Timed`.

### X-5 · major · Suite check and file listing
**Answer:** Fixed — D-8 (the folder only, none → AC-3.6 before `xcodebuild`, the `(struct|class) <Name>\b` match on a non-comment line).

### X-6 · major · Order and failure paths in `perf.sh`
**Answer:** Fixed — D-9 (per-step macOS SKIP, a failed `swift-build` skips `swift-perf`), D-10 (a busy wait skips only its own step; the after-run line in `perf_step`); AC-4.4 names both SKIP lines.

### X-7 · major · The perf-script list for Swift
**Answer:** Fixed — as M-7.

### X-8 · minor · The large write's `+ 5` ms slack
**Answer:** Fixed — moot: the large write is a path assert (M-1).

### X-9 · minor · Retry slow rule, `at` format, append
**Answer:** Fixed — D-3 (3 first or 7 retry when a sample's first run is over 5 s), D-7 (`at` format, file created when missing); T-5, T-7.

### X-10 · minor · Qualified names of the moved helpers
**Answer:** Fixed — as M-4.

### X-11 · minor · Checks off a Mac
**Answer:** Fixed — Steps open with the Mac line; Stop condition "not on the user's Mac at STEP-5".

## Round 2

Maintainability (opus): every round-1 answer is in the plan; no new blocker. Verdict Fits. Two notes below the bar, not answered: T-1 partly repeats `listRowsMergeMatchesMergeSorted`'s cases; `SplitMix` is general but sits in a feature-named fixtures file.

### X-12 · major · STEP-5 expects 3 tests; there are 4
**Answer:** Fixed — STEP-5 says 4; Scale counts two budgets and seven `measure`s.

### X-13 · major · Six `what` strings unnamed
**Answer:** Fixed — the macOS table names every `what`.

### X-14 · major · `swift-build`'s command and the idle wait
**Answer:** Fixed — D-9 names `run swift-build scripts/test.sh swift-build`; D-10 says the 60 s wait covers the tails and a still-busy wait asks the user, as today.

### X-15 · minor · AC-4.4 and D-9 on off-macOS failures
**Answer:** Fixed — AC-4.4 lists both failures.

### X-16 · minor · `--base HEAD` needs a clean tree
**Answer:** Fixed — STEP-6 and manual check 4 say to commit first.

### X-17 · minor · Small `PerfTest` choices
**Answer:** Fixed — D-6 (budget in whole ms, over is greater than), D-2 (no running test records the issue), AC-3.4's text has no ellipsis. `decide` owning the run counts is pinned by T-2 to T-5.

### X-18 · minor · Merge path details
**Answer:** Fixed — D-5 (`.onePass` whenever `mergeSorted` runs), T-1 (write shapes), STEP-1 (callers move with the fixtures).

### X-19 · minor · "Alone" has no check
**Answer:** Fixed — the overlap Stop condition goes; `-parallel-testing-enabled NO` (D-8) is the mechanism, and no Swift Testing output shows overlap to check.

### X-20 · minor · STEP-9 is large
**Answer:** Declined in part — docs-only edits with each file named; `completed.md`'s path is now spelled out.

## Cost
Plan: 4,729 words at round 1, 5,254 after round 2 (+11%), trimmed to 5,121 at the verdict (+8%) (check-plan-docs info line). Over the 4,500 budget, under the 5,500 warning: the user's M-1 answer added a story, a step and a test.

| Round | Reviewer | Model | Tokens |
| --- | --- | --- | --- |
| 1 | maintainability | opus | 150k |
| 1 | executability | sonnet | — |
| 2 | maintainability | opus | — |
| 2 | executability | sonnet | 145k |
