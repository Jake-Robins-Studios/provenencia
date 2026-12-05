# Ship log — S18-41 The Promote timing project looks like real data

**Plan:** [`S18-41-realistic-timing-project.md`](S18-41-realistic-timing-project.md) · **Branch:** `s18-41-realistic-timing-project` · **PR:** #1161
**State:** user round 2 done (quick fix); follow-up for writes at the top of the tree with the user

## Round 0 — implement
Head `ebff8c66f` (local, not pushed; STEP-1 to STEP-4 committed). Gate not run. Stopped on:

1. **D-7: no city ceiling fits.** Worst of `-count=3`, alone, 1.5× vs pre-S18-27 ceiling: locate 635 ms (952 vs 500), unpromote 586 ms (878 vs 500), delete a location 472 ms (708 vs 500), research label 1,282 ms (1.92 s vs 500), W2 busy place 40.7 ms (61 vs 30). W4 129 ms (194 vs 250) and W5 65.9 ms (99 vs 250) fit. Realistic project W2/W4/W5: 16.5 / 16.4 / 21.1 ms.
2. **AC-2.2: verify-mode package 5:37 wall** (limit 4 min). SameGraph 77.9 s, LargeSource 63.3 s, ListMerge 53.4 s, BusyPlace 39.8 s, Household 37.3 s, rest ~14 s. The plan's Scale assumed ≈1 s per verified commit at 1,000 persons; measured is higher.

AC-1 evidence at 4,000 persons: 4,000 persons, 6,155 events, 4,000 places, 3,076 organizations; 4,912 located, 537 at the city (10.9%), 270 at the busiest other place; deepest pedigree 10 generations. Normal-mode timing against `main` not run. Upstream tracks `origin/main`; push with `-u origin s18-41-realistic-timing-project`.

## User decisions after the stop (user, 2026-12-05)

Dogfood measurement (`robins-family.provenencia`, read-only query): 135 persons, 202 events, 135 places, 10 organizations; 176 events located (87%) over 94 places; busiest "Robins Residence" 27 (15.3%), then Country, Province, England 13 each (7.4%), "Mother's Province of Birth" 10 (5.7%); 5 places hold ≥ 10 events; 1.43 participants per event; 225 relationships, 128 place relationships, 20 organization memberships.

1. **The generator matches the dogfood project.** Located share 87%; the place curve has one busiest place near 15% and a few broad places (country, province) near 7% each; organizations about 0.07 per person. Busy places in research are broad ones (a country), which grow with the tree; a residence does not.
2. **The busy place stays at 2,000 events** (a country-level place at the 16,000-person Scale).
3. **Verify mode builds 500 persons, not 1,000,** for the 4-minute limit.
4. **Ceilings at the busy place are set loose from the measured worst ×1.5:** locate and unpromote ≈ 950 ms, delete ≈ 750 ms, W2 ≈ 60 ms; W4 and W5 return to 250 ms. S18-40 brings locate, unpromote and delete back under 500 ms.
5. **The research label is timed at a niche place** (sized like the residence, ~30 events) at the old 500 ms ceiling; the busy-place label keeps one loose 2 s guard. A label goes on "the family farm", not England. S18-40 drops the label edit from its scope.

Plan amended and re-reviewed (review log, amendment round A1: one blocker and four majors, all fixed). The implementer resumes at STEP-5 from `ebff8c66f`.

## Round 0 (resumed) — implement
Head `9d7aa5fed` (local, not pushed). STEP-5 `b0e520896`, STEP-6 `9d7aa5fed` committed. Log line at 4,000: 4,000 persons, 6,186 events, 4,000 places, 285 organizations; 5,409 located (87.4%), 614 at the city, 308 next; pedigree 10. At 16,000: 24,916 events, 1,142 organizations, 21,698 located, 2,072 at the city, 1,066 next. Every D-7 and D-14 ceiling passed in the normal-mode package run (3:52 wall).

