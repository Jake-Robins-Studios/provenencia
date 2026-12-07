# S19-02 — A card's layout apart from its paint

**Status:** Draft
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

Evidence graph cards look and behave exactly as today, but each card kind's geometry is one pure value computed from its content and width, and the painter only reads it. Today `EvidenceCardView` measures a card by running its paint code with an optional painter, and a second set of constants on `EvidenceSubjectCard` and `EvidenceBridgeCard` estimates the same frames before a card is built ([feature §8](../evidence-entry-on-cards.md#8-an-appkit-component-library-for-the-canvas)).

**Why now.** S19-03's live-item host and S19-08's live row place real controls at a row's frames and follow a growing height; they need those frames without building and painting a view.

**What stays.** Every pixel of every card in every state, light and dark; every hit target's id; every accessibility label, action and identifier; the `EvidenceCardLayoutStore` and how hit targets are published; card widths and grid placement (`EvidenceGraphPlacement`).

## 2. User stories

**US-1.** As a researcher, the graph's cards look and respond as before.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-1.1 | The STEP-1 fixture set (every card × state × appearance) rendered at the planning base and after STEP-6 | Every PNG is byte-identical |
| AC-1.2 | The same fixtures' hit maps (`EvidenceCardView.layout`: size and regions) before and after | Identical, except a bridge card built with `canCite == false` now also has an `editCitation` region (D-5); its `actionTargets` still omit it |
| AC-1.3 | Hover a row, Add property, Promote, the handle row and Unpromote on the 110-Subject Source | Each highlights and responds as before (manual check) |

**US-2.** As a contributor, I get a card's frames from its content without building a view.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-2.1 | `EvidenceSubjectCardLayout(placed:connectingFrom:orders:)` for a cited card with 3 rows | `rows` are 3 bands, each `minY` = previous `maxY` + 1; `add.band.minY` = last row `maxY` + 1; `footer.band.maxY == size.height`; footer height 36 |
| AC-2.2 | An uncited card with description "Son, age 14, line 13" | `description` is set, `rows` empty, `add.isQuiet`, `add.band.height == 26`, `footerRule` is a 1pt band just above the footer |
| AC-2.3 | The same card with `connectingFrom: true` | `description` is nil; `connectingLine` is one mono-11 line high |
| AC-2.4 | A row whose value is "Agricultural labourer and part-time blacksmith of the township" | Its band is taller than 46; a one-word value's band is 46 |
| AC-2.5 | `EvidenceSubjectCard.edgeFrame(for:)` with no recorded layout | Equals `edgeFrame(for:layout:)` with the layout an `EvidenceCardView` of the resting card records |
| AC-2.6 | `EvidenceBridgeCardLayout(placed:summary:orders:)` for a cited bridge with 2 extra rows | 2 row bands under the body; `editCitationIcon` is 12×12 at the trailing column; `size.height == add.band.maxY` |
| AC-2.7 | `rg PVTextMetrics macos/App/Features/EvidenceGraph/EvidenceCardView.swift` | No hit |

## 3. Scope

| In | Covered by |
| --- | --- |
| `EvidenceSubjectCardLayout` owns the subject card's frames and metrics | STEP-3, AC-2.1 to AC-2.4 |
| `EvidenceBridgeCardLayout` owns the bridge card's frames and metrics | STEP-4, AC-2.6 |
| Shared row, header and Add property part layouts and the card fonts | STEP-2 |
| `EvidenceCardView` paints from the layout; `measure(_:painter:)` and the optional painter go | STEP-5, AC-1.1, AC-2.7 |
| `edgeFrame`, `contentFrame` and both `actionTargets` read the layout; the constant fallback goes | STEP-6, AC-1.2, AC-2.5 |
| Pixel and hit-map equality, checked once | STEP-1, STEP-7, AC-1.1, AC-1.2 |

