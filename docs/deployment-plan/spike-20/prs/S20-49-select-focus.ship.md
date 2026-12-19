# Ship log — S20-49 A dropdown's click does not move the focus

**Plan:** [`S20-49-select-focus.md`](S20-49-select-focus.md) · **Branch:** `s20-49-select-focus` · **PR:** #1347
**State:** ready

## Round 0 — implement
Head `d351d7125`. lint PASS; `scripts/test.sh swift` PASS. Report deviations: `import SwiftUI` added to `PVSelectSession.swift` for `PVSelectKey.init?(_ key: KeyEquivalent)`; T-2 and T-4 run under the suites `PVContextMenuKeyboardTests` and `PVSelectSessionTests`; plan status written `Landed in #1347 (2026-12-19)`; no Landed note.

## Round 1 — review
Gate (beside review): PASS (no perf). Reviewers: CON, MNT, UX. Skipped: SEC+PRF (no security or performance path, no added SQL or URL code).

| ID | Lens | Severity | Title | Decision | Evidence / reason |
| --- | --- | --- | --- | --- | --- |
| UX-1 | UX | major | Keys the open menu does not take still edit the focused field behind it | Fix now → F-1 | verified: `PVPopupInput.init?` returns nil for a key `keyEquivalent` does not map (Delete 51, ←/→ 123/124, punctuation), so the watcher passes it to the first responder; with D-1 the first responder can be a `PVInput` elsewhere on the page. The plan's Stop condition and AC-3.3 ("a key in an open menu reaches a focused field") name this. Small, agreed (a Mac popup menu swallows the keys it does not use), reversible |
| MNT-1 | MNT | minor | `PVSelect` keeps a whole `PVContextMenuKeyboard` only to copy its highlight | Rejected | contradicted by D-2 ("`keyboard` then carries only the rows' highlight"); the highlight-only input was named in the plan review's Writer's own calls and the user did not take it up (2026-12-19) |
| CON-1 | CON | nit | Plan status Landed with no Landed note | Fix now → F-2 | F-1 is a deviation from the plan, so the note is owed |

Nits (logged): `MNT-2 · PVSelect.swift:307-310 · guard can never fail for the five named keys; use if let or a comment` · `MNT-3 · PVContextMenu.swift:346-351 · say onKey is never called with keysStayInField` · `MNT-4 · PVSelect.swift:282-291 · handleMoveCommand's hand mapping beside PVSelectKey(_:), one-line pointer`

### Fix plan 1

**F-1 — An open select swallows the keys it does not take** (from UX-1)
Files: `macos/App/DesignSystem/Components/Popup/PVPopup.swift`, `macos/App/DesignSystem/Components/Select/PVSelect.swift`, `macos/ProvenenciaTests/PVPopupTests.swift`, `macos/App/DesignSystem/README.md`. Skill: `add-ui-component`, `add-swift-test`.
Failing test first: `PVPopupTests` `decidesEveryRow` rows — `.otherKey` with `PVPopupOptions()` → `.pass`; with `swallowsOtherKeys: true` → `.swallow`; with `.popupList` → `.pass`. And a mapping test: key code 51 (Delete), no modifiers → `.otherKey`; 48 (Tab) → nil; 51 with ⌘ → nil; 51 with ⌃ → nil.
Do:
- `PVPopupOptions` gains `var swallowsOtherKeys = false` *(new)*: the open popup owns the keyboard, as a Mac popup button's menu does; a key it does not take, with neither ⌘ nor ⌃, is swallowed. Tab still passes (the plan's Out line keeps Tab).
- `PVPopupInput` gains `case otherKey` *(new)*: a `.keyDown` that `keyEquivalent` maps to nil, is not Tab (48), and has neither ⌘ nor ⌃. Reduce it through one static, testable function beside `keyEquivalent` (no `NSEvent` in the test), as `keyEquivalent` is.
- `PVPopupDecision` gains `case swallow` *(new)*; `decide` returns `.pass` for `.otherKey` when `keysStayInField` or not `swallowsOtherKeys`, else `.swallow`. `PVPopupWatcherView`'s apply consumes the event for `.swallow` and does nothing else.
- `PVSelect` passes `PVPopupOptions(swallowsOtherKeys: true)` to `.pvContextMenu`.
- A mapped key `PVSelect`'s `onKey` returns nil for stays as it is (only while disabled, when the menu closes).
- README: the Popup row names `swallowsOtherKeys`; "The Select contract" Open column says keys the menu does not use are swallowed, Tab and ⌘/⌃ shortcuts excepted.
Check: the new tests pass; `scripts/test.sh swift -only-testing:ProvenenciaTests/PVPopupTests` PASS; scripts/lint.sh PASS.

