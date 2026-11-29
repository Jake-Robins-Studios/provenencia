# Ship log — S16-76 Drafts carry the marks they read

**Plan:** [`S16-76-drafts-carry-marks.md`](S16-76-drafts-carry-marks.md) · **Branch:** `s16-76-drafts-carry-marks` · **PR:** #1032
**State:** fixing 1

## Round 0 — implement
Head `5b412859d`. Gate PASS (orchestrator run). Report deviations:
- Version: `main` was at 0.54.0, so the bump is 0.54.0 → 0.54.1, not the plan's 0.53.1 → 0.53.2; Landed note records it.
- `MetadataBoardModel` saves an edited row with `entry.mark`, the same row as the planned `host.entries.first{…}?.mark`.
- The Artifact sheet's edit-mode save does not call `markSaved(_:)` (it never called `markSaved()`; the sheet closes). Only `saveCreate` does, when `metadata != nil`.
- §10 manual check not run in the app; no view changed.

## Round 1 — review
Reviewers: CON, MNT, UX, SEC+PRF. Skipped: none.

| ID | Lens | Severity | Title | Decision | Evidence / reason |
| --- | --- | --- | --- | --- | --- |
| CON-1 | CON | major | No test carries a marked value, stored and from a draft, through the draft board read | Fix now → F-1 | verified: the map scope entry's Check line asks for it (`deployment-plan.md:1350`); the plan's Out drops only the GoStore half; reviewer's mutation (drop `Mark: in.Mark` in `draftRows`) passes every test |
| CON-2 | CON | major | No sheet-level test that a sheet shows the engine's rows after Save (D-9, AC-1.3) | Fix now → F-2 | verified: no sheet test reads `host.entries` or a row's mark after a save; `aRetryWithChangesUpdatesOnce` checks only `!isDirty` |
| MNT-2 | MNT | minor | `markSaved(_:)` replaces the board's rows outside `MetadataBoardModel`, skipping `syncDrafts` | Fix now → F-3 | verified: `MetadataDraftHost.swift:29-33` sets `entries`; sheets call it on the host (`ArtifactSheetModel.swift:378` and two more); every other row replacement in `MetadataBoardModel` runs `syncDrafts()` |
| MNT-1 | MNT | minor | `SetSourceDateRequest.mark` proto comment still states the old refusal | Fix now → F-4 | verified: `api/proto/engine.proto:722-723` "Unknown needs no date; supplied needs one", false after D-1 (`sources.go:298` settles); a stale comment this PR makes false |
| UX-1 | UX | minor | A draft row holds Unknown beside typed text until Save | Later PR | invisible until a view draws marks; written into the S15-41 map scope entry, "Also (S16-76 review, UX-1)" (`spike-15/deployment-plan.md`) |
| SEC/PRF | SEC+PRF | — | No findings | — | — |

Nits (logged): `MNT-3 · macos/App/Platform/GoStore.swift:2533,2940,2950 · hasMark ? … : nil checks redundant with init?(wire:)` · `MNT-4 · SourceGraphFormModel.swift:193-226 (and ArtifactSheetModel.saveCreate) · storedRows [] placeholder; call markSaved in each branch` · `UX-2 · GenealogyStore.swift:1564 · CatalogInheritedMetadataValue.displayText doc still reads as the isUnknown prose` · orchestrator: `sourcemetadata.go` `draftRows` doc says "validated by normalizeDraftTx" (now settled), riding on F-1

### Fix plan 1

**F-1 — The draft board read carries a marked value, stored and from a draft** (from CON-1)
Files: `core/database/sourcemetadata/sourcemetadata_test.go`, `core/database/sourcemetadata/sourcemetadata.go` (doc comment only).
Failing test first: in `TestListDraftWorkspaceDraft`, subtest "a draft's marks reach the board": a draft with `volume` marked `{Unknown: true}` and no text and `page_range` "112–118" marked `{Supplied: true}`; the board's `volume` and `page_range` entries carry those marks. Add a sibling subtest "a stored owner's marks reach the board": read with `Owner` set over stored values marked unknown and supplied; the entries carry the marks. Prove each red by deleting `Mark: in.Mark,` in `draftRows` (and the stored path's mark) locally, then restore.
Do: no production change. Fix `draftRows`' doc: "or validated by normalizeDraftTx" → "or settled by normalizeDraftTx".
Check: both subtests pass; red under the mutation; scripts/check-pr.sh PASS.

