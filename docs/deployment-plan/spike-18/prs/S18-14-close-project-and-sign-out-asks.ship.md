# Ship log — S18-14 Close project, and Sign out asks first

**Plan:** [`S18-14-close-project-and-sign-out-asks.md`](S18-14-close-project-and-sign-out-asks.md) · **Branch:** `s18-14-close-project-and-sign-out-asks` · **PR:** #1129
**State:** ready

## Round 0 — implement
Head `1b32a6b82`. Gate PASS (orchestrator run). Report deviations: T-1 takes a `Sendable` enum case in place of a `KeyPath` (Swift 6 warning); T-6 uses a dirty `Draft` in `check.work` in place of a page entry under `OnboardingView`; version 0.68.0; extra doc-comment and `macos-client-patterns.md` wording inside STEP-5. AC-1.3, AC-1.6, AC-2.1, AC-2.4 rest on the manual check.

## Round 1 — review
Reviewers: CON, MNT, UX, SEC+PRF.

| ID | Lens | Severity | Title | Decision | Evidence / reason |
| --- | --- | --- | --- | --- | --- |
| UX-1 | UX | major | After Discard, the Sign out confirm is asked to open while "Discard changes?" is still closing | Fix now → F-1 | plausible from code: `discard()` runs the step synchronously from the confirm's button (`WorkspaceLeaveCheck.swift` `discard()`), so `signOutAsk` is set while the question's sheet is dismissing; breaks the kit promise (DesignSystem/README.md:277) that a step after a sheet runs from its `onDisappear`. Plan Risk 1 / stop condition 1. Verified by F-1's failing test first |
| CON-1 | CON | minor | T-6 reads the count before the question's sheet appears | Fix now → F-2 | confirmed: `settle` checks before sleeping; `check.ask` is set synchronously |
| MNT-1 | MNT | major | `homeOnRobins` is a third copy of the home fixture and skips `makeProject` | Fix now → F-3 | same-pass cleanup; this PR adds the copy and edits `signOutClears…` |
| MNT-2 | MNT | minor | `WindowCoordinators` doc says onboarding publishes into every coordinator | Fix now → F-4 | confirmed: navigation is still published by `WorkspaceView` |
| MNT-3 | MNT | minor | Menu availability and model guards are two rules | Fix now → F-5 | confirmed; also closes UX-3 (Sign Out enabled while busy, silent no-op) |
| UX-3 | UX | nit | Sign Out enabled while busy | Fix now → F-5 | deduped into MNT-3 |
| UX-2 | UX | minor | Close Project swaps to choose-file with no focus move | Fix now → F-6 | small, agreed: kit trap "shortcut that swaps content"; reuse `FocusClaim` on Continue |
| PRF-1 | PRF | minor | Close Project reopens and re-warms the catalog it just closed | Split: doc comment Fix now → F-7; reopen Rejected; onDisappear race and fake held-state → Later PR S18-15 | Rejected part: D-4 lands as a click on choose-file, and a click reads through `catalogsession.Do` (`core/onboarding/open.go:175`), so the warm is the chosen behavior; the fix's "hand-written refresh, preselect and read" is D-4's rejected alternative. Race + fake: written into S18-15's map scope entry ("From S18-14 review (PRF-1)") |

Nits (logged): `MNT-4 · macos/ProvenenciaTests/LeaveCommandsTests.swift:564-569 · rename coordinator/signedOut to command/stepRuns`

### Fix plan 1

