# Ship log — S18-04 A save in flight holds a leave

**Plan:** [`S18-04-saves-hold-a-leave.md`](S18-04-saves-hold-a-leave.md) · **Branch:** `s18-04-saves-hold-a-leave` · **PR:** #1093
**State:** ready

## Round 0 — implement
Head `a2707b079`. Gate PASS (orchestrator run; xcode-test 96s). Report deviations: `SourceTypePageModelTests.aSaveInFlightIsNotHeld` rewritten as `aSaveInFlightHoldsTheLeave` (a fourth let-through test the plan did not name); T-7/T-8 leave to the Metadata root, not Sources; T-4 failed once under full-suite load (50 ms limit starved past the 2 s `waitUntil`), wait deadline raised to 30 s in its own commit; `PVInlineDraft.SaveFailure` made `Equatable`; manual check 3 (⌘Q during Done) left to the user.

## Round 1 — review
Reviewers: CON, MNT, UX, SEC+PRF (route-reviewers: all four RUN).

| ID | Lens | Severity | Title | Decision | Evidence / reason |
| --- | --- | --- | --- | --- | --- |
| MNT-1 | MNT | major | Three copies of "Keep editing, then show the first matching asked entry"; `waitLimitReached` re-spells `isSaving` as `state() == .saving` | Fix now → F-1 | verified: `WorkspaceLeaveCheck.swift` `savesChanged`, `waitLimitReached`, `keepEditing(showing:)`; `rg "state\(\) == \.saving"` gives the two hits |
| ORCH-1 (MNT outside-lens → CON) | CON | major | T-4/T-5/T-6 rest on wall-clock timing: a 50 ms real limit (raised to a 30 s `waitUntil` after a full-suite failure) and `sleep(100ms)` negative checks | Fix now → F-2 | verified: `WorkspaceLeaveCheckTests.swift` lines 316–368; working rule "no repeat runs for flakes: make the test deterministic". Re-rated up from an outside-lens note: T-4 already failed once under load |
| CON-2 | CON | minor | No test pins the Source page metadata entry's `saveFailed` (D-9) | Fix now → F-3 | verified: `rg saveFailed macos/ProvenenciaTests` has no SourcePageModelTests hit |
| MNT-2 | MNT | minor | `savesChanged` repeats `clear()`'s end-the-wait lines | Fix now → F-1 | verified, lines 182–184 and 245–247 |
| MNT-3 | MNT | minor | Patterns doc: "It holds one step" now reads as `goAfterSave`'s | Fix now → F-4 | doc the PR changes |
| MNT-4, CON-4 | MNT, CON | minor | `promotePage` keeps a dead `subjects`; `cancelAsksThenGoesToTheGraph` repeats its setup | Fix now → F-5 | same-pass cleanup of a helper this PR adds |
| CON-1 | CON | minor | Metadata entry's `saveFailed` can report a refusal from an earlier, different board write (`clear(fieldID:)` does not clear `fieldError`) | Rejected | The fix is in `Features/MetadataBoard`, which the working rule "The composer and the metadata board are bridged, not changed" keeps unchanged. Outcome when hit: the leave ends as Keep editing and the board is shown with its standing error; nothing is lost |
| UX-1 | UX | minor | A failed note Add / credibility Save (error in the page banner, `.kept(error: nil)`) cancels the leave and `show()` scrolls to an editor that draws no error | Follow-up | moving those two errors from the banner onto the drafts is a placement call; the alternative bends D-4. Ask the user where it goes |

Nits (logged): `MNT-5 · WorkspaceLeaveCheck.swift:19 · reflow the doc comment` (= CON-3) · `MNT-6 · PVInlineDraft.swift:21-25 · declare SaveFailure above the stored properties` · `CON-5 · plan AC-1.2 · "a later ⌘[ leaves at once" is untrue while decisions are dirty`

SEC+PRF: no findings.

### Fix plan 1

