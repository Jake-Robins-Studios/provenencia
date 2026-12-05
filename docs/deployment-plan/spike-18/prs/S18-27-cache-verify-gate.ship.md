# Ship log — S18-27 The cache verify run is a gate

**Plan:** [`S18-27-cache-verify-gate.md`](S18-27-cache-verify-gate.md) · **Branch:** `s18-27-cache-verify-gate` · **PR:** #1157
**State:** ready

## Round 0 — implement
Stopped in STEP-1, nothing committed or pushed. Working tree on the branch holds STEP-1 partly done (graphcache `ErrVerify`/`verifyTyped`/`SetSummaryChecks`, conclusionsummaries `labelsOf`/`checkLabels`, writes `RunChanges` returns `ErrVerify` + T-3 passing).

**Stop:** `PROVENENCIA_GRAPH_VERIFY=1 go test -tags fts5 -run TestCanonicalWalks ./core/database/conclusionsummaries/` fails in "a research label titles the event before its subjects" (`walks_test.go:257`): stored person row does not match a fresh row. The only difference is `Birth.Event.Label`. Cause: `canonicalentities.SetLabel` (a real audited write via `writes.RunChanges`) does not drop the stored `PersonSummary` that embeds the Event's research label (S17-19, `conclusionsummaries/events.go:141`, landed after the planning base `7b2238f`). On stock main the mismatch is only logged by the after-commit listener; D-1 turns it into a failure. The rest of the verify suite was not run, so more may hide behind it.

Current-state check: main moved `7b2238f` → `92f1c1a75`; no §4 row invalid.

## User decision 1 (user, 2026-12-05)
"Fix in this PR." The `SetLabel` stale person summary is fixed on S18-27. This supersedes, for this write only, the plan's §3 Out line "A production write that reports less than it changes … a new map row" and the §11 stop condition at line 328. List under Deviations in the PR body.

