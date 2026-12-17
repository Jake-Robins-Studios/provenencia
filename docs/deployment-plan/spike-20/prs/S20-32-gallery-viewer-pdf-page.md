# S20-32 — A likeness from a PDF shows its page

**Status:** Landed in #1303 (2026-12-16)
**Spike / slice:** Spike 20 · Batch 12 — The whole picture in the gallery viewer
**Map row:** [`../deployment-plan.md`](../deployment-plan.md#pr-map)
**Brief:** [S20-D4](../design/archive/S20-D4-likeness-viewer-pdf-page.md), board agreed 2026-12-17
**Board:** agreed 2026-12-17. The [Person Detail board](https://claude.ai/artifact/N9V52ewQjxeNvh3Az3YkXQ) (only the user can open it), page "Person Detail - Gallery", two sections after S20-D3's: "Likeness viewer — the PDF page, Regular beside Wide" (`pp-1a`, `pp-1b`) and "Likeness viewer — the PDF page, the band alone" (`pp-2a` pointer off, `pp-2b` pointer over, `pp-3` page 14 of the same PDF), with the VoiceOver note beside pp-2. The board draws what the brief asked, with sample record rows ending "image 12" and "p. 14". Its note gives the photo's value in S20-D3's draft words ("Whole photo, the likeness is outlined"); the app keeps S20-31's shipped "Whole photo the likeness was cut from". § 6 macOS describes each frame in words
**Depends on:** S20-31 (landed [#1299](https://github.com/Jake-Robins-Studios/provenencia/pull/1299)), S20-D4
**Blocks:** —
**Branch:** `s20-32-gallery-viewer-pdf-page`
**Version bump:** minor — a new view of an existing screen and an additive proto field old clients ignore ([`docs/versioning.md`](../../../versioning.md))
**Skills to load:** [`add-depiction-value`](../../../../.agents/skills/add-depiction-value/SKILL.md), [`add-ffi-handler`](../../../../.agents/skills/add-ffi-handler/SKILL.md), [`add-ui-component`](../../../../.agents/skills/add-ui-component/SKILL.md), [`add-localized-string`](../../../../.agents/skills/add-localized-string/SKILL.md), [`add-swift-test`](../../../../.agents/skills/add-swift-test/SKILL.md)
**Rules that bind:** `.cursor/rules/go-tests.mdc`, `.cursor/rules/macos-client.mdc`, `.cursor/rules/macos-l10n.mdc`, `.cursor/rules/design-system-layers.mdc`, `.cursor/rules/swift-tests.mdc`, `.cursor/rules/versioning.mdc`
**Context:** [the design](../gallery-viewer-whole-image.md); working rules "(Batch 12) Go decides whether a picture has a whole view", "(Batch 12) The outline is the user's 2026-12-03 call", "(Batch 12) A PDF shows one page, never a PDF viewer"; the map's [S20-32 scope entry](../deployment-plan.md#s20-32--a-likeness-from-a-pdf-shows-its-page); bar 24; [S20-31's plan](S20-31-gallery-viewer-whole-photo.md) (its Landed note)
**Planned:** 2026-12-17 against `main` @ `10c43b9`
**Landed:** 2026-12-16. Differs from the plan: the version bump is 0.91.0 to 0.92.0 (`main` was already at 0.91.0), and `spokenValue` with its L10n key landed in STEP-4's commit because T-4 asserts it. STEP-6 measured a 239 ms median render of a letter page holding a 6000 x 4000 JPEG, at 1583 x 2048 px.
**Review:** [`S20-32-gallery-viewer-pdf-page.review.md`](S20-32-gallery-viewer-pdf-page.review.md) — Fits with changes; Ready with changes; 2 rounds, no blocker open; board agreed 2026-12-17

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

A likeness cut from a page of a PDF opens in the likeness viewer as that one page, drawn as a picture, fitted, with the likeness outlined on hover and on keyboard focus, as a likeness from a photo does since S20-31. A likeness whose page cannot be drawn shows the crop.

**Why now.** Batch 12's second half (user, 2026-12-03; taken in 2026-12-11). S20-31 built the whole view, the outline and the fallback; this PR admits PDFs.

**What stays.** Photos (S20-31's path), the outline's look and when it shows, the tiles (the crop), the viewer's chrome.

## 2. User stories

**US-1.** As a researcher, when I open a likeness cut from page 12 of a scanned register, I see page 12 with the likeness outlined, so I can see the entry it belongs to.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-1.1 | A likeness drawn on page 1 of a PDF Artifact, its region readable | `GetConclusionDetail`'s picture carries `whole_file` (media type `application/pdf`, no type identifiers) and `whole_page == 1`; a PNG likeness's `whole_page` is 0 |
| AC-1.2 | That likeness opened in the viewer | The band shows page 1 alone, fitted; no outline until the pointer is over the page |
| AC-1.3 | The pointer over the page, or keyboard focus with Keyboard navigation on | The 2pt accent box on the region's bounding box (S20-31 D-9 to D-11) |
| AC-1.4 | A one-page 100 × 200pt PDF, its page turned 90° | The drawn page is 800 × 400 pixels, the page's top-left mark at the drawn top-right, as the composer shows it |
| AC-1.5 | Stepping to a likeness on page 14 of the same PDF; then to one on page 14 again | Page 14 is drawn; the second shows at once from the hold |

**US-2.** As a VoiceOver user, I hear that the image is a page.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-2.1 | VoiceOver on the whole page | Label as today; value "Whole page the likeness was cut from" (user, 2026-12-17) |
| AC-2.2 | VoiceOver on a whole photo | "Whole photo the likeness was cut from", as today |

**US-3.** As a researcher, a PDF likeness with no page to draw still shows.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-3.1 | A PDF whose Citation names no file page | `WholeView` is not ok; no `whole_file`; the crop shows |
| AC-3.2 | `whole_page` past the document's end, the file missing, or the file not a PDF | The render refuses; the crop shows, VoiceOver value empty |
| AC-3.3 | The Artifact File is a type that is neither an image nor paged (`text/plain`) | No `whole_file`; the crop shows |

## 3. Scope

| In | Covered by |
| --- | --- |
| Go: a readable region on a cited PDF page has a whole view (Batch 12's first rule) | STEP-1, STEP-2, AC-1.1, AC-3.1, AC-3.3 |
| The page drawn through `ArtifactRegionCrop`'s PDFKit path with the page's full rect, off the main actor (PP-1, Batch 12's PDF rule) | STEP-3, AC-1.4 |
| The tile's whole view knows its page; holds keyed by file and page (PP-3) | STEP-4, AC-1.5 |
| The viewer renders the page, falls back to the crop, outlines it as a photo (PP-1, PP-2, PP-4, PP-W1) | STEP-5, AC-1.2, AC-1.3, AC-3.2 |
| VoiceOver value (PP-5) | STEP-5, AC-2.1, AC-2.2 |
| Measure the render at Scale | STEP-6 |

| Out | Home |
| --- | --- |
| A PDF viewer, paging, scrolling, text, links in the viewer | not planned (Batch 12's PDF rule) |
| PDF thumbnails on the tiles | [`docs/ideas/depictions-and-likenesses.md`](../../../ideas/depictions-and-likenesses.md) |
| A zoom, a toggle, a dimmed surround, a page number in the band | not planned (user, 2026-12-03; S20-D4 § 2.2) |

## 4. Current state

| Area | Where | Today |
| --- | --- | --- |
| Rule | `core/depictionvalue/depictionvalue.go` `WholeView(regionJSON, fileMediaType string)` | True only for a type with type identifiers: a PDF is refused |
| Stored types | `core/ingest/mediatypes/mediatypes.go` `stored`, `allowed`, `TypeIdentifiers` | `application/pdf` has an extension only; nothing says a type has pages |
| Handler | `api/ffi/handlers/conclusion_detail.go` `attachPictures` | Calls `WholeView` without the page; `l.Record.ArtifactPage` is at hand |
| Proto | `api/proto/engine.proto` `PictureDetail` | Fields 1–5; `whole_file = 5` says nothing of a page |
| Swift model | `macos/App/Platform/GenealogyStore.swift` `CatalogPicture.wholeFile`; `macos/App/Platform/GoStore.swift` `getConclusionDetail` (the `CatalogPicture` mapping) | No page |
| Tile | `macos/App/Features/Conclusions/ConclusionDetailGallery.swift` `ConclusionWholePicture`, `wholePicture(of:)` | File and outline; no page |
| Viewer | `macos/App/Features/Conclusions/ConclusionPictureViewer.swift` `ConclusionPictureStep.heldFiles`, `ConclusionPictureImage.Next`, `next(for:held:)`, `resolve`, `decode(_:limits:)`, `spokenValue`, `held` | Holds keyed by path alone; `decodeWhole` decodes a raster only; one spoken whole-view value |
| PDF draw | `macos/App/Features/ArtifactViewer/ArtifactRegionCrop.swift` `pageBox` (private), `maxLongEdge`, `maxPageScale`, `outputContext`, `scaledToFit`; `ArtifactViewerModel.taskOwnedPDF` | Draws a region's box of a page (mediaBox, rotation as displayed); no whole-page entry |
| Copy | `macos/App/Platform/L10n.swift` `L10n.Conclusions.likenessViewerWholePhoto` | Photo only |
| Tests | `core/depictionvalue/readable_test.go` `TestWholeView`; `core/ingest/mediatypes/mediatypes_test.go`; `api/ffi/handlers/conclusion_detail_test.go` `TestGetConclusionDetailPictureWholeFile`, `TestGetConclusionDetailPictureNoWholeFile` (row "not an image" damages the File to `application/pdf` and expects none); `macos/ProvenenciaTests/ConclusionPictureStepTests.swift`; `macos/ProvenenciaTests/ArtifactRegionCropTests.swift`; `macos/ProvenenciaTests/ArtifactFileFixtures.swift` `writeMarkedPDF` (a 100 × 200pt page, a black 10pt square at its top-left) | Photo only; the PDF row asserts what this PR changes |

**Precedent.** S20-31 ([#1299](https://github.com/Jake-Robins-Studios/provenencia/pull/1299)) built every piece this PR extends; its plan's **Next adds** names this shape. `PictureDetail.whole_file` (S20-31) is the field to copy for `whole_page`. `ArtifactRegionCrop.pageBox` is the draw to share (D-5).

## 5. Decisions

| ID | Decision | Why | Rejected |
| --- | --- | --- | --- |
| D-1 | `depictionvalue.WholeView(regionJSON, fileMediaType string, artifactPage int) (page int, ok bool)`: with a non-empty region, `(0, true)` for a type with type identifiers, `(artifactPage, true)` for a `mediatypes.Paged` type with `artifactPage >= 1`, else `(0, false)`; `attachPictures` passes `l.Record.ArtifactPage` | Batch 12's first rule; a PDF with no cited page has nothing to draw; `Readable` already tied the region's page to the Citation's | Reading the page out of the region JSON — a second parse of what `Outcome.ArtifactPage` holds |
| D-2 | Which types have pages is a `paged bool` column of `mediatypes`' `allowed` table, read by `mediatypes.Paged` | One table decides stored types, as `TypeIdentifiers` does | A string compare in `WholeView` |
| D-3 | Go sends the page to draw: `PictureDetail.whole_page` *(new)*, 0 for a raster, set from D-1 beside `whole_file` (user, 2026-12-17: the engine sends all the app needs) | Batch 12's first rule: the app has no media-type branch | The app reading `record.artifact_page` and classifying the File — a second classifier |
| D-4 | `ConclusionWholePicture.page` copies `CatalogPicture.wholePage`; the viewer draws a page when `page > 0`, else decodes a raster. The app's own guards are do-no-harm only (user, 2026-12-17): each path refuses a file it cannot read, and a refusal shows the crop | The engine decides; the app never crashes on what it is sent | `ArtifactViewerKind.classify` in the gallery |
| D-5 | The page is drawn by `ArtifactRegionCrop.wholePage`, one private draw shared with `pageBox` (Codebase fit): same scale rule, white fill, mediaBox, rotation as displayed | Batch 12's PDF rule; one draw keeps the page and the crop's box on one geometry | `PDFPage.thumbnail(of:for:)` — a second draw that may use the crop box |
| D-6 | Holds are keyed by file and page (`HeldFile`, § 6 macOS) | Two pages of one PDF are two images; one page shared by two likenesses is one | The path with a "#page" suffix — a key joined from values |
| D-7 | A page render runs on the one in-flight decode chain, wrapped as a `BoundedImageDecode.Decoded` (the `@unchecked Sendable` carrier off the main actor; § 6 macOS) | S13-15's one decode in flight; a refusal falls back through `next(for:held:)` unchanged | A second task beside `decodeTask` |
| D-8 | Spoken value of a shown whole view is `ConclusionWholePicture.spokenValue`: "Whole page the likeness was cut from" when `page > 0`, else S20-31's photo value (user, 2026-12-17) | The user's choice | One value for both |
| D-9 | Render once at that cap (a letter page is about 1583 × 2048 px); STEP-6 measures, it does not tune | Batch 12's third rule, carried over | A render sized to the band |

**Rules this plan bends.** None.

## 6. Design

### Codebase fit

| New *(this PR adds)* | Kind | Closest existing | Why not reuse or extend it |
| --- | --- | --- | --- |
| `stored.paged`, `mediatypes.Paged(mediaType string) bool` *(new)* | field, func | `stored.typeIdentifiers`, `TypeIdentifiers` | Its sibling column and reader |
| `WholeView`'s `artifactPage int` parameter and `page` result | signature | `WholeView` | Extended in place |
| `PictureDetail.whole_page = 6` *(new)*; `CatalogPicture.wholePage: Int = 0` *(new)* | proto field, field | `whole_file`, `wholeFile` | Their sibling |
| `ArtifactRegionCrop.wholePage(source: ArtifactViewerSource, pageIndex: Int) -> CGImage?` *(new)*, `nonisolated static` | func | `pageBox` | `pageBox`'s body becomes `private nonisolated static func pageImage(source: ArtifactViewerSource, pageIndex: Int, normalized: CGRect) -> CGImage?` *(new)*, ending in `scaledToFit` as today; nil for no document, no page at the index, a zero visual size or a zero box. `pageBox` passes `boundingRect(of: region.points)`, `wholePage` the unit rect |
| `ConclusionWholePicture.page: Int = 0` *(new)*, `heldFile: ConclusionPictureImage.HeldFile` *(new)*, `spokenValue: LocalizedStringResource` *(new)* | field, properties | `ConclusionWholePicture` | Its own facts |
| `ConclusionPictureImage.HeldFile: Hashable { relPath: String; page: Int }` *(new)* | struct | the `String` key of `held` and `heldFiles` | Replaces it (D-6) |
| `ConclusionPictureImage.pageDecode(_ source: ArtifactViewerSource, page: Int) -> Result<BoundedImageDecode.Decoded, BoundedImageDecode.Refusal>` *(new)*, `nonisolated static` | func | `BoundedImageDecode.decode(url:limits:)` | The page's counterpart, same result type (D-7) |
| `L10n.Conclusions.likenessViewerWholePage` *(new)* | key | `likenessViewerWholePhoto` | Its sibling value |

**Builds on.** S20-31's whole view, hold, `next(for:held:)` table and outline; `mediatypes`' stored-type table; `ArtifactRegionCrop`'s page draw.
**Deletes.** The `String` keys of `held` and `heldFiles`; `decode(_ relPath:limits:)` becomes `decode(_ work:)`; `Next.decodeWhole`'s `CatalogFileRef` payload becomes `ConclusionWholePicture`; `spokenValue`'s inline photo string (now `whole.spokenValue`); `pageBox`'s body (moved into `pageImage`). The `TestGetConclusionDetailPictureNoWholeFile` row "not an image" changes to `text/plain`.
**Next adds.** Another paged type is a `paged: true` cell in Go, and a draw for it in `resolve` if PDFKit cannot draw it.

### Reach

| New path or state | Destination | Checked |
| --- | --- | --- |
| A PDF tile with a whole view | `ConclusionPictureViewer.resolve`, `imageContent` | `.task(id: step.tile.id)` reloads per tile; a refused render shows the crop through `next(for:held:)` |
| Two held tiles on different pages of one PDF | the hold | Two keys (T-5); pruned to `heldFiles` on each load |
| Event and Place tiles gain `page` too (`tiles(from:)` is shared) | none: no viewer there | Deliberate, as S20-31 |

### Scale

At the map's Scale: one render per picture shown and per held neighbour, at most 2048 px long (about 16 MB); three held pages about 48 MB. PDFKit decodes a scanned page's embedded image to draw it; STEP-6 measures that. Go: no new read.

### Edges

- **Assumptions.** The region is normalized to the page as the composer displays it: `ArtifactPDFViewport` sets `displayBox = .mediaBox`, and `pageImage` draws the mediaBox with rotation applied, as `pageBox` does; T-7 holds the rotated case. `ConclusionPictureImage.frame` takes the render's pixel size as it takes a photo's.
- **Neighbors.** T-0's rows; a raster with a cited page still sends `whole_page` 0 (T-2); one page shared → one hold, two pages → two (T-5).
- **Removed inputs, other writers.** As S20-31: a page change empties the region (`Readable`); a File change reports `ReadSourceRecords`.
- **Do no harm.** `whole_page > 0` with a File that is not a PDF: `PDFDocument(url:)` returns nil → refused → the crop. `whole_page == 0` with a PDF: `ImageHeaderDecode` refuses a sniffed type outside the identifiers (empty for a PDF) → the crop. The page is drawn into a bitmap context: PDFKit runs no script and follows no link there.
- **Untrusted size.** Any page renders to at most `maxLongEdge`; a zero-size page or an index past the end → nil (T-7); PDFKit opens the file lazily. A locked PDF draws blank, as `pageBox` cuts it today.

### Schema

None — no catalog change.

### Go core

| Package | Change |
| --- | --- |
| `core/ingest/mediatypes` | `stored.paged`; `"application/pdf": {ext: ".pdf", paged: true}`; `Paged` reads the table through `Normalize`, as `TypeIdentifiers` does |
| `core/depictionvalue` | `WholeView` per D-1; its doc comment names the cited page of a paged File |

### FFI

`api/proto/engine.proto`, in `PictureDetail`, below `whole_file` (whose comment becomes "a raster or paged Artifact File"):

```proto
  // whole_page is the 1-based file page of whole_file to draw when it is a
  // paged File (a PDF); 0 when whole_file is a raster image or absent (S20-32).
  uint32 whole_page = 6;
```

`attachPictures` sets `WholeFile` and `WholePage: uint32(page)` from D-1's result, and its doc comment says "a raster or paged Artifact File". Regenerate with `./scripts/generate-proto.sh` on the Mac. `CatalogPicture.wholePage` is mapped in `GoStore.getConclusionDetail` as `Int($0.wholePage)`; its doc comment names the page.

### macOS

Requirements (brief S20-D4 § 4): **PP-1** the page fitted, centred, aspect kept, white on the sunken band; **PP-2** S20-D3's outline on hover and keyboard focus; **PP-3** a neighbour on another page shows its page; **PP-4** no page → the crop, as today; **PP-5** VoiceOver value per D-8; **PP-W1** Wide as S20-D3. The brief's § 2.2 lists what the board is not.

Frames, in words (board agreed 2026-12-17):

- `pp-1a` Regular: the viewer over the Person page, "2 / 5"; the band holds a portrait register page, white, fitted and centred on the sunken band; the pointer is over it and the 2pt accent box surrounds the photograph beside the second entry; the record row ends "image 12". `pp-1b` Wide: the same at the Wide panel width, band 950pt.
- `pp-2a`, `pp-2b` the band alone: pointer off (no box), pointer over (box); keyboard focus is S20-D3's `lv-2c`; a note gives the VoiceOver value.
- `pp-3` the band on "3 / 5": page 14, the box at the foot of the page.

| Building block | Component | Home | Notes |
| --- | --- | --- | --- |
| Whole page | `Image(nsImage:)` | `imageContent` `.decoded` | As a photo |
| Outline, focus ring, crop, mark, spinner | as S20-31 | `imageContent`, `imageArea` | Unchanged |

`heldFile` is `HeldFile(relPath: file.relPath, page: page)`; a crop's is page 0. The hold becomes `held: [HeldFile: Held]`, `heldFiles: Set<HeldFile>` (the prune in `load` follows), and `next(for: ConclusionDetailPicture, held: [HeldFile: Held])` keeps S20-31's table, returning `.decodeWhole(ConclusionWholePicture)`. In `resolve`, `.decodeWhole(let whole)` builds `source = whole.file.viewerSource(projectDir:)`; when `whole.page == 0` its work is `BoundedImageDecode.decode` with `.artifact(typeIdentifiers: source.typeIdentifiers)` as today, else `pageDecode(source, page: whole.page)`; either result is stored under `whole.heldFile`. `pageDecode` calls `ArtifactRegionCrop.wholePage(source:pageIndex: page - 1)` and returns `Decoded(raster: image, image: NSImage(cgImage: image, size: NSSize(width: image.width, height: image.height)), pixelSize: (image.width, image.height))`; the frame reads the held `CGSize` (the pixel size), never `NSImage.size`. `decode(_ work: @escaping @Sendable () -> Result<BoundedImageDecode.Decoded, BoundedImageDecode.Refusal>) async -> Held?` keeps today's order and checks, running `work` detached as the new `decodeTask`. The raster works resolve `ProjectFiles.objectURL` inside and return `.failure(.unreadable)` when it is nil. `spokenValue`'s whole-view arm is `Text(step.tile.whole?.spokenValue ?? L10n.Conclusions.likenessViewerWholePhoto)`.

### Strings

L10n key *(new)*: `L10n.Conclusions.likenessViewerWholePage` = "Whole page the likeness was cut from" (`conclusions.person.likenessViewer.wholePage`, comment "Accessibility value of the likeness viewer's image when it shows the whole PDF page the likeness was cut from"). Removed: none.

## 7. Steps

**STEP-1 — Paged types and the whole-view rule**
Files: `core/ingest/mediatypes/mediatypes.go`, `mediatypes_test.go`, `core/depictionvalue/depictionvalue.go`, `readable_test.go`, `api/ffi/handlers/conclusion_detail.go` (the one `WholeView` caller). Skill: `add-depiction-value`.
Do: D-1, D-2. Add T-0, T-1, T-3 (the existing "not an image" row fails once a PDF is admitted).
Check: `scripts/test.sh go ./core/ingest/mediatypes`, `./core/depictionvalue` and `./api/ffi/handlers` pass.

**STEP-2 — A PDF likeness's whole file on the wire**
Files: `api/proto/engine.proto`, generated Go and Swift, `api/ffi/handlers/conclusion_detail.go`, `conclusion_detail_test.go`. Skill: `add-ffi-handler`.
Do: per FFI; `./scripts/generate-proto.sh` on the Mac. Add T-2.
Check: `scripts/test.sh go ./api/ffi/handlers` passes.

**STEP-3 — Draw a whole page**
Files: `macos/App/Features/ArtifactViewer/ArtifactRegionCrop.swift`, `macos/ProvenenciaTests/ArtifactRegionCropTests.swift`. Skill: `add-swift-test`. This and every later step runs on the Mac.
Do: D-5; `ArtifactRegionCrop`'s type doc names the whole page beside the region cut. Add T-7.
Check: `scripts/test.sh swift -only-testing:ProvenenciaTests/ArtifactRegionCropTests` passes (the `pdf*` cut tests unchanged).

**STEP-4 — The tile's page and the hold key**
Files: `GenealogyStore.swift`, `GoStore.swift`, `ConclusionDetailGallery.swift`, `ConclusionPictureViewer.swift` (`HeldFile`, `heldFiles`, `Next`, `next(for:held:)`), `macos/ProvenenciaTests/ConclusionPictureStepTests.swift`.
Do: D-4, D-6, per § 6 macOS; the test helper `tiles(_:whole:)` takes `[String: (path: String, page: Int)]`, building an `application/pdf` File when the page is above 0; the doc comments of `ConclusionWholePicture`, `ConclusionDetailPicture.whole`, `Held`, `next(for:held:)`, `heldFiles`, `ConclusionPictureImage.decoded` and `load()` say "photo or page" and "by file and page". Add T-4, T-5, T-6.
Check: `scripts/test.sh swift -only-testing:ProvenenciaTests/ConclusionPictureStepTests` passes.

**STEP-5 — The viewer renders the page and says so**
Files: `ConclusionPictureViewer.swift`, `ConclusionDetailGallery.swift` (`spokenValue`), `L10n.swift`, `Localizable.xcstrings`, `ConclusionPictureStepTests.swift`. Skills: `add-localized-string`, `add-ui-component`.
Do: D-7, D-8, per § 6 macOS and Strings; `spokenValue`'s doc names both values; `BoundedImageDecode.Decoded`'s doc says it also carries a page render, whose `image` is at its pixel size. Add T-8.
Check: the suite passes; manual checks 1–5.

**STEP-6 — Measure at Scale (throwaway)**
Files: none committed.
Do: a throwaway test writes a one-page letter-size PDF (CGContext PDF) holding a 6000 × 4000 JPEG (random bytes in a `CGContext`, encoded at quality 0.9 with `CGImageDestination`) drawn to the page, renders it seven times through `ArtifactRegionCrop.wholePage`, and prints the median. Delete the test.
Check: the median in the PR body.

**STEP-7 — Docs**
Files: `completed.md`, `deployment-plan.md` (map row), this plan (status), the S20-D4 brief (to `docs/deployment-plan/spike-20/design/archive/`) and `docs/deployment-plan/spike-20/design/README.md`, `docs/conclusion-layer-data-model.md` (the gallery paragraph's parenthesis: "a raster Artifact File, or the cited page of a PDF, and a readable region on it"), `gallery-viewer-whole-image.md` (Status line: both halves landed; Shape 1's "the file page for a PDF is `record.artifact_page`" → "Go sends the page as `whole_page`").
Do: per the Definition of done. Bump 0.90.0 → 0.91.0 in `VERSION`, `core/version.go` and `MARKETING_VERSION` (`macos/Provenencia.xcodeproj/project.pbxproj`, every `MARKETING_VERSION` line), or the next minor if `main` moved.
Check: `python3 scripts/check-plan-docs.py` on the touched docs reports no errors.

Commits: one per behavior. The subject is one full imperative sentence that says what changed for the researcher, ending in a period, like the rest of `git log`. No WIP commits.

## 8. Tests

| ID | Layer | File · test | Case: input → expected | Covers |
| --- | --- | --- | --- | --- |
| T-0 | Go | `core/depictionvalue/readable_test.go` `TestWholeView` (gains a page column) | `Region` + `image/png` page 0 → (0, true); + `image/jpeg` page 1 → (0, true); + `application/pdf` page 12 → (12, true); + `application/pdf` page 0 → (0, false); + `text/plain` page 1 → (0, false); empty region + `application/pdf` page 1 → (0, false); region + "" page 1 → (0, false) | D-1, AC-3.1 |
| T-1 | Go | `core/ingest/mediatypes/mediatypes_test.go` `TestPaged` *(new)* | `application/pdf` → true; `Application/PDF; x=y` → true; `image/png` → false; `text/plain` → false; "" → false | D-2 |
| T-2 | Go | `api/ffi/handlers/conclusion_detail_test.go` `TestGetConclusionDetailPictureWholeFile` (table: rows "png" as today, "pdf" *(new)*) | The fixture cites page 1 (`depictionvaluetest.Locator`); the damage changes only the media type, deliberately (Go reads no PDF bytes). "pdf": `damageCatalog(t, dir, "UPDATE files SET media_type = 'application/pdf' WHERE id IN (SELECT file_id FROM artifacts)")` after promote → `whole_file.media_type == "application/pdf"`, `type_identifiers` empty, `whole_page == 1`, region and crop as the "png" row; "png" → `whole_page == 0` | AC-1.1 |
| T-3 | Go | same file, `TestGetConclusionDetailPictureNoWholeFile` row "not an image" | the damage sets `media_type = 'text/plain'` → `whole_file` nil, region kept | AC-3.3 |
| T-4 | Swift | `macos/ProvenenciaTests/ConclusionPictureStepTests.swift` `tilesCarryTheWholeView` (extended) | `wholeFile` set and `wholePage` 12 → `whole.page == 12`, `L10n.string(whole.spokenValue) == L10n.string(L10n.Conclusions.likenessViewerWholePage)`; `wholePage` 0 → `page == 0`, `spokenValue` reads as `likenessViewerWholePhoto` | D-4, D-8, AC-2.1, AC-2.2 |
| T-5 | Swift | same file, `holdsTheShownTileAndItsNeighbours` (extended) | a and b on PDF P page 3, c on P page 14, showing b → `heldFiles` = {(P, 3), (P, 14), the three crops at page 0}; a and b on P page 3 alone → one (P, 3) | AC-1.5, D-6 |
| T-6 | Swift | same file, `picksWhatTheTileShows` | each row as today, keyed by `HeldFile`, with `.decodeWhole` reporting the tile's `ConclusionWholePicture`; a PDF tile on page 3 with (P, 3) held → show whole; with (P, 14) held only → decodeWhole; a refused (P, 3) with its crop held → show crop, no outline (VoiceOver value empty) | D-6 |
| T-7 | Swift | `macos/ProvenenciaTests/ArtifactRegionCropTests.swift` `wholePageIsTheDisplayedPage` *(new)* | `writeMarkedPDF` rotation 0 → `wholePage(pageIndex: 0)` 400 × 800, first pixel dark, last light; rotation 90 → 800 × 400, the mark at the top-right; `pageIndex: 1` → nil | AC-1.4, AC-3.2, D-5 |
| T-8 | Swift | `ConclusionPictureStepTests.swift` `rendersTheWholePage` *(new)* | `ArtifactFileFixtures.writeMarkedPDF(projectDir: ArtifactFileFixtures.uniqueProjectDir(), relPath: "objects/m.pdf", rotation: 0)`, source `ArtifactViewerSource(projectDir:, relPath: "objects/m.pdf", mediaType: "application/pdf")`: `pageDecode` page 1 → success, `pixelSize` (400, 800); page 2 → `.failure(.unreadable)`; a missing file → `.failure(.unreadable)`; a PNG at that path, page 1 → `.failure(.unreadable)` | AC-3.2, D-7 |

Must stay green: everything `scripts/gate.sh` runs. Most likely to break: `ArtifactRegionCropTests` (`pdf*` cuts after the move), `ConclusionPictureStepTests`, `TestGetConclusionDetailWarmReadsNoReconcilerOrGallerySQL`.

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
- [ ] STEP-6's render median is in the PR body
- [ ] This plan: Status → Landed in #N (date); a Landed note lists every difference from the plan
- [ ] deployment-plan.md: map row status; completed.md: one short paragraph of what shipped
- [ ] Brief moved to spike-20/design/archive/ and spike-20/design/README.md updated
- [ ] Domain doc updated: docs/conclusion-layer-data-model.md gallery paragraph (STEP-7)
- [ ] PR description: what shipped, AC evidence, deviations, manual check
```

## 10. Manual check

Use a project with a Person whose gallery holds two likenesses cut from page 12 of a scanned PDF, one from page 14 of it, one from a photo, and one from a PDF Citation with no page (drawn on a PDF Artifact cited without a page, if the composer allows it; else skip that likeness).

1. AC-1.2, AC-1.3: open the first page-12 likeness. Page 12 shows alone, fitted, white on the band, no box. With the pointer over it, the box sits where the likeness was drawn in the composer and holds what the tile shows.
2. AC-1.5: step to the second page-12 likeness: page 12 at once, its own box. Step to the page-14 one: page 14.
3. AC-1.3: with Keyboard navigation on, reopen: ring and box together.
4. PP-W1: widen the pane past 1600pt: the band's Wide height; page and box scale together.
5. AC-2.1, AC-2.2: VoiceOver on a page: "Whole page the likeness was cut from"; on the photo: "Whole photo the likeness was cut from".
6. AC-3.1, AC-3.2: the likeness with no page shows the crop. Quit, rename the PDF in the objects folder, reopen: the PDF likenesses show their crops. Rename it back.
7. A PDF whose page is rotated in the composer: the viewer shows it turned the same way, the box on the likeness.

## 11. Risks and stop conditions

**Stop and report if:**

- STEP-6's median render is over 500 ms (a smaller render is the user's call).
- `ArtifactPDFViewport` no longer draws the mediaBox, or `pageBox`'s geometry no longer reduces to `pageImage` with the unit rect giving the visual page rect.
- The `pdf*` tests in `ArtifactRegionCropTests` change result after STEP-3.
- `TestGetConclusionDetailWarmReadsNoReconcilerOrGallerySQL` reads `artifacts` or `depiction_values` after STEP-2.
- The board and D-5 or PP-1 disagree (a page number, page controls, a border, or a different box).

## 12. Open questions

None.

## 13. PR

**Title:** S20-32 — A likeness from a PDF shows its page
**Body:** objective in one sentence; what shipped against US-1 to US-3; AC evidence; STEP-6's figure; deviations from the plan; manual check; `Plan: docs/deployment-plan/spike-20/prs/S20-32-gallery-viewer-pdf-page.md`.
