# S20-31 — The gallery viewer shows the whole photo with the likeness outlined

**Status:** Landed in #1299 (2026-12-16)
**Spike / slice:** Spike 20 · Batch 12 — The whole picture in the gallery viewer
**Map row:** [`../deployment-plan.md`](../deployment-plan.md#pr-map)
**Brief:** [S20-D3](../design/archive/S20-D3-likeness-viewer-whole-photo.md), board not yet agreed
**Board:** agreed 2026-12-16. The [Person Detail board](https://claude.ai/artifact/N9V52ewQjxeNvh3Az3YkXQ) (only the user can open it), page "Person Detail - Gallery", two sections after the likeness viewer's S13 frames: "Likeness viewer — the whole photo, Regular beside Wide" (`lv-1a`, `lv-1b`) and "Likeness viewer — the band alone" (`lv-2a` pointer off, `lv-2b` pointer over, `lv-2c` keyboard focus, `lv-3` the neighbour from the same photo), with the VoiceOver note beside lv-2. The board draws what the brief asked; it adds that with Keyboard navigation off, focus draws neither the ring nor the outline, and that a loading photo leaves the band empty with the small spinner after a moment, as today. § 6 macOS describes each frame in words
**Depends on:** S20-D3
**Blocks:** S20-32
**Branch:** `s20-31-gallery-viewer-whole-photo`
**Version bump:** minor — a new view of an existing screen and an additive proto field old clients ignore ([`docs/versioning.md`](../../../versioning.md))
**Skills to load:** [`add-ffi-handler`](../../../../.agents/skills/add-ffi-handler/SKILL.md), [`add-depiction-value`](../../../../.agents/skills/add-depiction-value/SKILL.md), [`add-ui-component`](../../../../.agents/skills/add-ui-component/SKILL.md), [`add-localized-string`](../../../../.agents/skills/add-localized-string/SKILL.md), [`add-swift-test`](../../../../.agents/skills/add-swift-test/SKILL.md)
**Rules that bind:** `.cursor/rules/go-tests.mdc`, `.cursor/rules/macos-client.mdc`, `.cursor/rules/macos-l10n.mdc`, `.cursor/rules/design-system-layers.mdc`, `.cursor/rules/swift-tests.mdc`, `.cursor/rules/versioning.mdc`
**Context:** [the design](../gallery-viewer-whole-image.md); working rules "(Batch 12) Go decides whether a picture has a whole view", "(Batch 12) The outline is the user's 2026-12-03 call", "(Batch 12) The viewer loads a source as the composer does"; the map's [S20-31 scope entry](../deployment-plan.md#s20-31--the-gallery-viewer-shows-the-whole-photo-with-the-likeness-outlined); bar 24
**Planned:** 2026-12-16 against `main` @ `9d51c48`
**Landed:** 2026-12-16. Differs from the plan: the version bump is 0.89.0 to 0.90.0 (`main` had moved past 0.85.1), and the Batch 12 "Ships" line in the map names `heldFiles`, and the outline's pointer test is `.onContinuousHover` on the image area with a rect test against the fitted photo (not `.onHover` on the photo), so a step under a resting pointer keeps the outline (D-11's rule unchanged). STEP-8 measured a 175 ms median decode; the three-photo memory figure is the PR manual check 8 (arithmetic, about 290 MB).
**Review:** [review log](S20-31-gallery-viewer-whole-photo.review.md): round 1 Fits with changes; round 2 Fits with changes, both blockers fixed; board agreed 2026-12-16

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

A likeness opened from a Person page's gallery shows the whole photo it was cut from, fitted, and outlines the likeness while the pointer is over the photo (or, with macOS Keyboard navigation on, while the photo has keyboard focus), so the researcher can pick the person out of a group. With no whole view, the viewer shows the crop as today.

**Why now.** The user asked for it on 2026-12-03 ([the design](../gallery-viewer-whole-image.md)); Batch 12 took it in on 2026-12-11. S20-32 adds PDF pages on top of this.

**What stays.** The gallery tiles (the crop). The viewer's panel, title row, counter, step buttons, record row, footer and band height. Event and Place galleries, which have no viewer.

## 2. User stories

**US-1.** As a researcher, when I open a likeness cut from a group photo, I see the whole photo with the likeness outlined, so I can tell which person it is.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-1.1 | A likeness drawn on a PNG or JPEG Artifact, its region readable | `GetConclusionDetail`'s picture carries `whole_file` (the Artifact File's `objects/…` path, media type, type identifiers), and its `record.recorded` is a `depiction` with the region JSON as stored |
| AC-1.2 | That likeness opened in the viewer | The band shows the whole photo, fitted; no outline while the pointer is off the photo, including over the empty band beside it |
| AC-1.3 | The pointer moves over the photo | A 2pt accent box is drawn on the region's bounding box; it goes when the pointer leaves |
| AC-1.4 | Region points (0.1, 0.1), (0.4, 0.1), (0.4, 0.5) on a photo drawn 600 × 400pt | The box is the rect x 60, y 40, w 180, h 160 in the image's frame |
| AC-1.5 | Stepping to a neighbour cut from the same photo | The same photo shows at once (no second decode), outlined on the neighbour's box |

