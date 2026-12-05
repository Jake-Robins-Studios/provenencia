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
**Planned:** 2026-12-05 against `main` @ `8286827`
**Review:** — (not reviewed yet)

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

With VoiceOver on, the omnibar and every combo box speak what their popup list shows: the number of results or the empty line when results land, and the highlighted row's label with its position when the highlight moves. Focus stays in the field and the list's window never becomes key, so today nothing is spoken (audit M25). The kit's popup list speaks once for every caller. A remote combo box (Promote's record picker) also lands on its first hit when its results arrive, as the omnibar does, so Return takes it and there is a row to speak.

**Why now.** Batch 10's dogfood bar: "↓ in Find speaks each highlighted hit and its position".

**What stays.** Nothing drawn changes, except that a remote combo box draws its first hit highlighted after results arrive. `PVTextArea`'s completion list keeps its own announcements (`PVTextAreaCompletion.announce`). A failed omnibar search is spoken by its danger callout, as since S18-34. Keys, Return, Escape and the local combo box's landing are unchanged.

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
| AC-2.4 | Then type `pubz` (no option matches), then `pubzz` | The combo box's `emptyLabel` is spoken once, not again on the second key |
| AC-2.5 | Promote's record picker, a search that fails | The failure message the list shows is spoken |

**US-3.** As a researcher, when Promote's record picker returns results, the first is highlighted and Return takes it.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-3.1 | Promote, open a row's record search, type `Smith`; hits arrive | The first hit is highlighted; Return picks it |
| AC-3.2 | Clear the query back to empty text (the field shows its pick) | Nothing is highlighted (browse rule) |

## 3. Scope

| In | Covered by |
| --- | --- |
| The kit popup list speaks from a `PVPopupListSpeech` its caller builds | D-1, D-2, D-3, STEP-1, STEP-2, AC-1.1, AC-1.2, AC-1.3, AC-1.4, AC-1.5, AC-2.1, AC-2.2, AC-2.3, AC-2.4 |
| The count, the empty line and the highlighted row's label with its position | D-4, D-5, D-6, STEP-1, AC-1.1, AC-1.3, AC-2.4 |
| `PVComboBox` builds its speech; the general init takes the spoken empty line | D-5, D-7, STEP-2, AC-2.1, AC-2.2, AC-2.3, AC-2.4, AC-2.5 |
| The omnibar builds its speech from its hits | D-6, STEP-3, AC-1.1, AC-1.2, AC-1.3, AC-1.4, AC-1.5 |
| A remote combo box lands on its first hit when its options change | D-8, STEP-2, AC-3.1, AC-3.2 |
| `PVPopupListTests` uses the shared `PVComboBoxOption.fixture` | D-9, STEP-4 |
| The kit README and `add-ui-component` say the popup list speaks | STEP-5 |

| Out | Home |
| --- | --- |
| Reopening the omnibar's results with ↓ after Escape | not planned (dropped in the map) |
| Moving `PVTextArea`'s completion speech onto `PVPopupListSpeech` (its "inserted" line and caller-built row labels need a wider type) | a note in [the kit-layering idea file](../../../ideas/kit-layering.md), written in STEP-5 |
| A remote combo box's spoken label richer than `PVComboBoxOption.label` (Promote's rows draw a full search hit) | not planned |
| Any edit under `macos/App/Features/CitationComposer/` | the composer redesign (spike-wide rule "The Citation composer is frozen"); its combo boxes speak through the kit with no edit |

## 4. Current state

