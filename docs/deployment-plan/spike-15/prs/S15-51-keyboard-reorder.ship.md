# Ship log — S15-51 Board rows reorder by keyboard and VoiceOver

**Plan:** [`S15-51-keyboard-reorder.md`](S15-51-keyboard-reorder.md) · **Branch:** `s15-51-keyboard-reorder` · **PR:** #1065
**State:** closed — user, 2026-12-01: PR closed unmerged; the board's List-based design goes to an idea file for the user to think about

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

## User round 1 — implementer + review
Batch: USR-1 (user, 2026-12-01). Path chosen by the user: implementer + review (quick lens). The user ruled Tab-to-grip a requirement, not a design question: the §11 stop condition is fixed in this PR, not re-planned.

| ID | Note | Decision |
| --- | --- | --- |
| USR-1 | Tab never reaches a row's grip. From the Metadata header's Add Field button: two focus stops on Add Field, then an unseen stop with no focus ring, then the description edit button in the empty Description field, then the new-metadata inputs. This is the plan's first §11 stop condition (Tab cannot reach a handle inside `PVReorderableList`'s `List`) | Fix plan U1 → F-U1 |

### Fix plan U1

**F-U1 — Tab reaches each saved row's grip; no invisible or doubled stops** (from USR-1)
Files: `macos/App/DesignSystem/Components/ReorderableList/PVReorderableList.swift`; `macos/App/Features/MetadataBoard/MetadataBoardView.swift` (the Metadata header's Add Field button and the rows) if the cause is there; tests under `macos/ProvenenciaTests/`. Skills: `add-ui-component`, `add-swift-test`.
What the user saw on the Source page: from the Metadata header, Tab stops twice on Add Field, then on a stop with no focus ring, then the Description field's edit button, then the new-metadata inputs. No grip is ever reached.
Likely cause (orchestrator read, to be confirmed): `PVReorderableList` wraps rows in a SwiftUI `List`, an `NSTableView` on macOS. The table takes one key-view stop (the unseen stop, no ring) and Tab does not go into its rows, so the grip's `.pvFieldFocus` (`.focusable()`) is never in the key-view loop.
Do:
1. Confirm the cause by running the app (`scripts/` or `xcodebuild` + launch; computer-use or the accessibility tree are fine) and Tabbing through the Metadata section on a Source with three saved rows. Note in the report what each stop is.
2. Make Tab go, in order: Add Field (once) → each saved row's grip and its other controls in row order (grip, then the row's value/menu controls as they stand today) → suggestions/new-metadata inputs. No stop without a visible focus ring. Fix the doubled Add Field stop where it comes from.
3. Keep these working, unchanged: drag reorder through `onMove` (the grip drag), the inline edit that freezes height (`freezesHeight`), ⌥↑/⌥↓ on the focused grip with focus kept after the move (D-3/D-4), VoiceOver actions and announcement (D-5/D-6), and the Artifact sheet / Evidence graph form boards.
4. Prefer the smallest change that puts the rows in the key-view loop (e.g. taking the `List` itself out of the loop so its rows' focusable views are reached). If the only way is to replace `List` with a non-table stack and reimplement drag reorder, stop and report: that is a bigger change the user decides.
Failing test first: where a unit test can reach it (e.g. a hosted-view focus-order check, if the kit already has one); otherwise the report records the before/after Tab order observed in the running app, stop by stop.
Check: Tab order in the running app as in Do 2, on the Source page and in the Artifact sheet add mode; drag reorder still moves a row; ⌥↓ on a focused grip moves the row and keeps focus; scripts/check-pr.sh PASS.

### User round 1 — fix
First dispatch stopped (asked for screen control; the user declined screen control for all checks). Re-sent to fix from the code; the user tests. Head `3f99fd4cc`: `14ee5fd44` (PVButton with a focus handle: inner `Button` `.focusable(false)`, wrapper takes Space), `3f99fd4cc` (`.focusable(false)` on `PVReorderableList`'s `List`). No tests (no pure helper reaches it). Gate PASS (orchestrator run).

### User round 1 — review (quick lens)

| ID | Severity | Title | Decision |
| --- | --- | --- | --- |
| QCK-1 | major | Neither fix tested or observed; the button ring now depends on `isFocused` reaching it from the wrapper | To user: the user's manual Tab test is the check |
| QCK-2 | major | Doubling comes from `pvFieldFocus(alwaysFocusable: true)` around a Button; `PVCheckbox` and `PVSegmentedControl`'s chip still take two stops | To user (step 2): fix in `pvFieldFocus` once the test confirms the approach |
| QCK-3 | minor | New Space handler (and Return) ignores a caller's `.disabled` | To user (step 2) |
| QCK-4 | minor | `PVButton` doc and README still say Space is the Button's own | To user (step 2) |

Nits (logged): `QCK-5 · PVReorderableList.swift:205 · comment tells the bug's history`

## User round 2 — (path not chosen yet)
Batch (user, 2026-12-01):

| ID | Note | Decision |
| --- | --- | --- |
| USR-2 | At `3f99fd4cc`, Tab still reaches nothing inside the Metadata list. `.focusable(false)` on the `List` did not put its rows in the key-view loop: the `NSTableView` keeps its cells out of Tab. No other reorder in `macos/App` avoids `List` (`rg onMove|dropDestination|onDrag`): only `PVReorderableList` uses `.onMove` | — |

User confirmed Add Field is now one Tab stop (F-U1b works). User stopped the loop here; no path chosen for USR-2 or QCK-2–4.
