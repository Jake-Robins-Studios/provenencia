# S19-02 — A card's layout apart from its paint

**Status:** Landed in #1196 (2026-12-07)
**Landed:** `EvidenceCardHeaderLayout.Style` also holds `blockInset` and `blockGap`: the header measures its title block at one width and gap (the bridge's 194pt and 1pt) and paints the title in a narrower slot beside the icons (142pt, 2pt), and both are kept so no card moves. The row, Add property and footer parts each hold their whole `rect`, so the painter derives no rect from a width; `EvidenceCardFooterLayout.height` is the static metric and an instance read of the same value. `hitMap` is `@MainActor` (it calls the action-id helpers), `EvidenceBridgeCard.origin(for:dragOffset:)` mirrors the subject's, and `EvidenceCardHeaderLayout.typeAndRef` is the one type-and-ref line both kinds read. AC-2.4's "== 46" did not hold: a one-line value row is 52.2pt tall (46 is the least), so `rowHeightFollowsItsValue` asserts at least 46 and that a wrapped value is taller. `citedBridgeCitationEditSitsBelowSubjectEdit` compared the citation hit's top to the edit hit's bottom, which held only for the constants fallback; the painted citation hit starts 5pt above the edit hit's bottom (they overlap in a 10pt by 5pt corner, as they did with a layout before), so it compares midY. The opening-focus test reads the model's own snapshot. Kept for pixel equality: a Subject card's description and "Connecting from" line are painted before the card's fill, as before, so they read faintly under it. STEP-7 result: 39 fixtures, 78 PNGs byte-identical and 39 target lines identical. Review round 1: a row and the Add property row store only their `rect` (height is derived) and grow through `grown(by:)`; `EvidenceCardRowLayout.init(observation:width:paddingX:orders:)` is the one row builder and `stacked`/`regions(of:)` the shared stack and hit-map loops; the bridge's `editCitationHit` (28pt, centred on the icon) is in the hit map, so every reader translates a region with `EvidenceCardLayout.hit` and `centeredHit` is gone; `.promoted` footers hold their ref, name and chevron rects; `canvasCard` takes the graph's text so a pass reads it once. The capture matched again after these (78 PNGs, 39 target lines). Version 0.75.3. Built on `1f15d4fa2`.
**Spike / slice:** Spike 19 · Slice 1 — Foundations
**Map row:** [`../deployment-plan.md`](../deployment-plan.md#pr-map)
**Brief:** — (no chrome change: a refactor; every card draws what it draws today, pixel for pixel)
**Board:** —
**Depends on:** S19-01 (landed [#1193](https://github.com/Jake-Robins-Studios/provenencia/pull/1193))
**Blocks:** S19-03, S19-08
**Branch:** `s19-02-card-layout-split`
**Version bump:** patch — a behavior-preserving rework of a shipped feature, as S19-01 ([`docs/versioning.md`](../../../versioning.md))
**Skills to load:** [`add-swift-test`](../../../../.agents/skills/add-swift-test/SKILL.md)
**Rules that bind:** `.cursor/rules/macos-client.mdc`, `.cursor/rules/swift-tests.mdc`
**Context:** [feature §8 "Existing code is in scope"](../evidence-entry-on-cards.md#8-an-appkit-component-library-for-the-canvas); [`macos/App/Features/GraphCanvas/README.md`](../../../../macos/App/Features/GraphCanvas/README.md) "Derive hit rects from measured paint"; working rules: "Refactor before building", "The canvas form is hand-built AppKit"
**Planned:** 2026-12-07 against `main` @ `d0a7cf3`
**Review:** [`S19-02-card-layout-split.review.md`](S19-02-card-layout-split.review.md) — Fits with changes / Ready with changes, 2 rounds, every finding fixed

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

Evidence graph cards look and behave exactly as today, but every part of a card (header, row, Add property row, footer) is a pure layout value computed from its content and width, and each card kind's layout stacks those parts. The painter only reads them. Today the view measures by running its paint code with no painter, and constants estimate the same frames before a card is built ([feature §8](../evidence-entry-on-cards.md#8-an-appkit-component-library-for-the-canvas)).

**Why now.** S19-03's live-item host and S19-08's live row place controls at a row's frames and re-stack a card whose row grows; they need part layouts they can rebuild without a view.

**What stays.** Every pixel of every card in every state, light and dark; every hit target's id and frame; every accessibility label, action and identifier; `EvidenceCardLayoutStore` and how hit targets are published; card widths and grid placement (`EvidenceGraphPlacement`).

## 2. User stories

**US-1.** As a researcher, the graph's cards look and respond as before.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-1.1 | The STEP-1 fixture set (every card × state × appearance) rendered at the planning base and after STEP-6 | Every PNG is byte-identical |
| AC-1.2 | The same fixtures' `actionTargets` (id and frame, at the card's origin, `canCite` as the fixture) before and after | Identical |
| AC-1.3 | Hover a row, Add property, Promote, the handle row, Unpromote, edit and delete on the 110-Subject Source | Each highlights and responds as before (manual check) |

**US-2.** As a contributor, I get a card's and a part's frames from content without building a view.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-2.1 | `EvidenceSubjectCardLayout` for a cited card with 3 rows | Row origins: each = previous origin + previous height + 1; Add origin = last row's end + 1; `footer.origin.y + 36 == size.height` |
| AC-2.2 | An uncited card with description "Son, age 14, line 13" | `description` set, `rows` empty, Add is quiet with height 26, `footerRule` is a 1pt band ending at the footer's origin |
| AC-2.3 | The same card with `connectingFrom: true` | `description` nil; `connectingLine` one mono-11 line high; `size.height` changes by that line minus the description's height |
| AC-2.4 | `EvidenceCardRowLayout` for the `wrappedValues` fixture's value vs "Value 0" | Height > 46 vs == 46; the value slot's local `minY` is 22 in both |
| AC-2.5 | `restacked(rows:add:)` with one row 20pt taller, then with the Add row 20pt taller | Every part below moves down 20; `size.height` grows 20. With unchanged parts → equal to the original layout |
| AC-2.6 | `EvidenceBridgeCardLayout` for a cited bridge with 2 extra rows | 2 rows under the body; `editCitationIcon` 12×12 in the trailing column; `size.height` = Add's end |
| AC-2.7 | `rg PVTextMetrics macos/App/Features/EvidenceGraph/EvidenceCardView.swift` | No hit |

## 3. Scope

| In | Covered by |
| --- | --- |
| Part layouts: header (with its icon hits), row, Add property row, footer; card fonts | STEP-2, AC-2.4 |
| `EvidenceSubjectCardLayout` and `EvidenceBridgeCardLayout` stack the parts | STEP-3, STEP-4, AC-2.1 to AC-2.3, AC-2.5, AC-2.6 |
| One card-to-layout entry point, `EvidenceCardShape`, and one card builder | STEP-5, STEP-6 |
| `EvidenceCardView` paints from the layout | STEP-5, AC-1.1, AC-2.7 |
| Frames and hits read the recorded layout; the constant fallback and `EvidenceCardHeaderActionHits` go | STEP-6, AC-1.2 |
| Shared test builders in `EvidenceGraphFixtures.swift` | STEP-1 |
| Pixel and hit equality, checked once | STEP-1, STEP-7 |

| Out | Home |
| --- | --- |
| Shadows falling downward; cached images in the live views' color space | S19-08 |
| Live subviews in a card; edges following a growing height | S19-03 |
| Item-owned layouts replacing the store, the hit refresh token and string action ids | [`docs/ideas/graph-canvas-second-host.md`](../../../ideas/graph-canvas-second-host.md) "Hit targets from measured layout" |
| Bridge cards painting extra rows with default name orders (`cards` passes no `nameOrders` for bridges) | [`docs/ideas/evidence-graph-followups.md`](../../../ideas/evidence-graph-followups.md), new section (STEP-8) |
| Any change to how a card looks | S19-08 and later, through S19-D3 |

## 4. Current state

| Area | Where | Today |
| --- | --- | --- |
| Measure and paint | `macos/App/Features/EvidenceGraph/EvidenceCardView.swift` `EvidenceCardView.measure(_:painter:)`, `subject(_:card:painter:)`, `bridge(_:card:painter:)` | One function per kind measures and paints; `init` runs it with `painter: nil` for `layout`, `paint()` runs it again with a painter |
| Part painters | same file: `paintHeader`, `paintRows`, `paintAdd`, `paintFooter`, `recordFooter`, `paintSubjectShell` | Take `PVPainter?` and measure text (`PVTextMetrics`) inline |
| Measurement helpers | same file, `private extension`: `subjectValueWidth`, `bridgeValueWidth`, `bridgeBodyWidth`, `addPropertyRowHeight`, `titleBlockHeight`, `bridgeTitleBlock`, `likenessTile`, `likenessRelPath`, `negatedTag`, `negatedTagFont`, `valueInset`, `valueFont`, `propertyRowHeight`, `typeLine`, `typeRef` | Move to the part and card layouts |
| Hit map | `macos/App/Features/EvidenceGraph/EvidenceCardLayout.swift` `EvidenceCardLayout` (size, `regions`, `band`, `centeredHit`, `regionIDs(withPrefix:)`), `EvidenceCardLayoutStore` | Stays as the hit map; `regionIDs(withPrefix:)` has no caller |
| Subject metrics and fallback | `macos/App/Features/EvidenceGraph/EvidenceSubjectCard.swift` `EvidenceSubjectCard` metrics (`shellPaddingX` … `unpromoteSlotWidth`, `edgeLayoutHeight`), `promotedFooterParts`, `edgeFrame`, `actionTargets` (two branches), `measuredActionTargets`, `footerFrame`, `uncitedFooterBlockHeight`, `contentHeight(for:)`, `stackOriginY`; `EvidenceCardHeaderActionHits` | With no layout, frames come from constants that do not match the paint; header hits re-derive the painted icon positions |
| Bridge metrics and fallback | `macos/App/Features/EvidenceGraph/EvidenceBridgeCard.swift` metrics, `headerActionHitHeight`, `bodyActionHitHeight`, `contentFrame`, `contentHeight(for:in:)`, `bodyTextHeight`, `bodyTextWidth`, `actionTargets` (two branches), `citationHitFrame` | Same two-path shape; the bridge body font is written here and in the view; reads subject metrics |
| Card value and builder | `macos/App/Features/EvidenceGraph/EvidenceCanvasCard.swift` `EvidenceCanvasCard`, `EvidenceCanvasCardContent.cardView(for:)`; `EvidenceGraphDocument.swift` `cards` | `cards` builds every card from the model's text, the session's name format and project folder; `cardView` records `view.layout` |
| Callers without a layout | `EvidenceGraphModel.swift` `takeOpeningSubject()`; `EvidenceGraphEdgeLayer.swift` `primaryFrame`, `bridgeFrame`, `EvidenceGraphConnectRubberBand`; `EvidenceGraphDocument.swift` `publishHitTargets()` | Pass an optional layout and fall back to the constants |
| View build timing | `macos/App/Features/GraphCanvas/GraphCanvasItemLayer.swift` `update(_:)` | Builds changed views synchronously, so `cardView` records each layout during `pushItems`; `.onChange(of: cardLayouts.layouts)` republishes hits |
| Tests | `macos/ProvenenciaTests/EvidenceCardLayoutTests.swift`, `GraphCanvasEdgeGeometryTests.swift`, `EvidenceSubjectCardFooterTests.swift`, `EvidenceGraphModelTests.swift` (`openingFocus` test near line 500; `actionTargets` without a layout near line 2476), `EvidenceGraphFixtures.swift` | Pixel tests stay; others read the fallback and moved names; builders are copied privately in each suite |

**Precedent.** `macos/App/Features/Conclusions/PersonFamilyLayout.swift` `PersonFamilyLayout`: a pure function of content, parts in coordinates "relative to its group", offset when stacked, tested without a view. Copy that shape; not its SwiftUI host.

## 5. Decisions

| ID | Decision | Why | Rejected |
| --- | --- | --- | --- |
| D-1 | Each part layout is built from content and width alone, in part-local coordinates, with a `height`. Card layouts hold `EvidenceCardPlaced<Part>` (origin + part). One private `stack` step per kind turns measured parts into origins, `stackFill`, `footerRule` and `size`; `init` and `restacked(rows:add:)` both call it | S19-08 grows the Add row, S19-10 swaps a row, S19-15 grows a bridge: one stacking rule each kind; matches §8 and the precedent | One running `y` in card coordinates — a taller row means recomputing the card |
| D-2 | `EvidenceCardLayout` stays as the hit map; each card layout produces it as `hitMap`, now with `edit` and `delete` regions (the 28pt hit rects) | Store, edges and pointer read it unchanged | Store typed layouts — widens the PR into every hit and edge caller |
| D-3 | Layout inputs are content: the placed card, `connectingFrom`, name orders, width, and the bridge summary. Hover, press, selection, drag, `canCite`, project folder and cardinality are paint inputs | A live card and its image share one layout | Pass `EvidenceCanvasCard.State` |
| D-4 | The layout carries every string it measured; the painter calls no `PVTextMetrics`, advances no `y`, and derives a rect only from a layout rect plus a fixed inset (mark, badge, chevron, bracket) | Paint and layout cannot disagree (AC-2.7) | — |
| D-5 | The bridge layout always holds `editCitationIcon`; the painter draws it and `actionTargets` expose it only when `canCite` | Follows D-3 | Keep `canCite` as a layout input |
| D-6 | `EvidenceCardShape(card:)` is the one way from an `EvidenceCanvasCard` to a layout. `EvidenceGraphModel.canvasCard(_:state:snapshot:cardinalityByKey:)` *(new)* is the one card builder (signature in Codebase fit): `cards` passes its snapshot and the fields' cardinality; `takeOpeningSubject` passes `.resting`, its snapshot and `[:]` | One input path; the opening focus uses the painted frame | A fallback with its own default inputs |
| D-7 | `edgeFrame`, `contentFrame` and `actionTargets` take a required `EvidenceCardLayout`. A caller without a recorded one skips the card: `publishHitTargets` publishes no target for it, the edge layer draws no segment touching it, the rubber band draws nothing | Layouts are recorded synchronously in `pushItems` and hits republish on record (§4) | Keep an estimate — a second geometry |
| D-8 | Shared stack metrics live on the shared parts: the hairline and row minimum on `EvidenceCardRowLayout`, the quiet and in-stack Add heights on `EvidenceCardAddRowLayout`; kind-only metrics on the kind layout. The bridge layout reads no subject type | One constant per value | — |
| D-9 | `EvidenceCardFonts` *(new)* holds the card's own fonts; the negated tag reads `PVMicroCaps.nsFont` *(new)* | One home per font; the micro-caps style reaches the canvas | Copy the micro-caps font into the card |
| D-10 | Pixel and hit equality are checked once by an uncommitted capture test, result in the PR body | One-time equivalence; no lasting test pins fixed output (user preference, 2026-12-02) | A committed golden-image suite |
| D-11 | Layout structs are plain `Equatable, Sendable` values with `@MainActor` inits, as `EvidenceCardText` | They call `L10n` and main-actor formatters | — |
| D-12 | Widths and `approximateHalfHeight` stay on the card enums; kind layouts take `width` defaulting to them | `macos/App/Features/Catalog/Connect/EvidenceGraphPlacement.swift` reads them | — |

**Rules this plan bends.** None.

## 6. Design

### Codebase fit

| New *(this PR adds)* | Kind | Closest existing | Why not reuse or extend it |
| --- | --- | --- | --- |
| `macos/App/Features/EvidenceGraph/EvidenceCardPartLayouts.swift` *(new)*: `EvidenceCardTextSlot`, `EvidenceCardPlaced<Part>`, `EvidenceCardHeaderLayout`, `EvidenceCardRowLayout`, `EvidenceCardAddRowLayout`, `EvidenceCardFooterLayout`, `EvidenceCardFonts` | types | `EvidenceSubjectCard.promotedFooterParts`, `EvidenceCardHeaderActionHits`, `EvidenceCardView.valueFont` | They become these parts; none is a layout of its own today |
| `macos/App/Features/EvidenceGraph/EvidenceSubjectCardLayout.swift` *(new)* `EvidenceSubjectCardLayout` | type | `EvidenceCardLayout` | That is the hit map (id → rect); the painter needs typed parts (D-2) |
| `macos/App/Features/EvidenceGraph/EvidenceBridgeCardLayout.swift` *(new)* `EvidenceBridgeCardLayout` | type | same | same |
| `EvidenceCardShape` *(new)*, in `EvidenceCardLayout.swift` | enum | `EvidenceCardView.measure` dispatch | `.subject(EvidenceSubjectCardLayout)`, `.bridge(EvidenceBridgeCardLayout)`; `@MainActor init(card:)`; `hitMap` |
| `EvidenceGraphModel.canvasCard(_ placed: EvidenceCanvasCard.Placed, state: EvidenceCanvasCard.State, snapshot: EvidenceGraphSnapshot, cardinalityByKey: [String: PropertyCardinality]) -> EvidenceCanvasCard` *(new)*, in `EvidenceGraphModel.swift` | func | `EvidenceGraphDocument.cards` (private) | The body `cards` has today: text from `displayText[subject:]` / `[bridge:in: snapshot]`, `projectDir` from the session, `nameOrders: session.nameFormat` for subjects only (bridges keep the default, as today) |
| `PVMicroCaps.nsFont` *(new)*, `macos/App/DesignSystem/Tokens/PVTypography.swift` | static | `PVMicroCaps.font` | AppKit twin |
| In `macos/ProvenenciaTests/EvidenceGraphFixtures.swift` *(new helpers)*: `observation(_ i: Int, value: String = "Value") -> CatalogObservation`; `placedSubject(rows: Int = 0, label: String = "James Robins", description: String = "", value: String = "Value", promoted: Bool = false, handleName: String? = nil, kind: EvidencePrimaryKind = .person)`; `placedBridge(extraRows: Int = 2, cited: Bool = true)` (the bridge of `bridgeTargetsFollowThePaint`); `restingHitMap(_: EvidenceGraphPlacedSubject)` and `restingHitMap(_: EvidenceGraphPlacedBridge, in: EvidenceGraphSnapshot)`, each `EvidenceCardShape(card:).hitMap` of the resting card with default orders | test helpers | private `placed`/`observation` in `EvidenceCardLayoutTests`, `EvidenceSubjectCardFooterTests`, `GraphCanvasEdgeGeometryTests` | Third and later copies; the suites STEP-6 touches move onto them |
| `macos/ProvenenciaTests/EvidenceCardPartLayoutTests.swift`, `EvidenceSubjectCardLayoutTests.swift`, `EvidenceBridgeCardLayoutTests.swift` *(new)* | tests | `EvidenceCardLayoutTests` | Needs a view |

Sketch (names binding; private helpers follow D-4):

```swift
struct EvidenceCardTextSlot: Equatable, Sendable { var text: String; var rect: CGRect }
struct EvidenceCardPlaced<Part: Equatable & Sendable>: Equatable, Sendable {
    var origin: CGPoint; var part: Part   // part-local rects + origin = card-local
}
struct EvidenceCardRowLayout: Equatable, Sendable {   // minHeight 46, hairline 1, likenessTile 32
    enum Value: Equatable, Sendable { case text(EvidenceCardTextSlot), likeness(relPath: String, rect: CGRect) }
    @MainActor init(observation: CatalogObservation, width: CGFloat, leading: CGFloat,
                    trailing: CGFloat, valueWidth: CGFloat, orders: NameFormatOrders)
    var observationID: String; var height: CGFloat; var label: EvidenceCardTextSlot
    var negatedTag: EvidenceCardTextSlot?; var isNegated: Bool; var value: Value; var pencil: CGRect
}
struct EvidenceCardAddRowLayout: Equatable, Sendable {   // quietHeight 26; in-stack = add line + 20
    @MainActor init(quiet: Bool, width: CGFloat, paddingX: CGFloat)
    var height: CGFloat; var isQuiet: Bool; var icon: CGRect; var label: CGRect
}
struct EvidenceCardHeaderLayout: Equatable, Sendable {
    struct Style: Equatable, Sendable { var chipSize, markSize, titleSize, typeSize, typeKern: CGFloat }
    // .subject, .bridgeCited, .bridgeUncited — today's literals
    @MainActor init(title: String?, typeLine: String, style: Style, width: CGFloat, paddingX: CGFloat, minHeight: CGFloat)
    var height: CGFloat; var chip: CGRect; var mark: CGRect; var badge: CGRect?
    var title: EvidenceCardTextSlot?; var typeLine: EvidenceCardTextSlot
    var editIcon: CGRect; var deleteIcon: CGRect; var editHit: CGRect; var deleteHit: CGRect
    // iconSize 12, iconSpacing 6, hitSize 28: a hit is 28 wide centred on its icon's midX, top at the header's minY, 28 high
}
struct EvidenceCardFooterLayout: Equatable, Sendable {   // height 36, unpromoteSlotWidth 36
    enum Content: Equatable, Sendable {
        case promote(icon: CGRect, label: CGRect)
        case promoted(handle: CGRect, hairline: CGRect, slot: CGRect)
    }
    @MainActor init(promoted: Bool, width: CGFloat, paddingX: CGFloat)
    var height: CGFloat; var content: Content
}
struct EvidenceSubjectCardLayout: Equatable, Sendable {
    @MainActor init(placed: EvidenceGraphPlacedSubject, connectingFrom: Bool, orders: NameFormatOrders,
                    width: CGFloat = EvidenceSubjectCard.width)
    var size: CGSize; var header: EvidenceCardPlaced<EvidenceCardHeaderLayout>
    var description: EvidenceCardTextSlot?; var connectingLine: CGRect?
    var rows: [EvidenceCardPlaced<EvidenceCardRowLayout>]; var stackFill: CGRect?
    var add: EvidenceCardPlaced<EvidenceCardAddRowLayout>; var footerRule: CGRect?
    var footer: EvidenceCardPlaced<EvidenceCardFooterLayout>
    func restacked(rows: [EvidenceCardRowLayout], add: EvidenceCardAddRowLayout) -> EvidenceSubjectCardLayout
    var hitMap: EvidenceCardLayout { get }
}
struct EvidenceBridgeCardLayout: Equatable, Sendable {
    @MainActor init(placed: EvidenceGraphPlacedBridge, summary: String, orders: NameFormatOrders,
                    width: CGFloat = EvidenceBridgeCard.width)
    var size: CGSize; var header: EvidenceCardPlaced<EvidenceCardHeaderLayout>
    var body: EvidenceCardTextSlot; var editCitationIcon: CGRect
    var rows: [EvidenceCardPlaced<EvidenceCardRowLayout>]; var stackFill: CGRect?
    var add: EvidenceCardPlaced<EvidenceCardAddRowLayout>
    func restacked(rows: [EvidenceCardRowLayout], add: EvidenceCardAddRowLayout) -> EvidenceBridgeCardLayout
    var hitMap: EvidenceCardLayout { get }
}
```

`EvidenceCardFonts` members: `title(size:)`, `typeLine(size:)`, `description`, `connecting`, `rowLabel`, `value(negated:)`, `add`, `bridgeBody(cited:)`, `promote`, `footerRef`, `footerName(italic:)`. Every init does today's arithmetic in today's order, each part's origin is today's `y` for that part, and `stackFill` runs from the first row's `minY - 1` to the footer's origin (subject) or the Add row's origin (bridge); a part-local rect plus its origin equals today's card-local rect (`rect.minY + 22` becomes `origin.y + 22`), so rects are bit-equal.

Metric homes (all `nonisolated static let`, internal, same values):

| Today | New home |
| --- | --- |
| `EvidenceSubjectCard.shellPaddingX` 13, `shellPaddingTop` 11, `headerHeight` 28, `headerToBodyGap` 9, `uncitedFooterTopMargin` 2, `uncitedFooterRule` 1 | `EvidenceSubjectCardLayout.paddingX`, `.paddingTop`, `.headerMinHeight`, `.bodyGap`, `.uncitedFooterTopMargin`, `.uncitedFooterRule` |
| `EvidenceBridgeCard.shellPaddingX` 11, `shellPaddingTop` 9, `headerContentHeightCited` 22, `headerContentHeightUncited` 26, `headerToBodySpacing` 7 | `EvidenceBridgeCardLayout.paddingX`, `.paddingTop`, `.headerHeightCited`, `.headerHeightUncited`, `.bodyGap` |
| `EvidenceSubjectCard.propertyRowHeight` 46, `stackHairline` 1 | `EvidenceCardRowLayout.minHeight`, `.hairline` |
| `EvidenceSubjectCard.addPropertyQuietHeight` 26 | `EvidenceCardAddRowLayout.quietHeight` |
| `EvidenceSubjectCard.footerHeight` 36, `unpromoteSlotWidth` 36 | `EvidenceCardFooterLayout.height`, `.unpromoteSlotWidth` |
| `EvidenceCardHeaderActionHits.iconSize`, `iconSpacing`, `hitSize`; `EvidenceBridgeCard.headerActionHitHeight` | `EvidenceCardHeaderLayout.iconSize`, `.iconSpacing`, `.hitSize` |
| `addPropertyInStackHeight`, `edgeLayoutHeight`, `bodyActionHitHeight` | Deleted (estimate only) |

**Deletes.** `EvidenceCardView`: `measure(_:painter:)`, `subject(_:card:painter:)`, `bridge(_:card:painter:)`, `recordFooter`, every `PVPainter?` parameter, the measurement extension (moves). `EvidenceSubjectCard`: every metric except `width` and `approximateHalfHeight`, `edgeLayoutHeight`, `promotedFooterParts`, `unpromoteSlotWidth`, `contentHeight(for:)`, `stackOriginY`, `footerFrame(cardFrame:)`, `uncitedFooterBlockHeight`, the non-measured `actionTargets` branch and `measuredActionTargets` (one body remains), `EvidenceCardHeaderActionHits`. `EvidenceBridgeCard`: every metric except `width` and `approximateHalfHeight`, `headerActionHitHeight`, `bodyActionHitHeight`, `contentHeight(for:in:)`, `bodyTextHeight`, `bodyTextWidth`, `citationHitFrame`, the non-measured `actionTargets` branch. `EvidenceCardLayout.regionIDs(withPrefix:)`. The private builders in the three suites STEP-6 touches.
**Next adds.** S19-03 sizes a live card from `size`; S19-08 grows the Add row into the open row (its `height`) and calls `restacked(rows:add:)`; S19-10 swaps a saved row's `EvidenceCardRowLayout` the same way; S19-15 does both on the bridge; S19-18 draws a focus ring from a part's frame, header buttons included.

### Reach

None — no new path. The callers without a recorded layout (§4) now skip the card until it is recorded (D-7), within the same push.

### Scale

At the map's Scale (110 Subjects): a card measures once at `init` instead of on every `paint()`; nothing measures a fallback. No write, key or cache changes.

### Edges

- **Assumptions.** Hit bands never overlap and follow paint (`measuredLayoutMatchesThePaint`; `cardShadow`, `strokeCard`, `PVPainter.bracket` stay as pure paint).
- **Neighbors.** Before the first `pushItems` a card has no hits or edges (D-7); no input reaches a card before its view exists. The opening scroll centres on the painted card, a few points from today's estimate.
- **Removed inputs.** None — no input is decided, excluded or deleted.
- **Real data.** None — no table-driven rule.
- **Untrusted size.** None — text stays capped (2 value lines, 3 description and body lines).

### Schema

None — no catalog change.

### Go core

None —

### FFI

None —

### macOS

| Building block | Component | Home | Notes |
| --- | --- | --- | --- |
| Card paint | `EvidenceCardView` | `macos/App/Features/EvidenceGraph/` | `init` builds `EvidenceCardShape(card:)`, sets `layout = shape.hitMap`; `paint()` calls `paintSubject(_:card:painter:)` or `paintBridge(_:card:painter:)` with a non-optional `PVPainter`; part painters take the placed part; `likenessRelPaths` reads the rows' `.likeness` values |
| Frames and hits | `EvidenceSubjectCard`, `EvidenceBridgeCard` | same | `edgeFrame(for:dragOffset:layout:)`, `contentFrame(for:dragOffset:layout:)` (the snapshot parameter goes), `actionTargets(for:canCite:dragOffset:layout:)`; header hits read `edit` and `delete` regions with `centeredHit(_:origin:minSize: 0)` |

States and accessibility: unchanged (STEP-1 lists every painted state).

### Strings

None — no copy changes.

## 7. Steps

The tree builds after each step. STEP-2 to STEP-5 add the new metrics beside the old ones; STEP-6 deletes the old ones with the fallback and moves every reader, tests included, to the new homes. New files are picked up by the project's synchronized folders; no project edit.

**STEP-1 — Shared builders, then the baseline (uncommitted)**
Files: `macos/ProvenenciaTests/EvidenceGraphFixtures.swift`, `macos/ProvenenciaTests/S1902PixelCapture.swift` *(new)*, never committed.
Do: add `observation`, `placedSubject` and `placedBridge` by moving `EvidenceCardLayoutTests`'s `observation(_:value:)` and `placed(rows:…)` and the bridge from `bridgeTargetsFollowThePaint`; `restingHitMap` waits for STEP-5. Commit that alone. Then write the capture test: for each fixture, a PNG of `renderImage(scale: 2)` with `view.appearance` set to `.aqua` and to `.darkAqua` before rendering, and one JSON line of the card's `actionTargets` (sorted by id) at its origin, under `FileManager.default.temporaryDirectory/s1902/<phase>`, where `<phase>` is env `S1902_PHASE`; it prints the directory. Fixtures: the nine `EvidenceCardLayoutTests.cases` at `.resting`; `cited3` and `cited3+promoted`, each with one `State` field changed: `isSelected`, `isActivated`, `isConnectingFrom`, `isDragging`, `canCite: false`, `hoveredActionID` = `editProperty.o0` / `addProperty` / `delete`, `pressedActionID` = `promote` (unpromoted) or `openHandle` (promoted), `hoveredActionID: "unpromote"` (promoted); a negated row and a likeness row (as `negatedTagIsPaintedWhole` and `likenessRowIsTallEnoughForItsThumbnail` build them); two rows with `propertyKey` "k" and `cardinalityByKey: ["k": .single]`; a cited bridge with two extra rows at resting, `isSelected`, `canCite: false`, `hoveredActionID: "editCitation"`; an uncited bridge; `EvidenceCardView(ghostOf: .ghost(uncited))`. Run with `TEST_RUNNER_S1902_PHASE=before` before `xcodebuild` (xcodebuild passes `TEST_RUNNER_`-prefixed variables to the test host without the prefix).
Check: `xcodebuild test -project macos/Provenencia.xcodeproj -scheme Provenencia -destination 'platform=macOS' -only-testing:ProvenenciaTests/S1902PixelCapture` passes; light and dark PNGs differ; the JSON exists.

**STEP-2 — Fonts and part layouts**
Files: `EvidenceCardPartLayouts.swift` *(new)*, `PVTypography.swift`, `EvidenceCardView.swift`, `EvidenceCardPartLayoutTests.swift` *(new)*.
Do: add the parts, `EvidenceCardFonts` and `PVMicroCaps.nsFont`, built from today's `paintHeader`, `paintRows`, `propertyRowHeight`, `paintAdd`, `recordFooter`, `paintFooter` and `promotedFooterParts`. Point today's paint code at the fonts only.
Check: T-1, T-2 pass; `EvidenceCardLayoutTests` passes.

**STEP-3 — The subject card's layout**
Files: `EvidenceSubjectCardLayout.swift` *(new)*, `EvidenceSubjectCardLayoutTests.swift` *(new)*.
Do: stack the parts as `subject(_:card:painter:)` does, through the one `stack` step (D-1), with `stackFill`, `footerRule`, `restacked(rows:add:)` and `hitMap` (today's region ids plus `edit` and `delete`).
Check: T-3, T-4, T-5 pass.

**STEP-4 — The bridge card's layout**
Files: `EvidenceBridgeCardLayout.swift` *(new)*, `EvidenceBridgeCardLayoutTests.swift` *(new)*.
Do: as STEP-3 from `bridge(_:card:painter:)` and `bridgeTitleBlock`, with D-5.
Check: T-6 passes.

**STEP-5 — The painter reads the layout**
Files: `EvidenceCardLayout.swift`, `EvidenceCardView.swift`, `EvidenceSubjectCard.swift`, `EvidenceBridgeCard.swift`, `EvidenceGraphFixtures.swift`, `EvidenceCardLayoutTests.swift`.
Do: add `EvidenceCardShape` (summary from `card.text.summary ?? ""`, orders `card.nameOrders`, connecting from `card.state.isConnectingFrom`) and `restingHitMap`. Rewrite the painters per D-4 and delete the view's part of Deletes. `EvidenceSubjectCard` and `EvidenceBridgeCard` are untouched in this step.
Check: T-9 (AC-2.7); `EvidenceCardLayoutTests` passes unchanged.

**STEP-6 — One builder; frames and hits read the recorded layout**
Files: `EvidenceGraphModel.swift`, `EvidenceGraphDocument.swift`, `EvidenceGraphEdgeLayer.swift`, `EvidenceSubjectCard.swift`, `EvidenceBridgeCard.swift`, `EvidenceCardLayout.swift`, and the tests in §4.
Do: D-6, D-7; the rest of Deletes. `cards` calls `model.canvasCard`. Extract `EvidenceGraphEdgeLayer.primaryFrame(_:offset:layouts:) -> CGRect?` and `bridgeFrame(_:offset:layouts:) -> CGRect?` as `static` (grid space; the instance keeps the document-origin translation); the body's loop `continue`s when any of the three is nil. Extract `EvidenceGraphDocumentBody.hitTargets(subjects:bridges:layouts:canCite:) -> [GraphCanvasHitTarget]` as `static`, skipping a card with no layout; `publishHitTargets` assigns it. `EvidenceGraphConnectRubberBand` returns from its `Canvas` closure when `layout` is nil. Every test call of `edgeFrame`, `contentFrame` or `actionTargets` without a layout (or with `layout: nil`) passes `restingHitMap(…)`, including `EvidenceGraphModelTests` near line 2476 and `EvidenceSubjectCardFooterTests`. Tests that read a deleted name assert the same fact through the layout (`contentHeight(for:)` → `restingHitMap(placed).size.height`; `edgeLayoutHeight` → an uncited subject's layout height; `EvidenceCardHeaderActionHits` → the header layout's `editHit`/`deleteHit`); the `openingFocus` test expects the frame of `model.canvasCard(…)`'s layout. Those suites use the shared builders. Add T-7, T-8.
Check: `rg "contentHeight\(for|edgeLayoutHeight|addPropertyInStackHeight|uncitedFooterBlockHeight|bodyTextHeight|citationHitFrame|stackOriginY|promotedFooterParts|EvidenceCardHeaderActionHits|headerActionHitHeight|bodyActionHitHeight|regionIDs\(withPrefix" macos` prints nothing; the full Swift suite passes.

**STEP-7 — Prove equality, then drop the capture**
Files: `S1902PixelCapture.swift` (deleted).
Do: point the capture's JSON at the new `actionTargets` signature, run it with `TEST_RUNNER_S1902_PHASE=after`, `cmp` every PNG, `diff` the JSON, delete the file.
Check: all equal (AC-1.1, AC-1.2); `git status` shows no capture file; the PR body gives the counts.

**STEP-8 — Docs**
Files: `macos/App/Features/GraphCanvas/README.md` ("Derive hit rects from measured paint": parts are pure layouts, the painter reads them, no constants fallback); `docs/ideas/graph-canvas-second-host.md` "Hit targets from measured layout" (drop the constants fallback); `docs/ideas/evidence-graph-followups.md` (new section: bridge rows paint with default name orders); `docs/deployment-plan/spike-19/evidence-entry-on-cards.md` §8 bullets "Layout and paint are one function" and "Geometry is spread across constants" say what S19-02 did; doc comments of `EvidenceCardLayout` (the hit map the layouts produce), `EvidenceCardLayoutStore`, `EvidenceCanvasCardContent.cardView`, `edgeFrame`, `contentFrame`; this plan; `docs/deployment-plan/spike-19/deployment-plan.md` map row; `docs/deployment-plan/spike-19/completed.md`.
Check: `python3 scripts/check-plan-docs.py docs/deployment-plan/spike-19/prs/S19-02-card-layout-split.md` passes; links resolve.

Commits: one per behavior, each subject a full imperative sentence ending in a period.

## 8. Tests

| ID | Layer | File · test | Case: input → expected | Covers |
| --- | --- | --- | --- | --- |
| T-1 | Swift | `EvidenceCardPartLayoutTests.swift` `rowHeightFollowsItsValue` *(new)* | AC-2.4; negated row → `negatedTag` set, value slot moved right; likeness → height ≥ 60 | AC-2.4 |
| T-2 | Swift | same `headerHitsCentreOnIcons` *(new)*, `footerPartsSplitHandleAndSlot` *(new)* | `editHit`/`deleteHit` 28 wide centred on each icon's `midX`, top at the header's `minY`, 28 high (today's rule, both kinds); promoted footer slot 36×36 at the trailing edge | D-2, D-8 |
| T-3 | Swift | `EvidenceSubjectCardLayoutTests.swift` `citedRowsStackOnHairlines` *(new)*, `promotingKeepsTheHeight` *(new)* | AC-2.1; promoted vs not → same height | AC-2.1 |
| T-4 | Swift | same `uncitedCardHasQuietAddAndRule` *(new)*, `connectingLineReplacesDescription` *(new)* | AC-2.2; AC-2.3 | AC-2.2, AC-2.3, D-3 |
| T-5 | Swift | same `restackingMovesThePartsBelow` *(new)*, `restackingUnchangedPartsIsIdentity` *(new)* | AC-2.5 | AC-2.5, D-1 |
| T-6 | Swift | `EvidenceBridgeCardLayoutTests.swift` `citedBridgeRowsAndCitationIcon` *(new)* | AC-2.6; uncited → Add quiet 26, height = Add end + 9; `restacked(rows:add:)` as T-5 | AC-2.6, D-5 |
| T-7 | Swift | `EvidenceGraphModelTests.swift` (opening focus test) | Opening Subject `s2` → focus = centre of its `canvasCard` layout's frame | D-6 |
| T-8 | Swift | `GraphCanvasEdgeGeometryTests.swift` `cardWithoutLayoutHasNoTargetsOrEdges` *(new)* | `EvidenceGraphEdgeLayer.primaryFrame` with empty `layouts` → nil; `EvidenceGraphDocumentBody.hitTargets` with empty `layouts` → [] | D-7 |
| T-9 | Shell | `rg PVTextMetrics macos/App/Features/EvidenceGraph/EvidenceCardView.swift` | → no output | AC-2.7, D-4 |
| — | Swift | `EvidenceCardLayoutTests` (all) | Unchanged facts: layout height = drawn pixels; hit bands on the paint | AC-1.1 |
| — | One-off | STEP-1 / STEP-7 capture, uncommitted | before vs after → byte-identical PNGs and targets | AC-1.1, AC-1.2, D-10 |

`bridgeOmitsCitationEditWhenCannotCite` in `GraphCanvasEdgeGeometryTests` pins D-5's filter. Must stay green: everything `scripts/check-pr.sh` runs. Most likely to break: `EvidenceCardLayoutTests`, `GraphCanvasEdgeGeometryTests`, `EvidenceSubjectCardFooterTests`, `EvidenceGraphModelTests`.

## 9. Definition of done

```
- [ ] Every AC in §2 is true: test name or manual check line for each
- [ ] Every T-# in §8 exists and passes
- [ ] scripts/check-pr.sh prints check-pr: PASS (gofmt, go vet, go test, Xcode tests with no Swift warning, catalog and plan-doc checks)
- [ ] No Out line was implemented; no code outside §4 / §6 was refactored
- [ ] New user-facing copy is in L10n + Localizable.xcstrings; no stale strings left (none expected)
- [ ] Sweep: each deleted or moved name `rg`'d by its old, qualified name (`EvidenceSubjectCard.contentHeight`, `EvidenceSubjectCard.propertyRowHeight`, `EvidenceCardHeaderActionHits`, `EvidenceBridgeCard.headerToBodySpacing`, and the rest of Deletes) across `.agents/`, `.cursor/rules/`, `docs/*.md` and `L10n.swift` with no hit left; `scripts/check-guidance-names.py` passes
- [ ] The capture file is not in the diff; the PR body has its counts and result
- [ ] Version bump: next patch (VERSION, core/version.go, MARKETING_VERSION together)
- [ ] This plan: Status → Landed in #N (date); a Landed note lists every difference from the plan
- [ ] docs/deployment-plan/spike-19/deployment-plan.md map row status; docs/deployment-plan/spike-19/completed.md one short paragraph
- [ ] STEP-8 docs and doc comments updated
- [ ] PR description: what shipped, AC evidence, deviations, manual check
```

## 10. Manual check

1. Screenshot the dogfood Source's graph (110 Subjects) on `main` and on the branch, same camera, light and dark: they match.
2. AC-1.3: hover a row, Add property, Promote, a promoted card's handle, Unpromote, edit and delete: each highlights as before. Click a row: the composer opens on it.
3. Arm Connect on a card with a description: the "Connecting from" line replaces it and the rubber band leaves the card's edge. Drag a card: edges follow.
4. Open the graph from a Person page's evidence link naming a Subject: it scrolls to the card.

## 11. Risks and stop conditions

| Risk | Mitigation |
| --- | --- |
| Part-local arithmetic shifts a rect by a fraction | STEP-7 catches it |

**Stop and report if:**

- A STEP-7 PNG or target differs and the cause is not an arithmetic order you can restore.
- A part needs a paint input beyond D-3 (hover, selection, `canCite`, cardinality) to get a frame right.
- A card's hits or edges are missing after `pushItems` (the layer did not build its view synchronously, §4).
- `EvidenceGraphPlacement` or a file outside §4 and §6 must change.

## 12. Open questions

None.

## 13. PR

**Title:** S19-02 — A card's layout apart from its paint
**Body:** objective in one sentence; what shipped against US-1 and US-2; AC evidence with the STEP-7 counts; deviations from the plan; manual check; `Plan: docs/deployment-plan/spike-19/prs/S19-02-card-layout-split.md`.
