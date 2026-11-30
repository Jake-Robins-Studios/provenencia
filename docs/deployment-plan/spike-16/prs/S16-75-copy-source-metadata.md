# S16-75 — Copy Source edits each metadata value

**Status:** Landed in [#1049](https://github.com/Jake-Robins-Studios/provenencia/pull/1049) (2026-11-30)
**Landed:** As planned, except: the version is 0.59.0 (`main` was already at 0.58.0); S15-41 had landed, so the one reply apply step `rowsState` rides is its `copySettled`; `MetadataDraftHost.rereadRows` returns at once when the host has no `annotate`; `set`'s refused-value path re-reads the owed rows when the state is still not `idle` (the refusal itself marks `failed` first); `FakeStore.listMetadataFieldsError` was added so a test can fail the fields list.
**Spike / slice:** Spike 16 · Slice 8a — The Add and Copy Source sheets
**Map row:** [`../deployment-plan.md`](../deployment-plan.md#pr-map)
**Brief:** [S16-D17](../design/archive/S16-D17-copy-source-metadata.md), board agreed 2026-11-30
**Board:** [Claude Design — Source Detail](https://claude.ai/artifact/443NPNYmGErAmxgV1fBsFK), page *Dialogs*, section "Copy Source" (frames `cm-1a` / `cm-1b` on open Regular / Wide, `cm-2` reading the board, `cm-3` editing a value, `cm-4` after edits, `cm-5` type changed to Book (and dimmed while it reads), `cm-7` the read failed, `cm-8` Copy with text open, `cm-cancel` Cancel after edits, `cs-3` an original with less, `cm-9` nothing to copy), drawn by the board's `Source.dc.html` near "S16-D17"; read it with the Artifact tool's `read` and a `path`. §6 macOS describes each frame in words, so the implementer does not need to open it. Where the board and this plan differ, the plan wins: frame `cm-3` draws the row edit as a one-line input; the app's row edit is `MetadataBoardView`'s own, unchanged
**Depends on:** S16-74 (landed [#1038](https://github.com/Jake-Robins-Studios/provenencia/pull/1038)), S16-77 (landed [#1042](https://github.com/Jake-Robins-Studios/provenencia/pull/1042)), S16-D17
**Blocks:** —
**Branch:** `s16-75-copy-source-metadata`
**Version bump:** minor, 0.57.0 → 0.58.0 (or the next minor after `main`'s `VERSION` when you rebase) — `CopySourceRequest` replaces `copy_metadata` with a `MetadataDraft`, and a copy without a draft now always carries the original's metadata ([`docs/versioning.md`](../../../versioning.md)); `VERSION`, `core/version.go`, and all four `MARKETING_VERSION` lines in `macos/Provenencia.xcodeproj/project.pbxproj`
**Skills to load:** [`add-ffi-handler`](../../../../.agents/skills/add-ffi-handler/SKILL.md), [`add-ui-component`](../../../../.agents/skills/add-ui-component/SKILL.md), [`add-localized-string`](../../../../.agents/skills/add-localized-string/SKILL.md), [`add-swift-test`](../../../../.agents/skills/add-swift-test/SKILL.md)
**Rules that bind:** `.cursor/rules/go-tests.mdc` (table tests), `.cursor/rules/ffi-handlers.mdc`, `.cursor/rules/swift-tests.mdc` (FakeStore re-implements no engine rule), `.cursor/rules/versioning.mdc`
**Context:** map scope entry [S16-75](../deployment-plan.md#s16-75--copy-source-edits-each-metadata-value); working rules "(Batch 8) The Copy request carries values, not ticks", "(Batch 8) Swift carries the marks it reads", "(Batch 8) A copy's metadata is the original's, with the sheet's draft laid over it", "(Batch 8) The engine lays out the Copy sheet's board"; Spike 15 rule "Boards flag needed fields; the engine decides the rows"; bar 46; the S16-74 and S16-77 plans' **Landed** notes; [`docs/source-layer-data-model.md` § 4.2](../../../source-layer-data-model.md#42-copy-source)
**Runs on:** macOS with Xcode, `protoc`, `protoc-gen-go` and `protoc-gen-swift` (STEP-2 regenerates both languages, and its Swift half must build in the same step). STEP-1 runs anywhere with Go
**Planned:** 2026-11-30 against `main` @ `93de409`
**Review:** [`S16-75-copy-source-metadata.review.md`](S16-75-copy-source-metadata.review.md) — Fits with changes — Ready with changes, two rounds; every blocker Fixed; the board agreed 2026-11-30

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

Copy Source shows the original's metadata as a board, each value editable, in place of the Metadata tick. The board is the copy's: it follows the Type the sheet shows, so a type change keeps every value and swaps the empty suggestions for the new type's (user, 2026-11-26). The copy takes the original's metadata with the sheet's edits laid over it, through the overlay the board reads with (S16-77), so the copy's board is the board the sheet showed.

**Why now.** User request (2026-11-26), Batch 8, the last PR of slice 8a. S16-74 put the shared Source fields on the Copy sheet, and S16-77 gave the engine the new-Source board read and the overlay this PR's first caller needs.

**What stays.** The Source fields, Clear date, the Credibility tick, the Artifact checklist, and what Copy does with them. The Artifact, graph and Citation boards and the Source page read and write as today. The Add Source sheet has no metadata.

## 2. User stories

**US-1.** As a researcher copying a Source, I see its metadata as a board I can edit before the copy is made, so that a sibling Source starts with the right values.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-1.1 | Copy… on a Newspaper item with Published in "Medicine Hat News", Page "3", Column "2", Place of publication dismissed | The Metadata field shows Published in, Page and Column in that order, then Newspaper item's other empty suggestions; Place of publication is not on it; Credibility is the only tick |
| AC-1.2 | AC-1.1, Page edited to "7", Column cleared, Copy | The copy's board shows Page "7", Column as an empty suggestion and no Column value, Published in "Medicine Hat News"; Place of publication stays dismissed; the original still holds Page "3" and Column "2" |
| AC-1.3 | AC-1.1, nothing on the board touched, Copy | The request carries no draft; the copy's board equals the original's |
| AC-1.4 | Board read still running | The Metadata field shows "Reading the original's metadata"; the Source fields are editable; Copy is disabled |
| AC-1.5 | Board read fails (the original deleted meanwhile → `sourcemetadata.invalid`) | The board's place shows "The metadata could not be read." with the brief's message, not "This metadata change can't be saved."; Copy is disabled; Read again reads it again |
| AC-1.6 | Copy with text typed in a suggestion and not confirmed | Nothing is written; the Callout says "Finish the open field first: save its value or clear it."; the body scrolls to the top |
| AC-1.7 | Copy with a value the engine refuses (`sourcemetadata.invalid` naming its field) | The row opens in edit with its error under it; no Callout; nothing is written |
| AC-1.8 | A board edit, then Cancel | The kit's discard confirm asks first |

**US-2.** As a researcher changing the copy's type, I keep every value I have, and the board suggests the new type's fields.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-2.1 | AC-1.1 with Page "7" and Column cleared (AC-1.2's edits), Type → Book | The board is read again with type Book, the original as seed and the board's current draft; Published in, Page "7" stay as saved rows in their order; Book's suggestions are the empty rows, Author marked needed (Publisher sits in an optional group of Book's formats, so it is suggested, not needed); Column (no value, not suggested by Book) is gone; Place of publication stays dismissed. A value whose field Book does not suggest (Column "2" left in place) stays a saved row |
| AC-2.2 | AC-2.1, Type → Newspaper item again, Page put back to "3" and Column to "2" | The board equals the opening board; Copy sends no draft |
| AC-2.3 | Type changed twice before the first read returns | Only the second read's rows show |
| AC-2.4 | A value set on the board while a type change's read runs | The value is on the board after the read; the rows are the new type's |
| AC-2.5 | A type change while the opening read runs | The board opens with the new type's rows; nothing changed is reported |
| AC-2.6 | The read after a type change fails | The failure shows in the board's place; Read again reads with the current type and keeps every edit |

## 3. Scope

| In | Covered by |
| --- | --- |
| `CopySourceRequest.metadata` *(new)* replaces `copy_metadata`; the engine lays it over the original's metadata (CM-8) | STEP-1, STEP-2, AC-1.2, AC-1.3 |
| The Swift store's new-Source board read and the annotator's new-Source mode | STEP-3, AC-1.1, AC-2.1 |
| A draft host's rows replaced by a re-read, its baseline kept | STEP-4, AC-2.1 – AC-2.4 |
| The Copy sheet reads, hosts and sends the board; type change; load and failure (CM-1 – CM-7) | STEP-5, STEP-6, AC-1.1 – AC-1.8, AC-2.1 – AC-2.6 |
| Copy that does not name a save refusal (CM-6, CM-7) | STEP-6, AC-1.4, AC-1.5 |
| Wide: the same dialog, centered (CM-W1) | STEP-6, §10 |

| Out | Home |
| --- | --- |
| Unknown and Supplied control on a board row | S15-41 |
| The Source date's mark | S15-42 |
| Metadata on Add Source | not planned (not asked for) |
| Re-reading the board when the date changes (requirements read against the date at the last read) | not planned (map fan-out: open and type change only) |
| A host whose field list follows the session (`MetadataDraftHost.fields` stays a `let`) | not planned |
| The Artifact sheet's and graph form's board on type change | not planned (their types do not change on the sheet) |

## 4. Current state

| Area | Where | Today |
| --- | --- | --- |
| Copy request | `api/proto/engine.proto` `CopySourceRequest` | `bool copy_metadata = 7`; no draft field; reserved `6, 10` |
| Copy handler | `api/ffi/handlers/sources.go` `CopySource` | Sends `Metadata: req.GetCopyMetadata()` and no `MetadataDraft` |
| Copy composer | `core/database/sourcecopy/sourcecopy.go` `CopyInput`, `apply`, `Copy` | `Metadata bool` clears the metadata when false; a draft with `Metadata` false is `sources.ErrInvalid`; `Copy` overlays only when `Metadata` |
| Overlay | `core/database/sourcemetadata/sourcemetadata.go` `OverlayTx` | Right as is: nil over is the base |
| New-Source board | `core/database/sourcemetadata/sourcemetadata.go` `NewSource`, `ListDraftWorkspace`; `api/ffi/handlers/metadata.go` `GetDraftMetadataBoard` | Right as is (S16-77); no Swift caller |
| Draft parse | `api/ffi/handlers/metadata.go` `parseDraft` | Right as is; the copy handler does not call it |
| Swift store | `macos/App/Platform/GenealogyStore.swift` `getDraftMetadataBoard(projectDir:parents:level:owner:metadata:)`, `copySource(projectDir:userID:sourceID:fields:copyMetadata:copyCredibility:artifactIDs:)` | The board read cannot send fields 7 – 10; the copy sends a bool |
| Store conformers | `macos/App/Platform/GoStore.swift`, `macos/App/Platform/FakeStore.swift` (`draftBoardKey`, `draftMetadataBoardCalls`, `copySource`), `macos/ProvenenciaTests/OnboardingModelTests.swift` `ThrowingStore` | Same two signatures |
| Annotator | `macos/App/Features/MetadataBoard/MetadataDraftHost.swift` `GenealogyStore.draftBoardAnnotator(projectDir:level:owner:parents:)` | No new-Source mode |
| Draft host | `macos/App/Features/MetadataBoard/MetadataDraftHost.swift` `MetadataDraftHost` `reread(_:_:)`, `currentReply(_:_:)`, `copyRequirements(_:)` | Every current reply copies requirements only (S15-41, Planned, renames that copy `copySettled`); nothing replaces the rows while keeping `opened` |
| Board model | `macos/App/Features/MetadataBoard/MetadataBoardModel.swift` `markSaved(_:on:)`, `resetDrafts()` | `markSaved`'s comment says every replacement of a draft host's rows goes through it, and it moves the baseline |
| Copy sheet model | `macos/App/Features/Sources/SourceCopyModel.swift` `SourceCopyChoices.includeMetadata`, `SourceCopyModel.metadataAvailable`, `copy()` | Metadata is a tick; no board, no fields list |
| Copy sheet view | `macos/App/Features/Sources/SourceCopyDialog.swift` `SourceCopyForm.partCheckboxes` | Draws the Metadata `PVCopyPartTick` |
| Labelled draft board | `macos/App/Features/MetadataBoard/DraftMetadataBoardField.swift` `DraftMetadataBoardField` | Draws `PVField(label:) { MetadataBoardView }` with no load state |
| Guidance | `docs/macos-client-patterns.md` "A draft board re-reads its requirements"; `.cursor/rules/macos-client.mdc` (draft host parity through `draft_board_scenarios.json`) | Say a re-read copies requirements only |
| Openers | `macos/App/Features/Sources/SourcesModel.swift` `openCopy(_:)`, `SourcePageModel.swift` `openCopy()` | Right as is: both build `SourceCopyModel(original:session:userID:store:)` |
| Fields list | `macos/App/Features/Workspace/Session/PlaceRegistry.swift`; `WorkspaceSession.readyValue(_:)` | The Sources list place does not warm `.metadataFieldsList`; the Source page does; `readyValue` awaits a warmed key and is nil on failure |
| Strings | `macos/App/Platform/L10n.swift` `L10n.Sources.copySourceMetadata`, `copySourceMetadataHint` | The tick's label and hint |
| Tests | `core/database/sourcecopy/sourcecopy_test.go` `TestCopy` (`allParts` sets `Metadata: true`; "nothing chosen" asserts no `source_metadata` and no `source_metadata_layout` rows; the two `copyArtifactMetadata` cases), `TestCopyMetadataDraft` (`in.Metadata = true` in "no draft", "a repeated layout row", "the board the sheet read" and the draft subtests; "metadata off", "metadata off with a draft"); `api/ffi/handlers/sources_test.go` `TestCopySource` and `notPublicDatedCopyRequest` (`CopyMetadata: true`); `macos/ProvenenciaTests/SourceCopyModelTests.swift`; `MetadataDraftHostTests.swift`; `EvidenceGraphStoreTests.swift` (three `copyMetadata: false` calls) | Pin the tick |

**Precedent.** The Artifact sheet's add mode (`ArtifactSheetModel` `.create(entries:)`, S15-74 [#1031](https://github.com/Jake-Robins-Studios/provenencia/pull/1031)): a `MetadataDraftHost` and `MetadataBoardModel` owned by the sheet's model, `host.annotate = store.draftBoardAnnotator(…)`, the form drawing `DraftMetadataBoardField`, and its Save (D-9). Do not copy its `SourcePageContext` reads: the Sources list has no page context. `CitationComposerModel.warmCatalogHandles()` is the precedent for warming `.metadataFieldsList` and awaiting it with `session.readyValue(_:)`. S16-77's `CopyInput.MetadataDraft` and `TestCopyMetadataDraft` are the engine half this PR finishes.

## 5. Decisions

| ID | Decision | Why | Rejected |
| --- | --- | --- | --- |
| D-1 | **`CopySourceRequest` gains `MetadataDraft metadata = 15`; field 7 and `"copy_metadata"` are reserved.** Absent: the original's metadata as stored. Present: laid over it (an empty draft clears every value) | Working rule "The Copy request carries values, not ticks" | Keeping the bool beside the draft — two ways to say "no metadata" |
| D-2 | **A copy always carries the original's metadata, with the draft over it.** `CopyInput.Metadata` goes; `Copy` calls `OverlayTx` every time; `apply` no longer touches metadata | Working rule "A copy's metadata is the original's, with the sheet's draft laid over it"; the tick is gone, and clearing values is how a researcher leaves them out | Metadata-off as an empty draft sent by Swift — Swift would decide what the original's layout does |
| D-3 | **The Swift store's `getDraftMetadataBoard` takes `newSource: CatalogNewSource?` *(new parameter)*; `draftBoardAnnotator` takes `newSource: @escaping @MainActor () -> CatalogNewSource? = { nil }`**, read at each call like `owner` | One RPC, one store method, one annotator builder (the S15-39 plan names the Copy board's one call) | A second store method for level `source` — two Swift paths onto one RPC |
| D-4 | **Every Copy board read goes through one annotator**, built once in `init` from `store.draftBoardAnnotator(projectDir:level: .source, owner: { nil }, parents: [], newSource: { [weak self] in self?.newSource })`: the opening read calls it with nil; the host's re-reads (each edit, and a type change's `rereadRows`) call it with the draft. `newSource` sends the sheet's current type, the original as seed, and `choices.draft.sent`'s date and mark | One closure decides what the sheet sends; the engine lays out every row (Spike 15 rule) | The model calling `store.getDraftMetadataBoard` itself beside the annotator |
| D-5 | **A draft host has one reply path, and a re-read can be told to bring rows.** `MetadataDraftHost.rowsState` *(new, `private(set)`, observed)*: `idle`, `due`, `failed(String)`. `rereadRows()` *(new)* sets `due` and calls the existing `reread(bumpGeneration(), draft)`. The one place a current reply is applied (`copyRequirements`, `copySettled` after S15-41) replaces `entries` with the reply, sets `idle` and calls `onRowsReplaced` *(new closure)* while `due`, else copies as today; `opened` and `dismissed` stay. `currentReply` sets `failed(message)` when a current read throws while `due`. `set` re-reads while `due`: its `else if token != generation` becomes `else if token != generation \|\| rowsState == .due`, and its refusal rethrow first runs `try? await reread(bumpGeneration(), draft)` while `due`. `markSaved` sets `idle`. A stale read leaves `due` for the next current reply; a write during the read brings the rows with its own reply, since its draft holds the write. `MetadataBoardModel.rereadRows(on:)` *(new)* sets `host.onRowsReplaced = { resetDrafts() }` once and calls `rereadRows()`, so the buffers reset when the rows land, as the Source page's type change resets its board | Working rule: "the host gains a way to replace its rows after a re-read while keeping the original's board as what 'changed' is measured from"; "the rows arrived" is decided in the apply step, not inferred from an await | A second read loop beside `reread`; a flag cleared when `rereadRows` returns (it can return before the rows land); `markSaved` (moves the baseline) |
| D-6 | **The type change is seen in `SourceCopyModel.choices`' `didSet`**: when `draft.sourceTypeID` differs from the old value and is not empty, the model re-reads: `board.rereadRows(on:)` when the phase holds a board, else it cancels `boardTask` and opens again; after each await the opening task returns without touching `phase` when `Task.isCancelled` (the fake's hold ignores cancellation). `didSet` does not run in `init`; the opening read reads the prefill's type | The model owns the rule and a test drives it without the view | The form's `.onChange(of:)` — the rule would live in the view |
| D-7 | **The board opens in one task.** `init` warms `session.query(.metadataFieldsList(project:))` and starts `boardTask`: the opening read, then `await session.readyValue(.metadataFieldsList(project:))`; with both, it builds the host (`annotate` set) and the board. A nil fields value fails like a failed read | `MetadataDraftHost.fields` is fixed at init and the Sources list does not warm the list; `CitationComposerModel.warmCatalogHandles()` is the precedent | A view `.onChange` that tells the model the list arrived; a host built with no fields |
| D-8 | **One board phase, plus the host's rows state.** `SourceCopyModel.BoardPhase` *(new)*: `opening`, `ready(MetadataBoardModel)`, `failed(String)` (the opening read or the fields list failed). `board`, `boardLoadState` and `isReadingBoard` are computed: `opening` → `.loading`; `failed` → `.failed` with `copySourceMetadataLoadErrorMessage`; `ready` → from the host's `rowsState` (`due`: `.ready` and `isReadingBoard`; `failed`: `.failed`, the board kept; `idle`: `.ready`). `canCopy` also needs `.ready` and not `isReadingBoard`. `readBoardAgain()` opens again from `failed` and calls `rereadRows` when the host's rows state failed | CM-5 – CM-7; a board read that fails is `sourcemetadata.invalid`, whose mapped copy says a change can't be saved, which the researcher did not try | Loose flags in the model (impossible combinations); `L10n.Errors.message(for:)` for the board's failure |
| D-9 | **Copy sends `host.draft`**; `isDirty` is `!choices.hasSameChoices(as: prefill) \|\| (board?.hasUnsavedChanges ?? false)`. Before the write, `board.unconfirmedInputMessage` stops it into `copyError` with `scroll.toTop()`; after a failure, `board.showRefusal(error)` true leaves `copyError` nil | The Artifact sheet's add Save, the precedent | — |
| D-10 | **The board's label is `L10n.Sources.copySourceMetadata`** (Strings) and its accessibility prefix `sources.copy.metadata`, the tick's old id. `DraftMetadataBoardField` takes `board: MetadataBoardModel?` and gains `loadState: PVFormLoadState = .ready`, its loading text, error title, error message and `onReadAgain` (defaults empty and `{}` for the other sheets); it draws the board only when `board` is non-nil and the state `.ready`; the load area is not `compact` and takes the field's own `accessibilityIdentifierPrefix` (ids `.loading`, `.loadError`, `.readAgain`); it draws `PVField { PVFormLoadArea { MetadataBoardView } }`, as the Artifact sheet's graph links do (`ArtifactSheet.swift`); the Artifact sheet and graph form keep the default | One labelled draft board for every sheet; the label shows in every state | Building `MetadataBoardView` in the Copy form (a third board host) |
| D-11 | **FakeStore records, it does not lay out.** A new-Source read answers `draftMetadataBoardEntries["new:<seedSourceID>:<sourceTypeID>/source"]`, a branch at the top of `draftBoardKey`; tests hold a read with the existing `draftMetadataBoardHold`; `copySource` records a `CopySourceCall` and copies the original's rows as today | `.cursor/rules/swift-tests.mdc`; the engine's overlay is pinned by Go tests | A fake overlay |
| D-13 | **The Copy sheet is two equal columns** (user, 2026-11-30): `PVFormColumns` with no `rightWidth`, at `SourceOwnerForm.dialogWidth` (880 pt), the Source fields left and the board, Credibility and the Artifact checklist right; the save Callout is `PVFormColumns`' own, across the top. `SourceFields.dialogWidth` stays Add Source's | The Artifact sheet and Evidence graph form shape; the board needs a column of its own | A 560 pt single column (the first agreed frames) |

**Rules this plan bends.** None.

## 6. Design

### Codebase fit

| New *(this PR adds)* | Kind | Closest existing | Why not reuse or extend it |
| --- | --- | --- | --- |
| `CopySourceRequest.metadata` *(new field 15)* | proto field | `CreateArtifactRequest.metadata` (field 9) | Same type and absent rule; reused as the shape |
| `CatalogNewSource` *(new)*: `sourceTypeID: String`, `seedSourceID: String`, `date: CatalogDateValueInput?`, `dateMark: CatalogValueMark?`, `Sendable, Equatable`, in `GenealogyStore.swift` beside `CatalogMetadataDraft` | type | `CatalogSourceFieldsInput` | That is a create's whole head (title, Private); this mirrors `sourcemetadata.NewSource` |
| `getDraftMetadataBoard(projectDir:parents:level:owner:newSource:metadata:)` | store parameter | the same method | Extended, not added (D-3) |
| `draftBoardAnnotator(projectDir:level:owner:parents:newSource:)` | func parameter | the same builder | Extended (D-3) |
| `MetadataDraftHost.rereadRows()`, `rowsState`, `onRowsReplaced` *(new)* | func, state, closure | `reread(_:_:)`, `markSaved(_:)` | Rides `reread`; only the reply's apply step, `currentReply`'s failure and `set`'s re-read condition learn the state (D-5) |
| `MetadataBoardModel.rereadRows(on:)` *(new)* | func | `markSaved(_:on:)` | `markSaved` moves the baseline; this keeps it and resets buffers as `resetDrafts` does |
| `SourceCopyModel.BoardPhase` and `phase`, `board`, `boardLoadState`, `isReadingBoard`, `boardTask`, `readBoardAgain()`, `newSource` *(new members)* | members | `ArtifactSheetModel` `host`, `board`, `linkLoadTask`; `CitationComposerModel.Phase` | One phase enum, as the composer keeps its phase |
| `DraftMetadataBoardField` `loadState`, its copy and `onReadAgain` *(new parameters)* | component parameters | `PVField` › `PVFormLoadArea` in `ArtifactSheet` graph links | Extended so the one labelled board shows its read (D-10) |
| `L10n.Sources.copySourceMetadataLoading`, `copySourceMetadataLoadErrorTitle`, `copySourceMetadataLoadErrorMessage` *(new)* | key | `copySourceLoading`, `copySourceLoadErrorTitle`, `copySourceLoadErrorMessage(_:)` | Those name the parts and Artifacts read; the message takes no mapped error (D-8) |
| `FakeStore.CopySourceCall` *(new)* {`fields`, `metadata`, `copyCredibility`, `artifactIDs`}; `copySourceCalls: [CopySourceCall]` | test helper | `FakeStore.CopySourceTypeCall` | The recorded-call shape; its three readers (the `copySourceCalls.last` reads in `SourceCopyModelTests.swift`) move to `.fields` in STEP-2 |

**Builds on.** S16-77's `NewSource` read and `OverlayTx`; S15-74's annotator and draft host; the Artifact sheet's add mode and its `PVFormColumns` at `SourceOwnerForm.dialogWidth`; `PVFormLoadArea`; `DraftMetadataBoardField`.
**Deletes.** `CopyInput.Metadata` and `apply`'s metadata branch with its `ErrInvalid`; every `Metadata: true` / `in.Metadata = true` in `sourcecopy_test.go`; `TestCopyMetadataDraft` "metadata off" and "metadata off with a draft"; `copyArtifactMetadata`'s `metadataTick` parameter and its second case ("artifact metadata travels without the Metadata tick"); `copy_metadata` and Swift's `copyMetadata:` (store, GoStore, FakeStore, `ThrowingStore`, `EvidenceGraphStoreTests`); `SourceCopyChoices.includeMetadata`, `SourceCopyModel.metadataAvailable`, the Metadata `PVCopyPartTick`; `SourceCopyForm`'s own save `PVCallout` (`PVFormColumns` draws it); `L10n.Sources.copySourceMetadataHint` and `sources.copy.metadataHint` in `Localizable.xcstrings`; the `SourceCopyModelTests` lines that read `includeMetadata` or `metadataAvailable`.
**Next adds.** S15-41's marks control reaches this board with the others; its `copySettled` is the one apply step `rowsState` rides, in either landing order. A sheet whose owner type changes elsewhere calls `board.rereadRows(on:)`.

### Reach

| New path or state | Destination | Checked: resets on the new id · handles a missing referent · shows the state |
| --- | --- | --- |
| First Swift caller of level `source` new-Source mode | `GetDraftMetadataBoard` | A deleted original or type → `sourcemetadata.invalid` → the board's own failure (AC-1.5) |
| The Sources list opens a board with no `SourcePageContext` | `SourceCopyModel` | Fields warmed and awaited by the board task (D-7); the board shows loading until both are in |
| A draft host's rows replaced mid-session | `MetadataBoardModel` buffers, the add row | `resetDrafts()` drops buffers of rows gone and frees a picked field the rows now hold (`takenFieldLabel`), as on a Source page type change |
| A copy with no draft now carries metadata | `sourcecopy.Copy` | Old clients sending `copy_metadata = false` get the original's metadata; no shipped client sends it after this PR |

### Scale

At the map's Scale (60 values on the original): one `GetDraftMetadataBoard` on open and one per type change, each one `ListDraftWorkspace` over one seed; each board edit re-reads once, as every draft host does. The copy is one `writes.Run`, as today. Nothing is invalidated beyond what `copy_source` invalidates today.

### Edges

- **Assumptions.** `MetadataDraftHost.draft` compares `entries` with `opened` by saved values and suggestion ids only, so a re-read of rows under another type gives a non-nil draft and one back gives nil (T-6, T-10). While `rowsState` is `due`, the current reply's rows are the board; otherwise requirements copy by field id as today (T-6, and the existing host tests unchanged). No Swift rule mirrors the engine here (the rows are the reply), so `draft_board_scenarios.json` gains no scenario.
- **Neighbors.** A value whose field the new type does not suggest stays a saved row; an empty row of the old type the new type does not suggest leaves; a dismissed suggestion stays out under every type, since the draft lists it (T-6). A cleared value of a suggested field stays as an empty suggestion (`isEmptyRow`), as on every draft board.
- **Narrow column.** The Source fields move from a 560 pt sheet to a column of about 400 pt; the date form's Kind and Qualifier wrap onto two rows below about 440 pt (S16-D20's composer note), as the condensed form already does in narrow hosts. Add Source is unchanged.
- **Removed inputs.** Clearing every value sends a draft with no values: the copy holds none, and the original's dismissed layout rows still come (T-2). A text typed in a row being edited when the type changes is dropped by `resetDrafts()`, as on the Source page.
- **Concurrency.** A write during `rereadRows` makes its read stale; the write's own current reply brings the rows (T-7); a second type change makes the first stale (T-8, T-13); a type change during the opening read cancels it and opens again (T-12).
- **Real data.** None — no seeded rule changes; T-5 runs the seeded Newspaper item and Book types.
- **Untrusted size.** None — the board is the engine's reply for the app's own catalog.

### Schema

None — no catalog change.

### Go core

| Package | Change |
| --- | --- |
| `core/database/sourcecopy` | `CopyInput.Metadata` deleted; `MetadataDraft *sourcemetadata.Draft` documented as "laid over the original's metadata; nil: the original's as stored". `apply` keeps the head, credibility and Artifacts only. `Copy` sets `d.Metadata, err = sourcemetadata.OverlayTx(tx.Tx, d.Metadata, in.MetadataDraft)` every time. Package doc: metadata is always the original's with the sheet's draft over it |

Errors: a draft `sourcemetadata` refuses is its `ErrInvalid`, as today.

### FFI

`api/proto/engine.proto` `CopySourceRequest`:

```proto
reserved 6, 7, 10;
reserved "copy_description", "copy_date", "copy_metadata";
// Laid over the original's metadata (absent: the original's as stored; an
// empty one clears every value).
MetadataDraft metadata = 15;
```

Handler `api/ffi/handlers/sources.go` `CopySource`: `draft, err := parseDraft(req.GetMetadata())` before `withProjectCatalog`; `MetadataDraft: draft`. Regenerate with `./scripts/generate-proto.sh`.

### macOS

| Building block | Component | Home | Notes |
| --- | --- | --- | --- |
| Copy Source dialog | snowflake | `macos/App/Features/Sources/SourceCopyDialog.swift` `SourceCopyForm` | D-13. `PVFormColumns(saveError: model.copyError.map(L10n.Sources.copySourceSaveErrorMessage), saveErrorTitle: copySourceSaveErrorTitle, saveErrorIdentifier: "sources.copy.error")`; left: `SourceFields`; right: the Metadata field, `PVDivider`, "Copy from the original" with Credibility, the Artifact checklist (CM-1). The modifier's `width:` becomes `SourceOwnerForm.dialogWidth` |
| Metadata field | `DraftMetadataBoardField` with a load state | `macos/App/Features/MetadataBoard/DraftMetadataBoardField.swift` | `DraftMetadataBoardField(label: copySourceMetadata, board: model.board, loadState: model.boardLoadState, loadingText: copySourceMetadataLoading, errorTitle: copySourceMetadataLoadErrorTitle, errorMessage: { _ in L10n.string(copySourceMetadataLoadErrorMessage) }, onReadAgain: model.readBoardAgain, accessibilityIdentifierPrefix: "sources.copy.metadata")` with `.disabled(model.isReadingBoard \|\| model.isSaving)` on the board; `board` is optional while loading or failed with none. The label shows in every state; the board's needed and used marks come with it |
| Credibility tick | `PVCopyPartTick` | as today | Alone under the heading |
| Clear confirm | — | — | None: `DraftMetadataBoardField` clears with no confirm |

States: loading (AC-1.4), failed (AC-1.5, AC-2.6), re-reading (board disabled, CM-5), an empty board (only Add field, `cm-9`). Wide: the same 880 pt sheet, centered (CM-W1). Keyboard and VoiceOver: the board's, unchanged; Tab runs the left column, then the right.

Frames, in words (the board as agreed 2026-11-30):

| Frame | What it shows |
| --- | --- |
| `cm-1a` / `cm-1b` | An 880 pt sheet in two equal columns, centred at Wide; the subtitle and buttons as S16-D16. Left: the Source fields filled from the original. Right: the Field "Metadata" with the board: Published in (saved, needed), Page "3", Column "2", in the original's order; then Newspaper item's other empty suggestions, Place of publication not among them; then Add field; under it a divider, "Copy from the original", Credibility ticked, the Artifact checklist with both Artifacts ticked |
| `cm-2` | Under the Metadata label, the kit's form loading state, "Reading the original's metadata"; the Source fields filled and editable; Copy disabled |
| `cm-3` | Page in edit with "7" typed, as the board edits a row |
| `cm-4` | Page "7"; Column cleared with no confirm, back as an empty suggestion; Edition "Evening" added through Add field, the last saved row |
| `cm-5` | Type Book: Published in, Page and Edition stay saved in order, Published in with no needed mark; Book's empty suggestions, Author needed (no dismiss); Column gone; Place of publication stays dismissed. While it reads: the board as it was, dimmed and not editable; no progress control; Copy disabled |
| `cm-7` | Under the Metadata label, the retry Callout "The metadata could not be read." · "The original or the chosen type may have changed. Your entries are kept. Try reading it again." · Read again; Copy disabled |
| `cm-8` | "Ev" typed in Author and not confirmed, Copy pressed: the danger Callout across the top over both columns, "Finish the open field first: save its value or clear it.", the body scrolled to it |
| `cm-cancel` | Cancel after board edits: the kit's discard confirm, "Your changes are not kept. No copy has been made."; with nothing changed, Cancel closes at once |
| `cs-3` | An original with no date, no description, no credibility, not private: the date form empty with no Clear date; Credibility disabled with "None on this Source" (the right column) |
| `cm-9` | An original with no metadata, of a type with no suggestions: the Metadata field holds only Add field |

### Strings

L10n keys *(new)* in `L10n.Sources`:

| Key | Value |
| --- | --- |
| `copySourceMetadataLoading` (`sources.copy.metadataLoading`) | "Reading the original's metadata" |
| `copySourceMetadataLoadErrorTitle` (`sources.copy.metadataLoadErrorTitle`) | "The metadata could not be read." |
| `copySourceMetadataLoadErrorMessage` (`sources.copy.metadataLoadErrorMessage`) | "The original or the chosen type may have changed. Your entries are kept. Try reading it again." |

Changed: `copySourceMetadata`'s comment → "Label of the Copy Source metadata board". Removed: `copySourceMetadataHint`. Old-scope copy: `copySourceLoading` ("Reading the original's parts and Artifacts") stays true; the sweep checks no string still calls metadata a tick.

## 7. Steps

**STEP-1 — A copy always lays its draft over the original's metadata (Go)**
Files: `core/database/sourcecopy/sourcecopy.go`, `sourcecopy_test.go`, `api/ffi/handlers/sources.go`.
Do: D-2. The handler drops `Metadata:` (no draft yet; STEP-2 sends it; until then a copy always carries the original's metadata, which is harmless between steps). Tests: §8 T-1, T-2; the Deletes' Go tests. Rule for an existing test that asserted a copy with no metadata: it now asserts the copy's metadata and layout equal the original's ("nothing chosen" keeps its zero counts for credibility and Artifacts and moves `source_metadata` and `source_metadata_layout` to an equality with the original); `copyArtifactMetadata` loses its parameter and runs once.
Check: `CGO_ENABLED=1 go test -tags fts5 ./core/database/sourcecopy/... ./api/ffi/handlers/...` passes.

**STEP-2 — The Copy request carries the draft (proto, handler, Swift store)**
Files: `api/proto/engine.proto`, generated `api/proto/engine/engine.pb.go` and `macos/App/Platform/Generated/engine.pb.swift`, `api/ffi/handlers/sources.go`, `sources_test.go`, `GenealogyStore.swift`, `GoStore.swift`, `FakeStore.swift`, `OnboardingModelTests.swift`, `EvidenceGraphStoreTests.swift`, `SourceCopyModel.swift`, `macos/ProvenenciaTests/SourceCopyModelTests.swift` (the `copySourceCalls.last` readers go through `.fields`). Skill: `add-ffi-handler`.
Do: D-1, D-11's `copySource` half. `copySource(projectDir:userID:sourceID:fields:metadata:copyCredibility:artifactIDs:)`, `metadata: CatalogMetadataDraft?`, replaces `copyMetadata:`; GoStore sets `req.metadata = Self.mapMetadataDraft(metadata)` when non-nil; doc comment says the metadata is always the original's with `metadata` laid over it. `SourceCopyModel.copy()` passes `metadata: nil` for now. `notPublicDatedCopyRequest` and `TestCopySource` drop `CopyMetadata`; T-3.
Check: `./scripts/generate-proto.sh`; the STEP-1 Go command; `xcodebuild build-for-testing -project macos/Provenencia.xcodeproj -scheme Provenencia` succeeds (the step edits test files).

**STEP-3 — The Swift store reads a new Source's board**
Files: `GenealogyStore.swift`, `GoStore.swift`, `FakeStore.swift`, `OnboardingModelTests.swift`, `MetadataDraftHost.swift` (`draftBoardAnnotator`), `CitationComposerModel+Metadata.swift`, `SourcePageContext.swift`, `MetadataDraftHostTests.swift` (T-4). GoStore's proto mapping has no unit test (`swift-tests.mdc`: no GoStore tests); §10 step 3 checks it.
Do: D-3, D-11's board half. GoStore sets `sourceTypeID`, `seedSourceID`, `date` (`mapDateValueToProto`) and `dateMark` (`.wire`) from `newSource`. The two direct callers pass `newSource: nil`. `draftMetadataBoardCalls` gains `newSource`.
Check: `xcodebuild test -only-testing:ProvenenciaTests/MetadataDraftHostTests` and T-4 pass.

**STEP-4 — A draft host's re-read can bring rows; the labelled board shows a read**
Files: `MetadataDraftHost.swift`, `MetadataBoardModel.swift`, `DraftMetadataBoardField.swift`, `MetadataDraftHostTests.swift`, `MetadataBoardModelTests.swift`. Skills: `add-swift-test`, `add-ui-component`.
Do: D-5, D-10's field half. `markSaved(_:on:)`'s comment says it is the path for rows a write stored, and `rereadRows(on:)` for rows a re-read brings.
Check: T-6 – T-9 pass.

**STEP-5 — The Copy sheet holds the board**
Files: `SourceCopyModel.swift`, `SourceCopyModelTests.swift`.
Do: D-4, D-6 – D-9; the Deletes' model lines.
Check: T-10 – T-17 pass; the existing `SourceCopyModelTests` pass with the tick lines removed.

**STEP-6 — The Copy sheet draws the board**
Files: `macos/App/Features/Sources/SourceCopyDialog.swift`, `macos/App/Platform/L10n.swift`, `macos/App/Resources/Localizable.xcstrings`. Skills: `add-ui-component`, `add-localized-string`.
Do: §6 macOS and Strings; the Metadata tick goes.
Check: the app builds; §10 steps 1 – 4 on a dev build.

**STEP-7 — Version**
Files: `VERSION`, `core/version.go`, `macos/Provenencia.xcodeproj/project.pbxproj` (four `MARKETING_VERSION` lines).
Do: the header's bump.
Check: `scripts/check-pr.sh` prints `check-pr: PASS`.

**STEP-8 — Docs**
Files: `docs/source-layer-data-model.md` § 4.2, `docs/macos-client-patterns.md` ("A draft board re-reads its requirements"), the `sourcecopy` package doc (STEP-1), `docs/deployment-plan/spike-16/completed.md`, `deployment-plan.md` (map row), this plan, `design/` (brief → `design/archive/`, `design/README.md`).
Do: § 4.2 moves metadata from "Copied, each only when chosen" to its own line: the original's values and layout with the sheet's draft laid over them by `OverlayTx` (no draft: verbatim). The patterns paragraph adds: a re-read asked for rows (`rereadRows`, a type change on the Copy sheet) takes the engine's rows and keeps the baseline and dismissals. Then the Definition of done.
Check: `python3 scripts/check-plan-docs.py` on the moved brief and this plan reports no errors.

Commits: one per behavior. The subject is one full imperative sentence that says what changed for the researcher, ending in a period, like the rest of `git log`. No WIP commits.

## 8. Tests

| ID | Layer | File · test | Case: input → expected | Covers |
| --- | --- | --- | --- | --- |
| T-1 | Go | `core/database/sourcecopy/sourcecopy_test.go` `TestCopyMetadataDraft` "no draft" (exists; drop its `in.Metadata = true`) | `MetadataDraft` nil → the copy's values and layout equal the original's | AC-1.3, D-2 |
| T-2 | Go | same, "an empty draft" *(new subtest)* | `&Draft{}` → no values; the original's dismissed layout row is on the copy | D-2, Edges |
| T-3 | Go | `api/ffi/handlers/sources_test.go` `TestCopySource` cases "lays the draft over the original" and "refuses a draft value" *(new)* | `reqFn`: `copySourceFixture`, then `SetMetadata` on `sourceA` with `page` "3" and `url` "https://example.org/a" (field ids by key, as `metadata_test.go` looks them up); request `metadata` {values: [`page` "7"]} → `after`: the copy's board holds `page` "7" and no `url` value; `sourceA` still holds both. Second case: `metadata` {values: [`url` "not a link"]} → `wantErrIs: sourcemetadata.ErrInvalid` | AC-1.2, AC-1.7, D-1 |
| T-4 | Swift | `macos/ProvenenciaTests/MetadataDraftHostTests.swift` `annotatorSendsNewSource` *(new)* | `draftBoardAnnotator(projectDir:level:owner:parents:newSource:)` with `newSource: { board }` → `FakeStore.draftMetadataBoardCalls.last` has that `newSource`, parents `[]`, owner nil; the default sends nil | D-3 |
| T-5 | Go | `api/ffi/handlers/metadata_test.go` `TestGetDraftMetadataBoardNewSource` subtest "a type change keeps the draft's values" *(new)* | Its own fixture: a Newspaper item with `published_in` "Medicine Hat News", `page` "3", `column` "2", `publication_place` dismissed; request type Book, seed that Source, draft values [`published_in` "Medicine Hat News", `page` "7"], layout [`published_in` 0, `page` 1] → entries with a value are exactly `published_in`, `page` "7" in that order; `author` and `publisher` present with no value, `author` needed; no `column` entry; no `publication_place` entry | AC-2.1, D-4 |
| T-6 | Swift | `MetadataDraftHostTests.swift` `rereadRowsKeepsBaselineAndDismissals` *(new)* | Opened rows A,B,C; dismiss C; `rereadRows` returns A,B,D → entries A,B,D; `draft` lists C dismissed and is non-nil; a later edit's re-read copies requirements only (rows unchanged); a `rereadRows` back to A,B with no value changed → `draft` lists only C dismissed | D-5, AC-2.2 |
| T-7 | Swift | same, `writeDuringRereadRowsBringsTheRows` *(new)* | Annotate held; `rereadRows`, then `set` a value during the read → the first reply is dropped; the set's current reply replaces the rows, holds the value, `rowsState == .idle`, `onRowsReplaced` ran once; the same with the set's value refused → the refusal throws and a re-read still brings the rows; the same with the set's read failing → `rowsState == .failed` | D-5, AC-2.4 |
| T-8 | Swift | same, `secondRereadRowsWins` *(new)* | Two `rereadRows` with the first reply held → only the second reply's rows show; `markSaved` while `due` → `idle` | D-5, AC-2.3 |
| T-9 | Swift | `MetadataBoardModelTests.swift` `rereadRowsResetsDrafts` *(new)* | A row in edit and an add row with a picked field the reply now holds → `editingFieldID` nil; the add row's `takenFieldLabel` set | D-5 |
| T-10 | Swift | `macos/ProvenenciaTests/SourceCopyModelTests.swift` `opensTheOriginalsBoard` *(new)* | Model opened, `boardTask` awaited → one `getDraftMetadataBoard` with level `.source`, `newSource` seed = original id, type = original's, `metadata` nil; `board.entries` are the reply's; phase `ready`; with the fields list failing → phase `failed` | AC-1.1, D-4, D-7 |
| T-11 | Swift | same, `boardLoadingAndFailureBlockCopy` *(new)* | Held read → `.loading`, `canCopy` false; `draftMetadataBoardError` = `sourcemetadata.invalid` → `.failed` with `copySourceMetadataLoadErrorMessage`'s text; `readBoardAgain()` with the error cleared → `.ready`; the same error on a type change's read → `.failed`, the host keeps Page "7", and `readBoardAgain()` reads with the new type and the draft holding Page "7"; after the failed read and no Read again, an edit's re-read copies requirements only | AC-1.4, AC-1.5, AC-2.6, D-8 |
| T-12 | Swift | same, `typeChangeReadsTheBoardAgain` *(new)* | Board ready, Page set to "7", type → Book → a call with type Book and the host's draft; `isReadingBoard` until the reply lands; entries are the Book reply with Page "7"; a board `save` of a suggestion held when the type changes → the rows still land and `isReadingBoard` ends; type changed during the opening read → only the second read builds the board | AC-2.1, AC-2.4, AC-2.5, D-6 |
| T-13 | Swift | same, `twoTypeChangesKeepTheLast` *(new)* | Type → Book, then → Website before the first returns → entries are Website's reply | AC-2.3 |
| T-14 | Swift | same, `copySendsTheBoardsDraft` *(new)* | Untouched → `copySourceCalls.last?.metadata == nil`; Page "7" → a draft with Page "7"; every value cleared → a draft with no values | AC-1.2, AC-1.3, D-9 |
| T-15 | Swift | same, `unconfirmedTextStopsCopy` *(new)* | `board.setTyped(true, fieldID: page)` then `copy()` → nil, no `copySource` call, `copyError` = `metadataFinishOpenField`'s text | AC-1.6 |
| T-16 | Swift | same, `refusedValueOpensItsRow` *(new)* | `copySourceError` = `sourcemetadata.invalid` naming Page → `copyError` nil; `board.editingFieldID` = Page | AC-1.7 |
| T-17 | Swift | same, `boardEditIsDirty` *(new)* | Page "7" → `isDirty`; put back to "3" → not dirty | AC-1.8 |

Must stay green: everything `scripts/check-pr.sh` runs. Most likely to break: `SourceCopyModelTests`, `MetadataDraftHostTests`, `MetadataDraftHostParityTests`, `TestCopy`, `TestCopySource`, the Artifact sheet and graph form tests that read `draftMetadataBoardCalls`.

## 9. Definition of done

```
- [ ] Every AC in §2 is true: test name or manual check line for each
- [ ] Every T-# in §8 exists and passes
- [ ] scripts/check-pr.sh prints check-pr: PASS (gofmt, go vet, go test, Xcode tests with no Swift warning, catalog and plan-doc checks)
- [ ] No Out line was implemented; no code outside §4 / §6 was refactored
- [ ] New user-facing copy is in L10n + Localizable.xcstrings; no stale strings left
- [ ] Sweep: `copy_metadata`, `copyMetadata`, `CopyMetadata`, `includeMetadata`, `metadataAvailable`, `copySourceMetadataHint`, `sources.copy.metadataHint` and `CopyInput.Metadata` `rg`'d across `.agents/`, `.cursor/rules/`, `docs/*.md`, `L10n.swift` and `macos/App/Resources/Localizable.xcstrings` with no hit left outside reserved lines; `scripts/check-guidance-names.py` passes (check-pr runs it)
- [ ] Every row of **Rules this plan bends** has the user's answer, and its rule is updated
- [ ] UI matches the brief inventory; no new kit primitive
- [ ] Version bump as the header says (VERSION, core/version.go, MARKETING_VERSION together)
- [ ] This plan: Status → Landed in #N (date); a Landed note lists every difference from the plan
- [ ] deployment-plan.md: map row status; completed.md: one short paragraph of what shipped
- [ ] Brief moved to design/archive/ and design/README.md updated
- [ ] Domain doc updated: docs/source-layer-data-model.md § 4.2 (metadata is the original's with the sheet's draft); docs/macos-client-patterns.md "A draft board re-reads its requirements" (a re-read asked for rows)
- [ ] PR description: what shipped, AC evidence, deviations, manual check
```

## 10. Manual check

1. Open a project with a Newspaper item Source "Medicine Hat News, 4 Jun 1912, p. 3": Published in "Medicine Hat News", Page "3", Column "2", Place of publication dismissed. Copy… from its page. See the Metadata field with those three values, Place of publication absent, and Credibility as the only tick (bar 46).
2. Edit Page to "7", clear Column, Copy. The copy's page shows Page "7", Column empty, Place of publication absent; the original still shows Page "3" and Column "2" (bar 46).
3. Copy… again from the Sources list's row menu. Clear Column, then change Type to Book: Published in and Page stay; Author and Publisher are empty, Author marked needed; Column is gone. Change back to Newspaper item: Column is back as an empty suggestion (bar 46).
4. Delete the type you would pick in another window while the sheet is open, then pick it: the board's failure reads "The metadata could not be read."; Read again after picking another type shows the board.
5. Widen the window past a 1600 pt pane: the two-column sheet is the same, centered.

## 11. Risks and stop conditions

| Risk | Mitigation |
| --- | --- |
| S15-41 or S15-73 (Planned) land first and change `MetadataBoardModel`, `MetadataDraftHost` or `DraftMetadataBoardField` | Either order works: `rowsState` lives in the one reply apply step, whatever it is named; S15-41's `onClear` → `onConfirm` is passed through `DraftMetadataBoardField` unchanged |
| `didSet` on an `@Observable` stored property does not fire for nested writes through a binding | T-12 drives it through `model.choices.draft.sourceTypeID = …`, as the binding writes |
| Old clients send `copy_metadata = false` | None ship after this PR (minor bump) |

**Stop and report if:**

- `GetDraftMetadataBoard` refuses a new-Source read with a seed, a type and no draft (S16-77 changed).
- `.disabled` on the board inside `DraftMetadataBoardField` does not stop its rows' edits.
- The Source fields do not fit the left column at 880 pt (a control clipped or a row that does not wrap), or the board asks for a control this plan does not name.
- Any test outside §8's "most likely to break" list fails because a copy without a draft now carries metadata.

## 12. Open questions

None.

## 13. PR

**Title:** S16-75 — Copy Source edits each metadata value
**Body:** objective in one sentence; what shipped against US-1 and US-2; AC evidence; deviations from the plan; manual check; `Plan: docs/deployment-plan/spike-16/prs/S16-75-copy-source-metadata.md`.
