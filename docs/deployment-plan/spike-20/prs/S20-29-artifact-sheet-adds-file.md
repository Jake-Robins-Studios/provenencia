# S20-29 — The Artifact sheet adds a file to an Artifact that has none

**Status:** Blocked — on board S20-D1
**Spike / slice:** Spike 20 · Batch 10 — A file for an Artifact made without one
**Map row:** [`../deployment-plan.md`](../deployment-plan.md#pr-map)
**Brief:** [S20-D1](../design/S20-D1-artifact-sheet-file.md), board not agreed yet
**Board:** filled in when the board is agreed. Until then § 6 macOS describes each frame in words, and the implementer does not need the board
**Depends on:** S20-D1. S20-03 and S20-19 (landed)
**Blocks:** —
**Branch:** `s20-29-artifact-sheet-adds-file`
**Version bump:** patch — the edit sheet gains the field its add mode has; no new screen, RPC or schema ([`docs/versioning.md`](../../../versioning.md))
**Skills to load:** [`add-ui-component`](../../../../.agents/skills/add-ui-component/SKILL.md), [`add-localized-string`](../../../../.agents/skills/add-localized-string/SKILL.md), [`add-swift-test`](../../../../.agents/skills/add-swift-test/SKILL.md)
**Rules that bind:** `.cursor/rules/macos-client.mdc`, `.cursor/rules/macos-l10n.mdc`, `.cursor/rules/design-system-layers.mdc`, `.cursor/rules/swift-tests.mdc`, `.cursor/rules/versioning.mdc`
**Context:** working rule "(Batch 10) An Artifact's file is attached once"; the map's [S20-29 scope entry](../deployment-plan.md#s20-29--the-artifact-sheet-adds-a-file-to-an-artifact-that-has-none); bar 22; [`source-layer-data-model.md` § Immutability and first attach](../../../source-layer-data-model.md#immutability-and-first-attach)
**Planned:** 2026-12-11 against `main` @ `75d7dda`
**Review:** [`S20-29-artifact-sheet-adds-file.review.md`](S20-29-artifact-sheet-adds-file.review.md) — not reviewed yet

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

**What stays.** The add sheet. The engine: `IngestArtifactFile` already attaches a first file and refuses a second (`ErrFileAlreadyAttached`). The row's look, its Open action and the page's file drop.

## 2. User stories

**US-1.** As a researcher, when I edit an Artifact that has no file, I choose or drop a file in the sheet and Save, so the Artifact gets its file without a second dialog.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-1.1 | Fileless "Page 23"; Edit; drop `scan.png`; label → "Page 23, front"; Save artifact | One `updateArtifact`, then one ingest; the sheet closes; the row shows the file and "Page 23, front"; toast "File attached" / "scan.png was ingested into the project." |
| AC-1.2 | Fileless "Page 23"; Edit; drop `scan.png`; nothing else changed; Save | No `updateArtifact`; one ingest; the row shows the file |
| AC-1.3 | Fileless; Edit; label changed; a file the engine refuses (`ingest.invalid`); Save | The label is saved and on the row; the sheet stays open with the refusal under the file name; Save artifact is off until another file is chosen or the file removed |
| AC-1.4 | After AC-1.3, choose a good file; Save | No second `updateArtifact`; one ingest; the sheet closes; the row shows the file |
| AC-1.5 | Fileless; Edit; label changed; the ingest fails with `artifacts.file_already_attached` | The label is saved; the Callout "The file wasn’t attached" with the engine's message and "Choose Save artifact to try the file again."; the path is kept; Save artifact is on |
| AC-1.6 | Fileless; Edit; label changed and a file chosen; the update's reply is lost (`CatalogSavedWithoutRow`) | The sheet closes as saved; a warning toast "The file wasn’t attached" / "Your changes to the artifact were saved without scan.png. Choose Add file on it to add the file." |
| AC-1.7 | Fileless; Edit; only a file chosen | The sheet is dirty: Cancel asks "Discard changes?" |
| AC-1.8 | Fileless; Edit; `notes.xlsx` chosen | The app's refusal Callout; Save artifact off |

**US-2.** As a researcher, when I edit an Artifact that has a file, I see its name and that it keeps it.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-2.1 | "Page 24" with `p24.jpg`; Edit | A File field holds "p24.jpg", read-only, with the hint "Once this artifact has a file it keeps it — a better scan becomes a new artifact."; no Choose file…, no drop area |
| AC-2.2 | An Artifact whose File row is damaged (`fileID` set, `file` nil) | The File field is read-only and shows the Artifact's ref (`fileDisplayName`); no drop row |

**US-3.** As a researcher, clicking a fileless row's placeholder preview opens that Artifact's sheet at its File field.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-3.1 | Click the placeholder of fileless "Page 23" | "Edit ART-…" opens with `opensAt == .file`; the label is not focused; no Add file dialog exists |
| AC-3.2 | Click the placeholder of a damaged Artifact | Nothing opens, as today |

## 3. Scope

| In | Covered by |
| --- | --- |
| Edit mode's File field for a fileless Artifact (AF-1, AF-3) | STEP-2, STEP-3, AC-1.1, AC-1.7, AC-1.8 |
| Edit mode's read-only file name (AF-2) | STEP-2, STEP-3, AC-2.1, AC-2.2 |
| The edit Save: update, then ingest, with the refused and not-attached paths (AF-4, AF-6) | STEP-1, STEP-2, AC-1.1 – AC-1.6 |
| The placeholder opens the sheet at `.file`; the Add file dialog goes (AF-5) | STEP-4, AC-3.1, AC-3.2 |
| AF-W1: nothing changes at Wide | Manual check 6 |
| New and removed copy | STEP-5 |

| Out | Home |
| --- | --- |
| Replacing or removing an Artifact's file | not planned (Batch 10's rule) |
| Any engine, proto or FFI change | not planned: `IngestArtifactFile` already does it |
| A file field on the Evidence graph's Artifact surfaces | not planned |

