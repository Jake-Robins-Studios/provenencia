# S19-30 — The composer joins the window's leave check

**Status:** Landed in #1298 (2026-12-16)
**Spike / slice:** Spike 19 · Slice 4 — The Citation editor
**Map row:** [`../deployment-plan.md`](../deployment-plan.md#pr-map)
**Brief:** — (no chrome change: the composer's own "Discard changes?" confirm is replaced by the window's standard one, which already exists; the map lists S19-30 as needing no brief)
**Board:** —
**Depends on:** S19-16 (landed [#1291](https://github.com/Jake-Robins-Studios/provenencia/pull/1291))
**Blocks:** S19-28, S19-29
**Branch:** `s19-30-composer-joins-leave-check`
**Version bump:** minor — leaving the composer asks the window's question and waits for a running Auto Transcribe instead of asking, so the app behaves differently ([`docs/versioning.md`](../../../versioning.md))
**Skills to load:** [`add-workspace-location`](../../../../.agents/skills/add-workspace-location/SKILL.md), [`add-localized-string`](../../../../.agents/skills/add-localized-string/SKILL.md), [`add-swift-test`](../../../../.agents/skills/add-swift-test/SKILL.md)
**Rules that bind:** `.cursor/rules/macos-client.mdc`, `.cursor/rules/swift-tests.mdc`
**Context:** [design: leaving, unsaved work and Auto Transcribe](../composer-in-graph.md#leaving-unsaved-work-and-auto-transcribe); working rules "The composer's unsaved work goes through the window's one leave check" and "Auto Transcribe holds every leave while it runs, and can be stopped"; [unsaved work](../../../macos-client-patterns.md#workspace-session--place-registry-spike-4)
**Planned:** 2026-12-16 against `main` @ `b81a54a`
**Review:** [`S19-30-composer-joins-leave-check.review.md`](S19-30-composer-joins-leave-check.review.md) — Fits with changes; Ready with changes (1 round)
**Landed:** `main` was 0.88.1, so the bump is 0.88.1 to 0.89.0. One difference from the plan: the private `sheet(in:)` in `CitationComposerModel+Metadata.swift` went with `metadataSheetIsChanged`, its only caller; the `CitationComposerModel` header doc now says "unsaved-work entry" for "leave guard".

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

The Citation composer stops asking its own leave question. Its unsaved fields, its Save and a running Auto Transcribe become one asked entry on the window's list of unsaved work, as Promote's and the Source type page's are. Back, Done, the sidebar and switching Citation or Artifact in the composer all go through the window's one leave check: dirty fields raise the window's "Discard changes?", and a save or transcription in flight holds the leave until it ends. The composer's own guard, its bridge and its own confirm and strings go.

**Why now.** S19-28 makes the composer a page of the graph, in the graph's place. There, leaving the composer no longer changes place, so the bridge (an entry that asks itself, mounted per place) would not fit. This PR moves the composer onto the one mechanism first, on its own, so S19-28 only moves views.

**What stays.** The composer stays its own place (`.sourceCitationComposer`) until S19-28. The window's check, `PVUnsavedWork` and `.asksItself` entries (every `pvSheet`, including the composer's metadata sheet) are unchanged. `fallbackToSectionRoot`, `followArtifact` and `followCitation` keep writing the current entry without asking (`replaceCurrent`). Auto Transcribe gets no Cancel and no limit of its own (S19-29).

## 2. User stories

**US-1.** As a researcher with unsaved changes in the composer, when I leave or switch Citation, I am asked the app's one "Discard changes?" so that I never lose typing by accident and the question reads the same everywhere.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-1.1 | CIT-A open, Label changed to "unsaved note"; press Back | The window's "Discard changes?" with "This discards the changes to this citation."; the composer stays |
| AC-1.2 | As AC-1.1; Keep editing | The composer stays on CIT-A; the Label still reads "unsaved note" |
| AC-1.3 | As AC-1.1; Discard | The previous page shows; nothing was written |
| AC-1.4 | CIT-B open with a changed Label; choose CIT-A in the Citation menu | The same question; the current history entry still names CIT-B; Keep editing keeps CIT-B and the text |
| AC-1.5 | As AC-1.4; Discard | CIT-A opens with its saved Label; the history entry names CIT-A; Back count unchanged (no entry pushed) |
| AC-1.6 | Changed Label; choose another Artifact in the Artifact menu | The same question; Keep editing keeps the Artifact, Citation and text |
| AC-1.7 | No change; switch Citation, Artifact, or press Back or Done | No question; the move happens at once |
| AC-1.8 | Changed Label; press Done | The same question; Discard shows the graph |

**US-2.** As a researcher whose save or transcription is running, when I press Back, Done or a sidebar item, the move waits for it to end so that the work is not cut off.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-2.1 | A Citation save in flight; press Back | No question; Back happens once the save ends |
| AC-2.2 | Auto Transcribe running on a clean Citation; press Back | No question while it runs; when it ends the transcription has made the fields dirty, so "Discard changes?" asks |
| AC-2.3 | A save that fails while Back waits | Back is cancelled; the composer stays with the save's error shown |
| AC-2.4 | Save with a changed Label, nothing typed during the save | The save's toast; the graph shows with the Citation selected, as today |

## 3. Scope

| In | Covered by |
| --- | --- |
| The composer's asked entry: dirty fields, a running save or transcription, a failed save | STEP-2, AC-1.1, AC-2.1–2.3 |
| A held in-place move: `PendingNavigation.inPlace` and `WorkspaceNavigation.moveInPlace(_:)` | STEP-1, AC-1.4–1.6 |
| Switching Citation or Artifact in the composer goes through the held in-place move | STEP-3, AC-1.4–1.7 |
| The composer's own guard, bridge, confirm and strings go | STEP-4, STEP-5 |
| Docs: `macos-client-patterns.md`, `add-workspace-location`, the "saving" doc comments, the S19-29 scope entry | STEP-5, STEP-6 |

| Out | Home |
| --- | --- |
| The composer as a page of the graph | S19-28 |
| Auto Transcribe's Cancel, its 30-second limit, one constant for the limit and the check's wait, and renaming the check's "saving" names | S19-29 |
| A spinner or note while a leave waits on a save or transcription | not planned (the check shows nothing for Promote's or the Source type page's save either) |

## 4. Current state

| Area | Where | Today |
| --- | --- | --- |
| Composer guard | `macos/App/Features/CitationComposer/CitationComposerModel.swift` `extension CitationComposerModel: WorkspaceLeaveGuard` (`shouldHoldNavigation`, `discardLeaveChanges`, `keepEditingAfterLeave`) | Asks its own question over the window's check |
| Composer hold rule | same file, `hasUnsavedDocumentWork`, `shouldHoldLeave`, `unsavedSummary` | Counts `metadataSheetIsChanged`, which the sheet's own `pvSheet` entry already asks about; the summary feeds only the composer's own confirm |
| Composer stepping | same file, `requestStep(_:)`, `leaveGate`, `PendingLeave`, `pendingLeave`, `ComposerPresented.leave` | Holds a switch in its own `PVDiscardGate` and its own dialog. `selectCitation`, `beginNewCitation`, `requestSelectArtifact` call `requestStep` |
| Save's move | same file, `saveCitation()` `guard !shouldHoldLeave` | Stays when anything is still unsaved after the save |
| Metadata | `CitationComposerModel+Metadata.swift` `metadataSheetIsChanged`; `suspendedDialog`, `sheet(in:)`, `restorePresented` match `.leave` | Only `hasUnsavedDocumentWork`, `unsavedSummary` and one test read `metadataSheetIsChanged` |
| View | `CitationComposerView.swift` `.workspaceLeaveGuard(model)`, `.workspaceLeaveConfirm(pending: { model.pendingLeave } …)` | The bridge sets `model.navigation` on appear; the composer's own confirm |
| Column doc | `CitationComposerEvidenceColumn.swift` `onDone` doc comment | Says `.workspaceLeaveGuard` holds the leave |
| Bridge | `macos/App/Features/Workspace/WorkspaceNavigation.swift` `protocol WorkspaceLeaveGuard`, `WorkspaceLeaveGuardInstall`, `View.workspaceLeaveGuard(_:)`, `heldGuardReply`, `resumeHeldNavigation()`, `cancelHeldNavigation()` | The composer is the only user |
| Moves | same file, `enum PendingNavigation`, `go(to:)`, `goBack()`, `replaceCurrent(with:)`, `followArtifact`, `followCitation`, `fallbackToSectionRoot` | No case for a held move that stays on the entry |
| Confirm helper | same file, `WorkspaceLeaveConfirm`, `View.workspaceLeaveConfirm` | Docs name the composer as a second caller; after this PR the window's (`OnboardingView`) is the only one |
| Check | `macos/App/Features/Workspace/WorkspaceLeaveCheck.swift` header comment step 1, `held` doc | Name the Citation composer as an entry that asks itself and `held` as read by its bridge |
| Strings | `macos/App/Platform/L10n.swift` `L10n.CitationComposer.leaveTitle`, `leaveDiscard`, `leaveKeepEditing`, `unsavedSummary(citationDirty:transcribing:)` (keys `citationComposer.leaveTitle`, `.leaveDiscard`, `.leaveKeepEditing`, `.unsavedSummary`, `.unsavedCitationPart`, `.unsavedTranscribingPart`) | Only the composer's own confirm reads them |
| Tests | `macos/ProvenenciaTests/WorkspaceNavigationTests.swift` `HoldGuard`, `PageShown`, `GuardedPage`, `WorkspaceLeaveGuardInstallTests` (four `install…`/`aLateBridge…` tests; `confirmCancelKeepsEditing`, `confirmDiscardingIsNotKeepEditing` test `WorkspaceLeaveConfirm`) | Test the bridge |
| Tests | `CitationComposerModelTests.swift` `menusDisabledWithUnsavedWork`, `leaveGuardHoldsDirtyNotUntouchedOrEmpty`, `editPrepareKeepsRegionLocatorAndIsNotDirty`, the metadata sheet test asserting `hasUnsavedDocumentWork` (lines 779, 805), `leaveConfirmOverTheSheetReturnsToIt`, `metadataSheetUnconfirmedInput`, `dirtyCitationSwitchAsks`, `steppingWithDirtyCitationFieldsAsks`, `unsavedSummaryNamesRunningTranscription` | Read the guard's names |
| Tests | `CitationAutoTranscribeTests.swift` (three `shouldHoldLeave` reads, one `hasUnsavedDocumentWork`) | Read the guard's names |

**Precedent.** `SourceTypePageModel.unsavedEntry` (`macos/App/Features/SourceTypes/SourceTypePageModel.swift`) and its install `SourceTypePageView` `.pvUnsavedWork(.asked(model.unsavedEntry))`: copy the shape (`state` from `.of(saving:dirty:)`, a label key, `discard` reverts, `show: {}`, `saveFailed`). Its test `SourceTypePageModelTests.aSaveInFlightHoldsTheLeave` is the shape for T-4.

## 5. Decisions

| ID | Decision | Why | Rejected |
| --- | --- | --- | --- |
| D-1 | The entry reports `.of(saving: isWorkInFlight, dirty: fields.isDirty)`; `isWorkInFlight` is `fields.isSaving || isTranscribing`, and `citationSaveBlocked` reads it | Working rule "Auto Transcribe holds every leave": one fact, the save button and the check read it; the metadata sheet is its own `pvSheet` entry | Counting `metadataSheetIsChanged` — the sheet would be asked twice |
| D-2 | `CitationFieldsDraft` records its own `saveFailed`: true when `saveCitation` ends with an error, false at the save's start and in `revert`, `replace`, `resetBlank` and `captureBaseline`; the entry's `saveFailed` reads it | `fields.error` also carries delete-impact errors (`confirmPendingImpact`, `presentImpact`); every other entry reads a save-only fact (`PVInlineDraft.saveFailure`, `SourceTypePageModel.saveError`) | Inferring it from `fields.error` and `isDirty` |
| D-3 | `discard` is `fields.revert()`; `show` is `{}` | The composer is the page on screen when the check asks; Promote and the Source type page do the same | Focusing a field — no focus request exists on the fields draft |
| D-4 | `PendingNavigation.inPlace` carries no location | The Artifact switch learns its Citation only after the list loads (`selectArtifactAndLoad`), so the target is not known when the move is held; the step does the in-place writes as today | `.inPlace(WorkspaceLocation)` |
| D-5 | `WorkspaceNavigation.moveInPlace(_ step:)` asks `leaveCheck.hold(.inPlace, step:)` and runs `step` itself when nothing holds | The same shape as `goBack()`; `replaceCurrent` stays unguarded for `fallbackToSectionRoot` and the follows (working rule) | Guarding `replaceCurrent` itself |
| D-6 | `requestStep` calls `navigation.moveInPlace { [weak self] in self?.startIdentitySwitch(work) }`; with `navigation` nil it runs `startIdentitySwitch(work)` at once; its `guard !isTranscribing` goes | One path: the check waits on work in flight (D-1); nil only off screen and in model tests; `[weak self]` as `goBack()` | Keeping the composer's own transcribing guard beside the check |
| D-7 | In `CitationComposerView`, `.workspaceLeaveGuard(model)` is replaced in place (before `.task`) by `.onAppear { model.navigation = navigation }` and `.pvUnsavedWork(.asked(model.unsavedEntry))`; nothing clears `navigation` on disappear (it is `weak`) | As `PromoteView` does; `.task { prepare() }` writes the entry through `followArtifact`, so `navigation` is set first | Setting it in `init` — the environment is not readable there |
| D-8 | `saveCitation` keeps its own move only when `!fields.isDirty` after the save (replacing `guard !shouldHoldLeave`); its toast stays where it is, before the move | Text typed during the save stays on the page, as `PVInlineDraft.save` keeps it; a leave that waited on the save goes first and `goAfterSave` then does nothing, while the toast still says truly that the save went through, as today | Letting `goAfterSave` ask "Discard changes?" for that text; dropping the toast when the move is not the save's |
| D-9 | The label is "the changes to this citation" (`L10n.CitationComposer.unsavedChanges`) | Reads in the "This discards" sentence like `L10n.Metadata.unsavedChanges`; app copy writes "citation" in lower case | Naming the Citation's ref — a new Citation has none |
| D-10 | Opening the composer from a card with a typed row needs no change | The composer is still its own place, so `go(to:)` asks the check, where the graph's row entry is asked; S19-28 keeps this when the composer joins the graph's place | — |

**Rules this plan bends.** Working rule "Auto Transcribe holds every leave while it runs": until S19-29 adds the limit, a transcription longer than the check's 30-second wait ends the leave as Keep editing with nothing shown (`show` is `{}`). The user accepted the gap until S19-29 (user, 2026-12-16). STEP-6 records it on S19-29's scope entry, which closes it.

## 6. Design

### Codebase fit

| New *(this PR adds)* | Kind | Closest existing | Why not reuse or extend it |
| --- | --- | --- | --- |
| `PendingNavigation.inPlace` *(new)* | enum case | `PendingNavigation.location`, `.back` | Extends the enum the check already holds (working rule); after this PR only tests read `held`'s case, which keeps a held leave legible in them |
| `WorkspaceNavigation.moveInPlace(_:)` *(new)* | func | `goBack()`, `replaceCurrent(with:)` | `goBack()`'s shape with a caller's step; `replaceCurrent` must stay unguarded |
| `CitationComposerModel.unsavedEntry` *(new)* | computed `PVUnsavedAsked` | `SourceTypePageModel.unsavedEntry`, `PVInlineDraft.unsavedEntry(label:)` | The composer's fields are a `CitationFieldsDraft`, not a `PVInlineDraft`, so the draft's builder does not apply |
| `CitationComposerModel.isWorkInFlight` *(new)* | computed Bool | `citationSaveBlocked` (same expression) | `citationSaveBlocked` keeps its name for the Save button and reads it |
| `CitationFieldsDraft.saveFailed` *(new)* | stored Bool | `CitationFieldsDraft.error`, `PVInlineDraft.saveFailure` | `error` also holds delete errors; the draft is not a `PVInlineDraft` |
| `L10n.CitationComposer.unsavedChanges` *(new)* | L10n key `citationComposer.unsaved.changes` | `L10n.Metadata.unsavedChanges` | Each page names its own work |

**Builds on.** The window's list and check (`PVUnsavedWork`, `WorkspaceLeaveCheck`), `PVUnsavedState.of(saving:dirty:)`, the asked-entry precedent above.

**Deletes.**
- `WorkspaceNavigation.swift`: `protocol WorkspaceLeaveGuard`, `WorkspaceLeaveGuardInstall`, `View.workspaceLeaveGuard(_:)`, `heldGuardReply`, `resumeHeldNavigation()`, `cancelHeldNavigation()`.
- `CitationComposerModel.swift`: the `WorkspaceLeaveGuard` extension (`shouldHoldNavigation`, `discardLeaveChanges`, `keepEditingAfterLeave`), `PendingLeave`, `pendingLeave`, `ComposerPresented.leave` (and its arms in `suspendedDialog`, `sheet(in:)` and any other `switch` over `ComposerPresented`), `leaveGate`, `hasUnsavedDocumentWork`, `shouldHoldLeave`, `unsavedSummary`.
- `CitationComposerModel+Metadata.swift`: `metadataSheetIsChanged` (no caller left).
- `CitationComposerView.swift`: `.workspaceLeaveGuard(model)` and the composer's `.workspaceLeaveConfirm(…)`.
- `L10n.swift`: `leaveTitle`, `leaveDiscard`, `leaveKeepEditing`, `unsavedSummary(citationDirty:transcribing:)`; their six keys in `Localizable.xcstrings`.
- Tests: `HoldGuard`, `PageShown`, `GuardedPage`, `WorkspaceLeaveGuardInstallTests`' four bridge tests and its `host`/`hidePage` helpers if no remaining test reads them; `leaveConfirmOverTheSheetReturnsToIt`; `unsavedSummaryNamesRunningTranscription`; `menusDisabledWithUnsavedWork` (no menu is disabled by unsaved work; T-7 covers its asserts).

**Next adds.** S19-28 mounts the composer inside the graph's place with this entry unchanged; Done and Edit become moves within one place and still ask through `go(to:)`. S19-29 adds Cancel and the limit, and renames or rewords the check's "saving" names, with the transcription already reporting through D-1.

### Reach

| New path or state | Destination | Checked |
| --- | --- | --- |
| A held leave whose `held` is `.inPlace` | `WorkspaceLeaveCheck` (asked entries, sheets, Quit replacing it) | The check never reads the payload (only tests read `held`); a leave asked while it is held replaces it and ends it as Keep editing, so the switch does not run (T-1) |
| The composer's switch waits on a running save or transcription | `requestStep` → `moveInPlace` | Pickers are disabled while transcribing (`CitationComposerEvidenceColumn`), so only `beginNewCitation` reaches it; it runs once the wait ends |
| Quit or Sign out with the composer dirty | `LeaveCommands`, `applicationShouldTerminate` | They read the same list, so they now ask the window's question over the composer (they asked through the bridge before) |

### Scale

None — no write, list or loop changes; the entry's closures read fields on the model.

### Edges

- **Assumptions.** The check asks entries that ask themselves first, then raises one confirm over dirty asked entries. Every composer dialog is a `pvSheet` that asks itself first when it is up: the metadata sheet (`pvFormDialog`), the Auto Transcribe and paste confirms (`pvConfirm`) and Delete impact (`pvDeleteImpact`); a running delete reports through its sheet's own saving, not through the composer's entry.
- **Neighbors.** A clean composer switches with no question (T-2); a dirty one asks (T-2, T-3).
- **Removed inputs.** A held in-place move that Discard runs reverts the fields first, then switches (T-2). A delete error on clean fields is no failed save (T-5).
- **Real data / Untrusted size.** None — no table-driven rule, nothing read from outside.

### Schema

None — no catalog change.

### Go core

None — Swift only.

### FFI

None —

### macOS

| Building block | Component | Home | Notes |
| --- | --- | --- | --- |
| The question | the window's "Discard changes?" (`PVConfirmCopy.discardChanges(naming:)`) | `OnboardingView` `.workspaceLeaveConfirm` | Unchanged; now names the composer's label |
| The entry | `.pvUnsavedWork(.asked(model.unsavedEntry))` | `CitationComposerView` | D-7 |

```swift
enum PendingNavigation {
    // the existing cases stay
    /// A move that rewrites the current entry in place (the composer switching Citation or
    /// Artifact): asked like a move, then its step writes the entry.
    case inPlace
}

extension WorkspaceNavigation {
    /// True when it ran now; false when a question or a running save holds it.
    @discardableResult
    func moveInPlace(_ step: @escaping @MainActor () -> Void) -> Bool
}
```

States: no change while nothing is unsaved. Accessibility: the window's confirm is already labelled.

### Strings

L10n key *(new)*: `L10n.CitationComposer.unsavedChanges` = "the changes to this citation" (comment: "Names the unsaved edits of the open Citation, mid-sentence, in the Discard changes confirm"). Removed: the four members and six keys in Deletes. The window's title and buttons ("Discard changes?", "Discard", "Keep editing") replace "Discard and leave".

## 7. Steps

Every step leaves `scripts/test.sh swift-build` passing (it builds the app and `ProvenenciaTests`): a step that deletes a name rewrites, in the same step, the tests that read it.

**STEP-1 — A held in-place move**
Files: `macos/App/Features/Workspace/WorkspaceNavigation.swift`, `macos/ProvenenciaTests/WorkspaceNavigationTests.swift`. Skill: `add-workspace-location`, `add-swift-test`.
Do: add `PendingNavigation.inPlace` and `moveInPlace(_:)` (D-4, D-5); write T-1.
Check: `scripts/test.sh swift -only-testing:ProvenenciaTests/WorkspaceNavigationTests` passes.

**STEP-2 — The composer's asked entry**
Files: `CitationComposerModel.swift`, `CitationFieldsDraft.swift`, `L10n.swift`, `Localizable.xcstrings`, `CitationComposerModelTests.swift`. Skill: `add-localized-string`, `add-swift-test`.
Do: add `isWorkInFlight` (D-1, `citationSaveBlocked` reads it), `CitationFieldsDraft.saveFailed` (D-2), `unsavedEntry` (D-1, D-2, D-3) in an extension at the end of the model file, and the label key (D-9); write T-4, T-5. Leave the guard in place for now.
Check: `scripts/test.sh swift -only-testing:ProvenenciaTests/CitationComposerModelTests` passes; `python3 scripts/check-localizable-xcstrings.py` passes.

**STEP-3 — Switching goes through the check**
Files: `CitationComposerModel.swift`, `CitationComposerView.swift`, `CitationComposerModelTests.swift`.
Do: `requestStep` per D-6; `saveCitation` per D-8; the view per D-7, and remove the composer's `.workspaceLeaveConfirm`. Rewrite `dirtyCitationSwitchAsks` (T-2) and `steppingWithDirtyCitationFieldsAsks` (T-3).
Check: `scripts/test.sh swift -only-testing:ProvenenciaTests/CitationComposerModelTests` passes.

**STEP-4 — The composer's own guard goes**
Files: `CitationComposerModel.swift`, `CitationComposerModel+Metadata.swift`, `CitationComposerEvidenceColumn.swift`, `L10n.swift`, `Localizable.xcstrings`, `CitationComposerModelTests.swift`, `CitationAutoTranscribeTests.swift`.
Do: delete the composer rows of Deletes; reword the `onDone` doc comment ("Returns to the graph; the window's leave check asks first."); remove the four L10n members and six keys. Rewrite the tests in §4's rows that read the deleted names to read `unsavedEntry.state()` or `fields.isDirty` (the metadata sheet test's two `hasUnsavedDocumentWork` asserts become `model.fields.isDirty`; `metadataSheetUnconfirmedInput` drops its `metadataSheetIsChanged` line, `sheet.isDirty` is already asserted); T-6, T-7; delete the three tests in Deletes.
Check: `rg -n "shouldHoldLeave|hasUnsavedDocumentWork|pendingLeave|PendingLeave|leaveGate|unsavedSummary|metadataSheetIsChanged|leaveKeepEditing|leaveDiscard|leaveTitle" macos` prints nothing; `scripts/test.sh swift -only-testing:ProvenenciaTests/CitationComposerModelTests -only-testing:ProvenenciaTests/CitationAutoTranscribeTests` passes.

**STEP-5 — The bridge goes**
Files: `WorkspaceNavigation.swift`, `WorkspaceLeaveCheck.swift`, `macos/App/DesignSystem/Components/Confirm/PVUnsavedWork.swift`, `WorkspaceNavigationTests.swift`.
Do: delete the bridge rows of Deletes. Reword `WorkspaceLeaveCheck`'s step 1 to "(a sheet)", `held`'s doc to "The leave being held; tests read it.", and `WorkspaceLeaveConfirm`'s and `workspaceLeaveConfirm`'s docs to name the window's confirm only. Reword "a save of it is running" to "a save or other work of it is running" in `PVUnsavedState`, `PVUnsavedAsked.state` and `PVUnsavedEntry.Kind.isSaving`, and step 0 of the check's header to "While any entry reports a save or other work running" (S19-29 renames them). In the tests, delete the four bridge tests, `HoldGuard`, `PageShown`, `GuardedPage` and the suite's `host` and `hidePage` helpers; keep `confirmCancelKeepsEditing` and `confirmDiscardingIsNotKeepEditing` in a suite renamed `WorkspaceLeaveConfirmTests`, without `.hostedWindows` (neither hosts a view).
Check: `rg -n "WorkspaceLeaveGuard|workspaceLeaveGuard|heldGuardReply|HeldNavigation" macos` prints nothing; `scripts/test.sh swift -only-testing:ProvenenciaTests/WorkspaceNavigationTests -only-testing:ProvenenciaTests/WorkspaceLeaveCheckTests -only-testing:ProvenenciaTests/LeaveCommandsTests` passes; `scripts/lint.sh` prints `lint: PASS`.

**STEP-6 — Docs**
Files: `docs/macos-client-patterns.md`, `.agents/skills/add-workspace-location/SKILL.md`, `docs/deployment-plan/spike-19/deployment-plan.md`, `completed.md`, this plan.
Do: in `macos-client-patterns.md` ("Unsaved work and row commits"), replace the sentence from "The citation composer is bridged" to "answers nothing." with: the Citation composer is an asked entry (`unsavedEntry`: dirty fields; `.saving` while its save or Auto Transcribe runs); switching Citation or Artifact in it is a held in-place move (`moveInPlace`, `PendingNavigation.inPlace`), asked like a move, whose step rewrites the entry; use it for a switch that rewrites the history entry, and `refuseReplacement()` for opening another editor within a page; `replaceCurrent`, `fallbackToSectionRoot` and the follows do not ask. In `add-workspace-location`, replace the last sentence of the Unsaved work bullet with the same in one clause, and reword its "An entry reports `.saving` while its save runs" to "while its save or other work runs". In S19-29's scope entry, add: "Until this PR, a transcription longer than the leave check's 30-second wait drops the leave with nothing shown (accepted in S19-30, user 2026-12-16); this PR's limit closes it." Then the Definition of done's docs lines.
Check: links resolve; `python3 scripts/check-plan-docs.py docs/deployment-plan/spike-19/prs/S19-30-composer-joins-leave-check.md` passes.

Commits: one per behavior. The subject is one full imperative sentence that says what changed for the researcher, ending in a period, like the rest of `git log`. No WIP commits.

## 8. Tests

| ID | Layer | File · test | Case: input → expected | Covers |
| --- | --- | --- | --- | --- |
| T-1 | Swift | `WorkspaceNavigationTests.swift` `moveInPlaceAsksTheCheck` *(new)* | A dirty asked entry; `moveInPlace` → returns false, `held == .inPlace`, `currentLocation` unchanged, step not run; Keep editing → step never runs; again, then `discard()` → entry's discard then step run once; no dirty entry → returns true and step ran; a `goBack()` while held → the in-place step never runs | D-4, D-5 |
| T-2 | Swift | `CitationComposerModelTests.swift` `dirtyCitationSwitchAsks` (rewritten) | A `WorkspaceNavigation()` whose `go(to:)` is `.citationComposer` on this graph naming `art-0` and `cit-b`; `model.navigation = navigation`; `navigation.leaveCheck.work.add(.asked(model.unsavedEntry))`. CIT-B, "unsaved note"; `selectCitation("cit-a")` → `leaveCheck.ask?.labels == ["the changes to this citation"]`, `held == .inPlace`, CIT-B and text kept; `keepEditing(showing: true)` → same; again, then `discard()` and `awaitIdentitySwitch()` → CIT-A, "A", not dirty, `currentLocation.citationId == "cit-a"`, `canGoBack` unchanged | AC-1.1, AC-1.2, AC-1.4, AC-1.5 |
| T-3 | Swift | `CitationComposerModelTests.swift` `steppingWithDirtyCitationFieldsAsks` (rewritten) | T-2's fixture on `cit-1`; `requestSelectArtifact("art-1")` with "unsaved" → asks; `keepEditing(showing: true)` keeps `cit-1`, `art-0` and the text | AC-1.6 |
| T-4 | Swift | `CitationComposerModelTests.swift` `aSaveInFlightHoldsTheLeave` *(new)* | A new Citation with text; `store.createCitationHold.isOn = true`; `Task { await model.saveCitation() }`, `await store.createCitationHold.untilSuspended(1)` (`fields.isSaving` is true) → `state() == .saving`; a `WorkspaceLeaveCheck` with the entry: `hold(.back, step:…)` true with `ask == nil`; release → `state() == nil` and the step ran once | AC-2.1, D-1 |
| T-5 | Swift | `CitationComposerModelTests.swift` `entryReportsOnlyAFailedSave` *(new)* | A save with no Artifact selected (`needArtifact`) → `fields.saveFailed`, `saveFailed()` true; `revert()` → false; a delete-impact error (`fields.error = "x"`) on dirty and on clean fields → false (the check's cancel on `saveFailed` is `WorkspaceLeaveCheckTests`') | AC-2.3, D-2 |
| T-6 | Swift | `CitationAutoTranscribeTests.swift` (three reads rewritten) | Paste → `.dirty`; after Auto Transcribe → `.dirty`; while it runs → `.saving` | AC-2.2, D-1 |
| T-7 | Swift | `CitationComposerModelTests.swift` `leaveGuardHoldsDirtyNotUntouchedOrEmpty` → rename `entryIsDirtyOnlyWithChanges` | untouched → nil; typed → `.dirty`; `resetBlank()` → nil | AC-1.7 |

AC-1.3, AC-1.7's Back and Done, AC-1.8, AC-2.2's question and AC-2.4 rest on the manual check: they are the window's existing confirm and `goAfterSave`, which their own suites cover.

Must stay green: everything `scripts/gate.sh` runs. Most likely to break: `CitationComposerModelTests` (tests that call `selectCitation` without a navigation rely on D-6's nil path), `WorkspaceLeaveCheckTests`, `LeaveCommandsTests`.

## 9. Definition of done

```
- [ ] Every AC in §2 is true: test name or manual check line for each
- [ ] Every T-# in §8 exists and passes
- [ ] scripts/lint.sh prints lint: PASS before the implementer reports; the orchestrator's gate.sh --no-perf run, beside review, prints gate: PASS (no perf) (gofmt, go vet, go test, go-verify, Xcode tests with no Swift warning, catalog and plan-doc checks); the orchestrator's one full run on the head merged with main prints gate: PASS (perf.sh runs `go-perf` and `swift-perf` by what the branch changes (`scripts/perf.sh --help`))
- [ ] No Out line was implemented; no code outside §4 / §6 was refactored
- [ ] New user-facing copy is in L10n + Localizable.xcstrings; no stale strings left
- [ ] Sweep: each renamed or deleted name `rg`'d by its old, qualified name across `.agents/`, `.cursor/rules/`, `docs/*.md` and `L10n.swift` with no hit left; `scripts/check-guidance-names.py` passes (lint.sh runs it)
- [ ] Every row of **Rules this plan bends** has the user's answer, and its rule is updated
- [ ] UI matches the brief inventory; no new kit primitive unless the brief marks it New
- [ ] Version bump as the header says (VERSION, core/version.go, MARKETING_VERSION together) — or none
- [ ] This plan: Status → Landed in #N (date); a Landed note lists every difference from the plan
- [ ] deployment-plan.md: map row status; completed.md: one short paragraph of what shipped
- [ ] Brief moved to spike-N/design/archive/ and spike-N/design/README.md updated (if gated) — not gated
- [ ] Domain doc updated if a rule in docs/*.md changed: macos-client-patterns.md and add-workspace-location (STEP-6)
- [ ] PR description: what shipped, AC evidence, deviations, manual check
```

## 10. Manual check

Use the dogfood project's Ross Township parish register (an Artifact with at least two Citations).

1. Graph → Citations control → Edit a Citation. Change its Label; press Back: the window's "Discard changes?" reads "This discards the changes to this citation."; Keep editing keeps the text (AC-1.1, AC-1.2). Back again, Discard: the graph shows; the Label is the saved one (AC-1.3).
2. Change the Label; choose the other Citation in the Citation menu: the same question; Keep editing keeps it; repeat, Discard: the other Citation opens; one Back reaches the graph (AC-1.4, AC-1.5).
3. Change the Label; choose another Artifact: the same question (AC-1.6). With nothing changed, switch Citation and Artifact: no question (AC-1.7).
4. Change the Label; Done: the question; Discard shows the graph (AC-1.8). Change it, Save: the toast, then the graph with the Citation selected (AC-2.4).
5. On a clean Citation start Auto Transcribe, press Back at once: nothing until it ends, then the question (AC-2.2).
6. On the graph, type in a card's Add property row, then Edit a Citation from the control: the question names the row (D-10).

## 11. Risks and stop conditions

| Risk | Mitigation |
| --- | --- |
| A test that switched Citation during a transcription relied on the composer ignoring it | D-6's nil path runs at once off screen; if such a test fails, stop (below) |

**Stop and report if:**

- A caller of `WorkspaceLeaveGuard`, `workspaceLeaveGuard` or `heldGuardReply` exists outside the composer and the tests in §4.
- `ComposerPresented.leave` is matched somewhere that cannot simply drop the arm (a dialog restore depends on it).
- A test fails because `requestStep` no longer ignores a switch while transcribing.
- The window's confirm does not show over the composer while its metadata sheet is closed (the entry did not install).

## 12. Open questions

None.

## 13. PR

**Title:** S19-30 — The composer joins the window's leave check
**Body:** objective in one sentence; what shipped against US-1 and US-2; AC evidence; deviations from the plan; manual check; `Plan: docs/deployment-plan/spike-19/prs/S19-30-composer-joins-leave-check.md`.
