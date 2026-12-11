# S20-27 — A relabel or a type change reports the Source pages it restates

**Status:** Draft
**Spike / slice:** Spike 20 · Batch 9 — Writes say what they changed
**Map row:** [`../deployment-plan.md`](../deployment-plan.md#pr-map)
**Brief:** — (no chrome change: every page shows what it shows today; only which cached pages reload changes)
**Board:** —
**Depends on:** S20-26 (landed [#1250](https://github.com/Jake-Robins-Studios/provenencia/pull/1250))
**Blocks:** —
**Branch:** `s20-27-relabel-retype-reports-source-pages`
**Version bump:** patch — a behavior-preserving rework of how shipped writes reach the cache ([`docs/versioning.md`](../../../versioning.md))
**Skills to load:** [`add-audit-scope`](../../../../.agents/skills/add-audit-scope/SKILL.md) (the effects registry), [`add-workspace-place`](../../../../.agents/skills/add-workspace-place/SKILL.md), [`add-ffi-handler`](../../../../.agents/skills/add-ffi-handler/SKILL.md) (handler tests only), [`add-swift-test`](../../../../.agents/skills/add-swift-test/SKILL.md)
**Rules that bind:** `.cursor/rules/go-tests.mdc`, `.cursor/rules/swift-tests.mdc`, `.cursor/rules/macos-client.mdc`, `.cursor/rules/catalog-audit.mdc`
**Context:** working rules "(Batch 9) A client mutation carries the rows a write returned, and nothing more" and "(Batch 9) A Source page's derived rows are a keyed read the engine reports"; the map's [S20-27 scope entry](../deployment-plan.md#s20-27--a-relabel-or-a-type-change-reports-the-source-pages-it-restates); [`catalog-caches.md`](../../../catalog-caches.md); [`core/database/effects/README.md`](../../../../core/database/effects/README.md); S20-26's plan and Landed note
**Planned:** 2026-12-11 against `main` @ `3eeaf59`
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

Relabelling a metadata field marks every visited Source page and every cached Citation list stale, and moving a Source to another type does the same to every Citation list, because the client's `.updatedMetadataField` and `.changedSourceType` mutations cannot say which pages show the field or the type. After this PR the engine names them: a field rewrite and a type change report a keyed read for each Source whose page boards restate the field or the type, and for each graph whose Citation boards do. Only those cached pages reload; the rest stay as they are.

**Why now.** Batch 9 of Spike 20, the last of the catalog query layer idea file's items. S20-26 settled the Source shell patch and the fields list's follows this PR builds on.

**What stays.** Every page shows what it shows today. `.updatedSource`, `.updatedMetadataField` (now patch-only), `.wroteTypeSuggestions` and `.changedCitationFormats` stay. A field create, a field delete, a Source rename and a Source's own value writes report what they report today.

## 2. User stories

**US-1.** As a researcher, when I relabel a metadata field, the Source pages and Citation lists that show it reload, and no other.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-1.1 | Field `Author`; type `T1` suggests it; type `T2`'s full format names `#<Author id>`; Sources `s1` (T1), `s2` (T2), `s3`–`s6` (T3, holding an Author value on the Source, an Artifact, a graph and a Citation in turn), `s7` (T3, nothing). Relabel `Author` | Effects `source_boards` = `{s1…s6}`; `citation_boards` = every graph of `s1…s6`; neither names `s7` or its graphs |
| AC-1.2 | The same, writing only `description`, then only `unknown_text` | The same ids |
| AC-1.3 | Create a field; delete one | No `source_boards`, no `citation_boards` |
| AC-1.4 | Cached Source pages `s1` (shows `f1`) and `s2` (does not); effects `source_boards [s1]` with `.updatedMetadataField(f1)` | `s1`'s page reloads (on screen) or goes stale (hidden); `s2`'s is unchanged and not stale; no `invalidations` from the mutation |
| AC-1.5 | A cached Citation list of graph `g1`; effects `citation_boards [g9]` with `.updatedMetadataField` | `g1`'s list is not stale |

**US-2.** As a researcher, when I move a Source to another type, its page and its graphs' Citation lists reload, and no other.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-2.1 | `UpdateSource` on `s1` with another type | Effects `source_boards [s1]`; `citation_boards` = `s1`'s graphs; `source_type_usage` and `counts` as today |
| AC-2.2 | `UpdateSource` on `s1`, title only; a Source create; a Source delete | No `source_boards`; no `citation_boards` from the `sources` row |
| AC-2.3 | Sources list and `s1`'s page cached; `.updatedSource(moved)` with effects `source_boards [s1]` | The list row shows the new type with no read; the page reloads and shows the new type's suggested rows |

**US-3.** As the engine, a Source's own value write keeps reporting the read the page follows.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-3.1 | `SetMetadata` on a Source; on an Artifact | `source_boards [source]`; none |

## 3. Scope

| In | Covered by |
| --- | --- |
| `inherited_values` becomes `source_boards`, its doc widened to every board the Source page holds (Go, Swift, tests, docs) | STEP-1, AC-3.1 |
| `source_metadata_fields` reports `source_boards` and `citation_boards` on an update, from one generated query | STEP-2, AC-1.1, AC-1.2, AC-1.3 |
| `sources` reports both on a `source_type_id` update | STEP-3, AC-2.1, AC-2.2 |
| `.changedSourceType` goes; `.updatedMetadataField` is patch-only; `boardVocabulary` keeps its two kept mutations | STEP-4, AC-1.4, AC-1.5, AC-2.3 |
| The caches documents and guides say so | STEP-5 |

| Out | Home |
| --- | --- |
| `.wroteTypeSuggestions`, `.changedCitationFormats` | not planned: Batch 9 rule one keeps both |
| A Source type's label or icon on a Source page | not planned: the page reads them from the types list, which `.updatedSourceType` patches |
| Bounding a format text before the token search | not planned: an over-long text over-reports, the safe direction (Edges) |

## 4. Current state

| Area | Where | Today |
| --- | --- | --- |
| Reads | `core/database/effects/registry.go` `ReadInheritedValues`, `Read.KeyTable`, `Reads`; `registry["source_metadata"]` | The one Source-keyed read the Source page follows for its boards; only `source_metadata` reports it |
| Field entry | `registry["source_metadata_fields"]` | No `Reads`: a relabel names no Source or graph |
| Source entry | `registry["sources"]` | `Reads` holds only `source_records`; a type change names no board |
| Path shapes | `core/database/effects/path.go` `sqlPath`, `onUpdate`, `onField`, `graphsOfSource` (registry.go) | `sqlPath` runs one query per id with the id bound once; `?1` may repeat |
| Metadata levels | `core/database/catalogmodel/metadata.go` `MetadataTables`, `SourcePath`, `SourceUp`; `registry.go` `metadataEffects` (builds `up(cols…)` from them) | Every level's values table, owner column and way up to the Source |
| Format token | `core/database/deleteimpact/formatrefs.go` `sqlFormatTypesNaming`, `formatToken`; `core/citationformat/parse.go` `FieldRef.Token` | A stored format names a field as `#` + its lower-case dashed uuid; deleteimpact binds that string from Go |
| What a board shows | `core/database/sourcemetadata/sourcemetadata.go` `buildBoards`, `buildEntries` | Every board (Source, Artifact, graph, Citation) holds the type's suggestions, its formats' heads at that level, the owner's values, and inherited values; each entry embeds its whole field (label, description, unknown text) |
| Page read | `api/ffi/handlers/sources.go` `GetSourceWorkspace` | Source, Artifact and graph boards; no Citation board |
| Swift reads | `macos/App/Features/Workspace/Session/CatalogMutation.swift` `CatalogRead.inheritedValues`; `api/ffi/swift_vocabulary_test.go` pins `CatalogRead` to `effects.Reads` | |
| Mutations | `CatalogMutation.swift` `.changedSourceType`, `.updatedMetadataField`; `CatalogMutationKind` (`.changedSourceType`, `.updatedMetadataField`, `boardVocabulary`); `invalidationKind`, `patchedSource` | The two mark pages stale because the engine names none |
| Source page | `CatalogQueryRegistry.swift` `.sourceWorkspace` arm | `invalidateOn: boardVocabulary`; `invalidation` closure's `.changedSourceType` arm names one page, the rest every page; follows `.reads(.inheritedValues)` |
| Citation lists | `.citationsByArtifact` arm | `invalidateOn: boardVocabulary` (every cached list); follows `.reads(.citationBoards)` |
| Callers | `macos/App/Features/Sources/SourcePageContext.swift` `applySource(_:effects:typeChanged:)`; `SourceIdentitySection.swift` (passes `typeChanged:`); `macos/App/Features/Metadata/MetadataModel.swift` (`.updatedMetadataField(updated)`) | |
| Tests | see §8 | Pin today's behavior |

**Precedent.** S20-26 (#1250): a write's effects replace a client mutation, the registry entry gains a path, the Swift descriptor follows the effects and the mutation's arm goes. `registry["source_metadata_fields"]`'s `EvidenceGraph: onField("unknown_text", sqlPath(…, sqlGraphsForUnknownFieldValues))` is the shape of a field-to-rows query; `metadataEffects` is the shape of a rule built from `MetadataTables`.

## 5. Decisions

| ID | Decision | Why | Rejected |
| --- | --- | --- | --- |
| D-1 | `ReadInheritedValues` / `inherited_values` becomes `ReadSourceBoards` / `source_boards` (Swift `CatalogRead.sourceBoards`); doc in Go core | One read for "the boards on a Source's page", which the value write already reports; the page is its one follower | `source_records` — the Go records entry and person pages follow it; a second Source-keyed read beside `inherited_values` — two reads, one follower, one reload |
| D-2 | `registry["source_metadata_fields"]` gains `Reads: {source_boards, onUpdate(sqlPath("sources", sqlFieldBoardSources))}, {citation_boards, onUpdate(sqlPath("evidence_graphs", sqlFieldBoardGraphs))}` | A board entry embeds the whole field, so any update restates it; a create is shown nowhere yet; a delete goes by `deleted` | `onField("label", …)` — a description or unknown-text edit would go stale |
| D-3 | `sqlFieldBoardSources` is built once from `catalogmodel.MetadataTables` by `fieldBoardSourcesSQL` (Go core): the Sources of a type that suggests the field or whose formats name it, and the Source of every value row of the field at every level | One query per relabel at any Scale; a new level is one `MetadataTables` entry, as `metadataEffects` | A chain of `inbound`/`up` paths — one lookup per value row; a hand-written query per level |
| D-4 | Every level counts, Citation included: a Source whose Citations alone hold the field is named and its page reloads once with no change | Its graphs' Citation boards do change, and one Source list keeps one query for both reads | A level list of what `GetSourceWorkspace` reads — a second copy of the page's shape in effects |
| D-5 | The format token is computed in SQL from `?1` (Go core); a test holds it to `citationformat.FieldRef.Token` | `effects` cannot import `core/database` or `deleteimpact` (`core/database` imports `effects`), and `sqlPath` binds only the id | Sharing `deleteimpact`'s probe — it binds a Go string |
| D-6 | `registry["sources"]` gains `{source_boards, onUpdate(onField("source_type_id", self()))}` and `{citation_boards, onUpdate(onField("source_type_id", graphsOfSource(self())))}` | A create has no cached page; a delete goes by `deleted source` | `onField` alone — it fires on create and delete |
| D-7 | No cap on the ids | The client must reload exactly the cached pages named; a cap needs a fallback that marks every page, today's behavior. Size in Scale | Reporting a list — bar 21 asks for only the pages that show the field |
| D-8 | `.changedSourceType` goes; `SourcePageContext.applySource(_:effects:)` loses `typeChanged` and sends `.updatedSource`. `.updatedMetadataField` returns nil from `invalidationKind`. `CatalogMutationKind` loses `.changedSourceType` and `.updatedMetadataField`; `boardVocabulary` is `[.wroteTypeSuggestions, .changedCitationFormats]`; `.sourceWorkspace`'s `invalidation` is `{ _, _ in .allCached(.fixed(.sourceWorkspace)) }` | Batch 9 rule one: both carried rows plus a stale mark the effects now give | — |
| D-9 | `.sourceWorkspace` follows `.reads(.sourceBoards)` where it followed `.reads(.inheritedValues)`; `.citationsByArtifact` keeps following `.reads(.citationBoards)` | The keys exist; only the reports are new | — |

**Rules this plan bends.** None.

## 6. Design

### Codebase fit

| New *(this PR adds)* | Kind | Closest existing | Why not reuse or extend it |
| --- | --- | --- | --- |
| `ReadSourceBoards`, `CatalogRead.sourceBoards` | rename | `ReadInheritedValues` | It is that read, widened (D-1) |
| `fieldBoardSourcesSQL(list []catalogmodel.MetadataLevelTables) string` *(new)*, `sqlFieldBoardSources`, `sqlFieldBoardGraphs` *(new)* in `registry.go` | func, vars | `metadataEffects`, `sqlGraphsForUnknownFieldValues` | Same source (`MetadataTables`, `SourcePath`) and same `sqlPath` use |
| `formatTokenSQL` *(new)* const in `registry.go` | SQL expression | `deleteimpact.formatToken` | D-5 |
| `TestFieldRewriteNamesTheBoardsThatShowIt`, `TestTypeChangeNamesItsBoards` *(new)* in `reads_resolve_test.go` | tests | `TestChangeOfSourceNamesCitationBoards`, `readsFixture` | Same fixture |

**Builds on.** The effects registry's `Reads` (`add-audit-scope`); `CatalogQueryRefresh.applyHiddenPolicy(followsOwnId:)` and `follows:` (`add-workspace-place`).
**Deletes.** `CatalogMutation.changedSourceType` and its arms in `invalidationKind` and `patchedSource`; `CatalogMutationKind.changedSourceType`, `.updatedMetadataField` and their `invalidationKind` arms; the `.changedSourceType` arm of `.sourceWorkspace`'s `invalidation`; `applySource`'s `typeChanged` parameter and its argument in `SourceIdentitySection`; the name `inherited_values` everywhere (sweep in §9); the `.changedSourceType` and relabel-marks-every-page sentences in the docs STEP-5 names.
**Next adds.** A table whose change restates a Source page's boards: one `ReadPath{ReadSourceBoards, …}`. A new metadata level: one `MetadataTables` entry, which `fieldBoardSourcesSQL` reads.

### Reach

| New path or state | Destination | Checked |
| --- | --- | --- |
| `source_boards` from a relabel or a type change reaches a cached page | `.sourceWorkspace` `followsOwnId` | On screen reloads, hidden goes stale, as `inherited_values` does today (`workspaceFollowsSourceHoldings`) |
| `citation_boards` from them reaches a cached Citation list | `.citationsByArtifact` `follows` | As a value write's today (`TestMetadataValuesNameCitationGraphs`) |
| A named id with no cached key | both | `reportedIDs` matches cached keys only: no read |

### Scale

At the map's Scale (3,000 Sources; a census Source with 60 graphs; at most 50 hidden pages and the one on screen):

- **Relabel of a field suggested by a type 3,000 Sources use:** two indexed queries (`source_type_metadata_fields_field_id_idx`, `sources_source_type_id_idx`, each values table's `*_field_id_idx`, `evidence_graphs_source_id_idx`; `source_types` scanned, tens of rows). Effects carry 3,000 Source ids (about 114 KB of id strings) and their graphs (about 38 bytes each). The client builds one `Set` per slot (`WorkspaceSession.reportedIDs`) and checks at most 51 page keys and the cached Citation lists: no read beyond the named cached pages on screen.
- **Type change:** one Source, its graphs (up to 60): one id plus one `inbound` lookup.
- **Today, for comparison:** every cached page and Citation list goes stale on either write.
- **Measured once** (STEP-2): `Resolve` on that relabel at 3,000 Sources of one type with 3 graphs each, and the effects' proto size; the figures go in the PR body. Throwaway: not committed (Stop conditions).

### Edges

- **Assumptions.** `sqlPath` returns only 16-byte ids (`uuidsOnly`) and memoizes per (query, id) for one change; `Resolve` dedupes each read's ids. An update change names only differing columns, and a field `Update` with nothing changed returns no change (`metadatafields.Update`), so an unchanged Save reports nothing. `?1` binds the one argument `dbsql.QueryIDs` passes.
- **Neighbors.** Field create → nothing (AC-1.3). Field delete → `deleted metadata_field`, as today; the boards that held it follow that (`followsValue: .deleted(.metadataField)`). Update of `label`, `description` or `unknown_text` → both reads (AC-1.1, AC-1.2); `unknown_text` still names the graphs of its Unknown Citation values (`EvidenceGraph`), as today. Source title, cover or date → no `source_boards` (AC-2.2). A type change → the Source and its graphs only.
- **Removed inputs.** A type's suggestion added or removed is unaudited, so it stays on `.wroteTypeSuggestions`; a format save stays on `.changedCitationFormats` (Out). A Source holding the field only on its Citations is over-reported (D-4).
- **Other writers.** Of `source_boards`: the Source's value writes (as today), a field rewrite, a type change. Of the boards it covers without reporting it: the page's own writes (`.wroteSourcePage`), an Artifact or graph joining or leaving (`source_holdings`), a field delete (`deleted`), suggestions and formats (their mutations). A Source type's own label or icon is not on a board.
- **Real data.** None — no seeded table drives a rule; the seeded types' formats are read like any other.
- **Untrusted size.** A format text is read whole by `instr` on a table of tens of rows; a crafted long text costs one scan per relabel and over-reports at worst. Ids are the engine's own.

### Schema

None — no catalog change.

### Go core

`registry.go`:

```go
// ReadSourceBoards: the metadata boards a Source's page holds: its own, each
// Artifact's and each graph's, each entry embedding its whole field. Moved when
// the Source's values change (the boards below inherit them), when a field a
// board shows is rewritten, or when the Source changes type.
ReadSourceBoards Read = "source_boards"
```

`KeyTable`, `Reads`, `TestReadsDeclare`'s map and Swift's `CatalogRead` take it in the slot `ReadInheritedValues` held (no order is pinned).

`formatTokenSQL` is `'#' || lower(substr(hex(?1),1,8) || '-' || substr(hex(?1),9,4) || '-' || substr(hex(?1),13,4) || '-' || substr(hex(?1),17,4) || '-' || substr(hex(?1),21,12))`. `fieldBoardSourcesSQL(list)` panics on a bad list, as `metadataEffects`, and returns:

```sql
SELECT id FROM sources WHERE source_type_id IN (
    SELECT source_type_id FROM source_type_metadata_fields WHERE field_id = ?1
    UNION SELECT id FROM source_types WHERE instr(COALESCE(citation_full, ''), <token>) > 0
        OR instr(COALESCE(citation_short, ''), <token>) > 0 OR instr(COALESCE(citation_list, ''), <token>) > 0)
UNION SELECT source_id FROM source_metadata WHERE field_id = ?1
UNION SELECT o.source_id FROM artifact_metadata v JOIN artifacts o ON o.id = v.artifact_id WHERE v.field_id = ?1
-- graph level likewise; Citation level:
UNION SELECT u1.source_id FROM citation_metadata v JOIN citations o ON o.id = v.citation_id
    JOIN artifacts u1 ON u1.id = o.artifact_id WHERE v.field_id = ?1
```

One `UNION SELECT` per entry, every table and column passed through `ident`. The Source level selects its `OwnerColumn` from its values table. Any other level aliases its values table `v` and its owner table `o` (`JOIN <OwnerTable> o ON o.<pkOf(OwnerTable)> = v.<OwnerColumn>`); each further hop of `SourcePath` toward the Source joins the next owner table as `u1`, then `u2` and on, on the previous alias's `SourceUp().Column`; the select is the last alias's `SourceUp().Column` (`source_id`). So Artifact and graph are one join selecting `o.source_id`, and Citation is the two joins above. `sqlFieldBoardGraphs` is `SELECT id FROM evidence_graphs WHERE source_id IN (` + `sqlFieldBoardSources` + `)`. The `source_metadata_fields` and `sources` entries per D-2 and D-6; the `source_metadata` read renamed. The `ListSourceVocabulary` doc keeps "a metadata field was written".

### FFI

None — no proto change; `WriteEffects.reads` carries `source_boards` in place of `inherited_values`.

### macOS

| Home | Change |
| --- | --- |
| `CatalogMutation.swift` | `CatalogRead.sourceBoards = "source_boards"` (doc as Go's); D-8; `.updatedMetadataField`'s doc says patch-only, as `.updatedSourceType`'s |
| `CatalogQueryRegistry.swift` | D-8, D-9; the `.sourceWorkspace` and `.citationsByArtifact` comments say a relabel and a type change reach them through `source_boards` and `citation_boards` |
| `SourcePageContext.swift`, `SourceIdentitySection.swift` | D-8; `applyWrite`'s doc names `source_boards` |
| `MetadataModel.swift` | No code change: `.updatedMetadataField(updated)` stays |

### Strings

None — no copy changes.

## 7. Steps

**STEP-1 — The page's board read is `source_boards`**
Files: `registry.go`, `reads_test.go`, `core/database/effects/README.md` (the reads paragraph), `api/ffi/handlers/metadata_test.go`, `CatalogMutation.swift`, `CatalogQueryRegistry.swift`, `SourcePageContext.swift`, `SourcePageModelTests.swift`. Skill: `add-audit-scope`.
Do: D-1, with the Go doc above; the README's two `inherited_values` mentions read `source_boards` with the widened meaning. `TestSetMetadataReportsInheritedValues` becomes `TestSetMetadataReportsSourceBoards` (T-5). `SourcePageModelTests`: `sourcePageFollowsInheritedValues` becomes `sourcePageFollowsSourceBoards`, `.inheritedValues` becomes `.sourceBoards`; `workspaceFollowsSourceHoldings`'s doc names `source_boards`.
Check: `scripts/test.sh go ./core/database/effects ./api/...` passes (`TestSwiftVocabularyMatchesGo` included); `scripts/test.sh swift -only-testing:ProvenenciaTests/SourcePageModelTests` passes; `rg "inherited_values|inheritedValues|InheritedValues" core api macos` finds nothing.

**STEP-2 — A field rewrite names the boards that show it**
Files: `registry.go`, `reads_test.go`, `reads_resolve_test.go`, `api/ffi/handlers/metadata_test.go`. Skill: `add-audit-scope`.
Do: D-2 to D-5. T-1, T-2, T-6. Then the throwaway measurement (Scale): `api/ffi/handlers/zz_measure_test.go` *(new)* (throwaway; package `handlers`, so `writeEffectsProto` is in reach) builds, in one tx on a `readsFixture`-like catalog, 3,000 `sources.Create` Sources of one type suggesting a field plus two `evidencegraphs.Create` graphs each (three with Default), times `effects.Resolve` on the relabel's changes and prints it and `proto.Size(writeEffectsProto(…))`. Run it once with `scripts/test.sh go ./api/ffi/handlers -run Measure -v` on the machine you implement on (say which in the PR body), then delete the file.
Check: `scripts/test.sh go ./core/database/effects ./api/ffi/...` passes; the figures are within the Stop conditions.

**STEP-3 — A type change names its Source's boards**
Files: `registry.go`, `reads_test.go`, `reads_resolve_test.go`, `api/ffi/handlers/source_write_effects_test.go`.
Do: D-6. T-3, T-4.
Check: `scripts/test.sh go ./core/... ./api/...` passes.

**STEP-4 — The client drops the two stale marks**
Files: `CatalogMutation.swift`, `CatalogQueryRegistry.swift`, `SourcePageContext.swift`, `SourceIdentitySection.swift`, `CatalogQueryRegistryTests.swift`, `MetadataModelTests.swift`, `PromoteModelTests.swift`, `SourcesModelTests.swift`. Skill: `add-workspace-place`.
Do: D-8, D-9. In `CatalogQueryRegistryTests` (lines at the base):

| Test | Change |
| --- | --- |
| `boardVocabularyStalesCitationLists` | Name kept; the loop holds `.changedCitationFormats(typeId: "t1")` and the `.wroteTypeSuggestions` line; the unused `source` goes; line 281 becomes `#expect(CatalogMutationKind.boardVocabulary == [.wroteTypeSuggestions, .changedCitationFormats])`; the doc says "the two board edits no effect reports" |
| `invalidationsComeFromRegistrySpecs` | The `.changedSourceType` expect (1315) goes; 1325 becomes `#expect(registry.invalidations(by: .updatedMetadataField(relabelled), project: project).isEmpty)` with its comment saying the relabel's pages come from its effects; 1334–1335 (`updated`) go; `.changedSourceType(source)` leaves `everyMutation` (1386); the closing `.changedSourceType` expect (1400–1403) goes |
| `derivedMetadataEditsStillInvalidateEveryCachedPage` (1476) | Becomes T-7 |
| `fieldRelabelInvalidatesEveryCachedSuggestionList` (1588) | Untouched: it follows `source_vocabulary` |
| `sourceTypeUsageRestatesTheTypesList` (1672) | Line 1691 `.changedSourceType(…)` becomes `.updatedSource(…)` |
| `changedSourceTypePatchesRowThenRefetchesPage` (2021) | Becomes T-8; its doc says the page reloads by its `source_boards` read |
| `noMutationReachesAConclusionKey` (2277) | `.changedSourceType(source)` leaves the list; `.updatedMetadataField` stays |
| T-9 | New |
 `MetadataModelTests.renamingAFieldReloadsItsDependents` (its doc says the page goes stale through the relabel's `source_boards`) scripts `nextWriteEffects` with `lists [source_vocabulary]` and `reads source_boards ["s1"]`, and also caches an `s2` page that stays settled (T-10). `PromoteModelTests` line 299 and `SourcesModelTests`' `.changedSourceType(stranger)` line: the first becomes `.updatedSource(renamed)`, the second goes.
Check: `scripts/test.sh swift -only-testing:ProvenenciaTests/CatalogQueryRegistryTests -only-testing:ProvenenciaTests/MetadataModelTests -only-testing:ProvenenciaTests/PromoteModelTests -only-testing:ProvenenciaTests/SourcesModelTests -only-testing:ProvenenciaTests/SourcePageModelTests` passes; `rg "changedSourceType|typeChanged:" macos/App` finds nothing.

**STEP-5 — Docs, version**
Files: `docs/catalog-caches.md` (Per-view row), `docs/macos-client-patterns.md` (the paragraph before "Reach for a bust only", the `workspace.metadata` bullet after it, and every sentence of item 3 at line 90 that names `inherited_values`, `.changedSourceType` or a relabel marking Source pages stale), `.agents/skills/add-workspace-place/SKILL.md` (the Source page bullets), `.agents/skills/add-audit-scope/SKILL.md` (the `inherited_values` sentence), `VERSION`, `core/version.go`, `MARKETING_VERSION`, `completed.md`, `deployment-plan.md`, this plan.
Do: each names `source_boards` where it named `inherited_values`; `macos-client-patterns.md` says a field rewrite and a type change report `source_boards` for the Sources whose boards show them and `citation_boards` for their graphs, so only those pages reload, and the join stays in Go; `catalog-caches.md` says the same in the Per-view row's "Updated by". Patch bump. The DoD's docs lines.
Check: `scripts/lint.sh` prints `lint: PASS`.

Commits: one per behavior, a full imperative sentence ("Report the Source pages a field relabel restates.").

## 8. Tests

| ID | Layer | File · test | Case: input → expected | Covers |
| --- | --- | --- | --- | --- |
| T-1 | Go | `core/database/effects/reads_test.go` `TestReadsDeclare` | `ReadSourceBoards`: `source_metadata`, `source_metadata_fields`, `sources`; `ReadCitationBoards` gains `source_metadata_fields`, `sources` | D-1, D-2, D-6 |
| T-2 | Go | `reads_resolve_test.go` `TestFieldRewriteNamesTheBoardsThatShowIt` *(new)*, on `readsFixture`'s tx and user: the field from `metadatafields.Create`; types T1–T3 through `sourcetypes.UpsertTx` (T2 with `&sourcetypes.Formats{Full: "{" + citationformat.FieldRef{ID: id}.Token() + "}"}`); T1's suggestion through `sourcevocab.AppendSuggestion`; `s1`–`s7` through `sources.Create` (each gets its Default graph); `s4`'s Artifact through `artifacts.Create`; `s6`'s Citation through `artifacts.Create` then `citations.CreateWithObservations` on its Default graph, as `TestMetadataValuesNameCitationGraphs`; values through `sourcemetadata.Set` on the owner of each level; each graph id read as `readsFixture` reads Default's | AC-1.1 (`label` update change through `metadatafields.Update`), AC-1.2, AC-1.3 (`metadatafields.Create`, `Delete`) | AC-1.1, AC-1.2, AC-1.3, D-3, D-4, D-5 |
| T-3 | Go | `reads_resolve_test.go` `TestTypeChangeNamesItsBoards` *(new)* | `source_type_id` update on a Source with two graphs → `source_boards [s]`, `citation_boards` both graphs; `title` update, a create change, a delete change → neither | AC-2.1, AC-2.2, D-6 |
| T-4 | Go | `api/ffi/handlers/source_write_effects_test.go` `TestUpdateAndCoverReturnEffects` new subtest "a type change reports the Source's boards"; the second type from `CreateSourceType` | `readHas(eff, "source_boards", sourceID)`; the rename subtest: no `source_boards` | AC-2.1, AC-2.2 |
| T-5 | Go | `api/ffi/handlers/metadata_test.go` `TestSetMetadataReportsSourceBoards` (renamed) | As today, with `source_boards` | AC-3.1 |
| T-6 | Go | `metadata_test.go` `TestFieldRelabelReportsTheBoardsThatShowIt` *(new)*, fixture `newMetadataOwners` | `UpdateMetadataField` on `m.suggested`, new label → `readHas(eff, "source_boards", m.sourceID)` | AC-1.1 |
| T-7 | Swift | `CatalogQueryRegistryTests` `aRelabelReloadsOnlyThePagesItNames` (was `derivedMetadataEditsStillInvalidateEveryCachedPage`) | Two cached pages; `CatalogWriteEffects(lists: [.sourceVocabulary], reads: [source_boards ["s1"]])` with `.updatedMetadataField` (`reads: [CatalogWriteEffectsRead(read: .sourceBoards, ids: ["s1"])]`), both pages hidden → `s1` `isStale`, then `session.query(firstKey)` reloads it with the new label; `s2` not stale, its label unchanged | AC-1.4, D-8 |
| T-8 | Swift | `CatalogQueryRegistryTests` `aTypeChangePatchesTheRowThenReloadsItsPage` (was `changedSourceTypePatchesRowThenRefetchesPage`) | `.updatedSource(moved)` with `CatalogWriteEffects(reads: [CatalogWriteEffectsRead(read: .sourceBoards, ids: ["s1"])])`, page hidden → list row `t2` at once; the page `isStale`, then `session.query` reloads it with one row | AC-2.3 |
| T-9 | Swift | `CatalogQueryRegistryTests` `citationBoardsReloadOnlyTheNamedGraphs` *(new)* | Cached lists of `g1` and `g2`; both hidden; effects `citation_boards ["g2"]` with `.updatedMetadataField` → `g1`'s not stale, `g2`'s `isStale` | AC-1.5, D-9 |
| T-10 | Swift | `MetadataModelTests` `renamingAFieldReloadsItsDependents` | Per STEP-4 → `s1`'s page stale, `s2`'s not | AC-1.4 |

Must stay green: everything `scripts/gate.sh` runs. Most likely to break: `CatalogQueryRegistryTests`, `TestSwiftVocabularyMatchesGo`, `TestReadsDeclare`, `TestVocabularyWritesReturnEffects` (a relabel there holds no value: no reads).

## 9. Definition of done

```
- [ ] Every AC in §2 is true: test name or manual check line for each
- [ ] Every T-# in §8 exists and passes
- [ ] scripts/lint.sh prints lint: PASS before the implementer reports; the orchestrator's gate.sh --no-perf run, beside review, prints gate: PASS (no perf) (gofmt, go vet, go test, go-verify, Xcode tests with no Swift warning, catalog and plan-doc checks); the orchestrator's one full run on the head merged with main prints gate: PASS (go-perf runs when the branch changes `api/`, `core/` (`core/version.go` aside), `go.mod`, `go.sum`, or the scripts the perf run goes through (`scripts/perf.sh`, `scripts/perf-report.py`, `scripts/test.sh`, `scripts/lib/checks.sh`))
- [ ] No Out line was implemented; no code outside §4 / §6 was refactored
- [ ] New user-facing copy is in L10n + Localizable.xcstrings; no stale strings left (none expected)
- [ ] Sweep: `inherited_values`, `inheritedValues`, `ReadInheritedValues`, `changedSourceType`, `typeChanged:`, `boardVocabulary` (its old members) `rg`'d across `.agents/`, `.cursor/rules/`, `docs/*.md`, `core/database/effects/README.md` and `L10n.swift` with no stale hit; `scripts/check-guidance-names.py` passes (lint.sh runs it)
- [ ] Every row of **Rules this plan bends** has the user's answer, and its rule is updated (none)
- [ ] UI matches the brief inventory; no new kit primitive (no chrome change)
- [ ] Version bump: patch (VERSION, core/version.go, MARKETING_VERSION together)
- [ ] This plan: Status → Landed in #N (date); a Landed note lists every difference from the plan
- [ ] deployment-plan.md: map row status; completed.md: one short paragraph of what shipped
- [ ] Brief moved to spike-N/design/archive/ (none: not gated)
- [ ] Domain doc updated: catalog-caches.md, macos-client-patterns.md, add-workspace-place, add-audit-scope, core/database/effects/README.md
- [ ] PR description: what shipped, AC evidence, the STEP-2 figures, deviations, manual check
```

## 10. Manual check

On a project with two Source types: "Book" suggests the field Author; "Letter" does not, and no Letter holds an Author value.

1. Open a Book Source and a Letter Source, then go to Metadata fields and relabel Author to "Author name". Back to the Book Source: its board reads "Author name". The Letter Source shows what it showed.
2. On the Book Source, open a graph's Citation in the composer: its board reads "Author name".
3. On the Letter Source, change its type to Book: the page shows Book's suggested rows at once after the save, and the Sources list shows the new type. On Source types, Book's count includes it.
4. Edit Author's unknown text; on a graph with a Citation whose Author is marked unknown, the card shows the new text, as today.

## 11. Risks and stop conditions

| Risk | Mitigation |
| --- | --- |
| A board-holding cache the plan does not name loses its stale mark when `boardVocabulary` shrinks | §4 lists both keys that use it; `rg "invalidateOn"` at your base finds no third |
| The SQL token drifts from `FieldRef.Token` | T-2 writes the format with `Token()` |

**Stop and report if:**

- A cache key other than `.sourceWorkspace` and `.citationsByArtifact` uses `CatalogMutationKind.boardVocabulary` at your base.
- `UpdateSource` with a new type does not produce a `sources` update change naming `source_type_id` (T-4 fails before D-6's path is the cause).
- The STEP-2 measurement shows `Resolve` over 250 ms or the effects over 1 MB at 3,000 Sources: D-7 rests on it.
- `fieldBoardSourcesSQL` cannot reach `sources` for a level because its `SourcePath` has a hop that is not a plain column (a `catalogmodel` error at init).
- A test that relied on `.updatedMetadataField` or `.changedSourceType` marking a page stale fails in a suite STEP-4 does not name: say which assertion.

## 12. Open questions

None.

## 13. PR

**Title:** S20-27 — A relabel or a type change reports the Source pages it restates
**Body:** objective in one sentence; what shipped against each US; AC evidence; the STEP-2 figures; deviations from the plan; manual check; `Plan: docs/deployment-plan/spike-20/prs/S20-27-relabel-retype-reports-source-pages.md`.
