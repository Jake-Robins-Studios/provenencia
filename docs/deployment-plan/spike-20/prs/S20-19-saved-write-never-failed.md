# S20-19 — A write that saved is never reported as failed

**Status:** Draft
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
**Review:** — (not reviewed yet)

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

When a save's write commits and the read the engine makes afterwards to build its reply fails, the app treats the save as done. The editor closes as saved, the page reloads what it shows, and a toast says the change is saved. Today the call returns the read's error: the app shows a failed save beside a draft the researcher then saves a second time, which duplicates a create.

**Why now.** Map review K-11 and the Batch 2 rule (user, 2026-12-07). S20-03 changed `UpdateArtifact`'s read first and has landed.

**What stays.** A failure before or inside the commit still fails the call and rolls the write back. A reply whose read succeeds is unchanged, and so is every save the researcher makes when nothing fails.

## 2. User stories

**US-1.** As a researcher, when I save and the write lands but its row cannot be read back, I see my change on the page and no error, so I do not save it twice.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-1.1 | `UpdateSource` with the read after its commit failing | The call returns `writes.saved_not_read` with `Error.effects` set. The effects' `revision` is the revision the write recorded. The Source's new title is in the catalog |
| AC-1.2 | Each of the 30 handlers in §6 Go core, with the read after its commit failing | As AC-1.1 for that handler. For `AssignTypeField` and `RemoveTypeField` the revision is 0 and the join row is written or removed |
| AC-1.3 | The read after the commit fails with a coded error of its own (`sources.not_found`) | The call's code is `writes.saved_not_read`, not the cause's. The cause is logged |
| AC-1.4 | The Sources list's New Source sheet; `createSource` answers `writes.saved_not_read` | The sheet closes with no error and no navigation. The list reloads. One info toast reads "Saved" / "Your change is saved. The page was reloaded to show it." |
| AC-1.5 | Any wrapped store call answers `writes.saved_not_read` | `WorkspaceSession.saving` applies the effects, reloads every key on screen, adds the toast once and throws `CatalogSavedWithoutRow` |
| AC-1.6 | A store call answers any other error, or succeeds | `saving` rethrows that error, or returns the value, and adds no toast |
| AC-1.7 | A save point catches `CatalogSavedWithoutRow` (the D-6 table) | It closes its editor, field or sheet as on success, shows no error and uses no row |

**US-2.** As a contributor, I can see that a cited bridge files through a membership and an organization participation, and that the bridges a rule refuses are refused.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-2.1 | `CreateCitedBridge`, `organization_membership`, a Person to an Organization, with `person`, `organization` and `membership_role` = `member` | A bridge Subject, a Citation and 3 Observations |
| AC-2.2 | `CreateCitedBridge`, `organization_participation`, an Organization to an Event, with `organization` and `event` | A bridge Subject, a Citation and 2 Observations |
| AC-2.3 | `organization_membership` between two Persons | `connect.ErrRefused` |
| AC-2.4 | `organization_participation` from a Person to an Event | `connect.ErrRefused` |

## 3. Scope

| In | Covered by |
| --- | --- |
| A coded error that carries a saved write's effects: `apperr` code, `Error.effects` in the proto, `EncodeError` | STEP-1, AC-1.1 |
| One helper for the read after a commit, adopted by the 30 handlers in §6 Go core | STEP-1–4, AC-1.2, AC-1.3 |
| `TestCreateCitedBridge` rows for a membership, an organization participation and their refusals (audit L16) | STEP-5, US-2 |
| The client: the decoded case, `WorkspaceSession.saving`, the toast, `CatalogSavedWithoutRow` | STEP-6, AC-1.5, AC-1.6 |
| Every store call for those methods goes through `saving`; every save point in D-6 closes as saved | STEP-7, STEP-8, AC-1.4, AC-1.7 |
| `add-ffi-handler` teaches the helper; `core/writes/README.md` names it | STEP-9 |

