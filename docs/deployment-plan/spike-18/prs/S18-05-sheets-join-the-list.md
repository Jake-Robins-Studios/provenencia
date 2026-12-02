# S18-05 — Sheets and the Metadata fields page join the list

**Status:** Draft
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
**Context:** [unsaved-work.md §1–3](../unsaved-work.md#1-one-list-of-unsaved-work-for-the-window); working rules (Batch 1): "An entry is asked by the check, or asks itself", "A leave that is not a navigation is refused while a sheet is open" (bent here, D-4), "An inline draft outlives a reload", "Saving is reported where the state already is", "The composer and the metadata board are bridged, not changed"; spike-wide "The Citation composer is frozen"; audit L32; the Landed notes of [S18-01](S18-01-unsaved-work-list.md) to [S18-04](S18-04-saves-hold-a-leave.md); S18-01 ship log CON-3 ([ship log](S18-01-unsaved-work-list.ship.md))
**Planned:** 2026-12-02 against `main` @ `4e0dc63`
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

Every sheet joins the window's list of unsaved work while it is up, as an entry that asks itself. A leave asked with a sheet up (⌘[, ⌘], the history menu, ⌘Q, the window's close, Sign out) is answered by the sheet first: a clean sheet closes and the leave goes on, a dirty sheet asks its own "Discard changes?", a sheet whose save runs holds the leave until the save settles. The Metadata fields page's form draft becomes a `PVInlineDraft`: selecting another field or leaving the page with an unsaved edit asks, and a reload of the fields list no longer replaces the edit. The saves that navigate from a sheet go through `goAfterSave`, and the composer's bridge answers only for its own turn.

**Why now.** The last Batch 1 PR: bar 2 ("a dirty sheet asks its own Discard changes question") and audit L32 are open, and S18-03 left every leave with a sheet up to this PR.

**What stays.** The sheet's question, the window's confirm and their copy. Escape, a click outside and Cancel on a sheet behave as today. No call site of `pvSheet(isDirty:)` changes. No file under `Features/CitationComposer` or `Features/MetadataBoard` changes.

## 2. User stories

