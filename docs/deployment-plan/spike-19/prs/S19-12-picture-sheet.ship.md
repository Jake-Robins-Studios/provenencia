# Ship log — S19-12 The picture sheet

**Plan:** [`S19-12-picture-sheet.md`](S19-12-picture-sheet.md) · **Branch:** `s19-12-picture-sheet` · **PR:** #1263
**State:** ready

## Round 0 — implement
Head `09cb1421d`. Lint PASS. Report deviations:
1. `EvidenceCardLiveRowView` property step clears the error on typing (AC-2.3); file not in STEP-4's list.
2. Open row of a saved picture is 60 high with a 24 pt muted tile (read from D-17, T-11).
3. `ArtifactViewerPanel` gained an optional `pageHeight` ("page area 430 / 880" read as heights).
4. Panel `trailing` slot wrapped in a trailing-aligned `HStack` frame.
5. Picture form owns the save-error Callout; `EvidenceGraphRowValueForm` hides its Callout and Negative for a depiction.
6. `EvidenceCardView.likenessRelPaths(rows:open:)` made static for T-11.
7. Added `ArtifactPDFViewportPageTests.aHeldPageSnapsBackAndReportsNothing` (D-14).
8. `ArtifactPDFHostView.sync` takes `holdsPage` defaulting to `false`.

## Round 1 — review
Gate (beside review): PASS (no perf). Reviewers: CON, MNT, UX, SEC+PRF (route-reviewers: all four RUN).

| ID | Lens | Severity | Title | Decision | Evidence / reason |
| --- | --- | --- | --- | --- | --- |
| UX-1 | UX | major | Sheet shows and announces the danger "Draw is unavailable" notice before its file starts loading | Fix now → F-1 | verified by reading: before `load`, `input` is `unattachedInput` and `viewer.isLoading` is false, so `captionState` is `.cannotCut`; the edit path awaits `rowCitation(id:)` first. F-1's test runs red first |
| CON-1 | CON | major | No test covers the two shortcuts or the `imageBlocksSave` term of the Save gate | Fix now → F-2 | verified: `rg useWholeFile\|useCitationRegion ProvenenciaTests` hits only the no-page refusal |
| CON-2 | CON | minor | T-12's cannot-cut case checks the caption, not `canConfirm` | Fix now → F-2 | same test file; folded into F-2 |
| MNT-1 | MNT | major | Third private copy of the blank test image builder | Fix now → F-3 | same-pass cleanup; copies by body: `CitationComposerDepictionTests:194`, `CitationAutoTranscribeTests:449`, `EvidenceGraphPictureSheetTests:42`, and `ArtifactRegionCropTests:210` (a fourth, with a red top half) |
| UX-2 | UX | minor | Rectangle tool looks enabled but does nothing on a no-page or cannot-cut Citation | Fix now → F-4 | verified: the binding's setter drops the arm; `isStripDisabled` is `input.isBlocked` only. Small, agreed (AC-3.5 "the tool and shortcuts off"), reversible |
| PRF-1 | PRF | minor | `input` decodes the locator and the saved region JSON on every read, ~60–70 reads per render | Fix now → F-5 | file this PR adds; the composer keeps decoded structs |
| MNT-2 | MNT | minor | Picture form redraws the row form's save-error Callout; the row form special-cases depiction to hide its own | Fix now → F-6 | verified: same Callout, same identifier, same place in the `VStack` (deviation 5 gave no reason) |
| MNT-3 | MNT | minor | Citation's page passed to the panel twice (`ArtifactViewerPageControls.locatorPage` and the panel's `locatorPage`) | Fix now → F-7 | small, agreed, reversible |
| MNT-4 | MNT | minor | Ideas line says both hosts refuse "with the same words"; the strings differ | Fix now → F-8 | `L10n.Depiction.needsPage` vs `L10n.CitationComposer.depictionNeedsPage` |
| CON-OL1 | UX (from CON, outside lens) | minor | `sheet = nil` drops `pictureSheet` at once, so the form may render empty while the dialog animates out | Manual check | cannot be settled by reading; added to the hand-off's manual check (watch the sheet as it closes) |

Nits (logged): `MNT-5 · EvidenceGraphPictureForm.swift:12 · pageHeight and EvidenceGraphSheet.width(widthClass:) each switch on width class; keep the numbers together` · `MNT-6 · EvidenceGraphModel+Sheets.swift:88 · listedCitationsHandle lookup written twice; a citations.listedCitation(id:)` · `MNT-7 · EvidenceGraphModel+Sheets.swift:114 · artifactRows.first(where:) repeats shownRow's lookup; an artifactRow(id:)`

### Fix plan 1

