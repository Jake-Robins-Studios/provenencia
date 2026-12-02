# Ship log — S17-02 Kind colors keyed by type

**Plan:** [`S17-02-app-kind-colors.md`](S17-02-app-kind-colors.md) · **Branch:** `s17-02-app-kind-colors` · **PR:** #1085
**State:** ready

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

## Re-plan (2026-12-01)
Plan re-planned and reviewed (`a3305fecd`, Planned). Rounds below restart against the re-plan; base for review is `main` @ `05b8affe3`, branch head before re-plan implementation `a3305fecd`.

### Re-plan round 0 — implement
Head `bfc9a1443`. Gate PASS (orchestrator run). Report: STEP-1 and STEP-2 one commit (planned); no Landed note written; plan Status uses `Landed in [#N](url) (date)` (check-plan-docs form). `origin/main` moved to `f59d0b72f`: merge at finish.

### Re-plan round 1 — review
Reviewers: CON, MNT, UX, SEC+PRF (route-reviewers: all four RUN). Base `05b8affe3`, head `bfc9a1443`.

| ID | Lens | Severity | Title | Decision | Evidence / reason |
| --- | --- | --- | --- | --- | --- |
| CON-1 | CON | major | Plan has no Landed note (DoD) | Fix now → F-1 | verified: no `**Landed:**` line in the plan header |
| CON-2 | CON | minor | Composer file changed under the composer freeze | Rejected (user answered) | User, 2026-12-01: the freeze is on new composer features; changes supporting in-flight work are fine. D-8 stands |
| SEC-1 | SEC | minor | Duplicate type keys from a crafted catalog trap `Dictionary(uniqueKeysWithValues:)` in `typeIDByKind`/`typeLabelByKind`; `paletteKinds` repeats a tool | Fix now → F-2 | verified: `subject_types` is `UNIQUE (key, origin)` (`000021.sql:16`); `EvidenceGraphModel.swift:94-100` uses `uniqueKeysWithValues`. A crash, so a read check is owed (crafted values: guard crash only) |
| MNT-1 | MNT | minor | `placeableTypes` (primary or bridge) beside `placeableTypesInPaletteOrder` (engine flag) in one model | Fix now → F-3 | verified `EvidenceGraphModel.swift:195-199`; small rename, two readers |
| MNT-2 | MNT | minor | `colorKey` sits in catalog fixtures; `PVListTests.drawn` is a third color comparison | Fix now → F-4 | same-pass cleanup: this PR added `colorKey` as the one helper (D-9); `rg "usingColorSpace\(\.sRGB\)"` shows `PVListTests.swift:34` |
| MNT-3 | MNT | nit | `subjectvocab.go:89` comment omits the l10n key | Fix now → F-1 | stale comment in a file this PR changes |
| CON-3 | CON | nit | Map S17-02 scope says the "subject color sets" row goes, but it never reached `main` | Fix now → F-1 | map prose; one clause |

UX: no findings. PRF: no findings.

Nits (logged): `MNT-4 · docs/design-system-layers.md:113 · kind-color sentence sits in the PV-prefix naming row`

### Re-plan fix plan 1

**F-1 — Landed note and two stale lines** (from CON-1, MNT-3, CON-3)
Files: the plan, `core/database/subjectvocab/subjectvocab.go:89`, `docs/deployment-plan/spike-17/deployment-plan.md` (S17-02 scope entry, ~line 289).
Do: add `**Landed:**` under Status listing every difference from the plan, including F-2 to F-4 below (or "No differences" where none). Comment: "design-system names (l10n key and icon) for kind chrome". Map: drop the clause about the "subject color sets" row going (it never reached `main`).
Check: `python3 scripts/check-plan-docs.py` on the plan passes.

**F-2 — Duplicate type keys never trap the graph** (from SEC-1)
Files: `macos/App/Features/EvidenceGraph/EvidenceGraphModel.swift`, `macos/ProvenenciaTests/EvidenceGraphModelTests.swift`. Skill: `add-swift-test`.
Failing test first: a FakeStore project with two `person` subject types (different ids, both placeable) → after `prepare()`, reading `typeIDByKind`/`typeLabelByKind` does not crash and keeps the first; `paletteKinds == [.person, .event, .place]` (no repeat).
Do: `Dictionary(_:uniquingKeysWith: { first, _ in first })` in both dictionaries; dedupe `paletteKinds` keeping the first of each kind.
Check: the test passes; scripts/check-pr.sh PASS.

**F-3 — Name the graph's type list for what it holds** (from MNT-1)
Files: `EvidenceGraphModel.swift`.
Do: rename private `placeableTypes` to `primaryAndBridgeTypes` (its two readers follow).
Check: `rg -n "\bplaceableTypes\b" macos/App` prints nothing; scripts/check-pr.sh PASS.

**F-4 — One test color helper in its own file** (from MNT-2)
Files: `macos/ProvenenciaTests/CatalogFixtures.swift`, `macos/ProvenenciaTests/ColorFixtures.swift` *(new)*, `macos/ProvenenciaTests/PVListTests.swift`, the Xcode project if test files are listed there. Skill: `add-swift-test`.
Do: move `colorKey` into `ColorFixtures.swift` with its imports; drop imports `CatalogFixtures.swift` no longer needs; switch `PVListTests`' `drawn` comparisons to `colorKey(_:in:)` over `.aqua` and `.darkAqua`, then delete `drawn`.
Check: `rg -n "usingColorSpace\(\.sRGB\)" macos/ProvenenciaTests` prints only `ColorFixtures.swift`; `PVListTests` passes; scripts/check-pr.sh PASS.

### Re-plan round 1 — fix
Head `95b5f1a51`. Gate PASS (orchestrator run). F-1 to F-4 done; F-2's test crashed red first ("Duplicate values for key: 'person'"). Two other `usingColorSpace(.sRGB)` hits (`SourcesTableHostedTests.swift:120`, `EvidenceCardLayoutTests.swift:215`) read a header's text color and pixels: not copies of `colorKey`.
Minors checked by the orchestrator: SEC-1, MNT-1, MNT-2, MNT-3, CON-3 **Resolved**.

### Re-plan round 2 — review
Reviewers: CON (scope `bfc9a1443...95b5f1a51`). CON-1 **Resolved**; no new findings. No Fix plan 2.

### Re-plan result
Merged `origin/main` (`f59d0b72f`, docs only) at `86a0c1894`; gate PASS after the merge · CI pending · open: none · follow-ups: none · to user: CON-2 answered (composer change stays).

## Follow-ups
- ~~UX-1 (notice part)~~ moot under the re-plan (colors no longer read the Properties read): a failed fields read on graph open draws every kind neutral with no notice or Try again; needs a notice or toast with new copy.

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
| | **Subtotal (first plan)** | | **683k** |
| RP0 | implementer (re-plan) | sonnet | 161k |
| RP1 | CON | opus | 74k |
| RP1 | MNT | opus | 86k |
| RP1 | UX | opus | 54k |
| RP1 | SEC+PRF | opus | 62k |
| RP1 | implementer (fix) | sonnet | 88k |
| RP2 | CON | opus | 34k |
| | **Total** | | **1,242k** |
