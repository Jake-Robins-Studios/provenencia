# S20-29 — The Artifact sheet adds a file to an Artifact that has none

**Status:** Landed in #1285 (2026-12-16)
**Spike / slice:** Spike 20 · Batch 10 — A file for an Artifact made without one
**Map row:** [`../deployment-plan.md`](../deployment-plan.md#pr-map)
**Brief:** [S20-D1](../design/archive/S20-D1-artifact-sheet-file.md), board agreed 2026-12-12
**Board:** agreed 2026-12-12. The Source Detail board, https://claude.ai/artifact/443NPNYmGErAmxgV1fBsFK (only the user can open it), page "Artifacts", section "Artifact sheet — its file", frames `af-1a`, `af-1b`, `af-2`, `af-3`, `af-4a`, `af-4b`. The board draws what the brief asked: the File field first in the left column; the kept name in a read-only mono Input with the hint under it; `af-3` draws the field empty, refused and not attached, and the lost-reply toast; `af-4a` and `af-4b` the row before and after. Its file caption and its add-mode refusal sentence are board sample text: the app keeps its own strings. § 6 macOS describes each frame in words
**Depends on:** S20-D1 (agreed 2026-12-12). S20-03 and S20-19 (landed)
**Blocks:** —
**Landed:** `main` was 0.86.1, so the bump is 0.86.1 to 0.86.2. One difference from the plan: `save()` sends links only while the boxes are unlocked (`!graphsLocked && linksChanged`), so an add retry sends none and `addArtifactRetryIgnoresGraphChoice` passes unchanged. A second difference, the user's call in review (UX-1): AC-1.5 and T-5 changed so that `artifacts.file_already_attached` is treated as a refusal in both modes: the path is cleared, the Callout shows the engine's message alone under the not-attached title, and Save waits for another file or a cleared one.
**Branch:** `s20-29-artifact-sheet-adds-file`
**Version bump:** patch — the edit sheet gains the field its add mode has; no new screen, RPC or schema ([`docs/versioning.md`](../../../versioning.md))
**Skills to load:** [`add-ui-component`](../../../../.agents/skills/add-ui-component/SKILL.md), [`add-localized-string`](../../../../.agents/skills/add-localized-string/SKILL.md), [`add-swift-test`](../../../../.agents/skills/add-swift-test/SKILL.md)
**Rules that bind:** `.cursor/rules/macos-client.mdc`, `.cursor/rules/macos-l10n.mdc`, `.cursor/rules/design-system-layers.mdc`, `.cursor/rules/swift-tests.mdc`, `.cursor/rules/versioning.mdc`
**Context:** working rule "(Batch 10) An Artifact's file is attached once"; the map's [S20-29 scope entry](../deployment-plan.md#s20-29--the-artifact-sheet-adds-a-file-to-an-artifact-that-has-none); bar 22; [`source-layer-data-model.md` § Immutability and first attach](../../../source-layer-data-model.md#immutability-and-first-attach)
**Planned:** 2026-12-12 against `origin/main` @ `75d7dda`
**Review:** [`S20-29-artifact-sheet-adds-file.review.md`](S20-29-artifact-sheet-adds-file.review.md) — Fits / Ready, 2 rounds; one To user item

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

An Artifact added with no file gets one from its own **Edit ART-…** sheet: the sheet shows the add sheet's **File** field, and one Save writes the label, description, graph links and metadata, then copies the file in. A refused file leaves the other changes saved and says which file was refused. An Artifact that has a file shows its name, read-only. The small **Add file** dialog goes: a fileless row's placeholder preview opens the edit sheet at its File field.

**Why now.** The user reported (2026-12-11) that a file cannot be added to an Artifact from its sheet after it is made; Batch 10 takes it.

**What stays.** The add sheet's look and toasts. The engine: `IngestArtifactFile` already attaches a first file and refuses a second (`ErrFileAlreadyAttached`). The row's look, its Open action and the page's file drop.

## 2. User stories

**US-1.** As a researcher, when I edit an Artifact that has no file, I choose or drop a file in the sheet and Save, so the Artifact gets its file without a second dialog.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-1.1 | Fileless "Page 23"; Edit; drop `scan.png`; label → "Page 23, front"; Save artifact | One `updateArtifact`, then one ingest; the sheet closes; the row shows the file and "Page 23, front"; toast "File attached" / "scan.png was ingested into the project." |
| AC-1.2 | Fileless "Page 23"; Edit; drop `scan.png`; nothing else changed; Save | No `updateArtifact`; one ingest; the row shows the file |
| AC-1.3 | Fileless; Edit; label changed; the engine refuses the file (`ingest.invalid`); Save | The label is saved and on the row; the sheet stays open with the refusal under the file name; Save artifact is off until another file is chosen or the file removed |
| AC-1.4 | After AC-1.3, choose a good file; Save | No second `updateArtifact`; one ingest; the sheet closes; the row shows the file |
| AC-1.5 | Fileless; Edit; label changed; the ingest fails with `artifacts.file_already_attached` | The label is saved; the Callout "The file wasn’t attached" with the engine's message and "Choose Save artifact to try the file again."; the path is kept; Save artifact is on |
| AC-1.6 | Fileless; Edit; label changed and a file chosen; the update's reply is lost (`CatalogSavedWithoutRow`) | The sheet closes as saved; no ingest; a warning toast "The file wasn’t attached" / "Your changes to the artifact were saved without scan.png. Choose Add file on it to add the file." |
| AC-1.7 | Fileless; Edit; only a file chosen | The sheet is dirty: Cancel asks "Discard changes?" |
| AC-1.8 | Fileless; Edit; `notes.xlsx` chosen | The app's refusal Callout; Save artifact off |

**US-2.** As a researcher, when I edit an Artifact that has a file, I see its name and that it keeps it.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-2.1 | "Page 24" with `p24.jpg`; Edit | A File field holds "p24.jpg", read-only, with the hint "Once this artifact has a file it keeps it — a better scan becomes a new artifact."; no Choose file…, no drop area |
| AC-2.2 | An Artifact whose File row is damaged (`fileID` set, `file` nil) | The File field is read-only and shows the Artifact's ref; no drop row |

**US-3.** As a researcher, clicking a fileless row's placeholder preview opens that Artifact's sheet at its File field.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-3.1 | Click the placeholder of fileless "Page 23" | "Edit ART-…" opens with `opensAt == .file`; the label is not focused; no Add file dialog exists |
| AC-3.2 | Click the placeholder of a damaged Artifact | Nothing opens, as today |

## 3. Scope

| In | Covered by |
| --- | --- |
| Edit mode's File field for a fileless Artifact (AF-1, AF-3) | STEP-2, STEP-3, STEP-5, AC-1.7, AC-1.8 |
| Edit mode's read-only file name (AF-2) | STEP-2, STEP-5, AC-2.1, AC-2.2 |
| One save sequence for both modes, with the refused, not-attached and lost-reply paths (AF-4, AF-6) | STEP-1, STEP-4, AC-1.1 – AC-1.6 |
| The placeholder opens the sheet at `.file`; the Add file dialog goes (AF-5) | STEP-6, AC-3.1, AC-3.2 |
| AF-W1: nothing changes at Wide | Manual check 6 |

| Out | Home |
| --- | --- |
| Replacing or removing an Artifact's file | not planned (Batch 10's rule) |
| Any engine, proto or FFI change | not planned: `IngestArtifactFile` already does it |
| A damaged row's placeholder still says "Add file" while its click does nothing | asked the user (2026-12-12); not this PR, which keeps the row's look |

