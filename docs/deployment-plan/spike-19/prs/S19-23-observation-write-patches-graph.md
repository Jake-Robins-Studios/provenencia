# S19-23 — An Observation write patches its graph

**Status:** Landed in #1215 (2026-12-08)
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
**Review:** [`S19-23-observation-write-patches-graph.review.md`](S19-23-observation-write-patches-graph.review.md) — Fits with changes / Ready with changes, 2 rounds
**Landed:** differences from the plan. The version is 0.76.3, the next patch over `main` (0.76.2). `invalidationsComeFromRegistrySpecs` pinned the graph key's `refreshes` slots, so its expected list changed to the new slots (the plan did not name it). The Go tests that call `observations.Update` (audit, autoreconciler, conclusiondetails, conclusionsummaries, graphcache, promotealign, search, observations) take its new `Observation` return; `observations_test.go` checks the date through the `Observation` that `Update` returns. The `TestDeleteSubject` case deletes a bridge Subject, the only Subject with Observations that `DeleteSubject` does not refuse. `evidenceGraphRereadsTitlesForItsMemberHandles` and `observationWritePatchesItsGraph` show the graph through `apply(location:)`, since `session.query` alone leaves a graph key hidden. T-12 is the new test `patchedGraphKeepsItsRowsAndCells`, not an extension of `evidenceGraphEffectsReloadOnlyThatGraph`. Review round 1 changed two things. It supersedes the §6 Deletes line that kept `ListByCitation` and `ListBySubject`: production no longer calls them, so they, `scanListed`, `hydrateNameValues` and the SQL `Listed` select are deleted. The row projection moved from the handlers to `graphfill.ListedRows`, which the handlers and the tests' `observationstest.ListByCitation` and `ListBySubject` share. The `citations` package tests read `observations` rows through `observationrow.Scan`, since `graphfill` imports `citations`. And a graph that is not on screen no longer re-reads its titles for a write that touches only a member handle: the graph key's titles refresh carries `hiddenRunsFor`, so such a graph goes stale as before, and a hidden graph the write patched still re-reads them (`hiddenEvidenceGraphGoesStaleForItsMemberHandles`). `graphfill.ListedRowsOf` is the one keep-then-project helper, shared by the handlers and `observationstest`.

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
| AC-1.1 | Graph `g-1` warmed; the composer updates Occupation "Farmer" → "Miller" on Subject `s1` | `g-1`'s cached rows hold "Miller" for that id; `listSubjects` is not called (`listSubjectsGraphIDs` stands for the whole read: the loader reads all five lists together); the key is not stale |
| AC-1.2 | The composer adds a new Observation on `s1` | The row is in `g-1`'s rows; `s1`'s card lists it in display order; no whole reload |
| AC-1.3 | The composer deletes an Observation | Its row is gone from `g-1`'s rows; a Subject left with none reads not cited (`isCited == false`); no whole reload |
| AC-1.4 | The write is on a promoted Subject whose Person handle `e-1` the write touches | Memberships and Event titles are read again once; the card footer shows the handle's new title; no whole reload |
| AC-1.5 | The write's effects name `g-1` as patched, but the app applies no mutation carrying its writes (or one for another graph) | `g-1` reloads whole, as today |
| AC-1.6 | One write makes a Subject or a claim and Observations in `g-1` (a bridge, a Citation with Observations) | `g-1` reloads whole, as today |
| AC-1.7 | A Person page built from `g-1`'s records is warmed when an Observation in `g-1` is written | It follows the write as today (revalidated through its inputs) |
| AC-1.8 | A card move after a patched write | Lands where dropped; the cells key was not reloaded by the Observation write |

**US-2.** As the engine, I report which graphs a batch moved only through Observation rows and their values, and reply with those rows as the graph read builds them.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-2.1 | `UpdateObservation` (text, name or depiction value) | `effects.patched_evidence_graphs == [g]`, `effects.evidence_graphs == [g]` |
| AC-2.2 | `AddObservationsToCitation`; `DeleteObservation` (a text row, and a row holding a name value) | Same as AC-2.1 |
| AC-2.3 | `CreateCitedBridge` (makes a Subject), `CreateCitationWithObservations`, `DeleteSubject` of a Subject with Observations | `evidence_graphs` holds `g`; `patched_evidence_graphs` is empty |
| AC-2.4 | The reply rows of `UpdateObservation`, `AddObservationsToCitation` and `CreateCitationWithObservations` | Equal (`proto.Equal`) those ids' rows in `ListObservationsByEvidenceGraph` after the write |

## 3. Scope

| In | Covered by |
| --- | --- |
| Go: `Effect.GraphRowsInReply`, `Set.PatchedEvidenceGraphs`; the Observation and owned value tables flagged | STEP-1, AC-2.1, AC-2.2, AC-2.3 |
| Wire: `WriteEffects.patched_evidence_graphs`; every Observation write reply built by the graph read's builder | STEP-2, AC-2.4 |
| Swift: decode; the follow slots; `merged(with:)` | STEP-3 |
| Swift: one dependency filter for every refresh; `needsReload`; `mergedPart` | STEP-4 |
| Swift: `CatalogEvidenceGraphWrite`, `EvidenceGraphRows.write(_:)`, `.wroteEvidenceGraph`, `ownKey(coveredBy:)` | STEP-5, AC-1.1, AC-1.2, AC-1.3, AC-1.5 |
| Swift: the graph and cells keys follow only graphs to reload; titles re-read | STEP-6, AC-1.4, AC-1.6, AC-1.7, AC-1.8 |
| `ObservationEntryModel`'s three writes pass their writes | STEP-7 |
| Docs: caches, client patterns, `add-workspace-place`, `add-ffi-handler`, `add-audit-scope` | STEP-8 |

