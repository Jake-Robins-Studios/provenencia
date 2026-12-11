# Review — S20-14 An event's title has one builder and one count rule

**Verdict:** Fits with changes — Ready with changes (round 1's changes applied; round 2 below)
**Rounds:** 2. **Reviewers:** maintainability (opus), executability (sonnet)

## To user
- None.

## Writer's own calls
- No participant kind field crosses the wire or reaches Swift (D-4). The map's "the participants' kind as a part" now reads "each subject carrying its kind itself (a name or a text)", in the row and the scope entry. Nothing reads a kind today.
- The title's list keeps the name `Subjects`, widened to people or organizations (D-4), instead of `Participants`, which already means any-role persons on `EventSummary`.
- People and places keep the layer's order; only organizations are ordered by ref (D-3). Ordering people is the idea file's "participant order" question.
- The summary's title changes order for an event whose organizations' association refs and refs disagree (AC-1.1), so `ProjectionVersion` goes to 19 (D-7).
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
