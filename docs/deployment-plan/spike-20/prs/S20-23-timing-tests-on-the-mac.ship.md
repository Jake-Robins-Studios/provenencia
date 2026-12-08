# Ship log — S20-23 Timing tests run on the Mac, and CI checks no time

**Plan:** [`S20-23-timing-tests-on-the-mac.md`](S20-23-timing-tests-on-the-mac.md) · **Branch:** `s20-23-timing-tests-on-the-mac` · **PR:** #1202
**State:** ready

## Round 0 — implement
Head `55b484a33`. Gate PASS (orchestrator run; go-perf included). Report: STEP-10 got one full check-pr run plus two direct go-perf runs, not three idle runs; the first started at load 11 on 8 cores. AC-2.2, AC-2.5 and manual checks 2–4 were not run: no Linux container and no loaded run. AC-3.2 was proven with a different edit: `SummaryDeps` gained 60 ids and the busy-place count guards failed. The STEP-3 check worked differently from the plan: forcing `overWork` false failed `TestLinesWorkCap` on its fact asserts, not on the count bound. Deviations: `TestListMergeMatchesReloadPerf` now times warm repeated reads (budgets 10/50 ms are looser). Shared budget constants are split per test (D-11). A retry runs a fresh 21. `perf-report.py` drops dirty records from the main comparison. Commit and dirty go in separate env vars (D-8). The `TestPairsReadCap` count assert runs on every case. Version bumped to 0.75.6.

## Round 1 — review
Reviewers: CON, MNT, SEC+PRF. Skipped: UX (no `macos/App/**`, strings, or error codes).

| ID | Lens | Severity | Title | Decision | Evidence / reason |
| --- | --- | --- | --- | --- | --- |
| MNT-1 | MNT | blocker | D-4 rule written twice: `measureSet` and `WithinRatio`'s `pairs` | Fix now → F-1 | verified: `perftest.go` `measureSet` and the `pairs` closure each carry the slow switch, median loop and retry block. This breaks the "one rule, one helper" working rule |
| CON-2 | CON | major | History records only the top-level test name; subtests sharing a `what` overwrite each other in the report | Fix now → F-2 | verified: `record` writes `Test: topLevel(t)`; the report keys on (test, what) |
| CON-3 | CON | major | `go-perf` marks a run dirty on untracked files, so ship-loop runs never count as the main figure | Fix now → F-3 | verified: `check-pr.sh:124` runs `git status --porcelain` with untracked files included; the untracked ship log makes every loop run dirty |
| CON-1 | CON | major | `TestListMergeMatchesReloadPerf` times cached reads, not the first read after a write | Fix now → F-4 | verified: `Within` runs `Run` 7× with no `Setup`, and the read stores rows (`compose.go:350`). `Timed.Setup` exists for this. Restores the S18-27 D-10 first-read guard |
| MNT-2 | MNT | major | Four hand-written count-bound asserts; no shared helper | Fix now → F-5 | same-pass cleanup: this PR adds every copy (`promotealign` `below`/`atMost`, two in `recordlinks`) |
| SEC-1 | SEC | minor | Over-cap `recordlinks` legs count 0; nothing guards the estimator's own work | Fix now → F-6 | small and agreed (D-13: an algorithm guard counts). The over-cap log reads `0 comparisons`. Call made in review: count estimator steps rather than add a timing |
| PRF-1 | PRF | minor | Clear-portrait count reads 1 whatever the link count; per-link work is unguarded | Fix now → F-7 | small and agreed: `databasetest.CountSelects` bounds it at any size |
| MNT-3, CON-7 | MNT, CON | minor | Doc comments still say "under a second"; inline budgets lack D-11's median/date/factor line | Fix now → F-8 | files this PR changes; D-11 sets the line |
| MNT-4, CON-6 | MNT, CON | minor | `TestBusyPlacePerf` uses `perftest.Since` in a test | Fix now → F-9 | `Since` is documented as benchmark-only |
| CON-4 | CON | minor | No test asserts `"retried": true` in the record (AC-2.3) | Fix now → F-10 | `TestWithinDecides` retry case reads no record |
| CON-5 | CON | minor | Kinship count misses a quadratic dedupe regression | Follow-up | a limit of the D-13 design, not caused by this PR: the old 1 s timing missed it too (0.62 s for the whole test). Ask the user where it goes |

