---
name: add-workspace-place
description: >-
  Registers a Provenencia macOS workspace place (PlaceRegistry + CatalogQueryKey +
  WorkspaceSession cache + destination view). Use when adding or changing a sidebar
  destination, list/detail split, master–detail vocabulary, CatalogQueryKey,
  PlaceRegistry, WorkspaceDestinationHost, warmListQueries, QueryHandle observation,
  or session.apply(location:) — not for navigation history alone (add-workspace-location)
  or Go SQLite queries alone (add-catalog-query).
---

# Add a workspace place (registry + session cache)

A **place** is a restoreable workspace location plus the catalog reads and SwiftUI
presentation it needs. Spike 4 centralizes this in `Features/Workspace/Session/` and
`WorkspaceDestinationHost` — do **not** copy per-view `.task { load() }` /
`reconcileNavigation` from pre-S4 patterns.

Authoritative patterns: [`docs/macos-client-patterns.md`](../../../docs/macos-client-patterns.md) § Workspace session & place registry (this skill is the how-to). Spike 4 decisions: [`docs/deployment-plan/archive/spike-4/README.md`](../../../docs/deployment-plan/archive/spike-4/README.md).

## When this applies

| Change | This skill | Also use |
| --- | --- | --- |
| New sidebar destination / list / detail page | **Yes** | [`add-workspace-location`](../add-workspace-location/SKILL.md) |
| New catalog read cached across navigation | **Yes** | descriptor arm in `CatalogQueryRegistry` (loader, `patches` / `refreshes`, invalidateOn, whenHidden) |
| Omnibar-searchable entity | Partial (location + queries) | [`add-searchable-kind`](../add-searchable-kind/SKILL.md) |
| History-only deep id on existing place | No | `add-workspace-location` |
| Go table SQL / FFI handler | No | `add-catalog-query`, `add-ffi-handler` |

## Checklist

```
- [ ] WorkspaceLocation: optional deep id (+ == ignores ref/title fluff)
- [ ] WorkspaceSection + sidebar + L10n (if new destination)
- [ ] WorkspacePresentationID case + PlaceRegistry Spec (matches, queryKeys, presentation, priority)
- [ ] CatalogQueryKey.Kind.Fixed case + descriptor arm (loader, invalidateOn, whenHidden)
- [ ] WorkspaceDestinationHost switch arm
- [ ] Page layout: PVPageColumns / PVListPage / ConclusionPinnedSideColumn; title is .isHeader; entry stops marked with `pvRegionEntry(rank:)`, the page's files in `ENTRY_FILES`
- [ ] View: warm queries in .task; read queryHandle in body; @Bindable QueryHandle child
- [ ] Model: warm*Queries(); mutations via session.apply
- [ ] go(to:) at row / link / omnibar call sites
- [ ] PlaceRegistryTests (+ session tests for new keys)
- [ ] add-searchable-kind (if omnibar-searchable)
```

## Architecture (three layers)

```text
WorkspaceNavigation.currentLocation     ← where (history)
PlaceRegistry.resolve(location)       ← presentation (the place's identity), query keys
WorkspaceSession QueryHandles         ← what (catalog read cache)
```

Navigation commit (`go`, Back/Forward, restore) calls `session.apply(location:)`,
which warms each key from the resolved place **non-blocking**. Views subscribe to
handles; they do not own fetch-on-appear lifecycle.

### Cache update strategy

