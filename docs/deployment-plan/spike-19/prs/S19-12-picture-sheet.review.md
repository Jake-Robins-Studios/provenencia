# S19-12 — The picture sheet: plan review

**Plan:** [`S19-12-picture-sheet.md`](S19-12-picture-sheet.md) · **Brief:** [S19-D5](../design/archive/S19-D5-picture-sheet.md)
**Verdict:** After 2 rounds: maintainability Fits with changes; executability Not ready in round 2, with every finding Fixed below. No blocker is open. The S19-D5 board was drawn on 2026-12-11. It settled open questions 1–3: the sheet is 720 by 1120 wide, the page area 430 by 880, "Page 23 of 40" shows on a PDF, the edit tile is smaller and muted, and the file-not-showing and cut-failed notices are danger. The plan is Planned.
**To user:** M-2, whether pictures can be negative at all (Go), answered in the plan for now as sheet chrome (D-10). The plan is 5,500 words, over the 4,500 budget.
**Writer's own calls:** X-1's fix lists pictures by the selected Citation's file, as the composer does. That makes "file that cannot take a region" unreachable, so its refusal, its string and AC-2.2's refusal are gone (brief PS-1, PS-8 and the copy table changed with it).
**Cost:** round 1: executability 220,295 tokens, maintainability 200,495; round 2: executability 222,062, maintainability 155,943. The plan went from 4,997 to about 5,500 words.

## Round 1 — maintainability

### M-1 · blocker · A second notice ladder beside `DepictionDrawing.captionState`
**Fixed:** D-13. The sheet maps `drawing.captionState` with `notice(for:)`, which has no order of its own; `EvidenceCardPictureNotice` and the refusal enum are gone. The shared tone part is **Declined**: the composer shows a caption and the sheet shows a Callout, so each host tones its own chrome. That is recorded as an Out line.

### M-2 · blocker · A client rule per value type for whether a value can be negative
**To user**, and partly Fixed now. `ObservationValueSheet.offersNegative` is gone. D-10 makes "no Negative" sheet chrome in the picture form, and Go's rule stays as it is. The map's S19-16 entry says that once the composer's picture dialog goes, no screen authors a negative picture. Whether Go should make depictions non-negatable (`propertymeta` `Negatable: false`) is the user's call. Note: `negationAllowed` would then refuse re-saving an existing negative picture (AC-3.6).

### M-3 · major · Three stored facts for one open picture sheet
**Fixed:** D-1 and D-8. `entry.picture` is gone. The controller reads the drawing through `pictureDrawing`, set once in `init`, and a `didSet` on `sheet` drops `pictureSheet`. The "no picture" case is a guard with no test.

### M-4 · major · Picture strings in `L10n.EvidenceGraph`
**Fixed:** D-20 adds `L10n.Depiction`. The S19-16 map entry now moves the `depiction*` keys into it.

### M-5 · major · Next adds sets up a client copy of Go's region check for S19-14
**Fixed:** Next adds names `locator.ValidateDepictionRegion` in Go. STEP-9 logs the existing no-page mirror in `docs/ideas/depictions-and-likenesses.md`.

### M-6 · minor · A second builder of `DepictionDrawingInput`
**Fixed:** D-4. There is one `init(locator:citationIsSaved:artifact:…)` and one `ArtifactLocatorCapabilities.init(artifact:)`, and the composer calls both.

### M-7 · minor · D-4 re-derives the selected Citation
**Fixed:** D-5 uses `selectedCitationID` and `shownRow`.

### M-8 · minor · A second optional field on the open row
**Fixed:** D-17. `SavedValue` is `.text` or `.image`.

### M-9 · minor · Brief inventory names the panel and chrome as recipe and component
**Fixed:** both are feature views, in the brief and in § 6 macOS.

### M-10 · minor · Deletes miss what D-2 leaves dead or false
**Fixed:** D-2 removes `EvidenceCardOpening`, `open(_:)` returns `Bool` and `refused` has no payload. Deletes lists the false comments.