Nits (logged): `MNT-5 · core/perftest/perftest.go:205 · WithinRatio ignores Timed.Count silently` · `CON-8 · scripts/perf-report.py show · figures under 0.05 ms print 0.0 ms` · `CON-9 · listmerge_test.go:270 · BenchmarkListRowsOfWrite all-ms went from fastest-of-3 to one run`

### Fix plan 1

**F-1 — One decision rule in one function** (from MNT-1, MNT-5)
Files: `core/perftest/perftest.go`, `core/perftest/perftest_test.go`.
Failing test first: none new; the existing T-2/T-4 cases (`TestWithinDecides`, the ratio cases) must keep passing unchanged.
Do: one sampler that takes the timed sides (one for `Within`/`Measure`, two for `WithinRatio`), interleaves them run by run, and applies the slow-first switch once; one retry/decide path shared by `Within` and `WithinRatio`; one off-go-perf helper (warm, then `runOnce` each side). Delete `measureSet`, `runs` and the `pairs` closure if they are unused after. In the same change, say on `Timed.Count` that `WithinRatio` records no count (or record the numerator's).
Check: `grep -n "slowRun" core/perftest/perftest.go` shows one comparison site; perftest tests pass; scripts/check-pr.sh PASS.

**F-2 — Record the full test name** (from CON-2)
Files: `core/perftest/perftest.go` (`record`), `core/perftest/perftest_test.go`.
Failing test first: in `TestRecord`, call `Within` from subtests `TestXPerf/a` and `TestXPerf/b` with the same `what` and assert two distinct `test` values in the file.
Do: `Test: t.Name()` in `record`. `needPerfName` keeps `topLevel`. Update T-5's expected `"test"`.
Check: the test passes; `perf-report.py` shows both `TestHouseholdPerf` subtest rows after a go-perf run.

**F-3 — Untracked files do not make a run dirty** (from CON-3)
Files: `scripts/check-pr.sh` (`go_perf`).
Do: `git status --porcelain --untracked-files=no`.
Check: with only an untracked file present, the step sets no `PROVENENCIA_PERF_DIRTY`; scripts/check-pr.sh PASS.

**F-4 — Time the first read after each write** (from CON-1)
Files: `core/database/promotealign/listmerge_test.go`.
Failing test first: none (a timing). Show the new medians in the report.
Do: move `w.setup()`, `before := readLists(...)`, `set := w.write()` and `ids := touchedIDs(set)` into `Timed.Setup`, so each sample is a first read; keep only `readListsOf` in `Run`; the merge assert uses the last sample's `before`/`ids`/`fresh`; `Count` reports `len(ids)`. Confirm each write repeats cleanly (W3 uses W1's person). If a write cannot repeat, use `perftest.Measure` once for that W# and say so. Re-set `w.ceiling` values from the new go-perf medians by the D-11 rule (2.5×, rounded up to 10 ms) and update their comments.
Check: `go test -tags fts5 -run TestListMergeMatchesReloadPerf ./core/database/promotealign/` passes; with `PROVENENCIA_PERF=1` the figures are first-read scale (ms, not µs); scripts/check-pr.sh PASS.

**F-5 — One count-bound assert** (from MNT-2)
Files: `core/perftest/perftest.go`, `core/database/promotealign/perf_test.go`, `core/recordlinks/recordlinks_test.go`, `.cursor/rules/go-tests.mdc`.
Do: add `perftest.AtMost(t, what string, count int64, bound int64)` (inclusive) beside `Linear`, logging `what: count (bound N)`; express `below` call sites as `AtMost(…, bound-1)` or add a strict variant only if a call site needs it to read clearly. Move promotealign's six sites and recordlinks' two onto it; delete `below`/`atMost`. Name it in go-tests.mdc's "Timing tests" bullet beside `During` and `Linear`.
Check: `grep -rnE "func (below|atMost)\(" core` prints nothing; `grep -rn "work > int64(cap)" core/recordlinks` prints nothing; tests pass.

