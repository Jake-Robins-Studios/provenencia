# S20-11 — Hidden Source pages count toward the cache cap

**Status:** Landed in #1259 (2026-12-11)
**Spike / slice:** Spike 20 · Slice 5 — Titles, dates and typed work
**Map row:** [`../deployment-plan.md`](../deployment-plan.md#pr-map)
**Brief:** — (no chrome change: every page draws as today; only what the session keeps while a page is hidden changes)
**Board:** —
**Depends on:** —
**Blocks:** —
**Branch:** `s20-11-source-pages-cache-cap`
**Version bump:** patch — a cache fix with no new screen or RPC ([`docs/versioning.md`](../../../versioning.md))
**Skills to load:** [`add-workspace-place`](../../../../.agents/skills/add-workspace-place/SKILL.md) (descriptor `deletedWith`, the hidden-entity cap; this PR updates it), [`add-swift-test`](../../../../.agents/skills/add-swift-test/SKILL.md)
**Rules that bind:** `.cursor/rules/macos-client.mdc`, `.cursor/rules/swift-tests.mdc`
**Context:** audit [M11, L15 and L17](../app-audit.md); working rule "(Batch 5) Every key that is deleted with an entity counts toward the hidden cap"; the map's [S20-11 scope entry](../deployment-plan.md#s20-11--hidden-source-pages-count-toward-the-cache-cap); [`catalog-caches.md`](../../../catalog-caches.md) (Per-view query results, Derived values); [`macos-client-patterns.md`](../../../macos-client-patterns.md) ("Per-entity keys while hidden")
**Planned:** 2026-12-11 against `main` @ `7328568`
**Review:** [`S20-11-source-pages-cache-cap.review.md`](S20-11-source-pages-cache-cap.review.md) — Fits with changes / Ready with changes, 2 rounds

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

The session keeps at most 50 hidden entities' pages, but counts only Persons, Events, Places, Organizations and Evidence graphs, so a visited Source page (up to 500 Artifacts) or Source type page is never dropped. After this PR every key that is deleted with an entity counts toward the cap, read from the registry. A deleted Evidence graph's cached Citation lists, its pan and zoom and its Citations control's memory go with it. Two leftovers go too: the memo kept for each origin Source by the Move dialog (and for each Source type by its page's preview), and `invalidateAll(matching:)`, which nothing calls.

**Why now.** Audit M11 (bar 13), with L17's Move memo and L15's dead code in the same files.

**What stays.** The cap of 50, least recently shown first, every key of an entity at once; a key on screen is never evicted; every page looks and reloads as today.

## 2. User stories

**US-1.** As a researcher who visits many Sources in one session, the app keeps only the 50 most recently shown hidden pages, so memory and the work of each write stay bounded.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-1.1 | Source pages s0 … s50 shown in turn, then s51 | s0's `.sourceWorkspace` key is gone; s1 … s51 are held |
| AC-1.2 | A Source page is on screen when the cap trims | Its keys stay |
| AC-1.3 | A Source type page t1 shown, then 51 Source pages | t1's key is gone |
| AC-1.4 | Back to an evicted Source page | The page loads as on a first visit and shows the Source |

**US-2.** As a researcher who deletes an Evidence graph, nothing of it stays in the session.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-2.1 | Citation lists cached for g1/a1, g1/a2 and g2/a1; g1 deleted | g1's two lists are gone; g2/a1 stays |
| AC-2.2 | A camera and Citations memory set for g1 and g2; g1 deleted | `graphCamera(for: "g1")` is nil and `graphCitations(for: "g1")` is empty; g2's are unchanged |
| AC-2.3 | Graph g0's Citation list cached, g0 never shown, then 51 Source pages | g0's Citation list is evicted with g0 |

**US-3.** As a contributor, a filter of the Sources list keeps one memo whatever Source or type it was read for.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-3.1 | The Move dialog's options read for origin s1, then for origin s2, on one session | One `.sourceMoveTargets` entry; the second read lists s1 and not s2 |
| AC-3.2 | A Source type page's preview read for t1, then for t2, on one session | One `.sourcesOfType` entry; the second read lists t2's Sources only |

## 3. Scope

