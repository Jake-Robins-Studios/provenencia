# Ship log — S19-01 The graph model and view split by concern

**Plan:** [`S19-01-graph-model-split.md`](S19-01-graph-model-split.md) · **Branch:** `s19-01-graph-model-split` · **PR:** #1193
**State:** ready

## Round 0 — implement
Head `300460218`. Gate PASS (orchestrator run). Report: deviations listed in the plan's Landed note — `EvidenceGraphSheet.Field` added (D-7); `EvidenceGraphCardForm.init(draft:)`; `EvidenceGraphArtifactModel.projectDir`; `cancelEdit`/`cancelCreate` clear only their own sheet case; picker shown only with file rows; D-13 internals narrowed (`sourceRow` stays private); version 0.75.1; test helper `hasCreateSheet`; extra doc fix in `docs/ideas/evidence-graph-followups.md`. AC-1.8 (crosshair push/pop) has no automated test: manual check step 1.

## Round 1 — review
Reviewers: CON, MNT, UX, SEC+PRF (route-reviewers: all four RUN). UX and SEC+PRF: no findings.

| ID | Lens | Severity | Title | Decision | Evidence / reason |
| --- | --- | --- | --- | --- | --- |
| CON-1 | CON | major | AC-1.2 "hover cell is cleared" has no test | Fix now → F-1 | verified: `rg hoverGrid\|connectHoverPoint macos/ProvenenciaTests` empty; `clearHover()` in `toggleArm`/`toggleConnect` unguarded |
| CON-2 | CON | minor | AC-1.9 two-card remove not tested | Fix now → F-2 | verified: T-2/T-8 remove only from one-id selections |
| CON-3 | CON | minor | Sheet fields blank (and a bridge's label field reappears, badge vanishes) during dismiss | Fix now → F-3 | verified by reading: `EvidenceGraphCreateForm` reads `model.sheet?…` with `?? ""` / `isBridge != true`; base read the persistent `draft`. Visual confirm in manual check |
| MNT-1 | MNT | minor | Sheet rules (confirm-disabled, fallbacks, label visibility, edit kind) repeated outside `EvidenceGraphSheet` | Fix now → F-3 | verified: `EvidenceGraphView.swift:159-168`, `EvidenceGraphCreateForm.swift:11,33`, `+Sheets.swift:83`; D-7 says computed on the sheet |
| MNT-2 | MNT | minor | Third by-id card lookup in `EvidenceGraphLocations` | Fix now → F-4 | same-pass cleanup: PR adds a copy and touches the others |
| MNT-3 | MNT | minor | `formSheetIsDirty` forwarder with one caller | Fix now → F-5 | D-14 no forwarders; no test reads it |

Nits (riding F-6, small and in files this PR adds): `MNT-4 · EvidenceGraphView.swift:19-21 · private graphKey repeats model.graphKey` · `MNT-5 · EvidenceGraphArtifactModel.swift:101 · use projectDir` · `MNT-6 · EvidenceGraphArtifactPicker.swift:32,49 · resolvedRow on the Artifact model` · `MNT-7 · +CardActions.swift:55-57 · double blank line` · `MNT-8 · blank line before MARKs in View:93, CreateForm:61, CanvasNotices:99`

### Fix plan 1
**F-1 — Test that switching tools clears the hover state** (from CON-1)
Files: `macos/ProvenenciaTests/EvidenceGraphModelTests.swift`. Skill: `add-swift-test`.
Failing test first: none reachable (the rule holds today); add `switchingPlaceKindClearsTheHoverCell` as in CON-1 (`toggleArm(.person)`, `updateHover`, `toggleArm(.event)` → `hoverGridX/Y == nil`, `ghostPlacedSubject() == nil`), and a Connect case: after an origin pick and a `connectHoverPoint`, `toggleConnect()` leaves `connectHoverPoint == nil`. Prove each guards: temporarily drop `clearHover()` and see it fail, then restore.
Check: tests pass; scripts/check-pr.sh PASS.

**F-2 — Test AC-1.9's two-card remove** (from CON-2)
Files: `macos/ProvenenciaTests/GraphCanvasSelectionTests.swift`.
Do: in `selectionRules`, `replace(["p1","b1"], within: ["p1","b1"])`, `remove("p1")` → `ids == ["b1"]`; and with `p1` activated first → `activated == nil`, `ids == ["b1"]`.
Check: test passes; scripts/check-pr.sh PASS.

**F-3 — `EvidenceGraphSheet` owns its rules; the form keeps showing the closing sheet** (from MNT-1, CON-3)
Files: `EvidenceGraphSheet.swift`, `EvidenceGraphView.swift`, `EvidenceGraphCreateForm.swift`, `EvidenceGraphModel+Sheets.swift`, tests beside the sheet's existing tests.
Failing test first: `EvidenceGraphSheet` table test for `canConfirm` (primary with blank/whitespace label → false; primary with label → true; bridge with blank label → true) and for the no-sheet fallbacks (title = Person `graphAddTitle`, confirm = `createConfirm`, prefix = `evidenceGraph.create`).
Do:
- Add `canConfirm: Bool` on `EvidenceGraphSheet`; the view's `confirmDisabled` becomes `!(model.sheet?.canConfirm ?? true)`-equivalent with today's no-sheet value (`false` disabled).
- Move the no-sheet title, confirm label and identifier prefix onto `EvidenceGraphSheet` (static fallbacks or an `Optional` extension), so the view holds no literals and `"evidenceGraph.create"` is written once.
- The form shows the label field when `fields.contains(.label)`; drop the repeated `?? [.label, .description]` (use the sheet's/fallback's field order from one place).
- `confirmEdit` branches on the `.edit` case's `CardKind`, not a snapshot lookup; the bridge's label comes from `form.baseline.label`.
- CON-3: the form displays `model.sheet ?? <last non-nil sheet>`, held in view-local `@State` updated when `model.sheet` becomes non-nil, so label/description text, the badge and the label field's presence stay as they were while the sheet animates away. Bindings still write only to `model.sheet` (no write when it is nil). Same for the dialog's title/confirm copy if it reads the same path. No model state added (D-4).
Check: tests pass; scripts/check-pr.sh PASS. Manual check gains a step: Cancel→Discard on Edit Person and Save on Add Person; the closing sheet keeps its text; same for a bridge (no label field flashes in).

**F-4 — One by-id card lookup on the snapshot** (from MNT-2)
Files: `macos/App/Workspace/Session/EvidenceGraphSnapshot.swift`, `EvidenceGraphLocations.swift`, `EvidenceGraphModel.swift`, `EvidenceGraphModel+Moves.swift`, `+Sheets.swift`, `+CardActions.swift`, `+Tools.swift`.
Do: add `primary(id:)` and `bridge(id:)` on `EvidenceGraphSnapshot`; use them in `EvidenceGraphLocations` and every model extension; delete `EvidenceGraphModel.primary(in:id:)` and the private copies in `EvidenceGraphLocations`.
Check: `rg -n 'primary\(in:|bridges\.first\(where|subjects\.first\(where' macos/App/Features/EvidenceGraph` prints nothing (any remaining hit must be a non-id predicate; list it in the report); scripts/check-pr.sh PASS.

**F-5 — Drop the forwarders** (from MNT-3)
Files: `EvidenceGraphModel+Sheets.swift`, `EvidenceGraphView.swift`.
Do: the view reads `model.sheet?.form?.isDirty ?? false`; delete `formSheetIsDirty`. Fold private `confirmPrimaryCreate()` into `confirmCreate()`.
Check: `rg formSheetIsDirty\|confirmPrimaryCreate macos` prints nothing; scripts/check-pr.sh PASS.

**F-6 — Nits** (MNT-4 to MNT-8)
Do: the view uses `model.graphKey` (drop its private copy); `EvidenceGraphArtifactModel` uses `projectDir`; add `resolvedRow` on `EvidenceGraphArtifactModel` and use it in the picker (both sites) and `openSelectedFile`; fix the blank lines named in MNT-7 and MNT-8.
Check: scripts/check-pr.sh PASS.

## Round 1 — fix
Head `aa44a9028`. Gate PASS (orchestrator run). F-1 to F-6 done. F-1: no failing test reachable; mutation check (drop `clearHover()`) failed both new tests, restored. F-3: held sheet is view `@State lastSheet` in `EvidenceGraphContent`, `shownSheet = model.sheet ?? lastSheet`; fallbacks are statics on `EvidenceGraphSheet`. F-4 also moved by-id lookups in `EvidenceGraphEdgeLayer`, `EvidenceGraphDocument` and `takeOpeningSubject` onto the snapshot.

MNT minors, read by the orchestrator (no round-2 MNT reviewer): MNT-1 **Resolved** (`canConfirm`, statics, `order.contains(.label)`, `confirmEdit` switches on `CardKind`; no literals left in the view) · MNT-2 **Resolved** (`rg 'primary\(in:|bridges\.first\(where|subjects\.first\(where' macos/App` empty) · MNT-3 **Resolved** (`formSheetIsDirty`, `confirmPrimaryCreate` gone).

## Round 2 — review
Reviewers: CON (only lens with a Fix-now major). CON-1 **Resolved** (tests fail without `clearHover()`). CON-2 **Resolved** (`GraphCanvasSelectionTests.swift:30-38`), CON-3 **Resolved** by F-3 (view-held `lastSheet`; visual confirm in the manual check). No new blocker.

| ID | Lens | Severity | Title | Decision | Evidence / reason |
| --- | --- | --- | --- | --- | --- |
| ORC-1 | MNT | minor | `EvidenceBridgeEdgeSummary.swift:50` keeps a `snapshot.bridges.first(where: id)` copy F-4 missed | Fix now → F-7 | same-pass cleanup: same `EvidenceGraphSnapshot` lookup; `FakeStore.swift:3309` is a different type (catalog subjects), not a copy |

Nits (riding F-8): `CON-4 · S19-01-graph-model-split.md:4,88,109,118,218 · Landed note, D-4, D-13, §6 still name primary(in:id:), confirmPrimaryCreate, formSheetIsDirty`

### Fix plan 2
**F-7 — Last bridge-by-id copy onto the snapshot** (from ORC-1)
Files: `macos/App/Features/Catalog/Connect/EvidenceBridgeEdgeSummary.swift`.
Do: replace `snapshot.bridges.first(where: { $0.id == bridge.id })` with `snapshot.bridge(id: bridge.id)`.
Check: `rg -n 'bridges\.first\(where|subjects\.first\(where' macos/App` prints only `FakeStore.swift:3309`; scripts/check-pr.sh PASS.

**F-8 — Plan record** (from CON-4, and the manual-check step F-3 added)
Files: `docs/deployment-plan/spike-19/prs/S19-01-graph-model-split.md`.
Do: in the **Landed** note only, record the round-1 fixes (sheet owns `canConfirm` and its no-sheet copy; view-held `lastSheet`; `EvidenceGraphSnapshot.primary(id:)`/`bridge(id:)` replace `primary(in:id:)`; `formSheetIsDirty` and `confirmPrimaryCreate` removed). Do not edit Decisions, Scope or ACs. In §10 Manual check, add a step: Edit a Person, type in the label, Cancel → Discard, and Add Person → Save; the closing sheet keeps its text; Edit a bridge and close it; no label field appears while it closes.
Check: scripts/check-pr.sh PASS (plan-docs).

## Round 2 — fix
Head `b089e5d0e`. Gate PASS (orchestrator run). F-7, F-8 done (one commit). `origin/main` merged (3 docs-only commits, S20-01 plan); gate PASS again.

## Result
Gate PASS · open: none · follow-ups: none · to user: —

## Cost
Plan: 4,550 words (check-plan-docs info line).

| Round | Agent | Model | Tokens |
| --- | --- | --- | --- |
| 0 | implementer | sonnet | 327k |
| 1 | CON | opus | 167k |
| 1 | MNT | opus | 107k |
| 1 | UX | opus | 108k |
| 1 | SEC+PRF | opus | 62k |
| 1 | implementer (fix) | sonnet | 115k |
| 2 | CON | opus | 46k |
| 2 | implementer (fix) | sonnet | 69k |
| | **Total** | | **1,071k** |