## 4. Current state

| Area | Where | Today |
| --- | --- | --- |
| Sheet body | `macos/App/Features/Sources/ArtifactSheet.swift` `ArtifactSheetForm.body`, `fileField` | The File field shows only `if model.isCreate` |
| Sheet model | `macos/App/Features/Sources/ArtifactSheetModel.swift` `ArtifactSheetModel` | `file` is "Unused in edit mode"; `isDirty`, `canSave` and `save()`'s nothing-changed return ignore the file in edit; `save()` maps a refusal only `if isCreate` |
| Two write sequences | same, `save()` → `writeUpdate` (edit) and `saveCreate` (add) | The add sequence holds the create's effects while a file follows and merges them with the ingest's; its retry branch calls `writeUpdate`, which applies its effects at once, so an add retry with a changed label applies effects twice. Edit has no ingest |
| Made Artifact | same, `created`, `artifactID`, `graphsLocked` | `created` is the add mode's made Artifact; edit reads its Artifact from `mode` |
| Link baseline | same, `linkedGraphIDs`, `linksChanged` | Measured against the session's graphs, which may not have reloaded after a write |
| Sections | same, `Section` | `top`, `graphs`, `copyDetails` |
| File choice | `macos/App/Features/Sources/IngestFileChoice.swift` `failAfterCreate(message:)` | Formats the add mode's body itself |
| First-file rule | `macos/App/Platform/GenealogyStore.swift` `CatalogArtifact.hasFile`; `SourceArtifactsSection.openAttach(to:)` | `openAttach` guards on `fileID.isEmpty`; no named predicate |
| Add file dialog | `macos/App/Features/Sources/SourceArtifactsSection.swift` `AttachDraft`, `isAttaching`, `attachDraft`, `isSavingAttach`, `canSubmitAttach`, `attachSheetIsDirty`, `openAttach(to:)`, `cancelAttach()`, `confirmAttach()` | A second ingest path beside the sheet's |
| Dialog view | `macos/App/Features/Sources/SourcePageView.swift` `pvFormDialog(isPresented: addFilePresented…)`, `addFilePresented`; `macos/App/Features/Sources/SourcePageArtifactsView.swift` `addFileForm` | Present and draw the dialog |
| Page drop guard | `macos/App/Features/Sources/SourcePageModel.swift` `acceptsArtifactPageDrop` | Checks `!artifacts.isAttaching`; `hasOpenOwnerForm` already covers an open sheet |
| Row | `macos/App/Features/Sources/SourcePageArtifactRow.swift` `thumbnail` | A fileless click calls `openAttach(to:)` |
| Effects | `core/database/effects/registry.go` `"artifacts"`; `CatalogWriteEffects.merged(with:)` | An update of label, description or links reads `source_records`; an ingest (sets `file_id`) also reads `source_holdings`; a merge is the union |
| Tests | `macos/ProvenenciaTests/SourcePageModelTests.swift` `anAttachRefusalKeepsTheDialog`, `anAttachWithNoThumbnailWarns`, `anAttachWithAThumbnailDoesNotWarn`; `macos/ProvenenciaTests/IngestFileChoiceTests.swift` `aFailureAfterTheCreateKeepsThePath` | Drive the dialog and `failAfterCreate` |

