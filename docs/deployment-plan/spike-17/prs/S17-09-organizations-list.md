# S17-09 — Organizations list

**Status:** Landed in [#1135](https://github.com/Jake-Robins-Studios/provenencia/pull/1135) (2026-12-03)
**Landed:** The version went 0.69.0 → 0.70.0. `CatalogConclusionSummary` is `Identifiable` (FakeStore filters by id) and each Swift `map…Summary` reads `list_key`; `listKeyProto` returns nil for a row no list read keyed. Go tests read lists through `conclusionsummariestest.ListOf`; "no ids" on `List` lists every row, so the old no-ids-reads-nothing assertion went. `catalog-caches.md`, `swift-tests.mdc` and the `add-audit-scope` skill named the retired functions and were reworded. Otherwise the code matches the plan.
**Spike / slice:** Spike 17 · Slice 4 — Organizations as Conclusions
**Map row:** [`../deployment-plan.md`](../deployment-plan.md#pr-map)
**Brief:** [S17-D5](../design/archive/S17-D5-organizations-list.md) (Organizations list and sidebar entry)
**Board:** the Organizations list board [L4zFfXCqrjspxaHvfbiR5k](https://claude.ai/artifact/L4zFfXCqrjspxaHvfbiR5k), frames `ol-1a`, `ol-1b`, `ol-2`, `ol-3`, and `ol-4` (the header while refreshing) (agreed 2026-12-03). The implementer runs locally and opens it
**Depends on:** S17-08 ([plan](S17-08-organization-page.md); this PR is stacked on its branch), S17-D5
**Blocks:** —
**Branch:** `s17-09-organizations-list`, from `s17-08-organization-page`; its PR targets that branch and retargets `main` when S17-08 merges (user, 2026-12-03)
**Version bump:** minor — a new list and sidebar destination, and one list RPC in place of three ([`docs/versioning.md`](../../../versioning.md)); the next minor after S17-08's (0.68.0 → 0.69.0 at planning)
**Skills to load:** [`add-workspace-place`](../../../../.agents/skills/add-workspace-place/SKILL.md), [`add-workspace-location`](../../../../.agents/skills/add-workspace-location/SKILL.md), [`add-ffi-handler`](../../../../.agents/skills/add-ffi-handler/SKILL.md), [`use-catalog-session`](../../../../.agents/skills/use-catalog-session/SKILL.md), [`add-ui-component`](../../../../.agents/skills/add-ui-component/SKILL.md), [`add-localized-string`](../../../../.agents/skills/add-localized-string/SKILL.md), [`add-swift-test`](../../../../.agents/skills/add-swift-test/SKILL.md)
**Rules that bind:** `.cursor/rules/go-tests.mdc`, `.cursor/rules/macos-client.mdc`, `.cursor/rules/macos-l10n.mdc`, `.cursor/rules/swift-tests.mdc`
**Context:** working rule "Organization is a fourth primary kind, and kinds are data" ([map](../deployment-plan.md#kinds-and-vocabulary)); S17-08's plan, whose new names this plan builds on
**Planned:** 2026-12-03 against `main` @ `bc9677a` plus S17-08's plan; the implementer compares with S17-08's branch and its **Landed** note
**Review:** [`S17-09-organizations-list.review.md`](S17-09-organizations-list.review.md): Fits with changes — Ready with changes (two rounds)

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

The researcher finds every promoted organization in one place: an **Organizations** row in the sidebar's Conclude group, with its count, opens the fourth Conclude list, one row per organization with its mark, title, type and ref, in title order (S17-D5). A row opens the Organization page S17-08 added, and a newly promoted organization appears without a reload.

The four Conclude lists read their rows through one call, `ListConclusionSummaries`, by kind, so this list, and the next kind's, adds no RPC, handler, store method or cache entry of its own (user, 2026-12-03).

**Why now.** It finishes slice 4's list half and closes S17-08's section-root gap: the page's "Organizations" crumb and a gone page's fallback land on this list.

**What stays.** The shared Conclusion list page, the Persons, Events and Places lists as the researcher sees them, the sidebar's other rows, the Organization page. Search (S17-10).

## 2. User stories

**US-1.** As a researcher, when I open Organizations in the sidebar, I see every organization I promoted so that I can open one.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-1.1 | Promoted: "Smith" (household; names Smith, Smith family), "Royal Air Force" (military), a label-only "the Brown household" (household), one with nothing (`ORG-7QW3E`) | Sidebar Conclude: Persons, Events, Places, Organizations 4. The list, in order: "Royal Air Force", "Smith" +1, "the Brown household" (italic), `ORG-7QW3E`; second lines Military, Household, Household, none |
| AC-1.2 | Header meta with 4 rows, and with 1 | "4 organizations · by name", "1 organization · by name"; while a stale list reloads, "4 organizations · by name · refreshing" |
| AC-1.3 | Click the Smith row | The Organization page opens; Back returns to the list with Smith selected |
| AC-1.4 | No organizations | The empty state "No organizations yet" with OL-4's message |
| AC-1.5 | On the Organization page, click the "Organizations" crumb | The list opens |
| AC-1.6 | With the list open, a household is promoted on a graph | Its row appears where its title falls, and the count goes up, without a reload |
| AC-1.7 | The Persons, Events and Places lists, before and after | The same rows, order, meta and merges (their existing tests) |

**US-2.** As the engine, I list any Conclude kind through one call, so that a kind's list is a table entry.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-2.1 | `ListConclusionSummaries` kind `organization`, no ids | Every unmerged organization, in `keptNamesListKey` order, each the `organization` case with `list_key` and `updated_*` |
| AC-2.2 | The same with one organization's id and an unknown id | That organization's row only |
| AC-2.3 | Kind `person`, `event` or `place` | The rows `ListPersonSummaries`, `ListEventSummaries`, `ListPlaceSummaries` returned, as `ConclusionSummary` cases |
| AC-2.4 | Kind `widget` | `internal.unknown` (`ErrUnknownKind`) |
| AC-2.5 | At 2,000 households, a write touching organizations | The merged list equals a reload, within `ceilingListRowsOfWrite` |

## 3. Scope

| In | Covered by |
| --- | --- |
| One list read per kind in `readerByKind`; `conclusionsummaries.List` | STEP-1, AC-2.1 – AC-2.3 |
| The list-merge test over every listed kind, at Scale | STEP-1, AC-2.5 |
| `ListConclusionSummaries` in place of the three list RPCs | STEP-2, AC-2.1 – AC-2.4 |
| One store method and one registry entry factory; the four list keys | STEP-3, AC-1.6, AC-1.7 |
| The Organizations list (OL-2 – OL-6, OL-W1) | STEP-4, AC-1.1, AC-1.2, AC-1.4 |
| List place and destination; the section root resolves | STEP-5, AC-1.3, AC-1.5 |
| The sidebar row (OL-1) | STEP-6, AC-1.1 |
| Docs | STEP-7 |

| Out | Home |
| --- | --- |
| Search, filters, grouping by type, a type column | S17-10 (search); not planned (the rest) |
| Create from the list | not planned |
| Members or affiliations in a row | [organizations-later](../../../ideas/organizations-later.md), S17-11 |
| One query key case for every kind (`conclusionList(kind)`) | not planned: the four cases are one line each over D-4's factory |

## 4. Current state

Rows marked *(S17-08)* exist once S17-08 lands; this plan names them as S17-08's plan does.

| Area | Where | Today |
| --- | --- | --- |
| List reads | `core/database/conclusionsummaries/compose.go` `ListPersons`, `ListPersonsOf`, `finishPersonList` (loads the name profile), the same trio for Events and Places, `handleActivity`; `kindReader`, `readerByKind`, `readerOf` *(S17-08)* | Three copies differing in row type and key |
| Organization reader | `organizations.go` `organizations`, `OrganizationsByIDs`; `keptNamesListKey` *(S17-08)* | No list read |
| List RPCs | `api/ffi/handlers/conclusion_summaries.go` `ListPersonSummaries`, `ListEventSummaries`, `ListPlaceSummaries` (same body), `summaryByKind` (`wire`), `picturePaths`, `listKeyProto`; `api/ffi/dispatch.go` three cases; `api/proto/engine.proto` `METHOD_LIST_PERSON_SUMMARIES = 87`, `…EVENT… = 91`, `…PLACE… = 93`, three request and response pairs; the last method is `METHOD_SET_RESEARCH_LABEL = 131` | Three copies |
| Store | `macos/App/Platform/GenealogyStore.swift`, `GoStore.swift`, `CoreInvoke.swift`, `FakeStore.swift`: `listPersonSummaries`, `listEventSummaries`, `listPlaceSummaries`, `seeded…Summaries`, `list…SummariesEntityIDs` | Three copies |
| Query | `macos/App/Features/Workspace/Session/CatalogQueryKey.swift` `personsList`, `eventsList`, `placesList`; `CatalogQueryRegistry.swift` their three entries (lines ~508–551, same block); `CatalogListMerge.swift` `CatalogListRow`; `CatalogLastUpdated.swift` `CatalogLastUpdatedRow` conformances | Three copies |
| Counts | `api/ffi/handlers/workspace_counts.go`; `macos/App/Features/Catalog/CatalogCounts.swift` `badge(for:)` | Send and hold `organizations` *(S17-08)* |
| Places | `macos/App/Features/Workspace/Session/PlaceID.swift`, `WorkspacePresentationID.swift`, `PlaceRegistry.swift` (`.placesList` spec); `macos/App/Features/Workspace/WorkspaceDestinationHost.swift`; `.organizationDetail` *(S17-08)* | The `organizations` root draws the Sources list |
| List page | `macos/App/Features/Conclusions/ConclusionListPage.swift` `ConclusionListKind` (`refreshingMeta` per kind); `PlacesListView.swift` `PlacesList`, `PlaceChainLine`; `ConclusionListRow.swift` (comment names three lists) | The list to configure |
| Display | `macos/App/Platform/KeptNames.swift`, `OrganizationTypeDisplay.swift`, `WorkspaceSection.primaryKind` *(S17-08; (new) at this base)* | — |
| Sidebar | `macos/App/Features/Workspace/WorkspaceSidebarSections.swift` `make(counts:)` (Conclude `[.persons, .events, .places]`) | No Organizations row |
| Copy | `macos/App/Platform/L10n.swift` `placeCount`, `placeCountRefreshing`, `personCountRefreshing`, `eventCountRefreshing` (each "%@ · refreshing"), `placesEmptyTitle`, `placesEmptyMessage`, `placeRowAccessibility`; `Localizable.xcstrings` `workspace.places.count` (plural one/other) | Per kind |
| Tests | `core/database/promotealign/listmerge_test.go` `lists` (a field per kind), `readLists`, `readListsOf`, `merged`, `listWrites`, `TestListMergeMatchesReload` (fails when the filtered reads return no row), `BenchmarkListRowsOfWrite`; `perf_test.go` `newLargeFixtureWith`, `largeOptions.Households`; `api/ffi/handlers/conclusion_summaries_test.go` `TestListPersonSummaries`, `TestListEventSummaries`, `TestListPlaceSummaries`; `macos/ProvenenciaTests/WorkspaceSessionTests.swift` `hiddenListsMergeTouchedRows`; `PlacesListTests.swift`; `WorkspaceSidebarSectionsTests.swift` (`organizationsCountIsReadButNotListed` *(S17-08)*); `WorkspaceDestinationHostTests.swift` (`known.count == 16` *(S17-08)*, `conclusionPresentationsHaveOwnKinds`); `PlaceRegistryTests.swift` `registryCoversAllPlaceIDs` | Per kind |

**Precedent.** The Places list (S9-26) is the view: `PlacesList: ConclusionListKind`, `PlacesListTests`. S17-01 ([#1073](https://github.com/Jake-Robins-Studios/provenencia/pull/1073)) is the shape of the refactor: per-kind code becomes a table keyed by kind, guarded by `vocabkeytest`.

## 5. Decisions

| ID | Decision | Why | Rejected |
| --- | --- | --- | --- |
| D-1 | `kindReader` gains `list func(c *database.Catalog, ids [][]byte) ([]Row, error)` (no ids: the whole list), built by `listOf[H]` *(new)* from the kind's all and by-ids reads, a keyer `func(c *database.Catalog) (func(H) ListKey, error)` (Person's loads the name profile once, as `finishPersonList`; the others return their key function: name Organization's `organizationListKey` beside `placeListKey` and have `sortOrganizations` read it, from S17-08 review nit MNT-5) and a setter of `ListKey` and `Updated`. `Row` gains `RowListKey() ListKey` *(new)*, on each summary. `conclusionsummaries.List(c, kind, ids) ([]Row, error)` *(new)* reads it; an unknown kind is `ErrUnknownKind = apperr.New(apperr.CodeInternalUnknown, apperr.KindInternal)` *(new)*: Swift sends a typed `EvidencePrimaryKind`, so it is a programming error | One list read per kind, in the kind table | Three exported functions per kind |
| D-2 | One RPC, `ListConclusionSummaries {project_dir, kind, entity_ids}` → `repeated ConclusionSummary summaries`, `METHOD_LIST_CONCLUSION_SUMMARIES = 132`; the three list RPCs, their messages and dispatch cases are deleted and their numbers and names `reserved` (user, 2026-12-03) | A kind's list is a table entry | A fourth list RPC |
| D-3 | Each kind's `*SummaryProto` sets `list_key` when the row's `ListKey.Ref` is set, so `summaryByKind.wire` serves lists and details; the handler is `withProjectCatalog`, `parseIDs`, `List`, `picturePaths(c, rows, Row.LeadPicture)`, `wire` | The list fields ride the kind's message; `updated_*` already do | A list-only wire per kind |
| D-4 | Swift has one `GenealogyStore.listConclusionSummaries(projectDir:kind:entityIDs:) -> [CatalogConclusionSummary]` and one registry factory, `CatalogQueryDescriptor.conclusionList(kind: CatalogQueryKey.Kind, row: Row.Type, primaryKind: EvidencePrimaryKind)` *(new)*, called as `.conclusionList(kind: self, row: CatalogPersonSummary.self, primaryKind: .person)` and sending `primaryKind.rawValue`, holding the `.lastUpdated` patch, the `.mergedRows` refresh on `.touchedHandles`, `.followsPropertyLabels` and the load. `Row: CatalogConclusionRow` *(new)*: `CatalogListRow & CatalogLastUpdatedRow & Equatable` with `init?(_ summary: CatalogConclusionSummary)`. The four list keys stay cases, each one factory call | One store call and one entry shape; the key cases keep history and warming as they are | One key case with an associated kind — wider than the lists |
| D-5 | The row's second line is `OrganizationTypeDisplay.line` *(S17-08)*, not italic, omitted when ""; `PlaceChainLine` becomes `ConclusionListTextLine(text:italic:)` *(new)*, read by both lists | Brief OL-3; one list text line, as S17-08's `ConclusionDetailTextLine` | `OrganizationTypeLine`, a copy |
| D-6 | `extraCount` is `KeptNames.extraCount(names)` *(S17-08)* | One +N rule for names-titled kinds | Its own count |
| D-7 | Count meta is a plural ("1 organization · by name" / "%lld organizations · by name") as `workspace.places.count`; refreshing meta is one `L10n.Workspace.listCountRefreshing(_ countText:)` *(new)* read by a default `refreshingMeta` in a `ConclusionListKind` extension, and the three per-kind refreshing keys are deleted | The three keys are the same English over the count text | A fourth "%@ · refreshing" key |
| D-8 | The sidebar's Conclude rows are `WorkspaceSection.allCases.filter { $0.primaryKind != nil }`, in declaration order; the row's glyph is S17-08's descriptor glyph | Kinds are data (S17-08 D-12) | A hand list with a fourth entry |
| D-9 | The list-merge test reads a table: `lists` is a map by kind of `[conclusionsummaries.Row]`, `readLists`, `readListsOf`, `merged`, the reload comparison and `BenchmarkListRowsOfWrite`'s per-kind metric loop over `conclusionsummariestest.Kinds` through `List`; the fixture is `newLargeFixtureWith(t, 4000, largeOptions{Households: 2000})`; `listWrites` adds "W6 promote a household" | Adding a kind is no test edit; the map's Scale (2,000 organizations) on the existing test | A fourth field and block per kind |
| D-10 | Wide is the shared list page's: it fills the pane at every width (S16-67); OL-W1 says so | `macos-client-patterns.md` § 9 | Centering one list |

**Rules this plan bends.** None.

## 6. Design

### Codebase fit

| New *(this PR adds)* | Kind | Closest existing | Why not reuse or extend it |
| --- | --- | --- | --- |
| `kindReader.list`, `listOf`, `List`, `ErrUnknownKind` *(new)* in `compose.go` | func | `ListPersons` / `ListPersonsOf` / `finishPersonList` and the Event and Place trios | D-1; replaces them |
| `ListConclusionSummariesRequest`/`Response`, `METHOD_LIST_CONCLUSION_SUMMARIES = 132` *(new)*; `handlers.ListConclusionSummaries`, `ffi.MethodListConclusionSummaries` *(new)* | proto / FFI | the three list RPCs | D-2; replaces them |
| `GenealogyStore.listConclusionSummaries`, `CoreMethod.listConclusionSummaries` *(new)*, with `GoStore` and `FakeStore`: `seededConclusionSummaries: [EvidencePrimaryKind: [CatalogConclusionSummary]]` (with no person rows seeded, persons still compose from memberships as `personSummaries()` does), `listConclusionSummariesError: [EvidencePrimaryKind: Error]`, `listConclusionSummariesCalls: [(kind: EvidencePrimaryKind, ids: [String]?)]` | func | the three per kind; `listPersonSummariesError` | D-4; replaces them |
| `conclusionsummariestest.ListOf[H](t, c, kind, ids) []H` *(new)* | test helper | `typedRows` (unexported) | External tests read typed rows from `List` |
| `CatalogConclusionRow`, `CatalogQueryDescriptor.conclusionList` *(new)*; `CatalogQueryKey.Kind.organizationsList`, `organizationsList(project:)` *(new)* | protocol / func / key | the three registry entries | D-4 |
| `extension CatalogOrganizationSummary: CatalogConclusionRow` *(new)* in `CatalogListMerge.swift` | conformance | `CatalogPlaceSummary`'s `CatalogListRow` and `CatalogLastUpdatedRow` | — |
| `PlaceID.organizationsList`, `WorkspacePresentationID.organizationsList` *(new)* | case | `.placesList` | Registry |
| `OrganizationsListView`, `OrganizationsList: ConclusionListKind` *(new)* in `macos/App/Features/Conclusions/OrganizationsListView.swift` *(new)* | view | `PlacesListView`, `PlacesList` | A configuration of the shared page |
| `ConclusionListTextLine` *(new)* in `ConclusionListRow.swift` | view | `PlaceChainLine` (renamed) | D-5 |
| `L10n.Workspace.listCountRefreshing` *(new)*, organization keys (Strings) | key | `placeCountRefreshing` and kin | D-7 |
| `OrganizationsListTests` *(new)* | test | `PlacesListTests` | — |

**Builds on.** S17-08's `OrganizationSummary`, `readerOf`, `keptNamesListKey`, `organizationSummaryProto`, `CatalogOrganizationSummary`, `KeptNames`, `OrganizationTypeDisplay`, `WorkspaceSection.primaryKind`; the shared `ConclusionListPage`, `CatalogListRow.mergeSorted`, `.mergedRows`.
**Deletes.** `ListPersons`, `ListPersonsOf`, `finishPersonList` and the Event and Place trios; `ListPersonSummaries`, `ListEventSummaries`, `ListPlaceSummaries` (handlers, dispatch cases, `Method` values, messages, `CoreMethod` cases, store methods, FakeStore fields, Go tests folded into T-3); the three registry entry bodies; `PlaceChainLine`; `L10n.Workspace.personCountRefreshing`, `eventCountRefreshing`, `placeCountRefreshing` and each kind's `refreshingMeta`; `WorkspaceSidebarSections`' hand list of Conclude rows; S17-08's `organizationsCountIsReadButNotListed` (T-7 replaces it).
**Next adds.** A fifth kind's list is a `readerByKind` list entry, a `wire` arm, a key case with its factory call and a `ConclusionListKind`. A type filter reads the row's `type`.

### Reach

| New path or state | Destination | Checked: resets on the new id · handles a missing referent · shows the state |
| --- | --- | --- |
| Sidebar row and crumb → `organizations` root | `OrganizationsListView` (list place) | `viewIdentity` nil, as list roots; empty state (AC-1.4) |
| Saved history entries for the root made while S17-08 stood alone | The list place | Resolve to the list |
| A row of a handle merged meanwhile | `mergedRows` drops ids Go no longer returns | As Places |
| The Persons, Events and Places lists through the new RPC | Their list pages | Their existing tests (AC-1.7) |

### Scale

At the map's Scale (2,000 organizations): the whole list reads one node and two kept-value sets per row (S17-08 Scale) plus `handleActivity` per row, as `ListPlaces` does. A write re-reads only its touched handles, and the merge is one pass (`mergeSorted`). D-9 measures both; `ceilingListRowsOfWrite` (30 ms) now covers four filtered reads. The other lists keep their cost: the call reads the same rows through `readerByKind`, and `wire` wraps each in its oneof case.

### Edges

- **Assumptions.** D-9's merge reads `Row.RowListKey()`. `mergeSorted` needs Go's order and `listKey` to agree: both come from the kind's list key (T-1, T-2). `CatalogConclusionRow.init?` returns nil for another kind's case, so a mislabelled response row is dropped, not mixed in (T-4).
- **Neighbors.** A label-titled row sorts by its label among named rows ("the Brown household" under t); a ref-titled row sorts last (AC-1.1, T-1).
- **Removed inputs.** A merged organization leaves the list on its write's re-read (T-2).
- **Real data.** None — no table-driven rule.
- **Untrusted size.** The list is bounded by the catalog's handles of the kind, as before.

### Schema

None — no catalog change.

### FFI

`api/proto/engine.proto`:

```proto
// ListConclusionSummaries lists one primary kind's handles, in list order.
message ListConclusionSummariesRequest {
  string project_dir = 1;
  string kind = 2;                 // vocabkey primary kind: person, event, place, organization
  repeated string entity_ids = 3;  // as the retired List*Summaries: empty lists every row
}
message ListConclusionSummariesResponse {
  repeated ConclusionSummary summaries = 1;
}
// Method: METHOD_LIST_CONCLUSION_SUMMARIES = 132; reserved 87, 91, 93 and their names.
```

Regenerate with `./scripts/generate-proto.sh`.

### macOS

| Building block | Component | Home | Notes |
| --- | --- | --- | --- |
| List | `ConclusionListPage<OrganizationsList>` | `OrganizationsListView.swift` *(new)* | `primaryKind = .organization` (S17-08's fix round gave `ConclusionListKind` a `primaryKind` from which `title` and `mark` default: declare neither); `identifierRoot "organizations"`; `thumbnailRelPath` ""; `titleSource` via `ConclusionSummaryDisplay.titleSource(.organization(row))`, which reads S17-08's `ConclusionSummaryDisplay.titleSource(_:entity:names:)`; `location` `.organizationDetail(entityId:ref:title:)` |
| Second line | `ConclusionListTextLine(text:italic: false)` | `ConclusionListRow.swift` | D-5 |
| Place | `PlaceRegistry` spec | `PlaceRegistry.swift` | As `.placesList`: `section == .organizations && entityId == nil`, `[.organizationsList(project:)]`, `viewIdentity` nil |
| Destination | `WorkspaceDestinationHost` | same | `.organizationsList` mounts `OrganizationsListView`, identifier `workspace.destination.organizations`; `destinationKind` maps both organization presentations to `.organizations` |
| Query | `CatalogQueryRegistry` | same | D-4, four one-line entries |
| Sidebar | `WorkspaceSidebarSections.make` | same | D-8 |

States: the list page's. Wide: D-10. Accessibility: `accessibilityLabel` per row (Strings).

### Strings

L10n keys *(new)*, under `L10n.Workspace`:

| Key | Symbol | English |
| --- | --- | --- |
| `workspace.organizations.count` | `organizationCount(_:)` | plural: one "1 organization · by name", other "%lld organizations · by name" |
| `workspace.list.countRefreshing` | `listCountRefreshing(_ countText:)` | %@ · refreshing |
| `workspace.organizations.emptyTitle` | `organizationsEmptyTitle` | No organizations yet |
| `workspace.organizations.emptyMessage` | `organizationsEmptyMessage` | An Organization is created when you promote an organization subject from a card on an Evidence graph. Promoted organizations appear here, by name. |
| `workspace.organizations.rowAccessibility…` | `organizationRowAccessibility(title:extra:type:ref:)` | Four forms as `placeRowAccessibility`: "%1$@, and %#@extra@, %3$@, %4$@", "%1$@, and %#@extra@, %3$@", "%1$@, %2$@, %3$@", "%1$@, %2$@"; keys `…ExtraTyped`, `…Extra`, `…Typed`, plain; `extra` is a plural substitution (one "%arg other name", other "%arg other names") in the two that carry it |

Deleted: `workspace.persons.countRefreshing`, `workspace.events.countRefreshing`, `workspace.places.countRefreshing` (D-7).

## 7. Steps

**STEP-1 — One list read per kind, and the merge test over every kind**
Files: `core/database/conclusionsummaries/compose.go`, `organizations.go`, `conclusionsummaries_test.go`, `export_test.go` (`List…QueryCount`), `inputs_test.go` (`TestListsRecordNoInputs`), `placechains_test.go`, `placeentries_test.go`, `core/database/conclusionsummaries/conclusionsummariestest/inputs.go`; `core/database/deleteimpact/conclusion_release_test.go`; `core/database/promotealign/listmerge_test.go`, `bench_test.go`.
Do: D-1, moving Person, Event and Place onto `list` with their tests green before Organization joins; D-9, with the "no row" guard summed over the map. T-1, T-2.
Check: `CGO_ENABLED=1 go test -tags fts5 ./core/...` passes; `CGO_ENABLED=1 go test -tags fts5 -v -run TestListMergeMatchesReload ./core/database/promotealign/` gives W6's filtered read time.

**STEP-2 — One list RPC**
Files: `api/proto/engine.proto`, generated code, `api/ffi/handlers/conclusion_summaries.go`, `conclusion_summaries_test.go`, `search_catalog_test.go`, `api/ffi/dispatch.go`. Skills: `add-ffi-handler`, `use-catalog-session`.
Do: D-2, D-3. Swift still calls the retired methods until STEP-3: land STEP-2 and STEP-3 in one commit. T-3.
Check: `./scripts/generate-proto.sh`; `CGO_ENABLED=1 go test -tags fts5 ./...` passes.

**STEP-3 — Store and registry**
Files: `GenealogyStore.swift`, `GoStore.swift`, `CoreInvoke.swift`, `FakeStore.swift`, `CatalogQueryKey.swift`, `CatalogQueryRegistry.swift`, `CatalogListMerge.swift`, `CatalogLastUpdated.swift`, `macos/ProvenenciaTests/WorkspaceSessionTests.swift` and `CatalogQueryRegistryTests.swift` (the tests that seed or read the retired store members). Skill: `add-workspace-place`.
Do: D-4, Persons, Events and Places first (their list tests and `hiddenListsMergeTouchedRows` green), then `organizationsList`. T-4.
Check: `xcodebuild test` passes.

**STEP-4 — The list**
Files: `OrganizationsListView.swift` *(new)*, `PlacesListView.swift`, `ConclusionListRow.swift`, `ConclusionListPage.swift`, `PersonsListView.swift`, `EventsListView.swift`, `L10n.swift`, `Localizable.xcstrings`, `macos/ProvenenciaTests/OrganizationsListTests.swift` *(new)*, `PlacesListTests.swift`, `PersonsListTests.swift`. Skills: `add-ui-component`, `add-localized-string`.
Do: the List and Second line rows, D-5 – D-7, the Strings. T-6.
Check: `xcodebuild test` passes; `PlacesListTests` and `PersonsListTests` pass `…List.refreshingMeta` for the deleted keys, with their expected strings unchanged.

**STEP-5 — List place and destination**
Files: `PlaceID.swift`, `WorkspacePresentationID.swift`, `PlaceRegistry.swift`, `WorkspaceDestinationHost.swift`, `PlaceRegistryTests.swift`, `WorkspaceDestinationHostTests.swift`. Skills: `add-workspace-place`, `add-workspace-location`.
Do: the Place and Destination rows; `known.count` 17; `conclusionPresentationsHaveOwnKinds` names `.organizationsList`; `registryCoversAllPlaceIDs` gains the case. T-5.
Check: `xcodebuild test` passes; manual check steps 1–2 against the board.

**STEP-6 — Sidebar row**
Files: `WorkspaceSidebarSections.swift`, `WorkspaceSidebarSectionsTests.swift`.
Do: D-8; delete `organizationsCountIsReadButNotListed`. T-7.
Check: `xcodebuild test` passes.

**STEP-7 — Docs**
Files: `docs/deployment-plan/spike-17/completed.md`, `deployment-plan.md` (map row), this plan (status), `design/S17-D5-organizations-list.md` → `design/archive/`, `design/README.md`; `docs/macos-client-patterns.md` (lines ~89, 101, 103, 287, 303: "the Conclusion lists" for "the Persons, Events and Places lists", and the list RPC), `docs/audit-revision-history.md` (~335: "the Conclusion lists"); the `ConclusionListRow.swift` and `ConclusionListPage.swift` (~38) comments.
Do: per the Definition of done; word the lists without counting kinds.
Check: `python3 scripts/check-plan-docs.py` on the changed docs reports no errors.

Commits: one per behavior. The subject is one full imperative sentence that says what changed for the researcher, ending in a period, like the rest of `git log` ("Restore list scroll after the sort is applied."). No WIP commits.

## 8. Tests

| ID | Layer | File · test | Case: input → expected | Covers |
| --- | --- | --- | --- | --- |
| T-1 | Go | `core/database/conclusionsummaries/conclusionsummaries_test.go` `TestListConclusionKinds` *(new)* | `f.organization` *(S17-08)*: "Smith" household, "Royal Air Force" military; a handle labelled "the Brown household" and a bare one (`canonicalentities.Create`, as `TestRowsReportTitleSource`) → `List(c, organization, nil)` order Royal Air Force, Smith, the Brown household, bare; each `ListKey` set, `Updated.Revision` > 0 on the promoted ones; with Smith's id and an unknown id → Smith only, same `ListKey`; `List(c, "widget", nil)` → `ErrUnknownKind`; for each Built kind, `List` with no ids equals the rows the retired `List…` gave (the existing list tests, moved onto `List`) | AC-2.1, AC-2.2, AC-2.3, AC-2.4, D-1 |
| T-2 | Go | `core/database/promotealign/listmerge_test.go` `TestListMergeMatchesReload` (table) | 4,000 persons, 2,000 households; W1–W6 → every kind's merged list equals a reload; filtered reads within `ceilingListRowsOfWrite` | AC-2.5, D-9 |
| T-3 | Go | `api/ffi/handlers/conclusion_summaries_test.go` `TestListConclusionSummaries` *(new; the three list tests fold into its table)* | Per kind: empty catalog → empty; one cited handle → one row of its case with `list_key` and `updated_revision`; ids filter; kind `widget` → `internal.unknown` | AC-2.1, AC-2.2, AC-2.3, AC-2.4, D-2, D-3 |
| T-4 | Swift | `macos/ProvenenciaTests/WorkspaceSessionTests.swift` `hiddenListsMergeTouchedRows` (extended to organizations) and `conclusionRowDropsOtherKinds` *(new)* | FakeStore with two organizations, the list loaded; a write touches a third → the cached list holds three in key order, and `listConclusionSummariesCalls` last names kind organization and the id; `CatalogOrganizationSummary(.place(…))` → nil | AC-1.6, AC-1.7, D-4 |
| T-5 | Swift | `macos/ProvenenciaTests/PlaceRegistryTests.swift` `organizationsRootResolvesTheList` *(new)* | `.sectionRoot(.organizations)` → place `.organizationsList`, keys `[.organizationsList(project:)]`, identity nil; `destinationKind(.organizationsList)` `.organizations` | AC-1.5 |
| T-6 | Swift | `OrganizationsListTests` `headerMetaCountsAndShowsRefreshing`, `rowShowsTypeAndExtra`, `rowAccessibilityNamesExtraAndType`, `rowOpensTheOrganizationPage`, `emptyListShowsTheEmptyState` *(new)* | Meta "4 organizations · by name", "1 organization · by name", "… · refreshing"; Smith with two names and household → +1, line "Household"; no type → no line; label "Smith, and 1 other name, Household, ORG-1"; location `.organizationDetail`; empty read → `.empty` | AC-1.1, AC-1.2, AC-1.3, AC-1.4, D-5 – D-7 |
| T-7 | Swift | `macos/ProvenenciaTests/WorkspaceSidebarSectionsTests.swift` `destinationsAreTopLevelRowsInOrder`, `sidebarRowsCarryTheSectionGlyph` (updated) | Conclude ids persons, events, places, organizations; the organizations row carries its count and `.mark(.subjectOrganization)` | AC-1.1, D-8 |

Must stay green: everything `scripts/check-pr.sh` runs, the Persons, Events and Places list tests above all (AC-1.7). Most likely to break: Swift tests that seed `seededPlaceSummaries` and kin, `TestSwiftVocabularyMatchesGo`.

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
- [ ] Domain docs: STEP-7's lines in macos-client-patterns.md and audit-revision-history.md
- [ ] PR description: what shipped, AC evidence, T-2's W6 filtered read time, deviations, manual check
```

## 10. Manual check

1. On the dogfood project with the 1901 and 1911 households and an Air Force organization promoted: the sidebar shows Organizations with its count under Places. Open it: the rows, their types and order match the board at Regular and Wide (AC-1.1, AC-1.2).
2. Click Smith: its page opens; Back returns with Smith selected (AC-1.3). On the page, click the "Organizations" crumb: the list (AC-1.5).
3. With the list open, promote a new household on a graph, then return to the list: the new row is there and the count went up, with no reload (AC-1.6).
4. Open Persons, Events and Places: each shows its rows and meta as before; promote a person and see the Persons list merge it (AC-1.7).
5. On a new catalog with no organizations: the empty state (AC-1.4).

## 11. Risks and stop conditions

| Risk | Mitigation |
| --- | --- |
| S17-08 landed names that differ from its plan | Read its **Landed** note first; a renamed symbol keeps this plan's behavior |
| The three lists change while moving onto the one call | STEP-1 and STEP-3 move them first, with their tests green, before Organization joins |
| The 2,000-household fixture slows the list-merge test | It already runs at 4,000 persons; households are one more bulk write |

**Stop and report if:**

- S17-08 has not landed `readerOf`, `keptNamesListKey`, `CatalogOrganizationSummary`, `KeptNames`, `OrganizationTypeDisplay` or `WorkspaceSection.primaryKind` as its plan says.
- A Persons, Events or Places list test needs its expectation changed to pass (the move changed what a list shows).
- T-2 misses `ceilingListRowsOfWrite` for W6 or for an existing write.
- The agreed board draws a type column, a filter, or a row piece the shared row cannot place.

## 12. Open questions

None.

## 13. PR

**Title:** S17-09 — Organizations list
**Body:** objective in one sentence; stacked on S17-08; the one list RPC and what it replaced; what shipped against each US; AC evidence; T-2's times; deviations from the plan; manual check; `Plan: docs/deployment-plan/spike-17/prs/S17-09-organizations-list.md`.
