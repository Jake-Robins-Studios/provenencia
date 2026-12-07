# S19-01 — The graph model and view split by concern

**Status:** Draft
**Spike / slice:** Spike 19 · Slice 1 — Foundations
**Map row:** [`../deployment-plan.md`](../deployment-plan.md#pr-map)
**Brief:** — (no chrome change: a refactor; every view draws what it draws today)
**Board:** —
**Depends on:** —
**Blocks:** S19-02, S19-06
**Branch:** `s19-01-graph-model-split`
**Version bump:** patch — a behavior-preserving rework of a shipped feature ([`docs/versioning.md`](../../../versioning.md))
**Skills to load:** [`add-swift-test`](../../../../.agents/skills/add-swift-test/SKILL.md)
**Rules that bind:** `.cursor/rules/macos-client.mdc`, `.cursor/rules/swift-tests.mdc`
**Context:** [feature §8 "Existing code is in scope"](../evidence-entry-on-cards.md#8-an-appkit-component-library-for-the-canvas); working rules: "Refactor before building", "The selected Citation is UI state, remembered per Artifact", "The canvas's focus model owns the cards"
**Planned:** 2026-12-07 against `main` @ `a380974`
**Review:** — (not reviewed yet)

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

The Evidence graph behaves exactly as it does today, but its model and view are split by job, so the spike's later PRs each add to one part instead of to two 1,200–1,400-line files. The armed tool becomes one enum and the open card sheet becomes one enum, replacing seven loose flags whose exclusivity is kept by hand today ([feature §8](../evidence-entry-on-cards.md#8-an-appkit-component-library-for-the-canvas)).

**Why now.** S19-06 adds the Citations control and the selected Citation, S19-08 to S19-15 add sheets, and S19-18 adds the focus model. Each needs a home that is not the current model's body.

**What stays.** Every pointer, key, sheet, toast, callout, navigation and write path; every accessibility identifier and label; every L10n key. `EvidenceCanvasInputMode` stays the canvas's projection. `DeleteImpactFlow` and `UnpromoteFlow` stay the flows they are.

## 2. User stories

**US-1.** As a researcher, the graph behaves as before: arm and place each kind, Connect, Select, open and save a card's sheet, Promote, Open a file, Back.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-1.1 | Every test in `EvidenceGraphModelTests` and the other `EvidenceGraph*Tests` | Passes asserting the same facts; only the paths it reads through change (`isCreating == false` becomes `sheet == nil`) |
| AC-1.2 | Place armed for Person; press Event in the palette | Place is armed for Event; Connect and Select are off; the hover cell is cleared |
| AC-1.3 | Connect armed with origin `p1`; press Connect | No tool armed; origin cleared |
| AC-1.4 | No tool armed, Shift held | Input mode `.selecting`; Connect armed and Shift held → `.connecting` |
| AC-1.5 | Place armed for Person; click the canvas at grid point (130, 70) | Sheet `.create(.person, at:)` with the snapped cell; input mode `.idle`; Place stays armed |
| AC-1.6 | Create sheet open; `beginEdit(subjectID: "p1")` | Nothing changes: the create sheet stays |
| AC-1.7 | Edit sheet open on bridge `b1` | Title is the bridge kind's `editTitle`; the form shows Description only; confirm is "Save" (`editConfirm`) |
| AC-1.8 | Arm Place, switch to Connect, switch to Event, disarm | The crosshair shows from the first arm to the disarm, and the arrow cursor is back after it |

## 3. Scope

| In | Covered by |
| --- | --- |
| `EvidenceGraphTool` replaces `armedKind`, `armedConnect`, `armedSelect`, `connectOriginID` | STEP-1, AC-1.2 to AC-1.4, AC-1.8 |
| `EvidenceGraphSheet` replaces `isCreating`, `editingSubjectID`, `editingPrimaryKind`, `editingBridgeKind`, `pendingGridX`, `pendingGridY` and the three title functions | STEP-2, AC-1.5 to AC-1.7 |
| The file row's state moves to `EvidenceGraphArtifactModel` | STEP-3, AC-1.1 |
| Position writes move to `EvidenceGraphPositionWriter` | STEP-4, AC-1.1 |
| Place locations move to `EvidenceGraphLocations` | STEP-5, AC-1.1 |
| The model's remaining jobs move to extension files | STEP-6, AC-1.1 |
| `EvidenceGraphView.swift` splits into four files | STEP-7, manual check |
| Docs that name a moved or removed symbol | STEP-8 |

| Out | Home |
| --- | --- |
| The card's layout and paint | S19-02 |
| Removing the bridge edit sheet (`.edit` with a bridge kind) | S19-15 |
| The selected Citation and the Citations control | S19-06 |
| The focus model; a pure `GraphCanvasSelection` value | S19-18; [`docs/ideas/graph-canvas-second-host.md`](../../../ideas/graph-canvas-second-host.md) |
| Folding `DeleteImpactFlow` and `UnpromoteFlow` into the sheet enum | not planned: shared recipe flows with their own presenters (`pvDeleteImpact`, `unpromoteConfirm`) |
| Any change a researcher can see | not planned (working rule "Refactor before building") |

## 4. Current state

| Area | Where | Today |
| --- | --- | --- |
| Model | `macos/App/Features/EvidenceGraph/EvidenceGraphModel.swift` `EvidenceGraphModel` (1,407 lines) | Holds the graph read, files row, tools, sheets, selection, keys, card actions, Promote and Unpromote, composer locations and position writes in one class body |
| Tool flags | same, `armedKind`, `armedConnect`, `armedSelect`, `connectOriginID` | Kept exclusive by hand in `toggleArm`, `toggleConnect`, `toggleSelect`, `disarmCiteTools`, `clearConnectState` |
| Sheet flags | same, `isCreating`, `editingSubjectID`, `editingPrimaryKind`, `editingBridgeKind`, `pendingGridX/Y`; `isSheetPresented`, `isEditingBridge`, `createDialogTitle()`, `editDialogTitle()`, `sheetConfirmLabel()`, `formSheetBaseline` | Create reads its kind from `armedKind` at confirm time (`confirmPrimaryCreate`) |
| Files row | same, `selectedFileArtifactID`, `fileOpenError`, `isOpeningFile`, `openObject`, `fileRows`, `resolvedFileArtifactID`, `citationCount(for:)`, `selectFile`, `openSelectedFile` | Self-contained job inside the model; S19-06 grows it |
| Positions | same, `positionGeneration`, `confirmedPositions`, `lastPositionWrite`, `snapAndPatch`, `persistPositions`, `bumpPositionGeneration`, `applyPositionPatch`, `persistPositionOrRevert` | Private state any extension file could not reach |
| Locations | same, `composerLocation(for:)`, `composerLocation(for:citationID:observationID:artifactID:)`, `composerLocation(forObservationID:subjectID:)`, `composerLocationForBridgeCitation`, `connectComposerLocation`, `promoteLocation`, `promoteAllLocation`, `openHandle`, `sourcePageLocation` | Pure functions of the snapshot, written as model methods |
| Projection | `EvidenceCanvasInputMode.swift` `EvidenceGraphModel.inputMode`, `canvasNotice` | Reads the flags |
| Palette | `EvidenceGraphPalette.swift` `kindTool`, `connectTool` | Reads `armedKind`, `armedConnect` |
| Cursor | `EvidenceGraphView.swift` `EvidenceGraphView.body` | Two `onChange`s push the crosshair on each `armedKind` and `armedConnect` change, so switching tools pushes again with no matching pop |
| View | `EvidenceGraphView.swift` (1,216 lines): `EvidenceGraphContent`, `EvidenceGraphCreateForm`, `EvidenceGraphHeader`, `EvidenceGraphFileMenuRow`, `EvidenceGraphDocument`, `EvidenceGraphDocumentBody`, `EvidenceGraphDragCanvasSize`, `EvidenceGraphMarquee`, `EvidenceGraphRowMarksLegend`, `EvidenceLegendConflictMark`, `EvidenceGraphHitRefresh` | One file; `EvidenceGraphCreateForm` repeats its kind badge twice |
| Tests | `macos/ProvenenciaTests/EvidenceGraphModelTests.swift` (2,873 lines) | Sets `armedConnect`, `armedKind`, `armedSelect` directly (lines 185, 1252, 1256, 2711, 2735) and reads every name above |

**Precedent.** `CitationComposerModel` (`macos/App/Features/CitationComposer/`): one optional enum for what is presented (`ComposerPresented`, `presented`, `show(_:)`) and extension files per concern (`CitationComposerModel+Authoring.swift`, `+Depiction`, `+Metadata`). Copy the one-enum shape and the `Model+Concern.swift` file naming; do not copy `returnTo:` stacking, which the graph has no use for.

## 5. Decisions

| ID | Decision | Why | Rejected |
| --- | --- | --- | --- |
| D-1 | The tool is `var tool: EvidenceGraphTool?`, with the connect origin in its case. Hover (`hoverGridX`, `hoverGridY`, `connectHoverPoint`) stays outside it | The origin only exists while Connect is armed; hover changes every pointer move, and the palette and cursor must not follow it | Hover in the cases — re-renders the palette per move |
| D-2 | `tool` is a plain `var`, as the flags were; app code writes it only through the model's toggles | Tests arm a no-Artifact model directly (line 1252) | `private(set)` — those tests need a toggle that bypasses `canCite` |
| D-3 | The sheet is `var sheet: EvidenceGraphSheet?`. Create carries its kind and cell; `confirmPrimaryCreate` reads the kind from the sheet. Place stays armed while the sheet is open, as today | One source of truth for what the form saves | Reading `tool` at confirm — two states to keep in step |
| D-4 | The form's title, confirm label, identifier prefix and field order are computed on `EvidenceGraphSheet`. With no sheet, the view's title falls back to Person's `graphAddTitle`, as `createDialogTitle()` does today during the dismiss | Pure and testable; one switch per case | Keeping them on the model |
| D-5 | Later sheets (value, picture, Move, Connect, row Delete) become `EvidenceGraphSheet` cases, each with its own presenter bound to its case; the create/edit form binds to `sheet?.isCardForm` | The map's home for the spike's sheets | One presenter switching on every case — sheets differ in recipe |
| D-6 | The files row becomes `EvidenceGraphArtifactModel`, an `@Observable` class the model owns as `let artifact` | Its own state and async Open; S19-06's Artifact switcher and per-Artifact Citation selection land in it | Extension file — its `private(set) isOpeningFile` must stay private |
| D-7 | Position writes become `EvidenceGraphPositionWriter`, a non-observable class the model owns as `let positions`; drag and arrow entry points stay on the model | Generations and confirmed cells stay private; S19-20 changes it alone | Extension file — its state would turn internal |
| D-8 | Locations become `EvidenceGraphLocations`, a struct built per call by `model.locations` from the current snapshot, ids, Source title, name orders and `canCite` | Pure; S19-07's composer entries add methods to it | Methods on the model |
| D-9 | The rest of the model splits into extension files: `+Tools`, `+Sheets`, `+Moves`, `+CardActions`. The main file keeps the graph read, stored state and selection (selection's `private(set)` setters need its file). A private helper an extension calls (`currentSnapshot()`, `primary(in:id:)`, the query keys) becomes internal. `pendingComposerHandoff` and `groupDragIDs` become plain `var` | Swift extensions cannot hold stored state or see `private` across files | Sub-objects for tools and sheets — they write selection and each other |
| D-10 | `confirmPendingImpact` calls `deselect(id:)` *(new, main file)* instead of writing `selectedSubjectIDs` | Keeps the selection's setter private | — |
| D-11 | The crosshair follows one Bool, `tool?.showsCrosshair` (Place or Connect): push on false→true, pop on true→false, pop on disappear if true | One push per arm; switching tools leaves the stack balanced | Two `onChange`s, as today |
| D-12 | No forwarding properties: every call site, tests included, reads the new path (`model.artifact.fileOpenError`, `model.locations.promoteLocation(for:)`, `model.positions.lastWrite`) | One home per name | Forwarders — two names for one thing |
| D-13 | The view splits into `EvidenceGraphView.swift` (root and `EvidenceGraphContent`), `EvidenceGraphHeader.swift`, `EvidenceGraphCreateForm.swift`, `EvidenceGraphDocument.swift`, `EvidenceGraphCanvasNotices.swift`; moved types drop `private` to internal | One file per region; S19-06's control is a sibling file | — |

**Rules this plan bends.** None.

## 6. Design

### Codebase fit

| New *(this PR adds)* | Kind | Closest existing | Why not reuse or extend it |
| --- | --- | --- | --- |
| `EvidenceGraphTool` *(new)* in `EvidenceGraphTool.swift` | enum | `EvidenceCanvasInputMode` | That is the projection with Shift and the sheet; the tool is what the palette armed |
| `EvidenceGraphSheet`, `EvidenceGraphSheet.CardKind` *(new)* in `EvidenceGraphSheet.swift` | enum | `CitationComposerModel.ComposerPresented` | Composer-private; the graph's cases differ |
| `EvidenceGraphArtifactModel` *(new)* in `EvidenceGraphArtifactModel.swift` | class | `EvidenceGraphFiles` (pure rules) | It stays the pure rules the class calls |
| `EvidenceGraphPositionWriter` *(new)* in `EvidenceGraphPositionWriter.swift` | class | the model's position helpers | They move into it |
| `EvidenceGraphLocations` *(new)* in `EvidenceGraphLocations.swift` | struct | `WorkspaceLocationLabels` | That names places; this builds them from a graph |
| `EvidenceGraphModel+Tools.swift`, `+Sheets.swift`, `+Moves.swift`, `+CardActions.swift` *(new)* | files | `CitationComposerModel+Authoring.swift` | Same pattern |
| `EvidenceGraphHeader.swift`, `EvidenceGraphCreateForm.swift`, `EvidenceGraphDocument.swift`, `EvidenceGraphCanvasNotices.swift` *(new)* | files | `EvidenceGraphPalette.swift` | Same pattern |
| `deselect(id:)` *(new)* | func | `selectSubject(id:)` | That replaces the selection |
| `EvidenceGraphToolTests.swift`, `EvidenceGraphSheetTests.swift` *(new)* | tests | `EvidenceGraphPlacementTests.swift` | Pure-type tests, as there |

Signatures:

```swift
enum EvidenceGraphTool: Equatable {
    case place(EvidencePrimaryKind)
    case connect(origin: String?)
    case select
    var placingKind: EvidencePrimaryKind? { get }
    var connectOrigin: String? { get }
    var isCiteTool: Bool { get }      // place or connect
    var showsCrosshair: Bool { get }  // == isCiteTool
    /// nil when `next` is the tool already armed (a place of the same kind, any connect, select); else `next`.
    static func toggling(_ current: EvidenceGraphTool?, to next: EvidenceGraphTool) -> EvidenceGraphTool?
}

enum EvidenceGraphSheet: Equatable {
    enum CardKind: Equatable { case primary(EvidencePrimaryKind), bridge(EvidenceBridgeKind) }
    case create(EvidencePrimaryKind, at: CatalogGridCell)
    case edit(subjectID: String, kind: CardKind)
    var isCardForm: Bool { get }                       // create or edit
    var editingSubjectID: String? { get }
    var badgeKind: EvidencePrimaryKind? { get }        // create kind, or edited primary kind
    var isBridge: Bool { get }
    var title: LocalizedStringResource { get }         // graphAddTitle / graphEditTitle / bridge editTitle
    var confirmLabel: LocalizedStringResource { get }  // createConfirm / editConfirm
    var identifierPrefix: String { get }               // "evidenceGraph.create" / "evidenceGraph.edit"
}

@MainActor @Observable final class EvidenceGraphArtifactModel {
    init(graphID: String, sourceID: String, session: WorkspaceSession)
    var selectedFileArtifactID: String
    var fileOpenError: String?
    private(set) var isOpeningFile: Bool
    var openObject: @MainActor (String, String) async -> ProjectFiles.ObjectRefusal?
    var fileRows: [EvidenceGraphFiles.Row] { get }
    var resolvedFileArtifactID: String { get }
    func citationCount(for artifactID: String) -> Int
    func selectFile(_ id: String)
    func openSelectedFile() async
}

@MainActor final class EvidenceGraphPositionWriter {
    struct Move { var subjectID: String; var from: CatalogGridCell; var to: CatalogGridCell }
    init(session: WorkspaceSession, store: any GenealogyStore, positionsKey: CatalogQueryKey)
    private(set) var lastWrite: Task<Void, Never>?
    func patchAndPersist(_ moves: [Move])          // patches each now; one task writes in order
    func patchAndWait(_ move: Move) async -> Bool  // `moveSubject`'s path
}

struct EvidenceGraphLocations {
    // init(snapshot: EvidenceGraphSnapshot?, graphID:, sourceID:, sourceTitle: String?, orders: NameFormatOrders, canCite: Bool)
    // methods keep today's names and signatures: composerLocation(for:), composerLocation(for:citationID:observationID:artifactID:),
    // composerLocation(forObservationID:subjectID:), composerLocationForBridgeCitation(subjectID:),
    // connectComposerLocation(…), promoteLocation(for:), promoteAllLocation(), openHandle(subjectID:), sourcePageLocation(title:ref:)
}
```

`EvidenceGraphPositionWriter` takes the from-cell in `Move`, so it records the confirmed cell the first time a card moves as `bumpPositionGeneration` does today via `gridCell(for:)`.

**Where each model member goes**

| File | Members |
| --- | --- |
| `EvidenceGraphModel.swift` | `init`, ids, `session`, `store`, every stored property, the query keys, `prepare`, `takeOpeningSubject`, read errors and `readGraphAgain`, `displaySnapshot`, `displayText`, `currentSnapshot`, `primary(in:id:)`, `canCite`, `graphIsGone`, `connectRules`, `connectRulesError`, `typeIDByKind`, `typeLabelByKind`, `paletteKinds`, `sourceTitle`, `sourceRef`, `locations`, selection (`selectSubject`, `replacePrimarySelection`, `setShiftSelectHeld`, `toggleSubjectInSelection`, `finishRectangleSelection`, `activateSubject`, `deactivateSubject`, `deselect`), `Key`, `KeyEffect`, `handleKey` |
| `+Tools` | `toggleArm`, `toggleConnect`, `toggleSelect`, `disarm`, `disarmCiteTools`, hover updates, `ghostPlacedSubject`, `handleConnectPick` (both), `completeConnectPair`, `consumeComposerHandoff`, `toolAccessibilityLabel`, `canvasAccessibilityLabel`, `connectArmedHint` |
| `+Sheets` | `beginCreate`, `beginEdit`, `cancelSheet`, `cancelEdit`, `cancelCreate`, `confirmCreate`, `confirmEdit`, `confirmPrimaryCreate`, `formSheetIsDirty`, `formSheetBaseline` |
| `+Moves` | `allowsCardMoves`, `gridCell(for:)`, `beginGroupDrag`, `commitDrag`, `commitGroupDrag`, `moveSubject`, `moveSubjects` |
| `+CardActions` | `performCardAction`, `beginDelete`, `confirmPendingImpact`, `beginUnpromote` |

**Builds on.** The `Model+Concern.swift` pattern; `EvidenceCanvasInputMode` as the projection; `EvidenceGraphFiles` as pure rules.
**Deletes.** `armedKind`, `armedConnect`, `armedSelect`, `connectOriginID`, `clearConnectState`, `isCreating`, `editingSubjectID`, `editingPrimaryKind`, `editingBridgeKind`, `pendingGridX`, `pendingGridY`, `isSheetPresented`, `isEditingBridge`, `createDialogTitle()`, `editDialogTitle()`, `sheetConfirmLabel()`, `lastPositionWrite` and the moved file, position and location members on `EvidenceGraphModel`; the second kind badge in `EvidenceGraphCreateForm`; the two cursor `onChange`s.
**Next adds.** S19-06 puts the selected Citation per Artifact in `EvidenceGraphArtifactModel` and its control in a sibling view file in `canvasPane`'s overlay; S19-07 adds composer entries to `EvidenceGraphLocations`; S19-11 to S19-15 add `EvidenceGraphSheet` cases; S19-15 deletes `CardKind.bridge`; S19-18 puts the focus model beside the selection in `EvidenceGraphModel.swift`; S19-20 changes `EvidenceGraphPositionWriter`; S19-21's ghost card arms `.place` and drives the hover cell; S19-22's menu calls the `+Tools` toggles.

### Reach

None — no new path into existing code, no new state reachable.

### Scale

None — no write, list or loop changes; position writes keep one task per move in order.

### Edges

- **Assumptions.** The tools are exclusive (now by type); Connect's origin is nil when Connect is not armed (now by type); a sheet blocks every key and pointer mode (`inputMode` returns `.idle` while `sheet != nil`). T-1, T-3 and the existing `escapeDisarmsConnect`, `selectAndTheCiteToolsDisarmEachOther` hold them.
- **Neighbors.** Toggling Connect with an origin set disarms (AC-1.3); toggling Place for another kind switches (AC-1.2); Select toggles off without touching Place or Connect, which it cannot be armed beside. `finishRectangleSelection` clears the tool only when it is `.select`.
- **Removed inputs.** A subject deleted while selected leaves the selection and activation through `deselect(id:)`, as today.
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
| Create/edit form | `EvidenceGraphCreateForm` | `EvidenceGraphCreateForm.swift` | One badge from `model.sheet?.badgeKind`; field order from `sheet?.isBridge` |
| Form dialog | `pvFormDialog` | `EvidenceGraphView.swift` | `isPresented` from `model.sheet?.isCardForm == true`; copy from the sheet (D-4) |
| Notices | `readErrorCallout`, `noArtifactCallout`, `armedBanner`, `EvidenceGraphRowMarksLegend`, `EvidenceLegendConflictMark` | `EvidenceGraphCanvasNotices.swift` | As `View` extensions or small structs taking `model` and `navigation` |

States, accessibility and identifiers are unchanged.

### Strings

None — no copy added, removed or re-scoped.

## 7. Steps

Test command, with `-only-testing:` once per suite a step names: `xcodebuild test -project macos/Provenencia.xcodeproj -scheme Provenencia -destination 'platform=macOS' -only-testing:ProvenenciaTests/<Suite>` for each suite named.

**STEP-1 — One tool enum**
Files: `EvidenceGraphTool.swift` *(new)*, `EvidenceGraphModel.swift`, `EvidenceCanvasInputMode.swift`, `EvidenceGraphPalette.swift`, `EvidenceGraphView.swift`, `EvidenceGraphModelTests.swift`, `EvidenceGraphToolTests.swift` *(new)*. Skill: `add-swift-test`.
Do: add the enum; replace the four flags with `tool` (D-1, D-2), rewriting the toggles with `toggling`; `inputMode`, `canvasNotice`, `handleKey`, `finishRectangleSelection`, the palette, the rubber band and the card state read `tool`; the cursor follows D-11. Tests set and read `tool`.
Check: `EvidenceGraphToolTests` and `EvidenceGraphModelTests` pass.

**STEP-2 — One sheet enum**
Files: `EvidenceGraphSheet.swift` *(new)*, `EvidenceGraphModel.swift`, `EvidenceCanvasInputMode.swift`, `EvidenceGraphView.swift`, `EvidenceGraphModelTests.swift`, `EvidenceGraphSheetTests.swift` *(new)*.
Do: add the enum; replace the sheet flags (D-3); move the copy onto the sheet (D-4); the form shows one badge. Keep each guard (`!isSaving`, one sheet at a time, `canCite`) where it is.
Check: `EvidenceGraphSheetTests` and `EvidenceGraphModelTests` pass.

**STEP-3 — The Artifact model**
Files: `EvidenceGraphArtifactModel.swift` *(new)*, `EvidenceGraphModel.swift`, `EvidenceCanvasInputMode.swift`, `EvidenceGraphView.swift`, `EvidenceGraphModelTests.swift`.
Do: move the files row's state and methods (D-6). `toggleArm`, `toggleConnect` and `toggleSelect` clear `artifact.fileOpenError`; `canvasNotice` reads `artifact`.
Check: `EvidenceGraphModelTests` passes.

**STEP-4 — The position writer**
Files: `EvidenceGraphPositionWriter.swift` *(new)*, `EvidenceGraphModel.swift`, `EvidenceGraphModelTests.swift`.
Do: move generations, confirmed cells, the patch and the write-or-revert (D-7); `commitDrag`, `commitGroupDrag`, `moveSubject`, `moveSubjects` call it. Tests await `model.positions.lastWrite`.
Check: `EvidenceGraphModelTests` passes, `failedOlderDragDoesNotRevertNewerMove` and `successfulOlderDragIsConfirmedWhenNewerFails` included.

**STEP-5 — Locations**
Files: `EvidenceGraphLocations.swift` *(new)*, `EvidenceGraphModel.swift`, `EvidenceGraphView.swift`, `EvidenceGraphModelTests.swift`.
Do: move the location functions (D-8); `performCardAction`, `completeConnectPair`, the header and the no-Artifact callout call `model.locations`.
Check: `EvidenceGraphModelTests` passes.

**STEP-6 — Model extension files**
Files: `EvidenceGraphModel.swift`, `EvidenceGraphModel+Tools.swift`, `+Sheets.swift`, `+Moves.swift`, `+CardActions.swift` *(new)*.
Do: move members per the table in §6 (D-9, D-10). Move code; do not rewrite it.
Check: `EvidenceGraphModelTests` passes; `wc -l macos/App/Features/EvidenceGraph/EvidenceGraphModel.swift` is under 600.

**STEP-7 — View files**
Files: `EvidenceGraphView.swift`, `EvidenceGraphHeader.swift`, `EvidenceGraphCreateForm.swift`, `EvidenceGraphDocument.swift`, `EvidenceGraphCanvasNotices.swift` *(new)*.
Do: move types per D-13; `EvidenceGraphHitRefresh`, `EvidenceGraphDragCanvasSize` and `EvidenceGraphMarquee` go with the document; `EvidenceGraphFileMenuRow` and the width keys go with the header.
Check: `scripts/check-pr.sh` prints `check-pr: PASS`; the manual check (§10).

**STEP-8 — Docs**
Files: `docs/deployment-plan/spike-19/evidence-entry-on-cards.md` (line 17: the tool is `EvidenceGraphTool`; line 159: the bridge edit is `EvidenceGraphSheet`'s `.edit` with a bridge kind), `completed.md`, `deployment-plan.md` (map row), this plan (status).
Do: per the Definition of done.
Check: links resolve; the sweep in §9 finds no hit.

Commits: one per step. The subject is one full imperative sentence ending in a period ("Store the armed graph tool as one enum.").

## 8. Tests

| ID | Layer | File · test | Case: input → expected | Covers |
| --- | --- | --- | --- | --- |
| T-1 | Swift | `EvidenceGraphToolTests.swift` `togglingArmsSwitchesAndDisarms` *(new)* | nil→`.place(.person)` = `.place(.person)`; `.place(.person)`→`.place(.person)` = nil; `.place(.person)`→`.place(.event)` = `.place(.event)`; `.connect(origin: "p1")`→`.connect(origin: nil)` = nil; `.select`→`.place(.place)` = `.place(.place)` | AC-1.2, AC-1.3, D-1 |
| T-2 | Swift | `EvidenceGraphToolTests.swift` `crosshairIsForCiteTools` *(new)* | `.place`, `.connect` → true; `.select` → false | AC-1.8, D-11 |
| T-3 | Swift | `EvidenceGraphModelTests.swift` `inputModeProjectsToolShiftAndSheet` *(new)* | nil + Shift → `.selecting`; `.connect` + Shift → `.connecting`; `.place(.person)` + sheet open → `.idle` | AC-1.4, AC-1.5 |
| T-4 | Swift | `EvidenceGraphSheetTests.swift` `copyFollowsTheCase` *(new)* | `.create(.event, …)` → Event `graphAddTitle`, `createConfirm`, `evidenceGraph.create`, `badgeKind` `.event`; `.edit(_, .primary(.person))` → Person `graphEditTitle`, `editConfirm`, `evidenceGraph.edit`; `.edit(_, .bridge(k))` → `k`'s `editTitle`, `isBridge`, `badgeKind` nil | AC-1.7, D-4 |
| T-5 | Swift | `EvidenceGraphModelTests.swift` `aSheetBlocksTheOther` *(new)* | create open → `beginEdit("p1")` leaves `.create`; edit open → `beginCreate(at:)` leaves `.edit` | AC-1.6 |
| T-6 | Swift | `EvidenceGraphModelTests.swift` `inputModePlacingWhenArmedIdleWhenCreating` (updated) | Click at (130, 70) with Person armed → `sheet == .create(.person, at: snapped cell)`, tool still `.place(.person)` | AC-1.5, D-3 |
| T-7 | Swift | `EvidenceGraphModelTests.swift`, `EvidenceSubjectCardFooterTests.swift`, `EvidenceGraphSnapshotTests.swift` (existing) | Every test, read through the new paths → passes, asserting the same facts | AC-1.1 |

Must stay green: everything `scripts/check-pr.sh` runs. Most likely to break: `EvidenceGraphModelTests`, `EvidenceSubjectCardFooterTests`, `EvidenceGraphSnapshotTests`.

## 9. Definition of done

```
- [ ] Every AC in §2 is true: test name or manual check line for each
- [ ] Every T-# in §8 exists and passes
- [ ] scripts/check-pr.sh prints check-pr: PASS (gofmt, go vet, go test, Xcode tests with no Swift warning, catalog and plan-doc checks)
- [ ] No Out line was implemented; no code outside §4 / §6 was refactored
- [ ] New user-facing copy is in L10n + Localizable.xcstrings; no stale strings left (none expected)
- [ ] Sweep: `rg 'armedKind|armedConnect|armedSelect|isCreating|editingSubjectID|editingPrimaryKind|editingBridgeKind|isSheetPresented|isEditingBridge|createDialogTitle|editDialogTitle|sheetConfirmLabel|lastPositionWrite|pendingGridX'` across `macos/`, `.agents/`, `.cursor/rules/`, `docs/*.md` and the Spike 19 feature doc has no hit outside this plan, the map and its review; `scripts/check-guidance-names.py` passes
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
2. Arm Person and click the canvas. The Add Person sheet opens with the Person badge; Save creates the card at the clicked cell and disarms.
3. Select a Person card and press Return. The edit sheet shows its label; Cancel closes it. Open a bridge card's Edit: Description only.
4. Connect a Person to an Event. The composer opens on the pair; Back returns to the graph.
5. Arm Select and drag a rectangle over three cards; drag them; press an arrow key. They move and stay after Back and return.
6. Promote a card, then Unpromote it; delete an uncited card through its confirm.
7. Switch the header's file and press Open. The file opens in its app.

## 11. Risks and stop conditions

| Risk | Mitigation |
| --- | --- |
| A moved guard is lost, letting two sheets or a sheet and a tool mix | Guards move with their functions unchanged; T-5 and the existing sheet tests |
| Observation tracking changes: the palette or document follows a property it did not | `tool` changes only on toggles and picks; hover stays apart (D-1) |
| `EvidenceGraphArtifactModel` reads the workspace key before `prepare` warms it | Same `queryHandle` reads as today; `fileRowsAreTheGraphsLinkedArtifacts` |

**Stop and report if:**

- A test has to assert a different fact, not the same fact through a new path, to pass.
- A Step needs a `private` member reachable from another file beyond those D-9 names.
- `EvidenceGraphModel.swift` cannot get under 600 lines without moving selection or the graph read out of it.
- `EvidenceSubjectCard`, `EvidenceBridgeCard` or `EvidenceCardView` must change (S19-02's files).

## 12. Open questions

None.

## 13. PR

**Title:** S19-01 — The graph model and view split by concern
**Body:** objective in one sentence; what shipped against US-1; AC evidence; deviations from the plan; manual check; `Plan: docs/deployment-plan/spike-19/prs/S19-01-graph-model-split.md`.
