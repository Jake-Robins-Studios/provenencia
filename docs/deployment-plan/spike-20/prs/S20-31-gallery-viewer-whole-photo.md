# S20-31 — The gallery viewer shows the whole photo with the likeness outlined

**Status:** Blocked — on board S20-D3
**Spike / slice:** Spike 20 · Batch 12 — The whole picture in the gallery viewer
**Map row:** [`../deployment-plan.md`](../deployment-plan.md#pr-map)
**Brief:** [S20-D3](../design/S20-D3-likeness-viewer-whole-photo.md), board not yet agreed
**Board:** not yet drawn. The Person Detail board (only the user can open it), section "Likeness viewer — the whole photo", frames `lv-1a`, `lv-1b`, `lv-2`, `lv-3`. § 6 macOS describes each frame in words
**Depends on:** S20-D3
**Blocks:** S20-32
**Branch:** `s20-31-gallery-viewer-whole-photo`
**Version bump:** minor — a new view of an existing screen and an additive proto field old clients ignore ([`docs/versioning.md`](../../../versioning.md))
**Skills to load:** [`add-ffi-handler`](../../../../.agents/skills/add-ffi-handler/SKILL.md), [`add-depiction-value`](../../../../.agents/skills/add-depiction-value/SKILL.md), [`add-ui-component`](../../../../.agents/skills/add-ui-component/SKILL.md), [`add-localized-string`](../../../../.agents/skills/add-localized-string/SKILL.md), [`add-swift-test`](../../../../.agents/skills/add-swift-test/SKILL.md)
**Rules that bind:** `.cursor/rules/go-tests.mdc`, `.cursor/rules/macos-client.mdc`, `.cursor/rules/macos-l10n.mdc`, `.cursor/rules/design-system-layers.mdc`, `.cursor/rules/swift-tests.mdc`, `.cursor/rules/versioning.mdc`
**Context:** [the design](../gallery-viewer-whole-image.md); working rules "(Batch 12) Go decides whether a picture has a whole view", "(Batch 12) The outline is the user's 2026-12-03 call", "(Batch 12) The viewer loads a source as the composer does"; the map's [S20-31 scope entry](../deployment-plan.md#s20-31--the-gallery-viewer-shows-the-whole-photo-with-the-likeness-outlined); bar 24
**Planned:** 2026-12-16 against `main` @ `9d51c48`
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

A likeness opened from a Person page's gallery shows the whole photo it was cut from, fitted, and outlines the likeness while the pointer is over the photo, so the researcher can pick the person out of a group. With macOS Keyboard navigation on, the outline also shows while the photo has keyboard focus; VoiceOver says the photo is whole and the likeness outlined. When Go gives no whole view (a region that can no longer be read, a PDF, a file that is not an image) or the decode refuses, the viewer shows the crop as today.

**Why now.** The user asked for it on 2026-12-03 ([the design](../gallery-viewer-whole-image.md)); Batch 12 took it in on 2026-12-11. S20-32 adds PDF pages on top of this source.

**What stays.** The gallery tiles (the crop). The viewer's panel, title row, counter, step buttons, record row, footer and band height. Event and Place galleries, which have no viewer.

## 2. User stories

**US-1.** As a researcher, when I open a likeness cut from a group photo, I see the whole photo with the likeness outlined, so I can tell which person it is.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-1.1 | A likeness drawn on a PNG or JPEG Artifact, its region readable | `GetConclusionDetail`'s picture carries `source`: the Artifact File's `objects/…` path, media type, type identifiers and the region JSON as stored |
| AC-1.2 | That likeness opened in the viewer | The band shows the whole photo, fitted; no outline while the pointer is off it |
| AC-1.3 | The pointer moves over the photo | A 2pt accent box is drawn on the region's bounding box; it goes when the pointer leaves |
| AC-1.4 | Region points (0.1, 0.1), (0.4, 0.1), (0.4, 0.5) on a photo drawn 600 × 400pt | The box is the rect x 60, y 40, w 180, h 160 in the image's frame |
| AC-1.5 | Stepping to a neighbour cut from the same photo | The same photo shows at once (no second decode), outlined on the neighbour's box |

**US-2.** As a keyboard or VoiceOver user, I get the same help without a pointer.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-2.1 | Keyboard navigation on in System Settings, the photo has keyboard focus | The outline shows with the focus ring |
| AC-2.2 | Keyboard navigation off, the viewer opens (focus on the photo) | No outline until the pointer is over the photo |
| AC-2.3 | VoiceOver on the whole photo | Label as today ("Likeness 2 of 7, from …"), value "Whole photo, the likeness is outlined" |

**US-3.** As a researcher, a likeness with no whole view still shows.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-3.1 | The Citation's page is changed to 2 after the likeness was drawn on page 1 | The picture is still listed with its crop path; `source` is absent; the viewer shows the crop, no outline, VoiceOver value empty |
| AC-3.2 | The Artifact's File is a PDF | `source` is absent; the crop shows |
| AC-3.3 | `source` present but the file is missing, or declares an edge over 65,535 | The viewer shows the crop; if the crop also refuses, the mark and "Image unavailable" as today |
| AC-3.4 | `source.region_json` does not parse in Swift as a normalized region | The tile has no whole view; the crop shows |

## 3. Scope

| In | Covered by |
| --- | --- |
| Go: the picture's source, from cached records, empty when there is no whole view (LV-1, Batch 12's first rule) | STEP-1, STEP-2, STEP-3, AC-1.1, AC-3.1, AC-3.2 |
| Swift: the source reaches the tile as a whole view with its outline box | STEP-4, STEP-5, AC-3.4 |
| The viewer decodes the whole photo with the composer's limits, falls back to the crop, holds decodes by file (LV-1, LV-4, LV-5) | STEP-6, AC-1.2, AC-1.5, AC-3.3 |
| The outline on hover and on keyboard focus (LV-2, LV-3) | STEP-7, AC-1.3, AC-1.4, AC-2.1, AC-2.2 |
| VoiceOver value (LV-6) | STEP-7, AC-2.3 |
| Wide: the band as today (LV-W1) | STEP-7, manual check 4 |
| Measure the full decode at Scale | STEP-8 |

