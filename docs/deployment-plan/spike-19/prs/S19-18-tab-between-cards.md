# S19-18 — Tab between cards

**Status:** Draft — reshape awaiting the user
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
**Planned:** 2026-12-17 against `main` @ `dcd3f9c`
**Review:** [`S19-18-tab-between-cards.review.md`](S19-18-tab-between-cards.review.md) — Reshape · Not ready, round 1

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

With macOS keyboard navigation on, a researcher Tabs from card to card on the Evidence graph, top to bottom and then left to right, and sees a focus ring on the card reached. Return enters the card: Tab then cycles its Edit button, its saved rows, Add property, Delete, and Promote or Unpromote, and Return or Space presses the one focused. Escape goes back up to the card, then the card stays focused. The cards become reachable from the keyboard (Spike 18's audit M15).

**Why now.** Dogfood bar 9's "Tab moves between cards; Return enters a card and Escape leaves". S19-19 (regions, VoiceOver groups) and S19-20 (arrows move the focused card) build on the focus this PR adds.

**What stays.** With keyboard navigation off, every key on the canvas does what it does today. Clicks, drags, the arrows (they move the selected cards until S19-20), the open row's own key flow and its stops, VoiceOver's rotors and the cards' VoiceOver actions.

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
| AC-1.8 | A card focused; click another card | The ring moves to it. With no card focused, a click focuses none |
| AC-1.9 | Mary Ann Hale focused; she is deleted | The census household, now second, is focused |
| AC-1.10 | No cards; Tab | The keys go to the next view, as today |

**US-2.** As a keyboard researcher, I enter a card and work its parts so that I can add, edit or delete without the mouse.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-2.1 | John Henry Hale focused; Return | The card is selected; its Edit button is focused; the card's ring gives way to the part's |
| AC-2.2 | Tab six times inside | Name, Birth date, Add property, Delete, Promote, Edit |
| AC-2.3 | Return on Name; on Add property; on Edit; on Delete; on Promote | Name opens in place; the open row opens with the cursor in its property field; the Edit sheet; the delete confirm; the Promote page |
| AC-2.4 | Space on a part | As Return on it |
| AC-2.5 | Inside; Escape | The card is focused and still selected |
| AC-2.6 | Return on Add property; Escape in the empty property step | The row closes, the canvas has the keys, Add property is focused; Escape again focuses the card |
| AC-2.7 | On Add property: Return, "occ", Return, "Farmer", Return, Escape, Escape | The row saves; the fresh row closes; Add property, then the card, is focused |
| AC-2.8 | A promoted Person, entered | Its footer stops are the open handle, then Unpromote |
| AC-2.9 | A marriage bridge with a term and an extra Date row, entered | The sentence, Date, Add property, Delete; Return on the sentence opens the Connect sheet on its term |
| AC-2.10 | A bridge type with no term; a graph with no Artifact | No sentence stop; no Add property stop |
| AC-2.11 | Birth date focused inside; it is deleted from its row menu | Add property, now at its place, is focused |

**US-3.** As a researcher without keyboard navigation, I see no change.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-3.1 | Off; the canvas holds the keys; Tab | The keys go to the next view, as today; no ring |
| AC-3.2 | Off; a card selected; Return, then Space | The Edit sheet opens; Space activates the card; both as today |
| AC-3.3 | On; a card focused; click into the Citations control, then back on that card | The ring hides, then shows again |

## 3. Scope

| In | Covered by |
| --- | --- |
| The focus model: a pure value in the canvas kit with its key rules | STEP-1, D-1, D-2 |
| Tab and Shift-Tab between cards, wrapping; arrival from the key loop; ⌃Tab leaves | STEP-2, STEP-4, AC-1.1, AC-1.2, AC-1.3, AC-1.4, 1.7, 1.10 |
| Space selects the focused card; Return enters it; Escape leaves | STEP-4, AC-1.5, 2.1, 2.5 |
| The parts inside a card and Return or Space on each | STEP-3, STEP-4, AC-2.2, AC-2.3, AC-2.4, 2.8–2.10 |
| The focus follows a click; a gone card or part is replaced | STEP-4, STEP-5, AC-1.8, 1.9, 2.11 |
| Scroll to the focused card or part | STEP-5, AC-1.6 |
| The focused card's and part's ring (CD-25) | STEP-6, Manual check |
| Off: no change | STEP-2, AC-3.1, 3.2 |

| Out | Home |
| --- | --- |
| ⌃Tab to the page's next section; the toolbar and Citations control as sections; each region remembering its place | S19-19 |
| VoiceOver groups, labels and focus from the model; the board's "VO" lines | S19-19 |
| Arrows moving the focused card; panel 4 of `cd-13` | S19-20 |
| A ghost card placed by keyboard; the keyboard Connect picker | S19-21 |
| ⌘⌫ on a focused card or row; a Graph menu | S19-22 |
| A saved row's context menu from the keyboard | S19-22 |
| The open row's own Tab order (its control, then the Negative checkbox) | not planned: it stays the live row's (D-14) |

## 4. Current state

| Area | Where | Today |
| --- | --- | --- |
| Canvas keys | `macos/App/Features/GraphCanvas/GraphCanvasDocumentView.swift` `acceptsFirstResponder`, `doCommand(by:)`, `insertText(_:)`, `takeKeysIfNobodyHas()` | Takes first responder (since S19-08); Tab and Shift-Tab follow the key view loop; reports Return, Escape, Space, arrows to `onKey`. No Tab to the host, no ⌃Tab handling, no report of gaining or losing the keys |
| Keys | `macos/App/Features/GraphCanvas/Kit/GraphCanvasKey.swift` `GraphCanvasKey(selector:)` | No Tab cases |
| Scroll shell | `macos/App/Features/GraphCanvas/GraphCanvasScrollView.swift` `GraphCanvasScrollView` (`onKey`, `makeNSView`, `updateNSView`) | Passes `onKey` to the document only |
| Selection | `macos/App/Features/GraphCanvas/GraphCanvasSelection.swift` `GraphCanvasSelection` | `activated` is Space's today; no focus |
| Focus ring | `macos/App/Features/GraphCanvas/Kit/GraphCanvasFocusRing.swift` `GraphCanvasFocusRing(around:cornerRadius:)`, `paint(_:)` | Strokes outside its target; nothing on a card uses it |
| Key policy | `macos/App/Features/EvidenceGraph/EvidenceGraphModel+Selection.swift` `handleKey(_:hasFocus:)`, `KeyEffect` | Return on the one selected card opens Edit (a bridge: its term's Edit); Space activates it; Escape disarms, deactivates, deselects; arrows move the selection. No focus |
| Model | `macos/App/Features/EvidenceGraph/EvidenceGraphModel.swift` `selection`, `entry` | No focus beside the selection (S19-01's Next adds named this home) |
| Card actions | `macos/App/Features/EvidenceGraph/EvidenceGraphModel+CardActions.swift` `performCardAction(subjectID:actionID:)`, `editsTerm(subjectID:)`, `hasSentence(subjectID:)` | The one action table a click and VoiceOver run; Return on a part runs it too |
| Card targets | `macos/App/Features/EvidenceGraph/EvidenceSubjectCard.swift`, `EvidenceBridgeCard.swift` `actionTargets(…)`, action ids | Click order; no Tab order |
| Card state | `macos/App/Features/EvidenceGraph/EvidenceCanvasCard.swift` `EvidenceCanvasCard.State` | No focus field |
| Card paint | `macos/App/Features/EvidenceGraph/EvidenceCardView.swift` `paint()`, `paintSubjectShell`, `paintBridge` | Selected ring 1 pt (live 2 pt) in the kind's ink outside a Subject card; 2 pt `graphRing` outside a selected bridge; no focus ring. An uncited card paints at 0.76 alpha |
| Card regions | `macos/App/Features/EvidenceGraph/EvidenceSubjectCardLayout.swift`, `EvidenceBridgeCardLayout.swift` `hitMap` → `EvidenceCardLayout.regions` | Card-local rect per action id (Edit and Delete: 28 pt hits) |
| Document wiring | `macos/App/Features/EvidenceGraph/EvidenceGraphDocument.swift` `wirePointer()` (`onSelect`, `onRotorSelect`), `cards`, `revealOpenRow()`, the `EvidenceGraphHitRefresh.token` `onChange` | Clicks and rotor picks select; the open row is revealed at zoom 1 |
| View | `macos/App/Features/EvidenceGraph/EvidenceGraphView.swift` `handleKey(_:)`, `canvasPane` | Applies `KeyEffect`'s focus clear and moves |
| Tests | `macos/ProvenenciaTests/EvidenceGraphModelTests.swift` (`escapeDisarmsConnect`, `returnOnAConnectionEditsItsTerm`); `EvidenceGraphKeyRoutingHostedTests.swift` `Rig`; `HostedWindow.swift` `pressKey`, `TestKey` | Key policy; real keys through a hosted graph |

**Precedent.** `GraphCanvasSelection` (S19-01, [#1193](https://github.com/Jake-Robins-Studios/provenencia/pull/1193)): a pure value over string ids in the canvas, held by the model, tested plain. Copy its shape and tests. `revealOpenRow()` (S19-08) for the reveal. S19-13's hosted `Rig` for real keys; S19-13's targeted-row ring for painting a part's ring from its region.

## 5. Decisions

| ID | Decision | Why | Rejected |
| --- | --- | --- | --- |
| D-1 | `GraphCanvasFocus` in the canvas kit: a pure value over string ids with its key rules; `EvidenceGraphModel.cardFocus` holds it beside `selection` | Working rule "The canvas's focus model owns the cards"; a second host reuses it | Focus in the document view; rules in the model |
| D-2 | Order is the card's top, then its left, then its id; bridges included (user, 2026-12-17) | Predictable; every card's top comes from its row | Rows banded by height |
| D-3 | Tab moves the ring only. Space on a focused card selects it; Return enters it and selects it; the arrows keep moving the selection (user, 2026-12-17) | `cd-13` draws focused without selected, and the focused row on a selected card | Tab selects |
| D-4 | Inside a Subject card: Edit, the rows in card order, Add property, Delete, then Promote, or the open handle then Unpromote. Inside a bridge: its sentence when `hasSentence` and `editsTerm`, its extra rows, Add property, Delete. Add property is no stop while the cite availability is `.unavailable` (user, 2026-12-17, Edit first) | Edit has no other keyboard path once Return enters | Edit left out, as CD-25 said |
| D-5 | The parts come from the card's data (`focusParts` beside `actionTargets`), not from its layout | The model has the snapshot; the layout lives in the document | Parts read from hit targets |
| D-6 | The kit reads keyboard navigation in one place, `GraphCanvasDocumentView.keyboardNavigation` (default `NSApp.isFullKeyboardAccessEnabled`). Only with it on is Tab reported to the host, and an arrival from the key loop given its direction | Off means today's keys exactly (feature §7) | A flag on every host call |
| D-7 | Focus exists only once the keyboard has moved it: Tab, or an arrival. A click or a rotor pick moves an existing focus to its card. With no focus, Return, Space and Escape keep today's rules | Off, and mouse users, never see a ring | A click always focuses |
| D-8 | Tab wraps within the cards. ⌃Tab and ⌃⇧Tab go to the window's key loop from `keyDown`, before `interpretKeyEvents`. A Tab the host does not use (no cards) follows the key loop | Feature §7: the graph keeps Tab; ⌃Tab leaves (S19-19 makes it the next section) | Tab leaves after the last card |
| D-9 | Escape: an armed tool first, as today; then inside a card it leaves (selection kept); then today's chain. Focus stays on the card | Feature §7: Escape goes up one level | Escape clears focus |
| D-10 | A ring shows only while the canvas document is first responder (`canvasHasKeys`, from the kit's `GraphCanvasKeysChange`) | macOS shows focus only on the view with the keys; the open row's controls have their own | Ring always |
| D-11 | A focused card or part that is gone is replaced by the one now at its index in the order, clamped; none, nil. Reconciled when `EvidenceGraphHitRefresh.token` changes | The keyboard user keeps their place | Focus cleared |
| D-12 | `EvidenceCanvasCard.State.focus: EvidenceCardFocusMark?`; `EvidenceCardView` paints it last, after the alpha is restored, with `GraphCanvasFocusRing` (geometry in § 6 macOS) | One ring type for card and control (S19-03); an uncited card's ring keeps full strength | A second ring type |
| D-13 | On a change of `cardFocus`, the document reveals the focused part's region, else the card, with `revealMargin`, at the current magnification | AC-1.6; zoom is the researcher's | Zoom 1 as `revealOpenRow` |
| D-14 | Return or Space on a part runs `performCardAction` (the sentence runs `editTermActionID`); `KeyEffect` gains `location`, which the view goes to. Only while `inputMode == .idle`, as Return today | One action table for click, VoiceOver and keys | A key table |
| D-15 | The open row keeps its own stops (`EvidenceCardLiveRowView.stops`); the focus model does not order them | S19-09 D-2; Tab in the row is the row's | The model owns live stops |

**Rules this plan bends.** CD-25 said "the header's Edit is not a stop" → Return now enters, so Edit needs a stop → the user chose Edit as the first stop (2026-12-17) → CD-25, feature §7 and the working rule were updated with this plan; STEP-8 checks they still say so.

## 6. Design

### Codebase fit

| New *(this PR adds)* | Kind | Closest existing | Why not reuse or extend it |
| --- | --- | --- | --- |
| `GraphCanvasFocus` *(new)*, `macos/App/Features/GraphCanvas/Kit/GraphCanvasFocus.swift` | type | `GraphCanvasSelection` | Selection is what an action acts on; focus is where the keys are (D-3) |
| `GraphCanvasKeysChange` *(new)*: `.gained(GraphCanvasFocus.Step?)`, `.lost`, in `GraphCanvasKey.swift` | enum | `GraphCanvasControlState.isFocused` | That is a control's; this is the canvas's, with a direction |
| `GraphCanvasKey.tab`, `.backTab` *(new)*; `init?(selector:keyboardNavigation:)` replaces `init?(selector:)` | cases | `GraphCanvasKey` | Extended |
| `GraphCanvasDocumentView.keyboardNavigation`, `.onKeysChanged` *(new)*; `GraphCanvasScrollView.onKeysChanged` *(new)* | props | `onKey` | Beside it |
| `EvidenceSubjectCard.focusParts(for:availability:)`, `EvidenceBridgeCard.focusParts(for:availability:editsTerm:)` *(new)* | funcs | `actionTargets` | Tab order differs from click order; no frames |
| `EvidenceGraphModel+Focus.swift` *(new)*: `cardFocus`, `canvasHasKeys`, `cardFocusOrder`, `cardFocusParts(id:)`, `keysChanged(_:)`, `moveCardFocus(to:)`, `reconcileCardFocus()`, `focusMark(for:)` | file | `EvidenceGraphModel+Selection.swift` | It keeps the key policy, which calls these |
| `EvidenceCardFocusMark` *(new)*: `.card`, `.part(String)`; `EvidenceCanvasCard.State.focus` | enum, field | `targetedActionID` | A part or the card |
| `KeyEffect.location` *(new field)* | field | `performCardAction`'s return | Return on Promote leaves the graph |
| `GraphCanvasFocusTests.swift`, `EvidenceGraphFocusTests.swift` *(new)* | tests | `EvidenceGraphModelTests` | 3,800 lines already |

`GraphCanvasFocus` sketch:

```swift
struct GraphCanvasFocus: Equatable {
    enum Step: Equatable { case next, previous }
    struct Item: Equatable { var id: String; var origin: CGPoint }
    private(set) var itemID: String?
    private(set) var partID: String?          // inside an item only
    var isInside: Bool { partID != nil }
    static func order(_ items: [Item]) -> [String]                    // top, left, id (D-2)
    mutating func step(_ step: Step, order: [String], parts: [String]) -> Bool  // wraps; false: nothing to visit
    mutating func arrive(_ step: Step, order: [String])               // only when itemID is nil
    mutating func enter(parts: [String]) -> Bool                       // false: no item or no parts
    mutating func leave() -> Bool
    mutating func follow(_ id: String)                                 // a click (D-7)
    mutating func reconcile(order: [String], parts: (String) -> [String])  // D-11
}
```

**Builds on.** The precedents in § 4.
**Deletes.** `GraphCanvasKey.init?(selector:)` (replaced). Feature §7's sentence that the canvas turns down focus (done with this plan).
**Next adds.** S19-19: `cardFocus` and its order give the cards' VoiceOver groups, and ⌃Tab's branch in `keyDown` becomes the next section. S19-20: the arrows read `cardFocus.itemID` (its working rule). S19-21: the ghost starts beside `cardFocus.itemID`. S19-22: ⌘⌫ deletes the focused card or part.

### Reach

| New path or state | Destination | Checked: resets on the new id · handles a missing referent · shows the state |
| --- | --- | --- |
| Return on a part | `performCardAction` | Same ids a click sends; a gone row is reconciled first (D-11) |
| Enter selects a card while another card has an open row | `entry.selectionChanged(to:)` | Closes that row and discards it, as a click does (working rule "The row's key flow") |
| Return on Add property with `.needsCitation` | `newCitationLocation()` | Goes to New Citation, as a click does |

### Scale

At the map's Scale (110 Subjects, their bridges): a Tab sorts about 200 origins and rebuilds two card views (the old and new focus); a reconcile is one pass per hit-refresh token. No write, no query.

### Edges

- **Assumptions.** `order` is total (ties by id), so Tab never skips or repeats. A step from an id not in `order` uses the kept index. T-1.
- **Neighbors.** Same top: left first. Same top and left: id. One cell lower and further left: after. T-1.
- **Removed inputs.** The focused card deleted: the card now at its index, else the last; the last card deleted: nil. A focused row deleted: the part at its index. A part that stops being a stop (Add property going `.unavailable`): the same rule. T-1, T-4.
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

Frame `cd-13` in words:

1. **Focused card.** A 2 pt ring in `PVColor.borderFocus`, 2 pt outside the card's edge, following its corners; no kind ring. In code: `GraphCanvasFocusRing(around: card.insetBy(-(r + 2)), cornerRadius: PVRadius.md + r + 2)`, `r` being the card's own outer ring (a Subject: 2 live, 1 selected, else 0; a bridge: 2 selected, else 0).
2. **Focused and selected.** The selected ring against the card, then the 2 pt gap, then the focus ring. They never merge.
3. **Focused part.** The card keeps its selected look and shows no card ring. The part shows a 2 pt ring inside it, 1 to 3 pt in from its region's edge: `GraphCanvasFocusRing(around: region.insetBy(3, 3), cornerRadius: 3)`, `region` from `layout.regions[partID]` (`EvidenceSubjectCard.editPropertyActionID` for a row, the 28 pt hit for Edit and Delete, the footer band, the sentence).

`focusMark(for:)` gives `.card` when `cardFocus.itemID` is the card, not inside, and `canvasHasKeys`; `.part(id)` when inside; else nil. A ghost paints none.

Accessibility: unchanged here (S19-19).

### Strings

None — nothing new is spoken or shown in words.

## 7. Steps

**STEP-1 — The focus value**
Files: `macos/App/Features/GraphCanvas/Kit/GraphCanvasFocus.swift` *(new)*, `macos/ProvenenciaTests/GraphCanvasFocusTests.swift` *(new)*. Skill: `add-swift-test`.
Do: the sketch in Codebase fit, with D-2 and D-11.
Check: `scripts/test.sh swift -only-testing:ProvenenciaTests/GraphCanvasFocusTests` passes.

**STEP-2 — The canvas reports Tab and its keys**
Files: `GraphCanvasKey.swift`, `GraphCanvasDocumentView.swift`, `GraphCanvasScrollView.swift`.
Do: `.tab` and `.backTab` from `insertTab:` and `insertBacktab:` only when `keyboardNavigation` (D-6); `doCommand` falls back to the key loop when the host does not use them. `keyDown`: a Tab with Control goes to `selectNextKeyView` or, with Shift, `selectPreviousKeyView`, and returns (D-8). `becomeFirstResponder` reports `.gained(step)`, the step from `window.keyViewSelectionDirection` when `keyboardNavigation`, else nil; `resignFirstResponder` reports `.lost`. A pure `GraphCanvasKeysChange(direction:keyboardNavigation:)` maps the direction. The scroll view passes `onKeysChanged` in make and update, as `onKey`.
Check: T-2, T-3 pass; the existing key routing suite stays green.

**STEP-3 — A card's stops**
Files: `EvidenceSubjectCard.swift`, `EvidenceBridgeCard.swift`.
Do: `focusParts` per D-4, beside `actionTargets`; a row is a stop only on a cited card (as its target).
Check: T-5 passes.

**STEP-4 — The model's focus and keys**
Files: `EvidenceGraphModel+Focus.swift` *(new)*, `EvidenceGraphModel+Selection.swift`, `EvidenceCanvasCard.swift`, `macos/ProvenenciaTests/EvidenceGraphFocusTests.swift` *(new)*.
Do: `cardFocusOrder` from each card's `origin` (as `EvidenceCanvasCard.origin`); `cardFocusParts(id:)` from STEP-3 with `citeAvailability`, `hasSentence`, `editsTerm`. `handleKey`: `.tab`/`.backTab` step the focus (unhandled with no cards); Return and Space follow D-3, D-7, D-14; Escape D-9. `keysChanged` sets `canvasHasKeys` and arrives (AC-1.4). `focusMark(for:)` per § 6.
Check: T-4, T-6 pass; `EvidenceGraphModelTests` green.

**STEP-5 — Wire the graph**
Files: `EvidenceGraphView.swift`, `EvidenceGraphDocument.swift`.
Do: `handleKey` goes to `effect.location`; `onKeysChanged: model.keysChanged`. `onSelect` and `onRotorSelect` also call `moveCardFocus(to:)`. The hit-refresh `onChange` calls `reconcileCardFocus()`. `cards` sets `State.focus` from `focusMark(for:)`. `.onChange(of: model.cardFocus)` reveals (D-13).
Check: builds; T-7 passes.

**STEP-6 — The rings**
Files: `EvidenceCardView.swift`. Skill: `add-ui-component`.
Do: a private `paintFocus` after `restoreGraphicsState()` in `paint()`, per § 6 macOS. A throwaway capture may compare with `cd-13`; delete it before commit.
Check: the graph shows `cd-13` panels 1–3, light and dark (Manual check 1–3).

**STEP-7 — Real keys**
Files: `macos/ProvenenciaTests/EvidenceGraphKeyRoutingHostedTests.swift`.
Do: T-7 with the rig's `document.keyboardNavigation = { true }` (and `{ false }` for AC-3.1).
Check: `scripts/test.sh swift -only-testing:ProvenenciaTests/EvidenceGraphKeyRoutingHostedTests` passes.

**STEP-8 — Docs**
Files: `macos/App/Features/GraphCanvas/Kit/README.md` (the focus row, `GraphCanvasKeysChange`), `macos/App/Features/GraphCanvas/README.md` (Keys: Tab, ⌃Tab, the keys report), `completed.md`, `deployment-plan.md` (map row), this plan (status), `design/README.md` (S19-18 shipped CD-25).
Do: per the Definition of done. Confirm CD-25, feature §7 and the working rule "Tab moves the focus ring, not the selection" still match D-3 and D-4.
Check: links resolve; `scripts/lint.sh` prints `lint: PASS`.

Commits: one per behavior. The subject is one full imperative sentence that says what changed for the researcher, ending in a period ("Tab between cards on the Evidence graph."). No WIP commits.

## 8. Tests

| ID | Layer | File · test | Case: input → expected | Covers |
| --- | --- | --- | --- | --- |
| T-1 | Swift | `GraphCanvasFocusTests` *(new)* | `order`: two tops of 100 and one of 340 → the two by left, then the lower; equal top and left → by id. `step(.next)` from nil → first, at last → first; `.previous` from nil → last. `enter` → first part; `enter([])` false; inside, `step` cycles parts and wraps; `leave` keeps the item. `arrive` with an item → unchanged. `follow` with no item → none; same id inside → part kept. `reconcile`: item at index 1 of 3 gone → new index 1; last gone → new last; all gone → nil; part gone → part at its index | AC-1.1, AC-1.2, AC-1.3, AC-1.4, AC-1.8, AC-1.9, AC-2.11, D-2, D-11 |
| T-2 | Swift | `GraphCanvasFocusTests` `keyMapping` *(new)* | `insertTab:` with navigation → `.tab`, without → nil; `insertBacktab:` → `.backTab`; `insertNewline:` → `.return` either way | AC-3.1, D-6 |
| T-3 | Swift | `GraphCanvasFocusTests` `keysChange` *(new)* | `.selectingNext` with navigation → `.gained(.next)`; `.selectingPrevious` → `.gained(.previous)`; `.directSelection` → `.gained(nil)`; any without navigation → `.gained(nil)` | AC-1.4, D-6 |
| T-4 | Swift | `EvidenceGraphFocusTests` *(new)* | 3-card graph: `.tab` ×4 → John, Mary, census, John, selection empty; `.backTab` from none → census. Space → selection `[Mary]`. Return → selected, part `edit`; Escape → card focus, still selected; Escape → deselected, focus kept. No focus: Return → Edit sheet, Space → `selection.activated` (today). `moveCardFocus` with focus → moves; without → none. Mary gone, reconcile → census. Inside John, Birth date gone → `addProperty`. No cards: `.tab` unhandled | AC-1.1, AC-1.2, AC-1.3, AC-1.5, AC-1.8, AC-1.9, AC-1.10, AC-2.1, AC-2.5, AC-2.11, AC-3.2, D-3, D-7, D-9 |
| T-5 | Swift | `EvidenceGraphFocusTests` `parts` *(new)* | Cited Subject, two rows → `[edit, row1, row2, addProperty, delete, promote]`; promoted → `…, openHandle, unpromote`; `.unavailable` → no `addProperty`; bridge with a term and an extra row → `[sentence, row, addProperty, delete]`; no term → no `sentence` | AC-2.2, AC-2.8, AC-2.9, AC-2.10, D-4 |
| T-6 | Swift | `EvidenceGraphFocusTests` `returnOnParts` *(new)* | Return on a row → `entry.editingObservationID` set; Add property → `entry.liveSubjectID`; Promote → `location` is `locations.promoteLocation`; Space on a part → as Return. `focusMark`: focused card with keys → `.card`, without keys → nil, inside → `.part` | AC-2.3, AC-2.4, AC-3.3, D-10, D-14 |
| T-7 | Swift | `EvidenceGraphKeyRoutingHostedTests` *(new cases)* | On: Tab focuses the first card, the canvas keeps the keys; Return, Tab ×2 (Add property), Return → the row's control has the keys; Escape → the canvas has them, part `addProperty`; Escape → the card. ⌃Tab → the canvas has lost the keys. Off: Tab → the canvas has lost the keys, `cardFocus.itemID` nil | AC-1.7, AC-2.6, AC-2.7, AC-3.1 |

The rings' look (AC-1 frames, `cd-13`) is the Manual check, not a test.

Must stay green: everything `scripts/gate.sh` runs. Most likely to break: `EvidenceGraphKeyRoutingHostedTests`, `EvidenceCardLiveRowHostedTests`, `EvidenceGraphModelTests`.

## 9. Definition of done

```
- [ ] Every AC in §2 is true: test name or manual check line for each
- [ ] Every T-# in §8 exists and passes
- [ ] scripts/lint.sh prints lint: PASS before the implementer reports; the orchestrator's gate.sh --no-perf run, beside review, prints gate: PASS (no perf) (gofmt, go vet, go test, go-verify, Xcode tests with no Swift warning, catalog and plan-doc checks); the orchestrator's one full run on the head merged with main prints gate: PASS (perf.sh runs `go-perf` and `swift-perf` by what the branch changes (`scripts/perf.sh --help`))
- [ ] No Out line was implemented; no code outside §4 / §6 was refactored
- [ ] New user-facing copy is in L10n + Localizable.xcstrings; no stale strings left (none expected)
- [ ] Sweep: each renamed or deleted name `rg`'d by its old, qualified name across `.agents/`, `.cursor/rules/`, `docs/*.md` and `L10n.swift` with no hit left; `scripts/check-guidance-names.py` passes (lint.sh runs it)
- [ ] Every row of **Rules this plan bends** has the user's answer, and its rule is updated
- [ ] UI matches the brief inventory and frame cd-13 panels 1–3; no new kit primitive
- [ ] Version bump minor (VERSION, core/version.go, MARKETING_VERSION together)
- [ ] This plan: Status → Landed in #N (date); a Landed note lists every difference from the plan
- [ ] deployment-plan.md: map row status; completed.md: one short paragraph of what shipped
- [ ] Brief stays in spike-19/design/ (it gates S19-20); design/README.md notes S19-18 shipped CD-25
- [ ] Docs updated per STEP-8: both canvas READMEs
- [ ] PR description: what shipped, AC evidence, deviations, manual check
```

## 10. Manual check

Turn on System Settings → Keyboard → Keyboard navigation. Use the 110-Subject Source's graph at Regular and at Wide, light and dark.

1. Click empty canvas, Tab: the top-left card shows `cd-13` panel 1, a 2 pt focus-colour ring 2 pt off the edge and no kind ring. Tab through a dozen cards: top to bottom, then left to right; an off-screen card scrolls into view at the same zoom (AC-1.1, AC-1.6).
2. Space: panel 2, the kind ring against the card and the focus ring outside it, apart (AC-1.5).
3. Return: panel 3, the card selected with no card ring, Edit ringed. Tab through each part; each ring sits inside its part. An uncited card's ring is as strong as a cited card's (AC-2.1, AC-2.2).
4. On Add property: Return, "occ", Return, "Farmer", Return, then Escape three times: the row saved, then Add property ringed, then the card (AC-2.6, AC-2.7).
5. Return on a saved row: it opens in place; Escape twice returns to the card (AC-2.3, AC-2.5).
6. Enter a marriage bridge: the sentence, its rows, Add property, Delete; Return on the sentence opens Connect's term sheet (AC-2.9).
7. Click into the Citations control: the ring hides; click the focused card: it shows again. ⌃Tab leaves the canvas (AC-3.3, AC-1.7).
8. Keyboard navigation off: Tab leaves the canvas, Return on a selected card opens Edit, no ring shows (AC-3.1, AC-3.2).

## 11. Risks and stop conditions

| Risk | Mitigation |
| --- | --- |
| `keyViewSelectionDirection` is `.directSelection` during a Tab into the canvas | T-3 pins the mapping; the manual check's first Tab shows it |
| A part ring hides under the open row's paint | The open row replaces its part; no ring while the canvas lacks the keys |
| Entering a card discards another card's typed row | The same rule as a click (Reach) |

**Stop and report if:**

- ⌃Tab never reaches `GraphCanvasDocumentView.keyDown` (the window takes it first).
- `becomeFirstResponder` during `selectNextKeyView` does not see `.selectingNext`.
- Escape in an empty open row leaves the keys anywhere but the canvas (`takeKeysIfNobodyHas`).
- `performCardAction` with a row's id no longer opens it in place.
- Frame `cd-13` and § 6 macOS disagree.

## 12. Open questions

None.

## 13. PR

**Title:** S19-18 — Tab between cards
**Body:** objective in one sentence; what shipped against each US; AC evidence; deviations from the plan; manual check; `Plan: docs/deployment-plan/spike-19/prs/S19-18-tab-between-cards.md`.
