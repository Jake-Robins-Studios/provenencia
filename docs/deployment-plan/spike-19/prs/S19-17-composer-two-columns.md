# S19-17 — The composer's two columns

**Status:** Blocked — on board S19-D9
**Spike / slice:** Spike 19 · Slice 4 — The Citation editor
**Map row:** [`../deployment-plan.md`](../deployment-plan.md#pr-map)
**Brief:** [S19-D9](../design/S19-D9-composer-two-columns.md), board not agreed yet
**Board:** the Evidence graph board, https://claude.ai/artifact/VTZV29RdLdoNapYLDiEEZd, page "Citation composer", frames `ce-1a` to `ce-5`. The implementer opens the link. The widths and moved buttons are on its "Changes from today" panel (`ce-5`), copied into §6 macOS when the board is agreed
**Depends on:** S19-28 (landed [#1302](https://github.com/Jake-Robins-Studios/provenencia/pull/1302)), S19-D9
**Blocks:** S19-29
**Branch:** `s19-17-composer-two-columns`
**Version bump:** minor — the metadata sheet becomes a column, the Artifact menu row changes, and every page's scroll memory changes shape ([`docs/versioning.md`](../../../versioning.md)); 0.91.0 → 0.92.0 at the planning base
**Skills to load:** [`add-workspace-place`](../../../../.agents/skills/add-workspace-place/SKILL.md), [`add-workspace-location`](../../../../.agents/skills/add-workspace-location/SKILL.md), [`add-ui-component`](../../../../.agents/skills/add-ui-component/SKILL.md), [`add-localized-string`](../../../../.agents/skills/add-localized-string/SKILL.md), [`add-swift-test`](../../../../.agents/skills/add-swift-test/SKILL.md)
**Rules that bind:** `.cursor/rules/macos-client.mdc`, `.cursor/rules/swift-tests.mdc`
**Context:** [feature §6](../evidence-entry-on-cards.md#6-the-citation-editor); working rules "The Citation editor keeps two columns beside the viewer at every width", "What a place remembers on Back has one shape", "Every move between the cards and the composer is a history entry" (no legacy decode), "The composer's unsaved work goes through the window's one leave check"
**Planned:** 2026-12-17 against `main` @ `199142d`
**Review:** [`S19-17-composer-two-columns.review.md`](S19-17-composer-two-columns.review.md) — fits, after two rounds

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

The Citation composer shows the viewer, then the Citation's fields, then the Citation's metadata board in a column of its own, at every window width. For a saved Citation the board is the Source page's live board: each value saves when confirmed. For a new Citation the board is a draft that Save citation writes with the Citation. The Citation metadata sheet and its Save metadata go. The Metadata column collapses so a researcher on one screen reads the Artifact; it starts collapsed at Regular and open at Wide, and each width keeps the researcher's choice. Back to the composer puts each column at the scroll it was left at, which settles the one shape of what a history entry remembers about scrolling.

**Why now.** Feature §6 and bar 10. S19-16 and S19-28 cleared the composer down to its Citation column and made it a page of the graph; the sheet is the last part of the old composer.

## 2. User stories

**US-1.** As a researcher, I see and edit a Citation's metadata beside its fields and the Artifact, without a sheet.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-1.1 | CIT-7K2QM open at Wide | Viewer, Citation column, Metadata column left to right; the Metadata column shows the board with "2 own · 2 inherited" in its header (CE-1, CE-3, CE-W1) |
| AC-1.2 | In the Metadata column, type "14" in Page and confirm | `setMetadata` writes on the Citation owner at once; the header's count reads "3 own · 2 inherited" before any reload (D-2, D-3) |
| AC-1.3 | Clear Page's value | The clear confirm asks first; Delete clears it (D-6) |
| AC-1.4 | New Citation from the Citations control; type Page "3" and confirm in the column, then Save citation | The column shows the board the Citation will start with; Save citation creates the Citation with Page "3" and goes back to the cards without asking; reopened, the column shows its live board (CE-7, D-4) |
| AC-1.5 | The Citation column | No Edit metadata… line; no sheet opens anywhere (CE-2, CE-11) |
| AC-1.6 | Switch to CIT-4PX7D in the composer | The board shows CIT-4PX7D's rows |

**US-2.** As a researcher on one screen, I hide the metadata to read the Artifact.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-2.1 | First run, Regular pane | The Metadata column is collapsed (CE-4's form); at Wide it is open (CE-5) |
| AC-2.2 | Show at Regular, quit, relaunch, reopen the composer at Regular | Open; Wide keeps its own choice (D-5) |
| AC-2.3 | Type in Page without confirming | Hide is off with "Save or clear the metadata you typed before hiding it."; a resize across 1600 keeps the column open (CE-6, D-7) |
| AC-2.4 | Type in Page without confirming, then Back | The window's "Discard changes?" names "the changes to this citation's metadata"; Keep editing keeps the text; Discard leaves (D-8) |
| AC-2.5 | Type in Page without confirming, then switch Citation and Discard | The new Citation's board shows, with nothing typed |
| AC-2.6 | A new Citation with Page typed and not confirmed; Save citation | Save stops with the board's unconfirmed-input message under the Citation column's fields; nothing is created (D-4) |

**US-3.** As a researcher, Back to the composer keeps where I was in each column.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-3.1 | Scroll the Citation column to 300 and the Metadata column to 120, Done, then Back | Each column at its own y |
| AC-3.2 | Switch Citation in the composer | Both columns at their tops |
| AC-3.3 | Any other page (Person page, Sources list) | Restores its one scroll view as today |
| AC-3.4 | A history file written by 0.91 | Opens; the old entries' scroll positions are dropped once (D-10) |

**US-4.** As a researcher, the composer's Artifact menu reads as the Citations control's (CE-9).

| AC | Given / when | Then |
| --- | --- | --- |
| AC-4.1 | Open the composer's Artifact picker | Each row: thumbnail, title, Cover on the cover, `filename · KIND · size` (none with no file), "4 citations" |

## 3. Scope

| In | Covered by |
| --- | --- |
| Three parts at every width; widths and moved buttons from the board (CE-1, CE-10, CE-W1) | STEP-8, AC-1.1 |
| The Metadata column, live for a saved Citation, a draft for a new one (CE-3, CE-7, CE-8) | STEP-3, STEP-5, STEP-6, AC-1.1–1.4, AC-2.6 |
| One live host and one board leave state for every live board | STEP-2, STEP-3 |
| A Citation board write patches the cached Citation list | STEP-3, AC-1.2 |
| Collapse, first state per width, memory, Hide refused while typed (CE-4, CE-5, CE-6) | STEP-6, AC-2.1–2.3 |
| The sheet, the metadata line and `updateCitation`'s metadata go (CE-2, CE-11) | STEP-5, STEP-7, AC-1.5 |
| The board joins the leave check | STEP-5, AC-2.4, AC-2.5 |
| Scroll offsets keyed by a scroll id; each column remembers its scroll | STEP-1, STEP-8, US-3 |
| The shared Artifact menu row (CE-9) | STEP-8, AC-4.1 |

| Out | Home |
| --- | --- |
| The metadata board's own redesign, and its stale `fieldError` on a leave | [`docs/ideas/metadata-board-redesign.md`](../../../ideas/metadata-board-redesign.md) |
| Go's `UpdateCitationRequest.metadata` and its draft path, which no app caller sends after this PR | not planned (the RPC keeps the field) |
| Auto Transcribe's Cancel and limit | S19-29 |
| Moving `artifactKind*` and `artifactCitationCount` out of `L10n.CitationComposer` | S19-33Q |
| A graph patch for a Citation metadata write, in place of the graph reload | not planned (see Scale) |

## 4. Current state

| Area | Where | Today |
| --- | --- | --- |
| Composer layout | `macos/App/Features/CitationComposer/CitationComposerView.swift` `composeSplit` | Viewer, then `CitationComposerEvidenceColumn` at a fixed 440 pt |
| Citation column | `CitationComposerEvidenceColumn.swift` `labelAndMetadata`, `metadataLine`, `metadataButton`, `metadataCountText` | The metadata line opens the sheet; the column's plain `ScrollView` remembers nothing |
| Composer Artifact row | `CitationComposerEvidenceColumn.swift` `artifactSelect`, `artifactMenuRow`, `artifactThumbnail`, `artifactTitle`, `artifactMeta`, `artifactKindLabel`, `artifactDetail`, `artifactMark`; `CitationComposerModel.swift` line 282 builds `EvidenceGraphArtifacts.linked(…)` for `defaultID` | Its own row builders; the rows derived inline |
| Shared row | `Features/EvidenceGraph/EvidenceGraphArtifactSelect.swift` `EvidenceGraphArtifactSelect`; `EvidenceGraphCitationsControl.swift` `EvidenceGraphArtifactMenuRow` | The row lives in the control's file |
| The sheet | `CitationMetadataSheet.swift`, `CitationMetadataSheetModel.swift` | A `pvFormDialog` over a `MetadataDraftHost`, saved by `updateCitation(metadata:)`, that parameter's only non-nil caller |
| Sheet in the model | `CitationComposerModel.swift` `ComposerPresented.metadata`, `suspendedDialog()`, `restorePresented(_:)`, `returnTo:` | `returnTo` exists only to come back to the sheet |
| Metadata reads | `CitationComposerModel+Metadata.swift` `metadataRows`, `metadataLineError`, `metadataCount`, `canEditMetadata`, `metadataSheet`, `requestEditMetadata`, `refreshDraftMetadata`, `draftMetadataRows` | Rows from the open Citation's entry in the cached Citation list |
| Create | `CitationComposerContext.swift` `createCitationIfNeeded` → `store.createCitationWithObservations` | Sends no metadata; `GenealogyStore`, `GoStore`, `FakeStore` have no parameter, though `CreateCitationWithObservationsRequest.metadata` (field 12) and its handler (`api/ffi/handlers/citations.go`, `parseDraft`) take one |
| Update | `GenealogyStore`/`GoStore`/`FakeStore` `updateCitation(…, metadata:)`; `FakeStore.updateCitationMetadata` | Only the sheet sends metadata |
| Leave check | `CitationComposerModel.swift` `unsavedEntry`; `.pvUnsavedWork(.asked(model.unsavedEntry))` | The fields only |
| Live host | `Features/Sources/SourcePageMetadataHost.swift` `SourcePageMetadataHost` (four writes, `saved(_:)`, `takeCachedRows`); `SourcePageModel` `sync(from:)`, `metadataEntry`, `metadataDialogs` | The only live board; its leave predicate is spelled in `metadataEntry` |
| Cache patch | `Features/Workspace/Session/CatalogMutation.swift` `.wroteSourcePage`; `CatalogQueryPatch.sourcePageWrite()`; `CatalogQueryRegistry.swift` `case .citationsByArtifact` | `.citationsByArtifact` has no write patch |
| Board confirm | `Features/Sources/SourcePageView.swift`, the `pvConfirm` over `model.metadataDialogs.pending`; `MetadataBoardDialogs.swift` `Action.accessibilityIdentifierPrefix` | Built inline; the ids name the Source page |
| Remembered flags | `Features/Workspace/WorkspaceModel.swift` `sidebarCollapsedDefaultsKey`; `Features/EvidenceGraph/EvidenceGraphCitationsModel.swift` `collapsedDefaultsKey` | Two hand-rolled `UserDefaults` bools |
| Scroll memory | `DesignSystem/Components/ScrollMemory/PVScrollMemory.swift` `PVScrollMemory`, `pvRemembersScroll()`, `PVScrollMemoryCoordinator`; `Features/Workspace/WorkspaceRevisit.swift` `scrollOffset`, `note(_:)`; `Features/Workspace/WorkspaceNavigation.swift` `scrollIsNoted`, `noteScrollOffset(_:arrival:)`, `scrollMemory` | One y per page |
| Kit callers | `PVPageColumns.swift`, `PVTable.swift`, `PVNativeListBehavior.swift`, `PromoteView.swift`; `PVScrollRowIntoView.swift` reads `memory?.arrival` | Unchanged in behavior |

**Precedent.** The live board is the Source page's (D-2, D-3); the draft board for a new owner is the Artifact sheet's (`ArtifactSheetModel`: `MetadataDraftHost`, `draftBoardAnnotator`, the draft sent with the create).

## 5. Decisions

| ID | Decision | Why | Rejected |
| --- | --- | --- | --- |
| D-1 | Order and widths: viewer, Citation column, Metadata column; widths and moved buttons are the board's (`ce-5`) | Working rule "two columns beside the viewer"; CE-10 | — |
| D-2 | One live host, `LiveMetadataBoardHost`, in `Features/MetadataBoard/`: the four writes, `saved(_:)` and `takeCachedRows` once, for any owner; a page passes where rows are read and patched, how effects apply, and where failures show. `SourcePageMetadataHost` is replaced by a construction of it (user, 2026-12-17: each value saves) | One write path for every live board | A Citation copy of the Source host |
| D-3 | A Citation board's rows are the cached list's: a new mutation `.wroteCitationBoard(citationId:entries:)` with patch `citationBoardWrite()` on `.citationsByArtifact` writes them into the listed Citation's `metadata`. The patch is `Self(follows: nil)`, as `typeSuggestionCount()`: a list key's ids are graph and Artifact, so it patches every cached list holding the id. The composer reaches it through a new `CitationComposerContext.applyWrite(_ effects:, board: (citationId, entries))`. `citation_boards` still reloads | One copy of the board; the count follows the write | Rows held by the host — the count lags the board |
| D-4 | A new Citation's column is a draft board (`MetadataDraftHost` over `draftMetadataRows`, `draftBoardAnnotator` with parents graph and Artifact); `CitationComposerModel.saveCitation` first stops on the board's `unconfirmedInputMessage` (into `fields.error`, nothing written), then passes the draft host's `draft` down `fields.saveCitation(metadata:)` → `context.ensureCitationID(_:metadata:)` → `createCitationIfNeeded(_:metadata:)` → a new `metadata:` parameter on `createCitationWithObservations`; an update passes nothing. After the create, `saveCitation` calls `syncMetadataBoard()` before `goAfterSave`, so the board is the clean live one and the leave asks nothing (user, 2026-12-17) | The engine already takes it; the Artifact sheet's pattern | A note until the first save |
| D-5 | Collapse is remembered per width class: two `RememberedFlag`s, keys `pv.citationComposer.metadataCollapsed.regular` (default true) and `.wide` (default false). The view records its width class on the model (`metadataWidthClass`, from `\.pvWidthClass`); Hide, Show and the leave check's Show write that class's flag (user, 2026-12-17) | Kept after quitting; the user chose a per-width first state | One flag for both widths |
| D-6 | The clear and mark-unknown confirm is one modifier, `metadataBoardConfirm(_:accessibilityIdentifierPrefix:)`; `Action` gives only the suffix (`delete`, `markUnknown`). The Source page passes `sources.page.metadata`, the composer `citationComposer.metadata` | A second caller | Copying the `pvConfirm` block |
| D-7 | While the board has unconfirmed input (`hasUnconfirmedInput`) or a write in flight, `canHideMetadata` is false and the column shows open whatever its width's flag says (`isMetadataCollapsed(in:)` is false), so a resize across 1600 never unmounts an editor. A new Citation's confirmed draft values do not hold it: they live in the host, not the view (brief CE-6) | A board editor keeps typed text in its view state | Keeping the board mounted while hidden — focus can stay in a hidden field |
| D-8 | `MetadataBoardModel` answers `unsavedState: PVUnsavedState?` and `hasSaveFailure` (the predicates `SourcePageModel.metadataEntry` spells today, unchanged). The composer adds a second asked entry, `metadataUnsavedEntry`: Discard drops the board and `syncMetadataBoard()` builds it again from the cache or the draft rows; Show bumps `metadataShowRequest` and opens the column (D-5). With no board its state is nil; a write in flight is `saving`, so a Citation switch waits | One predicate, three readers; S19-29 changes `unsavedEntry` alone | Folding the board into `unsavedEntry` |
| D-9 | `WorkspaceRevisit` holds `scrollOffsets: [String: Double]` keyed by a scroll id; the kit's containers use `PVScrollMemory.pageID` ("page"); the composer's columns use `CitationComposerView.fieldsScrollID` ("citationComposer.fields") and `metadataScrollID` ("citationComposer.metadata"). A nested container still remembers nothing | Working rule "What a place remembers on Back has one shape" | A second optional y |
| D-10 | The old `scrollOffset` key is not read; a 0.91 entry opens at its top once | Working rule "Every move between the cards and the composer is a history entry": no legacy decode | Decoding it as the page id's y |
| D-11 | `CitationComposerModel.artifactRows` builds `EvidenceGraphArtifacts.linked` once, for `defaultID` and for the picker; the picker is `EvidenceGraphArtifactSelect(rows:, citationCount: model.listedCount(for:), isDisabled: model.isTranscribing, accessibilityIdentifier: "citationComposer.artifactSelect")`; `EvidenceGraphArtifactMenuRow` moves into `EvidenceGraphArtifactSelect.swift` | CE-9; one derivation per model | — |
| D-12 | `ComposerPresented` loses `.metadata` and every `returnTo`: a prompt closes to nothing | The sheet was the only dialog a prompt came back to | — |
| D-13 | `updateCitation` loses its `metadata:` parameter and the `[CatalogMetadataEntry]` element of its return in `GenealogyStore`, `GoStore` (which stops mapping `resp.metadata`) and `FakeStore` (with `updateCitationMetadata`) | Its last sender goes with the sheet | Keeping a second way to save a board |

**Rules this plan bends.** None.

## 6. Design

### Codebase fit

| New *(this PR adds)* | Kind | Closest existing | Why not reuse or extend it |
| --- | --- | --- | --- |
| `LiveMetadataBoardHost` *(new)* `Features/MetadataBoard/LiveMetadataBoardHost.swift`: `init(owner: MetadataOwner, store:, session:, projectDir:, userID:, fields: @escaping () -> [CatalogMetadataField], rows: @escaping () -> [CatalogMetadataEntry], patch: @escaping ([CatalogMetadataEntry], CatalogWriteEffects) -> Void, fail: @escaping (Error) -> String?, showFailure: @escaping (String) -> Void, clearFailure: @escaping () -> Void)`; the body is today's `SourcePageMetadataHost` with `context.` read through these (`entries`' setter is `patch(rows, .empty)`, `didWrite` is `patch(entries, effects)`, `saved` keeps its `CatalogSavedWithoutRow` catch) | type | `SourcePageMetadataHost` | Replaces it; `SourcePageModel` builds one from its context |
| `.wroteCitationBoard(citationId:entries:)`, `CatalogQueryPatch.citationBoardWrite()` *(new)* | mutation, patch | `.wroteSourcePage`, `sourcePageWrite()` | Another key's rows |
| `MetadataBoardModel.unsavedState`, `hasSaveFailure` *(new)* | accessors | `SourcePageModel.metadataEntry` | Moved there |
| `metadataBoardConfirm(_:accessibilityIdentifierPrefix:)` *(new)* `Features/MetadataBoard/MetadataBoardConfirm.swift` | modifier | the inline `pvConfirm` in `SourcePageView` | Extracted |
| `RememberedFlag` *(new)* `Platform/RememberedFlag.swift`: an `@Observable @MainActor final class`, `init(key:default:defaults:)`, a stored `var value: Bool` read once from `defaults` (an absent key reads `default`) and written through on set; a model holds the instance, so views redraw | type | `WorkspaceModel.isSidebarCollapsed`, `EvidenceGraphCitationsModel.isCollapsed` | Both move onto it |
| `CitationComposerMetadataColumn` *(new)* `Features/CitationComposer/CitationComposerMetadataColumn.swift` | view | `SourcePageMetadataView` | Bound to `SourcePageModel`; this column has Hide and a collapsed form |
| `PVScrollMemory.pageID`, `pvRemembersScroll(id:)`; `WorkspaceRevisit.scrollOffsets`, `scrollOffset(_:)`, `note(_:for:)`; `WorkspaceNavigation.notedScrollIDs`, `noteScrollOffset(_:id:arrival:)` | kit, fields | `pvRemembersScroll()`, `scrollOffset`, `scrollIsNoted` | Replace them; the default id keeps every caller |
| `CitationComposerModel`: `metadataHost`, `metadataBoard`, `metadataDialogs`, `metadataShowRequest`, `metadataWidthClass`, `syncMetadataBoard()`, `isMetadataCollapsed(in:)`, `setMetadataCollapsed(_:in:)`, `canHideMetadata`, `metadataUnsavedEntry`, `artifactRows` *(new)*; `metadataLineError` → `metadataColumnError` | model | `SourcePageModel`'s same parts | Composer state, in `CitationComposerModel+Metadata.swift` |
| `createCitationWithObservations(…, metadata:)` | store parameter | `updateCitation(metadata:)` | The engine field exists |
| `L10n.CitationComposer.hideMetadata`, `showMetadata`, `hideMetadataBlocked`, `unsavedMetadata` *(new)* | keys | `L10n.EvidenceGraph.hideCitations`, `L10n.Sources.unsavedMetadata` | Other namespaces' words |

**Builds on.** `MetadataBoardHost`, `MetadataBoardView` (`.form` placement draws Add field), `MetadataDraftHost`, `MetadataBoardDialogs`, `PVSectionHeader`, `PVButton`, `PVErrorText`, `pvShowsOnRequest`, `pvUnsavedWork([_])`, the `citation_boards` read.

**Deletes.** `SourcePageMetadataHost.swift`, `CitationMetadataSheet.swift`, `CitationMetadataSheetModel.swift`; `ComposerPresented.metadata`, `suspendedDialog()`, `restorePresented(_:)`, `returnTo:`; `canEditMetadata`, `metadataSheet`, `requestEditMetadata`; the column's `labelAndMetadata`, `metadataLine`, `metadataButton`, `metadataCountText` and the composer's Artifact row builders (§4); `WorkspaceRevisit.scrollOffset` and its key; `scrollIsNoted`; `updateCitation`'s `metadata:` (D-13); the two hand-rolled defaults pairs; keys `editMetadata`, `metadataNew`, `metadataSheetTitle`, `metadataSheetSubtitle`, `metadataNoLabel`, `saveMetadata`, `metadataInheritsNew`, `artifactKindDetail`, `pageCount`, `imagePixels` with their catalog entries; the tests §8 replaces.

**Next adds.** S19-29 changes `unsavedEntry` alone. An Artifact or graph board made live is one `LiveMetadataBoardHost` construction. A page with a second scroll view names an id. S19-33Q moves the keys the shared row reads.

### Reach

| New path or state | Destination | Checked |
| --- | --- | --- |
| A live write on a Citation owner | the board RPCs (`api/ffi/handlers/metadata.go`) | Go takes a `citation` owner (`metadata_test.go` writes on `m.citation`); a Citation deleted meanwhile fails the write through the host's failure closure |
| A create with a metadata draft | `CreateCitationWithObservations` (`citations.go` `parseDraft`, `applyDraft`) | Handler tests cover it. The Swift reply carries no board; the live board reads the list `reloadListedCitations()` reloads after the create |
| The open Citation leaves the list | `syncMetadataBoard` | No board; `metadataColumnError` shows; the entry's state is nil |
| A Citation switch with typed metadata | the held in-place move (S19-30) | Asks through `metadataUnsavedEntry` (AC-2.5) |

### Scale

At the map's Scale (110 Subjects, about 5 Citations per Artifact) each confirmed value is one `setMetadata`, one list patch (D-3), and the reloads the sheet's Save made once: `citation_boards` and the open graph's rows (`citation_metadata`). The graph is not drawn while the composer shows and the write does not wait on either reload. Manual check step 2 times it.

### Edges

- **Assumptions.** `PVScrollMemoryCoordinator` holds one memory per scroll view, now with its id. `notedScrollIDs` keeps "a y noted in this visit ends the restore" per id (T-2). Ids are unique on a page.
- **Neighbors.** A nested container under a remembering one remembers nothing (T-3); a page with one scroll view is unchanged (T-4).
- **Removed inputs.** A Citation switch builds the board for the new owner (T-6); a reload carrying the board's own rows keeps an open edit, other rows reset it (T-5).
- **Other writers.** The Source page, the Artifact sheet and the graph form move inherited values; `citation_boards` reloads the list and the sync resets the board (T-5).
- **First save.** A new Citation's Save gives the entry a Citation id, a new visit: both columns start at the top. That is AC-3.2's rule, not a defect.
- **Untrusted size.** None — the history file is the app's own.

### Schema

None — no catalog change.

### Go core

None — the board and create RPCs already take a Citation owner and a draft.

### FFI

None — `GoStore` maps the create's existing `metadata` field.

### macOS

| Building block | Component | Home | Notes |
| --- | --- | --- | --- |
| Layout | `HStack`: viewer, Citation column, Metadata column | `CitationComposerView.composeSplit` | Widths from `ce-5` as `CitationComposerView` constants |
| Metadata column | `PVSectionHeader(title: metadataLabel, meta: metadataCount, actions: Hide)`, `ScrollView { MetadataBoardView(placement: .form, accessibilityIdentifierPrefix: "citationComposer.metadata") }` | `CitationComposerMetadataColumn` | Content `.pvRemembersScroll(id: metadataScrollID)`, `.pvShowsOnRequest(metadataShowRequest)`; `metadataColumnError` as `PVErrorText` |
| Hide and Show | The Citations control's pair: `PVButton` `.secondary`, `.md`, icon only, `.chevronForward` / `.chevronBack`, with its VoiceOver hand-off (`toggleCollapsed(focusing:)`, `@AccessibilityFocusState`) | same | An accordion on the board uses `PVDisclosureButton` instead |
| Hide disabled | `.disabled(!model.canHideMetadata)`, `.help(hideMetadataBlocked)` | same | |
| Citation column | less the metadata line | `CitationComposerEvidenceColumn` | `form` content `.pvRemembersScroll(id: fieldsScrollID)` |
| Confirm | `metadataBoardConfirm(model.metadataDialogs, accessibilityIdentifierPrefix: "citationComposer.metadata")` | `CitationComposerView` | |
| Artifact picker | `EvidenceGraphArtifactSelect` | `artifactStepper` | Keeps its `PVSubsectionHeader` and position meta |

The view sets `model.metadataWidthClass` from `\.pvWidthClass` (`.onChange(…, initial: true)`). States: no rows yet shows nothing under the header; a list failure shows its error. The column is `.accessibilityElement(children: .contain)` labelled "Metadata".

### Strings

New: `hideMetadata` = "Hide metadata"; `showMetadata` = "Show metadata"; `hideMetadataBlocked` = "Save or clear the metadata you typed before hiding it."; `unsavedMetadata` = "the changes to this citation's metadata" (all `L10n.CitationComposer`). Reworded: `metadataBoardUnavailable` = "The Citation's metadata can't be shown. Go back to the graph and open the Citation again." Removed: the keys in Deletes. The board's final words win; a change there is copied here.

## 7. Steps

**STEP-1 — Scroll offsets keyed by a scroll id**
Files: `PVScrollMemory.swift`, `WorkspaceRevisit.swift`, `WorkspaceNavigation.swift`, `WorkspaceNavigationTests.swift`, `PVScrollMemoryHostedTests.swift`, `SourcesOutlineHostedTests.swift`, `ConclusionAnchorRestoreTests.swift`. Skill: `add-workspace-location`.
Do: D-9, D-10. `PVScrollMemory.offset: (String) -> Double?`, `note: (String, Double) -> Void`; `PVRemembersScroll` hands its id to the coordinator. `WorkspaceRevisit(scrollOffsets:)` drops entries that are not finite or are negative; a missing or unreadable `scrollOffsets` decodes as `[:]`. `noteScrollOffset(_:id:arrival:)` and `scrollOffset(_:)` default `id` to `PVScrollMemory.pageID`, so their callers keep compiling; existing reads of the property become `scrollOffset()`, and `WorkspaceRevisit(scrollOffset: 5)` in `WorkspaceNavigationTests` (lines 790, 878) becomes `WorkspaceRevisit(scrollOffsets: [PVScrollMemory.pageID: 5])`. `PVScrollMemoryHostedTests.Memory` keys its offsets, notes and `done` by id, keeping `offset` and `noted` as the page id's for its existing tests.
Check: `scripts/test.sh swift -only-testing:ProvenenciaTests/WorkspaceNavigationTests -only-testing:ProvenenciaTests/PVScrollMemoryHostedTests -only-testing:ProvenenciaTests/ConclusionAnchorRestoreTests` passes with T-1 to T-4.

**STEP-2 — Shared board pieces**
Files: `LiveMetadataBoardHost.swift` *(new)*, `SourcePageMetadataHost.swift` (deleted), `SourcePageModel.swift`, `MetadataBoardModel.swift`, `MetadataBoardDialogs.swift`, `MetadataBoardConfirm.swift` *(new)*, `SourcePageView.swift`, `RememberedFlag.swift` *(new)*, `WorkspaceModel.swift`, `EvidenceGraphCitationsModel.swift`. Skill: `add-ui-component`.
Do: D-2, D-6, D-8's accessors, `RememberedFlag` for the two existing flags (their keys unchanged). The Source page reads the new pieces.
Check: `scripts/test.sh swift -only-testing:ProvenenciaTests/SourcePageModelTests -only-testing:ProvenenciaTests/EvidenceGraphCitationsTests` passes; T-12 passes.

**STEP-3 — The Citation board in the cache**
Files: `CatalogMutation.swift`, `CatalogQueryPatch.swift`, `CatalogQueryRegistry.swift`, `WorkspaceSessionTests.swift`. Skill: `add-workspace-place` (Refresh).
Do: D-3; register the patch on `.citationsByArtifact`; list `.wroteCitationBoard` with the patch-only mutations; add the context's `applyWrite(_:board:)`. Files add `CitationComposerContext.swift`.
Check: T-13 passes.

**STEP-4 — Create carries metadata; update loses it**
Files: `GenealogyStore.swift`, `GoStore.swift`, `FakeStore.swift`, `CitationComposerContext.swift`, `CitationFieldsDraft.swift`.
Do: the create parameter (`metadata: CatalogMetadataDraft?`, nil sends nothing) and D-4's path down to it. `FakeStore` records it as `createCitationMetadata` and applies the draft to `metadataByOwner` for the new id; its internal caller (line 2635) passes nil.
Check: `scripts/test.sh swift -only-testing:ProvenenciaTests/CitationComposerModelTests` passes (it compiles both targets).

**STEP-5 — The board in the composer model**
Files: `CitationComposerModel.swift`, `CitationComposerModel+Metadata.swift`, `CitationComposerEvidenceColumn.swift` (the rename's call site), `CitationComposerModelTests.swift`, `L10n.swift`, `Localizable.xcstrings`.
Do: `unsavedMetadata` (skill `add-localized-string`); D-2's Citation construction (rows and patch through D-3, effects through `context.applyWrite`, failures into `metadataColumnError`), D-4, D-8, D-11's `artifactRows`. `syncMetadataBoard()` runs on every change of the open Citation and of its listed rows. The sheet still builds until STEP-7.
Check: T-5 to T-9 pass, T-7's Show case after STEP-6.

**STEP-6 — Collapse memory**
Files: `CitationComposerModel+Metadata.swift`, `CitationComposerModel.swift` (`defaults: UserDefaults = .standard` init parameter), `CitationComposerModelTests.swift`.
Do: D-5, D-7.
Check: T-7, T-10, T-11 pass.

**STEP-7 — The sheet goes**
Files: `CitationMetadataSheet.swift`, `CitationMetadataSheetModel.swift` (deleted), `CitationComposerModel.swift`, `CitationComposerModel+Metadata.swift`, `CitationComposerView.swift`, `CitationComposerEvidenceColumn.swift`, `CitationFieldsDraft.swift`, `GenealogyStore.swift`, `GoStore.swift`, `FakeStore.swift`, `CitationComposerModelTests.swift`.
Do: D-12; D-13; remove `.citationMetadataSheet`, `canEditMetadata`, `metadataSheet`, `requestEditMetadata`, and the column's `labelAndMetadata`, `metadataLine`, `metadataButton`, `metadataCountText`; delete the tests §8 names.
Check: `rg -n "CitationMetadataSheet|returnTo|suspendedDialog|requestEditMetadata" macos/` finds nothing; `scripts/lint.sh` passes.

**STEP-8 — The three parts and the Artifact row**
Files: `CitationComposerView.swift`, `CitationComposerEvidenceColumn.swift`, `CitationComposerMetadataColumn.swift` *(new)*, `EvidenceGraphArtifactSelect.swift`, `EvidenceGraphCitationsControl.swift`. Skill: `add-ui-component`.
Do: `hideMetadata`, `showMetadata`, `hideMetadataBlocked`, the reworded `metadataBoardUnavailable`; the macOS table; CE-1 to CE-10, CE-W1 as drawn; D-11; `.pvUnsavedWork([.asked(model.unsavedEntry), .asked(model.metadataUnsavedEntry)])`.
Check: the app at a 1102 pt and a 2296 pt pane matches `ce-1a` to `ce-4`.

**STEP-9 — Strings left behind**
Files: `L10n.swift`, `Localizable.xcstrings`. Skill: `add-localized-string`.
Do: remove the keys §6 Deletes names (STEP-5 and STEP-8 added the new ones).
Check: `scripts/test.sh swift -only-testing:ProvenenciaTests/L10nResolutionTests` passes.

**STEP-10 — Docs and version**
Files: `docs/source-layer-data-model.md` ("Boards"), `.agents/skills/add-workspace-place/SKILL.md` (the "Metadata values" line), `.agents/skills/add-workspace-location/SKILL.md` (the `scrollOffset` row and Step 5), `docs/macos-client-patterns.md` (`revisit.scrollOffset`, the `.wroteSourcePage` list of patch-only mutations), `macos/App/DesignSystem/README.md` (ScrollMemory: one scroll view per id), `docs/ideas/source-page-followups.md` line 27 (three sheet models), `docs/deployment-plan/spike-19/evidence-entry-on-cards.md` §6, `docs/deployment-plan/spike-19/deployment-plan.md` (the working rule names `scrollOffsets`), `VERSION`, `core/version.go`, `MARKETING_VERSION` (three lines in `macos/Provenencia.xcodeproj/project.pbxproj`), `docs/deployment-plan/spike-19/completed.md`, this plan, `design/README.md`, the brief → `design/archive/`.
Do: per the Definition of done.
Check: `python3 scripts/check-plan-docs.py docs/deployment-plan/spike-19/prs/S19-17-composer-two-columns.md` reports no errors.

Commits: one per behavior. The subject is one full imperative sentence that says what changed for the researcher, ending in a period, like the rest of `git log`.

## 8. Tests

| ID | Layer | File · test | Case: input → expected | Covers |
| --- | --- | --- | --- | --- |
| T-1 | Swift | `WorkspaceNavigationTests` `scrollOffsetsRoundTripAndDecodeLeniently` *(replaces `scrollOffsetRoundTripsAndDecodesLeniently`)* | `["page": 1800.5, "citationComposer.metadata": 40]` round-trips under `scrollOffsets`; `-1` and NaN dropped; `{"scrollOffset": 4}` → `[:]`; an unreadable `scrollOffsets` → `[:]`, location kept | D-9, D-10, AC-3.4 |
| T-2 | Swift | `WorkspaceNavigationTests` `twoScrollViewsKeepTheirOwnY` *(new)* | Note 300 under the fields id, 120 under the metadata id, go elsewhere, Back → each id's y; noting the fields id leaves the metadata id's restore offset non-nil | AC-3.1 |
| T-3 | Swift | `PVScrollMemoryHostedTests` `siblingScrollViewsRestoreTheirOwnY` *(new)* | Sibling `ScrollView`s "a" and "b" at 200 and 80 → each restores; scrolling "b" notes under "b" only; a container inside "a" notes nothing | D-9 |
| T-4 | Swift | the existing tests in `WorkspaceNavigationTests`, `PVScrollMemoryHostedTests`, `SourcesOutlineHostedTests`, `ConclusionAnchorRestoreTests`, through `scrollOffset()` | Unchanged results | AC-3.3 |
| T-5 | Swift | `CitationComposerModelTests` `metadataColumnSavesEachValue` *(replaces `metadataSheetSavesOnItsOwn`)* | Open cit-1; `metadataBoard.add(fieldID: page, valueText: "3")` → one `setMetadataCalls` on the cit-1 owner; `metadataCount` reads the written rows before any reload; a reload with the written rows keeps an edit begun since, one with another row resets it; `moveSaved(from:to:)` shows the new order before its reply | AC-1.2, D-2, D-3 |
| T-6 | Swift | `metadataBoardFollowsTheOpenCitation` *(new)* | Switch cit-1 → cit-2 → the host's owner is cit-2; a new Citation → a draft board over the inherited rows; `add` Page "3", `saveCitation()` → `createCitationMetadata` holds Page "3", the board is live on the new id, `metadataUnsavedEntry.state() == nil` and the go to the cards is not held | AC-1.4, AC-1.6, D-4 |
| T-7 | Swift | `metadataBoardJoinsTheLeaveCheck` *(replaces `metadataSheetUnconfirmedInput`)* | `setTyped(true, fieldID: page)` → `metadataUnsavedEntry.state() == .dirty`; `discard()` → a fresh board, not dirty; `show()` on a collapsed Regular column → `isMetadataCollapsed(in: .regular) == false`, `metadataShowRequest` moved; the open Citation gone from the list → `state() == nil` | AC-2.4, AC-2.5, D-8 |
| T-8 | Swift | `newCitationStopsOnUnconfirmedMetadata` *(new)* | A new Citation, `setTyped(true)`, `saveCitation()` → no create call; `fields.error == metadataBoard.unconfirmedInputMessage` | AC-2.6 |
| T-9 | Swift | `metadataColumnListFailure`, `metadataColumnFailure` *(renamed from `metadataLine…`)* | Unchanged cases, on `metadataColumnError` | D-4 |
| T-10 | Swift | `metadataCollapsePerWidth` *(new)* | Fresh `UserDefaults(suiteName:)` → Regular collapsed, Wide open; `setMetadataCollapsed(false, in: .regular)` → a new model on those defaults reads Regular open; the `.wide` key stays absent | AC-2.1, AC-2.2, D-5 |
| T-11 | Swift | `hideWaitsForTypedMetadata` *(new)* | Regular collapsed; `setTyped(true)` → `canHideMetadata == false`, `isMetadataCollapsed(in: .regular) == false`; cleared → true and collapsed; a new Citation with Page "3" confirmed in the draft → `canHideMetadata == true` | AC-2.3, D-7 |
| T-12 | Swift | `RememberedFlagTests` *(new)* `absentKeyReadsTheDefault` | Absent → default; set false on a default-true flag → false on a new flag over the same defaults; `withObservationTracking` on `value` fires on set | D-5 |
| T-13 | Swift | `WorkspaceSessionTests` `citationBoardWritePatchesTheList` *(new)* | A cached list with cit-1 and cit-2; `.wroteCitationBoard(citationId: "cit-1", entries:)` → cit-1's `metadata` replaced, cit-2's untouched, no reload; an unknown id changes nothing | D-3 |

`citationMetadataSheetReReadsRequirementsWithTheDraft`, `metadataSheetTracksChange` and `newCitationMetadataLine` are deleted with what they test. Must stay green: everything `scripts/gate.sh` runs; most likely to break: `WorkspaceNavigationTests`, `PVScrollMemoryHostedTests`, `CitationComposerModelTests`, `SourcePageModelTests`, `L10nResolutionTests`.

## 9. Definition of done

```
- [ ] Every AC in §2 is true: test name or manual check line for each
- [ ] Every T-# in §8 exists and passes
- [ ] scripts/lint.sh prints lint: PASS before the implementer reports; the orchestrator's gate.sh --no-perf run, beside review, prints gate: PASS (no perf) (gofmt, go vet, go test, go-verify, Xcode tests with no Swift warning, catalog and plan-doc checks); the orchestrator's one full run on the head merged with main prints gate: PASS (perf.sh runs `go-perf` and `swift-perf` by what the branch changes (`scripts/perf.sh --help`))
- [ ] No Out line was implemented; no code outside §4 / §6 was refactored
- [ ] New user-facing copy is in L10n + Localizable.xcstrings; no stale strings left
- [ ] Sweep: each renamed or deleted name `rg`'d by its old, qualified name across `.agents/`, `.cursor/rules/`, `docs/*.md` and `L10n.swift` with no hit left (`CitationMetadataSheet`, `SourcePageMetadataHost`, `revisit.scrollOffset`, `scrollIsNoted`, `requestEditMetadata`, `metadataLineError`, `Edit metadata…`); `scripts/check-guidance-names.py` passes (lint.sh runs it)
- [ ] Every row of **Rules this plan bends** has the user's answer, and its rule is updated
- [ ] UI matches the brief inventory; no new kit primitive unless the brief marks it New
- [ ] Version bump as the header says (VERSION, core/version.go, MARKETING_VERSION together) — or none
- [ ] This plan: Status → Landed in #N (date); a Landed note lists every difference from the plan
- [ ] deployment-plan.md: map row status; completed.md: one short paragraph of what shipped
- [ ] Brief moved to spike-19/design/archive/ and spike-19/design/README.md updated (if gated)
- [ ] Domain doc updated if a rule in docs/*.md changed: source-layer-data-model.md "Boards", macos-client-patterns.md, DesignSystem/README.md ScrollMemory
- [ ] PR description: what shipped, AC evidence, deviations, manual check
```

## 10. Manual check

On the dogfood Source (110 Subjects), its Default graph, an Artifact with two Citations.

1. Pane 1102 pt, first run (delete the two `pv.citationComposer.metadataCollapsed` defaults): Edit a Citation. Viewer, Citation column, collapsed Metadata as `ce-1a`; no Edit metadata… line and no sheet (AC-1.5). Show: `ce-1b`. Widen past 1600: open, as `ce-1c` (AC-1.1).
2. Type Page "14", confirm; Column "3", confirm; three more values. Each saves at once, the count follows at once, and the next row is usable at once. Note how long each save took.
3. Clear Page: the confirm asks (AC-1.3). Type in Column without confirming: Hide is off with its help; narrow below 1600 and the column stays open. Back: "Discard changes?" names the metadata; Keep editing keeps the text.
4. New Citation from the Citations control: the draft board, as `ce-2`. Type Page "3", confirm, Save citation: the Citation has Page "3" and its board is live.
5. Scroll both columns, Done, Back: each column where it was. Switch Citation: both at the top (AC-3.2). Quit and relaunch: each width's Metadata state is kept.
6. Open the Artifact picker: rows as `ce-4`, as the Citations control's (AC-4.1).
7. The Source page's Metadata clear confirm still asks.

## 11. Risks and stop conditions

| Risk | Mitigation |
| --- | --- |
| Each confirmed value reloads the 110-Subject graph | The graph is not drawn while the composer shows; manual check step 2 measures it |
| The Source page's board changes host | STEP-2 runs `SourcePageModelTests`; manual check step 7 |

**Stop and report if:**

- The agreed board chooses a collapsed form that needs a kit primitive or a second board drawing.
- `LiveMetadataBoardHost` cannot serve the Source page without a branch on the owner's level.
- A confirmed value in step 2 of the manual check holds the board (its next row not usable) for more than a second.
- A page other than the composer loses its scroll restore with STEP-1 (T-4 fails for a reason other than the accessor's name).
- A create with a metadata draft returns `sourcemetadata.invalid` for a board the draft read offered.

## 12. Open questions

None.

## 13. PR

**Title:** S19-17 — The composer's two columns
**Body:** objective in one sentence; what shipped against each US; AC evidence; deviations from the plan; manual check; `Plan: docs/deployment-plan/spike-19/prs/S19-17-composer-two-columns.md`.