**F-2 — A sheet shows the rows the engine stored after Save** (from CON-2)
Files: `macos/ProvenenciaTests/SourcePageModelTests.swift`, the Evidence graph sheet's test file (`SourceGraphFormModelTests` or where `SourceGraphFormModel` is tested).
Failing test first: `aRefusedFileAddShowsTheRowsTheEngineStored` — Artifact add sheet; the draft board's `provider` row is marked `.unknown`; the researcher edits it to "FamilySearch"; the store's `metadataWriteResults` for the new Artifact holds "FamilySearch" unmarked; the file ingest is refused so the sheet stays open; after `save()` returns false the sheet's `provider` row reads "FamilySearch" with `mark == nil` and `!isDirty`. Prove it red by making `saveCreate` call `markSaved(host.entries)`, then restore. Add the matching test for the Evidence graph sheet with a scripted marked row (a sheet that stays open or, if it closes, read the host after save).
Do: tests only, reusing the existing fixtures (`makeSuggestingCensus`, `catalogMetadataEntry(…mark:)`, `newArtifactRows`, `openAddSheet`).
Check: both pass; red under the mutation; scripts/check-pr.sh PASS.

**F-3 — Every row replacement goes through the board** (from MNT-2)
Files: `macos/App/Features/MetadataBoard/MetadataBoardModel.swift`, `macos/App/Features/Sources/ArtifactSheetModel.swift`, `macos/App/Features/Sources/SourceGraphFormModel.swift`, `macos/App/Features/CitationComposer/CitationMetadataSheetModel.swift`.
Failing test first: in `MetadataBoardModelTests`, a draft host board: begin an edit on a row, cancel, then `board.markSaved(rows)` with rows whose text for that field differs; `board.drafts[fieldID]` equals the new row's text.
Do: add `MetadataBoardModel.markSaved(_ rows:)` that calls the draft host's `markSaved(rows)` then `syncDrafts()` (the board model already knows its host is a `MetadataDraftHost` where the sheets build it, or take the draft host as a parameter; pick the shape that needs no cast — the sheets hold `host` and `board`, so `board.markSaved(rows, on: host)` or a stored draft-host reference are both acceptable; do not add a protocol requirement to `MetadataBoardHost`). The three sheets call the board's method instead of `host.markSaved`. Ride along MNT-4: call it inside each branch that wrote rows, dropping the `storedRows = []` placeholder in `SourceGraphFormModel` and `ArtifactSheetModel.saveCreate`.
Check: `rg -n "host\.markSaved" macos/App` prints only the line inside `MetadataBoardModel`; tests pass; scripts/check-pr.sh PASS.

**F-4 — The Source date mark's proto comment says the store settles it** (from MNT-1)
Files: `api/proto/engine.proto` and its generated Go and Swift files.
Do: replace "Absent is no mark, and clears a stored one. Unknown needs no date; supplied needs one." with "Absent is no mark, and clears a stored one. The store settles it against the date (valuemark.Settle)." Regenerate with the repo's proto script (comment-only; no wire change). This supersedes the plan header's "No proto change, so nothing is regenerated"; note it in the plan's Landed note.
Check: `git diff` of generated files shows comment lines only; scripts/check-pr.sh PASS.

## Cost
Plan: 4,945 words (check-plan-docs info line).

| Round | Agent | Model | Tokens |
| --- | --- | --- | --- |
| 0 | implementer | sonnet | 176k |
| 1 | SEC+PRF | opus | 78k |
| 1 | UX | opus | 64k |
| 1 | MNT | opus | 81k |
| 1 | CON | opus | 117k |
