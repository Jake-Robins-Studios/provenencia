# S20-11 — Hidden Source pages count toward the cache cap

**Status:** Draft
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

The session keeps at most 50 hidden entities' pages, but it counts only Persons, Events, Places, Organizations and Evidence graphs. A visited Source page (up to 500 Artifacts) and a Source type page are never dropped, so a session that walks 3,000 Sources keeps every page and applies every write to each. After this PR every key that is deleted with an entity counts toward the cap, read from the registry. A deleted Evidence graph's cached Citation lists, its pan and zoom and its Citations control's memory go with it. Two leftovers go too: the Move dialog's memo for each origin Source, and two functions only tests reach.

**Why now.** Audit M11 (bar 13), with L17's Move memo and L15's dead code in the same files.

**What stays.** The cap of 50, least recently shown first, every key of an entity at once; a key on screen is never evicted; every page looks and reloads as today.

## 2. User stories

**US-1.** As a researcher who visits many Sources in one session, the app keeps only the 50 most recently shown hidden pages, so memory and the work of each write stay bounded.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-1.1 | Source pages s0 … s50 shown in turn, then s51 | s0's `.sourceWorkspace` key is gone; s1 … s51 are held |
| AC-1.2 | A Source page is on screen when the cap trims | Its keys stay, whichever entity is least recently shown |
| AC-1.3 | A Source type page t1 shown, then 51 Source pages | t1's `.typeSuggestions` key is gone |
| AC-1.4 | Back to an evicted Source page | The page loads as on a first visit and shows the Source |

**US-2.** As a researcher who deletes an Evidence graph, nothing of it stays in the session.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-2.1 | Citation lists cached for g1/a1, g1/a2 and g2/a1; g1 deleted | g1's two lists are gone; g2/a1 stays |
| AC-2.2 | A camera and Citations memory set for g1 and g2; g1 deleted | `graphCamera(for: "g1")` is nil and `graphCitations(for: "g1")` is empty; g2's are unchanged |
| AC-2.3 | Graph g0's Citation list cached, g0 never shown, then 51 Source pages | g0's Citation list is evicted with g0 |

**US-3.** As a contributor, the Move dialog keeps one memo whatever Sources it was opened from.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-3.1 | The Move dialog's options read for origin s1, then for origin s2, on one session | One `.sourceMoveTargets` entry; the second read lists s1 and not s2 |

## 3. Scope

| In | Covered by |
| --- | --- |
| Every key with a `deletedWith` counts toward the cap; `isHiddenCapped` goes | STEP-1, STEP-2, AC-1.1 – AC-1.3 |
| `.citationsByArtifact` declares `.evidenceGraph` and its graph id | STEP-1, STEP-2, AC-2.1, AC-2.3 |
| A deleted graph's camera and Citations memory are dropped | STEP-3, AC-2.2 |
| One Move dialog memo | STEP-4, AC-3.1 |
| `invalidateAll(matching:)` and `resetForInvalidation()` go | STEP-5 |
| The caches document, the patterns document and `add-workspace-place` | STEP-6 |

| Out | Home |
| --- | --- |
| A cap by memory size instead of entity count | not planned |
| The client mutations sent beside a write's effects | S20-26 (landed), S20-27 |
| Dropping a graph's camera when the cap evicts it (D-5) | not planned |
| The composer's place folding into the graph's (`PlaceRegistry`) | S19-28 |

## 4. Current state

