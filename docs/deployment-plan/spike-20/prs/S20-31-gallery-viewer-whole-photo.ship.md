# Ship log — S20-31 The gallery viewer shows the whole photo with the likeness outlined

**Plan:** [`S20-31-gallery-viewer-whole-photo.md`](S20-31-gallery-viewer-whole-photo.md) · **Branch:** `s20-31-gallery-viewer-whole-photo` · **PR:** #1299
**State:** ready

## Round 0 — implement
Head `c8eeb26fb`. Lint PASS. Report deviations: version bump 0.89.0 → 0.90.0 (plan said 0.85.1 base); plan Status written "Landed in #1299 (2026-12-16)" for check-plan-docs; map Ships line `heldIDs` → `heldFiles`; three doc comments reworded beyond the plan's list. STEP-8: decode median 175 ms (6000×4000 JPEG, 7 runs, 135–360 ms; stop line 500 ms); memory not read from Xcode's gauge (in-process probe inconclusive; ~290 MB for three by arithmetic), added as manual check 8. AC-1.2, 1.3, 2.1–2.3 manual only.

## Round 1 — review
Gate (beside review): PASS (no perf) at `c8eeb26fb`. Reviewers: CON, MNT, UX, SEC+PRF (route-reviewers, all RUN).

| ID | Lens | Severity | Title | Decision | Evidence / reason |
| --- | --- | --- | --- | --- | --- |
| UX-1 | UX | minor | Stepping with the pointer resting on the photo drops the outline until the pointer leaves and re-enters | Fix now → F-1 | verified: `isHovering = false` on step (line 206); `.onHover` sits only on the `.decoded` `Image` (316), which leaves the tree while the next tile is `.waiting`; nothing sets it true again without a pointer move. AC-1.5 settles the result. The fix moves hover tracking from the framed `Image` to `imageArea` with a rect test, keeping D-11's rule (the photo, not the band); listed under Calls made in review |
| UX-2 | UX | minor | VoiceOver says "the likeness is outlined" when no outline is drawn (Keyboard navigation off) | To user | D-10 (when the box shows) and D-12 (the spoken words) are the user's 2026-12-16 calls; either fix changes one. Asked at hand-off |
| PRF-1 | PRF | minor | Three held full-size decodes of large archival scans cost 0.8–2.4 GB | To user | Out row "A downsampled decode or a larger memory budget … the user decides" and D-14. STEP-8's figure is for 24 MP photos; a 600 dpi scan was not measured, so this is not rejected. Asked at hand-off |
| MNT-1 | MNT | minor | The viewer hand-builds the decode instead of calling `CatalogFileRef.viewerSource`, as the plan's Codebase fit row says | Fix now → F-2 | verified: `resolve` `.decodeWhole` reads `whole.file.typeIdentifiers` and the bare path (line 429); `rg "viewerSource\("` finds no viewer caller |
| MNT-2 | MNT | minor | `Next.decodeWhole` carries only a path, so `resolve` re-reads `tile.whole` behind an impossible-state guard | Fix now → F-2 | verified: line 81 `decodeWhole(String)`, line 103 `.decodeWhole(whole.file.relPath)` |
| MNT-3 | MNT | minor | `CatalogArtifact.viewerSource` repeats the `application/octet-stream` fallback its callee holds | Fix now → F-3 | file this PR changes; plain |
| CON-1 | CON | minor | Map Ships lines (S20-31, S20-32) and the design doc's Shape 1 still name a "source message" | Fix now → F-4 | `rg "source message\|gains a source\|gains the source" docs/deployment-plan/spike-20/` hits map :347 (row), :784, design :28; misleads S20-32's planner |

Nits (logged): `UX-3 · ConclusionPictureViewer.swift:274 · NSApp.isFullKeyboardAccessEnabled not observed; note it in the doc comment` · `MNT-4 / CON-2 · ConclusionPictureViewer.swift:338 · empty then-branch in if case .show` · `MNT-5 · conclusion_detail.go:123 · split the four-clause if into named locals` · `MNT-6 · ConclusionDetailGallery.swift:939 · ConclusionWholePicture vs Go's WholeView naming`

### Fix plan 1

**F-1 — Keep the outline under a resting pointer when the viewer steps** (from UX-1)
Files: `macos/App/Features/Conclusions/ConclusionPictureViewer.swift`.
Failing test first: none reaches SwiftUI hover; if the rect test is a pure function (pointer point, band size, fitted frame → inside?), add a Swift test for it in the viewer's tests (inside, outside beside the photo, nil pointer).
Do: replace `.onHover { isHovering = $0 }` on the framed `Image` with `.onContinuousHover` on `imageArea` storing the pointer location (nil on `.ended`); derive `isHovering` as "that point lies inside the fitted image's rect, centred in the band" from `ConclusionPictureImage.frame`; drop the `.onChange(of: step.tile.id) { isHovering = false }` reset. D-11's rule (the photo counts, the band beside it does not) holds; record the mechanism change in the plan's Landed note.
Check: scripts/lint.sh PASS; the viewer's Swift tests pass.