**F-1 — One "end the leave and show the first matching asked entry" path; one wait-ending path** (from MNT-1, MNT-2)
Files: `macos/App/Features/Workspace/WorkspaceLeaveCheck.swift`.
Failing test first: none (refactor; T-1 to T-6 and T-13 pin the behavior).
Do: add a private helper that takes a predicate over `PVUnsavedEntry`, finds the first `.asked` entry in `work.entries` that matches, calls `keepEditing(showing: false)`, then shows it. `savesChanged` passes `covered.contains($0.id) && $0.kind.saveFailed`; `waitLimitReached` passes `$0.kind.isSaving` (drop `asked.state() == .saving`); `keepEditing(showing: true)` keeps picking the first dirty asked entry through the same picker where that fits without changing its order of operations. Add a private `endWait()` (cancel `waitLimit`, nil it, nil `waitedOn`) called from `clear()` and the success branch of `savesChanged`.
Check: `rg -n "state\(\) == \.saving" macos/App` prints only `PVUnsavedWork.swift` (inside `isSaving`); `rg -n "waitLimit\?\.cancel" macos/App` prints one line; T-1–T-6, T-13 pass; scripts/check-pr.sh PASS.

**F-2 — The wait tests run without wall-clock timing** (from ORCH-1)
Files: `WorkspaceLeaveCheck.swift`, `macos/ProvenenciaTests/WorkspaceLeaveCheckTests.swift` (and `LeaveCheckFixtures` if `testing(...)` lives there). Skill: `add-swift-test`.
Failing test first: not applicable (test determinism).
Do: (a) The limit: replace the injected `saveWaitLimit: Duration` with an injected wait, `@MainActor () async -> Void`, whose default sleeps 30 s; `testing(...)` lets a test pass a wait it releases itself (e.g. an `AsyncStream`/continuation the test resumes). T-4 releases it explicitly, then asserts; no `.milliseconds(50)`, no `timeout: .seconds(30)`. (b) The negative checks: give the check a way for a test to know a save change has been looked at — e.g. an `@ObservationIgnored private(set) var savesLooked = 0` bumped at the top of `savesChanged` (after the turn guard is fine only if the test still observes the look; place it so each hop counts) — and replace each `try? await Task.sleep(for: .milliseconds(100))` in T-4, T-5, T-6 with `await waitUntil { check.savesLooked > before }` followed by the same asserts. Where no hop is expected at all (a reset/cleared wait), assert on state directly instead of sleeping. Remove the separate "30 s deadline" commit's effect.
Check: `rg -n "Task.sleep|milliseconds\(50\)|seconds\(30\)" macos/ProvenenciaTests/WorkspaceLeaveCheckTests.swift` prints nothing; the T-4 to T-6 tests pass; scripts/check-pr.sh PASS.

**F-3 — Pin the metadata entry's `saveFailed`** (from CON-2)
Files: `macos/ProvenenciaTests/SourcePageModelTests.swift`.
Failing test first: temporarily stub the D-9 expression to `{ false }` and see the new assertion fail, then restore.
Do: extend `invalidMetadataSetLandsOnFieldError` (and the add-row refusal case if one exists) to assert the Source page's metadata entry reports `saveFailed()` true after the refusal and false after `cancelEdit()` or a later successful write of the same field.
Check: the test passes; scripts/check-pr.sh PASS.

**F-4 — Patterns doc order** (from MNT-3)
Files: `docs/macos-client-patterns.md` ("Unsaved work and row commits").
Do: move the `goAfterSave` sentence after the `PVDiscardGate` sentence, or start that sentence "The check holds one step…".
Check: the paragraph reads with "It"/"The check" referring to the check.

**F-5 — `promotePage` helper cleanup** (from MNT-4, CON-4)
Files: `macos/ProvenenciaTests/PromoteModelTests.swift`.
Do: delete `let subjects …` and `_ = subjects` in `promotePage(store:uuid:)`; have `cancelAsksThenGoesToTheGraph` call `promotePage(store:uuid:)` instead of repeating its setup.
Check: `rg -n "_ = subjects" macos/ProvenenciaTests` prints nothing; PromoteModelTests pass; scripts/check-pr.sh PASS.

Riding along (nits, take them if trivial): MNT-5/CON-3 reflow; MNT-6 move `SaveFailure`; CON-5 drop "a later ⌘[ leaves at once" from AC-1.2.

## Round 1 — fix
Head `11b5b3b0a`. Gate PASS (orchestrator run; xcode-test 104s). F-1–F-5 done; MNT-5/CON-3 and MNT-6 done; CON-5 left (plan AC text, the implementer may not edit it; stays a logged nit). Report deviations: F-2 injects `saveWait: @MainActor () async -> Void` with a `SaveWaitRelease` fixture and a `savesLooked` counter; adds `waitForEvent(_:)` (polls with no deadline, like `waitForSearch`) after a 2 s `waitUntil` failed under full-suite load; F-3's stub-first step skipped (cost of a second Xcode run). The plan's Decisions/tests still name `saveWaitLimit` (lines 132, 136, 180, 246); the Landed note records the rename.
Orchestrator read of the minor fixes: F-3 Resolved (both tests assert `saveFailed()`), F-4 Resolved, F-5 Resolved.

