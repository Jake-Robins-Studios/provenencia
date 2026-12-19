# Review — S19-19 Regions and VoiceOver groups

**Verdict:** Fits with changes — Ready with changes (round 2; To user answered)
**Rounds:** 2. **Reviewers:** maintainability (opus), executability (sonnet)

## To user
- **M-4: may the Graph menu's Go to items be disabled?** [`add-workspace-location`](../../../../.agents/skills/add-workspace-location/SKILL.md) "Do not" says not to disable ⌘[ / ⌘] in `ProvenenciaApp.commands`, because "Scene commands often freeze the first `.disabled` state". D-6 disables the Go to items from `@Observable` reads through the page's focused scene value. **Recommendation:** accept. Sign Out and Close Project are already disabled from `@Observable` reads in the same `commands` and update correctly. STEP-8 rewrites the skill line to say a Scene item may be disabled only from an `@Observable` or focused-value read, and that Back / Forward stay enabled. Manual check 3 and a stop condition catch an item stuck in either state. **Answer (user, 2026-12-18):** accepted, and the plan's 5,402 words accepted over the ~4,500 budget.

## Writer's own calls
- A Go to to a float speaks the region's name once focus lands (`addCardsRegion`, `citationsTitle`), as Next Region does. Go to Cards posts nothing of its own, because VoiceOver follows the ring to the card (D-15), which would say it twice.
- The window's leave sheet: `WorkspaceLeaveCheck.showsSheet` is a closure over `NSApp.windows`, not observable state, so a menu item cannot follow it. The menu disables on the model's own `sheet`. Carrying out a Go to does nothing while `leaveCheck.showsSheet`, which is `WorkspaceRegionNavigator.begin`'s rule. AC-2.6 says both.
- The old T-4 tested Shift-Tab from the palette arriving on the last card, which is wrong under D-3: the palette's previous key view is the header. It is replaced by T-3's `tabFromTheCitationsListArrivesOnTheFirstCard`, in STEP-5 once the list exists. T-4 keeps only the Tab exit, in STEP-1.
- Old STEP-7 and STEP-8 (the model side and the kit side of VoiceOver) are merged into STEP-6. The `db7c2a8b2` files depend on each other (`EvidenceCanvasCard` loses `namedActions`, which `EvidenceCardView` calls), so taking them in two Steps would leave a Step that does not compile.
- An Out row keeps the reviewer's "temptations" out: `GraphCanvasFocus.wrapped`'s access, `handleKey`'s shape, and `+Selection`'s Escape rule.
- Word count: 5,541 → 5,271. Cutting repetition and history took off about 600 words. The answers added about 330: the take lists, the signatures, the Rules row. The plan is still over the ~4,500 budget, but `check-plan-docs` no longer warns.

## Round 1

### M-1 · blocker · A second way for SwiftUI to command the canvas
`GraphCanvasKeysRequest` plus a `keysRequest` parameter on the representable, with `Coordinator` generation state and a mount rule. The kit already has a handle from SwiftUI into the canvas, `GraphCanvasViewportController` (`graphCanvasViewport`), and `EvidenceGraphDocument` already drives it from model requests (`focusRevealRequest`, `pendingFocus`). Add `takeKeys(arrival:)` to the handle instead.
**Answer:** Fixed. D-7: `EvidenceGraphDocument` handles the `.cards` landing as it handles `focusRevealRequest`, calling `viewport?.takeKeys(arrival: .next)`. §6 adds `GraphCanvasViewportController.takeKeys(arrival:)`. `GraphCanvasKeysRequest` and `keysRequest` are on the never-bring-across list and the DoD `rg`. T-10's `aKeysRequestReportsOneGain` is rewritten on the handle.

### M-2 · major · Go to misses the menu-moves-the-keyboard precedent
`WorkspaceRegionCoordinator` and `PVRegionEntry` already do this job: a generation request, `FocusClaim`, a rank fallback, nothing while `leaveCheck.showsSheet`, and the region spoken. The plan checks only `model.sheet`, decides the list-or-New-Citation fallback in the view, and says nothing about speech.
**Answer:** Fixed. §6 names `WorkspaceRegionCoordinator.Request` and `PVRegionEntry`, and says why a page command reads the page's model instead. D-7 now does four things:
- it resolves the fallback in `goTo(_:)` (`citationCount(for: shownArtifactID)`);
- it refuses while `leaveCheck.showsSheet`;
- it speaks the float's region name;
- it adds the leave sheet to AC-2.6.

