# S18-41 — The Promote timing project looks like real data

**Status:** Planned
**Spike / slice:** Spike 18 · Batch 8 — Cache self-checks
**Map row:** [`../deployment-plan.md`](../deployment-plan.md#pr-map)
**Brief:** — (no chrome change: Go test fixtures, test budgets and docs only)
**Board:** —
**Depends on:** S18-27 (landed [#1157](https://github.com/Jake-Robins-Studios/provenencia/pull/1157))
**Blocks:** S18-40
**Branch:** `s18-41-realistic-timing-project`
**Version bump:** none — test code and docs only, no behavior change ([`docs/versioning.md`](../../../versioning.md))
**Skills to load:** [`add-match-rule`](../../../../.agents/skills/add-match-rule/SKILL.md) (the `decided:` budget comments in `core/database/promotealign`, the `MaxChainWork` comment)
**Rules that bind:** `.cursor/rules/go-tests.mdc` (table-driven; the verify-mode paragraph STEP-9 rewrites)
**Context:** [S18-27 ship log](S18-27-cache-verify-gate.ship.md) (user decisions 2–4), [`catalog-caches.md`](../../../catalog-caches.md), [`docs/ideas/performance-tests.md`](../../../ideas/performance-tests.md) ("Fixtures at Scale"), working rule (Batch 8) "Verify covers every cache and is a gate", bar 16
**Planned:** 2026-12-05 against `main` @ `3b9443e`
**Review:** [`S18-41-realistic-timing-project.review.md`](S18-41-realistic-timing-project.review.md)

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

Promote's timing project stops being an artefact and the large-project tests join the verify gate again. Today `bulkCanon` writes one city holding 6,000 of 8,000 events, 51 places, a perfect 12-generation tree beside the persons, and households only; seven of `TestLargeSourceBudgets`' timed writes are fan-out at that one city; and the four large-project tests skip verify mode because every commit there verifies ~43,000 loaded handles. This PR rebuilds the project in the dogfood project's shape (user, 2026-12-05), moves the busy-place writes to a small catalog that holds only the busy place, runs every large project at 1,000 persons in verify mode, and sets the city ceilings again from the new figures.

**Why now.** S18-27 left the four tests outside the gate and four ceilings raised for an artefact; S18-40 waits on these figures to know whether it is needed.

**What stays.** Every production file. Every budget that is not a city ceiling keeps its value. `TestMatchIndexApplyFanOut`, `TestCandidatesForgetFanOut`, `BenchmarkLargeSourcePropose`, `BenchmarkListPlaces`, `BenchmarkListRowsOfWrite` keep their bodies.

## 2. User stories

**US-1.** As a contributor, when I read a Promote budget, it was measured on a project shaped like a researcher's.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-1.1 | `newLargeFixture(t, 4000)` in normal mode | Handle counts by kind are within ±10% of 4,000 persons, 6,150 events, 4,000 places, 3,077 organizations (`TestLargeSourceBudgets/fixture` logs and checks them) |
| AC-1.2 | The same project | The city holds between 5% and 15% of the located events; no other place holds more than the city; the deepest filed pedigree is 10 generations |
| AC-1.3 | The same project | `Graph.Verify` passes after every kind is loaded (`fixture verifies`, unchanged) |

**US-2.** As a contributor, when the gate runs in verify mode, the large-project tests run in it.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-2.1 | `PROVENENCIA_GRAPH_VERIFY=1 go test -tags fts5 ./core/database/promotealign/` | `TestLargeSourceBudgets`, `TestListMergeMatchesReload`, `TestSameGraphBudgets`, `TestHouseholdBudgets` and `TestBusyPlaceWriteBudgets` run (none skips) and pass |
| AC-2.2 | The same run, alone on the planning machine | The package finishes in under 4 minutes |
| AC-2.3 | `rg skipInVerifyMode` | No hit |

**US-3.** As a contributor, when a write at a busy place gets slower, a small test fails, with a ceiling set at the Scale.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-3.1 | `TestBusyPlaceWriteBudgets` on a place holding 2,000 events | Join, locate, unpromote, delete a location, second part_of, clear the portrait and set a research label at the place each pass their ceiling (D-7) |
| AC-3.2 | `TestListMergeMatchesReload` on the busy-place project | Every write's merged lists equal a fresh reload; W2, W4 and W5 pass `ceilingListRowsAtCity` |
| AC-3.3 | `rg "S18-40 brings\|S18-41 and S18-40 set\|S18-41 sets it" core` | No hit; each city ceiling's comment says what this PR measured |

## 3. Scope

| In | Covered by |
| --- | --- |
| The project generator in the dogfood shape (D-1 to D-4) | STEP-1, AC-1.1, AC-1.2 |
| `newLargeFixtureWith` builds it; `largeOptions.Households` goes; projects are 1,000 persons in verify mode (D-5) | STEP-2, AC-2.1 |
| `skipInVerifyMode` deleted | STEP-2, AC-2.3 |
| The seven busy-place writes move to `TestBusyPlaceWriteBudgets` on a busy-place project (D-6) | STEP-3, AC-3.1 |
| `warm queries` moves into `TestProposeWarmIssuesNoQuery` (D-8) | STEP-4 |
| `TestListMergeMatchesReload` runs on the realistic and the busy-place projects | STEP-5, AC-3.2 |
| City ceilings set again by D-7; every other budget passes unchanged | STEP-6, AC-3.3 |
| Verify-mode run inside the package timeout | STEP-7, AC-2.2 |
| `BenchmarkCacheSizes` baselines and the fixture figures cited in comments | STEP-8 |
| Docs that say the tests skip verify mode; S18-40's map row | STEP-9 |

| Out | Home |
| --- | --- |
| A cheaper re-read at a busy place | S18-40 (or descoped by D-7) |
| Children taking a parent's surname, and any other name realism | not planned |
| Shared timing helpers, retries, a fixtures-at-Scale package | [`docs/ideas/performance-tests.md`](../../../ideas/performance-tests.md) |
| Renaming the `*City` benchmarks | not planned |
| Timing fixtures outside `promotealign` (Person page, `citationrender`) | not planned |

## 4. Current state

| Area | Where | Today |
| --- | --- | --- |
| Shape | `core/database/promotealign/bench_test.go` `catalogShape`, `largeShape`, `benchShape`, `benchName` | City events round-robin over `Cities`, `TownEvents` over 50 towns; the artefact the map names |
| Writer | `bench_test.go` `bulkCanon`, `bulkWriter` (`entity`, `value`, `term`, `text`, `link`, `name`, `date`), `treeIDs`, `bulkTree` | Writes through `evidencegraphstest.ScaleSeed`, then one `autoreconciler.RecomputeReported`; `bulkTree` adds 4,095 persons outside `Persons` |
| Fixture | `core/database/promotealign/perf_test.go` `largeFixture`, `newLargeFixture`, `largeOptions` (`AsOfShare`, `Households`, `HouseholdMembers`), `newLargeFixtureWith` | Builds `largeShape`; the promoted City is the busy place |
| Skip | `perf_test.go` `skipInVerifyMode`, first line of the four tests | S18-27's stopgap |
| Busy writes | `perf_test.go` `TestLargeSourceBudgets` subtests "join a place onto the city" … "set a research label on the city" (lines 567–686) and their constants `budgetJoinOntoCity` … `budgetSetLabelAtCity` | Fan-out at one entity, timed on the whole project |
| Warm queries | `perf_test.go` `TestLargeSourceBudgets/warm queries`; `memo_test.go` `TestProposeWarmIssuesNoQuery` | The small test checks zero graph queries, not the one SELECT |
| List merge | `listmerge_test.go` `TestListMergeMatchesReload`, `listWrites`, `ceilingListRowsAtCity` (750 ms) | One project, `largeOptions{Households: 2000}` |
| Households | `perf_test.go` `TestHouseholdBudgets` | `Households: 2000` option; household 0 named `lf.surname + " household"` |
| Benchmarks | `bench_test.go` `BenchmarkProposeColdCity`, `BenchmarkProposeWarmCity`, `BenchmarkProposeAfterCommit` (on `benchShape`), `BenchmarkCacheSizes` | — |
| Cited figures | `core/database/conclusionsummaries/placechains.go` `maxInputKeysPerCall` comment; `core/matchregistry/kinship.go` `MaxChainWork` comment; `docs/matching-model.md` `kinship.MaxChainWork` row | Quote the old fixture's figures |
| Docs | `docs/catalog-caches.md` (verify paragraph, sizes line and column), `.cursor/rules/go-tests.mdc` line 11, `scripts/check-pr.sh` header line 20 | Say the four tests skip verify mode |

Baseline on the planning machine (4 vCPU Linux, the four tests alone, normal mode): package 217 s; locate at the city 2.07 s (over its 2 s ceiling), unpromote 1.95 s, delete 1.91 s, research label 3.27 s, W2/W4/W5 118/287/252 ms. `Graph.Verify` with every kind loaded on today's 4,000-person project: 3.6 s (≈ 80 µs a handle, 43,241 handles); on a bulk project it measures 45–55 µs a handle.

**Precedent.** `TestMatchIndexApplyFanOut` (`perf_test.go`): fan-out crafted at one entity on a small catalog, timed with a named ceiling, verified. S17-07 extended `catalogShape` and `largeOptions` (Households) the same way this PR rewrites them.

## 5. Decisions

| ID | Decision | Why | Rejected |
| --- | --- | --- | --- |
| D-1 | Ratios per person: 1 person, ≈1.54 events (a birth each, a death for one in five, a marriage per couple with a child), 1 place, 10/13 organization | Dogfood 1.3 : 2 : 1.3 : 1 (user, 2026-12-05) | — |
| D-2 | Families: 10 generations (user, 2026-12-05); in each generation after the first, a person has filed parents with probability 0.75, a couple of the generation before drawn at random; the tree root's whole pedigree is filed | A real pedigree thins; the root keeps a 10-deep kinship walk for Source A | The perfect 12-generation tree beside the persons |
| D-3 | Places: the city, `Persons/50` regions, the rest towns; each town and the city `part_of` a region; 0.8 of events located at a town drawn by Zipf (exponent 1), the city ranked first (user, 2026-12-05) | Most places hold one or two events; the city is busiest by rank, ≈10% | A busy home town on purpose |
| D-4 | Organizations: 8 in 10 households of 4 consecutive persons named for the first one's surname; the rest religious, company, school, military, club by turns, 3 random members | Keeps `TestHouseholdBudgets`' naming; adds the other kinds a project holds | Households only |
| D-5 | In verify mode every project `newLargeFixtureWith` builds has 1,000 persons, whatever was asked (user, 2026-12-05) | Verify is per commit × loaded handles; budgets are not checked there | Full or 4,000-person sizes in verify |
| D-6 | The seven busy-place writes move to `TestBusyPlaceWriteBudgets` on a busy-place project: persons each with one birth at the city, `busyPlaceEvents` = 2,000 (the city at the Scale, D-3), nothing else | Their cost is the place's events, not the catalog | A realistic 16,000-person project for each write |
| D-7 | City ceilings (user, 2026-12-05): each figure under `scripts/check-pr.sh` that fits its pre-S18-27 ceiling with 1.5× headroom gets it back (locate, unpromote, delete, label 500 ms; W2 30 ms; W4 and W5 250 ms); join, second part_of and clear the portrait keep theirs. All restored → S18-40 is descoped. Any not → stop with the figures | The user sets raised ceilings | Twice the worst seen |
| D-8 | `warm queries`' SELECT count joins `TestProposeWarmIssuesNoQuery`; the subtest goes. `memo matches a fresh run`, the view, the one-place proposals, compose, inputs and reindex stay: read-only, they need the project's variety | Reads cost nothing per commit in verify | Moving every check out |
| D-9 | One `catalogShape` and one `bulkCanon` serve the realistic, busy-place and bench projects; `benchShape` is `realisticShape` at 20,000 persons named by `benchName` | One generator, three sizes | Keeping the city/town fields beside the new ones |
| D-10 | Everything is drawn from `shape.Rand` in a fixed order, except the as-of choice (its own `rand.NewPCG(3, 4)`, as today) | Same seed, same project | — |

**Rules this plan bends.** None. The `skipInVerifyMode` rule in `go-tests.mdc` and `catalog-caches.md` ends as it said it would ("until S18-41").

## 6. Design

### Codebase fit

| New *(this PR adds)* | Kind | Closest existing | Why not reuse or extend it |
| --- | --- | --- | --- |
| `catalogShape` fields `Generations`, `Places`, `Organizations`, `LocatedShare`, `DeathShare` *(new)*; `Cities`, `CityEvents`, `Towns`, `TownEvents`, `Households`, `TreeGenerations` go | struct | `catalogShape` | Extended in place (D-9) |
| `realisticShape(r, names, treeRoot, persons)` *(new)* | func | `largeShape` | Replaces it |
| `busyPlaceShape(r, names, persons)` *(new)* | func | `largeShape` | The D-6 project |
| `busyPlaceEvents` = 2000 *(new)* | const | — | — |
| `largeOptions.Shape` *(new)* `func(r *rand.Rand, names *zipfNames, treeRoot string, persons int) catalogShape`; nil is `realisticShape` | field | `largeOptions` | The one fixture builds both projects |
| `projectPersons(n int) int` *(new)*: n, or 1,000 in verify mode | func | `skipInVerifyMode` | Replaces it |
| `TestBusyPlaceWriteBudgets` *(new)* | test | `TestMatchIndexApplyFanOut` | Same shape: one busy entity, named ceilings |
| `bulkFamilies` *(new)* | func | `bulkTree` | Replaces it |

**Builds on.** `bulkWriter`, `evidencegraphstest.ScaleSeed`, `zipfNames`/`cumulativeZipf`, `fixtureDate`, `databasetest` timing helpers, `listWrites`.
**Deletes.** `largeShape`, `bulkTree`, `treeIDs` (its ids move into `bulkCanon`'s own reads), `skipInVerifyMode`, `largeOptions.Households`, the busy subtests in `TestLargeSourceBudgets`, `TestLargeSourceBudgets/warm queries`, the "S18-40 brings it back down" comments.
**Next adds.** S18-40 times its fix on `TestBusyPlaceWriteBudgets`; a later fixtures-at-Scale package ([idea](../../../ideas/performance-tests.md)) starts from `realisticShape`.

### Reach

None — test code only; no new path into production code.

### Scale

At the map's Scale (16,000 persons): the realistic project is ≈16,000 persons, 24,600 events, 16,000 places, 12,300 organizations, and their associations (≈190,000 handles; ≈2.5 times today's 16,000-person project). It is built only by `TestLargeSourceBudgets/at 16,000 persons`, `TestSameGraphBudgets/persons=16000` and the benchmarks. The city holds ≈1,930 events there, hence `busyPlaceEvents` = 2,000. In verify mode a commit with everything loaded costs ≈1 s at 1,000 persons (≈12,000 handles), against ≈15 s at 16,000.

### Edges

- **Assumptions.** `bulkCanon` writes every row before one `RecomputeReported`, so links may name a handle written later. Household names read person `4i`'s surname, so names are drawn for every person before organizations. The tree root is person `Persons−1`, in the youngest generation.
- **Neighbors.** `Places: 0` puts every located event at the city (the busy project); `Generations: 0` files no parents and no marriages; `Organizations: 0` writes none.
- **Removed inputs.** None — no rule changes.
- **Real data.** AC-1.1 and AC-1.2 run over the whole generated project.
- **Untrusted size.** None — the app does not read this data.

### Schema

None — no catalog change.

### Go core

None in production. Test code in `core/database/promotealign`:

`bulkCanon(tb, c, city, shape)` writes, in this order, all drawn from `shape.Rand` (D-10):

1. Places (when `Places > 0`): regions `R = max(1, Persons/50)` with toponym `Region<letters(k)>`; towns `T = Places − R` with toponym `Town<letters(k)>`. Each town, and the city, has a `place_relationship` (`from` the town, `to` region `k mod R`, `place_relationship_type` `part_of`).
2. Persons `0 … Persons−1` with names from `shape.Name`; person `i` is in generation `i*G/Persons` (G = `Generations`, oldest first); birth year `1700 + 25g + IntN(25)`, death year birth + `20 + IntN(60)`.
3. Families (`bulkFamilies`, when `G > 0`): generation g's couples are its persons `(2k, 2k+1)`. From the youngest generation up, each person of generation ≥ 1 has parents with probability 0.75, or always when forced; person `Persons−1` is forced, and a forced person's parents are forced. Parents are one couple of generation g−1 drawn with `IntN`; each parent files a `relationship` (`person` the parent, `related_to` the child, `relationship_type` `parent`), as `bulkTree` does. Each couple with a child gets one dated marriage with two `subject` participations.
4. Events: a birth for every person, a death when `Float64() < DeathShare` (as-of per `AsOfShare`), and the marriages. Each has its subject participation, every tenth a witness or informant (as today), its date when `Dates`, and when `Float64() < LocatedShare` a location at a place drawn by `cumulativeZipf(T+1, 1.0)`, rank 0 the city (with `Places: 0`, always the city).
5. Organizations `0 … Organizations−1`: i with `i%5 != 4` is a household (`organization_name` `<surname of person 4i mod Persons> household`, members persons `4i … 4i+3`), else type `religious`, `company`, `school`, `military`, `club` by turns, name `Org<letters(i)>`, 3 members drawn with `IntN`. Every membership has `membership_role` `member`. `HouseholdMembers` extends organization 0 as today.

`realisticShape` sets Persons, Generations 10, Places `persons−1`, Organizations `persons*10/13`, LocatedShare 0.8, DeathShare 0.2, Dates, `TreeRoot`. `busyPlaceShape` sets Persons, LocatedShare 1, Dates and nothing else.

Ids: `databasetest.BenchID(0xB0, base+n)` with one base per row kind, a million apart, refs through `benchRef` with a prefix per kind (`PLC`, `PER`, `EVT`, `PAR`, `LOC`, `REL`, `ORG`, `MBR`, `PRL` for place relationships).

`newLargeFixtureWith(t, persons, o)`: `persons = projectPersons(persons)`; shape from `o.Shape` (nil: `realisticShape`) with `filed[0]` as `treeRoot`; the rest as today (Source A, the one-place Source's 30 births at the city, `other`). `largeFixture` comments drop "6,000 filed events".

`TestBusyPlaceWriteBudgets`: `newLargeFixtureWith(t, busyPlaceEvents, largeOptions{Shape: busyPlaceShape})`, then the seven subtests moved verbatim from `TestLargeSourceBudgets` with their constants, in the same order.

`TestListMergeMatchesReload` is a table over two projects: `realistic` (`newLargeFixture(t, 4000)`) and `busy place` (`newLargeFixtureWith(t, busyPlaceEvents, largeOptions{Shape: busyPlaceShape})`), each running `listWrites` as today. `BenchmarkListRowsOfWrite` drops `Households: 2000`.

`TestHouseholdBudgets` cases: "the project's households" (`largeOptions{}`) and "a household of 500 members, the map's Scale" (`largeOptions{HouseholdMembers: 500}`).

### FFI

None — no RPC.

### macOS

None — no client change.

### Strings

None — no user-facing copy.

## 7. Steps

**STEP-1 — The generator in the dogfood shape**
Files: `core/database/promotealign/bench_test.go`.
Do: rewrite `catalogShape` and `bulkCanon` per §6; add `realisticShape`, `busyPlaceShape`, `bulkFamilies`; delete `largeShape`, `bulkTree`, `treeIDs`; `benchShape` per D-9.
Check: `CGO_ENABLED=1 PROVENENCIA_NO_SYNC=1 go vet -tags fts5 ./core/database/promotealign/` passes.

**STEP-2 — The fixture builds it; verify mode builds it small**
Files: `perf_test.go`, `listmerge_test.go`.
Do: `projectPersons`, `largeOptions.Shape`, delete `largeOptions.Households` and `skipInVerifyMode` (and its four calls); `TestHouseholdBudgets` cases per §6. Extend `TestLargeSourceBudgets/fixture` to log handle counts by kind, the city's share of located events and the deepest pedigree, and fail outside AC-1.1/AC-1.2 (in verify mode the counts scale with `projectPersons`).
Check: `go test -tags fts5 -run 'TestLargeSourceBudgets/fixture' -v ./core/database/promotealign/` passes and logs the counts.

**STEP-3 — Busy-place writes on their own project**
Files: `perf_test.go`.
Do: `busyPlaceEvents`, `TestBusyPlaceWriteBudgets` per §6; remove the seven subtests and their constants' old comments from `TestLargeSourceBudgets` (constants move with them).
Check: `go test -tags fts5 -run TestBusyPlaceWriteBudgets -v ./core/database/promotealign/` runs every subtest; record the figures.

**STEP-4 — Warm queries on the small test**
Files: `memo_test.go`, `perf_test.go`.
Do: `TestProposeWarmIssuesNoQuery` also counts SELECTs with `databasetest.CountSelects` around the warm proposal and wants 1 (`MAX(revision)`); delete `TestLargeSourceBudgets/warm queries`.
Check: `go test -tags fts5 -run TestProposeWarmIssuesNoQuery ./core/database/promotealign/` passes.

**STEP-5 — List merge on both projects**
Files: `listmerge_test.go`.
Do: per §6.
Check: `go test -tags fts5 -run TestListMergeMatchesReload -v ./core/database/promotealign/` passes; record W2, W4, W5 on both projects.

**STEP-6 — Budgets on the new projects**
Files: `perf_test.go`, `listmerge_test.go`.
Do: run `scripts/check-pr.sh` and collect each city figure from its `go-test` log. Apply D-7 to `budgetLocateAtCity`, `budgetUnpromoteAtCity`, `budgetDeleteLocationAtCity`, `budgetSetLabelAtCity`, `ceilingListRowsAtCity` (from the busy-place project's W2, W4 and W5; the realistic project's W2, W4 and W5 keep using it). Each restored constant's comment says: restored by S18-41 on a place of 2,000 events, the figure measured, and drops "S18-40 brings it back down". Every other budget is left as it is.
Check: `scripts/check-pr.sh` go-test passes.

**STEP-7 — Verify run**
Files: none.
Do: `time env CGO_ENABLED=1 PROVENENCIA_NO_SYNC=1 PROVENENCIA_GRAPH_VERIFY=1 go test -tags fts5 -count=1 ./core/database/promotealign/`.
Check: passes, under 4 minutes alone (AC-2.2); record the time and the normal-mode package time beside the 217 s baseline.

**STEP-8 — Baselines and cited figures**
Files: `docs/catalog-caches.md`, `core/database/conclusionsummaries/placechains.go`, `core/matchregistry/kinship.go`, `docs/matching-model.md`.
Do: run `go test -tags fts5 -run '^$' -bench BenchmarkCacheSizes -benchtime 1x ./core/database/promotealign/`; replace the size column at 4,000 / 16,000 and the sizes line (machine, date, "the realistic project, S18-41"). From the `inputs match isolated composition` log, rewrite the `maxInputKeysPerCall` comment's figures; from `TestLargeSourceBudgets` and `TestProposeKinshipShapes` logs, the `MaxChainWork` "copies 4" figure in both places. Values of both constants stay.
Check: `go test -tags fts5 ./core/catalogsession/ -run TestCacheDocListsEveryEntry` passes.

**STEP-9 — Docs**
Files: `.cursor/rules/go-tests.mdc`, `docs/catalog-caches.md` (verify paragraph), `scripts/check-pr.sh` (header), `completed.md`, `deployment-plan.md` (S18-41 and S18-40 rows, S18-40 scope entry), this plan.
Do: say every test runs in verify mode, where `newLargeFixtureWith` builds 1,000 persons; per the Definition of done.
Check: `python3 scripts/check-plan-docs.py docs/deployment-plan/spike-18/prs/S18-41-realistic-timing-project.md` and `scripts/check-guidance-names.py` pass.

Commits: one per behavior. The subject is one full imperative sentence ending in a period ("Build the Promote timing project in the dogfood shape.").

## 8. Tests

| ID | Layer | File · test | Case: input → expected | Covers |
| --- | --- | --- | --- | --- |
| T-1 | Go | `perf_test.go` `TestLargeSourceBudgets/fixture` | 4,000 persons → counts within ±10% of D-1; city 5–15% of located events and the busiest; pedigree 10 deep | AC-1.1, AC-1.2 |
| T-2 | Go | `perf_test.go` `TestLargeSourceBudgets/fixture verifies` | Every kind loaded → `Verify` nil | AC-1.3 |
| T-3 | Go | `perf_test.go` `TestBusyPlaceWriteBudgets` *(new)* | Seven writes at a place of 2,000 events → each within its ceiling | AC-3.1, D-6, D-7 |
| T-4 | Go | `listmerge_test.go` `TestListMergeMatchesReload` | Both projects, W1–W6 → merge equals reload; ceilings | AC-3.2 |
| T-5 | Go | `memo_test.go` `TestProposeWarmIssuesNoQuery` | Warm proposal → 0 graph queries, 1 SELECT | D-8 |
| T-6 | Go | the five tests of AC-2.1, verify mode | Run, pass, < 4 min | AC-2.1, AC-2.2, D-5 |

Must stay green: everything `scripts/check-pr.sh` runs. Most likely to break: `TestSameGraphBudgets` and `TestHouseholdBudgets` (new candidate counts), `TestLargeSourceBudgets/the view reads…` (< 1,500 handles).

## 9. Definition of done

```
- [ ] Every AC in §2 is true: test name or command output for each
- [ ] Every T-# in §8 exists and passes
- [ ] scripts/check-pr.sh prints check-pr: PASS (gofmt, go vet, go test, go-verify, Xcode tests with no Swift warning, catalog and plan-doc checks)
- [ ] No Out line was implemented; no code outside §4 / §6 was refactored
- [ ] New user-facing copy: none
- [ ] Sweep: skipInVerifyMode, largeShape, bulkTree, treeIDs, Households (catalogShape, largeOptions), TreeGenerations rg'd across .agents/, .cursor/rules/, docs/*.md with no hit left; scripts/check-guidance-names.py passes
- [ ] Rules this plan bends: none
- [ ] UI: none
- [ ] Version bump: none
- [ ] This plan: Status → Landed in #N (date); a Landed note lists every difference from the plan
- [ ] deployment-plan.md: S18-41 row Landed; S18-40 row Descoped with a dated line in its scope entry if D-7 restored all, else its "Ships." names the figures; completed.md: one short paragraph
- [ ] catalog-caches.md, go-tests.mdc, check-pr.sh header no longer say the large tests skip verify mode
- [ ] PR description: the D-1 counts, the city figures before and after (§4 baseline), normal and verify package times, BenchmarkCacheSizes output
```

## 10. Manual check

None in the app — nothing the app runs changes.

1. Rerun STEP-7's command; read T-1's logged counts.
2. AC-2.3: `rg skipInVerifyMode` prints nothing.
3. AC-3.3: `rg "S18-40 brings|S18-41 and S18-40 set|S18-41 sets it" core` prints nothing.

## 11. Risks and stop conditions

| Risk | Mitigation |
| --- | --- |
| A bigger 16,000-person project grows normal time | STEP-7 records it; stop condition below |
| Families change Promote's candidates, so a budget moves | Budgets keep their values; a failure stops |
| A city figure under load is noisy | D-7 reads it under `check-pr.sh`, as S18-27 did |

**Stop and report if:**

- A city figure does not fit D-7: report every figure; set nothing.
- Any other budget fails on the new project in normal mode: report the test, figure and budget; do not raise it.
- `Verify` fails on a project or after a write in verify mode: report the test, write and message (a production mismatch is the user's call, as in S18-27).
- The verify-mode package takes 4 minutes or more alone, or the normal-mode package grows more than 10% over the same machine's baseline: report the per-test times.
- T-1's counts fall outside AC-1.1 or AC-1.2 with the generator as §6 specifies it.

## 12. Open questions

None.

## 13. PR

**Title:** S18-41 — The Promote timing project looks like real data
**Body:** objective in one sentence; the D-1 counts; the busy-place figures and which ceilings D-7 restored; S18-40's outcome; verify and normal package times; deviations; `Plan: docs/deployment-plan/spike-18/prs/S18-41-realistic-timing-project.md`.