**F-6 — Count the cap estimator's steps** (from SEC-1)
Files: `core/recordlinks/recordlinks.go`, `core/recordlinks/recordlinks_test.go`.
Failing test first: in the over-cap legs of `TestLinesWorkCap` and `TestPairsReadCap`, assert the estimator counter is >0 and `AtMost` about the limit plus one step. It fails today because there is no counter.
Do: a second `workcount` counter in `recordlinks` (e.g. `EstimateWork`) with one `Add` per `walk` pair and per `against` in `pairWork`, and per holder in `readPlan`'s first pass. Hold the over-cap legs to the cap's limit plus one step.
Check: forcing `pairWork`'s early return off makes the over-cap leg fail on the bound; revert; tests pass.

**F-7 — Bound the clear-portrait write's queries** (from PRF-1)
Files: `core/database/promotealign/perf_test.go` (`TestBusyPlacePerf`, clear-portrait subtest).
Do: wrap the write in `databasetest.CountSelects` and hold it to a constant (`AtMost`), as `TestPersonListQueryCountIsConstant` does. Keep the `NodesBuilt` bound.
Check: the test passes at the small size and in go-perf.

**F-8 — Comments match the budgets** (from MNT-3, CON-7)
Files: `core/database/persondetail/caps_test.go`, `core/database/conclusionsummaries/eventplaces_cap_test.go`, `eventplacevote_test.go`, `core/kinship/siblings_test.go`, `core/locator/validate_test.go`, `core/recordlinks/recordlinks_test.go`, `core/database/persondetail/recordlinks_perf_test.go`, and any other D-11 budget comment this PR wrote.
Do: drop "under a second" from doc comments, or cite the constant. Give every budget D-11's one line: median, date, factor. Lift bare inline literals to a named constant with that line where the file already uses constants.
Check: `grep -rn "under a second" core` prints only lines that are not about a budget; tests pass.

**F-9 — No `Since` in a test** (from MNT-4, CON-6)
Files: `core/database/promotealign/perf_test.go:714`.
Do: `perftest.Measure(t, "first part_of from the city (not held)", perftest.Timed{Run: …})`; drop the hand `t.Logf`. If the call cannot repeat (it creates a relation), use a `Setup` that undoes it or creates fresh places.
Check: `grep -rn "perftest.Since" core` shows only `Benchmark…` functions.

**F-10 — Assert the retry record** (from CON-4)
Files: `core/perftest/perftest_test.go`.
Failing test first: in `TestWithinDecides/7 over then 21 under passes and retries`, set `LogEnv` to a temp file and assert one line with `"retried":true`, `"runs":21` and `ns` equal to the 21-run median.
Check: the test passes; scripts/check-pr.sh PASS.

## Round 1 — fix
Head `5a5ed0cc6`. Gate PASS (orchestrator run). F-1 to F-10 done. F-4: all six writes repeat; first-read medians W4 14.6 ms realistic / 46.8 ms busy place, so the city ceiling went from 50 to 120 ms. F-7: held to 16 statements (11 small, 14 in go-perf). F-8 medians come from the history file, not fresh runs. F-6: the fix plan's mutation check does not hold. With `pairWork`'s limit forced high, the over-cap legs still pass, because the bound (limit + 1 in cost units) is far above the steps a crafted leg takes (2–605).

Minors read by the orchestrator (their reviewer is not sent back):
- PRF-1 (F-7): **Resolved**. `CountSelects` wraps the clear-portrait write with `AtMost` 16, which catches a per-link query at any size.
- SEC-1 (F-6): **Not resolved**. The counter exists and counts the estimator, but its bound is in the cap's cost units, not in steps, so a dropped early return still passes. Needs an assert that the over-cap leg's steps are fewer than the same call's steps with no cap.

## Round 2 — review
Reviewers: CON, MNT (each had a Fix-now blocker or major). Scope `55b484a33...5a5ed0cc6`.

CON: CON-1, CON-2, CON-3 **Resolved**; no new blocker. MNT: MNT-1, MNT-2 **Resolved** (MNT-5 nit answered); no new blocker. MNT outside-lens note: the `EstimateWork` doc comment and both test comments say "one step past its limit", but the bound is in cost units. Folded into F-11 (SEC-1).

### Fix plan 2

