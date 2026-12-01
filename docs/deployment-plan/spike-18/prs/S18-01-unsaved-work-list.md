# S18-01 — One list of unsaved work behind navigation

**Status:** Draft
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

The window gets one list of unsaved work and one leave check. Every navigation (`go(to:)`, Back, Forward, the history menu) asks the check, which holds the one held leave and asks each entry. Promote and the Source type page stop hand-writing their guards and add entries the check asks; the Citation composer joins, unchanged, as an entry that asks itself. This is the base S18-02 to S18-05 and S18-14 build on.

**Why now.** Audit H6: only navigation asks, and it asks one page through one weak slot. Quit, the window's close, Sign out, inline drafts, sheets and saves in flight cannot join that slot; they can join a list.

**What stays.** Navigation behaves as today: the same moves ask, the same answers do what they did, and a save in flight lets a leave through (S18-04 changes that). The composer's own confirm and copy are unchanged. Promote's and the Source type page's confirms take the shared wording.

## 2. User stories

**US-1.** As a researcher with Promote decisions or a Source type draft, when I click the sidebar or press ⌘[, I am asked once, in words that name what is unsaved, so that I do not lose work by accident.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-1.1 | Promote with 1 decided row; click Sources in the sidebar | The confirm: "Discard unsaved changes?" / "Leaving now discards 1 Promote decision." The place does not change |
| AC-1.2 | That confirm; Keep editing | Stays on Promote; the decision is kept; no move runs later |
| AC-1.3 | That confirm; Discard changes | The Sources list opens |
| AC-1.4 | Source type page, description edited; ⌘[ | The confirm names "the changes to this Source type"; Discard changes restores the saved description and goes back |
| AC-1.5 | Promote with no decision, or a clean Source type page; a sidebar click | Leaves at once |
| AC-1.6 | Promote with 3 decisions; Cancel in the footer | The confirm names "3 Promote decisions"; Discard changes opens the graph |
| AC-1.7 | A save in flight on either page (Promote's Done, the Source type's Save); a sidebar click | Leaves at once, as today |
| AC-1.8 | Source type page with a dirty draft; Copy type, then confirm the copy | The confirm asks; Keep editing stays and toasts that the copy was made; Discard changes opens the copy and toasts nothing |

**US-2.** As a researcher with a Citation draft, when I leave, the composer asks its own question as it does today.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-2.1 | Composer with a dirty citation field; Back | The composer's own "Leave with unsaved work?" confirm; Discard leaves; Keep editing stays |
| AC-2.2 | Composer with nothing unsaved; Back | Leaves at once |

**US-3.** As a contributor, the navigation tests leave no temporary folders behind.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-3.1 | Run `WorkspaceNavigationTests` | No `nav-history-*` folder remains under the temporary directory from that run |

## 3. Scope

| In | Covered by |
| --- | --- |
| Kit list of unsaved work, its entry types, its environment value and install modifier (rule "One list of unsaved work for the window") | STEP-2, D-1–D-3 |
| `PVDiscardGate`'s optional Keep editing half (rule "Every way of leaving asks one check, which holds one step") | STEP-1, D-4 |
| `WorkspaceLeaveCheck`, held at the Scene; `WorkspaceNavigation` asks it; `heldNavigation` and `leaveGuard` go; resume and cancel forward | STEP-3, STEP-4, D-5–D-9 |
| The one confirm in `WorkspaceView`, its sentence through `L10n.list` | STEP-4, AC-1.1 |
| Promote adds an entry; its guard, pending leave and copy go | STEP-5, AC-1.1–1.3, AC-1.6 |
| The Source type page adds an entry (state from its `isSaving`); its guard goes | STEP-6, AC-1.4, AC-1.8 |
| The composer joins as an entry that asks itself, through `WorkspaceLeaveGuardInstall`; no composer file changes | STEP-3, AC-2.1 |
| `WorkspaceNavigationTests` remove their temp folders | STEP-7, AC-3.1 |
| Docs the map names | STEP-8 |

| Out | Home |
| --- | --- |
| Quit, the window's close, Sign out; the new `PendingNavigation` case | S18-03 |
| Holding a leave while a save is in flight; Promote's Done navigating only when still on Promote | S18-04 |
| Inline drafts; the Source page's metadata board entry | S18-02 |
| Sheets as entries that ask themselves; the Metadata fields page | S18-05 |
| Close project | S18-14 |
| Other test suites' temp folders (`SourceTypePageModelTests` and 14 more) moving to the trait | not planned: each moves when next touched |
| Any file under `macos/App/Features/CitationComposer` | not planned (working rule "The Citation composer is frozen") |

## 4. Current state

| Area | Where | Today |
| --- | --- | --- |
| Guard slot | `macos/App/Features/Workspace/WorkspaceNavigation.swift` `WorkspaceNavigation.leaveGuard`, `heldNavigation`, `hold(_:)` | One weak guard and one held `PendingNavigation`; the slot this PR replaces |
| Resume / cancel | same file, `resumeHeldNavigation()`, `cancelHeldNavigation()` | Perform or drop `heldNavigation`; the composer calls both |
| Guard protocol | same file, `WorkspaceLeaveGuard` | Composer, `PromoteModel`, `SourceTypePageModel` conform |
| Install | same file, `WorkspaceLeaveGuardInstall`, `View.workspaceLeaveGuard(_:)` | Sets `guard.navigation` and `navigation.leaveGuard` on appear, clears on disappear |
| Confirm helper | same file, `WorkspaceLeaveConfirm.binding`, `View.workspaceLeaveConfirm` | `pvConfirm` in danger tone; a nil write is Keep editing. Stays |
| Plain ask | same file, `WorkspaceLeaveAsk` | Only the Source type page uses it |
| Held step | `macos/App/DesignSystem/Components/Confirm/PVDiscardGate.swift` `PVDiscardGate` | `hold`, `discard()`, `keepEditing() -> Bool`; no Keep editing half |
| Shape to copy | `macos/App/DesignSystem/Components/Toast/PVToastList.swift` `PVToastList` | Observable list, `add` returns an id, remove by id |
| Env value to copy | `macos/App/DesignSystem/Components/Panel/PVSheet.swift` `EnvironmentValues.pvSheetToasts` | Optional kit list in the environment, nil by default |
| Scene | `macos/App/App/ProvenenciaApp.swift` `ProvenenciaApp` | Holds `SignOutCoordinator`, `NavigationCoordinator`, `OmnibarFocusCoordinator` as `@State` and injects them |
| Workspace mount | `macos/App/Features/Onboarding/OnboardingView.swift` `body` → `WorkspaceView(model:projectDir:userID:)`; `macos/App/Features/Workspace/WorkspaceView.swift` `init` builds `WorkspaceNavigation()` | No way to hand the navigation a Scene-held object before the first body |
| Promote | `macos/App/Features/Promote/PromoteModel.swift` `PendingLeave`, `pendingLeave`, `leave()`, `keepPromoting()`, `WorkspaceLeaveGuard` extension; `PromoteFlow.swift` `pendingLeave`, `requestLeave(_:)`, `cancelLeave()`; `PromoteView.swift` `.workspaceLeaveGuard(model)`, `.workspaceLeaveConfirm` | Hand-written guard; `navigation` is set only by the install |
| Promote copy | `macos/App/Platform/L10n.swift` `L10n.Promote.leaveTitle`, `leaveDetail(rows:)`, `leaveConfirm`, `leaveCancel` | Page-own confirm copy |
| Source type page | `macos/App/Features/SourceTypes/SourceTypePageModel.swift` `pendingLeave`, `open(copy:)` (reads `navigation?.heldNavigation`), `WorkspaceLeaveGuard` extension with `discardAndLeave()`, `keepEditing()`; `SourceTypePageView.swift` `.workspaceLeaveGuard(model)`, `.workspaceLeaveConfirm` | Hand-written guard; copy `.discardChanges` |
| Composer | `CitationComposerModel` `WorkspaceLeaveGuard` extension (`shouldHoldNavigation`, `discardLeaveChanges`, `keepEditingAfterLeave`); `CitationComposerView` `.workspaceLeaveGuard(model)` | Must keep compiling and behaving unchanged |
| Tests | `macos/ProvenenciaTests/WorkspaceNavigationTests.swift` `leaveGuardHoldsAndResumes`, `leaveGuardCancelKeepsPlace`, `leaveGuardDoesNotHoldIdenticalLocation`, `HoldGuard`, `WorkspaceLeaveGuardInstallTests` (3 tests); `tempNavigationFile()`, `attachedNavigation()` leave folders | Read `leaveGuard` / `heldNavigation` |
| Tests | `PromoteModelTests.swift` `leaveDetailCountsRows`, `leaveGuardAsksOnlyAfterAManualChange`; `SourceTypePageModelTests.swift` `leavingAsksOnlyWhileDirty` and `copyMadeWhileMoveHeldIsToastedOnKeepEditing` | Drive the old guards |
| Tests | `PVDiscardGateTests.swift` | Gate and sheet close rule |
| Scoping trait | `macos/ProvenenciaTests/HostedWindow.swift` `HostedWindowsTrait` | Per-test scope through a task-local; the shape for the temp-folder trait |

**Precedent.** `PVToastList` and `pvSheetToasts` (Spike 16, [#1017](https://github.com/Jake-Robins-Studios/provenencia/pull/1017)) are a kit list that features and the kit both write to, reached through an optional environment value: copy that shape for the list. `WorkspaceLeaveGuardInstall` is the appear/disappear install to copy for the entry modifier. `HostedWindowsTrait` is the per-test scope to copy for temp folders.

## 5. Decisions

| ID | Decision | Why | Rejected |
| --- | --- | --- | --- |
| D-1 | The list and entry types are kit types in `macos/App/DesignSystem/Components/Confirm/PVUnsavedWork.swift` *(new)*; they know strings and closures only. | Working rule "One list of unsaved work for the window"; `design-system-layers.md`. | — |
| D-2 | An entry is `.asked(PVUnsavedAsked)` or `.asksItself(ask:)`. Asked: `state` (nil, `.dirty`, `.saving`), `label`, `discard`, `show`, each read live. Asks itself: `ask(PVUnsavedReply) -> Bool`, true when it holds; it later calls the reply's `proceed` or `keepEditing`, never before returning. | Rule "An entry is asked by the check, or asks itself"; live reads let S18-02 entries change without re-adding. | Snapshotted entry values — go stale |
| D-3 | Pages add entries only through `View.pvUnsavedWork(_:)`, which adds on appear and removes its own id on disappear; nil list in the environment adds nothing. Models build their entry in `unsavedEntry`, capturing `self` weakly. | One install, as `workspaceLeaveGuard` was; model tests add the same value by hand. | Each view adding by hand |
| D-4 | `PVDiscardGate.hold(_:onKeepEditing:)`, second argument defaulting to nil; `keepEditingStep()` drops the step and hands out the half once. `keepEditing() -> Bool` keeps its signature (the composer calls it). | Rule "Every way of leaving asks one check, which holds one step" (S18-03 replies false through it). | Changing `keepEditing()` — breaks a frozen file |
| D-5 | `WorkspaceLeaveCheck` (`Features/Workspace`) owns the list (`work`) and holds the leave in a `PVDiscardGate`. `ProvenenciaApp` holds it as `@State` and injects it; `OnboardingView` reads it and passes it to `WorkspaceView`, whose `init` builds `WorkspaceNavigation(leaveCheck:)`; `WorkspaceView` sets `\.pvUnsavedWork` to `leaveCheck.work`. `WorkspaceNavigation()`'s default builds a private check. | Rule "One list of unsaved work for the window" (Scene, where S18-03's delegate reaches it); the navigation gets the check before its first body; the subtree's list is always the navigation's. | Binding in `onAppear` — a first move can run unbound |
| D-6 | `hold(_ pending:, step:) -> Bool` order: each asks-itself entry, newest added first; then one confirm over the asked entries whose state is `.dirty`; else false, and the caller runs the step. A `.saving` entry is not asked (as today). | Rule "Every way of leaving asks one check, which holds one step"; newest-first puts a sheet (S18-05) before the place beneath it. | Holding on `.saving` — S18-04 |
| D-7 | A leave asked while one is held replaces it and the ask starts again. | Today's `hold` replaces `heldNavigation` and asks the guard again. | Ignoring the second leave |
| D-8 | Discard changes discards every asked entry that is dirty at that moment, clears the check's state, then runs the step. Keep editing runs the half, clears, and calls `show` on the first dirty asked entry; from an asks-itself reply or `cancelHeldNavigation()` it shows nothing. Both do nothing when nothing is held. | `pvConfirm` writes nil after `onConfirm` runs; that write must not undo the Discard. State is cleared before the step, so a step that leaves again starts clean. | — |
| D-9 | `WorkspaceLeaveGuardInstall` keeps its name and API and adds the guard as an asks-itself entry: `ask` calls `shouldHoldNavigation(leaveCheck.held)`; the guard's later `resumeHeldNavigation()` / `cancelHeldNavigation()` forward to the check's `proceed()` / `keepEditing()`. `WorkspaceLeaveGuard`'s only conformer is the composer. | Rule "The composer and the metadata board are bridged, not changed". | — |
| D-10 | Promote's entry: dirty while `flow.manual`, saving while `flow.saving`; label `L10n.Promote.unsavedDecisions(count:)` over decided rows; discard sets `manual` false; show does nothing. `leave()` (Cancel) only closes record search and goes to the graph. | Promote's page is the one on screen; Cancel's ask now comes from the check. | — |
| D-11 | The Source type page's entry: saving while `isSaving`, dirty while `isDirty`; label `L10n.SourceTypes.unsavedChanges`; discard is `revertEdit()` and clears `heldCopyLabel`; show is `keepEditing()`, which toasts a held copy. `open(copy:)` reads `navigation?.leaveCheck.held`. | Keeps AC-1.8's toast on the one Keep editing that shows this page. | A Keep editing callback on the check — one caller |
| D-12 | One confirm copy for the check: title "Discard unsaved changes?", message "Leaving now discards %@." over `L10n.list(labels)`, buttons "Discard changes" / "Keep editing"; prefix `workspace.leave`. Labels read mid-sentence, lower case. | Rule "Every way of leaving asks one check, which holds one step" (`L10n.list`); map: Promote takes the shared wording. | Promote's own sentence about re-proposing — page-specific |
| D-13 | Temp folders: a scoping trait `.tempFolders` gives each test case a task-local root and removes it after the body; `tempNavigationFile()` makes its folder under it; `WorkspaceNavigationTests` is marked with it. | As `HostedWindowsTrait` scopes windows; one place, passing or throwing. | `defer` at 52 call sites |

**Rules this plan bends.** None.

## 6. Design

### Codebase fit

| New *(this PR adds)* | Kind | Closest existing | Why not reuse or extend it |
| --- | --- | --- | --- |
| `PVUnsavedWork` *(new)* `macos/App/DesignSystem/Components/Confirm/PVUnsavedWork.swift` | type (list) | `PVToastList` | Same shape; a toast list expires and draws, this one is asked |
| `PVUnsavedEntry`, `PVUnsavedState`, `PVUnsavedAsked`, `PVUnsavedReply` *(new)*, same file | types | `PVConfirmCopy`, `PVDiscardGate` | No kit type names a draft's state or a reply |
| `EnvironmentValues.pvUnsavedWork: PVUnsavedWork?` *(new)* | env value | `pvSheetToasts` | Same pattern, another list |
| `View.pvUnsavedWork(_:)` *(new)* | modifier | `WorkspaceLeaveGuardInstall` | That one is feature-side and sets a slot; this one is kit-side so S18-05's `pvSheet` can use it |
| `PVDiscardGate.hold(_:onKeepEditing:)`, `keepEditingStep()` *(new)* | func | `PVDiscardGate.hold`, `keepEditing()` | Extends the type the rule names |
| `WorkspaceLeaveCheck` *(new)* `macos/App/Features/Workspace/WorkspaceLeaveCheck.swift`: `work`, `held: PendingNavigation?`, `ask: Ask?`, `hold(_:step:)`, `proceed()`, `discard()`, `keepEditing()` | type | `WorkspaceNavigation.heldNavigation` + each page's pending leave | Replaces both |
| `WorkspaceLeaveCheck.Ask` *(new)* `{ id: UUID, labels: [String] }` | type | `WorkspaceLeaveAsk` | Deleted; the check's ask carries the labels |
| `WorkspaceNavigation.leaveCheck` *(new)*, `init(selectedSection:leaveCheck:)` | property | `leaveGuard` | Replaces it |
| `PromoteModel.unsavedEntry`, `SourceTypePageModel.unsavedEntry` *(new)* | property | their `WorkspaceLeaveGuard` extensions | Replace them |
| `L10n.Workspace.leaveTitle`, `leaveMessage(_:)`, `leaveDiscard`, `leaveKeepEditing`; `L10n.Promote.unsavedDecisions(count:)` (plural); `L10n.SourceTypes.unsavedChanges` *(new)* | keys | `L10n.Promote.leaveTitle`, `L10n.CitationComposer.leaveTitle` | Promote's go; the composer's are frozen |
| `TempFoldersTrait`, `TempFolders.current` *(new)* `macos/ProvenenciaTests/TempFolders.swift` | test helper | `HostedWindowsTrait` | Another resource, same scope shape |
| `PVUnsavedWorkTests`, `WorkspaceLeaveCheckTests` *(new)* | tests | `PVToastListTests`, `PVDiscardGateTests` | New types |

**Builds on.** `PVDiscardGate` as the held step; the `PVToastList` shape; `workspaceLeaveConfirm` as the confirm; `L10n.list`; `WorkspaceLeaveGuardInstall` as the composer bridge.
**Deletes.** `WorkspaceNavigation.leaveGuard`, `heldNavigation`; `WorkspaceLeaveAsk`; `PromoteModel.PendingLeave`, `pendingLeave`, `keepPromoting()`, `PromoteModel: WorkspaceLeaveGuard`; `PromoteFlow.pendingLeave`, `requestLeave(_:)`, `cancelLeave()`; `SourceTypePageModel.pendingLeave`, `discardAndLeave()`, `SourceTypePageModel: WorkspaceLeaveGuard`; `.workspaceLeaveGuard` and `.workspaceLeaveConfirm` on `PromoteView` and `SourceTypePageView`; `L10n.Promote.leaveTitle`, `leaveDetail(rows:)`, `leaveConfirm`, `leaveCancel` and their four catalog keys (`promote.leave.pageTitle`, `promote.leave.pageMessage`, `promote.leave.confirm`, `promote.leave.cancel`); test `leaveDetailCountsRows`; `HoldGuard`-based tests that read `leaveGuard` (rewritten, T-6, T-7).
**Next adds.** S18-02's inline draft adds `.asked` entries through `pvUnsavedWork`; S18-03 calls `hold` with a step and an `onKeepEditing` half and one new `PendingNavigation` case; S18-04 makes `.saving` hold in `hold`; S18-05's `pvSheet` adds `.asksItself` entries; S18-14 passes a close step.

### Reach

| New path or state | Destination | Checked |
| --- | --- | --- |
| Promote's and the Source type page's confirm is presented by `WorkspaceView`, an ancestor, not by the page | `WorkspaceView` `.workspaceLeaveConfirm` | AC-1.8's move comes right after the Copy type sheet closes (`PVSheetClose` runs it in a `Task`); the manual check runs it |
| A page unmounts while its entry's question is up | `WorkspaceLeaveCheck.discard()` / `keepEditing()` | Re-reads entries live; a removed entry is skipped; T-4 |
| An asks-itself entry unmounts while it holds | check stays held | The next leave replaces it (D-7); T-5 |

### Scale

None — the list holds the entries of the one page on screen (one today, a handful after S18-02); no catalog read or write changes.

### Edges

- **Assumptions.** Entries are unique by id; the install removes only its own (T-2). `ask` does not call its reply before returning (D-2). `pvConfirm` writes nil to the item after `onConfirm` (`PVConfirm.swift` `onCancel` / sheet dismissal): Keep editing with nothing held is a no-op (T-4).
- **Neighbors.** Same location: `go(to:)` with `location == currentLocation` still skips the check (T-6). `fallbackToSectionRoot()`, `replaceCurrent(with:)`, `attachProject` still skip it (T-6). A `.saving` entry with nothing dirty: not held (T-3). A `.saving` entry beside a dirty one: the confirm names only the dirty one (T-3).
- **Removed inputs.** An entry removed between ask and answer contributes nothing to discard or show (T-4).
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
// macos/App/DesignSystem/Components/Confirm/PVUnsavedWork.swift (new)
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
```

| Building block | Component | Home | Notes |
| --- | --- | --- | --- |
| Leave confirm | `workspaceLeaveConfirm` → `pvConfirm`, danger | `WorkspaceView` `body` | Copy D-12; prefix `workspace.leave`; `onDiscard: leaveCheck.discard`, `onKeepEditing: leaveCheck.keepEditing` |
| Composer confirm | unchanged | `CitationComposerView` | — |

`PromoteView` and `SourceTypePageView` set `model.navigation = navigation` in `.onAppear` (the install did) and add `.pvUnsavedWork(.asked(model.unsavedEntry))`. `PromoteView` gains `@Environment(WorkspaceNavigation.self)`. The previews of `OnboardingView` and `WorkspaceView` inject `.environment(WorkspaceLeaveCheck())`.

States: nothing unsaved → no confirm. Accessibility: the confirm is the kit's, as today.

### Strings

| Key | Value |
| --- | --- |
| `workspace.leave.title` | Discard unsaved changes? |
| `workspace.leave.message` | Leaving now discards %@. |
| `workspace.leave.discard` | Discard changes |
| `workspace.leave.keepEditing` | Keep editing |
| `promote.unsaved.decisions` | one: %lld Promote decision · other: %lld Promote decisions |
| `sourceTypes.unsaved.changes` | the changes to this Source type |

Removed: the four `promote.leave.*` keys (Deletes). Old scope copy: none — the moves that ask are the same.

## 7. Steps

**STEP-1 — The gate's Keep editing half**
Files: `PVDiscardGate.swift`, `PVDiscardGateTests.swift`. Skill: `add-swift-test`.
Do: D-4.
Check: T-1 passes; existing `PVDiscardGateTests` pass.

**STEP-2 — The kit list**
Files: `macos/App/DesignSystem/Components/Confirm/PVUnsavedWork.swift` *(new)*, `PVUnsavedWorkTests.swift` *(new)*. Skill: `add-ui-component`.
Do: the types in §6 macOS, the env value (as `pvSheetToasts`), and `pvUnsavedWork(_:)` (D-3).
Check: T-2 passes.

**STEP-3 — The check, and navigation asks it**
Files: `macos/App/Features/Workspace/WorkspaceLeaveCheck.swift` *(new)*, `WorkspaceNavigation.swift`, `WorkspaceLeaveCheckTests.swift` *(new)*, `WorkspaceNavigationTests.swift`. Skill: `add-workspace-location`.
Do: D-5–D-9. `hold(_:)` in `WorkspaceNavigation` calls `leaveCheck.hold(pending, step:)` with the matching `performGo(to:)`, `performBack()`, `performForward()` or `performIndex(_:)` call; `resumeHeldNavigation()` → `leaveCheck.proceed()`, `cancelHeldNavigation()` → `leaveCheck.keepEditing()`. Delete `leaveGuard`, `heldNavigation`, `WorkspaceLeaveAsk`. Rewrite `WorkspaceLeaveGuardInstall` (D-9) and its doc comments. Rewrite the three `leaveGuard…` tests and `WorkspaceLeaveGuardInstallTests` (T-6, T-7). Promote and the Source type page do not compile yet; do STEP-4 to STEP-6 before building.
Check: builds after STEP-6.

**STEP-4 — The Scene holds the check; the workspace draws its confirm**
Files: `ProvenenciaApp.swift`, `OnboardingView.swift`, `WorkspaceView.swift`, `L10n.swift`, `Localizable.xcstrings`. Skill: `add-localized-string`.
Do: D-5, D-12; the four `L10n.Workspace` keys; previews inject a check.
Check: builds after STEP-6.

**STEP-5 — Promote adds an entry**
Files: `PromoteModel.swift`, `PromoteFlow.swift`, `PromoteView.swift`, `L10n.swift`, `Localizable.xcstrings`, `PromoteModelTests.swift`. Skill: `add-localized-string`.
Do: D-10; the Deletes for Promote; `L10n.Promote.unsavedDecisions(count:)`.
Check: builds after STEP-6.

**STEP-6 — The Source type page adds an entry**
Files: `SourceTypePageModel.swift`, `SourceTypePageView.swift`, `L10n.swift`, `Localizable.xcstrings`, `SourceTypePageModelTests.swift`.
Do: D-11; the Deletes for the page; `L10n.SourceTypes.unsavedChanges`. Rewrite `leavingAsksOnlyWhileDirty` and `copyMadeWhileMoveHeldIsToastedOnKeepEditing` (T-9) against `navigation.leaveCheck`, adding the model's `unsavedEntry` to `navigation.leaveCheck.work`.
Check: `xcodebuild test` builds; T-3–T-10 pass; `rg -n "leaveGuard\b|heldNavigation|WorkspaceLeaveAsk|PendingLeave|requestLeave|cancelLeave|keepPromoting|discardAndLeave" macos` finds only `WorkspaceLeaveGuard`, `.workspaceLeaveGuard` and the composer's own `PendingLeave`.

**STEP-7 — Navigation tests clean up**
Files: `macos/ProvenenciaTests/TempFolders.swift` *(new)*, `WorkspaceNavigationTests.swift`. Skill: `add-swift-test`.
Do: D-13.
Check: T-11 passes; after a run, `ls $TMPDIR | rg nav-history` lists nothing new.

**STEP-8 — Docs**
Files: `docs/macos-client-patterns.md` ("Leave guard and row commits": the list, the check, the two entry kinds, the composer bridge); `.agents/skills/add-workspace-location/SKILL.md` (the leave-guard bullet: pages add entries through `pvUnsavedWork`; `workspaceLeaveGuard` is the composer's bridge); `.agents/skills/add-ui-component/SKILL.md` (one clause: unsaved work joins through `pvUnsavedWork`); `docs/promote-graph-alignment.md` ("Leaving": the leave check); `macos/App/DesignSystem/README.md` (sheet dismissal paragraph: the leave check asks before the navigation that follows; the Confirm row names `PVUnsavedWork.swift`); `docs/ideas/multiple-windows-and-sync.md` item 4 (adds `WorkspaceLeaveCheck`); `completed.md`; `deployment-plan.md` (map row); this plan (status).
Do: per the Definition of done.
Check: `python3 scripts/check-guidance-names.py` and `python3 scripts/check-plan-docs.py docs/deployment-plan/spike-18/prs/S18-01-unsaved-work-list.md` pass.

Commits: one per behavior. The subject is one full imperative sentence that says what changed for the researcher, ending in a period, like the rest of `git log` ("Restore list scroll after the sort is applied."). No WIP commits.

## 8. Tests

| ID | Layer | File · test | Case: input → expected | Covers |
| --- | --- | --- | --- | --- |
| T-1 | Swift | `PVDiscardGateTests.swift` `keepEditingHandsOutTheHalfOnce` *(new)* | hold(step, onKeepEditing: half); `keepEditingStep()` → half, runs once; again → nil; `discard()` after → nil. Hold without half → `keepEditingStep()` nil | D-4 |
| T-2 | Swift | `PVUnsavedWorkTests.swift` `addAndRemoveKeepOrder` *(new)*; `modifierAddsOnAppearAndRemovesItsOwn` *(new, `.hostedWindows`)* | add a, b, c; remove b → [a, c]; remove unknown → unchanged. Two hosted views with `pvUnsavedWork`; hide one → the other's entry stays | D-3 |
| T-3 | Swift | `WorkspaceLeaveCheckTests.swift` `nothingDirtyRunsAtOnce` *(new)* | no entries → `hold` false; one `.saving` entry → false; `.saving` + `.dirty` → ask labels = the dirty one's only | D-6, AC-1.5, AC-1.7 |
| T-4 | Swift | same, `discardAndKeepEditing` *(new)* | dirty a, b → ask labels [a, b]; `discard()` → both discarded once, step once, `held` nil; then `keepEditing()` → nothing. Again; `keepEditing()` → half once, `show` on a only, step never. An entry removed before Discard → not discarded | D-8, AC-1.2, AC-1.3 |
| T-5 | Swift | same, `asksItselfFirstNewestFirst` *(new)* | asks-itself x (added first), y (added second), dirty z: y asked first; y holds; `proceed` → x asked; x returns false → ask labels [z]. `keepEditing` reply → step dropped, no `show`. A second `hold` while held → new step replaces, ask restarts | D-6, D-7 |
| T-6 | Swift | `WorkspaceNavigationTests.swift` `leaveCheckHoldsAndResumes`, `leaveCheckCancelKeepsPlace`, `leaveCheckDoesNotHoldIdenticalLocation`, `fallbackDoesNotAsk` *(rewritten / new)* | asks-itself entry returning true: `go(to: metadata)` → place unchanged, `leaveCheck.held == .location(.sectionRoot(.metadata))`; `resumeHeldNavigation()` → metadata, held nil. Back held, cancel → place kept. Same location → not held. `fallbackToSectionRoot()` with a dirty entry → moves, no ask | D-9, AC-2.1, AC-2.2 |
| T-7 | Swift | `WorkspaceLeaveGuardInstallTests` `installAddsAnEntryAndRemovesIt`, `installLeavesAnotherEntryInPlace`, `confirmCancelKeepsEditing` *(rewritten)* | hosted `workspaceLeaveGuard(HoldGuard)` with `\.pvUnsavedWork` = `navigation.leaveCheck.work` → one asks-itself entry, `guard.navigation` set; hide → removed; a second install's entry survives. The binding test uses `WorkspaceLeaveCheck.Ask` | D-9 |
| T-8 | Swift | `PromoteModelTests.swift` `unsavedEntryAfterAManualChange` *(replaces `leaveGuardAsksOnlyAfterAManualChange`)*; `cancelAsksThenGoesToTheGraph` *(new)* | load → `unsavedEntry.state()` nil; `setTarget` → `.dirty`, label "1 Promote decision". With the entry added and an attached navigation: `leave()` → held, ask labels ["1 Promote decision"]; `leaveCheck.discard()` → `currentLocation == entry.graphLocation` | D-10, AC-1.1, AC-1.6 |
| T-9 | Swift | `SourceTypePageModelTests.swift` `leavingAsksOnlyWhileDirty` and `copyMadeWhileMoveHeldIsToastedOnKeepEditing` *(rewritten)* | Same cases and expectations as today, through `leaveCheck.hold`/`discard()`/`keepEditing()`; temp folders removed with `defer` | D-11, AC-1.4, AC-1.8 |
| T-10 | Swift | `WorkspaceLeaveCheckTests.swift` `messageNamesEveryLabel` *(new)* | `L10n.Workspace.leaveMessage(L10n.list(["3 Promote decisions", "the changes to this Source type"], locale: en_US))` → "Leaving now discards 3 Promote decisions and the changes to this Source type."; `L10n.Promote.unsavedDecisions(count: 1)` → "1 Promote decision", `3` → "3 Promote decisions" | D-12 |
| T-11 | Swift | `WorkspaceNavigationTests.swift` `tempFoldersAreRemoved` *(new)* | the trait's root exists inside the test; `TempFoldersTrait().provideScope` around a body that makes a file → root gone after, also when the body throws | D-13, AC-3.1 |

Must stay green: everything `scripts/check-pr.sh` runs. Most likely to break: `CitationComposerModelTests` (the guard it conforms to), `SourceTypePageModelTests`, `PromoteModelTests`, `WorkspaceNavigationTests`.

## 9. Definition of done

```
- [ ] Every AC in §2 is true: test name or manual check line for each
- [ ] Every T-# in §8 exists and passes
- [ ] scripts/check-pr.sh prints check-pr: PASS (gofmt, go vet, go test, Xcode tests with no Swift warning, catalog and plan-doc checks)
- [ ] No Out line was implemented; no code outside §4 / §6 was refactored; git diff --stat shows no file under macos/App/Features/CitationComposer
- [ ] New user-facing copy is in L10n + Localizable.xcstrings; the four promote.leave.* keys are gone
- [ ] Sweep: each renamed or deleted name `rg`'d by its old, qualified name across `.agents/`, `.cursor/rules/`, `docs/*.md` and `L10n.swift` with no hit left; `scripts/check-guidance-names.py` passes (check-pr runs it)
- [ ] Every row of **Rules this plan bends** has the user's answer, and its rule is updated
- [ ] UI matches the brief inventory; no new kit primitive unless the brief marks it New — not gated; PVUnsavedWork draws nothing, and the working rule "One list of unsaved work for the window" names it
- [ ] Version bump as the header says (VERSION, core/version.go, MARKETING_VERSION together): 0.63.0 → 0.63.1, or the next patch over main
- [ ] This plan: Status → Landed in #N (date); a Landed note lists every difference from the plan
- [ ] deployment-plan.md: map row status; completed.md: one short paragraph of what shipped
- [ ] Brief moved to design/archive/ and design/README.md updated (if gated) — not gated
- [ ] Domain doc updated if a rule in docs/*.md changed: macos-client-patterns.md, promote-graph-alignment.md (STEP-8)
- [ ] PR description: what shipped, AC evidence, deviations, manual check
```

## 10. Manual check

1. Open a project with an Evidence graph of two Subjects. Open Promote on it, pick a different target on one row, click Sources in the sidebar: "Discard unsaved changes?" / "Leaving now discards 1 Promote decision." Keep editing: still on Promote, the pick kept. Click Sources again, Discard changes: the Sources list. (AC-1.1–1.3)
2. Back on Promote, pick targets on three rows, press Cancel in the footer: the confirm names "3 Promote decisions"; Discard changes opens the graph. (AC-1.6)
3. On Promote with no pick, press ⌘[: leaves at once. Pick one, press Done and at once ⌘[: leaves without asking (as today). (AC-1.5, AC-1.7)
4. Open a user Source type, edit its description, press ⌘[: the confirm names "the changes to this Source type". Discard changes: back; open the type again: the saved description. (AC-1.4)
5. Edit the description again, Copy type, confirm the copy sheet: the leave confirm appears over the page. Keep editing: still on the type, a toast says the copy was made. Copy again, Discard changes: the copy's page, no toast. (AC-1.8)
6. In the Citation composer, type in a citation field, press ⌘[: the composer's own "Leave with unsaved work?" confirm, unchanged. Keep editing stays; again, Discard leaves. With nothing typed, ⌘[ leaves at once. (AC-2.1, AC-2.2)

## 11. Risks and stop conditions

| Risk | Mitigation |
| --- | --- |
| The confirm from `WorkspaceView` is not presented while the Copy type sheet is still closing | Manual check 5; Stop condition below |
| A composer conformance detail depends on `navigation.leaveGuard` | `rg leaveGuard macos/App/Features/CitationComposer` at the base finds none; T-6 drives the bridge |

**Stop and report if:**

- A file under `macos/App/Features/CitationComposer` would have to change for the composer to compile or behave as today.
- Manual check 5 shows no confirm, or the copy's page opens without asking, with the confirm presented from `WorkspaceView`.
- `CitationComposerModelTests` fails after STEP-6 on a test about leaving.
- `PVConfirm`'s item is written nil before `onConfirm` runs (Discard would be undone; D-8 assumes the order).
- `ProvenenciaApp` cannot hold the check as `@State` and hand it to `OnboardingView` without changing `Window`'s content builder beyond adding `.environment(leaveCheck)`.

## 12. Open questions

None.

## 13. PR

**Title:** S18-01 — One list of unsaved work behind navigation
**Body:** objective in one sentence; what shipped against each US; AC evidence; deviations from the plan; manual check; `Plan: docs/deployment-plan/spike-18/prs/S18-01-unsaved-work-list.md`.