Stopped on "any other budget fails in normal mode": `TestLargeSourceBudgets/at 16,000 persons`, "warm proposal at 16,000 persons, against twice the one at 4,000" — 42.4 ms vs 2 × 18.2 ms (2.32×) in the full package run. Orchestrator ran the subtest alone once to locate the cause: 28.6 ms vs 2 × 20.2 ms (1.42×), PASS. Both figures are already the fastest of five after `runtime.GC()` (`databasetest.Warm`); the 16,000 figure moves with what ran before it in the process, the 4,000 one barely does. Taken to the user. User (2026-12-05): raise the ratio to 2.5×, a fast test (plan D-15, STEP-6b).

## Round 0 (resumed at STEP-6b) — implement
Head `31b310bad` (local). `1017a547b` D-15; `31b310bad` STEP-9 docs (part). Package normal alone 212.0 s (main `673afbcf3` 212.4 s); verify alone 159 s (AC-2.2 met); verify-mode D-13 suite passes.

Stopped on "a D-7 ceiling fails in the D-13 suite": `TestListMergeMatchesReload/busy_place` W2 72.9 ms loaded against 65 ms (alone 36.2 ms; W4 80.8 / W5 51.3 ms loaded, pass 250 ms). STEP-8 and the rest of STEP-9 not started. Taken to the user. User (2026-12-05): W2 ceiling 150 ms (plan D-7, STEP-6c).

## Round 0 (resumed at STEP-6c) — implement
Head `0c5df3b04`, draft #1161. STEP-6c (W2 150 ms; D-13 suite passes normal mode), STEP-8, STEP-9 done. STEP-8: `LargestBatch` person 6,341 keys; 250,000 is 39× it, not above 50× (reported, value kept, comment's 50× clause dropped). Gate PASS (orchestrator, `0c5df3b04`; Go steps from the cache of the implementer's full run on the same code).

## Round 1 — review
Ship log: Reviewers: CON, MNT, SEC+PRF. Skipped: UX (no `macos/App/**`, strings, or error codes).

| ID | Lens | Severity | Title | Decision | Evidence / reason |
| --- | --- | --- | --- | --- | --- |
| MNT-1 | MNT | major | `catalog-caches.md` places cell says the fixture has no `part_of` links | Fix now → F-1 | verified: `bulkCanon` files a `part_of` per town and for the city |
| CON-1 | CON | major | `maxInputKeysPerCall` is 39× the largest call, not 50×; comment gives no reason for the value | To user → Fix now F-3 | user (2026-12-05): keep 250,000; comment says ≈39× the largest call, one high cap for a crafted catalog |
| PRF-1 | PRF | major | One-place proposal budgets (5 s / 3 s) are 10–13× the 380 / 301 ms measured at 2,000 events | To user → Fix now F-4 | user (2026-12-05): 1 s cold, 750 ms warm |
| PRF-2 | PRF | major | A warm proposal at a busy place costs ≈300 ms and no PR plans it | Later PR → S18-40 | written into S18-40's Ships line and map row |
| CON-2 | CON | minor | `largeOptions.AsOfShare` and `BenchmarkLargeSourcePropose` still say "town deaths" | Fix now → F-2 | `rg -i 'town death'` hits both |
| MNT-2 | MNT | nit→minor | `catalogShape.Places` doc says `Persons/50`, code `max(1, p/50)` | Fix now → F-2 | stale comment in a changed file |
| CON-3 | CON | nit→minor | `completed.md` says four tests run in verify mode; five do | Fix now → F-2 | stale line this PR wrote |
| MNT-5 | MNT | nit | D-15 `decided:` comment has no closing period | Fix now → F-2 | rides along |
| CON-5 | CON | nit | ship log State stale | Fixed by orchestrator | this entry |

Nits (logged): `MNT-3 · perf_test.go · busyPlaceEvents → busyPlacePersons` · `MNT-4 · perf_test.go, listmerge_test.go · newBusyPlaceFixture(t) for the two calls` · `MNT-6 / CON-4 · placechains.go:26, listmerge_test.go:39, perf_test.go:361 · re-wrap long comment lines`

### Fix plan 1

