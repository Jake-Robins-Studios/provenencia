# Ship log — S19-02 A card's layout apart from its paint

**Plan:** [`S19-02-card-layout-split.md`](S19-02-card-layout-split.md) · **Branch:** `s19-02-card-layout-split` · **PR:** #1196
**State:** ready

## Round 0 — implement
Head `fe59e5a18`. Gate PASS (orchestrator run). Report deviations:
- AC-2.4 "== 46" not true (a one-line "Value 0" row is 52.2pt; 46 is the minimum); `rowHeightFollowsItsValue` asserts ≥ 46 and wrapped > short.
- `GraphCanvasEdgeGeometryTests.citedBridgeCitationEditSitsBelowSubjectEdit` now compares `midY`: `minY > maxY` held only for the deleted constants fallback; measured layouts already overlapped 10×5pt.
- Header `Style` holds `blockInset`/`blockGap` (bridge measures title at 194pt/1pt, paints at 142pt/2pt) to keep pixels.
- Part layouts hold their whole `rect`; `hitMap` is `@MainActor`; new helpers `EvidenceBridgeCard.origin(for:dragOffset:)` and `EvidenceCardHeaderLayout.typeAndRef`.
- Pre-existing paint bug kept for pixel equality: a Subject card's description and "Connecting from" line paint before the card fill. Recorded in the plan's Landed note; follow-up question for the user.
- Pixel capture: 39 fixtures, 78 light/dark PNGs byte-identical, 39 `actionTargets` lines identical.

## Round 1 — review
Reviewers: CON, MNT, UX, SEC+PRF (routed by `scripts/route-reviewers.py`). UX: no findings.

