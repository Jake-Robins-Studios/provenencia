# S19-12 — The picture sheet: plan review

**Plan:** [`S19-12-picture-sheet.md`](S19-12-picture-sheet.md) · **Brief:** [S19-D5](../design/S19-D5-picture-sheet.md)
**Verdict:** Round 1: maintainability Fits with changes; executability Not ready. All findings answered below; round 2 follows.
**To user:** M-2, whether pictures can be negative at all (Go), answered in the plan for now as sheet chrome (D-10). The plan is about 5,400 words, over the 4,500 budget.
**Writer's own calls:** X-1's fix lists pictures by the selected Citation's file, as the composer does. That makes "file that cannot take a region" unreachable, so its refusal, its string and AC-2.2's refusal are gone (brief PS-1, PS-8 and the copy table changed with it).
**Cost:** round 1: executability 220,295 tokens, maintainability 200,495 tokens. The plan went from 4,997 to about 5,400 words.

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