| Area | Where | Today |
| --- | --- | --- |
| Cap predicate | `macos/App/Features/Workspace/Session/CatalogQueryRegistry.swift` `CatalogQueryDescriptor.countsTowardHiddenCap` (:34) | `deletedWith?.isHiddenCapped == true`: a hand list |
| Hand list | `macos/App/Features/Workspace/Session/CatalogMutation.swift` `CatalogDeletedEntity.isHiddenCapped` (:153) | True for `.handle` and `.evidenceGraph` only, so `.sourceWorkspace` (`.source`) and `.typeSuggestions` (`.sourceType`) never count |
| Two-id key | `CatalogQueryRegistry.swift` `case .citationsByArtifact:` (:505) | Declares no `deletedWith`; its ids are `[graphId, artifactId]` (`CatalogQueryKey.citationGraphId`), so `ownId` is nil and nothing evicts it |
| Cap and delete | `macos/App/Features/Workspace/Session/WorkspaceSession.swift` `apply(location:)` (:346), `trimHiddenEntities(keeping:)` (:377), `evictDeleted(by:)` (:452), `warmedKeys(deletedWith:)` (:702), `evict(_:ids:)` (:712) | Read the entity's id as `key.ownId`; trim filters `isHiddenCapped` and scans the handles once per capped entity |
| View memory | `WorkspaceSession.swift` `graphViews` (:43), `graphCitationMemory` (:48) | Keyed by graph id; nothing removes an entry |
| Move memo | `macos/App/Features/Workspace/Session/WorkspaceSession+Derived.swift` `DerivedValueID.sourceMoveTargets(originID:)` (:23); `macos/App/Features/Sources/SourceMoveModel.swift` `targetOptions` (:75) | One derived entry for each origin Source, never dropped |
| Dead code | `WorkspaceSession.swift` `invalidateAll(matching:)` (:761); `macos/App/Features/Workspace/Session/QueryHandle.swift` `resetForInvalidation()` (:205) | No app caller; the second has three test callers |
| Tests | `macos/ProvenenciaTests/WorkspaceSessionTests.swift` `hiddenConclusionPagesAreCappedAtFifty` (:1846), `graphDeleteEvictsItsHiddenKeys` (:198), `queryReadingCarriesARefreshFailure` (:560–561) | The cap's and the delete's tests; the third calls `resetForInvalidation()` |
| Tests | `macos/ProvenenciaTests/CatalogQueryRegistryTests.swift` `ownIdNamesTheKeysOneRow` (:558–559) | Expect `.sourceWorkspace` and `.typeSuggestions` not to count |
| Tests | `macos/ProvenenciaTests/CitationComposerModelTests.swift` `selectArtifactDraftReadAfterFailedLoad` (:1323), `artifactSwitchShowsAFailedCitationLoad` (:2798) | Clear the graph's value with `resetForInvalidation()` so the cache cannot answer |
| Tests | `macos/ProvenenciaTests/SourceMoveModelTests.swift` `targetsAlikeInTitleSpeakDifferently` (:265) | Reads `targetOptions` for one origin |