| Mechanism | Use when |
| --- | --- |
| **Patch** (`patchCached`, `setQueryValue`, descriptor `patches`) | Overlay after a write that returned enough data. A write that reports its activity patches a list's last-updated cell through a `CatalogQueryPatch.lastUpdated` on that list's descriptor (`patches`, with its own `follows`); no refetch. A created Source type uses `.sourceTypeRow` on `.sourceTypesList`, and a created or relabelled metadata field uses `.metadataFieldRow` on `.metadataFieldsList`, the same generic row patch (`CatalogQueryPatch.row`; a list takes a created row when `CatalogMutation.createsRow` says the mutation creates it). An enriched Source uses `.sourceRow` (an update or a type change; a created or copied Source arrives by the `source_holdings` re-read of its effects) and `.updatedSourceShell()` and `sourcePageWrite()` on the same slots (the Source page's slots; a Source page write's `.wroteSourcePage(sourceId:writes:)` puts each row it returned on the cached page, and a new page row is one `CatalogSourcePageWrite` case). A patch of one per-id cached value (a page, a type's suggestion list) goes through `CatalogQueryPatch.ownKey`, as `updatedSourceShell()`, `sourcePageWrite()`, `evidenceGraphWrite()` and `typeSuggestions()` do. `evidenceGraphWrite()` is the graph's twin of `sourcePageWrite()`: a card's Observation write's `.wroteEvidenceGraph(graphId:writes:)` puts each row it returned (a `CatalogEvidenceGraphWrite` case) into the cached graph, for the graphs the effects report in `patchedEvidenceGraphs`; `ownKey(_:as:coveredBy:_:)` takes the ids the patch gets as `coveredBy` and answers `.needsReload` (a reload, as for a first load in flight) for such a graph whose mutation is missing or names another graph. `patchCached` and `setQueryValue` stay the primitives those slots call. A client mutation carries the rows a write returned and nothing more: what else a write made stale reaches the cache through its `WriteEffects`. A delete reports `Deleted` on its registry entry (`effects.Effect.Deleted`), and a cached value drops the row on `.deleted(entity)` through `CatalogQueryPatch.deletedRows(_:of:)`, which takes any `CatalogRemovableRows` value: a list (`[Row]`, `CatalogListRows`) or a page that holds rows of several entities (the Source page's Artifacts and notes, the Evidence graph's Observations, each a `removeRows(of:ids:)` arm). A new deleted-row kind is `Deleted` on its entry, a `CatalogDeletedEntity` case, one `removeRows` arm and one `deletedRows` line. For a change the write does not describe (a value, title, or membership), pair the patch with `apply` so the descriptor still refetches. |
| **Refresh** (descriptor `refreshes`, a list) | A key follows the ids a write reports, one entry per slot (`CatalogQueryFollows`: `.reads(…)`, `.touchedHandles`, `.evidenceGraphs`, `.patchedEvidenceGraphs`, `.reloadedEvidenceGraphs`, `.source`, `.list(…)`, `.structure`, `.deleted(…)`, `.anyOf([…])`, the union of row slots, and `.excluding(a, b)`, the first slot's ids less the second's: the Conclusion lists and the Sources list re-read the touched rows but not the deleted ones). An entry either reloads some rows and merges them into a warmed value (`CatalogQueryRefresh.merged(follows:as:read:merge:)`, a `.run` entry: the graph list per Source and graph progress per graph, skipped when the value was never warmed; `CatalogQueryRefresh.mergedPart(follows:as:dependsOn:hiddenRunsFor:read:merge:)` beside it for one part of a value that is not rows by id (the graph's memberships and Event titles: one read per key whatever ids were reported); `CatalogQueryRefresh.mergedRows(_:follows:read:)` for a list Go orders: one batch read of the named ids, rows placed by `CatalogListKey` in a `CatalogListRows` (the value such a list caches: the rows in Go's order and an id→key index, so a merge costs the rows it touched; past `indexedMergeLimit` ids it takes one pass, `Array.mergeSorted`); a failed or unmergeable re-read falls back to the key's hidden policy) or revalidates the key. A key that reloads when a write names an id declares `applyHiddenPolicy(follows:ids:)` (or `followsValue` / `followsOwnId`) there, never a block in the registry, which keeps only what a mutation names; a catalog-wide slot (`.list(…)`, `.structure`) names no row and takes only `applyHiddenPolicyOnAny(follows:where:)`, whose filter picks the keys a list moves (default: all). `ids` returns what the key depends on, read from the key (`applyHiddenPolicy(followsOwnId:)` reads the descriptor's `entityId` (`ownId` unless a two-id kind declares it): the citation kinds' graph, a detail page's entity id) or from its cached value (person claims: the graphs they hold a claim on). A refresh whose ids come from the cached value uses `followsValue`, which matches any id until the value arrives. A per-entity page key (detail and the Person sections) uses `CatalogQueryDescriptor.entityPage(kind:load:)`: its value conforms to `CatalogPageValue`, and `CatalogQueryRefresh.followsInputs` declares one `followsValue` refresh per slot of the value's `inputs` (handles on `.touchedHandles`, Evidence graphs on `.evidenceGraphs`, Sources on `.reads(.sourceRecords)`); its own handle reloads it too (`followsOwnId`). A `.run` entry runs for a key that holds a value and is not stale, on screen or not unless it declares `hiddenRunsFor` (then a hidden key runs only for the ids it names and otherwise takes its hidden policy), and holds `isFetching` on the handle while it runs. Every refresh, `.revalidate` or `.run`, reaches a key through one filter: `CatalogQueryRefresh.dependsOn` (nil: any id), read by `concerns(_:_:reported:)`, so a `.run` that does not concern a key is skipped. `WorkspaceSession.revalidatedKeys(for:_:)` names the warmed keys a write revalidates, and `apply` revalidates each once alongside the registry's invalidations. |
| **Invalidate + revalidate** (`session.apply`) | Default after a catalog write. `apply` marks keys stale and reloads any that are already warmed. Features do **not** `session.query` after `apply`. A write returns `WriteEffects` and the app calls `apply(effects)`; when a mutation still names keys the effects cannot (the Source page's own workspace), call `apply(effects, mutation)`, which applies both once and never invalidates a key twice. |
| **Mark stale** (`whenHidden: .markStale`) | A write moves a value the current screen does not show, and refetching on every write is too costly. `apply` flags the warmed key without a refetch (a `.run` refresh still merges into it while it holds a current value; `QueryHandle.isStale`: not settled until it reloads); the next `query` / place visit reloads it, showing the cached frame meanwhile. A visited graph canvas (`evidenceGraph`) and Source page (`sourceWorkspace`) are examples. `whenHidden` (`.revalidate`, `.markStale`) sets what an invalidated key does when its place is not on screen. The per-entity Conclusion keys (detail and the Person sections) are `.markStale`; a kind a deletion drops declares `deletedWith` (`.handle`, `.evidenceGraph`, `.source` or `.sourceType`), and `apply` evicts its hidden keys when `effects.deleted` names the entity. At most `maxHiddenEntities` hidden entities keep keys: every kind that declares `deletedWith` counts, and a key with two ids declares which is the entity's (`entityId`), which `followsOwnId` reads too. |
| **View-held key** (`WorkspaceSession.release`) | A key no place shows, read by one view while it is up (the provenance sheet's renders, `ProvenanceSheetHost`). The view warms it in `.task(id: key)`, reads it with `queryHandle(key)` in `body` (nil reads as loading), and drops it with `session.release(key)` on `onChange(of: key)` (the old key) and `onDisappear`. `release` never drops a key in `visibleKeys`, and an in-flight load of a released key never lands on a new handle. Not `whenHidden`: a policy says what an invalidated key does, not when a key no one shows goes. |
| **Stale-while-revalidate** | Navigation reads — Back, sidebar return; show cached frame, `isFetching` while reloading. Not the only refresh path after a write. A reader that shows a failed reload beside the value it kept reads `handle.reading` (loading, failed, or loaded with an optional `refreshFailure`), not `read`, and draws `PVRetryCallout.readNotice(…message:…)` for a failure with nothing to show and `readNotice(…refreshFailure:…)` for one beside the value (`QueryHandle+RetryCallout.swift`), which passes the handle's `isReading` and `failureRevision` so the notice speaks again for each new failure; a notice that does not retry a handle (Promote, Evidence graph, Source type formats) passes `isRetrying:` and `failureRevision:` to the kit init. A shared vocabulary list is none of these: it draws no notice (see the shared-list paragraph below). |

Do **not** call `session.query()` from view `body` or from model computed properties
that `body` reads every frame — that starves the MainActor and breaks observation.

Do **not** fold a shared list into a page payload (`evidenceGraph` is subjects +
positions + observations; types live on `propertiesWorkspace`). Do **not**
copy catalog lists onto a feature model — observe the handle.

## Steps

### 1. History + location ([`add-workspace-location`](../add-workspace-location/SKILL.md))

Every committed place still flows through `navigation.go(to:)`. This skill assumes
history wiring exists or is added in parallel.

### 2. `WorkspacePresentationID` + `PlaceRegistry` spec

In [`PlaceRegistry.swift`](../../../macos/App/Features/Workspace/Session/PlaceRegistry.swift):

- Add a `WorkspacePresentationID` case (if new place kind): the place's one identity, and the view the host mounts. A primary kind adds none: its list and record places are `.conclusionList(kind)` and `.conclusionDetail(kind)`, built from `EvidencePrimaryKind.allCases` in `PlaceRegistry.conclusionSpecs`, with its facts read from its `PrimaryKindDescriptor`.
- Add `Spec` with **priority** (more specific places beat section roots).
- `matches`: `WorkspaceLocation` predicate (ignore cross-section stray ids).
- `queryKeys`: `[CatalogQueryKey]` for this place (include shared pool keys, e.g. types list on source list).
- A page section declares what it reads once: `ConclusionPageSection.reads(project:entityId:)` lists `ConclusionSectionRead`s, each tagged with a `Role` in the order the place warms them. `.own` is the section's per-entity read (its host draws it); `.companion` is a second per-entity read drawn in its own region; `.supporting` is a shared key the section reads with `session.queryHandle`, so its reload never shows Refreshing. Each role's policy is a switch on `Role` (`showsRefreshing`, `warmsWithPlace`), so a new role must decide both. The `.conclusionDetail` spec appends the warming reads of `location.openPageSection`, and the page's refreshing state follows the `showsRefreshing` ones. A section that reads a list declares it in `reads`, so the place warms the key the section reads.
- `presentation`: `WorkspacePresentationID` for the host router.
- `viewIdentity`: the id the place's view resets on. `WorkspaceDestinationHost` applies `.id(place.viewIdentity)` once for every place; a different value remounts the destination and its `@State` model. Declare the deep id a view is built from (graph, Source, entity or Promote entry key); declare `nil` for list roots and for master–detail places that follow `currentLocation` themselves. Do not add `.id` in a host arm. Do not rebind a model in place on an id change, except for a place with pages: its identity names only what remounts (the Evidence graph's is `sourceId#graphId`), and its pages follow `currentLocation` for their own ids, as `.conclusionDetail` does for its sections and the Citation composer does for its Citation and Artifact (`CitationComposerModel.follow(location:)`), so opening, switching and closing a page never remounts the place.

Extend [`PlaceRegistryTests`](../../../macos/ProvenenciaTests/PlaceRegistryTests.swift):
`registryCoversEveryPresentation`, query key table row for the new place.

### 3. `CatalogQueryKey` + descriptor arm

In `Session/`:

- Add a `Kind.Fixed` case and a `CatalogQueryKey` factory (`.init(.fixed(kind), project, ids)`). A primary kind's list is `Kind.conclusionList(kind)` with the one `conclusionList(project:kind:)` factory, so it adds neither.
- A key over a request with cases puts a tag first in `ids` and reads it back through one accessor preconditioned on its kind (`provenanceSheet`, `provenanceRequest`): one kind, one arm.
- Add one arm on `CatalogQueryKey.Kind.Fixed.descriptor` in [`CatalogQueryRegistry.swift`](../../../macos/App/Features/Workspace/Session/CatalogQueryRegistry.swift): the loader (reading `key.project` and `key.id`, calling `GenealogyStore`), `whenHidden`, and, only when a mutation names the kind, `invalidateOn`, the mutation kinds that bust every cached key of the kind. The switch is exhaustive, so a new kind does not compile until that arm exists.

**One cache owns each list — do not fold a shared list into a page payload.**
A deep page composes its own key plus the shared list keys it reads (see the
`sourcePage` spec), so a vocabulary edit invalidates one list and no pages. The
held `catalogsession` makes the extra RPCs cheap, and the lists are usually already
warm from the sidebar.

**Then tag every mutation whose reply changes any *derived* part of a payload, not
just the part the write names.** A `CatalogTypeSuggestion` carries a whole field
row; `workspace.metadata` is a Go-computed join over the type's suggestions; counts
like `usedBy` / `suggestedFieldCount` move when a different table is written. A count read by one page and moved by writes elsewhere gets its own key instead: `.usedBy(project:kind:)`, which follows its `CatalogUsedByKind.usageList` (the Properties page's used-by counts). The Source type and metadata field lists still carry theirs in the row. A
mutation carries the rows a write returned and nothing more (Batch 9 rule one): what else
the write moved comes from its effects, a keyed read or `deleted`, which the descriptor's
`refreshes` follow. `invalidateOn` names whole kinds: every cached key of a kind whose
`invalidateOn` holds the mutation's kind is busted. A field relabel reaches the boards that
hold the field through `field_boards`, and a Source type change through `source_boards` and
`citation_boards`, not a mutation.

Add [`CatalogQueryRegistryTests`](../../../macos/ProvenenciaTests/CatalogQueryRegistryTests.swift) coverage for load + invalidation (`registry.invalidations`) and the hidden policy (`registry.hiddenPolicy`).

### 4. Presentation + host

- Every new place adds its own `WorkspacePresentationID` case and a host arm; two places never share one (the duplicate check in `registryCoversEveryPresentation` fails otherwise).
- Add arm in [`WorkspaceDestinationHost`](../../../macos/App/Features/Workspace/WorkspaceDestinationHost.swift). The host applies identity from the spec; an arm adds no `.id`.
- List vs detail = **two presentations**, two views (Sources pattern). Master–detail
  vocabulary = one presentation, selection from `currentLocation`'s row id (Fields/Types); their `viewIdentity` is `nil`.

### 5. View + model (observation pattern)

**Shell view** (example: list destination):

```swift
@Environment(WorkspaceSession.self) private var session

var body: some View {
    Group {
        if let handle: QueryHandle<[Row]> = session.queryHandle(listKey) {
            ListContent(handle: handle, model: model)
        } else {
            ProgressView()
        }
    }
    .task { model.warmListQueries() }  // idempotent; navigation may have warmed already
}

private struct ListContent: View {
    @Bindable var handle: QueryHandle<[Row]>
    @Bindable var model: MyModel
    // read handle.status / handle.value so Observation repaints when load completes
}
```

**Keyboard regions and title:** lay the page out with `PVPageColumns`, `PVListPage` or `ConclusionPinnedSideColumn`, so its parts are focus sections (no section between `pvRemembersScroll` and its scroll view), and give the page title `.accessibilityAddTraits(.isHeader)`. Every page of a place also marks its first stops with `.pvRegionEntry(rank:)` on a control (rank 0 the stop a researcher starts at, usually the first, then the first that takes the keyboard with keyboard navigation off; a page wearing `PVListPageHeader` with Add starts at rank 1, the header's Add being rank 0) and adds its files to `ENTRY_FILES` in `scripts/check-region-entries.py`, which `scripts/lint.sh` runs. See **Keyboard regions (S19-25)** in [`docs/macos-client-patterns.md`](../../../docs/macos-client-patterns.md).

**Model rules:**

- `warmListQueries()` calls `session.query(key)` — **only** from `.task`, actions, or tests.
- Display arrays read `session.queryHandle(key)?.value ?? []`.
- A value derived from cached reads for display is built through `session.derived(_:inputs:extra:build:)`, which names the keys and derived values it reads and its plain extras and writes no revision token; a new one is one `DerivedValueID` case and one call (`WorkspaceSession+Derived.swift`).
- CRUD: `session.apply(effects)`, with a `CatalogMutation` only where cache rule 2 keeps one. Every audited write's store call goes through `session.saving { … }`, and its top catch closes as saved on `CatalogSavedWithoutRow` (the write saved and its reply was lost: the session reloaded, toasted, and the save point uses no row). Optional `setQueryValue` overlay; never `query` after `apply`.
- Sidebar badges: they come only from the recount (Sources, plus one Conclusion row per section in the reply's `conclusions` list, read by `WorkspaceSection(id:)`); Configure rows have none.
- A write that changes a sidebar count reports `counts` in `WriteEffects.lists` (Go `effects.ListCounts` on its table's registry entry); `WorkspaceSession.apply` recounts, and the newest recount wins. Features never call `CatalogCounts.refreshAll()`.

**Master–detail selection** (fields): `reconcileSelection(for:)` on
`onChange(of: navigation.currentLocation)` + `onChange(of: handle.status/value)` —
sync apply from history after list is ready; `fallbackToSectionRoot()` if deep id missing.
A page whose read reports its entity gone applies `.leavesForSectionRoot(when:notice:)`, with `notice:` for the toast that says why; a write that deletes the shown entity applies its effects with `session.apply(_:_:leavingPage:)`. That is for a page the deleted entity is the whole of (the Person page, the Source page, the Source type page, whose gone read is `CatalogRowPresence` through `sourceTypePresence(id:)`); a master–detail page keeps its list on screen and applies as usual.

A page whose read is a handle folds it with `ReadPresentation`, passing its own not-found code: it leaves on `.gone` and shows `PVRetryCallout.readNotice` for `.failed` and for a `refreshFailure` beside its content.

**A shared vocabulary list is not a page's own read.** The lists other pages read to work (Properties, connect rules, Source types, metadata fields, credibility grades) are the cases of `WorkspaceSharedList`; `loadOpeningReads` starts each as the project opens and waits for none, and `ensureQuery` reports a first failure once, for the workspace, in a toast. A page built from one never draws a notice of its own for it (no `readNotice`, no Try again): its model exposes `unloadedLists` over `session.unloadedSharedLists(among:)`, and its view draws `SharedListNotLoadedState` in place of the content that needs the list, and disables the actions that need it. The state is not stored: a retry reads as loading, and opening the page again reads the list again. A new shared list is one case and its name.

**Source-style detail:** `SourcePageView` pattern — the host remounts it per Source through `viewIdentity`; a plain `.task` warms the workspace key;
the page reads the handle through `context.workspace` and keeps no copy, as `types` does, so there is one copy to patch; `@Bindable workspaceHandle` syncs the section state (`SourcePageModel.sync(from:)`). Inline drafts are `PVInlineDraft`s a reload does not touch; only the metadata board keeps `resetIfChanged`, which compares the host's last-shown rows (`LiveMetadataBoardHost.takeCachedRows`) with the cached ones.

### 6. Mutations from section models

- Identity/cover/title: `context.applySource(updated, effects:)` → `session.apply(effects, .updatedSource(source))` (patches list + workspace; the effects name the Source's graphs).
- A Source type's page applies `.updatedSourceType(type)` on Save (patch-only, the row patch `sourceTypeRow()`); Delete applies its effects with `leavingPage:`, and the types list drops the row on `.deleted(.sourceType)`, and a suggestion add or remove applies `.wroteTypeSuggestions(typeId:edit:)` (one `typeSuggestions` key per type), whose reply `typeSuggestions()` and `typeSuggestionCount()` patch into the cache with no reload while every cached Source page is marked stale.
- Source type moved: `context.applySource(updated, effects:)` as any identity save; the effects' `source_boards` and `citation_boards` reload the page and its graphs' Citation lists.
- A Source delete applies `apply(effects, leavingPage:)`; a Promote Done applies `apply(effects)`.
- Metadata values: a draft board (`MetadataDraftHost`) writes nothing, and its owner's Save applies the write's reply rows: every page write (board rows of any owner, notes, credibility, Artifacts) applies `context.applyWrite(_:effects:)`, whose `.wroteSourcePage` patch writes the rows into the cached page with no reload, and the effects still reload what they name (the Artifact sheet through `SourceArtifactsSection.show(_:metadata:effects:)`, the graph form's Save, the Source's live board through `LiveMetadataBoardHost.didWrite`); the citation composer's Metadata panel is the same live host over a Citation owner, which patches the cached Citation list with `.wroteCitationBoard` through `CitationComposerContext.applyWrite(_:board:)`, and the write's `citation_boards` read reloads the list that holds the board; the board's views and models live in `Features/MetadataBoard/`; a value created or released on a Source, Artifact or Evidence graph reports `metadata_field_usage`, which the field list's `usedBy` follows.
- Other page edits (notes, credibility): `context.applyWrite([.note(note)], effects:)`; the page's own mutation patches its rows and names no key to reload, and the effects move the lists. Artifact writes (the sheet's Save, create, attach) patch the page and its cache the same way (`SourceArtifactsSection.show`); the Artifact and note deletes apply their effects alone, whose `deleted` ids drop the row (`deletedRows` on `.sourceWorkspace`). An Artifact or an Evidence graph joining or leaving a Source (create, delete, a move), and an Artifact's file changing, report `source_holdings` for that Source: the page's `sourceWorkspace` reloads on it (a hidden page goes stale) and the Sources list re-reads that Source's row by id (`listSources(projectDir:sourceIDs:)`), so no section model re-reads the workspace by hand after an Artifact write; a label or description edit reports neither. A Source's metadata value write reports `source_boards` for it, and the page reloads on that too, so the cached Artifact and graph boards inherit the new value (the owner's own rows stay a patch).
- A Save made of two writes (a new Artifact created, then its file ingested) applies `first.merged(with: second)` once, never `apply` twice: each Source's `source_holdings` then reloads once. `CatalogWriteEffects.merged(with:)` names every field, but the compiler does not enforce it (every field has a default): a new field fails `writeEffectsFieldSetIsPinned` until it is added to `merged(with:)` and `mergedWriteEffectsUnion`.
- Graph writes (`createSubject`, `updateSubject`, `deleteSubject`) and Artifact ↔ graph link writes (`updateArtifact` with `graphIDs`): `session.apply(effects)`; the Evidence graph form's `createEvidenceGraph` / `updateEvidenceGraph` apply their reply rows through `context.applyWrite([.metadataRows(owner:entries:)], effects:)`; and a delete's `property_usage` reloads the Properties page's used-by counts (the citation reads follow the effects).
- Any write under a Source moves its `updated` activity (engine audit scopes). Every write under a Source returns `WriteEffects` with its activity, and `apply(effects)` patches the Sources row in place; the mutations that ride along (`.wroteSourcePage`) never invalidate `sourcesList` or the Conclusion lists — the Sources row follows the effects' `sourceScopes`, each graph's rows follow `evidenceGraphs`, the keyed reads (citation counts and citations by Artifact, graph progress) follow `reads` for only the graphs named, and the Conclusion lists follow `handles`. A new Source child write returns `WriteEffects` (`writeEffectsProto(wrote)` in its handler); the one write that still reports none (the type–field join) keeps its mutation kinds. `createSource` returns `WriteEffects` and is applied with `apply(effects)`, as Copy Source is: the new row reaches the Sources list through the `source_holdings` read the effects report for it.
- A new Conclusion list is a new primary kind: its row conforms to `CatalogConclusionRow` in `CatalogListMerge.swift` naming its kind, its view is a `ConclusionListKind`, and `ConclusionKindPages.swift` maps the kind to it; the key and descriptor follow from `Kind.conclusionList`. See "Adding a primary kind" in [`add-seeded-vocabulary`](../add-seeded-vocabulary/SKILL.md). Go's summaries layer is the `LayerSummaries` row.
- A new list with a last-updated cell: conform its row to `CatalogLastUpdatedRow` and add `.lastUpdated(Rows.self, follows: …)` to its descriptor `patches` (`[Row].self` for a list the app orders, `CatalogListRows<Row>.self` for one Go orders, whose row also conforms to `CatalogListRow` in `CatalogListMerge.swift`).
- Vocabulary CRUD: apply the write's effects; a key that holds a vocabulary label follows its family list (`.list(.sourceVocabulary)` or `.list(.propertyVocabulary)`) through a `refreshes` entry. A Source type delete reports `Deleted` and `metadata_field_usage`, not `source_vocabulary`, so a key counting types follows `deleted` (a row patch) and the field list follows `metadata_field_usage`. A list patch is an
  optimization on top of the reload unless the write reported everything the patch needs (last-updated activity).

### 7. Tests

| Layer | Tests |
| --- | --- |
| Registry | `PlaceRegistryTests`, `CatalogQueryRegistryTests` |
| Session | `WorkspaceSessionTests` (apply location warms keys, cache hit) |
| Host | `WorkspaceDestinationHostTests` (presentation routing) |
| Feature model | FakeStore + `warmListQueries()` / `warmFromSession()` helpers |

[`add-swift-test`](../add-swift-test/SKILL.md) for new Swift test files.

## Do not

- Gate list vs detail on feature-model `openedSourceID` — use `PlaceRegistry` + host
- Put `session.query()` in `body` or computed properties hit every render
- Use empty `onChange` hacks instead of `@Bindable QueryHandle` observation
- Invalidate list + workspace on every title keystroke — patch synchronously
- Skip `PlaceRegistryTests.registryCoversEveryPresentation` when adding `WorkspacePresentationID` cases

## Related

- Navigation history: [`add-workspace-location`](../add-workspace-location/SKILL.md)
- Catalog session / FFI: [`use-catalog-session`](../use-catalog-session/SKILL.md)
- Search hits → location: [`add-searchable-kind`](../add-searchable-kind/SKILL.md)
- macOS UI patterns: [`docs/macos-client-patterns.md`](../../../docs/macos-client-patterns.md) § workspace session

## Debug

- `PROVENENCIA_DEBUG_SESSION_APPLY=1` — log place + query keys on `session.apply(location:)`
- `PROVENENCIA_DEBUG_NAV_TIMING=1` — log timestamp on each `WorkspaceNavigation` commit (DEBUG builds)
