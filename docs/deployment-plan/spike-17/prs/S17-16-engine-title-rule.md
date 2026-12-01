# S17-16 — Engine-owned title rule

**Status:** Landed in [#1080](https://github.com/Jake-Robins-Studios/provenencia/pull/1080) (2026-12-01)
**Spike / slice:** Spike 17 · Slice 1 — Kinds as data
**Map row:** [`../deployment-plan.md`](../deployment-plan.md#pr-map)
**Brief:** — (no chrome change: every title slot keeps its component and styling; three slots that showed less than the rule now show the title the lists show, user 2026-12-01)
**Board:** —
**Depends on:** S17-01 (landed [#1073](https://github.com/Jake-Robins-Studios/provenencia/pull/1073))
**Blocks:** S17-04, S17-15, S18-38
**Branch:** `s17-16-engine-title-rule`
**Version bump:** patch — a refactor with three title fixes; the summary, membership and delete-impact replies change shape, and the app and the dylib ship together ([`docs/versioning.md`](../../../versioning.md))
**Skills to load:** [`add-ffi-handler`](../../../../.agents/skills/add-ffi-handler/SKILL.md), [`add-catalog-delete`](../../../../.agents/skills/add-catalog-delete/SKILL.md), [`add-workspace-place`](../../../../.agents/skills/add-workspace-place/SKILL.md), [`add-localized-string`](../../../../.agents/skills/add-localized-string/SKILL.md), [`add-ui-component`](../../../../.agents/skills/add-ui-component/SKILL.md), [`add-swift-test`](../../../../.agents/skills/add-swift-test/SKILL.md)
**Rules that bind:** `.cursor/rules/go-tests.mdc`, `.cursor/rules/macos-client.mdc`, `.cursor/rules/swift-tests.mdc` (bent once, §5)
**Context:** working rules "Organization is a fourth primary kind, and kinds are data" and "The engine owns the title rule" ([map](../deployment-plan.md#kinds-and-vocabulary)); [`working-labels.md` § One rule](../working-labels.md#one-rule-not-one-per-kind); [`macos-client-patterns.md`](../../../macos-client-patterns.md) ("Go returns structures; Swift makes text"); [`conclusion-layer-data-model.md`](../../../conclusion-layer-data-model.md) §6 (the label)
**Planned:** 2026-12-01 against `main` @ `6eafdc8`
**Landed:** `PersonTitleDisplayTests.emptyNameFallsBackToLabelThenRef` is `labelThenRefWhenTheEngineSendsNoName`, its empty-name case expecting the ref (D-4, D-7); `PlaceTitleDisplayTests` reads `CatalogPlaceSummary` and `CatalogChainedPlace`, and `PlaceTitleParts` is gone. Fixture labels with edge spaces are trimmed (D-7 draws untrimmed); expected text is unchanged. `FakeStore.listSubjectMemberships` keeps a seeded membership summary and composes a person one only when none is seeded. The graph key adds one `.touchedHandles` refresh (D-12) instead of three `followsInputs` entries, and its registry test expects `[.evidenceGraphs, .touchedHandles]`. Person and Place detail fixtures that expect a name carry a summary with `titleSource` (user, 2026-12-01). The Edges assumption that a Place's `Names` may hold a blank entry did not hold: the composer trims toponyms and drops blanks, so a place is named when `Names` is non-empty, one helper serves both rows, and T-2 pins a padded toponym instead of `["  ", "Leeds"]`.
**Review:** [`S17-16-engine-title-rule.review.md`](S17-16-engine-title-rule.review.md) — Fits with changes / Ready with changes, answered; 2 rounds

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

The engine decides what titles a Conclusion handle: its recorded name, else its working label, else its ref. Each summary carries that title source, and every Swift title display draws it instead of choosing. The Go list order and search read the same rule. Three places that titled a handle with less than the rule allowed now show what the lists show: Promote's already-promoted rows, the membership line on a graph card, and the delete and unpromote confirms that name the record going with a Subject.

**Why now.** S17-04 adds organization; S17-15's label prompt asks "would this handle be titled by its ref?". Both need one rule in the engine, not a Swift branch per kind (map review K-2).

**What stays.** Every list, page, search hit and provenance line titles each handle as before. Swift keeps formatting names and filling the Event matrix templates.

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
| AC-3.3 | Deleting, or unpromoting, a person Subject that is the only member of its handle "John Smith" (PER-7KD45) | The confirm names it "John Smith (PER-7KD45)"; a labelled nameless handle "Mother of James (PER-…)"; a ref-only handle "PER-…" as today (user, 2026-12-01) |

## 3. Scope

| In | Covered by |
| --- | --- |
| `vocabkey` declares each kind's title Property in its kind table | STEP-1, AC-1.1 |
| `core/conclusiontitle`: the rule, the label a title reads, the event matrix's source | STEP-1, AC-1.3 to AC-1.5 |
| Summary rows and `ChainedPlace` report `TitleSource()`; `placeTitle`, `personSortKey` and `matchText` read the rule | STEP-2, STEP-3, AC-1.2, AC-2.2, AC-2.3 |
| `title_source` on the summary wire; Swift's title displays draw it | STEP-4 to STEP-6, AC-2.1 |
| Subject memberships carry their handle's summary; Promote's anchor and the card footer title through it | STEP-4, STEP-7, AC-3.1, AC-3.2 |
| Delete-impact rows for a handle carry its summary; the confirm's handle lines title through it | STEP-4, STEP-8, AC-3.3 |
| The Evidence graph key follows its member handles, so card footers and anchors refresh on a title change | STEP-7 |
| `macos-client-patterns.md` names who chooses a title | STEP-9 |

| Out | Home |
| --- | --- |
| Promote's "titled by its ref" flag per row and target | S17-15 (moved there, user 2026-12-01): it calls `conclusiontitle` for the row's Subject and each target |
| The organization kind's title Property entry | S17-04 |
| Graph Subject titles (`EventTitleDisplay.titleSource(CatalogEventTitle)`, `placed.displayName`) | Not planned: not Conclusion handles |
| `EvidenceGraphModel.openHandle`'s per-kind switch | S17-17 |
| The `Location.Title` deleteimpact sends for a handle row (label, else ref) | Not planned: the page titles itself when it loads |
| The Unpromote leave toast (`deletedAnnouncement(ref:)`) naming a title | Not planned: it names the record already gone |
| `deleteimpact` `titleOrRef` for vocabulary rows (types, terms, fields) | Not planned: they are not Conclusion handles |
| `FakeStore` composing like Go, and its title choice | S18-38 (its map row gains the title choice in this commit) |
| Other `"event_name"` literals | Not planned |

## 4. Current state

| Area | Where | Today |
| --- | --- | --- |
| Kind list | `core/vocabkey/vocabkey.go` `PrimaryKinds`, `IsPrimaryKind` | A literal list; no fact about a kind |
| Event matrix | `core/eventtitle/eventtitle.go` `Choose` | Correct; nothing maps its rule to a title source |
| Summary rows | `core/database/conclusionsummaries/compose.go` `Row`; `conclusionsummaries.go` `PersonSummary`, `ChainedPlace`; `events.go` `EventSummary`; `places.go` `PlaceSummary` | No title source |
| List order | `core/database/conclusionsummaries/order.go` `placeTitle`, `personSortKey` | Each picks name else label itself (`placeTitle` untrimmed) |
| Search | `core/database/searchindex/handles.go` `matchText` | "Label fills an empty title": the rule restated |
| Wire | `api/ffi/handlers/conclusion_summaries.go` `personSummaryProto`, `eventSummaryProto`, `placeSummaryProto`, `chainedPlaceProto`; `api/proto/engine.proto` `PersonSummary` (last field 11), `EventSummary` (20), `PlaceSummary` (15), `ChainedPlace` (5) | No title source |
| Memberships | `api/ffi/handlers/promote.go` `ListSubjectMemberships`; `api/ffi/handlers/source_read.go` `membershipsFromGraph`, `keptName`, `namePropertyID`; `core/database/identityclaims/membership.go` `Membership.Name`; `engine.proto` `SubjectMembership.name` (5) | Carries a person's kept name only |
| Delete impact | `core/database/deleteimpact/projectors.go` `projectListed`, `projectKind`, `projectCanonicalEntity`, `titleOrRef`; `kinds.go` `Listed`; `cascades.go` `lastMemberEdge` (a handle that goes with a Subject is a **cascade**); `api/ffi/handlers/delete_impact.go` `GetDeleteImpact`, `reportToProto`, `groupsToProto`, `groupToProto` (also called by `promote.go` `GetUnpromoteImpact`); `engine.proto` `DeleteImpactListed` (4) | A handle row's title is label, else ref |
| Label write | `core/database/canonicalentities/canonicalentities.go` `InsertTx` | Trims with `strings.TrimSpace` |
| Swift displays | `macos/App/Platform/PersonTitleDisplay.swift`, `PlaceTitleDisplay.swift` (`PlaceTitleParts`), `EventTitleDisplay.swift` (`titleSource(_ summary:)`, `untitled`) | Person and Place choose name → label → ref in Swift |
| Swift callers | `macos/App/Features/Conclusions/PersonDetailContent.swift` (title from the detail's fields), `PlaceDetailContent.swift` (`PlaceTitleParts(toponym:entity:locale:orders:)`), `EventDetailContent.swift`, `ConclusionSummaryDisplay.swift` (Features; it imports only Foundation and calls only Platform types); `macos/App/DesignSystem/Recipes/ProvenanceSheet/PVProvenanceSheetContent.swift` `ownerLine`; `macos/App/Features/Conclusions/ReconciledValueRowModel.swift` | Read the displays above |
| Swift membership | `macos/App/Platform/GenealogyStore.swift` `CatalogSubjectMembership.name`; `macos/App/Features/EvidenceGraph/EvidenceSubjectCard.swift` `membershipName`; `EvidenceCardView.swift` `paintFooter`; `EvidenceGraphModel.swift` `openHandle`; `macos/App/Features/Promote/PromoteModel.swift` `subjectFacts` (`membership.name?.form ?? membership.entity.ref`) | Persons only; Promote uses the raw form |
| Swift delete impact | `macos/App/DesignSystem/Recipes/DeleteImpact/PVDeleteImpact.swift` `PVDeleteImpactCopy.cascadeLines`, `confirmCopy`, `PVDeleteImpactRequest`; `DeleteImpactFlow.swift` `ask`; `macos/App/Features/Catalog/Unpromote/UnpromoteFlow.swift` `message` | Handle cascades are joined refs in the confirm sentence |
| Graph key | `macos/App/Features/Workspace/Session/CatalogQueryRegistry.swift` `case .evidenceGraph` | Follows `.evidenceGraphs` only, not its member handles |
| Store | `macos/App/Platform/GoStore.swift` `mapPersonSummary`, `mapEventSummary`, `mapPlaceSummary`, `mapChainedPlace`, `listSubjectMemberships`, the `CatalogDeleteImpactListed` map; `FakeStore.swift` `personSummaries`, `listSubjectMemberships` | — |
| Tests | `core/vocabkey/vocabkey_test.go` `TestPrimaryKinds`; `macos/ProvenenciaTests/EventTitleDisplayTests.swift` `untitledIsLabelThenRef`; `EvidenceGraphModelTests.swift` (line 2168 reads `membershipName`); `api/ffi/handlers/conclusion_summaries_test.go` `TestListSubjectMembershipsCarriesAutoReconciledName`; `macos/ProvenenciaTests/PersonTitleDisplayTests.swift`, `PlaceTitleDisplayTests.swift`, `EventTitleDisplayTests.swift`, `EvidenceGraphModelTests.swift`, `EvidenceSubjectCardFooterTests.swift`, `PromoteModelTests.swift`, `PVDeleteImpactTests.swift` | Cover today's behavior |

**Precedent.** Search hits (`api/ffi/handlers/search_catalog.go`) and Promote alternatives (`promote_align.go`) already carry a `ConclusionSummary` built with a `Want`, `conclusionsummaries.ByIDs` and `conclusionSummaryProto`, and Swift titles them through `ConclusionSummaryDisplay`. Memberships and delete-impact rows copy that. `eventtitle.Choose` is the precedent for a Go-chosen title with Swift text.

## 5. Decisions

| ID | Decision | Why | Rejected |
| --- | --- | --- | --- |
| D-1 | `vocabkey`'s declared kind table holds each kind's title Property (Codebase fit). Event's is `event_name`, the matrix's first row, as the new constant `PropertyEventName`. | Working rule: plain kind facts join the declared list | A second map beside `PrimaryKinds` — two lists to keep in step |
| D-2 | The rule is the pure package `core/conclusiontitle` (Codebase fit). `conclusiontitle` imports nothing. `Label` is the one label normalizer: `InsertTx`, `eventtitle.Choose`, `matchText` and `projectCanonicalEntity` call it instead of `strings.TrimSpace` or the raw label, and S17-14's `SetLabel` will. `eventtitle.Rule.TitleSource()` maps `label` → label, `ref` → ref, the rest → name. | One owner every reader and the write import; `eventtitle` depends on it, not the reverse | `vocabkey` — keys only; `conclusionsummaries` — search would import a composer |
| D-3 | `TitleSource()` is computed from the row, not stored. Person: named when `Name != nil`. Place and `ChainedPlace`: a non-blank `Names` entry. Event: `Title.Rule.TitleSource()`. | A stored field would need cache invalidation; the inputs are on the row | A field filled at compose — a label write would have to reach it |
| D-4 | A stored NameValue always has text: `namevalue.Validate` refuses an empty `Form`, and `NameValueDisplay` falls back to the form. So `Name != nil` is "named". | Engine and Swift agree with no new helper | A `namevalue` text check — no case needs it |
| D-5 | `placeTitle` reads `TitleSource()`. `personSortKey` uses `conclusiontitle.Label`. In `searchindex`, each `matcherByKind` entry also returns its row's `TitleSource()` (`conclusiontitle.Choose(false, h.label)` when the summary is missing); `matchText` makes `conclusiontitle.Label(h.label)` the title when that source is `label` and the matcher's title is empty; otherwise a non-blank, distinct label is secondary, as today. (A labelled Event's matcher already returns the label.) | One rule; order and hits unchanged (AC-2.2, AC-2.3) | Re-reading `summaries` in `matchText` — a second lookup per handle |
| D-6 | Swift decodes `UNSPECIFIED` as `.ref`. The wire map is a table with a guard, as `eventTitleRules` is. `EventSummary.title_source`'s proto comment says it is derived from `title.rule`. | An unset field shows the ref, never a guessed name | A string on the wire — no exhaustive Swift switch |
| D-7 | `ConclusionSummaryDisplay` moves to `macos/App/Platform/` and becomes the one Swift drawing of a title source (Codebase fit): `.name` draws the kind's name, the ref if there is none; `.label` and `.ref` draw what was sent, untrimmed. Person, Place and Event displays call it. | Recipes read Platform; one type for S17-09's organization case | A new `ConclusionTitleDisplay` — two kind switches |
| D-8 | With no summary sent, the title is `ConclusionSummaryDisplay.unsummarized(entity)`: the label, else the ref. It replaces `EventTitleDisplay.untitled` and is the only Swift fallback. | With no name sent, label and ref are all there is | The ref alone — a labelled handle would flicker to its ref |
| D-9 | Pages title from `detail.summary`, not their fields. A Person or Place detail with no summary uses D-8. | The page and the list cannot disagree | Field-built titles — a second source of the name |
| D-10 | `SubjectMembership` carries the handle's summary; `name` (5) is reserved. `ListSubjectMemberships` reads summaries as `promote_align.go` does. | The search-hit precedent | A title source beside the name — places and events still have no name |
| D-11 | The card footer draws the membership's title when its source is `name` (plain) or `label` (italic), else the open-page copy in italic, as today. Promote's anchor title is the membership summary's title text, natural order; with no summary, the ref. | AC-3.1, AC-3.2 (user, 2026-12-01) | — |
| D-12 | The `evidenceGraph` key follows its member handles: `EvidenceGraphRows` reports its memberships' entity ids as `inputs.handles` (a computed property), and the key adds `followsInputs`' `.touchedHandles` refresh. | `catalog-caches.md`: every cache names its signal; S17-14 makes labels editable | Reloading every graph on any handle write |
| D-13 | `projectListed` calls `projectCanonicalEntity` itself for `KindCanonicalEntity`, which returns the type key as a fourth value into `Listed.PrimaryKind` when `vocabkey.IsPrimaryType`, else `""` (`""` on `ErrNoRows` too); `projectKind`'s arm drops it. The row's `title` is `conclusiontitle.Label(label)` when `Choose(false, label)` is `label`, else the ref; `titleOrRef` stays for vocabulary rows. | `projectKind` keeps one signature for its other arms and `pragma_test.go` | A second query in `projectListed` |
| D-14 | The handlers read summaries inside their existing `withProjectCatalog` callback with `listedSummaries(c, groups...)` and pass them to `reportToProto(r, s)`, `groupsToProto(gs, s)`, `groupToProto(g, s)`. A listed row with `PrimaryKind` set and a summary in `s` gets it; any other row gets none. `Want.Add` already ignores a kind with no reader. | One read for both impact handlers | Composing inside `deleteimpact` — it would import the composer |
| D-15 | A handle cascade line names each handle with `titledHandle(title:ref:)` when its source is `name` or `label`, else its ref. `cascadeLines`, `confirmCopy` and `DeleteImpactFlow.ask` take `orders:` defaulting to `NameFormatOrders()`, carried on `PVDeleteImpactRequest`; only `EvidenceGraphModel`'s Subject delete passes `session.nameFormat`. `PVDeleteImpactCopy.handleName(_:orders:)` *(new)* words one listed handle; `cascadeLines` and `UnpromoteConfirmItem.message`'s own-handle branch (`confirmMessageDeletes(kind:ref:)`) both use it. `UnpromoteConfirmItem` stores `orders`, set from `session.nameFormat` where `UnpromoteFlow` builds it. | Only those two list handles (user, 2026-12-01) | Orders through all six `ask` callers |
| D-16 | `FakeStore.personSummaries()` sets `titleSource` with one private helper (name, else label, else ref). Tests that build summaries directly set it as data. | Tests need composed person summaries until S18-38 (user, 2026-12-01) | Seeding every fake summary now — S18-38's work |

**Rules this plan bends.** `.cursor/rules/swift-tests.mdc` (the fake adds no engine rule): D-16 adds the title choice to the fake's existing person composer, because S18-38 retires that composer → user, 2026-12-01: bend once → STEP-5 adds "drop the fake's title choice" to S18-38's map row (done in this planning commit).

## 6. Design

### Codebase fit

| New *(this PR adds)* | Kind | Closest existing | Why not reuse or extend it |
| --- | --- | --- | --- |
| `vocabkey`: `kindFact` *(new, unexported)* `{kind string; titleProperty PropertyKey}`, `kindFacts` *(new table)*; `TitleProperty(kind string) (PropertyKey, bool)` *(new)*; `PropertyEventName` *(new const)* | type, table, func | `PrimaryKinds` literal | `PrimaryKinds()` now reads the table |
| `core/conclusiontitle` *(new, a leaf)*: `Source` (`SourceName`, `SourceLabel`, `SourceRef`), `Sources()`, `Choose(named bool, label string) Source`, `Label(label string) string`; `eventtitle.Rule.TitleSource() conclusiontitle.Source` *(new)* | package, method | `eventtitle` | The matrix is Event-only; this is the rule every kind shares |
| `Row.TitleSource()` on the three summary types; `ChainedPlace.TitleSource()` *(new)* | method | `Row.LeadPicture` | Same interface |
| `deleteimpact.Listed.PrimaryKind` *(new field)* | field | `Listed.Location.Section` | A section is not a kind; the summary read takes one |
| `handlers.titleSourceWire` *(new)*, beside `eventTitleRules` in `event_titles.go`; `listedSummaries(c *database.Catalog, groups ...[]deleteimpact.Group) (conclusionsummaries.Summaries, error)` *(new)* | table, func | `eventTitleRules`; `promote_align.go`'s `Want` loop | — |
| proto: enum `ConclusionTitleSource` (`UNSPECIFIED`, `NAME`, `LABEL`, `REF`); `title_source` on `PersonSummary = 12`, `EventSummary = 21`, `PlaceSummary = 16`, `ChainedPlace = 6`; `SubjectMembership.summary = 6`; `DeleteImpactListed.summary = 5` | proto | `EventTitleRule` | — |
| Swift: `CatalogTitleSource` *(new)*; `titleSource` on `CatalogPersonSummary`, `CatalogEventSummary`, `CatalogPlaceSummary`, `CatalogChainedPlace`; `CatalogSubjectMembership.summary`; `CatalogDeleteImpactListed.summary` | types | `CatalogEventTitleRule` | — |
| `ConclusionSummaryDisplay` *(moved to `macos/App/Platform/`)* gains `titleSource(_ source:entity:name:)`, `titleSource(_ summary:style:locale:orders:)`, `unsummarized(_:)` | Swift enum | itself | Moved, not copied (D-7) |
| `EvidenceSubjectCard.membershipTitle(_:orders:) -> PVTitleSource?` | func | `membershipName` | Replaces it: returns a source |
| `EvidenceGraphRows: CatalogPageValue` | conformance | `CatalogConclusionDetail: CatalogPageValue` | D-12 |
| `PVDeleteImpactRequest.orders`, `UnpromoteConfirmItem.orders`, `PVDeleteImpactCopy.handleName(_:orders:)` *(new)*; `L10n.DeleteImpact.titledHandle(title:ref:)` *(new)* | field, key | `L10n.Onboarding` `contributorOption` ("%1$@ (%2$@)") | Its key and comment are onboarding's |

**Deletes.**
- `SubjectMembership.name` (reserve 5), `identityclaims.Membership.Name`, `keptName`, `namePropertyID`, and the `loadPropertyInfo` call in `ListSubjectMemberships` (the function stays for its other callers); `CatalogSubjectMembership.name`; both `membershipName` overloads.
- `PersonTitleDisplay.titleSource(name:entity:style:orders:)`; `PlaceTitleParts` and the `titleParts` extensions (the Place displays read the summary or `CatalogChainedPlace` directly; `extraNameCount` stays on `CatalogPlaceSummary`); `EventTitleDisplay.untitled` and its test `untitledIsLabelThenRef` (moved into T-8).
- The name → label → ref branches in `PersonTitleDisplay` and `PlaceTitleDisplay`; `deleteimpact` `titleOrRef`'s use for the handle row (it stays for vocabulary rows); the `strings.TrimSpace` label trims in `InsertTx` and `eventtitle.Choose`.

**Next adds.** S17-04 adds `{organization, organization_name}` to `kindFacts`; S17-09 gives the organization row `TitleSource()` through `Choose` and one `ConclusionSummaryDisplay` case; S17-14's `SetLabel` calls `conclusiontitle.Label`; S17-15 computes its flag with `conclusiontitle` and names the missing Property through `TitleProperty`.

### Reach

| New path or state | Destination | Checked: resets on the new id · handles a missing referent · shows the state |
| --- | --- | --- |
| A membership or listed handle with no summary (an unbuilt kind, a merged handle) | `EvidenceSubjectCard.membershipTitle`, `PromoteModel.subjectFacts`, `PVDeleteImpactCopy.cascadeLines` | Card: the open-page copy; Promote: the ref; confirm: the ref (T-9, T-10, T-11) |
| A member handle's title changes on another graph or page | the `evidenceGraph` key | Follows `.touchedHandles` (D-12, T-13) |
| Event and Place memberships now carry a title | `EvidenceSubjectCard` footer, `openHandle` | `openHandle`'s event and place cases are unchanged; its person case calls `membershipTitle(…)?.text` |

### Scale

At the map's Scale: one `ByIDs` per graph read (at most ~60 handles; a census graph has ~6) and per delete impact (its listed cap), from the warm summary cache. The graph key reloads one graph when a write touches one of its members, as page keys do. `TitleSource()` is O(names) per row.

### Edges

- **Assumptions.** "Named" for a person relies on stored names having a form (D-4); T-2 pins a name with parts and a form. Place `Names` may hold a blank entry; T-2 pins `["  ", "Leeds"]` → name, drawn "Leeds".
- **Neighbors.** An Event with only a type is `name` (matrix `type`); with a place, `type_at_place`, also `name`; a labelled Event with subjects stays `name` (T-1). A blank label is `ref` (AC-1.4): `InsertTx` already stores none, and in search a blank `h.label` no longer becomes the title (T-4).
- **Removed inputs.** A merged handle has no summary (`ByIDs` skips merged ids): Reach row 1.
- **Real data.** T-3 checks the three shipped kinds against `subjectvocab`'s bindings.
- **Untrusted size.** None — no new list from data the app did not write.

### Schema

None — no catalog change.

### Go core

| Package | Change |
| --- | --- |
| `core/vocabkey` | D-1 |
| `core/conclusiontitle` *(new)* | D-2 |
| `core/eventtitle` | `Rule.TitleSource()`; `Choose` trims the label with `conclusiontitle.Label` |
| `core/database/canonicalentities` | `InsertTx` trims with `conclusiontitle.Label` |
| `core/database/conclusionsummaries` | `Row.TitleSource()`, `ChainedPlace.TitleSource()`; `placeTitle`, `personSortKey` (D-5) |
| `core/database/searchindex` | `matcherByKind` entries return a fourth value, the source; `matchText` (D-5) |
| `core/database/deleteimpact` | `Listed.PrimaryKind`; `projectListed`, `projectCanonicalEntity` (D-13) |

Errors: none new.

### FFI

`api/proto/engine.proto`: the enum and fields in Codebase fit; `CONCLUSION_TITLE_SOURCE_NAME` means the kind's title Property, for an Event any matrix row but `label` and `ref`. Handlers: the four `…Proto` builders set `TitleSource`; `ListSubjectMemberships` (D-10) and both impact handlers (D-14). Regenerate with `./scripts/generate-proto.sh`.

### macOS

| Building block | Component | Home | Notes |
| --- | --- | --- | --- |
| Title of any summary | `PVTitleSource` / `PVTitleText` | `ConclusionSummaryDisplay` | D-7 |
| Card footer | painter text, as today | `EvidenceCardView.paintFooter` | D-11 |
| Confirm sentence | `PVConfirmCopy`, as today | `PVDeleteImpactCopy.cascadeLines` | D-15 |

States: no summary → D-8, Reach. Accessibility: `openHandleAccessibility` reads `membershipTitle(…)?.text`.

### Strings

L10n key *(new)*: `L10n.DeleteImpact.titledHandle(title:ref:)` = `deleteImpact.titledHandle` "%1$@ (%2$@)", comment "A record named in a delete or unpromote confirm: its title, then its ref". Changed comments, same keys: `deleteImpact.confirm.leavesHandle` and `deleteImpact.confirm.deletesHandles` take "the titled record(s), as in John Smith (PER-7KD45)"; their Swift argument `handleRefs:` becomes `handles:`. `unpromote.confirmMessageDeletes.person`, `.event`, `.place` keep their text; their comment and argument become the titled record (`ref:` → `handle:`). The leave toast (`deletedAnnouncement(ref:)`) stays ref-only.

## 7. Steps

Swift checks run `xcodebuild test -project macos/Provenencia.xcodeproj -scheme Provenencia -destination 'platform=macOS' -only-testing:ProvenenciaTests CODE_SIGNING_ALLOWED=NO` (`scripts/check-pr.sh` runs the same). Where the implementer's machine has no Xcode, the Swift steps' checks run in `scripts/check-pr.sh` on the user's Mac, and the report says so.

**STEP-1 — Kind facts and the rule**
Files: `core/vocabkey/vocabkey.go`, `vocabkey_test.go`, `core/conclusiontitle/conclusiontitle.go` *(new)*, `conclusiontitle_test.go` *(new)*, `core/eventtitle/eventtitle.go`, `eventtitle_test.go`, `core/database/subjectvocab/vocabkey_test.go`, `core/database/canonicalentities/canonicalentities.go`.
Do: D-1, D-2.
Check: `CGO_ENABLED=1 go test -tags fts5 ./core/vocabkey/... ./core/conclusiontitle/... ./core/eventtitle/... ./core/database/subjectvocab/... ./core/database/canonicalentities/...` passes (T-1, T-3).

**STEP-2 — Summary rows report their source**
Files: `core/database/conclusionsummaries/compose.go`, `conclusionsummaries.go`, `events.go`, `places.go`, `order.go`, `conclusionsummaries_test.go`.
Do: D-3, D-5 (order).
Check: `CGO_ENABLED=1 go test -tags fts5 ./core/database/conclusionsummaries/...` passes (T-2, T-12).

**STEP-3 — Search reads the rule**
Files: `core/database/searchindex/handles.go`, `searchindex_test.go`.
Do: D-5 (search).
Check: `CGO_ENABLED=1 go test -tags fts5 ./core/database/searchindex/... ./core/search/...` passes (T-4).

**STEP-4 — Wire**
Files: `api/proto/engine.proto`, generated code, `api/ffi/handlers/conclusion_summaries.go`, `event_titles.go`, `promote.go`, `source_read.go`, `delete_impact.go`, `core/database/identityclaims/membership.go`, `core/database/deleteimpact/kinds.go`, `projectors.go`, the handler tests. Skills: `add-ffi-handler`, `add-catalog-delete`.
Do: D-6 (Go half), D-10, D-13, D-14; the Go Deletes.
Check: `./scripts/generate-proto.sh` runs; `CGO_ENABLED=1 go test -tags fts5 ./api/... ./core/database/deleteimpact/...` passes (T-5, T-6, T-7).

**STEP-5 — Swift types and the drawing**
Files: `macos/App/Platform/GenealogyStore.swift`, `GoStore.swift`, `FakeStore.swift`, `ConclusionSummaryDisplay.swift` (moved from `macos/App/Features/Conclusions/`), `PersonTitleDisplay.swift`, `PlaceTitleDisplay.swift`, `EventTitleDisplay.swift`; `docs/deployment-plan/spike-18/deployment-plan.md` (S18-38's row, if the planning commit's line is missing). Skill: `add-swift-test`.
Do: D-6 (Swift half), D-7, D-8, D-16.
Check: the app builds; T-8 passes.

**STEP-6 — Swift callers**
Files: `PersonDetailContent.swift`, `PlaceDetailContent.swift`, `EventDetailContent.swift`, `PlacesListView.swift`, `PVProvenanceSheetContent.swift`, `ReconciledValueRowModel.swift`, `PersonTimelinePreviewData.swift`, `PersonFamilyPreviewData.swift`, `PVPersonCard.swift` previews; test fixtures that expect a name or label; `PlaceTitleDisplayTests.swift`, `EventTitleDisplayTests.swift`.
Do: D-8, D-9. A fixture that expects a name or label gets `titleSource` as data; its expected text never changes.
Check: Swift tests pass (T-12's Swift neighbors in §8 "Must stay green").

**STEP-7 — Memberships and the graph key**
Files: `EvidenceSubjectCard.swift`, `EvidenceCardView.swift`, `EvidenceGraphModel.swift`, `PromoteModel.swift`, `EvidenceGraphSnapshot.swift`, `CatalogPageValue.swift`, `CatalogQueryRegistry.swift`, `EvidenceGraphModelTests.swift`, `EvidenceSubjectCardFooterTests.swift`, `PromoteModelTests.swift`, `CatalogQueryRegistryTests.swift`. Skill: `add-workspace-place`.
Do: D-11, D-12.
Check: T-9, T-10, T-13 pass.

**STEP-8 — Delete and unpromote confirms**
Files: `PVDeleteImpact.swift`, `DeleteImpactFlow.swift`, `EvidenceGraphModel.swift` (its Subject-delete `ask`), `UnpromoteFlow.swift`, `L10n.swift`, `Localizable.xcstrings`, `PVDeleteImpactTests.swift`, `UnpromoteFlowTests.swift`. Skill: `add-localized-string`.
Do: D-15; Strings.
Check: T-11 passes.

**STEP-9 — Docs**
Files: `docs/macos-client-patterns.md` (the "Go returns structures" bullet: the engine chooses every handle's title source and `ConclusionSummaryDisplay` draws it), `docs/deployment-plan/spike-17/working-labels.md` (its "Titles" bullet names `conclusiontitle`), `docs/deployment-plan/spike-17/completed.md`, `docs/deployment-plan/spike-17/deployment-plan.md` (map row), this plan (status).
Do: per the Definition of done.
Check: `python3 scripts/check-plan-docs.py docs/deployment-plan/spike-17/prs/S17-16-engine-title-rule.md` passes; links resolve.

Commits: one per behavior. The subject is one full imperative sentence that says what changed for the researcher, ending in a period, like the rest of `git log` ("Restore list scroll after the sort is applied."). No WIP commits.

## 8. Tests

| ID | Layer | File · test | Case: input → expected | Covers |
| --- | --- | --- | --- | --- |
| T-1 | Go | `core/conclusiontitle/conclusiontitle_test.go` `TestChoose`; `core/eventtitle/eventtitle_test.go` `TestRuleTitleSource` *(new)* | `(true, "x")` → name; `(false, "  Mother of James ")` → label, `Label` → "Mother of James"; `(false, " ")` → ref; every `eventtitle.Rule` → its source | AC-1.3 to AC-1.5, D-2 |
| T-2 | Go | `core/database/conclusionsummaries/conclusionsummaries_test.go` `TestRowsReportTitleSource` *(new)* | For each kind in `vocabkeytest.Built(LayerSummaries)`, a handle with a value of `vocabkey.TitleProperty(kind)` → name; none and a label → label; neither → ref. Place names `["  ", "Leeds"]` → name, `placeTitle` "Leeds" | AC-1.2 to AC-1.4, D-3 |
| T-3 | Go | `core/vocabkey/vocabkey_test.go` `TestKindFactsArePrimaryKinds` *(new)*; `core/database/subjectvocab/vocabkey_test.go` `TestTitlePropertiesAreBound` *(new)* | Every primary kind has a title Property; each is a seeded binding of its kind | AC-1.1, D-1 |
| T-4 | Go | `core/database/searchindex/searchindex_test.go` `TestMatchTextLabelFollowsTitleSource` *(new)* | A labelled nameless Place → title is the label; a named Place with a label → the name, label secondary; a labelled Event (rule `label`) → title the label, no duplicate secondary; a blank label → not the title | AC-2.3, D-5 |
| T-5 | Go | `api/ffi/handlers/conclusion_summaries_test.go` `TestListSubjectMembershipsCarrySummaries` *(replaces `TestListSubjectMembershipsCarriesAutoReconciledName`)* | A person, an event and a place membership each carry their kind's summary; the person's name and source match its list row | D-10 |
| T-6 | Go | `api/ffi/handlers/conclusion_summaries_test.go` `TestSummaryProtosCarryTitleSource` *(new)*; `event_titles_test.go` *(new)* `TestTitleSourceWireCoversSources` | One handle per kind composed through the catalog with the file's existing fixtures, failing when a `vocabkeytest.Built(LayerWire)` kind has no case; `conclusionSummaryProto` sets `title_source` (read by field name) to the row's source, never `UNSPECIFIED`; a `ChainedPlace` too; every `conclusiontitle.Sources()` value has a wire value | AC-2.1, D-6 |
| T-7 | Go | `api/ffi/handlers/delete_impact_test.go` `TestDeleteImpactListedHandleCarriesSummary` *(new)* | `GetDeleteImpact` for a named person's only member Subject → its last-member cascade row carries the person summary; `GetUnpromoteImpact` → the deleted handle too; a non-handle row carries none | AC-3.3, D-13, D-14 |
| T-8 | Swift | `macos/ProvenenciaTests/ConclusionSummaryDisplayTests.swift` *(new)* | Each source × kind draws name, label or ref; `.name` with no name → the ref; `unsummarized`: label, then ref | D-7, D-8 |
| T-9 | Swift | `EvidenceSubjectCardFooterTests.swift` `membershipTitleReadsTheSummary` *(new)* | Place membership "Leeds" → `.name("Leeds")`; labelled person → `.label`; ref-only or no summary → nil | AC-3.2, D-11 |
| T-10 | Swift | `PromoteModelTests.swift` `anchorTitlesThroughTheSummary` *(new)* | A place anchor → "Leeds"; a person anchor with given "John", surname "Smith", form "Smith, John" → "John Smith" | AC-3.1 |
| T-11 | Swift | `PVDeleteImpactTests.swift` `cascadeLinesTitleHandles` *(new)*; `UnpromoteFlowTests.swift` `messageTitlesTheDeletedHandle` *(new)* | A last-member cascade with a person summary → "John Smith (PER-7KD45)"; a labelled one → "Mother of James (PER-…)"; no summary or `.ref` → the ref; Unpromote of a Subject whose own handle goes → `confirmMessageDeletes` names "John Smith (PER-7KD45)" | AC-3.3, D-15 |
| T-12 | Go | `conclusionsummaries_test.go` `TestListPersons`; `api/ffi/handlers/conclusion_summaries_test.go` `TestListPlaceSummaries` *(existing, unchanged)* | The same order as before | AC-2.2, D-5 |
| T-13 | Swift | `CatalogQueryRegistryTests.swift` `evidenceGraphFollowsItsMemberHandles` *(new)* | A write whose effects touch a member handle of a warmed graph → the graph key revalidates; another handle → it does not | D-12 |

Must stay green: everything `scripts/check-pr.sh` runs. Most likely to break: `PersonTitleDisplayTests`, `PlaceTitleDisplayTests`, `PersonsListTests`, `PlacesListTests`, `CatalogSearchTests`, `PromoteFlowTests`, `EvidenceGraphModelTests` (fixtures need `titleSource`).

## 9. Definition of done

```
- [ ] Every AC in §2 is true: test name or manual check line for each
- [ ] Every T-# in §8 exists and passes
- [ ] scripts/check-pr.sh prints check-pr: PASS (gofmt, go vet, go test, Xcode tests with no Swift warning, catalog and plan-doc checks)
- [ ] No Out line was implemented; no code outside §4 / §6 was refactored
- [ ] New user-facing copy is in L10n + Localizable.xcstrings; no stale strings left
- [ ] Sweep: each renamed or deleted name `rg`'d by its old, qualified name across `.agents/`, `.cursor/rules/`, `docs/*.md` and `L10n.swift` with no hit left (`membershipName`, `EventTitleDisplay.untitled`, `PlaceTitleParts`, `titleParts`, `PersonTitleDisplay.titleSource(name:`, `SubjectMembership.name`, `Membership.Name`, `keptName`, `namePropertyID`, `handleRefs:`, `Features/Conclusions/ConclusionSummaryDisplay`); `scripts/check-guidance-names.py` passes (check-pr runs it)
- [ ] Every row of **Rules this plan bends** has the user's answer, and its rule is updated
- [ ] UI matches the brief inventory; no new kit primitive unless the brief marks it New
- [ ] Version bump as the header says (VERSION, core/version.go, MARKETING_VERSION together) — or none
- [ ] This plan: Status → Landed in #N (date); a Landed note lists every difference from the plan
- [ ] deployment-plan.md: map row status; completed.md: one short paragraph of what shipped
- [ ] Brief moved to design/archive/ and design/README.md updated (if gated)
- [ ] Domain doc updated if a rule in docs/*.md changed: macos-client-patterns.md, working-labels.md (STEP-9)
- [ ] PR description: what shipped, AC evidence, deviations, manual check
```

## 10. Manual check

1. Open the dogfood project. The Persons, Events and Places lists show the same titles, styles and order as on `main`; open one of each page and see the same header title.
2. Omnibar: search a named person, a labelled place and an event; titles as before.
3. Open an Evidence graph with a promoted person, place and event. The place card's footer shows its toponym; the event card's footer shows its title.
4. Open Promote on that graph and turn on "Map the rest": the anchor rows show the same titles as the cards.
5. On the graph, start deleting a promoted person Subject that is its handle's only member, then unpromote it instead (cancel both): each confirm names the person as "Name (PER-…)".
6. Rename that person's name on another graph's citation, return to the first graph: its card footer shows the new name.

## 11. Risks and stop conditions

| Risk | Mitigation |
| --- | --- |
| A fixture without `titleSource` now draws a ref | STEP-6 sets it as data; expectations never change |
| A summary built for the detail and one for the list disagree on the name | D-9 reads one summary; T-5 compares the membership's summary with the list row |
| The graph key now reloads on handle writes | It follows only its own members (T-13); a graph holds at most ~60 |

**Stop and report if:**

- An existing title test needs its expected text or style changed to pass (other than adding `titleSource` to its fixture).
- A Go caller reads `identityclaims.Membership.Name` outside `source_read.go` and `promote.go`.
- The `evidenceGraph` key's cached value is not `EvidenceGraphRows`, so D-12's conformance cannot attach.
- A write that changes a handle's name or label does not report the handle in `.touchedHandles` (T-13 cannot pass without an engine effects change).
- `PersonDetailContent` or `PlaceDetailContent` loads with `detail.summary` nil for a person or place in any existing test.
- A seeded kind's title Property is not bound to it in `subjectvocab` (T-3).
- `./scripts/generate-proto.sh` cannot run.

## 12. Open questions

None.

## 13. PR

**Title:** S17-16 — Engine-owned title rule
**Body:** The engine chooses every Conclusion handle's title source and Swift draws it; Promote anchors, card footers and the delete and unpromote confirms now title handles as the lists do. What shipped against US-1 to US-3; AC evidence; deviations; manual check; `Plan: docs/deployment-plan/spike-17/prs/S17-16-engine-title-rule.md`.