| Out | Home |
| --- | --- |
| A PDF page in the viewer | S20-32 |
| A zoom to the region, pan, a crop/whole toggle, a dimmed surround | not planned (user, 2026-12-03) |
| Tiles showing the whole photo | not planned (user, 2026-12-03) |
| A downsampled decode or a larger memory budget | not planned unless STEP-8's Stop condition fires; then the user decides |
| Whether JPEG orientation is right everywhere | [`docs/ideas/depictions-and-likenesses.md`](../../../ideas/depictions-and-likenesses.md) |
| A viewer for Event and Place galleries | not planned |

## 4. Current state

| Area | Where | Today |
| --- | --- | --- |
| Proto | `api/proto/engine.proto` `PictureDetail` | `image_rel_path`, `record`, `preferred`, `leads`; no source |
| Handler | `api/ffi/handlers/conclusion_detail.go` `attachPictures` | One `files.RelPaths` over the lead and the picture images; builds `PictureDetail` with no source |
| Detail | `core/database/conclusiondetails/conclusiondetails.go` `Outcome`, `recordReader.outcome` | `outcome` reads `obs` (a `graphcache.EvidenceObservation`, which carries the readable `DepictionRegion`) and `r.recs.Artifact` (Source, label); neither the region nor the Artifact's File reaches `Outcome` |
| Records | `core/database/sources/records.go` `Record`, `RecordIndex`, `sqlRecordArtifacts`, `loadRecords` | Holds each Artifact's label only (`SELECT id, source_id, label FROM artifacts`); `artifacts` rows report `ReadSourceRecords` on any change (`core/database/effects/registry.go` `"artifacts"`), so a new column is patched by the same `Apply` |
| Effects doc | `core/database/effects/registry.go` `ReadSourceRecords` comment | "its Artifacts' labels" |
| Readable | `core/database/graphfill/load.go` `loadGraphObservations` | Region already through `depictionvalues.FromJoin` → `depictionvalue.Readable`: empty when off the Citation's page |
| Media types | `core/ingest/mediatypes` `TypeIdentifiers` | Non-nil exactly for the stored image types |
| Wire helper | `api/ffi/handlers/sources.go` `fileRefProto` | Builds `SourceFileRef` with path, media type and type identifiers |
| Swift model | `macos/App/Platform/GenealogyStore.swift` `CatalogPicture`, `CatalogFileRef` | No source |
| Mapping | `macos/App/Platform/GoStore.swift` `getConclusionDetail` (the `pictures:` map), `mapFile` | No source |
| FakeStore | `macos/App/Platform/FakeStore.swift` | Builds no `CatalogPicture`; nothing to change |
| Tiles | `macos/App/Features/Conclusions/ConclusionDetailGallery.swift` `ConclusionDetailPicture`, `ConclusionDetailGallery.tiles(from:…)` | Crop path only |
| Viewer | `macos/App/Features/Conclusions/ConclusionPictureViewer.swift` `ConclusionPictureViewer.load`, `prefetch`, `decode`, `store`, `imageContent`, `imageArea`; `ConclusionPictureImage`; `ConclusionPictureStep.heldIDs` | Decodes the crop under `ThumbnailDecodePolicy.limits`; holds decodes by tile id; no outline; accessibility value only for refused |
| Composer decode | `macos/App/Features/ArtifactViewer/ArtifactViewerModel.swift` `load` | `BoundedImageDecode.decode(url:limits: ImageDecodeLimits(typeIdentifiers: source.typeIdentifiers))` |
| Limits | `macos/App/Platform/ImageHeaderDecode.swift` `ImageDecodeLimits` | Memberwise; defaults `maxEdge = BoundedImageDecode.maxEdge`, `maxBytes = nil` |
| Region parse | `macos/App/Features/ArtifactViewer/CitationLocatorDraft.swift` `CitationLocatorDraft.decode`; `ArtifactRegionGeometry.boundingRect(of:)` | Parse a region and its bounding box; `ArtifactRegionCrop.boundingBox` cuts the crop to that same box |
| Copy | `macos/App/Platform/L10n.swift` `L10n.Conclusions.likenessViewer*` | No whole-photo value |
| Tests | `api/ffi/handlers/conclusion_detail_test.go` `TestGetConclusionDetailListsPictures`, `TestGetConclusionDetailWarmReadsNoReconcilerOrGallerySQL` (warm open reads no `artifacts`, `depiction_values`); `core/database/conclusiondetails/conclusiondetails_test.go` `TestForEntityPictures`; `core/database/sources/records_test.go` `TestRecordsBuild`, `TestRecordsApply`; `macos/ProvenenciaTests/ConclusionPictureStepTests.swift` | Cover the crop path only |