## 4. Current state

| Area | Where | Today |
| --- | --- | --- |
| Sheet body | `macos/App/Features/Sources/ArtifactSheet.swift` `ArtifactSheetForm.body`, `fileField` | The File field shows only `if model.isCreate` |
| Sheet model | `macos/App/Features/Sources/ArtifactSheetModel.swift` `ArtifactSheetModel` | `file` is "Unused in edit mode"; `isDirty`, `canSave` and `save()`'s nothing-changed return ignore the file in edit; `save()` maps a refusal only `if isCreate` |
| Add Save | same, `saveCreate(label:description:metadata:)` | Holds the create's effects while a file follows, ingests, merges the effects, maps a failure to a refusal or `FileNotAttached`; the only ingest the sheet has |
| Update write | same, `writeUpdate(id:label:description:graphIDs:metadata:)` | Calls `onSaved` with the update's effects at once; no way to hold them |
| Link baseline | same, `linkedGraphIDs`, `linksChanged` | Measured against the session's graphs; after an update whose effects have not reloaded the graphs yet, a retry would send the links again |
| Sections | same, `Section` | `top`, `graphs`, `copyDetails`; no `file` |
| File choice | `macos/App/Features/Sources/IngestFileChoice.swift` `failAfterCreate(message:)` | Formats the add mode's "was added without it … Choose Add artifact" body itself; the edit Save needs other words |
| Add file dialog | `macos/App/Features/Sources/SourceArtifactsSection.swift` `AttachDraft`, `isAttaching`, `attachDraft`, `isSavingAttach`, `canSubmitAttach`, `attachSheetIsDirty`, `openAttach(to:)`, `cancelAttach()`, `confirmAttach()` | A second ingest path beside the sheet's |
| Dialog view | `macos/App/Features/Sources/SourcePageView.swift` `pvFormDialog(isPresented: addFilePresented…)`, `addFilePresented`; `macos/App/Features/Sources/SourcePageArtifactsView.swift` `addFileForm` | Present and draw the dialog |
| Page drop guard | `macos/App/Features/Sources/SourcePageModel.swift` `acceptsArtifactPageDrop` | Checks `!artifacts.isAttaching`; `hasOpenOwnerForm` already covers an open sheet |
| Row | `macos/App/Features/Sources/SourcePageArtifactRow.swift` `thumbnail` | A fileless click calls `openAttach(to:)` |
| Copy | `macos/App/Platform/L10n.swift` `L10n.Sources` | `addFileDialogTitle`, `addFileDialogSubtitle`, `addFileConfirm`, `addFileFirstAttachHint` serve only the dialog; `ingestDropIdleAttach`, `toastFileAttachedTitle`, `toastFileAttachedBody` move to the sheet |
| Tests | `macos/ProvenenciaTests/SourcePageModelTests.swift` `anAttachRefusalKeepsTheDialog`, `anAttachWithNoThumbnailWarns`, `anAttachWithAThumbnailDoesNotWarn`; `macos/ProvenenciaTests/IngestFileChoiceTests.swift` `aFailureAfterTheCreateKeepsThePath` | Drive the dialog and `failAfterCreate` |

