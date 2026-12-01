# S17-01 — Engine kind registry

**Status:** Landed in [#1073](https://github.com/Jake-Robins-Studios/provenencia/pull/1073) (2026-12-01)
**Spike / slice:** Spike 17 · Slice 1 — Kinds as data
**Map row:** [`../deployment-plan.md`](../deployment-plan.md#pr-map)
**Brief:** — (no chrome change: every list, badge, page and search hit looks the same)
**Board:** —
**Depends on:** —
**Blocks:** S17-16, S17-04, S18-25
**Branch:** `s17-01-engine-kind-registry`
**Version bump:** patch — a refactor with no new feature; the nav counts reply changes shape, and the app and the dylib ship together ([`docs/versioning.md`](../../../versioning.md))
**Skills to load:** [`add-ffi-handler`](../../../../.agents/skills/add-ffi-handler/SKILL.md), [`add-searchable-kind`](../../../../.agents/skills/add-searchable-kind/SKILL.md), [`add-workspace-place`](../../../../.agents/skills/add-workspace-place/SKILL.md), [`add-seeded-vocabulary`](../../../../.agents/skills/add-seeded-vocabulary/SKILL.md), [`add-swift-test`](../../../../.agents/skills/add-swift-test/SKILL.md)
**Rules that bind:** `.cursor/rules/go-tests.mdc`
**Context:** working rule "Organization is a fourth primary kind, and kinds are data" ([map](../deployment-plan.md#kinds-and-vocabulary)); [`conclusion-reconciliation.md`](../../../conclusion-reconciliation.md) (the summary-on-the-wire row)
**Planned:** 2026-12-01 against `main` @ `26cc145`
**Landed:** `conclusionsummaries.Row`'s method is `PrimaryKind()`, not `Kind()`, because `PlaceSummary` has a `Kind` field. `TestWorkspaceNavCountsConclusionHandles` and the reserved-field checks in `write_effects_test.go` moved to the new nav counts reply. The "workspace sections" parity row reads raw values with a new `sectionCase` regexp, since `rawCase` skips `case sourceTypes = "source-types"`.
**Review:** [`S17-01-engine-kind-registry.review.md`](S17-01-engine-kind-registry.review.md) — Fits with changes / Ready with changes, answered; 1 round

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

Every Go place that switches on person, event and place reads a table keyed by kind instead. Adding organization then becomes one entry per table, added by the PR that builds that layer for it. A guard test names each table that lacks an entry it should have. Today a fourth kind means about a dozen hand-written `case` lines across five packages, and missing one fails silently.

**Why now.** The working rule "kinds are data" binds every organization PR. This PR is the engine half; S17-02 and S17-17 do the app.

**What stays.** Every list, count, search hit, detail page and Promote row reads and looks exactly as before. `vocabkey.PrimaryKinds` stays the one declared list.

## 2. User stories

**US-1.** As a contributor adding a primary kind, I add it to `vocabkey.PrimaryKinds` and list the layers not built for it yet. Each PR that builds a layer adds that layer's entry and removes the kind from the list, and a guard test fails, naming the table, if an entry is missing or extra.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-1.1 | Each kind table in Codebase fit | Its keys equal `vocabkeytest.Built(layer)`, checked by a test |
| AC-1.2 | `IsPrimaryKind("organization")` today | `false`. `IsPrimaryKind` reads `PrimaryKinds`, so adding the kind there is the one change that makes it `true` |
| AC-1.3 | A primary kind with no entry in a layer's table | That layer leaves it out: no count, no location, no summary, no search document, no wire summary. No panic and no empty row |

**US-2.** As a researcher, nothing changes.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-2.1 | The sidebar after a recount | Sources, Persons, Events and Places show the same badges as before; a project with no handles shows 0 on each Conclusion row |
| AC-2.2 | A summary read for a person, event or place id (search, Promote, detail, Person page) | The same `ConclusionSummary` as before, picture paths included |
| AC-2.3 | Omnibar search for a person, an event and a place | The same hits, titles, secondary lines and locations as before |
| AC-2.4 | Opening a Person, Event or Place page | The same summary and lead picture path. A Person keeps its derived rows; a Place keeps its relationships |

## 3. Scope

| In | Covered by |
| --- | --- |
| `IsPrimaryKind` reads `PrimaryKinds`; `vocabkeytest` holds the layers each kind lacks | STEP-1, AC-1.1, AC-1.2 |
| `workspacelocation`: one kind → section table | STEP-1, AC-1.3 |
| `conclusionsummaries`: rows by kind behind `Row`; one reader table behind `ByIDs`, `RowsForSearch` and the display check; `Want` by kind | STEP-2 to STEP-4, AC-2.2 |
| `searchindex`: one kind → match text table; `core/search` `locationFor` reads `workspacelocation` | STEP-5, AC-2.3 |
| FFI: one kind table behind `conclusionSummaryProto`, `attachSummary` and `attachPictures` | STEP-6, AC-2.2, AC-2.4 |
| Nav counts: a list by section on the wire, with a section parity row | STEP-7, STEP-8, AC-2.1 |
| A durable "Adding a primary kind" note, and the map's working rule wording | STEP-9 |

| Out | Home |
| --- | --- |
| Each kind's title Property and the title rule | S17-16, which turns `PrimaryKinds` into a declared table of kind facts when it adds the first one |
| Swift kind presentation, colors and per-kind copy | S17-02, S17-17 |
| The organization kind and its entries | S17-04 (the kind and its unbuilt layers), S17-08 (location, wire), S17-09 (summaries), S17-10 (search) |
| `deleteimpact` `titleOrRef` | S17-16 |
| The typed accessors `Summaries.Person`, `Event`, `Place`; the per-kind `…ByIDs` and `List…` functions; `NewSummaries(ps, es, pl)` | They stay; they are per-kind content. S17-11 decides whether `persondetail` needs organization rows in `NewSummaries` |
| `ConclusionSummary`'s `oneof` in `engine.proto` | It stays; S17-08 adds the organization case |

## 4. Current state

| Area | Where | Today |
| --- | --- | --- |
| Primary kinds | `core/vocabkey/vocabkey.go` `PrimaryKinds`, `IsPrimaryKind` | `IsPrimaryKind` is its own `switch`, a second copy of the list |
| Location | `core/workspacelocation/conclusion.go` `Conclusion` | A three-`case` switch |
| Summaries | `core/database/conclusionsummaries/compose.go` `Want`, `Want.Add`, `Summaries`, `NewSummaries`, `ByIDs`, `RowsForSearch`, `PictureImageFileIDs` | One field, one map and one `if` per kind in each |
| Summary types | `conclusionsummaries.go` `PersonSummary`, `events.go` `EventSummary`, `places.go` `PlaceSummary` | No shared interface |
| Display check | `display_register.go` `checkDisplay` | A type switch over the three types |
| Test kinds | `core/database/conclusionsummaries/conclusionsummariestest/inputs.go` `Kinds`, `want`, `Rows` | `Kinds` is a literal; `want` and `Rows` each build a `Want` |
| `Want` field users | `core/database/persondetail/family.go` `PersonFamily` (`want.Persons`); the `Want{…}` literals in `core/database/conclusionsummaries/placeentries_test.go`, `conclusionsummaries_test.go`, `core/database/promotealign/perf_test.go`, `core/database/promotealign/bench_test.go`; `core/database/conclusionsummaries/inputs_test.go` (`w.Places`) | They read or set the per-kind fields |
| Search text | `core/database/searchindex/handles.go` `matchText`, `reprojectHandleBatch` | A switch with per-kind bodies, then a shared label step that reads `alts`. A primary kind always gets a document |
| Search location | `core/search/fts.go` `locationFor` | Three `case`s, each calling `workspacelocation.Conclusion` with a constant |
| Wire summary | `api/ffi/handlers/conclusion_summaries.go` `conclusionSummaryProto` | A switch from kind to the `oneof` case |
| Detail summary | `api/ffi/handlers/conclusion_detail.go` `attachSummary`, `attachPictures` | `attachSummary` switches per kind, reads its own `…ByIDs`, and wires with no paths. `attachPictures` patches the path back through three `Get…()` blocks |
| Nav counts | `api/ffi/handlers/workspace_counts.go` `GetWorkspaceNavCounts`; `api/proto/engine.proto` `GetWorkspaceNavCountsResponse` fields 5–7 | Three `CountByTypeKey` calls into three named fields |
| Swift counts | `macos/App/Platform/GenealogyStore.swift` `WorkspaceNavCounts`; `macos/App/Platform/GoStore.swift` `workspaceNavCounts`; `macos/App/Platform/FakeStore.swift` `workspaceNavCounts`; `macos/App/Features/Catalog/CatalogCounts.swift` | One stored property and one `case` per kind |
| Tests | `core/search/handles_test.go` `TestHandleKindsArePrimaryKinds`; `core/vocabkey/vocabkey_test.go` `TestPrimaryKinds`; `api/ffi/handlers/workspace_counts_test.go` `TestGetWorkspaceNavCounts`; `api/ffi/swift_vocabulary_test.go`; `core/database/searchindex/searchindex_test.go` `TestMatchTextListsEachAlternateOnce`; `macos/ProvenenciaTests/CatalogCountsTests.swift` | Cover today's behavior. The counts tests read the named fields |

**Precedent.** `TestHandleKindsArePrimaryKinds` already holds `core/search`'s Handle flags to `vocabkey.PrimaryKinds()`. Every table here gets a guard of that shape, compared against `vocabkeytest.Built(layer)`.

## 5. Decisions

| ID | Decision | Why | Rejected |
| --- | --- | --- | --- |
| D-1 | One table per layer, keyed by `vocabkey` kind and named `…ByKind` (Codebase fit), each with a guard. There is no central Go registry type. Plain facts about a kind join a declared list in `vocabkey` when the first one arrives (S17-16). | A layer's entries hold its own functions; a central type would import the packages that import it | One registry struct now — it has no plain fact to hold yet |
| D-2 | `PrimaryKinds` stays the declared list; `IsPrimaryKind` is `slices.Contains(PrimaryKinds(), kind)`. | The seed imports `vocabkey`, not the reverse | Reading the seed's `RoleRoot` — an import cycle |
| D-3 | A kind may be primary before every layer supports it. `vocabkeytest.Unbuilt` lists, by kind, the layers that lack it; each guard compares its keys to `Built(layer)`. In production, a kind with no entry is left out of that layer (AC-1.3). Loops run in `PrimaryKinds()` order and skip kinds with no entry. | S17-04 makes organization primary; its location, summaries, search and wire land in S17-08 to S17-10 | Equality with `PrimaryKinds()` — S17-04 would carry three later PRs |
| D-4 | `Summaries` holds rows by kind, then by entity id, as the sealed interface `Row` (`PrimaryKind()`, `LeadPicture()`, `EntityID()`). The typed accessors read their own kind's map. `Row(kind, id)` reads any. | An id is looked up under the kind the caller names, as today | One map by id — two kinds with one id (a test fixture) overwrite each other |
| D-5 | `Want` holds ids by kind, unexported. `Add` keeps a 16-byte id whose kind has a reader and ignores the rest; the zero `Want` stays usable. `IDs(kind)` reads one kind's ids. The tests build a `Want` from a map with `conclusionsummariestest.Want` (exported), which `Rows` and `want` reuse. | Production keeps only `Add` and `IDs` | A production `WantOf` used only by tests |
| D-6 | `readerByKind`'s entry has `read` (STEP-2) and `check` (STEP-4). `checkDisplay` looks up `row.PrimaryKind()`. Each kind's comparison moves unchanged, the place's parent reset included. | One lookup replaces the type switch | — |
| D-7 | `matcherByKind` entries return title, secondary lines and the alternates the shared label step reads. In `reprojectHandleBatch`, a primary kind with no matcher gets no document, as an association kind gets none today. | The label rule is the same for every kind | — |
| D-8 | `locationFor`'s default branch returns `workspacelocation.Conclusion(d.kind, …)` when it is `ok`. There is no `kindSpec` lookup. | `sectionByKind` alone decides whether a kind has a location | Reading the `Handle` flag — a second owner |
| D-9 | `summaryByKind`'s entry has `wire(row, paths)` and an optional `prepare(c, d, out, row, inputs)` for a kind's detail extras: Person `PersonDerivedRows`, Place `AttachPlaceRelationships`. | One read and one wire for every kind | Each kind's own read and wrap — repeated three times |
| D-10 | `conclusionSummaryProto(s, kind, id, paths)` returns nil when the kind has no entry or no row, or when `wire`'s type assertion fails. | The kind argument decides, as today | — |
| D-11 | `attachSummary` reads the row through `ByIDs` and `Row`, runs `prepare`, and returns the row. `attachPictures` sets `out.Summary = wire(row, paths)` after its one `RelPaths` call. | The nil-paths wire and the three patch blocks go | — |
| D-12 | Nav counts send `repeated ConclusionCount conclusions = 8`: section and count for each primary kind with a section, in `PrimaryKinds` order, 0 included. Fields 5–7 are reserved. | Swift maps a section to a sidebar row with no kind table | Sending the kind — Swift would copy `workspacelocation` |
| D-13 | Swift parses each section with `WorkspaceSection(id:)` and skips an id it does not know. A "workspace sections" parity row holds the Go section constants to the enum. | The type's own doc says `init(id:)`; the parity row catches a rename | `init(rawValue:)` |
| D-14 | `CatalogCounts` stores `[WorkspaceSection: Int]` for the Conclusion rows. `badge(for:)` reads `sources`, else that map. `FakeStore` keeps its own kind → section pairs as fixture data. | One property per kind goes; the fake holds data | — |

**Rules this plan bends.** None. The map's "kinds are data" rule already names this mechanism: one declared kind list, one table per layer with a guard, and plain facts in the declared list from S17-16.

## 6. Design

### Codebase fit

| New *(this PR adds)* | Kind | Closest existing | Why not reuse or extend it |
| --- | --- | --- | --- |
| `core/vocabkey/vocabkeytest` *(new)*: `Unbuilt map[string][]string`, `Built(layer string) []string`, layer constants `LayerLocation`, `LayerSummaries`, `LayerSearch`, `LayerWire` | test helper package | `TestHandleKindsArePrimaryKinds`'s inline compare | Five guards share one list of unbuilt layers |
| `workspacelocation.sectionByKind` *(new)*, `ConclusionSection(kind string) (string, bool)` *(new)* | table, func | `Conclusion` switch | Replaces the switch; nav counts need the section alone |
| `conclusionsummaries.Row` *(new)*, `Summaries.Row(kind string, id []byte) (Row, bool)` *(new)* | interface, method | `Summaries.Person` | FFI wires a row without its type |
| `conclusionsummaries.kindReader` *(new)*, `readerByKind` *(new)* | type, table | the `persons`, `events`, `places` composers | Wraps them |
| `Want.IDs(kind string) [][]byte` *(new)* | method | `Want.Persons` | Replaces the fields for `PersonFamily` |
| `conclusionsummariestest.Want(byKind map[string][][]byte) conclusionsummaries.Want` *(new, exported)* | test helper | `conclusionsummariestest.want`, `Rows` | They reuse it |
| `searchindex.matcherByKind` *(new)* | table | `matchText` switch | Replaces it |
| `handlers.conclusionKind` *(new)*, `summaryByKind` *(new)* | type, table | `conclusionSummaryProto`, `attachSummary`, `attachPictures` | Replaces their per-kind code |
| `engine.ConclusionCount` *(new)* | proto message | `GetWorkspaceNavCountsResponse` fields 5–7 | Replaces them |
| `CatalogCounts.conclusions` *(new)* | Swift property | `persons`, `events`, `places` | Replaces them |

**Builds on.** `vocabkey.PrimaryKinds`; the guard shape of `TestHandleKindsArePrimaryKinds`; the `swift_vocabulary_test.go` rows; `WorkspaceSection(id:)`.

**Deletes.**
- `IsPrimaryKind`'s switch and `Conclusion`'s switch.
- `Want`'s `Persons`, `Events` and `Places` fields, and `Summaries`' three maps.
- `checkDisplay`'s type switch.
- The switch in `matchText`, the three handle `case`s in `locationFor`, and the switch in `conclusionSummaryProto`.
- In `attachSummary`: its per-kind reads and its nil-paths wire.
- In `attachPictures`: its three `Get…()` path blocks.
- `GetWorkspaceNavCountsResponse` `persons`, `events`, `places`; `WorkspaceNavCounts.persons/events/places`; `CatalogCounts.persons/events/places`.
- `conclusionsummariestest.Kinds`' literal, which becomes `vocabkey.PrimaryKinds()`.

**Next adds.**

| Layer (`vocabkeytest` name) | Table | Organization's entry lands in |
| --- | --- | --- |
| — | `vocabkey.PrimaryKinds`; `Unbuilt[organization]` = all four layers | S17-04 |
| `LayerLocation` | `workspacelocation.sectionByKind` | S17-08 |
| `LayerWire` | `handlers.summaryByKind`, plus the `oneof` case | S17-08 |
| `LayerSummaries` | `conclusionsummaries.readerByKind` | S17-08 (the page's summary) |
| `LayerSearch` | `searchindex.matcherByKind`; `core/search` `handle(…)` | S17-10 |

S17-09 adds nothing here; the list reads the summary reader.

### Reach

| New path or state | Destination | Checked |
| --- | --- | --- |
| A primary kind with no entry in a layer (from S17-04 on) | Nav counts, `locationFor`, `reprojectHandleBatch`, `Want.Add`, `conclusionSummaryProto`, `attachSummary` | Each leaves the kind out (AC-1.3, T-8); none indexes an empty title or a zero row |

### Scale

None — no write, list or loop changes. Each table lookup replaces a switch on the same call. At the map's Scale, the nav counts are still one `CountByTypeKey` per primary kind.

### Edges

- **Assumptions.**
  - Rows are looked up under the kind the caller names, so two kinds sharing an id stay apart (D-4).
  - `Want.Add` with an unknown kind or a short id keeps nothing (T-3).
  - Kind order is `PrimaryKinds()`, never map order (D-3).
- **Neighbors.**
  - An association kind (`participation`) has no entry in any table, as today.
  - A merged handle is still absent from its kind's rows.
- **Removed inputs.** None — no input is dropped.
- **Real data.** None — no seed or configuration drives a rule.
- **Untrusted size.** None — the tables are code, three entries each.

### Schema

None — no catalog change.

### Go core

| Package | Change |
| --- | --- |
| `core/vocabkey` | `IsPrimaryKind` per D-2 |
| `core/vocabkey/vocabkeytest` *(new)* | Per Codebase fit. `Built(layer)` is `PrimaryKinds()` minus each kind whose `Unbuilt` entry names `layer`. `Unbuilt` is empty in this PR |
| `core/workspacelocation` | `sectionByKind map[string]string`; `ConclusionSection`; `Conclusion` reads the table |
| `core/database/conclusionsummaries` | `type Row interface { PrimaryKind() string; LeadPicture() []byte; EntityID() []byte; isRow() }`, implemented by the three summary types. `type kindReader struct { read func(g *graphcache.Graph, ids [][]byte, store bool, rec *inputBudget) ([]Row, map[string][]graphcache.InputKey, error); check func(g *graphcache.Graph, v vocab, id []byte, row Row) error }`. `Summaries { rows map[string]map[string]Row; inputs … }`. `ByIDs` (store true, no recorder) and `RowsForSearch` (store false, a recorder) run `read` per wanted kind. `PictureImageFileIDs` walks kinds in `PrimaryKinds()` order. `NewSummaries` fills the person, event and place maps |
| `core/database/searchindex` | `matcherByKind map[string]func(id []byte, v handleValues, s conclusionsummaries.Summaries) (title string, secondary, alts []string)` |
| `core/search` | `locationFor` per D-8 |

### FFI

`api/proto/engine.proto`:

```proto
message ConclusionCount {
  string section = 1; // a workspacelocation section, e.g. "persons"
  int32 count = 2;    // unmerged handles of the section's kind
}
message GetWorkspaceNavCountsResponse {
  int32 sources = 1;
  reserved 2, 3, 4, 5, 6, 7;
  reserved "source_types", "metadata_fields", "files", "persons", "events", "places";
  repeated ConclusionCount conclusions = 8;
}
```

Regenerate with `./scripts/generate-proto.sh`.

`api/ffi/handlers`:
- `type conclusionKind struct { wire func(row conclusionsummaries.Row, paths map[string]string) *engine.ConclusionSummary; prepare func(c *database.Catalog, d conclusiondetails.Detail, out *engine.ConclusionDetail, row conclusionsummaries.Row, inputs *graphcache.PageInputs) (conclusionsummaries.Row, error) }`.
- `summaryByKind`, with `prepare` nil for event.
- `attachSummary(c, d, out, inputs) (conclusionsummaries.Row, error)`.
- `attachPictures(c, d, row, out)` wires the row with its paths; a nil row leaves `out.Summary` nil, as today.
- `api/ffi/swift_vocabulary_test.go` gets a "workspace sections" row: `WorkspaceSection.swift`, enum `WorkspaceSection`, `rawCase`. It wants `workspacelocation`'s `Sources`, `SourceTypes`, `Metadata`, `Properties`, `Persons`, `Events` and `Places`.

### macOS

| Building block | Component | Home | Notes |
| --- | --- | --- | --- |
| Counts value | `WorkspaceNavCounts { sources: Int; conclusions: [WorkspaceSection: Int] }` | `macos/App/Platform/GenealogyStore.swift` | — |
| Mapping | `GoStore.workspaceNavCounts` | `macos/App/Platform/GoStore.swift` | D-13 |
| Fake | `FakeStore.workspaceNavCounts`; `var workspaceNavSectionsDropped: Set<WorkspaceSection>` *(new)* | `macos/App/Platform/FakeStore.swift` | Pairs `("person", .persons)`, `("event", .events)`, `("place", .places)` with `handleCount`. The new set drops sections from the reply, for T-7 |
| Badges | `CatalogCounts.conclusions`, `badge(for:)` | `macos/App/Features/Catalog/CatalogCounts.swift` | D-14 |

States: unchanged. A failed recount leaves the badges as they were.

### Strings

None — no copy changes.

## 7. Steps

**STEP-1 — The kind list, unbuilt layers and locations**
Files: `core/vocabkey/vocabkey.go`, `core/vocabkey/vocabkey_test.go`, `core/vocabkey/vocabkeytest/vocabkeytest.go` *(new)*, `core/workspacelocation/conclusion.go`, `core/workspacelocation/workspacelocation_test.go`, `core/search/handles_test.go`.
Do: D-2, D-3. Add `vocabkeytest`, `sectionByKind` and `ConclusionSection`. `TestHandleKindsArePrimaryKinds` compares to `Built(LayerSearch)`. Add T-1 and T-9.
Check: `CGO_ENABLED=1 go test -tags fts5 ./core/vocabkey/... ./core/workspacelocation/... ./core/search/...` passes.

**STEP-2 — Summaries hold rows by kind**
Files: `core/database/conclusionsummaries/compose.go`, `core/database/conclusionsummaries/conclusionsummaries.go`, `core/database/conclusionsummaries/events.go`, `core/database/conclusionsummaries/places.go`.
Do: D-4. Add `Row` and its methods, `Summaries.Row`, and `kindReader` with `read` only, in `readerByKind`. Rewrite `ByIDs`, `RowsForSearch`, `PictureImageFileIDs`, `NewSummaries` and the accessors over them. `Want` keeps its fields in this step.
Check: `CGO_ENABLED=1 go test -tags fts5 ./core/database/... ./api/ffi/handlers/...` passes, including `TestMatchTextListsEachAlternateOnce` unchanged.

**STEP-3 — `Want` by kind**
Files: `compose.go`, `core/database/conclusionsummaries/conclusionsummariestest/inputs.go`, and the six `Want` users in §4.
Do: D-5. `PersonFamily` uses `want.IDs(vocabkey.Person)`. The literals use `conclusionsummariestest.Want` with the same ids under the same kinds. `inputs_test.go` reads `IDs(vocabkey.Place)`.
Check: `CGO_ENABLED=1 go test -tags fts5 ./core/... ./api/...` passes; `rg -n 'conclusionsummaries\.Want\{|want\.Persons\b|\bw\.(Persons|Events|Places)\b' core api --type go` prints nothing.

**STEP-4 — The display check and the test kinds**
Files: `display_register.go`, `core/database/conclusionsummaries/conclusionsummariestest/inputs.go`, `core/database/conclusionsummaries/kinds_internal_test.go` *(new)*, in package `conclusionsummaries`.
Do: D-6. `Kinds` becomes `vocabkey.PrimaryKinds()`. Add T-2, T-3.
Check: `CGO_ENABLED=1 go test -tags fts5 ./core/database/...` passes, including `display_cache_test.go` unchanged.

**STEP-5 — Search text and search locations**
Files: `core/database/searchindex/handles.go`, `core/database/searchindex/searchindex_test.go`, `core/search/fts.go`.
Do: D-7, D-8. Add T-4.
Check: `CGO_ENABLED=1 go test -tags fts5 ./core/database/searchindex/... ./core/search/...` passes; `TestSummarySearchFindsTheListTitle` and `TestAlternateToponymIsMatchContext` are unchanged.

**STEP-6 — FFI summary, detail and pictures through one table**
Files: `api/ffi/handlers/conclusion_summaries.go`, `conclusion_detail.go`, `conclusion_summaries_test.go`.
Do: D-9, D-10, D-11. Move each kind's `prepare` body unchanged. Add T-5, T-8.
Check: `CGO_ENABLED=1 go test -tags fts5 ./api/ffi/handlers/...` passes. `conclusion_detail_test.go` and the existing `conclusion_summaries_test.go` cases are unchanged.

**STEP-7 — Nav counts as a list by section (Go)**
Files: `api/proto/engine.proto`, the generated Go and Swift, `api/ffi/handlers/workspace_counts.go`, `workspace_counts_test.go`, `api/ffi/swift_vocabulary_test.go`. Skill: `add-ffi-handler`.
Do: D-12 and D-13's parity row. Run `./scripts/generate-proto.sh` (needs `protoc`, `protoc-gen-go` and `protoc-gen-swift`, per the skill). The two existing `want`s get three zero-count entries. Add T-6.
Check: `CGO_ENABLED=1 go test -tags fts5 ./api/...` passes.

**STEP-8 — Nav counts as a list by section (Swift)**
Files: the four macOS files in §6, `macos/ProvenenciaTests/CatalogCountsTests.swift`. Skill: `add-swift-test`.
Do: D-13, D-14. Rewrite the `counts.persons/events/places` expectations as `badge(for:)` expectations, and extend `refreshAllCountsPromotedPersons` for T-7. `OnboardingModelTests.swift`'s stub compiles as is.
Check: `xcodebuild test` for `ProvenenciaTests` passes with no Swift warning.

**STEP-9 — Docs**
Files:
- [`add-seeded-vocabulary`](../../../../.agents/skills/add-seeded-vocabulary/SKILL.md), step 3: an "Adding a primary kind" note. It names `PrimaryKinds`, `vocabkeytest.Unbuilt`, the four tables in Next adds, and the rule: a table and a guard, never a `switch` on kind.
- [`add-searchable-kind`](../../../../.agents/skills/add-searchable-kind/SKILL.md): a handle kind's match text is a `matcherByKind` entry; its location comes from `sectionByKind`.
- [`add-workspace-place`](../../../../.agents/skills/add-workspace-place/SKILL.md), the "Sidebar badges" line: Conclusion badges come from the recount's sections.
- [`conclusion-reconciliation.md`](../../../conclusion-reconciliation.md), the summary-on-the-wire row: `readerByKind`, `summaryByKind`.
- `completed.md`, the map row, this plan.

Check: `python3 scripts/check-plan-docs.py --links` on the changed docs reports no errors; `scripts/check-guidance-names.py` passes.

Commits: one per behavior. The subject is one full imperative sentence ending in a period ("Read summaries, search text and locations through one table per kind.").

## 8. Tests

| ID | Layer | File · test | Case: input → expected | Covers |
| --- | --- | --- | --- | --- |
| T-1 | Go | `core/workspacelocation/workspacelocation_test.go` `TestSectionByKindIsBuilt` *(new)* | `sectionByKind`' keys → `Built(LayerLocation)`; `ConclusionSection("participation")` → `"", false` | AC-1.1 |
| T-2 | Go | `core/database/conclusionsummaries/kinds_internal_test.go` `TestReaderByKindIsBuilt` *(new)* | `readerByKind`' keys → `Built(LayerSummaries)` | AC-1.1 |
| T-3 | Go | same file, `TestWantAdd` *(new)* | `Add("person", 16 bytes)` is in `IDs("person")`; `Add("participation", 16 bytes)` and `Add("person", 15 bytes)` are dropped; a zero `Want` accepts `Add` | D-5 |
| T-4 | Go | `core/database/searchindex/searchindex_test.go` `TestMatcherByKindIsBuilt` *(new)* | `matcherByKind`' keys → `Built(LayerSearch)` | AC-1.1, AC-2.3 |
| T-5 | Go | `api/ffi/handlers/conclusion_summaries_test.go` `TestSummaryByKindIsBuilt` *(new)* | `summaryByKind`' keys → `Built(LayerWire)` | AC-1.1, AC-2.2, AC-2.4 |
| T-6 | Go | `workspace_counts_test.go` `TestGetWorkspaceNavCounts` *(new case)* | one person promoted with `promotableSubject` and `promoteInDir` (`promote_test.go`) → `conclusions` = persons 1, events 0, places 0, in that order | AC-2.1, D-12 |
| T-7 | Swift | `CatalogCountsTests.swift` `refreshAllCountsPromotedPersons` *(extended)* | persons 2 → `badge(for: .persons)` 2, `.events` 0, `.properties` nil; with `.places` in `workspaceNavSectionsDropped` → `badge(for: .places)` nil | AC-2.1, D-14 |
| T-8 | Go | `conclusion_summaries_test.go` `TestConclusionSummaryProtoMisses` *(new)* | kind `"participation"` → nil; a place id asked as `"person"` → nil | AC-1.3, D-10 |
| T-9 | Go | `core/vocabkey/vocabkey_test.go` `TestPrimaryKinds` *(extended)* | `IsPrimaryKind("organization")` → false | AC-1.2 |
| T-10 | Go | `api/ffi/swift_vocabulary_test.go` "workspace sections" row *(new)* | the seven section constants → `WorkspaceSection`'s raw cases | D-13 |

Must stay green: everything `scripts/check-pr.sh` runs. Most likely to break: `display_cache_test.go`, `core/search/handles_test.go`, `searchindex_test.go`, `conclusion_detail_test.go`, `CatalogCountsTests`.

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
- [ ] Domain doc updated if a rule in docs/*.md changed: conclusion-reconciliation.md summary row (STEP-9)
- [ ] PR description: what shipped, AC evidence, deviations, manual check
```

## 10. Manual check

1. Open the dogfood project. The sidebar's Sources, Persons, Events and Places badges show the same numbers as on `main`.
2. Promote one new person on any Evidence graph. The Persons badge goes up by one without a relaunch.
3. In the omnibar, search for a known person, event and place. Each hit has the same title and secondary line as on `main`, and Return opens its page.
4. Open a Person page (Vitals, derived rows and portrait as before), an Event page and a Place page (Part of, Contains and picture as before).

## 11. Risks and stop conditions

| Risk | Mitigation |
| --- | --- |
| A moved per-kind body changes behavior | Bodies move verbatim; the existing tests in STEP-2 to STEP-6 stay unchanged |
| A display check that differs after the move hides a stale cached row | `display_cache_test.go` runs unchanged (STEP-4) |
| The proto generators are missing on the implementer's machine | `add-ffi-handler` names them; STEP-7 stops without them |

**Stop and report if:**

- A caller reads or sets `Want`'s fields somewhere other than the six files in §4.
- An existing test in `display_cache_test.go`, `core/search/handles_test.go`, `core/database/searchindex/searchindex_test.go`, `conclusion_detail_test.go` or `conclusion_summaries_test.go` needs its expectation changed to pass.
- A Swift file other than those in §6 reads `WorkspaceNavCounts.persons`, `.events` or `.places`.
- `./scripts/generate-proto.sh` cannot run.

## 12. Open questions

None.

## 13. PR

**Title:** S17-01 — Engine kind registry
**Body:** One table per layer, keyed by kind, replaces every Go person/event/place switch; nav counts are a list by section. What shipped against US-1 and US-2; AC evidence; deviations; manual check; `Plan: docs/deployment-plan/spike-17/prs/S17-01-engine-kind-registry.md`.
