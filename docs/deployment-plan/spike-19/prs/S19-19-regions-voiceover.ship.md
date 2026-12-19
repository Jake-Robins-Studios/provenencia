# Ship log — S19-19 Regions and VoiceOver groups

**Plan:** [`S19-19-regions-voiceover.md`](S19-19-regions-voiceover.md) · **Branch:** `s19-19-tab-leaves-cards` · **PR:** #1345
**State:** ready

Re-planned 2026-12-18 on Tab leaving the cards; the first attempt (#1342, branch `s19-19-regions-voiceover`, closed unmerged) and its ship log stay on that branch. This log starts fresh.

## Round 0 — implement (stopped)
Head `fd501a339` (local, not pushed): STEP-1 to STEP-4 committed, each step's tests green; STEP-5 uncommitted in the working tree. Lint PASS. T-1/T-4 written beside the change, not run red first.
**Stopped on** STEP-5's stop condition: T-3 `goToCardsFromAFloatKeepsTheCanvasKeys` ends with the window first responder. Trace: Go to Cards → `takeKeys` → canvas first responder → `keysChanged(.gained)` with `focus` still `.palette` → D-8 writes `focus = nil` → SwiftUI resigns the current first responder (the canvas) → `.lost`. With only D-8's clear commented out, T-3 passes. After a plain Tab, `focus` is already nil at `.gained`, so the clear is a no-op there.
Deviations so far: STEP-4 `listShowsRows` read by `citationList` and `goTo` only (the cursor entry's selected-Citation fallback already covers it); STEP-3 renamed `inputModeProjectsToolShiftAndSheet` → `inputModeProjectsToolAndSheet`.
Reading: D-8 writes SwiftUI focus from an AppKit event, the same SwiftUI↔AppKit hand-off the re-plan set out to remove. To user: drop D-8 (SwiftUI's focus follows the key view on its own; never write it from an AppKit event), proved by tests that after Go to Cards from a float the canvas keeps the keys, keys reach the cards not the palette, and a later Go to Add Cards still lands on the toolbar; or drop Go to Cards.
User (2026-12-19) asked whether AppKit floats would remove the boundary (yes, at the cost of an AppKit copy of the Citations control's kit pieces; S19-21's keyboard placement needs the same panel→canvas move, so dropping Go to Cards only postpones it). Experiment first: D-8's clear removed, uncommitted, Debug build OK; the user runs a three-step real-app check (Go to Add Cards → Go to Cards lands on a card; arrows move the card ring, not the toolbar; Go to Add Cards again reaches the toolbar). Holds → amend D-8 and resume at STEP-5. Fails → AppKit floats become a preparatory PR.
User's check (2026-12-19): all three hold; arrows on a focused card do nothing, as planned (moving a card is S19-20), and Tab moves between cards, so the keys are on the canvas. D-8 amended in the plan (review log "Amendment during the ship"); implementer resumed at STEP-5.
Round 0 done: head `b39bb0854`, draft #1345. Lint PASS but for this log's review-file trailing blank (mine, fixed). Deviations: T-1/T-4 not run red first; `listShowsRows` not read by the cursor entry (its selected-Citation fallback covers it); `inputModeProjectsToolShiftAndSheet` → `inputModeProjectsToolAndSheet`; `controlTabLeavesTheCanvas` → `aControlTabLeavesTheCanvas` (DoD rg); render-count test comment no longer cites the closed branch. Plan Landed note left to the orchestrator.

## Round 1 — review
Gate (beside review): PASS (no perf) at `c145e2b99`. Reviewers: CON, MNT, UX, SEC+PRF (route-reviewers: all RUN).

| ID | Lens | Severity | Title | Decision | Evidence / reason |
| --- | --- | --- | --- | --- | --- |
| PRF-1, MNT-1 | PRF, MNT | major | Row VoiceOver names built twice: formatted for every card on every hit-target publish (`EvidenceCardSpokenRows` + `EvidenceGraphText.spoken`), while each card's layout already holds `EvidenceCardRowLayout.spoken`, which nothing in the app reads | Fix now → F-1 | verified: `hitTargets` builds rows for every card; `rg` finds no app reader of the layout field; D-17 fixture has two cards |
| CON-2 | CON | major | No test pins amended D-8: Escape (or a selection clear) after Go to Cards from a float writes `focus = nil` if SwiftUI's focus is still `.palette` | Fix now → F-2 | reviewer's failing test; the write is reachable from `handleKey` |
| CON-3 | CON | minor | Sidebar speech changed against D-9 ("unchanged"): a selection change while focused is no longer spoken; Return/Space now speaks the row | Fix now → F-3 | `git show e0d3a5fbc:…/WorkspaceSidebar.swift` |
| UX-1 | UX | minor | Entering the toolbar or Citations list never speaks the item the ring is on | Fix now → F-4 | `land()` clears `announcement`; `carryOut` posts only the region |
| UX-2 | UX | minor | Go to Cards with Keyboard navigation off moves the keys silently | Fix now → F-5 | `init(arrival:navigation:)` drops the arrival |
| MNT-2 | MNT | major | `listedCitationIDs` added, never read | Fix now → F-6 | `rg` |
| MNT-3 | MNT | minor | Add property's painted label maps availability on its own beside `addPropertyName` | Fix now → F-6 | `EvidenceCardView.swift:603` |
| MNT-4 | MNT | minor | Toolbar draws tools by hand beside `paletteOrder` | Fix now → F-6 | `EvidenceGraphPalette.swift` |
| CON-1 | CON | major | Plan Status/Landed note not updated | Fix now (orchestrator, step 8) | the plan was left to me |

Nits (logged): `MNT-5 · EvidenceGraphView.swift:398 · keysChanged only forwards` · `MNT-6 · GraphCanvasItemView.swift:51 · accessibilityFocusPosts not #if DEBUG` · `MNT-7 · EvidenceGraphDocument.swift:346 · bump's by: computed in release` · `MNT-8 · GraphCanvasItemLayer.swift:519 · wrapping` · `UX-3 · EvidenceGraphCommands.swift:24 · Graph menu shown disabled off the graph` · `CON-4 · EvidenceGraphCardFocusTests.swift:217 · no loaded no-Artifact case`

### Fix plan 1
**F-1 — One source for a row's VoiceOver name, built per card** (from PRF-1, MNT-1)
Files: `EvidenceGraphDocument.swift` (`publishHitTargets`, `static hitTargets`), `EvidenceCardText.swift` (`EvidenceGraphText.spoken`, `EvidenceCardSpokenRows`), `EvidenceCardPartLayouts.swift` (`EvidenceCardRowLayout.spoken`, `competing`), `EvidenceCardPartLayoutTests.swift`, `EvidenceGraphKeyRoutingHostedTests.swift`. Skill: `add-swift-test`.
Failing test first: the D-17 render test grown to a graph of 20+ placed subjects with rows (extend the fixture), asserting a property save formats row names only for the saved card (count row-name formatting, per model, e.g. `.rowNameFormatted` ≤ that card's rows); red on the current head.
Do: a row's name comes from the card's recorded layout (`layouts[id]` rows' `spoken`, looked up by observation id), which already carries the conflict note; `EvidenceGraphText.spoken` reads it for rows and keeps the fixed part names; `EvidenceCardSpokenRows` and its per-publish `conflictCounts` go. Keep the static `spoken(for:orders:conflictCount:)` as the one formatter the layout calls. Fix its doc comment. The two layout tests stay (they now check what VoiceOver says).
Check: the test red then green; touched suites pass; scripts/lint.sh PASS.
**F-2 — Escape after Go to Cards keeps the canvas's keys** (from CON-2)
Files: `EvidenceGraphKeyRoutingHostedTests.swift`; if red, `EvidenceGraphView.swift` / `EvidenceGraphModel+Selection.swift`.
Failing test first: the reviewer's `escapeAfterGoToCardsFromAFloatKeepsTheCanvasKeys`, plus a second case with no selection. If both pass, keep them as D-8's proof and change nothing else.
Do (only if red): the Escape clear writes `focus` only when the toolbar truly holds the keys (`!model.canvasHasKeys`), never on the canvas; no `.gained` clear (D-8).
Check: the tests pass; scripts/lint.sh PASS.
**F-3 — The sidebar speaks as it shipped** (from CON-3)
Files: `PVKeyboardCursor.swift`, `WorkspaceSidebar.swift`, `PVKeyboardCursorTests.swift`.
Do: options on `pvKeyboardCursor` so the sidebar speaks every cursor change but its entry (a selection change while focused included) and speaks nothing on activate, as on `main`; the toolbar and list keep theirs. Unit-test the option's outcome where the pure `outcome` reaches it.
Check: suites pass; lint PASS. Manual check: VoiceOver on the sidebar as before.
**F-4 — Entering a one-stop float speaks the item the ring is on** (from UX-1)
Files: `PVKeyboardCursor.swift` (the stop's `accessibilityValue` = the cursor item's spoken text), `EvidenceGraphView.swift` `carryOut` (after the region name, the item's spoken text, joined with `L10n.list`).
Check: suites pass; lint PASS. Manual check 6 with VoiceOver.
**F-5 — Go to Cards with Keyboard navigation off speaks the canvas** (from UX-2)
Files: `EvidenceGraphDocument.swift` (the `.cards` landing).
Do: when the landing takes the keys and no card focus results, post the canvas's own accessibility label, as `carryOut` posts the floats' regions.
Check: lint PASS.
**F-6 — Dead and duplicated bits** (from MNT-2, MNT-3, MNT-4)
Delete `EvidenceGraphCitationsModel.listedCitationIDs`. Paint Add property from `L10n.string(availability.addPropertyName)` at `EvidenceCardView.swift:603`. Draw the toolbar from `items` (`ForEach(items)`, one `paletteTool(tool:)`, hairlines and cite-group opacity by `tool.isCiteTool`); the three per-tool builders go.
Check: touched suites pass; lint PASS.

## Round 1 — fix
Head `842e9d432`. Lint PASS; touched suites green. F-1 done (`rowNamesComeFromTheRecordedLayoutNotFromTheRows`, 24 subjects, red on the old head): row names live on `EvidenceCardLayout.spokenRows`; `EvidenceCardSpokenRows` and per-publish conflict counts deleted. F-2 not reproduced: `escapeAfterGoToCardsFromAFloatKeepsTheCanvasKeys(selected:)` passed before any change; kept as D-8's proof (CON-2 Rejected, test output as evidence). F-3: `PVKeyboardCursor.Speech` (`.keys` default, `.everyMove` for the sidebar). F-4: the stop's `accessibilityValue` is the ring's item (`.keys` only); `carryOut` appends the entry item. F-5: Go to Cards posts the canvas label when no card focus results. F-6 done; the painted Add property label now follows `addPropertyName`; the Connect hairline is no longer dimmed with the cite group.
Minors read by me: F-3 and F-4 (cursor `Speech`, `land(speaking:)`, `stopValue`): Resolved. F-5, F-6 go with MNT's round 2.

## Round 2 — review
Gate: none beside it (step 8 runs the full gate). Reviewers: MNT (MNT-1, MNT-2 majors), SEC+PRF (PRF-1 major). CON's majors: CON-2 not reproduced, CON-1 is mine. UX had minors only.

| ID | Lens | Severity | Title | Decision | Evidence / reason |
| --- | --- | --- | --- | --- | --- |
| PRF-1, MNT-1 | PRF, MNT | major | (round 1) | Resolved | `EvidenceCardSpokenRows` gone; names on `EvidenceCardLayout.spokenRows`; `rowNamesComeFromTheRecordedLayoutNotFromTheRows` guards the shape (PRF noted no count test; the structural test covers the regression) |
| MNT-2 | MNT | major | (round 1) | Resolved | `rg listedCitationIDs` empty |
| MNT-9 | MNT | blocker | F-4 copies each cursor's entry rule and the toolbar item's spoken name into the models (`paletteEntrySpoken`, `listEntrySpoken`); three copies of the tool label | Fix now → F-7 | verified: the view and the models compute `PVKeyboardCursor.entry` from hand-copied inputs |

Plan text still names `EvidenceCardSpokenRows` (D-13, Codebase fit): with CON-1 at step 8.

### Fix plan 2
**F-7 — Each cursor's inputs declared once, on its model** (from MNT-9)
Files: `EvidenceGraphModel+Tools.swift`, `EvidenceGraphPalette.swift`, `EvidenceGraphCitationsModel.swift`, `EvidenceGraphCitationsControl.swift`, `EvidenceGraphView.swift` (`carryOut`), `EvidenceGraphKeyRoutingHostedTests.swift`.
Failing test first: a hosted test that `goTo(.palette)` (with `paletteCursor` set to a disabled-then-enabled tool, or a non-first tool) announces the same tool the ring lands on (`model.paletteCursor` after settling), and likewise for the Citations list; if the announcement can be read only through a spy, add a per-model announcement record in DEBUG.
Do: the toolbar's `paletteItems`, `paletteEntry`, `isPaletteDisabled(_:)` and `spokenTool(_:)` on `EvidenceGraphModel`; the list's `listEntry` beside `spokenListItem` on `EvidenceGraphCitationsModel`. The views pass these; the button label uses `spokenTool`. Prefer: `carryOut` speaks `spokenTool(paletteCursor)` / `spokenListItem(listCursor)` once the cursor has landed (in `settled`), and `paletteEntrySpoken` / `listEntrySpoken` go; if the cursor has not landed by `settled`, they become `PVKeyboardCursor.entry` over the declared values. No other change.
Check: the test passes; touched suites pass; scripts/lint.sh PASS.

## Round 2 — fix
Head `62b190551`. Lint PASS; 173 tests in three suites green. F-7 done: `paletteItems`, `isPaletteDisabled`, `paletteEntry`, `spokenTool` on `EvidenceGraphModel`; `listEntry` beside `spokenListItem`; `paletteEntrySpoken` / `listEntrySpoken` deleted; `carryOut` speaks `PVKeyboardCursor.entry` over the declared values (the cursor's landing by `settled` could not be shown). Tests `theToolbarEntrySkipsADisabledToolAndSpeaksTheOneItLandsOn`, `theListEntryFollowsTheCursorThenTheSelectionThenTheFirst` at model level (no announcement spy); not run red (new API).

## Result
`origin/main` merged (`b1c1ef447`). Full gate PASS (go-perf SKIP: no Go change; swift-perf ran after the busy-Mac wait). Open: none. Follow-ups: none. To user: —. CON-1 done: plan Landed, its note, and D-13 / Codebase fit text.

## Cost
Plan: 5,400 words (check-plan-docs info line).

| Round | Agent | Model | Tokens |
| --- | --- | --- | --- |
| 0 | implementer (stopped STEP-5) | default | 266k |
| 0 | implementer (resumed STEP-5 to end) | default | 328k |
| 1 | CON | opus | 155k |
| 1 | MNT | opus | 147k |
| 1 | UX | opus | 129k |
| 1 | SEC+PRF | opus | 81k |
| 1 | implementer (fix) | default | 173k |
| 2 | MNT | opus | 66k |
| 2 | SEC+PRF | opus | 50k |
| 2 | implementer (fix) | default | 87k |
| | **Total** | | **1482k** |
