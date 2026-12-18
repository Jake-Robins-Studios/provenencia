# macOS client patterns

## Status

Working notes for the Swift/SwiftUI Mac client. Domain rules and persistence stay in Go ([`application-stack.md`](application-stack.md)). This document is how the Mac UI should be structured so it stays testable and replaceable (a future Windows client should not need these types).

Audience: someone comfortable with JavaScript and Go, new to Apple platforms.

## Folder layout (`macos/App/`)

| Folder | Scope | Examples |
| --- | --- | --- |
| `App/` | Process entry (`ProvenenciaMain` picks the app or the test host), scenes, menus. Stay thin. | `ProvenenciaMain.swift`, `ProvenenciaApp.swift` |
| `Platform/` | Reused for the whole Mac client: store protocol, FFI, fakes, `L10n`, value formatting. Not a screen. | `GenealogyStore`, `GoStore`, `CoreInvoke`, `L10n` |
| `Platform/Generated/` | `protoc` output. Do not edit by hand. | `engine.pb.swift` |
| `DesignSystem/` | Layer roots `Components/` / `Recipes/` / optional `Snowflakes/` — **one folder per control** (e.g. `Components/Button/PVButton.swift`); plus `Tokens/`. See [`DesignSystem/README.md`](../macos/App/DesignSystem/README.md) and [`design-system-layers.md`](design-system-layers.md). No `Core`/`Forms`/`Research` nesting; no loose `.swift` at a layer root. | `Components/Button/`, `Recipes/Marks/` |
| `Features/<Name>/` | One product flow (view + model). Typical home for snowflake helpers (`private`). | `Onboarding`, `Workspace`, `EvidenceGraph`, `CitationComposer` |
| `Features/Catalog/` | Catalog-wide markers and session counts, and product concepts several features share — not a screen. Prefer a product concept over a `Shared/` dump. | `CatalogCounts`, `OriginMarkers`, `MetadataFieldBadges`, `ObservationEntryModel`, `UnpromoteFlow` |
| `Features/CatalogVocabulary/` | Reusable vocabulary-browser shell (list + detail chrome) for Fields, Types, and later vocab destinations. | `VocabularyListPane`, `VocabularyChrome` |
| `Features/Onboarding/` | File vs new, then contributor or names; home stub; relaunch enters the workspace only on an opened project; a failure stays on choose-file with the folder selected. | `OnboardingView` |
| `Features/Workspace/` | Sidebar, toolbar, navigation history, session cache, place registry. | `WorkspaceView`, `WorkspaceSession` |
| `Features/Sources/` | Sources list (an outline of Source and graph rows in a native `Table`) and source page. | `SourcePageView`, `SourcesListView` |
| `Features/Metadata/` | Source metadata-field vocabulary (the Metadata page). | `MetadataView` |
| `Features/SourceTypes/` | Source-type vocabulary. | `SourceTypesView` |
| `Features/Properties/` | Properties and their Subject-type bindings (the Properties page). | `PropertiesView` |
| `Features/EvidenceGraph/` | One Evidence graph, opened by graph id: its cards, and the Citation composer as a page beside them. | `EvidenceGraphView` |
| `Features/GraphCanvas/` | Product-agnostic pan/zoom canvas used by the evidence graph; the Artifact region overlay borrows its `GraphCanvasCoordinates` and drag threshold; the item contract is in its [README](../macos/App/Features/GraphCanvas/README.md#items-appkit-owns-where-items-are). | `GraphCanvasScrollView` |
| `Features/CitationComposer/` | The Citation page of the Evidence graph's place: artifact, locator, transcription, metadata, pictures. | `CitationComposerView` |
| `Features/OCR/` | Reusable on-device text recognition (Vision). Not a screen. | `OCREngine`, `OCRImage` |
| `Features/ArtifactViewer/` | Image and PDF viewer plus region geometry. | `ArtifactViewer` |
| `Features/Names/` | Shared name-value editor. | `NameValueEditorForm` |
| `Features/Dates/` | Shared date-value editor. | `DateValueEditorForm` |
| `Resources/` | Assets, entitlements, bridging header, String Catalogs | `Localizable.xcstrings`, `InfoPlist.xcstrings` |

The Go dylib is written to [`macos/Core/`](../macos/Core/) as a **build artifact** (gitignored). Do not commit `libprovenencia.dylib`.

Open **`macos/Provenencia.xcodeproj`**, not `macos/App`. The latter is the source tree; it is not an Xcode project.

`App/App`, `App/Platform`, `App/Features`, `App/DesignSystem` and `ProvenenciaTests` are synchronized folders: a file on disk there is in the build. `App/Resources` is a classic group. A new top-level folder under `macos/App` is not built until it is added as a synchronized folder; `scripts/check-guidance-names.py` fails until it is.

### UI composition layers

UI building blocks are **components** (content-agnostic `PV*`), **recipes** (Provenencia-specific, reused), or **snowflakes** (one screen). Under each DesignSystem layer root, use **one folder per control** (`Components/Button/…`) — not UI-category nesting and not loose files at the layer root. Public Components/Recipes types use the **`PV` prefix** so they do not collide with SwiftUI/AppKit (`PVButton`, not `Button`). Stop at the highest layer you need. Full model: [`design-system-layers.md`](design-system-layers.md). Agent workflows: `add-ui-component`, `evaluate-ui-component`.

---


## 1. SwiftUI describes UI; Go is the engine

Treat SwiftUI like React: it renders. It does not own SQLite, identity, or genealogy.

```text
SwiftUI View  →  small Swift model / store  →  FFI  →  Go core
```

Views may format strings and enable/disable buttons. They must not open `provenencia.sqlite` or mint UUIDs. Launch and the open picker only `stat` that the catalog file exists (`InstallPaths`); Go still owns a real open.

### Catalog session (workspace)

Go holds one exclusive catalog session per open project and serializes FFI ops ([`.agents/skills/use-catalog-session/SKILL.md`](../.agents/skills/use-catalog-session/SKILL.md)).

- **Enter:** mount `WorkspaceView` and start catalog traffic (`CatalogCounts.refreshAll`, feature loads). First store call opens the session; do **not** gate content on badge refresh.
- **Leave:** `WorkspaceSession.close()` stops the cache's loads and refreshes, then calls `GenealogyStore.closeCatalogSession(projectDir:)`; Close project and Sign out await it after their RPC and before they read or reset, and `WorkspaceView.onDisappear` closes its own session as the fallback.
- **FakeStore:** tracks `heldCatalogProjectDir` (and the close in `script.calls(CoreMethod.closeCatalogSession)`) for unit tests — no real locking.

### Workspace session & place registry (Spike 4)

Navigation history (`WorkspaceNavigation`) answers **where**. The **workspace session** answers **what catalog data is already loaded** for the open project.

```text
go(to: location)  →  navigation stack (sync)
                  →  session.apply(location)  →  PlaceRegistry  →  warm CatalogQueryKeys
WorkspaceDestinationHost  →  presentation id  →  destination view
Destination view  →  reads QueryHandle(s)  →  patches / invalidates on mutate
```

| Piece | Role |
| --- | --- |
| `WorkspaceSession` | Project-scoped cache: get-or-load, in-flight dedupe, patch vs invalidate+revalidate |
| `CatalogQueryRegistry` | Declarative loaders + mutation → cache key map |
| `PlaceRegistry` | `WorkspaceLocation` → presentation (the place's identity), required query keys |
| `WorkspaceDestinationHost` | Routes by presentation (list vs detail are separate views) |
| `QueryHandle` | Observable load state per key (`.ready`, `.loading`, stale `isFetching`; `isStale` = a write moved the value, or a reload behind a value failed, and a reload is owed; a partial patch (`modifyValue`) bumps `revision` and leaves `status` and `error`, so only a whole value clears a failure; `isSettled` = ready, not refetching and not stale; `read` folds value / error / loading and is for a reader that shows only a value or a failure; `reading` is for a reader that shows a refresh failure beside its value (loading, failed, or loaded with an optional `refreshFailure`); `failureRevision` bumps on each failure so a notice can speak again; `isReading` = a first load or a refetch is running) |

**Cache contract (required):**

1. The registry is the only loader. Features do not rebuild a `CatalogQueryKey` payload from `GenealogyStore`.
2. `session.apply(mutation)` patches if the mutation says so, then invalidates and **revalidates every already-warmed key**. Features never `session.query` after `apply`.
   Every audited write's store call goes through `session.saving { … }` (the unaudited ones, a Subject's position and a Source type's suggested fields, cannot report a saved write whose call failed); when the write saved and its call failed (`writes.saved_not_read`), `saving` reloads every warmed key of the project (a visible one reloads, a hidden one follows its `whenHidden`), adds one info toast and throws `CatalogSavedWithoutRow`, which the save point's top catch reads as saved, using no row.
   A write that returns `WriteEffects` is applied with `apply(effects)`; one that also has a mutation naming keys the effects cannot (a Source page's own workspace) is applied with `apply(effects, mutation)`, which patches the moved rows, unions the invalidations (a mutation invalidates whole kinds, every cached key of each kind its `invalidateOn` names), and never invalidates a key twice. Every write under a Source returns its effects, so the Sources list and the Conclusion lists are patched or invalidated from `sourceScopes` (activity: patches the Sources row) and `handles`, never from a blanket mutation trigger; `evidenceGraphs` names the Evidence graphs whose rows changed and reloads each, so a note does not; `patched_evidence_graphs` (`patchedEvidenceGraphs`) is the subset a write moved only through Observation rows, whose reply carries them, so only `reloadedEvidenceGraphs` (`evidenceGraphs` without it) reloads and the card's Observation writes apply `.wroteEvidenceGraph(graphId:writes:)`, which `evidenceGraphWrite()` writes into the cached graph, a patched graph the mutation does not carry reloading whole; `deleted` names the ids the write deleted by entity (its `canonical_entity` entry, read as `deletedHandles`, holds the handles: an Unpromote of a person's last member, a Subject delete of a handle's last member; its `evidence_graph`, `source`, `source_type`, `metadata_field`, `artifact`, `source_note` and `observation` entries hold an Evidence graph, Source, Source type, metadata field, Artifact, Source note or Observation delete, a Source delete naming each of its graphs), and `apply` evicts the hidden keys whose kind declares that entity (`deletedWith`: the per-entity Conclusion keys declare `.handle`, the one-graph keys (`.evidenceGraph`, `.evidenceGraphPositions`, `.citationCounts`) declare `.evidenceGraph`, `.sourceWorkspace` declares `.source`, `.typeSuggestions` declares `.sourceType`; `.citationsByArtifact` declares `.evidenceGraph` through its graph id (`entityId`), which its refreshes read too); `.sourceTypesList`, `.metadataFieldsList`, the Sources list and the Conclusion lists drop a deleted row through `CatalogQueryPatch.deletedRows(_:of:)` on the `.deleted(entity)` slot, as do the Source page (its Artifacts and notes) and the Evidence graph (its Observations), with no read; and `.sourceWorkspace` and `.citationsByArtifact` follow `.deleted(.metadataField)` and the `field_boards` read for the field ids their value holds, the option fields of a requirement included (`applyHiddenPolicy(followsValue:)`), and the Sources list's `source_holdings` re-read skips a deleted Source (`.excluding`); a page that shows a deleted id applies the effects with `apply(_:_:leavingPage:)`, which hides every key, applies (evicting the leaving page's keys), then leaves, as the Source page's delete and the Person page's Unpromote pass `navigation.fallbackToSectionRoot` through `UnpromoteFlow.confirm(session:userID:leavingPage:announce:)`, which leaves only when `deletedHandles` holds its entity; `reads` names the keyed partial reads a write moved (`citations`, `evidence_graph_progress` per graph, `evidence_graphs` per Source, `property_terms` per Property, `source_holdings` per Source (an Artifact or a graph joined or left it, or an Artifact's file changed: the Source page's workspace reloads and its Sources list row is re-read by id), `source_records` per Source, `source_boards` per Source (its metadata values changed, so the Artifact and graph boards below it inherit the new value, or it changed type: the Source page's workspace reloads), `field_boards` per metadata field (a field was rewritten: the Source pages and Citation lists whose boards hold it reload, hidden ones go stale, as for a delete), `citation_boards` per graph (a metadata value moved at any level of the graph, or its Source changed type: the composer's Citation lists reload, since each row holds its Citation's board)) with only the ids they moved for, and each kind's `refreshes` follow its read for those ids alone (the graph list and graph progress re-read just those ids, and the Conclusion lists re-read the `touchedHandles` rows by id, each merged into the warmed value): the Evidence graph keys follow `reloadedEvidenceGraphs`, and the per-entity keys follow their inputs, through their descriptor `refreshes`, revalidated once alongside the registry's invalidations in `apply` (see `add-workspace-place` Refresh). The catalog-wide `lists` and `structure` reach their keys the same way, through `.list(…)` and `.structure` entries on each descriptor; the registry invalidates only what a mutation names. A vocabulary write applies its effects, whose `source_vocabulary` (Source types, metadata fields) or `property_vocabulary` (Properties, terms, subject types, bindings) each label-holding key follows (a Source type delete reports `deleted` and `metadata_field_usage` instead, not `source_vocabulary`, and a citation format write reports `metadata_field_usage` alone: the Metadata fields list follows `metadata_field_usage`, not `source_vocabulary`, its rows arriving by mutation and `deleted`); a term write also reports a `property_terms` read for its Property, which only that Property's term list follows. The mutations rule 2 keeps are the Source-row mutations (`.updatedSource`, patch-only: a type change reports `source_boards` and `citation_boards`), `.createdSourceType` and `.updatedSourceType` (patch-only: `.sourceTypeRow()` on `.sourceTypesList`), `.wroteSourcePage(sourceId:writes:)`, `.wroteCitationBoard(citationId:entries:)` and `.wroteEvidenceGraph(graphId:writes:)` (all patch-only; the Citation board's `citationBoardWrite()` writes the board into the listed Citation of every cached `.citationsByArtifact` list that holds it), `.createdMetadataField` (patch-only: `.metadataFieldRow()` on `.metadataFieldsList`) and `.updatedMetadataField` (patch-only: the row for `.metadataFieldRow()`; the boards that hold the relabelled field follow its `field_boards` read), and the type–field join (`.wroteTypeSuggestions(typeId:edit:)`: unaudited, no effects, so it carries the type's reply, which `typeSuggestions()` (the one `typeSuggestions` key of that type) and `typeSuggestionCount()` patch in, and every cached Source page is marked stale). The Source row's own writes and Promote report their effects too and apply them beside the mutation that carries the row or names the Source page: `createSource` and Copy Source apply their effects alone, whose `source_holdings` read for the new Source puts its row in the Sources list; `updateSource` and `setSourceCover` apply `.updatedSource(source)`, a type change included, whose effects name the boards it restates; a Source page write applies `.wroteSourcePage`, which patches its rows into the cached page; `deleteSource` applies its effects with `apply(_:leavingPage:)`; a Promote Done applies its effects alone. The sidebar recounts when a write's `WriteEffects.lists` has `counts` (a Source or a handle was created, deleted or merged). A Save made of two writes (a new Artifact created, then its file ingested) applies `first.merged(with: second)` once, so each Source's holdings reload once; `merged(with:)` builds the result field by field, but every field has a default, so the compiler does not catch a new `WriteEffects` field left out of it: the field-set test `writeEffectsFieldSetIsPinned` fails until the field is added there and to `mergedWriteEffectsUnion`.
   A registry `whenHidden` policy says what an invalidated key that isn't on screen does ("on screen" is the keys of the place from the last `apply(location:)`, `visibleKeys`): `.revalidate` (the default) reloads it now; `.markStale` keeps the old value and reloads on the next `query`. The People, Events, Places, and Sources lists, a visited graph canvas (`evidenceGraph`), a visited Source page (`sourceWorkspace`) and the Conclusion detail and Person section keys are `.markStale`. A partial re-read (`.run`) merges into a warmed key on screen or not, unless it declares `hiddenRunsFor`: a hidden key then runs only for the ids it names and otherwise takes its hidden policy; `whenHidden` decides what a whole reload does. A key no place shows, held by one view while it is up (`ProvenanceSheetHost`), is warmed in `.task(id: key)`, read with `queryHandle`, and dropped with `WorkspaceSession.release` when the key changes or the view disappears (`release` never drops a key in `visibleKeys`); `whenHidden` does not cover it. A save made away from a list re-reads only the rows it touched in each loaded list; a label edit marks a hidden list stale.
3. `readyValue` waits out in-flight work, then returns `nil` if the key is still stale.
4. `setQueryValue` and `patchCached` are overlays (optimistic drag, a list-row patch). A patch is never a substitute for invalidation **unless the write reported everything the patch needs**: a write that reports its activity (`WriteEffects.revision`, `revision_at`) moves a list's last-updated cell through a `CatalogQueryPatch.lastUpdated` on that list's descriptor (`follows` names the ids), with no read. Invalidation stays for changes the client cannot know (a value, title, or membership changed). A create that returns its row patches list membership the same way (`sourceRow()` replaces the row an `.updatedSource(source)` carries, `sourceTypeRow()` the one a `.createdSourceType(type)` or `.updatedSourceType(type)` carries, `metadataFieldRow()` the one a `.createdMetadataField(field)` or `.updatedMetadataField(field)` carries; each is the generic `CatalogQueryPatch.row`, which appends when `CatalogMutation.createsRow` is true, the one switch a new created-row list extends; a delete drops its row through `deletedRows(_:of:)` on the `.deleted(entity)` slot). A Source page write returns its rows, which `sourcePageWrite()` writes into the page key with no read, and an Observation write returns its rows, which `evidenceGraphWrite()` writes into the graph key (`ownKey(_:as:coveredBy:_:)` answers `.needsReload` for a graph the write patched that the mutation does not carry). Patches go through `WorkspaceSession.patchCached`, so an in-flight load is cancelled and restarted and an older answer cannot overwrite the patch.
5. Views observe handles. Models keep form/interaction state only. Evidence graph cards are a **pure join** of `evidenceGraph` (`EvidenceGraphRows`) and `propertiesWorkspace` types — that join is a `derived` value (`evidenceGraphContent`), not a `CatalogQueryKey`. Where the cards stand is a key of its own (`evidenceGraphPositions`, a cell per Subject), so a card move patches that key alone and the content and the card text built from it stay; `placedEvidenceGraphSnapshot` is the placed snapshot, the content with each card at the positions key's cell, which the canvas reads. The cards come from the positions key alone, and the graph draws only once every one of its reads has answered (`evidenceGraphIsRead`). A view derives display values with `session.derived`, naming its input keys, the derived values it reads and its plain extras, and writes no revision token.
6. If a place reads a key, that key is in `PlaceRegistry.queryKeys`.
7. `getCitation` is the exception: a one-shot into the composer fields draft. Do not cache the open citation.

**Sidebar sections (S9-D1):** the sidebar is built from `WorkspaceSidebarSections` — titled `PVSidebarNav` groups, **Source** and **Conclude** at the top, **Configure** bottom-aligned above the footer. Research rows carry counts; Configure rows carry none. Every destination is a top-level row; a new destination goes into its section's list there, not into the view.

**Keyboard regions (S19-25):** the window has three focus sections, named for VoiceOver: the sidebar "Navigation", the toolbar "Toolbar" and the destination host with its toasts "Page" (`L10n.Workspace.regionNavigation`, `regionToolbar`, `regionPage`). Tab finishes a region before it enters the next. The sidebar's rows take no Tab stop: `WorkspaceSidebar` makes the three groups one `pvKeyboardCursor` stop (a stop only with keyboard navigation on; see *One Tab stop, a cursor inside* below), the cursor moves, not the selection, Return or Space opens the cursor's row through the click's own `open(_:)`, and the row under the cursor draws `pvFocusRing`. The kit's layouts make their slots focus sections (`PVPageColumns` its header band, primary and secondary; `PVListPage` its header, toolbar and content; `ConclusionPinnedSideColumn` its main and side), so a new page gets them by using the kit layouts; a section goes on a view the layout places, never between `pvRemembersScroll` and its scroll view (Wide rule 5, `FocusKeeper`). A page's title carries `.accessibilityAddTraits(.isHeader)`. A named region is `pvFocusRegion(_:)` (one focus section and one VoiceOver group), a window region `workspaceRegion(_:)`, which composes it, publishes the region as a focused value and takes the navigator's moves. Next and Previous Region (⌃`, ⌃⇧`, View menu) go through `WorkspaceRegionCoordinator` and the navigator on `WorkspaceView`: it lands on the region's entry stop by writing its `@FocusState` through `FocusClaim` (whose `settled` reports whether the claim landed), rank by rank, and passes over a region whose stops all refuse; every region and page marks its stops with `pvRegionEntry(rank:)`, the kit's focus points apply it (`pvRegionEntryPoint()`), and `scripts/check-region-entries.py` fails on a destination with none; ⌘K goes through the same coordinator; counts an AppKit first responder (a text area, the graph's cards) as the page, does nothing while a sheet is up, and speaks the region's name.

**One Tab stop, a cursor inside (S19-19).** A list of rows that is one Tab stop uses the kit's `pvKeyboardCursor(ids:cursor:focus:equals:axis:isDisabled:entry:onActivate:spoken:)` (`Components/KeyboardCursor/`, lifted from the sidebar): the container is the one `.focusable` stop, the arrows (`PVListKeyboard`, or ←/→ with `axis: .horizontal`) move a cursor that is not the selection, Return and Space activate the cursor's row, the cursor re-lands on `entry` when it gains focus and its move is spoken; the row under it draws `pvFocusRing`, and the rows themselves take no Tab stop. The sidebar, the graph's toolbar (`EvidenceGraphModel.paletteCursor`) and its Citations list (`listCursor`) use it. The Evidence graph's three page sections (cards, toolbar, Citations: `EvidenceGraphPageSection`) are reached with Control-Tab and Control-Shift-Tab while Keyboard navigation is on, as the Graph menu's Next Section and Previous Section (a menu item sees the key before the window walks its key view loop, which a view's key handler does not reliably beat): the model asks for a section (`sectionRequest`), and the view lands on its entry stop through `FocusClaim` or hands the keys back to the canvas with `GraphCanvasKeysRequest`. Each section is a `pvFocusRegion`, so VoiceOver names it.

**Conclusion keys (Spike 9):**

- The Conclusion lists merge the `touchedHandles` rows by id (`CatalogQueryRefresh.mergedRows`: one `listConclusionSummaries` call for the list's kind, rows placed by Go's `list_key` in a `CatalogListRows`, which keeps an id→key index), on screen or not, and reload whole for `property_vocabulary`. No mutation reaches a Conclusion key.
- **Per-entity keys follow their inputs** (S16-24, S16-25): the detail and the Person section keys reload when a write names a handle, Evidence graph or Source (`source_records`) their value was built from, or their own id. The reads return `inputs` (`CatalogPageInputs`, decoded by `GoStore` onto each value); `entityPage` declares the follow once.
- **Per-entity keys while hidden.** `conclusionDetail` and the Person section keys (claims, family, events, record links) are `whenHidden: .markStale`: a trigger flags the pages that aren't on screen and reloads none of them, so Back shows the last value with "Refreshing" while it reloads. The visible page revalidates as usual. A write that deleted a handle evicts that handle's hidden keys (`deletedWith: .handle`), and one that deleted an Evidence graph, or its Source, evicts the graph's hidden keys (`deletedWith: .evidenceGraph`) and drops its camera and Citations memory; a merged handle's keys go stale and read gone on return. At most `WorkspaceSession.maxHiddenEntities` (50) hidden entities keep keys: every entity a key is deleted with (handles, Evidence graphs, Sources, Source types) counts, a key with two ids through `entityId`; the least recently shown dropped first, every key of an entity together (`apply(location:)`). Each follows its inputs, its own handle and property labels. The three lists are `.markStale` for a whole reload (a label edit): the visible one reloads, the others reload when shown; a handle write merges into each, shown or not.
- **One detail key for every kind.** `conclusionDetail(project:, entityId:)` reads `GetConclusionDetail`: each bound Property's state, every auto-reconciled value with its reason and its `record_counts`, not its records, and the handle's **summary** for its kind (a Person's birth and death, an Event's title and places, a Place's names) in the same call. For a Person it also carries its life rows' owners, keyed by the owning Event or Place (`derivedRows`), with their counts. A provenance sheet reads its row's records with `GetProvenanceRecords` under the `provenanceSheet` key while it is shown. A page's header and default sections use this key alone, so they have one load, one error, and one consistent read; don't add a per-entity summary key beside it. A page section may read its own key, declared in `ConclusionPageSection.reads` (the Person's Family does). `ReconciledValueDisplay` words its states and outcomes.
- **One sectioned detail page.** `ConclusionDetailPage` draws the shared header, then fills everything below it from its `pageSections` slot. The convenience initializer supplies `ConclusionDetailDefaultPageSections` (Details rows, the gallery slot, Place relationship rows), so Event and Place pass only the `userID`: a Conclusion kind passes `userID`, and the page owns the lead model (`ConclusionLeadModel`, which chooses a gallery lead); its toast goes to the viewer's sheet list while the viewer is open, else to the window's; a kind that wants its own sections uses the full initializer rather than a page type of its own. `ConclusionDetailBody.sections` and `ConclusionDetailSection` are the Place hierarchy rows (Part of, Contains, Succession) and are drawn inside the default page section; they are not the page's sections. A kind with sections is offered them by `ConclusionPageSection.offered(by:)` (the Person page: Vitals, Family, Timeline, Gallery, Sources; Vitals ends with the Households and Affiliations blocks, one row per organization drawn from the detail read, with no section or query key of their own); the stored one lives on `WorkspaceLocation.pageSection` (nil is the first), so switching sections pushes history and a reopened project returns to it, and `WorkspaceLocation.openPageSection` is the one shown (stored, else first). The page, not the kind, reads it from navigation, draws the switcher (`PVSegmentedControl`, whose focus handle lands on the selected segment; a switch chosen on it says "{Section} shown." and keeps the keyboard on the switcher when it was in the sections column or on the switcher, `ConclusionPageSectionSwitch`) and pins the header, and passes it to the fill in `ConclusionDetailPageSectionsContext.openPageSection`; the kind's fill is one `switch` over it. A section declares its reads once in `ConclusionPageSection.reads(project:entityId:)`, a list of `ConclusionSectionRead`s tagged own, companion or supporting; the place warms each (`Role.warmsWithPlace`), the switcher's "Refreshing" follows the own and companion ones (`Role.showsRefreshing`), and the section reads the same keys. That section sits on `ConclusionPageSectionHost`, which gets the handle of its `read:` role (own by default), starts the read and draws the spinner, error Callout and empty state around the section's content (Family, the Timeline and Sources; Sources also reads the Source types list as a supporting read, and its record links as a companion read, drawn in its own region by a second host: `read: .companion` and `placement: .column(loadingHeight:)` give it a column's states). A section computes its identifier root once, `ConclusionPageSection.accessibilityIdentifierRoot(pageIdentifier:)`, and passes it down as `accessibilityIdentifierRoot:` to the host and every view that builds an identifier; `ConclusionPageSection.fillsWidth` opts a section into the full-width mode (Timeline, Gallery and Sources). Every long list in a section folds through `PagedFold` (a declared first limit, then pages of 50) and holds its revealed pages in one `PagedFoldState`; the section's "Show N more" (`PVShowMoreRow`) words the next page and, after a key press, claims the keyboard for the first item the page adds through `FocusClaim`; a section applies `.pvScrollsShowMoreReveals()`, or sets its own `PVShowMoreReveal` as the Timeline does, so a keyboard Show more scrolls its first revealed item into view (a pointer click neither moves focus nor scrolls). A `ReconciledValueRow` with more than 21 listed lines folds itself (`ReconciledValueRowModel.listFold`): it keeps its pages in its own `PagedFoldState`, resets them when its lines' ids change, speaks the lines revealed (`accessibilityLabel(pages:)`), and on the press that reveals the last page claims the row's first disclosure stop through `FocusClaim`. A Show more takes its stop in the section's focus state (`PVShowMoreRow.stop`), so Back can give it the keyboard. Back to a page returns to the row it opened from: a row that opens another place calls `navigation.go(to:from:)` with a `ConclusionSectionAnchor`, stored on the entry as `WorkspaceLocation.revisit.sectionAnchor`, and the section gives that row the keyboard once per mount through `conclusionAnchorRestore` (the scroll is the page's own y, restored by its scroll view: `revisit.scrollOffset()`, `pvRemembersScroll`), after its read has settled (`conclusionReadSettled`), answered by the content's `anchorStop(for:)` when the section has a content type, else by a lookup over what it draws (a fold that hides the row gives its Show more; folds stay closed). An anchor that cannot be built is passed as nil and the place still opens.
- **A drawn diagram orders VoiceOver from one list.** A diagram whose items are placed by geometry (`PersonFamilyDiagram`) keeps one ordered list of items per container (`PersonFamilyLayout.Group.items`: tiles, marriage lines, the Show more row) and gives each `accessibilitySortPriority(Double(items.count - index))` inside the container, so an item drawn between two tiles can be read after the second.
- **Detail pages show what was recorded (S9-16).** The detail read returns only the Properties a handle's records speak to. A page names the few rows it always shows, empty or not (a Person: name and the four life rows); every other field appears once recorded.
- **Detail pages share their rows (S9-16).** `ReconciledValueRow` (label · value · state badge · Sources · disclosures) is a snowflake in `Features/Conclusions/`, shared by the Person, Event and Place pages rather than promoted to recipes. Disclosures are kit `PVDisclosureButton`s. Every Details row (Person, Event and Place) ends with a provenance `PVIconButton` (S13-11, S15-31), empty when the row has no records, and `ConclusionDetailRowsSection` presents one `PVProvenanceSheet` (kit recipe `Recipes/ProvenanceSheet/`, S13-36) for all rows on `.pvSheet(item:)`, holding the row's id (`ProvenanceSheetItem`) rather than a snapshot so the sheet follows its row across a refresh and closes when the row goes. A row holds what its records are read with, and `ProvenanceSheetHost` asks for them (`provenanceRequest(entityID:)`) when the sheet opens; `provenanceContent(records:)` builds the `PVProvenanceSheetContent` from the row's header and the read's records. The sheet's table is `PVProvenanceRecordTable`, which folds 50 records at a time with the kit's `PagedFold` and `PVShowMoreRow` (S15-27). A record opens three places through one callback `(Record, PVProvenanceLink)`, mapped by `WorkspaceLocation.provenance(_:_:)`; a link closes the sheet first (`\.pvSheetClose`), so Back lands on the page.
- **Go returns structures; Swift makes text.** Payloads carry NameValues, DateValues, term ids, and title parts — never display strings. Formatting lives in the app (`NameValueDisplay`, `PersonTitleDisplay`, `ReconciledValueDisplay`, `EventTitleDisplay`). Choosing *which* naming-matrix rule titles an Event is a rule, so Go does it (`core/eventtitle`) and sends `EventTitle { rule, parts }`; Swift only fills that rule's template. The engine also chooses every handle's title source (its name, else its label, else its ref: `core/conclusiontitle`) and sends it as `title_source` on each summary; `ConclusionSummaryDisplay` draws it, and no Swift display chooses between name, label and ref.

**View rules (required):**

- Warm loads in `.task { model.warm…Queries() }` or rely on navigation `apply(location:)` — not in `body`.
- Read display data via `session.queryHandle(_)`; observe with `@Bindable var handle: QueryHandle<…>` in a child view.
- Never call `session.query()` from computed properties that `body` reads every frame.

**Mutations:** patch list/detail synchronously when the save response is enough (`updatedSource`); `apply` invalidates+reloads on create/delete/ambiguous busts. Name mutations for the **read model** they change (`.createdSourceType`), not the UI verb. A write that returns `WriteEffects` needs no mutation for what its effects name: the Evidence graph's reload follows `reloadedEvidenceGraphs`, and an Observation write patches it. Stale-while-revalidate is for **navigation reads**, not the only path after a write.

**One cache owns each list.** A payload that duplicates another key's data has to
be invalidated whenever that data changes anywhere, which is a bust with no
natural scope. `GetSourceWorkspace` used to fold in the source-type, credibility-grade,
and metadata-field vocabulary to save catalog opens; once `catalogsession` held the
catalog open, that saved nothing and only meant a field added on the Metadata
page left every open Source page stale. The page now reads those three lists from
their own keys (warmed together by `PlaceRegistry`), so adding vocabulary
invalidates one list and no pages. A Source-vocabulary write reloads the Source
vocabulary lists and no page; a field relabel or delete reaches only the Source pages
whose boards hold the field, through the write's `field_boards` or `deleted`.

Reach for a bust only where a payload is genuinely *derived* rather than duplicated:

- `workspace.metadata` is a Go-computed join (the type's suggestions ∪ stored values,
  filtered by per-source dismissal, in layout order) and each row embeds its field.
  Relabelling a field reports `field_boards` for it, and the cached pages whose
  boards hold it follow it, as a delete does; a type change reports `source_boards`
  for its Source. Changing a type's suggestions can't name which sources are
  affected, so `.wroteTypeSuggestions` busts every cached Source page: a mutation
  invalidates whole kinds. Keep that join in Go; don't rebuild it in Swift to chase
  a narrower key. Each entry also carries the value its owner inherits from a level
  above it, so a Source's own value write reports `source_boards`, which reloads the
  shown Source page and with it the cached Artifact and graph boards below it.
- A `CatalogTypeSuggestion` embeds a whole field row, so a relabel restates suggestion
  lists for types the edit never named.
- Derived counts move when another table is written: `usedBy` / `suggestedFieldCount`
  gate the Delete buttons, so writing a metadata value stales the field list and
  adding a source stales the type list. A count read by one page and moved by writes elsewhere gets its own key instead: `.usedBy(project:kind:)`, which follows its `CatalogUsedByKind.usageList` (the Properties page's used-by counts). The Source type and metadata field lists still carry theirs in the row.

A `setQueryValue` patch is an optimization layered on top of invalidation, never a
substitute for it: it silently no-ops when the key was never cached, and it only
fixes the one row the write returned.

**Unsaved work and row commits.** The window has one list of unsaved work (`PVUnsavedWork`, in the environment as `\.pvUnsavedWork`) and one leave check (`WorkspaceLeaveCheck`, owned by `WindowCoordinators` with the other app-wide objects, which the app delegate holds and the Scene reads; handed to `WorkspaceView`, which resets it when the workspace leaves; the list is set at the window's root, `OnboardingView`, with the window's "Discard changes?" and the Sign out confirm). A page, an inline draft or a sheet with something to lose adds an entry while it is on screen, with `.pvUnsavedWork(_:)`, which removes it on disappear. An entry is **asked**: it reports `.dirty` or `.saving`, a label that reads mid-sentence ("3 Promote decisions"), how to discard and how to show itself (the Source type page builds its in `unsavedEntry`; Promote builds its two, decisions and research labels, in `unsavedEntries`); or it **asks itself**: it raises its own question and answers the check through a reply. `go(to:)`, `goBack()`, `goForward()` and `go(toIndex:)` ask the check; `go(to:)` returns false when a question holds the move or the move waits on a running save, so a caller that clears on commit (the omnibar) keeps its state; `fallbackToSectionRoot()` and `attachProject` do not. Quit (`applicationShouldTerminate`), the window's close (`WindowCloseQuits`, which asks as Quit) Sign out and Close project (`LeaveCommands.signOut` and `.closeProject`, each `run()`, which the menu and choose-file's footer call) ask through `leave(step:onKeepEditing:)`, which beeps and does nothing only while another leave is held and a sheet is up (a sheet's own question is then the held leave's); macOS itself refuses Quit and greys the window's close button while a sheet is attached, so with a sheet up only Sign out, Close project and navigation reach the check; Sign out then asks its own confirm after the check, saying this Mac forgets who the researcher is; with nothing held every `pvSheet` is an entry that asks itself (`PVSheetCloseState`): a clean sheet closes and the leave goes on, a dirty one or one with an inner edit open asks its own "Discard changes?", a running save holds the leave; a held leave that another leave replaces, or that `reset()` drops, ends as Keep editing, so a held Quit is answered. A save in flight holds a leave first: while any entry reports saving (`PVUnsavedEntry.Kind.isSaving`, on either kind of entry), the leave waits with no question up, and once none is saving a covered entry whose save failed (`saveFailed`, on either kind of entry) cancels the leave and shows itself; the wait ends as Keep editing after `WorkspaceLeaveCheck.waitLimit` (30 seconds); work an entry can stop, as Auto Transcribe, stops within the same limit; an entry whose running work the researcher stops ends a waiting leave as Keep editing (`stayAfterStoppedWork()`); and the check sees a settle through `withObservationTracking` over the entries' saving state, for the next waiter to reuse. Then it asks the entries that ask themselves (newest added first, each once per leave), then raises one "Discard changes?" over every dirty asked entry, which names them (`PVConfirmCopy.discardChanges(naming:)`). A save's own navigation goes through `WorkspaceNavigation.goAfterSave(from:to:)`, which does nothing while a leave is held or once the researcher is no longer on the page the save was made from; a form dialog's save returns that navigation as the step from `pvFormDialog(…onSave:)`, which runs once the sheet has gone, with `from` read when Save is pressed. The check holds one step in a `PVDiscardGate`: Discard drops the dirty entries and runs it, Keep editing drops it, runs the Keep editing half given to `go(to:onKeepEditing:)` and shows the first dirty entry. The Citation composer is an asked entry (`unsavedEntry`: dirty fields; `.saving` while its save or Auto Transcribe runs); switching Citation or Artifact in it is a held in-place move (`WorkspaceNavigation.moveInPlace(_:)`, `PendingNavigation.inPlace`), asked like a move, whose step rewrites the entry; use it for a switch that rewrites the history entry, and `refuseReplacement()` for opening another editor within a page; `replaceCurrent`, `fallbackToSectionRoot` and the follows do not ask. Observation, citation-field, and connection writes are separate store calls; nothing deletes an Observation because it was missing from a payload. An editor's draft (a text area or a form) is a `PVInlineDraft` held in the section model that owns the editor, never view `@State`: a reload of the page does not end it (a saved value that changes under an open draft leaves the draft; a draft whose row is gone reads as closed), it ends by its own Save or Cancel, and it adds an asked entry from `unsavedEntry(label:)` while it differs from the saved value or its save runs. Keep editing shows it through `pvShowsOnRequest(draft.showRequest, focus:)` on the editor. An action inside the page that would open another editor over a dirty or saving draft asks `draft.refuseReplacement()` first; a refusal shows the editor and the page announces on `refusalCount`. The Source page installs all its entries once at its root with the list form of `pvUnsavedWork`. A Subject card's open row on the Evidence graph is one: it is a new row (Add property) or an edit of a saved row, `EvidenceCardEntryController` holds its `PVInlineDraft<EvidenceCardRowDraft>` (the target and the values), and `EvidenceGraphView` adds the asked entry ("Occupation on John Hale") while the row differs from empty (a new row) or from the saved row (an edit, `differsAsEdit`) or saves; a click off, another tool or another card's action closes the row with no question; Back, a sidebar item, Promote, Promote all, Open and other navigation ask through the same check. The Properties identity editor still keeps its draft in view state; it is not planned.

**A draft board re-reads its requirements.** A sheet's metadata board (`MetadataDraftHost`) writes nothing, so its rows' citation requirements (what the Source type's formats need, and whether another field answers it) would go stale as the researcher types. After each row write the host calls its `annotate` closure, built by `store.draftBoardAnnotator(…)`: the engine's `getDraftMetadataBoard` with the host's draft laid over the owner's stored values. The host copies only each field's `requirement` onto its own rows; rows, order, values and inherited values stay the draft's. A later write, or the owner's write (`markSaved`), drops an earlier reply. A change is built on copies and assigned once the read returns, so a row keeps its place and its typed text while it is read. A value the engine refuses (`sourcemetadata.invalid` naming the field) never enters the draft: the host leaves its rows as they were and rethrows, so the row stays open with the message, as on a live board (`MetadataDraftHostTests` pins that). A needed field cannot be dismissed in a draft, as in the engine (`draft_board_scenarios.json` pins that). A re-read asked for rows (`MetadataDraftHost.rereadRows`, `MetadataBoardModel.rereadRows(on:)`: a type change on the Copy sheet, whose board follows the type) takes the engine's rows in place of the host's and keeps the baseline and the dismissals, so what the board "changed" is still measured from what it opened with; `markSaved` is the path for rows a write stored and moves the baseline.

Agent workflow: [`.agents/skills/add-workspace-place/SKILL.md`](../.agents/skills/add-workspace-place/SKILL.md).

---

## 2. Views are value types; `body` stays cheap

SwiftUI `View`s are **structs** (copied values), not long-lived class components.

- Put logic in a **model** (`struct` or `@Observable` class), not in `body`.
- `body` should be a pure description of UI from current state, like a React function component without side effects.
- Side effects (create project, I/O) belong in actions the model calls, or in `.task` / button handlers that call the store — not in `body` itself.
- A call whose newer run supersedes an older one (a search, a count, a preview, a load) holds a `LatestCall` (`Platform/LatestCall.swift`), and so does a timer that a restart or a cancel drops (`fire(after:_:)`); its `sleep:` takes a `ManualSleep` in tests; no hand-rolled generation counters.

That is the same split as “don’t put fetch and SQL in the JSX.”

---

## 3. Protocol + fake for the Go core

Do not call the dylib from every view. Introduce a small Swift protocol for application operations, for example `GenealogyStore` with `createProject`, `installIdentity`, and so on.

- **Production:** type that talks protobuf/FFI.
- **Previews and tests:** `FakeStore` in memory.

UI tests and ViewModel tests then run without SQLite or a dylib. Go still tests the real catalog.

---

## 4. AppKit is an escape hatch, not the default

Prefer SwiftUI. Use AppKit (`NSColor`, `NSOpenPanel`, menus, document packages) when Mac-native behavior is not available or is awkward in SwiftUI. Keep the escape in a small wrapper, not scattered `NSViewRepresentable`s in every screen.

`Color(nsColor:)` in the blank window is that pattern at the smallest scale.

---

## 5. Accessibility identifiers if you UI-test

XCUITest finds controls by **accessibility** (label, identifier), not by pixel position.

When a control matters to a UI test, set `.accessibilityIdentifier("onboarding.continue")` (stable, dotted names). Do not query by English title alone if the title will be localized.

Previews (`#Preview`) are Storybook-like. They are not CI tests.

---

## 6. Localization

User-facing Mac UI copy goes through typed `L10n` (`LocalizedStringResource` in [`macos/App/Platform/L10n.swift`](../macos/App/Platform/L10n.swift)). Views and models must not hard-code English (or raw catalog keys).

Agent workflow: [`.agents/skills/add-localized-string/SKILL.md`](../.agents/skills/add-localized-string/SKILL.md). Enforcement when editing Mac UI: [`.cursor/rules/macos-l10n.mdc`](../.cursor/rules/macos-l10n.mdc).

- **Catalogs:** [`Localizable.xcstrings`](../macos/App/Resources/Localizable.xcstrings) for UI strings; [`InfoPlist.xcstrings`](../macos/App/Resources/InfoPlist.xcstrings) for Info.plist TCC/copy keys.
- **Keys:** semantic dotted names (`onboarding.chooseFile.welcomeTitle`), with English in `defaultValue` and in the catalog.
- **Call sites:** `Text(L10n.Onboarding.welcomeTitle)` is fine. When copy is needed as a `String` — `Button` / `TextField` / `Picker` titles on our macOS 14 deployment target (Xcode 16), AppKit, models — use `L10n.string(L10n.…)`. Never `String(localized:)`: resolving a `LocalizedStringResource` that way re-reads and re-parses the whole strings table on every call (~1.5 ms, against ~1 µs for `L10n.string`), which turns into dropped frames when it runs in a view body.
- **Copy with arguments:** a `%@` / `%lld` catalog format (positional `%1$@` when there is more than one argument) filled by an `L10n` format function that returns `String` via `L10n.format(_:_:)`. Never interpolate into a `LocalizedStringResource` (`defaultValue: "\(count) items"`) — `L10n.string` cannot read its arguments. `L10n.format` formats in a locale whose language matches the resolved localization, so plural variations pick the right rules; don't call `String(format:)` on copy yourself. Design-system components take labels as `PVCopy`, which accepts either a static resource or a formatted `String`.
- **Counts:** a count with a noun ("3 fields", "in use on 1 source") is one catalog key with `plural` variations (`one` / `other` in English; other languages add `few`, `many`, …), filled by `L10n.format`. Never pick between singular and plural keys in Swift (`count == 1 ? one : other`) — that only works for English. When the count sits inside a longer string with other arguments, use a catalog substitution (`%1$@ · %#@citations@`). A zero case that reads differently ("no sources yet") can stay its own key. `L10nPluralTests` resolves every plural key in the catalog for one and several, and checks a second language's rules through the same path.
- **Non-translated glyphs / brand / numbers:** use `Text(verbatim:)` (e.g. `/`, `·`, `—`, `›`, `Provenencia`, `"\(index + 1)"`). Bare `Text("—")` or `Text("\(n)")` is treated as a localizable key; with `SWIFT_EMIT_LOC_STRINGS = YES`, Xcode rewrites `Localizable.xcstrings` on build and re-adds junk entries (`%lld`, `%@`, `""`) after you delete them. Same for interpolated accessibility: `Text(verbatim: "\(count)")`, not `Text("\(count)")`. Unlabeled `TextField("", …)` / `Picker("", …)` also extract as `""` — use `TextField(text:prompt:) { EmptyView() }` or `Picker(selection:) { … } label: { EmptyView() }` instead.
- **CI guard:** `scripts/check-localizable-xcstrings.py` (run in `.github/workflows/localizable.yml`) fails on non-dotted keys, `extracted_with_value`, `isCommentAutoGenerated`, `L10n` keys missing from the catalog, multi-argument values without numbered arguments, interpolated `LocalizedStringResource`s, and any `String(localized:)` call.
- **Add a string:** add a `LocalizedStringResource` under `L10n`, use it at the call site, and add the matching key/`en` value in the String Catalog (or build once so extraction can pick it up). Prune unused `L10n` members and catalog keys together.
- **Add a language later:** Xcode → String Catalog → add locale → translate. No call-site changes.
- **Go/FFI errors:** status `1` returns a protobuf `Error` (`code`, `kind`, `params`) — never English prose. Map codes with `L10n.Errors` (`error.<domain>.<name>` catalog keys). Unknown codes use `error.internal.unknown`. Brand name `Provenencia` stays untranslated.

Keep using `.accessibilityIdentifier` for UI tests, not localized titles (§5).

---

## 7. Testing ladder

| Layer | Tool | What belongs there |
| --- | --- | --- |
| Domain, SQLite, identity, project folders | `go test` | Almost all product behavior |
| Path trim, `OnboardingModel`, `InstallPaths` | `ProvenenciaTests` (Swift Testing) | FakeStore + temp folders; no dylib. `scripts/test.sh swift` |
| First-run happy path | One XCUITest later | Optional; needs identifiers |
| Pixel snapshots | Third-party, sparingly | Easy to churn across macOS versions |

Host logic so it can be tested **without** the live Go store. The unit-test bundle still hosts in Provenencia.app. Add a UI-test target when the happy path is worth locking.

CI for Go runs on Linux. Swift tests do not run in CI: `scripts/gate.sh` runs them on the Mac, and must pass there before merge.

---

## 8. Bundle and windows

- **Bundle id** (`app.provenencia`) is the OS identity of the app (defaults, later UTIs), not the product SemVer.
- **`App` / `Scene` / `View`:** process entry and windows vs content inside a window. Keep `ProvenenciaApp` thin (scenes, menus). Screens live in their own files.
- **One `Window` scene.** The app opens one workspace window: no New Window, no window tabs, and closing it quits (`ProvenenciaAppDelegate`). Nothing is built for a second window (Spike 16 Batch 7); several windows are parked in [`ideas/multiple-windows-and-sync.md`](ideas/multiple-windows-and-sync.md). A real `.provenencia` document flow may later use a document scene; do not force that until we open files.

Product version remains [`versioning.md`](versioning.md) (`VERSION` / About box), not the bundle id.

## 9. Window widths: Regular and Wide

The window opens at `PVSpacing.widthWorkspaceDefault` × `heightWorkspaceDefault` (1366 × 900pt, clamped to the screen), which is laptop-shaped. People also stretch it across a large external monitor. A view designed only for the default size then sits in its 1180pt `widthContentMax` column, with a wall of empty space beside it (centered on the Source, Person, Event and Place pages and lists). Every view is designed for both widths.

### The breakpoint

**One breakpoint: 1600pt of pane width.**

| Width class | Pane width | Typical setup |
| --- | --- | --- |
| Regular | below 1600pt | The default window; any MacBook, even full screen; half of a big monitor |
| Wide | 1600pt and up | Full screen or most of a 1920pt-or-wider monitor; a 16" MacBook full screen with the sidebar collapsed |

**Pane width** is what the destination itself gets: the window minus the sidebar (264pt, 78pt collapsed). A page with a side pane (an inspector, a detail pane) plans that pane in its own Wide frame; it does not re-measure. It is not the screen or the window. Read it with `@Environment(\.pvWidthClass)`; `WorkspaceDestinationHost` fills the detail area and measures it once. Collapsing the sidebar can move a view across the line, and that is intended.

Where the numbers come from (points, sidebar open):

| Setup | Window | Pane | Class |
| --- | --- | --- | --- |
| Default window | 1366 | ~1102 | Regular |
| 13"–15" MacBook Air full screen | 1470–1710 | ~1206–1446 | Regular |
| 16" MacBook Pro full screen | 1728 | ~1464 | Regular |
| 4K monitor at "looks like 1920 × 1080" | 1920 | ~1656 | Wide |
| 27" 5K / 1440p monitor | 2560 | ~2296 | Wide |
| 32" 6K monitor | 3008 | ~2744 | Wide |

1600 is also the smallest pane that holds a full `widthContentMax` column (1180), a gap (32), an inspector-width column (`widthInspector`, 340) and two page gutters (2 × 32) without squeezing either column much. Below that, a second column steals from the first.

The breakpoint is a token (`PVSpacing.widthWideBreakpoint = 1600`) and the class is `PVWidthClass` (`Components/WidthClass/PVWidthClass.swift`): `WorkspaceDestinationHost` measures the pane once with `pvMeasuresWidthClass()`, and a page reads `@Environment(\.pvWidthClass)` instead of measuring itself.

A view that chooses its own layout from its own width and builds different content for it (a table column shown or hidden, compact rows, cards inside or under a title) wraps itself in `PVWidthBreakpoints` (`Components/WidthClass/PVWidthBreakpoints.swift`) with its breakpoints and reads `isAtLeast`. The container fills the width it is given, so the layout it builds cannot change the width that chose it, and it redraws only when a breakpoint is crossed. Breakpoints are constants (one per width class when the choice depends on it); the width class still decides bands and page layout. A fit to content (does this row fit) is not a breakpoint; that is `ViewThatFits`. Placing the same subviews beside or stacked is a `Layout`'s job (`PVPageColumnsLayout` with `PVColumnSplit` `.whenNarrow`, or a page `Layout` with a static `arrange`), which keeps view identity and holds no state.

`PVPageColumns` (`Components/PageColumns/PVPageColumns.swift`) is the record-page scaffold: a header slot (scrolling, or pinned), a primary column and an optional secondary column, sized by `PVPageColumnsMetrics.columnWidths`, stacked at Regular, side by side at Wide, and centered by default; a page may pass a `PVColumnSplit` (`split:`) that sets its column widths and keeps its columns side by side while both fit (the Source type page). `ConclusionDetailPage` is built on it, and the Source page (`SourcePageView`: the pinned header over `primaryFill` with `fillSplitSideMax`, and `SourcePageOverviewLayout` placing Metadata in a side column at Wide).

### Rules for Wide

The same six rules are in the [`add-design-brief`](../.agents/skills/add-design-brief/SKILL.md) Paste block, word for word, because Claude Design does not follow links. Change both together.

1. **The extra space does a job.** Show more at once: a second column of supporting content, the detail beside its list, more grid or table columns, an inspector docked open. If the view truly has nothing to add, center its content. Content jammed to one side with empty space beside it is never the Wide design.
2. **Readable things keep their measure.** Prose, forms and the primary column keep their Regular maximum widths, unless the section opts into Page columns' full-width mode (`primaryFill`: at Wide, with no secondary, the primary fills the pane between the gutters and the header keeps its band; with `fillSplitSideMax` the primary and the band are the main-and-side group the page lays out inside it, as the Source page does); its text still keeps its measure. Wide adds columns; it does not stretch text or fields.
3. **Fill the width only with something useful.** A list, table, grid or canvas takes the extra width when Wide has more to show in it: more columns, more cards, the detail beside the list. When it has nothing more to show, it keeps a maximum width (1600pt of content for a list) and is centered, with the page gutters outside it. Empty space stretched between a row's columns is never the Wide design. Cards keep their size and add columns. A table may show an optional column only from its own width, as the Source types list's Description does from 1200pt (`PVTableColumn.minTableWidth`, read through `PVWidthBreakpoints`); the width class still decides bands and page layout.

The Conclusion lists fill the pane at every width (S16-67, user 2026-11-23): the selection and the clickable row run edge to edge.

4. **Same content, same actions.** Width changes arrangement only. Anything in the Wide second column is stacked below, in an inspector, or behind a disclosure at Regular.
5. **Crossing the line keeps state.** Selection, scroll position, focus and unsaved edits survive a resize across 1600.
6. **Past every column's maximum, center the group.** Page gutters are never narrower than at Regular; they take what is left.

Rule 3's list maximum is a token, `PVSpacing.widthListWideMax` (1600pt of content, gutters outside; S15-04 adds it, and Promote's list reads it): a list whose Wide arrangement adds no column, or only a narrow one, centers at that width with hairlines at its sides through `pvListBand(_:)` (`Components/PageColumns/PVPageColumns.swift`), as the Source types list does (S15-49). The Sources list fills the pane as the Conclusion lists do (S16-66, user 2026-11-23): its graphs sit under the title as outline rows, so no band lies empty between them. It is SwiftUI's `Table` (S16-71, `SourcesTable.swift`).

A full-width section's empty, loading and error states keep the page band: apply `pvKeepsPageBand()` (`Components/PageColumns/PVPageColumns.swift`) to them, so they stay centered at `widthContentMax` instead of stretching across a Wide pane. A page that passes `fillSplitSideMax` has a wider band (the main-and-side group); its states sit in the primary, which is that band.

`FocusKeeper` (`Platform/FocusKeeper.swift`, applied with `focusKeeper(...)`, which takes a pure `map` from a stop to the stop that can take the keyboard and a `scroll` that only a claim calls) is how a view keeps rule 5's focus: it hands the keyboard back to the stop that survived a width change, to a fallback when a card was folded away, and to a tile a lazy grid dropped.

### Patterns to reach for

| View shape | Regular | Wide |
| --- | --- | --- |
| List → detail page (Sources, Conclusions, vocabulary) | List; select navigates to the detail (the Conclusion and Sources lists fill the pane at every width, with 56pt gutters at Wide: S16-67, S16-66) | List column (about 420–520pt) and the selected detail side by side. Until a list's redesign brings the detail beside it, the list adds what columns it has (the Source types list's Description column, from a 1200pt table) and centers at `widthListWideMax`; the Sources list adds its Type column at Wide (and drops the type from the ref line) and fills the pane |
| Record / detail page (Source page, Conclusion detail) | One column; supporting sections stacked below | Primary column (≤ `widthContentMax`) plus a secondary column (340–480pt) of supporting content: metadata, linked records, activity, artifacts |
| List with a pinned side column at both widths (Person's Sources) | The rows with the side column beside them while the pane holds the rows' minimum, else stacked under them | The same, the side column up to 720pt; `ConclusionPinnedSideColumn` holds it in view while the rows scroll |
| Grid (artifacts, galleries) | Columns that fit at the card minimum | More columns at the same card size |
| Table | Essential columns | Columns that were hidden at Regular |
| Form / editor | One column at the form measure | Field groups in two columns, or the form beside a live preview or reference panel |
| Canvas (evidence graph, viewer) | Canvas; inspector on demand | Canvas with the inspector docked open |
| List with a side pane (Properties, Metadata) | List and a fixed side pane | The list takes the extra width (more columns), or the side pane widens; drawn in the page's brief |

A view that fits none of these says in its brief what its Wide frame does and why. Briefs carry these rules in their Paste block, because Claude Design does not follow links ([`add-design-brief`](../.agents/skills/add-design-brief/SKILL.md)).
