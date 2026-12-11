# S19-12 — The picture sheet

**Status:** Blocked — on board S19-D5
**Spike / slice:** Spike 19 · Slice 3 — Entry on the cards
**Map row:** [`../deployment-plan.md`](../deployment-plan.md#pr-map)
**Brief:** [S19-D5](../design/S19-D5-picture-sheet.md), board not yet agreed. Ships PS-1 – PS-9, PS-W1
**Board:** not yet drawn. The Evidence graph board, https://claude.ai/artifact/VTZV29RdLdoNapYLDiEEZd, canvas "Evidence graph canvas", section "Spike 19 · S19-D5", frames `ps-1` – `ps-6`. Once agreed, § 6 macOS describes each frame in words
**Depends on:** S19-08 ([#1238](https://github.com/Jake-Robins-Studios/provenencia/pull/1238)), S19-10 ([#1246](https://github.com/Jake-Robins-Studios/provenencia/pull/1246)), S19-11 ([#1252](https://github.com/Jake-Robins-Studios/provenencia/pull/1252)), S19-32 ([#1257](https://github.com/Jake-Robins-Studios/provenencia/pull/1257)), landed; S19-D5
**Blocks:** S19-16
**Branch:** `s19-12-picture-sheet`
**Version bump:** minor — a picture is entered on the card ([`docs/versioning.md`](../../../versioning.md))
**Skills to load:** [`add-depiction-value`](../../../../.agents/skills/add-depiction-value/SKILL.md), [`add-ui-component`](../../../../.agents/skills/add-ui-component/SKILL.md), [`add-localized-string`](../../../../.agents/skills/add-localized-string/SKILL.md), [`add-swift-test`](../../../../.agents/skills/add-swift-test/SKILL.md)
**Rules that bind:** `.cursor/rules/macos-client.mdc`, `.cursor/rules/swift-tests.mdc`, `.cursor/rules/design-system-layers.mdc`
**Context:** [feature §3](../evidence-entry-on-cards.md#the-rows-key-flow) ("Pictures open a tight sheet with a draw tool"); [S19-11](S19-11-value-sheet.md) and [S19-32](S19-32-picture-drawing-model.md) (their **Landed** notes and **Next adds**); working rules "The row's key flow is property, Enter, value, Enter, and a fresh row", "The open row's draft is a `PVInlineDraft`", "One Observation entry model, not a copy", "The selected Citation is UI state, remembered per Artifact", "An Observation write patches its graph"
**Planned:** 2026-12-11 against `main` @ `d9ed094`
**Review:** [`S19-12-picture-sheet.review.md`](S19-12-picture-sheet.review.md)

### Implementer — read this first

1. **This file is the whole task.** Read it top to bottom before you change code. Then read every file under **Current state** and load every skill under **Skills to load**.
2. **Check the base.** Compare `main` with the **Planned** commit. If a file under **Current state** has changed so a row is no longer true, stop and report which rows.
3. **Decisions are made.** Do not reopen a **Decision** or a **Scope** line, and do not swap in a design you like better. If one cannot work, stop: say which ID it is, what you found (path, line, output), and what you would need. Do not improvise around it.
4. **Do only In.** Out stays out, even when it is one line away. Do not refactor, rename, or tidy code the plan does not name.
5. **Work the Steps in order.** Run each step's check before you start the next. A failing check is fixed in that step.
6. **Hit a Stop condition → stop.** Report it. Do not work around it.
7. **Done is the Definition of done.** Report each box with its evidence: the command and its result, the test name, or the manual check you ran.
8. **Docs-only lines in the DoD are part of the PR.** Do not skip them.

---

## 1. Objective

A researcher adds a Likeness to a Person, or a Picture to an Event or Place, from the card. Picking the Property in the open row opens a sheet over the graph that shows the selected Citation's page with zoom, the rectangle tool and two shortcut buttons; drawing a rectangle and saving writes the picture on that Citation, and a fresh Add property row opens. A double-click on a saved picture row opens the same sheet on its region. A Citation that cannot take a picture (a PDF Citation with no page, a file with no regions) refuses at the row, with the reason.

**Why now.** Dogfood bar 4's picture case; S19-16 removes the composer's picture drawing once this lands.

**What stays.** The composer's viewer and its picture dialog look and work as today (its pane moves onto the shared panel). The sheet has no preview thumbnail and no Negative checkbox, and the rectangle tool is off when it opens (user, 2026-12-11).

## 2. User stories

Data: John Hale (Person) on Artifact `art-0` "Page 23" (a PDF, 40 pages); Citation `cit-1` (page 23, with its own region) selected; `cit-2` a PDF Citation with no page; Artifact `art-1` "Hale family portrait" (a JPEG) with Citation `cit-5`; an audio Artifact `art-2` with Citation `cit-6`. Rows: Age 42, Likeness on `cit-1` (`obs-likeness`). Person binds Likeness.

**US-1.** As a researcher, I add a picture from a card.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-1.1 | Add property; type "lik" | Likeness is listed with the sheet mark (PS-1) |
| AC-1.2 | Return on Likeness | The picture sheet opens: title "Likeness", subtitle "John Hale"; page 23 fitted; zoom group, rectangle tool off, "Use the whole page", "Use the citation's region"; no page arrows, Set page, Find or Clear; the hint Callout; Save off. The row behind reads LIKENESS over "In the sheet" (PS-2, PS-7) |
| AC-1.3 | AC-1.2; rectangle tool on; drag on the page | The rectangle shows; the tool turns off; Save on (PS-3) |
| AC-1.4 | AC-1.3; Save | One `AddObservationsToCitation` on `cit-1` for Likeness with a depiction input (region on page 23, an image path); the sheet closes; the card shows the saved Likeness row and a fresh open row in its property step (PS-9) |
| AC-1.5 | AC-1.2; "Use the whole page" | The rectangle covers page 23; Save on. "Use the citation's region" sets the rectangle around `cit-1`'s region |
| AC-1.6 | AC-1.2; scroll or swipe to another page | The sheet stays on page 23 |
| AC-1.7 | AC-1.3; Escape | "Discard changes?"; Discard → the row's property step, "Likeness" kept (PS-9) |
| AC-1.8 | AC-1.2; tool on; Escape | The tool turns off; the sheet stays |
| AC-1.9 | `cit-5` selected (the photo); Return on Likeness | The whole photo shows; the shortcut reads "Use the whole photo" (PS-4) |
| AC-1.10 | AC-1.4 with the write failing | The sheet stays, the rectangle kept, the engine's message in a danger Callout (PS-6) |
| AC-1.11 | AC-1.3 when the cut fails | Save → the sheet stays with "The region could not be cut from the file. Draw it again." |

**US-2.** As a researcher, a Citation that cannot take a picture tells me why at the row.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-2.1 | `cit-2` selected; Return on Likeness | No sheet; the row is in its property step, "Likeness" kept, the error panel reads "This citation has no page in the file. Set its page in the composer to add a picture." (PS-8) |
| AC-2.2 | `cit-6` selected (audio); Return on Likeness | No sheet; the panel reads "Pictures are drawn on a PDF page or a photo. This citation's file is neither." |
| AC-2.3 | AC-2.1; type a letter | The panel clears |

**US-3.** As a researcher, I redraw a saved picture from its card.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-3.1 | Double-click Likeness | The sheet opens on page 23 with the saved rectangle; the composer does not open; `cit-1` stays selected; the open row shows the stand-in (PS-7) |
| AC-3.2 | AC-3.1; draw a new rectangle; Save | One `UpdateObservation` with a depiction input; the row closes showing the new image; no fresh row |
| AC-3.3 | AC-3.1; Save with nothing changed | Nothing written; the row closes |
| AC-3.4 | AC-3.1; Cancel | No question; the row closes as it was |
| AC-3.5 | `obs-likeness` whose Citation has since lost its page; double-click | The sheet opens with AC-2.1's words in a warning Callout, the tool and shortcuts off, Save off (PS-8) |
| AC-3.6 | A negative Likeness saved in the composer; AC-3.2 | Saved still negative |

## 3. Scope

| In | Covered by |
| --- | --- |
| Picture Properties listed and opening the sheet (PS-1, PS-2) | STEP-3, STEP-5, STEP-6, AC-1.1, AC-1.2 |
| Drawing, the shortcuts, Escape, the page held (PS-3, PS-4) | STEP-1, STEP-5, STEP-6, AC-1.3, AC-1.5 – AC-1.9 |
| Save, cut, failures, notices (PS-5, PS-6, PS-9) | STEP-4, STEP-5, AC-1.4, AC-1.10, AC-1.11 |
| The row's refusal (PS-8) | STEP-3, STEP-5, US-2, AC-3.5 |
| An edit of a saved picture | STEP-4, STEP-5, US-3 |
| The row behind (PS-7); Wide (PS-W1) | STEP-6, STEP-7 |
| One viewer panel the composer's pane and the sheet share; optional page controls; one viewer-source builder; a held page | STEP-1, STEP-2 |

| Out | Home |
| --- | --- |
| Removing the composer's picture drawing; moving the caption keys out of `L10n.CitationComposer` | S19-16 |
| A preview thumbnail in the sheet; a Negative checkbox in the sheet | not planned (user, 2026-12-11) |
| Setting the Citation's page from the sheet | not planned (user, 2026-12-11: the sheet never changes the Citation) |
| Moving a picture row to another Citation | S19-14 |
| A bridge's rows | S19-15 |

## 4. Current state

| Area | Where | Today |
| --- | --- | --- |
| Editor table | `macos/App/Features/Catalog/ObservationEntry/ObservationValueEditor.swift` `offeredOnCard` | False only for `.sheet(.depiction)` |
| Property list | `ObservationVocabulary.swift` `rowPropertyOptions` (line 174) | Filters by `offeredOnCard`, so pictures are not listed |
| Compare | `ObservationValueInput.swift` `Fields.written`, `Written` | No depiction field: a redrawn picture reads clean |
| Open row | `macos/App/Features/EvidenceGraph/EvidenceCardEntryController.swift` `start(of:)`, `enterValueStep`, `offersNegative`, `submitAdd`, `submitEdit`, `saveRow`, `liveOpenRow` | `start` refuses a picture edit with `.refused(.sheet)`; saves send no depiction input; `liveOpenRow` builds `savedValue` text only |
| Opening result | same file, `EvidenceCardOpening.sheet` | Means "a sheet the card does not host": the picture |
| Card actions | `EvidenceGraphModel+CardActions.swift` `performCardAction`, `selectRowCitation` | `.sheet, .unavailable` → the composer; the Citation lookup (cache, then `store.getCitation`) is inline in `selectRowCitation` |
| Sheets | `EvidenceGraphModel.swift` `entry` (`onValueSheet` sets `sheet = .rowValue`); `EvidenceGraphModel+Sheets.swift` `rowSheetState`, `cancelRowValue`, `confirmRowValue`; `EvidenceGraphSheet.swift` `width` (520 for `.rowValue`) | No picture state |
| Sheet body | `EvidenceGraphRowValueForm.swift` | `case .depiction, nil: EmptyView()`; Negative shows when `entry.offersNegative` |
| Row paint | `EvidenceCardView.swift` `paintOpenRow` (in-sheet stand-in, line 280); likeness tiles via `ThumbnailCache.shared.cachedImage` (line 496) | Stand-in is text only |
| Drawing rules | `Features/Catalog/ObservationEntry/DepictionDrawing.swift` `DepictionDrawingInput`, `DepictionDrawing` | Built only by the composer (`CitationComposerModel+Depiction.swift` `depictionDrawingInput`) |
| Locator | `Features/CitationComposer/CitationLocatorDraft.swift` | Reached by `DepictionValueDraft` and now the graph, from the composer's folder |
| Viewer pane | `Features/CitationComposer/CitationComposerViewerPane.swift` | Strip (chrome, Clear, Find), Find row, locator strip, drawing band and canvas in one composer view |
| Viewer chrome | `Features/ArtifactViewer/ArtifactViewer.swift` `ArtifactViewerToolChrome` (`locatorPage`, `onSetPage`, `isSetPageEnabled`) | Page group and Set page always drawn on a PDF |
| Viewer model | `ArtifactViewerModel.swift` `setPage(_:)`; `ArtifactPDFViewport.swift` `pdfLayoutChanged` reports scroll and swipe as `onPageChange` | No way to hold one page |
| Viewer source | `CitationComposerModel.swift` `reloadArtifactViewer(preferredPage:)` builds `ArtifactViewerSource` inline | One caller |
| Docs | `docs/catalog-caches.md` Depiction preview row "its host (the composer)" | One host named |
| Tests | `macos/ProvenenciaTests/EvidenceCardEntryControllerTests.swift` `anEditOfANameOrDateOpensTheSheet` (`obs-likeness` → `.sheet`); `EvidenceGraphRowValueTests.swift` `doubleClickOnANameOrDateRowOpensTheSheet` (likeness → composer); `ObservationEntryModelTests.swift` `rowEditorsAndOptions` (`offeredOnCard`); `DepictionDrawingTests.swift`; fixtures `EvidenceCardEntryFixtures.swift` `entryGraphModel`, `entryObservations` | Pin today's composer path |

**Precedent.** S19-11 ([#1252](https://github.com/Jake-Robins-Studios/provenencia/pull/1252)): `onValueSheet`, `.rowValue`, `rowSheetState`, `confirmRowValue`, the form switched in `EvidenceGraphRowValueForm`. Copy its wiring. The composer's `CitationComposerModel+Depiction.swift` is the host precedent for `DepictionDrawing` (attach, `commit`, `useDepictionRegion`, `withSaveInput`); copy its calls, not its dialog orchestration.

## 5. Decisions

| ID | Decision | Why | Rejected |
| --- | --- | --- | --- |
| D-1 | The rectangle lives in the open row's draft (`valueFields.depictionDraft`), written through `EvidenceCardEntryController.setPicture(_:)`. The viewer, the `DepictionDrawing` and the armed tool live in `EvidenceCardPictureSheet`, which the graph model holds while the picture sheet shows | Working rules "The open row's draft is a `PVInlineDraft`" and "One Observation entry model": no sheet hosts a `CitationComposerModel` | A draft copy in the sheet |
| D-2 | `offeredOnCard` goes; every sheet editor is offered. `EvidenceCardOpening.sheet` goes; `performCardAction` sends only `.unavailable` to the composer | S19-11 Next adds | — |
| D-3 | The refusal is `DepictionDrawingInput.refusal`: `.noRegion` when the capabilities have no region locator, else `.needsPage` when `needsPage`. The input is built from a Citation and its Artifact by `DepictionDrawingInput.init(citation:artifact:draft:savedDraft:isBlocked:)`, with `citationIsSaved` true | S19-32 D-1 puts viewer-free rules on the value; S19-32 Next adds | A check in the graph model |
| D-4 | A new row's picture source is read at once: the selected Citation from `citations.listedCitationsHandle` and its Artifact from `citations.artifactRows`. On a refusal the graph model calls `entry.refuseSheet(_:)`, which runs `back()` then sets `draft.error`; no sheet opens | The control lists the selected Citation, so no read waits; `addPropertyNeedsCitation` sets `draft.error` the same way | Opening the sheet to refuse in it |
| D-5 | An edit's source is the row's own Citation, found by `EvidenceGraphModel.rowCitation(id:)` *(extracted from `selectRowCitation`, which then calls it)*. The sheet opens at once and loads when it lands; an edit's refusal shows in the sheet (AC-3.5); a Citation not found shows the cannot-cut notice | The row's region lies on its own Citation's page; the lookup may read | Waiting before opening |
| D-6 | `EvidenceCardEntryController.picture: DepictionDrawing?` is set by the graph model while the picture sheet shows. A depiction save goes through `picture.withSaveInput`: an add sets the draft's `depiction`; an edit sends `depictionInput` only when `isRedrawn`, as `saveEdit` does. `DepictionRenderFailed` keeps the row with `L10n.CitationComposer.depictionRenderFailed`; no `picture` keeps it with `observationSaveFailed` | The controller owns the save (S19-11 D-6); one cut path | The sheet writing the Observation |
| D-7 | `Written.depictionLocator` *(new)* is `depictionDraft.locator`, so a redrawn picture is dirty and an unchanged edit writes nothing | `isRedrawn`'s rule; S19-11 D-7's one list | Comparing `valueDepictionID` |
| D-8 | `ObservationValueSheet.offersNegative` *(new)* is false for `.depiction`; `EvidenceCardEntryController.offersNegative` requires it. An edit keeps its saved polarity | User, 2026-12-11: no Negative in the picture sheet | A branch in the form |
| D-9 | The sheet opens with the tool off; a commit turns it off, as the composer does. With the tool on, the form reports `pvSheetInnerEdit(true)` and a hidden button with `.keyboardShortcut(.cancelAction)` turns it off | User, 2026-12-11; the composer's drawing band owns Escape the same way | Escape always cancelling |
| D-10 | `rowSheetState.canConfirm` adds `!(pictureSheet?.drawing.imageBlocksSave ?? false)` | The one save gate S19-32 named | — |
| D-11 | The form runs `.task(id: drawing.pendingCutKey) { await drawing.renderPreview() }` and shows no preview | A failed cut shows before Save (AC-1.11's notice); preview is not planned | Cutting only on Save |
| D-12 | One notice above the page, `EvidenceCardPictureSheet.notice`, first match: the refusal (warning), `cannotCut` (warning), `cutFailed` (warning), a hidden saved region (warning), no rectangle (info, the hint); nothing otherwise | `DepictionDrawing.captionState`'s order, its terms; one place | A Callout per state in the view |
| D-13 | `ArtifactViewerModel.hold(page:)` *(new)* sets `heldPage`; `setPage(_:)` then applies only that page. `ArtifactPDFViewport.holdsPage` *(new)*: while true a reported page other than `page` sends `PDFView` back to `page` and is not reported. The sheet holds the Citation's page after `load` | Feature: the region must lie on the Citation's page; the viewer owns paging | Disabling scroll |
| D-14 | `ArtifactViewerPanel` *(new)* is the strip over the page: `ArtifactViewerToolChrome`, a trailing slot, bands between strip and page, the `ArtifactViewer` with `PVSpacing.space6` padding. `ArtifactViewerToolChrome` takes `pageControls: ArtifactViewerPageControls?` (nil: no page group, no Set page). The composer pane passes its controls, Clear, Find, Find row, locator strip and drawing band, and looks as today | Map scope; S19-32 left the panel to its second caller | Two shells |
| D-15 | `ArtifactViewerSource.init(artifact:projectDir:)` *(new)* builds the source the composer builds today; both hosts use it | One builder (map scope) | — |
| D-16 | `CitationLocatorDraft.swift` moves to `Features/ArtifactViewer/` | The graph and `Features/Catalog/ObservationEntry/` read it; the last composer-folder type S19-05's stop condition excepted | Leaving it |
| D-17 | The edit stand-in paints the saved image from `ThumbnailCache.shared.cachedImage` in the board's muted tile; with none cached it paints `savedValue` as today. `EvidenceCardOpenRow.savedImageRelPath` *(new)* carries it | The card has the image cached; no new load | A load from the open row |
| D-18 | `EvidenceGraphSheet.width(widthClass:)` *(replaces `width`)*: the picture sheet's width per the board at Regular and Wide, read from `\.pvWidthClass` in `EvidenceGraphView`; 520 for name and date; 480 for the rest | `PVProvenanceColumns.panelWidth` is the precedent | A width in the form |
| D-19 | After a new picture saves, the fresh row is the usual empty row (S19-11) | Bar 3's key flow | The composer's "keep Likeness for the next face" |

**Rules this plan bends.** None.

## 6. Design

### Codebase fit

| New *(this PR adds)* | Kind | Closest existing | Why not reuse or extend it |
| --- | --- | --- | --- |
| `ArtifactViewerPanel` *(new)* `Features/ArtifactViewer/ArtifactViewerPanel.swift` | view | `CitationComposerViewerPane` | Its shell, with two callers (D-14) |
| `ArtifactViewerPageControls` *(new)* `{ locatorPage: Int?, onSetPage, isSetPageEnabled }` in `ArtifactViewer.swift` | struct | the three chrome parameters | Replaces them (D-14) |
| `ArtifactViewerSource.init(artifact:projectDir:)` *(new)* in `ArtifactViewerKind.swift` | init | composer's inline build | Moved (D-15) |
| `ArtifactViewerModel.heldPage`, `hold(page:)`; `ArtifactPDFViewport.holdsPage`, its host's snap-back *(new)* | state, param | `setPage`, `suppressPageCallback` | D-13 |
| `DepictionDrawingInput.init(citation:artifact:draft:savedDraft:isBlocked:)`, `refusal`; `DepictionDrawingRefusal` *(new)* `.noRegion`, `.needsPage` with `message` | init, rule, enum | `needsPage`; the composer's `depictionDrawingInput` | D-3 |
| `Written.depictionLocator` *(new)* | field | `Written` | D-7 |
| `ObservationValueSheet.offersNegative` *(new)* | read | `ObservationValueEditor.editsInline` | D-8 |
| `EvidenceCardPictureSheet` *(new)* `Features/EvidenceGraph/EvidenceCardPictureSheet.swift`: `viewer`, `drawing`, `armedTool`, `notice`, `load(source:)`, `commit(_:)`, `useWholeFile()`, `useCitationRegion()` | `@MainActor @Observable` class | `CitationComposerModel+Depiction.swift` | The composer's binds its dialog (D-1) |
| `EvidenceCardPictureNotice` *(new)* `{ tone: PVCalloutTone, message: String }` | struct | `DepictionCaptionState` | D-12 maps it |
| `EvidenceCardEntryController.picture`, `setPicture(_:)`, `refuseSheet(_:)` *(new)* | property, funcs | `setName(_:)`, `addPropertyNeedsCitation` | D-1, D-4, D-6 |
| `EvidenceCardOpenRow.savedImageRelPath` *(new)* | field | `savedValue` | D-17 |
| `EvidenceGraphModel.pictureSheet`, `openValueSheet(_:)`, `rowCitation(id:)` *(new)* | property, funcs | the `onValueSheet` closure; `selectRowCitation` | `openValueSheet` replaces the closure's body |
| `EvidenceGraphPictureForm` *(new)* `Features/EvidenceGraph/EvidenceGraphPictureForm.swift` | view | `EvidenceGraphRowValueForm` | That form's `.depiction` arm hosts it |
| `L10n.EvidenceGraph.pictureHint`, `pictureNeedsPage`, `pictureNoRegion`, `pictureRegionHidden` *(new)* | keys | `L10n.CitationComposer.depiction*` | S19-16 empties that namespace of picture copy |
| `EvidenceGraphPictureSheetTests.swift` *(new)*; `entryGraphModel`'s `citations:` and `artifacts:` parameters *(new)* | tests, fixture | `EvidenceGraphRowValueTests.swift` | — |

**Builds on.** S19-11's sheet wiring; S19-32's `DepictionDrawing`; S19-10's `selectRowCitation`; `pvSheetInnerEdit`; `ArtifactRegionDraft.whole`; `ThumbnailCache`.
**Deletes.** `ObservationValueEditor.offeredOnCard` and its two readers' checks; `EvidenceCardOpening.sheet`; `performCardAction`'s `.sheet` arm; the composer's inline `ArtifactViewerSource` build; `ArtifactViewerToolChrome`'s `locatorPage`, `onSetPage`, `isSetPageEnabled`; `EvidenceGraphSheet.width`; the `.depiction` `EmptyView` arm; the tests' composer expectations named in § 4.
**Next adds.** S19-14: Move to Citation checks a picture row with `DepictionDrawingInput(citation:…).refusal` and `pageCheck`. S19-16: the composer's picture dialog goes; `ArtifactViewerPanel` keeps the composer as a caller.

### Reach

| New path or state | Destination | Checked |
| --- | --- | --- |
| Picture Properties on the card | `start(of:)`, `enterValueStep`, `submit` | Name and date rows unchanged (S19-11 tests) |
| A double-click on a picture row | `entry.open(.edit)` then `openValueSheet` | `selectRowCitation` still runs |
| The source lands after the sheet closed | `EvidenceCardPictureSheet.load` | Drops it when `pictureSheet` is another or nil |
| The row's Subject or Citation leaves while the sheet shows | `rowSheetState`; `commit` with no draft | Save off; Cancel closes (S19-11) |
| A held page on a file with fewer pages | `hold(page:)` | `canCut` false → cannot-cut notice |

### Scale

At the map's Scale: one write per Save, patched onto one card (S19-23). The cut is one region up to 2,048 px, as the composer's. No new list read; an edit reads at most one Citation.

### Edges

- **Assumptions.** `DepictionDrawing.previewState` expects the host to run `renderPreview` (D-11). `PVInlineDraft.isDirty` re-reads the saved row: `DepictionValueDraft(from:)` decodes the same locator each time (T-2).
- **Neighbors.** A JPEG has no page: `refusal` nil, no hold. A PDF Citation with a page: no refusal. An audio, video, unsupported or fileless Artifact: `.noRegion` (T-1). A saved picture whose region Go hid: hint notice off, hidden notice on, Save off.
- **Removed inputs.** The selected Citation changing while the sheet shows: the sheet keeps the source it opened on; a new row saves on the selected Citation at Save (S19-11). Stop condition if the board wants otherwise.
- **Real data.** None — no table-driven rule.
- **Untrusted size.** None — the file is the one the composer shows.

### Schema

None — no catalog change.

### Go core

None — `AddObservationsToCitation` and `UpdateObservation` take depictions today.

### FFI

None —

### macOS

| Building block | Component | Home | Notes |
| --- | --- | --- | --- |
| The picture sheet | `PVFormDialog` via the graph's one `.pvFormDialog` | `EvidenceGraphView` | Body `EvidenceGraphRowValueForm` → `EvidenceGraphPictureForm`; width D-18 |
| Strip and page | `ArtifactViewerPanel`, `pageControls: nil`, tools `DepictionDrawing.regionTools` | `Features/ArtifactViewer/` | `locatorPage` the Citation's page |
| Shortcuts | `PVButton` ghost `.sm` | strip trailing slot | `drawing.input.wholeFileTitle` → `ArtifactRegionDraft.whole`; `depictionUseCitationRegion` → `citationBoundingRegion`, only when non-nil; off unless `drawing.canStartDrawing` |
| Notice | `PVCallout` (`.info`, `.warning`) | panel's bands slot | D-12 |
| Save error | `PVCallout` danger | the form | `entry.draft.error`, as S19-11 |
| Row refusal | the canvas kit's error panel | `EvidenceCardLiveRowView.syncMessage` | Unchanged: it shows `draft.error` in any step |
| Row behind | `paintOpenRow` | `EvidenceCardView` | D-17 |

Board-dependent (filled when the board is agreed): the sheet's width and the page area's height at Regular and Wide; PS-2's page label or none; the hint's and the shortcuts' places; the edit stand-in's tile. Accessibility identifiers: prefix `evidenceGraph.rowValue.picture` (`.page`, `.tool.rectangle` from the chrome, `.useWhole`, `.useCitationRegion`, `.notice`).

### Strings

| Key *(new)* | Text |
| --- | --- |
| `L10n.EvidenceGraph.pictureHint` | "Choose the rectangle tool, then drag around the picture." |
| `pictureNeedsPage` | "This citation has no page in the file. Set its page in the composer to add a picture." |
| `pictureNoRegion` | "Pictures are drawn on a PDF page or a photo. This citation's file is neither." |
| `pictureRegionHidden` | "This region no longer matches the citation's page. Draw it again." |

Reused: `L10n.CitationComposer.depictionUseWholePage`, `depictionUseWholePhoto`, `depictionUseCitationRegion`, `depictionCaptionCannotCut`, `depictionCaptionCutFailed`, `depictionRenderFailed`, `observationSaveFailed`.

## 7. Steps

**STEP-1 — The viewer: a held page, optional page controls, one source builder**
Files: `ArtifactViewerModel.swift`, `ArtifactPDFViewport.swift`, `ArtifactViewer.swift`, `ArtifactViewerKind.swift`, `CitationComposerModel.swift`, `CitationLocatorDraft.swift` → `Features/ArtifactViewer/`, `ArtifactViewerModelTests.swift`. Do: D-13, D-15, D-16; `ArtifactViewerPageControls`. Check: T-3 passes; `scripts/lint.sh` passes.

**STEP-2 — One viewer panel**
Files: `ArtifactViewerPanel.swift` *(new)*, `CitationComposerViewerPane.swift`. Skill: `add-ui-component`. Do: D-14. Check: the composer's viewer, Find, locator strip and picture drawing look and work as before (manual check 6).

**STEP-3 — The rules: refusal, compare, Negative, offered**
Files: `DepictionDrawing.swift`, `ObservationValueInput.swift`, `ObservationValueEditor.swift`, `ObservationVocabulary.swift`, `EvidenceCardEntryController.swift` (`start(of:)`, `EvidenceCardOpening`, `offersNegative`), `EvidenceGraphModel+CardActions.swift`, `L10n.swift`, `Localizable.xcstrings`, `DepictionDrawingTests.swift`, `ObservationEntryModelTests.swift`, `EvidenceCardEntryControllerTests.swift`. Skill: `add-localized-string`. Do: D-2, D-3, D-7, D-8; the four strings. Check: T-1, T-2, T-4 pass.

**STEP-4 — The controller saves a picture and refuses one**
Files: `EvidenceCardEntryController.swift`, `EvidenceCardOpenRow.swift`, `EvidenceCardEntryControllerTests.swift`. Do: D-4's `refuseSheet`, D-6, `setPicture(_:)` (ignored while saving), D-17's field set in `liveOpenRow` from `EvidenceCardPartLayouts.likenessRelPath`. Check: T-5 passes.

**STEP-5 — The graph model opens, loads, saves and closes the picture sheet**
Files: `EvidenceCardPictureSheet.swift` *(new)*, `EvidenceGraphModel.swift`, `EvidenceGraphModel+Sheets.swift`, `EvidenceGraphModel+CardActions.swift`, `EvidenceCardEntryFixtures.swift`, `EvidenceGraphPictureSheetTests.swift` *(new)*. Do: D-1, D-4, D-5, D-10, D-12; `openValueSheet` builds the sheet for `.depiction` and sets `entry.picture`; `cancelRowValue` and `confirmRowValue` clear both when the sheet closes. Check: T-6 – T-9 pass.

**STEP-6 — The sheet's form**
Files: `EvidenceGraphPictureForm.swift` *(new)*, `EvidenceGraphRowValueForm.swift`, `EvidenceGraphSheet.swift`, `EvidenceGraphView.swift`, `EvidenceGraphSheetTests.swift`. Skill: `add-ui-component`. Do: § 6 macOS; D-9, D-11, D-18. Check: T-10 passes; AC-1.2, AC-1.8 in the app.

**STEP-7 — The row behind**
Files: `EvidenceCardView.swift`. Do: D-17 per the board. Check: manual check 3.

**STEP-8 — Docs**
Files: `completed.md`, `deployment-plan.md` (map row), this plan, `design/S19-D5-picture-sheet.md` → `design/archive/`, `design/README.md`, `docs/catalog-caches.md` (the Depiction preview row's host: "the composer or the picture sheet"), `.agents/skills/add-depiction-value/SKILL.md` (the card's picture sheet as a second host). Check: `python3 scripts/check-plan-docs.py` passes.

Commits: one per behavior; the subject is one full imperative sentence ending in a period.

## 8. Tests

| ID | Layer | File · test | Case: input → expected | Covers |
| --- | --- | --- | --- | --- |
| T-1 | Swift | `DepictionDrawingTests.swift` `refusalFromACitation` *(new)* | PDF with page 23 → nil; PDF, no page → `.needsPage`; JPEG → nil; audio, unsupported, no file → `.noRegion` | AC-2.1, AC-2.2, D-3 |
| T-2 | Swift | `ObservationEntryModelTests.swift` `writtenComparesWhatASaveWrites` *(change)* | a saved Likeness read twice → equal; region changed → differs | AC-3.3, D-7 |
| T-3 | Swift | `ArtifactViewerModelTests.swift` `aHeldPageStays` *(new)* | loaded 40-page PDF, `hold(page: 23)`; `setPage(24)` → 23; `goToNextPage()` → 23 | AC-1.6, D-13 |
| T-4 | Swift | `ObservationEntryModelTests.swift` `rowEditorsAndOptions` *(change)*; `EvidenceCardEntryControllerTests.swift` `anEditOfANameOrDateOpensTheSheet` *(change)* | Likeness listed; `obs-likeness` → `.opened`, value step, recorder gets `.depiction`; `offersNegative` false on Likeness | AC-1.1, D-2, D-8 |
| T-5 | Swift | `EvidenceCardEntryControllerTests.swift` `aPictureRowRefusesAndSaves` *(new)* | `refuseSheet("x")` → property step, Likeness kept, `draft.error` "x"; `setText` clears it; with no `picture`, `submit()` → false, `observationSaveFailed` | AC-2.1, AC-2.3, D-4, D-6 |
| T-6 | Swift | `EvidenceGraphPictureSheetTests.swift` `aNewPictureSavesWithItsImage` *(new)* | `cit-5` on a JPEG; choose Likeness; install an image; `commit(rect)`; `confirmRowValue()` → true; one `addObservationsToCitation` on `cit-5` whose draft's depiction has the region JSON and an image path; `pictureSheet` nil; fresh row | AC-1.3, AC-1.4, AC-1.9 |
| T-7 | Swift | same, `aCitationThatCannotTakeAPictureRefuses` | `cit-2` PDF no page → `sheet` nil, panel `pictureNeedsPage`; `cit-6` audio → `pictureNoRegion` | AC-2.1, AC-2.2 |
| T-8 | Swift | same, `editingAPicture` | double-click `obs-likeness` → `.rowValue(.depiction)`; unchanged `confirmRowValue()` → no write; `cancelSheet()` → row closed, no write; redraw → one `updateObservation` with depiction input, polarity kept on a negative row | AC-3.1 – AC-3.4, AC-3.6 |
| T-9 | Swift | same, `noticesAndSaveGate` | no rectangle → hint (info); a failed cut → `cutFailed`, `canConfirm` false; write failing → false, sheet stays, `draft.error` | AC-1.10, AC-1.11, D-10, D-12 |
| T-10 | Swift | `EvidenceGraphSheetTests.swift` `rowValueReadsTheRowAndItsLabels` *(change)* | `.rowValue(.depiction)` → title "Likeness", confirm "Save"; `width(widthClass:)` per D-18 | AC-1.2, D-18 |

Must stay green: everything `scripts/gate.sh` runs; most at risk: `EvidenceCardEntryControllerTests`, `EvidenceGraphRowValueTests`, `CitationComposerDepictionTests`, `DepictionDrawingTests`.

## 9. Definition of done

```
- [ ] Every AC in §2 is true: test name or manual check line for each
- [ ] Every T-# in §8 exists and passes
- [ ] scripts/lint.sh prints lint: PASS before the implementer reports; the orchestrator's gate.sh --no-perf run, beside review, prints gate: PASS (no perf) (gofmt, go vet, go test, go-verify, Xcode tests with no Swift warning, catalog and plan-doc checks); the orchestrator's one full run on the head merged with main prints gate: PASS (go-perf runs when the branch changes `api/`, `core/` (`core/version.go` aside), `go.mod`, `go.sum`, or the scripts the perf run goes through (`scripts/perf.sh`, `scripts/perf-report.py`, `scripts/test.sh`, `scripts/lib/checks.sh`))
- [ ] No Out line was implemented; no code outside §4 / §6 was refactored
- [ ] New user-facing copy is in L10n + Localizable.xcstrings; no stale strings left
- [ ] Sweep: each renamed or deleted name `rg`'d by its old, qualified name across `.agents/`, `.cursor/rules/`, `docs/*.md` and `L10n.swift` with no hit left; `scripts/check-guidance-names.py` passes (lint.sh runs it)
- [ ] Every row of **Rules this plan bends** has the user's answer, and its rule is updated
- [ ] UI matches the brief inventory; no new kit primitive unless the brief marks it New
- [ ] Version bump as the header says (VERSION, core/version.go, MARKETING_VERSION together) — or none
- [ ] This plan: Status → Landed in #N (date); a Landed note lists every difference from the plan
- [ ] deployment-plan.md: map row status; completed.md: one short paragraph of what shipped
- [ ] Brief moved to spike-19/design/archive/ and spike-19/design/README.md updated
- [ ] Domain doc updated: docs/catalog-caches.md Depiction preview row; add-depiction-value names the picture sheet
- [ ] PR description: what shipped, AC evidence, deviations, manual check
```

## 10. Manual check

Use a project with a Source whose graph has a Person, an Artifact that is a PDF with Citations with and without a page, a photo Artifact with a Citation, and an audio Artifact with a Citation; window at 1366 × 900, then stretched past 1600.

1. Add property, "lik", Return: the sheet as the board's `ps-2a`; scroll past the page edge: it stays (AC-1.2, AC-1.6). Tool on, drag, Save: the row saves, the fresh row opens, and the Person's gallery shows the picture (AC-1.3, AC-1.4, slice Check).
2. "Use the whole page", "Use the citation's region"; Escape with the tool on, then with a rectangle drawn (AC-1.5, AC-1.7, AC-1.8). The photo Citation (AC-1.9).
3. Double-click the saved Likeness: the saved rectangle; the row behind as `ps-5`; redraw and Save (AC-3.1, AC-3.2).
4. Select the no-page Citation, then the audio one: the refusals (AC-2.1, AC-2.2). In the composer, remove the page from the Likeness's Citation; double-click the row (AC-3.5).
5. Wide: the sheet as `ps-2b` (PS-W1). Light and dark; VoiceOver reads the title, the notice and the tool.
6. The composer: its viewer strip, Find, locator strip and picture dialog's Draw look and work as before.

## 11. Risks and stop conditions

| Risk | Mitigation |
| --- | --- |
| `PDFView` changes page on swipe before the snap-back, so the page flickers | D-13's snap-back in the host; manual check 1 looks for it |
| The cut runs on a viewer still loading | `imageBlocksSave` holds Save (D-10) |

**Stop and report if:**

- The hidden Escape button does not take Escape from the sheet while the tool is on (D-9 is wrong).
- `PDFView` cannot be held on one page by the snap-back (D-13).
- The composer's viewer looks or works differently after STEP-2.
- The board's frames and an AC above disagree, or the board draws a preview or a Negative checkbox.
- `EvidenceCardEntryController` no longer has `onValueSheet`, `start(of:)` or `saveRow` as § 4 says.

## 12. Open questions

Resolved when the board is agreed, then copied into § 6 macOS and the Board line:

1. The sheet's width and the page area's height at Regular and Wide (D-18). Recommended: 880 × about 760 at Regular, 1280 × about 1100 at Wide, as the provenance sheet's widths.
2. PS-2's page label: plain text "Page 23 of 40" in the strip, or none. Recommended: none; the title names the row and the page cannot change.
3. The edit stand-in's tile size and muting (D-17).

## 13. PR

**Title:** S19-12 — The picture sheet
**Body:** objective in one sentence; what shipped against each US; AC evidence; deviations from the plan; manual check; `Plan: docs/deployment-plan/spike-19/prs/S19-12-picture-sheet.md`.