| Out | Home |
| --- | --- |
| Entry on the card | S19-08 |
| A patch for a bridge write (`addBridge` makes a Subject, so it reloads) | S19-15, if its plan finds the reload too slow (a Subject case on `CatalogEvidenceGraphWrite`) |
| Move to Citation's reply and mutation | S19-14 (its write passes `.wroteEvidenceGraph`; Go needs nothing more) |
| Splitting titles into their own key | not planned (D-5) |
| The reloading sign while a part is re-read | [`docs/ideas/evidence-graph-followups.md`](../../../ideas/evidence-graph-followups.md) (already listed) |

## 4. Current state

| Area | Where | Today |
| --- | --- | --- |
| Effect entries | `core/database/effects/registry.go` `registry["observations"]`, `ownedValue` (`date_values`, `name_values`, `depiction_values`) | `EvidenceGraph` names the graph (`observationGraph`, `valueGraph(col)`); nothing says the reply carries the change |
| Effect type, set | `registry.go` `Effect`, `Set`, `Effect.validate` | `Set.EvidenceGraphs` is all a batch names; `core/database/graphcache/cache.go` `Drop`, `evidencelayer` and `graphfill` drop on it |
| Resolve | `core/database/effects/resolve.go` `Resolve` | `appendPath` puts every entry's `EvidenceGraph` ids in `set.EvidenceGraphs` |
| Wire | `api/proto/engine.proto` `message WriteEffects` (last field 16); `api/ffi/handlers/write_effects.go` `writeEffectsProto` | No patched field |
| Replies | `api/ffi/handlers/observations.go` `UpdateObservation` (`listedProtos` over `core/database/observations/write.go` `Update`'s `getListedTx`), `listedWritten` (over `observations.ListByCitation`; callers `AddObservationsToCitation`, `citations.go` `CreateCitationWithObservations`, `connect.go`) | Two SQL builders; the graph read (`source_read.go` `listedProtosFromGraph`, as `citations.go` `GetCitation` uses it) builds from graphcache. A patch needs the latter |
| Other writers of `observations` | `core/database/connect/connect.go`, `core/database/citations/citations.go` `InsertWithObservationsTx`, `core/database/deleteimpact/facets.go` `releaseObservation` | Each batch also holds a Subject, a Citation or a parent delete, which names the graph without the flag |
| Swift effects | `macos/App/Features/Workspace/Session/CatalogMutation.swift` `CatalogWriteEffects`; `macos/App/Platform/GoStore.swift` `mapWriteEffects` | No patched graphs |
| Slots | `CatalogQueryFollows.swift` `CatalogQueryFollows` (not `indirect`) | `.evidenceGraphs` only |
| Patch | `CatalogQueryPatch.swift` `ownKey(_:as:_:)` (follows nil), `sourcePageWrite()`; `WorkspaceSession.swift` `CatalogPatchResult`, `applyPatches` | `ownKey` cannot say "this key changed in a way the mutation does not cover" |
| Refresh | `CatalogQueryRefresh.swift` `Action.revalidate(dependsOn)`, `Action.run`, `merged`, `mergedRows`, `followsInputHandles`; `WorkspaceSession.revalidatedKeys(for:)`, `apply` | Only `.revalidate` carries a key filter; a `.run` starts for every warmed key whose slot names any id |
| Graph key | `CatalogQueryRegistry.swift` `case .evidenceGraph` | `refreshes`: `.applyHiddenPolicy(followsOwnId: .evidenceGraphs)`, `.followsInputHandles(EvidenceGraphRows.self)`; no `patches`; the loader reads five lists with `async let`. Descriptors come from `CatalogQueryKey.Kind.descriptor`, so a test cannot inject one |
| Cells key | same file `case .evidenceGraphPositions` | Reloads on `.evidenceGraphs`, though an Observation write moves no cell |
| Rows | `EvidenceGraphSnapshot.swift` `EvidenceGraphRows`, `EvidenceGraphSnapshot.build` | `build` sorts each card's rows with `observationDisplayOrder`; `isCited` is `!subjectObservations.isEmpty` |
| Entry writes | `macos/App/Features/Catalog/ObservationEntry/ObservationEntryModel.swift` `addObservations`, `updateObservation`, `deleteObservation` | `session.apply(effects)`, no mutation; every composer Observation write goes through them |
| Tests | `CatalogQueryRegistryTests.swift` `evidenceGraphFollowsItsMemberHandles`, `evidenceGraphEffectsReloadOnlyThatGraph`; `SourcePageModelTests.swift` `writeEffectsFieldSetIsPinned`, `mergedWriteEffectsUnion`; `api/ffi/handlers/citations_test.go` `TestUpdateObservation`, `TestAddObservationsToCitation`, `TestDeleteObservation`, `TestCreateCitationWithObservations`; `connect_test.go` `TestCreateCitedBridge`; `subjects_test.go` `TestDeleteSubject`; `ObservationEntryModelTests.swift` | The first pins the whole reload this PR replaces |

**Precedent.** The Source page's own writes, all four parts: `CatalogSourcePageWrite` (one case per returned row), `CatalogSourceWorkspace.write(_:)` (edits with `upsert` / `removeAll(ids:)` from `Platform/IdentifiableRows.swift`), `.wroteSourcePage(sourceId:writes:)`, and `sourcePageWrite()` (an `ownKey` loop). Copy each. `GetCitation` is the precedent for a reply built with `listedProtosFromGraph`. `Effect.ListsOnField` is the precedent for a flag that narrows another field of the entry; `Set.Relabeled` for a subset of another set.

## 5. Decisions

| ID | Decision | Why | Rejected |
| --- | --- | --- | --- |
| D-1 | Go flags `observations` and the three owned value tables `GraphRowsInReply`; their graph stays in `Set.EvidenceGraphs` and also goes in `Set.PatchedEvidenceGraphs` unless an unflagged change in the batch names it | Go's caches must still drop the graph; only the batch knows nothing else moved it | Dropping `EvidenceGraph` from those tables (Go caches go stale); a keyed Read (each graph-naming table would need it) |
| D-2 | `listedWritten` is the one Observation write reply, built after the commit with `graphfill.EvidenceGraph` and `listedProtosFromGraph`; `UpdateObservation` calls it too | The patched key loads from that builder, so the rows agree by construction; the title reads refill the graph next anyway | Pinning two builders equal with a test; inline copies per handler |
| D-3 | The wire keeps `evidence_graphs` and adds the subset; per-entity pages keep following `.evidenceGraphs` | Pages built from a graph's records behave as today | Taking patched graphs out of `evidence_graphs` (page followers would need two slots) |
| D-4 | Only `ObservationEntryModel`'s three writes pass `.wroteEvidenceGraph`; a graph Go patched that the mutation does not cover reloads whole | One write home (S19-05 D-9); a caller that forgets the mutation reloads instead of going stale | Go reporting deleted Observation ids (a second channel for the same fact) |
| D-5 | Memberships and Event titles are one part, re-read when the write patched this graph or touched a member handle; this replaces the whole reload on member handles | Handle titles and Go's Event titles follow an Observation write | Whole reload (defeats the PR on promoted Subjects); a titles key (ten readers of `EvidenceGraphRows` change) |
| D-6 | One key filter for every refresh: `dependsOn` moves from `.revalidate` onto `CatalogQueryRefresh`, read by `revalidatedKeys` and the `.run` loop through one helper | One place decides whether a write concerns a key | A second filter on `.run` |
| D-7 | `merged(with:)` leaves `patchedEvidenceGraphs` empty | A merged apply carries one mutation | Unioning (a graph one write reloads would read as patched) |
| D-8 | FakeStore is unchanged; tests script `nextWriteEffects` | `swift-tests.mdc`: the fake does not mirror engine rules | — |

**Rules this plan bends.** None.

## 6. Design

### Codebase fit

| New *(this PR adds)* | Kind | Closest existing | Why not reuse or extend it |
| --- | --- | --- | --- |
| `effects.Effect.GraphRowsInReply bool` *(new)* | field | `Effect.ListsOnField` | Extends the entry the same way |
| `effects.Set.PatchedEvidenceGraphs [][]byte` *(new)* | field | `Set.Relabeled` | Same shape: a subset of a sibling |
| `WriteEffects.patched_evidence_graphs = 17` *(new)* | proto field | `evidence_graphs = 14` | Additive |
| `CatalogWriteEffects.patchedEvidenceGraphs`, computed `reloadedEvidenceGraphs` *(new)* | Swift fields | `evidenceGraphs` | As above |
| `CatalogQueryFollows.patchedEvidenceGraphs`, `.reloadedEvidenceGraphs`, `indirect case anyOf([CatalogQueryFollows])` *(new)* | slots | `.evidenceGraphs` | New ids; `anyOf` unions row slots |
| `CatalogEvidenceGraphWrite` *(new)*, file `CatalogEvidenceGraphWrite.swift` | enum | `CatalogSourcePageWrite` | Its graph twin |
| `EvidenceGraphRows.write(_:) -> Bool` *(new)* | method | `CatalogSourceWorkspace.write(_:)` | Same |
| `CatalogMutation.wroteEvidenceGraph(graphId:writes:)` *(new)* | case | `.wroteSourcePage` | Same |
| `CatalogQueryPatch.evidenceGraphWrite()` *(new)* | patch | `sourcePageWrite()` | One `ownKey` call |
| `ownKey(_:as:coveredBy:_:)` parameter *(new)* | parameter | `ownKey` | Extended, not copied |
| `CatalogQueryRefresh.dependsOn` field, `concerns(_:_:reported:)` *(new)*; `.revalidate` loses its payload | field, func | `Action.revalidate(dependsOn)` | Moved, not added |
| `CatalogQueryRefresh.mergedPart(follows:as:dependsOn:read:merge:)` *(new)* | refresh | `mergedRows` | Same once-per-key `refreshCached` call; the part is the key's own, not rows by id |
| `EvidenceGraphTitles` *(new)* with `static func read(store:projectDir:graphID:)` | type | the `.evidenceGraph` loader | The loader calls it, so one place reads titles |

**Builds on.** The effects registry, the descriptor `patches` / `refreshes` registry (`add-workspace-place`), `ownKey`, `IdentifiableRows`, `ObservationEntryModel` as the one write home.
**Deletes.** On `.evidenceGraph`: `.applyHiddenPolicy(followsOwnId: .evidenceGraphs)`, `.followsInputHandles(EvidenceGraphRows.self)`. On `.evidenceGraphPositions`: `.applyHiddenPolicy(followsOwnId: .evidenceGraphs)`. `CatalogPatchResult.awaitingFirstValue` (renamed `.needsReload`). `followsInputHandles` becomes `private` (its one caller is `followsInputs`) with its doc fixed. `getListedTx` (its one caller, `Update`, returns the stored `Observation` instead). `ListByCitation` and `ListBySubject` stay: tests in other packages read them. The test `evidenceGraphFollowsItsMemberHandles` is replaced (T-9).
**Next adds.** S19-08 to S19-13 save through `ObservationEntryModel` and patch with no work. S19-14 passes `.wroteEvidenceGraph`; Go flags its write already. A Subject or bridge reply (S19-15) is one `CatalogEvidenceGraphWrite` case.

### Reach

None — no new navigation path. A hidden, stale graph key can take a patch; it stays stale and reloads when shown, as `patchCached` does.

### Scale

At the map's Scale (110 Subjects, about 5 Citations on one Artifact): before, one Observation write re-reads five lists (the Observation list is every row of the graph) plus the cells key. After, it re-reads memberships and Event titles once, the keyed reads it reported (`citations`, `evidence_graph_progress`), and rebuilds the snapshot from patched rows; the canvas rebuilds only the card whose model changed (`GraphCanvasItemLayer.update`). The patch is one pass over the graph's Observation array. Go refills its graph once after the write (D-2), where the next read refilled it before. No budget is set.

### Edges

- **Assumptions.** Card order comes from `build`'s sort, not array order (T-8); a patched row lands at the end of `observations`, and readers of that array (`evidenceGraphContent`, Promote, the composer's derived keys) look rows up by id or Subject.
- **Neighbors.** A batch that also makes a Subject, Citation or claim in the graph is not patched (T-1). A patched graph with no covering mutation, or one for another graph, reloads (T-7). A touched handle that is not a member re-reads nothing (T-9).
- **Removed inputs.** A deleted row leaves its card; a Subject with no rows left is not cited (T-8). A delete of an id the cache lacks changes nothing (`removeAll(ids:)`, T-6).
- **Other writers.** Of `observations`: Connect, Citation create, `releaseObservation` under a parent delete; each batch names the graph unflagged and reloads (T-1). Of the value tables: only Observation writes reach a graph (`valueGraph` walks `observations`); a Source date names no graph.
- **Real data.** None — no table-driven rule.
- **Untrusted size.** None — app-written rows, one graph's worth.

