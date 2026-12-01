# Review — S18-01 One list of unsaved work behind navigation

**Verdict:** Ready. Every round-1 finding is Fixed; no blocker is open and nothing is with the user.
**Rounds:** 1. Round 2 was not run: the two blockers were missing test assignments (X-1, X-2), fixed by naming the tests, not by a reshape. **Reviewers:** maintainability (opus), executability (sonnet), fresh context.
**Cost:** 4,953 words at round 1, 5,407 at the verdict (+9%). The new text is the walk sketch (X-5), the init signatures (X-6) and the test rows the dry run found unassigned.

## To user

None.

## Writer's own calls

Decisions no source dictated, so the user can veto them.

- **Copy.** The check's confirm reuses the kit's "Discard changes?" title and its Discard / Keep editing buttons. The message is new: "This discards 3 Promote decisions and the changes to this Source type." Promote loses its own sentence about re-proposing, as the map's "shared wording" asks.
- **Saving beats dirty.** An entry is `.saving` while its save runs, even if it also differs, so a save in flight lets a leave through until S18-04.
- **Promote with no decided row left** is not dirty, even with `manual` set.
- **The Scene holds the check**, which owns the list. `WorkspaceView` gets the check through its init and resets it on disappear.
- **Temp folders.** A shared `.tempFolders` trait and attached-navigation helper. The three suites this PR touches use them, and the rest move when next touched.

## Round 1

### Maintainability

| ID | Severity | Finding | Answer |
| --- | --- | --- | --- |
| M-1 | major | The Source type page reads the check's held leave, and `show` doubles as a toast | Fixed — D-11: the toast is the leave's Keep editing half through `go(to:onKeepEditing:)`; `heldCopyLabel` and the page's `keepEditing()` go; `show` does nothing |
| M-2 | major | The Scene-held check outlives the workspace that filled it | Fixed — D-5: `WorkspaceView.onDisappear` calls `leaveCheck.reset()`; Reach row; T-4 |
| M-3 | major | A second "Discard changes?" copy set beside the kit's | Fixed — D-12: kit preset `PVConfirmCopy.discardChanges(naming:)`, one new message key; Strings |
| M-4 | major | A third hand-built attached navigation; T-9 went back to `defer` | Fixed — D-13: `TempFolders.attachedNavigation(uuid:)`; three suites use the trait; T-10 in `TempFoldersTests.swift` |
| M-5 | major | `PromoteModel.hasUnsavedWork` is dead | Fixed — Deletes; D-10 builds on `isSaving` |
| M-6 | minor | `keepEditing()` drops the new half silently | Fixed — D-4: both answers drop the half, and the doc says a gate given a half is answered through `keepEditingStep()`; T-1 |
| M-7 | minor | `held` repeats the gate | Fixed — `isHolding` for callers and tests; `held` is `private(set)`, read only by the bridge |
| M-8 | minor | Written once | Fixed — D-5 points at Codebase fit; D-12 points at Strings; the steps cite Decisions |

Verdict: Fits with changes.

### Executability

| ID | Severity | Finding | Answer |
| --- | --- | --- | --- |
| X-1 | blocker | `PromoteFlowTests.leaveAsksOnlyAfterAManualChange` calls the deleted `requestLeave` | Fixed — T-8 rewrites it as `manualOnlyAfterAChange`; Current state row |
| X-2 | blocker | Other `SourceTypePageModelTests` read `pendingLeave` | Fixed — T-9 names `aSaveInFlightIsNotHeld` and `deletingLeavesAndDropsTheRow` |
| X-3 | major | The STEP rg check cannot pass as written | Fixed — STEP-3's pattern matches qualified old names, with hits allowed only in composer files; D-9 keeps the install's parameter names |
| X-4 | major | Three steps with no check until the fourth | Fixed — STEPs 3–6 merged into STEP-3 with ordered parts and one build check |
| X-5 | major | The check's walk left to the implementer | Fixed — walk sketch in §6 macOS; D-2 (saving beats dirty); `Ask: Identifiable, Equatable` |
| X-6 | major | Init signatures not given | Fixed — Codebase fit gives `WorkspaceNavigation`, `WorkspaceView` and `WorkspaceLeaveCheck` inits; §6 names the previews |
| X-7 | minor | T-11 cannot build a `Test` | Fixed — the trait calls `TempFolders.withRoot(_:)`, which T-10 tests; root name and timing in D-13; STEP-4's check counts before and after |
| X-8 | minor | Smaller choices | Fixed — the bridge uses the environment route (D-3); a Promote label of 0 cannot occur (D-10); `hasUnsavedWork` deleted; the L10n signatures are in Codebase fit. The doc sentences stay the implementer's to write from STEP-5's notes |

Verdict: Not ready → Ready after fixes.
