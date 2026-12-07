# Review — S20-01 Search survives accents and keeps name words

**Verdict:** Fits with changes — Ready with changes; every finding answered, no blocker open
**Rounds:** 1. **Reviewers:** maintainability (general-purpose agent), executability (general-purpose agent). Round 2 not run: both blockers (M-1, X-1) were answered by rewriting the Decision they named, with no reshape.

## To user

None.

## Writer's own calls

- **A kind word counts only where a word starts (D-6).** Kept as plain text matched anywhere, "org smith" listed the person George Smith above the Smith organization (probed at `9a8edb6`), because "org" sits inside "George". The user's rule says "a record whose own text holds the word"; the plan reads that as the word, so "Orgreave" and "example.org" hold "org" and "George" does not. A plain word keeps matching anywhere.
- **Snippet window (D-3).** Today's 8 before, 24 after, 48 at most, counted in characters instead of bytes; the end is cut first.
- **A control character in a query breaks words (D-8)**, as a space does.
- **One rule for cutting text between letters (D-2)**, used by the snippet, the query cut and the delete report's transcription line, so that line also stops parting an accent from its letter.

## Round 1

### M-1 · blocker · D-5 adds a third "what is a word" rule beside `valuecompare.wordRune`
`heldAtWordStart` tested letter-or-digit in `core/search`, while `wordRune` is "the one per-rune rule for what a word is"; the two disagree on a combining mark.
**Answer:** Fixed — D-1 and Codebase fit: `TextKeySpans` returns `KeySpans{Key, From, Start}`, with `Start` from `wordRune` in the one loop; `heldAtWordStart` reads `Start`. T-4 adds the decomposed-accent and fold-expansion rows.

### M-2 · major · The behavior contract still says a kind word is not searched as text
`docs/deployment-plan/archive/spike-3/omnibar-search.md:80`, named by `searchable-kinds.mdc`; skill line is 53, not 52.
**Answer:** Fixed — §4 Docs row, Rules this plan bends, STEP-7 and the DoD name line 80 and line 53; the sweep is over `docs/` recursively.

### M-3 · major · A second "cut to N characters with an ellipsis" beside `deleteimpact.listedSnippet`
**Answer:** Fixed — D-2: `valuecompare.FirstLetters` and `LastLetters`; `firstChars` goes and `listedSnippet` cuts with `FirstLetters` (Codebase fit, Deletes, STEP-2, T-11).

### M-4 · major · Parallel `keys` and `kind` slices; snippet priority by key order
**Answer:** Fixed — D-4: `[]queryKey{key, kindWord}` in query order; `snippetAround` prefers a plain key explicitly.

### M-5 · minor · D-6 gave `matchFields` two keying paths
**Answer:** Fixed — D-7: `TextKey` stays the one keying path; spans are built only for a field whose key contains a kind key, and the snippet reuses them.

### M-6 · minor · The idea file's one-line-text rule would drop, not break, a control character
**Answer:** Fixed — `docs/ideas/text-input-rules.md` now says `tokenize` breaks words and should adopt the later rule rather than keep a second one.

### M-7 · minor · A "Next add" the Out section rules out; Codebase fit repeats D-1
**Answer:** Fixed — the highlight sentence is gone; D-1 points at Codebase fit.

### X-1 · blocker · D-2's window and T-2's fuzz properties cannot both hold
A key's text span can run past 48 characters (letters joined across spaces), and a mark run can push a cut past the cap.
**Answer:** Fixed — D-2: a cut never exceeds its count and moves inward to keep a mark with its letter. D-3: a span over 48 keeps its start and the end is cut first. T-2 holds the key only when the span is at most 48; T-3 adds the `"a" + 60 spaces + "b"` row.

### X-2 · major · T-3's "48 characters" disagrees with D-2; the trimmed side is not said
**Answer:** Fixed — T-3 says "at most 48"; D-3 cuts the end first.

### X-3 · major · The manual check's expected snippet contradicts D-2
**Answer:** Fixed — AC-1.1, T-1, T-3 and §10 read "…, née à Québec en 1802".

### X-4 · major · `kind` undefined for a query of kind words alone
**Answer:** Fixed — D-5: no named kind and no token marked.

### X-5 · major · The behavior doc still states the old rule
**Answer:** Fixed — as M-2; T-5 also updates the test comment and line 437's message.

### X-6 · minor · STEP-2's Files leave out `fts.go` and three callers
**Answer:** Fixed — §4 Query keys row lists every caller; STEP-2 names `fts.go`.

### X-7 · minor · Line 52 should be 53
**Answer:** Fixed.

### X-8 · minor · T-3's reorder row does not test the reorder
**Answer:** Fixed — the row feeds `["event","robins"]` through `newQueryTokens`.

### X-9 · minor · `heldAtWordStart` edge cases open
**Answer:** Fixed — D-6 checks every occurrence; D-1's `Start` marks only a rune's first key byte and never after a mark (T-4 rows "Æorg", decomposed "Québec"); D-4 has the snippet use word starts for a kind key.

### X-10 · minor · The binding fuzz rule is not in the steps
**Answer:** Fixed — STEP-2 runs the fuzzer 5 minutes and commits crashers; a DoD box.

### X-11 · minor · No comparison rule for the benchmarks
**Answer:** Fixed — STEP-6 and the stop conditions use the median ns/op of 5 runs.

### X-12 · minor · Edges cites a `rock-and-roll` row T-7 lacks
**Answer:** Fixed — T-7 and T-9 rows added.

### X-13 · nit · Local `main` is stale
**Answer:** Fixed in the header — **Planned** names `origin/main`. The Implementer block is copied verbatim and is not edited.

### X-14 · nit · `MARKETING_VERSION` is a setting, not a file
**Answer:** Fixed — STEP-7 names `macos/Provenencia.xcodeproj/project.pbxproj`.

### X-15 · nit · Stale comment at `searchindex.go:62`
**Answer:** Fixed — an Out line; the file is not touched.

## Cost

Plan: 4,151 words at round 1, 4,555 at the verdict (check-plan-docs info line), under 10% growth after trimming.

| Round | Reviewer | Model | Tokens |
| --- | --- | --- | --- |
| 1 | maintainability | opus | 163k |
| 1 | executability | opus | 178k |
