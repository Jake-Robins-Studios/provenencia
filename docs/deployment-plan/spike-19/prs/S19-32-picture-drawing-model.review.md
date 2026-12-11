# S19-32 — Picture drawing leaves the composer: plan review

**Plan:** [`S19-32-picture-drawing-model.md`](S19-32-picture-drawing-model.md)
**Verdict:** round 1 — maintainability Fits with changes, executability Not ready; every finding Fixed. No round 2: the one blocker of each lens was answered by reshaping the input value, which both reviewers proposed.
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
