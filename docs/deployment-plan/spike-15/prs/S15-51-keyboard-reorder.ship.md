# Ship log — S15-51 Board rows reorder by keyboard and VoiceOver

**Plan:** [`S15-51-keyboard-reorder.md`](S15-51-keyboard-reorder.md) · **Branch:** `s15-51-keyboard-reorder` · **PR:** #1065
**State:** ready

## Round 0 — implement
Head `036385854`. Gate PASS (orchestrator run). Report deviations: D-3's `.padding` between glyph and focus ring omitted (ring wraps the grip's 20-pt frame; recorded in Landed note). `PVReorderRowMovesKey.defaultValue` is `nonisolated(unsafe)` like `PVReorderRowHeightsKey`. UI ACs 1.1, 1.2, 1.5, 2.1–2.3 not exercised in the running app (manual check 1, 4, 5).

## Round 1 — review
Reviewers: CON, MNT, UX, SEC+PRF (route-reviewers: all RUN).

| ID | Lens | Severity | Title | Decision | Evidence / reason |
| --- | --- | --- | --- | --- | --- |
| CON-1 (+ SEC outside-lens note) | CON | blocker | Leaving a board drops queued reorder writes and the in-flight write's cache patch | Fix now → F-1 | verified by reading: `OrderedWrites.enqueue` queued Task captures `[weak self]` then `guard let self`; `moveSaved` `onReply`/`onFailure` capture board `[weak self]`; `SourcePageView` holds the model only in `@State`. Old `Task { await board.moveSaved }` held the board. Reviewer's failing test carried |
| MNT-1 | MNT | major | Caller keeps "rows before the first write" (`reorderBase`) and must reset it in a drain-dependent window | Fix now → F-2 | verified: `reorderBase` set behind `reorders.isIdle` and again in `onFailure`; `isIdle` stays false until dropped Tasks drain. Code this PR adds; the Properties page reorder (`docs/ideas/properties-and-terms.md`) would copy it |
| MNT-2 | MNT | major | Third private copy of the test `Gate` | Fix now → F-3 | same-pass cleanup: `rg "final class Gate" macos/ProvenenciaTests` → 3 hits (OrderedWritesTests, LatestCallTests, WorkspaceSessionTests); this PR adds one |
| CON-2 + UX-1 | CON, UX | major | Keyboard/VoiceOver ACs (1.1, 1.2, 1.5, 2.1–2.3) and §11 stop conditions unchecked in the running app | To user | Not code: only the plan's §10 manual check proves them. Goes to the user's manual check at hand-off (steps 1, 4, 5 on the Source page and the Artifact sheet). If the "Provider, 2 of 3" announcement is cut off by the focus re-assert, the fix is to post it inside the same `DispatchQueue.main.async` (UX-1) |
| UX-2 | UX | minor | Nothing tells a sighted keyboard user that ⌥↑/⌥↓ moves the row | Follow-up | new hover copy (`.help`) on the grip; the plan's Brief says the only new pixels are the focus ring, so adding a tooltip is the user's call. Ask at hand-off |

Nits (logged): `MNT-3 · PVReorderableList.swift:24 · PVReorderRowMoves also carries label and focus; PVReorderRow would say so` · `MNT-4 · MetadataBoardModelTests TestMetadataBoardHost · reorderError and reorderFailsOnCall could be one setting` · `UX-3 · MetadataBoardView.swift:213 · grip has no dotted accessibilityIdentifier`

### Fix plan 1

**F-1 — Queued reorder writes all land after the board goes away** (from CON-1)
Files: `macos/App/Platform/OrderedWrites.swift`, `macos/App/Features/MetadataBoard/MetadataBoardModel.swift`, `macos/ProvenenciaTests/MetadataBoardModelTests.swift`, `macos/ProvenenciaTests/OrderedWritesTests.swift`. Skill: `add-swift-test`.
Failing test first: `MetadataBoardModelTests/queuedMovesStillWriteWhenTheBoardGoes` — the test in CON-1 (two held moves, `board = nil` after the first is parked, release both, expect two reorder calls), extended to also expect the newest reply's `didWrite` recorded on the host (wait for it through the host, no deadline). Add an `OrderedWritesTests` case that drops the last reference to the queue while writes are queued and expects every write to run.
Do: in `OrderedWrites.enqueue`, capture `self` strongly in the queued Task (the chain ends when the queue drains, so no cycle); update the doc comment to say the queue keeps itself and its handlers alive until every write ends, unlike `LatestCall`. In `moveSaved`, capture the board strongly in `onReply` and `onFailure`.
Check: both tests red before, green after; scripts/check-pr.sh PASS.