**Precedent.** `api/ffi/handlers/thumbnails.go` `ListWorkspaceThumbnails` goes Artifact → `FileID` → `files` the way the source does; copy the File lookup, not its `artifacts.GetMany` (D-2). `ArtifactViewerModel.load` is the decode to share (D-6).

## 5. Decisions

| ID | Decision | Why | Rejected |
| --- | --- | --- | --- |
| D-1 | The source is the lead record's: the region of `PictureDetail.record`'s Observation, on its Citation's Artifact | The tile already opens that record; every record of one picture shares its image File | Searching the picture's other records for a readable region — a second rule for which record a picture names |
| D-2 | The Artifact's File comes from the Source records cache (`sources.Record.ArtifactFiles`), read in `recordReader.outcome` beside the label | A warm open reads no `artifacts` row (`TestGetConclusionDetailWarmReadsNoReconcilerOrGallerySQL`); `artifacts` changes already patch that entry | `artifacts.GetMany` in the handler — breaks the warm-read rule |
| D-3 | `Outcome` gains `DepictionRegion` and `ArtifactFileID`; `PictureTile` is unchanged | `Outcome` already carries the record's Artifact words; one home | New fields on `PictureTile` — a second copy of record facts |
| D-4 | The handler decides the whole view in `pictureSource`: present only when the region is non-empty, the File row reads, its path is non-empty and `mediatypes.TypeIdentifiers` is non-nil | Batch 12's first rule: Go decides, the app has no media-type branch | A Swift check of the media type |
| D-5 | The wire reuses `SourceFileRef` inside a new `PictureSource { file, region_json }`; S20-32 adds the page to `PictureSource` | `SourceFileRef` already carries path, type and identifiers; Swift maps it with `mapFile` | Flat fields on `PictureDetail` — S20-32 would add a fourth |
| D-6 | The whole photo decodes through `BoundedImageDecode.decode` with `ImageDecodeLimits.artifact(typeIdentifiers:)`, which `ArtifactViewerModel.load` also uses; the crop keeps `ThumbnailDecodePolicy.limits` | Batch 12's third rule; one named limit keeps the two from drifting | Copying the memberwise init in the viewer |
| D-7 | Fallback order: whole photo, then crop, then the mark; a refused whole photo is remembered for the held window so a step back does not retry it | AC-3.3; a retry of a refused file costs a read per step | Retrying every time |
| D-8 | The viewer holds decodes by file path, not tile id; the held paths are the held tiles' whole and crop paths (`ConclusionPictureStep.heldFiles`) | Neighbours cut from one group photo share one decode (AC-1.5) | Holding by tile id — three copies of one 6000 × 4000 photo |
| D-9 | The outline is the region's bounding box (`ArtifactRegionGeometry.boundingRect`), stroked 2pt `PVColor.accent`, no fill | "A square around the region" (user, 2026-12-03); the same box the crop was cut to; the composer's stroke | The drawn polygon — reads as the composer's editor |
| D-10 | The outline shows while hovering, or while the photo has focus and `NSApp.isFullKeyboardAccessEnabled` is true (user, 2026-12-16) | The photo takes focus on every open; focus alone would show it to mouse users | Outline on focus always; always shown |
| D-11 | VoiceOver: the image's value is "Whole photo, the likeness is outlined" when the whole photo shows; no position (user, 2026-12-16) | The user's choice | A nine-place position word |
| D-12 | A region that does not parse in Swift (`CitationLocatorDraft.decode(_:).region == nil`) or an empty `file.rel_path` leaves the tile with no whole view | The viewer cannot place a box it cannot read | Showing the whole photo with no outline |
| D-13 | Decode at full size under the composer's limits; STEP-8 measures at Scale and reports, it does not tune | Batch 12's third rule | A downsampled decode now |

