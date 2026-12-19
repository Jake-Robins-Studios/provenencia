# S19-19 — Regions and VoiceOver groups

**Status:** Landed in #1342 (2026-12-18)
**Spike / slice:** Spike 19 · Slice 5 — Keyboard
**Map row:** [`../deployment-plan.md`](../deployment-plan.md#pr-map)
**Brief:** — (no chrome change: focus sections and VoiceOver draw nothing; the toolbar's tool and the Citation the arrows reach draw the kit's `pvFocusRing`, as the sidebar row does since S19-25 (user, 2026-12-17, 2026-12-18))
**Board:** —
**Depends on:** S19-18 (landed [#1327](https://github.com/Jake-Robins-Studios/provenencia/pull/1327)), S19-06 (landed [#1223](https://github.com/Jake-Robins-Studios/provenencia/pull/1223)), S19-25 (landed [#1324](https://github.com/Jake-Robins-Studios/provenencia/pull/1324)), S19-27 (landed [#1333](https://github.com/Jake-Robins-Studios/provenencia/pull/1333))
**Blocks:** S19-21, S19-22
**Branch:** `s19-19-regions-voiceover`
**Version bump:** minor (0.98.0 → 0.99.0 at refresh; from main's version at implementation) — ⌃Tab, the arrows and VoiceOver work differently on the graph page ([`docs/versioning.md`](../../../versioning.md))
**Skills to load:** [`add-ui-component`](../../../../.agents/skills/add-ui-component/SKILL.md), [`add-localized-string`](../../../../.agents/skills/add-localized-string/SKILL.md), [`add-swift-test`](../../../../.agents/skills/add-swift-test/SKILL.md)
**Rules that bind:** `.cursor/rules/macos-client.mdc`, `.cursor/rules/macos-l10n.mdc`, `.cursor/rules/swift-tests.mdc`, `.cursor/rules/design-system-layers.mdc`
**Context:** [feature §7](../evidence-entry-on-cards.md#7-keyboard-and-voiceover); [keyboard regions § Settled](../keyboard-regions.md#settled-for-spike-19); [canvas README, Keys](../../../../macos/App/Features/GraphCanvas/README.md#keys); [S19-18](S19-18-tab-between-cards.md) (Landed note); [S19-27](S19-27-next-region.md) D-9; working rules "The canvas's focus model owns the cards; the floats are SwiftUI focus sections", "Tab moves the focus ring, not the selection", "The window has three keyboard regions"
**Landed:** `main` was 0.98.1, so the bump is 0.98.1 to 0.99.0. Differences from the plan: `EvidenceGraphModel.sectionRequest` is a plain `var` because `+Selection` sets it from another file; `EvidenceGraphText.spoken(_:cardID:rows:availability:)` takes `availability` and the card's rows as `EvidenceCardSpokenRows` (found by id, with the competing counts; a bridge's are its extra observations); `actionTargets(for:origin:spoken:)` and both cards' `actionTargets` take a defaulted `spoken` closure; a card's "one of N values" competing note is no longer in its label; a row speaks it after the row through `EvidenceCardRowLayout.spoken(for:orders:conflictCount:)`, the one rule the painted note uses too; `GraphCanvasLive` also has `precedes`, because while an Add property row is open the layout gives that part no region, so the live controls come before the next part; `theKeyViewLoopComingBackArrivesAtTheLastCard` leaves the canvas through the key loop with navigation off first, since Control-Tab with navigation on is a section move; Control-Tab landing in the toolbar and Citations and VoiceOver's focus notifications are Manual check items (D-14). Control-Tab is the Graph menu's Next and Previous Section, not a key the canvas or a float handles (D-3, user 2026-12-18): per-view catches lost it to the window's key view loop. The menu route is a Manual check item.
**Planned:** 2026-12-18 against `main` @ `311bf62`; refreshed 2026-12-18 against `main` @ `6c707b4` (S19-27 landed)
**Review:** [`S19-19-regions-voiceover.review.md`](S19-19-regions-voiceover.review.md) (two rounds and a refresh after S19-27; no open blocker)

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

With macOS keyboard navigation on, the Evidence graph page has three sections: the cards, the add-card toolbar and the Citations panel. ⌃Tab moves cards → toolbar → Citations and round; each section is entered where the keyboard last was in it. The toolbar is one Tab stop whose tools Left and Right walk; the Citations list is one Tab stop whose Citations Up and Down walk, and Space or Return picks. VoiceOver names the sections, reads a card as a group of its rows and buttons, offers a saved row's right-click items as its actions, and follows the focus ring from card to card.

**Why now.** Dogfood bar 9 ("Control-Tab leaves the cards for the add-card toolbar and the Citations control … VoiceOver reads the same regions") and feature §7's three levels. S19-21 and S19-22 build on the sections.

**What stays.** With keyboard navigation off, ⌃Tab, Tab and the floats' buttons work as today. Clicks, the cards' Tab, Return, Space and Escape (S19-18), the arrows on the canvas, ⌃` (S19-27), the Subjects and Links rotors and the right-click menus are unchanged.

## 2. User stories

Keyboard navigation is on unless an AC says off. "The 3-card graph" is S19-18's fixture (`EvidenceGraphFocusFixtures.swift`): John Henry Hale (rows Name, Birth date), Mary Ann Hale (row Age), 1880 census household. Its Source has one Artifact, P1, with Citations CIT-1, CIT-2, CIT-3 (oldest first), CIT-1 selected. The toolbar reads Person, Event, Place, Organization, Connect, Select.

**US-1.** As a keyboard researcher, I move between the page's sections with ⌃Tab so that I reach the toolbar and the Citations without walking every card.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-1.1 | Cards hold the keys, John focused; ⌃Tab | The toolbar holds the keys, ring on Person; John stays the focused card |
| AC-1.2 | ⌃Tab again | The Citations list holds the keys, ring on CIT-1 |
| AC-1.3 | ⌃Tab again | The cards hold the keys, ring on John |
| AC-1.4 | No card focused, toolbar holds the keys; ⌃⇧Tab | The cards hold the keys, the census household (last card) focused |
| AC-1.5 | A Source with no Artifact (no Citations panel); toolbar; ⌃Tab | The cards |
| AC-1.6 | P1 lists no Citation; ⌃Tab into the Citations | New Citation holds the keys |
| AC-1.7 | Keyboard navigation off; cards hold the keys; ⌃Tab | The window's next view, as today |
| AC-1.8 | The cards hold the keys; ⌃` | The next window region (S19-27), unchanged |

**US-2.** As a keyboard researcher, I walk the toolbar with arrows so that it is one Tab stop.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-2.1 | Tab reaches the toolbar | One stop; ring on Person (first entry). Right, Right → Place; Left → Event |
| AC-2.2 | Ring on Select; Right | Stays on Select |
| AC-2.3 | Ring on Event; Return, then Space | Event armed, then disarmed (a click's toggle) |
| AC-2.4 | A Source with no Artifact; enter the toolbar; Left | Ring on Select (the only enabled tool); Left stays |
| AC-2.5 | Ring on Place; Tab | The keys leave the toolbar (one stop, not six) |
| AC-2.6 | Ring on Place; ⌃Tab away and ⌃⇧Tab back | Ring on Place |
| AC-2.7 | Event armed, toolbar holds the keys; Escape | Disarmed and the toolbar lets go of the keys, as today |

**US-3.** As a keyboard researcher, I walk the Citations with arrows and pick one so that the list is one Tab stop.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-3.1 | Enter the list; Down | Ring on CIT-2; CIT-1 is still selected |
| AC-3.2 | Ring on CIT-2; Return (or Space) | CIT-2 selected, ring stays on it |
| AC-3.3 | Ring on CIT-3, not selected; ⌃Tab away and back | Ring on CIT-3 |
| AC-3.4 | Ring on CIT-3; CIT-3 is deleted; enter the list | Ring on the selected Citation |
| AC-3.5 | Ring on CIT-1; End, then Home | CIT-3, then CIT-1 |
| AC-3.6 | Tab through the expanded panel | Its buttons each a stop, the list one stop |

**US-4.** As a VoiceOver user, I hear the page's sections and a card's parts so that I can work the graph without sight.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-4.1 | VoiceOver on the page | Groups "Add cards", "Citations", and the canvas named as today ("Evidence graph") |
| AC-4.2 | Interact with John's card | Children in order, each by its spoken name (D-9): "Edit label and description", "Name, John Henry Hale", the Birth date row's, Add property, the card's `deleteActionName`, its `footerActionName` |
| AC-4.3 | On the Name row, VoiceOver actions | Edit, Move to Citation…, Delete…; Delete… opens the Delete Impact confirm |
| AC-4.4 | A connection whose type has a term; its sentence's actions | Edit, Move to Citation…; with no term, Move to Citation… only |
| AC-4.5 | John's card group's own actions | The same names less the rows, in the same order; no "Edit property" |
| AC-4.6 | Cards hold the keys; Tab to Mary; Return; Tab | The VoiceOver cursor moves to Mary's card, then to her Age row |
| AC-4.7 | Add property open on John | Children: Edit, the two rows, the open row's controls, Delete, Promote |
| AC-4.8 | The Subjects and Links rotors | List the cards as before |

## 3. Scope

| In | Covered by |
| --- | --- |
| ⌃Tab and ⌃⇧Tab between cards, toolbar and Citations (D-1 to D-3) | STEP-1, STEP-2, STEP-5; AC-1.* |
| A kit one-stop cursor, the sidebar moved onto it (D-4) | STEP-3; the sidebar's S19-25 behavior |
| The toolbar as one stop over `EvidenceGraphTool`, remembered (D-4 to D-6) | STEP-4; AC-2.* |
| The Citations list as one stop, remembered (D-4, D-5, D-7) | STEP-5; AC-3.* |
| The two floats as named regions (D-8) | STEP-4, STEP-5; AC-4.1 |
| A card's parts as VoiceOver children from its hit targets; rows' and the sentence's menu items as their actions; the card's actions from the parts (D-9 to D-12) | STEP-6 to STEP-8; AC-4.2 to AC-4.5, AC-4.7 |
| VoiceOver follows the card focus (D-13) | STEP-8; AC-4.6 |

| Out | Home |
| --- | --- |
| Placing and connecting from the keyboard | S19-21 |
| Next and Previous Citation, the Graph menu | S19-22 |
| The header and the notices in the ⌃Tab loop | not planned (user, 2026-12-18): Tab and ⌃` reach them |
| ⌃Tab from inside an open row's control | not planned: Escape leaves the row first (feature §7) |
| Remembering which of the Citations panel's buttons last had the keys | not planned (D-7) |
| Arrows that move the focused card | S19-20 |
| Other long lists on the one-stop cursor | [keyboard regions](../keyboard-regions.md) "Directions": each a later call of `pvKeyboardCursor` |

## 4. Current state

| Area | Where | Today |
| --- | --- | --- |
| ⌃Tab on the canvas | `Features/GraphCanvas/GraphCanvasDocumentView.swift` `keyDown(with:)`, `becomeFirstResponder()` | ⌃Tab calls `selectNextKeyView` / `selectPreviousKeyView` itself; an arrival comes only from `keyViewSelectionDirection` |
| Keys to the host | `Features/GraphCanvas/Kit/GraphCanvasKey.swift` `GraphCanvasKey`, `GraphCanvasKeysChange` | No ⌃Tab case |
| Canvas host | `Features/GraphCanvas/GraphCanvasScrollView.swift` | No way for the host to hand the canvas the keys |
| Wrap rule | `Features/GraphCanvas/GraphCanvasFocus.swift` `GraphCanvasFocus.wrapped(_:_:count:)` | `private` |
| One-stop cursor | `Features/Workspace/WorkspaceSidebar.swift` `navContainer`, `handleKey(_:)`; `DesignSystem/Components/SidebarNav/PVSidebarNav.swift` `entryRow(rowIDs:selection:)` | The only copy, hand-written in the sidebar, with `.pvRegionEntryPoint()` and `.pvRegionEntry(rank: 0)` (S19-27) |
| Toolbar | `Features/EvidenceGraph/EvidenceGraphPalette.swift` `paletteTool(…)`, `EvidenceGraphFocus` | Every tool is a stop with its own `.focused` and Escape handler; no arrows; no region name |
| Tools | `EvidenceGraphTool.swift` `EvidenceGraphTool`; `EvidenceGraphModel+Tools.swift` `toggleArm(_:)`, `toggleConnect()`, `toggleSelect()` | Three toggles for one `tool = .toggling(tool, to:)`; about 49 test calls |
| Page focus | `Features/EvidenceGraph/EvidenceGraphView.swift` `EvidenceGraphContent` `@FocusState focus`, `handleKey(_:)` | Covers the toolbar only; `EvidenceGraphCitationsHost` gets no binding |
| Key policy | `EvidenceGraphModel+Selection.swift` `handleKey(_:paletteHasFocus:)` | No section move |
| Citations panel | `EvidenceGraphCitationsControl.swift` `body`, `citationRows(_:compact:)`, `EvidenceGraphCitationRow.spokenLabel` (private) | Every Citation is a stop; no arrows; a hand-written group and label |
| Citations model | `EvidenceGraphCitationsModel.swift` `selectCitation(_:onArtifact:)` | No cursor |
| Parts | `EvidenceCardPart.swift` `EvidenceCardPart`, `EvidenceCardLayout.actionTargets(for:origin:)`; `EvidenceSubjectCard.parts`/`actionTargets`, `EvidenceBridgeCard.parts`/`actionTargets` | No spoken name |
| Hit targets | `Features/GraphCanvas/GraphCanvasHitTarget.swift` `GraphCanvasActionTarget`; `EvidenceGraphDocument.hitTargets(…)`, `publishHitTargets()`; `GraphCanvasPointerController.hitTargets`, `onItemAction` | Frames and presses of every part; no VoiceOver use |
| Card VoiceOver | `EvidenceCardView.swift` `applyAccessibility()`; `EvidenceCanvasCard.swift` `namedActions(for:)` | One element whose label joins the rows; a hand-kept action list with "Edit property" on the first row only |
| Menu rule | `EvidenceGraphModel+CardActions.swift` `openRowMenu(_:)` | Decided inline |
| Live item | `Features/GraphCanvas/GraphCanvasItemLayer.swift` `GraphCanvasLive`; `EvidenceGraphDocument` `items.live =` | Says nothing of the part it stands in |
| Card focus | `EvidenceGraphModel+CardFocus.swift` `focusMark(for:resolved:)` → `EvidenceCanvasCard.State.focus` | Drives the ring; VoiceOver does not follow |
| Region | `DesignSystem/Components/FocusRegion/PVFocusRegion.swift` `pvFocusRegion(_:)`; `PVRegionEntry.swift` `pvRegionEntryPoint()`; `scripts/check-region-entries.py` (kit check) | The floats are not regions; a kit file's `.focusable` or `.focused` line fails lint without `pvRegionEntryPoint` within 6 lines |
| Tests | `EvidenceGraphCardFocusTests`, `EvidenceGraphKeyRoutingHostedTests` `aCardsRequestGivesTheCanvasTheKeys`, `EvidenceGraphModelTests` (`namedActions` near lines 2277 and 3893; the toggles), `EvidenceGraphCitationsTests`, `PVSidebarNavTests` (`entryRow`), `GraphCanvasItemLayerTests`, `GraphCanvasFocusTests` | Today's behavior |

**Precedent.** S19-25's sidebar ([#1324](https://github.com/Jake-Robins-Studios/provenencia/pull/1324)) is the one-stop behavior the kit modifier lifts unchanged. S19-18's `focusRevealRequest` is the request-counter shape for section moves.

## 5. Decisions

| ID | Decision | Why | Rejected |
| --- | --- | --- | --- |
| D-1 | Sections are `EvidenceGraphPageSection` in the order cards, palette (the toolbar float), citations; never "toolbar", which is `WorkspaceRegion.toolbar`; `.citations` is passed over when `citations.artifactRows` is empty; a step wraps through `GraphCanvasFocus.wrapped` (made `static`, not `private`) with `GraphCanvasFocus.Step` (user, 2026-12-18). | One wrap rule in the graph's own vocabulary | Sharing S19-27's region walk: it tests where each landing ends up, not which members are present |
| D-2 | A move is a model request (`sectionRequest`: section, arrival step, generation), as `focusRevealRequest` is; the view carries it out. The model never calls `keysChanged` for it: the canvas reports the arrival. | Testable without keyboard navigation (S19-25 D-11) | The view deciding alone |
| D-3 *(user, 2026-12-18, replacing the per-view catch)* | ⌃Tab / ⌃⇧Tab are the Graph menu's Next Section and Previous Section (`GraphCommands` in `ProvenenciaApp.swift`), the one catch for a section move: a menu item sees the key before the window walks its key view loop, which no view's `keyDown`, `onKeyPress` or `performKeyEquivalent` did reliably. The cards page publishes `EvidenceGraphSectionMove` as a focused scene value (so the items are off on every other page and while the composer shows), each float publishes `evidenceGraphFloatSection` as a focused value, and `EvidenceGraphModel.moveSectionFromMenu` starts from the cards while the canvas has the keys, else the float that holds the keyboard. With keyboard navigation on, no sheet up and the page region holding the keyboard it is `moveSection`; otherwise (navigation off, a sheet, the sidebar or window toolbar), it steps the window's key view loop (`selectNextKeyView` / `selectPreviousKeyView`), so AC-1.7 holds. The canvas and the floats hear no ⌃Tab of their own. | Same gate as Tab (S19-18 D-8); AC-1.7 | Per-view catches (`onControlTab`, `performKeyEquivalent` on the canvas and on a float), which lost the key to the window's key view loop in the running app (fourth user round) |
| D-4 | A one-stop cursor is the kit's `pvKeyboardCursor` (Codebase fit): the focusable container, entry, `PVListKeyboard` keys (←/→ read as ↑/↓ on `.horizontal`), activation, announcement and scrolling. It takes the caller's `focus: FocusState<V>.Binding, equals: V` and applies `.focusable`, `.focusEffectDisabled`, `.focused` and `pvRegionEntryPoint()` in the sidebar's shipped order (`check-region-entries.py`); it speaks moves with `pvAnnounce(changesOf:)` and scrolls with `pvScrollsRowIntoView(_:)`. The caller owns the cursor's storage, adds any `pvRegionEntry(rank:)` outermost, and draws `pvFocusRing` on the cursor's row while focused. The sidebar moves onto it with its behavior unchanged, its rank-0 mark kept. | The third copy of S19-25's stack; Q5 | Copying the sidebar twice |
| D-5 | Entry: the first of the caller's `entry` ids that is listed and enabled, else the first enabled; it runs when the container gains focus and when `entry` changes while focused. Leaving keeps the cursor (the ring draws only while focused). The kit announces a move made by a key, never an entry. Sidebar `[selection]`; toolbar `[toolbarCursor]`; list `[listCursor, selectedCitationID]`. | One rule for three callers | `PVSidebarNav.entryRow` beside two new ones |
| D-6 | The toolbar's items are `EvidenceGraphTool.paletteOrder(kinds:)`; `EvidenceGraphTool` becomes `Hashable`, and an item's id is `paletteItem` (connect with `origin: nil`). A tool is enabled when `!isCiteTool || canCite`; a press, click or key, is `EvidenceGraphModel.toggle(_:)`, which takes the three toggles' guards and sets `paletteCursor = tool.paletteItem`. Each tool's look, armed test and identifier stay in the palette's builders. | One tool vocabulary (S19-21, S19-22 add to it) | A new palette item enum |
| D-7 | The Citations panel's remembered item is its list's cursor; `selectCitation` sets it. ⌃Tab lands on the list when the shown Artifact lists a Citation, else on New Citation; the other buttons stay ordinary stops. Activate selects (user, 2026-12-18: ring, no select). | Feature §7 names only the Citations for the arrows | A remembered stop per button |
| D-8 | The toolbar is `pvFocusRegion(L10n.EvidenceGraph.addCardsRegion)` ("Add cards"), the Citations panel `pvFocusRegion(L10n.EvidenceGraph.citationsTitle)`. | S19-27 D-9 | Hand stacks |
| D-9 | A part declares its name, `EvidenceCardPart.name: EvidenceCardPartName`, in `parts(for:)`; `EvidenceGraphText.spoken(_ part:, cardID:, observations: [CatalogObservation]) -> String?` (its own `cards` and `orders`; the placed subject's `observations`, a bridge's `EvidenceCitedPropertyMarks.sentenceObservations`) resolves it once: Edit `editAccessibility`, Add property by availability, Delete `deleteActionName`, footer `footerActionName`, Unpromote `L10n.Unpromote.button`, a row `EvidenceCardRowLayout.spoken(for:orders:)`, the sentence the card's `accessibilityLabel`. | S19-18's Next adds; a new part is declared once | A switch over action ids |
| D-10 | VoiceOver children come from the hit targets: `GraphCanvasActionTarget.accessibilityLabel` (nil: no child) is set by `actionTargets(…spoken:)` for spoken parts (`isSpoken`, default true; the sentence only when it has rows). The item layer builds each item's elements on every `pointer.hitTargets` change: frame from the target; a press, for a part that `isStop`, through `onItemAction` as its trigger does (a row: Edit property, as a double-click); no press otherwise; custom actions from the host's `items.accessibilityActions(itemID, actionID)`. The item view's own custom actions are its labelled targets with `isItemAction`, in order, each through `onItemAction`. | One parts list feeds pointer, focus, reveal and VoiceOver (S19-18 review M-2) | A second parts list in the kit |
| D-11 | `items.accessibilityActions` gives a row and the sentence `EvidenceRowMenu.items(target:run:)` as custom actions, the target from `EvidenceGraphModel.menuTarget(subjectID:actionID:)`, the rule `openRowMenu` now calls. A card's own actions are its spoken parts that are not rows or the sentence (`isItemAction`, set by `actionTargets`), in the parts' order (a change of order, intended); the card's label is `accessibilityLabel` alone. | One menu rule for the click and VoiceOver | Parsing ids in the view |
| D-12 | `GraphCanvasLive.standsIn` names the action the live controls take the place of; the kit puts the live content there among the children. The card passes the row it edits (`openRow.observationID`), else Add property. | AC-4.7; the controls carry their own labels (S19-08) | Appending it last |
| D-13 | `GraphCanvasItemView.accessibilityFocus: GraphCanvasAccessibilityFocus?` (`.item` or `.part(id)`) marks the view or its element focused and posts `.focusedUIElementChanged` on that object when it changes, and again after its elements are rebuilt; `EvidenceCardView.apply(card:)` sets it from `card.state.focus`. | The ring's own source, so they cannot disagree | A layer property fed by a second observer |
| D-14 | No hosted test checks a landing in a float; the rules are pure, the canvas side is hosted, the rest is the Manual check. | Hosted windows cannot turn keyboard navigation on (S19-25 D-11) | — |

**Rules this plan bends.** None. The map's "a drawn ring adds a brief" line now says the kit's `pvFocusRing` on an existing row is not one (user, 2026-12-17, 2026-12-18).

## 6. Design

### Codebase fit

| New *(this PR adds)* | Kind | Closest existing | Why not reuse or extend it |
| --- | --- | --- | --- |
| `Features/EvidenceGraph/EvidenceGraphPageSection.swift` *(new)*: `enum EvidenceGraphPageSection { case cards, palette, citations }`, `static func stepped(from:_ step: GraphCanvasFocus.Step, hasCitations: Bool) -> Self`; `struct EvidenceGraphSectionRequest: Equatable { section; arrival: GraphCanvasFocus.Step; generation: Int }` | type, file | `WorkspaceRegion` (S19-27) | D-1 |
| `EvidenceGraphModel.sectionRequest` (`private(set)`), `moveSection(from:_:)` *(new)*, in `EvidenceGraphModel+CardFocus.swift` | property, func | `focusRevealRequest` | D-2 |
| `struct GraphCanvasKeysRequest: Equatable { arrival; generation }`; `GraphCanvasScrollView.keysRequest: GraphCanvasKeysRequest?` (nil until the first request); `GraphCanvasDocumentView.takeKeys(arrival:)` *(new)* | type, param, func | `takeKeysIfNobodyHas()` | That never takes the keys from another view and carries no arrival |
| `DesignSystem/Components/KeyboardCursor/PVKeyboardCursor.swift` *(new)*: `View.pvKeyboardCursor<ID: Hashable, V: Hashable>(ids: [ID], cursor: Binding<ID?>, focus: FocusState<V?>.Binding, equals: V, axis: Axis = .vertical, isDisabled: @escaping (ID) -> Bool = { _ in false }, entry: [ID?], onActivate: @escaping (ID) -> Void, spoken: @escaping (ID) -> String?)`; pure `enum PVKeyboardCursor { static func entry(ids:preferences:isDisabled:) -> ID?; static func action(for:option:axis:index:ids:isDisabled:) -> PVListKeyAction }` | kit modifier | `WorkspaceSidebar.navContainer` | Lifted from it (D-4); a README row after SidebarNav |
| `EvidenceGraphTool: Hashable`, `paletteOrder(kinds:)`, `paletteItem`; `EvidenceGraphModel.toggle(_:)`, `paletteCursor: EvidenceGraphTool?` *(new)* | func, property | the three toggles | They go (D-6) |
| `EvidenceGraphFocus` cases `palette`, `citationList`, `newCitation` *(replace the three)* | enum | — | D-3, D-7 |
| `EvidenceGraphCitationsModel.listCursor: String?` *(new)*; `EvidenceGraphCitationRow.spokenLabel(_:)` (static, from the private property) | property, func | — | D-7; the announcement reads it |
| `EvidenceCardPartName` *(new)* `enum { case edit, addProperty, delete, footer, unpromote, row(observationID: String), sentence }`; `EvidenceCardPart.name`, `isSpoken` *(new fields)*; `EvidenceGraphText.spoken(_:cardID:observations:)` *(new)* | type, fields, func | `EvidenceCardPart.help` | D-9 |
| `actionTargets(…spoken: (EvidenceCardPart) -> String?)` on `EvidenceCardLayout` and both cards; `EvidenceGraphDocument.hitTargets(…text: EvidenceGraphText)` *(new params)* | params | — | D-10 |
| `GraphCanvasActionTarget.accessibilityLabel: String?`, `isItemAction: Bool`, `isStop: Bool` (all default nil / false / true; `actionTargets(…spoken:)` copies the part's `isStop`); `GraphCanvasLive.standsIn: String?`; `GraphCanvasItemLayer.accessibilityActions: (String, String) -> [NSAccessibilityCustomAction]` *(new)* | fields, property | `help`, `onRotorSelect` | D-10, D-12 |
| `Features/GraphCanvas/GraphCanvasAccessibility.swift` *(new)*: `final class GraphCanvasAccessibilityElement: NSAccessibilityElement` (role `.button`; `accessibilityFrame()` read each time from the item view through `NSAccessibility.screenRect(fromView:rect:)`, so it follows pan and zoom; `accessibilityPerformPress`), `enum GraphCanvasAccessibilityFocus { case item, part(String) }` | types, file | `GraphCanvasRotorSearch` | Rotors list items; these are an item's children |
| `GraphCanvasItemView.setAccessibilityElements(_:)`, `accessibilityFocus` *(new)* | func, property | — | D-10, D-13 |
| `EvidenceGraphModel.menuTarget(subjectID:actionID:) -> EvidenceRowMenu.Target?` *(new)* | func | `openRowMenu(_:)` | Moved out (D-11) |
| `L10n.EvidenceGraph.addCardsRegion` *(new)* | key | `citationsTitle` | No toolbar name |
| `ProvenenciaTests/EvidenceGraphPageSectionTests.swift`, `PVKeyboardCursorTests.swift` *(new)* | suites | `PVSidebarNavTests` | New pure rules |

**Builds on.** S19-25's one-stop behavior and `PVListKeyboard`; S19-27's `pvFocusRegion` and `pvRegionEntryPoint()`; `FocusClaim.claim(_:_:)`; S19-18's `GraphCanvasFocus`, parts declaration, hit targets and `focusMark`; S19-13's `EvidenceRowMenu.items`; `onItemAction`.
**Deletes.** `PVSidebarNav.entryRow` and its test (the kit rule's tests replace it); `WorkspaceSidebar`'s hand-written container, `handleKey(_:)` and `onChange`s; `toggleArm(_:)`, `toggleConnect()`, `toggleSelect()` (callers and tests call `toggle(_:)`); `EvidenceGraphFocus.tool`, `.toolConnect`, `.toolSelect`; each tool's `.focused` and Escape handler (one on the container); the Citations control's hand-written group; `openRowMenu`'s inline rule; `EvidenceCanvasCardContent.namedActions(for:)`, `accessibilityActions(for:)` and `addPropertyActionName(_:)`; `EvidenceCardView`'s `actions:` parameter in its three inits (callers and tests drop it); `L10n.EvidenceGraph.editPropertyAccessibility` and its catalog entry; the rows in the card's label.
**Next adds.** S19-21 arms from `paletteCursor` with `toggle(_:)`. S19-22's tool items come from `paletteOrder`; Next and Previous Citation step the selection over the listed ids. Another long list is one `pvKeyboardCursor` call. A second canvas host gets VoiceOver children by labelling its action targets.

### Reach

| New path or state | Destination | Checked |
| --- | --- | --- |
| ⌃Tab into the cards with no card | `GraphCanvasFocus.arrive` | Empty order: no focus; the canvas holds the keys |
| A remembered tool now disabled (no Artifact) | `PVKeyboardCursor.entry` | The first enabled, Select |
| A remembered Citation deleted, or another Artifact shown | `PVKeyboardCursor.entry` | The selected, else the first |
| ⌃Tab while a sheet or confirm is up | — | The sheet holds the keys |

### Scale

At the map's Scale (the 110-Subject Source): each hit-target publish rebuilds about 6 to 12 elements per card, beside the targets the same publish already builds; a focus change posts one notification. The list adds a cursor comparison per row.

### Edges

- **Assumptions.** `arrive` changes nothing when an item is focused (T-3). `PVKeyboardCursor.action` ignores an empty list (T-5). The kit drops a child whose target has no label (T-11).
- **Neighbors.** Plain Tab leaves the toolbar (AC-2.5); ⌃Tab never moves a card (T-2); Escape in the list does nothing; ⌃Tab with navigation off (AC-1.7, T-4). The sidebar keeps S19-25's behavior and is still Next Region's rank-0 stop (T-5's sidebar cases, Manual check 3). The floats sit inside the page region: ⌃` from them leaves the page as from any page stop, and ⌃` into the page still lands on the header's Promote (S19-27's marks). S19-20 (Planned) also edits `GraphCanvasKey`, `handleKey` and `EvidenceCardView`: whichever lands second merges.
- **Removed inputs.** A row being edited has no menu target (as today) and the live content stands in its place (T-10). A deleted focused card's replacement takes VoiceOver focus through `settleCardFocus` → `state.focus` (T-12).
- **Real data / Untrusted size.** None — no table-driven rule; the lists are the app's own.

### Schema

None — no catalog change.

### Go core

None — Swift only.

### FFI

None —

### macOS

| Building block | Component | Home | Notes |
| --- | --- | --- | --- |
| Toolbar | `pvFocusRegion` + `pvKeyboardCursor(axis: .horizontal)` | `EvidenceGraphPalette` | Tools `.focusable(false)`; ring while `focus == .palette`; `spoken` is `toolAccessibilityLabel`; Escape on the container disarms and clears focus |
| Citations | `pvFocusRegion` + `pvKeyboardCursor` on the list | `EvidenceGraphCitationsControl` | Rows `.focusable(false)`; the list is a cursor only with rows; both New Citation buttons `.focused($focus, equals: .newCitation)` |
| Section moves | `FocusClaim.claim` | `EvidenceGraphContent` | `.onChange(of: model.sectionRequest)`: `.palette` → `focus = .palette`; `.citations` → `.citationList` or `.newCitation`; `.cards` → `GraphCanvasKeysRequest` to the scroll view |
| Card children | kit elements | `GraphCanvasItemLayer` | Ghosts and the preview have none |

### Strings

L10n keys *(new)*: `L10n.EvidenceGraph.addCardsRegion` = "Add cards". Removed: `L10n.EvidenceGraph.editPropertyAccessibility`.

## 7. Steps

**STEP-1 — Sections and their rule**
Files: `EvidenceGraphPageSection.swift` *(new)*, `GraphCanvasFocus.swift`, `EvidenceGraphModel+CardFocus.swift`, `EvidenceGraphModel+Selection.swift`, `Features/GraphCanvas/Kit/GraphCanvasKey.swift`. Skill: `add-swift-test`.
Do: D-1, D-2; the Graph menu's Next and Previous Section call `moveSection(from:…)` (D-3).
Check: `scripts/test.sh swift -only-testing:ProvenenciaTests/EvidenceGraphPageSectionTests -only-testing:ProvenenciaTests/EvidenceGraphCardFocusTests -only-testing:ProvenenciaTests/GraphCanvasFocusTests` passes (T-1, T-2, T-3).

**STEP-2 — The canvas reports ⌃Tab and takes the keys on request**
Files: `GraphCanvasDocumentView.swift`, `GraphCanvasScrollView.swift`, `GraphCanvasKey.swift`.
Do: ⌃Tab is not a canvas key: it is the Graph menu's Next and Previous Section (D-3). `takeKeys(arrival:)` stores the arrival and makes the document first responder, and `becomeFirstResponder`'s one report uses it (then clears it) in place of the window's direction; already first responder, `takeKeys` reports `.gained(arrival:navigation:)` once itself. `updateNSView` calls it when a non-nil request's generation changes; nil takes nothing.
Check: `scripts/test.sh swift -only-testing:ProvenenciaTests/EvidenceGraphKeyRoutingHostedTests` passes (T-4).

**STEP-3 — The kit's one-stop cursor; the sidebar on it**
Files: `PVKeyboardCursor.swift` *(new)*, `macos/App/DesignSystem/README.md`, `WorkspaceSidebar.swift`, `PVSidebarNav.swift`, `PVSidebarNavTests.swift`. Skill: `add-ui-component`.
Do: D-4, D-5; the sidebar passes `entry: [selection]` and keeps `.pvRegionEntry(rank: 0)` after `.pvKeyboardCursor(…)` (a mark inside is cleared by the entry point).
Check: `scripts/test.sh swift -only-testing:ProvenenciaTests/PVKeyboardCursorTests -only-testing:ProvenenciaTests/PVSidebarNavTests` passes (T-5); the sidebar keys of S19-25's Manual check behave as before.

**STEP-4 — The toolbar as one stop**
Files: `EvidenceGraphTool.swift`, `EvidenceGraphModel+Tools.swift`, `EvidenceGraphPalette.swift`, `EvidenceGraphModelTests.swift` (the toggles), `macos/App/Platform/L10n.swift`, `macos/App/Resources/Localizable.xcstrings`. Skill: `add-localized-string`.
Do: D-6, D-8, the Toolbar row of §6 macOS.
Check: `scripts/test.sh swift -only-testing:ProvenenciaTests/EvidenceGraphModelTests` passes (T-6).

**STEP-5 — The Citations list as one stop, and the page's moves**
Files: `EvidenceGraphCitationsControl.swift`, `EvidenceGraphCitationsModel.swift`, `EvidenceGraphView.swift`.
Do: D-3, D-7, D-8; `EvidenceGraphCitationsHost` takes the focus binding; the Section moves row; `paletteHasFocus` is `focus == .palette`.
Check: `scripts/test.sh swift -only-testing:ProvenenciaTests/EvidenceGraphCitationsTests` passes (T-7); Manual check 1 to 3 on a Mac.

**STEP-6 — Parts carry their spoken name; one menu rule**
Files: `EvidenceCardPart.swift`, `EvidenceSubjectCard.swift`, `EvidenceBridgeCard.swift`, `EvidenceCardText.swift`, `EvidenceGraphModel+CardActions.swift`, `EvidenceCanvasCard.swift`.
Do: D-9; `menuTarget` (D-11); the card's label without rows (`EvidenceCardView.applyAccessibility()`). Commit once T-9's names pass, before T-8.
Check: `scripts/test.sh swift -only-testing:ProvenenciaTests/EvidenceGraphModelTests -only-testing:ProvenenciaTests/EvidenceGraphCardFocusTests` passes (T-8, T-9).

**STEP-7 — Kit: children from the hit targets**
Files: `GraphCanvasAccessibility.swift` *(new)*, `GraphCanvasHitTarget.swift`, `GraphCanvasItemView.swift`, `GraphCanvasItemLayer.swift`, `GraphCanvasDocumentView.swift`, `GraphCanvasPointerController.swift`.
Do: D-10, D-12 on the kit side; the document wires `pointer.hitTargets` changes to the layer.
Check: `scripts/test.sh swift -only-testing:ProvenenciaTests/GraphCanvasItemLayerTests` passes (T-11).

**STEP-8 — Cards: labels, row actions, live, focus**
Files: `EvidenceGraphDocument.swift`, `EvidenceCardView.swift`, `EvidenceCanvasCard.swift`, `EvidenceCardLayoutTests.swift`, `EvidenceCardLiveRowHostedTests.swift`.
Do: `hitTargets(…text:)` with `model.displayText`, setting `isItemAction` (D-11); `items.accessibilityActions` (D-11); `standsIn` (D-12); D-13; the Deletes of `EvidenceCanvasCard.swift` and `EvidenceCardView.swift`.
Check: `scripts/test.sh swift -only-testing:ProvenenciaTests/EvidenceGraphKeyRoutingHostedTests -only-testing:ProvenenciaTests/GraphCanvasItemViewTests` passes (T-10, T-12); `scripts/lint.sh` prints `lint: PASS`.

**STEP-9 — Docs**
Files: `macos/App/Features/GraphCanvas/README.md` (Keys: ⌃Tab and `keysRequest`; VoiceOver children and focus), `macos/App/Features/GraphCanvas/Kit/README.md`, `docs/macos-client-patterns.md` ("Keyboard regions": `pvKeyboardCursor`, the graph page's sections), `docs/ideas/graph-canvas-second-host.md` (the keys it lists; the accessibility helper now exists), `docs/deployment-plan/spike-19/evidence-entry-on-cards.md` §7 (D-7), `docs/deployment-plan/spike-19/completed.md`, `docs/deployment-plan/spike-19/deployment-plan.md` (map row), this plan.
Do: per the Definition of done.
Check: links resolve; `python3 scripts/check-plan-docs.py docs/deployment-plan/spike-19/prs/S19-19-regions-voiceover.md` reports no errors.

Commits: one per behavior. The subject is one full imperative sentence that says what changed for the researcher, ending in a period ("Move between the graph's cards, toolbar and Citations with Control-Tab."). No WIP commits.

## 8. Tests

| ID | Layer | File · test | Case: input → expected | Covers |
| --- | --- | --- | --- | --- |
| T-1 | Swift | `EvidenceGraphPageSectionTests` *(new)* `stepsWrapBothWays`, `passesOverCitationsWithNone` | cards→palette→citations→cards; previous reverses; `hasCitations: false`: cards↔toolbar | AC-1.1–1.5, D-1 |
| T-2 | Swift | `EvidenceGraphCardFocusTests` `sectionMovesFromTheCardsAskForTheToolbarAndKeepTheCard`, `aSectionMoveStartsFromTheFloatThatHoldsTheKeyboard`, `aSectionMoveWithNavigationOffStepsTheKeyLoop`, `aSectionMoveUnderASheetOrOutsideThePageStepsTheKeyLoop` *(new)* | John focused; Next Section → request `.palette`, John still focused, selection unchanged; Previous → `.citations`; from a float's section the move starts there; navigation off, a sheet up, or the keyboard outside the page → key view loop step, no request | AC-1.1, AC-1.7, D-2, D-3 |
| T-3 | Swift | same suite `aCardsRequestArrivesLikeTab` *(new)* | No focus; `moveSection`, then `keysChanged(.gained(arrival: request.arrival))`: from `.citations`, `.next` → first card; from `.palette`, `.previous` → last; John focused → John | AC-1.3, AC-1.4 |
| T-4 | Swift | `EvidenceGraphKeyRoutingHostedTests` `aCardsRequestGivesTheCanvasTheKeys` *(new)* | First responder elsewhere, a `.cards` request → canvas holds the keys, first card focused, one `.gained` report. The menu route itself cannot be driven in a hosted window (no focused scene), so it is a Manual check | AC-1.1, AC-1.3, D-3 |
| T-5 | Swift | `PVKeyboardCursorTests` *(new)* `entryTakesTheFirstListedEnabledPreference`, `horizontalReadsLeftAndRightAsUpAndDown`, `movesClampedSkippingDisabled`, `emptyListIgnores`; `PVSidebarNavTests` `entryRow` test moved here | `[nil, "b"]` in a,b,c → b; `["x"]` → a; disabled a → b; → on c stays; ← on b with a disabled stays | AC-2.1, AC-2.2, AC-2.4, AC-3.4, AC-3.5, D-4, D-5 |
| T-6 | Swift | `EvidenceGraphModelTests` `paletteOrderIsKindsThenConnectThenSelect`, `toggleSetsTheToolbarCursor` *(new)*; the toggle tests call `toggle(_:)` | `toggle(.place(.event))` → armed, cursor Event; again → disarmed; `toggle(.connect(origin: nil))` then a card picked → cursor `.connect(origin: nil)`; `canCite` false → nothing armed | AC-2.3, AC-2.6, D-6 |
| T-7 | Swift | `EvidenceGraphCitationsTests` `selectingSetsTheListCursor` *(new)* | `selectCitation(CIT-2)` → `listCursor` CIT-2 | AC-3.2, AC-3.3, D-7 |
| T-8 | Swift | `EvidenceGraphModelTests` `menuTargetMatchesTheRightClickRule` *(new)* | saved row → `.row`; the row being edited → nil; sentence with no rows → nil; with a term → `.sentence(editsTerm: true)` | D-11 |
| T-9 | Swift | `EvidenceGraphCardFocusTests` `partsDeclareTheirSpokenNames` *(new)*; the two `namedActions` tests move to T-10 | John's spoken parts: AC-4.2's names, read from the same sources (`L10n`, `displayText`), not literals; a bridge's sentence spoken only with rows | AC-4.2, AC-4.5, D-9 |
| T-10 | Swift | `EvidenceGraphKeyRoutingHostedTests` `aCardsChildrenCarryTheMenuActions` *(new)* | John's view: children names in order; the view's own actions AC-4.5's; a filed card's Unpromote action → `unpromote.pending`, an unfiled card has none; a bridge's own actions Add property, `deleteActionName` (these replace the two `namedActions` tests in `EvidenceGraphModelTests`, deleted); Name row's actions Edit, Move to Citation…, Delete…; running Delete… → `deleteImpact` pending; Add property open → the live content in Add property's place | AC-4.2–4.5, AC-4.7, D-10–D-12 |
| T-11 | Swift | `GraphCanvasItemLayerTests` `childrenFollowTheActionTargets` *(new)* | Targets a (label, stop, item action), b (no label), c (label, not a stop) → elements a, c; press a → `onItemAction(item, a)`; c has no press; the item's actions: a; `standsIn: c` while live → a, live view | D-10, D-12 |
| T-12 | Swift | `GraphCanvasItemViewTests` `accessibilityFocusMarksOneElement` *(new)* | `.item` → view focused; `.part(a)` → a focused, view not; nil → none; elements rebuilt → `.part(a)` marked again | AC-4.6, D-13 |

Must stay green: everything `scripts/gate.sh` runs. Most likely to break: `EvidenceGraphKeyRoutingHostedTests`, `EvidenceGraphModelTests`, `PVSidebarNavTests`.

## 9. Definition of done

```
- [ ] Every AC in §2 is true: test name or manual check line for each
- [ ] Every T-# in §8 exists and passes
- [ ] scripts/lint.sh prints lint: PASS before the implementer reports; the orchestrator's gate.sh --no-perf run, beside review, prints gate: PASS (no perf) (gofmt, go vet, go test, go-verify, Xcode tests with no Swift warning, catalog and plan-doc checks); the orchestrator's one full run on the head merged with main prints gate: PASS (perf.sh runs `go-perf` and `swift-perf` by what the branch changes (`scripts/perf.sh --help`))
- [ ] No Out line was implemented; no code outside §4 / §6 was refactored
- [ ] New user-facing copy is in L10n + Localizable.xcstrings; no stale strings left
- [ ] Sweep: each renamed or deleted name `rg`'d by its old, qualified name across `.agents/`, `.cursor/rules/`, `docs/*.md` and `L10n.swift` with no hit left; `scripts/check-guidance-names.py` passes (lint.sh runs it)
- [ ] Every row of **Rules this plan bends** has the user's answer, and its rule is updated — none
- [ ] UI matches the brief inventory; no new kit primitive unless the brief marks it New — no brief; `pvKeyboardCursor` draws nothing and lifts the sidebar's shipped behavior (D-4)
- [ ] Version bump as the header says (VERSION, core/version.go, MARKETING_VERSION together): minor from main's version at implementation
- [ ] This plan: Status → Landed in #N (date); a Landed note lists every difference from the plan
- [ ] deployment-plan.md: map row status; completed.md: one short paragraph of what shipped
- [ ] Brief moved to spike-N/design/archive/ and spike-N/design/README.md updated (if gated) — not gated
- [ ] Domain doc updated: the docs of STEP-9
- [ ] PR description: what shipped, AC evidence, deviations, manual check
```

## 10. Manual check

On a Mac with System Settings → Keyboard → Keyboard navigation on, a Source with two Artifacts, one with three Citations, and the 110-Subject Source.

1. Click a card, Tab to another: ⌃Tab → ring on Person in the toolbar; Right, Right → Place; Return arms it, Return disarms. ⌃Tab → ring on the selected Citation; Down, Down; ⌃Tab → back on the same card. ⌃⇧Tab twice → the Citations ring where it was left. Ring on Select, Right: it stays. Tab from the toolbar leaves it at once. Arm Event, Escape: disarmed. (AC-1.1, AC-1.2, AC-1.3, AC-1.4, AC-2.1, AC-2.2, AC-2.3, AC-2.5, AC-2.6, AC-2.7, AC-3.1, AC-3.3)
2. In the list: Return picks the ring's Citation; End, Home; switch Artifact and come back with ⌃Tab: the ring on the selected Citation. Tab through the panel: its buttons then the list once. An Artifact with no Citation: ⌃Tab lands on New Citation. (AC-1.6, AC-3.2, AC-3.4, AC-3.5, AC-3.6)
3. A Source with no Artifact: ⌃Tab toggles cards ↔ toolbar; the toolbar ring sits on Select. Keyboard navigation off: ⌃Tab leaves the canvas as before. ⌃` still moves window regions. The sidebar's keys work as before, on and off; ⌃` lands on its selected row, and ⌃` into the page on Promote All. (AC-1.5, AC-1.7, AC-1.8, AC-2.4)
4. VoiceOver on: the regions "Add cards", "Citations" and the canvas's name; interact with a card: its parts in order; a row's actions (VO-⌘-Space) Edit, Move to Citation…, Delete…; Tab between cards moves the VoiceOver cursor; Add property: the open row's controls in place of Add property; zoomed in and out, the VoiceOver outline sits on each part; the Subjects and Links rotors still list the cards. (AC-4.1, AC-4.2, AC-4.3, AC-4.4, AC-4.5, AC-4.6, AC-4.7, AC-4.8)
5. The rings look as the sidebar's does at Regular and Wide, light and dark.

## 11. Risks and stop conditions

| Risk | Mitigation |
| --- | --- |
| The `FocusClaim` write lands a turn late from an AppKit first responder | `FocusClaim` writes twice by design; S19-27's AC-1.9 and Manual check 4 already land a `@FocusState` write from the cards; Manual check 1 |
| Moving the sidebar onto the modifier changes S19-25's behavior | T-5 carries its cases; Manual check 3 |

**Stop and report if:**

- A caller of `pvKeyboardCursor` needs a chain order other than the sidebar's shipped one.
- `.onKeyPress(.tab)` with `.control` on `EvidenceGraphContent` never fires with keyboard navigation on.
- With keyboard navigation on, the `FocusClaim` write of `.palette` from the canvas leaves the canvas first responder.
- VoiceOver does not move to a part element on `.focusedUIElementChanged`.
- The sidebar cannot keep a behavior of S19-25's on `pvKeyboardCursor` without a sidebar-only parameter.
- A row's menu target needs a rule `openRowMenu` does not have.

## 12. Open questions

None.

## 13. PR

**Title:** S19-19 — Regions and VoiceOver groups
**Body:** objective in one sentence; what shipped against each US; AC evidence; deviations from the plan; manual check; `Plan: docs/deployment-plan/spike-19/prs/S19-19-regions-voiceover.md`.