**Precedent.** `saveCreate`'s effects rule: a write that a file follows puts its row on the page with `.empty` and hands its effects to the ingest, which applies the merge, or applies them alone on failure. D-1 makes that the rule for every write the sheet makes. Test shape: `aRefusedFileKeepsTheCreatedArtifactAndARetryAttachesToIt`, `aRetryWithNoChangeOnlyIngests`, `anAddWithAFileWhoseCreateLostItsReplyNamesTheFileItLacks`.

## 5. Decisions

| ID | Decision | Why | Rejected |
| --- | --- | --- | --- |
| D-1 | One save sequence for both modes over `written` (§ 6 macOS): create when nothing is written yet, else update when text, links or metadata changed; then the file. `saveCreate` folds into it | One write order and one effects rule; the add retry gains the single apply too | An edit sequence beside `saveCreate` |
| D-2 | A write a file follows shows its row with `.empty` and hands its effects to `attachFile`, which applies the merge, or applies them alone before it rethrows | `saveCreate`'s rule; one effects apply per Save | A flag on `writeUpdate` |
| D-3 | After each write, `prefill`, the board (`markSaved`) and `savedGraphIDs` move to what it wrote, so a retry sends only what changed since | `prefill` already plays this role for text | Reading the session's graphs, which may not have reloaded |
| D-4 | The sequence picks the toast by mode after the writes: add mode always "Created…" (with-file or fileless body), retries included, as today; edit mode "File attached" when a file went on, else none; then `noteThumbnailRefused` | Today's toasts and order (`PVToastList` is newest first: cards read `[.warning, .success]`) | Toasts inside `attachFile`; choosing by whether this Save created |
| D-5 | `CatalogArtifact.takesFirstFile` (`fileID.isEmpty`) is the one client read of the first-attach rule; the sheet and `openFileField(of:)` use it. The drop row shows when it is true; otherwise the name is read-only, a damaged row included (user, 2026-12-11 for the read-only name) | The engine refuses a second file by `file_id` | `hasFile`, which offers a damaged row a drop the engine refuses |
| D-6 | The placeholder click opens the edit sheet at `.file`; the Add file dialog and its state go (user, 2026-12-11). `openAttach(to:)` becomes `openFileField(of:)` | One way and one save path to attach a file | Keeping the dialog |
| D-7 | `.file` does not focus the label (`activateOnAppear` stays `opensAt == .top`) | The researcher came to add a file | Focusing Choose file…: the kit focuses text fields |
| D-8 | `IngestFileChoice.failAfterCreate(message:)` becomes `failNotAttached(body:)`: the caller passes the add body in add mode and the edit body in edit (each names its own confirm button) | The choice should not know the mode | A mode flag on the choice |
| D-9 | `save()` maps an ingest refusal in both modes (the `isCreate` guard goes) | `refuse(ifIngestRefusal:)` matches only ingest codes, which only the ingest returns | — |
| D-10 | Step 1 catches `CatalogSavedWithoutRow` around `writeCreate` and `writeUpdate` only: with a file chosen it adds the warning toast (add body when creating, edit body otherwise) and rethrows. `save()`'s catch returns true with no toast. A lost ingest reply means the file saved: no toast | The toast is decided at the write it describes | Working out in `save()` which write lost its reply |

