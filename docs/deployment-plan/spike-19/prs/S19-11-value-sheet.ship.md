# Ship log — S19-11 Name, date and structured values in a sheet

**Plan:** [`S19-11-value-sheet.md`](S19-11-value-sheet.md) · **Branch:** `s19-11-value-sheet` · **PR:** #1252
**State:** ready

## Round 0 — implement
Head `16f69c66a`. Lint PASS. Report: deviations — sheet Cancel is a new sync `EvidenceCardEntryController.cancelValueSheet()` (same `EvidenceCardRowStep.move` as `handle(.cancel)`), Save is `handle(.submit)`; `EvidenceGraphSheet.canConfirm`/`isDirty` kept beside new `canConfirm(row:)`/`isDirty(row:)`; `newTermPropertyLabel` → `EvidenceGraphModel.sheetLabels(propertyID:subjectID:)`; name-editor Split focuses the first new part; two tests renamed (`…InTheSheet`, `…WhatTheCardEdits`); T-6 uses `store.addObservationsToCitationError`; `entryGraphModel` seeds `art-0`, selects `cit-1`; `liveOpenRow.savedValue` read only while in the sheet; AC-2.1 text reads "About 1838" (display form), T-4 asserts it. Full Swift suite not run by the implementer; STEP-6 gallery and manual check 4 left to the manual check.

## Round 1 — review
Gate (beside review): PASS (no perf). Reviewers: CON, MNT, UX, SEC+PRF (route-reviewers: all RUN).

| ID | Lens | Severity | Title | Decision | Evidence / reason |
| --- | --- | --- | --- | --- | --- |
| MNT-1 | MNT | major (reviewer: blocker) | `Fields.written` repeats the trim `trimmedValue()` does; dirty check can drift from the write | Fix now → F-1 | verified: `ObservationValueInput.swift:20-30` and `ObservationRowValues.swift:55-60` both trim; no behavior differs today, so rated major. Same-pass cleanup |
| MNT-2 | MNT | major | Sheet body and `saveSheet()` dispatch through `if case` chains; S19-15's case falls through silently | Fix now → F-2 | verified: `EvidenceGraphView.swift:183-189`, `:209-222`; `cancelSheet` already switches |
| MNT-3 | MNT | major | `EvidenceGraphSheet.isDirty` has no caller and is false on a value sheet; `canConfirm` and the `isRunning` default have the same trap | Fix now → F-3 | verified: `EvidenceGraphSheet.swift:105, 182, 201`; grep finds no reader of `var isDirty` |
| MNT-4 | MNT | major | Third `WriteFailed`, repeated `writes`/`updates` helpers and saved-row fixture beside `EvidenceCardEntryFixtures.swift` | Fix now → F-4 | same-pass cleanup; three `struct WriteFailed` hits |
| CON-1 | CON | minor | No test saves a name, or a negative value, through the sheet (AC-1.4, AC-1.8) | Fix now → F-5 | no `nameForm ==` assertion in tests |
| UX-1 | UX | minor | VoiceOver speaks a failed sheet save twice (controller `announceError()` and the danger `PVCallout`) | Fix now → F-6 | verified: `announceError()` at controller :463, :470, :488; `PVCallout` speaks on appear |
| MNT-5 | MNT | minor | The "value is in the sheet" rule re-applied in five places, not in `liveOpenRow` | Fix now → F-7 | minor in files this PR changes |
| MNT-6 | MNT | minor | `copy(labels:)` passes a fake empty Subject id for New term | Fix now → F-8 | `EvidenceGraphSheet.swift:156` |
| MNT-7 | MNT | minor | `noSheetWidth` copies `PVFormDialog`'s 480 default | Fix now → F-9 | small, agreed, reversible kit constant |
| MNT-8 | MNT | minor | Feature doc still says ⌥↑/⌥↓ fire window-wide | Fix now → F-10 | stale doc line `evidence-entry-on-cards.md:235` |
| UX-2, UX-3 | UX | minor | Translator comments on `editPropertyAccessibility` and `citedRowEditHint` still say name/date rows open the composer | Fix now → F-10 | stale comments in `L10n.swift`, which this PR changes |

SEC+PRF: no findings.

Nits (logged): `MNT-9 · EvidenceCardEntryController.swift:211-215 · sheetPropertyIDs() and valueSheet test the editor two ways` · `MNT-10 · EvidenceGraphRowValueForm.swift:654-666 · add nameDraft/dateDraft reads beside setName/setDate` · `MNT (outside lens → PRF) · EvidenceCardLiveRowView calls propertyOptions() twice per build; GraphCanvasPickerListView measures the ellipsis per row draw`

