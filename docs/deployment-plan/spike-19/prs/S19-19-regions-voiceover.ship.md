# Ship log — S19-19 Regions and VoiceOver groups

**Plan:** [`S19-19-regions-voiceover.md`](S19-19-regions-voiceover.md) · **Branch:** `s19-19-regions-voiceover` · **PR:** #1342
**State:** stopped — re-planned on Tab leaving the cards (user, 2026-12-18); PR closed unmerged

## Round 0 — implement
Head `8b67d2731`. lint PASS; Step 1–8 suites 285 tests PASS. Report: deviations as in the plan's Landed note (`sectionRequest` plain var; `spoken` takes `availability`; defaulted `spoken` closures; competing note dropped from the card label; `GraphCanvasLive.precedes`; key-loop test leaves with navigation off; `editPropertyAccessibility` deleted). Control-Tab landing in floats and VoiceOver focus notifications are Manual check (D-14).

## Round 1 — review
Gate (beside review): PASS (no perf) at `8b67d2731`. Reviewers: CON, MNT, UX, SEC+PRF (route-reviewers: all four RUN).

| ID | Lens | Severity | Title | Decision | Evidence / reason |
| --- | --- | --- | --- | --- | --- |
| CON-1, UX-1 | CON, UX | blocker | VoiceOver no longer speaks a competing row's "one of N values" | Fix now → F-1 | verified: base label joined `shape.rows.map(\.part.spoken)` (carries `competing` note); head's `.row` case uses static `spoken(for:orders:)`, no note. D-9 names the static; AC-4.2 / What stays need the note — fixed inside D-9's rule, not by a new one |
| PRF-1, UX-2 | PRF, UX | blocker | Every hit-target publish rebuilds every card's elements, runs `menuTarget` (O(N) scan) per row, and re-posts VoiceOver focus | Fix now → F-2 | verified: `hitTargetsChanged` ends `for id in views.keys { applyElements(id) }`; `hitTargets` `didSet` unconditional; `savedRow` → `subjects.first`. Plan Scale counted elements, not the per-row scan. Per-id diff + lazy actions keep D-10's one parts list; reusing elements keeps D-13's intent (post when the focused object is new) |
| MNT-1 | MNT | blocker | VoiceOver row actions bypass `performRowMenuAction`'s guards | Fix now → F-3 | verified: `rowMenuItems` vs `EvidenceGraphDocument.swift:279-280` call different runners |
| UX-3 | UX | major | First responder does not report the focused part (`accessibilityFocusedUIElement`) | Fix now → F-4 | `rg accessibilityFocusedUIElement macos/App` empty; low confidence on AppKit behavior, but the override is small, agreed (D-13: VoiceOver follows the ring), reversible |
| MNT-2 | MNT | major | Canvas copies `GraphCanvasKeysChange`'s navigation-off gate | Fix now → F-5 | verified `GraphCanvasDocumentView.swift:292-294` vs `GraphCanvasKey.swift:49-60` |
| MNT-3 | MNT | major | Tool enabled rule in palette and `toggle` | Fix now → F-6 | verified; S20-39 D-7 adds `canConnect` to both |
| PRF-2 | PRF | minor | Spoken names resolved per part per card per publish, row lookup linear | Fix now → F-2 | rides F-2 |
| UX-4 | UX | minor | Return/Space on a tool or Citation silent to VoiceOver | Fix now → F-7 | plan Known trap "Silent results" |
| CON-2 | CON | minor | Kit cursor speaks on a key that does not move | Fix now → F-7 | D-4 "behavior unchanged" |
| CON-3 | CON | minor | T-4 does not count `.gained`; `takeKeys` already-first-responder untested | Fix now → F-8 | plan T-4, STEP-2 |
| MNT-4 | MNT | minor | `EvidenceCardPart` doc comment attached to the new enum | Fix now → F-9 | stale comment in changed file |
| MNT-5, CON-4 | MNT, CON | minor | `macos-client-patterns.md:100` still describes the hand-built sidebar container | Fix now → F-9 | verified |
| MNT-6 | MNT | minor | S20-39 plan names deleted `toggleConnect()` | Fix now → F-9 | Planned plan on the map |
| MNT-7 | MNT | minor | Live controls' place: host literal `precedes` list | Fix now → F-10 | derive from parts |
| MNT-8 | MNT | nit | Doc link misses `precedes:` | Fix now → F-9 | stale comment in changed file |
| UX outside-lens | MNT | minor | `EvidenceCitedPropertyMarks.accessibilityLabel(propertyLabel:…)` / `citedRowEditHint` have no app caller | Fix now → F-1 | already test-only at base; small dead-code delete in a file F-1 touches, unless F-1 uses it |
| SEC | SEC | — | no findings | — | — |

Nits (logged): `MNT-9 · EvidenceGraphPalette.swift:22 · isArmed re-derives paletteItem` · `MNT-10 · EvidenceGraphModel+Tools.swift:23 · hover-clear quirk uncommented` · `MNT-11 · EvidenceGraphDocument.swift:356-376 · spoken closure written twice` · `MNT-12 · EvidenceGraphModelTests.swift:2878 · test re-gates isSpoken` · `MNT-13 · WorkspaceSidebar.swift:21 · one-case Focus enum` · `UX-5 · L10n addCardsRegion · "Add cards" covers Connect and Select too`

### Fix plan 1

**F-1 — A competing row speaks its "one of N values" note** (from CON-1, UX-1)
Files: `EvidenceCardText.swift`, `EvidenceCardPartLayouts.swift`, `EvidenceGraphDocument.swift` (`hitTargets`), `EvidenceCitedPropertyMarks.swift`, tests. Skill: `add-localized-string` if a string is deleted.
Failing test first: `EvidenceGraphModelTests` `aCompetingRowSpeaksItsNote` — a Subject with two single-valued `name` observations; the row part's `displayText.spoken(…)` ends with `L10n.EvidenceGraph.conflictOneOf(count: 2)` (CON-1's test). Add a bridge-row case.
Do: one rule for the note. Make the static `EvidenceCardRowLayout.spoken(for:orders:)` take the conflict count (from `EvidenceCitedPropertyMarks.conflictCounts(in:cardinalityByKey:)`, using the `cardinalityByKey` the document already has) and append the note; have `competing(count:…)` use that same function so the painted and spoken text cannot drift. Pass what `EvidenceGraphText.spoken` needs through `hitTargets(…)`. Do not write a third copy. Then, if `EvidenceCitedPropertyMarks.accessibilityLabel(propertyLabel:spokenValue:conflictCount:isNegated:)` and `L10n.EvidenceGraph.citedRowEditHint` still have no caller in `macos/App`, delete them, their tests and the catalog entry.
Check: the test passes; `EvidenceCardPartLayoutTests` still passes; `rg "citedRowEditHint|accessibilityLabel\(propertyLabel" macos` prints nothing (or only the reused caller); scripts/lint.sh PASS.

**F-2 — Rebuild VoiceOver children only for items whose targets changed; actions read lazily** (from PRF-1, UX-2, PRF-2)
Files: `GraphCanvasItemLayer.swift`, `GraphCanvasAccessibility.swift`, `GraphCanvasPointerController.swift` (if needed), `EvidenceGraphDocument.swift`, tests.
Failing test first: `GraphCanvasItemLayerTests` `aPublishRebuildsOnlyChangedItems` — two items; publish targets changing only item b; a's element objects are identical (`===`) to before and the host's `accessibilityActions` closure was not called for a; b's are rebuilt. Second case: `GraphCanvasItemViewTests` — the focused part's element object kept across a rebuild with the same part ids → no `.focusedUIElementChanged` re-post (count via a hook or the test seam T-12 uses); a new element for the focused part → posted once.
Do: in `hitTargetsChanged`, diff the new dictionary against the stored one (`GraphCanvasHitTarget` is `Equatable`) and call `applyElements` only for ids added, removed or changed. In `setAccessibilityElements`, reuse elements keyed by part id (update label, press, frame) and create/drop only parts that appear/go; post focus only when `accessibilityFocus` changes or the focused part's element object is new (keeps D-13's intent). Make an element's custom actions lazy: override `accessibilityCustomActions()` on `GraphCanvasAccessibilityElement` to call the host's `accessibilityActions(itemID, actionID)` when read, so `menuTarget` runs only when VoiceOver asks. In `hitTargets(…text:)`, look rows up through a per-card dictionary by observation id instead of `observations.first` per row (PRF-2).
Check: both tests pass; T-10, T-11, T-12 still pass; scripts/lint.sh PASS.

