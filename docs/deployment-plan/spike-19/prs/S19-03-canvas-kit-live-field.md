# S19-03 — Canvas kit: live-item host, field and focus ring

**Status:** Landed in #1200 (2026-12-07)
**Spike / slice:** Spike 19 · Slice 1 — Foundations
**Map row:** [`../deployment-plan.md`](../deployment-plan.md#pr-map)
**Brief:** — (no chrome change: nothing a researcher sees changes; the canvas kit is drawn only in a Debug-build gallery window, per the map)
**Board:** —
**Depends on:** S19-02 (landed [#1196](https://github.com/Jake-Robins-Studios/provenencia/pull/1196))
**Blocks:** S19-04, S19-08
**Branch:** `s19-03-canvas-kit-live-field`
**Version bump:** patch — the shipped canvas gains a code path no researcher reaches yet, as S19-01 and S19-02 ([`docs/versioning.md`](../../../versioning.md))
**Skills to load:** [`add-ui-component`](../../../../.agents/skills/add-ui-component/SKILL.md), [`add-swift-test`](../../../../.agents/skills/add-swift-test/SKILL.md), [`add-localized-string`](../../../../.agents/skills/add-localized-string/SKILL.md)
**Rules that bind:** `.cursor/rules/macos-client.mdc`, `.cursor/rules/swift-tests.mdc`, `.cursor/rules/design-system-layers.mdc`, `.cursor/rules/macos-l10n.mdc`
**Context:** [feature §3 "Built in AppKit, by hand"](../evidence-entry-on-cards.md#built-in-appkit-by-hand), [feature §7](../evidence-entry-on-cards.md#7-keyboard-and-voiceover), [feature §8](../evidence-entry-on-cards.md#8-an-appkit-component-library-for-the-canvas), [`GraphCanvas/README.md`](../../../../macos/App/Features/GraphCanvas/README.md); working rules: "The canvas form is hand-built AppKit", "The canvas controls are bespoke where the card needs them"
**Planned:** 2026-12-07 against `main` @ `1276d2f`
**Review:** [`S19-03-canvas-kit-live-field.review.md`](S19-03-canvas-kit-live-field.review.md) — Fits with changes / Ready with changes, 2 rounds, no open blocker; 5,778 words, over budget with the user's agreement (2026-12-07)

**Landed:** differences from the plan. The version is 0.75.5, not 0.75.4: `main` was already at 0.75.4 when this began, so the patch bump is the next patch, and all four `MARKETING_VERSION` lines in `project.pbxproj` moved (the plan counted three). The gallery's model wires the pointer and pushes items, `live` and hit targets itself, in the order Escape needs, instead of through `.onChange` handlers. After the user's manual check, the gallery's live item opens with one input and Return adds one below the input it was pressed in (a card never opens with two fields).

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

The canvas gets the first pieces of the **canvas kit** (`Features/GraphCanvas/Kit/`, distinct from the `PV*` design system): an item that swaps its cached image for live controls and back and grows while live, a single-line text input with its own Return and Escape handling, and a focus ring. A Debug-only gallery shows each piece. Nothing on the Evidence graph changes ([feature §8](../evidence-entry-on-cards.md#8-an-appkit-component-library-for-the-canvas)).

**Why now.** S19-04 adds the picker and toggle into the same canvas kit and gallery, and S19-08 makes a card live with these pieces; both need the live path and its key handling proven in hosted-window tests first, the lesson of [`metadata-board-redesign.md`](../../../ideas/metadata-board-redesign.md).

**What stays.** Every Evidence graph card, its paint, hits, drag, rotors and accessibility; `GraphCanvasDocumentView` refusing first responder; the item contract for items that never go live.

## 2. User stories

**US-1.** As a contributor building a card, I make one canvas item live, grow it, and return it to its image.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-1.1 | Item `a` (content 100×80); set `live = GraphCanvasLive(id: "a", content: v)` | `v` is a subview of `a`'s view at (24, 24, 100, 80) and fills it as the item grows |
| AC-1.2 | Set `live` with `height: 140`, then `height: 60` | Content size 100×140 with the view's top-left unmoved; then 100×80 |
| AC-1.3 | `update` pushes `a` with a changed model while live | `a`'s view is not rebuilt and `v` keeps first responder; setting `live = nil` rebuilds it once from the latest item |
| AC-1.4 | `live = nil` with no model change, or with a model pushed A → B → A | `a`'s view has no subviews, is not rebuilt, its content size is back to 100×80 and its image repainted |
| AC-1.5 | `update` without `a` while `live.id == "a"` | `a`'s view and `v` leave the canvas; `live` is unchanged; pushing `a` again hosts `v` in the new view |
| AC-1.6 | `live` moves from `a` to `b`; `live.id` names an id with no item | `a` ends as AC-1.4 and `b` hosts its content; the unknown id hosts nothing until an item with that id is pushed |
| AC-1.7 | `GraphCanvasDocumentView.hitTest` at a point over a live input, over the live content's background, and over a non-live item, at magnification 1 and 0.5 | The input's text field; the document view; the document view |

**US-2.** As a contributor, I put a canvas input in live content and hear what the researcher pressed.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-2.1 | A focused input; typed "Farmer" | `text == "Farmer"`; `onTextChange` last heard "Farmer" |
| AC-2.2 | Return, then Escape | `onCommand(.submit)` once, text kept, still focused; then `onCommand(.cancel)` once |
| AC-2.3 | The input takes focus, then focus moves away; a disabled input is asked to take focus | `state.showsRing` true, then false; the disabled one refuses and never shows its ring |
| AC-2.4 | `GraphCanvasInputLayout(width: 200, font: f)` | `size.height == ceil(lineHeight(f) + 2 × paddingY + 2 × ringMargin)`; `text` inside `chrome`; the ring's stroke inside (0, 0, `size`) |
| AC-2.5 | An input built with accessibility label "Occupation" | Its text field's `accessibilityLabel()` is "Occupation" |

**US-3.** As a researcher in a live card, Tab and Shift-Tab cycle its inputs and never leave it.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-3.1 | Live content with inputs 1, 2, 3; input 1 focused | Tab → 2 → 3 → 1; Shift-Tab from 1 → 3 |

**US-4.** As the user, I check the canvas kit's pieces in a gallery before any card uses them.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-4.1 | Debug build, Window → Canvas Kit Gallery | The gallery opens with Appearance, Input, Focus ring and Live item sections (manual check 1) |
| AC-4.2 | Click the test item; type; Tab; Return twice; Escape | Live, typing shows, Tab cycles, each Return adds an input and the item, its hit area and its edge grow, Escape returns it to an image showing the typed lines (manual check 2) |
| AC-4.3 | Release build | No gallery command and no gallery window (manual check 4) |

## 3. Scope

| In | Covered by |
| --- | --- |
| Live-item host: `GraphCanvasLive` and `GraphCanvasItemLayer.live`, live and resize on `GraphCanvasItemView`, the document's hit test | STEP-1, STEP-2, AC-1.1 to AC-1.7 |
| Input: command, state, layout, view | STEP-3, STEP-4, AC-2.1 to AC-2.5 |
| Focus ring: layout and paint | STEP-3, AC-2.4 |
| Live content view: the closed Tab loop, background clicks to the canvas | STEP-5, AC-3.1, AC-1.7 |
| One shared key sender for hosted tests, with the two existing senders moved onto it | STEP-4 |
| Debug-only gallery window and its Window menu command | STEP-6, AC-4.1 to AC-4.3 |
| Canvas kit README; GraphCanvas README and comments; skill and rule lines | STEP-7 |

| Out | Home |
| --- | --- |
| Type-ahead picker, toggle | S19-04 |
| Any Evidence card going live, the card controller, click-off closing a card | S19-08 |
| The input's final look and its error mark | S19-08, drawn by S19-D3 |
| Paint fixes (shadows downward, live color space) | S19-08 |
| The cards' focus model, the order of a live card's stops, Tab between cards, VoiceOver groups for cards | S19-18, S19-19 |
| Hit targets derived by the layer from live sizes | [`ideas/graph-canvas-second-host.md`](../../../ideas/graph-canvas-second-host.md) "Hit targets from measured layout" |
| A live item's own accessibility children beyond AppKit's default (its subviews) | S19-19 |

## 4. Current state

| Area | Where | Today |
| --- | --- | --- |
| Item base | `macos/App/Features/GraphCanvas/GraphCanvasItemView.swift` `GraphCanvasItemView` | `contentSize` is a `let`; `frameSize(for:)` is private; `displayIgnoringOpacity` says "Item views have no subviews" |
| Item layer | `GraphCanvasItemLayer.swift` `GraphCanvasItemLayer.update(_:)`, `preview` | Rebuilds a view when `item.model.isEqual(to: models[id])` fails, dropping live controls and first responder; `preview` is the declarative shape `live` copies |
| Document | `GraphCanvasDocumentView.swift` `hitTest(_:)`, type doc, `syncToolTip` doc | `bounds.contains(point) ? self : nil`; the docs say hit-testing always returns this view |
| Item contract | `Features/GraphCanvas/README.md` "The item contract, in one place", "Pointer ownership" | "Add no subviews"; "AppKit owns all canvas mouse sequences" |
| Input look | `DesignSystem/Components/Input/PVInput.swift` `PVInputChrome` | A SwiftUI modifier; the `PVColor` and `PVRadius` tokens it uses are the ones the canvas input uses |
| Scenes | `macos/App/App/ProvenenciaApp.swift` `ProvenenciaApp.body`, `applicationShouldTerminateAfterLastWindowClosed` | One `Window` scene with `.commands`; the app quits when its last window closes |
| Debug-only code | `macos/App/Platform/PreviewFixtures.swift`; `scripts/check-patterns.py` `swift-debug-only-in-release` | A whole file under `#if DEBUG`; a reference outside `#if DEBUG` fails |
| Xcode | `macos/Provenencia.xcodeproj/project.pbxproj` "Exceptions for \"Features\" folder" | Lists `GraphCanvas/README.md` |
| Tests | `GraphCanvasItemLayerTests.swift` (private `BuildCounter`), `GraphCanvasItemViewTests.swift`, `HostedWindow.swift`, `SourcesOutlineHostedTests.swift` `press(_:_:)`, `ConclusionAnchorRestoreTests.swift` (inline `NSEvent.keyEvent`, Return) | Two private key senders |

**Precedent.** S19-02 ([#1196](https://github.com/Jake-Robins-Studios/provenencia/pull/1196)) split card parts into pure layout values (`EvidenceCardRowLayout`) the painter reads: copy that shape for `GraphCanvasInputLayout`. `GraphCanvasItemLayer.preview` is the shape for `live`. `EvidenceGraphDocumentBody` (`wirePointer()` on appear, `items.update` in `.onChange(of: cards, initial: true)`, `pointer.hitTargets`) is how the gallery's canvas host is built.

## 5. Decisions

| ID | Decision | Why | Rejected |
| --- | --- | --- | --- |
| D-1 | The live mechanism is in `Features/GraphCanvas/` (item view, item layer, hit test); the pieces on it are in `Features/GraphCanvas/Kit/` *(new)* | Only the item types can host subviews; the core must not depend on the canvas kit | All in the canvas kit |
| D-2 | Live is one declarative property, `GraphCanvasItemLayer.live: GraphCanvasLive?`, set by the host from its own state, as `preview` is; applied on set and after each `update` | The host is the one owner of the open card | `beginLive`/`endLive` and an ended callback |
| D-3 | While live, `models[id]` stays the model the view was built from and the latest pushed item is held; when live leaves the item, it is rebuilt from the held item only if `!held.model.isEqual(to: models[id])` | One change test, the existing one; the first responder survives typing | A model-changed flag — rebuilds for A → B → A |
| D-4 | A live item keeps its built width and never goes below its built height (`GraphCanvasItemView.liveContentSize(height:built:)`); leaving live without a rebuild returns it to its built size | The grid places by width; the card grows downward (feature §3) | Free resizing |
| D-5 | While live, the item still shows its painted image (repainted on each resize) under the live content; `isLive` lets a subclass leave out what the controls draw; `renderImage` stays paint-only | One paint path | A second draw path while live |
| D-6 | `hitTest` converts the point from the superview, keeps the bounds guard, and returns the live content's own `hitTest` result when non-nil; `GraphCanvasLiveContentView.hitTest` returns nil for itself, so background clicks reach the pointer | Selecting and dragging a live card stay the pointer's | Content swallowing every click |
| D-7 | The input is an `NSTextField` in a thin view that paints chrome and ring; a private subclass reports focus from `becomeFirstResponder` and `textDidEndEditing`; the view is its delegate | The field editor brings IME, undo, VoiceOver | A custom `NSTextInputClient` view |
| D-8 | The input claims only Return (`insertNewline:` → `.submit`) and Escape (`cancelOperation:` → `.cancel`); Tab follows AppKit's key view loop | The loop Full Keyboard Access follows; it reaches text fields with keyboard navigation off | A canvas kit Tab rule |
| D-9 | `GraphCanvasLiveContentView.stops` is an ordered input the host supplies (S19-18's focus model for a card); the view only closes the `nextKeyView` loop over it | One order, applied by AppKit (feature §7) | An order rule in the view |
| D-10 | The focus ring is a layout with a paint method, no view or state of its own. It strokes outside its target (`pvFocusRing` strokes inside), so it never covers text; the owner of focus decides when to paint it | A painted card and a live input draw it alike | A ring `NSView` overlay |
| D-11 | The input's look is the design system's input look (§6 macOS); S19-08 restyles it from S19-D3 | No brief gates S19-03 (map) | A card look ahead of S19-D3 |
| D-12 | The gallery is Debug-only: files wrapped in `#if DEBUG`, its scene and command added under `#if DEBUG`, strings `Text(verbatim:)` (user, 2026-12-07) | Never ships | A SwiftUI preview: no real typing |
| D-13 | Hosted-window tests send real key events when the responder chain or field editor is the behavior under test, through one shared `pressKey` (user, 2026-12-07) | The key path is what breaks | Testing only handlers |
| D-14 | The text control is `GraphCanvasInput…`, after `PVInput` | `PVField` is the label wrapper | — |

**Rules this plan bends.**

| Rule | Decision | User's answer | Step |
| --- | --- | --- | --- |
| `add-swift-test`: "Do not synthesize mouse or key events through a window" | D-13 | Real keys for the canvas kit (2026-12-07) | STEP-7 words the exception by case |
| `add-localized-string`: verbatim is for numbers, glyphs, refs, punctuation, brand | D-12 | Debug-only windows may use `Text(verbatim:)` (2026-12-07) | STEP-7 |
| `design-system-layers.mdc`, `macos-client.mdc`: controls in `DesignSystem/`, prefer SwiftUI | D-1 | Working rule "The canvas form is hand-built AppKit" (2026-12-07) | STEP-7 |

## 6. Design

### Codebase fit

| New *(this PR adds)* | Kind | Closest existing | Why not reuse or extend it |
| --- | --- | --- | --- |
| `GraphCanvasLive` *(new)* and `GraphCanvasItemLayer.live`, `liveHitView(atDocumentPoint:)` *(new)*, in `GraphCanvasItemLayer.swift` | type / func | `GraphCanvasItemLayer.preview` | Same declarative shape; the preview has no id, live is an item's own view |
| `GraphCanvasItemView` `builtContentSize`, `resizeContent(to:)`, `hostLive(_:)`, `removeLive()`, `liveContent`, `isLive`, `static liveContentFrame(contentSize:)`, `static liveContentSize(height:built:)` *(new)*; `contentSize` becomes `private(set) var`, `frameSize(for:)` internal | func | — | Extends the base every item uses |
| `Kit/GraphCanvasInput.swift`: `GraphCanvasInputCommand`, `GraphCanvasInputState`, `GraphCanvasInputLayout` *(new)* | type | `PVTextAreaTabRouting`, `PVInputChrome` | Text-area and SwiftUI specific |
| `Kit/GraphCanvasInputView.swift` `GraphCanvasInputView`, private `GraphCanvasInputTextField` *(new)* | component | `PVInput` | SwiftUI; the canvas needs AppKit and its own key path (working rule) |
| `Kit/GraphCanvasFocusRing.swift` `GraphCanvasFocusRing` *(new)* | type | `View.pvFocusRing` | SwiftUI only; same tokens |
| `Kit/GraphCanvasLiveContentView.swift` `GraphCanvasLiveContentView` *(new)* | component | — | No AppKit container closes a key view loop |
| `Kit/Gallery/GraphCanvasKitGallery.swift`, `Kit/Gallery/GraphCanvasKitGalleryCanvas.swift` *(new, `#if DEBUG`)* | file | `EvidenceGraphDocumentBody` | The gallery host copies its shape with two test items |
| `Kit/README.md` *(new)* | doc | `GraphCanvas/README.md` | One README per module (feature §8); links the core live API, does not repeat it |
| `HostedWindow.swift` `pressKey(_:keyCode:modifiers:in:)`, `typeText(_:in:)` *(new)* | helper | `SourcesOutlineHostedTests.press`, `ConclusionAnchorRestoreTests` inline sender | Third sender: extract; both move onto it |

Paths in this table are under `macos/App/Features/GraphCanvas/`, except `HostedWindow.swift` in `macos/ProvenenciaTests/`.

**Builds on.** `GraphCanvasItemLayer.preview`'s shape, `PVPainter`, `PVTextMetrics`, `hostInBorderlessWindow(nsView:size:)`.
**Deletes.** The two private key senders (moved onto `pressKey`). The comments and README lines the live path makes false are rewritten: `GraphCanvasItemView.displayIgnoringOpacity`, `GraphCanvasItem` and `GraphCanvasItemLayer` "rebuilt only when `model` changes", `GraphCanvasDocumentView` type doc and `syncToolTip`, README "Add no subviews" and "Pointer ownership".
**Next adds.** S19-04's picker and toggle: canvas kit pieces with the same split, stops of `GraphCanvasLiveContentView`, gallery sections. S19-08: the card controller derives `live` from its open row, records the grown layout it sets `live.height` from (its size by `GraphCanvasItemView.liveContentSize(height:built:)`) and republishes hit targets from it, restyles the input from S19-D3. S19-18: its focus model orders a live card's `stops` and paints `GraphCanvasFocusRing` on a focused card.

Signatures that cross files:

```swift
struct GraphCanvasLive {
    var id: String
    var content: NSView            // the host's GraphCanvasLiveContentView
    var height: CGFloat? = nil     // nil: the built height
}
// GraphCanvasItemLayer
var live: GraphCanvasLive? { didSet { applyLive(replacing: oldValue) } }
func liveHitView(atDocumentPoint point: CGPoint) -> NSView?

enum GraphCanvasInputCommand: Equatable { case submit, cancel
    init?(selector: Selector) }

struct GraphCanvasInputState: Equatable {
    var isFocused = false
    var isEnabled = true
    var showsRing: Bool { isFocused && isEnabled }
}

struct GraphCanvasInputLayout: Equatable {
    static let paddingX: CGFloat = 8, paddingY: CGFloat = 4
    static let ringMargin = PVElevation.focusRingWidth
    init(width: CGFloat, font: NSFont)
    let size: CGSize; let chrome: CGRect; let text: CGRect; let ring: GraphCanvasFocusRing
}

struct GraphCanvasFocusRing: Equatable {
    static let width = PVElevation.focusRingWidth
    init(around target: CGRect, cornerRadius: CGFloat)       // rect = target outset by width / 2; radius + width / 2
    let rect: CGRect; let cornerRadius: CGFloat
    @MainActor func paint(_ painter: PVPainter)              // PVColor.borderFocus at focusRingOpacity
}

final class GraphCanvasInputView: NSView {                   // flipped
    init(layout: GraphCanvasInputLayout, font: NSFont, text: String, placeholder: String, accessibilityLabel: String)
    var text: String { get set }
    var isEnabled: Bool { get set }
    private(set) var state: GraphCanvasInputState
    var keyView: NSView { get }                              // the text field
    var onCommand: ((GraphCanvasInputCommand) -> Void)?
    var onTextChange: ((String) -> Void)?
}

final class GraphCanvasLiveContentView: NSView {             // flipped
    var stops: [NSView] { get set }                          // nextKeyView 0 → 1 → … → last → 0
    func focus(stopAt index: Int)
}
```

**`live` rules** (STEP-2, T-3):

- Setting `live` to its current id and the same `content` object with another `height` only resizes. The same id with another `content` swaps the content.
- Leaving an item (nil, or another id): `removeLive()`; then rebuild per D-3 or `resizeContent(to: builtContentSize)`.
- Entering an item whose view exists: `hostLive(content)`, then size per D-4. No view for the id: nothing is hosted; the next `update` that builds that view hosts it.
- `update` while live: a removed live id removes its view (the content goes with it), `live` is left as the host set it; a pushed live id is held, not rebuilt.
- Setting `live` to what it already is does nothing. The layer reports no sizes: the host knows each from `liveContentSize(height:built:)`, as hosts record layouts at build time (`EvidenceCanvasCard.cardView(for:)`).

### Reach

| New path or state | Destination | Checked |
| --- | --- | --- |
| An item view with subviews | `GraphCanvasItemView.renderImage(scale:)` | Draws `paint()` only (T-2) |
| A click that is not the document's | `GraphCanvasDocumentView.hitTest` | Only over a live control; no Evidence item goes live here (T-4) |
| Content origin moves while live | `placeAll()` | Subviews move with the item (T-3) |

### Scale

None — one live item at a time; `update` adds one id comparison and a resize repaints one item. The map's 110-card graph is untouched here.

### Edges

- **Assumptions.** A changed model meant a new view (D-3, T-3); `contentSize` was fixed (T-2); `hitTest` took superview coordinates as its own (D-6, T-4 at 0.5).
- **Neighbors.** T-1 (heights around built), T-3 (A → B → A).
- **Removed inputs.** An item removed while live loses what was typed in its controls; the host still holds `live` and its content view (AC-1.5).
- **Real data.** None — no table or seed drives a rule.
- **Untrusted size.** None — no data the app did not write is read.

### Schema

None — no catalog change.

### Go core

None — Swift only.

### FFI

None —

### macOS

**The input's look (D-11).** Chrome `PVPainter.fillRound(layout.chrome, radius: PVRadius.sm, PVColor.surfaceRaised)` and `strokeRound(layout.chrome.insetBy(dx: 0.5, dy: 0.5), radius: PVRadius.sm, borderDefault or borderFocus when focused, width: 1)`; ring `layout.ring.paint` when `state.showsRing`. The text field: `isBordered`, `drawsBackground`, `isBezeled` false; `focusRingType = .none`; cell `usesSingleLineMode`, `isScrollable` true, `wraps` false, `lineBreakMode = .byClipping`; `textColor` `PVPainter.color(PVColor.textPrimary)`, or `textFaint` while disabled; `placeholderAttributedString` in `textMuted`; font from the host (gallery: `PVFont.nsBody(size: 13)`). Colors resolve again on `viewDidChangeEffectiveAppearance`. A `mouseDown` on the input's padding focuses its text field when enabled. Setting `isEnabled` false while focused calls `window?.makeFirstResponder(nil)`.

**The gallery window** (`Window` id `canvasKitGallery`, title "Canvas Kit Gallery", standard title bar, default size 900×760, content in a vertical `ScrollView`). It needs no app environment. Closing it leaves the app running while the workspace window is open (`applicationShouldTerminateAfterLastWindowClosed` stays as is). Sections, top to bottom, each under a `Text(verbatim:)` heading:

1. **Appearance**: a segmented `Picker` System / Light / Dark setting `.preferredColorScheme` (nil, `.light`, `.dark`) on the window's root view; AppKit items follow through their effective appearance.
2. **Input**: an `NSViewRepresentable` holding a file-private subclass of `GraphCanvasLiveContentView` (560×260) that paints, accessibility-hidden, a `PVFont.nsMono(size: 11)` caption in `textMuted` 16pt above each of four inputs at x 0, the first caption at y 0 and each next one an input height + 26 lower. Inputs, each labelled by its caption: "Empty" (240pt, placeholder "Placeholder"), "Filled" (240pt, "Farmer"), "Long text in 120pt" (120pt, "Occupation of the head of household"), "Disabled" (240pt, "Farmer", disabled). Stops are the first three.
3. **Focus ring**: a flipped 300×240 `NSView` painting three targets (`borderDefault` stroke) and their rings, at x 8 from y 8 with 24pt gaps: 240×30 at `PVRadius.sm`, 220×120 at radius 10, 24×24 at radius 12.
4. **Live item**: `GraphCanvasKitGalleryCanvas`, a `GraphCanvasScrollView` (`contentSize` 1000×600, `contentID` "canvasKitGallery", `accessibilityLabel` "Gallery canvas") 700×360, and under it a caption "Live: Test item" or "Live: none" read from the model.

**The live item section** (`GraphCanvasKitGalleryCanvas.swift`):

- `GraphCanvasKitGalleryModel` (`@MainActor @Observable`): `lines: [String]` (empty at start), `liveInputs: [GraphCanvasInputView]` (empty when not live), `content: GraphCanvasLiveContentView`, and `size(of id)`: the built size from `lines` for "anchor" and a test item at rest, `GraphCanvasItemView.liveContentSize(height:built:)` of the live height while live.
- Items `"test"` at grid (40, 40) and `"anchor"` at (400, 200), both 220 wide. `GraphCanvasKitGalleryItemView` paints a card: `fillRound` `surfaceRaised` radius 10, a 1pt `borderDefault` stroke, the title ("Test item" / "Anchor") in `PVFont.nsDisplay(size: 14)` at (12, 10), and, unless `isLive`, each line in `PVFont.nsBody(size: 13)` 20pt apart from y 36. Built height: `max(64, 36 + 20 × lines.count + 12)`. Model: `[title] + lines`.
- Live content: inputs 196 wide at x 12, from y 36, each `GraphCanvasInputLayout.size.height + 6` apart; `live.height` = 36 + that stack + 6. Stops are the inputs in order.
- The base layer (`GraphCanvasKitGalleryEdge`, SwiftUI `Canvas`) draws one edge between the items' grid frames (`origin` + `size(of:)`) with `GraphCanvasEdgeGeometry.segment(fromRect:toRect:)`, converted with `GraphCanvasCoordinates.documentRect(_:origin:)`, stroked `PVColor.borderDefault` at 1.5. The canvas content view reads `pointer` and `items` from `@Environment(\.graphCanvasPointer)` and `@Environment(\.graphCanvasItems)`, draws `GraphCanvasKitGalleryEdge`, pushes the items in `.onChange(of:initial:)` on the model's lines, sets `items.live` from the model, and wires the pointer on appear.
- `pointer.hitTargets`: both items' grid frames from `size(of:)`, `acceptsConnect: false`, republished when `lines` or `liveInputs.count` changes. No `onDragBegan`/`onDragEnded`: a drag moves an item until release, then it returns.
- `onSelect("test")` when not live: two empty inputs (placeholder "Line", accessibility label "Line N" for the Nth), `live` set, focus stop 0. When live, or `onSelect("anchor")`: nothing.
- An input's `.submit`: with fewer than 5 inputs, append one, raise `live.height`, focus it; at 5, nothing. `.cancel`, or `onDeselect`: `lines` = the non-empty input texts, push the items (held while live), then `live = nil` (rebuilt from the held item).

**`GraphCanvasKitGalleryCommands`**: a `Commands` struct with `@Environment(\.openWindow)` and `CommandGroup(after: .windowList)` holding a button `Text(verbatim: "Canvas Kit Gallery")` that calls `openWindow(id: "canvasKitGallery")`.

### Strings

None — the canvas kit takes labels from its host; the gallery is Debug-only (D-12).

## 7. Steps

**STEP-1 — A canvas item can host live content and grow**
Files: `GraphCanvas/GraphCanvasItemView.swift`, `macos/ProvenenciaTests/GraphCanvasItemViewTests.swift`. Skill: `add-swift-test`.
Do: the view API in Codebase fit. `builtContentSize` is the `init` size. `resizeContent(to:)` keeps the frame origin and calls `invalidatePaint()`; `hostLive(_:)` adds the content at `liveContentFrame` with `autoresizingMask = [.width, .height]` (so it follows every resize); `hostLive` and `removeLive` repaint. Rewrite the `displayIgnoringOpacity` comment: live controls are never in the image.
Check: T-1, T-2 pass.

**STEP-2 — The item layer's `live`; the document lets live controls take clicks**
Files: `GraphCanvas/GraphCanvasItemLayer.swift`, `GraphCanvas/GraphCanvasDocumentView.swift`, `GraphCanvasItemLayerTests.swift`, `macos/ProvenenciaTests/GraphCanvasLiveItemHostedTests.swift` *(new)*.
Do: `GraphCanvasLive`, `live` and the **`live` rules** in Design; `liveHitView` converts the document point into the live item view's coordinates and returns `content.hitTest` of it. `hitTest` per D-6: `let local = convert(point, from: superview)`; outside `bounds` → nil; else `items.liveHitView(atDocumentPoint: local) ?? self`. Rewrite the `GraphCanvasItem`, `GraphCanvasItemLayer`, `GraphCanvasDocumentView` and `syncToolTip` comments listed under Deletes.
Check: T-3, T-4 pass; `GraphCanvasItemLayerTests` and `GraphCanvasItemViewTests` stay green.

**STEP-3 — Input and focus ring values**
Files: `GraphCanvas/Kit/GraphCanvasInput.swift` *(new)*, `GraphCanvas/Kit/GraphCanvasFocusRing.swift` *(new)*, `macos/ProvenenciaTests/GraphCanvasInputTests.swift` *(new)*.
Do: as in Design. `chrome` is (0, 0, width, height) inset by `ringMargin`; `text` is `chrome` inset by `paddingX`, `paddingY`; `ring` is `GraphCanvasFocusRing(around: chrome, cornerRadius: PVRadius.sm)`; height = `ceil(PVTextMetrics.fontLineHeight(font) + 2 × paddingY + 2 × ringMargin)`.
Check: T-5 passes.

**STEP-4 — The input view and the shared key sender**
Files: `GraphCanvas/Kit/GraphCanvasInputView.swift` *(new)*, `macos/ProvenenciaTests/HostedWindow.swift`, `SourcesOutlineHostedTests.swift`, `ConclusionAnchorRestoreTests.swift`, `macos/ProvenenciaTests/GraphCanvasInputHostedTests.swift` *(new)*.
Do: the view per D-7 and §6 macOS: the text field at `layout.text`; `draw(_:)` builds a `PVPainter()` and paints; a focus change updates `state` and sets `needsDisplay`; `control(_:textView:doCommandBy:)` returns true only for a `GraphCanvasInputCommand`; `controlTextDidChange` calls `onTextChange`. In `HostedWindow.swift`: `pressKey(_ characters: String, keyCode: UInt16, modifiers: NSEvent.ModifierFlags = [], in window: NSWindow)` sends one `keyDown` (no `keyUp`) through `window.sendEvent` with `characters` and `charactersIgnoringModifiers` both `characters`, and does not set first responder; `typeText(_ text: String, in window: NSWindow)` sends `pressKey(String(c), keyCode: 0, in:)` per character. Keys: The test sets focus with `window.makeFirstResponder(input.keyView)` first. Return `"\r"` 36, Tab `"\t"` 48, Shift-Tab `"\u{19}"` 48 `.shift`, Escape `"\u{1b}"` 53. `SourcesOutlineHostedTests.press` keeps its first-responder line and key-code map and calls `pressKey`; `ConclusionAnchorRestoreTests` calls `pressKey("\r", keyCode: 36, in: window)`.
Check: T-6 passes; `SourcesOutlineHostedTests` and `ConclusionAnchorRestoreTests` stay green.

**STEP-5 — The live content view**
Files: `GraphCanvas/Kit/GraphCanvasLiveContentView.swift` *(new)*, `macos/ProvenenciaTests/GraphCanvasLiveContentHostedTests.swift` *(new)*.
Do: per D-6 and D-9. `hitTest` returns `super.hitTest` unless that is `self`, then nil. `focus(stopAt:)` does nothing out of range or with no window.
Check: T-7, T-8 pass.

**STEP-6 — The gallery**
Files: `GraphCanvas/Kit/Gallery/GraphCanvasKitGallery.swift` *(new)*, `GraphCanvas/Kit/Gallery/GraphCanvasKitGalleryCanvas.swift` *(new)*, `macos/App/App/ProvenenciaApp.swift`.
Do: as Design. Both files are wrapped whole in `#if DEBUG`; `ProvenenciaApp.body` adds the `Window` scene and `.commands` adds `GraphCanvasKitGalleryCommands()`, each inside `#if DEBUG`.
Check: Debug build opens the gallery from the Window menu; `xcodebuild -project macos/Provenencia.xcodeproj -scheme Provenencia -configuration Release build` succeeds; `python3 scripts/check-patterns.py` passes.

**STEP-7 — Docs, skills and rules**
Files: `GraphCanvas/Kit/README.md` *(new)*, `GraphCanvas/README.md`, `macos/Provenencia.xcodeproj/project.pbxproj`, `.agents/skills/add-ui-component/SKILL.md`, `docs/design-system-layers.md`, `.cursor/rules/design-system-layers.mdc`, `.cursor/rules/macos-client.mdc`, `.agents/skills/add-swift-test/SKILL.md`, `.agents/skills/add-localized-string/SKILL.md`.
Do:
- Canvas kit README: a type table of the canvas kit's types; the split (layout, state, thin view; a controller only at the card layer); the reuse contract (no Evidence, catalog or store types; design-system tokens and `PVPainter`; pure rules shared with `PV*` controls where they fit); D-9 and D-10 in a sentence each; testing (pure tests; hosted real-key tests through `pressKey`; a gallery section for every piece). It links the GraphCanvas README for `live`.
- `GraphCanvas/README.md`: rows for `GraphCanvasLive` and the item view's and layer's live API; "Add no subviews" becomes "Add no subviews; a live item hosts its controls through `GraphCanvasItemLayer.live`"; "Pointer ownership" says a live control takes its own clicks; a link to the canvas kit README.
- `project.pbxproj`: `GraphCanvas/Kit/README.md` in the Features exceptions.
- `add-ui-component` "Decision", after its code block, `docs/design-system-layers.md` "Folder layout", after the tree, and `.cursor/rules/design-system-layers.mdc`, a layer-table row: hand-built AppKit canvas controls go in `Features/GraphCanvas/Kit/` (content-agnostic) or the feature folder (card layer), not `DesignSystem/`.
- `.cursor/rules/macos-client.mdc`, after "Prefer SwiftUI": "except the canvas form, hand-built AppKit in `Features/GraphCanvas/Kit/`".
- `add-swift-test`: the sentence becomes "Do not synthesize mouse or key events through a window, unless the responder chain or field editor path is the behavior under test (canvas kit views, the Sources outline, page anchors); then send them with `pressKey` / `typeText` from `HostedWindow.swift` (user, 2026-12-07)."
- `add-localized-string` "Verbatim vs L10n": a row "Debug-only windows (a file wrapped whole in `#if DEBUG`) | `Text(verbatim:)` (user, 2026-12-07)".
Check: `python3 scripts/check-guidance-names.py` passes; links resolve.

**STEP-8 — Close out**
Files: `VERSION`, `core/version.go`, all three `MARKETING_VERSION` lines in `macos/Provenencia.xcodeproj/project.pbxproj`, `docs/deployment-plan/spike-19/completed.md`, `docs/deployment-plan/spike-19/deployment-plan.md` (map row), this plan (status, Landed note).
Do: bump to 0.75.4; per the Definition of done.
Check: `scripts/check-pr.sh` prints `check-pr: PASS`.

Commits: one per behavior, each subject one full imperative sentence ending in a period ("Let a canvas item host live controls and grow."). No WIP commits.

## 8. Tests

| ID | Layer | File · test | Case: input → expected | Covers |
| --- | --- | --- | --- | --- |
| T-1 | Swift | `GraphCanvasItemViewTests` `liveContentSizeKeepsWidthAndBuiltHeight` *(new)* | Built 100×80: height 140 → 100×140; 60 → 100×80; nil → 100×80 | AC-1.2, D-4 |
| T-2 | Swift | `GraphCanvasItemViewTests` `resizeKeepsTheTopLeft`, `hostLiveAddsTheContentAtTheContentFrame`, `liveControlsAreNotInTheImage` *(new)* | Frame at (10, 10), resize to 100×140 → origin (10, 10), size 148×188, paint count +1. `hostLive` → subview frame (24, 24, 100, 80), then (24, 24, 100, 140) after the resize. A file-private `DrawCounter: NSView` subview → `renderImage(scale: 1)` leaves its count at 0 | AC-1.1, D-5 |
| T-3 | Swift | `GraphCanvasItemLayerTests` `liveHostsTheContent`, `liveHeightResizes`, `liveHoldsAModelChangeUntilItLeaves`, `liveABAIsNotRebuilt`, `leavingLiveReturnsToBuiltSize`, `removingTheLiveItemDropsItsView`, `liveMovesToAnotherItem`, `liveForAnUnknownIDHostsOnPush`, `liveMovesWithTheContentOrigin` *(new)* | AC-1.1 to AC-1.6, builds counted with `BuildCounter`; `contentOrigin` moved by (50, 0) → the live view and its content move 50 | AC-1.1, AC-1.2, AC-1.3, AC-1.4, AC-1.5, AC-1.6 |
| T-4 | Swift | `GraphCanvasLiveItemHostedTests` *(new)* `hitTestReturnsALiveControl`, `aModelChangeKeepsTheInputFocused` | A `GraphCanvasDocumentView` as the document view of a `GraphCanvasNSScrollView` in a hosted window, item `a` live with an input; at magnification 1 and 0.5: hit over the input → its text field; over the background and over a non-live item → the document. Input focused, `update` with a new model → still first responder | AC-1.3, AC-1.7, D-6 |
| T-5 | Swift | `GraphCanvasInputTests` *(new)* `commandsMapReturnAndEscapeOnly`, `layoutStacksPaddingAndRing`, `ringShowsOnlyWhenFocusedAndEnabled` | `insertNewline:` → submit, `cancelOperation:` → cancel; `insertTab:`, `insertBacktab:`, `moveUp:` → nil. Width 200, `PVFont.nsBody(size: 13)` → AC-2.4. Focused × enabled → `showsRing` only for true × true | AC-2.3, AC-2.4, D-8, D-10 |
| T-6 | Swift | `GraphCanvasInputHostedTests` *(new)* `typingReachesTheInput`, `returnSubmitsAndEscapeCancels`, `focusShowsTheRing`, `aDisabledInputRefusesFocus`, `theLabelIsSpoken` | AC-2.1, AC-2.2, AC-2.3, AC-2.5 through `typeText` / `pressKey` on a `.hostedWindows` suite | AC-2.1, AC-2.2, AC-2.3, AC-2.5, D-13 |
| T-7 | Swift | `GraphCanvasLiveContentHostedTests` *(new)* `tabCyclesTheStopsAndWraps`, `shiftTabGoesBack`, `backgroundClicksPassThrough` | Three inputs, focus 0: Tab ×3 → 1, 2, 0; Shift-Tab → 2. `hitTest` on the background → nil; on an input → its text field | AC-3.1, D-6, D-9 |
| T-8 | Swift | `GraphCanvasLiveItemHostedTests` `typeThenEscapeLeavesLive` *(new)* | Live item with an input; type "abc", Escape; the test's `onCommand` sets `live = nil` → no subviews, first responder outside the item | AC-1.4, AC-2.2 |

T-4 and T-8 build their items with their own file-private `GraphCanvasItemView` subclass, as `GraphCanvasItemLayerTests.SizedView` does. Must stay green: everything `scripts/check-pr.sh` runs; most likely to break: `GraphCanvasItemLayerTests`, `GraphCanvasItemViewTests`, `EvidenceCardLayoutTests`, `SourcesOutlineHostedTests`, `ConclusionAnchorRestoreTests`.

## 9. Definition of done

```
- [ ] Every AC in §2 is true: test name or manual check line for each
- [ ] Every T-# in §8 exists and passes
- [ ] scripts/check-pr.sh prints check-pr: PASS (gofmt, go vet, go test, Xcode tests with no Swift warning, catalog and plan-doc checks)
- [ ] No Out line was implemented; no code outside §4 / §6 was refactored
- [ ] New user-facing copy is in L10n + Localizable.xcstrings; no stale strings left (none: D-12)
- [ ] Sweep: each renamed or deleted name `rg`'d by its old, qualified name across `.agents/`, `.cursor/rules/`, `docs/*.md` and `L10n.swift` with no hit left ("Add no subviews", "Hit-testing always returns this view"); `scripts/check-guidance-names.py` passes (check-pr runs it)
- [ ] Every row of **Rules this plan bends** has the user's answer, and its rule is updated (STEP-7)
- [ ] UI matches the brief inventory; no new kit primitive unless the brief marks it New (no brief: §6 macOS)
- [ ] Release build succeeds with no gallery (STEP-6)
- [ ] Version bump as the header says (VERSION, core/version.go, MARKETING_VERSION together)
- [ ] This plan: Status → Landed in #N (date); a Landed note lists every difference from the plan
- [ ] deployment-plan.md: map row status; completed.md: one short paragraph of what shipped
- [ ] Brief moved to spike-N/design/archive/ and spike-N/design/README.md updated (none: no brief)
- [ ] Domain doc updated if a rule in docs/*.md changed: design-system-layers.md (STEP-7)
- [ ] PR description: what shipped, AC evidence, deviations, manual check
```

## 10. Manual check

Debug build. Do 1 to 3 in light and dark (the gallery's Appearance control).

1. (AC-4.1) Window → Canvas Kit Gallery. The window shows Appearance, Input, Focus ring and Live item.
2. (AC-4.2) Live item: click "Test item". One input appears with the cursor in it; Tab keeps the cursor and ring there. Type "Farmer"; Return adds an input below it with the cursor in it; Tab and Shift-Tab cycle the two. Click the first and press Return: the new input goes between them and gets the cursor. The item grows downward each time, the edge to "Anchor" follows, and a click on the grown part keeps it live. Escape: the item paints "Farmer" and any other typed lines at its new height. Click it again, type, click empty canvas: it ends the same way. Pinch to 0.5× and 1.25× while live: clicks reach the inputs and the caret stays in place.
3. Input: each of the four reads as labelled; click "Empty" and see the ring outside its border; Tab cycles the three enabled inputs; the long text scrolls inside its 120pt input; "Disabled" takes no click. Focus ring: three rings sit outside their targets.
4. (AC-4.3) Release build (`xcodebuild … -configuration Release build`, then run it): the Window menu has no Canvas Kit Gallery.
5. The Evidence graph on the 110-Subject Source: arm and place, Connect, select, drag a card, hover a row; all as before.
6. VoiceOver on, gallery live item: each input reads its label.

## 11. Risks and stop conditions

| Risk | Mitigation |
| --- | --- |
| Key events sent to a never-shown borderless window do not reach the field editor | T-6 first; Stop condition |
| A SwiftUI-hosted window recalculates the key view loop and opens the closed loop | Manual check 2; Stop condition |

**Stop and report if:**

- `GraphCanvasItemLayer.update(_:)` or `GraphCanvasDocumentView.hitTest(_:)` no longer does what §4 says.
- `typeText` into an input in a `hostInBorderlessWindow(nsView:size:)` window does not change its text, or Escape arrives at `doCommandBy` as a selector other than `cancelOperation:` (D-8, D-13).
- Tab from the last stop leaves the live content in the gallery window although `stops` closed the loop (D-9): report `window.autorecalculatesKeyViewLoop` there.
- An Evidence graph test or manual check 5 changes behavior.
- A Release build fails on a gallery type (D-12), or the gallery window opens at launch (it is declared after the workspace scene).

## 12. Open questions

None.

## 13. PR

**Title:** S19-03 — Canvas kit: live-item host, field and focus ring
**Body:** objective in one sentence; what shipped against each US; AC evidence; deviations from the plan; manual check; `Plan: docs/deployment-plan/spike-19/prs/S19-03-canvas-kit-live-field.md`.