| Out | Home |
| --- | --- |
| A read that fails before the commit (`UpdateSource`'s `prev`, `UpdateArtifact`'s preflight `artifacts.Get`) | not planned: it fails the call and rolls back, which is right |
| A clause in the Citation composer's own catches (`CitationFieldsDraft.saveCitation`, `CitationObservationRows`, `CitationConnections`, `CitationComposerModel+Authoring`). They show the D-7 copy inline | S19-16 (Observations leave the composer); the cards' rows read `ObservationEntryModel`, which already goes through `saving` |
| A gate that finds a new handler reading after its commit without the helper | not planned: `add-ffi-handler` teaches it (STEP-9), and the map names S19-14 as the next handler |
| The thumbnail pass after a failed read (`CreateArtifact`, `UpdateArtifact`, `IngestArtifactFile`, `SetSourceCover`) | not planned: the pass still runs only on success, and the page's reload asks for its thumbnails through its own read |

## 4. Current state

| Area | Where | Today |
| --- | --- | --- |
| Handlers | `api/ffi/handlers/{sources,metadata,artifacts,credibility,evidence_graphs,citations,connect,observations,source_defs,subject_defs,subjects}.go`, the 30 functions in §6 Go core | After `writes.Run` / `RunChanges` each reads `c` to build its reply and returns that read's error. `UpdateSource` (`sources.go:256`, its read at `:293`) is the shape |
| Effects | `api/ffi/handlers/write_effects.go` `writeEffectsProto` | Builds `engine.WriteEffects` from a `writes.Result`. No helper wraps the read after it |
| Error wire | `api/proto/engine.proto` `message Error` (`:3216`); `api/ffi/error.go` `EncodeError` | Code, kind and params only. No field can carry effects |
| Codes | `core/apperr/apperr.go` | `CodeWritesReentry` is the only `writes.*` code |
| Logging | `core/writes/run.go:108` | `log.Printf("provenencia: after commit rev %d: %v", …)`: the format for a failure after a commit |
| Client decode | `macos/App/Platform/CoreInvoke.swift` `provenenciaInvoke`, `CoreInvokeError` | Decodes `Error` into `.coded(status:code:kind:params:)` inline. No case carries effects |
| Effects map | `macos/App/Platform/GoStore.swift:2401` `mapWriteEffects` | `private static`, so the decode cannot reach it |
| Session | `macos/App/Features/Workspace/Session/WorkspaceSession.swift` `apply(_:_:)`, `applyHiddenPolicy(to:)`, `visibleKeys`, `toasts` | `apply` is the one application of a write. `applyHiddenPolicy` reloads a visible key |
| Error copy | `macos/App/Platform/L10n.swift` `L10n.Errors.message(for:)` (`:13073`), `message(code:params:)` | Anything other than a `CoreInvokeError` reads "unknown" |
| Save points | the D-6 table | Each `catch` shows the error and keeps its draft |
| Bridge tests | `api/ffi/handlers/connect_test.go` `TestCreateCitedBridge`, `connectFixture` | Only person–event participation, person–person relationship and the person–place refusal |
| Tests | `api/ffi/handlers/write_effects_test.go` `TestWriteEffectsProto`, `TestEveryAuditedWriteReturnsEffects`; `api/ffi/error_test.go` | No test fails a read after a commit |

**Precedent.** Seam: `core/database/searchindex/handles.go` `newGraph`, a package var a test swaps (`export_test.go`); here the handler tests share the package and swap it directly. One door for a page's failed writes: `SourcePageContext.fail` (`sources.not_found` makes the page leave). One error type a flow throws to its top catch: `ArtifactSheetModel.FileNotAttached`.

## 5. Decisions

