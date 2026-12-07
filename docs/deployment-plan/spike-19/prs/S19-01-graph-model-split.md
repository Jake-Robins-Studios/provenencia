# S19-01 — The graph model and view split by concern

**Status:** Draft
**Spike / slice:** Spike 19 · Slice 1 — Foundations
**Map row:** [`../deployment-plan.md`](../deployment-plan.md#pr-map)
**Brief:** — (no chrome change: a refactor; every view draws what it draws today)
**Board:** —
**Depends on:** —
**Blocks:** S19-02, S19-06
**Branch:** `s19-01-graph-model-split`
**Version bump:** patch — a behavior-preserving rework of a shipped feature, with one cursor fix ([`docs/versioning.md`](../../../versioning.md))
**Skills to load:** [`add-swift-test`](../../../../.agents/skills/add-swift-test/SKILL.md)
**Rules that bind:** `.cursor/rules/macos-client.mdc`, `.cursor/rules/swift-tests.mdc`
**Context:** [feature §8 "Existing code is in scope"](../evidence-entry-on-cards.md#8-an-appkit-component-library-for-the-canvas); [`docs/ideas/graph-canvas-second-host.md`](../../../ideas/graph-canvas-second-host.md) "Selection, group drag and keys"; working rules: "Refactor before building", "The selected Citation is UI state, remembered per Artifact", "The canvas's focus model owns the cards"
**Planned:** 2026-12-07 against `main` @ `a380974`
**Review:** [`S19-01-graph-model-split.review.md`](S19-01-graph-model-split.review.md) — Fits with changes / Not ready → fixed, 1 round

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

The Evidence graph behaves as it does today, but its model and view are split by job, so the spike's later PRs each add to one part instead of to two 1,200–1,400-line files. The armed tool, the selection and the open card sheet each become one value, replacing loose flags whose rules are kept by hand today ([feature §8](../evidence-entry-on-cards.md#8-an-appkit-component-library-for-the-canvas)). One intentional fix rides along: the crosshair cursor is pushed once per arm and popped once per disarm (D-12).

**Why now.** S19-06 adds the Citations control and the selected Citation, S19-08 to S19-15 add sheets, S19-18 adds the focus model, S19-20 batches arrow moves. Each needs a home that is not the current model's body.

**What stays.** Every pointer, key, sheet, toast, callout, navigation and write path; every accessibility identifier and label; every L10n key. `EvidenceCanvasInputMode` stays the canvas's projection. `DeleteImpactFlow` and `UnpromoteFlow` stay the flows they are.

## 2. User stories

**US-1.** As a researcher, the graph behaves as before: arm and place each kind, Connect, Select, open and save a card's sheet, Promote, Open a file, Back.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-1.1 | Every test in the `EvidenceGraph*Tests` suites | Passes asserting the same facts through the new paths (mapping in the Steps) |
| AC-1.2 | Place armed for Person; press Event in the palette | Place is armed for Event; Connect and Select are off; the hover cell is cleared |
| AC-1.3 | Connect armed with origin `p1`; press Connect | No tool armed; origin cleared |
| AC-1.4 | No tool armed, Shift held | Input mode `.selecting`; Connect armed and Shift held → `.connecting` |
| AC-1.5 | Place armed for Person; click the canvas at grid point (130, 70) | Sheet `.create(.person, at: snapped cell, form:)` with the default label; input mode `.idle`; Place stays armed |
| AC-1.6 | Create sheet open; `beginEdit(subjectID: "p1")` | Nothing changes: the create sheet stays |
| AC-1.7 | Edit sheet open on bridge `b1` | Title is the bridge kind's `editTitle`; the form shows Description only; confirm is `editConfirm` |
| AC-1.8 | Arm Place, switch to Connect, switch to Event, press Escape | The crosshair shows from the first arm to Escape, and the arrow cursor is back after it |
| AC-1.9 | Selection {`p1`, `b1`}; `p1` is deleted through DeleteImpact | Selection {`b1`}; activation cleared if it was `p1` |

## 3. Scope

| In | Covered by |
| --- | --- |
| `EvidenceGraphTool` replaces `armedKind`, `armedConnect`, `armedSelect`, `connectOriginID` | STEP-1, AC-1.2 to AC-1.4, AC-1.8 |
| `GraphCanvasSelection` replaces `selectedSubjectIDs`, `activatedSubjectID` and their rules | STEP-2, AC-1.9 |
| `EvidenceGraphSheet`, carrying its form, replaces `isCreating`, `editingSubjectID`, `editingPrimaryKind`, `editingBridgeKind`, `pendingGridX/Y`, `draft`, `labelError`, `createError`, `formSheetBaseline` and the three title functions | STEP-3, AC-1.5 to AC-1.7 |
| The file row's state moves to `EvidenceGraphArtifactModel` | STEP-4, AC-1.1 |
| Position writes move to `EvidenceGraphPositionWriter`; `commitDrag` and `moveSubject` (test-only callers) go | STEP-5, AC-1.1 |
| Place locations move to `EvidenceGraphLocations`; `sourcePageLocation` goes | STEP-6, AC-1.1 |
| The model's remaining jobs move to extension files | STEP-7, AC-1.1 |
| `EvidenceGraphView.swift` splits into six new files beside it | STEP-8, manual check |
| Docs that name a moved or removed symbol | STEP-9 |

| Out | Home |
| --- | --- |
| The card's layout and paint | S19-02 |
| Removing the bridge edit sheet (`.edit` with a bridge kind) | S19-15 |
| The selected Citation and the Citations control | S19-06 |
| The focus model | S19-18 |
| Renaming the file row's members to Artifact words | S19-06, which decides whether the switcher lists every Artifact or only those with a file |
| Folding `DeleteImpactFlow` and `UnpromoteFlow` into the sheet enum | not planned (D-6) |
| The composer's `sourcePageLocation()` wrapper | not planned: composer code S19-16 rewrites |
| Any other change a researcher can see | not planned (working rule "Refactor before building") |

## 4. Current state

| Area | Where | Today |
| --- | --- | --- |
| Model | `macos/App/Features/EvidenceGraph/EvidenceGraphModel.swift` `EvidenceGraphModel` (1,407 lines) | Graph read, files row, tools, sheets, selection, keys, card actions, Promote and Unpromote, locations and position writes in one class body |
| Tool flags | same, `armedKind`, `armedConnect`, `armedSelect`, `connectOriginID`, `clearConnectState` | Kept exclusive by hand in `toggleArm`, `toggleConnect`, `toggleSelect`, `disarmCiteTools` |
| Selection | same, `selectedSubjectIDs` (`private(set)`), `activatedSubjectID`, `selectedSubjectID`, `selectSubject`, `replacePrimarySelection`, `toggleSubjectInSelection`, `finishRectangleSelection`, `activateSubject`, `deactivateSubject`, `beginGroupDrag`'s ordering; `confirmPendingImpact` removes a deleted id | Rules spread over model methods |
| Sheet flags | same, `isCreating`, `editingSubjectID`, `editingPrimaryKind`, `editingBridgeKind`, `pendingGridX/Y`, `draft`, `labelError`, `createError`, `isSheetPresented`, `isEditingBridge`, `createDialogTitle()`, `editDialogTitle()`, `sheetConfirmLabel()`, `formSheetBaseline` | Create reads its kind from `armedKind` at confirm (`confirmPrimaryCreate`); the baseline re-derives what the sheet holds |
| Files row | same, `selectedFileArtifactID`, `fileOpenError`, `isOpeningFile`, `openObject`, `fileRows`, `resolvedFileArtifactID`, `citationCount(for:)`, `selectFile`, `openSelectedFile` | Self-contained job inside the model |
| Positions | same, `positionGeneration`, `confirmedPositions`, `lastPositionWrite`, `PositionWrite`, `snapAndPatch`, `persistPositions`, `bumpPositionGeneration`, `applyPositionPatch`, `persistPositionOrRevert`; `commitDrag`, `moveSubject` | `commitDrag` and `moveSubject` have no production caller (only `EvidenceGraphModelTests`, lines 380, 477, 519, 557, 963, 971, 1019, 1027) |
| Move shapes | same, `KeyEffect.SubjectMove { fromX, fromY, deltaX, deltaY }`, `gridCell(for:) -> (x, y)?`, `commitGroupDrag -> [(subjectID, gridX, gridY)]` | Three shapes for a card move |
| Locations | same, `composerLocation(for:)`, `composerLocation(for:citationID:observationID:artifactID:)`, `composerLocation(forObservationID:subjectID:)`, `composerLocationForBridgeCitation`, `connectComposerLocation`, `promoteLocation`, `promoteAllLocation`, `openHandle`, `sourcePageLocation` | Pure functions of the snapshot as model methods; `sourcePageLocation` only forwards to `WorkspaceLocation.sourcePage` |
| Card actions | `EvidenceCanvasCard.swift` `EvidenceCanvasCardContent.namedActions(for:)` | Calls `beginEdit`, the location methods, `beginUnpromote`, `beginDelete` |
| Projection | `EvidenceCanvasInputMode.swift` `inputMode`, `EvidenceGraphCanvasNotice`, `canvasNotice` | Reads the flags and the file row |
| Palette | `EvidenceGraphPalette.swift` `kindTool`, `connectTool` | Reads `armedKind`, `armedConnect` |
| Cursor | `EvidenceGraphView.swift` `EvidenceGraphView.body` | Two `onChange`s push the crosshair on each `armedKind` and `armedConnect` change, so switching tools pushes again with no matching pop |
| View | `EvidenceGraphView.swift` (1,216 lines): `EvidenceGraphContent`, `EvidenceGraphCreateForm`, `EvidenceGraphHeader` (with `fileSelect`, `openFileButton`), `EvidenceGraphHeaderWidthKey`, `EvidenceGraphLabeledHeaderWidthKey`, `EvidenceGraphFileMenuRow`, `EvidenceGraphDocument`, `EvidenceGraphDocumentBody`, `EvidenceGraphDragCanvasSize`, `EvidenceGraphMarquee`, `EvidenceGraphRowMarksLegend`, `EvidenceLegendConflictMark`, `EvidenceGraphHitRefresh` | One file; `EvidenceGraphCreateForm` repeats its kind badge |
| Tests | `macos/ProvenenciaTests/EvidenceGraphModelTests.swift` (2,873 lines) | Sets `armedConnect`, `armedKind`, `armedSelect` directly (lines 185, 1252, 1256, 2711, 2735) and reads every name above |

**Precedent.** `CitationComposerModel` (`macos/App/Features/CitationComposer/`): one optional enum for what is presented, each case carrying its dialog's state (`ComposerPresented`: `.customTerm(CustomTermDraft, over:)`, `.metadata(CitationMetadataSheetModel)`), and extension files per concern (`CitationComposerModel+Authoring.swift`, `+Depiction`, `+Metadata`). Copy the case-carries-its-state shape and the `Model+Concern.swift` naming; do not copy `returnTo:` stacking.

## 5. Decisions

| ID | Decision | Why | Rejected |
| --- | --- | --- | --- |
| D-1 | `var tool: EvidenceGraphTool?`, the connect origin in its case. Hover (`hoverGridX`, `hoverGridY`, `connectHoverPoint`) stays outside it | The origin exists only while Connect is armed; hover changes every pointer move and the palette must not follow it | Hover in the cases |
| D-2 | `tool` is a plain `var`. App code writes it only in `toggleArm`, `toggleConnect`, `toggleSelect`, `disarm`, `disarmCiteTools`, `handleConnectPick`, `finishRectangleSelection` (only when `.select`) and `handleKey`'s Escape. Hover and `fileOpenError` clear only on arm, as today | Tests arm a no-Artifact model directly (line 1252) | `private(set)` |
| D-3 | `GraphCanvasSelection` is a pure value in `macos/App/Features/GraphCanvas/` over string ids, with the idea doc's shape; the model holds `var selection`. A deleted subject leaves through `selection.remove(_:)` | Pure tests; S19-18's focus model and S19-22's Select All sit beside a value, not model code | Keeping selection as model methods |
| D-4 | `var sheet: EvidenceGraphSheet?`. The card-form cases carry `EvidenceGraphCardForm` (draft, baseline, label and save errors); `sheet = nil` drops it; `formSheetIsDirty` reads the case. Create carries its kind and cell and `confirmPrimaryCreate` reads them. Place stays armed while the create sheet is open | One source of truth, as `ComposerPresented` | Loose form fields beside the enum |
| D-5 | Close order: `sheet = nil`, then `disarm()`, on create's save and cancel; edit's save and cancel set `sheet = nil` only. Every guard that tested `isCreating` or `editingSubjectID` tests `sheet == nil` (an edit sheet is only open while disarmed, so `updateHover` and `ghostPlacedSubject` lose nothing) | Same observable order as today | — |
| D-6 | A sheet whose state the graph model owns is a case and carries that state (later: value, picture, Move, Connect, each with its draft or sheet model). A shared flow object that owns its own state and presenter (`DeleteImpactFlow`, `UnpromoteFlow`, and a row Delete built on `pvConfirm(item:)`) is not | One rule for S19-11 to S19-15; the composer's `.deleteImpact` case only sequences dialogs the graph never stacks | Every presentation a case |
| D-7 | The form's title, confirm label, identifier prefix, badge kind and field order are computed on `EvidenceGraphSheet`. With no sheet, the title falls back to Person's `graphAddTitle`, as during today's dismiss | Pure and testable | On the model |
| D-8 | The files row becomes `EvidenceGraphArtifactModel`, owned as `let artifact`. It builds its own `sourceWorkspace` and `citationCounts` keys from `session.projectKey`, reads `session.source(id:)` for the cover, and keeps `private(set) isOpeningFile`. Members keep their names | S19-06's per-Artifact Citation lands here | Extension file |
| D-9 | `EvidenceGraphPositionWriter`, owned as `let positions`, has one entry, `patchAndPersist(_:)`. The model builds each `Move`'s `from` from `gridCell(for:)` and skips an id it returns nil for; snapping stays in `+Moves`. `commitDrag` and `moveSubject` go; their tests drive `commitGroupDrag` and `moveSubjects` and await `positions.lastWrite` | One move path for S19-20 | A second awaited entry for test-only callers |
| D-10 | `Move { subjectID, from: CatalogGridCell, to: CatalogGridCell }` is the one move shape: `KeyEffect.moves`, `commitGroupDrag`'s result and the writer use it; `gridCell(for:)` returns `CatalogGridCell?` | One shape instead of three | — |
| D-11 | `EvidenceGraphLocations` is built per call by `model.locations` from the current snapshot, `graphID`, `sourceID`, `session.source(id:)?.title`, `session.nameFormat` and `canCite`. Only the composer methods guard `canCite`, as today. `sourcePageLocation` goes; the two view sites call `.sourcePage(sourceId:ref:title:)` | Pure; S19-07's composer entries add methods to it | Methods on the model |
| D-12 | The crosshair follows `model.tool?.isCiteTool == true` in one `onChange`: push on false→true, pop on true→false, pop on disappear when true. `beginEdit`'s `disarm()` pops once | One push per arm | Two `onChange`s |
| D-13 | Extension files `+Tools`, `+Selection`, `+Sheets`, `+Moves`, `+CardActions` hold behavior; `EvidenceGraphModel.swift` keeps init, stored state and the graph read; anything not placed in §6 stays there. A private member another file calls becomes internal: `currentSnapshot()`, `positionsKey`, `graphKey`, `allowsCardMoves`, `pendingComposerHandoff`'s and `groupDragIDs`'s setters | Swift extensions hold no stored state and see no cross-file `private` | Sub-objects for tools and sheets; they write selection and each other |
| D-14 | No forwarders: every call site, tests included, reads the new path | One home per name | — |

**Rules this plan bends.** None.

## 6. Design

### Codebase fit

| New *(this PR adds)* | Kind | Closest existing | Why not reuse or extend it |
| --- | --- | --- | --- |
| `EvidenceGraphTool` *(new)*, `EvidenceGraphTool.swift` | enum | `EvidenceCanvasInputMode` | That is the projection with Shift and the sheet |
| `GraphCanvasSelection` *(new)*, `GraphCanvas/GraphCanvasSelection.swift` | struct | the model's selection methods; the idea's sketch | They move into it |
| `EvidenceGraphSheet`, `EvidenceGraphSheet.CardKind`, `EvidenceGraphCardForm` *(new)*, `EvidenceGraphSheet.swift` | enum, struct | `CitationComposerModel.ComposerPresented` | Composer-private; different cases |
| `EvidenceGraphArtifactModel` *(new)*, `EvidenceGraphArtifactModel.swift` | class | `EvidenceGraphFiles` | Stays the pure rules the class calls |
| `EvidenceGraphPositionWriter` *(new)*, `EvidenceGraphPositionWriter.swift` | class | the model's position helpers | They move into it |
| `EvidenceGraphLocations` *(new)*, `EvidenceGraphLocations.swift` | struct | `WorkspaceLocation.sourcePage`, `.composer(for:)`, `.evidenceGraph`; `.promote` in `PromoteModel.swift` | Those are the factories it calls; it adds the graph's lookups |
| `EvidenceGraphModel+Tools/+Selection/+Sheets/+Moves/+CardActions.swift` *(new)* | files | `CitationComposerModel+Authoring.swift` | Same pattern |
| `EvidenceGraphHeader.swift`, `EvidenceGraphArtifactPicker.swift`, `EvidenceGraphCreateForm.swift`, `EvidenceGraphDocument.swift`, `EvidenceGraphCanvasNotices.swift`, `EvidenceGraphRowMarksLegend.swift` *(new)* | files | `EvidenceGraphPalette.swift` | Same pattern |
| `EvidenceGraphToolTests.swift`, `GraphCanvasSelectionTests.swift`, `EvidenceGraphSheetTests.swift` *(new)* | tests | `EvidenceGraphPlacementTests.swift` | Pure-type tests |

```swift
enum EvidenceGraphTool: Equatable {
    case place(EvidencePrimaryKind)
    case connect(origin: String?)
    case select
    var placingKind: EvidencePrimaryKind? { get }
    var connectOrigin: String? { get }
    var isCiteTool: Bool { get }  // place or connect
    /// nil when `next` is the tool armed (same place kind, any connect, select); else `next`.
    static func toggling(_ current: EvidenceGraphTool?, to next: EvidenceGraphTool) -> EvidenceGraphTool?
}

struct GraphCanvasSelection: Equatable {
    private(set) var ids: Set<String>
    private(set) var activated: String?            // cleared whenever it leaves `ids`
    var single: String? { get }                     // the only id, else nil
    mutating func select(_ id: String?)             // selectSubject(id:)
    mutating func replace(_ ids: Set<String>, within cards: Set<String>)
    mutating func toggle(_ id: String, within cards: Set<String>)
    mutating func finishMarquee(_ ids: Set<String>, additive: Bool, within cards: Set<String>)
    mutating func activate(_ id: String)
    mutating func deactivate()
    mutating func remove(_ id: String)
    /// Anchor first, then selected ids in `order`, when the anchor is selected; else selects the anchor alone.
    mutating func dragSet(anchor: String, order: [String]) -> [String]
}

enum EvidenceGraphSheet: Equatable {
    enum CardKind: Equatable { case primary(EvidencePrimaryKind), bridge(EvidenceBridgeKind) }
    case create(EvidencePrimaryKind, at: CatalogGridCell, form: EvidenceGraphCardForm)
    case edit(subjectID: String, kind: CardKind, form: EvidenceGraphCardForm)
    var form: EvidenceGraphCardForm? { get set }     // the views bind through this
    var editingSubjectID: String? { get }
    var badgeKind: EvidencePrimaryKind? { get }
    var isBridge: Bool { get }
    var title: LocalizedStringResource { get }
    var confirmLabel: LocalizedStringResource { get }
    var identifierPrefix: String { get }             // "evidenceGraph.create" / "evidenceGraph.edit"
}
struct EvidenceGraphCardForm: Equatable {
    var draft: EvidenceGraphModel.CreateDraft
    let baseline: EvidenceGraphModel.CreateDraft
    var labelError: String?
    var saveError: String?                           // today's createError
    var isDirty: Bool { draft != baseline }
}

@MainActor @Observable final class EvidenceGraphArtifactModel {
    init(graphID: String, sourceID: String, session: WorkspaceSession)
    // today's members, same names: selectedFileArtifactID, fileOpenError, private(set) isOpeningFile,
    // openObject, fileRows, resolvedFileArtifactID, citationCount(for:), selectFile(_:), openSelectedFile()
}

@MainActor final class EvidenceGraphPositionWriter {
    struct Move: Equatable { var subjectID: String; var from: CatalogGridCell; var to: CatalogGridCell }
    init(session: WorkspaceSession, store: any GenealogyStore, positionsKey: CatalogQueryKey)
    private(set) var lastWrite: Task<Void, Never>?
    /// Records `from` as confirmed on a card's first move, patches each `to` now, then one task writes in order;
    /// a failed write of the newest move reverts to the confirmed cell and toasts.
    func patchAndPersist(_ moves: [Move])
}

struct EvidenceGraphLocations {
    init(snapshot: EvidenceGraphSnapshot?, graphID: String, sourceID: String, sourceTitle: String?,
         orders: NameFormatOrders, canCite: Bool)
    // today's signatures: composerLocation(for:), composerLocation(for:citationID:observationID:artifactID:),
    // composerLocation(forObservationID:subjectID:), composerLocationForBridgeCitation(subjectID:),
    // connectComposerLocation(fromID:toID:fromKind:toKind:fromLabel:toLabel:rule:),
    // promoteLocation(for:), promoteAllLocation(), openHandle(subjectID:)
}
```

`EvidenceGraphLocations` keeps a private `primary(id:)` and `bridge(id:)` over its snapshot.

**Where each model member goes**

| File | Members |
| --- | --- |
| `EvidenceGraphModel.swift` | `init`, ids, `session`, `store`, `artifact`, `positions`, every stored property, query keys, `prepare`, `takeOpeningSubject`, read errors, `readGraphAgain`, `displaySnapshot`, `displayText`, `currentSnapshot`, `canCite`, `graphIsGone`, `connectRules`, `connectRulesError`, `typeIDByKind`, `typeLabelByKind`, `paletteKinds`, `sourceTitle`, `sourceRef`, `locations`, `pendingImpact`, `isDeleting`, `deleteError` |
| `+Tools` | `toggleArm`, `toggleConnect`, `toggleSelect`, `disarm`, `disarmCiteTools`, `updateHover`, `updateConnectHover`, `clearHover`, `ghostPlacedSubject`, both `handleConnectPick`, `completeConnectPair`, `consumeComposerHandoff`, `toolAccessibilityLabel`, `canvasAccessibilityLabel`, `connectArmedHint` |
| `+Selection` | `selectSubject`, `replacePrimarySelection`, `setShiftSelectHeld`, `toggleSubjectInSelection`, `finishRectangleSelection`, `activateSubject`, `deactivateSubject`, `Key`, `KeyEffect`, `handleKey` |
| `+Sheets` | `beginCreate`, `beginEdit`, `cancelSheet`, `cancelEdit`, `cancelCreate`, `confirmCreate`, `confirmEdit`, `confirmPrimaryCreate`, `formSheetIsDirty` |
| `+Moves` | `allowsCardMoves`, `gridCell(for:)`, `beginGroupDrag`, `commitGroupDrag`, `moveSubjects` |
| `+CardActions` | `performCardAction`, `beginDelete`, `confirmPendingImpact`, `beginUnpromote` |

**Builds on.** The `Model+Concern.swift` pattern; `EvidenceCanvasInputMode` as the projection; `EvidenceGraphFiles` as pure rules; the idea doc's selection shape.
**Deletes.** `armedKind`, `armedConnect`, `armedSelect`, `connectOriginID`, `clearConnectState`, `selectedSubjectIDs`, `activatedSubjectID`, `selectedSubjectID`, `isCreating`, `editingSubjectID`, `editingPrimaryKind`, `editingBridgeKind`, `pendingGridX`, `pendingGridY`, `draft`, `labelError`, `createError`, `formSheetBaseline`, `isSheetPresented`, `isEditingBridge`, `createDialogTitle()`, `editDialogTitle()`, `sheetConfirmLabel()`, `commitDrag`, `moveSubject`, `lastPositionWrite`, `PositionWrite`, `KeyEffect.SubjectMove`, `sourcePageLocation(title:ref:)` and its test `sourcePageLocationUsesSameSourceAndPageSurface`; the moved file, position and location members on `EvidenceGraphModel`; the second badge in `EvidenceGraphCreateForm`; the two cursor `onChange`s.
**Next adds.** S19-06: the selected Citation per Artifact in `EvidenceGraphArtifactModel`, its control replacing `EvidenceGraphArtifactPicker` in the canvas overlay. S19-07: composer entries in `EvidenceGraphLocations`. S19-11, -12, -14, -15: `EvidenceGraphSheet` cases with their drafts. S19-15: `CardKind.bridge` goes. S19-18: the kit's focus model, held by the model beside `selection`. S19-20: batching inside `EvidenceGraphPositionWriter`. S19-21: the ghost arms `.place` and drives the hover cell. S19-22: the menu calls the `+Tools` toggles and a `GraphCanvasSelection` Select All.

### Reach

None — no new path into existing code, no new state reachable.

### Scale

None — no write, list or loop changes; position writes keep one task per move, in order.

### Edges

- **Assumptions.** Tools are exclusive, and Connect's origin is nil unless Connect is armed (now by type). A sheet blocks every key and pointer mode (`inputMode` is `.idle` while `sheet != nil`). Activation is always inside the selection (now in `GraphCanvasSelection`). T-1, T-2, T-3 and the existing `escapeDisarmsConnect`, `selectAndTheCiteToolsDisarmEachOther` hold them.
- **Neighbors.** Toggling Connect with an origin disarms (AC-1.3); Place for another kind switches (AC-1.2); `finishRectangleSelection` clears the tool only when it is `.select`. `replace` keeps bridges (`rectangleSelectionKeepsBridges`).
- **Removed inputs.** A deleted subject leaves the selection and activation (AC-1.9). A card missing from the snapshot is skipped by a move (D-9), as `commitGroupDrag` does today.
- **Real data.** None — no table-driven rule.
- **Untrusted size.** None — no new list read.

### Schema

None — no catalog change.

### Go core

None — Swift only.

### FFI

None —

### macOS

| Building block | Component | Home | Notes |
| --- | --- | --- | --- |
| Palette | `EvidenceGraphPalette` | unchanged file | A kind's `armed:` is `model.tool == .place(kind)`; Connect's is `if case .connect = model.tool` |
| Card state | `EvidenceGraphDocumentBody.cards` | `EvidenceGraphDocument.swift` | `isSelected`, `isActivated` from `selection`; `isConnectingFrom` from `tool?.connectOrigin` |
| Create/edit form | `EvidenceGraphCreateForm` | `EvidenceGraphCreateForm.swift` | One badge from `sheet?.badgeKind`; fields bind through `model.sheet?.form` with get/set as the composer does |
| Form dialog | `pvFormDialog` | `EvidenceGraphView.swift` | `isPresented` from `model.sheet != nil`; copy from the sheet (D-7); `isDirty` from `sheet?.form?.isDirty` |
| Header | `EvidenceGraphHeader`, width keys | `EvidenceGraphHeader.swift` | Composes `EvidenceGraphArtifactPicker(iconOnly:)` in `actionCluster` and the probe |
| File select and Open | `fileSelect`, `openFileButton`, `EvidenceGraphFileMenuRow` | `EvidenceGraphArtifactPicker.swift` | One view taking `artifact` and `iconOnly` |
| Notices | `EvidenceGraphCanvasNotice`, `canvasNotice`, `readErrorCallout`, `noArtifactCallout`, `armedBanner` | `EvidenceGraphCanvasNotices.swift` | `EvidenceGraphCanvasNotices` view takes `model`, `navigation`, `sourceTitle`, `sourceRef` and an `onDisarm` closure that clears `EvidenceGraphContent`'s focus |
| Legend | `EvidenceGraphRowMarksLegend`, `EvidenceLegendConflictMark` | `EvidenceGraphRowMarksLegend.swift` | Moved as is |
| Document | `EvidenceGraphDocument`, `EvidenceGraphDocumentBody`, `EvidenceGraphDragCanvasSize`, `EvidenceGraphMarquee`, `EvidenceGraphHitRefresh` | `EvidenceGraphDocument.swift` | Moved as is |

Moved types and any member another file reads drop `private` to internal. States, accessibility and identifiers are unchanged.

### Strings

None — no copy added, removed or re-scoped.

## 7. Steps

Check command: `xcodebuild test -project macos/Provenencia.xcodeproj -scheme Provenencia -destination 'platform=macOS'` with `-only-testing:ProvenenciaTests/<Suite>` for each suite named. "The graph suites" are `EvidenceGraphModelTests`, `EvidenceGraphSnapshotTests`, `EvidenceGraphPlacementTests`, `EvidenceSubjectCardFooterTests`, `EvidenceBridgeEdgeSummaryTests`.

**STEP-1 — One tool enum**
Files: `EvidenceGraphTool.swift` *(new)*, `EvidenceGraphModel.swift`, `EvidenceCanvasInputMode.swift`, `EvidenceGraphPalette.swift`, `EvidenceGraphView.swift`, `EvidenceGraphModelTests.swift`, `EvidenceGraphToolTests.swift` *(new)*. Skill: `add-swift-test`.
Do: replace the four flags with `tool` (D-1, D-2), the toggles using `toggling`; readers per §6 macOS; cursor per D-12. A test that set `armedKind` or `armedConnect` sets one `tool`.
Check: `EvidenceGraphToolTests` and the graph suites pass.

**STEP-2 — The selection value**
Files: `GraphCanvas/GraphCanvasSelection.swift` *(new)*, `GraphCanvas/README.md` (type row), `EvidenceGraphModel.swift`, `EvidenceGraphView.swift`, `EvidenceCanvasCard.swift`, `EvidenceGraphModelTests.swift`, `GraphCanvasSelectionTests.swift` *(new)*.
Do: move the rules into the value (D-3); the model methods call it. Tests read `selection.ids`, `selection.single`, `selection.activated`.
Check: `GraphCanvasSelectionTests` and the graph suites pass.

**STEP-3 — One sheet enum**
Files: `EvidenceGraphSheet.swift` *(new)*, `EvidenceGraphModel.swift`, `EvidenceCanvasInputMode.swift`, `EvidenceGraphView.swift`, `EvidenceGraphModelTests.swift`, `EvidenceGraphSheetTests.swift` *(new)*.
Do: replace the sheet flags and form fields (D-4, D-5, D-7); the form shows one badge. Test mapping: `isCreating` → `sheet` is `.create`; `editingSubjectID` → `sheet?.editingSubjectID`; `draft` → `sheet?.form?.draft`.
Check: `EvidenceGraphSheetTests` and the graph suites pass.

**STEP-4 — The Artifact model**
Files: `EvidenceGraphArtifactModel.swift` *(new)*, `EvidenceGraphModel.swift`, `EvidenceCanvasInputMode.swift`, `EvidenceGraphView.swift`, `EvidenceGraphModelTests.swift`.
Do: move the files row (D-8). The three toggles clear `artifact.fileOpenError` on arm only.
Check: the graph suites pass.

**STEP-5 — The position writer**
Files: `EvidenceGraphPositionWriter.swift` *(new)*, `EvidenceGraphModel.swift`, `EvidenceGraphView.swift`, `EvidenceGraphModelTests.swift`.
Do: move generations, confirmed cells, the patch and the write-or-revert (D-9, D-10); delete `commitDrag` and `moveSubject`, rewriting their eight test call sites.
Check: the graph suites pass, `failedOlderDragDoesNotRevertNewerMove`, `successfulOlderDragIsConfirmedWhenNewerFails`, `aMoveWaitsForTheLiveCells` and `moveSubjectPersistFailureRevertsAndToasts` included.

**STEP-6 — Locations**
Files: `EvidenceGraphLocations.swift` *(new)*, `EvidenceGraphModel.swift`, `EvidenceGraphView.swift`, `EvidenceCanvasCard.swift`, `EvidenceGraphModelTests.swift`.
Do: move the location functions (D-11); `performCardAction`, `completeConnectPair` and `namedActions(for:)` call `model.locations`.
Check: the graph suites pass.

**STEP-7 — Model extension files**
Files: `EvidenceGraphModel.swift`, `EvidenceGraphModel+Tools.swift`, `+Selection.swift`, `+Sheets.swift`, `+Moves.swift`, `+CardActions.swift` *(new)*.
Do: move members per §6 (D-13). Move code; do not rewrite it.
Check: the graph suites pass; `wc -l macos/App/Features/EvidenceGraph/EvidenceGraphModel.swift` is under 450.

**STEP-8 — View files**
Files: `EvidenceGraphView.swift`, `EvidenceCanvasInputMode.swift` and the six new view files in §6 macOS.
Do: move types per §6 macOS.
Check: `scripts/check-pr.sh` prints `check-pr: PASS`; the manual check (§10).

**STEP-9 — Docs**
Files: `docs/deployment-plan/spike-19/evidence-entry-on-cards.md` (line 17: `EvidenceGraphTool`, `artifact.openSelectedFile`; line 159: `EvidenceGraphSheet`'s bridge `.edit`; line 272: say the flags became the two enums), `deployment-plan.md` (line 64 and the S19-23 Context: `EvidenceGraphPositionWriter` is the position precedent; the S19-20 Ships line: `EvidenceGraphPositionWriter.patchAndPersist`), `docs/ideas/graph-canvas-second-host.md` (the selection section says `GraphCanvasSelection` exists; group drag's write and keys stay), `completed.md`, the map row, this plan (status).
Do: per the Definition of done.
Check: links resolve; the sweep finds no hit.

Commits: one per step. The subject is one full imperative sentence ending in a period ("Store the armed graph tool as one enum.").

## 8. Tests

| ID | Layer | File · test | Case: input → expected | Covers |
| --- | --- | --- | --- | --- |
| T-1 | Swift | `EvidenceGraphToolTests.swift` `togglingArmsSwitchesAndDisarms` *(new)* | nil→`.place(.person)` = `.place(.person)`; same again = nil; `.place(.person)`→`.place(.event)` = `.place(.event)`; `.connect(origin: "p1")`→`.connect(origin: nil)` = nil; `.select`→`.place(.place)` = `.place(.place)`; `isCiteTool` true for place and connect, false for select | AC-1.2, AC-1.3, D-12 |
| T-2 | Swift | `GraphCanvasSelectionTests.swift` `selectionRules` *(new)* | `select("a")` then `activate("a")`, `select("b")` → ids {b}, activated nil; `toggle("c", within: {b,c})` → {b,c}, `single` nil; `finishMarquee({d}, additive: true, within: {b,c,d})` → {b,c,d}; `replace({x,b}, within: {b})` → {b}; `remove("b")` with b activated → activated nil; `dragSet(anchor: "c", order: [b,c,d])` with {b,c} → [c,b]; anchor `d` unselected → [d], ids {d} | AC-1.9, D-3 |
| T-3 | Swift | `EvidenceGraphModelTests.swift` `inputModeProjectsToolShiftAndSheet` *(new)* | nil + Shift → `.selecting`; `.connect` + Shift → `.connecting`; `.place(.person)` + sheet → `.idle` | AC-1.4, AC-1.5 |
| T-4 | Swift | `EvidenceGraphSheetTests.swift` `copyFollowsTheCase` *(new)* | Compared as `L10n.string(_:)`: `.create(.event, …)` → Event `graphAddTitle`, `createConfirm`, `evidenceGraph.create`, badge `.event`; `.edit(_, .primary(.person), _)` → Person `graphEditTitle`, `editConfirm`, `evidenceGraph.edit`; `.edit(_, .bridge(k), _)` → `k`'s `editTitle`, `isBridge`, badge nil; a form whose draft equals its baseline is not dirty | AC-1.7, D-4, D-7 |
| T-5 | Swift | `EvidenceGraphModelTests.swift` `aSheetBlocksTheOther` *(new)* | create open → `beginEdit("p1")` leaves `.create`; edit open → `beginCreate(at:)` leaves `.edit` | AC-1.6 |
| T-6 | Swift | `EvidenceGraphModelTests.swift` `inputModePlacingWhenArmedIdleWhenCreating` (updated) | Click at (130, 70) with Person armed → `.create(.person, at: snapped cell, form:)`, tool still `.place(.person)` | AC-1.5, D-4 |
| T-7 | Swift | the graph suites (existing) | Every test, read through the new paths → passes, asserting the same facts | AC-1.1 |
| T-8 | Swift | `EvidenceGraphModelTests.swift` `deleteUncitedSubjectSucceeds` (updated) | Select and activate the subject, delete it → `selection.ids` lacks it, `selection.activated` nil | AC-1.9 |

Must stay green: everything `scripts/check-pr.sh` runs.

## 9. Definition of done

```
- [ ] Every AC in §2 is true: test name or manual check line for each
- [ ] Every T-# in §8 exists and passes
- [ ] scripts/check-pr.sh prints check-pr: PASS (gofmt, go vet, go test, Xcode tests with no Swift warning, catalog and plan-doc checks)
- [ ] No Out line was implemented; no code outside §4 / §6 was refactored
- [ ] New user-facing copy is in L10n + Localizable.xcstrings; no stale strings left (none expected)
- [ ] Sweep: rg -w 'armedKind|armedConnect|armedSelect|connectOriginID|selectedSubjectIDs|activatedSubjectID|isCreating|editingPrimaryKind|editingBridgeKind|isSheetPresented|isEditingBridge|createDialogTitle|editDialogTitle|sheetConfirmLabel|lastPositionWrite|pendingGridX|commitDrag|moveSubject|PositionWrite|applyPositionPatch|persistPositions|persistPositionOrRevert|bumpPositionGeneration|SubjectMove' macos .agents .cursor/rules docs → hits only in `docs/deployment-plan/spike-18/` (a closed spike's record), this plan and `*.review.md` logs; scripts/check-guidance-names.py passes
- [ ] Every row of **Rules this plan bends** has the user's answer, and its rule is updated (none)
- [ ] UI matches today's; no new kit primitive
- [ ] Version bump as the header says (VERSION, core/version.go, MARKETING_VERSION together): the next patch over main
- [ ] This plan: Status → Landed in #N (date); a Landed note lists every difference from the plan
- [ ] deployment-plan.md: map row status; completed.md: one short paragraph of what shipped
- [ ] Brief moved to design/archive/ (none: not gated)
- [ ] Domain doc updated if a rule in docs/*.md changed: none expected
- [ ] PR description: what shipped, AC evidence, deviations, manual check
```

## 10. Manual check

On the dogfood Source's graph (110 Subjects):

1. Arm Person, then Event, then Connect, then press Escape. The crosshair shows throughout and the arrow cursor is back after Escape (AC-1.8).
2. Arm Person and click the canvas. The Add Person sheet opens with one Person badge; Save creates the card at the clicked cell and disarms.
3. Select a Person card and press Return. The edit sheet shows its label; Cancel closes it. Open a bridge card's Edit: Description only.
4. Connect a Person to an Event. The composer opens on the pair; Back returns to the graph.
5. Arm Select and drag a rectangle over three cards; drag them; press an arrow key. They move and stay after Back and return.
6. Promote a card, then Unpromote it; delete a selected uncited card through its confirm.
7. Switch the header's file and press Open. The file opens in its app. Narrow the window: the header's buttons turn to glyphs as before.

## 11. Risks and stop conditions

| Risk | Mitigation |
| --- | --- |
| A moved guard is lost, letting two sheets or a sheet and a tool mix | Guards move with their functions (D-5); T-5 and the existing sheet tests |
| The palette or document follows a property it did not | `tool` changes only on toggles and picks; hover stays apart (D-1) |
| The header's measured width changes when the picker becomes its own view | Manual check 7 |

**Stop and report if:**

- A test has to assert a different fact, not the same fact through a new path, to pass.
- A Step needs a `private` member reachable from another file beyond those D-13 names.
- `EvidenceGraphModel.swift` cannot get under 450 lines without moving the graph read out of it.
- `EvidenceSubjectCard.swift`, `EvidenceBridgeCard.swift`, `EvidenceCardView.swift` or `EvidenceCardLayout.swift` must change (S19-02's files).

## 12. Open questions

None.

## 13. PR

**Title:** S19-01 — The graph model and view split by concern
**Body:** objective in one sentence; what shipped against US-1; AC evidence; deviations from the plan; manual check; `Plan: docs/deployment-plan/spike-19/prs/S19-01-graph-model-split.md`.
