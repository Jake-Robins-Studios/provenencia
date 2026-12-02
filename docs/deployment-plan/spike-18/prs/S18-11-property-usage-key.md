# S18-11 — Property usage counts are their own key

**Status:** Draft
**Spike / slice:** Spike 18 · Batch 3 — Evidence graph snapshot
**Map row:** [`../deployment-plan.md`](../deployment-plan.md#pr-map)
**Brief:** — (no chrome change: the inspector's "Used on" row shows the same count; only which read carries it changes)
**Board:** —
**Depends on:** —
**Blocks:** —
**Branch:** `s18-11-property-usage-key`
**Version bump:** patch — a Citation save stops reloading the Properties vocabulary and rebuilds the graph's snapshot once ([`docs/versioning.md`](../../../versioning.md))
**Skills to load:** [`add-ffi-handler`](../../../../.agents/skills/add-ffi-handler/SKILL.md), [`add-workspace-place`](../../../../.agents/skills/add-workspace-place/SKILL.md), [`add-catalog-query`](../../../../.agents/skills/add-catalog-query/SKILL.md), [`add-swift-test`](../../../../.agents/skills/add-swift-test/SKILL.md)
**Rules that bind:** `.cursor/rules/go-tests.mdc`, `.cursor/rules/swift-tests.mdc`, `.cursor/rules/macos-client.mdc`, `.cursor/rules/catalog-deletes.mdc`
**Context:** [audit M5](../app-audit.md#m5--composer-saves-reload-the-properties-workspace); cache contract in [`macos-client-patterns.md`](../../../macos-client-patterns.md); working rule (Batch 3) "A derived value's inputs are the keys whose change it shows"; spike-wide "The Citation composer gets no new work"
**Planned:** 2026-12-02 against `main` @ `bb8f36b`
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

The Properties page's "Used on" count moves to its own read and cache key. `.propertiesWorkspace` (Subject types, Properties, bindings) then reloads only when the vocabulary or graph structure changes, so saving a Citation that adds an Observation no longer reloads the vocabulary on the canvas, the composer and Promote, and rebuilds the Evidence graph snapshot once instead of twice.

**Why now.** Audit M5 (Batch 3): every Observation create or delete reloads `.propertiesWorkspace` (a count over every Observation, 5.6 ms at 100,000) and bumps its revision, which is an input of `evidenceGraphSnapshot`.

**What stays.** The count's value and meaning (Observations plus terms, the delete-impact total), the inspector row's look, the delete flow (it reads `GetDeleteImpact`), and every other place's keys.

## 2. User stories

**US-1.** As a researcher saving a Citation on the canvas, I see my new line without the app reloading the Property vocabulary.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-1.1 | The graph place is shown, both keys warm; a write reports `evidenceGraphs: [g1]`, `lists: [property_usage]` | `.evidenceGraph(g1)` reloads once; `.propertiesWorkspace` is not fetching, not stale, and `getPropertiesWorkspaceCalls` is unchanged |
| AC-1.2 | A write reports `lists: [property_vocabulary]` or `structure` | `.propertiesWorkspace` reloads once, as today |

**US-2.** As a researcher on the Properties page, the "Used on" count stays right after any write that moves it.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-2.1 | Properties page shown, Name used by 2; a write reports `property_usage` and the store now counts 1 | The inspector reads 1 after one `getPropertyUsage` call; `getPropertiesWorkspaceCalls` unchanged |
| AC-2.2 | Properties page hidden (graph shown); a write reports `property_usage` | The counts key is marked stale with no call; showing the Properties page reloads it once |
| AC-2.3 | A term is created or deleted on a Property | The write reports `property_usage` (and `property_vocabulary`, as today) |
| AC-2.4 | A Property created after the counts loaded (absent from the map) | Its row reads "Used on 0" |
| AC-2.5 | Go: a Property with two terms and three Observations, another with none | `UsageCounts` gives 5 and 0, equal to `deleteimpact.UsedBy` for each |

## 3. Scope

| In | Covered by |
| --- | --- |
| Go read of every Property's usage count, and its FFI method | STEP-1, STEP-2, AC-2.5 |
| `property_terms` writes report `property_usage` | STEP-1, AC-2.3 |
| The count leaves the Property row (Go, proto, Swift) | STEP-1, STEP-2, STEP-3 |
| Swift counts key, `.markStale` when hidden, warmed by the Properties place only | STEP-4, STEP-5, AC-2.1, AC-2.2 |
| `.propertiesWorkspace` stops following `property_usage` | STEP-4, AC-1.1, AC-1.2 |
| The inspector reads the count from the new key | STEP-5, AC-2.4 |

| Out | Home |
| --- | --- |
| The Properties page's loading state and a counts read error callout | not planned (dropped, map scope entry) |
| Card positions as their own key, `placedEvidenceGraphKeys` | S18-10 |
| A Property rename reaching a visited canvas | [`docs/ideas/evidence-graph-followups.md`](../../../ideas/evidence-graph-followups.md) |
| A narrower trigger so a term label edit moves no count | not planned (D-3) |
| The fake computing counts from its seeded Observations and terms | not planned: S18-38 removes composition from the fake |

## 4. Current state

| Area | Where | Today |
| --- | --- | --- |
| Go list | `core/database/properties/properties.go` `List`, `Property.UsedBy` | Fills `UsedBy` with `deleteimpact.FillUsedBy` on every vocabulary read |
| Go update | same file, `Update` | Computes `InboundTotal` to set `next.UsedBy` on the reply |
| Count edges | `core/database/deleteimpact/impact.go` `InboundTotals`; `probes.go` `groupedTotalsFn` | One grouped statement per edge (observations, terms); bindings are a facet and not counted |
| Effects | `core/database/effects/registry.go` `ListPropertyUsage`, `"observations"` (`ListsOnField: "property_id"`), `"property_terms"` (`Lists: [ListPropertyVocabulary]`) | A term create or delete moves the count but reports only `property_vocabulary` |
| FFI | `api/ffi/handlers/subject_defs.go` `GetPropertiesWorkspace`, `propertyProto`; `api/ffi/dispatch.go` | Workspace returns the count inside each `Property` |
| Proto | `api/proto/engine.proto` `message Property` field `used_by = 7`; `enum Method` ends at `METHOD_GET_PROVENANCE_RECORDS = 129`; `WriteEffects.lists` comment | — |
| Swift row | `macos/App/Platform/GenealogyStore.swift` `CatalogProperty.usedBy`; `GoStore.swift` `mapProperty` | Count carried on the vocabulary row |
| Swift key | `macos/App/Features/Workspace/Session/CatalogQueryRegistry.swift` `case .propertiesWorkspace` | `refreshes: [.followsPropertyLabels, .applyHiddenPolicyOnAny(follows: .list(.propertyUsage)), .applyHiddenPolicyOnAny(follows: .structure)]` — the middle one is M5 |
| Places | `PlaceRegistry.swift` specs `.sourcePromote`, `.sourceCitationComposer`, `.sourceGraph`, `.properties` | All four list `.propertiesWorkspace` |
| Snapshot | `WorkspaceSession+EvidenceGraphs.swift` `evidenceGraphSnapshotKeys` | `.propertiesWorkspace` is a derived input, so its reload rebuilds the snapshot |
| Page | `macos/App/Features/Properties/PropertiesModel.swift` `workspaceKey(for:)`, `warmWorkspaceQuery()`; `PropertiesView.swift` `inspectorBody` `L10n.Properties.usedOnCount(count: property.usedBy)` | Only reader of `CatalogProperty.usedBy` in the app |
| Fake | `macos/App/Platform/FakeStore.swift` `getPropertiesWorkspace`, `deleteProperty` gate (`property.usedBy > 0`), `propertyDeleteImpact` (`observations.isEmpty ? property.usedBy : …`) | Tests seed `usedBy` on the row to fake an in-use Property |
| Other conformer | `macos/ProvenenciaTests/OnboardingModelTests.swift` stub `getPropertiesWorkspace` | Must gain the new store method |
| Docs comments | `CatalogMutation.swift` `CatalogList.propertyUsage`; `EvidenceGraphSnapshot.swift` `EvidenceGraphRows` doc | Name "the Properties workspace's `usedBy`" |
| Go tests | `properties_delete_test.go` `TestUsedByCountsObservationsNotBindings`, `TestUsedByCountsObservationsAndTerms`; `core/database/effects/registry_completeness_test.go` `TestPropertyUsageList`; `api/ffi/handlers/subject_defs_test.go` `TestGetPropertiesWorkspace` | The first two read `row.UsedBy` / `updated.UsedBy` |
| Swift tests | `CatalogQueryRegistryTests` `propertiesWorkspaceFollowsListsAndStructure`, `listsAndStructureCases`, `propertyUsageAndGraphEffectsReloadEachOnce`; `WorkspaceSessionTests` `applySavedCitationInvalidatesPropertiesUsedBy`, `eachReadFollowsOnlyWhatFeedsIt`; `PlaceRegistryTests` (`.properties` keys, line 208); `PropertiesModelTests` `nameProperty`, `userProperty(usedBy:)`, `trashIsOfferedWhenUsedBySeededOrPlugin`, `propertyUsedOnTwoObservationsShowsInboundNotice` | Assert the old following or seed `usedBy` on the row |

**Precedent.** `.citationCounts` is a count read apart from the rows it counts: `citations.CountByEvidenceGraph` → handler `CitationCountsByEvidenceGraph` (`api/ffi/handlers/citations.go`) → `ArtifactCitationCount` → `GoStore.citationCountsByEvidenceGraph` returning `[String: Int]` → descriptor `case .citationCounts` with `whenHidden: .markStale`. Copy that shape; the key here has no id.

## 5. Decisions

| ID | Decision | Why | Rejected |
| --- | --- | --- | --- |
| D-1 | The count is a separate read with its own key; the workspace read no longer computes it | Working rule (Batch 3) "A derived value's inputs are the keys whose change it shows" | Keeping `usedBy` in the workspace and patching it — two homes for one count |
| D-2 | Go computes it with `deleteimpact.InboundTotals` over every Property id, in one transaction | One definition with the delete gate (`catalog-deletes.mdc`: "`usedBy` must match Impact totals") | A hand-written `GROUP BY` — a second count that can drift from the gate |
| D-3 | `property_terms` adds `ListPropertyUsage` to its `Lists`, so every term write reports it | Term create and delete move the count; an `Effect` has one `Lists` narrowing, and a term label edit is rare and costs one 5.6 ms read only while the page is shown | Counts key also following `property_vocabulary` — reloads on every Property or type rename |
| D-4 | `Property.UsedBy` (Go), `used_by` (proto, reserved) and `CatalogProperty.usedBy` (Swift) go | No reader is left; a field that reads 0 is a trap | Keeping them as deprecated |
| D-5 | Only the `.properties` place warms the counts key; `whenHidden: .markStale` | Map scope entry: read only while the page is shown or next shown | Warming it on the graph places |
| D-6 | The inspector shows `counts[id] ?? 0` once the key has a value, and no value text before (first load or a failed read) | A missing id is a Property created after the read, which has 0 uses; a page loading or error state is Out | A spinner or "—" — chrome, needs a brief |
| D-7 | The fake returns a seeded map; its delete gate and impact read the same seed in place of `property.usedBy` | `swift-tests.mdc`: the fake does not mirror Go; S18-38 | Counting the fake's Observations and terms |

**Rules this plan bends.** None.

## 6. Design

### Codebase fit

| New *(this PR adds)* | Kind | Closest existing | Why not reuse or extend it |
| --- | --- | --- | --- |
| `properties.UsageCounts(c *database.Catalog) (map[string]int, error)` *(new)* | func | `properties.List`'s `FillUsedBy` tail; `citations.CountByEvidenceGraph` | `List`'s tail moves here; keyed by `database.UUIDString(id)`, every Property present, zeros included |
| `METHOD_GET_PROPERTY_USAGE = 130`, `GetPropertyUsageRequest { string project_dir = 1; }`, `PropertyUsageCount { string property_id = 1; int32 count = 2; }`, `GetPropertyUsageResponse { repeated PropertyUsageCount counts = 1; }` *(new)* | FFI | `CitationCountsByEvidenceGraph*`, `ArtifactCitationCount` | Different key and table |
| `handlers.GetPropertyUsage` *(new)*, `ffi.MethodGetPropertyUsage` *(new)* | func | `handlers.CitationCountsByEvidenceGraph` | Same shape, `withProjectCatalog` |
| `CoreMethod.getPropertyUsage` *(new)* in `CoreInvoke.swift` | const | `CoreMethod.getPropertiesWorkspace` | — |
| `GenealogyStore.getPropertyUsage(projectDir:) async throws -> [String: Int]` *(new)*; `GoStore`, `FakeStore`, `OnboardingModelTests` stub | store | `citationCountsByEvidenceGraph` | — |
| `CatalogQueryKey.Kind.propertyUsageCounts`, `CatalogQueryKey.propertyUsageCounts(project:)` *(new)* | key | `.propertiesWorkspace`, `.citationCounts` | Named `…Counts` so it reads apart from `CatalogList.propertyUsage` |
| `PropertiesModel.usageKey(for:)`, `PropertiesModel.usedBy(propertyID:) -> Int?` *(new)* | func | `workspaceKey(for:)`, `snapshot` | — |
| `FakeStore.propertyUsageByProject: [String: [String: Int]]`, `getPropertyUsageCalls`, `getPropertyUsageError` *(new)* | helper | `propertiesByProject`, `getPropertiesWorkspaceCalls`, `getPropertiesWorkspaceError` | — |

**Builds on.** The `CatalogQueryRegistry` descriptor and `PlaceRegistry` spec (`add-workspace-place`); the effects registry's `Lists`; `deleteimpact.InboundTotals`.
**Deletes.** `Property.UsedBy` and both writes of it (`List`'s `FillUsedBy` call, `Update`'s `InboundTotal` call); proto `Property.used_by` (field 7 → `reserved 7; reserved "used_by";`); `propertyProto`'s `UsedBy` line; `CatalogProperty.usedBy` and `GoStore.mapProperty`'s `usedBy:` argument; the `.list(.propertyUsage)` refresh on `.propertiesWorkspace`; FakeStore's two `property.usedBy` reads; the `usedBy:` arguments on `CatalogProperty` in tests.
**Next adds.** None named.

### Reach

None — no new path into a view; the inspector already shows a selected Property, and a Property missing from the counts map reads 0 (D-6).

### Scale

At the map's Scale (100,000 Observations): the counts read is one grouped count per edge, 5.6 ms (audit M5), run once per write that reports `property_usage` while the Properties page is shown, else once when it is next shown. An Observation write now reloads no vocabulary read on the canvas, composer or Promote. A term write reloads the vocabulary (as today) and the counts if shown.

### Edges

- **Assumptions.** `derived(.evidenceGraphSnapshot)` rebuilds when an input key's revision moves; the counts key is not an input, so it never rebuilds the snapshot (T-5).
- **Neighbors.** `property_vocabulary` and `structure` still reload `.propertiesWorkspace` (T-4); `counts` reloads neither key (`countsListRecounts`, unchanged).
- **Removed inputs.** A deleted Property stays in the cached map until the next count read; nothing reads it, since the inspector lists rows from the vocabulary. A deleted term or Observation reports `property_usage` (T-2, `TestPropertyUsageList`).
- **Real data.** None — no table-driven rule changes.
- **Untrusted size.** None — the read is bounded by the catalog's own Properties.

### Schema

None — no catalog change.

### Go core

| Package | Change |
| --- | --- |
| `core/database/properties` | `UsageCounts` *(new)*: `SELECT id FROM properties` and `deleteimpact.InboundTotals(tx, catalogmodel.KindProperty, ids)` in one read transaction. `List` and `Update` lose the count (Deletes) |
| `core/database/effects` | `"property_terms"`: `Lists: []List{ListPropertyVocabulary, ListPropertyUsage}`. `ListPropertyUsage` comment: "an Observation was created, deleted or moved to another Property, or a Property term was written, so the Properties page's used-by counts may have changed" |

### FFI

`api/proto/engine.proto`: the method and messages in Codebase fit; `Property` reserves 7; the `WriteEffects.lists` comment is unchanged. Handler in `api/ffi/handlers/subject_defs.go` beside `GetPropertiesWorkspace`. Regenerate with `./scripts/generate-proto.sh`.

### macOS

| Building block | Component | Home | Notes |
| --- | --- | --- | --- |
| Counts key | descriptor arm | `CatalogQueryRegistry.swift` | `whenHidden: .markStale`, `refreshes: [.applyHiddenPolicyOnAny(follows: .list(.propertyUsage))]`, load `store.getPropertyUsage(projectDir:)`. Comment: the count is Observations plus terms, the delete-impact total |
| Workspace key | descriptor arm | same | `refreshes: [.followsPropertyLabels, .applyHiddenPolicyOnAny(follows: .structure)]`; comment says the counts are on `.propertyUsageCounts` |
| Place | `.properties` spec | `PlaceRegistry.swift` | `[.propertiesWorkspace(project:), .propertyUsageCounts(project:)]` |
| Warm | `warmWorkspaceQuery()` | `PropertiesModel.swift` | Queries both keys |
| "Used on" row | existing `Text(verbatim:)` | `PropertiesView.swift` `inspectorBody` | `if let n = model.usedBy(propertyID: property.id) { Text(verbatim: L10n.Properties.usedOnCount(count: n)) … }` |

`usedBy(propertyID:)` returns nil while the handle has no value, else `value[id] ?? 0`. States: first load and error show the row label alone (D-6).

### Strings

None — `L10n.Properties.usedOnCount` is reused; no copy names the old scope.

## 7. Steps

**STEP-1 — Go read and term effect**
Files: `core/database/properties/properties.go`, `properties_delete_test.go`, `core/database/effects/registry.go`, `registry_completeness_test.go`. Skill: `add-catalog-query`.
Do: add `UsageCounts`; remove the count from `Property`, `List`, `Update`; the `property_terms` entry and comment per Go core; T-1, T-2.
Check: `CGO_ENABLED=1 go test -tags fts5 ./core/database/properties/ ./core/database/effects/` passes.

**STEP-2 — FFI method**
Files: `api/proto/engine.proto`, `api/ffi/dispatch.go`, `api/ffi/handlers/subject_defs.go`, `subject_defs_test.go`, generated Go and Swift. Skill: `add-ffi-handler`.
Do: messages and method per Codebase fit; reserve `used_by`; handler; drop the `UsedBy` line in `propertyProto`; `./scripts/generate-proto.sh`; T-3.
Check: `CGO_ENABLED=1 go test -tags fts5 ./api/...` passes.

**STEP-3 — Swift store**
Files: `CoreInvoke.swift`, `GenealogyStore.swift`, `GoStore.swift`, `FakeStore.swift`, `OnboardingModelTests.swift`, tests that pass `usedBy:` to `CatalogProperty`. Skill: `add-swift-test`.
Do: add `getPropertyUsage` (GoStore maps `counts` as `citationCountsByEvidenceGraph` does); remove `CatalogProperty.usedBy`; FakeStore seed per D-7; seed `propertyUsageByProject` where tests seeded `usedBy`.
Check: the macOS scheme builds.

**STEP-4 — Keys and place**
Files: `CatalogQueryKey.swift`, `CatalogQueryRegistry.swift`, `PlaceRegistry.swift`, `CatalogMutation.swift` (comment), `EvidenceGraphSnapshot.swift` (comment), `CatalogQueryRegistryTests.swift`, `WorkspaceSessionTests.swift`, `PlaceRegistryTests.swift`. Skill: `add-workspace-place`.
Do: per macOS; T-4, T-5, T-6, T-7.
Check: `xcodebuild test` on the four test files passes.

**STEP-5 — Inspector**
Files: `PropertiesModel.swift`, `PropertiesView.swift`, `PropertiesModelTests.swift`.
Do: per macOS; T-8.
Check: `PropertiesModelTests` passes.

**STEP-6 — Docs**
Files: `docs/catalog-deletes.md` line 106, `.cursor/rules/catalog-deletes.mdc` line 18, `.agents/skills/add-catalog-delete/SKILL.md` line 121, `.agents/skills/add-workspace-place/SKILL.md` line 181 ("reloads Observation `usedBy`" → "reloads the Properties page's used-by counts"); `completed.md`; map row; this plan.
Do: per the Definition of done.
Check: `scripts/check-pr.sh` prints `check-pr: PASS`.

Commits: one per behavior. The subject is one full imperative sentence that says what changed for the researcher, ending in a period, like the rest of `git log` ("Restore list scroll after the sort is applied."). No WIP commits.

## 8. Tests

| ID | Layer | File · test | Case: input → expected | Covers |
| --- | --- | --- | --- | --- |
| T-1 | Go | `properties_delete_test.go` `TestUsedByCountsObservationsAndTerms`, `TestUsedByCountsObservationsNotBindings` (rewritten on `UsageCounts`) | Two terms → 2; plus three Observations → 5; bound only → 0; each equals `deleteimpact.UsedBy`; unused Property present with 0 | AC-2.5, D-2 |
| T-2 | Go | `registry_completeness_test.go` `TestPropertyUsageList` (rows added) | `property_terms` create, delete, label update → `movesLists` true and `listsFor` holds `property_usage` | AC-2.3, D-3 |
| T-3 | Go | `subject_defs_test.go` `TestGetPropertyUsage` *(new)*, `runRPC` table | Missing project dir → error; seeded catalog with one Observation on Name → Name's count 1, every Property listed | AC-2.5 |
| T-4 | Swift | `CatalogQueryRegistryTests` `propertiesWorkspaceFollowsListsAndStructure` (rewritten), `listsAndStructureCases` (usage rows removed) | Workspace follows `[.list(.propertyVocabulary), .structure]`; `revalidatedKeys` for `lists: [.propertyUsage]` excludes it; vocabulary and structure cases reload once | AC-1.2 |
| T-5 | Swift | `CatalogQueryRegistryTests` `propertyUsageAndGraphEffectsReloadEachOnce` → `observationWriteLeavesPropertiesWorkspaceSettled` (renamed) | Graph place; `evidenceGraphs: [g1], lists: [.propertyUsage]` → graph fetching; workspace not fetching, not stale; `getPropertiesWorkspaceCalls == baseline` after `settleWrites` | AC-1.1 |
| T-6 | Swift | `WorkspaceSessionTests` `applySavedCitationInvalidatesPropertiesUsedBy` → `propertyUsageReloadsTheCountsKey` (renamed); `eachReadFollowsOnlyWhatFeedsIt` (flip to `!properties.isFetching`) | Counts `["prop-name": 2]`, store → 1, apply `property_usage` → 1, one `getPropertyUsage` call; hidden key → stale, no call | AC-2.1, AC-2.2 |
| T-7 | Swift | `PlaceRegistryTests` (`.properties` row) | `.properties` keys are the workspace and the counts; graph, composer, Promote keys unchanged | D-5 |
| T-8 | Swift | `PropertiesModelTests` `usedByReadsTheCountsKey` *(new)* | No value → nil; `["p1": 3]` → 3; id absent → 0 | AC-2.4, D-6 |

Must stay green: everything `scripts/check-pr.sh` runs. Most likely to break: `CitationComposerModelTests`, `EvidenceGraphModelTests` (they seed `PropertiesSnapshot` rows), `PropertiesModelTests` delete tests (D-7 seed).

## 9. Definition of done

```
- [ ] Every AC in §2 is true: test name or manual check line for each
- [ ] Every T-# in §8 exists and passes
- [ ] scripts/check-pr.sh prints check-pr: PASS (gofmt, go vet, go test, Xcode tests with no Swift warning, catalog and plan-doc checks)
- [ ] No Out line was implemented; no code outside §4 / §6 was refactored
- [ ] New user-facing copy is in L10n + Localizable.xcstrings; no stale strings left
- [ ] Sweep: each renamed or deleted name `rg`'d by its old, qualified name across `.agents/`, `.cursor/rules/`, `docs/*.md` and `L10n.swift` with no hit left; `scripts/check-guidance-names.py` passes (check-pr runs it)
- [ ] Every row of **Rules this plan bends** has the user's answer, and its rule is updated
- [ ] UI matches the brief inventory; no new kit primitive unless the brief marks it New
- [ ] Version bump as the header says (VERSION, core/version.go, MARKETING_VERSION together) — or none
- [ ] This plan: Status → Landed in #N (date); a Landed note lists every difference from the plan
- [ ] deployment-plan.md: map row status; completed.md: one short paragraph of what shipped
- [ ] Brief moved to design/archive/ and design/README.md updated (if gated)
- [ ] Domain doc updated if a rule in docs/*.md changed: docs/catalog-deletes.md line 106
- [ ] PR description: what shipped, AC evidence, deviations, manual check
```

## 10. Manual check

1. Open the dogfood project on a Source's Evidence graph. Save a Citation that adds an Observation of Name. The new line shows; the canvas does not flash.
2. Open Properties, select Name: "Used on" is one higher than before step 1.
3. In the Citation composer, give a Person a Religion with a new custom term and save. On Properties, Religion's "Used on" went up by two: the term and its Observation.
4. Rename a Property: the label changes everywhere, as today.

## 11. Risks and stop conditions

| Risk | Mitigation |
| --- | --- |
| A test outside §4 reads `CatalogProperty.usedBy` | The build fails at STEP-3; seed `propertyUsageByProject` instead |
| S18-10 lands first and edits the same place specs | `.propertiesWorkspace` stays in `placedEvidenceGraphKeys`; only the `.properties` spec changes here |

**Stop and report if:**

- `deleteimpact.InboundTotals` for `KindProperty` counts anything other than Observations and terms (bindings included, or another edge).
- A Swift reader of `CatalogProperty.usedBy` exists outside `PropertiesView.swift` and FakeStore.
- `METHOD_GET_PROPERTY_USAGE = 130` is taken on `main`.
- T-5 fails with the `.list(.propertyUsage)` refresh removed (something else ties the workspace to Observation writes).

## 12. Open questions

None.

## 13. PR

**Title:** S18-11 — Property usage counts are their own key
**Body:** objective in one sentence; what shipped against each US; AC evidence; deviations from the plan; manual check; `Plan: docs/deployment-plan/spike-18/prs/S18-11-property-usage-key.md`.