| ID | Decision | Why | Rejected |
| --- | --- | --- | --- |
| D-1 | A failed read after a commit is the coded error `writes.saved_not_read` (`KindInternal`), and `Error` gains `WriteEffects effects = 4`, set only for that code (user, 2026-12-10: one session door) | The client turns errors into text in one decode; a reply with an empty row would reach every mapper | A flag on `WriteEffects` with an empty row: each of the 30 GoStore mappers would map an empty row |
| D-2 | `readAfterCommit` (Codebase fit) runs the read. On error it logs the cause as `core/writes/run.go` does and returns `*SavedNotReadError`, whose `Unwrap` is the `apperr` code alone | `apperr.From` takes the innermost coded error, so a wrapped `sources.not_found` would win (AC-1.3) | Wrapping the cause |
| D-3 | The helper builds the whole reply: its closure returns the response message, `Effects: writeEffectsProto(wrote)` included where the response has that field. `AssignTypeFieldResponse` and `RemoveTypeFieldResponse` have none: their closures return the response as today, and `wrote` serves only the error | One call per handler and no second copy of the effects line | A helper per read (`enrichSourceProto`, `ownerBoardProto`, `listedWritten` and six more): nine helpers |
| D-4 | Test seam: `var readAfterCommitFault func() error`, nil in production, checked first by the helper. A T-3 subtest sets it for one handler call. The helper's first argument is the handler's Go name (`"UpdateSource"`), used only in the log line | The read cannot be failed from outside the handler; several handlers share a `writes.Op` action or have none | Keying the seam on the action |
| D-5 | The client's one place is `WorkspaceSession.saving`. Every store call to a §6 method is wrapped in it. On `.savedNotRead` it runs `apply(effects)`, then `applyHiddenPolicy(to:)` for each of `visibleKeys`, adds the toast (`.info`), and throws `CatalogSavedWithoutRow` (user, 2026-12-10: a toast) | The session owns writes, keys and toasts. A typed throw lets a step inside a flow (`ArtifactSheetModel.writeUpdate`, `ObservationEntryModel`) pass it to the flow's top catch unchanged | A wrapper that returns an optional: every caller of an intermediate method changes its return type |
| D-6 | Each save point's top catch gains `catch is CatalogSavedWithoutRow` before its generic catch, doing what the table below says. A page that holds a draft of the row takes the reloaded row through the method it already fills the draft with | The row is gone, so each save point closes the way its own success path does | — |
| D-7 | `L10n.Errors.message(for:)` gives `CatalogSavedWithoutRow` and `.savedNotRead` the toast's body, so a catch with no clause (the composer's) shows "saved", never "unknown" | A safety net in the one place errors become text | — |
| D-8 | `SourcesModel.create`, `SourceCopyModel.copy` and `SourceTypeCopyModel.copy` return `CatalogSaved<Row>?` (Codebase fit). `nil` is failed, `.withoutRow` closes the sheet with no navigation, `.row` is as today | `PVSheet`'s `onSave` keeps the sheet open on `nil` | A model flag the view reads after the call |
| D-9 | `SourcePageMetadataHost`'s four writes catch `CatalogSavedWithoutRow` and answer `(entries, .empty)` | `Features/MetadataBoard` is not changed (working rule); the page's reload replaces the rows | Changing `MetadataBoardHost`'s signatures |
| D-10 | `CitationComposerContext.createCitationIfNeeded`, `CitationFieldsDraft.saveCitation`'s `updateCitation` and `CitationMetadataSheetModel.save` are wrapped, and `CitationMetadataSheetModel.save` gets the clause | These are store calls this rule binds ("except where its own work needs it"). Other composer catches are Out | — |

| Save point (top catch) | On `CatalogSavedWithoutRow` |
| --- | --- |
| `SourcePageContext.setSourceCover` | `return false`, so its callers `SourceArtifactsSection.useAsThumbnail` and `.revertCoverToTypeIcon` raise no "Thumbnail updated" toast beside the door's |
| `SourceIdentitySection.save` · `.setPrivate` | `return .saved` · nothing |
| `SourceDateFormModel.save` | `return true` |
| `SourceNotesSection.add` · `.saveEdit` | `return .saved` |
| `SourceCredibilitySection.save` | `return .saved` |
| `SourcePageMetadataHost` `set`, `clear`, `dismissSuggestion`, `reorder` | D-9 |
| `SourceArtifactsSection.confirmAttach` | `isAttaching = false; attachDraft = AttachDraft()`, no attached toast |
| `ArtifactSheetModel.save` | `return true`. `saveCreate`'s ingest catch applies `heldEffects` and rethrows `CatalogSavedWithoutRow` unwrapped, not as `FileNotAttached` |
| `SourceGraphFormModel.save` | `return true` |
| `SourcesModel.create`, `SourceCopyModel.copy`, `SourceTypeCopyModel.copy` | D-8: the success path's state resets, then `.withoutRow`. No created toast |
| `SourceTypePageModel.submit` | `saveError = nil; formats.revert()`, then `syncDraft()` once `type` is the reloaded row. No saved toast |
| `SourceTypePageModel.assignPickedField` · `.removeSuggestion` | `assignPick = ""` · nothing. No toast of their own |
| `MetadataModel.submit` (update) | `return .saved`, no updated toast |
| `EvidenceGraphModel+Sheets.confirmEdit` | `sheet = nil; selectSubject(id: subjectID); return subjectID` |
| `CitationMetadataSheetModel.save` | `onSaved(); return true` |

