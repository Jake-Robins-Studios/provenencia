# Ship log — S17-01 Engine kind registry

**Plan:** [`S17-01-engine-kind-registry.md`](S17-01-engine-kind-registry.md) · **Branch:** `s17-01-engine-kind-registry` · **PR:** #1073
**State:** ready

## Round 0 — implement
Base `e1631e341`, head `73fcb15e7`. Gate PASS (orchestrator run). Report deviations:
1. `conclusionsummaries.Row` method is `PrimaryKind()`, not `Kind()` (D-4): `PlaceSummary` already has a `Kind` field. Recorded in the plan's Landed note.
2. Updated two tests that read the removed nav count fields (`TestWorkspaceNavCountsConclusionHandles`, reserved-field assertions in `write_effects_test.go`).
3. T-10 "workspace sections" parity row uses a new `sectionCase` regexp; `rawCase` skips `case sourceTypes = "source-types"`.
4. STEP-2..4 one commit; STEP-7..8 one commit (compile coupling).

## Round 1 — review
Reviewers: CON, MNT, UX, SEC+PRF (route-reviewers.py). UX and SEC+PRF: no findings.

| ID | Lens | Severity | Title | Decision | Evidence / reason |
| --- | --- | --- | --- | --- | --- |
| 0 | implementer | sonnet | 233k |
| 1 | CON | opus | 96k |
| 1 | MNT | opus | 94k |
| 1 | UX | opus | 31k |
| 1 | SEC+PRF | opus | 64k |
| 1 | implementer (fix) | sonnet | 83k |
| 2 | CON | opus | 32k |
| 2 | MNT | opus | 36k |
| | **Total** | | **669k** |
| MNT-1, CON-1 | MNT, CON | blocker | `entityID` is a new type switch over the three summary types; a fourth row type compiles, keys every row under `""` and misses silently | Fix now → F-1 | verified: `compose.go:469-479`, default `return nil`; `Row` has no id accessor |
| MNT-2 | MNT | major | `ByIDs` repeats the `UniqueBlobIDs` guard and `store=true` read of `PersonsByIDs`/`EventsByIDs`/`PlacesByIDs` | Fix now → F-2 | verified: `compose.go:484-495` vs `:515-521`. Same-pass cleanup; the Out line keeps the per-kind exported names, which F-2 keeps as wrappers |
| MNT-3 | MNT | minor | `kindReader.check` takes `stored any` and asserts the concrete type without `ok` | Fix now → F-3 | verified: `display_register.go:27-52`; file changed by this PR |
| CON-2 | CON | minor | `add-searchable-kind` line 31 says `TestHandleKindsArePrimaryKinds` holds `sectionByKind` to `LayerSearch` | Fix now → F-4 | verified: line 31; `vocabkeytest.go` maps `sectionByKind` to `LayerLocation` |

Nits (logged): `MNT-4 · api/ffi/handlers/workspace_counts_test.go:12 · use workspacelocation.Persons/Events/Places` · `MNT-5, CON-3 · conclusionsummaries/places.go:4 · vocabkey import in stdlib group` · `CON-4 · kinds_internal_test.go:30 · TestWantAdd and TestConclusionSummaryProtoMisses not table-driven` · `CON-5 · searchindex/handles.go:272 · matchText's matcherByKind ok-check is dead`

### Fix plan 1

**F-1 — Rows carry their own entity id** (from MNT-1, CON-1)
Files: `core/database/conclusionsummaries/compose.go`, `conclusionsummaries.go`, `events.go`, `places.go`.
Failing test first: none reaches it today (all three types have a case); the compiler is the guard.
Do: add `EntityID() []byte` to the `Row` interface beside `LeadPicture`; implement it on `PersonSummary`, `EventSummary`, `PlaceSummary` next to their `PrimaryKind`/`LeadPicture` methods. `Summaries.add` calls `r.EntityID()`. Delete `entityID`. Update the plan's Design row for `Row` if it lists the methods.
Check: `rg -n "case PersonSummary|case EventSummary|case PlaceSummary" core api --type go | grep -v _test` prints nothing; scripts/check-pr.sh PASS.

