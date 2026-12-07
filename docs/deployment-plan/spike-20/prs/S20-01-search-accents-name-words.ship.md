# Ship log — S20-01 Search survives accents and keeps name words

**Plan:** [`S20-01-search-accents-name-words.md`](S20-01-search-accents-name-words.md) · **Branch:** `s20-01-search-accents-name-words` · **PR:** #1195
**State:** ready

## Round 0 — implement
Head `ebebae583` (local, not pushed). Gate not run. **Stopped on** §11: `BenchmarkMatchFieldsSource` median 43,406 → 74,764 ns/op (1.72×); after pre-sizing the `From`/`Start` slices ≈68,400 ns/op (≈1.57×, 14 allocs). `BenchmarkSearchCommonWord/4000` 1.01×; T-10 "kind word" vs "plain" 1.0×.
Cause: a body-role hit now folds the note twice (`TextKey` in `matchFields`, then `TextKeySpans` for the snippet), where base only lower-cased it. §8 anticipated the extra pass; the 1.5× limit did not price it.
Options named by the implementer: (1) spans instead of keys for body-role fields in `matchFields` (reopens D-7); (2) locate the match in the field key, walk the original only up to it (changes D-1's shape); (3) raise the limit for this benchmark.
Deviations: version bumped to 0.75.2 (main already at 0.75.1); STEP-2–5 in one commit; Landed docs wait for a PR number.
Steps done: STEP-1–5, STEP-7; T-1–T-11 pass; `FuzzSnippetAround` 5 min, ~8.4M execs, no crasher. Base-fails evidence: `TestNoteSnippetIsValidUTF8` red on base.

User (2026-12-07): raise `BenchmarkMatchFieldsSource` limit to 2× (plan amended `24ca21f91`). Implementer resumed: STEP-6 at final head `BenchmarkMatchFieldsSource` 1.65×, `BenchmarkSearchCommonWord/4000` 1.02×, T-10 1.03×. Head `84fc54f15`, draft #1195. Gate PASS (orchestrator run).

## Round 1 — review
Reviewers: CON, MNT, SEC+PRF. Skipped: UX (no `macos/App/**`, strings, or error codes).

| ID | Lens | Severity | Title | Decision | Evidence / reason |
| --- | --- | --- | --- | --- | --- |
| PRF-1 | PRF | major | A body-role hit folds its whole note with 9 B/byte offsets to cut a 48-char snippet | To user | verified: `BenchmarkSearchCommonWord` seeds title-only hits (`search_test.go:943`), so its 1.02× never builds a snippet; reviewer measured a 10.5 KB note at 178 → 303 µs (1.70×), 22.8 → 124 KB (5.4×) per body candidate; ≈375 ms and ≈300 MB per keystroke at 3,000 body-hit Sources. Fix (non-allocating walk to the match) changes D-3, and the user's 2× call rested on the 1.01× search-wide number |
| MNT-1 | MNT | major | `snippetAround` copies the mark-stays-with-letter rule and the key→text mapping; fuzz test copies the mapping without the mark step | Fix now → F-1 | verified: `registry.go:422-433` walks `unicode.Mn`; D-1/D-2 put the rule in `valuecompare` |
| MNT-3 | MNT | minor | `heldAtWordStart` only forwards to `keyAt` | Fix now → F-2 | one caller, one-line body |
| MNT-2 | MNT | minor | No guidance names `FirstLetters`/`LastLetters`/`TextKeySpans` as the owners | Fix now → F-3 | `docs/matching.md:15` names only `TextKey` |
| SEC-1 | SEC | minor | `FuzzSnippetAround` skips invalid UTF-8 | Fix now → F-4 | `fuzz_test.go:138-140` `t.Skip()`; crafted catalog notes can hold it |
| CON-2 | CON | nit | Fuzz target never drives the kind-key path | Fix now → F-4 | small, rides with SEC-1 |
| CON-1 | CON | nit | `slices.Contains(q.keys[:k], key)` compares the whole `queryKey`, so a key seen as kind word and as text counts toward cover twice | Fix now → F-5 | `registry.go:331`; code this PR changed, one-line fix |

Nits (logged): `MNT-4 · core/search/registry.go:327-329 · rewrap matchFields doc comment` · `MNT-5 · core/valuecompare/words.go:63 · FirstLetters/LastLetters count characters, not letters` · `MNT-6 · registry.go:442-445, deleteimpact/projectors.go:230-233 · "cut then append …" twice; watch for a third`

User (2026-12-07): asked for a step-back analysis; chose **page-only snippets** (rank, then present the page). PRF-1 → Fix now → F-1. Plan amended: D-7 reuse clause dropped, D-11 added, §8 Scale rewritten, stop limit back to 1.5×, T-12 and T-13 added. Pre-existing cost (every candidate's fields re-folded per keystroke, ≈178 µs per 10 KB-note candidate at base) → Follow-up: store each field's comparison key at index time (schema; own PR).

### Fix plan 1
**F-1 — Rank, then present the page** (from PRF-1, MNT-1)
Files: `core/search/fts.go`, `core/search/registry.go`, `core/valuecompare/text.go`, `core/search/fuzz_test.go`, `core/search/search_test.go`. Skill: `add-match-rule`, `add-searchable-kind`.
Failing test first: T-13 `TestSnippetOnlyForThePage` (fails only if a test seam can count snippet builds; otherwise write it to pin order + snippets and rely on T-12 for the cost).
Do: D-11. `matchFields` returns rank + matched field name, no snippet; `alternateMatch` split so ranking picks the field and the page step builds its line; after `sortHits` and the cut, build snippets for `hits[:limit]` only, from values kept on the hit (unexported). Move `keyAt` onto `KeySpans` as `Index(key string, atWordStart bool) int`; add a `KeySpans` method returning the text range `[from,to)` of key bytes `[at,at+n)` including the last rune's marks, reusing `LastLetters`'/`FirstLetters`' mark step. `snippetAround` and `FuzzSnippetAround` call it; `core/search` keeps no `unicode.Mn` test. Drop the `spans` parameter of `snippetAround` (it builds them). Add T-12 `BenchmarkSearchCommonWordInNotes` and run it on the base too.
Check: `rg -n 'unicode\.Mn' core/search` prints nothing; T-12, T-13 pass; STEP-6 medians inside §11 (`BenchmarkMatchFieldsSource` ≤1.5×, `SearchCommonWord/4000` ≤1.25×, T-12 ≤1.25×, T-10 ≤2×); scripts/check-pr.sh PASS.

**F-2 — Drop `heldAtWordStart`** (from MNT-3)
Files: `core/search/registry.go`. Do: `keyedField.holds` calls `spans.Index(key, true) >= 0`.

**F-3 — Name the owners in guidance** (from MNT-2)
Files: `docs/matching.md:15`, `.agents/skills/add-match-rule/SKILL.md:41`. Do: one sentence each: a cut of display text goes through `valuecompare.FirstLetters`/`LastLetters`; a key's text range comes from `KeySpans` (F-1's method), never a separate lowercase or rune walk.

**F-4 — Fuzz invalid UTF-8 and kind keys** (from SEC-1, CON-2)
Files: `core/search/fuzz_test.go`. Do: no `t.Skip` on invalid UTF-8 — every input must not panic; UTF-8/length assertions only for valid input; add a `kindWord bool` fuzz argument driving `newQueryTokens`.

**F-5 — Repeat check compares the key text** (from CON-1)
Files: `core/search/registry.go:331`, `core/search/search_test.go`. Failing test first: a `TestMatchFieldsMeasuresCover` row with query `org o-rg` (kind, plain) → cover counts "org" once. Do: compare `.key`.

**Docs:** the plan's Landed note is rewritten: D-11 shipped, the 2× limit withdrawn, F-1–F-5 named; PR body STEP-6 table refreshed with T-12.

## Round 1 — fix
Head `9588cbd57`. Gate PASS (orchestrator run). F-1–F-5 done. T-13 written as an order+snippet pin (no seam counts snippet builds; T-12 carries the cost). F-5's `org o-rg` row red first (cover 0.75 vs 0.375). `FuzzSnippetAround` 90 s, ~1.15M execs, no crasher. Deviation: two test-only `unicode.Mn` checks → `unicode.IsMark`.
STEP-6 medians vs base: `MatchFieldsSource` 0.87×; `SearchCommonWord/4000` 1.03×; `SearchCommonWordInNotes/1000` 0.87×, `/3000` 0.84× (base 560 ms, head 468 ms); T-10 1.02×. All inside §11.
Resolved by orchestrator read (no reviewer return): MNT-2, MNT-3, SEC-1/CON-2, CON-1 — Resolved.

## Round 2 — review
Reviewers: MNT, SEC+PRF (the lenses with a Fix-now major). CON had none.
MNT-1 Resolved (`KeySpans.Index`/`TextRange` + shared `markEnd` in `valuecompare`; `core/search` has no mark test in production code). PRF-1 Resolved (snippets after `sortHits` and the cut, `fts.go:210-219`). SEC-1 Resolved. No new blockers.

| ID | Lens | Severity | Title | Decision | Evidence / reason |
| --- | --- | --- | --- | --- | --- |
| CON-3 | CON (from SEC+PRF's Outside my lens) | minor | A match of 41–48 characters loses its end: 8 characters of leading context push it past the 48-character cut, so `FuzzSnippetAround`'s "word fits" property fails | Fix now → F-6 | verified: `registry.go:424-426` takes `LastLetters(before, 8)` regardless of span length, then cuts at 48 from the front; input `"00000AAAA"+39 spaces+"B"`, word `AB` → `"00000AAAA…"`. Present at `84fc54f15` too. Small, agreed by T-2's property and D-3's "a span keeps its start", reversible |

### Fix plan 2
**F-6 — Leading context never pushes a fitting match past the cut** (from CON-3)
Files: `core/search/registry.go`, `core/search/search_test.go`, `core/search/testdata/fuzz/FuzzSnippetAround/`.
Failing test first: commit the input as a fuzz corpus file (`go test fuzz v1` / `string("00000AAAA" + 39 spaces + "B")` / `string("AB")` / `bool(false)`) and a `TestSnippetAround` row with the same value → the snippet's `TextKey` holds `ab`.
Do: in `snippetAround`, when the match span's character count `n` is at most `maxLen`, take `LastLetters(before, min(8, maxLen-n))`; when `n > maxLen` keep today's behavior (the span keeps its start). Reuse `utf8.RuneCountInString` on `value[start:end]`.
Check: the corpus input and the row pass; `FuzzSnippetAround` 2 minutes with no crasher; scripts/check-pr.sh PASS. Update the plan's Landed note (one line: D-3's leading context shrinks when the span would not fit).

## Round 2 — fix
Head `3a23c0de6`. Gate PASS. F-6 done: corpus seed `testdata/fuzz/FuzzSnippetAround/leading-context-fits` and subtest "leading context leaves room for a fitting match" red first; `FuzzSnippetAround` 2 min, ~1.5M execs, no crasher.
Merged `origin/main` (`b200c8bff`, S19-02 plan docs only) → `e3387db0c`; gate PASS.

## Result
Gate PASS · open: none · follow-ups: stored comparison keys in the search index (pre-existing per-keystroke re-fold; home to the user) · to user: —

## Cost
Plan: 4,555 words (check-plan-docs info line).

| Round | Agent | Model | Tokens |
| --- | --- | --- | --- |
| 0 | implementer | sonnet | 181k |
| 1 | CON | opus | 83k |
| 1 | MNT | opus | 79k |
| 1 | SEC+PRF | opus | 83k |
| 1F | implementer | sonnet | 132k |
| 2 | MNT | opus | 50k |
| 2 | SEC+PRF | opus | 53k |
| 2F | implementer | sonnet | 77k |
| | **Total** | | **757k** |