| In | Covered by |
| --- | --- |
| Every key with a `deletedWith` counts toward the cap; `isHiddenCapped` goes | STEP-1, STEP-2, AC-1.1 – AC-1.3 |
| `.citationsByArtifact` declares `.evidenceGraph` and its graph id once, which its refreshes read too | STEP-1, STEP-2, AC-2.1, AC-2.3 |
| A deleted graph's camera and Citations memory are dropped | STEP-3, AC-2.2 |
| One Move dialog memo and one Source type preview memo | STEP-4, AC-3.1, AC-3.2 |
| `invalidateAll(matching:)` goes; `resetForInvalidation()` says why it stays | STEP-5 |
| The caches document, the patterns document, `add-workspace-place`, the version | STEP-6 |

| Out | Home |
| --- | --- |
| A cap by memory size instead of entity count | not planned |
| The client mutations sent beside a write's effects | S20-26 (landed), S20-27 |
| The composer's place folding into the graph's (`PlaceRegistry`) | S19-28 |
| A hidden Citation list of a deleted Artifact leaving before its graph does | not planned: the list goes stale on the write's `citations` read and leaves with its graph |

## 4. Current state

| Area | Where | Today |
| --- | --- | --- |
| Cap predicate | `macos/App/Features/Workspace/Session/CatalogQueryRegistry.swift` `CatalogQueryDescriptor.countsTowardHiddenCap` (:34) | `deletedWith?.isHiddenCapped == true`: a hand list |
| Hand list | `macos/App/Features/Workspace/Session/CatalogMutation.swift` `CatalogDeletedEntity.isHiddenCapped` (:153) | True for `.handle` and `.evidenceGraph` only, so `.sourceWorkspace` (`.source`) and `.typeSuggestions` (`.sourceType`) never count |
| Two-id key | `CatalogQueryRegistry.swift` `case .citationsByArtifact:` (:505) | Declares no `deletedWith`; its ids are `[graphId, artifactId]` (`CatalogQueryKey.citationGraphId`), so `ownId` is nil and nothing evicts it; its two `.applyHiddenPolicy(follows:ids:)` refreshes pick `citationGraphId` by hand |
| Own-id refresh | `macos/App/Features/Workspace/Session/CatalogQueryRefresh.swift` `applyHiddenPolicy(followsOwnId:)` (:171) | Reads `key.ownId`, nil for a two-id key |
| Cap and delete | `macos/App/Features/Workspace/Session/WorkspaceSession.swift` `apply(location:)` (:346), `trimHiddenEntities(keeping:)` (:377), `evictDeleted(by:)` (:452), `warmedKeys(deletedWith:)` (:702), `evict(_:ids:)` (:712) | Read the entity's id as `key.ownId`; trim filters `isHiddenCapped` and scans the handles once per capped entity |
| View memory | `WorkspaceSession.swift` `graphViews` (:43), `graphCitationMemory` (:48) | Keyed by graph id; nothing removes an entry |
| Sources-list filters | `macos/App/Features/Workspace/Session/WorkspaceSession+Derived.swift` `DerivedValueID.sourceMoveTargets(originID:)` (:23) and `sourcesOfType(typeID:)` (:21); `macos/App/Features/Sources/SourceMoveModel.swift` `targetOptions` (:75); `macos/App/Features/SourceTypes/SourceTypeFormatsModel.swift` `previewSources` (:332) | One derived entry for each origin Source or type, never dropped (they read no key, so `dropDerived(reading:)` never reaches them) |
| Dead code | `WorkspaceSession.swift` `invalidateAll(matching:)` (:761), tested only by `WorkspaceSessionTests` `invalidateAllMatching` (:731); `macos/App/Features/Workspace/Session/QueryHandle.swift` `resetForInvalidation()` (:205) | No app caller; the second has three test callers |
| Tests | `macos/ProvenenciaTests/WorkspaceSessionTests.swift` `hiddenConclusionPagesAreCappedAtFifty` (:1846), `graphDeleteEvictsItsHiddenKeys` (:198) | The cap's and the delete's tests |
| Tests | `macos/ProvenenciaTests/CatalogQueryRegistryTests.swift` `ownIdNamesTheKeysOneRow` (:558–559) | Expect `.sourceWorkspace` and `.typeSuggestions` not to count |
| Tests | `macos/ProvenenciaTests/SourceMoveModelTests.swift` `targetsAlikeInTitleSpeakDifferently` (:265) | Reads `targetOptions` for one origin |