### Schema

None — no catalog change.

### Go core

| Package | Change |
| --- | --- |
| `core/database/effects` `registry.go` | `Effect.GraphRowsInReply bool` *(new)*: "every write of this table returns its rows as the graph read builds them, or names what it deleted, so the app patches its cached graph; Resolve lists the graphs EvidenceGraph names in Set.PatchedEvidenceGraphs too, unless an unflagged change names them". `validate`: the flag without `EvidenceGraph`, or on an `Unaudited` entry, is an error. `Set.PatchedEvidenceGraphs [][]byte` *(new)*, doc "the subset of EvidenceGraphs named only by GraphRowsInReply changes". `registry["observations"]` and `ownedValue` set the flag |
| `core/database/effects` `resolve.go` | Replace the `appendPath` call for `EvidenceGraph` with `ids, err := runPath(w, table, eff.EvidenceGraph)`, then `set.EvidenceGraphs = appendIDs(set.EvidenceGraphs, ids)` and `inReply = appendIDs(inReply, ids)` or `notInReply = appendIDs(notInReply, ids)` by the flag (locals; `appendIDs` dedupes). After the loop, `set.PatchedEvidenceGraphs` = the ids of `inReply` not in `notInReply`, in `inReply` order |

### FFI

`api/proto/engine.proto` `WriteEffects`: `repeated string patched_evidence_graphs = 17;` commented "The subset of evidence_graphs whose only change is Observation rows and their values, which the write's reply carries: the app patches those graphs instead of reloading them." `writeEffectsProto` sets it from `set.PatchedEvidenceGraphs`. Regenerate with `./scripts/generate-proto.sh`.

