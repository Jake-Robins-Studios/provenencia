# Review — S20-31 The gallery viewer shows the whole photo with the likeness outlined

**Verdict:** Fits with changes, every finding answered, no blocker open. Ready: the S20-D3 board was agreed 2026-12-16.
**Rounds:** 2. **Reviewers:** maintainability (opus), executability (sonnet)

## To user
- Agree the S20-D3 board. Answered: agreed 2026-12-16; the frames are on the plan's Board line, and the plan is `Planned` (X-1).

## Writer's own calls
- The whole view is the lead record's region and Artifact (D-1).
- The region rides on the existing `ConclusionValue.depiction` slot on `PictureDetail.record`; `PictureDetail` gains only `whole_file` (D-2, D-3). This meets the Batch 12 rule's "gains a source (… the readable region …)" in a different wire shape; STEP-9 rewords the rule. Veto it if you want a single source message.
- The Artifact's File comes from the Source records cache, whose per-Artifact map becomes a struct (D-5).
- Decodes are held by file, so likenesses from one group photo share one decode (D-8).
- STEP-8's stop thresholds: 500 ms median decode, 400 MB for three held photos.
- Version 0.85.1 → 0.86.0 (minor).
- `conclusionValueProto` maps a depiction from `Value.Depiction` and takes the crop path; its `*engine.DepictionValue` parameter goes (M-11).
- `files.LookupManyWithPaths` is added and `RelPaths` calls it (M-10).

## Round 1

### M-1 · blocker · A second depiction struct beside the existing depiction slot
`PictureSource` and `CatalogPictureSource` duplicated `ConclusionValue.depiction`, whose producer parameter in `conclusionValueProto` is dead; `add-depiction-value` forbids a second depiction struct.
**Answer:** Fixed — D-2, D-3: `conclusiondetails.Value.Depiction`, emitted as `record.recorded.depiction`; `PictureDetail.whole_file` only. The Batch 12 rule is met in substance (Go decides, the region is on `PictureDetail`); its wording is updated in STEP-9 and listed under Writer's own calls.

### M-2 · blocker · The whole-view rule in the handler
**Answer:** Fixed — D-4: `depictionvalue.WholeView` with `TestWholeView` (T-0).

### M-3 · major · S20-32 would copy the page
**Answer:** Fixed — Next adds: S20-32 adds no field; the page is `record.artifact_page`.

### M-4 · major · The tile's whole view drops what S20-32 needs
**Answer:** Fixed — `ConclusionWholePicture` holds the `CatalogFileRef`; `CatalogFileRef.viewerSource(projectDir:)` (moved down from `CatalogArtifact`) builds the `ArtifactViewerSource`.

### M-5 · major · A second per-Artifact map
**Answer:** Fixed — D-5: `Record.Artifacts map[string]ArtifactRecord`.

### M-6 · major · A third normalized-rect mapping
**Answer:** Fixed — `ArtifactRegionGeometry.documentRect`; both `ArtifactRegionCrop` mappings call it (STEP-5, T-7, a Stop condition if they do not reduce to it).

### M-7 · minor · Focus visible decided twice
**Answer:** Fixed — D-10: one `focusVisible` drives `pvFocusRing` and the outline.

### M-8 · minor · Two `files` reads
**Answer:** Fixed — D-6.

### M-9 · minor · `heldIDs` dead; `ImageDecodeLimits.artifact` a forwarder; stale policy doc
**Answer:** Fixed in part — `heldIDs` becomes `heldFiles` and its test is rewritten (T-9); `ThumbnailDecodePolicy`'s doc changes (Deletes). Declined for the forwarder: the composer and the viewer must share one limit by Batch 12's third rule, and a named function is what keeps the next change to the composer's limits from missing the viewer.

### Note (maintainability) · the VoiceOver wording
**Answer:** Declined — the user picked the option whose text was "'Whole photo, the likeness is outlined', with no position"; the plan uses that wording.

### X-1 · blocker · Blocked on an undrawn board
**Answer:** To user — the plan is correctly `Blocked — on board S20-D3`; it is not dispatched until the board is agreed.

### X-2 · blocker · Hover on the band, not the photo
**Answer:** Fixed — D-11, AC-1.2.

### X-3 · major · Outline anchor
**Answer:** Fixed — § 6 macOS: `.overlay(alignment: .topLeading)` on the framed image, `documentRect`, stroke centred (D-9).