| Out | Home |
| --- | --- |
| Shadows falling downward; cached images in the live views' color space | S19-08 |
| Live subviews in a card; edges following a growing height | S19-03 |
| Replacing `EvidenceCardLayoutStore`, the hit refresh token and string action ids with item-owned layouts | [`docs/ideas/graph-canvas-second-host.md`](../../../ideas/graph-canvas-second-host.md) "Hit targets from measured layout" |
| Header icon hits (`EvidenceCardHeaderActionHits`) from the layout | Not planned: they are fixed metrics and match the paint today |
| Any change to how a card looks | S19-08 and later, through S19-D3 |

## 4. Current state

| Area | Where | Today |
| --- | --- | --- |
| Measure and paint | `macos/App/Features/EvidenceGraph/EvidenceCardView.swift` `EvidenceCardView.measure(_:painter:)`, `subject(_:card:painter:)`, `bridge(_:card:painter:)` | One function per kind both measures and paints; `init` runs it with `painter: nil` for `layout`, `paint()` runs it again with a painter |
| Part painters | same file: `paintHeader`, `paintRows`, `paintAdd`, `paintFooter`, `recordFooter`, `paintSubjectShell`, `cardShadow`, `strokeCard`, `PVPainter.bracket` | Take `PVPainter?` and compute positions and text heights (`PVTextMetrics`) inline: title height, row label and value rects, the negated tag inset, the promote label's line |
| Text measurement | same file, `private extension`: `subjectValueWidth`, `bridgeValueWidth`, `bridgeBodyWidth`, `addPropertyRowHeight`, `titleBlockHeight`, `bridgeTitleBlock`, `likenessTile`, `likenessRelPath`, `negatedTag`, `negatedTagFont`, `valueInset`, `valueFont`, `propertyRowHeight`, `typeLine`, `typeRef` | Measurement helpers the layout needs; private to the view |
| Hit map | `macos/App/Features/EvidenceGraph/EvidenceCardLayout.swift` `EvidenceCardLayout` (size, `regions`), `EvidenceCardLayoutStore` | Right shape for hits and edges; stays. Its doc says the view measures it |
| Subject constants | `macos/App/Features/EvidenceGraph/EvidenceSubjectCard.swift` `EvidenceSubjectCard`: `shellPaddingX`, `shellPaddingTop`, `headerHeight`, `headerToBodyGap`, `propertyRowHeight`, `addPropertyInStackHeight`, `stackHairline`, `footerHeight`, `uncitedFooterTopMargin`, `uncitedFooterRule`, `addPropertyQuietHeight`, `unpromoteSlotWidth`, `promotedFooterParts(footer:)`, `edgeLayoutHeight` | Card geometry beside the measured layout |
| Subject fallback | same: `edgeFrame(for:dragOffset:layout:)`, `actionTargets(for:canCite:dragOffset:layout:)` (non-measured branch), `measuredActionTargets`, `footerFrame(cardFrame:)`, `uncitedFooterBlockHeight`, `contentHeight(for:)`, `stackOriginY(for:frame:)` | With `layout == nil` frames come from constants that do not match the paint (row 46 vs measured, Add 32 vs measured) |
| Bridge constants and fallback | `macos/App/Features/EvidenceGraph/EvidenceBridgeCard.swift` `EvidenceBridgeCard`: `shellPaddingX`, `shellPaddingTop`, `headerContentHeightCited`, `headerContentHeightUncited`, `headerToBodySpacing`, `bodyActionHitHeight`, `contentFrame(for:in:dragOffset:layout:)`, `contentHeight(for:in:)`, `bodyTextHeight(for:in:)`, `bodyTextWidth`, `actionTargets` (non-measured branch), `citationHitFrame` | Same two-path shape as the subject card; the body font is written in two files |
| Card value | `macos/App/Features/EvidenceGraph/EvidenceCanvasCard.swift` `EvidenceCanvasCard`, `EvidenceCanvasCardContent.cardView(for:)` | Unchanged: `cardView` records `view.layout` into the store |
| Callers without a layout | `EvidenceGraphModel.swift` `takeOpeningSubject()`; `EvidenceGraphEdgeLayer.swift` `primaryFrame`, `bridgeFrame`, `EvidenceGraphConnectRubberBand`; `EvidenceGraphDocument.swift` `publishHitTargets()` | Pass `cardLayouts.layout(for:)`, which is nil until the card's view is built |
| Other readers | `macos/App/Features/Catalog/Connect/EvidenceGraphPlacement.swift` | Reads `EvidenceSubjectCard.width` and `approximateHalfHeight`; unchanged |
| Tests | `macos/ProvenenciaTests/EvidenceCardLayoutTests.swift` (`measuredLayoutMatchesThePaint`, `bridgeTargetsFollowThePaint`, `likenessRowIsTallEnoughForItsThumbnail`, `negatedRowHeightCountsTheTag`, gap and ghost tests) | Compare the layout with drawn pixels; stay green |
| Tests | `macos/ProvenenciaTests/GraphCanvasEdgeGeometryTests.swift`, `EvidenceSubjectCardFooterTests.swift` | Read `contentHeight`, `edgeLayoutHeight`, `addPropertyInStackHeight` and moved metrics; rewritten in STEP-6 |

