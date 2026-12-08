# Review — S20-04 A delete records every row it removes

**Verdict:** Fits with changes — Ready with changes; every finding answered
**Rounds:** 2. **Reviewers:** maintainability (opus), executability (sonnet)

## To user

None.

## Writer's own calls

- A child row or File already missing (a damaged catalog) is skipped: the owner's delete succeeds and records nothing for it (D-4).
- A delete's changes read facets, then the owner, then its owned rows, the order the rows went (D-7).
- Every removal of a row that owns children (Observation, Source, Artifact, Citation, graph) goes through one `releaseOwner`, and an Observation has one removal, `releaseObservation`, which connection facets also use (D-7 to D-9). From M-1 and M-2.
- The layout create is recorded at every metadata level, not only on a Source (AC-2.5), since `Set` serves all of them.
- The map's scope entry asked to time a Source delete with 500 Artifacts. That delete is refused while it holds an Artifact, so the plan sets no timing test and the map's line was corrected (D-12, Scale).
- A bridge Subject's AC (a connection Observation with a date) was dropped: connection Observations carry no value row, and after D-9 they take the Observation path T-3 tests.

## Round 1

### M-1 · blocker · An Observation has two removals, and the plan adds the new behavior to both
`observations.Delete` and `facets.go` `eraseObservation` run the same steps; `add-catalog-delete` asks for one unexported release and one exported wrapper.
**Answer:** Fixed — D-9: `releaseObservation` / `ReleaseObservation`; `observations.Delete` keeps its gates and calls it; `sqlDeleteObservationByID` in Deletes.

### M-2 · major · "facets, snapshot, DELETE, owned release" and D-8's order are written in each Delete
**Answer:** Fixed — D-7, D-8: `releaseOwner` / `ReleaseOwner`; `releaseRow`, `sources.Delete`, `artifacts.Delete` and `releaseObservation` use it; `SnapshotOwned` becomes unexported and `ReleaseSnapshot` goes; STEP-6's guide lines teach the one call.

### M-3 · major · The `files` entry in `ownedRowMaps` and `files.RowMapTx` are never read in production
**Answer:** Fixed — D-1: `ownedRowMaps` holds row children only; `releaseFile` builds its change with `files.RowMap` on the row `files.LookupTx` read; `files.RowMapTx` dropped; T-1 checks `effects.EntityOf("files")`.

### M-4 · minor · `effects.EntityOf` beside `entityOf`
**Answer:** Fixed — Codebase fit, STEP-2: `EntityOf` replaces `entityOf`, beside `tableEntity`.

### M-5 · minor · The "purge after commit, return changes" pair gets two more copies
**Answer:** Fixed — D-10 `released.commit`.

### M-6 · minor · D-9 writes a third inline layout write in `Set`
**Answer:** Fixed — D-11 `appendLayoutTx` beside `insertLayoutTx`.

### M-7 · minor · Layout creates record different columns by writer
**Answer:** Logged — Out line, homed in `docs/ideas/audit-row-maps.md` (written in STEP-6). This plan's creates record both columns.

### M-8 · minor · Facets copy owning packages' audit fields in `col{}` lists
**Answer:** Logged — Out line, same idea file.

### M-9 · nit · D-10 repeats Scale
**Answer:** Fixed — D-12 points at Scale.

### X-1 · blocker · D-2 breaks the owned-plan fixture
`release_test.go` `newOwnedPlanFixture` releases a test-only `test_values` child through `ownedPlanFrom`.
**Answer:** Fixed — D-2: the row maps ride on `ownedPlan.rows`, `ownedPlanFrom(fks, tables, rows)`; STEP-3 has the fixture pass a `test_values` row; §4 Tests lists `:424`, `:480`, `:534`, `:547`.

### X-2 · blocker · STEP-5 deletes `releaseOwned`, which `release_test.go:333` calls
**Answer:** Fixed — STEP-4 drops that assertion and keeps the `snapshotOwned` one; §4 lists `:333`.

### X-3 · major · The derived-File recursion has no stated shape
**Answer:** Fixed — D-5.

### X-4 · major · "Not there" left to each `RowMapTx`; `files.RowMap`'s id
**Answer:** Fixed — D-3 (nil map on error), D-4 (`errors.Is(err, sql.ErrNoRows)` skips the row, children still release); Codebase fit: `id` is `database.UUIDString(f.ID)`.