**Precedent.** The add Save in `saveCreate`: hold the first write's effects while a file follows (`heldEffects`), ingest, apply the merge; on failure apply the held effects, then rethrow a refusal or wrap in `FileNotAttached`. The edit Save copies that shape through one shared helper (D-2). Test shape: `aRefusedFileKeepsTheCreatedArtifactAndARetryAttachesToIt` and `aRetryWithNoChangeOnlyIngests`.

## 5. Decisions

| ID | Decision | Why | Rejected |
| --- | --- | --- | --- |
| D-1 | The placeholder click opens the edit sheet at `.file`; the Add file dialog and its state go (user, 2026-12-11) | One way and one save path to attach a file | Keeping the dialog as a second way in |
| D-2 | One private helper, `attachFile(path:to:held:)`, does the ingest, the effects merge, the toast and the failure mapping for both modes; `saveCreate` and the new `saveEdit` call it | Two copies of the ingest's failure paths would drift | A copy in `saveEdit` |
| D-3 | The edit Save skips `updateArtifact` when only the file changed, and sends it first when anything else changed, holding its effects while the file follows | Bar 22: a refused file leaves the label saved; one Save, one page reload | Ingest first |
| D-4 | After the update lands, `prefill`, the board (`markSaved`) and a new link baseline (`savedGraphIDs`) move to what was written, so a retry after a refused file sends only the ingest | `prefill` already plays this role for text | Reading the session's graphs, which may not have reloaded |
| D-5 | The sheet shows the drop row when the opened Artifact's `fileID` is empty, and the read-only name for any other edit (a damaged row included, AC-2.2) (user, 2026-12-11 for the read-only name) | The engine refuses a second file by `file_id`; a damaged row has one | Deciding on `hasFile`, which offers a drop the engine refuses |
| D-6 | `openAttach(to:)` keeps its name and its `fileID.isEmpty` guard and opens the sheet at `.file` | AC-3.2 keeps today's no-op for a damaged row; the row's call site is unchanged | A new method name |
| D-7 | `.file` does not focus the label (`activateOnAppear` stays `opensAt == .top`); the File field carries `.id(Section.file)` | The researcher came to add a file | Focusing the Choose file… button: not a text field the kit focuses |
| D-8 | `IngestFileChoice.failAfterCreate(message:)` becomes `failNotAttached(body:)`: the caller passes the formatted body | The two modes need different words; the choice should not know the mode | A mode flag on the choice |
| D-9 | The edit Save's success toast is "File attached" only when a file attached; an edit with no file shows no toast, as today. The add Save keeps its "Created…" toast | The Add file dialog's words move with its job | A new toast |
| D-10 | `save()` maps an ingest refusal in both modes (the `isCreate` guard goes) | `refuse(ifIngestRefusal:)` matches only ingest codes, which only the ingest returns | — |

**Rules this plan bends.** None.

## 6. Design