**Precedent.** `macos/App/Features/Conclusions/PersonFamilyLayout.swift` `PersonFamilyLayout`: "a pure function of the content … so the geometry is tested without a view", with nested placed-part structs. Copy its shape (one struct, nested part values, tests on the value); do not copy its SwiftUI host.

## 5. Decisions

| ID | Decision | Why | Rejected |
| --- | --- | --- | --- |
| D-1 | One layout struct per card kind, `EvidenceSubjectCardLayout` and `EvidenceBridgeCardLayout`, sharing part layouts (Codebase fit) | The map row: one layout value per card kind; the row, header and Add row are drawn the same on both | One layout for both kinds — the shells, bodies and footers differ |
| D-2 | `EvidenceCardLayout` stays as the hit map; each kind layout produces it as `hitMap` | Store, edges, rubber band and pointer read it unchanged | Store the typed layouts — widens the PR into every hit and edge caller |
| D-3 | Layout inputs are content only: the placed card, `connectingFrom`, the summary (bridge), name orders and width. Hover, press, selection, drag, `canCite`, project folder and cardinality are paint inputs | A live card and its painted image share one layout; state changes no frame except the connecting line, which replaces the description | Pass `EvidenceCanvasCard.State` — ties layout to pointer state |
| D-4 | The layout carries every string it measured (title, type line, description, row label and value, bridge body); the painter draws those strings and calls no `PVTextMetrics` and advances no `y`. It may derive a rect from a layout rect with a fixed inset (mark, badge, chevron, bracket) | Paint and layout cannot disagree; AC-2.7 checks it | Painter re-formats strings — two homes for the same text |
| D-5 | The bridge layout always holds `editCitationIcon`; the painter draws it and `actionTargets` expose it only when `canCite` | Follows D-3; `actionTargets` already filters by `canCite` | Keep `canCite` as a layout input |
| D-6 | With no recorded layout, `edgeFrame`, `contentFrame` and `actionTargets` build the kind's layout (resting, default `NameFormatOrders()`, bridge summary from `EvidenceBridgeEdgeSummary.sentence(for:in:)`) and use its `hitMap`. The constant fallback and the non-measured branches go (Deletes) | One geometry; the fallback becomes the painted frame instead of an estimate | Keep the constants — two geometries for one card, which §8 asks to end |
| D-7 | Card widths and grid placement stay on `EvidenceSubjectCard.width`, `EvidenceBridgeCard.width` and `approximateHalfHeight`; layouts take `width` with those as defaults | `EvidenceGraphPlacement` reads them; placement is not card geometry | Move width into the layouts — churns placement for nothing |
| D-8 | Metrics move to the type that uses them (Codebase fit); `EvidenceSubjectCard` and `EvidenceBridgeCard` keep action ids, origin, frames, hits and VoiceOver copy | §8: one layout type owns the geometry | — |
| D-9 | Pixel equality is checked once, by an uncommitted capture test run before and after; its result goes in the PR body | An equivalence is proven once; no lasting test pins fixed output (user preference, 2026-12-02) | A committed golden-image suite — maintenance for a one-time equivalence |
| D-10 | The layout structs are plain `Equatable, Sendable` values with `@MainActor` inits, as `EvidenceCardText` | They call `L10n` and the main-actor formatters the card types use | — |

