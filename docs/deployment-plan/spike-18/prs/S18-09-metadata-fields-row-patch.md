# S18-09 — The Metadata fields list uses the declared row patch

**Status:** Landed in #1109 (2026-12-02)
**Spike / slice:** Spike 18 · Batch 2 — Source page cache writes
**Map row:** [`../deployment-plan.md`](../deployment-plan.md#pr-map)
**Brief:** — (no chrome change: the Metadata page shows the same rows; only how the cache learns of its own writes changes)
**Board:** —
**Depends on:** —
**Blocks:** —
**Branch:** `s18-09-metadata-fields-row-patch`
**Version bump:** patch — a field save stops reading the field list twice ([`docs/versioning.md`](../../../versioning.md) PATCH)
**Skills to load:** [`add-workspace-place`](../../../../.agents/skills/add-workspace-place/SKILL.md), [`add-catalog-delete`](../../../../.agents/skills/add-catalog-delete/SKILL.md), [`add-swift-test`](../../../../.agents/skills/add-swift-test/SKILL.md)
**Rules that bind:** `.cursor/rules/go-tests.mdc`, `.cursor/rules/swift-tests.mdc` (the fake holds data and composes no write effects), `.cursor/rules/macos-client.mdc` (wire vocabulary is a typed enum with a `swift_vocabulary_test.go` row)
**Context:** [audit M31](../app-audit.md#m31--the-metadata-page-hand-patches-its-list-after-the-reload-has-started); cache contract rules 2 and 4 in [`macos-client-patterns.md`](../../../macos-client-patterns.md); working rules (Batch 2) "A list's own write uses a declared patch", (Batch 11) "The fake holds data, not rules"
**Planned:** 2026-12-02 against `main` @ `df46e8d`
**Landed:** Built on `c30247876` (main had moved with S18-10; every §4 row still true). `CatalogDeletedEntity.metadataField` sits after `.evidenceGraph` (D-7: sorted wire keys). `MetadataModelTests.makeModel` applies the Metadata location so the fields list is a visible key, as on the page. `aNonCreateSourceTypeMutationForAMissingRowAddsNothing` calls `sourceTypeRow()` with `.updatedSourceType`, since `row` lost `appendsOn`.
**Review:** [`S18-09-metadata-fields-row-patch.review.md`](S18-09-metadata-fields-row-patch.review.md) — Fits with changes / Ready with changes, 2 rounds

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

Adding, renaming or deleting a metadata field on the Metadata page shows the change at once and reads the field list once. A field delete reaches every cache through the write's effects alone. Today `MetadataModel` applies the write's effects, which start a reload, then hand-patches the list with `setQueryValue`, which cancels that reload and starts another: two reads per write (audit M31). The list gets the declared slots `.sourceTypesList` has: a row patch from the mutation and a deleted-row patch from the write's effects.

**Why now.** Bar 4 of Batch 2: "Adding a metadata field reads the field list at most once."

**What stays.** The page's look, its toasts, its draft and selection behavior; the `source_vocabulary` reload after a field write (D-3); which keys a field relabel or delete marks stale.

## 2. User stories

**US-1.** As a researcher, when I add, rename or delete a metadata field, I see the change at once and the app reads the field list once.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-1.1 | The Metadata page shows Author; add "Album code" | The list shows Album code as soon as `submit()` returns; `listMetadataFields` runs once more after the warm read, not twice |
| AC-1.2 | Rename Album code to "Album" | The row reads Album as soon as `submit()` returns; one more `listMetadataFields` |
| AC-1.3 | Delete Album | The row is gone as soon as `confirmPendingImpact()` returns; one more `listMetadataFields` |

**US-2.** As the engine, a metadata field delete reports the field's id in the write's effects, as a Source type delete does.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-2.1 | `effects.Resolve` over `rowchange.Deleted("metadata_field", f1, …)` | `Set.Deleted == [{Entity: "metadata_field", IDs: [f1]}]` |
| AC-2.2 | A cached `.metadataFieldsList` holding f1 and f2; `session.apply` effects whose `deleted` names `metadata_field` f1, no mutation | The list holds f2 alone, with no read |
| AC-2.3 | Hidden `.sourceWorkspace` keys s1 (its board holds f1 as a suggested row) and s2 (no f1), and a hidden `.citationsByArtifact` key whose Citation's board holds f1; `session.apply` the same effects, no mutation | s1 and the Citation list are stale; s2 is not |

## 3. Scope

| In | Covered by |
| --- | --- |
| `source_metadata_fields` reports `Deleted`; `CatalogDeletedEntity.metadataField` | STEP-1, STEP-2, AC-2.1 |
| `.createdMetadataField(_:)`; `.updatedMetadataField` carries the row | STEP-2, D-1 |
| `.metadataFieldsList` declares `.deletedRows(…, of: .metadataField)` and `.metadataFieldRow()` | STEP-3, AC-2.2 |
| `MetadataModel` applies the mutations; `patchFieldsList` goes | STEP-4, AC-1.1, AC-1.2, AC-1.3 |
| `.deletedMetadataField` retires: the board-holding keys follow `.deleted(.metadataField)` for the field ids they hold (user, 2026-12-02) | STEP-3, AC-2.3 |
| `FakeStore.listMetadataFields` joins `FakeScript`; `listMetadataFieldsError` goes | STEP-4, D-6 |
| Docs that name the old shape | STEP-5 |

| Out | Home |
| --- | --- |
| Turning `.updatedMetadataField` into a registry line (the engine reports the Source pages a relabel restates) | [`docs/ideas/catalog-query-layer.md`](../../../ideas/catalog-query-layer.md) |
| A Source type format write reporting `metadata_field_usage`, so the fields list drops its `source_vocabulary` follow and a field write reads it zero times | [`docs/ideas/catalog-query-layer.md`](../../../ideas/catalog-query-layer.md) |
| The Source type page's own writes | not planned: they already use the declared slots |
| Any other `FakeStore` method's scripting | S18-39's rule: each moves when next touched |

## 4. Current state

| Area | Where | Today |
| --- | --- | --- |
| Page writes | `macos/App/Features/Metadata/MetadataModel.swift` `submit()`, `confirmPendingImpact()` | Each calls `session.apply(effects[, mutation])`, then `patchFieldsList` |
| Hand patch | same file `patchFieldsList(_:)` | `setQueryValue` on `.metadataFieldsList`: cancels the reload `apply` started and starts another (`WorkspaceSession.replaceValue`) |
| List descriptor | `macos/App/Features/Workspace/Session/CatalogQueryRegistry.swift` `case .metadataFieldsList` | No `patches`; refreshes on `source_vocabulary` and `metadata_field_usage` |
| Types list (the target shape) | same file `case .sourceTypesList` | `patches: [.deletedRows(CatalogSourceType.self, of: .sourceType), .sourceTypeRow(), …]` |
| Row patches | `macos/App/Features/Workspace/Session/CatalogQueryPatch.swift` `row(_:patched:appendsOn:)`, `sourceRow()`, `sourceTypeRow()`, `deletedRows(_:of:)` | Generic; each caller hand-writes its `appendsOn` `if case` closure; no field row |
| Mutations | `macos/App/Features/Workspace/Session/CatalogMutation.swift` `CatalogMutation.updatedMetadataField(id:)`, `.deletedMetadataField(id:)`, `CatalogMutationKind.boardVocabulary`, `patchedSourceType`, `invalidationKind` | The field cases carry an id only; no field create case |
| Board keys | `CatalogQueryRegistry.swift` `case .sourceWorkspace` (`invalidation` → `.allCached` for every kind but `.changedSourceType`), `case .citationsByArtifact` (`.allCached`) | Neither reads `.deletedMetadataField`'s id: once the effects report the delete, the mutation repeats them |
| Refresh constructors | `macos/App/Features/Workspace/Session/CatalogQueryRefresh.swift` `applyHiddenPolicy(followsValue:ids:)` | Follows a row slot through the ids the key's value holds; any id until the first value lands |
| Board values | `macos/App/Platform/GenealogyStore.swift` `CatalogSourceWorkspace` (`metadata`, `artifactMetadata`, `graphMetadata`), `CatalogListedCitation.metadata`, `CatalogMetadataEntry.id` (= `field.id`) | Every field a board shows is a `CatalogMetadataEntry`; a deletable field has no value and no format naming it (`deleteimpact` refuses both), so it can appear only as a suggested row |
| Deleted entities | same file `CatalogDeletedEntity` | `handle`, `source`, `sourceType` |
| Go effects | `core/database/effects/registry.go` `"source_metadata_fields"` | `Entity: "metadata_field"`, `Lists: [ListSourceVocabulary]`, no `Deleted`; `metadatafields.Delete` already returns `rowchange.Deleted("metadata_field", id, …)` |
| Wire parity | `api/ffi/swift_vocabulary_test.go` `TestSwiftVocabularyMatchesGo` "deleted entities" | Compares `CatalogDeletedEntity` raw values, in file order, with `effects.DeletedEntities()` (sorted) |
| Fake | `macos/App/Platform/FakeStore.swift` `listMetadataFields(projectDir:)`, `listMetadataFieldsError` | Per-method error var; no call log |
| Tests | `macos/ProvenenciaTests/MetadataModelTests.swift`; `CatalogQueryRegistryTests.swift` (mutation lists at `:260`, `:1207`, `:1873`, `:1018`, `:1149–1161`, `:1318`, `:1354`); `SourceCopyModelTests.swift:424,430`; `core/database/effects/deleted_handles_test.go` `TestResolveReportsDeleted` | Delete tests assert the row is gone through `patchFieldsList`; `nextWriteEffects` is empty there |

**Precedent.** The Source type: `source_types` `Deleted: onDelete(self())` in `registry.go`, `CatalogDeletedEntity.sourceType`, `.sourceTypeRow()` over `patchedSourceType`, the `"a Source type delete"` row of `TestResolveReportsDeleted`. Copy each part. `FakeStore.projectInfo` is the `script.enter` precedent.

## 5. Decisions

| ID | Decision | Why | Rejected |
| --- | --- | --- | --- |
| D-1 | A create applies `.createdMetadataField(field)` (patch-only); an edit applies `.updatedMetadataField(field)`, which keeps its invalidation kind | One `apply` takes one mutation; the edit needs the row and the Source page invalidation | Two applies per edit — the effects apply twice |
| D-2 | A delete's row leaves through the effects: `Deleted: onDelete(self())` on `source_metadata_fields`, `.deletedRows` on `.deleted(.metadataField)` | As a Source type delete does, and S18-10 for graphs | A drop keyed on `.deletedMetadataField` — leaves a delete outside the effects |
| D-3 | The field's `Lists` stay, so every field write still reloads the list once through `source_vocabulary` | A Source type's format write moves a field's `usedBy` through the same list; `.sourceTypesList` also confirms its own write this way | `ListsOnDelete` — a field delete must still move `source_vocabulary`, which `.typeSuggestions` and the types list follow; a format write reporting `metadata_field_usage` — a per-field list knob on `Effect` for one read of 60 rows |
| D-4 | `.deletedMetadataField` and its `CatalogMutationKind` retire (user, 2026-12-02); `.sourceWorkspace` and `.citationsByArtifact` each append `.applyHiddenPolicy(followsValue: .deleted(.metadataField))` over the field ids their value holds; a delete applies its effects alone | One mechanism per delete; a row slot is followed through the ids a key holds | A new "any id" constructor for row slots — a blanket staling the next key would copy; keeping the mutation — a second mechanism |
| D-5 | `.metadataFieldsList` declares no `deletedWith` | It is one project-wide key, not a per-field key; the new entity evicts nothing | — |
| D-6 | `listMetadataFields` calls `script.enter(CoreMethod.listMetadataFields, projectDir)` and joins `wired`; `listMetadataFieldsError` goes, its callers use `script.fail` | Working rule (Batch 11): existing callers move when next touched | A `listMetadataFieldsCalls` counter — a fourth convention |
| D-7 | `case metadataField = "metadata_field"` sits between `handle` and `source` | The parity test reads cases in file order against the sorted wire keys | — |
| D-8 | Descriptor order: `.deletedRows`, then `.metadataFieldRow()` | As `.sourceTypesList` | — |

**Rules this plan bends.** None.

## 6. Design

### Codebase fit

| New *(this PR adds)* | Kind | Closest existing | Why not reuse or extend it |
| --- | --- | --- | --- |
| `CatalogMutation.createdMetadataField(CatalogMetadataField)` *(new)* | case | `.createdSourceType(_:)` | Same shape, other row type |
| `CatalogMutation.patchedMetadataField: CatalogMetadataField?` *(new)* | property | `patchedSourceType` | Same shape: `.createdMetadataField`, `.updatedMetadataField` → the row |
| `CatalogQueryPatch.metadataFieldRow()` *(new)* | func | `sourceTypeRow()` | One-line call of the generic `row(_:patched:)` |
| `CatalogMutation.createsRow: Bool` *(new)* | property | the `appendsOn` closures in `sourceRow()` and `sourceTypeRow()` | One switch over `.createdSource`, `.createdSourceType`, `.createdMetadataField` replaces the third `if case` closure; `row` reads it and loses its `appendsOn` parameter |
| `CatalogDeletedEntity.metadataField` *(new)* | case | `.sourceType` | Wire key `metadata_field` |
| `CatalogSourceWorkspace.metadataFieldIds: Set<String>` *(new)* | property | `CatalogSourceWorkspace.metadataRows(for:)` (`GenealogyStore.swift:1734`) | The ids of `metadata` and every `artifactMetadata` and `graphMetadata` row; sits beside `metadataRows(for:)`. The Citation list's closure reads `rows.flatMap(\.metadata).map(\.id)` inline |
| `MetadataModelTests.aFieldWriteReadsTheListOnce` *(new)*, `CatalogQueryRegistryTests.metadataFieldsListPatchesItsRows` *(new)* | tests | `applyFieldCRUDInvalidatesMetadataList` (`CatalogQueryRegistryTests.swift:993`) | New behavior |

`CatalogMutation.updatedMetadataField(id: String)` becomes `.updatedMetadataField(CatalogMetadataField)`; `invalidationKind` maps `.createdMetadataField` to nil.

**Builds on.** `CatalogQueryPatch.row` and `deletedRows`; the effects registry's `Deleted` path; `FakeScript` (S18-39).
**Deletes.** `MetadataModel.patchFieldsList(_:)`; `FakeStore.listMetadataFieldsError`; `CatalogMutation.deletedMetadataField(id:)`, `CatalogMutationKind.deletedMetadataField`, its `boardVocabulary` member and `invalidationKind` arm; `CatalogQueryPatch.row`'s `appendsOn` parameter and the two closures passed to it.
**Next adds.** A list that takes its own created row adds one case to `createsRow`. The next key that holds a board appends its own `followsValue` over the field ids it holds; the idea in Out can retire `.updatedMetadataField` the same way once the engine names a relabel's Source pages.

### Reach

None — no new path into existing code. The new `deleted` entry reaches `evict(_:ids:)`, which finds no key declaring `.metadataField` (D-5), and `revalidatedKeys`, which marks stale only the board keys holding the deleted id; a key still on its first load matches any id.

### Scale

At the map's Scale the field list is about 60 rows (seeded plus user). A field write: one patch over the list (O(rows)), one `listMetadataFields`; the `source_vocabulary` reload of the types list and the `.sourceWorkspace` invalidations are unchanged.

### Edges

- **Assumptions.** `row` replaces by id and appends only on a create; a create whose row is already in the list replaces it (T-4).
- **Neighbors.** An edit of a field the list lacks adds nothing; a deleted id the list lacks changes nothing (T-4). A create while the first load is in flight answers `.awaitingFirstValue` and `apply` restarts the load, whose answer holds the new row; until then the selection names a row the list lacks, which the page already shows as it does any loading list. No guard.
- **Removed inputs.** A field write reached while the Metadata page is hidden marks the list stale (`whenHidden: .markStale`); the patch keeps the stale flag, as `patchCached` does.
- **Real data.** None — no table-driven rule.
- **Untrusted size.** None — the row comes from the engine's reply.

### Schema

None — no catalog change.

### Go core

| Package | Change |
| --- | --- |
| `core/database/effects` | `registry.go` `"source_metadata_fields"`: add `Deleted: onDelete(self())`. `Lists` unchanged (D-3) |

### FFI

None — `WriteEffects.deleted` already carries entity keys as strings; no proto change.

### macOS

None — no view changes. Session and model changes are in Codebase fit and Steps.

### Strings

None — no copy changes.

## 7. Steps

**STEP-1 — The engine reports a field delete**
Files: `core/database/effects/registry.go`, `core/database/effects/deleted_handles_test.go`. Skill: `add-catalog-delete`.
Do: add `Deleted: onDelete(self())` to `"source_metadata_fields"`; add T-1 beside `"a Source type delete"`: `f1 := id16(6)`, `fieldDelete := rowchange.Deleted("metadata_field", f1, map[string]any{"label": "Album"})`, row `"a metadata field delete"`.
Check: `CGO_ENABLED=1 go test -tags fts5 ./core/database/effects/` passes; `go test -tags fts5 ./api/ffi/ -run TestSwiftVocabularyMatchesGo` fails on "deleted entities" until STEP-2.

**STEP-2 — The mutations and the entity**
Files: `macos/App/Features/Workspace/Session/CatalogMutation.swift`, `macos/ProvenenciaTests/CatalogQueryRegistryTests.swift`.
Do: add `CatalogDeletedEntity.metadataField` (D-7), `.createdMetadataField`, the row payload on `.updatedMetadataField`, `patchedMetadataField`, the `invalidationKind` arm; delete `.deletedMetadataField` and its kind (D-4); the doc comment on `.updatedMetadataField` says it carries the row. Update every `.updatedMetadataField(id: "f1")` in the tests to `.updatedMetadataField(catalogMetadataField("f1", label: …))` (`CatalogFixtures.swift:52`); remove `.deletedMetadataField` from every mutation list and add `.createdMetadataField` to the `everyMutation` and `mutations` lists. `:260`: drop the delete case (T-5 covers it). `:1018`: loop over `[nil, updated]`, then one apply with `lists: [.sourceVocabulary]` and the `metadataField` f1 deleted id. `:1146–1150`: the `.deletedMetadataField` expectation goes, and its comment speaks of the relabel only.
Check: `go test -tags fts5 ./api/ffi/ -run TestSwiftVocabularyMatchesGo` passes; the Swift target builds.

**STEP-3 — The declared slots**
Files: `CatalogQueryPatch.swift`, `CatalogMutation.swift`, `CatalogQueryRegistry.swift`, `macos/App/Platform/GenealogyStore.swift`, `CatalogQueryRegistryTests.swift`. Skill: `add-workspace-place`.
Do: add `CatalogMutation.createsRow` beside `patchedSourceType` (a `Bool` switch over the three create cases); drop `row`'s `appendsOn` parameter and move `sourceRow()` and `sourceTypeRow()` onto it; add `metadataFieldRow()`; give `.metadataFieldsList` `patches` (D-8); add `metadataFieldIds` in `GenealogyStore.swift` and append the D-4 refresh last in the `refreshes` of `.sourceWorkspace` and `.citationsByArtifact`, rewriting their comments; update the `.citationsByArtifact` pin `refreshes.map(\.follows)` (`CatalogQueryRegistryTests.swift:1166`) to end with `.deleted(.metadataField)`; rewrite the arm's comment to name both patches; add T-4.
Check: T-4, T-5 and `applyFieldCRUDInvalidatesMetadataList` pass.

**STEP-4 — The page applies the mutations**
Files: `MetadataModel.swift`, `macos/App/Platform/FakeStore.swift`, `MetadataModelTests.swift`, `SourceCopyModelTests.swift`. Skill: `add-swift-test`.
Do: create applies `session.apply(effects, .createdMetadataField(field))`, edit `session.apply(effects, .updatedMetadataField(updated))`; delete applies `session.apply(effects)`; delete `patchFieldsList`. In `FakeStore.listMetadataFields`, call `try await script.enter(CoreMethod.listMetadataFields, projectDir)` first, then `withState { markCatalogSessionHeld(projectDir); return fieldsByProject[projectDir] ?? [] }`; add the method to `wired`; delete `listMetadataFieldsError` and its doc line. Move `SourceCopyModelTests` to `store.script.fail(CoreMethod.listMetadataFields, with:)`. Every successful delete in `MetadataModelTests` (`unusedUserFieldConfirmDeletes`, `unusedSeededFieldConfirmDeletes`, `confirmPendingImpactRemovesTheFieldClearsSelectionAndToasts`, `createAndDeleteCommitThroughWorkspaceNavigation`) seeds `store.nextWriteEffects` with `lists: [.sourceVocabulary]` and the `metadataField` deleted id ("2" in the first and third, "1" in `unusedSeededFieldConfirmDeletes`; shape as `SourceTypePageModelTests.swift:191`) before `confirmPendingImpact()`; the last reads the id from `model.fields.first?.id` after its `submit()`. A create or edit needs no seeded effects: its mutation carries the row. Add T-3.
Check: `MetadataModelTests`, `SourceCopyModelTests` and `CatalogQueryRegistryTests` pass.

**STEP-5 — Docs**
Files: `docs/macos-client-patterns.md` (rule 2's `deleted` entities and kept mutations; rule 4's row patches), `.agents/skills/add-workspace-place/SKILL.md` (Patch row: the field row beside `.sourceTypeRow`), `core/database/effects/README.md` (`Set.Deleted` lists `metadata_field`), `docs/ideas/catalog-query-layer.md` ("Swift mutations beside a write's effects" names what is left, and the format-write route in Out), `docs/deployment-plan/spike-18/completed.md`, `deployment-plan.md` (map row status), this plan (status).
Do: per the Definition of done.
Check: `python3 scripts/check-plan-docs.py docs/deployment-plan/spike-18/prs/S18-09-metadata-fields-row-patch.md` and `scripts/check-guidance-names.py` pass.

Commits: one per behavior. The subject is one full imperative sentence that says what changed for the researcher, ending in a period, like the rest of `git log` ("Restore list scroll after the sort is applied."). No WIP commits.

## 8. Tests

| ID | Layer | File · test | Case: input → expected | Covers |
| --- | --- | --- | --- | --- |
| T-1 | Go | `core/database/effects/deleted_handles_test.go` `TestResolveReportsDeleted` (row *(new)*) | `rowchange.Deleted("metadata_field", f1, …)` → `[{Entity: "metadata_field", IDs: [f1]}]` | AC-2.1, D-2 |
| T-2 | Go | `api/ffi/swift_vocabulary_test.go` `TestSwiftVocabularyMatchesGo` "deleted entities" | Swift `canonical_entity, metadata_field, source, source_type` = Go | D-7 |
| T-3 | Swift | `MetadataModelTests.aFieldWriteReadsTheListOnce` *(new)* | Warm with Author; add, then rename, then delete, each with `nextWriteEffects` as a real write reports (`lists: [.sourceVocabulary]`, the delete adding its `deleted` id). Per write: `before = script.calls(CoreMethod.listMetadataFields).count`; `model.fields` shows the change as soon as the call returns, before `settle`; after `settle` and `settleWrites` the count is `before + 1` | AC-1.1, AC-1.2, AC-1.3 |
| T-4 | Swift | `CatalogQueryRegistryTests.metadataFieldsListPatchesItsRows` *(new)* | Warmed list [f1, f2], empty effects: `.createdMetadataField(f3)` → [f1, f2, f3]; `.createdMetadataField(f3)` again → still three rows; `.updatedMetadataField(f1 relabelled)` → f1's label moves; `.updatedMetadataField(f9)` → no row added; effects `deleted: metadataField [f2]` → [f1, f3]; `deleted: metadataField [f9]` → unchanged; `listMetadataFields` calls unchanged throughout | AC-2.2, D-1, D-8 |
| T-5 | Swift | `CatalogQueryRegistryTests.aFieldDeleteStalesTheBoardsThroughItsEffects` *(new)* | Warmed, hidden `.sourceWorkspace` s1 (metadata holds f1, suggested) and s2 (no f1), and `.citationsByArtifact` (g1, art-0) whose Citation's `metadata` holds f1; `apply(CatalogWriteEffects(deleted: [CatalogWriteEffectsDeleted(entity: .metadataField, ids: ["f1"])]))`, no mutation → s1 and the Citation list `isStale`, s2 not; a fresh session with `lists: [.sourceVocabulary]` alone → none stale | AC-2.3, D-4 |

Must stay green: everything `scripts/check-pr.sh` runs. Most likely to break: `CatalogQueryRegistryTests` (mutation lists), `MetadataModelTests` (delete tests), `SourceCopyModelTests` (the error hook).

## 9. Definition of done

```
- [ ] Every AC in §2 is true: test name or manual check line for each
- [ ] Every T-# in §8 exists and passes
- [ ] scripts/check-pr.sh prints check-pr: PASS (gofmt, go vet, go test, Xcode tests with no Swift warning, catalog and plan-doc checks)
- [ ] No Out line was implemented; no code outside §4 / §6 was refactored
- [ ] New user-facing copy is in L10n + Localizable.xcstrings; no stale strings left
- [ ] Sweep: each renamed or deleted name `rg`'d by its old, qualified name across `.agents/`, `.cursor/rules/`, `docs/*.md` and `L10n.swift` with no hit left (`patchFieldsList`, `listMetadataFieldsError`, `updatedMetadataField(id:`, `deletedMetadataField`); `scripts/check-guidance-names.py` passes (check-pr runs it)
- [ ] Every row of **Rules this plan bends** has the user's answer, and its rule is updated
- [ ] UI matches the brief inventory; no new kit primitive unless the brief marks it New
- [ ] Version bump: patch (VERSION, core/version.go, MARKETING_VERSION together)
- [ ] This plan: Status → Landed in #N (date); a Landed note lists every difference from the plan
- [ ] deployment-plan.md: map row status; completed.md: one short paragraph of what shipped
- [ ] Brief moved to design/archive/ and design/README.md updated (if gated) — not gated
- [ ] Domain doc updated if a rule in docs/*.md changed: macos-client-patterns.md rules 2 and 4; core/database/effects/README.md
- [ ] PR description: what shipped, AC evidence, deviations, manual check
```

## 10. Manual check

1. Open the dogfood project on the Metadata page. Add a field "Album code": it appears at once, selected.
2. Rename it to "Album": the row reads Album at once.
3. Delete it: the row leaves at once and the selection clears.
4. Open a Source whose type suggests a field you renamed: the board shows the new label.

## 11. Risks and stop conditions

| Risk | Mitigation |
| --- | --- |
| A field delete now names `metadata_field` in `deleted` | No `switch` over `CatalogDeletedEntity` exists at the planning base; `evict(_:ids:)` and `deletedIDs(of:)` take any case |
| S18-10 adds `CatalogDeletedEntity.evidenceGraph` and a `Deleted` registry entry | Whichever lands second rebases; keep the cases in sorted wire-key order (D-7) |

**Stop and report if:**

- `metadatafields.Delete` no longer returns `rowchange.Deleted("metadata_field", …)`.
- `MetadataModel` writes fields anywhere other than `submit()` and `confirmPendingImpact()`, or another feature calls `createMetadataField` or `updateMetadataField`.
- T-3 counts more than one read per write with the declared patches in place.
- An exhaustive `switch` over `CatalogDeletedEntity` needs behavior for `.metadataField` other than doing nothing.
- A key other than `.sourceWorkspace` and `.citationsByArtifact` reads `.deletedMetadataField` or `CatalogMutationKind.boardVocabulary` for the delete.
- A board value (`CatalogSourceWorkspace`, `CatalogListedCitation`) holds a field id outside its `CatalogMetadataEntry` rows.

## 12. Open questions

None.

## 13. PR

**Title:** S18-09 — The Metadata fields list uses the declared row patch
**Body:** objective in one sentence; what shipped against each US; AC evidence; deviations from the plan; manual check; `Plan: docs/deployment-plan/spike-18/prs/S18-09-metadata-fields-row-patch.md`.