**Rules this plan bends.** None. The composer rule allows the four composer lines (D-10). The metadata board's files are not touched (D-9).

## 6. Design

### Codebase fit

| New *(this PR adds)* | Kind | Closest existing | Why not reuse or extend it |
| --- | --- | --- | --- |
| `apperr.CodeWritesSavedNotRead` = `"writes.saved_not_read"` *(new)* | key | `CodeWritesReentry` | A different failure; same `writes.` family |
| `Error.effects` (`WriteEffects effects = 4`) *(new)* | proto field | `Error.params` | Strings cannot carry the effects |
| `handlers.SavedNotReadError{ Effects *engine.WriteEffects }` *(new)*, `Error()` = the code, `Unwrap()` = the `apperr` error | type | `apperr.Error` | `apperr` is core and cannot hold a proto |
| `readAfterCommit[T any](handler string, wrote writes.Result, read func() (T, error)) (T, error)` *(new)* in `write_effects.go` | func | `writeEffectsProto` | It runs beside it and calls it |
| `readAfterCommitFault` *(new)* | test seam | `searchindex.newGraph` | Same pattern |
| `CoreInvokeError.savedNotRead(effects: CatalogWriteEffects)` *(new case)*; `code` answers the wire code, `params` `[]` | Swift case | `.coded` | `.coded` has no effects; a case keeps `Equatable` |
| `CoreInvokeError.decoded(status:payload:)` *(new)* `static func`, the body `provenenciaInvoke` has inline today | func | `provenenciaInvoke` | Moved so a test can decode without the dylib |
| `GoStore.mapWriteEffects` loses `private` | — | itself | The decode reuses it |
| `WorkspaceSession.saving<T>(_ write: () async throws -> T) async throws -> T` *(new)* | func | `apply(_:_:)` | It calls `apply` |
| `CatalogSavedWithoutRow: Error` and `enum CatalogSaved<Row> { case row(Row), withoutRow }` *(new)*, file `macos/App/Features/Workspace/Session/CatalogSaved.swift` *(new)* | types | `ArtifactSheetModel.FileNotAttached` | Shared by every save point, so not private |
| `L10n.Workspace.savedNotReadTitle`, `savedNotReadBody`, `L10n.Errors.writesSavedNotRead` *(new)* | keys | `L10n.Workspace.navigationHistoryLoadFailedTitle` | §6 Strings |

**Builds on.** `writes.Result` and `writeEffectsProto`; `EncodeError`, the one encoder; `WorkspaceSession.apply` and `applyHiddenPolicy`; `PVToastList`; `FakeScript.fail(_:with:)` for the Swift tests.
**Deletes.** In each of the 30 handlers, the inline `if err != nil { return err }` after each read made after the commit, which moves into the closure. The inline decode in `provenenciaInvoke`, which moves to `decoded`.
**Next adds.** S19-14's Move to Citation makes its read through `readAfterCommit`, and its client call goes through `saving`. S19-08 and S19-10's card rows catch `CatalogSavedWithoutRow` from `ObservationEntryModel`.

### Reach

| New path or state | Destination | Checked: resets on the new id · handles a missing referent · shows the state |
| --- | --- | --- |
| A save closes as saved with no row in hand | every save point in D-6 | Uses no row; reload of the visible keys brings the saved state; toast shows it |
| `CatalogSavedWithoutRow` reaches a catch with no clause (the composer) | `L10n.Errors.message(for:)` | D-7 copy |
| An add with a file whose create saved without its row | `ArtifactSheetModel.saveCreate` | No id, so the file is not ingested. The sheet closes; the reload shows the Artifact with no file, which Attach file fixes |

### Scale

At the map's Scale (a Source page with 500 Artifacts and 300 Citations): the failed path reloads each visible key once, the same reload a Source type change runs. The success path adds one closure call per write.

### Edges