**Rules this plan bends.** None.

## 6. Design

### Codebase fit

| New *(this PR adds)* | Kind | Closest existing | Why not reuse or extend it |
| --- | --- | --- | --- |
| `PictureSource` *(new)*, `PictureDetail.source = 5` *(new)* | proto | `SourceFileRef`, `DepictionValue` | Wraps `SourceFileRef`; `DepictionValue` is the crop's region and image, not the Artifact's File |
| `sources.Record.ArtifactFiles` *(new)*, `RecordIndex.ArtifactFile(id []byte) []byte` *(new)* | field, func | `Record.ArtifactLabels`, `RecordIndex.Artifact` | Extends the same entry and scan; `Artifact`'s signature stays for its callers |
| `conclusiondetails.Outcome.DepictionRegion`, `.ArtifactFileID` *(new)* | fields | `Outcome.ArtifactLabel`, `.ArtifactPage` | Same place, same source (`obs`, `r.recs`) |
| `pictureSource(f files.File, region string) *engine.PictureSource` *(new)* in `conclusion_detail.go` | func | `fileRefProto` | Calls it; adds the whole-view rule (D-4) |
| `CatalogPictureSource` *(new)*, `CatalogPicture.source` *(new)* | type, field | `CatalogDepictionValue` | That is the crop's value |
| `ConclusionWholePicture` *(new)*: `relPath`, `typeIdentifiers`, `outline: CGRect`; `init?(_ source: CatalogPictureSource)`; `ConclusionDetailPicture.whole` *(new)* | type, field | `ArtifactViewerSource` | That carries a media type for `classify`; the viewer needs the box and no kind |
| `ImageDecodeLimits.artifact(typeIdentifiers:)` *(new)* | static func | `ThumbnailDecodePolicy.limits` | The composer's limits, named once (D-6) |
| `ConclusionPictureStep.heldFiles` *(new)* | property | `heldIDs` | Maps held tiles to paths (D-8); `heldIDs` stays |
| `ConclusionPictureImage.outlineRect(_:in:)` *(new)* | static func | `ArtifactRegionGeometry.documentPoint` | Box in the fitted frame; one line over a CGRect |
| `L10n.Conclusions.likenessViewerWholePhoto` *(new)* | key | `likenessViewerImageUnavailable` | Its sibling value |

**Builds on.** The Source records whole entry and its `ReadSourceRecords` patch; `depictionvalue.Readable` through graphfill; `fileRefProto`; `BoundedImageDecode`; `CitationLocatorDraft.decode`.
**Deletes.** `ConclusionPictureViewer`'s tile-keyed `decoded` dictionary and the tile-id filter in `load` (replaced by the file-keyed hold, D-8).
**Next adds.** S20-32 adds `int32 artifact_page` to `PictureSource`, sets it for a PDF in `pictureSource`, and renders that page where the viewer decodes the whole photo; the fallback order and the outline stay.

### Reach

