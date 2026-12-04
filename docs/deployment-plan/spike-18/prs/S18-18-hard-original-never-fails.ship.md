# Ship log — S18-18 A hard original never fails the page or a saved edit

**Plan:** [`S18-18-hard-original-never-fails.md`](S18-18-hard-original-never-fails.md) · **Branch:** `s18-18-hard-original-never-fails` · **PR:** #1133
**State:** ready

## Round 0 — implement
Head `7fa0d986e`. Gate PASS (orchestrator run). Report deviations: AC-2.2 not met as written — `SetSourceCover` to an Artifact whose stage failed returns `sources.invalid` (existing `requireRasterCoverArtifact` refuses a cover with no thumbnail); `TestWriteAfterFailedThumbnail` pins the refusal. Version bump 0.68.0 → 0.68.1 (main moved). Steps 3–4 share a commit. `thumbnailFill` lost `skipped` (D-10). `run` returns nothing and logs session failure with a `settled` count. Migration 000022 comment still names `SourceIDsForFile` (migrations not edited).

## Round 1 — review
Reviewers: CON, MNT, SEC+PRF. Skipped: UX (no `macos/App/**`, strings, or error codes).

| ID | Lens | Severity | Title | Decision | Evidence / reason |
| --- | --- | --- | --- | --- | --- |
| CON-1 | CON | major | AC-2.2 not met: cover to an Artifact whose stage failed returns `sources.invalid` (copy "Invalid source.") | To user → accepted refusal (user, 2026-12-03) → F-4 | verified: `requireRasterCoverArtifact` (`core/database/sources/sources.go:792`) refuses a File with no thumbnail; contradicts AC-2.2. Includes CON's UX note on the copy |
| PRF-1 | PRF | minor | `file_derivatives` Search path reprojects every Source holding the File, not only the one whose cover it is (O(Artifacts²) on a 500-Artifact first load) | Rejected (user, 2026-12-03: keep D-6; a File belongs to one Source, a Source holds 10–20 Artifacts) | verified: `existingSourceCoverThumb` (`searchindex.go:629`) reads only `primary_artifact_id` with `cover_mode='artifact'`; narrowing contradicts D-6's user-agreed path |
| MNT-1 | MNT | minor | `RunChanges` asks `AllUnaudited` and `WithoutUnaudited` for one fact | Fix now → F-1 | read `core/writes/run.go:55,66` |
| MNT-2 | MNT | minor | `thumbnailPass.settled` is struct state for one log count | Fix now → F-2 | read `thumbnail_pass.go:30,148,174,192` |
| CON-2 | CON | minor | D-2 session-failure path in `run` untested | Fix now → F-2 | `rg "thumbnails not made"` hits only the `log.Printf` |
| MNT-3, MNT-4, MNT-5/CON-3, MNT-6, MNT-7 | MNT, CON | nit | Stale name, article, rewraps, stale test message, caches-doc intro | Fix now → F-3 | stale text in files this PR changes |

Nits (logged): `CON-4 · core/writes/run_test.go · mixed audited+Unaudited list reprojection unpinned; no production caller builds one`

### Fix plan 1

**F-1 — `RunChanges` asks one unaudited question** (from MNT-1)
Files: `core/writes/run.go`, `core/database/effects/resolve.go`, `core/database/audit/audit.go`.
Do: call `audited, err := effects.WithoutUnaudited(changes)` once before `Resolve`; `unauditedOnly := len(audited) == 0`; pass `audited` to `audit.Record`. Replace `AllUnaudited` with a single-type `effects.Unaudited(entityType string) (bool, error)` used by `audit.validateChange` (rename its local `none` → `unaudited`, MNT-3). No other caller: `rg -n "AllUnaudited" core api` prints nothing after.
Check: existing `core/writes` and `core/database/audit` tests pass; scripts/check-pr.sh PASS.

