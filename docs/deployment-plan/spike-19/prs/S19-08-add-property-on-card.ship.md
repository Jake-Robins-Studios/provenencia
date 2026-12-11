# Ship log — S19-08 Add property on the card

**Plan:** [`S19-08-add-property-on-card.md`](S19-08-add-property-on-card.md) · **Branch:** `s19-08-add-property-on-card` · **PR:** #1238
**State:** user round 7

## Round 0 — implement
Head `915ad18af`. lint PASS. Report deviations: conflict note reuses `conflictOneOf` ("one of 2 values"; board says "1 of 2 values"); `EvidenceCardLayoutTests` measures drawn height at alpha > 0.7 and long-name footer expectations changed (CD-16); composer `CustomTermDraft` wraps `ObservationNewTermDraft`; pencil and badge deleted per the plan's Out lines (supersedes the brief's "keep the pencil"); `EvidenceGraphRowMarksLegend` now a 2 pt butt-capped bracket (CD-5); kit gallery section "Open row pieces" added; extra test `addPropertyOpensTheRowAndOtherActionsCloseIt`. Not taken by the implementer: D-19 light/dark capture, board look match, AC-4 sheet look, AC-1.8 count (manual checks). Full ~24-suite Swift batch not re-run after the hosted live-row fix (gate covers it).

## Round 1 — review
Reviewers: CON, MNT, UX, SEC+PRF (route-reviewers: all four RUN). Gate `--no-perf` beside review: PASS (xcode-test 99s).

| ID | Lens | Severity | Title | Decision | Evidence / reason |
| --- | --- | --- | --- | --- | --- |
| CON-1, UX-1 | CON, UX | blocker | New term… opens the sheet with "New term…", not the typed query; picker reads "New term…" after Cancel | Fix now → F-1 | verified: `GraphCanvasPickerState.pick` sets `query = option.label` before `onPick`; `EvidenceCardLiveRowView` reads `made?.text`. AC-4.1, AC-4.3 |
| UX-2 | UX | major | Card Promote, open handle, bridge Edit Citation and Edit-property close the row silently, then leave the graph | Fix now → F-2 | verified: `performCardAction` calls `entry.close()` before every non-Add-property action, including the ones returning a location; AC-2.5 says leaving asks |
| PRF-1 | PRF | major | Each keystroke rebuilds all cards and runs `openRow(for:)` (snapshot, Subject scan, vocabulary) once per card | Fix now → F-3 | verified: `EvidenceGraphDocument.cards` → `state(_:)` → `openRow(for:)` per card; reads `draft.value`. Plan Scale says one card per model change |
| UX-3 | UX | major | `adoptLive` → `placeLive` → `focusControl()` on every model change (hover, error clear, saving) | Fix now → F-4 | read: `placeLive` focuses unconditionally; `focus(stopAt:)` calls `makeFirstResponder` with no guard. Confirmed by F-4's failing test, or dropped |
| UX-4 | UX | major | "Saving" never spoken; field disabled drops focus to the window; a save's success is silent | Fix now → F-5 | verified: `rowSaving` only painted; CD-A1 lists saving "Saving" as spoken; D-20 "keys doing nothing" |
| MNT-1 | MNT | major | Message panel copies the picker list's drawer style, placement and open-top shell | Fix now → F-6 | same-pass cleanup; verified line-for-line in `GraphCanvasMessagePanel.sync()` vs `GraphCanvasPickerView.screenFrame()` |
| MNT-3 | MNT | major | New term sheet's copy and running/dirty split between the view and dead enum branches | Fix now → F-7 | verified: `EvidenceGraphSheet.title` returns `noSheetTitle` for `.newTerm`; `sheetCopy` returns first |
| CON-2, MNT-2 | CON, MNT | major | patterns doc and completed.md say click-off asks; code and AC-2.4 close with no question | Fix now → F-8 | verified: AC-2.4 "no question"; `selectionChanged` → `close()` |
| CON-3 | CON | major | T-13 Property-gone case, T-14 close-mid-save case, T-12 term-query case missing, not in the Landed note | Fix now → F-9 | `rg goneSubjectOrPropertyClosesTheRow`, `rg closeAfterSave` in tests: none |
| CON-4 | CON | minor | Add property on another card mid-save reuses the saving draft; old save's error lands on the new row | Fix now → F-10 | trace in `open(subjectID:)`; test in F-10 confirms or drops |
| UX-5 | UX | minor | Store failure on a save closed mid-flight is silent | Fix now → F-10 | `closeAfterSave` branch returns before `announceError()` |
| UX-6 | UX | minor | Yes-or-no picker says "Term" and opens a blank list on no match | Fix now → F-11 | read: `.choice` uses `rowTermPlaceholder`, `emptyLine` "" |
| MNT-4 | MNT | minor | `EvidenceCardOpenRow.editor` unread; editor derived three more times | Fix now → F-12 | `rg "\.editor\b"` |
| MNT-5 | MNT | minor | "Saving" rect hard-coded in paint | Fix now → F-12 | `EvidenceCardView.paintOpenRow` |
| MNT-6 | MNT | minor | `CustomTermDraft` pass-through properties | Fix now → F-12 | callers reach the same field two ways |
| MNT-7 | MNT | minor | `entry` is the app's only IUO stored property | Fix now → F-12 | `rg` finds one |
| UX-7 | UX | nit → minor | `showChosenTerm` leaves `picker.options` stale; new term missing on retype | Fix now → F-1 | small, agreed |
| CON-5 | CON | nit → minor | Stale comment in `newTermIsChosenButNotSaved` | Fix now → F-9 | stale comment in a file this PR adds |

Nits (logged): `MNT-8 · EvidenceCardView.placeLive · drop the second syncMessage()` · `MNT-9 · beginNewTerm @discardableResult unread` · `MNT-10 · EvidenceCardLiveRowView:162-168 · "yes"/"no" string keys` · `MNT-11 · ObservationVocabulary:173-176 · ArtifactLocatorCapabilities.none` · `MNT-12 · entry.entry.* naming` · `CON-6 · ObservationEntryModelTests.rowEditorsAndOptions · add a date and a depiction Property (AC-1.2)`

### Fix plan 1

**F-1 — New term… keeps the typed query** (from CON-1, UX-1, UX-7)
Files: `macos/App/Features/GraphCanvas/Kit/GraphCanvasPicker.swift`, `GraphCanvasPickerView.swift`, `macos/App/Features/EvidenceGraph/EvidenceCardLiveRowView.swift`, `macos/ProvenenciaTests/EvidenceCardLiveRowHostedTests.swift`, `GraphCanvasPickerHostedTests.swift`.
Failing test first: `EvidenceCardLiveRowHostedTests.newTermCarriesTheTypedQuery` — choose a term Property, type "Cooper", Return on New term… → `onNewTerm` draft label "Cooper" and picker text still "Cooper"; after the sheet's Cancel the picker still reads "Cooper". Add the T-15 "New term… confirmed, Return → saved" step to `keyFlow`. Kit test in `GraphCanvasPickerHostedTests`: picking the `pinnedOption` leaves `query` unchanged.
Do: in `GraphCanvasPickerState.pick`, leave `query` as typed when the picked option is the `pinnedOption` (an action, not a value). In `showChosenTerm`, set `picker.options = controller.termOptions()` before the text (UX-7).
Check: tests pass; scripts/lint.sh PASS.