- **Assumptions.** Callers assume `nil` from the three sheet models means failed (D-8 keeps it). `apperr.From` takes the innermost code (D-2, T-1).
- **Neighbors.** A read that succeeds: reply unchanged (T-3 success rows). A pre-commit read that fails: still that read's error (T-3 `prev` row). A write that fails: its own error, no effects (T-6).
- **Removed inputs.** An empty effects set (`AssignTypeField`, `RemoveTypeField`, where the join is unaudited): `saving` still reloads and toasts (T-5).
- **Real data.** None — no table-driven rule.
- **Untrusted size.** None — no data from outside the app.

### Schema

None — no catalog change.

### Go core

| Package | Change |
| --- | --- |
| `core/apperr` | `CodeWritesSavedNotRead` |
| `api/ffi/handlers` | `SavedNotReadError`, `readAfterCommit`, `readAfterCommitFault`; the 30 handlers adopt the helper |
| `api/ffi` | `EncodeError` sets `msg.Effects` through `errors.As(err, &saved)` |

The 30 handlers: `sources.go` `CreateSource`, `CopySource`, `UpdateSource`, `SetSourceCover`, `SetSourceDate`, `SetSourcePublic`, `AddSourceNote`, `UpdateSourceNote`; `metadata.go` `SetMetadata`, `ClearMetadata`, `DismissMetadataSuggestion`, `ReorderMetadata`; `credibility.go` `UpsertSourceCredibilityAssessment`; `artifacts.go` `CreateArtifact`, `UpdateArtifact`, `IngestArtifactFile`; `evidence_graphs.go` `CreateEvidenceGraph`, `UpdateEvidenceGraph`; `citations.go` `CreateCitationWithObservations`, `UpdateCitation`; `connect.go` `CreateCitedBridge`; `observations.go` `UpdateObservation`, `AddObservationsToCitation`; `source_defs.go` `UpdateSourceType`, `CopySourceType`, `AssignTypeField`, `RemoveTypeField`, `UpdateMetadataField`; `subject_defs.go` `ReorderSubjectTypeProperties`; `subjects.go` `UpdateSubject`. `AssignTypeField` and `RemoveTypeField` keep the `writes.Result` they discard today. `UpdateCitation`'s and `UpdateEvidenceGraph`'s only read is `ownerBoardProto`; it moves in all the same.

```go
out, err = readAfterCommit("UpdateSource", wrote, func() (*engine.UpdateSourceResponse, error) {
	got, err := sources.Get(c, id)
	if err != nil {
		return nil, err
	}
	sp, err := enrichSourceProto(c, got)
	if err != nil {
		return nil, err
	}
	return &engine.UpdateSourceResponse{Source: sp, Effects: writeEffectsProto(wrote)}, nil
})
return err
```

### FFI

`api/proto/engine.proto` `message Error`: `WriteEffects effects = 4; // writes.saved_not_read only: what the saved write touched`. Regenerate with `./scripts/generate-proto.sh`. No new method.

### macOS

`saving` sketch:

```swift
func saving<T>(_ write: () async throws -> T) async throws -> T {
    do { return try await write() }
    catch CoreInvokeError.savedNotRead(let effects) {
        apply(effects)
        for key in visibleKeys { applyHiddenPolicy(to: key) }
        _ = toasts.add(
            tone: .info,
            title: L10n.string(L10n.Workspace.savedNotReadTitle),
            message: L10n.string(L10n.Workspace.savedNotReadBody)
        )
        throw CatalogSavedWithoutRow()
    }
}
```

The 31 wrapped calls (29 methods; `updateCitation` and `ingestArtifactFile` have two callers each; `ReorderSubjectTypeProperties` has no Swift caller and no client work) are the store calls in D-6's files plus `ObservationEntryModel` (`addObservations`, `updateObservation`, `addBridge`), `CitationComposerContext.createCitationIfNeeded` and `CitationFieldsDraft.saveCitation` (`updateCitation`). States: a sheet closes, an inline field closes, a toggle stays as reloaded. Accessibility: the toast speaks itself (`PVToast`).

### Strings

L10n keys *(new)*: `L10n.Workspace.savedNotReadTitle` = "Saved"; `L10n.Workspace.savedNotReadBody` = "Your change is saved. The page was reloaded to show it."; `L10n.Errors.writesSavedNotRead` (`error.writes.saved_not_read`) = the same body. Removed: none.

## 7. Steps

