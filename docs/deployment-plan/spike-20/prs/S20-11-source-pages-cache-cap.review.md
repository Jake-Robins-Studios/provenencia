# Review — S20-11 Hidden Source pages count toward the cache cap

**Verdict:** Fits with changes — Ready with changes
**Rounds:** 2. **Reviewers:** maintainability (opus), executability (sonnet)

## To user
- None.

## Writer's own calls
- D-5: a graph's camera and Citations memory are dropped when the graph is deleted, not when the cap evicts its pages, so a graph reopened after eviction keeps its view.
- D-6 widened to `sourcesOfType` (from M-3): the Source type page's preview keeps one memo, as the Move dialog does.
- D-7: `resetForInvalidation()` stays (the map's "or stays if the plan finds none"): both composer tests keep their graph on screen, and no app path clears a visible key's value.
- `entityId` named for both its readers (the cap and delete, and `followsOwnId`), from round 2's maintainability note.

## Round 1

### M-1 · blocker · The graph id of a `.citationsByArtifact` key would be declared three times in one arm
`applyHiddenPolicy(followsOwnId:)` reads `ownId`, so the arm's two refreshes pick `citationGraphId` by hand beside the new `entityId`.
**Answer:** Fixed — D-3: `followsOwnId` reads `entityId`, and the two refreshes become `followsOwnId`; Current state row "Own-id refresh"; STEP-1 check; Scale names the extra descriptor read.

### M-2 · major · The "Graph view memory" row in `catalog-caches.md` becomes false
**Answer:** Fixed — STEP-6 gives the row's new Lifetime cell.

### M-3 · minor · `sourcesOfType(typeID:)` keeps the shape D-6 removes
**Answer:** Fixed — D-6 covers both cases; AC-3.2, T-5.

### M-4 · minor · `entityId` can exist without `deletedWith`
**Answer:** Fixed — D-2: `make` preconditions that a closure comes only with a `deletedWith`. The struct stays rejected: `propertyTerms` has no entity and still reads `ownId` through `followsOwnId`.

### M-5 · minor · `evict(nil, …)` as a wildcard
**Answer:** Fixed — D-4: the cap calls `evictHiddenEntities(_:)` *(new)*; `evict(_:ids:)` keeps one entity.

### M-6 · minor · D-7 uses `release(_:)` against its comment
**Answer:** Superseded by X-A in round 2: D-7 no longer calls `release(_:)`.

### M-7 · minor · A deleted Artifact's Citation lists
**Answer:** Fixed — Edges, Neighbors, and an Out row: accepted, stale through `citations`, gone with the graph.

### M-8 · minor · Written once
**Answer:** Fixed — Deletes holds production names only; the test edits live in D-7.

### X-1 · blocker · T-1 counts one entity too many
With s49 on screen the hidden set is 51, so g0 leaves at s49.
**Answer:** Fixed — T-1 asserts after s48 (50 hidden, all held), s49 (g0 gone), s50 (t1 gone), s51 (s0 gone).

### X-2 · major · Fixtures unnamed
**Answer:** Fixed — T-1 names `sourcesByProject`, `suggestionsByType`, `settleWrites()`; T-2 names its values; T-4 how the second model is built.

### X-3 · major · The version bump has no step
**Answer:** Fixed — STEP-6: 0.82.2 in `VERSION`, `core/version.go` and the four `MARKETING_VERSION` lines, its own commit.

### X-4 · major · STEP-6 doc edits half specified
**Answer:** Fixed — STEP-6 gives every cell and sentence, and full paths.

### X-5 · minor · "Every reader" unlisted
**Answer:** Fixed — D-3 lists them and names the `ownId` readers that stay. The unbacked stop condition is removed.

### X-6 · minor · D-7 and T-2 small choices
**Answer:** Fixed — T-2 uses `EvidenceGraphCitationMemory().showing(artifactID:)`. The D-7 half was wrong and is superseded by X-A.

### X-7 · minor · No step edits the comments
**Answer:** Fixed — §6 macOS lists them; STEP-1 and STEP-2 do them.

### X-8 · minor · Swift checks cannot run on Linux
**Answer:** Declined — the implementer runs on the Mac, as every Swift plan in this spike; STEP-5's and STEP-1's `rg` checks run anywhere.

## Round 2

### X-A · blocker · D-7's `session.release(model.graphKey)` is a no-op in both composer tests
`makeModel` in `CitationComposerModelTests` applies a `.sourceGraph` location (:238), so the graph key is visible and `release(_:)` returns early.
**Answer:** Fixed — D-7: `resetForInvalidation()` stays, its comment says why; the composer tests are unchanged. The map's scope entry allows it ("or stays if the plan finds none").

### X-B · blocker · `invalidateAllMatching` (:731) calls `invalidateAll`
**Answer:** Fixed — D-7 deletes the test with the function; Current state names it; STEP-5's check is `rg -n "invalidateAll" macos`.

### X-C · major · Reach and the stop condition disagree on holders
**Answer:** Fixed — Reach row "A place's own holders of these keys" lists them and exempts previews; the stop condition's `rg` excludes them.

### X-D · minor · T-1, T-4 small choices
**Answer:** Fixed — T-1 names both locations; T-4: `makeModel` gains an `origin` parameter defaulting to s1.

### X-E · minor · Patterns doc anchor
**Answer:** Fixed — STEP-6 quotes the anchor.

### Maintainability (no blocker; three notes)
- The `add-workspace-place` Refresh row's `followsOwnId` clause. **Answer:** Fixed — STEP-6.
- `docs/ideas/performance-possibilities.md` names `sourcesOfType(typeID:)`. **Answer:** Fixed — STEP-6 and the sweep.
- `deletedWithId` names two concepts. **Answer:** Fixed — renamed `entityId`.

## Cost
Plan: 3,438 words at round 1, 3,904 at the verdict (+14%), after a trim; the growth is STEP-6's exact doc wording (X-4, round 2's two doc lines) and T-5.

| Round | Reviewer | Model | Tokens |
| --- | --- | --- | --- |
| 1 | maintainability | opus | 141k |
| 1 | executability | sonnet | 123k |
| 2 | maintainability | opus | 158k |
| 2 | executability | sonnet | 147k |
