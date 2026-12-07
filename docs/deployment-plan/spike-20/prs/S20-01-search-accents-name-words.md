# S20-01 — Search survives accents and keeps name words

**Status:** Draft
**Spike / slice:** Spike 20 · Slice 1 — Search and web addresses
**Map row:** [`../deployment-plan.md`](../deployment-plan.md#pr-map)
**Brief:** — (no chrome change: the omnibar's rows draw what they draw today; only which rows come back, their order and the snippet's words change)
**Board:** —
**Depends on:** —
**Blocks:** —
**Branch:** `s20-01-search-accents-name-words`
**Version bump:** patch — a bugfix to a shipped feature ([`docs/versioning.md`](../../../versioning.md))
**Skills to load:** [`add-searchable-kind`](../../../../.agents/skills/add-searchable-kind/SKILL.md), [`add-match-rule`](../../../../.agents/skills/add-match-rule/SKILL.md) (for the one `valuecompare` addition), [`add-ffi-handler`](../../../../.agents/skills/add-ffi-handler/SKILL.md) (for the `runRPC`/`mustRPC` test only)
**Rules that bind:** `.cursor/rules/go-tests.mdc`, `.cursor/rules/match-rules.mdc`, `.cursor/rules/searchable-kinds.mdc`
**Context:** [audit H1, M2, L6](../app-audit.md#h1--search-fails-on-a-note-with-accented-letters); working rules (Batch 1): "A snippet is cut from the original text, between letters", "A kind word is a hint, and it is still searched as text", "A hyphenated query word also matches as its parts"; the map's [S20-01 scope entry](../deployment-plan.md#s20-01--search-survives-accents-and-keeps-name-words)
**Planned:** 2026-12-07 against `main` @ `9a8edb6`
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

The omnibar stops failing on accented notes and stops dropping name words. A Source whose note holds "Québec" is found by `quebec` with a snippet that reads as text, where today every search that reaches the note returns an error. "Even Hansen" and "Mary Place" find the person of that name first, where today "even" and "place" are read only as kind words. "Soby-Kirke" finds "Søby Kirke register", and a pasted NUL no longer returns SQLite's error.

**Why now.** Audit items H1, M2 and L6 (in part), and the hyphen item from the ideas folder, all in `core/search`; the user asked for items that share files to be one PR (2026-12-07).

**What stays.** Ranking keys and their order (`rankKey.less`); a kind word still sorts its kind first; a ref-shaped query still takes the ref fast path; the index, its projection and its columns; no FFI or Swift change.

## 2. User stories

**US-1.** As a researcher, when a note holds accented or unusual letters, I search and get results with a readable snippet, so that one note never breaks search.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-1.1 | A Source note "Registres paroissial: sépulture d'Hélène Côté, née à Québec en 1802"; query `quebec`, then `Québec` | `SearchCatalog` replies; the Source's snippet is valid UTF-8 and holds "Québec" |
| AC-1.2 | Notes `"İ"×12 + " zemblanity"` and `"Ⱥ"×30 + " zemblanity"`; query `zemblanity` | A reply, no panic; each snippet is valid UTF-8 and holds "zemblanity" |
| AC-1.3 | A note of 10,000 characters with the word near the middle | The snippet holds at most 48 characters of the note, with "…" on each side that was cut |
| AC-1.4 | A note written with a decomposed accent, `"Québec"`, cut near the accent | The cut never leaves U+0301 apart from its "e" |

**US-2.** As a researcher, when a name I type is or starts like a kind word, I still find that person first.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-2.1 | Persons "Even Hansen" and "Ada Hansen"; query "Even Hansen" | Even Hansen is first, Ada Hansen after |
| AC-2.2 | Persons "Mary Place" and "Mary Smith"; query "Mary Place" | Mary Place is first, Mary Smith after |
| AC-2.3 | Organization "Smith", persons "George Smith" and "Ada Smith"; query "org smith" | The organization is first; "org" inside "George" holds nothing |
| AC-2.4 | Organization "Robins", person "Robins", place "Orgreave"; query "Robins org" | Organization, person, Orgreave, in that order |
| AC-2.5 | The query "organization" alone | Names no kind; searched as text only, as today |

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
| H1: the snippet is cut from the original text between letters, found with the match's own fold | STEP-1, STEP-2; AC-1.1–1.4 |
| M2: a kind word stays text as well as a hint, held only where a word starts | STEP-5; AC-2.1–2.5 |
| L6 (the query part): a control character in a query breaks words like a space | STEP-3; AC-3.4 |
| Hyphen item: a dashed or slashed query word also matches as its parts, every time | STEP-4; AC-3.1–3.3 |
| `add-searchable-kind` lines 28 and 52 say a kind word is also text | STEP-7 |

| Out | Home |
| --- | --- |
| Control characters in stored labels (L6, the rest) | [text input rules idea](../../../ideas/text-input-rules.md) |
| Search kinds owning their columns | [search index follow-ups idea](../../../ideas/search-index-followups.md) |
| A plain query word read only at a word start ("smith" inside "Goldsmith") | Not planned: the matcher reads a word anywhere in a field's letters by design (`TestMatchFieldsJoinsWordBreaks`) |
| Highlighting the matched word in the snippet | Not planned: a chrome change no brief asks for |

## 4. Current state

| Area | Where | Today |
| --- | --- | --- |
| Snippet | `core/search/registry.go` `snippetAround` | Finds a raw token in `strings.ToLower(value)` and cuts `value` at those byte offsets; cuts at `value[:maxLen]`. Invalid UTF-8 or a panic (`[83:71]`) on the audit's notes, and `proto.Marshal` in `api/ffi/handlers/search_catalog.go` `SearchCatalog` refuses the reply |
| Query keys | `core/search/registry.go` `queryTokens`, `newQueryTokens` | Holds `raw` (only `snippetAround` reads it) and `keys` (`valuecompare.TextKey` at `Equivalent`) |
| Field match | `core/search/registry.go` `matchFields`, `alternateMatch` | A key is held where the field's `TextKey` contains it, anywhere |
| Kind words | `core/search/registry.go` `readKindWords`, `kindWordMinPrefix`, `KindSpec.Words` comment; `fts.go` `Search` line 91 | A kind word, or a start of one at least 4 letters, beside another word is removed from the text tokens |
| Tokens | `core/search/registry.go` `tokenize` | `strings.Fields`; a NUL stays inside a token and reaches FTS `MATCH`: `unterminated string` (probed at the base) |
| Hyphen | `core/search/fts.go` `matchTerm` | Offers a token's `RawTokens` parts only when one has a `searchindex.QueryPart` fold; "Soby-Kirke" gives `"soby-kirke"*`, a phrase no column holds (probed: 0 hits) |
| Fold | `core/valuecompare/text.go` `TextKey`, `joinedKey`; `words.go` `wordRune`, `appendFolded` | The fold matching uses; nothing maps a key byte back to the original text |
| Cut precedent | `core/search/fts.go` `firstChars` | Cuts at a rune boundary |
| Tests | `core/search/search_test.go` `TestTokenize`, `TestBuildMatchQueryAddsFoldedSpelling`, `TestMatchFieldsMeasuresCover` (calls `newQueryTokens`), `BenchmarkMatchFieldsSource`, `BenchmarkSearchCommonWord`; `handles_test.go` `TestHandleSearchReadsTheKindWord` (subtest "beside another word it is no text" holds M2), `TestDogfoodQueriesRank`; `api/ffi/handlers/search_catalog_test.go` | No test feeds a non-ASCII note to a snippet |
| Docs | `.agents/skills/add-searchable-kind/SKILL.md` lines 28, 52 | Say a kind word beside another word is not searched as text |

**Precedent.** S17-10 ([#1141](https://github.com/Jake-Robins-Studios/provenencia/pull/1141)) added kind words and their tests in `handles_test.go`: extend those subtests. S17-20 ([#1145](https://github.com/Jake-Robins-Studios/provenencia/pull/1145)) added `firstChars` and `TestSearchReadsTheFirstSixteenWords`: copy its rune-boundary cut and its table-of-queries test. `core/locator/fuzz_test.go` `FuzzValidate`: copy its seed-then-fuzz shape.

## 5. Decisions

| ID | Decision | Why | Rejected |
| --- | --- | --- | --- |
| D-1 | `valuecompare.TextKeySpans` returns a text key and, for each key byte, the byte offset in `s` of the rune it came from. It and `joinedKey` run one loop, so the key equals `TextKey`'s | Working rule: the snippet uses the match's own fold, in `valuecompare` | A second fold in `core/search` — two folds drift; `strings.ToValidUTF8` in the handler — the rule forbids a repair |
| D-2 | A snippet window is 8 characters before the match and 24 after, at most 48 characters of text, an ellipsis (U+2026) on each cut side; no key found → `firstChars(value, 48)`, with the ellipsis if cut. A cut moves back to the letter a combining mark (`unicode.Mn`) belongs to, and forward past marks at the end | Today's numbers, read in characters instead of bytes | Bytes — the bug |
| D-3 | `newQueryTokens(tokens, kind []bool)` keeps plain keys before kind-word keys; `snippetAround(value, q.keys, 48)` takes the first that is found | A snippet centres on the name, not on "event" | A separate snippet key list — order already says it; nothing in `matchFields` reads key order |
| D-4 | `readKindWords` returns the named kinds and which tokens are kind words; every token stays text. A query of kind words alone names no kind, as today | Working rule "A kind word is a hint, and it is still searched as text" (user, 2026-12-07) | — |
| D-5 | A kind-word key is held by a field only where it starts a word: its first key byte comes from a rune that opens the text or follows a rune that is not a letter or digit. A plain key keeps containment. `matchFields` and `alternateMatch` use one helper | Containment makes "org smith" list George Smith first (probed); "a record whose own text holds the word" means the word | Containment for kind words — that regression; word starts for every key — Out |
| D-6 | When the query holds a kind word, `matchFields` keys every field with `TextKeySpans` in place of `TextKey` | One pass per field, as today | A second pass for the word-start check |
| D-7 | `tokenize` splits at `unicode.IsSpace` or `unicode.IsControl`, so a control character is dropped and breaks words | One place every reader of tokens shares (FTS, trigram, kind words) | Stripping in `sanitizeFTSToken` — the trigram pass and `readKindWords` keep the NUL |
| D-8 | `matchTerm` offers a token's parts when it has two or more parts or one folded part; a one-part unfolded token stays `"tok"` | Working rule "A hyphenated query word also matches as its parts" | — |
| D-9 | The H1 test drives `SearchCatalog` through `mustRPC`: the failure was `proto.Marshal` refusing the reply | The audit's failing test | A `core/search` test alone — misses the reply |

**Rules this plan bends.** `add-searchable-kind` lines 28 and 52 ("not searched as text", "match no text") → contradicted by D-4 → the user's Batch 1 rule "A kind word is a hint, and it is still searched as text" (2026-12-07) → STEP-7 updates both lines.

## 6. Design

### Codebase fit

Searched: `TextKey`, `joinedKey`, `firstChars`, `HasPrefix` and "offset" across `core/valuecompare`, `core/search`, `core/database/searchindex`; no code maps a folded key back to its text.

| New *(this PR adds)* | Kind | Closest existing | Why not reuse or extend it |
| --- | --- | --- | --- |
| `valuecompare.TextKeySpans(s string, level Relation, w WordRules) (key string, from []int, ok bool)` *(new)* | func | `TextKey` | `TextKey` drops where each key byte came from; this extends its loop (D-1) |
| `joinedKeySpans` *(new, unexported)* | func | `joinedKey` | `joinedKey` becomes a call to it with no offsets, so one loop serves both |
| `queryTokens.kind []bool` *(new field)* | field | `queryTokens.raw` (removed) | Marks kind-word keys (D-3, D-5) |
| `heldAtWordStart(value, fieldKey string, from []int, key string) bool` *(new)* | func in `registry.go` | `strings.Contains` in `matchFields` | Containment ignores word starts (D-5) |
| `FuzzSnippetAround` *(new)* in `core/search/fuzz_test.go` *(new)* | test | `core/locator/fuzz_test.go` | Same shape |
| `TestSnippetAround` *(new)*, `TestSearchSurvivesHostileQueries` *(new)* in `search_test.go`; `TestTextKeySpans` *(new)* in `core/valuecompare/text_test.go`; `TestNoteSnippetIsValidUTF8` *(new)* in `api/ffi/handlers/search_catalog_test.go`; `BenchmarkMatchFieldsKindWord` *(new)* in `search_test.go` | tests | §8 | — |

**Builds on.** The search registry and `rankKey` (unchanged); `valuecompare`'s fold; `searchindex.QueryPart`.
**Deletes.** `queryTokens.raw`; the byte-offset body of `snippetAround`; the subtest "beside another word it is no text" (rewritten, T-5).
**Next adds.** A highlight of the match in the snippet can read `TextKeySpans` offsets; a new kind's words need no change here.

### Reach

None — no new path into existing code. The omnibar gets more hits for a kind-word query (records holding the word), ranked by the same keys.

### Scale

At the map's Scale (16,000 persons; 3,000 Sources; notes of 10,000 characters), a query's candidates are every document FTS returns (all of them for a common word, as today). Per candidate: D-6 replaces one pass with one pass plus an offsets slice (8 bytes per key byte) when a kind word is present; a body-role hit adds one `TextKeySpans` pass over its one snippet field, where today it lower-cases that field. A snippet costs at most 48 characters of output whatever the note's length. FTS: a kind word adds its term to the AND and OR queries, as any second word does today. The per-candidate cost is linear, so the ratio in §8's benchmarks holds at Scale; STEP-6 records it.

### Edges

- **Assumptions.** `matchFields` assumes `q.keys` are `Equivalent` keys and that key order does not matter (share, role, `repeat` and cover are order-free): D-3 reorders and T-3 holds the numbers of `TestMatchFieldsMeasuresCover`. `snippetAround` assumes the match lies in `value`: with `TextKeySpans`, `from[i]` is a rune start in `value`, and the end is the end of the rune of the key's last byte (T-4). `len(from) == len(key)` (T-4).
- **Neighbors.** Kind words: "eve" (3 letters) is only text; "even" is a hint and text; "events" is only text (no kind word starts with it); "org" holds in "Orgreave" and "example.org", not in "George" (T-5, T-6); a query of kind words alone is unchanged (AC-2.5). The typo pass now also runs for kind words of 4 or more letters; such hits rank below word matches (`rankKey`). Hyphen: "mary-ann" gains `"mary" AND "ann"`; a record holding both apart is retrieved but matches no key ("maryann"), so it ranks last; "rock-and-roll" quotes "and", which FTS reads as a phrase, not an operator (T-7). A ref-shaped query takes the ref path and never reaches `matchTerm` (AC-3.3). Snippet: a value shorter than 48 characters is whole; a match at the start or the end has the ellipsis on one side only (T-3).
- **Removed inputs.** None — no stored state; every result is computed per query.
- **Real data.** The kind words are `person`, `people`, `event`, `place`, `organization`, `org`; the 4-letter starts that are common names are "Even" (event), "Pers"/"Peop" (person, people), "Plac", "Orga". Each is now also text.
- **Untrusted size.** The query is cut to 512 characters and 16 words before any work (`firstChars`, `tokenize`), so a token yields at most 256 parts: `"a-"×250` returns no error at the base and stays a test row (T-9). A note's length is bounded by what the app stored; the snippet pass is linear in it.

### Schema

None — no catalog change.

### Go core

| Package | Change |
| --- | --- |
| `core/valuecompare` | `TextKeySpans` *(new)*; `joinedKey` calls `joinedKeySpans` *(new)* (D-1) |
| `core/search/registry.go` | `snippetAround(value string, keys []string, maxLen int) string` (D-2, D-3); `readKindWords(tokens []string) (named map[string]bool, kind []bool)` (D-4); `newQueryTokens(tokens []string, kind []bool) queryTokens` — `nil` means no kind word; `matchFields`, `alternateMatch` through `heldAtWordStart` for kind keys (D-5, D-6); `tokenize` (D-7); the `KindSpec.Words` and `readKindWords` comments say the word is also text |
| `core/search/fts.go` | `Search`: `named, kind := readKindWords(tokens)`, every token goes to FTS and `newQueryTokens(tokens, kind)`; `matchTerm` (D-8) |

### FFI

None — the reply's shape is unchanged; only a test is added in `api/ffi/handlers`.

### macOS

None — no Swift change.

### Strings

None — no copy changes.

## 7. Steps

**STEP-1 — Keys with offsets**
Files: `core/valuecompare/text.go`, `core/valuecompare/text_test.go`. Skill: `add-match-rule` (no knob, no numeric literal).
Do: `TextKeySpans` and `joinedKeySpans` per D-1; T-4. First, on the base, run `CGO_ENABLED=1 go test -tags fts5 ./core/search -run XXX -bench 'MatchFieldsSource|SearchCommonWord' -count 5` and keep the output for STEP-6.
Check: `CGO_ENABLED=1 go test -tags fts5 ./core/valuecompare` passes.

**STEP-2 — The snippet cut between letters**
Files: `core/search/registry.go`, `core/search/search_test.go`, `core/search/fuzz_test.go` *(new)*, `api/ffi/handlers/search_catalog_test.go`.
Do: `snippetAround` per D-2 over `TextKeySpans`; `queryTokens` loses `raw` and gains `kind` (D-3); callers of `newQueryTokens` pass `nil`. T-1, T-2, T-3.
Check: `CGO_ENABLED=1 go test -tags fts5 ./core/search ./api/ffi/handlers` passes; `TestNoteSnippetIsValidUTF8` fails on the base and passes here.

**STEP-3 — Control characters in a query**
Files: `core/search/registry.go`, `core/search/search_test.go`.
Do: `tokenize` per D-7; T-8, T-9.
Check: `CGO_ENABLED=1 go test -tags fts5 ./core/search -run 'Tokenize|Hostile'` passes.

**STEP-4 — A hyphenated word as its parts**
Files: `core/search/fts.go`, `core/search/search_test.go`.
Do: `matchTerm` per D-8; T-7.
Check: `CGO_ENABLED=1 go test -tags fts5 ./core/search` passes, `TestExactRefIsTopHit` and `TestPrefixRefPromotesSource` included.

**STEP-5 — A kind word is also text**
Files: `core/search/registry.go`, `core/search/fts.go`, `core/search/handles_test.go`. Skill: `add-searchable-kind`.
Do: D-4, D-5, D-6; T-5, T-6.
Check: `CGO_ENABLED=1 go test -tags fts5 ./core/search` passes.

**STEP-6 — Cost**
Files: `core/search/search_test.go`.
Do: `BenchmarkMatchFieldsKindWord` (T-10). Run the STEP-1 command again plus `-bench MatchFieldsKindWord`; put both outputs in the PR body.
Check: the numbers are inside the Stop conditions.

**STEP-7 — Docs and version**
Files: `.agents/skills/add-searchable-kind/SKILL.md` (lines 28, 52: a kind word beside another word sorts its kind first and is also searched as text, held only at a word start); `VERSION`, `core/version.go`, `MARKETING_VERSION` (0.75.0 → 0.75.1); `completed.md`; `deployment-plan.md` (map row); this plan (status).
Do: per the Definition of done.
Check: `python3 scripts/check-guidance-names.py` passes; links resolve.

Commits: one per behavior. The subject is one full imperative sentence that says what changed for the researcher, ending in a period, like the rest of `git log` ("Restore list scroll after the sort is applied."). No WIP commits.

## 8. Tests

| ID | Layer | File · test | Case: input → expected | Covers |
| --- | --- | --- | --- | --- |
| T-1 | Go | `api/ffi/handlers/search_catalog_test.go` `TestNoteSnippetIsValidUTF8` *(new)* | Table of the three notes in AC-1.1/1.2, each added with `AddSourceNote`; `SearchCatalog` for `quebec`, `Québec`, `zemblanity` → no error; the Source's `match_snippet` passes `utf8.ValidString` and holds "Québec" / "zemblanity" | AC-1.1, AC-1.2, D-9 |
| T-2 | Go | `core/search/fuzz_test.go` `FuzzSnippetAround` *(new)* | Seeds: the three notes and `"Québec"`; for any valid-UTF-8 value and query word: no panic, valid UTF-8, at most 48 characters besides the two "…", and the snippet's `TextKey` holds the word's key whenever the value's does | AC-1.2, AC-1.3, D-2 |
| T-3 | Go | `core/search/search_test.go` `TestSnippetAround` *(new)* | "née à Québec en 1802" + `quebec` → holds "Québec"; a 10,000-character note with the word at 5,000 → "…" both sides, 48 characters; `"Québec"` cut at the mark → the mark stays with its "e"; word at the start → no leading "…"; no key → `firstChars` + "…"; keys `["robins","event"]` (kind `[false,true]`) over "event register of the Robins" → centred on "Robins"; `TestMatchFieldsMeasuresCover` rows unchanged | AC-1.3, AC-1.4, D-2, D-3 |
| T-4 | Go | `core/valuecompare/text_test.go` `TestTextKeySpans` *(new)* | "Québec" → key "quebec", from `[0,1,2,4,5,6]`; "Straße" → "strasse", both "s" of "ß" from 4; "d'Orgeval" → "dorgeval"; for each row, key equals `TextKey` and `len(from) == len(key)` | D-1 |
| T-5 | Go | `core/search/handles_test.go` `TestHandleSearchReadsTheKindWord` | Subtest renamed "beside another word it is also text": "Robins org" → organization, person, Orgreave; new subtests: "Even Hansen" → Even Hansen first; "Mary Place" → Mary Place first; "org smith" with George Smith and Ada Smith → organization first; other subtests unchanged | AC-2.1, AC-2.2, AC-2.3, AC-2.4, AC-2.5, D-4, D-5 |
| T-6 | Go | `core/search/handles_test.go` `TestDogfoodQueriesRank` | Row "Robins org" gains "Homepage" last ("example.org" holds "org" at a word start) | D-5 |
| T-7 | Go | `core/search/search_test.go` `TestBuildMatchQueryAddsFoldedSpelling` | Rows: `soby-kirke` → `("soby-kirke"* OR ("soby" AND "kirke"*))`; `mary-ann` → `("mary-ann"* OR ("mary" AND "ann"*))`; `soby` stays `"soby"*`; engine part: "Soby-Kirke" finds "Søby Kirke register", and its ref typed with the dash lists it first | AC-3.1, AC-3.2, AC-3.3, D-8 |
| T-8 | Go | `core/search/search_test.go` `TestTokenize` | `"smith\x00"` → `[smith]`; `"a\x00b"` → `[a b]`; `"\x00"` → `nil` | AC-3.4, D-7 |
| T-9 | Go | `core/search/search_test.go` `TestSearchSurvivesHostileQueries` *(new)* | `"smith\x00"`, `"\x00"`, `"a\x00b"`, `"\""`, `"*"`, `"a-"×250`, `"SRC-\x00"` over a catalog with one Source "Smith" → no error; `"smith\x00"` finds it | AC-3.4 |
| T-10 | Go | `core/search/search_test.go` `BenchmarkMatchFieldsKindWord` *(new)* | `BenchmarkMatchFieldsSource`'s values with notes of 10,000 characters; sub-benchmarks "plain" (`robins`) and "kind word" (`robins`, `event`) | D-6 |

Must stay green: everything `scripts/check-pr.sh` runs. Most likely to break: `core/search` ranking tests (`TestDogfoodQueriesRank`, `TestHandleSearch*`) and `api/ffi/handlers/search_catalog_test.go`.

## 9. Definition of done

```
- [ ] Every AC in §2 is true: test name or manual check line for each
- [ ] Every T-# in §8 exists and passes
- [ ] scripts/check-pr.sh prints check-pr: PASS (gofmt, go vet, go test, Xcode tests with no Swift warning, catalog and plan-doc checks)
- [ ] No Out line was implemented; no code outside §4 / §6 was refactored
- [ ] New user-facing copy is in L10n + Localizable.xcstrings; no stale strings left — none in this PR
- [ ] Sweep: `queryTokens.raw` and "not searched as text" / "match no text" rg'd across `.agents/`, `.cursor/rules/`, `docs/*.md`, `core/search` comments with no stale hit; `scripts/check-guidance-names.py` passes (check-pr runs it)
- [ ] Every row of **Rules this plan bends** has the user's answer, and its rule is updated (STEP-7)
- [ ] UI matches the brief inventory — no brief; no Swift change
- [ ] Version bump 0.75.0 → 0.75.1 (VERSION, core/version.go, MARKETING_VERSION together)
- [ ] This plan: Status → Landed in #N (date); a Landed note lists every difference from the plan
- [ ] deployment-plan.md: map row status; completed.md: one short paragraph of what shipped
- [ ] Brief moved to design/archive/ — none (not gated)
- [ ] Domain doc updated if a rule in docs/*.md changed — none: no docs/*.md states the kind-word or snippet rule
- [ ] PR description: what shipped, AC evidence, deviations, the STEP-6 benchmark numbers, manual check
```

## 10. Manual check

1. Open a project. Create a Source "Søby Kirke register" and add a note: "Registres paroissial: sépulture d'Hélène Côté, née à Québec en 1802". In the omnibar type `quebec`: the Source is listed with a snippet that reads "…d'Hélène Côté, née à Québec en 1802". Type `Québec`: the same. Type `Soby-Kirke`: the Source is listed (AC-3.1).
2. With persons "Even Hansen" and "Ada Hansen" in the project (promote them from an Evidence graph), type "Even Hansen": Even Hansen is first. With "Mary Place" and "Mary Smith", type "Mary Place": Mary Place is first.
3. With an organization "Smith" and a person "George Smith", type "org smith": the organization is first.
4. Type a Source's ref with its dash: that Source is first (AC-3.3).

## 11. Risks and stop conditions

| Risk | Mitigation |
| --- | --- |
| A kind-word query returns more rows | They rank by share and role as any word does; T-5 and T-6 pin the order |
| Hyphen parts retrieve records holding the parts apart | They hold no key and rank last (Edges) |

**Stop and report if:**

- `TextKeySpans`'s key differs from `TextKey`'s for any T-4 row or fuzz input.
- `BenchmarkSearchCommonWord/4000` is slower than 1.25× its STEP-1 base time, or `BenchmarkMatchFieldsSource` slower than 1.5× its base, or the "kind word" sub-benchmark of T-10 slower than 2× its "plain" one.
- An existing ranking test other than T-5 and T-6's named subtests and rows changes order.
- A query other than those in T-9 still returns an FTS syntax error after STEP-3 and STEP-4.

## 12. Open questions

None.

## 13. PR

**Title:** S20-01 — Search survives accents and keeps name words
**Body:** objective in one sentence; what shipped against each US; AC evidence; deviations from the plan; the STEP-6 benchmark numbers; manual check; `Plan: docs/deployment-plan/spike-20/prs/S20-01-search-accents-name-words.md`.
