# S17-16 — Engine-owned title rule

**Status:** Draft
**Spike / slice:** Spike 17 · Slice 1 — Kinds as data
**Map row:** [`../deployment-plan.md`](../deployment-plan.md#pr-map)
**Brief:** — (no chrome change: every title slot keeps its component and styling; three slots that showed less than the rule now show the title the lists show, user 2026-12-01)
**Board:** —
**Depends on:** S17-01 (landed [#1073](https://github.com/Jake-Robins-Studios/provenencia/pull/1073))
**Blocks:** S17-04, S17-15, S18-38
**Branch:** `s17-16-engine-title-rule`
**Version bump:** patch — a refactor with three title fixes; the summary, membership and delete-impact replies change shape, and the app and the dylib ship together ([`docs/versioning.md`](../../../versioning.md))
**Skills to load:** [`add-ffi-handler`](../../../../.agents/skills/add-ffi-handler/SKILL.md), [`add-name-value`](../../../../.agents/skills/add-name-value/SKILL.md), [`add-catalog-delete`](../../../../.agents/skills/add-catalog-delete/SKILL.md), [`add-ui-component`](../../../../.agents/skills/add-ui-component/SKILL.md), [`add-swift-test`](../../../../.agents/skills/add-swift-test/SKILL.md)
**Rules that bind:** `.cursor/rules/go-tests.mdc`, `.cursor/rules/macos-client.mdc`
**Context:** working rules "Organization is a fourth primary kind, and kinds are data" and "The engine owns the title rule" ([map](../deployment-plan.md#kinds-and-vocabulary)); [`working-labels.md` § One rule](../working-labels.md#one-rule-not-one-per-kind); [`macos-client-patterns.md`](../../../macos-client-patterns.md) ("Go returns structures; Swift makes text"); [`conclusion-layer-data-model.md`](../../../conclusion-layer-data-model.md) §6 (the label)
**Planned:** 2026-12-01 against `main` @ `6eafdc8`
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

The engine decides what titles a Conclusion handle: its recorded name, else its working label, else its ref. Each summary carries that title source, and every Swift title display draws it instead of choosing. The Go list order and search read the same rule. Three places that titled a handle with less than the rule allowed now show what the lists show: Promote's already-promoted rows, the membership line on a graph card, and delete-impact rows.

**Why now.** S17-04 adds organization; S17-15's label prompt asks "would this handle be titled by its ref?". Both need one rule in the engine, not a Swift branch per kind (map review K-2).

**What stays.** Every list, page, search hit and provenance line titles each handle as before: plain name, italic label, mono ref. Event titles keep the naming matrix (`core/eventtitle`), and Swift keeps formatting name text and filling the matrix templates.

## 2. User stories

**US-1.** As a contributor adding a primary kind, I declare its title Property in `vocabkey`, and its summaries report their title source through the one rule.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-1.1 | Each primary kind | `vocabkey.TitleProperty(kind)` names its title Property: person `name`, event `event_name`, place `toponym` |
| AC-1.2 | A handle of each built kind with a displayed value of its title Property | Its row's `TitleSource()` is `name` |
| AC-1.3 | The same handle with no title value and label "  Mother of James " | `label`; the label a title reads is "Mother of James" |
| AC-1.4 | The same handle with no title value and a blank label | `ref` |
| AC-1.5 | An Event with no event_name, no subjects, label "the fire" | `label` (matrix row `label`). With a type and nothing else: `name` (matrix row `type`). With nothing: `ref` |

**US-2.** As a researcher, titles read as before everywhere they were already right.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-2.1 | Persons, Events and Places lists; the three pages; omnibar hits; the Person page Timeline and Family; the provenance sheet owner line | The same title and style as before for named, labelled and ref-only handles |
| AC-2.2 | The Persons and Places list order | Unchanged: named rows by name, labelled rows by label, ref-only rows last by ref |
| AC-2.3 | Omnibar search for a labelled nameless Place by its label | Found, the label as the hit title, as before |

**US-3.** As a researcher, a handle reads the same in the three places that showed less.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-3.1 | Promote, with "Map the rest" on, for a graph whose place Subject is promoted to the handle "Leeds" | Its anchor row's target reads "Leeds", not the ref. A person anchor reads its natural-order name, not the raw form |
| AC-3.2 | A promoted place card on the Evidence graph | Its footer reads "Leeds" in plain type. A promoted labelled nameless person: the label in italic. A ref-only handle: the existing open-page copy in italic, as today |
| AC-3.3 | Deleting a person Subject that is the only member of its handle "John Smith" (no label) | The delete-impact sheet's "goes with it" row reads "John Smith", not the ref |

## 3. Scope

| In | Covered by |
| --- | --- |
| `vocabkey` declares each kind's title Property in its kind table | STEP-1, AC-1.1 |
| `core/conclusiontitle`: the rule, the label a title reads, the event matrix's source | STEP-1, AC-1.3 to AC-1.5 |
| Summary rows and `ChainedPlace` report `TitleSource()`; `placeTitle`, `personSortKey` and `matchText` read the rule | STEP-2, STEP-3, AC-1.2, AC-2.2, AC-2.3 |
| `title_source` on the summary wire; Swift's title displays draw it | STEP-4 to STEP-6, AC-2.1 |
| Subject memberships carry their handle's summary; Promote's anchor and the card footer title through it | STEP-4, STEP-7, AC-3.1, AC-3.2 |
| Delete-impact rows for a handle carry its summary; the row titles through it | STEP-4, STEP-8, AC-3.3 |
| `macos-client-patterns.md` names who chooses a title | STEP-9 |

| Out | Home |
| --- | --- |
| Promote's "titled by its ref" flag per row and target | S17-15 (moved there, user 2026-12-01): it calls `conclusiontitle` for the row's Subject and each target |
| The organization kind's title Property entry | S17-04 |
| Evidence-graph Subject titles (`EventTitleDisplay.titleSource(CatalogEventTitle)`, `placed.displayName`) | Not planned: a Subject on a graph is not a Conclusion handle |
| `EvidenceGraphModel.openHandle`'s per-kind switch | S17-17 (kind descriptors); this PR changes only the person case's title call |
| The `Location.Title` deleteimpact sends for a handle row (label, else ref) | Not planned: the page titles itself when it loads |
| `deleteimpact` `titleOrRef` for vocabulary rows (types, terms, fields) | Not planned: they are not Conclusion handles |
| `FakeStore` composing like Go | S18-38 |

## 4. Current state

| Area | Where | Today |
| --- | --- | --- |
| Kind list | `core/vocabkey/vocabkey.go` `PrimaryKinds`, `IsPrimaryKind` | A literal list; no fact about a kind |
| Event matrix | `core/eventtitle/eventtitle.go` `Choose`, `Rule…` | Chooses the Event rule, label and ref included. Correct; nothing maps it to a title source |
| Summary rows | `core/database/conclusionsummaries/compose.go` `Row`; `conclusionsummaries.go` `PersonSummary`, `ChainedPlace`; `events.go` `EventSummary`; `places.go` `PlaceSummary` | No title source |
| List order | `core/database/conclusionsummaries/order.go` `placeTitle`, `personSortKey` | Each picks name else label itself (`placeTitle` untrimmed) |
| Search | `core/database/searchindex/handles.go` `matchText` | "Label fills an empty title": the rule restated |
| Wire | `api/ffi/handlers/conclusion_summaries.go` `personSummaryProto`, `eventSummaryProto`, `placeSummaryProto`, `chainedPlaceProto`; `api/proto/engine.proto` `PersonSummary` (last field 11), `EventSummary` (20), `PlaceSummary` (15), `ChainedPlace` (5) | No title source |
| Memberships | `api/ffi/handlers/promote.go` `ListSubjectMemberships`; `api/ffi/handlers/source_read.go` `membershipsFromGraph`, `keptName`, `namePropertyID`; `core/database/identityclaims/membership.go` `Membership.Name`; `engine.proto` `SubjectMembership.name` (5) | Carries a person's kept name only |
| Delete impact | `core/database/deleteimpact/projectors.go` `projectCanonicalEntity`, `Listed`; `api/ffi/handlers/delete_impact.go` `groupToProto` (also called by `GetUnpromoteImpact`); `engine.proto` `DeleteImpactListed` (4) | A handle row is titled label, else ref |
| Swift displays | `macos/App/Platform/PersonTitleDisplay.swift`, `PlaceTitleDisplay.swift` (`PlaceTitleParts`), `EventTitleDisplay.swift` (`titleSource(_ summary:)`, `untitled`) | Person and Place choose name → label → ref in Swift |
| Swift callers | `macos/App/Features/Conclusions/PersonDetailContent.swift` (title from the detail's fields), `PlaceDetailContent.swift` (`PlaceTitleParts(toponym:…)`), `EventDetailContent.swift`, `ConclusionSummaryDisplay.swift` `title`; `macos/App/DesignSystem/Recipes/ProvenanceSheet/PVProvenanceSheetContent.swift` `ownerLine`; `macos/App/Features/Conclusions/ReconciledValueRowModel.swift` | Read the displays above |
| Swift membership | `macos/App/Platform/GenealogyStore.swift` `CatalogSubjectMembership.name`; `macos/App/Features/EvidenceGraph/EvidenceSubjectCard.swift` `membershipName`; `EvidenceCardView.swift` `paintFooter`; `EvidenceGraphModel.swift` `openHandle`; `macos/App/Features/Promote/PromoteModel.swift` `subjectFacts` (`membership.name?.form ?? membership.entity.ref`) | Persons only; Promote uses the raw form |
| Swift delete impact | `GenealogyStore.swift` `CatalogDeleteImpactListed`; `macos/App/DesignSystem/Recipes/DeleteImpact/PVDeleteImpact.swift` `PVDeleteImpactGroupList`; `DeleteImpactFlow.swift` `ask` | Draws `row.title` |
| Store | `macos/App/Platform/GoStore.swift` `mapPersonSummary`, `mapEventSummary`, `mapPlaceSummary`, `mapChainedPlace`, `listSubjectMemberships`, the `CatalogDeleteImpactListed` map; `FakeStore.swift` `personSummaries`, `listSubjectMemberships` | — |
| Tests | `core/vocabkey/vocabkey_test.go` `TestPrimaryKinds`; `api/ffi/handlers/conclusion_summaries_test.go` `TestListSubjectMembershipsCarriesAutoReconciledName`; `macos/ProvenenciaTests/PersonTitleDisplayTests.swift`, `PlaceTitleDisplayTests.swift`, `EventTitleDisplayTests.swift`, `EvidenceGraphModelTests.swift`, `EvidenceSubjectCardFooterTests.swift`, `PromoteModelTests.swift`, `PVDeleteImpactTests.swift` | Cover today's behavior |

**Precedent.** Search hits (`api/ffi/handlers/search_catalog.go`) and Promote alternatives (`promote_align.go`) already carry a `ConclusionSummary` built with a `Want`, `conclusionsummaries.ByIDs` and `conclusionSummaryProto`, and Swift titles them through `ConclusionSummaryDisplay`. Memberships and delete-impact rows copy that. `eventtitle.Choose` is the precedent for a Go-chosen title with Swift text.

## 5. Decisions

| ID | Decision | Why | Rejected |
| --- | --- | --- | --- |
| D-1 | `vocabkey` holds one declared table of kind facts; `PrimaryKinds()` and `TitleProperty(kind)` read it (Codebase fit). Event's title Property is `event_name`, the matrix's first row. | Working rule: plain kind facts join the declared list | A second map beside `PrimaryKinds` — two lists to keep in step |
| D-2 | The rule lives in a new pure package `core/conclusiontitle`: `Choose(named bool, label string) Source` and `Label(label)` (trimmed); `OfEvent(eventtitle.Rule)` maps `label` → label, `ref` → ref, every other row → name. | One owner, importable by `conclusionsummaries`, `searchindex` and tests; `eventtitle` stays the matrix | Putting it in `vocabkey` — keys only; in `conclusionsummaries` — `searchindex` would reach into a composer for a rule |
| D-3 | `TitleSource()` is a method computed from the row's fields, not a stored field. Person: named when `Name != nil`. Place and `ChainedPlace`: named when a `Names` entry is non-blank. Event: `OfEvent(Title.Rule)`. | A stored field would need cache invalidation; the inputs are on the row | A field filled at compose — a label write would have to reach it |
| D-4 | A stored NameValue always has text: `namevalue.Validate` refuses an empty `Form`, and Swift's `NameValueDisplay` falls back to the form. So `Name != nil` is "named". | Engine and Swift agree without a new name helper | A `namevalue` text check — no case needs it |
| D-5 | `placeTitle` returns the first non-blank name, else `conclusiontitle.Label`, by `TitleSource()`; `personSortKey` uses `conclusiontitle.Label`. `matchText`'s label step makes the label the title exactly when the row's source is `label`; with no row it uses `Choose(false, label)`. | One rule; order and hits unchanged (AC-2.2, AC-2.3) | — |
| D-6 | Wire: enum `ConclusionTitleSource` and `title_source` on the four summary messages; a Go table maps each `Source` to the enum, with a guard test. Swift `CatalogTitleSource` *(new)*; `UNSPECIFIED` decodes as `.ref`. | Swift draws what is sent; an unset field shows the ref, never a guessed name | A string — no exhaustive switch in Swift |
| D-7 | `ConclusionTitleDisplay.titleSource(source:entity:name:)` is the one Swift drawing of a source: `.name` draws the closure's name (the ref if it returns nil), `.label` the trimmed label, `.ref` the ref. Person, Place and Event summary titles call it; `ConclusionTitleDisplay.titleSource(_ summary:…)` is the one switch over summary kinds, and `ConclusionSummaryDisplay.title` calls it. | One drawing; no Swift branch picks a source | Each display keeping its own fallbacks |
| D-8 | Where no summary was sent (a detail or provenance owner with none), the title is `ConclusionTitleDisplay.unsummarized(entity)`: the label, else the ref. It replaces `EventTitleDisplay.untitled`. | With no name sent, label and ref are all there is; one helper, not three | Showing the ref alone — a labelled handle would flicker to its ref |
| D-9 | Pages title from their summary: Person and Place details read `detail.summary`, not their fields. | The page and the list cannot disagree | Keeping field-built titles — a second source of the name |
| D-10 | `SubjectMembership` carries `ConclusionSummary summary = 6`; field 5 is reserved. `ListSubjectMemberships` reads summaries as `promote_align.go` does. | The search-hit precedent; one title for every kind | Adding a title source next to the name — places and events still have no name to draw |
| D-11 | The card footer draws the membership's title when its source is `name` or `label` (label italic), else the existing open-page copy in italic, as today. Promote's anchor title is the membership summary's title text, natural order; with no summary, the ref. | AC-3.1, AC-3.2 (user, 2026-12-01) | — |
| D-12 | `deleteimpact.Listed` gains `PrimaryKind` *(new)*, set by `projectCanonicalEntity` for a primary-kind handle. `groupToProto` takes the catalog's `Summaries` and sets `DeleteImpactListed.summary = 5`; both callers read summaries for their listed handles first. | The projector runs in a transaction with no summary cache; the handler has the catalog | Composing summaries inside `deleteimpact` — it would import the composer |
| D-13 | `PVDeleteImpactGroupList` draws `PVDeleteImpactCopy.rowTitle(row, orders:)`: the summary's title text when present, else `row.title`. `DeleteImpactFlow.ask` gains `orders: NameFormatOrders` and keeps them on `PVDeleteImpactRequest`; each caller passes `session.nameFormat`. | The recipe already reads Platform title displays (provenance sheet); the orders reach it the way `ownerLine`'s do | A SwiftUI environment value — one consumer |
| D-14 | `FakeStore` sets each composed summary's title source with one private helper that calls the same three-way choice; fixtures in tests set `titleSource` where they expect a name or label. | The fake stands in for the engine until S18-38 | A struct default of `.name` — a fake would hide a missing wire field |

**Rules this plan bends.** None. The map's scope entry moves the Promote flag to S17-15 and adds the three title fixes, in this planning commit (user, 2026-12-01).

## 6. Design

### Codebase fit

| New *(this PR adds)* | Kind | Closest existing | Why not reuse or extend it |
| --- | --- | --- | --- |
| `vocabkey.KindFacts` *(new)* `{Kind string; TitleProperty PropertyKey}`, `kindFacts` *(new, unexported table)*, `TitleProperty(kind string) (PropertyKey, bool)` *(new)* | type, table, func | `PrimaryKinds` literal | `PrimaryKinds` now reads the table |
| `core/conclusiontitle` *(new)*: `Source` (`SourceName`, `SourceLabel`, `SourceRef`), `Sources()`, `Choose`, `Label`, `OfEvent` | package | `eventtitle` | The matrix is Event-only; this is the rule every kind shares |
| `Row.TitleSource()` *(new method)* on the three summary types; `ChainedPlace.TitleSource()` *(new)* | method | `Row.LeadPicture` | Same interface |
| `deleteimpact.Listed.PrimaryKind` *(new field)* | field | `Listed.Location.Section` | A section is not a kind; the summary read takes a kind |
| `handlers.titleSourceWire` *(new table)*, `listedSummaries(c, groups) (conclusionsummaries.Summaries, error)` *(new)* | table, func | `gateToProto` switch; `promote_align.go` `Want` loop | One `Source` → enum map with a guard; one read for both impact handlers |
| `ConclusionTitleSource` enum *(new)*; `title_source` on `PersonSummary = 12`, `EventSummary = 21`, `PlaceSummary = 16`, `ChainedPlace = 6`; `SubjectMembership.summary = 6`; `DeleteImpactListed.summary = 5` | proto | `EventTitleRule` | — |
| `CatalogTitleSource` *(new)*; `titleSource` on `CatalogPersonSummary`, `CatalogEventSummary`, `CatalogPlaceSummary`, `CatalogChainedPlace`, `PlaceTitleParts`; `CatalogSubjectMembership.summary`, `CatalogDeleteImpactListed.summary` | Swift types | `CatalogEventTitleRule` | — |
| `macos/App/Platform/ConclusionTitleDisplay.swift` *(new)*: `titleSource(source:entity:name:)`, `titleSource(_ summary:style:locale:orders:)`, `unsummarized(_:)` | Swift enum | `ConclusionSummaryDisplay` (Features) | The provenance sheet and delete-impact recipes read titles; a recipe may read Platform, not Features |
| `EvidenceSubjectCard.membershipTitle(_:orders:) -> PVTitleSource?` *(replaces `membershipName`)* | func | `membershipName` | Renamed: it returns a source, not a name |
| `PVDeleteImpactCopy.rowTitle(_:orders:)` *(new)*, `PVDeleteImpactRequest.orders` *(new)* | func, field | `PVDeleteImpactCopy` | — |

**Builds on.** `eventtitle`'s "Go chooses, Swift fills" split; the search-hit summary pattern; `vocabkeytest`'s guards; `PVTitleSource`.

**Deletes.**
- `SubjectMembership.name` (reserve 5), `identityclaims.Membership.Name`, `keptName`, `namePropertyID` and the `loadPropertyInfo` call in `ListSubjectMemberships` (`loadPropertyInfo` stays for its other callers); `CatalogSubjectMembership.name`; `membershipName` (both overloads).
- `PersonTitleDisplay.titleSource(name:entity:style:orders:)`; `PlaceTitleParts.init(toponym:entity:locale:orders:)`; `EventTitleDisplay.untitled`.
- The name → label → ref branches inside `PersonTitleDisplay` and `PlaceTitleDisplay`; `ConclusionSummaryDisplay.title`'s own kind switch (it delegates).
- `TestListSubjectMembershipsCarriesAutoReconciledName` becomes `TestListSubjectMembershipsCarrySummaries` (T-5).

**Next adds.** S17-04 adds `{Organization, organization_name}` to `kindFacts`; S17-09 gives the organization row `TitleSource()` through `conclusiontitle.Choose`; S17-15 computes its flag with `conclusiontitle` and names the missing Property through `TitleProperty`.

### Reach

| New path or state | Destination | Checked: resets on the new id · handles a missing referent · shows the state |
| --- | --- | --- |
| A membership or impact row whose handle has no summary (an unbuilt kind, a merged handle) | `ConclusionTitleDisplay`, `PVDeleteImpactCopy.rowTitle`, `PromoteModel.subjectFacts` | Card: the open-page copy; Promote: the ref; impact: `row.title` (T-9, T-11) |
| Event and Place memberships now carry a title | `EvidenceSubjectCard` footer, `openHandle` | `openHandle`'s event and place cases keep their titles; only the person case changes its call |

### Scale

At the map's Scale: `ListSubjectMemberships` adds one `ByIDs` per graph, at most ~60 handles (a census graph is ~6), read from the summary cache the Promote proposal already warms. Delete impact adds one `ByIDs` for its listed handles, capped by the impact's listed rows. `TitleSource()` is O(names) per row; list order and search reprojection call it once per row.

### Edges

- **Assumptions.** `named` for a person relies on stored names having a form (D-4); T-2 pins a name with parts and a form. Place `Names` may hold a blank entry; T-2 pins `["  ", "Leeds"]` → name, drawn "Leeds".
- **Neighbors.** An Event with only a type stays `name` (the matrix's `type` row); with a place, `type_at_place`, also `name`; a labelled Event with subjects stays `name`, since subjects outrank the label (T-1). A whitespace-only label is `ref` (AC-1.4); it was already ignored by every Swift display.
- **Removed inputs.** A merged handle has no summary (`ByIDs` skips merged ids): the membership and impact rows fall back as in Reach.
- **Real data.** `kindFacts` covers the three shipped kinds; T-3 checks each against `subjectvocab`'s seeded bindings.
- **Untrusted size.** None — no new list from data the app did not write.

### Schema

None — no catalog change.

### Go core

| Package | Change |
| --- | --- |
| `core/vocabkey` | `kindFacts` and `TitleProperty` (D-1) |
| `core/conclusiontitle` *(new)* | `func Choose(named bool, label string) Source`, `func Label(label string) string`, `func OfEvent(r eventtitle.Rule) Source`, `func Sources() []Source` |
| `core/database/conclusionsummaries` | `Row` gains `TitleSource() conclusiontitle.Source`; `ChainedPlace.TitleSource()`; `placeTitle`, `personSortKey` (D-5) |
| `core/database/searchindex` | `matchText` (D-5) |
| `core/database/deleteimpact` | `Listed.PrimaryKind`, set in `projectCanonicalEntity` when `vocabkey.IsPrimaryType` |

Errors: none new.

### FFI

`api/proto/engine.proto`:

```proto
enum ConclusionTitleSource {
  CONCLUSION_TITLE_SOURCE_UNSPECIFIED = 0;
  CONCLUSION_TITLE_SOURCE_NAME = 1;  // the kind's title Property (an Event: a naming-matrix row)
  CONCLUSION_TITLE_SOURCE_LABEL = 2; // the handle's working label
  CONCLUSION_TITLE_SOURCE_REF = 3;
}
```

Fields as in Codebase fit. Handlers: the four `…Proto` builders set `TitleSource`; `ListSubjectMemberships` and both impact handlers read summaries (D-10, D-12). Regenerate with `./scripts/generate-proto.sh`.

### macOS

| Building block | Component | Home | Notes |
| --- | --- | --- | --- |
| Title of any summary | `PVTitleSource` / `PVTitleText` | `ConclusionTitleDisplay` | D-7 |
| Card footer | painter text, as today | `EvidenceCardView.paintFooter` | D-11 |
| Delete-impact row | `Text(verbatim:)`, as today | `PVDeleteImpactGroupList` | D-13 |

States: no summary → D-8, Reach. Accessibility: `EvidenceSubjectCard` `openHandleAccessibility` reads `membershipTitle(…)?.text`; delete-impact row labels read `rowTitle`.

### Strings

None — no key added or removed.

## 7. Steps

**STEP-1 — Kind facts and the rule**
Files: `core/vocabkey/vocabkey.go`, `vocabkey_test.go`, `core/conclusiontitle/conclusiontitle.go` *(new)*, `conclusiontitle_test.go` *(new)*.
Do: D-1, D-2.
Check: `CGO_ENABLED=1 go test -tags fts5 ./core/vocabkey/... ./core/conclusiontitle/...` passes (T-1, T-3).

**STEP-2 — Summary rows report their source**
Files: `core/database/conclusionsummaries/compose.go`, `conclusionsummaries.go`, `events.go`, `places.go`, `order.go`, `conclusionsummaries_test.go`.
Do: D-3, D-5's list-order half.
Check: `CGO_ENABLED=1 go test -tags fts5 ./core/database/conclusionsummaries/...` passes, `TestListPersons` and the existing order tests unchanged (T-2).

**STEP-3 — Search reads the rule**
Files: `core/database/searchindex/handles.go`, `searchindex_test.go`.
Do: D-5's search half.
Check: `CGO_ENABLED=1 go test -tags fts5 ./core/database/searchindex/... ./core/search/...` passes (T-4).

**STEP-4 — Wire**
Files: `api/proto/engine.proto`, generated code, `api/ffi/handlers/conclusion_summaries.go`, `promote.go`, `source_read.go`, `delete_impact.go`, `core/database/identityclaims/membership.go`, `core/database/deleteimpact/projectors.go`, the handler tests. Skill: `add-ffi-handler`, `add-catalog-delete`.
Do: D-6, D-10, D-12; the Go Deletes.
Check: `./scripts/generate-proto.sh` runs; `CGO_ENABLED=1 go test -tags fts5 ./api/... ./core/database/deleteimpact/...` passes (T-5, T-6, T-7).

**STEP-5 — Swift types and the drawing**
Files: `macos/App/Platform/GenealogyStore.swift`, `GoStore.swift`, `FakeStore.swift`, `ConclusionTitleDisplay.swift` *(new)*, `PersonTitleDisplay.swift`, `PlaceTitleDisplay.swift`, `EventTitleDisplay.swift`. Skill: `add-swift-test`.
Do: D-6 (Swift half), D-7, D-8, D-14.
Check: the app builds; T-8 passes.

**STEP-6 — Swift callers**
Files: `PersonDetailContent.swift`, `PlaceDetailContent.swift`, `EventDetailContent.swift`, `ConclusionSummaryDisplay.swift`, `PVProvenanceSheetContent.swift`, `ReconciledValueRowModel.swift`, list views as the compiler names them; test fixtures that expect a name or label.
Do: D-8, D-9; set `titleSource` on fixtures the compiler or a failing test names.
Check: `xcodebuild test` passes with the existing title tests unchanged in expectation.

**STEP-7 — Memberships**
Files: `EvidenceSubjectCard.swift`, `EvidenceCardView.swift`, `EvidenceGraphModel.swift`, `PromoteModel.swift`, their tests.
Do: D-11.
Check: T-9, T-10 pass.

**STEP-8 — Delete impact**
Files: `PVDeleteImpact.swift`, `DeleteImpactFlow.swift`, the six `deleteImpact.ask` callers, `PVDeleteImpactTests.swift`.
Do: D-13.
Check: T-11 passes.

**STEP-9 — Docs**
Files: `docs/macos-client-patterns.md` ("Go returns structures" bullet: the engine chooses every handle's title source; `ConclusionTitleDisplay` draws it), `completed.md`, `deployment-plan.md` (map row), this plan (status).
Do: per the Definition of done.
Check: `python3 scripts/check-plan-docs.py docs/deployment-plan/spike-17/prs/S17-16-engine-title-rule.md` passes; links resolve.

Commits: one per behavior. The subject is one full imperative sentence that says what changed for the researcher, ending in a period, like the rest of `git log` ("Restore list scroll after the sort is applied."). No WIP commits.

## 8. Tests

| ID | Layer | File · test | Case: input → expected | Covers |
| --- | --- | --- | --- | --- |
| T-1 | Go | `core/conclusiontitle/conclusiontitle_test.go` `TestChoose`, `TestOfEvent` *(new)* | `(true, "x")` → name; `(false, "  Mother of James ")` → label, `Label` → "Mother of James"; `(false, " ")` → ref; each `eventtitle.Rule` → its source, every rule covered | AC-1.3 to AC-1.5, D-2 |
| T-2 | Go | `core/database/conclusionsummaries/conclusionsummaries_test.go` `TestRowsReportTitleSource` *(new)* | For each kind in `vocabkeytest.Built(LayerSummaries)`, a handle with a value of `vocabkey.TitleProperty(kind)` → name; then none and label → label; then neither → ref. Place names `["  ", "Leeds"]` → name, `placeTitle` "Leeds" | AC-1.2 to AC-1.4, D-3 |
| T-3 | Go | `core/vocabkey/vocabkey_test.go` `TestKindFactsArePrimaryKinds` *(new)*; `core/database/subjectvocab` `TestTitlePropertiesAreBound` *(new)* | Every primary kind has one fact, in `PrimaryKinds` order; each title Property is a seeded binding of its kind | AC-1.1, D-1 |
| T-4 | Go | `core/database/searchindex/searchindex_test.go` `TestMatchTextLabelFollowsTitleSource` *(new)* | A labelled nameless Place → title is the label; a named Place with a label → title is the name, label secondary | AC-2.3, D-5 |
| T-5 | Go | `api/ffi/handlers/conclusion_summaries_test.go` `TestListSubjectMembershipsCarrySummaries` *(replaces the name test)* | A person, an event and a place membership each carry a summary of their kind; a person's name and title source match its list row | D-10 |
| T-6 | Go | `api/ffi/handlers/conclusion_summaries_test.go` `TestSummaryProtosCarryTitleSource` *(new)*; `TestTitleSourceWireCoversSources` *(new)* | Each summary proto and a `ChainedPlace` carry the row's source, never `UNSPECIFIED`; every `conclusiontitle.Sources()` value has a wire value | AC-2.1, D-6 |
| T-7 | Go | `api/ffi/handlers/delete_impact_test.go` `TestDeleteImpactListedHandleCarriesSummary` *(new)* | Deleting a named person's only member Subject → the last-member row carries its person summary; `GetUnpromoteImpact`'s deleted handle too; a non-handle row carries none | AC-3.3, D-12 |
| T-8 | Swift | `macos/ProvenenciaTests/ConclusionTitleDisplayTests.swift` *(new)* | Each source × kind draws name, label or ref; `.name` with no name → ref; `unsummarized` label, then ref | D-7, D-8 |
| T-9 | Swift | `EvidenceSubjectCardFooterTests.swift` `membershipTitle…` *(new cases)* | Place membership "Leeds" → `.name("Leeds")`; labelled person → `.label`; ref-only or no summary → nil | AC-3.2, D-11 |
| T-10 | Swift | `PromoteModelTests.swift` `anchorTitlesThroughTheSummary` *(new)* | A place anchor → "Leeds"; a person anchor with given "John", surname "Smith", form "Smith, John" → "John Smith" | AC-3.1 |
| T-11 | Swift | `PVDeleteImpactTests.swift` `rowTitleReadsTheSummary` *(new)* | A row with a person summary → its name; without → `row.title` | AC-3.3, D-13 |
| T-12 | Go | `core/database/conclusionsummaries/conclusionsummaries_test.go` `TestListPersons`, `TestListPersonsSortsBySortedPartsNotForm`; `api/ffi/handlers/conclusion_summaries_test.go` `TestListPlaceSummaries` *(existing, expectations unchanged)* | Named, labelled and ref-only rows → the same order as before | AC-2.2, D-5 |

Must stay green: everything `scripts/check-pr.sh` runs. Most likely to break: `PersonTitleDisplayTests`, `PlaceTitleDisplayTests`, `PersonsListTests`, `PlacesListTests`, `CatalogSearchTests`, `PromoteFlowTests`, `EvidenceGraphModelTests` (fixtures need `titleSource`).

## 9. Definition of done

```
- [ ] Every AC in §2 is true: test name or manual check line for each
- [ ] Every T-# in §8 exists and passes
- [ ] scripts/check-pr.sh prints check-pr: PASS (gofmt, go vet, go test, Xcode tests with no Swift warning, catalog and plan-doc checks)
- [ ] No Out line was implemented; no code outside §4 / §6 was refactored
- [ ] New user-facing copy is in L10n + Localizable.xcstrings; no stale strings left
- [ ] Sweep: each renamed or deleted name `rg`'d by its old, qualified name across `.agents/`, `.cursor/rules/`, `docs/*.md` and `L10n.swift` with no hit left (`membershipName`, `EventTitleDisplay.untitled`, `PlaceTitleParts(toponym:`, `SubjectMembership.name`, `keptName`); `scripts/check-guidance-names.py` passes (check-pr runs it)
- [ ] Every row of **Rules this plan bends** has the user's answer, and its rule is updated
- [ ] UI matches the brief inventory; no new kit primitive unless the brief marks it New
- [ ] Version bump as the header says (VERSION, core/version.go, MARKETING_VERSION together) — or none
- [ ] This plan: Status → Landed in #N (date); a Landed note lists every difference from the plan
- [ ] deployment-plan.md: map row status; completed.md: one short paragraph of what shipped
- [ ] Brief moved to design/archive/ and design/README.md updated (if gated)
- [ ] Domain doc updated if a rule in docs/*.md changed: macos-client-patterns.md (STEP-9)
- [ ] PR description: what shipped, AC evidence, deviations, manual check
```

## 10. Manual check

1. Open the dogfood project. The Persons, Events and Places lists show the same titles, styles and order as on `main`; open one of each page and see the same header title.
2. Omnibar: search a named person, a labelled place and an event; titles as before.
3. Open an Evidence graph with a promoted person, place and event. The place card's footer shows its toponym; the event card's footer shows its title.
4. Open Promote on that graph and turn on "Map the rest": the anchor rows show the same titles as the cards.
5. On the graph, start deleting a promoted person Subject that is its handle's only member (cancel at the sheet): the handle row shows the person's name.

## 11. Risks and stop conditions

| Risk | Mitigation |
| --- | --- |
| A fixture without `titleSource` now draws a ref | STEP-6 sets it where a test expects a name or label; the expectation itself never changes |
| A summary built for the detail and one for the list disagree on the name | D-9 reads one summary; T-6 compares the proto with the list row |

**Stop and report if:**

- An existing title test needs its expected text or style changed to pass (other than adding `titleSource` to its fixture).
- A Go caller reads `identityclaims.Membership.Name` outside `source_read.go` and `promote.go`.
- `PersonDetailContent` or `PlaceDetailContent` loads with `detail.summary` nil for a person or place in any existing test.
- A seeded kind's title Property is not bound to it in `subjectvocab` (T-3).
- `./scripts/generate-proto.sh` cannot run.

## 12. Open questions

None.

## 13. PR

**Title:** S17-16 — Engine-owned title rule
**Body:** The engine chooses every Conclusion handle's title source and Swift draws it; Promote anchors, card footers and delete-impact rows now title handles as the lists do. What shipped against US-1 to US-3; AC evidence; deviations; manual check; `Plan: docs/deployment-plan/spike-17/prs/S17-16-engine-title-rule.md`.
