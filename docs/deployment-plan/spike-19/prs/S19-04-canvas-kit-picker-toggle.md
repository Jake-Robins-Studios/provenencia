# S19-04 — Canvas kit: type-ahead picker and toggle

**Status:** Draft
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

The canvas kit gets its last two controls before a card goes live: a **type-ahead picker** (a canvas input whose floating list opens when you type, filters, moves with the arrows, picks with Return, and clears then leaves with Escape) and a **toggle** (an on/off switch for the row's polarity). Each is a pure layout, a pure state and a thin AppKit view, with hosted-window key tests and a section in the Debug gallery. The picker reuses the design system's matching, highlight, speech, placement and popup-panel code rather than re-solving them ([feature §8](../evidence-entry-on-cards.md#8-an-appkit-component-library-for-the-canvas)).

**Why now.** S19-08's Add property row is this picker followed by S19-03's input, and S19-09's polarity is this toggle; both need the key path proven in hosted tests first.

**What stays.** Every Evidence graph card; `PVComboBox`, `.pvPopupList` and every other `PV*` control behave as today.

## 2. User stories

**US-1.** As a researcher in a live card, I type part of a property's name and pick it from a list with Return.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-1.1 | Picker focused, nothing typed | No list shows; Return reports nothing |
| AC-1.2 | Options Occupation, Residence, Religion; type "re" | The list shows Residence, Religion (label-prefix band, caller's order), Residence highlighted |
| AC-1.3 | Type "occ", Return | `onPick` hears Occupation once; the field shows "Occupation"; the list closes |
| AC-1.4 | Type "zzz" | The list shows the host's empty line; Return reports nothing |
| AC-1.5 | Nothing typed, ↓ | The list opens with every option, the first highlighted; ↓ ↓ highlights the third; ↑ at the first stays there |
| AC-1.6 | Typed "re", list open, Escape; then Escape again | First: the text clears and the list closes, nothing reported; second: `onCommand(.cancel)` once |
| AC-1.7 | Typed "re", then delete both characters | The list closes |
| AC-1.8 | List open; the field loses focus (Tab, a click elsewhere, the window resigns key) | The list closes; the typed text stays |
| AC-1.9 | List open; click a row | `onPick` hears that row's option; a disabled row takes no click and is never highlighted |
| AC-1.10 | 300 options; type "1" | The list shows at most 8 rows and scrolls to keep the highlighted row in view as ↓ moves past the eighth |
| AC-1.11 | A row's label contains the typed text | The matched span is marked as `PVComboBox` marks it (manual check 3) |
| AC-1.12 | VoiceOver on; type "re", then ↓ | It hears the count with Residence and its position, then Religion and its position (`PVPopupListSpeech`) |

**US-2.** As a researcher in a live card, I flip a toggle with a click or Space.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-2.1 | Toggle off; click it | It is on; `onChange` hears `true` once |
| AC-2.2 | Keyboard navigation on; toggle focused; Space | It flips and shows the ring while focused |
| AC-2.3 | Toggle focused; Return, then Escape | `onCommand(.submit)` once, then `.cancel` once; the value is unchanged |
| AC-2.4 | Keyboard navigation off | The toggle refuses focus and Tab skips it; a click still flips it |
| AC-2.5 | Disabled toggle | A click and VoiceOver's press do nothing |
| AC-2.6 | VoiceOver on a toggle labelled "Negative" | It reads "Negative", a switch, and its value; its press flips it |

**US-3.** As the user, I check both controls in the gallery.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-3.1 | Debug build, Canvas Kit Gallery | Picker and Toggle sections appear after Input (manual checks 1 to 4) |

## 3. Scope

| In | Covered by |
| --- | --- |
| The control command renamed for all three controls; the input's extra-selector and focus hooks | STEP-1, AC-1.5, AC-1.8 |
| The panel host accepts an AppKit content view | STEP-2, AC-1.9 |
| Picker: key mapping, state, list layout | STEP-3, AC-1.1 to AC-1.7, AC-1.10 |
| Picker: list view and picker view, presented in the panel | STEP-4, STEP-5, AC-1.1 to AC-1.12 |
| Toggle: layout, state, view | STEP-6, AC-2.1 to AC-2.6 |
| Gallery: Picker and Toggle sections | STEP-7, AC-3.1 |
| Kit README rows; test keys for arrows and Space | STEP-5, STEP-8 |

| Out | Home |
| --- | --- |
| Property lists, Subject types, any Evidence type; the picker in a card | S19-08 |
| The card's look of the picker, list and toggle (S19-D3 draws them) | S19-08, S19-09 |
| A picker "create what you typed" row (custom property) | S19-08, if S19-D3 draws one |
| The toggle on a row, saved polarity | S19-09 |
| A live card's focus model, Tab between cards | S19-18 |
| Remote (search-as-you-type) results in the picker | not planned |

## 4. Current state

| Area | Where | Today |
| --- | --- | --- |
| Command | `macos/App/Features/GraphCanvas/Kit/GraphCanvasInput.swift` `GraphCanvasInputCommand` | Named for the input; the toggle and picker report the same two commands |
| Input view | `macos/App/Features/GraphCanvas/Kit/GraphCanvasInputView.swift` `GraphCanvasInputView`, `control(_:textView:doCommandBy:)`, private `GraphCanvasInputTextField.onFocusChange` | Every selector but Return and Escape goes to the field editor, so arrows cannot reach a picker; focus changes are not reported out |
| Live content | `macos/App/Features/GraphCanvas/Kit/GraphCanvasLiveContentView.swift` `stops` | A stop is a view; the picker's stop is its input's `keyView` |
| Matching | `macos/App/DesignSystem/Components/ComboBox/PVComboBox.swift` `PVComboBoxOption`, `PVComboBoxMatch.filter` | Pure, AppKit-safe; reused as is |
| Mark | `PVComboBox.swift` `PVComboBoxHighlight.attributed`; `macos/App/Platform/TextMatch.swift` `TextMatch.range(of:in:)` | `PVComboBoxHighlight` builds SwiftUI attributes, which an AppKit painter cannot draw; the span comes from `TextMatch.range` |
| Highlight | `macos/App/DesignSystem/Components/PopupList/PVPopupList.swift` `PVPopupListHighlight` (`move`, `land`, `hover`, `clear`, `current`) | Pure; keyed by SwiftUI `KeyEquivalent` |
| Speech | `PVPopupList.swift` `PVPopupListSpeech`, `utterance(from:to:)`; `macos/App/Platform/AccessibilityAnnouncement.swift` `post` | Pure; `.pvPopupList` speaks through a SwiftUI modifier only |
| Placement | `PVPopupList.swift` `PVPopupListPlacement.popupFrame(anchor:contentHeight:visibleFrame:gap:)` | Pure, screen coordinates |
| Panel | `macos/App/DesignSystem/Components/Popup/PVPopupWindowHost.swift` `PVPopupWindowHost` | AppKit; the panel's content is always its lazy `NSHostingView` |
| Switch look | `macos/App/DesignSystem/Components/Switch/PVSwitch.swift` `PVSwitch.trackOff` (private), 32×18 track, 14 pt thumb | SwiftUI; the off-track colour is private |
| Gallery | `macos/App/Features/GraphCanvas/Kit/Gallery/GraphCanvasKitGallery.swift` `GraphCanvasKitGallery.body`, `GraphCanvasKitGalleryInputsView`; `macos/App/Features/GraphCanvas/Kit/Gallery/GraphCanvasKitGalleryCanvas.swift` (`onCommand` at its input wiring) | Appearance, Input, Focus ring, Live item |
| Tests | `macos/ProvenenciaTests/HostedWindow.swift` `TestKey` (return, tab, shiftTab, escape), `pressKey`, `typeText`, `makeCanvasInput`; `GraphCanvasInputTests`, `GraphCanvasInputHostedTests`; `SourcesOutlineHostedTests` arrow codes with `[.numericPad, .function]`; `PVComboBoxTests`, `PVPopupListTests` | No arrow or Space in `TestKey` |

**Precedent.** S19-03 ([#1200](https://github.com/Jake-Robins-Studios/provenencia/pull/1200)): copy the input's split (`GraphCanvasInputLayout` / `GraphCanvasInputState` / `GraphCanvasInputView`), its hosted tests through `pressKey` on a `.hostedWindows` suite, and its gallery section shape (`GraphCanvasKitGalleryInputsView`). The panel's framing copies `PVPopupListWindow.Coordinator.frame()`.

## 5. Decisions

| ID | Decision | Why | Rejected |
| --- | --- | --- | --- |
| D-1 | The list floats in a child panel under the field, off the card; it shows only once something is typed or an arrow is pressed (user, 2026-12-08) | The researcher's answer; recorded as a working rule | A list inside the card that grows it; a list shown on focus |
| D-2 | The panel is `PVPopupWindowHost` with an AppKit content view; the frame is `PVPopupListPlacement.popupFrame` against the field's screen rect | One panel host, one placement rule; the host already follows window moves and the canvas scroll view's clip | The SwiftUI `.pvPopupList` (needs a SwiftUI anchor and `.pvPopup`'s watcher); a second panel class |
| D-3 | The list is a hand-painted `NSView` drawing only its visible rows, at most 8; rows from `PVComboBoxOption` | 300 options; the card's look is S19-D3's, so no SwiftUI rows | `PVPopupListCard` in a hosting view; an `NSTableView` |
| D-4 | Reused rules: `PVComboBoxMatch.filter`, `PVPopupListHighlight` (clamped moves, landing, hover), `PVPopupListSpeech.utterance` posted through `AccessibilityAnnouncement.post`, `TextMatch.range` for the mark | Working rule "bespoke where the card needs them": a matching or speech fix reaches both | — |
| D-5 | Not reused, by name: `PVComboBoxHighlight` (SwiftUI attributes; the picker paints the same span from `TextMatch.range`); `PVComboBoxMatch.returnAction` (no committed label to pass Return on); the combo box's Escape (two stages: close, restore) — the picker's Escape clears text and closes in one stage, then reports `.cancel`; Tab commits nothing | The card's key flow: Escape in an empty picker closes the row ([feature §3](../evidence-entry-on-cards.md#the-rows-key-flow)) | Copying the combo box's contract |
| D-6 | The picker's state follows the Spotlight rule: typed text lands on the first enabled match; an arrow with nothing typed opens the full list and moves from no row; Return picks only a highlighted row; text emptied by deleting closes the list | `PVComboBox`'s rule, which D-1 does not change | Return picking the top row with nothing highlighted |
| D-7 | The picker composes a `GraphCanvasInputView`; the input gains `onOtherCommand` (a selector that is not a command; true when taken) and `onFocusChange`; the picker's Tab stop is the input's `keyView` | One text path (IME, undo, VoiceOver) | A second text field class |
| D-8 | Field-editor selectors map to the highlight's keys in one pure type: `moveUp:` ↑, `moveDown:` ↓, `moveToBeginningOfDocument:` ⌘↑, `moveToEndOfDocument:` ⌘↓, `scrollToBeginningOfDocument:` Home, `scrollToEndOfDocument:` End, `scrollPageUp:` and `pageUp:` Page Up, `scrollPageDown:` and `pageDown:` Page Down | The highlight speaks `KeyEquivalent`; the field editor speaks selectors | Reading key codes |
| D-9 | The list closes on a pick, on Escape, on the field's focus loss, on the parent window resigning key, and when the picker leaves its window (`viewWillMove(toWindow: nil)` tears the panel down) | No `.pvPopup` watcher in AppKit; a click on the canvas ends the field's editing (S19-03 hit test) | An app-wide event monitor |
| D-10 | `GraphCanvasInputCommand` becomes `GraphCanvasControlCommand` in its own file; the input, picker and toggle report it | Three controls report the same two keys | A toggle-only enum |
| D-11 | The toggle takes focus and is a key view only while `keyboardNavigation()` is true, a closure the host may inject that defaults to `NSApp.isFullKeyboardAccessEnabled`; a click flips it without focus | [Feature §7](../evidence-entry-on-cards.md#7-keyboard-and-voiceover): with keyboard navigation off, Tab reaches only text fields | Always focusable |
| D-12 | Toggle keys: Space flips; Return and Escape go through `interpretKeyEvents` to `GraphCanvasControlCommand`; `insertTab:` and `insertBacktab:` call `window?.selectNextKeyView` / `selectPreviousKeyView` | The row's key flow keeps Return and Escape for the card | Return flipping it |
| D-13 | The toggle's look is `PVSwitch`'s (track 32×18, thumb 14, `PVColor.accent` on, the off-track colour made `static let trackOff` internal on `PVSwitch`); it reads as a checkbox role with the switch subrole, value 0 or 1 | No brief gates S19-04; S19-09 restyles from S19-D3 | A card look ahead of S19-D3 |
| D-14 | The look of picker, list and toggle is the design system's tokens until S19-D3: list fill `surfaceRaised`, 1 pt `borderDefault`, radius `PVRadius.md`, highlighted row `surfaceHover`, label `textPrimary`, empty line `textMuted` italic | Gallery only; S19-08 restyles | — |

**Rules this plan bends.** None. D-1 is the user's answer for this PR (2026-12-08); the map's Working rules record it for S19-08 and S19-D3.

## 6. Design

### Codebase fit

| New *(this PR adds)* | Kind | Closest existing | Why not reuse or extend it |
| --- | --- | --- | --- |
| `macos/App/Features/GraphCanvas/Kit/GraphCanvasControlCommand.swift` *(new)* `GraphCanvasControlCommand`, renamed from `GraphCanvasInputCommand` | type | — | Rename (D-10) |
| `GraphCanvasInputView.onOtherCommand`, `.onFocusChange` *(new)* | func | `onCommand` | Extends the input (D-7) |
| `PVPopupWindowHost.init(hasShadow:content:)` *(new)* | func | `init(hasShadow:)` | Extends the one panel host (D-2) |
| `macos/App/Features/GraphCanvas/Kit/GraphCanvasPicker.swift`: `GraphCanvasPickerKey`, `GraphCanvasPickerState`, `GraphCanvasPickerListLayout` *(new)* | type | `PVComboBox`'s private state | Its state is SwiftUI `@State`; the rules it calls are reused (D-4) |
| `macos/App/Features/GraphCanvas/Kit/GraphCanvasPickerListView.swift` `GraphCanvasPickerListView` *(new)* | component | `PVPopupListCard` | SwiftUI (D-3) |
| `macos/App/Features/GraphCanvas/Kit/GraphCanvasPickerView.swift` `GraphCanvasPickerView` *(new)* | component | `PVComboBox` | SwiftUI, its own look and key path (working rule) |
| `macos/App/Features/GraphCanvas/Kit/GraphCanvasToggle.swift`: `GraphCanvasToggleLayout`, `GraphCanvasToggleState` *(new)* | type | `PVSwitch` | SwiftUI; the toggle reads its sizes |
| `macos/App/Features/GraphCanvas/Kit/GraphCanvasToggleView.swift` `GraphCanvasToggleView` *(new)* | component | `PVSwitch` | SwiftUI |
| Gallery `GraphCanvasKitGalleryPickerView`, `GraphCanvasKitGalleryTogglesView` *(new, `#if DEBUG`)* in `GraphCanvasKitGallery.swift` | file-private | `GraphCanvasKitGalleryInputsView` | Same shape, new pieces |
| `TestKey` `up`, `down`, `space` *(new)*; `makeCanvasPicker(options:)` *(new)* in `HostedWindow.swift` | helper | `TestKey`, `makeCanvasInput` | Extends them |

Kit paths are under `macos/App/Features/GraphCanvas/Kit/`; tests are under `macos/ProvenenciaTests/`.

**Builds on.** `PVComboBoxMatch`, `PVPopupListHighlight`, `PVPopupListSpeech`, `PVPopupListPlacement`, `PVPopupWindowHost`, `TextMatch`, `AccessibilityAnnouncement`, `PVPainter`, `PVTextMetrics`, `GraphCanvasFocusRing`, `GraphCanvasInputView`.
**Deletes.** The name `GraphCanvasInputCommand` and its definition in `GraphCanvasInput.swift`.
**Next adds.** S19-08: the card's property step is a `GraphCanvasPickerView` with the Subject type's properties (unused first) as options, `onPick` moving the row to its value step; S19-D3 restyles it. S19-09: the polarity toggle is a `GraphCanvasToggleView` on the open row. S19-21's Connect picker can reuse the picker in a sheet-free path.

Signatures that cross files:

```swift
enum GraphCanvasControlCommand: Equatable { case submit, cancel
    init?(selector: Selector) }

// GraphCanvasInputView
var onOtherCommand: ((Selector) -> Bool)?   // after onCommand's selectors; true: taken
var onFocusChange: ((Bool) -> Void)?

// PVPopupWindowHost
init(hasShadow: Bool, content: NSView)      // the panel's contentView; rootView unused

struct GraphCanvasPickerKey: Equatable {    // D-8
    let key: KeyEquivalent; let command: Bool
    init?(selector: Selector) }

struct GraphCanvasPickerState: Equatable {
    private(set) var query = ""             // the typed text
    private(set) var isOpen = false
    private(set) var highlight = PVPopupListHighlight()
    private(set) var firstVisibleRow = 0
    func visibleOptions(_ options: [PVComboBoxOption]) -> [PVComboBoxOption]   // filter when query non-blank
    mutating func type(_ text: String, options: [PVComboBoxOption])
    mutating func move(_ key: GraphCanvasPickerKey, options: [PVComboBoxOption])
    mutating func hover(row: Int, options: [PVComboBoxOption])
    mutating func scroll(by rows: Int, options: [PVComboBoxOption])
    func pick(options: [PVComboBoxOption]) -> PVComboBoxOption?               // Return
    mutating func escape() -> Bool          // true: report .cancel
    mutating func close()
    func speech(options: [PVComboBoxOption], emptyLine: String) -> PVPopupListSpeech?   // nil while closed
}

struct GraphCanvasPickerListLayout: Equatable {
    static let maxVisibleRows = 8, paddingY: CGFloat = 4, rowPaddingX: CGFloat = 8, rowPaddingY: CGFloat = 4
    init(width: CGFloat, font: NSFont, rowCount: Int)    // rowCount 0: one empty line
    let size: CGSize; let rowHeight: CGFloat
    func rowRect(_ slot: Int) -> CGRect                    // slot 0 ..< visible
    func slot(at point: CGPoint) -> Int?
    static func firstVisible(showing row: Int, current: Int, rowCount: Int) -> Int
    static func markRect(label: String, query: String, font: NSFont, in text: CGRect) -> CGRect?
}

final class GraphCanvasPickerView: NSView {            // flipped; size = its input's
    init(width: CGFloat, font: NSFont, placeholder: String, accessibilityLabel: String, emptyLine: (String) -> String)
    var options: [PVComboBoxOption]
    var text: String { get set }
    private(set) var state: GraphCanvasPickerState
    var keyView: NSView { get }
    var onPick: ((PVComboBoxOption) -> Void)?
    var onCommand: ((GraphCanvasControlCommand) -> Void)?   // .cancel only (D-5)
    var listFrameOnScreen: CGRect? { get }                 // tests
}

struct GraphCanvasToggleLayout: Equatable {
    static let track = CGSize(width: 32, height: 18), thumb: CGFloat = 14, thumbInset: CGFloat = 2
    static let ringMargin = GraphCanvasFocusRing.width
    let size: CGSize; let track: CGRect; let ring: GraphCanvasFocusRing
    func thumb(isOn: Bool) -> CGRect
}

struct GraphCanvasToggleState: Equatable {
    var isOn = false, isEnabled = true, isFocused = false
    var showsRing: Bool { isFocused && isEnabled }
    mutating func flip() -> Bool             // false when disabled
}

final class GraphCanvasToggleView: NSView {            // flipped
    init(isOn: Bool, accessibilityLabel: String, keyboardNavigation: @escaping () -> Bool = { NSApp.isFullKeyboardAccessEnabled })
    var isOn: Bool { get set }; var isEnabled: Bool { get set }
    private(set) var state: GraphCanvasToggleState
    var onChange: ((Bool) -> Void)?
    var onCommand: ((GraphCanvasControlCommand) -> Void)?
}
```

**State rules** (STEP-3, T-3):

- `type`: sets `query`; blank (after trimming) → `close()`; else open, `firstVisibleRow` 0, `highlight.land` over the visible options' `isDisabled`.
- `move`: closed → open, `highlight.clear()` when `query` is blank, else land; then `highlight.move(key.key, command: key.command, …)`; then `firstVisibleRow = firstVisible(showing:current:rowCount:)`.
- `pick`: the highlighted visible option when the list is open, enabled and highlighted; else nil.
- `escape`: open or non-empty `query` → `query = ""`, `close()`, false; else true.
- `close`: `isOpen` false, `highlight.clear()`, `firstVisibleRow` 0.
- `firstVisible`: unchanged when `row` is in `current ..< current + 8`; above → `row`; below → `row − 7`; clamped to `0 ... max(0, rowCount − 8)`.

**The picker view** (STEP-5): an input (`GraphCanvasInputLayout(width:font:)`) at (0, 0) is its only subview; `onTextChange` → `state.type`; `onOtherCommand` maps a `GraphCanvasPickerKey` → `state.move`, else false; `onCommand(.submit)` → `pick` → when non-nil, `text = label`, `close()`, `onPick`; `.cancel` → `escape()` → when true, `onCommand(.cancel)`; `onFocusChange(false)` → `close()`. After every state change it syncs the panel: open → list layout from the visible options, frame `popupFrame(anchor: field rect on screen, contentHeight: layout.size.height, visibleFrame: screen.visibleFrame)` with the panel's width the picker's width; `show(at:)` or `setFrame(_:)`; closed → `hide()`. `host.onFollow` re-frames. It observes `NSWindow.didResignKeyNotification` on its window (D-9), and posts `PVPopupListSpeech.utterance(from: lastSpeech, to: new)` when non-nil, keeping `lastSpeech` (nil when closed).

**The list view** (STEP-4): flipped, `acceptsFirstMouse` true, a tracking area for `mouseMoved`; paints fill and stroke, the highlighted row's fill, each visible row's label at `rowRect` (one line, clipped), and the mark (fill `markBackground` at `markRect`, the span redrawn in `markForeground`), or the empty line. Hover → `picker.state.hover`; a click on an enabled row → the picker's pick path; `scrollWheel` → `state.scroll(by: ±1 per 10 pt of deltaY)`. It is an accessibility list labelled as the picker; the rows are not children (speech is announced, D-4).

### Reach

| New path or state | Destination | Checked |
| --- | --- | --- |
| A panel whose content is an `NSView` | `PVPopupWindowHost` | Existing SwiftUI owners unchanged (T-2); the AppKit owner never reads `rootView` |
| Arrow selectors out of a canvas input | `GraphCanvasInputView` | Unclaimed selectors still reach the field editor (T-1) |
| A child panel above the workspace window from the canvas | `PVPopupWindowHost.startFollowing` | Follows the canvas clip's bounds on pan and zoom (manual check 2) |

### Scale

300 options (the map's check): `filter` runs once per keystroke over 300 options; the list paints at most 8 rows. The map's Subject types bind about 40 properties.

### Edges

- **Assumptions.** `PVPopupListHighlight.move` clamps and skips disabled rows (T-3 at both ends, a disabled first row); `PVComboBoxMatch.filter` keeps the caller's order inside a band (T-3: Residence before Religion).
- **Neighbors.** Query "" vs " " (both blank: closed); the eighth and ninth rows (scroll); an empty match list (empty line, Return nil); every option disabled (land at none).
- **Removed inputs.** `options` replaced while open: the state re-lands on the new visible options (T-3).
- **Real data.** None — no table or seed drives a rule.
- **Untrusted size.** None — options come from the host.

### Schema

None — no catalog change.

### Go core

None — Swift only.

### FFI

None —

### macOS

The picker's input is S19-03's look. The toggle paints the track `fillRound` (radius `track.height / 2`) in `accent` or `PVSwitch.trackOff`, the thumb in `PVPalette.paper0`, everything at half opacity while disabled, the ring when `showsRing`; size = track + 2 × ring margin.

**Gallery** (after Input, before Focus ring, `Text(verbatim:)` headings):

- **Picker**: a 560×80 `GraphCanvasLiveContentView` subclass with a mono caption "Picker" over a 240 pt picker (placeholder "Property", label "Property", empty line "No match for “query”") whose options are 300: Occupation, Residence, Religion, Education, Birth, Death, Burial, Marriage, then "Item 9" to "Item 300" with subtexts "item-9" to "item-300", "Item 13" disabled; under it a caption "Picked: <label>" or "Picked: none". Stops: the picker's `keyView`.
- **Toggle**: a 560×60 content view with three toggles side by side, captions "Off", "On", "Disabled" (on, disabled), labels the same, and a caption "Last change: on/off/none". Stops: the two enabled toggles.

### Strings

None — the kit takes its labels from its host; speech uses the existing `L10n.DesignSystem` count and position strings; the gallery is Debug-only.

## 7. Steps

**STEP-1 — One command for every canvas control; the input's hooks**
Files: `macos/App/Features/GraphCanvas/Kit/GraphCanvasInput.swift`, `macos/App/Features/GraphCanvas/Kit/GraphCanvasControlCommand.swift` *(new)*, `macos/App/Features/GraphCanvas/Kit/GraphCanvasInputView.swift`, `macos/App/Features/GraphCanvas/Kit/Gallery/GraphCanvasKitGalleryCanvas.swift`, `GraphCanvasInputTests.swift`, `GraphCanvasInputHostedTests.swift`, `macos/Provenencia.xcodeproj/project.pbxproj` if the target lists files. Skill: `add-swift-test`.
Do: D-10 rename and move; D-7 hooks: `doCommandBy` asks `GraphCanvasControlCommand` first, then `onOtherCommand?(selector) ?? false`; the text field's focus callback also calls `onFocusChange`.
Check: T-1 passes; `rg GraphCanvasInputCommand macos docs .agents` finds nothing.

**STEP-2 — The panel host takes an AppKit view**
Files: `macos/App/DesignSystem/Components/Popup/PVPopupWindowHost.swift`, `macos/ProvenenciaTests/PVPopupWindowHostTests.swift` *(new)*.
Do: a private `fixedContent: NSView?`; `makePanel` sets `contentView = fixedContent ?? hosting`; the doc comment names both owners.
Check: T-2 passes; `PVComboBoxTests`, `PVPopupListTests` stay green.

**STEP-3 — Picker values**
Files: `macos/App/Features/GraphCanvas/Kit/GraphCanvasPicker.swift` *(new)*, `macos/ProvenenciaTests/GraphCanvasPickerTests.swift` *(new)*.
Do: as Design and its state rules. `markRect`: `TextMatch.range(of: TextMatch.Query(query), in: label)`, x from `PVTextMetrics.textWidth` of the prefix, width of the span, height `text.height`, clipped to `text`.
Check: T-3, T-4 pass.

**STEP-4 — The list view**
Files: `macos/App/Features/GraphCanvas/Kit/GraphCanvasPickerListView.swift` *(new)*.
Do: as Design; it holds a weak reference to its picker and reads `options`, `state` and the empty line from it.
Check: builds; T-6 exercises it.

**STEP-5 — The picker view and its hosted tests**
Files: `macos/App/Features/GraphCanvas/Kit/GraphCanvasPickerView.swift` *(new)*, `macos/ProvenenciaTests/HostedWindow.swift`, `macos/ProvenenciaTests/GraphCanvasPickerHostedTests.swift` *(new)*.
Do: as Design. `TestKey`: `up` ("\u{F700}", 126), `down` ("\u{F701}", 125), both `[.numericPad, .function]` as `SourcesOutlineHostedTests` sends them; `space` (" ", 49). `makeCanvasPicker(options:)` builds a 240 pt picker with `PVFont.nsBody(size: 13)`.
Check: T-5, T-6 pass.

**STEP-6 — The toggle**
Files: `macos/App/Features/GraphCanvas/Kit/GraphCanvasToggle.swift` *(new)*, `macos/App/Features/GraphCanvas/Kit/GraphCanvasToggleView.swift` *(new)*, `macos/App/DesignSystem/Components/Switch/PVSwitch.swift`, `macos/ProvenenciaTests/GraphCanvasToggleTests.swift` *(new)*, `macos/ProvenenciaTests/GraphCanvasToggleHostedTests.swift` *(new)*.
Do: D-11 to D-13 and §6 macOS. `mouseDown` flips when enabled (no focus change); `keyDown`: a bare space flips, else `interpretKeyEvents`; `doCommand(by:)` maps commands and Tab per D-12. Accessibility: `isAccessibilityElement` true, role `.checkBox`, subrole `.switch`, label, value `NSNumber(value: isOn)`, `accessibilityPerformPress` flips when enabled.
Check: T-7, T-8 pass.

**STEP-7 — Gallery sections**
Files: `macos/App/Features/GraphCanvas/Kit/Gallery/GraphCanvasKitGallery.swift`.
Do: as §6 macOS Gallery; captions repaint on `onPick` and `onChange`.
Check: Debug build shows the sections; `xcodebuild -project macos/Provenencia.xcodeproj -scheme Provenencia -configuration Release build` succeeds; `python3 scripts/check-patterns.py` passes.

**STEP-8 — Docs and close out**
Files: `macos/App/Features/GraphCanvas/Kit/README.md`, `VERSION`, `core/version.go`, the four `MARKETING_VERSION` lines in `macos/Provenencia.xcodeproj/project.pbxproj`, `docs/deployment-plan/spike-19/completed.md`, `docs/deployment-plan/spike-19/deployment-plan.md` (map row), this plan (status, Landed note).
Do: README type-table rows for every new type and the renamed command; one sentence each on D-1 and D-4/D-5 (what the picker reuses and what it does not), and D-11. Bump to the next patch. Per the Definition of done.
Check: `scripts/check-pr.sh` prints `check-pr: PASS`.

Commits: one per behavior, each subject one full imperative sentence ending in a period ("Add a type-ahead picker to the canvas kit."). No WIP commits.

## 8. Tests

| ID | Layer | File · test | Case: input → expected | Covers |
| --- | --- | --- | --- | --- |
| T-1 | Swift | `GraphCanvasInputHostedTests` `arrowsGoToOnOtherCommand`, `focusChangesAreReported` *(new)*; `GraphCanvasInputTests` updated to `GraphCanvasControlCommand` | ↓ with `onOtherCommand` taking it → hears `moveDown:`, text unchanged; with it returning false → caret still moves; focus in, out → `onFocusChange` true, false | D-7, D-10 |
| T-2 | Swift | `PVPopupWindowHostTests` *(new)* `appKitContentIsThePanelContent` | Host with an `NSView` and an anchor in a hosted window; `show(at:)` → `isShown`, the panel's `contentView` is that view; `hide()` → not shown | D-2 |
| T-3 | Swift | `GraphCanvasPickerTests` *(new)* `typingLandsOnTheFirstMatch`, `blankQueryCloses`, `arrowWithNothingTypedOpensTheFullList`, `movesClampAndSkipDisabled`, `pickNeedsAHighlight`, `escapeClearsThenCancels`, `newOptionsReland`, `firstVisibleFollowsTheHighlight` | AC-1.1, 1.2, 1.4 to 1.7, 1.10 cases on Occupation / Residence / Religion and on 300 items; a disabled first row; options replaced while open | AC-1.1, AC-1.2, AC-1.4, AC-1.5, AC-1.6, AC-1.7, AC-1.10, D-6 |
| T-4 | Swift | `GraphCanvasPickerTests` `selectorsMapToHighlightKeys`, `listLayoutCapsAtEightRows`, `markRectCoversTheMatch` | Each D-8 selector → its key; `insertTab:` → nil. 3 rows → height 3 × rowHeight + 8; 300 → 8 rows; 0 → one row. "Residence", "sid" → a rect whose x is the width of "Re" | D-8, AC-1.10, AC-1.11 |
| T-5 | Swift | `GraphCanvasPickerHostedTests` *(new)* `typeAndReturnPicks`, `nothingTypedShowsNoList`, `arrowOpensTheList`, `escapeClearsThenCancels`, `focusLossCloses`, `windowResignKeyCloses` | AC-1.1, 1.3, 1.5, 1.6, 1.8 through `typeText` / `pressKey`; panel shown read from `listFrameOnScreen` | AC-1.1, AC-1.3, AC-1.5, AC-1.6, AC-1.8, D-9 |
| T-6 | Swift | `GraphCanvasPickerHostedTests` `listSitsUnderTheField`, `clickingARowPicks`, `disabledRowTakesNoClick` | Open list → `listFrameOnScreen.maxY` = field's screen `minY` − `PVPopupListPlacement.gap`, width 240. A mouse-down at row 2's centre in the list view → `onPick` row 2; on a disabled row → nothing | AC-1.9, D-2 |
| T-7 | Swift | `GraphCanvasToggleTests` *(new)* `thumbMovesWithValue`, `flipRefusedWhenDisabled`, `ringOnlyWhenFocusedAndEnabled` | Thumb x 2 off, 16 on (plus ring margin); disabled flip → false, unchanged | AC-2.5, D-13 |
| T-8 | Swift | `GraphCanvasToggleHostedTests` *(new)* `clickFlips`, `spaceFlipsWhenFocused`, `returnAndEscapeAreCommands`, `noFocusWithoutKeyboardNavigation`, `tabMovesOn`, `accessibilityReadsAndPresses` | AC-2.1 to 2.6; `keyboardNavigation` injected true / false; content with an input and a toggle as stops: Tab from the toggle → the input | AC-2.1, AC-2.2, AC-2.3, AC-2.4, AC-2.5, AC-2.6, D-11, D-12 |

Must stay green: everything `scripts/check-pr.sh` runs; most likely to break: `GraphCanvasInputTests`, `GraphCanvasInputHostedTests`, `GraphCanvasLiveContentHostedTests`, `PVComboBoxTests`, `PVPopupListTests`.

## 9. Definition of done

```
- [ ] Every AC in §2 is true: test name or manual check line for each
- [ ] Every T-# in §8 exists and passes
- [ ] scripts/check-pr.sh prints check-pr: PASS (gofmt, go vet, go test, Xcode tests with no Swift warning, catalog and plan-doc checks)
- [ ] No Out line was implemented; no code outside §4 / §6 was refactored
- [ ] New user-facing copy is in L10n + Localizable.xcstrings; no stale strings left (none: §6 Strings)
- [ ] Sweep: `GraphCanvasInputCommand` `rg`'d across `.agents/`, `.cursor/rules/`, `docs/*.md`, `macos/` and `L10n.swift` with no hit left; `scripts/check-guidance-names.py` passes (check-pr runs it)
- [ ] Every row of **Rules this plan bends** has the user's answer, and its rule is updated (none)
- [ ] UI matches the brief inventory; no new kit primitive unless the brief marks it New (no brief: §6 macOS)
- [ ] Release build succeeds with no gallery (STEP-7)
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
2. Picker: click it; no list. Type "1"; a list floats under the field, no wider than it, at most 8 rows, the first highlighted. ↓ past the eighth row scrolls it; the scroll wheel scrolls it; the pointer highlights the row under it; "Item 13" never highlights. Return picks; "Picked:" updates and the list closes. Scroll the gallery window and move the window while the list is open: it follows the field.
3. (AC-1.11) Type "sid": Residence shows with "sid" marked as in the Add Source combo box. Escape clears and closes; Escape again leaves "Picked:" as it was. Type "zzz": the empty line. Type "re", click elsewhere in the window, then switch app: the list closes each time.
4. Toggle: click Off and On; each flips and "Last change" updates; Disabled takes no click. With System Settings → Keyboard → Keyboard navigation on, Tab reaches each enabled toggle with a ring and Space flips it; with it off, Tab skips them.
5. (AC-1.12, AC-2.6) VoiceOver on: typing "re" speaks the count with the first row; ↓ speaks the next row and its position; a toggle reads its label, "switch" and its value.
6. The Evidence graph on the 110-Subject Source and the Add Source dialog's combo box: as before.

## 11. Risks and stop conditions

| Risk | Mitigation |
| --- | --- |
| The field editor sends a selector other than D-8's for an arrow sent by `pressKey` | T-5 first; Stop condition |
| A click in the non-key panel ends the field's editing and closes the list before the pick lands | T-6 and manual check 2; Stop condition |

**Stop and report if:**

- An arrow, Home, End or Page key reaches `doCommandBy` as a selector not in D-8; report which.
- Clicking a list row makes the field resign first responder (`onFocusChange(false)` before `onPick`).
- `PVPopupWindowHost` cannot take an `NSView` without changing what `.pvPopupList` or `PVContextMenu` do (D-2).
- `PVPopupListSpeech.utterance` needs a SwiftUI view to post (D-4).
- An Evidence graph test, `PVComboBoxTests` or manual check 6 changes behavior.

## 12. Open questions

None.

## 13. PR

**Title:** S19-04 — Canvas kit: type-ahead picker and toggle
**Body:** objective in one sentence; what shipped against each US; AC evidence; deviations from the plan; manual check; `Plan: docs/deployment-plan/spike-19/prs/S19-04-canvas-kit-picker-toggle.md`.