### Codebase fit

| New *(this PR adds)* | Kind | Closest existing | Why not reuse or extend it |
| --- | --- | --- | --- |
| `ArtifactSheetModel.Section.file` *(new)* | case | `.graphs`, `.copyDetails` | Extends the enum |
| `ArtifactSheetModel.FileField` *(new)*: `.choose`, `.kept(name: String)` | enum | `isCreate` | One read for the view's three cases (none needed in add, choose, kept) |
| `ArtifactSheetModel.fileField: FileField` *(new)* | property | `isCreate` | — |
| `ArtifactSheetModel.saveEdit(artifact:label:description:graphIDs:metadata:)` *(new)* | func | `saveCreate` | The edit half of D-3 |
| `ArtifactSheetModel.attachFile(path:to:held:)` *(new)* | func | the ingest block in `saveCreate` | Moved out of `saveCreate`, not copied (D-2) |
| `ArtifactSheetModel.savedGraphIDs: [String]?` *(new)* | property | `prefill` | The link half of D-4 |
| `IngestFileChoice.failNotAttached(body:)` | func | `failAfterCreate(message:)` | Renamed and widened (D-8) |
| `L10n.Sources.artifactFileKeptHint`, `artifactFileNotAttachedEditBody(_:)`, `artifactFileNotAttachedEditSavedBody(name:)` *(new)* | keys | `addFileFirstAttachHint`, `artifactFileNotAttachedBody`, `artifactFileNotAttachedSavedBody` | Different words (§ Strings) |

**Builds on.** `IngestFileDropRow` and `IngestFileChoice` as the add mode uses them; `PVInput(isReadOnly:)` in a `PVField` as `SourceTypeLabelKeyFields` shows a read-only key; `CatalogWriteEffects.merged(with:)`; the sheet's one `onSaved` apply path.

**Deletes.** `SourceArtifactsSection.AttachDraft`, `isAttaching`, `attachDraft`, `isSavingAttach`, `canSubmitAttach`, `attachSheetIsDirty`, `cancelAttach()`, `confirmAttach()`; the `pvFormDialog(isPresented: addFilePresented…)` modifier and `addFilePresented` in `SourcePageView`; `SourcePageArtifactsView.addFileForm`; `!artifacts.isAttaching` in `acceptsArtifactPageDrop`; `failAfterCreate(message:)`; keys `addFileDialogTitle`, `addFileDialogSubtitle`, `addFileConfirm`, `addFileFirstAttachHint` and their catalog entries; tests `anAttachRefusalKeepsTheDialog`, `anAttachWithNoThumbnailWarns`, `anAttachWithAThumbnailDoesNotWarn` (replaced by T-4, T-7); the "Add file dialog" wording in `SourceArtifactsSection`'s and `IngestFileChoice`'s doc comments and in the comments of `artifactAddFileTip`, `ingestDropIdleAttach`, `toastFileAttachedTitle`, `toastFileAttachedBody`, `optionalFile`.

**Next adds.** None named.

### Reach

| New path or state | Destination | Checked |
| --- | --- | --- |
| The placeholder opens the edit sheet | `SourceArtifactsSection.openSheet(artifactID:at:)` | Already refuses while a sheet is open and for an Artifact not on the page; the sheet reads its Artifact from `items` at open |
| An edit Save that ingests | `attachFile`, `onSaved` → `show` → `applyWrite` | The same apply the add Save uses; `source_holdings` reloads once (held effects merged) |
| An edit sheet left open after a refused file | `save()` retry | D-4's baselines; T-3 holds it |

### Scale

One Artifact, two writes at most per Save, one merged effects apply: the page reads `source_holdings` once, as the add Save does. No list or loop changes.

### Edges