| Area | Where | Today |
| --- | --- | --- |
| Popup list | `macos/App/DesignSystem/Components/PopupList/PVPopupList.swift` `View.pvPopupList(isPresented:isMeasured:maxHeight:contentHeight:optionCount:width:alignment:anchorRect:content:)` | Presents the window; says nothing to VoiceOver |
| Highlight | same file, `PVPopupListHighlight` (`land`, `move`, `hover`, `current(count:)`) | The one highlight; no speech |
| Combo box | `macos/App/DesignSystem/Components/ComboBox/PVComboBox.swift` `PVComboBox` (`typedText`, `open()`, `resetActiveRow()`, `rowsStack`, the three inits) | Silent. `typedText`'s setter calls `resetActiveRow()` and then `onQueryChange`, so a remote box lands on the stale options and nothing re-lands when the caller's results arrive |
| Remote caller | `macos/App/Features/Promote/PromoteView.swift` the record search `PVComboBox(…)` (line 487) and `emptyLine(_:)` (line 525) | The only caller of the general init and of `onQueryChange`; its empty line is the failure message, the hint, or "No people match “…”" |
| Omnibar model | `macos/App/Features/Workspace/OmnibarResultsModel.swift` `OmnibarResultsModel` (`highlight`, `landHighlight()`) | Lands on the first hit when results arrive; silent |
| Omnibar view | `macos/App/Features/Workspace/OmnibarResultsHost.swift` `OmnibarResultsHost` | Draws hits through `CatalogSearchHitRow`; `.failed` draws a danger `PVCallout`, which speaks |
| Hit label | `macos/App/Features/Catalog/Search/CatalogSearchHitPresentation.swift` `accessibilityLabel(for:orders:)` | The spoken label each hit row already carries |
| Search state | `macos/App/Features/Catalog/Search/CatalogSearchModel.swift` `line`, `isLoading`, `hits`, `trimmedQuery` | Keeps hits on screen while the next search runs |
| Text area list | `macos/App/DesignSystem/Components/TextArea/PVTextArea.swift` the `.pvPopupList(…)` call (line 210), `PVTextAreaCompletionSession.speak` | The third caller; speaks through its own `announce` closure |
| Post | `macos/App/Platform/AccessibilityAnnouncement.swift` `post(_:priority:)` | The one post |
| Copy | `macos/App/Platform/L10n.swift` `L10n.DesignSystem.selectOptionPosition(current:count:)`, `spokenJoin(_:)`, `L10n.Workspace.omnibarNoMatchesTitle(query:)` | "%1$lld of %2$lld", commented as PVSelect's; no result count string |
| Tests | `macos/ProvenenciaTests/PVPopupListTests.swift` `PVPopupListHighlightTests` (private `option` helper); `PVComboBoxTests.swift` (private `option` helper); `OmnibarResultsModelTests.swift` `landed(query:)`, `resultsLandOnTheFirstHit` | Two copies of `option`; no speech test |

**Precedent.** `PVTextAreaCompletionSession.evaluate` and `move` (`PVTextArea.swift`) already speak a popup list: the count when it opens, the highlighted row on a move, the empty line once when an open list narrows to nothing. This PR gives the same rules a kit home for the two callers that have none. `PVSelect`'s `PVSelectPositionContent` is where the "1 of 3" copy comes from. Fixture shape: `CatalogSearchHit.fixture(…)` in `macos/ProvenenciaTests/CatalogSearchHitFixture.swift`.

## 5. Decisions