**F-1 — No notice until the sheet's load has finished or failed** (from UX-1)
Files: `macos/App/Features/EvidenceGraph/EvidenceCardPictureSheet.swift`, `macos/App/Features/EvidenceGraph/EvidenceGraphModel+Sheets.swift`, `macos/ProvenenciaTests/EvidenceGraphPictureSheetTests.swift`.
Failing test first: in `EvidenceGraphPictureSheetTests`, open an edit of a saved picture (and, as a second case, an add) and read `picture.notice` before awaiting `loadTask`; expect nil. Today it returns the `.danger` cannot-cut notice.
Do: add an `isLoading` flag on `EvidenceCardPictureSheet`, true from `init`, cleared at the end of `load(citation:artifact:projectDir:)` and when the edit's read finds nothing (every early return of the edit `Task` in `openValueSheet`, so D-6's not-found path still shows the cannot-cut notice). `notice` returns nil while it is set. Leave `DepictionDrawing` unchanged.
Check: the test passes; T-9 and the D-6 not-found case still pass; scripts/lint.sh PASS.

**F-2 — Test the shortcuts and the cut half of the Save gate** (from CON-1, CON-2)
Files: `macos/ProvenenciaTests/EvidenceGraphPictureSheetTests.swift`. No production change expected; if a test fails for a production reason, fix it and say so in the report.
Do: add CON-1's `theShortcutsAndALostFileGateSave` (`useWholeFile()` true, the draft's region is `ArtifactRegionDraft.whole`, `canConfirm` true; after `picture.drawing.viewer.unload()`, `notice?.tone == .danger` and `!canConfirm`). Add a `useCitationRegion` case: a photo Citation with a region (`extraCitations` with `entryLocatorJSON(page: nil, region: entryLikenessRegion)`), assert the draft's region equals `entryLikenessRegion.boundingRectangle`, and that it returns false on `cit-5` (no region). Change T-12's cannot-cut case to a new row with a drawn region and the file unloaded, asserting `!rowSheetState.canConfirm` (CON-2). Before relying on each new assertion, delete `drawing.imageBlocksSave ||` from the gate locally, confirm a test goes red, and restore it.
Check: the tests pass; scripts/lint.sh PASS.

**F-3 — One shared blank test image** (from MNT-1, same-pass cleanup)
Files: `macos/ProvenenciaTests/ArtifactFileFixtures.swift`, `CitationComposerDepictionTests.swift`, `CitationAutoTranscribeTests.swift`, `EvidenceGraphPictureSheetTests.swift`, `ArtifactRegionCropTests.swift`.
Do: add `ArtifactFileFixtures.blankImage(width:height:)` (throws, returns `NSImage`) built as the copies build it (`CGColorSpaceCreateDeviceRGB`, `premultipliedLast`, `makeImage`, `NSImage(cgImage:size:)`). If `ArtifactRegionCropTests.pixelExactImage(width:height:topRed:)` differs only by filling a red top half, give the fixture an optional fill (for example `topRed: Bool = false`) and move it too; if its pixels must stay exact in a way the shared one cannot give, leave it and say why. Delete the private copies and point every caller at the fixture.
Check: `grep -rnE "CGColorSpaceCreateDeviceRGB" macos/ProvenenciaTests` prints only `ArtifactFileFixtures.swift` lines (plus any copy the report names as left with its reason); the touched test suites pass; scripts/lint.sh PASS.

**F-4 — The rectangle tool is off when drawing cannot start** (from UX-2)
Files: `macos/App/Features/ArtifactViewer/ArtifactViewer.swift` (`ArtifactViewerToolChrome`), `macos/App/Features/ArtifactViewer/ArtifactViewerPanel.swift`, `macos/App/Features/EvidenceGraph/EvidenceGraphPictureForm.swift`.
Do: add `isRegionToolDisabled: Bool = false` to `ArtifactViewerPanel`, passed to `ArtifactViewerToolChrome`, which applies `.disabled(...)` to the region radio only (zoom stays usable). The picture form passes `drawing.drawBlocked`. The composer keeps the default. Keep the binding's setter guard.
Check: scripts/lint.sh PASS; the existing panel and picture-sheet tests pass.

