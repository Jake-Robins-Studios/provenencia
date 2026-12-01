# S18-03 — Quit, close-window and Sign out ask before discarding

**Status:** Landed in [#1083](https://github.com/Jake-Robins-Studios/provenencia/pull/1083) (2026-12-01)
**Spike / slice:** Spike 18 · Batch 1 — Unsaved work
**Map row:** [`../deployment-plan.md`](../deployment-plan.md#pr-map)
**Brief:** — (no chrome change: Quit, the window's close and Sign out raise the window's existing "Discard changes?" or the composer's own confirm; the map's Design track marks the leave confirm copy only)
**Board:** —
**Depends on:** S18-01 (landed [#1075](https://github.com/Jake-Robins-Studios/provenencia/pull/1075))
**Blocks:** S18-14
**Branch:** `s18-03-leaving-the-window-asks`
**Version bump:** patch — Quit, close and Sign out stop dropping unsaved work, a bugfix ([`docs/versioning.md`](../../../versioning.md))
**Skills to load:** [`add-workspace-location`](../../../../.agents/skills/add-workspace-location/SKILL.md), [`add-swift-test`](../../../../.agents/skills/add-swift-test/SKILL.md)
**Rules that bind:** `.cursor/rules/swift-tests.mdc`
**Context:** [unsaved-work.md §1–2](../unsaved-work.md#2-one-leave-check); working rules (Batch 1): "One list of unsaved work for the window", "Every way of leaving asks one check, which holds one step", "The composer and the metadata board are bridged, not changed", "A leave that is not a navigation is refused while a sheet is open"; spike-wide "The Citation composer is frozen"; S18-01's [Landed note](S18-01-unsaved-work-list.md)
**Planned:** 2026-12-01 against `main` @ `5a50138`
**Review:** [`S18-03-leaving-the-window-asks.review.md`](S18-03-leaving-the-window-asks.review.md) — Ready, 1 round
**Landed:** `ProvenenciaAppDelegate` is `@MainActor` (D-5 amended): without it the `lazy var coordinators` default warned. The window's close wrapper forwards the window's other delegate messages to the delegate it replaced, written so it raises no main actor warning. A held leave brings the window forward (`WorkspaceLeaveCheck.leave` calls its `bringWindowForward`), so a Quit from the Dock with the window hidden or minimized shows its confirm.

### Implementer — read this first

1. **This file is the whole task.** Read it top to bottom before you change code. Then read every file under **Current state** and load every skill under **Skills to load**.
2. **Check the base.** Compare `main` with the **Planned** commit. If a file under **Current state** has changed so a row is no longer true, stop and report which rows.
3. **Decisions are made.** Do not reopen a **Decision** or a **Scope** line, and do not swap in a design you like better. If one cannot work, stop: say which ID it is, what you found (path, line, output), and what you would need. Do not improvise around it.
4. **Do only In.** Out stays out, even when it is one line away. Do not refactor, rename, or tidy code the plan does not name.
5. **Work the Steps in order.** Run each step's check before you start the next. A failing check is fixed in that step.
6. **Hit a Stop condition → stop.** Report it. Do not work around it.
7. **Done is the Definition of done.** Report each box with its evidence: the command and its result, the test name, or the manual check you ran.
8. **Docs-only lines in the DoD are part of the PR.** Do not skip them.

---

## 1. Objective

⌘Q, the window's close (the red button, ⌘W, Window ▸ Close) and Sign out ask the window's leave check before anything is lost, as navigation has since S18-01. With unsaved work the researcher sees the same "Discard changes?" (or the composer's own question); Discard leaves, Keep editing stays. With nothing unsaved each leaves at once.

**Why now.** Audit H6: `ProvenenciaAppDelegate` has no `applicationShouldTerminate`, nothing catches the window's close, and Sign out runs at once, so a dirty Promote, Source type draft or Citation draft is dropped silently. S18-01 built the check these three now ask.

**What stays.** Navigation asks as S18-01 left it. The confirm and its copy are unchanged. A save in flight is still let through (S18-04). Closing the window still quits the app.

## 2. User stories

**US-1.** As a researcher with unsaved work, when I press ⌘Q, close the window or choose Sign out, I am asked first, so that I do not lose work by accident.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-1.1 | Promote with 1 decided row; ⌘Q | "Discard changes?" / "This discards 1 Promote decision." The app stays open |
| AC-1.2 | That confirm; Keep editing | The app stays open on Promote with the decision; a later ⌘Q asks again |
| AC-1.3 | That confirm; Discard | The app quits |
| AC-1.4 | Source type page with an edited description; the red close button, then ⌘W | Each raises the same confirm naming "the changes to this Source type"; Keep editing keeps the window; Discard quits |
| AC-1.5 | Promote with 1 decided row; Provenencia ▸ Sign Out | The confirm; Keep editing stays signed in on Promote; Discard signs out to choose-file |
| AC-1.6 | Composer with a dirty citation field; ⌘Q, then Sign Out | The composer's own "Leave with unsaved work?"; Keep editing stays; Discard quits (⌘Q) or signs out |
| AC-1.7 | Nothing unsaved (or the onboarding screens); ⌘Q, ⌘W, Sign Out | Each leaves at once, as today |

**US-2.** As a researcher with a sheet open, ⌘Q and Sign out do not leave me behind a question I cannot see.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-2.1 | Any sheet open (the Add Source sheet, or the leave confirm itself); ⌘Q, or Sign Out | A system beep; nothing else happens; the sheet stays as it was |
| AC-2.2 | A Quit held by the confirm; another leave is asked (⌘[ from the Go menu) | The Quit is answered "do not quit" before the new leave is asked |

## 3. Scope

| In | Covered by |
| --- | --- |
| `PendingNavigation.leaveWorkspace`, the check's `leave(step:onKeepEditing:)` with its sheet refusal, and one way a held leave ends without its step | STEP-1, D-1, D-2, D-3, D-4, AC-2.1, AC-2.2 |
| `WindowCoordinators`: one holder of the four app-wide objects, owned by the app delegate, read by the Scene | STEP-2, D-5 |
| Quit asks through `applicationShouldTerminate` | STEP-3, D-6, AC-1.1, AC-1.2, AC-1.3 |
| The window's close asks as Quit | STEP-4, D-7, AC-1.4 |
| Sign out asks, in `SignOutCoordinator.signOut()` | STEP-2, D-8, AC-1.5 |
| The composer is asked about all three, unchanged | STEP-1, AC-1.6 |
| Docs that say who owns the check and which leaves ask | STEP-5 |

| Out | Home |
| --- | --- |
| Holding a leave while a save is in flight; Quit waiting for it | S18-04 |
| A dirty sheet asking itself on ⌘Q; navigation (⌘[, ⌘], the history menu) while a sheet is open | S18-05 |
| A Source page inline edit asking (Bar 2's "Source page edit") | S18-02, which adds those entries |
| The onboarding footer's Sign out going through the coordinator; Sign out's identity confirm; Close project | S18-14 |
| Any file under `macos/App/Features/CitationComposer` | not planned (working rule "The Citation composer is frozen") |

## 4. Current state

| Area | Where | Today |
| --- | --- | --- |
| App delegate | `macos/App/App/ProvenenciaApp.swift` `ProvenenciaAppDelegate` | `applicationWillFinishLaunching`, `applicationShouldTerminateAfterLastWindowClosed` → true; no `applicationShouldTerminate`, so ⌘Q never asks |
| Scene | same file, `ProvenenciaApp`: `@State` `signOutCoordinator`, `navigationCoordinator`, `omnibarFocusCoordinator`, `leaveCheck`; `.environment(…)` each; `.commands` | Four owners the delegate cannot reach |
| Sign out | `macos/App/Platform/SignOutCoordinator.swift` `signOut()` runs `action`; `WorkspaceView.swift` `.onAppear` publishes `action` (a `Task` calling `model.signOut()`) | Signs out at once |
| Window bridge | `macos/App/Platform/TrafficLights.swift` `TrafficLightAligner` | Aligns the stoplights; its doc says the app has no app delegate (stale). Nothing catches `windowShouldClose` |
| Check | `macos/App/Features/Workspace/WorkspaceLeaveCheck.swift` `hold(_:step:onKeepEditing:)`, `keepEditing(showing:)`, `reset()` | A hold over a held leave, and `reset()`, drop the old step and its half unrun: a held Quit so dropped is never answered |
| Pending leave | `macos/App/Features/Workspace/WorkspaceNavigation.swift` `PendingNavigation`; `WorkspaceNavigation.leaveCheck` doc ("The Scene owns it") | Four navigation cases; the composer's bridge asks only while `leaveCheck.held` is set |
| Navigation hold | same file, private `hold(_:onKeepEditing:)` | Builds the step with an exhaustive switch over `PendingNavigation` |
| Composer bridge | same file, `WorkspaceLeaveGuardInstall`; `CitationComposerModel.shouldHoldNavigation(_:)` | Ignores which leave is pending; replies through `resumeHeldNavigation()` / `cancelHeldNavigation()` |
| Delegate wrapper | `macos/App/DesignSystem/Components/TextArea/PVTextArea.swift` `PVTextAreaTabRouter`, `scheduleTabRouterRecheck()` | The shape for the window's router |
| Tests | `WorkspaceLeaveCheckTests.swift` `discardKeepEditingAndReset` (asserts `reset()` leaves the half unrun), `asksItselfFirstNewestFirst`; `AppLaunchTests.swift`; `WorkspaceNavigationTests.swift` `WorkspaceLeaveGuardInstallTests`, `HoldGuard` | No test of Quit, close or Sign out |

**Precedent.** `PVTextAreaTabRouter` ([`c7fa5e8`](https://github.com/Jake-Robins-Studios/provenencia/commit/c7fa5e8)): a weak `wrapped` delegate, `responds(to:)` / `forwardingTarget(for:)` forwarding, an idempotent `attach(to:)` and one recheck on a later turn. Copy it for `WindowCloseQuits`; `TrafficLightAligner` is the `NSViewRepresentable` shape that hosts it.

## 5. Decisions

| ID | Decision | Why | Rejected |
| --- | --- | --- | --- |
| D-1 | `PendingNavigation` gains `.leaveWorkspace`: Quit, the window's close, Sign out, later Close project. | The map's one new case; the composer's bridge asks while `held` is set and ignores which. | A case per exit — nothing reads them |
| D-2 | `leave(step:onKeepEditing:)` asks about `.leaveWorkspace`: `.refused` when `windowShowsSheet()` (beep, nothing held), `.held` when `hold` holds, else `.leaves`, and the caller runs the step. | Working rule "A leave that is not a navigation is refused while a sheet is open" (user, 2026-12-01). | Holding behind the sheet — an unanswerable Quit |
| D-3 | Keep editing is the one way a held leave ends without its step: `hold` starts with `if isHolding { keepEditing(showing: false) }`, and `reset()` is `keepEditing(showing: false)`. A replaced `go(to:onKeepEditing:)` now runs its half. | A held Quit must be answered; one path for the rules S18-04 adds to cancelling. | Copies of the half's three lines |
| D-4 | Each `WorkspaceNavigation` move passes its own `perform…` step to `leaveCheck.hold`; the private `hold(_:onKeepEditing:)` goes. | Its switch has no step for `.leaveWorkspace`. | A trapping branch |
| D-5 | `WindowCoordinators` holds the four app-wide objects; `ProvenenciaAppDelegate`, marked `@MainActor`, owns one as `lazy var coordinators`; `ProvenenciaApp` reads and injects each from it and keeps no `@State` of its own. | One owner both AppKit's Quit and the Scene reach (user, 2026-12-01); the set ideas item 4 moves per-window. `@MainActor` on the delegate because `WindowCoordinators` is main-actor isolated and AppKit calls the delegate on the main thread; without it even the `lazy` default warns (round 0, 2026-12-01). `lazy` so the default does not run in `NSObject`'s `init`. | The check alone on the delegate — two owners; a hand-off in `onAppear` — late binding |
| D-6 | `applicationShouldTerminate` maps `.leaves` → `.terminateNow`, `.held` → `.terminateLater`, `.refused` → `.terminateCancel`; the step replies true, the half false, through `replyToTerminate`. | Map: Quit answers `.terminateLater` and replies through the gate's half. | — |
| D-7 | The window's close asks as Quit: `WindowCloseQuits` answers `windowShouldClose` false and calls `quit`; a wrapped delegate answering false wins and nothing is asked. A private representable owns it, attaches on `viewDidMoveToWindow` and once more on the next main-actor turn. | Closing the one window quits already; the button, ⌘W and Window ▸ Close all reach `windowShouldClose`. | A close step — the quit after it asks again; retargeting the button — misses ⌘W; folding into `TrafficLightAligner` — one job per window representable, as `WindowDragRegion` |
| D-8 | `SignOutCoordinator.signOut()` asks `leaveCheck.leave(step: action)` and runs `action` on `.leaves`; `WorkspaceView` keeps publishing the bare step. | One place the menu (and S18-14's footer and Close project) asks, as the delegate does for Quit. | The ask inside `WorkspaceView`'s closure — the footer never reaches it |
| D-9 | No new copy. | Map: the leave confirm is copy only. | "Discard and quit" |

**Rules this plan bends.** Working rule "(Batch 1) One list of unsaved work for the window" said the list is held at the Scene as `@State` beside the coordinators → the app delegate must answer Quit and cannot reach a Scene `@State` → user, 2026-12-01: one `WindowCoordinators` owned by the delegate, read by the Scene; the map's rule is reworded with this plan → STEP-5 updates `unsaved-work.md` §1, `macos-client-patterns.md` and the code comments.

## 6. Design

### Codebase fit

| New *(this PR adds)* | Kind | Closest existing | Why not reuse or extend it |
| --- | --- | --- | --- |
| `PendingNavigation.leaveWorkspace` *(new)* | case | the four navigation cases | Extends the enum the bridge reads |
| `WorkspaceLeaveCheck.Outcome` *(new)* `{ leaves, held, refused }`; `leave(step: @escaping @MainActor () -> Void, onKeepEditing: (@MainActor () -> Void)? = nil) -> Outcome` *(new)*; `init(work: PVUnsavedWork = PVUnsavedWork(), windowShowsSheet: @escaping @MainActor () -> Bool = { NSApp.windows.contains { $0.attachedSheet != nil } })` | type / func | `hold(_:step:onKeepEditing:) -> Bool` | `hold` stays for navigation; `leave` adds the refusal and the case |
| `WindowCoordinators` *(new)* `macos/App/App/WindowCoordinators.swift`: `@MainActor final class`, `let leaveCheck`, `let signOut: SignOutCoordinator`, `let navigation: NavigationCoordinator`, `let omnibarFocus: OmnibarFocusCoordinator`; `init(leaveCheck: WorkspaceLeaveCheck = WorkspaceLeaveCheck())` | type | `ProvenenciaApp`'s four `@State` | One owner (D-5) |
| `SignOutCoordinator.init(leaveCheck:)`, `leaveCheck` *(new)* | init / property | `SignOutCoordinator()` | `signOut()` asks (D-8) |
| `ProvenenciaAppDelegate` becomes `@MainActor`; `ProvenenciaAppDelegate.coordinators` (`lazy var`), `replyToTerminate: @MainActor (Bool) -> Void = { NSApp.reply(toApplicationShouldTerminate: $0) }`, `applicationShouldTerminate(_:)` *(new)* | property / func | — | AppKit's Quit entry point |
| `WindowCloseQuits` *(new)* `macos/App/Platform/WindowCloseQuits.swift`: `@MainActor final class: NSObject, NSWindowDelegate`, `init(quit: @escaping @MainActor () -> Void = { Task { @MainActor in NSApp.terminate(nil) } })`, `attach(to: NSWindow)`, `windowShouldClose(_:)`, `responds(to:)`, `forwardingTarget(for:)`; a private representable; `View.pvWindowCloseQuits()` *(new)* | type / modifier | `PVTextAreaTabRouter`; `TrafficLightAligner` | Same shapes for `NSWindowDelegate`; a text view router cannot wrap a window |
| `WindowCloseQuitsTests`, `SignOutCoordinatorTests` *(new)* | tests | `TrafficLightsTests`, `AppLaunchTests` | New types |

**Builds on.** S18-01's check, its gate half and the composer bridge; the `PVTextAreaTabRouter` and `TrafficLightAligner` shapes.
**Deletes.** `ProvenenciaApp`'s four `@State` properties; `WorkspaceNavigation`'s private `hold(_:onKeepEditing:)`; the stale "no app delegate" sentence in `TrafficLightAligner`'s doc.
**Next adds.** S18-14 sends the onboarding footer through `SignOutCoordinator.signOut()`, adds its identity confirm into Sign out's step, and adds Close project as a fifth app-wide object or a step through `leaveCheck.leave`. S18-04 makes `.saving` hold in `hold`, which Quit then waits on. S18-05 keeps `windowShowsSheet` as the one "a sheet is up" fact when sheets join the list.

### Reach

| New path or state | Destination | Checked |
| --- | --- | --- |
| Quit, close or Sign out with no workspace mounted | `leave` over an empty list | `.leaves` (T-1) |
| The composer asked about `.leaveWorkspace` | `CitationComposerModel.shouldHoldNavigation(_:)` | Ignores `pending`; replies forward as for a move (T-5) |
| A held Quit replaced by another leave, or the workspace unmounted | `keepEditing(showing: false)` | Replies false (T-2, T-3) |
| A Quit held while AppKit waits in `.terminateLater` | `WorkspaceView`'s confirm | Manual check 1; Stop condition |

### Scale

None — the list holds the entries of the page on screen; no catalog read or write changes.

### Edges

- **Assumptions.** AppKit sends the close button, ⌘W and Window ▸ Close through `windowShouldClose` (manual check 3). `reply(toApplicationShouldTerminate:)` runs once per `.terminateLater` (T-3). SwiftUI may set the window's delegate after the router first attaches; it attaches once more (T-4, manual check 3).
- **Neighbors.** Nothing unsaved → `.leaves`; a `.saving` entry alone → `.leaves`, until S18-04 (T-1). A sheet open with nothing unsaved → refused (user's call). A system log out or restart asks too, as any Mac app with unsaved work does, and a sheet open cancels it.
- **Removed inputs.** An entry unmounted while a Quit is held is skipped by the live walk; a workspace unmounted while it is held answers it false (T-2).
- **Real data.** None — no table or seed.
- **Untrusted size.** None — entries come from mounted views.

### Schema

None — no catalog change.

### Go core

None — Swift only.

### FFI

None —

### macOS

```swift
// WorkspaceLeaveCheck
func leave(step:, onKeepEditing:) -> Outcome {
    if windowShowsSheet() { NSSound.beep(); return .refused }
    return hold(.leaveWorkspace, step: step, onKeepEditing: onKeepEditing) ? .held : .leaves
}

// ProvenenciaAppDelegate
func applicationShouldTerminate(_ sender: NSApplication) -> NSApplication.TerminateReply {
    switch coordinators.leaveCheck.leave(
        step: { [weak self] in self?.replyToTerminate(true) },
        onKeepEditing: { [weak self] in self?.replyToTerminate(false) }) {
    case .leaves: .terminateNow
    case .held: .terminateLater
    case .refused: .terminateCancel
    }
}

// WindowCloseQuits
func windowShouldClose(_ sender: NSWindow) -> Bool {
    if wrapped?.windowShouldClose?(sender) == false { return false }
    quit()
    return false
}
```

`ProvenenciaApp` injects `appDelegate.coordinators.signOut`, `.navigation`, `.omnibarFocus` and `.leaveCheck` as it injects its `@State` values today, its commands read the same objects, and `.pvWindowCloseQuits()` sits beside `.pvAlignsTrafficLights()`. The router is a stored `let` of the representable's `NSView`, which lives as long as the window's content.

| Building block | Component | Home | Notes |
| --- | --- | --- | --- |
| Leave confirm | `workspaceLeaveConfirm` | `WorkspaceView` | Unchanged |
| Composer confirm | unchanged | `CitationComposerView` | Unchanged |

States: refused → `NSSound.beep()`. Accessibility: the open sheet keeps focus; the beep is the system's refusal (flashed when "Flash the screen when an alert sound occurs" is on).

### Strings

None — no new copy (D-9). Old scope copy: none.

## 7. Steps

**STEP-1 — The check asks about a leave that is not a navigation**
Files: `WorkspaceLeaveCheck.swift`, `WorkspaceNavigation.swift`, `WorkspaceLeaveCheckTests.swift`, `WorkspaceNavigationTests.swift`. Skills: `add-workspace-location`, `add-swift-test`.
Do: D-1, D-2, D-3, D-4. Rewrite the doc comments on `PendingNavigation`, `WorkspaceLeaveCheck`, `hold`, `reset()` and `WorkspaceNavigation.leaveCheck`.
Check: `xcodebuild test -project macos/Provenencia.xcodeproj -scheme Provenencia -destination 'platform=macOS' -only-testing:ProvenenciaTests/WorkspaceLeaveCheckTests -only-testing:ProvenenciaTests/WorkspaceNavigationTests -only-testing:ProvenenciaTests/WorkspaceLeaveGuardInstallTests` passes, T-1, T-2, T-5 and T-6 included.

**STEP-2 — One owner for the app-wide objects; Sign out asks**
Files: `macos/App/App/WindowCoordinators.swift` *(new)*, `ProvenenciaApp.swift`, `SignOutCoordinator.swift`, `WorkspaceView.swift` and `OnboardingView.swift` (previews only), `macos/ProvenenciaTests/SignOutCoordinatorTests.swift` *(new)*. Skill: `add-swift-test`.
Do: D-5, D-8. Every `SignOutCoordinator()` in previews becomes `SignOutCoordinator(leaveCheck: WorkspaceLeaveCheck())`. Rewrite the Scene's comment on who owns what, and `SignOutCoordinator`'s doc.
Check: T-7 passes; the app builds with no Swift warning.

**STEP-3 — Quit asks**
Files: `ProvenenciaApp.swift`, `AppLaunchTests.swift`. Skill: `add-swift-test`.
Do: D-6.
Check: T-3 and the existing `AppLaunchTests` pass.

**STEP-4 — The window's close asks as Quit**
Files: `macos/App/Platform/WindowCloseQuits.swift` *(new)*, `ProvenenciaApp.swift`, `TrafficLights.swift` (doc sentence only), `macos/ProvenenciaTests/WindowCloseQuitsTests.swift` *(new)*. Skill: `add-swift-test`.
Do: D-7.
Check: T-4 and `TrafficLightsTests` pass.

**STEP-5 — Docs**
Files: `docs/deployment-plan/spike-18/unsaved-work.md` §1 (where the list is held) and §2 (the window's close asks as Quit; the refusal); `docs/macos-client-patterns.md` ("Unsaved work and row commits": `WindowCoordinators` owns the check; Quit, the window's close and Sign out ask through `leave(step:onKeepEditing:)`, refused while a sheet is open; a replaced or reset leave ends as Keep editing); `.agents/skills/add-workspace-location/SKILL.md` (the unsaved-work bullet: the three leaves); `macos/App/DesignSystem/README.md` (sheet dismissal paragraph: "before the navigation that follows" → "before the leave that follows"); `docs/ideas/multiple-windows-and-sync.md` item 4 (the four objects are held in `WindowCoordinators`); `completed.md`; `deployment-plan.md` (map row); this plan (status).
Do: per the Definition of done.
Check: `python3 scripts/check-guidance-names.py` and `python3 scripts/check-plan-docs.py docs/deployment-plan/spike-18/prs/S18-03-leaving-the-window-asks.md` pass.

Commits: one per behavior. The subject is one full imperative sentence that says what changed for the researcher, ending in a period, like the rest of `git log` ("Restore list scroll after the sort is applied."). No WIP commits.

## 8. Tests

Each check below is built with `windowShowsSheet: { sheet }`, a local the test sets.

| ID | Layer | File · test | Case: input → expected | Covers |
| --- | --- | --- | --- | --- |
| T-1 | Swift | `WorkspaceLeaveCheckTests.swift` `leaveRunsHoldsOrRefuses` *(new)* | No entries → `.leaves`, step not run by the check, not holding. A `.saving` entry → `.leaves`. A dirty entry → `.held`, `held == .leaveWorkspace`, labels ["a draft"]; `discard()` → step once. Sheet shown, a dirty and an asks-itself entry → `.refused`, not holding, the asks-itself entry asked 0 times, step and half 0. Sheet shown, no entries → `.refused` | D-1, D-2, AC-1.7, AC-2.1 |
| T-2 | Swift | same, `aReplacedLeaveEndsAsKeepEditing` *(new)*; `discardKeepEditingAndReset` (its `reset()` line now expects the half run once more); `asksItselfFirstNewestFirst` (adds: the replaced leave's half ran) | `hold` A (dirty entry, half a); `hold` B → a once, A's step never, B held; `discard()` → B's step once. Held, `reset()` → half once, step never | D-3, AC-2.2 |
| T-3 | Swift | `AppLaunchTests.swift` `quitWithNothingUnsavedTerminatesNow`, `quitAsksAndRepliesOnce`, `quitWithASheetOpenIsCancelled`, `aLeaveOverAHeldQuitRepliesNo` *(new)* | `delegate.coordinators` set to `WindowCoordinators(leaveCheck:)` with the injected sheet flag; `replyToTerminate` records. Empty → `.terminateNow`, no reply. Dirty → `.terminateLater`; `discard()` → [true]. Again; `keepEditing(showing: true)` → [false]. Sheet → `.terminateCancel`, no reply. Held Quit, then `hold(.back, …)` → [false] | D-5, D-6, AC-1.1, AC-1.2, AC-1.3 |
| T-4 | Swift | `WindowCloseQuitsTests.swift` `closeAsksToQuit`, `aWrappedRefusalWins`, `attachIsIdempotent` *(new)*, `.hostedWindows` | `testWindow(size:styleMask: [.titled, .closable])`; a stub `NSObject, NSWindowDelegate` that implements `windowDidResize(_:)` is its delegate. Attach; `router.windowShouldClose(window)` → false, quit once; `window.delegate === router`; `router.responds(to: #selector(NSWindowDelegate.windowDidResize(_:)))` true. Stub's `windowShouldClose` false → quit 0. Attach twice → `window.delegate === router`, and the stub still receives `windowDidResize` through forwarding | D-7, AC-1.4 |
| T-5 | Swift | `WorkspaceNavigationTests.swift` `WorkspaceLeaveGuardInstallTests.installAsksTheGuardAboutALeave` *(new)* | Hosted `HoldGuard`; `navigation.leaveCheck.leave(step:onKeepEditing:)` → `.held`, `guard.asked == [.leaveWorkspace]`; `resumeHeldNavigation()` → step once. Again; `cancelHeldNavigation()` → half once | D-1, AC-1.6 |
| T-6 | Swift | `WorkspaceNavigationTests.swift` `leaveCheckHoldsAndResumes`, `leaveCheckCancelKeepsPlace`, `leaveCheckDoesNotHoldIdenticalLocation`, `fallbackDoesNotAsk` (unchanged) | Pass after D-4 | D-4 |
| T-7 | Swift | `SignOutCoordinatorTests.swift` `signOutAsksFirst` *(new)* | `action` counts. Nothing unsaved → `signOut()` runs it once. A dirty entry → not run, check held; `discard()` → once more. Keep editing → not run. Sheet shown → not run, not held | D-8, AC-1.5 |

Must stay green: everything `scripts/check-pr.sh` runs. Most likely to break: `WorkspaceLeaveCheckTests`, `WorkspaceNavigationTests`, `CitationComposerModelTests`, `SourceTypePageModelTests` (a replaced copy move now toasts).

## 9. Definition of done

```
- [ ] Every AC in §2 is true: test name or manual check line for each
- [ ] Every T-# in §8 exists and passes
- [ ] scripts/check-pr.sh prints check-pr: PASS (gofmt, go vet, go test, Xcode tests with no Swift warning, catalog and plan-doc checks)
- [ ] No Out line was implemented; no code outside §4 / §6 was refactored; git diff --stat shows no file under macos/App/Features/CitationComposer
- [ ] New user-facing copy is in L10n + Localizable.xcstrings; no stale strings left — none added
- [ ] Sweep: "held at the Scene" and `ProvenenciaApp.leaveCheck` `rg`'d across `.agents/`, `.cursor/rules/`, `docs/*.md` and `macos/App` with no hit left; `scripts/check-guidance-names.py` passes (check-pr runs it)
- [ ] Every row of **Rules this plan bends** has the user's answer, and its rule is updated: unsaved-work.md §1 and macos-client-patterns.md (the map's rule is reworded already)
- [ ] UI matches the brief inventory; no new kit primitive unless the brief marks it New — not gated; no kit change
- [ ] Version bump as the header says (VERSION, core/version.go, MARKETING_VERSION together): the next patch over main
- [ ] This plan: Status → Landed in #N (date); a Landed note lists every difference from the plan
- [ ] deployment-plan.md: map row status; completed.md: one short paragraph of what shipped
- [ ] Brief moved to design/archive/ and design/README.md updated (if gated) — not gated
- [ ] Domain doc updated if a rule in docs/*.md changed: macos-client-patterns.md (STEP-5)
- [ ] PR description: what shipped, AC evidence, deviations, manual check
```

## 10. Manual check

Run from Xcode on a project with an Evidence graph that has a Promote proposal.

1. Promote: decide one row. ⌘Q: the confirm names "1 Promote decision". Keep editing: the app stays, the decision kept. ⌘Q again, Discard: the app quits. (AC-1.1, AC-1.2, AC-1.3)
2. Relaunch. Promote: decide a row; Provenencia ▸ Sign Out: the confirm; Keep editing stays; again, Discard: choose-file. (AC-1.5)
3. Open the project; Source types: edit a type's description. Resize the window, click the sidebar, then click the red close button: the confirm naming "the changes to this Source type"; Keep editing. ⌘W: the confirm; Keep editing. Window ▸ Close: the same; Discard: the app quits. (AC-1.4)
4. Composer: type in a citation field. ⌘Q: the composer's own question; Keep editing stays. Sign Out: the same question; Discard signs out. (AC-1.6)
5. With nothing unsaved: ⌘W quits at once. Relaunch: Sign Out leaves at once; on choose-file, ⌘Q quits at once. (AC-1.7)
6. Source page: open Add Source. ⌘Q: a beep, the sheet stays. Sign Out: a beep. Promote with a decision: ⌘Q, then ⌘Q again while the confirm is up: a beep, the confirm stays; Discard: the app quits. (AC-2.1)
7. Promote with a decision: ⌘Q; with the confirm up, Go ▸ Back (⌘[). Record in the ship log whether the menu item ran; if it ran, ⌘Q afterwards asks again, which shows the first Quit was answered. (AC-2.2, with T-3)
8. Promote with a decision, then ⌘M; Dock ▸ Quit: the window returns with the confirm. (US-2)
9. Once S18-02 has landed: a Source page description edit, then ⌘Q asks (Bar 2).

## 11. Risks and stop conditions

| Risk | Mitigation |
| --- | --- |
| SwiftUI does not draw or answer the confirm while AppKit waits in `.terminateLater` | Manual check 1; Stop condition |
| SwiftUI replaces the window's delegate after the router's second attach | T-4; manual check 3 resizes and refocuses first |

**Stop and report if:**

- Manual check 1 shows no confirm, or an answer leaves the app neither quit nor able to quit later.
- After manual check 3's resize and refocus, ⌘W or the close button closes the window without asking.
- `lazy var coordinators` on the `@MainActor` `ProvenenciaAppDelegate` still produces a Swift concurrency warning or error.
- A file under `macos/App/Features/CitationComposer` would have to change.
- Manual check 5 beeps (a window reports an `attachedSheet` with no sheet open).

## 12. Open questions

None.

## 13. PR

**Title:** S18-03 — Quit, close-window and Sign out ask before discarding
**Body:** objective in one sentence; what shipped against each US; AC evidence; deviations from the plan; manual check; `Plan: docs/deployment-plan/spike-18/prs/S18-03-leaving-the-window-asks.md`.