`listedWritten(c, citationID, written)` keeps its signature (D-2); its body becomes `citations.Get(c, citationID)`'s `GraphID`, then `eg, err := graphfill.EvidenceGraph(c.Graph(), graphID)` and `listedProtosFromGraph(c, eg, citationID)`, kept to the written ids in written order (a written id missing from the graph is skipped, as `listedWritten` does today). `observations.Update` returns `(Observation, []rowchange.Change, error)`, the row `updateOne` stored; `UpdateObservation` replies with `listedWritten(c, row.CitationID, []observations.Observation{row})[0]`. Callers of `listedWritten` (Add, Citation create, Connect) change nothing. No method changes.

### macOS

| Piece | Home | Shape |
| --- | --- | --- |
| Effects | `CatalogMutation.swift`, `GoStore.swift` | `var patchedEvidenceGraphs: [String] = []` right after `evidenceGraphs`; `var reloadedEvidenceGraphs: [String]` = `evidenceGraphs` without it, in order; `merged(with:)` passes `patchedEvidenceGraphs: []`. `mapWriteEffects` copies it |
| Slots | `CatalogQueryFollows.swift` | `indirect case anyOf([CatalogQueryFollows])`: `ids(in:)` unions members' ids in first-seen order; `isCatalogWide` false; `requireRowIDs()` on it preconditions a non-empty list and calls `requireRowIDs()` on each member |
| One filter | `CatalogQueryRefresh.swift`, `WorkspaceSession.swift` | `let dependsOn: (@MainActor @Sendable (WorkspaceSession, CatalogQueryKey) -> Set<String>?)?` on `CatalogQueryRefresh` (a nil field: any id); `Action` is `.revalidate` (no payload) or `.run(Run)`. `func concerns(_ session: WorkspaceSession, _ key: CatalogQueryKey, reported: Set<String>) -> Bool`: false for an empty `reported`; true when the field is nil or returns nil; else not disjoint. `applyHiddenPolicy(follows:ids:)`, `followsValue` and `applyHiddenPolicyOnAny` set it to the closures they use today; `merged` and `mergedRows` leave it nil. The fileprivate inits take `dependsOn` as a parameter defaulting to nil. `revalidatedKeys` and `apply`'s `.run` loop each call `concerns` first, with `reported` = `Set(refresh.follows.ids(in: effects))`, cached per slot in a local dictionary as `reportedBySlot` is today; a `.run` that does not concern a key is skipped, and a concerned stale or valueless key takes the fallback as today |
| Patch result | `WorkspaceSession.swift` | Rename `.awaitingFirstValue` to `.needsReload`, doc listing both reasons (first load in flight; the write changed the key in a way the mutation does not cover) |
| `mergedPart` | `CatalogQueryRefresh.swift` | `static func mergedPart<Value: Sendable, Part: Sendable>(follows: CatalogQueryFollows, as _: Value.Type, dependsOn: @escaping @MainActor @Sendable (WorkspaceSession, CatalogQueryKey) -> Set<String>?, read: @escaping @MainActor @Sendable (WorkspaceSession, CatalogQueryKey) async throws -> Part, merge: @escaping @MainActor @Sendable (inout Value, Part) -> Void) -> CatalogQueryRefresh`: one `refreshCached` call per key, whose `read` ignores the ids |
| Writes | `CatalogEvidenceGraphWrite.swift` *(new)*; `EvidenceGraphSnapshot.swift` | `enum CatalogEvidenceGraphWrite: Sendable, Equatable { case observation(CatalogObservation); case deletedObservation(id: String) }`. `EvidenceGraphRows.write(_:) -> Bool`: `observations.upsert(row)` / `observations.removeAll(ids: [id])` |
| Mutation | `CatalogMutation.swift` | `.wroteEvidenceGraph(graphId: String, writes: [CatalogEvidenceGraphWrite])`, `invalidationKind` nil |
| `ownKey` | `CatalogQueryPatch.swift` | `ownKey(_:as:coveredBy: CatalogQueryFollows? = nil, _:)`: the patch's `follows` is `coveredBy`. A key with `ids.contains(key.ownId)` whose `ownId` the mutation does not name (no mutation, or `.wroteEvidenceGraph` for another `graphId`) answers `.needsReload`; a matching mutation with empty `writes` patches nothing and answers `.unchanged`; otherwise it behaves as today. Type doc: "`follows` names the ids the patch gets; a patch may read the mutation either way" |
| Row patch | `CatalogQueryPatch.swift` | `evidenceGraphWrite()` = `ownKey(.evidenceGraph, as: EvidenceGraphRows.self, coveredBy: .patchedEvidenceGraphs)` writing each write in order, as `sourcePageWrite()` does |
| Titles | `EvidenceGraphSnapshot.swift` | `struct EvidenceGraphTitles: Sendable, Equatable { var memberships: [CatalogSubjectMembership]; var eventTitles: [String: CatalogSourceEventTitle] }`; `read(store: any GenealogyStore, projectDir: String, graphID: String) async throws` runs the two lists as `async let` |
| Graph key | `CatalogQueryRegistry.swift` `.evidenceGraph` | `patches: [.evidenceGraphWrite()]`; `refreshes: [.applyHiddenPolicy(followsOwnId: .reloadedEvidenceGraphs), .mergedPart(follows: .anyOf([.patchedEvidenceGraphs, .touchedHandles]), as: EvidenceGraphRows.self, dependsOn:` own id ∪ the value's `inputs.handles`, nil when no value`, read: { session, key in try await EvidenceGraphTitles.read(store: session.store, projectDir: key.project.projectDir, graphID: key.id) }, merge:` sets `memberships` and `eventTitles``)]`. The loader reads titles through `EvidenceGraphTitles.read`. Update the arm's comment |
| Cells key | `.evidenceGraphPositions` | `.applyHiddenPolicy(followsOwnId: .reloadedEvidenceGraphs)` |
| Entry writes | `ObservationEntryModel.swift` | `addObservations` → `.wroteEvidenceGraph(graphId: graphID, writes: written.0.map { .observation($0) })`; `updateObservation` → `[.observation(written.0)]`; `deleteObservation` → `[.deletedObservation(id: id)]`. `addBridge`, `addTerm` unchanged |