**F-2 — `OrderedWrites` owns "what the store holds" on failure** (from MNT-1)
Files: `macos/App/Platform/OrderedWrites.swift`, `macos/App/Features/MetadataBoard/MetadataBoardModel.swift`, `macos/ProvenenciaTests/OrderedWritesTests.swift`, `macos/ProvenenciaTests/MetadataBoardModelTests.swift`.
Failing test first: `OrderedWritesTests/aWriteAfterAFailureBeforeTheDrainRevertsToItsOwnBase` — queue writes 1 (fails) and 2 (held behind it), and enqueue write 3 after the failure is reported but before write 2's dropped Task has ended; write 3 fails with no success before it; expect `onFailure` to give the value current when write 3 was enqueued, not the base from before write 1. Mirror it in `MetadataBoardModelTests` for the board (the reverted rows are those shown when the move after the failure was made).
Do: `enqueue` takes the caller's current value (e.g. a `current: Value` parameter or a `base` the queue captures when a run starts, including the first write after a failure even while dropped Tasks drain). `onFailure` gets one value, `held: Value`: the last reply since the run started, else that run's base. The queue resets the base itself after a failure. Keep the effects split only as `didWrite` needs it (the board calls `didWrite` only when the held value came from a reply: pass that as a Bool or keep `lastSuccess` optional beside the base, whichever is smaller). Remove `reorderBase` and both its assignments from `MetadataBoardModel`. Update the doc comments of `enqueue` and `moveSaved`.
Check: the new tests pass; T-8 `aMoveAfterAFailureStartsAgain` and the other `OrderedWritesTests` still pass; `rg -n reorderBase macos` prints nothing; scripts/check-pr.sh PASS.

**F-3 — One shared test `Gate`** (from MNT-2)
Files: new `macos/ProvenenciaTests/Gate.swift` (beside `ManualSleep.swift`), `OrderedWritesTests.swift`, `LatestCallTests.swift`, `WorkspaceSessionTests.swift`, `MetadataBoardModelTests.swift`, `.agents/skills/add-swift-test/SKILL.md`.
Failing test first: none (refactor; existing tests are the check).
Do: move `WorkspaceSessionTests`' multi-waiter `Gate` (lines ~2743–2768) into `Gate.swift` as an internal `final class Gate`; name its wait method `wait()` and update `WorkspaceSessionTests` callers of `waitForOpen()`. Delete the private `Gate` in `OrderedWritesTests` and `LatestCallTests` and use the shared one. In `TestMetadataBoardHost`, replace the hand-built `parkedReorder` / `reorderWaiter` park-and-wait pair with the shared `Gate` if it fits without changing what the tests assert (keep `heldReorder()` / `releaseReorder()` as the host's API). Add one line to `add-swift-test` pointing at `Gate.swift`, as it does for `ArtifactFileFixtures`. Add the new file to the test target in `project.pbxproj` if the target does not use a synchronized folder.
Check: `rg -n "final class Gate" macos/ProvenenciaTests` prints only `Gate.swift`; `rg -n "withCheckedContinuation" macos/ProvenenciaTests/MetadataBoardModelTests.swift` prints nothing (or the line that still needs it, with the reason in the report); scripts/check-pr.sh PASS.

## Round 1 — fix
Head `5fdf61b0c`. Gate PASS (orchestrator run). F-1, F-2, F-3 done in `a494e7f28` (shared `Gate`, F-3) and `5fdf61b0c` (F-1, F-2, test host on `Gate`). F-1 red step showed as a hang (Gate wait, no deadline), not a failure. F-2 queue tests were red as a compile error (new `enqueue(current:)` / `onFailure(error, held, isReply)` signatures); the board mirror test passes before the fix too, so the queue-level test is the one that discriminates. One `withCheckedContinuation` left in `MetadataBoardModelTests` (`holdIfAsked()`, the set/clear hold F-3 did not name).

## Round 2 — review
Reviewers: CON, MNT (each had a Fix-now blocker or major). UX not re-sent (its major is To user; no fix commits).

| ID | Lens | Severity | Title | Decision | Evidence / reason |
| --- | --- | --- | --- | --- | --- |
| CON-1 | CON | blocker | (round 1) | Resolved | queued Task holds the queue; handlers capture the board strongly; `queuedMovesStillWriteWhenTheBoardGoes` red before (hang), green after |
| MNT-1 | MNT | major | (round 1) | Resolved | `runBase` lives in `OrderedWrites`; `rg reorderBase macos` empty; `aWriteAfterAFailureBeforeTheDrainRevertsToItsOwnBase` discriminates |
| MNT-2 | MNT | major | (round 1) | Resolved | `rg "final class Gate"` → `Gate.swift` only; synchronized folders, no pbxproj entry |

No new blockers. Nits (logged): `CON-3 · MetadataBoardModelTests aMoveAfterAFailureBeforeTheDrainRevertsToItsOwnRows · passes on round-1 code too; only the OrderedWritesTests case discriminates`

## Result
Gate PASS at `5fdf61b0c` · `main` unmoved since cut · CI see PR · open: none · follow-ups: UX-2 (⌥-arrow hint on the grip; home to ask) · to user: CON-2 + UX-1 (manual check §10 steps 1, 4, 5)

## Cost
Plan: 4,436 words (check-plan-docs info line).

| Round | Agent | Model | Tokens |
| --- | --- | --- | --- |
| 0 | implementer | sonnet | 163k |
| 1 | CON | opus | 74k |
| 1 | MNT | opus | 80k |
| 1 | UX | opus | 71k |
| 1 | SEC+PRF | opus | 52k |
| 1 | implementer (fix) | sonnet | 109k |
| 2 | CON | opus | 35k |
| 2 | MNT | opus | 40k |
| | **Total** | | **674k** |
