# Ship log — S18-01 One list of unsaved work behind navigation

**Plan:** [`S18-01-unsaved-work-list.md`](S18-01-unsaved-work-list.md) · **Branch:** `s18-01-unsaved-work-list` · **PR:** #1075
**State:** ready

## Round 0 — implement
Head `b85cdf952`. Gate PASS (orchestrator run, xcode-test 119s). Report deviations (all in the plan's Landed note): `TempFolders.withRoot(_:)` is async and takes a `FileManager`; helper adds `makeFolder()` / `historyFile()`, `attachedNavigation` returns `(navigation, url)`; `WorkspaceNavigationTests` keeps a one-line `tempNavigationFile()`; `keepEditing(showing:)` has no default; one extra `PVUnsavedWorkTests` test (no list in environment adds nothing); `pvConfirm` checked to not nil its item before `onConfirm` (D-8 holds); no CitationComposer file changed. Manual checks 1–6 not run (user runs app checks); AC-1.8 / check 5 has no test and needs the user's run.

## Round 1 — review
Reviewers: CON, MNT, UX, SEC+PRF (route-reviewers: all RUN). Base `6eafdc873`, head `b85cdf952`.

| ID | Lens | Severity | Title | Decision | Evidence / reason |
| --- | --- | --- | --- | --- | --- |
| CON-1 | CON | major | AC-1.7 untested for Promote: entry's `.saving` never read | Fix now → F-1 | verified: `PromoteModelTests` reads `unsavedEntry` only for nil/.dirty; old `leaveAsksOnlyAfterAManualChange` deleted |
| CON-3 | CON | minor | A late reply from a self-asking entry drops a later question | Fix now → F-2 | verified: `walk()` reply closures call `proceed`/`keepEditing(showing:false)` guarded only by `isHolding`; code this PR adds |
| CON-2 | CON | minor | `fallbackDoesNotAsk` starts on the root, so it would pass if fallback asked | Fix now → F-3 | verified: test starts on `.sectionRoot(.metadata)`; `go(to:)` coalesces same location |
| MNT-1 | MNT | minor | "saving, else dirty, else nil" written out in each entry | Fix now → F-4 | small, agreed (D-2 makes it the kit's order), two copies added here, S18-02 adds more |
| MNT-2 | MNT | minor | Promote's unsaved rule left `PromoteFlow`; `decidedCount` repeats `filter(\.decided)` | Fix now → F-5 | verified: `PromoteModel.swift:243` and `:343` |
| MNT-out / CON-5 | CON | minor | `noListInTheEnvironmentAddsNothing` asserts a fresh list is empty | Fix now → F-6 | verified: `#expect(PVUnsavedWork().entries.isEmpty)` on a list never handed to the view |
| MNT-3, MNT-4, MNT-6 | MNT | nit | dead `_ = gate.keepEditingStep()` in `reset()`; stale `WorkspaceLeaveConfirm` doc; README `PVDiscardGate` sentence lacks the Keep editing half | Fix now → F-7 | stale comment / dead line in files this PR changes |
| CON-4 | CON | minor | AC-1.8 / AC-2.1 shown at model level only; manual checks 5–6 not run | Manual check (hand-off) | user runs app checks; §11 stop condition rides the user's check 5 |
| UX-1 | UX | minor | Promote's leave message lost "nothing has been promoted" | To user → kept (user, 2026-12-01: "We can keep that as is.") | D-12 chose the shared wording; the kit copy rule (says what is and is not lost) argues for a sentence back. Does not block the fix round |
| SEC/PRF | SEC+PRF | — | No findings | — | — |

Nits (logged): `MNT-5 · WorkspaceNavigationTests.swift:13 · tempNavigationFile() only forwards to TempFolders.historyFile()`

### Fix plan 1

**F-1 — Test Promote's `.saving` entry while Done runs** (from CON-1)
Files: `macos/ProvenenciaTests/PromoteModelTests.swift`. Skill: `add-swift-test`.
Failing test first: `PromoteModelTests.unsavedEntryIsSavingWhileDoneRuns` — load, `setTarget` (entry `.dirty`), hold the promote write with the store's hold (as `doneWaitsForAPendingProposal` holds the proposal), call `done()`; expect `unsavedEntry.state() == .saving` and `WorkspaceLeaveCheck.hold(.back, …)` returns false; release; expect `state() == nil`. Shape of `SourceTypePageModelTests.aSaveInFlightIsNotHeld`. (A test that passes on today's code is fine: it is a coverage gap; temporarily swap the two branches to see it fail, then restore.)
Check: test passes; scripts/check-pr.sh PASS.

**F-2 — A reply answers only for its own turn in the walk** (from CON-3)
Files: `macos/App/Features/Workspace/WorkspaceLeaveCheck.swift`, `macos/ProvenenciaTests/WorkspaceLeaveCheckTests.swift`.
Failing test first: `WorkspaceLeaveCheckTests.aLateReplyDoesNotDropTheNextQuestion` — the trace in CON-3: self-asking `x` holds, dirty asked `z`; `x`'s reply `proceed()` → `ask.labels == ["z"]`; the same reply's `keepEditing()` → `ask.labels` still `["z"]`.
Do: in `walk()`, build each reply for the entry being asked, with a token (a counter bumped per ask or per `clear()`, or the entry id plus a hold generation). `proceed` and `keepEditing` from a reply do nothing once the check has moved past that token (next entry asked, confirm raised, or cleared), and each reply answers once. No API change to `PVUnsavedReply`.
Check: the new test and all existing `WorkspaceLeaveCheckTests` and composer tests pass; scripts/check-pr.sh PASS.

**F-3 — `fallbackDoesNotAsk` starts on a detail page** (from CON-2)
Files: `macos/ProvenenciaTests/WorkspaceNavigationTests.swift`.
Do: go to `.sectionRoot(.metadata)` then a metadata field detail location (e.g. `WorkspaceLocation(section: .metadata, fieldId: "fld-1", title: "Author")`) before adding the dirty entry; keep the three expectations. Confirm it fails if `fallbackToSectionRoot()` is changed to call `go(to:)`, then restore.
Check: test passes; scripts/check-pr.sh PASS.

**F-4 — The saving-before-dirty order lives in the kit once** (from MNT-1)
Files: `macos/App/DesignSystem/Components/Confirm/PVUnsavedWork.swift`, `PromoteModel.swift`, `SourceTypePageModel.swift`, `PVUnsavedWorkTests.swift`.
Failing test first: `PVUnsavedWorkTests.savingWinsOverDirty` — the new kit helper returns `.saving` for (saving, dirty), `.dirty` for (not saving, dirty), nil for neither.
Do: add `PVUnsavedState.of(saving: Bool, dirty: Bool) -> PVUnsavedState?` (or a failable init of the same shape) in `PVUnsavedWork.swift`; both entries' `state` closures return `.of(saving: isSaving, dirty: …)`.
Check: `rg -n "return \.saving" macos/App` prints nothing; scripts/check-pr.sh PASS.

**F-5 — Promote's unsaved rule back on `PromoteFlow`** (from MNT-2)
Files: `macos/App/Features/Promote/PromoteFlow.swift`, `PromoteModel.swift`, `macos/ProvenenciaTests/PromoteFlowTests.swift`.
Failing test first: `PromoteFlowTests.manualOnlyAfterAChange` asserts `hasUnsavedDecisions` (false before a change, true after a pick, false after a reload that drops the decided row).
Do: add `var decidedRows: [Row]` and `var hasUnsavedDecisions: Bool` to `PromoteFlow`; use `decidedRows` at `PromoteModel.swift:243` and in the entry (state and label count); delete `PromoteModel.decidedCount`.
Check: `rg -n "filter\(\\\\.decided\)" macos/App/Features/Promote` prints only `PromoteFlow.swift`; scripts/check-pr.sh PASS.

**F-6 — `noListInTheEnvironmentAddsNothing` asserts something real** (from MNT outside-lens, CON-5)
Files: `macos/ProvenenciaTests/PVUnsavedWorkTests.swift`.
Do: hold a list in the test that is not put in the environment, lay out the view with `pvUnsavedWork(_:)` and no environment list, and expect that list still empty and no crash; or, if no such list can be observed, rename the test to say it only checks layout and drop the empty `#expect`. Prefer the real assertion.
Check: scripts/check-pr.sh PASS.

**F-7 — Stale lines** (from MNT-3, MNT-4, MNT-6)
Files: `WorkspaceLeaveCheck.swift` (drop `_ = gate.keepEditingStep()` in `reset()`; `clear()` already replaces the gate), `WorkspaceNavigation.swift` (`WorkspaceLeaveConfirm` doc names its callers now: the window's confirm in `WorkspaceView` and the composer), `macos/App/DesignSystem/README.md` (`PVDiscardGate` sentence mentions the Keep editing half and `keepEditingStep()`).
Check: scripts/check-pr.sh PASS.

## Round 1 — fix
Head `6f45d9a65`. Gate PASS (orchestrator run, xcode-test 94s). F-1–F-7 done, one commit each (F-7's `reset()` line in the F-2 commit). F-1 passed on the old code (coverage gap; branch-swap not run). F-2 red first (4 issues), then green; `turn` token, each reply answers once. F-3 swap check confirmed. F-4/F-5 red step was a compile error. Deviations: `FakeStore.applyPromoteGraphAlignmentHold` added for F-1; F-5 is a new test `hasUnsavedDecisionsOnlyAfterAChange`; F-6 renamed to `aPageWithNoListInTheEnvironmentStillLaysOut` (no other list is observable), asserting `!shown.secondGone`.
MNT fixes read by the orchestrator (no MNT round 2, minors only): MNT-1 **Resolved** (`PVUnsavedState.of(saving:dirty:)`, both entries use it); MNT-2 **Resolved** (`PromoteFlow.decidedRows` / `hasUnsavedDecisions`, `decidedCount` gone); MNT-3/4/6 **Resolved**.

## Round 2 — review
Reviewers: CON (had a Fix-now major). Scope `b85cdf952...6f45d9a65`. CON-1 **Resolved** (`unsavedEntryIsSavingWhileDoneRuns` holds Done on `applyPromoteGraphAlignmentHold`; a swapped `.of` would fail it). F-2–F-6 checked, no new findings.

| ID | Lens | Severity | Title | Decision | Evidence / reason |
| --- | --- | --- | --- | --- | --- |
| CON-3 (r2 note) | CON | minor | The composer bridge (`resumeHeldNavigation` / `cancelHeldNavigation`) calls `proceed` / `keepEditing` without the F-2 turn token | Later PR → S18-05 | Unreachable today: the composer is the only self-asking entry and no asked entry is mounted beside it; S18-05 (sheets beside places) first reaches it. Written into the S18-05 map scope entry (`deployment-plan.md`, S18-05 Ships). Composer files stay frozen |

## Result
Gate PASS at `6f45d9a65` and again after merging main (`cae07361a`) · CI pending · open: none · follow-ups: — · later PR: CON-3 composer bridge → S18-05 · to user: UX-1 answered (kept as is); CON-4 rides the manual check

## Cost
Plan: 5,411 words (check-plan-docs info line).

| Round | Agent | Model | Tokens |
| --- | --- | --- | --- |
| 0 | implementer | sonnet | 262k |
| 1 | CON | opus | 134k |
| 1 | MNT | opus | 94k |
| 1 | UX | opus | 75k |
| 1 | SEC+PRF | opus | 60k |
| 1 fix | implementer | sonnet | 124k |
| 2 | CON | opus | 40k |
| | **Total** | | **789k** |
