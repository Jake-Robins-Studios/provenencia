# Review — S19-14 Move to Citation

**Verdict:** — (round 2 running)
**Rounds:** 2. **Reviewers:** maintainability (opus), executability (sonnet)

## To user
- None beyond the board: the plan stays `Blocked — on board S19-D6` until the board is drawn and agreed.

## Writer's own calls
- D-3: Move refuses a picture row on another Artifact, or one whose region fails the target Citation's locator, with `observations.picture_off_page`. Insert and update keep the locator error.
- D-4: moving a row to the Citation it already cites is a no-op (no write, no audit).
- D-9: the kit gains `GraphCanvasActionTrigger.secondaryClick` and one hit test (`clickableAction(at:in:)`) shared by mouseDown, mouseUp and hover, rather than a sentence-only right-click path.
- D-15: Move on a row whose Citation is no longer listed opens nothing, as `selectRowCitation` does.
- D-16: the Citation select is off while the chosen Artifact's Citations load.
- D-17: `CitationStepMenuRow` moves to `macos/App/Platform/` (optional badge) so the composer and the Move sheet share it.
- Sheet width 520, as the S19-13 new-term sheet.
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
(pending)

## Cost
Plan: 5,247 words at round 1, 5,498 after the round-1 answers (+4.8%).

| Round | Reviewer | Model | Tokens |
| --- | --- | --- | --- |
| 1 | maintainability | opus | 191k |
| 1 | executability | sonnet | 170k |
