# S18-41 — The Promote timing project looks like real data

**Status:** Landed in #1161 (2026-12-05)
**Spike / slice:** Spike 18 · Batch 8 — Cache self-checks
**Map row:** [`../deployment-plan.md`](../deployment-plan.md#pr-map)
**Brief:** — (no chrome change: Go test fixtures, test budgets and docs only)
**Board:** —
**Depends on:** S18-27 (landed [#1157](https://github.com/Jake-Robins-Studios/provenencia/pull/1157))
**Blocks:** S18-40Q, S18-42
**Branch:** `s18-41-realistic-timing-project`
**Version bump:** none — test code and docs only, no behavior change ([`docs/versioning.md`](../../../versioning.md))
**Skills to load:** [`add-match-rule`](../../../../.agents/skills/add-match-rule/SKILL.md) (the `decided:` budget comments in `core/database/promotealign`, the `MaxChainWork` comment)
**Rules that bind:** `.cursor/rules/go-tests.mdc` (table-driven; the verify-mode paragraph STEP-9 rewrites)
**Context:** [S18-27 ship log](S18-27-cache-verify-gate.ship.md) (user decisions 2–4), [`catalog-caches.md`](../../../catalog-caches.md), [`docs/ideas/performance-tests.md`](../../../ideas/performance-tests.md) ("Fixtures at Scale"), working rule (Batch 8) "Verify covers every cache and is a gate", bar 16
**Landed:** as planned and amended. `maxInputKeysPerCall` stays 250,000 although the largest 500-row call now holds 7,271 keys on the nested-place project (50 times is 363,550); the comment states the figure (about 34 times the largest call) and the user kept the value (STEP-8, repeated in STEP-10). Writes at the country at 16,000 persons (worst of three alone, D-17): promote a card named as the country 66 ms, 1 row, ceiling 200 ms; promote a card with a new name 15.6 s, 40,282 rows, ceiling 38.9 s; promote a town under it 728 ms, 2,525 rows, ceiling 1.9 s; add an observation to a card promoted into it 17.2 s, 40,285 rows, ceiling 43.1 s. `budgetOnePlaceCold` and `budgetOnePlaceWarm` are 1 s and 750 ms (391 / 304 ms worst of three alone at 2,000 events; user, 2026-12-05, review round 1), not D-7's "keep their values". The warm proposal at a busy place (≈300 ms) went to S18-42.
**Planned:** 2026-12-05 against `main` @ `673afbcf3`
**Review:** [`S18-41-realistic-timing-project.review.md`](S18-41-realistic-timing-project.review.md) — Fits with changes, Ready with changes; 2 rounds plus amendment round A1, no open blocker
**Amended:** 2026-12-05 three times (round-0 stop; user round 1, nested places; user round 2, promoting into the country), per the [ship log](S18-41-realistic-timing-project.ship.md). STEP-1 to STEP-11 are done at `2a7ec9a6d`. §4 rows those steps changed are expected false.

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

Promote's timing project stops being an artefact, and the large-project tests join the verify gate again. Today `bulkCanon` writes one city holding 6,000 of 8,000 events, 51 places, a perfect 12-generation tree beside the persons, and households only; nine of `TestLargeSourceBudgets`' timed actions are cost at that one city; and the four large-project tests skip verify mode because every commit there verifies ~43,000 loaded handles. This PR rebuilds the project in the dogfood project's shape (user, 2026-12-05), moves the busy-place actions to a project that holds only the busy place at its Scale size, runs every project at 500 persons in verify mode, sets the busy-place ceilings from the measured figures, and times the research label at a niche place.

**Why now.** S18-27 left the four tests outside the gate and four ceilings raised for an artefact; S18-40Q and S18-42 start from these figures.

**What stays.** Every production file, and every budget value except D-7's ceilings and D-14's new one.

## 2. User stories

**US-1.** As a contributor, when I read a Promote budget, it was measured on a project shaped like a researcher's.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-1.1 | `newLargeFixture(t, 4000)` in normal mode | `bulkCanon`'s log line gives counts within ±10% of 4,000 persons, 6,150 events, 4,000 places, 285 organizations |
| AC-1.2 | The same log line | The city holds 5–15% of the bulk events located, more than any other place; 84–90% of events are located; the deepest filed pedigree is 10 generations |
| AC-1.4 | The same log line (D-16) | The country has 65–85% of located events at or below it; 40–70% of located events sit at a place that has places below it; the deepest place chain is 3 levels above its place |
| AC-1.3 | The same project | `Graph.Verify` passes after every kind is loaded (`fixture verifies`, unchanged) |

**US-2.** As a contributor, when the gate runs in verify mode, the large-project tests run in it.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-2.1 | `PROVENENCIA_GRAPH_VERIFY=1 go test -tags fts5 ./core/database/promotealign/` | `TestLargeSourceBudgets`, `TestListMergeMatchesReload`, `TestSameGraphBudgets`, `TestHouseholdBudgets` and `TestBusyPlaceBudgets` run (none skips) and pass; their projects have 500 persons and no budget is checked (`databasetest.WithinBudget`) |
| AC-2.2 | The same run, alone, on the implementer's machine | Under 4 minutes |
| AC-2.3 | `rg skipInVerifyMode` | No hit |

**US-3.** As a contributor, when a write or a proposal at a busy place gets slower, a test on that place fails, with a ceiling set at the Scale.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-3.1 | `TestBusyPlaceBudgets`, normal mode, a place holding 2,000 events | The one-place proposals (cold, warm), join, locate, unpromote, delete a location, second part_of, clear the portrait and set a research label each pass their ceiling (D-7) |
| AC-3.2 | `TestListMergeMatchesReload` on both projects | Every write's merged lists equal a fresh reload; each write passes its ceiling (D-7) |
| AC-3.3 | `rg "S18-40 set it again\|S18-41 sets it\|valid large fixture" core` | No hit; each D-7 ceiling's comment names this PR's figure |
| AC-3.4 | `TestLargeSourceBudgets/set a research label on a niche place`, normal mode, a place holding 30 located events | Passes `budgetSetLabelAtNichePlace` (D-14) |
| AC-3.5 | `TestLargeSourceBudgets/at 16,000 persons`, normal mode | "promote a card into the country", "promote a card with a new name into the country", "promote a town under the country" and "add an observation to a card promoted into the country" each log their time and touched ids and pass their ceiling (D-17) |

## 3. Scope

| In | Covered by |
| --- | --- |
| The generator in the dogfood shape, the fixture on it, a smaller project in verify mode, `skipInVerifyMode` gone (D-1 to D-5, D-9, D-10) | STEP-1, AC-1.1 to AC-2.3 |
| The nine busy-place actions move to `TestBusyPlaceBudgets` (D-6) | STEP-2, AC-3.1 |
| `warm queries` moves into `TestProposeWarmIssuesNoQuery` (D-8) | STEP-3 |
| `TestListMergeMatchesReload` runs on both projects | STEP-4, AC-3.2 |
| The generator at the dogfood figures; 500 persons in verify mode (D-1, D-3, D-5) | STEP-5, AC-1.1, AC-1.2 |
| Busy-place ceilings by D-7; the niche-place label (D-14); every other budget passes unchanged; comments say the new figures | STEP-6, AC-3.3, AC-3.4 |
| Verify-mode run inside the package timeout | STEP-7, AC-2.2 |
| `BenchmarkCacheSizes` baselines; `maxInputKeysPerCall`'s figures | STEP-8 |
| Docs that name the old fixture or the skip | STEP-9 |
| Places nested to the dogfood depth under one country (D-16) | STEP-10, AC-1.4 |
| Writes at the top of the tree timed at the Scale (D-17) | STEP-11, AC-3.5 |

| Out | Home |
| --- | --- |
| A cheaper re-read at a busy place (locate, unpromote, delete, W2) | S18-40Q |
| A cheaper research-label edit at a busy place | not planned (labels go on niche places, user, 2026-12-05) |
| A cheaper write at the top of the tree | decided after STEP-11's figures (user) |
| Children taking a parent's surname, and other name realism | not planned |
| Shared timing helpers, retries; one writer for `Canon` and `bulkWriter` | [`docs/ideas/performance-tests.md`](../../../ideas/performance-tests.md) |
| The `MaxChainWork` comment's "copies 4" (S13-29's measurement; nothing logs it) | not planned |
| Renaming the `*City` benchmarks | not planned |
| Timing fixtures outside `promotealign` | not planned |

## 4. Current state

All in `core/database/promotealign/` unless a path is given.

| Area | Where | Today |
| --- | --- | --- |
| Shape | `bench_test.go` `catalogShape`, `largeShape`, `benchShape`, `benchName` | City events round-robin over `Cities`; `TownEvents` over 50 towns |
| Writer | `bench_test.go` `bulkCanon`, `bulkWriter`, `treeIDs`, `bulkTree`, `householdOrgBase`, `idOf`, `termOf` | Entity ids from caller-chosen bases (100 … 6,000,000); association blocks written out four times; ~30 vocabulary ids read ahead; `bulkTree` adds 4,095 persons outside `Persons` |
| Fixture | `perf_test.go` `largeFixture`, `newLargeFixture`, `largeOptions` (`AsOfShare`, `Households`, `HouseholdMembers`), `newLargeFixtureWith` | Builds `largeShape` |
| Skip | `perf_test.go` `skipInVerifyMode`, first line of the four tests | S18-27's stopgap |
| Busy actions | `perf_test.go` `TestLargeSourceBudgets` subtests "births at one place cold" through "set a research label on the city", and their constants `budgetOnePlaceCold` … `budgetSetLabelAtCity` | Cost at one entity, timed on the whole project |
| Warm queries | `perf_test.go` `TestLargeSourceBudgets/warm queries`; `memo_test.go` `TestProposeWarmIssuesNoQuery` | The small test checks zero graph queries, not the one SELECT |
| List merge | `listmerge_test.go` `TestListMergeMatchesReload`, `listWrites`, `listWrite.ceiling`, `ceilingListRowsAtCity` (750 ms, W2 W4 W5), `ceilingListRowsOfWrite` (30 ms) | One project, `Households: 2000` |
| Households | `perf_test.go` `TestHouseholdBudgets` | `Households: 2000`; household 0 named `lf.surname + " household"` |
| Benchmarks | `bench_test.go` `BenchmarkProposeColdCity`, `BenchmarkProposeWarmCity`, `BenchmarkProposeAfterCommit` (`benchShape`), `BenchmarkCacheSizes`, `BenchmarkListRowsOfWrite` | — |
| Cited figures | `core/database/conclusionsummaries/placechains.go` `maxInputKeysPerCall` comment | Quotes the old fixture's 500-row call |
| Docs | `docs/catalog-caches.md` (verify paragraph, sizes line, size columns); `.cursor/rules/go-tests.mdc` line 11; `scripts/check-pr.sh` header line 20; `docs/promote-graph-alignment.md` line 242 (cites `warm queries`); `docs/ideas/performance-tests.md` lines 13, 33 (`largeShape`) | Name the skip, the old subtest or the old shape |

Baseline (4 vCPU Linux, the four tests alone, normal mode): package 217 s; locate at the city 2.07 s (over its 2 s), unpromote 1.95 s, delete 1.91 s, research label 3.27 s, one-place cold/warm 1.45/1.18 s, W2/W4/W5 118/287/252 ms. `Graph.Verify` with every kind loaded on today's 4,000-person project: 3.6 s (43,241 handles); on a bulk-only project 45–55 µs a handle.

**Precedent.** `TestMatchIndexApplyFanOut` (`perf_test.go`): cost at one entity on a small catalog, with named ceilings. `graphcachetest.Canon.Link` (`core/database/graphcache/graphcachetest/graphcachetest.go`): one association writer the new `bulkWriter.assoc` copies in shape. S17-07 extended `catalogShape` and `largeOptions` the way this PR rewrites them.

## 5. Decisions

| ID | Decision | Why | Rejected |
| --- | --- | --- | --- |
| D-1 | Per person: ≈1.54 events (a birth each, a death for one in five, a marriage per couple with a child), 1 place, 1/14 organization | Dogfood `robins-family`: 135 persons, 202 events, 135 places, 10 organizations (user, 2026-12-05) | — |
| D-2 | 10 generations (user, 2026-12-05); a person after the first generation has filed parents with probability 0.75; the tree root's pedigree is complete | A real pedigree thins; the root keeps a 10-deep walk for Source A | The perfect 12-generation tree |
| D-3 | 0.87 of events located (dogfood 87%), by Zipf (exponent 1) over the places with the city first (D-16; user, 2026-12-05) | At the dogfood's 94 places Zipf gives the top five 44.5% of located events; the dogfood's hold 43.2% | Fixed shares for a few broad places |
| D-4 | 4 organizations in 5 are households of 4 consecutive persons, named for the first one's surname; the rest five other types with 3 members | Keeps `TestHouseholdBudgets`' naming; adds other kinds | Households only |
| D-5 | Verify mode builds every project `newLargeFixtureWith` makes at 500 persons, whatever was asked (user, 2026-12-05) | Verify costs per commit × loaded handles; 1,000 persons took 5:37; budgets are not checked there | 1,000 persons; a longer limit |
| D-6 | Cost at the busy place is timed on a busy-place project: `realisticShape` with every event a birth at the city, `busyPlaceEvents` = 2,000 persons: a country-level place at the Scale (§6 Scale; user, 2026-12-05) | That cost is the place's events, not the catalog's | The realistic project, whose city is ≈600 at 4,000 persons |
| D-7 | Busy-place ceilings (user, 2026-12-05), each above 1.5× the worst of three alone: `budgetLocateAtCity` 1 s (635 ms), `budgetUnpromoteAtCity` 900 ms (586 ms), `budgetDeleteLocationAtCity` 750 ms (472 ms), `budgetSetLabelAtCity` 2 s (1,282 ms), `ceilingListRowsAtBusyPlace` *(new)* 150 ms for W2 (40.7 ms alone, 72.9 ms in the D-13 suite; user, 2026-12-05), `ceilingListRowsAtCity` 250 ms for W4, W5 (129, 65.9 ms). The other busy-place budgets keep their values; the D-13 suite in one run passes with them | Measured in round 0 on this branch; S18-40Q brings locate, unpromote and delete under 500 ms and W2 back to `ceilingListRowsOfWrite`, deleting `ceilingListRowsAtBusyPlace` | The pre-S18-27 ceilings (none of the four fit) |
| D-8 | `warm queries`' SELECT count joins `TestProposeWarmIssuesNoQuery`; the subtest goes. The read-only whole-project checks stay | Reads cost nothing per commit in verify | — |
| D-9 | One shape constructor, `realisticShape`; a variant is an edit (`largeOptions.Shape`); `benchShape` is `realisticShape` too | One place sets a shape's plumbing | A constructor per project |
| D-10 | Everything draws from `shape.Rand` in §6's order, except the as-of choice (its own `rand.NewPCG(3, 4)`, as today) | Same seed, same project | — |
| D-11 | `bulkWriter` mints ids and refs from counters, resolves vocabulary from `c.Graph().Vocabulary()` taken once before `NewScaleSeed`, and writes every association through one `assoc` | One id scheme, the app's own vocabulary cache; a new kind is one call | Nine id bases, read-ahead locals, hand SQL |
| D-12 | The project's figures are logged by `bulkCanon`, not asserted; AC-1.1/AC-1.2 are checked once and go in the PR body | Values of a fixed seed (user's standing preference: no lasting tests for fixed values) | A failing `fixture` assertion and a pedigree walk |
| D-13 | On Linux, the gate's Go steps are `CGO_ENABLED=1 PROVENENCIA_NO_SYNC=1 go test -tags fts5 ./api/... ./core/...`, then the same with `PROVENENCIA_GRAPH_VERIFY=1`; `scripts/check-pr.sh` PASS is on the user's Mac (it runs Xcode) | The script has no per-step selector | — |
| D-14 | The research label is timed at a niche place: `TestLargeSourceBudgets/set a research label on a niche place`, the last subtest, files `f.Place(lf.onePlace, lf.pageArt, "Farm")`, promotes it, calls `lf.locatedBirths(farm, 30)`, then times `canonicalentitiestest.SetLabel` with the city label subtest's `Fastest(3)` loop (labels `"Farm "+letters(n)`) against `budgetSetLabelAtNichePlace` = 500 ms | A label goes on the family farm, not a country (user, 2026-12-05); the dogfood's residence holds 27 events | Timing it only at the busy place |
| D-16 | Places nest to the dogfood depth (user, 2026-12-05): of `Places`, 16% roots (root 0 the country), 18% provinces, 29% sites, the rest towns; seven provinces in eight part_of the country, the eighth part_of another root; each town part_of a province; the first 8 sites part_of the City, the rest part_of a town; the City part_of province 0 (§6 step 1). An event's place is drawn by Zipf over the City then a `Perm` of the other places | City, state, country is the norm; a fourth level (a hospital below, a county between) is common (user, 2026-12-05). Dogfood: depth 0–4 (22/24/47/39/3 places), "Country" above 131 of 176 located events, 104 of 176 at a place with places below | Towns under regions only |
| D-17 | At 16,000 persons, four writes at the country are timed (§6 Tests): promoting a new card into it, named as the country is and with a name new to it (the frequent write; user, 2026-12-05), promoting a town filed part_of it, and adding a toponym observation to a card already promoted into it. Ceiling 2.5× the worst of three alone, rounded up to the next 100 ms; each comment gives the figure and the touched ids | A write under a country can reach 74% of the project (dogfood); no test measured it | A stop above a fixed figure: the user decides the follow-up from the figures |
| D-15 | `TestLargeSourceBudgets/at 16,000 persons`' warm ratio check is 2.5× the 4,000 figure (`5*warm4/2`), with a `decided:` comment (user, 2026-12-05): the full package run read 2.32×, alone 1.42× | A fast test; the 16,000 figure drifts with what ran before it | Alternating the two measurements |

**Rules this plan bends.** None. The `skipInVerifyMode` exception in `go-tests.mdc` and `catalog-caches.md` ends as written ("until S18-41").

## 6. Design

### Codebase fit

| New *(this PR adds)* | Kind | Closest existing | Why not reuse or extend it |
| --- | --- | --- | --- |
| `catalogShape` fields `Generations`, `Places`, `Organizations`, `LocatedShare`, `DeathShare` *(new)*; `Cities`, `CityEvents`, `Towns`, `TownEvents`, `Households`, `TreeGenerations` go | struct | `catalogShape` | Extended in place |
| `realisticShape(r *rand.Rand, name func(int) string, treeRoot string, persons int) catalogShape` *(new)* | func | `largeShape` | Replaces it |
| `busyPlace(s catalogShape) catalogShape` *(new)*: `Generations`, `Places`, `Organizations`, `DeathShare` 0, `LocatedShare` 1 | func | — | The D-6 edit |
| `busyPlaceEvents` = 2000 *(new)* | const | — | — |
| `largeOptions.Shape func(catalogShape) catalogShape` *(new)*; nil changes nothing. `largeOptions.Households` goes | field | `largeOptions` | — |
| `projectPersons(n int) int` *(new)*: n, or 500 in verify mode (D-5) | func | `skipInVerifyMode` | Replaces it |
| `bulkWriter.vocab graphcache.Vocabulary` *(new field)*; `bulkWriter.entity(typeKey, refPrefix string) []byte` (changed: mints; type from `TypeIDsByKey()`), `bulkWriter.prop(key)` (`PropertyID(key, vocabkey.OriginProvenencia)`), `bulkWriter.termOf(propKey, termKey)` (the provenencia `VocabTerm` with that `PropertyKey` and `Key`), `bulkWriter.assoc(typeKey, refPrefix string, ends map[string][]byte, termProp, termKey string) []byte` *(new)* | methods | `graphcachetest.Canon.Link`, `bulkWriter` counters | D-11 |
| `bulkFamilies` *(new)* | func | `bulkTree` | Replaces it |
| `TestBusyPlaceBudgets` *(new)* | test | `TestMatchIndexApplyFanOut` | One busy entity, named ceilings |
| `budgetSetLabelAtNichePlace` *(new)*, its subtest in `TestLargeSourceBudgets` | const, subtest | `budgetSetLabelAtCity` | D-14 |
| `ceilingListRowsAtBusyPlace` *(new)* | const | `ceilingListRowsAtCity` | W2 only; S18-40Q deletes it (D-7) |
| `(lf largeFixture) locatedBirths(place subjects.Subject, n int) (events, locations []subjects.Subject)` *(new)*: n births on `lf.onePlace`/`lf.pageArt`, each promoted and located at place | method | the setup loops of "unpromote an event at the city" and "delete a location at the city" | Third copy (D-14); those two subtests call it with `lf.citySubject`, 3 |

**Builds on.** `graphcache.Vocabulary` (`core/database/graphcache/vocab.go`), `evidencegraphstest.ScaleSeed`, `zipfNames`/`cumulativeZipf`, `fixtureDate`, `databasetest` timing helpers, `listWrites`.
**Deletes.** `largeShape`, `bulkTree`, `treeIDs`, `householdOrgBase`, `idOf`, `termOf`, the read-ahead vocabulary block, `skipInVerifyMode`, `largeOptions.Households`, the nine busy subtests in `TestLargeSourceBudgets`, `TestLargeSourceBudgets/warm queries`, the "S18-40 brings it back down" comments.
**Next adds.** S18-40Q times its fix on `TestBusyPlaceBudgets`; a fixtures-at-Scale package ([idea](../../../ideas/performance-tests.md)) starts from `realisticShape` and `bulkWriter.assoc`.

### Reach

None — test code only.

### Scale

At the map's Scale (16,000 persons) the realistic project is ≈16,000 persons, 24,600 events, 16,000 places, 1,140 organizations and their associations (≈150,000 handles), built by `TestLargeSourceBudgets/at 16,000 persons`, `TestSameGraphBudgets/persons=16000` and the benchmarks. 87% of events are located (≈21,400); the city, Zipf rank 1 of ≈16,000, holds ≈9.7% (≈2,090), the size of a country-level place in a tree that size, hence `busyPlaceEvents` = 2,000. Verify mode at 1,000 persons took 5:37 for the package; its cost tracks loaded handles, so 500 persons is about half.

### Edges

- **Assumptions.** `bulkCanon` writes every row before one `RecomputeReported`, so a link may name a handle written later. Household names read person `4i`'s surname, so every name is drawn before organizations. The tree root is person `Persons−1`, in the youngest generation.
- **Neighbors.** On the realistic project the city already has a `part_of` to province 0: W4 adds its second, and the 30 one-place births sit beside ≈600 bulk events. On the busy-place project the city has no `part_of`: "second part_of from the city" mints the first as today, and W4 files the first.
- **Removed inputs.** None — no rule changes.
- **Real data.** `bulkCanon`'s log line covers the whole generated project (D-12).
- **Untrusted size.** None — the app does not read this data.

### Schema

None — no catalog change.

### Go core

None in production. Test code in `core/database/promotealign`.

**`bulkWriter` (D-11).** `entity(typeKey, prefix)` mints `databasetest.BenchID(0xB0, n)` from one counter and the ref `benchRef(prefix, k)` from a counter per prefix, files the Subject and claim as today, and returns the id. `assoc` is `entity` plus one `link` per end (in sorted end-key order) and the term when `termProp` is set, as `Canon.Link`; `link` keeps mapping the city handle to its Subject. The Zipf draws use `(&zipfNames{r: shape.Rand}).draw`. Prefixes: `PLC`, `PER`, `EVT`, `PAR`, `LOC`, `REL`, `PRL`, `ORG`, `MBR`. Kinds and keys: `location` (`event`, `place`), `participation` (`person`, `event`; `role`), `relationship` (`person` the parent, `related_to` the child; `relationship_type` `parent`), `place_relationship` (`from`, `to`; `place_relationship_type` `part_of`), `organization_membership` (`person`, `organization`; `membership_role` `member`).

**`bulkCanon` order**, every draw from `shape.Rand` (D-10). P = `Persons`, G = `Generations`.

1. Places (D-16), N = `Places`. N = 0 writes no place besides the City and no `part_of`; the Zipf covers the City alone and the log line has no country figures. Otherwise `R = min(N, max(1, N*16/100))` roots (root 0 toponym `Country`, the rest `Root<letters(k)>`), `V = N*18/100` provinces (`Province<letters(k)>`), `S = N*29/100` sites (`Site<letters(k)>`), `T = N − R − V − S` towns (`Town<letters(k)>`). Province j `part_of` root 0 when `j%8 != 7` or `R == 1`, else root `1 + j mod (R−1)`; town k `part_of` province `k mod V`; site m `part_of` the City when `m < 8`, else town `m mod T`; the City `part_of` province 0. A level with no places is skipped and its children go to the level above (a town with no province is `part_of` root 0). Then `order = [City] + r.Perm` of the other places in creation order; the Zipf rank k is `order[k]`.
2. Persons `i = 0 … P−1`: name `shape.Name(i)` (always called), replaced by `TreeRoot` for `i = P−1` when set; generation `g = i*G/P` (0 when G is 0); birth year `1700 + 25g + IntN(25)`. Then, as today, a second loop draws each death year (birth + `20 + IntN(60)`).
3. Families (`bulkFamilies`, when G > 0). Couples of generation g are its persons at positions (2k, 2k+1) counted from its first person (the least i with `i*G/P == g`); an odd last person has no spouse. From generation G−1 down to 1, persons in index order: draw `Float64()`; the person has parents when it is below 0.75 or the person is forced (person P−1 is forced, and a forced person's parents are forced), and generation g−1 has a couple; then draw `IntN(couples)`. Each parent files a `relationship` from the parent to the child.
4. Events, persons in index order: the birth, then a death when `Float64() < DeathShare` (as-of per `AsOfShare`). Then the marriages, couples in order, one per couple with a child, both spouses `subject`, year = the first spouse's birth year + 25. Each event: its type, its date when `Dates` (`fixtureDate`), its participations (every tenth event a witness or an informant as today), then `Float64() < LocatedShare` and, when located, the place `order[k]` for k drawn from `cumulativeZipf(N+1, 1.0)` (step 1).
5. Organizations `i = 0 … Organizations−1`: `i%5 != 4` is a household (`<surname of person 4i mod P> household`, `household`, members `4i … 4i+3` mod P); else type `religious`, `company`, `school`, `military`, `club` by turns, name `Org<letters(i)>`, 3 members drawn with `IntN(P)`. `HouseholdMembers > 4` adds to organization 0 members `4 … HouseholdMembers−1` mod P.
6. `tb.Logf` one line: persons, events, places, organizations, events located, the city's located events and the busiest other place's, the deepest filed pedigree (generations up from person P−1); then `; country: <a> of <b> located at or below it, <c> at a place with places below, deepest chain <d> levels`, d over all places. `bulkCanon` returns the country's handle id, nil when N = 0 (`largeFixture.country` *(new)*).

**Shapes.** `realisticShape` sets `Persons`, `Name`, `Rand`, `Dates` true, `TreeRoot`, `Generations` 10, `Places` persons−1, `Organizations` persons/14, `LocatedShare` 0.87, `DeathShare` 0.2. `benchShape()` is `realisticShape(rand.New(rand.NewPCG(1, 2)), benchName, "", 20000)` with `Dates` false.

**Fixture.** `newLargeFixtureWith(t, persons, o)`: `persons = projectPersons(persons)`; shape `realisticShape(r, names.next-based Name, filed[0], persons)` with `o.AsOfShare`, `o.HouseholdMembers`, then `o.Shape` if set; the rest as today (Source A, the one-place Source's 30 births at the city, `other`).

**Tests at the country (D-17).** `promoteSubject(t, c, s) effects.Set` and `citeToponym(t, c, art, place subjects.Subject, text string) effects.Set` *(new)* in `listmerge_test.go` take over `promoteOf` and W5's body; W4 and W5 call them. In `TestLargeSourceBudgets/at 16,000 persons`, on `big`: `countrySubject := big.Place(big.other, big.otherA, "Country")`, `big.join(countrySubject, big.country)`; then four subtests. "promote a card into the country": for n = 1, 2, 3, file `big.Place(big.other, big.otherA, "Country")` untimed, then time `promoteInto(t, c, s, entityID) effects.Set` *(new)* into `big.country`. "promote a card with a new name into the country": the same with `"Old Country "+letters(n)`. "promote a town under the country": for n = 1, 2, 3, file `big.Place(big.other, big.otherA, "Town "+letters(n))` and its `PlaceRel(…, town, countrySubject, "part_of")` untimed, then time `promoteSubject`. "add an observation to a card promoted into the country": time `citeToponym` on `countrySubject` with `"Country "+letters(n)`, n = 1, 2, 3. Each logs `Fastest(3)` and the last write's `len(touchedIDs(set))`, then `WithinBudget` against `budgetPromoteIntoCountry` / `budgetPromoteNewNameIntoCountry` / `budgetPromoteUnderCountry` / `budgetObservationOnCountry` *(new)*. The worst of three is the largest `Fastest(3)` of `-count=3`; the ceiling is 2.5× it, rounded up to a multiple of 100 ms.

**Tests.** `TestBusyPlaceBudgets`: `newLargeFixtureWith(t, busyPlaceEvents, largeOptions{Shape: busyPlace})`, then the nine subtests moved from `TestLargeSourceBudgets` with their constants, in the same order. `TestListMergeMatchesReload` is a table over `realistic` (`newLargeFixture(t, 4000)`) and `busy place` (as above), each running `listWrites`; `BenchmarkListRowsOfWrite` drops `Households: 2000`. `TestHouseholdBudgets` cases: "the project's households" (`largeOptions{}`) and "a household of 500 members, the map's Scale" (`largeOptions{HouseholdMembers: 500}`).

### FFI

None — no RPC.

### macOS

None — no client change.

### Strings

None — no user-facing copy.

## 7. Steps

**STEP-1 — The project in the dogfood shape, small in verify mode**
Files: `bench_test.go`, `perf_test.go`, `listmerge_test.go`.
Do: §6 `bulkWriter`, `bulkCanon`, shapes and fixture; `projectPersons`, `largeOptions.Shape`; delete per Deletes (not yet the subtests), with their call sites: `Households: 2000` in `TestListMergeMatchesReload` and `BenchmarkListRowsOfWrite`, and the four `skipInVerifyMode` calls; `TestHouseholdBudgets` cases. Run `newLargeFixture(t, 4000)` once with `-v` and check AC-1.1 and AC-1.2 against the log line; keep the line for the PR body.
Check: `CGO_ENABLED=1 PROVENENCIA_NO_SYNC=1 go vet -tags fts5 ./core/database/promotealign/` passes; `go test -tags fts5 -run 'TestLargeSourceBudgets/fixture' -v ./core/database/promotealign/` passes and logs the line.

**STEP-2 — Busy-place actions on their own project**
Files: `perf_test.go`.
Do: `busyPlaceEvents`, `busyPlace`, `TestBusyPlaceBudgets` per §6; the nine subtests leave `TestLargeSourceBudgets`. Constants keep their values until STEP-6.
Check: `go test -tags fts5 -run TestBusyPlaceBudgets -v ./core/database/promotealign/` passes.

**STEP-3 — Warm queries on the small test**
Files: `memo_test.go`, `perf_test.go`.
Do: `TestProposeWarmIssuesNoQuery` counts SELECTs with `databasetest.CountSelects` around the warm proposal and wants 1 (`MAX(revision)`); delete `TestLargeSourceBudgets/warm queries`.
Check: `go test -tags fts5 -run TestProposeWarmIssuesNoQuery ./core/database/promotealign/` passes.

**STEP-4 — List merge on both projects**
Files: `listmerge_test.go`.
Do: per §6.
Check: `go test -tags fts5 -run TestListMergeMatchesReload -v ./core/database/promotealign/` passes.

**STEP-5 — The dogfood figures**
Files: `bench_test.go`, `perf_test.go`.
Do: `realisticShape` per §6 Shapes (D-1, D-3); `projectPersons` per D-5; doc comments that say 1,000 persons, 10/13 or 0.8 say the new values, and `busyPlaceEvents`' says ≈2,090 (§6 Scale). Run `newLargeFixture(t, 4000)` with `-v` again, check AC-1.1 and AC-1.2, and keep the line for the PR body.
Check: STEP-1's two commands pass.

**STEP-6 — Ceilings and comments**
Files: `perf_test.go`, `listmerge_test.go`, `bench_test.go`.
Do: apply D-7 and D-14 with `locatedBirths`; W2's `listWrite.ceiling` is `ceilingListRowsAtBusyPlace`. Each D-7 constant's comment names S18-41, a place of 2,000 events and the figure; locate, unpromote, delete and `ceilingListRowsAtBusyPlace` name S18-40Q as what brings them down; `ceilingListRowsAtCity` cites S18-27 D-10 for W4 and W5 only; `budgetSetLabelAtCity` is a guard at a busy place, where labels are rare (user, 2026-12-05). Figures in rewritten comments come from STEP-5's log line. Rewrite the figures in every comment that names the old project: the busy-place constants (6,000 → 2,000), `largeFixture.onePlace`, `largeFixture.surname`, `TestLargeSourceBudgets`, `TestHouseholdBudgets`, `TestListMergeMatchesReload` and `catalogShape`/`largeOptions` `AsOfShare` doc comments, `benchShape`, `BenchmarkProposeColdCity`, `BenchmarkLargeSourcePropose`.
Check: `CGO_ENABLED=1 PROVENENCIA_NO_SYNC=1 go test -tags fts5 ./core/database/promotealign/` passes; then the D-13 Go suite passes.

**STEP-6b — The 16,000-person warm ratio**
Files: `perf_test.go`.
Do: D-15.
Check: STEP-6's check passes.

**STEP-6c — W2 under the suite's load**
Files: `listmerge_test.go`.
Do: `ceilingListRowsAtBusyPlace` = 150 ms per D-7; its comment gives both figures.
Check: the D-13 suite passes in normal mode.

**STEP-7 — Verify run**
Files: none.
Do: `time env CGO_ENABLED=1 PROVENENCIA_NO_SYNC=1 PROVENENCIA_GRAPH_VERIFY=1 go test -tags fts5 -count=1 ./core/database/promotealign/`, and the same without the verify variable.
Check: verify passes in under 4 minutes; normal is within 10% of the same machine's run at `main`: commit, `git switch --detach 673afbcf3`, run the normal command, `git switch s18-41-realistic-timing-project` (AC-2.2, stop conditions).

**STEP-8 — Baselines and cited figures**
Files: `docs/catalog-caches.md`, `core/database/conclusionsummaries/placechains.go`.
Do: `go test -tags fts5 -run '^$' -bench BenchmarkCacheSizes -benchtime 1x ./core/database/promotealign/`; replace only the numbers in the size cells at 4,000 / 16,000, keeping their prose (a row the benchmark does not measure stays), and the sizes line (`sysctl -n machdep.cpu.brand_string`, date, "the realistic project, S18-41"). Run `go test -tags fts5 -run 'TestLargeSourceBudgets/inputs_match' -v ./core/database/promotealign/`; the comment says the largest 500-row call holds the `LargestBatch` line's figure ("counts 1,000" and the whole-fixture clause go); the value stays. If 250,000 is not above 50 times that figure, report it and change nothing.
Check: `go test -tags fts5 ./core/catalogsession/ -run TestCacheDocListsEveryEntry` passes.

**STEP-9 — Docs**
Files: `.cursor/rules/go-tests.mdc`, `docs/catalog-caches.md`, `scripts/check-pr.sh` (header), `docs/promote-graph-alignment.md` (cite `TestProposeWarmIssuesNoQuery`), `docs/ideas/performance-tests.md` (`realisticShape`; under "Fixtures at Scale", one line: `bulkWriter` and `graphcachetest.Canon` could share one writer), `docs/deployment-plan/spike-18/completed.md`, `docs/deployment-plan/spike-18/deployment-plan.md`, this plan.
Do: every test runs in verify mode, where `newLargeFixtureWith` builds 500 persons; the rest per the Definition of done.
Check: `python3 scripts/check-plan-docs.py docs/deployment-plan/spike-18/prs/S18-41-realistic-timing-project.md` and `python3 scripts/check-guidance-names.py` pass.

**STEP-10 — Nested places**
Files: `bench_test.go`, `perf_test.go`, `listmerge_test.go`, `docs/catalog-caches.md`, `core/database/conclusionsummaries/placechains.go`.
Do: §6 steps 1, 4 and 6 (D-16); `catalogShape` and `Places` docs and `bulkCanon`'s say the levels; rewrite every comment and the `catalog-caches.md` places row that names regions. W4 and W5 on the realistic project keep `ceilingListRowsAtCity`; a failure is a stop. Run `newLargeFixture(t, 4000)` and the 16,000 fixture with `-v`; check AC-1.1, AC-1.2 and AC-1.4; keep both lines for the PR body. Rerun STEP-8 on the new project (sizes, the `LargestBatch` figures and the cap's comment, which states the new multiple; stop if 250,000 is under 10 times the new largest).
Check: STEP-6's check and the D-13 suite pass in both modes.

**STEP-11 — Writes at the country**
Files: `perf_test.go`.
Do: §6 Tests at the country (D-17). Measure the worst of three alone with `-count=3 -run 'TestLargeSourceBudgets/at_16'`, set the four ceilings, rerun STEP-7's two commands, and update the PR body (log lines, the four country figures with their touched ids, package times, sizes).
Check: the D-13 suite passes in normal mode; scripts/check-pr.sh PASS.

Commits: one per behavior. The subject is one full imperative sentence ending in a period ("Build the Promote timing project in the dogfood shape.").

## 8. Tests

| ID | Layer | File · test | Case: input → expected | Covers |
| --- | --- | --- | --- | --- |
| T-1 | Go | `perf_test.go` `TestLargeSourceBudgets/fixture` | 4,000 persons → `bulkCanon`'s line logged; checked once against AC-1.1/AC-1.2 | AC-1.1, AC-1.2, AC-1.4, D-12 |
| T-2 | Go | `perf_test.go` `TestLargeSourceBudgets/fixture verifies` | Every kind loaded → `Verify` nil | AC-1.3 |
| T-3 | Go | `perf_test.go` `TestBusyPlaceBudgets` *(new)* | Nine actions at a place of 2,000 events → each within its ceiling | AC-3.1, D-6, D-7 |
| T-4 | Go | `listmerge_test.go` `TestListMergeMatchesReload` | Both projects, W1–W6 → merge equals reload; ceilings | AC-3.2 |
| T-5 | Go | `memo_test.go` `TestProposeWarmIssuesNoQuery` | Warm proposal → 0 graph queries, 1 SELECT | D-8 |
| T-6 | Go | the five tests of AC-2.1, verify mode | Run, pass, < 4 min | AC-2.1, AC-2.2, D-5 |
| T-7 | Go | `perf_test.go` `TestLargeSourceBudgets/set a research label on a niche place` *(new)* | Label on a place of 30 located events → within 500 ms | AC-3.4, D-14 |
| T-8 | Go | `perf_test.go` `TestLargeSourceBudgets/at 16,000 persons` | Promote a card into the country, named as it is and with a new name; promote a town under it; add an observation to a card promoted into it → logged, within ceiling | AC-3.5, D-17 |

Must stay green: everything `scripts/check-pr.sh` runs. Most likely to break: `TestSameGraphBudgets`, `TestHouseholdBudgets` (new candidates), `TestLargeSourceBudgets/the view reads…` (< 1,500 handles).

## 9. Definition of done

```
- [ ] Every AC in §2 is true: test name or command output for each
- [ ] Every T-# in §8 exists and passes
- [ ] The D-13 Go suite passes in both modes; scripts/check-pr.sh prints check-pr: PASS on the user's Mac
- [ ] No Out line was implemented; no code outside §4 / §6 was refactored
- [ ] New user-facing copy: none
- [ ] Sweep: skipInVerifyMode, largeShape, bulkTree, treeIDs, householdOrgBase, TreeGenerations, catalogShape.Households, "warm queries" rg'd across .agents/, .cursor/rules/, docs/**/*.md (archive excluded) and core/ with no stale hit; scripts/check-guidance-names.py passes
- [ ] Rules this plan bends: none
- [ ] UI: none
- [ ] Version bump: none
- [ ] This plan: Status → Landed in #N (date); a Landed note lists every difference from the plan
- [ ] deployment-plan.md: S18-41 row Landed; completed.md: one short paragraph
- [ ] catalog-caches.md, go-tests.mdc, check-pr.sh header no longer say the large tests skip verify mode
- [ ] PR description: bulkCanon's log line at 4,000 and 16,000, the busy-place figures before (§4) and after, D-7's and D-14's ceilings, normal and verify package times, BenchmarkCacheSizes output
```

## 10. Manual check

None in the app — nothing the app runs changes.

1. Rerun STEP-7's two commands; read T-1's logged line.
2. AC-2.3: `rg skipInVerifyMode` prints nothing.
3. AC-3.3: `rg "S18-40 set it again|S18-41 sets it|valid large fixture" core` prints nothing.

## 11. Risks and stop conditions

| Risk | Mitigation |
| --- | --- |
| The 16,000-person project is about twice as big, so normal time grows | The busy actions leave it; STEP-7 measures; stop condition below |
| Families change Promote's candidates, so a budget moves | Budgets keep their values; a failure stops |
| A busy-place figure is noisy | D-7's ceilings are 1.5× the worst of three; the D-13 suite must pass with them |

**Stop and report if:**

- A D-7 or D-14 ceiling fails alone or in the D-13 suite: report the figure alone and loaded; do not raise it.
- Any other budget fails on the new projects in normal mode: report test, figure, budget; do not raise it.
- `Verify` fails on a project or after a write in verify mode: report test, write and message (a production mismatch is the user's call, as in S18-27).
- The verify-mode package takes 4 minutes or more alone, or the normal-mode package grows more than 10% over `main` on the same machine: report per-test times.
- A non-budget assertion (`fixture`'s 100 rows and 40 handles, the view's < 1,500 handles) fails at 500 persons in verify mode: report it; do not loosen it.
- The log line falls outside AC-1.1, AC-1.2 or AC-1.4 with the generator as §6 specifies it.

## 12. Open questions

None.

## 13. PR

**Title:** S18-41 — The Promote timing project looks like real data
**Body:** objective in one sentence; the log line; the busy-place figures and D-7's outcome; S18-40Q's outcome; package times; deviations; `Plan: docs/deployment-plan/spike-18/prs/S18-41-realistic-timing-project.md`.
