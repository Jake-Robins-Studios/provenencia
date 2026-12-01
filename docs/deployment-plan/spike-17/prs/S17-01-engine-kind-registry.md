# S17-01 — Engine kind registry

**Status:** Draft
**Spike / slice:** Spike 17 · Slice 1 — Kinds as data
**Map row:** [`../deployment-plan.md`](../deployment-plan.md#pr-map)
**Brief:** — (no chrome change: every list, badge, page and search hit looks the same)
**Board:** —
**Depends on:** —
**Blocks:** S17-16, S17-04, S18-25
**Branch:** `s17-01-engine-kind-registry`
**Version bump:** patch — a refactor with no new feature; the nav counts reply changes shape, and the app and the dylib ship together ([`docs/versioning.md`](../../../versioning.md))
**Skills to load:** [`add-ffi-handler`](../../../../.agents/skills/add-ffi-handler/SKILL.md), [`add-searchable-kind`](../../../../.agents/skills/add-searchable-kind/SKILL.md), [`add-workspace-place`](../../../../.agents/skills/add-workspace-place/SKILL.md), [`add-swift-test`](../../../../.agents/skills/add-swift-test/SKILL.md)
**Rules that bind:** `.cursor/rules/go-tests.mdc`
**Context:** working rule "Organization is a fourth primary kind, and kinds are data" ([map](../deployment-plan.md#kinds-and-vocabulary)); [`conclusion-reconciliation.md`](../../../conclusion-reconciliation.md) (the summary-on-the-wire row)
**Planned:** 2026-12-01 against `main` @ `26cc145`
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

Every Go place that switches on person, event and place reads a table keyed by the kind instead. Adding organization (S17-04) then becomes one entry per table, and a guard test names each table that still lacks the entry. Today a fourth kind means about a dozen hand-written `case` lines across five packages, and missing one fails silently.

**Why now.** The working rule "kinds are data" binds every organization PR. This PR is the engine half; S17-02 and S17-17 do the app.

**What stays.** Every list, count, search hit, detail page and Promote row reads and looks exactly as before. `vocabkey.PrimaryKinds` stays the one declared list.

## 2. User stories

**US-1.** As a contributor adding a primary kind, when I add it to `vocabkey.PrimaryKinds`, every engine table that needs an entry for it fails a test that names the table, so nothing is missed.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-1.1 | Each kind table in Codebase fit | Its keys equal `vocabkey.PrimaryKinds()`, checked by a test |
| AC-1.2 | `IsPrimaryKind("organization")` today | `false`; `IsPrimaryKind` reads `PrimaryKinds`, so adding the kind there is the one change that makes it `true` |

**US-2.** As a researcher, nothing changes.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-2.1 | The sidebar after a recount | Sources, Persons, Events and Places show the same badges as before; a project with no handles shows 0 on each Conclusion row |
| AC-2.2 | A summary read for a person, event or place id (search, Promote, detail, Person page) | The same `ConclusionSummary` as before, picture paths included |
| AC-2.3 | Omnibar search for a person, an event and a place | The same hits, titles, secondary lines and locations as before |
| AC-2.4 | Opening a Person, Event or Place page | The same summary and, for a Person, the same derived rows; for a Place, the same relationships |

## 3. Scope

| In | Covered by |
| --- | --- |
| `IsPrimaryKind` reads `PrimaryKinds` | STEP-1, AC-1.2 |
| `workspacelocation`: one kind → section table | STEP-1, AC-1.1 |
| `conclusionsummaries`: one kind reader table behind `Want`, `Summaries`, `ByIDs`, `RowsForSearch`, `PictureImageFileIDs` and the display check | STEP-2, STEP-3, AC-1.1, AC-2.2 |
| `searchindex`: one kind → match text table | STEP-4, AC-1.1, AC-2.3 |
| `core/search`: `locationFor` reads the Handle flag | STEP-4, AC-2.3 |
| FFI: one kind table behind `conclusionSummaryProto` and `attachSummary` | STEP-5, AC-1.1, AC-2.2, AC-2.4 |
| Nav counts: a list by section on the wire, in Go and Swift | STEP-6, STEP-7, AC-2.1 |
| Docs and skills | STEP-8 |

| Out | Home |
| --- | --- |
| Each kind's title Property and the title rule | S17-16 |
| Swift kind presentation, colors and per-kind copy | S17-02, S17-17 |
| The organization kind and its entries | S17-04 |
| `deleteimpact` `titleOrRef` | S17-16 |
| The typed accessors `Summaries.Person`, `Event`, `Place` and the per-kind `…ByIDs`, `List…` functions | Stay; they are per-kind content |
| `ConclusionSummary`'s `oneof` in `engine.proto` | Stays; S17-09 adds the organization case |
| The prose kind lists in `conclusion-layer-data-model.md` §5.3 and §6 | S17-04, when they stop being true |

## 4. Current state

| Area | Where | Today |
| --- | --- | --- |
| Primary kinds | `core/vocabkey/vocabkey.go` `PrimaryKinds`, `IsPrimaryKind` | `IsPrimaryKind` is its own `switch`, a second copy of the list |
| Location | `core/workspacelocation/conclusion.go` `Conclusion` | A three-`case` switch from kind to `Persons`/`Events`/`Places` |
| Summaries | `core/database/conclusionsummaries/compose.go` `Want`, `Want.Add`, `Summaries`, `NewSummaries`, `ByIDs`, `RowsForSearch`, `PictureImageFileIDs` | One field, one map and one `if` per kind in each |
| Display check | `core/database/conclusionsummaries/display_register.go` `checkDisplay` | A type switch over `PersonSummary`, `EventSummary`, `PlaceSummary` |
| Test kinds | `core/database/conclusionsummaries/conclusionsummariestest/inputs.go` `Kinds` | A hand-kept copy of the three kinds |
| Search text | `core/database/searchindex/handles.go` `matchText` | A switch with per-kind bodies, then a shared label step that reads `alts` |
| Search location | `core/search/fts.go` `locationFor` | Three `case`s that each call `workspacelocation.Conclusion` with a constant |
| Wire summary | `api/ffi/handlers/conclusion_summaries.go` `conclusionSummaryProto` | A switch from kind to the `oneof` case |
| Detail summary | `api/ffi/handlers/conclusion_detail.go` `attachSummary` | A switch with per-kind bodies (Person derived rows, Place relationships) |
| Nav counts | `api/ffi/handlers/workspace_counts.go` `GetWorkspaceNavCounts`; `api/proto/engine.proto` `GetWorkspaceNavCountsResponse` fields 5–7 | Three `CountByTypeKey` calls into three named fields |
| Swift counts | `macos/App/Platform/GenealogyStore.swift` `WorkspaceNavCounts`; `macos/App/Platform/GoStore.swift` `workspaceNavCounts`; `macos/App/Platform/FakeStore.swift` `workspaceNavCounts`; `macos/App/Features/Catalog/CatalogCounts.swift` `persons`, `events`, `places`, `badge(for:)` | One stored property and one `case` per kind |
| Tests | `core/search/handles_test.go` `TestHandleKindsArePrimaryKinds`; `core/database/subjectvocab/vocabkey_test.go` `TestVocabKeysMatchSeed`; `core/workspacelocation/conclusion_test.go` `TestConclusion`; `api/ffi/handlers/workspace_counts_test.go` `TestGetWorkspaceNavCounts`; `macos/ProvenenciaTests/CatalogCountsTests.swift`; `macos/ProvenenciaTests/OnboardingModelTests.swift` (a stub `workspaceNavCounts`) | Cover today's behavior; the counts tests read the named fields |

**Precedent.** `TestHandleKindsArePrimaryKinds` already holds `core/search`'s Handle flags to `vocabkey.PrimaryKinds()`. Every new table in this PR gets a guard of the same shape: its keys, sorted, equal `PrimaryKinds()`, sorted, and the failure message names the table.

## 5. Decisions

| ID | Decision | Why | Rejected |
| --- | --- | --- | --- |
| D-1 | One table per layer, keyed by the `vocabkey` kind, each with a guard test (§8). There is no central Go registry type. | Each layer owns its per-kind content; a central type would have to import proto and search into core | One registry struct in `vocabkey` — it would import the packages that import it |
| D-2 | `PrimaryKinds` stays the declared list; `IsPrimaryKind` becomes `slices.Contains(PrimaryKinds(), kind)`. | The seed imports `vocabkey`, not the reverse, and three tests already guard the list | Reading the seed's `RoleRoot` — an import cycle |
| D-3 | `Summaries` keeps one map of rows of type `any`, by entity id. The typed accessors type-assert. Each summary type has an unexported `kind() string` and `leadPicture() []byte`. | A new kind adds a type and an entry, not a field in `Summaries` | A generic `Summaries[T]` — a mixed-kind read is the point |
| D-4 | `Want` holds ids by kind, unexported. `Add` keeps a 16-byte id whose kind has a reader entry and ignores the rest; the zero `Want` stays usable. `IDs(kind)` reads one kind's ids; `WantOf(map[string][][]byte)` builds one through `Add` for the test literals. | Callers keep `var w Want; w.Add(…)`; `persondetail` and the tests that set fields switch to `IDs` and `WantOf` | Exported fields per kind — a new kind adds a field |
| D-5 | The display check finds the stored row's reader through `kind()`. An unknown type is the same error as today. | One lookup replaces the type switch | — |
| D-6 | `matchText`'s per-kind bodies become entries returning title, secondary lines and the alternates the label step reads. The label step stays shared, after the lookup. | The label rule is the same for every kind | — |
| D-7 | `locationFor` replaces its three handle `case`s with one: when `kindSpec(d.kind)` has `Handle`, call `workspacelocation.Conclusion(d.kind, …)`. | The Handle flag is the registry's own handle marker | — |
| D-8 | The FFI table entry has two funcs: `wire` (a row to the `oneof`) and `attach` (the detail read's summary and its kind's extras). | `attachSummary`'s Person derived rows and Place relationships stay with their kind | — |
| D-9 | Nav counts send `repeated ConclusionCount conclusions = 8`, one per primary kind in `PrimaryKinds` order, with the workspace section and the count, 0 included. Fields 5–7 are reserved. | Swift maps the section to a sidebar row with no kind table of its own | Sending the kind — Swift would need a kind → section table, a copy of `workspacelocation` |
| D-10 | `CatalogCounts` stores `[WorkspaceSection: Int]` for the Conclusion rows. `badge(for:)` reads `sources`, else that map. A section the reply does not name has no badge. | One property per kind goes | — |
| D-11 | `FakeStore` keeps its own kind → section pairs as fixture data, beside its `handleCount`. | The fake holds data; S18-38 reshapes what it composes | Reading a Swift kind table — none exists until S17-17 |

**Rules this plan bends.** None.

## 6. Design

### Codebase fit

| New *(this PR adds)* | Kind | Closest existing | Why not reuse or extend it |
| --- | --- | --- | --- |
| `workspacelocation.conclusionSections` *(new)* | table | `workspacelocation.Conclusion` switch | Replaces it; `Conclusion` keeps its signature |
| `workspacelocation.ConclusionSection(kind string) (string, bool)` *(new)* | func | `Conclusion` | Nav counts need the section without a `Location` |
| `conclusionsummaries.kindReader` *(new)*, `kindReaders` *(new)* | type, table | the `persons`, `events`, `places` composers | Wraps them; each entry holds `read(g, ids, store, rec)` and `check(g, v, id, stored)` |
| `Summaries.Row(id []byte) (any, bool)` *(new)* | method | `Summaries.Person` | The FFI table reads a row without knowing its type |
| `Want.IDs(kind string) [][]byte` *(new)*, `WantOf(byKind map[string][][]byte) Want` *(new)* | method, func | `Want.Persons` and the other fields | They replace the fields for the callers that read or set them |
| `searchindex.matchers` *(new)* | table | `matchText` switch | Replaces the switch |
| `handlers.conclusionKind` *(new)*, `conclusionKinds` *(new)* | type, table | `conclusionSummaryProto`, `attachSummary` switches | Replaces both switches; the two funcs keep their signatures |
| `engine.ConclusionCount` *(new)* | proto message | `GetWorkspaceNavCountsResponse` fields 5–7 | Replaces them |
| `CatalogCounts.conclusions` *(new)* | Swift property | `persons`, `events`, `places` | Replaces them |
| Guard tests (§8) | tests | `TestHandleKindsArePrimaryKinds` | Same shape, one per table |

**Builds on.** `vocabkey.PrimaryKinds`; `core/search` `KindSpec.Handle` and `kindSpec`; the guard shape of `TestHandleKindsArePrimaryKinds`.
**Deletes.**
- `IsPrimaryKind`'s switch.
- `Conclusion`'s switch.
- `Want`'s `Persons`, `Events` and `Places` fields.
- `Summaries`' three maps.
- The three handle `case`s in `locationFor`.
- The switches in `matchText`, `conclusionSummaryProto` and `attachSummary`.
- `GetWorkspaceNavCountsResponse` `persons`, `events`, `places`.
- `WorkspaceNavCounts.persons/events/places`.
- `CatalogCounts.persons/events/places`.
- `conclusionsummariestest.Kinds`' literal, which becomes `vocabkey.PrimaryKinds()`.

`NewSummaries(ps, es, pl)` stays: `persondetail` builds person and event rows with it, and its body fills the one map.

**Next adds.**
- S17-04 adds `Organization` to `PrimaryKinds`. The guards then name every table here.
- S17-09 adds the organization entries and a `ConclusionSummary` `oneof` case.

### Reach

None — no new path into existing code. Every caller reads the same values through the tables.

### Scale

None — no write, list or loop changes. Each table lookup replaces a switch on the same call. At the map's Scale, the nav counts are still one `CountByTypeKey` per primary kind.

### Edges

- **Assumptions.**
  - A summary map keyed by entity id holds one row per id. That stays true, because an id has one kind.
  - `Want.Add` with an unknown kind or a short id keeps nothing (T-3).
- **Neighbors.**
  - A merged handle is still absent from its kind's rows.
  - An association kind (`participation`) has no reader, matcher, FFI or location entry, and is ignored as today (T-1, T-3).
- **Removed inputs.** None — no input is dropped.
- **Real data.** None — no seed or configuration drives a rule.
- **Untrusted size.** None — the tables are code, three entries each.

### Schema

None — no catalog change.

### Go core

| Package | Change |
| --- | --- |
| `core/vocabkey` | `IsPrimaryKind(kind string) bool` is `slices.Contains(PrimaryKinds(), kind)` |
| `core/workspacelocation` | `conclusionSections map[string]string` *(new)*; `ConclusionSection(kind string) (string, bool)` *(new)*; `Conclusion` reads the table |
| `core/database/conclusionsummaries` | `type kindReader struct { read func(g *graphcache.Graph, ids [][]byte, store bool, rec *inputBudget) (map[string]any, map[string][]graphcache.InputKey, error); check func(g *graphcache.Graph, v vocab, id []byte, stored any) error }` *(new)*. `var kindReaders = map[string]kindReader{…}` *(new)*, one entry per kind wrapping its composer. `Want struct { ids map[string][][]byte }`. `ByIDs` (store true, no recorder) and `RowsForSearch` (store false, a recorder) loop `kindReaders` over the wanted kinds. `PictureImageFileIDs` loops rows through `leadPicture()` in id order. `checkDisplay` looks up `kindReaders[row.kind()]` |
| `core/database/searchindex` | `var matchers = map[string]func(id []byte, v handleValues, s conclusionsummaries.Summaries) (title string, secondary, alts []string)` *(new)*; `matchText` looks up `h.kind`, then runs the shared label step |
| `core/search` | `locationFor`: one handle branch through `kindSpec` |

`PictureImageFileIDs` sorts its rows by entity id, so its output order no longer depends on kind order. Callers pass it to `files.RelPaths`, which does not read order.

### FFI

`api/proto/engine.proto`:

```proto
message ConclusionCount {
  string section = 1; // workspacelocation section: "persons", "events", "places"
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
- `type conclusionKind struct { wire func(row any, paths map[string]string) *engine.ConclusionSummary; attach func(c *database.Catalog, d conclusiondetails.Detail, out *engine.ConclusionDetail, inputs *graphcache.PageInputs) ([]byte, error) }` *(new)*.
- `var conclusionKinds = map[string]conclusionKind{…}` *(new)*.
- `conclusionSummaryProto` reads `s.Row(id)` and the kind's `wire`.
- `attachSummary` looks up the type key's entry, and has no summary when there is none.
- `GetWorkspaceNavCounts` loops `vocabkey.PrimaryKinds()`, calling `CountByTypeKey` and `workspacelocation.ConclusionSection`.

### macOS

| Building block | Component | Home | Notes |
| --- | --- | --- | --- |
| Counts value | `WorkspaceNavCounts { sources: Int; conclusions: [WorkspaceSection: Int] }` | `macos/App/Platform/GenealogyStore.swift` | A reply section that `WorkspaceSection(rawValue:)` does not know is skipped |
| Mapping | `GoStore.workspaceNavCounts` | `macos/App/Platform/GoStore.swift` | Builds the map from `resp.conclusions` |
| Fake | `FakeStore.workspaceNavCounts` | `macos/App/Platform/FakeStore.swift` | Pairs `("person", .persons)`, `("event", .events)`, `("place", .places)` with `handleCount` |
| Badges | `CatalogCounts.conclusions`, `badge(for:)` | `macos/App/Features/Catalog/CatalogCounts.swift` | Per D-10 |

States: unchanged. A failed recount leaves the badges as they were.

### Strings

None — no copy changes.

## 7. Steps

**STEP-1 — Primary kinds and locations read one list**
Files: `core/vocabkey/vocabkey.go`, `core/workspacelocation/conclusion.go`, `core/workspacelocation/conclusion_test.go`.
Do: D-2. Add `conclusionSections` and `ConclusionSection`; `Conclusion` reads the table. Add T-1.
Check: `CGO_ENABLED=1 go test -tags fts5 ./core/vocabkey/... ./core/workspacelocation/...` passes.

**STEP-2 — Summaries read through kind readers**
Files: `core/database/conclusionsummaries/compose.go`, and wherever `PersonSummary`, `EventSummary` and `PlaceSummary` are declared (`rg -n 'type (Person|Event|Place)Summary struct' core/database/conclusionsummaries`).
Do: D-3, D-4. Add `kind()` and `leadPicture()` to the three types, `kindReaders`, `Summaries.Row`, and the new `Want` with `IDs` and `WantOf`. Rewrite `ByIDs`, `RowsForSearch`, `PictureImageFileIDs`, `NewSummaries` and the accessors over them. Move the callers that use the old fields:
- `core/database/persondetail/family.go` `PersonFamily`: `want.Persons` → `want.IDs(vocabkey.Person)`.
- The `Want{…}` literals in `core/database/conclusionsummaries/placeentries_test.go`, `conclusionsummaries_test.go`, `core/database/promotealign/perf_test.go` and `bench_test.go` → `WantOf`, with the same ids under the same kinds.

`rg -n 'Want\{|\.(Persons|Events|Places)\b' core api --type go` shows no use of the old fields after.
Check: `CGO_ENABLED=1 go test -tags fts5 ./core/database/conclusionsummaries/... ./core/database/persondetail/... ./api/ffi/handlers/...` passes.

**STEP-3 — The display check and the test kinds**
Files: `core/database/conclusionsummaries/display_register.go`, `core/database/conclusionsummaries/conclusionsummariestest/inputs.go`.
Do: D-5. Each reader entry's `check` holds its kind's current comparison, moved, not changed (the place's parent reset included). `Kinds` becomes `vocabkey.PrimaryKinds()`. Add T-2, T-3.
Check: `CGO_ENABLED=1 go test -tags fts5 ./core/database/...` passes, including `display_cache_test.go`.

**STEP-4 — Search text and search locations**
Files: `core/database/searchindex/handles.go`, `core/search/fts.go`.
Do: D-6, D-7. Add T-4.
Check: `CGO_ENABLED=1 go test -tags fts5 ./core/database/searchindex/... ./core/search/...` passes. `TestSummarySearchFindsTheListTitle` and `TestAlternateToponymIsMatchContext` are unchanged and green.

**STEP-5 — FFI summary and detail through one table**
Files: `api/ffi/handlers/conclusion_summaries.go`, `api/ffi/handlers/conclusion_detail.go`.
Do: D-8. Each entry's `attach` holds its kind's current body, moved. Add T-5.
Check: `CGO_ENABLED=1 go test -tags fts5 ./api/ffi/handlers/...` passes, including `conclusion_detail_test.go` and `conclusion_summaries_test.go` unchanged.

**STEP-6 — Nav counts as a list by section (Go)**
Files: `api/proto/engine.proto`, generated Go and Swift (`./scripts/generate-proto.sh`), `api/ffi/handlers/workspace_counts.go`, `api/ffi/handlers/workspace_counts_test.go`. Skill: `add-ffi-handler`.
Do: D-9. Update `TestGetWorkspaceNavCounts`' `want`s to the three zero-count entries and add T-6.
Check: `CGO_ENABLED=1 go test -tags fts5 ./api/...` passes.

**STEP-7 — Nav counts as a list by section (Swift)**
Files: the four macOS files in §6, `macos/ProvenenciaTests/CatalogCountsTests.swift`, `macos/ProvenenciaTests/OnboardingModelTests.swift` (compiles as is; it throws). Skill: `add-swift-test`.
Do: D-10, D-11. Rewrite the `counts.persons/events/places` expectations as `badge(for:)` expectations. Add T-7.
Check: `xcodebuild test` for `ProvenenciaTests` passes with no Swift warning.

**STEP-8 — Docs**
Files:
- [`add-searchable-kind`](../../../../.agents/skills/add-searchable-kind/SKILL.md): a handle kind's match text is a `matchers` entry, and `locationFor` reads `Handle`.
- [`add-workspace-place`](../../../../.agents/skills/add-workspace-place/SKILL.md), the "Sidebar badges" line: Conclusion badges come from the recount's sections.
- [`conclusion-reconciliation.md`](../../../conclusion-reconciliation.md), the summary-on-the-wire row: names `kindReaders` and `conclusionKinds`.
- `completed.md`, the map row, this plan.

Do: per the Definition of done.
Check: `python3 scripts/check-plan-docs.py --links` on the changed docs reports no errors; `scripts/check-guidance-names.py` passes.

Commits: one per behavior. The subject is one full imperative sentence ending in a period ("Read summaries, search text and locations through one table per kind.").

## 8. Tests

| ID | Layer | File · test | Case: input → expected | Covers |
| --- | --- | --- | --- | --- |
| T-1 | Go | `core/workspacelocation/conclusion_test.go` `TestConclusionSectionsArePrimaryKinds` *(new)* | `conclusionSections`' keys, sorted → `PrimaryKinds()`, sorted; `ConclusionSection("participation")` → `"", false` | AC-1.1, AC-1.2 |
| T-2 | Go | `core/database/conclusionsummaries/compose_kinds_test.go` *(new)* `TestKindReadersArePrimaryKinds` | `kindReaders`' keys → `PrimaryKinds()` | AC-1.1 |
| T-3 | Go | same file, `TestWantAdd` *(new)* | `Add("person", 16 bytes)` kept in `IDs("person")`; `Add("participation", 16 bytes)` and `Add("person", 15 bytes)` dropped; a zero `Want` accepts `Add`; `WantOf` keeps what `Add` keeps | D-4 |
| T-4 | Go | `core/database/searchindex/handles_test.go` `TestMatchersArePrimaryKinds` *(new)* | `matchers`' keys → `PrimaryKinds()` | AC-1.1, AC-2.3 |
| T-5 | Go | `api/ffi/handlers/conclusion_summaries_test.go` `TestConclusionKindsArePrimaryKinds` *(new)* | `conclusionKinds`' keys → `PrimaryKinds()` | AC-1.1, AC-2.2, AC-2.4 |
| T-6 | Go | `api/ffi/handlers/workspace_counts_test.go` `TestGetWorkspaceNavCounts` | a project with one promoted person → `conclusions` = persons 1, events 0, places 0, in `PrimaryKinds` order | AC-2.1, D-9 |
| T-7 | Swift | `macos/ProvenenciaTests/CatalogCountsTests.swift` *(new case)* | a reply with persons 2, events 0, places 0 → `badge(for: .persons)` 2, `.events` 0, `.places` 0, `.properties` nil | AC-2.1, D-10 |

Must stay green: everything `scripts/check-pr.sh` runs. Most likely to break: `display_cache_test.go`, `core/search/handles_test.go`, `api/ffi/handlers/conclusion_detail_test.go`, `CatalogCountsTests`.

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
- [ ] Domain doc updated if a rule in docs/*.md changed: conclusion-reconciliation.md summary row (STEP-8)
- [ ] PR description: what shipped, AC evidence, deviations, manual check
```

## 10. Manual check

1. Open the dogfood project. The sidebar's Sources, Persons, Events and Places badges show the same numbers as on `main`.
2. Promote one new person on any Evidence graph. The Persons badge goes up by one without a relaunch.
3. In the omnibar, search for a known person, event and place. Each hit has the same title and secondary line as on `main`, and Return opens its page.
4. Open a Person page (Vitals and derived rows as before), an Event page and a Place page (Part of and Contains as before).

## 11. Risks and stop conditions

| Risk | Mitigation |
| --- | --- |
| A moved per-kind body changes behavior | Move bodies verbatim; the existing tests named in STEP-3 to STEP-5 stay unchanged |
| A display check that differs after the move hides a stale cached row | `display_cache_test.go` runs unchanged (STEP-3) |
| `PictureImageFileIDs`' order matters to a caller | Every caller passes it to `files.RelPaths`; check with `rg -n 'PictureImageFileIDs'` in STEP-2 |

**Stop and report if:**

- A caller reads or sets `Want`'s fields somewhere other than the five files STEP-2 names.
- An existing test in `display_cache_test.go`, `handles_test.go`, `conclusion_detail_test.go` or `conclusion_summaries_test.go` needs its expectation changed to pass.
- A Swift file other than those in §6 reads `WorkspaceNavCounts.persons`, `.events` or `.places`.
- `kindSpec` has no `Handle` flag for a primary kind at the planning base.

## 12. Open questions

None.

## 13. PR

**Title:** S17-01 — Engine kind registry
**Body:** One table per layer, keyed by kind, replaces every Go person/event/place switch; nav counts are a list by section. What shipped against US-1 and US-2; AC evidence; deviations; manual check; `Plan: docs/deployment-plan/spike-17/prs/S17-01-engine-kind-registry.md`.
