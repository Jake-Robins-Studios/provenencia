# Ship log — S19-27 Next Region

**Plan:** [`S19-27-next-region.md`](S19-27-next-region.md) · **Branch:** `s19-27-next-region` · **PR:** #1333
**State:** fixing 1 (cycle 2)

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

## Cycle 2 — Round 0 — implement
Head `788c971a1`. Lint PASS (with the new `region-entries`). Targeted suites pass, T-4 included; the STEP-5 break test fails as planned. Deviations: `pvRegionEntry(rank: Int? = 0)` (nil marks nothing; Promote's `isEntry`); `PVInlineEdit` clears the rank for its display and trailing slots too; `EvidenceGraphHeader`'s hidden measuring copy marks nothing; the check counts `pvFieldFocus`/`PVFieldFocusModifier` users as focus points; `sourceTypePageView` added to `ENTRY_FILES`; the `focusOmnibar` L10n key kept (STEP-2's `rg` matches only it).

## Cycle 2 — Round 1 — review
Base `d67680c31`, head `788c971a1`. Reviewers: CON, MNT, UX, SEC+PRF (routed: list and table kit files). Gate beside it.

Gate (`--no-perf`): FAIL swift-warnings → GATE-1. CON: clean (2 minors). MNT: changes needed. UX: changes needed. SEC+PRF: clean (one outside-lens note → CON).

| ID | Lens | Severity | Title | Decision | Evidence / reason |
| --- | --- | --- | --- | --- | --- |
| GATE-1 | gate | blocker | `PVRegionEntry.swift:17` `defaultValue` not concurrency-safe (`FocusState.Binding?`) | Fix now → F-1 | gate output; precedent `nonisolated(unsafe) static let defaultValue` in `PVSheet.swift:345`, `PVShowMoreRow.swift:94` |
| MNT-1 | MNT | major | Composites a page marks whole: `PVInlineEdit` clears with raw env writes, `PVTable`'s header filter `PVSelect`s get the rank too (two views, one value) | Fix now → F-2 | verified: `PVTable.header` is a sibling of the row list; `PVSelect` → `PVFieldFocusModifier` → point |
| UX-1 | UX | major | ⌃` can land on a stop scrolled off screen (Promote rows, Event/Place unpinned header) | Fix now → F-3 | verified: nothing in the landing scrolls; repo pairs `FocusClaim` with `pvScrollsRowIntoView` (`PVShowsOnRequest`) for this reason |
| SEC-N1 | CON (routed) | minor | `PVRegionEntryPoint`'s `if/else` changes structural identity when a control's rank flips (Promote `isEntry` moving) | Fix now → F-4 | read: `if let focus, let region, let rank { … } else { content }` |
| MNT-2, CON-3 | MNT, CON | minor | Kit half of `region-entries` decides per file, so a second unpointed focusable in a pointed file passes | Fix now → F-5 | read: `check_kit` `any(helper in line …)` per file |
| CON-1 | CON | minor | Landed note omits `SourceTypePageView.swift` in `ENTRY_FILES` | Fix now → F-6 | script lines 43–46 vs plan |
| CON-2 | CON | minor | No test that a repeated move is a new request | Fix now → F-7 | `rg WorkspaceRegionCoordinator macos/ProvenenciaTests` empty |

Nits (logged): `MNT-3 · WorkspaceRegion.swift · set walkGeneration only in the .step arm` · `MNT-4 · EvidenceGraphHeader.swift:106 · marksEntry Bool → .pvRegionEntry(rank: nil) at the call` · `MNT-5 · README:137, add-ui-component:79 · ".focused or .focusable"` · `MNT-6 · keyboard-regions.md:28-29 · merge the two @FocusState bullets` · `UX-2 · SourceTypePageHeader.swift:32 · Delete (danger) as rank 1`. MNT-3 to MNT-6 ride F-8 (lines this PR adds). UX-2 contradicts D-11's table: logged, asked at hand-off.

### Fix plan 1

**F-1 — Make the entry-focus key's default concurrency-safe** (GATE-1)
Files: `macos/App/DesignSystem/Components/FocusRegion/PVRegionEntry.swift`.
Do: `nonisolated(unsafe) static let defaultValue: FocusState<PVRegionEntry?>.Binding? = nil`, as `PVShowMoreRow.swift:94` does. Failing output: `PVRegionEntry.swift:17:16: warning: static property 'defaultValue' is not concurrency-safe because non-'Sendable' type 'FocusState<PVRegionEntry?>.Binding?' may have shared mutable state`.
Check: `scripts/test.sh swift -only-testing:ProvenenciaTests/WorkspaceRegionTests` builds with no warning in `PVRegionEntry.swift`.

**F-2 — One rule for a composite a page marks whole** (MNT-1, MNT-5)
Files: `PVInlineEdit.swift`, `PVTable.swift`, `PVRegionEntry.swift`, `macos/App/DesignSystem/README.md`, `.agents/skills/add-ui-component/SKILL.md`.
Do: a kit composite a page may mark clears the rank on every part but its entry control with `.pvRegionEntry(rank: nil)`. Replace `PVInlineEdit`'s three `.environment(\.pvRegionEntryRank, nil)` with it. Apply it to `PVTable`'s `header(shown)`. Say the rule in the `pvRegionEntry` doc comment, the README Interaction state sentence and the `add-ui-component` line (both saying "`.focused` or `.focusable`"); the README's InlineEdit and Table rows name the control that takes the mark (pencil; row list).
Check: `rg 'pvRegionEntryRank' macos/App` prints only `PVRegionEntry.swift`; scripts/lint.sh PASS.

**F-3 — A landing brings its stop into view** (UX-1)
Files: `PVRegionEntry.swift`; precedent `PVShowsOnRequest` + `DesignSystem/Components/ScrollRowIntoView/PVScrollRowIntoView.swift`.
Do: in `PVRegionEntryPoint`, when the bound entry becomes this point's value, scroll the control into view the way `PVShowsOnRequest` pairs `pvScrollsRowIntoView` with its claim (a stable id on the content; no scroll view → nothing happens). Add to the plan's manual check step 7 and the PR body: "Scroll Promote and a long Place page to the bottom, then press ⌃` from the search field: the page scrolls and the ring is on screen."
Check: `-only-testing:ProvenenciaTests/PVFieldFocusTests -only-testing:ProvenenciaTests/PVTableSelectionTests -only-testing:ProvenenciaTests/PVListTests` pass.

**F-4 — Keep one structure in the entry point** (SEC-N1)
Files: `PVRegionEntry.swift`.
Do: when the focus binding and region are present, always apply `.focused(focus, equals:)`; a nil rank binds a value the navigator never writes (`PVRegionEntry(region: region, rank: -1)`), so the content's identity does not change when a rank flips. Without a binding or region, the content is returned unchanged (that never flips on screen). Must not conflict with F-3.
Check: as F-3.

**F-5 — The kit check decides per focus line** (MNT-2, CON-3)
Files: `scripts/check-region-entries.py`.
Do: each `.focused(` / `.focusable(` line (not `.focusable(false)`) in a non-exempt kit file passes only if a point token (`pvRegionEntryPoint`, `pvFieldFocus`, `PVFieldFocusModifier`) appears within the same modifier chain, read as the next 6 lines or the previous 6; otherwise fail naming the file and line. Keep `KIT_EXEMPT`.
Check: `python3 scripts/check-region-entries.py` passes on the tree; adding `.focusable()` to a fresh `Text` at the end of `PVHelpIcon.swift`'s body fails it naming that line (revert, do not build).

**F-6 — Landed note names the extra `ENTRY_FILES` file** (CON-1)
Files: the plan. Do: Landed note gains "`sourceTypePage` also lists `SourceTypePageView.swift` (its rank-2 Label field, STEP-4)". Check: `python3 scripts/check-plan-docs.py <plan>` 0 errors.

**F-7 — A repeated move is a new request** (CON-2)
Files: `macos/ProvenenciaTests/WorkspaceRegionTests.swift`.
Do: `requestsCountSoTheSameMoveTwiceIsNew` *(new)*: `move(.next)` twice → two different requests, generations 1 then 2; then `focus(.searchField)` → `.entry(.searchField)`, generation 3.
Check: `-only-testing:ProvenenciaTests/WorkspaceRegionTests` passes.

**F-8 — Ride-along nits in this PR's lines** (MNT-3, MNT-4, MNT-6)
Do: `begin` sets `walkGeneration` only in the `.step` arm; `EvidenceGraphHeader`'s `marksEntry` Bool goes, the measuring copy's views take `.pvRegionEntry(rank: nil)` at the call; merge `keyboard-regions.md`'s two `@FocusState` bullets into one.
Check: scripts/lint.sh PASS.

MNT-1: Resolved. UX-1: resolved in intent; its wiring raised UX-3.

| ID | Lens | Severity | Title | Decision | Evidence / reason |
| --- | --- | --- | --- | --- | --- |
| UX-3, MNT-note | UX, MNT | blocker | Every unmarked point in a region binds one shared value `(region, -1)`: a click or Tab onto any of them writes it back, and every other unmarked point scrolls itself into view (and SwiftUI sees many views with one focus value, D-8) | Fix now → F-9 | verified: `PVRegionEntry.swift:59-70`, one window `@FocusState entry` (`WorkspaceRegion.swift:109,117`); no `rank != nil` guard |
| MNT-7 | MNT | blocker | `PVRegionEntryPoint` hand-copies `PVShowsOnRequest`'s id + `pvScrollsRowIntoView` | Fix now → F-9 | verified: `PVShowsOnRequest.swift:8-13` same body; it scrolls with no focus when `focus` is nil |

Nits (logged): `MNT-PRF · PVRegionEntry.swift:63-69 · every kit point in a region now adds an onChange and a scroll reader` (F-9 limits the scroll to marked points).

### Fix plan 2

**F-9 — An unmarked point shares nothing; only a marked point scrolls, through `PVShowsOnRequest`** (UX-3, MNT-7)
Files: `macos/App/DesignSystem/Components/FocusRegion/PVRegionEntry.swift`.
Do: an unmarked point binds a value unique to it that no navigator writes: `PVRegionEntry(region: region + "#" + id.uuidString, rank: -1)` with its own `@State private var id = UUID()`, so no two views share a value and the structure stays one (F-4). The `onChange(of: focus.wrappedValue)` counts a landing only when `rank != nil && new == entry`. Replace `.id(id).pvScrollsRowIntoView(id, whenRequested: landings)` with `.pvShowsOnRequest(landings)`. Rewrite the `unmarkedRank` comment to say the value is unique per point and why. Plan manual step 7 and the PR body add: "Scroll a long Place page halfway, click a field there while the keyboard is in the sidebar, then Tab: the page does not move."
Check: `scripts/test.sh swift -only-testing:ProvenenciaTests/WorkspaceRegionTests -only-testing:ProvenenciaTests/PVFieldFocusTests -only-testing:ProvenenciaTests/PVTableSelectionTests -only-testing:ProvenenciaTests/PVListTests` pass; `rg -n 'pvScrollsRowIntoView' macos/App/DesignSystem/Components/FocusRegion` prints nothing; scripts/lint.sh PASS.

## Cycle 2 — Round 2 — fix
Head `9e737fc9b`. Lint PASS; the four suites pass. F-9 done; an unmarked point suffixes its region with its own id, a marked point keeps the plain region. Read: Resolved (UX-3, MNT-7). Merged `origin/main` → `0ee32b5f1`.

## Cycle 2 — Result
Full gate PASS at `0ee32b5f1` (perf, go-test, go-verify, xcode-test, swift-warnings, localizable-built). Open: none. Follow-ups: none. To user at hand-off: UX-2 (Source type Delete as rank 1).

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
| C2-0 | implementer | sonnet | 213k |
| C2-1 | CON | opus | 157k |
| C2-1 | MNT | opus | 107k |
| C2-1 | UX | opus | 114k |
| C2-1 | SEC+PRF | opus | 59k |
| C2-2 | MNT | opus | 62k |
| C2-2 | UX | opus | 56k |
| C2-F2 | implementer | sonnet | 72k |
