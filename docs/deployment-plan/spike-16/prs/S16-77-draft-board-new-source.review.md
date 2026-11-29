# Review — S16-77 A draft board for a new Source

**Verdict:** Fits with changes — Ready with changes. Every blocker Fixed; nothing To user: Planned
**Rounds:** 2. **Reviewers:** maintainability (opus), executability (sonnet)

## To user
None.

## Writer's own calls
- `CopyInput` keeps `Metadata bool` beside the new `MetadataDraft` until S16-75 (D-7). Replacing the bool now would make an unticked copy carry the original's dismissals and order.
- An existing Source owner's draft board is served (D-6): dropping the refusal is the generic rule, and `TestDraftBoardMatchesApply` pins it.
- The read does not validate the sent date (D-3): a date counts when it prints, as a stored one does.
- The response carries `date_requirement` now (D-9), though Swift maps it only in S15-42, as `GetSourceWorkspaceResponse.date_requirement` today.
- The map scope entry's "Swift's `getDraftMetadataBoard` and its two callers take the new shape" was rewritten: S15-74 already did that, and S16-75 is the first caller of level `source`.

## Round 1

### M-1 · blocker · The new Source's date is built inline, beside the one function that builds a Source date
**Answer:** Fixed. `sources.CitationDateOf` *(new)* settles and wraps; `CitationDate` calls it; the board calls it (D-3, §6 Go core, Codebase fit).

### M-2 · blocker · The read and the copy write combine "seed plus draft" in different orders, and T-2 checks a test-only copy of the write
**Answer:** Fixed, in a wider form than proposed: `sourcemetadata.OverlayTx(tx, base, over)` (normalize `over`, then `Overlay`) is the one composition, called by `apply`, `ListDraftWorkspace` in every mode, and `sourcecopy.Copy` (D-4, D-7). T-2 writes through the same call.

### M-3 · major · Group the three new-Source fields into one optional value
**Answer:** Fixed. `DraftBoard.NewSource *NewSource{SourceTypeID, SeedSourceID, Date, DateMark}` (D-1); the pairing refusals went.

### M-4 · minor · A seed at every level serves a caller no map row names
**Answer:** Fixed. The seed is `NewSource.SeedSourceID` (D-2); a seed at other levels is an Out line, not planned. The wire field is `seed_source_id`.

### M-5 · minor · The doc sweep misses the old wording
**Answer:** Fixed. §9 sweep names the three exact phrases; **Deletes** gives each replacement.

### M-6 · minor · Facts written twice
**Answer:** Fixed. D-8 points at T-2 and T-5; the parsers live in §6 FFI only; the Precedent paragraph is cut to the two things to copy.

### M-7 · nit · `ListWorkspace` and `ListDraftWorkspace` return different shapes
**Answer:** Logged; D-5 has the doc line.

### X-1 · major · The T-1 and T-2 world cannot build the types they name
**Answer:** Fixed. T-1 is `seededWorld` plus `runFieldCreate` for Leaf and Parish; `testType` with no suggested fields; the needed-dismissed case uses a draft layout row on Newspaper item's needed `published_in`.

### X-2 · major · The DoD sweep cannot pass as worded
**Answer:** Fixed. The sweep looks for the three old phrases only, and checks the one proto comment by name.

### X-3 · major · D-3's "half-typed date still counts as present" is unverified
**Answer:** Fixed. Checked `datevalue.CitationDisplay` (a point with no year and no phrase prints "") and `citationformat.printed` (answered = unknown or printed text). D-3 now says the date counts when it prints, AC-1.5 gains "point with no year → not met", and a Stop condition covers it.

### X-4 · minor · A malformed type id on the Go API has no mapping
**Answer:** Fixed. D-1: 16 bytes required before the read.

### X-5 · minor · STEP-1 is too big, and the `buildBoards` change is described only by its effect
**Answer:** Fixed. STEP-1 (overlay, Board return, Source owner) and STEP-2 (new Source) are split; §6 Go core gives the `buildBoards` shape.

### X-6 · minor · The docs steps leave the wording open and cite the wrong section
**Answer:** Fixed. STEP-8 cites § 5.4 and § 4.2 and gives both new sentences.

### X-7 · minor · Test gaps and unspecified helpers
**Answer:** Fixed. T-3 adds the no-draft = `ListWorkspace` assert. T-8 runs in STEP-5's check. The seed is limited to Source (M-4). T-5 counts with `SELECT COUNT(*) FROM sources`, and its board case names the type, draft and date. §8 opens with the date constructors. T-6 gives the field-id lookup.

### X-8 · minor · Checks the reviewer could not run here
**Answer:** Logged. The plan's **Runs on** line already says so; a Stop condition covers a different `protoc`.

## Round 2

Every round-1 answer was checked against the code and holds (M-5 in part: see M-8).

### X-9 · blocker · STEP-1's check cannot pass: the "Source draft with none" refusal row breaks
**Answer:** Fixed. STEP-1 keeps one refusal (`b.Owner == nil && len(st.ups) == 0` is `ErrInvalid`) until STEP-2 replaces it with D-1's rule.

### M-8 · blocker (with X-10, major) · STEP-8 keeps the sentence the sweep says must be gone; one sweep phrase can never match
**Answer:** Fixed. § 5.4's opening stays. **Deletes** and the sweep now name its replaced ending and "the one rule `Apply` writes through". The handler and proto comments are checked by name. The doc text names `OverlayTx`.

### X-11 · minor · "any of the four is set" is ambiguous
**Answer:** Fixed. D-9 gives the presence condition.

### X-12 · minor · Test-world details
**Answer:** Fixed. In T-1, `runFieldCreate` returns two values and one shared original carries `parish`. T-6 uses `seededSourceOfType`. T-7 reads the type id through `GetSourceWorkspace`. T-5 builds its `CopyInput`. The sweep's line-split phrase is replaced by a check by name.

### Not raised (logged)
- `Overlay` stays exported beside `OverlayTx`. It is S15-74's pure, tested API. Making it unexported is a refactor this plan does not need.
- The name `NewSource` reads like a constructor. It is kept because it matches `DraftBoard`'s mode wording.

## Cost
Plan: 5,584 words at round 1, 6,132 at the verdict.

| Round | Reviewer | Model | Tokens |
| --- | --- | --- | --- |
| 1 | maintainability | opus | 151k |
| 1 | executability | sonnet | 181k |
| 2 | maintainability | opus | 156k |
| 2 | executability | sonnet | 158k |
