# S19-23 — An Observation write patches its graph

**Status:** Draft
**Spike / slice:** Spike 19 · Slice 1 — Foundations
**Map row:** [`../deployment-plan.md`](../deployment-plan.md#pr-map)
**Brief:** — (no chrome change: the graph and the composer draw what they draw today; only what reloads after a write changes)
**Board:** —
**Depends on:** —
**Blocks:** S19-08 (and through it every row PR in slice 3)
**Branch:** `s19-23-observation-write-patches-graph`
**Version bump:** patch — a performance fix to a shipped feature; the new wire field is additive ([`docs/versioning.md`](../../../versioning.md))
**Skills to load:** [`add-workspace-place`](../../../../.agents/skills/add-workspace-place/SKILL.md), [`add-ffi-handler`](../../../../.agents/skills/add-ffi-handler/SKILL.md), [`add-swift-test`](../../../../.agents/skills/add-swift-test/SKILL.md)
**Rules that bind:** `.cursor/rules/go-tests.mdc`, `.cursor/rules/macos-client.mdc`, `.cursor/rules/swift-tests.mdc`
**Context:** [`docs/catalog-caches.md`](../../../catalog-caches.md) (per-view query results row), [`docs/macos-client-patterns.md`](../../../macos-client-patterns.md) rules 2 and 5; working rule "An Observation write patches its graph; it does not reload it"; [S19-05](S19-05-observation-entry-model.md) D-9 (each model write applies its own effects)
**Planned:** 2026-12-08 against `main` @ `e602544`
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

Saving, editing or deleting an Observation in the Citation composer changes the one card it is on, without reading the whole Evidence graph again. Today every Observation write names its graph in `WriteEffects.evidence_graphs`, so the app re-reads the graph's five lists and its cells key after every row; a write on a promoted Subject also touches its handle, which reloads the graph a second way.

**Why now.** Slice 3 puts entry on the cards, one row at a time; each row PR (S19-08 to S19-15) saves through this patch (working rule "An Observation write patches its graph").

**What stays.** What the graph shows after a write. Go's own graph caches drop the graph as today. Writes that make a Subject, a Citation or a claim still reload the graph. Promote and the Person page follow the write as today.

## 2. User stories

**US-1.** As a researcher, when I save, edit or delete an Observation in the composer, the card changes and the graph is not read again, so a large Source stays quick.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-1.1 | Graph `g-1` warmed; the composer updates Occupation "Farmer" → "Miller" on Subject `s1` | `g-1`'s cached rows hold "Miller" for that id; `listSubjects` and `listObservationsByEvidenceGraph` are not called; the key is not stale |
| AC-1.2 | The composer adds a new Observation on `s1` | The row is in `g-1`'s rows; `s1`'s card lists it in display order; no whole reload |
| AC-1.3 | The composer deletes an Observation | Its row is gone from `g-1`'s rows; a Subject left with none reads not cited (`isCited == false`); no whole reload |
| AC-1.4 | The write is on a promoted Subject whose Person handle `e-1` the write touches | Memberships and Event titles are read again once (two list reads); the card footer shows the handle's new title; no whole reload |
| AC-1.5 | The write's effects name `g-1` as patched, but the app applies no mutation carrying its rows (or one for another graph) | `g-1` reloads whole, as today |
| AC-1.6 | One write makes a Subject or a claim and Observations in `g-1` (a bridge, a Citation with Observations) | `g-1` reloads whole, as today |
| AC-1.7 | A Person page built from `g-1`'s records is warmed when an Observation in `g-1` is written | It follows the write as today (revalidated through its inputs) |
| AC-1.8 | A card move after a patched write | Lands where dropped; the cells key was not reloaded by the Observation write |

**US-2.** As the engine, I report which graphs a batch moved only through Observation rows and their values, so the app can patch those and reload the rest.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-2.1 | `UpdateObservation` (text, name, date or depiction value) | `effects.patched_graphs == [g]`, `effects.evidence_graphs == [g]` |
| AC-2.2 | `AddObservationsToCitation`, `DeleteObservation` | Same as AC-2.1 |
| AC-2.3 | A batch with an Observation and a Subject create in `g` (Connect) or a Citation create with Observations | `evidence_graphs == [g]`, `patched_graphs` empty |
| AC-2.4 | The reply row of `UpdateObservation` and of `AddObservationsToCitation` | Equals, field for field, that id's row in `ListObservationsByEvidenceGraph` after the write |

## 3. Scope

| In | Covered by |
| --- | --- |
| Go: `Effect.GraphPatched`, `Set.PatchedGraphs`; the Observation and owned value tables flagged | STEP-1, AC-2.1, AC-2.2, AC-2.3 |
| Wire: `WriteEffects.patched_graphs`; the handlers' reply rows checked against the graph read | STEP-2, AC-2.4 |
| Swift: `patchedGraphs` decoded; the follow slots; `merged(with:)` | STEP-3 |
| Swift: `needsReload` patch result; the filtered part re-read | STEP-4 |
| Swift: `.wroteObservations` and the `.evidenceGraph` row patch | STEP-5, AC-1.1, AC-1.2, AC-1.3, AC-1.5 |
| Swift: `.evidenceGraph` and `.evidenceGraphPositions` follow only graphs to reload; titles re-read on a patched graph or a member handle | STEP-6, AC-1.4, AC-1.6, AC-1.7, AC-1.8 |
| `ObservationEntryModel`'s three writes pass their rows | STEP-7 |
| Docs: caches, client patterns, `add-workspace-place` | STEP-8 |

| Out | Home |
| --- | --- |
| Entry on the card | S19-08 |
| A patch for a bridge write (`addBridge` makes a Subject, so it reloads) | S19-15, if its plan finds the reload too slow |
| Move to Citation's reply and mutation | S19-14 (its write passes `.wroteObservations`; Go needs nothing more, D-1) |
| Splitting titles into their own key | not planned (D-6) |
| The reloading sign while a part is re-read | [`docs/ideas/evidence-graph-followups.md`](../../../ideas/evidence-graph-followups.md) (already listed) |

## 4. Current state

| Area | Where | Today |
| --- | --- | --- |
| Effect entries | `core/database/effects/registry.go` `registry["observations"]`, `ownedValue` (`date_values`, `name_values`, `depiction_values`) | `EvidenceGraph` names the graph (`observationGraph`, `valueGraph(col)`); nothing says the reply describes the change |
| Effect type, set | `registry.go` `Effect`, `Set`, `Effect.validate`, `Effect.paths` | `Set.EvidenceGraphs` is all a batch names; graphcache (`core/database/graphcache/cache.go` `Drop`), `evidencelayer` and `graphfill` drop on it |
| Resolve | `core/database/effects/resolve.go` `Resolve` | Appends every entry's `EvidenceGraph` ids to `set.EvidenceGraphs` |
| Wire | `api/proto/engine.proto` `message WriteEffects` (last field 16); `api/ffi/handlers/write_effects.go` `writeEffectsProto` | No patched field |
| Writes | `api/ffi/handlers/observations.go` `UpdateObservation` (`listedProtos`), `AddObservationsToCitation` (`listedWritten`), `DeleteObservation` | Reply rows come from the catalog; the graph read (`source_read.go` `listedProtosFromGraph`) builds them from graphcache. Nothing pins that the two agree |
| Other writers of `observations` | `core/database/connect/connect.go` (`subjects.InsertTx` first), `core/database/citations/citations.go` `InsertWithObservationsTx`, `core/database/deleteimpact/facets.go` `eraseObservation` | Each batch also holds a Subject, a Citation or a parent delete, which names the graph without the flag |
| Swift effects | `macos/App/Features/Workspace/Session/CatalogMutation.swift` `CatalogWriteEffects` (`evidenceGraphs`, `merged(with:)`); `macos/App/Platform/GoStore.swift` `mapWriteEffects` | No patched graphs |
| Follow slots | `CatalogQueryFollows.swift` `CatalogQueryFollows` | `.evidenceGraphs` only |
| Patch | `CatalogQueryPatch.swift` `CatalogQueryPatch`; `WorkspaceSession.swift` `applyPatches`, `CatalogPatchResult` | A patch can answer `.awaitingFirstValue` (reload), not "cannot patch this" |
| Refresh | `CatalogQueryRefresh.swift` `Action.run`, `merged`, `mergedRows`; `WorkspaceSession.apply` | A `.run` refresh starts for every warmed key whose slot names any id, with no key filter |
| Graph key | `CatalogQueryRegistry.swift` `case .evidenceGraph` | `refreshes`: `.applyHiddenPolicy(followsOwnId: .evidenceGraphs)` and `.followsInputHandles(EvidenceGraphRows.self)` (whole reload on a member handle); no `patches`. The loader reads five lists with `async let` |
| Cells key | same file, `case .evidenceGraphPositions` | Reloads on `.evidenceGraphs`, though an Observation write moves no cell |
| Rows | `macos/App/Features/Workspace/Session/EvidenceGraphSnapshot.swift` `EvidenceGraphRows`, `EvidenceGraphSnapshot.build` | `build` groups by Subject and sorts with `observationDisplayOrder`; `isCited` is `!subjectObservations.isEmpty` |
| Entry writes | `macos/App/Features/Catalog/ObservationEntry/ObservationEntryModel.swift` `addObservations`, `updateObservation`, `deleteObservation` | `session.apply(effects)` with no mutation. Every composer Observation write goes through them (`CitationObservationRows`, `CitationConnections`, `CitationComposerModel+Authoring`) |
| Tests | `macos/ProvenenciaTests/CatalogQueryRegistryTests.swift` `evidenceGraphFollowsItsMemberHandles`, `evidenceGraphEffectsReloadOnlyThatGraph`; `SourcePageModelTests.swift` `writeEffectsFieldSetIsPinned`, `mergedWriteEffectsUnion`; `core/database/effects/registry_completeness_test.go` `TestEvidenceGraphPathsEndAtGraphs`; `api/ffi/handlers/citations_test.go` `TestUpdateObservation`, `TestAddObservationsToCitation`, `TestDeleteObservation`; `ObservationEntryModelTests.swift` `…AppliesItsEffects` | The first pins the whole reload this PR replaces |

**Precedent.** The Source page's own writes: `CatalogMutation.wroteSourcePage(sourceId:writes:)` carries the reply and `CatalogQueryPatch.sourcePageWrite()` writes it into the cached value while the effects still move the rest. Copy that split (reply → mutation → declared patch). The cells key (`.evidenceGraphPositions`, patched by `EvidenceGraphPositionWriter`) is the precedent for a graph write that must not reload the rows. `Effect.ListsOnField` is the precedent for a field that narrows another field of the same entry.

## 5. Decisions

| ID | Decision | Why | Rejected |
| --- | --- | --- | --- |
| D-1 | `Effect.GraphPatched` flags `observations`, `date_values`, `name_values`, `depiction_values`. A graph a flagged change names stays in `Set.EvidenceGraphs` and also goes in `Set.PatchedGraphs`, unless an unflagged change in the batch names it | Go's caches must still drop the graph; only the batch knows nothing else moved it | Dropping `EvidenceGraph` from those tables (graphcache, `evidencelayer` and `graphfill` go stale); a keyed Read (each graph-naming table would need it) |
| D-2 | The wire keeps `evidence_graphs` as is and adds `patched_graphs`, a subset. Swift derives the graphs to reload as their difference; per-entity pages keep following `.evidenceGraphs` | Pages built from a graph's records behave as today | Removing patched graphs from `evidence_graphs` (every page follower would need two slots) |
| D-3 | The patch reads the reply through `.wroteObservations(graphId:rows:deletedIds:)`, which only `ObservationEntryModel`'s three writes pass; a delete passes the id it deleted | One write home (S19-05 D-9); precedent `.wroteSourcePage` | Go reporting deleted Observation ids (a second channel for the same fact) |
| D-4 | A patched graph whose mutation does not carry its rows reloads whole: `observationRows()` answers `CatalogPatchResult.needsReload` | A caller that forgets the mutation reloads instead of going stale | Trusting every caller |
| D-5 | An updated id is replaced in place, a new id appended, a deleted id removed; nothing else in the rows changes | `build` sorts each card's rows, so array order does not show | Re-sorting in the patch |
| D-6 | Memberships and Event titles are one part (`EvidenceGraphTitles`), re-read together when the write patched this graph or touched a member handle; this replaces the whole reload on member handles | A handle's title and Go's Event title follow an Observation write; two small reads | Whole reload (defeats the PR on promoted Subjects); a titles key of its own (ten readers of `EvidenceGraphRows` change) |
| D-7 | The part re-read is `CatalogQueryRefresh.rereadPart`: one refresh over several slots (`CatalogQueryFollows.anyOf`), filtered by `dependsOn` before it starts, run once per key per write | One read when a write both patches the graph and touches a member; no `isFetching` on graphs it does not concern | Two `.merged` refreshes (two reads, unfiltered: every warmed graph on any handle write) |
| D-8 | `merged(with:)` leaves `patchedGraphs` empty | A merged apply carries one mutation; reloading is the safe answer | Unioning (a graph one write reloads would read as patched) |
| D-9 | `.evidenceGraphPositions` follows the graphs to reload too | An Observation write moves no cell | — |
| D-10 | FakeStore is unchanged; tests script `nextWriteEffects` with `patchedGraphs` | `swift-tests.mdc`: the fake does not mirror engine rules | — |

**Rules this plan bends.** None.

## 6. Design

### Codebase fit

| New *(this PR adds)* | Kind | Closest existing | Why not reuse or extend it |
| --- | --- | --- | --- |
| `effects.Effect.GraphPatched bool` *(new)* | field | `Effect.ListsOnField` | Extends the entry the same way: narrows what `EvidenceGraph` means; needs `EvidenceGraph` (validate) |
| `effects.Set.PatchedGraphs [][]byte` *(new)* | field | `Set.EvidenceGraphs` | A subset of it, kept beside it |
| `WriteEffects.patched_graphs = 17` *(new)* | proto field | `evidence_graphs = 14` | Additive |
| `CatalogWriteEffects.patchedGraphs: [String]`, `reloadedEvidenceGraphs: [String]` (computed) *(new)* | Swift fields | `evidenceGraphs` | As above |
| `CatalogQueryFollows.patchedGraphs`, `.reloadedEvidenceGraphs`, `.anyOf([CatalogQueryFollows])` *(new)* | slots | `.evidenceGraphs` | New ids to follow; `anyOf` unions row slots (catalog-wide members refused by `requireRowIDs`) |
| `CatalogMutation.wroteObservations(graphId: String, rows: [CatalogObservation], deletedIds: [String])` *(new)* | case | `.wroteSourcePage` | Patch-only, as it is (`invalidationKind` nil) |
| `CatalogQueryPatch.observationRows()` *(new)* | patch | `sourcePageWrite()`, `ownKey` | `ownKey` has no `follows`, so it cannot answer `needsReload` for a patched graph the mutation misses |
| `CatalogPatchResult.needsReload` *(new)* | case | `.awaitingFirstValue` | Same handling in `apply`, different reason |
| `CatalogQueryRefresh.rereadPart(follows:as:dependsOn:read:merge:)` *(new)*; `Action.run` gains `dependsOn` | refresh | `merged`, `mergedRows`, `applyHiddenPolicy(follows:ids:)` | `merged` reads per id with no key filter; this reads once per key, filtered as `applyHiddenPolicy` filters |
| `EvidenceGraphTitles { memberships, eventTitles }` with `static func read(store:projectDir:graphID:)` *(new)* | type | the `.evidenceGraph` loader | The loader calls it, so one place reads titles |

**Builds on.** The effects registry (`add-audit-scope` paths), the descriptor `patches` / `refreshes` registry (`add-workspace-place`), `ObservationEntryModel` as the one write home.
**Deletes.** On `.evidenceGraph`: `.applyHiddenPolicy(followsOwnId: .evidenceGraphs)` and `.followsInputHandles(EvidenceGraphRows.self)`. On `.evidenceGraphPositions`: `.applyHiddenPolicy(followsOwnId: .evidenceGraphs)`. The test `evidenceGraphFollowsItsMemberHandles` is replaced (T-10). `followsInputHandles` stays (`followsInputs` calls it).
**Next adds.** S19-08 to S19-13 save through `ObservationEntryModel`, so they patch with no work. S19-14's move writes only `observations.citation_id`, so Go flags it already; its model write passes `.wroteObservations`.

### Reach

None — no new navigation path. One new state: a hidden, stale graph key takes a patch; it stays stale and reloads when shown, as `patchCached` already does.

### Scale

At the map's Scale (110 Subjects, about 5 Citations on one Artifact): before, one Observation write re-reads five lists (the Observation list is every row of the graph) plus the cells key, and rebuilds the snapshot; a write on a promoted Subject asks for that reload twice in one pass (deduped). After, it re-reads memberships and Event titles (one `rereadPart`, two lists), the keyed reads it reported (`citations`, `evidence_graph_progress`), and rebuilds the snapshot from patched rows; the canvas rebuilds only the card whose model changed (`GraphCanvasItemLayer.update`). The patch is one pass over the graph's Observation array. Go still drops and refills its own graph on the next read, as today. No budget is set.

### Edges

- **Assumptions.** Card order comes from `build`'s sort, not array order (T-7). The reply row equals the graph read's row (T-4); `listedWritten` and `listedProtosFromGraph` build rows two ways.
- **Neighbors.** A batch that also makes a Subject, Citation or claim in the same graph is not patched (T-1). A patched graph with no covering mutation reloads (T-8). A mutation for graph A with graph B patched: B reloads, A's rows patch only if A is patched (T-8). A touched handle that is not a member: no re-read (T-10).
- **Removed inputs.** A deleted row leaves its card; a Subject with no rows left is not cited (T-7).
- **Other writers.** Of `observations`: Connect (makes a Subject), a Citation create with Observations (makes a Citation), `eraseObservation` under a Subject, Citation or graph delete (the parent names the graph): each reloads (T-1). Of the value tables: only Observation writes reach a graph (`valueGraph` walks `observations`); a Source date names no graph.
- **Real data.** None — no table-driven rule.
- **Untrusted size.** None — app-written rows, one graph's worth.

### Schema

None — no catalog change.

### Go core

| Package | Change |
| --- | --- |
| `core/database/effects` | `Effect.GraphPatched bool` *(new)*: doc "the app patches this table's rows into its cached graph from the write's reply; Resolve lists the graphs EvidenceGraph names in Set.PatchedGraphs too, unless an unflagged change names them". `validate`: `GraphPatched` without `EvidenceGraph` is an error; an `Unaudited` entry with it is an error. `Set.PatchedGraphs [][]byte` *(new)*: "the subset of EvidenceGraphs named only by GraphPatched changes". `Resolve` collects flagged ids and unflagged ids apart, then `PatchedGraphs` = flagged minus unflagged, in first-seen order. `registry["observations"]` and `ownedValue` set `GraphPatched: true` |

### FFI

`api/proto/engine.proto` `WriteEffects`: `repeated string patched_graphs = 17;` with the comment "The subset of evidence_graphs whose only change is Observation rows and their values, which the write's reply carries: the app patches those graphs instead of reloading them." `write_effects.go` `writeEffectsProto` sets `PatchedGraphs: idStrings(set.PatchedGraphs)`. Regenerate with `./scripts/generate-proto.sh`. No method changes.

### macOS

| Piece | Home | Shape |
| --- | --- | --- |
| Effects | `CatalogMutation.swift` | `patchedGraphs` (default `[]`); `reloadedEvidenceGraphs` = `evidenceGraphs` without `patchedGraphs`, in order; `merged(with:)` sets `patchedGraphs: []`. `GoStore.mapWriteEffects` copies `effects.patchedGraphs` |
| Slots | `CatalogQueryFollows.swift` | `.patchedGraphs`, `.reloadedEvidenceGraphs`, `.anyOf(_)`: ids = members' ids unioned, first-seen order; `isCatalogWide` false only when no member is |
| Patch result | `WorkspaceSession.swift` | `.needsReload`; `applyPatches` collects it with `.awaitingFirstValue` |
| Part re-read | `CatalogQueryRefresh.swift`, `WorkspaceSession.apply` | `Action.run(Run, dependsOn: …?)`; `merged` / `mergedRows` pass nil. In `apply`'s `.run` loop, a refresh with `dependsOn` whose ids (non-nil) are disjoint from the slot's ids is skipped before the stale / fallback check. `rereadPart` calls `refreshCached` once with the slot's ids and a `read` that ignores them |
| Mutation | `CatalogMutation.swift` | `.wroteObservations(graphId:rows:deletedIds:)`; `invalidationKind` → nil |
| Row patch | `CatalogQueryPatch.swift` | `observationRows()`: follows `.patchedGraphs`. For a key whose `ownId` is not in the ids: `.unchanged`. If the mutation is `.wroteObservations` with this `graphId`: `patchCached(key, as: EvidenceGraphRows.self)` removing `deletedIds` then replacing or appending each row by id (D-5), answering whether anything changed. Otherwise `.needsReload` |
| Titles | `EvidenceGraphSnapshot.swift` | `EvidenceGraphTitles` *(new)*, `Sendable, Equatable`; `read` runs `listSubjectMemberships` and `listEvidenceGraphEventTitles` as `async let` |
| Graph key | `CatalogQueryRegistry.swift` `.evidenceGraph` | `patches: [.observationRows()]`; `refreshes: [.applyHiddenPolicy(followsOwnId: .reloadedEvidenceGraphs), .rereadPart(follows: [.patchedGraphs, .touchedHandles], as: EvidenceGraphRows.self, dependsOn: own id ∪ the value's `inputs.handles` (nil until a value), read: EvidenceGraphTitles.read, merge: sets `memberships` and `eventTitles`)]`. The loader reads titles through `EvidenceGraphTitles.read`. Update the arm's comment |
| Cells key | same file `.evidenceGraphPositions` | `.applyHiddenPolicy(followsOwnId: .reloadedEvidenceGraphs)` |
| Writes | `ObservationEntryModel.swift` | `addObservations` → `.wroteObservations(graphId: graphID, rows: written.0, deletedIds: [])`; `updateObservation` → `rows: [written.0]`; `deleteObservation` → `rows: [], deletedIds: [id]`. `addBridge`, `addTerm` unchanged |

States: no view changes. Accessibility: none.

### Strings

None — no copy.

## 7. Steps

**STEP-1 — Go: flag the patched tables**
Files: `core/database/effects/registry.go`, `resolve.go`, `registry_completeness_test.go`, `evidence_graphs_test.go`.
Do: §6 Go core. Add T-1, T-2, T-3.
Check: `scripts/test.sh go ./core/database/effects` passes.

**STEP-2 — Wire: patched graphs on WriteEffects**
Files: `api/proto/engine.proto`, generated `api/proto/engine/engine.pb.go` and `macos/App/Platform/Generated/engine.pb.swift`, `api/ffi/handlers/write_effects.go`, `api/ffi/handlers/citations_test.go`. Skill: `add-ffi-handler`.
Do: §6 FFI; run `./scripts/generate-proto.sh`. Add T-4, T-5.
Check: `scripts/test.sh go ./api/ffi/handlers` passes.

**STEP-3 — Swift: decode and follow**
Files: `CatalogMutation.swift`, `GoStore.swift`, `CatalogQueryFollows.swift`, `SourcePageModelTests.swift`, `CatalogQueryRegistryTests.swift`.
Do: §6 macOS rows Effects and Slots. Add `patchedGraphs` to `writeEffectsFieldSetIsPinned`; add T-6.
Check: `scripts/test.sh swift -only-testing:ProvenenciaTests/SourcePageModelTests -only-testing:ProvenenciaTests/CatalogQueryRegistryTests` passes.

**STEP-4 — Session: needsReload and the part re-read**
Files: `WorkspaceSession.swift`, `CatalogQueryRefresh.swift`, `WorkspaceSessionTests.swift`.
Do: §6 rows Patch result and Part re-read. Add T-11.
Check: `scripts/test.sh swift -only-testing:ProvenenciaTests/WorkspaceSessionTests` passes.

**STEP-5 — The mutation and the row patch**
Files: `CatalogMutation.swift`, `CatalogQueryPatch.swift`.
Do: §6 rows Mutation and Row patch. Not yet on a descriptor.
Check: the app target builds (`scripts/test.sh swift -only-testing:ProvenenciaTests/CatalogQueryRegistryTests` passes).

**STEP-6 — The graph and cells keys**
Files: `EvidenceGraphSnapshot.swift`, `CatalogQueryRegistry.swift`, `CatalogQueryRegistryTests.swift`.
Do: §6 rows Titles, Graph key, Cells key. Replace `evidenceGraphFollowsItsMemberHandles` with T-10; add T-7, T-8, T-9, T-12.
Check: `scripts/test.sh swift -only-testing:ProvenenciaTests/CatalogQueryRegistryTests -only-testing:ProvenenciaTests/EvidenceGraphModelTests -only-testing:ProvenenciaTests/WorkspaceSessionTests` passes.

**STEP-7 — The entry model's writes**
Files: `ObservationEntryModel.swift`, `ObservationEntryModelTests.swift`. Skill: `add-swift-test`.
Do: §6 row Writes. Add T-13.
Check: `scripts/test.sh swift -only-testing:ProvenenciaTests/ObservationEntryModelTests -only-testing:ProvenenciaTests/CitationComposerModelTests` passes; `scripts/lint.sh` prints `lint: PASS`.

**STEP-8 — Docs**
Files: `docs/catalog-caches.md` (per-view query results row: the graph's rows take an Observation write's reply through `.wroteObservations` and re-read their titles; the cells and rows keys reload only on `reloadedEvidenceGraphs`), `docs/macos-client-patterns.md` (rule 2's `evidenceGraphs` sentence and the mutations list gain `patched_graphs` and `.wroteObservations`; line 117's "the Evidence graph follows `evidenceGraphs`"), `.agents/skills/add-workspace-place/SKILL.md` (Patch row: `.wroteObservations` / `observationRows()` beside `sourcePageWrite()`, and `needsReload`; Refresh row: `rereadPart`, `anyOf`, `.patchedGraphs`, `.reloadedEvidenceGraphs`), `.agents/skills/add-audit-scope/SKILL.md` (after "Set `EvidenceGraph` too only when the graph cache loads the table's rows": set `GraphPatched` only when every write of the table returns its rows to the app), `VERSION`, `core/version.go`, `MARKETING_VERSION`, `completed.md`, the map row, this plan.
Do: per the Definition of done.
Check: `python3 scripts/check-plan-docs.py docs/deployment-plan/spike-19/prs/S19-23-observation-write-patches-graph.md` reports no errors; `scripts/lint.sh` prints `lint: PASS`.

Commits: one per behavior. The subject is one full imperative sentence that says what changed for the researcher, ending in a period, like the rest of `git log` ("Restore list scroll after the sort is applied."). No WIP commits.

## 8. Tests

| ID | Layer | File · test | Case: input → expected | Covers |
| --- | --- | --- | --- | --- |
| T-1 | Go | `core/database/effects/evidence_graphs_test.go` `TestPatchedGraphsResolve` *(new)*, table-driven over real writes | Observation add, text update, name update, delete → `PatchedGraphs == EvidenceGraphs == [g]`; Connect, Citation create with Observations, Subject delete with Observations → `PatchedGraphs` empty, `EvidenceGraphs` holds `g` | AC-2.1, AC-2.2, AC-2.3, D-1 |
| T-2 | Go | `registry_completeness_test.go` `TestGraphPatchedTables` *(new)* | Tables with `GraphPatched` = `observations`, `date_values`, `name_values`, `depiction_values` | D-1 |
| T-3 | Go | `registry_completeness_test.go` validate table | `GraphPatched` with no `EvidenceGraph` → error; on an `Unaudited` entry → error | D-1 |
| T-4 | Go | `api/ffi/handlers/citations_test.go` `TestUpdateObservation`, `TestAddObservationsToCitation` (new cases "reply row is the graph's row") | After the write, `proto.Equal(reply row, ListObservationsByEvidenceGraph row of the same id)` for a text, a name and a depiction row | AC-2.4 |
| T-5 | Go | same file, `TestUpdateObservation`, `TestAddObservationsToCitation`, `TestDeleteObservation` | `effects.PatchedGraphs == [graph id]` | AC-2.1, AC-2.2 |
| T-6 | Swift | `CatalogQueryRegistryTests.swift` `reloadedGraphsLeaveOutPatchedOnes` *(new)*; `SourcePageModelTests.swift` `mergedWriteEffectsUnion` | `evidenceGraphs [g1, g2]`, `patchedGraphs [g1]` → `reloadedEvidenceGraphs == [g2]`; `.anyOf([.patchedGraphs, .touchedHandles])` ids = `[g1, e1]`; merged → `patchedGraphs == []` | D-2, D-7, D-8 |
| T-7 | Swift | `CatalogQueryRegistryTests.swift` `observationWritePatchesItsGraph` *(new)* | FakeStore graph `g-1` warmed; apply(`evidenceGraphs`/`patchedGraphs [g-1]`, `.wroteObservations` with one updated, one new row, one deleted id) → rows updated in place, new row appended, deleted row gone; the snapshot lists the new row in display order; a Subject left with none `isCited == false`; `listSubjectsGraphIDs` unchanged; key not stale | AC-1.1, AC-1.2, AC-1.3, D-5 |
| T-8 | Swift | same file `patchedGraphWithoutItsRowsReloads` *(new)* | `patchedGraphs [g-1]` with no mutation → `g-1` read whole again; with `.wroteObservations(graphId: "g-2", …)` → `g-1` read whole again | AC-1.5, D-4 |
| T-9 | Swift | same file, `evidenceGraphEffectsReloadOnlyThatGraph` extended | `revalidatedKeys` for `evidenceGraphs [g-1]`, `patchedGraphs [g-1]` holds neither the rows nor the cells key of `g-1`; with `patchedGraphs []` it holds both; an entity page whose inputs hold `g-1` is revalidated in both cases | AC-1.6, AC-1.7, AC-1.8, D-9 |
| T-10 | Swift | same file `evidenceGraphRereadsTitlesForItsMemberHandles` *(replaces `evidenceGraphFollowsItsMemberHandles`)* | Warmed `g-1` with member `e-member`; apply(`handles: ["e-member"]`) → one `listSubjectMemberships` call (`store.script.calls`), memberships updated from the store, no whole read; apply(`handles: ["e-other"]`) → no call; apply with `patchedGraphs [g-1]`, the mutation and `handles: ["e-member"]` → one call | AC-1.4, D-6, D-7 |
| T-11 | Swift | `WorkspaceSessionTests.swift` `rereadPartSkipsKeysItDoesNotConcern` *(new)* | A `rereadPart` key whose `dependsOn` misses the ids: no read and `isFetching` never set | D-7 |
| T-12 | Swift | `CatalogQueryRegistryTests.swift` `observationWritesAreNoInvalidation` *(new)* | `.wroteObservations(…).invalidationKind == nil`; the registry invalidates no key for it | D-3 |
| T-13 | Swift | `ObservationEntryModelTests.swift` `writesPatchTheGraph` *(new)* | Graph key warmed; `nextWriteEffects` names `g` patched; after `addObservations`, `updateObservation`, `deleteObservation` the graph value holds the change and `listSubjectsGraphIDs` did not grow | AC-1.1, AC-1.2, AC-1.3, D-3 |

Must stay green: everything `scripts/gate.sh` runs. Most likely to break: `EvidenceGraphModelTests`, `PromoteModelTests`, `WorkspaceSessionTests` (scripted effects that name a graph), the verify-mode Go suite.

## 9. Definition of done

```
- [ ] Every AC in §2 is true: test name or manual check line for each
- [ ] Every T-# in §8 exists and passes
- [ ] scripts/lint.sh prints lint: PASS before the implementer reports; the orchestrator's gate.sh --no-perf run, beside review, prints gate: PASS (no perf) (gofmt, go vet, go test, go-verify, Xcode tests with no Swift warning, catalog and plan-doc checks); the orchestrator's one full run on the head merged with main prints gate: PASS (go-perf runs when the branch changes `api/`, `core/` (`core/version.go` aside), `go.mod`, `go.sum`, or the scripts the perf run goes through (`scripts/perf.sh`, `scripts/perf-report.py`, `scripts/test.sh`, `scripts/lib/checks.sh`))
- [ ] No Out line was implemented; no code outside §4 / §6 was refactored
- [ ] New user-facing copy is in L10n + Localizable.xcstrings; no stale strings left (none expected)
- [ ] Sweep: `rg -w "followsInputHandles\(EvidenceGraphRows|evidenceGraphFollowsItsMemberHandles"` across `.agents/`, `.cursor/rules/`, `docs/*.md` and `L10n.swift` with no hit left; `scripts/check-guidance-names.py` passes (lint.sh runs it)
- [ ] Every row of **Rules this plan bends** has the user's answer, and its rule is updated (none)
- [ ] UI matches the brief inventory; no new kit primitive unless the brief marks it New (no UI)
- [ ] Version bump: patch (VERSION, core/version.go, MARKETING_VERSION together)
- [ ] This plan: Status → Landed in #N (date); a Landed note lists every difference from the plan
- [ ] deployment-plan.md: map row status; completed.md: one short paragraph of what shipped
- [ ] Brief moved to spike-N/design/archive/ and spike-N/design/README.md updated (no brief)
- [ ] Domain doc updated: docs/catalog-caches.md, docs/macos-client-patterns.md, add-workspace-place (STEP-8)
- [ ] PR description: what shipped, AC evidence, deviations, manual check
```

## 10. Manual check

1. Open the dogfood project's 110-Subject Source; open its graph. Open a Citation in the composer, edit a promoted Person's Occupation and save. Back on the graph, the card shows the new value and the graph shows no loading state. (T-7 and T-13 prove no list is read; the app logs no FFI calls.)
2. Add a new Observation on an unpromoted Subject, then delete it. The card gains, then loses, the row.
3. Rename that Person in its name Observation. The Person card's footer and the Promote page's anchor show the new name.
4. Edit a participation's role on an Event's bridge. The Event card's title follows (Go's Event title).
5. Connect two cards (makes a bridge Subject). The graph reloads and shows the bridge, as today.
6. Open the Person page of the Person from step 1: it shows the new Occupation.
7. Drag a card after a save: it lands where dropped.

## 11. Risks and stop conditions

| Risk | Mitigation |
| --- | --- |
| The reply row differs from the graph read's row (a label, a display text) | T-4 fails first; stop (below) |
| A writer added later touches `observations` with no reply | D-4: the graph reloads, never goes stale |
| A Spike 20 PR (S20-11, S20-04) lands first on the same files | Rebase: S20-11 edits `deletedWith` lines in `CatalogQueryRegistry.swift`; S20-04 reads `registry.go`'s owned tables. Neither changes the lines this plan edits |

**Stop and report if:**

- T-4 fails: `listedWritten` / `listedProtos` and `listedProtosFromGraph` build a field differently. Report the field; do not change either builder.
- A batch from `UpdateObservation` or `AddObservationsToCitation` names, beside the flagged tables, a table with `EvidenceGraph` for the same graph (T-5 finds `PatchedGraphs` empty), for example an identity claim written by filing.
- `EvidenceGraphRows` gains a part an Observation write moves other than `observations`, `memberships` and `eventTitles` (check the loader at the base).
- A test outside §8 pins the whole graph reload on a member handle or on an Observation write and needs more than its scripted effects changed.

## 12. Open questions

None.

## 13. PR

**Title:** S19-23 — An Observation write patches its graph
**Body:** objective in one sentence; what shipped against US-1 and US-2; AC evidence; deviations from the plan; manual check; `Plan: docs/deployment-plan/spike-19/prs/S19-23-observation-write-patches-graph.md`.
