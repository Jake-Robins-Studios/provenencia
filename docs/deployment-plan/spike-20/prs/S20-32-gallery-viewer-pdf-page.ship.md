# Ship log — S20-32 A likeness from a PDF shows its page

**Plan:** [`S20-32-gallery-viewer-pdf-page.md`](S20-32-gallery-viewer-pdf-page.md) · **Branch:** `s20-32-gallery-viewer-pdf-page` · **PR:** #1303
**State:** ready

## Round 0 — implement
Head `52cb85caf`. Lint PASS. Report: version 0.91.0 → 0.92.0 (main was already at 0.91.0); `spokenValue` and its key landed in STEP-4, not STEP-5 (T-4 asserts it), recorded in the Landed note; S20-D4 brief archived. STEP-6 page render: 239 ms median (228–274) for a letter page holding a 6000 × 4000 JPEG, under the 500 ms stop line.

## Round 1 — review
Gate (beside review): PASS (no perf) at `52cb85caf`. Reviewers: CON, MNT, UX, SEC+PRF (route-reviewers: all four RUN).

| ID | Lens | Severity | Title | Decision | Evidence / reason |
| --- | --- | --- | --- | --- | --- |
| SEC-1 | SEC | minor | A non-finite page media box passes `pageImage`'s `> 0` guard; `Int(NaN)` traps. `wholePage` now reaches it from the read-only viewer | Fix now → F-1 | Read `ArtifactRegionCrop.swift:136-141`: guard admits `+Inf`; `scale = 2048/Inf = 0`, `Inf*0 = NaN`. Crash on a crafted file in code this PR changes; small, agreed, reversible. Failing test first decides it |
| MNT-2 | MNT | nit → minor | `BoundedImageDecode.Decoded`'s `image` and `pixelSize` field docs describe only a file decode | Fix now → F-2 | Stale comment in a file this PR changes |
| UX-1 | UX | nit → minor | `isPointer`, `pointer`, `focusVisible` comments say "the photo" | Fix now → F-2 | Stale comment in a file this PR changes |

CON: no findings (all 11 ACs mapped to code and a test). UX: no findings beyond UX-1.

Nits (logged): `MNT-1 · ConclusionPictureViewer.swift:344 · the "?? likenessViewerWholePhoto" fallback cannot run; read the shown view's spokenValue or drop it` · `MNT-3 · ConclusionPictureViewer.swift:112-128,500-507 · pageDecode returns a Result, rasterDecode a closure; one shape would read the same`

### Fix plan 1
**F-1 — Refuse a non-finite page size in the shared page draw** (from SEC-1)
Files: `macos/App/Features/ArtifactViewer/ArtifactRegionCrop.swift`, `macos/ProvenenciaTests/ArtifactRegionCropTests.swift`, the PDF fixture helper if it needs a raw-MediaBox writer. Skill: `add-swift-test`.
Failing test first: a row in `wholePageIsTheDisplayedPage` (or a sibling `@Test`): a PDF whose `/MediaBox` width is a 400-digit integer, drawn through `ArtifactRegionCrop.wholePage(source:pageIndex: 0)`, returns nil rather than trapping. Run it before the fix; if PDFKit clamps the box so the test passes unfixed, report F-1 **Not reproduced** with the media box it read, and make no code change.
Do: add `visual.width.isFinite, visual.height.isFinite` to the `visual` guard in `pageImage` (it covers `pageBox` too).
Check: the test passes; `scripts/test.sh` for `ArtifactRegionCropTests`; scripts/lint.sh PASS.

**F-2 — Say "photo or page" in the comments this PR left photo-only** (from MNT-2, UX-1)
Files: `macos/App/Platform/BoundedImageDecode.swift` (`Decoded.image`, `Decoded.pixelSize` field docs: add a clause for a page render — size in points of the drawn page, no EXIF), `macos/App/Features/Conclusions/ConclusionPictureViewer.swift` (comments on `isPointer`, `pointer`, `focusVisible`).
Do: comments only.
Check: scripts/lint.sh PASS.

## Round 1 — fix
Head `a9ae5dae0`. Lint PASS. F-2 done (comments only). F-1 **Not reproduced**: a PDF with `/MediaBox [0 0 <400 nines> 200]` through `wholePage(pageIndex: 0)` returned a 2048 × 1 image, not nil and no trap; PDFKit clamps the box to a finite value. Test and fixture reverted; no code change. SEC-1 → **Rejected** on that output.

## Round 2 — review
Gate: none beside it (step 8 runs the full gate). Reviewers: none (no Fix-now blocker or major in round 1).
- MNT-2 (F-2): **Not resolved**. The new clauses say a page render's `image` and `pixelSize` are "the drawn page's size in points". `ConclusionPictureImage.pageDecode` (`ConclusionPictureViewer.swift:124-127`) sets both to the rendered bitmap's pixel size (`image.width`, `image.height`, long edge up to 2048). → F-3.
- UX-1 (F-2): **Resolved**. `isPointer`, `pointer`, `focusVisible` say "photo or page".

### Fix plan 2
**F-3 — Say what a page render's size really is** (from MNT-2, F-2)
Files: `macos/App/Platform/BoundedImageDecode.swift`.
Do: in `Decoded.image` and `Decoded.pixelSize` docs, replace "the drawn page's size in points" with what `ConclusionPictureImage.pageDecode` sets: the rendered page bitmap's size in pixels (long edge capped by `ArtifactRegionCrop`'s page draw). Comments only.
Check: scripts/lint.sh PASS.

## Round 2 — fix
Head `48c78e017`. Lint PASS. F-3 done (comments only); read by the orchestrator: both clauses now say the rendered page bitmap's size in pixels. MNT-2 **Resolved**.

## Result
`origin/main` unmoved since the branch was cut. Full gate PASS at `48c78e017` (go-perf and swift-perf ran). Open: none · follow-ups: none · to user: —

## Cost
Plan: 4,657 words (check-plan-docs info line).

| Round | Agent | Model | Tokens |
| --- | --- | --- | --- |
| 0 | implementer | sonnet | 153k |
| 1 | CON | opus | 82k |
| 1 | MNT | opus | 75k |
| 1 | UX | opus | 66k |
| 1 | SEC+PRF | opus | 74k |
| 1 | implementer | sonnet | 75k |
| 2 | implementer | sonnet | 63k |
| | **Total** | | **588k** |