**F-2 — One by-ids read** (from MNT-2)
Files: `core/database/conclusionsummaries/compose.go`.
Failing test first: none; existing `ByIDs`/`…ByIDs` tests must stay green.
Do: add a private `readByIDs(c *database.Catalog, kind string, ids [][]byte) ([]Row, error)` that holds the `UniqueBlobIDs` empty guard and the `readerByKind[kind].read(c.Graph(), ids, true, nil)` call. `ByIDs` loops `PrimaryKinds()` over it. `PersonsByIDs`, `EventsByIDs`, `PlacesByIDs` keep their exported names and signatures but become thin typed wrappers over it (convert `[]Row` back to the typed slice, or use a small generic helper). The guard and the `store=true` flag then appear once.
Check: `grep -n "UniqueBlobIDs" core/database/conclusionsummaries/compose.go` prints only the line in `readByIDs` (plus any in code F-2 does not touch, named in the report); scripts/check-pr.sh PASS.

**F-3 — Display check takes a Row** (from MNT-3)
Files: `core/database/conclusionsummaries/compose.go` (`kindReader.check` signature), `display_register.go`.
Failing test first: none needed.
Do: change `check` to `func(g *graphcache.Graph, v vocab, id []byte, row Row) error`; `checkDisplay` passes `row`. In `checkPerson`/`checkEvent`/`checkPlace` use `s, ok := row.(PersonSummary)` (etc.) and return the existing "has type %T" error when `!ok`.
Check: scripts/check-pr.sh PASS.

**F-4 — Skill line names the right guard** (from CON-2)
Files: `.agents/skills/add-searchable-kind/SKILL.md:31`.
Do: end the line with: "`TestMatcherByKindIsBuilt` and `TestHandleKindsArePrimaryKinds` hold the matcher and the `handle(…)` entry to `vocabkeytest.Built(vocabkeytest.LayerSearch)`; `TestSectionByKindIsBuilt` holds `sectionByKind` to `Built(LayerLocation)`."
Check: scripts/check-pr.sh PASS.

## Round 1 — fix
Head `df19296a2`. Gate PASS (orchestrator run). F-1..F-4 done (F-1..F-3 one commit `5041066bf`, F-4 `df19296a2`). F-2 uses a generic `typedRows[H Row]`; the two remaining `UniqueBlobIDs` lines (`compose.go` `nodesOf`, `buildPlaceGraph`) are not by-ids guards. F-1 synced the plan's D-4 method list and Design row to `PrimaryKind()`, `LeadPicture()`, `EntityID()`, `check(..., row Row)` (record of what shipped, not a changed decision).
Orchestrator read: MNT-3 **Resolved** (`check` takes `Row`, each check uses `, ok`); CON-2 **Resolved** (skill line 31 names `TestSectionByKindIsBuilt` / `LayerLocation`). No `case PersonSummary|EventSummary|PlaceSummary` left in non-test Go.

## Round 2 — review
Reviewers: CON (CON-1), MNT (MNT-1, MNT-2). Scope `73fcb15e7...df19296a2`.

CON-1, MNT-1 **Resolved** (`Row.EntityID()`; no per-kind type switch left in non-test Go). MNT-2 **Resolved** (`readByIDs` holds the guard and the `store=true` read once). No new blockers.

Nits (logged): `CON-6 · S17-01 plan D-6 · still said row.Kind()` — fixed by the orchestrator in `968799369` (plan record sync).

## Finish
Merged `origin/main` (S18-01 planning docs, `4846f334f`) at `2b1208283`. Gate PASS.

## Result
Gate PASS · CI <pending> · open: none · follow-ups: none · to user: —

## Cost
Plan: 4,334 words (check-plan-docs info line).

| Round | Agent | Model | Tokens |
| --- | --- | --- | --- |
