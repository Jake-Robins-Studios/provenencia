# S18-14 review log

Plan: [`S18-14-close-project-and-sign-out-asks.md`](S18-14-close-project-and-sign-out-asks.md). Brief: [S18-D4](../design/S18-D4-sign-out-and-close-project.md), reviewed with it.

## Round 1 — executability

Verdict: Not ready (X-1: board not drawn).

| ID | Severity | Finding | Answer |
| --- | --- | --- | --- |
| X-1 | blocker | The board is not drawn; the plan is not Planned | **Declined** — that is the plan's status by design (`plan-pr` § 3: `Blocked — on board S18-D4` until the user agrees the board); no plan edit fixes it |
| X-2 | major | No `xcodebuild` in the reviewer's container | **Declined** — the checks are the repo's (`scripts/check-pr.sh`); the implementer runs them on a Mac |
| X-3 | major | `CommandGroup(after: .saveItem)` placement unverified | **Fixed** — D-7 says `.saveItem` is the File group that holds Close and rejects `.newItem`; the stop condition stays as the check |
| X-4 | major | T-2 to T-5 leave the fixture and the call-log API open | **Fixed** — T-2 names the fixture of `loadWithIdentityAndExistingActiveDirShowsHome`; T-2 and T-5 use `store.script.calls(CoreMethod.removeActiveProject)` |
| X-5 | major | Unlisted follow-on edits and small choices | **Fixed** — STEP-1 names the `WindowCoordinators` comments, `environment(_:)` and `canSignOut` in `ProvenenciaApp`; STEP-3 says nothing resets on `OnboardingView`'s disappear and the accessibility prefix and keys are independent; D-6 guards `confirmSignOut()`. **Declined** on `project`: it is computed over `projectRead` (`OnboardingModel.project`), which `resetProjectChoice()` clears and the read sets, so T-2's `project?.folderName` is the closed folder's read. A `refreshDocumentsProjects()` failure toasts and leaves the preselected folder, as in `load()` |
| X-6 | minor | The sweep would leave `docs/deployment-plan/` hits | **Fixed** — the DoD sweep line says `docs/deployment-plan/` keeps its history |
| X-brief | minor | so-3's File items; choose-file Wide; inventory wording | **Fixed** — so-3 lists Close ⌘W then Close Project; § 4.1 says "No Wide frame"; the inventory row says File menu |