| ID | Decision | Why | Rejected |
| --- | --- | --- | --- |
| D-1 | A value type `PVPopupListSpeech` *(new)* in `PVPopupList.swift` describes what the list shows; a pure `static func utterance(from: PVPopupListSpeech?, to: PVPopupListSpeech) -> String?` decides what to say. | One rule for every caller, testable without a view (README "pure parts") | Posting from each caller — the per-site opt-in the working rule removes |
| D-2 | `pvPopupList` takes a required `speech: PVPopupListSpeech?` parameter (no default). It speaks only while the window is up (`isPresented && isMeasured`), comparing the previous shown speech with the new one; closed is nil. `PVTextArea` passes `nil`. | A new caller cannot forget it; speech follows what is drawn | A defaulted parameter — a silent new caller |
| D-3 | The post goes through `AccessibilityAnnouncement.post` at `.medium`, from a private modifier that reads `pvAnnounceSuppressed` as `PVAnnounceModifier` does. | Matches the text area's posts; a list row is a result, not a failure | `pvAnnounce(_:trigger:)` — it cannot see the previous value; `.high` — cannot be interrupted, so held ↓ queues |
| D-4 | The rules, in order: no speech while `isLoading`. A **landing** is the list opening, its row ids changing, or loading ending: it speaks the empty line when there are no rows (nothing when that line is nil), else the count, joined with the highlighted row and position when one is highlighted. Otherwise a changed highlighted row speaks its label and position. Otherwise nothing. | The text area precedent's three cases; "results land" in the working rule | Speaking the count on every keystroke even when the rows are the same — chatter |
| D-5 | Copy: the count is a new plural kit string `L10n.DesignSystem.popupListResultCount(count:)`; the position reuses `selectOptionPosition(current:count:)`, whose comment widens to the popup list; parts join through `L10n.DesignSystem.spokenJoin(_:)`. | Reuse the existing position and join copy | A popup-list copy of "%lld of %lld" — two keys for one phrase |
| D-6 | The spoken empty line is the line the list draws: the omnibar's `omnibarNoMatchesTitle(query:)` (not its hint); nil for `.failed` (its callout speaks) and `.searching`. | VoiceOver hears what is shown; a failure is never "no matches" | A generic kit "No matches" — wrong for Promote's failure and hint lines |
| D-7 | `PVComboBox` gains `emptySpoken: (String) -> String?`, given the typed query as `empty` is. The `emptyLabel` inits set it to the label's string; the general init takes it as a required argument. Promote passes `{ _ in emptyLine(search) }`. A row's spoken label is `PVComboBoxOption.label`. | The kit cannot read text out of a caller's empty view | Reading the view's accessibility text — not possible in SwiftUI |
| D-8 | A remote `PVComboBox` calls `resetActiveRow()` when the ids of `options` change while it is open. A local box is unchanged. | The map's scope; the omnibar's `landHighlight()` shape; `resetActiveRow` already keeps the browse rule | Re-landing a local box on a pool change — moves a highlight the researcher chose |
| D-9 | The two test `option` helpers become one `PVComboBoxOption.fixture(_:_:subtext:disabled:)` in `macos/ProvenenciaTests/PVComboBoxOptionFixture.swift` *(new)*. | `add-swift-test`: one fixture, no copies; `CatalogSearchHit.fixture` shape | Making `PVComboBoxTests`' helper internal — a fixture inside a suite |
| D-10 | The remote landing (D-8) and the posts reaching VoiceOver are checked by hand; the rules (D-4), the omnibar's speech (D-6) and the copy are unit tests. | The landing lives in `PVComboBox`'s `@State`, and a post has no observable result in tests | A hosted test typing into the field — `TextField` input is not drivable in the unit suite |

**Rules this plan bends.** None.

## 6. Design

### Codebase fit

| New *(this PR adds)* | Kind | Closest existing | Why not reuse or extend it |
| --- | --- | --- | --- |
| `PVPopupListSpeech` *(new)*, with `Row` *(new)* and `utterance(from:to:)` *(new)* | type | `PVTextAreaCompletion.Announcement` | Events from a caller-built closure; this is the kit's own state, which the two silent callers lack |
| `PVPopupListSpeaker` *(new, private)* | modifier | `PVAnnounceModifier` / `PVTriggeredAnnounceModifier` | Both lack the previous value D-4 compares |
| `speech:` on `pvPopupList` *(new)* | parameter | — | Extends the one popup list |
| `PVComboBox.emptySpoken` *(new)* | property | `PVComboBox.empty` | `empty` is a view; this is its text |
| `OmnibarResultsModel.speech(orders:)` *(new)* | func | `OmnibarResultsModel.highlightedHit` | Extends the model that owns the highlight |
| `L10n.DesignSystem.popupListResultCount(count:)` *(new)* | key | `selectOptionPosition`, `recordLinksGroupAccessibility` (plural shape) | No count string exists |
| `PVComboBoxOption.fixture(…)` *(new)* | test helper | the two private `option` helpers | Replaces both |

**Builds on.** `AccessibilityAnnouncement.post`, `pvAnnounceSuppressed`, `PVPopupListHighlight`, `spokenJoin`, `selectOptionPosition`; the text area's speech rules; the omnibar's landing.

**Deletes.** The private `option(_:_:disabled:)` in `PVPopupListTests.swift` and `option(_:_:subtext:disabled:)` in `PVComboBoxTests.swift`.

**Next adds.** `PVTextArea`'s completion moves onto `PVPopupListSpeech` (the idea note). Any new popup list caller supplies a speech by signature.

### Reach

