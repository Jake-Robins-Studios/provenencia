# Performance tests

**Status:** idea only, not on the roadmap. Raised by the user on 2026-12-03, after S17-07's CI run failed `TestSameGraphBudgets/persons=4000`. The check "proposal after a promote on its graph, against 1.75 times a warm one" took 56.1 ms against a budget of 55.9 ms. In the same run, the second ratio check used 31.2 ms of a 72.6 ms budget. On the user's Mac both ratios sit near 1.2. The question: should time budgets have shared test infrastructure, so that one noisy sample on a CI runner cannot fail a PR, and a real slowdown still does?

## What exists today

- `core/database/databasetest/budget.go`: `Fastest(n, run)` is the least of n runs. `Since(call)` times one call. `Collected(n, setup, read)` runs setup outside the time, then a GC, then the timed read. `Warm(read)` is one warm-up call plus `Collected(5, …)`. `WithinBudget(t, what, got, budget)` logs the time, fails when it is over, and skips the check in graph-cache verify mode.
- About 25 test files time something. Most use the helpers above. Some still time with `time.Since` by hand, for example `core/raster/raster_test.go` and several `*_bench_test.go` files.
- Budgets come in two kinds:
  - **Absolute**, such as Promote's 2.5 s cold and 150 ms warm (S11-21 D-1), and the Person page budgets.
  - **Ratio**: one figure against another taken in the same run. `TestSameGraphBudgets` holds 1.75 times warm. `sameGraphBudget` already takes the two figures in pairs, five times, and keeps the fastest of each, so load affects both sides of the ratio.
- CI runs every timing test inside the ordinary `go test ./api/... ./core/...` on a `blacksmith-4vcpu` Ubuntu runner, beside every other package's tests. Nothing marks a test as a timing test. Nothing runs timing tests alone, or uses `-short`.
- The budget fixtures are each built by hand: Promote's `realisticShape`/`bulkCanon`, the Person page fixtures, `citationrender/scale_test.go`. Whether a fixture matches the map's **Scale** is checked only in review ("a deferral is not a measurement", ship-pr).

## What went wrong in the S17-07 run

The check already kept the fastest of five runs. A single slow sample still failed it, because the margin was 0.4% and one side of the ratio landed on a slow moment that the other side missed. More runs help only up to a point. The decision rule matters more than the number of samples.

It happened again on the Mac on 2026-12-04, during S17-19's first fix round (#1153), which does not touch `promotealign`. A `check-pr` run failed the same subtest, `persons=4000`, at 42.5 ms against a 39.4 ms budget. The next run passed with no code change. In the same session, a hand-run `go test` timed out in `promotealign` `TestHouseholdBudgets` at the 600 s package limit while other jobs loaded the CPU. So the noise is not only on CI runners: a busy Mac also fails these budgets.

