# S19-29 — Auto Transcribe can be stopped

**Status:** Landed in #1318 (2026-12-17)
**Spike / slice:** Spike 19 · Slice 4 — The Citation editor
**Map row:** [`../deployment-plan.md`](../deployment-plan.md#pr-map)
**Brief:** [S19-D12](../design/archive/S19-D12-auto-transcribe-cancel.md), board agreed 2026-12-17
**Board:** the Evidence graph board, https://claude.ai/artifact/VTZV29RdLdoNapYLDiEEZd, page "Citation composer", frames `at-1`, `at-2a` and `at-2b`, with its "Notes for the implementer" (`ce-6`: build it the macOS way, not pixel for pixel). The implementer opens the link; §6 macOS copies what the code needs
**Depends on:** S19-17 (landed [#1307](https://github.com/Jake-Robins-Studios/provenencia/pull/1307)), S19-D12 (agreed 2026-12-17)
**Blocks:** —
**Branch:** `s19-29-auto-transcribe-cancel`
**Version bump:** minor — a Cancel button and a time limit on Auto Transcribe ([`docs/versioning.md`](../../../versioning.md)); the next minor after `main` at implementation
**Skills to load:** [`add-workspace-location`](../../../../.agents/skills/add-workspace-location/SKILL.md), [`add-ui-component`](../../../../.agents/skills/add-ui-component/SKILL.md), [`add-localized-string`](../../../../.agents/skills/add-localized-string/SKILL.md), [`add-swift-test`](../../../../.agents/skills/add-swift-test/SKILL.md)
**Rules that bind:** `.cursor/rules/macos-client.mdc`, `.cursor/rules/swift-tests.mdc`
**Context:** [design](../composer-in-graph.md#leaving-unsaved-work-and-auto-transcribe); working rule "Auto Transcribe holds every leave while it runs, and can be stopped"; [unsaved work](../../../macos-client-patterns.md#workspace-session--place-registry-spike-4); S19-30's [plan](S19-30-composer-joins-leave-check.md) (the composer's asked entry)
**Planned:** 2026-12-17 against `main` @ `ec5a99d`; §4 re-read 2026-12-17 against `main` @ `4348d2c`, after S19-17 landed
**Landed:** `main` was 0.94.2, so the bump is 0.94.2 to 0.95.0. Differences from the plan: (1) T-6 `stopPageWorkEndsTheRun` is in `CitationAutoTranscribeTests`, not `CitationComposerModelTests`, because the fake engine is private to that file. (2) `CitationTranscriptionModel.isTranscribing` became `private(set)`. (3) T-5 and T-9 are parameterized over Swift arguments rather than two tests.
**Review:** [`S19-29-auto-transcribe-cancel.review.md`](S19-29-auto-transcribe-cancel.review.md) — fits with changes, two rounds, every finding answered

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

A researcher who starts Auto Transcribe on a large image can stop it. A Cancel button beside the running button stops the reading itself, writes nothing and drops a Back pressed while it ran; after 30 seconds it stops on its own with today's failure callout. While it runs, every leave still waits for it (S19-30 built that).

**Why now.** Bar 13 of the spike. Since S19-30, a transcription longer than the leave check's 30-second wait drops a leave with nothing shown (accepted until this PR, user 2026-12-16); the limit closes it.

**What stays.** The button, its spinner, the replace and whole-page confirms, the "Nothing was found" callout, which controls are off while it runs, Paste from selection, and the check's names `PVUnsavedState.saving` and `Kind.isSaving` (D-7).

## 2. User stories

**US-1.** As a researcher, when Auto Transcribe is taking too long, I press Cancel so that I can go on working.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-1.1 | An image Citation, transcription "Margt.", Auto Transcribe running → Cancel | Not running at once; transcription "Margt."; no callout; Auto Transcribe on; VoiceOver speaks "Auto transcribe stopped." |
| AC-1.2 | The reading finishes after Cancel with "Thos. Hale" | Nothing is written: transcription stays "Margt." |
| AC-1.3 | Back pressed while it runs (the composer waits), then Cancel | The composer stays; the history is where it was; a later Back leaves as usual |
| AC-1.4 | Cancel, then Auto Transcribe again at once | The second reading fills the transcription; the first writes nothing |
| AC-1.5 | Not running | No Cancel button (brief AT-1) |

**US-2.** As a researcher, when the reading never finishes, it stops on its own so that the composer never hangs.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-2.1 | Running for `WorkspaceLeaveCheck.waitLimit` (30 s) | Stops; the callout "Provenencia couldn’t read this image. The transcription is unchanged."; transcription unchanged |
| AC-2.2 | Back pressed at 5 s, fields clean, the limit reached | The Back happens once it stops (no question) |
| AC-2.3 | Back pressed, the label changed, the reading ends | "Discard changes?" asks, as for any dirty leave |
| AC-2.4 | The reading finishes at 10 s | The text fills; no limit fires later |

## 3. Scope

| In | Covered by |
| --- | --- |
| Cancel beside the running button, its help and VoiceOver (AT-1, AT-4, AT-W1) | STEP-5, AC-1.1, AC-1.5 |
| Cancel stops the reading, writes nothing, drops a waiting leave (AT-2) | STEP-3, STEP-4, AC-1.1 to AC-1.4 |
| The 30-second limit and the failure callout (AT-3) | STEP-3, AC-2.1 to AC-2.4 |
| One limit for the run and the check's wait; the limit settles the wait when nothing is saving any more | STEP-2, D-1, D-2 |
| `LatestCall`'s delay takes an injected sleep; the four timers that sleep then act hold a `LatestCall` | STEP-1, D-3 |
| Vision's request cancelled | STEP-2, D-4 |
| A page that goes away stops its reading | STEP-4, D-6 |
| Docs: the check's header, `macos-client-patterns.md`, `add-workspace-location` | STEP-6 |

| Out | Home |
| --- | --- |
| A progress bar, countdown or estimate | not planned (brief §2.2) |
| A faster or remote transcriber | not planned (map scope entry) |
| Renaming `PVUnsavedState.saving`, `Kind.isSaving`, `of(saving:dirty:)` | not planned (D-7) |
| Cancel for Paste from selection (instant) | not planned |
| Auto Transcribe on a PDF page | not planned |
| Moving focus when Cancel goes; focus is left as the system leaves it | not planned |

## 4. Current state

Read at `4348d2c`, with S19-17 landed. S19-17 moved the metadata into a panel beside the Citation panel and left every row below as it was at `ec5a99d`: the Transcription field, `readingAction` and its overlay are where they were, and `OCREngine`, `VisionOCREngine`, `CitationTranscriptionModel`, `LatestCall` and `WorkspaceLeaveCheck` are unchanged.

| Area | Where | Today |
| --- | --- | --- |
| Engine contract | `macos/App/Features/OCR/OCREngine.swift` `OCREngine.recognizeText(in:)` | Says nothing about cancellation |
| Vision adapter | `macos/App/Features/OCR/VisionOCREngine.swift` `VisionOCREngine.recognizeText(in:)` | Runs `VNRecognizeTextRequest` in a `Task.detached`; cancelling the caller reaches neither the detached task nor the request |
| The run | `macos/App/Features/CitationComposer/CitationTranscriptionModel.swift` `runAutoTranscribe()`, stored `isTranscribing`, `ocrMessage` | One `async` function awaited from an unstored `Task`; no handle, no limit; a result always writes |
| Starting it | `CitationComposerModel.swift` `requestAutoTranscribe()`, `confirmAutoTranscribe()` (each `Task { await transcriptions.runAutoTranscribe() }`), `runAutoTranscribe()` (only tests call it) | No way to stop; tests bypass the button's path |
| Asked entry | `CitationComposerModel.swift` `unsavedEntry`, `isWorkInFlight` | `.saving` while `fields.isSaving || isTranscribing`; right as it is |
| Page gone | `CitationComposerModel.swift` `cancelIdentitySwitch()`; `CitationComposerView.swift` `.onDisappear` | Drops the identity switch only; a reading runs on |
| Button | `CitationComposerEvidenceColumn.swift` `readingAction`, `transcriptionColumn` | `PVButton` primary `.sm` with `loading: model.isTranscribing`, overlaid top-trailing on the Transcription field |
| Leave check | `macos/App/Features/Workspace/WorkspaceLeaveCheck.swift` `init(saveWaitLimit: Duration = .seconds(30), sleep:)`, `beginWait`, `endWait`, private `waitLimit: Task`, `waitLimitReached(turn:)`, header lines 19–21 (how a held leave ends as Keep editing) | No caller passes `saveWaitLimit:`; the limit firing after the covered saves ended still drops the leave |
| Navigation | `macos/App/Features/Workspace/WorkspaceNavigation.swift` `moveInPlace(_:)`, `goAfterSave(from:to:)` | Features reach the check through named methods; none ends a held leave |
| Timers | `PVToastList.startTimer(for:)`, `PVClipboardCopyState.copy(_:rich:)` and `cancel()`, `WorkspaceLeaveCheck.beginWait`; `macos/App/Platform/LatestCall.swift` `start(after:_:apply:)` | Three hand-written "sleep, then act unless cancelled" tasks beside `LatestCall`, whose own delay calls `Task.sleep` directly, so no test can drive it |
| Strings | `macos/App/Platform/L10n.swift` `L10n.CitationComposer.autoTranscribe`, `autoTranscribeFailed`, `cancel`; `macos/App/Resources/Localizable.xcstrings` | No Cancel copy for the run |
| Tests | `macos/ProvenenciaTests/CitationAutoTranscribeTests.swift` (`makeModel`, `FakeOCREngine` with `FakeHold`, about 12 `runAutoTranscribe()` calls, `aStaleSaveFailureDoesNotDropALeaveThatWaitedOnTranscribe`); `CitationComposerModelTests.swift` (`cancelIdentitySwitch` at line 1255); `WorkspaceLeaveCheckTests.swift` (`aSaveOutlastingTheLimitEndsTheLeave`); `LatestCallTests.swift`; `PVToastListTests.swift`; `PVClipboardButtonTests.swift`; `LeaveCheckFixtures.swift` `WorkspaceLeaveCheck.testing(sleep:)`; `TempFolders.attachedNavigation(uuid:leaveCheck:)`; `ManualSleep.swift` | Nothing cancels or times out |

**Precedent.** `ArtifactViewerModel`'s text-layer check (`ArtifactViewerModel.swift` line 234: a `Task.detached` inside a `LatestCall`, `withTaskCancellationHandler { await work.value } onCancel: { work.cancel() }`) for cancellation into detached work; `CitationComposerModel.identitySwitch` (a `LatestCall` whose one apply clears its flag); `CitationComposerModel.awaitIdentitySwitch()` for a settle-only test hook; `refusalCount` with `pvAnnounce(_:trigger:)` (`SourcePageNotesView.swift`) for speaking a repeated cause.

## 5. Decisions

| ID | Decision | Why | Rejected |
| --- | --- | --- | --- |
| D-1 | `WorkspaceLeaveCheck.waitLimit` *(new)*, a 30 s static, is the one limit: the check's wait and the run read it; `saveWaitLimit` goes | The owner of the wait owns its length; no caller can set another | A constant on `PVUnsavedWork`, the kit list, which knows no time |
| D-2 | The end of `savesChanged` after its saving check becomes one private `settleWait(turn:)` *(new)*: a failed covered save cancels the leave and shows it, else `endWait()` then the walk or `finish()`. When the limit fires: any entry still saving (the same check as `savesChanged`) → Keep editing, showing it, as today; none → `settleWait` | The run stops first, but the check hears of it one main-actor hop later; one check and one settle path, and the limit always ends the wait | Handing the limit to `savesChanged`, which re-arms a wait whose timer is spent |
| D-3 | `LatestCall.init(sleep:)` *(new parameter, default `Task.sleep`)*: its `after:` delay goes through it. `LatestCall.fire(after:_:)` *(new)* is `start(after:)` with no work and an apply that runs the action. The run's limit, the check's wait, `PVToastList` (one per toast) and `PVClipboardCopyState` hold a `LatestCall` | One mechanism for "wait, then act, dropped by a restart or `cancel()`" (`macos-client-patterns.md`: no hand-rolled generation counters) | A new timer type beside `LatestCall` |
| D-4 | `VisionOCREngine` follows the `ArtifactViewerModel` precedent and also cancels the request: a private `final class RecognitionCancel: @unchecked Sendable` *(new)* holds the request and a `cancelled` flag under an `NSLock`; `onCancel` sets the flag, calls `request.cancel()` and cancels the detached task; the detached task reads the flag before and after `perform` and throws `CancellationError` when it is set | Working rule: Cancel stops the recognition itself | Dropping the result while Vision runs on |
| D-5 | Cancel calls `WorkspaceNavigation.stayAfterStoppedWork()` *(new)*, which ends any held leave as Keep editing with nothing shown, then stops the run. With no run, Cancel does nothing. The limit drops no leave | The user, 2026-12-17: Cancel drops the Back; the limit only ends the run | Cancel lets the Back go on (user chose against); the model calling `leaveCheck` directly |
| D-6 | `cancelIdentitySwitch()` becomes `stopPageWork()` *(rename)*: it drops the identity switch and ends a running reading without speaking | A page that goes away writes nothing and leaves no Vision work running | A second disappear hook |
| D-7 | The check's "saving" names stay; S19-30's docs ("a save or other work") stand | Every other entry's work is a save; a rename touches about 50 lines for one entry | Renaming `.saving` |
| D-8 | After Cancel no callout shows and VoiceOver speaks `autoTranscribeStopped` once per Cancel; the limit sets `ocrMessage` to `autoTranscribeFailed` | The user, 2026-12-17; the working rule | A "stopped" callout |
| D-9 | Cancel is a secondary `PVButton`, not an icon button | Brief AT-1 and its inventory | `PVIconButton` |
| D-10 | Tests start a run through `startAutoTranscribe()` and wait with `awaitAutoTranscribe()` *(new, settle only)*; `runAutoTranscribe()` goes from both models | Tests take the button's path; precedent `awaitIdentitySwitch()` | Keeping a test-only start |

**Rules this plan bends.** None.

## 6. Design

### Codebase fit

| New *(this PR adds)* | Kind | Closest existing | Why not reuse or extend it |
| --- | --- | --- | --- |
| `LatestCall.init(sleep:)`, `LatestCall.fire(after:_:)` *(new)* | parameter / func | `LatestCall.start(after:_:apply:)` | Extended: `fire` is `start` with no work |
| `WorkspaceLeaveCheck.settleWait(turn:)` *(new, private)* | func | the end of `savesChanged(turn:)` | Extracted so the limit and a save's end share it |
| `WorkspaceLeaveCheck.waitLimit` *(new)* | static | the `.seconds(30)` default | It replaces it |
| `WorkspaceNavigation.stayAfterStoppedWork()` *(new)* | func | `moveInPlace(_:)` | That one asks a move; this ends one |
| `CitationTranscriptionModel.startAutoTranscribe()`, `stopAutoTranscribe()`, `endRun(message:)`, `stopCount`, `awaitAutoTranscribe()` *(new)*; `init`'s `sleep:` | func / property | `runAutoTranscribe()` | It goes (D-10) |
| `CitationComposerModel.stopAutoTranscribe()`, `awaitAutoTranscribe()` *(new)*; `init`'s `sleep:` | func | `cancelAutoTranscribeConfirm()` | That one closes the replace confirm |
| `RecognitionCancel` *(new, private)* | type | `ArtifactViewerModel`'s cancel forwarding | That cancels a task; Vision's request also needs `cancel()` |
| `L10n.CitationComposer.autoTranscribeCancel`, `autoTranscribeCancelHelp`, `autoTranscribeStopped` *(new)* | key | `L10n.CitationComposer.cancel` | Its comment names another action; one key per use |
| `VisionOCREngineTests.swift` *(new)* | test file | `CitationAutoTranscribeTests` | That suite uses a fake engine |

```swift
// LatestCall
init(sleep: @escaping @MainActor (Duration) async -> Void = { try? await Task.sleep(for: $0) })
/// Runs `action` after `delay` unless `cancel()` or a newer start or fire came first.
func fire(after delay: Duration, _ action: @escaping @MainActor () -> Void)
```

**Builds on.** `LatestCall`; `ManualSleep`; `pvAnnounce(_:trigger:)`; S19-30's asked entry, which already reports the run as `.saving`.
**Deletes.** `WorkspaceLeaveCheck.saveWaitLimit` (parameter and stored property) and its private `waitLimit` task (a `LatestCall` named `waitTimer` replaces it); the hand-written tasks in `PVToastList` (`timers`' values) and `PVClipboardCopyState` (`reset`); both `runAutoTranscribe()`; the two unstored `Task { await transcriptions.runAutoTranscribe() }`; the name `cancelIdentitySwitch`.
**Next adds.** None named.

### Reach

| New path or state | Destination | Checked: resets on the new id · handles a missing referent · shows the state |
| --- | --- | --- |
| A run ended mid-way (Cancel, limit, page gone) | `CitationTranscriptionModel.endRun(message:)` | `isTranscribing` false at once; `LatestCall` drops a late result; Vision's request is cancelled |
| Cancel while a leave is held | `stayAfterStoppedWork()` → `leaveCheck.keepEditing(showing: false)` | Ends whatever leave is held, a held Quit included, as Keep editing (D-5: the researcher chose to stay) |
| Switching Citation while it runs | unchanged | The pickers are off while it runs |

### Scale

None — one reading per composer; no write, list or loop changes.

### Edges

- **Assumptions.** A leave can only be pressed after the run starts, so the run's limit fires first; D-2 makes the order not matter, and the limit still ends a wait when another entry is saving (T-9). `LatestCall` drops a result once `cancel()` or a newer start ran (T-1, T-4). `LatestCall` drops a fire by its generation, not by `Task.isCancelled`, so `ManualSleep`, which ignores cancellation, cannot fire a dropped one (T-10).
- **Neighbors.** A result just before Cancel: written; Cancel then finds no run and does nothing, so a waiting leave is not dropped. A result just after Cancel: dropped (T-1). A result before the limit: the limit is cancelled (T-3). Text typed while it runs: kept by Cancel and the limit; a result still replaces it, as today.
- **Removed inputs.** The page goes away mid-run: the run ends, nothing writes, nothing is spoken (T-6).
- **Real data.** None — no table-driven rule.
- **Untrusted size.** The image is bounded today (`OCRImage.isOversized`, the decode's refusal); the limit bounds the time.

### Schema

None — no catalog change.

### Go core

None — Swift only.

### FFI

None —

### macOS

| Building block | Component | Home | Notes |
| --- | --- | --- | --- |
| Cancel (AT-1) | `PVButton(L10n.CitationComposer.autoTranscribeCancel, variant: .secondary, size: .sm)` | `CitationComposerEvidenceColumn.readingAction` | In an `HStack` left of Auto Transcribe, only while `model.isTranscribing`; `.help` and accessibility label `autoTranscribeCancelHelp`; id `citationComposer.stopAutoTranscribe`; calls `model.stopAutoTranscribe()` |
| Auto Transcribe | `PVButton` primary `.sm`, `loading:` | same | Unchanged |
| Stopped announcement | `pvAnnounce(_:trigger:)` | the `VStack` `transcriptionColumn` returns | Text `autoTranscribeStopped`, trigger `model.transcriptions.stopCount` |
| Limit callout (AT-3) | `PVCallout` warning | `transcriptionColumn` | Unchanged; shows `autoTranscribeFailed` |

`CitationTranscriptionModel`:

```swift
init(fields: CitationFieldsDraft, artifactViewer: ArtifactViewerModel, ocrEngine: any OCREngine,
     sleep: @escaping @MainActor (Duration) async -> Void = { try? await Task.sleep(for: $0) })
private(set) var isTranscribing = false
private(set) var stopCount = 0
private let recognition = LatestCall()      // the engine call
private let limit: LatestCall              // LatestCall(sleep: sleep)
func startAutoTranscribe()   // the crop as today; isTranscribing = true; recognition.start(the engine call, apply: the result);
                             // limit.fire(after: WorkspaceLeaveCheck.waitLimit) { endRun(message: autoTranscribeFailed) }
func stopAutoTranscribe()    // guard isTranscribing; endRun(message: nil); stopCount += 1
func endRun(message: String?)    // the one end: recognition.cancel(), limit.cancel(), isTranscribing = false, ocrMessage = message
func awaitAutoTranscribe() async // await recognition.settle()
```

The apply writes a non-empty result into `fields.transcription`, then `endRun(message: nil)`; an empty result ends with `autoTranscribeNothingFound`, an error with `autoTranscribeFailed`, as today. `CitationComposerModel.init` takes `sleep:` after `ocrEngine:` and passes it on. `CitationComposerModel.stopAutoTranscribe()`: `guard isTranscribing`; `navigation?.stayAfterStoppedWork()`; `transcriptions.stopAutoTranscribe()`. `stopPageWork()` drops the identity switch and, while running, calls `transcriptions.endRun(message: nil)`. Accessibility: Cancel is a Tab stop before Auto Transcribe. Wide: unchanged (AT-W1).

### Strings

L10n keys *(new)* in `L10n.CitationComposer`: `autoTranscribeCancel` = "Cancel"; `autoTranscribeCancelHelp` = "Stop Auto transcribe"; `autoTranscribeStopped` = "Auto transcribe stopped.". Removed: none.

## 7. Steps

**STEP-1 — `LatestCall` as the one timer**
Files: `macos/App/Platform/LatestCall.swift`, `PVToastList.swift`, `PVClipboardButton.swift`, `LatestCallTests.swift`. Skill: `add-swift-test`.
Do: D-3; `PVToastList` holds `[PVToastEntry.ID: LatestCall]` built with its `sleep`; `PVClipboardCopyState` holds one. Behavior unchanged.
Check: T-10, `LatestCallTests`, `PVToastListTests` and `PVClipboardButtonTests` pass.

**STEP-2 — The check owns the limit; Vision stops when cancelled**
Files: `WorkspaceLeaveCheck.swift`, `WorkspaceLeaveCheckTests.swift`, `OCREngine.swift`, `VisionOCREngine.swift`, `VisionOCREngineTests.swift` *(new)*.
Do: D-1 (the wait runs on a `LatestCall` named `waitTimer`, built with the check's `sleep`); D-2; D-4. `OCREngine`'s doc adds "An engine stops and throws `CancellationError` when its task is cancelled." `VisionOCREngine`'s doc "Tests inject a fake ``OCREngine`` and never construct this." becomes "Tests inject a fake ``OCREngine``; `VisionOCREngineTests` constructs this only to cancel it before it reads."
Check: `scripts/test.sh swift -only-testing:ProvenenciaTests/VisionOCREngineTests -only-testing:ProvenenciaTests/WorkspaceLeaveCheckTests` passes.

**STEP-3 — The run can be stopped**
Files: `CitationTranscriptionModel.swift`, `CitationComposerModel.swift` (the start calls, `awaitAutoTranscribe`, `init`'s `sleep:`), `CitationAutoTranscribeTests.swift`.
Do: §6 macOS's sketch; `requestAutoTranscribe()` and `confirmAutoTranscribe()` call `transcriptions.startAutoTranscribe()`; D-10: `makeModel` gains `sleep:` (default `ManualSleep().sleep`), and each `await model.runAutoTranscribe()` becomes `model.transcriptions.startAutoTranscribe()` then `await model.awaitAutoTranscribe()`. The two `let task = Task { await model.runAutoTranscribe() }` sites (`disabledWhileRunningAndLocatorHeld`, T-8) become `model.transcriptions.startAutoTranscribe()` (running at once, so their `waitUntil { model.isTranscribing }` goes), and `await task.value` becomes `await model.awaitAutoTranscribe()` after the release.
Check: T-1 to T-4 pass; the file's other tests pass.

**STEP-4 — Cancel, a held leave, a page gone**
Files: `WorkspaceNavigation.swift`, `CitationComposerModel.swift`, `CitationComposerView.swift`, `CitationComposerModelTests.swift`, `CitationAutoTranscribeTests.swift`.
Do: D-5 (`stayAfterStoppedWork()` calls `leaveCheck.keepEditing(showing: false)`); `CitationComposerModel.stopAutoTranscribe()` and `stopPageWork()` per §6; D-6 at its three uses (the model, the view's `.onDisappear`, the test at line 1255).
Check: T-5, T-6 and `CitationComposerModelTests` pass.

**STEP-5 — The Cancel button**
Files: `CitationComposerEvidenceColumn.swift`, `L10n.swift`, `Localizable.xcstrings`. Skills: `add-ui-component`, `add-localized-string`.
Do: §6 macOS and Strings, as `at-1` draws it.
Check: `scripts/lint.sh` prints `lint: PASS`; manual check 1.

**STEP-6 — Docs**
Files: `WorkspaceLeaveCheck.swift` (header), `docs/macos-client-patterns.md`, `.agents/skills/add-workspace-location/SKILL.md`, `composer-in-graph.md`, `completed.md`, `deployment-plan.md`, this plan, `design/README.md`, the brief.
Do: the header's step 0 ends "after `waitLimit`; once nothing it covered is saving, the limit settles the wait instead"; its Keep-editing list (lines 19–21) adds "an entry whose running work the researcher stops (`WorkspaceNavigation.stayAfterStoppedWork()`)". In the patterns doc's "Unsaved work and row commits", "the wait ends as Keep editing after 30 seconds" becomes "the wait ends as Keep editing after `WorkspaceLeaveCheck.waitLimit` (30 seconds); work an entry can stop, as Auto Transcribe, stops within the same limit; an entry whose running work the researcher stops ends a waiting leave as Keep editing (`stayAfterStoppedWork()`)". In `add-workspace-location`'s Unsaved work bullet, after "a save in flight holds a leave until it settles" add "(work the entry can stop stops within `WorkspaceLeaveCheck.waitLimit`, and stopping it calls `navigation.stayAfterStoppedWork()`)". The patterns doc's `LatestCall` line ("A call whose newer run supersedes an older one (a search, a count, a preview, a load) holds a `LatestCall`") adds, before "; no hand-rolled", ", and so does a timer that a restart or a cancel drops (`fire(after:_:)`); its `sleep:` takes a `ManualSleep` in tests". In `composer-in-graph.md` ("Auto Transcribe holds every leave") and this map's S19-29 scope entry, `runAutoTranscribe` becomes `startAutoTranscribe` and `saveWaitLimit` becomes `waitLimit`. Then the Definition of done's docs lines.
Check: `python3 scripts/check-plan-docs.py` on the changed docs reports no errors.

Commits: one per behavior. The subject is one full imperative sentence that says what changed for the researcher, ending in a period, like the rest of `git log` ("Restore list scroll after the sort is applied."). No WIP commits.

## 8. Tests

`CitationAutoTranscribeTests` tests that time the run pass their own `ManualSleep` to `makeModel(sleep:)`; a leave test gives the check a second `ManualSleep`, so index 0 of each is its own timer. Each `await sleep.settle()` after the start (and after `check.hold`) before its first `fire`. A test that releases a stopped run waits `await engine.hold.untilSuspended(1)` before the stop, and after `release()` yields 50 times (as `CitationComposerModelTests` line 1163 does) before asserting nothing was written: `awaitAutoTranscribe()` returns at once once the run was stopped.

| ID | Layer | File · test | Case: input → expected | Covers |
| --- | --- | --- | --- | --- |
| T-1 | Swift | `CitationAutoTranscribeTests` `stopEndsTheRunAndWritesNothing` *(new)* | Transcription "Margt.", engine held with "Thos. Hale", start → `stopAutoTranscribe()` → `isTranscribing` false, `unsavedEntry.state()` not `.saving`, `ocrMessage` nil, `stopCount == 1`; release → "Margt." | AC-1.1, AC-1.2, D-8 |
| T-2 | Swift | `CitationAutoTranscribeTests` `theLimitEndsTheRunWithTheFailure` *(new)* | Engine held, start → `sleep.fire(0)` → not running, `ocrMessage == autoTranscribeFailed`, transcription unchanged; release → unchanged | AC-2.1, D-1 |
| T-3 | Swift | `CitationAutoTranscribeTests` `aResultEndsTheLimit` *(new)* | Start, release with "recognized" → filled; the run's `ManualSleep` fired → `ocrMessage` nil | AC-2.4 |
| T-4 | Swift | `CitationAutoTranscribeTests` `startingAgainAfterStopReadsAgain` *(new)* | `engine.result` "first", hold on, start, stop; `engine.result` "second", start; release twice → "second"; `recognizeCount == 2` | AC-1.4 |
| T-5 | Swift | `CitationAutoTranscribeTests` `stopDropsAWaitingLeaveTheLimitLetsItGo` *(new)* | Parameterized over stop and the limit. A navigation from `TempFolders.attachedNavigation(uuid:leaveCheck: .testing(sleep: checkSleep.sleep))`, set as `model.navigation`; the entry added to `check.work`; start; `check.hold(.back, step:)` true. Stop → `isHolding` false, step not run. Limit (`runSleep.fire(0)`) → step run once | AC-1.3, AC-2.2, D-5 |
| T-6 | Swift | `CitationComposerModelTests` `stopPageWorkEndsTheRun` *(new)* | Engine held, start, `stopPageWork()` → not running, `stopCount == 0`; release → nothing written | D-6 |
| T-7 | Swift | `VisionOCREngineTests` `aCancelledReadThrowsBeforeReading` *(new)* | A 10 × 10 `CGImage` drawn with `CGContext`; a `Task` that first waits on a `CheckedContinuation` the test resumes, then calls `VisionOCREngine().recognizeText(in:)`; the test cancels the task, then resumes it → throws `CancellationError` | D-4 |
| T-8 | Swift | `CitationAutoTranscribeTests` `aStaleSaveFailureDoesNotDropALeaveThatWaitedOnTranscribe` (kept, on the new start) | A run that ends with dirty fields raises the question | AC-2.3 |
| T-9 | Swift | `WorkspaceLeaveCheckTests` `theLimitSettlesAWaitWhoseSavesEnded` *(new)* | Parameterized. An `.asksItself(ask: { _ in false }, saving: { box.saving })` entry over a test-local `final class` box (not observed), saving; `hold(.back, step:)`; `box.saving = false`; `sleep.fire(0)` → step run once, `isHolding` false. Second case: a `Draft("a save", state: .saving)` added after the hold as well → the fire ends as Keep editing, step not run | D-2 |
| T-10 | Swift | `LatestCallTests` `fireRunsOnceUnlessCancelledOrRestarted` *(new)* | A `LatestCall(sleep: timer.sleep)`: `fire(after:)`, `timer.fire(0)` → ran once; `fire`, `cancel()`, `timer.fire(1)` → none; `fire`, `fire`, both fired → ran once | D-3 |

Must stay green: everything `scripts/gate.sh` runs. Most likely to break: `CitationAutoTranscribeTests`, `CitationComposerModelTests`, `WorkspaceLeaveCheckTests`, `LatestCallTests`, `PVToastListTests`, `PVClipboardButtonTests`, `CatalogSearchModel`'s tests (its debounce goes through the injected default).

## 9. Definition of done

```
- [ ] Every AC in §2 is true: test name or manual check line for each
- [ ] Every T-# in §8 exists and passes
- [ ] scripts/lint.sh prints lint: PASS before the implementer reports; the orchestrator's gate.sh --no-perf run, beside review, prints gate: PASS (no perf) (gofmt, go vet, go test, go-verify, Xcode tests with no Swift warning, catalog and plan-doc checks); the orchestrator's one full run on the head merged with main prints gate: PASS (perf.sh runs `go-perf` and `swift-perf` by what the branch changes (`scripts/perf.sh --help`))
- [ ] No Out line was implemented; no code outside §4 / §6 was refactored
- [ ] New user-facing copy is in L10n + Localizable.xcstrings; no stale strings left
- [ ] Sweep: each renamed or deleted name `rg`'d by its old, qualified name across `.agents/`, `.cursor/rules/`, `docs/*.md` and `L10n.swift` with no hit left (`cancelIdentitySwitch`, `saveWaitLimit`, `runAutoTranscribe`); `scripts/check-guidance-names.py` passes (lint.sh runs it)
- [ ] Every row of **Rules this plan bends** has the user's answer, and its rule is updated
- [ ] UI matches the brief inventory; no new kit primitive unless the brief marks it New
- [ ] Version bump as the header says (VERSION, core/version.go, MARKETING_VERSION together) — or none
- [ ] This plan: Status → Landed in #N (date); a Landed note lists every difference from the plan
- [ ] deployment-plan.md: map row status; completed.md: one short paragraph of what shipped
- [ ] Brief moved to spike-19/design/archive/ and spike-19/design/README.md updated (if gated)
- [ ] Domain doc updated if a rule in docs/*.md changed: macos-client-patterns.md (STEP-6)
- [ ] PR description: what shipped, AC evidence, deviations, manual check
```

## 10. Manual check

Use an image Artifact of a full register page (2400 × 3200 or larger) with no region, on a Citation with a short transcription.

1. Auto transcribe (confirm the replace). Cancel shows left of the spinning button, as `at-1`; after Cancel the field is as `at-2a`, after 30 seconds as `at-2b`. Press it: the spinner and Cancel go at once, the transcription is as it was, no callout; VoiceOver says "Auto transcribe stopped." (AC-1.1, AC-1.5)
2. Auto transcribe, press Back, then Cancel: the composer stays. Press Back: the graph shows. (AC-1.3)
3. Auto transcribe, press Back, and let it finish: the graph shows once it ends (bar 13).
4. Activity Monitor during step 1: Provenencia's CPU falls within a second or two of Cancel (D-4).
5. At Wide, the field looks the same (AT-W1).

## 11. Risks and stop conditions

| Risk | Mitigation |
| --- | --- |
| `VNRequest.cancel()` does not stop `perform` quickly | Manual check 4; the model no longer waits for Vision either way |
| The run outlives its page | D-6, T-6 |

**Stop and report if:**

- `VNImageRequestHandler.perform` neither returns nor throws after `VNRequest.cancel()` in manual check 4.
- A `PVToastListTests`, `PVClipboardButtonTests` or `LatestCallTests` case needs a changed expectation to pass on `LatestCall` (D-3 changes no behavior).
- The board's `at-1` puts Cancel somewhere AT-1 does not.

## 12. Open questions

None.

## 13. PR

**Title:** S19-29 — Auto Transcribe can be stopped
**Body:** objective in one sentence; what shipped against each US; AC evidence; deviations from the plan; manual check; `Plan: docs/deployment-plan/spike-19/prs/S19-29-auto-transcribe-cancel.md`.
