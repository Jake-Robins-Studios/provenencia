# S20-23 — Timing tests run on the Mac, and CI checks no time

**Status:** Landed in #1202 (2026-12-07)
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
**Review:** [`S20-23-timing-tests-on-the-mac.review.md`](S20-23-timing-tests-on-the-mac.review.md) — Fits with changes / Ready with changes after fixes; 2 rounds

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

Time budgets stop failing PRs that do not touch the code they time. Every Go timing check moves onto one helper package and runs at full size only in a new `go-perf` step of `scripts/check-pr.sh`, on the user's Mac, one package at a time. The ordinary `go test` runs (CI and the Mac) run the same tests on a small fixture and check no time. Budgets that guard an algorithm become counts of work, checked in every run. Each measured figure is recorded, so a slow creep shows before it fails.

**Why now.** Five budget failures between 2026-12-03 and 2026-12-07 hit PRs that did not touch the timed code: three on the CI runner, two on a busy Mac ([the idea file](../../../ideas/performance-tests.md#what-went-wrong-in-the-s17-07-run)). The user chose the direction on 2026-12-07 and asked for all four parts in one PR.

**What stays.** What every test asserts about results. The `go-test` and `go-verify` steps and both CI steps, with the same commands. The Swift tests. `AllocsPerRun` guards.

## 2. User stories

**US-1.** As a contributor, when my PR does not touch timed code, CI and the ordinary gate steps never fail it on time.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-1.1 | `go test -tags fts5 ./api/... ./core/...` with `PROVENENCIA_PERF` unset | No test fails on a time. A `perftest.Within` call runs its work once and logs `<what>: <d> (budget <b>, not checked outside go-perf)` |
| AC-1.2 | Same run, a fixture D-3 shrinks | It is built at its small size (500 persons and 500 events at the busy place in `promotealign`, 200 places in `TestCraftedEventPlacesPerf`) |
| AC-1.3 | `.github/workflows/go-test.yml` | The same two `go test` steps as today; no step sets `PROVENENCIA_PERF` |

**US-2.** As the user, `check-pr` on my Mac times every budget alone, at full size, with one rule.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-2.1 | `scripts/check-pr.sh` on macOS | After `localizable-built`, a `go-perf` check runs and prints `PASS  go-perf` or `FAIL  go-perf` |
| AC-2.2 | `check-pr.sh` off macOS | `SKIP  go-perf  not macOS`, and `go-perf (needs macOS)` joins the failures, as `xcode-test` does |
| AC-2.3 | A budget whose median of 7 runs is over it and whose median of 21 runs is under it | Passes; the record says `"retried": true` |
| AC-2.4 | Both medians over | Fails: `<what> took <m21>, over the <budget> budget (median of 21 runs, after a median of 7 of <m7>)` |
| AC-2.5 | `go-perf` fails, and the one-minute load average read before it was above half the logical cores | check-pr prints `go-perf: the Mac was busy (load <l> on <n> cores); run check-pr again when it is idle` and still exits 1 |
| AC-2.6 | `perftest.Within` or `WithinRatio` called from a test whose top-level name does not end in `Perf` | Fails at once: `<name>: a timing test's name ends in Perf, so go-perf runs it` |

**US-3.** As the user, a guard on an algorithm fails wherever the algorithm regresses, with no clock.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-3.1 | Each guard of D-6 and D-13, in the ordinary run on any machine | Asserts its count against its bound; no time |
| AC-3.2 | A throwaway change that makes one guarded write reproject every event at the busy place | The locate guard fails, naming the count and the bound |

**US-4.** As the user, I see each budget's figure beside its last figure on `main`.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-4.1 | `go-perf` ran | The history file (D-8) gains one JSON line for each `Within`, `WithinRatio` and `Measure` call |
| AC-4.2 | check-pr finishes after `go-perf` ran | It prints `perf-report.py`'s table: test, what, figure, budget, the figure at the newest recorded ancestor of the base, the change in percent; `—` where none was recorded |

## 3. Scope

| In | Covered by |
| --- | --- |
| `core/perftest` and `core/workcount` | STEP-1, AC-1.1, AC-2.3–2.6 |
| Counters in `graphcache`, `conclusionsummaries`, `promotealign`, `kinship`, `recordlinks`; `identityclaims`' hook moved onto `workcount` | STEP-2 |
| Every Go timing check moved onto `perftest`; old helpers deleted | STEP-3 to STEP-6, AC-1.1, AC-1.2 |
| The guards of D-6 and D-13 turned into counts | STEP-3, STEP-7, AC-3.1, AC-3.2 |
| `go-perf`, `scripts/perf-report.py` *(new)*, the load check | STEP-8, AC-2.1, AC-2.2, AC-2.5, AC-4.1, AC-4.2 |
| A `check-patterns.py` rule against a hand-rolled test clock | STEP-9 |
| Budgets re-set from Mac medians (user, 2026-12-07) | STEP-10 |
| Guidance, the idea files, the map | STEP-11 |

| Out | Home |
| --- | --- |
| The Swift timing tests (`Timing.swift`, `CatalogListMergeTests`, `L10nResolutionTests`) | [`docs/ideas/performance-tests.md`](../../../ideas/performance-tests.md) (user, 2026-12-07: Go only) |
| Benchmarks beyond swapping a deleted helper | not planned |
| Moving `graphcache`'s per-graph test hooks onto `workcount` | [`docs/ideas/performance-tests.md`](../../../ideas/performance-tests.md) |
| Change-point detection, an A/B run with `benchstat`, a self-hosted Mac runner, shared fixtures at Scale | [`docs/ideas/performance-tests.md`](../../../ideas/performance-tests.md) |
| Budgets for the organization paths (audit L16) | [`docs/ideas/performance-tests.md`](../../../ideas/performance-tests.md#budgets-the-organization-work-has-none-of) |

## 4. Current state

| Area | Where | Today |
| --- | --- | --- |
| Timing helpers | `core/database/databasetest/budget.go` `Fastest`, `Since`, `Collected`, `Warm`, `WithinBudget`; `budget_test.go`; `selects.go`'s package doc ("timing work against a budget") | Fastest-of-n; skips only in verify mode. `//go:build cgo` and imports `graphcache`, so `core/locator` cannot import it (cycle) and the pure packages time by hand |
| Cold helper | `core/catalogsession/catalogsessiontest/catalogsessiontest.go` `Cold` | Fastest of n after `c.Graph().Drop()` and `catalogsession.WarmOnOpen` |
| Paired min | `core/database/promotealign/perf_test.go` `sameGraphBudget` | Interleaved, min of 5 each; also `bench_test.go` `BenchmarkLargeSourcePropose` |
| Shrink | `core/database/promotealign/perf_test.go` `projectPersons` (applied in `newLargeFixtureWith`), `busyPlaceEvents` (const 2000) | 500 persons in verify mode only |
| `WithinBudget` callers (51) | `api/ffi/handlers/provenance_records_test.go` `TestProvenanceRecordsScale`; `core/database/citationrender/scale_test.go` `TestRenderScale`; `core/database/sourcemetadata/sourcemetadata_test.go` `TestListWorkspacesCitationsScale`; `core/database/conclusionsummaries/eventplaces_cap_test.go` `TestCraftedEventPlaces` ("4,000 places"), `TestCraftedLifeOwners`; `core/database/conclusionsummaries/eventplacevote_test.go` `TestEventPlaceVoteCap`; `core/database/persondetail/` `claims_budget_test.go` `TestClaimsBudgets`, `detail_budget_test.go` `TestDetailBudgets`, `timeline_budget_test.go` `TestTimelineBudgets`, `caps_test.go` `TestCraftedFamily`, `TestCraftedMarriages`, `TestCraftedClaims`, `lifeline_test.go` `TestLifelineOrderLargeBudget`, `recordlinks_perf_test.go` `TestRecordLinksBudgets`; `core/database/promotealign/perf_test.go` `TestSameGraphBudgets`, `TestHouseholdBudgets`, `TestLargeSourceBudgets`, `TestBusyPlaceBudgets`, `TestMatchIndexApplyFanOut`, `TestCandidatesForgetFanOut`; `core/database/promotealign/listmerge_test.go` `TestListMergeMatchesReload` | Run in both `go test` steps, four packages at once |
| Hand-rolled asserts (12) | `core/database/conclusionsummaries/conclusionsummaries_test.go` `TestEventDatingManyAsOfs`; `core/locator/validate_test.go` `TestValidateDocCapBeforeCrossing`; `core/raster/raster_test.go` `TestEncodeJPEGOversized`; `core/kinship/kinship_test.go` `TestDeriveManyAssociations`, `TestDeriveManyDuplicateParentSteps`, `TestDeriveManyDuplicatesTimesGrandchildren`; `core/kinship/siblings_test.go` `TestSiblingsManyDuplicatesTimesChildren`, `TestSiblingsParentBound`; `core/recordlinks/recordlinks_test.go` `TestLinesWorkCap`, `TestLinesValueSize`, `TestPairsReadCap`, `TestCapLines` | `time.Since` against a literal, one run, checked even in verify mode |
| Log-only timings | `api/ffi/handlers/citations_test.go` `TestListCitationsByArtifactScale`; `api/ffi/handlers/metadata_test.go` `TestGetDraftMetadataBoardScale`, `TestGetDraftMetadataBoardSeedScale`; `core/database/conclusiondetails/conclusiondetails_test.go` `TestForEntityManyAsOfs`; two in `TestLargeSourceBudgets` and `TestBusyPlaceBudgets` | `time.Since` and `t.Logf` |
| Benchmarks on deleted helpers | `core/database/promotealign/bench_test.go`; `core/database/conclusionsummaries/placeentries_test.go` `BenchmarkPlaceMesh` | Call `databasetest.Since` and `sameGraphBudget` |
| Rows touched | `core/database/promotealign/listmerge_test.go` `touchedIDs`, `runWrite`; `core/database/evidencelayer/evidencelayertest` `Records.Reported` | Country subtests log the count; `Records` keeps only the last write's `SummaryDeps` |
| Work funnels | `core/database/graphcache/load.go` `(*Graph).readNodes`; `core/database/conclusionsummaries/compose.go` `buildPlaceGraph`; `core/database/promotealign/profiles.go` `(*profiler).subject`; `core/database/promotealign/canon.go` `forgetCandidates`; `core/kinship/kinship.go` `associationsOf`, `(parentSteps).edgesOf`, `eachChain`; `core/kinship/siblings.go` `Siblings`; `core/recordlinks/recordlinks.go` `walk`, `links` | Count nothing |
| Package hook | `core/database/identityclaims/bridgefile.go` `readCount`, `SetReadCounterForTest`, `countRead`; caller `core/database/promote/bridges_test.go` | A one-off hook |
| Gate | `scripts/check-pr.sh` | No timing step; `--help` prints hard-coded lines 2–39 |
| CI | `.github/workflows/go-test.yml` | Verify step's comment: "budgets skip in this run, so the normal run stays" |
| Pattern gate | `scripts/check-patterns.py` `RULES` | No clock rule |

**Precedent.** `projectPersons` (S18-41 D-5) is the small-fixture rule `perftest.Size` generalises. `core/database/conclusionsummaries/export_test.go` `ListQueryCount` with `TestPersonListQueryCountIsConstant` is count-instead-of-time. `core/database/searchindex/inputs_test.go` `TestLocateReportsNoOtherLocationAtThePlace` (S18-40Q) guards the busy-place locate by what the write reports. `check-pr.sh`'s `xcode-test` branch is the shape for a macOS-only check.

## 5. Decisions

| ID | Decision | Why | Rejected |
| --- | --- | --- | --- |
| D-1 | Time is checked only when `PROVENENCIA_PERF=1`. Otherwise `Within` and `WithinRatio` run each side once (after the warm-up when `Warm`), log, check nothing; `Measure` runs once. `perftest` does not read verify mode; `go-perf` unsets `PROVENENCIA_GRAPH_VERIFY` | Working rule (Batch 8) "Time is checked on the Mac, once, alone"; `perftest` stays a stdlib leaf | Skipping in verify mode as today |
| D-2 | A timing test's top-level name ends in `Perf`; `Within` and `WithinRatio` enforce it (AC-2.6). `go-perf` selects `-run 'Perf$'`. Names in Go core | The marker enforces itself | A grep-built `-run` list |
| D-3 | `perftest.Size(full, small)` is `full` only when `On()`. Tests pass it at their call sites: `newLargeFixture(t, perftest.Size(4000, 500))` and the 16,000-person calls with `Size(16000, 500)`; `busyPlaceEvents` becomes a func returning `Size(2000, 500)` for the tests; `TestCraftedEventPlacesPerf` uses `Size(4000, 200)` (cap 20). Benchmarks keep their full sizes. No other fixture shrinks | The fixtures that shrink today, and the 323 s one | Shrinking every crafted fixture — sizes are part of their cap asserts |
| D-4 | Median of 7 runs, each `Setup` (untimed), `runtime.GC()`, timed `Run`; `Warm` adds one untimed `Run` first. Over budget → the median of 21 decides. When the first timed run takes over 5 s, 3 and then 7 runs. A `Run` that yields a result assigns it outside, and the result asserts read the last run's | Working rule (Batch 8) "One decision rule for every budget, in one helper" | Fastest-of-n; a plain retry |
| D-5 | `WithinRatio` runs 7 interleaved pairs, takes each side's median, checks `num ≤ ratio × den`; over → 21 pairs. Every ratio goes through it, the 16,000-against-4,000-persons one included (both fixtures are live together) | One home for the interleaving | Keeping `sameGraphBudget` |
| D-6 | Ten `promotealign` budgets become counts and lose their time. A write's touched rows are `len(touchedIDs(set))` of its `effects.Set`; the bound is `< n/10`, `n` = `busyPlaceEvents()`: `budgetJoinOntoCity`, `budgetLocateAtCity`, `budgetUnpromoteAtCity`, `budgetDeleteLocationAtCity`, `budgetSecondPartOfAtCity`, each one write over one prepared item. Counters for work no write reports: `budgetClearPortraitAtCity` → `graphcache.NodesBuilt < n/10`; `budgetComposeAll` → `conclusionsummaries.PlaceGraphsBuilt < rows/10`, `rows` = the rows `RowsForSearch` returns; `ceilingEditEventOf500` → `promotealign.ProfilesMade ≤ 1002`; `ceilingEditFatherOf2000` → `ProfilesMade < 200`; `ceilingForgetCandidates` → `promotealign.CandidateKeysChecked ≤ 2 × (10000 + 63×100) × 7` | Working rule (Batch 8) "A guard on an algorithm counts, it does not time" as reworded (user, 2026-12-07); the client reloads what the write reports, so the report is the count | A `searchindex` reprojection counter — a second answer to "what did this write touch" |
| D-7 | A counter is a `*workcount.Counter` package variable in the package that does the work, always counting (one atomic add). It counts work inside a write or a pure function. Work on one graph stays on that graph's hooks (`SetQueryCounterForTest`); statements stay on `databasetest.CountSelects`. `(*Graph).verifyIfSet` runs `Verify` inside `workcount.Paused`, so verify mode's rebuilds count nothing and `go-verify` keeps every count guard | One mechanism per question; no `t.Parallel` in the repo | One package hook each |
| D-8 | When `PROVENENCIA_PERF_LOG` is set, every figure `perftest` decides appends one JSON line: `commit` (from `PROVENENCIA_PERF_COMMIT`), `dirty` (`PROVENENCIA_PERF_DIRTY=1`), `at`, `test`, `what`, `ns`, `budget_ns` (0 for `Measure`), `ratio`, `den_ns`, `runs`, `retried`, `count` (from `Timed.Count`, else omitted). check-pr sets it to `$(git rev-parse --path-format=absolute --git-common-dir)/provenencia-perf.jsonl`. A log that cannot be opened fails the test | One file for every worktree, outside the tree; `go test` runs in each package's folder, so the path is absolute | A file in the repo |
| D-9 | `scripts/perf-report.py --log <file> --commit <sha> --base <ref>` prints AC-4.2's table: the latest record of each `test`+`what` at `--commit` against the newest record (by `at`) whose commit `git merge-base --is-ancestor` puts under `--base`. check-pr passes `HEAD`'s sha and `$base`. Exit 0, also on a missing or empty log (it prints "no figures"); 2 on bad arguments | Creep is information, not a gate | Failing on creep |
| D-10 | On Darwin, before `go-perf`, check-pr reads `sysctl -n vm.loadavg` (`{ 1.23 1.45 1.50 }`: the second field, through `awk`) and `sysctl -n hw.logicalcpu`, compared in `awk`; when either fails, no busy line is printed. On a `go-perf` FAIL with load above half the cores, it prints AC-2.5's line | The Mac failures were a busy machine | Passing on a busy machine |
| D-11 | Every `Within` budget is re-set to 2.5 × the largest of three `go-perf` medians on an idle Mac, rounded up to 10 ms under 1 s and to 100 ms above, never under 5 ms; every `WithinRatio` ratio to 1.25 × the largest of three median ratios, rounded up to 0.05 (user, 2026-12-07). Each comment becomes one line (median, date, factor); raise histories go; labels state the new ratio | The user's answer | Keeping today's values |
| D-12 | `check-patterns.py` rule `test-clock`: `tests_too`, files `core/*_test.go` and `api/*_test.go`, exclude `core/perftest/*`; an added `time.Since(` is a finding: "time a test through `core/perftest` (`Within`; `Since` in a benchmark)". Source "S20-23 D-12" | Keeps the next timing on the helper | Matching `time.Now()` — deadlines (`harness_test.go`) |
| D-13 | The kinship and recordlinks algorithm guards count (user, 2026-12-07). Kinship: `perftest.Linear` runs the work at `n/2` and `n` (n = today's size) and fails when the count at `n` is 0 or over 2.5 × the count at `n/2`; `kinship.Work` adds 1 per association read in `associationsOf`, per edge in `edgesOf`, per chain in `eachChain`, per child visited in `Siblings`; `TestDeriveManyAssociations`, `TestDeriveManyDuplicateParentSteps`, `TestDeriveManyDuplicatesTimesGrandchildren`, `TestSiblingsManyDuplicatesTimesChildren` use it. Recordlinks: `recordlinks.Work` adds 1 per link pair `links` compares and per property key `properties` compares; each over-the-cap call in `TestLinesWorkCap` (the `!counts` legs) and `TestPairsReadCap` asserts `Work.During(call) ≤` the cap it passed (`MaxPairWork`, `MaxReadWork`), `During` wrapping only `Lines` or `Pairs`. These keep their names. `TestSiblingsParentBound`, `TestLinesValueSize`, `TestCapLines`, `TestValidateDocCapBeforeCrossing`, `TestEncodeJPEGOversized` stay timed | Quadratic work reads four times at double size; a cap's own knob bounds what passes it; a count of 0 means the counter misses the work | Counting `walk` and `links` calls — flat whatever the work |

**Rules this plan bends.** `.cursor/rules/go-tests.mdc` says verify mode runs the large timing tests on 500 persons; after this PR they shrink outside `go-perf` (D-3). The user chose the direction on 2026-12-07; STEP-11 updates the rule. Batch 8's rule "A guard on an algorithm counts, it does not time" is reworded to allow a count from the write's report (user, 2026-12-07, D-6).

## 6. Design

### Codebase fit

| New *(this PR adds)* | Kind | Closest existing | Why not reuse or extend it |
| --- | --- | --- | --- |
| `core/perftest` *(new)* | package | `core/database/databasetest/budget.go` | cgo-only, imports `graphcache`; its helpers move here and go there. Stdlib only, at `core/` as `core/goldenfile` is, so `api/` can import it |
| `core/workcount` *(new)* | package | `identityclaims.SetReadCounterForTest`; `(*Graph).SetQueryCounterForTest` | The first is one package's hook (moves onto `workcount`); the second counts one graph, not graphs built inside a write |
| `catalogsessiontest.ColdStart` *(new)* | helper | `catalogsessiontest.Cold` | The same work as a `Setup` func; `Cold` goes |
| `Records.Effects` *(new)* | field | `evidencelayertest` `Records.Reported` | `Reported` holds only `SummaryDeps`; `touchedIDs` needs `Handles` too. Set in the same place |
| `graphcache.NodesBuilt`, `conclusionsummaries.PlaceGraphsBuilt`, `promotealign.ProfilesMade`, `promotealign.CandidateKeysChecked`, `identityclaims.FilingReads`, `kinship.Work`, `recordlinks.Work` *(new)* | counters | `recordlinks` `PairWork`/`ReadWork` (export_test) | Those compute a cap's estimate; the counters count the work done |
| `scripts/perf-report.py` *(new)* | script | `scripts/check-patterns.py` (argument and git shape) | Nothing reads a history |
| `go_perf` in `check-pr.sh` *(new)* | gate step | `xcode_test` | The same macOS-only branch |

**Builds on.** The precedents in §4; `check-patterns.py` `Rule`.
**Deletes.** `databasetest.Fastest`, `Since`, `Collected`, `Warm`, `WithinBudget`, `budget.go`, `budget_test.go`'s tests of them; `catalogsessiontest.Cold`; `sameGraphBudget`, `projectPersons`, the const `busyPlaceEvents`; `identityclaims.readCount`, `SetReadCounterForTest`, `countRead`; the ten D-6 constants; `BenchmarkLargeSourcePropose`'s `same-graph-promote-ms` and `same-graph-add-ms` metrics (`TestSameGraphPerf` records them now); every hand-rolled `time.Since` in §4's tests; the sentences that verify mode runs the timing tests on 500 persons (`go-tests.mdc`, `docs/catalog-caches.md`, `check-pr.sh`'s header).
**Next adds.** A timing test is `perftest.Within` in a `…Perf` test; an algorithm guard is a count from the write's report, a `workcount.New` in the working package, or `perftest.Linear`. The Swift follow-up mirrors D-1, D-2 and D-4 in `Timing.swift`.

### Reach

None — no new path into the app's code; the counters only add.

### Scale

At the map's Scale (16,000 persons; a place of 2,000 events) `go-perf` builds the full fixtures, as the ordinary run does today; the ordinary run builds 500 persons, 500 events at the busy place and 200 places. A counter is one atomic add per unit: the largest write adds about 40,000 (the country observation) against its 17 s.

### Edges

- **Assumptions.** Counters are process-wide and a package's tests run serially, so `During` sees only its call. Every counted call returns before `During` does: `k.Commit` runs `OnCommit` synchronously (T-10). Verify mode's rebuild inside a commit is paused (D-7, T-13).
- **Neighbors.** A `…Perf` test that calls only `Measure` runs in `go-perf` and is allowed. A subtest named `…Perf` does not count: the check reads the top-level name. Over a cap, recordlinks' count is held to the cap's own knob, not to growth, since capped work stays flat.
- **Removed inputs.** None — no data rule changes.
- **Real data.** STEP-7 logs each D-6 count beside its bound at both sizes; STEP-3 logs each `Linear` pair.
- **Untrusted size.** None — `perf-report.py` reads only what check-pr writes and skips a line that does not parse.

### Schema

None — no catalog change.

### Go core

```go
// core/perftest (new): stdlib and core/workcount only. No cgo.
const (
    Env       = "PROVENENCIA_PERF"        // "1": go-perf
    LogEnv    = "PROVENENCIA_PERF_LOG"    // history file; unset: no record
    CommitEnv = "PROVENENCIA_PERF_COMMIT" // "<sha>" or "<sha>+dirty"
)
func On() bool
func Size(full, small int) int
type Timed struct {
    Setup func()     // before each run, untimed; nil: none
    Run   func()     // timed
    Warm  bool       // one untimed Run before the first
    Count func() int // recorded as "count" after the last run; nil: none
}
func Since(call func()) time.Duration // one call; benchmarks
func Measure(t testing.TB, what string, m Timed) time.Duration
func Within(t testing.TB, what string, budget time.Duration, m Timed) time.Duration
func WithinRatio(t testing.TB, what string, ratio float64, num, den Timed) (n, d time.Duration)
func Linear(t testing.TB, what string, c *workcount.Counter, run func(n int), n int)

// core/workcount (new): stdlib only.
type Counter struct{ /* name string; n atomic.Int64 */ }
func New(name string) *Counter
func (c *Counter) Add(n int)
func (c *Counter) During(fn func()) int64 // what Add added while fn ran
func Paused(fn func())                     // no counter counts while fn runs
```

| Package | Change |
| --- | --- |
| `core/database/graphcache` | `var NodesBuilt`; `readNodes` adds the nodes it returns |
| `core/database/conclusionsummaries` | `var PlaceGraphsBuilt`; `buildPlaceGraph` adds 1 |
| `core/database/promotealign` | `var ProfilesMade` (`(*profiler).subject` adds 1); `var CandidateKeysChecked` (`forgetCandidates` adds 1 per held key it checks) |
| `core/database/identityclaims` | `var FilingReads` replaces `readCount`; `countRead`'s callers call `FilingReads.Add(1)` |
| `core/kinship`, `core/recordlinks` | `var Work`, per D-13 |
| `core/database/graphcache` `(*Graph).verifyIfSet` | `Verify` inside `workcount.Paused` (D-7) |
| `core/catalogsession/catalogsessiontest` | `func ColdStart(t testing.TB, c *database.Catalog) func()` *(new)* |
| `core/database/evidencelayer/evidencelayertest` | `Records.Effects effects.Set`, set beside `Reported` |

**Count windows.** Each D-6 write runs once, over one prepared item (one joining place, one located birth, one location, one part_of pair), with its setup outside, and the `Fastest` repeats go. The join is `promoteInto` (`listmerge_test.go`); the unpromote and the delete are `runWrite[struct{}]` around `promote.Unpromote` and `subjects.Delete`; `f.Locate` and `f.PlaceRel` read `f.Effects`; the clear portrait's `During` wraps its `writes.RunChanges` once. Compose-all's `During` wraps the first `RowsForSearch` call, whose result gives `rows`. `TestMatchIndexApplyFanOut`'s `During` wraps one `k.Commit`, after its `k.Date` or `k.Retype`. `TestCandidatesForgetFanOut`'s wraps `ForgetForTest`, after one `hold()`.

**Renames** (top-level; a trailing `Budgets`, `Budget` or `Scale` becomes `Perf`, else `Perf` is appended): `TestProvenanceRecordsPerf`, `TestRenderPerf`, `TestListWorkspacesCitationsPerf`, `TestCraftedLifeOwnersPerf`, `TestEventPlaceVoteCapPerf`, `TestEventDatingManyAsOfsPerf`, `TestClaimsPerf`, `TestDetailPerf`, `TestTimelinePerf`, `TestCraftedFamilyPerf`, `TestCraftedMarriagesPerf`, `TestCraftedClaimsPerf`, `TestLifelineOrderLargePerf`, `TestRecordLinksPerf`, `TestSameGraphPerf`, `TestHouseholdPerf`, `TestLargeSourcePerf`, `TestBusyPlacePerf`, `TestListMergeMatchesReloadPerf`, `TestValidateDocCapBeforeCrossingPerf`, `TestEncodeJPEGOversizedPerf`, `TestLinesValueSizePerf`, `TestCapLinesPerf`, `TestSiblingsParentBoundPerf`, and the log-only `TestListCitationsByArtifactPerf`, `TestGetDraftMetadataBoardPerf`, `TestGetDraftMetadataBoardSeedPerf`, `TestForEntityManyAsOfsPerf`, which call `Measure`. `TestMatchIndexApplyFanOut`, `TestCandidatesForgetFanOut`, the four counted kinship tests, `TestLinesWorkCap` and `TestPairsReadCap` keep their names: they time nothing.

**The split.** `TestCraftedEventPlaces` keeps its table subtests. `TestCraftedEventPlacesPerf` *(new)* holds the "4,000 places" subtest's body with `p := perftest.Size(4000, 200)`, its result asserts kept, its labels `fmt.Sprintf("… at %d places", p)`, and its doc comment naming both sizes.

**Calls.** Cold reads are `Timed{Setup: catalogsessiontest.ColdStart(t, c), Run: read}`; warm reads `Timed{Run: read, Warm: true}`; `Collected(n, setup, read)` is `Timed{Setup: setup, Run: read}`. The country subtests pass `Count: func() int { return len(touchedIDs(set)) }`. Benchmarks call `perftest.Since` where they called `databasetest.Since`.

### FFI

None — no RPC changes.

### macOS

None — no Swift changes.

### Strings

None — no user-facing copy.

### Gate

`scripts/check-pr.sh`, on Darwin after `localizable-built`:

```bash
go_perf() {
  env -u PROVENENCIA_GRAPH_VERIFY CGO_ENABLED=1 PROVENENCIA_NO_SYNC=1 PROVENENCIA_PERF=1 \
    PROVENENCIA_PERF_LOG="$perf_log" PROVENENCIA_PERF_COMMIT="$perf_commit" \
    go test -tags fts5 -run 'Perf$' -p 1 -timeout 45m ./api/... ./core/...
}
```

Just before it, in the Darwin branch: `perf_log="$(git rev-parse --path-format=absolute --git-common-dir)/provenencia-perf.jsonl"`, `perf_commit="$(git rev-parse HEAD)"`, and `PROVENENCIA_PERF_DIRTY=1` in `go_perf`'s environment when `git status --porcelain` prints anything; then the load read (D-10). After the PASS/FAIL line, check-pr prints `perf-report.py`'s output when `go-perf` ran. The header documents `go-perf`; `--help` prints the header with `awk 'NR > 1 && /^set -uo pipefail/ { exit } NR > 1' "$0"` in place of the hard-coded range.

## 7. Steps

**STEP-1 — The two packages**
Files: `core/perftest/perftest.go`, `core/perftest/perftest_test.go`, `core/workcount/workcount.go`, `core/workcount/workcount_test.go` *(new)*.
Do: Go core's API; D-1, D-2, D-4, D-5, D-8, D-13's `Linear`.
Check: `CGO_ENABLED=0 go test ./core/perftest/ ./core/workcount/` passes (T-1 to T-8).

**STEP-2 — Engine counters**
Files: the packages in Go core's table; `core/database/promote/bridges_test.go`.
Do: D-7, D-13's counter points; `bridges_test.go` reads `identityclaims.FilingReads.During`.
Check: `CGO_ENABLED=1 PROVENENCIA_NO_SYNC=1 go test -tags fts5 ./core/...` passes.

**STEP-3 — Pure packages**
Files: `core/locator/validate_test.go`, `core/raster/raster_test.go`, `core/kinship/kinship_test.go`, `core/kinship/siblings_test.go`, `core/recordlinks/recordlinks_test.go`.
Do: D-13: each counted kinship test builds its input from `n` and calls `Linear` beside its result asserts; the recordlinks cap legs assert their count; the five timed tests call `Within` with today's limit and are renamed.
Check: `go test ./core/locator/ ./core/raster/ ./core/kinship/ ./core/recordlinks/` passes; each count is logged; a throwaway edit that skips the cap check in `pairLines` fails `TestLinesWorkCap`; reverted.

**STEP-4 — `promotealign`**
Files: `core/database/promotealign/perf_test.go`, `listmerge_test.go`, `bench_test.go`.
Do: every timing onto `perftest` (D-3, D-4, D-5, Calls); the comment naming `TestLargeSourceBudgets` updated. D-6's constants stay until STEP-7.
Check: `CGO_ENABLED=1 PROVENENCIA_NO_SYNC=1 go test -tags fts5 ./core/database/promotealign/` passes.

**STEP-5 — The other packages**
Files: §4's `persondetail`, `conclusionsummaries` (with `placeentries_test.go`), `citationrender`, `sourcemetadata`, `conclusiondetails` and `api/ffi/handlers` test files; `catalogsessiontest.go`.
Do: every timing onto `perftest`; the split; `ColdStart` replaces `Cold`.
Check: `CGO_ENABLED=1 PROVENENCIA_NO_SYNC=1 go test -tags fts5 ./api/... ./core/...` passes.

**STEP-6 — Delete the old helpers**
Files: `core/database/databasetest/budget.go`, `budget_test.go`, `selects.go` (package doc: counting statements only).
Do: per Deletes.
Check: `rg -n 'databasetest\.(Fastest|Since|Collected|Warm|WithinBudget)|catalogsessiontest\.Cold\b|sameGraphBudget|projectPersons|SetReadCounterForTest' core api` prints nothing; `go vet -tags fts5 ./api/... ./core/...` passes.

**STEP-7 — Counts for the promotealign guards**
Files: `core/database/promotealign/perf_test.go`; `core/database/evidencelayer/evidencelayertest` (`Records.Effects`).
Do: D-6 with the Count windows; each logs `<what>: <count> (bound <b>)`; the ten constants go.
Check: T-9 to T-11 pass with and without `PROVENENCIA_PERF=1`; a throwaway edit making the locate report every event at the place fails T-9 (AC-3.2); reverted.

**STEP-8 — The gate**
Files: `scripts/check-pr.sh`, `scripts/perf-report.py` *(new)*, `.github/workflows/go-test.yml` (the verify comment: budgets are checked only by `go-perf` on the Mac).
Do: §6 Gate, D-8 to D-10.
Check: `python3 scripts/perf-report.py --log /dev/null --commit HEAD --base origin/main` prints "no figures" and exits 0; `scripts/check-pr.sh --help` prints the whole header; on the Mac, check-pr prints a `go-perf` line and the report.

**STEP-9 — Pattern rule**
Files: `scripts/check-patterns.py`.
Do: D-12.
Check: a throwaway `time.Since(` added in a `_test.go` fails `python3 scripts/check-patterns.py`; reverted, it passes.

**STEP-10 — Re-set budgets on the Mac**
Files: every test file with a `Within` or `WithinRatio` call.
Do: run `scripts/check-pr.sh` three times on an idle Mac (no other test run); D-11 from the history's medians.
Check: a fourth run prints `check-pr: PASS`; the PR body lists each budget's old value, three medians and new value.

**STEP-11 — Guidance and docs**
Files: `.cursor/rules/go-tests.mdc` (a "Timing tests" section: `perftest`, the `Perf` name, `Size`, and which counter for which question per D-7; the verify sentence corrected); `docs/catalog-caches.md`; `.agents/skills/review-pr/lenses/performance.md` (step 6: a budget is measured by `go-perf` at full size; an algorithm guard is a count); `.agents/skills/quick-pr/SKILL.md` and `.agents/skills/plan-pr/template.md` (the gate's checks include `go-perf`); `docs/matching-model.md`, `core/matchregistry/kinship.go`, `docs/ideas/performance-possibilities.md`, `docs/ideas/person-page-performance.md` (old test names); `docs/ideas/performance-tests.md` (keep only Out's lines and audit L16); `docs/ideas/README.md`; `docs/deployment-plan/spike-20/completed.md`, `deployment-plan.md` (map row; Batch 8's second rule reworded per D-6), this plan.
Do: per the Definition of done.
Check: `python3 scripts/check-guidance-names.py` passes; every old name in Renames and Deletes, `rg`'d across `.agents .cursor docs core api`, has no hit outside `docs/deployment-plan/`.

Commits: one per behavior; the subject is one full imperative sentence ending in a period ("Check time budgets only in go-perf on the Mac.").

## 8. Tests

| ID | Layer | File · test | Case: input → expected | Covers |
| --- | --- | --- | --- | --- |
| T-1 | Go | `core/perftest/perftest_test.go` `TestWithinOutsidePerf` *(new)* | `On()` false, budget 1 ns, `Run` sleeps 1 ms → passes, `Run` called once (twice with `Warm`) | AC-1.1, D-1 |
| T-2 | Go | same · `TestWithinDecides` *(new)* | `On()` true, scripted durations: 7 over then 21 under → pass, `retried`; both over → AC-2.4's message; 7 under → 7 runs | AC-2.3, AC-2.4, D-4 |
| T-3 | Go | same · `TestWithinNeedsPerfName` *(new)* | top-level `TestX` → AC-2.6's failure; `TestXPerf` → passes | AC-2.6, D-2 |
| T-4 | Go | same · `TestWithinRatioInterleaves` *(new)* | calls alternate num, den; medians against `ratio` | D-5 |
| T-5 | Go | same · `TestRecord` *(new)* | `LogEnv` a temp file → one line with D-8's fields, `count` from `Timed.Count`; unset → no file; an unopenable path → the test fails | AC-4.1, D-8 |
| T-6 | Go | same · `TestSize`, `TestLinear` *(new)* | `Size` per `On()`; `Linear` on work n → passes, n² → fails, constant → passes, 0 → fails | AC-1.2, D-3, D-13 |
| T-7 | Go | `core/workcount/workcount_test.go` `TestDuring` *(new)* | `Add(3)` inside, `Add(5)` outside → 3 | D-7 |
| T-8 | Go | `core/database/promote/bridges_test.go` (its read-count case) | the same count through `FilingReads.During` | D-7 |
| T-9 | Go | `TestBusyPlacePerf` (join, locate, unpromote, delete location, second part_of) | D-6's touched-rows bound | AC-3.1, AC-3.2, D-6 |
| T-10 | Go | `TestBusyPlacePerf` clear portrait; `TestLargeSourcePerf` compose all; `TestMatchIndexApplyFanOut`; `TestCandidatesForgetFanOut` | D-6's counter bounds | AC-3.1, D-6 |
| T-11 | Go | the four counted kinship tests; `TestLinesWorkCap`, `TestPairsReadCap` | `Linear` passes; over the cap, `Work` within the cap | AC-3.1, D-13 |
| T-13 | Go | `core/workcount/workcount_test.go` `TestPaused` *(new)*; `TestMatchIndexApplyFanOut` under `PROVENENCIA_GRAPH_VERIFY=1` | `Add` inside `Paused` counts nothing; the fan-out bounds hold in `go-verify` | D-7 |
| T-12 | Script | `scripts/check-patterns.py` (STEP-9's check) | an added `time.Since(` in a test → finding | D-12 |

Must stay green: everything `scripts/check-pr.sh` runs, now with `go-perf`. Most likely to break: `promotealign` and `go-verify`, which now runs every `…Perf` test small.

## 9. Definition of done

```
- [ ] Every AC in §2 is true: test name or manual check line for each
- [ ] Every T-# in §8 exists and passes
- [ ] scripts/check-pr.sh prints check-pr: PASS (gofmt, go vet, go test, go-verify, Xcode tests with no Swift warning, go-perf, catalog and plan-doc checks)
- [ ] No Out line was implemented; no code outside §4 / §6 was refactored
- [ ] Sweep: each renamed or deleted name `rg`'d by its old, qualified name across `.agents/`, `.cursor/rules/`, `docs/` (outside `docs/deployment-plan/`), `core/` and `api/` with no hit left; `scripts/check-guidance-names.py` passes
- [ ] Every row of **Rules this plan bends** has the user's answer, and its rule is updated
- [ ] Version bump: patch (VERSION, core/version.go, MARKETING_VERSION together)
- [ ] This plan: Status → Landed in #N (date); a Landed note lists every difference from the plan
- [ ] docs/deployment-plan/spike-20/deployment-plan.md: map row status; docs/deployment-plan/spike-20/completed.md: one short paragraph
- [ ] docs/ideas/performance-tests.md keeps only what did not ship; docs/ideas/README.md's line says so
- [ ] PR description: what shipped, AC evidence, the budget table (old, three medians, new), deviations, manual check
```

## 10. Manual check

1. On an idle Mac, run `scripts/check-pr.sh`: see `PASS  go-perf` and the report with a figure for every budget, `—` where no ancestor was recorded (AC-2.1, AC-4.2).
2. Run it again while `go test ./...` runs in another terminal; if `go-perf` fails, see the busy line (AC-2.5).
3. Run `scripts/check-pr.sh` in a Linux container: see `SKIP  go-perf  not macOS` and `go-perf (needs macOS)` in the FAIL line (AC-2.2).
4. Open the PR's CI run: both `go test` steps pass, no step sets `PROVENENCIA_PERF`, and the logs show `not checked outside go-perf` (AC-1.3).

## 11. Risks and stop conditions

| Risk | Mitigation |
| --- | --- |
| A count bound fails today's code | STEP-7 and STEP-3 log each count; the bounds leave ten times headroom |
| `-run 'Perf$'` misses a timing test | D-2's name check fails any `Within` outside a `…Perf` test |

**Stop and report if:**

- A D-6 count is not below its bound on `main`'s code at either size, or a `Linear` check fails on `main`'s code.
- A D-13 test cannot build its input from one `n` without changing what it asserts.
- A median in STEP-10 differs by more than 30% between two of the three idle runs.
- `go-perf` takes more than 30 minutes (its timeout is 45; the country writes alone take about 3 minutes at 3 runs), or `go-test` takes over a minute longer than on `main`.
- A test asserts a result that depends on a size D-3 shrinks.
- A counted function runs on a goroutine its caller does not wait for.

## 12. Open questions

None.

## 13. PR

**Title:** S20-23 — Timing tests run on the Mac, and CI checks no time
**Body:** objective in one sentence; what shipped against each US; AC evidence; the budget table; deviations; manual check; `Plan: docs/deployment-plan/spike-20/prs/S20-23-timing-tests-on-the-mac.md`.

## Landed

Differences from the plan: the three idle medians came from one `check-pr` run and two direct runs of the `go-perf` command, and the first started at a load of 11 on 8 cores. `TestListMergeMatchesReloadPerf` times the first filtered read after each write (the write repeats in `Setup`), with the city budget at 120 ms from the busy-place median. Shared budget constants were split where two tests shared one (`budgetWarm16000`, `budgetHouseholdCold` and `Warm`, `budgetTimelineCold` and `Warm`, `budgetFamilyChildren`, `budgetMarriages`, `budgetClaims20000`); the ratios are named constants. `perftest.Within` runs a fresh 21 on a retry, not 14 more. `perf-report.py` leaves dirty records out of the comparison on `main`. Batch 8's second rule already carried its rewording.