**F-2 — Card actions that leave the graph keep the row for the unsaved-work question** (from UX-2)
Files: `EvidenceGraph/EvidenceGraphModel+CardActions.swift`, its tests.
Failing test first: in `EvidenceGraphModelTests`, open a row, type a value, `performCardAction(promoteActionID)` → returns a location and `entry.draft.unsavedEntry` is still dirty (row not closed). Same for the open handle.
Do: close the row first only for actions that stay on the graph (Edit, Delete, Unpromote, and Add property's own paths). Actions that return a location (Promote, open handle, bridge Edit Citation, edit-property composer location, `needsCitation`/composer fallbacks in `addProperty`) leave the draft for `.pvUnsavedWork`; navigation's Discard closes it as Back does today.
Check: tests pass; AC-2.5's T-17 still passes; scripts/lint.sh PASS.

**F-3 — Typing repaints one card, not all** (from PRF-1)
Files: `EvidenceGraph/EvidenceGraphDocument.swift`, `EvidenceCardEntryController.swift`.
Failing test first: hosted or model test counting `currentSnapshot()` / `openRow(for:)` calls (or `derivedBuildCount`) across `cards` for a graph of N cards while a row is open → at most one open-row lookup per `cards` build.
Do: in `cards`, compute `liveSubjectID` and `openRow` once, pass `openRow` only to the card whose id matches. Make what `cards` reads independent of the typed text: `liveSubjectID` from `draft.opened?.subjectID`; the step/Property from a value the controller stores on `choose`/`back`, so `setText` does not re-run the document body. In the `saved:` closure use `primary(id:)` once per call.
Check: tests pass; scripts/lint.sh PASS.

**F-4 — Adopting a model does not refocus** (from UX-3)
Files: `EvidenceGraph/EvidenceCardView.swift`, `macos/ProvenenciaTests/EvidenceCardLiveRowHostedTests.swift`.
Failing test first: hosted — type "Hal" in a text value, push the card again with `hoveredActionID` set, type "e" → text "Hale" (not replaced/selected); in a term picker, same with a hover → list still open. If it passes before the fix, report Not reproduced and leave the code.
Do: drop `focusControl()` from `adoptLive`'s path (keep it in `didHostLive`, `stepChanged`, `rebuild`, `refocus`), or focus only when the window's first responder is neither the control nor its field editor (the `hasCursor` test). Drop the duplicate `syncMessage()` (MNT-8) while there.
Check: tests pass, including T-3 `adoptingViewRepaintsAndKeepsFocus`; scripts/lint.sh PASS.

**F-5 — Saving and success are spoken; focus stays during a save** (from UX-4)
Files: `EvidenceCardEntryController.swift`, `EvidenceCardLiveRowView.swift`.
Failing test first: `EvidenceCardEntryControllerTests` with the announce hook recorded: submit → announces `rowSaving`, then the saved row's spoken text (as the card label speaks it, e.g. "Occupation, Farmer"). Hosted: during a gated save the field stays first responder.
Do: announce `L10n.EvidenceGraph.rowSaving` at save start and the saved row's spoken text after `.saved`, through the controller's `announce`. Keep the field enabled during the save with keys ignored (D-20), instead of `isEnabled = false`.
Check: tests pass; scripts/lint.sh PASS.

**F-6 — One kit drawer for the picker list and the message panel** (from MNT-1; same-pass cleanup)
Files: `macos/App/Features/GraphCanvas/Kit/GraphCanvasMessagePanel.swift`, `GraphCanvasPickerView.swift`, `GraphCanvasPickerListView.swift`, kit README.
Do: extract a kit drawer style (fill, edge, inset, `opensFromTop`, `.standard`, `.drawer(_:)`) embedded by `GraphCanvasPickerListStyle` (adds highlight fields) and the panel style (adds `text`); one placement function returning the screen frame from anchor view, rect, style and content height; one painter helper for the open-top shell. Move picker, list and panel onto them. No look change.
Check: grep `grep -rn "PVPopupListPlacement.gap" macos/App/Features/GraphCanvas` prints only the new placement function; existing picker and panel hosted tests pass; scripts/lint.sh PASS.

**F-7 — New term sheet's facts live on `EvidenceGraphSheet`** (from MNT-3)
Files: `EvidenceGraph/EvidenceGraphSheet.swift`, `EvidenceGraphView.swift`.
Do: give the enum the per-case dialog facts (`copy(...) -> PVFormDialogCopy`, `isRunning(modelSaving:)`, `isDirty`); the view reads them once. Delete `sheetCopy`'s `.newTerm` branch and the dead enum branches. Keep one `if case .newTerm` in the body for the choice of form.
Check: existing sheet tests pass; scripts/lint.sh PASS.

**F-8 — Docs say click-off closes with no question** (from CON-2, MNT-2)
Files: `docs/macos-client-patterns.md` (the open-row sentence), `docs/deployment-plan/spike-19/completed.md` (S19-08 line).
Do: both say: a click off, another tool or another card's action closes the row with no question; Back, a sidebar item, Promote, Promote all, Open and other navigation ask through the check.
Check: scripts/lint.sh PASS.

**F-9 — Planned tests T-12, T-13, T-14 in full** (from CON-3, CON-5)
Files: `macos/ProvenenciaTests/EvidenceCardEntryControllerTests.swift`.
Do: `goneSubjectClosesTheRow` → `goneSubjectOrPropertyClosesTheRow` with "Property gone from vocabulary → closed"; add the T-14 mid-save case (gated FakeStore write: submit, `selectionChanged(to:)` another id, release → one write, closed, no fresh draft); add T-12's "term query, no pick → not dirty". Fix the stale comment in `newTermIsChosenButNotSaved`. Any case still dropped goes in the Landed note.
Check: tests pass; scripts/lint.sh PASS.

**F-10 — Saves closed or replaced mid-flight** (from CON-4, UX-5)
Files: `EvidenceCardEntryController.swift`, tests.
Failing test first: gated save with `addObservationsToCitationError` set; `open(subjectID: other)` mid-save; release → open row on `other` with no error, old row closed. Second: gated failing save, `close()` mid-save, release → error announced.
Do: in `open`, while `draft.isSaving`, record the requested Subject and open it after the save's `end()` (tear the old live view down properly). In the `closeAfterSave` branch, announce `draft.error` when set before `end()`.
Check: tests pass; scripts/lint.sh PASS.

**F-11 — Yes-or-no picker words** (from UX-6)
Files: `EvidenceCardLiveRowView.swift`, `L10n.swift`, `Localizable.xcstrings`. Skill: `add-localized-string`.
Do: new `L10n.EvidenceGraph.rowYesNoPlaceholder` (`evidenceGraph.row.yesNoPlaceholder`) = "Yes or no", with a catalog comment; the `.choice` picker uses it and keeps the list closed when nothing matches (no blank empty line).
Check: scripts/lint.sh PASS (localizable).

**F-12 — Small tidies in code this PR adds** (from MNT-4, MNT-5, MNT-6, MNT-7)
Files: `EvidenceCardOpenRow.swift`, `EvidenceCardEntryController.swift`, `EvidenceCardLiveRowView.swift`, `EvidenceCardPartLayouts.swift`, `EvidenceCardView.swift`, `CitationComposerModel.swift`, `CitationComposerView.swift`, `EvidenceGraphModel.swift`.
Do: one `editor` on the controller, read by `openRow(for:)`, `choose`, and the live view (drop the duplicate builds; keep or drop `EvidenceCardOpenRow.editor` so it is read); a `status` rect on `EvidenceCardOpenRowLayout` from `paddingX`, painted "Saving" there; callers of `CustomTermDraft` go through `.term.*`, forwarders deleted (`grep -n "customTermDraft?\.\(isSaving\|error\|label\|propertyID\)" macos/App` prints nothing); `entry` becomes a non-optional `let` (or `@ObservationIgnored lazy var`), didSets drop `?.`.
Check: tests pass; scripts/lint.sh PASS.

## Round 1 — fix
Head `4a80144ae`. lint PASS; 13 Swift suites (277 tests) pass. F-1 – F-12 done. Red proven (fix reverted) for F-1, F-2, F-3, F-4, F-5 focus, F-10 open-mid-save, F-11; not run red: F-5 announcement, F-9, F-10 failed-save, F-3 count test. Deviations: F-3 adds `liveOpenRow` read once per build, row reads `draft.opened`; F-1 `pick(pinned:)` keeps the query; F-5 `announce(text, danger)`, field stays enabled, keys ignored mid-save; FakeStore scripts `addObservationsToCitation`; F-6 new `GraphCanvasDrawer.swift`; F-11 kit picker keeps an empty list closed when the empty line is "" (shared kit change; only the yes-or-no picker reaches it); F-7 deletes `title`/`confirmLabel`; F-12 `entry` is `lazy var` (a `let` cannot capture self); F-2 renames `addPropertyOpensTheRowAndOtherActionsCloseIt` → `…StayingActionsCloseIt`. 6 commits by area, not per F-#.

## Round 2 — review
Gate: none beside it (step 8 runs the full gate). Reviewers: CON, MNT, UX, SEC+PRF (each had a Fix-now blocker or major). Scope `915ad18af...4a80144ae`.

Round-1 items: CON-1/UX-1, CON-2/MNT-2, CON-3, UX-2, UX-3, UX-4, PRF-1, MNT-1, MNT-3 Resolved (reviewers, with tests named). Minors read by the orchestrator: MNT-4 Resolved (one `ObservationValueEditor(` build left in EvidenceGraph); MNT-5 Resolved (`EvidenceCardOpenRowLayout.status` from `paddingX`); MNT-6 Resolved (grep for forwarders prints nothing); MNT-7 Resolved (`@ObservationIgnored lazy var entry`). CON-4, UX-5, UX-6, UX-7, CON-5 Resolved per CON and UX round 2.

| ID | Lens | Severity | Title | Decision | Evidence / reason |
| --- | --- | --- | --- | --- | --- |
| MNT-13 | MNT | blocker (re-rated major: wrong spoken text, no crash) | `spokenRow` builds a row's spoken text a second way; differs from `EvidenceCardRowLayout.spoken` on name orders, negation and label fallback | Fix now → F-13 | verified: `EvidenceCardEntryController.swift:296-303` uses `NameFormatOrders()`, no negation; same-pass cleanup of code added in F-5 |
| UX (round 2 note) | UX | minor | A key typed during a save shows in the field though the draft ignores it; D-20 says keys do nothing | Fix now → F-14 | UX round 2 report; small, agreed by D-20 |
| CON-7 | CON | nit → minor | `openRow(for:)` has no production caller left | Fix now → F-15 | dead code this PR adds |
| CON-8 | CON | nit → minor | `theOpenRowIsOneReadWhateverTheCardCount` reads `liveOpenRow` directly, so it does not guard `cards` | Fix now → F-15 | test would pass with the per-card read back |

### Fix plan 2

**F-13 — One builder for a row's spoken text** (from MNT-13)
Files: `EvidenceGraph/EvidenceCardPartLayouts.swift`, `EvidenceCardEntryController.swift`, `EvidenceGraphModel.swift`, `macos/ProvenenciaTests/EvidenceCardEntryControllerTests.swift`.
Failing test first: in `EvidenceCardEntryControllerTests`, a saved negated Observation announces the card's negated spoken text; a saved name announces in the session's name order (controller given non-default orders).
Do: split `EvidenceCardRowLayout`'s spoken text into `static func spoken(for: CatalogObservation, orders: NameFormatOrders) -> String` (label fallback to `propertyKey`, negation, as today); the init calls it. The controller takes the session's name orders from `EvidenceGraphModel` (a closure, as it reads the snapshot) and `submit` speaks `EvidenceCardRowLayout.spoken(for: saved.first, orders:)`; with no row returned, speak the Property label only. Delete `spokenRow`.
Check: `grep -n "spokenRow" -r macos` prints nothing; tests pass; scripts/lint.sh PASS.

**F-14 — Keys do nothing during a save** (from the UX round-2 note)
Files: `EvidenceCardLiveRowView.swift` (or the kit input/picker it hosts), tests.
Failing test first: `EvidenceCardLiveRowHostedTests` — hold a write, type "x" → the field's text is unchanged; release → fresh row.
Do: while the controller reports `draft.isSaving`, the field refuses edits (e.g. `textShouldBeginEditing`/`shouldChangeText` returns false, or the input's `isEditable` false while keeping first responder). Keep the cursor in it (F-5's `theFieldKeepsTheCursorDuringASave` still passes).
Check: tests pass; scripts/lint.sh PASS.

**F-15 — Drop `openRow(for:)`; make the count test reach `cards`** (from CON-7, CON-8)
Files: `EvidenceCardEntryController.swift`, `EvidenceGraphDocument.swift` if needed, the two test files.
Do: point the tests that call `openRow(for:)` at `liveOpenRow` and delete `openRow(for:)`. Make `theOpenRowIsOneReadWhateverTheCardCount` count reads through the document's `cards` build (or an extracted static the document calls with the controller), so a per-card read would fail it.
Check: `grep -rn "openRow(for:" macos` prints nothing; tests pass; scripts/lint.sh PASS.

## Round 2 — fix
Head `86604d4c8`. lint PASS; 8 Swift suites (138 tests) pass. F-13: `EvidenceCardRowLayout.spoken(for:orders:)` is the one builder; controller takes `nameOrders` from `session.nameFormat`; `spokenRow` deleted. Test `EvidenceCardPartLayoutTests.aRowIsSpokenOneWay` (no red run: new static). The planned controller tests cannot be written: a row never writes a negated Observation, and a Name Property opens the sheet, not the row — accepted, the divergence MNT-13 named is unreachable from the row today and the single builder removes it. F-14: red proven (`theFieldKeepsTheCursorDuringASave`); the text input resets to the draft while saving. Term and yes-or-no pickers still show typed text during a save — minor, open (no data loss; failed save rebuilds from the draft). F-15: `openRow(for:)` deleted; document calls `openRows(for:)`, test counts reads through it with 7 cards.

## Finish
Merged `origin/main` (`603a27e25`, docs-only) → head `8b20cfeb4`. Full gate PASS at `8b20cfeb4` (go-perf SKIP: no change under `api/`, `core/` besides `core/version.go`).

## Result
Gate PASS · open: minor — term and yes-or-no pickers still show a key typed during a save (F-14 covered the text field only; no data loss) · follow-ups: none · to user: —

## User round 1 — implementer + review
Batch: USR-1 – USR-4 (user, 2026-12-10). Path chosen by the user: implementer + review.

| ID | Note | Decision |
| --- | --- | --- |
| USR-1 | The property list's drawer shows several borders at once (field outline, underline, drawer edge); it does not read as one piece | Fix → U-4 |
| USR-2 | Return in the open row opens the card's edit sheet instead of picking the Property or saving the value; arrows move the card instead of the list highlight. No way to submit a property | Fix → U-1 (blocker) |
| USR-3 | A single click on a card opens the edit sheet; single click should select, double click edit | Fix → U-2 |
| USR-4 | A promoted card's footer is taller than one line, as if a row were added under it; an unpromoted footer is right | Fix → U-3 |

### Fix plan U1

**U-1 — Keys typed in the open row reach the row, not the canvas** (USR-2)
Files: `macos/App/Features/EvidenceGraph/EvidenceGraphView.swift` (`handleKey`, `.onKeyPress`), `EvidenceGraphModel+Selection.swift` (`handleKey`), the live row / kit input and picker views as the cause requires.
Lead (orchestrator, not verified): the graph view's `.onKeyPress(phases: .down)` maps Return, Space and the arrows to `model.handleKey` for the whole canvas, and nothing there steps aside while a row is open; the hosted tests host the card without this SwiftUI view, which would explain why T-15 passed. Confirm the cause before fixing; also confirm the row's field actually holds first responder in the app.
Failing test first: a test that reaches the path the app takes. A model test: with a row open, `model.handleKey(.return / .arrow / .space, …)` is not handled and performs no card action or move. If the cause is focus rather than the key handler, a hosted test that hosts the graph view (or the same responder chain) with a row open, types "occ", presses Return → Occupation chosen, no sheet; Down arrow → list highlight moves, card does not.
Do: while `model.entry.liveSubjectID != nil` (a row is open) the canvas key handler ignores Return, Space, the arrows and Escape so the row's field gets them; fix focus if it is the cause.
Check: tests pass; scripts/lint.sh PASS.

**U-2 — A single click on a card selects it; only a double click edits** (USR-3)
Files: the canvas pointer/click path (`GraphCanvas` hit handling, `EvidenceCanvasCard`, `EvidenceGraphDocument`, `EvidenceGraphModel+CardActions`), as found.
Do: find where a single click on a card's body reaches `beginEdit` (compare with `main` @ `df1464f99` to see whether this PR changed it: the card redraw, hit map or `performCardAction` edits). Single click selects; double click opens the edit sheet, as on `main`. If `main` already opens edit on a single click, stop on this item and report it (it is not this PR's change).
Failing test first: a hosted or model test — one click on a card body → selected, no sheet; double click → edit sheet.
Check: tests pass; scripts/lint.sh PASS.

