# S18-37 — A board and its citation fill built-ins from one place

**Status:** Draft
**Spike / slice:** Spike 18 · Batch 11 — Boards and the test fake
**Map row:** [`../deployment-plan.md`](../deployment-plan.md#pr-map)
**Brief:** — (no chrome change: the boards draw the same rows; only what a Citation board's flag says changes)
**Board:** —
**Depends on:** —
**Blocks:** —
**Branch:** `s18-37-one-place-fills-builtins`
**Version bump:** patch — a Citation's board stops flagging a field its citation already prints ([`docs/versioning.md`](../../../versioning.md))
**Skills to load:** [`add-catalog-query`](../../../../.agents/skills/add-catalog-query/SKILL.md), [`add-catalog-model`](../../../../.agents/skills/add-catalog-model/SKILL.md)
**Rules that bind:** `.cursor/rules/go-tests.mdc`
**Context:** [audit M7](../app-audit.md#m7--a-citations-board-and-its-rendered-citation-disagree), audit L13; [`citation-formats.md` Rendering](../../../citation-formats.md#rendering); working rules: "(Batch 11) One place fills a citation's built-ins", "The Citation composer gets no new work"; bar 19
**Planned:** 2026-12-06 against `main` @ `340ef4b`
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

A Citation's metadata board and its rendered citation answer every built-in placeholder from the same values. Today the renderer fills seven built-ins and the board fills only `source.date`, so with a full format such as `{meta.leaf|citation.label}.` the citation prints the label while the Citation's board flags Leaf as needed and not met. This PR moves reading and filling the built-ins into `sourcemetadata`, which both the boards and `citationrender` call, and has the renderer read a Citation's owners through the `catalogmodel`-driven type read instead of a literal list of levels.

**Why now.** Audit M7 and L13 (2026-12-01); working rule "(Batch 11) One place fills a citation's built-ins".

**What stays.** Every rendered citation's text. Every board's rows, order and needs. The Source, Artifact and graph boards' flags. A new Citation's board in the composer (no label or locator yet: user, 2026-12-06). The FFI and every Swift file.

## 2. User stories

**US-1.** As a researcher, when my type's full format falls back from a field to the Citation's label or image, the Citation's board flags the field only when the citation itself would print nothing there.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-1.1 | Full format `{meta.leaf|citation.label}.`; a Citation labelled "Entry 12"; Leaf unset | The Citation's saved board: Leaf need `needed`, `MetElsewhere` true, alternative `citation.label`. The render prints "Entry 12." |
| AC-1.2 | Same format; the Citation's label is empty | Leaf `needed`, `MetElsewhere` false. The render prints nothing for the placeholder |
| AC-1.3 | Full format `{meta.leaf|citation.image}.`; the Citation's locator holds file page 3 / holds no page | `MetElsewhere` true / false |
| AC-1.4 | The metadata sheet's draft board (`ListDraftWorkspace` with `Owner`) for the AC-1.1 Citation | Same annotation as the saved board |
| AC-1.5 | AC-1.1's format; the Artifact's board, and a new Citation's draft board (`Parents`) | Leaf `MetElsewhere` false on both, as today |

**US-2.** As the engine, a render and a board read the same owners, built-ins and values, so a new built-in or metadata level cannot reach one and not the other.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-2.1 | Each built-in `citationformat.Builtins()` lists that is not `AlwaysSet`, in a format `{meta.leaf|<built-in>}.` on a Citation with Leaf unset, the built-in set and unset | The render prints a value exactly when the Citation's board says Leaf is met elsewhere |
| AC-2.2 | A `Heads` with every level set | `ValuesOf` fills every target in `citationformat.Builtins()` |
| AC-2.3 | `ReadChainsTx` on a Citation | Owners are the Citation, its graph, its Artifact, its Source, in that order, read from the type read `catalogmodel.MetadataTables` builds; no caller names a level list |
| AC-2.4 | `TestRenderScale` | Every rendered text unchanged; SELECTs 11 for 300 Citations and 17 for 1,200 |

## 3. Scope

| In | Covered by |
| --- | --- |
| `Heads` and the one fill of built-ins inside `ValuesOf` | STEP-2, AC-2.2 |
| One read of each owner's chain and heads (`ReadChainsTx`, `readHeadsTx`) | STEP-1, STEP-3, AC-2.3 |
| Boards (saved and draft) fill every built-in | STEP-4, AC-1.1–1.5 |
| The renderer reads owners and heads through `ReadChainsTx` | STEP-5, AC-2.1, AC-2.4 |
| `add-catalog-model` step 7 and `citation-formats.md` Rendering | STEP-6 |

| Out | Home |
| --- | --- |
| A new Citation's board knowing the composer's typed label and locator (the map's "`DraftBoard` carries a sheet's label and locator") | not planned (user, 2026-12-06: composer gets no new work; the redesign owns it) |
| The board's UI | [`docs/ideas/metadata-board-redesign.md`](../../../ideas/metadata-board-redesign.md) |
| The reorder of dismissed rows | not planned (dropped, 2026-12-01) |
| Flags for `{meta.x|citation.label}` on an Artifact or graph board | not planned: those boards hold no Citation, as today |

## 4. Current state

| Area | Where | Today |
| --- | --- | --- |
| Board values | `core/database/sourcemetadata/sourcemetadata.go` `buildBoards` | Calls `ValuesOf`, then sets only `Builtins[citationformat.SourceDate]` (from `b.date` or `sources.GetManyTx`): the M7 gap |
| Resolver | `core/database/sourcemetadata/annotation.go` `ValuesOf`, `CitationValues` | `ValuesOf` returns empty `Builtins`; "each caller sets those it can answer" is what let the two diverge |
| Owner chain | `annotation.go` `ownerAbove`, `ancestors`, `typesIn`; `sourcemetadata.go` `readAbove` | Reads type id, Source id and up ids from `catalogmodel` (`store.typeIn`); `readAbove` errors `ErrInvalid` on a missing owner |
| Above | `core/database/sourcemetadata/owner.go` `OwnersAbove` (exported) | Its one outside caller is the renderer's literal |
| Render owners | `core/database/citationrender/load.go` `subject.owners` | Builds `map{LevelGraph: GraphID, LevelArtifact: ArtifactID}` by hand: L13 |
| Render values | `load.go` `fillValues`, `loadCitations`, `loadSource`, `labelTypes` | Reads `citations.ListCitedTx`, `sources.GetManyTx`, `sourcetypes.GetManyTx`, then sets seven built-ins by hand |
| Render callers | `core/database/citationrender/render.go` `render`; `preview.go` `RenderPreview` | Use `subject.cited.ID/GraphID/SourceID`, `typeID()`, `values` |
| Batch readers | `core/database/artifacts/artifacts.go` `GetMany` (catalog, not tx); `core/database/evidencegraphs/evidencegraphs.go` (no batch read; `sqlGet`, `scanGraph`) | No in-transaction batch read of Artifacts or graphs |
| Tests | `sourcemetadata_test.go` `TestSourceBoardBuiltins`, `TestListWorkspacesCitationsScale`, `TestDraftBoardScenarios`; `owner_test.go` `TestOwnersAbove`; `core/database/citationrender/scale_test.go` `TestRenderScale` (10 and 14 SELECTs) | No test uses a `citation.*` built-in in a needed chain |

**Precedent.** `TestSourceBoardBuiltins` holds the board's one built-in today: copy its shape (a type with one format, `boardOf`, `entryOf`) for the Citation cases. `sources.GetManyTx` is the in-transaction batch read to copy for Artifacts and graphs.

## 5. Decisions

| ID | Decision | Why | Rejected |
| --- | --- | --- | --- |
| D-1 | `ValuesOf` takes a `Heads` and fills the built-ins through the unexported `Heads.fill`; nothing else writes `CitationValues.Builtins` but `Without` | No caller can build values without the built-ins | An exported fill helper — a caller could still skip it |
| D-2 | One reader, `readHeadsTx`, builds each chain's `Heads`; boards call it directly, the renderer through `ReadChainsTx` | Reading and filling are both one place (working rule, Batch 11) | Renderer keeps its own loads and builds `Heads` itself — two readers again |
| D-3 | A Citation's owners come from the type read (`readAbove` → `ownerAbove.ancestors`), exposed as `ReadChainsTx`; `subject.owners` goes | Follows `catalogmodel.MetadataTables`, so a new level reaches renders (L13) | Deriving the map from `Cited` fields — still a hand list |
| D-4 | `readHeadsTx` reads Citations with `citations.ListCitedTx` and takes their Artifact label and graph name from it; it reads `artifacts` and `evidence_graphs` only for ids no Citation in the call answered | The renderer gains one SELECT per 500 ids, not three | Read every level by its own table — +3 SELECTs per 500 in renders |
| D-5 | A new owner (no row) has no own head; a new Source's head is its type's label and the sheet's date (`ownerAbove.date`), title "" | Matches the draft board today; `source.title` is `AlwaysSet`, so "" changes no flag | Passing the sheet's title — a proto change for no flag |
| D-6 | No proto, handler or Swift change; `DraftBoard` is unchanged | User, 2026-12-06 (composer gets no new work) | `DraftBoard` gains a label and locator |
| D-7 | `ReadChainsTx` returns one `Chain` per input owner, in order; an owner with no row is a zero `Chain`; a bad level or id is `ErrInvalid` | The renderer keeps "an id with no Citation is left out" and the preview's `sources.ErrNotFound` | Erroring on a missing owner, as `readAbove` does |
| D-8 | `sourcemetadata` imports `citations`, `artifacts`, `evidencegraphs` and `core/locator` | None of them imports `sourcemetadata` (`go list -deps`, checked at the base) | A builtins column list in `catalogmodel` — puts render rules in the schema model |

**Rules this plan bends.** None. The map row's `DraftBoard` clause is dropped by the user's answer (D-6); STEP-6 updates the scope entry.

## 6. Design

### Codebase fit

| New *(this PR adds)* | Kind | Closest existing | Why not reuse or extend it |
| --- | --- | --- | --- |
| `core/database/sourcemetadata/heads.go` *(new)* | file | `annotation.go` | `annotation.go` is about needs; heads are what built-ins read |
| `Heads`, `SourceHeads`, `ArtifactHeads`, `GraphHeads`, `CitationHeads` *(new)* | types | `citations.Cited` | `Cited` is one level's row; a chain needs each level and nil for absent ones |
| `Heads.fill` *(new)* | func | the block in `citationrender.fillValues` | Moves there; that block goes |
| `readHeadsTx(tx, []ownerAbove) ([]Heads, error)` *(new)* | func | `buildBoards`'s `sources.GetManyTx` block | Extended into it; that block goes |
| `Chain`, `ReadChainsTx(tx, []Owner) ([]Chain, error)` *(new)* | type, func | `readAbove` | Wraps it plus `readHeadsTx`; `readAbove` errors on a missing owner (D-7) |
| `readAboveFound` *(new)* | func | `readAbove` | `readAbove` becomes it plus the missing-owner check |
| `artifacts.GetManyTx` *(new)* | func | `artifacts.GetMany` | `GetMany` takes a catalog; it becomes a call to a shared `getMany(q database.Querier, ids)` |
| `evidencegraphs.GetManyTx` *(new)* | func | `evidencegraphs.getTx` | One id per query; the new one batches with `sqlbatch.Query` and leaves `ArtifactIDs` nil |
| `heads_test.go` `TestHeadsFillEveryBuiltin`, `TestReadChainsTx` *(new)* | tests | `owner_test.go` | Same package, new file beside the code |

```go
// Heads are the columns of one chain's owners that the built-ins read. A nil
// level is one the chain does not hold, or holds as a new owner with no row:
// it sets none of its built-ins.
type Heads struct {
	Source   *SourceHeads   // Title, TypeLabel string; Date citationformat.Value
	Artifact *ArtifactHeads // Label string
	Graph    *GraphHeads    // Name string
	Citation *CitationHeads // Label, LocatorJSON string
}

// Chain is one owner as a render or board reads it. Owners is the owner, then
// the owners above it nearest first; nil when the owner has no row.
type Chain struct {
	Owners   []Owner
	TypeID   []byte
	SourceID []byte
	Heads    Heads
}

func ReadChainsTx(tx *sql.Tx, owners []Owner) ([]Chain, error)
func ValuesOf(rows OwnerRows, owners []Owner, fields map[string]metadatafields.Field, h Heads) CitationValues
```

`fill` sets: Source → `SourceTitle`, `SourceType`, `SourceDate`; Artifact → `ArtifactLabel`; Graph → `GraphName`; Citation → `CitationLabel`, and `CitationImage` as `strconv.Itoa(locator.ArtifactPage(LocatorJSON))` only when that page is above 0. These are today's renderer rules, moved.

**Builds on.** `store.typeIn` and `ownerAbove` (the `catalogmodel` path); `sqlbatch.Query` for the two new batch reads ([`add-catalog-query`](../../../../.agents/skills/add-catalog-query/SKILL.md)).
**Deletes.** `citationrender`: `subject.owners`, `subject.cited`, `subject.typeLabel`, `subject.artifactPage`, `subject.typeID`, `labelTypes`, the built-in block in `fillValues`, and the `strconv`, `locator`, `sources`, `sourcetypes`, `vocabkey` imports `load.go` no longer uses. `sourcemetadata`: the `sources.GetManyTx`/`dateOf` block in `buildBoards`; `OwnersAbove` becomes unexported `ownersAbove` (its last outside caller goes; rename `TestOwnersAbove` cases to it). The doc comment line on `ValuesOf` "Its Builtins are empty: each caller sets those it can answer".
**Next adds.** A new built-in is one field in its level's `…Heads`, one line in `fill` and the column in `readHeadsTx`; `TestHeadsFillEveryBuiltin` fails until all three exist. A new metadata level reaches renders through `catalogmodel` alone.

### Reach

None — no new entry point; the same FFI reads return different flags on Citation boards only.

### Scale

At the map's Scale (300 Citations on one page; a Source page with 500 Artifacts):

- **Renders.** `render` today runs `ListCitedTx`, `sources.GetManyTx`, `sourcetypes.GetManyTx` per batch; after, the chain read (one `typeIn` per 500 Citation ids) plus the same three inside `readHeadsTx`, and no Artifact or graph read (D-4). `TestRenderScale` goes from 10 to 11 SELECTs (300) and 14 to 17 (1,200: three chunks of 500); its time budgets stay.
- **Boards.** `buildBoards` adds at most one read each of Citations, Artifacts, graphs and type labels per 500 ids, each skipped with no ids. `TestListWorkspacesCitationsScale` (one board's SELECTs equal 60's) and `TestListWorkspacesAnnotationsScale` stay as they are and pass.

### Edges

- **Assumptions.** The chain reads a Citation's Source through its Artifact (`ToSource`); the renderer read it through its graph. They are the same row: linking checks both sides are one Source (`evidencegraphs.checkLink`) and `sourcemove` moves the whole graph–Artifact bundle. T-4 asserts `Chain.SourceID` equals the graph's Source.
- **Neighbors.** An Artifact board and a new Citation's draft board hold no Citation, so `{meta.leaf|citation.label}` stays unmet there (AC-1.5). A chain headed by a built-in other than the Source date is not annotated, as today (`needsAt`). An empty label is the value "" and does not meet a chain, as the renderer's is today (AC-1.2).
- **Removed inputs.** A Citation id with no row is left out of renders, as today. A Citation whose Source type row is missing renders empty: `typeIn` reads the type id from the Source, the label read finds nothing, `StoredFormatsTx` returns no format.
- **Real data.** The shipped formats (`sourcevocab` seed) use no `citation.*` built-in in a needed chain, so no seeded board's flags change; `TestDraftBoardScenarios`'s fixture has no `citation.` target and is not regenerated.
- **Untrusted size.** None — ids come from the catalog and are batched by `sqlbatch`.

### Schema

None — no catalog change.

### Go core

| Package | Change |
| --- | --- |
| `core/database/sourcemetadata` | `heads.go` *(new)*: the types, `fill`, `readHeadsTx`, `Chain`, `ReadChainsTx`. `ValuesOf` takes `Heads`. `buildBoards` calls `readHeadsTx` once for all boards and keeps `sources.ErrNotFound` when a board with no `date` has no Source head. `readAbove` = `readAboveFound` + the missing check |
| `core/database/citationrender` | `subject` is `{chain sourcemetadata.Chain; values sourcemetadata.CitationValues}`. `loadCitations` = `ReadChainsTx` over Citation owners, dropping zero chains. `loadSource` = `ReadChainsTx` on the Source owner; a zero chain is `sources.ErrNotFound`. `fillValues` = `ListByOwnersTx` over every chain's owners, then `ValuesOf(…, chain.Heads)`. `render` takes the Citation id from `chain.Owners[0]`, the graph id from the chain's `LevelGraph` owner, the Source id and type id from the chain |
| `core/database/artifacts` | `GetManyTx` *(new)*; `GetMany` calls the shared `getMany` |
| `core/database/evidencegraphs` | `GetManyTx(tx *sql.Tx, ids [][]byte) (map[string]Graph, error)` *(new)*, keyed by `string(id)`, no ids → no query |

Errors: unchanged.

### FFI

None — D-6.

### macOS

None — no Swift change.

### Strings

None — no copy changes.

## 7. Steps

**STEP-1 — Batch reads for Artifacts and graphs**
Files: `core/database/artifacts/artifacts.go`, `core/database/evidencegraphs/evidencegraphs.go`, their tests. Skill: `add-catalog-query`.
Do: add `artifacts.GetManyTx` (through `getMany`) and `evidencegraphs.GetManyTx`; one table case each: two ids and a missing one → two rows.
Check: `CGO_ENABLED=1 go test -tags fts5 ./core/database/artifacts/... ./core/database/evidencegraphs/...` passes.

**STEP-2 — `Heads` and the one fill**
Files: `core/database/sourcemetadata/heads.go` *(new)*, `annotation.go`, `heads_test.go` *(new)*.
Do: the types, `fill`, `ValuesOf(…, h Heads)`; `buildBoards` and `citationrender.fillValues` pass a `Heads` holding only what they set today, so behavior is unchanged in this step. T-3.
Check: `go test -tags fts5 ./core/database/sourcemetadata/... ./core/database/citationrender/...` passes.

**STEP-3 — Chains and heads read**
Files: `heads.go`, `sourcemetadata.go` (`readAbove`), `owner.go` (`ownersAbove`), `owner_test.go`, `heads_test.go`.
Do: `readAboveFound`, `readHeadsTx` (D-4, D-5), `Chain`, `ReadChainsTx` (D-7). T-4.
Check: `TestReadChainsTx` and `TestOwnersAbove` pass.

**STEP-4 — Boards fill every built-in**
Files: `sourcemetadata.go` `buildBoards`, `sourcemetadata_test.go`.
Do: replace the Source-date block with `readHeadsTx`; T-1.
Check: `TestCitationBoardBuiltins`, `TestSourceBoardBuiltins`, `TestListWorkspacesCitationsScale`, `TestDraftBoardScenarios` pass.

**STEP-5 — The renderer reads through `ReadChainsTx`**
Files: `core/database/citationrender/load.go`, `render.go`, `preview.go`, `render_test.go`, `scale_test.go`.
Do: as §6 Go core; the Deletes for `citationrender`; T-2; set `TestRenderScale` to 11 and 17.
Check: `go test -tags fts5 ./core/database/citationrender/...` passes with every rendered text unchanged.

**STEP-6 — Docs**
Files: [`docs/citation-formats.md`](../../../citation-formats.md) Rendering; [`.agents/skills/add-catalog-model/SKILL.md`](../../../../.agents/skills/add-catalog-model/SKILL.md) step 7; `deployment-plan.md` (map row, S18-37 scope entry); `completed.md`; this plan.
Do: Rendering: the boards and the render read owners and built-ins through `sourcemetadata.ReadChainsTx`/`ValuesOf`; "The Citation's Source is its graph's" says the chain reads it through the Artifact, the same Source by the link rule; drop "graph, Source" from the missing-row sentence (only a type row can be missing). Step 7: a new level's owners reach renders and boards from its `MetadataTables` entry alone; a built-in it adds is a field in `Heads`, a line in `fill` and a column in `readHeadsTx`. Scope entry: replace "and `DraftBoard` carries a sheet's label and locator for a Citation" with the user's answer (2026-12-06). DoD lines.
Check: `python3 scripts/check-plan-docs.py docs/deployment-plan/spike-18/prs/S18-37-one-place-fills-builtins.md` and `scripts/check-guidance-names.py` pass.

Commits: one per behavior. The subject is one full imperative sentence that says what changed for the researcher, ending in a period, like the rest of `git log` ("Restore list scroll after the sort is applied."). No WIP commits.

## 8. Tests

| ID | Layer | File · test | Case: input → expected | Covers |
| --- | --- | --- | --- | --- |
| T-1 | Go | `sourcemetadata_test.go` `TestCitationBoardBuiltins` *(new; the audit's `TestAuditBoardIgnoresCitationBuiltins` case)* | Table over format (`{meta.leaf|citation.label}.`, `{meta.leaf|citation.image}.`) × value (set, unset) × board (saved Citation, draft with `Owner`, Artifact, draft with `Parents`) → Leaf `needed`; `MetElsewhere` true only for a Citation board with the value set | AC-1.1, AC-1.2, AC-1.3, AC-1.4, AC-1.5 |
| T-2 | Go | `core/database/citationrender/render_test.go` `TestBoardAgreesWithRender` *(new)* | For each non-`AlwaysSet` built-in in `citationformat.Builtins()`, set and unset, format `{meta.leaf|<built-in>}.` → `RenderAll` text has a value ⇔ the Citation's `ListWorkspaces` board says Leaf met elsewhere | AC-2.1, D-1, D-2 |
| T-3 | Go | `heads_test.go` `TestHeadsFillEveryBuiltin` *(new)* | All levels set → every `citationformat.Builtins()` target present; each level nil → none of that level's; locator with no page → no `CitationImage` | AC-2.2, D-1 |
| T-4 | Go | `heads_test.go` `TestReadChainsTx` *(new)* | Citation → owners [Citation, graph, Artifact, Source], `SourceID` = graph's Source, heads label/name/title/type; Artifact and graph owners → their heads; missing id → zero `Chain`; 15-byte id → `ErrInvalid`; Source → [Source] | AC-2.3, D-3, D-7 |
| T-5 | Go | `core/database/citationrender/scale_test.go` `TestRenderScale` (changed) | SELECTs 11 and 17; texts unchanged | AC-2.4, D-4 |
| T-6 | Go | `artifacts` and `evidencegraphs` `GetManyTx` cases | two ids + one missing → two rows; no ids → no query | D-4 |

Must stay green: everything `scripts/check-pr.sh` runs. Most likely to break: `TestDraftBoardScenarios`, `TestListWorkspacesCitationsScale`, `TestRender`, `TestRenderPreview`.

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
- [ ] Domain doc updated if a rule in docs/*.md changed: citation-formats.md Rendering (STEP-6)
- [ ] PR description: what shipped, AC evidence, deviations, manual check
```

## 10. Manual check

1. On the dogfood project, give a Source type the full format `{meta.leaf|citation.label}.` and pick a Citation of that type with a label and no Leaf.
2. Open the Source page and the Citation's metadata sheet: Leaf is not flagged as missing. The Person page record for that Citation prints the label.
3. Clear the Citation's label in the composer and save: the sheet now flags Leaf, and the record prints its own line or nothing for the placeholder.

## 11. Risks and stop conditions

| Risk | Mitigation |
| --- | --- |
| A render text changes | T-5 and `TestRender` compare every text |
| More SELECTs than planned | D-4; T-5 pins the count |

**Stop and report if:**

- `go list -deps` shows `citations`, `artifacts` or `evidencegraphs` importing `sourcemetadata` (D-8 is wrong).
- `TestRenderScale` cannot reach 11 and 17 with D-4.
- A Citation's chain Source differs from its graph's Source in any existing test fixture.
- `TestDraftBoardScenarios` or any Swift parity test needs a regenerated fixture.

## 12. Open questions

None.

## 13. PR

**Title:** S18-37 — A board and its citation fill built-ins from one place
**Body:** objective in one sentence; what shipped against US-1 and US-2; AC evidence; deviations from the plan; manual check; `Plan: docs/deployment-plan/spike-18/prs/S18-37-one-place-fills-builtins.md`.
