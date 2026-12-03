# S18-13 — A project that fails to open stays on choose-file

**Status:** Blocked — on board S18-D1
**Spike / slice:** Spike 18 · Batch 4 — Opening and closing a project
**Map row:** [`../deployment-plan.md`](../deployment-plan.md#pr-map)
**Brief:** [S18-D1](../design/S18-D1-onboarding-open-failure.md), board not agreed yet
**Board:** — (not drawn yet). Once agreed, the board's claude.ai link and frame names go here; the implementer opens the link, and § 6 macOS also describes each frame in words (user, 2026-12-03)
**Depends on:** S18-34 (landed [#1087](https://github.com/Jake-Robins-Studios/provenencia/pull/1087)), S18-39 (landed [#1103](https://github.com/Jake-Robins-Studios/provenencia/pull/1103)), S18-D1
**Blocks:** —
**Branch:** `s18-13-open-failure-stays-on-choose-file`
**Version bump:** patch — relaunch no longer mounts a workspace on a project that did not open, a bugfix ([`docs/versioning.md`](../../../versioning.md))
**Skills to load:** [`add-ui-component`](../../../../.agents/skills/add-ui-component/SKILL.md), [`add-localized-string`](../../../../.agents/skills/add-localized-string/SKILL.md), [`add-swift-test`](../../../../.agents/skills/add-swift-test/SKILL.md)
**Rules that bind:** `.cursor/rules/macos-client.mdc`, `.cursor/rules/design-system-layers.mdc`, `.cursor/rules/macos-l10n.mdc`, `.cursor/rules/swift-tests.mdc`, `.cursor/rules/go-tests.mdc`
**Context:** [audit H9](../app-audit.md#h9--relaunch-enters-the-workspace-on-a-project-that-failed-to-open), L36, L38; working rules "(Batch 4) The workspace mounts only on an opened project", "(Batch 11) new fake scripting uses the hook"; the map's scope entry for S18-13
**Planned:** 2026-12-03 against `main` @ `03f483f`
**Review:** [`S18-13-open-failure-stays-on-choose-file.review.md`](S18-13-open-failure-stays-on-choose-file.review.md)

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

On relaunch, a project that fails to open (damaged, newer format, held by another app, not a project) no longer mounts the workspace. The app forgets it as the last project and shows choose-file in "I have a file" mode with that folder selected and an inline, spoken error that names the folder, gives the reason in "project" words, and offers Try again. Picking a folder by hand that fails to open shows the same state instead of a toast over a blank card (user, 2026-12-03). A catalog file that is not SQLite reads as "not a project" rather than "Something went wrong" (user, 2026-12-03).

**Why now.** Audit H9: today the workspace mounts on a failed open, every page fails, and the only exit is Sign out, which forgets the identity.

**What stays.** A missing folder on relaunch keeps its toast. Failures on identify, create and Sign out keep their toasts. A project that opens enters home on relaunch as today. Close project and the Sign out confirm are S18-14.

## 2. User stories

**US-1.** As a researcher whose last project cannot be opened, when I launch the app, I land on choose-file with the folder selected and told why, so that I can fix it or choose another project without signing out.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-1.1 | Identity Jane, active project `Smith Family.provenencia` (catalog file present); `projectInfo` fails with `catalog.unsupported_version` `["99"]`; `load()` | `phase == .chooseFile`, `mode == .open`, `selectedProject` is that folder and is in `availableProjects`, the store's active project is nil, `model.error == nil` (no toast), `openFailure == OpenFailure(folderName: "Smith Family.provenencia", reason: "This project was saved by a newer version of Provenencia (format 99). Update Provenencia to open it.")`, `canContinue == false` |
| AC-1.2 | The same, the view on screen | The danger callout titled “Smith Family.provenencia” could not be opened shows under the picker row with Try again; VoiceOver speaks it (manual check) |
| AC-1.3 | AC-1.1, then the failure is cleared and `retryOpen()` | `openFailure == nil`, `project?.folderName == "Smith Family.provenencia"`, `canContinue == true`, `openFailureRevision` unchanged |
| AC-1.4 | AC-1.1, the failure still scripted, `retryOpen()` | `openFailure` unchanged, `openFailureRevision` is one higher, `isRetryingOpen == false` after |

**US-2.** As a researcher picking a folder by hand, when it cannot be opened, I see the same inline error instead of a toast.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-2.1 | `projectInfo` fails with `catalog.already_open`; `choose(url)` for `Robins Family.provenencia` | `openFailure?.folderName == "Robins Family.provenencia"`, `model.error == nil`, `project == nil`, `canContinue == false` |
| AC-2.2 | AC-2.1, the failure cleared, `choose` another folder | `openFailure == nil`, `project` is the new folder's |
| AC-2.3 | AC-2.1, `selectMode(.create)` | `openFailure == nil`, `canContinue == true` |

**US-3.** As a researcher, when the project file is not a database, the reason says it is not a Provenencia project.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-3.1 | `database.Open` on a folder whose `provenencia.sqlite` holds 120 bytes of text | `errors.Is(err, ErrNotAProject)` |
| AC-3.2 | Any of the open errors of § 6 Strings | Its copy says "project", not "catalog" |

## 3. Scope

| In | Covered by |
| --- | --- |
| Relaunch enters home only when `projectInfo` succeeded; a failure clears the active project and preselects the folder (OF-1) | STEP-3, AC-1.1 |
| One failure state for relaunch and a hand-picked folder; no toast (OF-1, OF-5) | STEP-3, STEP-4, AC-1.1, AC-2.1–2.3 |
| Try again re-reads the selected folder (OF-2, OF-3) | STEP-3, STEP-4, AC-1.3, AC-1.4 |
| Continue off while the failure shows (OF-4) | STEP-3, AC-1.1, AC-2.1 |
| The callout in the project card's place, Regular and Wide (OF-1, OF-W1) | STEP-4, AC-1.2 |
| A catalog that is not SQLite reads as `catalog.not_a_project` | STEP-1, AC-3.1 |
| Open errors' copy says "project" and names the next step (L38) | STEP-4, AC-3.2 |
| `getInstallIdentity` joins the fake's script hook; `ThrowingStore` goes | STEP-2 |

| Out | Home |
| --- | --- |
| Close project, the Sign out confirm | S18-14 |
| The missing-folder toast and the other onboarding toasts (the rest of L36) | not planned (dropped by the user, 2026-12-01) |
| Toast lifetime in the kit | not planned (dropped in the map) |
| Moving the keyboard to Try again at launch | not planned: the brief does not ask for it |
| Mapping `SQLITE_CORRUPT` or other SQLite codes to coded errors | not planned |
| Moving other fake methods to the hook | each when next touched (working rule, Batch 11) |

## 4. Current state

| Area | Where | Today |
| --- | --- | --- |
| Relaunch | `macos/App/Features/Onboarding/OnboardingModel.swift` `load()` | Calls `loadProjectInfo(path:)` then `enterHome` whatever it did: a failed open mounts the workspace |
| Project read | same, `loadProjectInfo(path:)` | On failure makes a placeholder `ProjectInfo` and `present(error)` (a toast) |
| Picker read | same, `refreshSelectedProjectInfo()`, `choose(_:)`, `selectMode(_:)` | Go through `loadProjectInfo`, so a hand-picked broken folder toasts over a placeholder card |
| Continue | same, `canContinue` | `.chooseFile` open mode needs only `selectedProject != nil` |
| Picker view | `macos/App/Features/Onboarding/OnboardingOpenPicker.swift` `OnboardingOpenPicker` | Shows `OnboardingProjectMetaLines` when a project is selected and read; no failure state |
| Toasts | `macos/App/Features/Onboarding/OnboardingView.swift` `OnboardingView` | Turns `model.error` into a toast; unchanged here |
| Engine open | `core/database/catalog.go` `Open`, `checkApplicationID`, `mapLockErr` | A non-SQLite `provenencia.sqlite` fails with SQLite's "file is not a database", uncoded, so the client shows `internal.unknown` (probe at the planning base: `err=file is not a database code=internal.unknown`) |
| SQLite predicates | `core/database/sqlite_cgo.go`, `sqlite_nocgo.go` `IsBusyOrLocked` | No predicate for `sqlite3.ErrNotADB` |
| Error copy | `macos/App/Platform/L10n.swift` `L10n.Errors` `catalogAlreadyOpen`, `catalogNotAProject`, `catalogUnsupportedVersion`, `catalogSchemaMismatch`, `catalogClosed`, `internalMigrations`; `macos/App/Resources/Localizable.xcstrings` | Say "catalog" and name no next step |
| Fake | `macos/App/Platform/FakeStore.swift` `script` (`wired: [getProjectInfo, listMetadataFields]`), `installIdentity` | `installIdentity` is not on the hook |
| Tests | `macos/ProvenenciaTests/OnboardingModelTests.swift` `ThrowingStore`, `StoreBoom`, `loadWhenStoreThrowsShowsErrorAndChooseFile`, `goBackReturnsToChooseFile` | A ~490-line whole-protocol stub serves one test; `StoreBoom` also seeds `goBack`'s error |
| Go tests | `core/database/catalog_test.go` `TestCreateOpen` | Has "open refuses wrong application_id"; no non-SQLite case |
| Doc | `docs/macos-client-patterns.md` § Feature folders, `Features/Onboarding/` row | "relaunch uses active project" |

**Precedent.** S18-08 ([#1096](https://github.com/Jake-Robins-Studios/provenencia/pull/1096), `8a7c4e9`) put a read failure on screen with `PVRetryCallout` and a failure revision; `PromoteView.notices` (`macos/App/Features/Promote/PromoteView.swift`) is the closest shape: a model error string, a model `isLoading`, a revision counter, a per-feature Try again key. Copy that; do not copy its `.onAppear` focus claim (Out). S18-39 (#1103) wired `projectInfo` into `FakeScript`; wire `installIdentity` the same way.

## 5. Decisions

| ID | Decision | Why | Rejected |
| --- | --- | --- | --- |
| D-1 | One failure state, `OnboardingModel.openFailure`, set only by `loadProjectInfo`; relaunch and the picker both reach it | One path (user, 2026-12-03) | A relaunch-only flag |
| D-2 | On a relaunch failure `load()` removes the active project, refreshes the Documents list, preselects the folder, sets `mode = .open`, stays on `.chooseFile` | Working rule "(Batch 4) The workspace mounts only on an opened project" | Keeping the active project until Try again succeeds |
| D-3 | Try again re-reads the selected folder; success shows the card and Continue goes through identify (user preselected, as today) | User, 2026-12-03 | Re-running relaunch into home |
| D-4 | `openFailureRevision` rises only when `retryOpen` fails; a new folder's failure is spoken through its changed title | A duplicate read (`choose` plus the picker's `onChange`) would otherwise speak twice | Bumping on every failure |
| D-5 | `canContinue` in open mode also needs `openFailure == nil` | Brief OF-4 | Continue on, failing on identify with a toast |
| D-6 | `database.Open` maps `sqlite3.ErrNotADB` from `openDB` and `checkApplicationID` to `ErrNotAProject` through `mapOpenErr` | User, 2026-12-03; the slice Check uses a non-SQLite file | A new `catalog.damaged` code |
| D-7 | Existing error keys keep their keys; only English changes (§ 6 Strings) | Codes and keys are stable; every caller gains the copy | New onboarding-only reason keys |
| D-8 | `OpenFailure` stores the folder name and the error's `localizedDescription`; the view composes title and message from L10n | The model holds no view copy beyond the reason, as `PromoteModel.loadError` | Storing the `Error` |
| D-9 | The audit's `loadWhenActiveProjectFailsToOpenStaysOnChooseFile` keeps its name; its `model.error != nil` becomes the inline failure (AC-1.1) | The user chose inline, not a toast | Keeping a toast as well |
| D-10 | `installIdentity` joins the hook; `ThrowingStore` and the test file's `StoreBoom` go | S18-39 Out row names this PR | Keeping the stub |

**Rules this plan bends.** None.

## 6. Design

### Codebase fit

| New *(this PR adds)* | Kind | Closest existing | Why not reuse or extend it |
| --- | --- | --- | --- |
| `OnboardingModel.OpenFailure` *(new)* `struct { folderName: String; reason: String }`, `Equatable` | type | `PromoteModel.loadError: String?` | Needs the folder name too; nested in the model |
| `openFailure: OpenFailure?`, `openFailureRevision: Int`, `isRetryingOpen: Bool` *(new)* | properties | `PromoteModel` `loadError`, `loadAttempt`, `isLoading` | Same shape, this model |
| `retryOpen() async` *(new)* | func | `refreshSelectedProjectInfo()` | Wraps it with the busy flag and revision |
| `preselect(_ url: URL)` *(new, private)* | func | `choose(_:)` | `choose` keeps its body minus the read: it becomes `preselect(url)` then `await refreshSelectedProjectInfo()`; relaunch calls `preselect` alone, its read already done |
| `L10n.Onboarding.openFailureTitle(folderName:)`, `openFailureMessage(reason:)`, `openFailureTryAgain` *(new)* | keys | `L10n.Promote.tryAgain`, `L10n.Workspace.readNoticeStaleMessage` | Per-feature keys, as Promote's |
| `IsNotADatabase(err error) bool` *(new)* | func | `IsBusyOrLocked` | Same file pair, same shape |
| `mapOpenErr(err error) error` *(new)* | func | `mapLockErr` | Adds the NOTADB case, then defers to `mapLockErr`; `mapLockErr` stays for `takeExclusiveLock` |

**Builds on.** `PVRetryCallout`; `FakeScript` (S18-39); the `L10n.Errors.message(code:params:)` registry.
**Deletes.** `ThrowingStore` and `StoreBoom` in `OnboardingModelTests.swift`; the placeholder `ProjectInfo` and the `present(error)` in `loadProjectInfo`.
**Next adds.** S18-14's Close project lands on the same choose-file; a later open failure on identify can set `openFailure` instead of a toast.

### Reach

| New path or state | Destination | Checked: resets on the new id · handles a missing referent · shows the state |
| --- | --- | --- |
| Choose-file mounted with `mode == .open` and `selectedProject` already set | `OnboardingOpenPicker` | Its `onChange(of: selectedProject)` does not fire on mount, so no second read; `preselect` puts the folder in `availableProjects`, so the Select shows it |
| A folder outside Documents failing on relaunch | the same | `preselect` appends it, as `choose` does |
| `removeActiveProject` throws on the failure path | `load()` catch | Toast and `.chooseFile`, as today's catch |

### Scale

None — no write, list or loop changes.

### Edges

- **Assumptions.** `loadProjectInfo` is the only setter of `openFailure`; `load`, `selectMode(.create)` and an empty selection clear it (T-5, T-6).
- **Neighbors.** A missing folder still toasts `missingProject` and sets no `openFailure` (existing tests stay green); an opened project still enters home (`loadWithIdentityAndExistingActiveDirShowsHome`).
- **Removed inputs.** None.
- **Real data.** None — no table-driven rule.
- **Untrusted size.** None — no list read from foreign data.

### Schema

None — no catalog change.

### Go core

| Package | Change |
| --- | --- |
| `core/database` | `func IsNotADatabase(err error) bool` *(new)* in `sqlite_cgo.go` (`se.Code == sqlite3.ErrNotADB`) and `false` in `sqlite_nocgo.go`. `func mapOpenErr(err error) error` *(new)* in `catalog.go`: `ErrNotAProject` when `IsNotADatabase`, else `mapLockErr(err)`. `Open` uses it for `openDB`'s error (in place of `mapLockErr`) and for `checkApplicationID`'s |

Errors: `catalog.not_a_project` → also for a catalog file that is not SQLite.

### FFI

None — no new method; the code already crosses.

### macOS

Board frames, in words (the board link joins the header once agreed):

- `of-1a` Regular 1366 × 900: choose-file as today, "I have a file" selected, the Select showing *Smith Family.provenencia* with Choose… beside it; under that row, in the card's place, one danger callout: title “Smith Family.provenencia” could not be opened, message the reason then "Try again, choose another project, or create a new one.", a small secondary Try again in the callout. Footer: Sign out, Continue off.
- `of-1b` Wide 2560 × 1440: the same column, centered at its measure.
- `of-2` The callout alone, Try again with its spinner.
- `of-3` Each reason of § Strings as the callout alone.

| Building block | Component | Home | Notes |
| --- | --- | --- | --- |
| Retry callout | `PVRetryCallout` | `OnboardingOpenPicker` | `title: L10n.Onboarding.openFailureTitle(folderName:)`, `message: L10n.Onboarding.openFailureMessage(reason:)`, `retry: L10n.Onboarding.openFailureTryAgain`, `isRetrying: model.isRetryingOpen`, `retryIdentifier: "onboarding.open.tryAgain"`, `failureRevision: model.openFailureRevision`, `onRetry: { Task { await model.retryOpen() } }`. Shown when `openFailure != nil`, else the card as today |
| Project card | `OnboardingProjectMetaLines` | unchanged | Not shown with the callout |
| Footer | `OnboardingFooter` | unchanged | Continue follows `canContinue` |

Model sketch:

```swift
struct OpenFailure: Equatable { let folderName: String; let reason: String }
var openFailure: OpenFailure?
var openFailureRevision = 0
var isRetryingOpen = false
func retryOpen() async  // isRetryingOpen around refreshSelectedProjectInfo(); +1 revision if openFailure != nil after
@discardableResult private func loadProjectInfo(path: String) async -> Bool
```

`loadProjectInfo` on success sets `project` and `openFailure = nil`, returns true; on failure sets `project = nil`, `openFailure = OpenFailure(folderName: lastPathComponent, reason: error.localizedDescription)`, returns false. `refreshSelectedProjectInfo` and `selectMode(.create)` set `openFailure = nil` where they set `project = nil`. `load()` clears it with the other resets.

States: Accessibility: the callout speaks on appear and on a new title (S18-34); Try again's hint is the title (`PVRetryCallout`).

### Strings

L10n keys *(new)*:

- `onboarding.open.failureTitle` = "“%@” could not be opened" (folder name)
- `onboarding.open.failureMessage` = "%@ Try again, choose another project, or create a new one." (reason)
- `onboarding.open.tryAgain` = "Try again"

Changed English, keys kept:

| Key | New English |
| --- | --- |
| `error.catalog.already_open` | This project is open in another app or another copy of Provenencia. Close it there. |
| `error.catalog.not_a_project` | This folder does not hold a Provenencia project. |
| `error.catalog.unsupported_version` | This project was saved by a newer version of Provenencia (format %@). Update Provenencia to open it. |
| `error.catalog.schema_mismatch` | This project’s database does not match this version of Provenencia. |
| `error.catalog.closed` | The project is closed. |
| `error.internal.migrations` | Provenencia could not update this project to this version. |

Board copy changes, if any, replace these before STEP-4.

## 7. Steps

**STEP-1 — A non-SQLite catalog is not a project**
Files: `core/database/sqlite_cgo.go`, `sqlite_nocgo.go`, `catalog.go`, `catalog_test.go`.
Do: § 6 Go core; T-1.
Check: `CGO_ENABLED=1 go test -tags fts5 ./core/database/ ./core/onboarding/` passes.

**STEP-2 — The identity read joins the fake's hook**
Files: `macos/App/Platform/FakeStore.swift`, `macos/ProvenenciaTests/OnboardingModelTests.swift`. Skill: `add-swift-test`.
Do: add `CoreMethod.getInstallIdentity` to `script`'s `wired`; `installIdentity(identityDir:)` first calls `try await script.enter(CoreMethod.getInstallIdentity, identityDir)`. Rewrite `loadWhenStoreThrowsShowsErrorAndChooseFile` on `FakeStore` with `script.fail(CoreMethod.getInstallIdentity, with: CoreInvokeError.coded(status: 1, code: "internal.unknown", kind: .internal, params: []))`; `goBackReturnsToChooseFile` seeds `CoreInvokeError.failed(status: 1)`. Delete `ThrowingStore` and `StoreBoom`.
Check: `xcodebuild test -scheme Provenencia -only-testing:ProvenenciaTests/OnboardingModelTests` passes.

**STEP-3 — Relaunch and the picker share the failure state**
Files: `OnboardingModel.swift`, `OnboardingModelTests.swift`. Skill: `add-swift-test`.
Do: § 6 macOS model sketch, D-1–D-5. In `load()`, the active-project branch becomes: read; on success `enterHome` and return; on failure `removeActiveProject`, `await refreshDocumentsProjects()`, `preselect(URL(fileURLWithPath: active))`, fall to `.chooseFile`. T-2–T-7.
Check: the same `xcodebuild test` passes.

**STEP-4 — The callout and the copy**
Files: `OnboardingOpenPicker.swift`, `macos/App/Platform/L10n.swift`, `macos/App/Resources/Localizable.xcstrings`. Skills: `add-ui-component`, `add-localized-string`.
Do: § 6 macOS table and Strings.
Check: `xcodebuild test -scheme Provenencia` passes with no Swift warning; the "Returning" preview with a scripted failure shows the callout.

**STEP-5 — Docs and version**
Files: `docs/macos-client-patterns.md` (Onboarding row: "relaunch enters the workspace only on an opened project; a failure stays on choose-file with the folder selected"), `completed.md`, `deployment-plan.md` (map row), this plan, `design/` (brief → `design/archive/`, `design/README.md`), `VERSION`, `core/version.go`, `MARKETING_VERSION`.
Do: per the Definition of done.
Check: `scripts/check-pr.sh` prints `check-pr: PASS`.

Commits: one per behavior. The subject is one full imperative sentence that says what changed for the researcher, ending in a period, like the rest of `git log` ("Restore list scroll after the sort is applied."). No WIP commits.

## 8. Tests

| ID | Layer | File · test | Case: input → expected | Covers |
| --- | --- | --- | --- | --- |
| T-1 | Go | `core/database/catalog_test.go` `TestCreateOpen` case "open refuses a catalog that is not sqlite" *(new)* | 120 bytes of text as `provenencia.sqlite` → `ErrNotAProject` | AC-3.1, D-6 |
| T-2 | Swift | `OnboardingModelTests` `loadWhenActiveProjectFailsToOpenStaysOnChooseFile` *(new)* | AC-1.1's input → AC-1.1's result; `script.calls(getProjectInfo).count == 1` | AC-1.1, D-2, D-9 |
| T-3 | Swift | `retryOpenAfterTheFixShowsTheProject` *(new)* | AC-1.3 | AC-1.3, D-3 |
| T-4 | Swift | `retryOpenFailingAgainRaisesTheRevision` *(new)* | AC-1.4 | AC-1.4, D-4 |
| T-5 | Swift | `chooseAFolderThatFailsShowsTheFailureNotAToast` *(new)* | AC-2.1, then AC-2.2 | AC-2.1, AC-2.2 |
| T-6 | Swift | `createModeClearsTheOpenFailure` *(new)* | AC-2.3 | AC-2.3, D-5 |
| T-7 | Swift | `loadWhenStoreThrowsShowsErrorAndChooseFile` (rewritten) | scripted `getInstallIdentity` failure → toast error `L10n.Errors.unknown`, `.chooseFile` | D-10 |

Must stay green: everything `scripts/check-pr.sh` runs; most at risk: `OnboardingModelTests`, `FakeScriptTests`, `core/database` and `core/onboarding`.

## 9. Definition of done

```
- [ ] Every AC in §2 is true: test name or manual check line for each
- [ ] Every T-# in §8 exists and passes
- [ ] scripts/check-pr.sh prints check-pr: PASS (gofmt, go vet, go test, Xcode tests with no Swift warning, catalog and plan-doc checks)
- [ ] No Out line was implemented; no code outside §4 / §6 was refactored
- [ ] New user-facing copy is in L10n + Localizable.xcstrings; no stale strings left
- [ ] Sweep: each renamed or deleted name `rg`'d by its old, qualified name across `.agents/`, `.cursor/rules/`, `docs/*.md` and `L10n.swift` with no hit left; `scripts/check-guidance-names.py` passes (check-pr runs it)
- [ ] Every row of **Rules this plan bends** has the user's answer, and its rule is updated
- [ ] UI matches the brief inventory; no new kit primitive unless the brief marks it New
- [ ] Version bump as the header says (VERSION, core/version.go, MARKETING_VERSION together) — or none
- [ ] This plan: Status → Landed in #N (date); a Landed note lists every difference from the plan
- [ ] deployment-plan.md: map row status; completed.md: one short paragraph of what shipped
- [ ] Brief moved to design/archive/ and design/README.md updated (if gated)
- [ ] Domain doc updated if a rule in docs/*.md changed: macos-client-patterns.md Onboarding row
- [ ] PR description: what shipped, AC evidence, deviations, manual check
```

## 10. Manual check

1. (AC-1.2, AC-3.2) Open a project, quit. Replace its `provenencia.sqlite` with a text file. Launch: choose-file, "I have a file", the folder selected, the callout "“….provenencia” could not be opened" with "This folder does not hold a Provenencia project. Try again, choose another project, or create a new one."; Continue off; with VoiceOver on, the callout is spoken. Check Regular and a window over 1600pt wide: the column stays centered.
2. Put the real catalog back, press Try again: the spinner, then the project card; Continue → "Who are you in this file?" with you selected → the workspace.
3. (AC-3.2) Pick the broken folder again from the Select: the callout, no toast. Choose Create new: no callout, Continue on. Search `L10n.swift` for the six keys of § 6 Strings: none says "catalog".

## 11. Risks and stop conditions

| Risk | Mitigation |
| --- | --- |
| NOTADB surfaces at a step other than `openDB` or `checkApplicationID` | T-1 runs the real file through `Open` |
| A second read on preselect speaks twice | D-4; the picker's `onChange` does not fire on mount |

**Stop and report if:**

- T-1 still fails after `mapOpenErr` wraps both steps (the error arises elsewhere in `Open`).
- `OnboardingOpenPicker`'s `onChange(of: selectedProject)` fires on mount and triggers a second `projectInfo` (T-2's call count is 2).
- The board's frames or copy disagree with OF-1 – OF-5 or § Strings here.
- `PVRetryCallout` cannot take a `String` title.

## 12. Open questions

None.

## 13. PR

**Title:** S18-13 — A project that fails to open stays on choose-file
**Body:** objective in one sentence; what shipped against each US; AC evidence; deviations from the plan; manual check; `Plan: docs/deployment-plan/spike-18/prs/S18-13-open-failure-stays-on-choose-file.md`.
