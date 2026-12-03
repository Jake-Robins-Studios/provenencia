# S18-11 — Property usage counts are their own key

**Status:** Landed in #1111 (2026-12-02)
**Spike / slice:** Spike 18 · Batch 3 — Evidence graph snapshot
**Map row:** [`../deployment-plan.md`](../deployment-plan.md#pr-map)
**Brief:** — (no chrome change: the inspector's "Used on" row shows the same count; only which read carries it changes)
**Board:** —
**Depends on:** —
**Blocks:** —
**Branch:** `s18-11-property-usage-key`
**Version bump:** minor, 0.63.14 → 0.64.0 — adds the `GetUsedBy` RPC ([`docs/versioning.md`](../../../versioning.md) MINOR: "new RPCs")
**Skills to load:** [`add-ffi-handler`](../../../../.agents/skills/add-ffi-handler/SKILL.md), [`add-workspace-place`](../../../../.agents/skills/add-workspace-place/SKILL.md), [`add-catalog-delete`](../../../../.agents/skills/add-catalog-delete/SKILL.md), [`add-swift-test`](../../../../.agents/skills/add-swift-test/SKILL.md)
**Rules that bind:** `.cursor/rules/go-tests.mdc`, `.cursor/rules/swift-tests.mdc`, `.cursor/rules/macos-client.mdc` (wire vocabulary is a typed enum with a `swift_vocabulary_test.go` row), `.cursor/rules/catalog-deletes.mdc`
**Context:** [audit M5](../app-audit.md#m5--composer-saves-reload-the-properties-workspace); cache contract in [`macos-client-patterns.md`](../../../macos-client-patterns.md); working rule (Batch 3) "A derived value's inputs are the keys whose change it shows"; spike-wide "The Citation composer gets no new work"
**Planned:** 2026-12-02 against `main` @ `bb8f36b`
**Landed:** Built on `491ee7e0a` (main had moved with S17-04; every §4 row still true). The version went 0.63.14 → 0.65.0, since S17-04 took 0.64.0. `CatalogProperty.usedBy` and `mapProperty`'s read went in STEP-3, not STEP-5, because the regenerated proto has no `used_by`. T-3 saves a Toponym Observation on a Place and asserts the other Properties are listed with one at 0 (seeded terms count). A term write now reports two lists, so `TestResolveLists` and `TestVocabularyWritesReturnEffects` changed, and `effects/README.md` names the term write. `PropertiesModelTests.warm` also waits on the used-by handle. `applySavedCitationInvalidatesPropertiesUsedBy` became `propertyUsageReloadsTheUsedByKey` in `WorkspaceSessionTests`.
**Review:** [`S18-11-property-usage-key.review.md`](S18-11-property-usage-key.review.md) — Fits with changes / Ready with changes, 2 rounds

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

The Properties page's "Used on" count moves to its own read and cache key. `.propertiesWorkspace` (Subject types, Properties, bindings) then reloads only when the vocabulary or graph structure changes, so saving a Citation that adds an Observation no longer reloads the vocabulary on the canvas, the composer and Promote, and rebuilds the Evidence graph snapshot once instead of twice. The read takes a delete-impact kind, so a later vocabulary moves its count out of its row by adding one case.

**Why now.** Audit M5 (Batch 3): every Observation create or delete reloads `.propertiesWorkspace` (a count over every Observation, 5.6 ms at 100,000) and bumps its revision, which is an input of `evidenceGraphSnapshot`.

**What stays.** The count's value (Observations plus terms, the delete-impact total), the row's look, the delete flow, other places' keys, and the Source type and metadata field lists' in-row `usedBy`.

## 2. User stories

**US-1.** As a researcher saving a Citation on the canvas, I see my new line without the app reloading the Property vocabulary.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-1.1 | The graph place is shown, both keys warm; a write reports `evidenceGraphs: [g1]`, `lists: [property_usage]` | `.evidenceGraph(g1)` reloads once; `.propertiesWorkspace` is not fetching, not stale, and `getPropertiesWorkspaceCalls` is unchanged |
| AC-1.2 | A write reports `lists: [property_vocabulary]` or `structure` | `.propertiesWorkspace` reloads once, as today |

**US-2.** As a researcher on the Properties page, the "Used on" count stays right after any write that moves it.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-2.1 | Properties page shown, Name used by 2; a write reports `property_usage` and the store now counts 1 | The inspector reads 1 after one `getUsedBy` call; `getPropertiesWorkspaceCalls` unchanged |
| AC-2.2 | Properties page hidden (graph shown); a write reports `property_usage` | The counts key is marked stale with no call; showing the Properties page reloads it once |
| AC-2.3 | A term is created, deleted or relabelled | The write reports `property_usage` (and `property_vocabulary`, as today) |
| AC-2.4 | A Property created after the counts loaded (absent from the map) | Its row reads "Used on 0" |
| AC-2.5 | Go: a Property with two terms and three Observations, one bound only, one unused | `UsedByAll(c, KindProperty)` gives 5, 0, 0, each equal to `deleteimpact.UsedBy` |
| AC-2.6 | Go: `UsedByAll` for a kind outside the vocab bucket (`source`), or an unknown kind string over FFI | `ErrInvalid`, before any read |

## 3. Scope

| In | Covered by |
| --- | --- |
| Go used-by read for one vocabulary kind, and its FFI method | STEP-1, STEP-2, AC-2.5, AC-2.6 |
| `property_terms` writes report `property_usage` | STEP-1, AC-2.3 |
| The count leaves the Property row (Go, proto, Swift, `CatalogVocabularyRow`) | STEP-1, STEP-2, STEP-3 |
| Swift used-by key, warmed by the Properties place only | STEP-4, STEP-5, AC-2.1, AC-2.2 |
| `.propertiesWorkspace` stops following `property_usage` | STEP-4, AC-1.1, AC-1.2 |
| The inspector reads the count from the new key | STEP-5, AC-2.4 |
| The patterns doc and the place skill teach it | STEP-6 |

| Out | Home |
| --- | --- |
| The Properties page's loading state and a counts read error callout | not planned (dropped, map scope entry) |
| Source type and metadata field counts moving onto the used-by key | not planned (user, 2026-12-02) |
| Card positions as their own key, `placedEvidenceGraphKeys` | S18-10 |
| A Property rename reaching a visited canvas | [`docs/ideas/evidence-graph-followups.md`](../../../ideas/evidence-graph-followups.md) |
| A narrower trigger so a term label edit moves no count | not planned (D-3) |
| The fake's remaining Property delete rules (`observations`, `terms` in the gate and impact) | S18-38 |

## 4. Current state

| Area | Where | Today |
| --- | --- | --- |
| Go list | `core/database/properties/properties.go` `List`, `Property.UsedBy` | Fills `UsedBy` with `deleteimpact.FillUsedBy` on every vocabulary read |
| Go update | same file, `Update` | Computes `InboundTotal` to set `next.UsedBy` on the reply |
| Count edges | `core/database/deleteimpact/impact.go` `InboundTotals`, `UsedBy`, `ParseKind`; `register.go` `tableByKind` (its `kindTable` embeds `catalogmodel.Table`) | `InboundTotals` keys by `string(id)`; Property's edges are Observations and terms (bindings are a facet) |
| Effects | `core/database/effects/registry.go` `ListPropertyUsage`, `"property_terms"` (`Lists: []List{ListPropertyVocabulary}`) | A term create or delete moves the count but reports only `property_vocabulary` |
| FFI | `api/ffi/handlers/subject_defs.go` `GetPropertiesWorkspace`, `propertyProto`; `delete_impact.go` `GetDeleteImpact`; `api/ffi/dispatch.go`; `api/proto/engine.proto` `Property.used_by = 7`, last method `= 129` | Workspace returns the count inside each `Property` |
| Swift row | `macos/App/Platform/GenealogyStore.swift` `CatalogProperty.usedBy`; `GoStore.swift` `mapProperty`; `macos/App/Features/CatalogVocabulary/VocabularyPane.swift` `protocol CatalogVocabularyRow` `var usedBy: Int { get }` | No generic code reads `usedBy` through the protocol; `SourceTypesModel` reads the concrete type |
| Swift key | `macos/App/Features/Workspace/Session/CatalogQueryRegistry.swift` `case .propertiesWorkspace` (and its comment) | `refreshes` include `.applyHiddenPolicyOnAny(follows: .list(.propertyUsage))` — M5 |
| Refresh | `CatalogQueryRefresh.swift` `applyHiddenPolicyOnAny(follows:)` (doc: "the only constructor for a catalog-wide slot"); `CatalogQueryFollows.swift` `case list` doc; `WorkspaceSession.revalidatedKeys` reads a `.revalidate` closure's `nil` as any id and `[]` as no match | No way to follow a list for some keys of a kind only |
| Places | `PlaceRegistry.swift` specs `.sourcePromote`, `.sourceCitationComposer`, `.sourceGraph`, `.properties` | All four list `.propertiesWorkspace` |
| Snapshot | `WorkspaceSession+EvidenceGraphs.swift` `evidenceGraphSnapshotKeys` | `.propertiesWorkspace` is a derived input |
| Page | `macos/App/Features/Properties/PropertiesModel.swift` `workspaceKey(for:)`, `warmWorkspaceQuery()`, `snapshot`; `PropertiesView.swift` `inspectorBody` `L10n.Properties.usedOnCount(count: property.usedBy)` | Only reader of `CatalogProperty.usedBy` in app code |
| Fake | `macos/App/Platform/FakeStore.swift` `deleteProperty` gate (`|| property.usedBy > 0`), `propertyDeleteImpact` (`observations.isEmpty ? property.usedBy : observations.count`), `deleteImpactByID` | The `usedBy` reads are engine rules in the fake (`swift-tests.mdc`) |
| Comments | `CatalogMutation.swift` `CatalogList.propertyUsage`; `CatalogQueryRegistryTests.swift` lines 1160, 1735 | Name the old following or test |
| Wire vocabulary | `api/ffi/swift_vocabulary_test.go` row "catalog-wide lists" (`swiftCatalogMut`, `CatalogList`, `listCase`) | Swift has no typed enum of `catalogmodel` kinds; `getDeleteImpact` callers pass strings |
| Docs | The six lines STEP-6 names | Teach counts carried in the row, the one list constructor, or "reloads Observation `usedBy`" |
| Tests | The files in §8 | Rows marked rewritten or renamed there assert the old following or pass `usedBy:` to `CatalogProperty` |

**Precedent.** `.citationCounts` (handler `CitationCountsByEvidenceGraph` → `GoStore.citationCountsByEvidenceGraph` `[String: Int]` → a `.markStale` descriptor) for a count apart from its rows; `GetDeleteImpact` for a kind parsed with `deleteimpact.ParseKind`.

## 5. Decisions

| ID | Decision | Why | Rejected |
| --- | --- | --- | --- |
| D-1 | The count is a separate read with its own key; the workspace read drops it | Working rule (Batch 3) "A derived value's inputs are the keys whose change it shows" | Patching it in the workspace — two homes |
| D-2 | The read takes a delete-impact kind and lives in `deleteimpact`, computed with `InboundTotals`; only vocab-bucket kinds are accepted. Swift names the kinds in a typed enum pinned by `swift_vocabulary_test.go` | One definition with the delete gate (`catalog-deletes.mdc`); a vocabulary adds a case, not a method | A Property-only read |
| D-3 | `property_terms` adds `ListPropertyUsage` to `Lists`, so every term write reports it | An `Effect` has one `Lists` narrowing; a label edit costs one 5.6 ms read, only while the page is shown | Following `property_vocabulary` |
| D-4 | The count leaves the Property row in Go, proto and Swift, and `CatalogVocabularyRow` drops `usedBy` (the list is in Deletes) | No reader is left; a field that reads 0 is a trap | Deprecating the fields |
| D-5 | Only the `.properties` place warms the key; `whenHidden: .markStale` | Map scope entry: read only while the page is shown or next shown | Warming it on the graph places |
| D-6 | The inspector shows `counts[id] ?? 0` once the key has a value, and no value text before its first value; after a failed reload the last value stays | A missing id is a Property created after the read; loading and error states are Out | A spinner or "—" (chrome) |
| D-7 | The fake returns seeded counts; its two `property.usedBy` reads go with no replacement | `swift-tests.mdc`; Batch 11 "The fake holds data, not rules" | Re-pointing them at the new seed |
| D-8 | `applyHiddenPolicyOnAny(follows:)` gains an optional key filter and stays the one constructor for a catalog-wide slot | One guard; the list token stays private to `CatalogQueryFollows` | A sibling constructor |

**Rules this plan bends.** None.

## 6. Design

### Codebase fit

| New *(this PR adds)* | Kind | Closest existing | Why not reuse or extend it |
| --- | --- | --- | --- |
| `deleteimpact.UsedByAll(c *database.Catalog, kind catalogmodel.Kind) (map[string]int, error)` *(new)* in `impact.go` | func | `UsedBy`, `FillUsedBy` | `UsedBy` is one id; this is every id of the kind |
| `METHOD_GET_USED_BY = 130`; `GetUsedByRequest { string project_dir = 1; string kind = 2; }`, `UsedByCount { string id = 1; int32 count = 2; }`, `GetUsedByResponse { repeated UsedByCount counts = 1; }` *(new)* | FFI | `GetDeleteImpactRequest`, `ArtifactCitationCount` | Different reply |
| `handlers.GetUsedBy` *(new)* in `delete_impact.go`; `ffi.MethodGetUsedBy` *(new)* | func | `handlers.GetDeleteImpact` | Same parse, `withProjectCatalog` |
| `CoreMethod.getUsedBy` *(new)* in `CoreInvoke.swift` | const | `CoreMethod.getPropertiesWorkspace` | — |
| `GenealogyStore.getUsedBy(projectDir: String, kind: CatalogUsedByKind) async throws -> [String: Int]` *(new)* (GoStore sends `kind.rawValue`); `GoStore`, `FakeStore`, `OnboardingModelTests` stub | store | `getDeleteImpact(projectDir:kind:id:)`, `citationCountsByEvidenceGraph` | — |
| `CatalogUsedByKind` *(new)* in `CatalogMutation.swift`: `enum CatalogUsedByKind: String, CaseIterable, Sendable { case property }`, `var usageList: CatalogList` (`.property` → `.propertyUsage`) | registry | `CatalogList` | — |
| `CatalogQueryKey.Kind.usedBy` (after `.propertiesWorkspace`), `CatalogQueryKey.usedBy(project:kind: CatalogUsedByKind)` = `.init(.usedBy, project, [kind.rawValue])` *(new)* | key | `.citationCounts` | — |
| `applyHiddenPolicyOnAny(follows:where matches: @Sendable (CatalogQueryKey) -> Bool = { _ in true })` *(extended)* | refresh | `applyHiddenPolicyOnAny(follows:)` | Same precondition; returns `.revalidate { _, key in matches(key) ? nil : [] }` (D-8) |
| `PropertiesModel.usedByKey(for:)`, `PropertiesModel.usedBy(propertyID:) -> Int?` *(new)* | func | `workspaceKey(for:)`, `snapshot` | — |
| `FakeStore.usedByByKind: [CatalogUsedByKind: [String: Int]]`, `getUsedByCalls: [CatalogUsedByKind]`, `getUsedByError` *(new)* | helper | `deleteImpactByID`, `getPropertiesWorkspaceCalls`, `getPropertiesWorkspaceError` | — |
| `TestSwiftUsedByKindsAreVocabKinds` *(new)* in `api/ffi/swift_vocabulary_test.go` | test | the "catalog-wide lists" row | Its want is a subset, not an equal set; reads `swiftEnumBody(t, swiftCatalogMut, "CatalogUsedByKind")` with `listCase` |

**Builds on.** `deleteimpact` (`ParseKind`, `tableByKind`, `InboundTotals`); the `CatalogQueryRegistry` descriptor and `PlaceRegistry` spec (`add-workspace-place`); the effects registry's `Lists`.
**Deletes.** `Property.UsedBy` with `List`'s `FillUsedBy` call and `Update`'s `InboundTotal` call; proto `Property.used_by` (`reserved 7; reserved "used_by";`); `propertyProto`'s `UsedBy` line; `CatalogProperty.usedBy` and `GoStore.mapProperty`'s `usedBy:`; `CatalogVocabularyRow.usedBy` and its doc line; the `.list(.propertyUsage)` refresh on `.propertiesWorkspace`; FakeStore's two `property.usedBy` reads (the Observation group then comes only from seeded Observations); every `usedBy:` argument to `CatalogProperty` in tests.
**Next adds.** None named (the other two vocabularies are not planned, §3 Out); a kind would be one enum case.

### Reach

None — no new path into a view; a Property missing from the counts map reads 0 (D-6).

### Scale

At the map's Scale (100,000 Observations): the read is one grouped statement per edge, 5.6 ms (audit M5), run once per write that reports `property_usage` while the Properties page is shown, else once when it is next shown. An Observation write reloads no vocabulary read on the canvas, composer or Promote. A term write reloads the vocabulary (as today) and the counts if shown.

### Edges

- **Assumptions.** `derived(.evidenceGraphSnapshot)` rebuilds when an input key's revision moves; the used-by key is not an input (T-5). The refresh matches by `ownId`, so a later kind's list cannot reload the Property key (T-9).
- **Neighbors.** `property_vocabulary` and `structure` still reload `.propertiesWorkspace` (T-4); `counts` reloads neither (`countsListRecounts`, unchanged).
- **Removed inputs.** A deleted Property's entry stays until the next read, unread (rows come from the vocabulary). A deleted term or Observation reports `property_usage` (T-2).
- **Real data.** None — no table-driven rule changes.
- **Untrusted size.** `UsedByAll` refuses non-vocab kinds, so it never lists Sources or Observations.

### Schema

None — no catalog change.

### Go core

| Package | Change |
| --- | --- |
| `core/database/deleteimpact` | `UsedByAll`: `tableByKind(kind)`; not found or `Bucket != catalogmodel.BucketVocab` → `ErrInvalid`. In one read transaction, `SELECT <PK> FROM <Name>`, then `InboundTotals(tx, kind, ids)`; the reply maps `database.UUIDString(id)` → `totals[string(id)]` for each id, zeros included |
| `core/database/properties` | `List` and `Update` lose the count (Deletes) |
| `core/database/effects` | `"property_terms"`: `Lists: []List{ListPropertyVocabulary, ListPropertyUsage}`. `ListPropertyUsage` comment: "an Observation was created, deleted or moved to another Property, or a Property term was written, so the Properties page's used-by counts may have changed" |

### FFI

`api/proto/engine.proto`: the method and messages in Codebase fit; `Property` reserves 7. `handlers.GetUsedBy`: `ParseKind(req.GetKind())` (its error returned as `GetDeleteImpact` returns it), then `UsedByAll`; `counts` in map order. Regenerate with `./scripts/generate-proto.sh`; never hand-edit the generated files.

### macOS

| Building block | Component | Home | Notes |
| --- | --- | --- | --- |
| Used-by key | descriptor arm `case .usedBy` | `CatalogQueryRegistry.swift` | `.make(kind: self, whenHidden: .markStale, refreshes: CatalogUsedByKind.allCases.map { k in .applyHiddenPolicyOnAny(follows: .list(k.usageList), where: { $0.ownId == k.rawValue }) })`; load passes `CatalogUsedByKind(rawValue: key.id)`, a `preconditionFailure` when nil (the factory is the only maker). |
| Workspace key | arm `case .propertiesWorkspace` | same | `refreshes: [.followsPropertyLabels, .applyHiddenPolicyOnAny(follows: .structure)]`; comment says the counts are on `.usedBy(kind: .property)` |
| Place | `.properties` spec | `PlaceRegistry.swift` | `[.propertiesWorkspace(project:), .usedBy(project:kind: .property)]` |
| Warm | `warmWorkspaceQuery()` | `PropertiesModel.swift` | Queries both keys |
| Read | `usedByKey(for:)` as `workspaceKey(for:)`; `usedBy(propertyID:)` reads `session.queryHandle(usedByKey)?.value`, nil when no value, else `value[id] ?? 0` | same | The handle is `@Observable`, so the view re-renders as it does for `snapshot` |
| "Used on" row | existing `Text(verbatim:)` | `PropertiesView.swift` `inspectorBody` | `if let n = model.usedBy(propertyID: property.id) { Text(verbatim: L10n.Properties.usedOnCount(count: n)) … }`, same font and colour |

### Strings

None — `L10n.Properties.usedOnCount` is reused; no copy names the old scope.

## 7. Steps

**STEP-1 — Go read and term effect**
Files: `core/database/deleteimpact/impact.go`, `core/database/deleteimpact/impact_test.go`, `core/database/properties/properties.go`, `properties_delete_test.go`, `core/database/effects/registry.go`, `registry_completeness_test.go`. Skill: `add-catalog-delete`.
Do: add `UsedByAll`; remove the count from `Property`, `List`, `Update`; the `property_terms` entry and comment; T-1, T-2, T-10.
Check: `CGO_ENABLED=1 go test -tags fts5 ./core/database/...` passes.

**STEP-2 — FFI method**
Files: `api/proto/engine.proto`, `api/ffi/dispatch.go`, `api/ffi/handlers/delete_impact.go`, `delete_impact_test.go`, `subject_defs.go` (`propertyProto`), generated Go and Swift. Skill: `add-ffi-handler`.
Do: per FFI; T-3.
Check: `./scripts/generate-proto.sh` exits 0; `CGO_ENABLED=1 go test -tags fts5 ./api/...` passes.

**STEP-3 — Swift store**
Files: `CatalogMutation.swift` (`CatalogUsedByKind`), `CoreInvoke.swift`, `GenealogyStore.swift`, `GoStore.swift`, `FakeStore.swift`, `VocabularyPane.swift`, `OnboardingModelTests.swift`, `api/ffi/swift_vocabulary_test.go`. Skill: `add-swift-test`.
Do: add the enum and `getUsedBy` (GoStore maps `counts` as `citationCountsByEvidenceGraph` does); drop `CatalogVocabularyRow.usedBy`; T-11. `CatalogProperty.usedBy` stays until STEP-5.
Check: `CGO_ENABLED=1 go test -tags fts5 ./api/ffi/` passes; `xcodebuild build -project macos/Provenencia.xcodeproj -scheme Provenencia -destination 'platform=macOS' CODE_SIGNING_ALLOWED=NO` succeeds.

**STEP-4 — Keys, refresh and place**
Files: `CatalogQueryKey.swift`, `CatalogQueryRefresh.swift` (its doc names the filter), `CatalogQueryFollows.swift` (the `case list` doc too), `CatalogQueryRegistry.swift`, `PlaceRegistry.swift`, `CatalogMutation.swift` (comment), `CatalogQueryRegistryTests.swift`, `WorkspaceSessionTests.swift`, `PlaceRegistryTests.swift`. Skill: `add-workspace-place`.
Do: per macOS; point the comments at `CatalogQueryRegistryTests.swift` 1160 and 1735 at the new test name; T-4 to T-7, T-9.
Check: `xcodebuild test` (flags as STEP-3) with `-only-testing:ProvenenciaTests/CatalogQueryRegistryTests -only-testing:ProvenenciaTests/WorkspaceSessionTests -only-testing:ProvenenciaTests/PlaceRegistryTests` passes.

**STEP-5 — Inspector and the row field**
Files: `PropertiesModel.swift`, `PropertiesView.swift`, `GenealogyStore.swift`, `GoStore.swift`, `FakeStore.swift`, `PropertiesModelTests.swift` (`nameProperty`, `userProperty`), `WorkspaceSessionTests.swift` (the `CatalogProperty` near line 1880).
Do: per macOS; remove `CatalogProperty.usedBy`, `mapProperty`'s `usedBy:` and the fake's two reads (D-7); T-8. `userProperty` loses its `usedBy` parameter, so `trashIsOfferedWhenUsedBySeededOrPlugin` and `propertyUsedOnTwoObservationsShowsInboundNotice` call it without one; the latter's agreement line reads `model.usedBy(propertyID: property.id)` with `usedByByKind[.property] = [property.id: 2]`. `usedBy` on Source types and metadata fields stays.
Check: `xcodebuild test` with `-only-testing:ProvenenciaTests/PropertiesModelTests` passes.

**STEP-6 — Docs**
Files: `docs/macos-client-patterns.md` line 143 and `.agents/skills/add-workspace-place/SKILL.md` lines 114–116 each gain, after the existing text: "A count read by one page and moved by writes elsewhere gets its own key instead: `.usedBy(project:kind:)`, which follows its `CatalogUsedByKind.usageList` (the Properties page's used-by counts). The Source type and metadata field lists still carry theirs in the row." `.agents/skills/add-workspace-place/SKILL.md` line 63: "takes only `applyHiddenPolicyOnAny(follows:)`" → "takes only `applyHiddenPolicyOnAny(follows:where:)`, whose filter picks the keys a list moves (default: all)". "Reloads Observation `usedBy`" becomes "reloads the Properties page's used-by counts" in `.agents/skills/add-workspace-place/SKILL.md` line 181, `docs/catalog-deletes.md` line 106, `.cursor/rules/catalog-deletes.mdc` line 18 and `.agents/skills/add-catalog-delete/SKILL.md` line 121. Then `VERSION`, `core/version.go` and `MARKETING_VERSION` (three in `project.pbxproj`) to 0.64.0; `completed.md`, the map row, this plan.
Do: per the Definition of done.
Check: `scripts/check-pr.sh` prints `check-pr: PASS`.

Commits: one per behavior. The subject is one full imperative sentence that says what changed for the researcher, ending in a period, like the rest of `git log` ("Restore list scroll after the sort is applied."). No WIP commits.

## 8. Tests

| ID | Layer | File · test | Case: input → expected | Covers |
| --- | --- | --- | --- | --- |
| T-1 | Go | `properties_delete_test.go` `TestUsedByCountsObservationsAndTerms`, `TestUsedByCountsObservationsNotBindings` (rewritten on `UsedByAll`) | Two terms → 2; plus three Observations → 5; bound only → 0; unused present with 0; each equals `deleteimpact.UsedBy` | AC-2.5, D-2 |
| T-2 | Go | `registry_completeness_test.go` `TestPropertyUsageList` (rows added, new `wantList bool` column asserting `listsFor` contains `ListPropertyUsage` when `movesLists`) | `property_terms` create, delete, and update with `Fields: {"label": …}` → moves, holds usage; existing Observation rows keep their wants | AC-2.3, D-3 |
| T-3 | Go | `delete_impact_test.go` `TestGetUsedBy` *(new)*, `runRPC` table | Kind `nope` → error; kind `property` on a catalog with one Observation on Name → Name's count 1, every Property listed (assert by id, not order) | AC-2.5, AC-2.6 |
| T-4 | Swift | `CatalogQueryRegistryTests` `propertiesWorkspaceFollowsListsAndStructure` (rewritten), `listsAndStructureCases` (the two usage rows removed) | Workspace follows `[.list(.propertyVocabulary), .structure]`; `revalidatedKeys` for `lists: [.propertyUsage]` excludes it | AC-1.2 |
| T-5 | Swift | `CatalogQueryRegistryTests` `propertyUsageAndGraphEffectsReloadEachOnce` → `observationWriteLeavesPropertiesWorkspaceSettled` (renamed) | Graph place; `evidenceGraphs: [g1], lists: [.propertyUsage]` → graph fetching; workspace not fetching, not stale; `getPropertiesWorkspaceCalls == baseline` after `settleWrites` | AC-1.1 |
| T-6 | Swift | `WorkspaceSessionTests` `applySavedCitationInvalidatesPropertiesUsedBy` → `propertyUsageReloadsTheUsedByKey` (renamed); `eachReadFollowsOnlyWhatFeedsIt` (line 1802 → `!properties.isFetching`) | Seed `["prop-name": 2]`, store → 1, apply `property_usage` → 1, `getUsedByCalls == [.property, .property]`; hidden key → stale, no call | AC-2.1, AC-2.2 |
| T-7 | Swift | `PlaceRegistryTests` (`.properties` case) | `.properties` keys are the workspace and `.usedBy(kind: .property)`; the other places unchanged | D-5 |
| T-8 | Swift | `PropertiesModelTests` `usedByReadsTheUsedByKey` *(new)* | No value → nil; `["p1": 3]` → 3; id absent → 0 | AC-2.4, D-6 |
| T-9 | Swift | `CatalogQueryRegistryTests` `usedByRefreshMatchesItsKind` *(new)* | With `.usedBy(kind: .property)` warm, `revalidatedKeys` for `lists: [.propertyUsage]` → the key; for `lists: [.sourceTypeUsage]` → empty | D-2 |
| T-11 | Go | `api/ffi/swift_vocabulary_test.go` `TestSwiftUsedByKindsAreVocabKinds` *(new)* | Each `CatalogUsedByKind` raw value parses with `deleteimpact.ParseKind` and its table's `Bucket == BucketVocab`; today `property` | D-2 |
| T-10 | Go | `core/database/deleteimpact/impact_test.go` `TestUsedByAll` *(new)*, table | `KindProperty` → every Property; `KindSource` → `ErrInvalid` | AC-2.6 |

Must stay green: everything `scripts/check-pr.sh` runs. Most likely to break: `CitationComposerModelTests`, `EvidenceGraphModelTests` (they build `CatalogProperty`), `PropertiesModelTests` delete tests.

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
- [ ] Version bump: minor to 0.64.0 (VERSION, core/version.go, MARKETING_VERSION together)
- [ ] This plan: Status → Landed in #N (date); a Landed note lists every difference from the plan
- [ ] deployment-plan.md: map row status; completed.md: one short paragraph of what shipped
- [ ] Brief moved to design/archive/ and design/README.md updated (if gated)
- [ ] Domain doc updated if a rule in docs/*.md changed: docs/macos-client-patterns.md, docs/catalog-deletes.md (STEP-6)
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
| S18-10 lands first and edits the place specs | Only the `.properties` spec changes here |

**Stop and report if:**

- `deleteimpact.InboundTotals` for `KindProperty` counts anything other than Observations and terms.
- A reader of `CatalogProperty.usedBy` or `CatalogVocabularyRow.usedBy` exists outside the files in §4.
- `METHOD_GET_USED_BY = 130` is taken on `main`.
- `protoc`, `protoc-gen-go`, `protoc-gen-swift` or `xcodebuild` is missing where you work.
- T-5 fails with the `.list(.propertyUsage)` refresh removed.

## 12. Open questions

None.

## 13. PR

**Title:** S18-11 — Property usage counts are their own key
**Body:** objective in one sentence; what shipped against each US; AC evidence; deviations from the plan; manual check; `Plan: docs/deployment-plan/spike-18/prs/S18-11-property-usage-key.md`.
