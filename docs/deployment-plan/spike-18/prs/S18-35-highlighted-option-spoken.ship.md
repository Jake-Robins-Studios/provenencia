# Ship log — S18-35 The highlighted option is spoken in Find and combo boxes

**Plan:** [`S18-35-highlighted-option-spoken.md`](S18-35-highlighted-option-spoken.md) · **Branch:** `s18-35-highlighted-option-spoken` · **PR:** #1171
**State:** ready

## Round 0 — implement
Head `d46cd6269`. Gate PASS (orchestrator re-run). Report deviations: `attached(_:)` keeps a five-member tuple (fifth is `accepted`; only the `announced:` parameters went); version 0.73.0 → 0.73.1; speech change and remote-box landing (D-9) share one commit since they do not compile apart; `PVChangesAnnouncer` is unconstrained over `Value` with equality passed as a closure (avoids an `#IsolatedConformances` warning). Manual check (§10) not run: needs VoiceOver.

## Round 1 — review
Reviewers: CON, MNT, UX, SEC+PRF.

| ID | Lens | Severity | Title | Decision | Evidence / reason |
| --- | --- | --- | --- | --- | --- |
| CON-1 | CON | blocker | `add-searchable-kind` still teaches `PVComboBox(…empty:)` and `CatalogSearchHitRow`'s own VoiceOver label | Fix now → F-1 | verified: `.agents/skills/add-searchable-kind/SKILL.md:130`; init now takes `emptyText:`, the row's label was deleted |
| CON-2, UX-1 | CON, UX | major | Rows hide their subtext from VoiceOver; two Sources titled alike sound the same | To user → Fix now → F-6 | verified: base `PVPopupListRow` had no `accessibilityElement`, so `PVComboBoxPlainRow`'s subtext was read; head `.ignore` + `spokenLabel ?? label` (D-7). The full fix changes D-7's default |
| PRF-1 | PRF | minor | A closed combo box builds the speech and the landing id key on every render | Fix now → F-2 | verified: `PVComboBox.swift:303` passes `speech` unconditionally; `:335` keys `onChange` on `options.map(\.id)`; `SourceMoveModel.targetOptions` holds every Source |
| MNT-1 | MNT | minor | Three speech builders repeat the row-and-highlight mapping | Fix now → F-3 (same-pass cleanup) | verified: `PVComboBox.speech`, `PVTextAreaCompletionSession.speech`, `OmnibarResultsModel.speech(orders:)` |
| MNT-2 | MNT | minor | Empty-line closure is `emptyText` on the combo box, `emptyLabel` on the completion | Fix now → F-4 | small, agreed, reversible rename |
| CON-3 | CON | minor | `PVComboBox` type doc still says "through `row` and `empty`" | Fix now → F-5 | verified `PVComboBox.swift:186` |

Nits (logged): `CON-4 · PVPopupListTests.swift · hint→loading step not its own T-1 case` · `MNT-3 · PVAnnounce.swift:46 · PVChangesAnnouncer could constrain Value: Equatable (implementer avoided it for an #IsolatedConformances warning)` · `MNT-4 · OmnibarResultsHost.swift:89 / OmnibarResultsModel.swift:46 · row label and speech label computed separately`

### Fix plan 1

**F-1 — Retarget the add-searchable-kind skill** (from CON-1)
Files: `.agents/skills/add-searchable-kind/SKILL.md`.
Do: rewrite line 130: hits draw with `CatalogSearchHitRow`; each option passes `spokenLabel: CatalogSearchHitPresentation.accessibilityLabel(for:orders:)` (the omnibar passes the same value to `PVPopupListRow`); a picker is `PVComboBox(onQueryChange:isLoading:emptyText:)` over `CatalogSearchModel(kinds:)`, as `PromoteRecordSearch` does.
Check: `rg -n "PVComboBox.*empty:|its own VoiceOver label" .agents docs macos` prints nothing; scripts/check-pr.sh PASS.

**F-2 — A closed combo box builds no speech and no landing key** (from PRF-1)
Files: `PVPopupList.swift`, `PVComboBox.swift`.
Do: `pvPopupList(speech:)` takes `PVPopupListSpeech?` (nil = closed, as it already announces); the combo box passes `isOpen ? speech : nil`. Key the landing `onChange` so a closed or local box computes nothing (e.g. `isOpen && onQueryChange != nil ? options.map(\.id) : []`). Keep the omnibar and the completion list passing their speech.
Check: existing landing and speech tests pass; scripts/check-pr.sh PASS.