| ID | Lens | Severity | Title | Decision | Evidence / reason |
| --- | --- | --- | --- | --- | --- |
| CON-1, MNT-1 | CON+MNT | blocker | Row and Add parts store `height` and `rect` separately; `restacked` with a taller part paints and hit-tests the old height | Fix now → F-1 | verified: `EvidenceCardPartLayouts.swift:156,158,237,240` stored vars; `stack` reads `height`, `hitMap`/painter read `rect`; footer already computes `height` from `rect` (:274) |
| MNT-2 | MNT | major | Row-building recipe (`leading`, `valueWidth`, `.map`) copied in both kind layouts and the part test; next adds must copy it again | Fix now → F-2 | verified: `EvidenceSubjectCardLayout.swift:71-80`, `EvidenceBridgeCardLayout.swift:63-72` identical; same-pass cleanup |
| MNT-3 | MNT | major | Bridge `editCitation` region holds the 12pt icon while header regions hold 28pt hits; readers grow it with `centeredHit(minSize:)` | Fix now → F-3 | verified: `EvidenceBridgeCardLayout.swift` hitMap stores `editCitationIcon`; `EvidenceBridgeCard.swift:66-70` grows it to 28 |
| MNT-4 | MNT | minor | `iconSpacing` declared but code writes literal 18 | Fix now → F-4 | verified: `EvidenceBridgeCardLayout.swift:58` `- 18` |
| MNT-5 | MNT | minor | `.promoted` footer text rects worked out in the painter from the subject kind's padding | Fix now → F-5 | file this PR adds/changes |
| PRF-1 | PRF | minor | `cards` reads `displayText` once per card per drag frame instead of once per pass | Fix now → F-6 | small, agreed, reversible; read hoisted out of the loop before this PR |
| MNT-6 | MNT | minor | `GraphCanvasEdgeGeometryTests` still builds cards/observations inline beside the shared builders | Fix now → F-7 | STEP-6 says touched suites move onto the shared builders |
| CON-2 | CON | nit→minor | `paintSubjectShell` uses `EvidenceSubjectCard.width`, not `layout.size.width` | Fix now → F-8 | plain correctness for D-12's width parameter; one line |
| CON-4 | CON | nit→minor | Feature §8 says the live card *shares* the layout (S19-03's work) | Fix now → F-8 | stale doc line in a file this PR changes |
| CON-UX (outside lens) | CON→UX | minor | Uncited bridge title measured at 194pt, painted at 142pt | Later PR → S19-08 | pre-existing, kept by the plan's pixel-equality bar; written into the S19-08 scope entry in `deployment-plan.md` with the Subject card paint-order quirk from Round 0 |

Implementer's `citedBridgeCitationEditSitsBelowSubjectEdit` change to `midY`: accepted; no reviewer disputed it, and the overlap predates this PR for measured layouts.

Nits (logged): `CON-3 · EvidenceGraphModelTests.openingSubjectIsSelected · expected centre computed by the same calls as the implementation` · `MNT-7 · EvidenceCardView.swift:90-97 · let EvidenceCardShape cases carry their placed card` · `MNT-8 · EvidenceBridgeCard.swift:50 / EvidenceSubjectCard.swift:42 · contentFrame and edgeFrame have identical bodies` · `MNT-9 · EvidenceCardLayout.swift · rename to EvidenceCardHitMap` · `MNT-10 · EvidenceBridgeCardLayout.swift:117,120 · bridge layout reads EvidenceSubjectCard action ids`

### Fix plan 1

Binding for every item: pixels and hit targets stay identical. Re-run the STEP-7 capture (39 fixtures) after the last item: PNGs `cmp`-identical, `actionTargets` lines `diff`-identical. Delete the capture file; do not commit it.

**F-1 — One stored height per part** (from CON-1, MNT-1)
Files: `macos/App/Features/EvidenceGraph/EvidenceCardPartLayouts.swift`, `EvidenceSubjectCardLayoutTests.swift`, `EvidenceBridgeCardLayoutTests.swift`. Skill: `add-swift-test`.
Failing test first: `EvidenceSubjectCardLayoutTests/restackedRowPaintsAndHitsItsNewHeight` and the bridge twin — grow `rows[0]` by 20, restack, expect the row's hit region height == `grown.rows[0].part.height` and its `maxY == grown.rows[1].origin.y - 1` (code in CON-1). Same for the Add row.
Do: on `EvidenceCardRowLayout` and `EvidenceCardAddRowLayout`, keep one stored geometry fact, as `EvidenceCardFooterLayout` does (`var height: CGFloat { rect.height }`). Make stored geometry `private(set)`. Give each part a `grown(by:)` (or build-from-content init) that moves `rect`, the value slot and the pencil together. T-5 restack tests grow parts through it and also assert the grown part's hit region.
Check: the new tests pass; scripts/check-pr.sh PASS.

**F-2 — One way to build a card's row** (from MNT-2)
Files: `EvidenceCardPartLayouts.swift`, `EvidenceSubjectCardLayout.swift`, `EvidenceBridgeCardLayout.swift`, `macos/ProvenenciaTests/EvidenceCardPartLayoutTests.swift`.
Do: one builder that works out `leading = EvidenceCitedPropertyMarks.leadingInset(shell:)`, `trailing`, `valueWidth = width - leading - paddingX - 20` (e.g. `EvidenceCardRowLayout.init(observation:width:paddingX:orders:)`). Both kind layouts and the test helper `row(_:)` call it. Also share the identical stack loop / hitMap row loop between the two kinds if they stay line-for-line the same.
Check: `rg -n "valueWidth = width - leading" macos` prints only the one builder; scripts/check-pr.sh PASS.

**F-3 — Every hit-map region is the hit** (from MNT-3)
Files: `EvidenceBridgeCardLayout.swift`, `EvidenceBridgeCard.swift`, `EvidenceSubjectCard.swift`, `EvidenceCardLayout.swift`, `EvidenceCardPartLayouts.swift`, `EvidenceBridgeCardLayoutTests.swift`.
Do: hold `editCitationHit` on `EvidenceBridgeCardLayout` (28×28 centred on the icon, the rule `centeredHit(minSize: hitSize)` applies today); keep `editCitationIcon` for paint. Put the hit in the hit map. Readers translate regions with one helper instead of `centeredHit(..., minSize: 0)`. If a header hit (top-aligned) and the citation hit (centred) need different anchors, make one helper with the anchor as a parameter. Before changing it, check every reader of the `editCitation` region (pointer hover/press, action targets, edges): any reader that today gets the 12pt icon must still get the same rect — the capture must stay identical. If keeping it identical needs a behavior change, stop on F-3 and report.
Check: `rg -n "minSize: 0" macos/App` prints nothing; capture identical; scripts/check-pr.sh PASS.

**F-4 — Use `iconSpacing`** (from MNT-4)
Files: `EvidenceCardPartLayouts.swift`, `EvidenceBridgeCardLayout.swift`.
Do: replace the literal `18` with `iconSize + iconSpacing` (qualified in the bridge).
Check: `rg -n "\b18\b" EvidenceCardPartLayouts.swift EvidenceBridgeCardLayout.swift` prints no icon offsets.

**F-5 — Promoted footer owns its text rects** (from MNT-5)
Files: `EvidenceCardPartLayouts.swift`, `EvidenceCardView.swift`.
Do: add `ref`, `name`, `chevron` rects to `.promoted`, built in `EvidenceCardFooterLayout.init` from its `paddingX`, with the exact arithmetic the painter uses today; the painter reads them.
Check: `rg -n "EvidenceSubjectCardLayout.paddingX" EvidenceCardView.swift` prints nothing in `paintFooter`.

**F-6 — One `displayText` read per `cards` pass** (from PRF-1)
Files: `EvidenceGraphModel.swift`, `EvidenceGraphDocument.swift`.
Do: `canvasCard` takes the text (parameter or overload); `cards` reads `model.displayText` once and passes it. `takeOpeningSubject` keeps its single read.
Check: scripts/check-pr.sh PASS.

**F-7 — Edge geometry tests on the shared builders** (from MNT-6)
Files: `macos/ProvenenciaTests/GraphCanvasEdgeGeometryTests.swift`, the shared fixtures file.
Do: where a test's input matches `placedSubject`, `placedBridge` or `observation`, use them; add a parameter to a builder where inputs differ only in one field. Leave a bespoke build only where the builder cannot express it.
Check: tests pass unchanged in what they assert.

**F-8 — Two one-liners** (from CON-2, CON-4)
Files: `EvidenceCardView.swift` (`paintSubjectShell` uses `layout.size.width`, as `paintBridge` does); `docs/deployment-plan/spike-19/evidence-entry-on-cards.md` §8 ("shares" → "can now share" the painted card's layout).
Check: scripts/check-pr.sh PASS.

## Round 1 — fix
Head `cd532ba4d`. Gate PASS (orchestrator run). F-1 to F-8 done; capture re-run: 78 PNGs `cmp`-identical, 39 `actionTargets` lines identical. Deviations: F-1 tests written with the `grown(by:)` API (could not compile red first); F-2 also added shared `EvidenceCardRowLayout.stacked(_:from:)` and `regions(of:)`; F-3 `centeredHit` deleted for `EvidenceCardLayout.hit(_:origin:)`, hit rects identical; F-4 also covers the Add row label offset; F-7 partly done — bridge tests with subject-valued observations stay inline (`placedBridge` derives endpoints from `valueSubjectID`).
PRF-1: **Resolved** (orchestrator read `63d21cc55`: `cards` reads `model.displayText` once and passes `text:`).

## Round 2 — review
Reviewers: CON (CON-1 blocker), MNT (MNT-1 blocker, MNT-2/3 major). Scope `fe59e5a18...cd532ba4d`.

| ID | Lens | Round-1 finding | Result |
| --- | --- | --- | --- |
| CON-1, MNT-1 | CON+MNT | one stored height per part | Resolved (both reviewers) |
| MNT-2 | MNT | one row builder | Resolved |
| MNT-3 | MNT | hit-map regions are hits | Resolved; no reader got the 12pt icon rect |
| MNT-4, MNT-5, MNT-6 | MNT | minors | Resolved (MNT-6 partly: subject-valued bridge tests stay inline) |
| CON-2, CON-4 | CON | one-liners | Resolved |

No new findings. No Fix plan 2.

Nits (logged): `MNT-11 · EvidenceBridgeCardLayout.swift:64-69 · centred citation hit worked out inline beside the header's top-aligned hit(on:)` · `MNT-12 · EvidenceCardPartLayouts.swift:287 · Add row label width still uses literal 24`

## Result
Gate PASS at `cd532ba4d` (origin/main unmoved, `1f15d4fa2`) · open: none · follow-ups: none · Later PR: none (the two kept paint quirks were fixed in User round 1) · to user: —

## User round 1 — quick fix
Batch: USR-1, USR-2 (user, 2026-12-07). The user asked for both to be fixed now, not in S19-08.

| ID | Note | Decision |
| --- | --- | --- |
| USR-1 | Fix the Subject card's description painting under its fill | Fixed in `c10c1264d` (paint after header, over the fill) |
| USR-2 | Fix the uncited bridge's title measured at 194pt, painted at 142pt | Fixed in `17beb8a88`; `EvidenceCardPartLayoutTests.headerHoldsTheTitleItPaints` red first, then green. `Style.blockInset`/`blockGap` removed; the header measures the painted slot with one `typeLineGap` |

S19-08 scope sentence about the two quirks removed. Gate PASS at `c10c1264d`.

## User round 2 — quick fix
Batch: USR-3, USR-4 (user, 2026-12-07). Path chosen by the user: quick fix.

| ID | Note | Decision |
| --- | --- | --- |
| USR-3 | Purely visual checks are manual checks with sign-off, not committed tests; throwaway ones while building are fine | Rule added to `add-swift-test`, `plan-pr` and the conformance lens in `9741900f8` |
| USR-4 | Manual check passed ("it looks great"); drop the look tests | Removed in `08529de35`: `KindColorsTests`, `PVPainterTests.colorResolvesPerAppearance`, five `EvidenceCardLayoutTests` (likeness thumbnail height, negated tag ink, both hairline gaps, ghost opacity), and exact-size asserts in `EvidenceCardPartLayoutTests` |

Gate PASS at `08529de35`.

## Cost
Plan: 4,652 words (check-plan-docs info line).

| Round | Agent | Model | Tokens |
| --- | --- | --- | --- |
| 0 | implementer | sonnet | 307k |
| 1 | CON | opus | 135k |
| 1 | MNT | opus | 124k |
| 1 | UX | opus | 42k |
| 1 | SEC+PRF | opus | 87k |
| 1-fix | implementer | sonnet | 166k |
| 2 | CON | opus | 55k |
| 2 | MNT | opus | 57k |
| U1 | orchestrator (quick fix) | — | — |
| U2 | orchestrator (quick fix) | — | — |
| | **Total** | | **973k** |