**STEP-1 — The error and the helper**
Files: `core/apperr/apperr.go`, `api/proto/engine.proto`, generated `api/proto/engine/*.pb.go` and the Swift proto, `api/ffi/error.go`, `api/ffi/handlers/write_effects.go`, `write_effects_test.go`, `api/ffi/error_test.go`, `L10n.swift` (`L10n.Errors.writesSavedNotRead` and its case in `message(code:params:)`, as `writes.reentry` has) and `Localizable.xcstrings`. Skill: `add-ffi-handler`, `add-localized-string`.
Do: D-1–D-4; T-1, T-2.
Check: `./scripts/generate-proto.sh` leaves a clean diff on rerun; `scripts/test.sh go ./api/ffi/...` passes.

**STEP-2 — Source page handlers**
Files: `sources.go`, `metadata.go`, `credibility.go`; T-3 rows for their 13 methods.
Do: each adopts `readAfterCommit` (D-3).
Check: `scripts/test.sh go ./api/ffi/handlers/` passes.

**STEP-3 — Artifact, graph, Citation and Observation handlers**
Files: `artifacts.go`, `evidence_graphs.go`, `citations.go`, `connect.go`, `observations.go`; T-3 rows.
Check: as STEP-2.

**STEP-4 — Vocabulary and Subject handlers**
Files: `source_defs.go`, `subject_defs.go`, `subjects.go`; T-3 rows (30 in all).
Check: as STEP-2; `rg -n 'readAfterCommit\(' api/ffi/handlers --glob '!*_test.go' | wc -l` prints 30.

**STEP-5 — Bridge tests**
Files: `api/ffi/handlers/connect_test.go`. Rows T-4; the organization and its role term come from the seeded vocabulary (`subjectTypeIDByKey(t, dir, "organization")`, `propertyIDByKey`, the `membership_role` term `member`).
Check: `scripts/test.sh go ./api/ffi/handlers/ -run TestCreateCitedBridge` passes.

**STEP-6 — The client's door**
Files: `CoreInvoke.swift`, `GoStore.swift`, `WorkspaceSession.swift`, `CatalogSaved.swift` *(new)*, `L10n.swift`, `Localizable.xcstrings`, `WorkspaceSessionTests.swift`, `CoreInvokeErrorTests.swift` *(new)*. Skill: `add-swift-test`, `add-localized-string`.
Do: D-5, D-7; T-5, T-6, T-7.
Check: `scripts/test.sh swift -only-testing:ProvenenciaTests/WorkspaceSessionTests -only-testing:ProvenenciaTests/CoreInvokeErrorTests` passes.

**STEP-7 — Source page and Sources list save points**
Files: `SourcePageContext.swift`, `SourceIdentitySection.swift`, `SourceDateFormModel.swift`, `SourceNotesSection.swift`, `SourceCredibilitySection.swift`, `SourcePageMetadataHost.swift`, `SourceArtifactsSection.swift`, `ArtifactSheetModel.swift`, `SourceGraphFormModel.swift`, `SourcesModel.swift`, `SourcesListView.swift`, `SourceCopyModel.swift`, `SourceCopyDialog.swift`; T-8.
Do: wrap each store call in `context.session.saving` / `session.saving`; D-6 rows; D-8 for the two sheets.
Check: `scripts/test.sh swift -only-testing:ProvenenciaTests/SourcesModelTests` passes; the build has no warning.

**STEP-8 — The other save points**
Files: `SourceTypePageModel.swift`, `SourceTypeCopyModel.swift`, `SourceTypeCopyDialog.swift`, `MetadataModel.swift`, `EvidenceGraphModel+Sheets.swift`, `ObservationEntryModel.swift`, `CitationComposerContext.swift`, `CitationFieldsDraft.swift`, `CitationMetadataSheetModel.swift`.
Do: as STEP-7, with D-6 and D-10.
Check: `rg -n 'store\.(createSource|copySource|updateSource|setSourceCover|setSourceDate|setSourcePublic|addSourceNote|updateSourceNote|setMetadata|clearMetadata|dismissMetadataSuggestion|reorderMetadata|createArtifact|updateArtifact|ingestArtifactFile|upsertSourceCredibilityAssessment|createEvidenceGraph|updateEvidenceGraph|createCitationWithObservations|updateCitation|createCitedBridge|updateObservation|addObservationsToCitation|updateSourceType|copySourceType|assignTypeField|removeTypeField|updateMetadataField|updateSubject)\(' macos/App` prints 31 lines, and reading each shows it inside a `saving {` closure; `rg -c 'saving \{' macos/App` sums to at least 31; `scripts/test.sh swift` passes.

