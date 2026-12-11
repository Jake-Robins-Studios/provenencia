# S19-12 — The picture sheet

**Status:** Landed in #1263 (2026-12-11)
**Spike / slice:** Spike 19 · Slice 3 — Entry on the cards
**Map row:** [`../deployment-plan.md`](../deployment-plan.md#pr-map)
**Brief:** [S19-D5](../design/archive/S19-D5-picture-sheet.md), board drawn (user, 2026-12-11). Ships PS-1 – PS-9, PS-W1
**Board:** the Evidence graph board, https://claude.ai/artifact/VTZV29RdLdoNapYLDiEEZd (only the user can open it), canvas "Evidence graph canvas", section "Spike 19 · S19-D5", frames `ps-1` – `ps-6`, with its note "S19-D5 board decisions". § 6 macOS describes each frame in words; the implementer does not need the board
**Depends on:** S19-08 ([#1238](https://github.com/Jake-Robins-Studios/provenencia/pull/1238)), S19-10 ([#1246](https://github.com/Jake-Robins-Studios/provenencia/pull/1246)), S19-11 ([#1252](https://github.com/Jake-Robins-Studios/provenencia/pull/1252)), S19-32 ([#1257](https://github.com/Jake-Robins-Studios/provenencia/pull/1257)), landed; S19-D5, drawn
**Blocks:** S19-16
**Branch:** `s19-12-picture-sheet`
**Version bump:** minor — a picture is entered on the card ([`docs/versioning.md`](../../../versioning.md))
**Skills to load:** [`add-depiction-value`](../../../../.agents/skills/add-depiction-value/SKILL.md), [`add-ui-component`](../../../../.agents/skills/add-ui-component/SKILL.md), [`add-localized-string`](../../../../.agents/skills/add-localized-string/SKILL.md), [`add-swift-test`](../../../../.agents/skills/add-swift-test/SKILL.md)
**Rules that bind:** `.cursor/rules/macos-client.mdc`, `.cursor/rules/swift-tests.mdc`, `.cursor/rules/design-system-layers.mdc`
**Context:** [feature §3](../evidence-entry-on-cards.md#the-rows-key-flow) ("Pictures open a tight sheet with a draw tool"); [S19-11](S19-11-value-sheet.md) and [S19-32](S19-32-picture-drawing-model.md) (their **Landed** notes and **Next adds**); working rules "The row's key flow is property, Enter, value, Enter, and a fresh row", "The open row's draft is a `PVInlineDraft`", "One Observation entry model, not a copy", "The selected Citation is UI state, remembered per Artifact", "An Observation write patches its graph"
**Planned:** 2026-12-11 against `main` @ `d9ed094`
**Landed:** `main` was 0.82.4, so the bump is 0.82.4 to 0.83.0. Differences from the plan: the property step's picker clears a refusal on typing (`EvidenceCardLiveRowView` sets `onTextChange` to `clearError()`, for AC-2.3); the open row of a saved picture is as high as the saved picture's row (60) with a 24 pt tile; `ArtifactViewerPanel` takes an optional `pageHeight` (430 Regular, 880 Wide, read as heights) and a trailing-aligned `trailing` slot; `EvidenceCardView.likenessRelPaths(rows:open:)` is static so T-11 reads it; `ArtifactPDFViewportPageTests.aHeldPageSnapsBackAndReportsNothing` covers D-14's snap-back; the picture form owns the save-error Callout and the row value form hides its own for a depiction.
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

A researcher adds a Likeness to a Person, or a Picture to an Event or Place, from the card. Picking the Property in the open row opens a sheet over the graph that shows the selected Citation's page with zoom, the rectangle tool and two shortcut buttons; drawing a rectangle and saving writes the picture on that Citation, and a fresh Add property row opens. A double-click on a saved picture row opens the same sheet on its region. Pictures are listed only on a PDF or photo Citation; a PDF Citation with no page refuses at the row.

**Why now.** Dogfood bar 4's picture case; S19-16 waits on it.

**What stays.** The composer's viewer and its picture dialog look and work as today (its pane moves onto the shared panel).

## 2. User stories

Data: John Hale (Person); PDF `art-0` (40 pages) with `cit-1` (page 23, own region, selected) and `cit-2` (no page); JPEG `art-1` with `cit-5`; audio `art-2` with `cit-6`. Rows: Age 42, Likeness on `cit-1` (`obs-likeness`).

**US-1.** As a researcher, I add a picture from a card.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-1.1 | Add property; type "lik" | Likeness is listed with the sheet mark (PS-1) |
| AC-1.2 | Return on Likeness | The picture sheet opens: title "Likeness", subtitle "John Hale"; page 23 fitted; zoom group, rectangle tool off, "Use the whole page", "Use the citation's region"; plain text "Page 23 of 40" at the strip's right end; no page arrows, Set page, Find or Clear; the hint Callout; Save off. The row behind reads LIKENESS over "In the sheet" (PS-2, PS-7) |
| AC-1.3 | AC-1.2; rectangle tool on; drag on the page | The rectangle shows; the tool turns off; Save on (PS-3) |
| AC-1.4 | AC-1.3; Save | One `AddObservationsToCitation` on `cit-1` for Likeness with a depiction input (region on page 23, an image path); the sheet closes; the card shows the saved Likeness row and a fresh open row in its property step (PS-9) |
| AC-1.5 | AC-1.2; "Use the whole page" | The rectangle covers page 23; Save on. "Use the citation's region" sets the rectangle around `cit-1`'s region |
| AC-1.6 | AC-1.2; scroll or swipe to another page | The sheet stays on page 23 |
| AC-1.7 | AC-1.3; Escape | "Discard changes?"; Discard → the row's property step, "Likeness" kept (PS-9) |
| AC-1.8 | AC-1.2; tool on; Escape | The tool turns off; the sheet stays |
| AC-1.9 | `cit-5` selected (the photo); Return on Likeness | The whole photo shows, with no page label; the shortcut reads "Use the whole photo"; no citation-region button (PS-4) |
| AC-1.10 | AC-1.4 with the write failing | The sheet stays, the rectangle kept, the engine's message in a danger Callout (PS-6) |
| AC-1.11 | AC-1.3; the cut fails | Before Save: "The region could not be cut from the file. Check that the file is still in the project, then draw it again." in a danger Callout, Save off. A cut failing while Save runs: the sheet stays with the composer's render-failed message |

**US-2.** As a researcher, a Citation that cannot take a picture tells me why at the row.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-2.1 | `cit-2` selected; Return on Likeness | No sheet; the row is in its property step, "Likeness" kept, the error panel reads "This citation has no page in the file. Set its page in the composer to add a picture." (PS-8) |
| AC-2.2 | `cit-6` selected (audio); Add property; type "lik" | Likeness is not listed (PS-1) |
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
| Picture Properties listed by the selected Citation's file and opening the sheet (PS-1, PS-2) | STEP-3, STEP-4, STEP-6, AC-1.1, AC-1.2, AC-2.2 |
| Drawing, the shortcuts, Escape, the page held (PS-3, PS-4) | STEP-1, STEP-5, STEP-7, AC-1.3, AC-1.5 – AC-1.9 |
| Save, cut, failures, notices (PS-5, PS-6, PS-9) | STEP-4, STEP-5, STEP-6, AC-1.4, AC-1.10, AC-1.11 |
| The row's refusal (PS-8) | STEP-4, STEP-6, AC-2.1, AC-2.3, AC-3.5 |
| An edit of a saved picture | STEP-4, STEP-6, US-3 |
| The row behind (PS-7); Wide (PS-W1) | STEP-7, STEP-8 |
| One viewer panel the composer's pane and the sheet share; optional page controls; one viewer-source builder; a held page | STEP-1, STEP-2 |

| Out | Home |
| --- | --- |
| Removing the composer's picture drawing; moving the `depiction*` caption keys into `L10n.Depiction` | S19-16 |
| A preview thumbnail in the sheet; a Negative checkbox in the sheet | not planned (user, 2026-12-11) |
| Setting the Citation's page from the sheet | not planned (user, 2026-12-11) |
| Moving a picture row to another Citation | S19-14 |
| A bridge's rows | S19-15 |
| A tone per `DepictionCaptionState` shared by both hosts | not planned: the hosts' chrome differs |

## 4. Current state

| Area | Where | Today |
| --- | --- | --- |
| Editor table | `macos/App/Features/Catalog/ObservationEntry/ObservationValueEditor.swift` `offeredOnCard` | False only for `.sheet(.depiction)` |
| Property list | `ObservationVocabulary.swift` `rowPropertyOptions` (line 174) | Passes `capabilities: .none`, so `isOffered` drops every picture before the `offeredOnCard` filter |
| Compare | `ObservationValueInput.swift` `Fields.written`, `Written` | No depiction field: a redrawn picture reads clean |
| Open row | `macos/App/Features/EvidenceGraph/EvidenceCardEntryController.swift` `open(_:)`, `start(of:)`, `enterValueStep`, `submitAdd`, `submitEdit`, `saveRow`, `liveOpenRow` | `start` refuses a picture edit with `.refused(.sheet)`; saves send no depiction input; `saveRow` maps every error to `L10n.Errors.message`; `liveOpenRow` builds `savedValue` text only |
| Card actions | `EvidenceGraphModel+CardActions.swift` `performCardAction`, `selectRowCitation` | `.sheet, .unavailable` → the composer; the Citation lookup (cache, then `store.getCitation`, NSLog on failure) is inline in `selectRowCitation` |
| Sheets | `EvidenceGraphModel.swift` `entry` (`onValueSheet` sets `sheet = .rowValue`); `EvidenceGraphModel+Sheets.swift` `rowSheetState`, `cancelRowValue`, `confirmRowValue`; `EvidenceGraphSheet.swift` `width` (520 for `.rowValue`, else `PVFormDialog.defaultWidth`) | No picture state |
| Sheet body | `EvidenceGraphRowValueForm.swift` | `case .depiction, nil: EmptyView()`; Negative shows when `entry.offersNegative` |
| Row paint | `EvidenceCardView.swift` `paintOpenRow` (in-sheet stand-in, line 280); likeness tiles via `ThumbnailCache.shared.cachedImage` (line 496); `EvidenceCardPartLayouts.swift` `EvidenceCardRowLayout.Value` (line 147), `EvidenceCardOpenRowLayout` (line 392) | Stand-in is text only; the open row's layout has no tile |
| Drawing rules | `Features/Catalog/ObservationEntry/DepictionDrawing.swift` `DepictionDrawingInput`, `DepictionDrawing.captionState`, `DepictionCaptionState` | One ladder; the input is built only by the composer (`CitationComposerModel+Depiction.swift` `depictionDrawingInput`, `depictionCapabilities`) |
| Locator | `Features/CitationComposer/CitationLocatorDraft.swift` | Reached by `DepictionValueDraft` and now the graph, from the composer's folder |
| Viewer pane | `Features/CitationComposer/CitationComposerViewerPane.swift` | Strip (chrome, Clear, Find), Find row, locator strip, drawing band and canvas in one composer view |
| Viewer chrome | `Features/ArtifactViewer/ArtifactViewer.swift` `ArtifactViewerToolChrome` (`locatorPage`, `onSetPage`, `isSetPageEnabled`) | Page group and Set page always drawn on a PDF |
| Viewer model | `ArtifactViewerModel.swift` `setPage(_:)`; `ArtifactPDFViewport.swift` `pdfLayoutChanged` reports scroll and swipe as `onPageChange` | No way to hold one page |
| Tests | `macos/ProvenenciaTests/EvidenceCardEntryControllerTests.swift`, `EvidenceGraphRowValueTests.swift`, `ObservationEntryModelTests.swift` `rowEditorsAndOptions` (tests named in the Steps); fixtures `EvidenceCardEntryFixtures.swift` `entryGraphModel` (line 95), `entryObservation` (line 148) | Pin the composer path; `obs-likeness` has no depiction payload; `cit-1`, `cit-2` have `locatorJSON "{}"` |

**Precedent.** S19-11 ([#1252](https://github.com/Jake-Robins-Studios/provenencia/pull/1252)): copy its sheet wiring (`onValueSheet`, `.rowValue`, `rowSheetState`, `confirmRowValue`, `EvidenceGraphRowValueForm`). The composer's `CitationComposerModel+Depiction.swift` and `+Authoring.swift` host `DepictionDrawing`; copy their calls (D-8), not their dialog orchestration.

## 5. Decisions

| ID | Decision | Why | Rejected |
| --- | --- | --- | --- |
| D-1 | The rectangle lives in the row's `valueFields.depictionDraft`, written by `setPicture(_:)` (ignored while saving). `EvidenceCardPictureSheet` holds the `DepictionDrawing` (its `viewer`) and the armed tool; the graph model's `pictureSheet` is dropped by a `didSet` on `sheet` leaving `.rowValue(.depiction)` | Working rules on the row's draft and one entry model | Clears in each close path |
| D-2 | `offeredOnCard` goes. `EvidenceCardOpening` goes: `open(_:)` returns `Bool` (`@discardableResult`), `EvidenceCardRowStart.refused` has no payload, and `performCardAction` sends `false` to the composer | S19-11 Next adds; only `.unavailable` is left | Keeping a one-case enum |
| D-3 | `rowPropertyOptions` goes; the controller calls `propertyOptions(forSubjectID:capabilities:used:)` with capabilities from `selectedCapabilities: () -> ArtifactLocatorCapabilities` *(new `init` parameter beside `selectedCitationID`, default `{ .none }`)*, which the graph model's builder gives as `citations.shownRow?.artifact.viewerKind.locatorCapabilities ?? .none` | `isOffered` is the composer's rule; pictures listed only on a PDF or photo | A second "can take a picture" check |
| D-4 | `extension CatalogArtifact { var viewerKind: ArtifactViewerKind; func viewerSource(projectDir:) -> ArtifactViewerSource }` *(new, `macos/App/Features/Catalog/CatalogArtifact+Viewer.swift`)* is the one media-type read, (the viewer's types name no catalog type). `DepictionDrawingInput.init(locator:citationIsSaved:artifact:draft:savedDraft:isBlocked:)` *(new, in an extension)* builds the input with it; the composer's `depictionDrawingInput` and `depictionCapabilities` call them | One builder | A second init |
| D-5 | A new row: `openValueSheet(.depiction)` takes `citations.selectedCitationID` from `listedCitationsHandle?.value` and `citations.shownRow?.artifact`. No Citation → `entry.refuseSheet(addPropertyNeedsCitation)`; `needsPage` → `entry.refuseSheet(L10n.Depiction.needsPage)` (`back()`, then `draft.error`). Else the sheet opens and the graph model starts `load(citation:artifact:projectDir:)` | Already listed, so no read waits | Refusing inside the sheet |
| D-6 | An edit: the row's own Citation from `rowCitation(id:) async -> CatalogCitation?` *(extracted from `selectRowCitation`, which calls it and keeps its NSLog)*, its Artifact from `citations.artifactRows`. The sheet opens at once; the read and `load(citation:artifact:projectDir:)` run in `pictureSheet.loadTask`; nothing found → no load, so the cannot-cut notice shows | The region lies on its own Citation's page | Waiting before opening |
| D-7 | `load(citation:artifact:projectDir:) async` stores the Citation and Artifact, loads `artifact.viewerSource(projectDir:)`, then holds the Citation's page; tests await `loadTask: Task<Void, Never>?`. `drawing.attach(read:)` holds the controller weakly and reads `DepictionDrawingInput(locator: CitationLocatorDraft.decode(citation.locatorJSON), citationIsSaved: true, artifact:…)` (no Citation yet → `unattachedInput`), `draft` the row's `depictionDraft`, `savedDraft` `DepictionValueDraft(from:)` of the saved Observation, `isBlocked` `entry.draft.isSaving`. A read landing after `pictureSheet` changed is dropped | S19-32's attach | — |
| D-8 | The controller reads `pictureDrawing: () -> DepictionDrawing?` *(new `init` parameter, default `{ nil }`)*, given by the graph model's builder as `selectedCitationID` is. Add: take the draft before `saveRow`, write inside `withSaveInput` with the draft's `depiction` set; edit: `depictionInput` only when `isRedrawn` (as `+Authoring`). `saveRow` catches `DepictionRenderFailed` → `depictionRenderFailed`. No drawing → false, no write, `draft.error` `observationSaveFailed` | The controller owns the save (S19-11 D-6) | The sheet writing |
| D-9 | `Written.depictionLocator` *(new)* is `depictionDraft.locator`, so a redrawn picture is dirty and an unchanged edit writes nothing | `isRedrawn`'s rule; S19-11 D-7's one list | Comparing `valueDepictionID` |
| D-10 | The picture form shows no Negative; the row keeps its polarity (an edit saves the saved one). Go's rule is unchanged | User, 2026-12-11: no Negative in the picture sheet; sheet chrome, not a value rule | A client `offersNegative` per value type |
| D-11 | The sheet opens with the tool off; a commit turns it off, as the composer does. With the tool on, the form reports `pvSheetInnerEdit(true)` and a hidden button with `.keyboardShortcut(.cancelAction)` turns it off | User, 2026-12-11; `DesignSystem/README.md` inner edits | Escape always cancelling |
| D-12 | `rowSheetState.canConfirm` adds `!(drawing.imageBlocksSave || drawing.input.needsPage)` while `pictureSheet` is set; the form runs `.task(id: drawing.pendingCutKey) { await drawing.renderPreview() }` and shows no preview | The one save gate S19-32 named; a failed cut shows before Save | Cutting only on Save |
| D-13 | `EvidenceCardPictureSheet.notice(for: DepictionCaptionState) -> (tone: PVCalloutTone, message: LocalizedStringResource)?` maps the one ladder, `drawing.captionState`: `cannotCut`, `cutFailed` danger; `needsPage`, `hidden` warning; `empty` info (the hint); `redrawn`, `box` none. Words in § 6 Strings | One order; the board tones the sheet's Callouts | A second ladder |
| D-14 | `ArtifactViewerModel.hold(page:)` *(new)* goes to the page, then sets `heldPage`; while held `setPage(_:)` to another page is a no-op; `load`, `unload` clear it. `ArtifactPDFViewport.holdsPage` *(new)* sends `PDFView` back from any other reported page, unreported. The sheet holds the Citation's page after `load` | The viewer owns paging | Disabling scroll |
| D-15 | `ArtifactViewerPanel` *(new)*: `ArtifactViewerToolChrome` (now `pageControls: ArtifactViewerPageControls?`, nil drawing no page group or Set page), a `trailing` slot, `bands` between strip and page, `isStripDisabled`, then `ArtifactViewer` padded `PVSpacing.space6`. The composer passes Clear and Find as `trailing`; the Find row and divider, locator strip and drawing band as `bands`; `isTranscribing` | Map scope; the panel's second caller | Two shells |
| D-16 | `CatalogArtifact.viewerSource(projectDir:)` (D-4) builds the source the composer builds today; both hosts use it. `CitationLocatorDraft.swift` moves to `macos/App/Features/ArtifactViewer/` | One builder (map scope); the graph and `ObservationEntry` read the locator | Leaving them in the composer |
| D-17 | `EvidenceCardOpenRow.savedValue` becomes `SavedValue?` *(new)*, `.text(String)` or `.likeness(relPath:)`, chosen by `likenessRelPath` as `EvidenceCardRowLayout.Value` is. `likenessRelPaths` includes the open row's, so `loadMissingLikenesses` loads it; `paintOpenRow` paints it with `painter.tile`, muted, at a rect `EvidenceCardOpenRowLayout` adds, smaller than the saved row's tile so the open row keeps the saved row's height (board) | The saved row's one image path; one choice | A second optional field |
| D-18 | `EvidenceGraphSheet.width(widthClass:)` *(replaces `width`)*: the picture sheet 720 at Regular, 1120 at Wide (board), read from `\.pvWidthClass` in `EvidenceGraphView`; 520 for name and date; `PVFormDialog.defaultWidth` for the rest. The picture form gives the page area 430 at Regular, 880 at Wide | `PVProvenanceColumns.panelWidth` is the per-class precedent | A width in the form |
| D-19 | After a new picture saves, the fresh row is the usual empty row (S19-11) | Bar 3's key flow | The composer's "keep Likeness for the next face" |
| D-20 | `L10n.Depiction` *(new namespace)* holds the picture copy this PR adds | A value namespace, as `L10n.NameValue` and `L10n.Dates`; S19-16 moves the `depiction*` keys into it | `L10n.EvidenceGraph` |

**Rules this plan bends.** None.

## 6. Design

### Codebase fit

| New *(this PR adds)* | Kind | Closest existing | Why not reuse or extend it |
| --- | --- | --- | --- |
| `ArtifactViewerPanel` *(new)* `Features/ArtifactViewer/ArtifactViewerPanel.swift` | feature view | `CitationComposerViewerPane` | Its shell, with two callers (D-15) |
| `ArtifactViewerPageControls` *(new)* `{ locatorPage: Int?, onSetPage, isSetPageEnabled }` in `ArtifactViewer.swift` | struct | the three chrome parameters | Replaces them (D-15) |
| `ArtifactViewerModel.heldPage`, `hold(page:)`; `ArtifactPDFViewport.holdsPage` *(new)* | state, param | `setPage`, `suppressPageCallback` | D-14 |
| `CatalogArtifact.viewerKind`, `viewerSource(projectDir:)`; `DepictionDrawingInput.init(locator:citationIsSaved:artifact:draft:savedDraft:isBlocked:)` *(new)* | extension, init | `ArtifactViewerKind.classify(mediaType:)`; the composer's inline source build, `depictionDrawingInput` | Their bodies, moved (D-4, D-16) |
| `Written.depictionLocator` *(new)* | field | `Written` | D-9 |
| `EvidenceCardPictureSheet` *(new)* `Features/EvidenceGraph/EvidenceCardPictureSheet.swift`: `drawing`, `armedTool`, `loadTask`, `notice(for:)`, `load(citation:artifact:projectDir:)`, `commit(_:) -> Bool` (for `onCommitRegion`), `useWholeFile()`, `useCitationRegion()` | `@MainActor @Observable` class | `CitationComposerModel+Depiction.swift` | The composer's binds its dialog (D-1) |
| `EvidenceCardEntryController` `init(selectedCapabilities:pictureDrawing:)` parameters, `setPicture(_:)`, `refuseSheet(_:)` *(new)* | read closures, funcs | `selectedCitationID`, `setName(_:)`, `addPropertyNeedsCitation` | D-3, D-5, D-8 |
| `EvidenceCardOpenRow.SavedValue` *(new)* | enum | `EvidenceCardRowLayout.Value` | D-17 |
| `EvidenceGraphModel.pictureSheet`, `openValueSheet(_:)`, `rowCitation(id:)` *(new)* | property, funcs | the `onValueSheet` closure; `selectRowCitation` | `openValueSheet` replaces the closure's body |
| `EvidenceGraphPictureForm` *(new)* `Features/EvidenceGraph/EvidenceGraphPictureForm.swift` | view | `EvidenceGraphRowValueForm` | That form's `.depiction` arm hosts it |
| `L10n.Depiction` keys of § 6 Strings *(new)* | keys | `L10n.CitationComposer.depiction*` | D-20 |
| `EvidenceGraphPictureSheetTests.swift` *(new)*; § 8 fixture parameters | tests, fixtures | `EvidenceGraphRowValueTests.swift` | — |

**Deletes.** `ObservationValueEditor.offeredOnCard` and its two readers' checks; `ObservationVocabulary.rowPropertyOptions`; `EvidenceCardOpening`; `performCardAction`'s `.sheet` arm; the composer's inline `ArtifactViewerSource` build and its media-type read in `depictionCapabilities`; `ArtifactViewerToolChrome`'s `locatorPage`, `onSetPage`, `isSetPageEnabled`; `EvidenceGraphSheet.width`; the `.depiction` `EmptyView` arm; the tests' composer expectations named in § 4. Comments that become false: `EvidenceCardEntryController.swift` lines 24, 173, 231, 318 ("name or a date", "with no picture"); `EvidenceGraphSheet.swift` 27, 121; `EvidenceCardOpenRow.swift` 57; `EvidenceGraphModel+CardActions.swift` 9; `ObservationValueEditor.swift` 31; the doc comment on `propertyOptions`; `DepictionCaptionState`'s "one place for the order and the tone" (`DepictionDrawing.swift` 42–43) becomes "the order; each host words and tones it".
**Next adds.** S19-14: the move write checks a picture's region with `locator.ValidateDepictionRegion` in Go; the card shows its refusal. S19-16: the composer's picture dialog goes, the `depiction*` keys move into `L10n.Depiction`, and `ArtifactViewerPanel` keeps the composer as a caller; from then no screen authors a negative picture.

### Reach

A double-click on a picture row runs `entry.open(.edit)`, then `openValueSheet`; `selectRowCitation` still runs. A read landing after the sheet closed is dropped (D-7). A row whose Subject or Citation leaves while the sheet shows: Save off, Cancel closes (S19-11). A held page past the file's last page: `canCut` false, so the cannot-cut notice shows.

### Scale

At the map's Scale: one write per Save, patched onto one card (S19-23). The cut is one region up to 2,048 px, as the composer's. No new list read; an edit reads at most one Citation.

### Edges

- **Assumptions.** `DepictionDrawing.previewState` expects the host to run `renderPreview` (D-12). `PVInlineDraft.isDirty` re-reads the saved row: `DepictionValueDraft(from:)` decodes the same locator each time (T-2). The property step's Return takes a Property from the current list, so a Likeness typed before the selected Citation changed to an audio one is not taken.
- **Neighbors.** A JPEG: no refusal, no hold. Audio, video, unsupported or no file: pictures not listed (T-4). A region Go hid: hidden notice, Save off until redrawn.
- **Removed inputs.** The selected Citation changing while the sheet shows: the sheet keeps the source it opened on; a new row saves on the selected Citation at Save (S19-11).
- **Real data, untrusted size.** None.

### Schema

None — no catalog change.

### Go core

None — `AddObservationsToCitation` and `UpdateObservation` take depictions today. The no-page refusal mirrors Go's region check before the sheet opens, as the composer's does (S19-32 D-1); STEP-9 logs it.

### FFI

None —

### macOS

| Building block | Component | Home | Notes |
| --- | --- | --- | --- |
| The picture sheet | `PVFormDialog` via the graph's one `.pvFormDialog` | `EvidenceGraphView` | Body `EvidenceGraphRowValueForm` → `EvidenceGraphPictureForm`; size D-18 |
| Strip and page | `ArtifactViewerPanel` (feature view), `pageControls: nil`, tools `DepictionDrawing.regionTools` | `Features/ArtifactViewer/` | `locatorPage` the Citation's page |
| Shortcuts | `PVButton` ghost `.sm` | panel's `trailing` slot, after the rectangle tool | `drawing.input.wholeFileTitle` → `ArtifactRegionDraft.whole`; `depictionUseCitationRegion` → `citationBoundingRegion`, shown only when non-nil; off unless `drawing.canStartDrawing` |
| Page label | `Text`, secondary | `trailing` slot, right end | `L10n.Depiction.pageLabel(viewer.page, of: viewer.pageCount)` on a PDF only |
| Notice | `PVCallout` (`.info`, `.warning`, `.danger`) | panel's `bands` slot, between strip and page | D-13 |
| Save error | `PVCallout` danger | the form, above the buttons | `entry.draft.error`, as S19-11 |
| Row behind | `paintOpenRow` | `EvidenceCardView` | D-17 |

The frames, in words, beyond the ACs: **`ps-2a`** (Regular) the sheet centred, 720 wide; strip zoom out, percent, zoom in | rectangle tool (tinted when on, VoiceOver "Rectangle, toggle button") | shortcuts | page label; the page fitted in a 430-high area. **`ps-2b`** (Wide) 1120 wide, page area 880, otherwise as Regular. **`ps-4`** the Callouts of D-13 alone; Save in the kit's running state; while the file loads or is empty the viewer's own states show in the page area. **`ps-5`** the edit tile of D-17. `ps-1`, `ps-3`, `ps-6` draw AC-1.1, AC-1.2 and AC-1.9, AC-1.4 and AC-1.7.

Accessibility identifiers: prefix `evidenceGraph.rowValue.picture` (`.page`, `.tool.rectangle` from the chrome, `.useWhole`, `.useCitationRegion`, `.pageLabel`, `.notice`).

### Strings

| Key *(new)* | Text |
| --- | --- |
| `L10n.Depiction.hint` | "Choose the rectangle tool, then drag around the picture." |
| `L10n.Depiction.needsPage` | "This citation has no page in the file. Set its page in the composer to add a picture." |
| `L10n.Depiction.regionHidden` | "This region no longer matches the citation's page. Draw it again." |
| `L10n.Depiction.pageLabel(_:of:)` | "Page %lld of %lld" |

Reused: `L10n.CitationComposer.depictionUseWholePage`, `depictionUseWholePhoto`, `depictionUseCitationRegion`, `depictionCaptionCannotCut`, `depictionCaptionCutFailed`, `depictionRenderFailed`, `observationSaveFailed`; `L10n.EvidenceGraph.addPropertyNeedsCitation`. The composer's `depictionRegionHidden` and `depictionNeedsPage` point at buttons "below" and the composer's page field, which the sheet does not have, so these keys are their own.

## 7. Steps

**STEP-1 — The viewer: a held page, one source builder, the locator's folder**
Files: `ArtifactViewerModel.swift`, `ArtifactPDFViewport.swift`, `CitationLocatorDraft.swift` → `macos/App/Features/ArtifactViewer/`, `ArtifactViewerModelTests.swift`. Do: D-14; D-16's move. Check: T-3 passes; `scripts/lint.sh` passes.

**STEP-2 — Optional page controls and one viewer panel**
Files: `ArtifactViewer.swift`, `ArtifactViewerPanel.swift` *(new)*, `CitationComposerViewerPane.swift`. Skill: `add-ui-component`. Do: D-15. Check: the composer's viewer, Find, locator strip and picture drawing look and work as before (manual check 6).

**STEP-3 — The rules: capabilities, one input builder, compare, strings**
Files: `DepictionDrawing.swift`, `ArtifactViewerKind.swift`, `CitationComposerModel+Depiction.swift`, `ObservationValueInput.swift`, `ObservationValueEditor.swift`, `ObservationVocabulary.swift`, `L10n.swift`, `Localizable.xcstrings`, `CatalogArtifact+Viewer.swift` *(new)*, `DepictionDrawingTests.swift`, `ObservationEntryModelTests.swift` (`rowEditorsAndOptions`, lines 46 and 50 call `propertyOptions`). Skill: `add-localized-string`. Do: D-4, D-9, D-16's builder, D-20; `rowPropertyOptions` and `offeredOnCard` go (D-3), with their doc comments. Check: T-1, T-2 pass; `CitationComposerDepictionTests` pass.

**STEP-4 — The controller lists, refuses and saves a picture**
Files: `EvidenceCardEntryController.swift`, `EvidenceCardOpenRow.swift`, `EvidenceGraphModel+CardActions.swift` (`performCardAction`), `EvidenceCardView.swift` (`savedValue`'s one reader), `EvidenceCardEntryFixtures.swift` (line 64 passes the new `init` parameters), `EvidenceCardEntryControllerTests.swift`, `EvidenceGraphModelTests.swift` (lines 2141, 2151). Rewrite every `open(...) == .opened`, `.unavailable` or `.sheet` assertion as a `Bool` check (about 25 in `EvidenceCardEntryControllerTests.swift`, lines 542–814), and every `savedValue` comparison (lines 597, 638, 642, 659) as `.text(…)`. Do: D-2, D-3's parameter, D-5's `refuseSheet`, D-8, `setPicture(_:)`, D-17's enum set in `liveOpenRow`; change `propertyOptionsListOnlyWhatTheCardEdits` and `anEditOfANameOrDateOpensTheSheet` (its `sheetPropertyIDs` line 660 gains Likeness). Check: T-4, T-5 pass.

**STEP-5 — The picture sheet model**
Files: `EvidenceCardPictureSheet.swift` *(new)*, `EvidenceCardEntryFixtures.swift` (§ 8 fixtures), `EvidenceGraphPictureSheetTests.swift` *(new)*. Do: D-1, D-7, D-13; `commit(_:)` writes `drawing.commit`'s draft through `setPicture` and turns the tool off; `useWholeFile()`, `useCitationRegion()` likewise. Check: T-9 passes.

**STEP-6 — The graph model opens, loads, saves and closes it**
Files: `EvidenceGraphModel.swift`, `EvidenceGraphModel+Sheets.swift`, `EvidenceGraphModel+CardActions.swift` (`rowCitation(id:)`), `EvidenceGraphPictureSheetTests.swift`, `EvidenceGraphRowValueTests.swift`. Do: D-1's `didSet`, D-3's and D-8's parameters in the entry's builder, D-5, D-6, D-12's gate; `openValueSheet` replaces the `onValueSheet` body; change `doubleClickOnANameOrDateRowOpensTheSheet` (likeness now opens `.rowValue(.depiction)`). Check: T-6 – T-8 and T-12 pass.

**STEP-7 — The sheet's form**
Files: `EvidenceGraphPictureForm.swift` *(new)*, `EvidenceGraphRowValueForm.swift`, `EvidenceGraphSheet.swift`, `EvidenceGraphView.swift`, `EvidenceGraphSheetTests.swift`. Skill: `add-ui-component`. Do: § 6 macOS; D-10 (the form's Negative row, drawn outside its `switch`, is skipped for `.depiction`), D-11, D-12's task, D-18; `EvidenceGraphSheetTests` lines 83 and 98 read `width(widthClass:)`. Check: T-10 passes; AC-1.2, AC-1.8 in the app.

**STEP-8 — The row behind**
Files: `EvidenceCardPartLayouts.swift` (`EvidenceCardOpenRowLayout`'s tile rect), `EvidenceSubjectCardLayout.swift` (line 83 builds the open row's layout), `EvidenceCardView.swift` (`likenessRelPaths`, `paintOpenRow`), `EvidenceCardPartLayoutTests.swift` (its five `EvidenceCardOpenRowLayout` calls). Do: D-17. Check: T-11 passes; manual check 3.

**STEP-9 — Docs**
Files: `completed.md`, `deployment-plan.md` (map row), this plan, `design/S19-D5-picture-sheet.md` → `design/archive/`, `design/README.md`, `docs/catalog-caches.md` (the Depiction preview row's host: "the composer or the picture sheet"), `.agents/skills/add-depiction-value/SKILL.md` (line 14's paragraph: the card's picture sheet is a second host, through `EvidenceCardPictureSheet`), `docs/ideas/depictions-and-likenesses.md` (one line: the no-page refusal mirrors Go's region check in the client, in both hosts). Check: `python3 scripts/check-plan-docs.py` passes.

Commits: one per behavior; the subject is one full imperative sentence ending in a period.

## 8. Tests

Fixtures: `entryGraphModel` gains `artifactMediaType: String = "image/jpeg"` (picture tests pass `application/pdf` for `art-0`), `extraArtifacts: [CatalogArtifact] = []` and `extraCitations: [CatalogCitation] = []`, adding them to `graph.artifactIDs`: `art-1` (JPEG) with `cit-5`, `art-2` (audio) with `cit-6`; `cit-1`'s locator gets page 23. `entryObservation` gains `depiction:` and `polarity:`; `obs-likeness` gets a depiction payload, `obs-photo-likeness` *(new)* is a Likeness on `cit-5`, `obs-nopage-likeness` *(new)* one on `cit-2`. Select with `selectCitation(_:onArtifact:)`. A test that cuts awaits `pictureSheet.loadTask?.value` first (`load` clears the viewer), then calls `installImageForTesting` on `drawing.viewer`; that sets page 1, so cutting tests use the JPEG `cit-5`.

| ID | Layer | File · test | Case: input → expected | Covers |
| --- | --- | --- | --- | --- |
| T-1 | Swift | `DepictionDrawingTests.swift` `inputFromALocatorAndArtifact` *(new)* | PDF, page 23 → `needsPage` false, `capabilities.supportsRegionLocator`; PDF, no page, saved → `needsPage` true; JPEG → false; audio → no region locator | AC-2.1, D-4 |
| T-2 | Swift | `ObservationEntryModelTests.swift` `writtenComparesWhatASaveWrites` *(change)* | a saved Likeness read twice → equal; region changed → differs | AC-3.3, D-9 |
| T-3 | Swift | `ArtifactViewerModelTests.swift` `aHeldPageStays` *(new)* | loaded 40-page PDF, `hold(page: 23)` → page 23; `setPage(24)` → 23; `goToNextPage()` → 23; `unload()` → `heldPage` nil | AC-1.6, D-14 |
| T-4 | Swift | `EvidenceCardEntryControllerTests.swift` `propertyOptionsListOnlyWhatTheCardEdits` *(change)*; `anEditOfANameOrDateOpensTheSheet` *(change)* | PDF capabilities → Likeness listed; audio → not; `obs-likeness` → `open` true, value step, recorder gets `.depiction` | AC-1.1, AC-2.2, D-2, D-3 |
| T-5 | Swift | `EvidenceCardEntryControllerTests.swift` `aPictureRowRefuses` *(new)* | `refuseSheet("x")` → property step, Likeness kept, `draft.error` "x"; `setText` clears it; a picture write throwing `DepictionRenderFailed` → false, `draft.error` `depictionRenderFailed` | AC-1.11, AC-2.1, AC-2.3, D-5, D-8 |
| T-6 | Swift | `EvidenceGraphPictureSheetTests.swift` `aNewPictureSavesWithItsImage` *(new)* | `cit-5` selected; choose Likeness; await load; install an image; `commit(rect)`; `confirmRowValue()` → true; one `addObservationsToCitation` on `cit-5`; the FakeStore's saved Observation has the region JSON and an image path; `pictureSheet` nil; fresh row | AC-1.3, AC-1.4, AC-1.9 |
| T-7 | Swift | same, `aCitationWithNoPageRefuses` | `cit-2` selected; Likeness → `sheet` nil, `draft.error` `needsPage`; no Citation selected → `addPropertyNeedsCitation` | AC-2.1, D-5 |
| T-8 | Swift | same, `editingAPicture` | double-click `obs-likeness` → `.rowValue(.depiction)`; unchanged `confirmRowValue()` → no write; `cancelSheet()` → row closed, no write, `pictureSheet` nil; `obs-photo-likeness`, negative: redraw → one `updateObservation` with depiction input, polarity kept | AC-3.1 – AC-3.4, AC-3.6, D-1 |
| T-9 | Swift | same, `theNoticeFollowsTheCaption` | loaded, no image installed → cannot-cut, `.danger`; image installed, no rectangle → `.info` hint; rectangle → none | D-13 |
| T-12 | Swift | same, `theSaveGate` | cannot-cut → `canConfirm` false; `obs-nopage-likeness` edit → `needsPage`, `.warning`, `canConfirm` false; write failing → false, sheet stays, `draft.error` | AC-1.10, AC-3.5, D-12 |
| T-10 | Swift | `EvidenceGraphSheetTests.swift` `rowValueReadsTheRowAndItsLabels` *(change)* | `.rowValue(.depiction)` → title "Likeness", confirm "Save"; `width(widthClass:)` 720 Regular, 1120 Wide; name 520; create 480 | AC-1.2, D-18 |
| T-11 | Swift | `EvidenceCardPartLayoutTests.swift` `anOpenPictureRowHasATile` *(new)* | an open edit row with `.likeness` → a tile rect inside the row, smaller than the saved row's tile, row height equal to the saved row's; its path in `likenessRelPaths`; `.text` → none | AC-3.1, D-17 |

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
- [ ] Domain doc updated: docs/catalog-caches.md Depiction preview row; add-depiction-value names the picture sheet; the ideas line in docs/ideas/depictions-and-likenesses.md
- [ ] PR description: what shipped, AC evidence, deviations, manual check
```

## 10. Manual check

Use a project with a Source whose graph has a Person, an Artifact that is a PDF with Citations with and without a page, a photo Artifact with a Citation, and an audio Artifact with a Citation; window at 1366 × 900, then stretched past 1600.

1. Add property, "lik", Return: the sheet as the board's `ps-2a`; scroll past the page edge: it stays (AC-1.2, AC-1.6). Tool on, drag, Save: the row saves, the fresh row opens, and the Person's gallery shows the picture (AC-1.3, AC-1.4, slice Check).
2. "Use the whole page", "Use the citation's region"; Escape with the tool on, then with a rectangle drawn (AC-1.5, AC-1.7, AC-1.8). The photo Citation (AC-1.9).
3. Double-click the saved Likeness: the saved rectangle; the row behind as `ps-5`; redraw and Save (AC-3.1, AC-3.2).
4. Select the no-page Citation: the refusal (AC-2.1); the audio one: no Likeness listed (AC-2.2). In the composer, remove the page from the Likeness's Citation; double-click the row (AC-3.5).
5. Wide: the sheet as `ps-2b` (PS-W1). Light and dark; VoiceOver reads the title, the notice and the tool.
6. The composer: its viewer strip, Find, locator strip and picture dialog's Draw look and work as before.

## 11. Risks and stop conditions

| Risk | Mitigation |
| --- | --- |
| `PDFView` changes page on swipe before the snap-back, so the page flickers | D-14's snap-back in the host; manual check 1 looks for it |

**Stop and report if:**

- The hidden Escape button does not take Escape from the sheet while the tool is on (D-11 is wrong).
- `PDFView` cannot be held on one page by the snap-back (D-14).
- The composer's viewer looks or works differently after STEP-2.
- The property step's Return takes a Property not in the current list (§ 6 Edges is wrong).
- § 6's frame words and an AC above disagree.
- `EvidenceCardEntryController` no longer has `onValueSheet`, `start(of:)` or `saveRow` as § 4 says.

## 12. Open questions

None — the board settled the size, the page label and the edit tile.

## 13. PR

**Title:** S19-12 — The picture sheet
**Body:** objective in one sentence; what shipped against each US; AC evidence; deviations from the plan; manual check; `Plan: docs/deployment-plan/spike-19/prs/S19-12-picture-sheet.md`.
