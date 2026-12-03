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

## Round 1 — maintainability

Verdict: Fits with changes (plan); Fits (brief).

| ID | Severity | Finding | Answer |
| --- | --- | --- | --- |
| M-1 | blocker | The Sign out confirm is a `pvSheet` off the window's list, against the Batch 1 rule that every sheet answers a leave | **Fixed** — D-9: `environment(_ coordinators:)` sets the list at the window's root and `WorkspaceView`'s line goes. The reviewer's shape alone would also put the window's own "Discard changes?" on the list (today it sits outside `WorkspaceView`'s line, so its sheet has no list), so D-9 keeps that one sheet off with a nil list around `workspaceLeaveConfirm`. AC-2.5, Reach and Edges now follow the rule. **To user:** AC-2.5, Sign out pressed with its own confirm up closes the clean confirm and shows it again; recommendation: accept, no special case |
| M-2 | major | `closeProject()` hand-writes the "I have a file" path | **Fixed** — D-4 and the model sketch end with `selectedProject = …; phase = .chooseFile; await selectMode(.open)` |
| M-3 | major | Lists of leaves in a skill and code comments go stale | **Fixed** — STEP-1 rewrites the comments the rename carries; STEP-5 names `add-workspace-location`, `WorkspaceLeaveCheck`, `PVSheet.swift`, `PVUnsavedWork.swift`, `WorkspaceView`; the DoD sweep greps the leave lists |
| M-4 | minor | `signOut()` stays public beside `confirmSignOut()` | **Fixed** — D-6: `signOut()` is private; STEP-2 moves its two tests to `askSignOut()` + `confirmSignOut()` |
| M-5 | minor | Per-command fields on one coordinator | **Fixed** — D-1: `SignOutCoordinator` becomes `LeaveCommand`; a `LeaveCommands` holder keeps two; T-1 runs over key paths |
| M-6 | minor | D-7 copies `.disabled` beside the "never `.disabled`" note | **Fixed** — D-7 states the policy: a runtime-flipping command reads an `@Observable` and is disabled, as Sign Out; the note stays with Back and Forward. The stop condition on placement stays; manual check 2 covers the greyed item |
| M-7 | minor | D-1, D-2, D-5 repeat § 6 | **Fixed** — the Decisions keep the why; § 6 keeps the shape |

Plan length: 3,958 → 4,295 words (+8.5%).

## Round 2 — executability

Verdict: Not ready (X-7, X-8), both fixed below.

| ID | Severity | Finding | Answer |
| --- | --- | --- | --- |
| X-7 | blocker | STEP-2 makes `signOut()` private while the footer still calls it | **Fixed** — STEP-2 keeps it internal; STEP-3 makes it private after the footer moves |
| X-8 | blocker | "Nil list around `workspaceLeaveConfirm`" has no placement | **Fixed** — D-9 names `.background { Color.clear.workspaceLeaveConfirm(…).environment(\.pvUnsavedWork, nil) }`; manual check 2 covers the question staying put |
| X-9 | major | The Docs row is partly untrue; doc edits underspecified | **Fixed** — the Docs row says what each doc lacks; STEP-5 names the § 8 paragraph and `unsaved-work.md` lines 33 and 65 |
| X-10 | minor | `removeActiveProject`'s `_` label and the hook's payload | **Fixed** — STEP-2: label `identityDir`, payload `identityDir` |
| X-11 | minor | Menu calls, `askSignOut()` phases, T-1 setup, T-2 compare | **Fixed** — § 6 menu row, D-6, T-1, T-2 |

## Round 2 — maintainability

Verdict: Fits with changes (M-8). The round-1 answers M-1 to M-7 checked against the code and hold.

| ID | Severity | Finding | Answer |
| --- | --- | --- | --- |
| M-8 | blocker | D-9's nil list around the question cannot be built once `WorkspaceView`'s line goes; a nil outside it drops every page entry | **Fixed** — D-9 now declares, on `OnboardingView`'s `Group`: the Sign out confirm, the list, then `workspaceLeaveConfirm` (moved from `WorkspaceView`). No nil override, no kit flag. This also replaces round 2's X-8 answer (the `.background` host). T-6 *(new, hosted)* holds the wiring |

## Verdict

Ready once the board is agreed: no blocker open after two rounds. **To user:** AC-2.5 (Sign out pressed with its own confirm up closes it and shows it again; recommendation: accept). Status stays `Blocked — on board S18-D4`. Plan length: 3,958 → 4,456 words (within the 4,500 budget).
