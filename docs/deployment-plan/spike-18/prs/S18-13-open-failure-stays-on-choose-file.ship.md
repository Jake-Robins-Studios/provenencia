# Ship log — S18-13 A project that fails to open stays on choose-file

**Plan:** [`S18-13-open-failure-stays-on-choose-file.md`](S18-13-open-failure-stays-on-choose-file.md) · **Branch:** `s18-13-open-failure-stays-on-choose-file` · **PR:** #1123
**State:** ready

## Round 0 — implement
Head `d884f70ec`. Gate PASS (orchestrator, against `0e69e755d`). Report deviations: (1) `retryOpen()` calls `loadProjectInfo(path:keepingFailure: true)` rather than wrapping `refreshSelectedProjectInfo()`, so Try again's spinner (`of-2`) shows; recorded in the plan's Landed note. (2) Version 0.66.1, not 0.65.2: `main` was already 0.66.0. (3) STEP-2–4 in one commit. (4) `preselect` runs before the read on relaunch, so a successful relaunch leaves `selectedProject` set, `mode == .open`. (5) An unlocated "async expression not marked with await" note in a `@Test` expansion on a targeted build; the gate's swift-warnings passes.

## Round 1 — review
Reviewers: CON, MNT, UX, SEC+PRF (route-reviewers, all RUN). Diff note: `OnboardingModelTests.swift` is −674/+…, net about −500 lines; asked of CON whether coverage was lost. CON: no test dropped; the shrink is only `ThrowingStore` and `StoreBoom` (19 → 26 `@Test`). SEC+PRF: no findings.

| ID | Lens | Severity | Title | Decision | Evidence / reason |
| --- | --- | --- | --- | --- | --- |
| MNT-1 | MNT | major | `.cursor/rules/catalog-session.mdc:14` still says `catalog.already_open` is only a bypass bug | Fix now → F-1 | verified: line 14 reads "= bypass bug"; the PR rewrote the skill and `application-stack.md` to two meanings |
| UX-1 | UX | minor | Continue is on while a picked folder is still being read | Fix now → F-2 | verified: `canContinue` (`OnboardingModel.swift:109`) checks `openFailure == nil`, which is true during `.unread`; AC-1.1/1.3/2.1 still hold with `project != nil` |
| UX-2 | UX | minor | Create new → I have a file drops a failed out-of-Documents folder from the Select while the callout names it | Fix now → F-3 | verified: `selectMode(.open)` calls `refreshDocumentsProjects()` and never re-adds `selectedProject`; `load()` already calls `preselect` after its refresh. Covers CON-3's first Reach edge |
| MNT-2 | MNT | minor | `readCall.cancel(); projectRead = .unread` written three times | Fix now → F-4 | verified: lines 191, 237, 254 |
| MNT-3 | MNT | minor | `loadProjectInfo` returns shared state, not its own read's result | Fix now → F-5 | verified: `return project != nil` after `readCall.run`, which skips `apply` when superseded |
| CON-1 | CON | minor | Archived S18-D1 brief links S18-D3 at `archive/archive/…` | Fix now → F-6 | verified: line 10 `[S18-D3](archive/S18-D3-source-page-read-failure.md)` from inside `archive/` |
| CON-2 | CON | minor | T-2 checks the reason against raw English | Fix now → F-7 | test-only, the AC's sentence is the copy the lookup returns |
| UX-3 | UX | minor | A successful Try again removes the focused button and announces nothing | Follow-up | kit-level gap in `PVRetryCallout` shared with the workspace callouts; ask the user where it goes |

Nits (logged): `MNT-4 · core/database/sqlite_cgo_test.go:68 · add isNotADatabase to the predicate table` · `MNT-5 · OnboardingModel.swift:385 · keepingFailure Bool flag; enum if a second mode appears` · `UX-4 · L10n error.catalog.already_open · in-process bypass bug now reads as user error (matches D-7)` · `CON-3 · OnboardingModelTests · no test for relaunch failure outside Documents, or removeActiveProject throwing on the failure path`

### Fix plan 1
**F-1 — The catalog-session rule names both meanings of `catalog.already_open`** (from MNT-1)
Files: `.cursor/rules/catalog-session.mdc`.
Do: reword line 14 to match `.agents/skills/use-catalog-session/SKILL.md:79`: another process holds the project (shown to the researcher), or in process a session bypass (a bug); overlapping calls queue on `Do`.
Check: `rg -n "already_open" .cursor .agents docs/*.md` shows no line that says it only means a bug; scripts/check-pr.sh PASS.