| New path or state | Destination | Checked |
| --- | --- | --- |
| A tile with a whole view | `ConclusionPictureViewer.load`, `imageContent` | `.task(id: step.tile.id)` reloads on each tile; a state for another tile shows `waiting` (`ConclusionPictureImage.shown(for:)`) |
| A whole photo shared by two held tiles | the file-keyed hold | Pruned to `heldFiles` on each load, so a step away drops it |
| The gallery changes under the open viewer (a picture leaves) | `ConclusionPictureViewerItem.resolved` | Unchanged; the new tile loads through the same path |

### Scale

At the map's Scale: one full decode for the picture shown and one for each held neighbour; a 6000 × 4000 JPEG is 24 MP, about 96 MB decoded at 8 bits. Three distinct photos hold about 290 MB; neighbours from one photo hold one copy (D-8). `maxDecodePixels` (64 MP) caps any one decode. Go: one more cached map read per picture and one `files.LookupMany` over the pictures' Artifact Files (a gallery's tile count, unbounded as today; same order as the existing `RelPaths`). STEP-8 measures the Swift side.

### Edges

- **Assumptions.** The region is normalized to the upright decoded image: the composer drew it on `BoundedImageDecode`'s upright raster, and the viewer decodes through the same call (D-6); T-7 holds the box mapping. `heldIDs` has at most three tiles; `heldFiles` at most six paths.
- **Neighbors.** A raster Artifact with a readable region → source (T-1). Same Artifact, region off its Citation's page → no source, picture still listed with its crop (T-2). A PDF Artifact → no source (T-2). A fileless Artifact cannot hold a region; `ArtifactFileID` nil → no source (T-1's table, a Go unit case in T-4).
- **Removed inputs.** A Citation page change (`UpdateCitation`) refreshes the graph's records, and the open Person page re-reads through its graph input; T-3 reads after the update on the same open catalog.
- **Other writers.** `artifacts` file attach reports `ReadSourceRecords` (T-5). A crop or region redraw replaces the depiction value; the picture's image changes and the page re-reads as today.
- **Untrusted size.** A file declaring a huge edge is refused by `ImageHeaderDecode.admit` before decoding (AC-3.3); a region's points are capped by `locator.MaxRegionPoints` in Go.

### Schema

None — no catalog change.

### Go core

| Package | Change |
| --- | --- |
| `core/database/sources` | `sqlRecordArtifacts` selects `file_id`; `loadRecords` fills `Record.ArtifactFiles` (never nil; an Artifact with no file is absent); `RecordIndex.ArtifactFile` returns a copy, nil when none |
| `core/database/conclusiondetails` | `recordReader.outcome` sets `Outcome.DepictionRegion = obs.DepictionRegion`, `Outcome.ArtifactFileID = r.recs.ArtifactFile(obs.ArtifactID)` |
| `core/database/effects` | `ReadSourceRecords` comment: "its Artifacts' labels and files" |

### FFI

`api/proto/engine.proto`:

```proto
// PictureSource is the whole file a picture was cut from, with the region the
// viewer outlines. Absent when the picture has no whole view (S20-31).
message PictureSource {
  SourceFileRef file = 1;
  string region_json = 2; // as stored; passed depictionvalue.Readable
}
// in PictureDetail:
  PictureSource source = 5;
```

`attachPictures` collects each picture's `Record.ArtifactFileID`, calls `files.LookupMany` once for them, and, for a picture whose File is in the result, sets `Source: pictureSource(f, l.Record.DepictionRegion)`; a picture whose File is absent has no source. `pictureSource` returns nil unless D-4 holds, else `{File: fileRefProto(f, files.ReadRelPath(f)), RegionJson: region}`. The existing `RelPaths` call is unchanged. Regenerate with `./scripts/generate-proto.sh`.

### macOS

Frames, in words (brief S20-D3):

- `lv-1a` Regular: the viewer over the Person page, "2 / 5"; the band holds a 3:2 group photo fitted and centred; the pointer is over it and a 2pt accent box surrounds the second person from the left. `lv-1b` Wide: the same at the Wide panel width, band 950pt.
- `lv-2` the band alone three times: pointer off (no box), pointer over (box), keyboard focus (focus ring and box); a note gives the VoiceOver copy.
- `lv-3` the band on "3 / 5": the same photo, the box on the middle person.