### M-11 · minor · Widths repeat constants
**Fixed:** D-18 names `PVFormDialog.defaultWidth`. Open question 1 reads `PVProvenanceColumns.panelWidth` by name.

### M-12 · nit · Small duplicates
**Fixed:** `EvidenceCardPictureSheet.viewer` is gone (the sheet uses `drawing.viewer`). **Declined:** `regionHidden` is not a copy of `depictionCaptionHidden`, because the composer's string points at a button the sheet lacks (§ 6 Strings). `regionSymbol` is already logged in the ideas file.

## Round 1 — executability

### X-1 · blocker · Pictures never reach the card's list
Confirmed: `rowPropertyOptions` passes `capabilities: .none`, and `isOffered` drops depictions before the `offeredOnCard` filter. **Fixed:** D-3 passes the selected Citation's capabilities, and T-4 covers both a PDF and an audio file (see Writer's own calls).

### X-2 · major · The add and edit save paths for a depiction are not specified
**Fixed:** D-8 follows `+Authoring`: it takes the draft before `saveRow`, saves through `withSaveInput`, checks `isRedrawn` on an edit, and catches `DepictionRenderFailed`. T-5 covers the catch.

### X-3 · major · How the sheet builds and attaches its input
**Fixed:** D-7 covers the weak attach, `savedDraft`, `isBlocked` and the late-read drop. D-16 covers the source.

### X-4 · major · No selected Citation, or a list not loaded
**Fixed:** D-5 refuses with `addPropertyNeedsCitation` (T-7). The list is loaded whenever the control shows a selected Citation. An edit with nothing found shows the cannot-cut notice (D-6).

### X-5 · major · Fixtures cannot express the tests
**Fixed:** § 8 has a fixture paragraph: JPEG and audio Citations, a locator with a page, and a depiction payload and polarity on `entryObservation`. Each test awaits the load, then installs the image. The failed cut is tested at the controller (T-5), and the no-image case is tested as cannot-cut (T-9).

### X-6 · major · Existing tests that change are not named
**Fixed:** STEP-4 names `propertyOptionsListOnlyWhatTheCardEdits` and `anEditOfANameOrDateOpensTheSheet` (line 660). STEP-6 names `doubleClickOnANameOrDateRowOpensTheSheet`.

### X-7 · major · The row behind needs layout and a project folder
**Fixed:** STEP-8 covers `EvidenceCardOpenRowLayout`'s tile rect and `paintOpenRow`'s project folder. T-11 is a layout test.

### X-8 · major · Steps too large
**Fixed:** there are now nine steps, with the controller, the sheet model and the graph wiring apart.

### X-9 · minor · `hold(page:)` semantics
**Fixed:** D-14 says it navigates, then holds; `load` and `unload` clear it; and a `setPage` to another page is a no-op. T-3 covers `unload`.

### X-10 · minor · `rowCitation(id:)` signature
**Fixed:** D-6 gives it as `async -> CatalogCitation?` and keeps the NSLog.

### X-11 · minor · Composer pieces into panel slots
**Fixed:** D-15 maps each piece to its slot.

### X-12 · minor · `add-depiction-value` line
**Fixed:** STEP-9 names line 14's paragraph.

### X-13 · nit · Doc comments on `propertyOptions`
**Fixed:** listed in Deletes and done in STEP-3.

## Round 2 — maintainability

Verdict: Fits with changes. Round-1 answers check out. M-12's evidence named the wrong twin; it is corrected below.

### M2-1 · minor · A second caption table; S19-16 would move keys nothing reads
**Fixed:** Deletes rewords `DepictionCaptionState`'s doc comment. The map's S19-16 entry deletes `text`, `isWarning` and the composer-only keys, and moves only the keys the sheet reads. § 6 Strings names `depictionRegionHidden` and `depictionNeedsPage` as the twins.

### M2-2 · minor · `rowPropertyOptions` becomes a pass-through
**Fixed:** D-3. It goes; the controller calls `propertyOptions`. STEP-3 names the test lines.

### M2-3 · minor · Read closures shaped like event callbacks
**Fixed:** D-3 and D-8. `selectedCapabilities` and `pictureDrawing` are `init` parameters beside `selectedCitationID`, with defaults, and the fixture at line 64 passes them.

