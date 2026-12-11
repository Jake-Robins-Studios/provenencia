# S20-13 — A kind's list summary is one entry

**Status:** Landed in #1261 (2026-12-11)
**Spike / slice:** Spike 20 · Slice 6 — Kinds are data
**Map row:** [`../deployment-plan.md`](../deployment-plan.md#pr-map)
**Brief:** — (no chrome change: engine-only, every list and summary reads as today)
**Board:** —
**Depends on:** —
**Blocks:** —
**Branch:** `s20-13-list-summary-one-entry`
**Version bump:** patch — a behavior-preserving rework of shipped engine code, as S20-12 took ([`docs/versioning.md`](../../../versioning.md))
**Skills to load:** none of the table's skills apply (no table, FFI, vocabulary or UI change)
**Rules that bind:** `.cursor/rules/go-tests.mdc`
**Context:** audit [M12 (b), L14, L15](../app-audit.md#m12--a-kind-is-still-a-hand-kept-entry-in-three-places); working rule "(Batch 6) These PRs change how kinds are listed, not what the app does"; the map's [S20-13 scope entry](../deployment-plan.md#s20-13--a-kinds-list-summary-is-one-entry); Spike 17's rule "Organization is a fourth primary kind, and kinds are data" ([decisions](../../archive/spike-17/README.md#decisions)); [`catalog-caches.md`](../../../catalog-caches.md) for the display entries the reads fill
**Planned:** 2026-12-11 against `main` @ `3a3572c`
**Landed:** #1261. Differences from the plan: Go 1.27 accepts promoted fields in composite literals, so the 21 test and production literals of STEP-2 stay `Entity: ...` and were not rewritten to `RowHead: RowHead{...}`; the base `VERSION` was 0.82.3, so the patch bump is 0.82.3 to 0.82.4.
**Review:** [`S20-13-list-summary-one-entry.review.md`](S20-13-list-summary-one-entry.review.md) — Fits / Ready with changes, 2 rounds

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

`conclusionsummaries` composes the People, Events, Places and Organizations lists through one table, `readerByKind`, but a kind is still spread over four hand-written read functions, four sort functions, and four row methods with one body copied into four files. This PR makes a kind one entry in that table: the entry names the kind's compose, its list key and its verify check, and one shared read does the rest. The fields and methods every row repeats move into one embedded `RowHead`. Promote's titled-by-ref read stops asserting the Event row type, and `PlacesByIDs`, which only tests call, leaves the package's API for its test support.

**Why now.** Batch 6 of Spike 20 (audit M12 (b), L14, L15): the next kind should cost one table entry and its compose, not a copy of each function.

**What stays.** Every list, Promote target row, omnibar hit and record summary reads and sorts as today. No wire, proto, schema or Swift change.

## 2. User stories

**US-1.** As a contributor adding a primary kind, I add one `readerOf` entry and the kind's compose, list key and check, and the kind lists, sorts, fills its list fields and verifies with no other per-kind function.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-1.1 | `rg -n "func (persons|events|places|organizations)\(|func sort(Persons|Events|Places|Organizations)\(" core/database/conclusionsummaries --glob '!*_test.go'` | No hit |
| AC-1.2 | `rg -n "\) (withList|setList|RowListKey|EntityID|isRow)\(" core/database/conclusionsummaries --glob '!*_test.go'` | Hits only on `RowHead` in `kinds.go`; none is `withList` |
| AC-1.3 | An entry whose map key differs from its row type's `PrimaryKind()` | `TestReaderByKindIsBuilt` fails |

**US-2.** As a researcher, every list and summary reads and sorts as before.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-2.1 | The existing order, list, verify and Promote tests | Pass; the only test edits are the literal rewrites of D-3 and the moved helpers of D-6 |
| AC-2.2 | A Person "Mary Smith", a Place "Montréal", an Organization "St Mary's", an Event with recorded name "Smith wedding", each also with a label; each with only a label; each with neither | `OwnTitleSource()` is name, label, ref for each kind |
| AC-2.3 | An Event with no recorded name and no label, titled by its type and people ("Birth of Mary Smith") | `TitleSource()` is name; `OwnTitleSource()` is ref; Promote still offers it a research label (`TestTitledByRefRowsEvent`) |
| AC-2.4 | The Persons list at 16,000 persons, before and after | The median of five `person-ms` runs is at most 10% above the base's; figures in the PR body |

## 3. Scope

| In | Covered by |
| --- | --- |
| One shared kind read (`readKind`) in place of `persons`, `events`, `places`, `organizations` | STEP-3, AC-1.1 |
| A kind's list key on its entry; the four `sortX` functions go | STEP-3, AC-1.1 |
| `RowHead` holds `Entity`, `Updated`, `ListKey` and the four repeated methods | STEP-2, AC-1.2 |
| `readerByKind` entries checked against their row's `PrimaryKind()` | STEP-3, AC-1.3 |
| `Row.OwnTitleSource()` and `eventtitle.Plan.OwnTitleSource()`; `promotealign` reads the row's, with no Event assertion | STEP-4, AC-2.2, AC-2.3 |
| The kind recipe in `add-seeded-vocabulary` and `add-workspace-place` | STEP-7 |
| `PlacesByIDs` moves to `export_test.go` | STEP-5 |
| The Persons list timed at 16,000 before and after | STEP-1, STEP-6, AC-2.4 |

| Out | Home |
| --- | --- |
| Search kinds owning their columns; the per-kind `matcherByKind` entries in `core/database/searchindex/handles.go` (`:221`) | [`docs/ideas/search-index-followups.md`](../../../ideas/search-index-followups.md) |
| Value columns repeated across readers | [`docs/ideas/graph-cache-followups.md`](../../../ideas/graph-cache-followups.md) |
| The event title builder and its count rule (`eventTitle`, `events.go`) | S20-14 |
| `summaryByKind` and the per-kind `…SummaryProto` functions in `api/ffi/handlers` | not planned: already one table, keyed by `PrimaryKind()` |
| `PersonsByIDs`, `EventsByIDs`, `OrganizationsByIDs` and `Summaries.Person/Event/Place`; a generic `RowsByIDs` | not planned: each has production callers and is one line over `readByIDs` or `RowOf` |
| A guard test for the shortlist's keys and the connect rules | S20-17Q |
| Keying a list once for both the sort and `ListKey` (a list read keys each row, and loads the name profile, twice, as today) | not planned: the batch's rule keeps behavior as is; AC-2.4 measures it |

## 4. Current state

| Area | Where | Today |
| --- | --- | --- |
| Row interface | `core/database/conclusionsummaries/compose.go` `Row` (`:290`), `listRow` | Six methods, and `withList` on `listRow`; four of the seven (`EntityID`, `RowListKey`, `isRow`, `withList`) have one body in four files |
| Kind table | `compose.go` `kindReader`, `kindRead`, `listRow`, `readerOf`, `listOf`, `keyerOf`, `readerByKind` (`:308`–`:395`), `List`, `ErrUnknownKind` | `readerByKind` repeats each kind as its map key; `readerOf` takes a finished read |
| Kind reads | `compose.go` `persons` (`:552`), `events` (`:606`), `places` (`:631`); `organizations.go` `organizations` (`:58`) | Four copies of: nil graph, `vocabulary`, `nodesOf(v.typeID[kind])`, compose, sort |
| Sorts | `order.go` `sortOrganizations`, `sortPersons`, `sortPlaces` (`:207`–`:220`); `compose.go` `sortEvents` (`:1246`) | Each is `sortByKey` with the kind's list key, the same key the list's keyer gives |
| Keyers | `compose.go` `personKeyer(c *database.Catalog)` (`:269`), `keyerOf`; `SortByPersonsList` (`:259`) | `personKeyer` reads only `c.Graph()` |
| Composes | `compose.go` `composePersons` (`:706`), `composeEvents` (`:1048`), `composePlaces` (`:1397`); `organizations.go` `composeOrganizations` (`:77`) | Same signature, except `composeOrganizations` returns no error |
| Row types | `conclusionsummaries.go` `PersonSummary`; `events.go` `EventSummary`; `places.go` `PlaceSummary`; `organizations.go` `OrganizationSummary` | Each declares `Entity`, `Updated`, `ListKey` with the same comments, and the seven methods |
| Verify | `display_register.go` `checkDisplay`, `checkFinished(read, finish)`, `checkPlace` | `checkFinished` takes a kind read; `checkPlace` calls `places` by name |
| Titled by ref | `core/database/promotealign/titledbyref.go` `namedOrLabelled` (`:79`) | Asserts `conclusionsummaries.EventSummary` and re-derives `eventtitle.Choose`'s first step from `EventName`, untrimmed |
| Event title | `core/eventtitle/eventtitle.go` `Choose` (`:127`), `Rule.TitleSource` (`:53`); `compose.go` `finishEvent` (`:1221`) | Every finished Event row holds its `Plan` as `Title`; `RuleLabel` is the research label or, on the graph path only, the card label |
| Kind recipe | `.agents/skills/add-seeded-vocabulary/SKILL.md` "Adding a primary kind" (`LayerSummaries` row, "Go needs only the `readerByKind` entry"); `.agents/skills/add-workspace-place/SKILL.md:183` | Says a kind's Go side is only the table entry |
| Test-only API | `compose.go` `PlacesByIDs` (`:627`) | Fifteen call sites, all in `conclusionsummaries` tests |
| Test support | `export_test.go` `SortPersons`, `SortPlaces`, `SortEvents`, `PlaceListKey`, `EventListKey` | Aliases of the sorts this PR deletes |
| Tests | `kinds_internal_test.go` `TestReaderByKindIsBuilt`; `conclusionsummaries_test.go` list order, `ListQueryCount` and `TestPlacesByIDs`; `core/database/promotealign/titledbyref_test.go` `TestTitledByRefRowsEvent`; `core/database/promotealign/listmerge_test.go` `TestListMergeMatchesReloadPerf`, `BenchmarkListRowsOfWrite` | Guard the table, the orders, the title rule and the list budgets |

**Precedent.** `RowOf` (`compose.go:430`) takes a kind from a row type's zero value (`var zero H; zero.PrimaryKind()`); `readKind` and `readerOf` do the same. `eventtitle.Rule.TitleSource` (`eventtitle.go:53`) is the shape for `Plan.OwnTitleSource`. S20-12 ([#1244](https://github.com/Jake-Robins-Studios/provenencia/pull/1244)) did this PR's job for the Swift places.

## 5. Decisions

| ID | Decision | Why | Rejected |
| --- | --- | --- | --- |
| D-1 | `readerOf` takes the kind's compose, keyer and check builder, and builds its read with `readKind` (Design) | One read body; a kind is what differs | A `kindSpec[H]` struct — the map review chose `kindReader`, no second spec type |
| D-2 | A keyer takes `*graphcache.Graph`, not `*database.Catalog`. `readKind` calls it once to sort; `listOf` calls it once more for `ListKey`, as today | `personKeyer` reads only the graph; one key function per kind; behavior as today | Keying once — out (§3) |
| D-3 | `RowHead` *(new, exported)* is embedded in each summary; the four repeated methods move onto it, `withList` becoming `(*RowHead).setList` | Literals outside the package must name it, so it is exported; promoted fields leave every `h.Entity` read as it is | A head interface with per-kind accessors — keeps the copies |
| D-4 | `PrimaryKind`, `LeadPicture`, `TitleSource` stay on each kind | Their bodies differ by kind: they are the kind's facts | `PictureImageFileID` in the head — an always-nil field on Organizations |
| D-5 | `Row.OwnTitleSource()`: the title source when only the handle's own values count. Event: `t.Title.OwnTitleSource()`, from `eventtitle.Plan.OwnTitleSource()`: `RuleRecordedName` → name; `RuleLabel` with a research label → label; any other plan → ref. The other kinds return `TitleSource()` | `eventtitle` owns the matrix's first step (user, 2026-12-05: only an Event's recorded name names it); callers stay kind-free | `Choose(EventName != "", Label)` on the row — a second copy of `eventtitle.Choose`'s first step; a method on `Rule` — `RuleLabel` cannot tell a card label from a research label |
| D-6 | `PlacesByIDs` moves to `export_test.go` under the same name; `SortPersons`, `SortPlaces`, `SortEvents` there become `sortByKey` calls with the kind's key | Tests keep their calls, `TestPlacesByIDs` included; the package API drops what only tests use | Rewriting fifteen sites through `ByIDs` — churn with no coverage gain |
| D-7 | `Row`, `RowHead` and the kind table (`compose.go:290`–`:395`) move to `kinds.go` *(new)*; the list key functions stay in `order.go` and `compose.go` | A kind's entry is read in one file, beside `kinds_internal_test.go` | Leaving it inside 1,551-line `compose.go` |
| D-8 | `composeOrganizations` returns a nil error | It fits the shared compose signature | A wrapper at the entry — one more per-kind function |
| D-9 | `readerByKind` stays a literal map keyed by `vocabkey.X`; `readerOf` sets `kindReader.kind` from the row type, and the guard test compares the two | The sibling tables (`summaryByKind`, `matcherByKind`, `sectionByKind`) have this shape | A `byKind` builder — the guard could not fail |

**Rules this plan bends.** None.

## 6. Design

### Codebase fit

| New *(this PR adds)* | Kind | Closest existing | Why not reuse or extend it |
| --- | --- | --- | --- |
| `kinds.go` *(new)* | file | `compose.go` | Moves the table out (D-7); no new logic |
| `RowHead` *(new)* | type | `Entity`, `Updated`, `ListKey` declared four times | Replaces the four declarations |
| `(*RowHead).setList` *(new)* | func | `withList` ×4 | Replaces them |
| `rowPtr[H]` *(new)* | constraint | `listRow[H]` | Replaces it |
| `composeKind[H]` *(new)* | type | the compose signature shared by four funcs | Names it for `readerOf` |
| `checkFunc` *(new)* | type | `kindReader.check`'s inline signature | Names it for the builders |
| `readKind[H]` *(new)* | func | `persons`, `events`, `places`, `organizations` | Replaces them |
| `kindReader.kind` *(new)* | field | `RowOf`'s zero-value kind | Lets the guard test check each key |
| `Row.OwnTitleSource` *(new)* | method ×4 | `TitleSource` | Event differs (D-5) |
| `eventtitle.Plan.OwnTitleSource` *(new)* | method | `Rule.TitleSource` | Needs the plan's parts (D-5) |
| `TestOwnTitleSource` *(new)* | test | `TestChoose` in `core/conclusiontitle` | That tests the rule; this tests each kind's inputs to it |
| `TestPlanOwnTitleSource` *(new)* | test | `TestRuleTitleSource` | Same table shape, for the new method |

Signatures (sketch):

```go
type RowHead struct {
	Entity  canonicalentities.Entity
	Updated effects.Activity // filled by List only; zero means none
	ListKey ListKey          // filled by List only; finished rows never hold it
}
func (h RowHead) EntityID() []byte
func (h RowHead) RowListKey() ListKey
func (h *RowHead) setList(key ListKey, updated effects.Activity)
func (RowHead) isRow()

type composeKind[H Row] func(g *graphcache.Graph, v vocab, nodes []*graphcache.Node, store bool, rec *inputBudget) ([]H, map[string][]graphcache.InputKey, error)
type keyer[H Row] func(g *graphcache.Graph) (func(H) ListKey, error)
type checkFunc func(g *graphcache.Graph, v vocab, id []byte, row Row) error

type rowPtr[H any] interface{ *H; setList(ListKey, effects.Activity) }

// kindRead[H] keeps its signature; the read readKind builds returns rows in list order.
func readKind[H Row](compose composeKind[H], key keyer[H]) kindRead[H] {
	var zero H
	kind := zero.PrimaryKind()
	return func(g *graphcache.Graph, ids [][]byte, all, store bool, rec *inputBudget) ([]H, map[string][]graphcache.InputKey, error) {
		// nil g → nil; vocabulary(g); nodesOf(g, v.typeID[kind], ids, all);
		// compose; key(g); sortByKey(out, k) — the order persons() runs today
	}
}
func readerOf[H Row, P rowPtr[H]](compose composeKind[H], key keyer[H], check func(kindRead[H]) checkFunc) kindReader
// read := readKind(compose, key); kind from var zero H;
// kindReader{kind, read: rows as []Row, check: check(read), list: listOf[H, P](read, key)}

var readerByKind = map[string]kindReader{
	vocabkey.Person:       readerOf(composePersons, personKeyer, checkFinished(finishPerson)),
	vocabkey.Event:        readerOf(composeEvents, keyerOf(eventListKey), checkFinished(finishEvent)),
	vocabkey.Place:        readerOf(composePlaces, keyerOf(placeListKey), checkPlace),
	vocabkey.Organization: readerOf(composeOrganizations, keyerOf(organizationListKey), checkFinished(finishOrganization)),
}
```

`kindReader.check` keeps its signature, named `checkFunc`, so `checkDisplay` does not change; nor do `readByIDs`, `typedRows` and `RowsForSearch`, which call `reader.read`. `checkFinished` takes `finish` and returns `func(kindRead[H]) checkFunc`; `checkPlace` takes the place read. `listOf` sets list fields through `P(&rows[i]).setList`. Type inference of `P` was compiled in a scratch program at planning; where it fails, write `readerOf[PersonSummary, *PersonSummary](…)`.

`eventtitle.Plan.OwnTitleSource()` sits beside `Rule.TitleSource`; its comment says it is the shared rule's first step alone, what `TitleSource` reads when a composed title does not count.

**Builds on.** `kindReader`, `readerOf`, `listOf`, `sortByKey`, `RowOf`'s zero-value kind, `checkFinished`, `eventtitle.Choose`.
**Deletes.** `persons`, `events`, `places`, `organizations`; `sortPersons`, `sortPlaces`, `sortEvents`, `sortOrganizations`; `listRow`; the four `withList`, `EntityID`, `RowListKey`, `isRow` methods and the twelve field declarations they read; `promotealign.namedOrLabelled` (`refTitledHandles` reads `row.OwnTitleSource() != conclusiontitle.SourceRef`); `PlacesByIDs` from `compose.go`.
**Next adds.** The fifth kind's Go recipe, which STEP-7 writes into `add-seeded-vocabulary`.

### Reach

None — no new path into existing code: the same reads run in the same order.

### Scale

At the map's Scale (16,000 persons): each list read composes, keys and sorts once, then keys again for `ListKey`, as today; no loop or query is added (`ListQueryCount` tests hold the query count). AC-2.4 times the Persons list before and after.

### Edges

- **Assumptions.** The order assumes each kind's sort key equals its list key; today `sortPersons` and `personKeyer` both call `personListKey` with the profile from `nameformats.LoadFor`, and the other three use the same key function. The list order tests and `TestListMergeMatchesReloadPerf` (merged rows land where a reload puts them) hold it. `checkFinished` compares with `reflect.DeepEqual`, which embedding leaves unchanged.
- **Neighbors.** An Event titled only by its type and people: `TitleSource` name, `OwnTitleSource` ref (AC-2.3). A blank recorded name or toponym never reaches a row (`keptText` and `keptTexts` drop it), so the trim in `Choose` changes no result. A graph-path plan titled by its card label: `OwnTitleSource` ref.
- **Removed inputs.** None — no input is dropped; a merged entity stays absent through `nodesOf`.
- **Real data.** None — no table- or seed-driven rule.
- **Untrusted size.** None — no new list or map from stored data.

### Schema

None — no catalog change.

### Go core

| Package | Change |
| --- | --- |
| `core/database/conclusionsummaries` | `kinds.go` *(new)* per Codebase fit; summary types embed `RowHead`; `OwnTitleSource` on each; `personKeyer(g *graphcache.Graph)`; `SortByPersonsList` calls `personKeyer(c.Graph())` |
| `core/eventtitle` | `Plan.OwnTitleSource` *(new)* |
| `core/database/promotealign` | `refTitledHandles` reads `row.OwnTitleSource()` |

Errors: none new.

### FFI

None — handlers read promoted fields; `api/proto` does not change.

### macOS

None — no Swift change.

### Strings

None — no copy.

## 7. Steps

**STEP-1 — Time the base**
Files: none. Skill: —.
Do: on the new branch before any edit (it equals the planning base), run `scripts/test.sh go ./core/database/promotealign -run '^$' -bench 'BenchmarkListRowsOfWrite/persons=16000' -benchtime 1x -count 5 -timeout 60m`. Keep the `person-ms` figures and their median for the PR body.
Check: five figures recorded.

**STEP-2 — The row head**
Files: `kinds.go` *(new)*, `compose.go`, `conclusionsummaries.go`, `events.go`, `places.go`, `organizations.go`, and the 21 literals: `compose.go` (`PersonSummary` `:820`, `EventSummary` `:1156`, `PlaceSummary` `:1419`), `organizations.go` `organizationShell`, `conclusionsummaries_test.go` (5), `core/database/searchindex/searchindex_test.go` (5), `core/database/persondetail/family_drop_test.go` (3), `core/database/persondetail/timeline_drop_test.go` (2), `core/database/persondetail/organizationtypes_test.go` (1), `api/ffi/handlers/conclusion_summaries_test.go` (1). Line numbers are at the planning base.
Do: move `Row` and the kind table into `kinds.go` (D-7); add `RowHead` and its methods; embed it; delete the repeated fields and methods; replace `listRow` with `rowPtr` and `withList` with `setList`, so `readerOf` and `listOf` take `P` (D-3); `readerOf` still takes each kind's read. Rewrite each literal's `Entity:`, `Updated:`, `ListKey:` as `RowHead: conclusionsummaries.RowHead{…}` (unqualified inside the package); the literal's other fields stay where they are; change nothing else in those tests. `CGO_ENABLED=1 go vet -tags fts5 ./core/... ./api/...` compiles the tests too and names any literal missed; an `Entity:` key in a literal of another type (`ChainedPlace`, `PlaceRelationship`) stays.
Check: `scripts/test.sh go ./core/database/... ./api/...` passes; AC-1.2's `rg` hits only `RowHead`.

**STEP-3 — One kind read, keyed by the row type**
Files: `kinds.go`, `compose.go`, `order.go`, `organizations.go`, `display_register.go`, `export_test.go`.
Do: add `composeKind`, `keyer`, `checkFunc`, `readKind`, `kindReader.kind`; reshape `readerOf`, `checkFinished`, `checkPlace`, `personKeyer` (D-1, D-2, D-8, D-9) as in Design; delete the four kind reads and four sorts. In `export_test.go`, `SortPersons(rows, profile)`, `SortPlaces`, `SortEvents` keep their signatures and become functions over `sortByKey` with `personListKey(h, profile)`, `placeListKey`, `eventListKey` (D-6). Add T-1's assertions to `TestReaderByKindIsBuilt`, keeping its nil checks.
Check: `scripts/test.sh go ./core/database/conclusionsummaries` passes; AC-1.1's `rg` has no hit.

**STEP-4 — The kind owns its own-title rule**
Files: `core/eventtitle/eventtitle.go`, `core/eventtitle/eventtitle_test.go`, `kinds.go` (`Row`), `conclusionsummaries.go`, `events.go`, `places.go`, `organizations.go`, `core/database/promotealign/titledbyref.go`, `conclusionsummaries_test.go`.
Do: add `Plan.OwnTitleSource` and the row methods (D-5), the 2026-12-05 rule in the row method's comment; delete `namedOrLabelled`; add T-2 and T-5.
Check: `scripts/test.sh go ./core/eventtitle ./core/database/conclusionsummaries ./core/database/promotealign` passes, `TestTitledByRefRowsEvent` and T-2 among them; `rg -n "EventSummary\)" core/database/promotealign --glob '!*_test.go'` has no hit.

**STEP-5 — `PlacesByIDs` to test support**
Files: `compose.go`, `export_test.go`.
Do: move `PlacesByIDs` with its comment (D-6).
Check: `rg -n "func PlacesByIDs" core --glob '!*_test.go'` has no hit; `scripts/test.sh go --verify ./core/database/conclusionsummaries ./core/database/promotealign` passes.

**STEP-6 — Time the change, then lint**
Files: none. Skill: —.
Do: run STEP-1's command on the branch.
Check: the median is at most 10% above STEP-1's (AC-2.4); `scripts/lint.sh` prints `lint: PASS`.

**STEP-7 — Docs, guides and version**
Files: `.agents/skills/add-seeded-vocabulary/SKILL.md`, `.agents/skills/add-workspace-place/SKILL.md`, `VERSION`, `core/version.go`, `MARKETING_VERSION` (as `docs/versioning.md` lists), `completed.md`, `deployment-plan.md` (map row), this plan (status).
Do: in "Adding a primary kind", the `LayerSummaries` cell reads: "`conclusionsummaries.readerByKind`: one `readerOf` entry with the kind's compose, list key and check; the row type embeds `RowHead` and answers `PrimaryKind`, `LeadPicture`, `TitleSource` and `OwnTitleSource`". Both "Go needs only the `readerByKind` entry" sentences become "Go's summaries layer is the `LayerSummaries` row". Patch bump (0.81.0 → 0.81.1, `MARKETING_VERSION` in Debug and Release) in its own commit. Then the Definition of done. No `docs/*.md` names the deleted functions (`rg` at planning).
Check: links resolve.

Commits: one per behavior. The subject is one full imperative sentence that says what changed for the researcher, ending in a period, like the rest of `git log` ("Restore list scroll after the sort is applied."). No WIP commits.

## 8. Tests

| ID | Layer | File · test | Case: input → expected | Covers |
| --- | --- | --- | --- | --- |
| T-1 | Go | `core/database/conclusionsummaries/kinds_internal_test.go` `TestReaderByKindIsBuilt` | Each entry: `r.kind == key`, `r.list != nil` | AC-1.3, D-9 |
| T-2 | Go | `core/database/conclusionsummaries/conclusionsummaries_test.go` `TestOwnTitleSource` *(new)* | Row literals, an Event's `Title` built with `eventtitle.Choose` from the same parts: {name and label, label only, neither} → name, label, ref for each kind; an Event with no name, no label, one subject (`RuleSubject`) → `TitleSource` name, `OwnTitleSource` ref | AC-2.2, AC-2.3, D-5 |
| T-5 | Go | `core/eventtitle/eventtitle_test.go` `TestPlanOwnTitleSource` *(new)*, package `eventtitle_test` | `Choose(Parts{…})` of: a recorded name → name; a research label → label; a card label only → ref; one subject → ref | D-5 |
| T-3 | Go | `core/database/promotealign/titledbyref_test.go` `TestTitledByRefRowsEvent` (unchanged) | An Event titled by type and people → offered a label | AC-2.3 |
| T-4 | Go | the package's list order, `ListQueryCount` and verify tests; `TestListMergeMatchesReloadPerf` (unchanged) | Pass as before | AC-2.1 |

Must stay green: everything `scripts/gate.sh` runs. Most likely to break: `conclusionsummaries`, `promotealign`, `searchindex`, `persondetail` and `api/ffi/handlers` tests, and `go-verify`.

## 9. Definition of done

```
- [ ] Every AC in §2 is true: test name or manual check line for each
- [ ] Every T-# in §8 exists and passes
- [ ] scripts/lint.sh prints lint: PASS before the implementer reports; the orchestrator's gate.sh --no-perf run, beside review, prints gate: PASS (no perf) (gofmt, go vet, go test, go-verify, Xcode tests with no Swift warning, catalog and plan-doc checks); the orchestrator's one full run on the head merged with main prints gate: PASS (go-perf runs when the branch changes `api/`, `core/` (`core/version.go` aside), `go.mod`, `go.sum`, or the scripts the perf run goes through (`scripts/perf.sh`, `scripts/perf-report.py`, `scripts/test.sh`, `scripts/lib/checks.sh`))
- [ ] No Out line was implemented; no code outside §4 / §6 was refactored
- [ ] New user-facing copy is in L10n + Localizable.xcstrings; no stale strings left — none in this PR
- [ ] Sweep: each renamed or deleted name `rg`'d by its old, qualified name across `.agents/`, `.cursor/rules/`, `docs/*.md` and `L10n.swift` with no hit left (`PlacesByIDs`, `withList`, `sortPersons`, `namedOrLabelled`; `docs/deployment-plan/` is not swept, and Swift's own `withList` is unrelated); `scripts/check-guidance-names.py` passes (lint.sh runs it)
- [ ] Every row of **Rules this plan bends** has the user's answer, and its rule is updated — none
- [ ] UI matches the brief inventory; no new kit primitive unless the brief marks it New — no UI
- [ ] Version bump as the header says (VERSION, core/version.go, MARKETING_VERSION together) — patch
- [ ] This plan: Status → Landed in #N (date); a Landed note lists every difference from the plan
- [ ] deployment-plan.md: map row status; completed.md: one short paragraph of what shipped
- [ ] Brief moved to spike-N/design/archive/ and spike-N/design/README.md updated (if gated) — not gated
- [ ] Domain doc updated if a rule in docs/*.md changed: none changes; the two skills of STEP-7 updated
- [ ] PR description: what shipped, AC evidence, deviations, manual check, the STEP-1 and STEP-6 figures
```

## 10. Manual check

1. Open the dogfood project. Open People, Events, Places and Organizations in turn. Each list shows the same rows in the same order as on `main`.
2. Open a Promote page whose rows include an Event titled by its type and people. Its target still offers a research label.
3. On the branch, run AC-1.1's and AC-1.2's `rg` and see the results the ACs name; read AC-2.4's before and after figures in the PR body.

## 11. Risks and stop conditions

| Risk | Mitigation |
| --- | --- |
| A literal missed in STEP-2 | `go vet` compiles the tests and names it |
| A list sorts differently | T-4; the keyer is the old sort's key function |

**Stop and report if:**

- A test outside the STEP-2 literal list or `export_test.go` must change to pass.
- Go cannot infer `readerOf`'s `P` from a compose function (a compile error at `readerByKind`).
- `TestListMergeMatchesReloadPerf` or a list order test fails.
- STEP-6's Persons median is more than 10% above STEP-1's after one re-run of both on the same machine.
- A golden file under `core/database/conclusionsummaries/testdata` changes.

## 12. Open questions

None.

## 13. PR

**Title:** S20-13 — A kind's list summary is one entry
**Body:** objective in one sentence; what shipped against each US; AC evidence; the 16,000-person figures before and after; deviations from the plan; manual check; `Plan: docs/deployment-plan/spike-20/prs/S20-13-list-summary-one-entry.md`.
