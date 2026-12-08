# Ship log — S20-22 Search reads stored keys, not every candidate's text

**Plan:** [`S20-22-search-stored-keys.md`](S20-22-search-stored-keys.md) · **Branch:** `s20-22-search-stored-keys` · **PR:** #1208
**State:** ready

## Round 0 — implement
Head `ce820709b`. Gate PASS (quick). Report deviations: T-1 person-row stored line is `secondary<TAB>=adarobbins` (name tag `=` kept by `wordRune`, same as the old key, so AC-1.3 holds); T-2 feeds hand-written lines to `FieldKeys` for NUL and `|` bytes, plus a round-trip asserting `MatchKey` never emits `\t`/`\n`; `ProjectionVersion` pin moved 17→18; `fieldsOf` panics instead of `t.Fatal`; PR body carries benchmark medians, not full outputs (NotesCommonWord/3000 459.9 ms → 68.3 ms, 0.15x; CommonWord/4000 22.4 → 22.0 ms).

## Round 1 — review
Reviewers: CON, MNT, SEC+PRF. Skipped: UX (no `macos/App/**`, strings, or error codes).

| ID | Lens | Severity | Title | Decision | Evidence / reason |
| --- | --- | --- | --- | --- | --- |
| PRF-1 | PRF | major | A kind word held by substring in a stored key (`org` in "George", `place` in "birthplace") still splits and spans each such candidate's full text | Follow-up | Verified `registry.go:325-336`: `holds` reads text for a kind key whenever `strings.Contains(f.key, k.key)`. This is D-4 as planned ("only for a kind key a field's key holds"), and the Out line keeps word starts computed. The PR does not add the cost: base folded every field then spanned, so this roughly halves it. Not measured at Scale (reviewer's estimate ~0.5 s for `org smith` at 3,000 notes). Store word starts beside the keys; home to ask the user |
| MNT-1 | MNT | major | T-4 adds a third copy of the long-Source fixture its pinned literal depends on | Fix now → F-1 | verified: same `para` at `search_test.go:884, 905, 964, 1412`, same map at 886-891, 907-912, 1414-1419. Same-pass cleanup |
| CON-1 (+CON-2, MNT-6) | CON | minor | No test counts what a whole `Search` splits; T-4's first rows check no match; T-4 branches on its case name | Fix now → F-2 | verified: only `TextsSplit.During` call wraps `matchFields`. Base values for the rows measured by CON |
| MNT-2 | MNT | minor | `matchFields` drops the matched `MatchField`, so `fieldColumn` looks the column up again by name | Fix now → F-3 | verified `fts.go:174`, `registry.go:189-197`; code this PR adds |
| SEC-1 | SEC | minor | No fuzz target ranks from a crafted `field_keys` | Fix now → F-4 | verified: only `FuzzSnippetAround` in `core/search`. Small, agreed by the security rubric |
| MNT-3 | MNT | minor | Migration and version comments say "per field" where the unit is a part (`Column`); round-trip test uses `"notes"` | Fix now → F-5 | verified `000072.sql:1-2`, `TestFieldKeysRoundTrip`. Comment-only in an unmerged migration; renaming `Column` stays as D-3 names it |
| MNT-4 | MNT | nit | `alternateMatch` doc names the old `name:`/`toponym:` tags | Fix now → F-5 | stale comment in a file this PR changes |
| MNT-5 | MNT | nit | `fieldsOf` panics instead of `Fatalf` | Fix now → F-1 | rides the fixture change |

Nits (logged): `MNT-7 · search_test.go:1084, fields.go:138 · part count 6 written twice`

### Fix plan 1

**F-1 — One long-Source fixture** (from MNT-1, MNT-5)
Files: `core/search/search_test.go`.
Do: add a `longNoteParagraph` const and `longSourceValues(noteRepeats int) map[string]string` beside `fieldsOf`; call it from `BenchmarkMatchFieldsSource`, `BenchmarkMatchFieldsKindWord` and `TestRankingReadsTextOnlyForAKindKey`; use the const in `BenchmarkSearchCommonWordInNotes`. `fieldsOf` takes a `testing.TB` and calls `Fatalf` on conflicting values.
Check: `rg -n 'puis la famille Robins' core` prints only the const line; T-4's literal unchanged and passing; scripts/check-pr.sh --quick PASS.

