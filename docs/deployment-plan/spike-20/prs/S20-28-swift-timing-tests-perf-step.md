# S20-28 — The Swift timing tests check time only in the perf step

**Status:** Landed in #1276 (2026-12-12)
**Spike / slice:** Spike 20 · Slice 8 — Timing tests
**Map row:** [`../deployment-plan.md`](../deployment-plan.md#pr-map)
**Brief:** — (no chrome change: tests and the gate scripts only)
**Board:** —
**Depends on:** S20-23 (landed [#1202](https://github.com/Jake-Robins-Studios/provenencia/pull/1202))
**Blocks:** —
**Branch:** `s20-28-swift-timing-tests-perf-step`
**Version bump:** patch — `CatalogListRows.merge` returns the path it took, a change a researcher cannot see, as S20-23's counters did ([`docs/versioning.md`](../../../versioning.md))
**Skills to load:** [`add-swift-test`](../../../../.agents/skills/add-swift-test/SKILL.md); read [`.agents/skills/review-pr/lenses/performance.md`](../../../../.agents/skills/review-pr/lenses/performance.md) for what a budget guards
**Rules that bind:** `.cursor/rules/swift-tests.mdc`, `.cursor/rules/go-tests.mdc` ("Timing tests", the Go rule this PR mirrors)
**Context:** [`docs/ideas/performance-tests.md`](../../../ideas/performance-tests.md#direction-user-2026-12-07) ("The Swift timing tests"); working rules (Batch 8): "Time is checked on the Mac, once, alone", "A guard on an algorithm counts, it does not time", "One decision rule for every budget, in one helper"; [S20-23's plan](S20-23-timing-tests-on-the-mac.md) D-1 to D-11 and its **Landed** note; S20-06's ship log GATE-1
**Planned:** 2026-12-11 against `main` @ `3eeaf59`
**Review:** [`S20-28-swift-timing-tests-perf-step.review.md`](S20-28-swift-timing-tests-perf-step.review.md) — Fits / Ready with changes after fixes; 2 rounds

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

The Swift timing tests stop failing PRs that do not touch the code they time. The two merge tests that guard an algorithm stop timing and assert the path `CatalogListRows.merge` took, in every run. The two budgets left move onto one helper in `Timing.swift` that takes `core/perftest`'s decision rule, and they check time only in a new `swift-perf` step of `scripts/perf.sh`, on the user's Mac, at full size, one test at a time, after the load check. The ordinary `xcode-test` step runs the same tests on a small fixture and checks no time. Each figure joins the Go figures in the history file, so `perf-report.py` shows its change against `main`.

**Why now.** S20-06's round-1 gate failed on `CatalogListMergeTests.listRowsLargeWriteTakesTheOnePass` while four reviewers ran tests on the Mac; alone it passed at 36 ms against a 55 ms ceiling (GATE-1). The same test failed once in S18-12. The user put the Swift half of Batch 8 on the map on 2026-12-10, and chose counts for the two merge guards on 2026-12-11.

**What stays.** What every test asserts about results. The `xcode-test`, `swift-warnings` and `localizable-built` steps and their commands. `go-perf` and its selection. What the app does.

## 2. User stories

**US-1.** As a contributor, when my PR does not touch timed Swift code, `xcode-test` never fails it on time.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-1.1 | `scripts/test.sh swift` with `PROVENENCIA_PERF` unset, on a Mac loaded with one `yes > /dev/null` per core | Passes. Each `PerfTest` call runs its work once and prints D-6's not-checked line |
| AC-1.2 | The same run | Each fixture D-4 shrinks is built at its small size |
| AC-1.3 | `rg '\.measure\s*\{|ContinuousClock\.now\s*-' macos/ProvenenciaTests` | Hits only in `Timing.swift` |

**US-2.** As the user, a merge guard fails wherever the merge regresses, with no clock.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-2.1 | A write touching 2 ids, then 16, of a 2,000-row list | `merge` returns `.indexed` |
| AC-2.2 | A write touching 17 ids, and the 200-id write (100 replaced, 100 dropped) | `.onePass`, and the rows equal `mergeSorted`'s |

**US-3.** As the user, `scripts/perf.sh` on my Mac times every Swift budget alone, at full size, with the Go rule.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-3.1 | `scripts/perf.sh` on an idle Mac, on a branch that changes a file under `macos/` | Prints `PASS  swift-build`, then `PASS  swift-perf`; the report table holds a row for each Swift `within` and for each `measure` in a `…PerfTests` file |
| AC-3.2 | A budget whose median of 7 is over and whose median of 21 is under | Passes; its record says `"retried": true` |
| AC-3.3 | Both medians over (a throwaway budget of 1 ms in `L10nResolutionPerfTests`) | `swift-perf` fails: `1000 formatted strings took <m21> ms, over the 1 ms budget (median of 21 runs, after a median of 7 of <m7> ms)` |
| AC-3.4 | `PerfTest.within` called from a test whose file does not end in `PerfTests.swift` | The test records an issue: `<fileID>: a timing test lives in a file whose name ends in PerfTests.swift, so swift-perf runs it`; the work still runs once |
| AC-3.5 | A throwaway file XPerfTests.swift under `macos/ProvenenciaTests/` that declares no `struct XPerfTests` | `swift-perf` fails before `xcodebuild`: `swift-perf: XPerfTests.swift declares no suite XPerfTests` |
| AC-3.6 | No `…PerfTests.swift` file, or a run whose output holds no `Test run with <n> tests` line with `n` over 0 | `swift-perf` fails: `swift-perf: no timing test ran` |

**US-4.** As the user, the gate runs each timing step only when the branch could move it.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-4.1 | `scripts/perf.sh` on a branch that changes only `macos/` | `SKIP  go-perf  no change under api/, core/, go.mod, go.sum or the perf scripts`; `swift-build` and `swift-perf` run |
| AC-4.2 | A branch that changes only `core/` | `SKIP  swift-build` and `SKIP  swift-perf`, each `no change under macos/ or the perf scripts`; `go-perf` runs |
| AC-4.3 | A branch that changes only `docs/`, on Linux | The three SKIP lines and `perf: PASS`; `scripts/gate.sh` calls `perf.sh` and prints no `SKIP perf` line of its own |
| AC-4.4 | A branch that changes `macos/`, off macOS | `SKIP  swift-build  not macOS`, `SKIP  swift-perf  not macOS`, and `swift-build (needs macOS)` and `swift-perf (needs macOS)` join the failures, as `go-perf` does today |

## 3. Scope

| In | Covered by |
| --- | --- |
| `CatalogListRows.merge` returns its path; the two merge guards assert it | STEP-1, AC-2.1, AC-2.2 |
| `PerfTest` in `Timing.swift`: the rule, `size`, the marker, the record | STEP-2, AC-1.1, AC-3.2–3.4 |
| The merge figures, the strings budget and the layout figure moved onto it; the merge fixtures shared; `bestOfMilliseconds` and `milliseconds` go | STEP-3, STEP-4, AC-1.2, AC-1.3 |
| `scripts/test.sh swift-build` and `swift-perf` | STEP-5, AC-3.5, AC-3.6 |
| `perf.sh` owns which step runs, through one `perf_step`; `gate.sh` always calls it | STEP-6, AC-3.1, AC-4.1–4.4 |
| `check-patterns.py` `test-clock` covers the Swift tests | STEP-7, AC-1.3 |
| Swift budgets re-set from idle Mac medians | STEP-8 |
| Guidance, the idea file, the map | STEP-9 |

| Out | Home |
| --- | --- |
| A count for `mergeSorted`'s one pass (a slip to O(n × k) inside it); it stays a budget | [`docs/ideas/performance-tests.md`](../../../ideas/performance-tests.md) (STEP-9 adds the bullet) |
| `withinRatio` and a warm run in Swift | not planned: no Swift timing needs them once the guards count |
| The self-hosted Mac runner, change-point detection | [`docs/ideas/performance-tests.md`](../../../ideas/performance-tests.md) |

## 4. Current state

| Area | Where | Today |
| --- | --- | --- |
| Helper | `macos/ProvenenciaTests/Timing.swift` `milliseconds(_:)`, `bestOfMilliseconds(runs:prepare:_:check:)`, `bestOfMilliseconds(runs:_:)` | Fastest of n, checked in every run, under any load |
| Merge path | `macos/App/Features/Workspace/Session/CatalogListMerge.swift` `CatalogListRows.merge(_:replacing:)`, `indexedMergeLimit` (16) | Returns nothing, so a test can tell which path ran only by its time; callers `CatalogQueryRefresh.mergedRows` (`merge:` closure), `CatalogListMergeTests` |
| Merge budgets | `macos/ProvenenciaTests/CatalogListMergeTests.swift` `mergeSortedAtScaleStaysUnderCeiling` (20,115 rows < 120 ms; 80,000 printed), `listRowsAtScaleStaysUnderCeiling` (indexed 20,115 < 50 ms; three figures printed), `listRowsLargeWriteTakesTheOnePass` (`chosen < onePass * 2 + 5`; ids at `$0 * 90 + 7`, so the list needs 17,918 rows); helpers `bestMergeMilliseconds(rows:)`, `bestMilliseconds(rows:indexed:)`, `personRow(_:_:)`, `SplitMix` (all `private`) | Full size in every run; GATE-1 failed here |
| Log-only timing | same file `sessionPatchKeepsTheCachedRowsBuffer` | Prints a `ContinuousClock.now` difference beside its buffer assert |
| L10n budget | `macos/ProvenenciaTests/L10nResolutionTests.swift` `formatDoesNotReparseTheStringsTable` | 1,000 calls < 250 ms, one run, `ContinuousClock.now - start` |
| Layout figure | `macos/ProvenenciaTests/PVProvenanceSheetLayoutTests.swift` `firstLayoutAt300And1200Records` (`@Suite(.serialized, .hostedWindows)`, `@MainActor`) | Best of 3 printed, no budget; asserts one document height at 300 and 1,200 records |
| Swift run | `scripts/test.sh` `swift_test` | `xcodebuild test` with the project, scheme, destination and `CODE_SIGNING_ALLOWED=NO`; no build-only or run-only form |
| Perf step | `scripts/perf.sh` `go_perf`, `cpu_busy`, `wait_for_idle` | Go only; fails off macOS whatever the branch changed |
| Gate | `scripts/gate.sh` `perf_relevant` | Calls `perf.sh` only on a Go or perf-script change, so a Swift change is never timed |
| Shared | `scripts/lib/checks.sh` `go_changed`, `branch_files`, `on_mac` | No Swift counterpart of `go_changed` |
| Report | `scripts/perf-report.py` | Reads any record with `commit`, `at`, `test`, `what`, `ns`; its docstring names only `go-perf` |
| Pattern gate | `scripts/check-patterns.py` `RULES` `test-clock` | Go test files only |
| Scheme | `macos/Provenencia.xcodeproj/xcshareddata/xcschemes/Provenencia.xcscheme` `TestAction` | Debug; tests hosted in the app (`TEST_HOST`), not sandboxed (`macos/App/Resources/Provenencia.entitlements`) |

**Precedent.** S20-23 ([#1202](https://github.com/Jake-Robins-Studios/provenencia/pull/1202)): copy `core/perftest/perftest.go`'s rule (`decide`, `sample`, `median`, `once`, `needPerfName` on `Within` only), its messages and its record line; `perf.sh`'s `go_perf` and its busy block become `perf_step`'s first caller. Do not copy `GC`, `Warm`, `Count` or `WithinRatio`: the Swift tests need none. Shared fixtures live in `*Fixtures.swift` files as free functions (`CatalogFixtures.swift` `catalogArtifact`).

## 5. Decisions

| ID | Decision | Why | Rejected |
| --- | --- | --- | --- |
| D-1 | Time is checked only when the test process reads `PROVENENCIA_PERF=1`. `scripts/test.sh swift-perf` always passes `TEST_RUNNER_PROVENENCIA_PERF=1` (`xcodebuild` hands it to the test host without the prefix), and a `TEST_RUNNER_` copy of `PROVENENCIA_PERF_LOG`, `_COMMIT` and `_DIRTY` when set. Elsewhere each call runs once, prints, checks nothing | Working rule (Batch 8) "Time is checked on the Mac, once, alone"; S20-23 D-1 | A scheme argument (the ordinary run would carry it) |
| D-2 | A Swift budget lives in `macos/ProvenenciaTests/<Name>PerfTests.swift`, whose one suite is `struct <Name>PerfTests`. `PerfTest.within` reads `Test.current`'s `sourceLocation.fileID` and records AC-3.4's issue, then still runs, when it does not end in `PerfTests.swift` or no test is running. `measure` runs anywhere and checks no marker, as Go's `Measure`. `swift-perf` selects `-only-testing:ProvenenciaTests/<Name>PerfTests` for each such file | As `needPerfName` reads `t.Name()`; `xcodebuild` has no name or tag filter | A Swift Testing tag |
| D-3 | `PerfTest` holds `core/perftest`'s rule: the median of 7 runs, each `prepare` (untimed), the timed `run`, then `check` (untimed); over the budget, a fresh sample of 21 decides. A first run over 5 s makes a sample 3 runs (first) or 7 (retry). Its functions are synchronous and not actor-isolated, its closures not `@Sendable`, so a `@MainActor` test calls it in place. The build is the Debug one `xcode-test` makes | Working rule (Batch 8), one decision rule; today's budgets were set in Debug | A Release build |
| D-4 | `PerfTest.size(_ full:, small:)` is `full` only under D-1's variable. The merges: `size(20_115, small: 2_000)` and `size(80_000, small: 8_000)`; the strings: `size(1_000, small: 100)`. The path guards (D-5) run at 2,000 rows and need no full size. The provenance sheet keeps 300 and 1,200 records: its height assert needs both past the fold | The asserts hold at the small sizes | — |
| D-5 | `CatalogListRows.merge` returns `@discardableResult` `MergePath` *(new)*: `.indexed` or `.onePass`: `.onePass` whenever the method ends in `mergeSorted`, the mid-loop fallback included. The two guards become path asserts in `CatalogListMergeTests` (§8); their figures become `measure`s; the table in Design → macOS says what each timing becomes. `sessionPatchKeepsTheCachedRowsBuffer` loses its printed time | Working rule (Batch 8) "A guard on an algorithm counts" (user, 2026-12-11: count these two); a returned value needs no shared counter | A `workcount`-style static counter: shared state under parallel tests |
| D-6 | Lines `PerfTest` prints, `<ms>` with one decimal: `within` outside the step `<what>: <ms> ms (budget <b> ms, not checked outside swift-perf)`, inside `<what>: <ms> ms (budget <b> ms)`; `measure` outside `<what>: <ms> ms (not checked outside swift-perf)`, inside `<what>: <ms> ms (median of <n> runs)`; the failure is AC-3.3's. `<b>` is the budget in whole milliseconds. Over means the median is greater than the budget. `what` is the fixed string the macOS table gives; it never carries the size a run used, so `main`'s figure compares | Go's messages; one `what` per figure for the report | — |
| D-7 | When `PROVENENCIA_PERF_LOG` is set and the step is on, every `within` and `measure` appends one line in `core/perftest`'s shape (`commit`, `dirty`, `at`, `test`, `what`, `ns`, `budget_ns`, `runs`, `retried`; no `ratio`, `den_ns` or `count`), creating the file if missing. `at` is UTC RFC 3339 to the second (`2026-12-11T10:00:00Z`). `test` is the fileID's last component without `.swift`, `/`, and `Test.current.name` without its trailing `()`. A file that cannot be written records an issue. `perf-report.py` reads it as is | One history, one report | — |
| D-8 | `scripts/test.sh` gains two targeted forms sharing `swift`'s flags through one `xcodebuild_tests <action>` function: `swift-build` (`build-for-testing`) and `swift-perf` (`test-without-building`, `-parallel-testing-enabled NO`, D-1's variables, D-2's selection). Before it runs, `swift-perf` lists `macos/ProvenenciaTests/*PerfTests.swift` (that folder only), fails AC-3.6 when there is none, and fails AC-3.5 when a file has no non-comment line matching `(struct|class) <Name>\b`. After, it fails AC-3.6 when its output holds no line matching `Test run with [1-9][0-9]* tests?` | `test.sh` owns every test command; one test at a time is "alone" | `xcodebuild test` (the build's tail lands on the first runs) |
| D-9 | `perf.sh` decides which steps run, from one `perf_scripts` array (`scripts/perf.sh`, `scripts/perf-report.py`, `scripts/test.sh`, `scripts/lib/checks.sh`): `go-perf` when `go_changed "${perf_scripts[@]}"`; `swift-build` and `swift-perf` when `branch_files macos "${perf_scripts[@]}"` lists a file (or no base). With neither, the SKIP lines and `perf: PASS`, before any macOS check. Off macOS each wanted step prints `SKIP … not macOS` and adds its `(needs macOS)` failure. Order: `run swift-build scripts/test.sh swift-build`; `perf_step go-perf go_perf`; `perf_step swift-perf swift_perf`; `perf-report.py` once. A failed `swift-build` skips `swift-perf` with `swift-build failed` and adds it to the failures | One home for "which branch moves which budget" | — |
| D-10 | `perf_step <name> <fn>` *(new, `perf.sh`)* holds today's sequence around `go-perf`: `wait_for_idle <name>`, on a busy Mac `skip <name> "the Mac is busy"` and `<name> (Mac busy)` in the failures; else `run <name> <fn>`; after a FAIL, the after-run busy line. `wait_for_idle` and its messages take the name. A busy wait skips only its own step. The 60 s wait covers the build's and `go-perf`'s tails: Go's processes exit with the step, and a wait still busy asks the user as `go-perf`'s does today | One copy of the load rule | A second copy for `swift-perf` |
| D-11 | Every Swift budget is re-set as S20-23 D-11 does: 2.5 × the largest of three `swift-perf` medians on an idle Mac, rounded up to 10 ms under 1 s, never under 5 ms; each comment one line: median, date, factor | Working rule (Batch 8) | — |
| D-12 | `check-patterns.py` `test-clock` adds `macos/ProvenenciaTests/*.swift` to its files, `\.measure\s*\{|(Continuous|Suspending)Clock\.now\s*-|\.duration\(to:` to its pattern (an alternation with `\btime\.Since\(`) and `macos/ProvenenciaTests/Timing.swift` to its excludes; its message becomes "time a test through `core/perftest` (Go) or `PerfTest` (Swift, `Timing.swift`)" | One rule for "no test times by hand" | `ContinuousClock.now` alone (`QueryHandleWaiting.swift`'s deadlines) |

**Rules this plan bends.** None. Batch 8's working rules name Go and bind S20-23; this PR applies all three to Swift, as the user chose (2026-12-10, 2026-12-11), and STEP-9 widens their wording.

## 6. Design

### Codebase fit

| New *(this PR adds)* | Kind | Closest existing | Why not reuse or extend it |
| --- | --- | --- | --- |
| `CatalogListRows.MergePath` *(new)* | enum | `merge`'s local `indexed` | The local becomes the returned value |
| `PerfTest` *(new)*, in `Timing.swift` | test helper (caseless `enum`) | `bestOfMilliseconds`; `core/perftest` | The first is replaced; the second is Go. Go's names, lowercased |
| `PerfTest.decide` *(new)* | pure func | `perftest.decide` | The rule over a `sample(side) -> Duration` closure, so `TimingRuleTests` scripts durations |
| `PerfTest.historyLine` *(new)* | pure func | `perftest.record`'s `line` | Builds the JSON `Data`; the append writes it |
| `CatalogListMergeFixtures.swift` *(new)*: `catalogListPersonRow(_:_:)`, `SplitMix` | fixtures | the `private` copies in `CatalogListMergeTests` | Moved, so two suites share them |
| `CatalogListMergePerfTests.swift`, `L10nResolutionPerfTests.swift` *(new)* | test files | the files they leave | D-2's marker |
| `TimingRuleTests.swift` *(new)* | test file | `core/perftest/perftest_test.go` | Tests the rule; its name does not end in `PerfTests` |
| `xcodebuild_tests`, `swift_build`, `swift_perf` *(new)* | shell funcs, `scripts/test.sh` | `swift_test` | `swift_test` calls `xcodebuild_tests test` |
| `perf_step`, `perf_scripts`, `swift_perf` *(new)* | shell, `scripts/perf.sh` | the block around `run go-perf go_perf`; `gate.sh` `perf_relevant` | Both move here |

```swift
enum PerfTest {
    static var isOn: Bool                      // PROVENENCIA_PERF == "1"
    static func size(_ full: Int, small: Int) -> Int
    struct Timed<State> {
        var prepare: () -> State
        var run: (inout State) -> Void
        var check: (State) -> Void = { _ in }
    }
    @discardableResult static func within<S>(_ what: String, budget: Duration, _ timed: Timed<S>,
        sourceLocation: SourceLocation = #_sourceLocation) -> Duration
    @discardableResult static func measure<S>(_ what: String, _ timed: Timed<S>,
        sourceLocation: SourceLocation = #_sourceLocation) -> Duration
    struct Verdict { var median: Duration; var runs: Int; var firstMedian: Duration; var firstRuns: Int; var retried: Bool; var over: Bool }
    static func decide(sample: () -> Duration, over: ((Duration) -> Bool)?) -> Verdict
    static func historyLine(test: String, what: String, ns: Int64, budgetNS: Int64, runs: Int, retried: Bool,
        environment: [String: String], at: Date) -> Data
}
```

A failure is `Issue.record(Comment(rawValue: …), sourceLocation:)`.

**Builds on.** The precedent in §4; `checks.sh` `run`, `skip`, `branch_files`, `go_changed`; Swift Testing's `Test.current`.
**Deletes.** `milliseconds(_:)`, both `bestOfMilliseconds`; `CatalogListMergeTests.bestMergeMilliseconds`, `bestMilliseconds`, `personRow`, `SplitMix` (moved); the three timed tests in `CatalogListMergeTests` and `formatDoesNotReparseTheStringsTable` in `L10nResolutionTests` (replaced, D-5 and the macOS table); the `ContinuousClock` lines of `sessionPatchKeepsTheCachedRowsBuffer`; `gate.sh` `perf_relevant`; the idea file's Swift bullet.
**Next adds.** None named: no map row or idea file names another Swift timing. When one comes, it is a `…PerfTests.swift` file on `PerfTest`, and `swift-perf` finds it with no list to edit.

### Reach

None — no new path into app code; the gate gains steps, covered by US-3.

### Scale

Full sizes: 20,115 rows is the large fixture's Person list at the map's 16,000 persons; 80,000 is four times it. `swift-perf` runs four tests: two budgets and seven `measure`s; at 7 runs, the 80,000-row merges included, it takes under two minutes after the build. `xcode-test` gets faster: no merge builds more than 8,000 rows.

### Edges

- **Assumptions.** `-only-testing:ProvenenciaTests/<Suite>` selects a Swift Testing suite, `-parallel-testing-enabled NO` runs one test at a time, and `TEST_RUNNER_` variables reach the hosted test: STEP-5 checks each by a run's output, and a failure is a Stop condition. A `@discardableResult` return keeps `CatalogQueryRefresh.mergedRows`' single-expression `merge:` closure compiling; a warning there fails `swift-warnings`.
- **Neighbors.** 16 touched ids is `.indexed` and 17 `.onePass` (AC-2.1, AC-2.2). A `…PerfTests` suite with only `measure`s runs in `swift-perf` and records its figures. A `within` outside such a file records an issue in every run (T-6), so it cannot escape the step.
- **Removed inputs.** With `PROVENENCIA_PERF_LOG` unset (every targeted run), nothing is written; `perf-report.py` prints `no figures` for a commit with none.
- **Real data.** None — no table or seed drives a rule.
- **Untrusted size.** None — the tests build their own fixtures.

### Schema

None — no catalog change.

### Go core

None — `core/perftest` is read, not changed.

### FFI

None —

### macOS

| Test today | Becomes | In |
| --- | --- | --- |
| `mergeSortedAtScaleStaysUnderCeiling` | `mergeSortedAtScale`: `within("mergeSorted at 20115 rows", budget:)` at `size(20_115, small: 2_000)`; `measure("mergeSorted at 80000 rows")` at `size(80_000, small: 8_000)` | `CatalogListMergePerfTests` |
| `listRowsAtScaleStaysUnderCeiling` | `listRowsAtScale`: `measure`s `merge, indexed, 20115 rows`, `merge, indexed, 80000 rows`, `merge, one pass, 20115 rows`, `merge, one pass, 80000 rows` (the D-4 sizes; the one pass touches 17 ids as today's fallback does); the guard is T-1's path assert | `CatalogListMergePerfTests` |
| `listRowsLargeWriteTakesTheOnePass` | `listRowsLargeWrite`: `measure`s `200-id write at 20115 rows, mergeSorted` and `200-id write at 20115 rows, merge` at `size(20_115, small: 2_000)`, ids at `$0 * (count / 200) + 7`; the guard is T-1's path assert | `CatalogListMergePerfTests` |
| `formatDoesNotReparseTheStringsTable` | the same name: `within("1000 formatted strings", budget:)`, the count from D-4 | `L10nResolutionPerfTests` |
| `firstLayoutAt300And1200Records` | the same name and file: `measure("first layout at 300 records")` and `measure("first layout at 1200 records")`; `run` builds and lays out the host into the test's `var last`, the heights are read from it after each `measure` | `PVProvenanceSheetLayoutTests` (stays; its figure prints and is not recorded, D-2) |

`CatalogListMergeTests` and `CatalogListMergePerfTests` call `catalogListPersonRow` and `SplitMix` from `CatalogListMergeFixtures.swift`.

### Strings

None — no user-facing copy.

## 7. Steps

The implementer works on the user's Mac: STEP-5, STEP-6 and STEP-8 run `xcodebuild` and time on it.

**STEP-1 — `merge` returns its path; the guards assert it**
Files: `macos/App/Features/Workspace/Session/CatalogListMerge.swift`, `macos/ProvenenciaTests/CatalogListMergeFixtures.swift` *(new)*, `macos/ProvenenciaTests/CatalogListMergeTests.swift`. Skill: `add-swift-test`.
Do: D-5's `MergePath`; move `personRow` (as `catalogListPersonRow`) and `SplitMix` to the fixtures file, and point every caller in `CatalogListMergeTests` at them; write T-1.
Check: `scripts/test.sh swift -only-testing:ProvenenciaTests/CatalogListMergeTests` passes, with no new warning in its build.

**STEP-2 — `PerfTest` and its rule**
Files: `macos/ProvenenciaTests/Timing.swift`, `macos/ProvenenciaTests/TimingRuleTests.swift` *(new)*.
Do: `PerfTest` as Codebase fit sketches it, per D-1, D-2, D-3, D-6, D-7. Keep `bestOfMilliseconds` and `milliseconds` until STEP-4. Write T-2 to T-8.
Check: `scripts/test.sh swift -only-testing:ProvenenciaTests/TimingRuleTests` passes.

**STEP-3 — The merge timings**
Files: `CatalogListMergeTests.swift`, `macos/ProvenenciaTests/CatalogListMergePerfTests.swift` *(new)*.
Do: per the macOS table, with `budget: .milliseconds(120)` until STEP-8; delete the old three tests and their helpers; drop the clock lines of `sessionPatchKeepsTheCachedRowsBuffer`.
Check: `scripts/test.sh swift -only-testing:ProvenenciaTests/CatalogListMergePerfTests` passes and prints the not-checked lines.

**STEP-4 — The strings and layout timings; the old helper goes**
Files: `macos/ProvenenciaTests/L10nResolutionTests.swift`, `macos/ProvenenciaTests/L10nResolutionPerfTests.swift` *(new)*, `macos/ProvenenciaTests/PVProvenanceSheetLayoutTests.swift`, `Timing.swift`.
Do: per the macOS table, with `budget: .milliseconds(250)` until STEP-8; delete `milliseconds(_:)` and both `bestOfMilliseconds`.
Check: `rg 'bestOfMilliseconds|func milliseconds' macos` finds nothing; AC-1.3's `rg` hits only `Timing.swift`; `scripts/test.sh swift` passes.

**STEP-5 — `test.sh swift-build` and `swift-perf`**
Files: `scripts/test.sh`.
Do: D-8, D-1. Header: the two forms under "Targeted runs" (a `swift-perf` after an edit needs `swift-build` first), and `xcode-test`'s line says the timing tests run small there.
Check: `scripts/test.sh swift-build` succeeds; `scripts/test.sh swift-perf` prints D-6's in-step lines for both `…PerfTests` suites and a `Test run with 4 tests` line; a throwaway `struct Wrong` in `L10nResolutionPerfTests.swift` gives AC-3.5's line (reverted).

**STEP-6 — `perf.sh` decides; `gate.sh` calls it**
Files: `scripts/perf.sh`, `scripts/gate.sh`.
Do: D-9, D-10. `swift_perf` passes the log variables as `go_perf` does. `perf.sh`'s header states the rule once; `gate.sh`'s points at `perf.sh --help`.
Check: with the step committed, `scripts/perf.sh` prints `swift-build`, `go-perf`, `swift-perf` in that order and the report; `scripts/perf.sh --base HEAD` prints the three SKIP lines and `perf: PASS` (AC-4.3).

**STEP-7 — `test-clock` covers Swift**
Files: `scripts/check-patterns.py`.
Do: D-12.
Check: `python3 scripts/check-patterns.py` passes; a throwaway `let t = ContinuousClock.now - start` in `L10nResolutionTests.swift` is a finding (reverted).

**STEP-8 — Budgets from the Mac**
Files: `CatalogListMergePerfTests.swift`, `L10nResolutionPerfTests.swift`.
Do: on an idle Mac, run `scripts/test.sh swift-perf` three times; set the two budgets per D-11. Put the three medians of every figure in the PR body.
Check: a fourth run passes.

**STEP-9 — Guidance and docs**
Files: `.cursor/rules/swift-tests.mdc` (a "Timing tests" section: a guard counts, D-1, D-2, D-4, D-7 in five lines, pointing at `go-tests.mdc` for the rule), `.agents/skills/add-swift-test/SKILL.md` (one line to that section), `.cursor/rules/go-tests.mdc` ("Timing tests": which branch runs `go-perf` is `perf.sh --help`'s), `.agents/skills/review-pr/lenses/performance.md` (item 6 names `swift-perf`), `.agents/skills/ship-pr/SKILL.md` (the `--no-perf` line; Finish step 0's list and busy paragraph), `.agents/skills/quick-pr/SKILL.md` (Off a Mac, CI, step 7 and the Not run line add `swift-perf`), `.agents/skills/plan-pr/template.md` (the DoD gate line: "perf.sh runs `go-perf` and `swift-perf` by what the branch changes (`scripts/perf.sh --help`)"), `scripts/perf-report.py` docstring, `docs/ideas/performance-tests.md` (the Swift bullet goes; the `mergeSorted` count bullet comes), the map's Batch 8 working rules (each names Swift beside Go), `docs/deployment-plan/spike-20/completed.md`, the map row, this plan.
Do: per the Definition of done.
Check: `python3 scripts/check-plan-docs.py docs/deployment-plan/spike-20/prs/S20-28-swift-timing-tests-perf-step.md` passes; `scripts/lint.sh` prints `lint: PASS`.

Commits: one per behavior. The subject is one full imperative sentence ending in a period ("Time the Swift budgets only in the perf step.").

## 8. Tests

| ID | Layer | File · test | Case: input → expected | Covers |
| --- | --- | --- | --- | --- |
| T-1 | Swift | `CatalogListMergeTests.swift` `mergeTakesTheIndexedPathUpToTheLimit` *(new)* | 2,000 rows; each write replaces its first id with a fresh row and drops the rest, all ids distinct rows of the list: 2 touched → `.indexed`; 16 → `.indexed`; 17 → `.onePass`; the 200-id write → `.onePass`; each result equals `mergeSorted`'s | AC-2.1, AC-2.2, D-5 |
| T-2 | Swift | `TimingRuleTests.swift` `medianOfSevenUnderBudget` *(new)* | `decide` with samples 1…7 ms, budget 10 ms → median 4 ms, `runs == 7`, not retried | D-3 |
| T-3 | Swift | `TimingRuleTests` `overThenUnderRetries` *(new)* | 7 samples of 12 ms, then 21 of 8 ms, budget 10 ms → retried, not over, median 8 ms, `firstRuns == 7` | AC-3.2, D-3 |
| T-4 | Swift | `TimingRuleTests` `overTwiceFails` *(new)* | 28 samples of 12 ms → retried, over | AC-3.3, D-3 |
| T-5 | Swift | `TimingRuleTests` `slowFirstRunTakesThree` *(new)* | first sample 6 s, then 12 ms, budget 10 ms → `firstRuns == 3`; the retry's first sample 6 s → `runs == 7` | D-3 |
| T-6 | Swift | `TimingRuleTests` `withinOutsidePerfFileRecordsAnIssue` *(new)* | `withKnownIssue { PerfTest.within("x", budget: .seconds(1), PerfTest.Timed(prepare: {}, run: { _ in })) } matching: { $0.comments.contains { $0.rawValue.contains("ends in PerfTests.swift") } }` (this file is not a `…PerfTests` file); `measure` with the same `Timed` records no issue | AC-3.4, D-2 |
| T-7 | Swift | `TimingRuleTests` `historyLineMatchesGo` *(new)* | `historyLine` with environment `PROVENENCIA_PERF_COMMIT=abc`, `PROVENENCIA_PERF_DIRTY=1`, `at` 2026-12-11 10:00 UTC → keys exactly `commit`, `dirty`, `at`, `test`, `what`, `ns`, `budget_ns`, `runs`, `retried`; `dirty == true`; `at == "2026-12-11T10:00:00Z"` | D-7 |
| T-8 | Swift | `TimingRuleTests` `sizeIsSmallOutsideTheStep` *(new)* | `PerfTest.size(20_115, small: 2_000)` with `PROVENENCIA_PERF` unset → 2,000 | D-4 |
| T-9 | Swift | `CatalogListMergePerfTests`, `L10nResolutionPerfTests` (moved) | ordinary run: the result asserts at the small sizes; `swift-perf`: the budgets of STEP-8 | AC-1.1, AC-1.2, AC-3.1 |

The scripts have no test, as S20-23's had none: AC-3.5, AC-3.6 and US-4 are checked in STEP-5, STEP-6 and the manual check.

Must stay green: everything `scripts/gate.sh` runs. Most likely to break: `CatalogListMergeTests` (fixtures moved) and `swift-warnings` (the `merge:` closure, D-3's isolation).

## 9. Definition of done

```
- [ ] Every AC in §2 is true: test name or manual check line for each
- [ ] Every T-# in §8 exists and passes
- [ ] scripts/lint.sh prints lint: PASS before the implementer reports; the orchestrator's gate.sh --no-perf run, beside review, prints gate: PASS (no perf); the orchestrator's one full run on the head merged with main prints gate: PASS with swift-build, go-perf and swift-perf run (this branch changes scripts/test.sh, so all three run)
- [ ] No Out line was implemented; no code outside §4 / §6 was refactored
- [ ] New user-facing copy is in L10n + Localizable.xcstrings; no stale strings left — none added
- [ ] Sweep: `rg 'bestOfMilliseconds|perf_relevant|listRowsLargeWriteTakesTheOnePass|StaysUnderCeiling'` across `.agents/`, `.cursor/rules/`, `docs/*.md`, `scripts/` and `macos/` has no hit; `scripts/check-guidance-names.py` passes (lint.sh runs it)
- [ ] Every row of **Rules this plan bends** has the user's answer, and its rule is updated — none
- [ ] UI matches the brief inventory — no UI
- [ ] Version bump: patch (VERSION, core/version.go, MARKETING_VERSION together)
- [ ] This plan: Status → Landed in #N (date); a Landed note lists every difference from the plan
- [ ] deployment-plan.md: map row status, Batch 8 working rules widened (STEP-9); completed.md: one short paragraph of what shipped
- [ ] docs/ideas/performance-tests.md: the Swift bullet goes, the `mergeSorted` count bullet is added
- [ ] PR description: what shipped, AC evidence, the three medians and the budget of each Swift figure, deviations, manual check
```

## 10. Manual check

1. On the Mac, start one `yes > /dev/null &` per core (`sysctl -n hw.logicalcpu`). Run `scripts/test.sh swift`. It passes and prints `not checked outside swift-perf` beside each figure (AC-1.1). Stop the `yes` processes. Run AC-1.3's `rg`: hits only in `Timing.swift`.
2. On the idle Mac, run `scripts/perf.sh`. It prints `PASS  swift-build`, `PASS  go-perf`, `PASS  swift-perf`, and a report with a row for each Swift figure (`on main` reads `—` until one is recorded on `main`) (AC-3.1).
3. Set `L10nResolutionPerfTests`' budget to `.milliseconds(1)` and run `scripts/test.sh swift-perf`: AC-3.3's line. Revert.
4. With the branch committed, run `scripts/perf.sh --base <ref>` with a ref that leaves only a `macos/` change (AC-4.1), then only a `core/` change (AC-4.2): the SKIP lines those ACs give. Run `scripts/gate.sh --base HEAD`: no `SKIP perf` line from `gate.sh`, and `perf.sh` prints its three SKIP lines and `perf: PASS` (AC-4.3). Off macOS (a Linux checkout), a `macos/` change gives AC-4.4's lines.

## 11. Risks and stop conditions

| Risk | Mitigation |
| --- | --- |
| `xcodebuild` prints a Swift Testing run's summary differently from D-8's pattern | STEP-5's check reads the real line first |

**Stop and report if:**

- The implementer is not on the user's Mac at STEP-5.
- `PROVENENCIA_PERF` is not `"1"` inside the test process under `TEST_RUNNER_PROVENENCIA_PERF=1` (STEP-5's in-step lines do not appear).
- `-only-testing:ProvenenciaTests/<Name>PerfTests` runs no test, or runs tests of other suites.
- Returning `MergePath` from `merge` warns at a caller.
- A median in STEP-8 differs by more than 30% between two of the three idle runs.
- A result assert in a moved test fails at its small size.

## 12. Open questions

None.

## 13. PR

**Title:** S20-28 — The Swift timing tests check time only in the perf step
**Body:** objective in one sentence; what shipped against each US; AC evidence; the Swift budget table (three medians, budget); deviations; manual check; `Plan: docs/deployment-plan/spike-20/prs/S20-28-swift-timing-tests-perf-step.md`.

## Landed

Differences from the plan: the three idle medians of STEP-8 came from three direct `scripts/test.sh swift-perf` runs (one `swift-build` first), not from `perf.sh`; the budgets are 50 ms (`mergeSorted at 20115 rows`, median 17.3 ms) and 40 ms (`1000 formatted strings`, median 14.8 ms). Both `…PerfTests` suites are `@Suite(.serialized)`, so Swift Testing runs their tests one at a time whatever `-parallel-testing-enabled NO` does. `PerfTest` keeps a private `milliseconds(_:)` and the free function is gone. STEP-1's commit also deletes the three timed merge tests (STEP-3 adds their figures back on `PerfTest`). A failed `swift-build` adds `swift-perf (swift-build failed)` to `perf.sh`'s failures. The path guard `mergeTakesTheIndexedPathUpToTheLimit` writes the 200-id case as one replaced id and 199 dropped, as T-1 words it, not 100 and 100. AC-4.1 and AC-4.2 were not run against a ref that leaves only `macos/` or only `core/` (this branch changes the perf scripts, so every step runs against its own base); AC-4.3's SKIP lines were run with `--base HEAD`. Version 0.85.1.