**F-3 — One runner for the row menu, click and VoiceOver** (from MNT-1)
Files: `EvidenceGraphModel+CardActions.swift`, `EvidenceGraphView.swift`, `EvidenceGraphDocument.swift`.
Failing test first: `EvidenceGraphModelTests` `aRowMenuActionForAGoneRowDoesNothing` — take the target for a saved row, remove the row from the snapshot, run the action through the VoiceOver path (the new `performMenuAction(subjectID:target:actionID:)`) → no pending delete / no location.
Do: split `performRowMenuAction(menu:actionID:)` into `performMenuAction(subjectID:target:actionID:)` keeping its guards; the `EvidenceRowMenu` overload calls it; the document's VoiceOver closure calls it with the `target` from `menuTarget`.
Check: test passes; `rg "performCardAction" macos/App/Features/EvidenceGraph/EvidenceGraphDocument.swift` shows no row-menu use; scripts/lint.sh PASS.

**F-4 — The canvas reports its focused part to accessibility** (from UX-3)
Files: `GraphCanvasDocumentView.swift`, `GraphCanvasItemLayer.swift` (lookup), tests.
Failing test first: extend T-12 or T-10 (`EvidenceGraphKeyRoutingHostedTests`): with a part focused on John's card, `rig.document.accessibilityFocusedUIElement()` is that part's element; with `.item`, the item view; with none, the document.
Do: override `accessibilityFocusedUIElement()` on `GraphCanvasDocumentView` using the item layer's views' `accessibilityFocus`.
Check: test passes; scripts/lint.sh PASS. The Manual check (Accessibility Inspector) confirms the system reads it.

**F-5 — One navigation-off gate for a gain** (from MNT-2)
Files: `Kit/GraphCanvasKey.swift`, `GraphCanvasDocumentView.swift`.
Do: add `GraphCanvasKeysChange.init(arrival: GraphCanvasFocus.Step?, navigation: Bool)` holding the gate; `init(direction:navigation:)` maps and delegates; delete `keysChange(arrival:navigation:)`.
Check: `rg "func keysChange" macos/App` empty; existing GraphCanvasFocusTests and key-routing tests pass; scripts/lint.sh PASS.

**F-6 — One rule for whether a tool is enabled** (from MNT-3)
Files: `EvidenceGraphModel+Tools.swift`, `EvidenceGraphPalette.swift`, tests.
Failing test first: `EvidenceGraphModelTests` `aCiteToolIsDisabledWithoutCanCite` — `isEnabled(citeTool) == false` when `canCite` is false, and `toggle` leaves `tool` unchanged.
Do: `EvidenceGraphModel.isEnabled(_ tool:) -> Bool`; `toggle` guards on it; the palette reads it for `.disabled` and `isDisabled`; delete the palette's private copy.
Check: test passes; scripts/lint.sh PASS.

**F-7 — The kit cursor speaks an activation, and not a key that does not move** (from UX-4, CON-2)
Files: `DesignSystem/Components/KeyboardCursor/PVKeyboardCursor.swift`, `PVKeyboardCursorTests.swift`.
Failing test first: `PVKeyboardCursorTests` — a move to the cursor's own row reports `.handled` and leaves the announcement source unchanged; `.activate` produces one announcement of `spoken(id)` (through whatever pure seam the kit's `moved` uses).
Do: in `handle`, when `ids[next] == cursor`, return `.handled` without setting `moved`. After `onActivate`, announce `spoken(id)` through the same `pvAnnounce` path (a generation counter so the same id can announce again). The Citations' `spoken` should say "selected" on activation if its text does not already reflect it; use an existing L10n string if there is one, else follow `add-localized-string`.
Check: tests pass; PVSidebarNavTests pass; scripts/lint.sh PASS.

**F-8 — T-4 counts the gain, both ways** (from CON-3)
Files: `EvidenceGraphKeyRoutingHostedTests.swift`.
Do: wrap `rig.document.onKeysChanged` with a counter; expect exactly one `.gained` per request with the canvas not first responder and with it already first responder.
Check: test passes (if it fails, fix `takeKeys`); scripts/lint.sh PASS.

**F-9 — Stale docs and comments** (from MNT-4, MNT-5, CON-4, MNT-6, MNT-8)
Files: `EvidenceCardPart.swift` (move the struct's doc onto `struct EvidenceCardPart`, the enum keeps its own two lines); `docs/macos-client-patterns.md:100` (the sidebar's three groups are one `pvKeyboardCursor` stop, see below); `docs/deployment-plan/spike-20/prs/S20-39-shared-lists-read-once.md` lines ~98, 123, 259 (`toggleConnect()` → `toggle(.connect(origin: nil))`; D-7 gates through `isEnabled(_:)` from F-6); `GraphCanvasItemView.swift:36` (doc link names the current signature).
Check: `rg toggleConnect docs/deployment-plan/spike-20` empty; scripts/lint.sh PASS.

**F-10 — The live controls' place comes from the parts** (from MNT-7)
Files: `EvidenceGraphDocument.swift`, `GraphCanvasItemLayer.swift`, `GraphCanvasAccessibility.swift` if the field changes.
Do: derive `precedes` from `EvidenceSubjectCard.parts` (the parts after the edited one, in order) instead of the literal `[addPropertyActionID, deleteActionID]`. Keep `standsIn` as D-12 has it.
Check: T-10's Add-property-open case and T-11 still pass; `rg "precedes: \[" macos/App` empty; scripts/lint.sh PASS.

## Round 1 — fix
Head `5bcc834b9`. lint PASS; 15 suites, 323 tests PASS. F-1–F-10 done. Tests were written with the fixes, not run red first (verified by round 2 instead). Notes: F-1 `spoken` takes `EvidenceCardSpokenRows` (rows by id + competing counts, covers PRF-2), note appended only in `EvidenceCardRowLayout.spoken(for:orders:conflictCount:)`, dead `accessibilityLabel(propertyLabel:…)` and `citedRowEditHint` deleted; F-2 per-id diff, elements kept by part id, lazy custom actions, focus posted only for a new focused element (`accessibilityFocusPosts` seam); F-4 is `override var accessibilityFocusedUIElement`; F-7 adds `L10n.EvidenceGraph.citationSelectedSpoken` ("selected"); F-10 `precedes` = parts after `standsIn` ([] when nil). Commits grouped by file (5).

## Round 2 — review
Gate: none beside it (step 8 runs the full gate). Reviewers: CON (CON-1), MNT (MNT-1–3), UX (UX-1–3), SEC+PRF (PRF-1). Scope `8b67d2731...5bcc834b9`.

All four: Clean, no new blockers.

| ID | Result | Evidence |
| --- | --- | --- |
| CON-1, UX-1 | Resolved (CON, UX) | note appended only in `spoken(for:orders:conflictCount:)`; `competing` uses it; same `cardinalityByKey` both paths; `aCompetingRowSpeaksItsNote` |
| PRF-1, UX-2 | Resolved (PRF, UX) | per-id diff in `hitTargetsChanged`; elements kept by part id; lazy `accessibilityCustomActions()`; `aPublishRebuildsOnlyChangedItems`, `aKeptFocusedElementIsNotAnnouncedAgain` |
| MNT-1 | Resolved (MNT) | `performMenuAction(subjectID:target:actionID:)` used by click and VoiceOver; `aRowMenuActionForAGoneRowDoesNothing` |
| MNT-2, MNT-3 | Resolved (MNT) | `GraphCanvasKeysChange.init(arrival:navigation:)`; `EvidenceGraphModel.isEnabled(_:)` |
| UX-3 | Resolved (UX) | `override var accessibilityFocusedUIElement`; `theCanvasReportsItsFocusedPart`; system read stays a Manual check |
| PRF-2 | Resolved (PRF) | `EvidenceCardSpokenRows.byID` |
| UX-4, CON-2 | Resolved (orchestrator; CON read it) | `PVKeyboardCursor.outcome` `announces: false` on no move; activation announces `spoken(id)` |
| CON-3 | Resolved (orchestrator; CON read it) | `aKeysRequestReportsOneGain`, both first-responder cases |
| MNT-4, MNT-5, CON-4, MNT-6, MNT-8 | Resolved (orchestrator) | `EvidenceCardPart.swift:19-25` doc on the struct; `macos-client-patterns.md:100` names `pvKeyboardCursor`; `rg toggleConnect docs/deployment-plan/spike-20` empty |
| MNT-7 | Resolved (orchestrator; CON read it) | `precedes` from `model.cardParts(id:)` |

Nits (logged): `MNT-14 · GraphCanvasItemLayer.swift:459-468 · focusedAccessibilityElement repeats focusedPartElement's lookup`. Test-gap notes (below the round-2 bar): `aPublishRebuildsOnlyChangedItems` cannot tell a skipped item from a kept element (PRF); `aCompetingRowSpeaksItsNote` calls `text.spoken` directly, not through `hitTargets(…cardinalityByKey:)` (CON).