### Strings

None — no copy.

## 7. Steps

**STEP-1 — Go: flag the tables whose rows the reply carries**
Files: `core/database/effects/registry.go`, `resolve.go`, `registry_completeness_test.go`.
Do: §6 Go core. Add T-2, T-3.
Check: `scripts/test.sh go ./core/database/effects` passes.

**STEP-2 — Wire and replies**
Files: `api/proto/engine.proto`, generated `api/proto/engine/engine.pb.go` and `macos/App/Platform/Generated/engine.pb.swift`, `api/ffi/handlers/write_effects.go`, `observations.go`, `core/database/observations/write.go`, `core/database/observations/observationstest/observationstest.go`, `citations_test.go`, `connect_test.go`, `subjects_test.go`. Skill: `add-ffi-handler`.
Do: §6 FFI; run `./scripts/generate-proto.sh`. Add T-1, T-4.
Check: `scripts/test.sh go ./api/ffi/handlers` passes.

**STEP-3 — Swift: decode and follow**
Files: `CatalogMutation.swift`, `GoStore.swift`, `CatalogQueryFollows.swift`, `SourcePageModelTests.swift`, `CatalogQueryRegistryTests.swift`.
Do: §6 rows Effects and Slots. Add `patchedEvidenceGraphs` after `evidenceGraphs` in `writeEffectsFieldSetIsPinned`; T-5.
Check: `scripts/test.sh swift -only-testing:ProvenenciaTests/SourcePageModelTests -only-testing:ProvenenciaTests/CatalogQueryRegistryTests` passes.

