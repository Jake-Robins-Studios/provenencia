# Review — S18-10 Card positions are their own cached value

**Verdict:** Fits with changes — Ready with changes
**Rounds:** 2. **Reviewers:** maintainability (opus), executability (sonnet)

## To user

- **The composer's vocabulary names one derived value and reads another (M-1).** Answered (user, 2026-12-02): the composer is not frozen, only closed to new features and improvements; a PR may change composer code its work needs. The vocabulary now builds from `evidenceGraphContent` (D-3, STEP-4), so nothing bends `add-workspace-place`. The spike-wide working rule was reworded to "The Citation composer gets no new work".
- **Positions are read beside the snapshot, not by it, and the rows keep a fallback (M-12, D-2, D-3).** Answered (user, 2026-12-02): accepted. The Batch 3 working rule now reads "read by the placed snapshot beside the content".

## Writer's own calls

- Promote and Unpromote keep reading the content snapshot and do not warm the positions key.
- One shared cap of 50 for handle pages and graphs (D-8).
- A move is refused until the positions key has loaded (D-5).
- `.citationsByArtifact` keys and a deleted graph's camera are left cached; both are logged in the idea file.

## Round 1

### X-1 · blocker · AC-2.5 is false as written
**Answer:** Fixed. AC-2.5 now has a graph and 51 Person pages.

### X-2 · blocker · `prepare()` never warms the positions key
**Answer:** Fixed. In §6 macOS, the Move row says `prepare()` queries and awaits `positionsKey`. STEP-5 seeds it in the move tests. T-5 skips `prepare()`.

### X-3 · blocker · `CatalogDeletedEntity` case order is pinned
**Answer:** Fixed. The Codebase fit row declares the case between `handle` and `source`.

### X-4 · major · Key factory and load closure
**Answer:** Fixed. The Positions key row in §6 macOS gives both.

### X-5 · major · Cap algorithm
**Answer:** Fixed. The Cap row in §6 macOS gives the algorithm and the comments to update.

### X-6 · major · `placed(at:)` edges
**Answer:** Fixed. The Placed snapshot row covers primaries and bridges and says it adds or drops nothing. The Move row covers inserting an absent id. The inputs are spelled out.

### X-7 · major · T-2 fixture
**Answer:** Fixed. T-2 names `newGraphFixture`, `createGraph` and `deletedIDs`, and adds `TestDeleteSourceReportsItsGraphs`.

### X-8 · minor · Async accessor on a failed positions read
**Answer:** Fixed differently, through M-2. The async accessor no longer reads positions.

### X-9 · minor · Lazy placement count; T-6 setup
**Answer:** Fixed. T-3 says why the count is 2, and T-6 names the keys to warm.

### X-10 · minor · Doc targets
**Answer:** Fixed. STEP-6 gives full paths and names the paragraph.

### X-11 · nit · Temptation; T-9/T-10 order
**Answer:** Fixed the order. The places are now named by §6.

### M-1 · blocker · Card text names the content but builds from the placement
**Answer:** Fixed. `displayText` and, after the user's answer, the composer vocabulary build from `evidenceGraphContent(graphID:)` (D-3).

### M-2 · major · Promote and Unpromote read positions they never use
**Answer:** Fixed. The async accessor returns the content, and only the canvas and composer places warm the positions key.

### M-3 · major · The snapshot's key list is copied in several places
**Answer:** Fixed. `placedEvidenceGraphKeys(project:graphId:)` is spread by the two places. `prepare()` keeps its typed queries and adds `positionsKey`: its loads are typed per key, so it cannot spread an untyped list.

### M-4 · major · Skill and comments left false
**Answer:** Fixed. STEP-6 adds the `add-workspace-place` line, the Cap row lists the comments, and the DoD sweep adds the old names.

### M-5 · major · "Placement" names the grid geometry
**Answer:** Fixed. The derived id is `.placedEvidenceGraphSnapshot`, and the plan says "positions" throughout.

### M-6 · major · The second copy of positions is not parked
**Answer:** Fixed. There is an Out row, an idea entry ("The rows still read positions") and a doc comment on `EvidenceGraphRows.positions` (STEP-4).

### M-7 · minor · `isEntityPage` / `isCappedPage` names
**Answer:** Fixed. They are now `countsTowardHiddenCap` and `isHiddenCapped`.

### M-8 · minor · Next adds got S18-11 wrong
**Answer:** Fixed.

### M-9 · minor · Working rule wording
**Answer:** Fixed. STEP-6 rewords the working rule, and the departure is listed under Rules this plan bends.

### M-10 · minor · A deleted graph's camera stays
**Answer:** Fixed by logging it. It is in the Edges section and in the idea file.

### M-11 · minor · Facts written twice; Codebase fit gaps
**Answer:** Fixed. D-1 and D-7 point to §6 macOS, and Codebase fit adds the content accessor, the key list, `EvidenceGraphSnapshotKeys.positions` and the rename.

## Round 2

### X-12 · blocker · Two more tests call `updatingPosition`
**Answer:** Fixed. STEP-5 deletes `positionUpdateKeepsMemberships` and the line-521 assertion.

### X-13 · major · Current state test lines
**Answer:** Fixed. Current state now lists lines 946–947.

### X-14 · major · Which move tests to seed
**Answer:** Fixed. STEP-5 names every test that calls a move method or an arrow key.

### X-15 · minor · A create before the positions load
**Answer:** Fixed. The case is in the Edges section.

### X-16 · minor · Listing the capped entities
**Answer:** Fixed. The Cap row uses `allCases.filter(\.isHiddenCapped)`.

### X-17 · minor · STEP-2 test files
**Answer:** Fixed.

### X-18 · minor · A `catalog-caches.md` row for the new kind
**Answer:** Declined. The "Per-view query results" row covers every kind through `CatalogQueryKey.Kind.descriptor`; no kind has its own row.

### M-12 · blocker · The working rule is rewritten on the writer's say
**Answer:** To user; accepted (user, 2026-12-02).

The maintainability reviewer also noted that the four-key set appears both in `placedEvidenceGraphKeys` and in `EvidenceGraphSnapshotKeys`. **Answer:** logged. The struct's `inputs` are the content's three keys, and no named add changes the set.

## Cost

Plan: 3,722 words at round 1, 4,380 at the verdict (+16%; most of it is the paths and names the executability review asked for).

| Round | Reviewer | Model | Tokens |
| --- | --- | --- | --- |
| 1 | maintainability | opus | 150k |
| 1 | executability | sonnet | 160k |
| 2 | maintainability | opus | — |
| 2 | executability | sonnet | 143k |
