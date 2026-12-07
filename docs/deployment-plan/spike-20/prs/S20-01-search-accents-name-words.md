# S20-01 — Search survives accents and keeps name words

**Status:** Landed in #1195 (2026-12-07)
**Landed:** `valuecompare.TextKeySpans`, `FirstLetters` and `LastLetters` carry the cut as planned; `KeySpans.Index` and `KeySpans.TextRange` own the key-to-text mapping and its marks, so `core/search` holds no mark test outside its tests (which use `unicode.IsMark`). The version went 0.75.1 to 0.75.2, because `main` was already at 0.75.1. D-11 shipped: `matchFields` ranks and names the field, and only the hits on the page build a snippet; the 2x `BenchmarkMatchFieldsSource` limit is withdrawn and the 1.5x limit holds (medians in the PR body). `keyedField` holds a field's text, key and lazy spans, and `matchFields` and `alternateMatch` call its `holds`. Review round 1 fixes F-1 to F-5: the page-only snippet, `heldAtWordStart` dropped, the owners named in guidance, `FuzzSnippetAround` over invalid UTF-8 and kind keys, and the repeat check compares the key text. Review round 2 fix F-6: D-3's leading context shrinks when the match span would not otherwise fit the cut. STEP-2 to STEP-5 are one commit. Built on `d0a7cf333`.
**Spike / slice:** Spike 20 · Slice 1 — Search and web addresses
**Map row:** [`../deployment-plan.md`](../deployment-plan.md#pr-map)
**Brief:** — (no chrome change: the omnibar's rows draw what they draw today; only which rows come back, their order and the snippet's words change)
**Board:** —
**Depends on:** —
**Blocks:** —
**Branch:** `s20-01-search-accents-name-words`
**Version bump:** patch — a bugfix to a shipped feature ([`docs/versioning.md`](../../../versioning.md))
**Skills to load:** [`add-searchable-kind`](../../../../.agents/skills/add-searchable-kind/SKILL.md), [`add-match-rule`](../../../../.agents/skills/add-match-rule/SKILL.md) (for the `valuecompare` additions), [`add-ffi-handler`](../../../../.agents/skills/add-ffi-handler/SKILL.md) (for the `mustRPC` test only)
**Rules that bind:** `.cursor/rules/go-tests.mdc` (its "Fuzz targets" section included), `.cursor/rules/match-rules.mdc`, `.cursor/rules/searchable-kinds.mdc`
**Context:** [audit H1, M2, L6](../app-audit.md#h1--search-fails-on-a-note-with-accented-letters); working rules (Batch 1): "A snippet is cut from the original text, between letters", "A kind word is a hint, and it is still searched as text", "A hyphenated query word also matches as its parts"; the map's [S20-01 scope entry](../deployment-plan.md#s20-01--search-survives-accents-and-keeps-name-words); the search behavior contract [`omnibar-search.md`](../../archive/spike-3/omnibar-search.md)
**Planned:** 2026-12-07 against `origin/main` @ `9a8edb6`
**Review:** [`S20-01-search-accents-name-words.review.md`](S20-01-search-accents-name-words.review.md) — Fits with changes / Ready with changes, fixed; 1 round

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

The omnibar stops failing on accented notes and stops dropping name words. A Source whose note holds "Québec" is found by `quebec` with a snippet that reads as text, where today every search that reaches the note returns an error. "Even Hansen" and "Mary Place" find the person of that name first, where today "even" and "place" are read only as kind words. "Soby-Kirke" finds "Søby Kirke register", and a pasted NUL no longer returns SQLite's error.

**Why now.** Audit H1, M2, L6 (in part) and the hyphen idea share `core/search`; the user made them one PR (2026-12-07).

**What stays.** `rankKey` and its order; a kind word still sorts its kind first; the ref fast path; the index and its columns; no FFI or Swift change.

## 2. User stories

**US-1.** As a researcher, when a note holds accented or unusual letters, I search and get results with a readable snippet, so that one note never breaks search.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-1.1 | A Source note "Registres paroissial: sépulture d'Hélène Côté, née à Québec en 1802"; query `quebec`, then `Québec` | `SearchCatalog` replies; the snippet is valid UTF-8 and reads "…, née à Québec en 1802" |
| AC-1.2 | Notes `"İ"×12 + " zemblanity"` and `"Ⱥ"×30 + " zemblanity"`; query `zemblanity` | A reply, no panic; each snippet is valid UTF-8 and holds "zemblanity" |
| AC-1.3 | A note of 10,000 characters with the word near the middle | The snippet holds at most 48 characters of the note, with an ellipsis on each side that was cut |
| AC-1.4 | A note written with a decomposed accent (`Que` + U+0301 + `bec`), cut near the accent | No cut leaves U+0301 apart from its "e" |

**US-2.** As a researcher, when a name I type is or starts like a kind word, I still find that person first.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-2.1 | Persons "Even Hansen" and "Ada Hansen"; query "Even Hansen" | Even Hansen is first, Ada Hansen after |
| AC-2.2 | Persons "Mary Place" and "Mary Smith"; query "Mary Place" | Mary Place is first, Mary Smith after |
| AC-2.3 | Organization "Smith", persons "George Smith" and "Ada Smith"; query "org smith" | The organization is first; "org" inside "George" holds nothing |
| AC-2.4 | Organization "Robins", person "Robins", place "Orgreave"; query "Robins org" | Organization, person, Orgreave, in that order |
| AC-2.5 | The query "organization" alone | Names no kind; searched as plain text, as today |

**US-3.** As a researcher, when I type a hyphenated spelling or paste odd characters, search answers.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-3.1 | A Source "Søby Kirke register"; query "Soby-Kirke" | The Source is found (today: no hit) |
| AC-3.2 | Query "Søby-Kirke" | Found, as today |
| AC-3.3 | A Source's ref `SRC-…` typed with its dash | That Source is first, as today |
| AC-3.4 | Queries `"smith\x00"`, `"a\x00b"`, `"\x00"`, `"a-"×250` | Each returns hits or none, never an error; `"smith\x00"` finds what `smith` finds |

## 3. Scope

| In | Covered by |
| --- | --- |
| H1: the snippet is cut from the original text between letters, found with the match's own fold | STEP-1, STEP-2; AC-1.1, AC-1.2, AC-1.3, AC-1.4 |
| One rule for cutting text between letters: the snippet, the query cut (`firstChars`) and the delete report's transcription line (`listedSnippet`) | STEP-1, STEP-2 |
| M2: a kind word stays text as well as a hint, held only where a word starts | STEP-5; AC-2.1, AC-2.2, AC-2.3, AC-2.4, AC-2.5 |
| L6 (the query part): a control character in a query breaks words like a space | STEP-3; AC-3.4 |
| Hyphen item: a dashed or slashed query word also matches as its parts, every time | STEP-4; AC-3.1, AC-3.2, AC-3.3 |
| The skill and the behavior contract say a kind word is also text | STEP-7 |

| Out | Home |
| --- | --- |
| Control characters in stored labels (L6, the rest) | [text input rules idea](../../../ideas/text-input-rules.md), which now names `tokenize` |
| Search kinds owning their columns | [search index follow-ups idea](../../../ideas/search-index-followups.md) |
| A plain query word read only at a word start ("smith" inside "Goldsmith") | Not planned: the matcher reads a word anywhere in a field's letters by design (`TestMatchFieldsJoinsWordBreaks`) |
| Highlighting the matched word in the snippet | Not planned: a chrome change no brief asks for |
| The stale "kind word" comment at `core/database/searchindex/searchindex.go:62` | Not planned here: a file this PR does not touch (Implementer rule 4) |

## 4. Current state

| Area | Where | Today |
| --- | --- | --- |
| Snippet | `core/search/registry.go` `snippetAround` | Finds a raw token in `strings.ToLower(value)` and cuts `value` at those byte offsets; cuts at `value[:maxLen]`. Invalid UTF-8 or a panic (`[83:71]`) on the audit's notes, and `proto.Marshal` in `api/ffi/handlers/search_catalog.go` `SearchCatalog` refuses the reply |
| Query keys | `core/search/registry.go` `queryTokens`, `newQueryTokens` | `raw` (only `snippetAround` reads it) and `keys []string`; a token with no key is dropped. Callers: `fts.go` `Search` (line 150), `search_test.go` lines 823, 854, 870, 889 |
| Field match | `core/search/registry.go` `matchFields`, `alternateMatch` | A key is held where the field's `TextKey` contains it, anywhere |
| Kind words | `core/search/registry.go` `readKindWords` (line 156), `kindWordMinPrefix`, the `KindSpec.Words` comment (line 71); `fts.go` `Search` line 91 | A kind word, or a start of one at least 4 letters, beside another word is removed from the text tokens; alone, `nil, tokens` |
| Tokens | `core/search/registry.go` `tokenize` | `strings.Fields`; a NUL stays inside a token and reaches FTS `MATCH`: `unterminated string` (probed at the base) |
| Hyphen | `core/search/fts.go` `matchTerm` | Offers a token's `RawTokens` parts only when one has a `searchindex.QueryPart` fold; "Soby-Kirke" gives `"soby-kirke"*`, a phrase no column holds (probed: 0 hits) |
| Rune cuts | `core/search/fts.go` `firstChars`; `core/database/deleteimpact/projectors.go` `listedSnippet` (used at line 206, tested in `release_test.go`) | Two rune cuts; `listedSnippet` can leave a combining mark apart from its letter |
| Fold | `core/valuecompare/text.go` `TextKey`, `joinedKey`; `words.go` `wordRune` ("the one per-rune rule for what a word is"), `appendFolded` | Nothing maps a key byte back to the original text or says where a word starts |
| Tests | `core/search/search_test.go` `TestTokenize`, `TestBuildMatchQueryAddsFoldedSpelling`, `TestMatchFieldsJoinsWordBreaks`, `TestMatchFieldsMeasuresCover`, `TestMatchFieldsNamesTheFirstDeclaredField`, `BenchmarkMatchFieldsSource`, `BenchmarkSearchCommonWord`; `handles_test.go` `TestHandleSearchReadsTheKindWord` (subtest "beside another word it is no text", line 437, holds M2), `TestDogfoodQueriesRank` | No test feeds a non-ASCII note to a snippet |
| Docs | `.agents/skills/add-searchable-kind/SKILL.md` lines 28 and 53; `docs/deployment-plan/archive/spike-3/omnibar-search.md` line 80 (the contract `searchable-kinds.mdc` names) | Say a kind word beside another word is not searched as text |

**Precedent.** S17-10 ([#1141](https://github.com/Jake-Robins-Studios/provenencia/pull/1141)) added kind words and their tests in `handles_test.go`: extend those subtests. S17-20 ([#1145](https://github.com/Jake-Robins-Studios/provenencia/pull/1145)) added `firstChars` and `TestSearchReadsTheFirstSixteenWords`: copy its table of queries. `core/locator/fuzz_test.go` `FuzzValidate`: copy its seed-then-fuzz shape.

## 5. Decisions

| ID | Decision | Why | Rejected |
| --- | --- | --- | --- |
| D-1 | `valuecompare.TextKeySpans` returns the text key with, per key byte, the offset of the rune it came from and whether it starts a word. It and `joinedKey` run one loop, and word starts come from `wordRune` (Codebase fit) | Working rule: the snippet uses the match's own fold; `wordRune` is the one rule for what a word is | A second fold or letter test in `core/search` — they drift; `strings.ToValidUTF8` in the handler — the rule forbids a repair |
| D-2 | A cut between letters never exceeds its count and never parts a mark (`unicode.Mn`) from its letter: an end cut moves back before the letter, a start cut forward past the marks. `valuecompare.FirstLetters` and `LastLetters` hold it; `firstChars` and `listedSnippet`'s cut use them | One cut rule for the three places that cut text | — |
| D-3 | Snippet: the match span is the key's text from its first rune to the end of its last rune and that rune's marks. Snippet = `LastLetters(before, 8)` + span + `FirstLetters(after, 24)`, then `FirstLetters(…, 48)`, so the end is cut first; an ellipsis (U+2026) marks each cut side. No key found → `FirstLetters(value, 48)` | Today's window, in characters; a span over 48 characters keeps its start | — |
| D-4 | `queryTokens.keys` is `[]queryKey{key, kindWord}`, in query order. `snippetAround` takes the first plain key found, else the first kind key found at a word start | A snippet centres on the name, not on "event" | Parallel `keys`/`kind` slices; priority by sort order |
| D-5 | `readKindWords` returns the named kinds and which tokens are kind words; every token stays text. Kind words alone → no named kind and no token marked | Working rule "A kind word is a hint, and it is still searched as text" (user, 2026-12-07); AC-2.5 | — |
| D-6 | A kind key is held by a field only at an occurrence whose first key byte starts a word (D-1); every occurrence is checked. A plain key keeps containment. `matchFields` and `alternateMatch` call one helper | Containment makes "org smith" list George Smith first (probed); the rule's "a record whose own text holds the word" means the word | Containment for kind words — that regression; word starts for every key — Out |
| D-7 | `matchFields` keys fields with `TextKey`, as today; it builds `TextKeySpans` for a field only when that field's key contains a kind key, once per field. *(Amended 2026-12-07, user: the snippet no longer reuses these spans; D-11)* | One keying path; spans cost only where a kind key appears | Spans for every field of every candidate |
| D-11 | *(Added 2026-12-07, user, from review PRF-1.)* `Search` ranks, then presents. Ranking (`matchFields`, `alternateMatch`'s field choice) builds no snippet: `matchFields` returns the matched field's name with the rank. After `sortHits` and the page cut, `Search` builds each page hit's snippet (`snippetAround` on its matched field, or `alternateMatch`'s line) from the hit's values. The key→text range and its marks are read through one `valuecompare` method on `KeySpans`, and `core/search` holds no mark test | A snippet is shown, never ranked; its cost is bounded by the page, whatever the note length or catalog size. Measured: a body-role candidate with a 10 KB note cost 1.70× and 5.4× the bytes when every candidate built its snippet | A non-allocating walk to the match for every candidate — a patch that still pays per candidate; storing offsets in the index — schema, 9× the text |
| D-8 | `tokenize` splits at `unicode.IsSpace` or `unicode.IsControl`, so a control character is dropped and breaks words | Every reader of tokens shares it (FTS, trigram, kind words) | Stripping in `sanitizeFTSToken` — the trigram pass and `readKindWords` keep the NUL |
| D-9 | `matchTerm` offers a token's parts when it has two or more parts or one folded part; a one-part unfolded token stays `"tok"` | Working rule "A hyphenated query word also matches as its parts" | — |
| D-10 | The H1 test drives `SearchCatalog` through `mustRPC`, one Source per note (`sourceFixture`, `CreateSource`, `AddSourceNote`) | `proto.Marshal` refused the reply | —  |

**Rules this plan bends.** `add-searchable-kind` lines 28 and 53 and `omnibar-search.md` line 80 ("not searched as text", "match no text") → contradicted by D-5 → the user's Batch 1 rule "A kind word is a hint, and it is still searched as text" (2026-12-07) → STEP-7 updates all three.

## 6. Design

### Codebase fit

Searched `core/` for `TextKey`, `joinedKey`, `firstChars`, `listedSnippet`, `IsLetter` and "offset": nothing maps a key back to its text or cuts between letters.

| New *(this PR adds)* | Kind | Closest existing | Why not reuse or extend it |
| --- | --- | --- | --- |
| `valuecompare.KeySpans{Key string; From []int; Start []bool}` *(new)* and `TextKeySpans(s string, level Relation, w WordRules) (KeySpans, bool)` *(new)*, `core/valuecompare/text.go` | type, func | `TextKey` | Extends its loop. `From[i]`: byte offset in `s` of the rune key byte `i` came from. `Start[i]`: `i` is the first key byte of a rune that opens the text or follows a rune `wordRune` marks as a break or drops; a mark is kept by `wordRune`, so it never makes a start |
| `joinedKeySpans` *(new, unexported)* | func | `joinedKey` | `joinedKey` becomes a call to it that records nothing |
| `valuecompare.FirstLetters(s string, n int) (string, bool)`, `LastLetters(s string, n int) (string, bool)` *(new)*, `core/valuecompare/words.go` | func | `search.firstChars`, `deleteimpact.listedSnippet` | Both move onto these (D-2); the bool says whether it cut |
| `queryKey{key string; kindWord bool}` *(new)* | type in `registry.go` | `queryTokens.keys []string` | D-4 |
| `heldAtWordStart(spans valuecompare.KeySpans, key string) bool` *(new)* | func in `registry.go` | `strings.Contains` in `matchFields` | D-6 |
| `core/search/fuzz_test.go` *(new)* `FuzzSnippetAround`; tests in §8 | tests | `core/locator/fuzz_test.go` | Same shape |

**Builds on.** The search registry and `rankKey` (unchanged); `valuecompare`'s fold and `wordRune`; `searchindex.QueryPart`.
**Deletes.** `queryTokens.raw`; `firstChars` (its caller moves to `FirstLetters`); `listedSnippet`'s `[]rune` cut (it keeps its whitespace collapse and ellipsis); the byte-offset body of `snippetAround`; the subtest "beside another word it is no text" (rewritten, T-5).
**Next adds.** A new kind's words need no change here.

### Reach

None — no new path into existing code. The omnibar gets more hits for a kind-word query (records holding the word), ranked by the same keys.

### Scale

At the map's Scale (16,000 persons; 3,000 Sources; notes of 10,000 characters), a query's candidates are every document FTS returns, all of them for a common word, as today. Per candidate: keying is unchanged (D-7); a field whose key contains a kind key adds one `TextKeySpans` pass with two slices (9 bytes per key byte); only the hits on the page build a snippet (D-11): one `TextKeySpans` pass over the matched field each, at most `limit` per query, whatever the catalog's size. A snippet is at most 48 characters whatever the note's length. Not this PR: every candidate's fields are still re-folded per keystroke, as at the base (≈178 µs per candidate with a 10 KB note). A kind word adds its term to the AND and OR FTS queries, as any second word does today. The cost is linear per candidate, so §8's benchmark ratios hold at Scale; STEP-6 records them.

### Edges

- **Assumptions.** `matchFields`' share, role, `repeat` and cover read keys in query order, unchanged (T-3 keeps `TestMatchFieldsMeasuresCover`'s numbers). `TextKeySpans`: `Key` equals `TextKey`'s, `len(From) == len(Start) == len(Key)`, each `From[i]` a rune start (T-4, T-2).
- **Neighbors.** Kind words: "eve" (3 letters) is only text; "even" is a hint and text; "events" is only text; "org" holds in "Orgreave", "example.org" and "d'Orgeval", not in "George" or after a fold's second byte ("Æorg" → "aeorg": no start at "org") (T-4, T-5, T-6). A query of kind words alone is unchanged (AC-2.5). The typo pass now also runs for kind words of 4 letters or more; such hits rank below word matches. Hyphen: "mary-ann" gains `"mary" AND "ann"`; a record holding both apart matches no key ("maryann") and ranks last; "rock-and-roll" quotes "and", a phrase, not an operator (T-7). A ref-shaped query takes the ref path (AC-3.3). Snippet: a value under 48 characters is whole; a match at the start or the end has one ellipsis; a key whose text span runs over 48 characters (letters joined across spaces) keeps its start (T-3).
- **Removed inputs.** None — no stored state; every result is computed per query.
- **Real data.** Kind-word starts that are names ("Even", "Pers", "Plac", "Orga") are now also text.
- **Untrusted size.** The query is cut to 512 characters and 16 words before any work, so a token yields at most 256 parts: `"a-"×250` returns no error at the base and stays a test row (T-9). A note's length is bounded by what the app stored; each pass over it is linear.

### Schema

None — no catalog change.

### Go core

| Package | Change |
| --- | --- |
| `core/valuecompare` | `KeySpans`, `TextKeySpans`, `joinedKeySpans`, `FirstLetters`, `LastLetters` (Codebase fit) |
| `core/search/registry.go` | `snippetAround(value string, keys []queryKey, spans *valuecompare.KeySpans, maxLen int) string` (D-3, D-4; `spans` nil → it builds them); `readKindWords(tokens []string) (named map[string]bool, kindWord []bool)` (D-5); `newQueryTokens(tokens []string, kindWord []bool) queryTokens`, `nil` = none; `matchFields`, `alternateMatch` (D-6, D-7); `tokenize` (D-8); the `KindSpec.Words` and `readKindWords` comments say the word is also text |
| `core/search/fts.go` | `Search`: `named, kindWord := readKindWords(tokens)`, every token goes to FTS, `newQueryTokens(tokens, kindWord)`, the query cut is `valuecompare.FirstLetters(…, maxQueryChars)`; `matchTerm` (D-9); `firstChars` goes |
| `core/database/deleteimpact/projectors.go` | `listedSnippet` cuts with `FirstLetters` |

### FFI

None — the reply's shape is unchanged; only a test is added in `api/ffi/handlers`.

### macOS

None — no Swift change.

### Strings

None — no copy changes.

## 7. Steps

**STEP-1 — Keys with offsets, and cuts between letters**
Files: `core/valuecompare/text.go`, `words.go`, `text_test.go`, `words_test.go`. Skill: `add-match-rule` (no knob, no numeric literal).
Do: first, on the base, run `CGO_ENABLED=1 go test -tags fts5 ./core/search -run '^$' -bench 'MatchFieldsSource|SearchCommonWord' -count 5` and keep the output for STEP-6. Then the `valuecompare` additions in Codebase fit; T-4, T-11.
Check: `CGO_ENABLED=1 go test -tags fts5 ./core/valuecompare` passes.

**STEP-2 — The snippet cut between letters**
Files: `core/search/registry.go`, `core/search/fts.go`, `core/search/search_test.go`, `core/search/fuzz_test.go` *(new)*, `core/database/deleteimpact/projectors.go`, `api/ffi/handlers/search_catalog_test.go`.
Do: `snippetAround` per D-3, D-4; `queryTokens` per D-4, `newQueryTokens` callers (§4) pass `nil`; `firstChars` and `listedSnippet` onto D-2's functions. T-1, T-2, T-3. Run `go test -tags fts5 -run '^$' -fuzz FuzzSnippetAround -fuzztime 5m ./core/search`; commit any crasher under `core/search/testdata/fuzz/FuzzSnippetAround/` *(new)* with its fix.
Check: `CGO_ENABLED=1 go test -tags fts5 ./core/search ./core/database/deleteimpact ./api/ffi/handlers` passes; `TestNoteSnippetIsValidUTF8` fails on the base and passes here.

**STEP-3 — Control characters in a query**
Files: `core/search/registry.go`, `core/search/search_test.go`.
Do: `tokenize` per D-8; T-8, T-9.
Check: `CGO_ENABLED=1 go test -tags fts5 ./core/search -run 'Tokenize|Hostile'` passes.

**STEP-4 — A hyphenated word as its parts**
Files: `core/search/fts.go`, `core/search/search_test.go`.
Do: `matchTerm` per D-9; T-7.
Check: `CGO_ENABLED=1 go test -tags fts5 ./core/search` passes, `TestExactRefIsTopHit` and `TestPrefixRefPromotesSource` included.

**STEP-5 — A kind word is also text**
Files: `core/search/registry.go`, `core/search/fts.go`, `core/search/handles_test.go`. Skill: `add-searchable-kind`.
Do: D-5, D-6, D-7; T-5, T-6.
Check: `CGO_ENABLED=1 go test -tags fts5 ./core/search` passes.

**STEP-6 — Cost**
Files: `core/search/search_test.go`.
Do: `BenchmarkMatchFieldsKindWord` (T-10), `BenchmarkSearchCommonWordInNotes` (T-12; its base is the same benchmark run on the base commit). Run the STEP-1 command again with `-bench 'MatchFieldsSource|SearchCommonWord|MatchFieldsKindWord'`; compare the median ns/op of the 5 runs; put both outputs in the PR body.
Check: the medians are inside the Stop conditions.

**STEP-7 — Docs and version**
Files: `.agents/skills/add-searchable-kind/SKILL.md` lines 28 and 53, and `docs/deployment-plan/archive/spike-3/omnibar-search.md` line 80: a kind word beside another word sorts its kind first and is also searched as text, held only where a word starts; `VERSION`, `core/version.go`, `MARKETING_VERSION` in `macos/Provenencia.xcodeproj/project.pbxproj` (0.75.0 → 0.75.1); `completed.md`; `deployment-plan.md` (map row); this plan (status).
Do: per the Definition of done.
Check: `python3 scripts/check-guidance-names.py` passes; links resolve.

Commits: one per behavior. The subject is one full imperative sentence that says what changed for the researcher, ending in a period, like the rest of `git log` ("Restore list scroll after the sort is applied."). No WIP commits.

## 8. Tests

| ID | Layer | File · test | Case: input → expected | Covers |
| --- | --- | --- | --- | --- |
| T-1 | Go | `api/ffi/handlers/search_catalog_test.go` `TestNoteSnippetIsValidUTF8` *(new)* | The three notes of AC-1.1 and AC-1.2; `SearchCatalog` for `quebec`, `Québec`, `zemblanity` → no error; `match_snippet` passes `utf8.ValidString`; the Québec note's reads "…, née à Québec en 1802"; the others hold "zemblanity" | AC-1.1, AC-1.2, D-10 |
| T-2 | Go | `core/search/fuzz_test.go` `FuzzSnippetAround` *(new)* | Seeds: the three notes and the decomposed "Québec"; for any valid-UTF-8 value and word: no panic; valid UTF-8; at most 48 characters besides the ellipses; never starts with a mark; when the value's key holds the word's key and that match's text span is at most 48 characters, the snippet's `TextKey` holds it | AC-1.2, AC-1.3, AC-1.4, D-3 |
| T-3 | Go | `core/search/search_test.go` `TestSnippetAround` *(new)* | The Québec note + `quebec` → "…, née à Québec en 1802"; a 10,000-character note, word at 5,000 → an ellipsis both sides, at most 48 characters; the decomposed "Québec" with the cut at its mark → mark kept with its "e"; word at the start → no leading ellipsis; no key → the first 48 characters + an ellipsis; `"a" + 60 spaces + "b"` with key `ab` → starts at "a", 48 characters; query `["event","robins"]` through `newQueryTokens` with kind `[true,false]` over "event register of the Robins family" → centred on "Robins"; `TestMatchFieldsMeasuresCover` rows unchanged | AC-1.3, AC-1.4, D-3, D-4 |
| T-4 | Go | `core/valuecompare/text_test.go` `TestTextKeySpans` *(new)* | "Québec" → key "quebec", From `[0,1,2,4,5,6]`, Start only at 0; "Straße" → "strasse", both "s" of "ß" From 4; "example.org" → Start at "e" and "o"; "d'Orgeval" → Start at "d" and "o"; "Æorg" → Start only at 0; decomposed "Québec" → no Start at "b"; each row: Key equals `TextKey`, three equal lengths | D-1, D-6 |
| T-5 | Go | `core/search/handles_test.go` `TestHandleSearchReadsTheKindWord` | Subtest renamed "beside another word it is also text": "Robins org" → organization, person, Orgreave; new subtests: "Even Hansen" → Even Hansen first; "Mary Place" → Mary Place first; "org smith" with George Smith and Ada Smith → organization first; the comment above the test and line 437's message say "also text" | AC-2.1, AC-2.2, AC-2.3, AC-2.4, AC-2.5, D-5, D-6 |
| T-6 | Go | `core/search/handles_test.go` `TestDogfoodQueriesRank` | Row "Robins org" gains "Homepage" last ("example.org" holds "org" at a word start) | D-6 |
| T-7 | Go | `core/search/search_test.go` `TestBuildMatchQueryAddsFoldedSpelling` | Rows: `soby-kirke` → `("soby-kirke"* OR ("soby" AND "kirke"*))`; `mary-ann` → `("mary-ann"* OR ("mary" AND "ann"*))`; `rock-and-roll` → `("rock-and-roll"* OR ("rock" AND "and" AND "roll"*))`; `soby` stays `"soby"*`; engine part: "Soby-Kirke" finds "Søby Kirke register", and its ref typed with the dash lists it first | AC-3.1, AC-3.2, AC-3.3, D-9 |
| T-8 | Go | `core/search/search_test.go` `TestTokenize` | `"smith\x00"` → `[smith]`; `"a\x00b"` → `[a b]`; `"\x00"` → `nil` | AC-3.4, D-8 |
| T-9 | Go | `core/search/search_test.go` `TestSearchSurvivesHostileQueries` *(new)* | `"smith\x00"`, `"\x00"`, `"a\x00b"`, `"\""`, `"*"`, `"a-"×250`, `"rock-and-roll"`, `"SRC-\x00"` over a catalog with one Source "Smith" → no error; `"smith\x00"` finds it | AC-3.4 |
| T-10 | Go | `core/search/search_test.go` `BenchmarkMatchFieldsKindWord` *(new)* | `BenchmarkMatchFieldsSource`'s values with notes of 10,000 characters; sub-benchmarks "plain" (`robins`) and "kind word" (`robins`, `event`) | D-7 |
| T-12 | Go | `core/search/search_test.go` `BenchmarkSearchCommonWordInNotes` *(new)* | `BenchmarkSearchCommonWord`'s shape, 1,000 and 3,000 Sources whose titles do not hold the word and whose 10,000-character notes do, query `robins` | D-11 |
| T-13 | Go | `core/search/search_test.go` `TestSnippetOnlyForThePage` *(new)* | 30 Sources whose notes hold the word, `Limit` 5 → 5 hits, each with its snippet; the order equals the order with no limit cut to 5 | D-11 |
| T-11 | Go | `core/valuecompare/words_test.go` `TestFirstLetters` *(new)*; `core/database/deleteimpact/release_test.go` `listedSnippet` cases | "abcdef", 3 → "abc", true; "ab", 3 → "ab", false; "Que" + U+0301 + "bec", 3 → "Qu", true (the cut would part the mark from its "e", so it moves before the "e"); `LastLetters` mirror rows; `listedSnippet`'s existing cases unchanged | D-2 |

Must stay green: everything `scripts/check-pr.sh` runs. Most likely to break: `core/search` ranking tests (`TestDogfoodQueriesRank`, `TestHandleSearch*`), `TestSearchReadsTheFirstSixteenWords`, `api/ffi/handlers/search_catalog_test.go`, `deleteimpact`'s delete-report tests.

## 9. Definition of done

```
- [ ] Every AC in §2 is true: test name or manual check line for each
- [ ] Every T-# in §8 exists and passes
- [ ] FuzzSnippetAround ran 5 minutes; any crasher is committed with its fix (STEP-2)
- [ ] scripts/check-pr.sh prints check-pr: PASS (gofmt, go vet, go test, Xcode tests with no Swift warning, catalog and plan-doc checks)
- [ ] No Out line was implemented; no code outside §4 / §6 was refactored
- [ ] New user-facing copy is in L10n + Localizable.xcstrings — none in this PR
- [ ] Sweep: `queryTokens.raw`, `firstChars`, "not searched as text" and "match no text" rg'd across `.agents/`, `.cursor/rules/`, `docs/` (recursive) and `core/search` with no stale hit; `scripts/check-guidance-names.py` passes (check-pr runs it)
- [ ] Every row of **Rules this plan bends** has the user's answer, and its rule is updated (STEP-7)
- [ ] UI matches the brief inventory — no brief; no Swift change
- [ ] Version bump 0.75.0 → 0.75.1 (VERSION, core/version.go, MARKETING_VERSION together)
- [ ] This plan: Status → Landed in #N (date); a Landed note lists every difference from the plan
- [ ] deployment-plan.md: map row status; completed.md: one short paragraph of what shipped
- [ ] Brief moved to design/archive/ — none (not gated)
- [ ] Domain doc: omnibar-search.md line 80 (STEP-7)
- [ ] PR description: what shipped, AC evidence, deviations, the STEP-6 benchmark medians, manual check
```

## 10. Manual check

1. Open a project. Create a Source "Søby Kirke register" and add a note: "Registres paroissial: sépulture d'Hélène Côté, née à Québec en 1802". In the omnibar type `quebec`: the Source is listed with the snippet "…, née à Québec en 1802" (AC-1.1). Type `Québec`: the same. Type `Soby-Kirke`: the Source is listed (AC-3.1).
2. With persons "Even Hansen" and "Ada Hansen" in the project (promote them from an Evidence graph), type "Even Hansen": Even Hansen is first (AC-2.1). With "Mary Place" and "Mary Smith", type "Mary Place": Mary Place is first (AC-2.2).
3. With an organization "Smith" and a person "George Smith", type "org smith": the organization is first (AC-2.3).
4. Type a Source's ref with its dash: that Source is first (AC-3.3).

## 11. Risks and stop conditions

| Risk | Mitigation |
| --- | --- |
| More rows for a kind-word or hyphenated query | Ranked by the same keys (Edges); T-5, T-6 and T-7 pin the order |

**Stop and report if:**

- `TextKeySpans`'s key differs from `TextKey`'s for any T-4 row or fuzz input.
- Median ns/op: `BenchmarkSearchCommonWord/4000` over 1.25× its STEP-1 base, `BenchmarkMatchFieldsSource` over 1.5× its base (D-11 removes the snippet from ranking; the user's 2× of 2026-12-07 is withdrawn), T-12 over 1.25× its base, or T-10's "kind word" over 2× its "plain".
- An existing ranking test other than T-5 and T-6's named subtests and rows changes order.
- A query other than those in T-9 still returns an FTS syntax error after STEP-3 and STEP-4.
- A `listedSnippet` caller's expected text changes for a value with no combining mark.

## 12. Open questions

None.

## 13. PR

**Title:** S20-01 — Search survives accents and keeps name words
**Body:** objective in one sentence; what shipped against each US; AC evidence; deviations from the plan; the STEP-6 benchmark medians; manual check; `Plan: docs/deployment-plan/spike-20/prs/S20-01-search-accents-name-words.md`.
