# S17-10 — Organizations in search

**Status:** Landed in [#1141](https://github.com/Jake-Robins-Studios/provenencia/pull/1141) (2026-12-04)
**Spike / slice:** Spike 17 · Slice 4 — Organizations as Conclusions
**Map row:** [`../deployment-plan.md`](../deployment-plan.md#pr-map)
**Brief:** — (no chrome change: an organization hit is the existing hit row, with the organization mark, kind chip and second line S17-04 and S17-08 already ship)
**Board:** —
**Depends on:** S17-08 (landed [#1134](https://github.com/Jake-Robins-Studios/provenencia/pull/1134))
**Blocks:** —
**Branch:** `s17-10-organizations-in-search`
**Version bump:** minor — a researcher-facing feature, a new searchable kind ([`docs/versioning.md`](../../../versioning.md)); the next minor after `main`'s (0.70.0 → 0.71.0 at planning)
**Skills to load:** [`add-searchable-kind`](../../../../.agents/skills/add-searchable-kind/SKILL.md), [`add-swift-test`](../../../../.agents/skills/add-swift-test/SKILL.md)
**Rules that bind:** `.cursor/rules/go-tests.mdc`, `.cursor/rules/swift-tests.mdc`, `.cursor/rules/macos-client.mdc`
**Context:** working rule "Organization is a fourth primary kind, and kinds are data" ([map](../deployment-plan.md#kinds-and-vocabulary)); S17-01 D-3 (`vocabkeytest.Unbuilt`); S17-08's Next adds (`Summaries.Organization(id)`); S17-17's shared search arm (user, 2026-12-02)
**Planned:** 2026-12-04 against `main` @ `1664da7`
**Review:** [`S17-10-organizations-in-search.review.md`](S17-10-organizations-in-search.review.md) — Fits with changes; Ready with changes (two rounds)

**Landed:** A query that also reads the title ("Smith family" against the title "Smith") reports reason `title`, not `name`, under the existing scorer, so AC-1.2, T-1 and the manual-check step 3 search "family" instead; the AC changed with the user's approval (2026-12-04), the scorer is unchanged. T-8 appends its `o1` hit inside the test, not in `seededStore()`. Version 0.71.0 (main was 0.70.2).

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

The researcher finds an organization from the omnibar: typing "Smith" lists the Smith household beside the Smiths, with the organization mark, the "Organization" chip and its type on the second line, and Return opens its Organization page. Any of its names or its research label finds it. Promote's "Find another record…" on an organization row now finds organizations instead of always saying "No organizations match".

Organization becomes the fourth handle kind in the search layer, the last layer S17-04 left unbuilt, so `vocabkeytest.Unbuilt` is empty again.

**Why now.** It is bar outcome 3's last piece ("appears … in omnibar search") and closes the gap S17-07 left in Find another record.

**What stays.** Person, event and place documents, match text and ranking among themselves; the hit row, the omnibar and Promote's picker; the `SearchCatalog` RPC and its summaries.

## 2. User stories

**US-1.** As a researcher, when I type an organization's name in the omnibar, I see it and can open it.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-1.1 | Promoted organization "Smith" (household; names Smith, Smith family) and person "Mary Smith"; omnibar "Smith" | Both hits. The organization hit: kind `organization`, title "Smith", chip "Organization", organization mark, second line "Household", its `ORG-` ref |
| AC-1.2 | Omnibar "family" | The organization hit, with the match line "Name: Smith family" |
| AC-1.3 | Return on the organization hit | The Organization page opens; Back returns to where the omnibar was opened |
| AC-1.4 | A label-only organization "the Brown household"; omnibar "Brown" | Its hit, titled by the label (italic, as the list draws it) |
| AC-1.5 | Omnibar with the organization's ref | The hit, match reason `ref` |
| AC-1.6 | The 1911 Smith household merged into the 1901 one | One Smith household hit, the surviving handle |

**US-2.** As a researcher, when Promote's "Find another record…" on an organization row searches, it lists organizations.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-2.1 | Promote, an organization row, Find another record, "Smith" | The Smith household is listed; picking it makes it the row's target |
| AC-2.2 | Same, "Jones" with no Jones organization | "No organizations match “Jones”" (S17-07's line) |

**US-3.** As the engine, a catalog indexed before this PR indexes its organizations on the next open.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-3.1 | A catalog whose stored projection version is 13, with a promoted organization; open | `EnsureCatalog` rebuilds; the organization is found by name; the stored version is 14 |

## 3. Scope

| In | Covered by |
| --- | --- |
| Organization's `matcherByKind` entry | STEP-2, AC-1.1, AC-1.2, AC-1.4 |
| Matchers receive each kind's title Property values from the graph cache, replacing the second SQL read | STEP-2, AC-1.2 |
| One generic summary-row accessor and a kind-free `NewSummaries` | STEP-1 |
| `KindOrganization` and `handle(KindOrganization, 2)` in the search registry | STEP-3, AC-1.1, AC-1.5 |
| `vocabkeytest.Unbuilt` emptied | STEP-3 |
| `ProjectionVersion` 13 → 14 | STEP-2, AC-3.1 |
| Swift `CatalogSearchKind.organization`; the shared presentation arms; the test filter removed | STEP-4, AC-1.1, AC-2.1 |
| Comments, `engine.proto` comments and the skill that list "person, event, place" for handle hits | STEP-4, STEP-5, STEP-6 |

| Out | Home |
| --- | --- |
| Indexing the organization type ("household" finding every household) | not planned (D-3) |
| Members, memberships or affiliations in an organization's or a person's match text | not planned |
| Event alternate names (`event_name` values) as match text | not planned |
| A kind facet or filter chip in the omnibar | not planned |
| Organizations list filtering or grouping | not planned (S17-09's Out) |

## 4. Current state

| Area | Where | Today |
| --- | --- | --- |
| Unbuilt layers | `core/vocabkey/vocabkeytest/vocabkeytest.go` `Unbuilt` | `{Organization: {LayerSearch}}`: the last unbuilt entry |
| Handle match text | `core/database/searchindex/handles.go` `matcherByKind` | Person, event, place entries, each taking `v handleValues` and reading its own key (`v[vocabkey.PropertyName]`, `v[vocabkey.PropertyToponym]`); no organization, so `reprojectHandleBatch` writes no organization document |
| Handle values | same file, `sqlHandleValues`, `loadHandleValues`, `handleValues` | A second read of `auto_reconciler_values` with a literal per-kind key list (`'name', 'toponym'`); the graph `g` the batch composes on has already loaded every row of these handles (`graphcache.Graph.StoredValues`, "the one read of stored rows") |
| Place match | same file, place entry | Title = `Names[0]`; alternates = `distinctAlternates(title, Names[1:], v[toponym])` tagged `SecondaryTagToponym`; then parents. Organization needs the same name half |
| Summary rows | `core/database/conclusionsummaries/compose.go` `Summaries.Person/Event/Place`, `NewSummaries`, `rowsOf` | Three copied 8-line accessors (`Row(kind, id)` + type assertion) and a constructor with one parameter per kind (`ps, es, pl`), so no organization row can be built in a test; `RowsForSearch` already composes organization rows (S17-08), and `writeInputs` records their inputs. `NewSummaries` callers: `core/database/persondetail/timeline.go`, `core/database/persondetail/family.go`, and tests in `persondetail`, `searchindex`, `api/ffi/handlers` |
| Organization summary | `core/database/conclusionsummaries/organizations.go` `OrganizationSummary` | `Names` (kept `organization_name`, trimmed, rank order), `Type`, `TitleSource()` via `keptNamesTitleSource` |
| Kind title Property | `core/vocabkey/vocabkey.go` `kindFacts`, `TitleProperty` | Person `name`, event `event_name`, place `toponym`, organization `organization_name` |
| Projection | `core/database/searchindex/searchindex.go` `ProjectionVersion` | 13, with a history comment |
| Registry | `core/search/registry.go` `init` `handle(...)`; `KindSpec.Handle` comment | Person 4, event 3, place 2; comment lists "(person, event, place)" |
| Kind constants | `core/search/search.go` | `KindPerson`, `KindEvent`, `KindPlace`; no `KindOrganization` |
| Hit fields, location, counts | `core/search/fts.go` `fieldValuesForKind`, `locationFor`, `fillMemberCounts`, `alternateMatch` | Generic over `isHandleKind` and `workspacelocation.Conclusion` (organization's section since S17-08); no change |
| FFI summaries | `api/ffi/handlers/search_catalog.go` `fillHitSummaries` | Generic over `summaryByKind` (organization since S17-08); its comment lists "person, event, and place" |
| Wire comments | `api/proto/engine.proto` `SearchCatalogRequest.kinds`, `SearchHit.member_count`, `SearchHit.summary` | List persons, events and places only |
| Swift kind | `macos/App/Platform/CatalogSearchKind.swift` `CatalogSearchKind` | No `organization` case, so an organization hit's `searchKind` is nil and FakeStore's kind filter drops it |
| Swift presentation | `macos/App/Features/Catalog/Search/CatalogSearchHitPresentation.swift` `kindLabel`, `leadThumbnail` | Shared arms `case .person, .event, .place` (in `kindLabel` a `preconditionFailure`, since a primary kind returns earlier); `leadThumbnail`'s doc comment lists "a person/event/place hit" |
| Swift hit | `macos/App/Platform/GenealogyStore.swift` `CatalogSearchHit.memberCount`, `.summary` doc comments | Read "for `person` / `event` / `place` hits" and "for a person, event, or place hit" |
| Promote Find | `macos/App/Features/Promote/PromoteModel.swift` `CatalogSearchModel(kinds: [row.kind.rawValue])` | Sends `["organization"]`; Go's `effectiveKinds` drops the unknown kind, so nothing returns |
| Tests | `core/search/handles_test.go` `TestHandleKindsArePrimaryKinds`, `TestKindPriorityIsATenthOfTheScore`, `TestRebuildIndexesHandles`, `TestRebuildIndexesSummaryInputs` (pins 13); `core/database/searchindex/searchindex_test.go` `TestMatcherByKindIsBuilt`, `TestEventSecondaryIndexesDating` (pins 13), `TestMatchTextListsEachAlternateOnce`; `api/ffi/handlers/search_catalog_test.go` `TestSearchCatalogHandleKinds`; `macos/ProvenenciaTests/CatalogSearchTests.swift` `primaryHitsReadTheirDescriptor` (skips `.organization`); `macos/ProvenenciaTests/SearchCatalogStoreTests.swift` `filtersSeededHitsByRequestedKinds` | |
| Fixtures | `core/search/handles_test.go` `handleFixture.place`; `api/ffi/handlers/conclusion_summaries_test.go` `citedOrganization` (promoted "Smith", "Smith family", household) | |

**Precedent.** The place entry: `matcherByKind[vocabkey.Place]`, `handle(KindPlace, 2)`, and `handleFixture.place` with `TestAlternateToponymIsMatchContext`. Copy their shape for organization. S17-08 ([#1134](https://github.com/Jake-Robins-Studios/provenencia/pull/1134)) built the location, summaries and wire layers the same way: one entry per table, one `Unbuilt` layer removed.

## 5. Decisions

| ID | Decision | Why | Rejected |
| --- | --- | --- | --- |
| D-1 | Organization's match text: title `Names[0]`; alternates from `Names[1:]` and cached `organization_name` values, tagged `SecondaryTagName`; no secondary of its own beyond them | The place shape without parents; `SecondaryTagName` gives the existing "Name:" match line | `SecondaryTagToponym` — would read "Place:" |
| D-2 | Each matcher receives its kind's cached title values as `cached []string`; `handleDocument` and `matchText` take `cached` too | Each kind's alternates come from one fact, its title Property (D-4) | Matchers keep `v handleValues` and a literal key each — a second home |
| D-3 | The organization type is not match text | "household" would match every household (2,000 at Scale); the type already shows on the row and the list | Index the type label |
| D-4 | `cached` comes from the graph: `titleValues` (Codebase fit) reads the head's title Property (`vocabkey.TitleProperty`) rows from `g`; the values SQL is deleted | One read of stored values; "kinds are data" with no key list | A literal `'organization_name'`; a dynamic key list in the SQL |
| D-9 | Summary rows are read by one generic `RowOf[H]`; `Person`, `Event` and `Place` become one-line calls to it; `NewSummaries` takes `...[]Row` built with `RowsOf` | Working rule "kinds are data"; S17-11's `persondetail` reads organization rows next | A fourth copied accessor; retiring the three accessors (20 callers, out of scope) |
| D-5 | Organization's registry priority is 2, equal to place | No existing kind's share moves; equal text breaks ties by kind name, so organization before place | Renumbering to 5/4/3/2/1 — shifts every kind's share |
| D-6 | `ProjectionVersion` 13 → 14, history line "14: Organization handles (S17-10)" | `EnsureCatalog` heals existing catalogs on open, the dogfood project included; no seed change, so no dogfood script | A one-off script |
| D-7 | `vocabkeytest.Unbuilt` stays declared, empty (`map[string][]string{}`) | The next primary kind uses it the same way (S17-01 D-3) | Deleting `Unbuilt` and `Built` |
| D-8 | Swift: `.organization` joins the shared `case .person, .event, .place` arms in `kindLabel` and `leadThumbnail` | The shared exhaustive arm (user, 2026-12-02) | `default` |

**Rules this plan bends.** None.

## 6. Design

### Codebase fit

| New *(this PR adds)* | Kind | Closest existing | Why not reuse or extend it |
| --- | --- | --- | --- |
| `RowOf[H Row](s Summaries, id []byte) (H, bool)` *(new)* | generic func, `compose.go` | `Summaries.Place` | Reads the kind from `var zero H; zero.PrimaryKind()`; the three accessors call it |
| `RowsOf[H Row](rows []H) []Row` | rename of `rowsOf`, exported | `rowsOf` | `NewSummaries`' callers build their lists with it |
| `KindOrganization = vocabkey.Organization` *(new)* | const | `KindPlace` in `core/search/search.go` | One per kind |
| `titleValues(g *graphcache.Graph, kind string, id []byte) ([]string, error)` *(new)* | func, `handles.go` | `loadHandleValues`; `gallery.Of` reads `n.Values[string(prop)]` | Replaces the SQL read (Deletes) |
| `handleFixture.organization(names ...string)` *(new)* | test helper, `core/search/handles_test.go` | `handleFixture.place`; `evidencelayertest.Records.Organization` | One `organization_name` Observation per name, as `place`; `Records.Organization` cites one name |
| `case organization = "organization"` *(new)* | Swift enum case | `CatalogSearchKind.place` | — |

**Builds on.** `add-searchable-kind`'s handle path: `matcherByKind`, the `handle` helper, `vocabkeytest.Built(LayerSearch)` guards, `workspacelocation.Conclusion`, `summaryByKind` on the wire, S17-17's descriptor arms.
**Deletes.** `sqlHandleValues`, `loadHandleValues` and the `handleValues` type; the matchers' `v` parameter and literal keys; the three accessors' bodies and `NewSummaries`' per-kind parameters; the `where kind != .organization` filter and its comment in `primaryHitsReadTheirDescriptor`; the `Unbuilt` organization row.
**Next adds.** S17-11 reads organization rows with `RowOf[OrganizationSummary]` and builds test summaries with `NewSummaries(RowsOf(…))`. A fifth primary kind adds one `matcherByKind` entry, one `handle(...)` call and one Swift case; its alternates come from its title Property in `vocabkey.kindFacts`.

### Reach

| New path or state | Destination | Checked: resets on the new id · handles a missing referent · shows the state |
| --- | --- | --- |
| Omnibar Return on an organization hit | `OmnibarResultsModel` `navigation.go(to: hit.location)` → `.organizationDetail` (S17-08) | The location is `workspacelocation.Conclusion`'s, as the graph card's Open builds; a merged or deleted handle has no document (AC-1.6), and a stale hit opens S17-08's gone-page fallback |
| Promote Find returns organization hits | `PromoteModel` record search, kinds `["organization"]` | The picker reads `hit.id` and the summary title, the same as for places; S17-07 built the organization row |
| `fillMemberCounts` on organization hits | `core/search/fts.go` | Counts accepted Identity Claims of any handle; an organization's members are its promoted Subjects |

### Scale

At the map's Scale (2,000 organizations): the projection bump rebuilds the whole index once on the next open; organizations add 2,000 documents, each composed from one node read (S17-08's summary has no hops) plus its cached title values. Reprojection on a write is per handle as today. D-4 removes one query per reprojection batch: the values come from nodes the batch has already loaded. A query's cost is unchanged: one more kind in the `IN` list and the 50-hit cap.

### Edges

- **Assumptions.** `matchText` gives the label to a handle when the title source says so; organization reads `TitleSource()` from its summary, so a label-only organization is titled by its label (AC-1.4, T-1). `distinctAlternates` drops a cached value whose key equals the title's or a kept name's (T-3).
- **Neighbors.** A person "Mary Smith" and the "Smith" household both hit "Smith" (AC-1.1); person documents are unchanged (existing tests). Person and place documents are the same with `cached` in place of `v` (`TestMatchTextListsEachAlternateOnce` rows keep their expected values).
- **Removed inputs.** A merged organization's document is deleted by the existing `h.merged` branch (AC-1.6, T-1); an unpromoted Subject has no handle and no document.
- **Real data.** No table drives the rule; the seeded types are not read (D-3).
- **Untrusted size.** None — names are cached values the reconciler wrote, bounded as for places.

### Schema

None — no catalog change; the projection version lives in the search meta row.

### Go core

| Package | Change |
| --- | --- |
| `core/database/conclusionsummaries` | `RowOf`, `RowsOf`, `NewSummaries(lists ...[]Row)` (D-9) |
| `core/database/searchindex` | matcher signature `func(id []byte, cached []string, summaries conclusionsummaries.Summaries) (title string, secondary, alts []string, source conclusiontitle.Source)`; organization entry *(new)*; `titleValues` (below); `ProjectionVersion = 14` |
| `core/search` | `KindOrganization` *(new)*; `handle(KindOrganization, 2)`; `KindSpec.Handle` comment says "a primary kind" |
| `core/vocabkey/vocabkeytest` | `Unbuilt` empty (D-7) |

The organization entry reads `RowOf[conclusionsummaries.OrganizationSummary]`, then `distinctAlternates(title, Names[1:], cached)` and `tagged(alts, SecondaryTagName)`, as the place entry does with its toponyms. `matchText` takes `cached []string` too.

`titleValues`: `key, _ := vocabkey.TitleProperty(kind)` (every `matcherByKind` kind has one); the property id from `g.Vocabulary()` `PropertyID(string(key), vocabkey.OriginProvenencia)`, as `gallery.PropertyIDs` does; the node from `g.Node(id)`; its `Values[string(propID)]` rows in rank order, each the name blob's `Form` (`valuecodec.UnmarshalName`) else its `Text`, trimmed, empties dropped, exactly as `loadHandleValues` decodes today. `reprojectHandleBatch` calls it only for a head it upserts.

### FFI

None — `SearchCatalog` and `fillHitSummaries` already carry an organization hit and its summary. Comments only: `fillHitSummaries`, and in `api/proto/engine.proto` `SearchHit.kind` (add `organization` to its list), `kinds` ("sources, types, metadata fields, the primary kinds, and Evidence graphs"), `member_count` and `summary` ("a primary-kind hit"); regenerate with `./scripts/generate-proto.sh`.

### macOS

| Building block | Component | Home | Notes |
| --- | --- | --- | --- |
| Hit kind | `CatalogSearchKind.organization` | `macos/App/Platform/CatalogSearchKind.swift` | `primaryKind` maps it with no change |
| Chip, mark | `kindLabel`, `leadThumbnail` shared arms | `CatalogSearchHitPresentation.swift` | D-8; copy is `PrimaryKindDescriptor.copy.searchHit` ("Organization") |
| Row | `CatalogSearchHitRow` | unchanged | Second line from `ConclusionSummaryDisplay.secondary` (the type) |

States: no new state; empty, searching and failure lines are `CatalogSearchModel.line`'s. Accessibility: `accessibilityLabel` reads the descriptor chip.

### Strings

None — every string exists (`workspace.omnibar.kind.organization`, `promote.search.noMatches.organization`, `workspace.omnibar.match.name`).

## 7. Steps

**STEP-1 — One summary-row accessor**
Files: `core/database/conclusionsummaries/compose.go`; every `NewSummaries` caller (§4).
Do: D-9: `RowOf`, `RowsOf`, the three accessors as one-line calls, `NewSummaries(lists ...[]Row)`; callers pass `RowsOf(persons), RowsOf(events)` and drop `nil` lists.
Check: `CGO_ENABLED=1 go test -tags fts5 ./core/database/... ./api/ffi/...` passes with no expected value changed.

**STEP-2 — Organization match text**
Files: `core/database/searchindex/handles.go`, `searchindex.go`, `searchindex_test.go`. Skill: `add-searchable-kind` §3.
Do: the matcher signature (D-2) and `matchText`; the organization entry (D-1); `titleValues` in place of the values SQL, as Go core says (D-4); existing `TestMatchTextListsEachAlternateOnce` rows pass `cached` slices; `ProjectionVersion = 14` with its history line; T-3, T-4.
Check: `CGO_ENABLED=1 go test -tags fts5 ./core/database/searchindex/...` passes except `TestMatcherByKindIsBuilt`, which fails until STEP-3 (it now sees organization).

**STEP-3 — The registry entry**
Files: `core/search/search.go`, `registry.go`, `handles_test.go`; `core/vocabkey/vocabkeytest/vocabkeytest.go`.
Do: `KindOrganization`; `handle(KindOrganization, 2)` after place; the `KindSpec.Handle` comment and the `init` doc comment ("persons, events, places and organizations, then sources"); the `catalog_search_inputs` comment in `core/database/searchindex/inputs.go` ("each primary-kind summary"); `Unbuilt` empty; T-1, T-2, T-5; update the pinned 13 in `TestRebuildIndexesSummaryInputs`.
Check: `CGO_ENABLED=1 go test -tags fts5 ./core/search/... ./core/database/searchindex/... ./core/vocabkey/...` passes.

**STEP-4 — The Swift kind**
Files: `macos/App/Platform/CatalogSearchKind.swift`, `macos/App/Features/Catalog/Search/CatalogSearchHitPresentation.swift`, `macos/App/Platform/GenealogyStore.swift` (two doc comments), `macos/ProvenenciaTests/CatalogSearchTests.swift`, `SearchCatalogStoreTests.swift`. Skill: `add-swift-test`.
Do: the case; `.organization` joins both shared arms (the `kindLabel` one stays a `preconditionFailure`); the `leadThumbnail` doc comment and the `memberCount` and `summary` comments say "a primary-kind hit"; T-7, T-8.
Check: `CGO_ENABLED=1 go test -tags fts5 ./api/ffi/...` passes, `TestSwiftVocabularyMatchesGo` included; `scripts/check-pr.sh` on macOS runs `xcode-test` with no failure or Swift warning. On a runner that is not macOS, report T-7, T-8 and the Swift warning check as not run, and say so in the PR body.

**STEP-5 — FFI**
Files: `api/ffi/handlers/search_catalog.go`, `search_catalog_test.go`.
Do: the `fillHitSummaries` and `engine.proto` comments, then `./scripts/generate-proto.sh`; T-6.
Check: `CGO_ENABLED=1 go test -tags fts5 ./api/ffi/...` passes.

**STEP-6 — Docs**
Files: `.agents/skills/add-searchable-kind/SKILL.md`, `docs/deployment-plan/spike-17/completed.md`, `docs/deployment-plan/spike-17/deployment-plan.md` (map row), this plan (status), `VERSION`, `core/version.go`, `macos/Provenencia.xcodeproj/project.pbxproj` (`MARKETING_VERSION`).
Do: the version bump (header); the skill's priority lists read "persons 4, events 3, places 2, organizations 2, sources 1"; its `Handle` row says "Conclusion handle kinds (the primary kinds)"; per the Definition of done.
Check: `scripts/check-pr.sh` prints `check-pr: PASS`.

Commits: one per behavior; STEP-3 and STEP-4 are one commit, since `TestSwiftVocabularyMatchesGo` fails between them. The subject is one full imperative sentence that says what changed for the researcher, ending in a period, like the rest of `git log` ("Restore list scroll after the sort is applied."). No WIP commits.

## 8. Tests

| ID | Layer | File · test | Case: input → expected | Covers |
| --- | --- | --- | --- | --- |
| T-1 | Go | `core/search/handles_test.go` `TestHandleSearchFindsOrganizations` *(new)*, table-driven over one fixture | Promoted "Smith" + "Smith family", "Mary Smith" person, an organization promoted with no names (`f.organization()`, as `TestHandleWithoutValuesIsFoundByRef` promotes a bare person), then labelled "the Brown household" with `writes.RunChanges(f.C, writes.Op{Action: "set_research_label", UserID: f.user}, …canonicalentities.SetLabel…)`, as the `SetResearchLabel` handler (`api/ffi/handlers/conclusion_detail.go`) does; the `canonical_entities` effect reprojects it (`TestSetResearchLabel` searches after it): "Smith" no kinds → `organization:` and `person:` refs; "Smith" kind organization → one hit, title "Smith", location section `organizations`, entity id, member count 1; "family" → reason `name`, snippet "Smith family"; "Brown" → the labelled hit, title "the Brown household"; the ref → reason `ref`; a second "Smith" organization merged into the first (as `TestMergedHandleLeavesTheIndex`) → one hit | AC-1.1, AC-1.2, AC-1.4, AC-1.5, AC-1.6, D-1 |
| T-2 | Go | same file, `TestKindPriorityIsATenthOfTheScore` | Add an organization hit at equal text → order person, event, organization, place, source, evidence_graph, source_type | D-5 |
| T-3 | Go | `core/database/searchindex/searchindex_test.go` `TestMatchTextListsEachAlternateOnce` | New rows, organization head: summary `Names` Smith, Smith family with `cached` Smith, smith, Smith family, Smyth → title "Smith", secondary `=\tSmith family`, `=\tSmyth`; no summary row with `cached` Smith, Smith family → title "", secondary `=\tSmith`, `=\tSmith family` | D-1, D-2, D-9 |
| T-4 | Go | same file, `TestEventSecondaryIndexesDating` | Pinned version 14 | D-6 |
| T-5 | Go | `core/search/handles_test.go` `TestRebuildIndexesHandles` | Add a promoted organization "Smith"; set the stored version to 13 (not 0); after `EnsureCatalog`, "Smith" kind organization finds it and the stored version is `searchindex.ProjectionVersion` | AC-3.1, D-6 |
| T-6 | Go | `api/ffi/handlers/search_catalog_test.go` `TestSearchCatalogOrganizationHit` *(new)* | `citedOrganization`; `SearchCatalog` "Smith family", kinds `organization` → one hit, kind `organization`, summary names `["Smith", "Smith family"]`, location section `organizations`, entity id = the hit id | AC-1.1, AC-1.3 |
| T-7 | Swift | `CatalogSearchTests.primaryHitsReadTheirDescriptor` | The organization filter removed: every `EvidencePrimaryKind` reads its descriptor chip and mark | AC-1.1, D-8 |
| T-8 | Swift | `SearchCatalogStoreTests.filtersSeededHitsByRequestedKinds` | Seed an `organization` hit `o1`; kinds `["organization"]` → `["o1"]` | AC-2.1 |

AC-1.3, AC-2.1 and AC-2.2 are manual (§10 steps 3 and 6): opening a hit and picking in Promote are generic code this PR does not change. `TestHandleKindsArePrimaryKinds` and `TestMatcherByKindIsBuilt` now hold four kinds with no edit. Must stay green: everything `scripts/check-pr.sh` runs. Most likely to break: `core/search` ranking tests (`TestSimilarTitlesRankThePersonAheadOfTheSource`), place and person match-text tests (STEP-2's signature), `TestSwiftVocabularyMatchesGo`.

## 9. Definition of done

```
- [ ] Every AC in §2 is true: test name or manual check line for each
- [ ] Every T-# in §8 exists and passes
- [ ] scripts/check-pr.sh prints check-pr: PASS (gofmt, go vet, go test, Xcode tests with no Swift warning, catalog and plan-doc checks)
- [ ] No Out line was implemented; no code outside §4 / §6 was refactored
- [ ] New user-facing copy is in L10n + Localizable.xcstrings; no stale strings left
- [ ] Sweep: each renamed or deleted name `rg`'d by its old, qualified name across `.agents/`, `.cursor/rules/`, `docs/*.md`, `api/proto/` and `L10n.swift` with no hit left (`rowsOf`, `Summaries.Organization` never added); `scripts/check-guidance-names.py` passes (check-pr runs it)
- [ ] Every row of **Rules this plan bends** has the user's answer, and its rule is updated
- [ ] UI matches the brief inventory; no new kit primitive unless the brief marks it New
- [ ] Version bump as the header says (VERSION, core/version.go, MARKETING_VERSION together) — or none
- [ ] This plan: Status → Landed in #N (date); a Landed note lists every difference from the plan
- [ ] deployment-plan.md: map row status; completed.md: one short paragraph of what shipped
- [ ] Brief moved to design/archive/ and design/README.md updated (if gated)
- [ ] Domain doc updated if a rule in docs/*.md changed: add-searchable-kind's priority and Handle rows (STEP-6)
- [ ] PR description: what shipped, AC evidence, deviations, manual check
```

## 10. Manual check

1. Open the dogfood project (indexed before this build). The first open rebuilds the index (AC-3.1).
2. Omnibar "Smith": the Smith household is listed with the organization mark, "Organization" chip, "Household" second line and its `ORG-` ref, beside the Smith people (AC-1.1).
3. Omnibar "family" (or another of its alternate names): the household, with "Name: Smith family" (AC-1.2). Return opens the Organization page; Back returns (AC-1.3).
4. Omnibar "Air Force": the Air Force organization. Omnibar the household's `ORG-` ref: the household (AC-1.5). The merged 1911 household is not listed (AC-1.6).
5. Give an unnamed organization the research label "the Brown household"; omnibar "Brown": it is listed, titled in italics (AC-1.4).
6. On a 1911 census graph, Promote, the household row, Find another record…, "Smith": the 1901 household is listed; pick it, then cancel (AC-2.1). "Jones": "No organizations match “Jones”" (AC-2.2).

## 11. Risks and stop conditions

| Risk | Mitigation |
| --- | --- |
| The new matcher signature changes a person's or place's document | `TestMatchTextListsEachAlternateOnce` keeps its expected values; `TestAlternateToponymIsMatchContext` stays green unchanged |
| A ranking test's expected order moves | Only T-2 is edited; any other ranking test that moves is a Stop |
| `event_name` values change an event's document | The event matcher does not read `v`; event tests stay green |

**Stop and report if:**

- `RowsForSearch` does not return organization rows for organization ids (S17-08's §4 row is not true).
- An existing `core/search` ranking test other than T-2 needs a new expected order.
- `TestMatchTextListsEachAlternateOnce`'s existing place or person rows need a new expected value after STEP-2.
- A head `reprojectHandleBatch` upserts has no node in `g` after `loadHandleSummaries` (`titleValues` would load it a second time).
- `RowOf` cannot read the kind from a zero `H` (a summary type whose `PrimaryKind` reads its fields).
- `OmnibarResultsModel` or `PromoteModel` needs a code change for organization hits to open or pick.

## 12. Open questions

None.

## 13. PR

**Title:** S17-10 — Organizations in search
**Body:** objective in one sentence; what shipped against each US; AC evidence; deviations from the plan; manual check; `Plan: docs/deployment-plan/spike-17/prs/S17-10-organizations-in-search.md`.