### M2-4 · minor · Catalog types in the viewer's value types
**Fixed:** D-4 and D-16. A host-side `CatalogArtifact` extension gives `viewerKind` and `viewerSource(projectDir:)`, so the viewer file names no catalog type.

### M2-5 · minor · The open row's image has no loader
**Fixed:** D-17. `likenessRelPaths` includes the open row's image, and the row paints with `painter.tile`. The case is named `.likeness(relPath:)`.

### M2-6 · nit · Two test callers of `open(_:)`
**Fixed:** STEP-4 names `EvidenceGraphModelTests.swift` lines 2141 and 2151.

### M2-7 · nit · Stale decision references
**Fixed:** § 11 and the map line are renumbered. The S19-11 map line is marked as superseded by `Written.depictionLocator`.

## Round 2 — executability

Verdict: Not ready. Every finding below is Fixed; there is no third round.

### X2-1 · major · Callers of `open(_:)` that compare the old enum
**Fixed:** STEP-4 rewrites every `open(...) ==` assertion as a `Bool` check.

### X2-2 · major · Callers of `savedValue` that compare a `String`
**Fixed:** STEP-4 names lines 597, 638, 642 and 659, and rewrites them as `.text(…)`.

### X2-3 · major · The fixtures cannot express the PDF, the extra Artifacts or a no-page Likeness
**Fixed:** § 8 Fixtures gives `artifactMediaType`, `extraArtifacts` and `extraCitations`, the `graph.artifactIDs` entries and `selectCitation`, plus `obs-photo-likeness` and `obs-nopage-likeness`.

### X2-4 · major · T-8 cannot redraw on a PDF with the test image hook
Confirmed: `installImageForTesting` sets page 1. **Fixed:** the redraw runs on `obs-photo-likeness` (JPEG), and the fixture note says why.

### X2-5 · major · Nothing for a test to await
**Fixed:** D-7 adds `loadTask`. § 8 says to await it before installing the image.

### X2-6 · major · The sheet has no Citation or Artifact source
**Fixed:** D-7 adds `load(citation:artifact:projectDir:)`, which stores both and builds the input from them. D-5 and D-6 say who calls it.

### X2-7 · major · STEP-5's check needs STEP-6's code
**Fixed:** T-9 is split. T-9 (the notice) runs in STEP-5, which now carries the fixtures; T-12 (the save gate) runs in STEP-6.

### X2-8 · major · AC-3.5's Save off is not delivered
Confirmed: an unchanged edit's preview is `.saved`. **Fixed:** D-12's gate adds `input.needsPage`, and T-12 asserts it.

### X2-9 · minor · Stale decision IDs
**Fixed** in round 2 (M2-7).

### X2-10 · minor · Where the closures are set
**Fixed** in round 2 (M2-3): they are `init` parameters with defaults, given by the entry's builder.

### X2-11 · minor · The shared form draws Negative outside its switch
**Fixed:** STEP-7 skips that row for `.depiction`.

### X2-12 · minor · `rowEditorsAndOptions`
**Fixed** in round 2: STEP-3 names it, with lines 46 and 50.

### X2-13 · minor · Another caller of `EvidenceCardOpenRowLayout.init`
**Fixed:** STEP-8 names `EvidenceSubjectCardLayout.swift` line 83 and the five test calls.

### X2-14 · minor · Width assertions
**Fixed:** STEP-7 names `EvidenceGraphSheetTests` lines 83 and 98.

### X2-15 · minor · AC-1.11 is nearly unreachable
**Fixed:** AC-1.11 now has two cases: a failed cut before Save shows the notice with Save off, and a cut failing while Save runs shows the render-failed message (T-5).

### X2-16 · nit · Small gaps
**Fixed:**
- T-9 installs the image before the hint case.
- `commit(_:) -> Bool`.
- `addPropertyNeedsCitation` is listed under `L10n.EvidenceGraph`.
- With no drawing, the error is `observationSaveFailed`.
- T-6 reads the FakeStore's saved Observation.