### Fix plan 1

**F-1 — One trim for what a save writes** (from MNT-1)
Files: `macos/App/Features/Catalog/ObservationEntry/ObservationValueInput.swift`, `ObservationRowValues.swift`.
Do: add `Fields.trimmed()` (text and whole-number text trimmed of outer whitespace). `ObservationRowValues.trimmedValue()` calls it; `Fields.written` reads untrimmed fields of `trimmed()` (or `valueDiffers` compares `trimmedValue().valueFields.written` on both sides — one trim either way). Point `ObservationValueInput.isComplete` at the same helper.
Check: `grep -n "trimmingCharacters" macos/App/Features/Catalog/ObservationEntry/ObservationValueInput.swift macos/App/Features/Catalog/ObservationEntry/ObservationRowValues.swift` prints only the lines inside `Fields.trimmed()`; existing dirty/unchanged-edit tests pass; scripts/lint.sh PASS.

**F-2 — Exhaustive sheet dispatch in the view** (from MNT-2)
Files: `macos/App/Features/EvidenceGraph/EvidenceGraphView.swift`.
Do: make the form body and `saveSheet()` each an exhaustive `switch` over the sheet (`.newTerm`, `.rowValue`, `.edit`, `.create` and `nil`), as `cancelSheet` in `EvidenceGraphModel+Sheets.swift` does. No `default:`.
Check: builds; scripts/lint.sh PASS.

**F-3 — One entry point per sheet question** (from MNT-3)
Files: `macos/App/Features/EvidenceGraph/EvidenceGraphSheet.swift`, `macos/ProvenenciaTests/EvidenceGraphSheetTests.swift`.
Do: delete `var isDirty` and `var canConfirm`, and drop the `row: RowState = RowState()` default on `isRunning`. Tests that used them pass `row: RowState()`.
Check: `grep -n "var isDirty\|var canConfirm\|RowState = RowState()" macos/App/Features/EvidenceGraph/EvidenceGraphSheet.swift` prints nothing; EvidenceGraphSheetTests pass.

**F-4 — Shared entry-test helpers** (from MNT-4)
Files: `macos/ProvenenciaTests/EvidenceCardEntryFixtures.swift`, `EvidenceGraphRowValueTests.swift`, `EvidenceCardEntryControllerTests.swift`, `EvidenceCardLiveRowHostedTests.swift`.
Do: move one `WriteFailed`, one `writes(_ store: FakeStore)`, one `updates(_ store: FakeStore)` and one saved-observations fixture (Birth date abt. 1838, Name with optional parts, Likeness) into the fixtures file; the three suites use them and keep no copy.
Check: `grep -rn "struct WriteFailed" macos/ProvenenciaTests` prints one line (the fixtures file); `grep -rnE "func (writes|updates)\(" macos/ProvenenciaTests` prints only fixtures-file lines; the three suites pass.