| New path or state | Destination | Checked |
| --- | --- | --- |
| A remote box with a highlighted row after results arrive | `PVComboBox.handleKey` Return and Tab | `returnAction` commits `activeIndex`, as for a typed local query; Tab commits it as today |
| A post on every highlight move, pointer hover included | VoiceOver | Hover moves the same highlight; sighted VoiceOver users hear what they point at |

### Scale

At the map's Scale, the omnibar holds at most `search.DefaultHitLimit` (50) hits, and the longest local pool is the Metadata vocabulary in the assign-field box. Each render builds the row id array the card already builds (`PVPopupListCard.rowIDs`) and compares it once: O(rows). One post per landing or highlight change. A 2,000-word omnibar query is spoken whole in its no-match line, as VoiceOver reads the drawn line; VoiceOver's own stop key cuts it.

### Edges

- **Assumptions.** Row ids are unique per list (hit ids, option values), so id equality means the same rows. The omnibar and a remote box keep stale rows while loading; D-4's "no speech while loading" holds the count until the new rows land. A highlight that moves while loading with stale rows is not spoken until loading ends (accepted).
- **Neighbors.** Same ids land again after a search (loading ended): the count speaks again, once per completed search. A local list that narrows from rows to none speaks its empty line once; further keys that keep it empty say nothing (AC-2.4). A browse list (no typed query) speaks only its count on open. The text area list speaks as today.
- **Removed inputs.** Closing the list makes the shown speech nil; reopening is a landing. A failed omnibar search clears its hits and has a nil empty line, so the list is silent and the callout speaks.
- **Real data / Untrusted size.** None — no data-driven rule; the hit list is capped in Go.

### Schema

None — no catalog change.

### Go core

None — Swift only.

### FFI

None —

### macOS

| Building block | Component | Home | Notes |
| --- | --- | --- | --- |
| Speech state and rules | `PVPopupListSpeech` | `PVPopupList.swift`, beside `PVPopupListHighlight` | D-1, D-4 |
| Post | `PVPopupListSpeaker` | `PVPopupList.swift` | `.onChange(of: shown) { old, new in … }`, D-2, D-3 |
| Combo box | `PVComboBox` | `PVComboBox.swift` | `speech` computed from `visibleOptions`, `highlight`, `isLoading`, `emptySpoken(highlightQuery)`; `.onChange(of: options.map(\.id))` for D-8 |
| Omnibar | `OmnibarResultsModel`, `OmnibarResultsHost` | `Features/Workspace/` | Host reads `@Environment(WorkspaceSession.self)` for `nameFormat` and passes `results.speech(orders:)` |
| Text area | `PVTextArea` | `PVTextArea.swift` | `speech: nil` |

Sketch:

```swift
/// What a popup list shows, for VoiceOver. Its owner builds one per render.
struct PVPopupListSpeech: Equatable {
    struct Row: Equatable {
        let index: Int
        let label: String
    }
    /// The rows' ids, in order.
    var rowIDs: [String]
    /// The highlighted row, or nil.
    var highlighted: Row?
    /// True while a search runs.
    var isLoading: Bool
    /// What the line drawn in place of rows says; nil when it says nothing or speaks itself.
    var emptyLine: String?

    /// What to say on going from `old` (nil: the list was closed) to `new`, or nil.
    static func utterance(from old: PVPopupListSpeech?, to new: PVPopupListSpeech) -> String?
}
```

States: loading says nothing; empty speaks its line once per landing; a failure speaks through its own callout.

### Strings

L10n key *(new)*: `L10n.DesignSystem.popupListResultCount(count:)`, key `designSystem.popupList.resultCount`, `%#@results@` with one "%lld result", other "%lld results"; comment "Spoken when a popup list's results land; argument is the number of rows". Changed comment only: `designSystem.select.optionPosition` → "VoiceOver position of the highlighted option in a PVSelect or a popup list; arguments are 1-based index and count", in `L10n.swift` and `Localizable.xcstrings`.

## 7. Steps

**STEP-1 — The speech rules and the count copy**
Files: `PVPopupList.swift`, `L10n.swift`, `Localizable.xcstrings`, `PVPopupListTests.swift`. Skill: `add-localized-string`, `add-swift-test`.
Do: `PVPopupListSpeech` per the sketch and D-4, D-5; the new key and the widened comment (§6 Strings); T-1, T-2.
Check: `scripts/check-pr.sh` passes; `PVPopupListSpeechTests` and `L10nPluralTests` pass.