- **Assumptions.** `mode`'s Artifact is the snapshot at open; the sheet closes on success, so the snapshot is read only for its id, ref and `fileID`, which a refused ingest does not change.
- **Neighbors.** Add mode: unchanged (T-8 and every existing add test). Edit with no file chosen: unchanged writes and no toast (existing `sheetSave…` tests). Damaged row: read-only (AC-2.2, T-6).
- **Removed inputs.** An Artifact given a file elsewhere while the sheet is open (another window): the ingest returns `artifacts.file_already_attached` and AC-1.5's Callout shows; T-5 uses that code.
- **Real data.** None — no table-driven rule.
- **Untrusted size.** None — one file, checked by `IngestMediaPolicy` before any write.

### Schema

None — no catalog change.

### Go core

None — `IngestArtifactFile` and `UpdateArtifact` as they are.

### FFI

None —.

### macOS

The board's frames, in words (S20-D1 `af-1a` – `af-4`):

| Building block | Component | Home | Notes |
| --- | --- | --- | --- |
| File field, fileless edit | `PVField(label: L10n.Sources.optionalFile)` + `IngestFileDropRow(idleHint: L10n.Sources.ingestDropIdleAttach)` | `ArtifactSheet.swift` `fileField` | First in the left column, above Label, as in add mode. `rejectAccessibilityIdentifier` stays `"\(prefix).ingestReject"` |
| File field, kept | `PVField(label: optionalFile, hint: artifactFileKeptHint)` + `PVInput(text: .constant(name), mono: true, isReadOnly: true)` | same | Identifier `"\(prefix).keptFile"` |
| Refused and not-attached | `PVCallout` drawn by `IngestFileDropRow` | — | As add mode |
| Toast | `context.session.toasts.add` | `attachFile` | D-9 |
| The sheet | `artifactSheet` | — | Title, width and buttons unchanged; AF-W1: the same width at Wide |

`ArtifactSheetForm.body`: `switch model.fileField` → `.choose` draws the drop row, `.kept(name)` the read-only field; add mode is `.choose`. Both carry `.id(ArtifactSheetModel.Section.file)`.

`ArtifactSheetModel` in edit mode:

- `isDirty` adds `|| file.filePath != nil`; `canSave` adds `&& !file.isRefused`; `save()`'s nothing-changed return also needs `file.filePath == nil`, and `save()` returns false early on `file.isRefused` in both modes.
- `linksChanged` compares `checkedGraphIDs` with `savedGraphIDs ?? linkedGraphIDs`.
- `writeUpdate` gains `applyEffects: Bool`; with false it calls `onSaved(updated, rows, .empty)`, so the row shows the label at once, and returns the effects for the caller to hold, as `saveCreate` holds the create's.
- `saveEdit`: when text, links or metadata changed, `writeUpdate` with `applyEffects: false` when a file is chosen; then `prefill`, `board.markSaved` (when metadata was sent) and `savedGraphIDs` (when links were sent) move. An update that throws `CatalogSavedWithoutRow` with a file chosen adds the AC-1.6 toast and rethrows. Then, with a file, `attachFile`.
- `attachFile(path:to:held:)` returns the attached Artifact or throws as `saveCreate`'s block does today; on success it calls `onSaved` with the merged effects, notes a refused thumbnail, and in edit mode adds the D-9 toast. `saveCreate` keeps its own "Created…" toast after it.
- The `FileNotAttached` catch passes `artifactFileNotAttachedBody(message)` in add mode and `artifactFileNotAttachedEditBody(message)` in edit to `file.failNotAttached(body:)`.

Accessibility: the read-only input reads its name; the placeholder keeps its label "Add a file to ART-…".

### Strings

New, through `add-localized-string`:

- `L10n.Sources.artifactFileKeptHint` = "Once this artifact has a file it keeps it — a better scan becomes a new artifact."
- `L10n.Sources.artifactFileNotAttachedEditBody(_ error:)` = "%@ Choose Save artifact to try the file again."
- `L10n.Sources.artifactFileNotAttachedEditSavedBody(name:)` = "Your changes to the artifact were saved without %@. Choose Add file on it to add the file."