| Building block | Component | Home | Notes |
| --- | --- | --- | --- |
| Likeness viewer | `PVPanel` (snowflake) | `ConclusionPictureViewer.swift` | Unchanged chrome |
| Whole photo | SwiftUI `Image(nsImage:)` | `imageContent` `.decoded` | The same fitted frame (`ConclusionPictureImage.frame`) |
| Outline | `Rectangle().stroke(PVColor.accent, lineWidth: 2)` overlay, `.allowsHitTesting(false)` | `imageContent` | Placed at `outlineRect(outline, in: frame)`; drawn only when `showsOutline` (D-10) |
| Hover | `.onHover` on `imageArea` | `@State isHovering` *(new)* | |
| Crop fallback, mark, spinner | as today | `imageContent` | |

`ConclusionPictureImage.decoded` gains a fourth value, `outline: CGRect?` (normalized; nil for the crop). States: waiting and refused as today. Accessibility: label as today; value per D-11, "Image unavailable" when refused, empty for the crop.

### Strings

L10n key *(new)*: `L10n.Conclusions.likenessViewerWholePhoto` = "Whole photo, the likeness is outlined" (`conclusions.person.likenessViewer.wholePhoto`, comment "Accessibility value of the likeness viewer's image when it shows the whole photo the likeness was cut from"). Removed: none.

## 7. Steps

**STEP-1 — Source records hold each Artifact's File**
Files: `core/database/sources/records.go`, `core/database/sources/records_test.go`, `core/database/effects/registry.go` (comment), `docs/catalog-caches.md` (the `sources.records` row: "every Artifact with its label and File").
Do: per Go core. Add T-5.
Check: `scripts/test.sh go ./core/database/sources` passes.

**STEP-2 — A gallery record carries its region and Artifact File**
Files: `core/database/conclusiondetails/conclusiondetails.go`, `conclusiondetails_test.go`. Skill: `add-depiction-value`.
Do: D-3, per Go core. Add T-4.
Check: `scripts/test.sh go ./core/database/conclusiondetails` passes.

**STEP-3 — The picture's source on the wire**
Files: `api/proto/engine.proto`, generated Go and Swift, `api/ffi/handlers/conclusion_detail.go`, `conclusion_detail_test.go`. Skill: `add-ffi-handler`.
Do: per FFI; `./scripts/generate-proto.sh`. Add T-1, T-2, T-3; extend the warm-read test (T-6).
Check: `scripts/test.sh go ./api/ffi/handlers` passes.

**STEP-4 — The source in the Swift model**
Files: `macos/App/Platform/GenealogyStore.swift`, `GoStore.swift`.
Do: `CatalogPictureSource { file: CatalogFileRef; regionJSON: String }`; `CatalogPicture.source: CatalogPictureSource? = nil`; map `$0.hasSource ? … : nil` with `mapFile`.
Check: the app builds (`scripts/test.sh swift -only-testing:ProvenenciaTests/ConclusionPictureStepTests`).

**STEP-5 — The tile's whole view**
Files: `ConclusionDetailGallery.swift`, `macos/App/Platform/ImageHeaderDecode.swift`, `ArtifactViewerModel.swift`, `macos/ProvenenciaTests/ConclusionPictureStepTests.swift`. Skill: `add-swift-test`.
Do: `ConclusionWholePicture` (D-12); `tiles(from:…)` sets `whole`; `ImageDecodeLimits.artifact(typeIdentifiers:)` returns `ImageDecodeLimits(typeIdentifiers:)`, and `ArtifactViewerModel.load` calls it. Add T-8.
Check: `scripts/test.sh swift -only-testing:ProvenenciaTests/ConclusionPictureStepTests` and `-only-testing:ProvenenciaTests/ArtifactViewerModelTests` pass.

**STEP-6 — The viewer decodes the whole photo**
Files: `ConclusionPictureViewer.swift`, `ConclusionPictureStepTests.swift`.
Do: D-6, D-7, D-8. The hold is `[String: Held]` keyed by path, `Held` = `.image(NSImage, CGSize)` or `.refused`; `load` prunes it to `step.heldFiles`, shows a held whole image with the tile's outline, else a held crop, else decodes (whole, then crop). `prefetch` uses the same chain. Add T-9.
Check: the suite passes; in the app a likeness from a raster Artifact opens whole.

**STEP-7 — The outline and its spoken value**
Files: `ConclusionPictureViewer.swift`, `L10n.swift`, `Localizable.xcstrings`. Skills: `add-ui-component`, `add-localized-string`.
Do: `outlineRect`, the overlay, `isHovering`, D-10, D-11. Add T-7.
Check: the suite passes; manual checks 1–4.

