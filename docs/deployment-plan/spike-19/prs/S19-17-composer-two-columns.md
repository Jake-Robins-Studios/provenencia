# S19-17 — The composer's two columns

**Status:** Landed in #1307 (2026-12-17)
**Spike / slice:** Spike 19 · Slice 4 — The Citation editor
**Map row:** [`../deployment-plan.md`](../deployment-plan.md#pr-map)
**Brief:** [S19-D9](../design/archive/S19-D9-composer-two-columns.md), board agreed 2026-12-17
**Board:** the Evidence graph board, https://claude.ai/artifact/VTZV29RdLdoNapYLDiEEZd, page "Citation composer", frames `ce-1a`, `ce-1b`, `ce-1c`, `ce-1d`, `ce-2`, `ce-3b`, `ce-4`, its "Changes from today" (`ce-5`) and "Notes for the implementer" (`ce-6`). The implementer opens the link; §6 macOS copies what the code needs. The board wins over the brief
**Depends on:** S19-28 (landed [#1302](https://github.com/Jake-Robins-Studios/provenencia/pull/1302)), S19-D9 (agreed)
**Blocks:** S19-29
**Branch:** `s19-17-composer-two-columns`
**Version bump:** minor — a Citation's metadata moves from a sheet into a column, the Artifact menu row changes, and every page's scroll memory changes shape ([`docs/versioning.md`](../../../versioning.md)); 0.91.0 → 0.92.0 at the planning base
**Skills to load:** [`add-workspace-place`](../../../../.agents/skills/add-workspace-place/SKILL.md), [`add-workspace-location`](../../../../.agents/skills/add-workspace-location/SKILL.md), [`add-ui-component`](../../../../.agents/skills/add-ui-component/SKILL.md), [`add-localized-string`](../../../../.agents/skills/add-localized-string/SKILL.md), [`add-swift-test`](../../../../.agents/skills/add-swift-test/SKILL.md)
**Rules that bind:** `.cursor/rules/macos-client.mdc`, `.cursor/rules/swift-tests.mdc`
**Context:** [feature §6](../evidence-entry-on-cards.md#6-the-citation-editor); working rules "The Citation editor keeps two columns beside the viewer at every width", "What a place remembers on Back has one shape", "Every move between the cards and the composer is a history entry" (no legacy decode), "The composer's unsaved work goes through the window's one leave check"
**Planned:** 2026-12-17 against `main` @ `199142d`
**Review:** [`S19-17-composer-two-columns.review.md`](S19-17-composer-two-columns.review.md) — fits after two rounds; board changes listed, not re-reviewed
**Landed:** `main` was 0.92.2, so the bump is 0.92.2 to 0.93.0. Differences from the plan: (1) A board write that no row can show (a failed reorder or a refused Citation) appears as `metadataColumnError` above the board, which stays; only a list that cannot be read replaces it. (2) The new Citation's draft board counts "own · inherited" from its rows like a saved one, so `metadataInheritsNew` is gone with no replacement. (3) `LiveMetadataBoardHost.owner` is internal, so T-6 reads it. (4) `WorkspaceModel.isSidebarCollapsed` and `EvidenceGraphCitationsModel.isCollapsed` keep their names as read-only values over a `RememberedFlag`; `EvidenceGraphCitationsModel.collapsedDefaultsKey` is gone. (5) `RememberedFlag.value` is observed through `access`/`withMutation`, since `@Observable` cannot carry a `didSet` write-through. (6) `L10nPluralTests` lost its `pageCount` lines with the key. (7) `artifactKindPDF`, `artifactKindImage` and `artifactKindUnknown` stay in `L10n.CitationComposer`; `EvidenceGraphArtifacts` reads them for the Artifact switcher's rows. (8) The fake's create goes through `script.enter`; T-6 reads the draft from `script.calls`; the fake applies no draft, since the Go handler tests pin the merge. (9) STEP-8's check (the app at a 1102 pt and a 2296 pt pane against `ce-1a` to `ce-4`) is the manual check below; no one drove the screen. (10) After the user's first look: the rail is 44 pt and draws only inside it, as the board's (chevron, title in body medium, count in mono, left line only, dot at the top-right); the Metadata panel slides from the slot's right edge to 44 pt while the Citation panel stays; each panel has a left line and a line under its header, with the board's paddings; and at Wide each panel is 460 pt rather than 400 (a user call after the board, user, 2026-12-17; `CitationComposerView.widePanelWidth`), so D-1's 400 pt holds at Regular only.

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

The Citation composer shows the viewer, then two panels: the Citation's fields and its metadata board. At Wide both are open; at Regular one is open and the other a rail that swaps them, losing nothing. For a saved Citation the board is the Source page's live board: each value saves when confirmed. For a new Citation the board is a draft that Save citation writes with the Citation. The sheet that held a Citation's metadata, with its Save metadata, goes, and Done becomes Return to graph at the foot of the right-most open panel. Back to the composer puts each panel at the scroll it was left at, which settles the one shape of what a history entry remembers about scrolling.

**Why now.** Feature §6 and bar 10; the sheet is the last part of the old composer.

## 2. User stories

**US-1.** As a researcher, I see and edit a Citation's metadata beside its fields and the Artifact, without a sheet.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-1.1 | CIT-7K2QM open at Wide | Viewer, Citation panel, Metadata panel left to right, no rails; the Metadata panel shows the board with "2 own · 1 inherited" in its header (`ce-1c`) |
| AC-1.2 | In the Metadata column, type "14" in Page and confirm | `setMetadata` writes on the Citation owner at once; the header's count reads "3 own · 1 inherited" before any reload (D-2, D-3) |
| AC-1.3 | Clear Page's value | The clear confirm asks first; Delete clears it (D-6) |
| AC-1.4 | New Citation from the Citations control; type Page "3" and confirm in the Metadata panel, then Save citation | The panel shows the board the Citation will start with; Save citation creates the Citation with Page "3" and goes back to the cards without asking; reopened, the column shows its live board (`ce-2`, D-4) |
| AC-1.5 | The Citation panel | No Edit metadata… line and no Done in its header; no sheet opens anywhere; Return to graph, primary, sits in a pinned bar at the foot of the right-most open panel and goes to the cards (`ce-5`) |
| AC-1.6 | Switch to CIT-4PX7D in the composer | The board shows CIT-4PX7D's rows |

**US-2.** As a researcher on one screen, I switch between the Citation and its metadata without losing my place.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-2.1 | First run, Regular pane | Citation panel open; Metadata is a rail at the right edge reading "Metadata · 2 own · 1 inherited" (`ce-1a`) |
| AC-2.2 | Click the Metadata rail | Metadata opens; Citation becomes a rail, "Citation · 2 citations"; the viewer keeps its width (`ce-1b`, D-7) |
| AC-2.3 | Type "14" in Page without confirming, click the Citation rail, then the Metadata rail | The closed Metadata rail shows a warning dot, VoiceOver adds "unsaved changes"; reopened, "14", the row, scroll and focus are as left (`ce-1d`, D-7) |
| AC-2.4 | Type in Page without confirming, then Back | "Discard changes?" names "the changes to this citation's metadata"; Keep editing keeps the text (D-8) |
| AC-2.5 | Type in Page without confirming, then switch Citation and Discard | The new Citation's board shows, with nothing typed |
| AC-2.6 | A new Citation with Page typed and not confirmed; Save citation | Save stops with the board's unconfirmed-input message under the Citation panel's fields; nothing is created (D-4) |
| AC-2.7 | Metadata open at Regular, quit, relaunch, open the composer at Regular | Metadata is the open panel (D-5) |
| AC-2.8 | Reduce Motion on, click a rail | The panels swap with no slide; with it off they slide in about a quarter second (`ce-5`, `ce-6`) |

**US-3.** As a researcher, Back to the composer keeps where I was in each column.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-3.1 | At Wide, scroll the Citation panel to 300 and the Metadata panel to 120, Return to graph, then Back | Each column at its own y |
| AC-3.2 | Switch Citation in the composer | Both panels at their tops |
| AC-3.3 | Any other page (Person page, Sources list) | Restores its one scroll view as today |
| AC-3.4 | A history file written by 0.91 | Opens; the old entries' scroll positions are dropped once (D-10) |

**US-4.** As a researcher, the composer's Artifact menu reads as the Citations control's (`ce-4`).

| AC | Given / when | Then |
| --- | --- | --- |
| AC-4.1 | Open the composer's Artifact picker | Each row: thumbnail, title, Cover on the cover, `filename · KIND · size` (none with no file), "4 citations" |

## 3. Scope

| In | Covered by |
| --- | --- |
| Three parts at every width; widths and the moved Return to graph from the board (`ce-1a`–`ce-1c`, `ce-5`) | STEP-8, AC-1.1, AC-1.5 |
| The Metadata panel, live for a saved Citation, a draft for a new one (`ce-1b`, `ce-2`, `ce-3b`; rows and row errors as the kit's Metadata board draws them for the Source page) | STEP-3, STEP-5, STEP-6, AC-1.1–1.4, AC-2.6 |
| One live host and one board leave state for every live board | STEP-2, STEP-3 |
| A Citation board write patches the cached Citation list | STEP-3, AC-1.2 |
| The Regular accordion: one panel open, the other a rail with its count and unsaved dot, the swap's motion, the open panel remembered (`ce-1a`, `ce-1b`, `ce-1d`, `ce-5`, `ce-6`) | STEP-6, STEP-8, AC-2.1–2.3, AC-2.7, AC-2.8 |
| The sheet, the metadata line and `updateCitation`'s metadata go (`ce-5`) | STEP-5, STEP-7, AC-1.5 |
| The board joins the leave check | STEP-5, AC-2.4, AC-2.5 |
| Scroll offsets keyed by a scroll id; each column remembers its scroll | STEP-1, STEP-8, US-3 |
| The shared Artifact menu row (`ce-4`) | STEP-8, AC-4.1 |

| Out | Home |
| --- | --- |
| The metadata board's own redesign, and its stale `fieldError` on a leave | [`docs/ideas/metadata-board-redesign.md`](../../../ideas/metadata-board-redesign.md) |
| Go's `UpdateCitationRequest.metadata` and its draft path, which no app caller sends after this PR | not planned (the RPC keeps the field) |
| Auto Transcribe's Cancel and limit | S19-29 |
| The Citation menu's rows ("p. 12", observation counts), drawn as today | — (unchanged) |
| Moving `artifactKind*` and `artifactCitationCount` out of `L10n.CitationComposer` | S19-33Q |
| A graph patch for a Citation metadata write, in place of the graph reload | not planned (see Scale) |

## 4. Current state

| Area | Where | Today |
| --- | --- | --- |
| Composer layout | `macos/App/Features/CitationComposer/CitationComposerView.swift` `composeSplit` | Viewer, then `CitationComposerEvidenceColumn` at a fixed 440 pt; Done (`L10n.CitationComposer.done`, id `citationComposer.done`) in the column's `PVSectionHeader` |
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

## 5. Decisions

| ID | Decision | Why | Rejected |
| --- | --- | --- | --- |
| D-1 | Order and widths: viewer, Citation panel, Metadata panel; each panel 400 pt, a rail 44 pt, as `CitationComposerView` constants (`panelWidth`, `railWidth`); the viewer takes the rest. `ce-6` calls the numbers the board's, not requirements: keep them unless the layout refuses | Working rule "two columns beside the viewer" ("an accordion if the board says so") | — |
| D-2 | One live host for any owner, `LiveMetadataBoardHost` (§6); `SourcePageMetadataHost` becomes a construction of it (user, 2026-12-17: each value saves) | One write path for every live board | A Citation copy of the Source host |
| D-3 | A Citation board's rows are the cached list's: a new mutation `.wroteCitationBoard(citationId:entries:)` with patch `citationBoardWrite()` on `.citationsByArtifact` writes them into the listed Citation's `metadata`. The patch is `Self(follows: nil)`, as `typeSuggestionCount()`, patching every cached list holding the id; the composer reaches it through a new `CitationComposerContext.applyWrite(_:board:)`. `citation_boards` still reloads | One copy of the board; the count follows the write | Rows held by the host — the count lags the board |
| D-4 | A new Citation's panel is a draft board (`MetadataDraftHost` over `draftMetadataRows`, `draftBoardAnnotator` with parents graph and Artifact). `saveCitation` stops on its `unconfirmedInputMessage` (into `fields.error`), else passes its `draft` down `fields.saveCitation(metadata:)` → `context.ensureCitationID(_:metadata:)` → `createCitationIfNeeded(_:metadata:)` → `createCitationWithObservations(metadata:)`; then `syncMetadataBoard()` before `goAfterSave`, so the leave asks nothing (user, 2026-12-17) | The engine already takes it; `ArtifactSheetModel`'s pattern | A note until the first save |
| D-5 | Regular remembers which panel is open: one `RememberedFlag`, key `pv.citationComposer.regularShowsMetadata`, default false (Citation to start). Wide has no state: both open. `openPanel(.metadata / .citation)` writes the flag; the leave check's Show opens Metadata through it (user, 2026-12-17: kept after quitting, collapsed at Regular) | The board's one choice is Regular's open panel | Per-width flags: Wide has nothing to choose |
| D-6 | The clear and mark-unknown confirm is one modifier, `metadataBoardConfirm(_:accessibilityIdentifierPrefix:)`; `Action` gives only the suffix (`delete`, `markUnknown`). The Source page passes `sources.page.metadata`, the composer `citationComposer.metadata` | A second caller | Copying the `pvConfirm` block |
| D-7 | At Regular both panels stay mounted in one fixed slot (`panelWidth + railWidth`): the open panel lies over the closed one, which is `.allowsHitTesting(false)` and `.accessibilityHidden(true)` under its rail, so typed text, an open row and scroll survive and the viewer never resizes. Focus: each panel's last focus is kept and put back when it opens (`formFocus`; for the board, a new `MetadataBoardView(isActive:)`, default true, that saves and clears its private `focus` when false). The swap is `withAnimation(reduceMotion ? nil : .easeOut(duration: 0.26))`, none on first appearance or at Wide | `ce-6`: "swapping panels never discards anything" | Unmounting the closed panel — loses the board's typed text |
| D-8 | `MetadataBoardModel` answers `unsavedState: PVUnsavedState?` and `hasSaveFailure` (`SourcePageModel.metadataEntry`'s predicates, moved). The composer adds a second asked entry, `metadataUnsavedEntry`: Discard rebuilds the board with `syncMetadataBoard()`; Show opens the Metadata panel at Regular (D-5) and bumps `metadataShowRequest`. With no board its state is nil; a write in flight is `saving`, so a Citation switch waits | One predicate, three readers; S19-29 changes `unsavedEntry` alone | Folding the board into `unsavedEntry` |
| D-9 | `WorkspaceRevisit` holds `scrollOffsets: [String: Double]` keyed by a scroll id; the kit's containers use `PVScrollMemory.pageID` ("page"); the composer's columns use `CitationComposerView.fieldsScrollID` ("citationComposer.fields") and `metadataScrollID` ("citationComposer.metadata"). A nested container still remembers nothing | Working rule "What a place remembers on Back has one shape" | A second optional y |
| D-10 | The old `scrollOffset` key is not read; a 0.91 entry opens at its top once | Working rule: no legacy decode | Decoding it |
| D-11 | `CitationComposerModel.artifactRows` builds `EvidenceGraphArtifacts.linked` once, for `defaultID` and for the picker; the picker is `EvidenceGraphArtifactSelect(rows:, citationCount: model.listedCount(for:), isDisabled: model.isTranscribing, accessibilityIdentifier: "citationComposer.artifactSelect")`; `EvidenceGraphArtifactMenuRow` moves into `EvidenceGraphArtifactSelect.swift` | CE-9; one derivation per model | — |
| D-12 | `ComposerPresented` loses `.metadata` and every `returnTo`: a prompt closes to nothing | The sheet was the only dialog a prompt came back to | — |
| D-14 | Each rail is a button: its panel's title and meta joined ("Metadata · 2 own · 1 inherited", "Citation · 2 citations" from `citationsMeta`), a warning dot (`PVColor` warning) when the closed panel holds unconfirmed typing — `metadataRailShowsDot` is the board's `hasUnconfirmedInput`, `citationRailShowsDot` is `fields.isDirty` — and VoiceOver adds "unsaved changes". Done becomes `returnToGraph` ("Return to graph", id `citationComposer.returnToGraph`), primary, small, in a pinned bar under the right-most open panel | `ce-1a`, `ce-1d`, `ce-5` | — |
| D-13 | `updateCitation` loses its `metadata:` parameter and the `[CatalogMetadataEntry]` element of its return in `GenealogyStore`, `GoStore` (which stops mapping `resp.metadata`) and `FakeStore` (with `updateCitationMetadata`) | Its last sender goes with the sheet | Keeping a second way to save a board |

**Rules this plan bends.** None.

## 6. Design

### Codebase fit

| New *(this PR adds)* | Kind | Closest existing | Why not reuse or extend it |
| --- | --- | --- | --- |
| `LiveMetadataBoardHost` *(new)* `Features/MetadataBoard/LiveMetadataBoardHost.swift`: `init(owner:store:session:projectDir:userID:fields:rows:patch:fail:showFailure:clearFailure:)`, the last six closures over what `SourcePageMetadataHost` reads from `context`; its body is that host's (`entries`' setter is `patch(rows, .empty)`, `didWrite` is `patch(entries, effects)`) | type | `SourcePageMetadataHost` | Replaces it; `SourcePageModel` builds one from its context |
| `.wroteCitationBoard(citationId:entries:)`, `CatalogQueryPatch.citationBoardWrite()` *(new)* | mutation, patch | `.wroteSourcePage`, `sourcePageWrite()` | Another key's rows |
| `MetadataBoardModel.unsavedState`, `hasSaveFailure` *(new)* | accessors | `SourcePageModel.metadataEntry` | Moved there |
| `metadataBoardConfirm(_:accessibilityIdentifierPrefix:)` *(new)* `Features/MetadataBoard/MetadataBoardConfirm.swift` | modifier | the inline `pvConfirm` in `SourcePageView` | Extracted |
| `RememberedFlag` *(new)* `Platform/RememberedFlag.swift`: `@Observable` class, `init(key:default:defaults:)`, a stored `value` read once (absent → `default`) and written through | type | `WorkspaceModel.isSidebarCollapsed`, `EvidenceGraphCitationsModel.isCollapsed` | Both move onto it |
| `CitationComposerMetadataPanel` *(new)* `Features/CitationComposer/CitationComposerMetadataPanel.swift` | view | `SourcePageMetadataView` | Bound to `SourcePageModel` |
| `CitationComposerPanelRail` *(new)* `Features/CitationComposer/CitationComposerPanelRail.swift`: `init(title:, meta:, showsDot:, action:)` | view (snowflake) | the Citations control's collapsed strip | Two callers in one page; a kit primitive waits for a third |
| `PVScrollMemory.pageID`, `pvRemembersScroll(id:)`; `WorkspaceRevisit.scrollOffsets`, `scrollOffset(_:)`, `note(_:for:)`; `WorkspaceNavigation.notedScrollIDs`, `noteScrollOffset(_:id:arrival:)` | kit, fields | `pvRemembersScroll()`, `scrollOffset`, `scrollIsNoted` | Replace them; the default id keeps every caller |
| `CitationComposerModel`: `metadataHost`, `metadataBoard`, `metadataDialogs`, `metadataShowRequest`, `syncMetadataBoard()`, `regularPanel` (`.citation` / `.metadata`), `openPanel(_:)`, `metadataRailShowsDot`, `citationRailShowsDot`, `metadataUnsavedEntry`, `artifactRows` *(new)*; `metadataLineError` → `metadataColumnError` | model | `SourcePageModel`'s same parts | Composer state, in `CitationComposerModel+Metadata.swift` |
| `createCitationWithObservations(…, metadata:)` | store parameter | `updateCitation(metadata:)` | The engine field exists |
| `L10n.CitationComposer.returnToGraph`, `panelRail(title:meta:)`, `railUnsaved(label:)`, `unsavedMetadata` *(new)* | keys | `L10n.CitationComposer.done`, `L10n.Sources.unsavedMetadata` | Done is renamed; the others are this page's words |

**Builds on.** `MetadataBoardHost`, `MetadataBoardView` (`.form` placement draws Add field), `MetadataDraftHost`, `MetadataBoardDialogs`, `PVSectionHeader`, `PVButton`, `PVErrorText`, `pvShowsOnRequest`, `pvUnsavedWork([_])`, the `citation_boards` read.

**Deletes.** `SourcePageMetadataHost.swift`, `CitationMetadataSheet.swift`, `CitationMetadataSheetModel.swift`; `ComposerPresented.metadata`, `suspendedDialog()`, `restorePresented(_:)`, `returnTo:`; `canEditMetadata`, `metadataSheet`, `requestEditMetadata`; the column's `labelAndMetadata`, `metadataLine`, `metadataButton`, `metadataCountText` and the composer's Artifact row builders (§4); `WorkspaceRevisit.scrollOffset` and its key; `scrollIsNoted`; `updateCitation`'s `metadata:` (D-13); the two hand-rolled defaults pairs; keys `editMetadata`, `metadataNew`, `metadataSheetTitle`, `metadataSheetSubtitle`, `metadataNoLabel`, `saveMetadata`, `metadataInheritsNew`, `artifactKindDetail`, `pageCount`, `imagePixels`, `done` with their catalog entries; the tests §8 replaces.

**Next adds.** S19-29 changes `unsavedEntry` alone; another live board is one `LiveMetadataBoardHost`; another scroll view names an id.

### Reach

| New path or state | Destination | Checked |
| --- | --- | --- |
| A live write on a Citation owner | the board RPCs (`api/ffi/handlers/metadata.go`) | Go takes a `citation` owner (`metadata_test.go` writes on `m.citation`); a Citation deleted meanwhile fails the write through the host's failure closure |
| A create with a metadata draft | `CreateCitationWithObservations` (`citations.go` `parseDraft`, `applyDraft`) | Handler tests cover it. The Swift reply carries no board; the live board reads the list `reloadListedCitations()` reloads after the create |
| The open Citation leaves the list | `syncMetadataBoard` | No board; `metadataColumnError` shows; the entry's state is nil |

### Scale

At 110 Subjects each confirmed value is one `setMetadata`, one list patch, and the two reloads the sheet's Save made once (`citation_boards`, the graph's rows). The write waits on neither; manual check step 2 times it.

### Edges

- **Assumptions.** `PVScrollMemoryCoordinator` holds one memory per scroll view, now with its id. `notedScrollIDs` keeps "a y noted in this visit ends the restore" per id (T-2). Ids are unique on a page.
- **Neighbors.** A nested container under a remembering one remembers nothing (T-3); a page with one scroll view is unchanged (T-4).
- **Removed inputs.** A Citation switch rebuilds the board (T-6); a reload keeps or resets an open edit (T-5).
- **Other writers.** Other boards move inherited values; `citation_boards` reloads and the sync resets the board (T-5).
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
| Layout | `HStack`: viewer, then at Wide both panels; at Regular a `ZStack` slot `panelWidth + railWidth` wide holding both panels and the closed one's rail | `CitationComposerView.composeSplit` | Width class from `\.pvWidthClass`; D-1, D-7 |
| Citation panel | `CitationComposerEvidenceColumn` less the metadata line and Done | same | `form` content `.pvRemembersScroll(id: fieldsScrollID)` |
| Metadata panel | `PVSectionHeader(title: metadataLabel, meta: metadataCount)`, `ScrollView { MetadataBoardView(placement: .form, accessibilityIdentifierPrefix: "citationComposer.metadata", isActive:) }` | `CitationComposerMetadataPanel` | Content `.pvRemembersScroll(id: metadataScrollID)`, `.pvShowsOnRequest(metadataShowRequest)`; `metadataColumnError` as `PVErrorText` in place of the board (`ce-3b`, the header with no count) |
| Rail | `CitationComposerPanelRail`: a `Button` with vertical title and meta, the dot, `.accessibilityLabel` per D-14 | `CitationComposerPanelRail` | Keyboard and VoiceOver reachable (`ce-6`) |
| Return to graph | `PVButton(returnToGraph, variant: .primary, size: .sm)` in a pinned bar | the right-most open panel's foot | The one primary button in both states |
| Confirm | `metadataBoardConfirm(model.metadataDialogs, accessibilityIdentifierPrefix: "citationComposer.metadata")` | `CitationComposerView` | |
| Artifact picker | `EvidenceGraphArtifactSelect` | `artifactStepper` | Keeps its `PVSubsectionHeader` and position meta |

A list failure shows its error (`ce-3b`); a failed value shows on its row, as the kit's Metadata board already draws it (the composer page no longer redraws rows; see its note on the Metadata panel). Each panel is `.accessibilityElement(children: .contain)` labelled with its title.

### Strings

New: `returnToGraph` = "Return to graph"; `panelRail(title:meta:)` = "%1$@ · %2$@"; `railUnsaved(label:)` = "%@, unsaved changes"; `unsavedMetadata` = "the changes to this citation's metadata" (all `L10n.CitationComposer`). Reworded: `metadataBoardUnavailable` = "The Citation's metadata can't be shown. Go back to the graph and open the Citation again." Removed: the keys in Deletes, `done` among them.

## 7. Steps

**STEP-1 — Scroll offsets keyed by a scroll id**
Files: `PVScrollMemory.swift`, `WorkspaceRevisit.swift`, `WorkspaceNavigation.swift`, `WorkspaceNavigationTests.swift`, `PVScrollMemoryHostedTests.swift`, `SourcesOutlineHostedTests.swift`, `ConclusionAnchorRestoreTests.swift`. Skill: `add-workspace-location`.
Do: D-9, D-10. `PVScrollMemory.offset: (String) -> Double?`, `note: (String, Double) -> Void`; `PVRemembersScroll` hands its id to the coordinator. `WorkspaceRevisit(scrollOffsets:)` drops entries that are not finite or are negative; a missing or unreadable `scrollOffsets` decodes as `[:]`. `noteScrollOffset(_:id:arrival:)` and `scrollOffset(_:)` default `id` to `PVScrollMemory.pageID`; property reads become `scrollOffset()`; `WorkspaceNavigationTests` lines 790 and 878 build `scrollOffsets: [PVScrollMemory.pageID: 5]`. `PVScrollMemoryHostedTests.Memory` keys its state by id, `offset` and `noted` reading the page id's.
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
Do: the create parameter (`metadata: CatalogMetadataDraft?`, nil sends nothing) and D-4's path down to it. `FakeStore`'s create goes through `script.enter`, which records the draft; the fake applies none (the Go handler tests pin the engine's merge); its internal caller (line 2635) passes nil.
Check: `scripts/test.sh swift -only-testing:ProvenenciaTests/CitationComposerModelTests` passes (it compiles both targets).

**STEP-5 — The board in the composer model**
Files: `CitationComposerModel.swift`, `CitationComposerModel+Metadata.swift`, `CitationComposerEvidenceColumn.swift` (the rename's call site), `CitationComposerModelTests.swift`, `L10n.swift`, `Localizable.xcstrings`.
Do: `unsavedMetadata`; D-2's Citation construction (rows and patch through D-3, failures into `metadataColumnError`), D-4, D-8, D-11's `artifactRows`; `syncMetadataBoard()` on each change of the open Citation or its listed rows. The sheet builds until STEP-7.
Check: T-5 to T-9 pass, T-7's Show case after STEP-6.

**STEP-6 — Regular's open panel**
Files: `CitationComposerModel+Metadata.swift`, `CitationComposerModel.swift` (`defaults: UserDefaults = .standard` init parameter), `CitationComposerModelTests.swift`.
Do: D-5; D-14's two dot predicates.
Check: T-7, T-10, T-11 pass.

**STEP-7 — The sheet goes**
Files: `CitationMetadataSheet.swift`, `CitationMetadataSheetModel.swift` (deleted), `CitationComposerModel.swift`, `CitationComposerModel+Metadata.swift`, `CitationComposerView.swift`, `CitationComposerEvidenceColumn.swift`, `CitationFieldsDraft.swift`, `GenealogyStore.swift`, `GoStore.swift`, `FakeStore.swift`, `CitationComposerModelTests.swift`.
Do: D-12; D-13; remove `.citationMetadataSheet`, `canEditMetadata`, `metadataSheet`, `requestEditMetadata`, and the column's `labelAndMetadata`, `metadataLine`, `metadataButton`, `metadataCountText`; delete the tests §8 names.
Check: `rg -n "CitationMetadataSheet|returnTo|suspendedDialog|requestEditMetadata" macos/` finds nothing; `scripts/lint.sh` passes.

**STEP-8 — The panels, the rails and the Artifact row**
Files: `CitationComposerView.swift`, `CitationComposerEvidenceColumn.swift`, `CitationComposerMetadataPanel.swift` *(new)*, `CitationComposerPanelRail.swift` *(new)*, `MetadataBoardView.swift`, `L10n.swift`, `Localizable.xcstrings`, `EvidenceGraphArtifactSelect.swift`, `EvidenceGraphCitationsControl.swift`. Skill: `add-ui-component`.
Do: `returnToGraph`, `panelRail`, `railUnsaved`, the reworded `metadataBoardUnavailable`; the macOS table; D-1, D-7, D-11, D-14, as `ce-1a` to `ce-4` draw them; `.pvUnsavedWork([.asked(model.unsavedEntry), .asked(model.metadataUnsavedEntry)])`.
Check: the app at a 1102 pt and a 2296 pt pane matches `ce-1a` to `ce-4`; `rg -n "CitationComposer\.done\b|citationComposer\.done\"" macos/` finds nothing.

**STEP-9 — Strings left behind**
Files: `L10n.swift`, `Localizable.xcstrings`. Skill: `add-localized-string`.
Do: remove the keys §6 Deletes names (STEP-5 and STEP-8 added the new ones).
Check: `scripts/test.sh swift -only-testing:ProvenenciaTests/L10nResolutionTests` passes.

**STEP-10 — Docs and version**
Files: `docs/source-layer-data-model.md` ("Boards"), `.agents/skills/add-workspace-place/SKILL.md` (the "Metadata values" line), `.agents/skills/add-workspace-location/SKILL.md` (the `scrollOffset` row and Step 5), `docs/macos-client-patterns.md` (`revisit.scrollOffset`, the patch-only mutations), `macos/App/DesignSystem/README.md` (ScrollMemory), `docs/ideas/source-page-followups.md` line 27 (three sheet models), `docs/deployment-plan/spike-19/evidence-entry-on-cards.md` §6, `docs/deployment-plan/spike-19/deployment-plan.md` (the working rule names `scrollOffsets`; Done is Return to graph in the bar's items 12 and 13 and the working rules), `VERSION`, `core/version.go`, `MARKETING_VERSION` (three lines in `macos/Provenencia.xcodeproj/project.pbxproj`), `docs/deployment-plan/spike-19/completed.md`, this plan, `design/README.md`, the brief → `design/archive/`.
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
| T-5 | Swift | `CitationComposerModelTests` `metadataColumnSavesEachValue` *(replaces `metadataSheetSavesOnItsOwn`)* | Open cit-1; `add(fieldID: page, valueText: "3")` → one `setMetadataCalls` on cit-1; `metadataCount` follows before any reload; a reload with the written rows keeps an open edit, another resets it; `moveSaved(from:to:)` reorders before its reply | AC-1.2, D-2, D-3 |
| T-6 | Swift | `metadataBoardFollowsTheOpenCitation` *(new)* | Switch cit-1 → cit-2 → the host's owner is cit-2; a new Citation → a draft board over the inherited rows; `add` Page "3", `saveCitation()` → the create's call in `script.calls` holds Page "3", the board is live on the new id, `metadataUnsavedEntry.state() == nil` and the go to the cards is not held | AC-1.4, AC-1.6, D-4 |
| T-7 | Swift | `metadataBoardJoinsTheLeaveCheck` *(replaces `metadataSheetUnconfirmedInput`)* | `setTyped(true, fieldID: page)` → `metadataUnsavedEntry.state() == .dirty`; `discard()` → a fresh board, not dirty; `show()` with Citation open at Regular → `regularPanel == .metadata`, `metadataShowRequest` moved; the open Citation gone from the list → `state() == nil` | AC-2.4, AC-2.5, D-8 |
| T-8 | Swift | `newCitationStopsOnUnconfirmedMetadata` *(new)* | A new Citation, `setTyped(true)`, `saveCitation()` → no create call; `fields.error == metadataBoard.unconfirmedInputMessage` | AC-2.6 |
| T-9 | Swift | `metadataColumnListFailure`, `metadataColumnFailure` *(renamed from `metadataLine…`)* | Unchanged cases, on `metadataColumnError` | D-4 |
| T-10 | Swift | `regularPanelIsRemembered` *(new)* | Fresh `UserDefaults(suiteName:)` → `regularPanel == .citation`; `openPanel(.metadata)` → a new model on those defaults reads `.metadata` | AC-2.1, AC-2.7, D-5 |
| T-11 | Swift | `railDotsFollowUnconfirmedTyping` *(new)* | `setTyped(true)` on the board → `metadataRailShowsDot`; cleared → false; a confirmed draft value on a new Citation → false; a typed label → `citationRailShowsDot` | AC-2.3, D-14 |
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

1. Pane 1102 pt, first run (delete `pv.citationComposer.regularShowsMetadata`): Edit a Citation. Citation open, Metadata a rail, as `ce-1a`; no Edit metadata… line, no Done, Return to graph at the foot (AC-1.5, AC-2.1). Click the rail: `ce-1b`, the viewer still (AC-2.2). Widen past 1600: both open, as `ce-1c` (AC-1.1). Turn on Reduce Motion and swap: no slide (AC-2.8).
2. Confirm five values in a row: each saves, and the count and the next row follow, at once. Note each save's time.
3. Clear Page: the confirm asks (AC-1.3). Type in Column without confirming, click the Citation rail: the dot, as `ce-1d`, and VoiceOver reads "unsaved changes"; click Metadata: the text, the row and focus as left (AC-2.3). Back: "Discard changes?" names the metadata; Keep editing keeps the text.
4. New Citation from the Citations control: the draft board, as `ce-2`. Type Page "3", confirm, Save citation: the cards, no question; reopen it: Page "3" on its live board (AC-1.4).
5. At Wide, scroll both panels, Return to graph, Back: each where it was. Switch Citation: both at the top (AC-3.2). At Regular with Metadata open, quit and relaunch: Metadata open (AC-2.7).
6. Open the Artifact picker: rows as `ce-4`, as the Citations control's (AC-4.1).
7. The Source page's Metadata clear confirm still asks.
8. Type "14" in Page on a Citation without confirming, switch to another Citation whose board also suggests Page: the row is empty; the same after Discard.
9. At Wide, type "14" in a suggested row, collapse the sidebar (or narrow the window) below 1600 pt and back: the text stays, no rail dot, no leave question, each panel keeps its scroll.
10. At Regular with Metadata open, Tab repeatedly: focus never reaches the hidden Label or Transcription. Back, Keep editing with the cursor in Label: focus leaves Label when Metadata opens. Save a new Citation with unconfirmed Page: Metadata opens.
11. At Wide each panel is 460 pt and the viewer takes the rest; at Regular the slot is 444 pt and the Metadata panel slides over the Citation panel without the viewer moving, the rail never drawn over the open panel's edge.
12. With Full Keyboard Access on, Tab to the rail, press Space twice: the panels swap twice and the rail keeps the focus ring. With Reduce Motion on, the rail shows at once. Closing the Metadata panel slides it back to the right under the rail. On every swap the rail appears at the slot's edge and fades in there; it does not travel across the panel.
13. At Regular, cursor in Label, open Metadata, type in Page, widen past 1600 pt: the cursor stays in Page. At Wide, cursor in Label, remembered panel Metadata, narrow below 1600 pt: no field shows focus inside the closed panel.

## 11. Risks and stop conditions

| Risk | Mitigation |
| --- | --- |
| Each confirmed value reloads the 110-Subject graph | Manual check step 2 measures it |
| The Source page's board changes host | STEP-2 runs `SourcePageModelTests`; manual check step 7 |

**Stop and report if:**

- The closed panel cannot stay mounted without keeping keyboard focus or a VoiceOver stop, or the swap resizes the viewer (D-7).
- `LiveMetadataBoardHost` cannot serve the Source page without a branch on the owner's level.
- A confirmed value in step 2 of the manual check holds the board (its next row not usable) for more than a second.
- A page other than the composer loses its scroll restore with STEP-1 (T-4 fails for a reason other than the accessor's name).
- A create with a metadata draft returns `sourcemetadata.invalid` for a board the draft read offered.

## 12. Open questions

None.

## 13. PR

**Title:** S19-17 — The composer's two columns
**Body:** objective in one sentence; what shipped against each US; AC evidence; deviations from the plan; manual check; `Plan: docs/deployment-plan/spike-19/prs/S19-17-composer-two-columns.md`.