**U-3 — A promoted footer is one line tall unless its name wraps** (USR-4)
Files: `EvidenceSubjectCardLayout.swift` (footer, CD-16), `EvidenceCardLayoutTests` / `EvidenceSubjectCardLayoutTests`.
Do: the footer height must come from the lines the paint draws. A promoted name that fits, or is truncated to one line, gets the 36 pt one-line footer; only a name the paint wraps to two lines grows it. Measure with the same font, width (after the ref, the chevron and the unpromote button) and line limit the paint uses.
Failing test first: `EvidenceSubjectCardLayoutTests` — a promoted card with a short name ("Mr. Franklin Douglas") → footer height equals an unpromoted footer's; a promoted name long enough to wrap → two-line height; footer paint and layout agree on line count.
Check: tests pass; scripts/lint.sh PASS.

**U-4 — The property drawer reads as one piece** (USR-1)
Files: `GraphCanvasDrawer.swift`, `GraphCanvasPickerView.swift` / the kit's flat input, `GraphCanvasPickerListView.swift`, `EvidenceCardView.paintOpenRow`.
Board (S19-D3 Board line): the open row's focus is 2 pt rules above and below; the field flat on a 1 pt underline; the list a kind-tinted drawer hanging from the open row, 12 pt inset each side, kind-ink bar on the highlighted option; line widths 1 pt and 2 pt only. The screenshot shows, in addition, a rounded outline around the field (an AppKit focus ring or the input's own chrome) and the drawer's top edge meeting it.
Do: the flat field draws no focus ring or outline of its own (`focusRingType = .none` or the kit's flat style); the drawer opens from the open row's lower rule with its top open (no edge under the row's rule) so the row and the drawer read as one shape. No new look beyond the board.
Check: existing kit hosted tests pass; scripts/lint.sh PASS; the look is the user's manual check.

### User round 1 — result
Head `a80d80c2e`. Commits: `faaadac01` U-1 (canvas `handleKey` returns no effect while a row is open; red proven by `anOpenRowKeepsTheKeysOffTheCanvas`), `20aeb0e6a` U-2 guard test only, `e2af262bc` U-3 (ref column = measured "CPR-2AB91" + 8 pt; red proven by `aPromotedNameThatFitsOneLineKeepsTheFooterOneLineTall`), `a80d80c2e` U-4 (field and field editor `focusRingType = .none`; top-opening drawer casts no shadow). USR-3 not reproduced: the only routes to `beginEdit` are the header pencil's hit target and Return/Space with one card selected (`EvidenceGraphModel+Selection.swift`); a click then Return was the USR-2 path, which U-1 closes. `main` has no double-click handling in the graph. Gate PASS at `a80d80c2e` (perf SKIP).

Review (quick lens):

| ID | Severity | Title | Decision |
| --- | --- | --- | --- |
| QCK-1 | major | USR-3: no cause found, test passes on old code, comment names a double click that does not exist | To user (step 9.2) |
| QCK-2 | minor | U-1 proven at the model; no test runs the SwiftUI `.onKeyPress` path | To user (step 9.2) |
| QCK-3 | minor | While a row is open the guard also ignores Escape for other SwiftUI controls under the same handler | To user (step 9.2) — recommend accept |

Nits (logged): `QCK-4 · EvidenceCardPartLayouts.swift:442-446 · doc comment on refGap describes refWidth` · `QCK-5 · GraphCanvasInputView.swift:44 · focusRingType set is a no-op under the override` · `QCK-6 · GraphCanvasInputView.swift:165 · comment that the shared field editor keeps focusRingType`

## User round 2 — notes (collecting)
Batch: USR-5 – USR-7 (user, 2026-12-10), plus a request for a whole-graph evaluation of keyboard handling after two failed cycles on keys.

| ID | Note | Orchestrator's read |
| --- | --- | --- |
| USR-5 | One click on a card opens the Citation composer instead of selecting | A saved row's whole rect is its `editPropertyAction` hit target, same as `main` @ `df1464f99` (`EvidenceCardRowLayout.regions`). The map puts "single click selects; the row's click to the composer goes" in S19-10 (plan Out line, map row S19-10). Not a regression of this PR |
| USR-6 | Term Properties (Event type) list no terms, only "New term…" | `choose(propertyID:)` starts `warmTerms(for:)` in a Task; `EvidenceCardLiveRowView` sets `made.options = controller.termOptions()` once, before the terms load, and nothing refreshes it. Tests pass because their fixture has the terms loaded |
| USR-7 | Promoted footer still too tall ("Birth of Aida Karola…" on one line in a two-line footer) | Measure and paint disagree: `PVTextMetrics.textHeight` measures with `.usesFontLeading`; `PVPainter.text` draws in a box clipped to that measured height without it, so the second line does not fit and line one is cut. U-3's test measured with `textHeight` only, so it agreed with itself. Not run |

User's answers (2026-12-10): path implementer + review (CON, MNT, UX). Keys: the robust option — the canvas's own keys go through the AppKit responder chain; not the lighter "one key mode" option. USR-6: refresh the term list when its terms load. USR-7: the promoted footer is always the standard height; the name is one line, cut to fit — no measuring (supersedes the brief's Board line "a long promoted title wraps to two lines, then clamps"). USR-5 stays with S19-10 as mapped. Review leftovers QCK-1 (test comment), QCK-4, QCK-5, QCK-6 ride along; QCK-3 is superseded by U-5.

### Fix plan U2

**U-5 — The canvas's keys go through the responder chain, not the page** (USR-2 follow-through; user decision 2026-12-10)
Files: `macos/App/Features/GraphCanvas/GraphCanvasDocumentView.swift` (and its representable/host), `macos/App/Features/EvidenceGraph/EvidenceGraphView.swift` (`.onKeyPress`, `handleKey`), `EvidenceGraphDocument.swift`, `EvidenceGraphModel+Selection.swift`, `macos/App/Features/GraphCanvas/README.md`, a new hosted test file. Skill: `add-swift-test`.
Today: `EvidenceGraphView`'s `.onKeyPress(phases: .down)` maps Return, Space, Escape and the arrows to `model.handleKey` for the whole page; SwiftUI sees them before the AppKit first responder, so `handleKey` guards by model flags (`sheet != nil`, `entry.liveSubjectID != nil`). `GraphCanvasDocumentView.acceptsFirstResponder` is `false`.
Do:
- The canvas document view becomes a key view: `acceptsFirstResponder` true; it handles Return, Space, Escape and the arrows in `keyDown` (through `interpretKeyEvents` / `doCommand(by:)`, as the kit controls do) and hands each to a closure the host sets (the kit stays content-agnostic: it reports a key; the Evidence graph decides). Unhandled keys go up the chain (`super`).
- It takes first responder when the researcher clicks the canvas background or a card (not when a live control is hit; the live content view already passes its background through), and when the graph appears with no live item. A live row's control keeps first responder while it is open; closing the row (Escape, save-then-close, click off) returns first responder to the canvas, so arrows move cards again.
- `EvidenceGraphView` drops the page-level `.onKeyPress` for these keys. The `hasFocus`/`clearFocus` handling of the palette's `@FocusState` moves with it: Escape on the canvas still clears selection and the palette's focus; the palette's own `.onKeyPress(.escape)` stays.
- Remove the model-flag guards from `handleKey` that exist only because the page saw keys meant for other views (`entry.liveSubjectID != nil` added in U-1). Keep `sheet != nil` only if a sheet can be up while the canvas stays first responder; say which in the report.
- GraphCanvas README: one paragraph — the canvas's keys reach it as first responder; a live item's controls get keys first because they hold the cursor; no page-level key handler on the graph.
Failing test first: new `EvidenceGraphKeyRoutingHostedTests` that hosts the real `EvidenceGraphView` (FakeStore fixture as the graph's existing view tests use) in a window via `hostInBorderlessWindow`, and sends real key events through the window:
- card selected, canvas focused: Down → the card moves one cell; Return → edit sheet; Space → activated;
- row open (Add property): type "occ", Down → list highlight moves, card does not; Return → value step, no sheet; type "Farmer", Return → one write, fresh row; Space in a value types a space;
- Escape with the row closed → selection cleared; after the row closes, Down moves the card again.
Today's code must fail the "row open" cases with U-1's guard removed, and pass none of the canvas cases without the responder change; report which ran red.
Check: new tests pass; `EvidenceGraphModelTests`, `EvidenceCardLiveRowHostedTests`, `GraphCanvas*HostedTests` pass; scripts/lint.sh PASS.

**U-6 — The term list fills when its terms load** (USR-6)
Files: `EvidenceCardEntryController.swift` (`choose(propertyID:)`), `EvidenceCardLiveRowView.swift`.
Failing test first: `EvidenceCardLiveRowHostedTests` with a FakeStore whose term query for the chosen Property is not loaded until the row asks (hold the read, as F-5's gated write does): choose Event type, release → the picker's options hold the terms ("Birth", "Marriage", …) and typing "mar" lists Marriage above New term….
Do: after `warmTerms(for:)` returns, if the row is still on that Property's value step, push `termOptions()` into the live picker (a `liveView?.termsLoaded()` or the same path `showChosenTerm` uses), keeping the typed query and refiltering.
Check: test passes; scripts/lint.sh PASS.

**U-7 — The promoted footer is always one line high** (USR-7; user decision 2026-12-10)
Files: `EvidenceCardPartLayouts.swift` (`EvidenceCardFooterLayout`), `EvidenceCardView.swift` (footer paint), `EvidenceSubjectCardLayout.swift` (call site), `EvidenceCardLayoutTests`, `EvidenceCardPartLayoutTests`, plan Landed note, `docs/deployment-plan/spike-19/design/S19-D3-card.md` Board line.
Do: the footer is `height` (36 pt) promoted or not; the name is painted on one line, cut with an ellipsis to fit (`lines: 1`), vertically centred as the ref is. Drop the name measuring (`nameLines`, the two-line branch, `name`/`nameItalic` layout parameters if nothing else reads them). Keep U-3's ref column width. Tests that expect a two-line footer change to expect 36 pt (`aLongPromotedNameWrapsToTwoLinesThenGrowsTheFooter` becomes a one-line-and-cut test). Record the user's decision in the plan's Landed note and beside the brief's Board line ("a long promoted title wraps to two lines, then clamps" → one line, cut; user, 2026-12-10).
Check: tests pass; scripts/lint.sh PASS.

**U-8 — Review leftovers** (QCK-1, QCK-4, QCK-5, QCK-6)
Do: `EvidenceCardLayoutTests.aClickOnTheBodySelectsAndRunsNoAction` comment drops "a double click's first press" (no double click exists); move the `refGap` doc comment to `refWidth`; drop the no-op `field.focusRingType = .none` line or the override's empty setter (keep one); one-line comment where the shared field editor's `focusRingType` is set, saying it persists for other fields in the window.
Check: scripts/lint.sh PASS.

### User round 2 — result
Head `1d9a9168e`. Commits `7f3d4edab` U-5 (canvas is first responder for its keys; page `.onKeyPress` and both `handleKey` guards gone; red proven by `EvidenceGraphKeyRoutingHostedTests`), `b1128f2c2` U-6 (red proven by `theTermListFillsWhenItsTermsLoad`), `975e1141a` U-7 (footer always 36 pt, name one line), `9ada88f3c` U-8, `1d9a9168e` docs. `anOpenRowKeepsTheKeysOffTheCanvas` deleted (covered by the hosted routing tests). Gate PASS at `1d9a9168e` (xcode-test 96 s; the implementer's combined local run that timed out did not recur).

Review (CON, MNT, UX): U-5, U-6, U-7 Resolved per UX and CON, with the findings below. U-8 read by the orchestrator: Resolved.

| ID | Lens | Severity | Title | Decision |
| --- | --- | --- | --- | --- |
| CON-1 (UX note) | CON, UX | blocker | A click on the open row's own card (title, background, drag) makes the canvas first responder while the row stays open: Return opens the edit sheet over it, Escape drops the typed value, arrows move the card | To user (step 9.2) |
| CON-2 | CON | blocker | The canvas eats Tab and Shift-Tab (`insertTab:` to `super`), so keyboard users cannot Tab off the canvas to the palette | To user (step 9.2) |
| MNT-1 | MNT | major | `docs/ideas/graph-canvas-second-host.md` still says the canvas refuses first responder and proposes the key mapping this PR built | To user (step 9.2) |
| MNT-2 | MNT | major | `EvidenceGraphModel.Key` is a one-to-one copy of the kit's `GraphCanvasKey` | To user (step 9.2) |
| MNT-3 | MNT | minor | `GraphCanvasItemLayer` downcasts its container to `GraphCanvasDocumentView`; use an `onLiveLeft` closure | To user (step 9.2) |
| MNT-4 | MNT | minor | Test-only `model:` override on `EvidenceGraphView.init`, two sources for graphID etc. | To user (step 9.2) |

Nits (logged): `MNT-5 · GraphCanvasDocumentView.swift:242-255 · GraphCanvasKey.init?(selector:) beside GraphCanvasControlCommand` · `MNT-6 · EvidenceCardPartLayouts.swift:458 · let height = Self.height alias` · `MNT-7 · GraphCanvasKey in its own Kit file` · `UX-1 · GraphCanvasDocumentView.swift:179 · stale Shift comment` · `CON-3 · Shift-arrow no longer moves the card (modifier selectors); record in S19-20's plan`

## User round 3 — quick fix
Batch: CON-1, CON-2, MNT-1 – MNT-4 and nits MNT-5, MNT-6, MNT-7, UX-1, CON-3 from user round 2's review (user, 2026-12-10: "fix the two blockers"). Path chosen by the user: quick fix (orchestrator).

| ID | Decision |
| --- | --- |
| CON-1 | Fixed in `fbd80bc18`: `GraphCanvasDocumentView.mouseDown` does not take first responder when the topmost item under the press is the live one. Red proven: `aClickOnTheOpenRowsCardKeepsTheRowsKeys` failed (canvas took keys, Return opened `.edit`, Escape closed the row) |
| CON-2 | Fixed in `fbd80bc18` (same file and test file as CON-1, one commit): `insertTab:`/`insertBacktab:` follow the key view loop. Red proven: `tabAndShiftTabLeaveTheCanvas` |
| MNT-1 | Fixed in `620e7cc53`: idea file says the canvas takes its own keys through `onKey` |
| CON-3 | Recorded in `620e7cc53`: S19-20's scope entry notes Shift-arrows arrive as modify-selection selectors `GraphCanvasKey` does not map yet |
| MNT-2 | Fixed in `e27d195e0`: `EvidenceGraphModel.Key` deleted; `handleKey` takes `GraphCanvasKey` |
| MNT-3 | Fixed in `e27d195e0`: `GraphCanvasItemLayer.onLiveLeft`, wired by the document view |
| MNT-4 | Fixed in `e27d195e0`: `EvidenceGraphView.init(model:)` is the one source; the id-based init builds the model and calls it |
| MNT-5, MNT-7 | Fixed in `e27d195e0`: `Kit/GraphCanvasKey.swift` with `init?(selector:)` built on `GraphCanvasControlCommand` |
| MNT-6 | Fixed in `e27d195e0`: footer `height` alias dropped |

Gate PASS at `e27d195e0` (xcode-test 95 s, perf SKIP). Merged `origin/main` (`7ee67c5dc`, docs only).
| UX-1 | Fixed in `fbd80bc18`: stale Shift comment removed |

## User round 4 — implementer + review
| ID | Note |
| --- | --- |
| USR-8 | The property or term list draws outside the window when the card sits near the window's bottom edge (screenshot) |
| USR-9 | Zooming the canvas while a property list is open leaves the list at a fixed width and size; it should scale with the canvas |

User's answers (2026-12-10): path implementer + review (quick lens). USR-8: the list never opens upward; instead, opening a row brings the card into view. Opening a row also resets the zoom to 100% when it is not already, so the list (drawn at actual size) matches the card. USR-9: any pan, scroll or zoom of the canvas closes the open list; the list is not re-placed or scaled. Back does not undo the camera move (a camera move is not navigation).

### Fix plan U4

**U-9 — Opening a row puts the card at 100% and in view** (USR-8, user decision 2026-12-10)
Files: `macos/App/Features/GraphCanvas/GraphCanvasScrollView.swift` (`GraphCanvasViewportController`: beside `center(onGridPoint:)`), `macos/App/Features/EvidenceGraph/EvidenceCardEntryController.swift` (`open(subjectID:)`) or `EvidenceGraphDocument.swift` (where `viewport?.center(onGridPoint:)` is already called for the opening Subject), `macos/App/Features/GraphCanvas/README.md`.
Do: add one kit call on the viewport, e.g. `reveal(gridRect:margin:magnification:)`: set the magnification to the given value (1.0) only when it differs, then scroll the least distance that puts the rect plus a margin inside the visible area (no scroll when it already is). The rect is the live card's frame grown downward by the list's height (`GraphCanvasPickerListStyle` / drawer max rows) so the list has room under it. When a row opens (`open(subjectID:)`, including the fresh row after a save only if the card moved out of view), the Evidence graph calls it with the card's grid frame. Reuse `GraphCanvasCoordinates` (`contentOffset`, `clampedContentOrigin`, `clampMagnification`) rather than new math. The camera report (`onCameraChange`) records the new camera as any zoom does.
Failing test first: a hosted test (the key-routing rig hosts the real graph view; or a `GraphCanvasScrollView` hosted test) — zoom to 0.5 and scroll the card mostly out of view; open the row → magnification 1.0 and the card's frame plus the list room is inside `documentVisibleRect`; with the card already in view at 1.0, opening moves nothing.
Check: test passes; `EvidenceGraphKeyRoutingHostedTests` still pass; scripts/lint.sh PASS.

**U-10 — Any pan, scroll or zoom closes the open list** (USR-9, user decision 2026-12-10)
Files: `GraphCanvasScrollView.swift` (where the camera is reported: `reportCamera`, bounds/magnify changes), `GraphCanvasItemLayer.swift` / `GraphCanvasLiveContentView.swift` or the picker view (a kit hook), `GraphCanvasPickerView.swift`, `GraphCanvasMessagePanel.swift` (the error panel hangs from the row the same way: decide whether it hides on a viewport change and say which in the report; it must not stay floating at the old place).
Do: one kit signal when the visible area changes (scroll, pan, zoom, live magnify), delivered to the live content; the picker closes its floating list (the row, its step and the typed query stay; typing again opens the list as today). Not on the camera change U-9 makes itself while opening the row (or close is harmless there because the list is not open yet — say which).
Failing test first: hosted — open a row, type "occ" (list open), scroll the canvas by `panByViewDelta` → list closed, row open, query "occ"; the same for a magnification change; typing "u" reopens the list.
Check: tests pass; scripts/lint.sh PASS.

### User round 4 — result
Head `879531284` (one commit for U-9 and U-10: they share `GraphCanvasScrollView.swift`, the README and the test file). U-9: `GraphCanvasViewportController.reveal(gridRect:margin:magnification:)`, math in `GraphCanvasCoordinates.contentOffset(revealing:…)`; `EvidenceGraphDocument` calls it when `liveSubjectID` changes, card frame plus `GraphCanvasPickerListLayout.maxHeight`, margin 24, magnification 1. Red proven: `openingARowPutsTheCardAt100PercentAndInView`. U-10: `GraphCanvasNSScrollView.reportCamera` → `GraphCanvasItemLayer.viewportChanged()` → live content; the picker closes its list (row, step, query kept). Red proven: `anyScrollOrZoomClosesTheOpenList`. Calls made by the implementer: the error panel re-frames under the row on a viewport change instead of hiding; a window resize also closes the list. Gate PASS at `879531284` (xcode-test 108 s).

Review (quick lens):

| ID | Severity | Title | Decision |
| --- | --- | --- | --- |
| QCK-1 | major | The fresh row after a save keeps `liveSubjectID`, so no reveal runs; the saved row pushes the open row and its list down, past the window on a card revealed near the bottom | To user (step 9.2) |
| QCK-2 | minor | `contentOffset(revealing:…)` has no unit test for a rect above/left, larger than the view, or at the document edge | To user (step 9.2) |

Nits (logged): `QCK-3 · EvidenceGraphDocument.swift:203 · revealMargin comment says it is the list's room` · `QCK-4 · the scroll test moves the clip directly, not through panByViewDelta`

## User round 5 — implementer + review
Batch: QCK-1, QCK-2 (round 4 review), USR-10 (user, 2026-12-10: the zoom reset and pan are jarring; animate them, short but perceptible). Path chosen by the user: implementer + review (quick lens).

### Fix plan U5

**U-11 — The fresh row after a save is brought into view** (QCK-1)
Files: `EvidenceCardEntryController.swift` (`open(subjectID:)`, the fresh-row branch of `submit()`), `EvidenceGraphDocument.swift` (the `.onChange(of: model.entry.liveSubjectID)` reveal hook).
Do: the reveal runs whenever a row opens, a fresh row after a save included: one observed signal the controller bumps in both places (e.g. a `rowOpenCount` or `revealRequest`), watched by the document instead of `liveSubjectID`. A new open uses magnification 1 (U-9); the fresh row after a save keeps the current zoom (`reveal` with the current magnification), so it only scrolls, and only when the room is out of view. Read the card frame after the saved row has stacked (the card has its new height).
Failing test first: `EvidenceGraphKeyRoutingHostedTests` — card revealed near the window's bottom, open, type and save one value → the card's frame plus the list room is inside `documentVisibleRect`, zoom unchanged.
Check: test passes; scripts/lint.sh PASS.

**U-12 — Unit tests for the reveal math** (QCK-2, QCK-3)
Files: `macos/ProvenenciaTests/GraphCanvasCoordinatesTests.swift`, `EvidenceGraphDocument.swift`.
Do: table-driven tests of `GraphCanvasCoordinates.contentOffset(revealing:margin:currentOrigin:visibleSize:documentSize:)`: rect below-right, above-left, already in view (no move), larger than the view (top-left kept in view), clamped at the document edge. Fix the `revealMargin` doc comment (QCK-3: it is the air around the rect; the list room is added separately).
Check: tests pass (a case that exposes a bug is fixed in the same commit); scripts/lint.sh PASS.

**U-13 — The reveal animates** (USR-10, user decision 2026-12-10)
Files: `GraphCanvasScrollView.swift` (`GraphCanvasViewportController.reveal`), README.
Do: zoom and scroll move together in one short animation (about 0.25 s, ease-in-out) through AppKit's animator (`NSAnimationContext.runAnimationGroup`, the scroll view's `animator().magnification` and the clip view's `animator().setBoundsOrigin`, then `reflectScrolledClipView`), or one equivalent path that keeps the item contents scale settle and the camera report working at the end. With `NSWorkspace.shared.accessibilityDisplayShouldReduceMotion` on, no animation (today's jump). The camera report at the end records the final camera; the list-close signal (U-10) during the animation is harmless because no list is open yet. A second reveal during a running one replaces it (no queue).
Failing test first: a hosted or unit test that a reveal with motion allowed is animated (duration > 0 through an injectable animation duration or a `reducesMotion` seam) and lands on the same final camera; with reduce motion on it lands at once. Keep the existing reveal tests passing (wait for the animation's end where they read the camera).
Check: tests pass; scripts/lint.sh PASS. The feel is the user's manual check.

### User round 5 — result
Head `b9ca92812`. `346f3dda3` U-12 (six-case table test of `contentOffset(revealing:…)`, passed first run, no bug; QCK-3 comment fixed). `b9ca92812` U-11 + U-13 (shared files): `EvidenceCardEntryController.revealRequest` (count, `keepsZoom`) bumped by `open` and the fresh-row branch of `submit()`; `revealAfterLayout` reruns a keep-zoom reveal on the next card layout change. Red proven for `theFreshRowAfterASaveIsBroughtIntoView`. Reveal animates with a 60 Hz timer over 0.25 s ease-in-out (AppKit's animator would make zoom and scroll fight); `reducesMotion` seam; `aRevealAnimatesUnlessMotionIsReduced` not run red. Existing hosted tests wait out the reveal (`settleReveal()`).

Gate FAIL at `b9ca92812`: swift-warnings.

| ID | Lens | Severity | Title | Decision |
| --- | --- | --- | --- | --- |
| GATE-1 | gate | blocker | `GraphCanvasScrollView.swift:511` capture of non-Sendable `apply` in a `@Sendable` closure; `:513` sending `timer` risks a data race | To user (step 9.2) |
| QCK-1 | quick | major | Each reveal frame reports a camera change, which closes the list: keys typed in the first 0.25 s after a row opens (or after a save) lose the list | To user (step 9.2) |
| QCK-2 | quick | minor | A user pan, scroll or zoom during a reveal is overwritten by the next frame (`stopReveal` only called by `reveal`) | To user (step 9.2) |
| QCK-3 | quick | minor | `revealAfterLayout` can stay armed (saved-without-row path) and later fire on any card's layout change | To user (step 9.2) |

Nits (logged): `QCK-4 · GraphCanvasScrollView.swift:444, 509 · 0.25 s and the quadratic ease belong in PVMotion`

## User round 6 — implementer + review
Batch: GATE-1, QCK-1, QCK-2, QCK-3, QCK-4 (round 5 gate and review). Path chosen by the user: implementer + review (quick lens).

### Fix plan U6

**U-14 — The reveal timer has no Swift concurrency warnings** (GATE-1, blocker)
Files: `macos/App/Features/GraphCanvas/GraphCanvasScrollView.swift` (`GraphCanvasViewportController.reveal`, around lines 497-525).
Failing output (gate swift-warnings at `b9ca92812`):
```
GraphCanvasScrollView.swift:511:17: warning: capture of 'apply' with non-Sendable type '(CGFloat) -> ()' in a '@Sendable' closure [#SendableClosureCaptures]
GraphCanvasScrollView.swift:513:27: warning: sending 'timer' risks causing data races; this is an error in the Swift 6 language mode [#RegionIsolation::SendingRisksDataRace]
```
Reproduce: `scripts/gate.sh --no-perf` (the swift-warnings check reads the xcode-test build log).
Do: keep the timer and the per-frame step on the main actor with no `@Sendable` capture of a non-Sendable closure: e.g. the controller (already `@MainActor`) holds the reveal's start, from/to camera and start time as stored state, and the timer's block calls `MainActor.assumeIsolated { self?.revealFrame() }` through a `[weak self]` capture only (the pattern `scheduleItemContentsScale` uses), or a `Task { @MainActor … }` loop with `Task.sleep` and cancellation. No `nonisolated(unsafe)`.
Check: `scripts/gate.sh --no-perf` prints PASS swift-warnings.

**U-15 — The reveal's own camera frames do not close the list** (QCK-1, major)
Files: `GraphCanvasScrollView.swift` (`reportCamera` → `items?.viewportChanged()`), `GraphCanvasItemLayer.swift`, `GraphCanvasLiveContentView.swift`, `macos/App/Features/EvidenceGraph/EvidenceCardLiveRowView.swift` (`viewportChanged`), `EvidenceGraphKeyRoutingHostedTests.swift`.
Failing test first: hosted — zoom to 0.5 so the open animates; open the row and type "occ" with no `settleReveal()`; wait until the viewport is not revealing → `picker.listFrameOnScreen != nil` and the list sits under the field (its top within a point of the field's bottom on screen). The same right after a save (type "res" straight after Return).
Do: while the viewport is revealing, the viewport signal says so (e.g. `viewportChanged(byReveal: Bool)` or the live content reads `isRevealing`); the row does not close its list for a reveal frame, only `panel.sync()`. At the reveal's end, one more signal re-anchors the open list under the field (the picker re-places its list window; no close). A user's scroll, pan or zoom still closes it (U-10's `anyScrollOrZoomClosesTheOpenList` keeps passing). Remove `settleReveal()` from tests that only needed it because of this (keep it where a test reads the final camera).
Check: tests pass; scripts/lint.sh PASS.

**U-16 — A user move stops a running reveal** (QCK-2)
Files: `GraphCanvasScrollView.swift`.
Failing test first: start a reveal (motion allowed), then `panByViewDelta` (and separately a `zoom(to:windowLocation:)`) mid-animation; after the animation's duration has passed, the camera is where the user's move left it, not the reveal's target.
Do: the user-driven camera paths (`zoom(to:windowLocation:)`, `panByViewDelta`, `center(onGridPoint:)`, `scrollWheel`, `magnify(with:)`) stop a running reveal first.
Check: test passes; scripts/lint.sh PASS.

**U-17 — The after-layout reveal is tied to the open card** (QCK-3)
Files: `EvidenceGraphDocument.swift` (`revealAfterLayout`).
Failing test first: save through the saved-without-row path (FakeStore returns no row), scroll away, then change another card's layout (move it) → the camera does not move.
Do: arm with the open Subject's id and its current card height; fire only when that Subject's layout height changes; disarm on the row's close, on a new open, and after it fires once.
Check: test passes; scripts/lint.sh PASS.

**U-18 — The reveal's timing lives in `PVMotion`** (QCK-4)
Files: `macos/App/DesignSystem/Tokens/PVMotion.swift`, `GraphCanvasScrollView.swift`.
Do: name the duration in `PVMotion` (reuse `durationNormal` 0.2 or add `durationReveal` = 0.25 with a one-line comment) and put the ease-in-out curve function beside the tokens (a static func on `PVMotion`), read by the reveal.
Check: scripts/lint.sh PASS.

### User round 6 — result
Head `ca1ee916a` (one commit for U-14, U-15, U-16, U-18: shared files that do not compile apart). U-14: reveal state stored on the controller, timer captures `[weak self]` only. U-15: `viewportChanged(byReveal:)`; reveal frames re-anchor (`GraphCanvasPickerView.reanchorList()`) instead of closing. U-16: user camera paths call `stopReveal()`. U-18: `PVMotion.durationReveal` (0.25), `PVMotion.easeInOutProgress(_:)`. Red proven: `typingDuringARevealKeepsTheListUnderTheField`, `typingDuringTheRevealAfterASaveKeepsTheListUnderTheField`, `aUserMoveStopsARunningReveal(pans:)`. U-17 reported not reproduced (`aSaveWithoutItsRowLeavesNoRevealWaitingOnAnotherCard` passed on old code); no code change. Full gate PASS at `ca1ee916a` (swift-warnings PASS, perf SKIP).

Review (quick lens):

| ID | Severity | Title | Decision |
| --- | --- | --- | --- |
| QCK-1 | major | U-17's test cannot fail: moving or selecting another card never changes `cardLayouts.layouts`; the untied `revealAfterLayout` Bool is still there | To user (step 9.2) |
| QCK-2 | major | With Reduce Motion on, a reveal jumps with no timer, so `byReveal` is false and the list closes | To user (step 9.2) |
| QCK-3 | minor | The after-save typing test does not check a reveal is running when it types | To user (step 9.2) |
| QCK-4 | minor | Kit README still names `viewportChanged()` and the old close rule; `settleReveal()` comment stale; not removed where unneeded | To user (step 9.2) |

Nits (logged): `QCK-5 · GraphCanvasScrollView.swift:452 · revealDuration alias of PVMotion.durationReveal`

## User round 7 — quick fix (simplify)
User's decision (2026-12-10): cover the common case only — a row opened on a card that is partly off-screen or zoomed away. A camera move after that (a save, another card, a later zoom) is the researcher's; the canvas does not chase it. This settles round 6's QCK-1 (the after-layout reveal is gone), QCK-2 (the only reveal left is the open's, which jumps before any key can land with Reduce Motion on), QCK-3 (its test is gone) and QCK-4.

| ID | Note | Decision |
| --- | --- | --- |
| QCK-1 (r6) | `revealAfterLayout` untied to the open card | Fixed in `284047215`: removed with the after-save reveal |
| QCK-2 (r6) | Reduce Motion jump closes the list | Resolved by `284047215`: only the open reveals, before any typing |
| QCK-3 (r6) | After-save typing test does not check a reveal runs | Test removed with the after-save reveal |
| QCK-4 (r6) | README and `settleReveal` comment stale | Fixed in `284047215` |
| QCK-5 (r6) | `revealDuration` alias | Fixed in `284047215`: reads `PVMotion.durationReveal` |

`284047215`: `revealRequest` is a plain count bumped only by `open(subjectID:)`; the document reveals at 1× on it; `revealAfterLayout` and `RevealRequest.keepsZoom` removed. Tests: `theFreshRowAfterASaveIsBroughtIntoView`, `typingDuringTheRevealAfterASaveKeepsTheListUnderTheField`, `aSaveWithoutItsRowLeavesNoRevealWaitingOnAnotherCard` removed; `aSaveLeavesTheCameraWhereItIs` added. Full gate PASS at `284047215` (xcode-test 119 s, swift-warnings PASS, perf SKIP).

## Cost
Plan: 6,049 words (check-plan-docs info line).

| Round | Agent | Model | Tokens |
| --- | --- | --- | --- |
| 0 | implementer | sonnet | 117k |
| 1 | CON | opus | 136k |
| 1 | MNT | opus | 118k |
| 1 | UX | opus | 110k |
| 1 | SEC+PRF | opus | 92k |
| 1 | implementer | sonnet | 263k |
| 2 | CON | opus | 102k |
| 2 | MNT | opus | 82k |
| 2 | UX | opus | 82k |
| 2 | SEC+PRF | opus | 57k |
| 2 | implementer | sonnet | 114k |
| U1 | implementer | sonnet | 151k |
| U1 | quick reviewer | opus | 68k |
| U2 | implementer | sonnet | 217k |
| U2 | CON | opus | 98k |
| U2 | MNT | opus | 74k |
| U2 | UX | opus | 77k |
| U3 | orchestrator (quick fix) | — | — |
| U4 | implementer | sonnet | 137k |
| U4 | quick reviewer | opus | 64k |
| U5 | implementer | sonnet | 121k |
| U5 | quick reviewer | opus | 48k |
| U6 | implementer | sonnet | 131k |
| U6 | quick reviewer | opus | 66k |
| | **Total** | | **2,525k** |