**Rules this plan bends.** None.

## 6. Design

### Codebase fit

| New *(this PR adds)* | Kind | Closest existing | Why not reuse or extend it |
| --- | --- | --- | --- |
| `macos/App/Features/EvidenceGraph/EvidenceSubjectCardLayout.swift` *(new)* `EvidenceSubjectCardLayout` | type | `EvidenceCardLayout` | That is the hit map (id → rect); the painter needs typed parts and strings (D-2) |
| `macos/App/Features/EvidenceGraph/EvidenceBridgeCardLayout.swift` *(new)* `EvidenceBridgeCardLayout` | type | same | same |
| `macos/App/Features/EvidenceGraph/EvidenceCardPartLayouts.swift` *(new)*: `EvidenceCardHeaderLayout`, `EvidenceCardRowLayout`, `EvidenceCardAddRowLayout` | types | `EvidenceSubjectCard.promotedFooterParts(footer:)` | Shared by both kinds; the footer parts move into `EvidenceSubjectCardLayout.Footer` |
| same file: `EvidenceCardFonts` *(new)* | enum | `EvidenceCardView.valueFont`, `negatedTagFont`; the font literals in `EvidenceBridgeCard.bodyTextHeight` | One home per card font for layout and painter; today the bridge body font is written twice |
| `EvidenceCardView.Shape` *(new, private)* | enum | — | `case subject(EvidenceSubjectCardLayout)`, `case bridge(EvidenceBridgeCardLayout)`; the view's paint input |
| `ProvenenciaTests/EvidenceSubjectCardLayoutTests.swift`, `EvidenceBridgeCardLayoutTests.swift` *(new)* | tests | `EvidenceCardLayoutTests` | That suite needs a view and pixels; these test the value alone |

Sketch (fields beyond these follow D-4; keep names):

```swift
struct EvidenceSubjectCardLayout: Equatable, Sendable {
    // Moved metrics: shellPaddingX 13, shellPaddingTop 11, headerHeight 28, headerToBodyGap 9,
    // stackHairline 1, footerHeight 36, uncitedFooterTopMargin 2, uncitedFooterRule 1,
    // addPropertyQuietHeight 26, unpromoteSlotWidth 36 (nonisolated static let, same values)
    enum Footer: Equatable, Sendable {
        case promote(band: CGRect, icon: CGRect, label: CGRect)
        case promoted(band: CGRect, handle: CGRect, hairline: CGRect, slot: CGRect)
    }
    @MainActor init(placed: EvidenceGraphPlacedSubject, connectingFrom: Bool, orders: NameFormatOrders,
         width: CGFloat = EvidenceSubjectCard.width)
    var size: CGSize
    var header: EvidenceCardHeaderLayout
    var description: EvidenceCardTextSlot?
    var connectingLine: CGRect?
    var rows: [EvidenceCardRowLayout]
    var stackFill: CGRect?        // the line-colour band behind cited rows
    var add: EvidenceCardAddRowLayout
    var footerRule: CGRect?       // uncited only
    var footer: Footer
    var hitMap: EvidenceCardLayout { get }   // same ids and rects as today's regions
}

struct EvidenceBridgeCardLayout: Equatable, Sendable {
    // Moved: shellPaddingX 11, shellPaddingTop 9, headerContentHeightCited 22,
    // headerContentHeightUncited 26, headerToBodySpacing 7, uncitedAddHeight 26
    @MainActor init(placed: EvidenceGraphPlacedBridge, summary: String, orders: NameFormatOrders,
         width: CGFloat = EvidenceBridgeCard.width)
    var size: CGSize; var header: EvidenceCardHeaderLayout
    var body: EvidenceCardTextSlot; var editCitationIcon: CGRect
    var rows: [EvidenceCardRowLayout]; var stackFill: CGRect?; var add: EvidenceCardAddRowLayout
    var hitMap: EvidenceCardLayout { get }
}

struct EvidenceCardRowLayout: Equatable, Sendable {   // minHeight 46, likenessTile 32 move here
    enum Value: Equatable, Sendable { case text(String, CGRect), likeness(relPath: String, CGRect) }
    var observationID: String; var band: CGRect; var label: EvidenceCardTextSlot
    var negatedTag: CGRect?; var isNegated: Bool; var value: Value; var pencil: CGRect
}
struct EvidenceCardTextSlot: Equatable, Sendable { var text: String; var rect: CGRect }
```