**Rules this plan bends.** None.

## 6. Design

### Codebase fit

| New *(this PR adds)* | Kind | Closest existing | Why not reuse or extend it |
| --- | --- | --- | --- |
| `ArtifactSheetModel.Section.file` *(new)* | case | `.graphs`, `.copyDetails` | Extends the enum |
| `ArtifactSheetModel.written: CatalogArtifact?` | property | `created` | `created` renamed and seeded with the edited Artifact (D-1) |
| `ArtifactSheetModel.savedGraphIDs: [String]?` *(new)* | property | `prefill` | The link half of D-3 |
| `ArtifactSheetModel.keptFileName: String?` *(new)* | property | `isCreate` | Nil draws the drop row |
| `ArtifactSheetModel.attachFile(path:to:held:)` *(new)* | func | the ingest block in `saveCreate` | Moved, not copied |
| `ArtifactSheetModel.writeCreate(…)` *(new)* | func | the create call in `saveCreate` | Moved; returns `(CatalogArtifact, [CatalogMetadataEntry], CatalogWriteEffects)` like `writeUpdate` |
| `CatalogArtifact.takesFirstFile` *(new)* | property | `hasFile` (`GenealogyStore.swift`) | A different predicate (D-5) |
| `SourceArtifactsSection.openFileField(of:)` | func | `openAttach(to:)` | Renamed (D-6) |
| `IngestFileChoice.failNotAttached(body:)` | func | `failAfterCreate(message:)` | Renamed and widened (D-8) |

**Builds on.** `IngestFileDropRow` and `IngestFileChoice` as the add mode uses them; `PVInput(isReadOnly:)` in a `PVField` as `SourceTypeLabelKeyFields` shows a read-only key; `CatalogWriteEffects.merged(with:)`; the sheet's one `onSaved` apply path.

**Deletes.** `saveCreate`; `created`; `SourceArtifactsSection.AttachDraft`, `isAttaching`, `attachDraft`, `isSavingAttach`, `canSubmitAttach`, `attachSheetIsDirty`, `cancelAttach()`, `confirmAttach()`, and its `// MARK: Add file dialog` (the two members under it, `openingArtifactID` and `openObject`, go under `// MARK: Files`); the `pvFormDialog(isPresented: addFilePresented…)` modifier and `addFilePresented` in `SourcePageView`; `SourcePageArtifactsView.addFileForm`; `!artifacts.isAttaching` in `acceptsArtifactPageDrop`; `failAfterCreate(message:)`; the dialog's four keys (§ Strings); tests `anAttachRefusalKeepsTheDialog`, `anAttachWithNoThumbnailWarns`, `anAttachWithAThumbnailDoesNotWarn` (replaced by T-4, T-8). Doc comments that name the dialog or call the file add-only, reworded to the sheet: `IngestFileDropRow.swift:3`, `SourcePageArtifactsView.swift:3`, `SourceArtifactsSection.swift:11`, `IngestFileChoice.swift:4`, `ArtifactSheetModel.swift:10-13` and `:44-46`, `ArtifactSheet.swift:58-59`.

**Next adds.** None named.

### Reach

| New path or state | Destination | Checked |
| --- | --- | --- |
| The placeholder opens the edit sheet | `SourceArtifactsSection.openSheet(artifactID:at:)` | Refuses while a sheet is open and for an Artifact not on the page |
| An edit Save that ingests | `attachFile`, `onSaved` → `show` → `applyWrite` | The add Save's apply; one merged apply reads `source_records` and `source_holdings` once each |
| A sheet left open after a refused file, either mode | `save()` retry | D-3's baselines; T-3 and the add retry tests hold it |

### Scale

One Artifact, two writes at most per Save, one effects apply. No list or loop changes.

### Edges

- **Assumptions.** `mode`'s Artifact is read only for its ref and `takesFirstFile`, which a failed ingest does not change; every row the sequence shows is `written`, the last write's answer, so a failure after an update shows the updated label (T-3).
- **Neighbors.** Add with no file: the create applies its own effects, as today. Edit with no file: unchanged writes, no toast (existing `sheetSave…` tests). Damaged row: read-only (T-6).
- **Removed inputs.** An Artifact given a file elsewhere while the sheet is open: the ingest returns `artifacts.file_already_attached` and AC-1.5's Callout shows (T-5).
- **Real data.** None — no table-driven rule.
- **Untrusted size.** None — one file, checked by `IngestMediaPolicy` before any write.

### Schema

None — no catalog change.

### Go core

None — `IngestArtifactFile` and `UpdateArtifact` as they are.

### FFI

None — no RPC changes.

### macOS

