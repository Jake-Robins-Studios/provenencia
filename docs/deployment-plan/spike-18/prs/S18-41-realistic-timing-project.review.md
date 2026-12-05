# Review — S18-41 The Promote timing project looks like real data

**Verdict:** Fits with changes — Ready with changes. No open blocker after round 2; amendment round A1 fixed its one blocker.
**Rounds:** 2, then amendment round A1 (2026-12-05). **Reviewers:** maintainability (opus), executability (sonnet)

## To user

None. The four product calls were asked before writing (user, 2026-12-05): verify mode builds every project at 1,000 persons; the busiest place by Zipf over towns (≈10%); 10 generations; city ceilings restored where they fit with 1.5× headroom, else stop.

## Writer's own calls

- Event mix per person: a birth each, a death for one in five, a marriage per couple with a child (D-1); parents with probability 0.75 (D-2); one region per 50 persons, 0.8 of events located (D-3); 4 in 5 organizations households of 4, the rest five other types with 3 members (D-4).
- `busyPlaceEvents` = 2,000, the city's size at the Scale (D-6); the nine busy-place actions, the one-place proposals included, move to `TestBusyPlaceBudgets`.
- `TestListMergeMatchesReload` runs on both projects.
- `warm queries` folds into `TestProposeWarmIssuesNoQuery` (D-8).
- The project's figures are logged, not asserted (D-12), following the user's standing preference.
- The `MaxChainWork` comment's figure is left as S13-29 measured it (Out).

## Round 1

### X-1 · minor · Review link is dead
**Answer:** Fixed — this log.

### X-2 · minor · `completed.md` path
**Answer:** Fixed — STEP-8 names full paths.

### X-3 · minor · Stale line range
**Answer:** Fixed — §4 names the subtests by title, not lines.

### X-4 · blocker · D-7 gives two ceilings for one constant; figure source ambiguous
**Answer:** Fixed — D-7 names the constant per write (W2 `ceilingListRowsOfWrite` 30 ms; W4, W5 `ceilingListRowsAtCity` 250 ms) and the figure (worst of `-count=3` alone), then the gate must pass. `check-pr.sh` does not log passing tests' figures, so they cannot come from it.

### X-5 · blocker · D-5 contradicts D-6 / AC-3.1 in verify mode
**Answer:** Fixed — AC-2.1 says verify-mode projects are 1,000 persons and no budget is checked; AC-3.1 is normal mode.

### X-6 · blocker · Generator details left open
**Answer:** Fixed — §6 Go core gives the tree root's name, in-generation couples and odd persons, draw order and forcing, the marriage year, generation-0 years, ids by counter (D-11, M-1), organization members and `HouseholdMembers`, and the place relationships' vocabulary.

### X-7 · blocker · `benchShape` and the three benchmarks
**Answer:** Fixed — §6 Shapes gives `benchShape()`'s seed, name function, empty root and `Dates` false. No doc cites the three benchmarks' figures (`rg`). The `BenchmarkDerive` sentence goes with `TreeGenerations`.

### X-8 · major · AC-1.2 has no measure
**Answer:** Fixed — `bulkCanon` logs the figures it wrote (step 6), so no SQL or walk is needed (D-12).

