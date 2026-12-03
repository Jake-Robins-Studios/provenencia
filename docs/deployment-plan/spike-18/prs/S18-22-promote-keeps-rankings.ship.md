# Ship log — S18-22 Promote keeps each Subject's ranking across a save

**Plan:** [`S18-22-promote-keeps-rankings.md`](S18-22-promote-keeps-rankings.md) · **Branch:** `s18-22-promote-keeps-rankings` · **PR:** #1121
**State:** ready

## Round 0 — implement
Head `a921ae957`. Gate PASS (orchestrator run). Report deviations: version 0.65.4 → 0.65.5; T-3 graph delete passes the Source's Artifact to `evidencegraphstest.Create`; base benchmark ran from a `git archive` copy (worktree add denied); one extra reword commit after the `rg` sweep; no separate test for `Set.Deleted` on a Source delete (`TestDeleteSourceReportsItsGraphs` covers it). Implementer saw `TestSameGraphBudgets/persons=4000` fail once under the gate's parallel load (47.7/50.7 ms vs 45.7 ms budget), then pass twice; left unchanged. Handed to review as a flake to judge.

## Round 1 — review
Reviewers: CON, MNT, SEC+PRF. Skipped: UX (no `macos/App/**`, strings, or error codes). Verdicts: all Clean.

