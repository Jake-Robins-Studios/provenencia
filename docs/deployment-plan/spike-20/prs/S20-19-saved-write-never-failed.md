# S20-19 — A write that saved is never reported as failed

**Status:** Landed in #1225 (2026-12-10)
**Landed:** AC-2.3 and AC-2.4 do not hold as written: a membership between two Persons and a participation from a Person return `connect.invalid` (those pairs are listed rules, so the bridge key mismatches), not `connect.refused`. `TestCreateCitedBridge` refuses the pairs the product refuses instead: an Organization to a Place (`organization_membership`) and a Place to an Organization (`organization_participation`). T-3's `SetSourceCover` refusal uses a late-failing JPEG with the thumbnail pending (`ErrCoverNotImage`); the unaudited commit followed by a refusal is covered by T-1. `FakeStore` wires `createSource` into `FakeScript` for T-8. `SourceTypePageModel.submit` does not call `syncDraft()` after a saved-without-row: the draft is what was saved. `saving` evicts and reloads without calling `apply(effects)` first (D-6, so no key loads twice). Two lines of the plan were superseded by the user on 2026-12-10, after review round 1: D-6's row for `SourceTypePageModel.submit` (a formats Save without its reply re-reads the formats through `SourceTypeFormatsModel.reload()`, and keeps `revert()` only when it sent none) and the Out line on unwrapped writes (every audited write's store call now goes through `saving`, each save point with a `CatalogSavedWithoutRow` clause; the Citation composer's are wrapped only; the unaudited `setSubjectPosition`, `assignTypeField` and `removeTypeField` are not). `saving` recounts the sidebar through `apply`'s own evict and recount steps. A panic after an audited commit is returned as `saved_not_read` too. The toast body reads `L10n.Errors.writesSavedNotRead`; `workspace.savedNotReadBody` is removed. An Add artifact with a file whose create loses its reply closes as saved and warns which file was not attached.
**Spike / slice:** Spike 20 · Slice 2 — File rows and the audit trail
**Map row:** [`../deployment-plan.md`](../deployment-plan.md#pr-map)
**Brief:** — (no chrome change: the one new thing on screen is a toast in the window's existing toast stack, with new words)
**Board:** —
**Depends on:** S20-03 (landed [#1212](https://github.com/Jake-Robins-Studios/provenencia/pull/1212))
**Blocks:** —
**Branch:** `s20-19-saved-write-never-failed`
**Version bump:** patch — a bugfix to shipped saves ([`docs/versioning.md`](../../../versioning.md))
**Skills to load:** [`add-ffi-handler`](../../../../.agents/skills/add-ffi-handler/SKILL.md), [`use-catalog-session`](../../../../.agents/skills/use-catalog-session/SKILL.md), [`add-localized-string`](../../../../.agents/skills/add-localized-string/SKILL.md), [`add-swift-test`](../../../../.agents/skills/add-swift-test/SKILL.md)
**Rules that bind:** `.cursor/rules/go-tests.mdc`
**Context:** working rules "(Batch 2) A write that saved is never reported as failed", "The Citation composer gets no new work", "The metadata board's UI is not changed"; the map's [S20-19 scope entry](../deployment-plan.md#s20-19--a-write-that-saved-is-never-reported-as-failed); [`core/writes/README.md`](../../../../core/writes/README.md) (after COMMIT nothing fails the call); audit L16 ([`app-audit.md`](../app-audit.md))
**Planned:** 2026-12-10 against `main` @ `550c7ac`
**Review:** [`S20-19-saved-write-never-failed.review.md`](S20-19-saved-write-never-failed.review.md) — round 1: Reshape (answered by the user) / Ready with changes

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

When a save's write commits and the call then fails (most often the read the engine makes to build its reply), the app treats the save as done. The editor closes as saved, the page reloads what it shows, and a toast says the change is saved. Today the call returns that error: the app shows a failed save beside a draft the researcher then saves a second time, which duplicates a create.

**Why now.** Map review K-11 and the Batch 2 rule (user, 2026-12-07). S20-03 changed `UpdateArtifact`'s read first and has landed.

**What stays.** A failure before the commit still fails the call and rolls the write back. In verify mode a cache mismatch after the commit still fails the call. A call that succeeds is unchanged.

## 2. User stories

**US-1.** As a researcher, when I save and the write lands but the call then fails, I see my change on the page and no error, so I do not save it twice.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-1.1 | `UpdateSource` with the fault seam failing the call after its commit | The call returns `writes.saved_not_read` with `Error.effects` set. The effects' `revision` is the write's revision. The new title is in the catalog |
| AC-1.2 | Each handler in T-3's table, faulted the same way | As AC-1.1 |
| AC-1.3 | A call commits, then fails with a coded error (`sources.ErrNotFound`) | Code `writes.saved_not_read`, not the cause's; the cause is logged |
| AC-1.4 | A call commits, then returns `graphcache.ErrVerify` | `ErrVerify`, unchanged |
| AC-1.5 | A call fails with no audited commit (a refusal after a thumbnail commit in `SetSourceCover`'s session included), or succeeds | Its own error, or its reply; a commit from an earlier call never leaks into it |
| AC-1.6 | A wrapped store call answers `writes.saved_not_read` | `WorkspaceSession.saving` applies the effects, reloads every visible key, marks every hidden warmed key by its hidden policy, adds one info toast ("Saved" / "Your change is saved. The page was reloaded to show it.") and throws `CatalogSavedWithoutRow` |
| AC-1.7 | A wrapped call answers any other error, or succeeds | `saving` rethrows it or returns the value; no toast |
| AC-1.8 | The New Source sheet; `createSource` answers `writes.saved_not_read` | The sheet closes with no error and no navigation; the toast shows |
| AC-1.9 | A save point catches `CatalogSavedWithoutRow` (D-6 table) | It closes its editor, field or sheet as on success, shows no error and uses no row |

**US-2.** As a contributor, I can see that a cited bridge files through a membership and an organization participation, and that the bridges a rule refuses are refused.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-2.1 | `CreateCitedBridge`, `organization_membership`, a Person to an Organization, with `person`, `organization` and `membership_role` = `member` | A bridge Subject, a Citation and 3 Observations |
| AC-2.2 | `organization_participation`, an Organization to an Event, with `organization` and `event` | A bridge Subject, a Citation and 2 Observations |
| AC-2.3 | `organization_membership` between two Persons | `connect.ErrRefused` |
| AC-2.4 | `organization_participation` from a Person to an Event | `connect.ErrRefused` |

## 3. Scope

| In | Covered by |
| --- | --- |
| `writes.saved_not_read`: `apperr` code, `Error.effects`, `EncodeError`, `EngineErrorCode` | STEP-1, AC-1.1 |
| `RunChanges` records each commit on its `Catalog`; `withProjectCatalog` turns an error after a commit into `SavedNotReadError` | STEP-1, AC-1.3–1.5 |
| `thumbnailPass.runThen` returns the entry's answer when `then` ran | STEP-1, AC-1.2 |
| T-3 over the 28 audited handlers that read after their commit | STEP-2, AC-1.2 |
| `TestCreateCitedBridge` rows (audit L16) | STEP-3, US-2 |
| The client: decode, `WorkspaceSession.saving`, the toast, `CatalogSavedWithoutRow` | STEP-4, AC-1.6, AC-1.7 |
| Every store call the D-6 table names goes through `saving`; each save point closes as saved | STEP-5, STEP-6, AC-1.8, AC-1.9 |
| The rule in `add-ffi-handler`, `add-workspace-place`, `docs/macos-client-patterns.md`, `core/writes/README.md`; the map's working rule reworded | STEP-7 |

| Out | Home |
| --- | --- |
| A failure before the commit | not planned: it fails and rolls back, which is right |
| An unaudited write (`AssignTypeField`, `RemoveTypeField`, a position, a thumbnail) whose call then fails | not planned: it records no commit (D-3), so a thumbnail batch cannot turn a later refusal into "saved"; the join's retry is a no-op (`sourcevocab.AppendSuggestion` changes nothing when the row exists) |
| A clause in the Citation composer's own catches (`CitationFieldsDraft.saveCitation`, `CitationObservationRows`, `CitationConnections`, `CitationComposerModel+Authoring`); they show the D-7 copy inline | S19-16 (Observations leave the composer) |
| Wrapping store calls whose handlers make no read after their commit (deletes, `CreateSubject`, `CreateProperty`, `MoveToSource`): the entry can still answer `saved_not_read` for them, and D-7's copy says "saved" | not planned: no work after their commit can fail today |
| A test that every Swift store call to a writing method sits inside `saving` | not planned: a source scan over Swift call shapes (multi-line, nested closures) is brittle; D-7 is the net |
| The thumbnail pass after a failed call (`CreateArtifact`, `UpdateArtifact`, `IngestArtifactFile`, `SetSourceCover`) | not planned: it still runs only on success; the reloaded page asks for its thumbnails |

## 4. Current state

| Area | Where | Today |
| --- | --- | --- |
| Handlers | `api/ffi/handlers/*.go`, T-3's table | After `writes.Run`/`RunChanges` each reads `c` to build its reply and returns that read's error. `UpdateSource` (`sources.go:256`, read at `:293`) is the shape |
| Entry | `api/ffi/handlers/catalog.go` `withProjectCatalog` | `catalogsession.Do(projectDir, fn)`; `withStaged` and `withStagedDepictions` go through it |
| Commit | `core/writes/run.go` `RunChanges` (`tx.Commit()` at `:100`) | Knows the commit landed and its `Result` (`effects.Commit`); returns `ErrVerify` after it on purpose. Nothing records the commit on the `Catalog` |
| Thumbnail pass | `api/ffi/handlers/thumbnail_pass.go` `(*thumbnailPass).runThen` (`:121`) | Commits unaudited thumbnail batches, then runs `then` in the last batch's session; when `then` ran it returns `thenErr`, dropping `commitSession`'s answer, which is where the entry's error will be |
| Catalog | `core/database/catalog.go` `Catalog` (`mu`, `listeners`); `listen.go` `Notify` | Holds per-catalog write state under `mu` |
| Error wire | `api/proto/engine.proto` `message Error` (`:3216`); `api/ffi/error.go` `EncodeError` | Code, kind, params. No effects |
| Codes | `core/apperr/apperr.go`; `macos/App/Platform/ConclusionVocabulary.swift:326` `EngineErrorCode`; `api/ffi/swift_vocabulary_test.go:529` | `CodeWritesReentry` is the only `writes.*` code; the parity row lists 5 codes |
| Client decode | `macos/App/Platform/CoreInvoke.swift` `provenenciaInvoke`, `CoreInvokeError` | Decodes `Error` inline into `.coded`; no case carries effects |
| Effects map | `macos/App/Platform/GoStore.swift:2401` `mapWriteEffects` | `private static`; 51 calls |
| Session | `WorkspaceSession.swift` `apply(_:_:)`, `applyHiddenPolicy(to:)`, `handles`, `visibleKeys`, `toasts` | `apply` without a mutation skips mutation patches (`.sourcesList`'s `.sourceRow()`), so a hidden list keeps the old row |
| Error copy | `macos/App/Platform/L10n.swift` `L10n.Errors.message(for:)` (`:13073`), `message(code:params:)` (`:12880` for `writes.reentry`) | Non-`CoreInvokeError` reads "unknown" |
| Save points | D-6 table | Each catch shows the error and keeps its draft |
| Bridge tests | `api/ffi/handlers/connect_test.go` `TestCreateCitedBridge`, `connectFixture` | Person–event participation, person–person relationship, the person–place refusal only |

**Precedent.** Seam: `api/ffi/handlers/thumbnail_pass.go` `commitSession`, a package var tests replace. One error type a flow throws to its top catch: `ArtifactSheetModel.FileNotAttached`. A proto-to-client init beside the decode: `CoreErrorKind.init(_:)`.

## 5. Decisions

| ID | Decision | Why | Rejected |
| --- | --- | --- | --- |
| D-1 | `writes.saved_not_read` (`KindInternal`); `Error` gains `WriteEffects effects = 4`, set only for it; `EngineErrorCode.writesSavedNotRead` joins the parity row (user, 2026-12-10: one session door) | One decode turns errors into client values; the parity test catches a rename | A flag on `WriteEffects` with an empty row: 30 mappers would map it |
| D-2 | The rule lives in `withProjectCatalog`: it clears the catalog's commit before `fn`, and when `fn` returns an error after a commit it logs the error and returns `&SavedNotReadError{Effects: writeEffectsProto(commit)}`, except `graphcache.ErrVerify` (user, 2026-12-10: the catalog entry) | One place; every handler, S19-14's included, gets it with no edit | A helper each handler adopts: 30 adoptions with no guard |
| D-3 | `RunChanges` calls `c.RecordCommit(commit)` right after `tx.Commit()`, before `AfterCommit`, only when `len(audited) > 0`. `TakeCommit` returns the last recorded commit and whether one was, and clears it. `runThen` returns `commitSession`'s error when `then` ran | An unaudited commit (a thumbnail batch) must not make a later refusal read as saved; the entry cannot see inside `fn`, the write runner can; a second audited commit in one call (an ingest's checksum retry) reports the last, and `saving` reloads everything | Recording every commit: `SetSourceCover`'s thumbnail batch then turns a cover refusal into "saved"; merging sets: no `effects.Set` merge exists |
| D-4 | `SavedNotReadError.Unwrap` returns the `apperr` error alone; the cause is only logged, as `core/writes/run.go:108` logs | `apperr.From` walks the chain with `errors.As`; with the cause out of the chain only the new code is found (AC-1.3) | Wrapping the cause |
| D-5 | Test seam `var afterCommitFault func() error` in `catalog.go`, nil in production: when `fn` returns nil and the entry's `TakeCommit` found a commit, the entry treats the seam's error as `fn`'s. So it fires only in the session that saved, not in `SetSourceCover`'s first read session or a later thumbnail session | Fails a call after its commit for any handler with no handler code | Damaging rows: no damage fails all 30 reads |
| D-6 | `WorkspaceSession.saving` is the client's one place. On `.savedNotRead(effects)`: evict `effects.deleted` as `apply` does, then one `applyHiddenPolicy(to:)` pass over every warmed key of the project (visible ones reload, hidden ones follow `whenHidden`), so no key loads twice; one `.info` toast; `throw CatalogSavedWithoutRow()` (user, 2026-12-10: a toast). Each save point's top catch gains `catch is CatalogSavedWithoutRow`, doing what the table below says; a page holding a draft of the row takes the reloaded row through the method it already fills the draft with | The mutation that carried the row is missing, so every key it would have patched is reloaded or marked stale; a typed throw passes intermediate steps (`ArtifactSheetModel.writeUpdate`, `ObservationEntryModel`) unchanged | Reloading visible keys only: a hidden Sources list keeps an old title |
| D-7 | `L10n.Errors.message(for:)` gives `CatalogSavedWithoutRow` and `.savedNotRead` the toast's body | A catch with no clause (the composer's, an unwrapped call) shows "saved", never "unknown" | — |
| D-8 | `SourcesModel.create`, `SourceCopyModel.copy` and `SourceTypeCopyModel.copy` return `CatalogSheetSave<Row>` (`.failed`, `.saved(Row)`, `.savedWithoutRow`), read in one `switch` by `SourcesListView`, `SourceCopyDialog` and `SourceTypeCopyDialog`: `.failed` → `nil`, `.savedWithoutRow` → `{}`, `.saved` → navigate as today | `PVSheet`'s `onSave` keeps the sheet open on `nil`; a flat enum is the house shape (`PVInlineDraft.Outcome`) | A nested optional |
| D-9 | `SourcePageMetadataHost`'s four writes catch `CatalogSavedWithoutRow` and answer `(entries, .empty)` | `Features/MetadataBoard` is not changed (working rule); the reload replaces the rows | Changing `MetadataBoardHost` |
| D-10 | The composer's store calls (`CitationComposerContext.createCitationIfNeeded`, `CitationFieldsDraft.saveCitation`'s `updateCitation`, `CitationMetadataSheetModel.save`) are wrapped; only `CitationMetadataSheetModel.save` gets the clause | The composer rule allows a change its own work needs | — |

| Save point (top catch) | On `CatalogSavedWithoutRow` |
| --- | --- |
| `SourcePageContext.setSourceCover` | `return false`, so `SourceArtifactsSection.useAsThumbnail` and `.revertCoverToTypeIcon` raise no "Thumbnail updated" toast beside the door's |
| `SourceIdentitySection.save` · `.setPrivate` | `return .saved` · nothing |
| `SourceDateFormModel.save` | `return true` |
| `SourceNotesSection.add` · `.saveEdit` | `return .saved` |
| `SourceCredibilitySection.save` | `return .saved` |
| `SourcePageMetadataHost` `set`, `clear`, `dismissSuggestion`, `reorder` | D-9 |
| `SourceArtifactsSection.confirmAttach` | `isAttaching = false; attachDraft = AttachDraft()`; no attached toast |
| `ArtifactSheetModel.save` | `return true`. `saveCreate`'s ingest catch applies `heldEffects` and rethrows `CatalogSavedWithoutRow` unwrapped, not as `FileNotAttached` |
| `SourceGraphFormModel.save` | `return true` |
| `SourcesModel.create`, `SourceCopyModel.copy`, `SourceTypeCopyModel.copy` | the success path's state resets, then `.savedWithoutRow`; no created toast |
| `SourceTypePageModel.submit` | `saveError = nil; formats.revert()`, then `syncDraft()` once `type` is the reloaded row; no saved toast |
| `MetadataModel.submit` (update) | `return .saved`; no updated toast |
| `EvidenceGraphModel+Sheets.confirmEdit` | `sheet = nil; selectSubject(id: subjectID); return subjectID` |
| `CitationMetadataSheetModel.save` | `onSaved(); return true` |

**Rules this plan bends.** The map's working rule "(Batch 2) A write that saved is never reported as failed" says "One helper in `api/ffi/handlers` makes that read". D-2 puts the rule in the catalog entry instead → one place, no handler adoption → user, 2026-12-10 ("Catalog entry") → STEP-7 rewords the rule, the map row and the scope entry.

## 6. Design

### Codebase fit

| New *(this PR adds)* | Kind | Closest existing | Why not reuse or extend it |
| --- | --- | --- | --- |
| `apperr.CodeWritesSavedNotRead` = `"writes.saved_not_read"` *(new)* | key | `CodeWritesReentry` | A different failure, same family |
| `Error.effects` *(new)* | proto field | `Error.params` | Strings cannot carry effects |
| `Catalog.RecordCommit(effects.Commit)`, `Catalog.TakeCommit() (effects.Commit, bool)` *(new)*, under `c.mu` | funcs | `Catalog.Notify` | Notify reaches listeners, which a failing call drops; the entry needs the commit itself |
| `handlers.SavedNotReadError{ Effects *engine.WriteEffects }` *(new)*: `Error()` = the code, `Unwrap()` = the `apperr` error | type | `apperr.Error` | `apperr` is core and cannot hold a proto |
| `afterCommitFault` *(new)* | test seam | `commitSession` | Same pattern |
| `CoreInvokeError.savedNotRead(effects: CatalogWriteEffects)` *(new case)*; `code` = the wire code, `params` = `[]` | Swift case | `.coded` | `.coded` has no effects |
| `CoreInvokeError.decoded(status:payload:)` *(new)*, the body `provenenciaInvoke` has inline today; it branches on `EngineErrorCode(wire:)` | func | `provenenciaInvoke` | A test can decode without the dylib |
| `EngineErrorCode.writesSavedNotRead` *(new case)* | Swift case | `.sourceNotFound` | Parity-checked list |
| `CatalogWriteEffects.init(_ proto: Provenencia_Engine_V1_WriteEffects)` *(new)*, the body of `mapWriteEffects`, which forwards to it | init | `CoreErrorKind.init(_:)` | The decode does not reach into `GoStore` |
| `CatalogSavedWithoutRow: Error` *(new)*, in `CoreInvoke.swift` | type | `ArtifactSheetModel.FileNotAttached` | Shared, and Platform's error copy maps it |
| `WorkspaceSession.saving<T>(_ write: () async throws -> T) async throws -> T` *(new)* | func | `apply(_:_:)` | It calls `apply` |
| `enum CatalogSheetSave<Row> { case failed, saved(Row), savedWithoutRow }` *(new)*, `macos/App/Features/Workspace/Session/CatalogSheetSave.swift` *(new)* | type | `PVInlineDraft.Outcome` | That one is for inline drafts, with no row |
| `L10n.Workspace.savedNotReadTitle`, `savedNotReadBody`, `L10n.Errors.writesSavedNotRead` *(new)* | keys | `L10n.Workspace.navigationHistoryLoadFailedTitle` | §6 Strings |

**Builds on.** `catalogsession.Do` via `withProjectCatalog`; `effects.Commit`; `writeEffectsProto`; `EncodeError`; `WorkspaceSession.apply`, `applyHiddenPolicy`, `PVToastList`; `FakeScript.fail(_:with:)`.
**Deletes.** The inline decode in `provenenciaInvoke` (moves to `decoded`); the body of `mapWriteEffects` (moves to the init). No handler code.
**Next adds.** S19-14's Move to Citation needs no engine change; its client call goes through `saving`. S19-08 and S19-10's card rows catch `CatalogSavedWithoutRow` from `ObservationEntryModel`.

### Reach

| New path or state | Destination | Checked |
| --- | --- | --- |
| A save closes with no row | each D-6 save point | uses no row; the reload brings the saved state; the toast says so |
| `CatalogSavedWithoutRow` reaches a catch with no clause | `L10n.Errors.message(for:)` | D-7 copy |
| A create with a file saved without its row | `ArtifactSheetModel.saveCreate` | no id, so the file is not ingested; the sheet closes; the reload shows the Artifact with no file, which Attach file fixes |
| A thumbnail session (`thumbnailPass.run` → `commitSession` → `withStaged`) commits, then fails | `thumbnail_pass.go` | it already logs a failed batch; it now sees `SavedNotReadError` and logs that |

### Scale

At the map's Scale (a Source page with 500 Artifacts and 300 Citations; 3,000 Sources): the failed path reloads the visible keys once and marks hidden keys stale, the policy a Source type change already runs. The success path adds one mutex-held assignment per commit and one per call.

### Edges

- **Assumptions.** One call per session at a time (`catalogsession` holds `s.mu`), so a recorded commit belongs to the running `fn`; the entry clears it before `fn` (AC-1.5). `apperr.From` finds the first coded error in the chain (D-4). `applyHiddenPolicy` on a visible key whose first load is in flight cancels that load and starts a new one (`invalidate`, then `revalidate`), so no answer read before the write lands. `nil` from a sheet model meant failed (D-8 keeps `.failed`).
- **Neighbors.** A refusal after an earlier audited write in the same call would read as saved; no handler makes two audited writes with a refusal between them today. `SetSourceCover`'s refusal after its thumbnail batch stays a refusal (unaudited, D-3; T-1 row). A write outside a session (onboarding, tests) records a commit nobody takes; the next entry call clears it.
- **Removed inputs.** No mutation reaches the session, so D-6's pass covers every key it would have patched (T-5 hidden-key row).
- **Real data.** None — no table-driven rule.
- **Untrusted size.** None.

### Schema

None — no catalog change.

### Go core

| Package | Change |
| --- | --- |
| `core/apperr` | `CodeWritesSavedNotRead` |
| `core/database` | `RecordCommit`, `TakeCommit` on `Catalog` |
| `core/writes` | `RunChanges` records the commit (D-3) |
| `api/ffi/handlers` | `withProjectCatalog`, `SavedNotReadError`, `afterCommitFault` |
| `api/ffi` | `EncodeError` sets `msg.Effects` through `errors.As(err, &saved)` |

```go
func withProjectCatalog(projectDir string, fn func(*database.Catalog) error) error {
	return catalogsession.Do(projectDir, func(c *database.Catalog) error {
		c.TakeCommit()
		err := fn(c)
		commit, committed := c.TakeCommit()
		if err == nil && committed && afterCommitFault != nil {
			err = afterCommitFault()
		}
		if err == nil || !committed || errors.Is(err, graphcache.ErrVerify) {
			return err
		}
		log.Printf("provenencia: call failed after commit rev %d: %v", commit.Revision, err)
		return &SavedNotReadError{Effects: writeEffectsProto(commit)}
	})
}
```

### FFI

`message Error`: `WriteEffects effects = 4; // writes.saved_not_read only: what the saved write touched`. Regenerate with `./scripts/generate-proto.sh`. No new method.

### macOS

```swift
func saving<T>(_ write: () async throws -> T) async throws -> T {
    do { return try await write() }
    catch CoreInvokeError.savedNotRead(let effects) {
        apply(effects)
        for key in Array(handles.keys) where key.project == projectKey { applyHiddenPolicy(to: key) }
        _ = toasts.add(
            tone: .info,
            title: L10n.string(L10n.Workspace.savedNotReadTitle),
            message: L10n.string(L10n.Workspace.savedNotReadBody)
        )
        throw CatalogSavedWithoutRow()
    }
}
```

Wrapped: the 29 store calls to the 27 audited methods whose handlers read after their commit (`ReorderSubjectTypeProperties` has no Swift caller; `assignTypeField` and `removeTypeField` are unaudited, so not wrapped), in the D-6 files, `ObservationEntryModel` (`addObservations`, `updateObservation`, `addBridge`) and D-10's composer calls (`CitationFieldsDraft` reaches the session as `context.session`). Accessibility: the toast speaks itself (`PVToast`).

### Strings

L10n keys *(new)*: `L10n.Workspace.savedNotReadTitle` = "Saved"; `L10n.Workspace.savedNotReadBody` = "Your change is saved. The page was reloaded to show it."; `L10n.Errors.writesSavedNotRead` (`error.writes.saved_not_read`) = the same body, with its case in `message(code:params:)`. Removed: none.

## 7. Steps

**STEP-1 — The error and the entry**
Files: `core/apperr/apperr.go`, `core/database/catalog.go`, `core/writes/run.go`, `api/proto/engine.proto` and the generated Go and Swift, `api/ffi/error.go`, `api/ffi/handlers/catalog.go`, `api/ffi/handlers/thumbnail_pass.go` (`runThen`: `if thenRan { return 0, err }`), `api/ffi/handlers/catalog_session_test.go`, `api/ffi/error_test.go`, `api/ffi/swift_vocabulary_test.go`, `ConclusionVocabulary.swift` (`EngineErrorCode`), `L10n.swift` and `Localizable.xcstrings` (the error copy). Skills: `add-ffi-handler`, `use-catalog-session`, `add-localized-string`.
Do: D-1–D-5; T-1, T-2.
Check: `./scripts/generate-proto.sh` leaves a clean diff on rerun; `scripts/test.sh go ./core/writes ./core/database ./api/ffi/...` passes.

**STEP-2 — Every reading handler, faulted**
Files: `api/ffi/handlers/write_effects_test.go`.
Do: T-3.
Check: `scripts/test.sh go ./api/ffi/handlers/ -run TestSavedWriteIsNeverReportedFailed` passes with 28 subtests.

**STEP-3 — Bridge tests**
Files: `api/ffi/handlers/connect_test.go`. Each row starts from `connectFixture` and adds, with `CreateSubject` and `SetSubjectPosition` as the fixture does, an Organization (`subjectTypeIDByKey(t, dir, "organization")`) and, for AC-2.3, a second Person. Properties by `propertyIDByKey`: `person`, `organization`, `membership_role` (term `member`, looked up as `connectFixture` looks up its role term), `event`.
Do: T-4.
Check: `scripts/test.sh go ./api/ffi/handlers/ -run TestCreateCitedBridge` passes.

**STEP-4 — The client's door**
Files: `CoreInvoke.swift`, `GoStore.swift`, `WorkspaceSession.swift`, `CatalogSheetSave.swift` *(new)*, `L10n.swift`, `Localizable.xcstrings`, `WorkspaceSessionTests.swift`, `CoreInvokeErrorTests.swift` *(new)*. Skills: `add-swift-test`, `add-localized-string`.
Do: D-6's `saving`, D-7; T-5, T-6, T-7.
Check: `scripts/test.sh swift -only-testing:ProvenenciaTests/WorkspaceSessionTests -only-testing:ProvenenciaTests/CoreInvokeErrorTests` passes.

**STEP-5 — Source page and Sources list save points**
Files: `SourcePageContext.swift`, `SourceIdentitySection.swift`, `SourceDateFormModel.swift`, `SourceNotesSection.swift`, `SourceCredibilitySection.swift`, `SourcePageMetadataHost.swift`, `SourceArtifactsSection.swift`, `ArtifactSheetModel.swift`, `SourceGraphFormModel.swift`, `SourcesModel.swift`, `SourcesListView.swift`, `SourceCopyModel.swift`, `SourceCopyDialog.swift`.
Do: wrap each store call in `saving`; the D-6 rows; D-8 and D-9.
Check: `scripts/test.sh swift -only-testing:ProvenenciaTests/SourcesModelTests` passes with T-8.

**STEP-6 — The other save points**
Files: `SourceTypePageModel.swift`, `SourceTypeCopyModel.swift`, `SourceTypeCopyDialog.swift`, `MetadataModel.swift`, `EvidenceGraphModel+Sheets.swift`, `ObservationEntryModel.swift`, `CitationComposerContext.swift`, `CitationFieldsDraft.swift`, `CitationMetadataSheetModel.swift`.
Do: as STEP-5, with D-10.
Check: each of the 29 calls (`rg -n 'store\.(createSource|copySource|updateSource|setSource(Cover|Date|Public)|addSourceNote|updateSourceNote|setMetadata|clearMetadata|dismissMetadataSuggestion|reorderMetadata|createArtifact|updateArtifact|ingestArtifactFile|upsertSourceCredibilityAssessment|createEvidenceGraph|updateEvidenceGraph|createCitationWithObservations|updateCitation|createCitedBridge|updateObservation|addObservationsToCitation|updateSourceType|copySourceType|updateMetadataField|updateSubject)\(' macos/App` prints 29 lines) reads inside a `saving {` closure; `scripts/test.sh swift` passes.

**STEP-7 — Docs and the rule**
Files: `.agents/skills/add-ffi-handler/SKILL.md` ("Catalog RPCs": an error after a commit is `writes.saved_not_read`, made by `withProjectCatalog`; a handler does nothing for it), `.agents/skills/use-catalog-session/SKILL.md` (`withProjectCatalog` is no longer a thin wrapper: it also turns an error after an audited commit into `writes.saved_not_read`), `.agents/skills/add-workspace-place/SKILL.md` (the CRUD line: a write's store call goes through `session.saving`, and its top catch closes as saved on `CatalogSavedWithoutRow`), `docs/macos-client-patterns.md` (cache rule 2, the same sentence), `core/writes/README.md` (`RecordCommit`, after "After COMMIT nothing fails the call"), `deployment-plan.md` (the Batch 2 rule's helper sentence becomes "`withProjectCatalog` in `api/ffi/handlers` turns an error after a commit into `writes.saved_not_read` with the write's effects", and the S20-19 row and scope entry say the same), `completed.md`, this plan.
Do: per the Definition of done.
Check: `python3 scripts/check-guidance-names.py` passes; links resolve.

Commits: one per behavior. The subject is one full imperative sentence that says what changed for the researcher, ending in a period. No WIP commits.

## 8. Tests

| ID | Layer | File · test | Case: input → expected | Covers |
| --- | --- | --- | --- | --- |
| T-1 | Go | `catalog_session_test.go` `TestWithProjectCatalogAfterCommit` *(new)* | `fn` runs an audited `writes.RunChanges` then returns `sources.ErrNotFound` → `*SavedNotReadError`, code `writes.saved_not_read`, effects revision = the write's; then returns `graphcache.ErrVerify` → `ErrVerify`; fails before any write → its error; an unaudited commit then a refusal → the refusal; succeeds → nil; a second call after a faulted one with no write → nil and no stale commit; `afterCommitFault` set and no audited commit → nil | D-2, D-3, D-4, AC-1.3, AC-1.4, AC-1.5 |
| T-2 | Go | `api/ffi/error_test.go` `TestEncodeError` (new row) | `*SavedNotReadError` wrapped by `fmt.Errorf("%w")` → `Error{code, kind internal, effects}` | D-1 |
| T-3 | Go | `write_effects_test.go` `TestSavedWriteIsNeverReportedFailed` *(new)* | per handler in the table below, `afterCommitFault` set for that call → `errors.As` `*SavedNotReadError`; `Effects.Revision == latestRevision(dir)`; the write landed (`assertLatestAuditAction`). Rows go through `withStaged` (`IngestArtifactFile`), `withStagedDepictions` (`CreateCitedBridge`) and `runThen` (`SetSourceCover` with a pending thumbnail, faulted → `*SavedNotReadError`; the same with an invalid cover → the refusal, not `saved_not_read`) | AC-1.1, AC-1.2, AC-1.5 |
| T-4 | Go | `connect_test.go` `TestCreateCitedBridge` (4 new rows) | AC-2.1 → bridge, Citation, 3 Observations; AC-2.2 → 2 Observations; AC-2.3, AC-2.4 → `wantErrIs: connect.ErrRefused` | AC-2.1, AC-2.2, AC-2.3, AC-2.4 |
| T-5 | Swift | `WorkspaceSessionTests` `aSaveWhoseRowWasNotReadReloadsAndToasts` *(new)* | a closure throws `.savedNotRead` → `CatalogSavedWithoutRow`; a visible key reloads; a hidden `.markStale` key (the Sources list) is stale and not loaded; one `.info` toast; with `.empty` effects → the same | AC-1.6, D-6 |
| T-6 | Swift | `WorkspaceSessionTests` `savingPassesOtherOutcomesThrough` *(new)* | a value → returned, no toast; `.coded` → rethrown, no toast | AC-1.7 |
| T-7 | Swift | `CoreInvokeErrorTests` *(new)* `decodesASavedWriteWithItsEffects` | an `Error` payload with the code and effects → `.savedNotRead` with the mapped effects; another code → `.coded`; `L10n.Errors.message(for: CatalogSavedWithoutRow())` → the body | D-1, D-7 |
| T-8 | Swift | `SourcesModelTests` `aCreateSavedWithoutItsRowClosesWithNoError` *(new)* | `store.script.fail(CoreMethod.createSource, with: .savedNotRead(...))` → `create()` is `.savedWithoutRow`, `isAdding == false`, `createError == nil`, the toast | AC-1.8, AC-1.9, D-8 |

T-3's rows. The action is what `assertLatestAuditAction` reads.

| Handlers | Fixture | Action |
| --- | --- | --- |
| `CreateSource`, `UpdateSource`, `SetSourceDate`, `SetSourcePublic`, `AddSourceNote`, `UpdateSourceNote` | `sourceFixture` (+ `CreateSource`) | `create_source`, `update_source`, `set_source_date`, `set_source_public`, `create_source_note`, `update_source_note` |
| `CopySource` | `copySourceFixture` | `copy_source` |
| `SetSourceCover` (artifact mode) | `sourceWithPNG` | `set_source_cover` |
| `SetMetadata`, `ClearMetadata` | `metadataSetFixture(t, "text")` | `update_metadata` |
| `DismissMetadataSuggestion`, `ReorderMetadata` | `metadataSuggestionFixture` | `dismiss_metadata_suggestion`, `reorder_metadata` |
| `UpsertSourceCredibilityAssessment` | `sourceFixture` (+ `CreateSource`) | `create_source_credibility_assessment` |
| `CreateArtifact`, `UpdateArtifact`, `IngestArtifactFile` | `sourceFixture` (+ `CreateSource`); `CreateArtifact` then `dbtest.WritePNG` for the ingest (no thumbnail yet: the faulted call is the first ingest) | `create_artifact`, `update_artifact`, `update_artifact` |
| `CreateEvidenceGraph`, `UpdateEvidenceGraph` | `newGraphFixture` | `create_evidence_graph`, `update_evidence_graph` |
| `CreateCitationWithObservations`, `UpdateCitation`, `AddObservationsToCitation`, `UpdateObservation` | `citationFixture` | `create_citation_with_observations`, `update_citation`, `add_observations`, `update_observation` |
| `CreateCitedBridge` | `connectFixture` | `create_cited_bridge` |
| `UpdateSourceType`, `CopySourceType`, `UpdateMetadataField` | `sourceFixture`; a field from `fieldIDsByKey` | `update_source_type`, `copy_source_type`, `update_metadata_field` |
| `ReorderSubjectTypeProperties` | `sourceFixture`; `subjectTypeIDByKey`, `bindingIDsForType` | `reorder_subject_type_properties` |
| `UpdateSubject` | `subjectFixture` (+ `CreateSubject`) | `update_subject` |

Must stay green: everything `scripts/gate.sh` runs. Most likely to break: `catalog_session_test.go`, `thumbnails_test.go` and `cover_test.go` (failed thumbnail batches), `TestEveryAuditedWriteReturnsEffects`, `SourcesModelTests`, the Swift vocabulary test.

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
- [ ] Version bump as the header says (VERSION, core/version.go, MARKETING_VERSION together) — patch
- [ ] This plan: Status → Landed in #N (date); a Landed note lists every difference from the plan
- [ ] deployment-plan.md: map row status; completed.md: one short paragraph of what shipped
- [ ] Brief moved to spike-N/design/archive/ and spike-N/design/README.md updated (if gated) — not gated
- [ ] Domain doc updated if a rule in docs/*.md changed: docs/macos-client-patterns.md, core/writes/README.md (STEP-7)
- [ ] PR description: what shipped, AC evidence, deviations, manual check
```

## 10. Manual check

The fault cannot be made from the app; it is set only by tests.

1. Rename a Source, add a note, edit an Artifact's label, set a metadata value, add an Evidence graph, copy a Source, and edit a Source type's label. Each saves as before, with its usual toast and no "Saved" info toast.
2. Read T-3's 28 subtests and T-8 in the gate output. Read the toast copy in `Localizable.xcstrings`.

## 11. Risks and stop conditions

| Risk | Mitigation |
| --- | --- |
| A save point's success path needs the row to close | D-6: take the reloaded row through the method the page already fills its draft with |
| A handler commits, then returns a refusal the client branches on | Edges: none today; a stop condition below |
| The toast shows behind a sheet | Every sheet in D-6 closes on the clause first |

**Stop and report if:**

- A handler commits and then, on purpose, returns a coded refusal (a T-3 or handler test fails because a refusal became `saved_not_read`).
- `RunChanges` has a return path after `tx.Commit()` other than `ErrVerify` that a test expects as a failure.
- `EncodeError` cannot see `*SavedNotReadError` through `errors.As` from a staged or thumbnail-pass handler.
- A D-6 save point cannot close without the row through an existing method.
- A wrapped call sits where `session` is not reachable without a new dependency.
- The change needs a file under `Features/MetadataBoard`, or a composer catch other than D-10's.

## 12. Open questions

None.

## 13. PR

**Title:** S20-19 — A write that saved is never reported as failed
**Body:** objective in one sentence; what shipped against each US; AC evidence; deviations from the plan; manual check; `Plan: docs/deployment-plan/spike-20/prs/S20-19-saved-write-never-failed.md`.
