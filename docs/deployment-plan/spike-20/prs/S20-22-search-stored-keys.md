# S20-22 — Search reads stored keys, not every candidate's text

**Status:** Draft
**Spike / slice:** Spike 20 · Slice 1 — Search and web addresses
**Map row:** [`../deployment-plan.md`](../deployment-plan.md#pr-map)
**Brief:** — (no chrome change: the omnibar shows the same hits in the same order with the same snippets; only how fast they come back changes)
**Board:** —
**Depends on:** S20-01 (landed [#1195](https://github.com/Jake-Robins-Studios/provenencia/pull/1195))
**Blocks:** —
**Branch:** `s20-22-search-stored-keys`
**Version bump:** minor — an additive catalog format step ([`docs/versioning.md`](../../../versioning.md): "additive schema can be MINOR")
**Skills to load:** [`add-catalog-migration`](../../../../.agents/skills/add-catalog-migration/SKILL.md), [`add-searchable-kind`](../../../../.agents/skills/add-searchable-kind/SKILL.md)
**Rules that bind:** `.cursor/rules/catalog-migrations.mdc`, `.cursor/rules/searchable-kinds.mdc`, `.cursor/rules/go-tests.mdc`, `.cursor/rules/versioning.mdc`
**Context:** the map's [S20-22 scope entry](../deployment-plan.md#s20-22--search-reads-stored-keys-not-every-candidates-text); [S20-01's plan](S20-01-search-accents-name-words.md) (D-7, D-11, its Landed note) and [ship log](S20-01-search-accents-name-words.ship.md) (PRF-1, the follow-up); spike-wide rule "No migration carries stored data"; the search behavior contract [`omnibar-search.md`](../../archive/spike-3/omnibar-search.md) §Rank
**Planned:** 2026-12-08 against `main` @ `c6cd795`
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

Typing in the omnibar stops costing half a second on a large project. Today every keystroke folds the full text of every document FTS returns, so a word common to 3,000 Sources with 10,000-character notes takes about 0.5 s (`BenchmarkSearchCommonWordInNotes/3000`: 468 ms at S20-01's head; 473–530 ms on this container at the planning base). The index writer stores each match field's comparison key when it writes the document, and ranking reads those keys. Folding remains only where it is bounded: a field whose key holds a kind word, the typo shortlist (at most 150 candidates), and the page's snippets.

**Why now.** S20-01's performance review (PRF-1) found the per-candidate fold; the user put the stored keys on the map as this PR (2026-12-07).

**What stays.** Which hits come back, their order, their match reasons and snippets. The FTS tables, their columns and the query built for them. The ranking rule (`rankKey`) and the kind-word rule from S20-01.

## 2. User stories

**US-1.** As a researcher with 3,000 Sources whose notes share a word, when I type that word in the omnibar, the hits come back as fast as for a word only titles hold, so that searching does not stall while I type.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-1.1 | 3,000 Sources titled "Parish letters N", each with the 10,000-character note of `BenchmarkSearchCommonWordInNotes`; query `robins` | The median ns/op of 5 runs is at most 0.25× the same benchmark's median on the planning base, on the same machine |
| AC-1.2 | The same catalog; query `robins` | Every Source is a hit with reason `notes`; the page's snippets read as at the base (`TestSnippetOnlyForThePage` unchanged) |
| AC-1.3 | The ranking suites at the base (`TestDogfoodQueriesRank`, `TestHandleSearch*`, `TestADescriptionMatchRanksBelowTitles`, `TestMatchFields*`) | Pass with no change to an expected value |

**US-2.** As the engine, a search document's stored keys always agree with its text, so that ranking from keys gives the result ranking from text gave.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-2.1 | `Upsert` of a Source document: title "Søby Kirke register", ref `SRC-F4N2P`, secondary "Book" (its type label), body `note:\tQuébec\nmetadata:\tRepository: Archives nationales` | `field_keys` reads, one line each, sorted: `description` → `book`, `metadata` → `repositoryarchivesnationales`, `notes` → `quebec`, `ref` → `f4n2p`, `title` → `sobykirkeregister`; no `filename` line |
| AC-2.2 | Any document of each kind written by upkeep (a create, an edit, a delete of a note) | Its `field_keys` equals a rebuild's (`searchindextest.AssertDocsMatchRebuild`) |
| AC-2.3 | A catalog whose stored `ProjectionVersion` is 17 is opened | `EnsureCatalog` rebuilds every document and fills `field_keys` |
| AC-2.4 | A query with no kind word | Ranking splits no document's body and folds no field text (T-4) |
| AC-2.5 | `org smith`, where an organization's title holds "Smith" and a Source's note holds "organisation" | Ranks as at the base: the kind word is held only at a word start, read from the field's text (T-4, `TestHandleSearchReadsTheKindWord`) |

## 3. Scope

| In | Covered by |
| --- | --- |
| A catalog format step adding `catalog_search_docs.field_keys` | STEP-1 |
| `searchindex` owns the match key, the column-to-field split and the stored keys; `Upsert` writes them; `ProjectionVersion` 18 | STEP-2, AC-2.1–2.3 |
| `core/search` ranks from stored keys and reads field texts only for a kind key, the typo shortlist and the page's snippets | STEP-3, STEP-4, AC-1.1–1.3, AC-2.4, AC-2.5 |
| `alternateMatch` runs only for a hit whose matched field is `other` | STEP-4 |
| `add-searchable-kind` names the moved field map and the stored keys | STEP-6 |

| Out | Home |
| --- | --- |
| Search kinds owning their columns (one table naming each field's column and location) | [search index follow-ups](../../../ideas/search-index-followups.md#search-kinds-should-own-their-columns) |
| Word starts stored with the keys, so a kind word reads no text | not planned (the map's S20-22 entry: word starts stay computed, S20-01 D-7) |
| Reading `body` only when the query holds a kind word or for the page's hits | not planned (D-5) |
| A note's continuation line, or a multi-line metadata value, counting as notes text | not planned: today's behavior, moved unchanged (Edges) |
| A time budget test for search | not planned: the Batch 8 rule "Time is checked on the Mac, once, alone"; the benchmark figures go in the PR body |
| Control characters in stored text | [text input rules](../../../ideas/text-input-rules.md) |

## 4. Current state

| Area | Where | Today |
| --- | --- | --- |
| Docs table | `core/database/migrations/000060.sql` | `catalog_search_docs` has `title`, `ref`, `secondary`, `body`, `folded`; no stored comparison key. Last step is `000071.sql` |
| Writer | `core/database/searchindex/searchindex.go` `Upsert` | Writes the doc row (with `folded` from `foldedWords`), then the two FTS rows. Writes no field key |
| Version | `searchindex.go` `ProjectionVersion` (17), `NeedsRebuild`, `RebuildAll`, `EnsureCatalog` | A lagging version rebuilds every document on open |
| Word rules | `core/database/searchindex/handles.go` `valueWords` (`productRules.Words`); `core/search/registry.go` `valueWords` (`matchregistry.Default().Value.Words`) | Two declarations of the same rules; nothing ties the stored key's fold to the query's |
| Column → field split | `core/search/fts.go` `fieldValuesForKind`, `splitTaggedBody` | Built per candidate from the columns; splits a Source's tagged body (`BodyTagNote`, `BodyTagMetadata`, `BodyTagFilename`, which `searchindex` owns) on every keystroke. Its `default` branch serves no registry kind |
| Scan | `fts.go` `docColumns`, `scanDoc`, `docRow`; callers `mergeFTS`, `mergeTrigramCandidates`, `core/search/refpath.go` `lookUpRefDocs` | Selects the four match columns; no key |
| Ranking | `core/search/registry.go` `matchFields`, `keyedField` (`text`, `key`, `spans`), `keyedField.holds` | `matchFields` calls `valuecompare.TextKey` on every field of every candidate (≈178 µs per 10 KB-note candidate, S20-01 §Scale). `holds` builds spans from `text` only for a kind key |
| Per-candidate loop | `fts.go` `FTSSearcher.Search` | Calls `fieldValuesForKind` then `matchFields` for each candidate, then `alternateMatch(d.secondary, …)` for every matched candidate, whatever its kind; keeps `values[reason]` in `Hit.snippetOf` for a body match |
| Page snippets | `fts.go` `Search` after `sortHits`; `core/search/search.go` `Hit.snippetOf` | `snippetAround(hits[i].snippetOf, …)` for the page's hits only (S20-01 D-11) |
| Typo shortlist | `fts.go` `mergeTrigramCandidates`; `core/search/fuzzy.go` `bestFuzzyFieldScore` | Reads the Typo fields' text for at most `FuzzyShortlist.CandidateCap` (150) candidates |
| Tests | `core/search/search_test.go` `TestMatchFieldsJoinsWordBreaks`, `TestMatchFieldsMeasuresCover`, `TestMatchFieldsNamesTheFirstDeclaredField`, `BenchmarkMatchFieldsSource`, `BenchmarkMatchFieldsKindWord`, `BenchmarkSearchCommonWord`, `BenchmarkSearchCommonWordInNotes`, `TestSnippetOnlyForThePage`; `core/search/handles_test.go` `TestDogfoodQueriesRank`, `TestHandleSearchReadsTheKindWord`; `core/database/searchindex/searchindextest` `AssertDocsMatchRebuild` (dumps every column of `catalog_search_docs`, so a new column is compared with no change) | `TestMatchFields*` and the two `BenchmarkMatchFields*` pass a text map to `matchFields` |
| Guidance | `.agents/skills/add-searchable-kind/SKILL.md` lines 30 and 110–113 | Names `fieldValuesForKind` in `core/search/fts.go` as where a kind maps columns onto fields |

**Precedent.** S14-21 added the `folded` column (`000060.sql`, `ProjectionVersion` 10): a format step that adds a column, a version bump so `RebuildAll` fills it on open, and `Upsert` computing it from the document for every kind. Copy that shape. Do not copy its FTS rebuild: `field_keys` is not an FTS column.

## 5. Decisions

| ID | Decision | Why | Rejected |
| --- | --- | --- | --- |
| D-1 | One column, `catalog_search_docs.field_keys TEXT NOT NULL DEFAULT ''`, holds every match field's key, one line per field: the field's name, a tab, its key; lines sorted by name, joined by `\n`; a field with no key has no line | A key never holds a tab or a newline (`valuecompare.wordRune` drops every space), so the codec needs no escape; one column fits a Source's six fields and a type's three alike | A column per field — a Source's body holds three fields, so the columns would follow one kind's shape |
| D-2 | `searchindex` owns the fold, the field table and every tag parse (Codebase fit). `core/search` names no word rules and no tag | The stored key, the query key and the spans must be one fold; each tag is read where it is written; `core/search` imports `searchindex`, never the reverse | A hook `core/search` registers into `searchindex` — global mutable state; an exported word-rules var — any caller could key at another level |
| D-3 | A kind's match fields and the column each reads are data: `kindFields`, one entry per document kind, and `handleFields` for every `matcherByKind` kind. `FieldTexts` reads it; its map holds every field the kind declares, an empty one included; an unknown kind gets nil. T-3 holds the names to each `KindSpec.Fields` | A new kind adds a table row, not a `case` (maintainability lens: "four switches for a search kind"); the column half of the idea "Search kinds should own their columns" lands where the writer can read it | Move the switch as it is — one more hand-kept switch; the `default` branch — it hid a missing kind behind a match on nothing |
| D-4 | Ranking reads keys from `field_keys`. A field's text is split from the columns on the first read and kept for that candidate: for a kind key the field's key contains, for the page's snippet, and in the typo shortlist | Bounded: a kind word, 150 typo candidates, one page | Store word starts with the keys — the map's scope keeps them computed |
| D-5 | The scan still selects `body`, beside `field_keys` | Measured at 3,000 notes: the scan reads in ≈20 ms with `body`, ≈34 ms with `body` and a key column, ≈27 ms with the key alone, against ≈500 ms for the search; one scan path | Fetch `body` by rowid when needed — ≈7 ms saved for a second read path and a kind-word branch |
| D-6 | `ProjectionVersion` 18 fills `field_keys` on open; no migration writes it | Spike-wide rule "No migration carries stored data"; the precedent | Backfill in SQL — Go owns the fold |
| D-7 | `Search` calls `alternateMatch` only when the matched field is `other` | It keys every name line of every matched candidate today, and only `other` reads its result | — |
| D-8 | No time test. The benchmarks before and after go in the PR body | Batch 8 rule "Time is checked on the Mac, once, alone"; T-4 holds the work rule by count | A budget in the ordinary steps |

**Rules this plan bends.** None.

## 6. Design

### Codebase fit

| New *(this PR adds)* | Kind | Closest existing | Why not reuse or extend it |
| --- | --- | --- | --- |
| `core/database/migrations/000072.sql` *(new)* | migration | `000060.sql` | A shipped step is never edited |
| `catalog_search_docs.field_keys` *(new)* | column | `folded` | `folded` is FTS-indexed spellings across all fields, not per-field keys |
| `searchindex.MatchKey(text string) string`, `searchindex.MatchKeySpans(text string) valuecompare.KeySpans` *(new)* | func | `valuecompare.TextKey`, `TextKeySpans` | Fix the level (`Equivalent`) and the word rules (`valueWords`, which stays unexported in `handles.go`), so the writer, the query and the spans cannot differ; `MatchKey` is `""` when the text has no word. `alternateKey` and `FoldedSpelling` call `MatchKey`; `core/search`'s `valueWords` is deleted |
| `searchindex/fields.go` *(new)*: `matchField{name string; col fieldColumn}`, `fieldColumn` (`colTitle`, `colRef`, `colSecondary`, `colNote`, `colMetadata`, `colFilename`), `kindFields map[string][]matchField`, `handleFields []matchField` *(all new, unexported)* | table | `core/search` `fieldValuesForKind` (a switch) | Data the next kind extends by a row (D-3) |
| `searchindex.FieldTexts(kind, title, ref, secondary, body string) map[string]string` *(new)* | func | `fieldValuesForKind`, moved | Reads `kindFields`; splits the body with `splitTaggedBody` (moved, unexported); applies `RefMatchText` to `ref` itself |
| `searchindex.OtherNames(secondary string) []OtherName`, `OtherName{Field, Text string}` *(new)* | func, type | `core/search` `alternateMatch`'s line loop | The `=` and `@` tag parse moves beside the tags; `Field` is `name` or `place`, as `alternateMatch` returns today. `alternateMatch` loops over it |
| `searchindex.FieldKeys(stored string) map[string]string` *(new)*, `encodeFieldKeys(texts map[string]string) string` *(new, unexported)* | func | `foldedWords` | Different shape (per field); the parse returns substrings of `stored`, no copy |
| `core/search` `docFields` *(new)* with `newDocFields(d docRow) *docFields`, `key` and `text` | type | `keyedField` | One candidate's keys and lazily split texts, the one accessor for a candidate's text; `keyedField` stays the per-field view inside `matchFields` |
| `docRow.fieldKeys` *(new field)* | field | `docRow.body` | — |
| `search_test.go` `fieldsOf(values map[string]string) *docFields` *(new helper)* | test helper | — | Keys a text map with `MatchKey` for the table tests |

Signatures that change:

```go
// core/search/registry.go
type docFields struct {
	keys  map[string]string        // searchindex.FieldKeys(d.fieldKeys), parsed in newDocFields
	split func() map[string]string // the texts; called at most once, by text
	texts map[string]string        // split's result once called
}
func newDocFields(d docRow) *docFields // split: searchindex.FieldTexts(d.kind, d.title, d.ref, d.secondary, d.body)
func (f *docFields) key(name string) string
func (f *docFields) text(name string) string

func matchFields(spec KindSpec, f *docFields, q queryTokens) (m fieldMatch, field string)

type keyedField struct {
	key   string
	text  func() string // the field's text, read for a kind key's spans
	spans *valuecompare.KeySpans
}

// core/search/search.go — Hit: snippetOf is replaced by
fields       *docFields // the candidate's fields, for its snippet
snippetField string     // the matched body field; "" when none

// core/search/fuzzy.go
func bestFuzzyFieldScore(spec KindSpec, f *docFields, tokens []string) (score float64, field MatchField)
```

`matchFields` builds each `keyedField` as `{key: f.key(name), text: func() string { return f.text(name) }}`. `alternateMatch` builds its line's as `{key: searchindex.MatchKey(line), text: func() string { return line }}`. `Search` sets `fields` and `snippetField` only for a body-role match, and the page step reads `fields.text(snippetField)`. `mergeTrigramCandidates` builds `newDocFields(d)` and passes it to `bestFuzzyFieldScore`, which reads `f.text(name)` for its `Typo` fields. The test helper `fieldsOf(values)` sets `keys` to `MatchKey` of each non-empty value and `split` to return `values`; T-4 wraps `split` with a counter.

**Builds on.** S14-21's column-plus-version shape; `AssertDocsMatchRebuild` for upkeep; S20-01's page-only snippet (D-11) and lazy spans (D-7).
**Deletes.** `core/search` `fieldValuesForKind` and `splitTaggedBody` (moved); `fieldValuesForKind`'s `default` branch; the `TextKey` call in `matchFields`; `core/search`'s `valueWords` and every `TextKey`/`TextKeySpans` call it fed (`registry.go`, `fuzz_test.go`, `search_test.go`); `alternateMatch`'s tag loop; `Hit.snippetOf`. The tag constants become unexported (`bodyTagNote`, `bodyTagMetadata`, `bodyTagFilename`, `secondaryTagName`, `secondaryTagToponym`, `secondaryTagAlias`), with their "parsed by core/search" comments. Guidance naming `fieldValuesForKind` in `core/search/fts.go` (`add-searchable-kind`).
**Next adds.** A new searchable kind adds a `kindFields` row, and T-3 fails until it does. The idea "Search kinds should own their columns" keeps only the location builder and the projector table (STEP-6 rewrites it).

### Reach

| New path or state | Destination | Checked: resets on the new id · handles a missing referent · shows the state |
| --- | --- | --- |
| A document with `field_keys` empty while its text has words (written by a build without this PR, under version 18) | `matchFields` | Cannot occur: a version other than 18 rebuilds every document (`NeedsRebuild`). Were it to, the hit ranks last ("FTS matched but no field holds a word"), with no error |
| A query of kind words beside another word | `keyedField.holds` → `docFields.text` | Splits that candidate's columns once; T-4 |

### Scale

At the map's Scale (3,000 Sources with notes of 10,000 characters; 16,000 persons):

- **A keystroke.** The scan reads `body` and `field_keys` (≈34 ms at 3,000 notes, D-5). Per candidate: one `FieldKeys` parse (a map of at most six substrings) and a `strings.Contains` per query key per field. No fold. A kind word splits and spans only the candidates whose field key holds it. The page builds at most `limit` snippets. AC-1.1 is measured at 3,000.
- **A write.** `Upsert` keys each field once: about the fold S20-01 measured per candidate (≈178 µs for a 10 KB note) per Source reprojection, beside `foldedWords`, which keys each token twice already.
- **Open after update.** `RebuildAll` keys every document once (≈0.5 s more for 3,000 such Sources), as each version bump does.
- **Storage.** `field_keys` adds about the documents' text size (≈30 MB at 3,000 such notes; handles are a few words each).

### Edges

- **Assumptions.** `matchFields` assumes a field's key is `MatchKey(text)`: T-1 pins it for each kind and AC-2.2 for upkeep. `holds` assumes the text it spans gives the stored key: both come from `FieldTexts` of the same row (T-4). The codec assumes no tab or newline in a key (T-2, with a NUL and a `|`). `cover` divides by the key's rune count: a field with no line is skipped, as an empty key is today.
- **Neighbors.** A field whose text has no word ("—") has no line and holds nothing, as today. A type's `key` and `description` both read `secondary`, so both lines carry the same key. A ref field keys `RefMatchText(ref)`, the token without its prefix, as today. A query of kind words alone marks none (S20-01), so reads no text.
- **Removed inputs.** A note deleted reprojects its Source; the keys follow in the same `Upsert` (AC-2.2).
- **Real data.** A note of several lines: `splitTaggedBody` treats a line with no tag as notes text, so a note's second line and a multi-line metadata value's second line key into `notes`. Unchanged; T-1 adds a two-line note row so the move keeps it.
- **Untrusted size.** A query is capped at 16 words and 512 characters (`maxQueryWords`, `maxQueryChars`); keys are bounded by the text the app wrote. Nothing new multiplies.

### Schema

Migration `core/database/migrations/000072.sql` *(new)*:

```sql
-- S20-22: each match field's comparison key, one "name<TAB>key" line per
-- field, written by searchindex.Upsert. ProjectionVersion 18 fills it on open.
ALTER TABLE catalog_search_docs ADD COLUMN field_keys TEXT NOT NULL DEFAULT '';
```

`catalog_search_docs` is already registered in `catalogmodel` (columns are not). No FK, no audit, no delete class change.

### Go core

| Package | Change |
| --- | --- |
| `core/database/searchindex` | `searchindex.go`: `Upsert` writes `field_keys` from `encodeFieldKeys(FieldTexts(doc.Kind, doc.Title, doc.Ref, doc.Secondary, doc.Body))`; `ProjectionVersion` 18 with the line "18: each match field's key in field_keys (S20-22)"; new file `fields.go` *(new)* holds `MatchKey`, `MatchKeySpans`, the field table, `FieldTexts`, `splitTaggedBody` (its untagged-line comment reworded: a line with no tag continues a note or metadata value of several lines and is read as notes), `OtherNames`, `FieldKeys`, `encodeFieldKeys`; `FoldedSpelling` and `handles.go` `alternateKey` call `MatchKey`; the tag constants are unexported |
| `core/search` | `fts.go`: `docColumns`/`scanDoc` add `d.field_keys`; `Search` builds `newDocFields(d)` per candidate, ranks with it, sets `fields`/`snippetField` for a body match, calls `alternateMatch` only for `other` (D-7); `mergeTrigramCandidates` passes `newDocFields(d)` to `bestFuzzyFieldScore`. `registry.go`: `valueWords` deleted; `newQueryTokens` and `alternateMatch` key with `searchindex.MatchKey`, `holds` and `snippetAround` span with `searchindex.MatchKeySpans`; `alternateMatch` reads `searchindex.OtherNames`; `matchFields` takes `*docFields` and reads keys. `search.go`: `Hit.fields`, `Hit.snippetField`. `fuzzy.go`: `bestFuzzyFieldScore` |

Errors: none new. `FieldKeys` skips a line with no tab or with an empty key.

### FFI

None — `SearchCatalog`'s request and reply are unchanged.

### macOS

None — the engine returns the same hits.

### Strings

None — no copy changes.

## 7. Steps

**STEP-1 — Base figures**
Files: none changed.
Do: on the planning base, run `CGO_ENABLED=1 go test -tags fts5 ./core/search -run XXX -bench 'SearchCommonWord|MatchFieldsSource|MatchFieldsKindWord' -count 5`. Keep the output for the PR body.
Check: the output holds `BenchmarkSearchCommonWordInNotes/3000`.

**STEP-2 — The column and the writer**
Files: `core/database/migrations/000072.sql` *(new)*, `core/database/searchindex/fields.go` *(new)*, `searchindex.go`, `handles.go`, `searchindex_test.go`. Skill: `add-catalog-migration`.
Do: §6 Schema and the `searchindex` row of §6 Go core; T-1, T-2.
Check: `CGO_ENABLED=1 go test -tags fts5 ./core/database/...` passes (schema hash, `TestPragmaHonesty`, T-1, T-2).

**STEP-3 — Ranking reads keys**
Files: `core/search/registry.go`, `fts.go`, `search.go`, `refpath.go` (through `docColumns` only), `search_test.go`. Skill: `add-searchable-kind`.
Do: the `core/search` row of §6 Go core except D-7; move the callers of `fieldValuesForKind` onto `FieldTexts` and delete it and `splitTaggedBody`; `fieldsOf` in the table tests and the two `BenchmarkMatchFields*` (built once, outside the loop); T-3, T-4, T-6, T-7.
Check: `CGO_ENABLED=1 go test -tags fts5 ./core/search/...` passes with no expected value changed (T-8).

**STEP-4 — Name lines only for an other-name match**
Files: `core/search/fts.go`.
Do: D-7.
Check: `go test -tags fts5 ./core/search -run 'TestAlternate|TestHandleSearch'` passes.

**STEP-5 — Figures**
Files: none changed.
Do: STEP-1's command on the head. Compare the medians of the 5 runs, read by hand from the output, as S20-01 did.
Check: AC-1.1 holds; §11's limits hold. Both outputs go in the PR body.

**STEP-6 — Docs**
Files: `.agents/skills/add-searchable-kind/SKILL.md`, `docs/ideas/search-index-followups.md`, `docs/deployment-plan/spike-20/completed.md`, `../deployment-plan.md` (map row), this plan (status, Landed note), `VERSION`, `core/version.go`, `macos/Provenencia.xcodeproj` (`MARKETING_VERSION`).
Do: the skill's line 30 and §3 item 2 (lines 110–113) say a kind's columns map onto its fields in `searchindex.FieldTexts`, guarded by `TestRegistryFieldsAreIndexFields`, and that `Upsert` stores each field's key in `field_keys`, which ranking reads; the version bump to the next minor above `main`'s `VERSION` when the PR opens (0.76.0 at planning); the DoD's docs lines. The map's S20-22 scope entry keeps its mention of `fieldValuesForKind`: it records the plan's input.
Also rewrite [search index follow-ups](../../../ideas/search-index-followups.md#search-kinds-should-own-their-columns): the column half now lives in `searchindex`'s `kindFields`, `KindSpec` keeps the roles, and what remains is the location builder and the projector table.
Check: `python3 scripts/check-guidance-names.py` passes; `rg -n 'fieldValuesForKind|splitTaggedBody|BodyTag(Note|Metadata|Filename)|SecondaryTag(Name|Toponym|Alias)|parsed by core/search' .agents .cursor docs/*.md docs/ideas core` finds no hit.

Commits: STEP-2 (the stored keys), STEP-3 with STEP-4 (ranking reads them), STEP-6 (docs). One per behavior. The subject is one full imperative sentence that says what changed for the researcher, ending in a period, like the rest of `git log` ("Restore list scroll after the sort is applied."). No WIP commits.

## 8. Tests

| ID | Layer | File · test | Case: input → expected | Covers |
| --- | --- | --- | --- | --- |
| T-1 | Go | `core/database/searchindex/searchindex_test.go` `TestUpsertStoresFieldKeys` *(new)* | `Upsert` in a transaction of a new catalog, one row per `Document`, then read `field_keys`: AC-2.1's Source → AC-2.1's lines; a Source with body `note:\tAda\nRobins` → `notes` → `adarobins` (an untagged line stays notes); a source type, title "Book", secondary "book Bound" → `description` → `bookbound`, `key` → `bookbound`, `label` → `book`; an Evidence graph, title "Default", secondary "Census 1911" → `description` → `census1911`, `title` → `default`; a `vocabkey.Person` document, title "Ada Robins", secondary `=\tAda Robbins` → `other` → `adarobbins`, `title` → `adarobins`. Each row also asserts `FieldKeys(stored)` equals `MatchKey` of each non-empty `FieldTexts` entry | AC-2.1, D-1, D-3 |
| T-2 | Go | `searchindex_test.go` `TestFieldKeysRoundTrip` *(new)* | `encodeFieldKeys` then `FieldKeys`: empty map → `""` → empty map; `{"notes": "a\x00b|c", "title": "x"}` (a Go string with a NUL and a pipe) → the same map, `notes` line first; `"x\ny\t\nnotes\tq"` → `{"notes": "q"}` (a line with no tab, and one with an empty key, skipped) | D-1 |
| T-3 | Go | `core/search/search_test.go` `TestRegistryFieldsAreIndexFields` *(new)* | For every `Registry` kind, the names `FieldTexts(kind, "t", "SRC-F4N2P", "s", "note:\tn\nmetadata:\tm\nfilename:\tf")` returns equal its `Fields` names, and with every column empty the names are the same; an unknown kind → nil | D-3 |
| T-4 | Go | `search_test.go` `TestRankingReadsTextOnlyForAKindKey` *(new)* | A `docFields` whose split counts its calls, from `BenchmarkMatchFieldsSource`'s values: `robins` → 0 splits; `robins` + kind word `event` with no field holding `event` → 0; `robins` + kind word `famille` marked as a kind word, held in notes → 1 split, and the match equals the one from the base's text path | AC-2.4, AC-2.5, D-4 |
| T-5 | Go | `search_test.go` `BenchmarkSearchCommonWordInNotes` (unchanged) | STEP-1 vs STEP-5 medians → ≤ 0.25× | AC-1.1 |
| T-6 | Go | `search_test.go` `TestFieldKeysFollowNoteEdits` *(new)* | A Source with the note "Québec register": after `sources.AddNote` (`writes.Run`, action `create_source_note`, as `addSource` does), `sources.UpdateNote` to "Søby Kirke" (`writes.RunChanges`, action `update_source_note`) and `sources.DeleteNote` (`writes.RunChanges`, action `delete_source_note`), `searchindextest.AssertDocsMatchRebuild` holds, and `quebec` then `soby` then neither finds the Source by `notes` | AC-2.2 |
| T-7 | Go | `search_test.go` `TestEnsureCatalogFillsFieldKeys` *(new)* | A catalog with one Source; set `field_keys` to `''` and the stored version to 17; `searchindex.EnsureCatalog` → the version is 18 and `field_keys` equals T-1's form for that Source | AC-2.3, D-6 |
| T-8 | Go | `search_test.go` `TestSnippetOnlyForThePage`; `handles_test.go` `TestDogfoodQueriesRank`, `TestHandleSearch*`; `search_test.go` `TestADescriptionMatchRanksBelowTitles`, `TestMatchFields*` (all unchanged but for `fieldsOf`) | Pass with no expected value changed | AC-1.2, AC-1.3 |

Must stay green: everything `scripts/check-pr.sh` runs. Most likely to break: `core/search` (`TestDogfoodQueriesRank`, `TestHandleSearch*`, `TestSnippetOnlyForThePage`, `FuzzSnippetAround`), every suite that calls `searchindextest.AssertDocsMatchRebuild` (AC-2.2), and `core/database`'s schema hash.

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
- [ ] Version bump: the next minor above main's VERSION (VERSION, core/version.go, MARKETING_VERSION together)
- [ ] This plan: Status → Landed in #N (date); a Landed note lists every difference from the plan
- [ ] deployment-plan.md: map row status; completed.md: one short paragraph of what shipped
- [ ] Brief moved to spike-N/design/archive/ and spike-N/design/README.md updated (if gated) — not gated
- [ ] Domain doc updated if a rule in docs/*.md changed: none changes; add-searchable-kind updated (STEP-6)
- [ ] PR description: what shipped, AC evidence, deviations, manual check, STEP-1 and STEP-5 benchmark outputs
```

## 10. Manual check

1. Open the dogfood project with the new build. It opens (the index rebuilds once).
2. Type a word that many Sources' notes hold. The hits, their order and their snippets are what the previous build showed; the list keeps up with typing.
3. Type `org` and a surname. Organizations with that name are listed first, as before.
4. Type a Source's ref with its dash (`SRC-…`). That Source is first.

## 11. Risks and stop conditions

| Risk | Mitigation |
| --- | --- |
| S20-14 also bumps `ProjectionVersion` and edits `searchindex` | Whichever lands second rebases and takes the next number, with its own line in the version comment |

**Stop and report if:**

- `BenchmarkSearchCommonWordInNotes/3000`'s median is over 0.25× its STEP-1 median, or `BenchmarkSearchCommonWord/4000`'s over 1.1×.
- An expected value in a ranking or snippet test must change to pass (AC-1.3).
- `valuecompare.TextKey` can return a key holding `\t` or `\n` (D-1's codec has no escape).
- `ProjectionVersion` on `main` is no longer 17, or the last migration is no longer `000071.sql`, and the next free number is not clear.
- A `searchindex` symbol in §6 must import `core/search` to compile.

## 12. Open questions

None.

## 13. PR

**Title:** S20-22 — Search reads stored keys, not every candidate's text
**Body:** objective in one sentence; what shipped against US-1 and US-2; AC evidence; the STEP-1 and STEP-5 benchmark outputs with their medians; deviations from the plan; manual check; `Plan: docs/deployment-plan/spike-20/prs/S20-22-search-stored-keys.md`.
