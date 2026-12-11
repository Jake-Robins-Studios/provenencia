# Ship log — S19-09 A negative row

**Plan:** [`S19-09-negative-row.md`](S19-09-negative-row.md) · **Branch:** `s19-09-negative-row` · **PR:** #1242
**State:** ready (after user round 1)

## Round 0 — implement
Head `2be6f86d1`. Lint PASS. Report deviations: version bump 0.79.1 → 0.80.0 (main had moved past the plan's 0.79.0); `GraphCanvasCheckboxStyle.standard` is a computed static (`NSFont` not `Sendable`); `offersNegative` reads `draft.opened`, not the typed value (keeps `typingDoesNotMoveWhatTheDocumentReads` green); the live row builds the checkbox when the layout slot arrives (`syncCheckbox`); gallery has a fourth, focused checkbox; T-6 chooses Role through `controller.choose`; STEP-2 to STEP-6 in one commit. All recorded in the plan's Landed note.

## Round 1 — review
Base `671bae8fe`, head `2be6f86d1`. Gate (beside review): PASS (no perf). Reviewers: CON, MNT, UX, SEC+PRF (route-reviewers.py; none added or skipped).

| ID | Lens | Severity | Title | Decision | Evidence / reason |
| --- | --- | --- | --- | --- | --- |
| CON-1, UX-1 | CON, UX | blocker | A window-routed click on Negative makes the checkbox first responder (D-2 made `acceptsFirstResponder` true when enabled), against AC-1.3 / D-1; the hosted `click` helpers call `mouseDown` directly and skip `NSWindow.sendEvent` | Fix now → F-1 | Read `GraphCanvasCheckboxView.swift:67`; `NSWindow.sendEvent` makes a hit view that accepts first responder before `mouseDown`. Verified by the fix round's red-first window test (CON-1's test) |
| CON-4 (UX outside-lens) | CON | major | Same window step defeats "its control keeps the cursor" when the open row's card is clicked: `GraphCanvasDocumentView.acceptsFirstResponder` is always `true`, and `aClickOnTheOpenRowsCardKeepsTheRowsKeys` calls `rig.document.mouseDown` directly | Fix now → F-1 | `GraphCanvasDocumentView.swift:36,165-170`; S19-08 code in the views this PR works on; small, agreed (S19-08's promise), reversible. Red-first once the test goes through the window |
| MNT-1 | MNT | major | DesignSystem README Switch row still says the canvas kit's toggle reads `PVSwitch`'s statics; the statics stay internal + `nonisolated` for a reader that is gone | Fix now → F-2 | README line 193 unchanged; `PVSwitch.swift:69-79` only read inside the file |
| MNT-2 | MNT | major | Third copy of the hosted press-and-release click helper | Fix now → F-1 | Same-pass cleanup: this PR adds a copy. `grep -rn "NSEvent.mouseEvent" macos/ProvenenciaTests` |
| MNT-3 | MNT | minor | Polarity Bool mapped by hand over the raw string | Fix now → F-3 | Code this PR adds; small accessor on `ObservationRowValues` |
| MNT-4, CON-2 | MNT, CON | minor | Checkbox presence decided in four places; `syncSaving` only hides; `syncCheckbox`'s early return leaves stale `stops` when the value step builds no control | Fix now → F-4 | Read `EvidenceCardLiveRowView.swift` `syncCheckbox`/`syncSaving`/`rebuild` |
| PRF-1 | PRF | minor | Every row measures the NOT pill, positive or not | Fix now → F-5 | `EvidenceCardPartLayouts.swift:189-193` |

No security findings.

Nits (logged): `MNT-5 · EvidenceCardLiveRowView.swift syncCheckbox · controller.step == .value && repeats offersNegative's check` · `MNT-6 · EvidenceCardView.swift:473-475 · pill radius: 3 literal; add pillRadius` · `UX-2 · EvidenceCardLiveRowView.swift:225-231 · rowNegativeHelp only reaches VoiceOver; consider a toolTip` · `CON-3 · EvidenceCardLiveRowHostedTests negativeKeyFlow · also assert the card checkbox's label and help read L10n rowNegative / rowNegativeHelp`

### Fix plan 1

