# Ship log — S17-14 Working label editor

**Plan:** [`S17-14-working-label-editor.md`](S17-14-working-label-editor.md) · **Branch:** `s17-14-working-label-editor` · **PR:** #1122
**State:** ready

## Round 0 — implement
Head `bd6d7d09f`. Gate PASS (orchestrator run against `19c810b69`). Report deviations: `researchLabelDialog(_:pageIdentifier:)` takes the page identifier (D-9); `ThrowingStore` test double gained a `setResearchLabel` stub; slot type sizes chosen by the implementer (boards not opened), positions unchecked against frames; version 0.65.5 → 0.66.0. Implementer kept re-sending its report with background work of its own still running; stopped by the orchestrator after the report.

## Round 1 — review
Reviewers: CON, MNT, UX, SEC+PRF. SEC+PRF: no findings.

| ID | Lens | Severity | Title | Decision | Evidence / reason |
| --- | --- | --- | --- | --- | --- |
| MNT-1 | MNT | major | `researchLabelSubtitle(section:)` `default:` gives any future section (Organizations, S17-08/09) the Persons sentence with no build error | Fix now → F-1 | verified: `L10n.swift:10640` `default:` returns the persons key; dialog also falls back `?? .persons`. `ConclusionPageSection.offered(by:)` is the exhaustive precedent |
| CON-5 | CON | nit | No unit test for the per-kind subtitle switch | Fix now → F-1 | rides F-1's failing test |
| UX-1 | UX | minor | Save/clear removes the focused Add/pencil control; focus drops and VoiceOver hears nothing | Fix now → F-2 (label slot); Source date slot half → Follow-up | verified: `labelSlot` swaps `PVButton` ↔ `PVIconButton` on `researchLabel.isEmpty`; no focus claim after save. Lens rule "a replaced control must not drop focus" settles it; `FocusClaim.claim` exists. `SourcePageIdentityHeader.swift:202-226` has the same gap but is outside this PR's views |
| CON-1 | CON | minor | T-1 "association handle" case uses Place (a primary kind) | Fix now → F-3 | verified: `canonicalentities_test.go:356` `lookupType(t, c, "place")` |
| CON-3 | CON | minor | No test reads the stored audit action `set_research_label` | Fix now → F-3 | verified: `assertLatestAuditAction` helper exists in `api/ffi/handlers/harness_test.go:449`, unused here |
| CON-2 | CON | minor | Form-model test compares `saveError` to raw English | Fix now → F-3 | verified: `ResearchLabelFormModelTests.swift:46` |
| MNT-2 | MNT | nit | `ConclusionDetailHeader` doc comment omits the research label slot | Fix now → F-4 | stale comment in a file this PR changes |
| CON-4 | CON | nit | Landed note says "as planned" but T-2 uses bare `Create` handles, not promoted ones | Fix now → F-4 | plan Landed note this PR writes |

Nits (logged): `MNT-3 · canonicalentities_test.go:211 · fold the RunChanges wrapper into the set helper` · `MNT-4 · ResearchLabelFormModel.swift:48 · write→apply→readyValue repeats ConclusionLeadModel.write; extract on a third copy` · `UX-2 · ResearchLabelFormModel.swift:57 · catch discards the error code` · `UX-3 · ResearchLabelDialog.swift:20-23 · title/subtitle fall back while the sheet animates out (same as Source graph dialog)`

Follow-ups: UX-1b — Rejected in round 2 (premise wrong).

### Fix plan 1

**F-1 — Make the research label subtitle switch exhaustive** (from MNT-1, CON-5)
Files: `macos/App/Platform/L10n.swift`, `macos/ProvenenciaTests/ResearchLabelFormModelTests.swift` (or a new L10n test beside it). Skill: `add-swift-test`.
Failing test first: a test that `L10n.Conclusions.researchLabelSubtitle(section:)` returns the `…subtitle.events` key for `.events`, `…subtitle.places` for `.places`, and the persons key for `.persons` (compare `.key`).
Do: replace `default:` with an explicit list of the remaining `WorkspaceSection` cases (`.persons, .sources, .sourceTypes, .metadata, .properties`) returning the persons key, as `ConclusionPageSection.offered(by:)` lists every case. No `default:` left in that switch.
Check: test passes; `grep -n -A20 "func researchLabelSubtitle" macos/App/Platform/L10n.swift | grep default` prints nothing; scripts/check-pr.sh PASS.

