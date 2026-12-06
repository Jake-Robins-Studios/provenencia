# S18-37 — A board and its citation fill built-ins from one place

**Status:** Landed in [#1179](https://github.com/Jake-Robins-Studios/provenencia/pull/1179) (2026-12-06)
**Landed:** The version bump is 0.74.1 → 0.74.2 (the base had moved on). The two `TestRender` fixtures that crafted a graph and Artifact on different Sources were rewritten to D-3 (the Source comes through the Artifact; a missing graph row still renders), by the user's decision.
**Spike / slice:** Spike 18 · Batch 11 — Boards and the test fake
**Map row:** [`../deployment-plan.md`](../deployment-plan.md#pr-map)
**Brief:** — (no chrome change: the boards draw the same rows; only what a Citation board's flag says changes)
**Board:** —
**Depends on:** —
**Blocks:** —
**Branch:** `s18-37-one-place-fills-builtins`
**Version bump:** patch, 0.74.1 → 0.74.2 (STEP-5) — a Citation's board stops flagging a field its citation already prints ([`docs/versioning.md`](../../../versioning.md))
**Skills to load:** [`add-catalog-query`](../../../../.agents/skills/add-catalog-query/SKILL.md), [`add-catalog-model`](../../../../.agents/skills/add-catalog-model/SKILL.md)
**Rules that bind:** `.cursor/rules/go-tests.mdc`
**Context:** [audit M7](../app-audit.md#m7--a-citations-board-and-its-rendered-citation-disagree), audit L13; [`citation-formats.md` Rendering](../../../citation-formats.md#rendering); working rules: "(Batch 11) One place fills a citation's built-ins", "The Citation composer gets no new work"; bar 19
**Planned:** 2026-12-06 against `main` @ `340ef4b`
**Review:** [`S18-37-one-place-fills-builtins.review.md`](S18-37-one-place-fills-builtins.review.md) — Fits / Ready with changes, 2 rounds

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

A Citation's metadata board and its rendered citation answer every built-in placeholder from the same values. Today the renderer fills seven built-ins and the board only `source.date`, so with a full format such as `{meta.leaf|citation.label}.` the citation prints the label while the Citation's board flags Leaf as needed and not met. This PR moves reading and filling the built-ins into `sourcemetadata`, which both the boards and `citationrender` call, reads each level's columns from its own table, and has the renderer read a Citation's owners through the `catalogmodel`-driven type read instead of a literal list of levels.

**Why now.** Audit M7 and L13 (2026-12-01); working rule "(Batch 11) One place fills a citation's built-ins".

**What stays.** Every rendered citation's text. Every board's rows, order and needs. The Source, Artifact and graph boards' flags. A new Citation's board in the composer (no label or locator yet: user, 2026-12-06). The FFI and every Swift file.

## 2. User stories

**US-1.** As a researcher, when my type's full format falls back from a field to the Citation's label or image, the Citation's board flags the field only when the citation itself would print nothing there.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-1.1 | Full format `{meta.leaf|citation.label}.`; a Citation labelled "Entry 12"; Leaf unset | The Citation's saved board: Leaf need `needed`, `MetElsewhere` true, alternative `citation.label`. The render prints "Entry 12." |
| AC-1.2 | Same format; the Citation's label is empty | Leaf `needed`, `MetElsewhere` false. The render prints nothing for the placeholder |
| AC-1.3 | Full format `{meta.leaf|citation.image}.`; the locator is `citationstest.PageLocator` (file page 1) / a `page_label`-only locator | `MetElsewhere` true / false |
| AC-1.4 | The metadata sheet's draft board (`ListDraftWorkspace` with `Owner`) for the AC-1.1 Citation | Same annotation as the saved board |
| AC-1.5 | AC-1.1's format; the Artifact's board, and a new Citation's draft board (`Parents`) | Leaf `MetElsewhere` false on both, as today |

**US-2.** As the engine, a render and a board read the same owners, built-ins and values, so a new built-in or metadata level cannot reach one and not the other.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-2.1 | Each built-in in `citationformat.Builtins()` that is not `AlwaysSet` (`source.date`, `citation.image`, `citation.label`), in a format `{meta.leaf|<built-in>}.` on a Citation with Leaf unset, set and unset | The render prints a value exactly when the Citation's board says Leaf is met elsewhere; set → both true |
| AC-2.2 | A stored Citation with a dated Source, a labelled Artifact, a named graph, a label and `PageLocator` | `ValuesOf` on its `Path` answers every target in `citationformat.Builtins()` |
| AC-2.3 | `ReadPathsTx` on a Citation | Owners are the Citation, its graph, its Artifact, its Source, in that order, from the type read `catalogmodel.MetadataTables` builds; no caller names a level list |
| AC-2.4 | `TestRenderScale` | Every rendered text unchanged; SELECT counts as T-5 states |

## 3. Scope

| In | Covered by |
| --- | --- |
| One path type and one read of each owner's path and built-ins (`Path`, `ReadPathsTx`, `readBuiltinsTx`) | STEP-2, AC-2.2, AC-2.3 |
| `ValuesOf` takes a `Path`; `CitationValues.builtins` unexported | STEP-3, STEP-4 |
| Boards (saved and draft) fill every built-in | STEP-3, AC-1.1–1.5 |
| The renderer reads owners and built-ins through `ReadPathsTx` | STEP-4, AC-2.1, AC-2.4 |
| `citations.GetManyTx`, `artifacts.GetManyTx`, `evidencegraphs.GetManyTx`; `ListCitedTx` and `Cited` go | STEP-1, STEP-4 |
| `add-catalog-model` step 7 and `citation-formats.md` Rendering | STEP-6 |

| Out | Home |
| --- | --- |
| A new Citation's board knowing the composer's typed label and locator | not planned (user, 2026-12-06: composer gets no new work; the redesign owns it) |
| The board's UI | [`docs/ideas/metadata-board-redesign.md`](../../../ideas/metadata-board-redesign.md) |
| The reorder of dismissed rows | not planned (dropped, 2026-12-01) |
| Flags for `{meta.x|citation.label}` on an Artifact or graph board | not planned: those boards hold no Citation, as today |

## 4. Current state

| Area | Where | Today |
| --- | --- | --- |
| Board values | `core/database/sourcemetadata/sourcemetadata.go` `buildBoards` | Calls `ValuesOf`, then sets only `Builtins[citationformat.SourceDate]` (from `b.date` or `sources.GetManyTx`): the M7 gap |
| Resolver | `core/database/sourcemetadata/annotation.go` `ValuesOf`, `CitationValues.Builtins` (exported field) | `ValuesOf` returns empty `Builtins`; "each caller sets those it can answer" let the two diverge |
| Owner path | `annotation.go` `ownerAbove`, `ancestors`, `typesIn`; `sourcemetadata.go` `readAbove` | Reads type id, Source id and up ids from `catalogmodel` (`store.typeIn`); `readAbove` errors `ErrInvalid` on a missing owner |
| Above | `core/database/sourcemetadata/owner.go` `OwnersAbove` (exported) | Its one outside caller is the renderer's literal (`load.go:46`) |
| Render owners | `core/database/citationrender/load.go` `subject.owners` | Builds `map{LevelGraph: GraphID, LevelArtifact: ArtifactID}` by hand: L13 |
| Render values | `load.go` `fillValues`, `loadCitations`, `loadSource`, `labelTypes` | Reads `citations.ListCitedTx`, `sources.GetManyTx`, `sourcetypes.GetManyTx`, then sets seven built-ins by hand |
| Render callers | `core/database/citationrender/render.go` `render`; `preview.go` `RenderPreview` | Use `subject.cited.ID/GraphID/SourceID`, `typeID()`, `values` |
| Joined read | `core/database/citations/citations.go` `ListCitedTx`, `Cited`, `sqlListCitedIn` | Joins Artifact label, graph name and graph Source onto Citations; `load.go` is its only caller |
| Batch readers | `core/database/artifacts/artifacts.go` `GetMany` (catalog, not tx); `core/database/evidencegraphs/evidencegraphs.go` `sqlListSelect`, `scanGraph` (no batch read) | No in-transaction batch read of Citations, Artifacts or graphs |
| Tests | `sourcemetadata_test.go` `TestSourceBoardBuiltins`, `newLevelOwner`, `TestListWorkspacesCitationsScale`, `TestDraftBoardScenarios`; `annotation_test.go` (`Builtins` literals); `owner_test.go` `TestOwnersAbove`; `citations_test.go` `TestListCitedTx`; `core/database/citationrender/scale_test.go` `TestRenderScale` (10 and 14 SELECTs) | No test uses a `citation.*` built-in in a needed chain |

**Precedent.** `TestSourceBoardBuiltins` holds the board's one built-in today: copy its shape (`testType` with one format, `boardOf`, `entryOf`). `sources.GetManyTx` is the in-transaction batch read to copy.

## 5. Decisions

| ID | Decision | Why | Rejected |
| --- | --- | --- | --- |
| D-1 | `ValuesOf(rows, p Path, fields)` is the only way to build `CitationValues` with built-ins; the field becomes unexported `builtins`, read by `Resolve` and `Without` | One fill, enforced by the compiler | A documented convention on an exported field |
| D-2 | One reader, `readBuiltinsTx`, sets each `ownerAbove`'s built-ins where it reads their column; boards call it, the renderer through `ReadPathsTx` | Reading and filling are one place (working rule, Batch 11) | Renderer keeps its own loads |
| D-3 | A Citation's owners come from the type read (`readAbove` → `ownerAbove.ancestors`) | Follows `catalogmodel.MetadataTables`, so a new level reaches renders (L13) | Deriving the map from Citation fields — still a hand list |
| D-4 | Each level is read from its own table once per call: `citations`, `artifacts`, `evidence_graphs`, `sources` by id, `source_types` by type id, each a `GetManyTx` that runs no query with no ids | One path per value; a new built-in is one column where its level is read (user, 2026-12-06) | Taking the Artifact label and graph name from a Citation join — two paths to one value |
| D-5 | A new owner (no row) sets none of its own built-ins; a new Source sets `source.type` from its type and `source.date` from `ownerAbove.date`, not `source.title` | As the draft board today; `source.title` is `AlwaysSet`, so no flag reads it | Passing the sheet's title — a proto change for no flag |
| D-6 | No proto, handler or Swift change; `DraftBoard` is unchanged | User, 2026-12-06 (composer gets no new work) | `DraftBoard` gains a label and locator |
| D-7 | `ReadPathsTx` returns one `Path` per input owner, in order; an owner with no row is a zero `Path` (nil `Owners`); a bad level or id is `ErrInvalid`. The renderer passes de-duplicated ids it has already length-checked, so that error is unreachable there | Keeps "an id with no Citation is left out" and the preview's `sources.ErrNotFound` | Erroring on a missing owner, as `readAbove` does |
| D-8 | `sourcemetadata` imports `citations` (new edge); it already reaches `artifacts`, `evidencegraphs` and `locator` | None of them imports `sourcemetadata` (`go list -deps` at the base) | A builtins column list in `catalogmodel` — render rules in the schema model |

**Rules this plan bends.** None.

## 6. Design

### Codebase fit

| New *(this PR adds)* | Kind | Closest existing | Why not reuse or extend it |
| --- | --- | --- | --- |
| `core/database/sourcemetadata/path.go` *(new)* | file | `annotation.go` | `annotation.go` is about needs; this is the owner path and its built-ins. "Path" is `catalogmodel.SourcePath`'s word for the same walk; "chain" and "head" already mean a format's option list and its first option here |
| `ownerAbove.builtins` *(new field)*, `ownerAbove.path()` *(new)* | field, func | `ownerAbove.ancestors` | Extends the one type that holds "an owner and what is above it" |
| `Path`, `ReadPathsTx` *(new)* | type, func | `readAbove` | Exported view of `ownerAbove` for `citationrender`; `readAbove` errors on a missing owner (D-7) |
| `readAboveFound` *(new)* | func | `readAbove` | `readAbove` becomes it plus the missing-owner check |
| `readBuiltinsTx(tx, []ownerAbove) error` *(new)* | func | `buildBoards`'s `sources.GetManyTx` block; `citationrender.fillValues`'s built-in block | Both move into it and go |
| `citations.GetManyTx` *(new)* | func | `citations.ListCitedTx` | Replaces it: `SELECT columns("") FROM citations WHERE id IN (`, `scanRow`, keyed by `string(id)` |
| `artifacts.GetManyTx` *(new)* | func | `artifacts.GetMany` | `GetMany` takes a catalog; both call a shared `getMany(q database.Querier, ids)` |
| `evidencegraphs.GetManyTx` *(new)* | func | `getTx` | One id per query; the new one is `sqlListSelect + " WHERE id IN ("` closed by `)` through `sqlbatch.Query`, scanned by `scanGraph`, `ArtifactIDs` nil |
| `path_test.go` `TestReadPathsTx` *(new)* | test | `owner_test.go` | Same package, beside the code |

```go
// Path is one owner as a render or board reads it: the owner, then the owners
// above it nearest first (nil when the owner has no row), its Source type and
// Source, and the built-ins their rows answer.
type Path struct {
	Owners   []Owner
	TypeID   []byte
	SourceID []byte
	builtins map[citationformat.Target]citationformat.Value
}

func ReadPathsTx(tx *sql.Tx, owners []Owner) ([]Path, error)
func ValuesOf(rows OwnerRows, p Path, fields map[string]metadatafields.Field) CitationValues
```

`readBuiltinsTx` sets, from the row of each owner on a board's path: Source → `SourceTitle` (title), `SourceType` (its type's label, read by `ownerAbove.typeID`), `SourceDate` (`sources.CitationDate`); Artifact → `ArtifactLabel`; graph → `GraphName`; Citation → `CitationLabel`, and `CitationImage` as `strconv.Itoa(locator.ArtifactPage(LocatorJSON))` only when that page is above 0. An `ownerAbove` with `date` set takes `SourceDate` from it and `SourceType` from its type (D-5). These are today's renderer rules, moved.

**Builds on.** `store.typeIn` and `ownerAbove` (the `catalogmodel` path); `sqlbatch.Query` and each package's existing column list and scanner ([`add-catalog-query`](../../../../.agents/skills/add-catalog-query/SKILL.md)).
**Deletes.** `citationrender`: `subject.owners`, `subject.cited`, `subject.typeLabel`, `subject.artifactPage`, `subject.typeID`, `labelTypes`, the built-in block in `fillValues`, and the imports `load.go` no longer uses. `citations`: `ListCitedTx`, `Cited`, `sqlListCitedIn`, `TestListCitedTx` (its cases move to `GetManyTx`). `sourcemetadata`: the `sources.GetManyTx`/`dateOf` block in `buildBoards`; `OwnersAbove` becomes unexported `ownersAbove` (`TestOwnersAbove` follows); the `ValuesOf` comment "Its Builtins are empty: each caller sets those it can answer"; the exported `CitationValues.Builtins`.
**Next adds.** A new built-in is one line where its level's row is read in `readBuiltinsTx`; T-4's every-target case fails until it exists. A new metadata level reaches renders through `catalogmodel` alone, and its built-ins add one `GetManyTx` call there.

### Reach

None — no new entry point; the same FFI reads return different flags on Citation boards only.

### Scale

At the map's Scale (300 Citations on one page; a Source page with 500 Artifacts), each new read is one primary-key `IN` query per 500 ids, skipped with no ids.

- **Renders.** `ListCitedTx` (one per 500 ids) goes; the type read and `citations.GetManyTx` (one per 500 each) and one read each of Artifacts and graphs come. T-5 holds the counts; the time budgets stay.
- **Boards.** `buildBoards` adds at most one read of Citations, Artifacts, graphs and type labels per 500 ids. `TestListWorkspacesCitationsScale` (one board's SELECTs equal 60's) and `TestListWorkspacesAnnotationsScale` stay as they are and pass.

### Edges

- **Assumptions.** The type read reaches a Citation's Source through its Artifact (`ToSource`); the renderer read it through its graph. They are one row: linking checks both sides are one Source (`evidencegraphs.checkLink`) and `sourcemove` moves the graph–Artifact bundle whole. T-4 asserts `Path.SourceID` equals the graph's Source.
- **Neighbors.** An Artifact board and a new Citation's draft board hold no Citation, so `{meta.leaf|citation.label}` stays unmet there (AC-1.5). A format option headed by a built-in other than the Source date is not annotated, as today (`needsAt`). An empty label is the value "" and does not meet a chain, as in the renderer today (AC-1.2).
- **Removed inputs.** A Citation id with no row is left out of renders, as today. A Citation whose type row is missing renders empty: `typeIn` reads the type id from the Source, the label read finds nothing, `StoredFormatsTx` returns no format.
- **Real data.** The seeded formats (`sourcevocab`) put no `citation.*` built-in in a needed option list, so no seeded board's flags change; `core/database/sourcemetadata/testdata/draft_board_scenarios.json` names no `citation.` target and is not regenerated.
- **Untrusted size.** None — ids come from the catalog and are batched by `sqlbatch`.

### Schema

None — no catalog change.

### Go core

| Package | Change |
| --- | --- |
| `core/database/sourcemetadata` | `path.go` *(new)*: `Path`, `ReadPathsTx` (= `readAboveFound` + `readBuiltinsTx`, then `path()` per owner), `readBuiltinsTx`, `ownerAbove.path()`. `ValuesOf` takes a `Path`. `buildBoards` calls `readBuiltinsTx` once for all boards, then `ValuesOf(…, b.path(), …)`, and keeps `sources.ErrNotFound` for a board with no `date` whose Source row did not read. `readAbove` = `readAboveFound` + the missing check |
| `core/database/citationrender` | `subject` is `{path sourcemetadata.Path; values sourcemetadata.CitationValues}`. `loadCitations` = `ReadPathsTx` over `database.UniqueBlobIDs(ids)` as Citation owners, dropping zero paths. `loadSource` = `ReadPathsTx` on the Source owner; a zero path is `sources.ErrNotFound`. `fillValues` = `ListByOwnersTx` over every path's owners, then `ValuesOf(…, s.path, …)`. `render` takes the Citation id from `path.Owners[0]`, the graph id from the `LevelGraph` owner, the Source and type ids from the path |
| `core/database/citations` | `GetManyTx(tx *sql.Tx, ids [][]byte) (map[string]Citation, error)` *(new)*; `ListCitedTx`, `Cited` go |
| `core/database/artifacts` | `GetManyTx` *(new)*; `GetMany` calls the shared `getMany` |
| `core/database/evidencegraphs` | `GetManyTx(tx *sql.Tx, ids [][]byte) (map[string]Graph, error)` *(new)* |

Errors: unchanged.

### FFI

None — D-6.

### macOS

None — no Swift change.

### Strings

None — no copy changes.

## 7. Steps

Every step's check also runs `go build ./... && go vet -tags fts5 ./core/...`.

**STEP-1 — Batch reads by id**
Files: `core/database/citations/citations.go`, `core/database/artifacts/artifacts.go`, `core/database/evidencegraphs/evidencegraphs.go`, their tests. Skill: `add-catalog-query`.
Do: the three `GetManyTx` (Codebase fit). `ListCitedTx` stays until STEP-4. T-6.
Check: `CGO_ENABLED=1 go test -tags fts5 ./core/database/citations/... ./core/database/artifacts/... ./core/database/evidencegraphs/...` passes.

**STEP-2 — Paths and their built-ins**
Files: `core/database/sourcemetadata/path.go` *(new)*, `annotation.go` (`ownerAbove`), `sourcemetadata.go` (`readAbove`), `path_test.go` *(new)*.
Do: `readAboveFound(tx, owners) (map[string]ownerAbove, error)` is today's `readAbove` without the missing-owner check, and `readAbove` calls it. `ownerAbove.builtins`; `readBuiltinsTx(tx, boards []ownerAbove) error` allocates and fills `boards[i].builtins` in the slice it is given, reading for each board its owner's id at its level (when not nil), each id from `ancestors()`, and its `sourceID`; a row that does not read sets none of its level's built-ins, and a board with no `date` whose Source row did not read is `sources.ErrNotFound`. `path()`, `Path`, `ReadPathsTx` (D-7; owners `readAboveFound` did not find are zero `Path`s, so its `sources.ErrNotFound` cannot arise there). Nothing outside the tests calls them yet. T-4 except its `ValuesOf` case.
Check: `go test -tags fts5 ./core/database/sourcemetadata/ -run TestReadPathsTx` passes.

**STEP-3 — Boards fill every built-in**
Files: `sourcemetadata.go` `buildBoards`, `annotation.go`, `sourcemetadata_test.go`.
Do: write T-1 first and see its set cases fail. Then add unexported `valuesOf(rows, p Path, fields)`; `buildBoards` replaces its Source-date block with one `readBuiltinsTx` call over its `boards` slice and builds each board's values with `valuesOf(…, b.path(), …)`. The exported `ValuesOf` and `CitationValues.Builtins` stay as they are for the renderer until STEP-4. T-1 fixture: `newLevelOwner(…, LevelCitation)`, then `UPDATE citations SET label = ?, locator_json = ? WHERE id = ?` and `c.Graph().Drop()`, as `newLevelOwner` does for its raw inserts; file page 1 is `citationstest.PageLocator`, no page is `{"version":1,"selectors":[{"type":"page","page_label":"14"}]}`.
Check: `go test -tags fts5 ./core/database/sourcemetadata/ -run 'TestCitationBoardBuiltins|TestSourceBoardBuiltins|TestListWorkspacesCitationsScale|TestDraftBoardScenarios'` passes.

**STEP-4 — The renderer reads through `ReadPathsTx`; one fill**
Files: `core/database/citationrender/load.go`, `render.go`, `preview.go`, `render_test.go`, `scale_test.go`; `core/database/citations/citations.go`, `citations_test.go`; `core/database/sourcemetadata/annotation.go`, `annotation_test.go`, `owner.go`, `owner_test.go`.
Do: as §6 Go core. `valuesOf` becomes the exported `ValuesOf(rows, p Path, fields)` (the old signature goes) and the field becomes `builtins` (D-1, T-3). `loadCitations` drops zero paths, so every `subject` has owners; `render` finds the graph id with an inline loop over `path.Owners` for the `LevelGraph` owner. The Deletes, including `ListCitedTx`, `Cited` and the `OwnersAbove` rename. T-2; T-4's `ValuesOf` case; T-5.
Check: `go test -tags fts5 ./core/database/citationrender/ ./core/database/citations/... ./core/database/sourcemetadata/...` passes with every rendered text unchanged (`go test -tags fts5 ./core/database/citationrender -run 'TestRender$|TestRenderPreview|TestRenderAll'`).

**STEP-5 — Version**
Files: `VERSION`, `core/version.go`, `macos/Provenencia.xcodeproj/project.pbxproj` (every `MARKETING_VERSION` line).
Do: 0.72.2 → 0.72.3 in all of them.
Check: `rg -n "0\.72\.2" VERSION core/version.go macos/Provenencia.xcodeproj/project.pbxproj` finds nothing.

**STEP-6 — Docs**
Files: [`docs/citation-formats.md`](../../../citation-formats.md) Rendering; [`.agents/skills/add-catalog-model/SKILL.md`](../../../../.agents/skills/add-catalog-model/SKILL.md) step 7; `deployment-plan.md` (map row); `completed.md`; this plan.
Do: Rendering: boards and renders read owners and built-ins through `sourcemetadata.ReadPathsTx`/`ValuesOf`; "The Citation's Source is its graph's" says the type read reaches it through the Artifact, the same Source by the link rule; the missing-row sentence names only the type row. Step 7: a new level's owners reach renders and boards from its `MetadataTables` entry alone; a built-in it adds is one line in `readBuiltinsTx`. DoD lines.
Check: `python3 scripts/check-plan-docs.py docs/deployment-plan/spike-18/prs/S18-37-one-place-fills-builtins.md` and `python3 scripts/check-guidance-names.py` pass.

Commits: one per behavior. The subject is one full imperative sentence that says what changed for the researcher, ending in a period, like the rest of `git log` ("Restore list scroll after the sort is applied."). No WIP commits.

## 8. Tests

| ID | Layer | File · test | Case: input → expected | Covers |
| --- | --- | --- | --- | --- |
| T-1 | Go | `sourcemetadata_test.go` `TestCitationBoardBuiltins` *(new; the audit's case)* | Table: format (`{meta.leaf|citation.label}.`, `{meta.leaf|citation.image}.`) × value (set, unset, per STEP-3's fixture) × board (saved Citation, draft with `Owner`, Artifact, draft with `Parents`) → Leaf `needed`; `MetElsewhere` true only on a Citation board with the value set | AC-1.1, AC-1.2, AC-1.3, AC-1.4, AC-1.5 |
| T-2 | Go | `core/database/citationrender/render_test.go` `TestBoardAgreesWithRender` *(new)* | World from `newWorld`; type by `w.newType`; Citation by `w.cite(artifactID, graphID, label, locatorJSON)`; date by `w.setDate`. Formats `{meta.leaf|citation.label}.`, `{meta.leaf|citation.image}.`, `{meta.leaf|source.date:year}.`; set → full `Plain()` "Entry 12.", "1.", "1880." and the Citation's `sourcemetadata.ListWorkspaces` board says Leaf met elsewhere; unset (empty label, `page_label` locator, undated) → `Plain()` "." and not met elsewhere | AC-2.1, D-1, D-2 |
| T-3 | Go | `core/database/sourcemetadata/annotation_test.go` (changed literals) | Existing cases, built through `ValuesOf` or the unexported field | D-1 |
| T-4 | Go | `path_test.go` `TestReadPathsTx` *(new)* | Citation → owners [Citation, graph, Artifact, Source], `SourceID` = graph's Source; `ValuesOf` on AC-2.2's Citation (Source dated through `writes.Run` and `sources.SetDate`, as `citationrender`'s `world.setDate` does; label and `PageLocator` as STEP-3's fixture) answers every `citationformat.Builtins()` target; Artifact and graph owners → their own built-ins only; missing id → zero `Path`; 15-byte id → `ErrInvalid`; Source → [Source] | AC-2.2, AC-2.3, D-3, D-7 |
| T-5 | Go | `core/database/citationrender/scale_test.go` `TestRenderScale` (changed) | SELECTs 13 for 300 and 19 for 1,200 (10 and 14 today: `ListCitedTx` goes; the type read and `citations.GetManyTx` per 500 ids and one Artifact and one graph read come); texts unchanged | AC-2.4, D-4 |
| T-6 | Go | `citations`, `artifacts`, `evidencegraphs` `TestGetManyTx` *(new)* | two ids + a repeat + one missing → two rows; no ids → empty map, no query | D-4 |

Must stay green: everything `scripts/check-pr.sh` runs. Most likely to break: `TestDraftBoardScenarios`, `TestListWorkspacesCitationsScale`, and `core/database/citationrender`'s `TestRender` and `TestRenderPreview`.

## 9. Definition of done

```
- [ ] Every AC in §2 is true: test name or manual check line for each
- [ ] Every T-# in §8 exists and passes
- [ ] scripts/check-pr.sh prints check-pr: PASS (gofmt, go vet, go test, Xcode tests with no Swift warning, catalog and plan-doc checks); off a Mac, report each Go, gofmt, vet and docs check and say xcode-test was not run (no Swift change)
- [ ] No Out line was implemented; no code outside §4 / §6 was refactored
- [ ] New user-facing copy is in L10n + Localizable.xcstrings; no stale strings left (N/A: no copy)
- [ ] Sweep: each renamed or deleted name `rg`'d by its old, qualified name across `.agents/`, `.cursor/rules/`, `docs/*.md` and `L10n.swift` with no hit left; `scripts/check-guidance-names.py` passes (check-pr runs it)
- [ ] Every row of **Rules this plan bends** has the user's answer, and its rule is updated (N/A: none)
- [ ] UI matches the brief inventory; no new kit primitive unless the brief marks it New (N/A: no UI)
- [ ] Version bump as the header says (VERSION, core/version.go, MARKETING_VERSION together) — or none
- [ ] This plan: Status → Landed in #N (date); a Landed note lists every difference from the plan
- [ ] deployment-plan.md: map row status; completed.md: one short paragraph of what shipped
- [ ] Brief moved to design/archive/ and design/README.md updated (if gated) (N/A: not gated)
- [ ] Domain doc updated if a rule in docs/*.md changed: citation-formats.md Rendering (STEP-6)
- [ ] PR description: what shipped, AC evidence, deviations, manual check
```

## 10. Manual check

1. On the dogfood project, give a Source type the full format `{meta.leaf|citation.label}.` and pick a Citation of that type with a label and no Leaf.
2. Open the Source page and the Citation's metadata sheet: Leaf is not flagged as missing. The Person page record for that Citation prints the label.
3. Clear the Citation's label in the composer and save: the sheet now flags Leaf.

## 11. Risks and stop conditions

| Risk | Mitigation |
| --- | --- |
| A render text changes | T-5 and `TestRender` compare every text |
| More SELECTs than planned | T-5 pins the count |

**Stop and report if:**

- `go list -deps` shows `citations`, `artifacts` or `evidencegraphs` importing `sourcemetadata` (D-8 is wrong).
- `TestRenderScale` measures other than T-5's counts.
- A Citation's `Path.SourceID` differs from its graph's Source in any existing test fixture.
- `TestDraftBoardScenarios` or any Swift parity test needs a regenerated fixture.
- A caller outside `sourcemetadata` and `citationrender` uses `ListCitedTx`, `Cited` or `CitationValues.Builtins`.

## 12. Open questions

None.

## 13. PR

**Title:** S18-37 — A board and its citation fill built-ins from one place
**Body:** objective in one sentence; what shipped against US-1 and US-2; AC evidence; deviations from the plan; manual check; `Plan: docs/deployment-plan/spike-18/prs/S18-37-one-place-fills-builtins.md`.
