# S18-05 — Sheets and the Metadata fields page join the list

**Status:** Landed in [#1101](https://github.com/Jake-Robins-Studios/provenencia/pull/1101) (2026-12-02)
**Spike / slice:** Spike 18 · Batch 1 — Unsaved work
**Map row:** [`../deployment-plan.md`](../deployment-plan.md#pr-map)
**Brief:** — (no chrome change: a sheet shows the "Discard changes?" question it already draws, the Metadata page the window's existing confirm; a leave with a sheet up no longer beeps, which draws nothing)
**Board:** —
**Depends on:** S18-01 (landed [#1075](https://github.com/Jake-Robins-Studios/provenencia/pull/1075)), S18-02 (landed [#1081](https://github.com/Jake-Robins-Studios/provenencia/pull/1081)), S18-03 (landed [#1083](https://github.com/Jake-Robins-Studios/provenencia/pull/1083)), S18-04 (landed [#1093](https://github.com/Jake-Robins-Studios/provenencia/pull/1093))
**Blocks:** —
**Branch:** `s18-05-sheets-join-the-list`
**Version bump:** patch — a leave no longer slips under a sheet or drops a Metadata field edit, a bugfix ([`docs/versioning.md`](../../../versioning.md))
**Skills to load:** [`add-ui-component`](../../../../.agents/skills/add-ui-component/SKILL.md), [`add-workspace-location`](../../../../.agents/skills/add-workspace-location/SKILL.md), [`add-localized-string`](../../../../.agents/skills/add-localized-string/SKILL.md), [`add-swift-test`](../../../../.agents/skills/add-swift-test/SKILL.md)
**Rules that bind:** `.cursor/rules/swift-tests.mdc`
**Context:** [unsaved-work.md §1–3](../unsaved-work.md#1-one-list-of-unsaved-work-for-the-window); working rules (Batch 1): "An entry is asked by the check, or asks itself", "A leave that is not a navigation is refused while a sheet is open" (bent here, D-4), "An inline draft outlives a reload", "Saving is reported where the state already is", "The composer and the metadata board are bridged, not changed"; spike-wide "The Citation composer is frozen"; audit L32; the Landed notes of [S18-01](S18-01-unsaved-work-list.md) to [S18-04](S18-04-saves-hold-a-leave.md); S18-01 [ship log](S18-01-unsaved-work-list.ship.md) CON-3
**Planned:** 2026-12-02 against `main` @ `4e0dc63`
**Review:** [`S18-05-sheets-join-the-list.review.md`](S18-05-sheets-join-the-list.review.md) — Fits with changes, Ready with changes; 2 rounds
**Landed:** `leaveCheckHoldsAndResumes`, `goAfterSaveOnlyFromThePage` and `leaveCheckCancelKeepsPlace` (`WorkspaceNavigationTests`) answered a raw self-asking entry through `resumeHeldNavigation()` / `cancelHeldNavigation()`; with D-5 only the composer's bridge sets that reply, so they answer through the reply the entry was handed (the plan named only `installAsksTheGuardAboutALeave`). `MetadataModel.isDirty` stays as a read of `draft.isDirty`. `aMoveReturnsItsTargetAndKeepsVisibleKeys` no longer asserts the origin's page is stale: with its keys kept visible it revalidates. The Out line "they navigate nowhere" was wrong for two callers: Add type (`SourceTypeAddDialog`) and the evidence graph's create dialog navigated from inside their save, so both moved to the `onSave` forms. Review round 1 also gave the sheet's close rule one cause (`PVSheetCloseRule.Cause`), kept the sheet's content mounted under its question, folded `PVFormDialogContent`'s two inits into one `Confirm`, and added `WorkspaceNavigation.goAfterSaveFromHere()`. User round 1: macOS itself refuses Quit while a sheet is attached (⌘Q beeps, the menu item does nothing) and greys the window's close button, so neither reaches the check with a sheet up (user, 2026-12-02, S18-05 USR-1/USR-2); AC-1.1 and the docs say so, and no code changed.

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

Every sheet joins the window's list of unsaved work while it is up, as an entry that asks itself. A leave asked with a sheet up (⌘[, ⌘], the history menu, Sign out) is answered by the sheet first (macOS itself refuses Quit while a sheet is attached (⌘Q beeps, the menu item does nothing) and greys the window's close button, so neither reaches the check with a sheet up (user, 2026-12-02, S18-05 USR-1/USR-2)): a clean sheet closes and the leave goes on, a dirty sheet asks its own "Discard changes?", a sheet whose save runs holds the leave until it settles. Every step a sheet runs after closing runs once the sheet has gone. The Metadata fields page's form draft becomes a `PVInlineDraft`: selecting another field or leaving with an unsaved edit asks, and a reload of the fields list no longer replaces the edit. Saves that navigate from a sheet go through `goAfterSave`, and the composer's bridge answers only for its own turn.

**Why now.** The last Batch 1 PR: bar 2 ("a dirty sheet asks its own Discard changes question") and audit L32 are open, and S18-03 left every leave with a sheet up to this PR.

**What stays.** The sheet's question, the window's confirm and their copy. Escape, a click outside and Cancel on a sheet decide as today. No call site of `pvSheet(isDirty:)` changes. No file under `Features/CitationComposer` or `Features/MetadataBoard` changes.

## 2. User stories

**US-1.** As a researcher with a sheet up, when I leave in any way, the sheet answers first, so I neither lose its edits unasked nor get a beep for a clean sheet.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-1.1 | Add Source sheet with a typed title; ⌘Q | macOS refuses Quit while a sheet is up: a beep, nothing asked; the sheet keeps its text and the app stays (user, 2026-12-02, USR-1: accept macOS) |
| AC-1.2 | Same sheet; ⌘[ | The sheet's question. Discard: the sheet closes, then Back runs. Keep editing: sheet and place stay |
| AC-1.3 | A clean sheet (Copy Source as opened); ⌘[, or Sign Out | The sheet closes and the leave goes on; no question, no beep |
| AC-1.4 | Source page with a description edit holding typed text; a dirty Artifact sheet over it; ⌘[ | The sheet's question; Discard; once the sheet has gone, the window's confirm names "the edit to the description" only |
| AC-1.5 | The window's confirm is up for a held leave; ⌘Q | A beep; the confirm stays (as today). The same while a sheet's question holds a leave |
| AC-1.6 | Copy Source; press Copy, then at once ⌘[ | The leave waits. Success: the sheet closes, then Back runs, and the copy's page does not open. Failure: the leave is cancelled; the sheet stays with its error |
| AC-1.7 | Citation composer with a dirty edit dialog over a dirty draft; ⌘[ | The dialog's question; Discard; then the composer's own question about what is left |
| AC-1.8 | Artifact sheet, clean, with a metadata row in edit holding typed text; ⌘[ | The sheet's question (an open inner edit counts as dirty for a leave) |

**US-2.** As a researcher editing a metadata field, my edit is kept or I am asked.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-2.1 | "Author" selected; description changed to "Who wrote it"; click "Publisher" | The confirm names "the changes to this metadata field". Keep editing: "Author" stays, its label field is focused, the text is kept. Discard: "Publisher" opens; "Author" is unchanged |
| AC-2.2 | Same edit open; the fields list reloads | The edit stays as typed |
| AC-2.3 | Add field with label "Parish"; the sidebar's Sources | The confirm names "the new metadata field". Discard: Sources opens |
| AC-2.4 | Add field with nothing typed, or an edit typed back to its saved text; any leave | No question |
| AC-2.5 | An edit saved with Save changes | The form shows the saved values; leaving asks nothing |
| AC-2.6 | Save changes refused (a label whose key collides); then ⌘[ | The error stays in the form; ⌘[ asks the confirm |

**US-3.** As a researcher whose save navigates, the save does not override where I asked to go.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-3.1 | Add Source, Copy Source, Move to another Source, Copy Source type, Add field: save and wait | Each opens its new page, as today |
| AC-3.2 | Same, and click the sidebar's Places while the save runs | Places opens once the save settles; the new page does not open after it, and Places' lists still load |

## 3. Scope

| In | Covered by |
| --- | --- |
| `PVSheetCloseState`: the sheet's question, its one gate and its after-close step leave view `@State`; every after-close step runs from `closed()` | STEP-1, D-2, D-3 |
| Every `pvSheet` is an entry that asks itself while up; closing counts as saving until gone | STEP-2, D-1, D-3, AC-1.1–1.4, AC-1.7, AC-1.8 |
| A sheet's running save holds a leave; a run that ended with the sheet still up is a failed save | STEP-2, D-3, AC-1.6 |
| `leave(step:onKeepEditing:)` beeps only while a leave is held and a sheet is up | STEP-3, D-4, AC-1.5 |
| The composer's bridge answers through a turn-scoped reply; `proceed()` goes private | STEP-4, D-5 |
| `pvFormDialog(item:onSave:)` returns the step to run after the sheet has gone; the five after-save navigations use `goAfterSave`; Move stops using `leavingPage` | STEP-5, D-6, D-7, AC-3.1, AC-3.2 |
| `MetadataModel`'s draft is a `PVInlineDraft` with an asked entry | STEP-6, STEP-7, D-8–D-11, US-2 |
| Docs and the working rule | STEP-8 |

| Out | Home |
| --- | --- |
| Add field pressed while an edit is unsaved replaces the edit, as today (user, 2026-12-02) | not planned |
| A row clicked while Add field is open moves the history entry but keeps the add form, as today | not planned |
| The fields list's patch (`patchFieldsList`) | S18-09 |
| The Source type page's Details draft onto `PVInlineDraft` | [`docs/ideas/kit-layering.md`](../../../ideas/kit-layering.md) |
| Any composer file; the composer's saves in flight | frozen (spike-wide rule) |
| The other `pvFormDialog(item:onConfirm:)` callers moving to `onSave` | not planned — they navigate nowhere |

## 4. Current state

| Area | Where | Today |
| --- | --- | --- |
| Sheet chrome | `macos/App/DesignSystem/Components/Panel/PVSheet.swift` `PVSheetChrome` | `confirmingDiscard`, `gate` are view `@State`; `run` and `discard` run their step in a `Task` straight after `close()`, while the sheet animates out. Adds no entry |
| Close rule | same file, `PVSheetCloseRule.outcome`; `PVSheetDismiss.swift` | Knows Escape, outside click and content closes; not a leave |
| After-close callers | `SourceGraphFormDialog.swift` `close(then:)`; `PVDeleteImpact.swift` `PVDeleteImpactControls.activate`; `PVProvenanceSheet.swift`; `ConclusionPictureViewer.swift` | Navigate from a step run by that `Task` |
| Form dialog | `macos/App/DesignSystem/Components/FormDialog/PVFormDialog.swift` `pvFormDialog(item:…onConfirm:)` | Clears `item` only after `onConfirm` returns, so a navigation inside `onConfirm` runs with the sheet up |
| Leave confirms | `macos/App/Features/Workspace/WorkspaceNavigation.swift` `workspaceLeaveConfirm` | A `pvConfirm`, presented while its owner holds a question |
| Check | `macos/App/Features/Workspace/WorkspaceLeaveCheck.swift` `leave(step:onKeepEditing:)`; `proceed()` | Refuses whenever `windowShowsSheet()`; `proceed()` is public with no turn |
| Composer bridge | `WorkspaceNavigation.swift` `WorkspaceLeaveGuardInstall` (ignores its reply), `resumeHeldNavigation()`, `cancelHeldNavigation()` | Call the check with no turn: a late nil write from the composer's confirm clears the next question (CON-3) |
| After-save navigation | `SourcesListView.swift` `SourcesAddDialog`; `SourceCopyDialog.swift`; `SourceMoveDialog.swift` + `SourceMoveModel.move(leavingPage:)`; `SourceTypeCopyDialog.swift` + `SourceTypePageModel.open(copy:)`; `MetadataDetailPane.swift` `onPrimary` | `go(to:)` after the save. Move's goes through `WorkspaceSession.apply(_:leavingPage:)`, which empties `visibleKeys` and trusts the leave to move |
| Metadata | `macos/App/Features/Metadata/MetadataModel.swift` `draft: Draft?`, `isSaving`, `formError`, `isDirty`, `canSubmit`, `draftKey`, `applySelection`, `openAdd`, `cancelAdd`, `revertEdit`, `submit`, `confirmPendingImpact`; `MetadataDetailPane.swift` `form`, `panelTitle`; `MetadataView.swift` `MetadataContent` | `applySelection` sets `draft = Draft(field:)` on every `syncSelection`, which runs on every fields-list change: a reload replaces the edit (L32). No entry |
| Tests | `WorkspaceLeaveCheckTests.swift` `leaveRunsHoldsOrRefuses`, `aHeldLeaveBringsTheWindowForward`; `AppLaunchTests.swift` `quitWithASheetOpenIsCancelled`; `SignOutCoordinatorTests.swift` `signOutAsksFirst`; `WorkspaceNavigationTests.swift` `installAsksTheGuardAboutALeave` (`host`, `HoldGuard`); `PVDiscardGateTests.swift`; `MetadataModelTests.swift`; `SourceMoveModelTests.swift` (`move(leavingPage:)`); `SourceTypePageModelTests.swift` `copyMadeWhileMoveHeldIsToastedOnKeepEditing` | The first four assert the beep with nothing held |

**Precedent.** S18-02 `SourceNotesSection.edit`: a row draft whose `saved` captures context and finds its row by the id the value carries; its saves return `.kept(error:)` for validation too. S18-04 `PromoteModel` Done: the `goAfterSave` call. `SourceTypePageModel.unsavedEntry`: the entry's shape.

## 5. Decisions

| ID | Decision | Why | Rejected |
| --- | --- | --- | --- |
| D-1 | A leave meets a sheet through the sheet: clean → closes, the leave goes on; dirty or an open inner edit → its own question, Discard closes and goes on, Keep editing ends the leave; saving → the check waits. Every `pvSheet` is an entry while up, the leave confirms included (user, 2026-12-02) | Rule "An entry is asked by the check, or asks itself" | Dirty sheets only — a clean one still beeps |
| D-2 | The sheet's state moves into `PVSheetCloseState`, one held step in its one `PVDiscardGate`. A leave is `run` through `PVSheetCloseRule` with `leave: true`: the reply's `proceed` is the step, its `keepEditing` the gate's Keep editing half. A newer step replaces a held one | `PVDiscardGate` is the kit's held step; the latest leave wins, as in the check | A reply kept beside the gate — two holders |
| D-3 | Every after-close step (Discard's, `.closeThenRun`'s, a save's, a leave's) runs from `closed()`, on the sheet's `onDisappear`. Closing is derived: the presenting binding reads nil and `closed()` has not run; while closing the entry reports saving, and a leave asked then holds its step for `closed()` without writing the binding. After `closed()` the entry asks nothing. `saveFailed` is a run that ended while the binding still reads presented, read live | The check's next question and a content step's navigation start only once the sheet has gone | `Task` after `close()` — a confirm over a sheet still animating out |
| D-4 | `leave(step:onKeepEditing:)` beeps only when `windowShowsSheet()` and a leave is held; `windowShowsSheet` stays the one "a sheet is up" fact (user, 2026-12-02) | With nothing held every sheet answers; with one held, its question is up | Beep with any sheet up — the rule this bends |
| D-5 | `WorkspaceLeaveGuardInstall` keeps the reply it is handed when its guard holds, in `WorkspaceNavigation.heldGuardReply`; `resumeHeldNavigation()` / `cancelHeldNavigation()` answer through it once and clear it; `WorkspaceLeaveCheck.proceed()` goes private | No entry point left that skips the turn (CON-3) | A turn argument — the composer would pass it |
| D-6 | `pvFormDialog(isPresented:…onSave:)` and `pvFormDialog(item:…onSave:)` *(new overloads)*: `onSave` returns the step to run once the sheet has gone, nil to stay open. `PVFormDialogContent`, inside the chrome, hands a step to `PVSheetClose.afterSave(_:)`, which holds it for `closed()` and closes with no dirty question; the item overload clears `item` itself first. The item `onConfirm` overload forwards with `{}` on true. Add Source, Copy Source, Move and Copy Source type use `onSave` | One save-then-close path in the kit; the composer's `onConfirm` call compiles unchanged | Each site clearing its binding first — four hand copies |
| D-7 | The after-save navigations call `goAfterSave(from:to:)`, `from` read when the save is pressed; `open(copy:)` runs as the step (`{ onCopied(created) }`) and uses `.sourceTypePage(typeId: typeID)`. Move applies its effects with `session.apply(_:)` and returns the target through `onSave` | As Promote's Done; `leavingPage` keeps one meaning, the page is gone | Move inside `leavingPage` — a declined move leaves no visible keys |
| D-8 | `MetadataModel.draft` is a `let PVInlineDraft<Draft>`; `Draft` gains `var fieldID: String? = nil` (nil: the add form). `saved` captures `session`: nil open → nil; nil id → `.blank`; a listed id → `Draft(field:)`; a gone id → nil | Rule "An inline draft outlives a reload"; precedent `SourceNotesSection.edit` | Reading `mode` in `saved` — captures `self` in `init` |
| D-9 | The form reads and writes `MetadataModel.form` (sketch); the draft opens on the first change. `applySelection` and `clearHistorySelection` close a draft opened on another field and keep one on the same field; `openAdd`, `cancelAdd`, `revertEdit` close it | A reload re-runs `applySelection` on the same id (L32); a selection elsewhere was asked by the check | Begin on select — every reload re-seeds |
| D-10 | `submit` runs inside `draft.save`; the label checks and engine refusals return `.kept(error:)`; `formError` goes and the form reads `draft.error`. `submit` returns the created location through a captured variable. After an add saves, `submit` closes the draft, so text typed during that save is dropped | One error path per inline draft, as `SourceNotesSection` | A second error holder beside `draft.error` |
| D-11 | The add form is unsaved when it differs from `.blank` | Rule: a draft that differs from what is saved | Edits only — a typed new field lost unasked |
| D-12 | Keep editing focuses the label input: `pvShowsOnRequest(model.draft.showRequest, focus: PVFieldFocus($focus, equals: .label))`, a `@FocusState` of a private `Field` enum in `MetadataDetailPane` | As `SourcePageDescriptionView` | — |

**Rules this plan bends.** Working rule "(Batch 1) A leave that is not a navigation is refused while a sheet is open" → D-4: Quit, the window's close and Sign out beep only while another leave's question is up; with nothing held a sheet answers → user, 2026-12-02 ("Sheet answers") → STEP-8 rewrites the rule. In the app only Sign out reaches the sheet this way: macOS itself refuses Quit while a sheet is attached (⌘Q beeps, the menu item does nothing) and greys the window's close button, so neither reaches the check with a sheet up (user, 2026-12-02, S18-05 USR-1/USR-2).

## 6. Design

### Codebase fit

| New *(this PR adds)* | Kind | Closest existing | Why not reuse or extend it |
| --- | --- | --- | --- |
| `PVSheetCloseState` *(new)*, in `PVSheet.swift` | type | `PVSheetChrome`'s `@State`s | The same state as a reference, so the entry reads it and a test drives it |
| `PVSheetCloseRule.outcome(…, leave:, onKeepEditing:)` and `Outcome.keepQuestion` *(new)* | param, case | `PVSheetCloseRule` | Extended, not copied |
| `pvFormDialog(isPresented:…onSave:)`, `pvFormDialog(item:…onSave:)` *(new)* | func | the `onConfirm` overloads | The item `onConfirm` overload forwards to it |
| `PVSheetClose.afterSave(_:)`, `PVSheetCloseState.closeSaved(then:)` *(new)* | func | `PVSheetClose.callAsFunction(then:)` | That one asks the dirty question; a saved form must not |
| `WorkspaceNavigation.heldGuardReply` *(new, `fileprivate(set)`)* | property | `WorkspaceLeaveCheck.reply(for:)` | Keeps that reply for the bridge |
| `MetadataModel.Draft.fieldID`, `.blank`, `MetadataModel.form`, `unsavedEntry` *(new)* | property | `SourceNoteEdit.id`; `SourceTypePageModel.unsavedEntry` | Same shapes |
| `L10n.Metadata.unsavedChanges`, `unsavedNewField` *(new)* | key | `L10n.SourceTypes.unsavedChanges` | One per thing named |
| `PVSheetCloseStateTests.swift` *(new)* | test file | `PVDiscardGateTests.swift` | A new type |

Searched: `pvUnsavedWork(`, `asksItself`, `PVDiscardGate`, `confirmingDiscard`, `pvSheetClose`, `goAfterSave`, `leavingPage`, `.proceed()`, `unsavedEntry`.

`PVSheetCloseState` (`@MainActor @Observable final class`):

```swift
init(close: @escaping @MainActor () -> Void, isPresented: @escaping @MainActor () -> Bool)
private(set) var isConfirmingDiscard: Bool
func update(isRunning: Bool, isDirty: Bool, innerEditOpen: Bool) // a true→false run sets runEnded; a new run clears it
func dismiss()                                    // Escape, outside click: honors innerEditOpen as today
func run(_ next: @escaping @MainActor () -> Void) // PVSheetClose: through the rule (leave: false, the default)
func closeSaved(then next: @escaping @MainActor () -> Void) // PVSheetClose.afterSave: holds next, closes if presented, no rule
func discard(); func keepEditing()                // the question; keepEditing runs gate.keepEditingStep()
func ask(_ reply: PVUnsavedReply) -> Bool         // gone → false; closing → hold reply.proceed for closed(), true; else the rule with leave: true → true
func appeared(); func closed()                    // onAppear clears gone; onDisappear sets gone, runs the after-close step once
var unsavedKind: PVUnsavedEntry.Kind              // .asksItself(ask:, saving: { !gone && (closing || isRunning) }, saveFailed: { runEnded && isPresented() })
```

With `leave: true` the rule answers: running → `.nothing` (the state answers the reply's Keep editing); question up → `.keepQuestion` (holds the step, the question stays); dirty or `innerEditOpen` → `.askToDiscard`; clean → `.closeThenRun`. `PVSheetChrome` makes the state once with `State(initialValue:)` in an `init` from its `close` closure and the presenter's binding, calls `appeared()` and `update` from `onAppear` and `update` from `onChange` (`ask` reads `isDirty` and `innerEditOpen` as last updated), `closed()` from `onDisappear`, and installs `.pvUnsavedWork(state.unsavedKind)`. A leave closes a sheet through its binding: what Cancel does (`DeleteImpactFlow.applyRequest(nil)` cancels).

`MetadataModel.form`:

```swift
var form: Draft {
    get { draft.current ?? savedForm }   // savedForm: .blank for .adding/.empty, Draft(field:) of the selected field; saved(nil) is nil
    set { draft.current = newValue }     // on a closed draft a Begin; newValue keeps savedForm's fieldID
}
```

Every reader of the old `draft` moves to `form`, `draft.isDirty`, `draft.isSaving` or `draft.error`: `isDirty`, `isSaving`, `canSubmit`, `draftKey`, `panelTitle`, the form's data-type text and the tests. `canSubmit` stays `isAdding || isDirty` with the label check.

**Builds on.** `PVUnsavedWork`; `PVDiscardGate`; `PVSheetCloseRule`; `PVInlineDraft`; `goAfterSave`; the check's turn-scoped reply.
**Deletes.** `PVSheetChrome`'s `confirmingDiscard`, `gate` and its `dismiss`, `run`, `discard`, `keepEditing`; the two `Task { … }` after `close()`. `MetadataModel.isSaving`'s stored var, `formError` and its resets. The `Binding($model.draft)` unwrap. `SourceMoveModel.move(leavingPage:)`'s parameter. `WorkspaceLeaveCheck.proceed()`'s public access; the docs that send the bridge through it (`WorkspaceLeaveCheck` header, `WorkspaceLeaveGuardInstall`). The beep-with-nothing-held assertions.
**Next adds.** A sheet another PR adds joins the list with no code; a form dialog that navigates after its save returns the step from `onSave`. S18-09 replaces `patchFieldsList`; the draft reads the handle live. S18-14's Close project reaches sheets through `leave`.

### Reach

| New path or state | Destination | Checked |
| --- | --- | --- |
| A leave reaching a sheet's entry | `PVSheetCloseState.ask` | Closing → false; question up → kept; a newer leave replaces the step |
| Content after-close steps (`SourceGraphForm`'s link, `PVDeleteImpactControls`, `PVProvenanceSheet`, `ConclusionPictureViewer`) | `closed()` | Run once, after the sheet has gone |
| Sign out with a clean sheet | the sheet closes, then the step | Before, a beep. ⌘Q still beeps: macOS refuses it while a sheet is up (USR-1) |
| The window's or the composer's confirm when a newer leave arrives | its own entry | The window's binding reads nil once `hold` clears `ask` → closing → the check waits until gone. The composer's is still presented → clean → closed through its binding, whose Keep editing answer is a dead turn (D-5) |
| A save's step | `closed()` via `afterSave` | Runs once, after the sheet has gone; no dirty question |
| A Metadata draft whose field is deleted or falls back | `MetadataModel` | `saved` nil → closed, not dirty |
| A move settling while the researcher is on another place | `SourceMoveModel` | `apply(_:)` keeps that place's `visibleKeys` |

### Scale

At the map's Scale: one entry per presented sheet and one for the Metadata page, each read once per leave; the Metadata `saved` lookup scans tens of fields. No write, key or cache changes.

### Edges

- **Assumptions.** The check watches saving through `withObservationTracking`: `isRunning`, `closing` and the presenting binding are observable (T-4). The walk asks newest first, so a sheet is asked before its page (T-5). `onDisappear` runs once per presentation (Stop condition). A reply answers once, on its turn (T-7).
- **Neighbors.** Clean → closes (T-1); dirty, inner edit, question already up → question (T-2); a content step held then a leave → only the leave runs (T-3); running, closing → saving (T-4); a run ended with the binding cleared → not failed (T-4). Metadata: same-field reload kept, other field closed, deleted closed (T-8, T-9); blank add clean, typed add dirty (T-10).
- **Removed inputs.** A sheet closed by its owner while its question holds a leave runs the held step on `closed()` (T-3).
- **Real data.** None — no table drives a rule.
- **Untrusted size.** None.
- **Not on the list.** `windowShowsSheet` sees every attached sheet; only `pvSheet` ones join. None other exists today (`NSOpenPanel` uses `runModal`); a future one would let a leave through.

### Schema

None — no catalog change.

### Go core

None — Swift only.

### FFI

None —

### macOS

| Building block | Component | Home | Notes |
| --- | --- | --- | --- |
| Sheet state and entry | `PVSheetCloseState` | `DesignSystem/Components/Panel/PVSheet.swift` | Driven by `PVSheetChrome` (sketch) |
| Sheet's question | `PVConfirmContent` `.discardChanges` | as today | Reads `state.isConfirmingDiscard` |
| Metadata form | `PVInput` ×3, `PVSelect` | `MetadataDetailPane.form` | `$model.form`; D-12 on the label input |
| Metadata entry | `.pvUnsavedWork(.asked(model.unsavedEntry))` | `MetadataContent` | One install |

States: a refused leave → `NSSound.beep()`, as today.

### Strings

L10n keys *(new)*, mid-sentence, `L10n.Metadata`: `unsavedChanges` (`metadata.unsaved.changes`) = "the changes to this metadata field"; `unsavedNewField` (`metadata.unsaved.newField`) = "the new metadata field". Removed: none.

## 7. Steps

**STEP-1 — One close path for a sheet**
Files: `PVSheet.swift`, `PVSheetCloseStateTests.swift` *(new)*, `PVDiscardGateTests.swift`. Skills: `add-ui-component`, `add-swift-test`.
Do: `PVSheetCloseState` and the rule's `leave` input (D-2, D-3); the chrome drives it.
Check: T-1 to T-3 and `PVDiscardGateTests`, `PVPanelFormDialogTests` pass.

**STEP-2 — Sheets join the list**
Files: `PVSheet.swift`, `PVSheetCloseStateTests.swift`, `WorkspaceLeaveCheckTests.swift`. Skill: `add-ui-component`.
Do: the chrome installs `state.unsavedKind` (D-1, D-3).
Check: T-4, T-5 pass.

**STEP-3 — The refusal waits for a held leave**
Files: `WorkspaceLeaveCheck.swift` and its header; the four tests of §4. Skill: `add-workspace-location`.
Do: D-4.
Check: T-6; `WorkspaceLeaveCheckTests`, `AppLaunchTests`, `SignOutCoordinatorTests` pass.

**STEP-4 — The bridge answers its own turn**
Files: `WorkspaceNavigation.swift`, `WorkspaceLeaveCheck.swift`, `WorkspaceNavigationTests.swift`. Skill: `add-workspace-location`.
Do: D-5.
Check: T-7, `installAsksTheGuardAboutALeave` pass; `rg -n "leaveCheck\.proceed\(" macos/App` prints nothing; `rg -n "private func proceed" macos/App/Features/Workspace/WorkspaceLeaveCheck.swift` prints one line.

**STEP-5 — A save's navigation waits for its sheet**
Files: `PVFormDialog.swift`, `SourcesListView.swift`, `SourceCopyDialog.swift`, `SourceMoveDialog.swift`, `SourceMoveModel.swift`, `SourceMoveModelTests.swift`, `SourceTypeCopyDialog.swift`, `SourceTypePageModel.swift`, `SourceTypePageModelTests.swift`. Skills: `add-ui-component`, `add-workspace-location`.
Do: D-6, D-7. `SourceMoveModel.move()` returns the target or nil; `onCopied` keeps its shape. `SourcesModel.create()` keeps clearing `isAdding`.
Check: T-11, T-12, `copyMadeWhileMoveHeldIsToastedOnKeepEditing` pass.

**STEP-6 — The Metadata draft is an inline draft**
Files: `MetadataModel.swift`, `MetadataDetailPane.swift`, `MetadataModelTests.swift`. Skill: `add-swift-test`.
Do: D-8 to D-11 and the `form` sketch; tests write `model.form.x` and read `model.draft.error`.
Check: `MetadataModelTests` (existing, T-8 to T-10) pass.

**STEP-7 — The Metadata page joins the list**
Files: `MetadataModel.swift`, `MetadataView.swift`, `MetadataDetailPane.swift`, `L10n.swift`, `Localizable.xcstrings`. Skills: `add-localized-string`, `add-workspace-location`.
Do: `unsavedEntry` from `draft.unsavedEntry(label:)`, the label by mode; install; D-12; Add field's `onPrimary` reads `from` before its `Task` and calls `goAfterSave`.
Check: manual check 5.

**STEP-8 — Docs**
Files: `deployment-plan.md` (the rule D-4 bends; map row); `unsaved-work.md` (lines that say sheets are outside the list, the refusal sentence in §2, "later a sheet"); `docs/macos-client-patterns.md` ("Unsaved work and row commits": every sheet is an entry; the refusal; `onSave`; the bridge; "an inline draft (a text area with Save and Cancel)" → "an editor's draft (a text area or a form)"); `PVInlineDraft.swift` type doc (same widening); `macos/App/DesignSystem/README.md` (the "Every sheet presents through `.pvSheet`" paragraph: a leave reaches the sheet; after-close steps run once it has gone; the FormDialog row: `onSave`); `.agents/skills/add-workspace-location/SKILL.md` (the refusal; `goAfterSave` from a sheet returns a step from `onSave`); `docs/deployment-plan/spike-18/completed.md`; this plan.
Check: `python3 scripts/check-plan-docs.py docs/deployment-plan/spike-18/prs/S18-05-sheets-join-the-list.md` and `scripts/check-guidance-names.py` pass.

Commits: one per behavior; each subject one full imperative sentence ending in a period.

## 8. Tests

`PVSheetCloseState` in tests: built with a `close` that counts and sets a local `presented = false`, and `isPresented: { presented }`; replies count their calls.

| ID | Layer | File · test | Case: input → expected | Covers |
| --- | --- | --- | --- | --- |
| T-1 | Swift | `PVSheetCloseStateTests.swift` `aCleanSheetClosesThenTheLeaveGoesOn` *(new)* | Clean; `ask` → true, close 1, proceed 0; `closed()` → proceed 1; again → 1 | D-1, D-3, AC-1.3 |
| T-2 | Swift | same, `aDirtySheetAsksItsOwnQuestion` *(new)* | Dirty: `ask` → confirming; `keepEditing()` → reply keepEditing 1. `ask`, `discard()` → close 1, proceed 0; `closed()` → 1. Clean with `innerEditOpen`: `ask` → confirming. `dismiss()` dirty, then `ask` → still confirming | D-1, D-2, AC-1.1, AC-1.2, AC-1.8 |
| T-3 | Swift | same, `afterCloseStepsRunOnceTheSheetHasGone` *(new)* | `run(next)` clean → next 0 until `closed()`. Dirty `run(next)` then `ask(reply)`; `discard()`; `closed()` → proceed 1, next 0. Question holding a leave, owner closes (presented false), `closed()` → proceed 1. Binding already nil (its setter counts): `ask` → true, setter 0, proceed on `closed()`; after `closed()`, `ask` → false. Dirty `closeSaved(then: next)` → no question, close 1, next on `closed()` only | D-2, D-3, D-6 |
| T-4 | Swift | same, `savingClosingAndAFailedRun` *(new)* | `update(isRunning: true)` → `unsavedKind.isSaving`, and `withObservationTracking` over it fires on `update(isRunning: false)`. Binding nil before `closed()` → saving, also after `update(isRunning: false)`; after `closed()` → not saving. Run ends presented → `saveFailed`; run ends then binding cleared → not failed; new run clears | D-3, AC-1.6 |
| T-5 | Swift | `WorkspaceLeaveCheckTests.swift` `aSheetIsAskedBeforeThePlace` *(new)* | Dirty `Draft`, then a dirty sheet's kind; `hold(.back)` → sheet confirming, `ask` nil; `discard()` → `ask` nil; `closed()` + remove the entry → `ask?.labels == ["a draft"]` | AC-1.4, D-1 |
| T-6 | Swift | `leaveRunsHoldsOrRefuses`, `aHeldLeaveBringsTheWindowForward`, `AppLaunchTests` `quitWithASheetUpWhileALeaveIsHeldIsCancelled` (renamed), `signOutAsksFirst` | Sheet shown, nothing held → `.leaves` (`.terminateNow`; sign out runs). Sheet shown, a leave held → `.refused`, held leave kept | D-4, AC-1.5 |
| T-7 | Swift | `WorkspaceNavigationTests.swift` `aLateBridgeAnswerKeepsTheNextQuestion` *(new)* | Hosted `HoldGuard` and a dirty `Draft`; `go(to:)` held; `resumeHeldNavigation()` → `ask` labels ["a draft"]; `cancelHeldNavigation()` → `ask` still set | D-5 |
| T-8 | Swift | `MetadataModelTests.swift` `aReloadKeepsTheEdit` *(new)* | Select "2"; `form.description = "x"`; set the list again; `syncSelection` → `form.description == "x"`, dirty | D-9, AC-2.2 |
| T-9 | Swift | same, `selectionElsewhereOrADeleteClosesTheDraft` *(new)* | Edit "2"; `select("1")` → closed, `form` is field 1's. Edit "2", remove it from the list → not dirty | D-8, D-9 |
| T-10 | Swift | same, `theEntryNamesReportsAndFails` *(new)* | Edit → `.dirty`, "the changes to this metadata field"; discard → saved. `openAdd` → nil; label "Parish" → `.dirty`, "the new metadata field". A colliding add → `saveFailed`, `draft.error` set. Blank label submit → `draft.error` set. A saved edit → nil | D-10, D-11, AC-2.3, AC-2.4, AC-2.5, AC-2.6 |
| T-11 | Swift | `SourceTypePageModelTests.swift` `openCopyGoesOnlyFromThePage` *(new)* | On the page → copy's page. Elsewhere → nothing. Leave held → nothing | D-7, AC-3.2 |
| T-12 | Swift | `SourceMoveModelTests.swift` (the two `move(leavingPage:)` tests rewritten) `aMoveReturnsItsTargetAndKeepsVisibleKeys` | `move()` → the target; the session's `visibleKeys` unchanged | D-7, AC-3.2 |

Must stay green: everything `scripts/check-pr.sh` runs. Most likely to break: `PVPanelFormDialogTests`, `PVDiscardGateTests`, `WorkspaceLeaveCheckTests`, `MetadataModelTests`.

## 9. Definition of done

```
- [ ] Every AC in §2 is true: test name or manual check line for each
- [ ] Every T-# in §8 exists and passes
- [ ] scripts/check-pr.sh prints check-pr: PASS (gofmt, go vet, go test, Xcode tests with no Swift warning, catalog and plan-doc checks)
- [ ] No Out line was implemented; no code outside §4 / §6 was refactored
- [ ] New user-facing copy is in L10n + Localizable.xcstrings; no stale strings left
- [ ] Sweep: each renamed or deleted name `rg`'d by its old, qualified name (`move(leavingPage:`, `formError`, `confirmingDiscard`) across `.agents/`, `.cursor/rules/`, `docs/*.md` and `L10n.swift` with no hit left; `scripts/check-guidance-names.py` passes
- [ ] Every row of **Rules this plan bends** has the user's answer, and its rule is updated
- [ ] No brief; no new drawn component
- [ ] Version bump: patch (VERSION, core/version.go, MARKETING_VERSION together)
- [ ] This plan: Status → Landed in #N (date); a Landed note lists every difference from the plan
- [ ] deployment-plan.md: map row status; completed.md: one short paragraph of what shipped
- [ ] Domain docs updated: unsaved-work.md, macos-client-patterns.md, DesignSystem/README.md, add-workspace-location
- [ ] PR description: what shipped, AC evidence, deviations, manual check
```

## 10. Manual check

1. Sources ▸ Add Source; type a title; ⌘Q: a beep (macOS refuses Quit while a sheet is up); the sheet and its text stay. (AC-1.1)
2. Relaunch. Add Source with a title; ⌘[: Keep editing; ⌘[, Discard: the sheet closes, then Back. (AC-1.2)
3. Source page ▸ Copy Source, unchanged; ⌘[: closes, Back. Again; Sign Out: closes, Sign Out goes on. (AC-1.3)
4. Source page: type in the description; open an Artifact sheet, change its title; ⌘[: the sheet's question, Discard, then the window's confirm naming the description, shown only after the sheet has gone. ⌘Q with the confirm up: a beep. Discard. Artifact sheet, start a metadata row edit and type; ⌘[: the sheet's question; Keep editing: the typed text is still in the row. With the row still in edit, ⌘[, then Escape: Keep editing, the typed text still there; note where focus lands. (AC-1.4, AC-1.5, AC-1.8)
5. Metadata: "Author", change the description; click "Publisher": "the changes to this metadata field". Keep editing: "Author", label focused, text kept. Again, Discard: "Publisher". Add field "Parish", sidebar Sources: "the new metadata field". Edit a label to collide with another field's key, Save changes: the error; ⌘[: the confirm. (AC-2.1, AC-2.3, AC-2.6)
6. Metadata: edit "Author"; rename another field from a Source page's board and come back: the edit is kept. (AC-2.2)
7. Copy Source ▸ Copy, wait: the copy's page. Again, press Copy then at once ⌘[: Back, and no jump. Again, at once click Places: Places with its lists, and no jump. Add Source, Move, Copy Source type and Add field, waiting: each opens its new page. A provenance sheet's record link opens its page. (AC-1.6, AC-3.1, AC-3.2)
8. Citation composer with a dirty draft; its edit dialog changed; ⌘[: the dialog's question; Discard; then the composer's own. (AC-1.7)

## 11. Risks and stop conditions

| Risk | Mitigation |
| --- | --- |
| `\.pvUnsavedWork` not reaching sheet content | Sheet content already reads `WorkspaceNavigation` from the environment (`SourceGraphForm`); stop condition |
| After-close steps now run later (on `onDisappear`) | Manual check 7's record link and AC-1.2 |

**Stop and report if:**

- An entry added from `PVSheetChrome` does not appear in `WorkspaceLeaveCheck.work.entries` while a sheet is up.
- A sheet's `onDisappear` does not fire when it closes, or fires twice per presentation, or before the sheet has gone (manual check 4's confirm shows over it).
- T-4's observation cannot fire from `PVSheetCloseState`.
- A composer file, or a `pvSheet` call site other than STEP-5's, has to change.

## 12. Open questions

None.

## 13. PR

**Title:** S18-05 — Sheets and the Metadata fields page join the list
**Body:** objective in one sentence; what shipped against each US; AC evidence; deviations from the plan; manual check; `Plan: docs/deployment-plan/spike-18/prs/S18-05-sheets-join-the-list.md`.
