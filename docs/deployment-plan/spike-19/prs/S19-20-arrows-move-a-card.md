# S19-20 — Arrows move a card

**Status:** Planned
**Spike / slice:** Spike 19 · Slice 5 — Keyboard
**Map row:** [`../deployment-plan.md`](../deployment-plan.md#pr-map)
**Brief:** [S19-D3](../design/S19-D3-card.md), board agreed 2026-12-10. Ships CD-26, with the user's changes of 2026-12-18 (D-3, D-8)
**Board:** the Evidence graph board, https://claude.ai/artifact/VTZV29RdLdoNapYLDiEEZd, file Cards, frame `cd-13` ("Focus and move"), panel 4 ("Mid-move"). Panel 4 in words: § 6 macOS
**Depends on:** S19-18 ([#1327](https://github.com/Jake-Robins-Studios/provenencia/pull/1327)), landed; S19-D3 (board)
**Blocks:** —
**Branch:** `s19-20-arrows-move-a-card`
**Version bump:** minor — a new way to work the graph: moving a card from the keyboard ([`docs/versioning.md`](../../../versioning.md))
**Skills to load:** [`add-ui-component`](../../../../.agents/skills/add-ui-component/SKILL.md), [`add-localized-string`](../../../../.agents/skills/add-localized-string/SKILL.md), [`add-swift-test`](../../../../.agents/skills/add-swift-test/SKILL.md)
**Rules that bind:** `.cursor/rules/macos-client.mdc`, `.cursor/rules/swift-tests.mdc`, `.cursor/rules/design-system-layers.mdc`
**Context:** [feature §7](../evidence-entry-on-cards.md#7-keyboard-and-voiceover) ("Moving a card by keyboard"); [canvas README, Keys](../../../../macos/App/Features/GraphCanvas/README.md#keys); [canvas kit README](../../../../macos/App/Features/GraphCanvas/Kit/README.md); [S19-18](S19-18-tab-between-cards.md) (its Landed note); working rules "Tab moves the focus ring, not the selection", "The canvas's focus model owns the cards", "One brief covers the whole card"
**Planned:** 2026-12-18 against `main` @ `d67680c`
**Review:** [`S19-20-arrows-move-a-card.review.md`](S19-20-arrows-move-a-card.review.md) — Fits with changes · Ready with changes, round 2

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

With keyboard navigation on and a card focused, the arrows move that card one grid cell and Shift-arrows move it by its own width or height. The card shows lifted while it moves and its edges follow. A run of presses is one position write, made one second after the last press or as soon as another key, a drag or leaving the canvas ends the run.

**Why now.** Dogfood bar 9, on S19-18's focus. Today every press is a store write and Shift-arrows do nothing.

**What stays.** Tab, Return, Space and Escape keep S19-18's meanings. A mouse drag moves and writes as today; only its lifted look changes (D-8). The arrows' write path stays `EvidenceGraphPositionWriter`.

## 2. User stories

Keyboard navigation is on unless an AC says off. "The 3-card graph" is S19-18's fixture (`focusGraphModel`): John Henry Hale (Person, cell 2,2), Mary Ann Hale (Person, cell 9,2), 1880 census household (Event, cell 2,8). A Subject card is 264 pt wide; the grid spacing is 40 pt.

**US-1.** As a keyboard researcher, I move the focused card with the arrows so that I can lay out the graph without the mouse.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-1.1 | Mary Ann Hale focused, not selected; Right | She stands on 10,2; the selection is unchanged; the focus stays on her |
| AC-1.2 | Mary Ann Hale focused; John Henry Hale selected; Down | Only Mary Ann Hale moves, to 9,3 |
| AC-1.3 | Mary Ann Hale focused; Shift-Right; Shift-Down | 16,2 (264 / 40 rounded up: 7 cells); then down by her card's height in cells, rounded up |
| AC-1.4 | A connection card focused; Shift-Right | It moves by its width: 6 cells (232 / 40 rounded up) |
| AC-1.5 | Inside John Henry Hale (a part focused); Left | The card moves to 1,2; the part stays focused |
| AC-1.6 | Mary Ann Hale focused near the edge of the view; Right until she passes it | The camera follows her, at the same zoom |
| AC-1.7 | A card at the grid's limit cell; an arrow outward | It stays (today's clamp) |

**US-2.** As a researcher, a run of presses is one move, so that a quick layout does not write ten times.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-2.1 | Mary Ann Hale focused; Right ten times, then nothing for a second | One `setSubjectPosition`, 9,2 → 19,2 |
| AC-2.2 | Right three times, then Tab | One write, made at the Tab; the next card is focused |
| AC-2.3 | Right three times, then the canvas loses the keys (a click in the Citations control) | One write, made at once |
| AC-2.4 | Right three times, then the composer opens or the place closes | One write, made at once |
| AC-2.5 | Right three times, then a mouse drag of any card | The run's write is made before the drag's |
| AC-2.6 | Right, Left, then nothing for a second | No write: the card is back where the run began |
| AC-2.7 | Right three times; then Escape | One write at the Escape; Escape then deselects as today |
| AC-2.8 | Right three times on Mary Ann Hale; she is deleted before the second ends | No write for her |
| AC-2.9 | The run's write fails | The card returns to 9,2 and the existing position-failed toast (`positionPersistFailedTitle`) shows |
| AC-2.10 | Ten presses, then Back and Forward | The graph shows her on 19,2 |

**US-3.** As a researcher, I see and hear which card is moving.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-3.1 | A run open | The moving card is lifted (raised, about 82% opacity, a longer, darker shadow) and its edges follow it; it keeps its focus ring |
| AC-3.2 | The run ends | The card drops to its resting look |
| AC-3.3 | A mouse drag | The dragged cards show the same lifted look |
| AC-3.4 | VoiceOver on; the first Right of a run on the census household | VoiceOver says "Moving 1880 census household." once per run |

**US-4.** As a researcher without keyboard navigation, the arrows move my selection, written once per run.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-4.1 | Off; John and Mary selected; Right three times, then a second | Both move 3 cells; one write each |
| AC-4.2 | Off; John and Mary selected; Shift-Right | Both move 7 cells (the larger card's width) |
| AC-4.3 | Off; nothing selected; Right | Nothing moves; the key goes up the chain as today |

## 3. Scope

| In | Covered by |
| --- | --- |
| Shift-arrows reach the host | STEP-1, D-6 |
| What the arrows move: the focused card, else the selection | STEP-3, D-1, D-2 |
| The Shift step: the card's own size per axis | STEP-2, STEP-3, D-4 |
| The run: one write per card when it ends, and what ends it | STEP-4, STEP-5, D-3, D-5 |
| The camera follows the focused card | STEP-3, D-7 |
| The lifted look for a run and for a mouse drag (CD-26) | STEP-6, D-8, Manual check |
| VoiceOver says which card moves | STEP-6, D-9 |

| Out | Home |
| --- | --- |
| Moving the rest of the selection with the focused card | not planned: the focused card moves alone (user, 2026-12-18) |
| Return to drop and Escape to cancel a move | not planned: the move is modeless (user, 2026-12-18) |
| A keyboard way to add one card to a multi-selection | [evidence graph follow-ups](../../../ideas/evidence-graph-followups.md) |
| VoiceOver groups, labels and the board's other "VO" lines | S19-19 |
| A ghost card placed by keyboard | S19-21 |
| Writing an open run when the app quits | not planned: the last second of presses is lost, as a drag mid-write is today |

## 4. Current state

| Area | Where | Today |
| --- | --- | --- |
| Keys | `macos/App/Features/GraphCanvas/Kit/GraphCanvasKey.swift` `GraphCanvasKey(selector:)` | Maps `moveLeft:` … `moveDown:` to `.arrow(dx:dy:)`; Shift-arrows arrive as `moveLeftAndModifySelection:` and the like and are not mapped, so they go up the chain |
| Key policy | `macos/App/Features/EvidenceGraph/EvidenceGraphModel+Selection.swift` `handleKey(_:paletteHasFocus:)`, `.arrow` case, `KeyEffect.moves` | Moves every selected card one cell, from the snapshot's cells, focus ignored; no reveal |
| Move apply | `EvidenceGraphView.swift` `handleKey(_:)` → `EvidenceGraphModel+Moves.swift` `moveSubjects(_:)` | Calls `positions.patchAndPersist` per press: one store write per card per press |
| Writer | `EvidenceGraphPositionWriter.swift` `patchAndPersist(_:)`, `bumpGeneration`, `applyPatch`, `persistOrRevert`, `lastWrite` | Patches the positions key at once, writes in order, reverts a failed write unless a newer move started. Not `@Observable`; knows nothing of runs |
| Drag | `EvidenceGraphModel+Moves.swift` `beginGroupDrag`, `commitGroupDrag`; `EvidenceGraphDocument.swift` `wirePointer()` | A drop calls `patchAndPersist` |
| Card size | `EvidenceGraphModel.swift` `applyRequestedSubject()` (the two lines under "The painted card's frame, as a resting card"): `canvasCard(…, state: .resting, …)` then `EvidenceCardShape(card:).hitMap.cardFrame(origin:)` | Measures a card in the model, inline; nothing else in the model can read a card's height |
| Card state | `EvidenceCanvasCard.swift` `State.isDragging`; `EvidenceGraphDocument.swift` `cards` (from `pointer.draggingItemID`, `draggingPeerIDs`), `pushItems` (`isRaised`); `EvidenceCardView.swift` `paint()`, `outerRingWidth`, `cardShadow(…dragging:…)` | Only a pointer drag lifts a card |
| Lifted paint | `EvidenceCardView.swift` `paint()` (alpha 0.92 when dragging), `cardShadow(selected:live:dragging:…)` (dragging: black 0.1, radius 10, y 4) | Weaker than panel 4 |
| Focus | `EvidenceGraphModel+CardFocus.swift` `resolvedCardFocus`, `keysChanged(_:)`; `EvidenceGraphModel.focusRevealRequest` | The focus is by id, so a moved card keeps it; the reveal follows `focusRevealRequest` |
| Leaving the cards | `EvidenceGraphView.swift` `.onDisappear` (disarms cite tools) | Nothing about positions |
| Announcements | `macos/App/Platform/AccessibilityAnnouncement.swift` `post(_:priority:)` | Used by the card's open row |
| Cell math | `macos/App/Features/Catalog/Connect/EvidenceGraphPlacement.swift` `offsetCell(_:by:)`; `GraphCanvasGridMapping.defaultSpacing` (40) | Clamped steps |
| Tests | `macos/ProvenenciaTests/EvidenceGraphModelTests.swift` `arrowRequestsMoveOfSelectedSubject`, `arrowMovesEachSelectedSubject`, `moveSubjectsPatchesEachCellAndPersistsInOrder`, `arrowAtTheGridEdgeStays`, the generation tests near lines 940–1000; `groupModel()` (private, line 3226), `makeModel(store:)`; `EvidenceGraphCardFocusTests.swift`; `EvidenceGraphFocusFixtures.swift` `focusGraphModel`; `GraphCanvasInputTests.swift`; `EvidenceGraphKeyRoutingHostedTests.swift` `rig()`; `FakeStore.recordedCalls` (`"setSubjectPosition subjectID=… x,y"`) | Each arrow test expects one write per press |

**Precedent.** S19-01 ([#1193](https://github.com/Jake-Robins-Studios/provenencia/pull/1193)) D-9 made `EvidenceGraphPositionWriter` the one move path and named batching inside it as this PR's slot; copy its generation guard for the run. S19-18 ([#1327](https://github.com/Jake-Robins-Studios/provenencia/pull/1327)) for the focus reads and `focusRevealRequest`.

## 5. Decisions

| ID | Decision | Why | Rejected |
| --- | --- | --- | --- |
| D-1 | With a resolved focused card (`resolvedCardFocus.item`, entered or not), an arrow moves that card alone; with none, the selected cards as today (user, 2026-12-18) | Off keeps today's arrows | Moving the focused card's whole selection |
| D-2 | Moves need `allowsCardMoves`, as today; the moved card's selection and the focus do not change. A move whose clamped cell equals its start is dropped; an arrow with a card to move but no cell change is handled and starts nothing (no run, reveal or announcement) | Working rule "Tab moves the focus ring, not the selection"; AC-1.7 | — |
| D-3 | Modeless: no Return to drop, no Escape to cancel (user, 2026-12-18). Escape, Return and Tab end the run and then do what they do today | The map's scope | The board's modal line |
| D-4 | Shift-arrow steps by the card's resting width (left, right) or height (up, down), from `restingCardFrame(id:)`, divided by the grid spacing and rounded up (user, 2026-12-18). For the selection, the largest such step among the moved cards | The card clears its own old place | One fixed step |
| D-5 | The run lives in `EvidenceGraphPositionWriter`. A run move patches at once and bumps the card's generation. A press whose card set equals `runIDs` extends the run; any other set, and every `patchAndPersist`, ends it first. The run ends after `runSettle` (1 s) of quiet or at `endRun()`, and persists each card still placed (`isPlaced`) whose last `to` differs from its run start, through `persistOrRevert`. A click, a sheet or a selection change ends it by the quiet time | S19-01's named slot; one revert rule | A timer in the model |
| D-6 | `GraphCanvasKey.arrow` gains a stride: `case arrow(dx: Int, dy: Int, stride: Stride = .cell)`, `enum Stride { case cell, item }`; the kit maps the four `move…AndModifySelection:` selectors to `stride: .item`. The host decides what an item stride is | One arm resolves who moves; the stride sets the distance | A separate `.shiftArrow` case |
| D-7 | `KeyEffect` gains `followsFocus` *(new)*, true for a focused-card arrow; the view calls `model.moveSubjects(effect.moves, followsFocus:)`. In `moveSubjects`, the one site for D-7 and D-9: a run starts when `positions.runIDs` differs from the moves' ids before `moveInRun`; after it, with `followsFocus`, bump `focusRevealRequest`. The document's handler for that counter calls `publishHitTargets()` before `revealFocus`, so the reveal reads the moved frame | S19-18's reveal reads `pointer.hitTargets`, whose refresh `onChange` is declared after the reveal's | A main-actor hop for every reveal |
| D-8 | One lifted look for a run and a mouse drag (user, 2026-12-18): `State.isDragging` is renamed `isLifted` (and `cardShadow`'s `dragging:` `lifted:`), true for a pointer drag or `positions.runIDs`; lifted paints alpha 0.82 and the shadow in § 6, and keeps today's ring (`outerRingWidth`: 1 pt Subject, 2 pt connection). The focus ring stays on a moving card, painted after the alpha as today | CD-26 "as a mouse drag does"; the keyboard user must see where the keys are | Two moving looks; hiding the ring (panel 4 draws none) |
| D-9 | In `moveSubjects` (D-7), a run that starts with `followsFocus` speaks `L10n.EvidenceGraph.movingCard` with the card's `spokenName` *(new on `EvidenceCardText`: a Subject's label, else its ref; a connection's sentence)* from `displayText`, through the model's `announce`; a selection run says nothing. `deleteActionName` reads `spokenName` in place of its inline rule | Panel 4's VO line, without its Return and Escape clause (D-3); the name rule lives once | Announcing every press |
| D-10 | `restingCardFrame(id:) -> CGRect?` *(new, model)* holds the two measuring lines of `applyRequestedSubject`, which calls it; `cardStep` calls it too. The layout store stays the document's | One way for the model to measure a card | Moving `EvidenceCardLayoutStore` to the model; per-kind width constants |
| D-11 | `EvidenceGraphModel.init` gains `positionSleep: @escaping @MainActor (Duration) async -> Void` (default `Task.sleep`), passed to the writer's `LatestCall`; `makeModel`, `entryGraphModel` (a defaulted parameter) and `focusGraphModel` take it, and the run tests pass a `ManualSleep`. The writer's `isPlaced` is a `var` (default `{ _ in true }`) the model sets as the last line of its init: `positions.isPlaced = { [weak self] in self?.gridCell(for: $0) != nil }`. The model's `@ObservationIgnored var announce: @MainActor (String, Bool) -> Void` *(new, the entry controller's signature)* defaults to `AccessibilityAnnouncement.post(text, priority: .priority(danger:))`; the lazy `entry` is built with `announce: { [weak self] in self?.announce($0, $1) }`, so a test's recorder catches both | `self` cannot be captured before every stored property is set; one place the graph speaks | A lazy writer |
| D-12 | The quiet timer is a `LatestCall` the writer holds (`quiet`): `moveInRun` calls `quiet.fire(after: Self.runSettle) { [weak self] in self?.endRun() }`; `endRun()` calls `quiet.cancel()`, then persists and sets `lastWrite` to that write; a run with nothing to write leaves `lastWrite` as it was | [`macos-client-patterns.md` §2](../../../macos-client-patterns.md): a timer a restart or cancel drops holds a `LatestCall`, `ManualSleep` in tests | A hand-rolled `Task` and cancel |

**Rules this plan bends.** Panel 4's VO line says Return drops and Escape cancels → the move is modeless (user, 2026-12-18) → STEP-7 adds the answer to CD-26 in the brief. Panel 4 draws no focus ring → D-8 keeps it, so the keyboard user sees the focus; STEP-7 notes it on CD-26.

## 6. Design

### Codebase fit

| New *(this PR adds)* | Kind | Closest existing | Why not reuse or extend it |
| --- | --- | --- | --- |
| `GraphCanvasKey.Stride` *(new)*, `.arrow`'s `stride` | enum, field | `.arrow(dx:dy:)` | Extended (D-6) |
| `EvidenceGraphPositionWriter.moveInRun(_:)`, `endRun()`, `runIDs`, `runSettle` *(new)* | members | `patchAndPersist(_:)`, `lastWrite`, `LatestCall` | Its patch, generation, write and awaited task are reused; only the run is new |
| `EvidenceGraphPositionWriter.init(…, sleep:)`, `quiet`, `isPlaced` *(new)*; `EvidenceGraphModel.init(…, positionSleep:)` *(new param)* | init, var | `LatestCall(sleep:)` as `WorkspaceLeaveCheck` holds it | Tests fire the quiet time by hand; a deleted card is not written (AC-2.8) |
| `EvidenceGraphModel.restingCardFrame(id:)` *(new)* | func | `applyRequestedSubject()`'s inline measure | Extracted from it (D-10) |
| `EvidenceGraphModel.cardStep(for:dx:dy:)` *(new)*, in `EvidenceGraphModel+Moves.swift` | func | `EvidenceGraphPlacement.offsetCell` | Turns a Shift-arrow into cells per D-4 |
| `EvidenceGraphModel.leaveCards()` *(new)*, in `EvidenceGraphModel+Tools.swift` | func | `disarmCiteTools()` | `.onDisappear` calls this one method: disarm, then `positions.endRun()` |
| `EvidenceGraphModel.announce` *(new)*; `EvidenceCardText.spokenName` *(new)* | seam, field | `EvidenceCardEntryController.announce`; `deleteActionName`'s inline name | D-9, D-11 |
| `L10n.EvidenceGraph.movingCard(_:)` *(new)* | key | `subjectsRotor` | New spoken copy |
| `EvidenceGraphCardMoveTests.swift` *(new)* | tests | `EvidenceGraphCardFocusTests` | Runs and focused moves on `focusGraphModel` |

```swift
@MainActor @Observable
final class EvidenceGraphPositionWriter {
    nonisolated static let runSettle: Duration = .seconds(1)
    private(set) var runIDs: Set<String> = []          // the cards a run is moving; they paint lifted
    @ObservationIgnored var isPlaced: (String) -> Bool = { _ in true }   // D-11
    @ObservationIgnored private let quiet: LatestCall                   // D-12
    init(session:store:positionsKey:sleep: @escaping @MainActor (Duration) async -> Void = { try? await Task.sleep(for: $0) })
    func moveInRun(_ moves: [Move])    // ends a run of other ids first; keeps each id's first `from`; patches; restarts `quiet` (D-12)
    func endRun()                      // cancels the timer; persists per D-5; clears runIDs; sets lastWrite
    func patchAndPersist(_ moves: [Move])  // now calls endRun() first
}
```

`moveSubjects(_:)` calls `positions.moveInRun`. `handleKey` calls `positions.endRun()` first, before its switch, for every key but an arrow (Shift-Tab and unhandled keys included); `keysChanged(.lost)` calls it too; `.onDisappear` calls `leaveCards()`. A drag needs no call: `patchAndPersist` ends the run first.

**Builds on.** The writer's generation guard; `LatestCall`; S19-18's focus and reveal; `AccessibilityAnnouncement`.
**Deletes.** The one-write-per-press path in `moveSubjects`; `applyRequestedSubject`'s inline measure; `deleteActionName`'s inline name rule; the name `isDragging`; the dragging alpha 0.92 and shadow values.
**Next adds.** S19-21: a "tool armed → move the preview" target ahead of D-1's focused-card-else-selection in the one `.arrow` arm. S19-19: VoiceOver names read `spokenName`.

### Reach

| New path or state | Destination | Checked: resets on the new id · handles a missing referent · shows the state |
| --- | --- | --- |
| A run open while a card is deleted | `endRun()` | `isPlaced` drops it (AC-2.8) |
| A run open when the graph's model is dropped | `quiet` | A dropped writer drops its timer; `.onDisappear` → `leaveCards()` writes the run first, and is the guarantee |
| A drag during a run | `patchAndPersist` | Ends the run first (AC-2.5) |

### Scale

At the map's Scale (110 Subjects and their bridges): a press patches one cell and rebuilds the cards as today; ten presses make one write instead of ten; the Shift step measures one card.

### Edges

- **Assumptions.** `from` of each press is the patched cell (the snapshot reads the positions key at once), so the run's first `from` is its start. The generation guard assumes every patch of a card bumps it; run moves do. T-2.
- **Neighbors.** Right then Left: no write. A run on card A, then an arrow with B focused: A written, B's run begins. The quiet time restarts on every press. T-2, T-3.
- **Removed inputs.** A card deleted mid-run is not written; a failed write reverts to the last confirmed cell. T-2.
- **Real data.** None — no table drives it.
- **Untrusted size.** None — the cards are the snapshot's.

### Schema

None — no catalog change.

### Go core

None — Swift only.

### FFI

None — `setSubjectPosition` as today.

### macOS

| Building block | Component | Home | Notes |
| --- | --- | --- | --- |
| Lifted card | `EvidenceCardView` dragging paint | `EvidenceCardView.swift` | No new primitive |
| Focus ring on the moving card | `GraphCanvasFocusRing` | as S19-18 | Unchanged |

Panel 4 in words: the moved census household sits a cell right and down of its place, raised over John Henry Hale, at 82% opacity (the board's value; its note says "about 80%") so the grid shows through, with a longer, darker shadow (CSS `0 14px 28px` at 28%, `0 3px 8px` at 16%); its edge stays attached at its mid-height. The painter takes one shadow layer: `cardShadow`'s dragging case is `PVShadowLayer(color: .black.opacity(0.28), radius: 14, x: 0, y: 14)`. Manual check 3 signs it off.

### Strings

L10n key *(new)*: `L10n.EvidenceGraph.movingCard(_ title: String)` → `evidenceGraph.move.announcement` = "Moving %@.", comment "VoiceOver announcement when the arrow keys start moving the focused card; %@ is the card's title".

## 7. Steps

**STEP-1 — Shift-arrows reach the host**
Files: `GraphCanvasKey.swift`, `GraphCanvasInputTests.swift`.
Do: D-6.
Check: T-1 passes.

**STEP-2 — The resting frame; the Shift step**
Files: `EvidenceGraphModel.swift`, `EvidenceGraphModel+Moves.swift`.
Do: D-10; `cardStep(for:dx:dy:)` per D-4.
Check: builds; `EvidenceGraphModelTests` green (the open-request tests use `restingCardFrame`); T-4's step cases pass.

**STEP-3 — What the arrows move**
Files: `EvidenceGraphModel+Selection.swift`.
Do: the `.arrow` arm per D-1, D-2, D-4, D-7, building `KeyEffect.moves` as today.
Check: T-4 passes; the existing arrow tests green.

**STEP-4 — The run**
Files: `EvidenceGraphPositionWriter.swift` (now `@Observable`, `runIDs` observed), `EvidenceGraphModel.swift`, `EvidenceGraphModel+Moves.swift`, `EvidenceGraphModelTests.swift`, `EvidenceGraphKeyRoutingHostedTests.swift`, `EvidenceCardEntryFixtures.swift`, `EvidenceGraphFocusFixtures.swift`.
Do: § 6's sketch, D-5, D-11, D-12; `moveSubjects` calls `moveInRun`; reword the writer's top comment and `lastWrite`'s for the run. Every test that calls `moveSubjects` (`EvidenceGraphModelTests` lines 473, 568, 574, 3348; `EvidenceGraphKeyRoutingHostedTests` 428, 463, 559) builds with a `ManualSleep` and fires it, or calls `positions.endRun()`, before awaiting `lastWrite`.
Check: T-2 passes; `EvidenceGraphModelTests` green.

**STEP-5 — What ends a run**
Files: `EvidenceGraphModel+Selection.swift`, `EvidenceGraphModel+CardFocus.swift`, `EvidenceGraphModel+Moves.swift`, `EvidenceGraphView.swift`, `EvidenceGraphDocument.swift`.
Do: the `endRun()` sites and `leaveCards()` in § 6; D-7's reveal order.
Check: T-3, T-5 pass.

**STEP-6 — Lifted and spoken**
Files: `EvidenceCanvasCard.swift`, `macos/ProvenenciaTests/EvidenceGraphModelTests.swift` and `EvidenceCardLiveRowHostedTests.swift` (their `State(… isDragging:)`), `EvidenceGraphDocument.swift` (`cards`, `pushItems`), `EvidenceCardView.swift`, `EvidenceCardText.swift`, `EvidenceCardEntryController.swift` (its `announce` default), `EvidenceGraphModel+Selection.swift` (D-9), `L10n.swift`, `Localizable.xcstrings`. Skills: `add-ui-component`, `add-localized-string`.
Do: D-8, D-9, § 6 macOS and Strings. A throwaway capture may compare with panel 4; delete it before commit.
Check: T-6 passes; Manual check 3.

**STEP-7 — Docs**
Files: `macos/App/Features/GraphCanvas/README.md` (Keys: Shift-arrows; the arrows' run), `macos/App/Features/GraphCanvas/Kit/README.md` (`GraphCanvasKey` row), `evidence-entry-on-cards.md` §7 "Moving a card by keyboard" (D-1, D-4), `design/S19-D3-card.md` (CD-26: the user's answers of 2026-12-18 per Rules this plan bends), `docs/deployment-plan/spike-19/completed.md`, the map row, this plan, `design/README.md`.
Do: per the Definition of done.
Check: links resolve; `scripts/lint.sh` prints `lint: PASS`.

Commits: one per behavior. The subject is one full imperative sentence that says what changed for the researcher, ending in a period ("Move the focused card with the arrow keys."). No WIP commits.

## 8. Tests

| ID | Layer | File · test | Case: input → expected | Covers |
| --- | --- | --- | --- | --- |
| T-1 | Swift | `GraphCanvasInputTests` `shiftArrowSelectors` *(new)* | `moveLeftAndModifySelection:` → `.arrow(dx: -1, dy: 0, stride: .item)`; the other three likewise; `moveLeft:` → stride `.cell` | D-6 |
| T-2 | Swift | `EvidenceGraphModelTests` `moveRun…` *(new, on `groupModel()` with a `ManualSleep`)* | Ten `moveInRun` of p1 by +1 → p1 on 12,3 at once, `runIDs == ["p1"]`, `sleeps` 10, no write; `fire(9)`, await `lastWrite` → one recorded `setSubjectPosition subjectID=p1 12,3`, `runIDs` empty. Right then Left → no write. Run of p1, then a run of p2 → p1 written before p2's run. Run of p1, `endRun()`, capture `lastWrite`, then `patchAndPersist` of p2; await both → p1's write recorded before p2's. p1 removed from the graph mid-run → no write. Run write fails (`setSubjectPositionError`) → p1 back on 2,3, a danger toast. An older press write failing after a run move began → no revert | AC-2.1, AC-2.5, AC-2.6, AC-2.8, AC-2.9, AC-4.1, D-5 |
| T-3 | Swift | `EvidenceGraphCardMoveTests` *(new)* `keysEndTheRun` | Mary focused, `.arrow` ×3 then `.tab` → one write at once, focus on the census household; then `.space` (Mary selected), `.arrow` ×2, `.escape` → one write, selection cleared; `keysChanged(.lost)` mid-run → one write | AC-2.2, AC-2.3, AC-2.7, D-3 |
| T-4 | Swift | `EvidenceGraphCardMoveTests` `focusedCardMoves` | Mary focused, John selected: `.arrow(1,0)` → effect moves Mary alone 9,2 → 10,2, `followsFocus`, selection `[John]`; `moveSubjects(…, followsFocus: true)` → `focusRevealRequest` +1. A card on the limit cell, `.arrow` outward → handled, no moves, no run. Inside John, part focused: `.arrow(-1,0)` → John 1,2, part kept. `.arrow(1,0, stride: .item)` on Mary → `ceil(restingCardFrame(id:).width / 40)` cells (7); `.arrow(0,1, stride: .item)` → `ceil(height / 40)` cells. A bridge, `.item` right → 6. No focus, a Person and a bridge selected, `.item` right → both by the larger step (7). Nothing focused or selected → unhandled. Place armed → unhandled; Select armed → moves as with none | AC-1.1, AC-1.2, AC-1.3, AC-1.4, AC-1.5, AC-1.7, AC-4.2, AC-4.3, D-1, D-2, D-4, D-7 |
| T-5 | Swift | `EvidenceGraphCardMoveTests` `leavingEndsTheRun` | Mid-run `leaveCards()` → one write, cite tools disarmed; `commitGroupDrag` of another card mid-run → the run's write recorded before the drag's | AC-2.4, AC-2.5 |
| T-6 | Swift | `EvidenceGraphCardMoveTests` `runAnnouncesOnce` | `model.announce` replaced by a recorder; census household focused, `.arrow` ×3, each effect through `moveSubjects` → one message, "Moving 1880 census household."; a second run → a second message; a selection run with no focus → none | AC-3.4, D-9 |

The lifted look and the edges following are the Manual check, not tests.

Must stay green: everything `scripts/gate.sh` runs. Most likely to break: `EvidenceGraphModelTests` (arrow and generation tests), `EvidenceGraphKeyRoutingHostedTests`, `EvidenceGraphCardFocusTests`, `GraphCanvasEdgeGeometryTests`.

## 9. Definition of done

```
- [ ] Every AC in §2 is true: test name or manual check line for each
- [ ] Every T-# in §8 exists and passes
- [ ] scripts/lint.sh prints lint: PASS before the implementer reports; the orchestrator's gate.sh --no-perf run, beside review, prints gate: PASS (no perf) (gofmt, go vet, go test, go-verify, Xcode tests with no Swift warning, catalog and plan-doc checks); the orchestrator's one full run on the head merged with main prints gate: PASS (perf.sh runs `go-perf` and `swift-perf` by what the branch changes (`scripts/perf.sh --help`))
- [ ] No Out line was implemented; no code outside §4 / §6 was refactored
- [ ] New user-facing copy is in L10n + Localizable.xcstrings; no stale strings left
- [ ] Sweep: `isDragging` and `cardShadow(…dragging:` `rg`'d across `macos/`, `.agents/`, `.cursor/rules/`, `docs/*.md` and `L10n.swift` with no hit left; `scripts/check-guidance-names.py` passes (lint.sh runs it)
- [ ] Every row of **Rules this plan bends** has the user's answer, and CD-26 says so
- [ ] UI matches frame cd-13 panel 4 with D-8's ring; no new kit primitive
- [ ] Version bump minor (VERSION, core/version.go, MARKETING_VERSION together)
- [ ] This plan: Status → Landed in #N (date); a Landed note lists every difference from the plan
- [ ] deployment-plan.md: map row status; completed.md: one short paragraph of what shipped
- [ ] Brief S19-D3 moved to spike-19/design/archive/ (S19-20 is the last PR it gates) and spike-19/design/README.md updated
- [ ] Feature §7 and the READMEs updated per STEP-7
- [ ] PR description: what shipped, AC evidence, deviations, manual check
```

## 10. Manual check

Turn on System Settings → Keyboard → Keyboard navigation. Use the 110-Subject Source's graph at Regular and at Wide, light and dark, with Console filtered on `setSubjectPosition` or the FFI log.

1. Tab to a card. Right ten times quickly, then stop: the card moves a cell per press, its edges follow, and one position write is logged about a second later (AC-1.1, AC-2.1).
2. Shift-Right, Shift-Down: the card jumps past its own width, then its height (AC-1.3).
3. While moving, the card matches panel 4: raised, see-through enough to show the grid, a longer and darker shadow, the focus ring around it. It drops to rest a second after the last press. A mouse drag shows the same lifted look (AC-3.1, AC-3.2, AC-3.3).
4. Move a card toward the window's edge: the camera follows (AC-1.6). Right twice then Tab: one write, the next card focused (AC-2.2).
5. Back, then Forward: the card is where the run ended (AC-2.10).
6. VoiceOver on: the first press says "Moving …" with the card's title, once (AC-3.4).
7. Keyboard navigation off: select two cards, Right three times, Shift-Right: both move, one write each (AC-4.1, AC-4.2).

## 11. Risks and stop conditions

| Risk | Mitigation |
| --- | --- |
| A held arrow repeats slower than `runSettle` on the slowest key-repeat setting | Each repeat restarts the timer; the worst case is an extra write, never a lost one |

**Stop and report if:**

- Shift-arrows on the canvas do not arrive as the four `move…AndModifySelection:` selectors.
- `restingCardFrame(id:)` gives a different frame from the one `applyRequestedSubject` used (its tests fail).
- A run's patch is reverted by an older write's failure in T-2.
- `.onDisappear` of the cards page does not run when the composer opens.
- Frame `cd-13` panel 4 and § 6 macOS disagree on anything but D-8's ring.
- The reveal (D-7) still reads the card's old frame after `publishHitTargets()`.

## 12. Open questions

None.

## 13. PR

**Title:** S19-20 — Arrows move a card
**Body:** objective in one sentence; what shipped against each US; AC evidence; deviations from the plan; manual check; `Plan: docs/deployment-plan/spike-19/prs/S19-20-arrows-move-a-card.md`.