### X-5 · major · STEP-3 hides many changes; its check misses `artifacts`
**Answer:** Fixed — STEP-3 is the release and `ReleaseReplaced`'s callers, `ReleaseSnapshot` keeping its signature; STEP-4 moves the removals; STEP-3's check includes `./core/database/artifacts`.

### X-6 · major · Layout create reaches every metadata level
**Answer:** Fixed — US-2 says "a record"; AC-2.5 (Artifact); T-8 covers it; STEP-5's check runs `./core/... ./api/...`.

### X-7 · minor · How tests read changes; T-4; AC-1.10's fixture; T-7's file; AC-1.5's id
**Answer:** Fixed — §8's lead line; T-4 is its own new test; AC-1.10 dropped (Writer's own calls); T-7 in `entity_test.go`; AC-1.5 names `files.RowMap`'s fields.

### X-8 · minor · `completed.md` path; sweep hits in the spike folder
**Answer:** Fixed — STEP-7 full paths; the DoD's sweep line keeps the spike folder's hits as history.

## Round 2

Both reviewers checked every round-1 answer against the code and found them held.

### M-10 · blocker · T-1 adds a second check of the owned plan's shape beside `checkOwnedPlan`
`pragma_test.go:178` `checkOwnedPlan` already walks every owned row child (its "no PK" rule), on the production plan and the test plans.
**Answer:** Fixed — T-1 extends `TestOwnedPlanShapes`: `checkOwnedPlan` reports a row child with no `rows` entry or an empty entity, with a new subtest; `TestOwnedChildrenDeclared` and its Codebase fit row are gone.

### M (below the bar) · Live texts in the map still name `ReleaseSnapshot`
**Answer:** Fixed — STEP-6 rewrites the Batch 2 working rule (`:134`) and S20-18's Check (`:355`); the DoD's carve-out is narrowed to the audit and the review logs.

### M (below the bar) · The `eraseObservation` rename is not in the map's S19-23 shared-file note
**Answer:** Fixed — the map's S20-04 and S19-23 line names the rename.

### X-9 · major · D-4's `sql.ErrNoRows` branch cannot be reached
**Answer:** Declined with evidence — `release.go` `snapshotEdgeChild` makes an item for every child id the parent holds; for a row child with no owned edges (`date_values`, `name_values`) `snapshotOwnedRow` loops over no edges and never queries the row, and for `depiction_values` a missing row returns an empty snapshot, not a nil item. So a missing row reaches the row map. T-2's case (the Source cleared, its date row deleted, then `ReleaseReplaced` on the old id) reaches it. D-4 now says the snapshot holds no children, in place of "children still release".

### X-10 · major · The snapshot-then-release tests have no stated new shape
**Answer:** Fixed — STEP-4 says how each maps: the two external tests drop their own DELETE and call `ReleaseOwner` with a bare `artifact` delete change, keeping their order; `drop` calls `releaseOwnedSnap`.

### X-11 · minor · STEP-3's `ReleaseSnapshot` sentence
**Answer:** Fixed — STEP-3.

### X-12 · minor · `releaseRow`'s parameters
**Answer:** Fixed — D-8: `releaseRow` drops `table`.

### X-13 · minor · `ownedPlanFrom`'s third argument in other callers; where the error is raised
**Answer:** Fixed — D-2.

### X-14 · minor · STEP-6 line list
**Answer:** Fixed — STEP-6 names the code sample (rewritten whole), `:96`, and the map's two live lines.

### X-15 · minor · No step makes the version bump
**Answer:** Fixed — STEP-7: 0.76.2 to 0.76.3.

### X-16 · nit · Test helper and fixture
**Answer:** Fixed — §8's lead line names the changes kept and the depiction fixture. `OwnedSnapshot` stays exported as a type: no Step names it.

## Cost

Plan: 4,064 words at round 1, 4,401 at the verdict.

| Round | Reviewer | Model | Tokens |
| --- | --- | --- | --- |
| 1 | maintainability | opus | 174k |
| 1 | executability | sonnet | 135k |
| 2 | maintainability | opus | 184k |
| 2 | executability | sonnet | 136k |
