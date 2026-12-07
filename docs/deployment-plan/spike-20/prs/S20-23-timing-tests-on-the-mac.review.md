# Review — S20-23 Timing tests run on the Mac, and CI checks no time

**Verdict:** Fits with changes (round 2) / Not ready → fixed; every finding answered, no blocker open
**Rounds:** 2, the cap. **Reviewers:** maintainability (general-purpose agent), executability (general-purpose agent, the implementing model).

## To user

- **M-1 — count the busy-place writes from their effect report, not a new reprojection counter.** It rewords Batch 8's rule "A guard on an algorithm counts, it does not time". **Answer (user, 2026-12-07):** use the report. D-6 and the map's rule say so.
- **M-2 — the kinship and recordlinks algorithm guards would lose their only check on CI.** **Answer (user, 2026-12-07):** count them now. D-13.

## Writer's own calls

- **The planned size of the PR** is over the plan-pr limits (11 steps, about 5,000 words), because the user asked for the four parts in one PR (2026-12-07).
- **D-13 checks growth, not a number:** the count at `n` against the count at `n/2`, so no per-test bound is invented. `TestLinesValueSize`, `TestCapLines`, `TestValidateDocCapBeforeCrossing` and `TestEncodeJPEGOversized` stay timed: their cost is in a cap function or the codec, where no counter in this PR sees it.
- **Ratios are re-set too (D-11)**, at 1.25 × the Mac's largest median ratio, because only one of the four `7/4` sites records a pre-CI value.
- **Benchmarks lose the two same-graph metrics** instead of keeping a paired helper: `TestSameGraphPerf` records the same figures in the history.

## Round 1

### M-1 · blocker · A reprojection counter beside what every write already reports
`touchedIDs` over `Effects` (`core/database/promotealign/listmerge_test.go`) is the app's `touchedHandles`; `TestLocateReportsNoOtherLocationAtThePlace` already guards this way.
**Answer:** To user → Fixed. D-6 counts `touchedIDs`; `searchindex.Reprojected` is gone; `evidencelayertest` `Records.Effects` lets the Records helpers report it.

### M-2 · blocker · Algorithm guards outside `promotealign` stay timed, against Batch 8's rule
`kinship` and `recordlinks` tests name the work they rule out.
**Answer:** To user → Fixed. D-13: `kinship.Work`, `recordlinks.Work`, `perftest.Linear`; seven tests keep their names and run in every run.

### M-3 · major · Benchmarks lose their one-call timer, and D-12 would flag the next one
**Answer:** Fixed. `perftest.Since`; `BenchmarkPlaceMesh` in §4 and STEP-5; D-12's message names it.

### M-4 · major · The touched-row count in the matched `what`
**Answer:** Fixed. `Timed.Count` and the record's `count` field; `what` stays stable.

### M-5 · major · Two ways to count work in `graphcache`, with no rule for which
**Answer:** Fixed. D-7 states which counter answers which question; STEP-11 puts it in the go-tests rule; moving the per-graph hooks is an Out line in the idea file.

### M-6 · major · The rename sweep skips idea files; `selects.go`'s package doc goes false
**Answer:** Fixed. STEP-6 and STEP-11; the DoD's sweep covers `docs/` outside the deployment plans.

### M-7 · minor · Log-only timings never reach `go-perf`
**Answer:** Fixed with X-2: renamed `…Perf`, they call `Measure`.

### M-8 · minor · Facts stated twice
**Answer:** Fixed. **Builds on** points at §4's precedents; the ACs and tests point at D-6.

### X-1 · blocker · A relative history path
**Answer:** Fixed. D-8: `--path-format=absolute`; an unopenable log fails the test (T-5).

### X-2 · blocker · Log-only timings and AC-4.1
**Answer:** Fixed. Renamed `…Perf` (Renames).

### X-3 · major · `placeentries_test.go` uses a deleted helper
**Answer:** Fixed. §4 and STEP-5; it calls `perftest.Since`.

### X-4 · major · `Measure` cannot replace `sameGraphBudget` in the benchmark
**Answer:** Fixed. The two metrics go (Deletes).

### X-5 · major · Count windows unspecified
**Answer:** Fixed. Go core **Count windows**; the forget bound is an expression.

### X-6 · major · `n` at the ordinary size
**Answer:** Fixed. D-3: `busyPlaceEvents()` and `Size` in `newLargeFixtureWith`; D-6 defines `rows`.

### X-7 · major · The split of `TestCraftedEventPlaces`
**Answer:** Fixed. Go core **The split**.

### X-8 · major · D-11's reach and the ratios
**Answer:** Fixed. D-11 covers every `Within` and `WithinRatio`, ratios by their own rule; STEP-10 names every file that calls them.

### X-9 · minor · The `test-clock` rule's fields
**Answer:** Fixed. D-12.

### X-10 · minor · Gate details
**Answer:** Fixed. `--help` reads up to `set -uo pipefail`; D-10 on a failed `sysctl`; the timeout and stop condition are stated together.

### X-11 · minor · Paths and counts
**Answer:** Fixed. Full `completed.md` path; `bench_test.go`'s comment in STEP-4.

## Round 2

Round 2's blockers were in text new in round 1 (D-6's windows, D-13); each is fixed by rewriting the Decision it names. Round 2 is the last round, so these fixes are not re-reviewed by an agent.

### M-9 / X-13 · blocker · `recordlinks.Work` counted calls, so the cap tests could not fail
**Answer:** Fixed. D-13: `Work` counts link pairs and property keys compared; each over-the-cap call asserts its count within the cap's knob (`MaxPairWork`, `MaxReadWork`); STEP-3 proves it with a throwaway edit that skips the cap.

### M-10 / X-14 · blocker · `TestSiblingsParentBound`'s work is not where the counter is
**Answer:** Fixed. It stays timed as `TestSiblingsParentBoundPerf`; `Linear` fails on a zero count (T-6).

### M-11 · blocker · Two ways to check a ratio
**Answer:** Fixed. D-5: every ratio is `WithinRatio`, the cross-fixture one included; D-11's ratio rule covers it.

### X-12 · blocker · Verify mode's rebuild inflates the counts
**Answer:** Fixed. D-7: `verifyIfSet` runs `Verify` inside `workcount.Paused`; T-13.

### X-15 · major · Where `Linear` goes in the recordlinks tests
**Answer:** Fixed by M-9: no `Linear` there; `During` wraps only `Lines` or `Pairs`.

### X-16 · major · Compose-all and clear-portrait windows
**Answer:** Fixed. Count windows.

### X-17 · major · `Size` inside `newLargeFixtureWith` shrinks the benchmarks
**Answer:** Fixed. D-3: `Size` at the tests' call sites; benchmarks keep full sizes.

### X-18 · minor · Window setup, `runWrite`'s type, computed budgets, results under repeated runs
**Answer:** Fixed. Count windows (one item, `promoteInto`, `runWrite[struct{}]`); D-5; D-4's last sentence.

### X-19 · minor · Gate variables, load parsing, commit and dirty, report ordering
**Answer:** Fixed. Gate; D-8's `PROVENENCIA_PERF_DIRTY`; D-9 orders by `at`; D-10's parse. The long country writes run 3 then 7 times (D-4).

### Below the bar (writer)
- `Records.Effects` beside `Reported` keeps `SummaryDeps` twice; replacing `Reported` touches 12 reads in 4 files outside this PR's work, so it stays.