**F-1 — The places size cell describes the new project** (from MNT-1)
Files: `docs/catalog-caches.md`.
Do: in the `conclusionsummaries.places` size cell, replace "which has no `part_of` links" with "each town and the city `part_of` one of P/50 regions". Then `rg -n "no .part_of" docs/catalog-caches.md` and fix any other cell that says the same.
Check: the `rg` prints nothing; `go test -tags fts5 ./core/catalogsession/ -run TestCacheDocListsEveryEntry` passes.

**F-2 — Stale comments and lines** (from CON-2, MNT-2, CON-3, MNT-5; nits MNT-6/CON-4 ride along)
Files: `core/database/promotealign/perf_test.go`, `bench_test.go`, `listmerge_test.go`, `core/database/conclusionsummaries/placechains.go`, `docs/deployment-plan/spike-18/completed.md`.
Do: "the catalog's town deaths" → "the catalog's deaths" in `largeOptions.AsOfShare` and `BenchmarkLargeSourcePropose`, worded as `catalogShape.AsOfShare`; `catalogShape.Places` doc says `min(Places, max(1, Persons/50))` regions; `completed.md` says five large-project tests (naming `TestBusyPlaceBudgets`); close the D-15 `decided:` comment with a period; re-wrap the comment lines at `placechains.go` (the cap), `ceilingListRowsAtBusyPlace` and `TestHouseholdBudgets`' doc to the file's width.
Check: `rg -n -i 'town death' core` prints nothing; `go vet -tags fts5 ./core/database/promotealign/ ./core/database/conclusionsummaries/` passes.

**F-3 — The cap's comment gives its reason** (from CON-1; user, 2026-12-05)
Files: `core/database/conclusionsummaries/placechains.go`, the plan's Landed note.
Do: `maxInputKeysPerCall` stays 250,000. The comment says it is about 39 times the largest 500-row call on the realistic project (6,341 keys, the person kind), one high total cap that only a crafted catalog reaches (user, 2026-12-05). The Landed note's "the user decides (STEP-8)" says the user kept the value.
Check: `go test -tags fts5 ./core/database/conclusionsummaries/` passes.

**F-4 — One-place proposal budgets set at the busy place** (from PRF-1; user, 2026-12-05)
Files: `core/database/promotealign/perf_test.go`.
Failing test first: none — a budget.
Do: `budgetOnePlaceCold` = 1 s, `budgetOnePlaceWarm` = 750 ms. Measure the worst of three of `go test -tags fts5 -count=3 -run 'TestBusyPlaceBudgets' -v` alone; each comment names S18-41, a place of 2,000 events, that figure, and the suite-load headroom (as `ceilingListRowsAtBusyPlace` does); the warm comment names S18-40 as what brings it under `budgetWarm`. Stop and report if either ceiling is below 1.5× its worst alone, or fails in the D-13 suite.
Check: the D-13 suite passes in normal mode; scripts/check-pr.sh PASS.

## Round 1 — fix
Head `b6c520458`. Gate PASS (orchestrator). F-1 to F-4 done; F-4 worst of three alone: cold 391 ms, warm 304 ms (2.56× / 2.47× headroom).

## Round 2 — review
Reviewers: CON, MNT, SEC+PRF (each had a Fix-now major). Scope `0c5df3b04...b6c520458`. CON-1, MNT-1, PRF-1: Resolved. No new blocker.

Nits (logged): `MNT-7 · placechains.go:28 · re-wrap` · `MNT-8 · perf_test.go:370 · re-wrap` · `CON-6 · plan D-7 · one-place values only in the ship log` (orchestrator added them to the Landed note).

Merged `origin/main` (`f12fa7841`, S17-11 plan docs) at `717c7ecef`; no conflict.

## Result
Gate PASS · open: none · follow-ups: none (PRF-2 written into S18-40) · to user: answered (CON-1 cap kept; PRF-1 1 s / 750 ms) · nits logged: MNT-3, MNT-4, MNT-6/CON-4, MNT-7, MNT-8.

## User round 1 — implementer + review
Batch: USR-1 (user, 2026-12-05). Path chosen by the user: amend the plan, implementer + review.