**F-2 — The thumbnail pass counts what it did not make without struct state; the session-failure path is tested** (from MNT-2, CON-2)
Files: `api/ffi/handlers/thumbnail_pass.go`, `api/ffi/handlers/thumbnails_test.go`.
Failing test first: `TestWorkspaceThumbnailPass/a session failure on the second batch fails no call` — more than 16 jobs; a hook makes the second batch's session open (or `withStaged`) fail; assert `GetSourceWorkspace` returns no error, the first 16 paths are set, the rest `""`, and the log holds `thumbnails not made` exactly once with the right count. Use the narrowest existing seam (a test hook in the same style as the `stageJob` hook) rather than breaking the catalog on disk.
Do: remove the `settled` field; have `runThen` return the count of jobs not settled alongside its error (or wrap it into the error) so `run` logs `provenencia: <n> thumbnails not made: <err>` from that.
Check: the new subtest and T-3/T-4 pass; scripts/check-pr.sh PASS.

**F-3 — Stale text** (from MNT-3, MNT-4, MNT-5/CON-3, MNT-6, MNT-7)
Files: `.agents/skills/add-catalog-migration/SKILL.md` ("A `Unaudited`" → "An `Unaudited`"); rewrap the `need` comment in `thumbnail_pass.go`, the `WithoutUnaudited`/`Unaudited` comments in `effects/resolve.go`, the `Commit` comment in `core/derivatives/ensure.go`; `core/database/effects/registry_completeness_test.go:68` message "should be an Unaudited effect"; `docs/catalog-caches.md` intro says it also lists process caches that are not over the catalog.
Check: scripts/check-pr.sh PASS.

**F-4 — AC-2.2 records the agreed refusal** (from CON-1; user, 2026-12-03)
Files: `docs/deployment-plan/spike-18/prs/S18-18-hard-original-never-fails.md`.
Do: AC-2.2 row → "`SetSourceCover` to that Artifact | `sources.invalid`; no cover set, as for an image that fails to decode (user, 2026-12-03)"; update T-4's row to match; reword the Landed note's AC-2.2 sentence to say the user accepted it.
Check: `python3 scripts/check-plan-docs.py` on the plan clean.

## Round 1 — fix
Head `9f84275a9`. F-1–F-4 done (F-2 added a `commitSession` seam beside `stageJob`; `runThen` returns `(notMade, err)`; new subtest not run red, as it needed the seam to compile). Read by orchestrator: MNT-1 Resolved, MNT-2 Resolved, CON-2 Resolved (subtest asserts 16 set, "3 thumbnails not made: session closed" once), nits Resolved. No Fix-now blocker or major, so no round 2.
Gate FAIL: xcode-test, `WindowRootLeaveListTests.windowRootOwnsTheListAndTheQuestion` (`WorkspaceNavigationTests.swift:1553,1565`, settle timeouts). The PR changes no Swift beyond `MARKETING_VERSION`; the same Swift passed at `7fa0d986e`, and the implementer saw the same test fail once in round 0. A flaky test outside this PR → to user.

### Diagnosis — the flaky leave-list test (orchestrator, user agreed 2026-12-03)
`WindowRootLeaveListTests.windowRootOwnsTheListAndTheQuestion` hosts the whole `OnboardingView` in a never-shown window and polls layout for 10 s. The menu's `LeaveCommand`s are a mirror of `OnboardingModel`, which `OnboardingView` owns as `@State`: `.onAppear` sets each `step`, `.onChange(of: model.canAskSignOut/canCloseProject)` copies each `isAvailable`, and `.task` runs `model.load()` (`OnboardingView.swift:71-87`). Both failed waits (`:1553` closeProject never available; `:1565` no Sign out confirm, since `askSignOut` refuses while `canAskSignOut` is false) fit the view's lifecycle hooks not having run under a parallel full-suite main actor. User decision: fix the implementation so the commands read the model directly and the test needs no window, on this PR.

### Fix plan 2

