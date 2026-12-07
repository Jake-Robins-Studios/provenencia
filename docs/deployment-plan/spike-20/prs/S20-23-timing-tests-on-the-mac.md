# S20-23 — Timing tests run on the Mac, and CI checks no time

**Status:** Draft
**Spike / slice:** Spike 20 · Slice 8 — Timing tests
**Map row:** [`../deployment-plan.md`](../deployment-plan.md#pr-map)
**Brief:** — (no chrome change: tests, the gate script and engine counters only)
**Board:** —
**Depends on:** —
**Blocks:** —
**Branch:** `s20-23-timing-tests-on-the-mac`
**Version bump:** patch — the engine gains counters a researcher cannot see, as a behavior-preserving rework ([`docs/versioning.md`](../../../versioning.md))
**Skills to load:** none of the layer skills apply; read [`.agents/skills/review-pr/lenses/performance.md`](../../../../.agents/skills/review-pr/lenses/performance.md) for what a budget guards
**Rules that bind:** `.cursor/rules/go-tests.mdc`
**Context:** [`docs/ideas/performance-tests.md`](../../../ideas/performance-tests.md#direction-user-2026-12-07) (the direction and the five failures that led to it); working rules (Batch 8): "Time is checked on the Mac, once, alone", "A guard on an algorithm counts, it does not time", "One decision rule for every budget, in one helper"
**Planned:** 2026-12-07 against `origin/main` @ `36a9f01`
**Review:** — (not reviewed yet)

### Implementer — read this first

1. **This file is the whole task.** Read it top to bottom before you change code. Then read every file under **Current state** and load every skill under **Skills to load**.
2. **Check the base.** Compare `main` with the **Planned** commit. If a file under **Current state** has changed so a row is no longer true, stop and report which rows.
3. **Decisions are made.** Do not reopen a **Decision** or a **Scope** line, and do not swap in a design you like better. If one cannot work, stop: say which ID it is, what you found (path, line, output), and what you would need. Do not improvise around it.
4. **Do only In.** Out stays out, even when it is one line away. Do not refactor, rename, or tidy code the plan does not name.
5. **Work the Steps in order.** Run each step's check before you start the next. A failing check is fixed in that step.
6. **Hit a Stop condition → stop.** Report it. Do not work around it.
7. **Done is the Definition of done.** Report each box with its evidence: the command and its result, the test name, or the manual check you ran.
8. **Docs-only lines in the DoD are part of the PR.** Do not skip them.

---

## 1. Objective

Time budgets stop failing PRs that do not touch the code they time. Every Go timing check moves onto one helper package and runs at full size only in a new `go-perf` step of `scripts/check-pr.sh`, on the user's Mac, one package at a time. The ordinary `go test` runs (CI and the Mac) run the same tests on a small fixture and check no time. Budgets that guard an algorithm ("does not reproject the city's 2,000 events") become counts of work, checked in every run. Each measured figure is recorded, so a slow creep shows before it fails.

**Why now.** Five budget failures between 2026-12-03 and 2026-12-07 hit PRs that did not touch the timed code: three on the CI runner, two on a busy Mac ([the idea file](../../../ideas/performance-tests.md#what-went-wrong-in-the-s17-07-run)). The user chose the direction on 2026-12-07 and asked for all four parts in one PR.

**What stays.** What every test asserts about results. The `go-test` and `go-verify` steps and both CI steps, with the same commands. The Swift tests. Benchmarks. `AllocsPerRun` guards.

## 2. User stories

**US-1.** As a contributor, when my PR does not touch timed code, CI and the ordinary gate steps never fail it on time.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-1.1 | `go test -tags fts5 ./api/... ./core/...` with `PROVENENCIA_PERF` unset, on any machine | No test fails on a time. A `perftest.Within` call runs its work once and logs `<what>: <d> (budget <b>, not checked outside go-perf)` |
| AC-1.2 | Same run, a timing test whose fixture shrinks | The fixture is built at its small size (500 persons in `promotealign`, 200 places in `TestCraftedEventPlacesPerf`) |
| AC-1.3 | `.github/workflows/go-test.yml` | Runs the same two `go test` steps as today; no step sets `PROVENENCIA_PERF` |

**US-2.** As the user, `check-pr` on my Mac times every budget alone, at full size, with one rule.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-2.1 | `scripts/check-pr.sh` on macOS | After `localizable-built`, a `go-perf` check runs `go test -run 'Perf$' -p 1` with `PROVENENCIA_PERF=1` and prints `PASS  go-perf` or `FAIL  go-perf` |
| AC-2.2 | `check-pr.sh` off macOS | Prints `SKIP  go-perf  not macOS` and adds `go-perf (needs macOS)` to the failures, as `xcode-test` does |
| AC-2.3 | A budget whose median of 7 runs is over it, and whose median of 21 runs is under it | The test passes; the record says `"retried": true` |
| AC-2.4 | A budget whose medians of 7 and of 21 runs are both over it | The test fails with `<what> took <median21>, over the <budget> budget (median of 21 runs after a median of 7 of <median7>)` |
| AC-2.5 | `go-perf` fails while the one-minute load average before it was above half the logical cores | check-pr prints `go-perf: the Mac was busy (load <l> on <n> cores); run check-pr again when it is idle` under the FAIL lines, and still exits 1 |
| AC-2.6 | `perftest.Within` called from a test whose top-level name does not end in `Perf` | The test fails at once: `<name>: a timing test's name ends in Perf, so go-perf runs it` |

**US-3.** As the user, a guard on an algorithm fails wherever the algorithm regresses, with no clock.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-3.1 | Locating an event at a busy place of `n` events (500 in the ordinary run, 2,000 in go-perf) | `searchindex.Reprojected` grows by fewer than `n/10` during the write |
| AC-3.2 | The same count with a write changed to reproject every event at the place | The test fails, naming the count and the bound |
| AC-3.3 | The ten guards of D-6, in the ordinary run on any machine | Each asserts its count and no time |

**US-4.** As the user, I see each budget's figure beside its last figure on `main`.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-4.1 | `go-perf` ran | `<git common dir>/provenencia-perf.jsonl` gains one JSON line for each `Within`, `WithinRatio` and `Measure` call, with the fields in D-8 |
| AC-4.2 | check-pr finishes (PASS or FAIL) after `go-perf` ran | It prints the `perf-report.py` table: test, what, figure, budget, the figure at the newest recorded ancestor of the base, and the change in percent; `—` where no ancestor was recorded |

## 3. Scope

| In | Covered by |
| --- | --- |
| `core/perftest` and `core/workcount` packages | STEP-1, AC-1.1, AC-2.3–2.6 |
| Five engine counters, and `identityclaims`' read hook moved onto `workcount` | STEP-2, AC-3.1 |
| Every Go timing check moved onto `perftest`, named `…Perf`, helpers in `databasetest` and `catalogsessiontest` replaced | STEP-3 to STEP-6, AC-1.1, AC-1.2 |
| Ten algorithm guards turned into counts | STEP-7, AC-3.1–3.3 |
| `go-perf` in `check-pr.sh`, `scripts/perf-report.py` *(new)*, the load check | STEP-8, AC-2.1, AC-2.2, AC-2.5, AC-4.1, AC-4.2 |
| A `check-patterns.py` rule against a hand-rolled test clock | STEP-9 |
| Every absolute budget re-set from Mac medians (user, 2026-12-07) | STEP-10 |
| Guidance, the idea file, the map | STEP-11 |

| Out | Home |
| --- | --- |
| The Swift timing tests (`Timing.swift`, `CatalogListMergeTests`, `L10nResolutionTests`) | [`docs/ideas/performance-tests.md`](../../../ideas/performance-tests.md) (user, 2026-12-07: Go only) |
| Benchmark functions (`Benchmark…`): they run only with `-bench` | not planned; they change only where a helper they call is deleted (STEP-4) |
| Change-point detection over the history file, an A/B run with `benchstat` | [`docs/ideas/performance-tests.md`](../../../ideas/performance-tests.md) |
| Budgets for the organization paths (audit L16) | [`docs/ideas/performance-tests.md`](../../../ideas/performance-tests.md#budgets-the-organization-work-has-none-of) |
| Shared fixtures at the map's Scale | [`docs/ideas/performance-tests.md`](../../../ideas/performance-tests.md) |
| A self-hosted Mac runner | [`docs/ideas/performance-tests.md`](../../../ideas/performance-tests.md) |

## 4. Current state

| Area | Where | Today |
| --- | --- | --- |
| Timing helpers | `core/database/databasetest/budget.go` `Fastest`, `Since`, `Collected`, `Warm`, `WithinBudget` | Fastest-of-n; `WithinBudget` skips in verify mode only. `//go:build cgo`, and it imports `graphcache`, so `core/locator` cannot import it (cycle) and the pure packages time by hand |
| Cold helper | `core/catalogsession/catalogsessiontest/catalogsessiontest.go` `Cold` | Fastest of n after `c.Graph().Drop()` and `catalogsession.WarmOnOpen`; returns a duration |
| Hand-made paired min | `core/database/promotealign/perf_test.go` `sameGraphBudget` | Interleaved after/warm, min of 5 each; also used by `bench_test.go` `BenchmarkLargeSourcePropose` |
| Verify-mode shrink | `core/database/promotealign/perf_test.go` `projectPersons` | 500 persons when `graphcache.VerifyMode()`; the only fixture that shrinks |
| `WithinBudget` callers (51 sites) | `api/ffi/handlers/provenance_records_test.go` `TestProvenanceRecordsScale`; `core/database/citationrender/scale_test.go` `TestRenderScale`; `core/database/sourcemetadata/sourcemetadata_test.go` `TestListWorkspacesCitationsScale`; `core/database/conclusionsummaries/eventplaces_cap_test.go` `TestCraftedEventPlaces` ("4,000 places"), `TestCraftedLifeOwners`; `core/database/conclusionsummaries/eventplacevote_test.go` `TestEventPlaceVoteCap`; `core/database/persondetail/claims_budget_test.go` `TestClaimsBudgets`, `detail_budget_test.go` `TestDetailBudgets`, `timeline_budget_test.go` `TestTimelineBudgets`, `caps_test.go` `TestCraftedFamily`, `TestCraftedMarriages`, `TestCraftedClaims`, `lifeline_test.go` `TestLifelineOrderLargeBudget`, `recordlinks_perf_test.go` `TestRecordLinksBudgets`; `core/database/promotealign/perf_test.go` `TestSameGraphBudgets`, `TestHouseholdBudgets`, `TestLargeSourceBudgets`, `TestBusyPlaceBudgets`, `TestMatchIndexApplyFanOut`, `TestCandidatesForgetFanOut`; `core/database/promotealign/listmerge_test.go` `TestListMergeMatchesReload` | All run in both `go test` steps on CI and on the Mac, four packages at once |
| Hand-rolled timing asserts (12 sites) | `core/database/conclusionsummaries/conclusionsummaries_test.go` `TestEventDatingManyAsOfs`; `core/locator/validate_test.go` `TestValidateDocCapBeforeCrossing`; `core/raster/raster_test.go` `TestEncodeJPEGOversized`; `core/kinship/kinship_test.go` `TestDeriveManyAssociations`, `TestDeriveManyDuplicateParentSteps`, `TestDeriveManyDuplicatesTimesGrandchildren`; `core/kinship/siblings_test.go` `TestSiblingsManyDuplicatesTimesChildren`, `TestSiblingsParentBound`; `core/recordlinks/recordlinks_test.go` `TestLinesWorkCap`, `TestLinesValueSize`, `TestPairsReadCap`, `TestCapLines` | `time.Since` against a literal, one run, checked even in verify mode |
| Log-only timings | `api/ffi/handlers/citations_test.go` `TestListCitationsByArtifactScale`; `api/ffi/handlers/metadata_test.go` `TestGetDraftMetadataBoardScale`, `TestGetDraftMetadataBoardSeedScale`; `core/database/conclusiondetails/conclusiondetails_test.go` `TestForEntityManyAsOfs`; `core/database/promotealign/perf_test.go` "search inputs and reindex" and the first part_of in `TestBusyPlaceBudgets` | `time.Since` and `t.Logf`, no check |
| Rows touched | `core/database/promotealign/perf_test.go` country subtests, `listmerge_test.go` `touchedIDs` | Logged as "N rows touched", never asserted |
| Reprojection | `core/database/searchindex/handles.go` `reprojectOn` | The one funnel for `ReprojectHandles` and `ReprojectChanged`; counts nothing |
| Node build | `core/database/graphcache/load.go` `(*Graph).readNodes` | The one place a node is built from rows; counts nothing |
| Place graph | `core/database/conclusionsummaries/compose.go` `buildPlaceGraph` | Counts nothing |
| Profiles | `core/database/promotealign/profiles.go` `(*profiler).subject` | Counts nothing |
| Candidate forget | `core/database/promotealign/canon.go` `forgetCandidates` | Counts nothing |
| Package hook | `core/database/identityclaims/bridgefile.go` `readCount`, `SetReadCounterForTest`, `countRead`; used by `core/database/promote/bridges_test.go` | A one-off package-level hook, the shape `workcount` replaces |
| Gate | `scripts/check-pr.sh` | No timing step; `--help` prints header lines 2–39; logs in `mktemp -d` |
| CI | `.github/workflows/go-test.yml` | Comment at the verify step says "budgets skip in this run, so the normal run stays" |
| Pattern gate | `scripts/check-patterns.py` `RULES` | No rule about clocks in tests |

**Precedent.** `projectPersons` (S18-41 D-5) is the small-fixture rule this PR generalises into `perftest.Size`. `core/database/conclusionsummaries/export_test.go` `ListQueryCount` with `TestPersonListQueryCountIsConstant` is the count-instead-of-time precedent. `core/database/searchindex/inputs_test.go` `TestLocateReportsNoOtherLocationAtThePlace` (S18-40Q) already guards the busy-place locate by what the write reports. `check-pr.sh`'s `xcode-test` branch is the shape for a macOS-only check.

## 5. Decisions

| ID | Decision | Why | Rejected |
| --- | --- | --- | --- |
| D-1 | Time is checked only when `PROVENENCIA_PERF=1`. Outside it, `Within` and `WithinRatio` run each side once, log, and check nothing; `Measure` runs once. `perftest` does not read verify mode: `go-perf` unsets `PROVENENCIA_GRAPH_VERIFY` | Working rule (Batch 8) "Time is checked on the Mac, once, alone"; `perftest` stays a leaf with no `graphcache` import | Skipping in verify mode as today — CI's ordinary run still fails on time |
| D-2 | A timing test's top-level name ends in `Perf`. `Within` and `WithinRatio` fail the test when it does not (AC-2.6). `go-perf` selects with `-run 'Perf$'`. Rename: a trailing `Budgets`, `Budget` or `Scale` becomes `Perf`, otherwise `Perf` is appended (table in Go core) | The marker enforces itself and needs no list or lint | A grep that builds the `-run` list — a second place to keep in step |
| D-3 | `perftest.Size(full, small int) int` returns `full` only when `On()`. `projectPersons` and `busyPlaceEvents` use it with 500; `TestCraftedEventPlaces`' "4,000 places" subtest becomes `TestCraftedEventPlacesPerf` with `Size(4000, 200)` (the cap is 20). No other fixture shrinks | These are the fixtures that already shrink, or that took 323 s alone | Shrinking every crafted fixture — their sizes are part of the cap assertions |
| D-4 | The statistic is the median of 7 runs, each run `Setup` (untimed), `runtime.GC()`, then the timed `Run`. `Warm: true` adds one untimed `Run` first. Over budget → the median of 21 runs decides | Working rule (Batch 8) "One decision rule for every budget, in one helper"; a retry with more runs measures instead of hoping | Fastest-of-n — hides a slowdown under load; a plain second try |
| D-5 | `WithinRatio` runs numerator and denominator in 7 interleaved pairs, takes each side's median, and checks `num ≤ ratio × den`; over → 21 pairs decide. `sameGraphBudget` goes. A ratio against a figure from another fixture (16,000 against 4,000 persons) uses `Within` with the budget computed from a `Measure` | One home for the interleaving | Keeping `sameGraphBudget` beside the helper — a second mechanism |
| D-6 | These ten budgets become counts, asserted in every run, and lose their time check: `budgetJoinOntoCity`, `budgetLocateAtCity`, `budgetUnpromoteAtCity`, `budgetDeleteLocationAtCity`, `budgetSecondPartOfAtCity` (each: `searchindex.Reprojected` grows by `< n/10`, `n` the busy place's events); `budgetClearPortraitAtCity` (`graphcache.NodesBuilt` `< n/10`); `budgetComposeAll` (`conclusionsummaries.PlaceGraphsBuilt` `< rows/10`, `rows` the rows composed); `ceilingEditEventOf500` (`promotealign.ProfilesMade` `≤ 2 × 501`); `ceilingEditFatherOf2000` (`ProfilesMade` `< 2000/10`); `ceilingForgetCandidates` (`promotealign.CandidateKeysChecked` `≤ 2 × held keys`, held keys = Subjects held × 7 in its fixture). Every other budget stays a time | Working rule (Batch 8) "A guard on an algorithm counts, it does not time"; each comment names the work it guards; a tenth of the fan-out fails the regression by an order of magnitude | Exact counts — they pin today's implementation; keeping both a count and a time — two checks of one thing |
| D-7 | Counters are `*workcount.Counter` package variables in the package that does the work, always counting (one atomic add). `identityclaims`' `readCount` hook becomes `identityclaims.FilingReads` | One mechanism; no test can forget to stop a hook; no test calls `t.Parallel` (none in the repo) | A per-graph counter (`SetQueryCounterForTest`) — the counted graphs are built inside the write; a hook per package |
| D-8 | When `PROVENENCIA_PERF_LOG` is set, every figure `perftest` decides on appends one JSON line: `commit`, `dirty`, `at` (RFC 3339), `test` (`t.Name()`), `what`, `ns`, `budget_ns` (0 for `Measure`), `ratio` (0 unless `WithinRatio`), `den_ns`, `runs`, `retried`. check-pr sets the log to `$(git rev-parse --git-common-dir)/provenencia-perf.jsonl` | One file for every worktree, outside the tree, never committed | A file in the repo — it would be committed or need an ignore rule; `~/Library` — not shared across checkouts by name |
| D-9 | `scripts/perf-report.py` *(new)* `--log <file> --commit <sha> --base <ref>` prints AC-4.2's table for the latest record of each `test`+`what` at `--commit`, against the newest record whose commit `git merge-base --is-ancestor` puts under `--base`. It never fails the gate (exit 0; 2 on bad arguments) | Creep is information, not a gate | Failing on a 10% creep — the noise of one Mac run |
| D-10 | Before `go-perf`, check-pr reads `sysctl -n vm.loadavg` (first number) and `sysctl -n hw.logicalcpu`. On a `go-perf` FAIL with load above half the cores, it prints AC-2.5's line. The gate still fails | The two Mac failures were a busy machine; the message says which kind of failure it is | Passing on a busy machine — the gate must answer no |
| D-11 | Every absolute budget is re-set to 2.5 × the largest of three `go-perf` medians on an idle Mac, rounded up to 10 ms under 1 s and to 100 ms above, never under 5 ms (user, 2026-12-07). Each budget's comment becomes one line: the median, the date, `2.5 ×`; the raise histories go. Ratios go back to their pre-CI values: `7/4` → `3/2`, the 16,000-against-4,000 scale `5/2` → `2` | The user's answer; the histories record CI raises that no longer apply | Keeping today's values |
| D-12 | `check-patterns.py` gains rule `test-clock`: an added `time.Since(` in a `*_test.go` under `core/` or `api/`, outside `core/perftest/` *(new)*, is a finding: "time a test through `core/perftest`" | Keeps the next timing test on the helper | Grepping `time.Now()` too — false hits on deadlines (`harness_test.go`) |

**Rules this plan bends.** `.cursor/rules/go-tests.mdc` says the large-project timing tests run in verify mode on 500 persons because verify mode shrinks them; after this PR they shrink outside `go-perf` (D-3). The user chose the direction on 2026-12-07; STEP-11 updates the rule.

## 6. Design

### Codebase fit

| New *(this PR adds)* | Kind | Closest existing | Why not reuse or extend it |
| --- | --- | --- | --- |
| `core/perftest` *(new)* | package | `core/database/databasetest/budget.go` | cgo-only and imports `graphcache`, so `locator`, `kinship`, `recordlinks` and `raster` cannot use it; its timing helpers move here and are deleted there |
| `core/workcount` *(new)* | package | `identityclaims.SetReadCounterForTest`, `(*Graph).SetQueryCounterForTest` | The first is one package's hook; the second counts one graph, not graphs built inside a write. `identityclaims` moves onto `workcount` |
| `catalogsessiontest.ColdStart` *(new)* | helper | `catalogsessiontest.Cold` | Same work as a `Setup` func; `Cold` goes |
| `searchindex.Reprojected`, `graphcache.NodesBuilt`, `conclusionsummaries.PlaceGraphsBuilt`, `promotealign.ProfilesMade`, `promotealign.CandidateKeysChecked`, `identityclaims.FilingReads` *(new)* | counters | `core/database/promotealign/export_test.go` sizes | Sizes say what is held, not the work done |
| `scripts/perf-report.py` *(new)* | script | `scripts/check-patterns.py` (argument and git shape) | Nothing reads a history |
| `go_perf` in `check-pr.sh` *(new)* | gate step | `xcode_test` | Same macOS-only branch |

**Builds on.** `projectPersons` (S18-41 D-5), `ListQueryCount`, the `xcode-test` branch of `check-pr.sh`, `check-patterns.py` `Rule`.
**Deletes.** `databasetest.Fastest`, `Since`, `Collected`, `Warm`, `WithinBudget` and `budget_test.go`'s tests of them (`budget.go` goes if nothing is left); `catalogsessiontest.Cold`; `promotealign` `sameGraphBudget` and `projectPersons`; `identityclaims.readCount`, `SetReadCounterForTest`, `countRead`; the ten budget constants of D-6; every hand-rolled `time.Since` in the tests of §4; the go-tests rule's and `docs/catalog-caches.md`'s sentence that verify mode runs the timing tests on 500 persons.
**Next adds.** A new timing test is `perftest.Within` in a `…Perf` test; a new algorithm guard is a `workcount.New` in the working package. The Swift follow-up mirrors D-1, D-2 and D-4 in `Timing.swift`.

### Reach

None — no new path into the app's code; the counters only add.

### Scale

At the map's Scale (16,000 persons; a place of 2,000 events): `go-perf` builds the full fixtures, as the ordinary run does today; the ordinary run builds them at 500 persons and 500 events, and `TestCraftedEventPlacesPerf` at 200 places. A counter is one atomic add per counted unit: at most 40,285 adds in the largest write (the country observation), against that write's 17 s.

### Edges

- **Assumptions.** Counters are process-wide: a package's tests run serially (no `t.Parallel` in the repo), so `During` sees only its write. A test that starts goroutines doing counted work during `During` would over-count; `TestMatchIndexApplyFanOut`'s commit runs its `OnCommit` synchronously, which T-9 holds.
- **Neighbors.** A test named `…Perf` that calls only `Measure` runs in `go-perf` too, and is allowed. A subtest name ending in `Perf` does not count: the check reads the top-level name.
- **Removed inputs.** None — no data rule changes.
- **Real data.** The ten bounds in D-6 hold today's counts with ten times headroom at both sizes; STEP-7's check logs each count beside its bound.
- **Untrusted size.** None — test infrastructure; `perf-report.py` reads a file only check-pr writes and skips a line that does not parse.

### Schema

None — no catalog change.

### Go core

```go
// core/perftest (new): stdlib only. No cgo.
const (
    Env       = "PROVENENCIA_PERF"        // "1": go-perf
    LogEnv    = "PROVENENCIA_PERF_LOG"    // history file; unset: no record
    CommitEnv = "PROVENENCIA_PERF_COMMIT" // "<sha>" or "<sha>+dirty"
)
func On() bool
func Size(full, small int) int
type Timed struct {
    Setup func() // before each run, untimed; nil: none
    Run   func() // timed
    Warm  bool   // one untimed Run before the first
}
func Measure(t testing.TB, what string, m Timed) time.Duration
func Within(t testing.TB, what string, budget time.Duration, m Timed) time.Duration
func WithinRatio(t testing.TB, what string, ratio float64, num, den Timed) (n, d time.Duration)

// core/workcount (new): stdlib only.
type Counter struct{ /* name string; n atomic.Int64 */ }
func New(name string) *Counter
func (c *Counter) Add(n int)
func (c *Counter) During(fn func()) int64 // what Add added while fn ran
```

`Measure` records with `budget_ns` 0 and does not check the name. Ratio and budget messages are AC-2.4's form.

| Package | Change |
| --- | --- |
| `core/database/searchindex` | `var Reprojected = workcount.New("searchindex.reprojected")`; `reprojectOn` adds `len(ids)` after dedup |
| `core/database/graphcache` | `var NodesBuilt`; `readNodes` adds the nodes it returns |
| `core/database/conclusionsummaries` | `var PlaceGraphsBuilt`; `buildPlaceGraph` adds 1 |
| `core/database/promotealign` | `var ProfilesMade` (`(*profiler).subject` adds 1); `var CandidateKeysChecked` (`forgetCandidates` adds 1 per held key it checks) |
| `core/database/identityclaims` | `var FilingReads` replaces `readCount`; `countRead`'s call sites call `FilingReads.Add(1)` |
| `core/catalogsession/catalogsessiontest` | `func ColdStart(t testing.TB, c *database.Catalog) func()` *(new)*: drops the graph and calls `WarmOnOpen` |

Renames (D-2), top-level tests: `TestProvenanceRecordsScale`→`TestProvenanceRecordsPerf`; `TestRenderScale`→`TestRenderPerf`; `TestListWorkspacesCitationsScale`→`TestListWorkspacesCitationsPerf`; `TestCraftedLifeOwnersPerf`, `TestEventPlaceVoteCapPerf`, `TestEventDatingManyAsOfsPerf`; `TestClaimsPerf`, `TestDetailPerf`, `TestTimelinePerf`, `TestCraftedFamilyPerf`, `TestCraftedMarriagesPerf`, `TestCraftedClaimsPerf`, `TestLifelineOrderLargePerf`, `TestRecordLinksPerf`; `TestSameGraphPerf`, `TestHouseholdPerf`, `TestLargeSourcePerf`, `TestBusyPlacePerf`, `TestListMergeMatchesReloadPerf`; `TestValidateDocCapBeforeCrossingPerf`; `TestEncodeJPEGOversizedPerf`; `TestDeriveManyAssociationsPerf`, `TestDeriveManyDuplicateParentStepsPerf`, `TestDeriveManyDuplicatesTimesGrandchildrenPerf`, `TestSiblingsManyDuplicatesTimesChildrenPerf`, `TestSiblingsParentBoundPerf`; `TestLinesWorkCapPerf`, `TestLinesValueSizePerf`, `TestPairsReadCapPerf`, `TestCapLinesPerf`. `TestMatchIndexApplyFanOut` and `TestCandidatesForgetFanOut` keep their names: after D-6 they time nothing. The log-only timings keep their names and call `Measure`.

Cold reads become `perftest.Timed{Setup: catalogsessiontest.ColdStart(t, c), Run: read}`; warm reads `Timed{Run: read, Warm: true}`; `Collected(n, setup, read)` becomes `Timed{Setup: setup, Run: read}`.

### FFI

None — no RPC changes.

### macOS

None — no Swift changes.

### Strings

None — no user-facing copy.

### Gate

`scripts/check-pr.sh`: on Darwin, after `localizable-built`:

```bash
go_perf() {
  env -u PROVENENCIA_GRAPH_VERIFY CGO_ENABLED=1 PROVENENCIA_NO_SYNC=1 PROVENENCIA_PERF=1 \
    PROVENENCIA_PERF_LOG="$perf_log" PROVENENCIA_PERF_COMMIT="$perf_commit" \
    go test -tags fts5 -run 'Perf$' -p 1 -timeout 45m ./api/... ./core/...
}
```

`perf_log` and `perf_commit` (`git rev-parse HEAD`, `+dirty` when `git status --porcelain` is not empty) are set once before it; the load is read before it (D-10). After the PASS/FAIL line, check-pr prints `perf-report.py`'s output when `go-perf` ran. The header documents `go-perf` and drops the verify step's "500 persons" sentence; `--help`'s line range follows the header.

## 7. Steps

**STEP-1 — The two packages**
Files: `core/perftest/perftest.go`, `core/perftest/perftest_test.go`, `core/workcount/workcount.go`, `core/workcount/workcount_test.go` *(new)*.
Do: the API in Go core and D-1, D-2, D-4, D-5, D-8.
Check: `CGO_ENABLED=0 go test ./core/perftest/ ./core/workcount/` passes (T-1 to T-6).

**STEP-2 — Engine counters**
Files: the six packages in Go core's table; `core/database/promote/bridges_test.go`.
Do: add the counters (D-7); move `bridges_test.go` onto `identityclaims.FilingReads.During`.
Check: `CGO_ENABLED=1 PROVENENCIA_NO_SYNC=1 go test -tags fts5 ./core/database/...` passes.

**STEP-3 — Pure packages**
Files: `core/locator/validate_test.go`, `core/raster/raster_test.go`, `core/kinship/kinship_test.go`, `core/kinship/siblings_test.go`, `core/recordlinks/recordlinks_test.go`.
Do: each hand-rolled check becomes `perftest.Within` with today's limit; rename per Go core.
Check: `go test ./core/locator/ ./core/raster/ ./core/kinship/ ./core/recordlinks/` passes.

**STEP-4 — `promotealign`**
Files: `core/database/promotealign/perf_test.go`, `listmerge_test.go`, `bench_test.go`.
Do: move every timing onto `perftest` (D-3, D-4, D-5); `projectPersons` and `sameGraphBudget` go; the 16,000-person scale check is D-5's `Within` on a `Measure`; `bench_test.go` calls `perftest.Measure` where it called a deleted helper; the country subtests record their rows touched in the `what` (`"… (40,282 rows touched)"`). D-6's constants stay this step.
Check: `go test -tags fts5 ./core/database/promotealign/` passes with `PROVENENCIA_NO_SYNC=1`.

**STEP-5 — `persondetail`, `conclusionsummaries` and the rest**
Files: the `persondetail`, `conclusionsummaries`, `citationrender`, `sourcemetadata`, `conclusiondetails` and `api/ffi/handlers` test files of §4; `catalogsessiontest.go`.
Do: move every timing onto `perftest`; split `TestCraftedEventPlacesPerf` out (D-3); `ColdStart` replaces `Cold`; the log-only timings call `Measure`.
Check: `go test -tags fts5 ./api/... ./core/...` passes with `PROVENENCIA_NO_SYNC=1`.

**STEP-6 — Delete the old helpers**
Files: `core/database/databasetest/budget.go`, `budget_test.go`.
Do: per Deletes.
Check: `rg -n 'databasetest\.(Fastest|Since|Collected|Warm|WithinBudget)|catalogsessiontest\.Cold\b|sameGraphBudget|projectPersons' core api` prints nothing; `go vet -tags fts5 ./api/... ./core/...` passes.

**STEP-7 — Counts for the ten guards**
Files: `core/database/promotealign/perf_test.go`.
Do: D-6; each assertion logs `<what>: <count> (bound <b>)`; the ten constants go.
Check: T-9 to T-11 pass in the ordinary run and with `PROVENENCIA_PERF=1`; then, as a throwaway edit, make `reprojectOn` reproject every event at the place and see T-9 fail; revert.

**STEP-8 — The gate**
Files: `scripts/check-pr.sh`, `scripts/perf-report.py` *(new)*, `.github/workflows/go-test.yml` (comment only).
Do: §6 Gate, D-8 to D-10. The CI comment says budgets are checked only by `go-perf` on the Mac.
Check: `scripts/check-pr.sh` on the Mac prints a `go-perf` line and the report; `python3 scripts/perf-report.py --log /dev/null --commit HEAD --base origin/main` exits 0.

**STEP-9 — Pattern rule**
Files: `scripts/check-patterns.py`.
Do: D-12.
Check: a throwaway `time.Since(` added in a `_test.go` fails `python3 scripts/check-patterns.py`; reverted, it passes.

**STEP-10 — Re-set budgets on the Mac**
Files: the test files holding absolute budgets.
Do: run `scripts/check-pr.sh` three times on an idle Mac (no other agent's tests running); D-11 from the history file's medians. Ratios per D-11.
Check: a fourth `scripts/check-pr.sh` prints `check-pr: PASS`; the PR body lists each budget's old value, median and new value.

**STEP-11 — Guidance and docs**
Files: `.cursor/rules/go-tests.mdc` (a "Timing tests" section: `perftest`, the `Perf` name, `Size`, counts for algorithm guards; the verify sentence corrected); `docs/catalog-caches.md` (the verify sentence); `.agents/skills/review-pr/lenses/performance.md` (step 6: a budget is measured by `go-perf` at full size; a guard on an algorithm is a `workcount` count); `.agents/skills/quick-pr/SKILL.md` and `.agents/skills/plan-pr/template.md` (the gate's check names gain `go-perf`); `docs/matching-model.md` and `core/matchregistry/kinship.go` (`TestLargeSourceBudgets` → `TestLargeSourcePerf`); `docs/ideas/performance-tests.md` (cut what shipped; keep the Swift follow-up, the Out lines and audit L16); `docs/ideas/README.md`; `completed.md`, `deployment-plan.md`, this plan.
Do: per the Definition of done.
Check: `python3 scripts/check-guidance-names.py` passes; `rg -n 'TestLargeSourceBudgets|WithinBudget|500 persons and check no budget' .agents .cursor docs core` prints nothing outside `docs/deployment-plan/`.

Commits: one per behavior. The subject is one full imperative sentence that says what changed, ending in a period ("Check time budgets only in go-perf on the Mac.").

## 8. Tests

| ID | Layer | File · test | Case: input → expected | Covers |
| --- | --- | --- | --- | --- |
| T-1 | Go | `core/perftest/perftest_test.go` `TestWithinOutsidePerf` *(new)* | `On()` false, budget 1 ns, `Run` sleeps 1 ms → passes, `Run` called once (twice with `Warm`) | AC-1.1, D-1 |
| T-2 | Go | same · `TestWithinDecides` *(new)* | `On()` true, fake runs whose durations are scripted: 7 over then 21 under → pass, record `retried: true`; 7 over, 21 over → fail with AC-2.4's message; 7 under → 7 runs only | AC-2.3, AC-2.4, D-4 |
| T-3 | Go | same · `TestWithinNeedsPerfName` *(new)* | a test named `TestX` calls `Within` → fails with AC-2.6's message; `TestXPerf` → passes | AC-2.6, D-2 |
| T-4 | Go | same · `TestWithinRatioInterleaves` *(new)* | calls alternate num, den, num …; medians compared against `ratio` | D-5 |
| T-5 | Go | same · `TestRecord` *(new)* | `LogEnv` set to a temp file → one JSON line with every D-8 field; unset → no file | AC-4.1, D-8 |
| T-6 | Go | `core/workcount/workcount_test.go` `TestDuring` *(new)* | `Add(3)` inside, `Add(5)` outside → `During` returns 3 | D-7 |
| T-7 | Go | `core/perftest/perftest_test.go` `TestSize` *(new)* | `On()` false → small; true → full | AC-1.2, D-3 |
| T-8 | Go | `core/database/promote/bridges_test.go` (the existing read-count case) | same count through `FilingReads.During` | D-7 |
| T-9 | Go | `core/database/promotealign/perf_test.go` `TestBusyPlacePerf` (join, locate, unpromote, delete location, second part_of) | each write → `Reprojected` grows `< n/10` | AC-3.1, AC-3.2, D-6 |
| T-10 | Go | same · clear portrait; `TestLargeSourcePerf` compose all | `NodesBuilt < n/10`; `PlaceGraphsBuilt < rows/10` | AC-3.3, D-6 |
| T-11 | Go | `TestMatchIndexApplyFanOut`, `TestCandidatesForgetFanOut` | `ProfilesMade ≤ 1002` and `< 200`; `CandidateKeysChecked ≤ 2 × held keys` | AC-3.3, D-6 |
| T-12 | Script | `scripts/check-patterns.py` (STEP-9's check) | an added `time.Since(` in a test → finding | D-12 |

Must stay green: everything `scripts/check-pr.sh` runs, now with `go-perf`. Most likely to break: `promotealign` (the largest move) and `go-verify`, which now runs every `…Perf` test at its small size.

## 9. Definition of done

```
- [ ] Every AC in §2 is true: test name or manual check line for each
- [ ] Every T-# in §8 exists and passes
- [ ] scripts/check-pr.sh prints check-pr: PASS (gofmt, go vet, go test, go-verify, Xcode tests with no Swift warning, go-perf, catalog and plan-doc checks)
- [ ] No Out line was implemented; no code outside §4 / §6 was refactored
- [ ] Sweep: each renamed or deleted name `rg`'d by its old, qualified name across `.agents/`, `.cursor/rules/`, `docs/*.md` and `core/` with no hit left; `scripts/check-guidance-names.py` passes (check-pr runs it)
- [ ] Every row of **Rules this plan bends** has the user's answer, and its rule is updated
- [ ] Version bump: patch (VERSION, core/version.go, MARKETING_VERSION together)
- [ ] This plan: Status → Landed in #N (date); a Landed note lists every difference from the plan
- [ ] deployment-plan.md: map row status; completed.md: one short paragraph of what shipped
- [ ] docs/ideas/performance-tests.md keeps only what did not ship; docs/ideas/README.md's line says so
- [ ] PR description: what shipped, AC evidence, each budget's old value, Mac median and new value, deviations, manual check
```

## 10. Manual check

1. On the Mac, with nothing else running, run `scripts/check-pr.sh`. See `PASS  go-perf` and the report table with a figure for every budget, and `—` in the base column where no ancestor was recorded (AC-2.1, AC-4.2).
2. Run it again while `go test ./...` runs in another terminal. If `go-perf` fails, see the "the Mac was busy" line (AC-2.5).
3. Run `scripts/check-pr.sh` in a Linux container: see `SKIP  go-perf  not macOS` and `go-perf (needs macOS)` in the FAIL line (AC-2.2).
4. Open the CI run of the PR: both `go test` steps pass, no step sets `PROVENENCIA_PERF`, and their logs show `not checked outside go-perf` lines (AC-1.3).

## 11. Risks and stop conditions

| Risk | Mitigation |
| --- | --- |
| A count bound fails today's code | STEP-7 logs each count; the bounds have ten times headroom over the comments' figures |
| The `-run 'Perf$'` filter misses a test | D-2's name check fails any `Within` outside a `…Perf` test |
| `go-perf` takes longer than the gate can bear | `-p 1` with the full fixtures; the report shows each package's time in `go test`'s output |

**Stop and report if:**

- A count in D-6 is not below its bound on `main`'s code at either size (the bound or the guard is wrong).
- A median in STEP-10 differs by more than 30% between two of the three runs on an idle Mac.
- `go-perf` takes more than 30 minutes, or `go-test` takes longer than on `main` by more than a minute.
- A test asserts a result that depends on a fixture size D-3 shrinks.
- A counted function is called from a goroutine the test does not wait for.

## 12. Open questions

None.

## 13. PR

**Title:** S20-23 — Timing tests run on the Mac, and CI checks no time
**Body:** objective in one sentence; what shipped against each US; AC evidence; the budget table (old, Mac median, new); deviations from the plan; manual check; `Plan: docs/deployment-plan/spike-20/prs/S20-23-timing-tests-on-the-mac.md`.