**F-2 — Decode the whole photo through `CatalogFileRef.viewerSource`, carried on `Next`** (from MNT-1, MNT-2)
Files: `macos/App/Features/Conclusions/ConclusionPictureViewer.swift`, its tests (T-10).
Do: make the case `.decodeWhole(CatalogFileRef)`; `next(for:held:)` returns `.decodeWhole(whole.file)`; in `resolve`, `let source = file.viewerSource(projectDir: projectDir)` and decode `source.relPath` with `.artifact(typeIdentifiers: source.typeIdentifiers)`; key `held` by the file's `relPath`; drop the `tile.whole` guard. Update T-10's `result` helper to print `file.relPath`.
Check: `rg -n "viewerSource\(" macos/App` shows the viewer's call; T-9, T-10 pass; scripts/lint.sh PASS.

**F-3 — Spell the octet-stream fallback once** (from MNT-3)
Files: `macos/App/Features/Catalog/CatalogArtifact+Viewer.swift`.
Do: route the no-file branch through `CatalogFileRef.viewerSource` (a private empty `CatalogFileRef`), so the fallback literal lives only there.
Check: `rg -n "application/octet-stream" macos/App/Features/Catalog/CatalogArtifact+Viewer.swift` prints one line; `ArtifactViewerModelTests` pass; scripts/lint.sh PASS.

**F-4 — Retire "source message" from the map and the design doc** (from CON-1)
Files: `docs/deployment-plan/spike-20/deployment-plan.md` (S20-31 Ships, S20-32 Ships, and the S20-31 map row if it says "source"), `docs/deployment-plan/spike-20/gallery-viewer-whole-image.md` Shape 1.
Do: S20-31 Ships: "`PictureDetail` gains `whole_file`; the region rides on `record.recorded`'s depiction", drop "`FakeStore`". S20-32 Ships and map row: Go's `depictionvalue.WholeView` admits a PDF and the page is `record.artifact_page`, as the plan's "Next adds" says. Shape 1: match the reworded Batch 12 rule.
Check: `rg -n "source message|gains a source|gains the source|picture's source" docs/deployment-plan/spike-20/` prints nothing; scripts/lint.sh PASS.

## Round 1 — fix
Head `b19a91020`. Lint PASS. F-1 to F-4 done. F-1 had no red test first: the new pure `ConclusionPictureImage.isPointer(_:over:centredIn:)` and `outlinesOnlyWhilePointerIsOverThePhoto` passed on first run; the hover wiring itself is a manual check. F-4's check still hits D-2's rejected alternative in the plan and the review/ship logs, all outside its file list; map and design doc clean.

Round 2: no reviewer goes back (no Fix-now blocker or major). Read by the orchestrator:
- UX-1 **Resolved**: `.onContinuousHover` and `.onGeometryChange` on `imageArea` (padding is symmetric, so the photo stays centred in the measured area); the step reset is gone; plan Landed note records the D-11 mechanism change.
- MNT-1, MNT-2 **Resolved**: `.decodeWhole(CatalogFileRef)`; `resolve` decodes `file.viewerSource(projectDir:)`; the `tile.whole` guard is gone.
- MNT-3 **Resolved**: one `application/octet-stream` literal, via a private `noFile`.
- CON-1 **Resolved**: map row, both Ships lines and Shape 1 reworded.

## Result
Full gate PASS at `b19a91020` (main unchanged since the branch was cut) · open: none blocking · follow-ups: none yet · to user: UX-2, PRF-1 (answered below)

## User round 1 — quick fix
Batch: UX-2, PRF-1 answers (user, 2026-12-16). Path chosen by the user: quick fix ("You can reword the voiceover").

| ID | Note | Decision |
| --- | --- | --- |
| UX-2 | Reword the VoiceOver value | Fixed in `f1ddb34ed`: "Whole photo the likeness was cut from"; plan D-12, AC-2.3, manual check 5, map and completed.md updated. No test reaches the copy |
| PRF-1 | Large-scan memory into a performance idea file | Written to `docs/ideas/performance-possibilities.md` ("The likeness viewer holds three full-size photos") in `1e914c356`, on the user's explicit ask |

Gate PASS at `1e914c356`.

## User round 2 — quick fix
Batch: USR-1, USR-2, USR-3 (user, 2026-12-16). Path chosen by the user: quick fix.

| ID | Note | Decision |
| --- | --- | --- |
| USR-1 | A focus ring sits around the whole photo and nothing removes it | Dropped (user): Keyboard navigation was on (`AppleKeyboardUIMode` 2), so D-10 drew the ring on the focused photo; with it off, as expected |
| USR-2 | The likeness box shows permanently, not only on hover | Dropped (user): same cause as USR-1 (D-10 ties the box to focus) |
| USR-3 | The Portrait badge is shorter than "Use as Portrait", so the sheet resizes when a step passes the lead | Fixed in `312190d9b`: the viewer's footer holds `PVControlSize.md.height`. No test (a look check) |

Gate PASS at `312190d9b`.

## Cost
Plan: 5,438 words (check-plan-docs info line).

| Round | Agent | Model | Tokens |
| --- | --- | --- | --- |
| 0 | implementer | sonnet | 241k |
| 1 | CON | opus | 101k |
| 1 | MNT | opus | 101k |
| 1 | UX | opus | 73k |
| 1 | SEC+PRF | opus | 68k |
| 1 | implementer (fix) | sonnet | 88k |
| U1 | orchestrator (quick fix) | — | — |
| U2 | orchestrator (quick fix) | — | — |
| | **Total** | | **672k** |