The menu cannot observe the leave sheet (see Writer's own calls).

### M-3 · major · `GraphCommands` and its enabled rule sit in the App file
**Answer:** Fixed. The new `Features/EvidenceGraph/EvidenceGraphCommands.swift` holds `struct EvidenceGraphCommands: Commands` and the focused key. `ProvenenciaApp` lists it the way it lists the gallery. The availability rule is `EvidenceGraphModel.canGoTo(_:)`, tested in T-8 in `EvidenceGraphCardFocusTests`.

### M-4 · major · A disabled menu item against a skill's "Do not"
**Answer:** To user (see above). Listed under **Rules this plan bends**, with the STEP-8 skill edit if the user accepts.

### M-5 · minor · D-4 says nothing catches ⌃Tab, but the canvas does
**Answer:** Fixed. D-4 now says `keyDown` keeps forwarding ⌃Tab to the key view loop, as on `main`. The removal of that forwarding is on §7's never-bring-across list. `keyboard-regions.md` is reworded to match.

### M-6 · minor · New top-level `L10n.Graph`
**Answer:** Fixed. The strings are now `L10n.EvidenceGraph.menuTitle`, `goToAddCards`, `goToCitations` and `goToCards`, with keys `evidenceGraph.menu.*`. `L10n.Graph` is in the DoD `rg`.

### M-7 · minor · Two enums for the page's keyboard targets, in two files
**Answer:** Fixed. The new `EvidenceGraphFocus.swift` holds `EvidenceGraphFocus` (moved out of the palette file in STEP-3), `EvidenceGraphGoTo` and `EvidenceGraphGoToRequest`.

### M-8 · minor · The feature's key table lacks the Go to keys
**Answer:** Fixed. Feature §7 "Proposed keys" has a Go to row (⌥⌘1 / ⌥⌘2 / ⌥⌘3). D-5 and `keyboard-regions.md` link to it.

### M-9 · minor · Leftover text from the superseded plan
**Answer:** Fixed.
- This log replaces the old one.
- Map line 531 now says "Regions and the Graph menu's Go to items".
- S19-18 D-8's Why cell no longer cites the ⌃Tab section move.
- The plan no longer cites #1342's USR or decision IDs; it says in a clause what each settled.

### X-1 · blocker · Whether the `.gained` `focus = nil` is carried over
**Answer:** Fixed. D-8 keeps it: on `keysChanged` `.gained`, `focus = nil` is the one place a float's focus is cleared, after the canvas already holds the keys, so it cannot race `takeKeys`. D-7 is narrowed to "a Go to never writes `focus = nil`". `paletteHasFocus` is `focus == .palette`. T-3 covers both.

### X-2 · major · STEP-2 and STEP-8 overlap; "port" is a no-op or a conflict
**Answer:** Fixed. §7 now builds on `main`, with the branch as reference only.
- **take** is limited to listed whole files with no excluded symbol. A file a later Step takes holds the earlier Step's change.
- **write** covers everything else, read from the diff and never applied.
- Shift moved into STEP-3, with an explicit file list: it writes the pointer controller's Shift change, and STEP-6 later takes the whole file.
- `14de8d199`'s tooltip is written as a string change; its key equivalent is excluded.

### X-3 · major · `GraphCanvasDocumentView` ported in three steps
**Answer:** Fixed. Each Step names its part of this file:
- STEP-3: no shift tracking;
- STEP-5: `takeKeys`, with main's `keyDown` kept;
- STEP-6: `accessibilityFocusedUIElement` and the hit-target wiring.

D-4 and §7 keep main's ⌃Tab forwarding.

### X-4 · major · T-4 uses palette focus before it exists
**Answer:** Fixed. T-4 keeps only the Tab exit, in STEP-1. The Shift-Tab half was wrong under D-3 and is replaced by `tabFromTheCitationsListArrivesOnTheFirstCard` in T-3, STEP-5. The "remove the test" fallback is now a stop condition.

### X-5 · major · The enabled rule and focused key have no signature
**Answer:** Fixed. §6 gives these signatures:
- `EvidenceGraphFocusedKey` (`Value = EvidenceGraphModel`) and `FocusedValues.evidenceGraph: EvidenceGraphModel?`;
- `canGoTo(_ target: EvidenceGraphGoTo) -> Bool` and its rule;
- `goTo(_:)`, `goToRequest`, and `EvidenceGraphGoToRequest.Landing`.

The branch's `GraphCommands` is on the never-bring-across list.

### X-6 · major · "Clears the item focus" underspecified
**Answer:** Fixed. D-1: `step` sets `GraphCanvasFocus()`, meaning no item, index 0 and no part, and returns false; `stepCardFocus` bumps no reveal. T-1 asserts `itemID` nil, and T-2 asserts `focusRevealRequest` unchanged.

### X-7 · major · The Citations host's move left choices
**Answer:** Fixed. D-3 says the host view is unchanged, its `.onChange`s included, and only its place moves: the `ZStack` proposes it the same full size. Manual check 8 confirms clicks still reach the notices, the legend and the control.

### X-8 · minor · Choices left in STEP-3 and STEP-4
**Answer:** Fixed.
- §4 records that the project uses synchronized folders, so new files need no project edit. The branch's project file (only version lines) is never brought across.
- `EvidenceGraphModelTests` and the hosted suite are written test by test, with each Step's tests named.
- `L10n.swift` and xcstrings are written, never taken.

### X-9 · minor · Unmeasured or conditional checks
**Answer:** Fixed. The "beside other suites" check is dropped from the render-count Step. §10 says the user runs the Manual check and the implementer lists it in the PR. The ⌥⌘ stop condition now fires on the user's report.

### X-10 · nit · AC numbering and header
**Answer:** Fixed. The ACs are renumbered with no gaps. The Branch line says the implementer creates `s19-19-tab-leaves-cards` from `main`.

## Round 2

Maintainability: M-1 and M-3 resolved; M-2 resolved in shape; M-4 correctly To user (open). Executability: Ready with changes.

### M-10 · blocker · Two sources for "the shown Artifact lists a Citation"
D-7's fallback read `citationCount(for:)` (`CatalogQueryKey.citationCounts`); the control draws rows from `listedCitationsHandle?.value` (`.citationsByArtifact`).
**Answer:** Fixed. One `EvidenceGraphCitationsModel.listShowsRows`, read by `citationList(compact:)`, the cursor's entry and `goTo` (§6, D-7, STEP-4); T-8's case sets an empty `citationsByArtifact` value.

### M-11 · nit · Wrap wording left in the canvas docs
**Answer:** Fixed. STEP-8 names `GraphCanvas/README.md` line 23 and `GraphCanvasFocus.step`'s doc comment; the DoD sweep `rg`s "wrap" in `Features/GraphCanvas`.

### X-1 · major · STEP-2's cursor announcement strings do not exist
`PVKeyboardCursor` speaks through its caller's `spoken:`.
**Answer:** Fixed. STEP-2's write and the §6 Strings phrase are gone.

### X-2 · major · The DoD `rg` already hits main
`PageSection` matches main's `ConclusionPageSection`.
**Answer:** Fixed. The `rg` names the excluded symbols in full.

### X-3 · major · T-3's forward Tab hits the rig's known limit
Main's hosted suite documents that `selectNextKeyView` never brings the keys in going forward.
**Answer:** Fixed. T-3's second case is `aForwardArrivalAfterTheCitationsFocusesTheFirstCard`, asserting through `keysChanged(.gained(arrival: .next))`; the loop order is Manual check 1 only, and the stop condition fires on the user's report of it, not on the rig.

### X-4 · minor · Two existing tests change unnamed
**Answer:** Fixed. STEP-1 names `tabVisitsTheCardsInReadingOrderAndWrapsWithoutSelecting` (renamed; the fourth Tab returns false, item nil); STEP-3 names the `toolSelectHelp` expectation ("Shift-drag to select").

### X-5 · minor · D-8 and D-3 wording
**Answer:** Fixed. D-8: "the one clear on gaining the keys; Escape and Disarm keep theirs". D-3: "unchanged but for `focus:`".

### X-6 · minor · Before the page is read
**Answer:** Fixed. One Edges line: the toolbar and cards items stay on before the queries load, and a request written before the views mount is dropped (non-`initial` `.onChange`); T-8 pins `canGoTo` before load.

## Cost
Plan: 5,541 words at round 1, 5,271 after round 1, 5,402 at the verdict (check-plan-docs info line; under 10% growth since round 1; no warning).

| Round | Reviewer | Model | Tokens |
| --- | --- | --- | --- |
| 1 | maintainability | opus | 136k |
| 1 | executability | sonnet | 82k |
| 2 | maintainability | opus | 99k |
| 2 | executability | sonnet | 125k |

## Amendment during the ship (2026-12-19)
D-8 changed: the `.gained` clear of `focus` resigned the canvas on Go to Cards from a float (implementer's stop at STEP-5; with the line removed T-3 passed). The user ran the real-app check with it removed: Go to Add Cards → Go to Cards lands on a card, the keys stay on the canvas (Tab moves between cards; arrows do nothing until S19-20), Go to Add Cards again reaches the toolbar. D-8 now says nothing writes `focus` on gaining the keys; T-3 adds the return to the toolbar.