**F-5 — The window owns the onboarding model; the leave commands read it directly** (user, 2026-12-03)
Files: `macos/App/App/WindowCoordinators.swift`, `macos/App/Platform/LeaveCommands.swift`, `macos/App/Features/Onboarding/OnboardingView.swift`, `macos/App/App/ProvenenciaApp.swift`, `OnboardingView`'s `#Preview`s, `macos/ProvenenciaTests/WorkspaceNavigationTests.swift` (`WindowRootLeaveListTests`), any other test that builds `WindowCoordinators()` or `OnboardingView(...)`. Skill: `add-swift-test`.
Do:
- `WindowCoordinators` creates and holds the window's `OnboardingModel` (`init(store: any GenealogyStore = GoStore(), folders: OnboardingFolders? = nil, leaveCheck: WorkspaceLeaveCheck = WorkspaceLeaveCheck())`), and builds `LeaveCommands` from the model and the leave check.
- `LeaveCommand.isAvailable` and its step read the model directly (closures given at init, e.g. `isAvailable: { model.canCloseProject }`, `step: { Task { await model.closeProject() } }`). No stored mirror: `isAvailable` is computed, so `@Observable` tracking reaches the model and the menu's `.disabled` follows it with no view in between. `run()` keeps its leave-check behavior.
- `OnboardingView` takes the model from its caller (`OnboardingView(model:)`, the app passing `appDelegate.coordinators.model`); delete the `.onAppear` step assignments and both `.onChange` `isAvailable` mirrors. `.task { await model.load() }` and everything else stay. `OnboardingChooseFileView`'s footer Sign out keeps calling `leaveCommands.signOut.run()`.
- Previews build their store/folders into a `WindowCoordinators` and pass its model.
- Update the doc comments on `LeaveCommand`/`LeaveCommands`/`WindowCoordinators` that describe the view publishing the step: they now say the commands read the window's model.
Test (rewrite `windowRootOwnsTheListAndTheQuestion`, no window, no waits): build `WindowCoordinators` with the `FakeStore` and `previewWithProject()` folders; `await coordinators.model.load()`; `#expect(closeProject.isAvailable)`; add a work entry; `signOut.run()`; `#expect(check.ask != nil)` and entries == baseline + 1; `check.discard()`; `#expect(model.signOutAsk != nil)`. Drop `.hostedWindows` from the suite if nothing in it hosts a window. Add `leaveCommandsFollowTheModel`: before `load()` both commands are unavailable; after, both available; while `isBusy` (use an existing FakeStore hold if one fits, else skip this case) unavailable.
The view half — a presented `pvConfirm` adds its sheet's entry to the environment's `pvUnsavedWork` list — is a `PVConfirm`/`PVSheet` property: if `PVUnsavedWorkTests`/`PVConfirmTests`/`PVSheetCloseStateTests` already pin it, cite the test in the report; if not, add one on a bare hosted view (a `Color.clear.pvConfirm(item:…)` with a list in the environment), using `eventually`.
Check: `xcodebuild test` passes for the touched suites; scripts/check-pr.sh PASS; `rg -n "leaveCommands\.(signOut|closeProject)\.(step|isAvailable) =" macos` prints nothing.

## Round 2 — fix
Head `f2967bbd6`. F-5 done in one commit. `LeaveCommandsTests.eachCommandAsksFirst` rewritten onto `LeaveCommand` closures (dropped its `Which` parameter and `otherRuns`); new `leaveCommandsFollowTheModel` (isBusy case skipped: no FakeStore hold fits) and `PVConfirmUnsavedWorkTests.aPresentedConfirmAddsItsEntryToTheList`. New tests not run red (need the new init to compile). Gate PASS (orchestrator run).

## Round 2 — review
Scope `9f84275a9...f2967bbd6`. Reviewers: CON, MNT (the user agreed F-5 gets one review of its commits). Skipped: SEC+PRF (no path); UX by reading the diff: router matched `macos/App/**`, but F-5 changes no copy, control or visible behavior (the menu items enable on the same rules).

| ID | Lens | Severity | Title | Decision | Evidence / reason |
| --- | --- | --- | --- | --- | --- |
| F-5 | CON | — | Resolved | — | CON: every Fix plan 2 item checked against the code; no findings |
| MNT-8 | MNT | minor | `LeaveCommands` (in `Platform/`) now takes the feature type `OnboardingModel` | Fix now → F-6 | read `LeaveCommands.swift:50`; small, agreed (layer rule), reversible |
| MNT-9 / CON (from MNT outside-lens) | MNT, CON | minor | `eachCommandAsksFirst` lost "the other command's step never runs" (S18-14 T-1) | Fix now → F-6 | read `LeaveCommandsTests.swift:8-12` |

