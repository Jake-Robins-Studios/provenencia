# Review — S19-29 Auto Transcribe can be stopped

**Verdict:** Fits with changes, all applied. Round 2 found two blockers from round 1's fixes, both fixed; no round 3 (the skill's limit is two)
**Rounds:** 2. **Reviewers:** maintainability, executability

Covers the plan and its brief, [S19-D12](../design/S19-D12-auto-transcribe-cancel.md). The plan is a Blocked draft: S19-17 has not landed and the board is not drawn.

## To user
- Asked before writing (2026-12-17): after Cancel, **no callout** (D-8); a Back pressed while it ran is **dropped** by Cancel, the composer stays (D-5).

## Writer's own calls
- D-1: the one limit is `WorkspaceLeaveCheck.waitLimit`; the unused `saveWaitLimit:` parameter goes.
- D-2: the wait's limit settles the wait when nothing it covered is still saving, so the run's stop and the wait's limit cannot race.
- D-3: `LatestCall` takes an injected `sleep:` and a `fire(after:_:)`; the toast list's, the clipboard button's, the check's and the run's timers hold one.
- D-5: `WorkspaceNavigation.stayAfterStoppedWork()` is the one way a feature ends a held leave; the limit drops no leave.
- D-7: the check's "saving" names stay.
- D-10: `runAutoTranscribe()` goes; tests start through `startAutoTranscribe()` and settle with `awaitAutoTranscribe()`.

## Round 1

### Maintainability (Fits with changes)

| ID | Finding | Answer |
| --- | --- | --- |
| M-1 | Cancel reached into `leaveCheck.keepEditing` with no named method or documented rule | Fixed: D-5 `stayAfterStoppedWork()`; STEP-6 writes the rule in the check's header, the patterns doc and `add-workspace-location` |
| M-2 | The limit belongs to the check; `saveWaitLimit:` is never passed; two meanings of `waitLimit` | Fixed: D-1 `WorkspaceLeaveCheck.waitLimit`, the parameter goes, the private task becomes `waitTimer`; Next adds removed |
| M-3 | A fourth hand-written sleep-then-act timer | Fixed: D-3 `OneShotTimer`, STEP-1 moves the toast list and clipboard button onto it |
| M-4 | Run state cleared at four sites | Fixed: one `endRun(message:)` |
| M-5 | `cancelAutoTranscribe` beside `cancelAutoTranscribeConfirm`; counter name | Fixed: `stopAutoTranscribe()`, `stopCount`; the `speaking:` flag gone (`stopPageWork` calls `endRun`) |
| M-6 | Wrong precedent for cancellation forwarding | Fixed: §4 Precedent and D-4 cite `ArtifactViewerModel`'s text-layer check |
| M-7 | A production comment naming a plan test ID | Fixed: STEP-2 names `VisionOCREngineTests` |
| M-8 | `runAutoTranscribe()` kept as a test-only start | Fixed: D-10 |
| M-9 | Facts stated twice | Fixed: D-9 is the decision alone; STEP-1 points at D-3 |
| Brief | No findings | — |

### Executability (Ready with changes)

| ID | Finding | Answer |
| --- | --- | --- |
| X-1 (blocker) | T-5's navigation wiring and two sleeps unspecified | Fixed: §8's lead line and T-5 name `makeModel(sleep:)`, `TempFolders.attachedNavigation(uuid:leaveCheck:)`, `model.navigation`, and one `ManualSleep` each |
| X-2 | The limit's cancellation guard | Fixed: `OneShotTimer` checks cancellation after its sleep (D-3, Edges, T-10) |
| X-3 | Race between the run's stop and the wait's limit | Fixed: D-2, T-9 |
| X-4 | `VisionOCREngine`'s shape left open | Fixed: D-4 names the box, the lock, the flag reads and the error |
| X-5 | T-4 cannot tell the runs apart | Fixed: T-4 sets `engine.result` per start |
| X-6 | Cancel drops any held leave | Declined: that is the user's answer (stay); Reach row says so |
| X-7 | Where the announcement goes | Fixed: on the `VStack` `transcriptionColumn` returns |
| X-8 | Small choices | Fixed: T-7's image and cancel order; `stopCount` is `private(set) Int`; Cancel with no run does nothing, not even `stayAfterStoppedWork` (§6, Edges); `sleep:` after `ocrEngine:` |
| X-9 | The map says "Auto Transcribe failed" | Declined: the map names the message, not its words; plan and brief quote the string |
| X-10 | The brief's review link | Fixed: this log |

## Round 2

### Maintainability (Fits with changes)

| ID | Finding | Answer |
| --- | --- | --- |
| R2-M-1 (blocker) | `OneShotTimer` duplicates `LatestCall.start(after:)` | Fixed: D-3 extends `LatestCall` (`init(sleep:)`, `fire(after:_:)`); no new type; STEP-6 adds the timer to the patterns doc's `LatestCall` line; T-10 moves to `LatestCallTests` |
| R2-M-2 (blocker) | Handing the limit to `savesChanged` can re-arm a wait whose timer is spent | Fixed: D-2 extracts `settleWait(turn:)`; the limit ends as Keep editing while anything saves, else settles; T-9 gains the second case |
| — | `composer-in-graph.md` names `runAutoTranscribe` | Fixed: STEP-6 |
| — | T-9's fixture | Fixed: a test-local box behind `.asksItself` |

### Executability (Ready with changes)

| ID | Finding | Answer |
| --- | --- | --- |
| R2-X-1 | Late-result assertions could pass vacuously | Fixed: §8 lead line (wait for suspension, release, yield 50 times) |
| R2-X-2 | `fire(0)` before the sleep registers | Fixed: §8 lead line (`settle()` first) |
| R2-X-3 | D-2's branch when something still saves | Fixed with R2-M-2 |
| R2-X-4 | Two `Task { … }` call shapes in the tests | Fixed: STEP-3 |
| R2-X-5 | Old names in the spike docs | Fixed: STEP-6 |
| R2-X-6 | Focus when Cancel goes | Fixed: Out line, not planned |

## Cost
Plan grew from about 3,600 to about 4,400 words over two rounds, mostly D-2, D-3 and the test instructions; within the 4,500 budget, so not trimmed.

## Refresh after S19-17 landed (2026-12-17)

S19-17 landed in #1307. §4 re-read against `main` @ `4348d2c`: the Transcription field, `readingAction`, `OCREngine`, `VisionOCREngine`, `CitationTranscriptionModel`, `LatestCall` and `WorkspaceLeaveCheck` are as planned, so no decision or step changes. The test line for `cancelIdentitySwitch` moved from 1160 to 1255, and the stop condition about S19-17 moving `readingAction` is dropped because it did not. Status set to Planned.