**US-1.** As a researcher with a sheet up, when I leave in any way, the sheet answers first, so I neither lose its edits unasked nor get a beep for a clean sheet.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-1.1 | Add Source sheet with a typed title; ⌘Q | The sheet shows its "Discard changes?". Discard: the sheet closes, the app quits. Keep editing: the form with its text; the app stays |
| AC-1.2 | Same sheet; ⌘[ | The sheet's question. Discard: the sheet closes and Back runs. Keep editing: the sheet stays, the place stays |
| AC-1.3 | A clean sheet (the Copy Source sheet as opened); ⌘[, or Sign Out | The sheet closes and the leave goes on, with no question and no beep |
| AC-1.4 | Source page with an open description edit holding typed text; a dirty Artifact sheet over it; ⌘[ | First the sheet's question; Discard closes it; then the window's confirm names "the edit to the description" only. No draft is asked about twice |
| AC-1.5 | The window's confirm is up for a held leave; ⌘Q | A beep; the confirm stays (as today). The same while a sheet's question holds a leave |
| AC-1.6 | Copy Source sheet; press Copy, then at once ⌘[ | The leave waits; on success the sheet closes and Back runs, and the copy's page does not open after it. On failure the leave is cancelled; the sheet stays with its error |
| AC-1.7 | Citation composer with a dirty edit dialog over a dirty draft; ⌘[ | The dialog's question first; Discard; then the composer's own leave question about what is left |

**US-2.** As a researcher editing a metadata field, when something else happens on the page, my edit is kept or I am asked.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-2.1 | Field "Author" selected; description changed to "Who wrote it"; click "Publisher" | The window's confirm names "the changes to this metadata field". Keep editing: "Author" stays selected, the label field is focused, the description reads "Who wrote it". Discard: "Publisher" opens; "Author" is unchanged |
| AC-2.2 | Same edit open; the fields list reloads (another field saved elsewhere, or a cache reload) | The edit stays as typed |
| AC-2.3 | Add field open with label "Parish"; the sidebar's Sources | The confirm names "the new metadata field". Discard: Sources opens |
| AC-2.4 | Add field with nothing typed, or an edit typed back to its saved text; any leave | No question |
| AC-2.5 | An edit saved with Save changes | The form shows the saved values; leaving asks nothing |
| AC-2.6 | Save changes refused by the engine (a label colliding with another key); then ⌘[ | The error stays in the form; ⌘[ asks the confirm (the edit is dirty) |

**US-3.** As a researcher whose sheet saves and navigates, the save does not override where I asked to go.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-3.1 | Add Source, Copy Source, Move to another Source, Copy Source type, Add field: press the save and do nothing else | The save opens its new page as today |
| AC-3.2 | Same, and click the sidebar's Places while the save runs | Places opens once the save settles; the new page does not open after it |

## 3. Scope

| In | Covered by |
| --- | --- |
| Every `pvSheet` adds an entry that asks itself while up; its state lives in `PVSheetCloseState` | STEP-1, STEP-2, D-1–D-3, AC-1.1–1.4, AC-1.7 |
| The window's and the composer's leave confirms stay off the list | STEP-2, D-5 |
| A sheet's running save holds a leave; a run that ends with the sheet still up reports a failed save | STEP-1, D-3, AC-1.6 |
| `leave(step:onKeepEditing:)` beeps only while a leave is held and a sheet is up | STEP-3, D-4, AC-1.5 |
| The composer's bridge answers through a turn-scoped reply | STEP-4, D-6 |
| The after-save navigation of Add Source, Copy Source, Move, Copy Source type and Add field goes through `goAfterSave`, its sheet cleared first | STEP-5, D-7, AC-3.1, AC-3.2 |
| `MetadataModel`'s draft is a `PVInlineDraft` with an asked entry | STEP-6, STEP-7, D-8–D-11, US-2 |
| Docs and the working rule | STEP-8 |

| Out | Home |
| --- | --- |
| Add field pressed while an edit is unsaved replaces the edit, as today (user, 2026-12-02) | not planned |
| A row clicked while Add field is open moves the history entry but keeps the add form, as today | not planned |
| The fields list's patch (`patchFieldsList`) | S18-09 |
| Any composer file; the composer's saves in flight | frozen (spike-wide rule) |
| A save in flight in a sheet that is not reported through `isRunning` | not planned |
| The Properties identity editor's view-state draft | not planned ([`macos-client-patterns.md`](../../../macos-client-patterns.md)) |

## 4. Current state

| Area | Where | Today |
| --- | --- | --- |
| Sheet chrome | `macos/App/DesignSystem/Components/Panel/PVSheet.swift` `PVSheetChrome` | `confirmingDiscard` and `gate` are view `@State`; `isRunning` and `isDirty` are `let`s. Adds no entry to `PVUnsavedWork`, so nothing outside the sheet knows it is up or dirty |
| Close rule | same file, `PVSheetCloseRule`, `PVSheetClose`; `PVSheetDismiss.swift` | Stay as they are; reused |
| Sheet presenters | `pvSheet(item:…)`, `pvSheet(isPresented:…)`; `PVConfirm.swift` `pvConfirm` (two overloads); `PVFormDialog.swift` `pvFormDialog` (two) | No way for a sheet to stay off the list |
| Leave confirms | `macos/App/Features/Workspace/WorkspaceNavigation.swift` `workspaceLeaveConfirm` | A `pvConfirm`; used by `WorkspaceView` (the check's confirm) and `CitationComposerView` (frozen) |
| List | `macos/App/DesignSystem/Components/Confirm/PVUnsavedWork.swift` `PVUnsavedEntry.Kind.asksItself(ask:saving:saveFailed:)` | Fits a sheet as is |
| Check | `macos/App/Features/Workspace/WorkspaceLeaveCheck.swift` `leave(step:onKeepEditing:)` | Refuses with a beep whenever `windowShowsSheet()`, with nothing held too |
| Composer bridge | `WorkspaceNavigation.swift` `WorkspaceLeaveGuardInstall` (ignores the reply: `_ in`), `resumeHeldNavigation()`, `cancelHeldNavigation()` | Call `leaveCheck.proceed()` / `keepEditing(showing: false)` with no turn: a late nil write from the composer's confirm clears the next question (S18-01 CON-3) |
| After-save navigation | `macos/App/Features/Sources/SourcesListView.swift` `SourcesAddDialog`; `SourceCopyDialog.swift` `SourceCopyDialogModifier`; `SourceMoveDialog.swift` `SourceMoveDialogModifier`; `macos/App/Features/SourceTypes/SourceTypePageModel.swift` `open(copy:)` with `SourceTypeCopyDialog.swift`; `macos/App/Features/Metadata/MetadataDetailPane.swift` `onPrimary` | Each calls `navigation.go(to:)` after its save. The copy, move and type-copy sheets are still presented when it runs |
| Metadata draft | `macos/App/Features/Metadata/MetadataModel.swift` `draft: Draft?`, `isSaving`, `isDirty`, `applySelection`, `openAdd`, `cancelAdd`, `revertEdit`, `submit` | `applySelection` sets `draft = Draft(field:)` on every `syncSelection`, which `MetadataView` runs on every fields-list change: a reload replaces the edit (L32). No entry: selecting another field drops the edit unasked |
| Metadata views | `MetadataView.swift` `MetadataContent`; `MetadataDetailPane.swift` `form` (`Binding($model.draft)`); `MetadataListPane.swift` `selection` (`navigation.go(to:)`) | `MetadataListPane` already navigates through the check; nothing to change there |
| Copy | `macos/App/Platform/L10n.swift` `L10n.Sources.unsavedTitle` … `L10n.SourceTypes.unsavedChanges` | The mid-sentence labels to copy |
| Tests | `macos/ProvenenciaTests/WorkspaceLeaveCheckTests.swift` `leaveRunsHoldsOrRefuses`, `aHeldLeaveBringsTheWindowForward`; `AppLaunchTests.swift` `quitWithASheetOpenIsCancelled`; `SignOutCoordinatorTests.swift` `signOutAsksFirst`; `WorkspaceNavigationTests.swift` `installAsksTheGuardAboutALeave` (and its `host`, `HoldGuard`); `MetadataModelTests.swift` (writes `model.draft?.label`); `SourceTypePageModelTests.swift` `copyMadeWhileMoveHeldIsToastedOnKeepEditing`; `LeaveCheckFixtures.swift` | The first four assert the beep with nothing held |

**Precedent.** S18-02 ([#1081](https://github.com/Jake-Robins-Studios/provenencia/pull/1081)) `SourceNotesSection.edit`: a row draft whose `saved` captures context and looks its row up by the id the value carries. Copy it for the Metadata draft. S18-04 ([#1093](https://github.com/Jake-Robins-Studios/provenencia/pull/1093)) `PromoteModel` Done and `goAfterSave`: copy the after-save call shape. `SourceTypePageModel.unsavedEntry`: copy the entry's shape.

## 5. Decisions

| ID | Decision | Why | Rejected |
| --- | --- | --- | --- |
| D-1 | A leave meets an open sheet through the sheet: clean → it closes and the leave goes on; dirty → its own question, Discard closes it and goes on, Keep editing ends the leave; saving → the check waits (user, 2026-12-02). Every `pvSheet` is an entry while up, clean ones included | Working rule "An entry is asked by the check, or asks itself"; a clean sheet would otherwise need a beep or slip under | Dirty sheets only — a clean sheet still beeps |
| D-2 | The sheet's close state moves out of view `@State` into `PVSheetCloseState`, which `PVSheetChrome` holds in `@State` and drives; its entry and its Escape, outside-click and content routes read one state | The entry's closures must read live state and be testable; the shape of `PVInlineDraft` | Closures over the chrome struct — capture `let`s that go stale |
| D-3 | The entry's `ask` returns false while the sheet's presenting binding is already nil (it is closing); its `saving` is `isRunning` while presented. The answer to a leave is sent when the sheet is gone (`closed()`, from `onDisappear`): a held reply proceeds then. A run that ends while the sheet is still presented sets `saveFailed` until the next run | The check's next question presents only once the sheet has gone; a save that closes its own sheet is not failed | Proceed in a `Task` after `close()` — the confirm can present over a sheet still animating out |
| D-4 | `leave(step:onKeepEditing:)` refuses with a beep only when `windowShowsSheet()` and a leave is already held; with nothing held a sheet answers as D-1. `windowShowsSheet` stays the one "a sheet is up" fact (user, 2026-12-02) | Sheets now answer a leave; the only sheet off the list is a leave's own question, up only while a leave is held | Beep with any sheet up — the S18-03 rule this bends |
| D-5 | `pvSheet` and both `pvConfirm` overloads take `joinsUnsavedWork: Bool = true`; `workspaceLeaveConfirm` passes false | The window's and the composer's leave confirms are the leave's own question; reaches the composer without a composer file | A check-side filter — the kit cannot tell its sheets apart |
| D-6 | `WorkspaceLeaveGuardInstall`'s `ask` keeps the reply it is handed on `WorkspaceNavigation`; `resumeHeldNavigation()` and `cancelHeldNavigation()` answer through it, once, and do nothing when none is kept | The check's turn-scoped reply (S18-01) already drops a late answer; CON-3 | A turn argument on the bridge — the composer would have to pass it |
| D-7 | The five after-save navigations call `goAfterSave(from:to:)` with `from` read when the save is pressed (`navigation.currentLocation`); `open(copy:)` uses `.sourceTypePage(typeId: typeID)`. A sheet's presenting binding is cleared before the call | As Promote's Done (S18-04); a cleared sheet asks nothing (D-3), so the save's own move is not asked about its own form | Leaving the sheet up — its dirty form would ask about its own save |
| D-8 | `MetadataModel.draft` is a `let PVInlineDraft<Draft>`; `Draft` gains `fieldID: String?` (nil: the add form). `saved` captures `session` and returns the blank draft for nil, `Draft(field:)` for a listed id, nil for a gone one | Rule "An inline draft outlives a reload"; precedent `SourceNotesSection.edit` | A mode-reading `saved` — captures `self` in `init` |
| D-9 | The draft opens on the first keystroke: `form` (*new*) reads the open value, else the saved draft for the current mode, and writes through `current`. `applySelection` and `clearHistorySelection` close a draft opened on another field and keep one on the same field; `openAdd`, `cancelAdd`, `revertEdit` close it | A reload re-runs `applySelection` on the same id (L32); selection elsewhere has been asked by the check | Begin on select — every reload then re-seeds |
| D-10 | `submit` saves through `draft.save`; a refusal returns `.kept(error: nil)` and sets `formError`; validation errors stay outside the draft. After an add, text typed during the save is re-begun as an edit of the new field | `saveFailed` comes from the draft (S18-04); `formError` stays the one shown error | Moving `formError` into the draft — validation is not a save |
| D-11 | The add form counts as unsaved when it differs from the blank draft (any field, the data type included) | Rule: a draft that differs from what is saved; the add form's saved value is blank | Edits only — a typed new field lost unasked |
| D-12 | Keep editing focuses the form's label field through `pvShowsOnRequest(model.draft.showRequest, focus:)` | Rule: showing reuses `pvShowsOnRequest` and `FocusClaim` | — |

**Rules this plan bends.** Working rule "(Batch 1) A leave that is not a navigation is refused while a sheet is open" → D-4: Quit, the window's close and Sign out are refused only while another leave's question is up; a sheet up with nothing held answers the leave → user, 2026-12-02 ("Sheet answers") → STEP-8 rewrites the rule.

## 6. Design

### Codebase fit

| New *(this PR adds)* | Kind | Closest existing | Why not reuse or extend it |
| --- | --- | --- | --- |
| `PVSheetCloseState` *(new)*, in `PVSheet.swift` | type | `PVSheetChrome`'s `@State`s; `PVSheetCloseRule` | Holds what those `@State`s held and calls `PVSheetCloseRule`; it is the same state, made a reference so the entry reads it |
| `PVSheetCloseState.unsavedKind` *(new)* | func | `PVInlineDraft.unsavedEntry(label:)` | The self-asking form of the same idea |
| `joinsUnsavedWork:` on `pvSheet` ×2, `pvConfirm` ×2 *(new)* | param | `accessibilityIdentifierPrefix:` passthrough | One flag through the existing presenters |
| `WorkspaceNavigation.heldGuardReply` *(new, private)* | property | `WorkspaceLeaveCheck.reply(for:)` | Keeps that reply for the bridge |
| `MetadataModel.Draft.fieldID` *(new)*, `MetadataModel.form` *(new)*, `MetadataModel.unsavedEntry` *(new)* | property | `SourceNoteEdit.id`; `SourceTypePageModel.unsavedEntry` | Same shapes |
| `L10n.Metadata.unsavedChanges`, `L10n.Metadata.unsavedNewField` *(new)* | key | `L10n.SourceTypes.unsavedChanges` | One per thing named |
| `PVSheetCloseStateTests.swift` *(new)* | test file | `PVDiscardGateTests.swift` | A new type |

Searched: `pvUnsavedWork(`, `asksItself`, `PVDiscardGate`, `confirmingDiscard`, `goAfterSave`, `resumeHeldNavigation`, `unsavedEntry`.

`PVSheetCloseState` sketch (`@MainActor @Observable final class`):

```swift
init(close: @escaping @MainActor () -> Void, isPresented: @escaping @MainActor () -> Bool)
private(set) var isConfirmingDiscard: Bool
private(set) var isRunning: Bool; private(set) var isDirty: Bool; private(set) var runFailed: Bool
func update(isRunning: Bool, isDirty: Bool)      // a true→false run while isPresented() sets runFailed; a new run clears it
func dismiss(innerEditOpen: Bool)                // Escape, outside click: today's PVSheetChrome.dismiss
func run(_ next: @escaping @MainActor () -> Void) // PVSheetClose: today's run
func discard(); func keepEditing()               // the question's buttons; keepEditing also answers a held reply's keepEditing
func ask(_ reply: PVUnsavedReply) -> Bool        // D-1, D-3
func closed()                                    // onDisappear: a held reply proceeds
var unsavedKind: PVUnsavedEntry.Kind             // .asksItself(ask:, saving: { isPresented() && isRunning }, saveFailed: { runFailed })
```

`ask`: not presented → false. Running → true, and `reply.keepEditing()` in a `Task`. Otherwise it keeps the reply; question already up → true; dirty → question up, true; clean → `close()`, true.

**Builds on.** `PVUnsavedWork` and `.pvUnsavedWork(_:)`; `PVSheetCloseRule`; `PVInlineDraft`; `goAfterSave`; the check's turn-scoped reply.
**Deletes.** `PVSheetChrome`'s `confirmingDiscard`, `gate` `@State`s and its `dismiss`, `run`, `discard`, `keepEditing` (moved to `PVSheetCloseState`). `MetadataModel.isSaving`'s stored var (now `draft.isSaving`). The `Binding($model.draft)` unwrap in `MetadataDetailPane.form`. The beep-with-nothing-held assertions in the four tests of §4.
**Next adds.** A sheet another PR adds joins the list with no code. S18-09 replaces `patchFieldsList`; the draft reads the handle live, so its patch needs no draft code. S18-14's Close project reaches sheets through `leave` with no change.

### Reach

| New path or state | Destination | Checked: resets on the new id · handles a missing referent · shows the state |
| --- | --- | --- |
| A leave reaching a sheet's entry | `PVSheetCloseState.ask` | Closing sheet → false; question already up (Escape earlier) → kept; a second leave replaces the reply, the old one is dead by turn |
| ⌘Q / Sign out with a clean sheet | the sheet closes, then the step | Before, a beep |
| The check's confirm after a sheet's Discard | `WorkspaceView`'s `workspaceLeaveConfirm` | Raised from `closed()`, after the sheet is gone |
| A Metadata draft whose field is deleted or whose history entry falls back | `MetadataModel` | `saved` nil → reads closed and not dirty; entry silent |
| A Metadata draft open while a reload re-runs `syncSelection` | `applySelection` same id | Kept (D-9) |

### Scale

At the map's Scale: one entry per presented sheet (at most two nested) and one for the Metadata page; each check reads them once per leave. The Metadata `saved` lookup is a linear scan of the fields list (tens of rows) per read. No write, key or cache changes.

### Edges

- **Assumptions.** The check watches saving through `withObservationTracking`, so `isRunning` and the presenting binding must be observable: the state is `@Observable` and the bindings read `@Observable` models (T-4). The walk asks self-asking entries newest first, so a sheet (added on appear) is asked before its page (T-5). A reply answers once, on its turn (T-7).
- **Neighbors.** Clean sheet → closes (T-1); dirty → question (T-2); Escape's question already up → kept, not stepped back (T-2); running → waits (T-4); presented binding nil → not asked (T-3). Metadata: same-field reload → kept, other field → closed, deleted → closed (T-8, T-9); add form blank → clean, any field typed → dirty (T-10).
- **Removed inputs.** A sheet that closes while its question holds a leave (its owner closed it) lets the leave go on (T-3). A sheet's run ending with the sheet gone is not a failure (T-3).
- **Real data.** None — no table or seed drives a rule.
- **Untrusted size.** None — no data the app did not write.

### Schema

None — no catalog change.

### Go core

None — Swift only.

### FFI

None —

### macOS

| Building block | Component | Home | Notes |
| --- | --- | --- | --- |
| Sheet close state and entry | `PVSheetCloseState` | `DesignSystem/Components/Panel/PVSheet.swift` | Chrome: `@State var state`, `.onChange` of `isRunning` / `isDirty` → `update`, `.onAppear` seeds it, `.onDisappear` → `closed()`, `.pvUnsavedWork(state.unsavedKind)` when `joinsUnsavedWork` |
| Sheet's question | `PVConfirmContent` with `.discardChanges` | as today | Reads `state.isConfirmingDiscard` |
| Metadata form | `PVInput` ×3, `PVSelect` | `MetadataDetailPane.form` | Bound to `$model.form`'s four fields; label input gets `.pvShowsOnRequest(model.draft.showRequest, focus:)` with a `@FocusState` |
| Metadata entry | `.pvUnsavedWork(.asked(model.unsavedEntry))` | `MetadataContent` body | One install |

States: a refused leave → `NSSound.beep()`, as today. Accessibility: the sheet's question and the window's confirm as today; Keep editing on Metadata focuses the label field.

### Strings

L10n keys *(new)*, mid-sentence, under `L10n.Metadata`: `unsavedChanges` (`metadata.unsaved.changes`) = "the changes to this metadata field"; `unsavedNewField` (`metadata.unsaved.newField`) = "the new metadata field". Removed: none. Old-scope copy: none — "Discard changes?" already names no route.

## 7. Steps

**STEP-1 — The sheet's close state**
Files: `PVSheet.swift`, `macos/ProvenenciaTests/PVSheetCloseStateTests.swift` *(new)*. Skills: `add-ui-component`, `add-swift-test`.
Do: add `PVSheetCloseState` (sketch, D-2, D-3); `PVSheetChrome` holds and drives it and keeps its toasts, inner-edit and return state. Escape, outside click and `PVSheetClose` call through it unchanged.
Check: T-1 to T-4 pass; `PVDiscardGateTests` and `PVPanelFormDialogTests` pass.

**STEP-2 — Sheets join the list**
Files: `PVSheet.swift`, `PVConfirm.swift`, `WorkspaceNavigation.swift` (`workspaceLeaveConfirm`). Skill: `add-ui-component`.
Do: `joinsUnsavedWork:` through `pvSheet` and `pvConfirm` (D-5); the chrome installs `state.unsavedKind` when true; `workspaceLeaveConfirm` passes false.
Check: T-5 passes; `rg -n "joinsUnsavedWork: false" macos/App` prints only `WorkspaceNavigation.swift`.

**STEP-3 — The refusal waits for a held leave**
Files: `WorkspaceLeaveCheck.swift`; the four tests of §4. Skill: `add-workspace-location`.
Do: D-4; update the type's doc comment; T-6.
Check: `WorkspaceLeaveCheckTests`, `AppLaunchTests`, `SignOutCoordinatorTests` pass.

**STEP-4 — The composer's bridge answers its own turn**
Files: `WorkspaceNavigation.swift`, `WorkspaceNavigationTests.swift`. Skill: `add-workspace-location`.
Do: D-6.
Check: T-7 and `installAsksTheGuardAboutALeave` pass.

**STEP-5 — A save's navigation from a sheet goes after its sheet**
Files: `SourcesListView.swift`, `SourceCopyDialog.swift`, `SourceMoveDialog.swift`, `SourceTypeCopyDialog.swift`, `SourceTypePageModel.swift`. Skill: `add-workspace-location`.
Do: D-7. Copy and Move clear `model` before `goAfterSave`; `SourceTypeCopyDialogModifier` clears `model` before `onCopied`; Add Source already clears `isAdding` in `SourcesModel.create()`.
Check: T-11 and `copyMadeWhileMoveHeldIsToastedOnKeepEditing` pass.

**STEP-6 — The Metadata draft is an inline draft**
Files: `MetadataModel.swift`, `MetadataDetailPane.swift`, `MetadataModelTests.swift`. Skill: `add-swift-test`.
Do: D-8 to D-11. `isDirty` is `draft.isDirty`; `isSaving` is `draft.isSaving`. The form binds `$model.form`; `model.draft?.x = …` in tests becomes `model.form.x = …`, and `model.draft == …` becomes `model.form == …`.
Check: `MetadataModelTests` (existing and T-8 to T-10) pass.

**STEP-7 — The Metadata page joins the list**
Files: `MetadataModel.swift`, `MetadataView.swift`, `MetadataDetailPane.swift`, `L10n.swift`, `Localizable.xcstrings`. Skills: `add-localized-string`, `add-workspace-location`.
Do: `unsavedEntry` from `draft.unsavedEntry(label:)`, the label by mode (Strings); install it (macOS table); D-12; Add field's `onPrimary` reads `from` before its `Task` and calls `goAfterSave` (D-7).
Check: T-12 passes; manual check 5.

**STEP-8 — Docs**
Files: `deployment-plan.md` (the rule D-4 bends; map row); `unsaved-work.md` §2 (the refusal sentence; "later a sheet" in the walk); `docs/macos-client-patterns.md` ("Unsaved work and row commits": every sheet is an entry; the refusal; `goAfterSave` from a sheet clears it first; the bridge's reply); `macos/App/DesignSystem/README.md` (sheet dismissal: a leave reaches the sheet; `joinsUnsavedWork`); `.agents/skills/add-workspace-location/SKILL.md` (the refusal; `goAfterSave` sites); `WorkspaceLeaveCheck.swift` doc comment step 1; `completed.md`; this plan.
Do: per the Definition of done.
Check: `python3 scripts/check-plan-docs.py docs/deployment-plan/spike-18/prs/S18-05-sheets-join-the-list.md` and `scripts/check-guidance-names.py` pass.

Commits: one per behavior. The subject is one full imperative sentence that says what changed for the researcher, ending in a period.

## 8. Tests

| ID | Layer | File · test | Case: input → expected | Covers |
| --- | --- | --- | --- | --- |
| T-1 | Swift | `PVSheetCloseStateTests.swift` `aCleanSheetClosesThenTheLeaveGoesOn` *(new)* | Presented, clean; `ask(reply)` → true, close 1, proceed 0; `closed()` → proceed 1; `closed()` again → 1 | D-1, D-3, AC-1.3 |
| T-2 | Swift | same, `aDirtySheetAsksItsOwnQuestion` *(new)* | Dirty; `ask` → true, confirming, close 0; `keepEditing()` → keepEditing 1, not confirming. `ask` again; `discard()` → close 1, proceed 0; `closed()` → proceed 1. `dismiss(innerEditOpen: false)` → confirming; `ask` → true, still confirming | D-1, AC-1.1, AC-1.2 |
| T-3 | Swift | same, `aClosingSheetAsksNothing` *(new)* | `isPresented` false → `ask` false; `unsavedKind.isSaving` false with `isRunning`. A held reply then `closed()` → proceed 1 | D-3 |
| T-4 | Swift | same, `aRunReportsSavingAndItsEnd` *(new)* | `update(isRunning: true)` → `isSaving`; `withObservationTracking` on `isSaving` fires on `update(isRunning: false)`. Ending while presented → `saveFailed`; next run → cleared; ending with `isPresented` false → not failed | D-3, AC-1.6 |
| T-5 | Swift | `WorkspaceLeaveCheckTests.swift` `aSheetIsAskedBeforeThePlace` *(new)* | A dirty `Draft` added, then a dirty `PVSheetCloseState`'s kind; `hold(.back)` → true, sheet confirming, `ask` nil; `discard()` + `closed()` → `ask?.labels == ["a draft"]` | AC-1.4, D-1 |
| T-6 | Swift | `leaveRunsHoldsOrRefuses`, `aHeldLeaveBringsTheWindowForward`, `AppLaunchTests` `quitWithASheetUpWhileALeaveIsHeldIsCancelled` (renamed from `quitWithASheetOpenIsCancelled`), `SignOutCoordinatorTests.signOutAsksFirst` | Sheet shown, nothing held → `.leaves` (Quit `.terminateNow`, sign out runs). Sheet shown with a leave held → `.refused`, held leave kept, no reply | D-4, AC-1.5 |
| T-7 | Swift | `WorkspaceNavigationTests.swift` `aLateBridgeAnswerKeepsTheNextQuestion` *(new)* | Hosted `HoldGuard` and a dirty `Draft`; `go(to:)` held by the guard; `resumeHeldNavigation()` → `ask` labels ["a draft"]; `cancelHeldNavigation()` → `ask` still set | D-6 |
| T-8 | Swift | `MetadataModelTests.swift` `aReloadKeepsTheEdit` *(new)* | Select "2"; `form.description = "x"`; set the fields list again; `syncSelection` → `form.description == "x"`, dirty | D-9, AC-2.2 |
| T-9 | Swift | same, `selectionElsewhereOrADeleteClosesTheDraft` *(new)* | Edit open on "2"; `select("1")` → closed, `form` is field 1's; edit "2" then remove it from the list → not dirty | D-8, D-9 |
| T-10 | Swift | same, `theEntryNamesAndReportsTheDraft` *(new)* | Edit → `.dirty`, label "the changes to this metadata field"; `discard` → `form` saved. `openAdd` → nil; label "Parish" → `.dirty`, "the new metadata field". A colliding add → `saveFailed`, `formError` set | D-10, D-11, AC-2.3, AC-2.4, AC-2.6 |
| T-11 | Swift | `SourceTypePageModelTests.swift` `openCopyGoesOnlyFromThePage` *(new)* | On the page: `open(copy:)` → copy's page. On another place: nothing. With a leave held: nothing | D-7, AC-3.2 |
| T-12 | Swift | `MetadataModelTests.swift` `aSaveClosesTheDraftAndAnAddReBegins` *(new)* | Edit, `submit()` → not dirty, `form` = saved. Add, type during the save (a gated `FakeStore` call) → open on the new field id with the typed text | D-10, AC-2.5 |

Must stay green: everything `scripts/check-pr.sh` runs. Most likely to break: `PVPanelFormDialogTests`, `WorkspaceLeaveCheckTests`, `MetadataModelTests`, `SourceTypePageModelTests`.

## 9. Definition of done

```
- [ ] Every AC in §2 is true: test name or manual check line for each
- [ ] Every T-# in §8 exists and passes
- [ ] scripts/check-pr.sh prints check-pr: PASS (gofmt, go vet, go test, Xcode tests with no Swift warning, catalog and plan-doc checks)
- [ ] No Out line was implemented; no code outside §4 / §6 was refactored
- [ ] New user-facing copy is in L10n + Localizable.xcstrings; no stale strings left
- [ ] Sweep: each renamed or deleted name `rg`'d by its old, qualified name across `.agents/`, `.cursor/rules/`, `docs/*.md` and `L10n.swift` with no hit left; `scripts/check-guidance-names.py` passes (check-pr runs it)
- [ ] Every row of **Rules this plan bends** has the user's answer, and its rule is updated
- [ ] UI matches the brief inventory; no new kit primitive unless the brief marks it New — no brief; no new drawn component
- [ ] Version bump: patch (VERSION, core/version.go, MARKETING_VERSION together)
- [ ] This plan: Status → Landed in #N (date); a Landed note lists every difference from the plan
- [ ] deployment-plan.md: map row status; completed.md: one short paragraph of what shipped
- [ ] Brief moved to design/archive/ and design/README.md updated (if gated) — not gated
- [ ] Domain docs updated: unsaved-work.md §2, macos-client-patterns.md, DesignSystem/README.md, add-workspace-location
- [ ] PR description: what shipped, AC evidence, deviations, manual check
```

## 10. Manual check

1. Sources list ▸ Add Source; type a title; ⌘Q: the sheet's "Discard changes?". Keep editing: the text stays. ⌘Q, Discard: the app quits. (AC-1.1)
2. Relaunch. Add Source with a title; ⌘[: the sheet's question; Keep editing; ⌘[ again, Discard: the sheet closes and Back runs. (AC-1.2)
3. A Source page ▸ Copy Source; change nothing; ⌘[: the sheet closes and Back runs. Copy Source again; Sign Out: the sheet closes, then Sign Out goes on. (AC-1.3)
4. A Source page: edit the description, type a sentence, do not save; open an Artifact's edit sheet and change its title; ⌘[: the sheet's question, Discard, then the window's confirm naming the description only. With the confirm up, ⌘Q: a beep. (AC-1.4, AC-1.5)
5. Metadata: select "Author", change the description; click "Publisher": the confirm names "the changes to this metadata field". Keep editing: "Author", the label focused, the text kept. Again, Discard: "Publisher" opens. Add field, type "Parish", click Sources in the sidebar: the confirm names "the new metadata field". (AC-2.1, AC-2.3)
6. Metadata: edit "Author"'s description; in another place rename a field and come back: the edit is kept. (AC-2.2)
7. A Source page ▸ Copy Source ▸ Copy, and wait: the copy's page opens. Again, and at once click Places: Places opens and the copy's page does not open after it. Add Source ▸ Create and Metadata ▸ Add field, waiting: each opens its new page. (AC-1.6, AC-3.1, AC-3.2)
8. Citation composer with a dirty draft; open its edit dialog and change it; ⌘[: the dialog's question; Discard; then the composer's own question. (AC-1.7)

## 11. Risks and stop conditions

| Risk | Mitigation |
| --- | --- |
| `\.pvUnsavedWork` does not reach a sheet's content | Sheet content already reads `WorkspaceNavigation` from the environment (`SourceGraphForm`); stop condition below |
| `onDisappear` of sheet content fires before the sheet has gone, and the check's confirm fails to present | Manual check 4; stop condition below |
| `PVSheetChrome`'s `@State` state is rebuilt on a re-render, dropping a held reply | The state is created once per presentation (`@State` initial value) and seeded by `onAppear` |

**Stop and report if:**

- An entry added from `PVSheetChrome` does not appear in `WorkspaceLeaveCheck.work.entries` while a sheet is up (the environment value is nil inside the sheet).
- In manual check 4, the window's confirm does not show after the sheet's Discard, or shows over the sheet.
- A sheet's `isRunning` cannot be read as observable by the check (T-4 cannot pass with `PVSheetCloseState`).
- `MetadataDetailPane` needs a draft per mode to bind its form (D-9 cannot hold with one draft).
- A composer file has to change for AC-1.7 or T-7.
- Any `pvSheet` call site has to change apart from the five in STEP-5 and `workspaceLeaveConfirm`.

## 12. Open questions

None.

## 13. PR

**Title:** S18-05 — Sheets and the Metadata fields page join the list
**Body:** objective in one sentence; what shipped against each US; AC evidence; deviations from the plan; manual check; `Plan: docs/deployment-plan/spike-18/prs/S18-05-sheets-join-the-list.md`.
