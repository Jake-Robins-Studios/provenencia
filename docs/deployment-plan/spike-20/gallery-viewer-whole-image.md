# Gallery viewer: the whole picture, with the likeness marked

**Status:** Spike 20, Batch 12 (pulled in from `docs/ideas/` 2026-12-11): both halves landed: S20-31 shows photos whole, S20-32 PDF pages ([map](deployment-plan.md#batch-12--the-whole-picture-in-the-gallery-viewer)). Raised by the user on 2026-12-03.

## The problem

The gallery on a Person, Event or Place page shows its likenesses as tiles. Clicking one opens the picture viewer (`ConclusionPictureViewer`, S13-15), which steps left and right through the gallery. Both draw the same thing: the cropped image Go stored for the depiction (`PictureDetail.image_rel_path`, a PNG cut from the region).

In the viewer the crop loses its context. The user wants to see the whole photo the likeness was cut from, with the likeness's region highlighted, so they can pick the person out of a group.

## What the user wants

- **Tiles stay as they are:** the crop.
- **The viewer shows the whole source image** with the depiction's region marked, like a face-detection box in a photo app. The box is the region from the locator.
- **PDFs: the easiest thing.** A likeness can also be cut from a PDF page. The viewer must not show the whole PDF document, and must not take in a PDF viewer. Showing the one page the likeness is on is wanted only if it is easy; otherwise PDFs keep the crop (user, 2026-12-03).

## What exists

- A depiction value is a region locator on the Citation's page plus the stored crop (`core/depictionvalue`). The region is checked against the Citation's locator by `depictionvalue.Readable` before any reader sends it.
- Regions on a raster Artifact are normalized 0…1 (`ArtifactRegionGeometry`), so drawing one over the whole image needs only the image's displayed rect. The composer already draws them (`ArtifactViewer`, `CitationComposerViewerPane`).
- The viewer decodes with `BoundedImageDecode` under `ThumbnailDecodePolicy.limits`, and keeps the shown image and its two neighbours (`heldIDs`).
- PDF Artifacts already render in the composer through PDFKit (`ArtifactPDFViewport`). That is display only, not a stored derivative, so it doesn't conflict with the PDF thumbnail decision in [`depictions-and-likenesses.md`](../../ideas/depictions-and-likenesses.md).

## Shape

Photos land first (S20-31), PDF pages second (S20-32); each is end to end.

1. **Go sends what the viewer needs.** `PictureDetail` gains `whole_file`: the Artifact File's `objects/…` path and media type; the readable region rides on the record's depiction (and for a PDF Go sends the page as `whole_page`). Go decides whether a picture has a whole-image view, for example with a `context` field that is empty when there isn't one. Then the app has no media-type branch of its own.
2. **The viewer draws the whole image with an overlay.** It decodes the Artifact file in place of the crop and draws the region over it with the composer's geometry. It falls back to the crop when there is no source, or when the decode is refused.
3. **The tile is unchanged.**

## Decided (user, 2026-12-03)

- **Outline only,** no dimmed surround. A square around the locator's region, as a face-detection app draws one.
- **Shown on hover.** The outline appears while the pointer is over the image. Keyboard and VoiceOver users need an equivalent: the plan decides, for example the outline showing while the image band has focus, and the region named in the image's spoken label.
- **No toggle** between the crop and the whole image.
- **Opens fitted to the whole photo.** No zoom to the region.
- **Memory: try it.** Decode the full source under the viewer's existing policy, measure, and only add a downsampled decode or a larger budget if it performs badly.
- **Load the image the way the composer does,** so the box always sits where it was drawn. The composer's `ArtifactViewerModel.load` decodes with `BoundedImageDecode.decode`; the gallery viewer already uses the same decoder. Read the source Artifact through that same call (with the composer's limits for the Artifact's type), so EXIF orientation is handled identically wherever it is handled. Whether JPEG orientation is right everywhere stays the separate item in [`depictions-and-likenesses.md`](../../ideas/depictions-and-likenesses.md).
- **PDF pages look easy.** `ArtifactRegionCrop` already draws a region of a PDF page with PDFKit, off the main actor, to cut the crop. Drawing the whole page is the same call with the page's full rect, giving an image the viewer shows like a photo, with the same outline. No PDF viewer goes into the gallery viewer. If the plan finds it is not that simple, PDFs keep the crop.
- **A Citation stays on its Artifact.** Checked 2026-12-03: `citations.Update` writes the stored `prev.ArtifactID` back, and `UpdateCitation` takes no Artifact, so a Citation cannot move to another Artifact. Changing the page after drawing a likeness is the researcher's own doing; `Readable` then hides the region, and the viewer falls back to the crop.
