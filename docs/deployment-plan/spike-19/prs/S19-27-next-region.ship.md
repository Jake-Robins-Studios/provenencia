# Ship log — S19-27 Next Region

**Plan:** [`S19-27-next-region.md`](S19-27-next-region.md) · **Branch:** `s19-27-next-region` · **PR:** #1333
**State:** stopped — D-2 fails on the Mac (USR-1); PR back to draft, plan back to plan-pr (user, 2026-12-18)

## Round 0 — implement
Head `34e7a962a`. Lint PASS. T-1 to T-3 pass (`scripts/test.sh swift`). Report: version 0.97.3 → 0.98.0 (main had moved past the plan's 0.96.0); a new three-turn helper `readsAfterThreeTurns` in `PVFieldFocusTests` beside the two-turn one. ACs and STEP-5 are manual checks (D-10), left to the user.

## Round 1 — review
Base `d67680c31`, head `34e7a962a`. Gate (beside review): FAIL swift-warnings → GATE-1. Reviewers: CON, MNT, UX. Skipped: SEC+PRF (no security or performance path, no added SQL or URL code; the diff reads no stored data). CON: no findings.

| ID | Lens | Severity | Title | Decision | Evidence / reason |
| --- | --- | --- | --- | --- | --- |
| GATE-1 + MNT-1 | gate, MNT | blocker | `readsAfterThreeTurns` raises four Swift 6 sendability warnings, and it is a second turn-reading helper beside `writesAfterTwoTurns` | Fix now → F-1 | gate output; both helpers read at `PVFieldFocusTests.swift:127,139` |
| UX-1 | UX | minor | With a toast showing, ⌃` into Page may land on the toast's Dismiss button | Fix now → manual check step (PR body); code change only if the check shows it | `PVToastStack` overlay sits inside `.workspaceRegion(.page)` (`WorkspaceContent.swift:33-35`); which stop `resetFocus` picks is geometry, unknowable without running the app. Low confidence, so no code change yet |

Nits (logged): `MNT-2 · macos/App/Features/Workspace/WorkspaceLeaveCheck.swift:111 · read showsSheet instead of calling windowShowsSheet() directly`

### Fix plan 1
**F-1 — One warning-free turn-reading helper** (from GATE-1, MNT-1)
Files: `macos/ProvenenciaTests/PVFieldFocusTests.swift`. Skill: `add-swift-test`.
Failing check first: the gate's swift-warnings step printed
```
macos/ProvenenciaTests/PVFieldFocusTests.swift:144:26: warning: sending 'seen' risks causing data races; this is an error in the Swift 6 language mode [#RegionIsolation::SendingRisksDataRace]
macos/ProvenenciaTests/PVFieldFocusTests.swift:144:43: warning: type 'T' does not conform to the 'Sendable' protocol; this is an error in the Swift 6 language mode
macos/ProvenenciaTests/PVFieldFocusTests.swift:144:60: warning: sending 'reads' risks causing data races; this is an error in the Swift 6 language mode [#RegionIsolation::SendingRisksDataRace]
macos/ProvenenciaTests/PVFieldFocusTests.swift:146:38: warning: sending 'seen' risks causing data races; this is an error in the Swift 6 language mode [#RegionIsolation::SendingRisksDataRace]
```
Reproduce: `scripts/test.sh swift -only-testing:ProvenenciaTests/PVFieldFocusTests` and look for `warning:` lines from `PVFieldFocusTests.swift` in the build output.
Do: keep one helper, `reads<T>(afterTurns n: Int, _ reads: @escaping @MainActor () -> T) async -> [T]`, still queuing main-queue blocks behind the claim (no task-resume timing). Make it compile with no warning: keep `seen` and the `reads` call main-isolated (for example the helper and the recursion `@MainActor`, with `T: Sendable` if the continuation needs it, or the turn body inside one `MainActor.assumeIsolated`). Move `focusClaimReportsHowItSettled` onto `n: 3` and the three `writesAfterTwoTurns` callers onto `n: 2`, checking `== [first, second]`. Delete `writesAfterTwoTurns` and `readsAfterThreeTurns`. Update the plan's Landed note line that mentions the separate three-turn helper.
Check: `PVFieldFocusTests` passes with no `warning:` line from the file; `grep -n 'AfterTwoTurns\|AfterThreeTurns' macos/ProvenenciaTests` prints nothing; scripts/lint.sh PASS.

## Round 1 — fix
Head `6ced26bc9`. Lint PASS. F-1 done: one `@MainActor` helper `reads(afterTurns:)` with `T: Sendable`, the queued block `DispatchQueue.main.async { @MainActor in … }`; `PVFieldFocusTests` passes with no warning from the file; old helpers gone.

## Round 2 — review
Gate: none beside it (step 8 runs the full gate). Reviewers: MNT (had MNT-1 major), scoped `34e7a962a...6ced26bc9`. GATE-1 is test-only: the full gate confirms it.

MNT-1 + GATE-1 · Resolved (MNT round 2: one helper, old names gone). No new findings.

## Result
Full gate PASS at `6ced26bc9` (main unmoved at `d67680c31`, no merge needed). Open: none · follow-ups: none · to user: — · UX-1 rides as manual step 7.

## Cost
Plan: 4,417 words (check-plan-docs info line).

| Round | Agent | Model | Tokens |
| --- | --- | --- | --- |
| 0 | implementer | sonnet | 126k |
| 1 | CON | opus | 75k |
| 1 | MNT | opus | 71k |
| 1 | UX | opus | 73k |
| 1 | implementer (F-1) | sonnet | 70k |
| 2 | MNT | opus | 37k |
| | **Total** | | **452k** |

## User round 1 — stopped, back to plan-pr
Batch: USR-1 (user, 2026-12-18), collecting.

| ID | Note | Decision |
| --- | --- | --- |
| USR-1 | Manual step 1: on the Sources list (arrows move between rows), ⌃` three times shows no ring in the sidebar; neither ⌃` nor ⌃⇧` changes anything visible, no ring moves anywhere. Follow-up (user): both items are in the View menu; View › Next Region by mouse from a list row takes focus off the list but lands nowhere; keyboard navigation is on | Plan §11 stop condition 1 hit (D-2): `resetFocus(in:)` does not move the keyboard into a region scope, and clears it from where it was (stop condition 6). Not a fix-round item. User (2026-12-18): back to plan-pr. Direction: no AppKit landing (sidebar, Back/Forward and the search field are SwiftUI-only stops; `makeFirstResponder` would fight `navFocused`/`omnibarFocused`); sidebar and toolbar land through their own `@FocusState`, like ⌘K; the page approach is chosen after finding why `resetFocus(in:)` failed |

## Replan — 2026-12-18
Plan refreshed with plan-pr against branch head `659bec448`: a hosted probe showed `resetFocus(in:)` moves nothing on macOS while `@FocusState` writes land. Each region and page now marks its entry stops (`pvRegionEntry(rank:)`), a lint check (`region-entries`) keeps new pages and kit controls from forgetting, the composer is marked (user), and ⌘K folds into the region navigator. Plan review: 2 rounds, all answered ([review log](S19-27-next-region.review.md), Refresh section). Next: resume ship-pr from round 0 on this branch.