**F-1 — A click through the window keeps the value field's cursor** (from CON-1, UX-1, CON-4, MNT-2)
Files: `macos/ProvenenciaTests/HostedWindow.swift`, `GraphCanvasCheckboxHostedTests.swift`, `EvidenceCardLiveRowHostedTests.swift`, `EvidenceGraphKeyRoutingHostedTests.swift`, `macos/App/Features/GraphCanvas/Kit/GraphCanvasCheckboxView.swift`, `macos/App/Features/GraphCanvas/GraphCanvasDocumentView.swift`. Skill: `add-swift-test`.
Failing test first:
1. Add one free `click(_ view: NSView, at point: CGPoint? = nil, in window: NSWindow)` (optional `releaseAt:` if a caller needs it) to `HostedWindow.swift` beside `pressKey`. It posts `leftMouseDown` then `leftMouseUp` through `window.sendEvent(_:)` at the point (default: the view's centre) converted to window coordinates. Delete the private `click` in `GraphCanvasCheckboxHostedTests` and `EvidenceCardLiveRowHostedTests` and the inline loop in `EvidenceGraphKeyRoutingHostedTests.aClickOnTheOpenRowsCardKeepsTheRowsKeys`; all three suites call the shared helper.
2. Add `GraphCanvasCheckboxHostedTests.aWindowClickFlipsWithoutTakingTheCursor` (CON-1's test: focus the input's key view, click the box through the window, expect `isOn` and `firstResponder !== checkbox`). Run it, `clickOnTheLabelFlips`, `negativeKeyFlow` and `aClickOnTheOpenRowsCardKeepsTheRowsKeys`; record which go red.
Do:
- Checkbox: refuse first responder for a mouse press, keep Tab: `acceptsFirstResponder` returns `state.control.isEnabled && NSApp.currentEvent?.type != .leftMouseDown`. `canBecomeKeyView` unchanged.
- Document view, only if `aClickOnTheOpenRowsCardKeepsTheRowsKeys` is red through the window: refuse first responder for a left mouse-down on the live item (`isOnLiveItem` at the event's grid point), so `mouseDown`'s own `makeFirstResponder(self)` for a canvas click still succeeds (note `makeFirstResponder` consults `acceptsFirstResponder`, so do not refuse every mouse-down).
- If a test stays green on the head before the fix, report that finding as **Not reproduced** for that view and make no code change there; the helper move still lands.
Check: the four tests pass; `grep -rn "NSEvent.mouseEvent" macos/ProvenenciaTests` prints only `HostedWindow.swift` (and `GraphCanvasPickerHostedTests` if it builds its own events for `NSApp.sendEvent`; leave that one); scripts/lint.sh PASS.

**F-2 — `PVSwitch`'s statics back to private** (from MNT-1)
Files: `macos/App/DesignSystem/README.md`, `macos/App/DesignSystem/Components/Switch/PVSwitch.swift`.
Do: README Switch row drops "`trackSize`, … are statics the canvas kit's toggle reads". Make `trackOff`, `trackSize`, `thumbDiameter`, `thumbInset`, `thumbOffset(isOn:)` `private` and drop `nonisolated`.
Check: `git grep -n "PVSwitch\.\(thumb\|track\)" -- macos` prints nothing; scripts/lint.sh PASS; the Swift build has no new warning.

**F-3 — `ObservationRowValues.isNegative`** (from MNT-3)
Files: the file defining `ObservationRowValues`, `EvidenceCardEntryController.swift`.
Do: add `var isNegative: Bool { get set }` beside `polarity`, mapping to `ObservationPolarity.negative/.positive` raw values. The controller's `isNegative`, `setNegative(_:)` and `choose(propertyID:)`'s reset read and write through it. Leave the composer's `negativeBinding` alone (composer freeze; S19-16 deletes it).
Check: `grep -n "ObservationPolarity" macos/App/Features/EvidenceGraph/EvidenceCardEntryController.swift` prints nothing; `EvidenceCardEntryControllerTests` pass; scripts/lint.sh PASS.

**F-4 — One `syncCheckbox` decides the checkbox** (from MNT-4, CON-2; nit MNT-5)
Files: `EvidenceCardLiveRowView.swift`.
Failing test first: none reachable today for CON-2 (no sheet Property can be chosen until S19-11); covered by the existing hosted tests.
Do: `syncCheckbox()` computes `wanted = controller.offersNegative && negativeFrame != nil && !(controller.liveOpenRow?.row.isSaving ?? false)` and makes the view match both ways: build or show / remove or hide, enabled state, `stops` (the value control's key view, plus the checkbox when wanted), and moves focus to the value control if the checkbox had it when it goes. When the value step builds no control, `stops = []` and no checkbox. `place`, `rebuild` and the saving change call it; delete `syncSaving`. Drop the redundant `controller.step == .value &&` (MNT-5).
Check: `EvidenceCardLiveRowHostedTests` pass; scripts/lint.sh PASS.

**F-5 — Measure the pill only on a negative row** (from PRF-1)
Files: `EvidenceCardPartLayouts.swift`.
Do: compute `pillWidth` only when `isNegated` (inside the branch that sets `inset` and the tag rect).
Check: `EvidenceCardPartLayoutTests` pass; scripts/lint.sh PASS.

## Round 1 — fix
Head `8679d173f`. Lint PASS; the round's Swift suites pass (60 tests). F-1 checkbox red-first (`aWindowClickFlipsWithoutTakingTheCursor`, `clickOnTheLabelFlips`, `negativeKeyFlow` red, then green); F-1 document view reported Not reproduced (`aClickOnTheOpenRowsCardKeepsTheRowsKeys` green through the shared helper); F-2 to F-5 done. Deviation: the shared `click` cannot use `window.sendEvent` (the never-shown test window drops mouse events), so it posts and dequeues each event (so it is `NSApp.currentEvent`), hit-tests, makes the hit view first responder when it accepts, then sends `mouseDown`; the release goes to the pressed view.

## Round 2 — review
Gate: none beside it (step 8 runs the full gate). Reviewers: CON, MNT, UX (each had a Fix-now blocker or major). SEC+PRF not sent: PRF-1 (minor) read by the orchestrator, **Resolved** (`8679d173f` measures the pill only when `isNegated`).

| ID | Lens | Severity | Title | Decision | Evidence / reason |
| --- | --- | --- | --- | --- | --- |
| CON-1, UX-1 | CON, UX | blocker | Click takes the cursor | **Resolved** | CON checked the red-then-green result bundles; UX confirmed Tab and VoiceOver press unaffected |
| MNT-1, MNT-2 | MNT | major | Switch statics; click helper copies | **Resolved** | MNT round 2 |
| MNT-3, MNT-4, CON-2 | MNT, CON | minor | | **Resolved** | MNT and CON round 2 read F-3, F-4 |
| CON-4 (round 2, UX outside-lens agrees) | CON | major | **Not resolved.** The "Not reproduced" is not evidence: the shared `click` returns silently when the hit test finds nothing and never checks the hit is the clicked view, and the test passes a grid-space `hitTargets` point as a document point; the press cannot have reached the canvas, since the document view accepts first responder and the helper would make it so | Fix now → F-6 | `HostedWindow.swift:172-178` `else { return }`; `GraphCanvasDocumentView.swift:36`; test green in every bundle, before and after the checkbox fix |

No new blockers in the fix commits (CON, MNT, UX).

### Fix plan 2

**F-6 — The card-click test reaches the canvas, and the canvas leaves the open row its cursor** (from CON-4; the helper's silent miss is a defect in test code this PR adds)
Files: `macos/ProvenenciaTests/HostedWindow.swift`, `macos/ProvenenciaTests/EvidenceGraphKeyRoutingHostedTests.swift`, `macos/App/Features/GraphCanvas/GraphCanvasDocumentView.swift`. Skill: `add-swift-test`.
Failing test first:
1. In `click(...)`: `Issue.record` when the hit test returns nil, or a view that is neither `view` nor a descendant of it (`hit.isDescendant(of: view)`), then return.
2. In `aClickOnTheOpenRowsCardKeepsTheRowsKeys`: convert the title point from grid to document space (`rig.document.documentPoint` / `GraphCanvasCoordinates.documentPoint(_:origin:)`, whichever the document view already uses) before `click(rig.document, at:…)`. If the card sits outside the window, scroll or size so the title is inside it (as the test's other rigs do), rather than dropping the click. Run it: expect it to go red on `#expect(!rig.hasCanvasKeys)` now that the press reaches the document. Also run `aWindowClickFlipsWithoutTakingTheCursor`, `clickOnTheLabelFlips`, `negativeKeyFlow`, `releaseOutsideDoesNotFlip` to show the stricter helper still finds their hits.
Do: `GraphCanvasDocumentView.acceptsFirstResponder` returns false when `NSApp.currentEvent` is a `.leftMouseDown` whose grid point `isOnLiveItem`; true otherwise, so `mouseDown`'s own `makeFirstResponder(self)` for a canvas click still succeeds. Reuse the existing `gridPoint(for:)` and `isOnLiveItem(_:)`.
If the test is still green with the press proven to reach the document (the hit `===` the document), report Not reproduced with that evidence and change no app code.
Check: the five tests pass; `EvidenceGraphKeyRoutingHostedTests` and `GraphCanvas*HostedTests` pass; scripts/lint.sh PASS.

## Round 2 — fix
Head `b236d8690`. Lint PASS. F-6 red-first: with the helper recording a missed or foreign hit and the title point converted to document space (`max(frame.minX, 0) + 24`, the card's grid frame starts at x = -112), `aClickOnTheOpenRowsCardKeepsTheRowsKeys` went red on `!rig.hasCanvasKeys`; green after `GraphCanvasDocumentView.acceptsFirstResponder` refuses a `.leftMouseDown` on the live item. Round 1's "Not reproduced" for CON-4 was wrong. Orchestrator read the app diff (7 lines): **Resolved**. The key-routing, checkbox, live-row and `GraphCanvas*Hosted` suites pass.

## Result
Full gate PASS at `b236d8690` (main unchanged at `671bae8fe`; go-perf skipped, only `core/version.go` under `core/`) · open: none · follow-ups: none · to user: — · calls made in review: the canvas refuses first responder for a press on the open row's card (CON-4).

## User round 1 — implementer + review
Batch: USR-1, USR-2 (user, 2026-12-11; "that's all"). Path chosen by the user: implementer + review.

| ID | Note | Decision |
| --- | --- | --- |
| USR-1 | On first load, an empty blurred panel opened under the open row | Diagnosis: the system AutoFill panel, the same bug `pvNoSystemSuggestions()` fixed for SwiftUI fields (`PVInput.swift:213`); `GraphCanvasInputTextField` (AppKit `NSTextField`) opts out of none of it. Fix: same opt-out on the canvas field (no content type, no automatic completion or correction). Manual check only (first focus after launch) |
| USR-2 | Tab should take the highlighted term; there is no Tab path to Negative once a term is picked, because a pick saves | **User decision:** the open row is a form of three fields. Return submits from any field (Return on a highlighted term picks it and saves; nothing typed does nothing). Tab / Shift-Tab move property ⇄ value ⇄ Negative and never save; Tab on a highlighted term fills the field and moves on. The **property is a Tab stop** in the value step and stays editable (a type change keeps the typed value when the new type allows it, else clears it). A **click on a term fills only**; Return saves. Escape unchanged. Supersedes the kit README's "does not share … Tab picking", S19-08's "a pick saves" and AC-1.3 to AC-1.6's key steps |

### Fix plan U1

The user's USR-2 decision binds this round. Where it contradicts the plan (AC-1.3 to AC-1.6's key steps, the "a pick saves" rule in `chooseTerm`/`chooseBoolean`, kit README "does not share … Tab picking"), the decision wins; record each superseded line in the plan's **Landed** note and update the kit README, the feature doc §7 key-flow lines and the plan's ACs to say what now holds. Keep the row's look: the property's name line is where the property field is; its focus mark is the kit's ring. Stop and report if keeping the property editable in the value step needs a layout the S19-D3 board did not draw beyond that ring.

**F-U1 — The canvas field asks for no system suggestions** (USR-1)
Files: `macos/App/Features/GraphCanvas/Kit/GraphCanvasInputView.swift`.
Do: on `GraphCanvasInputTextField`, the AppKit counterpart of `pvNoSystemSuggestions()`: `contentType = nil`, `isAutomaticTextCompletionEnabled = false`; when it becomes first responder, on its field editor (`currentEditor() as? NSTextView`) turn off automatic spelling correction, text replacement, text completion and inline prediction (`inlinePredictionType = .no` where available). Put them beside the existing `focusRingType` line in `becomeFirstResponder`; one comment naming `pvNoSystemSuggestions()` as the SwiftUI twin and why (the empty AutoFill panel on first focus after launch).
Failing test first: a hosted test in the input's suite: after focusing the field, `(field.currentEditor() as? NSTextView)` has `isAutomaticSpellingCorrectionEnabled == false`, `isAutomaticTextCompletionEnabled == false`, and the field's `contentType == nil`.
Check: the test passes; scripts/lint.sh PASS. Manual: no empty panel on first focus after launch.

**F-U2 — The open row is a form: Return submits, Tab moves** (USR-2)
Files: `EvidenceCardEntryController.swift`, `EvidenceCardRowStep` (its `move(for:…)`), `EvidenceCardLiveRowView.swift`, `GraphCanvasPicker.swift`, `GraphCanvasPickerView.swift`, `GraphCanvasControlCommand.swift` if Tab needs reporting, the kit README, `macos/ProvenenciaTests/EvidenceCardEntryControllerTests.swift`, `EvidenceCardLiveRowHostedTests.swift`, `GraphCanvasPickerHostedTests.swift`. Skill: `add-swift-test`.
Behaviour (the tests name each line):
1. **Value step stops:** property field ⇄ value control ⇄ Negative (when offered). Tab forward and Shift-Tab back through `stops`; Tab never saves.
2. **Tab on an open picker with a highlighted row** fills the field with that row (term, yes/no, or Property) without saving and moves to the next stop. Tab with no highlight just moves. In the property step, Tab on a highlighted Property chooses it (value step, as Return does today) and lands on the value control.
3. **A click on a list row fills only**: the field shows the pick, the list closes, the cursor stays in that field. Nothing saves.
4. **Return submits from any stop** of the value step (property, value, Negative): with an open list and a highlight, the highlight is taken first, then the row saves. With no value, Return does nothing (AC-1.10 holds). In the property step, Return still chooses the Property (there is nothing to submit yet).
5. **Changing the property from the value step** (Shift-Tab to it, pick another): the typed value stays when the new Property's editor takes it (same editor kind: text→text, integer→integer), otherwise it clears; Negative resets to unchecked for another Property (existing rule) and the checkbox follows `offersNegative`. Picking the same Property changes nothing.
6. **Escape** unchanged: from the value step, back to the property step; from the property step, close.
7. A picked term or yes/no lives in the draft (`valueTermID` / `valueBoolean`) until Return; `hasValue` counts it. `chooseTerm` and `chooseBoolean` stop calling `submit()`; Return does.
Failing tests first (hosted, through `pressKey` and the shared `click`):
- `tabTakesTheHighlightedTermAndMovesToNegative`: term Property, type "Farm", Tab → field shows Farmer, Negative focused, no Observation written; Space, Return → one negative Farmer.
- `clickOnATermFillsOnly`: click Farmer → field shows it, cursor in the field, nothing written; Return saves.
- `shiftTabReachesTheProperty`: value step, Shift-Tab → property field focused; Tab → value control.
- `changingThePropertyKeepsATextValue` / `…ClearsATermValue`.
- `returnOnNegativeSubmits` (existing coverage may already hold it; keep it).
- Controller: `chooseTermDoesNotSave`, `returnWithATermSaves`.
Update the existing tests that assert a pick saves (`negativeKeyFlow`'s AC-1.6 step, any `chooseTerm`-saves test) to the new rule; say which in the report.
Check: the tests pass; the `EvidenceCard*` and `GraphCanvas*` suites pass; scripts/lint.sh PASS.

### User round 1 — fix and review
Head `710155819`. Lint PASS; 422 tests in 36 suites pass. F-U1 red-first. F-U2 tests could not run red (they need the new API); green in one run. Deviations: the property field is a kit picker in a new `GraphCanvasInputStyle.label` (row-label font, mixed case, no kern; the card no longer paints the title in the value step); the property field keeps the picker's two-stage Escape; `onPick` carries a `GraphCanvasPickSource` (submit, tab, click), Tab never takes the pinned New term row; typing over a pick clears it (`clearPickedValue()`).
Gate (beside review): PASS (no perf). Reviewers: CON, UX (user's choice).

| ID | Lens | Severity | Title | Decision | Evidence / reason |
| --- | --- | --- | --- | --- | --- |
| CON-1, UX-1, UX-2 | CON, UX | major | Escape (and, in the property field, unmatched text) leaves a field blank or stale while Return still saves the held term, yes/no or Property | To user (step 9) → recommend fix | `GraphCanvasPicker.escape()` clears the query from code, so `onTextChange` never fires and `clearPickedValue()` never runs; CON's failing test `escapeAfterAPickLetsItGo` |
| CON-2, UX-5 | CON, UX | major | The value step's name line went from "OCCUPATION" (upper-case, kerned, as the board and saved rows) to "Occupation"; landed instead of stopped | To user: look call | `EvidenceCardView.swift:276-281` paint removed; feature doc §3 item 2 stale |
| CON-3 | CON | major | Tab on a highlighted Property (both steps) and a click in the value step's property field have no test | To user → recommend fix | CON's two tests |
| CON-4, UX-4 | CON, UX | minor | Return from the property field disables it while saving and leaves no first responder | To user → recommend fix | `syncCheckbox`'s `hadCursor` covers only the checkbox |
| UX-3 | UX | minor | A held yes/no is not shown again after a rebuild (failed save) | To user → recommend fix | `.choice` branch of `rebuild` |
| CON-5 | CON | minor | The new-term retype check was dropped instead of updated | To user → recommend fix | removed hunk in `newTermCarriesTheTypedQuery` |
| MNT (CON outside-lens) | MNT | minor | `clickOnATermFillsOnly` builds its own mouse events again | To user → recommend fix | same-pass: the shared `click` exists |

Nits (logged): `UX-6 · Kit README:40 · dangling comma` · `UX-7 · EvidenceCardLiveRowView.swift:328 · a click on a Property still moves to the value step; say so in the feature doc`

**User answer (2026-12-11):** the property name is **not editable** in the value step (reverses USR-2's "the property is a Tab stop"); fix path: implementer + review. So CON-2/UX-5 resolve by restoring the painted title; UX-2, CON-4/UX-4 and CON-3's value-step half fall away with the field. Everything else in USR-2 holds: Return submits, Tab moves and never saves, Tab on a highlight fills, a click on a term fills only.

### Fix plan U1b

**F-U3 — The name line is the row's title again** (CON-2, UX-5; user answer)
Files: `EvidenceCardLiveRowView.swift`, `EvidenceCardView.swift`, `GraphCanvasInput*.swift` / `GraphCanvasPicker*.swift` (only what the property field added), tests, kit README, feature doc §3 and §7, plan ACs and Landed note.
Do: remove the value step's property field (`makePropertyPicker`'s value-step use, `focusProperty`, its stop) and restore the card's value-step title paint exactly as at `ae395eeea` (`painter.text(open.propertyLabel, … kern: EvidenceCardFonts.rowLabelKern, uppercased: true)`). Value-step stops are value control ⇄ Negative (when offered). Escape from the value step goes back to the property step, as before this round (`back()` clears the value). Delete what only the field used, `GraphCanvasInputStyle.label`, `listFont`/`textColor`/`onFocusChange` on the picker if nothing else reads them, and `choose(propertyID:)`'s keep-the-typed-value branch, unless another caller needs it; `grep` for each and list what you removed. Delete `shiftTabReachesTheProperty`, `changingThePropertyKeepsATextValue`, `changingThePropertyClearsAValueOfAnotherKind` and the controller's `changingThePropertyInTheValueStep` with the code. Docs: remove the "property is a stop" lines from the kit README, feature doc, plan ACs and Landed note; feature doc §3 item 2 ("the property's name becomes the row's title, as a saved row shows it") is true again.
Check: `git diff ae395eeea -- macos/App/Features/EvidenceGraph/EvidenceCardView.swift` shows no change to the title paint; scripts/lint.sh PASS.

**F-U4 — Escape lets a held pick go** (CON-1, UX-1)
Files: `GraphCanvasPickerView.swift`, `EvidenceCardLiveRowView.swift`, `EvidenceCardLiveRowHostedTests.swift`.
Failing test first: CON's `escapeAfterAPickLetsItGo` (Role term: type "wit", Tab, Shift-Tab, Escape → field empty; Return → no write), and the same for a yes/no Property (`escapeAfterAYesOrNoLetsItGo`). Run red.
Do: in the picker's `.cancel` branch, when Escape changed the query, call `onTextChange?(state.query)`, so the live row's existing `clearPickedValue()` runs. No other path.
Check: both tests pass; scripts/lint.sh PASS.

**F-U5 — Tab on a highlighted Property goes to the value** (CON-3, property-step half)
Files: `EvidenceCardLiveRowHostedTests.swift`.
Do: add CON's `tabOnAHighlightedPropertyGoesToTheValue` ("occ", Tab → value step on Occupation, cursor in the value control, no write). It should pass; if it fails, fix the picker's `tabPicksHighlight` branch.
Check: passes.

**F-U6 — A held yes/no shows after a rebuild** (UX-3)
Files: `EvidenceCardLiveRowView.swift` (the `.choice` branch of `rebuild`).
Failing test first: a yes/no Property, Tab onto Yes, then a failed save (the suite's refusal rig) → the field reads Yes.
Do: as the term branch does, `if let b = values.valueFields.valueBoolean { made.text = PropertyValueType.booleanText(b) }` (use the existing label function).
Check: passes.

**F-U7 — Test upkeep** (CON-5; MNT outside-lens; nits UX-6, UX-7)
Files: `EvidenceCardLiveRowHostedTests.swift`, kit README, feature doc.
Do: in `newTermCarriesTheTypedQuery` restore the retype ("Coo"), then Return takes the highlighted Cooper and saves; assert `valueTermID == term.id`. Move `clickOnATermFillsOnly` onto the shared `click(_:at:in:)` from `HostedWindow.swift`. Fix README:40's dangling comma. Feature doc: a click on a Property in the property step chooses it (moves to the value step); a click on a term fills only.
Check: `grep -n "NSEvent.mouseEvent" macos/ProvenenciaTests/EvidenceCardLiveRowHostedTests.swift` prints nothing; the `EvidenceCard*` and `GraphCanvas*` suites pass; scripts/lint.sh PASS.

### User round 1 — U1b fix and review
Head `894bc695c`. Lint PASS; 240 tests in 25 suites pass. F-U4 and F-U6 red-first; F-U5 passed with no code change, as expected. F-U3 restored the title paint exactly (`git diff ae395eeea -- EvidenceCardView.swift` empty) and removed everything only the value-step property field used. Deviations: one commit (interleaved hunks); `clickOnATermFillsOnly` clicks in the popup's own window; `newTermCarriesTheTypedQuery` seeds the term list by hand (the fake store's term write returns no effects); a local `WriteFailed` in the hosted suite.
Gate (beside review): PASS (no perf). Reviewers: CON, UX.

| ID | Lens | Severity | Title | Decision | Evidence / reason |
| --- | --- | --- | --- | --- | --- |
| CON-1, UX-1, UX-2, UX-3, UX-5, CON-2..5 (U1) | CON, UX | — | Round U1's findings | **Resolved** or gone with the field | CON and UX round U1b |
| CON-1 (U1b) | CON | minor | No hosted test of a sheet-made term saved on a plain Return | To user → quick fix (user's choice): `aMadeTermSavesOnReturn` in `ef39f62ab`, passes | coverage gap, no product change |

Nits (logged): `CON-2 · EvidenceCardLiveRowHostedTests.swift:10 · WriteFailed duplicated across two suites` · `CON-3 · 894bc695c · commit message does not name the red-first tests`

Merged `origin/main` (`1ed6e6952`) at `82ebe929d`. Full gate PASS at `82ebe929d` (go-perf skipped, only `core/version.go` under `core/`).

## Cost
Plan: 4,221 words (check-plan-docs info line).

| Round | Agent | Model | Tokens |
| --- | --- | --- | --- |
| 0 | implementer | sonnet | 229k |
| 1 | CON | opus | 126k |
| 1 | MNT | opus | 107k |
| 1 | UX | opus | 94k |
| 1 | SEC+PRF | opus | 75k |
| 1 | implementer (fix) | sonnet | 111k |
| 2 | CON | opus | 69k |
| 2 | MNT | opus | 45k |
| 2 | UX | opus | 50k |
| 2 | implementer (fix) | sonnet | 89k |
| | **Total** | | **995k** |
| U1 | implementer | sonnet | 206k |
| U1 | CON | opus | 101k |
| U1 | UX | opus | 93k |
| U1b | implementer | sonnet | 191k |
| U1b | CON | opus | 75k |
| U1b | UX | opus | 64k |
| U1b | orchestrator (quick fix) | — | — |
| | **Total** | | **1,725k** |
