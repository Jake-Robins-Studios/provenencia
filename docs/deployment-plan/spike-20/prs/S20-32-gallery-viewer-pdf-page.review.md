# Review — S20-32 A likeness from a PDF shows its page

**Verdict:** Fits with changes — Ready with changes. Every finding answered; no blocker open; the S20-D4 board was agreed 2026-12-17, so the plan is `Planned`.
**Rounds:** 2. **Reviewers:** maintainability (opus), executability (sonnet)

## To user
- How the app knows photo from page (M-1). Answered 2026-12-17: the engine sends everything the app needs; the app's own checks are do-no-harm only (never crash, never run anything). The plan now sends `PictureDetail.whole_page` (D-3, D-4).
- Agree the S20-D4 board (X-1). Answered: the user handed over the board on 2026-12-17; its frames are on the plan's Board line. The board's photo value is S20-D3's draft wording; the plan keeps the shipped copy.

## Writer's own calls
- Which types have pages is a `paged` column of `mediatypes`' stored-type table, read by `mediatypes.Paged` (D-2).
- `WholeView` returns the page to draw beside ok (D-1); a PDF Citation with no cited page has no whole view.
- The page renders at `ArtifactRegionCrop`'s existing cap (2048 px long edge, 4 px/pt) through one draw shared with the crop's `pageBox` (D-5, D-9).
- Holds are keyed by a typed `HeldFile(relPath, page)` (D-6); a page render rides the one decode chain as a `BoundedImageDecode.Decoded` (D-7).
- STEP-6's stop threshold: 500 ms median render of a scanned letter page.
- Version 0.90.0 → 0.91.0 (minor).

## Round 1

### M-1 · blocker · The tile decides photo or page from the media type
Swift's `ArtifactViewerKind.classify` beside Go's new `mediatypes.Paged`: two classifiers for one fact, against Batch 12's first rule, with no pin.
**Answer:** To user → Fixed — the user chose the engine (2026-12-17). D-1 returns the page; D-3 adds `PictureDetail.whole_page = 6`; D-4 copies it into `ConclusionWholePicture.page` with no `classify` call; Edges "Do no harm" lists the app's refusals. The map's Batch 12 rule, row and scope entry say `whole_page`.

### M-2 · minor · Doc comments the PR makes false
**Answer:** Fixed — STEP-3, STEP-4, STEP-5 name the doc comments to reword (`ArtifactRegionCrop`, `ConclusionWholePicture`, `ConclusionDetailPicture.whole`, `Held`, `next(for:held:)`, `spokenValue`, `BoundedImageDecode.Decoded`); STEP-7 rewords the design's Shape 1.

### M-3 · minor · Facts stated twice
**Answer:** Fixed — D-5, D-6, D-7 now state the choice and point at Codebase fit and § 6 macOS.

### X-1 · blocker · The gating board does not exist
**Answer:** To user → answered 2026-12-17: board agreed; status `Planned`.

### X-2 · major · PP requirements cited, not copied
**Answer:** Fixed — § 6 macOS lists PP-1 to PP-5 and PP-W1.

### X-3 · blocker · `pageImage`'s contract
**Answer:** Fixed — Codebase fit gives `pageImage(source:pageIndex:normalized: CGRect)`, ending in `scaledToFit`, and its nil cases.

### X-4 · major · `pageDecode` and `decode(_ work:)`
**Answer:** Fixed — § 6 macOS gives the closure type, the `Decoded` construction and that the frame reads the held pixel size (`imageContent` calls `fitted(pixels)`).

### X-5 · major · Hold and `next` shapes
**Answer:** Fixed — § 6 macOS states `held: [HeldFile: Held]`, `heldFiles: Set<HeldFile>`, `next`'s signature and the raster branch's limits.

### X-6 · major · Spoken value
**Answer:** Fixed — `spokenValue: LocalizedStringResource`; the viewer's arm is given; T-4 compares through `L10n.string`.

### X-7 · minor · Test details
**Answer:** Fixed — the Tests row names `ArtifactFileFixtures.swift`; T-2 states the fixture's page and the deliberate damage; T-8 gives the source and relPath.

### X-8 · minor · Swift checks need the Mac
**Answer:** Logged — STEP-3 says so.

### X-9 · minor · STEP-1's check fails until T-3 changes
**Answer:** Fixed — T-3 moves into STEP-1.

### X-10 · minor · Locked PDF; noise generation
**Answer:** Fixed — Edges says a locked PDF draws blank as `pageBox` cuts it today; STEP-6 says how the noise JPEG is made.

## Round 2

Both reviewers checked every round-1 answer against the code and found it holds; no new blocker.

### M-2 (re-check) · minor · Three more doc comments in the viewer
`heldFiles`, `ConclusionPictureImage.decoded` and `load()` still say "photo" and "path".
**Answer:** Fixed — added to STEP-4's doc-comment list.

### X-11 · minor · T-8's fixture call lacks `projectDir:`
**Answer:** Fixed — T-8 passes `ArtifactFileFixtures.uniqueProjectDir()`.

### X-12 · minor · `tiles(_:whole:)` has no page
**Answer:** Fixed — STEP-4 gives the helper's new parameter type.

### X-13 · minor · A refused page's empty VoiceOver value
**Answer:** Fixed — T-6 gains the row.

### X-14 · minor · `uint32` conversion
**Answer:** Fixed — FFI says `WholePage: uint32(page)`.

### X-15 · nit · Four `MARKETING_VERSION` lines
**Answer:** Fixed — STEP-7 says every line.

Note from the maintainability reviewer for ship-pr's security and performance reviewer: only the render's output is capped, not a PDF page's content; `pageBox` has the same gap today.

## Cost
Plan: 4,149 words at round 1, 4,573 at the verdict (check-plan-docs info line), 10% growth, within the review-plan limit.

| Round | Reviewer | Model | Tokens |
| --- | --- | --- | --- |
| 1 | maintainability | opus | 139k |
| 1 | executability | sonnet | 109k |
| 2 | maintainability | opus | 141k |
| 2 | executability | sonnet | 96k |
