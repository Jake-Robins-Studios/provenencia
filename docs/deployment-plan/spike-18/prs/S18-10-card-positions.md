# S18-10 — Card positions are their own cached value

**Status:** Landed in #1106 (2026-12-02)
**Spike / slice:** Spike 18 · Batch 3 — Evidence graph snapshot
**Map row:** [`../deployment-plan.md`](../deployment-plan.md#pr-map)
**Brief:** — (no chrome change: a card lands where it lands today; only what is rebuilt and what is evicted changes)
**Board:** —
**Depends on:** —
**Blocks:** —
**Branch:** `s18-10-card-positions`
**Version bump:** patch — a card drop stops rebuilding the graph's text, and a deleted graph's cached values leave ([`docs/versioning.md`](../../../versioning.md))
**Skills to load:** [`add-workspace-place`](../../../../.agents/skills/add-workspace-place/SKILL.md), [`add-swift-test`](../../../../.agents/skills/add-swift-test/SKILL.md)
**Rules that bind:** `.cursor/rules/go-tests.mdc`, `.cursor/rules/swift-tests.mdc`, `.cursor/rules/macos-client.mdc`
**Context:** [audit M14](../app-audit.md#m14--moving-one-card-rebuilds-the-graphs-snapshot-and-text-twice); cache contract rules 2, 4 and 5 in [`macos-client-patterns.md`](../../../macos-client-patterns.md); [`catalog-caches.md`](../../../catalog-caches.md) "Derived values" and "Per-view query results"; working rules (Batch 3) "A derived value's inputs are the keys whose change it shows", "A graph's cached values leave with the graph"; spike-wide "The Citation composer gets no new work"
**Planned:** 2026-12-02 against `main` @ `876fced`
**Review:** [`S18-10-card-positions.review.md`](S18-10-card-positions.review.md) — Fits with changes / Ready with changes, 2 rounds
**Landed:** Built on `df46e8d10` (main had moved from the Planned `876fced`; every §4 row still true). `TestDeleteSourceReportsItsGraphs` deletes its fresh Source's Artifact before the Source (a Source with an Artifact refuses to delete) and creates the second graph with that Artifact. A patch that changes nothing now also restarts an in-flight read (`replaceValue`), so D-4's "cancels an older in-flight read" holds for the confirming write too, and `groupModel()` needs no settling. The content's names supersede D-3's (user call in review): `DerivedValueID.evidenceGraphContent`, `evidenceGraphContent(graphID:)` sync and async; the placed value is `placedEvidenceGraphSnapshot(graphID:)`, replacing `cachedEvidenceGraphSnapshot`.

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

Dropping a card on the Evidence graph rebuilds no card text and no content snapshot: the positions are a cached value of their own, and a cheap step puts the cards at those positions. The write's confirming patch is skipped when the cell already matches, so a drop of k cards costs k rebuilds of the placed snapshot, not 2k rebuilds of every card's text (audit M14). Deleting an Evidence graph, or its Source, evicts the graph's hidden keys and what is derived from them, and hidden graphs count toward the hidden-entity cap, so a visited graph no longer stays cached until the window closes (S16-27 review note).

**Why now.** Batch 3's bar 6: "A move or a new line costs one rebuild."

**What stays.** Where a card lands, how a failed position write reverts and toasts, the k position writes of a group drop, and every Citation composer file apart from the vocabulary's one build line. `EvidenceGraphRows` and its loader are unchanged.

## 2. User stories

**US-1.** As a researcher dragging cards on a large graph, each drop updates the card's cell and nothing else, so the canvas stays quick.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-1.1 | A loaded graph with card `s1` at (0,0); read `displayText`; `commitDrag(s1, …)` to (3,1); read `displayText`; await `lastPositionWrite`; read `displayText` | `.evidenceGraphText` build count 1; `.evidenceGraphSnapshot` build count 1; `.placedEvidenceGraphSnapshot` build count 2; `displaySnapshot` has `s1` at (3,1) |
| AC-1.2 | Same graph; a group drop of `s1` and `s2` | 2 position writes in order, as today; `.evidenceGraphText` and `.evidenceGraphSnapshot` build counts unchanged by the drop |
| AC-1.3 | A drop whose write fails, with no newer move | The card returns to its confirmed cell and the failure toast shows, as today |
| AC-1.4 | The graph's positions have not loaded yet | A drag commits nothing: no position write, the card stays at its cell |
| AC-1.5 | The positions key holds `s1` at (5,5); the rows read with the content hold `s1` at (0,0) and `s2` at (1,0); the key lacks `s2` | Placed snapshot: `s1` at (5,5), `s2` at (1,0); its card ids equal the content snapshot's |

**US-2.** As a researcher who deletes a graph or a Source, the app drops what it cached for that graph.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-2.1 | Go: delete an empty graph `g` | The write's effects report `deleted` `evidence_graph` = [`g`] |
| AC-2.2 | Go: delete a Source with its default graph and one more | `deleted` holds `source` = [the Source] and `evidence_graph` = both graph ids |
| AC-2.3 | Swift: graphs `g1` and `g2` visited and hidden; their rows, positions and citation counts warmed, `g1`'s snapshot, placed snapshot and text built; apply effects with `deleted` `evidence_graph` = [`g1`] | `g1`'s three keys and its derived entries are gone; `g2`'s stay |
| AC-2.4 | Same, but `g1`'s graph place is on screen | `g1`'s keys stay (a visible key reads gone on reload, as for a Source page) |
| AC-2.5 | Graph `g0` shown first, then 51 Person pages (51 hidden: `g0` and 50 pages; the last page is on screen) | `g0`'s keys are evicted (least recently shown); every Person page's keys stay |

## 3. Scope

| In | Covered by |
| --- | --- |
| `evidence_graphs` reports its delete in the write's effects | STEP-1, AC-2.1, AC-2.2 |
| `CatalogDeletedEntity.evidenceGraph`; the graph's keys declare `deletedWith: .evidenceGraph`; the hidden-entity cap counts graphs | STEP-2, AC-2.3–AC-2.5 |
| The positions key, warmed with the rows by the canvas and composer places | STEP-3 |
| The placed snapshot; the canvas and composer slot read it, card text and the composer vocabulary read the content | STEP-4, AC-1.5 |
| A move patches only the positions key; the confirming patch is skipped on a match; a move needs the positions | STEP-5, AC-1.1–AC-1.4 |
| Cache docs | STEP-6 |

| Out | Home |
| --- | --- |
| Drag performance inside `GraphCanvas` | not planned (dropped, user 2026-12-01) |
| A keyboard model for the canvas | not planned (dropped, user 2026-12-01) |
| A Property rename reaching a visited canvas | [`docs/ideas/evidence-graph-followups.md`](../../../ideas/evidence-graph-followups.md#a-property-rename-leaves-a-visited-canvas-on-the-old-label) |
| `.citationsByArtifact` keys of a deleted graph (two ids, no `ownId`) | Spike 20's [S20-11](../../spike-20/deployment-plan.md#s20-11--hidden-source-pages-count-toward-the-cache-cap) (pulled in from the ideas folder, 2026-12-07) |
| The fake composing a delete's effects | S18-38 |
| Property usage counts as their own key | S18-11 |
| Rows stop carrying cells; the composer awaits the positions key | [`docs/ideas/evidence-graph-followups.md`](../../../ideas/evidence-graph-followups.md#the-rows-still-read-positions) |

## 4. Current state

| Area | Where | Today |
| --- | --- | --- |
| Rows | `macos/App/Features/Workspace/Session/EvidenceGraphSnapshot.swift` `EvidenceGraphRows` (`positions`, `updatingPosition`) | A move rewrites the whole rows value, bumping the key every derived value reads |
| Content join | same file `EvidenceGraphSnapshot.build(rows:types:rules:)` | Joins Subjects with the cells read with the rows; drops a Subject with no cell |
| Snapshot accessors | `WorkspaceSession+EvidenceGraphs.swift` `cachedEvidenceGraphSnapshot(graphID:)`, `evidenceGraphSnapshot(graphID:) async`, `EvidenceGraphSnapshotKeys` | `.evidenceGraphSnapshot` reads rows, properties, rules; nothing reads cells apart from content |
| Derived ids | `WorkspaceSession+Derived.swift` `DerivedValueID` | No placement id |
| Card text | `macos/App/Features/EvidenceGraph/EvidenceGraphModel.swift` `displayText` | Input `.derived(.evidenceGraphSnapshot(graphID:))`; rebuilt on each move |
| Composer vocabulary | `macos/App/Features/CitationComposer/CitationComposerContext.swift` `vocabulary` | Input `.derived(.evidenceGraphSnapshot(graphID:))`; builds from `graphSnapshot` (`cachedEvidenceGraphSnapshot`); reads no cell. `CitationComposerModel` `composerSlot(in: graphSnapshot, …)` reads cells. `waitForGraph` and `warmCatalogHandles` await only the rows key |
| Move path | `EvidenceGraphModel.swift` `applyPositionPatch`, `persistPositionOrRevert`, `allowsCardMoves`, `beginGroupDrag`, `commitDrag`, `commitGroupDrag`, `moveSubject`, `moveSubjects` | Each move and each confirm calls `session.setQueryValue(graphKey, rows.updatingPosition(…))`: 2k bumps for k cards |
| Graph key | `CatalogQueryRegistry.swift` `case .evidenceGraph` | `whenHidden: .markStale`, follows `.evidenceGraphs` and input handles, no `deletedWith` |
| Citation counts | same file `case .citationCounts` | Keyed by graph id, no `deletedWith` |
| Cap | `CatalogQueryRegistry.swift` `CatalogQueryDescriptor.isEntityPage` (`deletedWith == .handle`; its and `deletedWith`'s comments say only handles count); `WorkspaceSession.swift` `apply(location:)`, `trimHiddenEntities(keeping:)`, `evict(_:ids:)`, `shownOrder`, `maxHiddenEntities` | Counts and orders handle pages only; graph keys live for the window |
| Deleted entities | `CatalogMutation.swift` `CatalogDeletedEntity` | `handle`, `source`, `sourceType` |
| Places | `PlaceRegistry.swift` specs `.sourcePromote`, `.sourceCitationComposer`, `.sourceGraph` | Warm `.evidenceGraph`; no positions key |
| Go effects | `core/database/effects/registry.go` `"evidence_graphs"` | No `Deleted`; `deleteimpact.releaseGraph` already emits `rowchange.Deleted("evidence_graph", …)` for a graph delete and for each graph of a Source delete |
| Positions read | `api/ffi/handlers/subjects.go` `ListSubjectPositions`; `GenealogyStore.listSubjectPositions`; `FakeStore` `subjectPositionsBySubject` | A position write reports no effects (`subject_positions` is `None`) |
| Tests | `EvidenceGraphModelTests` (`moveSubjectPersistFailureRevertsAndToasts`, `failedOlderDragDoesNotRevertNewerMove`, `successfulOlderDragIsConfirmedWhenNewerFails`, `moveSubjectsPatchesEachCellAndPersistsInOrder`, `commitGroupDragSnapsEachCard`, the `updatingPosition` test near line 506, the text test near line 216); `WorkspaceSessionTests` `sourceDeleteEvictsItsHiddenPage`; `WorkspaceSessionDerivedTests` `theHiddenEntityCapDropsValuesAndTheirDependants`; `CatalogQueryRegistryTests` `ownIdNamesTheKeysOneRow`; Go `deleted_handles_test.go` `TestResolveReportsDeleted`, `evidence_graphs_test.go` `TestDeleteEvidenceGraph`, `source_write_effects_test.go` `TestDeleteSourceReturnsEffects`, `api/ffi/swift_vocabulary_test.go` "deleted entities" | Tests at `EvidenceGraphModelTests` lines 400, 494–504, 889 and 946–947 read the moved cell from `rows.positions` |

**Precedent.** The Source type delete: `source_types` `Deleted: onDelete(self())` in `core/database/effects/registry.go`, `CatalogDeletedEntity.sourceType`, `.typeSuggestions` `deletedWith: .sourceType`, and its row in `TestResolveReportsDeleted` and `sourceDeleteEvictsItsHiddenPage`. Copy all four parts. The derived-from-derived shape is `.evidenceGraphText` over `.evidenceGraphSnapshot`.

## 5. Decisions

| ID | Decision | Why | Rejected |
| --- | --- | --- | --- |
| D-1 | Positions are key `.evidenceGraphPositions(graphId)`, loaded by `listSubjectPositions`, with `.evidenceGraph`'s policies (§6 macOS) | Working rule (Batch 3): positions are a cached value apart from content | Patching cells in the rows — every derived value would rebuild |
| D-2 | `EvidenceGraphRows.positions` stays as the cells read with the content, a fallback a move never writes (its doc comment says so). The content decides which cards there are; a card takes its cell from the positions key when it holds one, else the cell read with the content (user, 2026-12-02) | The composer awaits only the rows key; without that cell a new Subject would be missing until the positions land | Dropping cells from the rows and having every composer wait await positions — composer work this spike does not take on (Out) |
| D-3 | `.evidenceGraphSnapshot` keeps its inputs and build: the content, read through `evidenceGraphContent(graphID:)` and returned by `evidenceGraphSnapshot(graphID:) async` (Promote and Unpromote read no cell). A new derived `.placedEvidenceGraphSnapshot(graphID:)` reads `.derived(.evidenceGraphSnapshot)` and the positions key; `cachedEvidenceGraphSnapshot` returns it for the canvas and the composer. `displayText` and `CitationComposerContext.vocabulary` build from the content (`evidenceGraphContent(graphID:)`), the value their input names | A move leaves the content, the card text and the composer vocabulary | A positions input on `.evidenceGraphSnapshot` — the vocabulary and text would rebuild per move |
| D-4 | A move writes the positions key through `session.patchCached`; its `change` returns `false` when the cell already holds that value, so the confirming patch bumps nothing | `patchCached` is rule 4's overlay and cancels an older in-flight read | `setQueryValue`, which always bumps |
| D-5 | `allowsCardMoves` is false until the positions key holds a value | `patchCached` has nothing to patch before that, and a later read could bring back the old cell | Seeding the cells from the snapshot — a second copy |
| D-6 | Go: `"evidence_graphs"` gains `Deleted: onDelete(self())` | As `sources` and `source_types`; a Source delete already emits each graph's delete change | — |
| D-7 | The one-id graph keys declare `deletedWith: .evidenceGraph` (§6 macOS) | Each is keyed by one graph id (`ownId`) | `.citationsByArtifact` — two ids, no `ownId`; Out |
| D-8 | One cap of 50 counts handle pages and graphs together: `CatalogDeletedEntity.isHiddenCapped` *(new)* is true for `.handle` and `.evidenceGraph`; the descriptor's `isEntityPage` becomes `countsTowardHiddenCap`, reading it; `shownOrder` holds both ids | Working rule (Batch 3): graph keys count as handle pages do | A second cap for graphs — two orders for one budget |
| D-9 | No proto, FFI, L10n or catalog change | The delete change and the positions read exist | — |

**Rules this plan bends.** Working rule (Batch 3) "A derived value's inputs are the keys whose change it shows" said positions are "read by the snapshot as its own input"; D-3 reads them in a placed snapshot beside the content and D-2 keeps the cells read with the rows → a move leaves the content, the text and the vocabulary → accepted (user, 2026-12-02) → the map's rule now reads "read by the placed snapshot beside the content" (changed with this plan).

## 6. Design

### Codebase fit

| New *(this PR adds)* | Kind | Closest existing | Why not reuse or extend it |
| --- | --- | --- | --- |
| `CatalogQueryKey.Kind.evidenceGraphPositions`, `CatalogQueryKey.evidenceGraphPositions(project:graphId:)` *(new)* | key | `.evidenceGraph` | The point of the PR is a second key; its descriptor copies `.evidenceGraph`'s policies |
| `DerivedValueID.placedEvidenceGraphSnapshot(graphID:)` *(new)* | derived id | `.evidenceGraphText` over `.evidenceGraphSnapshot` | Extends the same chain; not "placement", which `EvidenceGraphPlacement` (grid geometry) already names |
| `WorkspaceSession.evidenceGraphContent(graphID:)` *(new, internal)* | func | `cachedEvidenceGraphSnapshot` | The content build, now one of two accessors; `displayText` and the async accessor read it |
| `CatalogQueryKey.placedEvidenceGraphKeys(project:graphId:)` *(new)* | func | the key lists in the `PlaceRegistry` specs | One list of what a placed graph reads: `.evidenceGraph`, `.evidenceGraphPositions`, `.propertiesWorkspace`, `.connectRules`; `.sourceGraph` and `.sourceCitationComposer` spread it, so no place warms the rows without the positions |
| `EvidenceGraphSnapshotKeys.positions` *(new field)* | field | `EvidenceGraphSnapshotKeys` | Its `inputs` stay the content's |
| `EvidenceGraphSnapshot.placed(at cells: [String: CatalogGridCell]) -> EvidenceGraphSnapshot` *(new)* | func | `EvidenceGraphRows.updatingPosition` (deleted) | Placement is a function of the content and the cells, beside `build` |
| `CatalogDeletedEntity.evidenceGraph = "evidence_graph"`, `isHiddenCapped` *(new)*; `CatalogQueryDescriptor.countsTowardHiddenCap` (renames `isEntityPage`) | case, properties | `.sourceType`; `isEntityPage` | Raw value is Go's wire key. Declared between `handle` and `source`: `TestSwiftVocabularyMatchesGo` compares the cases in order with the sorted `DeletedEntities()` |

Value type of the positions key: `[String: CatalogGridCell]` keyed by Subject id (`CatalogGridCell` in `GenealogyStore.swift`).

**Builds on.** The descriptor registry (`add-workspace-place`), `derived` and `patchCached`, the `deleted` slot and `evict(_:ids:)`, and Go's `onDelete`.
**Deletes.** `EvidenceGraphRows.updatingPosition(subjectID:gridX:gridY:)` and the tests STEP-5 names. `CatalogQueryDescriptor.isEntityPage` (renamed). `EvidenceGraphModel.applyPositionPatch`'s write to the rows key. The `catalog-caches.md` clause "because `evidenceGraph` keys are never evicted".
**Next adds.** S18-11 gives the Properties page's "used by" counts their own key, so `.propertiesWorkspace` (a content input) stops moving on an Observation write. A canvas auto-layout would write the positions key alone.

### Reach

| New path or state | Destination | Checked |
| --- | --- | --- |
| A hidden graph key evicted by a delete or by the cap | `WorkspaceSession.evict(_:)` | Drops the handle and every derived entry reading it (`dropDerived`); the next visit warms afresh |
| A graph place shown after its keys were evicted | `EvidenceGraphView`, `PromoteView`, the composer | Each warms through `PlaceRegistry.queryKeys`; a first load shows as today |
| The placed snapshot before the positions load | `cachedEvidenceGraphSnapshot` | Falls back to the cells read with the content (D-2) |

### Scale

At the map's Scale (100 Subjects on a graph, 60 graphs on a census Source):

- A drop of k cards: k positions patches and k placed-snapshot builds of 100 cards (a dictionary lookup and a struct copy each); 0 content and 0 text builds. The k confirming patches bump nothing.
- Each write that names the graph re-reads its positions on the canvas and composer (not Promote): one indexed read of 100 rows beside the rows read.
- A census Source delete names 60 graphs: `evict(.evidenceGraph, ids:)` walks the warmed keys once.

### Edges

- **Assumptions.** The placed snapshot holds the content's cards and differs in cells alone, so a reader of cards that is keyed on the content stays right. T-4 asserts equal ids; `placed(at:)` adds and drops nothing.
- **Neighbors.** A created Subject: the rows reload brings its cell; until the positions reload, it takes that cell (T-4). A deleted Subject: the content drops it; a position left for it is ignored. A create before the positions load patches nothing, and the content's cell stands. A write that fails reverts the position; the content is untouched (AC-1.3).
- **Removed inputs.** A deleted graph: its hidden keys and derived values go (T-6); a visible one stays and reads gone on reload. A Source delete names each of its graphs (T-2, T-7). The graph's canvas camera (`WorkspaceSession.graphCameras`) stays until quit (Spike 20's [S20-11](../../spike-20/deployment-plan.md#s20-11--hidden-source-pages-count-toward-the-cache-cap)).
- **Real data.** None — no table-driven rule.
- **Untrusted size.** None — no input the app did not write.

### Schema

None — no catalog change.

### Go core

| Package | Change |
| --- | --- |
| `core/database/effects` | `registry.go` `"evidence_graphs"`: `Deleted: onDelete(self())`. `DeletedEntities()` now lists `evidence_graph` |

### FFI

None — the response already carries `WriteEffects.deleted` (D-9).

### macOS

| Building block | Component | Home | Notes |
| --- | --- | --- | --- |
| Positions key | `CatalogQueryKey.Kind.evidenceGraphPositions` and factory `.evidenceGraphPositions(project:graphId:)` = `.init(.evidenceGraphPositions, project, [graphId])`, as `.evidenceGraph`'s; descriptor arm in `CatalogQueryRegistry.swift` | — | `whenHidden: .markStale`, `deletedWith: .evidenceGraph`, `refreshes: [.applyHiddenPolicy(followsOwnId: .evidenceGraphs)]`; load: `Dictionary(rows.map { ($0.subjectID, CatalogGridCell(gridX: $0.gridX, gridY: $0.gridY)) }, uniquingKeysWith: { first, _ in first })` over `listSubjectPositions` |
| Graph keys | descriptor | `case .evidenceGraph`, `case .citationCounts` | Add `deletedWith: .evidenceGraph` (the positions key declares it too) |
| Places | `PlaceRegistry.swift` | `.sourceGraph`, `.sourceCitationComposer` | Replace their `.evidenceGraph`, `.propertiesWorkspace`, `.connectRules` with `placedEvidenceGraphKeys(…)` spread first; `.sourcePromote` unchanged |
| Placed snapshot | `WorkspaceSession+EvidenceGraphs.swift` | Today's `cachedEvidenceGraphSnapshot` build becomes `evidenceGraphContent(graphID:)`; `cachedEvidenceGraphSnapshot` returns `.placedEvidenceGraphSnapshot`, inputs `[.derived(.evidenceGraphSnapshot(graphID:)), .key(positions)]`. `evidenceGraphSnapshot(graphID:) async` is unchanged apart from returning `evidenceGraphContent` | `placed(at:)` sets the cell of every primary and every bridge the dictionary holds; any other card keeps the content's cell; it adds and drops nothing |
| Move | `EvidenceGraphModel.swift` | Private `positionsKey` *(new)* beside `graphKey`; `prepare()` queries and awaits `positionsKey` beside `graphKey`, typed as it does the others. `displayText` builds from `session.evidenceGraphContent(graphID:)`. `applyPositionPatch` → `patchCached(positionsKey, as: [String: CatalogGridCell].self)`: sets `cells[subjectID]` (inserting when absent) and returns `false` when it already held that cell; `allowsCardMoves` adds `session.queryHandle(positionsKey)?.hasValue == true` | Revert and toast unchanged |
| Cap | `WorkspaceSession.swift`, `CatalogQueryRegistry.swift` | `trimHiddenEntities` builds `hidden` from the union of `warmedKeys(deletedWith:)` over `CatalogDeletedEntity.allCases.filter(\.isHiddenCapped)`, then calls `evict(entity, ids:)` with the chosen ids for each capped entity (ids are UUIDs, so they never collide); `evict(_:ids:)` clears `shownOrder` when `entity.isHiddenCapped`. `countsTowardHiddenCap` = `deletedWith?.isHiddenCapped == true`; the doc comments on `deletedWith`, `countsTowardHiddenCap` and `shownOrder` say handle pages and graphs | — |

States: empty, error and loading are the rows key's, as today; a failed positions read leaves the content's cells.

### Strings

None — no copy changes.

## 7. Steps

**STEP-1 — A graph delete reports its id (Go)**
Files: `core/database/effects/registry.go`, `core/database/effects/deleted_handles_test.go`, `api/ffi/handlers/evidence_graphs_test.go`, `api/ffi/handlers/source_write_effects_test.go`.
Do: D-6; add T-1, T-2.
Check: `CGO_ENABLED=1 go test -tags fts5 ./core/database/effects/... ./api/ffi/...` passes, except `TestSwiftVocabularyMatchesGo` "deleted entities", which passes after STEP-2.

**STEP-2 — Graph keys leave with the graph and count toward the cap**
Files: `CatalogMutation.swift`, `CatalogQueryRegistry.swift`, `WorkspaceSession.swift`, `CatalogQueryRegistryTests.swift` (the `isEntityPage` lines 550–551 read `countsTowardHiddenCap`), `WorkspaceSessionTests.swift`, `WorkspaceSessionDerivedTests.swift`. Skill: `add-workspace-place`, `add-swift-test`.
Do: D-7, D-8 (the Cap row in §6 macOS); add T-6, T-7, T-8; extend T-9 for `.evidenceGraph` and `.citationCounts`.
Check: `go test -tags fts5 ./api/ffi/ -run TestSwiftVocabularyMatchesGo` passes; the new Swift tests pass.

**STEP-3 — The positions key**
Files: `CatalogQueryKey.swift`, `CatalogQueryRegistry.swift`, `PlaceRegistry.swift`, `PlaceRegistryTests.swift`. Skill: `add-workspace-place`.
Do: D-1, D-7 for the new key; `placedEvidenceGraphKeys`; the Places row in §6 macOS; update `PlaceRegistryTests` (line 71 asserts the graph place's ordered keys).
Check: T-9 covers the new key; `PlaceRegistryTests` passes; `xcodebuild test` builds.

**STEP-4 — The placed snapshot**
Files: `EvidenceGraphSnapshot.swift` (`placed(at:)`; the `EvidenceGraphRows.positions` doc comment: the cells read with the content, a fallback a move never writes), `WorkspaceSession+Derived.swift`, `WorkspaceSession+EvidenceGraphs.swift`, `EvidenceGraphModel.swift` (`displayText`), `macos/App/Features/CitationComposer/CitationComposerContext.swift` (`vocabulary`: `snapshot: session.evidenceGraphContent(graphID: graphID)`).
Do: D-2, D-3; add T-4.
Check: T-4 passes; `PromoteModelTests` and `WorkspaceSessionTests` snapshot tests stay green.

**STEP-5 — A move writes only the positions key**
Files: `EvidenceGraphModel.swift`, `EvidenceGraphModelTests.swift`.
Do: D-4, D-5 (the Move row in §6 macOS); delete `updatingPosition` and the tests that exist for it (`EvidenceGraphModelTests` `updatingPositionPatchesSnapshot`; `EvidenceGraphSnapshotTests` `updatingPositionChangesOnlyMatchingSubject` and `positionUpdateKeepsMemberships`), and only the line-521 assertion ("A position move keeps the titles") in `EvidenceGraphSnapshotTests`; every `EvidenceGraphModelTests` test that calls a move method (`commitDrag`, `commitGroupDrag`, `moveSubject`, `moveSubjects`) or an arrow key after setting the rows with `setQueryValue(graphKey, …)` also sets the positions key with `setQueryValue(positionsKey, …)`; the assertions at lines 400, 494–504, 889 and 946–947 read the cell from `displaySnapshot`; add T-3, T-5.
Check: every `EvidenceGraphModelTests` test passes.

**STEP-6 — Docs**
Files: `docs/macos-client-patterns.md` (cache contract item 2's `deletedWith` clause adds the graph keys; rule 5 names the placed snapshot and the positions key; "Per-entity keys while hidden" says graphs count toward the cap), `.agents/skills/add-workspace-place/SKILL.md` (line 65: `deletedWith` lists `.evidenceGraph`, and the cap counts graphs),  `docs/catalog-caches.md` ("Derived values" row and "Per-view query results" cap), `docs/deployment-plan/spike-18/completed.md`, `deployment-plan.md` (map row), this plan (status).
Do: per the Definition of done.
Check: `python3 scripts/check-plan-docs.py docs/deployment-plan/spike-18/prs/S18-10-card-positions.md` reports no errors; `scripts/check-guidance-names.py` passes.

Commits: one per behavior. The subject is one full imperative sentence that says what changed for the researcher, ending in a period, like the rest of `git log`. No WIP commits.

## 8. Tests

| ID | Layer | File · test | Case: input → expected | Covers |
| --- | --- | --- | --- | --- |
| T-1 | Go | `core/database/effects/deleted_handles_test.go` `TestResolveReportsDeleted` (rows added) | `evidence_graph` delete → `{evidence_graph, [g]}`; `evidence_graph` create → nil | AC-2.1, D-6 |
| T-2 | Go | `api/ffi/handlers/evidence_graphs_test.go` `TestDeleteEvidenceGraph` "an empty graph is deleted" (extended), and `TestDeleteSourceReportsItsGraphs` *(new)* in the same file on `newGraphFixture` with `createGraph` | `deletedIDs(effects, "evidence_graph")` (`write_effects_test.go`) holds the graph id; delete the fixture's Source with two graphs through `DeleteSource` → both graph ids, and `deletedIDs(…, "source")` holds the Source | AC-2.1, AC-2.2 |
| T-3 | Swift | `EvidenceGraphModelTests` `aDropRebuildsNoCardText` *(new)* | AC-1.1's sequence (rows and positions set with `setQueryValue`), then AC-1.2's group drop → the counts stated there. The placed snapshot is lazy: its count is 2 because the last `displaySnapshot` read rebuilds it once after the move; the skipped confirm adds none | AC-1.1, AC-1.2, D-4 |
| T-4 | Swift | `WorkspaceSessionTests` `placedSnapshotTakesTheKeysCellElseTheReadOne` *(new)* | AC-1.5's cells → those cells; placed ids == content ids; a Subject with a position but no content row is absent | AC-1.5, D-2, D-3 |
| T-5 | Swift | `EvidenceGraphModelTests` `aMoveWaitsForTheLiveCells` *(new)* | Model not `prepare()`d; rows set with `setQueryValue`, positions key never warmed; `commitDrag` → nil, 0 `setSubjectPosition` calls | AC-1.4, D-5 |
| T-6 | Swift | `WorkspaceSessionTests` `graphDeleteEvictsItsHiddenKeys` *(new)* | Warm rows, cells and `citationCounts` for `g1` and `g2`, read `g1`'s placement and text; AC-2.3, then AC-2.4 with `g1` shown | AC-2.3, AC-2.4, D-7 |
| T-7 | Swift | `WorkspaceSessionTests` `sourceDeleteEvictsItsHiddenPage` (extended) | `deleted` `source` [s1] and `evidence_graph` [g1] → the page and `g1`'s keys gone | AC-2.2, AC-2.3 |
| T-8 | Swift | `WorkspaceSessionDerivedTests` `theHiddenEntityCapCountsGraphs` *(new)* | AC-2.5 | AC-2.5, D-8 |
| T-9 | Swift | `CatalogQueryRegistryTests` `ownIdNamesTheKeysOneRow` (extended) | The three graph kinds: `deletedWith == .evidenceGraph`, `countsTowardHiddenCap` | D-7, D-8 |
| T-10 | Swift | `EvidenceGraphModelTests` `moveSubjectPersistFailureRevertsAndToasts`, `failedOlderDragDoesNotRevertNewerMove` (unchanged, kept green) | A failed write → the confirmed cell and the toast | AC-1.3 |

Must stay green: everything `scripts/check-pr.sh` runs. Most likely to break: `EvidenceGraphModelTests`, `PromoteModelTests`, `WorkspaceSessionTests`, `TestSwiftVocabularyMatchesGo`.

## 9. Definition of done

```
- [ ] Every AC in §2 is true: test name or manual check line for each
- [ ] Every T-# in §8 exists and passes
- [ ] scripts/check-pr.sh prints check-pr: PASS (gofmt, go vet, go test, Xcode tests with no Swift warning, catalog and plan-doc checks)
- [ ] No Out line was implemented; no code outside §4 / §6 was refactored
- [ ] Under macos/App/Features/CitationComposer, only `CitationComposerContext.vocabulary`'s build reads `session.evidenceGraphContent(graphID:)` in place of `graphSnapshot`
- [ ] Sweep: `updatingPosition`, `isEntityPage`, "Only `.handle` keys count" and "never evicted" `rg`'d across `.agents/`, `.cursor/rules/`, `docs/*.md` and `L10n.swift` with no hit left; `scripts/check-guidance-names.py` passes (check-pr runs it)
- [ ] Version bump: patch (VERSION, core/version.go, MARKETING_VERSION together)
- [ ] This plan: Status → Landed in #N (date); a Landed note lists every difference from the plan
- [ ] deployment-plan.md: map row status; completed.md: one short paragraph of what shipped
- [ ] Domain docs updated: macos-client-patterns.md rules 2 and 5 and the per-entity bullet; catalog-caches.md
- [ ] PR description: what shipped, AC evidence, deviations, manual check
```

## 10. Manual check

1. Open a Source with a graph of 20 or more cards. Drag one card, then a selection of three: each lands where dropped; relaunch and they are still there.
2. Drag a card, then open the Citation composer on the same graph and create a new Subject: it lands on a free cell, not under the moved card.
3. Drag a card, then open Promote on that graph: its Subjects are listed as before the drag.
4. Visit a second graph of the same Source, return to the Source page, delete that graph, then open the remaining graph and the Sources list: nothing shows the deleted graph.

## 11. Risks and stop conditions

| Risk | Mitigation |
| --- | --- |
| Text or vocabulary built from the placement disagrees with the content stamp | `placed(at:)` only changes cells; T-4 holds the card ids equal |
| A debug undeclared-read assertion when text reads the placement | The placement is a nested `derived` with its own read frame; T-3 runs in debug |
| The cap now evicts a graph the researcher returns to | It reloads on return as a Person page does; the cap order is least recently shown |

**Stop and report if:**

- A composer test fails because the composer reads `EvidenceGraphRows.positions`, the rows key's revision for placement, or cells from its vocabulary (D-2, D-3 assume it does not).
- `derived` asserts an undeclared read for `.evidenceGraphText` or `.citationComposerVocabulary` after STEP-4.
- `TestSwiftVocabularyMatchesGo` wants a Swift raw value other than `evidence_graph`.
- A Source delete's effects lack a graph id at T-2 (the release path no longer emits the graph's change).

## 12. Open questions

None.

## 13. PR

**Title:** S18-10 — Card positions are their own cached value
**Body:** objective in one sentence; what shipped against US-1 and US-2; AC evidence; deviations from the plan; manual check; `Plan: docs/deployment-plan/spike-18/prs/S18-10-card-positions.md`.
