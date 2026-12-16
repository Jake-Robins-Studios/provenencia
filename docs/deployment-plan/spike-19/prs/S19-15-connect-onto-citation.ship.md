# Ship log — S19-15 Connect onto the selected Citation

**Plan:** [`S19-15-connect-onto-citation.md`](S19-15-connect-onto-citation.md) · **Branch:** `s19-15-connect-onto-citation` · **PR:** #1282
**State:** ready

Base: `main` @ `ea1228706`.

## Round 0 — implement
Head `267928d00`. Lint PASS. Report deviations: `ObservationBridgeTermRow.make` takes `saved: (id, ref)?`; `EvidenceConnectDraft` also holds `endpointAID`/`endpointBID`; two extra L10n keys (`connectNewTermSpoken`, `connectFailedTitle`); `EvidenceGraphSheet.copy` takes a `sentence:` closure; `PVComboBoxMatch` gained `Pick`, `pick`, `tabTakes`; refused-pair/no-term/Citation-less tests built on `editableModel()`; `BridgeKindDescriptorTests` seeds term Properties; `connectExcludesPlacingAndPickCreatesBridge` renamed; two edge-geometry tests deleted per plan. AC-1.6 sheet-level discard prompt left to the manual check.

## Round 1 — review
Gate (beside review): PASS (no perf). Reviewers: CON, MNT, UX, SEC+PRF (route-reviewers RUN for all four). SEC+PRF: no findings.

| ID | Lens | Severity | Title | Decision | Evidence / reason |
| --- | --- | --- | --- | --- | --- |
| UX-1, CON-5 | UX, CON | major | Second Connect pick (and sentence Edit) can end silently: no selected Citation, write refusal dropped, Citation line nil | Fix now → F-1 | verified: `+Connect.swift:37` `guard … else { return }`, `:55` drops the refusal; `citeAvailability` doc promises a refusal with words |
| MNT-1 | MNT | major (re-rated from blocker: wording, no defect) | Connect sheet's Citation line is a private formatter beside `CitationLineDisplay.closedLabel` | Fix now → F-2 (same-pass cleanup; call made in review) | verified: `+Connect.swift:146-150` vs `CitationLineDisplay.swift:93`; Move sheet already reads `closedLabel`. Supersedes the plan's Design "Citation line" sketch; a description-less Citation now reads its first transcription line, as in the Move sheet |
| MNT-2 | MNT | major | Bridge layout copies the Subject layout's `rows`/`openRow` reads and open-row build | Fix now → F-3 (same-pass cleanup) | reviewer rg: identical bodies at `EvidenceBridgeCardLayout.swift:86,94` and `EvidenceSubjectCardLayout.swift:120,128` |
| MNT-3 | MNT | major | Pinned-row rules re-spelled in `PVComboBox.visibleOptions` (×2) and the canvas picker's Tab | Fix now → F-4 (same-pass cleanup) | `PVComboBox.swift:309,312`, `GraphCanvasPickerView.swift:232` |
| CON-1 | CON | minor | Value sheet from a connection card's row has a blank subtitle | Fix now → F-5 | `sheetLabels` reads `primary(id:)` only; new path into old code |
| CON-2 | CON | minor | Return on a selected connection is swallowed | Fix now → F-6 (call made in review) | `+Selection.swift:75-84`; `beginEdit` now guards on `primary` |
| UX-2 | UX | minor | Escape during term warm-up still opens the sheet with Connect disarmed | Fix now → F-7 | `+Connect.swift:95-99` re-checks only `sheet`/`isSaving` |
| CON-3 | CON | minor | `ConnectEndpointBinding.pendingSentence` lost its last app caller | Fix now → F-8 | its only app caller `connectComposerLocation` is deleted |
| MNT-4 | MNT | minor | `EvidenceConnectDraft.ref` written, never read | Fix now → F-8 | reviewer rg: no reader |
| MNT-5 | MNT | minor | `connectSubtitle` re-spells `CatalogPropertyTerm.productKey` | Fix now → F-8 | `GenealogyStore.swift:1324` |
| CON-4 | CON | minor | AC outcomes without assertions (T-1 sentence, T-8 no toast, T-12 fresh row, no-term failure) | Fix now → F-9 | test file this PR changes |
| CON-6 | CON | minor (nit raised: lost coverage of live code) | Deleted test held the only check that a `WorkspaceLocation` without `composerEntry` decodes as `.edit` | Fix now → F-9 | live until S19-16 |

