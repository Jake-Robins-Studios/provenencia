# Review — S20-11 Hidden Source pages count toward the cache cap

**Verdict:** pending round 2
**Rounds:** 2. **Reviewers:** maintainability (opus), executability (sonnet)

## To user
- None.

## Writer's own calls
- D-5: a graph's camera and Citations memory are dropped when the graph is deleted, not when the cap evicts its pages, so a graph reopened after eviction keeps its view.
- D-6 widened to `sourcesOfType` (from M-3): the Source type page's preview keeps one memo, as the Move dialog does.
- D-7: the composer tests drop the graph's key with `session.release(_:)`, and `release`'s comment widens to any key no place shows.

## Round 1

### M-1 · blocker · The graph id of a `.citationsByArtifact` key would be declared three times in one arm
`applyHiddenPolicy(followsOwnId:)` reads `ownId`, so the arm's two refreshes pick `citationGraphId` by hand beside the new `deletedWithId`.
**Answer:** Fixed — D-3: `followsOwnId` reads `deletedWithId`, and the two refreshes become `followsOwnId`; Current state row "Own-id refresh"; STEP-1 check; Scale names the extra descriptor read.

### M-2 · major · The "Graph view memory" row in `catalog-caches.md` becomes false
**Answer:** Fixed — STEP-6 gives the row's new Lifetime cell.

### M-3 · minor · `sourcesOfType(typeID:)` keeps the shape D-6 removes
**Answer:** Fixed — D-6 covers both cases; AC-3.2, T-5.

### M-4 · minor · `deletedWithId` can exist without `deletedWith`
**Answer:** Fixed — D-2: `make` preconditions that a closure comes only with a `deletedWith`. The struct stays rejected: `propertyTerms` has no entity and still reads `ownId` through `followsOwnId`.

### M-5 · minor · `evict(nil, …)` as a wildcard
**Answer:** Fixed — D-4: the cap calls `evictHiddenEntities(_:)` *(new)*; `evict(_:ids:)` keeps one entity.

### M-6 · minor · D-7 uses `release(_:)` against its comment
**Answer:** Fixed — D-7 widens the comment; Current state row "One-key drop".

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
**Answer:** Fixed — D-7 states neither test applies a location; T-2 uses `EvidenceGraphCitationMemory().showing(artifactID:)`.

### X-7 · minor · No step edits the comments
**Answer:** Fixed — §6 macOS lists them; STEP-1 and STEP-2 do them.

### X-8 · minor · Swift checks cannot run on Linux
**Answer:** Declined — the implementer runs on the Mac, as every Swift plan in this spike; STEP-5's and STEP-1's `rg` checks run anywhere.

## Cost
Plan: 3,438 words at round 1, 3,859 after the answers (+12%), after a trim; the rest is STEP-6's exact doc wording that X-4 asked for.

| Round | Reviewer | Model | Tokens |
| --- | --- | --- | --- |
| 1 | maintainability | opus | 141k |
| 1 | executability | sonnet | 123k |