The board's frames, in words (S20-D1 `af-1a` – `af-4b`):

| Building block | Component | Home | Notes |
| --- | --- | --- | --- |
| File field, no file | `PVField(label: L10n.Sources.optionalFile)` + `IngestFileDropRow` | `ArtifactSheet.swift` `fileField` | First in the left column, above Label, in both modes. Idle hint `ingestDropIdleCreate` in add mode, `ingestDropIdleAttach` in edit. `rejectAccessibilityIdentifier` `"\(prefix).ingestReject"` |
| File field, kept | `PVField(label: optionalFile, hint: artifactFileKeptHint)` + `PVInput(text: .constant(name), mono: true, isReadOnly: true)` | same | Identifier `"\(prefix).keptFile"` |
| Refused and not-attached | `PVCallout` drawn by `IngestFileDropRow` | — | As add mode |
| The sheet | `artifactSheet` | — | Title, width and buttons unchanged; AF-W1: the same width at Wide |

The body: `if let name = model.keptFileName` draws the kept field, else the drop row; either carries `.id(ArtifactSheetModel.Section.file)`. `keptFileName` is nil in add mode and when the mode's Artifact `takesFirstFile`, else its `fileDisplayName` (original name, else the stored path's last part, else the ref).

`ArtifactSheetModel`:

- `written` starts as the edited Artifact, or nil in add mode; `artifactID` reads `written?.id`; `graphsLocked` is `isCreate && written != nil`.
- `linksChanged` compares `checkedGraphIDs` with `savedGraphIDs ?? linkedGraphIDs`.
- `isDirty`, both modes: `textChanged || linksChanged || board.hasUnsavedChanges || file.filePath != nil`, with add mode's links counted only while `written == nil`, as today. `canSave` adds `!file.isRefused` in edit. `save()` returns false on `file.isRefused` in both modes, and its nothing-changed return is edit mode's only, with no text, links, metadata or file (an add retry with nothing new still shows "Created…", as today).
- The sequence, after validation, with `let creating = written == nil` and `let follows = file.filePath != nil`:
  1. `creating`: `writeCreate` (graph ids `graphIDs == nil ? nil : checkedGraphIDs`) → `onSaved(art, rows, follows ? .empty : effects)`. Else, when text, links or metadata changed: `writeUpdate` → `onSaved(art, metadata == nil ? nil : rows, follows ? .empty : effects)`. Either way `held = follows ? effects : nil`, `written = art`, then D-3's baselines (`savedGraphIDs = checkedGraphIDs` after a create, or after an update that sent links). D-10's catch wraps these two writes.
  2. `follows`: `attachFile(path:to: written!, held:)` → `(artifact, file, thumbnailRefused)`; it calls `onSaved(artifact, nil, held?.merged(with: ingest) ?? ingest)`; on failure it calls `onSaved(written, nil, held)` when `held` is set, then rethrows `CatalogSavedWithoutRow`, a refusal, or `FileNotAttached`, as today's block does. `written = artifact`.
  3. D-4's toasts.
- `writeUpdate` and `writeCreate` return `(CatalogArtifact, [CatalogMetadataEntry], CatalogWriteEffects)` and call no `onSaved`.
- `save()`'s `FileNotAttached` catch passes `isCreate ? artifactFileNotAttachedBody(message) : artifactFileNotAttachedEditBody(message)` to `file.failNotAttached(body:)`.

Accessibility: the read-only input reads its name; the placeholder keeps "Add a file to ART-…".

### Strings

New, through `add-localized-string` (key, value and `comment:` the same in `L10n.swift` and `Localizable.xcstrings`):

| Symbol | Key | English | Comment |
| --- | --- | --- | --- |
| `L10n.Sources.artifactFileKeptHint` | `sources.page.artifactSheet.fileKeptHint` | Once this artifact has a file it keeps it — a better scan becomes a new artifact. | Hint under the read-only File field of the Artifact sheet in edit mode |
| `L10n.Sources.artifactFileNotAttachedEditBody(_:)` | `sources.page.artifactSheet.fileNotAttachedEditBody` | %@ Choose Save artifact to try the file again. | Callout message on the Artifact sheet in edit mode when the file failed to attach; argument is the engine's error message |
| `L10n.Sources.artifactFileNotAttachedEditSavedBody(name:)` | `sources.page.artifactSheet.fileNotAttachedEditSavedBody` | Your changes to the artifact were saved without %@. Choose Add file on it to add the file. | Toast message when an Artifact edit saved and its reply was lost, so the chosen file was not attached; argument is the file's name |

Removed: `addFileDialogTitle`, `addFileDialogSubtitle`, `addFileConfirm`, `addFileFirstAttachHint`. Comments reworded (in both files):

