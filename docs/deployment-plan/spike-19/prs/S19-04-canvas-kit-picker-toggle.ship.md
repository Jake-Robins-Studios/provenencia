# Ship log — S19-04 Canvas kit: type-ahead picker and toggle

**Plan:** [`S19-04-canvas-kit-picker-toggle.md`](S19-04-canvas-kit-picker-toggle.md) · **Branch:** `s19-04-canvas-kit-picker-toggle` · **PR:** #1205
**State:** ready

## Round 0 — implement
Head `6f6a1acb4` (base `a62713806`). Gate PASS (orchestrator run). Report deviations: `GraphCanvasPickerListLayout.shownRows` exposed; `GraphCanvasPickerListView.init(font:)` added and sets `acceptsMouseMovedEvents` on its panel; `optionsChanged` re-lands with `land` on a blank query so an arrow-opened list stays open; extra hosted test `clickOutsideCloses`; `PVSwitch` size constants `nonisolated`; left arrow sent via raw `pressKey`; version 0.75.7 (main was 0.75.6); T-6 uses rows 0 and 1, not row 2. Manual only: AC-1.11, AC-1.12, AC-2.6, AC-3.1; real-click and real-hover stop conditions left to manual check 2.

## Round 1 — review
Reviewers: CON, MNT, UX, SEC+PRF (route-reviewers: all RUN).

| ID | Lens | Severity | Title | Decision | Evidence / reason |
| --- | --- | --- | --- | --- | --- |
| PRF-1 | PRF | major | Picker filters all options 3× per keystroke and per `mouseMoved` | Fix now → F-1 | Plan §Scale: "one `filter` per keystroke"; reviewer bench 2.78 ms/filter at 300 options; `sync()` and `speech` re-filter (read `GraphCanvasPickerView.sync`) |
| UX-1 | UX | major | Caps Lock on: Space does not flip the toggle | Fix now → F-2 | verified: `GraphCanvasToggleView.keyDown` masks with `.deviceIndependentFlagsMask`, which includes `.capsLock`; D-10 says "a bare Space" |
| UX-2 | UX | major | Held Space flips once per key repeat | Fix now → F-2 | verified: no `isARepeat` check in `keyDown`; F-2's test proves it red first |
| MNT-1 | MNT | major | Arrow-key test events built in three places | Fix now → F-3 | same-pass cleanup: PR adds `TestKey.up/.down` and the inline ← and edits `SourcesOutlineHostedTests.swift` |
| UX-3 | UX | minor | Toggle flips on mouse down, not on release like `PVSwitch` | Fix now → F-4 | Small, reversible. STEP-4 says "`mouseDown` flips"; D-9 says only "a click flips without focus". Release-inside matches `PVSwitch` (a `Button`) and avoids flips at the start of a canvas drag → Calls made in review |
| CON-5, UX (outside lens) | CON/UX | minor | On a cut-down list the highlight can scroll past the painted rows | Fix now → F-5 | verified: `GraphCanvasPicker.swift:185-191` use `maxVisibleRows`; `place()` rebuilds the layout with fewer `shownRows` |
| MNT-2 | MNT | minor | `land(options:hasQuery:)` has two branches that do the same thing | Fix now → F-6 | code this PR adds |
| MNT-3 | MNT | minor | The thumb-offset formula is written twice | Fix now → F-6 | PR touches both copies |
| MNT-4 | MNT | minor | The trimmed-query rule is split between the state and the view | Fix now → F-6 | code this PR adds |
| CON-1 | CON | minor | AC-2.4 Tab skip never presses Tab | Fix now → F-7 | test gap on an AC |
| CON-2 | CON | minor | `pickNeedsAHighlight` does not test what it says | Fix now → F-7 | read lines 112–129 |
| CON-3 | CON | minor | AC-1.4 empty line never checked where it is drawn | Fix now → F-7 | test gap on an AC |

