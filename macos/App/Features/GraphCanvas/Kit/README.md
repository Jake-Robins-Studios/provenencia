# Canvas kit

Hand-built AppKit controls for the graph canvas, drawn and keyed by hand because a card
needs its own look and its own key path. This is not the `PV*` design system: it is the layer
between [`GraphCanvas/`](../README.md) (the pan and zoom tooling) and a card.

| Type | Role |
| --- | --- |
| `GraphCanvasInputView` | A single-line text input: chrome and ring painted here, text edited by an `NSTextField` (IME, undo, VoiceOver). Reports `onCommand` and `onTextChange` |
| `GraphCanvasInputLayout` | Pure: where the input's chrome, text and ring sit, from its width and font |
| `GraphCanvasControlState` | Pure: focused and enabled, and whether the ring shows; every canvas control holds one |
| `GraphCanvasControlCommand` | Return (`submit`) and Escape (`cancel`), reported by every canvas control; every other selector is not a command |
| `GraphCanvasFocusRing` | Pure: a ring that strokes outside its target, with a paint method |
| `GraphCanvasLiveContentView` | What a live item hosts: closes the key view loop over its `stops`, and passes background clicks to the canvas |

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

## Testing

- Pure values (layout, state, command mapping): plain tests.
- Anything where the responder chain or the field editor is the behavior: hosted-window tests on a `.hostedWindows` suite that send real keys with `pressKey` and `typeText` from `HostedWindow.swift`.
- Every piece has a section in the gallery, which the user checks by hand in light and dark.