**STEP-4 — Session: one filter, needsReload, mergedPart**
Files: `CatalogQueryRefresh.swift`, `WorkspaceSession.swift`.
Do: §6 rows One filter, Patch result, `mergedPart`; make `followsInputHandles` private. No descriptor uses `mergedPart` yet; T-10 comes in STEP-6.
Check: `scripts/test.sh swift -only-testing:ProvenenciaTests/WorkspaceSessionTests -only-testing:ProvenenciaTests/CatalogQueryRegistryTests` passes unchanged (every existing refresh behaves as before).

**STEP-5 — The write enum, the mutation and the row patch**
Files: `CatalogEvidenceGraphWrite.swift` *(new)*, `EvidenceGraphSnapshot.swift`, `CatalogMutation.swift`, `CatalogQueryPatch.swift`, `EvidenceGraphSnapshotTests.swift`, `CatalogQueryRegistryTests.swift`.
Do: §6 rows Writes, Mutation, `ownKey`, Row patch. Add T-6, T-11.
Check: `scripts/test.sh swift -only-testing:ProvenenciaTests/EvidenceGraphSnapshotTests -only-testing:ProvenenciaTests/CatalogQueryRegistryTests` passes.

**STEP-6 — The graph and cells keys**
Files: `EvidenceGraphSnapshot.swift`, `CatalogQueryRegistry.swift`, `CatalogQueryRegistryTests.swift`, `WorkspaceSessionTests.swift`.
Do: §6 rows Titles, Graph key, Cells key. Replace `evidenceGraphFollowsItsMemberHandles` with T-9; add T-7, T-8, T-10; extend `evidenceGraphEffectsReloadOnlyThatGraph` (T-12).
Check: `scripts/test.sh swift -only-testing:ProvenenciaTests/CatalogQueryRegistryTests -only-testing:ProvenenciaTests/EvidenceGraphModelTests -only-testing:ProvenenciaTests/PromoteModelTests -only-testing:ProvenenciaTests/WorkspaceSessionTests` passes.

**STEP-7 — The entry model's writes**
Files: `ObservationEntryModel.swift`, `ObservationEntryModelTests.swift`. Skill: `add-swift-test`.
Do: §6 row Entry writes. Add T-13.
Check: `scripts/test.sh swift -only-testing:ProvenenciaTests/ObservationEntryModelTests -only-testing:ProvenenciaTests/CitationComposerModelTests` passes; `scripts/lint.sh` prints `lint: PASS`.

