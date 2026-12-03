# Review — S17-09 Organizations list and brief S17-D5

**Verdict:** Fits with changes — Ready with changes: every round-1 and round-2 finding answered, no blocker open
**Rounds:** 2. **Reviewers:** maintainability (opus), executability (sonnet)

## To user
- **M-1 (answered):** the list pipeline. The user chose to fold one generic list RPC into this PR: `ListConclusionSummaries` by kind replaces the three list RPCs, with one store method and one registry entry factory (user, 2026-12-03). The map's S17-09 row and scope entry say so.

## Writer's own calls
- D-4: the four list keys stay `CatalogQueryKey.Kind` cases, each one factory call; one key case with an associated kind is Out (wider than the lists).
- D-3: list fields ride each kind's own summary message (`list_key` set when the row has one), so `summaryByKind.wire` serves lists and details.
- D-1: an unknown kind is `ErrUnknownKind`, `internal.unknown`: Swift sends a typed kind.
- D-10: Wide fills the pane, as every Conclusion list (S16-67); the brief's OL-W1 is corrected.
- STEP-2 and STEP-3 land in one commit: the app calls the retired RPCs until STEP-3.

## Round 1

### M-1 · blocker · The fourth copy of the per-kind list pipeline
**Answer:** To user → answered (above). Fixed — D-1 – D-4: `kindReader.list` and `conclusionsummaries.List`, one RPC, one store method, one registry factory; Deletes lists the three copies at each layer.

### M-2 · major · `lists` in the list-merge test gets a fourth field
**Answer:** Fixed — D-9: a map by kind, looped over the Built kinds, the benchmark included.

### M-3 · major · `OrganizationTypeLine` is a near-copy of `PlaceChainLine`
**Answer:** Fixed — D-5: `ConclusionListTextLine(text:italic:)`, read by both lists.

### M-4 · major · The type text is derived again
**Answer:** Fixed — D-5 reads S17-08's `OrganizationTypeDisplay.line` (S17-08 D-7 added it).

### M-5 · major · The fourth "%@ · refreshing" key
**Answer:** Fixed — D-7: one `listCountRefreshing` and a default `refreshingMeta`; three keys deleted.

### M-6 · major · The brief and the plan center the list at Wide
**Answer:** Fixed — D-10 and the brief's OL-W1 and § 4.1.

### M-7 · major · Docs this PR makes false
**Answer:** Fixed — STEP-7 names the lines in `macos-client-patterns.md`, `audit-revision-history.md` and the `ConclusionListRow.swift` comment, worded without counting kinds; the DoD line points at them.

### M-8 · minor · Deletes says "None", but S17-08's T-7 becomes false
**Answer:** Fixed — Deletes and STEP-6 delete `organizationsCountIsReadButNotListed`; the interim glyph went in S17-08 (D-12 there).

### M-9 · minor · `CatalogLastUpdatedRow` conformance
**Answer:** Fixed — `CatalogConclusionRow` requires it (D-4); Codebase fit names the conformance.

### M-10 · minor · Two rules for "+N"
**Answer:** Fixed — D-6 reads S17-08's `KeptNames.extraCount`, which Place reads too.

### M-11 · nit · Written once
Logged; the fixture now stands in D-9 only.

### X-1 · blocker · The list order contradicts the sort
**Answer:** Fixed — AC-1.1 and T-1: Royal Air Force, Smith, the Brown household, bare; Edges says why.

### X-2 · blocker · Status is Blocked and the board does not exist
**Answer:** Declined as a plan defect — expected: the plan stays `Blocked — on board S17-D5` until the user agrees the board.

### X-3 · major · Wide behavior contradicted by the repo
**Answer:** Fixed — as M-6.

### X-4 · major · STEP-4 cannot pass its check as written
**Answer:** Fixed — the list (STEP-4) now comes before its place (STEP-5).

### X-5 · major · W6 and the "no row returned" guard
**Answer:** Fixed — STEP-1 sums the guard over the map; the benchmark loops the kinds (D-9); Scale notes four reads under the same ceiling.

### X-6 · major · What happens to S17-08's T-7
**Answer:** Fixed — as M-8; T-7 names the updated tests.

### X-7 · major · Existing tests that will break are not named
**Answer:** Fixed — STEP-5 updates `known.count`, `conclusionPresentationsHaveOwnKinds` and `registryCoversAllPlaceIDs`.

### X-8 · major · Docs sweep misses stale statements
**Answer:** Fixed — as M-7.

### X-9 · minor · Count string singular or plural
**Answer:** Fixed — the Strings give the plural count and the `extra` substitution.

### X-10 · minor · `organizations.go` is created twice
**Answer:** Fixed — it is S17-08's file; this PR names it without (new). The list now goes through `List`, so no organization list function is added.

### X-11 · minor · Checks that would not tell the step is right
**Answer:** Fixed — STEP-1's command runs with `-v`; T-4 extends `WorkspaceSessionTests.hiddenListsMergeTouchedRows`, the Places precedent.

### X-12 · minor · Test fixture signature unclear
**Answer:** Fixed — T-1 uses S17-08's `fixture.organization(art, typ, names...)` for named rows and `canonicalentities.Create` for label-only and bare ones.

### X-13 · nit · Bare paths in Current state
Logged; the rows now give full paths.

## Round 2

One fresh reviewer (sonnet) checked the answers. M-7/X-8, M-1 and M-5 held only in part; the rest held.

### R2-1 · blocker · `Row` carries no `ListKey`, so D-9's merge over `[]Row` cannot be written
**Answer:** Fixed — D-1: `Row.RowListKey()` and the keyer `func(c) (func(H) ListKey, error)`.

### R2-2 · blocker · "Invalid-argument error" does not exist
**Answer:** Fixed — D-1: `ErrUnknownKind` is `internal.unknown`, since Swift sends a typed kind; AC-2.4 and T-3 expect it.

### R2-3 · major · D-4's factory cannot call `.make`
**Answer:** Fixed — `conclusionList(kind:row:primaryKind:)`.

### R2-4 · major · FakeStore's single method is not specified
**Answer:** Fixed — Codebase fit gives the seed, error and call members and keeps the person fallback; STEP-3 names `WorkspaceSessionTests.swift` and `CatalogQueryRegistryTests.swift`.

### R2-5 · major · Callers of the retired Go functions and RPCs are not named
**Answer:** Fixed — STEP-1 and STEP-2 list the files; `conclusionsummariestest.ListOf[H]` gives external tests typed rows; STEP-1's check runs `./core/...`.

### R2-6 · major · "PlacesListTests unchanged" cannot hold
**Answer:** Fixed — STEP-4 names both list test files, read through `refreshingMeta` with unchanged strings; `EventsListTests` dropped.

### R2-7 · major · Docs sweep incomplete
**Answer:** Fixed — STEP-7 adds `macos-client-patterns.md` ~89 and ~103 and the `ConclusionListPage.swift` comment.

## Cost
Plan: about 3,400 words at round 1, 4,262 after round 1's answers, 4,378 at the verdict (check-plan-docs info line); the generic list RPC added D-1 – D-4.

| Round | Reviewer | Model | Tokens |
| --- | --- | --- | --- |
| 1 | maintainability | opus | 210k |
| 1 | executability | sonnet | 184k |
| 2 | maintainability + executability | sonnet | 173k |
