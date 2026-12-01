# Ship log — S18-03 Quit, close-window and Sign out ask before discarding

**Plan:** [`S18-03-leaving-the-window-asks.md`](S18-03-leaving-the-window-asks.md) · **Branch:** `s18-03-leaving-the-window-asks` · **PR:** #1083
**State:** ready

## Round 0 — implement
Local head `6e7303820` (not pushed, no draft PR). Base `fe385b467` (past Planned `5a50138`; no Current state row false).
Gate (implementer's run): FAIL on swift-warnings only —
`macos/App/App/ProvenenciaApp.swift:9:14: warning: main actor-isolated default value in a nonisolated context; this is an error in the Swift 6 language mode`.
xcode-test and every other check PASS.

**Stopped on:** "`lazy var coordinators` on `ProvenenciaAppDelegate` produces a Swift concurrency warning or error." `WindowCoordinators` is `@MainActor`; the delegate is not, so even the `lazy` default runs in a nonisolated context. D-5's rationale ("`lazy` because a stored default runs in `NSObject`'s nonisolated `init`") does not hold. Implementer's suggestion: `@MainActor` on `ProvenenciaAppDelegate`. Taken to the user; the plan is amended with `plan-pr`, not around it.

Done before the stop: STEP-1 to STEP-4, STEP-5 docs sweep, version bump 0.63.6, T-1 to T-7 passing. Not done: push/draft PR, STEP-5 landed lines (`completed.md`, map row, plan Status, Landed note).
Deviations: `WorkspaceLeaveCheckTests` counts changed beyond the plan's two noted changes (`asksItselfFirstNewestFirst` half counts 1, 2, 3; `discardKeepEditingAndReset` `reset()` expects half 2). Two own warnings in `WindowCloseQuits` and its test fixed in `6e7303820` (`nonisolated` + `MainActor.assumeIsolated` on `responds(to:)`/`forwardingTarget(for:)`; refusing test delegate held strongly).

**Resumed (user, 2026-12-01):** D-5 amended in `59db1b8d3` — `ProvenenciaAppDelegate` is `@MainActor`, `lazy var` stays; stop condition narrowed; amendment noted in the review log. Round 0b: implementer applies the amendment and finishes round 0 (push, draft PR, STEP-5 landed lines).

## Round 0b — implement (after D-5 amendment)
Head `9b4c44a22` (draft #1083). `ec3c4fcdb` makes `ProvenenciaAppDelegate` `@MainActor`; `9b4c44a22` writes the STEP-5 landed lines. Gate PASS (orchestrator run against `fe385b467`, all 11 checks). Report: deviations are the D-5 amendment and `WindowCloseQuits`' isolation shape, both in the plan's Landed note.

## Round 1 — review
Reviewers: CON, MNT, UX. Skipped: SEC+PRF (no security or performance path, no added SQL or URL code; diff read — no stored count or list is trusted).

| ID | Lens | Severity | Title | Decision | Evidence / reason |
| --- | --- | --- | --- | --- | --- |
| UX-1 | UX | major | A held leave can raise its confirm on a hidden, minimized or background window; the app sits in `.terminateLater` showing nothing | Fix now → F-1 | verified: `ProvenenciaApp.swift` `.held` branch returns `.terminateLater` only; no `activate`/`unhide`/`deminiaturize`/`makeKeyAndOrderFront` anywhere in `macos/App`; Dock ▸ Quit, ⌘Q after ⌘M and system log out reach it. Plan has no Decision on it; US-2 ("a question I cannot see") settles it. Small, agreed, reversible |
| MNT-1 (+CON-3) | MNT | major | Previews hand Sign out a different leave check than the environment's; four `.environment` lines copied at six sites | Fix now → F-2 | verified: `OnboardingView.swift` 4 previews and `WorkspaceView.swift` preview build `SignOutCoordinator(leaveCheck: WorkspaceLeaveCheck())` beside a second check; same-pass cleanup (this PR edits every copy) |
| CON-1 | CON | minor | T-5 uses the real window list for "a sheet is up" | Fix now → F-3 | verified: `WorkspaceNavigationTests` `installAsksTheGuardAboutALeave` builds `WorkspaceNavigation()` with the default check |
| MNT-2 | MNT | minor | Three private copies of the sheet flag and the dirty-entry builder across leave-check tests | Fix now → F-3 | same-pass cleanup: this PR adds the copies |
| MNT-3 | MNT | minor | `WindowCloseQuits` copies `PVTextAreaTabRouter`'s forwarding in a different isolation shape, unexplained | Fix now → F-4 | doc line in a file this PR adds; extraction waits for a third wrapper (reviewer's own Fit) |

Nits (logged): `UX-2 · ProvenenciaApp.swift:25 · confirm says "Discard", not that the app then quits (D-9 rejected "Discard and quit")` · `MNT-4/CON-2 · WindowCloseQuitsTests.swift:9 · StubDelegate.answer never read` (rides F-3) · `MNT-5 · WindowCloseQuits.swift:25 · window.delegate === self check redundant` (rides F-4) · `MNT-6 · SignOutCoordinator.swift:27 · Platform type stores a Features/Workspace type`

### Fix plan 1
**F-1 — A held leave brings the window forward** (from UX-1)
Files: `macos/App/Features/Workspace/WorkspaceLeaveCheck.swift`, `macos/ProvenenciaTests/WorkspaceLeaveCheckTests.swift`.
Failing test first: `WorkspaceLeaveCheckTests` `aHeldLeaveBringsTheWindowForward` — `leave` on dirty work calls the injected `bringForward` once and returns `.held`; nothing unsaved (`.leaves`) and a sheet (`.refused`) do not call it; a navigation `hold` does not call it.
Do: add an `init` parameter `bringWindowForward: @escaping @MainActor () -> Void` beside `windowShowsSheet`, defaulting to `NSApp.unhide(nil)`, `NSApp.activate()`, then for each window in `NSApp.windows` that `canBecomeMain`: `deminiaturize(nil)` if miniaturized, `makeKeyAndOrderFront(nil)`. `leave` calls it on `.held` only, before returning. Quit, the window's close and Sign out all get it through `leave`. Add manual check line: Promote with a decision, ⌘M, then Dock ▸ Quit → the window returns with the confirm (plan §10 and PR body).
Check: the test passes; scripts/check-pr.sh PASS.

**F-2 — One `WindowCoordinators` injection** (from MNT-1, CON-3)
Files: `macos/App/App/WindowCoordinators.swift`, `macos/App/App/ProvenenciaApp.swift`, `macos/App/Features/Onboarding/OnboardingView.swift`, `macos/App/Features/Workspace/WorkspaceView.swift`.
Do: add `extension View { func environment(_ coordinators: WindowCoordinators) -> some View }` in `WindowCoordinators.swift` injecting `signOut`, `navigation`, `omnibarFocus`, `leaveCheck`. The Scene passes `appDelegate.coordinators`; each preview builds one `WindowCoordinators()` and passes it (the `WorkspaceView` preview passes its `.leaveCheck` to the view too). Delete every four-line block.
Check: `rg -n "SignOutCoordinator\(leaveCheck|\.environment\(WorkspaceLeaveCheck" macos/App` prints only `WindowCoordinators.swift`; scripts/check-pr.sh PASS.

**F-3 — One leave-check test fixture; T-5 deterministic** (from MNT-2, CON-1, nit MNT-4/CON-2)
Files: new `macos/ProvenenciaTests/LeaveCheckFixtures.swift`; `WorkspaceLeaveCheckTests.swift`, `SignOutCoordinatorTests.swift`, `AppLaunchTests.swift`, `WorkspaceNavigationTests.swift`, `WindowCloseQuitsTests.swift`. Skill: `add-swift-test`.
Do: one `SheetShown` flag class, one builder `WorkspaceLeaveCheck.testing(sheet:bringForward:)` (or a free func) that injects it and a no-op `bringWindowForward`, and one dirty-entry helper (move `Draft` there). Move the three suites onto it; T-5 (`installAsksTheGuardAboutALeave`) builds `WorkspaceNavigation(leaveCheck:)` with it. Every test-built check must inject `bringWindowForward` so no test raises a window. Drop `StubDelegate.answer` and its doc words.
Check: `rg -n "windowShowsSheet:" macos/ProvenenciaTests` prints only `LeaveCheckFixtures.swift`; `rg -n "class (Sheet|SheetFlag)\b" macos/ProvenenciaTests` prints nothing; scripts/check-pr.sh PASS.

**F-4 — Say why `WindowCloseQuits`' isolation differs** (from MNT-3, nit MNT-5)
Files: `macos/App/Platform/WindowCloseQuits.swift`.
Do: one doc paragraph: the class is `@MainActor` so `quit` and `wrapped` are isolated; the `NSObject` overrides are `nonisolated` and `assumeIsolated` because AppKit calls them on the main thread; `PVTextAreaTabRouter` is the older non-isolated shape. Drop the redundant `window.delegate === self` guard.
Check: scripts/check-pr.sh PASS.

## Round 1 — fix
Head `0f8c05eca`. Gate PASS (orchestrator run). F-1 `7d45aef04` (failed first: `aHeldLeaveBringsTheWindowForward`), F-2 `868be13bc`, F-3 `dfd4734a4`, F-4 `0f8c05eca`. Deviations: F-1 adds plan §10 manual check 8 (old 8 → 9) and a Landed-note sentence; default is static `WorkspaceLeaveCheck.raiseWindows`; fixture names `SheetShown`, `WorkspaceLeaveCheck.testing(sheet:bringForward:)`; `WorkspaceNavigationTests.fallbackDoesNotAsk`'s inline entry left (calls `hold` only).
Minors read by the orchestrator: CON-1 **Resolved** (T-5 builds `WorkspaceNavigation(leaveCheck: .testing())`); MNT-2 **Resolved** (`windowShowsSheet:` only in `LeaveCheckFixtures.swift`); MNT-3 **Resolved** (isolation paragraph in `WindowCloseQuits`' doc). Nits MNT-4/CON-2 and MNT-5 done.

## Round 2 — review
Reviewers: MNT (MNT-1), UX (UX-1). Scope `9b4c44a22...0f8c05eca`. CON not sent back (minor only).
MNT-1 **Resolved**; UX-1 **Resolved** (UX notes `NSApp.activate()` can be declined on macOS 14; manual check 8 confirms). No new findings.

## Result
`origin/main` merged at `6d4065b4b` (docs only: S18-06 plan). Gate PASS · CI see PR · open: none · follow-ups: none · to user: —

## Cost
Plan: 4,110 words (check-plan-docs info line).

| Round | Agent | Model | Tokens |
| --- | --- | --- | --- |
| 0 | implementer | sonnet | 175k |
| 0b | implementer | sonnet | 81k |
| 1 | CON | opus | 86k |
| 1 | MNT | opus | 73k |
| 1 | UX | opus | 57k |
| 1 | implementer (fix) | sonnet | 107k |
| 2 | MNT | opus | 48k |
| 2 | UX | opus | 40k |
| | **Total** | | **667k** |