**F-3 — One kit builder for a popup list's speech** (from MNT-1)
Files: `PVPopupList.swift`, `PVComboBox.swift`, `PVTextArea.swift`, `OmnibarResultsModel.swift`, `PVPopupListTests.swift`.
Failing test first: `PVPopupListSpeechTests` case for the new initializer (rows a,b,c, highlight on row 1 → `highlighted == Row(index: 1, label: "B")`, `rowIDs == ["a","b","c"]`; empty rows → `emptyLine` carried, `highlighted == nil`).
Do: add `PVPopupListSpeech.init<R: Identifiable>(rows: [R], highlight: PVPopupListHighlight, isLoading: Bool = false, emptyLine: String?, label: (R) -> String) where R.ID == String` beside the type; move all three builders onto it.
Check: `rg -n "PVPopupListSpeech.Row\(index:" macos/App` prints only the line inside the new initializer; scripts/check-pr.sh PASS.

**F-4 — `emptyText` on the completion too** (from MNT-2)
Files: `PVTextArea.swift`, `SourceTypeFormatsSection.swift`, `PVTextAreaCompletionTests.swift`, `macos/App/DesignSystem/README.md`.
Do: rename `PVTextAreaCompletion.emptyLabel` to `emptyText`.
Check: `rg -n "emptyLabel" macos/App/DesignSystem/Components/TextArea macos/App/Features/SourceTypes macos/ProvenenciaTests/PVTextAreaCompletionTests.swift` prints nothing; scripts/check-pr.sh PASS.

**F-5 — Doc comment** (from CON-3)
Files: `PVComboBox.swift:186`. Do: "through `row` and `emptyText`". Check: scripts/check-pr.sh PASS.

**F-6 — Each caller says what its row says** (from CON-2, UX-1)
User's answer (2026-12-06): the row content is the caller's, so the caller says how VoiceOver reads it. D-7 stands (`spokenLabel ?? label` default); no kit default that joins the subtext.
Files: every `PVComboBoxOption(` caller outside the kit: `PropertiesModel.swift`, `MetadataBoardModel.swift`, `SourceMoveModel.swift`, `SourceTypeComboRow.swift`, `SourceTypeSuggestedFields.swift`, `SourceTypeFormatsSection.swift` (the preview's Source picker), `CitationComposerVocabulary.swift`, `CitationComposerAuthoringBox.swift` (composer: restores what this PR took away, no new behavior); Promote and `SourceTypeFormatsModel` already pass one. Also `macos/App/DesignSystem/README.md` (ComboBox row) and `.agents/skills/add-ui-component/SKILL.md`.
Failing test first: `SourceMoveModelTests` — two targets titled "1851 census", refs S-1 and S-2 → `Set(model.targetOptions.map(\.spokenLabel)).count == 2`.
Do: where a caller's row draws more than its label (a subtext, a badge such as the suggested-fields data type, any custom `row` content), pass `spokenLabel` that reads what the row shows, joined with `L10n.DesignSystem.spokenJoin` (or the caller's existing accessibility text). A caller whose row shows only its label passes nothing. Say in the README ComboBox row and `add-ui-component` that a caller whose row shows more than its label passes `spokenLabel`, because `PVPopupListRow` reads that one label and hides the row's children.
Check: the test passes; for each file listed, every `PVComboBoxOption(` with a non-empty `subtext:` or custom row content passes `spokenLabel:` (list them in the report); scripts/check-pr.sh PASS.

## Round 1 — fix
Head `913a39d30`. Gate PASS (orchestrator re-run). F-1 to F-6 done. F-6 added `spokenLabel` to Move Source, Metadata, Source type rows, suggested fields (with `CatalogFieldDataTypeBadge.spokenName(for:)`), the format preview's Source picker, Properties, and the composer's term, subject and field options (restores what this PR took away). F-3's test was written with the initializer (would not compile first).
Minors read by the orchestrator: PRF-1 Resolved (`speech: isOpen ? speech : nil`; landing key empty when closed or local). MNT-1 Resolved (`PVPopupListSpeech.init(rows:highlight:…)`; `Row(index:` only inside it). MNT-2 Resolved (`PVTextAreaCompletion.emptyText`; remaining `emptyLabel:` hits are `PVComboBox`'s own fixed-resource inits). CON-3 Resolved.

## Round 2 — review
Reviewers: CON, UX (Fix-now blocker or major in round 1). Scope `d46cd6269...913a39d30`.

CON: CON-1 Resolved, CON-2 Resolved; no new findings. UX: UX-1 Resolved; no new findings.

## Result
Gate PASS at `913a39d30` · open: none · follow-ups: none · to user: CON-2/UX-1 answered (each caller passes `spokenLabel`; D-7 stands).

## Cost
Plan: 4,556 words (check-plan-docs info line).

| Round | Agent | Model | Tokens |
| --- | --- | --- | --- |
| 0 | implementer | sonnet | 204k |
| 1 | CON | opus | 117k |
| 1 | MNT | opus | 91k |
| 1 | UX | opus | 90k |
| 1 | SEC+PRF | opus | 77k |
| F1 | implementer | sonnet | 107k |
| 2 | CON | opus | 62k |
| 2 | UX | opus | 55k |
| | **Total** | | **803k** |
