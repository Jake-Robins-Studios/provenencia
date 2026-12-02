# Ship log — S17-02 App kind colors from the engine

**Plan:** [`S17-02-app-kind-colors.md`](S17-02-app-kind-colors.md) · **Branch:** `s17-02-app-kind-colors` · **PR:** #1085
**State:** stopped — re-plan (user, 2026-12-01): Swift keys kind colors by type key; the engine sends no color information

## Round 0 — implement
Head `f0ee048b3`. Gate PASS (orchestrator run). Report: STEP-2 to STEP-5 in one commit (the Swift target does not build between them); no Landed note written; manual check left to the user.

## Round 1 — review
Reviewers: CON, MNT, UX, SEC+PRF. (route-reviewers: all four RUN.)

| ID | Lens | Severity | Title | Decision | Evidence / reason |
| --- | --- | --- | --- | --- | --- |
| MNT-1, CON-2 | MNT, CON | major | Docs and comments still describe the deleted per-role "presentation tokens" | Fix now → F-1 | verified: `rg -i "presentation tokens?"` hits `subjectvocab.go:7`, `MARKS.md:55`, `EvidenceGraphModel.swift:102`; `add-seeded-vocabulary/SKILL.md:64` (hidden dir) |
| CON-1 | CON | minor | T-7 passes without D-9's `readyValue(propertiesKey)` await | Fix now → F-2 | verified: the test helper starts the Properties query and FakeStore's `getPropertiesWorkspace` never suspends, so the value is in before rows are built either way |
| UX-1 | UX | minor | Failed fields read: graph goes neutral with no notice; a retry behind a failure tears the graph down to a spinner | Split: gate → Fix now → F-3; notice → Follow-up | verified: `QueryHandle.read` returns `.loading` after `beginLoading(keepingValue: false)`, while `reading` keeps the error (`QueryHandle.swift:108-124`), so D-11's "a failed read never spins" is broken on retry. The notice needs new copy and the plan has none: Follow-up |
| MNT-2 | MNT | minor | Graph spells kind → colors two ways at five sites | Fix now (partial) → F-4 | Same-pass cleanup of code this PR adds: one `EvidenceGraphModel.colors(for:)` for the palette and create-form sites (D-8 "one lookup"). The edge layer and rubber band keep `presentations` per D-7 (a Decision) |
| MNT-3 | MNT | minor | Second color-key test helper and a third comparison style | Fix now → F-5 | Same-pass cleanup: `KindColorsTests.key` copies `PropertiesModelTests` `key` (line 612) |
| CON-3 | CON | minor | No Landed note in the plan | Fix now → F-6 | DoD line; `rg "^\*\*Landed"` finds nothing |

SEC+PRF: no findings.

Nits (logged): `MNT-4 · SubjectTypeChrome.swift:5 · rename PropertiesTypeChrome to match its file` · `MNT-5 · PropertiesSnapshot.swift:46 · presentation(for:) only forwards` · `MNT-6 · KindColorsTests.swift:33 · presentation(_:role:colorSet:) only forwards to the fixture` · `UX-2 · PromoteView.swift:338 · wrap the PromoteKindTile call`

### Fix plan 1

**F-1 — Retire "presentation tokens" wording** (from MNT-1, CON-2)
Files: `core/database/subjectvocab/subjectvocab.go:7`, `macos/App/DesignSystem/Recipes/Marks/MARKS.md:55`, `macos/App/Features/EvidenceGraph/EvidenceGraphModel.swift:102`, `.agents/skills/add-seeded-vocabulary/SKILL.md:64`.
Do: say what is there now: the registry names a color set; `PVKindColorSet` supplies its colors. MARKS.md: "(the color set the engine names → `PVKindColorSet`)". Model comment: "Subject type presentations (icon, color set) keyed by type key (S7-09)". Go doc and SKILL.md: "presentation (icon, color set)".
Check: `rg -n -i --hidden "presentation tokens?" . --glob '!docs/deployment-plan/**' --glob '!.git/**'` prints nothing.

**F-2 — T-7 proves Promote waits for the vocabulary** (from CON-1)
Files: `macos/ProvenenciaTests/PromoteModelTests.swift`. Skill: `add-swift-test`.
Failing test first: hold `getPropertiesWorkspace` open with FakeStore's existing hold gate (`wait()`/`release()` at the top of `FakeStore.swift`); start `load()`; assert rows are not built while it is held; release; assert rows exist and `presentation(for: "event")?.colorSet == "event"`. Confirm it fails with the `readyValue(propertiesKey)` line removed, then restore it.
Check: the test passes; scripts/check-pr.sh PASS.

