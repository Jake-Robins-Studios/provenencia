# S20-28 — The Swift timing tests check time only in the perf step

**Status:** Draft
**Spike / slice:** Spike 20 · Slice 8 — Timing tests
**Map row:** [`../deployment-plan.md`](../deployment-plan.md#pr-map)
**Brief:** — (no chrome change: tests and the gate scripts only)
**Board:** —
**Depends on:** S20-23 (landed [#1202](https://github.com/Jake-Robins-Studios/provenencia/pull/1202))
**Blocks:** —
**Branch:** `s20-28-swift-timing-tests-perf-step`
**Version bump:** none — no app or engine code changes; tests, scripts and guidance only ([`docs/versioning.md`](../../../versioning.md))
**Skills to load:** [`add-swift-test`](../../../../.agents/skills/add-swift-test/SKILL.md); read [`.agents/skills/review-pr/lenses/performance.md`](../../../../.agents/skills/review-pr/lenses/performance.md) for what a budget guards
**Rules that bind:** `.cursor/rules/swift-tests.mdc`, `.cursor/rules/go-tests.mdc` ("Timing tests", the Go rule this PR mirrors)
**Context:** [`docs/ideas/performance-tests.md`](../../../ideas/performance-tests.md#direction-user-2026-12-07) ("The Swift timing tests"); working rules (Batch 8): "Time is checked on the Mac, once, alone", "One decision rule for every budget, in one helper"; [S20-23's plan](S20-23-timing-tests-on-the-mac.md) D-1 to D-11 and its **Landed** note; S20-06's ship log GATE-1
**Planned:** 2026-12-11 against `main` @ `3eeaf59`
**Review:** [`S20-28-swift-timing-tests-perf-step.review.md`](S20-28-swift-timing-tests-perf-step.review.md)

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

The Swift timing tests stop failing PRs that do not touch the code they time. They move onto one helper in `Timing.swift` that takes `core/perftest`'s decision rule, and they check time only in a new `swift-perf` step of `scripts/perf.sh`, on the user's Mac, at full size, one test at a time, after the load check. The ordinary `xcode-test` step runs the same tests on a small fixture and checks no time. Each figure joins the Go figures in the history file, so `perf-report.py` shows its change against `main`.

**Why now.** S20-06's round-1 gate failed on `CatalogListMergeTests.listRowsLargeWriteTakesTheOnePass` while four reviewers ran tests on the Mac; alone it passed at 36 ms against a 55 ms ceiling (GATE-1). The same test failed once in S18-12. The user put the Swift half of Batch 8's first rule on the map on 2026-12-10.

**What stays.** What every test asserts about results. The `xcode-test`, `swift-warnings` and `localizable-built` steps and their commands. `go-perf` and its selection. The app's code.

## 2. User stories

**US-1.** As a contributor, when my PR does not touch timed Swift code, `xcode-test` never fails it on time.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-1.1 | `scripts/test.sh swift` with `PROVENENCIA_PERF` unset, on a Mac loaded with one `yes > /dev/null` per core | Passes. Each `PerfTest` call runs its work once and prints `<what>: <ms> ms (budget <b> ms, not checked outside swift-perf)` |
| AC-1.2 | The same run | Each fixture D-4 shrinks is built at its small size (2,000 Person rows for the merges, 4,000 for the large write, 100 formatted strings) |
| AC-1.3 | `rg 'ContinuousClock\(\)\.measure|ContinuousClock\.now -' macos/ProvenenciaTests` | One hit only, inside `Timing.swift` |

**US-2.** As the user, `scripts/perf.sh` on my Mac times every Swift budget alone, at full size, with the Go rule.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-2.1 | `scripts/perf.sh` on an idle Mac, on a branch that changes a file under `macos/` | Prints `PASS  swift-build`, then `PASS  swift-perf`; the report table holds a row for each Swift `within`, `withinRatio` and `measure` call |
| AC-2.2 | A budget whose median of 7 is over and whose median of 21 is under | Passes; its record says `"retried": true` |
| AC-2.3 | Both medians over (a throwaway budget of 1 ms on `L10nResolutionPerfTests`) | `swift-perf` fails: `<what> took <m21> ms, over the 1 ms budget (median of 21 runs, after a median of 7 of <m7> ms)` |
| AC-2.4 | `PerfTest.within`, `withinRatio` or `measure` called from a file whose name does not end in `PerfTests.swift` | The test records an issue at once: `<file>: a timing test lives in a …PerfTests.swift file, so swift-perf runs it` |
| AC-2.5 | A throwaway file XPerfTests.swift under `macos/ProvenenciaTests/` whose suite is not `struct XPerfTests` | `swift-perf` fails before it runs: `swift-perf: XPerfTests.swift declares no suite XPerfTests` |
| AC-2.6 | `swift-perf`'s `-only-testing` selects no test | `swift-perf` fails: `swift-perf: no timing test ran` |

**US-3.** As the user, the gate runs each timing step only when the branch could move it.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-3.1 | `scripts/perf.sh` on a branch that changes only `macos/` | `SKIP  go-perf  no change under api/, core/, go.mod, go.sum or the perf scripts`; `swift-build` and `swift-perf` run |
| AC-3.2 | A branch that changes only `core/` | `swift-build` and `swift-perf` print SKIP with `no change under macos/ or the perf scripts`; `go-perf` runs |
| AC-3.3 | A branch that changes only `docs/`, on Linux | `perf.sh` prints both SKIP lines and `perf: PASS`; `scripts/gate.sh` calls `perf.sh` and prints no `SKIP perf` line of its own |
| AC-3.4 | A branch that changes `macos/`, off macOS | `SKIP  swift-perf  not macOS`, and `swift-perf (needs macOS)` joins the failures, as `go-perf` does today |

## 3. Scope

| In | Covered by |
| --- | --- |
| `PerfTest` in `Timing.swift`: the rule, `size`, the file marker, the record | STEP-1, AC-1.1, AC-2.2–2.4 |
| `CatalogListMergeTests`, `L10nResolutionTests`, `PVProvenanceSheetLayoutTests` timings moved onto it, in `…PerfTests` files; `bestOfMilliseconds` and `milliseconds` go | STEP-2, STEP-3, AC-1.2, AC-1.3 |
| `scripts/test.sh swift-build` and `swift-perf` | STEP-4, AC-2.5, AC-2.6 |
| `perf.sh` owns which step runs; `swift-build` and `swift-perf` after the load check; `gate.sh` always calls it | STEP-5, AC-2.1, AC-3.1–3.4 |
| `check-patterns.py` `test-clock` covers the Swift tests | STEP-6, AC-1.3 |
| Swift budgets re-set from idle Mac medians | STEP-7 |
| Guidance, the idea file, the map | STEP-8 |

| Out | Home |
| --- | --- |
| Counting work instead of timing (a Swift `Linear`, comparisons counted in `CatalogListRows`) | [`docs/ideas/performance-tests.md`](../../../ideas/performance-tests.md) (STEP-8 adds the bullet) |
| A Release build for the Swift timings | not planned: the budgets were decided in the Debug build `xcode-test` makes (D-3) |
| A budget for the provenance sheet's first layout | not planned: S15-27 set none; the figure is recorded (D-5) |
| The self-hosted Mac runner, change-point detection | [`docs/ideas/performance-tests.md`](../../../ideas/performance-tests.md) |
| A `warm` run before the first timed run | not planned: no Swift timing needs one (D-3) |

## 4. Current state

| Area | Where | Today |
| --- | --- | --- |
| Helper | `macos/ProvenenciaTests/Timing.swift` `milliseconds(_:)`, `bestOfMilliseconds(runs:prepare:_:check:)`, `bestOfMilliseconds(runs:_:)` | Fastest of n, checked in every run, under any load |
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

**Precedent.** S20-23 ([#1202](https://github.com/Jake-Robins-Studios/provenencia/pull/1202)): copy `core/perftest/perftest.go`'s rule (`decide`, `sample`, `median`, `once`), its messages and its record line; copy `perf.sh`'s `go_perf` and `wait_for_idle` for the step. Do not copy `GC`, `Warm` or `Count`: the Swift tests need none.

## 5. Decisions

| ID | Decision | Why | Rejected |
| --- | --- | --- | --- |
| D-1 | Time is checked only when the test process reads `PROVENENCIA_PERF=1`. `scripts/test.sh swift-perf` sets it as `TEST_RUNNER_PROVENENCIA_PERF=1`, which `xcodebuild` hands to the test host without the prefix. Otherwise each side runs once, prints, checks nothing | Working rule (Batch 8) "Time is checked on the Mac, once, alone"; S20-23 D-1 | A launch argument in the scheme: the ordinary run would carry it too |
| D-2 | A Swift timing test lives in `macos/ProvenenciaTests/<Name>PerfTests.swift`, whose one suite is `struct <Name>PerfTests`. `PerfTest`'s three calls take `fileID: String = #fileID` and record an issue (AC-2.4) when it does not end in `PerfTests.swift`. `swift-perf` selects `-only-testing:ProvenenciaTests/<Name>PerfTests` for each such file | The marker enforces itself, as Go's `Perf` name does; `xcodebuild` has no name pattern or tag filter | A Swift Testing tag (no command-line filter); a grep for test functions |
| D-3 | `PerfTest` holds `core/perftest`'s rule: the median of 7 runs, each `prepare` (untimed), the timed `run`, then `check` (untimed); over the budget, a fresh median of 21 decides; a first run over 5 s makes it 3, then 7. `withinRatio` runs interleaved pairs and checks `num ≤ ratio × den` on the medians. No warm run. The build is the Debug one `xcode-test` makes | Working rule (Batch 8) "One decision rule for every budget, in one helper"; today's budgets were set in Debug | Fastest of n; a Release build (a second build of minutes for three tests) |
| D-4 | `PerfTest.size(_ full:, small:)` is `full` only when D-1's variable is set. Sizes: the merges `size(20_115, small: 2_000)` and `size(80_000, small: 8_000)`; the large write `size(20_115, small: 4_000)`, its 200 ids at `$0 * (count / 200) + 7`; the strings `size(1_000, small: 100)`. The provenance sheet keeps 300 and 1,200 records: its height assert needs both past the fold, and one layout of each is cheap | The asserts hold at the small sizes; 20,115 is the large fixture's Person list at the map's Scale | Keeping full size in `xcode-test` |
| D-5 | What each timing becomes is the table in Design → macOS. A figure with no budget today is a `measure`; `sessionPatchKeepsTheCachedRowsBuffer` loses its printed time and stays in `CatalogListMergeTests` | Its assert is the buffer, not the time | A new budget for the sheet's layout |
| D-6 | When `PROVENENCIA_PERF_LOG` is set, every figure `swift-perf` decides appends one line in `core/perftest`'s shape (`commit`, `dirty`, `at`, `test`, `what`, `ns`, `budget_ns`, `ratio`, `den_ns`, `runs`, `retried`; no `count`). `test` is `<Name>PerfTests/<Test.current.name>`. A file that cannot be opened records an issue. `perf-report.py` reads it as is | One history, one report | A second file and report for Swift |
| D-7 | `scripts/test.sh` gains two targeted forms that share `swift`'s `xcodebuild` flags through one function: `swift-build` (`build-for-testing`) and `swift-perf` (`test-without-building`, `-parallel-testing-enabled NO`, the D-2 selection, and a `TEST_RUNNER_` copy of each `PROVENENCIA_PERF*` variable set in its environment). `swift-perf` checks the suites (AC-2.5) before it runs, and fails (AC-2.6) when its output holds no line matching `Test run with [1-9][0-9]* tests?` | `test.sh` owns every test command; one test at a time is "alone" | Building inside the timed step: the build's tail lands on the first runs |
| D-8 | `perf.sh` decides which steps run. `go-perf` when `go_changed` with the perf scripts (today's list); `swift-build` and `swift-perf` when `swift_changed` *(new, `checks.sh`)* finds a file under `macos/` or one of the same perf scripts. With neither, it prints the SKIP lines of AC-3.1 and AC-3.2 and passes before the macOS check. Order: `swift-build`, `wait_for_idle`, `go-perf`, `wait_for_idle`, `swift-perf`, `perf-report.py` once. A busy Mac skips and fails the step it waits for, with the line `go-perf` prints today, named for that step. `gate.sh` calls `perf.sh` unless `--no-perf`, and `perf_relevant` goes | One home for "which branch moves which budget"; a Go-only branch pays no Xcode build | Keeping the choice in `gate.sh`: two places would hold the path lists |
| D-9 | Every Swift budget is re-set as S20-23 D-11 does: `within` at 2.5 × the largest of three `swift-perf` medians on an idle Mac, rounded up to 10 ms under 1 s, never under 5 ms; `withinRatio` at 1.25 × the largest of three median ratios, rounded up to 0.05. Each budget's comment is one line: median, date, factor | Working rule (Batch 8) "Budgets are re-set from Mac figures" | Keeping today's values |
| D-10 | `check-patterns.py` `test-clock` adds `macos/ProvenenciaTests/*.swift` to its files, `ContinuousClock\(\)\.measure|ContinuousClock\.now\s*-` to its pattern (an alternation with `\btime\.Since\(`), and `macos/ProvenenciaTests/Timing.swift` to its excludes; its message becomes "time a test through `core/perftest` (Go) or `PerfTest` (Swift, `Timing.swift`)" | One rule for "no test times by hand" | A second rule id; `ContinuousClock.now` alone (`QueryHandleWaiting.swift`'s deadlines) |

**Rules this plan bends.** None. Batch 8's working rules name `go-perf` and bind S20-23; this PR applies the first and third to Swift as the map row says, and STEP-8 widens their wording.

## 6. Design

### Codebase fit

| New *(this PR adds)* | Kind | Closest existing | Why not reuse or extend it |
| --- | --- | --- | --- |
| `PerfTest` *(new)*, in `Timing.swift` | test helper (caseless `enum`) | `bestOfMilliseconds`; `core/perftest` | The first is replaced; the second is Go. Same names, lowercased: `isOn`, `size`, `within`, `withinRatio`, `measure`, `Timed` |
| `PerfTest.decide` *(new)* | pure func | `perftest.decide` | The rule over a `sample(side) -> Duration` closure, so `TimingRuleTests` scripts durations with no clock |
| `PerfTest.historyLine` *(new)* | pure func | `perftest.record`'s `line` | Builds the JSON `Data`; `record` appends it |
| `CatalogListMergePerfTests.swift`, `L10nResolutionPerfTests.swift` *(new)*; `PVProvenanceSheetLayoutPerfTests.swift` (renamed) | test files | the files they leave | D-2's marker |
| `TimingRuleTests.swift` *(new)* | test file | `core/perftest/perftest_test.go` | Tests the rule; its name must not end in `PerfTests` |
| `swift_changed` *(new)* | shell func, `scripts/lib/checks.sh` | `go_changed` | Same shape over `macos` |
| `xcodebuild_tests`, `swift_build`, `swift_perf` *(new)* | shell funcs, `scripts/test.sh` | `swift_test` | `swift_test` calls `xcodebuild_tests test` |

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
        fileID: String = #fileID, sourceLocation: SourceLocation = #_sourceLocation) -> Duration
    @discardableResult static func withinRatio<N, D>(_ what: String, ratio: Double, _ num: Timed<N>, _ den: Timed<D>,
        fileID: String = #fileID, sourceLocation: SourceLocation = #_sourceLocation) -> (num: Duration, den: Duration)
    @discardableResult static func measure<S>(_ what: String, _ timed: Timed<S>,
        fileID: String = #fileID, sourceLocation: SourceLocation = #_sourceLocation) -> Duration
    struct Verdict { var medians: [Duration]; var runs: Int; var first: [Duration]; var firstRuns: Int; var retried: Bool; var over: Bool }
    static func decide(sides: Int, sample: (Int) -> Duration, over: (([Duration]) -> Bool)?) -> Verdict
    static func historyLine(test: String, what: String, ns: Int64, budgetNS: Int64, ratio: Double?, denNS: Int64?,
        runs: Int, retried: Bool, environment: [String: String], at: Date) -> Data
}
```

Messages are `core/perftest`'s with `ms` figures and `swift-perf` for `go-perf`. A failure is `Issue.record(Comment(rawValue: …), sourceLocation:)`.

**Builds on.** `core/perftest` (the rule, the record), `perf.sh` (`wait_for_idle`, `cpu_busy`, the report), `checks.sh` (`run`, `skip`, `branch_files`), `check-patterns.py` `Rule`, Swift Testing's `Test.current`.
**Deletes.** `milliseconds(_:)`, both `bestOfMilliseconds`; `CatalogListMergeTests.bestMergeMilliseconds` and `bestMilliseconds`; the three timed tests in `CatalogListMergeTests` and `formatDoesNotReparseTheStringsTable` in `L10nResolutionTests` (moved); `PVProvenanceSheetLayoutTests.swift` (renamed); the `ContinuousClock` lines of `sessionPatchKeepsTheCachedRowsBuffer`; `gate.sh` `perf_relevant`; the idea file's Swift bullet.
**Next adds.** A Swift timing is a `…PerfTests.swift` file on `PerfTest`; `swift-perf` finds it with no list to edit. The idea file's L16 budgets that land on the client (the Organizations list) take the same shape.

### Reach

None — no new path into app code; the gate gains steps, covered by US-3.

### Scale

The full sizes are the map's Scale: 16,000 persons give the large fixture's 20,115-row Person list, and 80,000 is four times it ("measure growth", performance lens). `swift-perf` runs five tests making ten timed calls, four of them budgets (D-5); at 7 runs and the 80,000-row merges it takes under two minutes on top of the build. `xcode-test` gets faster: the merges build 2,000 to 8,000 rows instead of 80,000.

### Edges

- **Assumptions.** `-only-testing:ProvenenciaTests/<Suite>` selects a Swift Testing suite, `-parallel-testing-enabled NO` runs one test at a time, and `TEST_RUNNER_` variables reach the hosted test: each is checked in STEP-4 by a run's output, and a failure is a Stop condition.
- **Neighbors.** A `…PerfTests` suite with no `PerfTest` call runs in `swift-perf` and records nothing: harmless. A `PerfTest` call outside such a file fails in every run (AC-2.4, T-6), so it cannot escape the step.
- **Removed inputs.** Not recording: with `PROVENENCIA_PERF_LOG` unset (every targeted run), nothing is written; `perf-report.py` prints `no figures` for a commit with none.
- **Real data.** None — no table or seed drives a rule.
- **Untrusted size.** None — the tests build their own fixtures.

### Schema

None — no catalog change.

### Go core

None — `core/perftest` is read, not changed.

### FFI

None —

### macOS

Test code only.

| Test today | Becomes | In |
| --- | --- | --- |
| `mergeSortedAtScaleStaysUnderCeiling` | `mergeSortedAtScale`: `within("mergeSorted at 20115 rows", budget:)` on the D-4 size; `measure("mergeSorted at 80000 rows")` | `CatalogListMergePerfTests` |
| `listRowsAtScaleStaysUnderCeiling` | `listRowsAtScale`: `within("merge, indexed, 20115 rows", budget:)`; `measure` for indexed at 80,000 and the fallback at both sizes | `CatalogListMergePerfTests` |
| `listRowsLargeWriteTakesTheOnePass` | `listRowsLargeWriteTakesTheOnePass`: `withinRatio("200-id write, chosen path against one pass", ratio:, chosen, onePass)` | `CatalogListMergePerfTests` |
| `formatDoesNotReparseTheStringsTable` | the same name: `within("1000 formatted strings", budget:)`, the count from D-4, the label in `what` | `L10nResolutionPerfTests` |
| `firstLayoutAt300And1200Records` | the same name: `measure("first layout at <count> records")` for each count; the height asserts stay, read from the last run | `PVProvenanceSheetLayoutPerfTests` (`@Suite(.serialized, .hostedWindows)`, `@MainActor`) |

`CatalogListMergeTests.personRow` and `SplitMix` drop `private` so `CatalogListMergePerfTests` calls them; nothing else in that file changes. Each `what` names the full size; at the small size the printed figure says the size it ran (`"… at \(count) rows"`).

### Strings

None — no user-facing copy.

## 7. Steps

**STEP-1 — `PerfTest` and its rule**
Files: `macos/ProvenenciaTests/Timing.swift`, `macos/ProvenenciaTests/TimingRuleTests.swift` *(new)*. Skill: `add-swift-test`.
Do: add `PerfTest` as Codebase fit sketches it, following D-1, D-2, D-3, D-6. Keep `bestOfMilliseconds` and `milliseconds` until STEP-3. Write T-1 to T-7.
Check: `scripts/test.sh swift -only-testing:ProvenenciaTests/TimingRuleTests` passes.

**STEP-2 — The merge timings**
Files: `macos/ProvenenciaTests/CatalogListMergeTests.swift`, `macos/ProvenenciaTests/CatalogListMergePerfTests.swift` *(new)*.
Do: move the three timed tests per the macOS table and D-4, with `budget: .milliseconds(120)`, `.milliseconds(50)` and `ratio: 2.0` until STEP-7; delete their helpers; drop the clock lines of `sessionPatchKeepsTheCachedRowsBuffer` (D-5).
Check: `scripts/test.sh swift -only-testing:ProvenenciaTests/CatalogListMergeTests -only-testing:ProvenenciaTests/CatalogListMergePerfTests` passes and prints the not-checked lines at 2,000, 8,000 and 4,000 rows.

**STEP-3 — The strings and layout timings; the old helper goes**
Files: `macos/ProvenenciaTests/L10nResolutionTests.swift`, `macos/ProvenenciaTests/L10nResolutionPerfTests.swift` *(new)*, `git mv` `PVProvenanceSheetLayoutTests.swift` to `PVProvenanceSheetLayoutPerfTests.swift` (suite renamed with it), `Timing.swift`.
Do: per the macOS table, with `budget: .milliseconds(250)` until STEP-7; delete `milliseconds(_:)` and both `bestOfMilliseconds`.
Check: `rg 'bestOfMilliseconds|milliseconds\(_' macos` finds nothing; AC-1.3's `rg` finds only `Timing.swift`; `scripts/test.sh swift` passes.

**STEP-4 — `test.sh swift-build` and `swift-perf`**
Files: `scripts/test.sh`.
Do: D-7. Header comment: the two forms under "Targeted runs", and `xcode-test`'s line says the timing tests run small there.
Check: `scripts/test.sh swift-build` succeeds; `PROVENENCIA_PERF=1 scripts/test.sh swift-perf` prints the checked lines (`(budget …)` without "not checked") for all three suites and a `Test run with 5 tests` line; a throwaway `struct Wrong` in `L10nResolutionPerfTests.swift` gives AC-2.5's line (reverted).

**STEP-5 — `perf.sh` decides; `gate.sh` calls it**
Files: `scripts/perf.sh`, `scripts/gate.sh`, `scripts/lib/checks.sh`.
Do: D-8. `swift_perf` passes `PROVENENCIA_PERF=1` and the log variables to `scripts/test.sh swift-perf` as `go_perf` does. `wait_for_idle` takes the step's name for its messages. Both headers state the rule once; `gate.sh`'s points at `perf.sh --help`.
Check: on this branch `scripts/perf.sh` prints `swift-build`, `go-perf`, `swift-perf` in that order and the report; with `--base HEAD` it prints three SKIP lines and `perf: PASS` (AC-3.3).

**STEP-6 — `test-clock` covers Swift**
Files: `scripts/check-patterns.py`.
Do: D-10.
Check: `python3 scripts/check-patterns.py` passes; a throwaway `let t = ContinuousClock.now - start` added to `L10nResolutionTests.swift` is a finding (reverted).

**STEP-7 — Budgets from the Mac**
Files: `CatalogListMergePerfTests.swift`, `L10nResolutionPerfTests.swift`.
Do: on an idle Mac, run `PROVENENCIA_PERF=1 scripts/test.sh swift-perf` three times; set each budget per D-9 with its one-line comment. Put the three medians of each figure in the PR body.
Check: a fourth run passes; T-8.

**STEP-8 — Guidance and docs**
Files: `.cursor/rules/swift-tests.mdc` (a "Timing tests" section: D-1, D-2, D-4, D-6 in four lines, pointing at `go-tests.mdc` for the rule), `.agents/skills/add-swift-test/SKILL.md` (one line to that section), `.cursor/rules/go-tests.mdc` ("Timing tests": which branch runs `go-perf` is `perf.sh --help`'s), `.agents/skills/review-pr/lenses/performance.md` (item 6 names `swift-perf`), `.agents/skills/ship-pr/SKILL.md` (`--no-perf` line; Finish step 0's list and busy paragraph), `.agents/skills/quick-pr/SKILL.md` (Off a Mac, CI, step 7, the Not run line add `swift-perf`), `.agents/skills/plan-pr/template.md` (DoD gate line: "perf.sh runs `go-perf` and `swift-perf` by what the branch changes (`scripts/perf.sh --help`)"), `scripts/perf-report.py` docstring, `docs/ideas/performance-tests.md` (the Swift bullet goes; the Out line's counting bullet is added), the map's Batch 8 working rules (the first and third say `go-perf` or `swift-perf`, and `core/perftest` or `PerfTest`), `completed.md`, the map row, this plan.
Do: per the Definition of done.
Check: `python3 scripts/check-plan-docs.py docs/deployment-plan/spike-20/prs/S20-28-swift-timing-tests-perf-step.md` passes; `scripts/lint.sh` prints `lint: PASS`.

Commits: one per behavior. The subject is one full imperative sentence ending in a period ("Time the Swift budgets only in the perf step.").

## 8. Tests

| ID | Layer | File · test | Case: input → expected | Covers |
| --- | --- | --- | --- | --- |
| T-1 | Swift | `TimingRuleTests.swift` `medianOfSevenUnderBudget` *(new)* | `decide(sides: 1)` with samples 1…7 ms, budget 10 ms → median 4 ms, `runs == 7`, not retried | D-3 |
| T-2 | Swift | `TimingRuleTests` `overThenUnderRetries` *(new)* | 7 samples of 12 ms, then 21 of 8 ms, budget 10 ms → retried, not over, median 8 ms, `firstRuns == 7` | AC-2.2, D-3 |
| T-3 | Swift | `TimingRuleTests` `overTwiceFails` *(new)* | 28 samples of 12 ms → retried, over | AC-2.3, D-3 |
| T-4 | Swift | `TimingRuleTests` `slowFirstRunTakesThree` *(new)* | first sample 6 s → `runs == 3`; over → retry of 7 | D-3 |
| T-5 | Swift | `TimingRuleTests` `ratioInterleaves` *(new)* | `decide(sides: 2)` records the side order of its sample calls → 0, 1, 0, 1 … for 7 pairs | D-3 |
| T-6 | Swift | `TimingRuleTests` `callOutsidePerfFileRecordsAnIssue` *(new)* | `withKnownIssue { PerfTest.measure("x", timed, fileID: "ProvenenciaTests/L10nResolutionTests.swift") }` → one issue with AC-2.4's text; with `fileID: "ProvenenciaTests/XPerfTests.swift"` → none | AC-2.4, D-2 |
| T-7 | Swift | `TimingRuleTests` `historyLineMatchesGo` *(new)* | `historyLine` with a ratio, environment `PROVENENCIA_PERF_COMMIT=abc`, `PROVENENCIA_PERF_DIRTY=1` → JSON keys exactly `commit`, `dirty`, `at`, `test`, `what`, `ns`, `budget_ns`, `ratio`, `den_ns`, `runs`, `retried`; `dirty == true`; without a ratio, no `ratio` or `den_ns` key | D-6 |
| T-8 | Swift | `CatalogListMergePerfTests`, `L10nResolutionPerfTests`, `PVProvenanceSheetLayoutPerfTests` (moved) | ordinary run: the result asserts at the small sizes; `swift-perf`: the budgets of STEP-7 | AC-1.1, AC-1.2, AC-2.1 |

The scripts have no test, as S20-23's had none: AC-2.5, AC-2.6 and US-3 are checked in STEP-4, STEP-5 and the manual check.

Must stay green: everything `scripts/gate.sh` runs. Most likely to break: `CatalogListMergeTests` (helpers made internal) and `swift-warnings` (an unused result from a `@discardableResult` call is fine; an unused `let` is not).

## 9. Definition of done

```
- [ ] Every AC in §2 is true: test name or manual check line for each
- [ ] Every T-# in §8 exists and passes
- [ ] scripts/lint.sh prints lint: PASS before the implementer reports; the orchestrator's gate.sh --no-perf run, beside review, prints gate: PASS (no perf); the orchestrator's one full run on the head merged with main prints gate: PASS with go-perf, swift-build and swift-perf run (this branch changes scripts/test.sh, so all three run)
- [ ] No Out line was implemented; no code outside §4 / §6 was refactored
- [ ] New user-facing copy is in L10n + Localizable.xcstrings; no stale strings left — none added
- [ ] Sweep: `rg 'bestOfMilliseconds|perf_relevant|PVProvenanceSheetLayoutTests\b'` across `.agents/`, `.cursor/rules/`, `docs/*.md`, `scripts/` and `macos/` has no hit; `scripts/check-guidance-names.py` passes (lint.sh runs it)
- [ ] Every row of **Rules this plan bends** has the user's answer, and its rule is updated — none
- [ ] UI matches the brief inventory — no UI
- [ ] Version bump: none
- [ ] This plan: Status → Landed in #N (date); a Landed note lists every difference from the plan
- [ ] deployment-plan.md: map row status, Batch 8 working rules widened (STEP-8); completed.md: one short paragraph of what shipped
- [ ] docs/ideas/performance-tests.md: the Swift bullet goes, the counting bullet is added
- [ ] PR description: what shipped, AC evidence, the three medians and the budget of each Swift figure, deviations, manual check
```

## 10. Manual check

1. On the Mac, start one `yes > /dev/null &` per core (`sysctl -n hw.logicalcpu`). Run `scripts/test.sh swift`. It passes and prints `not checked outside swift-perf` beside each figure (AC-1.1). Stop the `yes` processes. Run AC-1.3's `rg`: one hit, in `Timing.swift`.
2. On the idle Mac, run `scripts/perf.sh`. It prints `PASS  swift-build`, `PASS  go-perf`, `PASS  swift-perf`, and a report with a row for each Swift figure (`on main` reads `—` until a Swift figure is recorded on `main`).
3. Set `L10nResolutionPerfTests`' budget to `.milliseconds(1)` and run `PROVENENCIA_PERF=1 scripts/test.sh swift-perf`: AC-2.3's line. Revert.
4. Run `scripts/perf.sh --base <ref>` with a ref that leaves only a `macos/` change (AC-3.1), then only a `core/` change (AC-3.2): the SKIP lines those ACs give. Run `scripts/gate.sh --base HEAD`: no `SKIP perf` line from `gate.sh`, and `perf.sh` prints its three SKIP lines and `perf: PASS` (AC-3.3). Off macOS (a Linux checkout), a `macos/` change gives AC-3.4's line.

## 11. Risks and stop conditions

| Risk | Mitigation |
| --- | --- |
| `xcodebuild` prints a Swift Testing run's summary differently from D-7's pattern | STEP-4's check reads the real line first |
| The perf scripts change, so every Swift and Go branch runs both steps for this PR only | Expected: this branch changes them |
| `test-without-building` runs a stale build | `swift-build` runs right before it in `perf.sh`; a targeted `swift-perf` after an edit needs `swift-build` first, which `test.sh --help` says |

**Stop and report if:**

- `PROVENENCIA_PERF` is not `"1"` inside the test process under `TEST_RUNNER_PROVENENCIA_PERF=1` (STEP-4's checked lines do not appear).
- `-only-testing:ProvenenciaTests/<Name>PerfTests` runs no test, or runs tests of other suites.
- The `swift-perf` log shows two timed tests overlapping under `-parallel-testing-enabled NO` (a test's start line between another's start and end lines).
- A median in STEP-7 differs by more than 30% between two of the three idle runs.
- A result assert in a moved test fails at its small size.
- `swift-perf` with the build already made takes more than 5 minutes.

## 12. Open questions

None.

## 13. PR

**Title:** S20-28 — The Swift timing tests check time only in the perf step
**Body:** objective in one sentence; what shipped against each US; AC evidence; the Swift budget table (three medians, budget); deviations; manual check; `Plan: docs/deployment-plan/spike-20/prs/S20-28-swift-timing-tests-perf-step.md`.
