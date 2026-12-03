# Gallery viewer: the whole picture, with the likeness marked

**Status:** idea only — not roadmapped. Raised by the user on 2026-12-03.

## The problem

The gallery on a Person, Event or Place page shows its likenesses as tiles. Clicking one opens the picture viewer (`ConclusionPictureViewer`, S13-15), which steps left and right through the gallery. Both draw the same thing: the cropped image Go stored for the depiction (`PictureDetail.image_rel_path`, a PNG cut from the region).

In the viewer the crop loses its context. The user wants to see the whole photo the likeness was cut from, with the likeness's region highlighted, so they can pick the person out of a group.

## What the user wants

- **Tiles stay as they are:** the crop.
- **The viewer shows the whole source image** with the depiction's region marked, like a face-detection box in a photo app. The box is the region from the locator.
- **Images only, at first.** A likeness can also be cut from a PDF page. The user doesn't want the whole PDF document shown. Showing just the one page is acceptable if the code is simple; if it is complex, PDFs keep showing the crop.

## What exists

- A depiction value is a region locator on the Citation's page plus the stored crop (`core/depictionvalue`). The region is checked against the Citation's locator by `depictionvalue.Readable` before any reader sends it.
- Regions on a raster Artifact are normalized 0…1 (`ArtifactRegionGeometry`), so drawing one over the whole image needs only the image's displayed rect. The composer already draws them (`ArtifactViewer`, `CitationComposerViewerPane`).
- The viewer decodes with `BoundedImageDecode` under `ThumbnailDecodePolicy.limits`, and keeps the shown image and its two neighbours (`heldIDs`).
- PDF Artifacts already render in the composer through PDFKit (`ArtifactPDFViewport`). That is display only, not a stored derivative, so it doesn't conflict with the PDF thumbnail decision in [`depictions-and-likenesses.md`](depictions-and-likenesses.md).

## Shape

1. **Go sends what the viewer needs.** `PictureDetail` gains the source: the Artifact File's `objects/…` path, its media type, and the readable region JSON (and the file page for a PDF). Go decides whether a picture has a whole-image view, for example with a `context` field that is empty when there isn't one. Then the app has no media-type branch of its own.
2. **The viewer draws the whole image with an overlay.** It decodes the Artifact file in place of the crop and draws the region over it with the composer's geometry. It falls back to the crop when there is no source, or when the decode is refused.
3. **The tile is unchanged.**

## Decided (user, 2026-12-03)

- **Outline only,** no dimmed surround. A square around the locator's region, as a face-detection app draws one.
- **Shown on hover.** The outline appears while the pointer is over the image. Keyboard and VoiceOver users need an equivalent: the plan decides, for example the outline showing while the image band has focus, and the region named in the image's spoken label.
- **No toggle** between the crop and the whole image.
- **Memory: try it.** Decode the full source under the viewer's existing policy, measure, and only add a downsampled decode or a larger budget if it performs badly.

## Open questions

- **Zoom.** Should the viewer start fitted to the whole photo (the default assumed here), or zoomed to the region with a way out?
- **EXIF orientation.** A phone often saves a photo sideways and adds a tag saying "turn this 90°". If the composer drew the region on the turned image and the viewer draws the untouched pixels (or the other way round), the box lands in the wrong place. `ImageHeaderDecode` reads the tag and `BoundedImageDecode` sizes for it; [`depictions-and-likenesses.md`](depictions-and-likenesses.md) lists it as still open for JPEGs. The plan checks, with a tagged phone photo, that the composer, the stored crop and the viewer all agree.
- **PDF pages.** Rendering one page through PDFKit (`PDFPage` to an image) is roughly the raster path plus a page render. Decide when this is planned, after the raster path proves itself.
- **A Citation whose page or Artifact changes after a likeness is cut.** A Citation belongs to one Artifact, and `depictionvalue.Readable` hides a region whose page no longer matches the Citation's. But the composer's Set page can still change the Citation's page after a likeness is saved (`CitationComposerModel.setPage`), and the Citation update writes `artifact_id` and `locator_json` together (`core/database/citations`, `sqlUpdate`). The user's view (2026-12-03): this should not be possible once a likeness is cut. Investigate which edits the app allows today, then block or confirm them. That is a fix in its own right, already listed in [`depictions-and-likenesses.md`](depictions-and-likenesses.md) as "Confirm before a Citation page change". Until it ships, the viewer falls back to the crop when `Readable` empties the region.