**F-5 — Decode the Citation's locator and the saved picture once** (from PRF-1)
Files: `macos/App/Features/EvidenceGraph/EvidenceCardPictureSheet.swift`.
Do: in `load(citation:artifact:projectDir:)`, store the decoded `CitationLocatorDraft` (the Citation is fixed for the sheet's life) and use it in `input` and for `hold(page:)`. Compute the edit's saved `DepictionValueDraft` once in `load` too (the edit target is fixed for the sheet's life, and the sheet closes on save) and store it; `input` reads the stored values and no longer calls `CitationLocatorDraft.decode` or `DepictionValueDraft(from:)`.
Check: the picture-sheet tests pass unchanged; scripts/lint.sh PASS.

**F-6 — One save-error Callout** (from MNT-2)
Files: `macos/App/Features/EvidenceGraph/EvidenceGraphPictureForm.swift`, `macos/App/Features/EvidenceGraph/EvidenceGraphRowValueForm.swift`.
Do: delete the picture form's `PVCallout(tone: .danger, …)` save error and the `shown?.rowValue?.kind != .depiction` clause on the row form's error line (line 46). The Negative skip (line 41) stays, per D-10.
Check: scripts/lint.sh PASS; picture-sheet tests that read the error pass.

**F-7 — The panel owns the Citation's page** (from MNT-3)
Files: `macos/App/Features/ArtifactViewer/ArtifactViewer.swift`, `macos/App/Features/ArtifactViewer/ArtifactViewerPanel.swift`, `macos/App/Features/CitationComposer/CitationComposerViewerPane.swift`.
Do: remove `locatorPage` from `ArtifactViewerPageControls`. The panel passes its own `locatorPage` to `ArtifactViewerToolChrome`, and `setPageButton` reads that. The composer stops passing it twice.
Check: scripts/lint.sh PASS; composer tests pass.

**F-8 — Fix the ideas line** (from MNT-4)
Files: `docs/ideas/depictions-and-likenesses.md:37`.
Do: change "with the same words" to "each in its own words".
Check: scripts/lint.sh PASS.

## Round 1 — fix
Head `f03847ca3`. Lint PASS. F-1 – F-8 done. Red first: `noNoticeShowsBeforeTheFileHasLoaded` (F-1), `theShortcutsAndALostFileGateSave` and `theSaveGate` (F-2) failed with the production changes reverted. Deviations: F-1 adds `EvidenceCardPictureSheet.stopWaiting()` for the edit's not-found returns; F-2 adds `theCitationRegionShortcut`; F-3 keeps `ArtifactRegionCropTests.makeRGBImage` as a thin wrapper over the fixture (five call sites); commits grouped (F-3; F-4+F-6+F-7; F-1+F-2+F-5; F-8).

## Round 2 — review
Gate: none beside it (step 8 runs the full gate). Reviewers: CON, MNT, UX (each had a Fix-now major). Scope `09cb1421d...f03847ca3`.

| ID | Lens | Round-1 finding | Result |
| --- | --- | --- | --- |
| CON-1 | CON | major | Resolved (reviewer): both new tests go red with `imageBlocksSave` removed |
| CON-2 | CON | minor | Resolved (orchestrator): lost-file case in `theSaveGate` asserts `!canConfirm` |
| MNT-1 | MNT | major | Resolved (reviewer): `CGColorSpaceCreateDeviceRGB` only in `ArtifactFileFixtures.swift` |
| MNT-2, MNT-3, MNT-4 | MNT | minor | Resolved (orchestrator, read with the reviewer's note) |
| UX-1 | UX | major | Resolved (reviewer): `isLoading` cleared by `load`'s `defer` and `stopWaiting()` on every edit early return |
| UX-2 | UX | minor | Resolved (orchestrator): `.disabled(isRegionToolDisabled)` on the region radio only; form passes `drawBlocked` |
| PRF-1 | PRF | minor | Resolved (orchestrator): locator and saved picture decoded once in `load` |

No new findings. Nits (logged): `MNT-8 · ArtifactFileFixtures.swift:409 · blankImage's topRed fill repeats the image-file writer's topHalfRed painting in the same enum` · `MNT-9 · ArtifactRegionCropTests.makeRGBImage builds through ArtifactRegionCrop.cgImage(from:), the function cgImageConvertsPaintedBitmap tests (that test itself uses the fixture directly)`

No Fix plan 2.

## Result
Merged `origin/main` (`d3e816eaa`, docs only). Full gate at `0fdd1db85`: FAIL swift-warnings → GATE-1 (perf SKIP: no change under api/, core/, go.mod, go.sum or the perf scripts). GATE-1 fixed in `b52ac23d0` (round 3, `input`'s guard reads `citation != nil`; mechanical, read by the orchestrator: Resolved). Full gate at `b52ac23d0`: PASS (perf SKIP, same reason). Open: none · follow-ups: none · to user: none · manual check adds CON-OL1 (sheet closing).

### Fix plan 3 (gate)
**GATE-1 — Unused binding warning from F-5** (gate, blocker)
Files: `macos/App/Features/EvidenceGraph/EvidenceCardPictureSheet.swift`.
Failing check: `swift-warnings` — `EvidenceCardPictureSheet.swift:42:19: warning: immutable value 'citation' was never used; consider replacing with '_' or removing it [#NoUsage]`. Reproduce: `scripts/gate.sh` (the swift-warnings step reads the Xcode build log).
Do: `input`'s guard binds `citation` but no longer reads it since F-5. Keep the guard's meaning (nothing before the Citation is read): change `let citation` to `citation != nil` (or `_ = citation`-free equivalent), nothing else.
Check: scripts/lint.sh PASS; the orchestrator's full gate confirms.

## Cost
Plan: 5,500 words (check-plan-docs info line).

| Round | Agent | Model | Tokens |
| --- | --- | --- | --- |
| 0 | implementer | sonnet | 121k |
| 1 | CON | opus | 137k |
| 1 | MNT | opus | 116k |
| 1 | UX | opus | 96k |
| 1 | SEC+PRF | opus | 113k |
| 1 | implementer (fix) | sonnet | 114k |
| 2 | CON | opus | 49k |
| 2 | MNT | opus | 49k |
| 2 | UX | opus | 37k |
| 3 | implementer (gate fix) | sonnet | 63k |
| | **Total** | | **895k** |
