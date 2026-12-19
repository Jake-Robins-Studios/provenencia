# S19-18 — Tab between cards

**Status:** Landed in #1327 (2026-12-17)
**Spike / slice:** Spike 19 · Slice 5 — Keyboard
**Map row:** [`../deployment-plan.md`](../deployment-plan.md#pr-map)
**Brief:** [S19-D3](../design/S19-D3-card.md), board agreed 2026-12-10. Ships CD-25, with the header's Edit as a stop (D-4)
**Board:** the Evidence graph board, https://claude.ai/artifact/VTZV29RdLdoNapYLDiEEZd, file Cards, frame `cd-13` ("Focus and move"), panels 1–3 (panel 4 is S19-20's). Frame `cd-13` in words: § 6 macOS
**Depends on:** S19-08 ([#1238](https://github.com/Jake-Robins-Studios/provenencia/pull/1238)), landed; S19-D3 (board)
**Blocks:** S19-19, S19-20
**Branch:** `s19-18-tab-between-cards`
**Version bump:** minor — a new way to work the graph: the cards from the keyboard ([`docs/versioning.md`](../../../versioning.md))
**Skills to load:** [`add-ui-component`](../../../../.agents/skills/add-ui-component/SKILL.md), [`add-swift-test`](../../../../.agents/skills/add-swift-test/SKILL.md)
**Rules that bind:** `.cursor/rules/macos-client.mdc`, `.cursor/rules/swift-tests.mdc`, `.cursor/rules/design-system-layers.mdc`
**Context:** [feature §7](../evidence-entry-on-cards.md#7-keyboard-and-voiceover); [canvas README, Keys](../../../../macos/App/Features/GraphCanvas/README.md#keys); [canvas kit README](../../../../macos/App/Features/GraphCanvas/Kit/README.md); [S19-13](S19-13-row-context-menu.md) (its hosted rig); working rules "The canvas's focus model owns the cards; the floats are SwiftUI focus sections", "Tab moves the focus ring, not the selection", "One brief covers the whole card"
**Planned:** 2026-12-17 against `main` @ `dcd3f9c` (compare with `origin/main`)
**Review:** [`S19-18-tab-between-cards.review.md`](S19-18-tab-between-cards.review.md) — Fits with changes · Ready, round 2
**Landed:** `main` was 0.96.1, so the bump is 0.96.1 to 0.97.0. Differences from the plan: the focus ring is the kit's `GraphCanvasFocusRing`, whose stroke is its `width` (3 pt), not the 2 pt § 6 says, and no capture was compared with `cd-13` (the Manual check does that); `GraphCanvasKeysChange` is `.gained(arrival:)` and `.lost`, built from an `NSWindow.SelectionDirection`; `EvidenceBridgeCard` gained `hasSentence(_:)`, `editsTerm(_:)` and `editsSentence(_:)` and the model's two methods read them; the layout got `EvidenceCardLayout.frame(of:origin:)` and `actionTargets(for:origin:)` in `EvidenceCardPart.swift`, which both cards' `actionTargets` map through; the model also has `cardParts(id:)`, `stepCardFocus(_:)` and `enterFocusedCard(id:)`, and `focusMark(for:resolved:)` takes the resolved focus read once per build; `KeyEffect.clearFocus` is `clearPaletteFocus`; the fixture `focusGraphModel` has a promoted variant only (the bridge cases of T-5 are pure `parts(for:)` checks on a built bridge); the canvas README, the kit README and `graph-canvas-second-host.md` were edited with the code. Review round 1: D-13's trigger is key moves only (user, 2026-12-17): Tab, Shift-Tab, part steps, Return entering, Escape leaving, an arrival and a deleted card's replacement bump `EvidenceGraphModel.focusRevealRequest` and the camera follows that counter, a click moves the ring but not the camera; the ring stays the kit's 3 pt (user, 2026-12-17), so Manual check 1 says 3 pt; `GraphCanvasKeysChange.gained` carries `navigation`, and a gain with navigation off clears the focus.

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

With macOS keyboard navigation on, a researcher Tabs from card to card on the Evidence graph, row by row from the top, left to right within a row, and sees a focus ring on the card reached. Return enters the card: Tab then cycles its Edit button, its saved rows, Add property, Delete, and Promote or Unpromote, and Return or Space presses the one focused. Escape goes back up to the card, which stays focused. The cards become reachable from the keyboard (Spike 18's audit M15).

**Why now.** Dogfood bar 9's "Tab moves between cards; Return enters a card and Escape leaves". S19-19 (regions, VoiceOver groups) and S19-20 (arrows move the focused card) build on this focus.

**What stays.** With keyboard navigation off, every canvas key works as today; so do clicks, drags, the arrows (until S19-20), the open row's keys and VoiceOver.

## 2. User stories

Keyboard navigation is on unless an AC says off. "The 3-card graph": John Henry Hale (Person, cell 2,2, rows Name and Birth date), Mary Ann Hale (Person, cell 9,2, row Age), 1880 census household (Event, cell 2,8).

**US-1.** As a keyboard researcher, I Tab between the cards so that I can reach any card without the mouse.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-1.1 | The canvas holds the keys, no card focused; Tab | John Henry Hale shows the focus ring; the selection does not change |
| AC-1.2 | Tab three more times | Mary Ann Hale, the census household, John Henry Hale again |
| AC-1.3 | No card focused; Shift-Tab, Shift-Tab | The census household, then Mary Ann Hale |
| AC-1.4 | Tab brings the keys into the canvas from the view before it | The first card is focused (Shift-Tab: the last); a card focused before the canvas lost the keys stays focused |
| AC-1.5 | Space on the focused Mary Ann Hale | She is the selection |
| AC-1.6 | Tab to a card outside the visible area | The camera scrolls the least distance that shows it, at the same zoom |
| AC-1.7 | ⌃Tab | The keys go to the next view in the window's key loop |
| AC-1.8 | A card focused; click or Shift-click another card | The ring moves to it. With no card focused, a click focuses none; a click on empty canvas or a rectangle leaves the ring where it is |
| AC-1.9 | Mary Ann Hale focused; she is deleted | The census household, now second, is focused |
| AC-1.10 | No cards; Tab | The keys go to the next view, as today |

**US-2.** As a keyboard researcher, I enter a card and work its parts so that I can add, edit or delete without the mouse.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-2.1 | John Henry Hale focused; Return | The card is selected and raised; its Edit button is focused; the card's ring gives way to the part's |
| AC-2.2 | Tab six times inside | Name, Birth date, Add property, Delete, Promote, Edit |
| AC-2.3 | Return on Name; on Add property; on Edit; on Delete; on Promote | Name opens in place; the open row opens with the cursor in its property field; the Edit sheet; the delete confirm; the Promote page |
| AC-2.4 | Space on a part | As Return on it |
| AC-2.5 | Inside; Escape | The card is focused and still selected |
| AC-2.6 | Return on Add property; Escape in the empty property step | The row closes, the canvas has the keys, Add property is focused; Escape again focuses the card |
| AC-2.7 | On Add property: Return, "occ", Return, "Farmer", Return, Escape, Escape | The row saves; the fresh row closes; Add property, then the card, is focused |
| AC-2.8 | A promoted Person, entered | Its footer stops are the open handle, then Unpromote |
| AC-2.9 | Unpromote focused; Return; confirm | Promote, now at its place, is focused |
| AC-2.10 | A marriage bridge with a term and an extra Date row, entered | The sentence, Date, Add property, Delete; Return on the sentence opens the Connect sheet on its term |
| AC-2.11 | A bridge type with no term; a graph with no Artifact | No sentence stop; no Add property stop. Add property focused when the Artifact goes: Delete, now at its place, is focused |
| AC-2.12 | Birth date focused inside; it is deleted from its row menu | Add property, now at its place, is focused |

**US-3.** As a researcher without keyboard navigation, I see no change.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-3.1 | Off; the canvas holds the keys; Tab | The keys go to the next view, as today; no ring |
| AC-3.2 | Off; a card selected; Return, then Space | The Edit sheet opens; Space activates the card; both as today |
| AC-3.3 | On; a card or part focused; click into the Citations control, then back on that card | The ring hides, then shows again |

## 3. Scope

| In | Covered by |
| --- | --- |
| The focus model: a pure value in the canvas kit, resolved when read | STEP-1, D-1, D-11 |
| One parts declaration per card kind, read by the click targets and by Tab | STEP-3, D-4, D-5 |
| Tab and Shift-Tab between cards, wrapping; arrival from the key loop; ⌃Tab leaves | STEP-2, STEP-5 |
| Space selects the focused card; Return enters (activates) it; Escape leaves | STEP-6 |
| Return or Space on each part | STEP-6 |
| The focus follows a pick; a gone card or part is replaced | STEP-4, STEP-7 |
| Scroll to the focused card or part | STEP-7 |
| The focused card's and part's ring (CD-25) | STEP-8, Manual check |
| The palette's focus named as the palette's in the key policy | STEP-4, D-16 |
| Off: no change | STEP-2 |

| Out | Home |
| --- | --- |
| ⌃Tab to the page's next section; the toolbar and Citations control as sections; each region remembering its place | S19-19 |
| VoiceOver groups, labels and focus from the model; `namedActions` on the parts declaration; the board's "VO" lines | S19-19 |
| Arrows moving the focused card; panel 4 of `cd-13` | S19-20 |
| A ghost card placed by keyboard; the keyboard Connect picker | S19-21 |
| ⌘⌫ on a focused card or part; a saved row's menu from the keyboard; a Graph menu | S19-22 |
| Renaming `EvidenceGraphModel.pendingFocus` (a camera point) | not planned |
| The open row's own Tab order | not planned: it stays the live row's (D-15) |

## 4. Current state

| Area | Where | Today |
| --- | --- | --- |
| Canvas keys | `macos/App/Features/GraphCanvas/GraphCanvasDocumentView.swift` `acceptsFirstResponder`, `keyDown(with:)`, `doCommand(by:)`, `takeKeysIfNobodyHas()` | Takes first responder (since S19-08); Tab and Shift-Tab follow the key view loop; Return, Escape, Space, arrows go to `onKey`. No Tab to the host, no ⌃Tab handling, no report of gaining or losing the keys |
| Keys | `macos/App/Features/GraphCanvas/Kit/GraphCanvasKey.swift` `GraphCanvasKey(selector:)` | No Tab cases |
| Scroll shell | `macos/App/Features/GraphCanvas/GraphCanvasScrollView.swift` `GraphCanvasScrollView` (`onKey`, `makeNSView`, `updateNSView`) | Passes `onKey` to the document only |
| Selection | `macos/App/Features/GraphCanvas/GraphCanvasSelection.swift` `activated`, `activate(_:)`, `deactivate()` | "The card opened for its inner controls": raised (`EvidenceGraphDocument.pushItems`), painted selected, an Escape step. Space sets it; nothing inside a card reads it yet |
| Focus ring | `macos/App/Features/GraphCanvas/Kit/GraphCanvasFocusRing.swift` `GraphCanvasFocusRing(around:cornerRadius:)` | Strokes outside its target; no card uses it |
| Key policy | `macos/App/Features/EvidenceGraph/EvidenceGraphModel+Selection.swift` `handleKey(_:hasFocus:)`, `KeyEffect` | `hasFocus`, `clearFocus` are the palette's SwiftUI focus. Return on the selected card opens Edit; Space activates; Escape disarms, deactivates, deselects |
| Model | `macos/App/Features/EvidenceGraph/EvidenceGraphModel.swift` `selection` | No focus beside it (S19-01's Next adds named this home) |
| Card actions | `macos/App/Features/EvidenceGraph/EvidenceGraphModel+CardActions.swift` `performCardAction(subjectID:actionID:)`; `editsTerm`, `hasSentence` | The one action table a click and VoiceOver run |
| Click targets | `macos/App/Features/EvidenceGraph/EvidenceSubjectCard.swift` `actionTargets(for:availability:dragOffset:layout:)`, `unpromoteTarget`; `EvidenceBridgeCard.swift` `actionTargets` | Each kind's presence rules (cited rows, Add property unless `.unavailable`, Promote or handle and Unpromote by `membership`, the sentence when cited), written once for clicks. No targets overlap within a card |
| VoiceOver actions | `macos/App/Features/EvidenceGraph/EvidenceCanvasCard.swift` `EvidenceCanvasCardContent.namedActions(for:)` | A third copy of the presence rules |
| Card state, paint | `EvidenceCanvasCard.State`; `macos/App/Features/EvidenceGraph/EvidenceCardView.swift` `paint()`, `paintSubject`, `paintSubjectShell`, `paintBridge` | No focus field. A Subject's outer ring is 2 live, 1 when `isSelected || isActivated || isConnectingFrom || isDragging`; a bridge's is 2 when `isSelected || isActivated || isDragging || isLive`. An uncited card paints at 0.76 alpha |
| Card regions | `EvidenceSubjectCardLayout.hitMap`, `EvidenceBridgeCardLayout.hitMap` → `EvidenceCardLayout.regions` | Card-local rect per action id |
| Document | `macos/App/Features/EvidenceGraph/EvidenceGraphDocument.swift` `wirePointer()` (`onSelect`, `onRotorSelect`, `onToggleSelect`), `cards`, `pushItems`, `revealOpenRow()`, `hitTargets(…)` | Picks select; the open row is revealed at zoom 1 |
| View | `macos/App/Features/EvidenceGraph/EvidenceGraphView.swift` `handleKey(_:)` | Applies `KeyEffect` |
| Tests | `macos/ProvenenciaTests/EvidenceGraphModelTests.swift` (9 `hasFocus:` calls); `EvidenceGraphKeyRoutingHostedTests.swift` `rig()`, `tabAndShiftTabLeaveTheCanvas`; `EvidenceCardEntryFixtures.swift` `entryGraphModel`; `GraphCanvasInputTests.swift`; `EvidenceSubjectCardFooterTests.swift`, `GraphCanvasEdgeGeometryTests.swift` | The rig's person `sub-person-1` has no rows |

**Precedent.** `GraphCanvasSelection` (S19-01, [#1193](https://github.com/Jake-Robins-Studios/provenencia/pull/1193)): a pure value over string ids, held by the model, tested plain. `revealOpenRow()` (S19-08) for the reveal. S19-13's hosted `Rig` for real keys.

## 5. Decisions

| ID | Decision | Why | Rejected |
| --- | --- | --- | --- |
| D-1 | `GraphCanvasFocus` in `macos/App/Features/GraphCanvas/` beside `GraphCanvasSelection`: the focused item and part with their last indexes, pure; `EvidenceGraphModel.cardFocus` stores it beside `selection` | Working rule "The canvas's focus model owns the cards" | Focus in the document view |
| D-2 | Order is the card's top, then its left, then its id; bridges included (user, 2026-12-17) | Predictable | Rows banded by height |
| D-3 | Tab moves the ring only; Space on a focused card selects it; the arrows keep moving the selection (user, 2026-12-17) | `cd-13` draws focused without selected | Tab selects |
| D-4 | "Inside a card" is `selection.activated`: Return on a focused card activates it; the part ring shows only while the focused card is the activated one; Escape's existing deactivate step is the leave | One concept, raised and painted selected already (`cd-13` panel 3) | A second inside state in the focus |
| D-5 | One ordered parts declaration per kind, `EvidenceSubjectCard.parts(for:availability:)` and `EvidenceBridgeCard.parts(for:availability:)`, in Tab order, holds the presence rules once. `actionTargets` maps it to frames; Tab visits its `isStop` parts. Subject: Edit, rows, Add property, Delete, Promote or open handle then Unpromote. Bridge: sentence (a stop when its sentence has rows and its rule a term), extra rows, Add property, Delete (user, 2026-12-17, Edit first) | Click, Tab and S19-19's VoiceOver read one list | `focusParts` beside `actionTargets` |
| D-6 | The kit reads keyboard navigation once, `GraphCanvasDocumentView.keyboardNavigation` (default `NSApp.isFullKeyboardAccessEnabled`). `GraphCanvasKey` always maps Tab; the document gives `.tab`, `.backTab` and an arrival's direction to the host only when it is on | Off is today's keys exactly | The flag in pure inits |
| D-7 | Focus exists only once the keyboard has placed it (Tab, an arrival). `pickCard(id:)` (click, rotor) and `toggleSubjectInSelection` (Shift-click) move an existing focus to the card; same card keeps the part. Empty canvas and a rectangle leave it | Mouse users never see a ring | A click always focuses |
| D-8 | **Superseded (user, 2026-12-18): Tab leaves after the last card, [S19-19](S19-19-regions-voiceover.md) D-1.** Tab wraps within the cards, in any input mode. ⌃Tab and ⌃⇧Tab go to the window's key loop from `keyDown`, before `interpretKeyEvents`. A Tab the host does not use (no cards) follows the key loop | Feature §7 (then) | Tab leaves after the last card |
| D-9 | Space-select, Return-enter and a part press need `inputMode == .idle`, as Return today. With no focus, Return, Space and Escape keep today's rules | One guard | — |
| D-10 | No ring unless the canvas document is first responder (`canvasHasKeys`, from `GraphCanvasKeysChange`), for card and part alike | macOS shows focus only on the view with the keys | Ring always |
| D-11 | The focus is resolved against the current order, parts and activated card wherever it is read (the ring, a key, the reveal): a gone id gives the one now at its kept index, clamped; none, nil. Every mutator stores the resolved indexes | Every writer (a delete, Unpromote, availability, a rule load) is covered with no trigger | Reconcile in an `onChange` |
| D-12 | `State.focus: EvidenceCardFocusMark?`; `EvidenceCardView` paints it last, after the alpha is restored, with `GraphCanvasFocusRing`; the shells and the ring read one `outerRingWidth(for:)` (§ 6) | One ring type; the gap cannot drift from the shell | Copied conditions |
| D-13 | On a change of the resolved focus, the document reveals its part's action frame from `pointer.hitTargets`, else the card's target frame, with `revealMargin`, at the current magnification | Frames already in grid space; zoom is the researcher's | Zoom 1; a third frame-by-kind |
| D-14 | Return or Space on a part runs `performCardAction` with the part's `action` (the sentence's is `editTermActionID`); `KeyEffect.location` carries a place the view goes to | One action table | A key table |
| D-15 | The open row keeps its own stops (`EvidenceCardLiveRowView.stops`) | S19-09 D-2 | The model owns them |
| D-16 | In the key policy the palette's focus is named as such: `handleKey(_:paletteHasFocus:)`, `KeyEffect.clearPaletteFocus` | Three focuses meet in `handleKey` | Leave the names |

**Rules this plan bends.** CD-25 said "the header's Edit is not a stop" → Return now enters, so Edit needs a stop → the user chose Edit as the first stop (2026-12-17) → CD-25, feature §7 and the working rule were updated with this plan; STEP-9 checks they still say so.

## 6. Design

### Codebase fit

| New *(this PR adds)* | Kind | Closest existing | Why not reuse or extend it |
| --- | --- | --- | --- |
| `GraphCanvasFocus` *(new)*, `macos/App/Features/GraphCanvas/GraphCanvasFocus.swift` | type | `GraphCanvasSelection` | Selection is what an action acts on; focus is where the keys are |
| `GraphCanvasKeysChange` *(new)*, in `GraphCanvasKey.swift` | enum | `GraphCanvasControlState.isFocused` | That is a control's; this is the canvas's, with a direction |
| `GraphCanvasKey.tab`, `.backTab` *(new cases)* | cases | `GraphCanvasKey` | Extended |
| `GraphCanvasDocumentView.keyboardNavigation`, `.onKeysChanged`; `GraphCanvasScrollView.onKeysChanged` *(new)* | props | `onKey` | Beside it |
| `EvidenceCardPart` *(new)*, `macos/App/Features/EvidenceGraph/EvidenceCardPart.swift` | type | `GraphCanvasActionTarget` | Adds Tab and the action run, keeps no frame |
| `EvidenceSubjectCard.parts`, `EvidenceBridgeCard.parts` *(new)* | funcs | `actionTargets` | `actionTargets` now reads them |
| `EvidenceCardView.outerRingWidth(for:)` *(new)* | func | the shells' `ring` locals | Shared by shell and focus |
| `EvidenceGraphModel+CardFocus.swift` *(new)*: `cardFocusOrder`, `cardFocusParts(id:)`, `resolvedCardFocus`, `keysChanged(_:)`, `pickCard(id:)`, `focusMark(for:)` | file | `EvidenceGraphModel+Selection.swift` | It keeps the key policy, which calls these |
| `EvidenceCardFocusMark` *(new)*: `.card`, `.part(String)` | enum | `targetedActionID` | A part or the card |
| `KeyEffect.location` *(new field)* | field | `performCardAction`'s return | Promote leaves the graph |
| `GraphCanvasFocusTests.swift`, `EvidenceGraphCardFocusTests.swift`, `EvidenceGraphFocusFixtures.swift` *(new)* | tests | `EvidenceGraphModelTests` (private builders) | A shared 3-card graph for S19-19 and S19-20 |

```swift
struct GraphCanvasFocus: Equatable {
    enum Step: Equatable { case next, previous }
    struct Item: Equatable { var id: String; var origin: CGPoint }
    struct Resolved: Equatable { var item: String?; var part: String? }
    private(set) var itemID: String?; private var itemIndex = 0
    private var partID: String?; private var partIndex = 0
    static func order(_ items: [Item]) -> [String]                          // top, left, id
    func resolved(order: [String], parts: (String) -> [String], activated: String?) -> Resolved
    mutating func step(_ step: Step, order: [String], parts: (String) -> [String], activated: String?) -> Bool
    mutating func arrive(_ step: Step, order: [String])                     // only when itemID is nil
    mutating func follow(_ id: String, order: [String])                     // only when itemID is set
    mutating func resetPart()                                               // entering: first part
}
```

`resolved`: the item is `itemID` when in `order`, else `order[min(itemIndex, count − 1)]`, else nil; the part exists only when `activated` is that item, and is `partID` when in its parts, else the part at `min(partIndex, count − 1)`. `step` resolves first, moves within the parts when a part resolves, else within the order (nil: `.next` first, `.previous` last), wraps, stores ids and indexes, and returns false when there is nothing to visit. `follow` to another item clears the part.

```swift
struct EvidenceCardPart: Equatable {
    enum Frame: Equatable { case hit, band }   // EvidenceCardLayout.hit / .band
    var id: String                             // region, target and focus id
    var action: String                         // what a click or Return runs
    var frame: Frame
    var trigger: GraphCanvasActionTrigger = .click
    var help: String? = nil
    var isStop = true
}
```

**Builds on.** The precedents in § 4.
**Deletes.** The presence rules inside `EvidenceSubjectCard.actionTargets`, `EvidenceBridgeCard.actionTargets` and `unpromoteTarget` (they map `parts` now); the shells' own `ring` and `selected` ring conditions; feature §7's sentence that the canvas turns down focus (done with this plan).
**Next adds.** S19-19: `EvidenceCardPart` gains a spoken name that `namedActions` reads; `resolvedCardFocus` gives VoiceOver's groups; ⌃Tab's branch becomes the next section. S19-20: the arrows read the resolved item. S19-21: the ghost starts beside it. S19-22: ⌘⌫ runs the resolved part's delete.

### Reach

| New path or state | Destination | Checked: resets on the new id · handles a missing referent · shows the state |
| --- | --- | --- |
| Return on a part | `performCardAction` | The part is resolved first (D-11) |
| Enter activates a card while another has an open row | `entry.selectionChanged(to:)` | Closes and discards it, as a click does (working rule "The row's key flow") |
| Return on Add property with `.needsCitation` | `newCitationLocation()` | Goes to New Citation, as a click does |

### Scale

At the map's Scale (110 Subjects, their bridges): a key or a ring read sorts about 200 origins; a Tab rebuilds two card views. No write, no query. `cards` reads `focusMark` per card from one resolved focus computed once per build.

### Edges

- **Assumptions.** `order` is total (ties by id), so Tab never skips or repeats. Every mutator resolves first, so a drag that reorders the cards keeps the focused id. T-1.
- **Neighbors.** Same top: left first. Same top and left: id. One cell lower and further left: after. T-1.
- **Removed inputs.** The focused card deleted: the card at its index, else the last; all gone: nil. A focused part gone (a row deleted, Unpromote, Add property going `.unavailable`): the part at its index. The activated card changed by a click: no part. T-1, T-4.
- **Card opened before any focus.** A card opened with Space and first in the order: the first Tab lands on its Edit, since `resolved` gives a part whenever the focused item is the activated card. T-4.
- **Other writers.** Any change to the snapshot, the cite availability or a rule shows at the next read; no hook to keep.
- **Real data.** None — no table drives it.
- **Untrusted size.** None — the cards are the snapshot's.

### Schema

None — no catalog change.

### Go core

None — Swift only.

### FFI

None —

### macOS

| Building block | Component | Home | Notes |
| --- | --- | --- | --- |
| Card and part ring | `GraphCanvasFocusRing` | `EvidenceCardView` | Kit piece, no new primitive |

Frame `cd-13` in words (`r` = `outerRingWidth(for:)`: a Subject 2 live, 1 when selected, activated, connecting or dragging, else 0; a bridge 2 when selected, activated, dragging or live, else 0):

1. **Focused card.** A 2 pt ring in `PVColor.borderFocus`, 2 pt outside the card's edge; no kind ring. `GraphCanvasFocusRing(around: card.insetBy(-(r + 2)), cornerRadius: PVRadius.md + r + 2)`.
2. **Focused and selected.** The selected ring against the card, the 2 pt gap, then the focus ring.
3. **Focused part.** The card is activated (selected look, raised) with no card ring. The part has a 2 pt ring 1 to 3 pt inside its region: `GraphCanvasFocusRing(around: region.insetBy(3, 3), cornerRadius: 3)`, `region` = `layout.regions[part.id]`.

`focusMark(for:)`: `.card` when the resolved item is the card, no part resolves, and `canvasHasKeys`; `.part(id)` when a part resolves and `canvasHasKeys`; else nil. A ghost paints none. Accessibility: unchanged here (S19-19).

### Strings

None — nothing new is spoken or shown in words.

## 7. Steps

**STEP-1 — The focus value**
Files: `macos/App/Features/GraphCanvas/GraphCanvasFocus.swift` *(new)*, `macos/ProvenenciaTests/GraphCanvasFocusTests.swift` *(new)*. Skill: `add-swift-test`.
Do: the sketch and its rules in § 6.
Check: `scripts/test.sh swift -only-testing:ProvenenciaTests/GraphCanvasFocusTests` passes.

**STEP-2 — The canvas reports Tab and its keys**
Files: `GraphCanvasKey.swift`, `GraphCanvasDocumentView.swift`, `GraphCanvasScrollView.swift`, `macos/ProvenenciaTests/GraphCanvasInputTests.swift`, `EvidenceGraphKeyRoutingHostedTests.swift`.
Do: D-6 and D-8 in the document view. `becomeFirstResponder` reports `.gained(step)`, `step` from `window.keyViewSelectionDirection` (`GraphCanvasKeysChange(direction:)`, pure) and nil when navigation is off; `resignFirstResponder` reports `.lost`. The scroll view passes `onKeysChanged` as it does `onKey`. In `rig()`, set `document.keyboardNavigation = { false }`, so no hosted test reads the Mac's setting.
Check: T-2, T-3 pass; `EvidenceGraphKeyRoutingHostedTests` green.

**STEP-3 — One parts declaration**
Files: `EvidenceCardPart.swift` *(new)*, `EvidenceSubjectCard.swift`, `EvidenceBridgeCard.swift`.
Do: `parts` per D-5, with the presence rules moved out of `actionTargets`; `actionTargets` maps each part to `layout.hit` or `layout.band` with its trigger and help, in the parts' order. The sentence's part: `trigger: .secondaryClick`, `action: editTermActionID`, `isStop` from `EvidenceBridgeCard.editsSentence(_:)` *(new)*: the bridge has sentence rows (`EvidenceCitedPropertyMarks.sentenceObservations`) and its rule has a term. The no-focus Return branch in `handleKey` calls it in place of `hasSentence` and `editsTerm`; `hasSentence(subjectID:)` and `editsTerm(subjectID:)` call it or read its halves, so the rule lives once.
Check: T-5 passes; `EvidenceSubjectCardFooterTests`, `GraphCanvasEdgeGeometryTests` green.

**STEP-4 — The model holds the focus**
Files: `EvidenceGraphModel.swift` (stored `cardFocus`, `canvasHasKeys` beside `selection`), `EvidenceGraphModel+CardFocus.swift` *(new)*, `EvidenceGraphModel+Selection.swift`, `EvidenceGraphView.swift`, `EvidenceGraphModelTests.swift` (the renames), `macos/ProvenenciaTests/EvidenceGraphFocusFixtures.swift` *(new)*.
Do: `cardFocusOrder` from each card's `origin`; `cardFocusParts(id:)` = the stops of `parts`; `resolvedCardFocus`; `pickCard(id:)` (select, then follow); `toggleSubjectInSelection` follows; `keysChanged` sets `canvasHasKeys` and arrives. D-16's renames. The fixture: `focusGraphModel(projectDir:graphID:)` builds the 3-card graph on `entryGraphModel`, placing cards through the session's `positionsKey` as `placeCard` does, with variants for a promoted Person and a term bridge.
Check: T-4's pick and resolve cases pass; `EvidenceGraphModelTests` green.

**STEP-5 — Tab and arrival**
Files: `EvidenceGraphModel+Selection.swift`.
Do: `.tab`, `.backTab` step the focus (unhandled with no cards).
Check: T-4's Tab cases pass.

**STEP-6 — Return, Space and Escape**
Files: `EvidenceGraphModel+Selection.swift`, `EvidenceGraphView.swift`.
Do: D-3, D-4, D-9, D-14; the view goes to `effect.location`.
Check: T-4's enter and leave cases, T-6 pass.

**STEP-7 — Wire the graph**
Files: `EvidenceGraphDocument.swift`, `EvidenceGraphView.swift`, `EvidenceCanvasCard.swift`.
Do: `onSelect` and `onRotorSelect` call `pickCard`; `canvasPane`'s `GraphCanvasScrollView` passes `onKeysChanged: keysChanged` beside `onKey: handleKey` (`EvidenceGraphView.swift`); `cards` sets `State.focus`; `.onChange(of: model.resolvedCardFocus)` reveals (D-13).
Check: builds; T-7 passes.

**STEP-8 — The rings**
Files: `EvidenceCardView.swift`. Skill: `add-ui-component`.
Do: `outerRingWidth(for:)` used by both shells; a private `paintFocus` after `restoreGraphicsState()` in `paint()`, per § 6. A throwaway capture may compare with `cd-13`; delete it before commit.
Check: the graph shows `cd-13` panels 1–3, light and dark (Manual check 1–3).

**STEP-9 — Docs**
Files: `macos/App/Features/GraphCanvas/Kit/README.md` (`GraphCanvasKeysChange`); `macos/App/Features/GraphCanvas/README.md` (the `GraphCanvasFocus` row beside `GraphCanvasSelection`; Keys; `GraphCanvasSelection.activated` as "inside"); doc comments on `GraphCanvasSelection`, `EvidenceGraphModel.selection`, `handleKey`, `editsTerm`, `GraphCanvasDocumentView.doCommand`; `docs/ideas/graph-canvas-second-host.md` (keys); `completed.md`; the map row; this plan; `design/README.md` (S19-18 shipped CD-25).
Do: per the Definition of done. Confirm CD-25, feature §7 and the working rule "Tab moves the focus ring, not the selection" match D-3 to D-5.
Check: links resolve; `scripts/lint.sh` prints `lint: PASS`.

Commits: one per behavior. The subject is one full imperative sentence that says what changed for the researcher, ending in a period ("Tab between cards on the Evidence graph."). No WIP commits.

## 8. Tests

| ID | Layer | File · test | Case: input → expected | Covers |
| --- | --- | --- | --- | --- |
| T-1 | Swift | `GraphCanvasFocusTests` *(new)* | `order`: two tops of 100 and one of 340 → the two by left, then the lower; equal top and left → by id. `step(.next)` from nil → first, at last → first; `.previous` from nil → last. With the item activated: `step` cycles parts and wraps from the first. `arrive` with an item → unchanged. `follow` with no item → none; same id → part kept; another → no part. `resolved`: item at index 1 of 3 gone → new index 1; last gone → new last; all gone → nil; part gone → part at its index; activated another card → no part. A reordered `order` keeps the id | AC-1.1, AC-1.2, AC-1.3, AC-1.4, AC-1.8, AC-1.9, AC-2.9, AC-2.11, AC-2.12, D-2, D-11 |
| T-2 | Swift | `GraphCanvasInputTests` `tabSelectors` *(new)* | `insertTab:` → `.tab`; `insertBacktab:` → `.backTab` | D-6 |
| T-3 | Swift | `GraphCanvasInputTests` `keysChange` *(new)* | `.selectingNext` → `.next`; `.selectingPrevious` → `.previous`; `.directSelection` → nil | AC-1.4, D-6 |
| T-4 | Swift | `EvidenceGraphCardFocusTests` *(new)* | 3-card graph: `.tab` ×4 → John, Mary, census, John, selection empty; `.backTab` from none → census. Space → selection `[Mary]`. Return → `activated` John, part `edit`; Escape → activated nil, John still selected, card focus; Escape → deselected, focus kept. No focus: Return → Edit sheet; Space → activated (today). `pickCard` with focus → moves; without → none; Shift-click toggle → moves. Mary deleted → census. Inside John, Birth date deleted → `addProperty`. Promoted Person inside on `unpromote`, membership cleared → `promote`. Add property focused, availability `.unavailable` → `delete`. No cards: `.tab` unhandled | AC-1.1, AC-1.2, AC-1.3, AC-1.5, AC-1.8, AC-1.9, AC-1.10, AC-2.1, AC-2.5, AC-2.9, AC-2.11, AC-2.12, AC-3.2, D-3, D-4, D-7, D-9 |
| T-5 | Swift | `EvidenceGraphCardFocusTests` `parts` *(new)* | Cited Subject, two rows → stops `[edit, row1, row2, addProperty, delete, promote]`; promoted → `…, openHandle, unpromote`; `.unavailable` → no `addProperty`; bridge with a term and an extra row → `[sentence, row, addProperty, delete]`, sentence `action` `editTerm`; no term → sentence target kept, not a stop. `actionTargets` ids equal the parts' ids that have a region | AC-2.2, AC-2.8, AC-2.10, AC-2.11, D-5 |
| T-6 | Swift | `EvidenceGraphCardFocusTests` `returnOnParts` *(new)* | Return on a row → `entry.editingObservationID`; Add property → `entry.liveSubjectID`; Promote → `location` is `locations.promoteLocation`; Space on a part → as Return; a tool armed → unhandled. `focusMark`: card with keys → `.card`; part with keys → `.part`; either without keys → nil | AC-2.3, AC-2.4, AC-3.3, D-9, D-10, D-14 |
| T-7 | Swift | `EvidenceGraphKeyRoutingHostedTests` *(new cases)* | `keyboardNavigation = { true }`: Tab focuses the card, the canvas keeps the keys; Return, Tab ×1 (Add property: the rig's person has no rows), Return → the row's control has the keys; Escape → the canvas has them, part `addProperty`; Escape → the card. ⌃Tab (`pressKey("\t", keyCode: 48, modifiers: .control, in:)`) → the canvas has lost the keys. `{ false }`: Tab → lost, no focus | AC-1.7, AC-2.6, AC-2.7, AC-3.1 |

The rings' look is the Manual check, not a test.

Must stay green: everything `scripts/gate.sh` runs. Most likely to break: `EvidenceGraphKeyRoutingHostedTests`, `EvidenceCardLiveRowHostedTests`, `EvidenceGraphModelTests`, `EvidenceSubjectCardFooterTests`, `GraphCanvasEdgeGeometryTests`.

## 9. Definition of done

```
- [ ] Every AC in §2 is true: test name or manual check line for each
- [ ] Every T-# in §8 exists and passes
- [ ] scripts/lint.sh prints lint: PASS before the implementer reports; the orchestrator's gate.sh --no-perf run, beside review, prints gate: PASS (no perf) (gofmt, go vet, go test, go-verify, Xcode tests with no Swift warning, catalog and plan-doc checks); the orchestrator's one full run on the head merged with main prints gate: PASS (perf.sh runs `go-perf` and `swift-perf` by what the branch changes (`scripts/perf.sh --help`))
- [ ] No Out line was implemented; no code outside §4 / §6 was refactored
- [ ] New user-facing copy is in L10n + Localizable.xcstrings; no stale strings left (none expected)
- [ ] Sweep: `hasFocus:` and `clearFocus` of the key policy `rg`'d across `.agents/`, `.cursor/rules/`, `docs/*.md` and `L10n.swift` with no hit left; `scripts/check-guidance-names.py` passes (lint.sh runs it)
- [ ] Every row of **Rules this plan bends** has the user's answer, and its rule is updated
- [ ] UI matches the brief inventory and frame cd-13 panels 1–3; no new kit primitive
- [ ] Version bump minor (VERSION, core/version.go, MARKETING_VERSION together)
- [ ] This plan: Status → Landed in #N (date); a Landed note lists every difference from the plan
- [ ] deployment-plan.md: map row status; completed.md: one short paragraph of what shipped
- [ ] Brief stays in spike-19/design/ (it gates S19-20); design/README.md notes S19-18 shipped CD-25
- [ ] Docs and comments updated per STEP-9
- [ ] PR description: what shipped, AC evidence, deviations, manual check
```

## 10. Manual check

Turn on System Settings → Keyboard → Keyboard navigation. Use the 110-Subject Source's graph at Regular and at Wide, light and dark.

1. Click empty canvas, Tab: the top-left card shows `cd-13` panel 1, a 3 pt focus-colour ring (the kit's) 2 pt off the edge and no kind ring. Tab through a dozen cards in reading order; an off-screen card scrolls in at the same zoom (AC-1.1, AC-1.6).
2. Space: panel 2, the kind ring against the card and the focus ring outside it, apart (AC-1.5).
3. Return: panel 3, the card raised and selected with no card ring, Edit ringed. Tab through the parts; each ring sits inside its part. An uncited card's ring is as strong as a cited card's (AC-2.1, AC-2.2).
4. On Add property: Return, "occ", Return, "Farmer", Return, then Escape three times: the row saved, then Add property ringed, then the card (AC-2.6, AC-2.7).
5. Return on a saved row: it opens in place; Escape twice returns to the card (AC-2.3, AC-2.5).
6. Enter a marriage bridge: the sentence, its rows, Add property, Delete; Return on the sentence opens Connect's term sheet (AC-2.10).
7. Click into the Citations control: the ring hides; click the focused card: it shows again. ⌃Tab leaves the canvas (AC-3.3, AC-1.7).
8. Keyboard navigation off: Tab leaves the canvas, Return on a selected card opens Edit, no ring shows (AC-3.1, AC-3.2).

## 11. Risks and stop conditions

**Stop and report if:**

- ⌃Tab never reaches `GraphCanvasDocumentView.keyDown` (the window takes it first).
- `becomeFirstResponder` during `selectNextKeyView` does not see `.selectingNext`.
- Escape in an empty open row leaves the keys anywhere but the canvas (`takeKeysIfNobodyHas`).
- `performCardAction` with a row's id no longer opens it in place.
- Two targets of one card overlap, so the parts' order changes a click.
- Frame `cd-13` and § 6 macOS disagree.

## 12. Open questions

None.

## 13. PR

**Title:** S19-18 — Tab between cards
**Body:** objective in one sentence; what shipped against each US; AC evidence; deviations from the plan; manual check; `Plan: docs/deployment-plan/spike-19/prs/S19-18-tab-between-cards.md`.
