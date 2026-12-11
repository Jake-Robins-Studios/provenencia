# S20-26 — Deletes and creates reach the cache through their effects

**Status:** Landed in #1250 (2026-12-11)
**Landed:** Base `84d5703`. The version bump is 0.81.1 to 0.81.2 (`main` had moved from the plan's 0.78.0). `CatalogRemovableRows` does not inherit `Sendable` (an `Array` conditional conformance cannot depend on the marker protocol), so `deletedRows` takes `Rows: CatalogRemovableRows & Sendable`, and `removeRows(of:ids:)` takes a `Set<String>`. `TestPropertyUsageList` was in `registry_completeness_test.go`; its rows moved into `TestResolveLists`. Tests the Steps did not name were updated to the new contract: `SourcePageModelTests.noteDeleteWaitsForConfirm` and `addRowPickerSeesFieldCreatedElsewhere`, `SourcesModelTests`' two other create tests, and in `CatalogQueryRegistryTests` `applyTypeCRUDInvalidatesTypesList`, `addingVocabularyLeavesCachedSourcePagesAlone`, `listFamiliesReachTheirKeys`, `lastUpdatedPatchesAreDeclaredOnTheConclusionListsAndSources` and the Conclusion-list follows pin.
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
**Review:** [`S20-26-deletes-creates-through-effects.review.md`](S20-26-deletes-creates-through-effects.review.md) — two rounds; no open blocker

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

Some writes still reach the app's cache through a client mutation, or through a re-read that comes back empty, where the engine's `WriteEffects` can say what changed. After this PR, a deleted Artifact, note, Observation, Source or handle leaves every cached list and page through the write's `deleted` ids, with no read; a new Source reaches the Sources list once, through its one-row `source_holdings` re-read; and a Source type's citation-format write reports `metadata_field_usage` instead of `source_vocabulary`, so the Metadata fields list stops following `source_vocabulary` and a field write reads it zero times. The engine declares which lists a change moves as column paths, the way it already declares reads and search documents.

**Why now.** Batch 9 of Spike 20 (from the catalog query layer idea file, pulled in 2026-12-10 and deleted). S20-27 builds on the fields list's follows and the Source shell patch this PR settles.

**What stays.** Every list and page shows what it shows today, in the same order. `.updatedSource`, `.changedSourceType`, `.createdSourceType`, `.updatedSourceType`, `.createdMetadataField`, `.updatedMetadataField`, `.wroteTypeSuggestions`, `.changedCitationFormats` and `.wroteSourcePage` stay. Every write reports the lists it reports today, except a Source type's format write.

## 2. User stories

**US-1.** As a researcher, when I delete an Artifact or a note on a Source page, its row leaves at once, as today.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-1.1 | `DeleteArtifact` on `a1` of Source `s1`; `DeleteSourceNote` on `n1` | Effects hold `deleted` `artifact` `[a1]` (and `source_holdings` `[s1]` as today); `deleted` `source_note` `[n1]` |
| AC-1.2 | A cached Source page holds Artifacts `a1`, `a2` and note `n1`; effects `deleted artifact [a1]`, then `deleted source_note [n1]`, with no mutation | `a1` and `artifactMetadata["a1"]` go, then `n1`; no read |
| AC-1.3 | The same effects; another cached Source page holds neither id | Its value and revision are unchanged |
| AC-1.4 | `DeleteObservation` on `o2` in graph `g-1`, shown | Effects hold `deleted` `observation` `[o2]`; the graph drops `o2` with no graph read, as today |

**US-2.** As a researcher, a Source I add, copy or delete appears in or leaves the Sources list once.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-2.1 | `CreateSource`, and `CopySource`, in Go | Each reply's effects hold `source_holdings` with the new Source's id |
| AC-2.2 | Sources list warmed with `s1`, `s2`; Add Source saves `Deed` | Three rows, `Deed` last; one `listSources(sourceIDs:)` call with the new id; no whole-list read |
| AC-2.3 | Copy Source from a Source page while the Sources list is hidden | Reopening the list shows the copy |
| AC-2.4 | A rename on a Source page (`.updatedSource`) | The list row shows the new title with no read, as today |
| AC-2.5 | Effects `source_holdings [s1]`, `deleted source [s1]` | The row leaves; no `listSources` call of any kind |

**US-3.** As a researcher, a deleted Person (or Event, Place, Organization) leaves its list with no list read.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-3.1 | Persons list warmed with `h1`, `h2`; effects `handles [h1]`, `deleted handle [h1]` | List holds `h2`; `listConclusionSummaries` not called |
| AC-3.2 | Effects `handles [h1, h2]`, `deleted handle [h1]` | `h1` dropped; one `listConclusionSummaries` call with ids `[h2]` |
| AC-3.3 | AC-3.1 on the Events, Places and Organizations lists, one of them hidden | Same result; the hidden list is not read |

**US-4.** As the engine, a write reports the lists its columns move.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-4.1 | A type update that writes only `citation_full` | `[metadata_field_usage]` |
| AC-4.2 | A type update that writes `label` and `citation_short` | `[source_vocabulary, metadata_field_usage]` |
| AC-4.3 | A type update that writes only `description` or `icon_key` | `[source_vocabulary]` |
| AC-4.4 | A type create with a full format; with none | `[source_vocabulary, metadata_field_usage]`; `[source_vocabulary]` |
| AC-4.5 | A type delete | `[metadata_field_usage]`, as today |
| AC-4.6 | Every other row of `TestResolveLists` and `TestPropertyUsageList` at the base | The lists it expects today |
| AC-4.7 | Metadata fields list warmed and on screen; effects `lists [source_vocabulary]` | No `listMetadataFields` call |
| AC-4.8 | Effects `lists [metadata_field_usage]` | The visible list reloads once, as today |

## 3. Scope

| In | Covered by |
| --- | --- |
| `artifacts` and `source_notes` report `Deleted`; Swift `CatalogDeletedEntity.artifact` and `.sourceNote` | STEP-1, AC-1.1 |
| Lists declared as column paths (`ListPath`); the four list knobs go; `source_types` moves `metadata_field_usage` for its `citation_*` columns | STEP-2, AC-4.1, AC-4.2, AC-4.3, AC-4.4, AC-4.5, AC-4.6 |
| `deletedRows` takes any removable value; a follows slot that subtracts another; the Conclusion lists and the Sources list drop deleted rows with no read | STEP-3, AC-2.5, AC-3.1, AC-3.2, AC-3.3 |
| The Source page drops deleted Artifacts and notes through `deletedRows`; `.deletedArtifact` and `.deletedNote` go | STEP-4, AC-1.2, AC-1.3 |
| `observations` reports `Deleted`; the Evidence graph drops a deleted Observation through `deletedRows`; `.deletedObservation` goes | STEP-1, STEP-4, AC-1.4 |
| `.createdSource` goes; Add and Copy Source apply their effects alone | STEP-5, AC-2.1, AC-2.2, AC-2.3, AC-2.4 |
| The Metadata fields list stops following `source_vocabulary` | STEP-6, AC-4.7, AC-4.8 |
| The Batch 9 rule in `catalog-caches.md` and `add-workspace-place`; the docs that name what goes | STEP-7 |

| Out | Home |
| --- | --- |
| A relabel's or a type change's Source pages; `.changedSourceType` becoming `.updatedSource`; `.updatedMetadataField`'s page invalidation | S20-27 |
| The Source types list reloading on a field write | [performance possibilities](../../../ideas/performance-possibilities.md#a-field-write-reloads-the-source-types-list) |
| Citation and Observation note deletes through effects | not planned: no cached page drops those rows by a client mutation |
| A `metadata_field_usage` that names only the fields a format names | not planned: one reload of a visible list per format save |

## 4. Current state

| Area | Where | Today |
| --- | --- | --- |
| Deleted ids | `core/database/effects/registry.go` `registry["artifacts"]`, `registry["source_notes"]`, `registry["observations"]` | No `Deleted`: an Artifact delete reports only `source_holdings`; a note or Observation delete no id |
| List knobs | `registry.go` `Effect.Lists []List`, `ListsOnField`, `ListsOnCreateDelete`, `ListsOnDelete`; `movesLists`, `listsFor`; `metadataEffects` (sets `ListsOnCreateDelete`); `validate` (four combination rules) | Four knobs answer "which changes move a list"; every other column-gated job on an entry is a `Path` (`Reads`, `Search`, `Deleted`, `Structure`) |
| Lists in Resolve | `core/database/effects/resolve.go` `Resolve` (the `eff.movesLists(ch)` loop; `Structure` just below is the path shape) | Lists go through the knobs, not a path |
| Guards | `core/database/effects/path.go` `onField`, `onDelete`, `union`, `self` | `onField` fires on any change naming the column, a delete included (a delete names every column); there is no create or update guard |
| Source types | `registry["source_types"]` | Every create and update moves `source_vocabulary`, a format-only write included |
| Format columns | `core/database/sourcetypes/formats.go` `formColumns`, `writeStoredTx`; `sourcetypes.go` `updateChange`, `createChange` | An update change names only the columns that differ; a create carries a format column only when it has text |
| Deleted entities, Swift | `macos/App/Features/Workspace/Session/CatalogMutation.swift` `CatalogDeletedEntity` | No `artifact`, `sourceNote`; `api/ffi/swift_vocabulary_test.go` `TestSwiftVocabularyMatchesGo` pins the enum to `effects.DeletedEntities()` |
| Deleted-row patch | `CatalogQueryPatch.swift` `deletedRows(_:of:)` | `[Row]` only |
| Follows | `CatalogQueryFollows.swift` `CatalogQueryFollows` | `anyOf` is the one combinator |
| Conclusion lists | `CatalogQueryRegistry.swift` `CatalogQueryDescriptor.conclusionList(kind:row:primaryKind:)` | A deleted handle is in `touchedHandles`: `mergedRows` reads it and drops the empty answer |
| Sources list | `.sourcesList` arm | Patches `lastUpdated`, `sourceRow()`; merges `source_holdings` by id, which reads a deleted Source and drops the empty answer |
| Fields list | `.metadataFieldsList` arm | Follows `source_vocabulary` and `metadata_field_usage` |
| Source page | `.sourceWorkspace` arm; `CatalogSourcePageWrite.swift` `.deletedArtifact(id:)`, `.deletedNote(id:)`; `macos/App/Platform/GenealogyStore.swift` `CatalogSourceWorkspace.write(_:)` | A delete patches the page through an id-only client write |
| Evidence graph | `CatalogEvidenceGraphWrite.swift` `.deletedObservation(id:)`; `EvidenceGraphSnapshot.swift` `EvidenceGraphRows.write(_:)`; `CatalogQueryPatch.swift` `evidenceGraphWrite()` (`ownKey(…, coveredBy: .patchedEvidenceGraphs)`: a graph the effects patch and the mutation does not name reloads); `ObservationEntryModel.swift` `deleteObservation(id:)` | The last id-only client delete |
| Callers | `SourcePageModel.swift` (`case .artifact:` in the delete confirm); `SourceNotesSection.swift` `delete(id:)`; `SourcesModel.swift` `create()`; `SourceCopyModel.swift` `copy()` | `applyWrite([.deletedArtifact…])`, `applyWrite([.deletedNote…])`, `apply(effects, .createdSource(…))` |
| `.createdSource` | `CatalogMutation.swift` case and its arms in `invalidationKind`, `patchedSource`, `createsRow` | The row reaches the list twice: `sourceRow()` appends it and the Default graph's `source_holdings` re-reads it |
| Fake ids | `macos/App/Platform/FakeStore.swift` `makeSource(fields:)`, `nextArtifactID` | A new Source gets a random id; the fake composes no effects (`swift-tests.mdc`) |
| Tests | see §8 | Pin today's behavior |

**Precedent.** The metadata field delete is the delete shape: `registry["source_metadata_fields"]` `Deleted: onDelete(self())`, `CatalogDeletedEntity.metadataField`, `.deletedRows(CatalogMetadataField.self, of: .metadataField)`. `Effect.Structure` on `property_terms` (`union(onField("directed", self()), …)`) and `ReadPath` are the list-path shape. `CatalogLastUpdatedRows` (`CatalogLastUpdated.swift`) is the shape of a patch over the cached value's type. `FakeStore.nextArtifactID` is the scripted id.

## 5. Decisions

| ID | Decision | Why | Rejected |
| --- | --- | --- | --- |
| D-1 | `registry["artifacts"]`, `registry["source_notes"]` and `registry["observations"]` gain `Deleted: onDelete(self())`; Swift gains `case artifact = "artifact"`, `case sourceNote = "source_note"` and `case observation = "observation"`, none hidden-capped; no descriptor declares `deletedWith` for them | As the field delete; no per-Artifact or per-note key exists | — |
| D-2 | `Effect.Lists` becomes `[]ListPath{List, Path}`: a change moves the list when its path returns an id, as `Structure` does. `ListsOnField`, `ListsOnCreateDelete`, `ListsOnDelete`, `movesLists`, `listsFor` and their `validate` rules go | One way to say "this column moves this" across reads, search, structure and lists | A fifth knob beside the four |
| D-3 | `path.go` gains `onCreate(inner)` and `onUpdate(inner)` beside `onDelete`; and `onCreateDelete(inner)` = `union(onCreate(inner), onDelete(inner))` | `onField` also fires on a delete, so an update-only column rule needs `onUpdate` | — |
| D-4 | Every entry keeps the lists it moves today, rewritten per the table in Go core; `Resolve` runs each `ListPath` and reports `Set.Lists` in the order of `effects.Lists`, each once | No behavior change outside `source_types` (AC-4.6) | — |
| D-5 | `deletedRows<Rows: CatalogRemovableRows>(_: Rows.Type, of: CatalogDeletedEntity)`; `CatalogRemovableRows.removeRows(of:ids:) -> Bool`. `[Row]` and `CatalogListRows<Row>` ignore the entity (the descriptor binds it); `CatalogSourceWorkspace` switches on it | One patch for "a write deleted these rows", lists and pages alike | A per-type page patch |
| D-6 | `CatalogQueryFollows` gains `indirect case excluding(CatalogQueryFollows, CatalogQueryFollows)`: the first slot's ids less the second's | A set operation beside `anyOf`; the pages that follow `touchedHandles` still get the deleted handle | Dropping deleted ids from `touchedHandles` |
| D-7 | The Conclusion lists follow `.excluding(.touchedHandles, .deleted(.handle))` in `mergedRows` and patch `.deletedRows(CatalogListRows<Row>.self, of: .handle)` after `lastUpdated`. The Sources list merges on `.excluding(.reads(.sourceHoldings), .deleted(.source))` and patches `.deletedRows([CatalogSource].self, of: .source)` | A deleted row needs no read | — |
| D-8 | `.sourceWorkspace` patches `.deletedRows(CatalogSourceWorkspace.self, of: .artifact)` and `(…, of: .sourceNote)`; the Artifact and note deletes apply `context.session.apply(effects)`; `CatalogSourcePageWrite.deletedArtifact` and `.deletedNote` go | Working rule (Batch 9) one | — |
| D-9 | `.createdSource` goes; Add and Copy Source apply `session.apply(effects)`. `.sourceRow()` stays for `.updatedSource` and `.changedSourceType` | Working rule (Batch 9) two; rule one keeps a patch-only row mutation, and a rename reports no read the list follows | Dropping `.sourceRow()` — a rename would stay stale |
| D-10 | `FakeStore.nextSourceID: String?`, used then cleared by `makeSource`; tests script `nextWriteEffects` with it | `swift-tests.mdc`: the fake scripts effects and composes none; as `nextArtifactID` | The fake adding `source_holdings` itself |
| D-11 | `.metadataFieldsList` drops its `source_vocabulary` refresh | Its rows arrive by `.createdMetadataField`, `.updatedMetadataField` and `deletedRows`; `usedBy` moves only with `metadata_field_usage` after D-4 | — |
| D-12 | Lands on `main` as it stands; if S20-12 lands first, D-7's Conclusion lines go into `conclusionList(kind:list:)` | No map dependency; S20-12's plan names this addition | — |
| D-13 | `EvidenceGraphRows: CatalogRemovableRows` (`.observation` arm); `.evidenceGraph` patches `.deletedRows(EvidenceGraphRows.self, of: .observation)`; `deleteObservation(id:)` applies `.wroteEvidenceGraph(graphId:, writes: [])`, and `.deletedObservation` goes | The empty mutation names the graph, so `evidenceGraphWrite()`'s coverage rule holds unchanged and no graph reloads; it carries the rows the write returned: none | Widening `coveredBy` to deleted ids — a second coverage rule |

**Rules this plan bends.** None. The map's Batch 9 rule two and S20-26 scope entry said `.sourceRow()` goes; planning found a rename needs it, so both now say only `.createdSource` goes (map edit in the planning commit).

## 6. Design

### Codebase fit

| New *(this PR adds)* | Kind | Closest existing | Why not reuse or extend it |
| --- | --- | --- | --- |
| `effects.ListPath` *(new)* | type | `ReadPath` | Same shape for lists |
| `onCreate`, `onUpdate`, `onCreateDelete` *(new)* | guards | `onDelete` | The missing actions |
| `CatalogDeletedEntity.artifact`, `.sourceNote` *(new)* | cases | `.metadataField` | Extends the enum |
| `CatalogRemovableRows` *(new)* in `Features/Workspace/Session/CatalogRemovableRows.swift` *(new)*, with the `Array` conformance (forwards to `removeAll(ids:)`, `Platform/IdentifiableRows.swift`) | protocol | `CatalogLastUpdatedRows` | Same pattern and layout |
| `CatalogListRows: CatalogRemovableRows` | conformance, `CatalogListMerge.swift` | `merge(_:replacing:)` | Returns false when no id is in `keys`; else `merge([], replacing: Array(ids))` and true |
| `EvidenceGraphRows: CatalogRemovableRows` | conformance, `EvidenceGraphSnapshot.swift` | `write(_:)`'s delete arm | Its body moves here; other entities false |
| `CatalogSourceWorkspace: CatalogRemovableRows` | conformance, `GenealogyStore.swift` | the `write(_:)` delete arms | Their bodies move here: `.artifact` drops the row and `artifactMetadata[id]`, `.sourceNote` the note, other entities false |
| `CatalogQueryFollows.excluding` *(new)* | case | `.anyOf` | `ids(in:)`: the first slot's ids in order, less the second's; `isCatalogWide` false; `requireRowIDs` gets its own branch beside `.anyOf`, checking both members |
| `FakeStore.nextSourceID` *(new)* | test hook | `nextArtifactID` | Same shape |

**Builds on.** The effects registry's paths (`add-audit-scope`); `CatalogQueryPatch`/`CatalogQueryFollows` (`add-workspace-place`).
**Deletes.** `Effect.ListsOnField`, `ListsOnCreateDelete`, `ListsOnDelete`, `movesLists`, `listsFor` and their `validate` rules; `TestPropertyUsageList` (its rows move to `TestResolveLists`); `CatalogSourcePageWrite.deletedArtifact`, `.deletedNote`, `CatalogEvidenceGraphWrite.deletedObservation` and their `write(_:)` arms; `CatalogMutation.createdSource` and its arms; the `source_vocabulary` refresh on `.metadataFieldsList`; the `.createdSource`, `.deletedArtifact` and `.deletedNote` sentences in `add-workspace-place` and `macos-client-patterns.md`.
**Next adds.** A row a cached page or list drops on delete: `Deleted` on its entry, a `CatalogDeletedEntity` case, one `removeRows` arm, one `deletedRows` line. A list a column moves: one `ListPath`. S20-27 follows a keyed read on `.sourceWorkspace`.

### Reach

| New path or state | Destination | Checked |
| --- | --- | --- |
| `deleted` ids reach every cached Source page and the Sources and Conclusion lists, hidden or stale ones included | `deletedRows` → `removeRows` | An absent id returns false; a stale key stays stale (`patchCached`); a first load in flight answers `.needsReload` and reloads |
| A new Source's row arrives by the merged re-read | `.sourcesList` `.merged` | A hidden list with a value merges; a stale or loading one takes its hidden policy (AC-2.3) |
| A merged handle (`merged_into_id`, not deleted) | `conclusionList` | Still re-read and dropped, as today |

### Scale

At the map's Scale (16,000 persons; a Source page of 500 Artifacts; 50 hidden pages):

- **Deleted Artifacts:** one id, or up to 500 when a graph delete takes the Artifacts only it linked (`deleteimpact` cascade `ViaLeavesNoGraph`). The patch runs on at most 51 cached pages, a `Set` lookup per row: about 25,500 lookups, no read.
- **Deleted Observations:** a Source or graph delete names every Observation it takes (`Resolve` caps no `Deleted` list): 5,000 Observations is about 180 KB of id strings in one reply on a rare delete, and one `Set` pass per cached graph. A single delete names one.
- **Deleted handles:** N handles leave in one `merge([], replacing:)` (one pass over 16,000 rows above `indexedMergeLimit`, 16) with no read, where today N ids are read and none come back.
- **Source create:** one `listSources(sourceIDs: [id])` of one row, in place of a patch (rule two). **Source delete:** no read, from one.
- **Field write:** zero `listMetadataFields` reads, from one when the list is visible. **Format write:** the fields list reloads or goes stale, as today.
- **Resolve:** each list path is a column test and `self()`: no query.

### Edges

- **Assumptions.** `self()` returns nothing for an id that is not 16 bytes; every entry with a list has 16-byte ids (`subject_type_properties` is keyed by the Property id, `subjectvocab.bindingEntity`). `Resolve` dedupes lists. An update change names only the columns that differ (`rowchange.Updated`); an update naming no column moves no column-guarded list, and a `self()` list as today. `removeRows` is idempotent (T-8, T-10). No update change names zero columns: `rowchange.Updated` returns nil then, so the column-guarded `source_vocabulary` path loses no case.
- **Neighbors.** Type update of `description`, `icon_key` → `[source_vocabulary]`; `label` + a format → both; a format save with unchanged text → no change, no lists. A type delete names its columns, so `source_vocabulary`'s path wraps its columns in `onUpdate` (AC-4.5). A `sources` delete still moves `counts` and `source_type_usage`; a handle merge still moves `counts` (AC-4.6).
- **Removed inputs.** A type create or copy that carries a format names fields, so it reports `metadata_field_usage` and the fields list reloads (AC-4.4). A field create moves no `usedBy`; a relabel returns its row with `usedBy` (`metadatafields.Update`).
- **Other writers.** Format columns: `writeStoredTx`, `createChange` (create, copy), `Delete`, all through `registry["source_types"]`. Artifacts deleted: `artifacts.Delete` and graph-delete cascades. Notes: `sources` note delete (`core/database/sources/notes.go`). Metadata fields: only `MetadataModel` writes them from the app, with its mutation.
- **Real data.** None — no seeded table drives a rule.
- **Untrusted size.** None — every list is the engine's own reply.

### Schema

None — no catalog change.

### Go core

`registry.go`: `type ListPath struct { List List; Path Path }` *(new)*; `Effect.Lists []ListPath`; `validate`: each list declared, each path non-zero and checking from the table. `resolve.go`: one loop over `eff.Lists` with `runPath`, as `Structure`. `metadataEffects` sets `{ListMetadataFieldUsage, onCreateDelete(self())}`. The entries, by what they move today (`f(c…)` = `onField(c, self())`):

| Entry | Lists |
| --- | --- |
| `sources` | `counts`, `source_type_usage`: `union(onCreateDelete(self()), f("source_type_id"))` |
| `observations` | `property_usage`: `union(onCreateDelete(self()), f("property_id"))` |
| `canonical_entities` | `counts`: `union(onCreateDelete(self()), f("merged_into_id"))` |
| `source_types` | `source_vocabulary`: `union(onCreate(self()), onUpdate(union(f("label"), f("description"), f("icon_key"))))`; `metadata_field_usage`: `union(onDelete(self()), f("citation_full"), f("citation_short"), f("citation_list"))` |
| `source_metadata_fields`, `subject_types`, `properties`, `subject_type_properties` | their one list: `self()` |
| `property_terms` | `property_vocabulary`, `property_usage`: `self()` |
| `name_format_profiles`, `name_alias_tables` | `name_rules`: `self()` |

Doc comments on `ListSourceVocabulary` and `ListMetadataFieldUsage` say which type columns move each.

### FFI

None — no proto change; `WriteEffects.deleted` carries two new entity strings.

### macOS

| Home | Change |
| --- | --- |
| `CatalogMutation.swift` | D-1 cases; `.createdSource` goes; `CatalogList.sourceVocabulary` doc |
| `CatalogRemovableRows.swift` *(new)*, `CatalogListMerge.swift`, `GenealogyStore.swift` | D-5 protocol and conformances |
| `CatalogQueryPatch.swift` | `deletedRows` per D-5; `sourceRow()` doc |
| `CatalogQueryFollows.swift` | D-6 |
| `CatalogQueryRegistry.swift` | D-7, D-8, D-11; `.sourceTypesList` and `.metadataFieldsList` call `.deletedRows([Row].self, …)`; each touched arm's comment says what it follows |
| `SourcePageModel.swift`, `SourceNotesSection.swift`, `SourcesModel.swift`, `SourceCopyModel.swift` | `session.apply(effects)` |
| `FakeStore.swift` | D-10 |

### Strings

None — no copy changes.

## 7. Steps

**STEP-1 — The engine reports deleted Artifacts and notes**
Files: `registry.go`, `deleted_handles_test.go`, `api/ffi/handlers/source_write_effects_test.go`, `CatalogMutation.swift`. Skill: `add-audit-scope`.
Do: D-1 in Go and both Swift cases (the pin test needs both). T-1, T-2.
Check: `scripts/test.sh go ./core/database/effects ./api/ffi/...` passes, `TestSwiftVocabularyMatchesGo` included.

**STEP-2 — Lists are column paths**
Files: `registry.go`, `path.go`, `resolve.go`, `lists_test.go`, `registry_completeness_test.go`, `core/database/sourcetypes/formats_test.go`, `api/ffi/handlers/vocabulary_write_effects_test.go`, `core/database/effects/README.md`.
Do: D-2, D-3, D-4. Move `TestPropertyUsageList`'s rows into `TestResolveLists` and delete it: each row becomes a `held("observation" | "subject" | "property_term", b, action, fields)` change (16-byte id), and its expected value is the `[]List` it moves (`want` false → none; `wantUsage` → `property_usage`, plus what `TestResolveLists` already expects beside it). The README's list paragraph says lists are `ListPath`s and gives the `source_types` example in one sentence each.
Check: `scripts/test.sh go ./core/... ./api/...` passes (T-3 to T-6); `rg "ListsOnField|ListsOnCreateDelete|ListsOnDelete|movesLists|listsFor" core api` finds nothing.

**STEP-3 — Lists drop deleted rows with no read**
Files: `CatalogRemovableRows.swift` *(new)*, `CatalogListMerge.swift`, `CatalogQueryPatch.swift`, `CatalogQueryFollows.swift`, `CatalogQueryRegistry.swift`, `CatalogQueryRegistryTests.swift`, `CatalogListMergeTests.swift`. Skill: `add-workspace-place`.
Do: D-5 for lists, D-6, D-7; the two existing `deletedRows` calls take `[Row].self`. `deletedSourceDropsTheListRowByItsReRead` becomes T-11.
Check: `scripts/test.sh swift -only-testing:ProvenenciaTests/CatalogQueryRegistryTests -only-testing:ProvenenciaTests/CatalogListMergeTests` passes (T-7 to T-9, T-11).

**STEP-4 — The Source page and the Evidence graph drop deleted rows**
Files: `GenealogyStore.swift`, `CatalogSourcePageWrite.swift`, `EvidenceGraphSnapshot.swift`, `CatalogEvidenceGraphWrite.swift`, `ObservationEntryModel.swift`, `EvidenceGraphSnapshotTests.swift`, `ObservationEntryModelTests.swift`, `CatalogQueryRegistry.swift`, `SourcePageModel.swift`, `SourceNotesSection.swift`, `CatalogQueryRegistryTests.swift`, `SourcePageModelTests.swift`, `WorkspaceSessionTests.swift`.
Do: D-5 for the page and the graph, D-8, D-13. `EvidenceGraphSnapshotTests`' two `.deletedObservation` writes become `removeRows(of: .observation, ids:)` calls with the same expects; `observationWritePatchesItsGraph` drops `.deletedObservation(id: "o2")` from its writes and adds `deleted observation [o2]` to `patchedG1`'s effects for that apply. `ObservationEntryModelTests` delete tests script the `deleted` entry beside their effects. In `sourcePageWritePatchesTheWorkspace`, the `.deletedNote` and `.deletedArtifact` writes and the expects after them go (T-10 covers them). Every other `[.deletedNote(id: "n1")]` used as a sample write (`CatalogQueryRegistryTests`, `WorkspaceSessionTests`) becomes `[]`; each test keeps its assertions, and one that then fails stops the step (Stop conditions). These `SourcePageModelTests` script `CatalogWriteEffects(deleted: [CatalogWriteEffectsDeleted(entity: .sourceNote | .artifact, ids: [id])])` merged into the effects they script today before each delete, and keep their assertions: `notesCRUD`, `saveNotesAndCredibility` (its note delete), `artifactWritesShowBeforeAnyReload` (its delete only, not the shared `holdingsEffects`), `deleteUncitedArtifactStaysOnPageAndClearsCover`, `deleteOnlyArtifactClearsHasArtifactOnTheCachedRow`, `deletingSecondaryArtifactKeepsIdentityDraft`.
Check: `scripts/test.sh swift -only-testing:ProvenenciaTests/CatalogQueryRegistryTests -only-testing:ProvenenciaTests/SourcePageModelTests -only-testing:ProvenenciaTests/WorkspaceSessionTests` passes; `rg "deletedArtifact|deletedNote|deletedObservation" macos` finds nothing.

**STEP-5 — A new Source reaches the list through its re-read**
Files: `CatalogMutation.swift`, `SourcesModel.swift`, `SourceCopyModel.swift`, `FakeStore.swift`, `CatalogQueryRegistryTests.swift`, `SourcesModelTests.swift`, `SourceCopyModelTests.swift`, `WorkspaceSessionTests.swift`.
Do: D-9, D-10. `applyCreatedSourceInsertsRow` becomes T-12. Drop `.createdSource` from the mutation lists (`invalidationsComeFromRegistrySpecs`, including its `.createdSource(source)` `isEmpty` line; `noMutationReachesAConclusionKey`; the grades test) and from `sourceTypeUsageRestatesTheTypesList`. `SourcesModelTests`: the create test scripts `nextSourceID` and `nextWriteEffects` (`source_holdings`) and drops its "applied again" block; `sourceRowAppendsOnlyForACreate` drops its `.createdSource(stranger)` line and is renamed `sourceRowAddsNoRowForAnUpdate`. `SourceCopyModelTests` `copyInsertsTheReturnedRow` and `copyRefreshesSourcesList` script the same. `WorkspaceSessionTests`: the `.createdSource` line in the counts test goes; `createdSourceDuringFirstLoadRestartsTheLoad` becomes `holdingsDuringFirstLoadRestartsTheLoad`, applying `CatalogWriteEffects(reads: [source_holdings ["s2"]])` with the same expects.
Check: `scripts/test.sh swift -only-testing:ProvenenciaTests/CatalogQueryRegistryTests -only-testing:ProvenenciaTests/SourcesModelTests -only-testing:ProvenenciaTests/SourceCopyModelTests -only-testing:ProvenenciaTests/WorkspaceSessionTests` passes; `rg "createdSource\b" macos` finds nothing.

**STEP-6 — The Metadata fields list stops following `source_vocabulary`**
Files: `CatalogQueryRegistry.swift`, `CatalogQueryRegistryTests.swift`.
Do: D-11; rewrite `applyFieldCRUDInvalidatesMetadataList` as T-13.
Check: `scripts/test.sh swift -only-testing:ProvenenciaTests/CatalogQueryRegistryTests` passes.

**STEP-7 — Docs, version**
Files: `docs/catalog-caches.md`, `.agents/skills/add-workspace-place/SKILL.md`, `docs/macos-client-patterns.md`, `VERSION`, `core/version.go`, `macos/Provenencia.xcodeproj` (`MARKETING_VERSION`), `completed.md`, `deployment-plan.md`, this plan.
Do: `catalog-caches.md` (Swift caches) and `add-workspace-place` (Patch row) each state the Batch 9 rule in one sentence: a client mutation carries the rows a write returned and nothing more; what else a write made stale reaches the cache through its `WriteEffects`. `add-workspace-place`: the Patch row says `deletedRows` takes any `CatalogRemovableRows` value (lists, `CatalogListRows`, the Source page); the Refresh row's slot list adds `.deleted(…)` and `.excluding(…)`; the Source page bullets and the `createSource` sentence say what replaced `.deletedArtifact`, `.deletedNote` and `.createdSource`. `macos-client-patterns.md` line 90: the `deleted` entity clause adds `artifact`, `source_note` and `observation`, and the `.createdSource` sentences say the row arrives by the `source_holdings` re-read. Patch bump to 0.78.1; the DoD's docs lines (`docs/deployment-plan/spike-20/completed.md`).
Check: `scripts/lint.sh` prints `lint: PASS`.

Commits: one per behavior, a full imperative sentence ("Report a deleted Artifact so the Source page drops it from the effects.").

## 8. Tests

| ID | Layer | File · test | Case: input → expected | Covers |
| --- | --- | --- | --- | --- |
| T-1 | Go | `core/database/effects/deleted_handles_test.go` `TestResolveReportsDeleted` | New rows: artifact delete → `{artifact, [a]}`; source note delete → `{source_note, [n]}`; observation delete → `{observation, [o]}`; artifact update → nil | AC-1.1, AC-1.4, D-1 |
| T-2 | Go | `api/ffi/handlers/source_write_effects_test.go` `TestCreatesAndDeletesReportTheirRows` *(new)*, fixtures `sourceFixture`, `CreateSource`, `CreateArtifact`, `AddSourceNote`, and a `CopySourceRequest` as `sources_test.go` builds one | `CreateSource`, `CopySource` → `readHas(eff, "source_holdings", newID)`; `DeleteArtifact` → `deletedIDs(eff, "artifact") == [a]`; `DeleteSourceNote` → `deletedIDs(eff, "source_note") == [n]` | AC-1.1, AC-2.1 |
| T-3 | Go | `core/database/effects/lists_test.go` `TestResolveLists` | New rows: type update `citation_full` → `[metadata_field_usage]`; `label`+`citation_short` → both; `description` → `[source_vocabulary]`; `icon_key` → `[source_vocabulary]`; create with `citation_full` → both; delete with `label` and `citation_full` → `[metadata_field_usage]`; plus `TestPropertyUsageList`'s rows; every existing row unchanged | AC-4.1, AC-4.2, AC-4.3, AC-4.4, AC-4.5, AC-4.6 |
| T-4 | Go | `core/database/sourcetypes/formats_test.go` `TestUpdateWithFormats` | First subtest's lists → `[metadata_field_usage]` | AC-4.1 |
| T-5 | Go | `api/ffi/handlers/vocabulary_write_effects_test.go` `TestVocabularyWritesReturnEffects` | `setFormats` → `[metadata_field_usage]`; the rest unchanged | AC-4.1, AC-4.3 |
| T-6 | Go | `core/database/effects/registry_completeness_test.go` `TestListsValidate` | A `ListPath` with an undeclared list or a zero path → error; the registry validates | D-2 |
| T-7 | Swift | `CatalogListMergeTests` `removeRowsDropsNamedIDs` *(new)* | 3 rows, remove 1 → 2 in order, true; absent id → false; 20 ids of 40 rows → same result as one by one | D-5 |
| T-8 | Swift | `CatalogQueryRegistryTests` `aDeletedHandleLeavesEachConclusionListWithNoRead` *(new)*, four list keys, one hidden | AC-3.1, AC-3.2 cases; applying twice changes nothing | AC-3.1, AC-3.2, AC-3.3, D-7 |
| T-9 | Swift | `CatalogQueryRegistryTests` `excludingSubtractsTheSecondSlot` *(new)* | `.excluding(.touchedHandles, .deleted(.handle))` over `handles [h1,h2]`, `deleted handle [h1]` → `[h2]`; no deleted → `[h1,h2]` | D-6 |
| T-10 | Swift | `CatalogQueryRegistryTests` `deletedRowsLeaveEveryCachedSourcePage` *(new)* | Two cached pages; `deleted artifact [a3]` → holder drops `a3` and its metadata, revision +1, other unchanged; `deleted source_note [n1]` → note gone; `["nope"]` → no change; no `getSourceWorkspace` call | AC-1.2, AC-1.3, D-8 |
| T-16 | Swift | `CatalogQueryRegistryTests` `aDeletedObservationLeavesItsGraphWithNoRead` *(new)* | Shown `g-1` with `o1`, `o2`; effects `patchedEvidenceGraphs [g-1]`, `deleted observation [o2]` with `.wroteEvidenceGraph(graphId: "g-1", writes: [])` → `[o1]`, `store.listSubjectsGraphIDs` unchanged, not stale | AC-1.4, D-13 |
| T-11 | Swift | `CatalogQueryRegistryTests` `deletedSourceLeavesTheListWithNoRead` (was `deletedSourceDropsTheListRowByItsReRead`) | Same input → row gone, `listSourcesByIDCalls` empty | AC-2.5 |
| T-12 | Swift | `CatalogQueryRegistryTests` `aCreatedSourceArrivesByItsReRead` (was `applyCreatedSourceInsertsRow`) | `source_holdings [s2]`, store holds `s2` → `[Alpha, New Row]`, `listSourcesByIDCalls == [["s2"]]`, no whole read | AC-2.2, D-9 |
| T-13 | Swift | `CatalogQueryRegistryTests` `applyFieldCRUDInvalidatesMetadataList` (rewritten) | `lists [source_vocabulary]`, with and without `.updatedMetadataField` → no `listMetadataFields` call, the row patched; the types list still reloads | AC-4.7, D-11 |
| T-14 | Swift | `SourcesModelTests` create test, `SourceCopyModelTests` `copyInsertsTheReturnedRow`, `copyRefreshesSourcesList` | Scripted id and `source_holdings` → the row appears once, one by-id read | AC-2.2, AC-2.3, D-10 |
| T-15 | Swift | `CatalogQueryRegistryTests` `applyUpdatedSourcePatchesListAndWorkspace`, `metadataFieldUsageRevalidatesAVisibleFieldsList` (unchanged) | Rename patches with no read; one reload on usage | AC-2.4, AC-4.8 |

Must stay green: everything `scripts/gate.sh` runs. Most likely to break: `CatalogQueryRegistryTests`, `SourcePageModelTests`, `WorkspaceSessionTests`, `TestSwiftVocabularyMatchesGo`, `TestResolveLists`.

## 9. Definition of done

```
- [ ] Every AC in §2 is true: test name or manual check line for each
- [ ] Every T-# in §8 exists and passes
- [ ] scripts/lint.sh prints lint: PASS before the implementer reports; the orchestrator's gate.sh --no-perf run, beside review, prints gate: PASS (no perf) (gofmt, go vet, go test, go-verify, Xcode tests with no Swift warning, catalog and plan-doc checks); the orchestrator's one full run on the head merged with main prints gate: PASS (go-perf runs when the branch changes `api/`, `core/` (`core/version.go` aside), `go.mod`, `go.sum`, or the scripts the perf run goes through (`scripts/perf.sh`, `scripts/perf-report.py`, `scripts/test.sh`, `scripts/lib/checks.sh`))
- [ ] No Out line was implemented; no code outside §4 / §6 was refactored
- [ ] New user-facing copy is in L10n + Localizable.xcstrings; no stale strings left (none expected)
- [ ] Sweep: `createdSource`, `deletedArtifact`, `deletedNote`, `deletedObservation`, `ListsOnField`, `ListsOnCreateDelete`, `ListsOnDelete`, `movesLists`, `listsFor`, `TestPropertyUsageList` `rg`'d across `.agents/`, `.cursor/rules/`, `docs/*.md`, `core/database/effects/README.md` and `L10n.swift` with no hit left; `scripts/check-guidance-names.py` passes (lint.sh runs it)
- [ ] Every row of **Rules this plan bends** has the user's answer, and its rule is updated (none)
- [ ] UI matches the brief inventory; no new kit primitive (no chrome change)
- [ ] Version bump: patch (VERSION, core/version.go, MARKETING_VERSION together)
- [ ] This plan: Status → Landed in #N (date); a Landed note lists every difference from the plan
- [ ] deployment-plan.md: map row status; completed.md: one short paragraph of what shipped
- [ ] Brief moved to spike-N/design/archive/ (none: not gated)
- [ ] Domain doc updated: catalog-caches.md, add-workspace-place, macos-client-patterns.md, core/database/effects/README.md
- [ ] PR description: what shipped, AC evidence, deviations, manual check
```

## 10. Manual check

On a project with a few Sources, People and fields:

1. Open a Source with two Artifacts and a note. Delete an Artifact, then the note: each row leaves at once. On a Citation's graph, delete an Observation: its row leaves at once. Back on Sources, the cover and "has Artifact" read right.
2. Add a Source from the Sources list, and copy one from its page; back on the list, each appears once. Delete a Source; its row is gone.
3. Rename a Source on its page; the list shows the new title.
4. Delete a Person (Unpromote its last member); People no longer lists it.
5. On Metadata fields, add a field and relabel it: the rows update with no reload. Save a citation format naming a field on a Source type; on Metadata fields, that field's count includes the type.

## 11. Risks and stop conditions

| Risk | Mitigation |
| --- | --- |
| A rewritten list path drops or adds a list for a change no test names | T-3 keeps every existing row; AC-4.6 |
| A Go cache derives from `source_vocabulary` and misses format writes | None does at the base (`graphcache.OnList` is used only for `name_rules`) |

**Stop and report if:**

- `CreateSource` or `CopySource` does not report `source_holdings` for the new Source (T-2): D-9 rests on it.
- An entry with a list has a change whose `EntityID` is not 16 bytes (a `TestResolveLists` row passes today and fails after D-4): `self()` cannot carry its list.
- A Go reader follows `ListSourceVocabulary` at your base (`graphcache.OnList`, a `Set.Has` call): D-4 would leave it stale.
- A Swift key other than `.metadataFieldsList` needs a format write's `source_vocabulary` (a test fails for that reason).
- A test that used `[.deletedNote(id: "n1")]` as a sample write fails once it is `[]`: say which assertion.

## 12. Open questions

None.

## 13. PR

**Title:** S20-26 — Deletes and creates reach the cache through their effects
**Body:** objective in one sentence; what shipped against each US; AC evidence; deviations from the plan; manual check; `Plan: docs/deployment-plan/spike-20/prs/S20-26-deletes-creates-through-effects.md`.