**STEP-2 — The popup list speaks; the combo box builds its speech and lands remote results**
Files: `PVPopupList.swift`, `PVComboBox.swift`, `PVTextArea.swift`, `PromoteView.swift`. Skill: `add-ui-component`.
Do: D-2, D-3 (`PVPopupListSpeaker` applied inside `pvPopupList`); D-7 (`emptySpoken` stored property, the three inits); D-8; `PVTextArea` passes `speech: nil`; Promote passes `emptySpoken`.
Check: `scripts/check-pr.sh` passes; `git diff --stat main -- macos/App/Features/CitationComposer` is empty.

**STEP-3 — The omnibar builds its speech**
Files: `OmnibarResultsModel.swift`, `OmnibarResultsHost.swift`, `OmnibarResultsModelTests.swift`.
Do: `speech(orders:)` per D-6: row ids from `search.hits`, `highlighted` from `highlight.current(count:)` with `CatalogSearchHitPresentation.accessibilityLabel(for:orders:)`, `isLoading` from `search.isLoading`, `emptyLine` from `search.line`; the host passes it with `session.nameFormat`; T-3.
Check: `scripts/check-pr.sh` passes.

**STEP-4 — One option fixture**
Files: `PVComboBoxOptionFixture.swift` *(new)*, `PVComboBoxTests.swift`, `PVPopupListTests.swift`.
Do: D-9; both suites call `.fixture(…)`; the two private helpers go.
Check: `rg -n "func option\(" macos/ProvenenciaTests` finds nothing; `scripts/check-pr.sh` passes.

**STEP-5 — Docs and version**
Files: `macos/App/DesignSystem/README.md` (Popup row, ComboBox row, "The combo box subset"), `.agents/skills/add-ui-component/SKILL.md` (the "Kit components announce themselves" line), `docs/ideas/kit-layering.md`, `VERSION`, `core/version.go`, `MARKETING_VERSION` in `macos/Provenencia.xcodeproj/project.pbxproj`, `completed.md`, `deployment-plan.md` (map row), this plan.
Do: Popup row: the popup list speaks the count or its empty line when results land and the highlighted row with its position, from the `PVPopupListSpeech` its caller passes (`PVTextArea` passes nil and speaks through `announce`). ComboBox row: a remote box lands on its first hit when its results arrive; the general init takes `emptySpoken`. The skill line adds "a popup list speaks its results and highlighted row". The idea note: "`PVTextArea`'s completion speaks through its own `announce`; move it onto `PVPopupListSpeech` once that type can carry an inserted line and a caller's row label (S18-35)". Patch bump from the `VERSION` on `main` at the time (0.72.2 → 0.72.3 at the planning base). Then the Definition of done.
Check: `scripts/check-pr.sh` prints `check-pr: PASS`.

Commits: one per behavior. The subject is one full imperative sentence ending in a period ("Speak the popup list's results and highlighted row to VoiceOver.", "Land a remote combo box on its first hit when results arrive.").

## 8. Tests

| ID | Layer | File · test | Case: input → expected | Covers |
| --- | --- | --- | --- | --- |
| T-1 | Swift | `PVPopupListTests.swift` `PVPopupListSpeechTests` *(new suite)*, one parameterized `utterance` test over (old, new) → text | nil → rows a,b,c, row 0 "A" → `spokenJoin([count 3, "A", "1 of 3"])`; same ids, row 1 "B" → "B, 2 of 3"; same ids and row → nil; nil → rows a,b,c, no row → count 3 only; rows → `isLoading` true → nil; loading → same ids not loading → count again; rows → no rows, line "No match" → that line; no rows → no rows, line changed → nil; no rows, line nil → nil | AC-1.1, AC-1.2, AC-1.5, AC-2.1, AC-2.2, AC-2.3, AC-2.4, D-4 |
| T-2 | Swift | `PVPopupListSpeechTests` `resultCountIsPlural` *(new)* | `popupListResultCount(count: 1)` contains "1 result" and not "results"; count 3 → "3 results" | D-5 |
| T-3 | Swift | `OmnibarResultsModelTests` `speechFollowsTheHitsAndHighlight` *(new)* | `landed()` → `speech(orders:)` has ids a,b,c and row 0 labelled `accessibilityLabel(for: hit a)`; ↓ → row 1; a no-match search → `emptyLine == omnibarNoMatchesTitle(query:)`; a failed search (`searchCatalogError`) → no rows, `emptyLine == nil`; `isLoading` true → `isLoading` | AC-1.1, AC-1.2, AC-1.3, AC-1.4, D-6 |

