# Ship log — S16-75 Copy Source edits each metadata value

**Plan:** [`S16-75-copy-source-metadata.md`](S16-75-copy-source-metadata.md) · **Branch:** `s16-75-copy-source-metadata` · **PR:** #1049
**State:** ready

Base: `main` @ `b2aadc7`.

## Round 0 — implement
Head `f4648a00b`. Gate PASS (orchestrator re-ran on the head). Report deviations: version 0.59.0 (main already at 0.58.0); S15-41 had landed, `rowsState` rides its `copySettled`; `rereadRows` returns early when the host has no `annotate`; `set` captures `owedRows` before a refused value and re-runs the owed re-read; new `FakeStore.listMetadataFieldsError` hook for T-10; handler adds `parseDraft(req.GetMetadata())`; Swift behavior in one commit; a T-12 sub-case flaked once on unordered releases and was made deterministic in `f4648a00b`. Not verified by the gate: §10 manual check, the `.disabled` stop condition on the board, the 880 pt left column fit.

## Round 1 — review
Reviewers: CON, MNT, UX, SEC+PRF. Skipped: none. SEC+PRF: no findings.

| ID | Lens | Severity | Title | Decision | Evidence / reason |
| --- | --- | --- | --- | --- | --- |
| CON-1, UX-1 | CON, UX | major | Read again never recovers after the fields list fails | Fix now → F-1 | verified: `.metadataFieldsList` is warmed only in `init` (`SourceCopyModel.swift:96`); `openBoard` calls `readyValue`, which "Does not start a load" (`WorkspaceSession.swift:124`) |
| CON-2, MNT-1 | CON, MNT | major | Board failure carries the mapped save-refusal text; only the view override hides it; T-11 never pins AC-1.5's copy | Fix now → F-2 | verified: `phase = .failed(L10n.Errors.message(for: error))` (`:216`), `rowsState = .failed(failureMessage(for:) ?? "")` (`MetadataDraftHost.swift:241`), dialog `errorMessage: { _ in … }` (`SourceCopyDialog.swift:68`); D-8 and the Strings row both say the model returns `copySourceMetadataLoadErrorMessage` |
| MNT-2 | MNT | minor | `draftHost` stored beside `phase`, not inside `.ready` | Fix now → F-3 | code this PR adds; D-8 rejects loose flags; `openBoard` resets `phase` but not `draftHost` |
| CON-3 | CON | minor | T-12 does not check AC-2.5's "nothing changed" | Fix now → F-4 | `model2` block has no `hasUnsavedChanges` assertion |
| CON-4 | CON | nit | `.metadataFieldsList` comment misses the Copy sheet | Fix now → F-4 | small, agreed: one stale comment line in a reader list this PR extends |

Nits (logged): `MNT-3 · DraftMetadataBoardField.swift:7-11 · fold five defaulted load params into one optional config` · `UX-2 · SourceCopyModel.swift:236 · "finish the open field" stop shows under the save-failure title/prefix; the Artifact sheet passes it unwrapped` · `UX-3 · SourceCopyModel.swift:189 · type-change re-read dims with no VoiceOver cue (board agreed no progress control)`

### Fix plan 1

