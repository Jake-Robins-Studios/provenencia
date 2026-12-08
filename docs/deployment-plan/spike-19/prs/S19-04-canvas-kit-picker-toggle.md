# S19-04 — Canvas kit: type-ahead picker and toggle

**Status:** Landed in #1205 (2026-12-08)
**Spike / slice:** Spike 19 · Slice 1 — Foundations
**Map row:** [`../deployment-plan.md`](../deployment-plan.md#pr-map)
**Brief:** — (no chrome change: nothing a researcher sees changes; the pieces are drawn only in the Debug-build gallery, per the map)
**Board:** —
**Depends on:** S19-03 (landed [#1200](https://github.com/Jake-Robins-Studios/provenencia/pull/1200))
**Blocks:** S19-08
**Branch:** `s19-04-canvas-kit-picker-toggle`
**Version bump:** patch — the shipped app gains kit code no researcher reaches yet, as S19-03 ([`docs/versioning.md`](../../../versioning.md))
**Skills to load:** [`add-ui-component`](../../../../.agents/skills/add-ui-component/SKILL.md), [`add-swift-test`](../../../../.agents/skills/add-swift-test/SKILL.md)
**Rules that bind:** `.cursor/rules/macos-client.mdc`, `.cursor/rules/swift-tests.mdc`, `.cursor/rules/design-system-layers.mdc`, `.cursor/rules/macos-l10n.mdc`
**Context:** [feature §3 "The row's key flow"](../evidence-entry-on-cards.md#the-rows-key-flow), [feature §7](../evidence-entry-on-cards.md#7-keyboard-and-voiceover), [feature §8](../evidence-entry-on-cards.md#8-an-appkit-component-library-for-the-canvas), [the canvas kit README](../../../../macos/App/Features/GraphCanvas/Kit/README.md), [S19-03's plan](S19-03-canvas-kit-live-field.md); working rules: "The canvas form is hand-built AppKit", "The canvas controls are bespoke where the card needs them", "The canvas picker's list floats and opens on typing"
**Planned:** 2026-12-08 against `main` @ `c6cd795`
**Review:** [`S19-04-canvas-kit-picker-toggle.review.md`](S19-04-canvas-kit-picker-toggle.review.md) — Fits with changes / Ready with changes, 2 rounds, no open blocker; 5,923 words, over budget with the user's agreement (2026-12-08)


**Landed:** differences from the plan. The version is 0.75.7, not the next patch of 0.75.5: `main` was at 0.75.6. `GraphCanvasPickerListLayout.shownRows` is exposed (not private) so the list view paints only the rows the layout fits; `GraphCanvasPickerListView` takes `init(font:)`; an open picker re-lands with `land` (not `type`) when its query is blank, so an arrow-opened list stays open when options change; the hosted suite adds `clickOutsideCloses`; the `PVSwitch` size statics are `nonisolated`; the `TestKey` left arrow is sent with `pressKey` directly in `arrowsGoToOnOtherCommand`. The list view sets `acceptsMouseMovedEvents` on its panel. In review: the toggle flips on a release inside it after a press on it, not on `mouseDown` (STEP-4), as `PVSwitch` does; the picker view keeps its matches and filters once per query or options change; the picker scrolls by the rows the list shows.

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

The canvas kit gets its last two controls before a card goes live: a **type-ahead picker** (a canvas input whose floating list opens when you type, filters, moves with the arrows, picks with Return, and clears then leaves with Escape) and a **toggle** (an on/off switch for the row's polarity). The picker presents and closes its list through the design system's popup machinery and shares its matching, highlight and speech rules ([feature §8](../evidence-entry-on-cards.md#8-an-appkit-component-library-for-the-canvas)).

**Why now.** S19-08's Add property row is this picker followed by S19-03's input, and S19-09's polarity is this toggle; both need the key path proven in hosted tests first.

**What stays.** Every Evidence graph card; `PVComboBox`, `PVTextArea`'s completion list, `.pvPopupList` and `.pvPopup` behave as today.

## 2. User stories

**US-1.** As a researcher in a live card, I type part of a property's name and pick it from a list with Return.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-1.1 | Picker focused, nothing typed | No list shows; Return reports nothing |
| AC-1.2 | Options Occupation, Residence, Religion; type "re" | The list shows Residence, Religion (label-prefix band, caller's order), Residence highlighted |
| AC-1.3 | Type "occ", Return | `onPick` hears Occupation once; the field shows "Occupation"; the list closes |
| AC-1.4 | Type "zzz" | The list shows the host's empty line; Return reports nothing |
| AC-1.5 | Nothing typed, ↓ | The list opens with every option, the first highlighted; ↓ ↓ highlights the third; ↑ at the first stays there |
| AC-1.6 | Typed "re", list open, Escape; then Escape again | First: the field and query are empty and the list closed, nothing reported; second: `onCommand(.cancel)` once |
| AC-1.7 | Typed "re", then delete both characters | The list closes |
| AC-1.8 | List open; the field loses focus, a click lands outside the field and list, or the window resigns key | The list closes; the typed text stays |
| AC-1.9 | List open; click a row | `onPick` hears that row's option; a disabled row takes no click and is never highlighted |
| AC-1.10 | 300 options; type "item" | At most 8 rows show; ↓ past the eighth scrolls to keep the highlighted row in view |
| AC-1.11 | A label contains the typed text | The span is marked as `PVComboBox` marks it |
| AC-1.12 | VoiceOver on; type "re", then ↓ | It hears the count with Residence and its position, then Religion and its position |

**US-2.** As a researcher in a live card, I flip a toggle with a click or Space.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-2.1 | Toggle off; click it | It is on; `onChange` hears `true` once |
| AC-2.2 | Keyboard navigation on; toggle focused; Space | It flips and shows the ring while focused |
| AC-2.3 | Toggle focused; Return, then Escape | `onCommand(.submit)` once, then `.cancel` once; the value is unchanged |
| AC-2.4 | Keyboard navigation off | The toggle refuses focus and Tab skips it; a click still flips it |
| AC-2.5 | Disabled toggle | A click and VoiceOver's press do nothing; it refuses focus |
| AC-2.6 | VoiceOver on a toggle labelled "Negative" | It reads "Negative", a switch, and on or off; its press flips it |

**US-3.** As the user, I check both controls in the gallery.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-3.1 | Debug build, Canvas Kit Gallery | Picker and Toggle sections appear after Input (manual checks 1 to 4) |

## 3. Scope

| In | Covered by |
| --- | --- |
| One command for every canvas control; the input's extra-selector and focus hooks | STEP-1 |
| Shared design-system pieces: the selector move table, the highlight's landing, the AppKit route to the popup watcher, the popup-list frame, the speech announcer, the panel host's AppKit content, the switch's sizes | STEP-2, STEP-3, STEP-4 |
| Picker: state and list layout | STEP-5, AC-1.1 to AC-1.7, AC-1.10 |
| Picker: list view and picker view | STEP-6, STEP-7, AC-1.1 to AC-1.12 |
| Toggle: layout, state, view; the kit's one keyboard-navigation reading | STEP-8, AC-2.1 to AC-2.6 |
| Gallery: Picker and Toggle sections | STEP-9, AC-3.1 |
| Kit README, `add-ui-component` line, close out | STEP-10 |

| Out | Home |
| --- | --- |
| Property lists, Subject types, any Evidence type; the picker in a card | S19-08 |
| The card's look of the picker, list and toggle (S19-D3 draws them) | S19-08, S19-09 |
| A picker "create what you typed" row (custom property) | S19-08, if S19-D3 draws one |
| The toggle on a row, saved polarity | S19-09 |
| A live card's focus model, Tab between cards | S19-18 |
| Home, End and Page keys in `PVTextArea`'s completion list | not planned |
| `.pvPopupList`'s coordinator moved onto one shared AppKit presenter | not planned: the shared frame function and announcer leave no copy |
| Remote (search-as-you-type) results in the picker | not planned |

## 4. Current state

| Area | Where | Today |
| --- | --- | --- |
| Command | `macos/App/Features/GraphCanvas/Kit/GraphCanvasInput.swift` `GraphCanvasInputCommand`; `README.md` type table | Named for the input; the toggle and picker report the same two commands |
| Input view | `macos/App/Features/GraphCanvas/Kit/GraphCanvasInputView.swift` `GraphCanvasInputView`, `control(_:textView:doCommandBy:)`, private `GraphCanvasInputTextField.onFocusChange` | Every selector but Return and Escape goes to the field editor, so arrows cannot reach a picker; focus changes are not reported out |
| Live content | `macos/App/Features/GraphCanvas/Kit/GraphCanvasLiveContentView.swift` `stops` | Owns which views Tab visits; reads no keyboard setting |
| Matching | `macos/App/DesignSystem/Components/ComboBox/PVComboBox.swift` `PVComboBoxOption`, `PVComboBoxMatch.filter`; `macos/App/Platform/TextMatch.swift` `TextMatch.range(of:in:)` | Pure, AppKit-safe. `PVComboBoxHighlight` builds SwiftUI attributes an AppKit painter cannot draw |
| Landing | `PVComboBox.swift` `PVComboBox.resetActiveRow()` | The Spotlight rule (land with a query, clear without) written inside the SwiftUI view |
| Highlight | `macos/App/DesignSystem/Components/PopupList/PVPopupList.swift` `PVPopupListHighlight` | Pure; keyed by SwiftUI `KeyEquivalent` |
| Selectors | `macos/App/DesignSystem/Components/TextArea/PVTextArea.swift` `PVTextAreaCompletionSession.handle(_:)` | Maps `moveUp:` / `moveDown:` onto the highlight inline; the AppKit list state closest to the picker's |
| Framing | `PVPopupList.swift` `PVPopupListWindow.Coordinator.frame()`, `PVPopupListPlacement.popupFrame` | The anchor-to-screen-frame steps live inside the SwiftUI coordinator |
| Closing | `macos/App/DesignSystem/Components/Popup/PVPopup.swift` private `PVPopupWatcherView`, `PVPopupRepresentable`, `PVPopupOptions`; `.agents/skills/add-ui-component/SKILL.md` "Every floating popup closes through `.pvPopup`" | The watcher is an `NSView`, reachable only through the SwiftUI wrapper |
| Panel | `macos/App/DesignSystem/Components/Popup/PVPopupWindowHost.swift` `PVPopupWindowHost` | The panel's content is always its lazy `NSHostingView` |
| Speech | `PVPopupList.swift` `PVPopupListSpeech.utterance(from:to:)`; `macos/App/DesignSystem/Components/Announce/PVAnnounce.swift` private `PVChangesAnnouncer` | The once-per-turn announcer is private to the SwiftUI modifier |
| Switch | `macos/App/DesignSystem/Components/Switch/PVSwitch.swift` `PVSwitch.track`, private `trackOff` | 32×18, 14 and `isOn ? 16 : 2` as literals |
| Gallery | `macos/App/Features/GraphCanvas/Kit/Gallery/GraphCanvasKitGallery.swift` `GraphCanvasKitGallery.body` (`section(_:_:)`), `GraphCanvasKitGalleryInputs` wrapping `GraphCanvasKitGalleryInputsView`; `macos/App/Features/GraphCanvas/Kit/Gallery/GraphCanvasKitGalleryCanvas.swift` (input wiring, `onCommand`) | Appearance, Input, Focus ring, Live item |
| Tests | `macos/ProvenenciaTests/HostedWindow.swift` `TestKey`, `pressKey`, `typeText`, `makeCanvasInput`; private `mainQueueTurn()` in `macos/ProvenenciaTests/SourcesOutlineHostedTests.swift` and `macos/ProvenenciaTests/PVScrollMemoryHostedTests.swift`; arrow codes with `[.numericPad, .function]` in `SourcesOutlineHostedTests`; `GraphCanvasInputTests`, `GraphCanvasInputHostedTests`, `PVComboBoxTests`, `PVPopupListTests`, `PVPopupTests` | No arrow or Space in `TestKey`; two copies of `mainQueueTurn` |

**Precedent.** S19-03 ([#1200](https://github.com/Jake-Robins-Studios/provenencia/pull/1200)): copy the input's split, its hosted tests through `pressKey` on a `.hostedWindows` suite, and its gallery section shape (`GraphCanvasKitGalleryInputs` / `GraphCanvasKitGalleryInputsView` under `section`). `PVTextAreaCompletionSession` is the AppKit list-over-a-field state to copy the shape of.

## 5. Decisions

| ID | Decision | Why | Rejected |
| --- | --- | --- | --- |
| D-1 | The list floats in a child panel under the field, off the card; it shows only once something is typed or ↑/↓ is pressed (user, 2026-12-08) | The researcher's answer, now a working rule | A list inside the card; a list on focus |
| D-2 | The list presents in a `PVPopupWindowHost` with AppKit content, framed by the shared `PVPopupListPlacement.screenFrame`, and closes through `PVPopupWatcherView` with `PVPopupOptions.popupList`, the options `.pvPopupList` passes | One panel, one framing, one closing rule; `.pvPopupList` itself needs a SwiftUI anchor | `.pvPopupList` in a hosting view; own observers |
| D-3 | The list is a hand-painted `NSView` drawing only its visible rows, at most 8, from `PVComboBoxOption`s; it takes values and reports hover, pick and scroll | 300 options; the card's look is S19-D3's; the kit's thin-view rule | `PVPopupListCard`; an `NSTableView`; a view that reaches into the picker |
| D-4 | Rules shared with the `PV*` controls are the ones in Builds on; the picker adds none of its own beyond D-5 | Working rule "bespoke where the card needs them" | — |
| D-5 | Not shared, by name: `PVComboBoxHighlight` (SwiftUI attributes; the span comes from `TextMatch.range`); `PVComboBoxMatch.returnAction` (no committed label); the combo box's two-stage Escape: the picker's Escape clears and closes, then a second reports `.cancel`; Tab picks nothing | The card's key flow: Escape in an empty picker closes the row ([feature §3](../evidence-entry-on-cards.md#the-rows-key-flow)) | The combo box's contract |
| D-6 | Only ↑ and ↓ open a closed list, landing on the first enabled row; Home, End, Page and ⌘↑/⌘↓ move the highlight only while open, else the caret | Keys keep their text meaning when no list shows | Every move key opening the list |
| D-7 | The picker composes a `GraphCanvasInputView` with two new hooks (Codebase fit); its Tab stop is the input's `keyView` | One text path (IME, undo, VoiceOver) | A second text field class |
| D-8 | `GraphCanvasInputCommand` becomes `GraphCanvasControlCommand` in its own file, and `GraphCanvasInputState` becomes `GraphCanvasControlState` (focus, enabled, `showsRing`) beside it; the toggle state holds one | Three controls report the same keys and the same ring rule; S19-18 and the kit button change one struct | Toggle-only copies |
| D-9 | The kit reads keyboard navigation in one place, `GraphCanvasLiveContentView.keyboardNavigation`; a toggle asks its nearest live content ancestor (none: no focus; the kit contract puts every control in live content). Focus needs it and `isEnabled`; a click flips without focus | [Feature §7](../evidence-entry-on-cards.md#7-keyboard-and-voiceover); S19-18 and the kit button use the same slot | A closure per control |
| D-10 | Toggle keys: a bare Space flips; Return and Escape go through `interpretKeyEvents` to the command; `insertTab:` / `insertBacktab:` call `window?.selectNextKeyView(nil)` / `selectPreviousKeyView(nil)` | The row's key flow keeps Return and Escape for the card | Return flipping it |
| D-11 | The toggle's look and sizes are `PVSwitch`'s, read from its statics; accessibility role `.checkBox`, subrole `.switch`, value `NSNumber` 0 or 1 | No brief gates S19-04; S19-09 restyles from S19-D3 | A card look ahead of S19-D3 |
| D-12 | Until S19-D3 the list uses design-system tokens: the popup list's own: fill `surfaceCard`, 1 pt `borderDefault`, radius `PVRadius.md`, highlighted row `surfaceSelected`, disabled rows at 0.42 opacity, label `textPrimary`, empty line `textMuted` italic; subtexts are matched but not painted | Gallery only; S19-08 restyles | — |

**Rules this plan bends.**

| Rule | Decision | User's answer | Step |
| --- | --- | --- | --- |
| `add-ui-component`: "A floating list under a field is one `.pvPopupList`" | D-2 | Map scope entry S19-04: "Whether its list presents through `pvPopupList` is the plan's call" (user, 2026-12-07); the list floats (user, 2026-12-08) | STEP-10 names the AppKit route: `PVPopupWindowHost` + `PVPopupWatcherView` + `screenFrame` |

## 6. Design

### Codebase fit

| New *(this PR adds)* | Kind | Closest existing | Why not reuse or extend it |
| --- | --- | --- | --- |
| `GraphCanvasControlCommand.swift` *(new)*: `GraphCanvasControlCommand`, `GraphCanvasControlState` | type | `GraphCanvasInputCommand`, `GraphCanvasInputState` | Renames, moved (D-8) |
| `GraphCanvasInputView.onOtherCommand`, `.onFocusChange` *(new)* | func | `onCommand` | Extends the input (D-7) |
| `PVPopupListHighlight.Move` with `init?(selector:)` *(new)*; `PVPopupListHighlight.move(_ move:count:isDisabled:)` and `reset(hasQuery:count:isDisabled:)` *(new)* | type / func | `PVTextAreaCompletionSession.handle`, `PVComboBox.resetActiveRow` | One table and one landing; both callers move onto them |
| `PVPopupListPlacement.screenFrame(anchor:anchorRect:width:alignment:contentHeight:maxHeight:)` *(new)* | func | `PVPopupListWindow.Coordinator.frame()` | Extracted; the coordinator calls it |
| `PVPopupWatcherView` (with `hitTest` nil) and `PVChangesAnnouncer` made internal; `PVPopupOptions.popupList` *(new)* | component | themselves | The AppKit route to the one closing rule and the one announcer |
| `PVPopupWindowHost.init(hasShadow:content:)` *(new)* | func | `init(hasShadow:)` | Extends the one panel host |
| `PVSwitch.trackSize`, `thumbDiameter`, `thumbInset`, `trackOff` internal *(new statics)* | value | `PVSwitch.track` literals | The body and the toggle read them |
| `GraphCanvasPicker.swift` *(new)*: `GraphCanvasPickerState`, `GraphCanvasPickerListLayout` | type | `PVTextAreaCompletionSession` | That session is `@Observable`, tied to a text view's caret context |
| `GraphCanvasPickerListView.swift` *(new)* | component | `PVPopupListCard` | SwiftUI (D-3) |
| `GraphCanvasPickerView.swift` *(new)* | component | `PVComboBox` | SwiftUI; its own look and key path (working rule) |
| `GraphCanvasToggle.swift` *(new)*: `GraphCanvasToggleLayout`, `GraphCanvasToggleState` | type | `PVSwitch` | SwiftUI |
| `GraphCanvasToggleView.swift` *(new)* | component | `PVSwitch` | SwiftUI |
| `GraphCanvasLiveContentView.keyboardNavigation` *(new)* | value | — | D-9 |
| Gallery `GraphCanvasKitGalleryPicker` / `…PickerView`, `GraphCanvasKitGalleryToggles` / `…TogglesView` *(new, `#if DEBUG`)* in `GraphCanvasKitGallery.swift` | file-private | `GraphCanvasKitGalleryInputs` | Same shape |
| `macos/ProvenenciaTests/HostedWindow.swift`: `TestKey.up`, `.down`, `.space`; `mainQueueTurn()`; `makeCanvasPicker(options:)` *(new)* | helper | `TestKey`, two private `mainQueueTurn` | Extends; the two copies move onto it |

**Builds on.** `PVComboBoxOption`, `PVComboBoxMatch.filter`, `PVPopupListHighlight` (with `Move` and `reset`), `PVPopupListSpeech` through `PVChangesAnnouncer` and `AccessibilityAnnouncement.post`, `PVPopupListPlacement`, `PVPopupWindowHost`, `PVPopupWatcherView` with `PVPopupOptions.popupList`, `TextMatch.range`, `PVPainter`, `PVTextMetrics`, `GraphCanvasFocusRing`, `GraphCanvasInputView`.
**Deletes.** `GraphCanvasInputCommand`; `PVTextAreaCompletionSession.move(_:)`'s inline mapping; `PVComboBox.resetActiveRow`'s inline land-or-clear; the two private `mainQueueTurn` copies; the frame steps inside `Coordinator.frame()`.
**Next adds.** S19-08's property step (Subject type's properties, unused first); S19-09's polarity toggle; S19-18's focus model takes over `keyboardNavigation`; S19-21's Connect picker.

Signatures that cross files:

```swift
enum GraphCanvasControlCommand: Equatable { case submit, cancel; init?(selector: Selector) }
// GraphCanvasInputView
var onOtherCommand: ((Selector) -> Bool)?   // asked after the command; true: taken
var onFocusChange: ((Bool) -> Void)?

extension PVPopupListHighlight {
    struct Move: Equatable { let key: KeyEquivalent; let command: Bool
        init?(selector: Selector) }          // table below
    mutating func move(_ move: Move, count: Int, isDisabled: (Int) -> Bool)
    mutating func reset(hasQuery: Bool, count: Int, isDisabled: (Int) -> Bool)   // land, else clear
}
extension PVPopupListPlacement {
    @MainActor static func screenFrame(anchor: NSView, anchorRect: CGRect?, width: CGFloat?,
        alignment: HorizontalEdge, contentHeight: CGFloat, maxHeight: CGFloat) -> CGRect?
}
// PVPopupWindowHost
init(hasShadow: Bool, content: NSView)      // rootView and fittingSize assert it was the SwiftUI init

struct GraphCanvasPickerState: Equatable {
    private(set) var query = ""; private(set) var isOpen = false
    private(set) var highlight = PVPopupListHighlight(); private(set) var firstVisibleRow = 0
    func visibleOptions(_ options: [PVComboBoxOption]) -> [PVComboBoxOption]
    mutating func type(_ text: String, options: [PVComboBoxOption])
    mutating func setQuery(_ text: String)                       // code set: closes, never opens
    mutating func optionsChanged(_ options: [PVComboBoxOption])
    mutating func move(_ move: PVPopupListHighlight.Move, options: [PVComboBoxOption]) -> Bool   // true: taken
    mutating func hover(row: Int, options: [PVComboBoxOption])
    mutating func scroll(by rows: Int, options: [PVComboBoxOption])
    mutating func pick(row: Int?, options: [PVComboBoxOption]) -> PVComboBoxOption?   // nil row: the highlight
    mutating func escape() -> Bool                                // true: report .cancel
    mutating func close()
    func speech(options: [PVComboBoxOption], emptyLine: String) -> PVPopupListSpeech?   // nil while closed
}
struct GraphCanvasPickerListLayout: Equatable {
    static let maxVisibleRows = 8, paddingY: CGFloat = 4, rowPaddingX: CGFloat = 8, rowPaddingY: CGFloat = 4
    init(width: CGFloat, font: NSFont, rowCount: Int)            // 0: one empty line
    let size: CGSize; let rowHeight: CGFloat
    func rowRect(slot: Int) -> CGRect; func textRect(slot: Int) -> CGRect; func slot(at point: CGPoint) -> Int?
    static func firstVisible(showing row: Int, current: Int, rowCount: Int) -> Int
    static func markRect(label: String, query: String, font: NSFont, in text: CGRect) -> CGRect?
}
final class GraphCanvasPickerListView: NSView {                  // flipped
    func show(rows: [PVComboBoxOption], highlighted: Int?, firstVisible: Int, query: String,
              emptyLine: String?, layout: GraphCanvasPickerListLayout)
    var onHover: ((Int) -> Void)?; var onPick: ((Int) -> Void)?; var onScroll: ((Int) -> Void)?   // absolute rows
}
final class GraphCanvasPickerView: NSView {                      // flipped; the input's size
    init(width: CGFloat, font: NSFont, placeholder: String, accessibilityLabel: String,
         emptyLine: @escaping (String) -> String)                // receives the trimmed query
    var options: [PVComboBoxOption]                              // didSet: state.optionsChanged
    var text: String { get set }                                 // get: state.query; set: state.setQuery
    private(set) var state: GraphCanvasPickerState
    var keyView: NSView { get }; let listView: GraphCanvasPickerListView
    var onPick: ((PVComboBoxOption) -> Void)?; var onCommand: ((GraphCanvasControlCommand) -> Void)?   // .cancel only
    var listFrameOnScreen: CGRect? { get }
}
struct GraphCanvasToggleLayout: Equatable {
    init()   // size = PVSwitch.trackSize + 2 × GraphCanvasFocusRing.width each way; track at (width, width)
    let size: CGSize; let track: CGRect; let ring: GraphCanvasFocusRing
    func thumb(isOn: Bool) -> CGRect                             // view coordinates
}
struct GraphCanvasToggleState: Equatable {
    var isOn = false; var control = GraphCanvasControlState()
    mutating func flip() -> Bool                                 // false when disabled
}
final class GraphCanvasToggleView: NSView {                      // flipped
    init(isOn: Bool, accessibilityLabel: String)
    var isOn: Bool { get set }                                   // code set: no onChange
    var isEnabled: Bool { get set }; private(set) var state: GraphCanvasToggleState
    var onChange: ((Bool) -> Void)?; var onCommand: ((GraphCanvasControlCommand) -> Void)?
}
// GraphCanvasLiveContentView
var keyboardNavigation: () -> Bool = { NSApp.isFullKeyboardAccessEnabled }
```

**`Move(selector:)`:** `moveUp:` ↑, `moveDown:` ↓, `moveToBeginningOfDocument:` ⌘↑, `moveToEndOfDocument:` ⌘↓, `scrollToBeginningOfDocument:` Home, `scrollToEndOfDocument:` End, `scrollPageUp:` and `pageUp:` Page Up, `scrollPageDown:` and `pageDown:` Page Down. `PVTextAreaCompletionSession.handle` keeps only ↑ and ↓ (`key` `.upArrow` / `.downArrow` with `command` false), so it behaves as today.

**State rules** (T-3):

- `type`: `query = text`; blank after trimming → `close()`; else open, `firstVisibleRow` 0, `highlight.reset(hasQuery: true, …)` over the visible options.
- `setQuery`: `query = text`, `close()`. `optionsChanged`: when open, as `type(query)`.
- `move`: closed → ↑ or ↓ opens, `highlight.land`, `firstVisibleRow` 0, true; any other key false. Open → `highlight.move`, then `firstVisibleRow = firstVisible(showing: highlight index, …)`, true.
- `hover`: `highlight.hover`. `scroll`: `firstVisibleRow` + rows, clamped to `0 … max(0, count − 8)`; the highlight stays.
- `pick`: open, the row (or the highlight) is an enabled visible option → `query = option.label`, `close()`, the option; else nil.
- `escape`: open or `query` non-empty → `query = ""`, `close()`, false; else true. `close`: `isOpen` false, `highlight.clear()`, `firstVisibleRow` 0.
- `firstVisible`: `row` < 0 or inside `current ..< current + 8` → `current`; above → `row`; below → `row − 7`; clamped to `0 … max(0, rowCount − 8)`.
- `speech`: nil when closed; else `PVPopupListSpeech(rows: visible, highlight:, emptyLine: visible.isEmpty ? emptyLine : nil, label: \.spokenLabel)`.

**The picker view** (STEP-7): its input (`GraphCanvasInputLayout(width:font:)`) at (0, 0) and, behind it, a `PVPopupWatcherView` filling its bounds (`options` as D-2, `close` → `state.close()` then sync, `isPresented` = `state.isOpen`). Input `onTextChange` → `state.type`; `onOtherCommand` → `Move(selector:)` → `state.move`; `.submit` → `state.pick(row: nil)` → on an option, `onPick`; `.cancel` → `escape()` → true: `onCommand(.cancel)`; `onFocusChange(false)` → `close()`. The list view's `onHover` / `onScroll` / `onPick` call `state.hover` / `scroll` / `pick(row:)`. After each change, `sync()`: `state.query` is the field's one source (`if input.text != state.query { input.text = state.query }`; no handler writes `input.text`); the list view's `show(…)` with the visible options and `emptyLine(trimmed query)`; open → host (`PVPopupWindowHost(hasShadow: true, content: listView)`, `anchor = self`) shows or re-frames at `screenFrame(anchor: self, anchorRect: input.layout.chrome on screen, width: chrome width, alignment: .leading, contentHeight: layout.size.height, maxHeight: layout.size.height)`; closed → `hide()`; `host.onFollow` re-frames; a `PVChangesAnnouncer` takes `state.speech` with `PVPopupListSpeech.utterance`. `viewWillMove(toWindow: nil)` → `close()` and `host.tearDown()`.

**The list view** (STEP-6): flipped, `acceptsFirstMouse` true, a tracking area `[.mouseMoved, .activeAlways, .inVisibleRect]` (the panel is never key). `rowHeight` = `ceil(PVTextMetrics.fontLineHeight(font) + 2 × rowPaddingY)`; `size.height` = shown rows (the empty line counts as one) × `rowHeight` + 2 × `paddingY`; `textRect` = `rowRect` inset by `rowPaddingX`, `rowPaddingY`. Role `.list`, label the picker's. When the panel's frame comes back shorter than the layout, the picker rebuilds the layout with the rows that fit. Paints fill and stroke; the highlighted row's fill; each visible row's label at `textRect` with `PVPainter.text(_:in:font:color:lines: 1)`; the mark: `beginClip(markRect, radius: 0)`, fill `markBackground`, the label again in `markForeground` at the same `textRect`, `endClip()`; or the empty line. `mouseMoved` / `mouseDown` report `firstVisible + slot`; a disabled row reports no pick; `scrollWheel` accumulates `scrollingDeltaY` (a coarse wheel's line counts 10 pt) and reports one row per 10 pt, keeping the remainder; positive delta reports −1 (the list moves as `NSScrollView` content does). It is an accessibility list labelled as the picker; rows are not children (speech is announced).

### Reach

| New path or state | Destination | Checked |
| --- | --- | --- |
| The watcher added by an AppKit view | `PVPopupWatcherView` | `PVPopupTests` stay green; T-6 closes on a click outside and on resign key |
| Arrow selectors out of a canvas input | `GraphCanvasInputView` | Unclaimed selectors still reach the field editor (T-1) |

### Scale

300 options (the map's check): one `filter` per keystroke; at most 8 rows painted.

### Edges

- **Assumptions.** `PVPopupListHighlight.move` clamps and skips disabled rows (T-3 at both ends, a disabled first row); `filter` keeps the caller's order inside a band (T-3: Residence before Religion); the watcher treats a click in a `.popUpMenu`-level window as inside (T-6 row click).
- **Neighbors.** Query "" vs " " (both closed); the eighth and ninth rows; an empty match list (empty line, pick nil); every option disabled (land at none); ↓ vs Home on a closed list (D-6).
- **Removed inputs.** `options` replaced while open: re-lands on the new visible options (T-3).
- **Real data.** None — no table or seed drives a rule.
- **Untrusted size.** None — options come from the host.

### Schema

None — no catalog change.

### Go core

None — Swift only.

### FFI

None —

### macOS

The picker's input is S19-03's look. The toggle paints the track `fillRound` (radius half its height) in `accent` or `PVSwitch.trackOff`, the thumb in `PVPalette.paper0` with no shadow, each colour `.opacity(0.5)` while disabled, and the ring when `showsRing`. It reports focus from `becomeFirstResponder` / `resignFirstResponder`; `acceptsFirstResponder` and `canBecomeKeyView` are `isEnabled && keyboardNavigation`; `acceptsFirstMouse` true; disabling while focused calls `window?.makeFirstResponder(nil)`; the ring is around the track at radius half its height.

**Gallery** (after Input, before Focus ring, each through `section`, wrapper and view as `GraphCanvasKitGalleryInputs`):

- **Picker** (560×80): a mono caption "Picker" over a 240 pt picker (placeholder and label "Property", empty line "No match for “<query>”"). Options, 300 in all: Occupation, Residence, Religion, Education, Birth, Death, Burial, Marriage, then "Item 9" to "Item 300" with subtexts "item-9" to "item-300", "Item 13" disabled. Under it a caption the view paints, "Picked: <label>" or "Picked: none". Stops: the picker's `keyView`. The list floats over the sections below.
- **Toggle** (560×60): three toggles side by side, captions and labels "Off", "On", "Disabled" (on, disabled), and a painted caption "Last change: on", "off" or "none". Stops: the two enabled toggles; `keyboardNavigation` stays the default.

### Strings

None — the kit takes its labels from its host; speech uses the existing `L10n.DesignSystem` count and position strings; the gallery is Debug-only.

## 7. Steps

**STEP-1 — One command and one state for every canvas control; the input's hooks**
Files: `macos/App/Features/GraphCanvas/Kit/GraphCanvasInput.swift`, `macos/App/Features/GraphCanvas/Kit/GraphCanvasControlCommand.swift` *(new)*, `macos/App/Features/GraphCanvas/Kit/GraphCanvasInputView.swift`, `macos/App/Features/GraphCanvas/Kit/README.md` (the command and state rows), `macos/ProvenenciaTests/HostedWindow.swift`, `macos/ProvenenciaTests/GraphCanvasInputTests.swift`, `macos/ProvenenciaTests/GraphCanvasInputHostedTests.swift` (its rig's command log). Skill: `add-swift-test`.
Do: D-8; D-7's hooks: `doCommandBy` asks `GraphCanvasControlCommand` first, then `onOtherCommand?(selector) ?? false`; `setFocused` calls `onFocusChange` after its change guard. `TestKey` gains `up` ("\u{F700}", 126) and `down` ("\u{F701}", 125), whose `modifiers` are `[.numericPad, .function]`, and `space` (" ", 49).
Check: T-1 passes; `rg 'GraphCanvasInputCommand|GraphCanvasInputState' macos .agents .cursor docs --glob '!docs/deployment-plan/**'` finds nothing.

**STEP-2 — One move table and one landing for popup lists**
Files: `macos/App/DesignSystem/Components/PopupList/PVPopupList.swift`, `macos/App/DesignSystem/Components/TextArea/PVTextArea.swift`, `macos/App/DesignSystem/Components/ComboBox/PVComboBox.swift`, `macos/ProvenenciaTests/PVPopupListTests.swift`.
Do: `Move`, `move(_:count:isDisabled:)`, `reset(hasQuery:…)`; `PVTextAreaCompletionSession.handle` and `PVComboBox.resetActiveRow` call them.
Check: T-2a passes; `PVComboBoxTests`, `PVTextAreaTests`, `PVTextAreaCompletionTests`, `PVPopupListTests` stay green.

**STEP-3 — The AppKit route into the popup machinery**
Files: `macos/App/DesignSystem/Components/PopupList/PVPopupList.swift`, `macos/App/DesignSystem/Components/Popup/PVPopup.swift`, `macos/App/DesignSystem/Components/Popup/PVPopupWindowHost.swift`, `macos/App/DesignSystem/Components/Announce/PVAnnounce.swift`, `macos/ProvenenciaTests/PVPopupWindowHostTests.swift` *(new)*.
Do: `screenFrame` holds `frame()`'s steps (anchor or `anchorRect`, `anchorFrame`, `min(contentHeight, maxHeight)`, `popupFrame` on the anchor window's screen); `frame()` calls it, then `host.rootView = widened(to: result.width)`. `PVPopupWatcherView` internal with `hitTest` → nil. `static let popupList = PVPopupOptions(keysStayInField: true, staysOpenOnFieldClick: true)` on `PVPopupOptions`; `.pvPopupList` passes it. `PVChangesAnnouncer` internal. The host: a private `fixedContent: NSView?`; `makePanel` uses `fixedContent ?? hosting`; `rootView` and `fittingSize` `assert(fixedContent == nil)`.
Check: T-2 passes; `PVPopupTests`, `PVComboBoxTests`, `PVPopupListTests` stay green.

**STEP-4 — The switch's sizes as statics**
Files: `macos/App/DesignSystem/Components/Switch/PVSwitch.swift`.
Do: `static let trackSize = CGSize(width: 32, height: 18)`, `thumbDiameter: CGFloat = 14`, `thumbInset: CGFloat = 2`, `trackOff` internal; `track` reads them (`isOn ? trackSize.width − thumbDiameter − thumbInset : thumbInset`).
Check: builds; `PVSwitch` previews unchanged.

**STEP-5 — Picker values**
Files: `macos/App/Features/GraphCanvas/Kit/GraphCanvasPicker.swift` *(new)*, `macos/ProvenenciaTests/GraphCanvasPickerTests.swift` *(new)*.
Do: Design and its state rules. `markRect`: `TextMatch.range(of: TextMatch.Query(query), in: label)`; x = `text.minX` + `PVTextMetrics.textWidth` of the prefix, width of the span, `text`'s y and height, clipped to `text`.
Check: T-3, T-4 pass.

**STEP-6 — The list view**
Files: `macos/App/Features/GraphCanvas/Kit/GraphCanvasPickerListView.swift` *(new)*, `macos/ProvenenciaTests/GraphCanvasPickerListTests.swift` *(new)*.
Do: Design.
Check: T-5 passes.

**STEP-7 — The picker view**
Files: `macos/App/Features/GraphCanvas/Kit/GraphCanvasPickerView.swift` *(new)*, `macos/ProvenenciaTests/HostedWindow.swift`, `macos/ProvenenciaTests/SourcesOutlineHostedTests.swift`, `macos/ProvenenciaTests/PVScrollMemoryHostedTests.swift`, `macos/ProvenenciaTests/GraphCanvasPickerHostedTests.swift` *(new)*.
Do: Design. The announcer: `change(to: state.speech, isSame: ==, suppressed: false, priority: .medium, utterance: PVPopupListSpeech.utterance)`. The anchor rect: `window.convertToScreen(input.convert(input.layout.chrome, to: nil))`. `@MainActor func mainQueueTurn() async` moves to `macos/ProvenenciaTests/HostedWindow.swift`; both copies call it. `makeCanvasPicker(options:)` returns `(picker, window)`: a 240 pt picker (`PVFont.nsBody(size: 13)`, label and placeholder "Property", empty line `"none: \($0)"`) in a `testWindow` whose frame origin is the main screen's `visibleFrame` (`midX`, `maxY − 200`).
Check: T-6 passes.

**STEP-8 — The toggle**
Files: `macos/App/Features/GraphCanvas/Kit/GraphCanvasToggle.swift` *(new)*, `macos/App/Features/GraphCanvas/Kit/GraphCanvasToggleView.swift` *(new)*, `macos/App/Features/GraphCanvas/Kit/GraphCanvasLiveContentView.swift`, `macos/ProvenenciaTests/GraphCanvasToggleTests.swift` *(new)*, `macos/ProvenenciaTests/GraphCanvasToggleHostedTests.swift` *(new)*.
Do: D-9 to D-11 and §6 macOS. `mouseDown` flips when enabled, no focus change; `keyDown`: a bare space flips, else `interpretKeyEvents([event])`; `insertText` and selectors other than D-10's are ignored without a beep; `doCommand(by:)` per D-10. Accessibility: element, role, subrole, label, value, `accessibilityPerformPress` flips when enabled.
Check: T-7, T-8 pass.

**STEP-9 — Gallery sections**
Files: `macos/App/Features/GraphCanvas/Kit/Gallery/GraphCanvasKitGallery.swift`.
Do: §6 macOS Gallery.
Check: a Debug build shows the sections; `xcodebuild -project macos/Provenencia.xcodeproj -scheme Provenencia -configuration Release build` succeeds; `python3 scripts/check-patterns.py` passes.

**STEP-10 — Docs and close out**
Files: `macos/App/Features/GraphCanvas/Kit/README.md`, `macos/App/DesignSystem/README.md`, `.agents/skills/add-ui-component/SKILL.md`, `VERSION`, `core/version.go`, the four `MARKETING_VERSION` lines in `macos/Provenencia.xcodeproj/project.pbxproj`, `docs/deployment-plan/spike-19/completed.md`, `docs/deployment-plan/spike-19/deployment-plan.md` (map row), this plan (status, Landed note).
Do: README rows for each new kit type; a sentence each on D-1, D-4/D-5 and D-9. `macos/App/DesignSystem/README.md`: the Popup, PopupList, Announce and Switch rows say the host takes AppKit content, the picker is a caller of the watcher and frame, the announcer is shared, and the switch's statics. `add-ui-component`, a new sentence after the one ending "holds one `PVPopupListHighlight`": "An AppKit control's list is a `PVPopupWindowHost` with its own view, framed by `PVPopupListPlacement.screenFrame` and closed by a `PVPopupWatcherView` behind the field (the canvas picker)." Bump to the next patch. Per the Definition of done.
Check: `scripts/check-pr.sh` prints `check-pr: PASS`.

New files need no project edit (the target syncs its folders).

Commits: one per behavior, each subject one full imperative sentence ending in a period ("Add a type-ahead picker to the canvas kit."). No WIP commits.

## 8. Tests

| ID | Layer | File · test | Case: input → expected | Covers |
| --- | --- | --- | --- | --- |
| T-1 | Swift | `GraphCanvasInputHostedTests` `arrowsGoToOnOtherCommand`, `focusChangesAreReported` *(new)* | ↓ with `onOtherCommand` recording and taking it → hears `moveDown:`, text unchanged; returning false → the caret moves; focus in, out → `onFocusChange` true, false | D-7, D-8 |
| T-2a | Swift | `PVPopupListTests` `moveSelectorsMapToKeys`, `resetLandsWithAQueryOnly` *(new)* | Each `Move` selector → its key; `insertTab:` → nil. `reset(hasQuery: false)` → -1; true with a disabled first row → 1 | D-4, D-6 |
| T-2 | Swift | `PVPopupWindowHostTests` *(new)* `appKitContentIsThePanelContent` | Host with an `NSView`, anchor in a hosted window; `show(at:)` → `isShown`, `window.childWindows.first?.contentView` is that view; `hide()` → not shown | D-2 |
| T-3 | Swift | `GraphCanvasPickerTests` *(new)* `typingLandsOnTheFirstMatch`, `blankQueryCloses`, `downOnAClosedListOpensIt`, `homeOnAClosedListIsNotTaken`, `movesClampAndSkipDisabled`, `pickNeedsAHighlight`, `pickSetsTheQuery`, `escapeClearsThenCancels`, `newOptionsReland`, `hoverAndScroll`, `firstVisibleFollowsTheHighlight` | AC cases on Occupation / Residence / Religion and on the 300-option list; a disabled first row; options replaced while open; scroll clamps and keeps the highlight | AC-1.1, AC-1.2, AC-1.3, AC-1.4, AC-1.5, AC-1.6, AC-1.7, AC-1.10, D-5, D-6 |
| T-4 | Swift | `GraphCanvasPickerTests` `listLayoutCapsAtEightRows`, `markRectCoversTheMatch`, `speechUsesSpokenLabels` | 3 rows → height 3 × rowHeight + 8; 300 → 8; 0 → 1. "Residence", "sid" → x = text x + width of "Re". Speech row label = `spokenLabel`; nil closed | AC-1.10, AC-1.11, AC-1.12 |
| T-5 | Swift | `GraphCanvasPickerListTests` *(new)* `clicksAndHoverReportAbsoluteRows`, `disabledRowReportsNoPick` | `show` with first visible 5; the view in `hostInBorderlessWindow(nsView:size:)`; `mouseDown` (an `NSEvent.mouseEvent` at slot 2's centre, `listView.convert(_:to: nil)`) → `onPick(7)`; `mouseMoved` → `onHover(7)`; disabled → nothing | AC-1.9, D-3 |
| T-6 | Swift | `GraphCanvasPickerHostedTests` *(new)* `typeAndReturnPicks`, `nothingTypedShowsNoList`, `arrowOpensTheList`, `escapeClearsThenCancels`, `focusLossCloses`, `resignKeyCloses`, `listSitsUnderTheField`, `clickingARowPicks` | Through `typeText` / `pressKey`; shown read from `listFrameOnScreen`. Resign and click-outside: `mainQueueTurn()` (arms the watcher), post or send, `mainQueueTurn()` again → closed. Frame: equals `PVPopupListPlacement.popupFrame(anchor: chrome on screen, contentHeight: list layout height, visibleFrame: window.screen.visibleFrame)`, width 240 − 2 × ring width. Row click: `listView.mouseDown` at row 2 → `onPick` row 2, list closed, the field shows its label | AC-1.1, AC-1.3, AC-1.5, AC-1.6, AC-1.8, AC-1.9, D-2 |
| T-7 | Swift | `GraphCanvasToggleTests` *(new)* `thumbMovesWithValue`, `flipRefusedWhenDisabled`; `GraphCanvasInputTests`' ring test moves onto `GraphCanvasControlState` | Thumb x = ring width + 2 off, + 16 on; disabled flip → false, unchanged | AC-2.5, D-11 |
| T-8 | Swift | `GraphCanvasToggleHostedTests` *(new)* `clickFlips`, `codeSetIsSilent`, `spaceFlipsWhenFocused`, `returnAndEscapeAreCommands`, `noFocusWithoutKeyboardNavigation`, `disabledRefusesFocus`, `tabMovesOn`, `accessibilityReadsAndPresses` | In a live content view whose `keyboardNavigation` the test sets; with an input as the next stop: Tab from the toggle → the input | AC-2.1, AC-2.2, AC-2.3, AC-2.4, AC-2.5, AC-2.6, D-9, D-10 |

Must stay green: everything `scripts/check-pr.sh` runs; most likely to break: `GraphCanvasInputTests`, `GraphCanvasInputHostedTests`, `GraphCanvasLiveContentHostedTests`, `PVComboBoxTests`, `PVPopupListTests`, `PVPopupTests`, `SourcesOutlineHostedTests`, `PVScrollMemoryHostedTests`.

## 9. Definition of done

```
- [ ] Every AC in §2 is true: test name or manual check line for each
- [ ] Every T-# in §8 exists and passes
- [ ] scripts/check-pr.sh prints check-pr: PASS (gofmt, go vet, go test, Xcode tests with no Swift warning, catalog and plan-doc checks)
- [ ] No Out line was implemented; no code outside §4 / §6 was refactored
- [ ] New user-facing copy is in L10n + Localizable.xcstrings; no stale strings left (none: §6 Strings)
- [ ] Sweep: `GraphCanvasInputCommand` and `GraphCanvasInputState` `rg`'d across `.agents/`, `.cursor/rules/`, `docs/*.md`, `macos/` and `L10n.swift` with no hit left (plans under docs/deployment-plan keep it as history); `scripts/check-guidance-names.py` passes (check-pr runs it)
- [ ] Every row of **Rules this plan bends** has the user's answer, and its rule is updated (STEP-10)
- [ ] UI matches the brief inventory; no new kit primitive unless the brief marks it New (no brief: §6 macOS)
- [ ] Release build succeeds with no gallery (STEP-9)
- [ ] Version bump as the header says (VERSION, core/version.go, MARKETING_VERSION together)
- [ ] This plan: Status → Landed in #N (date); a Landed note lists every difference from the plan
- [ ] deployment-plan.md: map row status; completed.md: one short paragraph of what shipped
- [ ] Brief moved to spike-N/design/archive/ and spike-N/design/README.md updated (none: no brief)
- [ ] Domain doc updated if a rule in docs/*.md changed: none
- [ ] PR description: what shipped, AC evidence, deviations, manual check
```

## 10. Manual check

Debug build, Window → Canvas Kit Gallery. Do 1 to 4 in light and dark.

1. (AC-3.1) Picker and Toggle sections sit after Input.
2. Picker: click it; no list. Type "item"; a list floats under the field, as wide as its box, at most 8 rows, the first highlighted. ↓ past the eighth row scrolls; the scroll wheel scrolls; the pointer highlights the row under it; "Item 13" never highlights. Return picks; "Picked:" updates and the list closes. Scroll the gallery and move the window with the list open: it follows the field.
3. (AC-1.11) Type "sid": Residence shows "sid" marked as in the Add Source dialog's combo box. Escape clears and closes; Escape again leaves "Picked:" as it was. Type "zzz": the empty line. Type "re", then click empty gallery space, then switch app: the list closes each time.
4. Toggle: click Off and On; each flips and "Last change" updates; Disabled takes no click. With System Settings → Keyboard → Keyboard navigation on, Tab reaches each enabled toggle with a ring and Space flips it; with it off, Tab skips them.
5. (AC-1.12, AC-2.6) VoiceOver on: typing "re" speaks the count with the first row; ↓ speaks the next row and its position; a toggle reads its label, "switch" and on or off.
6. The Evidence graph on the 110-Subject Source; the Add Source dialog's combo box; a text area's completion list: as before.

## 11. Risks and stop conditions

| Risk | Mitigation |
| --- | --- |
| The field editor sends another selector for an arrow sent by `pressKey` | T-6 first; Stop condition |
| A click in the non-key panel ends the field's editing before the pick lands | T-6 row click and manual check 2; Stop condition |

**Stop and report if:**

- An arrow, Home, End or Page key reaches `doCommandBy` as a selector not in the `Move` table; report which.
- Clicking a list row makes the field resign first responder (`onFocusChange(false)` before `onPick`).
- `PVPopupWatcherView` closes the list on the press that opened it, or on a click inside the list, when added from AppKit.
- Moving `Coordinator.frame()` onto `screenFrame` or `resetActiveRow` onto `reset` changes a `PVComboBoxTests`, `PVPopupListTests` or `PVPopupTests` result.
- VoiceOver reads the toggle's value as "1" or "0" (D-11).
- An Evidence graph test or manual check 6 changes behavior.

## 12. Open questions

None.

## 13. PR

**Title:** S19-04 — Canvas kit: type-ahead picker and toggle
**Body:** objective in one sentence; what shipped against each US; AC evidence; deviations from the plan; manual check; `Plan: docs/deployment-plan/spike-19/prs/S19-04-canvas-kit-picker-toggle.md`.