**F-2 — Count what a whole Search splits** (from CON-1, CON-2, MNT-6)
Files: `core/search/search_test.go`.
Failing test first: `TestSearchSplitsOnlyThePage` — beside `TestSnippetOnlyForThePage`, reusing its catalog setup: limit+5 Sources whose notes hold "robins"; `TextsSplit.During` around `DefaultEngine().Search(…, Query{Text: "robins", Limit: limit})` equals `len(hits)`. (Passes today; prove it guards by temporarily splitting every candidate and seeing it fail, then revert.)
Do: give every T-4 row an expected `fieldMatch` and field name in the table and drop the `tt.name ==` branch. Base values: `robins` → `{share:1 cover:0.0038095238095238095 role:RoleBody}` "notes"; `robins`+`event` → `{share:0.5 cover:0.0038095238095238095 role:RoleBody}` "notes".
Check: both tests pass; scripts/check-pr.sh --quick PASS.

**F-3 — `matchFields` returns the matched `MatchField`** (from MNT-2)
Files: `core/search/registry.go`, `core/search/fts.go`, `core/search/search_test.go`.
Do: return the `MatchField` as `bestFuzzyFieldScore` does; `Search` reads `.Name` for the reason and `.Column` for the snippet; delete `KindSpec.fieldColumn`; `TestMatchFields*` compare `field.Name`.
Check: `rg -n 'fieldColumn' core` prints nothing; scripts/check-pr.sh --quick PASS.

**F-4 — Fuzz ranking from stored keys** (from SEC-1)
Files: `core/search/fuzz_test.go`.
Do: add `FuzzMatchFieldsStoredKeys` beside `FuzzSnippetAround`: arbitrary `field_keys` string plus arbitrary title/body → `docFields` from `searchindex.FieldKeys(stored)` and the texts → `matchFields` with and without a kind key. Assert no panic and `0 <= cover <= 1`. Seed corpus: an empty string, a valid stored value, a line with no tab, invalid UTF-8.
Check: `go test ./core/search -run '^$' -fuzz FuzzMatchFieldsStoredKeys -fuzztime 20s` finds nothing; scripts/check-pr.sh --quick PASS.

**F-5 — Name the stored unit a part** (from MNT-3, MNT-4)
Files: `core/database/migrations/000072.sql`, `core/database/searchindex/searchindex.go`, `core/database/searchindex/searchindex_test.go`, `core/search/registry.go`.
Do: the migration and `ProjectionVersion` 18 comments say "one line per document part (`searchindex.Column`)"; `TestFieldKeysRoundTrip` uses `ColNote` and `ColTitle`, not literals; the `alternateMatch` doc points at `searchindex.OtherNames` instead of the old tags. Comments only in the migration (load `add-catalog-migration` if the schema hash moves).
Check: scripts/check-pr.sh --quick PASS.

## Round 1 — fix
Head `1b9136ded`. Gate PASS (quick). F-1 to F-5 done (4 commits; F-1–F-3 share `search_test.go`). F-2's guard proved red by splitting every candidate ("5 hits, 10 texts split"), then reverted. F-4's fuzz ran 20 s clean. Minors read in the fix commits by the orchestrator: CON-1 **Resolved**, MNT-2 **Resolved** (`fieldColumn` gone), MNT-3/MNT-4 **Resolved** (comment-only migration edit, gate passed), SEC-1 **Resolved**, MNT-5 **Resolved**.

## Round 2 — review
Reviewers: MNT (MNT-1 major). CON, SEC+PRF not sent back (minors only; PRF-1 is a Follow-up).

MNT-1 **Resolved**: one `longNoteParagraph` const and one `longSourceValues` map (`search_test.go:1355-1359`), used by both benchmarks, T-4 and `BenchmarkSearchCommonWordInNotes`. No new findings.

Nits (logged): `MNT-8 · searchindex_test.go:445 · failure message says "want only notes"; the column is ColNote ("note")`

## Result
Gate PASS (full, `go-perf` ran) at `1b9136ded` · open: none · follow-ups: PRF-1 → `docs/ideas/search-index-followups.md` "A kind word should read no text" (user, 2026-12-08) · to user: —

## Cost
Plan: 4,747 words (check-plan-docs info line).

| Round | Agent | Model | Tokens |
| --- | --- | --- | --- |
| 0 | implementer | sonnet | 200k |
| 1 | CON | opus | 89k |
| 1 | MNT | opus | 87k |
| 1 | SEC+PRF | opus | 82k |
| 1 | implementer (fix) | sonnet | 103k |
| 2 | MNT | opus | 41k |
| | **Total** | | **602k** |