- `artifactAddFileTip`: "Tooltip on a fileless artifact preview that opens the Artifact sheet at its File field"
- `ingestDropIdleAttach`: "Idle drop hint in the Artifact sheet in edit mode when no file is chosen"
- `toastFileAttachedTitle`: "Toast title after the Artifact sheet attached a file to an existing artifact"
- `toastFileAttachedBody`: "Toast body after the Artifact sheet attached a file; argument is original filename"
- `optionalFile`: "Label for the file field in the Artifact sheet"
- `chooseFile`: "Button to pick a file in the Artifact sheet"
- `clearFile`: "Clear a chosen file in the Artifact sheet before Save"

## 7. Steps

**STEP-1 — One write sequence**
Files: `ArtifactSheetModel.swift`, `IngestFileChoice.swift`, `IngestFileChoiceTests.swift`. Skill: `add-swift-test`.
Do: `written`, `writeCreate`, `writeUpdate`'s new return, `attachFile`, the three-step sequence, D-4's toasts and D-10's catch (§ 6 macOS), with edit mode still sending no file; `saveCreate` and `created` go; `failNotAttached(body:)` (D-8), the add body passed from `save()`; T-9, T-10.
Check: `scripts/test.sh swift -only-testing:ProvenenciaTests/SourcePageModelTests -only-testing:ProvenenciaTests/IngestFileChoiceTests` passes with no existing test changed but the rename.

**STEP-2 — Which File field the sheet holds**
Files: `ArtifactSheetModel.swift`, `GenealogyStore.swift`, `SourcePageModelTests.swift`.
Do: `takesFirstFile`, `Section.file`, `keptFileName`; `makeCensus`'s `extraArtifacts` (§ 8); T-6.
Check: the STEP-1 command passes.

**STEP-3 — Dirty and Save in edit mode**
Files: `ArtifactSheetModel.swift`, `SourcePageModelTests.swift`.
Do: the `isDirty`, `canSave` and `save()` changes; `savedGraphIDs` (D-3); D-9; T-2.
Check: the STEP-1 command passes.

**STEP-4 — The edit Save sends the file**
Files: `ArtifactSheetModel.swift`, `L10n.swift`, `Localizable.xcstrings`, `SourcePageModelTests.swift`. Skill: `add-localized-string`.
Do: step 2 of the sequence runs in edit mode; the two edit bodies (§ Strings); T-1, T-3, T-4, T-5, T-7, T-11.
Check: the STEP-1 command passes.

**STEP-5 — The File field in edit mode**
Files: `ArtifactSheet.swift`, `L10n.swift`, `Localizable.xcstrings`. Skills: `add-ui-component`, `add-localized-string`.
Do: the body in § 6 macOS; `artifactFileKeptHint`.
Check: the STEP-1 command passes; manual check 1 – 2.

**STEP-6 — The placeholder opens the sheet; the dialog goes**
Files: `SourceArtifactsSection.swift`, `SourcePageArtifactRow.swift`, `SourcePageView.swift`, `SourcePageArtifactsView.swift`, `SourcePageModel.swift`, `SourcePageModelTests.swift`.
Do: `openFileField(of:)` guards on `takesFirstFile` and calls `openSheet(artifactID: id, at: .file)`; the row calls it; delete what **Deletes** names in these files; T-8; delete the three dialog tests.
Check: `rg -n "isAttaching|attachDraft|AttachDraft|isSavingAttach|canSubmitAttach|attachSheetIsDirty|cancelAttach|confirmAttach|openAttach|addFileForm|addFilePresented|failAfterCreate|saveCreate" macos` prints nothing; the STEP-1 command passes.

**STEP-7 — Copy and comments**
Files: `L10n.swift`, `Localizable.xcstrings`, and the files of **Deletes**' doc comments. Skill: `add-localized-string`.
Do: remove the four dialog keys; reword the comments in § Strings and **Deletes**.
Check: `rg -n "addFileDialog|addFileConfirm|addFileFirstAttachHint|Add file dialog|Add File dialog|Add File" macos .agents docs/*.md` prints nothing; `scripts/lint.sh` prints `lint: PASS`.

**STEP-8 — Version and docs**
Files: `VERSION`, `core/version.go`, the Xcode project's `MARKETING_VERSION`; `completed.md`, `deployment-plan.md` (map row), this plan, `design/README.md`; `design/S20-D1-artifact-sheet-file.md` moved to the spike's design archive folder *(new)*.
Do: the patch bump; per the Definition of done.
Check: `python3 scripts/check-plan-docs.py` (no argument) reports no errors.

