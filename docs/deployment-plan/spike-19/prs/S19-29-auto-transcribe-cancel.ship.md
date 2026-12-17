# Ship log — S19-29 Auto Transcribe can be stopped

**Plan:** [`S19-29-auto-transcribe-cancel.md`](S19-29-auto-transcribe-cancel.md) · **Branch:** `s19-29-auto-transcribe-cancel` · **PR:** #1318
**State:** ready

## Round 0 — implement
Head `81720a2ba`. Lint PASS. Report deviations: T-6 lives in `CitationAutoTranscribeTests` (its `FakeOCREngine` is private there); `isTranscribing` became `private(set)` per §6; T-5/T-9 as `arguments:` cases; `CitationComposerModel.init` takes `sleep:`; version 0.94.2 → 0.95.0; brief archived with links fixed; STEP-6 sweep clean outside plan history. `CatalogSearchModelTests` not run by the implementer (the gate covers it). Stop condition 1 rests on manual check 4.

## Round 1 — review
Gate (beside review): PASS (no perf). Reviewers: CON, MNT, UX, SEC+PRF (route-reviewers: UX on 13 `macos/App/**` files; PRF on `PVToastList.swift`, `CitationComposerModel.swift`, `CitationTranscriptionModel.swift`).


| ID | Lens | Severity | Title | Decision | Evidence / reason |
| --- | --- | --- | --- | --- | --- |
| UX-1 | UX | major | The 30-second limit's failure callout is silent to VoiceOver | Fix now → F-1 | verified: `CitationComposerEvidenceColumn.swift` passes no `announces` to a `.warning` `PVCallout`; `PVCallout` speaks only danger by default |
| MNT-1 | MNT | major | `CitationComposerView.railFade` hand-rolls the timer this PR moves onto `LatestCall` | Fix now → F-2 (same-pass cleanup) | verified: `CitationComposerView.swift:368-383`; the file is touched by this PR and the patterns doc line this PR adds says no hand-rolled timers |
| CON-1, CON-3 | CON | minor | A Vision cancel during `perform` throws Vision's error, not `CancellationError`; T-7 can race into it | Fix now → F-3 | verified: `VisionOCREngine.swift` has no catch around `handler.perform`; a race in a test is a cause to fix |
| CON-2 | CON | minor | T-1 and T-5 leave out a clause of AC-1.1 and AC-1.3 | Fix now → F-4 | verified: no `canAutoTranscribe` assert in T-1; no second Back in T-5's stop case |
| MNT-2 | MNT | minor | `LatestCall`'s type doc names only superseding calls | Fix now → F-5 | verified: header unchanged by the diff |
| UX-2 | UX | minor | Cancel's accessibility label omits its visible word, so Voice Control "Click Cancel" misses | Fix now → F-6 (call made in review) | small, reversible; keeps §6's label and adds input labels, so it contradicts no Decision or AC |

Nits (logged): `MNT-3 · CitationAutoTranscribeTests.swift · start and await at one level` · `MNT-4 · CitationComposerEvidenceColumn.swift:204-207 · stopCount read past the forwarders` · `MNT-5 · CitationComposerModel.swift:613 · a silent-stop method would keep endRun private` · `CON-3 · VisionOCREngineTests.swift:20 · rename after CON-1` (rides F-3)

### Fix plan 1

**F-1 — Speak the transcription callout** (from UX-1)
Files: `macos/App/Features/CitationComposer/CitationComposerEvidenceColumn.swift`. Skill: `add-ui-component`.
Do: `PVCallout(tone: .warning, message: message, announces: true)` on the transcription callout, as `SourceDateDialog.swift:67-71` does. Covers the limit's failure, "Nothing was found" and the engine error.
Check: scripts/lint.sh PASS.

**F-2 — Move `railFade` onto `LatestCall`** (from MNT-1)
Files: `macos/App/Features/CitationComposer/CitationComposerView.swift`.
Do: `@State private var railFade = LatestCall()`; `railFade.cancel()` in place of `railFade?.cancel()`; `railFade.fire(after: .seconds(Self.railFadeDelay)) { withAnimation(.easeOut(duration: Self.railFadeDuration)) { railShown = true } }` in place of the hand-written Task; cancel it in the view's existing `.onDisappear`. Behavior unchanged.
Check: `git grep -n "Task.sleep" -- macos/App` prints only `ConclusionPictureViewer.swift` and `PVNativeListBehavior.swift` lines (`.task(id:)`/`load()` owners) plus `LatestCall.swift`'s default sleep, if it has one; scripts/lint.sh PASS.

