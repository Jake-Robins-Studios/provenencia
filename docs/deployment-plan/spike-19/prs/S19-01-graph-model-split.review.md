# Review — S19-01 The graph model and view split by concern

**Verdict:** Fits with changes — Ready with changes (round 2's blockers fixed in the plan)
**Rounds:** 2. **Reviewers:** maintainability (opus), executability (sonnet)

## To user

None.

## Writer's own calls

- The crosshair cursor fix (D-12) rides in a "no visible change" refactor: today switching tools pushes the crosshair again without a matching pop. Named in the Objective as the one intentional fix.
- Selection becomes `GraphCanvasSelection` in `GraphCanvas/` (D-3), taking the selection part of `docs/ideas/graph-canvas-second-host.md` now rather than leaving it to S19-18, whose scope does not name it.
- `commitDrag` and `moveSubject` are deleted (D-9): they have no production caller.
- The file row's members keep their "file" names (Out row): S19-06 decides what the Artifact switcher lists, so renaming now would guess.
- Form sheets owned by the graph model are sheet cases carrying their state; shared flow objects (DeleteImpact, Unpromote, a row Delete on `pvConfirm(item:)`) are not (D-6).

## Round 1

### X-1 · blocker · The DoD sweep can never pass as written
`isCreating` matches `isCreatingCitation`; feature doc line 272 and map lines name moved symbols.
**Answer:** Fixed — §9 sweep uses `rg -w` with every moved name, allowed hits named; STEP-9 edits feature doc lines 17, 159, 272 and map lines 64, 256 (S19-23 Context), 395 (S19-20 Ships).

### X-2 · blocker · `EvidenceCanvasCard.namedActions(for:)` calls the moved location methods and is in no Step
**Answer:** Fixed — §4 Card actions row; STEP-2 and STEP-6 name `EvidenceCanvasCard.swift`; the Stop list names only S19-02's files.

### X-3 · blocker · The position writer's `Move.from` contract was undecided
**Answer:** Fixed — D-9: the model builds `from` from `gridCell(for:)`, skips nil, snapping stays in `+Moves`; the writer has one entry, `patchAndPersist`.

### X-4 · major · Private members D-9 did not name become cross-file
**Answer:** Fixed — D-13 lists `currentSnapshot()`, `positionsKey`, `graphKey`, `allowsCardMoves` and two setters; D-8 says the Artifact model builds its own keys and reads `session.source(id:)`.

### X-5 · major · `EvidenceGraphLocations` inputs undecided
**Answer:** Fixed — D-11 names every input (`session.source(id:)?.title`), the `canCite` guard as today; the struct keeps private snapshot lookups; `connectComposerLocation`'s signature is listed.

### X-6 · major · The cursor fix contradicts "no visible change"
**Answer:** Fixed — Objective names it the one intentional fix; D-12 says where push and pop live and that `beginEdit`'s disarm pops once.

### X-7 · major · Choices left open in Steps 1 to 3
**Answer:** Fixed — D-2 lists `tool`'s writers and clear-on-arm-only; D-5 the close order and guard mapping; the baseline moves into `EvidenceGraphCardForm` (D-4); D-13 says anything unplaced stays in the main file.

### X-8 · major · STEP-7 placement and access choices
**Answer:** Fixed — §6 macOS places every view type, including `EvidenceGraphDocumentBody` and the width keys; notices take an `onDisarm` closure for focus; Scope says six new files.

### X-9 · minor · Smaller gaps
**Answer:** Fixed — every Step runs the named graph suites; card state named (`EvidenceGraphDocumentBody.cards`); test mappings in STEP-1 and STEP-3; T-4 compares `L10n.string(_:)`.

### M-1 · major · `commitDrag` and `moveSubject` have no production caller
**Answer:** Fixed — D-9; Deletes; STEP-5 rewrites their eight test call sites.

### M-2 · major · The sheet enum left the form state loose
**Answer:** Fixed — D-4: cases carry `EvidenceGraphCardForm`; D-6 says later cases carry their drafts.

### M-3 · major · The docs sweep exempted the map, which names moved members
**Answer:** Fixed — STEP-9 rewrites the map and feature-doc lines; §9 sweep has no blanket map exemption.

### M-4 · major · Selection kept in the main file only for `private(set)`; Out row pointed at a PR that does not take it
**Answer:** Fixed — D-3 and STEP-2 add `GraphCanvasSelection`; `deselect(id:)` dropped; Next adds corrected for S19-18.

### M-5 · minor · The canvas notice split across two files
**Answer:** Fixed — `EvidenceGraphCanvasNotice` and `canvasNotice` move to `EvidenceGraphCanvasNotices.swift`; the legend gets its own file.

### M-6 · minor · Three shapes for a card move
**Answer:** Fixed — D-10: `EvidenceGraphPositionWriter.Move` is the one shape; `gridCell(for:)` returns `CatalogGridCell?`.

### M-7 · minor · The file select and Open go into the header just before S19-06 takes them out
**Answer:** Fixed — `EvidenceGraphArtifactPicker.swift`, composed by the header.

### M-8 · minor · "Artifact" class, "file" members
**Answer:** Declined — S19-06 decides whether the switcher lists every Artifact or only those with a file, which decides what the members mean; renaming now would guess. Out row points at S19-06.

### M-9 · minor · `sourcePageLocation` only forwards; factories missing from Codebase fit
**Answer:** Fixed — D-11 deletes it; Codebase fit lists the `WorkspaceLocation` factories. The composer's copy is an Out row.

### M-10 · minor · Row Delete as a sheet case contradicted the DeleteImpact Out reason
**Answer:** Fixed — D-6 states one rule.

### M-11 · nit · `showsCrosshair` duplicated `isCiteTool`
**Answer:** Fixed — `showsCrosshair` dropped.

## Round 2

### M-12 · blocker · Map lines 218 and 335 still name deleted members; line 218 contradicts D-6; `selectedSubjectID` missing from the sweep
**Answer:** Fixed — STEP-9 rewrites line 218 (names the three values, drops "Delete confirm") and line 335 (`EvidenceGraphSheet.CardKind.bridge`); sweep adds `selectedSubjectID`.

### X-10 · blocker · Same two map lines (duplicate of M-12)
**Answer:** Fixed — as M-12.

### X-11 · blocker · `primary(in:id:)`, `shiftSelectHeld`'s setter and `sourceRow` cross files but D-13 did not list them
**Answer:** Fixed — D-13 lists them.

### X-12 · major · Who warms and awaits the Artifact model's keys
**Answer:** Fixed — D-8: `artifact.warm()` and `await artifact.ready()` at today's places in `prepare()`.

### X-13 · major · Clearing of hover, `connectHoverPoint`, `fileOpenError` per toggle
**Answer:** Fixed — D-2: each toggle and disarm clears exactly what today's function does.

### X-14 · major · Who computes a move's `to`; `moveSubjects`'s signature; how rewritten tests assert
**Answer:** Fixed — D-10.

### X-15 · minor · Smaller gaps
**Answer:** Declined — each is covered by an existing line (STEP-1's test mapping, the `onDisarm` closure, the Stop condition's line count); no change.

Also from round 2's maintainability notes: Codebase fit now names `GraphCanvasPointerToolMode` beside `EvidenceGraphTool`.

## Cost
Plan: 4,060 words at round 1, 4,816 after round 2's fixes, trimmed to 4,550 at the verdict (12% over round 1: the two enums' and the selection value's decisions are new content; repeated symbol lists in Scope and Current state were cut).

| Round | Reviewer | Model | Tokens |
| --- | --- | --- | --- |
| 1 | maintainability | opus | 190k |
| 1 | executability | sonnet | 146k |
| 2 | maintainability | opus | 128k |
| 2 | executability | sonnet | 151k |
