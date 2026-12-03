# S17-08 — Organization page

**Status:** Blocked — on board S17-D4
**Spike / slice:** Spike 17 · Slice 4 — Organizations as Conclusions
**Map row:** [`../deployment-plan.md`](../deployment-plan.md#pr-map)
**Brief:** [S17-D4](../design/S17-D4-organization-page.md) (Organization page), board not agreed yet
**Board:** — (recorded here when S17-D4 is agreed)
**Depends on:** S17-07 (landed [#1127](https://github.com/Jake-Robins-Studios/provenencia/pull/1127)), S17-14 (landed [#1122](https://github.com/Jake-Robins-Studios/provenencia/pull/1122)), S17-D4
**Blocks:** S17-09 (stacked on this PR's branch), S17-10, S17-11
**Branch:** `s17-08-organization-page`, from `main`. S17-09 is a stacked PR on this branch (user, 2026-12-03)
**Version bump:** minor — a new researcher-facing page ([`docs/versioning.md`](../../../versioning.md)); the next minor after `main`'s (0.67.0 → 0.68.0 at planning)
**Skills to load:** [`add-workspace-place`](../../../../.agents/skills/add-workspace-place/SKILL.md), [`add-workspace-location`](../../../../.agents/skills/add-workspace-location/SKILL.md), [`add-ffi-handler`](../../../../.agents/skills/add-ffi-handler/SKILL.md), [`add-ui-component`](../../../../.agents/skills/add-ui-component/SKILL.md), [`add-localized-string`](../../../../.agents/skills/add-localized-string/SKILL.md), [`add-swift-test`](../../../../.agents/skills/add-swift-test/SKILL.md)
**Rules that bind:** `.cursor/rules/go-tests.mdc`, `.cursor/rules/macos-client.mdc`, `.cursor/rules/macos-l10n.mdc`, `.cursor/rules/swift-tests.mdc`
**Context:** working rules "Organization is a fourth primary kind, and kinds are data" and "The Organization page is a placeholder" ([map](../deployment-plan.md#working-rules)); [organizations.md § Data model](../organizations.md#data-model); [`macos-client-patterns.md`](../../../macos-client-patterns.md) on who chooses a title
**Planned:** 2026-12-03 against `main` @ `bc9677a`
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

A researcher who promoted the 1901 Smith household opens it from its card on the Evidence graph and lands on its Organization page: the shared Conclusion header titled by its name, its type under the title, and a Details section with its Names and Type, each opening the provenance sheet (S17-D4). The engine builds the organization's summary, wire case and workspace location, so the same summary also titles the household on Promote and on graph card footers, which show its ref alone today.

**Why now.** It is bar outcome 3's second step; the Organizations list (S17-09, stacked on this PR), search (S17-10) and Affiliations (S17-11) all open this page.

**What stays.** The shared page shell, header, research label slot, Details rows and provenance sheet. Person, event and place summaries, lists and pages. The sidebar: Organizations gets its row in S17-09. Search: organizations stay out of the index until S17-10.

## 2. User stories

**US-1.** As a researcher, when I open a promoted organization from its graph card, I see its page so that I can check what the records say about it.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-1.1 | The promoted Smith household (`ORG-…`, names "Smith" and "Smith family", type household); Open on its graph card | The Organization page opens: title "Smith", the line "Household" under it, Details with Names "Smith", "Smith family" and Type "Household"; Back returns to the graph |
| AC-1.2 | An organization with no name, research label "the Smith household" | Title "the Smith household" in italic; Names "No names recorded" |
| AC-1.3 | An organization with no name, no label, no type | Title is its ref in mono; the line under it reads "No type recorded", muted; both rows are stated empty |
| AC-1.4 | Two records give types military and government | The Type row reads mixed; its provenance sheet lists both records |
| AC-1.5 | The organization is deleted or merged while its page is in history, and the page is shown | The page leaves for the Organizations section root with the notice "This record no longer exists. It may have been merged into another." |

**US-2.** As the engine, I send an organization's summary and location wherever a handle's summary and location go, so that every reader titles and opens it as it does the other kinds.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-2.1 | `conclusionsummaries.ByIDs` for an organization named "Smith" of type household | One `OrganizationSummary`: `Names` ["Smith"], `Type.Term.Key` "household", title source name; label-only and bare handles title by label and ref |
| AC-2.2 | `GetConclusionDetail` for that organization | `summary` is the `organization` case of `ConclusionSummary`, with names, type and title source |
| AC-2.3 | `workspacelocation.Conclusion("organization", id, ref, title)` | Section `organizations`, with the id, ref and title |
| AC-2.4 | Promote's already-promoted anchor row and the graph card footer for a named organization | They show "Smith" over `ORG-…`, as for a named place |
| AC-2.5 | The sidebar counts after a household is promoted | `GetWorkspaceNavCounts` sends an `organizations` count, which Swift reads into `CatalogCounts`; no sidebar row draws it until S17-09 |

## 3. Scope

| In | Covered by |
| --- | --- |
| `OrganizationSummary` with its reader, display check and `readerByKind` entry | STEP-1, AC-2.1 |
| The `organization` wire case and `summaryByKind` entry | STEP-2, AC-2.2 |
| The `organizations` section and `sectionByKind` entry; `vocabkeytest.Unbuilt` keeps only search | STEP-1, STEP-2, AC-2.3 |
| Swift summary mapping and `ConclusionSummaryDisplay` arms | STEP-3, AC-2.4 |
| `WorkspaceSection.organizations`, the detail place and location | STEP-4, AC-1.1, AC-1.5, AC-2.5 |
| The Organization page (OP-1 – OP-5, OP-W1) | STEP-5, STEP-6, AC-1.1 – AC-1.4 |
| Docs | STEP-7 |

| Out | Home |
| --- | --- |
| The Organizations list, its place, query and sidebar row (S17-D5) | S17-09 |
| The section root before S17-09 lands: the crumb and a gone page land on a root with no place, which draws the Sources list | S17-09 (stacked; the gap closes when it merges) |
| Organization search documents and hits | S17-10 |
| Members, affiliations, events on the page [organizations-later](../../../ideas/organizations-later.md) (members), S17-11 (affiliations) |
| A gallery Property for organizations | not planned |
| An Open action on Promote rows (S17-07 D-8) | not planned |

## 4. Current state

| Area | Where | Today |
| --- | --- | --- |
| Kind layers | `core/vocabkey/vocabkeytest/vocabkeytest.go` `Unbuilt` | Organization lacks location, summaries, search and wire |
| Summary readers | `core/database/conclusionsummaries/compose.go` `readerByKind`, `places`, `composePlaces`, `placeShell`, `displayed`, `needed`, `keptTermFacts`, `toponyms`, `finishPerson` | No organization reader: `Want.Add` drops organization ids, so no reader returns an organization row |
| Display check | `core/database/conclusionsummaries/display_register.go` `checkDisplay`, `checkPlace` | Per-kind checks of a stored row |
| Row types | `core/database/conclusionsummaries/places.go` `PlaceSummary` and its `Row` methods; `conclusionsummaries.go` `placeTitleSource`, `TermFacts` | The shape to follow |
| List order | `core/database/conclusionsummaries/order.go` `placeListKey`, `sortPlaces`, `placeTitle`, `titleListKey`, `sortByKey` | Title order for places |
| Location | `core/workspacelocation/conclusion.go` `sectionByKind`; `workspacelocation.go` section constants | No organization entry, no `organizations` constant |
| Wire | `api/ffi/handlers/conclusion_summaries.go` `summaryByKind`, `placeSummaryProto`, `termFactsProto`; `conclusion_detail.go` `attachSummary` | No organization entry: a detail sends no summary |
| Proto | `api/proto/engine.proto` `ConclusionSummary` oneof (person 1, event 2, place 3), `PlaceSummary` | No organization message |
| Who reads summaries | `api/ffi/handlers/promote.go` (membership summary and `workspacelocation.Conclusion`), `promote_align.go`, `delete_impact.go`, `core/database/deleteimpact/projectors.go` `projectCanonicalEntity`, `core/database/searchindex/handles.go` `loadHandleSummaries` | Generic over `Want` and `ConclusionSection`: each picks the organization up once the tables have it |
| Swift summary | `macos/App/Platform/GenealogyStore.swift` `CatalogConclusionSummary`, `CatalogPlaceSummary`, `CatalogTermFacts`; `GoStore.swift` `mapConclusionSummary`, `mapPlaceSummary`, `mapTermFacts`, `mapWorkspaceLocationFromProto` (an unknown section maps to `.sources`) | No organization case |
| Title display | `macos/App/Platform/ConclusionSummaryDisplay.swift` `titleSource(_:style:locale:orders:)`, `secondary`, `ref`; `PlaceTitleDisplay.swift` | Switches over person, event, place |
| Section | `macos/App/Features/Workspace/WorkspaceSection.swift` `WorkspaceSection` (`label`, `glyph`); `WorkspaceLocation.swift` `placeDetail`, `isListRoot`; `ConclusionPageSection.swift` `offered(by:)`; `L10n.swift` `researchLabelSubtitle(section:)` | No `organizations` case |
| Places | `macos/App/Features/Workspace/Session/PlaceID.swift`, `WorkspacePresentationID.swift`, `PlaceRegistry.swift` (`.placeDetail` spec), `WorkspaceDestinationHost.swift` (`destination`, `destinationKind`, `WorkspaceDestinationKind`) | No organization place |
| Place page | `macos/App/Features/Conclusions/PlaceDetailView.swift` `PlaceDetailView`, private `PlaceDetailChain`; `PlaceDetailContent.swift` `namesRow`; `ConclusionDetailPage.swift` `ConclusionDetailBody`, `ConclusionDetailThumbnail`; `ConclusionDetailGallery.swift` `pictures(from:fallbackMark:choose:)` | The page to copy; the chain line and the names row are Place-private |
| Term names | `macos/App/Platform/PropertyTermDisplay.swift` `name(_:propertyKey:)`; `ConclusionVocabulary.swift` `SeededPropertyKey` (has `organizationName`, no `organizationType`) | Seeded organization types have no L10n; their catalog label is the name |
| FakeStore | `macos/App/Platform/FakeStore.swift` `workspaceNavCounts`, `getConclusionDetail` | Counts person, event, place only |
| Tests | `core/database/conclusionsummaries/kinds_internal_test.go` `TestReaderByKindIsBuilt`; `conclusionsummaries_test.go` title-source test over `vocabkeytest.Built(LayerSummaries)` (line ~1975), `fixture.place`; `core/workspacelocation/workspacelocation_test.go` `TestSectionByKindIsBuilt`, `conclusion_test.go`; `api/ffi/handlers/conclusion_summaries_test.go` `TestSummaryProtosCarryTitleSource` (fixtures map: a Built kind with no fixture fails), `citedPlace`; `api/ffi/swift_vocabulary_test.go` "workspace sections" row; `macos/ProvenenciaTests/PlaceDetailTests.swift`, `PlaceRegistryTests.swift`, `WorkspaceSidebarSectionsTests.swift` | Each guard grows by one kind |

**Precedent.** S17-01 ([#1073](https://github.com/Jake-Robins-Studios/provenencia/pull/1073), plan [`S17-01-engine-kind-registry.md`](S17-01-engine-kind-registry.md)) made each layer a table keyed by kind with `vocabkeytest` guards: this PR is the first to add a kind's entry to three of them. Copy the Place page for the view: `PlaceDetailView` and `PlaceDetailContent` configure `ConclusionDetailPage`; `PlaceDetailTests` tests the content. Copy `composePlaces` for the reader, without the place graph.

## 5. Decisions

| ID | Decision | Why | Rejected |
| --- | --- | --- | --- |
| D-1 | The summary is `Names`, `Type` (`TermFacts` of `organization_type`), `PictureImageFileID`, `Updated`, `ListKey`, the fields in Codebase fit. Its title source is `conclusiontitle.Choose(len(Names) > 0, label)` | The two Properties are all the kind has; S17-09's list reads the same row | A page-only read — the list would need a second shape |
| D-2 | Names are every kept `organization_name` text, trimmed, blank dropped, in rank order, through `toponyms` renamed `keptTexts` | One reader of kept text values for both kinds | A copy of `toponyms` |
| D-3 | The stored row is the unfinished shell; `finishOrganization` fills the type's label and origin with `v.finishFacts`, as `finishPerson` does | Labels are read-time (`finishFacts`); the display check compares finished rows | Storing labels — a term rename would leave rows stale |
| D-4 | A row's inputs are its own handle only: `rec.scope(g, id)` kept with `rec.keep`, no hops | The summary reads no neighbor | — |
| D-5 | Organization summaries sort by `organizationListKey`: `titleListKey` of the title (first name, else trimmed label, else none) and the ref | `ByIDs` returns list order; S17-09's list reuses the key | — |
| D-6 | The page has no gallery: `gallery` is `.pictures(from:fallbackMark: .subjectOrganization, choose: .eventThumbnail)`, which has no tiles because no gallery Property is bound to organizations (`vocabkey.GalleryKeys`); `thumbnail` is the mark with no colors | Brief OP-1, OP-4; the shared builder keeps the page on the shell's slot | An organization lead copy — no picture can exist |
| D-7 | The line under the title is the type: `PropertyTermDisplay.name(term, propertyKey: SeededPropertyKey.organizationType)` of the summary's type, else "No type recorded" muted (user, 2026-12-03) | Brief OP-2 | Nothing under the title |
| D-8 | Place's chain line becomes `ConclusionDetailTextLine`, read by Place and Organization; Place's `namesRow` body becomes `ReconciledValueRowModel.recorded(_:id:label:emptyText:locale:)`, read by both kinds' rows | Brief inventory: reuse, not a second line style or row builder | Organization copies of each |
| D-9 | Copy is the organization's own L10n keys (Strings); the seeded type terms keep their catalog labels, as today | Keys are per kind (`conclusions.place.*`); `L10n.PropertyTerm` has no `organization_type` entries | Reusing `placeNames` — a key named for another kind |
| D-10 | A gone organization uses the default notice (`L10n.Errors.conclusionDetailsNotFound`), as Event and Place do | Brief OP-5 | A kind-specific notice |
| D-11 | The `organizations` section and its detail place land here; the list place, its query, and the sidebar row land in S17-09, stacked on this branch (user, 2026-12-03) | One view per PR; the crumb gap lives only inside the stack | Folding the list in — two views in one PR |
| D-12 | `WorkspaceSection.organizations.glyph` is `.mark(.subjectOrganization)`; S17-09 points it at `OrganizationsList.mark` when that exists | The other Conclude sections read their list's mark | — |

**Rules this plan bends.** None.

## 6. Design

### Codebase fit

| New *(this PR adds)* | Kind | Closest existing | Why not reuse or extend it |
| --- | --- | --- | --- |
| `conclusionsummaries.OrganizationSummary` *(new)* in `core/database/conclusionsummaries/organizations.go` *(new)*: `Entity`, `Names []string`, `Type TermFacts`, `PictureImageFileID []byte` (always nil, D-6), `Updated effects.Activity`, `ListKey ListKey`; `PrimaryKind`, `LeadPicture`, `EntityID`, `TitleSource`, `isRow` | type | `PlaceSummary` (`places.go`) | A kind's row is its own type (`Row`) |
| `organizations`, `composeOrganizations`, `organizationShell`, `finishOrganization`, `checkOrganization`, `OrganizationsByIDs` *(new)* | func | `places`, `composePlaces`, `placeShell`, `finishPerson`, `checkPlace`, `PlacesByIDs` | Each kind has its reader; no place graph here |
| `organizationListKey`, `sortOrganizations`, `organizationTitle` *(new)* in `order.go` | func | `placeListKey`, `sortPlaces`, `placeTitle` | Title order per kind |
| `keptTexts` (renamed from `toponyms`) | func | `toponyms` | D-2 |
| `workspacelocation.Organizations = "organizations"` *(new)* | const | `Places` | — |
| `OrganizationSummary` message *(new)*, `ConclusionSummary.organization = 4` *(new)* | proto | `PlaceSummary`, `ConclusionSummary` | Fields below |
| `organizationSummaryProto` *(new)* | func | `placeSummaryProto` | Wire per kind |
| `citedOrganization` *(new)* test fixture in `api/ffi/handlers/conclusion_summaries_test.go`; `fixture.organization` *(new)* in `conclusionsummaries_test.go` | helper | `citedPlace`, `fixture.place` | Per kind |
| `CatalogOrganizationSummary` *(new)*, `CatalogConclusionSummary.organization` *(new)*, `GoStore.mapOrganizationSummary` *(new)* | type / func | `CatalogPlaceSummary`, `mapPlaceSummary` | — |
| `WorkspaceSection.organizations` *(new)*, `WorkspaceLocation.organizationDetail(entityId:ref:title:)` *(new)* | case / func | `.places`, `placeDetail` | — |
| `PlaceID.organizationDetail`, `WorkspacePresentationID.organizationDetail`, `WorkspaceDestinationKind.organizations` *(new)* and a `PlaceRegistry` spec | case | `.placeDetail` | Registry entries |
| `OrganizationDetailView`, `OrganizationDetailContent` *(new)* in `macos/App/Features/Conclusions/` | view / model | `PlaceDetailView`, `PlaceDetailContent` | A configuration of `ConclusionDetailPage` |
| `ConclusionDetailTextLine` *(new)* in `macos/App/Features/Conclusions/ConclusionDetailTextLine.swift` *(new)* | view | `PlaceDetailChain` (moved and renamed) | D-8 |
| `ReconciledValueRowModel.recorded(_:id:label:emptyText:locale:)` *(new)* | func | `PlaceDetailContent.namesRow` body | D-8 |
| `SeededPropertyKey.organizationType` *(new)* | const | `organizationName` | — |
| L10n keys (Strings) | key | `conclusions.place.*` | D-9 |
| `OrganizationDetailTests` *(new)* | test | `PlaceDetailTests` | — |

**Builds on.** S17-01's kind tables and `vocabkeytest` guards; S17-16's title rule (`conclusiontitle.Choose`, `ConclusionSummaryDisplay.titleSource(_:entity:name:)`); S17-17's engine-sent membership location (`EvidenceGraphModel.openHandle`); the shared `ConclusionDetailPage` and `ConclusionDetailDefaultPageSections`.
**Deletes.** `PlaceDetailChain` (becomes `ConclusionDetailTextLine`); `toponyms` (becomes `keptTexts`); `LayerLocation`, `LayerSummaries` and `LayerWire` from `Unbuilt[vocabkey.Organization]`.
**Next adds.** S17-09: `ListOrganizations` reads `organizations` and `organizationListKey`; the place registry gains the list spec beside this PR's detail spec. S17-10: `matcherByKind` reads `Summaries.Row(vocabkey.Organization, id)`. S17-11: an Affiliations row opens `WorkspaceLocation.organizationDetail`.

### Reach

| New path or state | Destination | Checked: resets on the new id · handles a missing referent · shows the state |
| --- | --- | --- |
| Graph card Open and footer on an organization (location now sent) | `EvidenceGraphModel.openHandle` → `OrganizationDetailView` | Keyed by entity id (`viewIdentity`); a gone handle leaves through `leavesForSectionRoot` (AC-1.5) |
| Promote anchor rows, targets and menus title an organization by its summary | `ConclusionSummaryDisplay.namedTitle` | The S17-D3 row anatomy draws a named record as for other kinds; a ref-titled one stays ref-only (PO-4) |
| Delete impact rows for an organization handle | `projectCanonicalEntity` now returns an `organizations` location | A row opens the page; before, Sources |
| The `organizations` section root (crumb, gone page) | No place until S17-09: `WorkspaceDestinationHost` draws the Sources list | Out row; closes in S17-09 |
| Saved history with an organization page entry | `PlaceRegistry` detail spec | A deleted id leaves on first read, as any detail |
| `CatalogCounts.conclusions[.organizations]` filled | Sidebar reads only the rows it lists | No row until S17-09 |

### Scale

At the map's Scale (2,000 organizations, 60 household graphs on a Source): the summary reads one node and two kept-value sets per row, with no hops, so `ByIDs` costs one node read per id. Search reprojection (`loadHandleSummaries`) now composes organization rows too, one node read each, and writes no document until S17-10. No write is added or re-keyed; `conclusionDetail` keeps its invalidation (`entityPage`). Promote with 60 household graphs: each membership row adds one organization summary, one node read; S17-07's T-4 (`core/database/promotealign/perf_test.go` `TestHouseholdBudgets`) stays green within its budgets.

### Edges

- **Assumptions.** `readerByKind`, `summaryByKind` and `sectionByKind` are read only through their kind key, and `Summaries.add` indexes by `PrimaryKind()`; a new key keeps each. `checkDisplay` asserts the stored type matches its kind's reader (T-2). `mapWorkspaceLocationFromProto` maps an unknown section to `.sources`, so the Swift case lands in the same PR as the Go constant (STEP-4; T-6).
- **Neighbors.** A label-titled organization, a ref-titled one and a named one each title as the rule says (T-1, T-5). Person, event and place rows and orders are unchanged (existing suites).
- **Removed inputs.** A merged organization is absent from `ByIDs` (`nodesOf` reads unmerged nodes); its page leaves (AC-1.5). An organization whose only name record is denied falls back to its label, then its ref (T-1).
- **Real data.** The seed binds two Properties to organization (`subjectvocab` registry); the summary reads both and nothing else.
- **Untrusted size.** Names are the kept values of one Property, bounded by its records, as toponyms are.

### Schema

None — no catalog change: organizations, their Properties and bridges were seeded in S17-04.

### Go core

| Package | Change |
| --- | --- |
| `core/database/conclusionsummaries` | `OrganizationSummary` (D-1) and its reader in `organizations.go`; `readerByKind[vocabkey.Organization]` with `check: checkOrganization`; `OrganizationsByIDs(c, ids) ([]OrganizationSummary, error)`; `Summaries.Organization(id) (OrganizationSummary, bool)` |
| `core/database/conclusionsummaries` `order.go` | `organizationListKey`, `sortOrganizations`, `organizationTitle` (D-5) |
| `core/workspacelocation` | `Organizations` constant; `sectionByKind[vocabkey.Organization] = Organizations` |
| `core/vocabkey/vocabkeytest` | `Unbuilt[vocabkey.Organization] = {LayerSearch}` |

### FFI

`api/proto/engine.proto`:

```proto
// OrganizationSummary is one organization as a row. names are the kept
// organization_name values in rank order; type is the kept organization_type.
message OrganizationSummary {
  CanonicalEntity entity = 1;
  repeated string names = 2;
  TermFacts type = 3;
  int64 updated_revision = 4;   // List* responses only (S17-09)
  string updated_at = 5;
  ListKey list_key = 6;         // List* responses only (S17-09)
  ConclusionTitleSource title_source = 7;
}
// ConclusionSummary gains: OrganizationSummary organization = 4;
```

`summaryByKind[vocabkey.Organization]` has `wire` only (no `prepare`). Regenerate with `./scripts/generate-proto.sh`.

### macOS

| Building block | Component | Home | Notes |
| --- | --- | --- | --- |
| Page | `ConclusionDetailPage` | `OrganizationDetailView.swift` *(new)* | `pageIdentifier: "organizations.detail"`, `errorIdentifier: "organizations.detail.error"`, `secondary: ConclusionDetailTextLine(text: type, recorded: typeIsRecorded)` |
| Content | `ConclusionDetailBody` | `OrganizationDetailContent.swift` *(new)* | `title` from `ConclusionSummaryDisplay.titleSource(.organization(s))`, else `ConclusionSummaryDisplay.unsummarized(entity)`; `rows`: Names (`organization_name`, id `names`) and Type (`organization_type`, id `type`) through `ReconciledValueRowModel.recorded`; `gallery`, `thumbnail` per D-6 |
| Type line | `ConclusionDetailTextLine` | `ConclusionDetailTextLine.swift` *(new)* | `PlaceDetailChain`'s body, moved; Place reads it |
| Title arm | `ConclusionSummaryDisplay` | `ConclusionSummaryDisplay.swift` | `.organization(o)`: `titleSource(o.titleSource, entity: o.entity, name: o.names.first.map { .name($0) })`; `secondary`: the type name, "" for none; `ref`: `o.entity.ref` |
| Section | `WorkspaceSection.organizations` | `WorkspaceSection.swift` | Raw value `organizations`; label `L10n.Workspace.organizationsTitle`; glyph D-12; `ConclusionPageSection.offered` returns `[]`; `isListRoot` with persons, events, places; research label subtitle arm |
| Place | `PlaceRegistry` spec | `PlaceRegistry.swift` | As `.placeDetail`: `section == .organizations && entityId != nil`, `[.conclusionDetail(...)]`, `viewIdentity: { $0.entityId }` |
| Destination | `WorkspaceDestinationHost` | `WorkspaceDestinationHost.swift` | `.organizationDetail` mounts `OrganizationDetailView`, identifier `workspace.destination.organizationDetail` |
| FakeStore | `workspaceNavCounts` | `FakeStore.swift` | Adds `("organization", .organizations)` |

States: loading, failed read, refresh and gone are the shell's. Wide: the shell's centered column (OP-W1). Accessibility: the shell's; the type line reads as text.

### Strings

L10n keys *(new)*:

| Key | English |
| --- | --- |
| `workspace.section.organizations.title` (`L10n.Workspace.organizationsTitle`) | Organizations |
| `conclusions.organization.names` | Names |
| `conclusions.organization.emptyNames` | No names recorded |
| `conclusions.organization.type` | Type |
| `conclusions.organization.noType` | No type recorded (the type line and the empty Type row) |
| `conclusions.organization.noImage` | No image recorded |
| `conclusions.researchLabel.subtitle.organizations` | A custom label to help identify organizations whose researched name is unknown or non-existent. |

## 7. Steps

**STEP-1 — Organization summaries and location in Go**
Files: `core/database/conclusionsummaries/organizations.go` *(new)*, `compose.go`, `order.go`, `display_register.go`, `conclusionsummaries_test.go`, `kinds_internal_test.go`; `core/workspacelocation/workspacelocation.go`, `conclusion.go`, `conclusion_test.go`; `core/vocabkey/vocabkeytest/vocabkeytest.go`.
Do: D-1 – D-5; rename `toponyms` to `keptTexts`; the location entry; `Unbuilt` keeps `LayerSearch` (the wire guard fails until STEP-2: run STEP-1's check on these packages only). T-1, T-2, T-3.
Check: `CGO_ENABLED=1 go test -tags fts5 ./core/database/conclusionsummaries/... ./core/workspacelocation/... ./core/database/searchindex/... ./core/database/promotealign/...` passes.

**STEP-2 — The wire**
Files: `api/proto/engine.proto`, generated code, `api/ffi/handlers/conclusion_summaries.go`, `conclusion_summaries_test.go`, `conclusion_detail_test.go`. Skill: `add-ffi-handler`.
Do: the message and oneof case; `organizationSummaryProto`; the `summaryByKind` entry; `citedOrganization` in the `TestSummaryProtosCarryTitleSource` fixtures. T-4.
Check: `./scripts/generate-proto.sh`; `CGO_ENABLED=1 go test -tags fts5 ./...` passes.

**STEP-3 — Swift summary**
Files: `GenealogyStore.swift`, `GoStore.swift`, `ConclusionSummaryDisplay.swift`, `ConclusionVocabulary.swift`. Skill: `add-swift-test`.
Do: `CatalogOrganizationSummary` (`entity`, `names`, `type: CatalogTermFacts`, `titleSource`, `updated`, `listKey`; `id` is `entity.id`); the enum case, its accessor `organization`, `pictureImageRelPath` "" for it; `mapOrganizationSummary`; the display arms; `SeededPropertyKey.organizationType`. T-5.
Check: `xcodebuild test` passes (the command in `add-swift-test`).

**STEP-4 — Section, location and place**
Files: `WorkspaceSection.swift`, `WorkspaceLocation.swift`, `ConclusionPageSection.swift`, `L10n.swift` (`researchLabelSubtitle`, `organizationsTitle`), `Localizable.xcstrings`, `PlaceID.swift`, `WorkspacePresentationID.swift`, `PlaceRegistry.swift`, `WorkspaceDestinationHost.swift`, `FakeStore.swift`, `api/ffi/swift_vocabulary_test.go`. Skills: `add-workspace-place`, `add-workspace-location`, `add-localized-string`.
Do: the macOS table's section, place and destination rows (the destination mounts `OrganizationDetailView` from STEP-5: add it as an empty `ConclusionDetailPage` configuration here, filled in STEP-5); the "workspace sections" parity row adds `workspacelocation.Organizations`. T-6, T-7.
Check: `CGO_ENABLED=1 go test -tags fts5 ./api/ffi/...` and `xcodebuild test` pass.

**STEP-5 — Shared line and row**
Files: `PlaceDetailView.swift`, `ConclusionDetailTextLine.swift` *(new)*, `PlaceDetailContent.swift`, `ReconciledValueRowModel.swift`. Skill: `add-ui-component`.
Do: D-8. Place reads both; nothing on the Place page changes.
Check: `PlaceDetailTests` pass unchanged.

**STEP-6 — The Organization page**
Files: `OrganizationDetailView.swift` *(new)*, `OrganizationDetailContent.swift` *(new)*, `L10n.swift`, `Localizable.xcstrings`, `macos/ProvenenciaTests/OrganizationDetailTests.swift` *(new)*. Skills: `add-ui-component`, `add-localized-string`.
Do: the macOS table's page and content rows, D-6, D-7, D-9; the Strings. T-8.
Check: `xcodebuild test` passes; the manual check's steps 1–3 against the board.

**STEP-7 — Docs**
Files: `completed.md`, `deployment-plan.md` (map row), this plan (status), `design/S17-D4-organization-page.md` → `design/archive/`, `design/README.md`, `.agents/skills/add-searchable-kind/SKILL.md` and `.agents/skills/add-workspace-place/SKILL.md` where they list the kinds built for a layer.
Do: per the Definition of done.
Check: `python3 scripts/check-plan-docs.py` on the changed docs reports no errors.

Commits: one per behavior. The subject is one full imperative sentence that says what changed for the researcher, ending in a period, like the rest of `git log` ("Restore list scroll after the sort is applied."). No WIP commits.

## 8. Tests

| ID | Layer | File · test | Case: input → expected | Covers |
| --- | --- | --- | --- | --- |
| T-1 | Go | `core/database/conclusionsummaries/conclusionsummaries_test.go` `TestOrganizationSummaries` *(new)* | `fixture.organization(art, names, typ)`: ("Smith","Smith family"; household) → Names both, `Type.Term.Key` household with its label, source name; a label-only handle → source label; a bare one → ref; ("  Smith ") → "Smith"; three handles by `ByIDs` in `organizationListKey` order (named, labelled, ref last) | AC-2.1, D-1, D-2, D-5 |
| T-2 | Go | same file, the existing title-source test over `vocabkeytest.Built(LayerSummaries)`; `TestOrganizationSummaries` ends with `f.C.Graph().Verify()` | Organization runs as a Built kind; the stored organization rows pass `checkDisplay` through `Verify` | AC-2.1, D-3 |
| T-3 | Go | `core/workspacelocation/conclusion_test.go` (table) | `Conclusion("organization", "e4", "ORG-D", "Smith")` → section `organizations`; `TestSectionByKindIsBuilt` passes with the new entry | AC-2.3 |
| T-4 | Go | `api/ffi/handlers/conclusion_summaries_test.go` `TestSummaryProtosCarryTitleSource` (fixture added) and `conclusion_detail_test.go` `TestGetConclusionDetailOrganization` *(new)* | `GetConclusionDetail` on `citedOrganization` → `summary.organization` with names, type key and title source name | AC-2.2 |
| T-5 | Swift | `macos/ProvenenciaTests/ConclusionSummaryDisplayTests.swift` (existing file or *(new)*) `organizationTitlesByNameLabelOrRef` *(new)* | `.organization` with names ["Smith"] and source name → `.name("Smith")`; source label → `.label`; source ref → `.ref`; `namedTitle` nil for ref | AC-2.4 |
| T-6 | Swift | `macos/ProvenenciaTests/PlaceRegistryTests.swift` `organizationDetailResolvesItsPlace` *(new)* | `.organizationDetail(entityId: "e1", ref: "ORG-1", title: "Smith")` → place `.organizationDetail`, keys `[.conclusionDetail(e1)]`, identity "e1"; `WorkspaceSection(id: "organizations")` → `.organizations` | AC-1.1, AC-2.3 |
| T-7 | Swift | `macos/ProvenenciaTests/WorkspaceSidebarSectionsTests.swift` `organizationsCountIsReadButNotListed` *(new)* | FakeStore with one organization → `CatalogCounts.badge(for: .organizations)` 1; Conclude rows stay persons, events, places | AC-2.5, D-11 |
| T-8 | Swift | `macos/ProvenenciaTests/OrganizationDetailTests.swift` *(new)* | Named with two names and household → title "Smith", line "Household" recorded, Names lists both, Type "Household"; label-only → italic label, Names empty text; nothing → ref title, line "No type recorded" not recorded, both rows empty; mixed type field → Type row mixed; no gallery tiles, thumbnail mark `.subjectOrganization` | AC-1.1, AC-1.2, AC-1.3, AC-1.4, D-6, D-7 |

Must stay green: everything `scripts/check-pr.sh` runs. Most likely to break: `TestSwiftVocabularyMatchesGo`, `promotealign` household tests (summaries now titled), Swift tests that switch over `CatalogConclusionSummary` or `WorkspaceSection`.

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
- [ ] PR description: what shipped, AC evidence, the section-root gap until S17-09, deviations, manual check
```

## 10. Manual check

1. On the dogfood project (S17-04 and S17-07's scripts applied), open the 1901 census graph and Promote the Smith household. On its graph card, Open: the Organization page shows "Smith", "Household" under it, Names and Type, at Regular and at Wide (OP-W1). Back returns to the graph.
2. Open each row's provenance sheet: the records behind "Smith" and Household.
3. Add the research label "the Smith household" from the header: the slot shows it, the dialog's subtitle says "organizations".
4. Open Promote on the 1911 graph: the anchor row for the 1901 household shows "Smith" over its `ORG-` ref.
5. Promote an unnamed organization with no type, open it: ref title, "No type recorded" (AC-1.3).
6. Promote a new organization alone, open its page, go Back to its graph and Unpromote its card (its only record, so the handle goes with it). Go Forward to the page: it leaves with "This record no longer exists. It may have been merged into another." (AC-1.5).

## 11. Risks and stop conditions

| Risk | Mitigation |
| --- | --- |
| A Swift switch over `CatalogConclusionSummary` or `WorkspaceSection` outside §4 | The compiler names it; add the arm the table's shape implies, and list it in the Landed note |
| Search reprojection slows with organization rows | Scale: one node read each; `searchindex` suite and S17-07's T-4 stay green |

**Stop and report if:**

- A reader outside §4 switches on primary kind and breaks with the new entry (a test names it).
- `TestHouseholdBudgets` misses a budget after STEP-1.
- The agreed board draws something the macOS table cannot place: a section beyond Details, a members list, an action.
- `checkDisplay` cannot compare organization rows without finishing them (D-3 wrong).

## 12. Open questions

None.

## 13. PR

**Title:** S17-08 — Organization page
**Body:** objective in one sentence; what shipped against each US; AC evidence; the section-root gap until S17-09; deviations from the plan; manual check; `Plan: docs/deployment-plan/spike-17/prs/S17-08-organization-page.md`.