**STEP-8 — Docs**
Files: `docs/catalog-caches.md` (per-view query results row: the graph's rows take an Observation write through `.wroteEvidenceGraph` and re-read their titles; the rows and cells keys reload on `reloadedEvidenceGraphs`), `docs/macos-client-patterns.md` (line 89: `patched_evidence_graphs` beside `evidenceGraphs`, `.wroteEvidenceGraph` in the mutations list; line 117: "the Evidence graph follows `evidenceGraphs`" becomes: its reload follows `reloadedEvidenceGraphs` and an Observation write patches it), `.agents/skills/add-workspace-place/SKILL.md` (Patch row: `evidenceGraphWrite()` beside `sourcePageWrite()`, `ownKey(coveredBy:)`, `needsReload`; Refresh row: the one `dependsOn` filter, `mergedPart`, `anyOf`, the two new slots), `.agents/skills/add-ffi-handler/SKILL.md` (section "Catalog RPCs": a write of a `GraphRowsInReply` table replies through `listedWritten`, which builds from the graph after the commit), `.agents/skills/add-audit-scope/SKILL.md` (after "Set `EvidenceGraph` too only when the graph cache loads the table's rows": set `GraphRowsInReply` only when every write of the table replies with its rows), `VERSION`, `core/version.go`, `MARKETING_VERSION`, `docs/deployment-plan/spike-19/completed.md`, the map row, this plan.
Do: per the Definition of done.
Check: `python3 scripts/check-plan-docs.py docs/deployment-plan/spike-19/prs/S19-23-observation-write-patches-graph.md` reports no errors; `scripts/lint.sh` prints `lint: PASS`.

Commits: one per behavior. The subject is one full imperative sentence that says what changed for the researcher, ending in a period, like the rest of `git log` ("Restore list scroll after the sort is applied."). No WIP commits.

## 8. Tests

| ID | Layer | File · test | Case: input → expected | Covers |
| --- | --- | --- | --- | --- |
| T-1 | Go | New cases in `citations_test.go` `TestUpdateObservation` (text, name, depiction), `TestAddObservationsToCitation`, `TestDeleteObservation` (text row, row with a name value), `TestCreateCitationWithObservations`; `connect_test.go` `TestCreateCitedBridge`; `subjects_test.go` `TestDeleteSubject` | The three Observation writes → `PatchedEvidenceGraphs == [graph]` and `EvidenceGraphs == [graph]`; the other three → `EvidenceGraphs` holds the graph, `PatchedEvidenceGraphs` empty | AC-2.1, AC-2.2, AC-2.3, D-1 |
| T-2 | Go | `registry_completeness_test.go` `TestGraphRowsInReplyTables` *(new)* | Flagged tables = `observations`, `date_values`, `name_values`, `depiction_values` | D-1 |
| T-3 | Go | `registry_completeness_test.go` `TestGraphRowsInReplyValidate` *(new)*, table-driven like `TestListsValidate` | Flag without `EvidenceGraph` → error; flag on an `Unaudited` entry → error; flag with `EvidenceGraph` → nil | D-1 |
| T-4 | Go | `citations_test.go` `TestUpdateObservation`, `TestAddObservationsToCitation`, `TestCreateCitationWithObservations` (case "reply rows are the graph's rows") | After the write, each reply row `proto.Equal` the `ListObservationsByEvidenceGraph` row of its id, for a text, a name and a depiction row | AC-2.4, D-2 |
| T-5 | Swift | `CatalogQueryRegistryTests.swift` `reloadedGraphsLeaveOutPatchedOnes` *(new)*; `SourcePageModelTests.swift` `mergedWriteEffectsUnion` | `evidenceGraphs [g1, g2]`, patched `[g1]` → `reloadedEvidenceGraphs == [g2]`; `.anyOf([.patchedEvidenceGraphs, .touchedHandles])` ids = `[g1, e1]`; merged → patched `[]` | D-3, D-7 |
| T-6 | Swift | `EvidenceGraphSnapshotTests.swift` `aGraphWriteEditsItsRows` *(new)* | `.observation` of a held id replaces in place → true; of a new id appends → true; an equal row → false; `.deletedObservation` of a held id → true, of a missing id → false | AC-1.1, AC-1.2, AC-1.3 |
| T-7 | Swift | `CatalogQueryRegistryTests.swift` `patchedGraphWithoutItsWritesReloads` *(new)* | Patched `[g-1]` with no mutation → `g-1` read whole (`listSubjectsGraphIDs` grows); with `.wroteEvidenceGraph(graphId: "g-2", writes: [])` → same | AC-1.5, D-4 |
| T-8 | Swift | same file `observationWritePatchesItsGraph` *(new)* | FakeStore graph `g-1` warmed; apply(evidence and patched `[g-1]`, `.wroteEvidenceGraph` with an updated, a new and a deleted row) → rows patched; the snapshot lists the new row in display order; a Subject left with none `isCited == false`; `listSubjectsGraphIDs` unchanged; key not stale | AC-1.1, AC-1.2, AC-1.3 |
| T-9 | Swift | same file `evidenceGraphRereadsTitlesForItsMemberHandles` *(replaces `evidenceGraphFollowsItsMemberHandles`)* | Warmed `g-1` with member `e-member`; apply(`handles: ["e-member"]`) → `store.script.calls(CoreMethod.listSubjectMemberships).count == 1`, memberships from the store, `listSubjectsGraphIDs` unchanged; `handles: ["e-other"]` → 0 calls; patched `[g-1]` with its mutation and `handles: ["e-member"]` → 1 call. (`listEvidenceGraphEventTitles` has no counter and is not asserted) | AC-1.4, D-5, D-6 |
| T-10 | Swift | `WorkspaceSessionTests.swift` `aPartReReadSkipsKeysItDoesNotConcern` *(new)* | Two warmed graph keys `g-1`, `g-2`; patched `[g-1]` with its mutation → one memberships read, for `g-1`; `g-2`'s handle never shows `isFetching` | D-6 |
| T-11 | Swift | `CatalogQueryRegistryTests.swift` `graphWritesAreNoInvalidation` *(new)* | `.wroteEvidenceGraph(graphId: "g-1", writes: []).invalidationKind == nil`; the registry invalidates no key for it | D-4 |
| T-12 | Swift | same file, `evidenceGraphEffectsReloadOnlyThatGraph` extended | `revalidatedKeys` for evidence and patched `[g-1]` holds neither the rows nor the cells key of `g-1`; with patched `[]` it holds both; an entity page whose inputs hold `g-1` is revalidated either way | AC-1.6, AC-1.7, AC-1.8 |
| T-13 | Swift | `ObservationEntryModelTests.swift` `writesPatchTheGraph` *(new)* | Graph key warmed; `nextWriteEffects` names `g` patched; after `addObservations`, `updateObservation`, `deleteObservation` the graph value holds each change and `listSubjectsGraphIDs` did not grow | AC-1.1, AC-1.2, AC-1.3, D-4 |

Swift tests make a graph key visible with `session.query(...)`, as the suite's other tests do; a hidden key only goes stale. Steps 2 to 7 need a macOS host (`generate-proto.sh`, Xcode).

Must stay green: everything `scripts/gate.sh` runs. Most likely to break: `WorkspaceSessionTests` (every refresh now passes the one filter), `EvidenceGraphModelTests`, `PromoteModelTests`, the verify-mode Go suite.

## 9. Definition of done

```
- [ ] Every AC in §2 is true: test name or manual check line for each
- [ ] Every T-# in §8 exists and passes
- [ ] scripts/lint.sh prints lint: PASS before the implementer reports; the orchestrator's gate.sh --no-perf run, beside review, prints gate: PASS (no perf) (gofmt, go vet, go test, go-verify, Xcode tests with no Swift warning, catalog and plan-doc checks); the orchestrator's one full run on the head merged with main prints gate: PASS (go-perf runs when the branch changes `api/`, `core/` (`core/version.go` aside), `go.mod`, `go.sum`, or the scripts the perf run goes through (`scripts/perf.sh`, `scripts/perf-report.py`, `scripts/test.sh`, `scripts/lib/checks.sh`))
- [ ] No Out line was implemented; no code outside §4 / §6 was refactored
- [ ] New user-facing copy is in L10n + Localizable.xcstrings; no stale strings left (none expected)
- [ ] Sweep: `rg -w "awaitingFirstValue|evidenceGraphFollowsItsMemberHandles|getListedTx"` and `rg "followsInputHandles\(EvidenceGraphRows"` across `.agents/`, `.cursor/rules/`, `docs/*.md` and `L10n.swift` with no hit left; `scripts/check-guidance-names.py` passes (lint.sh runs it)
- [ ] Every row of **Rules this plan bends** has the user's answer, and its rule is updated (none)
- [ ] UI matches the brief inventory; no new kit primitive unless the brief marks it New (no UI)
- [ ] Version bump: patch (VERSION, core/version.go, MARKETING_VERSION together)
- [ ] This plan: Status → Landed in #N (date); a Landed note lists every difference from the plan
- [ ] deployment-plan.md: map row status; completed.md: one short paragraph of what shipped
- [ ] Brief moved to spike-N/design/archive/ and spike-N/design/README.md updated (no brief)
- [ ] Domain doc updated: docs/catalog-caches.md, docs/macos-client-patterns.md and the three skills (STEP-8)
- [ ] PR description: what shipped, AC evidence, deviations, manual check
```

## 10. Manual check

1. Open the dogfood project's 110-Subject Source and its graph. Open a Citation in the composer, edit a promoted Person's Occupation and save. Back on the graph, the card shows the new value and the graph shows no loading state. (T-8 and T-13 prove no list is read; the app logs no FFI calls.)
2. Add a new Observation on an unpromoted Subject, then delete it. The card gains, then loses, the row.
3. Rename that Person in its name Observation. The Person card's footer and the Promote page's anchor show the new name.
4. Edit a participation's role on an Event's bridge. The Event card's title follows (Go's Event title).
5. Connect two cards (makes a bridge Subject). The graph reloads and shows the bridge, as today.
6. Open the Person page of the Person from step 1: it shows the new Occupation.
7. Drag a card after a save: it lands where dropped.

## 11. Risks and stop conditions

| Risk | Mitigation |
| --- | --- |
| A writer added later touches `observations` with no reply | D-4: the graph reloads, never goes stale |
| A Spike 20 PR (S20-11, S20-04) lands first on the same files | Rebase: S20-11 edits `deletedWith` lines in `CatalogQueryRegistry.swift`; S20-04 reads `registry.go`'s owned tables. Neither changes the lines this plan edits |

**Stop and report if:**

- A batch from `UpdateObservation` or `AddObservationsToCitation` also names the same graph through an unflagged table (T-1 finds `PatchedEvidenceGraphs` empty), for example an identity claim written by filing.
- A write that touches a member handle (merge, handle delete, Promote) moves `subjects` or `observations` without naming the graph in `evidence_graphs` (check `registry.go` for those tables before STEP-6).
- `EvidenceGraphRows` holds a part an Observation write moves other than `observations`, `memberships` and `eventTitles` (check the loader at the base).
- Moving `dependsOn` onto `CatalogQueryRefresh` changes which keys an existing test revalidates.
- A test outside §8 pins the whole graph reload on a member handle or on an Observation write and needs more than its scripted effects changed.

## 12. Open questions

None.

## 13. PR

**Title:** S19-23 — An Observation write patches its graph
**Body:** objective in one sentence; what shipped against US-1 and US-2; AC evidence; deviations from the plan; manual check; `Plan: docs/deployment-plan/spike-19/prs/S19-23-observation-write-patches-graph.md`.