| ID | Lens | Severity | Title | Decision | Evidence / reason |
| --- | --- | --- | --- | --- | --- |
| SEC-note | SEC→CON | major | `TestSameGraphBudgets` failed once under the gate's parallel load | Fix now → F-1 | Round 0 report: 47.7 / 50.7 ms vs 45.7 ms budget, then passed twice. Cause read in `perf_test.go:229-258`: `warm` is the fastest of 5 runs taken before any save, the after-save times the fastest of 3 taken later, so load lands on one side of the ratio only. A test that fails under the gate's load is a defect in code this PR adds; rule: fix the cause, no reruns |
| CON-1 | CON | minor | DoD sweep still hits `docs/promote-graph-alignment.md:169` | Fix now → F-2 | verified: line reads "drops that graph's" |
| CON-2 | CON | minor | effects README says every graph-keyed entry drops via `DropNamedGraphs` | Fix now → F-2 | verified: `index.go:59` uses `DropDeletedGraphs` |
| MNT-1 | MNT | minor | `checkCandidates` builds a whole layer to learn the graph exists | To user (at hand-off) | Right on the code (`canon.go:274` discards `Fresh`'s layer; `loadInputs` uses `graphfill…Found`), but D-5 names `evidencelayer.Fresh` explicitly. Minor, does not block |
| MNT-2 | MNT | minor | "cite Johnny Smith on bPerson" written four times in `memo_test.go` | Fix now → F-3 | same-pass cleanup: two of the four copies are new; `rg 'Johnny Smith'` 4 hits |
| MNT-3, CON-3 | MNT, CON | minor | `proposalAfterSameGraphSave(n, bool)` switches scenarios; add mode files an unused person | Fix now → F-1 | verified: `perf_test.go:233` `s` unused in add branch |
| CON-4 | CON | nit→minor | "a name cited on a fixed Subject" cannot tell D-3 "left out" from "kept stale" | Fix now → F-3 | small, agreed (D-3); one `HeldSubjectsForTest` assertion |

Nits (logged; MNT-4…7 and CON-5 ride F-4 as minors in files this PR changes): `MNT-4 · memo_test.go:881 · slices.EqualFunc(got, want, bytes.Equal) over DeepEqual+len workaround` · `MNT-5 = CON-5 · bench_test.go:169 · rewrap BenchmarkLargeSourcePropose comment` · `MNT-6 · graphcache/cache.go:43 · rewrap KeyedEntry comment` · `MNT-7 · docs/catalog-caches.md:5 · last item of the signal list names an entry, not a signal`

### Fix plan 1

**F-1 — Same-graph budget measures warm and after-save side by side** (from SEC-note, MNT-3, CON-3)
Files: `core/database/promotealign/perf_test.go`.
Failing test first: none reaches load noise deterministically; the change is to the measurement itself.
Do: Replace `proposalAfterSameGraphSave(n *int, promote bool)` with a helper that takes the save as a `func()` (e.g. `lf.sameGraphBudget(save func()) (warm, after time.Duration)`), and give `TestSameGraphBudgets` two named saves: promote (add a "Lone … Person", propose, promote it) and add (propose, then add one "Lone … Added" person; no person before the proposal, per T-7). Measure in pairs: each of 5 iterations runs the save outside the time, times one proposal (after), then times one more proposal right after it (warm, the memo now warm again), with `runtime.GC()` before each timed call as `databasetest.Collected` does. Take the fastest of each and check `after <= warm*7/4`. Both sides of the ratio then come from the same moments of load. Keep the 1.75 budget and both sizes. Update `BenchmarkLargeSourcePropose`'s callers to the new helper; keep the metrics it reports. Doc comment says why the pairs are interleaved.
Check: `CGO_ENABLED=1 go test -tags fts5 -run TestSameGraphBudgets -count=1 ./core/database/promotealign/` passes; then the same while `go test -tags fts5 -count=1 ./core/...` runs in parallel in another shell passes; scripts/check-pr.sh PASS.

**F-2 — Two doc wordings** (from CON-1, CON-2)
Files: `docs/promote-graph-alignment.md:169`, `core/database/effects/README.md:9`.
Do: CON-1 → "a deleted graph (`Set.Deleted`) drops its candidates". CON-2 → "the registry entries keyed by graph that hold its loaded rows (the loaded graphs, their records and layers) drop each through `graphcache.DropNamedGraphs`".
Check: the plan's DoD `rg` sweep returns nothing; scripts/check-pr.sh PASS.

**F-3 — One cite helper in memo_test, and pin D-3** (from MNT-2, CON-4)
Files: `core/database/promotealign/memo_test.go`.
Do: Add a `warmFixture` method (e.g. `citeName(t)`) with the closure's body from `TestCandidatesKeepRankingsAcrossSaves`; move all four "Johnny Smith" sites onto it. In "a name cited on a fixed Subject", after the second fixed proposal assert with `HeldSubjectsForTest` that the fixed Subject is not held (D-3 "left out").
Check: `rg -n 'Johnny Smith' core/database/promotealign/` prints only the helper's line; the package's tests pass; scripts/check-pr.sh PASS.

**F-4 — Nits riding along** (from MNT-4, MNT-5/CON-5, MNT-6, MNT-7)
Files: `memo_test.go:881`, `bench_test.go:169`, `graphcache/cache.go:43`, `docs/catalog-caches.md:5`.
Do: `slices.EqualFunc(got, want, bytes.Equal)`; rewrap the two comments to the file's width; reword the rule's last signal as "or the inputs a value was built from, held beside it and compared on read".
Check: scripts/check-pr.sh PASS.

## Round 1 — fix
Head `d82365fb8`. Gate PASS (orchestrator run). F-1 to F-4 done. F-1 load check (implementer): `TestSameGraphBudgets` passed beside a parallel `go test ./core/...`, after-save 25–31 ms vs 42–51 ms budgets. Orchestrator read of the minors' fix commits: CON-1, CON-2 Resolved (DoD `rg` sweep empty); MNT-2, CON-4 Resolved (`citeName` on `warmFixture`, `HeldSubjectsForTest` asserts the fixed Subject is not held); MNT-4…7, CON-5 Resolved.

## Round 2 — review
Reviewers: CON (owner of the round-1 major, the budget flake, via F-1). MNT and SEC+PRF had no Fix-now blocker or major. Verdict: Clean; SEC-note Resolved (paired timing; 20–22 ms vs 30–34 ms budgets at head).

| ID | Lens | Severity | Title | Decision | Evidence / reason |
| --- | --- | --- | --- | --- | --- |
| CON-6 | CON | nit→minor | `write` closures in `TestCandidatesKeepRankingsAcrossSaves` use the parent test's `t` | Fix now → F-5 | verified `memo_test.go:352,362,364`: `citeName(t)` can reach `t.Fatal` on the parent from the subtest's goroutine, which Go forbids; defect in code this PR adds, small and agreed |
| CON-7 | CON | nit | Plan T-7 row still names `warmProposal` + `Collected(3, …)` | Fix now → F-5 | stale line in a file this PR changes |

### Fix plan 2

**F-5 — Subtest `t` in the save table, and T-7's row** (from CON-6, CON-7)
Files: `core/database/promotealign/memo_test.go`, `docs/deployment-plan/spike-18/prs/S18-22-promote-keeps-rankings.md` (T-7 row, ~line 227).
Do: give the table's `write` field a `t *testing.T` parameter and pass the subtest's `t` from inside `t.Run`; every closure uses that `t` (`citeName`, the `HeldSubjectsForTest` check). Reword the T-7 row to the paired `sameGraphBudget(save)` with `promoteSave` / `addSave`, fastest of 5 pairs.
Check: `CGO_ENABLED=1 go test -tags fts5 -run TestCandidatesKeepRankingsAcrossSaves -count=1 ./core/database/promotealign/` passes; scripts/check-pr.sh PASS.

## Fix round 2
Head `f9c7405a6`. Gate PASS (orchestrator run). F-5 done. `origin/main` unchanged since the branch was cut (`c82b3304b`).

## Result
Gate PASS · open: none · follow-ups: none · to user: MNT-1 (answered: switch)

## User round 1 — quick fix
Batch: MNT-1 answer (user, 2026-12-03: "Yes, switch it"). Path: quick fix (orchestrator).

| ID | Note | Decision |
| --- | --- | --- |
| MNT-1 | `checkCandidates` builds a whole Evidence layer to learn the graph exists | Fixed: `graphfill.LoadEvidenceGraph(…).Found`; D-5 reworded to the user's call; pinned by `TestEntriesFollowSignals` "Verify of candidates held for no Evidence graph" (passes before and after: the error is unchanged) |

## Cost
Plan: 3,893 words (check-plan-docs info line).

| Round | Agent | Model | Tokens |
| --- | --- | --- | --- |
| 0 | implementer | sonnet | 169k |
| 1 | CON | opus | 79k |
| 1 | MNT | opus | 81k |
| 1 | SEC+PRF | opus | 71k |
| 1 | implementer (fix 1) | sonnet | 86k |
| 2 | CON | opus | 38k |
| 2 | implementer (fix 2) | sonnet | 69k |
| U1 | orchestrator (quick fix) | — | — |
| | **Total** | | **593k** |
