# S18-35 — The highlighted option is spoken in Find and combo boxes

**Status:** Draft
**Spike / slice:** Spike 18 · Batch 10 — Kit VoiceOver
**Map row:** [`../deployment-plan.md`](../deployment-plan.md#pr-map)
**Brief:** — (no chrome change: the PR changes what VoiceOver speaks and where a remote combo box's highlight starts, which `PVPopupListRow` already draws; the map's Design track says S18-35 is not gated)
**Board:** —
**Depends on:** —
**Blocks:** —
**Branch:** `s18-35-highlighted-option-spoken`
**Version bump:** patch — a list that was silent to VoiceOver speaks, and a remote combo box lands on its first hit, an accessibility bugfix ([`docs/versioning.md`](../../../versioning.md))
**Skills to load:** [`add-ui-component`](../../../../.agents/skills/add-ui-component/SKILL.md), [`add-localized-string`](../../../../.agents/skills/add-localized-string/SKILL.md), [`add-swift-test`](../../../../.agents/skills/add-swift-test/SKILL.md)
**Rules that bind:** `.cursor/rules/design-system-layers.mdc`, `.cursor/rules/macos-l10n.mdc`, `.cursor/rules/swift-tests.mdc`
**Context:** [audit M25](../app-audit.md#m25--voiceover-never-hears-the-highlighted-option-in-find-or-a-combo-box); working rules: "(Batch 10) The kit speaks; call sites do not opt in", spike-wide "The Citation composer is frozen"; the map's scope entry for S18-35 (the remote combo box note from `docs/ideas/kit-layering.md`, the `option` helper note from `docs/ideas/swift-test-fixtures.md`, both moved into the map); [S18-34](S18-34-errors-spoken-by-default.md) (landed #1087), whose danger callouts already speak a failed search
**Planned:** 2026-12-06 against `main` @ `8286827`
**Review:** [`S18-35-highlighted-option-spoken.review.md`](S18-35-highlighted-option-spoken.review.md) — round 2 pending

### Implementer — read this first

1. **This file is the whole task.** Read it top to bottom before you change code. Then read every file under **Current state** and load every skill under **Skills to load**.
2. **Check the base.** Compare `main` with the **Planned** commit. If a file under **Current state** has changed so a row is no longer true, stop and report which rows.
3. **Decisions are made.** Do not reopen a **Decision** or a **Scope** line, and do not swap in a design you like better. If one cannot work, stop: say which ID it is, what you found (path, line, output), and what you would need. Do not improvise around it.
4. **Do only In.** Out stays out, even when it is one line away. Do not refactor, rename, or tidy code the plan does not name.
5. **Work the Steps in order.** Run each step's check before you start the next. A failing check is fixed in that step.
6. **Hit a Stop condition → stop.** Report it. Do not work around it.
7. **Done is the Definition of done.** Report each box with its evidence: the command and its result, the test name, or the manual check you ran.
8. **Docs-only lines in the DoD are part of the PR.** Do not skip them.

---

## 1. Objective

With VoiceOver on, every kit popup list speaks what it shows: the number of results or the empty line when results land, and the highlighted row's spoken label with its position when the highlight moves. Focus stays in the field and the list's window never becomes key, so today Find and the combo boxes say nothing (audit M25), and the citation format editor's completion list speaks through a call-site opt-in of its own. The kit's popup list speaks once, by one rule, for its three callers. A remote combo box (Promote's record picker) also lands on its first hit when its results arrive, as the omnibar does, so Return takes it and there is a row to speak.

**Why now.** Batch 10's dogfood bar: "↓ in Find speaks each highlighted hit and its position".

**What stays.** Nothing drawn changes, except that a remote combo box draws its first hit highlighted after results arrive. A failed omnibar search is spoken by its danger callout, as since S18-34. Keys, Return, Escape and the local combo box's landing are unchanged. The format completion list still says "<name> inserted" after a pick.

## 2. User stories

**US-1.** As a researcher using VoiceOver, when I type in Find and move through the results with the arrow keys, I hear how many results there are and which one is highlighted.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-1.1 | Find, type `Ilminster`; three hits arrive, the first highlighted | "3 results, <first hit's spoken label>, 1 of 3" is spoken once |
| AC-1.2 | Then ↓ | "<second hit's spoken label>, 2 of 3" |
| AC-1.3 | Find, type `zzqx`; no hits | "No matches for “zzqx”." is spoken once |
| AC-1.4 | Find, a search that fails | The failure callout speaks (S18-34); the list adds nothing |
| AC-1.5 | Find, while the search runs with no hits yet | Nothing is spoken until results land |

**US-2.** As a researcher using VoiceOver, when I open or type in a combo box, I hear the list's size and each highlighted option.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-2.1 | A local combo box over Author, Publication date, Publisher (the `PVComboBox` preview's pool); click the field | "3 results" (a browse list: nothing highlighted) |
| AC-2.2 | Then type `pub` | "2 results, Publication date, 1 of 2" |
| AC-2.3 | Then ↓ | "Publisher, 2 of 2" |
| AC-2.4 | Then type `pubz`, then `pubzz` | The box's empty line is spoken once, not again on the second key |
| AC-2.5 | Promote's record picker: one letter typed; then a search that fails | The hint line it draws is spoken; then the failure message it draws |
| AC-2.6 | Promote's record picker, a hit highlighted | Its spoken label is the search hit's full label, as in Find |

**US-3.** As a researcher, when Promote's record picker returns results, the first is highlighted and Return takes it.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-3.1 | Promote, open a row's record search, type `Smith`; hits arrive | The first hit is highlighted and spoken once with the count; Return picks it |
| AC-3.2 | Clear the query back to empty text (the field shows its pick) | Nothing is highlighted (browse rule) |

**US-4.** As a researcher using VoiceOver writing a citation format, the completion list speaks as Find does.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-4.1 | Source type page, a format, type `{` with five placeholders | "5 results, <first row's spoken label>, 1 of 5" (user, 2026-12-06: the kit copy) |
| AC-4.2 | Then type `zz` so nothing matches, then one more `z` | The drawn line "No field matches “zz”" once, not again |
| AC-4.3 | Return on a row | "<name> inserted" |

## 3. Scope

| In | Covered by |
| --- | --- |
| The kit speaks a popup list's changes from a `PVPopupListSpeech` its caller builds | D-1, D-2, D-3, D-4, STEP-1, STEP-2, AC-1.1, AC-1.5, AC-2.1 |
| The count, the empty line and the highlighted row's spoken label with its position | D-4, D-5, D-6, STEP-1, AC-1.1, AC-1.2, AC-1.3, AC-1.4, AC-2.2, AC-2.3, AC-2.4 |
| `PVComboBoxOption.spokenLabel`; Promote and the format list set it | D-7, STEP-2, STEP-4, AC-2.6, AC-4.1 |
| `PVComboBox`'s empty line is text it draws and speaks; the view-typed general init goes | D-8, STEP-3, AC-2.4, AC-2.5 |
| A remote combo box lands on its first hit when its options change | D-9, STEP-3, AC-3.1, AC-3.2 |
| The omnibar builds its speech from its hits | D-6, STEP-5, AC-1.1, AC-1.2, AC-1.3, AC-1.4, AC-1.5 |
| The text area's completion list speaks through the kit; its `announce` opt-in goes | D-10, STEP-4, AC-4.1, AC-4.2, AC-4.3 |
| The two private test `option` helpers go | STEP-6 |
| The kit README and `add-ui-component` say the popup list speaks | STEP-7 |

| Out | Home |
| --- | --- |
| Reopening the omnibar's results with ↓ after Escape | not planned (dropped in the map) |
| Any edit under `macos/App/Features/CitationComposer/` | the composer redesign (spike-wide rule "The Citation composer is frozen"); its combo boxes speak through the kit with no edit |

## 4. Current state

| Area | Where | Today |
| --- | --- | --- |
| Popup list | `macos/App/DesignSystem/Components/PopupList/PVPopupList.swift` `View.pvPopupList(isPresented:isMeasured:maxHeight:contentHeight:optionCount:width:alignment:anchorRect:content:)` | Says nothing to VoiceOver; takes the row count as `optionCount` |
| Line rule | same file, `PVPopupListLineKind.of(rowCount:isLoading:)` | The kit's one rule for rows, searching line or empty line |
| Announce | `macos/App/DesignSystem/Components/Announce/PVAnnounce.swift` `pvAnnounce(_:priority:)`, `pvAnnounce(_:trigger:priority:)` | Neither sees the previous value |
| Option | `macos/App/DesignSystem/Components/ComboBox/PVComboBox.swift` `PVComboBoxOption` | `value`, `label`, `subtext`, `isDisabled`; no spoken label |
| Combo box | same file, `PVComboBox<Row, Empty>` (`typedText`, `open()`, `resetActiveRow()`, `rowsStack`; the memberwise init and three extension inits) | Silent. `empty` is a caller view. `typedText`'s setter calls `resetActiveRow()` before `onQueryChange`, so a remote box lands on stale options and nothing re-lands when results arrive |
| Remote caller | `macos/App/Features/Promote/PromoteView.swift` the record search `PVComboBox(…)` (line 487), `emptyLine(_:)` (line 525) | The only caller of the view-typed general init; its empty view is `Text(verbatim: emptyLine(search))`; options carry the hit title only |
| Omnibar | `macos/App/Features/Workspace/OmnibarResultsModel.swift` `OmnibarResultsModel` (`highlight`, `landHighlight()`); `OmnibarResultsHost.swift` `OmnibarResultsHost` | Lands on the first hit; silent. `.failed` draws a danger `PVCallout`, which speaks. The host does not read `WorkspaceSession`; `CatalogSearchHitRow` inside its popup does, through the host's environment |
| Hit label | `macos/App/Features/Catalog/Search/CatalogSearchHitPresentation.swift` `accessibilityLabel(for:orders:)`, `title(for:orders:)` | The spoken label each hit row carries |
| Search state | `macos/App/Features/Catalog/Search/CatalogSearchModel.swift` `line`, `isLoading`, `hits`, `trimmedQuery` | Sets `hits` and `isLoading = false` in one apply; keeps hits on screen while the next search runs |
| Text area list | `macos/App/DesignSystem/Components/TextArea/PVTextArea.swift` `PVTextAreaCompletion` (`Announcement`, `announce`), `PVTextAreaCompletionSession` (`evaluate`, `move`, `accept(at:)`, `speak`), the `.pvPopupList(…)` call (line 210) | Speaks only when the caller passes `announce`: the rules D-4 states, by hand |
| Format list | `macos/App/Features/SourceTypes/SourceTypeFormatsSection.swift` `makeCompletion()` `announce:`; `SourceTypeFormatsModel.swift` `completionOptions(_:query:)`, `spokenLabel(of:)` | The one `announce` caller; options carry `label(of:)` |
| Copy | `macos/App/Platform/L10n.swift` `L10n.DesignSystem.selectOptionPosition(current:count:)`, `spokenJoin(_:)`; `L10n.Workspace.omnibarNoMatchesTitle(query:)`; `L10n.SourceTypes.Formats.completionOpened(count:)`, `completionOpenedEmpty`, `completionInserted(name:)` | "%1$lld of %2$lld", commented as PVSelect's; no result count string |
| Tests | `macos/ProvenenciaTests/PVPopupListTests.swift` (private `option`); `PVComboBoxTests.swift` (private `option`); `PVTextAreaCompletionTests.swift` `completion(accepted:announced:)`, `narrowingAnOpenListToNoRowsAnnouncesTheEmptyListOnce`; `OmnibarResultsModelTests.swift` `landed(query:)` | No speech test outside the text area |

**Precedent.** `PVTextAreaCompletionSession.evaluate` and `move` hold the rules this PR moves into the kit: the count when the list opens, the highlighted row on a move, the empty line once when an open list narrows to nothing. `PVSelect`'s `PVSelectPositionContent` is where "1 of 3" comes from. The plural copy shape is `conclusions.recordLinks.groupAccessibility` (`L10n.swift` `recordLinksGroupAccessibility(count:)` and its `Localizable.xcstrings` entry).

## 5. Decisions

| ID | Decision | Why | Rejected |
| --- | --- | --- | --- |
| D-1 | A value type `PVPopupListSpeech` describes what a list shows; a pure `utterance(from:to:)` decides what to say (§6 sketch). | One rule for every caller, testable without a view | Posting from each caller — the opt-in the working rule removes |
| D-2 | `pvPopupList` takes a required `speech: PVPopupListSpeech`, and `optionCount` goes (the count is `speech.rowIDs.count`). It announces `isPresented && isMeasured ? speech : nil`, nil meaning closed. | A caller cannot forget it; speech follows what is drawn; one count | An optional or defaulted `speech` — a silent caller |
| D-3 | A new `pvAnnounce(changesOf:priority:utterance:)` in `PVAnnounce.swift` speaks a value's changes. It coalesces: a change records the value and schedules one post on the next main-queue turn, comparing the last value it spoke from with the newest, so two changes in one update post once. No `initial:` post. Priority `.medium`. | One file for how the kit speaks; a remote box's options and its landing arrive one update apart | Posting in `onChange` directly — speaks the stale highlight, then again; `.high` — cannot be interrupted, so held ↓ queues |
| D-4 | `utterance` returns nil while `isLoading`. A **landing** is the list opening, its row ids changing, or loading ending: by `PVPopupListLineKind.of(rowCount:isLoading:)`, `.empty` speaks `emptyLine` (nil says nothing) and `.rows` speaks the count, joined with the highlighted row when there is one. Otherwise a changed, non-nil highlighted row speaks its label and position; a highlight going to nil says nothing. | The text area's rules; what is spoken follows what is drawn | Speaking the count on every keystroke — chatter |
| D-5 | `Row.index` is 0-based (`highlight.current(count:)`); `utterance` speaks `selectOptionPosition(current: index + 1, count: rowIDs.count)`, whose comment widens to the popup list. The count is the new plural `popupListResultCount(count:)`. Parts join through `spokenJoin(_:)`. | Reuse the existing position and join copy | A popup-list copy of "%lld of %lld" |
| D-6 | The spoken empty line is the line drawn. Omnibar: `.noMatches` → `omnibarNoMatchesTitle(query: search.trimmedQuery)` (not the hint); every other `CatalogSearchLine` → nil (a failure's callout speaks). | VoiceOver hears what is shown; a failure is never "no matches" | A generic kit "No matches" — wrong for Promote's failure and hint lines |
| D-7 | `PVComboBoxOption` gains `spokenLabel: String`, defaulting to `label`. Rows speak it. Promote sets it to `accessibilityLabel(for:orders:)`; `completionOptions` sets it to `SourceTypeFormatsModel.spokenLabel(of:)`. | The same hit sounds the same in Find and Promote; the format rows keep their level | A `spokenLabel` closure on each control — two homes for one fact |
| D-8 | `PVComboBox` drops its `Empty` generic: the empty line is `emptyText: (String) -> String`, given the typed query, drawn as `Text(verbatim:)` in the existing line styling and spoken as is. The `emptyLabel` inits set it from the resource; the view-typed general init becomes one taking `emptyText`, and Promote passes `{ _ in emptyLine(search) }`. | Drawn and spoken text from one closure; the only view caller draws plain text | A separate `emptySpoken` beside the view — two sources |
| D-9 | A remote `PVComboBox` calls `resetActiveRow()` when `options.map(\.id)` changes while open. A local box is unchanged. | The map's scope; the omnibar's `landHighlight()` shape; `resetActiveRow` keeps the browse rule | Re-landing a local box on a pool change — moves a highlight the researcher chose |
| D-10 | The text area passes `PVTextAreaCompletionSession.speech`; `Announcement`, `announce` and `speak` go. After a pick it posts `L10n.DesignSystem.completionInserted(name: option.label)` itself, the key moved from `SourceTypes.Formats`. The kit count replaces the format list's opening sentence (user, 2026-12-06). | Working rule (Batch 10): no call-site opt-in | Keeping `announce` for the format list — a second speech mechanism |
| D-11 | The posts reaching VoiceOver, D-3's coalescing and D-9's landing are checked by hand; the rules, the three speech builders and the text area's sequence are unit tests. | A post has no observable result in tests, and the landing sits in `@State` | A hosted test typing into the field — `TextField` input is not drivable in the unit suite |

**Rules this plan bends.** None.

## 6. Design

### Codebase fit

| New *(this PR adds)* | Kind | Closest existing | Why not reuse or extend it |
| --- | --- | --- | --- |
| `PVPopupListSpeech` *(new)*, `Row` *(new)*, `utterance(from:to:)` *(new)* | type | `PVTextAreaCompletion.Announcement` | Replaces it with list state every caller can build |
| `pvAnnounce(changesOf:priority:utterance:)` *(new)* | modifier | `pvAnnounce(_:trigger:priority:)` | Extends the announce file; D-3 |
| `PVComboBoxOption.spokenLabel` *(new)* | property | `PVComboBoxOption.label` | Extends the option every list row already uses |
| `PVComboBox.emptyText` *(new)* | property | `PVComboBox.empty` | Replaces it |
| `OmnibarResultsModel.speech(orders:)` *(new)*, `PVComboBox.speech` *(new, private)*, `PVTextAreaCompletionSession.speech` *(new)* | builders | `OmnibarResultsModel.highlightedHit` | Each list's owner builds its speech beside its highlight |
| `L10n.DesignSystem.popupListResultCount(count:)` *(new)* | key | `recordLinksGroupAccessibility(count:)` (plural shape) | No count string exists |
| `L10n.DesignSystem.completionInserted(name:)` *(new key name)* | key | `L10n.SourceTypes.Formats.completionInserted(name:)` | Moves it: the kit posts it now |

**Builds on.** `AccessibilityAnnouncement.post`, `pvAnnounceSuppressed` (the new modifier keeps the guard the other two have), `PVPopupListHighlight`, `PVPopupListLineKind`, `spokenJoin`, `selectOptionPosition`.

**Deletes.** `pvPopupList`'s `optionCount:` parameter and its three arguments; `PVComboBox`'s `Empty` generic and `empty` closure; `PVTextAreaCompletion.Announcement`, `.announce` and its init parameter; `PVTextAreaCompletionSession.speak` and its four calls; `SourceTypeFormatsSection`'s `announce:` closure; `L10n.SourceTypes.Formats.completionOpened(count:)`, `completionOpenedEmpty`, `completionInserted(name:)` and their three `Localizable.xcstrings` entries (`completionHighlighted` stays: `spokenLabel(of:)` uses it); the private `option` helpers in `PVPopupListTests.swift` and `PVComboBoxTests.swift` (tests call `PVComboBoxOption(value:label:…)`); the `announced:` parameter of `PVTextAreaCompletionTests.completion(…)`.

**Next adds.** A fourth popup list supplies a speech by signature. S18-36's field errors can use `pvAnnounce(changesOf:)`.

### Reach

| New path or state | Destination | Checked |
| --- | --- | --- |
| A remote box with a highlighted row after results arrive | `PVComboBox.handleKey` Return and Tab | `returnAction` commits `activeIndex` as for a typed local query; Tab as today |
| A post on every highlight move, pointer hover included | VoiceOver | Hover moves the same highlight; a sighted VoiceOver user hears what they point at |

### Scale

At the map's Scale the omnibar holds at most `search.DefaultHitLimit` (50) hits; the longest local pool is the Metadata vocabulary in the assign-field box. Each render builds the row id array the card already builds and compares it once: O(rows). At most one post per main-queue turn. A 2,000-word omnibar query is spoken whole in its no-match line, as the line is drawn; VoiceOver's stop key cuts it.

### Edges

- **Assumptions.** Row ids are unique per list (hit ids, option values, placeholder ids). The omnibar and a remote box keep stale rows while loading; D-4 holds the count until they land. A highlight moved while loading over stale rows is not spoken until loading ends (accepted).
- **Neighbors.** Same ids after a completed search land again: the count speaks once per search. A list that narrows from rows to none speaks its empty line once; keys that keep it empty say nothing, even as a drawn line with the query changes (AC-2.4, AC-4.2). A browse list speaks its count only. The text area lands its first row on every edit, so it now speaks the count on each edit that changes its rows; one that keeps them speaks a changed highlight only.
- **Removed inputs.** Closing sets the announced value to nil; reopening is a landing. A failed omnibar search clears its hits and has a nil empty line.
- **Real data / Untrusted size.** None — no data-driven rule; hits are capped in Go.

### Schema

None — no catalog change.

### Go core

None — Swift only.

### FFI

None —

### macOS

| Building block | Component | Home | Notes |
| --- | --- | --- | --- |
| Speech state and rules | `PVPopupListSpeech` | `PVPopupList.swift`, beside `PVPopupListLineKind` | D-1, D-4, D-5 |
| Announce a value's changes | `pvAnnounce(changesOf:)` | `PVAnnounce.swift` | D-3; a private reference-type holder in `@State` keeps the last spoken value and the scheduled flag |
| Popup list | `pvPopupList(…speech:…)` | `PVPopupList.swift` | D-2 |
| Combo box | `PVComboBox<Row>` | `PVComboBox.swift` | `speech` from `visibleOptions`, `highlight`, `isLoading`, `emptyText(highlightQuery)` when no rows; D-8, D-9 |
| Text area | `PVTextAreaCompletionSession.speech` | `PVTextArea.swift` | Rows `options`, highlight `currentIndex`, `isLoading: false`, empty line `completion.emptyLabel(context.query)`; closed or no context → the list is not presented |
| Omnibar | `OmnibarResultsModel.speech(orders:)` | `OmnibarResultsModel.swift` | Rows `search.hits`, row label `accessibilityLabel(for:orders:)`, `isLoading` `search.isLoading`, D-6; the host adds `@Environment(WorkspaceSession.self)` and passes `session.nameFormat` |

```swift
/// What a popup list shows, for VoiceOver. Its owner builds one per render.
struct PVPopupListSpeech: Equatable {
    struct Row: Equatable {
        let index: Int     // 0-based
        let label: String  // the row's spokenLabel
    }
    var rowIDs: [String]
    var highlighted: Row?
    var isLoading: Bool
    /// The line drawn in place of rows; nil when it says nothing or speaks itself.
    var emptyLine: String?

    /// What to say going from `old` (nil: the list was closed) to `new`, or nil.
    static func utterance(from old: PVPopupListSpeech?, to new: PVPopupListSpeech) -> String?
}

extension View {
    /// Speaks what `utterance` returns for each change of `value`, at most once per main-queue turn,
    /// from the value it last spoke from. Nil `value` is recorded and says nothing.
    func pvAnnounce<V: Equatable>(
        changesOf value: V?,
        priority: NSAccessibilityPriorityLevel = .medium,
        utterance: @escaping (V?, V) -> String?
    ) -> some View
}
```

### Strings

- *(new)* `L10n.DesignSystem.popupListResultCount(count:)`, key `designSystem.popupList.resultCount`, default `%#@results@`; plural substitution `results` (`argNum` 1, `lld`): one "%arg result", other "%arg results"; comment "Spoken when a popup list's results land; argument is the number of rows". Shape as `conclusions.recordLinks.groupAccessibility`.
- *(moved)* `L10n.DesignSystem.completionInserted(name:)`, key `designSystem.textArea.completionInserted`, "%@ inserted", comment "Spoken after a completion row is put in the text; the argument is its name".
- Comment only: `designSystem.select.optionPosition` → "VoiceOver position of the highlighted option in a PVSelect or a popup list; arguments are 1-based index and count".
- Removed: `sourceTypes.formats.completion.opened`, `.openedEmpty`, `.inserted`.

All in `macos/App/Platform/L10n.swift` and `macos/App/Resources/Localizable.xcstrings`.

## 7. Steps

**STEP-1 — The speech rules and copy**
Files: `PVPopupList.swift`, `PVAnnounce.swift`, `L10n.swift`, `Localizable.xcstrings`, `PVPopupListTests.swift`. Skill: `add-localized-string`, `add-swift-test`.
Do: `PVPopupListSpeech` (D-1, D-4, D-5); `pvAnnounce(changesOf:)` (D-3); the new count key and the widened comment (§6 Strings); T-1.
Check: `scripts/check-pr.sh` passes (`L10nPluralTests` covers the new plural).

**STEP-2 — The popup list announces; the option has a spoken label**
Files: `PVPopupList.swift`, `PVComboBox.swift`, `OmnibarResultsHost.swift`, `PVTextArea.swift`.
Do: D-2 (`speech:` in, `optionCount:` out; each caller passes a speech, `PVTextArea` and the omnibar host a placeholder built from their rows with no highlight until STEP-4 and STEP-5); D-7's `spokenLabel` with its default.
Check: `scripts/check-pr.sh` passes; `rg -n "optionCount:" macos/App` finds nothing.

**STEP-3 — The combo box speaks, draws its empty text and lands remote results**
Files: `PVComboBox.swift`, `PromoteView.swift`. Skill: `add-ui-component`.
Do: the combo box's speech; D-8 across the memberwise init and its three extension inits; D-9; Promote passes `emptyText` and options with `spokenLabel`; T-2.
Check: `scripts/check-pr.sh` passes; `git diff --stat main -- macos/App/Features/CitationComposer` is empty.

**STEP-4 — The text area speaks through the kit**
Files: `PVTextArea.swift`, `SourceTypeFormatsSection.swift`, `SourceTypeFormatsModel.swift`, `L10n.swift`, `Localizable.xcstrings`, `PVTextAreaCompletionTests.swift`.
Do: D-10; `completionOptions` sets `spokenLabel` (D-7); the moved and removed keys (§6 Strings); T-3.
Check: `scripts/check-pr.sh` passes; `rg -n "announce:|Announcement|completionOpened" macos/App/DesignSystem/Components/TextArea macos/App/Features/SourceTypes` finds nothing.

**STEP-5 — The omnibar builds its speech**
Files: `OmnibarResultsModel.swift`, `OmnibarResultsHost.swift`, `OmnibarResultsModelTests.swift`.
Do: `speech(orders:)` per D-6; the host passes it with `session.nameFormat`; T-4.
Check: `scripts/check-pr.sh` passes.

**STEP-6 — The test option helpers go**
Files: `PVComboBoxTests.swift`, `PVPopupListTests.swift`.
Do: the two private `option` helpers go; each call becomes `PVComboBoxOption(value:label:subtext:isDisabled:)`.
Check: `rg -n "func option\(" macos/ProvenenciaTests` finds nothing; `scripts/check-pr.sh` passes.

**STEP-7 — Docs and version**
Files: `macos/App/DesignSystem/README.md` (Popup, TextArea, ComboBox, Announce rows, "The combo box subset"), `.agents/skills/add-ui-component/SKILL.md` (the "Kit components announce themselves" line), `docs/deployment-plan/spike-18/deployment-plan.md` (map row; the S18-35 scope entry's last sentence becomes "The tests' two private `option` helpers go."), `docs/deployment-plan/spike-18/completed.md`, `VERSION`, `core/version.go`, `MARKETING_VERSION` in `macos/Provenencia.xcodeproj/project.pbxproj`, this plan.
Do: Popup row: a popup list speaks its count or drawn empty line when results land and its highlighted row's `spokenLabel` with position, from the `PVPopupListSpeech` each caller passes. ComboBox row: the empty line is `emptyText`, drawn and spoken; a remote box lands on its first hit when results arrive. TextArea row: no `announce`. Announce row: `pvAnnounce(changesOf:)`. The skill line adds "a popup list speaks its results and highlighted row". Patch bump from the `VERSION` on `main` at the time (0.72.2 → 0.72.3 at the planning base). Then the Definition of done.
Check: `scripts/check-pr.sh` prints `check-pr: PASS`.

Commits: one per behavior; the subject is one full imperative sentence ending in a period ("Speak a popup list's results and highlighted row to VoiceOver.", "Land a remote combo box on its first hit when results arrive.").

## 8. Tests

| ID | Layer | File · test | Case: input → expected | Covers |
| --- | --- | --- | --- | --- |
| T-1 | Swift | `PVPopupListTests.swift` `PVPopupListSpeechTests` *(new suite)*, one parameterized `utterance` test over (old, new) → text | nil → rows a,b,c, row 0 "A" → `spokenJoin([count 3, "A", "1 of 3"])`; same ids, row 1 "B" → "B, 2 of 3"; same ids and row → nil; same ids, row → nil highlight → nil; nil → rows a,b,c, no row → count 3 alone; rows → `isLoading` → nil; loading → same ids not loading → count again; rows → no rows, line "No match" → "No match"; no rows → no rows, line changed → nil; nil → no rows, line nil → nil | AC-1.1, AC-1.2, AC-1.5, AC-2.1, AC-2.2, AC-2.3, AC-2.4, D-4, D-5 |
| T-2 | Swift | `PVComboBoxTests` `optionSpokenLabelDefaultsToLabel` *(new)* | `PVComboBoxOption(value: "a", label: "A").spokenLabel == "A"`; with `spokenLabel: "A, person"` → that | D-7 |
| T-3 | Swift | `PVTextAreaCompletionTests` `narrowingAnOpenListToNoRowsSpeaksTheEmptyLineOnce` (renamed from `…AnnouncesTheEmptyListOnce`) | `{a` → `session.speech` has 1 row, row 0; `z` → no rows, line "No match", `utterance` from the previous → "No match"; `z` again → `utterance` → nil | AC-4.1, AC-4.2, D-10 |
| T-4 | Swift | `OmnibarResultsModelTests` `speechFollowsTheHitsAndHighlight` *(new)* | `landed()` → ids a,b,c, row 0 labelled `accessibilityLabel(for: hit a)`; ↓ → row 1; a no-match search → `emptyLine == omnibarNoMatchesTitle(query:)`; a failed search (`searchCatalogError`) → no rows, `emptyLine == nil`; `search.isLoading = true` → `isLoading` | AC-1.1, AC-1.2, AC-1.3, AC-1.4, AC-1.5, D-6 |

AC-2.5, AC-2.6, AC-3.1, AC-3.2, AC-4.3 and every post reaching VoiceOver are the manual check (D-11). Must stay green: everything `scripts/check-pr.sh` runs; most at risk, `PVTextAreaCompletionTests`, `OmnibarResultsModelTests`, `PVComboBoxTests`, `SourceTypeFormatsModelTests`, `L10nPluralTests`.

## 9. Definition of done

```
- [ ] Every AC in §2 is true: test name or manual check line for each
- [ ] Every T-# in §8 exists and passes
- [ ] scripts/check-pr.sh prints check-pr: PASS (gofmt, go vet, go test, Xcode tests with no Swift warning, catalog and plan-doc checks)
- [ ] No Out line was implemented; no code outside §4 / §6 was refactored
- [ ] No file under macos/App/Features/CitationComposer changed (git diff --stat main)
- [ ] New user-facing copy is in L10n + Localizable.xcstrings; no stale strings left
- [ ] Sweep: `optionCount:`, `PVTextAreaCompletion.Announcement`, `announce:` on a completion, `completionOpened`, `completionOpenedEmpty`, `Formats.completionInserted`, `empty:` on a PVComboBox and the private `option(` helpers rg'd across macos/, `.agents/`, `.cursor/rules/`, `docs/*.md` and the kit README with no stale hit; `scripts/check-guidance-names.py` passes (check-pr runs it)
- [ ] Every row of **Rules this plan bends** has the user's answer, and its rule is updated — none
- [ ] UI matches the brief inventory; no new kit primitive unless the brief marks it New — not gated
- [ ] Version bump: patch (VERSION, core/version.go, MARKETING_VERSION together), STEP-7
- [ ] This plan: Status → Landed in #N (date); a Landed note lists every difference from the plan
- [ ] deployment-plan.md: map row status; completed.md: one short paragraph of what shipped
- [ ] Brief moved to design/archive/ and design/README.md updated (if gated) — not gated
- [ ] Domain doc updated if a rule in docs/*.md changed: none; the kit README and add-ui-component per STEP-7
- [ ] PR description: what shipped, AC evidence, deviations, manual check
```

## 10. Manual check

With VoiceOver on (⌘F5), on a project with Sources named Ilminster:

1. ⌘K, type `Ilminster`: the count, the first hit and "1 of N" are spoken once; ↓ twice speaks each hit and its position; hold ↓ for a second and release: speech stops within about a second (AC-1.1, AC-1.2, AC-1.5).
2. Type `zzqx`: "No matches for “zzqx”." once (AC-1.3).
3. A Source type's page, the suggested fields' assign box: click it (the count), type `pub` (count, first option, its position), ↓ (next option and its position), type `zz` then `z` ("No field in the vocabulary matches that — add it in Metadata first" once) (AC-2.1, AC-2.2, AC-2.3, AC-2.4).
4. Promote, open a row's record search, type `S`: the hint line is spoken; type `mith`: the first hit is highlighted and spoken once with the count and its full search label; Return picks it (AC-2.5, AC-2.6, AC-3.1). Reopen, type then delete to empty: nothing highlighted (AC-3.2).
5. The same Source type's citation format: type `{`: count, first row and "1 of N"; type `zz`, then `z`: the empty line once; Return on a row: "<name> inserted" (AC-4.1, AC-4.2, AC-4.3).

## 11. Risks and stop conditions

| Risk | Mitigation |
| --- | --- |
| A medium post queues behind the previous one on held ↓ | Manual step 1 checks it |
| The text area speaks the count on each edit that changes its rows | D-4; manual step 5 |

**Stop and report if:**

- Manual step 1's held ↓ leaves VoiceOver speaking more than about a second after release (D-3's priority is wrong).
- Manual step 4 speaks twice when results arrive, or names a row other than the first (D-3's coalescing does not cover the landing).
- A `pvPopupList` caller other than the three in §4, or a `PVComboBox(… empty:)` caller other than Promote, exists at the base.
- `OmnibarResultsHost` has no `WorkspaceSession` in its environment (the toolbar is outside the workspace session).
- Re-landing on new options (D-9) moves the highlight while the researcher arrows through rows already in.

## 12. Open questions

None.

## 13. PR

**Title:** S18-35 — The highlighted option is spoken in Find and combo boxes
**Body:** objective in one sentence; what shipped against US-1 to US-4; AC evidence; deviations from the plan; manual check; `Plan: docs/deployment-plan/spike-18/prs/S18-35-highlighted-option-spoken.md`.
