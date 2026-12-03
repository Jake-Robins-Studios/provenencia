# Gallery viewer: the whole picture, with the likeness marked

**Status:** idea only — not roadmapped. Raised by the user on 2026-12-03.

## The problem

The gallery on a Person, Event or Place page shows its likenesses as tiles. Clicking one opens the picture viewer (`ConclusionPictureViewer`, S13-15), which steps left and right through the gallery. Both draw the same thing: the cropped image Go stored for the depiction (`PictureDetail.image_rel_path`, a PNG cut from the region).

In the viewer the crop loses its context. The user wants to see the whole photo the likeness was cut from, with the likeness's region highlighted, so they can pick the person out of a group.

## What the user wants

- **Tiles stay as they are:** the crop.
- **The viewer shows the whole source image,** with the depiction's region outlined or the rest dimmed.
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

## Open questions

- **Decode limits.** Source scans can be far larger than the crop. Does the viewer need a larger decode budget than the thumbnail policy, or a downsampled decode (no derivative exists at that size)? Holding three full scans for `heldIDs` may cost a lot of memory. See also "A larger cover derivative" and the thumbnail work in [`depictions-and-likenesses.md`](depictions-and-likenesses.md).
- **Highlight style.** An outline, a dimmed surround, or both? Does it need a board (`add-design-brief`)?
- **Zoom.** Should the viewer start zoomed to the region, with a way to zoom out to the whole photo? Or show the whole photo fitted, with no zoom?
- **A toggle.** Should the viewer let the researcher switch between the crop and the whole image?
- **EXIF orientation.** The crop and the source must agree on orientation, or the region lands in the wrong place. The open EXIF item in [`depictions-and-likenesses.md`](depictions-and-likenesses.md) applies here.
- **PDF pages.** Rendering one page through PDFKit (`PDFPage` to an image) is roughly the same work as the raster path plus a page render. Decide when this is planned, after the raster path proves itself.
- **Stale region.** A Citation moved to another page leaves its region pointing at the wrong spot. `Readable` empties that region, so the viewer should fall back to the crop.