Nits (logged): `MNT-5 · PVTextArea.swift:634 · map Move first, name ↑/↓ once` · `MNT-6 · GraphCanvasKitGallery.swift · shared caption helper` · `UX-4 · GraphCanvasPickerListView.swift:31 · list element with no rows; consider hiding from accessibility (D-3 keeps the role)` · `CON-4 · GraphCanvasPickerTests.swift · rename r1…r18`

### Fix plan 1

**F-1 — Filter once per query or options change** (from PRF-1)
Files: `macos/App/Features/GraphCanvas/Kit/GraphCanvasPicker.swift`, `GraphCanvasPickerView.swift`, tests in `GraphCanvasPickerTests.swift`.
Do: the picker view holds the current matches (`PVComboBoxMatch.filter(options, query)`), recomputed only when `options` is set or the query changes (type, setQuery, escape, pick). `GraphCanvasPickerState`'s `move` / `hover` / `scroll` / `pick` / `speech` / `optionsChanged` take those matches, not the raw options, and do not filter. `type(query, options)` may filter once and the view keeps that result. `onHover` and `onScroll` call `sync()` only when the state changed (`GraphCanvasPickerState` is `Equatable`). Update the state tests to the new signatures.
Check: `rg -n 'PVComboBoxMatch.filter' macos/App/Features/GraphCanvas/Kit` prints only the single call site(s) that run on a query or options change; scripts/check-pr.sh PASS.

**F-2 — Space flips once, Caps Lock ignored** (from UX-1, UX-2)
Files: `GraphCanvasToggleView.swift`, `GraphCanvasToggleHostedTests.swift`.
Failing test first: in `spaceFlipsWhenFocused` (or a sibling), Space with `.capsLock` flips; a second Space `keyDown` with `isARepeat: true` leaves `changes == [true]`.
Do: test only `[.command, .control, .option, .shift]` for "bare"; a repeat Space is ignored quietly (no `interpretKeyEvents`, no flip). Add `isARepeat` to the test key helper if needed.
Check: the tests pass; check-pr PASS.

**F-3 — One arrow-key test helper** (from MNT-1)
Files: `macos/ProvenenciaTests/HostedWindow.swift`, `SourcesOutlineHostedTests.swift`, `GraphCanvasInputHostedTests.swift`.
Do: `TestKey` gains `.left`, `.right`, `.home`, `.end` with their characters, key codes and `[.numericPad, .function]`. `SourcesOutlineHostedTests.press` takes a `TestKey` and calls `pressKey(_:in:)`; delete its `codes` table. `arrowsGoToOnOtherCommand` uses `pressKey(.left, in:)`.
Check: `rg -n 'numericPad' macos/ProvenenciaTests` prints only `HostedWindow.swift`; check-pr PASS.

**F-4 — The toggle flips on release inside** (from UX-3)
Files: `GraphCanvasToggleView.swift`, `GraphCanvasToggleHostedTests.swift`.
Failing test first: `clickFlips` sends down then up inside → one flip; a new case, down inside then up outside the bounds → no flip.
Do: `mouseDown` records the press (when enabled) and takes no focus; `mouseUp` flips when the press began on the toggle and the release is inside `bounds`. Keep `acceptsFirstMouse`. `accessibilityPerformPress` unchanged.
Check: the tests pass; check-pr PASS.

**F-5 — Scroll by the rows actually shown** (from CON-5, UX outside-lens)
Files: `GraphCanvasPicker.swift`, `GraphCanvasPickerView.swift`, `GraphCanvasPickerTests.swift`.
Failing test first: a state test with 4 shown rows: ↓ to row 5 → `firstVisibleRow == 2`.
Do: `followHighlight` and `scroll` (and the clamp at `:185-191`) take the shown row count; the view passes `listLayout.shownRows` (8 by default).
Check: the test passes; check-pr PASS.

