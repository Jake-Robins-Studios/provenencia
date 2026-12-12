# Review — S19-14 Move to Citation

**Verdict:** Fits with changes — Ready with changes (every finding answered; no blocker open)
**Rounds:** 2. **Reviewers:** maintainability (opus), executability (sonnet)

## To user
- None. The board was drawn and handed over on 2026-12-12; the plan took its frames and went to `Planned`.

## Writer's own calls
- D-3: Move refuses a picture row on another Artifact, or one whose region fails the target Citation's locator, with `observations.picture_off_page`. Insert and update keep the locator error.
- D-4: moving a row to the Citation it already cites is a no-op (no write, no audit).
- D-9: the kit gains `GraphCanvasActionTrigger.secondaryClick` and one hit test (`clickableAction(at:in:)`) shared by mouseDown, mouseUp and hover, rather than a sentence-only right-click path.
- D-15: Move on a row whose Citation is no longer listed opens nothing, as `selectRowCitation` does.
- D-16: the Citation select is off while the chosen Artifact's Citations load.
- D-17: `CitationStepMenuRow` moves to `macos/App/Platform/` (optional badge) so the composer and the Move sheet share it.
- `PVCitationMenuRow` is a Recipe under `DesignSystem/Recipes/CitationMenuRow/`; its locator words move to `CitationLineDisplay.locatorWords(_:)`.
- The Move sheet lists Citations in the order the Citations control lists them (the brief's "oldest first" dropped: the list is ordered by id today).
- Sheet width: the plan's 520 was replaced by the board's 480.
- A sentence's toast names the bridge Subject's ref (CRL-…), not one row's.

## Round 1

### M-1 · blocker · A second reader of a Subject's connection facets
**Plan:** D-1 read the sentence's rows with a new query beside `deleteimpact`.
**Codebase:** `core/database/deleteimpact/connection.go` `listSubjectObs` already reads them; `connectrules.Edge` / `isEdgeTx` own the edge test.
**Answer:** Fixed — D-1 exports `deleteimpact.SubjectConnectionFacets` (adds `o.citation_id` to `sqlSubjectObservations`); D-2 takes the edge flag from `isEdgeTx`. Origin-aware `IsEdgePair` vs `Edge` is left as is: not this PR's call.

### M-2 · blocker · FakeStore would mirror the engine's sentence expansion
**Plan:** D-8 had the fake expand a sentence.
**Codebase:** `.cursor/rules/swift-tests.mdc` (no engine rule in the fake; `script.enter` / `script.fail`).
**Answer:** Fixed — D-8: the fake calls `script.enter(CoreMethod.moveObservation, …)` and returns the named row only.

### M-3 · blocker · Edit Citation reads the first sentence row after an extra row moves
**Plan:** Reach row did not cover a bridge whose rows sit on different Citations.
**Codebase:** `composerLocationForBridgeCitation` takes any cited row.
**Answer:** Fixed — D-11 `EvidenceCitedPropertyMarks.sentenceObservations(of:)`; T-7; Reach row.

### M-4 · blocker · Depiction check and change builder copied for Move
**Plan:** STEP-1 re-implemented the page check and the audit change.
**Codebase:** `observations.resolveDepiction`, `observationUpdateChange`.
**Answer:** Fixed — D-3 splits `depictionCitationTx` out of `resolveDepiction`; D-5 adds a `citation_id` case to `observationUpdateChange`.

### M-5 · major · Brief allowed a second Citation picker (list)
**Codebase:** `CitationComposerEvidenceColumn.swift` `CitationStepMenuRow`.
**Answer:** Fixed — brief MV-5 is a PVSelect with that row; D-17 moves the row to `Platform/`.

### M-6 · major · Artifact switcher copied from the Citations control
**Codebase:** `EvidenceGraphCitationsControl.swift`.
**Answer:** Fixed — D-17 extracts `EvidenceGraphArtifactSelect`; STEP-6.

### M-7 · minor · Bools for row / picture / sentence
**Answer:** Fixed — D-14 `Moving` enum.

### M-8 · minor · Written twice (D-4/D-5 re-listed Codebase fit)
**Answer:** Fixed — D-4 and D-5 trimmed to the choice.

### X-1 · blocker · Board not drawn
**Answer:** Status stays `Blocked — on board S19-D6`; the user agrees the board.

### X-2 · blocker · Where the sheet's subtitle comes from
**Answer:** Fixed — D-14 draft carries the subtitle; D-15 builds it from `EvidenceCardRowLayout.spoken` or `EvidenceBridgeEdgeSummary.sentence`.

### X-3 · major · "First sentence row" undefined
**Answer:** Fixed — D-11.

### X-4 · major · Artifact id for the picture check and error mapping
**Answer:** Fixed — D-3 (`sqlCitationArtifactFile` gains `c.artifact_id`; `ErrPictureOffPage`).

### X-5 · major · No fixture for a cited bridge
**Answer:** Fixed — T-1 uses `subjectvocabtest.Install` plus `connect.CreateCitedBridge`; T-3 uses `likenessFixture`.

### X-6 · major · `TestSavedWriteIsNeverReportedFailed` row missing
**Answer:** Fixed — STEP-2 adds the row (28 → 29).

### X-7 · major · Kit hover and filter for right-click
**Answer:** Fixed — D-9.

### X-8 · major · FakeStore pattern, `performRowMenuAction` signature, sheet switches, focus, loading
**Answer:** Fixed — D-8, D-12, D-14, D-16.

### X-9 · minor · Paths, `message(for:)` case, `listedCitationsHandle`
**Answer:** Fixed — Strings, STEP-8 full paths, D-16.

### X-10 · minor · Swift checks run only on a Mac
**Answer:** Noted; the Implementer block already says so.

### X-11 · minor · `sqlUpdateObservation` not in `update.go`
**Answer:** Declined — it is at `core/database/observations/update.go`.

## Round 2

### M-9 · blocker · Shared Citation menu row moved to `Platform/`, not promoted to a Recipe
**Codebase:** `add-ui-component` (promote to `Recipes/` for a second feature); `docs/macos-client-patterns.md` (`Platform/` is not a screen); `.cursor/rules/design-system-layers.mdc`.
**Answer:** Fixed — D-17, Codebase fit, Deletes, STEP-6: `DesignSystem/Recipes/CitationMenuRow/PVCitationMenuRow.swift` taking `CitationLineDisplay.ListedText`, locator words and a badge; `CitationLineDisplay.locatorWords(_:)`; a kit README row; T-13 covers the words. Brief inventory updated.

### X-13 · major · Stale D/T references in §11
**Answer:** Fixed — D-10, T-3 / T-10, D-5, D-6.

### X-12 · major · STEP-5 depends on STEP-7
**Answer:** Fixed — STEP-5 adds `beginMoveRow` / `beginMoveSentence` as stubs that STEP-7 fills; T-8 moves to STEP-7's Check; STEP-3's Check names a build and `ObservationEntryModelTests`.

### X-14 · major · `wired` set in FakeStore
**Answer:** Fixed — D-8 adds `CoreMethod.moveObservation` to `FakeStore.script`'s `wired`; the fake does not edit `observationsByGraph`.

### X-15 · major · Sheet model API unspecified
**Answer:** Fixed — D-14 `chooseMoveArtifact(_:)`, `chooseMoveCitation(_:)`, the moved ref in the draft, the target ref from its listed row; D-16 `rereadCitations(artifactID:)` and list order; D-17 the extracted select's parameters and id `evidenceGraph.move.artifactSelect`.

### X-16 · major · `sentenceObservations` before the rule loads
**Answer:** Fixed — D-11: empty while `placed.rule` is nil; D-12: the sentence target is checked through a non-empty `sentenceObservations`.

### X-17 · minor · Picture check choices and fixtures
**Answer:** Fixed — D-3 (current Artifact via `depictionCitationTx` on the own Citation; only `locator.ErrInvalid` maps; no file stays `ErrInvalid`); T-1 re-points one spouse row by `UPDATE`; T-2 uses `observationstest.LikenessRegion` / `Crop`.

### X-18 · minor · Menu type touch points
**Answer:** Fixed — D-12 (`parse` loops `.move`, the case sits before the edit default, `openRowMenu` sentence branch); STEP-5 names `EvidenceGraphModelTests.swift`.

### X-19 · minor · Sentence paint, right-click on the pencil
**Answer:** Fixed — D-13 names `PVColor.surfaceHover` under the body text; a right-click on the pencil opens nothing (intended).

### X-20 · minor · STEP-6 omits T-13
**Answer:** Fixed.

## Cost
Plan: 5,247 words at round 1, 5,498 after round 1, 5,741 at the verdict (+9%, inside the 10% line; over the 5,500 warning — the round-2 additions are names and choices the implementer needed, not repeats).

| Round | Reviewer | Model | Tokens |
| --- | --- | --- | --- |
| 1 | maintainability | opus | 191k |
| 1 | executability | sonnet | 170k |
| 2 | maintainability | opus | 183k |
| 2 | executability | sonnet | 190k |