### X-4 · major · `showsOutline` and the VoiceOver key
**Answer:** Fixed — D-10, D-12.

### X-5 · major · Held-decode edge cases
**Answer:** Fixed — § 6 macOS table and `next(for:held:)`, tested by T-10.

### X-6 · major · `heldIDs` dead
**Answer:** Fixed — with M-9.

### X-7 · major · T-2's damage
**Answer:** Fixed — T-2 names the SQL and the File row.

### X-8 · major · T-4 and T-8 fixtures
**Answer:** Fixed — T-4 reads the File id through `artifacts.Get`; T-8 gives the Swift region literal and how the picture is built.

### X-9 · major · Mac-only checks
**Answer:** Fixed — STEP-3 says it and every later step runs on the Mac.

### X-10 · major · STEP-8 input
**Answer:** Fixed — a generated noise JPEG at quality 0.9.

### X-11 · minor · Version target
**Answer:** Fixed — STEP-9: 0.85.1 → 0.86.0 and where each lives.

### X-12 · minor · `files` reads
**Answer:** Fixed — with M-8.

### X-13 · minor · `catalog-caches.md` row
**Answer:** Fixed — STEP-1 names the cell's new words; sizes left as measured (one 16-byte id per Artifact).

### X-14 · minor · Smaller gaps
**Answer:** Fixed — `whole` defaults to nil; `Artifacts` scan named; T-10 covers what is shown; Event and Place tiles noted in Reach. `ArtifactViewerModelTests` stays the named suite for the composer's load.

## Round 2

### Executability (sonnet): Ready with changes, no blockers
All round-1 answers checked against HEAD and hold.

- **X-1 · major · `documentRect` clamping and type.** Fixed. Codebase fit says `normalized: CGRect`, no clamp, which keeps both crop paths as they are; the composer already clamps when it draws.
- **X-2 · major · load and prefetch under file holds.** Fixed. § 6 macOS: a tile is unheld when `next` returns anything but `.show`; `load` shows `waiting`, never a crop in place of a pending whole photo; `prefetch` runs the same loop on the same `decodeTask` chain without touching `image`.
- **X-3 · minor · hover on a step.** Fixed. D-11: `isHovering` resets when `step.tile.id` changes. A pointer resting on the photo shows the box again on its next move.
- **X-4 · minor · zero-area region.** Fixed. D-13 needs a box with positive width and height; T-8 gains a row whose points share one `y`.
- **X-5 · minor · stale doc comment.** Fixed. STEP-3 rewords `conclusionValueProto`'s comment.
- **X-6 · minor · the paths map.** Fixed. D-6 builds the same id→path map `RelPaths` returned, with empty paths left out.

### Maintainability (opus): Fits with changes, two blockers
Round-1 answers M-1 to M-9 checked and hold.

- **M-10 · blocker · D-6 copied `RelPaths` into the handler.** Fixed. `files.LookupManyWithPaths` (new), the plural of `LookupWithPath`; `RelPaths` and `attachPictures` call it; T-11 extends `TestRelPaths`. The Precedent now names `sourceCoverThumbnails`.
- **M-11 · blocker · the depiction was mapped outside `conclusionValueProto`.** Fixed. `conclusionValueProto(v, depictionRelPath)` maps `Value.Depiction` like every other kind; `reconcilerOutcomeProto` passes the path through; the overwrite in `attachPictures` is gone; `TestConclusionValueProtoDepiction` is updated.
- **Q5 · major (information) · a second copy of the depiction literal.** Fixed. `EvidenceObservation.Depiction()` (new); `listedFromStored` and `recordReader.outcome` call it.
- **Q10 · major (information) · the depiction skill does not list `WholeView`.** Fixed. STEP-9 adds it.
- **minor · T-0's fixture.** Fixed. T-0 uses `depictionvaluetest.Region`.
- **To user · VoiceOver wording.** Declined. The user picked the option labelled "Just 'whole photo'", whose text was "'Whole photo, the likeness is outlined', with no position"; the plan uses that text. Reported to the user so they can veto.

## Cost
Plan: 4,857 words at round 1, 5,118 after round 1, 5,370 after round 2 (check-plan-docs info line), under the 5,500 warning.

| Round | Reviewer | Model | Tokens |
| --- | --- | --- | --- |
| 1 | maintainability | opus | 205k |
| 1 | executability | sonnet | 145k |
| 2 | executability | sonnet | 131k |
| 2 | maintainability | opus | 186k |
