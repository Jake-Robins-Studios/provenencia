# S19-32 — Picture drawing leaves the composer: plan review

**Plan:** [`S19-32-picture-drawing-model.md`](S19-32-picture-drawing-model.md)
**Verdict:** Fits with changes / Ready with changes after 2 rounds; every finding Fixed.
**Cost:** one round; the plan grew from 3,258 to 3,675 words (13%), from the value rules and the Decision on a draftless input.

## Round 1

### M-1 · blocker · The page rule is locked inside a class that owns a viewer
S19-12's row refuses a no-page Citation before any viewer exists. **Fixed:** D-1; the viewer-free rules (`pageCheck(viewerPage:)`, `needsPage`, `citationBoundingRegion`, `isRedrawn`, `wholeFileTitle`) are members of `DepictionDrawingInput`; Next adds names the row's read.

### M-2 · minor · The input carries a whole `CitationLocatorDraft`
**Fixed:** D-9; `citationPage` and `citationRegion`. The Stop condition now allows `CitationLocatorDraft` only through `DepictionValueDraft.locator`.

### M-3 · minor · `input.isDrawing` puts dialog state into the shared input
**Fixed:** `isDrawing` is gone; `depictionWrongPage` stays on the composer (Design, Out row).

### M-4 · minor · `add-depiction-value` needs the host contract
**Fixed:** STEP-7 writes the contract into line 14.

### X-1 · blocker · `drawBlocked` must work with no draft
**Fixed:** D-3; the input is never nil and `draft` is optional; T-1 and T-3 cover the draftless reads.

### X-2 · major · `image(for:)` and the cut key with no input
**Fixed:** by D-3 the input always exists; `cutKey` reads `input.artifactID`; Edges says the save path passes its draft explicitly.

### X-3 · major · `commit` drops a page stamp when `setRegion` fails
**Fixed:** D-4; `DepictionCommit` is a struct carrying the stamp with or without a draft, so today's order holds.

### X-4 · major · Members neither moved nor kept
**Fixed:** D-5 lists `currentDepictionDraft`, `isExistingCitation`, `depictionCitationLocator`; Design names the new reads of `canSaveDepictionCitationPage`.

### X-5 · minor · Current state rows
**Fixed:** the readers row says what stays; 48 tests, about 67 reads.

### X-6 · minor · Loose paths and sweep
**Fixed:** STEP-1 and STEP-7 give full paths; the DoD sweep names the rename list; STEP-1's check notes nothing is rewired yet.

### X-7 · minor · Small choices
**Fixed:** STEP-3 says where `attach` goes and its fallback; D-10 says how `savedDraft` is read; STEP-6 names the draft initializer, the unloaded viewer and the region helper; AC-1.1 no longer needs a cuttable viewer.

## Round 2

Both reviewers confirmed the round-1 answers against the code and raised the same new blocker, in text round 1 added.

### M-5 / X-1 · blocker · `isRedrawn` is true on every non-picture edit
`propertyBaseline` is never nil, so `savedDraft` was set on a Name or Date edit while `draft` was nil, and the edit save would cut an empty region and throw. **Fixed:** D-10; `savedDraft` is set only for a picture edit; one rule, `DepictionValueDraft.isRedrawn(from:)`, which the input calls and the edit save calls on its own values (STEP-3); T-4 adds the draftless and empty-draft cases.

### X-2 · blocker · The moved `dialogBase() == .edit` guards
**Fixed:** D-10 and Design: each becomes `input.savedDraft != nil`; T-4 adds the authoring case (no `savedDraft` → needs a cut).

### X-3 · major · `depiction.isRedrawn` does not exist
**Fixed:** by M-5; the save calls the draft's rule.

### X-4 · minor · The stored closure and observation
**Fixed:** Design: the read closure is `@ObservationIgnored`, as `CitationMetadataSheetModel`'s closures are.

### X-5 · minor · Fixture inputs
**Fixed:** T-2 names the capabilities values; T-4 says the draft has a valid region.

**Verdict:** Fits with changes / Ready with changes once fixed. The cap is two rounds; no finding is open. The plan grew from 3,258 to about 3,800 words (17%) across both rounds, all of it decisions the reviewers found missing; trimmed back by folding D-5 into the rename list and shortening What stays and Edges.
