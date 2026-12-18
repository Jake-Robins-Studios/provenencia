# Ship log — S19-19 Regions and VoiceOver groups

**Plan:** [`S19-19-regions-voiceover.md`](S19-19-regions-voiceover.md) · **Branch:** `s19-19-regions-voiceover` · **PR:** #1342
**State:** ready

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
| | **Total** | | **1,323k** |