**US-2.** As a keyboard or VoiceOver user, I get the same help without a pointer.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-2.1 | Keyboard navigation on in System Settings, the photo has keyboard focus | The outline shows with the focus ring |
| AC-2.2 | Keyboard navigation off, the viewer opens (focus on the photo) | No outline until the pointer is over the photo |
| AC-2.3 | VoiceOver on the whole photo | Label as today ("Likeness 2 of 7, from …"), value "Whole photo the likeness was cut from" |

**US-3.** As a researcher, a likeness with no whole view still shows.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-3.1 | The Citation's page is changed to 2 after the likeness was drawn on page 1 | The picture is still listed with its crop path; `whole_file` is absent; the viewer shows the crop, no outline, VoiceOver value empty |
| AC-3.2 | The Artifact's File is a PDF | `whole_file` is absent; the crop shows |
| AC-3.3 | `whole_file` present but the file is missing or over the limits | The crop shows; if it also refuses, the mark and "Image unavailable" |
| AC-3.4 | The recorded depiction's `region_json` does not parse in Swift as a normalized region | The tile has no whole view; the crop shows |

## 3. Scope

| In | Covered by |
| --- | --- |
| Go: the picture's whole file and its record's region, from cached records, none when there is no whole view (LV-1, Batch 12's first rule) | STEP-1, STEP-2, STEP-3, AC-1.1, AC-3.1, AC-3.2 |
| Swift: the whole file and region reach the tile as a whole view with its outline box | STEP-4, STEP-5, AC-3.4 |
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
| Proto | `api/proto/engine.proto` `PictureDetail`, `ConclusionValue.depiction` | Fields 1–4, no whole file; `record.recorded` can already carry a `DepictionValue` |
| Handler | `api/ffi/handlers/conclusion_detail.go` `attachPictures`, `reconcilerOutcomeProto`, `conclusionValueProto` | One `files.RelPaths`; `conclusionValueProto` takes a `*engine.DepictionValue` that every production caller passes as `nil` (only `TestConclusionValueProtoDepiction` sets it), and maps every other kind from the value's own field |
| Detail | `core/database/conclusiondetails/conclusiondetails.go` `Value`, `Outcome`, `recordReader.outcome` | `obs` carries the readable `DepictionRegion` (graphfill applies `depictionvalues.FromJoin`); neither it nor the Artifact's File reaches `Outcome`; `Value` has no depiction slot |
| Records | `core/database/sources/records.go` `Record.ArtifactLabels`, `RecordIndex.Artifact`, `sqlRecordArtifacts` | Labels only; `Artifact` has one production caller (`recordReader.outcome`); `artifacts` rows report `ReadSourceRecords` on any change (`core/database/effects/registry.go`) |
| Swift | `macos/App/Platform/GenealogyStore.swift` `CatalogPicture`; `GoStore.swift` `getConclusionDetail`, `mapFile`, `mapConclusionValue` | No whole file; `.depiction` already mapped. `FakeStore` builds no `CatalogPicture` |
| Tiles | `macos/App/Features/Conclusions/ConclusionDetailGallery.swift` `ConclusionDetailPicture`, `tiles(from:…)` | Crop path only |
| Viewer | `macos/App/Features/Conclusions/ConclusionPictureViewer.swift` `load`, `prefetch`, `decode`, `store`, `imageContent`, `imageArea`; `ConclusionPictureImage`; `ConclusionPictureStep.heldIDs` | Crop under `ThumbnailDecodePolicy.limits`, held by tile id; system focus effect; no outline |
| Composer decode | `macos/App/Features/ArtifactViewer/ArtifactViewerModel.swift` `load` | `ImageDecodeLimits(typeIdentifiers: source.typeIdentifiers)` |
| Geometry | `ArtifactRegionGeometry.boundingRect(of:)`; `ArtifactRegionCrop.crop(_:normalizedRect:)`, `pageBox` | The crop is cut to the bounding box; the two crop paths each map a normalized box by hand |
| Tests | `api/ffi/handlers/conclusion_detail_test.go` `TestGetConclusionDetailListsPictures`, `TestGetConclusionDetailWarmReadsNoReconcilerOrGallerySQL` (no `artifacts` or `depiction_values` read when warm); `conclusiondetails_test.go` `TestForEntityPictures`; `core/database/sources/records_test.go`; `macos/ProvenenciaTests/ConclusionPictureStepTests.swift` | Crop path only |

**Precedent.** `api/ffi/handlers/thumbnails.go` `sourceCoverThumbnails` goes Artifact → `FileID` → `files` the way this PR does, without its `artifacts.GetMany` (D-5). `core/database/graphfill/listed.go` `listedFromStored` builds a `depictionvalue.Value` from an `EvidenceObservation`; that literal moves onto `EvidenceObservation.Depiction()` (D-2). `ArtifactViewerModel.load` is the decode to share (D-7).

## 5. Decisions

| ID | Decision | Why | Rejected |
| --- | --- | --- | --- |
| D-1 | The whole view is the lead record's: the region of `PictureDetail.record`'s Observation, on its Citation's Artifact | The tile already opens that record; every record of one picture shares its image File | Searching other records — a second rule for which record a picture names |
| D-2 | The region rides on the existing depiction slot: `conclusiondetails.Value.Depiction` *(new field)* is set from `obs.Depiction()` in `recordReader.outcome`; `conclusionValueProto` maps it like every other kind, from the value's own field, with the crop path passed in as `image_rel_path` | `add-depiction-value`: one depiction type per layer; Swift already maps `.depiction` | A new source message — a second depiction struct |
| D-3 | `PictureDetail` gains only `SourceFileRef whole_file = 5`, set when D-4 holds | The File is the one fact the wire lacks; the page is already `record.artifact_page` and in the region | A wrapper message |
| D-4 | Whether a picture has a whole view is `depictionvalue.WholeView(regionJSON, fileMediaType string) bool` *(new)*: true when the region is non-empty and `mediatypes.TypeIdentifiers(fileMediaType)` is non-nil; the handler also needs the File row and a non-empty `files.ReadRelPath` | Batch 12's first rule (Go decides); the read rules live in `core/depictionvalue`; S20-32 changes this one function | The rule in the handler |
| D-5 | The Artifact's File comes from the Source records cache: `sources.Record.ArtifactLabels` becomes `Artifacts map[string]ArtifactRecord{Label string; FileID []byte}`, and `RecordIndex.Artifact` returns `(Record, ArtifactRecord, bool)`; `Outcome.ArtifactFileID` *(new)* is set beside `ArtifactLabel` | A warm open reads no `artifacts` row; `artifacts` changes already patch this entry | `artifacts.GetMany`; a second map beside the labels |
| D-6 | `attachPictures` reads `files` once: one `files.LookupMany` over the lead image, the picture images and the Artifact Files, `files.LookupManyWithPaths` *(new)*, which `RelPaths` also calls | One batched read; one rule for which File has a read path | `RelPaths` plus a second `LookupMany`; the loop copied in the handler |
| D-7 | The whole photo decodes through `BoundedImageDecode.decode` with `ImageDecodeLimits.artifact(typeIdentifiers:)` *(new)*, which `ArtifactViewerModel.load` also calls; the crop keeps `ThumbnailDecodePolicy.limits` | Batch 12's third rule; the shared name keeps the composer and the viewer on one limit | The memberwise init copied in the viewer |
| D-8 | The viewer holds decodes by file path; what a tile shows is `ConclusionPictureImage.next(for:held:)` *(new)*, a pure function over the table in § 6 macOS; `heldIDs` becomes `heldFiles` | Neighbours from one group photo share one decode; a refused whole photo is not retried while held | Holding by tile id — three copies of one photo |
| D-9 | The outline is the region's bounding box (`ArtifactRegionGeometry.boundingRect`), mapped by `ArtifactRegionGeometry.documentRect(normalized:imageRect:)` *(new)*, stroked 2pt `PVColor.accent` centred on the box's edge, no fill | "A square around the region" (user, 2026-12-03); the box the crop was cut to; the composer's stroke | The drawn polygon |
| D-10 | One `focusVisible = focus == .image && NSApp.isFullKeyboardAccessEnabled` drives both the band's ring (`pvFocusRing`, with `.focusEffectDisabled()`) and the outline; `showsOutline = outline != nil && (isHovering \|\| focusVisible)` (user, 2026-12-16) | The photo takes focus on every open; the ring and the box cannot disagree | Outline on focus always; always shown |
| D-11 | Hover is the fitted image's: `.onHover` on the framed `Image`, not on `imageArea`; `isHovering` resets to false when `step.tile.id` changes | AC-1.2: the band beside the photo is not the photo | Hover on the whole band |
| D-12 | VoiceOver value: "Whole photo the likeness was cut from" when the shown state has an outline, "Image unavailable" when refused, empty otherwise (user, 2026-12-16; reworded after hand-off from "…, the likeness is outlined", which promised a box that shows only on hover or keyboard focus) | The user's choice | A position word |
| D-13 | A tile has a whole view only when the record's recorded value is a depiction whose region parses (`CitationLocatorDraft.decode(_:).region != nil`), its bounding box has positive width and height, and `whole_file.rel_path` is non-empty | The viewer cannot place a box it cannot read | The whole photo with no box |
| D-14 | Decode at full size; STEP-8 measures at Scale and reports, it does not tune | Batch 12's third rule | A downsampled decode now |

**Rules this plan bends.** None. The Batch 12 rule's "`PictureDetail` gains a source" (with the readable region) is met by `whole_file` and the region on `PictureDetail.record`; STEP-9 rewords it.

## 6. Design

### Codebase fit

| New *(this PR adds)* | Kind | Closest existing | Why not reuse or extend it |
| --- | --- | --- | --- |
| `PictureDetail.whole_file = 5` *(new)* | proto field | `SourceFileRef` | Reused as the type |
| `depictionvalue.WholeView` *(new)* | func | `depictionvalue.ReadableImage` | Its sibling read rule |
| `conclusiondetails.Value.Depiction` *(new)* | field | `Value.Date`, `Value.Name` | The value type's own slot |
| `graphcache.EvidenceObservation.Depiction() *depictionvalue.Value` *(new)* | method | the literal in `graphfill/listed.go` `listedFromStored` | That literal calls it; one copy |
| `files.LookupManyWithPaths(c, ids) (map[string]File, map[string]string, error)` *(new)* | func | `LookupWithPath`, `RelPaths` | The plural of `LookupWithPath`; `RelPaths` returns its second map |
| `sources.ArtifactRecord` *(new)*, `Record.Artifacts` (renames `ArtifactLabels`) | type, field | `Record.ArtifactLabels` | Replaces it: one map |
| `conclusiondetails.Outcome.ArtifactFileID` *(new)* | field | `Outcome.ArtifactLabel` | Same source, same place |
| `CatalogPicture.wholeFile: CatalogFileRef?` *(new)* | field | `CatalogFileRef` | Reused as the type, mapped by `mapFile` |
| `CatalogFileRef.viewerSource(projectDir:)` *(new)* | func | `CatalogArtifact.viewerSource(projectDir:)` | Moved down to the File; the Artifact's calls it |
| `ConclusionWholePicture` *(new)*: `file: CatalogFileRef`, `outline: CGRect`; `ConclusionDetailPicture.whole: ConclusionWholePicture? = nil` *(new)* | type, field | `ArtifactViewerSource` | The tile has no project dir; the viewer builds the source with `file.viewerSource(projectDir:)`, which S20-32's PDF path also takes |
| `ImageDecodeLimits.artifact(typeIdentifiers:)` *(new)* | static func | `ThumbnailDecodePolicy.limits` | The composer's limits, named once (D-7) |
| `ArtifactRegionGeometry.documentRect(normalized:imageRect:)` *(new)* | static func, `normalized: CGRect`, no clamp (as the crop mappings today) | `documentPoint`; the two box mappings in `ArtifactRegionCrop.crop(_:normalizedRect:)` and `pageBox` | Those two move onto it |
| `ConclusionPictureStep.heldFiles` *(replaces `heldIDs`)*; `ConclusionPictureImage.next(for:held:)`, `Held` *(new)* | property, func, enum | `heldIDs`, `load` | Replaces them (D-8) |
| `L10n.Conclusions.likenessViewerWholePhoto` *(new)* | key | `likenessViewerImageUnavailable` | Its sibling value |

**Builds on.** The rows above.
**Deletes.** `ConclusionPictureStep.heldIDs` and its test rows (`holdsTheShownTileAndItsNeighbours` becomes T-9); the tile-keyed `decoded` dictionary; `Record.ArtifactLabels`; `files.RelPaths`' call in `attachPictures`; `conclusionValueProto`'s `*engine.DepictionValue` parameter; the inline box mappings in `ArtifactRegionCrop`; the system focus effect on `imageArea`. `ThumbnailDecodePolicy`'s doc changes "what the likeness viewer decodes full size" to "the likeness viewer's crop".
**Next adds.** S20-32 adds no field: `depictionvalue.WholeView` admits a PDF, and the viewer renders `record.artifactPage` of `file.viewerSource(projectDir:)` where `next(for:held:)` asks for the whole decode; the outline and fallback stay.

### Reach

| New path or state | Destination | Checked |
| --- | --- | --- |
| A tile with a whole view | `ConclusionPictureViewer.load`, `imageContent` | `.task(id: step.tile.id)` reloads on each tile; a state for another tile shows `waiting` (`ConclusionPictureImage.shown(for:)`) |
| A whole photo shared by two held tiles | the file-keyed hold | Pruned to `heldFiles` on each load, so a step away drops it |
| Event and Place tiles get `whole` too (`tiles(from:)` is shared) | none: those galleries have no viewer | Deliberate; nothing reads it there |

### Scale

At the map's Scale: one full decode for the shown picture and each held neighbour; a 6000 × 4000 JPEG is about 96 MB decoded, three distinct photos about 290 MB, neighbours from one photo one copy (D-8); `maxDecodePixels` caps any decode. Go: one cached map read per record and one `files` query per open (D-6). STEP-8 measures.

### Edges

- **Assumptions.** The region is normalized to the upright decoded image: the composer drew it on `BoundedImageDecode`'s upright raster, and the viewer decodes through the same call (D-7); T-7 holds the box mapping. Three held tiles give at most six paths.
- **Neighbors.** Readable region on a raster File → whole file (T-1); region off its page → none, crop kept (T-3); a PDF → none (T-2, T-0); empty region or unknown type → false (T-0); nil `ArtifactFileID` → none; a non-depiction record's `Value.Depiction` is nil (T-4).
- **Removed inputs.** A Citation page change (`UpdateCitation`) refreshes the graph's records, and the open Person page re-reads through its graph input; T-3 reads after the update on the same open catalog.
- **Other writers.** `artifacts` file attach reports `ReadSourceRecords` (T-5). A crop or region redraw replaces the depiction value; the picture's image changes and the page re-reads as today.
- **Untrusted size.** A file declaring a huge edge is refused by `ImageHeaderDecode.admit` before decoding (AC-3.3); a region's points are capped by `locator.MaxRegionPoints` in Go.

### Schema

None — no catalog change.

### Go core

| Package | Change |
| --- | --- |
| `core/database/files` | `LookupManyWithPaths`; `RelPaths` returns its paths map |
| `core/database/graphcache` | `EvidenceObservation.Depiction()`: nil when `DepictionID` is empty; `listedFromStored` calls it |
| `core/depictionvalue` | `WholeView` (D-4); imports `core/ingest/mediatypes` (standard library only, no cycle) |
| `core/database/sources` | `ArtifactRecord`, `Record.Artifacts` (never nil), `Artifact(id) (Record, ArtifactRecord, bool)`; `sqlRecordArtifacts` selects `file_id` (scanned as `[]byte`, nil for none); `Apply`, `newRecordIndex`, `Check` walk `Artifacts` |
| `core/database/conclusiondetails` | `Value.Depiction *depictionvalue.Value`; `recordReader.outcome` sets it from `obs.Depiction()` and `Outcome.ArtifactFileID` from the `ArtifactRecord` |
| `core/database/effects` | `ReadSourceRecords` comment: "its Artifacts' labels and files" |

### FFI

`api/proto/engine.proto`, in `PictureDetail`:

```proto
  // whole_file is the Artifact File the picture was cut from, when the picture
  // has a whole view (depictionvalue.WholeView); the region is
  // record.recorded.depiction.region_json (S20-31).
  SourceFileRef whole_file = 5;
```

`conclusionValueProto(v, depictionRelPath string)` gains `case v.Depiction != nil` → `Depiction{RegionJson: v.Depiction.RegionJSON, ImageRelPath: depictionRelPath}`; `reconcilerOutcomeProto(o, depictionRelPath string)` passes it through. `provenance_records.go` and the field outcomes pass `""`; `attachPictures` (D-6) passes the picture's crop path, and sets `WholeFile = fileRefProto(f, rel)` when the Artifact File is in the lookup, `rel != ""` and `depictionvalue.WholeView(d.RegionJSON, f.MediaType)`. Regenerate with `./scripts/generate-proto.sh` on the Mac (it needs `protoc`, `protoc-gen-go`, `protoc-gen-swift`).

### macOS

Frames, in words (brief S20-D3):

- `lv-1a` Regular: the viewer over the Person page, "2 / 5"; the band holds a 3:2 group photo fitted and centred; the pointer is over it and a 2pt accent box surrounds the second person from the left. `lv-1b` Wide: the same at the Wide panel width, band 950pt.
- `lv-2` the band alone three times: pointer off (no box), pointer over (box), keyboard focus (ring and box); a note gives the VoiceOver copy.
- `lv-3` the band on "3 / 5": the same photo, the box on the middle person.

| Building block | Component | Home | Notes |
| --- | --- | --- | --- |
| Likeness viewer | `PVPanel` (snowflake) | `ConclusionPictureViewer.swift` | Unchanged chrome |
| Whole photo | `Image(nsImage:)` | `imageContent` `.decoded` | Fitted by `ConclusionPictureImage.frame`; `.onHover { isHovering = $0 }` on the framed image (D-11) |
| Outline | `Rectangle().path(in: documentRect(normalized: outline, imageRect: CGRect(origin: .zero, size: frame))).stroke(PVColor.accent, lineWidth: 2)` | `.overlay(alignment: .topLeading)` on the framed image, `.allowsHitTesting(false)` | Only when `showsOutline` (D-10) |
| Focus ring | `pvFocusRing(focusVisible, cornerRadius: PVRadius.sm)` | `imageArea`, with `.focusEffectDisabled()` | D-10 |
| Crop, mark, spinner | as today | `imageContent` | |

`ConclusionPictureImage.decoded` gains a fourth value, `outline: CGRect?` (normalized; nil for the crop); `shown(for:)` matches it. The hold is `[String: Held]`, `Held` = `.image(NSImage, CGSize)` or `.refused`, keyed by path. `next(for:held:)` returns `.show(NSImage, CGSize, outline: CGRect?)`, `.decodeWhole(String)`, `.decodeCrop(String)` or `.refused`:

| Whole view | Whole held | Crop held | Result |
| --- | --- | --- | --- |
| yes | `.image` | any | `.show` whole, outline |
| yes | none | any | `.decodeWhole` |
| yes | `.refused` | `.image` | `.show` crop, no outline |
| yes | `.refused` | none | `.decodeCrop` |
| no / `.refused` | — | `.refused` | `.refused` |
| no | — | `.image` / none | `.show` crop / `.decodeCrop` |

An empty crop path counts as `.refused`. `load` and `prefetch` loop: ask `next`, decode what it names (one `decodeTask` in flight, the 120 ms wait before the first file of an unheld tile, as today), store `.image` or `.refused` under that path, ask again until `.show` or `.refused`. A tile is unheld when `next` returns anything but `.show`; while it decodes, `load` shows `waiting`, never a held crop in place of a pending whole photo. `prefetch` runs the same loop for each neighbour in turn, on the same `decodeTask` chain, and stores without touching `image`. `load` first prunes the hold to `step.heldFiles` (each held tile's whole path, if any, and its non-empty crop path).

### Strings

L10n key *(new)*: `L10n.Conclusions.likenessViewerWholePhoto` = "Whole photo the likeness was cut from" (`conclusions.person.likenessViewer.wholePhoto`, comment "Accessibility value of the likeness viewer's image when it shows the whole photo the likeness was cut from"). Removed: none.

## 7. Steps

**STEP-1 — Source records hold each Artifact's File; the whole-view rule**
Files: `core/database/files/files.go`, `files_test.go`, `core/database/graphcache/evidence_graph.go`, `core/database/graphfill/listed.go`, `core/database/sources/records.go`, `records_test.go`, `core/database/conclusiondetails/conclusiondetails.go` (the one `Artifact` caller), `core/database/effects/registry.go` (comment), `docs/catalog-caches.md` (the `sources.records` row's Build cell: "every Artifact" → "every Artifact with its label and File"; sizes left as measured), `core/depictionvalue/depictionvalue.go`, `readable_test.go`.
Do: per Go core, the `files`, `graphcache`, `sources` and `depictionvalue` rows. Add T-0, T-5, T-11.
Check: `scripts/test.sh go ./core/database/files`, `./core/database/graphfill`, `./core/database/sources` and `./core/depictionvalue` pass.

**STEP-2 — A gallery record carries its region and Artifact File**
Files: `core/database/conclusiondetails/conclusiondetails.go`, `conclusiondetails_test.go`. Skill: `add-depiction-value`.
Do: D-2, D-5, per Go core. Add T-4.
Check: `scripts/test.sh go ./core/database/conclusiondetails` passes.

**STEP-3 — The picture's whole file and region on the wire**
Files: `api/proto/engine.proto`, generated Go and Swift, `api/ffi/handlers/conclusion_detail.go`, `conclusion_detail_test.go`. Skill: `add-ffi-handler`.
Do: per FFI; reword `conclusionValueProto`'s doc comment (a likeness now has `Value.Depiction`); `TestConclusionValueProtoDepiction` sets `Value.Depiction` and passes the path; `./scripts/generate-proto.sh` on the Mac. Add T-1, T-2, T-3; extend the warm-read test (T-6). This and every later step runs on the Mac.
Check: `scripts/test.sh go ./api/ffi/handlers` passes.

**STEP-4 — The whole file in the Swift model**
Files: `macos/App/Platform/GenealogyStore.swift`, `GoStore.swift`.
Do: `CatalogPicture.wholeFile: CatalogFileRef? = nil`; map `$0.hasWholeFile ? mapFile($0.wholeFile) : nil`.
Check: the app builds (`scripts/test.sh swift -only-testing:ProvenenciaTests/ConclusionPictureStepTests`).

**STEP-5 — The tile's whole view**
Files: `ConclusionDetailGallery.swift`, `macos/App/Platform/ImageHeaderDecode.swift`, `macos/App/Platform/ThumbnailCache.swift` (doc), `ArtifactViewerModel.swift`, `macos/App/Features/Catalog/CatalogArtifact+Viewer.swift`, `ArtifactRegionGeometry.swift`, `ArtifactRegionCrop.swift`, `macos/ProvenenciaTests/ConclusionPictureStepTests.swift`, `ArtifactRegionGeometryTests.swift`. Skill: `add-swift-test`.
Do: `ConclusionWholePicture` (D-13); `tiles(from:…)` sets `whole`; `ImageDecodeLimits.artifact`, called by `ArtifactViewerModel.load`; `CatalogFileRef.viewerSource`, called by `CatalogArtifact.viewerSource`; `documentRect`, and both `ArtifactRegionCrop` mappings call it. Add T-7, T-8.
Check: `scripts/test.sh swift -only-testing:ProvenenciaTests/ConclusionPictureStepTests`, `-only-testing:ProvenenciaTests/ArtifactViewerModelTests`, `-only-testing:ProvenenciaTests/ArtifactRegionGeometryTests` and `-only-testing:ProvenenciaTests/ArtifactRegionCropTests` pass.

**STEP-6 — The viewer decodes the whole photo**
Files: `ConclusionPictureViewer.swift`, `ConclusionPictureStepTests.swift`.
Do: D-7, D-8, per § 6 macOS; delete `heldIDs`. Add T-9, T-10.
Check: the suite passes; in the app a likeness from a raster Artifact opens whole.

**STEP-7 — The outline and its spoken value**
Files: `ConclusionPictureViewer.swift`, `L10n.swift`, `Localizable.xcstrings`. Skills: `add-ui-component`, `add-localized-string`.
Do: the overlay, `isHovering`, the ring, D-9 to D-12.
Check: the suite passes; manual checks 1–4.

**STEP-8 — Measure at Scale (throwaway)**
Files: none committed.
Do: a throwaway test writes a 6000 × 4000 JPEG of random noise at quality 0.9 (CGImageDestination) and decodes it through `BoundedImageDecode.decode` with `ImageDecodeLimits.artifact` seven times and prints the median; then open a gallery of three likenesses from three such photos, step through, and read the app's memory footprint in Xcode's memory gauge before opening and after the third step. Delete the test.
Check: both numbers in the PR body.

**STEP-9 — Docs**
Files: `completed.md`, `deployment-plan.md` (map row), this plan (status), the S20-D3 brief (moved to the spike's design archive folder *(new)*) and `docs/deployment-plan/spike-20/design/README.md`, `docs/conclusion-layer-data-model.md` (the gallery paragraph: one sentence that the viewer shows the File the lead record was drawn on, outlined, when Go sends its whole file, else the crop).
Do: per the Definition of done; add `WholeView` to the `depictionvalue.go` line in `.agents/skills/add-depiction-value/SKILL.md`; reword the Batch 12 rule's first sentence to "`PictureDetail` gains the Artifact File (`whole_file`), and its record carries the readable region as its recorded depiction (and the page, `artifact_page`)". Bump 0.85.1 → 0.86.0 in `VERSION`, `core/version.go` and `MARKETING_VERSION` (`macos/Provenencia.xcodeproj/project.pbxproj`, Debug and Release).
Check: `python3 scripts/check-plan-docs.py` on the touched docs reports no errors.

Commits: one per behavior. The subject is one full imperative sentence that says what changed for the researcher, ending in a period, like the rest of `git log`. No WIP commits.

## 8. Tests

| ID | Layer | File · test | Case: input → expected | Covers |
| --- | --- | --- | --- | --- |
| T-0 | Go | `core/depictionvalue/readable_test.go` `TestWholeView` *(new)* | `depictionvaluetest.Region` + `image/png` → true; + `image/jpeg` → true; + `application/pdf` → false; empty region + `image/png` → false; region + "" → false | D-4 |
| T-1 | Go | `api/ffi/handlers/conclusion_detail_test.go` `TestGetConclusionDetailPictureWholeFile` *(new)* | `likenessFixture` (8 × 8 PNG Artifact), one `saveLikeness`, promote → `whole_file.rel_path` starts `objects/`, `media_type` `image/png`, `type_identifiers` non-empty; `record.recorded.depiction.region_json == likenessRegionJSON`, its `image_rel_path == image_rel_path` | AC-1.1, D-2, D-3 |
| T-2 | Go | same file, `TestGetConclusionDetailPictureNoWholeFile` *(new)*, row "not an image" | `damageCatalog(t, dir, "UPDATE files SET media_type = 'application/pdf' WHERE id IN (SELECT file_id FROM artifacts)")` before the first read (the Artifact's File, not the crop's) → picture listed, `image_rel_path` set, `whole_file` nil | AC-3.2 |
| T-3 | Go | same test, row "page changed" | `UpdateCitation` with `{"version":1,"selectors":[{"type":"page","artifact_page":2}]}`, then `GetConclusionDetail` on the same open catalog → `whole_file` nil, `recorded.depiction.region_json == ""`, crop path kept | AC-3.1, Edges |
| T-4 | Go | `core/database/conclusiondetails/conclusiondetails_test.go` `TestForEntityPictures` | `Pictures[0].Record.Recorded.Depiction.RegionJSON` is the saved region; `Record.ArtifactFileID` equals `artifacts.Get(f.C, Record.ArtifactID)`'s `FileID`; the name field's outcomes have `Recorded.Depiction == nil` | D-2, D-5 |
| T-5 | Go | `core/database/sources/records_test.go` `TestRecordsBuild`, `TestRecordsApply` row "artifact file attach" *(new)* | built: a filed Artifact's `ArtifactRecord.FileID` is its File id, a fileless one's nil; `artifacts.AttachFile` → `check(t, true, …)`, the new id read back, `Verify` passes | D-5 |
| T-11 | Go | `core/database/files/files_test.go` `TestRelPaths` | each row also calls `LookupManyWithPaths`: same paths map, and a File for every id with a row | D-6 |
| T-6 | Go | `TestGetConclusionDetailWarmReadsNoReconcilerOrGallerySQL` | the warm open's pictures each carry `whole_file`; still no `artifacts` read | D-5 |
| T-7 | Swift | `macos/ProvenenciaTests/ArtifactRegionGeometryTests.swift` `documentRectMapsTheBox` *(new)* | `(0.1, 0.1, 0.3, 0.4)` in `(0, 0, 600, 400)` → `(60, 40, 180, 160)`; in `(10, 20, 600, 400)` → `(70, 60, 180, 160)` | AC-1.4, D-9 |
| T-8 | Swift | `ConclusionPictureStepTests.swift` `tilesCarryTheWholeView` *(new)* | after `D.picture`, set `wholeFile` and `record.recorded = .depiction(CatalogDepictionValue(regionJSON: #"{"version":1,"selectors":[{"type":"region","unit":"normalized","points":[{"x":0.1,"y":0.1},{"x":0.4,"y":0.1},{"x":0.4,"y":0.5}]}]}"#, imageRelPath: …))` → `whole.outline == (0.1, 0.1, 0.3, 0.4)`; no `wholeFile`, `regionJSON` `"{}"`, a region whose points share one `y`, or empty `rel_path` → `whole == nil` | AC-3.4, D-13 |
| T-9 | Swift | same file, `holdsTheShownTileAndItsNeighbours` (rewritten) | tiles a, b, c with a and b on whole path P → on b, `heldFiles` = {P, a's, b's, c's crop}; on d of seven with no wholes → the crops of c, d, e; an empty crop path is left out | AC-1.5, D-8 |
| T-10 | Swift | same file, `picksWhatTheTileShows` *(new)* | each row of § 6 macOS's table → its result | AC-3.3, D-8 |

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
5. AC-2.3: with VoiceOver on the photo: "Likeness 1 of 4, from …", then "Whole photo the likeness was cut from"; on the crop, no value.
6. AC-3.3: quit, rename the group photo's file in the project's objects folder, reopen the viewer: the crop shows. Rename it back.
7. The gallery tiles still show the crops.

## 11. Risks and stop conditions

**Stop and report if:**

- STEP-8's median decode of the 6000 × 4000 JPEG is over 500 ms, or three held photos add over 400 MB to the footprint (a downsampled decode is the user's call).
- `TestGetConclusionDetailWarmReadsNoReconcilerOrGallerySQL` reads `artifacts` or `depiction_values` after STEP-3.
- `obs.DepictionRegion` is not the readable region at the planning base (`graphfill` no longer applies `depictionvalues.FromJoin`).
- `UpdateCitation` refuses the page change in T-3, or the read after it still carries `whole_file`.
- `ArtifactRegionCrop`'s two box mappings do not reduce to `documentRect` with an origin of zero.
- `NSApp.isFullKeyboardAccessEnabled` does not reflect the System Settings switch on the user's macOS version.
- The board and AC-1.3 or D-9 disagree (box style, or a polygon outline).

## 12. Open questions

None.

## 13. PR

**Title:** S20-31 — The gallery viewer shows the whole photo with the likeness outlined
**Body:** objective in one sentence; what shipped against US-1 to US-3; AC evidence; STEP-8's figures; deviations from the plan; manual check; `Plan: docs/deployment-plan/spike-20/prs/S20-31-gallery-viewer-whole-photo.md`.