**F-2 — Landed note** (from CON-1)
Files: `docs/deployment-plan/spike-20/prs/S20-49-select-focus.md`.
Do: add the `**Landed:**` line under Status, as other Spike 20 plans do: built on `ac7af5710`; differs from the plan in F-1 (`swallowsOtherKeys`, an open select swallows the keys it does not take) and in `import SwiftUI` in `PVSelectSession.swift`. Add to §10 manual step 3: with a Promote research label focused, click a target dropdown, press Delete and ← → : the label's text is unchanged.
Check: `python3 scripts/check-plan-docs.py docs/deployment-plan/spike-20/prs/S20-49-select-focus.md` 0 errors; scripts/lint.sh PASS.

## Round 1 — fix
Head `e2a8a218f`. lint PASS; PVPopupDecisionTests, PVPopupInputTests, PVSelectSessionTests PASS. F-1 and F-2 done; `completed.md` paragraph updated for F-1. Deviations: the reduction is `PVPopupInput.keyInput(keyCode:characters:modifiers:)` (returns `.key`, `.otherKey` or nil), which the `NSEvent` init calls; the `.swallow` cases sit in their own test, `otherKeyIsSwallowedOnlyWhenAsked`. The F-1 tests were written with the fix, not run red first (they could not compile before it). CON-1 (F-2): Resolved, read by the orchestrator.

## Round 2 — review
Gate: none beside it (step 8 runs the full gate). Reviewers: UX (UX-1 was a Fix-now major). Scope `1bd50d182...e2a8a218f`. UX-1 Resolved; no new finding.

## Result
Gate PASS (full, at `e2a8a218f`; go-perf skipped, no Go change) · open: none · follow-ups: none · to user: —

## User round 1 — quick fix
Batch: USR-1, USR-2 (user, 2026-12-19). Path chosen by the user: quick fix, after a focus trace (not committed).

| ID | Note | Decision |
| --- | --- | --- |
| USR-1 | Tab to a dropdown, Space: the menu opens but the focus moves to the research label | Fixed in `9ac5e08f9`. Trace: no event between the open and AppKit moving the first responder to the next key view. `PVSelectPositionContent` was an `if`/`else` modifier; the position goes nil ↔ set on open and close, so the trigger's identity switched and SwiftUI rebuilt its key view. Now one `accessibilityCustomContent` with an optional value. Also the cause of the unexplained focus drop ~60 ms after a menu closed (plan Context). No test: view identity is not reachable without a hosted window (S19-27 D-10). Swept the kit's other `if`/`else` modifiers: none wraps a focusable view under a condition that changes |
| USR-2 | First clicks on a dropdown ignored on the first Promote page after launch | Fixed in `f770dbdf5` (user reproduced it: Sources graph A, then graph B, then Promote). Trace: the first click opened the menu with `triggerScreen=(0,0,0,0)`, a 1-point panel, so the second click closed an invisible menu and the third showed it. `PVSelectScreenAnchor` cached the frame from `updateNSView`, which skipped a view not yet in a window and never ran on scroll. Now measured live in `presentMenu`, as `PVPopupList.popupFrame` reads its anchor; no window closes the session. Seen before this PR |

Gate PASS at `9ac5e08f9` (full; go-perf skipped, no Go change). The branch is stacked on #1340 (merged its branch, version 0.99.3).

## Cost
Plan: 3,684 words (check-plan-docs info line).

| Round | Agent | Model | Tokens |
| --- | --- | --- | --- |
| 0 | implementer | sonnet | 127k |
| 1 | CON | opus | 78k |
| 1 | MNT | opus | 73k |
| 1 | UX | opus | 73k |
| 1 fix | implementer | sonnet | 85k |
| 2 | UX | opus | 37k |
| U1 | orchestrator (quick fix) | — | — |
| | **Total** | | **473k** |
