# S18-03 — Quit, close-window and Sign out ask before discarding

**Status:** Draft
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
**Context:** [unsaved-work.md §2](../unsaved-work.md#2-one-leave-check); working rules (Batch 1): "Every way of leaving asks one check, which holds one step", "The composer and the metadata board are bridged, not changed", "A leave that is not a navigation is refused while a sheet is open"; spike-wide "The Citation composer is frozen"; S18-01's [Landed note](S18-01-unsaved-work-list.md)
**Planned:** 2026-12-01 against `main` @ `5a50138`
**Review:** — (not reviewed yet)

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
| AC-2.2 | The Quit confirm up; ⌘[ from the Go menu | The Quit is answered "do not quit"; the confirm asks again for the move (S18-01's replace rule) |

## 3. Scope

| In | Covered by |
| --- | --- |
| `PendingNavigation.leaveWorkspace`, the check's `leave(step:onKeepEditing:)` with its sheet refusal, and the rule that a replaced or reset leave runs its Keep editing half | STEP-1, D-1, D-2, D-3, D-4, AC-2.1, AC-2.2 |
| Quit: the app delegate owns the check and answers `applicationShouldTerminate` through it | STEP-2, D-5, D-6, AC-1.1, AC-1.2, AC-1.3 |
| The window's close asks as Quit, through the hosting-window bridge | STEP-3, D-7, D-8, AC-1.4 |
| Sign out asks the check | STEP-4, D-9, AC-1.5 |
| The composer is asked about all three, unchanged | STEP-1, STEP-4, AC-1.6 |
| Docs that describe which leaves ask | STEP-5 |

| Out | Home |
| --- | --- |
| Holding a leave while a save is in flight; Quit waiting for it | S18-04 |
| A dirty sheet asking itself on ⌘Q; navigation (⌘[, ⌘], the history menu) while a sheet is open | S18-05 (scope line added with this plan, user 2026-12-01) |
| A Source page inline edit asking (Bar 2's "Source page edit") | S18-02, which adds those entries; nothing here |
| Sign out's confirm about the identity; Close project | S18-14 |
| Any file under `macos/App/Features/CitationComposer` | not planned (working rule "The Citation composer is frozen") |

## 4. Current state

| Area | Where | Today |
| --- | --- | --- |
| App delegate | `macos/App/App/ProvenenciaApp.swift` `ProvenenciaAppDelegate` | `applicationWillFinishLaunching`, `applicationShouldTerminateAfterLastWindowClosed` → true; no `applicationShouldTerminate`, so ⌘Q never asks |
| Scene | same file, `ProvenenciaApp.leaveCheck` (`@State`), `.environment(leaveCheck)`, `.pvAlignsTrafficLights()` | The delegate cannot reach the check |
| Window bridge | `macos/App/Platform/TrafficLights.swift` `TrafficLightAligner`, `AligningView`, `View.pvAlignsTrafficLights()` | Aligns the stoplights only; its doc says the app has no app delegate (stale). Nothing catches `windowShouldClose` |
| Check | `macos/App/Features/Workspace/WorkspaceLeaveCheck.swift` `hold(_:step:onKeepEditing:)`, `reset()`, `clear()` | A hold over a held leave drops the old step and its half unrun; `reset()` drops the half unrun. A held Quit dropped so is never answered |
| Pending leave | `macos/App/Features/Workspace/WorkspaceNavigation.swift` `PendingNavigation` | Four navigation cases; no case for a leave that is not a navigation, and the composer's bridge asks only while `leaveCheck.held` is set |
| Navigation hold | same file, private `hold(_:onKeepEditing:)` | Builds the step with an exhaustive switch over `PendingNavigation`; a fifth case breaks it |
| Sign out | `macos/App/Features/Workspace/WorkspaceView.swift` `.onAppear` sets `signOutCoordinator.action`; `macos/App/Platform/SignOutCoordinator.swift` `action: () -> Void` | Signs out at once |
| Composer bridge | `WorkspaceNavigation.swift` `WorkspaceLeaveGuardInstall`; `CitationComposerModel.shouldHoldNavigation(_:)` | The composer ignores which leave is pending; its Discard and Keep editing call `resumeHeldNavigation()` / `cancelHeldNavigation()` |
| Delegate wrapper | `macos/App/DesignSystem/Components/TextArea/PVTextArea.swift` `PVTextAreaTabRouter`, `scheduleTabRouterRecheck()` | Wraps SwiftUI's text view delegate and forwards the rest; the shape for the window |
| Tests | `macos/ProvenenciaTests/WorkspaceLeaveCheckTests.swift` `discardKeepEditingAndReset` (asserts `reset()` leaves the half unrun), `asksItselfFirstNewestFirst`; `AppLaunchTests.swift`; `WorkspaceNavigationTests.swift` `WorkspaceLeaveGuardInstallTests`, `HoldGuard`; `TrafficLightsTests.swift` | No test of Quit, close or Sign out |

**Precedent.** `PVTextAreaTabRouter` ([`c7fa5e8`](https://github.com/Jake-Robins-Studios/provenencia/commit/c7fa5e8)): a weak `wrapped` delegate, `responds(to:)` and `forwardingTarget(for:)` forwarding, an idempotent `attach(to:)` and one recheck on a later turn because SwiftUI may set its own delegate after. Copy that shape for `WindowCloseQuits`. `WorkspaceNavigation.go(to:)` → `leaveCheck.hold` is the hold-then-run shape `leave(step:onKeepEditing:)` wraps.

## 5. Decisions

| ID | Decision | Why | Rejected |
| --- | --- | --- | --- |
| D-1 | `PendingNavigation` gains `.leaveWorkspace`: Quit, the window's close, Sign out, and later Close project (S18-14). | The map's one new case; the composer's bridge asks while `held` is set and ignores which. | A case per exit — the composer reads none |
| D-2 | `WorkspaceLeaveCheck.leave(step:onKeepEditing:) -> Outcome` asks about `.leaveWorkspace`: `.refused` when `windowShowsSheet()` (it beeps and holds nothing), else `.held` when `hold` holds, else `.leaves`; on `.leaves` the caller runs the step. | Working rule "A leave that is not a navigation is refused while a sheet is open" (user, 2026-12-01): a window draws one sheet, so the question could not show. | Holding behind the sheet — an unanswerable Quit |
| D-3 | A held leave ends once: a `hold` over a held leave, and `reset()`, run the old leave's Keep editing half (before the new walk), never its step. | A held Quit must be answered either way (rule "Every way of leaving asks one check"). | A pending-reply flag in the delegate — a second record of the held leave |
| D-4 | Each `WorkspaceNavigation` move passes its own `perform…` step to `leaveCheck.hold`; the private `hold(_:onKeepEditing:)` and its switch go. | The switch has no step for `.leaveWorkspace`. | A `.leaveWorkspace` branch that traps |
| D-5 | `ProvenenciaAppDelegate` owns the check as `lazy var leaveCheck`; `ProvenenciaApp` drops its `@State` and injects `appDelegate.leaveCheck`. | The delegate answers Quit and the Scene draws; one owner both reach. `lazy` because the delegate's `init` is `NSObject`'s nonisolated one. | `@State` handed to the delegate in `onAppear` — a second, late binding |
| D-6 | `applicationShouldTerminate` maps `.leaves` → `.terminateNow`, `.held` → `.terminateLater`, `.refused` → `.terminateCancel`; the step replies true and the half false through `replyToTerminate`. | Map: Quit answers `.terminateLater` and replies through the gate's second half. | — |
| D-7 | The window's close asks as Quit: `WindowCloseQuits` answers `windowShouldClose` false and asks the app to quit on the next main-actor turn; a wrapped delegate that answers false wins, and nothing is asked. | Closing the one window already quits; the close button, ⌘W and Window ▸ Close all reach `windowShouldClose`. | A close step — the quit after it asks again, and the metadata board entry (S18-02) discards nothing; retargeting the close button — misses ⌘W |
| D-8 | `TrafficLightAligner` becomes `HostingWindowBridge` in a new file with `WindowCloseQuits`; it aligns as today and attaches the router on `viewDidMoveToWindow`, once more on the next main-actor turn, and detaches it (the wrapped delegate put back) when it leaves its window. `pvAlignsTrafficLights()` becomes `pvBridgesHostingWindow()`. | Map: the app's one `NSWindow` bridge; the name says both jobs. | The old names — hide that the modifier changes the close |
| D-9 | `WorkspaceView` sets `signOutCoordinator.action` to ask `leaveCheck.leave(step:)` with today's sign-out `Task` as the step, and runs it on `.leaves`. `SignOutCoordinator.action` is typed `@MainActor () -> Void`. | Rule "Every way of leaving asks one check"; S18-14 adds its identity confirm inside this step. | — |
| D-10 | `windowShowsSheet` defaults to `NSApp.windows.contains { $0.attachedSheet != nil }` and is injected through `init(work:windowShowsSheet:)`; `replyToTerminate` defaults to `NSApp.reply(toApplicationShouldTerminate:)` and is a settable property; `WindowCloseQuits(quit:)` defaults to `Task { @MainActor in NSApp.terminate(nil) }`. | Tests must not quit or reply to the test host. | — |
| D-11 | No new copy: Quit, close and Sign out raise the window's confirm or the composer's, unchanged. | Map: the leave confirm is copy only. | "Discard and quit" — new copy the map did not take |

**Rules this plan bends.** None.

## 6. Design

### Codebase fit

| New *(this PR adds)* | Kind | Closest existing | Why not reuse or extend it |
| --- | --- | --- | --- |
| `PendingNavigation.leaveWorkspace` *(new)* | case | the four navigation cases | Extends the enum the bridge reads |
| `WorkspaceLeaveCheck.Outcome` *(new)* `{ leaves, held, refused }`; `leave(step:onKeepEditing:) -> Outcome` *(new)*; `init(work: PVUnsavedWork = PVUnsavedWork(), windowShowsSheet: @escaping @MainActor () -> Bool = …)` | type / func | `hold(_:step:onKeepEditing:) -> Bool` | `hold` stays for navigation; `leave` adds the refusal and the one case |
| `ProvenenciaAppDelegate.leaveCheck` (`lazy var`), `replyToTerminate: @MainActor (Bool) -> Void`, `applicationShouldTerminate(_:)` *(new)* | property / func | `ProvenenciaApp.leaveCheck` | Moves the owner (D-5) |
| `macos/App/Platform/HostingWindowBridge.swift` *(new)*: `HostingWindowBridge` (private, was `TrafficLightAligner`), `View.pvBridgesHostingWindow()` (was `pvAlignsTrafficLights()`) | file / modifier | `TrafficLights.swift` | Moved out so `TrafficLights.swift` keeps the geometry |
| `WindowCloseQuits` *(new)*, same file: `init(quit:)`, `attach(to: NSWindow)`, `detach(from: NSWindow)`, `windowShouldClose(_:)`, `responds(to:)`, `forwardingTarget(for:)` | type | `PVTextAreaTabRouter` | Same shape for `NSWindowDelegate`; a text view router cannot wrap a window |
| `HostingWindowBridgeTests` *(new)* `macos/ProvenenciaTests/HostingWindowBridgeTests.swift` | tests | `TrafficLightsTests` | Geometry tests stay where they are |

**Builds on.** S18-01's check, its `PVDiscardGate` half and the composer bridge; the `PVTextAreaTabRouter` shape; `SignOutCoordinator`.
**Deletes.** `ProvenenciaApp.leaveCheck` (`@State`); `TrafficLightAligner` and `pvAlignsTrafficLights()` (renamed, moved); `WorkspaceNavigation`'s private `hold(_:onKeepEditing:)`; the stale "no app delegate" sentence in the bridge's doc.
**Next adds.** S18-14's Close project calls `leaveCheck.leave(step:)` and puts its identity confirm inside Sign out's step; S18-04 makes `.saving` hold inside `hold`, which Quit then waits on; S18-05 decides how navigation meets an open sheet.

### Reach

| New path or state | Destination | Checked: resets on the new id · handles a missing referent · shows the state |
| --- | --- | --- |
| Quit, close or Sign out with no workspace mounted (onboarding) | `leave` over an empty list | `.leaves`: quits or signs out at once (T-1) |
| The composer asked about `.leaveWorkspace` | `CitationComposerModel.shouldHoldNavigation(_:)` | Ignores `pending`; its replies forward as for a move (T-6) |
| A held Quit replaced by ⌘[ or ended by `reset()` | the gate's half | Replies false (D-3, T-2, T-3) |
| A Quit the confirm holds, while AppKit waits in `.terminateLater` | `WorkspaceView`'s confirm | Manual check 1; Stop condition |

### Scale

None — the list holds the entries of the page on screen; no catalog read or write changes.

### Edges

- **Assumptions.** AppKit sends the close button, ⌘W and Window ▸ Close through `windowShouldClose` (manual check 3). `reply(toApplicationShouldTerminate:)` is called exactly once per `.terminateLater` (T-3). SwiftUI may set the window's delegate after the bridge first sees the window; the router re-attaches once (T-4).
- **Neighbors.** Nothing unsaved → `.leaves`; a `.saving` entry alone → `.leaves` (as navigation, until S18-04) (T-1). A sheet open with nothing unsaved → still refused (user's call).
- **Removed inputs.** An entry unmounted while a Quit is held is skipped by the live walk (S18-01); a workspace unmounted while a Quit is held answers it false through `reset()` (T-2).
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
enum Outcome: Equatable { case leaves, held, refused }
func leave(step: @escaping @MainActor () -> Void,
           onKeepEditing: (@MainActor () -> Void)? = nil) -> Outcome {
    if windowShowsSheet() { NSSound.beep(); return .refused }
    return hold(.leaveWorkspace, step: step, onKeepEditing: onKeepEditing) ? .held : .leaves
}
// hold: if isHolding, run gate.keepEditingStep() of the old leave before the new walk (D-3).
// reset: let half = gate.keepEditingStep(); clear(); half?()

// ProvenenciaAppDelegate
func applicationShouldTerminate(_ sender: NSApplication) -> NSApplication.TerminateReply {
    switch leaveCheck.leave(step: { [weak self] in self?.replyToTerminate(true) },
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

| Building block | Component | Home | Notes |
| --- | --- | --- | --- |
| Leave confirm | `workspaceLeaveConfirm` | `WorkspaceView` | Unchanged |
| Composer confirm | unchanged | `CitationComposerView` | Unchanged |

States: refused → `NSSound.beep()` and no change. Accessibility: the open sheet keeps focus; the beep is the system's refusal (flashed when the researcher has "Flash the screen when an alert sound occurs" on).

### Strings

None — no new copy (D-11). Old scope copy: none.

## 7. Steps

**STEP-1 — The check asks about a leave that is not a navigation**
Files: `WorkspaceLeaveCheck.swift`, `WorkspaceNavigation.swift`, `WorkspaceLeaveCheckTests.swift`, `WorkspaceNavigationTests.swift`. Skills: `add-workspace-location`, `add-swift-test`.
Do: D-1, D-2, D-3, D-4, D-10's `windowShowsSheet`. Update the doc comments on `PendingNavigation`, `WorkspaceLeaveCheck` (which leaves ask; refusal), `hold` and `reset()`.
Check: `xcodebuild test -project macos/Provenencia.xcodeproj -scheme Provenencia -destination 'platform=macOS' -only-testing:ProvenenciaTests/WorkspaceLeaveCheckTests -only-testing:ProvenenciaTests/WorkspaceNavigationTests -only-testing:ProvenenciaTests/WorkspaceLeaveGuardInstallTests` passes, T-1, T-2 and T-6 included.

**STEP-2 — Quit asks**
Files: `ProvenenciaApp.swift`, `AppLaunchTests.swift`. Skill: `add-swift-test`.
Do: D-5, D-6, D-10's `replyToTerminate`. Update the Scene's comment on who owns the check.
Check: T-3 and the existing `AppLaunchTests` pass.

**STEP-3 — The window's close asks as Quit**
Files: `macos/App/Platform/HostingWindowBridge.swift` *(new)*, `TrafficLights.swift`, `ProvenenciaApp.swift`, `macos/ProvenenciaTests/HostingWindowBridgeTests.swift` *(new)*. Skill: `add-swift-test`.
Do: D-7, D-8, D-10's `quit`. Move `TrafficLightAligner`/`AligningView` and the modifier out of `TrafficLights.swift` unchanged apart from the names and the router; rewrite the bridge's doc (two jobs, the app delegate exists).
Check: T-4 and `TrafficLightsTests` pass; `rg -n "pvAlignsTrafficLights|TrafficLightAligner" macos docs .agents` finds only `docs/deployment-plan/spike-18/` lines.

**STEP-4 — Sign out asks**
Files: `WorkspaceView.swift`, `SignOutCoordinator.swift`, `WorkspaceNavigationTests.swift`. Skill: `add-swift-test`.
Do: D-9.
Check: T-5 passes; the app builds with no Swift warning.

**STEP-5 — Docs**
Files: `docs/macos-client-patterns.md` ("Unsaved work and row commits": the check is owned by the app delegate; Quit, the window's close and Sign out ask through `leave(step:onKeepEditing:)`, refused while a sheet is open; a replaced or reset leave runs its half); `.agents/skills/add-workspace-location/SKILL.md` (the unsaved-work bullet: the same three leaves); `macos/App/DesignSystem/README.md` (sheet dismissal paragraph: "before the navigation that follows" → "before the leave that follows"); `docs/deployment-plan/spike-18/unsaved-work.md` §2 (the window's close asks as Quit; the refusal); `completed.md`; `deployment-plan.md` (map row); this plan (status).
Do: per the Definition of done.
Check: `python3 scripts/check-guidance-names.py` and `python3 scripts/check-plan-docs.py docs/deployment-plan/spike-18/prs/S18-03-leaving-the-window-asks.md` pass.

Commits: one per behavior. The subject is one full imperative sentence that says what changed for the researcher, ending in a period, like the rest of `git log` ("Restore list scroll after the sort is applied."). No WIP commits.

## 8. Tests

| ID | Layer | File · test | Case: input → expected | Covers |
| --- | --- | --- | --- | --- |
| T-1 | Swift | `WorkspaceLeaveCheckTests.swift` `leaveRunsHoldsOrRefuses` *(new)* | No entries, no sheet → `.leaves`, step not run by the check, not holding. A `.saving` entry → `.leaves`. A dirty entry → `.held`, `held == .leaveWorkspace`, labels ["a draft"]; `discard()` → step once. Sheet shown, a dirty entry and an asks-itself entry → `.refused`, not holding, the asks-itself entry asked 0 times, step and half 0. Sheet shown, no entries → `.refused` | D-1, D-2, AC-1.7, AC-2.1 |
| T-2 | Swift | same, `aReplacedLeaveRunsItsHalf` *(new)*; `discardKeepEditingAndReset` (its `reset()` line now expects the half run once more); `asksItselfFirstNewestFirst` (adds: the replaced leave's half ran) | `hold` A (dirty entry, half a); `hold` B → a once, A's step never; `discard()` → B's step once, a still once. Held, `reset()` → half once, step never | D-3, AC-2.2 |
| T-3 | Swift | `AppLaunchTests.swift` `quitWithNothingUnsavedTerminatesNow`, `quitAsksAndRepliesOnce`, `quitWithASheetOpenIsCancelled`, `aMoveOverAHeldQuitRepliesNo` *(new)* | `delegate.leaveCheck` set to a check with injected `windowShowsSheet`, `replyToTerminate` records. Empty → `.terminateNow`, no reply. Dirty → `.terminateLater`; `discard()` → replies [true]. Dirty again → `.terminateLater`; `keepEditing(showing: true)` → [false]. Sheet shown → `.terminateCancel`, no reply, not holding. Held Quit, then `hold(.back, …)` → [false] | D-5, D-6, AC-1.1, AC-1.2, AC-1.3 |
| T-4 | Swift | `HostingWindowBridgeTests.swift` `closeAsksToQuitAndKeepsTheWindow`, `aWrappedRefusalWins`, `attachIsIdempotentAndDetachRestores` *(new)*, `.hostedWindows` | `testWindow(size:styleMask: [.titled, .closable])` with a stub delegate that implements `windowDidResize(_:)`. Attach; `window.performClose(nil)` → quit called once and no `NSWindow.willCloseNotification` posted; `router.responds(to: #selector(NSWindowDelegate.windowDidResize(_:)))` true. Stub's `windowShouldClose` false → quit 0. Attach twice → `window.delegate === router`; `detach(from:)` → `window.delegate === stub` | D-7, D-8, AC-1.4 |
| T-5 | Swift | `WorkspaceNavigationTests.swift` `WorkspaceLeaveGuardInstallTests.installAsksTheGuardAboutALeave` *(new)* | Hosted `HoldGuard`; `navigation.leaveCheck.leave(step:onKeepEditing:)` on a check with no sheet → `.held`, `guard.asked == [.leaveWorkspace]`; `resumeHeldNavigation()` → step once. Again; `cancelHeldNavigation()` → half once | D-1, D-9, AC-1.6 |
| T-6 | Swift | `WorkspaceNavigationTests.swift` `leaveCheckHoldsAndResumes`, `leaveCheckCancelKeepsPlace`, `leaveCheckDoesNotHoldIdenticalLocation`, `fallbackDoesNotAsk` (unchanged) | Pass after D-4 | D-4 |

The check in T-1, T-2 and T-5 is built with `windowShowsSheet: { sheet }`, a local the test sets. Must stay green: everything `scripts/check-pr.sh` runs. Most likely to break: `WorkspaceLeaveCheckTests`, `WorkspaceNavigationTests`, `CitationComposerModelTests`, `TrafficLightsTests`.

## 9. Definition of done

```
- [ ] Every AC in §2 is true: test name or manual check line for each
- [ ] Every T-# in §8 exists and passes
- [ ] scripts/check-pr.sh prints check-pr: PASS (gofmt, go vet, go test, Xcode tests with no Swift warning, catalog and plan-doc checks)
- [ ] No Out line was implemented; no code outside §4 / §6 was refactored; git diff --stat shows no file under macos/App/Features/CitationComposer
- [ ] New user-facing copy is in L10n + Localizable.xcstrings; no stale strings left — none added
- [ ] Sweep: `pvAlignsTrafficLights`, `TrafficLightAligner` and `ProvenenciaApp.leaveCheck` `rg`'d across `.agents/`, `.cursor/rules/`, `docs/*.md` and `L10n.swift` with no hit left; `scripts/check-guidance-names.py` passes (check-pr runs it)
- [ ] Every row of **Rules this plan bends** has the user's answer, and its rule is updated — none
- [ ] UI matches the brief inventory; no new kit primitive unless the brief marks it New — not gated; no kit change
- [ ] Version bump as the header says (VERSION, core/version.go, MARKETING_VERSION together): the next patch over main
- [ ] This plan: Status → Landed in #N (date); a Landed note lists every difference from the plan
- [ ] deployment-plan.md: map row status; completed.md: one short paragraph of what shipped
- [ ] Brief moved to design/archive/ and design/README.md updated (if gated) — not gated
- [ ] Domain doc updated if a rule in docs/*.md changed: macos-client-patterns.md (STEP-5)
- [ ] PR description: what shipped, AC evidence, deviations, manual check
```

## 10. Manual check

Run from Xcode on a project with at least one Evidence graph with a Promote proposal.

1. Promote: decide one row. ⌘Q: the confirm names "1 Promote decision". Keep editing: the app stays, the decision kept. ⌘Q again, Discard: the app quits. (AC-1.1, AC-1.2, AC-1.3)
2. Relaunch. Promote: decide a row; Provenencia ▸ Sign Out: the confirm; Keep editing stays; again, Discard: choose-file. (AC-1.5)
3. Open a project; Source types: edit a type's description. Click the red close button: the confirm naming "the changes to this Source type"; Keep editing. Press ⌘W: the confirm again; Keep editing. Window ▸ Close: the same; Discard: the app quits. (AC-1.4)
4. Composer: type in a citation field. ⌘Q: the composer's own question; Keep editing stays. Sign Out: the same question; Discard signs out. (AC-1.6)
5. With nothing unsaved: ⌘W quits at once. Relaunch: Sign Out leaves at once; on choose-file, ⌘Q quits at once. (AC-1.7)
6. Source page: open Add Source (any sheet). ⌘Q: a beep, the sheet stays. Sign Out: a beep. Promote with a decision: ⌘Q, then ⌘Q again while the confirm is up: a beep, the confirm stays; Discard: the app quits. (AC-2.1)
7. Promote with a decision: ⌘Q; with the confirm up, Go ▸ Back (⌘[): the confirm is raised again for the move; Keep editing; ⌘Q asks once more. (AC-2.2)
8. Once S18-02 has landed: a Source page description edit, then ⌘Q asks (Bar 2).

## 11. Risks and stop conditions

| Risk | Mitigation |
| --- | --- |
| SwiftUI does not draw or answer the confirm while AppKit waits in `.terminateLater` (its modal-panel run loop) | Manual check 1; Stop condition |
| SwiftUI replaces the window's delegate after the bridge's recheck | T-4 drives the attach; manual check 3 resizes and refocuses before closing |
| A second ⌘Q during `.terminateLater` | The open confirm is a sheet, so it is refused (T-3, manual check 6) |

**Stop and report if:**

- Manual check 1 shows no confirm, or a Discard or Keep editing answer leaves the app neither quit nor able to quit later.
- After manual check 3's resize and refocus, ⌘W or the close button closes the window without asking.
- `lazy var leaveCheck` on `ProvenenciaAppDelegate`, or `@MainActor () -> Void` on `SignOutCoordinator.action`, produces a Swift concurrency warning or error.
- A file under `macos/App/Features/CitationComposer` would have to change.
- `NSApp.windows` lists a window with an `attachedSheet` when no sheet is open (manual check 5 beeps).

## 12. Open questions

None.

## 13. PR

**Title:** S18-03 — Quit, close-window and Sign out ask before discarding
**Body:** objective in one sentence; what shipped against each US; AC evidence; deviations from the plan; manual check; `Plan: docs/deployment-plan/spike-18/prs/S18-03-leaving-the-window-asks.md`.
