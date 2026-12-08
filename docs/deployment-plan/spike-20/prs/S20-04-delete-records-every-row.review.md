# Review — S20-04 A delete records every row it removes

**Verdict:** Round 1: Fits with changes — Not ready; every finding fixed. Round 2: pending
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

## Cost

Plan: 4,064 words at round 1.

| Round | Reviewer | Model | Tokens |
| --- | --- | --- | --- |
| 1 | maintainability | opus | 174k |
| 1 | executability | sonnet | 135k |
