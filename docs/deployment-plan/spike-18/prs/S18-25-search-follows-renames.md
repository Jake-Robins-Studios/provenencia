# S18-25 — Search follows a renamed field or event type

**Status:** Draft
**Spike / slice:** Spike 18 · Batch 7 — Effects registry rows
**Map row:** [`../deployment-plan.md`](../deployment-plan.md#pr-map)
**Brief:** — (no chrome change: the omnibar draws the same hits; only which words find them changes)
**Board:** —
**Depends on:** S17-01 (landed [#1073](https://github.com/Jake-Robins-Studios/provenencia/pull/1073))
**Blocks:** —
**Branch:** `s18-25-search-follows-renames`
**Version bump:** patch — a bugfix in the engine with no new RPC or schema ([`docs/versioning.md`](../../../versioning.md) PATCH)
**Skills to load:** [`add-searchable-kind`](../../../../.agents/skills/add-searchable-kind/SKILL.md)
**Rules that bind:** `.cursor/rules/go-tests.mdc`
**Context:** [audit M10](../app-audit.md#m10--renaming-a-metadata-field-or-an-event-type-leaves-search-stale); working rule (Batch 7) "A read, a search document and a handle path follow every write that changes what they show"; [`core/database/effects/README.md`](../../../../core/database/effects/README.md); [search index follow-ups](../../../ideas/search-index-followups.md)
**Planned:** 2026-12-04 against `main` @ `73ddd14`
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

After a researcher renames a metadata field or one of their own event or organization types, the omnibar finds the records by the new word and no longer by the old one. Today the Source documents keep the field's old label and the handle documents keep the term's old label until the index is rebuilt (audit M10, also the parked term-rename note). A registry test lists every vocabulary column a search document copies, so the next copied column cannot ship without a path.

**Why now.** Batch 7 of Spike 18 adds the missing effects rows; bar 15's second sentence.

**What stays.** The document shapes (`ProjectionVersion` stays 16), the omnibar, the graph cache and every app read. A term rename already refreshes the cache and the app (`graphcache.Graph.OnCommit` drops labels on `property_vocabulary`; Swift's `followsPropertyLabels`); only search lags.

## 2. User stories

**US-1.** As a researcher, when I rename the metadata field "Parish" to "Township", searching "Township Kilmore" finds the Sources that hold "Kilmore" for it.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-1.1 | A Source holds `Kilmore` for the user field "Parish"; the field is renamed "Township" | The Source document's body has `metadata:\tTownship: Kilmore` and no `Parish`, and equals the document `RebuildAll` writes |
| AC-1.2 | The field's description or unknown text changes | No Source document is reprojected |

**US-2.** As a researcher, when I rename my event type "wedding" to "handfasting", searching "handfasting" finds the Events of that type, and an organization type rename does the same for Organizations.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-2.1 | A promoted Event with no participants has the user event type "wedding"; the term is renamed "handfasting" | Its document title is "Unspecified handfasting", and the document equals the one `RebuildAll` writes |
| AC-2.2 | A promoted Organization has the user organization type "lodge"; the term is renamed "guild" | Its document's secondary has `~\tguild` and no `lodge`, and equals the one `RebuildAll` writes |
| AC-2.3 | The term's description changes | No handle document is reprojected |

**US-3.** As a contributor, when a search projector copies a column of a vocabulary table, a test fails until that column has a search path.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-3.1 | Each row of the copied-columns list is updated through its domain `Update` | `effects.Resolve` names the row's document kind with the holder's id |
| AC-3.2 | A registry entry declares a search document whose path ends at another table than the kind documents | `Effect.validate` returns an error |

## 3. Scope

| In | Covered by |
| --- | --- |
| A `DocSource` path on `source_metadata_fields.label` to the Sources holding a value of the field | STEP-2, AC-1.1, AC-1.2 |
| A handle search document kind and a path on `property_terms.label` to the handles that observe the term | STEP-1, STEP-2, AC-2.1–AC-2.3 |
| A search document path must end at the table its kind documents | STEP-1, AC-3.2 |
| The copied-columns registry test | STEP-3, AC-3.1 |
| `Reproject` stops reprojecting a Source type's Sources a second time | STEP-1 |
| The audit's two rename tests against `RebuildAll` | STEP-4, AC-1.1, AC-2.1, AC-2.2 |
| `add-searchable-kind` and the effects README teach the rule | STEP-5 |

| Out | Home |
| --- | --- |
| Drift detection in `NeedsRebuild` | not planned (map: dropped) |
| Search kinds owning their columns, which would replace the hand list | [search index follow-ups](../../../ideas/search-index-followups.md) |
| Healing documents left stale by renames made before this PR (a `ProjectionVersion` bump) | not planned: the document shape is unchanged; the next write that reprojects a document heals it |
| Narrowing the term path to the Properties a document shows | not planned: see D-4 |

## 4. Current state

| Area | Where | Today |
| --- | --- | --- |
| Field entry | `core/database/effects/registry.go` `registry["source_metadata_fields"]` | `Search` is `DocMetadataField` on `self()` only: a label change reprojects the field's own document, no Source document |
| Term entry | `registry.go` `registry["property_terms"]` | No `Search`; `Handles` fires only on `neutral` (`sqlHandlesForTerm`) |
| Doc kinds | `registry.go` `DocSource`, `DocSourceType`, `DocMetadataField`, `DocEvidenceGraph`; `SearchDoc`; `Effect.validateSearch` | No kind for a handle document; `validateSearch` checks a path's edges, not where it ends |
| Reproject | `core/database/searchindex/searchindex.go` `Reproject` | Calls one `Reproject*` per id; the `DocSourceType` case also calls `ReprojectSourcesForType`, so a type label change reprojects each Source twice (the `source_types` entry already names them under `DocSource`) |
| Source document | `searchindex.go` `ReprojectSource` | Copies `source_metadata_fields.label` (falling back to `key`) into `metadata:` lines, and `source_types.label`, `icon_key` |
| Handle document | `core/database/searchindex/handles.go` `ReprojectHandles`, `eventMatchTitle`, `termWords` | Copies a type term's `label` (falling back to `key`) into an Event's title and alias line and an Organization's alias line; one graph serves the whole call |
| Write path | `core/writes/run.go` `RunChanges` | Calls `searchindex.Reproject(tx, set.Search)` in the write's transaction, after `RecomputeReported` |
| Immutable keys | `core/database/metadatafields/metadatafields.go` `Update`; `core/database/propertyterms/propertyterms.go` `Update` | Key, origin and data type are immutable; `propertyterms.Update` refuses non-user terms (`ErrLocked`) |
| Tests | `core/database/effects/source_type_search_test.go` `TestSourceTypeSearchGates`; `registry_completeness_test.go` `TestListsValidate`; `api/ffi/handlers/vocabulary_write_effects_test.go` | Cover the type's gates and list validation; nothing covers a field or term rename's search |

**Precedent.** The `source_types` entry's `DocSource` path, `union(onField("label", inbound("sources", "source_type_id")), …)`, and `TestSourceTypeSearchGates`: copy the gated inbound path and the resolve-in-a-transaction test shape. `Read.KeyTable` and its check in `Effect.validate` are the precedent for the end-table check.

## 5. Decisions

| ID | Decision | Why | Rejected |
| --- | --- | --- | --- |
| D-1 | The field path is `{Kind: DocSource, Path: onField("label", chain(inbound("source_metadata", "field_id"), field("source_id")))}` on `source_metadata_fields`. No path on `key` | `key` is immutable; Source documents read only Source-level values | A `ReprojectSourcesForField` helper in `Reproject` — a second mechanism beside the registry |
| D-2 | A handle's document is its own search document kind, `DocHandle` (Codebase fit); `Reproject` hands all its ids to one `ReprojectHandles` call | A label change moves no reconciled value: reprojection alone is the work, and one call composes on one graph | A `Handles` path on `label` — recomputes every handle, drops their graph nodes and reloads their pages for a word |
| D-3 | The term path is `{Kind: DocHandle, Path: onField("label", sqlPath("canonical_entities", sqlHandlesForTerm))}` | Reuses the `neutral` path's query; `observations.value_term_id` is indexed | A query on `auto_reconciler_values` — a skip-bucket cache table, and unindexed on `value_term_id` |
| D-4 | The path takes every handle that observes the term, whatever its Property | Over-reach costs only time; a list of shown Properties would be a second copy of the projector | Filtering to `event_type` and `organization_type` |
| D-5 | `validateSearch` checks that each path ends at `docTable(kind)`, and rejects an unknown kind | A wrong end table reprojects the wrong ids silently; as `Read.KeyTable` guards reads | — |
| D-6 | `Reproject`'s `DocSourceType` case stops calling `ReprojectSourcesForType`, and the function goes | The registry's `DocSource` path already names the Sources (Deletes) | Keeping it — every type rename reprojects each Source twice |
| D-7 | The registry test is behavioral: it writes each listed column through its domain `Update` in one transaction and resolves | A path is a closure; only a run shows it fires on the column | A structural walk of `Path` — paths expose no fields |
| D-8 | The reprojection runs in the rename's transaction, synchronously, at the measured cost (Scale) | As a Source type rename does; renames are rare | Deferring it after commit — a later write could fail with the documents stale |

**Rules this plan bends.** None.

## 6. Design

### Codebase fit

| New *(this PR adds)* | Kind | Closest existing | Why not reuse or extend it |
| --- | --- | --- | --- |
| `effects.DocHandle = "canonical_entity"` *(new)* | const | `DocSource` and siblings | Extends the set; the value is the handle table's `Entity` |
| `docTable(kind string) string` *(new)* in `registry.go` | func | `Read.KeyTable` | Same shape for search kinds |
| `DocHandle` case in `searchindex.Reproject` | case | `ReprojectHandles` | Reused as is |
| `core/database/effects/vocabulary_search_test.go` `TestCopiedVocabularyColumnsHavePaths` *(new)* | test | `source_type_search_test.go` `TestSourceTypeSearchGates` | That test pins one table's gates; this one is the list of every copied column |
| `TestSearchValidate` *(new)* in `registry_completeness_test.go` | test | `TestListsValidate` | Same file and shape |
| `core/database/searchindex/rename_test.go` *(new)* | test file | `inputs_test.go` `newFiledWorld` | Rename end to end against `RebuildAll`; uses `evidencelayertest` as `newFiledWorld` does |

**Builds on.** The effects registry's `Search` paths, `onField`, `sqlPath` and `sqlHandlesForTerm`; `searchindex.ReprojectHandles`; the `evidencelayertest` fixture.
**Deletes.** `searchindex.ReprojectSourcesForType` (its one caller is `Reproject`) and the `DocSourceType` case's call to it.
**Next adds.** A new projector that copies a vocabulary column adds a row to `TestCopiedVocabularyColumnsHavePaths` and a gated path; when search kinds own their columns ([idea](../../../ideas/search-index-followups.md)), that list is derived instead.

### Reach

None — no new path into existing code; `ReprojectHandles` already takes any handle id, merged or gone included.

### Scale

At the map's Scale (3,000 Sources, 16,000 persons), measured on the planning base inside one transaction, as a write runs it:

| Write | Reprojects | Measured |
| --- | --- | --- |
| Rename a field every Source holds | 3,000 Source documents | 1.0 s (each Source with three values) |
| Rename a user event type on 1,000 Events | 1,000 handle documents | 0.24 s (large fixture, 16,000 persons) |
| Rename a user event type on every Event | 10,067 handle documents | 2.7 s (same fixture) |
| Rename a Source type | its Sources once, not twice | half of today's cost (D-6) |

A seeded term cannot be renamed (`propertyterms.Update` `ErrLocked`), so the 10,067 row is a researcher's own type used on every Event. The path's own query is one indexed lookup per rename. No cache or app read changes.

### Edges

- **Assumptions.** `Reproject` assumes each id is one document of its kind; `DocHandle` ids are handles of any kind, which `ReprojectHandles` sorts by kind itself. `Resolve` dedupes ids per kind (`appendIDs`).
- **Neighbors.** A field's `description`, `unknown_text` and a term's `description` reproject nothing new (AC-1.2, AC-2.3). A field label change still reprojects the field's own document. A term's `neutral` change still recomputes its handles. Artifact, graph and Citation values of the field are in no search document, so `inbound("source_metadata", …)` is the whole set.
- **Removed inputs.** A merged or gone handle that a claim still names: `ReprojectHandles` deletes its document. A field or term delete resolves no holder: the path reads live rows, and a value deleted in the same batch names its Source through its own entry.
- **Real data.** None — no seeded table drives the rule; seeded terms are locked.
- **Untrusted size.** None — the ids come from the catalog's own rows; `ReprojectHandles` batches them through `sqlbatch.Each`.

### Schema

None — no catalog change.

### Go core

| Package | Change |
| --- | --- |
| `core/database/effects` | `DocHandle` and `docTable` *(new)*: `DocSource` → `sources`, `DocSourceType` → `source_types`, `DocMetadataField` → `source_metadata_fields`, `DocEvidenceGraph` → `evidence_graphs`, `DocHandle` → `canonical_entities`, else `""`. `validateSearch`: an unknown kind, or a path whose `check` end differs from `docTable(kind)`, is an error. The `source_metadata_fields` and `property_terms` entries gain the D-1 and D-3 paths |
| `core/database/searchindex` | `Reproject`: `case effects.DocHandle: err = ReprojectHandles(q, doc.IDs)` once per `SearchIDs`, outside the per-id loop; the `DocSourceType` case calls only `ReprojectSourceType`; `ReprojectSourcesForType` deleted |

### FFI

None — `WriteEffects` does not carry search documents.

### macOS

None — no Swift change.

### Strings

None — no copy.

## 7. Steps

**STEP-1 — A handle document kind and the end-table check**
Files: `core/database/effects/registry.go`, `core/database/effects/registry_completeness_test.go`, `core/database/searchindex/searchindex.go`.
Do: add `DocHandle` and `docTable`; extend `validateSearch` (D-5); add the `DocHandle` case to `Reproject` (D-2); drop `ReprojectSourcesForType` (D-6). Add T-1.
Check: `CGO_ENABLED=1 go test -tags fts5 ./core/database/effects/ ./core/database/searchindex/` passes (package init validates every existing entry); `rg ReprojectSourcesForType` finds nothing.

**STEP-2 — The two paths**
Files: `core/database/effects/registry.go`.
Do: add the D-1 path to `source_metadata_fields` and the D-3 path to `property_terms`, each with a one-line comment saying which document copies the label.
Check: `CGO_ENABLED=1 go test -tags fts5 ./core/database/effects/ ./api/ffi/handlers/` passes.

**STEP-3 — The copied-columns test**
Files: `core/database/effects/vocabulary_search_test.go` *(new)*.
Do: write T-2 (§8). Its doc comment says: a projector that copies a column of a vocabulary table adds a row here; key columns are immutable (`metadatafields.Update`, `propertyterms.Update`) and are not listed.
Check: T-2 passes; with the STEP-2 field path commented out, its field row fails (then restore).

**STEP-4 — Renames match a rebuild**
Files: `core/database/searchindex/rename_test.go` *(new)*.
Do: write T-3 and T-4 (§8).
Check: `CGO_ENABLED=1 go test -tags fts5 ./core/database/searchindex/ -run 'Rename'` passes.

**STEP-5 — Docs**
Files: `.agents/skills/add-searchable-kind/SKILL.md`, `core/database/effects/README.md`, `docs/deployment-plan/spike-18/completed.md`, `docs/deployment-plan/spike-18/deployment-plan.md` (map row), this plan (status).
Do: in `add-searchable-kind`, add a checklist line and a sentence to step 2: a column the document copies from another table (a vocabulary label, a parent's title) gets an `onField` `Search` path on that table's entry, and a vocabulary column a row in `TestCopiedVocabularyColumnsHavePaths`; a path ends at the kind's table (`docTable`). In `core/database/effects/README.md`, name the search document kinds, `DocHandle` reprojecting handle documents without a recompute, and the end-table check. Then the DoD lines.
Check: `python3 scripts/check-guidance-names.py` passes; links resolve.

Commits: one per behavior. The subject is one full imperative sentence that says what changed for the researcher, ending in a period ("Search finds a Source by its renamed field."). No WIP commits.

## 8. Tests

| ID | Layer | File · test | Case: input → expected | Covers |
| --- | --- | --- | --- | --- |
| T-1 | Go | `core/database/effects/registry_completeness_test.go` `TestSearchValidate` *(new)* | `Effect{Search: {DocSource, self()}}.validate("artifacts")` → error; kind `"nope"` → error; `{DocSource, field("source_id")}` on `artifacts` → nil | AC-3.2, D-5 |
| T-2 | Go | `core/database/effects/vocabulary_search_test.go` `TestCopiedVocabularyColumnsHavePaths` *(new)* | Fixture (`evidencelayertest.New`): a user Source type and user field, a Source of that type holding a value of the field (`sourcemetadata.Set`), and an Event cited with a user `event_type` term and promoted (`promotetest.Save`). A user term is made with `propertyterms.Create` through `r.Run` and cited with `observations.Input{ValueTermID: …}`, since `Records.Term` finds only seeded terms. Table rows {table, column, write, kind, holder}: `source_types.label` and `source_types.icon_key` via `sourcetypes.Update` → `DocSource` has the Source; `source_metadata_fields.label` via `metadatafields.Update` → `DocSource` has the Source; `property_terms.label` via `propertyterms.Update` → `DocHandle` has the Event. Gate rows: the field's description and unknown text → no `DocSource`; the term's description → no `DocHandle` | AC-3.1, AC-1.2, AC-2.3, D-1, D-3, D-7 |
| T-3 | Go | `core/database/searchindex/rename_test.go` `TestFieldRenameMatchesRebuild` *(new)* | Source holds `Kilmore` for user field "Parish"; `writes.Run` with `metadatafields.Update` to "Township" → its document body has `metadata:\tTownship: Kilmore`; every `catalog_search_docs` row equals the row after `searchindex.RebuildAll` in a transaction | AC-1.1 |
| T-4 | Go | `rename_test.go` `TestTermRenameMatchesRebuild` *(new)* | Table: an Event with user `event_type` "wedding" renamed "handfasting" → title "Unspecified handfasting"; an Organization (`r.Bare(src, "organization")` cited with `organization_name` "Kilmore Lodge" and the user `organization_type` "lodge", promoted) renamed "guild" → secondary has `~\tguild`, not `lodge`. User terms as in T-2. Each renamed through `writes.Run` with `propertyterms.Update`; every `catalog_search_docs` row equals the row after `RebuildAll` | AC-2.1, AC-2.2, D-2 |

Must stay green: everything `scripts/check-pr.sh` runs. Most likely to break: `api/ffi/handlers/vocabulary_write_effects_test.go`, `core/database/effects/lists_test.go`, `TestSourceTypeSearchGates`.

## 9. Definition of done

```
- [ ] Every AC in §2 is true: test name for each
- [ ] Every T-# in §8 exists and passes
- [ ] scripts/check-pr.sh prints check-pr: PASS (gofmt, go vet, go test, Xcode tests with no Swift warning, catalog and plan-doc checks)
- [ ] No Out line was implemented; no code outside §4 / §6 was refactored
- [ ] Sweep: `ReprojectSourcesForType` `rg`'d across `.agents/`, `.cursor/rules/`, `docs/*.md` and `core/` with no hit left; `scripts/check-guidance-names.py` passes (check-pr runs it)
- [ ] Version bump: patch (VERSION, core/version.go, MARKETING_VERSION together)
- [ ] add-searchable-kind and core/database/effects/README.md updated (STEP-5)
- [ ] This plan: Status → Landed in #N (date); a Landed note lists every difference from the plan
- [ ] deployment-plan.md: map row status; completed.md: one short paragraph of what shipped
- [ ] PR description: what shipped, AC evidence, deviations, the manual check, and one timing of a field rename over 3,000 Sources from a throwaway script (not committed)
```

## 10. Manual check

1. Open the dogfood project. On the Metadata fields page, add a user field "Parish"; on a Source page, give it the value "Kilmore". Rename the field "Township". In the omnibar, "Township Kilmore" finds the Source with the match line "Township: Kilmore"; "Parish Kilmore" does not.
2. On the Properties page, add a user event type "wedding" to Event type. On an Evidence graph, file an Event of that type with no participants and promote it. Rename the term "handfasting". In the omnibar, "handfasting" finds "Unspecified handfasting"; "wedding" does not.

## 11. Risks and stop conditions

| Risk | Mitigation |
| --- | --- |
| An existing entry's search path ends at another table, so D-5 panics at init | STEP-1's check runs the packages first; every current entry was read at planning and ends at its kind's table |
| A term rename on many Events slows the save | Measured in Scale; the PR body carries the field timing |

**Stop and report if:**

- Package init panics after STEP-1 on an existing entry's search path.
- T-3 or T-4 differ from `RebuildAll` in a column other than the renamed label (a second stale column).
- `propertyterms.Update` or `metadatafields.Update` no longer keep the key immutable.
- `vocabulary_write_effects_test.go` asserts search documents for a term or field write and fails in a way that needs a change outside this plan's files.

## 12. Open questions

None.

## 13. PR

**Title:** S18-25 — Search follows a renamed field or event type
**Body:** objective in one sentence; what shipped against each US; AC evidence; deviations from the plan; manual check; the field-rename timing; `Plan: docs/deployment-plan/spike-18/prs/S18-25-search-follows-renames.md`.