**Precedent.** [#1106](https://github.com/Jake-Robins-Studios/provenencia/pull/1106) (S18-10) added Evidence graphs to the cap. Copy the shape of `hiddenConclusionPagesAreCappedAtFifty` for T-1 and of `graphDeleteEvictsItsHiddenKeys` for T-2.

## 5. Decisions

| ID | Decision | Why | Rejected |
| --- | --- | --- | --- |
| D-1 | `countsTowardHiddenCap` is `deletedWith != nil`; `isHiddenCapped` is deleted | Working rule "(Batch 5) Every key that is deleted with an entity counts toward the hidden cap" | — |
| D-2 | The descriptor declares which id is the entity's in `entityId` (Codebase fit): `make` takes it as an optional closure, defaults it to `ownId`, and preconditions that a closure comes only with a `deletedWith`, as it pairs `invalidateOn` with `invalidation`. `.citationsByArtifact` passes `{ $0.citationGraphId }` | The rule's "declares in the registry" | A struct replacing `deletedWith`: the kinds with no entity still need `ownId` for `followsOwnId` (`propertyTerms`) |
| D-3 | Every reader of a key's entity id reads `entityId`: `apply(location:)`, the cap, the delete, and `applyHiddenPolicy(followsOwnId:)`, so `.citationsByArtifact`'s two refreshes become `.applyHiddenPolicy(followsOwnId: .reads(.citations))` and `(.citationBoards)`. `CatalogQueryPatch.ownKey` (:102) and the other `ownId` readers stay | The rule's "no caller picks the id by hand"; a patch names one-id kinds only | — |
| D-4 | `warmedEntityKeys()` scans the handles once. The delete calls `evict(_:ids:)` (one entity); the cap calls `evictHiddenEntities(_:)` (every entity); both remove the ids from `shownOrder` | The cap now spans every entity; the old trim scanned the handles once per capped entity | A scan per `CatalogDeletedEntity` case |
| D-5 | `evictDeleted(by:)` drops `graphViews` and `graphCitationMemory` for each deleted `.evidenceGraph` id, on screen or not; the cap does not drop them | A deleted graph is gone; an evicted one keeps its view for the researcher's return, a few bytes each | — |
| D-6 | `.sourceMoveTargets` and `.sourcesOfType` lose their payloads; their callers pass the origin id and the type id as `extra` | The memo's `extra` slot rebuilds when the id changes and keeps one entry, as `EvidenceGraphModel` passes `extra: session.nameFormat` | Filtering at read time (a pass over thousands of rows on every keystroke, which the memo avoids) |
| D-7 | `invalidateAll(matching:)` goes with its own test, `invalidateAllMatching`. `resetForInvalidation()` stays, its comment saying it is the tests' way to clear an on-screen key's value: both composer tests' fixture (`makeModel`) shows the graph, and the session has no path that clears a visible key's value (`release(_:)` and the evictions skip visible keys) | The map's "or stays if the plan finds none" | `session.release(model.graphKey)` (a no-op on a visible key); moving the composer off screen in two tests (changes the fixture they describe) |

**Rules this plan bends.** None.

## 6. Design

### Codebase fit

| New *(this PR adds)* | Kind | Closest existing | Why not reuse or extend it |
| --- | --- | --- | --- |
| `CatalogQueryDescriptor.entityId: @Sendable (CatalogQueryKey) -> String?` *(new)*, and the `make(…entityId:)` parameter, `(@Sendable (CatalogQueryKey) -> String?)? = nil` | descriptor field | `deletedWith`, `CatalogQueryKey.ownId` | Extends the descriptor beside `deletedWith`; `ownId` is nil for a two-id key |
| `WorkspaceSession.evictHiddenEntities(_ ids: Set<String>)` *(new, private)* | func | `evict(_:ids:)` | The cap's every-entity case, named apart from the delete's |
| `WorkspaceSession.warmedEntityKeys() -> [(key: CatalogQueryKey, entity: CatalogDeletedEntity, id: String)]` *(new, private)* | func | `warmedKeys(deletedWith:)` | Replaces it (Deletes) |
| `WorkspaceSession.dropGraphViewMemory(_ ids: Set<String>)` *(new, private)* | func | `setGraphCamera(_:for:)`, `setGraphCitations(_:for:)` | Nothing removes an entry today |
| `DerivedValueID.sourceMoveTargets`, `.sourcesOfType` *(changed: no payload)* | enum cases | the same cases with a payload | Same cases, one entry each |

**Builds on.** The query registry (`CatalogQueryKey.Kind.descriptor`), the hidden-entity cap (`trimHiddenEntities`), the derived memo's `extra` (D-6).
**Deletes.** `CatalogDeletedEntity.isHiddenCapped`; `warmedKeys(deletedWith:)`; `invalidateAll(matching:)`; the payloads of `sourceMoveTargets(originID:)` and `sourcesOfType(typeID:)`; the two hand-picked graph-id closures in `.citationsByArtifact`'s refreshes.
**Next adds.** A new per-entity kind declares `deletedWith` (and `entityId` when it has two ids) and is evicted and capped with no other change.

### Reach

| New path or state | Destination | Checked: resets on the new id · handles a missing referent · shows the state |
| --- | --- | --- |
| A hidden Source page or Source type page is evicted | `SourcePageContext` and `SourceTypePageModel` query on arrival (`apply(location:)` warms the key) | Fresh handle per arrival; reads as a first visit (AC-1.4) |
| A place's own holders of these keys | `SourcePageContext`, `EvidenceGraphCitationsModel.workspaceKey`, `CitationComposerModel.workspaceKey`, `CitationComposerContext` (:88), `SourceTypePageModel` | Each sits in a place that warms the key, so the key is on screen while it holds it; previews (`SourcePageNoticePreviews`) are exempt |
| A graph's Citation list is evicted | `EvidenceGraphCitationsModel.listedCitationsHandle`, `WorkspaceSession.cachedCitation` | Both read through `query` or `queryHandle` on use; a nil handle is a cache miss today |
| Copy Source warms the original's `.sourceWorkspace` while the Sources list shows | `SourceCopyModel.init` holds the handle | No navigation runs while its modal sheet is open, so no trim runs; after it closes the key counts as least recently shown, as an unshown graph's does today |

### Scale

At the map's Scale (3,000 Sources visited, Sources of up to 500 Artifacts): 50 hidden entities' pages stay instead of 3,000. A return to an evicted Source page costs one `getSourceWorkspace` read and shows the loading state instead of the cached frame with "Refreshing". A throwaway handler test at 500 Artifacts with no files (Linux, 2026-12-11) measured a 68 KB reply, median about 8 ms. A graph's Citation lists, at most one per Artifact opened in it (500), count as that one graph. The trim and the delete scan the handles once each per navigation or write (D-4), where the trim scanned them once per capped entity. `followsOwnId` builds the key's descriptor once more for each own-id refresh it checks, the same cost as the loop's own `key.kind.descriptor` read.

### Edges

- **Assumptions.** `shownOrder` and the trim's `hidden` set hold bare ids across entities: the catalog's ids are UUIDs, unique across tables, so a Source and a handle never share one. An entity on screen is any id a place key reads through `entityId`: a graph place puts both the graph and its Source on screen (`PlaceRegistry` `.sourceGraph`, `.sourceCitationComposer`), and Promote only the graph.
- **Neighbors.** A Source page on screen is never evicted (AC-1.2); a key never shown counts as least recently shown (AC-2.3), as for handles today. A Source delete reports each of its graphs in `deleted`, so their lists and memory go too; a graph that moves to another Source keeps its id and its memory. A deleted Artifact's hidden Citation list in a live graph stays, stale through the write's `citations` read, until its graph leaves (Out).
- **Removed inputs.** An evicted key drops the derived values that read it (`dropDerived(reading:)`), as today for handles and graphs.
- **Real data.** None — no table or seed drives the rule.
- **Untrusted size.** None — the keys are the app's own.

### Schema

None — no catalog change.

### Go core

None — Swift only.

### FFI

None —

### macOS

Doc comments that name only handles and graphs, or only `ownId`, say every entity and `entityId`: `deletedWith`, `countsTowardHiddenCap`, `shownOrder`, `maxHiddenEntities`, `trimHiddenEntities(keeping:)`, `applyHiddenPolicy(followsOwnId:)`, `resetForInvalidation()` (D-7), and `graphViews`' "quit drops it" (a graph delete too).

States: unchanged. Accessibility: unchanged.

### Strings

None — no copy changes.

## 7. Steps

**STEP-1 — Every deleted-with key counts, and a two-id key names its entity once**
Files: `CatalogQueryRegistry.swift`, `CatalogQueryRefresh.swift`, `CatalogMutation.swift`, `CatalogQueryRegistryTests.swift`. Skill: `add-workspace-place`.
Do: D-1, D-2, D-3 (registry and refresh side); the descriptor and refresh comments (§6 macOS); T-3.
Check: `scripts/test.sh swift -only-testing:ProvenenciaTests/CatalogQueryRegistryTests` passes; `rg -n "citationGraphId" macos/App/Features/Workspace/Session/CatalogQueryRegistry.swift` finds only the `entityId` closure and the loader.

**STEP-2 — The cap and the delete read every entity in one pass**
Files: `WorkspaceSession.swift`, `WorkspaceSessionTests.swift`.
Do: D-3 (session side), D-4; the session comments (§6 macOS); T-1.
Check: `scripts/test.sh swift -only-testing:ProvenenciaTests/WorkspaceSessionTests` passes, `hiddenConclusionPagesAreCappedAtFifty` and `graphDeleteEvictsItsHiddenKeys` included.

**STEP-3 — A deleted graph's view memory goes**
Files: `WorkspaceSession.swift`, `WorkspaceSessionTests.swift`.
Do: D-5; T-2.
Check: as STEP-2; `scripts/test.sh swift -only-testing:ProvenenciaTests/EvidenceGraphCitationsTests` passes.

**STEP-4 — One memo for each Sources-list filter**
Files: `WorkspaceSession+Derived.swift`, `SourceMoveModel.swift`, `SourceTypeFormatsModel.swift`, `SourceMoveModelTests.swift`, `WorkspaceSessionTests.swift`.
Do: D-6; T-4, T-5.
Check: `scripts/test.sh swift -only-testing:ProvenenciaTests/SourceMoveModelTests` and `-only-testing:ProvenenciaTests/WorkspaceSessionTests` pass.

**STEP-5 — Dead code goes**
Files: `WorkspaceSession.swift`, `QueryHandle.swift`, `WorkspaceSessionTests.swift`.
Do: D-7.
Check: `rg -n "invalidateAll" macos` finds nothing; `scripts/test.sh swift -only-testing:ProvenenciaTests/WorkspaceSessionTests` passes.

**STEP-6 — Docs and version**
Files and wording:
- `docs/catalog-caches.md`, "Per-view query results" row, Cap cell → "50 hidden entities: handles, Evidence graphs, Sources and Source types together, each key counted with the entity it is deleted with (`deletedWith`, `entityId`; `WorkspaceSession.maxHiddenEntities`)".
- Same file, "Derived values" row, Updated-by cell: append "; a filter of the Sources list for one Source or type (`sourceMoveTargets`, `sourcesOfType`) is one entry, its id in `extra`".
- Same file, "Graph view memory" row: Lifetime cell → "the session; a graph delete drops its entry (`evictDeleted(by:)`), the cap does not; quit drops it (the collapsed flag is not in it: it is `UserDefaults`, app-wide)".
- `docs/macos-client-patterns.md` rule 2: after "`.typeSuggestions` declares `.sourceType`" add "; `.citationsByArtifact` declares `.evidenceGraph` through its graph id (`entityId`), which its refreshes read too". "Per-entity keys while hidden": replace "At most `WorkspaceSession.maxHiddenEntities` (50) hidden entities, handles and Evidence graphs together, keep keys" with "At most `WorkspaceSession.maxHiddenEntities` (50) hidden entities keep keys: every entity a key is deleted with (handles, Evidence graphs, Sources, Source types) counts, a key with two ids through `entityId`", and after "evicts the graph's hidden keys (`deletedWith: .evidenceGraph`)" add "and drops its camera and Citations memory".
- `.agents/skills/add-workspace-place/SKILL.md` Mark stale row: replace "At most `maxHiddenEntities` hidden entities (handles and Evidence graphs) keep keys." with "At most `maxHiddenEntities` hidden entities keep keys: every kind that declares `deletedWith` counts, and a key with two ids declares which is the entity's (`entityId`), which `followsOwnId` reads too."
- `.agents/skills/add-workspace-place/SKILL.md` Refresh row: replace "`applyHiddenPolicy(followsOwnId:)` reads `CatalogQueryKey.ownId`" with "`applyHiddenPolicy(followsOwnId:)` reads the descriptor's `entityId` (`ownId` unless a two-id kind declares it)".
- `docs/ideas/performance-possibilities.md`: "with `.sourcesOfType(typeID:)` as its input" → "with `.sourcesOfType` (the type id in `extra`) as its input".
- Version 0.82.1 → 0.82.2 in `VERSION`, `core/version.go` and the four `MARKETING_VERSION` lines of `macos/Provenencia.xcodeproj/project.pbxproj`, in its own commit.
- `docs/deployment-plan/spike-20/completed.md`, `docs/deployment-plan/spike-20/deployment-plan.md` (map row), this plan (status): per the Definition of done.
Check: `scripts/lint.sh` prints `lint: PASS`.

Commits: one per behavior. The subject is one full imperative sentence that says what changed for the researcher, ending in a period, like the rest of `git log` ("Restore list scroll after the sort is applied."). No WIP commits.

## 8. Tests

| ID | Layer | File · test | Case: input → expected | Covers |
| --- | --- | --- | --- | --- |
| T-1 | Swift | `WorkspaceSessionTests` `hiddenSourcePagesCountTowardTheCap` *(new)* | FakeStore: `sourcesByProject[projectDir]` holds `CatalogSource` rows s0 … s51 of type t1 (as `seedStore`), `suggestionsByType["t1"] = []`; `setQueryValue` g0's `.evidenceGraph` and `.citationsByArtifact(g0, a1)` keys (never shown). Each show is `apply(location:)` then `settleWrites()`, held is a handle present, as in `hiddenConclusionPagesAreCappedAtFifty`. Show the Source type page t1 (`WorkspaceLocation(section: .sourceTypes, typeId: "t1")`), then Source pages s0 … s48 (`WorkspaceLocation(section: .sources, sourceId:)`) → t1, g0 (both keys) and s0 held (50 hidden). Show s49 → both g0 keys gone (never shown leaves first), t1 held. Show s50 → t1's `.typeSuggestions` gone, s0 held. Show s51 → s0's `.sourceWorkspace` gone; s1 … s51 held | AC-1.1, AC-1.2, AC-1.3, AC-2.3 |
| T-2 | Swift | `WorkspaceSessionTests` `deletedGraphDropsItsCitationListsAndViewMemory` *(new)* | `setQueryValue` lists g1/a1, g1/a2, g2/a1 (`[CatalogListedCitation]()`); `setGraphCamera` as `graphCameraIsPerGraph` builds one and `setGraphCitations(EvidenceGraphCitationMemory().showing(artifactID: "a1"), for:)` for g1 and g2; `apply(CatalogWriteEffects(deleted: [CatalogWriteEffectsDeleted(entity: .evidenceGraph, ids: ["g1"])]))` → g1's lists gone, g2/a1 held; `graphCamera(for: "g1") == nil`, `graphCitations(for: "g1") == EvidenceGraphCitationMemory()`; g2's unchanged | AC-2.1, AC-2.2 |
| T-3 | Swift | `CatalogQueryRegistryTests` `ownIdNamesTheKeysOneRow` *(changed)* | `.sourceWorkspace` and `.typeSuggestions` count; `.citationsByArtifact` has `deletedWith == .evidenceGraph` and `entityId(key) == "g1"` for `(g1, a1)`; `.propertyTerms` has no `deletedWith` and `entityId(key) == "p1"` | D-1, D-2 |
| T-4 | Swift | `SourceMoveModelTests` `oneTargetMemoForEveryOrigin` *(new)* | `makeModel` gains `origin: CatalogSource = source("s1", "Census")`; the default store holds s1 … s3. `openedModel` (origin s1), then `makeModel(store:origin: source("s2", "Deed"), session:)` on the same session; each reads `targetOptions` → `session.derivedEntries` holds one `.sourceMoveTargets`; the second's option values hold s1 and not s2 | AC-3.1 |
| T-5 | Swift | `WorkspaceSessionTests` `sourcesOfTypeKeepsOneEntry` *(new)* | Sources list set with `setQueryValue` (s1 of t1, s2 of t2); `derived(.sourcesOfType, …, extra: "t1")` as `previewSources` builds, then for t2 → one `.sourcesOfType` entry; the second read is [s2] | AC-3.2 |

AC-1.4 is manual check 1. Must stay green: everything `scripts/gate.sh` runs; most likely to break: `WorkspaceSessionTests`, `CitationComposerModelTests`, `EvidenceGraphCitationsTests`, `PlaceRegistryTests`.

## 9. Definition of done

```
- [ ] Every AC in §2 is true: test name or manual check line for each
- [ ] Every T-# in §8 exists and passes
- [ ] scripts/lint.sh prints lint: PASS before the implementer reports; the orchestrator's gate.sh --no-perf run, beside review, prints gate: PASS (no perf) (gofmt, go vet, go test, go-verify, Xcode tests with no Swift warning, catalog and plan-doc checks); the orchestrator's one full run on the head merged with main prints gate: PASS (go-perf runs when the branch changes `api/`, `core/` (`core/version.go` aside), `go.mod`, `go.sum`, or the scripts the perf run goes through (`scripts/perf.sh`, `scripts/perf-report.py`, `scripts/test.sh`, `scripts/lib/checks.sh`))
- [ ] No Out line was implemented; no code outside §4 / §6 was refactored
- [ ] New user-facing copy is in L10n + Localizable.xcstrings; no stale strings left
- [ ] Sweep: each renamed or deleted name `rg`'d by its old, qualified name across `.agents/`, `.cursor/rules/`, `docs/*.md` and `L10n.swift` with no hit left (`isHiddenCapped`, `warmedKeys(deletedWith:)`, `invalidateAll(matching:)`, `sourceMoveTargets(originID:)`, `sourcesOfType(typeID:)` (also across `docs/ideas/`), "handles and Evidence graphs together"); `scripts/check-guidance-names.py` passes (lint.sh runs it)
- [ ] Every row of **Rules this plan bends** has the user's answer, and its rule is updated
- [ ] UI matches the brief inventory; no new kit primitive unless the brief marks it New
- [ ] Version bump as the header says (VERSION, core/version.go, MARKETING_VERSION together) — or none
- [ ] This plan: Status → Landed in #N (date); a Landed note lists every difference from the plan
- [ ] deployment-plan.md: map row status; completed.md: one short paragraph of what shipped
- [ ] Brief moved to spike-N/design/archive/ and spike-N/design/README.md updated (if gated)
- [ ] Domain doc updated if a rule in docs/*.md changed: catalog-caches.md, macos-client-patterns.md (STEP-6)
- [ ] PR description: what shipped, AC evidence, deviations, manual check
```

## 10. Manual check

1. Open the dogfood project. Open a Source page, then 51 other Source pages or Persons (the cap counts both). Go Back to the first Source with the history menu: the page shows its loading state, then the Source as on a first visit (AC-1.4).
2. Open a Source's Evidence graph, pan and zoom, pick an Artifact in the Citations control. Delete that graph from the Source page: the page stays, and the Source's other graphs open with their own view as before.
3. Open the Move dialog on one Source's Artifact, close it, open it on another Source's: each lists every Source but its own.

## 11. Risks and stop conditions

| Risk | Mitigation |
| --- | --- |
| A graph view redraws with empty Citations memory between the delete and the leave | `apply(_:_:leavingPage:)` applies and leaves in one call; manual check 2 |

**Stop and report if:**

- An `rg` of the `.sourceWorkspace(`, `.typeSuggestions(` and `.citationsByArtifact(` factories in `macos/App` finds a holder outside `PlaceRegistry.swift`, `CatalogQueryRegistry.swift`, `CatalogQueryKey.swift` and Reach.
- A test that reads `citations` or `citation_boards` refreshes of `.citationsByArtifact` changes its expectation after D-3.
- `hiddenConclusionPagesAreCappedAtFifty` or `graphDeleteEvictsItsHiddenKeys` needs an expectation changed.

## 12. Open questions

None.

## 13. PR

**Title:** S20-11 — Hidden Source pages count toward the cache cap
**Body:** objective; what shipped against each US; AC evidence; deviations; manual check; `Plan: docs/deployment-plan/spike-20/prs/S20-11-source-pages-cache-cap.md`.

## Landed

- Version bumped 0.82.2 to 0.82.3, not 0.82.1 to 0.82.2: main was already at 0.82.2 when the branch was cut.
- The code landed as one commit, not one per behavior.
- `SourceMoveModelTests.makeModel`'s `origin` is optional and defaults to nil.
- One function, `evictHiddenEntities(_ ids:of:)`, serves both the delete (one entity) and the cap (no entity, every entity), superseding D-4's two names `evict(_:ids:)` and `evictHiddenEntities(_:)`.
