# S19-03 — Canvas kit: live-item host, field and focus ring

**Status:** Draft
**Spike / slice:** Spike 19 · Slice 1 — Foundations
**Map row:** [`../deployment-plan.md`](../deployment-plan.md#pr-map)
**Brief:** — (no chrome change: nothing a researcher sees changes; the kit is drawn only in a Debug-build gallery window, per the map)
**Board:** —
**Depends on:** S19-02 (landed [#1196](https://github.com/Jake-Robins-Studios/provenencia/pull/1196))
**Blocks:** S19-04, S19-08
**Branch:** `s19-03-canvas-kit-live-field`
**Version bump:** patch — the shipped canvas gains a code path no researcher reaches yet, as S19-01 and S19-02 ([`docs/versioning.md`](../../../versioning.md))
**Skills to load:** [`add-ui-component`](../../../../.agents/skills/add-ui-component/SKILL.md), [`add-swift-test`](../../../../.agents/skills/add-swift-test/SKILL.md), [`add-localized-string`](../../../../.agents/skills/add-localized-string/SKILL.md) (for `Text(verbatim:)` only)
**Rules that bind:** `.cursor/rules/macos-client.mdc`, `.cursor/rules/swift-tests.mdc`, `.cursor/rules/design-system-layers.mdc`
**Context:** [feature §3 "Built in AppKit, by hand"](../evidence-entry-on-cards.md#built-in-appkit-by-hand), [feature §8](../evidence-entry-on-cards.md#8-an-appkit-component-library-for-the-canvas), [`Features/GraphCanvas/README.md`](../../../../macos/App/Features/GraphCanvas/README.md); working rules: "The canvas form is hand-built AppKit", "The canvas controls are bespoke where the card needs them"
**Planned:** 2026-12-07 against `main` @ `1276d2f`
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

The canvas gets its first hand-built AppKit pieces: an item that swaps its cached image for live controls and back and grows while live, a single-line text field with its own Return and Escape handling, and a focus ring. A Debug-only gallery window shows each piece and lets you type into a live test item. Nothing on the Evidence graph changes ([feature §8](../evidence-entry-on-cards.md#8-an-appkit-component-library-for-the-canvas)).

**Why now.** S19-04 adds the picker and toggle into the same kit and gallery, and S19-08 makes a card live with these pieces; both need the live path and its key handling proven in hosted-window tests first, which is the lesson the metadata board taught ([`metadata-board-redesign.md`](../../../ideas/metadata-board-redesign.md)).

**What stays.** Every Evidence graph card, its paint, hits, drag, rotors and accessibility; `GraphCanvasDocumentView` refusing first responder; the item contract for items that never go live.

## 2. User stories

**US-1.** As a contributor building a card, I make one canvas item live, grow it, and return it to its image.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-1.1 | Item `a` (content 100×80) and `beginLive("a", content: v)` | Returns true; `v` is a subview of `a`'s view at (24, 24, 100, 80) and fills it as the item grows |
| AC-1.2 | `resizeLiveItem(to: 100×140)`, then `(to: 60×60)` | Content size 100×140 with the view's top-left unmoved, `onItemContentSizeChange("a", 100×140)`; then 100×80 (never below built height, width kept) |
| AC-1.3 | `update` pushes `a` with a changed model while live | `a`'s view is not rebuilt and `v` keeps first responder; `endLive()` rebuilds it once from the latest item |
| AC-1.4 | `endLive()` with no model change | `a`'s view has no subviews, its content size is back to 100×80 (reported), and its image is repainted |
| AC-1.5 | `update` without `a` while `a` is live | Live ends; `onLiveEnded("a")` |
| AC-1.6 | `beginLive("b", …)` while `a` is live | `onLiveEnded("a")`, then `b` is live; `beginLive("zz", …)` for an unknown id returns false and changes nothing |
| AC-1.7 | `GraphCanvasDocumentView.hitTest` at a point over a live field, over the live content's background, and over a non-live item | The field's text field; the document view; the document view |

**US-2.** As a contributor, I put a canvas text field in live content and hear what the researcher pressed.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-2.1 | A focused field; key presses F, a, r, m, e, r | `text == "Farmer"`; `onTextChange` last heard "Farmer" |
| AC-2.2 | Return, then Escape | `onCommand(.submit)` once, text kept, the field still focused; then `onCommand(.cancel)` once |
| AC-2.3 | The field takes focus, then focus moves away; a disabled field is asked to take focus | `state.showsRing` true, then false; the disabled field refuses and its ring never shows |
| AC-2.4 | `GraphCanvasFieldLayout(width: 200, font: f)` | `size.height == lineHeight(f) + 2 × paddingY + 2 × ringMargin`; `text` inside `chrome`; the ring's stroke inside (0, 0, `size`) |
| AC-2.5 | A field built with accessibility label "Occupation" | Its text field's `accessibilityLabel()` is "Occupation" |

**US-3.** As a researcher in a live card, Tab and Shift-Tab cycle its fields and never leave it.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-3.1 | Live content with fields 1, 2, 3; field 1 focused | Tab → 2 → 3 → 1; Shift-Tab from 1 → 3 |

**US-4.** As the user, I check the kit's pieces in a gallery before any card uses them.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-4.1 | Debug build, Window → Canvas Kit Gallery | The gallery opens with Field, Focus ring and Live item sections (manual check 1) |
| AC-4.2 | Click the test item; type; Tab; Return twice; Escape | Live, typing shows, Tab cycles, each Return adds a field and the item and its edge grow, Escape returns it to an image showing the typed lines (manual check 2) |
| AC-4.3 | Release build | No gallery command and no gallery window (manual check 4) |

## 3. Scope

| In | Covered by |
| --- | --- |
| Live-item host: `GraphCanvasLiveItemState`, live and resize on `GraphCanvasItemView`, `beginLive` / `resizeLiveItem` / `endLive` on `GraphCanvasItemLayer`, the document's hit test | STEP-1, STEP-2, AC-1.1 to AC-1.7 |
| Field: command, state, layout, view | STEP-3, STEP-4, AC-2.1 to AC-2.5 |
| Focus ring: layout and paint | STEP-3, AC-2.4 |
| Live content view: the closed Tab loop, background clicks to the canvas | STEP-5, AC-3.1, AC-1.7 |
| Debug-only gallery window and its Window menu command | STEP-6, AC-4.1 to AC-4.3 |
| Kit README; `Features/GraphCanvas/README.md` item contract; `add-ui-component`, `design-system-layers.md`, `add-swift-test` lines | STEP-7 |

| Out | Home |
| --- | --- |
| Type-ahead picker, toggle | S19-04 |
| Any Evidence card going live, the card controller, click-off closing a card | S19-08 |
| The field's final look and its error mark | S19-08, drawn by S19-D3 |
| Paint fixes (shadows downward, live color space) | S19-08 |
| The cards' focus model, Tab between cards, VoiceOver groups for cards | S19-18, S19-19 |
| Moving the private key-press helpers in `SourcesOutlineHostedTests` and `ConclusionAnchorRestoreTests` onto the new shared one | not planned (their key codes and flags differ per test) |

## 4. Current state

| Area | Where | Today |
| --- | --- | --- |
| Item base | `macos/App/Features/GraphCanvas/GraphCanvasItemView.swift` `GraphCanvasItemView` | `contentSize` is a `let`, so an item cannot grow; `frameSize(for:)` is private; `displayIgnoringOpacity` says "Item views have no subviews" |
| Item layer | `GraphCanvasItemLayer.swift` `GraphCanvasItemLayer.update(_:)` | Rebuilds a view whenever its model changes, which would drop live controls and their first responder; no live item, no size report |
| Document | `GraphCanvasDocumentView.swift` `hitTest(_:)` | Returns `self` for every point, so no subview can take a click |
| Item contract | `Features/GraphCanvas/README.md` "The item contract, in one place" | "Add no subviews" |
| Key commands | `DesignSystem/Components/TextArea/PVTextArea.swift` `PVTextAreaTabRouting`, `PVTextAreaCompletionSession.handle(_:)` | Map `doCommandBy` selectors to moves; text-area specific |
| Input look | `DesignSystem/Components/Input/PVInput.swift` `PVInputChrome` | The tokens a field uses (`surfaceRaised`, `borderDefault`, `borderFocus`, `PVRadius.sm`) |
| Focus ring | `DesignSystem/Tokens/PVElevation.swift` `focusRingWidth`, `focusRingOpacity`, `pvFocusRing` | SwiftUI only |
| Scenes | `macos/App/App/ProvenenciaApp.swift` `ProvenenciaApp.body` | One `Window` scene; `.commands` holds the app's command groups |
| Debug-only code | `macos/App/Platform/PreviewFixtures.swift` | A whole file under `#if DEBUG`; `scripts/check-patterns.py` `swift-debug-only-in-release` fails a reference outside one |
| Xcode | `macos/Provenencia.xcodeproj/project.pbxproj` "Exceptions for \"Features\" folder" | Lists `Features/GraphCanvas/README.md`; a new README needs a line |
| Tests | `macos/ProvenenciaTests/GraphCanvasItemLayerTests.swift`, `GraphCanvasItemViewTests.swift`, `HostedWindow.swift`, `SourcesOutlineHostedTests.swift` `press(_:_:)` | Layer and view contracts; hosted windows; a private key-press sender |

**Precedent.** S19-02 ([#1196](https://github.com/Jake-Robins-Studios/provenencia/pull/1196)) split card parts into pure layout values (`EvidenceCardRowLayout`) the painter reads: copy that shape for `GraphCanvasFieldLayout`. `GraphCanvasSelection` (S19-01, `Features/GraphCanvas/GraphCanvasSelection.swift`) is the pure-state precedent. `SourcesOutlineHostedTests.press` is how a real key event reaches a hosted view. `EvidenceGraphDocument` is how a host pushes items and wires the pointer: the gallery's canvas copies it, smaller.

## 5. Decisions

| ID | Decision | Why | Rejected |
| --- | --- | --- | --- |
| D-1 | The live mechanism is in `Features/GraphCanvas/` (item view, item layer, hit test, `GraphCanvasLiveItemState`); the pieces on it are in `Features/GraphCanvas/Kit/` *(new)* | Only the item types can host subviews; the core must not depend on the kit | All in the kit |
| D-2 | One live item at a time; `beginLive` on another id ends the current one. `onLiveEnded(id)` fires on every end, whoever ended it | Feature §3; one callback keeps the host in step | A callback for layer-initiated ends only |
| D-3 | While live, a model change does not rebuild the view; the layer keeps the latest item and rebuilds once at `endLive` | A rebuild drops the controls and their first responder mid-typing | Moving the content into a rebuilt view — that resigns its first responder |
| D-4 | A live item keeps its built width and never goes below its built height; `endLive` without a rebuild returns it to its built size | The grid places by width; the card grows downward (feature §3) | Free resizing |
| D-5 | While live, the item still shows its painted image (repainted on each resize) under the live content; `isLive` lets a subclass leave out what the controls draw; `renderImage` stays paint-only | One paint path | A second draw path while live |
| D-6 | The document's `hitTest` returns a live control under the point; the live content view returns nil for its own background, so those clicks reach the pointer | Selecting and dragging a live card stay the pointer's | Content swallowing every click |
| D-7 | The field is an `NSTextField` (no bezel, background or system focus ring) in a thin view that paints chrome and ring; a private subclass reports focus from `becomeFirstResponder` and `textDidEndEditing` | The field editor brings IME, undo and VoiceOver; `controlTextDidBeginEditing` fires only on the first key | A custom `NSTextInputClient` view |
| D-8 | The field claims only Return (`insertNewline:` → `.submit`) and Escape (`cancelOperation:` → `.cancel`); Tab follows AppKit's key view loop | The loop Full Keyboard Access follows; it reaches text fields with keyboard navigation off | A kit Tab model — S19-18 owns moves between cards |
| D-9 | `GraphCanvasLiveContentView` closes the key view loop over its stops, so Tab never leaves the live item | Feature §7: Tab cycles inside a card | An open loop into the window |
| D-10 | The focus ring is a layout with a paint method, no view or state of its own: it strokes outside its target, and the owner of focus decides when to paint it | A painted card and a live field draw it alike | A ring `NSView` overlay |
| D-11 | The field's look is the kit's input look (`PVInputChrome` tokens, §6 macOS); S19-08 restyles it from S19-D3 | No brief gates S19-03 (map) | A card look ahead of S19-D3 |
| D-12 | The gallery is Debug-only: files wrapped in `#if DEBUG`, a `Window` scene and a Window menu command added under `#if DEBUG`, strings `Text(verbatim:)` | Never ships, nothing to translate | A SwiftUI preview — it cannot take real typing |
| D-13 | Canvas kit view tests send real key events through a hosted window (user, 2026-12-07) | The key path through the field editor is the behavior under test | Testing only handlers |

**Rules this plan bends.** `add-swift-test` says "Do not synthesize mouse or key events through a window". D-13 does it for canvas kit views; the user chose that on 2026-12-07; STEP-7 adds the exception to the skill.

## 6. Design

### Codebase fit

| New *(this PR adds)* | Kind | Closest existing | Why not reuse or extend it |
| --- | --- | --- | --- |
| `Features/GraphCanvas/GraphCanvasLiveItemState.swift` `GraphCanvasLiveItemState` *(new)* | type | `GraphCanvasSelection` | Different job (the live item's size and held model); same pure shape |
| `GraphCanvasItemView` `resizeContent(to:)`, `hostLive(_:)`, `removeLive()`, `isLive`, `liveContent`, `static liveContentFrame(contentSize:)` *(new)*; `contentSize` becomes `private(set) var`, `frameSize(for:)` internal | func | — | Extends the base every item already uses |
| `GraphCanvasItemLayer` `beginLive(_:content:)`, `resizeLiveItem(to:)`, `endLive()`, `liveItemID`, `onLiveEnded`, `onItemContentSizeChange`, `liveHitView(atDocumentPoint:)` *(new)* | func | `GraphCanvasItemLayer.preview` | The preview is a stand-in with no id; live is an item's own view |
| `Features/GraphCanvas/Kit/GraphCanvasField.swift`: `GraphCanvasFieldCommand`, `GraphCanvasFieldState`, `GraphCanvasFieldLayout` *(new)* | type | `PVTextAreaTabRouting`, `PVInputChrome` | Text-area and SwiftUI specific; the kit field is AppKit and claims two commands |
| `Features/GraphCanvas/Kit/GraphCanvasFieldView.swift` `GraphCanvasFieldView` *(new)* | component | `PVInput` | SwiftUI; the canvas needs AppKit and its own key path (working rule) |
| `Features/GraphCanvas/Kit/GraphCanvasFocusRing.swift` `GraphCanvasFocusRing` *(new)* | type | `View.pvFocusRing` | SwiftUI only; same tokens |
| `Features/GraphCanvas/Kit/GraphCanvasLiveContentView.swift` `GraphCanvasLiveContentView` *(new)* | component | — | No AppKit container with a closed key view loop exists |
| `Features/GraphCanvas/Kit/Gallery/GraphCanvasKitGallery.swift`, `GraphCanvasKitGalleryCanvas.swift` *(new, `#if DEBUG`)* | file | `EvidenceGraphDocument` | The gallery copies its host shape with two test items |
| `Features/GraphCanvas/Kit/README.md` *(new)* | doc | `Features/GraphCanvas/README.md` | One README per module, as the feature asks |
| `HostedWindow.swift` `pressKey(_:in:modifiers:)` *(new)* | helper | `SourcesOutlineHostedTests.press` (private) | Shared by three new suites |

**Builds on.** `GraphCanvasItemView`'s cached image, `GraphCanvasItemLayer`, `PVPainter` and kit tokens, `PVTextMetrics`, `hostInBorderlessWindow(nsView:size:)` and the `.hostedWindows` trait.
**Deletes.** None — nothing becomes dead; the README sentence "Add no subviews" and the `displayIgnoringOpacity` comment are rewritten (STEP-1, STEP-7).
**Next adds.** S19-04 adds the picker and toggle as kit pieces with the same split, as stops of `GraphCanvasLiveContentView`, and as gallery sections. S19-08's card controller calls `beginLive` / `resizeLiveItem` / `endLive`, records each grown layout in `EvidenceCardLayoutStore` from `onItemContentSizeChange`, and restyles the field from S19-D3. S19-18 paints `GraphCanvasFocusRing` on a focused card.

Signatures that cross files:

```swift
struct GraphCanvasLiveItemState: Equatable {
    let id: String
    let builtSize: CGSize
    private(set) var size: CGSize
    private(set) var modelChanged: Bool
    init(id: String, builtSize: CGSize)
    mutating func resize(to requested: CGSize) -> CGSize   // width = builtSize.width, height ≥ builtSize.height
    mutating func noteModelChange()
    var endsWithRebuild: Bool { modelChanged }
}

enum GraphCanvasFieldCommand: Equatable { case submit, cancel
    init?(selector: Selector) }                            // insertNewline: → submit, cancelOperation: → cancel

struct GraphCanvasFieldState: Equatable {
    var isFocused = false
    var isEnabled = true
    var showsRing: Bool { isFocused && isEnabled }
}

struct GraphCanvasFieldLayout: Equatable {
    static let paddingX: CGFloat = 8, paddingY: CGFloat = 4
    static let ringMargin = PVElevation.focusRingWidth
    init(width: CGFloat, font: NSFont)
    let size: CGSize; let chrome: CGRect; let text: CGRect; let ring: GraphCanvasFocusRing
}

struct GraphCanvasFocusRing: Equatable {
    init(around target: CGRect, cornerRadius: CGFloat)     // rect = target outset by width / 2
    let rect: CGRect; let cornerRadius: CGFloat; let width: CGFloat   // width = PVElevation.focusRingWidth
    @MainActor func paint(_ painter: PVPainter)            // PVColor.borderFocus at focusRingOpacity
}

final class GraphCanvasFieldView: NSView {                 // flipped
    init(layout: GraphCanvasFieldLayout, font: NSFont, text: String, placeholder: String, accessibilityLabel: String)
    var text: String { get set }
    var isEnabled: Bool { get set }
    private(set) var state: GraphCanvasFieldState
    var keyView: NSView { get }                            // the text field, a stop for the live content
    var onCommand: ((GraphCanvasFieldCommand) -> Void)?
    var onTextChange: ((String) -> Void)?
}

final class GraphCanvasLiveContentView: NSView {           // flipped
    var stops: [NSView] { get set }                        // sets nextKeyView 0 → 1 → … → last → 0
    func focus(stopAt index: Int)                          // makeFirstResponder; out of range does nothing
}
```

### Reach

| New path or state | Destination | Checked |
| --- | --- | --- |
| An item view with subviews | `GraphCanvasItemView.renderImage(scale:)` | Draws `paint()` only (T-2) |
| A click that is not the document's | `GraphCanvasDocumentView.hitTest` | Only over a live control; no Evidence item goes live here (T-4) |
| An item removed or rebuilt while live | `GraphCanvasItemLayer.update(_:)` | Removal ends live (AC-1.5); a model change is held (AC-1.3) |
| Content origin moves while live | `placeAll()` | Subviews move with the item (T-3) |

### Scale

None — one live item at a time; `update` adds one id comparison, and a resize repaints one item. The map's 110-card graph is untouched in this PR.

### Edges

- **Assumptions.** `update` assumed a changed model means a new view; a live item breaks that, so D-3 holds the change (T-3 `liveModelChangeIsHeldUntilEnd`). The item frame assumed a fixed `contentSize`; resize keeps the top-left, so `place` stays right (T-2 `resizeKeepsTheTopLeft`).
- **Neighbors.** A request below the built height → built height; above → as asked; a different width → built width (T-1). Ending with no model change → built size; with one → rebuilt at the latest model's size (T-3).
- **Removed inputs.** An item removed while live loses what was typed in its controls; the host hears `onLiveEnded` (AC-1.5). `beginLive` for an unknown id changes nothing (AC-1.6).
- **Real data.** None — no table or seed drives a rule.
- **Untrusted size.** None — no data the app did not write is read.

### Schema

None — no catalog change.

### Go core

None — Swift only.

### FFI

None —

### macOS

Homes are in Codebase fit. The field's look (D-11): `surfaceRaised` fill, 1pt `borderDefault` (`borderFocus` when focused), `PVRadius.sm`; text `textPrimary`, placeholder `textMuted`, disabled text `textFaint`; the font is the host's (gallery: `PVFont.nsBody(size: 13)`).

**The gallery window** (`Window` id `canvasKitGallery`, title "Canvas Kit Gallery", 900×700, scrolls vertically), top to bottom:

1. **Appearance**: a segmented control System / Light / Dark that sets `.preferredColorScheme` on the window's content.
2. **Field**: one `GraphCanvasLiveContentView` (an `NSViewRepresentable`) holding four 240pt fields, each with a mono caption above it: "Empty" (placeholder "Placeholder"), "Filled" ("Farmer"), "Long text in 120pt" (a 120pt field holding "Occupation of the head of household"), "Disabled" ("Farmer", disabled). The first three are stops, so Tab cycles them; clicking shows the focused state.
3. **Focus ring**: three painted targets with their rings: a 240×30 field-sized rect at `PVRadius.sm`, a 220×120 card-sized rect at 10, and a 24×24 circle.
4. **Live item**: a 700×360 `GraphCanvasScrollView` holding two items 220pt wide on the grid: "Test item" at (40, 40) and "Anchor" at (400, 200), joined by one edge drawn in the base layer with `GraphCanvasEdgeGeometry` from the items' current content sizes (updated from `onItemContentSizeChange`). Each item paints a `surfaceRaised` card with a `borderDefault` border at radius 10, its title, and one line per saved text. Clicking "Test item" (pointer `onSelect`) makes it live: a `GraphCanvasLiveContentView` with two fields, cursor in the first. Return in any field appends a field at the bottom (up to 5), resizes the live item by one field height, and focuses the new field. Escape, or a click on empty canvas (`onDeselect`), ends live and pushes the item with the non-empty field texts as its lines. Under the canvas, one caption line reads "Live: Test item" or "Live: none".

**`GraphCanvasKitGalleryCommands`**: a `CommandGroup(after: .windowList)` button "Canvas Kit Gallery" that calls `openWindow(id: "canvasKitGallery")`, added to `ProvenenciaApp.body`'s `.commands` and the `Window` scene added to `body`, both inside `#if DEBUG`.

States: a field empty, filled, focused, disabled, overflowing; an item at rest, live, grown, and back. Accessibility: each field's text field carries its host's label; while live, the item's subviews are its accessibility children (AppKit's default).

### Strings

None — the kit takes its labels from the host; the gallery is Debug-only (D-12).

## 7. Steps

**STEP-1 — The live item's state and view**
Files: `Features/GraphCanvas/GraphCanvasLiveItemState.swift` *(new)*, `Features/GraphCanvas/GraphCanvasItemView.swift`, `macos/ProvenenciaTests/GraphCanvasLiveItemStateTests.swift` *(new)*, `GraphCanvasItemViewTests.swift`. Skill: `add-swift-test`.
Do: the state and the view API in Codebase fit. `resizeContent(to:)` keeps the frame origin and calls `invalidatePaint()`; `hostLive(_:)` adds the content at `liveContentFrame` with `autoresizingMask = [.width, .height]`; `hostLive` and `removeLive` repaint. Rewrite the `displayIgnoringOpacity` comment: live controls are never in the image.
Check: T-1, T-2 pass.

**STEP-2 — The item layer hosts one live item; the document lets its controls take clicks**
Files: `GraphCanvasItemLayer.swift`, `GraphCanvasDocumentView.swift`, `GraphCanvasItemLayerTests.swift`, `macos/ProvenenciaTests/GraphCanvasLiveItemHostedTests.swift` *(new)*.
Do: the layer API in Codebase fit, per D-2 to D-4. The layer keeps a `GraphCanvasLiveItemState` and the latest pushed `GraphCanvasItem` for the live id; `endLive` removes the content, then rebuilds from that item or resizes to the built size, reports a changed size, and calls `onLiveEnded`. `GraphCanvasDocumentView.hitTest` returns `items.liveHitView(atDocumentPoint:)` when non-nil, else `self`.
Check: T-3, T-4 pass; `GraphCanvasItemLayerTests` and `GraphCanvasItemViewTests` stay green.

**STEP-3 — Field and focus ring values**
Files: `Features/GraphCanvas/Kit/GraphCanvasField.swift` *(new)*, `Features/GraphCanvas/Kit/GraphCanvasFocusRing.swift` *(new)*, `macos/ProvenenciaTests/GraphCanvasFieldTests.swift` *(new)*.
Do: the command, state, layout and ring as in Design. Layout: `chrome` is (0, 0, width, height) inset by `ringMargin`; `text` is `chrome` inset by `paddingX`, `paddingY`; `ring` is `GraphCanvasFocusRing(around: chrome, cornerRadius: PVRadius.sm)`; height = `PVTextMetrics.fontLineHeight(font) + 2 × paddingY + 2 × ringMargin`, rounded up to whole points.
Check: T-5 passes.

**STEP-4 — The field view**
Files: `Features/GraphCanvas/Kit/GraphCanvasFieldView.swift` *(new)*, `HostedWindow.swift`, `macos/ProvenenciaTests/GraphCanvasFieldHostedTests.swift` *(new)*.
Do: per D-7 and the macOS table. The text field sits at `layout.text`; `draw(_:)` paints the chrome through `PVPainter`, and the ring through `layout.ring.paint` when `state.showsRing`; a focus change updates `state` and sets `needsDisplay`. The delegate's `control(_:textView:doCommandBy:)` returns true only for a `GraphCanvasFieldCommand`; `controlTextDidChange` calls `onTextChange`. A disabled field's text field has `isEnabled = false`. Add `pressKey(_ characters: String, in window: NSWindow, keyCode: UInt16, modifiers: NSEvent.ModifierFlags = [])` to `HostedWindow.swift`, sending a `keyDown` through `window.sendEvent` as `SourcesOutlineHostedTests.press` does (Return 36, Tab 48, Escape 53).
Check: T-6 passes.

**STEP-5 — The live content view**
Files: `Features/GraphCanvas/Kit/GraphCanvasLiveContentView.swift` *(new)*, `macos/ProvenenciaTests/GraphCanvasLiveContentHostedTests.swift` *(new)*.
Do: per D-6 and D-9 and the Design signature.
Check: T-7, T-8 pass.

**STEP-6 — The gallery**
Files: `Features/GraphCanvas/Kit/Gallery/GraphCanvasKitGallery.swift` *(new)*, `Features/GraphCanvas/Kit/Gallery/GraphCanvasKitGalleryCanvas.swift` *(new)*, `macos/App/App/ProvenenciaApp.swift`. Skill: `add-localized-string` (`Text(verbatim:)`).
Do: as **The gallery window** in Design. Both files are wrapped whole in `#if DEBUG`; `ProvenenciaApp` adds the scene and `GraphCanvasKitGalleryCommands` inside `#if DEBUG`.
Check: a Debug build opens the gallery from the Window menu; `xcodebuild -project macos/Provenencia.xcodeproj -scheme Provenencia -configuration Release build` succeeds; `python3 scripts/check-patterns.py` passes.

**STEP-7 — Docs**
Files: `Features/GraphCanvas/Kit/README.md` *(new)*, `Features/GraphCanvas/README.md`, `macos/Provenencia.xcodeproj/project.pbxproj`, `.agents/skills/add-ui-component/SKILL.md`, `docs/design-system-layers.md`, `.agents/skills/add-swift-test/SKILL.md`.
Do:
- Kit README: a type table (every Kit type plus the live-item host's core types), the split (layout, state, thin view; a controller only at the card layer), the reuse contract (no Evidence, catalog or store types; kit tokens and `PVPainter`; pure rules shared with `PV*` controls where they fit), testing (pure tests; hosted-window real-key tests; the gallery gets a section for every piece).
- `Features/GraphCanvas/README.md`: "Add no subviews" becomes "Add no subviews; a live item hosts its controls through `GraphCanvasItemLayer.beginLive` (the Kit README)"; the `GraphCanvasItemView` and `GraphCanvasItemLayer` table rows name the live API; "Pointer ownership" says a live control takes its own clicks.
- `project.pbxproj`: add `Features/GraphCanvas/Kit/README.md` to the Features exceptions.
- `add-ui-component` "Decision": one line — hand-built AppKit controls for the canvas go in `macos/App/Features/GraphCanvas/Kit/` *(new)* (content-agnostic) or the feature folder (card layer), not `DesignSystem/`.
- `design-system-layers.md` "Folder layout": the same line, linking the Kit README.
- `add-swift-test`: after "Do not synthesize mouse or key events through a window", add "except canvas kit views (`Features/GraphCanvas/Kit/`), whose hosted-window tests send real key events with `pressKey` (user, 2026-12-07)".
Check: `python3 scripts/check-guidance-names.py` passes; links resolve.

**STEP-8 — Close out**
Files: `VERSION`, `core/version.go`, `MARKETING_VERSION` (Debug and Release), `completed.md`, `deployment-plan.md` (map row), this plan (status, Landed note).
Do: bump to 0.75.4; per the Definition of done.
Check: `scripts/check-pr.sh` prints `check-pr: PASS`.

Commits: one per behavior. The subject is one full imperative sentence that says what changed, ending in a period, like the rest of `git log` ("Let a canvas item host live controls and grow."). No WIP commits.

## 8. Tests

| ID | Layer | File · test | Case: input → expected | Covers |
| --- | --- | --- | --- | --- |
| T-1 | Swift | `GraphCanvasLiveItemStateTests` *(new)* `resizeKeepsWidthAndNeverShrinksBelowBuilt`, `modelChangeEndsWithRebuild` | Built 100×80: request 300×140 → 100×140; 100×60 → 100×80. No note → `endsWithRebuild` false; after `noteModelChange` → true | AC-1.2, D-3, D-4 |
| T-2 | Swift | `GraphCanvasItemViewTests` `resizeKeepsTheTopLeft`, `hostLiveAddsTheContentAtTheContentFrame`, `liveControlsAreNotInTheImage` *(new)* | Frame at (10, 10), resize to 100×140 → origin (10, 10), size 148×188, paint count +1. `hostLive` → subview frame (24, 24, 100, 80). A live subview that counts its `draw(_:)` calls → `renderImage(scale: 1)` leaves the count at 0 | AC-1.1, D-5 |
| T-3 | Swift | `GraphCanvasItemLayerTests` `beginLiveOnUnknownIDDoesNothing`, `liveModelChangeIsHeldUntilEnd`, `endLiveWithoutChangeReturnsToBuiltSize`, `removingTheLiveItemEndsIt`, `beginningAnotherEndsTheFirst`, `resizeReportsTheNewSize`, `liveItemMovesWithTheContentOrigin` *(new)* | As AC-1.2 to AC-1.6 (AC-1.5: `update` without `a` → no subviews, `onLiveEnded("a")`), counting builds with `BuildCounter`; `contentOrigin` moved by (50, 0) → the live view and its content move 50 | AC-1.2, AC-1.3, AC-1.4, AC-1.5, AC-1.6 |
| T-4 | Swift | `GraphCanvasLiveItemHostedTests` *(new)* `hitTestReturnsALiveControl`, `aModelChangeKeepsTheFieldFocused` | A `GraphCanvasDocumentView` in a hosted window, item `a` live with a field: hit over the field → its text field; over the content's background and over a non-live item → the document. Field focused, `update` with a new model → field still first responder | AC-1.3, AC-1.7, D-6 |
| T-5 | Swift | `GraphCanvasFieldTests` *(new)* `commandsMapReturnAndEscapeOnly`, `layoutStacksPaddingAndRing`, `ringShowsOnlyWhenFocusedAndEnabled` | `insertNewline:` → submit, `cancelOperation:` → cancel, `insertTab:`, `insertBacktab:`, `moveUp:` → nil. Width 200, `PVFont.nsBody(size: 13)` → height per AC-2.4, `text` ⊂ `chrome`, `ring.rect.insetBy(-width / 2)` ⊂ bounds. State table of focused × enabled → `showsRing` only for true × true | AC-2.3, AC-2.4, D-8, D-10 |
| T-6 | Swift | `GraphCanvasFieldHostedTests` *(new)* `typingReachesTheField`, `returnSubmitsAndEscapeCancels`, `focusShowsTheRing`, `aDisabledFieldRefusesFocus`, `theLabelIsSpoken` | AC-2.1, AC-2.2, AC-2.3, AC-2.5 through `pressKey` on a `.hostedWindows` suite | AC-2.1 to AC-2.3, AC-2.5, D-13 |
| T-7 | Swift | `GraphCanvasLiveContentHostedTests` *(new)* `tabCyclesTheStopsAndWraps`, `shiftTabGoesBack`, `backgroundClicksPassThrough` | Three fields, focus 0: Tab ×3 → 1, 2, 0; Shift-Tab → 2. `hitTest` on the background → nil; on a field → its text field | AC-3.1, D-6, D-9 |
| T-8 | Swift | `GraphCanvasLiveItemHostedTests` `typeThenEscapeEndsLive` *(new)* | Live item with a field; type "abc", Escape; the test's `onCommand` calls `endLive()` → no subviews, first responder outside the item, `onLiveEnded("a")` | AC-1.4, AC-2.2 |

Must stay green: everything `scripts/check-pr.sh` runs. Most likely to break: `GraphCanvasItemLayerTests`, `GraphCanvasItemViewTests`, `EvidenceCardLayoutTests` (they build item views).

## 9. Definition of done

```
- [ ] Every AC in §2 is true: test name or manual check line for each
- [ ] Every T-# in §8 exists and passes
- [ ] scripts/check-pr.sh prints check-pr: PASS (gofmt, go vet, go test, Xcode tests with no Swift warning, catalog and plan-doc checks)
- [ ] No Out line was implemented; no code outside §4 / §6 was refactored
- [ ] New user-facing copy is in L10n + Localizable.xcstrings; no stale strings left (none: D-12)
- [ ] Sweep: each renamed or deleted name `rg`'d by its old, qualified name across `.agents/`, `.cursor/rules/`, `docs/*.md` and `L10n.swift` with no hit left; `scripts/check-guidance-names.py` passes (check-pr runs it)
- [ ] Every row of **Rules this plan bends** has the user's answer, and its rule is updated (STEP-7, add-swift-test)
- [ ] UI matches the brief inventory; no new kit primitive unless the brief marks it New (no brief: §6 macOS table)
- [ ] Release build succeeds with no gallery (STEP-6)
- [ ] Version bump as the header says (VERSION, core/version.go, MARKETING_VERSION together)
- [ ] This plan: Status → Landed in #N (date); a Landed note lists every difference from the plan
- [ ] deployment-plan.md: map row status; completed.md: one short paragraph of what shipped
- [ ] Brief moved to spike-N/design/archive/ and spike-N/design/README.md updated (none: no brief)
- [ ] Domain doc updated if a rule in docs/*.md changed: design-system-layers.md (STEP-7)
- [ ] PR description: what shipped, AC evidence, deviations, manual check
```

## 10. Manual check

Debug build. Do each in light and dark (the gallery's Appearance control).

1. (AC-4.1) Window → Canvas Kit Gallery. The window shows Appearance, Field, Focus ring and Live item.
2. (AC-4.2) Live item: click "Test item". Two fields appear, cursor in the first. Type "Farmer"; Tab moves to the second and Tab again back to the first; Shift-Tab reverses. Return twice: two fields are added, the item grows downward twice, and the edge to "Anchor" follows its new height. Escape: the fields go, and the item paints "Farmer" and any other typed lines at its new height. Click it again, type, click empty canvas: it ends the same way.
3. Field: each of the four reads as labelled; click "Empty" and see the ring outside its border; Tab cycles the three enabled fields; the long text scrolls inside its 120pt field; "Disabled" takes no click.
4. (AC-4.3) Release build (`xcodebuild … -configuration Release build`, then run it): the Window menu has no Canvas Kit Gallery.
5. The Evidence graph on the 110-Subject Source: arm and place, Connect, select, drag a card, hover a row; all as before.
6. VoiceOver on, gallery live item: each field reads its label.

## 11. Risks and stop conditions

| Risk | Mitigation |
| --- | --- |
| Key events sent to a never-shown borderless window do not reach the field editor | T-6 first; Stop condition |
| A field under canvas magnification draws soft or puts its caret off | Manual check 2 at 0.5× and 1.25× (pinch in the gallery) |
| Holding a model change while live hides a real update | Rebuild at `endLive` (D-3, T-3) |

**Stop and report if:**

- `GraphCanvasItemLayer.update(_:)` or `GraphCanvasDocumentView.hitTest(_:)` no longer does what §4 says.
- A `pressKey` keyDown sent through `window.sendEvent` to a field in a `hostInBorderlessWindow(nsView:size:)` window does not change its text, or Escape arrives at `doCommandBy` as a selector other than `cancelOperation:` (D-8, D-13).
- Tab from the last stop leaves the live content even with the loop closed (D-9).
- An Evidence graph test or manual check 5 changes behavior.
- A Release build fails on a gallery type (D-12).

## 12. Open questions

None.

## 13. PR

**Title:** S19-03 — Canvas kit: live-item host, field and focus ring
**Body:** objective in one sentence; what shipped against each US; AC evidence; deviations from the plan; manual check; `Plan: docs/deployment-plan/spike-19/prs/S19-03-canvas-kit-live-field.md`.