A third case came up on 2026-12-06, during S18-30 (#1175), which does not touch `conclusionsummaries`. `TestCraftedEventPlaces/4,000_places` takes about 323 s by itself on `main`, more than half of Go's default 600 s per-package timeout. A `check-pr` run that shared the Mac with other test runs went over that timeout and failed both `go-test` and `go-verify`. The next run, on an idle machine, passed. This is not a budget miss. One test's own running time leaves the package so little headroom that machine load decides whether the gate passes. `check-pr.sh` runs `go test` with no `-timeout`, so it gets the default.

A fourth Go case came up on 2026-12-07, in CI for S20-01 (#1195), which does not touch `persondetail`. `TestTimelineBudgets/warm` took 66.3 ms against its 50 ms absolute budget on the runner. On the user's Mac it reads in about 19 ms on both the branch and `main` (three runs each), so the runner, not the code, missed the budget. It is the case the open question "should absolute budgets run on CI at all" is about.

A fifth Go case came up on 2026-12-07, in CI for S19-02 (#1196), whose only Go change was `core/version.go`. Two tests failed in one run. `TestTimelineBudgets/warm` took 64.1 ms against its 50 ms budget, and `promotealign` `TestListMergeMatchesReload/busy_place` failed too. Both passed in four `check-pr` runs on the user's Mac the same day and in the PR's first CI run, so the runner, not the code, missed the budgets. `TestTimelineBudgets/warm` has now failed CI twice in one day.

A sixth Go case came up on 2026-12-07, in CI for S20-02Q (#1197), which touches neither package: `TestTimelineBudgets/warm` at 55.7 ms against 50 ms, and `TestListMergeMatchesReload/busy_place` W4 at 310 ms against 250 ms. Both subtests are now skipped with `t.Skip` (user, 2026-12-07), so CI stops failing on them until this idea is taken up. Skipping `busy_place` also skips its check that the merged lists equal a reload at a busy place; the `realistic` case still runs that check. Re-enable both when this idea lands: `rg -n 'disabled 2026-12-07' core`.

A Swift case came up on 2026-12-03, during S18-12 (#1113), which does not touch list merging: `CatalogListMergeTests.listRowsLargeWriteTakesTheOnePass` failed once on the gate and passed on the next run.

## Possible shape

A small package of shared timing utilities, such as `core/internal/perftest` or an extension of `databasetest/budget.go`, so it can serve packages without cgo too. A test file would then state what it measures and its budget. It would no longer pick a sample count and a statistic itself.

Ideas to weigh, most promising first:

- **Retry only on a fail, with more samples.** Measure as today. If the figure is over budget, measure again with more runs, for example 3× as many, and fail only if that is over too. A clear pass costs nothing extra. A real slowdown still fails twice. A noisy sample gets a second chance. This alone would probably have passed S17-07's run.
- **Median or trimmed mean in place of the fastest.** The fastest of n hides a slowdown that only shows under some load. A median of 7 to 9 runs is steadier for ratio budgets. Pick one statistic per budget kind and document it in the helper, not in each test.
- **Ratio helper.** `WithinRatio(t, what, numerator, denominator func(), ratio)` would hold the interleaving that `sameGraphBudget` does by hand (pairs, GC between, a statistic for each side). The next ratio budget would then get it for free.
- **A margin band.** Report "over by under 5%" as a warning in the log, not a failure, and fail beyond that. The risk is that a slow creep stays inside the band. It could pair with the retry rule: a fail in the band retries, a fail beyond it fails at once.
- **Mark timing tests.** A name suffix or a helper call (`perftest.Budget(t)`) would let CI run them in their own step, after the other tests, so they do not share the runner with parallel package tests. It would also let `check-pr` report their times in one place. `go test -run 'Budgets$'` already nearly works by name.
- **Record times over runs.** CI could write each budget's figure to the job summary. A slow creep would then be visible before it fails. This is the same idea as the ship log's Cost table, applied to the code.
- **Fixtures at Scale.** Shared builders for the map's Scale shapes (persons, events with one large place, households, one large organization), so a budget test states the Scale it holds and review does not have to check it by hand. Promote's `realisticShape` and `largeOptions` are the starting point. `bulkWriter` and `graphcachetest.Canon` could share one writer.
- **Keep slow scale tests inside the package timeout.** A test whose own run takes minutes, such as `TestCraftedEventPlaces/4,000_places`, could be made faster (a smaller fixture that still exercises the crafted-catalog cap, or a shared built fixture), moved behind the timing-test mark above so it runs in its own step, or given an explicit `-timeout` in `check-pr.sh` and CI. Raising the timeout alone only hides the cost. `check-pr` could also print each package's time, so a package creeping toward the limit is visible before it fails.
- **Calibrate absolute budgets to the machine.** Scale an absolute budget by a reference loop timed on the same runner. This is less important if ratio budgets replace absolute ones where they can.

## Budgets the organization work has none of

From the [2026-12-07 app-wide audit](../deployment-plan/spike-20/app-audit.md) (L16), parked 2026-12-07. Spike 17 shipped these paths with no timing test:

- the Organizations list and an organization search at 2,000 organizations;
- Promote's Done on a census Source of 60 household graphs;
- un-promoting a hub, a person or an organization with hundreds of links ([what it costs today](performance-possibilities.md#un-promoting-a-hub-and-a-new-spelling-on-a-busy-organization));
- a person's Timeline where every one of 20 organizations has events inside the membership window ([`person-page-performance.md`](person-page-performance.md#the-timeline-reads-each-organization-apart-audit-l3)).

They fit the shared fixture at a map's Scale described above.

## Open questions

- Is a retry an honest test, or does it hide a real regression that is intermittent? Using more samples, not the same count again, is what makes it a measurement and not "run it again and hope". It fits the rule against repeat runs for flaky tests only if the retry rule is written into the helper and applies to every budget.
- Should absolute budgets run on CI at all, or only in `check-pr` on the Mac, where the Swift side is already gated?
- Does anything on the Swift side need budgets? `macos/ProvenenciaTests` has none today.
- How far to migrate: move every existing budget test onto the helpers in one pass (a same-pass cleanup), or only the ratio tests?