**Precedent.** [#1106](https://github.com/Jake-Robins-Studios/provenencia/pull/1106) (S18-10) added Evidence graphs to the cap. Copy the shape of `hiddenConclusionPagesAreCappedAtFifty` for T-1 and of `graphDeleteEvictsItsHiddenKeys` for T-2.

## 5. Decisions

| ID | Decision | Why | Rejected |
| --- | --- | --- | --- |
| D-1 | `countsTowardHiddenCap` is `deletedWith != nil`; `isHiddenCapped` is deleted | Working rule "(Batch 5) Every key that is deleted with an entity counts toward the hidden cap" | — |
| D-2 | The descriptor declares which id is the entity's in `deletedWithId` (Codebase fit), defaulting to `ownId`; `.citationsByArtifact` passes `{ $0.citationGraphId }`. Every reader of an entity's id (`apply(location:)`, the cap, the delete) reads it | The rule's "declares in the registry"; reuses the key's typed accessor | An id index (a bare number); a struct replacing `deletedWith` (churns every `deletedWith ==` reader) |
| D-3 | One pass: `warmedEntityKeys()` replaces `warmedKeys(deletedWith:)`, and `evict(_:ids:)` takes `CatalogDeletedEntity?`, nil being the cap's every-entity case | The cap now spans every entity; the old trim scanned the handles once per entity | A scan per `CatalogDeletedEntity` case (eight scans of up to thousands of keys per navigation) |
| D-4 | `evict(_:ids:)` always removes the ids from `shownOrder` | Every evicted entity is now a capped one | — |
| D-5 | `evictDeleted(by:)` drops `graphViews` and `graphCitationMemory` for each deleted `.evidenceGraph` id, on screen or not. The cap does not drop them | A deleted graph is gone for good; a graph evicted by the cap keeps its pan, zoom and selection for the researcher's return, at a few bytes each | Dropping them on eviction too (loses the view for no memory worth having) |
| D-6 | `.sourceMoveTargets` loses its payload; `targetOptions` passes the origin id as `extra` | The derived memo's existing `extra` slot rebuilds when the origin changes, keeping one entry | Filtering the origin at read time (a pass over thousands of rows on every keystroke, which the memo exists to avoid) |
| D-7 | `resetForInvalidation()` goes. Its handle-state test drops the two lines that call it; the two composer tests drop the graph's key with `session.release(model.graphKey)` | `release(_:)` is the app's one-key drop (`ProvenanceSheetHost`), and the composer then reads the graph again and fails, as the tests intend | Keeping it for tests only |

**Rules this plan bends.** None.

## 6. Design

### Codebase fit

| New *(this PR adds)* | Kind | Closest existing | Why not reuse or extend it |
| --- | --- | --- | --- |
| `CatalogQueryDescriptor.deletedWithId: @Sendable (CatalogQueryKey) -> String?` *(new)*, and the `make(…deletedWithId:)` parameter, default `{ $0.ownId }` | descriptor field | `deletedWith`, `CatalogQueryKey.ownId` | Extends the descriptor beside `deletedWith`; `ownId` is nil for a two-id key |
| `WorkspaceSession.warmedEntityKeys() -> [(key: CatalogQueryKey, entity: CatalogDeletedEntity, id: String)]` *(new, private)* | func | `warmedKeys(deletedWith:)` | Replaces it (Deletes) |
| `WorkspaceSession.dropGraphViewMemory(_ ids: Set<String>)` *(new, private)* | func | `setGraphCamera(_:for:)`, `setGraphCitations(_:for:)` | Removal has no caller today |
| `DerivedValueID.sourceMoveTargets` *(changed: no payload)* | enum case | `sourceMoveTargets(originID:)` | Same case, one entry |

**Builds on.** The query registry (`CatalogQueryKey.Kind.descriptor`), the hidden-entity cap (`trimHiddenEntities`), the derived memo's `extra` (`WorkspaceSession.derived`), as `EvidenceGraphModel` passes `extra: session.nameFormat`.
**Deletes.** `CatalogDeletedEntity.isHiddenCapped`; `warmedKeys(deletedWith:)`; `invalidateAll(matching:)`; `QueryHandle.resetForInvalidation()`; `DerivedValueID.sourceMoveTargets(originID:)`'s payload; the two-line `resetForInvalidation` check in `queryReadingCarriesARefreshFailure`.
**Next adds.** A new per-entity kind declares `deletedWith` (and `deletedWithId` when it has two ids) and is evicted and capped with no other change.

### Reach

| New path or state | Destination | Checked: resets on the new id · handles a missing referent · shows the state |
| --- | --- | --- |
| A hidden Source page or Source type page is evicted | `SourcePageContext` and `SourceTypePageModel` query on arrival (`apply(location:)` warms the key) | Fresh handle per arrival; reads as a first visit (AC-1.4) |
| A graph's Citation list is evicted | `EvidenceGraphCitationsModel.listedCitationsHandle`, `WorkspaceSession.cachedCitation` | Both read through `query` or `queryHandle` on use; a nil handle is a cache miss today |
| Copy Source warms the original's `.sourceWorkspace` while the Sources list shows | `SourceCopyModel.init` holds the handle | No navigation runs while its modal sheet is open, so no trim runs; after it closes the key counts as least recently shown, as an unshown graph's does today |
| A graph's view memory is gone after its delete | `graphCamera(for:)` nil, `graphCitations(for:)` empty | Both already return the empty case for a graph never shown |

### Scale

At the map's Scale (3,000 Sources visited, Sources of up to 500 Artifacts): 50 hidden entities' pages stay instead of 3,000. A return to an evicted Source page costs one `getSourceWorkspace` read and shows the loading state instead of the cached frame with "Refreshing". Measured with a throwaway handler test at 500 Artifacts with no files (Linux container, 2026-12-11): a 68 KB reply, median about 8 ms of 7 runs. A graph's Citation lists, at most one per Artifact opened in it (500), count as that one graph. The trim and the delete scan the handles once each per navigation or write (D-3), where the trim scanned them once per capped entity.

### Edges

- **Assumptions.** `shownOrder` and the trim's `hidden` set hold bare ids across entities: the catalog's ids are UUIDs, unique across tables, so a Source and a handle never share one. An entity on screen is any id a place key reads through `deletedWithId`: a graph place puts both the graph and its Source on screen (`PlaceRegistry` `.sourceGraph`, `.sourceCitationComposer`), and Promote only the graph. T-1 holds the Source and the Source type cases.
- **Neighbors.** A Source page on screen is never evicted (AC-1.2); a key never shown counts as least recently shown (AC-2.3), as for handles today. A deleted Source reports each of its graphs in `deleted` (`macos-client-patterns.md`), so their lists and view memory go too; a graph that moves to another Source keeps its id and its memory.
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

`CatalogQueryRegistry.swift`: the `deletedWithId` field and `make` parameter; `countsTowardHiddenCap { deletedWith != nil }`; the `.citationsByArtifact` arm adds `deletedWith: .evidenceGraph, deletedWithId: { $0.citationGraphId }`; the descriptor's doc comments say every entity counts. `WorkspaceSession.swift`: `apply(location:)` reads `descriptor.deletedWithId(key)`; `trimHiddenEntities` reads `warmedEntityKeys()` once and calls `evict(nil, ids:)`; `evictDeleted` calls `dropGraphViewMemory` for `.evidenceGraph` entries; the `shownOrder` and `maxHiddenEntities` comments name every entity.

States: unchanged. Accessibility: unchanged.

### Strings

None — no copy changes.

## 7. Steps

**STEP-1 — Every deleted-with key counts, and a two-id key names its entity**
Files: `CatalogQueryRegistry.swift`, `CatalogMutation.swift`, `CatalogQueryRegistryTests.swift`. Skill: `add-workspace-place`.
Do: D-1, D-2 (registry side); T-3.
Check: `scripts/test.sh swift -only-testing:ProvenenciaTests/CatalogQueryRegistryTests` passes.

**STEP-2 — The cap and the delete read every entity in one pass**
Files: `WorkspaceSession.swift`, `WorkspaceSessionTests.swift`.
Do: D-2 (session side), D-3, D-4; T-1.
Check: `scripts/test.sh swift -only-testing:ProvenenciaTests/WorkspaceSessionTests` passes, `hiddenConclusionPagesAreCappedAtFifty` and `graphDeleteEvictsItsHiddenKeys` included.

**STEP-3 — A deleted graph's view memory goes**
Files: `WorkspaceSession.swift`, `WorkspaceSessionTests.swift`.
Do: D-5; T-2.
Check: as STEP-2; `scripts/test.sh swift -only-testing:ProvenenciaTests/EvidenceGraphCitationsTests` passes.

**STEP-4 — One Move dialog memo**
Files: `WorkspaceSession+Derived.swift`, `SourceMoveModel.swift`, `SourceMoveModelTests.swift`.
Do: D-6; T-4.
Check: `scripts/test.sh swift -only-testing:ProvenenciaTests/SourceMoveModelTests` passes.

**STEP-5 — Dead code goes**
Files: `WorkspaceSession.swift`, `QueryHandle.swift`, `WorkspaceSessionTests.swift`, `CitationComposerModelTests.swift`.
Do: D-7; delete `invalidateAll(matching:)`.
Check: `rg -n "resetForInvalidation|invalidateAll\(matching" macos` finds nothing; `scripts/test.sh swift -only-testing:ProvenenciaTests/CitationComposerModelTests` passes.

**STEP-6 — Docs**
Files: `docs/catalog-caches.md` (Per-view query results: the Cap cell reads "50 hidden entities: handles, Evidence graphs, Sources and Source types together, each key counted with the entity it is deleted with (`WorkspaceSession.maxHiddenEntities`)"; the Derived values row names one Move memo), `docs/macos-client-patterns.md` (the `deletedWith` list in rule 2 adds `.citationsByArtifact` declaring `.evidenceGraph` through its graph id (`deletedWithId`); "Per-entity keys while hidden" says every entity a key is deleted with counts, and a deleted graph's view memory goes), `.agents/skills/add-workspace-place/SKILL.md` (the Mark stale row: every `deletedWith` entity counts; a key with two ids declares `deletedWithId`), `completed.md`, `deployment-plan.md` (map row), this plan (status).
Do: per the Definition of done.
Check: `scripts/lint.sh` prints `lint: PASS`.

Commits: one per behavior. The subject is one full imperative sentence that says what changed for the researcher, ending in a period, like the rest of `git log` ("Restore list scroll after the sort is applied."). No WIP commits.

## 8. Tests

| ID | Layer | File · test | Case: input → expected | Covers |
| --- | --- | --- | --- | --- |
| T-1 | Swift | `WorkspaceSessionTests` `hiddenSourcePagesCountTowardTheCap` *(new)* | FakeStore with Sources s0 … s51 and type t1; `setQueryValue` g0's `.evidenceGraph` and `.citationsByArtifact(g0, a1)` keys (never shown); show the `.sourceTypePage` for t1, then `.sourcePage` s0 … s49 → t1 and g0 still held; show s50 → t1's key and both g0 keys gone; show s51 → s0's `.sourceWorkspace` gone, s1 … s51 held | AC-1.1, AC-1.2, AC-1.3, AC-2.3 |
| T-2 | Swift | `WorkspaceSessionTests` `deletedGraphDropsItsCitationListsAndViewMemory` *(new)* | Lists g1/a1, g1/a2, g2/a1 set; camera and `setGraphCitations` for g1 and g2; `apply(CatalogWriteEffects(deleted: [.evidenceGraph: ["g1"]]))` → g1's lists gone, g2/a1 held; g1's camera nil and memory empty; g2's unchanged | AC-2.1, AC-2.2 |
| T-3 | Swift | `CatalogQueryRegistryTests` `ownIdNamesTheKeysOneRow` *(changed)* | `.sourceWorkspace` and `.typeSuggestions` count; `.citationsByArtifact` has `deletedWith == .evidenceGraph` and `deletedWithId(key) == "g1"` for `(g1, a1)` | D-1, D-2 |
| T-4 | Swift | `SourceMoveModelTests` `oneTargetMemoForEveryOrigin` *(new)* | Two models on one session, origins s1 and s2, each reads `targetOptions` → `derivedEntries` holds one `.sourceMoveTargets`; the second's options hold s1 and not s2 | AC-3.1 |

AC-1.4 is manual check 1. Must stay green: everything `scripts/gate.sh` runs; most likely to break: `WorkspaceSessionTests`, `CitationComposerModelTests`, `EvidenceGraphCitationsTests`, `PlaceRegistryTests`.

## 9. Definition of done

```
- [ ] Every AC in §2 is true: test name or manual check line for each
- [ ] Every T-# in §8 exists and passes
- [ ] scripts/lint.sh prints lint: PASS before the implementer reports; the orchestrator's gate.sh --no-perf run, beside review, prints gate: PASS (no perf) (gofmt, go vet, go test, go-verify, Xcode tests with no Swift warning, catalog and plan-doc checks); the orchestrator's one full run on the head merged with main prints gate: PASS (go-perf runs when the branch changes `api/`, `core/` (`core/version.go` aside), `go.mod`, `go.sum`, or the scripts the perf run goes through (`scripts/perf.sh`, `scripts/perf-report.py`, `scripts/test.sh`, `scripts/lib/checks.sh`))
- [ ] No Out line was implemented; no code outside §4 / §6 was refactored
- [ ] New user-facing copy is in L10n + Localizable.xcstrings; no stale strings left
- [ ] Sweep: each renamed or deleted name `rg`'d by its old, qualified name across `.agents/`, `.cursor/rules/`, `docs/*.md` and `L10n.swift` with no hit left (`isHiddenCapped`, `warmedKeys(deletedWith:)`, `invalidateAll(matching:)`, `resetForInvalidation`, `sourceMoveTargets(originID:)`, "handles and Evidence graphs together"); `scripts/check-guidance-names.py` passes (lint.sh runs it)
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
4. Work as usual for a few minutes: pages, graphs and lists look and refresh as before.

## 11. Risks and stop conditions

| Risk | Mitigation |
| --- | --- |
| A view holds a `.sourceWorkspace` or Citation list handle across a navigation and keeps reading a key the session evicted | Reach rows; T-1 and the must-stay-green suites |
| A graph view redraws with empty Citations memory between the delete and the leave | `apply(_:_:leavingPage:)` applies and leaves in one call; manual check 2 |

**Stop and report if:**

- A view other than those in Reach holds a `.sourceWorkspace`, `.typeSuggestions` or `.citationsByArtifact` handle across a navigation (an `rg` of each factory outside `PlaceRegistry.swift` finds a new caller).
- Either composer test in D-7 fails, or passes without reaching `store.getCitation`, once it uses `session.release(model.graphKey)`.
- A test or debug check requires a key with `deletedWith` to have exactly one id.
- `hiddenConclusionPagesAreCappedAtFifty` or `graphDeleteEvictsItsHiddenKeys` needs an expectation changed.

## 12. Open questions

None.

## 13. PR

**Title:** S20-11 — Hidden Source pages count toward the cache cap
**Body:** objective in one sentence; what shipped against each US; AC evidence; deviations from the plan; manual check; `Plan: docs/deployment-plan/spike-20/prs/S20-11-source-pages-cache-cap.md`.