Nits (logged): `MNT-6 · ObservationBridge.swift:362-371 · make could use the updated(id:ref:citationID:vocabulary:) overload` · `MNT-7 · +Connect.swift:87-141 · openConnectSheet and beginEditConnection share a tail` · `MNT-8 · EvidenceCardLiveRowView.swift:29 · one cardKindColors read` · `MNT-9 · EvidenceGraphSheet.swift:478 · sentence: default exists only for tests` · `UX-3 · +Connect.swift:197 · .incomplete also covers "term Property not loaded"; connectEndGone can name the wrong cause`

### Fix plan 1

**F-1 — No silent end to a Connect pick or the sentence's Edit** (from UX-1, CON-5)
Files: `macos/App/Features/EvidenceGraph/EvidenceGraphModel+Connect.swift`, `EvidenceGraphModelTests.swift`. Skill: `add-localized-string` if a key is added.
Failing test first: `EvidenceGraphModelTests` — a ready pair with `citations.selectedCitationID == nil` shows the `connectNeedsCitationTitle`/`Body` danger toast and keeps `tool?.connectOrigin`; a no-term write whose `values.write` refuses shows a `connectFailedTitle` danger toast with the refusal's `message` and keeps the pick; `beginEditConnection` with a Citation that `rowCitation` cannot find shows a danger toast instead of nothing.
Do: line 37 — reuse the `.needsCitation` toast words already used for the Citation-less refusal. `writeConnection` — switch on the `Result`; `.failure(let refusal)` → the same danger toast as the engine-error branch, with `refusal.message`. `openConnectSheet` / `beginEditConnection` — when `citationLine` is nil, a danger toast (`connectFailedTitle` with an existing generic not-found message from `L10n.Errors`; add a key only if none fits). The pick stays armed in every case.
Check: the tests pass; scripts/lint.sh PASS.

**F-2 — The Connect sheet's Citation line reads `CitationLineDisplay`** (from MNT-1)
Files: `macos/App/Platform/CitationLineDisplay.swift`, `EvidenceGraphModel+Connect.swift`, tests that pin the Citation line.
Failing test first: a Connect sheet opened on a Citation with an empty description and a transcription shows `CitationLineDisplay.closedLabel`'s words (ref + first transcription line), not the bare ref.
Do: let `CitationLineDisplay.listed`/`closedLabel` take a `CatalogCitation` (the `CatalogListedCitation` overload forwards `listed.citation`; keep the listed-only fields there). `citationLine(id:)` calls it; delete the inline join. This supersedes the plan's Design "Citation line" bullet; record that in the plan's Landed note.
Check: `rg -n "citationClosed\(" macos/App` prints only `CitationLineDisplay.swift`; tests pass; scripts/lint.sh PASS.

**F-3 — One home for a card's open-row slot reads** (from MNT-2)
Files: `EvidenceBridgeCardLayout.swift`, `EvidenceSubjectCardLayout.swift`, the file holding `EvidenceCardRowSlot.placing`.
Failing test first: none (refactor); `EvidenceBridgeCardLayoutTests`, `EvidenceSubjectCardLayoutTests`, `EvidenceCardLayoutTests` must pass unchanged.
Do: beside `EvidenceCardRowSlot.placing`, one value (or static funcs) holding `slots` and `add` that builds the `EvidenceCardOpenRowLayout` from `EvidenceCardOpenRow`, takes the uncited always-an-add fallback, and exposes `rows` and `openRow`. Both layouts hold it and drop their copies.
Check: `rg -n "var openRow: EvidenceCardPlaced|var rows: \[EvidenceCardPlaced" macos/App` prints at most the shared home; `rg -n "EvidenceCardOpenRowLayout\(step:" macos/App` prints one build site; tests pass; scripts/lint.sh PASS.

