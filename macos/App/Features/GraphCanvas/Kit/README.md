# Canvas kit

Hand-built AppKit controls for the graph canvas, drawn and keyed by hand because a card
needs its own look and its own key path. This is not the `PV*` design system: it is the layer
between [`GraphCanvas/`](../README.md) (the pan and zoom tooling) and a card.

| Type | Role |
| --- | --- |
| `GraphCanvasInputView` | A single-line text input: chrome and ring painted here, text edited by an `NSTextField` (IME, undo, VoiceOver). Reports `onCommand`, `onTextChange`, `onFocusChange`, and every other selector (arrows, Home, Page keys) to `onOtherCommand` |
| `GraphCanvasInputLayout`, `GraphCanvasInputStyle` | Pure: where the input's chrome, text and ring sit, from its width, font and style. `.boxed` is the bordered box with a ring; `.flat` is no box and no ring, the text across the width on a 1 pt underline, for a host that paints its own focus mark |
| `GraphCanvasControlState` | Pure: focused and enabled, and whether the ring shows; every canvas control holds one |
| `GraphCanvasControlCommand` | Return (`submit`) and Escape (`cancel`), reported by every canvas control; every other selector is not a command |
| `GraphCanvasPickerView` | A type-ahead picker: an input whose list floats under it when something is typed, filters, moves with the arrows, picks with Return or a click, and clears then leaves with Escape. Reports `onPick`, `onTextChange` (after each edit, and after an Escape that clears the text) and `onCommand`: `.cancel` when Escape has nothing left to clear, `.submit` when Return picks nothing. `pinnedOption` is an option the host supplies that is never filtered and always ends the list (alone when nothing matches); the picker does not know what picking it means. `listStyle` gives the list the host's colours, inset, open top edge and highlight bar |
| `GraphCanvasPickerState` | Pure: the typed text, whether the list is open, the highlight and the first row in view; the picker's key flow |
| `GraphCanvasPickerListLayout` | Pure: the list's rows (at most eight), their rects, which slot a point is in, which row shows, and the span a query marks |
| `GraphCanvasDrawerStyle` | The shell the list and the message panel share: fill, edge, side inset and whether it opens flush under its anchor (`.standard` is the default, `.drawer(_:)` takes a kind's colours), the one placement under an anchor rect and the one fill and stroke of the open-top shape |
| `GraphCanvasPickerListView`, `GraphCanvasPickerListStyle` | The list, hand-painted: only the rows in view, reporting hover, pick and scroll as rows. The style is a drawer shell with the highlight fill and bar (`.standard` is the default, `.drawer(_:)` takes a kind's colours). A list with no rows and an empty line of "" stays closed |
| `GraphCanvasMessagePanel` | A message that floats under a view in a child panel, so the row it explains keeps its height: `message` shows it and nil hides it, with a drawer shell and the colour of its words (`.drawer(_:)` is danger on the kind's tint) |
| `GraphCanvasCheckboxView`, `GraphCanvasCheckboxStyle` | A checkbox and its label, in the look the host passes (`.standard` is the default): a click anywhere on it or Space flips it, Return and Escape are commands; reports `onChange` and `onCommand`; takes Tab whenever it is enabled |
| `GraphCanvasCheckboxLayout`, `GraphCanvasCheckboxState` | Pure: where the box, label and ring sit; the value, focus and enabled state, and the flip |
| `GraphCanvasKey`, `GraphCanvasKeysChange`, `GraphCanvasKeysRequest` | The canvas's own keys (Return, Escape, Space, the arrows, Tab and Shift-Tab, and Control-Tab and Control-Shift-Tab with keyboard navigation on) as the host hears them; and, when the canvas gains or loses first responder, `.gained(arrival:navigation:)` (the direction the key view loop brought Tab from, only with keyboard navigation on, and whether it was on) or `.lost`, so a host shows its focus only while the canvas has the keys; a `GraphCanvasKeysRequest` hands the keys back to the canvas |
| `GraphCanvasFocusRing` | Pure: a ring that strokes outside its target, with a paint method |
| `GraphCanvasLiveContentView` | What a live item hosts: closes the key view loop over its `stops`, passes background clicks to the canvas |

A Debug-only gallery window (Window → Canvas Kit Gallery, `Kit/Gallery/`) shows each piece.

## The split

Each piece is a pure **layout** (geometry from content and width), a pure **state**, and a thin
**view** that paints the layout and reports events. A controller exists only at the card layer,
which owns what the pieces mean together.

## Reuse contract

- No Evidence, catalog or store types. Labels, text and order come from the host.
- Colors, radii and fonts are the design system's tokens, drawn with `PVPainter`; pure rules (matching, speech) are shared with the `PV*` controls where they fit.
- Live content goes on a canvas item through `GraphCanvasItemLayer.live` (see the [GraphCanvas README](../README.md#items-appkit-owns-where-items-are)).
- Tab order is the host's: it sets `GraphCanvasLiveContentView.stops`, and AppKit's key view loop applies it. Tab on a card with one stop stays in its field.
- The focus ring is painted by whoever owns focus, outside its target, so it never covers text.
- A picker's list floats in a child panel under the field, off the card, and shows only once something is typed or ↑ or ↓ is pressed. It presents through the design system's popup machinery (`PVPopupWindowHost`, `PVPopupListPlacement.screenFrame`, `PVPopupWatcherView` with `PVPopupOptions.popupList`, `PVChangesAnnouncer`), not `.pvPopupList`, which needs a SwiftUI anchor.
- A picker shares the `PV*` lists' matching, pinned row included (`PVComboBoxMatch.filter(_:query:pinned:)`, which `PVComboBox`'s pinned row also uses), one `PVPopupListHighlight`, the mark's span (`TextMatch.range`) and speech (`PVPopupListSpeech`). It does not share `PVComboBox`'s two-stage Escape (its Escape clears and closes, then a second reports `.cancel`) or its Return rule (no committed label). Every pick reports how it was made (`GraphCanvasPickSource`): Return takes the highlighted row and the host may then submit, Tab takes it and the cursor moves on (never the pinned action), a click on the list only fills the field.
- Every kit control takes Tab when it is enabled, whatever the keyboard navigation setting says; a click works without focus.

## Testing

- Pure values (layout, state, command mapping): plain tests.
- Anything where the responder chain or the field editor is the behavior: hosted-window tests on a `.hostedWindows` suite that send real keys with `pressKey` and `typeText` from `HostedWindow.swift`.
- Every piece has a section in the gallery, which the user checks by hand in light and dark.