**STEP-8 — Measure at Scale (throwaway)**
Files: none committed.
Do: on the Mac, a throwaway test decodes a 6000 × 4000 JPEG through `BoundedImageDecode.decode` with `ImageDecodeLimits.artifact` seven times and prints the median; then open a gallery of three likenesses from three such photos, step through, and read the app's memory footprint in Xcode's memory gauge before opening and after the third step. Delete the test.
Check: both numbers in the PR body.

**STEP-9 — Docs**
Files: `completed.md`, `deployment-plan.md` (map row), this plan (status), the S20-D3 brief (moved to the spike's design archive folder *(new)*) and `docs/deployment-plan/spike-20/design/README.md`, `docs/conclusion-layer-data-model.md` (the gallery paragraph: one sentence that the viewer shows the File the lead record was drawn on, outlined, when Go sends a source, else the crop).
Do: per the Definition of done.
Check: `python3 scripts/check-plan-docs.py` on the touched docs reports no errors.

Commits: one per behavior. The subject is one full imperative sentence that says what changed for the researcher, ending in a period, like the rest of `git log`. No WIP commits.

## 8. Tests

| ID | Layer | File · test | Case: input → expected | Covers |
| --- | --- | --- | --- | --- |
| T-1 | Go | `api/ffi/handlers/conclusion_detail_test.go` `TestGetConclusionDetailPictureSource` *(new)* | `likenessFixture` (8 × 8 PNG Artifact), one `saveLikeness`, promote → the picture's `source.file.rel_path` starts `objects/`, `media_type` `image/png`, `type_identifiers` non-empty, `region_json == likenessRegionJSON` | AC-1.1, D-4 |
| T-2 | Go | same file, `TestGetConclusionDetailPictureNoSource` *(new)*, table | damage the Artifact File's `media_type` to `application/pdf` before the first read → picture listed, `image_rel_path` set, `source` nil | AC-3.2, D-4 |
| T-3 | Go | same test, row "page changed" | `UpdateCitation` with `{"version":1,"selectors":[{"type":"page","artifact_page":2}]}`, then `GetConclusionDetail` on the same open catalog → `source` nil, crop path kept | AC-3.1, Edges |
| T-4 | Go | `core/database/conclusiondetails/conclusiondetails_test.go` `TestForEntityPictures` | each `Pictures[i].Record` has the stored `DepictionRegion` and the Artifact's File id; a non-depiction field outcome has `DepictionRegion == ""` | D-3 |
| T-5 | Go | `core/database/sources/records_test.go` `TestRecordsBuild`, `TestRecordsApply` row "artifact file attach" *(new)* | built index: `ArtifactFile` of a filed Artifact is its File id, of a fileless one nil; `artifacts.AttachFile` → entry patched (`check(t, true, …)`), `ArtifactFile` returns the new id, `Verify` passes | D-2 |
| T-6 | Go | `TestGetConclusionDetailWarmReadsNoReconcilerOrGallerySQL` | the warm open's pictures each carry a `source`; still no `artifacts` read | D-2 |
| T-7 | Swift | `macos/ProvenenciaTests/ConclusionPictureStepTests.swift` `outlineSitsOnTheRegionBox` *(new)* | `outlineRect(CGRect(x: 0.1, y: 0.1, width: 0.3, height: 0.4), in: 600 × 400)` → (60, 40, 180, 160) | AC-1.4 |
| T-8 | Swift | same file `tilesCarryTheWholeView` *(new)* | a picture with source and `likenessRegionJSON`'s points → `whole.outline == (0.1, 0.1, 0.3, 0.4)`, `relPath` and identifiers kept; no source, an unparsable region, or an empty path → `whole == nil` | AC-3.4, D-12 |
| T-9 | Swift | same file `holdsEachFileOnce` *(new)* | tiles a, b, c where a and b share whole path P → step on b: `heldFiles` = {P, a's crop, b's crop, c's whole, c's crop}; a gallery with no sources → the crop paths only | AC-1.5, D-8 |

Must stay green: everything `scripts/gate.sh` runs. Most likely to break: `TestGetConclusionDetailWarmReadsNoReconcilerOrGallerySQL`, `TestRecordsApply` (graph `Verify` compares the records entry), `ArtifactViewerModelTests`.

## 9. Definition of done

```
- [ ] Every AC in §2 is true: test name or manual check line for each
- [ ] Every T-# in §8 exists and passes
- [ ] scripts/lint.sh prints lint: PASS before the implementer reports; the orchestrator's gate.sh --no-perf run, beside review, prints gate: PASS (no perf) (gofmt, go vet, go test, go-verify, Xcode tests with no Swift warning, catalog and plan-doc checks); the orchestrator's one full run on the head merged with main prints gate: PASS (perf.sh runs `go-perf` and `swift-perf` by what the branch changes (`scripts/perf.sh --help`))
- [ ] No Out line was implemented; no code outside §4 / §6 was refactored
- [ ] New user-facing copy is in L10n + Localizable.xcstrings; no stale strings left
- [ ] Sweep: each renamed or deleted name `rg`'d by its old, qualified name across `.agents/`, `.cursor/rules/`, `docs/*.md` and `L10n.swift` with no hit left; `scripts/check-guidance-names.py` passes (lint.sh runs it)
- [ ] Every row of **Rules this plan bends** has the user's answer, and its rule is updated
- [ ] UI matches the brief inventory; no new kit primitive unless the brief marks it New
- [ ] Version bump as the header says (VERSION, core/version.go, MARKETING_VERSION together) — or none
- [ ] STEP-8's decode median and memory figures are in the PR body
- [ ] This plan: Status → Landed in #N (date); a Landed note lists every difference from the plan
- [ ] deployment-plan.md: map row status; completed.md: one short paragraph of what shipped
- [ ] Brief moved to spike-20/design/archive/ and spike-20/design/README.md updated
- [ ] Domain doc updated: docs/conclusion-layer-data-model.md gallery paragraph (STEP-9)
- [ ] PR description: what shipped, AC evidence, deviations, manual check
```

## 10. Manual check

Use a project with a Person whose gallery holds two likenesses cut from one group photo (a phone JPEG, so it carries EXIF orientation), one from another photo, and one whose Citation's page was changed after drawing.

1. AC-1.2, AC-1.3: open the Person page and click the first likeness. The whole photo shows, fitted, no box. With the pointer over it, the box sits where the likeness was drawn in the composer and holds what the tile shows; it goes when the pointer leaves.
2. AC-1.5, AC-3.1: press the right arrow: the second likeness from the same photo shows at once, its own box on hover. Step to the likeness with the changed page: the crop shows, no box on hover.
3. AC-2.1, AC-2.2: turn on Keyboard navigation (System Settings → Keyboard) and reopen the viewer: focus ring and box show together; Tab to Next: the box goes. Turn it off and reopen: no box until hover.
4. LV-W1: widen the window past 1600pt of pane: the band takes its Wide height; photo and box scale together.
5. AC-2.3: with VoiceOver on the photo: "Likeness 1 of 4, from …", then "Whole photo, the likeness is outlined"; on the crop, no value.
6. AC-3.3: quit, rename the group photo's file in the project's objects folder, reopen the viewer: the crop shows. Rename it back.
7. The gallery tiles still show the crops.

## 11. Risks and stop conditions

| Risk | Mitigation |
| --- | --- |
| The box sits off where it was drawn on an EXIF-turned JPEG | Same decoder as the composer (D-6); manual check 1 uses a phone JPEG |
| Memory with three large photos held | D-8 shares one photo; STEP-8 measures |

**Stop and report if:**

- STEP-8's median decode of the 6000 × 4000 JPEG is over 500 ms, or three held photos add over 400 MB to the footprint (a downsampled decode is the user's call).
- `TestGetConclusionDetailWarmReadsNoReconcilerOrGallerySQL` reads `artifacts` or `depiction_values` after STEP-3.
- `obs.DepictionRegion` is not the readable region at the planning base (`graphfill` no longer applies `depictionvalues.FromJoin`).
- `UpdateCitation` refuses the page change in T-3, or the warm read after it still carries the source.
- `NSApp.isFullKeyboardAccessEnabled` does not reflect the System Settings switch on the user's macOS version.
- The board and AC-1.3 or D-9 disagree (box style, or a polygon outline).

## 12. Open questions

None.

## 13. PR

**Title:** S20-31 — The gallery viewer shows the whole photo with the likeness outlined
**Body:** objective in one sentence; what shipped against US-1 to US-3; AC evidence; STEP-8's figures; deviations from the plan; manual check; `Plan: docs/deployment-plan/spike-20/prs/S20-31-gallery-viewer-whole-photo.md`.
