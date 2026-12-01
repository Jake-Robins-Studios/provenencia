# Review — S18-03 Quit, close-window and Sign out ask before discarding

**Verdict:** Ready. Every round-1 finding is Fixed; the one rule the plan bends has the user's answer.
**Rounds:** 1. Round 2 was not run: the two blockers were answered by the user (M-2) and by calling the existing Keep editing path (M-1), not by a new shape the reviewers had not seen. **Reviewers:** maintainability (opus), executability (sonnet), fresh context.
**Cost:** 4,113 words at round 1, 4,108 at the verdict (0%). `WindowCoordinators` and its test replaced the bridge rename and the copied Decision text.

## To user

- **M-2, owner of the leave check** (2026-12-01). The user asked for a single owner that is not patched in an unintuitive way, and chose `WindowCoordinators`: one holder of the four app-wide objects, owned by the app delegate and read by the Scene. The map's working rule "One list of unsaved work for the window" is reworded with this plan.
- **Sheet open** (2026-12-01, asked while planning). ⌘Q, the window's close and Sign out beep while any sheet is open; navigation while a sheet is open goes to S18-05. New working rule "A leave that is not a navigation is refused while a sheet is open"; a line added to S18-05's scope entry.

## Writer's own calls

- **The window's close asks as Quit**, not as a close step: closing the one window already quits, and a close step would ask again after its Discard.
- **A replaced or reset held leave ends as Keep editing**, so a replaced `go(to:onKeepEditing:)` now runs its half (the Source type page's copy toast).
- **One new case**, `PendingNavigation.leaveWorkspace`, for every leave that is not a navigation.
- **No new copy.**

## Round 1

### Maintainability

| ID | Severity | Finding | Answer |
| --- | --- | --- | --- |
| M-1 | blocker | `hold` and `reset()` copy the Keep editing path | Fixed — D-3: both call `keepEditing(showing: false)` |
| M-2 | blocker | D-5 moves the check's owner against working rule "One list of unsaved work for the window" with "Rules this plan bends: None" | To user → answered: `WindowCoordinators` (D-5); Rules this plan bends row; map rule reworded; STEP-5 docs |
| M-3 | major | The Sign out ask sits in a closure only the menu reaches | Fixed — D-8: `SignOutCoordinator.signOut()` asks; T-7 |
| M-4 | major | `HostingWindowBridge` gives one representable two jobs and forces a rename | Fixed — D-7: `WindowCloseQuits` with its own representable and `pvWindowCloseQuits()`; `TrafficLights.swift` keeps its names |
| M-5 | minor | The sheet probe and S18-05's sheet entries could become two sources | Fixed — Next adds: S18-05 keeps `windowShowsSheet` as the one fact |
| M-6 | minor | `detach(from:)` has no caller | Fixed — dropped with its test |
| M-7 | minor | Written once: signatures repeated in Decisions, Out row draft history | Fixed — signatures live in Codebase fit only; provenance moved here |

### Executability

| ID | Severity | Finding | Answer |
| --- | --- | --- | --- |
| X-1 | major | Detach has no way to find its window; who owns the router | Fixed — detach dropped (M-6); the router is a stored `let` of the representable's `NSView` (§6 macOS) |
| X-2 | major | Order inside `hold` when it ends the replaced leave | Fixed — D-3: `keepEditing(showing: false)` first, which clears, then the new hold |
| X-3 | major | Logout and shutdown reach `applicationShouldTerminate` | Fixed — Edges, Neighbors: they ask too, and a sheet cancels them, as in any Mac app with unsaved work |
| X-4 | minor | `WindowCloseQuits` isolation and closure types unstated | Fixed — Codebase fit gives `@MainActor`, `quit`'s type and the stub's base |
| X-5 | minor | `performClose` on an unshown window may not reach the delegate | Fixed — T-4 calls `windowShouldClose` directly; manual check 3 covers AppKit's routes |
| X-6 | minor | Sign out wiring has no automated test | Fixed — T-7 on `SignOutCoordinator` |
| X-7 | minor | ⌘[ may not reach the menu while the confirm is up | Fixed — AC-2.2 states the model rule (T-3); manual check 7 records whether the menu ran |
| X-8 | minor | `lazy` rationale and the stop with no way forward | Fixed — D-5 names the reason (a stored default runs in `NSObject`'s nonisolated `init`); the stop stays, since an isolation warning means the shape is wrong |
| X-9 | nit | `leave(step:)` default | Fixed — Codebase fit gives the signature with `onKeepEditing` defaulting to nil |

## Amendment — 2026-12-01 (ship round 0 stop)

The implementer stopped on "`lazy var coordinators` produces a Swift concurrency warning": `WindowCoordinators` is `@MainActor` and the delegate was not, so the `lazy` default still ran in a nonisolated context (X-8's rationale did not hold). User approved amending D-5: `ProvenenciaAppDelegate` is `@MainActor`; `lazy var` stays; the stop condition now fires only if the warning survives that. No other Decision, Scope or AC changed, so no re-review round.