**F-5 — Test a name save and a negative save through the sheet** (from CON-1)
Files: `macos/ProvenenciaTests/EvidenceGraphRowValueTests.swift`.
Failing test first: `aNameSavesItsFormAndANegativeDate` — a name row with form "John Henry Hale" saved via `model.confirmRowValue()` writes `nameForm == "John Henry Hale"`; a Birth date row with `setNegative(true)` writes `polarity == negative` (CON-1's sketch). It should pass at once; if it fails, that is a defect: fix it and say so in the report.
Check: test passes.

**F-6 — The sheet's callout alone speaks the error** (from UX-1)
Files: `macos/App/Features/EvidenceGraph/EvidenceCardEntryController.swift`, `macos/ProvenenciaTests/EvidenceGraphRowValueTests.swift`.
Failing test first: in `aFailedSheetSaveKeepsTheSheet` (or a new test beside it), use the recorder `announce` closure and expect no controller announcement while the value is in the sheet.
Do: `announceError()` posts nothing while the value is in the sheet (the same test `liveOpenRow` uses for `inSheet`; after F-7, the controller's `isInSheet`). On the card it still speaks.
Check: test passes; scripts/lint.sh PASS.

**F-7 — `liveOpenRow` applies the in-sheet rule once** (from MNT-5)
Files: `EvidenceCardEntryController.swift`, `EvidenceCardLiveRowView.swift`, `EvidenceCardView.swift`, `EvidenceCardPartLayouts.swift`, `EvidenceSubjectCardLayout.swift` (all under `macos/App/Features/EvidenceGraph/`).
Do: add a controller read `isInSheet` (`valueSheet != nil && step == .value`). `liveOpenRow` uses it and sets `error: isInSheet ? nil : draft.error` and `offersNegative: offersNegative && !isInSheet`. Drop the panel's and paint's own `inSheet` conditions and the layout's `inSheet:` parameter if nothing else needs it; the live view's focus guard reads `isInSheet`.
Check: card layout and live-row tests pass; scripts/lint.sh PASS.

**F-8 — No fake Subject id for New term labels** (from MNT-6)
Files: `EvidenceGraphSheet.swift`, `EvidenceGraphModel+Sheets.swift`.
Do: `sheetLabels` takes `subjectID: String?`; nil skips the snapshot lookup and gives `""`. New term passes nil.
Check: EvidenceGraphSheetTests pass.

**F-9 — Kit default width** (from MNT-7)
Files: `macos/App/DesignSystem/Components/FormDialog/PVFormDialog.swift`, `EvidenceGraphSheet.swift`.
Do: add `PVFormDialog.defaultWidth: CGFloat = 480`; the seven `width: CGFloat = 480` defaults use it; `EvidenceGraphSheet.width` returns it and `noSheetWidth` goes (its readers use `PVFormDialog.defaultWidth`).
Check: `grep -n "= 480" macos/App/DesignSystem/Components/FormDialog/PVFormDialog.swift` prints only the constant; `grep -rn noSheetWidth macos` prints nothing.

**F-10 — Stale doc and translator comments** (from MNT-8, UX-2, UX-3)
Files: `docs/deployment-plan/spike-19/evidence-entry-on-cards.md:235`, `macos/App/Platform/L10n.swift` (`editPropertyAccessibility` ~:2031, `citedRowEditHint` ~:2395).
Do: the doc's ⌥↑/⌥↓ line says they act only on the focused name part (S19-11). The two comments say a name or date row opens the value sheet and a picture row the composer.
Check: scripts/lint.sh PASS (localizable check).

## Round 1 — fix
Head `a9bc1d1be`. Lint PASS; targeted Swift suites 202 tests PASS. F-1 – F-10 done. F-5 not reproduced as a defect (test passed first run; CON-1 coverage added). F-6 red then green; its test sits in `EvidenceCardEntryControllerTests` (only the harness's recorder sees announcements) and also checks the card still speaks. F-9 added `enum PVFormDialog { static let defaultWidth }`. F-10 changed comments in `L10n.swift` and `Localizable.xcstrings` together. `EvidenceCardOpenRow.inSheet` kept (the paint draws "in sheet").

## Round 2 — review
Gate: none beside it (step 8 runs the full gate). Reviewers: MNT (Fix-now majors MNT-1 – MNT-4). CON and UX had minors only; read by the orchestrator:
- CON-1 → F-5: **Resolved** — `aNameSavesItsFormAndANegativeDate` in `EvidenceGraphRowValueTests`.
- UX-1 → F-6: **Resolved** — `announceError()` skips while `isInSheet`; the callout speaks.
- UX-2, UX-3 → F-10: **Resolved** — both translator comments name the sheet for a name or date row.

MNT round 2: MNT-1 – MNT-4 **Resolved** (one `Fields.trimmed()`; exhaustive `switch` in body and `saveSheet()`; sheet's no-arg `isDirty`/`canConfirm` and `isRunning` default gone; helpers once in `EvidenceCardEntryFixtures.swift`). MNT-5 – MNT-8 **Resolved** (`isInSheet` applied in `liveOpenRow`, layout `inSheet:` removed; `PVFormDialog.defaultWidth`; doc line). No new findings. No Fix plan 2.

## Result
Gate PASS (full; perf SKIP — no Go change) at `a9bc1d1be` · open: none · follow-ups: none · to user: —

## Cost
Plan: 5,422 words (check-plan-docs info line).

| Round | Agent | Model | Tokens |
| --- | --- | --- | --- |
| 0 | implementer | sonnet | 328k |
| 1 | CON | opus | 124k |
| 1 | MNT | opus | 113k |
| 1 | UX | opus | 112k |
| 1 | SEC+PRF | opus | 73k |
| F1 | implementer | sonnet | 126k |
| 2 | MNT | opus | 49k |
| | **Total** | | **925k** |