Nits (logged, fixed in F-6 as they ride along): `MNT-10 · WorkspaceNavigationTests.swift · windowRootOwnsTheListAndTheQuestion no longer hosts the window root; rename`

### Fix plan 2 (cont.) — round-2 small fixes, gated not reviewed

**F-6 — Keep `Platform/` free of the feature type; restore the cross-command check; honest test name** (from MNT-8, MNT-9, MNT-10)
Files: `macos/App/Platform/LeaveCommands.swift`, `macos/App/App/WindowCoordinators.swift`, `macos/ProvenenciaTests/LeaveCommandsTests.swift`, `macos/ProvenenciaTests/WorkspaceNavigationTests.swift`.
Do: `LeaveCommands.init(leaveCheck:signOut:closeProject:)` takes the two built `LeaveCommand`s (or their closures), with no `OnboardingModel` in `Platform/`; `WindowCoordinators` builds the closures over its model. In `LeaveCommandsTests`, build `LeaveCommands` with two commands whose steps count separately, run each (parameterized over which) and expect its own step ran once after the leave check lets it go and the other's never. Rename `windowRootOwnsTheListAndTheQuestion` (and its suite if the name no longer fits) to say what it checks: the leave commands use the window's one list and question, e.g. `signOutGoesThroughTheWindowsListAndQuestion`.
Check: `rg -n OnboardingModel macos/App/Platform` prints nothing; scripts/check-pr.sh PASS.

## Round 2 — F-6
Head `09aec6973`. F-6 done: `LeaveCommands.init(signOut:closeProject:)`; `eachCommandRunsOnlyItsOwnStep`; suite and test renamed (`LeaveCommandsListTests.signOutGoesThroughTheWindowsListAndQuestion`). Gate PASS.
Merged `origin/main` (`96a7fe9d7`, the S18-15 plan). Its precedent line named `OnboardingView` setting `leaveCommands.closeProject.step`; retargeted to `WindowCoordinators` in its own commit. Gate PASS after merge.

## Result
Gate PASS · open: none · follow-ups: none (refused-cover copy fixed in User round 1) · to user: CON-1 (answered), PRF-1 (answered)

## User round 1 — quick fix
Batch: USR-1 (user, 2026-12-03). Path chosen by the user: fix it here on this PR.

| ID | Note | Decision |
| --- | --- | --- |
| USR-1 | A cover refused for having no thumbnail says only "Invalid source." | Fixed in `33a60cf88`: new `sources.cover_not_image` (`sources.ErrCoverNotImage`, KindUser) from `requireRasterCoverArtifact` when the File has no thumbnail (a PDF, an image that fails to decode, an unreadable original); copy "This artifact can't be the cover: Provenencia can only use an image it can read." A fileless Artifact, another Source's Artifact and a damaged derivative row stay `sources.invalid`. Tests: `TestSetSourceCover` refused table, `TestWriteAfterFailedThumbnail`, `TestSources` pdf pin, `TestNormalizeCover…` no-thumbnail case (red first: undefined `ErrCoverNotImage`) |

Gate PASS at `33a60cf88`.

## Cost
Plan: 4,499 words (check-plan-docs info line).

| Round | Agent | Model | Tokens |
| --- | --- | --- | --- |
| 0 | implementer | default | 214k |
| 1 | CON | opus | 85k |
| 1 | MNT | opus | 95k |
| 1 | SEC+PRF | opus | 73k |
| 1 | implementer (fix) | default | 88k |
| 2 | implementer (F-5) | default | 95k |
| 2 | CON | opus | 49k |
| 2 | MNT | opus | 51k |
| 2 | implementer (F-6) | default | 68k |
| U1 | orchestrator (quick fix) | — | — |
| | **Total** | | **≈921k** |
