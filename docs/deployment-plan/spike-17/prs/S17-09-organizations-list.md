# S17-09 — Organizations list

**Status:** Blocked — on board S17-D5
**Spike / slice:** Spike 17 · Slice 4 — Organizations as Conclusions
**Map row:** [`../deployment-plan.md`](../deployment-plan.md#pr-map)
**Brief:** [S17-D5](../design/S17-D5-organizations-list.md) (Organizations list and sidebar entry), board not agreed yet
**Board:** — (recorded here when S17-D5 is agreed)
**Depends on:** S17-08 ([plan](S17-08-organization-page.md); this PR is stacked on its branch), S17-D5
**Blocks:** —
**Branch:** `s17-09-organizations-list`, from `s17-08-organization-page`; its PR targets that branch and retargets `main` when S17-08 merges (user, 2026-12-03)
**Version bump:** minor — a new list and sidebar destination, and a new RPC ([`docs/versioning.md`](../../../versioning.md)); the next minor after S17-08's (0.68.0 → 0.69.0 at planning)
**Skills to load:** [`add-workspace-place`](../../../../.agents/skills/add-workspace-place/SKILL.md), [`add-workspace-location`](../../../../.agents/skills/add-workspace-location/SKILL.md), [`add-ffi-handler`](../../../../.agents/skills/add-ffi-handler/SKILL.md), [`use-catalog-session`](../../../../.agents/skills/use-catalog-session/SKILL.md), [`add-ui-component`](../../../../.agents/skills/add-ui-component/SKILL.md), [`add-localized-string`](../../../../.agents/skills/add-localized-string/SKILL.md), [`add-swift-test`](../../../../.agents/skills/add-swift-test/SKILL.md)
**Rules that bind:** `.cursor/rules/go-tests.mdc`, `.cursor/rules/macos-client.mdc`, `.cursor/rules/macos-l10n.mdc`, `.cursor/rules/swift-tests.mdc`
**Context:** working rule "Organization is a fourth primary kind, and kinds are data" ([map](../deployment-plan.md#kinds-and-vocabulary)); S17-08's plan, whose new names this plan builds on
**Planned:** 2026-12-03 against `main` @ `bc9677a` plus S17-08's plan; the implementer compares with S17-08's branch and its **Landed** note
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

The researcher finds every promoted organization in one place: an **Organizations** row in the sidebar's Conclude group, with its count, opens the fourth Conclude list, one row per organization with its mark, title, type and ref, in title order (S17-D5). A row opens the Organization page S17-08 added, and a newly promoted organization appears without a reload, as on the Places list.

**Why now.** It finishes slice 4's list half and closes S17-08's section-root gap: the page's "Organizations" crumb and a gone page's fallback now land on this list.

**What stays.** The shared Conclusion list page and its chrome, the Persons, Events and Places lists, the sidebar's other rows. The Organization page. Search (S17-10).

## 2. User stories

**US-1.** As a researcher, when I open Organizations in the sidebar, I see every organization I promoted so that I can open one.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-1.1 | Promoted: "Smith" (household; names Smith, Smith family), "Royal Air Force" (military), a label-only "the Brown household", one with nothing (`ORG-7QW3E`) | Sidebar Conclude: Persons, Events, Places, Organizations 4. The list, in order: "the Brown household" (italic), "Royal Air Force", "Smith" +1, `ORG-7QW3E` last; second lines Household, Military, Household, none |
| AC-1.2 | Header meta with 4 rows | "4 organizations · by name"; while a stale list reloads, "4 organizations · by name · refreshing" |
| AC-1.3 | Click the Smith row | The Organization page opens; Back returns to the list with Smith selected |
| AC-1.4 | No organizations | The empty state "No organizations yet" with OL-4's message |
| AC-1.5 | On the Organization page, click the "Organizations" crumb | The list opens |
| AC-1.6 | With the list open, a household is promoted on a graph | Its row appears where its title falls, and the count goes up, without a reload |

**US-2.** As the engine, I list organizations as I list places, so that the list reads one RPC and merges re-read rows by key.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-2.1 | `ListOrganizationSummaries` with no ids | Every unmerged organization, in `organizationListKey` order, each with `list_key` and `updated_*` |
| AC-2.2 | `ListOrganizationSummaries` with one organization's id and an unknown id | That organization's row only |
| AC-2.3 | At 2,000 households, a write touching organizations | The merged list equals a reload, within `ceilingListRowsOfWrite` |

## 3. Scope

| In | Covered by |
| --- | --- |
| `ListOrganizations`, `ListOrganizationsOf` | STEP-1, AC-2.1 |
| `ListOrganizationSummaries` RPC | STEP-2, AC-2.1, AC-2.2 |
| Store, query key, list merge | STEP-3, AC-1.6 |
| List place and destination; the section root resolves (closes S17-08's gap) | STEP-4, AC-1.3, AC-1.5 |
| The Organizations list (OL-2 – OL-6, OL-W1) | STEP-5, AC-1.1, AC-1.2, AC-1.4 |
| The sidebar row (OL-1) | STEP-6, AC-1.1 |
| List merge at Scale | STEP-1, AC-2.3 |
| Docs | STEP-7 |

| Out | Home |
| --- | --- |
| Search, filters, grouping by type, a type column | S17-10 (search); not planned (the rest) |
| Create from the list | not planned |
| Members or affiliations in a row | [organizations-later](../../../ideas/organizations-later.md), S17-11 |

## 4. Current state

Rows marked *(S17-08)* exist once S17-08 lands; this plan names them as S17-08's plan does. A path S17-08 creates is marked (new) where this plan names it.

| Area | Where | Today |
| --- | --- | --- |
| List reads | `core/database/conclusionsummaries/compose.go` `ListPlaces`, `ListPlacesOf`, `finishPlaceList`, `handleActivity` | The shape to copy |
| Organization reader | `core/database/conclusionsummaries/organizations.go` `organizations`, `OrganizationsByIDs`, `order.go` `organizationListKey` *(S17-08)* | Read and ordered, no list read (new) |
| List RPC | `api/ffi/handlers/conclusion_summaries.go` `ListPlaceSummaries`, `placeSummaryProto`, `listKeyProto`; `organizationSummaryProto` *(S17-08)*; `api/ffi/dispatch.go` `MethodListPlaceSummaries`; `api/proto/engine.proto` `Method` (last `METHOD_SET_RESEARCH_LABEL = 131`), `ListPlaceSummariesRequest`/`Response` | No organization list |
| Counts | `api/ffi/handlers/workspace_counts.go` `GetWorkspaceNavCounts`; `macos/App/Features/Catalog/CatalogCounts.swift` `badge(for:)` | Already send and hold the `organizations` count *(S17-08)* |
| Store | `macos/App/Platform/GenealogyStore.swift` `listPlaceSummaries`; `GoStore.swift` `listPlaceSummaries`; `CoreInvoke.swift` `CoreMethod.listPlaceSummaries`; `FakeStore.swift` `listPlaceSummaries`, `seededPlaceSummaries`, `listPlaceSummariesEntityIDs` | Per kind |
| Query | `macos/App/Features/Workspace/Session/CatalogQueryKey.swift` `Kind.placesList`, `placesList(project:)`; `CatalogQueryRegistry.swift` `.placesList` (`.lastUpdated` patch, `.mergedRows` refresh on `.touchedHandles`, `.followsPropertyLabels`); `CatalogListMerge.swift` `CatalogListRow` conformances | Per kind |
| Places | `PlaceID.swift`, `WorkspacePresentationID.swift`, `PlaceRegistry.swift` (`.placesList` spec), `WorkspaceDestinationHost.swift`; `.organizationDetail` *(S17-08)* | No list place: the `organizations` root draws the Sources list |
| List page | `macos/App/Features/Conclusions/ConclusionListPage.swift` `ConclusionListKind`, `ConclusionListPage`; `PlacesListView.swift` `PlacesList`, `PlaceChainLine`; `PlaceTitleDisplay.swift` `extraNameCount` | The list to configure |
| Sidebar | `macos/App/Features/Workspace/WorkspaceSidebarSections.swift` `make(counts:)` (Conclude: `[.persons, .events, .places]`); `WorkspaceSection.swift` `glyph` (`.organizations` reads `.mark(.subjectOrganization)` *(S17-08)*) | No Organizations row |
| Copy | `macos/App/Platform/L10n.swift` `L10n.Workspace.placeCount`, `placeCountRefreshing`, `placesEmptyTitle`, `placesEmptyMessage`, `placeRowAccessibility`; `organizationsTitle` *(S17-08)* | Per kind |
| Tests | `core/database/promotealign/listmerge_test.go` `lists`, `readLists`, `readListsOf`, `merged`, `listWrites`, `TestListMergeMatchesReload`; `perf_test.go` `newLargeFixtureWith`, `largeOptions.Households`; `api/ffi/handlers/conclusion_summaries_test.go` `TestListPlaceSummaries`; `macos/ProvenenciaTests/PlacesListTests.swift`, `PersonsListTests.swift`, `WorkspaceSidebarSectionsTests.swift`, `PlaceRegistryTests.swift` | Per kind |

**Precedent.** The Places list (S9-26) is the whole shape: `ListPlaces`, `ListPlaceSummaries`, `.placesList` key and registry entry, `PlacesList: ConclusionListKind`, `PlacesListTests`. Copy it kind for kind; the row's second line is a term, not a chain.

## 5. Decisions

| ID | Decision | Why | Rejected |
| --- | --- | --- | --- |
| D-1 | `ListOrganizations`/`ListOrganizationsOf`/`finishOrganizationList` copy the Places trio over S17-08's reader and `organizationListKey` | One list order owner per kind | — |
| D-2 | A new RPC `ListOrganizationSummaries`, shaped as `ListPlaceSummaries` (`project_dir`, `entity_ids`) | Every Conclude list has its own; `mergedRows` re-reads by ids | A generic list RPC by kind — no other list uses one; not this PR's refactor |
| D-3 | The query is `CatalogQueryKey.organizationsList` with the `.placesList` registry entry's patches and refreshes | A promoted or edited organization reaches the list as places do (AC-1.6) | — |
| D-4 | The row's second line is the type name, `PropertyTermDisplay.name` of `type.term` with `SeededPropertyKey.organizationType`, in the row's secondary face (not italic); omitted with no type | Brief OL-3 | Italic, as the chain — a term is not a place |
| D-5 | `extraCount` is `names.count - 1` (min 0): Go sends trimmed names with text (S17-08 D-2) | Brief OL-3 | Retrimming in Swift as `extraNameCount` does — Go already trims |
| D-6 | The sidebar Conclude row list becomes `[.persons, .events, .places, .organizations]` | Brief OL-1 | Iterating `WorkspaceSection.allCases` — Configure and Source rows are not Conclude |
| D-7 | `WorkspaceSection.organizations.glyph` reads `OrganizationsList.mark`, as the others read their list's | S17-08 D-12 handed it here | — |
| D-8 | The scale check extends `TestListMergeMatchesReload` to organizations on `newLargeFixtureWith(t, 4000, largeOptions{Households: 2000})`, with one organization write | The map's Scale (2,000 organizations) on the existing list-merge test | A new perf test — the existing one measures exactly this |

**Rules this plan bends.** None.

## 6. Design

### Codebase fit

| New *(this PR adds)* | Kind | Closest existing | Why not reuse or extend it |
| --- | --- | --- | --- |
| `ListOrganizations`, `ListOrganizationsOf`, `finishOrganizationList` *(new)* in `organizations.go` | func | `ListPlaces`, `ListPlacesOf`, `finishPlaceList` | Per kind (D-1) |
| `ListOrganizationSummariesRequest`/`Response` *(new)*, `METHOD_LIST_ORGANIZATION_SUMMARIES = 132` *(new)* | proto | `ListPlaceSummaries*` | D-2 |
| `handlers.ListOrganizationSummaries` *(new)*, `ffi.MethodListOrganizationSummaries` *(new)* | FFI | `ListPlaceSummaries` | D-2 |
| `GenealogyStore.listOrganizationSummaries(projectDir:entityIDs:)` *(new)*, `GoStore`, `FakeStore` (`seededOrganizationSummaries`, `listOrganizationSummariesEntityIDs`), `CoreMethod.listOrganizationSummaries` *(new)* | func | `listPlaceSummaries` | Per kind |
| `CatalogQueryKey.Kind.organizationsList`, `organizationsList(project:)` *(new)* | key | `placesList` | D-3 |
| `extension CatalogOrganizationSummary: CatalogListRow` *(new)* | conformance | `CatalogPlaceSummary` | — |
| `PlaceID.organizationsList`, `WorkspacePresentationID.organizationsList` *(new)* | case | `.placesList` | Registry |
| `OrganizationsListView`, `OrganizationsList: ConclusionListKind`, `OrganizationTypeLine` *(new)* in `macos/App/Features/Conclusions/OrganizationsListView.swift` *(new)* | view | `PlacesListView`, `PlacesList`, `PlaceChainLine` | A configuration of the shared page |
| L10n keys (Strings) | key | `workspace.places.*` | Per kind |
| `OrganizationsListTests` *(new)* | test | `PlacesListTests` | — |

**Builds on.** S17-08's `OrganizationSummary`, `organizationListKey`, `organizationSummaryProto`, `CatalogOrganizationSummary`, `WorkspaceSection.organizations`, `WorkspaceLocation.organizationDetail`; the shared `ConclusionListPage`, `CatalogListRow.mergeSorted`, and `.mergedRows` refresh.
**Deletes.** None — nothing becomes dead. S17-08's section-root gap closes with no code to remove.
**Next adds.** S17-10's hits open S17-08's page; a later type filter reads the row's `type`.

### Reach

| New path or state | Destination | Checked: resets on the new id · handles a missing referent · shows the state |
| --- | --- | --- |
| Sidebar row and crumb → `organizations` root | `OrganizationsListView` (list place) | `viewIdentity` nil, as list roots; empty state (AC-1.4) |
| Saved history entries for the root made while S17-08 stood alone | The list place | Resolve to the list |
| A row of a handle merged meanwhile | `mergedRows` drops ids Go no longer returns | As Places |

### Scale

At the map's Scale (2,000 organizations): the whole list reads one node and two kept-value sets per row (S17-08 Scale) plus `handleActivity` per row, as `ListPlaces`. A write re-reads only its touched handles (`ListOrganizationsOf`), and the merge is one pass (`mergeSorted`). D-8 measures both at 2,000 households with 4,000 persons; `ceilingListRowsOfWrite` is the budget the Places list already meets.

### Edges

- **Assumptions.** `mergeSorted` needs Go's order and `listKey` to agree: both come from `organizationListKey` (T-1, T-2). The sidebar reads `counts.badge(for:)`, which S17-08 fills.
- **Neighbors.** A label-titled row sorts by its label among named rows; a ref-titled row sorts last (AC-1.1, T-1).
- **Removed inputs.** A merged organization leaves the list on its write's re-read (AC-2.3's merged equals reload, T-1).
- **Real data.** None — no table-driven rule.
- **Untrusted size.** The list is bounded by the catalog's organizations, as Places.

### Schema

None — no catalog change.

### Go core

| Package | Change |
| --- | --- |
| `core/database/conclusionsummaries` | `ListOrganizations(c) ([]OrganizationSummary, error)`, `ListOrganizationsOf(c, ids) ([]OrganizationSummary, error)`, `finishOrganizationList` (D-1) |

### FFI

`api/proto/engine.proto`: `METHOD_LIST_ORGANIZATION_SUMMARIES = 132`; `ListOrganizationSummariesRequest { string project_dir = 1; repeated string entity_ids = 2; }`, `ListOrganizationSummariesResponse { repeated OrganizationSummary summaries = 1; }`, commented as `ListPlaceSummaries*`. Handler `api/ffi/handlers/conclusion_summaries.go` `ListOrganizationSummaries`: `withProjectCatalog`, `parseIDs`, `ListOrganizationsOf` or `ListOrganizations`, then `organizationSummaryProto` with `ListKey`, `UpdatedRevision` and `UpdatedAt` set. `api/ffi/dispatch.go` registers it. Regenerate with `./scripts/generate-proto.sh`.

### macOS

| Building block | Component | Home | Notes |
| --- | --- | --- | --- |
| List | `ConclusionListPage<OrganizationsList>` | `OrganizationsListView.swift` *(new)* | `identifierRoot "organizations"`, `mark .subjectOrganization`, `thumbnailRelPath` "", `titleSource` via `ConclusionSummaryDisplay.titleSource(.organization(row))`, `location` `.organizationDetail(entityId:ref:title:)` |
| Second line | `OrganizationTypeLine` | same file | D-4; nothing when empty, as `PlaceChainLine` |
| Place | `PlaceRegistry` spec | `PlaceRegistry.swift` | As `.placesList`: `section == .organizations && entityId == nil`, `[.organizationsList(project:)]`, `viewIdentity` nil |
| Destination | `WorkspaceDestinationHost` | same | `.organizationsList` mounts `OrganizationsListView`, identifier `workspace.destination.organizations`; `destinationKind` maps both organization presentations to `.organizations` |
| Query | `CatalogQueryRegistry` | same | D-3 |
| Sidebar | `WorkspaceSidebarSections.make` | same | D-6 |

States: the list page's. Wide: the list page's centered maximum width (OL-W1). Accessibility: `accessibilityLabel` per row (Strings).

### Strings

L10n keys *(new)*, under `L10n.Workspace`:

| Key | English |
| --- | --- |
| `workspace.organizations.count` (`organizationCount(_:)`) | %lld organizations · by name |
| `workspace.organizations.countRefreshing` (`organizationCountRefreshing(_:)`) | %@ · refreshing |
| `workspace.organizations.emptyTitle` | No organizations yet |
| `workspace.organizations.emptyMessage` | An Organization is created when you promote an organization subject from a card on an Evidence graph. Promoted organizations appear here, by name. |
| `workspace.organizations.rowAccessibility` (`organizationRowAccessibility(title:extra:type:ref:)`) | Four forms as `placeRowAccessibility`: "%1$@, and %#@extra@, %3$@, %4$@" (extra and type), "%1$@, and %#@extra@, %3$@" (extra), "%1$@, %2$@, %3$@" (type), "%1$@, %2$@" (neither), keys `…rowAccessibilityExtraTyped`, `…rowAccessibilityExtra`, `…rowAccessibilityTyped`, `…rowAccessibility` |

## 7. Steps

**STEP-1 — List reads and the scale check**
Files: `core/database/conclusionsummaries/organizations.go` (new), `conclusionsummaries_test.go`; `core/database/promotealign/listmerge_test.go`.
Do: D-1. D-8: `lists.organizations`, read in `readLists` and `readListsOf`, merged in `merged`, compared in `TestListMergeMatchesReload`; the fixture is `newLargeFixtureWith(t, 4000, largeOptions{Households: 2000})`; `listWrites` adds "W6 promote a household" (`lf.Organization(lf.other, lf.otherA, "", "Aardvark", "household")` promoted). T-1, T-2.
Check: `CGO_ENABLED=1 go test -tags fts5 ./core/database/conclusionsummaries/... ./core/database/promotealign/...` passes; the log line of W6 gives the filtered read time.

**STEP-2 — The RPC**
Files: `api/proto/engine.proto`, generated code, `api/ffi/handlers/conclusion_summaries.go`, `conclusion_summaries_test.go`, `api/ffi/dispatch.go`. Skills: `add-ffi-handler`, `use-catalog-session`.
Do: the FFI section. T-3.
Check: `./scripts/generate-proto.sh`; `CGO_ENABLED=1 go test -tags fts5 ./api/...` passes.

**STEP-3 — Store, query and merge**
Files: `GenealogyStore.swift`, `GoStore.swift`, `CoreInvoke.swift`, `FakeStore.swift`, `CatalogQueryKey.swift`, `CatalogQueryRegistry.swift`, `CatalogListMerge.swift`. Skill: `add-workspace-place`.
Do: the store method (`GoStore` maps rows with `mapOrganizationSummary` and `mapListKey`), D-3, the `CatalogListRow` conformance. T-4.
Check: `xcodebuild test` passes.

**STEP-4 — List place and destination**
Files: `PlaceID.swift`, `WorkspacePresentationID.swift`, `PlaceRegistry.swift`, `WorkspaceDestinationHost.swift`. Skills: `add-workspace-place`, `add-workspace-location`.
Do: the macOS table's place and destination rows (mount `OrganizationsListView` from STEP-5; add it here as `ConclusionListPage<OrganizationsList>` with the kind's members, filled in STEP-5). T-5.
Check: `xcodebuild test` passes.

**STEP-5 — The list**
Files: `OrganizationsListView.swift` *(new)*, `L10n.swift`, `Localizable.xcstrings`, `macos/ProvenenciaTests/OrganizationsListTests.swift` *(new)*. Skills: `add-ui-component`, `add-localized-string`.
Do: the list and second-line rows, D-4, D-5, the Strings. T-6.
Check: `xcodebuild test` passes; manual check steps 1–3 against the board.

**STEP-6 — Sidebar row**
Files: `WorkspaceSidebarSections.swift`, `WorkspaceSection.swift`, `WorkspaceSidebarSectionsTests.swift`.
Do: D-6, D-7. S17-08's T-7 becomes this PR's T-7 (the row is now listed). T-7.
Check: `xcodebuild test` passes.

**STEP-7 — Docs**
Files: `completed.md`, `deployment-plan.md` (map row), this plan (status), `design/S17-D5-organizations-list.md` → `design/archive/`, `design/README.md`.
Do: per the Definition of done.
Check: `python3 scripts/check-plan-docs.py` on the changed docs reports no errors.

Commits: one per behavior. The subject is one full imperative sentence that says what changed for the researcher, ending in a period, like the rest of `git log` ("Restore list scroll after the sort is applied."). No WIP commits.

## 8. Tests

| ID | Layer | File · test | Case: input → expected | Covers |
| --- | --- | --- | --- | --- |
| T-1 | Go | `core/database/conclusionsummaries/conclusionsummaries_test.go` `TestListOrganizations` *(new)* | `fixture.organization` *(S17-08)*: "Smith" household, "Royal Air Force" military, label-only "the Brown household", bare → `ListOrganizations` order Brown, Royal Air Force, Smith, bare; each `ListKey` set; `Updated.Revision` > 0; `ListOrganizationsOf` with Smith's id and an unknown id → Smith only, with the same `ListKey` | AC-2.1, AC-2.2, D-1 |
| T-2 | Go | `core/database/promotealign/listmerge_test.go` `TestListMergeMatchesReload` (extended) | 4,000 persons, 2,000 households; W1–W6 → merged organizations equal a reload; filtered reads within `ceilingListRowsOfWrite` | AC-2.3, D-8 |
| T-3 | Go | `api/ffi/handlers/conclusion_summaries_test.go` `TestListOrganizationSummaries` *(new)*, as `TestListPlaceSummaries` | Empty catalog → empty response; one cited organization → one row with `list_key`, `updated_revision`, names, type; ids filter as T-1 | AC-2.1, AC-2.2, D-2 |
| T-4 | Swift | `macos/ProvenenciaTests/OrganizationsListTests.swift` `listMergesATouchedOrganization` *(new)* | FakeStore seeded with two organizations; the list loaded; a write's effects touch a third, seeded meanwhile → the cached list holds three in key order; `listOrganizationSummariesEntityIDs` last call names the touched id | AC-1.6, D-3 |
| T-5 | Swift | `macos/ProvenenciaTests/PlaceRegistryTests.swift` `organizationsRootResolvesTheList` *(new)* | `.sectionRoot(.organizations)` → place `.organizationsList`, keys `[.organizationsList(project:)]`, identity nil; `destinationKind(.organizationsList)` `.organizations` | AC-1.5 |
| T-6 | Swift | `OrganizationsListTests` `headerMetaCountsAndShowsRefreshing`, `rowShowsTypeAndExtra`, `rowAccessibilityNamesExtraAndType`, `rowOpensTheOrganizationPage`, `emptyListShowsTheEmptyState` *(new)* | Meta "4 organizations · by name" and "… · refreshing"; Smith with two names and household → +1, line "Household"; no type → no line; label "Smith, and 1 other name, Household, ORG-1"; location `.organizationDetail`; empty read → `.empty` | AC-1.1, AC-1.2, AC-1.3, AC-1.4, D-4, D-5 |
| T-7 | Swift | `macos/ProvenenciaTests/WorkspaceSidebarSectionsTests.swift` `destinationsAreTopLevelRowsInOrder` (updated) and `sidebarRowsCarryTheSectionGlyph` (updated) | Conclude ids persons, events, places, organizations; the organizations row carries its count and `OrganizationsList.mark` | AC-1.1, D-6, D-7 |

Must stay green: everything `scripts/check-pr.sh` runs. Most likely to break: `WorkspaceSidebarSectionsTests`, `TestListMergeMatchesReload` (larger fixture), Swift switches over `WorkspacePresentationID`.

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
- [ ] Domain doc updated if a rule in docs/*.md changed: none expected
- [ ] PR description: what shipped, AC evidence, T-2's W6 filtered read time, deviations, manual check
```

## 10. Manual check

1. On the dogfood project with the 1901 and 1911 households and an Air Force organization promoted: the sidebar shows Organizations with its count under Places. Open it: the rows, their types and order match the board at Regular and Wide (AC-1.1, AC-1.2).
2. Click Smith: its page opens; Back returns with Smith selected (AC-1.3). On the page, click the "Organizations" crumb: the list (AC-1.5).
3. With the list open in one window state, promote a new household on a graph, then return to the list: it shows the new row and the count went up, with no reload (AC-1.6).
4. On a new catalog with no organizations: the empty state (AC-1.4).

## 11. Risks and stop conditions

| Risk | Mitigation |
| --- | --- |
| S17-08 landed names that differ from its plan | Read its **Landed** note first; a renamed symbol keeps this plan's behavior |
| The 2,000-household fixture slows `TestListMergeMatchesReload` past the suite's time | It already runs at 4,000 persons; households are one more pass of the fixture's bulk write |

**Stop and report if:**

- S17-08 has not landed its summary, location or `CatalogOrganizationSummary` as its plan says, or its Landed note changes `organizationListKey`.
- T-2 misses `ceilingListRowsOfWrite` for W6 or for an existing write.
- The agreed board draws a type column, a filter, or a row piece the shared row cannot place.

## 12. Open questions

None.

## 13. PR

**Title:** S17-09 — Organizations list
**Body:** objective in one sentence; stacked on S17-08; what shipped against each US; AC evidence; T-2's times; deviations from the plan; manual check; `Plan: docs/deployment-plan/spike-17/prs/S17-09-organizations-list.md`.