**F-6 — State and switch tidy** (from MNT-2, MNT-3, MNT-4)
Files: `GraphCanvasPicker.swift`, `GraphCanvasPickerView.swift`, `PVSwitch.swift`, `GraphCanvasToggle.swift`.
Do: `land(options:)` with no `hasQuery`, always `highlight.land` and `firstVisibleRow = 0`, one-line comment that an open list always lands; `type`, `optionsChanged` and the closed branch of `move` call it. `GraphCanvasPickerState.trimmedQuery`; `isBlank` and the view's `sync()` read it. `PVSwitch.thumbOffset(isOn:)` (`nonisolated static`) beside the size statics, used by `PVSwitch.body` and the toggle layout.
Check: existing tests pass; check-pr PASS.

**F-7 — Test gaps** (from CON-1, CON-2, CON-3)
Files: `GraphCanvasToggleHostedTests.swift`, `GraphCanvasPickerTests.swift`, `GraphCanvasPickerHostedTests.swift`, `GraphCanvasPickerListView.swift`.
Do: `noFocusWithoutKeyboardNavigation` focuses the input, presses Tab and Shift-Tab, and expects the input's field editor still first responder each time. `pickNeedsAHighlight`: assert the first block's pick `== properties[0]`, drop or rename `arrowed`, and replace the empty-options case with all-disabled options → `pick(row: nil, …) == nil`. Give the list view a read-only `shownEmptyLine`; `nothingTypedShowsNoList` types "zzz " and expects `"none: zzz"`.
Check: the tests pass; check-pr PASS.

## Round 1 — fix
Head `4303eb8c2`. Gate PASS (orchestrator run). F-1 to F-7 done. Failing-first was not run for F-2, F-4 or F-5: the tests and the fixes were written in the same pass. UX-1 and UX-2 had already been verified against the old code by reading it. `PVComboBoxMatch.filter` now has one call site (`GraphCanvasPickerView.swift:170`), and `numericPad` appears only in `HostedWindow.swift`. The CON-1 to CON-3 fixes were read by the orchestrator: **Resolved** (CON sent no blocker or major, so no round-2 review).

## Round 2 — review
Reviewers: MNT, UX, SEC+PRF (the lenses with a Fix-now major). Scope `6f6a1acb4...4303eb8c2`.

| ID | Lens | Result |
| --- | --- | --- |
| MNT-1 | MNT | Resolved: `numericPad` only in `HostedWindow.swift:191` |
| UX-1, UX-2 | UX | Resolved: `GraphCanvasToggleView.swift:114-116`; test `spaceFlipsOnceWithCapsLockAndIgnoresRepeats` |
| PRF-1 | PRF | Resolved: one `filter` call site, `GraphCanvasPickerView.swift:170`; hover and scroll sync only on a state change |
| UX-3, CON-5, MNT-2 to MNT-4 | orchestrator | Resolved (read in the fix commits; MNT and UX reviewers confirmed in passing) |

New findings: none (all three verdicts Clean). No Fix plan 2.

## Result
Merged `origin/main` @ `32a19a72b` (docs only: the S20-22 plan) and noted the review changes in the plan's Landed note. Gate PASS at `0386e7bd4`. Open: none · follow-ups: none · to user: none. Call made in review: UX-3 (the toggle flips on release inside it, not on `mouseDown`).

## Cost
Plan: 5,925 words (check-plan-docs info line).

| Round | Agent | Model | Tokens |
| --- | --- | --- | --- |
| 0 | implementer | sonnet | 231k |
| 1 | CON | opus | 135k |
| 1 | MNT | opus | 101k |
| 1 | UX | opus | 96k |
| 1 | SEC+PRF | opus | 64k |
| 1 | implementer (fix) | sonnet | 140k |
| 2 | MNT | opus | 55k |
| 2 | UX | opus | 41k |
| 2 | SEC+PRF | opus | 45k |
| | **Total** | | **908k** |