**F-2 — Keep focus on the label slot after a save or clear** (from UX-1)
Files: `macos/App/Features/Conclusions/ConclusionDetailPage.swift` (`ConclusionDetailHeader.labelSlot`, and where the page clears the dialog model on save).
Do: add a `@FocusState` for the slot's control in `ConclusionDetailHeader`, focusable on both the Add `PVButton` and the pencil `PVIconButton`. When a save succeeds (the dialog model goes nil after a confirm, not a cancel), claim focus on whichever control the slot now shows with `FocusClaim.claim(binding, value)` (`macos/App/Platform/FocusClaim.swift`), the two-turn write that survives a dismissing sheet. Cancel leaves focus as the kit gives it. No new strings, no announcement.
Check: scripts/check-pr.sh PASS. Manual-check line added to the PR body: after Return in the dialog, focus is on the pencil (after add) or Add (after clear).

**F-3 — Tighten the tests** (from CON-1, CON-3, CON-2)
Files: `core/database/canonicalentities/canonicalentities_test.go`, `api/ffi/handlers/conclusion_detail_test.go`, `macos/ProvenenciaTests/ResearchLabelFormModelTests.swift`.
Do: (a) `TestSetLabel/an association handle takes a label` creates its handle from `vocabkey.BridgeParticipation` instead of `place`. (b) In `TestSetResearchLabel`, after the first set, call `assertLatestAuditAction(t, projectDir, "set_research_label")` (`api/ffi/handlers/harness_test.go:449`). (c) `aFailedSaveKeepsTheTextAndSaysSo` expects `L10n.string(L10n.Conclusions.researchLabelSaveError)`.
Check: the three tests pass; scripts/check-pr.sh PASS.

**F-4 — Docs** (from MNT-2, CON-4)
Files: `macos/App/Features/Conclusions/ConclusionDetailPage.swift` (doc comment), the plan's Landed note.
Do: add the research label slot to the `ConclusionDetailHeader` doc comment. In the plan's Landed note, say T-2 uses `canonicalentities.Create` handles rather than promoted ones, and record F-2's focus claim.
Check: scripts/check-pr.sh PASS.

## Round 1 — fix
Head `95b65232e` (implementer left the checkout on a detached HEAD at the branch tip; orchestrator re-attached the branch, history intact). F-1, F-2, F-4 done. F-3(b) and F-3(c) done. Deviation: `researchLabelDialog` gained `onSaved:` (runs only after a confirm whose save returned true); focus reaches the header through a `labelSaves` counter and `onChange` → `FocusClaim.claim`.

Orchestrator read of the fix commits for the minors:
- CON-5, CON-2, CON-3, MNT-2, CON-4: **Resolved**.
- UX-1: **Resolved** in code; focus target is chosen from `researchLabel` in the header's `onChange(of: labelSaves)`. `save()` awaits the refreshed detail before `onSaved`, so the label should already be current; the manual check confirms where focus lands.
- CON-1: **Not resolved.** `TestSetLabel` renamed the variable to `participation` but still calls `lookupType(t, c, "place")` (`canonicalentities_test.go:183`). → F-5 in Fix plan 2.

## Round 2 — review
Reviewers: MNT (only lens with a Fix-now major). Scope `bd6d7d09f...95b65232e`. MNT-1 **Resolved**; no new blockers.

| ID | Lens | Severity | Title | Decision | Evidence / reason |
| --- | --- | --- | --- | --- | --- |
| UX-1b | UX | follow-up | Source date slot drops focus after save/clear | Rejected | premise wrong: `SourcePageIdentityHeader.swift:165-169` already claims `.dateEdit`/`.dateAdd` on `onChange(of: model.identity.dateForm != nil)` (raised by MNT round 2, verified by orchestrator) |
| MNT-R2-1 | MNT | minor (outside-lens note, not raised) | F-2 returns focus through an `onSaved` closure and a `labelSaves` counter, unlike the Source page's `onChange` on the dialog closing | Fix now → F-6 | small, agreed (existing precedent), reversible; also gives focus back after a cancel, which the Source page does. Call made in review |
| CON-1 | CON | minor | (carried) association test still on a Place handle | Fix now → F-5 | `canonicalentities_test.go:183` |