Commits: one per behavior. The subject is one full imperative sentence that says what changed for the researcher, ending in a period, like the rest of `git log` ("Restore list scroll after the sort is applied."). No WIP commits.

## 8. Tests

In `macos/ProvenenciaTests/SourcePageModelTests.swift` beside `// MARK: Artifact sheet (S15-34)`, unless named. Fixtures: `makeCensus` (P3, P4, P6, P9, fileless by default), which gains `extraArtifacts: [CatalogArtifact] = []` appended to its list; refusal `store.ingestArtifactFileError = CoreInvokeError.coded(status: 1, code: "ingest.invalid", kind: .user, params: [])`; already attached the same with `"artifacts.file_already_attached"`; through `extraArtifacts`, a damaged Artifact `catalogArtifact("P7", sourceID: sourceID, fileID: "f-7")` and a file-bearing one `catalogArtifact("P5", sourceID: sourceID, fileID: "f-5", file: CatalogFileRef(id: "f-5", relPath: "objects/f-5.jpg", originalFilename: "p24.jpg", mediaType: "image/jpeg", byteSize: 10))`; a good file `ArtifactFileFixtures.writeStubPNG()`.

| ID | Layer | File · test | Case: input → expected | Covers |
| --- | --- | --- | --- | --- |
| T-1 | Swift | `anEditAddsAFileWithTheLabelInOneSave` *(new)* | P3; label "Page P3, front"; good file; save → true; `updateArtifactCalls == 1`; row label "Page P3, front", `fileID` non-empty; toasts `[ToastCard(.success, toastFileAttachedTitle, toastFileAttachedBody(name:))]` | AC-1.1, D-4 |
| T-2 | Swift | `anEditWithOnlyAFileOnlyIngests` *(new)* | P3; only a good file → `isDirty`; save → true; `updateArtifactCalls == 0`; row has the file | AC-1.2, AC-1.7 |
| T-3 | Swift | `anEditRefusedFileKeepsTheLabelAndARetryOnlyIngests` *(new)* | `makeCensus(graphs: [graph("g-1", "Default", ["P3", "P4"])])`; P3; label changed, `excludedGraphIDs = ["g-1"]`, refusal, `file.filePath` a missing path → save false; row label saved; `file.reject != nil`; `!canSave`; refusal cleared, good file → save true; `updateArtifactCalls == 1` and `updateArtifactGraphIDs == [[]]` across both | AC-1.3, AC-1.4, D-3 |
| T-4 | Swift | `anEditFileWithNoThumbnailWarns` *(new)* | `ingestArtifactFileThumbnailRefused = true`; good file → cards `[.warning "No preview…", .success "File attached"]` | D-4 |
| T-5 | Swift | `anEditFileThatDidNotAttachKeepsThePath` *(new)* | label changed; already attached → save false; `saveError == nil`; reject title `artifactFileNotAttachedTitle`, message `artifactFileNotAttachedEditBody(<engine message>)`; `filePath` kept; `canSave` | AC-1.5, D-8 |
| T-6 | Swift | `theFileFieldFollowsTheArtifactsFile` *(new)* | P3 → `keptFileName == nil`; P5 → `"p24.jpg"`; P7 → `"ART-P7"`; add mode → nil | AC-2.1, AC-2.2, D-5 |
| T-7 | Swift | `anEditWhoseUpdateLostItsReplyNamesTheFileItLacks` *(new)* | `updateArtifactError = CoreInvokeError.savedNotRead(effects: .empty)`; label changed; good file → save true; P3 still fileless in the store; cards hold `ToastCard(.warning, artifactFileNotAttachedTitle, artifactFileNotAttachedEditSavedBody(name:))` | AC-1.6, D-10 |
| T-8 | Swift | `thePlaceholderOpensTheSheetAtItsFile` *(new)* | `openFileField(of: "P3")` → `sheet?.opensAt == .file`, `sheet?.artifactID == "P3"`; `openFileField(of: "P7")` → `sheet == nil` | AC-3.1, AC-3.2, D-6 |
| T-10 | Swift | `anAddRetryAfterARefusedFileSaysCreated` *(new)* | add mode; label "Scan"; refusal → save false; refusal cleared, good file → save true; newest card `ToastCard(.success, toastArtifactCreatedTitle(ref:), toastArtifactCreatedWithFile)` | D-4 |
| T-11 | Swift | `anEditWhoseIngestLostItsReplyClosesQuietly` *(new)* | P3; good file; `ingestArtifactFileError = CoreInvokeError.savedNotRead(effects: .empty)` → save true; no card titled `artifactFileNotAttachedTitle` | D-10 |
| T-9 | Swift | `IngestFileChoiceTests` `aFailureAfterTheCreateKeepsThePath` → `aFileThatDidNotAttachKeepsThePath` | `failNotAttached(body: "Already attached.")` → path and name kept; title as before; message == body | D-8 |