**F-4 — Pinned-row rules live only in `PVComboBoxMatch`** (from MNT-3)
Files: `macos/App/DesignSystem/Components/ComboBox/PVComboBox.swift`, `macos/App/Features/GraphCanvas/Kit/GraphCanvasPickerView.swift`, `PVComboBoxTests.swift`.
Failing test first: a `PVComboBoxMatch` test for the unfiltered (empty query) path listing the pinned row last.
Do: `visibleOptions`' unfiltered and remote paths go through one `PVComboBoxMatch` helper (`filter(_:query:pinned:)` with an empty query, or a `listed(_:pinned:)`). The canvas picker's Tab calls `PVComboBoxMatch.tabTakes`. If the canvas picker's existing tests would change behavior, stop on this item (the plan's stop condition) and report.
Check: `rg -n "pinnedOption.map" macos/App` prints nothing outside `PVComboBoxMatch`; `rg -n "!= pinnedOption" macos/App` prints nothing; `PVComboBoxTests`, `GraphCanvasPickerHostedTests` pass; scripts/lint.sh PASS.

**F-5 — A connection card's value sheet names its sentence** (from CON-1)
Files: `EvidenceGraphModel+Sheets.swift`, `EvidenceGraphModelTests.swift`.
Failing test first: CON-1's `aBridgeValueSheetNamesItsSentence` (`sheetLabels(propertyID: "", subjectID: "b2").subject` equals `EvidenceBridgeEdgeSummary.sentence(for:in:orders:)`).
Do: `sheetLabels` reads the subject label through the same rule as `EvidenceCardEntryController.subjectLabel` (primary label, else the bridge's sentence) — one function both call, not a second copy.
Check: the test passes; scripts/lint.sh PASS.

**F-6 — Return on a selected connection edits its term, else passes through** (from CON-2; call made in review)
Files: `EvidenceGraphModel+Selection.swift` (and `+Sheets.swift` if `beginEdit` routes), `EvidenceGraphModelTests.swift`.
Failing test first: select cited bridge `b9` in `termBridgeModel()`, `handleKey(.return, hasFocus: false)` → `sheet?.connectDraft != nil`; on a bridge whose type has no term, Return returns `KeyEffect()` (not handled) and opens nothing.
Do: Return on a single selected bridge calls `beginEditConnection(subjectID:)` when the sentence menu would offer Edit (same condition), else returns `KeyEffect()`. Primary cards unchanged.
Check: tests pass; scripts/lint.sh PASS.

**F-7 — The Connect sheet opens only while Connect is still armed on that pick** (from UX-2)
Files: `EvidenceGraphModel+Connect.swift`, `EvidenceGraphModelTests.swift`.
Failing test first: start `openConnectSheet` with a slow `warmTerms` (FakeStore gate), disarm (`tool = nil`) before it returns → `sheet == nil`.
Do: after the awaits, also require `case .connect(let origin) = tool, origin == values.endA` before setting `sheet`.
Check: test passes; scripts/lint.sh PASS.

**F-8 — Dead and re-spelled bits** (from CON-3, MNT-4, MNT-5)
Files: `ConnectEndpointBinding.swift`, `ConnectEndpointBindingTests.swift`, `BridgeKindDescriptorTests.swift`, `EvidenceConnectDraft.swift`, `EvidenceGraphModel+Connect.swift`.
Failing test first: none.
Do: delete `ConnectEndpointBinding.pendingSentence` and its two test uses; drop `EvidenceConnectDraft.ref` and its two arguments; `connectSubtitle` uses `chosen.productKey`.
Check: `rg -n "pendingSentence|productKey|connectDraft.*\.ref\b" macos` shows no `pendingSentence`, and `+Connect.swift` uses `productKey`; scripts/lint.sh PASS.

**F-9 — Pin the AC outcomes** (from CON-4, CON-6)
Files: `EvidenceGraphModelTests.swift`, `EvidenceGraphCitationsTests.swift` (or the test file nearest `WorkspaceLocation` decoding).
Do: T-1 asserts the toast body equals `L10n.EvidenceGraph.toastConnectionSavedBody(sentence:ref:)`; T-8 asserts `session.toasts.cards.isEmpty`; T-12 asserts the row is open again on `b2` with an empty draft after `submit()`; add a no-term failure case (`createCitedBridgeError` set → danger toast with the engine's message, `tool?.connectOrigin == "e1"`); restore the check that a `WorkspaceLocation` saved without the `composerEntry` key decodes to nil and parses as `.edit`.
Check: the tests pass; scripts/lint.sh PASS.

## Round 1 — fix
Head `92dea01bd`. Lint PASS; the named Swift suites pass. F-1 to F-9 done in 4 commits (`f65b4e501` F-3, `4ccd3c8f1` F-4, `e837bb07b` F-5/F-6, `92dea01bd` F-1/F-2/F-7/F-8/F-9 + docs). Notes: F-3's shared home is the `EvidenceCardRowStacked` protocol plus `EvidenceCardAddSlot.quiet`; F-4 added `PVComboBoxMatch.listed(_:pinned:)` and `isPinned`; F-5 added `EvidenceBridgeEdgeSummary.cardLabel`; F-6's condition is the menu's `editsTerm` + `hasSentence`; F-1 reuses `L10n.Errors.citationsNotFound`. T-12's fixture gained `b2` in that test only.

## Round 2 — review
Gate: none beside it (step 8 runs the full gate). Reviewers: MNT (MNT-1/2/3 majors), UX (UX-1 major). CON had minors only: read by the orchestrator.

| ID | Result |
| --- | --- |
| UX-1, CON-5 | Resolved (UX round 2) |
| MNT-1, MNT-2, MNT-3 | Resolved (MNT round 2) |
| UX-2 | Resolved: `+Connect.swift` checks `tool?.connectOrigin == values.endA` after the awaits |
| CON-1 | Resolved: `sheetLabels` reads `EvidenceBridgeEdgeSummary.cardLabel` |
| CON-2 | Resolved: Return on a bridge runs `beginEditConnection` under `hasSentence` + `editsTerm`, else `KeyEffect()` |
| CON-3, MNT-4, MNT-5 | Resolved: `pendingSentence` and `EvidenceConnectDraft.ref` deleted; `chosen.productKey` |
| CON-4, CON-6 | Resolved: assertions added (toast body, no toast on edit, row open on `b2`, no-term failure, legacy `composerEntry` decode) |

Round 2 new findings: none (MNT, UX). No Fix plan 2.

## Finish
Merged `origin/main` (`28d53527d`) cleanly; head `e543d47c0`. Full gate PASS at `e543d47c0` (go-perf SKIP: no Go change; swift-build, swift-perf PASS).

## Result
Gate PASS · open: none · follow-ups: none · to user: — · calls made in review: Citation line via `CitationLineDisplay` (MNT-1), Return on a connection edits its term (CON-2)

## Cost
Plan: 6,421 words (check-plan-docs info line).

| Round | Agent | Model | Tokens |
| --- | --- | --- | --- |
| 0 | implementer | sonnet | 292k |
| 1 | CON | opus | 177k |
| 1 | MNT | opus | 151k |
| 1 | UX | opus | 108k |
| 1 | SEC+PRF | opus | 93k |
| 1-fix | implementer | sonnet | 215k |
| 2 | MNT | opus | 56k |
| 2 | UX | opus | 42k |
| | **Total** | | **1,181k** |
