# Ship log — S20-10 The Properties and Metadata fields pages keep typed work

**Plan:** [`S20-10-pages-keep-typed-work.md`](S20-10-pages-keep-typed-work.md) · **Branch:** `s20-10-pages-keep-typed-work` · **PR:** #1255
**State:** ready

## Round 0 — implement
Base `f62518d60`. Head `d6a28a00b`. Lint PASS. Report: deviations are the 0.82.1 bump (main at 0.82.0), `.tempFolders` on `OmnibarResultsModelTests` for T-6, and FakeStore `script` wiring for `createProperty` in the metadata commit.

## Round 1 — review
Gate `--no-perf` (beside review): FAIL xcode-test, swift-warnings → GATE-1, GATE-2. Reviewers: CON, MNT, UX, SEC+PRF (route-reviewers.py).

| ID | Lens | Severity | Title | Decision | Evidence / reason |
| --- | --- | --- | --- | --- | --- |
| GATE-1 | gate | blocker | `MetadataModelTests.canSubmitRequiresDirtyOnEditAndNonEmptyLabelOnAdd` fails at `MetadataModelTests.swift:342`: `Expectation failed: !model.canSubmit` | Fix now → F-1 | The test pins the old Add field over a dirty edit, which AC-1.1 now refuses |
| GATE-2 | gate | blocker | Swift warning `MetadataModelTests.swift:668:22: expression of type 'WorkspaceLocation?' is unused` | Fix now → F-2 | gate output |
| MNT-1 | MNT | minor | Shared `ReplyBox` sits beside the private superset `SelfAsker` | Fix now → F-3 | Same-pass cleanup: this PR moved `ReplyBox` into the shared fixtures; `SelfAsker` (`WorkspaceLeaveCheckTests.swift:9`) is the same double with counters |
| CON-1 | CON | nit→minor | `go(to:)` doc and the patterns sentence say false means "a question holds"; it is also false during a silent wait on a running save | Fix now → F-4 | Comment this PR adds is inaccurate (`WorkspaceLeaveCheck.hold` → `beginWait()`) |
| CON-2 | CON | nit | T-6's clean case uses a second navigation; Landed note omits it | Fix now → F-4 | Docs the PR owes |
| UX-1 | UX | minor | A combo add that fails after the researcher left is silent | Follow-up | Pre-existing: before this PR the failure also landed in `formError` on a discarded model; a toast-after-leave rule is not settled anywhere (no precedent in `macos/App`). Home to ask the user |
| UX-2 | UX | minor | While adding, a click on the field the add opened from does nothing | To user | Contradicts the plan's D-5 edge ("stays on the add form"); asked at hand-off, recommendation: cancel a clean add, show a dirty one |
| SEC+PRF | — | — | No findings | — | — |

Nits (logged): `MNT-2 · PropertiesModel.swift:542 · @discardableResult on submitCreate can go` · `MNT-3 · MetadataModel.swift:198 · syncSelection doc should name the D-5 resumeID rule` · `MNT-4 · MetadataModelTests.swift:610 · fieldLocation helper used once; move or inline` · `UX-3 · L10n.swift:8680 · refusal during a save names Revert, which is disabled`

### Fix plan 1

**F-1 — Old canSubmit test expects Add field to replace a dirty edit** (from GATE-1)
Files: `macos/ProvenenciaTests/MetadataModelTests.swift`. Skill: `add-swift-test`.
Failing test first: `MetadataModelTests/canSubmitRequiresDirtyOnEditAndNonEmptyLabelOnAdd` already fails (`:342 !model.canSubmit`).
Do: in that test, call `model.revertEdit()` after `#expect(model.canSubmit)` on the edit and before `model.openAdd()`, so the add opens over a clean edit; the refusal itself stays covered by T-3.
Check: `scripts/test.sh swift -only-testing:ProvenenciaTests/MetadataModelTests` passes.

**F-2 — Unused result warning** (from GATE-2)
Files: `macos/ProvenenciaTests/MetadataModelTests.swift:668`.
Do: `_ = await saving.value`.
Check: no warning for that line in the build output of the F-1 run.

**F-3 — One shared self-asking leave-check double** (from MNT-1)
Files: `macos/ProvenenciaTests/LeaveCheckFixtures.swift`, `WorkspaceLeaveCheckTests.swift`, `WorkspaceNavigationTests.swift`, `OmnibarResultsModelTests.swift`. Skill: `add-swift-test`.
Do: move `SelfAsker` from `WorkspaceLeaveCheckTests.swift` into `LeaveCheckFixtures.swift` (internal, `init(holds: Bool = true)`), give it the `holding` accessor `ReplyBox` callers use (or switch those callers to `.kind`), point the `ReplyBox` callers (`WorkspaceNavigationTests.swift:1230, :1256, :1271`, `OmnibarResultsModelTests.swift:106`) at it, delete `ReplyBox`.
Check: `rg "ReplyBox" macos` prints nothing; `scripts/test.sh swift -only-testing:ProvenenciaTests/WorkspaceLeaveCheckTests -only-testing:ProvenenciaTests/WorkspaceNavigationTests -only-testing:ProvenenciaTests/OmnibarResultsModelTests` passes.

**F-4 — Name the silent wait; note T-6's second navigation** (from CON-1, CON-2)
Files: `macos/App/Features/Workspace/WorkspaceNavigation.swift:180`, `docs/macos-client-patterns.md` (the "`go(to:)` returns false when a question holds the move" sentence), the plan's Landed note.
Do: both texts say `go(to:)` returns false when a question holds the move or the move waits on a running save. The Landed note adds: T-6's case with nothing unsaved uses a second attached navigation.
Check: `scripts/lint.sh` PASS.

## Round 1 — fix
Head `5482b468a`. Lint PASS. F-1 to F-4 done. No round 2: no lens had a Fix-now blocker or major; GATE-1, GATE-2 and MNT-1 are test-only and CON-1/CON-2 are docs, read by the orchestrator: **Resolved**.

## Result
Full gate PASS at `5482b468a` (perf SKIP: no change under api/, core/) · open: UX-2 (to user) · follow-ups: UX-1 (home to ask)

## Cost
Plan: 4,621 words (check-plan-docs info line).

| Round | Agent | Model | Tokens |
| --- | --- | --- | --- |
| 0 | implementer | default | 168k |
| 1 | CON | opus | 101k |
| 1 | MNT | opus | 89k |
| 1 | UX | opus | 82k |
| 1 | SEC+PRF | opus | 36k |
| F1 | implementer | default | 73k |
| | **Total** | | **549k** |