### X-9 · major · `MaxChainWork` figure has no log
**Answer:** Fixed — the comment is Out (S13-29's measurement); STEP-7 keeps `maxInputKeysPerCall`, which has a log.

### X-10 · major · Loose ceilings during STEP-2–4
**Answer:** Fixed — STEP-2 says constants keep their values until STEP-5.

### X-11 · minor · Comments and sweeps
**Answer:** Fixed — STEP-5 lists every comment that names the old project; the DoD sweep covers `docs/**/*.md` and `core/`.

### X-12 · minor · AC-2.2 unrepeatable
**Answer:** Fixed — "alone, on the implementer's machine"; normal time compares with `main` on the same machine.

### X-13 · minor · `second part_of` on the new city
**Answer:** Fixed — Edges, Neighbors.

### X-14 · minor · City share at 1,000 persons
**Answer:** Fixed — the figures are logged, not asserted (D-12); AC-1.1/1.2 are checked at 4,000 only.

### X-15 · blocker · STEP-1 cannot pass `go vet` alone
**Answer:** Fixed — the generator and the fixture are one step (STEP-1).

### M-1 · major · `bulkWriter` mints ids by hand per kind
**Answer:** Fixed — D-11; `bulkWriter.entity` mints, `assoc` writes every association, vocabulary read by key through `seed.Tx()`. Converging `Canon` and `bulkWriter` is logged to the idea file (Out).

### M-2 · major · Sweep misses docs; comments left false
**Answer:** Fixed — STEP-8 adds `promote-graph-alignment.md` and `ideas/performance-tests.md`; STEP-5 rewrites the comments.

### M-3 · major · One-place proposals stay on a city below the Scale
**Answer:** Fixed — they move to `TestBusyPlaceBudgets` (renamed from `TestBusyPlaceWriteBudgets`, since it now times proposals too).

### M-4 · minor · `Shape` option type and plumbing
**Answer:** Fixed — `largeOptions.Shape func(catalogShape) catalogShape`; `busyPlace` is an edit of `realisticShape` (D-9).

### M-5 · minor · `Places: 0` special case
**Answer:** Fixed — `R = min(Places, max(1, P/50))`; the Zipf draw over one town picks the city.

### M-6 · minor · The city's new `part_of`
**Answer:** Fixed — Edges, Neighbors.

### M-7 · minor · T-1 pins a fixed seed's counts
**Answer:** Fixed — D-12.

### M-8 · nit · Two names; one shared ceiling
**Answer:** Logged. "Busy place" names the project, "city" the handle in it, as `lf.city` already does; the realistic city (≈490 events) passes a ceiling set at 2,000.

### M-9 · nit · Repeated facts
**Answer:** Fixed — D-9 and §1 "What stays" trimmed.

## Round 2

### X-16 · blocker · A ceiling that fits D-7 but fails under the gate has no instruction
**Answer:** Fixed — D-7: the ceiling must also pass the whole Go suite in one run, or the PR stops with alone and loaded figures and sets nothing.

### X-17 · major · W2/W4/W5 figures from two projects
**Answer:** Fixed — D-7: the larger of the two projects' figures.

### X-18 · major · `maxInputKeysPerCall` figures
**Answer:** Fixed — STEP-7 gives the command, the figure that replaces which words, drops the whole-fixture clause, and stops if the 50-times claim fails.

### X-19 · minor · `check-pr.sh` off a Mac
**Answer:** Fixed — D-13.

### X-20 · minor · STEP-1 call sites
**Answer:** Fixed — STEP-1 names them.

### X-21 · minor · Small `bulkCanon` choices
**Answer:** Fixed — §6: the Zipf draw, the relationship ends, the city mapping in `link`, the generation's first index.

### X-22 · minor · Non-budget assertions at 1,000 persons
**Answer:** Fixed — stop condition. Source A's 100 rows and its 40 filed handles do not depend on the project's size.

### M-10 · blocker · A private vocabulary memo beside `graphcache.Vocabulary`
**Answer:** Fixed — D-11 and Codebase fit: `bulkWriter` holds `c.Graph().Vocabulary()`, taken before the seed; `idOf` and `termOf` are deleted.

### M-1 (check) · The Out line's home had no line
**Answer:** Fixed — STEP-8 adds the line to `docs/ideas/performance-tests.md` under "Fixtures at Scale".

### M-2 (check) · `largeFixture.surname` and `catalogShape.Households`
**Answer:** Fixed — STEP-5 and the DoD sweep.

### Not raised: `projectPersons` beside `WithinBudget`; `HouseholdMembers` beside `Shape`
**Answer:** Logged. The user chose the verify size (D-5); one package uses it. `HouseholdMembers` stays an option because `TestHouseholdBudgets` names it as the Scale case.

## Amendment round A1 (after the round-0 stop)

Amended from the user's decisions in the ship log (dogfood measurement; D-1, D-3, D-5, D-6, D-7, D-14 new). Reviewers on the amendment: maintainability (opus), executability (sonnet).

**Writer's own calls in the amendment.** The Zipf place curve is kept rather than fixed shares for broad places: at the dogfood's 94 places it gives the top five 44.5% of located events, against the dogfood's 43.2%. Organizations 1/14 per person (dogfood 10/135). W2's ceiling is 65 ms, the first 5 ms step above 1.5 × 40.7 ms (the user's "≈60 ms"). The niche place is "Farm" on `lf.onePlace`, the same Source as its births. The normal-mode baseline at `main` is run on the same Mac by a detached switch, no worktree.

| ID | Sev | Finding | Answer |
| --- | --- | --- | --- |
| X-1 | blocker | §4 rows describe pre-STEP-1 code; Planned hash `3b9443e` does not exist | Fixed — Planned is `673afbcf3`; Amended line says rows STEP-1–4 changed are expected false |
| M-1, X-5 | major | W2 shares `ceilingListRowsAtCity` at 250 ms against the user's ≈60 ms; "rounded up" fits no single rule | Fixed — D-7: `ceilingListRowsAtBusyPlace` 65 ms for W2, `ceilingListRowsAtCity` 250 ms for W4/W5 citing S18-27 D-10 only; "each above 1.5×" replaces "rounded up"; S18-40 deletes the new constant |
| M-2, X-2 | major | D-14 leaves position, name, Source and loop open, and adds a third promote-and-locate loop | Fixed — `largeFixture.locatedBirths` in Codebase fit, used by unpromote, delete and D-14; D-14 names last position, "Farm" on `lf.onePlace`/`pageArt`, the city label subtest's `Fastest(3)` loop |
| X-3 | major | No method for the normal-mode run at `main` | Fixed — STEP-7 Check: commit, detached switch to `673afbcf3`, run, switch back |
| X-4 | major | `LargestBatch` logs "holds" only | Fixed — STEP-8: the comment keeps the holds figure, drops "counts"; 50× against it |
| M-3, X-6 | minor | `projectPersons` row says 1,000; Scope states 500 twice; D-14 out of order | Fixed — row says 500 (D-5); Scope row 1 says "a smaller project"; D-14 after D-13 |
| M-4, X-7 | minor | `busyPlaceEvents` comment keeps 1,930 | Fixed — STEP-5 names it (≈2,090) |
| X-8 | minor | AC-3.3's grep misses a line-split comment; comment figures unsourced | Fixed — pattern `S18-40 set it again`; STEP-6: figures come from STEP-5's log line |
| X-9 | minor | Size-cell mapping and machine label open | Fixed — STEP-8: replace numbers only, keep prose; machine from `sysctl -n machdep.cpu.brand_string` |
| M-5 | nit | `budgetSetLabelAtCity` becomes an unowned guard | Taken — STEP-6 says its comment calls it a guard |

Outside-lens note (M): births on `onePlace` located at a place in `other` would be a cross-Source link. Answered by D-14's place on `lf.onePlace`.

## Amendment round A2 (nested places, user round 1)

Reviewers: maintainability (opus), executability (sonnet). Writer's own calls: seven provinces in eight under the country and the first 8 sites under the City, chosen with the executability reviewer's simulation of §6 (40 seeds: country 67–84%, at a place with places below 43–64%); AC-1.4's lower bound 40%; a county between town and province is not modelled separately (a site below the town gives the same four-place chain).

| ID | Sev | Finding | Answer |
| --- | --- | --- | --- |
| M-1, X-2 | blocker | `R = max(1, …)` gives `busyPlace` (Places 0) a phantom country | Fixed — step 1: `R = min(N, …)`; N = 0 writes no place, no `part_of`, no country figures, nil country |
| X-1 | blocker | D-16's proportions cannot reach AC-1.4 (simulated 33–57% at a place with places below; country 54–74%) | Fixed — D-16 and step 1: 7 in 8 provinces under the country, 8 sites under the City; AC-1.4 40–70% |
| M-2 | major | Country writes copy W4/W5 | Fixed — `promoteSubject` and `citeToponym` in `listmerge_test.go`, used by W4, W5 and D-17. W7/W8 merge cases on the country: declined, same code path W4/W5 check |
| M-4, X-3 | major | Step 4 draws over T+1 | Fixed — `order[k]`, `cumulativeZipf(N+1, 1.0)` |
| X-4 | major | STEP-10 files and the cap rule | Fixed — `catalog-caches.md`, `placechains.go` in Files; the places row's region prose rewritten; the cap comment states the new multiple, stop under 10× |
| X-5 | major | W4/W5 on the realistic project with a longer chain | Fixed — STEP-10: keep 250 ms, a failure is a stop; Edges says province 0 |
| M-3 | minor | Country timings not subtests | Fixed — two subtests |
| M-5 | minor | `country` names a Subject and a handle | Fixed — `countrySubject` |
| X-6 | minor | Worst of three, rounding, names, log wording | Fixed — §6 Tests at the country and step 6 |

## Cost

Plan: 3,944 words at round 1, 4,325 at the verdict (under the 4,500 budget) (check-plan-docs info line).

| Round | Reviewer | Model | Tokens |
| --- | --- | --- | --- |
| 1 | maintainability | opus | 179k |
| 1 | executability | sonnet | 123k |
| 2 | maintainability | opus | 158k |
| 2 | executability | sonnet | 131k |
| A1 | maintainability | opus | 111k |
| A1 | executability | sonnet | 83k |
| A2 | maintainability | opus | 76k |
| A2 | executability | sonnet | 85k |