**F-1 — Warm the fields list on every board opening** (from CON-1, UX-1)
Files: `macos/App/Features/Sources/SourceCopyModel.swift`, `macos/ProvenenciaTests/SourceCopyModelTests.swift`.
Failing test first: `SourceCopyModelTests/readAgainAfterFieldsListFailure` — set `listMetadataFieldsError`, open, await `boardTask` → `.failed`; clear the error, `readBoardAgain()`, await → `boardLoadState == .ready` (CON-1's test). Or extend T-10 (`opensTheOriginalsBoard`) with the same step.
Do: move `let _: QueryHandle<[CatalogMetadataField]> = session.query(fieldsKey)` from `init` into `openBoard()`, before the task's `readyValue` await. `ensureQuery` returns at once when the key is loaded.
Check: the test passes; scripts/check-pr.sh PASS.

**F-2 — The model owns the board's failure copy** (from CON-2, MNT-1)
Files: `SourceCopyModel.swift`, `MetadataDraftHost.swift`, `SourceCopyDialog.swift`, `SourceCopyModelTests.swift`, any test matching on `RowsState.failed(…)` / `BoardPhase.failed(…)`.
Failing test first: in T-11 `boardLoadingAndFailureBlockCopy`, after the failed opening read and after the failed type-change read: `#expect(model.boardLoadState == .failed(L10n.string(L10n.Sources.copySourceMetadataLoadErrorMessage)))`.
Do: as D-8 says. `BoardPhase.failed` and `MetadataDraftHost.RowsState.failed` lose their `String` payload (first `rg "rowsState|RowsState|\.failed\(" macos` to confirm nothing else reads it; if another caller shows the payload, keep `RowsState`'s and say so in the report). `boardLoadState` returns `.failed(L10n.string(L10n.Sources.copySourceMetadataLoadErrorMessage))` for both failed branches. Remove the `failureMessage(for:)` call in `currentReply` and the `L10n.Errors.message(for:)` in `openBoard`'s catch. The dialog drops its `errorMessage:` override and uses `DraftMetadataBoardField`'s default `{ $0 }`.
Check: the assertions pass; `rg "Errors.message\(for" macos/App/Features/Sources/SourceCopyModel.swift` prints nothing; scripts/check-pr.sh PASS.

**F-3 — The draft host lives in `.ready`** (from MNT-2)
Files: `SourceCopyModel.swift` (and tests that match on `.ready(…)`).
Do: `case ready(MetadataBoardModel, MetadataDraftHost)`; delete the `draftHost` stored property; `board`, `boardLoadState`, `isReadingBoard`, `readBoardAgain`, `typeChanged` and `copy()` read the host by matching `phase`.
Check: `rg "draftHost" macos/App/Features/Sources/SourceCopyModel.swift` shows no stored property; scripts/check-pr.sh PASS.

**F-4 — Test and comment riders** (from CON-3, CON-4)
Files: `SourceCopyModelTests.swift`, `macos/App/Features/Workspace/Session/CatalogQueryRegistry.swift`.
Do: in T-12 `typeChangeReadsTheBoardAgain`'s `model2` block add `#expect(model2.board?.hasUnsavedChanges == false)` and assert a copy sends `metadata == nil`. Add the Copy Source sheet to the `.metadataFieldsList` readers comment (`CatalogQueryRegistry.swift:196-202`).
Check: tests pass; scripts/check-pr.sh PASS.

## Round 1 — fix
Head `a53a9dddd`. Gate PASS (orchestrator re-ran). F-1 `d3f8ef703`, F-2 `3fd29bc05`, F-3 and F-4 `a53a9dddd`. F-1 and F-2 tests ran red first. Deviations: `draftHost` is a private computed accessor over `phase`; `RowsState.failed` and `BoardPhase.failed` both lost their payload (no other reader); new private `loadFailureMessage`; `copy()` keeps `L10n.Errors.message(for:)` for the copy failure (not the board).
MNT-1 and MNT-2 read by the orchestrator: **Resolved** (`.ready(MetadataBoardModel, MetadataDraftHost)`, no stored host; one fixed message for both failed branches). CON-4: **Resolved**.

## Round 2 — review
Reviewers: CON, UX (each had a Fix-now major). Scope: `f4648a00b...a53a9dddd`.

CON: CON-1 and CON-2 **Resolved**; no new findings. UX: UX-1 **Resolved**; no new findings. CON-3 read by the orchestrator: **Resolved** (`model2` asserts `hasUnsavedChanges == false` and a copy sends `metadata == nil`).

## Result
Gate PASS at `a53a9dddd` (`origin/main` unmoved at `b2aadc7`) · CI see PR · open: none · follow-ups: none · to user: —

## User round 1 — quick fix
Batch: USR-1 (user, 2026-11-30). Path chosen by the user: quick fix ("Can you quickly adjust…").

| ID | Note | Decision |
| --- | --- | --- |
| USR-1 | A form dialog's scrolling body should grow with its content up to the parent window's height less a margin top and bottom, not a fixed 560 pt | Fixed in `2c0014bca`: `PVFormDialogBodyCap` (40 pt margin each side, title and footer subtracted, 200 pt floor, 560 pt before the parent is known) and `pvSheetParentHeight` (reads `sheetParent.contentLayoutRect`, follows its resizes). Applies to every `scrollsBody` dialog: Copy Source, Artifact, Source graph |

Gate PASS at `2c0014bca`. Not verified in the running app.

## Cost
Plan: 7,000 words (check-plan-docs info line).

| Round | Agent | Model | Tokens |
| --- | --- | --- | --- |
| 0 | implementer | sonnet | 298k |
| 1 | CON | opus | 142k |
| 1 | MNT | opus | 100k |
| 1 | UX | opus | 74k |
| 1 | SEC+PRF | opus | 53k |
| 1 | implementer (fix) | sonnet | 93k |
| 2 | CON | opus | 31k |
| 2 | UX | opus | 30k |
| U1 | orchestrator (quick fix) | — | — |
| | **Total** | | **821k** |