**F-3 — A retry after a failed fields read keeps the graph mounted** (from UX-1, gate part)
Files: `macos/App/Features/EvidenceGraph/EvidenceGraphView.swift:54-58`.
Do: gate on the handle's `reading` (which keeps the stored error while a retry runs) instead of `read`, so the progress view shows only while there is neither a value nor an error. Update the comment. No new copy, no notice (the notice is a Follow-up).
Check: a model or view-state test if one reaches it; otherwise say so in the report. scripts/check-pr.sh PASS.

**F-4 — One kind-to-colors lookup on the graph model** (from MNT-2, partial)
Files: `EvidenceGraphModel.swift`, `EvidenceGraphPalette.swift:43`, `EvidenceGraphView.swift:389`, `:405`.
Do: add `func colors(for kind: EvidencePrimaryKind) -> PVKindColors` on `EvidenceGraphModel`, built on `presentation(for:)` and `PropertiesTypeChrome.colors(presentation:)`; use it at those three sites. Leave the edge layer and rubber band as D-7 has them.
Check: `rg -n "PropertiesTypeChrome.colors\(presentation:" macos/App/Features/EvidenceGraph` prints only the new function and the two edge-layer sites; scripts/check-pr.sh PASS.

**F-5 — One color-key test helper** (from MNT-3)
Files: `macos/ProvenenciaTests/CatalogFixtures.swift` (or the shared fixture file that fits), `KindColorsTests.swift`, `PropertiesModelTests.swift`.
Do: move a single `colorKey(_ color: Color, in appearance: NSAppearance) throws -> String` (sRGB, with alpha, `%.3f`) into the shared fixtures; delete both private `key` helpers; have `typeInkReadsTheColorSet` compare through it in aqua and darkAqua.
Check: `rg -n "usingColorSpace\(.sRGB\)" macos/ProvenenciaTests` prints only the shared helper; scripts/check-pr.sh PASS.

**F-6 — Landed note** (from CON-3)
Files: the plan.
Do: add `**Landed:**` after the Review line listing the differences: STEP-2 to STEP-5 in one commit; F-4's model lookup; F-3's gate reading `reading`.
Check: plan-docs PASS.

## Round 1 — fix
Head `949a833a3`. Gate PASS (orchestrator run). F-1, F-3, F-4, F-5, F-6 done. F-2 not reproduced: the new test `theRowsWaitForTheVocabulary` passes with `warmPageKeys`' `readyValue(propertiesKey)` removed, because `WorkspaceSession.evidenceGraphSnapshot` (`WorkspaceSession+EvidenceGraphs.swift:210`) already awaits Properties first. CON-1 → Rejected; the test stays as a guard on the behavior. F-3 has no test (no model test reaches the view gate). Deviations: `FakeStore.getPropertiesWorkspaceHold` added for F-2's test; F-5 also moved `valueTypeInksAreDistinct` onto `colorKey`.

Round-2 routing: MNT only (MNT-1 was the one Fix-now major). Minors checked by the orchestrator: CON-3 **Resolved** (Landed note, plan line 17); UX-1 gate part **Resolved** (`EvidenceGraphView.swift:58` gates on `hasValue || reading.noticeError != nil`); CON-1 Rejected above.

## Round 2 — review
Reviewers: MNT (scope `f0ee048b3...949a833a3`). MNT-1 **Resolved**; no new findings. No Fix plan 2.

## Result
Gate PASS at `949a833a3` · CI green · open: none · follow-ups: UX-1 (notice part), home pending the user · to user: —

## After hand-off — reshape
The user asked why the engine sends color information at all (2026-12-01). Review of the code showed the bridges' seeded color sets are never drawn (graph edges fade from the primary's ink to neutral; Properties draws bridges muted), and every subject type is compiled, so the card's type key is enough. Decision: Swift owns a table of color sets keyed by type key; no color field on the wire; D-1 and the map's "kinds are data" sub-bullet (color set name from the engine) change. PR back to draft; plan back to `plan-pr` on this branch. The UX-1 follow-up is moot under the new design (no vocabulary wait for colors).

## Follow-ups
- UX-1 (notice part): a failed fields read on graph open draws every kind neutral with no notice or Try again; needs a notice or toast with new copy.

## Cost
Plan: 4,006 words (check-plan-docs info line).

| Round | Agent | Model | Tokens |
| --- | --- | --- | --- |
| 0 | implementer | sonnet | 179k |
| 1 | CON | opus | 95k |
| 1 | MNT | opus | 92k |
| 1 | UX | opus | 88k |
| 1 | SEC+PRF | opus | 74k |
| 1 | implementer (fix) | sonnet | 105k |
| 2 | MNT | opus | 50k |
| | **Total** | | **683k** |
