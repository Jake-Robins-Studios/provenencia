# S20-26 — Deletes and creates reach the cache through their effects

**Status:** Draft
**Spike / slice:** Spike 20 · Batch 9 — Writes say what they changed
**Map row:** [`../deployment-plan.md`](../deployment-plan.md#pr-map)
**Brief:** — (no chrome change: every list and page looks and reads as it does today)
**Board:** —
**Depends on:** —
**Blocks:** S20-27
**Branch:** `s20-26-deletes-creates-through-effects`
**Version bump:** patch — a behavior-preserving rework of how shipped writes reach the cache ([`docs/versioning.md`](../../../versioning.md))
**Skills to load:** [`add-workspace-place`](../../../../.agents/skills/add-workspace-place/SKILL.md), [`add-audit-scope`](../../../../.agents/skills/add-audit-scope/SKILL.md) (the effects registry), [`add-ffi-handler`](../../../../.agents/skills/add-ffi-handler/SKILL.md) (handler tests only), [`add-swift-test`](../../../../.agents/skills/add-swift-test/SKILL.md)
**Rules that bind:** `.cursor/rules/go-tests.mdc`, `.cursor/rules/swift-tests.mdc`, `.cursor/rules/macos-client.mdc`, `.cursor/rules/catalog-audit.mdc`
**Context:** working rules "(Batch 9) A client mutation carries the rows a write returned, and nothing more" and "(Batch 9) Where a mutation and a re-read both reach a row, the re-read stays"; the map's [S20-26 scope entry](../deployment-plan.md#s20-26--deletes-and-creates-reach-the-cache-through-their-effects); [`catalog-caches.md`](../../../catalog-caches.md); [`core/database/effects/README.md`](../../../../core/database/effects/README.md)
**Planned:** 2026-12-10 against `main` @ `603a27e`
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

Four writes still reach the app's cache through a client mutation or an empty re-read where the engine's `WriteEffects` can say what changed. After this PR, an Artifact delete reports the Artifact's id and the Source page drops the row from the effects; a Source create or copy reaches the Sources list once, through the one-row `source_holdings` re-read; a deleted Person, Event, Place or Organization leaves its Conclusion list with no read; and a Source type's citation-format write reports `metadata_field_usage` instead of `source_vocabulary`, so the Metadata fields list no longer follows `source_vocabulary` and a field write reads it zero times.

**Why now.** Batch 9 of Spike 20 (from the catalog query layer idea file, pulled in 2026-12-10 and deleted). S20-27 builds on the Metadata fields list's follows and the Source shell patch this PR settles.

**What stays.** Every list and page shows what it shows today, in the same order. `.updatedSource`, `.changedSourceType`, `.createdSourceType`, `.updatedSourceType`, `.createdMetadataField`, `.updatedMetadataField`, `.wroteTypeSuggestions`, `.changedCitationFormats` and `.wroteSourcePage` stay.

## 2. User stories

**US-1.** As a researcher, when I delete an Artifact on a Source page, its row leaves the page at once, as today.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-1.1 | `DeleteArtifact` on Artifact `a1` of Source `s1` | Effects: `deleted` `artifact` `[a1]`, and `source_holdings` `[s1]` as today |
| AC-1.2 | A cached Source page holds `a1`, `a2`; effects `deleted` `artifact` `[a1]` applied with no mutation | The page holds `a2`, `artifactMetadata["a1"]` is gone; the patch alone makes no read |
| AC-1.3 | Same effects; another cached Source page holds neither id | That page's value and revision are unchanged |

**US-2.** As a researcher, when I add or copy a Source, its row appears in the Sources list once.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-2.1 | `CreateSource`, and `CopySource`, in Go | Each reply's effects hold `source_holdings` with the new Source's id |
| AC-2.2 | Sources list warmed with `s1`, `s2`; Add Source saves `Deed` | The list holds three rows, `Deed` last; `listSources(sourceIDs:)` ran once with the new id; the whole list was not read |
| AC-2.3 | Copy Source from a Source page while the Sources list is hidden | Reopening the list shows the copy |
| AC-2.4 | A rename on a Source page (`.updatedSource`) | The list row shows the new title with no read, as today |

**US-3.** As a researcher, when a Person (or Event, Place, Organization) is deleted, its row leaves the list with no list read.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-3.1 | Persons list warmed with `h1`, `h2`; effects `handles [h1]`, `deleted handle [h1]` | List holds `h2`; `listConclusionSummaries` was not called |
| AC-3.2 | Effects `handles [h1, h2]`, `deleted handle [h1]` | `h1` dropped; one `listConclusionSummaries` call with ids `[h2]` |
| AC-3.3 | Same as AC-3.1 on the Events, Places and Organizations lists | Same result |

**US-4.** As the engine, a Source type's format write reports what it moved.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-4.1 | A type update that writes only `citation_full` | Lists `[metadata_field_usage]` |
| AC-4.2 | A type update that writes `label` and `citation_short` | Lists `[source_vocabulary, metadata_field_usage]` |
| AC-4.3 | A type update that writes only `label` or `description` | Lists `[source_vocabulary]` |
| AC-4.4 | A type create with a full format; a type create with none | `[source_vocabulary, metadata_field_usage]`; `[source_vocabulary]` |
| AC-4.5 | A type delete | `[metadata_field_usage]`, as today |
| AC-4.6 | Metadata fields list warmed and on screen; effects `lists [source_vocabulary]` | No `listMetadataFields` call |
| AC-4.7 | Effects `lists [metadata_field_usage]` | The visible list reloads once, as today |

## 3. Scope

| In | Covered by |
| --- | --- |
| The `artifacts` effects entry reports `Deleted`; Swift `CatalogDeletedEntity.artifact` | STEP-1, AC-1.1 |
| A list-moving rule by column on an effects entry; `source_types` moves `metadata_field_usage` for its `citation_*` columns | STEP-2, AC-4.1, AC-4.2, AC-4.3, AC-4.4, AC-4.5 |
| `deletedRows` works on `CatalogListRows`; Conclusion lists drop a deleted handle and skip its re-read | STEP-3, AC-3.1, AC-3.2, AC-3.3 |
| The Source page drops deleted Artifacts from the effects; `CatalogSourcePageWrite.deletedArtifact` goes | STEP-4, AC-1.2, AC-1.3 |
| `.createdSource` goes; Add and Copy Source apply their effects alone | STEP-5, AC-2.1, AC-2.2, AC-2.3, AC-2.4 |
| The Metadata fields list stops following `source_vocabulary` | STEP-6, AC-4.6, AC-4.7 |
| The Batch 9 rule written into `catalog-caches.md` and `add-workspace-place`; the docs that name what goes | STEP-7 |

| Out | Home |
| --- | --- |
| A relabel's or a type change's Source pages; `.changedSourceType` becoming `.updatedSource`; `.updatedMetadataField`'s page invalidation | S20-27 |
| The Source types list reloading on a field write (it follows `source_vocabulary`, and is not marked stale when hidden) | [performance possibilities](../../../ideas/performance-possibilities.md#a-field-write-reloads-the-source-types-list) |
| A note delete reported through effects (`.deletedNote` stays) | not planned: the note table reports no `Deleted`, and its patch carries the row the write returned |
| A finer `metadata_field_usage` that names only the fields a format names | not planned: one reload of a visible list per format save |

## 4. Current state

| Area | Where | Today |
| --- | --- | --- |
| Artifacts entry | `core/database/effects/registry.go` `registry["artifacts"]` | No `Deleted`: a delete reports `source_holdings` and no id |
| List knobs | `registry.go` `Effect.Lists`, `ListsOnField`, `ListsOnCreateDelete`, `ListsOnDelete`; `movesLists`, `listsFor`; `validate` | Which lists move depends on one column at most |
| Lists in Resolve | `core/database/effects/resolve.go` `Resolve` (the `eff.movesLists(ch)` loop) | Calls the two helpers |
| Source types entry | `registry.go` `registry["source_types"]` | Every create and update moves `source_vocabulary`, a format-only write included |
| Format columns | `core/database/sourcetypes/formats.go` `formColumns` (`citation_full`, `citation_short`, `citation_list`), `writeStoredTx`; `sourcetypes.go` `updateChange`, `createChange` | An update change names only the columns that differ; a create carries a format column only when it has text |
| Deleted entities, Swift | `macos/App/Features/Workspace/Session/CatalogMutation.swift` `CatalogDeletedEntity` | No `artifact` case; `api/ffi/swift_vocabulary_test.go` `TestSwiftVocabularyMatchesGo` pins it to `effects.DeletedEntities()` |
| Deleted-row patch | `CatalogQueryPatch.swift` `deletedRows(_:of:)` | Patches `[Row]` only; `CatalogListRows` (the Conclusion lists) cannot take it |
| Conclusion lists | `CatalogQueryRegistry.swift` `CatalogQueryDescriptor.conclusionList(kind:row:primaryKind:)` | A deleted handle is in `touchedHandles`, so `mergedRows` reads it and drops the empty answer |
| Follows slots | `CatalogQueryFollows.swift` `CatalogQueryFollows` | No slot leaves out a write's deleted ids |
| List rows | `CatalogListMerge.swift` `CatalogListRows.merge(_:replacing:)` | Drops the named ids that `fresh` lacks |
| Artifact delete, client | `macos/App/Features/Sources/SourcePageModel.swift` (`case .artifact:` in the delete confirm) | `context.applyWrite([.deletedArtifact(id:)], effects:)` |
| Page write | `CatalogSourcePageWrite.swift` `.deletedArtifact(id:)`; `macos/App/Platform/GenealogyStore.swift` `CatalogSourceWorkspace.write(_:)` arm | Removes the Artifact and its `artifactMetadata` |
| Source create | `CatalogMutation.swift` `.createdSource`, `invalidationKind`, `patchedSource`, `createsRow`; `SourcesModel.swift` `create()`; `SourceCopyModel.swift` `copy()` | The row reaches the list twice: `sourceRow()` appends it, and the Default graph's `source_holdings` re-reads it |
| Sources list | `CatalogQueryRegistry.swift` `.sourcesList` arm | Patches `lastUpdated` and `sourceRow()`; merges `source_holdings` by id |
| Fields list | `.metadataFieldsList` arm | Follows `source_vocabulary` and `metadata_field_usage` |
| Types list | `.sourceTypesList` arm | Follows `source_vocabulary` (kept) |
| Fake ids | `macos/App/Platform/FakeStore.swift` `makeSource(fields:)`, `nextArtifactID` | A new Source gets a random id; the fake composes no effects (`swift-tests.mdc`) |
| Tests | `core/database/effects/lists_test.go` `TestResolveLists`; `deleted_handles_test.go` `TestResolveReportsDeleted`; `registry_completeness_test.go` `TestPropertyUsageList`, `TestListsValidate`; `core/database/sourcetypes/formats_test.go` `TestUpdateWithFormats`; `api/ffi/handlers/vocabulary_write_effects_test.go` `TestVocabularyWritesReturnEffects`; `CatalogQueryRegistryTests`; `SourcesModelTests`; `SourceCopyModelTests`; `SourcePageModelTests` | Pin today's behavior; the rows in §8 change |

**Precedent.** The metadata field delete is the whole shape: `registry["source_metadata_fields"]` `Deleted: onDelete(self())`, `CatalogDeletedEntity.metadataField`, and `.deletedRows(CatalogMetadataField.self, of: .metadataField)` on `.metadataFieldsList`. `ListsOnField` is the precedent for a knob that narrows which changes move `Lists`. `FakeStore.nextArtifactID` is the precedent for a scripted id.

## 5. Decisions

| ID | Decision | Why | Rejected |
| --- | --- | --- | --- |
| D-1 | `registry["artifacts"]` gains `Deleted: onDelete(self())`; Swift `CatalogDeletedEntity` gains `case artifact = "artifact"`, not hidden-capped; no descriptor declares `deletedWith: .artifact` | As the field delete does; no per-Artifact key exists | — |
| D-2 | A new knob `Effect.FieldLists []FieldLists` moves lists by column: a create or update that writes one of an entry's `Fields` moves its `Lists`; an update moves the effect's own `Lists` only when it writes a column no `FieldLists` names; a delete ignores `FieldLists` | The format columns move a different list from the rest of the row | A `source_types`-only branch in `Resolve` — a rule outside the registry |
| D-3 | `movesLists` and `listsFor` fold into one `Effect.listsOf(ch) []List` that applies all four knobs | One function answers "which lists"; `FieldLists` changes both questions | Keep both and add a third helper |
| D-4 | `source_types`: `FieldLists: []FieldLists{{Fields: citation_full, citation_short, citation_list; Lists: metadata_field_usage}}`; `Lists` and `ListsOnDelete` stay | A format names fields, so it moves the fields' `usedBy`; label, description and icon move `source_vocabulary` | — |
| D-5 | `deletedRows` takes the cached value's type, as `lastUpdated` does: `deletedRows<Rows: CatalogRemovableRows>(_: Rows.Type, of:)`; `[Row]` and `CatalogListRows<Row>` conform | One patch for both list shapes | A second patch for `CatalogListRows` |
| D-6 | A follows slot `.excludingDeleted(CatalogQueryFollows, CatalogDeletedEntity)` reports the base slot's ids less the write's deleted ids of that entity; the Conclusion lists' `mergedRows` follows `.excludingDeleted(.touchedHandles, .handle)` | A deleted row needs no read; `touchedHandles` itself stays whole for the pages that follow it | Dropping deleted ids from `touchedHandles` — a page that shows the deleted handle must still reload |
| D-7 | The Source page drops deleted Artifacts by a patch `CatalogQueryPatch.deletedArtifacts()` following `.deleted(.artifact)`, run on every cached `.sourceWorkspace` key, through `CatalogSourceWorkspace.removeArtifacts(ids:)` | The ids name no Source; a page that lacks them is unchanged | An `ownKey` patch keyed on `source_holdings` — two slots for one fact |
| D-8 | The Artifact delete applies `context.session.apply(effects)` with no mutation; `CatalogSourcePageWrite.deletedArtifact` goes | Working rule (Batch 9) one | — |
| D-9 | `.createdSource` goes; Add Source and Copy Source apply `session.apply(effects)`. `.sourceRow()` stays and patches `.updatedSource` and `.changedSourceType` only | Working rule (Batch 9) two for the create; rule one keeps a patch-only row mutation, and a rename reports no read the list follows | Dropping `.sourceRow()` — a rename would stay stale |
| D-10 | `FakeStore` gains `nextSourceID: String?` (used then cleared by `makeSource`), so a test scripts `nextWriteEffects` with the new id | `swift-tests.mdc`: the fake scripts effects and composes none; as `nextArtifactID` | The fake adding `source_holdings` itself |
| D-11 | `.metadataFieldsList` drops its `source_vocabulary` refresh and keeps `metadata_field_usage` | Its rows reach it through `.createdMetadataField`, `.updatedMetadataField` and `deletedRows`; `usedBy` moves only with `metadata_field_usage` after D-4 | — |
| D-12 | Lands on `main` as it stands; if S20-12 lands first, D-5's and D-6's lines go into `conclusionList(kind:list:)` instead | The map links no dependency; S20-12's plan names this addition | — |

**Rules this plan bends.** None. The map's Batch 9 rule two and S20-26 scope entry said `.sourceRow()` goes; planning found a rename needs it, so both now say only `.createdSource` goes (map edit in the planning commit).

## 6. Design

### Codebase fit

| New *(this PR adds)* | Kind | Closest existing | Why not reuse or extend it |
| --- | --- | --- | --- |
| `effects.FieldLists` *(new)*, `Effect.FieldLists` *(new)* | type, field | `Effect.ListsOnField` | `ListsOnField` gates `Lists` on one column; this moves another list for other columns |
| `Effect.listsOf` *(new)* | func | `movesLists`, `listsFor` | Replaces both |
| `CatalogDeletedEntity.artifact` *(new)* | case | `.metadataField` | Extends the enum |
| `CatalogRemovableRows` *(new)*: `mutating func removeRows(ids: Set<String>) -> Bool` | protocol | `CatalogLastUpdatedRows` | Same pattern; `Array` forwards to `removeAll(ids:)` (`IdentifiableRows.swift`), `CatalogListRows` to `merge([], replacing:)` |
| `CatalogQueryFollows.excludingDeleted` *(new)* | case | `.anyOf` | A combinator like `anyOf`; `isCatalogWide` false, `requireRowIDs` checks the base |
| `CatalogQueryPatch.deletedArtifacts()` *(new)* | patch | `sourcePageWrite()`, `deletedRows` | Edits a page value, not a list, and reads no mutation |
| `CatalogSourceWorkspace.removeArtifacts(ids:) -> Bool` *(new)* | func | the `.deletedArtifact` arm of `write(_:)` | Its body moves here |
| `FakeStore.nextSourceID` *(new)* | test hook | `nextArtifactID` | Same shape |

**Builds on.** The effects registry (`add-audit-scope`), `CatalogQueryPatch`/`CatalogQueryFollows` (`add-workspace-place`), `deletedRows`.
**Deletes.** `Effect.movesLists`, `Effect.listsFor`; `CatalogSourcePageWrite.deletedArtifact` and its `write(_:)` arm; `CatalogMutation.createdSource` and its arms in `invalidationKind`, `patchedSource`, `createsRow`; the `.list(.sourceVocabulary)` refresh on `.metadataFieldsList`; the `.createdSource` sentences in `catalog-caches.md`, `add-workspace-place` and `macos-client-patterns.md`.
**Next adds.** S20-27 follows a keyed read on `.sourceWorkspace` beside `deletedArtifacts()`. A later entity whose rows leave a cached page reports `Deleted` and adds one patch like `deletedArtifacts()`; a list adds `.deletedRows(Rows.self, of:)`.

### Reach

| New path or state | Destination | Checked |
| --- | --- | --- |
| `deleted` `artifact` ids reach every cached Source page, a hidden or stale one included | `deletedArtifacts()` → `removeArtifacts(ids:)` | A page lacking the ids returns false; a stale page stays stale (`patchCached`); a first load in flight reloads (`patchCached` answers `.needsReload`) |
| A new Source's row arrives by the merged re-read, not a patch | `.sourcesList` `.merged` | A hidden list with a value merges; a stale or loading one takes its hidden policy and reloads on show (AC-2.3) |
| A deleted handle reaches a Conclusion list by patch only | `conclusionList` | Absent id: no change; merged handle (`merged_into_id`, not deleted) still re-read and dropped as today |

### Scale

At the map's Scale (16,000 persons; a Source page of 500 Artifacts; 50 hidden pages):

- **Artifact delete:** one id. A delete that removes several Artifacts (a graph delete taking the Artifacts only it linked, `deleteimpact` cascade `ViaLeavesNoGraph`) names each, at most 500. `deletedArtifacts()` runs on at most 51 cached pages, each a `Set` lookup per Artifact: about 25,500 lookups, no read.
- **Conclusion list:** a write that deletes N handles removes them in one `merge([], replacing:)` (one pass over 16,000 rows above 16 ids, `indexedMergeLimit`) and makes no read for them; today it reads N ids and gets none back.
- **Source create:** one `listSources(sourceIDs: [id])` of one row, in place of a patch (rule two accepts this).
- **Field write:** zero `listMetadataFields` reads, from one when the list is visible. **Format write:** one reload of a visible fields list or a stale mark, as today; the types list no longer reloads for it.

### Edges

- **Assumptions.** `Resolve` dedupes lists through `listed`, so an entry and a `FieldLists` entry naming the same list report it once (T-3). An update change names only the columns that differ (`rowchange.Updated`), so `FieldLists` sees what the write moved. `deletedRows` and `deletedArtifacts()` are idempotent: applying the same effects twice changes nothing the second time (T-8, T-10).
- **Neighbors.** Type update of `description` or `icon_key` only → `[source_vocabulary]`; of `label` and a format → both lists; a format save whose text is unchanged → no change, no lists (T-3, T-4). A merged handle → still re-read (AC-3.2's neighbor, T-9).
- **Removed inputs.** A Source type create that copies formats (`CopySourceType`) names fields, so it now reports `metadata_field_usage` and the fields list reloads (AC-4.4). A field create moves no `usedBy`; a field relabel returns its row with `usedBy` (`metadatafields.Update`). The Default graph's `evidence_graphs` create reports `source_holdings` for the new Source through `onField("source_id", …)` (T-2).
- **Other writers.** `source_types` citation columns: `sourcetypes.writeStoredTx` (update), `createChange` (create, copy), `Delete`; all go through the one entry. Artifacts deleted: `artifacts.Delete` and graph-delete cascades; all report through the entry. Metadata fields: only `MetadataModel` writes them from the app, with its mutation.
- **Real data.** None — no seeded table drives a rule here.
- **Untrusted size.** None — every list is the engine's own reply.

### Schema

None — no catalog change.

### Go core

| Package | Change |
| --- | --- |
| `core/database/effects` | `type FieldLists struct { Fields []string; Lists []List }` *(new)*; `Effect.FieldLists []FieldLists` *(new)*; `func (e Effect) listsOf(ch rowchange.Change) []List` *(new)* replacing `movesLists` and `listsFor`; `validate`: `FieldLists` needs `Lists`, not with `ListsOnField` or `ListsOnCreateDelete`, each entry with `Fields` and declared `Lists`; `Resolve` calls `listsOf`. `registry["artifacts"]` and `registry["source_types"]` per D-1, D-4. Doc comments on `ListSourceVocabulary` and `ListMetadataFieldUsage` say which type columns move each |

### FFI

None — no proto change; `WriteEffects.deleted` carries a new entity string, `artifact`.

### macOS

| Building block | Home | Change |
| --- | --- | --- |
| `CatalogDeletedEntity` | `CatalogMutation.swift` | `case artifact = "artifact"` |
| `CatalogMutation` | `CatalogMutation.swift` | `.createdSource` goes (D-9) |
| `CatalogRemovableRows` | `CatalogQueryPatch.swift` | Protocol and the two conformances (D-5) |
| `deletedRows`, `deletedArtifacts()` | `CatalogQueryPatch.swift` | D-5, D-7 |
| `excludingDeleted` | `CatalogQueryFollows.swift` | D-6 |
| Descriptors | `CatalogQueryRegistry.swift` | `conclusionList`: `.deletedRows(CatalogListRows<Row>.self, of: .handle)` after `lastUpdated`, `mergedRows` follows `.excludingDeleted(.touchedHandles, .handle)`; `.sourceTypesList` and `.metadataFieldsList`: `.deletedRows([Row].self, …)`; `.metadataFieldsList` drops the `source_vocabulary` refresh; `.sourceWorkspace` patches `[.updatedSourceShell(), .sourcePageWrite(), .deletedArtifacts()]`; the arm comments say what each now follows |
| Page value | `GenealogyStore.swift` `CatalogSourceWorkspace` | `removeArtifacts(ids:)`; the `write(_:)` arm goes |
| Callers | `SourcePageModel.swift`, `SourcesModel.swift`, `SourceCopyModel.swift` | `session.apply(effects)` (D-8, D-9) |
| Fake | `FakeStore.swift` | `nextSourceID` (D-10) |

States: unchanged. Accessibility: unchanged.

### Strings

None — no copy changes.

## 7. Steps

**STEP-1 — The engine reports a deleted Artifact**
Files: `core/database/effects/registry.go`, `deleted_handles_test.go`, `api/ffi/handlers/source_write_effects_test.go`, `CatalogMutation.swift`. Skill: `add-audit-scope`.
Do: D-1 in Go and the Swift case together (the pin test needs both). Add T-1, T-2.
Check: `scripts/test.sh go ./core/database/effects ./api/ffi/...` passes; `TestSwiftVocabularyMatchesGo` passes.

**STEP-2 — A format write moves `metadata_field_usage`**
Files: `registry.go`, `resolve.go`, `lists_test.go`, `registry_completeness_test.go`, `core/database/sourcetypes/formats_test.go`, `api/ffi/handlers/vocabulary_write_effects_test.go`, `core/database/effects/README.md`.
Do: D-2, D-3, D-4. `TestPropertyUsageList` calls `listsOf`. The README's list paragraph names the four knobs and the `source_types` example.
Check: `scripts/test.sh go ./core/database/... ./api/ffi/...` passes, T-3 to T-6 included.

**STEP-3 — Conclusion lists drop a deleted handle with no read**
Files: `CatalogQueryPatch.swift`, `CatalogQueryFollows.swift`, `CatalogListMerge.swift`, `CatalogQueryRegistry.swift`, `CatalogQueryRegistryTests.swift`. Skill: `add-workspace-place`.
Do: D-5, D-6; update the two existing `deletedRows` calls.
Check: `scripts/test.sh swift -only-testing:ProvenenciaTests/CatalogQueryRegistryTests -only-testing:ProvenenciaTests/CatalogListMergeTests` passes (T-7 to T-9).

**STEP-4 — The Source page drops a deleted Artifact from the effects**
Files: `CatalogQueryPatch.swift`, `CatalogQueryRegistry.swift`, `GenealogyStore.swift`, `CatalogSourcePageWrite.swift`, `SourcePageModel.swift`, `CatalogQueryRegistryTests.swift`, `SourcePageModelTests.swift`.
Do: D-7, D-8. In `sourcePageWritePatchesTheWorkspace`, the two `.deletedArtifact` writes go and T-10 covers them. Each `SourcePageModelTests` Artifact-delete test that scripts `nextWriteEffects` adds `deleted: [CatalogWriteEffectsDeleted(entity: .artifact, ids: [<its id>])]`.
Check: `scripts/test.sh swift -only-testing:ProvenenciaTests/CatalogQueryRegistryTests -only-testing:ProvenenciaTests/SourcePageModelTests` passes; `rg "deletedArtifact" macos` finds nothing.

**STEP-5 — A new Source reaches the list through its re-read**
Files: `CatalogMutation.swift`, `CatalogQueryPatch.swift` (`sourceRow()` doc), `SourcesModel.swift`, `SourceCopyModel.swift`, `FakeStore.swift`, `CatalogQueryRegistryTests.swift`, `SourcesModelTests.swift`, `SourceCopyModelTests.swift`.
Do: D-9, D-10. `applyCreatedSourceInsertsRow` becomes T-11. The mutation lists in `invalidationsComeFromRegistrySpecs`, `noMutationReachesAConclusionKey` and the grades test drop `.createdSource`; `sourceTypeUsageRestatesTheTypesList` drops its `.createdSource` line. `SourcesModelTests`' create test and `SourceCopyModelTests.copyInsertsTheReturnedRow` and `copyRefreshesSourcesList` script `nextSourceID` and `nextWriteEffects` with `source_holdings`, and the create test drops its "applied again" block.
Check: `scripts/test.sh swift -only-testing:ProvenenciaTests/CatalogQueryRegistryTests -only-testing:ProvenenciaTests/SourcesModelTests -only-testing:ProvenenciaTests/SourceCopyModelTests` passes; `rg "createdSource\b" macos` finds nothing.

**STEP-6 — The Metadata fields list stops following `source_vocabulary`**
Files: `CatalogQueryRegistry.swift`, `CatalogMutation.swift` (`CatalogList.sourceVocabulary` doc), `CatalogQueryRegistryTests.swift`.
Do: D-11; rewrite `applyFieldCRUDInvalidatesMetadataList` as T-12.
Check: `scripts/test.sh swift -only-testing:ProvenenciaTests/CatalogQueryRegistryTests` passes.

**STEP-7 — Docs, version**
Files: `docs/catalog-caches.md`, `.agents/skills/add-workspace-place/SKILL.md`, `docs/macos-client-patterns.md`, `VERSION`, `core/version.go`, `macos/Provenencia.xcodeproj` (`MARKETING_VERSION`), `completed.md`, `deployment-plan.md`, this plan.
Do: `catalog-caches.md` (Swift caches) and `add-workspace-place` (Patch row and the Source page bullets) state the Batch 9 rule in one sentence each: a client mutation carries the rows a write returned and nothing more; what else a write made stale reaches the cache through its `WriteEffects`. Every sentence naming `.createdSource`, `.deletedArtifact` or the fields list's `source_vocabulary` follow says what replaced it; `macos-client-patterns.md` adds `artifact` to the `deleted` entities it lists. Patch bump. The DoD's docs lines.
Check: `scripts/lint.sh` prints `lint: PASS`.

Commits: one per behavior, a full imperative sentence ("Report a deleted Artifact so the Source page drops it from the effects.").

## 8. Tests

| ID | Layer | File · test | Case: input → expected | Covers |
| --- | --- | --- | --- | --- |
| T-1 | Go | `core/database/effects/deleted_handles_test.go` `TestResolveReportsDeleted` | New rows: an artifact delete → `{artifact, [a]}`; an artifact create or update → nil | AC-1.1, D-1 |
| T-2 | Go | `api/ffi/handlers/source_write_effects_test.go` `TestSourceCreatesAndArtifactDeletesReportTheirRows` *(new)* | `CreateSource` and `CopySource` → `source_holdings` holds the new id; `DeleteArtifact` → `deletedIDs(eff, "artifact") == [a]` and `source_holdings` holds the Source | AC-1.1, AC-2.1 |
| T-3 | Go | `core/database/effects/lists_test.go` `TestResolveLists` | New rows: type update `citation_full` → `[metadata_field_usage]`; `label`+`citation_short` → `[source_vocabulary, metadata_field_usage]`; `description` → `[source_vocabulary]`; create with `citation_full` → both; type delete with format fields → `[metadata_field_usage]` | AC-4.1, AC-4.2, AC-4.3, AC-4.4, AC-4.5, D-2 |
| T-4 | Go | `core/database/sourcetypes/formats_test.go` `TestUpdateWithFormats` | The first subtest's lists → `[metadata_field_usage]` | AC-4.1, D-4 |
| T-5 | Go | `api/ffi/handlers/vocabulary_write_effects_test.go` `TestVocabularyWritesReturnEffects` | `setFormats` → `[metadata_field_usage]`; the rest unchanged | AC-4.1, AC-4.3 |
| T-6 | Go | `core/database/effects/registry_completeness_test.go` `TestListsValidate` | `FieldLists` without `Lists`, with `ListsOnField`, with `ListsOnCreateDelete`, with an empty `Fields` or an undeclared list → error; `source_types` validates | D-2 |
| T-7 | Swift | `CatalogListMergeTests` `removeRowsDropsNamedIDs` *(new)* | `CatalogListRows` of 3 rows, remove 1 → 2 rows in order, true; absent id → false; above `indexedMergeLimit` ids → same result | D-5 |
| T-8 | Swift | `CatalogQueryRegistryTests` `aDeletedHandleLeavesEachConclusionListWithNoRead` *(new)*, over the four list keys | AC-3.1 and AC-3.2 cases; applying the effects twice changes nothing | AC-3.1, AC-3.2, AC-3.3, D-6 |
| T-9 | Swift | `CatalogQueryRegistryTests` `excludingDeletedLeavesOutTheDeletedIDs` *(new)* | `.excludingDeleted(.touchedHandles, .handle)` over `handles [h1,h2]`, `deleted handle [h1]` → `[h2]`; with a merge only (no deleted) → `[h1,h2]` | D-6 |
| T-10 | Swift | `CatalogQueryRegistryTests` `deletedArtifactsLeaveEveryCachedSourcePage` *(new)* | Two cached pages; effects `deleted artifact [a3]` → the holder drops `a3` and its metadata, revision +1; the other unchanged; `deleted artifact ["nope"]` → no change; no `getSourceWorkspace` call | AC-1.2, AC-1.3, D-7 |
| T-11 | Swift | `CatalogQueryRegistryTests` `aCreatedSourceArrivesByItsReRead` (replaces `applyCreatedSourceInsertsRow`) | Effects `source_holdings [s2]`, store holds `s2` → list `[Alpha, New Row]`, `listSourcesByIDCalls == [["s2"]]`, no whole-list read | AC-2.2, D-9 |
| T-12 | Swift | `CatalogQueryRegistryTests` `applyFieldCRUDInvalidatesMetadataList` (rewritten) | `lists [source_vocabulary]` with and without `.updatedMetadataField` → no `listMetadataFields` call, the row patched; the types list still reloads | AC-4.6, D-11 |
| T-13 | Swift | `SourcesModelTests` (the create test), `SourceCopyModelTests` `copyInsertsTheReturnedRow`, `copyRefreshesSourcesList` | Scripted `nextSourceID` + `source_holdings` → the row appears; one by-id read | AC-2.2, AC-2.3, D-10 |
| T-14 | Swift | `CatalogQueryRegistryTests` `applyUpdatedSourcePatchesListAndWorkspace` (unchanged) | Rename patches the row with no read | AC-2.4 |
| T-15 | Swift | `CatalogQueryRegistryTests` `metadataFieldUsageRevalidatesAVisibleFieldsList` (unchanged) | One reload | AC-4.7 |

Must stay green: everything `scripts/gate.sh` runs. Most likely to break: `CatalogQueryRegistryTests`, `SourcePageModelTests`, `SourcesModelTests`, `TestSwiftVocabularyMatchesGo`, `TestResolveLists`.

## 9. Definition of done

```
- [ ] Every AC in §2 is true: test name or manual check line for each
- [ ] Every T-# in §8 exists and passes
- [ ] scripts/lint.sh prints lint: PASS before the implementer reports; the orchestrator's gate.sh --no-perf run, beside review, prints gate: PASS (no perf) (gofmt, go vet, go test, go-verify, Xcode tests with no Swift warning, catalog and plan-doc checks); the orchestrator's one full run on the head merged with main prints gate: PASS (go-perf runs when the branch changes `api/`, `core/` (`core/version.go` aside), `go.mod`, `go.sum`, or the scripts the perf run goes through (`scripts/perf.sh`, `scripts/perf-report.py`, `scripts/test.sh`, `scripts/lib/checks.sh`))
- [ ] No Out line was implemented; no code outside §4 / §6 was refactored
- [ ] New user-facing copy is in L10n + Localizable.xcstrings; no stale strings left (none expected)
- [ ] Sweep: `createdSource`, `deletedArtifact`, `movesLists`, `listsFor` `rg`'d across `.agents/`, `.cursor/rules/`, `docs/*.md`, `core/database/effects/README.md` and `L10n.swift` with no hit left; `scripts/check-guidance-names.py` passes (lint.sh runs it)
- [ ] Every row of **Rules this plan bends** has the user's answer, and its rule is updated (none)
- [ ] UI matches the brief inventory; no new kit primitive (no chrome change)
- [ ] Version bump: patch (VERSION, core/version.go, MARKETING_VERSION together)
- [ ] This plan: Status → Landed in #N (date); a Landed note lists every difference from the plan
- [ ] deployment-plan.md: map row status; completed.md: one short paragraph of what shipped
- [ ] Brief moved to spike-N/design/archive/ (none: not gated)
- [ ] Domain doc updated: catalog-caches.md, add-workspace-place, macos-client-patterns.md, core/database/effects/README.md (STEP-2, STEP-7)
- [ ] PR description: what shipped, AC evidence, deviations, manual check
```

## 10. Manual check

On a project with a few Sources, People and fields:

1. Open a Source with two Artifacts. Delete one. Its row leaves at once; the page shows the other; the Sources list's cover and "has Artifact" read right when you go back.
2. On the Sources list, add a Source. Go back to the list: the new row appears once. Copy a Source from its page; the copy appears once in the list.
3. Rename a Source on its page; the list shows the new title.
4. Unpromote a person's last member (or delete the Subject) so the Person is deleted; open People: the row is gone.
5. On the Metadata fields page, add a field and relabel it: the rows update with no flicker of a reload. On a Source type page, save a citation format that names a field; back on Metadata fields, that field's "used by" count includes the type.

## 11. Risks and stop conditions

| Risk | Mitigation |
| --- | --- |
| A test or view relied on the new Source row being in the list synchronously | AC-2.2 and AC-2.3 cover both entry points; both navigate to the new page after save |
| A Go cache derives from `source_vocabulary` and misses format writes | None does at the planning base (`graphcache.OnList` is used only for `name_rules`) |

**Stop and report if:**

- `CreateSource` or `CopySource` does not report `source_holdings` for the new Source (T-2 fails): D-9 rests on it.
- A Go reader other than the app (`graphcache.OnList`, a `Set.Has` call) follows `ListSourceVocabulary` at your base: D-4 would leave it stale.
- A Swift key other than `.metadataFieldsList` needs a format write's `source_vocabulary` to stay right (a test fails for that reason).
- `CatalogListRows.merge([], replacing:)` does not drop the ids (T-7): D-5's conformance needs another body.

## 12. Open questions

None.

## 13. PR

**Title:** S20-26 — Deletes and creates reach the cache through their effects
**Body:** objective in one sentence; what shipped against each US; AC evidence; deviations from the plan; manual check; `Plan: docs/deployment-plan/spike-20/prs/S20-26-deletes-creates-through-effects.md`.