**F-0 — Setting an Event's research label drops the stored summaries that show it**
Files: `core/database/conclusionsummaries` (the summary deps / drop path for an Event's label), `core/database/canonicalentities` only if the write's reported handles must grow. Skill: `add-audit-scope` if the reported scopes change.
Failing test first: `PROVENENCIA_GRAPH_VERIFY=1 go test -tags fts5 -run TestCanonicalWalks ./core/database/conclusionsummaries/` — "a research label titles the event before its subjects" (`walks_test.go:257`), red on the stored person's `Birth.Event.Label`. Also add a normal-mode test that a person summary shows the new label after `SetLabel` without a reload, so the fix is held outside verify mode.
Do: make a label change on an Event reach every stored summary row that embeds that Event's title (the person summaries whose events show it), through the existing dependency/drop mechanism the summaries already use for an Event's other fields. Reuse it; no new cache.
Check: the test passes in both modes; then continue the plan from STEP-1.

**Any further production-write mismatch** the verify suite finds: do not fix it. Run the whole verify-mode suite first, then stop once with the full list (test, write, entry) so the user decides them together.

## Round 0 (resumed) — implement
Commits `1f28c9d4f` (F-0), `52736de9a` (STEP-1), `45c800076` (STEP-2), `ddbd195af` (STEP-3); not pushed. STEP-4/5 uncommitted in `promotealign/bench_test.go`, `perf_test.go`. STEP-6–10 not started; gate not run.

F-0 done: `TestDisplayCacheFollowsAnEventLabel` red first; `TestCanonicalWalks` passes in verify mode. Mechanism: new `effects.Effect.Relabeled` / `Set.Relabeled` (canonical_entities sets `onField("label", self())`), `autoreconciler.RecomputeReported(q, ids, relabeled)` third arg (nil at 6 other call sites), `TestResolveRelabeled`, `effects/README.md` sentence. Full verify-mode suite found no other production-write mismatch.

Deviations so far: T-2 is `labels_test.go` with `export_test.go` hooks (internal test would cycle via `graphcachetest`); `TestActivity` sets verify off (D-6 allows in graphcache); `Canon.commit` sends zero Activity, `rev` removed; `ScaleSeed.Commit` drops the graph cache; `bulkCanon(tb, c, …)` has no error return.

**Stop:** normal mode on the valid fixture (M1):

| Test | Figure | Budget |
| --- | --- | --- |
| `TestLargeSourceBudgets/locate_an_event_at_the_city` | 1.275 s | 500 ms |
| `TestLargeSourceBudgets/unpromote_an_event_at_the_city` | 1.324 s | 500 ms |
| `TestLargeSourceBudgets/delete_a_location_at_the_city` | 1.194 s | 500 ms |
| `TestListMergeMatchesReload` W2 (6,003 ids) | 99–135 ms | 30 ms |
| `TestListMergeMatchesReload` W4 / W5 | 137–171 ms | 250 ms (D-10) — pass |

Old fixture: the three at 36–39 ms, W2 3 ids / 0.4 ms. The planning measurement (§4 line 125) filled only search inputs by hand and saw only W4/W5 move; the bulk participations/input index now reach all 6,000 city events from a city-located write. No merged-vs-reload differences.

## User decision 2 (user, 2026-12-05)
"Raise limits, add row." Supersedes the §11 stop condition at line 329 for these four budgets only, and moves the §3 Out line "A cheaper re-read when a busy place changes" from "not planned" to **S18-40** (map row and scope entry added in `c393e40ea`). List under Deviations in the PR body.

**F-1 — Ceilings for the city-reaching writes, as D-10 did for W4 and W5**
Files: `core/database/promotealign/perf_test.go`, `listmerge_test.go`.
Do: `TestLargeSourceBudgets` locate / unpromote / delete at the city get their own named ceiling of 2 s (measured 1.19–1.32 s, M1), the other subtests keep 500 ms; W2 gets the 250 ms `ceilingListRowsAtCity` beside W4 and W5. Each new ceiling's comment says it is raised for the valid fixture (user, 2026-12-05) and names S18-40, which brings it back down. No other budget moves; any other budget failure is still a Stop.
Check: those tests pass in normal mode; then continue the plan from STEP-4.

## Round 0 (after F-1) — implement
Head `0d3c6c41c`, not pushed, no PR. Commits `ce4982dd7` (STEP-4/5 + F-1), `345bb939c` (STEP-6), `6c046136b` (STEP-7), `f632c0a23` (STEP-8), `0d3c6c41c` (STEP-9/10). AC-3.4 event key count 87,192 (planning base 86,392). Bench output: scratchpad `bench.log` (to copy into the PR body).

Gate (implementer's run, M1): PASS diff-check, gofmt, go-vet, localizable, guidance-names, plan-docs, patterns. xcode-test / swift-warnings not finished.
- **go-test FAIL (296 s):** `TestListMergeMatchesReload` W4 filtered read 534 ms > 250 ms under the gate's parallel load (package 74 s loaded vs 23 s alone; W4 alone 137–142 ms; W2 147 ms, W5 224 ms in the same run).
- **go-verify FAIL (639 s):** `promotealign` hit Go's 10 m package timeout (`TestLargeSourceBudgets` running). §11 line 330 Stop. Plan measured 267 s on the old fixture (Xeon); normal mode alone is 197 s on M1 (< 2× 106 s).

## User decision 3 (user, 2026-12-05)
W4 under gate load: raise `ceilingListRowsAtCity` (W2, W4, W5) to 750 ms; comment says it covers the gate's parallel load (534 ms worst seen) and S18-40 brings it down.

Verify timeout: user asked why before deciding. Orchestrator measurement (M1, alone): `promotealign` in verify without the four budget tests 21.9 s. `TestLargeSourceBudgets` 80 s normal vs 386 s verify; read-only subtests unchanged, every subtest that commits grows ~20 s per commit (after a handle commit 0.3→22 s, join a place 0.3→19 s, locate 3.4→29 s, unpromote 6.9→38 s, delete 6.8→40 s, second part of 3.2→64 s, at 16,000 persons 15→87 s). Cause: `Graph.Verify` after each commit recomputes truth (`truthFn`) and compares rows, members, outcomes and display entries for every loaded node, so its cost is the size of the loaded catalog, per commit.

## User decision 4 (user, 2026-12-05)
The large test is closer to end-to-end than integration, and its project does not look like real data (51 places, one city holding 6,000 of 8,000 events, no organizations beyond households; the dogfood project runs about 1.3 persons : 2 events : 1.3 places : 1 organization). "Yes, new row": the reshape and split go to **S18-41** (`159b5d051`); S18-40 now depends on S18-41 and is dropped if the realistic project shows no cost. S18-27 skips the four large-project timing tests in verify mode until S18-41 puts them back. Supersedes D-6's "only `TestVerifyLeavesEntriesAlone` sets it" for these four tests. List under Deviations in the PR body.

### Fix plan 0 (after user decisions 3 and 4)

**F-2 — The large-project timing tests skip in verify mode**
Files: `core/database/promotealign/perf_test.go` (`TestSameGraphBudgets`, `TestHouseholdBudgets`, `TestLargeSourceBudgets`), `listmerge_test.go` (`TestListMergeMatchesReload`).
Do: each test's first line skips when `graphcache.VerifyMode()` is on, through one shared helper in the package's test files (no four copies), whose comment says why (Verify recomputes every loaded node per commit, ~20 s a commit on this project, over Go's 10-minute package limit; user, 2026-12-05) and names S18-41, which puts them back. Update the `go-tests.mdc` / `catalog-caches.md` / `check-pr.sh` header lines STEP-8/STEP-10 wrote if they say every test runs in verify mode.
Check: `PROVENENCIA_GRAPH_VERIFY=1 go test -tags fts5 ./core/database/promotealign/` passes well inside 10 m (orchestrator measured 21.9 s with these four skipped).

**F-3 — The city ceiling covers the gate's load**
Files: `core/database/promotealign/listmerge_test.go` (or wherever `ceilingListRowsAtCity` lives).
Do: `ceilingListRowsAtCity` = 750 ms (W2, W4, W5). Its comment: covers the gate's parallel load (W4 534 ms worst seen under `check-pr.sh`, 137–142 ms alone, M1; user, 2026-12-05); S18-41 and S18-40 set it again.
Check: `scripts/check-pr.sh` PASS (all checks), then push and open the draft PR as implement-pr says.

## Fix plan 0 — implement
Head `a451ebd12`, pushed, draft #1157. `c088dff49` (F-2: `skipInVerifyMode` helper in `perf_test.go`, first line of the four tests; doc lines updated; promotealign verify 23 s), `a08cb3964` (F-3: `ceilingListRowsAtCity` 750 ms), `a451ebd12` (Landed docs). Implementer's gate PASS (go-test 198 s, go-verify 25 s, xcode-test 57 s). Orchestrator gate at `a451ebd12`: PASS (go-test 214 s, go-verify 26 s, xcode-test 55 s).

## Round 1 — review
Reviewers: CON, MNT, SEC+PRF. Skipped: UX (no `macos/App/**`, strings, or error codes).

| ID | Lens | Severity | Title | Decision | Evidence / reason |
| --- | --- | --- | --- | --- | --- |
| CON-1 | CON | major | F-0 is an app-visible bugfix; version bump still "none" | Fix now → F-4 | verified: `docs/versioning.md:23` PATCH = bugfixes; `VERSION` 0.71.7 on main and head; `TestDisplayCacheFollowsAnEventLabel` runs in normal mode |
| PRF-1 | PRF | major | A research-label edit on a busy handle reprojects every row that reads it (35 ms → 3.3 s at the city, 10,000 SummaryDeps) | Fix now → F-5 | verified by reviewer's overlay probe (M1, 3 runs each); code path `run.go:82` → `RecomputeReported` → `ReprojectChanged` → `dependentsOf`. The reprojection is correct (`ChainedPlace` embeds `Entity.Label`), so the fix is the gated budget + S18-40/S18-41 scope, the busy-place pattern of user decision 2; narrowing what embeds a label is a design change and is not taken |
| CON-2 | CON | minor | S18-40 row and Landed note describe pre-decision ceilings | Fix now → F-6 | verified: S18-40 "Not this PR." says 250 ms; `listmerge_test.go:40` is 750 ms, W2 shares it |
| MNT-1 | MNT | minor | `skipInVerifyMode` sits inside `TestSameGraphBudgets`' doc comment (also CON-3 nit, PRF outside-lens) | Fix now → F-7 | verified: `perf_test.go:305-321` |
| MNT-2 | MNT | minor | go-tests rule omits the `skipInVerifyMode` exception | Fix now → F-8 | verified: rule bullet names two exceptions only |
| CON-4 | CON | nit→minor | `run.go:97` "nothing after it fails the call" now has an exception | Fix now → F-8 | stale comment in a changed file |
| MNT-3 | MNT | minor | `doctable.Columns` repeats `rows`' cell split | Fix now → F-9 | same-pass cleanup: both copies in a file this PR changes |
| MNT-4 | MNT | minor | `catalogShape` comment omits D-8/D-9 | Fix now → F-10 | stale comment in a changed file |

Nits (logged): `MNT-5 · bench_test.go bulkWriter · claims always equals subjects; drop one counter` · `MNT-6 · conclusionsummaries/export_test.go LabelMap.TermOrg · name it TermOrigin` · `MNT-7 · autoreconciler.go RecomputeReported · say callers outside Run pass nil`

### Fix plan 1

**F-4 — Patch bump for the label fix** (from CON-1)
Files: `VERSION`, `core/version.go`, `macos/Provenencia.xcodeproj/project.pbxproj` (all three `MARKETING_VERSION`), the plan header's **Version bump** line and its Landed note.
Do: 0.71.7 → 0.71.8 (check `origin/main` first; take the next patch over it). Header: "patch: setting an Event's research label now updates the rows that show it (a bugfix, user decision 1)".
Check: the three places agree; scripts/check-pr.sh PASS.

**F-5 — The label edit at the city is a gated budget** (from PRF-1)
Files: `core/database/promotealign/perf_test.go` (`TestLargeSourceBudgets`), `docs/deployment-plan/spike-18/deployment-plan.md` (S18-40 and S18-41 scope entries and S18-40's map row).
Failing test first: not applicable (a budget); measure first and report the figure.
Do: a subtest "set a research label on the city" beside locate / unpromote / delete, calling `canonicalentitiestest.SetLabel` on `lf.city`, timed with its own named ceiling of 5 s (reviewer measured 3.1–3.5 s alone, M1) with a comment: a label edit reprojects every row that reads the handle (F-0), raised for the busy city like the locate ceiling (orchestrator call in review, 2026-12-05), S18-41 and S18-40 set it again. Add "a research-label edit on the place" to S18-40's map row and scope Ships line, and to the list of timings S18-41 re-measures. If the measured figure is over 5 s alone, stop and report; do not pick another number.
Check: the subtest passes in normal mode; it skips in verify mode with the rest of the test.

**F-6 — The S18-40 row and the Landed note match the ceilings** (from CON-2)
Files: `deployment-plan.md` (S18-40 "Not this PR."), plan Landed note.
Do: S18-40 "Not this PR.": "W4 and W5's city ceiling (250 ms by D-10, 750 ms for the gate's load; S18-41 sets it again)". Landed note: add "W2 shares `ceilingListRowsAtCity` (user, 2026-12-05)".

**F-7 — `TestSameGraphBudgets` keeps its doc comment** (from MNT-1, CON-3)
Files: `perf_test.go`. Do: move `skipInVerifyMode` and its comment above the `TestSameGraphBudgets` comment block so each function has its own comment.

**F-8 — The rule and the after-COMMIT comment say the exceptions** (from MNT-2, CON-4)
Files: `.cursor/rules/go-tests.mdc`, `perf_test.go` (helper comment), `core/writes/run.go:97`.
Do: the rule bullet adds "`skipInVerifyMode` is for the four large-project tests until S18-41 only; no new caller", and the helper's comment says the same. `run.go:97` comment: "… so nothing after it fails the call, except a Verify mismatch in verify mode".

**F-9 — One cell split in `doctable`** (from MNT-3)
Files: `core/internal/doctable/doctable.go`. Do: a private `cells(line string) []string`; `rows` and `Columns` both use it. Check: `grep -n 'strings.Split(strings.Trim' core/internal/doctable/doctable.go` prints one line; `go test ./core/internal/... ./core/catalogsession/` passes.

**F-10 — `catalogShape` says what the fixture files** (from MNT-4)
Files: `bench_test.go`. Do: one sentence on the second participations every tenth event (witness / informant, D-9) and one on the 100-Subject handle graphs (D-8).

Check for the round: scripts/check-pr.sh PASS; push.

## Round 1 — fix
Head `48daa40c6`. `737d96aec` (F-5, F-6, F-7), `f1afe2542` (F-4: 0.71.8; four `MARKETING_VERSION` lines, not three), `969b5392a` (F-8), `cfe125753` (F-9), `48daa40c6` (F-10). F-5 subtest 2.51 s alone (implementer), 3.40 s (PRF reviewer), 2.90 s (CON reviewer); 5 s ceiling. Orchestrator gate at `48daa40c6`: PASS (go-test 230 s, go-verify 23 s, xcode-test 58 s).

## Round 2 — review
Reviewers: CON (CON-1 major), SEC+PRF (PRF-1 major). MNT not sent back (minors only).

| ID | Lens | Severity | Title | Decision | Evidence / reason |
| --- | --- | --- | --- | --- | --- |
| CON-1 | CON | major | version bump | Resolved | CON round 2: 0.71.8 in all places, header "patch" |
| PRF-1 | PRF | major | label edit at the city | Resolved | SEC+PRF round 2: gated 5 s budget, 3.40 s measured; S18-40/41 scope name it |
| MNT-1, MNT-2, MNT-3, MNT-4, CON-2, CON-4 | — | minor | — | Resolved | orchestrator read: helper above the test's comment; rule and helper say "no new caller"; one `strings.Split(strings.Trim` in `doctable.go`; `catalogShape` names D-8/D-9; CON round 2 confirmed F-6 and F-8 |

Nits (logged): `CON-5 · plan line 17 · two clauses run together` (fixed by the orchestrator in the ship-log commit). Outside lens (PRF): the 5 s ceiling has ~1.5× headroom alone; the gate at `48daa40c6` and after the main merge passed with it.

## Finish
Merged `origin/main` (`75c88219a`, S18-29 plan and an idea file) at `9ae9ca26e`; one conflict in the map's PR table (S18-29 row: took main's Planned row, kept S18-41 and S18-40). Gate after the merge: PASS (go-test 218 s, go-verify 26 s, xcode-test 58 s).

## Result
Gate PASS · open: none · follow-ups: none beyond the map rows the user chose (S18-40, S18-41) · to user: — · nits logged: MNT-5, MNT-6, MNT-7

## Cost
Plan: 5,252 words (check-plan-docs info line).

| Round | Agent | Model | Tokens |
| --- | --- | --- | --- |
| 0 | implementer (stopped) | sonnet | 127k |
| 0 | implementer (resumed, stopped) | sonnet | 242k |
| 0 | implementer (F-1 → STEP-10) | sonnet | 302k |
| 0 | implementer (Fix plan 0) | sonnet | 92k |
| 1 | CON | opus | 124k |
| 1 | MNT | opus | 122k |
| 1 | SEC+PRF | opus | 96k |
| 1 | implementer (fix 1) | sonnet | 113k |
| 2 | CON | opus | 44k |
| 2 | SEC+PRF | opus | 43k |
| | **Total** | | **1,305k** |