`EvidenceCardHeaderLayout` holds the chip, mark, badge (subject only), title slot (nil on a cited bridge), type-line slot, and the edit and delete icon rects, plus the style values the painter needs (chip size, title and type sizes, kern); `EvidenceCardAddRowLayout` holds `band`, `isQuiet`, `icon` and `label`. Each init computes in the same order and with the same arithmetic as today's measuring code, so the rects are bit-equal.

**Builds on.** `PersonFamilyLayout` (§4 Precedent); `EvidenceCardText` for main-actor value types built once per card; `PVTextMetrics` for every measurement.
**Deletes.** In `EvidenceCardView.swift`: `measure(_:painter:)`, `subject(_:card:painter:)`, `bridge(_:card:painter:)`, `recordFooter`, every `PVPainter?` parameter, and the text-measurement extension (its helpers move to the layouts, `EvidenceCardRowLayout` and `EvidenceCardFonts`). In `EvidenceSubjectCard.swift`: the moved metrics, `promotedFooterParts`, `edgeLayoutHeight`, `addPropertyInStackHeight`, `contentHeight(for:)`, `stackOriginY`, `footerFrame(cardFrame:)`, `uncitedFooterBlockHeight`, and the non-measured branch of `actionTargets` (it becomes the measured body). In `EvidenceBridgeCard.swift`: the moved metrics, `bodyActionHitHeight`, `contentHeight(for:in:)`, `bodyTextHeight(for:in:)`, `bodyTextWidth`, `citationHitFrame`, and the non-measured branch of `actionTargets`.
**Next adds.** S19-03's live-item host sizes a live card from the same layout and grows `size`; S19-08 paints the new card from these layouts and places the live row at `rows[i].value` and `add.band`; S19-18's focus ring draws around a row's or card's frame from the layout. The idea's item-owned `GraphCanvasItemLayout` can take `hitMap` as is.

### Reach

None — no new path into existing code. The no-layout callers (§4) now get the painted frame instead of the estimate (D-6).

### Scale

At the map's Scale (110 Subjects): a card view measures once, at `init`, instead of at `init` and again on every `paint()`; a repaint for hover or appearance does no text measurement. The D-6 fallback builds a layout per card only until its view records one (the opening `publishHitTargets` and `takeOpeningSubject`): 110 text measurements once, the same work `init` already does. No write, key or cache changes.

### Edges

- **Assumptions.** Hit bands never overlap and row bands follow paint (`measuredLayoutMatchesThePaint` holds both). `regions` keys are the same set as today per fixture (AC-1.2).
- **Neighbors.** The first frame before a card's view is built: hits and edges now sit on the painted card instead of the constant estimate; the opening scroll centres on the painted card's middle, a few points from today's estimate. Tests that pinned the estimate are rewritten to the layout (STEP-6). A promoted card's footer keeps its handle and slot rects; a card going from connecting back to resting rebuilds its view and layout as today.
- **Removed inputs.** None — no input is decided, excluded or deleted.
- **Real data.** None — no table-driven rule.
- **Untrusted size.** None — rows and text are capped as today (2 value lines, 3 description and body lines).

### Schema

None — no catalog change.

### Go core

None —

### FFI

None —

### macOS