### Fix plan 2

**F-5 — Use a real association kind in TestSetLabel** (from CON-1)
Files: `core/database/canonicalentities/canonicalentities_test.go`.
Do: line 183, `lookupType(t, c, "place")` → `lookupType(t, c, vocabkey.BridgeParticipation)` (import `core/vocabkey`). The variable already reads `participation`.
Check: `grep -n 'lookupType(t, c, "place")' core/database/canonicalentities/canonicalentities_test.go` prints nothing inside `TestSetLabel`; `TestSetLabel` passes; scripts/check-pr.sh PASS.

**F-6 — Return label-slot focus the way the Source page does** (from MNT-R2-1)
Files: `macos/App/Features/Conclusions/ConclusionDetailPage.swift`, `macos/App/Features/Conclusions/ResearchLabelDialog.swift`, the plan's Landed note.
Do: follow `SourcePageIdentityHeader.metaRow` (`macos/App/Features/Sources/SourcePageIdentityHeader.swift:160-169`). Replace the `labelSaves` counter with a `labelDialogOpen: Bool` (`labelForm != nil`) passed down the same path, and in `ConclusionDetailHeader` use `.onChange(of: labelDialogOpen) { was, now in if was, !now { FocusClaim.claim($labelFocus, researchLabel.isEmpty ? .add : .edit) } }`. Remove the `onSaved:` parameter from `researchLabelDialog` and restore `onConfirm: { await $0.save() }`. Update the Landed note line that records F-2.
Check: `grep -rn "labelSaves\|onSaved" macos/App` prints nothing; scripts/check-pr.sh PASS.

## Round 2 — fix
Head `0ee48e309`. F-5 (`a5347f848`) and F-6 (`0ee48e309`) done; branch attached. Orchestrator check: `TestSetLabel` line 183 uses `vocabkey.BridgeParticipation`; no `labelSaves`/`onSaved` left under `macos/App/Features/Conclusions` (other `onSaved` hits are unrelated Sources/CitationComposer code). `a5347f848` lacks the Co-Authored-By trailer (already pushed; not rewritten). Branch already contains `origin/main` @ `19c810b69`. Gate PASS (orchestrator run).

## Result
Gate PASS · open: none · follow-ups: none · to user: — · calls made in review: MNT-R2-1 (focus returns on dialog close, cancel included).

## User round 1 — quick fix
Batch: USR-1 (user, 2026-12-03). Path chosen by the user: quick fix ("just make some quick changes").

| ID | Note | Decision |
| --- | --- | --- |
| USR-1 | Boards updated: the slot's button style and label. Person board (Shell frame) now draws Add as `PVButton` secondary sm with a plus icon; the label italic body-sm `textSecondary`; caption micro caps, shown only over a saved label, with a 20pt empty row over Add | Fixed in `2b67bfa37` |

Gate PASS at `2b67bfa37`.

## User round 2 — quick fix
Batch: USR-2 (user, 2026-12-03). Path chosen by the user: quick fix.

| ID | Note | Decision |
| --- | --- | --- |
| USR-2 | The first time a field takes focus after launch, an empty system dropdown flashes and goes away; seen in other inputs too, so it is the shared `PVInput`, not this dialog | Fixed in `704116524` (one try at the cause, not reproducible by the orchestrator): `PVInput`'s `TextField` gets `.textContentType(nil)` and `.autocorrectionDisabled()`. User confirms after a fresh launch |

Gate PASS at `704116524`.

## Cost
Plan: 4,527 words (check-plan-docs info line).

| Round | Agent | Model | Tokens |
| --- | --- | --- | --- |
| 0 | implementer | sonnet | 241k |
| 1 | CON | opus | 83k |
| 1 | MNT | opus | 87k |
| 1 | UX | opus | 80k |
| 1 | SEC+PRF | opus | 60k |
| 1 | implementer (fix) | sonnet | 101k |
| 2 | MNT | opus | 44k |
| 2 | implementer (fix) | sonnet | 77k |
| U1 | orchestrator (quick fix) | — | — |
| U2 | orchestrator (quick fix) | — | — |
| | **Total** | | **773k** |