**F-2 — Continue needs a read project in open mode** (from UX-1)
Files: `macos/App/Features/Onboarding/OnboardingModel.swift`, `macos/ProvenenciaTests/OnboardingModelTests.swift`. Skill: `add-swift-test`.
Failing test first: `chooseWhileReadPendingCannotContinue` — hold `projectInfo` with the fake's hook (S18-39), `choose(url)`, expect `canContinue == false` while held, `true` after release.
Do: `.chooseFile` case returns `mode == .create || (selectedProject != nil && project != nil)`.
Check: the test passes; AC-1.1, AC-1.3, AC-2.1 tests still pass.

**F-3 — Back to open mode keeps the selected folder in the Select** (from UX-2, CON-3 first edge)
Files: `OnboardingModel.swift`, `OnboardingModelTests.swift`.
Failing test first: `relaunchFailureOutsideDocumentsSurvivesModeSwitch` — active project outside Documents, `projectInfo` fails, `load()`; `selectMode(.create)`, `selectMode(.open)`; expect `availableProjects` contains `selectedProject` and `openFailure?.folderName` is that folder.
Do: in `selectMode(.open)`, after `refreshDocumentsProjects()`, call `preselect(selectedProject)` when it is non-nil, as `load()` does.
Check: the test passes.

**F-4 — One `clearRead()`** (from MNT-2)
Files: `OnboardingModel.swift`.
Do: add `private func clearRead()` doing `readCall.cancel(); projectRead = .unread`; call it from `selectMode` (create branch), the nil guard in `refreshSelectedProjectInfo`, and `resetProjectChoice`.
Check: `rg -n "readCall.cancel" macos/App/Features/Onboarding/OnboardingModel.swift` prints only the line inside `clearRead()`.

**F-5 — `loadProjectInfo` returns its own result** (from MNT-3)
Files: `OnboardingModel.swift`.
Do: `var succeeded = false`; set it in the `.success` case of `apply`; `return succeeded`. Fix the doc comment to say a superseded read returns false.
Check: existing load tests pass.

**F-6 — Fix the archived brief's S18-D3 link** (from CON-1)
Files: `docs/deployment-plan/spike-18/design/archive/S18-D1-onboarding-open-failure.md`.
Do: line 10 link → `S18-D3-source-page-read-failure.md`.
Check: the link resolves from the brief's folder.

**F-7 — T-2 expects the L10n lookup** (from CON-2)
Files: `OnboardingModelTests.swift`.
Do: in `loadWhenActiveProjectFailsToOpenStaysOnChooseFile`, `reason: L10n.Errors.catalogUnsupportedVersion(version: "99")` (use the accessor's real name).
Check: the test passes; scripts/check-pr.sh PASS.

## Round 1 — fix
Head `4e5f31cf9`. Gate PASS (orchestrator). F-1 to F-7 done; F-2, F-3 tests ran red first. Deviation: `canContinueCreateOpenAndIdentify` expected Continue on with only `selectedProject` set, which F-2 reverses; now expects it off until `project` is read.
Minors read by the orchestrator: UX-1 **Resolved** (`canContinue` uses `project != nil`), UX-2 **Resolved** (`selectMode(.open)` calls `preselect`), MNT-2 **Resolved** (`clearRead()`), MNT-3 **Resolved** (`succeeded` local), CON-1 **Resolved**, CON-2 **Resolved** (test-only).

## Round 2 — review
Reviewers: MNT (MNT-1 was a Fix-now major). Scope `d884f70ec...4e5f31cf9`.
MNT-1 **Resolved** (`catalog-session.mdc:14` matches the skill and `application-stack.md`). No new findings in the fix commits.

## Result
Gate PASS at `4e5f31cf9` · `main` unchanged since the branch was cut (`0e69e755d`) · open: none · follow-ups: UX-3 (user: fix on this PR, see User round 1) · to user: —

## User round 1 — quick fix
Batch: UX-3 (user, 2026-12-03: "fix it here"). Path chosen by the user: quick fix.

| ID | Note | Decision |
| --- | --- | --- |
| UX-3 | A successful Try again removes the focused button and nothing moves focus | Fixed in `dc505eb5e` for onboarding: `openRecoveryRevision` rises when `retryOpen` opens the project (test red first in `retryOpenAfterTheFixShowsTheProject` / `retryOpenFailingAgainRaisesTheRevision`); `OnboardingChooseFileView` claims focus on Continue on each rise. The other five `PVRetryCallout` callers keep the kit-level gap |

Gate PASS at `dc505eb5e`.

## Cost
Plan: 4,462 words (check-plan-docs info line).

| Round | Agent | Model | Tokens |
| --- | --- | --- | --- |
| 0 | implementer | sonnet | 150k |
| 1 | CON | opus | 81k |
| 1 | MNT | opus | 71k |
| 1 | UX | opus | 66k |
| 1 | SEC+PRF | opus | 64k |
| 1 | implementer (fix) | sonnet | 80k |
| 2 | MNT | opus | 35k |
| U1 | orchestrator (quick fix) | — | — |
| | **Total** | | **546k** |