| ID | Note | Decision |
| --- | --- | --- |
| USR-1 | Events at a country are mostly reached through nested places (city, state, country; a fourth level common). Dogfood nesting query: depth 0–4 (22/24/47/39/3 places); "Country" above 131 of 176 located events with 87 places below, 13 direct; 104 of 176 located events at a place with places below | Plan amended: D-16 nested places, D-17 writes at the country timed at 16,000 persons, STEP-10 and STEP-11 |

Plan amendment review A2 (maintainability, executability): blockers fixed in the plan, see the review log.

Implementer (STEP-10, STEP-11): head `2a7ec9a6d`. Gate PASS at `2a7ec9a6d` (against `f12fa7841`).

| Figure | 4,000 persons | 16,000 persons |
| --- | --- | --- |
| Country: located events at or below it | 3,720 of 5,441 | 16,910 of 21,638 |
| At a place with places below | 2,592 | 56% |
| Deepest chain | 3 levels | 3 levels |
| Promote a town under the country | — | 600 ms, 2,525 rows touched (ceiling 1.5 s) |
| Add an observation to a card promoted into the country | — | 13.6 s, 40,285 rows touched (ceiling 34 s) |

Package normal time 287 s against `main` 212.4 s: over the 10% condition, all from the two new subtests at 16,000 persons. Verify mode 166 s.

Quick-lens review (`0c4702ed2...2a7ec9a6d`): no findings. Verified the country subtests in verify mode (500 persons: 279 ms / 83 rows, 610 ms / 1,318 rows).

Nits (Logged): QCK-1 `bench_test.go:32` "the rest of a town" is missing "part_of". QCK-2 the plan's **Amended** line still said "resume at STEP-10" (fixed in this commit).

Follow-up (to user): the 13.6 s observation on a card promoted into the country — a map row "a write at the top of the tree re-reads less", beside S18-40 and S18-42.

## User round 2 — quick fix
Batch: USR-2 (user, 2026-12-05). Path chosen by the user: quick fix.

| ID | Note | Decision |
| --- | --- | --- |
| USR-2 | Promoting a new card into the existing country is far more frequent than an observation on a card already promoted into it; the performance focus belongs there | Two subtests time `promoteInto` into the country; the observation subtest renamed from "cite a toponym" (D-17, AC-3.5, T-8) |

16,000 persons, worst of three alone (`-count=3`):

| Write | Time | Rows touched | Ceiling |
| --- | --- | --- | --- |
| Promote a card named as the country into it | 66 ms | 1 | 200 ms |
| Promote a card with a name new to the country into it | 15.6 s | 40,282 | 38.9 s |
| Promote a town under the country | 728 ms | 2,525 | 1.9 s |
| Add an observation to a card promoted into the country | 17.2 s | 40,285 | 43.1 s |

A name new to the country re-reads every row under it, by promote or by observation. Follow-up (to user): a map row for that re-read, beside S18-40 and S18-42.

## Cost
Plan: 4,328 words (check-plan-docs info line).

| Round | Agent | Model | Tokens |
| --- | --- | --- | --- |
| 0 | implementer | sonnet | 175k |
| A1 | plan review: maintainability | opus | 111k |
| A1 | plan review: executability | sonnet | 83k |
| 0r | implementer (resume) | sonnet | 111k |
| 0r2 | implementer (resume STEP-6b) | sonnet | 99k |
| 0r3 | implementer (resume STEP-6c) | sonnet | 109k |
| 1 | CON | opus | 116k |
| 1 | MNT | opus | 97k |
| 1 | SEC+PRF | opus | 96k |
| 1 | implementer (fix) | sonnet | 86k |
| 2 | CON | opus | 44k |
| 2 | MNT | opus | 40k |
| 2 | SEC+PRF | opus | 39k |
| U1 | plan review A2: maintainability | opus | 76k |
| U1 | plan review A2: executability | sonnet | 85k |
| U1 | implementer (STEP-10, 11) | sonnet | 167k |
| U1 | quick review | opus | 62k |