AC-2.5, AC-3.1 and AC-3.2 and the posts reaching VoiceOver are the manual check (D-10). Must stay green: everything `scripts/check-pr.sh` runs; most at risk, `OmnibarResultsModelTests`, `PVComboBoxTests`, `L10nPluralTests`.

## 9. Definition of done

```
- [ ] Every AC in §2 is true: test name or manual check line for each
- [ ] Every T-# in §8 exists and passes
- [ ] scripts/check-pr.sh prints check-pr: PASS (gofmt, go vet, go test, Xcode tests with no Swift warning, catalog and plan-doc checks)
- [ ] No Out line was implemented; no code outside §4 / §6 was refactored
- [ ] No file under macos/App/Features/CitationComposer changed (git diff --stat main)
- [ ] New user-facing copy is in L10n + Localizable.xcstrings; no stale strings left
- [ ] Sweep: the old private `option(` helpers rg'd in macos/ProvenenciaTests with no hit; `pvPopupList(` callers all pass `speech:`; `scripts/check-guidance-names.py` passes (check-pr runs it)
- [ ] Every row of **Rules this plan bends** has the user's answer, and its rule is updated — none
- [ ] UI matches the brief inventory; no new kit primitive unless the brief marks it New — not gated
- [ ] Version bump: patch (VERSION, core/version.go, MARKETING_VERSION together), STEP-5
- [ ] This plan: Status → Landed in #N (date); a Landed note lists every difference from the plan
- [ ] deployment-plan.md: map row status; completed.md: one short paragraph of what shipped
- [ ] Brief moved to design/archive/ and design/README.md updated (if gated) — not gated
- [ ] Domain doc updated if a rule in docs/*.md changed: none; the kit README, add-ui-component and the idea note per STEP-5
- [ ] PR description: what shipped, AC evidence, deviations, manual check
```

## 10. Manual check

With VoiceOver on (⌘F5), on a project with Sources named Ilminster:

1. ⌘K, type `Ilminster`: the count, the first hit and "1 of N" are spoken once; ↓ twice speaks each hit and its position; hold ↓ for a second and release: speech stops within about a second (AC-1.1, AC-1.2).
2. Type `zzqx`: "No matches for “zzqx”." once (AC-1.3).
3. On a Source type's page, the suggested fields' assign box: click it (count spoken), type `pub` (count, first option, "1 of N"), ↓ (next option and its position), type `zz` then `z` ("No field in the vocabulary matches that — add it in Metadata first" once) (AC-2.1, AC-2.2, AC-2.3, AC-2.4).
4. Promote, open a row's record search, type `Smith`: the first hit is highlighted and spoken with the count; Return picks it (AC-3.1). Reopen, type then delete to empty: nothing highlighted (AC-3.2).
5. A Source type's citation format: type `{`: the completion list speaks as before.

## 11. Risks and stop conditions

| Risk | Mitigation |
| --- | --- |
| Speech chatter while typing in a local box | D-4 speaks the count only when the rows change |
| A medium post queues behind the previous one on held ↓ | Manual step 1 checks it |

**Stop and report if:**

- Manual step 1's held ↓ leaves VoiceOver speaking more than about a second after release (D-3's priority is wrong).
- A `pvPopupList` caller other than the three in §4 exists at the base.
- A `PVComboBox` caller under `Features/CitationComposer/` uses the general init (D-7 would force an edit there).
- Re-landing on new options (D-8) moves the highlight while the researcher arrows through rows that are already in (an options change that is not new results).

## 12. Open questions

None.

## 13. PR

**Title:** S18-35 — The highlighted option is spoken in Find and combo boxes
**Body:** objective in one sentence; what shipped against US-1, US-2 and US-3; AC evidence; deviations from the plan; manual check; `Plan: docs/deployment-plan/spike-18/prs/S18-35-highlighted-option-spoken.md`.
