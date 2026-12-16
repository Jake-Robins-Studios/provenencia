# Ship log — S20-29 The Artifact sheet adds a file to an Artifact that has none

**Plan:** [`S20-29-artifact-sheet-adds-file.md`](S20-29-artifact-sheet-adds-file.md) · **Branch:** `s20-29-artifact-sheet-adds-file` · **PR:** #1285
**State:** ready

## Round 0 — implement
Head `bdc806f43`. lint PASS. Report: `save()` guards `editGraphIDs` with `!graphsLocked` (the plan's `linksChanged` rule alone sent links on an add retry once the locked boxes changed, failing the existing `addArtifactRetryIgnoresGraphChoice`); recorded in the Landed note. Version 0.86.1 → 0.86.2. S20-D1 moved to `design/archive/`.

## Round 1 — review
Gate (beside review): PASS (no perf). Reviewers: CON, MNT, UX, SEC+PRF (route-reviewers; none added).

| ID | Lens | Severity | Title | Decision | Evidence / reason |
| --- | --- | --- | --- | --- | --- |
| CON-1 | CON | minor | No test holds D-2's one effects apply per Save (edit with file, add retry) | Fix now → F-2 | verified: no `onSaved` or read count in the S20-29 block; § 11 stop condition names such a test |
| UX-1 | UX | minor | `artifacts.file_already_attached` in edit shows "try the file again" for a Save that cannot succeed | To user | AC-1.5 and T-5 bind this exact Callout; reached only by a second writer |
| MNT-1 | MNT | minor | `isDirty` spells out `graphsLocked` by hand | Fix now → F-1 | verified: `ArtifactSheetModel.swift:238` vs `:169` |
| MNT-2 | MNT | minor | New `refusal` test constant beside six inline copies | Fix now → F-3 (same-pass cleanup) | verified: `rg '"ingest.invalid"'` in `SourcePageModelTests.swift` |
| CON-2 | CON | nit | `anEditAddsAFileWithTheLabelInOneSave` counts updates, not the one ingest AC-1.1 names | Fix now → F-2 (test this PR adds) | AC-1.1 |
| CON-3 | CON | nit | Archived S20-D1's Review link text reads `../prs/…`, target `../../prs/…` | Fix now → F-4 (stale text in a file this PR moves) | `design/archive/S20-D1-artifact-sheet-file.md:8` |
| UX-2 | UX | nit | `artifactFileNotAttachedTitle` comment says "when the artifact was made"; it now titles the edit Callout too | Fix now → F-4 (stale comment in a file this PR changes) | `L10n.swift:8179-8183` |

SEC+PRF: no findings.

Nits (logged): `MNT-3 · ArtifactSheetModel.swift:384 · add toast body picks with art.fileID.isEmpty; attached == nil says the same` · `MNT-4 · ArtifactSheetModel.swift:359 · throw CatalogSavedWithoutRow() builds a new value instead of rethrowing the caught one`

UX-1 to user (2026-12-16): the user chose "treat as refused" → F-5. This supersedes AC-1.5's Callout and T-5's assertion; the Landed note records it as the user's call.

### Fix plan 1
Round 2: no Fix-now blocker or major, so no reviewer goes back; the orchestrator reads the fix commits.

**F-1 — `isDirty` reads `graphsLocked`** (from MNT-1)
Files: `macos/App/Features/Sources/ArtifactSheetModel.swift`.
Do: `isDirty` becomes `textChanged || (!graphsLocked && linksChanged) || board.hasUnsavedChanges || file.filePath != nil`.
Check: existing dirty tests pass; scripts/lint.sh PASS.

**F-2 — Tests for one effects apply per Save** (from CON-1, CON-2)
Files: `macos/ProvenenciaTests/SourcePageModelTests.swift`. Skill: `add-swift-test`.
Do: add `anEditWithAFileAppliesItsEffectsOnce` (P3; `store.nextWriteEffects` non-empty; label changed; good file; save → exactly one `onSaved` carrying non-empty effects, or `getSourceWorkspaceCalls == before + 1` around `settleWrites`; prefer a recording `onSaved`, which shows a double apply whether or not reads merge in flight) and `anAddRetryWithAChangedLabelAppliesItsEffectsOnce` (add, refusal, change label, good file, save → one apply). Put both beside T-3 and T-10. In `anEditAddsAFileWithTheLabelInOneSave`, also assert exactly one ingest call (AC-1.1).
Check: both new tests pass; scripts/lint.sh PASS.

**F-3 — One `refusal` fixture** (from MNT-2, same-pass cleanup)
Files: `macos/ProvenenciaTests/SourcePageModelTests.swift`.
Do: lift `refusal` out of the S20-29 MARK to a file-level fixture and move every inline `CoreInvokeError.coded(status: 1, code: "ingest.invalid", kind: .user, params: [])` onto it.
Check: `rg -n '"ingest.invalid"' macos/ProvenenciaTests/SourcePageModelTests.swift` prints only the fixture's line; tests pass.

**F-4 — Stale text** (from CON-3, UX-2)
Files: `docs/deployment-plan/spike-20/design/archive/S20-D1-artifact-sheet-file.md`, `macos/App/Platform/L10n.swift`, `macos/App/Resources/Localizable.xcstrings`.
Do: the archived brief's Review link text matches its `../../prs/…` target. `artifactFileNotAttachedTitle`'s comment (L10n and its xcstrings comment) says it titles both the add Callout (the Artifact was written) and the edit Callout (the Artifact was saved).
Check: scripts/lint.sh PASS.

**F-5 — "Already has a file" is treated as a refusal** (from UX-1, user's call)
Files: `macos/App/Features/Sources/ArtifactSheetModel.swift`, `macos/App/Features/Sources/IngestFileChoice.swift`, `macos/App/Platform/ConclusionVocabulary.swift` (`EngineErrorCode`), `macos/ProvenenciaTests/SourcePageModelTests.swift`.
Failing test first: change T-5 `anEditFileThatDidNotAttachKeepsThePath` to the new behavior (rename it, e.g. `anEditFileOnAnArtifactThatGotOneIsRefused`): label changed; ingest fails with `artifacts.file_already_attached` → save false; label saved (one update); `file.filePath == nil`; reject title `artifactFileNotAttachedTitle`, message the engine's message alone (no "Choose Save artifact to try the file again."); `file.isRefused`; `!canSave`.
Do: add `case artifactsFileAlreadyAttached` ↔ `"artifacts.file_already_attached"` to `EngineErrorCode` (the existing `engineCode` reader on `CoreInvokeError`). In `save()`'s `FileNotAttached` catch, when the underlying error's `engineCode` is that case, clear the path and show the title with the engine's message only, through a new `IngestFileChoice` method beside `failNotAttached` (it sets `filePath = nil` and `reject`), in both modes. Every other non-refusal failure keeps the retry body. Note in the plan's Landed note: AC-1.5 and T-5 changed by the user's call in review (UX-1).
Check: the changed T-5 passes; scripts/lint.sh PASS.

## Round 1 — fix
Head `4d7b7afb3`. lint PASS. F-1 to F-5 done (commits `720c99337`, `c16205c34`, `4d7b7afb3`). Deviation: `aFileFailureAfterTheCreateSaysTheArtifactWasAdded` used `artifacts.file_already_attached` as its generic non-refusal failure; F-5 made that code a refusal, so it now injects `ingest.store_failed` (`.internal`), assertions unchanged. F-2's tests passed before the fix; a follow-up run proved both go red under the double apply (`onSaved(..., effects)` at `ArtifactSheetModel.swift:368`) and green after revert. The orchestrator added a stale-comment fix in the same round: `EngineErrorCode`'s doc names the new code (`4d7b7afb3`).

Orchestrator read of the fix commits: MNT-1, MNT-2, CON-1, CON-2, CON-3, UX-1, UX-2 Resolved.

## Round 2 — review
None: round 1 had no Fix-now blocker or major.

## Result
Merged `origin/main` (docs only) → `57be66e2f`. Full gate: FAIL go-test → GATE-1.

| ID | Lens | Severity | Title | Decision | Evidence / reason |
| --- | --- | --- | --- | --- | --- |
| GATE-1 | gate | blocker | `TestSwiftVocabularyMatchesGo/engine_error_codes` fails: Swift `EngineErrorCode` has `artifacts.file_already_attached` (F-5), Go's want list does not | Fix now → F-6 | gate output |

### Fix plan 2 (gate)
**F-6 — Go's engine-error-code list names the new code** (from GATE-1)
Files: `api/ffi/swift_vocabulary_test.go`.
Failing test first: `go test ./api/ffi -run 'TestSwiftVocabularyMatchesGo/engine_error_codes'` — `swift_vocabulary_test.go:654: Swift EngineErrorCode ["artifacts.file_already_attached" "conclusiondetails.not_found" …], Go ["conclusiondetails.not_found" …]`.
Do: add `apperr.CodeArtifactsFileAlreadyAttached` to the `"engine error codes"` case's `sorted(...)` at line 530.
Check: the test passes; scripts/lint.sh PASS.

F-6 done in `48aca2d8a` (test-only; orchestrator read it: GATE-1 Resolved). Full gate PASS at `48aca2d8a`. Open: none · follow-ups: none · to user: UX-1 (answered: treat as refused).

## Cost
Plan: 4,889 words (check-plan-docs info line).

| Round | Agent | Model | Tokens |
| --- | --- | --- | --- |
| 0 | implementer | sonnet | 188k |
| 1 | CON | opus | 98k |
| 1 | MNT | opus | 79k |
| 1 | UX | opus | 80k |
| 1 | SEC+PRF | opus | 62k |
| 1 | implementer (fix 1) | sonnet | 97k |
| 1 | implementer (F-2 mutation check) | sonnet | 64k |
| 2 | implementer (F-6) | sonnet | 65k |
| | **Total** | | **733k** |