**STEP-9 — Docs**
Files: `.agents/skills/add-ffi-handler/SKILL.md` ("Catalog RPCs": a read after the commit goes through `readAfterCommit`, and its client call through `WorkspaceSession.saving`), `core/writes/README.md` (one sentence after "After COMMIT nothing fails the call"), `completed.md`, the map row, this plan.
Do: per the Definition of done.
Check: `python3 scripts/check-guidance-names.py` passes; links resolve.

Commits: one per behavior. The subject is one full imperative sentence that says what changed for the researcher, ending in a period, like the rest of `git log`. No WIP commits.

## 8. Tests

| ID | Layer | File · test | Case: input → expected | Covers |
| --- | --- | --- | --- | --- |
| T-1 | Go | `write_effects_test.go` `TestReadAfterCommit` *(new)* | read ok → its value, nil; read fails with `sources.ErrNotFound` → `*SavedNotReadError`, `apperr.From` code `writes.saved_not_read`, effects = `writeEffectsProto(wrote)`; fault seam set → same, read not run | D-2, D-4, AC-1.3 |
| T-2 | Go | `api/ffi/error_test.go` `TestEncodeError` (new row) | `*SavedNotReadError` wrapped by `fmt.Errorf("%w")` → `Error{code, kind internal, effects}` | D-1 |
| T-3 | Go | `write_effects_test.go` `TestSavedWriteIsNeverReportedFailed` *(new)* | one subtest per handler, built from the fixture in the table below; `readAfterCommitFault` returns an error → `errors.As` `*SavedNotReadError`; `Effects.Revision == latestRevision(dir)` (0 for the two join writes); the write is in the catalog (`assertLatestAuditAction` with the handler's action, or the join listed). Plus a row: `UpdateSource` on a missing Source → `sources.not_found`, no fault reached | AC-1.1, AC-1.2 |
| T-4 | Go | `connect_test.go` `TestCreateCitedBridge` (4 new rows) | AC-2.1 → bridge, Citation, 3 Observations; AC-2.2 → bridge, Citation, 2 Observations; AC-2.3, AC-2.4 → `wantErrIs: connect.ErrRefused` | AC-2.1, AC-2.2, AC-2.3, AC-2.4 |
| T-5 | Swift | `WorkspaceSessionTests` `aSaveWhoseRowWasNotReadReloadsAndToasts` *(new)* | a closure throws `.savedNotRead` naming a visible key's Source → `CatalogSavedWithoutRow` thrown, that key and the other visible key reload, one `.info` toast; with `.empty` effects → the same | AC-1.5, D-5 |
| T-6 | Swift | `WorkspaceSessionTests` `savingPassesOtherOutcomesThrough` *(new)* | a value → returned, no toast; `.coded` → rethrown, no toast | AC-1.6 |
| T-7 | Swift | `CoreInvokeErrorTests` *(new)* `decodesASavedWriteWithItsEffects` | an `Error` payload with code and effects → `.savedNotRead` with the mapped effects; with no effects → `.coded`; `L10n.Errors.message(for:)` of `CatalogSavedWithoutRow` → the body | D-1, D-7 |
| T-8 | Swift | `SourcesModelTests` `aCreateSavedWithoutItsRowClosesWithNoError` *(new)* | `store.script.fail(CoreMethod.createSource, with: .savedNotRead(...))` → `create()` is `.withoutRow`, `isAdding == false`, `createError == nil`, the saved toast | AC-1.4, AC-1.7, D-8 |

T-3's rows. The action is the one `assertLatestAuditAction` reads.

| Handlers | Fixture | Action |
| --- | --- | --- |
| `CreateSource`, `UpdateSource`, `SetSourceDate`, `SetSourcePublic`, `AddSourceNote`, `UpdateSourceNote` | `sourceFixture` (+ `CreateSource`) | `create_source`, `update_source`, `set_source_date`, `set_source_public`, `create_source_note`, `update_source_note` |
| `CopySource` | `copySourceFixture` | `copy_source` |
| `SetSourceCover` (artifact mode, through `runThen`) | `sourceWithPNG` | `set_source_cover` |
| `SetMetadata`, `ClearMetadata` | `metadataSetFixture(t, "text")` | `update_metadata` |
| `DismissMetadataSuggestion`, `ReorderMetadata` | `metadataSuggestionFixture` | `dismiss_metadata_suggestion`, `reorder_metadata` |
| `UpsertSourceCredibilityAssessment` | `sourceFixture` (+ `CreateSource`) | `create_source_credibility_assessment` |
| `CreateArtifact`, `UpdateArtifact`, `IngestArtifactFile` (through `withStaged`) | `sourceFixture` (+ `CreateSource`); `sourceWithPNG` for the ingest | `create_artifact`, `update_artifact` |
| `CreateEvidenceGraph`, `UpdateEvidenceGraph` | `newGraphFixture` | `create_evidence_graph`, `update_evidence_graph` |
| `CreateCitationWithObservations`, `UpdateCitation`, `AddObservationsToCitation`, `UpdateObservation` | `citationFixture` | `create_citation_with_observations`, `update_citation`, `add_observations`, `update_observation` |
| `CreateCitedBridge` (through `withStagedDepictions`) | `connectFixture` | `create_cited_bridge` |
| `UpdateSourceType`, `CopySourceType`, `UpdateMetadataField` | `sourceFixture`; a field from `fieldIDsByKey` | `update_source_type`, `copy_source_type`, `update_metadata_field` |
| `AssignTypeField`, `RemoveTypeField` | `sourceFixture`; a field from `fieldIDsByKey` | none: `ListTypeSuggestions` shows the join added or gone |
| `ReorderSubjectTypeProperties` | `sourceFixture`; `subjectTypeIDByKey`, `bindingIDsForType` | `reorder_subject_type_properties` |
| `UpdateSubject` | `subjectFixture` (+ `CreateSubject`) | `update_subject` |

Must stay green: everything `scripts/gate.sh` runs. The suites most likely to break: `TestEveryAuditedWriteReturnsEffects`, each handler's own test file, `SourcesModelTests`, the Swift vocabulary test (`api/ffi/swift_vocabulary_test.go`) on the new code's copy.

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
- [ ] Domain doc updated if a rule in docs/*.md changed: add-ffi-handler and core/writes/README.md (STEP-9)
- [ ] PR description: what shipped, AC evidence, deviations, manual check
```

## 10. Manual check

The failed read cannot be made from the app. A debug build sets `readAfterCommitFault` only in tests, so the manual check runs the normal saves and reads the test evidence.

1. Rename a Source, add a note, edit an Artifact's label, set a metadata value, add an Evidence graph, copy a Source, and edit a Source type's label. Each saves as before, with its usual toast and no "Saved" info toast.
2. Read T-3's output for the 30 handlers and T-8's for the sheet. Confirm the toast copy in `Localizable.xcstrings`.

## 11. Risks and stop conditions

| Risk | Mitigation |
| --- | --- |
| A save point's success path needs the row to close (a draft filled from it) | D-6: take the reloaded row through the method the page already fills its draft with |
| A save inside a sheet raises the toast behind the sheet | Every sheet in D-6 closes on the clause, so the toast shows on the page |
| T-3 fixtures grow large | Reuse each handler's existing fixture helpers (`sourceFixture`, `connectFixture`, `sourceWithPNG`, `subjectFixture`) |

**Stop and report if:**

- A handler in §6 Go core makes no read after its commit at the base, or one not listed does (`rg -n 'writes\.Run' api/ffi/handlers --glob '!*_test.go'`).
- `EncodeError` cannot see `*SavedNotReadError` through `errors.As` from where `withProjectCatalog` returns it.
- A save point in D-6 cannot close without the row through an existing method.
- A wrapped call sits where `session` is not reachable without a new dependency.
- Making the change needs a file under `Features/MetadataBoard`, or a composer catch other than D-10's.

## 12. Open questions

None.

## 13. PR

**Title:** S20-19 — A write that saved is never reported as failed
**Body:** objective in one sentence; what shipped against each US; AC evidence; deviations from the plan; manual check; `Plan: docs/deployment-plan/spike-20/prs/S20-19-saved-write-never-failed.md`.