**F-3 — Vision's cancelled `perform` throws `CancellationError`** (from CON-1, CON-3)
Files: `macos/App/Features/OCR/VisionOCREngine.swift`, `macos/ProvenenciaTests/VisionOCREngineTests.swift`.
Do: wrap `try handler.perform([request])` in `do { … } catch { if cancel.isCancelled { throw CancellationError() }; throw error }`. Rename T-7's test `aCancelledReadThrowsBeforeReading` → `aCancelledReadThrowsCancellation` and update its mention in the plan's Tests/Landed lines if named there.
Check: `VisionOCREngineTests` passes through `scripts/test.sh`; scripts/lint.sh PASS.

**F-4 — T-1 and T-5 cover their whole ACs** (from CON-2)
Files: `macos/ProvenenciaTests/CitationAutoTranscribeTests.swift`.
Do: in `stopEndsTheRunAndWritesNothing` add `#expect(model.canAutoTranscribe)` after the stop. In `stopDropsAWaitingLeaveTheLimitLetsItGo`'s stop case, after the release, a second Back runs its step: `#expect(!check.hold(.back, step: { steps += 1 }))` and `steps == 1`.
Check: `CitationAutoTranscribeTests` passes through `scripts/test.sh`; scripts/lint.sh PASS.

**F-5 — `LatestCall`'s doc names timers** (from MNT-2)
Files: `macos/App/Platform/LatestCall.swift`.
Do: add to the header: "…each holds one, and so does a timer a restart or `cancel()` drops (`fire(after:_:)`)."
Check: scripts/lint.sh PASS.

**F-6 — Voice Control reaches Cancel by its word** (from UX-2)
Files: `macos/App/Features/CitationComposer/CitationComposerEvidenceColumn.swift`.
Do: keep the label and `.help`; add `.accessibilityInputLabels([Text(L10n.CitationComposer.autoTranscribeCancel), Text(L10n.CitationComposer.autoTranscribeCancelHelp)])`.
Check: scripts/lint.sh PASS.

## Round 1 — fix
Head `2b5324a72`. Lint PASS; `VisionOCREngineTests`, `CitationAutoTranscribeTests` pass. F-1 to F-6 done. Deviations: F-4's second Back asserts `!held` and runs the step as the caller does (`hold` returns false when nothing is held); F-2's grep list in the Check was inexact (the other `Task.sleep` hits are default `sleep:` params or `.task` owners).
Read by the orchestrator: CON-1/CON-3 (F-3) **Resolved**; CON-2 (F-4) **Resolved**; MNT-2 (F-5) **Resolved**.

## Round 2 — review
Gate: none beside it (step 8 runs the full gate). Reviewers: UX (UX-1), MNT (MNT-1). Scope `81720a2ba...2b5324a72`.

UX-1 **Resolved** (callout `announces: true`; F-6 adds Voice Control input labels; no new blockers). MNT-1 **Resolved** (`railFade` on `LatestCall`; no hand-rolled timer left in the feature; no new blockers). No Fix plan 2.

## Result
Full gate PASS at `2b5324a72` (perf PASS; main unmoved at `23ad06b47`) · open: none · follow-ups: none · to user: — · calls made in review: F-6 (Voice Control input labels on Cancel).

## Cost
Plan: 4,446 words (check-plan-docs info line).

| Round | Agent | Model | Tokens |
| --- | --- | --- | --- |
| 0 | implementer | sonnet | 176k |
| 1 | CON | opus | 82k |
| 1 | MNT | opus | 82k |
| 1 | UX | opus | 63k |
| 1 | SEC+PRF | opus | 52k |
| 1 | implementer (fix) | sonnet | 76k |
| 2 | UX | opus | 34k |
| 2 | MNT | opus | 35k |
| | **Total** | | **600k** |