Removed: `addFileDialogTitle`, `addFileDialogSubtitle`, `addFileConfirm`, `addFileFirstAttachHint`. Comments updated (the dialog is gone; the sheet's edit mode uses them): `artifactAddFileTip`, `ingestDropIdleAttach`, `toastFileAttachedTitle`, `toastFileAttachedBody`, `optionalFile`.

## 7. Steps

**STEP-1 — One ingest helper**
Files: `ArtifactSheetModel.swift`, `IngestFileChoice.swift`, `IngestFileChoiceTests.swift`. Skill: `add-swift-test`.
Do: move `saveCreate`'s ingest block into `attachFile(path:to:held:)`; give `writeUpdate` its `applyEffects` flag (§ 6 macOS); rename `failAfterCreate` to `failNotAttached(body:)` (D-8) with the add body passed from `save()`.
Check: `scripts/test.sh swift -only-testing:ProvenenciaTests/SourcePageModelTests -only-testing:ProvenenciaTests/IngestFileChoiceTests` passes with no add test changed but the rename.

**STEP-2 — The edit Save**
Files: `ArtifactSheetModel.swift`, `SourcePageModelTests.swift`. Skill: `add-swift-test`.
Do: `Section.file`, `FileField`, `fileField`, `savedGraphIDs`, `saveEdit`, and the `isDirty`, `canSave`, `save()` changes in § 6 macOS (D-3, D-4, D-5, D-9, D-10). Add T-1 – T-6.
Check: the same command passes.

**STEP-3 — The File field in edit mode**
Files: `ArtifactSheet.swift`, `L10n.swift`, `Localizable.xcstrings`. Skills: `add-ui-component`, `add-localized-string`.
Do: the `switch model.fileField` body and the kept field (§ 6 macOS); add `artifactFileKeptHint`.
Check: the build passes; manual check 1 – 2.

**STEP-4 — The placeholder opens the sheet; the dialog goes**
Files: `SourceArtifactsSection.swift`, `SourcePageView.swift`, `SourcePageArtifactsView.swift`, `SourcePageModel.swift`, `SourcePageModelTests.swift`.
Do: `openAttach(to:)` calls `openSheet(artifactID: id, at: .file)` after its guard (D-6); delete everything in **Deletes** under these files; add T-7, delete the three dialog tests.
Check: `rg -n "isAttaching|attachDraft|confirmAttach|addFileForm|addFilePresented" macos` prints nothing; the suite passes.

**STEP-5 — Copy**
Files: `L10n.swift`, `Localizable.xcstrings`. Skill: `add-localized-string`.
Do: add the two edit bodies (used since STEP-2: add them in STEP-2 if the build needs them), remove the four dialog keys, update the five comments.
Check: `scripts/lint.sh` prints `lint: PASS`.

**STEP-6 — Version and docs**
Files: `VERSION`, `core/version.go`, the Xcode project's `MARKETING_VERSION`; `completed.md`, `deployment-plan.md` (map row), this plan, `design/README.md`, `design/S20-D1-artifact-sheet-file.md` moved to the spike's design archive folder *(new)*.
Do: the patch bump; per the Definition of done.
Check: `python3 scripts/check-plan-docs.py docs/deployment-plan/spike-20` reports no errors.

Commits: one per behavior. The subject is one full imperative sentence that says what changed for the researcher, ending in a period, like the rest of `git log` ("Restore list scroll after the sort is applied."). No WIP commits.

## 8. Tests

All in `macos/ProvenenciaTests/SourcePageModelTests.swift` unless named, beside the `// MARK: Artifact sheet (S15-34)` tests, on a store made with a fileless `CatalogArtifact` (as the deleted dialog tests make "a1").

| ID | Layer | File · test | Case: input → expected | Covers |
| --- | --- | --- | --- | --- |
| T-1 | Swift | `anEditAddsAFileWithTheLabelInOneSave` *(new)* | fileless "a1"; label "Front, recto"; `file.choose(stub PNG)`; save → true; `updateArtifactCalls == 1`; row label "Front, recto", `fileID` non-empty; toasts `[.success "File attached"]` | AC-1.1, D-3, D-9 |
| T-2 | Swift | `anEditWithOnlyAFileOnlyIngests` *(new)* | fileless; only a file → `isDirty`; save → true; `updateArtifactCalls == 0`; row has the file | AC-1.2, AC-1.7 |
| T-3 | Swift | `anEditRefusedFileKeepsTheLabelAndARetryOnlyIngests` *(new)* | on a Source with one graph linking "a1" (set up as `sheetOnOneGraphShowsTheGroup` does): label changed, the graph's box unchecked, `ingest.invalid` → save false; row label saved; `file.reject != nil`; `!canSave`; clear the error, choose a good file → save true; `updateArtifactCalls == 1` across both | AC-1.3, AC-1.4, D-4 |
| T-4 | Swift | `anEditFileWithNoThumbnailWarns` *(new)* | `ingestArtifactFileThumbnailRefused = true` → toasts: warning "No preview…", then success "File attached" | D-9 |
| T-5 | Swift | `anEditFileThatDidNotAttachKeepsThePath` *(new)* | label changed; `artifacts.file_already_attached` → save false; `saveError == nil`; reject title `artifactFileNotAttachedTitle`, message ends with the edit body's sentence; `filePath` kept; `canSave` | AC-1.5, D-8 |
| T-6 | Swift | `theEditFileFieldFollowsTheArtifactsFile` *(new)* | fileless → `.choose`; with a file → `.kept("p24.jpg")`; `fileID` set and `file` nil → `.kept(ref)`; add mode → `.choose` | AC-2.1, AC-2.2, D-5 |
| T-7 | Swift | `thePlaceholderOpensTheSheetAtItsFile` *(new)* | `openAttach(to: "a1")` → `sheet?.opensAt == .file`, `sheet?.artifactID == "a1"`; damaged Artifact → `sheet == nil` | AC-3.1, AC-3.2, D-6 |
| T-8 | Swift | `IngestFileChoiceTests` `aFailureAfterTheCreateKeepsThePath` → `aFileThatDidNotAttachKeepsThePath` | `failNotAttached(body: "Already attached.")` → path and name kept; title as before; message == body | D-8 |

AC-1.6 and AC-1.8 are manual check lines: AC-1.8 is `IngestFileChoice` as `addModeDirtAndEnablement` already tests it; AC-1.6 needs a lost reply, which `FakeStore` has no knob for on `updateArtifact`.

Must stay green: everything `scripts/gate.sh` runs. Most likely to break: the add tests in `SourcePageModelTests` (`aRefusedFileKeepsTheCreatedArtifactAndARetryAttachesToIt`, `aFileFailureAfterTheCreateSaysTheArtifactWasAdded`, `anAddWithAFileWhoseCreateLostItsReplyNamesTheFileItLacks`, `aRetryWithNoChangeOnlyIngests`) after STEP-1.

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
6. At Wide, the sheet is the same width, centred (AF-W1). Compare each frame with S20-D1's board.

## 11. Risks and stop conditions

| Risk | Mitigation |
| --- | --- |
| Moving the ingest out of `saveCreate` changes an add path | STEP-1 changes no add test but the rename |
| The held effects are not applied when the update lands and the file fails | `attachFile` applies `held` before it rethrows, as today; T-3 checks the row's label |

**Stop and report if:**

- The add tests in § 8's "most likely to break" need more than the rename to pass after STEP-1.
- `updateArtifact`'s effects do not report `source_holdings` and the ingest's do, so merging changes what the page reloads: show the two effects lists.
- The board draws the File field anywhere but first in the left column, or draws a control § 6 macOS does not list.
- `PVInput(isReadOnly:)` cannot show a mono, read-only name inside `PVField` without a kit change.

## 12. Open questions

None.

## 13. PR

**Title:** S20-29 — The Artifact sheet adds a file to an Artifact that has none
**Body:** objective in one sentence; what shipped against each US; AC evidence; deviations from the plan; manual check; `Plan: docs/deployment-plan/spike-20/prs/S20-29-artifact-sheet-adds-file.md`.
