# Review — S20-14 An event's title has one builder and one count rule

**Verdict:** Fits with changes — Ready with changes (both rounds' changes applied)
**Rounds:** 2. **Reviewers:** maintainability (opus), executability (sonnet)

## To user
- X-1 (round 2): which order an event's organizations read in. Answered 2026-12-11: by name, as the Organizations list sorts them.

## Writer's own calls
- No participant kind field crosses the wire or reaches Swift (D-4). The map's "the participants' kind as a part" now reads "each subject carrying its kind itself (a name or a text)", in the row and the scope entry. Nothing reads a kind today.
- The title's list keeps the name `Subjects`, widened to people or organizations (D-4), instead of `Participants`, which already means any-role persons on `EventSummary`.
- People and places keep the layer's order; only organizations are ordered by ref (D-3). Ordering people is the idea file's "participant order" question.
- Titles with two or more organizations not in name order change order (AC-1.1), so `ProjectionVersion` goes to 19 (D-7).
- The title collation moves from `conclusionsummaries` into `conclusiontitle` (D-11), which then imports `golang.org/x/text`.
- All six wire-coverage guards in `api/ffi/handlers` move onto one helper (M-9), four of them outside this PR's own files.
- The graph's naming read orders by `observations.RefBefore` instead of slice order (D-5), so no title depends on `graphfill`'s SQL order.

## Round 1

### M-1 · blocker · D-5 moves the toponym onto a second first-text picker
**Answer:** Fixed. D-5: `readNaming` keeps the usable Observation lowest by `observations.RefBefore` (exported from `firsttext.go`), whatever the slice order, and `FirstText` reads the same function. STEP-2, T-5, AC-2.5 and T-6b's reversed-slice run hold it.

### M-2 · major · People reach `Choose` de-duplicated and ordered by each layer, without a ref
**Answer:** Fixed. `Facts.People`, `Organizations` and `Places` are all `[]Named` (with `Name *namevalue.Value` for a person); `Choose` keeps one entry per ref in every list (D-3), so the graph's `seen` and `listed` go. People and places keep the layer's order (Out, idea file).

### M-3 · minor · `Participant` already names a different event concept
**Answer:** Fixed. The list stays `Subjects` and `Subject` gains `Text` (D-4); proto keeps `EventTitleSubject` and field 7, gaining `text = 2` (D-8); Swift `CatalogEventTitle.Subject`.

### M-4 · minor · `Facts` and `Parts` repeat seven fields
**Answer:** Fixed. `eventtitle.Own` is embedded in both (Codebase fit, sketch).

### M-5 · minor · T-8 copies the wire-coverage test
**Answer:** Fixed. `assertWireCovers` (Codebase fit) serves both guards (T-8, STEP-6).

### M-6 · minor · The map still says "the participants' kind as a part"
**Answer:** Fixed in this docs PR: the map row's Scope cell and the scope entry's Ships sentence. The audit keeps its wording as history.

### M-7 · minor · Decisions repeat Deletes and Codebase fit
**Answer:** Fixed. D-5, D-8 and D-9 keep the choice; deletions live in Deletes, types in Codebase fit; Scope's In rows no longer restate Decisions.

### X-1 · blocker · An organization or place with no `Ref` has no stated behavior
**Answer:** Fixed. D-3: entries with an empty `Ref` are all kept; one per non-empty `Ref`, the first after D-2's drop. T-1 fixtures carry refs; T-2 adds the duplicate-with-and-without-text case.

### X-2 · blocker · The graph builder cannot tell an edge's kind
**Answer:** Fixed. D-5: the kind is the edge list's (`vocabkey.Organization`, `vocabkey.Place`, `vocabkey.Person`), read through `vocabkey.TitleProperty`. AC-2.2's `rg` bans the property constants, `case vocabkey` and `firstToponyms`, not the kind constants.

### X-3 · major · `core/search/search_test.go` hard-codes version 18
**Answer:** Fixed. STEP-5 lists the file; the healing test stores 18 and expects 19 (T-7).

### X-4 · major · `protoc` and Xcode are not on the dry-run machine
**Answer:** Fixed with a Stop condition: generated files are never edited by hand; the implementer stops where the generators or Xcode are missing. The ship loop runs on the user's Mac.

### X-5 · major · T-4 drops covered cases; `searchindex_test.go:315` is not named
**Answer:** Fixed. T-4 lists the type-key fallback, "Event" with no type, Engagement and the organization couple; STEP-5 names the line-315 call.

### X-6 · minor · Smaller choices
**Answer:** Fixed. D-1 says `Plan.Label` and `OwnTitleSource` are unchanged; the Swift `Subject` initializer and defaults are in the sketch; the toponym search for the Stop condition names its paths. The dirty tree was the planning branch, committed since.

## Round 2

### X-1 · blocker · The card and the record order organizations by unrelated refs
A graph card's organization carries its graph ref (`COR-…`, `core/database/subjectvocab/registry.go`), its record the `ORG-…` ref minted at Promote; "by ref" cannot make them agree, so L1 would not be fixed.
**Answer:** To user, answered 2026-12-11: name order. D-3 sorts organizations by `conclusiontitle.SortKey` of their text, ties by lower-cased ref, on both layers; D-11 moves the list's collator into `conclusiontitle` so title order keeps one owner. The map's row, scope entry and Check say so, and a new working rule records the answer; **Rules this plan bends** names the two Batch 6 rules it reorders against. AC-1.1, AC-1.4, AC-2.4, T-0, T-2, T-6a and T-6b are rewritten for it.

### M-8 · blocker · The graph's dating still picks by slice order
**Answer:** Fixed. D-5 covers every first-pick in `grapheventtitles`: `first` and the lead, start and end date slots keep the Observation lowest by `RefBefore`, each carrying its ref. AC-2.5 and T-6b include datings and an event with two lead dates.

### M-9 · major · Four more copies of the wire guard
**Answer:** Fixed. `assertWireCovers` takes a mapping function and a `distinct` flag, lives in `wire_cover_test.go`, and all six guards call it (STEP-7, T-8).

### X-2 · major · The `Own` embed breaks every `Parts{…}` literal
**Answer:** Fixed. §7's preamble: literals wrap the scalars in `Own: eventtitle.Own{…}`; no helper.

### X-3 · major · No step carries the version bump
**Answer:** Fixed. STEP-8 bumps `VERSION`, `core/version.go` and `MARKETING_VERSION` in the code commit.

### X-4 · major · Loose STEP-8 paths; the idea file names `eventMatchTitle`
**Answer:** Fixed. STEP-9 gives full paths and renames the reader to `eventtitle.MatchText` in the idea file. The map edits of M-6 are in this docs PR.

### X-5 · minor · A toponym with a name value but blank text would count as named
**Answer:** Fixed. The Assumption and the Stop condition cover a name value as well as a term.

### X-6 · minor · `naming` carries no ref
**Answer:** Fixed. D-5 says `naming` and each date slot carry the Observation's ref; `FirstText`'s comment is corrected (Go core).

### X-7 · minor · Two ref orders side by side
**Answer:** Fixed by X-1's answer: organizations sort by name, ties by lower-cased ref as `TitleListKey` breaks them; `RefBefore` is the Observation order only.

### X-8 · minor · `MatchText`'s signature, T-4's inputs, the graph place's `Named`
**Answer:** Fixed. D-6 gives `MatchText(p Plan) string` and the subject word rule; T-4 builds through `Choose(Facts)`; the Go core row says a graph `Named` has one name and the card label.

### X-9 · nit · The `TestSwiftVocabularyMatchesGo` Stop condition is moot
**Answer:** Fixed. Removed.

### Package comment and US-2 wording
**Answer:** Fixed. The Go core row drops "It does not make text" and names `MatchText`; US-2 and Next adds read "one list in the facts and one line in `Choose`'s pick".

**Cost:** the plan grew from 4,646 to 5,313 words, about 14%, all of it new scope from the user's answer (the collation move) and from M-8 and M-9; it stays under check-plan-docs' 5,500 warning.