**F-11 — The over-cap estimate stops early, by steps** (from SEC-1, MNT round-2 note)
Files: `core/recordlinks/recordlinks_test.go` (`TestLinesWorkCap`, `TestPairsReadCap`), `core/recordlinks/recordlinks.go` (the `EstimateWork` comment only).
Failing test first: the mutation below must fail the new assert.
Do: in each over-cap leg, also count `EstimateWork` steps for the same call with the cap lifted (a `cfg` copy whose limit is above the input's whole estimate, e.g. `math.MaxInt`), and assert the capped steps are strictly fewer (`AtMost(…, uncapped-1)`). Where a leg's input is so small that the cap is crossed on the last step, make the crafted input larger, or drop the assert from that leg and say why in one line. Replace the `limit+1` step bounds. Fix the `EstimateWork` doc comment and the two test comments so they describe what is asserted: an over-cap call takes fewer estimate steps than an uncapped one.
Check: with `pairWork`'s and `readPlan`'s early returns removed (scratch edit, reverted), the over-cap legs fail; with them in place, `go test -run 'TestLinesWorkCap|TestPairsReadCap' ./core/recordlinks/` passes; scripts/check-pr.sh PASS. Report the mutation output.

## Round 2 — fix
Head `55aadcc6b`. F-11 done. An over-cap leg is held to fewer `EstimateWork` steps than the same input's uncapped estimate, which is counted through the existing `PairWork`/`ReadWork` hooks rather than a lifted cap: lifting it took 104 s, the hooks 5.7 s. The strict assert runs on legs where the cap is crossed before the last step: shared people, the three reviewer's inputs, and the multi-pair `TestPairsReadCap` cases. One-member-pair legs keep `steps > 0`, with a comment. Mutation run: removing the `pairWork` early returns fails `TestLinesWorkCap` on four legs. Removing only `readPlan`'s first-pass return still passes, because that return skips the `byPair` index build, which is linear in holders and is not counted.
SEC-1: **Not resolved** for `readPlan`. The orchestrator read the code: the first return skips the `byPair` build, which makes one entry per pair of holders of a person, so it is quadratic in holders, not linear. Added F-12 to Fix plan 2.

**F-12 — Count the read plan's pair build** (from SEC-1)
Files: `core/recordlinks/recordlinks.go` (`readPlan`), `core/recordlinks/recordlinks_test.go` (`TestPairsReadCap`).
Failing test first: in each `TestPairsReadCap` case whose cap is crossed in `readPlan`'s first loop (the line count alone, e.g. AC-2.4 lines-alone), assert `EstimateWork` steps are at most the number of holder entries the first loop walks (computed in the test, or exposed through the existing `ReadWork` hook's step count for the first loop only if one exists; do not add an export just for this). It must fail with the first return removed once the step below is in.
Do: one `EstimateWork.Add(1)` per pair in the `byPair` build's inner loop. Update the `EstimateWork` doc comment to list it.
Check: removing `readPlan`'s first `return nil, n` (scratch edit, reverted) fails `TestPairsReadCap`; removing `pairWork`'s returns still fails `TestLinesWorkCap`; tests pass; scripts/check-pr.sh PASS. Report both mutation outputs.

Head `a84d127fc`. Gate PASS (orchestrator run). F-12 done. Each holder pair in the `byPair` build is one `EstimateWork` step. The AC-2.4 lines-alone case is held to its 3 first-loop holder entries. Mutation runs: removing `readPlan`'s first return fails `AC-2.4 lines alone` (8 steps, want at most 3). Removing `pairWork`'s returns still fails `TestLinesWorkCap` on four legs. SEC-1 **Resolved**.

## Result
Gate PASS at `a84d127fc` · open: none · follow-ups: CON-5 → `docs/ideas/performance-tests.md` (user, 2026-12-08) · to user: —

## Cost
Plan: 5,316 words (check-plan-docs info line).

| Round | Agent | Model | Tokens |
| --- | --- | --- | --- |
| 0 | implementer | sonnet | 349k |
| 1 | CON | opus | 149k |
| 1 | MNT | opus | 118k |
| 1 | SEC+PRF | opus | 88k |
| 1 | implementer (fix) | sonnet | 151k |
| 2 | CON | opus | 51k |
| 2 | MNT | opus | 47k |
| 2 | implementer (fix F-11) | sonnet | 108k |
| 2 | implementer (fix F-12) | sonnet | 83k |
| | **Total** | | **1,144k** |
