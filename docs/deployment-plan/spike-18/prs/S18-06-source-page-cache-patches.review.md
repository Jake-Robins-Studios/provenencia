# Review — S18-06 A Source page save changes only its rows in the cache

**Verdict:** Fits with changes — Ready with changes (round 1)
**Rounds:** 1. **Reviewers:** maintainability (opus), executability (sonnet)

## To user

- M-1: the map said the metadata board's patch stays. Fold the board rows into the one page-write mutation, or keep `.wroteMetadataBoard` beside it? Recommended: fold it in. **Answered (user, 2026-12-01): fold it in.** The map's working rule and scope entry change in STEP-8.

## Writer's own calls

- One mutation carrying an ordered list of writes (`.wroteSourcePage(sourceId:writes:)`), not one mutation per row kind.
- Board host's optimistic setter patches the cache at once (the getter reads the cache), rather than the host holding the rows.
- `setMetadataRows` returns false on equal rows, so the board's second patch per write is a no-op.
- The Artifact delete drops its row through a client mutation until the engine reports Artifact deletes (idea line).
- Tests script engine-shaped effects in `FakeStore.nextWriteEffects` rather than teaching the fake.

## Round 1

### M-1 · blocker · Two mutations write rows of the same cached Source page
`.wroteMetadataBoard`/`metadataBoard()` already patch board rows, Artifact owners included; D-2's `.artifact(_, metadata:)` was a second writer of `artifactMetadata` and a per-case optional slot. Better shape: a `.metadataRows(owner:entries:)` case and a list of writes; `applySavedMetadata`, `.wroteMetadataBoard`, `metadataBoard()` go.
**Answer:** To user → fold it in (2026-12-01). Fixed — D-1, D-2, D-6, D-7, Codebase fit, STEP-5, STEP-6, STEP-8.

### M-2 · major · `sourcePageWrite()` is the third copy of the page-key guard
**Answer:** Fixed — D-11 and Codebase fit: `CatalogQueryPatch.sourcePage(_:)`, used by `updatedSourceShell()` and `sourcePageWrite()`.

### M-3 · major · Each board write patches twice; two "changed" rules on one struct
**Answer:** Fixed — D-3: `setMetadataRows` returns false on equal rows; AC-2.4 and T-6 assert one revision move; T-3 pins the rule.

### M-4 · major · STEP-5 left false skill and doc lines (add-workspace-place 62, 64, 180; rule 2's wording; rule 4)
**Answer:** Fixed — STEP-8 lists each line and its new wording.

### M-5 · minor · `shownRows` written by two types; no typed host
**Answer:** Fixed — D-9: `SourcePageModel.metadataHost`; the host owns the rule through `takeCachedRows(_:)`.

### M-6 · minor · `apply(_:)` away from the struct's row writers, overloaded name
**Answer:** Fixed — `CatalogSourceWorkspace.write(_:)` in `GenealogyStore.swift` beside `setMetadataRows`. D-6 notes `CitationComposerContext.applyWrite` is another type.

### M-7 · minor · `.deletedArtifact` is a client report while other deletes come from the engine
**Answer:** Fixed — Out row and STEP-8 line in `docs/ideas/catalog-query-layer.md`.

### M-8 · nit · Sweep checks `fingerprint`
**Answer:** Fixed — removed from STEP-8's check.

### X-1 · major · How `apply` reaches `shownRows`
**Answer:** Fixed — same as M-5.

### X-2 · major · Board setter patches the cache twice
**Answer:** Fixed — same as M-3.

### X-3 · major · Test fixtures and drivers unnamed
**Answer:** Fixed — §8 Fixtures paragraph names `makeStore(artifacts:)`, `catalogArtifact`, `openSheet(_:_:at:)`, `openAddSheet(_:)`, `sheet.draft.label`, `sheet.save()`, `askDeleteArtifact(id:)`; ids are `p1`, `p2`, `a0…a499`.

### X-4 · minor · STEP-2 too big; check missed two suites
**Answer:** Fixed — split into STEP-2 (reads the handle), STEP-3 (notes, credibility), STEP-4 (Artifacts), STEP-5 (board rows); STEP-5's check runs `SourceMoveModelTests` and `SourceListEntryTests`.

### X-5 · minor · `rg` check missed `notes[idx] =`
**Answer:** Fixed — STEP-5's pattern matches a subscripted assignment.

### X-6 · minor · D-5 read not copyable
**Answer:** Fixed — the macOS sketch gives the exact computed property.

### X-7 · minor · STEP-5 wording, doc paths, T-7 values
**Answer:** Fixed — STEP-8 gives each line's wording and full paths; T-8 names the `CatalogSourcePageWrite` value for each rewritten test; `invalidationsComeFromRegistrySpecs` named in §4.

### X-8 · minor · Plan was Draft
**Answer:** Fixed — status Planned after this review.

## Cost

Plan: 4,113 words at round 1, 4,760 at the verdict (board rows joined the scope and STEP-2 split into four).

| Round | Reviewer | Model | Tokens |
| --- | --- | --- | --- |
| 1 | maintainability | opus | — |
| 1 | executability | sonnet | 143k |