**F-1 — The Sign out confirm opens only after "Discard changes?" has gone** (from UX-1)
Files: `macos/App/Features/Onboarding/OnboardingView.swift`, `macos/App/Features/Workspace/WorkspaceNavigation.swift` (`workspaceLeaveConfirm`, `WorkspaceLeaveConfirm`), `WorkspaceLeaveCheck.swift` if needed. Skill: `add-ui-component`.
Failing test first: in `WindowRootLeaveListTests` (hosted window, as T-6), with a dirty entry on the list: `signOut.run()`, wait for the question's sheet, `check.discard()` through the question's Discard (the confirm's `onConfirm` path), then `settle` until `window.attachedSheet` is the Sign out confirm (its `onboarding.signOutConfirm` identifier) and stays attached. If this passes as is, report F-1 **Not reproduced** with the output and stop F-1 there.
Do: if red, run the window question's Discard step once its sheet is gone, as `PVSheetCloseState.closed()` does for a sheet's own Discard (`PVSheet.swift`, the kit README's "runs once the sheet has gone, from its `onDisappear`" promise): the question closes first, and the check's `discard()` (dropping entries and running the held step) runs from the question sheet's `onDisappear`. Keep `WorkspaceLeaveCheck.discard()`'s model contract for existing callers and tests. Every leave then runs after the question has gone; that is the kit's promise, not a new rule.
Check: the test passes; existing `WorkspaceNavigationTests` and `LeaveCommandsTests` pass; scripts/check-pr.sh PASS.

**F-2 — T-6 waits for the question's sheet before it counts** (from CON-1)
Files: `macos/ProvenenciaTests/WorkspaceNavigationTests.swift`.
Do: keep the window `hostInBorderlessWindow` returns; after `signOut.run()`, `settle { check.ask != nil && window.attachedSheet != nil }`, then check the count is `baseline + 1`. Prove it bites: swap `.workspaceLeaveConfirm` above `.environment(\.pvUnsavedWork, …)` locally, see it fail, swap back (say so in the report).
Check: the test passes; scripts/check-pr.sh PASS.

**F-3 — One home fixture** (from MNT-1)
Files: `macos/ProvenenciaTests/OnboardingModelTests.swift`.
Do: build `homeOnRobins` on `makeProject(folders, "Robins Family.provenencia")`; move `loadWithIdentityAndExistingActiveDirShowsHome` and `signOutClearsIdentityActiveAndReturnsUnlockedChooseFile` onto it, keeping their own assertions.
Check: `grep -n '"Robins Family.provenencia"' macos/ProvenenciaTests/OnboardingModelTests.swift` prints only the helper's line (and any test that names a different setup on purpose, listed in the report); OnboardingModelTests pass.

**F-4 — `WindowCoordinators` says who publishes what** (from MNT-2)
Files: `macos/App/App/WindowCoordinators.swift`.
Do: `OnboardingView` publishes the leave commands, `WorkspaceView` publishes navigation, the menus read both.

**F-5 — One availability rule per command** (from MNT-3, UX-3)
Files: `OnboardingModel.swift`, `OnboardingView.swift`, tests.
Do: add `canAskSignOut` (identity, not busy, no question up, not loading — D-6's guards) and `canCloseProject` (`phase.isHome`, not busy, an active dir); use them as the guards in `askSignOut()`/`closeProject()`; `OnboardingView` publishes those same values to `leaveCommands.*.isAvailable`. A test that `canAskSignOut` is false while busy.
Check: OnboardingModelTests pass.

**F-6 — Focus on Continue after Close Project** (from UX-2)
Files: `OnboardingModel.swift`, `OnboardingChooseFileView.swift`.
Do: reuse the `openRecoveryRevision` pattern: `closeProject()` bumps a revision once the read finishes; choose-file claims focus on Continue with the existing `FocusClaim.claim($continueFocused, true)` on that change.
Check: OnboardingModelTests pass (assert the revision bumps after `closeProject()`).

**F-7 — `closeProject()`'s doc comment** (from PRF-1)
Files: `OnboardingModel.swift`.
Do: say the engine closes its session, and reading the selected folder opens it again, as a click on choose-file does.

Check for the round: scripts/check-pr.sh PASS.

## Round 1 — fix
Head `56b1ccb4f`. Gate PASS (orchestrator run). F-2 to F-7 done. F-1: the hosted-window test could not be written (`attachedSheet` is nil and the sheet never goes in a never-shown window); the implementer showed red with a `questionShown` window test on the old path, then covered the order with three `WorkspaceLeaveCheckTests`. The `onDisappear` wiring rests on manual check 5.

## Round 2 — review
Reviewers: UX (UX-1), MNT (MNT-1). Scope `1b32a6b82...56b1ccb4f`.

| ID | Lens | Severity | Title | Decision | Evidence / reason |
| --- | --- | --- | --- | --- | --- |
| UX-1 | UX | major | Sign out confirm opens while the question closes | Resolved (UX round 2) | Discard's step now runs from the question's `onDisappear`; shape reworked by F-8 |
| MNT-1 | MNT | major | Third copy of the home fixture | Resolved (MNT round 2) | `homeOnRobins` on `makeProject`; both tests moved |
| CON-1 | CON | minor | T-6 counts before the sheet | Resolved (orchestrator read) | waits on `check.questionShown`; implementer proved it bites by swapping the modifiers. Wait target changes with F-8 |
| MNT-2 | MNT | minor | `WindowCoordinators` doc | Resolved (orchestrator read) | names who publishes what |
| MNT-3, UX-3 | MNT, UX | minor, nit | One availability rule | Not resolved → F-9 | `canAskSignOut` includes `signOutAsk == nil`, so the menu's Sign out is off while its own confirm is up: AC-2.5 (user, 2026-12-03) asks that Sign out there closes the confirm and shows it again. Regression from Fix plan 1 (orchestrator's own spec) |
| UX-2 | UX | minor | Focus after Close Project | Resolved (orchestrator read) | `closeProject()` bumps `openRecoveryRevision` after the read; the existing `FocusClaim` on Continue fires |
| PRF-1 | PRF | minor | doc comment | Resolved (orchestrator read) | says reading the folder opens the session again |
| MNT-5 | MNT | blocker | F-1 adds a second "run a step once the sheet has gone" mechanism beside `PVSheetCloseState` | Fix now → F-8 | confirmed: `WorkspaceLeaveCheck.swift` adds `questionShown`, `isDiscardPending`, `question`, `confirmDiscard()`, `questionShownChanged(_:)`, `questionDismissed()`, and `pvConfirm` gains `onShownChange`, while `PVSheetCloseState` (`PVSheet.swift`, `closeSaved(then:)`, `closed()` from `onDisappear`) is the kit's one held-step path; the composer's `workspaceLeaveConfirm` caller is left on the old order |

Outside my lens (MNT, routed): the composer's `workspaceLeaveConfirm` still runs Discard synchronously; F-8 fixes it in the shared presenter, so the composer inherits the order without a composer change (composer freeze: a kit change, not a composer feature).

### Fix plan 2

**F-8 — The window question's Discard runs through the sheet's own close state** (from MNT-5; supersedes F-1's shape)
Files: `macos/App/Features/Workspace/WorkspaceNavigation.swift` (`workspaceLeaveConfirm`, `WorkspaceLeaveConfirm.binding`), `macos/App/DesignSystem/Components/Confirm/PVConfirm.swift`, `macos/App/Features/Workspace/WorkspaceLeaveCheck.swift`, `macos/App/Features/Onboarding/OnboardingView.swift`, tests. Skill: `add-ui-component`.
Do: in the shared presenter, hand the question's Discard to the sheet's `PVSheetCloseState` (reached from the confirm content through `@Environment(\.pvSheetClose)`; `closeSaved(then:)` or `run(_:)`), so `onDiscard` is held in its `PVDiscardGate` and runs from `closed()` on the sheet's `onDisappear`. Scope it to `workspaceLeaveConfirm` (for example a `pvConfirm` option, default off, that routes `onConfirm` through the sheet's close state), so other `pvConfirm` callers whose confirm keeps the sheet up while `isRunning` keep today's timing. Give `WorkspaceLeaveConfirm.binding` one way to tell a Discard-close from Cancel, Escape or a click outside, so Keep editing runs only on those. Remove `onShownChange`, `questionShown`, `isDiscardPending`, `question`, `confirmDiscard()`, `questionShownChanged(_:)` and `questionDismissed()`; `OnboardingView` passes `leaveCheck.ask` and `leaveCheck.discard()` as before. Both `workspaceLeaveConfirm` callers (`OnboardingView`, `CitationComposerView`) get the order; the composer file is not edited. Move `discardRunsTheStepOnceTheQuestionHasGone`'s intent onto the sheet-state path (a `PVSheetCloseState` test that a held confirm step runs only on `closed()`), and point T-6's wait at whatever now says the question is on screen (or back to `check.ask != nil` if nothing else exists, noting it in the report).
Stop if: it cannot be done in the shared presenter without changing another `pvConfirm` caller's timing.
Check: `grep -rn "onShownChange\|questionShown\|isDiscardPending\|confirmDiscard\|questionDismissed" macos` prints nothing; tests pass; scripts/check-pr.sh PASS.

**F-9 — The menu's Sign out stays on while its own confirm is up** (from MNT-3 round-2 read; AC-2.5)
Files: `OnboardingModel.swift`, `macos/ProvenenciaTests/OnboardingModelTests.swift`.
Failing test first: `canAskSignOut` is true while `signOutAsk != nil` (signed in, not busy, past loading).
Do: `canAskSignOut` is `session != nil && !isBusy && phase != .loading`; `askSignOut()` guards `canAskSignOut && signOutAsk == nil` (D-6's double press still asks once). The menu publishes `canAskSignOut`.
Check: the test passes; scripts/check-pr.sh PASS.

## Round 2 — fix
Head `4b82b8c23`. Gate PASS (orchestrator run; branch up to date with `origin/main`). F-9 red first (`ask != nil && model.canAskSignOut`), then green. F-8: `pvConfirm` gains `onConfirmPressed` (default nil, other callers unchanged); with it, Confirm runs `onConfirm` through `PVSheetCloseState.run` from the sheet's `onDisappear`. `workspaceLeaveConfirm` holds a `discarding` flag so the binding reads closed and its close is not Keep editing. The F-1 leave-check API and its three tests are gone; `PVSheetCloseStateTests.aConfirmStepRunsOnlyOnceTheSheetHasGone` and `WorkspaceNavigationTests.confirmDiscardingIsNotKeepEditing` added. The presenter and binding now need `Item: Sendable` (Swift 6). F-8's grep prints only the unrelated `PVSheetDismiss.confirmDiscard` case. The composer's Discard now also runs after its question has gone (inherited; composer file not edited). Real-window order rests on manual check 5.

## Result
Gate PASS · open: none · follow-ups: none · later PR: PRF-1 race and fake held state → S18-15 scope entry · to user: —

## Cost
Plan: 4,489 words (check-plan-docs info line).

| Round | Agent | Model | Tokens |
| --- | --- | --- | --- |
| 0 | implementer | sonnet | 180k |
| 1 | CON | opus | 91k |
| 1 | MNT | opus | 85k |
| 1 | UX | opus | 75k |
| 1 | SEC+PRF | opus | 63k |
| 1 | implementer (fix 1) | sonnet | 144k |
| 2 | UX | opus | 50k |
| 2 | MNT | opus | 57k |
| 2 | implementer (fix 2) | sonnet | 120k |
| | **Total** | | **1,120k** |