| Building block | Component | Home | Notes |
| --- | --- | --- | --- |
| Subject and bridge card paint | `EvidenceCardView` | `macos/App/Features/EvidenceGraph/` | `init` builds `Shape` from `card.placed` and records `layout = shape.hitMap`; `paint()` switches on it and calls `paintSubject` or `paintBridge` with a non-optional `PVPainter`; `likenessRelPaths` reads `rows` |
| Frames | `EvidenceSubjectCard`, `EvidenceBridgeCard` | same | `edgeFrame`, `contentFrame`, `actionTargets` per D-6; header hits keep `EvidenceCardHeaderActionHits` fed from the moved metrics |

States: every state today's painter draws (cited, uncited, promoted, connecting, selected, dragging, hovered, pressed, ghost, negated, likeness, conflict bracket). Accessibility: unchanged.

### Strings

None — no copy changes; the painter reads the same L10n keys.

## 7. Steps

**STEP-1 — Capture the baseline (uncommitted)**
Files: `macos/ProvenenciaTests/S1902PixelCapture.swift` *(new)*, never committed.
Do: before any other change, write one Swift Testing test that builds `EvidenceCardView`s for the fixture set and writes, for each, a PNG (`renderImage(scale: 2)`, with `view.appearance` set to `.aqua` then `.darkAqua`) and one JSON line of `view.layout` (size and sorted regions) under the directory in env `S1902_CAPTURE_DIR`. Fixture set: the nine `EvidenceCardLayoutTests.cases` subjects at `.resting`; `cited3` and `cited3+promoted` each at selected, activated, connecting-from, dragging, `canCite: false`, hovered row `o0`, hovered `addProperty`, hovered `delete`, pressed footer action (`promote` / `openHandle`), hovered `unpromote`; a negated row; a likeness row; two rows of one key with `cardinalityByKey["k"] = .single` (bracket); a cited bridge with two extra rows at resting, selected, `canCite: false` and hovered `editCitation`; an uncited bridge; the ghost of `uncited`. Run it with `S1902_CAPTURE_DIR=<scratch>/before`.
Check: `xcodebuild test -project macos/Provenencia.xcodeproj -scheme Provenencia -destination 'platform=macOS' -only-testing:ProvenenciaTests/S1902PixelCapture` passes; the directory holds the PNGs and the JSON.

**STEP-2 — Fonts and part layouts**
Files: `EvidenceCardPartLayouts.swift` *(new)*, `EvidenceCardView.swift`.
Do: add `EvidenceCardFonts` with every font the card measures or draws, and the three part layouts and `EvidenceCardTextSlot` (Codebase fit). Point today's paint code at `EvidenceCardFonts`; nothing else changes yet.
Check: the app builds; `EvidenceCardLayoutTests` passes.

**STEP-3 — The subject card's layout**
Files: `EvidenceSubjectCardLayout.swift` *(new)*, `EvidenceSubjectCard.swift`, `EvidenceSubjectCardLayoutTests.swift` *(new)*. Skill: `add-swift-test`.
Do: build `EvidenceSubjectCardLayout` from today's `subject(_:card:painter:)`, `recordFooter`, `titleBlockHeight`, `propertyRowHeight` and the header and footer paint offsets, in the same order. Move the subject metrics and `promotedFooterParts` into it (D-8). `hitMap` records the same ids as today.
Check: T-1 to T-4 pass.

**STEP-4 — The bridge card's layout**
Files: `EvidenceBridgeCardLayout.swift` *(new)*, `EvidenceBridgeCard.swift`, `EvidenceBridgeCardLayoutTests.swift` *(new)*.
Do: as STEP-3 from `bridge(_:card:painter:)` and `bridgeTitleBlock`, with D-5.
Check: T-5 passes.