AC-1.8 is a manual check line: it is `IngestFileChoice` as `addModeDirtAndEnablement` already tests it.

Must stay green: everything `scripts/gate.sh` runs. Most likely to break after STEP-1: `aRefusedFileKeepsTheCreatedArtifactAndARetryAttachesToIt`, `aFileFailureAfterTheCreateSaysTheArtifactWasAdded`, `anAddWithAFileWhoseCreateLostItsReplyNamesTheFileItLacks`, `aRetryWithNoChangeOnlyIngests`, `anAddWithNoThumbnailWarns`, `addModeDirtAndEnablement`.

## 9. Definition of done

```
- [ ] Every AC in §2 is true: test name or manual check line for each
- [ ] Every T-# in §8 exists and passes
- [ ] scripts/lint.sh prints lint: PASS before the implementer reports; the orchestrator's gate.sh --no-perf run, beside review, prints gate: PASS (no perf) (gofmt, go vet, go test, go-verify, Xcode tests with no Swift warning, catalog and plan-doc checks); the orchestrator's one full run on the head merged with main prints gate: PASS (go-perf runs when the branch changes `api/`, `core/` (`core/version.go` aside), `go.mod`, `go.sum`, or the scripts the perf run goes through (`scripts/perf.sh`, `scripts/perf-report.py`, `scripts/test.sh`, `scripts/lib/checks.sh`))
- [ ] No Out line was implemented; no code outside §4 / §6 was refactored
- [ ] New user-facing copy is in L10n + Localizable.xcstrings; no stale strings left
- [ ] Sweep: each renamed or deleted name `rg`'d by its old, qualified name across `.agents/`, `.cursor/rules/`, `docs/*.md` and `L10n.swift` with no hit left; `scripts/check-guidance-names.py` passes (lint.sh runs it)
- [ ] Every row of **Rules this plan bends** has the user's answer, and its rule is updated
- [ ] UI matches the brief inventory; no new kit primitive unless the brief marks it New
- [ ] Version bump as the header says (VERSION, core/version.go, MARKETING_VERSION together): patch, 0.83.1 → 0.83.2 unless `main` moved
- [ ] This plan: Status → Landed in #N (date); a Landed note lists every difference from the plan
- [ ] deployment-plan.md: map row status; completed.md: one short paragraph of what shipped
- [ ] Brief moved to spike-20/design/archive/ and spike-20/design/README.md updated
- [ ] Domain doc updated if a rule in docs/*.md changed: none expected (first attach is unchanged)
- [ ] PR description: what shipped, AC evidence, deviations, manual check
```

## 10. Manual check

On a project with a Source that has a fileless Artifact "Page 23" and an Artifact "Page 24" with an image file, at Regular and at Wide (pane ≥ 1600pt):

1. Page 23's Edit: the File field is first, with "Drop a file here, or choose one". Choose `notes.xlsx`: the refusal Callout; Save artifact is off (AC-1.8).
2. Page 24's Edit: the File field shows the file's name, read-only, with the keeps-its-file hint (AC-2.1).
3. Page 23's placeholder preview: the sheet opens at its File field, the label not focused; no Add file dialog (AC-3.1).
4. Drop a scan, change the label, Save artifact: the row shows the thumbnail and the label; the "File attached" toast (AC-1.1, bar 22).
5. On another fileless Artifact, change the label and choose a file, then delete the file from disk before Save: the label saves, the sheet names the refused file (AC-1.3). Choose a good file and Save: it attaches (AC-1.4).
6. At Wide, the sheet is the same width, centred (AF-W1). Each state matches its S20-D1 frame.

## 11. Risks and stop conditions

| Risk | Mitigation |
| --- | --- |
| Folding `saveCreate` changes an add path | STEP-1's check runs every add test unchanged |
| A failure after an update shows the old label | Every row shown is `written`, the last write's answer; T-3 |

**Stop and report if:**

- An existing add test needs a change other than the `failNotAttached` rename to pass after STEP-1.
- One Save applies effects more than once (a test that counts reads shows it).
- The agreed board draws the File field anywhere but first in the left column, or a control § 6 macOS does not list.
- `PVInput(isReadOnly:)` cannot show a mono, read-only name inside `PVField` without a kit change.

## 12. Open questions

None.

## 13. PR

**Title:** S20-29 — The Artifact sheet adds a file to an Artifact that has none
**Body:** objective in one sentence; what shipped against each US; AC evidence; deviations from the plan; manual check; `Plan: docs/deployment-plan/spike-20/prs/S20-29-artifact-sheet-adds-file.md`.