## Round 2 — review
Reviewers: CON (ORCH-1), MNT (MNT-1). UX and SEC+PRF not sent: no Fix-now blocker or major in round 1. Scope `a2707b079...11b5b3b0a`.

Round-1 status: ORCH-1 Resolved (CON round 2). MNT-1 Resolved, MNT-2 Resolved (MNT round 2). F-3, F-4, F-5 Resolved (orchestrator read).

| ID | Lens | Severity | Title | Decision | Evidence / reason |
| --- | --- | --- | --- | --- | --- |
| MNT-7 | MNT | blocker | F-2 added `saveWait` + `SaveWaitRelease`, a second hand-released sleep beside the kit's `sleep: (Duration) async -> Void` injection and `ManualSleep` | Fix now → F-6 | verified: `PVToastList.swift:32`, `PVClipboardButton.swift:28`, `macos/ProvenenciaTests/ManualSleep.swift`. Fix plan 1's F-2 named a new seam because the orchestrator's grep missed this shape |

Nits (logged): `MNT-8 · QueryHandleWaiting.swift:34 · say in add-swift-test when to pick waitForEvent` (rides F-6 as a one-line skill note)

### Fix plan 2
**F-6 — The wait limit uses the kit's sleep injection and `ManualSleep`** (from MNT-7, MNT-8)
Files: `macos/App/Features/Workspace/WorkspaceLeaveCheck.swift`, `macos/ProvenenciaTests/LeaveCheckFixtures.swift`, `macos/ProvenenciaTests/WorkspaceLeaveCheckTests.swift`, the plan's Landed note, `.agents/skills/add-swift-test/SKILL.md`. Skill: `add-swift-test`.
Failing test first: not applicable (test seam).
Do: restore `saveWaitLimit: Duration = .seconds(30)` and inject `sleep: @escaping @MainActor (Duration) async -> Void = { try? await Task.sleep(for: $0) }` exactly as `PVToastList.init` does; `beginWait` awaits `sleep(saveWaitLimit)` and keeps its `Task.isCancelled` and turn guards. `testing(...)` forwards `sleep:` (no second default closure body). T-4 builds a `ManualSleep`, passes `{ await timer.sleep($0) }`, fires it with `await timer.fire(0)`, then asserts. Delete `SaveWaitRelease`. Do not change `ManualSleep`. Keep `savesLooked` and `waitForEvent`. Revert the Landed note's rename sentence so plan lines on `saveWaitLimit` read true again. Add one line to `add-swift-test` beside the waiting guidance: `waitForEvent` for an event the code always reaches (no deadline), `waitUntil` for a bounded wait.
Check: `rg -n "SaveWaitRelease|saveWait:" macos` prints nothing; `rg -n "sleep: @escaping @MainActor \(Duration\)" macos/App` prints three lines (PVToastList, PVClipboardButton, WorkspaceLeaveCheck); T-1 to T-6 pass; scripts/check-pr.sh PASS.

## Round 2 — fix
Head `5241e502b`. F-6 and MNT-8 done in one commit. T-4 waits on `timer.sleeps == 1` before `fire(0)` (the sleep registers asynchronously). The Landed note's rename sentence is gone; plan lines on `saveWaitLimit` read true again.
Merged `origin/main` (`b79c65d90`, S18-08 plan docs only) → head `94ee02437`. Gate PASS against `b79c65d90` (xcode-test 96s). Gated, not reviewed again (Fix plan 2).

## Result
Gate PASS · CI see PR · open: none · follow-ups: UX-1 dropped (user, 2026-12-02: edge case) · to user: — · nits logged: CON-5 (plan AC-1.2 wording)

## Cost
Plan: 4,800 words (check-plan-docs info line).

| Round | Agent | Model | Tokens |
| --- | --- | --- | --- |
| 0 | implementer | sonnet | 185k |
| 1 | CON | opus | 100k |
| 1 | MNT | opus | 90k |
| 1 | UX | opus | 72k |
| 1 | SEC+PRF | opus | 53k |
| 1 | implementer (fix) | sonnet | 109k |
| 2 | CON | opus | 41k |
| 2 | MNT | opus | 52k |
| 2 | implementer (fix) | sonnet | 79k |
| | **Total** | | **781k** |