**STEP-5 — The painter reads the layout**
Files: `EvidenceCardView.swift`.
Do: `init` builds the private `Shape` (connecting-from from `card.state.isConnectingFrom`, summary from `card.text.summary ?? ""`, orders from `card.nameOrders`) and sets `layout` to its `hitMap`. Rewrite the part painters to take the part layouts and a non-optional `PVPainter`, per D-4. Delete what Deletes lists for this file.
Check: AC-2.7 (`rg PVTextMetrics macos/App/Features/EvidenceGraph/EvidenceCardView.swift` prints nothing); `EvidenceCardLayoutTests` passes unchanged.

**STEP-6 — Frames and hits read the layout**
Files: `EvidenceSubjectCard.swift`, `EvidenceBridgeCard.swift`, `GraphCanvasEdgeGeometryTests.swift`, `EvidenceSubjectCardFooterTests.swift`, `EvidenceCardLayoutTests.swift`.
Do: D-6; delete the rest of Deletes. Each test that reads a deleted or moved name reads the layout's value or the moved metric instead and asserts the same fact (`contentHeight(for:)` → the layout's `size.height`; `edgeLayoutHeight` in `bottomApproachEndsUnderTheBridgeFill` → an uncited subject layout's height). Add T-6.
Check: `rg "contentHeight\(for|edgeLayoutHeight|addPropertyInStackHeight|uncitedFooterBlockHeight|bodyTextHeight|citationHitFrame|stackOriginY" macos` prints nothing; the full Swift suite passes.

**STEP-7 — Prove equality, then drop the capture**
Files: `S1902PixelCapture.swift` (deleted).
Do: run STEP-1's test with `S1902_CAPTURE_DIR=<scratch>/after`; `cmp` every PNG and `diff` the JSON. Then delete the test file.
Check: every PNG equal; the JSON differs only per AC-1.2; `git status` shows no capture file. The PR body gives the image count and the result.