No Fix plan 2. Next: step 8 full gate.

## Finish — full gate 1
`main` unmoved (no merge). Full gate at `5bcc834b9`: FAIL swift-warnings → GATE-1 (perf PASS; go-perf SKIP, no Go change).

| ID | Lens | Severity | Title | Decision | Evidence / reason |
| --- | --- | --- | --- | --- | --- |
| GATE-1 | gate | blocker | Swift 6 isolation warnings in the F-4 override | Fix now → F-11 | gate output |

### Fix plan 3 (gate)
**F-11 — `accessibilityFocusedUIElement` override reads main-actor state from a nonisolated context** (from GATE-1)
Files: `macos/App/Features/GraphCanvas/GraphCanvasDocumentView.swift` (and `GraphCanvasItemLayer.swift` if the property's isolation changes).
Failing output:
```
macos/App/Features/GraphCanvas/GraphCanvasDocumentView.swift:359:15: warning: main actor-isolated property 'focusedAccessibilityElement' can not be referenced from a nonisolated context
macos/App/Features/GraphCanvas/GraphCanvasDocumentView.swift:359:9: warning: main actor-isolated property 'items' can not be referenced from a nonisolated context
```
Reproduce: `scripts/test.sh swift -only-testing:ProvenenciaTests/EvidenceGraphKeyRoutingHostedTests` then the swift-warnings step (or `scripts/gate.sh --no-perf`).
Do: make the override's read legal without silencing it, following how other AppKit accessibility overrides in `macos/App` read main-actor state (e.g. `MainActor.assumeIsolated { … }`, the pattern already used in the repo if any; `rg "assumeIsolated" macos/App`). Keep `theCanvasReportsItsFocusedPart` passing.
Check: the warnings are gone (swift-warnings PASS); the test passes; scripts/lint.sh PASS.

## Round 3 — gate fix
Head `ab3f03fdb`. lint PASS; `EvidenceGraphKeyRoutingHostedTests` 22 PASS. F-11: body wrapped in `MainActor.assumeIsolated`.

## Finish — full gate 2
Full gate at `ab3f03fdb`: FAIL xcode-test, swift-warnings (perf PASS after one busy-Mac wait; go-perf SKIP).

| ID | Lens | Severity | Title | Decision | Evidence / reason |
| --- | --- | --- | --- | --- | --- |
| GATE-2 | gate | blocker | `escapeAfterASavedRowReturnsToAddProperty` fails in the full suite (30 s, no save written) | Fix now → F-12 | gate output; passed in gate r1, the round-1 implementer's 15-suite run and round 3's single-suite run, so order- or timing-dependent: one try at the cause |
| GATE-3 | gate | blocker | F-11's `assumeIsolated` returns non-Sendable `Any` | Fix now → F-13 | gate output |

### Fix plan 4 (gate)
**F-12 — `escapeAfterASavedRowReturnsToAddProperty` fails in the full run** (from GATE-2)
Files: `macos/ProvenenciaTests/EvidenceGraphKeyRoutingHostedTests.swift:328-354` and whatever code the cause is in.
Failing output (full `scripts/gate.sh`, xcode-test, 30.156 s):
```
EvidenceGraphKeyRoutingHostedTests.swift:334:9: Expectation failed: rig.model.resolvedCardFocus.part == EvidenceSubjectCard.addPropertyActionID   (part → nil)
EvidenceGraphKeyRoutingHostedTests.swift:344:9: Expectation failed: rig.writes == ["addObservationsToCitation citationID=cit-1 observations=1"]   (writes → [])
EvidenceGraphKeyRoutingHostedTests.swift:352:9: Expectation failed: rig.model.resolvedCardFocus.part == EvidenceSubjectCard.addPropertyActionID   (part → nil)
EvidenceGraphKeyRoutingHostedTests.swift:354:9: Expectation failed: rig.model.resolvedCardFocus.item == rig.personID   (item → "sub-event-1", personID "sub-person-1")
```
Reproduce: `scripts/test.sh swift -only-testing:ProvenenciaTests/EvidenceGraphKeyRoutingHostedTests` (passes alone today) and the full `scripts/test.sh swift` run. It passed at `8b67d2731` in the round-1 gate, so look first at what the fix commits changed on its path: F-2's per-id diff and kept elements (does a publish that skips an unchanged item leave a stale hit target or focus?), F-8's `takeKeys` / one-gain change, F-4/F-11's `accessibilityFocusedUIElement` (called by AppKit during the test), F-10's `precedes`. The focus landing on `sub-event-1` with no part, and no write, says the Return/save step went to the wrong card or never reached the field.
Do: find the cause and fix it so the test is deterministic. Do not add retries, longer waits or repeat runs (working rule: no repeat runs for flakes). If the cause cannot be found in one honest attempt, stop and report what you saw; do not change the test's expectations.
Check: the suite passes alone and in a full `scripts/test.sh swift` run; scripts/lint.sh PASS.

**F-13 — `accessibilityFocusedUIElement` returns non-Sendable `Any` through `assumeIsolated`** (from GATE-3)
Files: `macos/App/Features/GraphCanvas/GraphCanvasDocumentView.swift:357-361`.
Failing output:
```
macos/App/Features/GraphCanvas/GraphCanvasDocumentView.swift:360:19: warning: type 'Any' does not conform to the 'Sendable' protocol; this is an error in the Swift 6 language mode
```
Do: return a type the closure may carry (for example, have `focusedAccessibilityElement` give an `NSObject`/`NSAccessibilityElement`-typed value and compute the fallback outside, or follow how other nonisolated AppKit overrides in `macos/App` return main-actor objects). No `@preconcurrency`/`nonisolated(unsafe)` silencing unless the repo already uses that exact pattern for this case.
Check: swift-warnings clean (grep the build log for `GraphCanvasDocumentView.swift`); `theCanvasReportsItsFocusedPart` passes; scripts/lint.sh PASS.

## Round 4 — gate fix
Head `19730bb8b`. lint PASS; full `scripts/test.sh swift` PASS (3110 tests). F-13: `focusedAccessibilityElement` and the override return `NSObject?`; no warning. F-12: not reproduced (suite alone and full runs pass); hypothesis: under load the rig sent keys before the second card arrived, so Tab's first stop changed. Hardening: `rig()` waits for both cards (`sub-person-1`, `sub-event-1`); no retries, longer waits or changed expectations. Production code untouched for F-12. If it fails again, the next suspect is a transient snapshot dropping the person card and resetting focus through `GraphCanvasFocus.resolvedItem`.

## Finish — full gate 3
`main` unmoved. Full gate at `19730bb8b`: PASS (swift-perf PASS; go-perf SKIP, no Go change).

## Result
Gate PASS · open: none · follow-ups: none · to user: — · watch: GATE-2's cause unconfirmed (see Round 4)

## User round 1 — implementer + review
Batch: USR-1–USR-4 (user, 2026-12-18). Path chosen by the user: implementer + review (USR-1–3). USR-4 is a product question, asked separately.

| ID | Note | Decision |
| --- | --- | --- |
| USR-1 | Keyboard navigation on: click a card, Tab to another, ⌃Tab. Focus leaves the card, but no ring shows anywhere; not on Person in the toolbar. Right does not reach Place; Return arms nothing | Fix → U-1 |
| USR-2 | From a focused card, ⌃Tab ×3 puts focus on Connect; ×4 goes to the Citations panel | Fix → U-1 (same cause: ⌃Tab walks the toolbar's controls one by one instead of landing on its one stop) |
| USR-3 | Add Person / Event / Place / Organization unreachable by keyboard at all | Fix → U-1 |
| USR-4 | In the Citations panel Tab walks its buttons then leaves for the sidebar; user expects Tab to cycle within a region and only region keys to leave | Rejected (user, 2026-12-18): Tab moving through the whole window is the macOS idiom (one key-view loop; a pane is one stop, not a trap); the current rule stays |

### Fix plan U1
**U-1 — ⌃Tab from the cards never lands on the toolbar's one stop; the kinds are unreachable** (from USR-1, USR-2, USR-3)
Files: start at `EvidenceGraphPalette.swift` (the `pvKeyboardCursor` container, its `@FocusState`, `entry`, `isDisabled`, which buttons are `.focusable(false)`), the view that carries out `EvidenceGraphModel.sectionRequest` (the `FocusClaim` write for `.toolbar` / `.citations`), `GraphCanvasDocumentView` (`controlTab` handling: is ⌃Tab consumed by the canvas, or does it also fall through to AppKit's key-view loop?), `DesignSystem/Components/KeyboardCursor/PVKeyboardCursor.swift`, `EvidenceGraphPageSection`.
Symptoms (keyboard navigation on, the user's app): ⌃Tab #1 from a card → focus leaves the card, no ring visible; #2 nothing visible; #3 → Connect has the system focus ring; #4 → Citations panel. Person/Event/Place/Organization are never reached; Right and Return in the toolbar do nothing. So: the claim does not land on the container (or lands with no cursor/ring), and something — likely AppKit's own ⌃Tab "next key view" — walks focusable children one at a time, with the kind buttons not in that loop and Connect/Select still individually focusable.
Failing test first: wherever a test reaches it. At least: (a) a hosted test that ⌃Tab with keyboard navigation on is consumed by the canvas (`keyDown`/`performKeyEquivalent` returns handled; the window's first responder does not advance through `selectNextKeyView`); (b) a pure test that the palette's cursor `ids` include every kind and `entry` resolves to Person when nothing is armed (AC-2.1); (c) that the palette's tool buttons are not separate focus stops (no `.focusable` on Connect/Select outside the container). Hosted windows cannot turn keyboard navigation on (D-14), so the landing itself stays a manual check.
Do: find the cause by reading code and tests, fix it so ⌃Tab from the cards lands on the toolbar's single stop with the ring on Person (or the armed tool), arrows move, Return arms, and the next ⌃Tab goes to Citations (AC-1.1–1.4, AC-2.1–2.3). Same check for the Citations list's stop. Do not change the plan's Decisions; if the cause needs a different design than D-1–D-8, stop and report with the evidence. If the cause cannot be confirmed by reading code, stop and give one exact, temporary logging change and the steps for the user to run (the user runs app checks; do not drive the app).
Check: the new tests pass; `scripts/test.sh swift -only-testing:` the touched suites pass; scripts/lint.sh PASS. Manual check step 1 on the user's Mac.

U1 implementer: **stopped**, no commits. Code reads right: the canvas consumes ⌃Tab (`controlTabWithNavigationOnAsksForTheToolbar`), palette buttons are `.focusable(false)`, cursor ids cover every kind. Symptoms (system ring on Connect, no ring on #1/#2) disagree with the code: either the `FocusClaim` write of `.palette` does not take first responder from the AppKit canvas (hypothesis: a canvas release request calling `makeFirstResponder(hostingView)` before the claim), or the build was stale. Next: confirm the build, then a temporary `NSLog` (`S19-19-U1`) at canvas keyDown/become/resign, `carryOut`, `onChange(of: focus)`, the cursor's `isFocused` and `handle`, and `isFullKeyboardAccessEnabled`, run by the user.

User round 1 closed without a code change: after a clean build the user's symptoms changed, so USR-1–USR-3 were a stale build (superseded by USR-5).

## User round 2 — implementer + review
Batch: USR-5–USR-7 (user, 2026-12-18). Path chosen by the user: implementer + review.

| ID | Note | Decision |
| --- | --- | --- |
| USR-5 | Clean build, keyboard navigation on: click a card, Tab once, ⌃Tab → nothing visible; ⌃Tab again → nothing; third ⌃Tab → toolbar | Fix → U-2 |
| USR-6 | The toolbar remembers its cursor (Add Organization) across a click on a card and ⌃Tab back | Working as planned (AC-2.6, D-4–D-6); user told, no change |
| USR-7 | Any Shift chord (Shift-Tab, ⌃⇧Tab, Shift-arrows) lights Select | Fix → U-3; user chose "only during a drag" |

### Fix plan U2
**U-2 — ⌃Tab from the cards takes three presses to reach the toolbar** (from USR-5)
Files: start at `GraphCanvasDocumentView.keyDown` (⌃Tab branch), `EvidenceGraphView` (`onControlTab`, `carryOut`, the float's ⌃Tab handler near line 439), `EvidenceGraphModel+CardFocus.swift` (`moveSection`), `EvidenceGraphPageSection.swift`, `PVKeyboardCursor.swift`, `FocusClaim.swift`.
Symptom: from a focused card (after one Tab), ⌃Tab #1 and #2 show nothing; #3 lands on the toolbar (with the cursor working: arrows and Return work once there). Expected: #1 lands on the toolbar (AC-1.1).
Suspects to rule in or out: (a) the request is carried out but the `FocusClaim` write lands on something with no visible ring (a `pvFocusRegion` / page section container, the page header, a float's container) before the palette; (b) `moveSection` steps more than once per press (a press handled by both the canvas and the float's own ⌃Tab handler, or `sectionRequest` changes twice); (c) the canvas does not consume the first press(es) and AppKit's key-view loop walks invisible stops (`controlTabWithNavigationOnAsksForTheToolbar` says it does consume it, but check the path after one Tab from a clicked card); (d) the first claim does not take first responder from the AppKit canvas and only a later press does.
Failing test first: wherever a test reaches the cause (a model test that one ⌃Tab from `.cards` yields exactly one `sectionRequest` for `.toolbar`; a hosted test that the canvas consumes ⌃Tab after click + Tab; a count of `moveSection` per press). Hosted windows cannot turn keyboard navigation on (D-14), so the landing stays a manual check.
Do: find and fix the cause so one ⌃Tab from the cards lands on the toolbar's stop, one more on the Citations, one more back on the cards, and ⌃⇧Tab the reverse. If reading code and tests cannot confirm the cause, stop and give one exact, temporary `NSLog` change (prefix `S19-19-U2`: canvas keyDown on ⌃Tab with `onKey`'s result and the window's first responder 0.3 s later; canvas become/resign; `carryOut` with section and `focus`; `onChange(of: focus)`; the cursor's `isFocused` change and `handle`'s key) and steps for the user to run; do not commit it.
Check: new tests pass; the touched suites pass; scripts/lint.sh PASS. Manual check step 1 on the user's Mac.

**U-3 — Shift alone lights nothing; only a Shift-drag on empty canvas selects** (from USR-7)
Files: `EvidenceCanvasInputMode.swift`, `EvidenceGraphModel.swift` / `+Selection.swift` (`shiftSelectHeld`, `setShiftSelectHeld`), `EvidenceGraphDocument.swift:263-266`, `GraphCanvasDocumentView.swift` (`installShiftTracking` / `removeShiftTracking`), `GraphCanvasPointerController` (`shiftHeld`, `onShiftHeldChanged`), `EvidenceGraphPalette.swift` (Select's lit state), the tool docs in `EvidenceGraphTool.swift:4` and `EvidenceGraphModel.swift:25-30`.
Failing test first: (a) a model/palette test that holding Shift with nothing armed does not light Select (`isArmed(.select)` false, input mode idle); (b) a pointer/hosted test that a mouse-down with Shift on empty canvas, then a drag, draws the selection rectangle and selects, as today (reuse the existing Shift-drag test if there is one); (c) Shift-click on a card still adds or removes it from the selection.
Do: decide "Shift engages Select" at mouse-down on empty canvas (from the event's modifier flags) for that drag only, instead of tracking Shift held. Select's button lights only when Select is armed. Remove the held-Shift tracking and its model state if nothing else needs it (find every reader first; delete, don't leave it dead). Update the doc comments and the canvas README's Keys section if it describes held Shift.
Check: tests pass; `rg "shiftSelectHeld|onShiftHeldChanged|installShiftTracking" macos` prints only what remains in use; scripts/lint.sh PASS.

U2 implementer: U-3 done in `9713f316e` (held-Shift tracking removed; `holdingShiftDoesNotEngageSelect` red first). U-2 **stopped**: ruled out a double step and an unconsumed ⌃Tab; leading suspect (d), the `FocusClaim` write of `.palette` counts as done (`focus == .palette`) without SwiftUI taking first responder from the AppKit canvas. Temporary `S19-19-U2` logging to be applied uncommitted and run by the user.
Quick review (U-3): Clean. Nit: `QCK-1 · L10n.swift:2468 · Select tooltip "Hold Shift to select" → "Shift-drag to select"` (rides the U-2 fix).
Gate (--no-perf) at `9713f316e`: PASS.

User's `S19-19-U2` log (click a card, Tab, ⌃Tab ×3):
```
S19-19-U2 canvas become
S19-19-U2 canvas resign
S19-19-U2 focus nil -> Optional(Provenencia.EvidenceGraphFocus.palette)
S19-19-U2 cursor isFocused=1
```
Reading: no `keyDown ctrlTab` and no `carryOut` line at all. The canvas's `keyDown` never sees ⌃Tab in the real app; something earlier in the event path (a `performKeyEquivalent` on an ancestor hosting view, SwiftUI's own focus movement, the window's key-view handling) takes it and walks AppKit's key-view loop: the canvas resigns, two stops with no ring, then the palette container by the system loop (focus set by SwiftUI, not by `carryOut`). The hosted test passes because `pressKey` calls `window.sendEvent` on a window the system does not route the same way. Suspect (d) is out; (c) is in.

### Fix plan U2b
**U-2 — Take ⌃Tab before AppKit and SwiftUI walk the key-view loop** (from USR-5)
Files: `GraphCanvasDocumentView.swift` (keyDown ⌃Tab branch), whatever view or window first sees ⌃Tab in the real path (find it: `performKeyEquivalent` overrides, SwiftUI hosting, `WorkspaceView`'s region handling, `NSWindow` subclass if any), `EvidenceGraphView.swift`, tests; `L10n.swift:2468` + catalog + `EvidenceGraphModelTests.swift:3554` (QCK-1).
First: remove the temporary `S19-19-U2` logging (`git diff` shows it in `GraphCanvasDocumentView.swift`, `EvidenceGraphView.swift`, `PVKeyboardCursor.swift`; restore those hunks; it must never be committed).
Failing test first: a hosted test that sends ⌃Tab the way the real app routes it (through `NSApp.sendEvent`, or `performKeyEquivalent` on the window before `keyDown`, as Control-modified keys are routed) with navigation on and the canvas first responder → `sectionRequest == .palette` and the canvas does not resign. It must fail today. If no hosted path reproduces the real routing, say so and why.
Do: make the canvas take ⌃Tab / ⌃⇧Tab with keyboard navigation on before the key-view loop does (e.g. `performKeyEquivalent` on `GraphCanvasDocumentView` when it is first responder, returning true after `onKey`), so one press yields one `sectionRequest` and `carryOut` lands the claim. Keep navigation-off behavior (⌃Tab leaves through the key loop, AC-1.7). Check the same for the floats' `onControlTab` handlers (palette, Citations) so ⌃Tab from them is not also taken by the loop. QCK-1: Select tooltip to "Shift-drag to select" (or the nearest existing wording), with the string test.
Check: the new test fails before and passes after; the touched suites pass; `git diff` holds no `S19-19-U2`; scripts/lint.sh PASS. Manual check step 1 on the user's Mac.

U2b implementer: `14de8d199`. Logging removed; `GraphCanvasDocumentView.performKeyEquivalent` takes ⌃Tab/⌃⇧Tab when first responder with navigation on (falls through to `super` when off); `controlTabAsAKeyEquivalentAsksForTheToolbarOnce` red first (key equivalent returned false, `sectionRequest` nil), green after; Select tooltip "Shift-drag to select". Floats' `onControlTab` not verifiable in hosted tests.
Quick review (U-2): Clean. QCK-1 (minor, low): floats' ⌃Tab untested on the real route → manual check. QCK-2 (minor): navigation-off on the key-equivalent route has no test. QCK-3 (nit): `keyDown`'s ⌃Tab branch comment should say only hosted tests reach it now. Taken to the user (step 9: a finding after hand-off goes to the user).
Full gate at `14de8d199`: PASS.

## User round 3 — implementer + review
Batch: USR-8 (user, 2026-12-18), with QCK-2 and QCK-3 from the U2b review. Path chosen by the user: implementer + review. The user also asked for a step back over the whole keyboard-region design (fourth round on this feature: "a code smell"); product changes are open if they simplify it. That runs in parallel as a read-only design review; its result may replace U-4.

| ID | Note | Decision |
| --- | --- | --- |
| USR-8 | ⌃Tab cards → toolbar → Citations works; from the Citations panel ⌃Tab walks its buttons (Artifact dropdown, Open, Add, Collapse) then leaves for Sources in the sidebar; never back to the cards | Fix → U-4 (QCK-1 confirmed) |
| QCK-2 | Navigation off: no test on the key-equivalent route | Fix → U-4 |
| QCK-3 | `keyDown`'s ⌃Tab branch comment: only hosted tests reach it now | Fix → U-4 |

### Fix plan U3
**U-4 — ⌃Tab from inside a float is taken by the window's key-view loop** (from USR-8, QCK-1, QCK-2, QCK-3)
Files: `EvidenceGraphView.swift` (`onControlTab`, `carryOut`, the Citations float), `GraphCanvasDocumentView.swift` (`performKeyEquivalent`, `keyDown` comment), a shared piece if one is needed (kit layer per `add-ui-component`), tests.
Cause (same as U-2): ⌃Tab reaches the window's key-equivalent phase before SwiftUI's `onKeyPress`; nothing claims it there, so the window walks the key-view loop. The palette works only because its `pvKeyboardCursor` container is the focused stop; the Citations panel's buttons are ordinary stops.
Failing test first: a hosted test sending ⌃Tab through `window.performKeyEquivalent` while focus is in the Citations float (or its stand-in view) → one `sectionRequest` for `.cards`; ⌃⇧Tab → `.palette`. QCK-2: with `keyboardNavigation = { false }`, the canvas first responder, the same route → `sectionRequest == nil`.
Do: one key-equivalent catch for ⌃Tab/⌃⇧Tab that both floats use while focus is inside them (e.g. an `NSViewRepresentable` whose `performKeyEquivalent` checks that the window's first responder is inside its float and navigation is on, then calls the same `move`), replacing `onControlTab`'s `onKeyPress` path; no second copy of the canvas's rule. Also check where the first ⌃Tab into Citations lands: D-7 says the selected Citation in the list (else New Citation), not the panel's toolbar. QCK-3: correct the `keyDown` comment.
Check: tests pass; scripts/lint.sh PASS; manual check on the user's Mac (cards → toolbar → Citations → cards and back, one press each).

U3 implementer: `8bfb2dcf7`. `ControlTabCatcher` (`NSViewRepresentable`, `performKeyEquivalent`) on `EvidenceGraphCitationsControl`, taking ⌃Tab when navigation is on and the first responder is a view inside the float; QCK-2 and QCK-3 done; tests not run red (new type). A first suite run failed `aClickOnTheOpenRowsCardKeepsTheRowsKeys` once, then passed: a second intermittent hosted keyboard test after GATE-2.

Design step back (read-only Plan agent, user's ask): root cause is catching a window-wide chord (⌃Tab) with view-local handlers, one per surface (canvas `performKeyEquivalent`, canvas `keyDown`, float `onKeyPress`, now the float catcher), while AppKit's key-equivalent phase walks the key-view loop first; ⌃` works first time because it is a menu item. Options: **A** Next/Previous Section as Graph menu items on ⌃Tab/⌃⇧Tab (focused scene values, disabled off the cards page; navigation off → `selectNextKeyView`), replaces D-3, no AC change, −60/+40 lines, hosted test through `NSApp.mainMenu.performKeyEquivalent`; risk: confirm a menu sees ⌃Tab before the window's walk. **B** floats in the ⌃` cycle (breaks two settled region rules). **C** floats stop being keyboard sections; their commands move to the Graph menu (relies on SwiftUI's geometric key-view order). Deeper root not proposed now: the cards trap Tab (`GraphCanvasFocus.step` wraps). Recommendation: A. To user (changes D-3).

**User decision (2026-12-18): "Switch to menu items"** (option A). D-3 is replaced; ACs unchanged.

### Fix plan U4
**U-5 — ⌃Tab / ⌃⇧Tab are Graph menu items, the one catch for section moves** (from USR-8, design step back option A; supersedes U-2's and U-4's catches)
Files: `macos/App/App/ProvenenciaApp.swift` (a `CommandMenu` "Graph", beside how Next Region is built at :133-145), a focused scene value for the graph page (pattern: `ConclusionSectionsFocusedKey`, `ConclusionDetailPage.swift:64-73`; and how `WorkspaceRegion.swift:47-49` publishes which region holds the keys), `EvidenceGraphView.swift` (publish the value; delete `onControlTab`, `ControlTabCatcher`, `ControlTabCatcherView` and their call sites, including the one in `EvidenceGraphCitationsControl.swift`), `GraphCanvasDocumentView.swift` (delete `performKeyEquivalent`'s ⌃Tab catch and `keyDown`'s ⌃Tab branch), `Kit/GraphCanvasKey.swift` (delete `.controlTab` / `.controlBackTab` if nothing else uses them), `EvidenceGraphModel+Selection.swift:61-63` (their `handleKey` case), `L10n.swift` + `Localizable.xcstrings` (two item titles: "Next Section", "Previous Section"; `add-localized-string`), tests, docs.
Design:
- Two items, Next Section (⌃Tab) and Previous Section (⌃⇧Tab), in a new Graph menu (S19-22's first slice; S19-22 adds the rest). Enabled only while the Evidence graph's cards page is the focused scene's page and the composer is not showing; disabled elsewhere, so ⌃Tab keeps the window's own meaning on other pages.
- The action: with keyboard navigation on (`NSApp.isFullKeyboardAccessEnabled`), `model.moveSection(from: current, step)`; with it off, `NSApp.keyWindow?.selectNextKeyView(nil)` / `selectPreviousKeyView(nil)` so AC-1.7 holds. Consider whether the item should instead be disabled with navigation off, letting the window handle ⌃Tab natively; pick the one that keeps AC-1.7 and say which.
- `current` section: the cards when `model.canvasHasKeys`; else the float whose region holds focus, published as a focused value by each float (toolbar, Citations). One source; no per-control mapping.
- Everything after the request stays: `EvidenceGraphPageSection`, `sectionRequest`, `carryOut`, `FocusClaim`, `GraphCanvasKeysRequest`, `pvKeyboardCursor`.
Failing test first: a hosted test that sends ⌃Tab through `NSApp.mainMenu?.performKeyEquivalent(with:)` (or the SwiftUI command's action through the same route the app uses) with the graph page focused → one `sectionRequest` from the right section; ⌃⇧Tab the reverse; on a page that is not the graph the item is disabled and returns false. Pure tests for working out `current`. Delete the routing tests that only covered the deleted catches (`controlTabAsAKeyEquivalent…`, `controlTabFromInsideTheCitationsFloat…`, `controlTabFromInsideAFloatWithNavigationOff…`, `controlTabWithNavigationOnAsksForTheToolbar` if it only covers keyDown); keep `controlTabWithNavigationOffFollowsTheKeyLoop` if it still means something, else replace it with the menu-route equivalent.
Ordering risk: whether a menu item sees ⌃Tab before AppKit/SwiftUI's key-view walk in a running app with keyboard navigation on cannot be proven in a hosted test. Build A; the user checks it. If it does not fire, report it and do not add per-view catches back; the next step is one app-level `NSEvent.addLocalMonitorForEvents(matching: .keyDown)` that routes ⌃Tab to the same menu action, decided with the user.
Docs: plan D-3 rewritten as the menu items, marked "(user, 2026-12-18, replacing the per-view catch)", and the Landed note; the canvas README Keys section; `docs/macos-client-patterns.md` "One Tab stop, a cursor inside (S19-19)" paragraph (⌃Tab is a Graph menu item); the S19-22 scope entry in `docs/deployment-plan/spike-19/deployment-plan.md` (the Graph menu exists with Next/Previous Section; S19-22 adds the rest).
Check: `rg "onControlTab|ControlTabCatcher|controlTab\b|controlBackTab" macos/App` empty (or only the menu); the new tests pass; the touched suites pass; scripts/lint.sh PASS. Manual check on the user's Mac: from a card, the toolbar, inside the Citations panel (on its dropdown and buttons, and the list), and a card's open row, ⌃Tab makes one section move each, cards → toolbar → Citations → cards, ⌃⇧Tab back; with keyboard navigation off, ⌃Tab leaves the canvas as before; on another page ⌃Tab behaves as the system's.

U4 implementer: `d2b3c1b11`. Graph menu (`GraphCommands`) with Next/Previous Section; `EvidenceGraphSectionMove` focused scene value; `moveSectionFromMenu` (cards while `canvasHasKeys`, else the float's published section); navigation off → `selectNext/PreviousKeyView`; every per-view catch and `GraphCanvasKey.controlTab/.controlBackTab` deleted; model tests added, five hosted routing tests deleted; D-3 rewritten. Menu route itself untestable hosted (no focused scene).
Quick review (U-5): Changes needed. QCK-1 major: ⌃Tab in a sheet over the graph moves the page behind it (no `showsSheet` guard; the region navigator has one, `WorkspaceRegion.swift:134`). QCK-2 minor: ⌃Tab from the sidebar/toolbar jumps into the graph's palette (`currentSection` defaults to `.cards`). QCK-3 minor, low: `floatSection` captured `@FocusedValue` may be stale in the escaping closure (mirror into `@State` as `WorkspaceRegion.swift:110-111`). QCK-4 minor: stale docs (plan STEP-2 and Codebase-fit row; `docs/ideas/graph-canvas-second-host.md:30`). QCK-5 nit: AppKit calls in the model. Citations controls are SwiftUI, so `focusedValue` sees them (no finding).
Gate (--no-perf) at `d2b3c1b11`: FAIL xcode-test (431 s, Mac loaded): `typingDuringARevealKeepsTheListUnderTheField` (`#expect(viewport.isRevealing)` at :673 races the reveal; also failed in the implementer's run) and `artifactSwitchShowsAFailedCitationLoad` (`CitationComposerModelTests.swift:1536-1537`). Both pre-existing and timing-dependent.
User chose: implementer + review for the batch.

### Fix plan U5
**U-6 — Next Section falls back to the window's ⌃Tab under a sheet** (from QCK-1)
Files: `EvidenceGraphModel+CardFocus.swift` (`moveSectionFromMenu`), `EvidenceGraphView.swift` (the published closure), `WorkspaceLeaveCheck` (`showsSheet`).
Failing test first: model test beside `aSectionMoveWithNavigationOffStepsTheKeyLoop`: a sheet up → the key-loop step runs, no `sectionRequest`.
Do: take the key-loop branch while a sheet is up, fed from the same `showsSheet` the region navigator uses (injected).

**U-7 — Section moves only while the page holds the keyboard** (from QCK-2, QCK-3)
Files: same, plus `WorkspaceRegion.swift` (`holding(focused:appKitResponder:)`, the `workspaceRegion` focused value, `keyWindowHasAppKitResponder`).
Failing test first: focus in the sidebar or the window toolbar → key-loop step, no `sectionRequest`; focus in the page → section move.
Do: gate on the window region being `.page` via the existing helper; otherwise the key loop. Mirror `floatSection` (and the region) into live state the way `WorkspaceRegionNavigator` does (`onChange(…, initial: true)` into `@State`), and read that in the closure.

**U-8 — Keep the model AppKit-free** (from QCK-5)
Do: pass navigation state, the sheet flag and the key-loop step into `moveSectionFromMenu` from the view's closure; no `NSApp` in the model.

**U-9 — Stale docs** (from QCK-4)
Do: plan STEP-2's ⌃Tab text points to the Graph menu (D-3); drop "cases" from the Codebase-fit row (:171); remove the Control-Tab clause in `docs/ideas/graph-canvas-second-host.md:30` (an edit to an existing line, no new idea content).

**U-10 — Two racy tests made deterministic** (from the gate)
Files: `EvidenceGraphKeyRoutingHostedTests.swift:~662-680` (`typingDuringARevealKeepsTheListUnderTheField`), `CitationComposerModelTests.swift:1488-1540` (`artifactSwitchShowsAFailedCitationLoad`).
Do: find why each depends on timing and remove the dependence (for the reveal: control the reveal's clock/duration or check `isRevealing` before anything can end it; for the composer: await the load's completion instead of a timed wait). No retries, no longer waits, no repeat runs (working rule). Keep what each test proves. If a cause is in product code, fix it there.
Check (all): new tests pass; touched suites pass; scripts/lint.sh PASS. Manual check: ⌃Tab with New Term open moves within the sheet; from the sidebar ⌃Tab behaves as before; from Citations ⌃Tab goes to the cards.

U5 implementer: `40636ddb6`, `e9090109c`. U-6–U-10 done: `moveSectionFromMenu(keyboardNavigation:sheetUp:pageHoldsKeys:leaveByKeyLoop:)`, region and float section mirrored into `@State`; reveal clock seam `GraphCanvasViewportController.clock` (default `CACurrentMediaTime`); composer test on `waitForEvent`. 103 tests in 3 suites PASS.
Quick review (U5): Clean. Leftovers: `import AppKit` still in `EvidenceGraphModel+CardFocus.swift:1`; T-2 does not list `aSectionMoveUnderASheetOrOutsideThePageStepsTheKeyLoop`; `GraphCommands` comment could name the key-loop fallback.
Full gate at `e9090109c`: FAIL xcode-test (478 s; Spotlight `mds_stores` at 162% CPU): `returnOnAConnectionEditsItsTerm` (`EvidenceGraphModelTests.swift:3934`, `waitUntil`'s fixed 2 s deadline). perf PASS. Same cause as U-10's composer test: 119 `waitUntil` uses carry a 2 s deadline that a loaded Mac can miss. To user.

User chose: quick fix (orchestrator). `returnOnAConnectionEditsItsTerm` waits with `waitForEvent`; `import AppKit` removed from `EvidenceGraphModel+CardFocus.swift`; T-2 lists the sheet/page test; `GraphCommands` comment names the key-loop fallback. Full gate PASS (xcode-test 473 s; swift-perf PASS after a busy-Mac wait). Follow-up proposed, home not chosen: audit the 119 `waitUntil` uses for events the code always reaches.

## User round 4 — implementer + review
Batch: USR-9, USR-10 (user, 2026-12-18). Path chosen by the user: implementer + review.

| ID | Note | Decision |
| --- | --- | --- |
| USR-9 | Graph menu: ⌃Tab cards → toolbar → Citations list works; from the list ⌃Tab goes to an invisible stop, then Sources in the sidebar; never back to the cards | Fix → U-11 |
| USR-10 | Citations panel's top buttons (Artifact dropdown, Open, Add, Collapse) not reached by ⌃Tab; Shift-Tab from the list reaches them | Working as planned (D-7: ⌃Tab lands on the list, the buttons are ordinary Tab stops) |

### Fix plan U6
**U-11 — Next Section from the Citations list walks the key loop instead of moving to the cards** (from USR-9)
Files: `EvidenceGraphView.swift` (the `focusedSceneValue` closure ~:396-423, `floatSection` / `focusedRegion` mirrors), `EvidenceGraphCitationsControl.swift` (`.focusedValue(\.evidenceGraphFloatSection, .citations)` at :37 on the host; the list's `pvKeyboardCursor` at ~:320), `EvidenceGraphModel+CardFocus.swift` (`moveSectionFromMenu`), `ProvenenciaApp.swift` (`GraphCommands`), `WorkspaceRegion.swift` (`holding`, `keyWindowHasAppKitResponder`), `PVKeyboardCursor.swift`.
Symptom (user's Mac, keyboard navigation on): ⌃Tab from a card → toolbar; again → the Citations list (cursor on the selected Citation); again → an invisible stop; again → Sources in the sidebar. So from the list, the item is either disabled (`sectionMove == nil`, the window's own ⌃Tab walks the loop), or enabled but takes the key-loop branch (`keyboardNavigation`, `sheetUp`, or `pageHoldsKeys` false: `focusedRegion` nil and no AppKit responder), or the list consumes ⌃Tab before the menu. The palette's identical `pvKeyboardCursor` stop works, so compare the two floats' paths (where each `.focusedValue` sits relative to the focused container, which focused values the list's container exposes, whether the Citations host's focus is in the same scene focus chain as `.workspaceRegion(.page)`).
First: find the cause by reading code. If reading cannot settle it, stop and give one exact, temporary, uncommitted `NSLog` change (prefix `S19-19-U6`: in `GraphCommands` the item's enabled state when the menu validates; in the published closure `floatSection`, `focusedRegion`, `keyWindowHasAppKitResponder`, `sheetUp`, navigation, and which branch ran; in `PVKeyboardCursor.handle` any ⌃Tab it sees) and the steps for the user. Apply the logging yourself, build, and leave it uncommitted.
Failing test first once the cause is known: a model or hosted test at the layer the cause lives in (e.g. the float section or region the closure reads with focus on the Citations list's stop; or the cursor not consuming ⌃Tab).
Do: fix the cause so ⌃Tab from the list (and from the panel's buttons) moves to the cards, ⌃⇧Tab to the toolbar. No per-view ⌃Tab catches (D-3).
Check: tests pass; touched suites pass; scripts/lint.sh PASS. Manual check: cards → toolbar → Citations → cards and back, one press each; from a Citations button too.

U6 implementer: stopped for a log; temporary `S19-19-U6` logging applied uncommitted in `EvidenceGraphView.swift`, `ProvenenciaApp.swift`, `PVKeyboardCursor.swift`.
User's log (four ⌃Tab presses; menu-validation lines omitted, the item was enabled throughout):
```
closure step=next floatSection=nil focusedRegion=page appKitResponder=1 held=page nav=1 sheetUp=0 canvasHasKeys=1 focus=nil firstResponder=GraphCanvasDocumentView -> section move
closure step=next floatSection=palette focusedRegion=page appKitResponder=1 held=page nav=1 sheetUp=0 canvasHasKeys=0 focus=palette firstResponder=SwiftUI.KeyViewProxy -> section move
closure step=next floatSection=citations focusedRegion=page appKitResponder=1 held=page nav=1 sheetUp=0 canvasHasKeys=0 focus=citationList firstResponder=SwiftUI.KeyViewProxy -> section move
closure step=next floatSection=nil focusedRegion=nil appKitResponder=0 held=nil nav=1 sheetUp=0 canvasHasKeys=0 focus=nil firstResponder=SwiftUI.AppKitWindow -> key loop
```
Reading: the menu fires every time and the third press correctly asks for the cards. The hand-back fails: after `carryOut(.cards)` the canvas never becomes first responder; the window itself is (the invisible stop), so nothing holds the keys, the page region is not held, and the fourth press steps the key loop to Sources. Cards → toolbar → Citations works because those are `FocusClaim` writes; Citations → cards is the one move that goes through `GraphCanvasKeysRequest` / `takeKeys` from a SwiftUI-focused stop. Likely: `focus = nil` releasing SwiftUI focus lands after (or races) `takeKeys`' `makeFirstResponder(canvas)`, so the window ends as first responder.

### Fix plan U7
**U-12 — A move to the cards from a float leaves the canvas first responder** (from USR-9)
Files: `EvidenceGraphView.swift` (`carryOut`'s `.cards` branch, the `focus = nil` on keys gained, `cardsKeysRequest`), `GraphCanvasScrollView.swift` (~:135-137, the request's generation), `GraphCanvasDocumentView.swift` (`takeKeys(arrival:)`, become/resign), `EvidenceGraphModel+CardFocus.swift` (`keysChanged`), `FocusClaim.swift` if the fix settles like a claim.
First: remove the temporary `S19-19-U6` logging (`git diff` shows it in the three files; restore those hunks; never commit it).
Failing test first: a hosted test in `EvidenceGraphKeyRoutingHostedTests` where a SwiftUI focusable inside a float holds focus (write the view's `@FocusState` to `.citationList`, or a stand-in focusable float, and settle until the window's first responder is not the canvas), then `moveSection(from: .citations, .next)` → after settling, `rig.window.firstResponder === rig.document`, `model.canvasHasKeys`, a card focused. It must fail today (the window ends as first responder). If a hosted window cannot give a SwiftUI focusable focus, say so and why.
Do: order the hand-back so the canvas ends first responder: release SwiftUI focus first, then take the keys once the release has landed (or re-take if the window became first responder after `takeKeys`), the way `FocusClaim` re-writes until it settles. No per-view ⌃Tab catch (D-3). Keep `aCardsRequestGivesTheCanvasTheKeys` passing.
Check: test red then green; touched suites pass; `git diff` holds no `S19-19-U6`; scripts/lint.sh PASS. Manual check: cards → toolbar → Citations → cards, ⌃⇧Tab back, one press each.

U7 implementer: `68b6ddd6a`. Logging removed. `carryOut(.cards)` goes through `FocusClaim.claim` (release `focus`, fresh `cardsKeysGeneration`, set `cardsKeysRequest`; `isDone` = `model.canvasHasKeys`), so the ask repeats if the focus release lands after `takeKeys`. `aCardsRequestFromAFloatsFocusEndsWithTheCanvasKeys` red first, green after; 51 tests in two suites PASS. Review and gate held until the user's `main` comparison (USR-11) is done, since both use this checkout.

| ID | Note | Decision |
| --- | --- | --- |
| USR-11 | Moving cards and adding properties feels choppy | Pending: the user compares a `main` build first. Lead: the U6 log shows `GraphCommands` re-validating hundreds of times for four presses, so the graph page republishes the menu's closure on every body run; also this PR's `@State` mirrors and per-publish spoken names |

Quick review (U-12): Clean. QCK-1 minor: the new test does not assert a float holds the keys before the cards move. QCK-2 nit: comment says "until", `FocusClaim` re-asks once. QCK-3 nit: `cardsKeysGeneration` has no doc comment.
Gate (--no-perf) at `9de03221a` (code `68b6ddd6a`): PASS.
USR-11: the user's `main` build is smooth, so the regression is this PR's. User chose: implementer (queued after the gate), with QCK-1–3 riding along.

### Fix plan U8
**U-13 — Graph dragging and adding properties are choppy on this branch, smooth on `main`** (from USR-11)
Files: `EvidenceGraphView.swift` (`EvidenceGraphContent`: the `focusedSceneValue(\.evidenceGraphSectionMove, …)` closure, the `@FocusedValue`→`@State` mirrors `floatSection` / `focusedRegion`, `cardsKeysGeneration`), `ProvenenciaApp.swift` (`GraphCommands`), `EvidenceGraphDocument.swift` (`publishHitTargets`, `hitTargets(…text:cardinalityByKey:)`, the `spoken:` closures), `EvidenceCardText.swift` (`EvidenceCardSpokenRows`), `GraphCanvasItemLayer.swift` (`hitTargetsChanged`, `applyElements`), `GraphCanvasPointerController.swift` (`hitTargets` `didSet`), `PVKeyboardCursor.swift`.
Evidence: the U6 log printed `GraphCommands validates` hundreds of times for four ⌃Tab presses, so the menu's input changes on every `EvidenceGraphContent` body run (a fresh closure each time). A drag publishes hit targets per move and may re-run that body per frame. This PR also added per-publish work: spoken names for every part of every card (`EvidenceCardSpokenRows` per card, conflict counts), the hit-target diff, element updates.
Do, in order:
1. Measure first. Add a test-only or DEBUG count (no committed logging) of: `EvidenceGraphContent` body runs, `GraphCommands` body runs, `publishHitTargets` calls, `applyElements` calls and spoken-name builds, during a simulated drag of one card over N moves and during one property save, in a hosted rig. Compare with `main`'s path where it still exists (e.g. hit-target publishes). Record the numbers in your report.
2. Fix what the numbers show. Expected: publish the section move as a stable value (a struct or class identity that does not change per render, holding a reference to the model; or read the live state inside the action, not captured), so the menu does not re-validate per frame; keep the focus mirrors from forcing `EvidenceGraphContent` (and so the canvas host) to re-render on unrelated changes (scope them to a small child view or the model); build spoken names and conflict counts only for cards whose targets changed, or lazily when VoiceOver reads (`accessibilityLabel` read on demand like the custom actions), not on every publish; skip the hit-target publish during a drag if `main` did.
3. A count test: one card's drag over N moves runs the graph page body and `GraphCommands` at most a small constant number of times, and builds spoken names for at most the moved card; it must fail on this branch's head and pass after.
Also: QCK-1 assert in `aCardsRequestFromAFloatsFocusEndsWithTheCanvasKeys` that a float holds the keys before the cards move (`rig.window.firstResponder` is neither nil, the window nor the document, or the model's focus is `.citationList`); QCK-2 reword the `carryOut` comment ("made once more a turn later if the canvas does not hold them"); QCK-3 doc comment on `cardsKeysGeneration`.
Check: the count test red then green; touched suites pass; `scripts/perf.sh` swift timing still PASS; scripts/lint.sh PASS. Manual check: dragging cards and adding a property feel as smooth as `main`.

U8 implementer: `6943f4443`. Cause: a render feedback loop. `EvidenceGraphContent` read two `@FocusedValue`s and published a fresh `focusedSceneValue` closure each body run, so the page re-rendered without end (240 body runs over 40 idle turns; 625–673 over a 40-move drag; 305 for one property save). Fix: one stable `EvidenceGraphSectionMove` object in `@State`, filled by a background `EvidenceGraphMoveInputs` view that reads the focused values; page mirrors removed. After: idle 0, drag 1, save 2. Spoken names were constant per publish (3 publishes, 24 names), so not changed. With the loop gone, the U-12 hand-back race resurfaced; `carryOut(.cards)` now asks for the keys only once `onChange(of: focus)` sees the release (fallback on `settled`). Count tests `aDragDoesNotRerenderThePagePerMove`, `savingAPropertyRerendersThePageAFewTimes` (not run red: the old code was measured first). DEBUG-only `EvidenceGraphRenderCounts` committed. QCK-1–3 (U-12 review) done. 55 tests in three suites PASS; lint PASS.

Quick review (U-13, quick + performance): Clean. Loop gone; `WorkspaceRegion.swift` unchanged from `main`, no loop. QCK-1 minor: a waiting cards ask (`cardsArrival`) still fires on `settled` after a later ⌃Tab moved to a float, so the canvas can take the keys back (`.palette`/`.citations` branches never clear it). QCK-2 minor: the DEBUG counter is `nonisolated(unsafe)` and bumped from the nonisolated `EvidenceCardSpokenRows.init`; safe today, unenforced. QCK-3 nit: `.menuBody` counted, read by no test. To user (step 9).

Full gate at `6943f4443`: FAIL xcode-test → GATE-3. `aDragDoesNotRerenderThePagePerMove`: `count(.spokenName)` 58 > 32, `count(.elementsApplied)` 23 > 6 (page-body bounds held). It passed in the implementer's three-suite run. Cause (one look): `EvidenceGraphRenderCounts` is process-global and the suite's `.serialized` only orders its own tests; other suites running in parallel in the same process (`aSubjectsPartsAreTheStopsInTabOrder`, `editingSelectsTheRowsCitation` in the log beside it) bump the same counters. Same root as review QCK-2. Fix: count per rig (counters owned by the rig's model or document, bumped at `@MainActor` call sites), not globally. To user with QCK-1–3.

## User round 5 — quick fix
Batch: GATE-3, QCK-1–3 of the U-13 review (user, 2026-12-18). Path chosen by the user: quick fix.

| ID | Note | Decision |
| --- | --- | --- |
| GATE-3 / QCK-2 | Render counters global, polluted by parallel suites; nonisolated bump | Fixed in `5da9574dd` (local): `EvidenceGraphRenderCounts` is a `@MainActor` class owned by each `EvidenceGraphModel` (`@ObservationIgnored`); spoken names counted from the published targets' labels; element rebuilds counted on the canvas's own `GraphCanvasItemLayer` |
| QCK-1 | A waiting cards ask fires after a later move to a float | Fixed in `5da9574dd` (local): a move to a float clears `cardsArrival`. A hosted test could not open the race (passed without the fix), so none is kept |
| QCK-3 | `.menuBody` read by no test | Fixed in `5da9574dd`: dropped, with `.spokenRowsBuilt` |

Touched suites (four, 184 tests): `aCardsRequestFromAFloatsFocusEndsWithTheCanvasKeys` FAIL (`firstResponder === document`, `canvasHasKeys`) with `EvidenceGraphModelTests` running beside it; it PASSED in the full gate at `6943f4443`. The U-13 hand-back asks for the keys when SwiftUI's `focus` state reads nil, not when AppKit's responder change lands, so under load the release can still land after `takeKeys` and leave the window first responder: USR-9 in a rarer form. One look at the cause per step 9; the fix (wait on the AppKit responder, or re-take when the canvas loses the keys to the window itself) is past the quick-fix limits. To user. Not pushed; no gate.

## Cost
Plan: 5,853 words (check-plan-docs info line).

| Round | Agent | Model | Tokens |
| --- | --- | --- | --- |
| 0 | implementer | default | 148k |
| 1 | SEC+PRF | opus | 109k |
| 1 | MNT | opus | 145k |
| 1 | UX | opus | 125k |
| 1 | CON | opus | 173k |
| 1 fix | implementer | default | 213k |
| 2 | MNT | opus | 52k |
| 2 | SEC+PRF | opus | 53k |
| 2 | UX | opus | 70k |
| 2 | CON | opus | 77k |
| 3 | implementer (gate fix) | default | 66k |
| 4 | implementer (gate fix) | default | 92k |
| U1 | implementer (stopped) | default | 100k |
| U2 | implementer | default | 135k |
| U2 | quick reviewer | opus | 41k |
| U2 | implementer (logging) | default | 67k |
| U2b | implementer | default | 84k |
| U2b | quick reviewer | opus | 50k |
| U3 | implementer | default | 98k |
| U3 | design step back | opus | 124k |
| U4 | implementer | default | 131k |
| U4 | quick reviewer | opus | 109k |
| U5 | implementer | default | 107k |
| U5 | quick reviewer | opus | 65k |
| U5 | orchestrator (quick fix) | — | — |
| U6 | implementer (stopped, logging) | default | 98k |
| U7 | implementer | default | 93k |
| U7 | quick reviewer | opus | 56k |
| U8 | implementer | default | 156k |
| U8 | quick reviewer (+PRF) | opus | 60k |
| | **Total** | | **2,897k** |

## Stopped — re-planned (user, 2026-12-18)
After five user rounds the user asked for a step back from `main`. Cause found: S19-18 D-8 (Tab wraps within the cards) takes the canvas out of the key-view loop, so leaving it needs a custom section move (⌃Tab) that hands the keyboard between SwiftUI focus and the AppKit canvas by hand; every round (U1–U8, GATE-3) broke at that hand-off or on ⌃Tab's system meaning. User's decision: Tab leaves the cards after the last card (Shift-Tab before the first), no ⌃Tab section move; regions stay easy to move between. PR closed unmerged; S19-19 re-planned from `main`; this branch kept for its VoiceOver-groups work.

