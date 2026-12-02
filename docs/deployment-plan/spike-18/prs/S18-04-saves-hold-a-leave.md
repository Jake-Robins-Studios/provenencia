# S18-04 — A save in flight holds a leave

**Status:** Landed in [#1093](https://github.com/Jake-Robins-Studios/provenencia/pull/1093) (2026-12-02)
**Spike / slice:** Spike 18 · Batch 1 — Unsaved work
**Map row:** [`../deployment-plan.md`](../deployment-plan.md#pr-map)
**Brief:** — (no chrome change: Done off until the first load is the disabled Done Promote already draws while a row has no target; the user waived a brief, 2026-12-02. A waiting leave draws nothing new, user 2026-12-02)
**Board:** —
**Depends on:** S18-01 (landed [#1075](https://github.com/Jake-Robins-Studios/provenencia/pull/1075)), S18-34 (landed [#1087](https://github.com/Jake-Robins-Studios/provenencia/pull/1087))
**Blocks:** —
**Branch:** `s18-04-saves-hold-a-leave`
**Version bump:** patch — a leave no longer drops a save's result or error, a bugfix ([`docs/versioning.md`](../../../versioning.md))
**Skills to load:** [`add-ui-component`](../../../../.agents/skills/add-ui-component/SKILL.md), [`add-workspace-location`](../../../../.agents/skills/add-workspace-location/SKILL.md), [`add-swift-test`](../../../../.agents/skills/add-swift-test/SKILL.md)
**Rules that bind:** `.cursor/rules/swift-tests.mdc`
**Context:** [unsaved-work.md §2](../unsaved-work.md#2-one-leave-check); working rules (Batch 1): "Every way of leaving asks one check, which holds one step", "Saving is reported where the state already is", "The composer and the metadata board are bridged, not changed"; spike-wide "The Citation composer is frozen"; audit [H7, L29](../app-audit.md#h7--leaving-promote-while-done-is-saving); the Landed notes of [S18-01](S18-01-unsaved-work-list.md), [S18-02](S18-02-inline-drafts.md) and [S18-03](S18-03-leaving-the-window-asks.md)
**Planned:** 2026-12-02 against `main` @ `4f85037`
**Landed:** `SourceTypePageModelTests.aSaveInFlightIsNotHeld` also asserted the let-through and became `aSaveInFlightHoldsTheLeave` (the plan named three such tests). T-7 and T-8 leave to the Metadata root, not Sources. `PVInlineDraft.SaveFailure` is `Equatable`. The limit is an injected wait (`saveWait: () async -> Void`, default 30 seconds) in place of `saveWaitLimit: Duration`, so T-4 releases it itself, and the check counts `savesLooked` so T-4 to T-6 wait on a look instead of sleeping.
**Review:** [`S18-04-saves-hold-a-leave.review.md`](S18-04-saves-hold-a-leave.review.md) — Fits with changes, Ready with changes; 2 rounds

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

A leave asked while a save runs waits for the save. On success the leave goes on: it asks about whatever is still unsaved, then goes where the researcher asked. On failure the leave is cancelled, the researcher stays where the save was made, and the error shows there and is spoken. A wait longer than 30 seconds ends as Keep editing. Promote's Done no longer navigates to the graph from wherever the researcher went, and Done is off until the page's first load.

**Why now.** Audit H7: the leave check lets every `.saving` entry through, so ⌘[ during Promote's Done leaves; the save's `Task` then calls `go(to: graphLocation)` from the new place on success, or writes its error to a model no view shows. ⌘Q during a save kills the write. Audit L29: before the first load `canFinish` is true, so a quick Done sends an empty batch and reads "the catalog changed".

**What stays.** A leave with no save running asks exactly as S18-03 left it. The confirm, its copy and the composer's own question are unchanged. The composer's saves are not tracked (frozen). No new chrome or copy.

## 2. User stories

**US-1.** As a researcher who leaves while a save runs, I keep the save's result, so that my Done is not lost or misreported.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-1.1 | Promote, Done pressed; at once ⌘[ (or a sidebar click on Sources) | Nothing moves while "Promoting…" shows. The save succeeds: the app goes Back (or to Sources), not to the graph; the success toast shows |
| AC-1.2 | As AC-1.1; the save fails (a store error) | The app stays on Promote with the error callout, which VoiceOver speaks; the leave is dropped (a later ⌘[ leaves at once) |
| AC-1.3 | As AC-1.1; the save is refused as stale | The app stays on Promote with "The catalog changed" and proposes again; the leave is dropped |
| AC-1.4 | Promote, Done pressed; at once ⌘Q (or ⌘W, or Sign Out) | The app waits; on success it quits (or signs out); on failure it stays open on Promote with the error |
| AC-1.5 | Source page, description edited, Save pressed; ⌘[ while the save runs, with the title edit also open and dirty | After the save, the "Discard changes?" confirm names the title only |
| AC-1.6 | Source page description Save; ⌘[ while it runs; the save is kept with an error | The leave is dropped; the description editor stays open with its error and is scrolled to |
| AC-1.7 | A save that runs past 30 seconds with a leave waiting | The leave ends as Keep editing (a waiting Quit answers "do not quit"); the saving entry is shown; the save keeps running |
| AC-1.8 | Promote, Done pressed, nothing else pressed | On success the app goes to the graph, as today |

**US-2.** As a researcher who opens Promote and presses Done at once, I am not told the catalog changed.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-2.1 | Promote opened, before its proposal has loaded | Done is disabled; pressing Return or clicking it sends nothing |
| AC-2.2 | The first load fails | Done stays disabled until Try again loads the page |

## 3. Scope

| In | Covered by |
| --- | --- |
| The check holds a leave while any entry reports saving, and settles it when none does | STEP-2, D-1, D-2, D-3, AC-1.1, AC-1.5 |
| A save that failed cancels the leave and shows its entry (`saveFailed`, on either kind of entry) | STEP-1, STEP-2, D-4, AC-1.2, AC-1.3, AC-1.6 |
| A 30-second limit on the wait | STEP-2, D-5, AC-1.7 |
| Quit, the window's close and Sign out wait the same way | STEP-2, STEP-5, AC-1.4 |
| A save's own navigation goes only from its page with no leave held (`WorkspaceNavigation.goAfterSave`); Promote's Done uses it, and its entry reports a failed Done | STEP-3, D-6, D-7, AC-1.1, AC-1.8 |
| Promote: Done off until the first load (L29) | STEP-3, D-8, AC-2.1, AC-2.2 |
| `PVInlineDraft`, the Source type page and the Source page's metadata entry report a failed save | STEP-1, STEP-4, D-9, AC-1.6 |
| Docs and skills that say a save in flight is let through, or teach the entry's shape | STEP-6 |

| Out | Home |
| --- | --- |
| The composer's saves; any file under `Features/CitationComposer` | not planned (working rule "The Citation composer is frozen") |
| The metadata board reporting a store failure, which it shows in the page banner (it falls back to the confirm, Edges) | not planned (working rule "The composer and the metadata board are bridged, not changed") |
| A loading state on Promote | not planned (dropped in the map) |
| A cue drawn while a leave waits | not planned (user, 2026-12-02) |
| The composer bridge's untokened `proceed()` | S18-05 |
| Sheets reporting saving (`isRunning`); the sheets' own after-save navigation (`SourcesListView` Add Source, `SourceCopyDialog`, `SourceMoveDialog`, `SourceTypePageModel.open(copy:)`) moving to `goAfterSave` | S18-05 |

## 4. Current state

| Area | Where | Today |
| --- | --- | --- |
| Check | `macos/App/Features/Workspace/WorkspaceLeaveCheck.swift` `hold(_:step:onKeepEditing:)`, `walk()`, `dirtyAsked()`, `clear()` | `hold` builds the self-asking queue and walks; `.saving` entries are neither asked nor waited on. Doc comment line "A `.saving` entry is not asked (a leave lets it through)" |
| Check | same file, `init(work:windowShowsSheet:bringWindowForward:)`, `leave(step:onKeepEditing:)` | `leave` returns `.held` only when `hold` is true; no time limit exists |
| Kit entry | `macos/App/DesignSystem/Components/Confirm/PVUnsavedWork.swift` `PVUnsavedAsked`, `PVUnsavedState.of(saving:dirty:)` | Four closures; nothing reports how a save ended |
| Inline draft | `macos/App/DesignSystem/Components/InlineEdit/PVInlineDraft.swift` `save(_:)`, `unsavedEntry(label:)`, `error` | `.kept(error: nil)` (two call sites each in `SourceNotesSection` and `SourceCredibilitySection`) leaves no trace that the save failed |
| Promote | `macos/App/Features/Promote/PromoteModel.swift` `promote()` | On success always `navigation?.go(to: entry.graphLocation)`; H7 |
| Promote | same, `canFinish`, `load()` | `canFinish` is true before the first load (`flow.rows` empty → `targetsChosen`); L29 |
| Promote | same, `unsavedEntry` | `.of(saving: isSaving, dirty: flow.hasUnsavedDecisions)`; `show: {}` |
| Promote | `macos/App/Features/Promote/PromoteFlow.swift` `load(…)`, `targetsChosen` | No record of a first load |
| Source type page | `macos/App/Features/SourceTypes/SourceTypePageModel.swift` `unsavedEntry`, `submit()`, `saveError` | Doc says "a Save in flight is let through" |
| Quit | `macos/App/App/ProvenenciaApp.swift` `applicationShouldTerminate` | Unchanged by this PR: `.held` → `.terminateLater` already covers a waiting leave |
| Tests | `macos/ProvenenciaTests/WorkspaceLeaveCheckTests.swift` `nothingDirtyRunsAtOnce`, `leaveRunsHoldsOrRefuses` | Assert a `.saving` entry is let through; they change |
| Tests | `macos/ProvenenciaTests/PromoteModelTests.swift` `unsavedEntryIsSavingWhileDoneRuns` | Asserts `!check.hold(.back, …)` while saving; it changes |
| Tests | `macos/ProvenenciaTests/LeaveCheckFixtures.swift` `Draft`, `WorkspaceLeaveCheck.testing(sheet:bringForward:)` | `Draft` is not `@Observable`, so no settle can be seen |
| Tests | `macos/ProvenenciaTests/AppLaunchTests.swift` `quittingDelegate(sheet:)` | No Quit with a save running |
| Tests | `macos/ProvenenciaTests/QueryHandleWaiting.swift` `waitUntil(timeout:_:)`; `macos/App/Platform/FakeStore.swift` `applyPromoteGraphAlignmentHold`, `applyPromoteGraphAlignmentError`, `lastPromoteBatch` | The helpers the new tests use |
| Docs | `docs/macos-client-patterns.md` "Unsaved work and row commits" ("a `.saving` entry is let through"); `docs/promote-graph-alignment.md` "Leaving" | Say the opposite of this PR |

**Precedent.** S18-03 ([#1083](https://github.com/Jake-Robins-Studios/provenencia/pull/1083)) added a held leave that ends as Keep editing when replaced or reset, with the half answering Quit: the wait ends the same way. `PVInlineDraft.save(_:)` (S18-02) is the shape for a draft that records how its save ended. No code in `macos/App` uses `withObservationTracking` yet; D-2 is its first use.

## 5. Decisions

| ID | Decision | Why | Rejected |
| --- | --- | --- | --- |
| D-1 | `hold` first checks every entry: any saving holds the leave with no question up (`ask` stays nil, `isHolding` true). Once none is saving, the walk runs as today, built afresh: self-asking entries, then the confirm, then the step. | Working rule "Every way of leaving asks one check" order: saves first. | Walking first and waiting after — a confirm could discard a draft whose save then lands |
| D-2 | The check sees a settle by observation: `withObservationTracking` over every entry's saving read and `work.entries`, re-armed on each change; `onChange` hops to the main actor with `Task { @MainActor in … }` and is ignored unless the turn it was armed on is still current. | Rule "Saving is reported where the state already is": every saving entry's state is already `@Observable`. | A settle callback each entry calls — every saving entry would change |
| D-3 | The wait covers every entry that reports saving at any check while waiting; the walk starts only when none does. An entry removed from the list (its page unmounted) stops counting. The observation reads saving and `work.entries` only, is first armed when the wait begins, and is re-armed only while the wait is still on and its turn current. | A second save started during the wait must finish too. | Waiting only on the entries saving at the press |
| D-4 | Saving and failure are read from either kind of entry (`PVUnsavedEntry.Kind.isSaving` and `saveFailed`, Codebase fit), so a self-asking sheet reports both with no check change. At settle, an entry the wait covered whose `saveFailed()` is true cancels the leave: `keepEditing(showing: false)`, then `show()` on the first such asked entry in `work.entries` order, and on no other; a self-asking entry has no `show` and is passed over (a sheet is already on screen). A covered entry that ends dirty without `saveFailed` is asked about by the confirm. | The rule's "failure cancels the leave"; `.dirty` alone cannot tell a failure from more typing. | A `.failed` case of `PVUnsavedState` — the confirm would then have to ask about it |
| D-5 | The wait has a limit of 30 seconds, counted from the leave's press; a save that starts during the wait does not extend it, and a replacing leave starts its own. At the limit the leave ends as `keepEditing(showing: false)` and the first asked entry in `work.entries` order still saving is shown, as D-4 picks; the save runs on. | User, 2026-12-02: no cue drawn, with a timeout. | No limit — a hung save would keep Quit waiting for good |
| D-6 | Promote's entry reports `saveFailed` while `saveError` or `flow.staleNote` is set; `done()` already clears both. `show` stays `{}`: `showingNotices` already scrolls the new callout into view, and S18-34 speaks it. | One source of "Done failed" the page already shows. | A new flag on the model |
| D-7 | A save's own navigation is `WorkspaceNavigation.goAfterSave(from:to:)`: it does nothing while `leaveCheck.isHolding` or when `currentLocation != page` (`WorkspaceLocation` `==`), else `go(to:)`. Promote calls `navigation?.goAfterSave(from: entry.location, to: entry.graphLocation)`; with `navigation` nil nothing happens. | unsaved-work.md §2: "A save's own navigation goes through the check too"; the layer that owns the check owns the rule. | A Promote-private check — each later sheet would copy it |
| D-8 | `PromoteFlow` records its first load (`loaded`, set in `load(…)`), and `canFinish` requires it. | L29; the flow owns `targetsChosen`, which the empty rows make true. | `isLoading` starting true — `retryLoad`'s guard reads it |
| D-9 | `saveFailed` is required on `PVUnsavedAsked`. `PVInlineDraft` holds one value for how its last save ended (Codebase fit); every `.kept` counts, an empty note's included, since its draft stays open. The Source type page passes `saveError != nil`; the Source page's metadata entry passes `metadata.fieldError != nil || metadata.addRow?.error != nil`. | Every entry that reports saving states how it fails. | A `{ false }` default — entries would opt out unseen; a second flag beside `error` — two fields kept in step by hand |

**Rules this plan bends.** None.

## 6. Design

### Codebase fit

| New *(this PR adds)* | Kind | Closest existing | Why not reuse or extend it |
| --- | --- | --- | --- |
| `PVUnsavedAsked.saveFailed` *(new)*: `let saveFailed: @MainActor () -> Bool`, required, last | field | `PVUnsavedAsked.state` | `state` drives the confirm; failure is read only at settle (D-4) |
| `PVUnsavedEntry.Kind.asksItself(ask:saving:saveFailed:)` *(new associated values)*, each `@MainActor () -> Bool = { false }`; `Kind.isSaving` and `Kind.saveFailed` *(new)* computed (`.asked`: `state() == .saving` and its `saveFailed()`) | enum case, props | `PVUnsavedEntry.Kind` | The composer's saves are not tracked (frozen), so its bridge keeps the defaults; `case .asksItself(let ask, _, _)` at the check's two matches |
| `PVInlineDraft.SaveFailure` *(new)* `struct { let message: String? }`; `private(set) var saveFailure: SaveFailure?` *(new)*, set by `.kept`, cleared when a save starts; `error` becomes `get { saveFailure?.message } set { saveFailure = newValue.map(SaveFailure.init) }`, so every place that clears `error` (`current`, `begin`, `close`, `SourceNotesSection` line 125) clears it | property | `PVInlineDraft.error` | `error` alone is nil for `.kept(error: nil)` |
| `WorkspaceLeaveCheck` `saveWaitLimit: Duration = .seconds(30)` *(new)* init parameter; private `@ObservationIgnored` `waitedOn: Set<PVUnsavedEntry.ID>?` (nil when not waiting) and `waitLimit: Task<Void, Never>?`; `beginWait()` (seeds `waitedOn`, starts `waitLimit`, first `watchSaves`), `watchSaves(turn:)`, `savesChanged(turn:)`, `startWalk() -> Bool`, `finish()` *(new)* | members | `walk()`, `turn`, `clear()`, `proceed()` | Extended in place; `startWalk` is the queue-building half of today's `hold`, `finish` the tail of today's `proceed`, each shared with the settle |
| `PromoteFlow.loaded` *(new)* `private(set) var` | property | `targetsChosen` | — |
| `WorkspaceNavigation.goAfterSave(from:to:onKeepEditing:)` *(new)*, `onKeepEditing` optional as `go(to:onKeepEditing:)`'s, passed through | func | `go(to:onKeepEditing:)` | `go` replaces a held leave |
| `PromoteEntry.location` *(new)* computed, `.promote(…)` of its own fields | prop | `PromoteEntry.graphLocation` | — |
| `Draft` in `LeaveCheckFixtures.swift`: `@Observable`, `var failed = false`, passed as `saveFailed`; `SelfAsker` in `WorkspaceLeaveCheckTests` gains `saving` and `failed`, passed to `.asksItself`; `testing(sheet:bringForward:saveWaitLimit:)` gains the limit, default `.seconds(30)` | helper | the same fixture | Extended; the file imports `Observation` |

**Builds on.** `PVDiscardGate` and its Keep editing half (S18-03); the `turn` token (S18-01); `waitUntil` and `FakeHold` in tests.
**Deletes.** The "let through" doc lines (§4 rows Check, Source type page, Docs); the let-through assertions in the three tests named in §4.
**Next adds.** S18-05: a self-asking sheet passes `saving: { isRunning }` and its failure, and its after-save navigation calls `goAfterSave`; no check change.

### Reach

| New path or state | Destination | Checked: resets on the new id · handles a missing referent · shows the state |
| --- | --- | --- |
| `isHolding` true with `ask` nil while waiting | `WorkspaceView.workspaceLeaveConfirm`, the composer bridge (`held`) | The confirm shows only for `ask`; the composer is not asked during the wait (its entry is queued only by `startWalk`) |
| A waited leave settling after its page unmounted (`fallbackToSectionRoot`) | `startWalk` → the step | The removed entry stops counting (D-3); the step navigates from the section root |
| A save succeeding while a leave is held | `WorkspaceNavigation.goAfterSave` | D-7: no navigation; Promote's toast still shows |

### Scale

None — the check reads at most the handful of entries one window holds (about ten on a Source page), once per change while a leave waits.

### Edges

- **Assumptions.** Each entry's saving read is `@Observable` state (`PromoteModel.flow`, `PVInlineDraft`, `SourceTypePageModel`, `MetadataBoardModel`); a state read from plain state would never settle and would end at the limit (T-4). The settle runs a main-actor hop after the change, so the code that ends a save finishes its synchronous work (Promote's `saveError`, `staleNote`, its own success navigation) before the check looks (T-7, T-8).
- **Neighbors.** No entry saving → today's walk (T-1, `nothingDirtyRunsAtOnce`). Saving then nil → step (T-1). Saving then `.dirty` with no failure → the confirm (T-2). Saving then failed → Keep editing and show (T-3). A second leave during the wait replaces the first, whose half runs; the second waits (T-5). `reset()` during the wait ends it (T-5).
- **Removed inputs.** An entry that leaves the list during the wait stops counting (D-3, T-6). A failed entry left from an earlier save that the wait did not cover does not cancel the leave (D-4, T-3).
- **Real data.** None — no table or seed drives the rule.
- **Untrusted size.** None — entries come from mounted views.
- **The board.** A board refusal cancels the leave; a store failure, shown in the page banner, ends dirty with no `saveFailed`, so the confirm asks about the board (Out).

### Schema

None — no catalog change.

### Go core

None — Swift only.

### FFI

None —

### macOS

The check, sketched:

```swift
init(work:windowShowsSheet:bringWindowForward:saveWaitLimit: Duration = .seconds(30))

func hold(…) -> Bool {
    if isHolding { keepEditing(showing: false) }
    held = pending; ask = nil; turn += 1
    gate.hold(step, onKeepEditing: onKeepEditing)
    if work.entries.contains(where: { $0.kind.isSaving }) { beginWait(); return true }   // D-1
    if startWalk() { return true }
    clear(); return false
}
// savesChanged(turn:): still saving → add the saving ids to waitedOn, re-arm;
// else a covered entry's saveFailed → keepEditing(showing: false), show it;
// else startWalk(), or finish() when it asks nothing.
// finish() (new, private): the tail of proceed() (gate.discard(), clear(), the step),
// which proceed() now calls.
```

`clear()` cancels `waitLimit` and sets `waitedOn` to nil. `leave(step:onKeepEditing:)` and `ProvenenciaApp.swift` do not change: a waiting leave is `.held`, which Quit answers `.terminateLater`, and it still brings the window forward, showing the page whose save runs. No view, kit control or L10n key changes.

### Strings

None — no copy. The confirm, Promote's error callouts and its success toast are unchanged.

## 7. Steps

**STEP-1 — The kit reports a failed save**
Files: `PVUnsavedWork.swift`, `PVInlineDraft.swift` (its own `unsavedEntry`), `PVInlineDraftTests.swift`; the other `PVUnsavedAsked(` sites (`PromoteModel.swift`, `SourceTypePageModel.swift`, `SourcePageModel.swift` `metadataEntry`, `LeaveCheckFixtures.swift`; `WorkspaceNavigationTests.swift` line 1196 and `PVUnsavedWorkTests.swift` lines 44 and 62, which pass `saveFailed: { false }`); the `.asksItself` matches in `WorkspaceLeaveCheck.swift` and `PVUnsavedWorkTests.swift` line 97, which become `.asksItself(let ask, _, _)`. Skill: `add-ui-component`.
Do: the kit rows of Codebase fit; each site passes its `saveFailed` per D-6 and D-9 (Promote's and the Source type page's land here, their tests in STEP-3 and STEP-4).
Check: T-9 passes; `xcodebuild test` builds with no warning.

**STEP-2 — The check waits for saves**
Files: `WorkspaceLeaveCheck.swift`, `LeaveCheckFixtures.swift`, `WorkspaceLeaveCheckTests.swift`. Skill: `add-swift-test`.
Do: D-1 to D-5 and the sketch; update the type's doc comment (the order now opens with the wait). Change `nothingDirtyRunsAtOnce` and `leaveRunsHoldsOrRefuses` so a `.saving` entry holds (their let-through lines go).
Check: T-1 to T-6 and T-14 pass.

**STEP-3 — Promote's Done**
Files: `WorkspaceNavigation.swift`, `WorkspaceNavigationTests.swift`, `PromoteModel.swift`, `PromoteFlow.swift`, `PromoteModelTests.swift`. Skill: `add-workspace-location`.
Do: D-7's `goAfterSave` and `PromoteEntry.location`; D-8. Rewrite `unsavedEntryIsSavingWhileDoneRuns` as T-7.
Check: T-7, T-8, T-10, T-11 pass; the other `PromoteModelTests` and `WorkspaceNavigationTests` pass.

**STEP-4 — The Source type page reports a failed save**
Files: `SourceTypePageModel.swift`, `SourceTypePageModelTests.swift`.
Do: its entry's doc says a Save in flight holds a leave.
Check: T-12 passes.

**STEP-5 — Quit waits**
Files: `AppLaunchTests.swift`.
Do: T-13 only; no app code changes.
Check: T-13 passes.

**STEP-6 — Docs**
Files: `docs/macos-client-patterns.md` ("Unsaved work and row commits": a save in flight holds a leave until it settles, then the walk; a failed save cancels and shows; the 30-second limit; `saveFailed` on both kinds; `goAfterSave`; one clause that the check sees a settle through `withObservationTracking`, for the next waiter to reuse); `.agents/skills/add-workspace-location/SKILL.md` (the unsaved entry: `saveFailed`, a save holds a leave, `goAfterSave` beside `go(to:)`); `.agents/skills/add-ui-component/SKILL.md` (the entry shape: `saveFailed`); `docs/promote-graph-alignment.md` ("Leaving": Done holds a leave and navigates only when still on Promote; Done is off until the first load); `docs/deployment-plan/spike-18/completed.md`; the map row in `docs/deployment-plan/spike-18/deployment-plan.md`, and S18-05's scope entry gains: the after-save navigation of `SourcesListView` Add Source, `SourceCopyDialog`, `SourceMoveDialog` and `SourceTypePageModel.open(copy:)` moves to `goAfterSave`; this plan.
Do: per the Definition of done.
Check: `python3 scripts/check-plan-docs.py docs/deployment-plan/spike-18/prs/S18-04-saves-hold-a-leave.md` passes; links resolve.

Commits: one per behavior. The subject is one full imperative sentence that says what changed for the researcher, ending in a period, like the rest of `git log` ("Restore list scroll after the sort is applied."). No WIP commits.

## 8. Tests

All Swift Testing, `@MainActor`. Waits use `waitUntil`; Promote's saves use `applyPromoteGraphAlignmentHold`.

| ID | Layer | File · test | Case: input → expected | Covers |
| --- | --- | --- | --- | --- |
| T-1 | Swift | `WorkspaceLeaveCheckTests` `aSaveInFlightHoldsTheLeaveUntilItSettles` *(new)* | `Draft(state: .saving)`; `hold` → true, `ask` nil, step 0; state → nil → step 1, not holding | AC-1.1, D-1, D-2 |
| T-2 | Swift | same, `aSaveThatEndsDirtyIsAskedAbout` *(new)* | saving → `.dirty`, `failed` false; plus a second dirty `Draft("the title")` → `ask?.labels` lists both | AC-1.5, D-4 |
| T-3 | Swift | same, `aFailedSaveCancelsTheLeaveAndShowsIt` *(new)* | saving → `.dirty` with `failed` true → half 1, step 0, `shows` 1, not holding. A second `Draft` with `failed` true and never saving does not cancel a later wait | AC-1.2, AC-1.6, D-4 |
| T-4 | Swift | same, `aSaveOutlastingTheLimitEndsTheLeave` *(new)* | `testing(saveWaitLimit: .milliseconds(50))`; state stays `.saving` → half 1, `shows` 1; state → nil afterwards → step stays 0 | AC-1.7, D-5 |
| T-5 | Swift | same, `aLeaveDuringTheWaitReplacesIt` *(new)* | hold A waiting; hold B → A's half runs; settle → B's step only. Then hold waiting; `reset()` → half, and a later settle runs nothing | D-1, D-3 |
| T-6 | Swift | same, `aSaveStartedOrRemovedDuringTheWait` *(new)* | entry 1 saving; entry 2 turns `.saving`; entry 1 → nil → still holding; entry 2's id removed from `work` → step runs | D-3 |
| T-7 | Swift | `PromoteModelTests` `aLeaveDuringDoneWaitsAndGoesWhereAsked` *(replaces `unsavedEntryIsSavingWhileDoneRuns`)* | `TempFolders.attachedNavigation`, then `go(to: .promote(…))` with the model's entry values; Promote entry on its list; Done held; `go(to: .sources)` → holding, location unchanged; release → location Sources, never the graph; success toast | AC-1.1, D-7 |
| T-8 | Swift | same, `aFailedDoneCancelsTheLeave` *(new)* | as T-7 with `applyPromoteGraphAlignmentError` set → not holding, location Promote, `saveError` set; then made stale as `aStaleDoneReproposes` makes it → `flow.staleNote` set, location Promote | AC-1.2, AC-1.3, D-6 |
| T-9 | Swift | `PVInlineDraftTests` `aKeptSaveReportsFailed` *(new)* | `.kept(error: nil)` → entry `saveFailed()` true, `error` nil; typing → false; `.kept(error: "bad")` then `error = nil` → false; a `.saved` save → false | AC-1.6, D-9 |
| T-10 | Swift | `WorkspaceNavigationTests` `goAfterSaveOnlyFromThePage` *(new)*; `PromoteModelTests` `doneGoesToTheGraph` *(new)* | `goAfterSave(from: A, to: B)` on A → B; on C → C; on A with a leave held → A, and the held leave's step still runs. Promote: no leave → after Done, the graph | AC-1.8, D-7 |
| T-11 | Swift | same, `doneIsOffUntilTheFirstLoad` *(new)* | before `load()`: `canFinish` false, `done()` → `lastPromoteBatch` nil; a failed first load → still false; a load → true | AC-2.1, AC-2.2, D-8 |
| T-12 | Swift | `SourceTypePageModelTests` `aFailedSaveReportsFailed` *(new)* | as `aStoreFailureOnSaveIsNotALabelError` → `unsavedEntry.saveFailed()` true; `revertEdit()` → false | D-9 |
| T-14 | Swift | `WorkspaceLeaveCheckTests` `aSavingSelfAskingEntryHoldsTheLeave` *(new)* | `SelfAsker(holds: false)` with `saving` true → held, not asked; `saving` false → asked, then step | D-4 |
| T-13 | Swift | `AppLaunchTests` `quitWaitsForASave` *(new)* | `Draft(state: .saving)`; `applicationShouldTerminate` → `.terminateLater`, no reply; state → nil → replies `[true]`. Then a fresh `Draft(state: .saving)` on a fresh delegate; state → `.dirty`, `failed` → true → replies `[false]` | AC-1.4 |

Must stay green: everything `scripts/check-pr.sh` runs. Most likely to break: `WorkspaceLeaveCheckTests`, `PromoteModelTests`, `WorkspaceNavigationTests`, `AppLaunchTests`.

## 9. Definition of done

```
- [ ] Every AC in §2 is true: test name or manual check line for each
- [ ] Every T-# in §8 exists and passes
- [ ] scripts/check-pr.sh prints check-pr: PASS (gofmt, go vet, go test, Xcode tests with no Swift warning, catalog and plan-doc checks)
- [ ] No Out line was implemented; no code outside §4 / §6 was refactored
- [ ] New user-facing copy is in L10n + Localizable.xcstrings; no stale strings left — none added
- [ ] Sweep: `rg -n "let through|lets a leave through|a leave lets it through" macos/App docs/*.md .agents .cursor/rules` finds nothing about the leave check; `scripts/check-guidance-names.py` passes (check-pr runs it)
- [ ] Every row of **Rules this plan bends** has the user's answer, and its rule is updated — none
- [ ] UI matches the brief inventory; no new kit primitive unless the brief marks it New — not gated, nothing drawn
- [ ] Version bump as the header says (VERSION, core/version.go, MARKETING_VERSION together): patch
- [ ] This plan: Status → Landed in #N (date); a Landed note lists every difference from the plan
- [ ] deployment-plan.md: map row status; completed.md: one short paragraph of what shipped
- [ ] Brief moved to design/archive/ and design/README.md updated (if gated) — not gated
- [ ] Domain doc updated: macos-client-patterns.md, promote-graph-alignment.md (STEP-6)
- [ ] PR description: what shipped, AC evidence, deviations, manual check
```

## 10. Manual check

On a project with a Source whose Evidence graph has two Subjects:

1. Open Promote on one Subject and press Done at once: Done is disabled until the rows show, and no "The catalog changed" appears (AC-2.1).
2. Decide a row, press Done and at once ⌘[: nothing moves while "Promoting…" shows; then the app is on the page before Promote, not the graph, and the toast shows (AC-1.1).
3. Repeat step 2 with ⌘Q: the app quits once the save ends (AC-1.4). Repeat with Provenencia ▸ Sign Out: it signs out after the save.
4. A failed Done cannot be made from one window: AC-1.2 and AC-1.3 are T-8, and the callout's speech is S18-34's (a danger `PVCallout` that appears is spoken).
5. On a Source page, edit the description and the title; press Save on the description and at once ⌘[: after the save, "Discard changes?" names the title (AC-1.5).

## 11. Risks and stop conditions

| Risk | Mitigation |
| --- | --- |
| The settle hop does not run while Quit waits in `.terminateLater` (AppKit runs a modal run loop mode) | Manual check 3; S18-03's confirm already draws and answers in that mode |

**Stop and report if:**

- `WorkspaceLeaveCheck.hold` no longer builds its queue and walks as §4 says, or `PVUnsavedAsked` gained fields since the base.
- `withObservationTracking` with a main-actor hop cannot build without a Swift warning.
- Manual check 3 shows ⌘Q during Done neither quitting after the save nor answering at the limit.
- Promote's success path cannot tell it is still on its page from `navigation.currentLocation` (D-7).
- Any step needs a file under `Features/CitationComposer` or `Features/MetadataBoard`.

## 12. Open questions

None.

## 13. PR

**Title:** S18-04 — A save in flight holds a leave
**Body:** objective in one sentence; what shipped against US-1 and US-2; AC evidence; deviations from the plan; manual check; `Plan: docs/deployment-plan/spike-18/prs/S18-04-saves-hold-a-leave.md`.