**STEP-8 — Docs**
Files: `macos/App/Features/GraphCanvas/README.md` ("Derive hit rects from measured paint": the card's layout value is computed from content, the painter reads it, no constants fallback); `docs/ideas/graph-canvas-second-host.md` §"Hit targets from measured layout" (the layout is now pure; drop "constants fallback" from what remains); `docs/deployment-plan/spike-19/evidence-entry-on-cards.md` §8 bullets "Layout and paint are one function" and "Geometry is spread across constants" say what S19-02 did, as S19-01 did for its bullet; `EvidenceCardLayout`'s doc comment; this plan, the map row, `completed.md`.
Do: per the Definition of done.
Check: links resolve; `python3 scripts/check-plan-docs.py docs/deployment-plan/spike-19/prs/S19-02-card-layout-split.md` passes.

Commits: one per behavior. The subject is one full imperative sentence ending in a period ("Compute each card's layout apart from its paint.").

## 8. Tests

| ID | Layer | File · test | Case: input → expected | Covers |
| --- | --- | --- | --- | --- |
| T-1 | Swift | `EvidenceSubjectCardLayoutTests.swift` `citedRowsStackOnHairlines` *(new)* | cited, 3 rows → AC-2.1 | AC-2.1 |
| T-2 | Swift | same `uncitedCardHasQuietAddAndRule` *(new)*, `connectingLineReplacesDescription` *(new)* | AC-2.2; AC-2.3 | AC-2.2, AC-2.3, D-3 |
| T-3 | Swift | same `wrappedValueGrowsItsRow` *(new)* | long vs one-word value → band > 46 vs == 46; promoted vs unpromoted → same `size.height` | AC-2.4 |
| T-4 | Swift | same `hitMapKeepsTodaysRegionIDs` *(new)* | cited promoted card → regions = row ids, `addProperty`, `openHandle`, `unpromote`; unpromoted → `promote` | AC-1.2, D-2 |
| T-5 | Swift | `EvidenceBridgeCardLayoutTests.swift` `citedBridgeRowsAndCitationIcon` *(new)* | AC-2.6; uncited → `add.band.height == 26`, `size.height == add.band.maxY + 9` | AC-2.6, D-5 |
| T-6 | Swift | `EvidenceCardLayoutTests.swift` `fallbackFrameIsThePaintedFrame` *(new)* | `edgeFrame(for:)` and `contentFrame(for:in:)` with no layout vs with the built view's layout → equal, for `cited3` and a cited bridge | AC-2.5, D-6 |
| — | Swift | `EvidenceCardLayoutTests` (all) | Unchanged: layout height = drawn pixels; hit bands on the paint | AC-1.1 |
| — | One-off | STEP-1 / STEP-7 capture, uncommitted | before vs after → byte-identical | AC-1.1, AC-1.2, D-9 |
| T-7 | Shell | `rg PVTextMetrics macos/App/Features/EvidenceGraph/EvidenceCardView.swift` (STEP-5 check) | → no output | AC-2.7, D-4 |

Must stay green: everything `scripts/check-pr.sh` runs. Most likely to break: `EvidenceCardLayoutTests`, `GraphCanvasEdgeGeometryTests`, `EvidenceSubjectCardFooterTests`, `EvidenceGraphModelTests` (frames for the opening Subject).

## 9. Definition of done

```
- [ ] Every AC in §2 is true: test name or manual check line for each
- [ ] Every T-# in §8 exists and passes
- [ ] scripts/check-pr.sh prints check-pr: PASS (gofmt, go vet, go test, Xcode tests with no Swift warning, catalog and plan-doc checks)
- [ ] No Out line was implemented; no code outside §4 / §6 was refactored
- [ ] New user-facing copy is in L10n + Localizable.xcstrings; no stale strings left (none expected)
- [ ] Sweep: each renamed or deleted name `rg`'d by its old, qualified name (`EvidenceSubjectCard.contentHeight`, `EvidenceSubjectCard.propertyRowHeight`, `EvidenceBridgeCard.headerToBodySpacing`, and the rest of Deletes) across `.agents/`, `.cursor/rules/`, `docs/*.md` and `L10n.swift` with no hit left; `scripts/check-guidance-names.py` passes (check-pr runs it)
- [ ] The STEP-1 capture file is not in the diff; the PR body has its image count and result
- [ ] Version bump: next patch (VERSION, core/version.go, MARKETING_VERSION together)
- [ ] This plan: Status → Landed in #N (date); a Landed note lists every difference from the plan
- [ ] deployment-plan.md: map row status; completed.md: one short paragraph of what shipped
- [ ] GraphCanvas/README.md, ideas/graph-canvas-second-host.md and feature §8 updated (STEP-8)
- [ ] PR description: what shipped, AC evidence, deviations, manual check
```

## 10. Manual check

1. On `main`, open the dogfood Source's graph (110 Subjects), set the camera, and screenshot in light and dark. On the branch, take the same screenshots: they match.
2. AC-1.3: hover a row, Add property, Promote, a promoted card's handle and Unpromote: each highlights as before. Click a row: the composer opens on it.
3. Arm Connect on a card with a description: the "Connecting from" line replaces it, and the rubber band leaves the card's edge. Drag a card: edges follow it.
4. Open the graph with a location naming a Subject (from the Person page's evidence link): it scrolls to the card as before.

## 11. Risks and stop conditions

| Risk | Mitigation |
| --- | --- |
| Reordered arithmetic shifts a rect by a fraction and antialiasing changes pixels | Each init copies today's order (STEP-3, STEP-4); STEP-7 catches any change |
| A test pinned the constant estimate as a fact | STEP-6 asserts the same fact against the layout |

**Stop and report if:**

- A STEP-7 PNG differs and the cause is not an arithmetic order you can restore.
- A hit-map JSON line differs other than per AC-1.2.
- A layout needs a paint input beyond D-3 (hover, selection, `canCite`, cardinality) to get a frame right.
- `EvidenceGraphPlacement` or a file outside §4 must change.

## 12. Open questions

None.

## 13. PR

**Title:** S19-02 — A card's layout apart from its paint
**Body:** objective in one sentence; what shipped against US-1 and US-2; AC evidence, with the STEP-7 image count and result; deviations from the plan; manual check; `Plan: docs/deployment-plan/spike-19/prs/S19-02-card-layout-split.md`.
