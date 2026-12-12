# Ship log — S20-14 An event's title has one builder and one count rule

**Plan:** [`S20-14-event-title-one-builder.md`](S20-14-event-title-one-builder.md) · **Branch:** `s20-14-event-title-one-builder` · **PR:** #1272
**State:** ready

## Round 0 — implement
Head `134df285a`. lint PASS. Report: version bump 0.84.1 → 0.84.2 (main had moved past the plan's 0.82.4); four extra tests (`TestOrganizationsReadInNameOrder`, `TestTitlesDoNotReadObservationOrder`, `TestEventTitleProtoCarriesSubjects`, `aSubjectWithNeitherNameNorTextIsUnnamed`), listed in the Landed note; private helpers `byName`, `dateSlot`, `withText`.

## Round 1 — review
Gate (beside review): PASS (no perf). Reviewers: CON, MNT, UX, SEC+PRF (route-reviewers: all RUN).

| ID | Lens | Severity | Title | Decision | Evidence / reason |
| --- | --- | --- | --- | --- | --- |
| MNT-1 | MNT | blocker | `Choose`'s `byName` is a second title-order sort beside `TitleListKey`/`sortByKey`/`SortByTitle` | Fix now → F-1 | verified: `eventtitle.go:216-275` keys by `SortKey`, ties by lower-cased ref, `sort.Sort`; `order.go:37-55,161-176` is the same rule. Same-pass cleanup: this PR adds the copy |
| MNT-2 | MNT | major | An organization's title text has two rules: `Named.Text` and `keptNamesTitle` | Fix now → F-2 | verified: `eventtitle.go:104-113` vs `order.go:216-225` (`names[0]` untrimmed, else `Label`). Same-pass cleanup: this PR moved `titleText` into `Named.Text` |
| SEC-1 (+ UX outside-lens note, MNT outside-lens note) | SEC | minor | Shared `titleCollator` is not goroutine-safe; `conclusiontitle` still says "Pure" | Fix now → F-3 | verified: `conclusiontitle.go:65-74`; x/text `Collator._iter` is shared state. Unreachable today (`catalogsession.Do` per-project mutex), but two open projects could race; small, agreed, reversible |
| CON-1 | CON | minor | AC-2.3's "negative toponym with the lower ref" depends on random refs | Fix now → F-4 | refs from `ref.Mint` (`crypto/rand`); test computes `wantPlace` at run time |
| CON-2 | CON | minor | `docs/ideas/international-names.md:42` and `graph-cache-followups.md:15` name the moved collator and the deleted toponym loop | Fix now → F-5 | DoD sweep; `rg -n "titleCollator\|firstToponyms" docs/ideas` |
| CON-3 | CON | nit | Map row says layers "fill `eventtitle.Parts`"; they fill `eventtitle.Facts` | Fix now → F-5 | stale line in a file this PR changes |

UX: no findings. PRF: no findings.

Nits (logged): `MNT-3 · core/eventtitle/eventtitle.go:186-197 · withText calls n.Text() twice per entry` · `MNT-4 · core/database/grapheventtitles/grapheventtitles.go:52-56 · pick(held **dateSlot, …) double pointer` · `MNT-5 · core/database/grapheventtitles/grapheventtitles.go:218 · closure named textual shadows eventtitle's private type`

### Fix plan 1

**F-1 — One title order: delete `byName`, sort organizations through the list's title key** (from MNT-1)
Files: `core/conclusiontitle/conclusiontitle.go`, `core/eventtitle/eventtitle.go`, `core/database/conclusionsummaries/order.go` (and its callers of `ListKey`/`TitleListKey`/`SortByTitle` if their spelling changes).
Failing test first: none reaches it as a behavior change (refactor). Keep `TestChoose`, `TestOrganizationsReadInNameOrder` and every list-order test green and **unchanged** (plan Stop condition: no list-order test changes).
Do: move title order to `conclusiontitle`, its one owner: the title key (blank title last, else `SortKey(trimmed title)`, ties by lower-cased ref), its comparison, and a stable keyed generic `SortByTitle[T](rows, title, ref func(T) string)` that computes each key once. `conclusionsummaries.TitleListKey`/`SortByTitle` build on it rather than repeat it: there is to be exactly one function that turns (title, ref) into a key and one comparison of that key. `ListKey` may move with it if that is what makes the comparison single (date keys share `ListKey`'s shape); pick the smaller change that leaves one. `Choose` sorts its organizations with `conclusiontitle.SortByTitle`. Delete `byName` and its `sort.Sort`. Move the "This is the one owner of title order" comment to the owner that remains.
Check: `rg -n "sort\.Sort\(|byName" core --glob '!*_test.go'` prints nothing; `rg -n "SortKey\(" core --glob '!*_test.go'` prints only the `conclusiontitle` definition and its one key builder; scripts/lint.sh PASS; `scripts/test.sh` for `./core/conclusiontitle ./core/eventtitle ./core/database/conclusionsummaries ./core/database/grapheventtitles ./core/search` PASS.

**F-2 — One kept-names text rule** (from MNT-2)
Files: `core/conclusiontitle/conclusiontitle.go`, `core/eventtitle/eventtitle.go` (`Named.Text`), `core/database/conclusionsummaries/order.go` (`keptNamesTitle`).
Failing test first: add `TestKeptNamesText` in `core/conclusiontitle` (blank first name skipped, names trimmed, label fallback through `Label`, "" when neither). Red until the function exists.
Do: add `conclusiontitle.KeptNamesText(names []string, label string) string`: the first non-blank trimmed name, else `Label(label)`, else "". `Named.Text` returns `conclusiontitle.KeptNamesText(n.Names, n.Label)`. `keptNamesTitle` returns `conclusiontitle.KeptNamesText(names, entity.Label)` (its source half, `keptNamesTitleSource`, stays as is). No list order changes: the composer keeps only names with text, and `TitleListKey` trims.
Check: `TestKeptNamesText` passes; list-order tests unchanged and green; scripts/lint.sh PASS.

**F-3 — Guard the shared title collator** (from SEC-1)
Files: `core/conclusiontitle/conclusiontitle.go`.
Failing test first: `TestSortKeyConcurrent` in `core/conclusiontitle`: several goroutines call `SortKey` on different titles and compare with the single-goroutine key; run under `go test -race` for this package (via `scripts/test.sh` if it takes `-race`, else `go test -race ./core/conclusiontitle`). Red under `-race` before the fix.
Do: a package `sync.Mutex` held around `titleCollator.KeyFromString` in `SortKey` (the key is cloned before unlock, as now). Change the package comment's "Pure" to say it holds one shared collator behind a lock.
Check: the test passes under `-race`; scripts/lint.sh PASS.

**F-4 — Make AC-2.3's lower-ref negative toponym case deterministic** (from CON-1)
Files: `core/database/grapheventtitles/grapheventtitles_test.go`.
Failing test first: n/a (test-only; it must pass on the current code and would fail if the place pick compared refs before polarity).
Do: add a case (or a separate test) for AC-2.3: a place with toponyms "Yorke" (negative) and "York" (positive) only; set their refs with `UPDATE observations SET ref = ? WHERE id = ?` so Yorke is `OBS-00001` and York `OBS-00002`, as `TestOrganizationsReadInNameOrder` fixes subject refs. Assert `Parts.Place == "York"` and `NamedSubjects[place] == true`. Leave `TestTitlesDoNotReadObservationOrder`'s run-time `wantPlace` as is.
Check: the new case passes; scripts/lint.sh PASS.

**F-5 — Stale doc lines** (from CON-2, CON-3)
Files: `docs/ideas/international-names.md:42`, `docs/ideas/graph-cache-followups.md:15`, `docs/deployment-plan/spike-20/deployment-plan.md:250`.
Do: point the first at `conclusiontitle.SortKey` in `core/conclusiontitle`. Rewrite the second so the graph reads toponyms through `readNaming` (lowest by `observations.RefBefore`), not its own `TextRecord` loop; the open question of which toponym Property to use stays. Map row 250: "fill `eventtitle.Facts`". If F-1/F-2 change a name a doc names (`add-seeded-vocabulary` kind table, plan Landed note), update it and add a line to the plan's Landed note that F-1 and F-2 moved title order and the kept-names rule into `conclusiontitle`.
Check: `rg -n "titleCollator|firstToponyms" docs/ideas` prints nothing; scripts/lint.sh PASS.

## Round 1 — fix
Head `b7ca28daf`. lint PASS; `go test -race ./core/conclusiontitle` PASS (`TestSortKeyConcurrent` panicked under `-race` before the lock). F-1…F-5 done. `conclusionsummaries.ListKey` is now an alias of `conclusiontitle.Key`; `sortByKey` deleted (`export_test.go` calls `conclusiontitle.SortByKey`). F-4 test passed on the round-0 code, as expected for a test-only item. Three commits (F-1–F-3 share `conclusiontitle.go`).

Read by the orchestrator: SEC-1 (F-3) **Resolved** — mutex around `KeyFromString`, package comment no longer says "Pure". CON-1 (F-4) **Resolved** — `TestNegativeToponymWithLowestRefDoesNotTitle` pins refs. CON-2, CON-3 (F-5) **Resolved** — both idea lines and map row 250 updated.

## Round 2 — review
Gate: none beside it (step 8 runs the full gate). Reviewers: MNT (MNT-1 blocker, MNT-2 major).

Round-2 findings: MNT-1 **Resolved**, MNT-2 **Resolved** (reviewer's targeted runs pass). No new blockers. No Fix plan 2.

Nits (logged): `MNT-6 · core/database/conclusionsummaries/order.go:16-28 · TitleListKey and SortByTitle only pass through to conclusiontitle; callers could call it directly`

## Result
Merged `origin/main` (S20-30 plan docs) at `172a39d18`. Full gate PASS (perf ran: PASS). Open: none · follow-ups: none · to user: none.

## Cost
Plan: 5,313 words (check-plan-docs info line).

| Round | Agent | Model | Tokens |
| --- | --- | --- | --- |
| 0 | implementer | sonnet | 218k |
| 1 | CON | opus | 110k |
| 1 | MNT | opus | 88k |
| 1 | UX | opus | 66k |
| 1 | SEC+PRF | opus | 81k |
| 1 | implementer (fix) | sonnet | 101k |
| 2 | MNT | opus | 43k |
| | **Total** | | **707k** |
