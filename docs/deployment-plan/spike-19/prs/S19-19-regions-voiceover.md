# S19-19 — Regions and VoiceOver groups

**Status:** Landed in [#1345](https://github.com/Jake-Robins-Studios/provenencia/pull/1345) (2026-12-19)
**Spike / slice:** Spike 19 · Slice 5 — Keyboard
**Map row:** [`../deployment-plan.md`](../deployment-plan.md#pr-map)
**Brief:** — (no chrome change: focus regions, menu items and VoiceOver draw nothing; the toolbar's tool and the Citation the arrows reach draw the kit's `pvFocusRing`, as the sidebar row does since S19-25 (user, 2026-12-17, 2026-12-18))
**Board:** —
**Depends on:** S19-18 (landed [#1327](https://github.com/Jake-Robins-Studios/provenencia/pull/1327)), S19-06 (landed [#1223](https://github.com/Jake-Robins-Studios/provenencia/pull/1223)), S19-25 (landed [#1324](https://github.com/Jake-Robins-Studios/provenencia/pull/1324)), S19-27 (landed [#1333](https://github.com/Jake-Robins-Studios/provenencia/pull/1333))
**Blocks:** S19-21, S19-22
**Branch:** `s19-19-tab-leaves-cards` (the implementer creates it from `main`)
**Version bump:** minor (0.98.1 → 0.99.0; from main's version at implementation) — Tab, the Graph menu and VoiceOver work differently on the graph page ([`docs/versioning.md`](../../../versioning.md))
**Skills to load:** [`add-ui-component`](../../../../.agents/skills/add-ui-component/SKILL.md), [`add-localized-string`](../../../../.agents/skills/add-localized-string/SKILL.md), [`add-swift-test`](../../../../.agents/skills/add-swift-test/SKILL.md)
**Rules that bind:** `.cursor/rules/macos-client.mdc`, `.cursor/rules/macos-l10n.mdc`, `.cursor/rules/swift-tests.mdc`, `.cursor/rules/design-system-layers.mdc`
**Context:** [feature §7](../evidence-entry-on-cards.md#7-keyboard-and-voiceover); [keyboard regions § Settled](../keyboard-regions.md#settled-for-spike-19); [canvas README, Keys](../../../../macos/App/Features/GraphCanvas/README.md#keys); [S19-18](S19-18-tab-between-cards.md); the map's working rules on the canvas focus model, Tab, the Graph menu and keyboard regions
**Planned:** 2026-12-18 against `main` @ `95687aef0`, re-planned after #1342 closed (user, 2026-12-18)
**Review:** [`S19-19-regions-voiceover.review.md`](S19-19-regions-voiceover.review.md) — 2 rounds: Fits with changes / Ready with changes; To user answered (user, 2026-12-18)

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


**Landed note.** Where the code differs from this plan:
- D-8 amended during the ship: nothing writes `focus` when the canvas gains the keys (the `.gained` clear resigned the canvas on Go to Cards from a float). `escapeAfterGoToCardsFromAFloatKeepsTheCanvasKeys(selected:)` holds it.
- Row VoiceOver names are built once per card layout (`EvidenceCardLayout.spokenRows`, `EvidenceCardRowLayout.spokenNames(of:)`); `EvidenceCardSpokenRows` and `hitTargets`' `cardinalityByKey` are gone.
- `PVKeyboardCursor.Speech` (`.keys`, `.everyMove`): the sidebar keeps its shipped speech; a one-stop float's stop carries the ring's item as its VoiceOver value, and a Go to a float speaks the region then that item. Each float's entry and spoken item are declared once on its model (`paletteItems`, `paletteEntry`, `isPaletteDisabled`, `spokenTool`; `listEntry`, `spokenListItem`).
- Go to Cards with no resulting card focus (Keyboard navigation off, no cards) speaks the canvas's label.
- The toolbar draws from `paletteItems`; the painted Add property label follows `addPropertyName`; the Connect hairline is no longer dimmed with the cite tools.
- `listShowsRows` is read by `citationList(compact:)` and `goTo`, not by the cursor's entry (its selected-Citation fallback covers it).
- Renamed tests: `inputModeProjectsToolShiftAndSheet` → `inputModeProjectsToolAndSheet`, `controlTabLeavesTheCanvas` → `aControlTabLeavesTheCanvas`. T-1 and T-4 were written beside the change, not run red first.

## 1. Objective

With keyboard navigation on, the graph page's Tab stops run header, add-card toolbar (one stop, arrows inside), Citations control (its buttons, then its list as one stop), cards. Tab past the last card leaves the cards, as in any macOS view; Shift-Tab before the first goes back. A Graph menu jumps to the toolbar, the Citations or the cards. VoiceOver names the floats, reads a card as a group of its parts with each row's menu as its actions, and follows the ring.

**Why now.** Dogfood bar 9 and feature §7. A wrapping Tab plus a ⌃Tab move broke at every SwiftUI-to-canvas hand-off, so the user ended the wrap (user, 2026-12-18).

**What stays.** Keyboard navigation off; clicks, Return, Space, Escape and the arrows on the cards; Tab inside an opened card; ⌃Tab; ⌃`; the rotors and right-click menus.

## 2. User stories

Keyboard navigation is on unless an AC says off. S19-18's 3-card fixture (`EvidenceGraphFocusFixtures.swift`): John Henry Hale (rows Name, Birth date), Mary Ann Hale (row Age), 1880 census household, in Tab order; Artifact P1 with CIT-1, CIT-2, CIT-3, CIT-1 selected; the toolbar reads Person, Event, Place, Organization, Connect, Select.

**US-1.** As a keyboard researcher, Tab takes me through the cards and out again, so that the cards never trap the keyboard.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-1.1 | Household (last card) focused; Tab | The keys go to the next key view; no ring shows |
| AC-1.2 | John (first card) focused; Shift-Tab | The keys go to the Citations list |
| AC-1.3 | The Citations list holds the keys; Tab | The canvas holds the keys, John focused |
| AC-1.4 | The keys left by Tab after the household; Shift-Tab back | The household focused |
| AC-1.5 | Mary focused; ⌃` away and back; Tab to the cards | Mary focused |
| AC-1.6 | John opened (Return); Tab from his last part | His first part |
| AC-1.7 | Keyboard navigation off; the canvas holds the keys; Tab | The window's next view, as today |

**US-2.** As a keyboard researcher, I jump to the toolbar, the Citations or the cards from the Graph menu, so that I never walk every card.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-2.1 | Anywhere in the window; ⌥⌘1 | The toolbar has the keys, ring on its remembered tool (Person at first); VoiceOver says "Add cards" |
| AC-2.2 | ⌥⌘2 | The Citations list, ring on its remembered Citation; VoiceOver says "Citations" |
| AC-2.3 | A float has the keys; ⌥⌘3 | The canvas keeps the keys; the remembered card, else John |
| AC-2.4 | P1 lists no Citation; ⌥⌘2 | New Citation holds the keys |
| AC-2.5 | A Source with no Artifact (no Citations control) | Go to Citations is disabled |
| AC-2.6 | The graph's sheet is up, or another page shows | All three items are disabled; under the window's leave sheet a Go to does nothing |

**US-3.** As a keyboard researcher, I walk the toolbar with arrows so that it is one Tab stop.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-3.1 | Tab reaches the toolbar | One stop; ring on Person. Right, Right → Place; Left → Event |
| AC-3.2 | Ring on Event; Return, then Space | Event armed, then disarmed |
| AC-3.3 | Ring on Place; Tab | The keys leave the toolbar |
| AC-3.4 | Ring on Place; Tab away and Shift-Tab back | Ring on Place |
| AC-3.5 | Event armed, the toolbar holds the keys; Escape | Disarmed and the toolbar lets go of the keys, as today |

**US-4.** As a keyboard researcher, I walk the Citations with arrows and pick one so that the list is one Tab stop.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-4.1 | Enter the list; Down | Ring on CIT-2; CIT-1 still selected |
| AC-4.2 | Ring on CIT-2; Return (or Space) | CIT-2 selected, ring stays; VoiceOver says it is selected |
| AC-4.3 | Ring on CIT-3, not selected; Tab away and Shift-Tab back | Ring on CIT-3 |
| AC-4.4 | Ring on CIT-3; CIT-3 deleted; enter the list | Ring on the selected Citation |
| AC-4.5 | Tab through the expanded control | Its buttons each a stop, the list one stop |

**US-5.** As a VoiceOver user, I hear the page's regions and a card's parts so that I can work the graph without sight.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-5.1 | VoiceOver on the page | Groups "Add cards", "Citations", and the canvas named as today ("Evidence graph") |
| AC-5.2 | Interact with John's card | Children by spoken name (D-13): "Edit label and description", "Name, John Henry Hale", Birth date, Add property, `deleteActionName`, `footerActionName` |
| AC-5.3 | A row competing on a one-value Property | Its name ends with the "one of N values" note |
| AC-5.4 | The Name row's VoiceOver actions | Edit, Move to Citation…, Delete…; Delete… opens Delete Impact through the click's guards |
| AC-5.5 | A connection whose type has a term; its sentence's actions | Edit, Move to Citation…; with no term, Move to Citation… only |
| AC-5.6 | John's card group's own actions | The same names less the rows, in the same order; no "Edit property" |
| AC-5.7 | Tab to Mary; Return; Tab | The VoiceOver cursor moves to Mary's card, then to her Age row |
| AC-5.8 | Add property open on John | Children: Edit, the two rows, the open row's controls, Delete, Promote |

**US-6.** As a researcher, holding Shift on its own lights nothing, so that Shift-Tab and Shift-arrows do not arm Select (user, 2026-12-18).

| AC | Given / when | Then |
| --- | --- | --- |
| AC-6.1 | The canvas holds the keys; press and hold Shift, or Shift-Tab | Select is not lit or engaged |
| AC-6.2 | Shift held at a drag's mouse-down | The drag selects; the tooltip reads "Shift-drag to select" |

## 3. Scope

| In | Covered by |
| --- | --- |
| Tab leaves the cards at either end (D-1, D-2) | STEP-1; AC-1.1 to AC-1.7 |
| The floats before the cards in Tab order (D-3) | STEP-1, STEP-5; AC-1.2, AC-1.3 |
| A Graph menu with Go to Add Cards, Go to Citations, Go to Cards (D-5 to D-7) | STEP-5; AC-2.1 to AC-2.6 |
| The kit's one-stop cursor, the sidebar on it (D-8) | STEP-2 |
| The toolbar as one stop, remembered (D-9); Shift only for its drag (D-16) | STEP-3; AC-3.1 to AC-3.5, AC-6.1, AC-6.2 |
| The Citations list as one stop, remembered (D-10) | STEP-4; AC-4.1 to AC-4.5 |
| The two floats as named regions (D-11) | STEP-3, STEP-4; AC-5.1 |
| A card's parts as VoiceOver children with their menus as actions; VoiceOver follows the ring (D-12 to D-15) | STEP-6; AC-5.2 to AC-5.8 |
| Render work counted per graph and bounded (D-17) | STEP-7 |

| Out | Home |
| --- | --- |
| Any ⌃Tab move between the page's parts | not planned (user, 2026-12-18): ⌃Tab keeps its macOS meaning |
| Tab cycling inside the page | not planned: one key view loop per window (user, 2026-12-18) |
| The Graph menu's other commands (add each kind, Connect, New Citation, Next and Previous Citation, Show / Hide Citations, Delete, Select All) | S19-22 |
| Placing and connecting from the keyboard | S19-21 |
| Arrows that move the focused card | S19-20 |
| Remembering which of the Citations control's buttons last had the keys | not planned (D-10) |
| Cards as real focusable views | not planned (user, 2026-12-18) |
| `GraphCanvasFocus.wrapped`'s access, `handleKey`'s shape, `+Selection`'s Escape rule | not this PR (unchanged) |

## 4. Current state

| Area | Where | Today |
| --- | --- | --- |
| Tab rule | `Features/GraphCanvas/GraphCanvasFocus.swift` `step(_:order:parts:activated:)`, `arrive(_:order:)`; state `itemID`, `itemIndex`, `partID`, `partIndex` | Items wrap (S19-18 D-8) |
| Tab to the host | `GraphCanvasDocumentView.swift` `doCommand(by:)`, `keyDown(with:)`, `becomeFirstResponder()` | An unhandled Tab goes to `selectNextKeyView` / `selectPreviousKeyView`; `keyDown` forwards ⌃Tab there |
| Card focus | `EvidenceGraphModel+CardFocus.swift` `stepCardFocus(_:)`, `keysChanged(_:)` | True whenever a card exists; bumps `focusRevealRequest` on a move |
| Page layout | `EvidenceGraphView.swift` `EvidenceGraphContent.canvasPane`, `handleKey` | ZStack: canvas, palette `HStack`, notices, legend; `EvidenceGraphCitationsHost` an `.overlay`. Tab order: header, cards, toolbar, Citations. `paletteHasFocus: focus != nil` |
| Host → canvas | `GraphCanvasScrollView.swift` `GraphCanvasViewportController`; `EvidenceGraphDocument.swift` `.onChange(of: model.focusRevealRequest)` | `center`, `reveal`; nothing hands over the keys |
| Menu moves the keys | `Features/Workspace/WorkspaceRegion.swift` `WorkspaceRegionCoordinator`, `WorkspaceRegionNavigator.begin` | Generation request, `FocusClaim`, nothing while `leaveCheck.showsSheet`, speaks the region |
| Menus | `macos/App/App/ProvenenciaApp.swift` `commands` | No Graph menu; Sign Out and Close Project disabled from `@Observable` reads |
| Shift | `GraphCanvasDocumentView` `installShiftTracking()`; `GraphCanvasPointerController.setShiftHeld` | A held Shift lights Select |
| One-stop cursor | `WorkspaceSidebar.swift` `navContainer`, `handleKey(_:)`; `PVSidebarNav.entryRow(rowIDs:selection:)` | The only copy |
| Toolbar | `EvidenceGraphPalette.swift` `paletteTool(…)`, `EvidenceGraphFocus`; `EvidenceGraphModel+Tools.swift` `toggleArm(_:)`, `toggleConnect()`, `toggleSelect()` | Every tool a stop |
| Citations | `EvidenceGraphCitationsControl.swift`; `EvidenceGraphCitationsModel.swift` `selectCitation(_:onArtifact:)`, `listedCitationsHandle` (`.citationsByArtifact`) | Every Citation a stop; the control reads the handle itself |
| Card VoiceOver | `EvidenceCardView.swift` `applyAccessibility()`; `EvidenceCanvasCard.swift` `namedActions(for:)`; `EvidenceGraphModel+CardActions.swift` `openRowMenu(_:)` | One element per card; a hand-kept action list |
| Parts | `EvidenceCardPart.swift`; `GraphCanvasHitTarget.swift`; `EvidenceGraphDocument.publishHitTargets()` | No spoken names |
| Project | `macos/Provenencia.xcodeproj` | Synchronized folders: new files need no project edit |

**Reference.** Branch `s19-19-regions-voiceover` (closed #1342) holds reviewed code for most of this, mixed with a ⌃Tab move this plan drops; §7 says how to use it.

## 5. Decisions

| ID | Decision | Why | Rejected |
| --- | --- | --- | --- |
| D-1 | Tab past the last card and Shift-Tab before the first leave the cards: `GraphCanvasFocus.step` at item level sets the focus to `GraphCanvasFocus()` (no item, index 0, no part) and returns false; `stepCardFocus` bumps no reveal; `doCommand` follows the key view loop. An opened card's parts still wrap (user, 2026-12-18). | Every macOS view lets Tab out | Wrapping with a ⌃Tab move |
| D-2 | `arrive` is unchanged: the kept focus, else the first card (`.next`) or the last (`.previous`). Only D-1's exit clears the focus. | AC-1.4, AC-1.5 | — |
| D-3 | Tab order: header, toolbar, Citations control, cards, notices. In `canvasPane`'s `ZStack` the palette `HStack`, then `EvidenceGraphCitationsHost`, are declared before `GraphCanvasScrollView`, each `.zIndex(1)`. The host view is unchanged but for `focus:`, its `.onChange`s included; it moves from `.overlay` into the `ZStack`, which proposes it the same full size. | SwiftUI followed declaration order on #1342 | A `nextKeyView` override, which SwiftUI rebuilds |
| D-4 | No ⌃Tab move between the page's parts; `keyDown` keeps forwarding ⌃Tab to the key view loop, as on `main`. Only the loop and D-7 move the keys between the floats and the cards. | Each extra hand-off raced | — |
| D-5 | A Graph menu, `EvidenceGraphCommands` after View: Go to Add Cards ⌥⌘1, Go to Citations ⌥⌘2, Go to Cards ⌥⌘3 ([feature §7 keys](../evidence-entry-on-cards.md#7-keyboard-and-voiceover)). S19-22 adds its commands here. | Feature §7 leaves ⌥⌘ digits free | ⌃1–⌃3 (Spaces) |
| D-6 | The page publishes `.focusedSceneValue(\.evidenceGraph, model)`; `EvidenceGraphCommands` reads `@FocusedValue(\.evidenceGraph)` and disables each item by `model.canGoTo(_:)`, or with no value. No view body reads a `@FocusedValue`. | Working rule "Every graph shortcut is a Graph menu item first"; a per-render value looped #1342 | A closure value |
| D-7 | `goTo(_:)` resolves the landing in the model (`.citations` → the list when `citations.listShowsRows`, else New Citation) and writes `goToRequest`. `EvidenceGraphContent` carries out `.focus` with `FocusClaim.claim(write:isDone:settled:)` on `$focus`, then posts the region's name (`addCardsRegion`, `citationsTitle`) as Next Region does. `EvidenceGraphDocument` carries out `.cards` as it does `focusRevealRequest`: `viewport?.takeKeys(arrival: .next)`; VoiceOver follows the ring (D-15). Neither acts while `leaveCheck.showsSheet`, as `WorkspaceRegionNavigator.begin`. A Go to never writes `focus = nil`. | `WorkspaceRegionCoordinator`'s rules; one host-to-canvas handle | `focus = nil` then `takeKeys` (raced); a request parameter on the representable |
| D-8 | Nothing writes `focus` when the canvas gains the keys: SwiftUI's focus follows the key view on its own (user's real-app check, 2026-12-19). Escape and Disarm keep their clears. `handleKey` passes `paletteHasFocus: focus == .palette`. | A `focus` write after the canvas holds the keys resigns the canvas and leaves the window first responder | A clear on `.gained`; a clear before `takeKeys` |
| D-9 | The one-stop cursor is the kit's `pvKeyboardCursor`; the sidebar moves onto it unchanged, keeping its rank-0 mark. | The third copy of S19-25's stack | — |
| D-10 | The toolbar is one `pvKeyboardCursor(axis: .horizontal)` stop over `EvidenceGraphTool.paletteOrder(kinds:)`; a press is `toggle(_:)`, which sets `paletteCursor`; `isEnabled(_:)` says whether a tool can arm. | One tool vocabulary | A palette item enum |
| D-11 | The Citations list is one cursor stop remembering `listCursor`, set by `selectCitation`; its buttons stay ordinary stops; Activate selects and says so (user, 2026-12-18). | Feature §7 | A remembered stop per button |
| D-12 | The toolbar is `pvFocusRegion(L10n.EvidenceGraph.addCardsRegion)`, the Citations control `pvFocusRegion(L10n.EvidenceGraph.citationsTitle)`. | S19-27 D-9 | — |
| D-13 | A part declares its name (`EvidenceCardPart.name`), resolved by `EvidenceGraphText.spoken(_:cardID:layout:availability:)`; a row's name is built once with its card's layout (`EvidenceCardLayout.spokenRows`). | Declared once | — |
| D-14 | VoiceOver children come from the hit targets (`GraphCanvasActionTarget.accessibilityLabel`, `isItemAction`, `isStop`), rebuilt per item only when its target changed. Row and sentence actions are `EvidenceRowMenu.items` for `menuTarget(subjectID:actionID:)`, run by `performMenuAction(subjectID:target:actionID:)`; live controls stand in their part (`GraphCanvasLive.standsIn`). | One parts list, one menu rule | — |
| D-15 | `GraphCanvasItemView.accessibilityFocus` follows `card.state.focus` and posts `.focusedUIElementChanged`; `accessibilityFocusedUIElement` returns `NSObject?` on the main actor. | The ring's own source | — |
| D-16 | Shift engages Select only when held at a drag's mouse-down; no held-Shift tracking; tooltip "Shift-drag to select" (user, 2026-12-18). | A held Shift lit Select | — |
| D-17 | Render counts are per graph: `EvidenceGraphRenderCounts`, a `@MainActor` class each model owns (`@ObservationIgnored`), plus the item layer's `elementsApplied`. | Parallel suites polluted a global count | A static counter |
| D-18 | Hosted tests set `document.keyboardNavigation = { true }`; stops only keyboard navigation makes key views are the Manual check. | S19-25 D-11 | — |

**Rules this plan bends.**

| Rule | This plan | Answer |
| --- | --- | --- |
| [`add-workspace-location`](../../../../.agents/skills/add-workspace-location/SKILL.md) "Do not": do not disable ⌘[ / ⌘] in `ProvenenciaApp.commands`, "Scene commands often freeze the first `.disabled` state" | D-6 disables the Go to items from `@Observable` reads | Accepted (user, 2026-12-18). STEP-8 rewrites the line: disable a Scene item only from an `@Observable` or focused-value read (Sign Out, Close Project, the Graph menu); Back / Forward stay enabled |

## 6. Design

### Codebase fit

| New *(this PR adds)* | Kind | Closest existing | Why not reuse or extend it |
| --- | --- | --- | --- |
| `Features/EvidenceGraph/EvidenceGraphFocus.swift` *(new)*: `EvidenceGraphFocus` (moved from the palette file; cases `palette`, `citationList`, `newCitation`), `enum EvidenceGraphGoTo { case palette, citations, cards }`, `struct EvidenceGraphGoToRequest: Equatable { enum Landing: Equatable { case focus(EvidenceGraphFocus), cards }; let landing: Landing; let generation: Int }` | enums, struct | `WorkspaceRegionCoordinator.Request`, `PVRegionEntry` | The working rule has page commands read the page's model through a focused scene value; the window's coordinator knows no page |
| `EvidenceGraphModel`: `private(set) var goToRequest: EvidenceGraphGoToRequest?`, `func goTo(_ target: EvidenceGraphGoTo)`, `func canGoTo(_ target: EvidenceGraphGoTo) -> Bool` (`sheet == nil`; `.citations` also `!citations.artifactRows.isEmpty`) | funcs | `focusRevealRequest` | D-6, D-7 |
| `Features/EvidenceGraph/EvidenceGraphCommands.swift` *(new)*: `struct EvidenceGraphCommands: Commands`; `private struct EvidenceGraphFocusedKey: FocusedValueKey { typealias Value = EvidenceGraphModel }`, `extension FocusedValues { var evidenceGraph: EvidenceGraphModel? }` | menu, key | `GraphCanvasKitGalleryCommands`; `ConclusionSectionsFocusedKey` | D-5, D-6 |
| `GraphCanvasViewportController.takeKeys(arrival: GraphCanvasFocus.Step?)`; `GraphCanvasDocumentView.takeKeys(arrival:)`; `GraphCanvasKeysChange.init(arrival:navigation:)` | funcs | `center`, `reveal`; `takeKeysIfNobodyHas()` | That never takes the keys from another view |
| `PVKeyboardCursor.swift`, `PVKeyboardCursorTests.swift` | kit modifier, suite | `WorkspaceSidebar.navContainer` | D-9 |
| `EvidenceGraphTool.paletteOrder`, `paletteItem`; `EvidenceGraphModel.toggle(_:)`, `paletteCursor`, `isEnabled(_:)`; `EvidenceGraphCitationsModel.listCursor`; `EvidenceGraphCitationsModel.listShowsRows: Bool` (`listedCitationsHandle?.value` non-empty), read by `citationList(compact:)`, the cursor's entry and `goTo` | funcs | the three toggles; the control's own read of `listedCitationsHandle` | D-7, D-10, D-11 |
| VoiceOver: `EvidenceCardPartName`, `EvidenceCardLayout.spokenRows`, `GraphCanvasAccessibility.swift`, `GraphCanvasLive.standsIn`, `GraphCanvasItemLayer.hitTargetsChanged(_:)`, `menuTarget`, `performMenuAction` | types, funcs | `EvidenceCardPart.help` | D-13 to D-15 |
| `EvidenceGraphRenderCounts.swift` | class (debug counts) | — | D-17 |

**Deletes.** `PVSidebarNav.entryRow` and its test; the sidebar's hand-written container, `handleKey(_:)` and `onChange`s; `toggleArm(_:)`, `toggleConnect()`, `toggleSelect()`; `EvidenceGraphFocus.tool`, `.toolConnect`, `.toolSelect`; each tool's `.focused` and Escape handler; the Citations control's hand-written group; `openRowMenu`'s inline rule; `EvidenceCanvasCardContent.namedActions(for:)`, `accessibilityActions(for:)`, `addPropertyActionName(_:)`; `EvidenceCardView`'s `actions:` parameter; `L10n.EvidenceGraph.editPropertyAccessibility`, `citedRowEditHint`; the shift tracking (`installShiftTracking`, `removeShiftTracking`, `reportedShift`, `setShiftHeld`, `setShiftSelectHeld`); `EvidenceCitedPropertyMarks.accessibilityLabel`; `GraphCanvasFocusTests`' wrap cases.
**Next adds.** S19-22 adds items and `canGoTo`-style rules to `EvidenceGraphCommands` and the model; a host-to-canvas command is a `GraphCanvasViewportController` method. S19-21 arms from `paletteCursor`.

### Reach

Tab out of the cards → the next key view; the ring clears with `canvasHasKeys` false. A Go to works from any key view (T-3); Go to Cards with no card leaves the canvas holding the keys, no focus. A remembered tool now disabled, or Citation deleted → `PVKeyboardCursor.entry` gives the first enabled / the selected.

### Scale

At the 110-Subject Source a publish rebuilds elements only for changed cards (D-14); a drag renders the page a bounded number of times (T-11).

### Edges

A deleted focused card resolves to the one at its place before D-1 judges the edge (`resolved`, as today). Before the graph's queries load the toolbar and cards items stay on; a Go to written before the page's views mount is dropped, not replayed, since both carry it out with a non-`initial` `.onChange` (T-8). Real data / Untrusted size: none.

### Schema / Go core / FFI

None — Swift only.

### Strings

New under `L10n.EvidenceGraph` (keys `evidenceGraph.menu.*`): `menuTitle` = "Graph", `goToAddCards` = "Go to Add Cards", `goToCitations` = "Go to Citations", `goToCards` = "Go to Cards"; `addCardsRegion` = "Add cards"; `citationSelectedSpoken` = "selected" (the cursor speaks through its caller's `spoken:`). Changed: Select's tooltip → "Shift-drag to select". Removed: `editPropertyAccessibility`, `citedRowEditHint`.

## 7. Steps

**Build on `main`; the branch is reference only.** **Take** (`git checkout s19-19-regions-voiceover -- <path>`) only the files a Step lists: none holds an excluded symbol, and a file a later Step takes holds the earlier Step's change too. **Write** everything else from the Step and §5, reading `git diff main s19-19-regions-voiceover -- <path>`; never apply it. Never bring across: `EvidenceGraphPageSection*`, `EvidenceGraphSectionRequest`, `sectionRequest`, `moveSection*`, `EvidenceGraphSectionMove`, `EvidenceGraphMoveInputs`, `evidenceGraphFloatSection`, `evidenceGraphSectionMove`, `cardsArrival`, `GraphCanvasKey.controlTab` / `.controlBackTab`, the canvas's `performKeyEquivalent`, the branch's `GraphCommands` and `L10n.Graph`, `GraphCanvasKeysRequest` / `keysRequest`, the removal of `keyDown`'s ⌃Tab forwarding, `GraphCanvasFocus.wrapped` made non-private, and the branch's project file.

**STEP-1 — Tab leaves the cards; the floats first**
Files: `GraphCanvasFocus.swift`, `EvidenceGraphModel+CardFocus.swift`, `EvidenceGraphView.swift`, `GraphCanvasFocusTests.swift`, `EvidenceGraphCardFocusTests.swift`, `EvidenceGraphKeyRoutingHostedTests.swift`. Skill: `add-swift-test`.
Do: D-1, D-2, D-3. Write T-1, T-2, T-4 first; see T-1 and T-4 fail on the wrap. In `EvidenceGraphCardFocusTests` `tabVisitsTheCardsInReadingOrderAndWrapsWithoutSelecting` becomes `tabVisitsTheCardsInReadingOrderWithoutSelecting`: the fourth Tab returns false, item nil.
Check: `scripts/test.sh swift -only-testing:ProvenenciaTests/GraphCanvasFocusTests -only-testing:ProvenenciaTests/EvidenceGraphCardFocusTests -only-testing:ProvenenciaTests/EvidenceGraphKeyRoutingHostedTests` passes.

**STEP-2 — The kit's one-stop cursor; the sidebar on it**
Take: `PVKeyboardCursor.swift`, `PVKeyboardCursorTests.swift`, `PVSidebarNav.swift`, `PVSidebarNavTests.swift`, `WorkspaceSidebar.swift`, `macos/App/DesignSystem/README.md`. Skill: `add-ui-component`.
Do: D-9.
Check: `-only-testing:ProvenenciaTests/PVKeyboardCursorTests -only-testing:ProvenenciaTests/PVSidebarNavTests` pass (T-5).

**STEP-3 — The toolbar as one stop; Shift only for its drag**
Take: `EvidenceGraphTool.swift`, `EvidenceGraphPalette.swift` (then move `EvidenceGraphFocus` into the new `EvidenceGraphFocus.swift`), `EvidenceGraphModel+Tools.swift`, `EvidenceCanvasInputMode.swift`, `EvidenceGraphModel+Selection.swift`, `GraphCanvasPointerHitTestingTests.swift`. Write: `EvidenceGraphModel.swift` (`paletteCursor`; no `shiftSelectHeld`), `EvidenceGraphDocument.swift` and `GraphCanvasPointerController.swift` (no shift relay), `GraphCanvasDocumentView.swift` (no shift tracking), `EvidenceGraphView.swift` (D-8's `paletteHasFocus`), `addCardsRegion` and the tooltip in `L10n.swift` / xcstrings; in `EvidenceGraphModelTests.swift` add `paletteOrderIsKindsThenConnectThenSelect`, `toggleSetsTheToolbarCursor`, `aToggleWithNoArtifactArmsNothing`, `aCiteToolIsDisabledWithoutCanCite`, delete `shiftEngagesSelectWithoutArmingIt`, move callers to `toggle(_:)`, and expect `toolSelectHelp` to read "Shift-drag to select"; in the hosted suite add `holdingShiftDoesNotEngageSelect`.
Do: D-10, D-12, D-16.
Check: `-only-testing:ProvenenciaTests/EvidenceGraphModelTests -only-testing:ProvenenciaTests/EvidenceGraphKeyRoutingHostedTests -only-testing:ProvenenciaTests/GraphCanvasPointerHitTestingTests` pass (T-6, T-9).

**STEP-4 — The Citations list as one stop**
Take: `EvidenceGraphCitationsTests.swift`. Write: `EvidenceGraphCitationsModel.swift` as the branch's plus `listShowsRows`; `EvidenceGraphCitationsControl.swift` as the branch's, less its `.focusedValue(\.evidenceGraphFloatSection, .citations)` line, with `citationList(compact:)` and the cursor's entry reading `listShowsRows`; `EvidenceGraphView.swift` (the `$focus` binding to the host); `citationSelectedSpoken`.
Do: D-11, D-12.
Check: `-only-testing:ProvenenciaTests/EvidenceGraphCitationsTests` passes (T-7).

**STEP-5 — The Graph menu's Go to items**
Write: `EvidenceGraphFocus.swift` (the Go to types), `EvidenceGraphCommands.swift` *(new)*, `ProvenenciaApp.swift` (lists `EvidenceGraphCommands()` as it lists the gallery), `EvidenceGraphModel.swift`, `EvidenceGraphView.swift` (the focused scene value; the `.focus` landing; no `focus` write on `.gained`, D-8), `EvidenceGraphDocument.swift` (the `.cards` landing), `GraphCanvasScrollView.swift` (`GraphCanvasViewportController.takeKeys(arrival:)`), `GraphCanvasDocumentView.swift` (`takeKeys(arrival:)`, as the branch's; main's `keyDown` stays), `GraphCanvasKey.swift` (`init(arrival:navigation:)`), the menu strings.
Do: D-5 to D-8.
Check: `-only-testing:ProvenenciaTests/EvidenceGraphCardFocusTests -only-testing:ProvenenciaTests/EvidenceGraphKeyRoutingHostedTests` pass (T-3, T-8).

**STEP-6 — A card's parts to VoiceOver**
Take: `EvidenceCardPart.swift`, `EvidenceCardPartLayouts.swift`, `EvidenceSubjectCard.swift`, `EvidenceBridgeCard.swift`, `EvidenceCardText.swift`, `EvidenceCitedPropertyMarks.swift`, `EvidenceGraphModel+CardActions.swift`, `EvidenceCanvasCard.swift`, `EvidenceCardView.swift`, `GraphCanvasAccessibility.swift`, `GraphCanvasHitTarget.swift`, `GraphCanvasItemView.swift`, `GraphCanvasPointerController.swift`, and the tests `EvidenceCitedPropertyMarksTests.swift`, `GraphCanvasItemLayerTests.swift`, `GraphCanvasItemViewTests.swift`, `EvidenceCardLayoutTests.swift`, `EvidenceCardLiveRowHostedTests.swift`, `GraphCanvasEdgeGeometryTests.swift`. Write: `GraphCanvasItemLayer.swift` (as the branch's, less `elementsApplied`), `GraphCanvasDocumentView.swift` (`accessibilityFocusedUIElement`, the hit-target wiring), `EvidenceGraphDocument.swift` (`publishHitTargets` to the layer); in `EvidenceGraphModelTests.swift` the branch's `menuTargetMatchesTheRightClickRule`, `aBridgesPartsDeclareTheirSpokenNames`, `aCompetingRowSpeaksItsNote`, `aRowMenuActionForAGoneRowDoesNothing`, deleting `unpromoteVoiceOverActionFollowsFooterAction` and `aBridgesVoiceOverActions`; the branch's VoiceOver cases in `EvidenceGraphCardFocusTests.swift` and the hosted suite.
Do: D-13 to D-15.
Check: `-only-testing:ProvenenciaTests/EvidenceGraphModelTests -only-testing:ProvenenciaTests/EvidenceGraphCardFocusTests -only-testing:ProvenenciaTests/EvidenceCitedPropertyMarksTests -only-testing:ProvenenciaTests/GraphCanvasItemLayerTests -only-testing:ProvenenciaTests/GraphCanvasItemViewTests -only-testing:ProvenenciaTests/EvidenceGraphKeyRoutingHostedTests` pass (T-10).

**STEP-7 — Render counts**
Take: `EvidenceGraphRenderCounts.swift`. Write: the model's `renderCounts`, the bumps in `EvidenceGraphContent.body`, `EvidenceGraphDocument`'s body and `publishHitTargets`, the item layer's `elementsApplied`, T-11.
Do: D-17.
Check: `-only-testing:ProvenenciaTests/EvidenceGraphKeyRoutingHostedTests` passes (T-11); `scripts/lint.sh` prints `lint: PASS`.

**STEP-8 — Docs**
Files: `macos/App/Features/GraphCanvas/README.md` (the `GraphCanvasFocus` row's "wrapping" at line 23; Keys: Tab leaves at the ends, `takeKeys`; VoiceOver children), `GraphCanvasFocus.swift`'s `step` doc comment (items no longer wrap), `macos/App/Features/GraphCanvas/Kit/README.md`, `docs/macos-client-patterns.md` ("Keyboard regions": `pvKeyboardCursor`; the Graph menu reads the page's model through a focused scene value), `.agents/skills/add-workspace-location/SKILL.md` (the Rules-this-plan-bends line), `docs/ideas/graph-canvas-second-host.md`, `docs/deployment-plan/spike-19/completed.md`, `deployment-plan.md` (map row), this plan.
Do: per the Definition of done.
Check: links resolve; `python3 scripts/check-plan-docs.py docs/deployment-plan/spike-19/prs/S19-19-regions-voiceover.md` reports no errors.

Commits: one per behavior. The subject is one full imperative sentence that says what changed for the researcher, ending in a period ("Let Tab leave the cards after the last one, as in any Mac view."). No WIP commits.

## 8. Tests

| ID | Layer | File · test | Case: input → expected | Covers |
| --- | --- | --- | --- | --- |
| T-1 | Swift | `GraphCanvasFocusTests` `tabLeavesAtTheEnds` *(new; the wrap cases go)* | Order a,b,c; focus c, `.next` → false, `itemID` nil; focus a, `.previous` → false, `itemID` nil; focus a, `.next` → b; an opened item's last part, `.next` → its first part | AC-1.1, AC-1.2, AC-1.6, D-1 |
| T-2 | Swift | `EvidenceGraphCardFocusTests` `aTabExitClearsTheFocusAndOthersKeepIt` *(new)* | Household focused, `stepCardFocus(.next)` false, `resolvedCardFocus.item` nil, `focusRevealRequest` unchanged; then `keysChanged(.gained(arrival: .previous))` → household. Mary focused, `.lost` then `.gained(arrival: .next)` → Mary | AC-1.4, AC-1.5, D-2 |
| T-3 | Swift | `EvidenceGraphKeyRoutingHostedTests` `goToCardsFromAFloatKeepsTheCanvasKeys`, `aForwardArrivalAfterTheCitationsFocusesTheFirstCard` *(new)* | `model.goTo(.palette)`, settle: first responder neither the window nor the document; `model.goTo(.cards)`, settle, then 10 main-queue turns → `window.firstResponder === document`, `canvasHasKeys`, John focused; then `model.goTo(.palette)`, settle → first responder neither the window nor the document. `model.goTo(.citations)`, settle, then the arrival the loop makes, `keysChanged(.gained(arrival: .next))` → John focused (the rig's `selectNextKeyView` never brings the keys in going forward; the loop order is Manual check 1) | AC-1.3, AC-2.3, D-7, D-8 |
| T-4 | Swift | same suite `tabFromTheLastCardLeavesTheCanvas` *(new)* | Household focused; press Tab → the document is not first responder; `resolvedCardFocus.item` nil | AC-1.1, D-1 |
| T-5 | Swift | `PVKeyboardCursorTests`, `PVSidebarNavTests` (taken) | As on the branch | AC-3.1, AC-4.4, D-9 |
| T-6 | Swift | `EvidenceGraphModelTests` the four STEP-3 tests | As on the branch | AC-3.2, AC-3.4, D-10 |
| T-7 | Swift | `EvidenceGraphCitationsTests` `selectingSetsTheListCursor` (taken) | `selectCitation(CIT-2)` → `listCursor` CIT-2 | AC-4.2, AC-4.3, D-11 |
| T-8 | Swift | `EvidenceGraphCardFocusTests` `goToAsksForEachTarget` *(new)* | `goTo(.palette)` → landing `.focus(.palette)`, generation 1; again → 2; `goTo(.citations)` → `.focus(.citationList)`; with an empty `citationsByArtifact` value for P1 → `.focus(.newCitation)`; `goTo(.cards)` → `.cards`. `canGoTo`: all true; a sheet → all false; no Artifact rows → `.citations` false; before the graph's queries load → `.palette`, `.cards` true, `.citations` false | AC-2.1, AC-2.2, AC-2.4, AC-2.5, AC-2.6, D-6, D-7 |
| T-9 | Swift | `EvidenceGraphKeyRoutingHostedTests` `holdingShiftDoesNotEngageSelect` | As on the branch | AC-6.1, AC-6.2, D-16 |
| T-10 | Swift | the branch's `partsDeclareTheirSpokenNames`, `aCardsChildrenCarryTheMenuActions`, `theCanvasReportsItsFocusedPart`, `theOpenRowsControlsStandInTheirPartsPlace`, `aKeysRequestReportsOneGain` (rewritten on `viewport.takeKeys`), `aRowMenuActionForAGoneRowDoesNothing`, `childrenFollowTheActionTargets`, `accessibilityFocusMarksOneElement`, `aCompetingRowSpeaksItsNote`, `aMultipleValuedPropertyCountsNoConflict` | As on the branch | AC-5.2, AC-5.3, AC-5.4, AC-5.5, AC-5.6, AC-5.7, AC-5.8, D-13, D-14, D-15 |
| T-11 | Swift | `EvidenceGraphKeyRoutingHostedTests` `aDragDoesNotRerenderThePagePerMove`, `savingAPropertyRerendersThePageAFewTimes` | Idle 40 turns → page body ≤ 1; a 40-move drag → page body ≤ 4, document body ≤ 8, publishes ≤ 4, spoken names ≤ 32, element rebuilds ≤ 6 | D-6, D-17 |

Must stay green: everything `scripts/gate.sh` runs. Most likely to break: `EvidenceGraphKeyRoutingHostedTests`, `EvidenceGraphModelTests`, `PVSidebarNavTests`, `GraphCanvasFocusTests`.

## 9. Definition of done

```
- [ ] Every AC in §2 is true: test name or manual check line for each
- [ ] Every T-# in §8 exists and passes
- [ ] scripts/lint.sh prints lint: PASS before the implementer reports; the orchestrator's gate.sh --no-perf run, beside review, prints gate: PASS (no perf) (gofmt, go vet, go test, go-verify, Xcode tests with no Swift warning, catalog and plan-doc checks); the orchestrator's one full run on the head merged with main prints gate: PASS (perf.sh runs `go-perf` and `swift-perf` by what the branch changes (`scripts/perf.sh --help`))
- [ ] No Out line was implemented; no code outside §4 / §6 was refactored
- [ ] New user-facing copy is in L10n + Localizable.xcstrings; no stale strings left
- [ ] Sweep: each renamed or deleted name `rg`'d by its old, qualified name across `.agents/`, `.cursor/rules/`, `docs/*.md` and `L10n.swift` with no hit left, and "wrap" `rg`'d in `macos/App/Features/GraphCanvas` with only the parts' wrap left; `scripts/check-guidance-names.py` passes (lint.sh runs it)
- [ ] `rg -n "EvidenceGraphPageSection|EvidenceGraphSectionRequest|sectionRequest|moveSection|EvidenceGraphSectionMove|EvidenceGraphMoveInputs|evidenceGraphFloatSection|evidenceGraphSectionMove|cardsArrival|controlTab|controlBackTab|GraphCanvasKeysRequest|keysRequest|L10n\.Graph\." macos` prints nothing
- [ ] Every row of **Rules this plan bends** has the user's answer, and its rule is updated
- [ ] UI matches the brief inventory; no new kit primitive unless the brief marks it New — no brief; `pvKeyboardCursor` draws nothing and lifts the sidebar's shipped behavior (D-9)
- [ ] Version bump as the header says (VERSION, core/version.go, MARKETING_VERSION together): minor from main's version at implementation
- [ ] This plan: Status → Landed in #N (date); a Landed note lists every difference from the plan
- [ ] deployment-plan.md: map row status; completed.md: one short paragraph of what shipped
- [ ] Brief moved to spike-N/design/archive/ and spike-N/design/README.md updated (if gated) — not gated
- [ ] Domain doc updated: the docs of STEP-8
- [ ] PR description: what shipped, AC evidence, deviations, the manual check for the user
```

## 10. Manual check

The user runs these; the implementer lists them in the PR description. On a Mac with System Settings → Keyboard → Keyboard navigation on, a Source with two Artifacts, one with three Citations, and the 110-Subject Source.

1. ⌃` to the page. Tab: the toolbar (ring on Person), the Citations buttons, its list, the first card. After the last card Tab leaves the page; Shift-Tab returns to it. Shift-Tab from the first card: the Citations list. On the 110-Subject Source the toolbar is one Tab from the header. (AC-1.1, AC-1.2, AC-1.3, AC-1.4, AC-4.5)
2. Focus Mary, ⌃` away and back, Tab to the cards: Mary. Return into John, Tab past his last part: his first. ⌃Tab from a card: the next view, as before. (AC-1.5, AC-1.6)
3. From the sidebar: ⌥⌘1 → toolbar ring; Right, Right → Place; Return arms it, Return disarms; ⌥⌘2 → the selected Citation; Down, Down, Return picks it; ⌥⌘3 → back on the card, and it stays. Graph → Go to Citations disabled on a Source with no Artifact; all three off on other pages and under the graph's sheet, and on again when it closes; ⌥⌘1 under the leave sheet does nothing. Arm Event, Escape: disarmed. Tab from the toolbar leaves it at once. (AC-2.1, AC-2.2, AC-2.3, AC-2.4, AC-2.5, AC-2.6, AC-3.1, AC-3.2, AC-3.3, AC-3.4, AC-3.5, AC-4.1, AC-4.2, AC-4.3, AC-4.4)
4. Hold Shift alone, then Shift-Tab, on the canvas: Select does not light; a Shift-drag still selects; the tooltip reads "Shift-drag to select". (AC-6.1, AC-6.2)
5. Keyboard navigation off: Tab leaves the canvas as before; the sidebar's keys work as before, on and off; ⌃` lands on its selected row. (AC-1.7)
6. VoiceOver on: the regions "Add cards", "Citations" and the canvas; ⌥⌘1 and ⌥⌘2 speak their region; a card's parts in order; a row's actions; a competing row's note; Tab between cards moves the VoiceOver cursor; Add property's controls in place; the rotors still list the cards. (AC-2.1, AC-2.2, AC-5.1, AC-5.2, AC-5.3, AC-5.4, AC-5.5, AC-5.6, AC-5.7, AC-5.8)
7. On the 110-Subject Source, dragging a card and adding a property are as smooth as `main`.
8. The rings look as the sidebar's at Regular and Wide, light and dark; clicks still reach the notices, the legend and the Citations control.

## 11. Risks and stop conditions

| Risk | Mitigation |
| --- | --- |
| SwiftUI orders stops by geometry, not declaration | Manual check 1; stop below |
| Go to Cards from a float leaves the window first responder | T-3; stop below |
| A Scene item keeps its first disabled state | Manual check 3; stop below |

**Stop and report if:**

- The user's Manual check 1 shows the cards before the toolbar. Report the order seen; do not add a `nextKeyView` override.
- T-3 ends with the window or a float as first responder. Do not add a `focus = nil` write before `takeKeys`, a re-ask or a delay.
- A file listed as take holds a symbol §7 says never to bring across.
- A caller of `pvKeyboardCursor` needs a chain order other than the sidebar's shipped one.
- VoiceOver does not move to a part element on `.focusedUIElementChanged`.
- The user reports a Go to item stuck disabled or enabled, or ⌥⌘1–⌥⌘3 taken by macOS.

## 12. Open questions

None.

## 13. PR

**Title:** S19-19 — Regions and VoiceOver groups
**Body:** objective in one sentence; what shipped against each US; AC evidence; deviations from the plan; the manual check for the user; `Plan: docs/deployment-plan/spike-19/prs/S19-19-regions-voiceover.md`.
