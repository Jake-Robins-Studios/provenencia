# S18-01 — One list of unsaved work behind navigation

**Status:** Landed in [#1075](https://github.com/Jake-Robins-Studios/provenencia/pull/1075) (2026-12-01)
**Spike / slice:** Spike 18 · Batch 1 — Unsaved work
**Map row:** [`../deployment-plan.md`](../deployment-plan.md#pr-map)
**Brief:** — (no chrome change: the leave confirm is today's `workspaceLeaveConfirm` with a new sentence, which the map's Design track marks copy only)
**Board:** —
**Depends on:** —
**Blocks:** S18-02, S18-03, S18-04, S18-05, S18-14
**Branch:** `s18-01-unsaved-work-list`
**Version bump:** patch — a behavior-preserving rework with new leave copy ([`docs/versioning.md`](../../../versioning.md))
**Skills to load:** [`add-ui-component`](../../../../.agents/skills/add-ui-component/SKILL.md), [`add-workspace-location`](../../../../.agents/skills/add-workspace-location/SKILL.md), [`add-localized-string`](../../../../.agents/skills/add-localized-string/SKILL.md), [`add-swift-test`](../../../../.agents/skills/add-swift-test/SKILL.md)
**Rules that bind:** `.cursor/rules/swift-tests.mdc`
**Context:** [unsaved-work.md §1–2](../unsaved-work.md#1-one-list-of-unsaved-work-for-the-window), [`design-system-layers.md`](../../../design-system-layers.md), working rules (Batch 1): "One list of unsaved work for the window", "An entry is asked by the check, or asks itself", "Every way of leaving asks one check, which holds one step", "Saving is reported where the state already is", "The composer and the metadata board are bridged, not changed"; spike-wide "The Citation composer is frozen"
**Planned:** 2026-12-01 against `main` @ `26cc145`
**Landed:** `TempFolders.withRoot(_:)` is async, to wrap the trait's async body, and takes a `FileManager`; the helper adds `makeFolder()` and `historyFile()` beside `attachedNavigation(uuid:fileURL:leaveCheck:)`, and `WorkspaceNavigationTests` keeps `tempNavigationFile()` as a one-line call to `historyFile()` for the two tests that need a bare file. `WorkspaceLeaveCheck.keepEditing(showing:)` has no default. `PVUnsavedWorkTests` adds a test that a view with no list in the environment lays out. The manual checks (1 to 6) are the user's to run: no test drives the Copy type sheet closing into the window's confirm (stop condition on check 5).
**Review:** [`S18-01-unsaved-work-list.review.md`](S18-01-unsaved-work-list.review.md) — Ready, 1 round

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

The window gets one list of unsaved work and one leave check. Every navigation (`go(to:)`, Back, Forward, the history menu) asks the check, which holds the one held leave and asks each entry. Promote and the Source type page stop hand-writing their guards and add entries the check asks; the Citation composer joins, unchanged, as an entry that asks itself. This is the base S18-02 to S18-05 and S18-14 build on.

**Why now.** Audit H6: only navigation asks, and it asks one page through one weak slot. Quit, the window's close, Sign out, inline drafts, sheets and saves in flight cannot join that slot; they can join a list.

**What stays.** Navigation behaves as today: the same moves ask, the same answers do what they did, and a save in flight lets a leave through (S18-04 changes that). The composer's own confirm and copy are unchanged. Promote's and the Source type page's confirms take the shared wording.

## 2. User stories

**US-1.** As a researcher with Promote decisions or a Source type draft, when I click the sidebar or press ⌘[, I am asked once, in words that name what is unsaved, so that I do not lose work by accident.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-1.1 | Promote with 1 decided row; click Sources in the sidebar | The confirm: "Discard changes?" / "This discards 1 Promote decision." The place does not change |
| AC-1.2 | That confirm; Keep editing | Stays on Promote; the decision is kept; no move runs later |
| AC-1.3 | That confirm; Discard | The Sources list opens |
| AC-1.4 | Source type page, description edited; ⌘[ | The confirm says "This discards the changes to this Source type."; Discard restores the saved description and goes back |
| AC-1.5 | Promote with no decision, or a clean Source type page; a sidebar click | Leaves at once |
| AC-1.6 | Promote with 3 decisions; Cancel in the footer | The confirm names "3 Promote decisions"; Discard opens the graph |
| AC-1.7 | A save in flight on either page (Promote's Done, the Source type's Save); a sidebar click | Leaves at once, as today |
| AC-1.8 | Source type page with a dirty draft; Copy type, then confirm the copy | The confirm asks; Keep editing stays and toasts that the copy was made; Discard opens the copy and toasts nothing |

**US-2.** As a researcher with a Citation draft, when I leave, the composer asks its own question as it does today.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-2.1 | Composer with a dirty citation field; Back | The composer's own "Leave with unsaved work?" confirm; Discard leaves; Keep editing stays |
| AC-2.2 | Composer with nothing unsaved; Back | Leaves at once |

**US-3.** As a contributor, the tests this PR touches leave no temporary folders behind.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-3.1 | Run `WorkspaceNavigationTests`, `PromoteModelTests` and `SourceTypePageModelTests` | No `provenencia-tests-*` folder is left under the temporary directory, and no new `nav-history-*` or `type-page-*` folder |

## 3. Scope

| In | Covered by |
| --- | --- |
| Kit list of unsaved work, its entry types, its environment value and install modifier (rule "One list of unsaved work for the window") | STEP-2, D-1–D-3 |
| `PVDiscardGate`'s optional Keep editing half, with its first caller (rule "Every way of leaving asks one check, which holds one step") | STEP-1, STEP-3, D-4, D-11 |
| `WorkspaceLeaveCheck`, held at the Scene and reset when the workspace leaves; `WorkspaceNavigation` asks it; `heldNavigation` and `leaveGuard` go; resume and cancel forward | STEP-3, D-5–D-9 |
| The one confirm in `WorkspaceView`, through a kit copy preset whose sentence joins through `L10n.list` | STEP-3, D-12, AC-1.1 |
| Promote adds an entry; its guard, pending leave and copy go | STEP-3, D-10, AC-1.1–1.3, AC-1.6 |
| The Source type page adds an entry (state from its `isSaving`); its guard goes | STEP-3, D-11, AC-1.4, AC-1.8 |
| The composer joins as an entry that asks itself, through `WorkspaceLeaveGuardInstall`; no composer file changes | STEP-3, D-9, AC-2.1 |
| A temp-folder trait and the attached-navigation helper; the three suites this PR touches use them | STEP-4, D-13, AC-3.1 |
| Docs the map names | STEP-5 |

| Out | Home |
| --- | --- |
| Quit, the window's close, Sign out; the new `PendingNavigation` case | S18-03 |
| Holding a leave while a save is in flight; Promote's Done navigating only when still on Promote | S18-04 |
| Inline drafts; the Source page's metadata board entry | S18-02 |
| Sheets as entries that ask themselves; the Metadata fields page | S18-05 |
| Close project | S18-14 |
| The other suites that make temp folders moving to the trait | not planned: each moves when next touched |
| Any file under `macos/App/Features/CitationComposer` | not planned (working rule "The Citation composer is frozen") |

## 4. Current state

| Area | Where | Today |
| --- | --- | --- |
| Guard slot | `macos/App/Features/Workspace/WorkspaceNavigation.swift` `WorkspaceNavigation.leaveGuard`, `heldNavigation`, `hold(_:)`, `init(selectedSection:)` | One weak guard and one held `PendingNavigation`; the slot this PR replaces |
| Resume / cancel | same file, `resumeHeldNavigation()`, `cancelHeldNavigation()` | Perform or drop `heldNavigation`; the composer calls both |
| Guard protocol | same file, `WorkspaceLeaveGuard` | Composer, `PromoteModel`, `SourceTypePageModel` conform |
| Install | same file, `WorkspaceLeaveGuardInstall`, `View.workspaceLeaveGuard(_:)` | Sets `guard.navigation` and `navigation.leaveGuard` on appear, clears on disappear |
| Confirm helper | same file, `WorkspaceLeaveConfirm.binding`, `View.workspaceLeaveConfirm` | `pvConfirm` in danger tone; a nil write is Keep editing. Stays |
| Plain ask | same file, `WorkspaceLeaveAsk` | Only the Source type page uses it |
| Held step | `macos/App/DesignSystem/Components/Confirm/PVDiscardGate.swift` `PVDiscardGate` | `hold`, `discard()`, `keepEditing() -> Bool`; no Keep editing half |
| Discard copy | `macos/App/DesignSystem/Components/Confirm/PVConfirm.swift` `PVConfirmCopy.discardChanges`; `L10n.DesignSystem.formDialogDiscardTitle`, `formDialogDiscardMessage`, `formDialogDiscardConfirm`, `formDialogDiscardKeep` | The kit's one "Discard changes?" question; its message names nothing |
| Shape to copy | `macos/App/DesignSystem/Components/Toast/PVToastList.swift` `PVToastList` | Observable list, `add` returns an id, remove by id |
| Env value to copy | `macos/App/DesignSystem/Components/Panel/PVSheet.swift` `EnvironmentValues.pvSheetToasts` | Optional kit list in the environment, nil by default |
| Scene | `macos/App/App/ProvenenciaApp.swift` `ProvenenciaApp` | Holds `SignOutCoordinator`, `NavigationCoordinator`, `OmnibarFocusCoordinator` as `@State` and injects them |
| Workspace mount | `macos/App/Features/Onboarding/OnboardingView.swift` `body` → `WorkspaceView(model:projectDir:userID:)`; four previews; `macos/App/Features/Workspace/WorkspaceView.swift` `init` builds `WorkspaceNavigation()`, `.onDisappear` resets the coordinators; one preview | No way to hand the navigation a Scene-held object before the first body |
| Promote | `macos/App/Features/Promote/PromoteModel.swift` `PendingLeave`, `hasUnsavedWork` (no caller), `pendingLeave`, `leave()`, `keepPromoting()`, `WorkspaceLeaveGuard` extension; `PromoteFlow.swift` `pendingLeave`, `requestLeave(_:)`, `cancelLeave()`; `PromoteView.swift` `.workspaceLeaveGuard(model)`, `.workspaceLeaveConfirm` | Hand-written guard; `navigation` is set only by the install |
| Promote copy | `macos/App/Platform/L10n.swift` `L10n.Promote.leaveTitle`, `leaveDetail(rows:)`, `leaveConfirm`, `leaveCancel` | Page-own confirm copy |
| Source type page | `macos/App/Features/SourceTypes/SourceTypePageModel.swift` `pendingLeave`, `heldCopyLabel`, `open(copy:)` (reads `navigation?.heldNavigation`), `WorkspaceLeaveGuard` extension with `discardAndLeave()`, `keepEditing()`; `SourceTypePageView.swift` `.workspaceLeaveGuard(model)`, `.workspaceLeaveConfirm` | Hand-written guard; copy `.discardChanges` |
| Composer | `CitationComposerModel` `WorkspaceLeaveGuard` extension (`shouldHoldNavigation`, `discardLeaveChanges`, `keepEditingAfterLeave`); `CitationComposerView` `.workspaceLeaveGuard(model)` | Must keep compiling and behaving unchanged |
| Tests | `macos/ProvenenciaTests/WorkspaceNavigationTests.swift` `tempNavigationFile()`, `attachedNavigation(fileURL:)` (leave folders), `leaveGuardHoldsAndResumes`, `leaveGuardCancelKeepsPlace`, `leaveGuardDoesNotHoldIdenticalLocation`, `HoldGuard`, `WorkspaceLeaveGuardInstallTests` (3 tests) | Read `leaveGuard` / `heldNavigation` |
| Tests | `PromoteModelTests.swift` `leaveDetailCountsRows`, `leaveGuardAsksOnlyAfterAManualChange`; `PromoteFlowTests.swift` `leaveAsksOnlyAfterAManualChange` | Call `shouldHoldNavigation` / `requestLeave` |
| Tests | `SourceTypePageModelTests.swift` `deletingLeavesAndDropsTheRow` (reads `pendingLeave`), `leavingAsksOnlyWhileDirty`, `copyMadeWhileMoveHeldIsToastedOnKeepEditing` (hand-build a temp folder and attached navigation), `aSaveInFlightIsNotHeld` | Drive the old guard |
| Tests | `PVDiscardGateTests.swift` | Gate and sheet close rule |
| Scoping trait | `macos/ProvenenciaTests/HostedWindow.swift` `HostedWindowsTrait`, tested in `HostedWindowTests.swift` | Per-test scope through a task-local |

**Precedent.** `PVToastList` and `pvSheetToasts` (Spike 16, [#1017](https://github.com/Jake-Robins-Studios/provenencia/pull/1017)) are a kit list that features and the kit both write to, reached through an optional environment value: copy that shape for the list. `WorkspaceLeaveGuardInstall` is the appear/disappear install to copy for the entry modifier. `HostedWindowsTrait` and `HostedWindowTests` are the per-test scope and its tests to copy for temp folders.

## 5. Decisions

| ID | Decision | Why | Rejected |
| --- | --- | --- | --- |
| D-1 | The list and entry types are kit types in `PVUnsavedWork.swift` beside `PVDiscardGate`; they know strings and closures only. | Working rule "One list of unsaved work for the window"; `design-system-layers.md`. | — |
| D-2 | An entry is `.asked(PVUnsavedAsked)` or `.asksItself(ask:)`, each closure read live (§6 macOS). An asked entry's `state` is `.saving` while its save runs, else `.dirty` while it differs, else nil. An asks-itself `ask` returns true when it holds, and calls its reply only after returning. | Rule "An entry is asked by the check, or asks itself"; live reads let S18-02 entries change without re-adding. | Snapshotted values — go stale |
| D-3 | Every entry is added through `View.pvUnsavedWork(_:)`, the composer bridge included; it adds on appear and removes its own id on disappear, and a nil list adds nothing. Models build theirs in `unsavedEntry`, capturing `self` weakly. | One install, as `workspaceLeaveGuard` was; model tests add the same value by hand. | The bridge reading `navigation.leaveCheck.work` — a second route |
| D-4 | `PVDiscardGate.hold(_:onKeepEditing:)` (half defaults to nil); `keepEditingStep()` drops both and hands out the half once. `keepEditing() -> Bool` keeps its signature (the composer calls it) and drops both; a gate given a half is answered through `keepEditingStep()`, as its doc says. | Rule "Every way of leaving asks one check, which holds one step". | Changing `keepEditing()` — breaks a frozen file |
| D-5 | `ProvenenciaApp` holds the check as `@State` and injects it; `OnboardingView` reads it and passes it to `WorkspaceView`; the init signatures are in Codebase fit. `WorkspaceView` sets `\.pvUnsavedWork` to `leaveCheck.work`, and its `.onDisappear` calls `leaveCheck.reset()` beside the coordinator resets. | Rule "One list of unsaved work for the window" (the Scene, where S18-03's delegate reaches it); the navigation has the check before its first body. | Binding in `onAppear` — a first move can run unbound |
| D-6 | The check walks as the sketch in §6 macOS: asks-itself entries newest added first, each asked once per leave; then one confirm over the dirty asked entries; a `.saving` entry is not asked (as today). | Rule "Every way of leaving asks one check, which holds one step"; newest first puts a sheet (S18-05) before the place beneath it. | Holding on `.saving` — S18-04 |
| D-7 | A leave asked while one is held replaces it, and the walk starts again. | Today's `hold` replaces `heldNavigation` and asks the guard again. | Ignoring the second leave |
| D-8 | Discard discards the asked entries dirty at that moment, clears, then runs the step; Keep editing from the confirm clears, runs the half, then shows the first dirty asked entry; Keep editing from a reply or `cancelHeldNavigation()` shows nothing. With nothing held, each does nothing. | `pvConfirm` writes nil to its item after `onConfirm`; that write must not undo the Discard. Clearing first lets a step that leaves again start clean. | — |
| D-9 | `WorkspaceLeaveGuardInstall` keeps its name, API and parameter names, and adds the guard as an asks-itself entry whose `ask` calls `shouldHoldNavigation(_:)` with the check's `held`; `resumeHeldNavigation()` / `cancelHeldNavigation()` forward to `proceed()` / `keepEditing()`. The composer is `WorkspaceLeaveGuard`'s only conformer. | Rule "The composer and the metadata board are bridged, not changed". | — |
| D-10 | Promote's entry is saving while `isSaving`, dirty while `flow.manual` and at least one row is decided; label over decided rows; discard sets `manual` false; show does nothing. `leave()` (Cancel) closes record search and goes to the graph. `hasUnsavedWork` goes. | The page is the one on screen; a decision whose row left the proposal is nothing to lose. | — |
| D-11 | The Source type page's entry is saving while `isSaving`, dirty while `isDirty`; discard is `revertEdit()`; show does nothing. `open(copy:)` passes its copy-made toast as the leave's Keep editing half through `go(to:onKeepEditing:)`; `heldCopyLabel` goes. | The page reads no check state, and `show` keeps one meaning for S18-04. | Reading `leaveCheck.held` in the page |
| D-12 | The check's confirm uses a kit preset, `PVConfirmCopy.discardChanges(naming:)`: the kit's title and buttons, and one new message over `L10n.list` (Strings); prefix `workspace.leave`. Labels read mid-sentence, lower case. | One discard question for the window: the sheet's (S18-05) and the check's read alike; map: Promote takes the shared wording. | Workspace-own copy — a second set of the same words |
| D-13 | A scoping trait `.tempFolders` makes one root folder per test case, `provenencia-tests-<UUID>` under the temporary directory, at scope start, and removes it after the body, passing or throwing; the work is a plain `TempFolders.withRoot(_:)` the trait calls. `TempFolders.attachedNavigation(uuid:)` makes a navigation whose history file is under the root. | As `HostedWindowsTrait` scopes windows; three suites hand-build the navigation today. | `defer` at each call site |

**Rules this plan bends.** None.

## 6. Design

### Codebase fit

| New *(this PR adds)* | Kind | Closest existing | Why not reuse or extend it |
| --- | --- | --- | --- |
| `PVUnsavedWork` *(new)* `macos/App/DesignSystem/Components/Confirm/PVUnsavedWork.swift` | type (list) | `PVToastList` | Same shape; a toast list expires and draws, this one is asked |
| `PVUnsavedEntry`, `PVUnsavedState`, `PVUnsavedAsked`, `PVUnsavedReply` *(new)*, same file | types | `PVConfirmCopy`, `PVDiscardGate` | No kit type names a draft's state or a reply |
| `EnvironmentValues.pvUnsavedWork: PVUnsavedWork?` *(new)* | env value | `pvSheetToasts` | Same pattern, another list |
| `View.pvUnsavedWork(_ kind: PVUnsavedEntry.Kind)` *(new)* | modifier | `WorkspaceLeaveGuardInstall` | Kit-side, so S18-05's `pvSheet` can use it |
| `PVDiscardGate.hold(_:onKeepEditing:)`, `keepEditingStep()` *(new)* | func | `hold`, `keepEditing()` | Extends the type the rule names |
| `PVConfirmCopy.discardChanges(naming labels: [String])` *(new)* | func | `PVConfirmCopy.discardChanges` | Same question, with a message that names |
| `WorkspaceLeaveCheck` *(new)* `macos/App/Features/Workspace/WorkspaceLeaveCheck.swift`: `init(work: PVUnsavedWork = PVUnsavedWork())`, `work`, `isHolding`, `private(set) held: PendingNavigation?` (read by the bridge only), `ask: Ask?`, `hold(_:step:onKeepEditing:) -> Bool`, `proceed()`, `discard()`, `keepEditing()`, `reset()` | type | `WorkspaceNavigation.heldNavigation` + each page's pending leave | Replaces both |
| `WorkspaceLeaveCheck.Ask: Identifiable, Equatable` *(new)* `{ id: UUID, labels: [String] }` | type | `WorkspaceLeaveAsk` | Deleted; this one carries the labels |
| `WorkspaceNavigation.leaveCheck` *(new, `let`)*; `init(selectedSection: = .sources, leaveCheck: WorkspaceLeaveCheck = WorkspaceLeaveCheck())`; `go(to:onKeepEditing:)` (half defaults to nil) | property / func | `leaveGuard`, `go(to:)` | Replace them; existing `WorkspaceNavigation()` and `go(to:)` calls compile unchanged |
| `WorkspaceView.init(model:projectDir:userID:leaveCheck:)` | init | `init(model:projectDir:userID:)` | Gains the check |
| `PromoteModel.unsavedEntry`, `SourceTypePageModel.unsavedEntry: PVUnsavedAsked` *(new)* | property | their `WorkspaceLeaveGuard` extensions | Replace them |
| `L10n.DesignSystem.discardNamedMessage(_ list: String) -> String`; `L10n.Promote.unsavedDecisions(count: Int) -> String` (plural); `L10n.SourceTypes.unsavedChanges: LocalizedStringResource` *(new)* | keys | `L10n.Promote.leaveDetail(rows:)` | Promote's keys go |
| `TempFoldersTrait`, `TempFolders.current`, `TempFolders.withRoot(_:)`, `TempFolders.attachedNavigation(uuid:)` *(new)* `macos/ProvenenciaTests/TempFolders.swift` | test helper | `HostedWindowsTrait`; `WorkspaceNavigationTests.attachedNavigation(fileURL:)` | Moves the helper so three suites share it |
| `PVUnsavedWorkTests`, `WorkspaceLeaveCheckTests`, `TempFoldersTests` *(new)* | tests | `PVToastListTests`, `PVDiscardGateTests`, `HostedWindowTests` | New types |

**Builds on.** `PVDiscardGate` as the held step; the `PVToastList` shape; `PVConfirmCopy.discardChanges`; `workspaceLeaveConfirm` as the confirm; `L10n.list`; `WorkspaceLeaveGuardInstall` as the composer bridge.
**Deletes.** `WorkspaceNavigation.leaveGuard`, `heldNavigation`; `WorkspaceLeaveAsk`; `PromoteModel.PendingLeave`, `pendingLeave`, `hasUnsavedWork`, `keepPromoting()`, `PromoteModel: WorkspaceLeaveGuard`; `PromoteFlow.pendingLeave`, `requestLeave(_:)`, `cancelLeave()`; `SourceTypePageModel.pendingLeave`, `heldCopyLabel`, `discardAndLeave()`, `keepEditing()`, `SourceTypePageModel: WorkspaceLeaveGuard`; `.workspaceLeaveGuard` and `.workspaceLeaveConfirm` on `PromoteView` and `SourceTypePageView`; `L10n.Promote.leaveTitle`, `leaveDetail(rows:)`, `leaveConfirm`, `leaveCancel` and their keys `promote.leave.pageTitle`, `promote.leave.pageMessage`, `promote.leave.confirm`, `promote.leave.cancel`; tests `leaveDetailCountsRows`; `WorkspaceNavigationTests.tempNavigationFile()` and `attachedNavigation(fileURL:)` (moved, D-13).
**Next adds.** S18-02's inline draft is an `.asked` entry; S18-03 passes Quit's reply as the half and adds one `PendingNavigation` case; S18-04 makes `.saving` hold in the walk; S18-05's `pvSheet` adds `.asksItself` entries; S18-14 passes a close step.

### Reach

| New path or state | Destination | Checked |
| --- | --- | --- |
| Promote's and the Source type page's confirm is presented by `WorkspaceView`, an ancestor | `WorkspaceView` `.workspaceLeaveConfirm` | AC-1.8's move runs just after the Copy type sheet closes (`PVSheetClose` runs it in a `Task`); manual check 5 |
| A page unmounts while its question is up | `discard()` / `keepEditing()` | Entries re-read live; a removed one is skipped (T-4) |
| An asks-itself entry unmounts while it holds | the check stays held | The next leave replaces it (D-7, T-5) |
| The workspace unmounts while a leave is held | the Scene-held check | `reset()` drops the step and the half, unrun (D-5, T-4) |

### Scale

None — the list holds the entries of the one page on screen (one today, a handful after S18-02); no catalog read or write changes.

### Edges

- **Assumptions.** Entries are unique by id; the modifier removes only its own (T-2). `ask` calls its reply only after returning (D-2). `pvConfirm` writes nil to its item after `onConfirm` (`PVConfirm.swift`, `onCancel` and sheet dismissal), so Keep editing with nothing held does nothing (T-4). Each asks-itself entry is asked once per leave, so a walk ends (T-5).
- **Neighbors.** `go(to:)` with `location == currentLocation` still skips the check, as do `fallbackToSectionRoot()`, `replaceCurrent(with:)` and `attachProject` (T-6). A `.saving` entry alone: not held; beside a dirty one: the confirm names only the dirty one (T-3). Promote with `manual` and no decided row left: not dirty (T-8).
- **Removed inputs.** An entry removed between ask and answer is neither discarded nor shown (T-4).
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
// PVUnsavedWork.swift (new)
enum PVUnsavedState: Equatable { case dirty, saving }
struct PVUnsavedReply { let proceed: @MainActor () -> Void; let keepEditing: @MainActor () -> Void }
struct PVUnsavedAsked {
    let state: @MainActor () -> PVUnsavedState?
    let label: @MainActor () -> String
    let discard: @MainActor () -> Void
    let show: @MainActor () -> Void
}
struct PVUnsavedEntry: Identifiable {
    enum Kind { case asked(PVUnsavedAsked), asksItself(ask: @MainActor (PVUnsavedReply) -> Bool) }
    let id: UUID
    let kind: Kind
}
@MainActor @Observable final class PVUnsavedWork {
    private(set) var entries: [PVUnsavedEntry] = []   // add order
    @discardableResult func add(_ kind: PVUnsavedEntry.Kind) -> PVUnsavedEntry.ID
    func remove(_ id: PVUnsavedEntry.ID)              // unknown id: nothing
}

// WorkspaceLeaveCheck (new): the walk
hold(pending, step, half) -> Bool:
    held = pending; gate.hold(step, onKeepEditing: half); ask = nil
    queue = asks-itself entries, newest added first
    if walk() { return true }                 // waiting on an entry or the confirm
    clear(); return false                     // caller runs the step
walk() -> Bool:                               // true while waiting
    while let entry = queue.popFirst() { if entry.ask(reply) { return true } }
    labels = asked entries with state() == .dirty, in add order, label()
    if labels nonempty { ask = Ask(labels); return true }
    return false
proceed():  guard isHolding; if !walk() { let step = gate.discard(); clear(); step?() }
discard():  guard isHolding; dirty asked entries → discard(); let step = gate.discard(); clear(); step?()
keepEditing(showing: Bool): guard isHolding; first = first dirty asked entry; let half = gate.keepEditingStep(); clear(); half?(); if showing { first?.show() }
            // the confirm passes showing: true; a reply and cancelHeldNavigation() pass false
reset():    _ = gate.keepEditingStep(); clear()  // the half is not run
clear():    held = nil; ask = nil; queue = []
// reply = PVUnsavedReply(proceed: proceed, keepEditing: { keepEditing(showing: false) })
```

`WorkspaceNavigation.hold(_:)` calls `leaveCheck.hold(pending, step:, onKeepEditing:)` with the matching `performGo(to:)`, `performBack()`, `performForward()` or `performIndex(_:)` as the step.

| Building block | Component | Home | Notes |
| --- | --- | --- | --- |
| Leave confirm | `workspaceLeaveConfirm` → `pvConfirm`, danger | `WorkspaceView` `body` | `copy: { .discardChanges(naming: $0.labels) }`; `onDiscard: leaveCheck.discard`, `onKeepEditing: { leaveCheck.keepEditing(showing: true) }` |
| Composer confirm | unchanged | `CitationComposerView` | — |

`PromoteView` (gaining `@Environment(WorkspaceNavigation.self)`) and `SourceTypePageView` set `model.navigation = navigation` in `.onAppear`, as the install did, and add `.pvUnsavedWork(.asked(model.unsavedEntry))`. `OnboardingView` gains `@Environment(WorkspaceLeaveCheck.self)`. Its four previews and `WorkspaceView`'s preview inject `.environment(WorkspaceLeaveCheck())`.

States: nothing unsaved → no confirm. Accessibility: the kit confirm, as today.

### Strings

| Key | Value |
| --- | --- |
| `designSystem.discard.namedMessage` | This discards %@. |
| `promote.unsaved.decisions` | one: %lld Promote decision · other: %lld Promote decisions |
| `sourceTypes.unsaved.changes` | the changes to this Source type |

The title and buttons are the kit's: "Discard changes?", "Discard", "Keep editing". Removed: the four `promote.leave.*` keys. Old scope copy: none — the moves that ask are the same.

## 7. Steps

**STEP-1 — The gate's Keep editing half**
Files: `PVDiscardGate.swift`, `PVDiscardGateTests.swift`. Skill: `add-swift-test`.
Do: D-4.
Check: T-1 and the existing `PVDiscardGateTests` pass.

**STEP-2 — The kit list and the named discard copy**
Files: `macos/App/DesignSystem/Components/Confirm/PVUnsavedWork.swift` *(new)*, `PVConfirm.swift`, `L10n.swift`, `Localizable.xcstrings`, `macos/ProvenenciaTests/PVUnsavedWorkTests.swift` *(new)*. Skills: `add-ui-component`, `add-localized-string`.
Do: the types in §6 macOS, the env value (as `pvSheetToasts`), `pvUnsavedWork(_:)` (D-3), `PVConfirmCopy.discardChanges(naming:)` and its key (D-12).
Check: T-2 passes.

**STEP-3 — The check replaces the guard slot**
This step deletes the slot three pages use, so it builds only once all its parts are in; work them in this order and build at the end.
Files: `macos/App/Features/Workspace/WorkspaceLeaveCheck.swift` *(new)*, `WorkspaceNavigation.swift`, `ProvenenciaApp.swift`, `OnboardingView.swift`, `WorkspaceView.swift`, `PromoteModel.swift`, `PromoteFlow.swift`, `PromoteView.swift`, `SourceTypePageModel.swift`, `SourceTypePageView.swift`, `L10n.swift`, `Localizable.xcstrings`; tests `WorkspaceLeaveCheckTests.swift` *(new)*, `WorkspaceNavigationTests.swift`, `PromoteModelTests.swift`, `PromoteFlowTests.swift`, `SourceTypePageModelTests.swift`. Skills: `add-workspace-location`, `add-localized-string`, `add-swift-test`.
Do:
1. The check (§6 macOS sketch, D-6–D-8) and `WorkspaceNavigation`'s changes (Codebase fit, D-9); rewrite `WorkspaceLeaveGuardInstall` and the doc comments on it, on `WorkspaceLeaveGuard` and on `workspaceLeaveGuard(_:)`.
2. The Scene, `OnboardingView` and `WorkspaceView` (D-5), and the confirm (§6 macOS).
3. Promote (D-10) with `L10n.Promote.unsavedDecisions(count:)`; the Source type page (D-11) with `L10n.SourceTypes.unsavedChanges`; their Deletes.
4. The tests T-3 to T-9.
Check: `xcodebuild test` builds and T-3 to T-9 pass; `rg -n "\.leaveGuard\b|heldNavigation|WorkspaceLeaveAsk|requestLeave|cancelLeave|keepPromoting|discardAndLeave|heldCopyLabel|hasUnsavedWork|pendingLeave" macos` lists hits only under `macos/App/Features/CitationComposer` and in `CitationComposer*Tests.swift`.

**STEP-4 — Tests clean up their folders**
Files: `macos/ProvenenciaTests/TempFolders.swift` *(new)*, `TempFoldersTests.swift` *(new)*, `WorkspaceNavigationTests.swift`, `PromoteModelTests.swift`, `SourceTypePageModelTests.swift`. Skill: `add-swift-test`.
Do: D-13. Mark the three suites `.tempFolders` (`PromoteModelTests` keeps `.serialized`); their attached navigations come from `TempFolders.attachedNavigation(uuid:)`; `WorkspaceNavigationTests` keeps a private `tempNavigationFile()` only if a test needs a bare file, made under `TempFolders.current`.
Check: T-10 passes. Count `provenencia-tests-*`, `nav-history-*` and `type-page-*` under `$TMPDIR` before and after running the three suites: the first is 0 after, the others do not grow.

**STEP-5 — Docs**
Files: `docs/macos-client-patterns.md` ("Leave guard and row commits": the list, the check, the two entry kinds, the composer bridge); `.agents/skills/add-workspace-location/SKILL.md` (the unsaved-work bullet: pages add entries through `pvUnsavedWork`, and `workspaceLeaveGuard` is the composer's bridge); `.agents/skills/add-ui-component/SKILL.md` (a clause: unsaved work joins the window's list through `pvUnsavedWork`); `docs/promote-graph-alignment.md` ("Leaving": the leave check asks); `macos/App/DesignSystem/README.md` (sheet dismissal paragraph: the leave check asks before the navigation that follows; the Confirm row names `PVUnsavedWork.swift` and `discardChanges(naming:)`); `docs/ideas/multiple-windows-and-sync.md` item 4 (adds `WorkspaceLeaveCheck`); `completed.md`; `deployment-plan.md` (map row); this plan (status).
Do: per the Definition of done.
Check: `python3 scripts/check-guidance-names.py` and `python3 scripts/check-plan-docs.py docs/deployment-plan/spike-18/prs/S18-01-unsaved-work-list.md` pass.

Commits: one per behavior. The subject is one full imperative sentence that says what changed for the researcher, ending in a period, like the rest of `git log` ("Restore list scroll after the sort is applied."). No WIP commits.

## 8. Tests

| ID | Layer | File · test | Case: input → expected | Covers |
| --- | --- | --- | --- | --- |
| T-1 | Swift | `PVDiscardGateTests.swift` `keepEditingHandsOutTheHalfOnce` *(new)* | hold(step, onKeepEditing: half); `keepEditingStep()` → half, runs once; again → nil; `discard()` after → nil. No half → `keepEditingStep()` nil. Held with a half, `keepEditing()` → true, then `keepEditingStep()` → nil | D-4 |
| T-2 | Swift | `PVUnsavedWorkTests.swift` `addAndRemoveKeepOrder`; `modifierAddsOnAppearAndRemovesItsOwn` (`.hostedWindows`) *(new)* | add a, b, c; remove b → [a, c]; remove unknown → unchanged. Two hosted views with `pvUnsavedWork`; hide one → the other's entry stays; no list in the environment → nothing added | D-3 |
| T-3 | Swift | `WorkspaceLeaveCheckTests.swift` `nothingDirtyRunsAtOnce`, `discardMessageNamesEveryLabel` *(new)* | no entries → `hold` false, `isHolding` false; a `.saving` entry → false; `.saving` + `.dirty` → ask labels = the dirty one's. `PVConfirmCopy.discardChanges(naming: ["3 Promote decisions", "the changes to this Source type"])` in en → message "This discards 3 Promote decisions and the changes to this Source type."; `L10n.Promote.unsavedDecisions(count:)` 1 → "1 Promote decision", 3 → "3 Promote decisions" | D-6, D-12, AC-1.5, AC-1.7 |
| T-4 | Swift | same, `discardKeepEditingAndReset` *(new)* | dirty a, b → labels [a, b]; `discard()` → each discarded once, step once, `isHolding` false; then `keepEditing(showing: true)` → nothing. Again; `keepEditing(showing: true)` → half once, `show` on a only, step never. An entry removed before Discard → not discarded. Held, `reset()` → step and half never run, `isHolding` false | D-5, D-8, AC-1.2, AC-1.3 |
| T-5 | Swift | same, `asksItselfFirstNewestFirst` *(new)* | asks-itself x (added first), y, dirty z: y asked first and holds; `proceed()` → x asked once; x returns false → labels [z]. A reply's `keepEditing` → step dropped, no `show`. A second `hold` while held → the new step replaces, walk restarts | D-6, D-7 |
| T-6 | Swift | `WorkspaceNavigationTests.swift` `leaveCheckHoldsAndResumes`, `leaveCheckCancelKeepsPlace`, `leaveCheckDoesNotHoldIdenticalLocation`, `fallbackDoesNotAsk` *(rewritten / new)* | asks-itself entry returning true: `go(to: .sectionRoot(.metadata))` → place unchanged, `leaveCheck.isHolding`; `resumeHeldNavigation()` → metadata. Back held, `cancelHeldNavigation()` → place kept. Same location → not held. Dirty asked entry, `fallbackToSectionRoot()` → moves, no ask | D-9, AC-2.1, AC-2.2 |
| T-7 | Swift | `WorkspaceLeaveGuardInstallTests` `installAddsAnEntryAndRemovesIt`, `installLeavesAnotherEntryInPlace`, `confirmCancelKeepsEditing` *(rewritten)* | hosted `workspaceLeaveGuard(HoldGuard)` with `\.pvUnsavedWork` = `navigation.leaveCheck.work` → one asks-itself entry, `guard.navigation` set; hide → removed; a second install's entry survives. The binding test uses `WorkspaceLeaveCheck.Ask` | D-9 |
| T-8 | Swift | `PromoteModelTests.swift` `unsavedEntryAfterAManualChange` *(replaces `leaveGuardAsksOnlyAfterAManualChange`)*, `cancelAsksThenGoesToTheGraph` *(new)*; `PromoteFlowTests.swift` `manualOnlyAfterAChange` *(replaces `leaveAsksOnlyAfterAManualChange`, same three cases on `flow.manual`)* | load → `unsavedEntry.state()` nil; `setTarget` → `.dirty`, label "1 Promote decision"; rows reloaded without the decided one → nil. Entry added, attached navigation: `leave()` → `isHolding`, labels ["1 Promote decision"]; `discard()` → `currentLocation == entry.graphLocation` | D-10, AC-1.1, AC-1.6 |
| T-9 | Swift | `SourceTypePageModelTests.swift` `leavingAsksOnlyWhileDirty`, `copyMadeWhileMoveHeldIsToastedOnKeepEditing`, `aSaveInFlightIsNotHeld` *(rewritten)*; `deletingLeavesAndDropsTheRow` (its `pendingLeave` line goes) | Today's cases and expectations, through the entry and `leaveCheck.hold`/`discard()`/`keepEditing(showing: true)`; the copy toast comes from the half. The save test asserts `unsavedEntry.state()` `.dirty` → `.saving` while held → nil after | D-11, AC-1.4, AC-1.7, AC-1.8 |
| T-10 | Swift | `TempFoldersTests.swift` `rootIsRemovedAfterTheBody`, `rootIsRemovedWhenTheBodyThrows` *(new)* | `TempFolders.withRoot` around a body that writes a file under `TempFolders.current` → the root exists inside, is gone after; the same with a body that throws | D-13, AC-3.1 |

Must stay green: everything `scripts/check-pr.sh` runs. Most likely to break: `CitationComposerModelTests`, `SourceTypePageModelTests`, `PromoteModelTests`, `PromoteFlowTests`, `WorkspaceNavigationTests`.

## 9. Definition of done

```
- [ ] Every AC in §2 is true: test name or manual check line for each
- [ ] Every T-# in §8 exists and passes
- [ ] scripts/check-pr.sh prints check-pr: PASS (gofmt, go vet, go test, Xcode tests with no Swift warning, catalog and plan-doc checks)
- [ ] No Out line was implemented; no code outside §4 / §6 was refactored; git diff --stat shows no file under macos/App/Features/CitationComposer
- [ ] New user-facing copy is in L10n + Localizable.xcstrings; the four promote.leave.* keys are gone
- [ ] Sweep: each renamed or deleted name `rg`'d by its old, qualified name across `.agents/`, `.cursor/rules/`, `docs/*.md` and `L10n.swift` with no hit left; `scripts/check-guidance-names.py` passes (check-pr runs it)
- [ ] Every row of **Rules this plan bends** has the user's answer, and its rule is updated — none
- [ ] UI matches the brief inventory; no new kit primitive unless the brief marks it New — not gated; PVUnsavedWork draws nothing, and the working rule "One list of unsaved work for the window" names it
- [ ] Version bump as the header says (VERSION, core/version.go, MARKETING_VERSION together): the next patch over main
- [ ] This plan: Status → Landed in #N (date); a Landed note lists every difference from the plan
- [ ] deployment-plan.md: map row status; completed.md: one short paragraph of what shipped
- [ ] Brief moved to design/archive/ and design/README.md updated (if gated) — not gated
- [ ] Domain doc updated if a rule in docs/*.md changed: macos-client-patterns.md, promote-graph-alignment.md (STEP-5)
- [ ] PR description: what shipped, AC evidence, deviations, manual check
```

## 10. Manual check

1. Open a project with an Evidence graph of two Subjects. Open Promote on it, pick a different target on one row, click Sources in the sidebar: "Discard changes?" / "This discards 1 Promote decision." Keep editing: still on Promote, the pick kept. Click Sources again, Discard: the Sources list. (AC-1.1, AC-1.2, AC-1.3)
2. Back on Promote, pick targets on three rows, press Cancel in the footer: the confirm names "3 Promote decisions"; Discard opens the graph. (AC-1.6)
3. On Promote with no pick, press ⌘[: leaves at once. Pick one, press Done and at once ⌘[: leaves without asking (as today). (AC-1.5, AC-1.7)
4. Open a user Source type, edit its description, press ⌘[: "This discards the changes to this Source type." Discard: back; open the type again: the saved description. (AC-1.4)
5. Edit the description again, Copy type, confirm the copy sheet: the leave confirm appears over the page. Keep editing: still on the type, a toast says the copy was made. Copy again, Discard: the copy's page, no toast. (AC-1.8)
6. In the Citation composer, type in a citation field, press ⌘[: the composer's own "Leave with unsaved work?" confirm, unchanged. Keep editing stays; again, Discard leaves. With nothing typed, ⌘[ leaves at once. (AC-2.1, AC-2.2)

## 11. Risks and stop conditions

| Risk | Mitigation |
| --- | --- |
| The confirm from `WorkspaceView` is not presented while the Copy type sheet is still closing | Manual check 5; Stop condition below |
| The composer depends on `navigation.leaveGuard` | `rg leaveGuard macos/App/Features/CitationComposer` at the base finds only `.workspaceLeaveGuard(model)`; T-6 drives the bridge |

**Stop and report if:**

- A file under `macos/App/Features/CitationComposer` would have to change for the composer to compile or behave as today.
- Manual check 5 shows no confirm, or the copy's page opens without asking.
- A `CitationComposerModelTests` or `CitationComposerDepictionTests` test about leaving fails after STEP-3.
- `pvConfirm` writes its item nil before `onConfirm` runs (D-8 assumes the order).
- `ProvenenciaApp` cannot hold the check as `@State` and inject it with `.environment(leaveCheck)` on the `Window`'s content.

## 12. Open questions

None.

## 13. PR

**Title:** S18-01 — One list of unsaved work behind navigation
**Body:** objective in one sentence; what shipped against each US; AC evidence; deviations from the plan; manual check; `Plan: docs/deployment-plan/spike-18/prs/S18-01-unsaved-work-list.md`.
