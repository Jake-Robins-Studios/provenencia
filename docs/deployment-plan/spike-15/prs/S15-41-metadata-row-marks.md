# S15-41 — A metadata row can be marked unknown or supplied

**Status:** Landed in [#1045](https://github.com/Jake-Robins-Studios/provenencia/pull/1045) (2026-11-30)
**Spike / slice:** Spike 15 · Slice 9 — Needed fields, unknown and supplied values
**Map row:** [`../deployment-plan.md`](../deployment-plan.md#pr-map)
**Brief:** [S15-D22](../design/archive/S15-D22-value-mark-control.md), board agreed 2026-11-30
**Board:** agreed 2026-11-30 (user). The [design system](https://claude.ai/artifact/7AZ8cscWF3f5Wz7gQ39cMe) holds `PVMenuButton` and `PVValueMarkMenu` (their READMEs and `.d.ts`); [Source Detail](https://claude.ai/artifact/443NPNYmGErAmxgV1fBsFK) draws page *Source page* section "S15-D22 · Unknown and supplied" (`d22-1a`, `d22-1b`, `d22-2` – `d22-8`), page *Artifacts* (`d22-9a`, `d22-9b`, `d22-10`, `d22-11`, `d22-12`, `d22-16a`, `d22-16b`) and page *Evidence graphs* (`d22-13a`, `d22-13b`, `d22-14`); [Citation Composer](https://claude.ai/artifact/3GSFQZjqdQjL8v2rpgMiDc) draws `D22-15`. The implementer opens the links; § 6 macOS says what they draw
**Depends on:** S15-37 (landed #879), S15-39 (landed [#1035](https://github.com/Jake-Robins-Studios/provenencia/pull/1035)), S15-56 (landed #982), S16-61 (landed [#886](https://github.com/Jake-Robins-Studios/provenencia/pull/886)), S16-76 (landed #1032), S15-D22
**Blocks:** S15-42
**Branch:** `s15-41-metadata-row-marks`
**Version bump:** minor, 0.57.0 (today's `VERSION`) → **0.58.0** (or the next minor after `main`'s `VERSION` when you rebase): a researcher can mark any metadata value unknown or supplied ([`docs/versioning.md`](../../../versioning.md))
**Skills to load:** [`add-ffi-handler`](../../../../.agents/skills/add-ffi-handler/SKILL.md), [`add-ui-component`](../../../../.agents/skills/add-ui-component/SKILL.md), [`add-localized-string`](../../../../.agents/skills/add-localized-string/SKILL.md), [`add-swift-test`](../../../../.agents/skills/add-swift-test/SKILL.md)
**Rules that bind:** `.cursor/rules/macos-client.mdc`, `.cursor/rules/swift-tests.mdc` (fixtures set `displayText`; Swift never computes it), `.cursor/rules/go-tests.mdc`
**Context:** working rules "A value can be marked unknown or supplied", "Boards flag needed fields; the engine decides the rows", "One metadata board", "A board shows what its owner inherits", "Return on a suggestion moves to the next suggestion" (its `MetadataBoardFocus`); [`evidence-explained-citation-map.md` § 6.10](../evidence-explained-citation-map.md); Spike 16 rule "Swift carries the marks it reads" and [`S16-76-drafts-carry-marks.md`](../../spike-16/prs/S16-76-drafts-carry-marks.md) (D-8: no settling in Swift)
**Planned:** 2026-11-29 against `main` @ `a5c38b7`; refreshed 2026-11-30 from the agreed board against `main` @ `34882bb` (S16-77 landed)
**Review:** [`S15-41-metadata-row-marks.review.md`](S15-41-metadata-row-marks.review.md) — Fits with changes — Ready with changes, two rounds (round 2 after the board, 2026-11-30); every blocker Fixed; nothing open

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

## Landed

- The row menu is `MetadataBoardRowMenu` with a static `items(accessibilityIdentifierPrefix:entry:shown:onChoose:onDismiss:)`; T-10 passes its own `onDismiss` closure, so it checks the item's presence, order and identifier and that it calls the closure, not `dismissSuggestion` itself.
- `PVContextMenuPanel.defaultWidth` is a static on a generic type, so `PVMenuButton` reads it as `PVContextMenuPanel<EmptyView>.defaultWidth`.
- `MetadataValueText(entry:)` draws an unknown value in italic only when it has no text of its own; a marked saved row hides its field label from VoiceOver, since the value speaks the field.
- The suggestion row's HStack aligns top (its label gains `topPadding: 6`) so the "Supplied when saved" caption under the input does not move the Save button and menu.
- The board moves focus after a write on the next main-queue turn, so the rebuilt control exists when it is focused.
- D-3's follow-ups live in the model: `rowOrder` (noted before a write) and `focusFieldID(after:in:)` name the field whose "⋯" takes focus (its own while it is on the board, else the next row, else the previous, else nil); nil focuses the new `MetadataBoardFocus.addField`, the form board's Add field button; on the page, whose Add field button is in the section header outside the board, it focuses that button through the board's `addFieldFocus` handle (user's manual-check round, 2026-11-30). `dismissSuggestion` returns whether the host took it.
- `MetadataBoardModel.write` is the one guarded write for `save`, `markUnknown` and the Supplied and Remove-mark choices (a refusal lands on the row); `clear` takes `savingFieldID` too. `add` keeps its own tail: the add row guards itself and answers its result to the row.
- `pvConfirm` gains an overload whose `tone` and identifier prefix are functions of the presented item; `MetadataBoardConfirmItem.Action` carries both.
- `MetadataDisplayText.spoken(field:entry:)` is the one spoken label of a marked own value; `MetadataValueText(entry:)` speaks it. A waiting Supplied is in the input's spoken hint (its caption is hidden from VoiceOver), and a mark write announces the row's new spoken value. `PVMenuButton` hangs its menu below the control's height, so a link trigger keeps the 22 pt anchor.

## 1. Objective

A researcher can mark any metadata value **Unknown** (the record does not give it) or **Supplied** (taken from elsewhere), on every board: the Source page, the Artifact sheet, the graph form and the Citation metadata sheet. An unknown value answers its field, so a needed field the record lacks stops being flagged, and it reads as the citation prints it ("n.p.", "unpaginated"); a supplied value reads "[Topeka]". The engine has stored, settled and printed both marks since S15-37 and S16-76; this PR gives them a control, and has the engine send a marked own value's printed form as it already sends an inherited one's.

**Why now.** Bar 11 of the spike: a book with no place of publication is flagged on every board (S15-39), with no way to say the record does not give it.

**What stays.** How the engine stores and settles marks, which rows a board holds and their order, the status dots and legend, the saved rows' edit, reorder and trash, the Add field row, the sheets' layouts.

## 2. User stories

**US-1.** As a researcher, when a record does not give a field, I mark it unknown on its board, so its citation prints "n.p." and the field is no longer flagged.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-1.1 | Source page of a Book Source, Place of publication empty and flagged; ⋯ → Mark unknown | One `set(fieldID: "publication_place", valueText: "", mark: .unknown)`; the row is a saved row reading "n.p." in italic; no status dot |
| AC-1.2 | The same row holds "Wichita"; ⋯ → Mark unknown | The confirm opens ("Mark Place of publication unknown?"); Keep value writes nothing; Mark unknown writes `set("", .unknown)` |
| AC-1.3 | An Artifact sheet (draft board), URL holds "https://x.test"; ⋯ → Mark unknown | No confirm; the draft holds URL with `valueText: ""`, `mark: .unknown`; the row reads "Unknown" in italic (URL has no unknown text) |
| AC-1.4 | An empty suggested row with "Topek" typed and not saved; ⋯ → Mark unknown | The typed text is dropped; one `set("", .unknown)`; nothing asks |
| AC-1.5 | An unknown row; ⋯ → Remove mark | One `clear(fieldID:)`, no confirm; the row is an empty suggestion with its dot back |
| AC-1.6 | A Kansas Reports Citation's metadata sheet; Page → Unknown | Page reads "unpaginated", no dot |
| AC-1.7 | An inherited row ("Calder County", From Source) on an Artifact sheet; ⋯ → Mark unknown | The draft holds the Artifact's own Jurisdiction, unknown; the row is a saved row with "Overrides Source: Calder County" |
| AC-1.8 | The Book Source page: Edition (used, empty) and Publisher (needed, empty) | Edition's menu ends in Dismiss suggestion, which writes one `dismissSuggestion(fieldID: "edition")`; Publisher's menu has no Dismiss suggestion; no row draws a ✕ |

**US-2.** As a researcher, when I took a value from elsewhere, I mark it supplied, so its citation prints it in square brackets.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-2.1 | Source page, Place of publication holds "Topeka"; ⋯ → Mark supplied | One `set("Topeka", .supplied)`; the row reads "[Topeka]" |
| AC-2.2 | A supplied row; ⋯ → Remove mark | One `set("Topeka", nil)`; the row reads "Topeka" |
| AC-2.3 | An empty suggested Publisher row; ⋯ → Mark supplied, type "Ashby Press", Save | Nothing is written until Save; the input has focus and "Supplied when saved" is under it; the menu's Mark supplied is disabled while it waits; Save writes `set("Ashby Press", .supplied)` |
| AC-2.4 | AC-2.3's wait; Escape, or ⋯ → Mark unknown | Escape drops the wait; Unknown writes `set("", .unknown)`; no Supplied is sent |
| AC-2.5 | An unknown row; ⋯ → Mark supplied | The row's inline edit opens, empty, with "Supplied when saved" under it; Save with "Topeka" writes `set("Topeka", .supplied)`; Cancel writes nothing and the row stays unknown |

**US-3.** As a researcher, a marked value reads the same wherever it is shown, and the board never shows a mark the engine would drop.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-3.1 | A draft board's unknown row is edited to "FamilySearch" and saved into the draft | Once the re-read answers, the row's mark is nil and it reads "FamilySearch"; the next draft sends no mark for it |
| AC-3.2 | The Source page's Artifact row whose Artifact holds URL unknown and Provider "Ancestry" supplied | Its details read URL "Unknown" (italic) and Provider "[Ancestry]" |
| AC-3.3 | VoiceOver on AC-1.1's row and AC-2.1's row | "Place of publication, unknown: n.p."; "Place of publication, supplied: [Topeka]"; the control reads "More for Place of publication" |
| AC-3.4 | A row's control, from the keyboard | Tab reaches it; Space opens the menu; ↓ Return chooses; after a choice that writes or fails, focus is on that field's control again, also when the row moved between the suggestions and the saved list |

## 3. Scope

| In | Covered by |
| --- | --- |
| VM-1: the "⋯" row menu on every row at rest (saved, empty, inherited), its items and enablement; Dismiss suggestion moves into it from the ✕ | STEP-7, STEP-9, D-1, D-2, AC-1.8, AC-3.4 |
| VM-2, VM-3: Unknown on a row with no text; over text, with the page's confirm | STEP-5, STEP-6, AC-1.1 – AC-1.4, AC-1.7 |
| VM-4, VM-5: how an unknown and a supplied value read | STEP-1, STEP-2, STEP-8, D-8, AC-1.1, AC-2.1 |
| VM-6: a Supplied that waits for text | STEP-5, STEP-9, D-4, AC-2.3 – AC-2.5 |
| VM-7: Remove mark | STEP-5, AC-1.5, AC-2.2 |
| VM-8: every board, the Citation's Page included | STEP-9, AC-1.6, manual check |
| VM-9: VoiceOver | STEP-8, STEP-9, AC-3.3 |
| VM-10: the Source page's Artifact and graph rows read marked values | STEP-8, AC-3.2 |
| VM-W1: nothing moves at Wide; state survives a resize | STEP-9, manual check |
| A draft row shows what the engine settles and derives (map scope S15-41 "Also") | STEP-3, D-7, AC-3.1 |
| A button that opens an action menu, as one kit piece | STEP-7, D-1 |

| Out | Home |
| --- | --- |
| The Source date's No date and Supplied, the header's flag | S15-42 |
| A field's unknown text in Swift, and editing it | S15-46 |
| A mark on the Add field row | not planned (brief § 2.2: an added value is a saved row, which has the control) |
| The control while a row is in edit | not planned (D-12) |
| The Copy Source sheet's board | S16-75 |
| The ⓘ, Return moving to the next suggestion | S15-73 |
| Any change to how marks are stored or settled | not planned (S16-76 owns it) |

## 4. Current state

| Area | Where | Today |
| --- | --- | --- |
| Board view | `macos/App/Features/MetadataBoard/MetadataBoardView.swift` `MetadataBoardView`, `savedRow`, `MetadataBoardSuggestionRow` (its own `@FocusState isFocused`, `.onExitCommand { draft = "" }`), `MetadataBoardInheritedRow`, `MetadataBoardTextEditor`, `MetadataValueText`, `MetadataBoardCaption`, `CatalogInheritedMetadataValue.shownText` | No row offers a mark. `MetadataValueText(entry:)` draws `entry.valueText`, so an unknown value draws an empty line and a supplied one no brackets. `onClear: (String) -> Void` is the board's one confirm hook |
| Inline edit | `macos/App/DesignSystem/Components/InlineEdit/PVInlineEdit.swift` | At rest it draws `restingTrailing`, in edit only `editingTrailing` (the board passes `EmptyView()`) |
| Board model | `macos/App/Features/MetadataBoard/MetadataBoardModel.swift` `drafts`, `syncDrafts`, `save`, `requestClear`, `clear`, `cancelEdit`, `resetDrafts`, `applySet`, `hasUnconfirmedInput` | `save` sends `entry.mark` and refuses empty text, so nothing writes an unknown value or changes a mark |
| Host protocol | `macos/App/Features/MetadataBoard/MetadataBoardHost.swift` `set(fieldID:valueText:mark:)`, `confirmsClear` | Already takes a mark (S16-76) |
| Draft host | `macos/App/Features/MetadataBoard/MetadataDraftHost.swift` `set`, `applySet`, `copyRequirements` | Stores the mark it is handed unsettled and blanks `openHref` for changed text; `copyRequirements` copies only `requirement` from the re-read |
| Page confirm | `macos/App/Features/MetadataBoard/MetadataBoardDialogs.swift` `MetadataBoardDeleteItem`, `MetadataBoardDialogs` (`pendingDelete`, `isClearing`, `askClear`, `confirmClear`); `macos/App/Features/Sources/SourcePageView.swift` its `.pvConfirm(item:)`; `macos/App/Features/Sources/SourcePageModel.swift` (`metadataDialogs.pendingDelete` in its idle check) | One confirm, for clear only |
| Board hosts | `macos/App/Features/Sources/SourcePageMetadataView.swift` (live: `requestClear` then `askClear`), `macos/App/Features/MetadataBoard/DraftMetadataBoardField.swift` (draft: clears at once), used by `ArtifactSheet.swift`, `SourceGraphFormDialog.swift`, `macos/App/Features/CitationComposer/CitationMetadataSheet.swift` | Each passes its own `onClear` |
| Read-only details | `macos/App/Features/Sources/MetadataDetailsColumn.swift` `MetadataDetailsColumn` | Draws `MetadataValueText(entry:)`; its spoken label is `"\(label), \(valueText)"` |
| Engine reading | `core/citationformat/render.go` `Display`; `core/database/sourcemetadata/annotation.go` `CitationValue`; `api/ffi/handlers/metadata.go` `inheritedProto` (sends `display_text`), `metadataEntryProto` (sends none for an own value) | The printed form of a marked value exists in Go and reaches Swift for an inherited value only |
| Wire | `api/proto/engine.proto` `MetadataWorkspaceEntry` (fields 1 – 13; 14 is free at `34882bb`), `InheritedMetadataValue.display_text`; `macos/App/Platform/GoStore.swift` `mapMetadataEntry`; `macos/App/Platform/GenealogyStore.swift` `CatalogMetadataEntry` | No display text for an own value |
| Menu trigger | `macos/App/Features/CitationComposer/CitationComposerViewerPane.swift` `clearMenuButton`, `toggleClearMenu`; `macos/App/DesignSystem/Components/ContextMenu/PVActionMenu.swift` `.pvActionMenu`, `pvRightClickMenu` (`PVRightClickMenuModifier` holds its own state) | The one button that opens an action menu hand-writes its state, toggle and anchor |
| Copy | `macos/App/Platform/L10n.swift` `L10n.Sources.metadataInheritedUnknown` ("Unknown"), `deleteMetadataConfirm*`, `deleteMetadataKeep` ("Keep value") | "Unknown" serves an inherited value only |
| Engine tests | `api/ffi/handlers/metadata_test.go` `TestMetadataValueMarks`, `TestMetadataDraftMarks` (through `UpdateArtifact`), `TestGetDraftMetadataBoard` | No test reads `GetDraftMetadataBoard`'s settled mark for a draft value, which D-7 relies on |
| Swift tests | `macos/ProvenenciaTests/MetadataBoardModelTests.swift` (`TestMetadataBoardHost`, its `setResult`; `saveSendsTheHeldMark`, `clearConfirmTargetsItsBoard`, `liveBoardAsksBeforeClearing`), `MetadataDraftHostTests.swift` (`draftCarriesEachRowsMark`, `writesReReadTheRequirements`), `MetadataRequirementMappingTests.swift`, `SourcePageModelTests.swift` (`metadataDialogs.confirmClear`, `pendingDelete`), `CatalogFixtures.swift` `catalogMetadataEntry` | Cover marks as carried, not chosen |

**Precedent.** `inheritedProto`'s `DisplayText` line is the engine half of D-8: copy it into `metadataEntryProto`. `PVRightClickMenuModifier` is the shape for `PVMenuButton` (it owns the menu state beside `.pvActionMenu`). The clear's request-then-confirm (`requestClear`, `askClear`, `confirmClear`) is the shape for the Unknown-over-text confirm. S15-39 (#1035) is the last change threaded through all three row kinds.

## 5. Decisions

| ID | Decision | Why | Rejected |
| --- | --- | --- | --- |
| D-1 | The board's row menu is `MetadataBoardRowMenu` *(new, board-private, internal so T-10 can read its items)*: an icon-only "⋯" `PVMenuButton` *(new kit component)* (the existing `PVSymbol.ellipsis`; SF Symbols has no `ellipsis.vertical`, so the board's vertical "⋮" is drawn horizontal — user, 2026-11-30), spoken "More for <field>", its menu on the button's trailing edge, whose items are the recipe `PVValueMarkMenu.items` followed by the board's Dismiss suggestion. `PVValueMarkMenu` *(new recipe)* builds only the mark items. `PVMenuButton` is a `PVButton` that opens an action menu below itself on a `menuEdge: HorizontalEdge`, and owns the menu's state; `clearMenuButton` moves onto it with `.leading`, and it and `PVHelpIcon` place their panels through one `PVContextMenuPlacement` function (board, 2026-11-30) | One mark choice for the board and S15-42 (rule "One control"); dismiss and S15-66's Move to Source are board row actions, so they live in the board's menu, not the recipe; one trigger and one edge placement in the kit | A segmented control (← → writes a mark per keypress on the Source page); `PVSelect` (a value field on 30 rows); `onDismiss` on the recipe; an `Align` enum beside `PVHelpIcon`'s `HorizontalEdge` |
| D-2 | The mark items are **Mark unknown** and **Mark supplied** on every row and **Remove mark** when the shown mark is not nil; the item for the shown mark is disabled, so a waiting Supplied disables Mark supplied. The board's menu adds **Dismiss suggestion** last when the row is `isDismissible` (user, 2026-11-29; board, 2026-11-30) | The user chose both always; the board folds the row's ✕ into the one menu | Offering only the mark that fits the row's text; a ✕ beside the menu |
| D-3 | `MetadataBoardModel` owns what a choice does, per § 6 macOS's table: `requestValueMark(_ mark: CatalogValueMark?, fieldID: String) async -> MetadataBoardValueMarkOutcome` (nil is Remove mark) and `markUnknown(fieldID:) async -> Bool`. Both answer `.unchanged` and write nothing while `savingFieldID` is set, and set it during their own write, as `save` does. The view acts on the outcome: `.confirm` → `onConfirm(.markUnknown, fieldID)`; `.wrote`, `.unchanged`, `.failed` → `focus = .valueMark(fieldID)`; `.waits` → `focus = .value(fieldID)` on an empty row (an inherited or unknown row's edit opens with its text area active). Dismiss suggestion notes the next suggested field id before the write and focuses its `.valueMark` after it; after the last, the previous suggestion's `.valueMark`, else the last saved row's (user, 2026-11-30, ship review UX-1c). A write that takes its row off the board (Remove mark on an extra field) focuses the next row's `.valueMark`, else the previous, else the Add field control; a failed dismiss keeps focus on its own `.valueMark`. After the page confirm, focus is restored by the sheet to the "⋯" that opened it, which stays on its row | The model owns every write and the clear's request-then-confirm | Writes in the view or the recipe; a Bool that hides which follow-up applies |
| D-4 | A Supplied waiting for text is `MetadataBoardModel.markDrafts: [String: CatalogValueMark]`, beside `drafts`; `save` sends `markDrafts[id] ?? entry.mark`. An entry goes when the field's text is saved (`applySet`), its edit ends (`cancelEdit`, `resetDrafts`), it is cleared or dismissed, Unknown or Remove mark is chosen, or Escape is pressed in the empty row; `syncDrafts` drops entries for fields no longer on the board. A wait alone is not unconfirmed input, so a sheet's Save drops it | The user chose "nothing until text is saved"; the mark rides the row's own Save, in the buffer that already holds what Save sends | Writing a supplied mark with no text (the engine drops it) |
| D-5 | Unknown over saved text on a host whose `confirmsClear` is true answers `.confirm`; on a draft host it writes at once. Text typed and not saved is dropped with no confirm, as Escape drops it. A failed write changes nothing but the failure the host shows: the typed flag and the wait stay | The trash's rule: a live write that removes text asks; a sheet's Cancel undoes a draft change | A confirm for unsaved typing |
| D-6 | The page's one metadata confirm covers both removals: `MetadataBoardConfirmItem` with an `action` (`.clear`, `.markUnknown`), and `MetadataBoardView` takes `onConfirm: (MetadataBoardConfirmItem.Action, _ fieldID: String) -> Void`, non-optional, in place of `onClear`. The board calls `requestClear` and `requestValueMark` itself and `onConfirm` when they answer that a confirm is needed, so `confirmsClear` is the one signal. `DraftMetadataBoardField` passes a closure that calls `assertionFailure`, as its host never confirms. The `.pvConfirm(item:)` call passes `tone:` and `accessibilityIdentifierPrefix:` from the pending item's action: `.clear` → `.danger`, `sources.page.metadata.delete`; `.markUnknown` → `PVConfirmTone.removesText` *(new)*, `sources.page.metadata.markUnknown`. `.removesText` is the danger chrome and Return-cancels of `.danger` without the trash glyph | One confirm per page; the board's confirm keeps the record, so no trash (`d22-5`), and a reflex Return keeps the text | A second confirm beside the clear's; an optional hook; `.irreversible` (Return would confirm a text loss); the trash glyph |
| D-7 | A draft row shows what the engine settles and derives: `MetadataDraftHost.copySettled` copies, from each current re-read, the requirement of every row, and the `mark`, `displayText` and `openHref` of every row that has a value in both (user, 2026-11-29). Swift never settles a mark or prints a value | The engine settles and prints every draft it reads (`ListDraftWorkspace` → `normalizeDraftTx`); S16-76 D-8 refused a Swift `Settle` | The board's save dropping Unknown when it sends text; an unknown row with no text edit |
| D-8 | A marked own value reads as the citation prints it, from the engine: `MetadataWorkspaceEntry.display_text` (field 14) is `citationformat.Display` of the value when it has a mark, else empty. One rule, `MetadataDisplayText.shown(displayText:valueText:mark:)`, serves own and inherited values: the display text when it is not empty; else "Unknown" for an unknown value with no text; else the value text. `MetadataValueText(entry:)` draws it, italic secondary for unknown. `MetadataDraftHost.applySet` blanks `displayText` beside `openHref`, so a changed draft row reads its own text until the re-read brings the engine's. A supplied value reads "[Topeka]" everywhere, with no Badge | One printing rule, in Go, for own, inherited and details rows; Swift never adds brackets; S15-42's date reading can take the same path | Swift building "n.p." and brackets from a mapped `unknownText`; a "Supplied" Badge beside bracketed inherited values |
| D-9 | The board holds one `@FocusState` of `MetadataBoardFocus` *(new)* with `case value(String)` and `case valueMark(String)`. The empty row's `PVInput` takes `PVFieldFocus($focus, equals: .value(id))` and its own `@FocusState` goes; its `.pvSheetInnerEdit` is true while the handle `isActive()` and the row holds typed text or a waiting Supplied, so Escape in a sheet drops the wait before it reaches the sheet. The row takes `isWaiting: Bool` and `onEscape: () -> Void` (the board passes `dropValueMarkDraft`). Each control takes `PVFieldFocus($focus, equals: .valueMark(id))`. No Tab order changes. If S15-73 has landed, use its enum and add `.valueMark` | A write can move a row between the suggestions and the saved list, which rebuilds its control; the map rule names this enum and the input's handle | A focus state per row (lost on the move); a model-to-row focus signal |
| D-10 | An inherited row's shown mark is its waiting Supplied, else nil: the inherited value's mark is the Source's and reads in its text as today. Unknown on it writes this owner's own unknown value | The control edits this owner's value | Showing the Source's mark as the row's |
| D-11 | The control is the last control on the row at rest: after the pencil and trash on a saved row, after Save on an empty row, after the pencil on an inherited row; it replaces the ✕. Its identifier is `<prefix>.<fieldID>.valueMark`, its menu's `<prefix>.<fieldID>.valueMark.menu`. `PVValueMarkMenu.items` takes `identifierPrefix: "<prefix>.<fieldID>"` and names its items `.valueMark.unknown`, `.valueMark.supplied`, `.valueMark.remove`; the board's Dismiss suggestion is `<prefix>.<fieldID>.dismiss` (today's ✕ identifier). `PVMenuButton`'s menu is `<its identifier>.menu`, so the composer's stays `citationComposer.clearMenu.menu` | The board's frames (`d22-1a`, `d22-8`); one identifier scheme | The control before the trash |
| D-12 | The control is drawn at rest only. In edit the row draws Save and Cancel, as today; a waiting Supplied shows its caption under the edit's text area, passed to `MetadataBoardTextEditor` as `caption: String?` | `PVInlineEdit` draws no resting trailing in edit, and a second control there would need a second focus key | A control in `editingTrailing` |
| D-13 | The engine change is the one wire field and its handler line; no store or settling change | The value and its print exist (S15-37, S16-76) | — |

**Rules this plan bends.** None.

## 6. Design

### Codebase fit

| New *(this PR adds)* | Kind | Closest existing | Why not reuse or extend it |
| --- | --- | --- | --- |
| `MetadataWorkspaceEntry.display_text = 14` *(new)* | proto field | `InheritedMetadataValue.display_text` | The same value, for the entry's own value |
| `CatalogMetadataEntry.displayText` *(new)* | field | `CatalogInheritedMetadataValue.displayText` | Maps the new wire field |
| `macos/App/Platform/MetadataDisplayText.swift` `MetadataDisplayText.shown(_:)` *(new)* | func | `CatalogInheritedMetadataValue.shownText` (`MetadataBoardView.swift`) | Moved to `Platform/` and shared; `shownText` calls it |
| `macos/App/DesignSystem/Components/ContextMenu/PVMenuButton.swift` `PVMenuButton` *(new)* | component | `CitationComposerViewerPane.clearMenuButton`, `PVRightClickMenuModifier`, `PVHelpIcon` | Turns the hand-written trigger into one kit piece; two call sites |
| `PVContextMenuPlacement.origin(belowTriggerWidth:height:edge:panelWidth:gap:)` *(new)*, `PVContextMenuPanel.defaultWidth` *(new, 180)* | func, constant | `PVHelpIcon.toggle` (`cardEdge`), `PVContextMenuPlacement.panelFrame`, the panel's literal 180 | One edge placement for a panel hung off its trigger; `PVHelpIcon` and `PVMenuButton` both call it |
| `PVConfirmTone.removesText` *(new)* | enum case | `PVConfirmTone.danger`, `.irreversible` | Danger chrome and Return-cancels without the trash glyph (D-6) |
| `MetadataBoardRowMenu` *(new, internal in `MetadataBoardView.swift`, with a static `items(...)` that T-10 reads)* | snowflake | `MetadataBoardSuggestionDismiss` (the ✕ it replaces) | The board's row actions: the mark items and Dismiss suggestion; S15-66 adds Move to Source here |
| `macos/App/DesignSystem/Recipes/ValueMark/PVValueMarkMenu.swift` `enum PVValueMarkMenu` *(new)*, with `static func items(shown: CatalogValueMark?, identifierPrefix: String, onChoose: @escaping (CatalogValueMark?) -> Void) -> [PVActionMenuItem]` | recipe | — | The Provenencia mark choice; S15-42 is its second call site |
| `L10n.ValueMark` *(new)*: the mark items only | key namespace | `L10n.PublishedDate` for `PVPublishedDate` | A recipe's copy in its own namespace |
| `macos/App/Features/MetadataBoard/MetadataBoardFocus.swift` `MetadataBoardFocus` *(new)* | type | the map rule's `MetadataBoardFocus` (S15-73) | This PR is first to need it |
| `MetadataBoardModel.markDrafts`, `shownValueMark(fieldID:)`, `requestValueMark(_:fieldID:)`, `markUnknown(fieldID:)`, `dropValueMarkDraft(fieldID:)`; `MetadataBoardValueMarkOutcome` (`confirm`, `wrote`, `waits`, `unchanged`, `failed`) *(new)* | model members, enum | `drafts`, `requestClear`, `clear` | Extends the model that owns every write |
| `MetadataBoardConfirmItem` *(renamed from `MetadataBoardDeleteItem`; gains `action`, `valueText`; its `==` compares `action` too)* | type | `MetadataBoardDeleteItem` | Extended, so the page keeps one confirm |
| Keys in § 6 Strings *(new)* | keys | `deleteMetadataConfirm*`, `deleteMetadataKeep` (reused for Keep value) | New copy |

**Builds on.** `citationformat.Display` and `inheritedProto`; `MetadataBoardHost.set(fieldID:valueText:mark:)` and the engine's settling (S16-76); the clear's request-then-confirm; `MetadataDraftHost`'s re-read (S15-39); `.pvActionMenu`; rule "One metadata board".
**Deletes.** `MetadataBoardView.onClear` (→ `onConfirm`); `MetadataBoardDeleteItem` (→ `MetadataBoardConfirmItem`); `MetadataBoardDialogs.pendingDelete`, `isClearing`, `askClear`, `confirmClear` (→ `pending`, `isRunning`, `ask(_:on:fieldID:)`, `confirm()`; `ask` keeps `askClear`'s `savedEntry` guard); `MetadataDraftHost.copyRequirements` (→ `copySettled`); `CitationComposerViewerPane.clearMenu`'s state and `toggleClearMenu` (→ `PVMenuButton`); `MetadataBoardSuggestionRow`'s `@FocusState isFocused` (→ the board's handle); `MetadataBoardSuggestionDismiss` and `MetadataBoardSuggestionTrailing` (→ the menu's Dismiss suggestion); `L10n.Sources.dismissMetadataSuggestionLabel` and its key (→ `L10n.Sources.dismissMetadataSuggestion`, removed in STEP-9 with its last caller); `PVHelpIcon.toggle`'s own origin arithmetic (→ `PVContextMenuPlacement.origin`); the panel's literal `width: CGFloat = 180` defaults (→ `PVContextMenuPanel.defaultWidth`); `L10n.Sources.metadataInheritedUnknown` and key `sources.page.metadataInheritedUnknown` (→ `metadataUnknownValue`).
**Next adds.** S15-42 puts `PVValueMarkMenu.items` in a `PVMenuButton` in the date dialog, with an `unknownTitle` parameter for "No date"; S15-66 adds Move to Source to `MetadataBoardRowMenu`; and can read the date's printed form the same way; S15-73 keeps `MetadataBoardFocus.value` and adds Return; S15-46 maps the field's unknown text for its editor.

### Reach

| New path or state | Destination | Checked: resets on the new id · handles a missing referent · shows the state |
| --- | --- | --- |
| An own value marked unknown, with no text, now common | `MetadataValueText(entry:)` on the board and in `MetadataDetailsColumn`; the saved row's edit (opens empty, Save disabled until text) | D-8's reading; `save` refuses empty text as today |
| An unknown value on a url field | `MetadataValueText`'s link branch | `openHref` is empty for empty text, so it draws as text |
| A supplied value on a url field | `MetadataValueText`'s link branch | It keeps its `openHref` and draws its display text "[https://example.org/a]" as the link |
| An unknown row cleared by Remove mark | `MetadataBoardModel.clear` → the row returns empty or leaves (`MetadataDraftHost.isEmptyRow`, the live reply) | As the trash, with no confirm |
| A waiting Supplied when its row leaves the board (a type change re-read) | `syncDrafts` | D-4 drops it |
| The Citation sheet's Page unknown | `CitationMetadataSheet` and the composer's count of values | Counts as a value, as any saved row |
| The composer's Clear menu on `PVMenuButton` | `CitationComposerViewerPane` | Same items, same anchor; manual check step 9 |

### Scale

At the map's Scale (a board of up to 30 rows): each control owns one menu state; items are built when it draws. Each choice is one write (live) or one draft re-read (draft), as a row's Save is. `display_text` is at most `citationformat.MaxDisplayBytes` (4 KiB) and only on marked values. No new list or loop.

### Edges

- **Assumptions.** `saved` is `entries.filter(\.hasValue)`, so an unknown value (`hasValue` true, text empty) is a saved, reorderable row: T-6. `MetadataDraftHost.shown` compares the mark, so a settled copy back to the opened mark leaves the draft unchanged: T-3.
- **Neighbors.** A needed field marked unknown loses its dot (it has a value); a chain head marked unknown meets its chain (the engine's annotation, copied by `copySettled`): T-3. A plain value has no display text and reads `valueText` whole, however long: T-1. A supplied value's edit keeps the mark on Save (`saveSendsTheHeldMark`). Typed text and Unknown: AC-1.4.
- **Removed inputs.** A field's unknown text changed on the Metadata page reads anew on the board's next read. A wait goes with its row (D-4).
- **Real data.** The seeded unknown texts: `publication_place`, `publisher` "n.p.", `page` "unpaginated" (`core/database/sourcevocab/registry_fields.go`); every other field reads "Unknown".
- **Untrusted size.** None — `Display` caps the text at 4 KiB, as for inherited values.

### Schema

None — no catalog change.

### Go core

None — `citationformat.Display` and `sourcemetadata.CitationValue` are used as they are.

### FFI

`api/proto/engine.proto` `MetadataWorkspaceEntry`: `string display_text = 14; // citationformat.Display of the value when it has a mark; empty for no mark or no value`. `api/ffi/handlers/metadata.go` `metadataEntryProto`: when `e.Value != nil` and its mark is set, `out.DisplayText = citationformat.Display(sourcemetadata.CitationValue(*e.Value, e.Field))`. Regenerate with `./scripts/generate-proto.sh`.

### macOS

| Building block | Component | Home | Notes |
| --- | --- | --- | --- |
| Button that opens a menu | `PVMenuButton` *(new)*: `PVButton` args (title, variant, size, icon, `iconOnly`, `focus`), `menuEdge: HorizontalEdge` (`.leading` default), `accessibilityIdentifier`, `items: [PVActionMenuItem]` | `Components/ContextMenu/PVMenuButton.swift` | Owns `@State PVContextMenuState`; its action toggles; it reads its own width with `onGeometryChange` and presents at `PVContextMenuPlacement.origin(belowTriggerWidth:height:edge:panelWidth: PVContextMenuPanel.defaultWidth, gap: 0)`; keys and dismissal are `.pvActionMenu`'s |
| Mark items | `PVValueMarkMenu.items(shown:identifierPrefix:onChoose:)` *(new)* | `Recipes/ValueMark/PVValueMarkMenu.swift` | D-2's order |
| Row menu | `MetadataBoardRowMenu` *(new, internal; static `items(...)`)*: `PVMenuButton(L10n.Sources.metadataRowMenuLabel(field:), variant: .ghost, size: .sm, icon: .ellipsis, iconOnly: true, focus:, menuEdge: .trailing, items:)` | `MetadataBoardView.swift` | Items: the mark items, then Dismiss suggestion when `isDismissible` |
| Saved row | `MetadataBoardView.savedRow` | `MetadataBoardView.swift` | The control after the trash, in `restingTrailing` (`d22-1a`, `d22-8`) |
| Empty row | `MetadataBoardSuggestionRow` | same | The control after Save, in place of the ✕ (its Dismiss suggestion when `isDismissible`); "Supplied when saved" under the input while waiting (`d22-6`); Escape calls `dropValueMarkDraft` beside clearing its text |
| Inherited row | `MetadataBoardInheritedRow` | same | The control after the pencil at rest, in place of the ✕; a wait opens its override edit with the caption (`d22-11`) |
| Inline editor | `MetadataBoardTextEditor` | same | Gains `caption: String?`, drawn under the text area above the overrides caption |
| Value text | `MetadataValueText(entry:)` | same | D-8; a marked value's `accessibilityLabel` is `L10n.Sources.metadataMarkedValueAccessibility` |
| Kit guidance | — | `macos/App/DesignSystem/README.md` (ContextMenu row; a new row for the recipe folder `macos/App/DesignSystem/Recipes/ValueMark/` *(new)*), `.agents/skills/add-ui-component/SKILL.md` (its action-menu line), `PVActionMenu.swift`'s header comment | A button-opened menu is one `PVMenuButton`, not `.pvActionMenu` on a button |
| Read-only details | `MetadataDetailsColumn` | `macos/App/Features/Sources/MetadataDetailsColumn.swift` | Its row's spoken label uses the same key for a marked value |
| Confirm | `.pvConfirm(item:)` | `SourcePageView.swift` over `MetadataBoardDialogs.pending` | Copy, tone and identifier prefix by `action` (D-6) |

What a choice does (`requestValueMark`; "write" goes through `host.set` as `save` does):

| Row at rest | Unknown | Supplied | Remove mark |
| --- | --- | --- | --- |
| Empty, no inherited value | `markUnknown` (typed text dropped) → `.wrote` | `markDrafts[id] = .supplied` → `.waits` | drop the wait → `.unchanged` |
| Inherited, no own value | `markUnknown` → `.wrote` | wait; `beginEdit` → `.waits` | — (not offered: the shown mark is nil at rest) |
| Saved with text, no mark | `confirmsClear` → `.confirm`; else `markUnknown` → `.wrote` | write `set(text, .supplied)` → `.wrote` | — (not offered) |
| Saved with text, supplied | as the row above | — (disabled) | write `set(text, nil)` → `.wrote` |
| Saved, unknown | — (disabled) | wait; `beginEdit` → `.waits` | `clear(fieldID:)` → `.wrote` |

Any write that throws answers `.failed` after the host shows it. `markUnknown(fieldID:)` writes `set(fieldID, "", .unknown)`; on success it drops the wait and the typed flag and ends an edit of that field, as `save` does; true when written. `shownValueMark(fieldID:)` is `markDrafts[id]`, else the field's own `mark`.

Tests use `TestMetadataBoardHost` with `setResult` scripted to the engine's reply for each write (the row as the engine stores it, `displayText` set by hand).

### Strings

L10n keys *(new)*, as the board shows them:

| Key | English |
| --- | --- |
| `L10n.ValueMark.unknown`, `.supplied`, `.remove` (`valueMark.*`) | "Mark unknown", "Mark supplied", "Remove mark" |
| `L10n.Sources.metadataRowMenuLabel(field:)` | "More for %@" |
| `L10n.Sources.dismissMetadataSuggestion` | "Dismiss suggestion" |
| `L10n.Sources.metadataSuppliedWaiting` | "Supplied when saved" |
| `L10n.Sources.metadataMarkedValueAccessibility(field: String, mark: CatalogValueMark, value: String) -> String` | "%1$@, unknown: %2$@" and "%1$@, supplied: %2$@" (keys `sources.page.metadataUnknownAccessibility`, `sources.page.metadataSuppliedAccessibility`) |
| `L10n.Sources.markMetadataUnknownConfirmTitle(label:)` | "Mark %@ unknown?" |
| `L10n.Sources.markMetadataUnknownConfirmMessage(value:)` | "Its value “%@” is removed." |
| `L10n.Sources.markMetadataUnknownConfirm` | "Mark unknown" (cancel reuses `deleteMetadataKeep`, "Keep value") |

Renamed: `L10n.Sources.metadataInheritedUnknown` → `metadataUnknownValue` (key `sources.page.metadataUnknownValue`, "Unknown", comment widened to an own value).

## 7. Steps

**STEP-1 — The engine sends a marked value's printed form**
Files: `api/proto/engine.proto`, generated `api/proto/engine/engine.pb.go` and `macos/App/Platform/Generated/engine.pb.swift`, `api/ffi/handlers/metadata.go`, `api/ffi/handlers/metadata_test.go`. Skill: `add-ffi-handler`.
Do: § 6 FFI. Add T-1.
Check: `./scripts/generate-proto.sh`; `CGO_ENABLED=1 go test -tags fts5 ./api/ffi/handlers/ -run 'TestMetadataValueMarks|TestGetDraftMetadataBoard'` passes.

**STEP-2 — Swift reads it**
Files: `macos/App/Platform/GenealogyStore.swift` `CatalogMetadataEntry`, `macos/App/Platform/GoStore.swift` `mapMetadataEntry`, `macos/App/Platform/MetadataDisplayText.swift` *(new)*, `MetadataBoardView.swift` (`shownText` calls it), `macos/ProvenenciaTests/CatalogFixtures.swift` `catalogMetadataEntry` (a `displayText` parameter, default ""), `MetadataRequirementMappingTests.swift`. Skill: `add-swift-test`.
Do: map `displayText`; D-8's one rule (it reads `CatalogInheritedMetadataValue`'s fields as `shownText` does today). Add T-2.
Check: `xcodebuild test` runs `MetadataRequirementMappingTests` green.

**STEP-3 — A draft row takes what the engine settles**
Files: `MetadataDraftHost.swift`, `MetadataDraftHostTests.swift`.
Do: D-7, replacing `copyRequirements` by `copySettled`; `applySet` blanks `displayText` (D-8). Add T-3.
Check: `MetadataDraftHostTests` and `MetadataDraftHostParityTests` pass.

**STEP-4 — Copy**
Files: `macos/App/Platform/L10n.swift`, `macos/App/Resources/Localizable.xcstrings`. Skill: `add-localized-string`.
Do: § 6 Strings, the rename included (its one caller, `MetadataDisplayText.shown`).
Check: the project builds; `rg -n 'metadataInheritedUnknown' macos` finds nothing.

**STEP-5 — The board model chooses a mark**
Files: `MetadataBoardModel.swift`, `MetadataBoardModelTests.swift`.
Do: the model members in Codebase fit, § 6 macOS's table, D-4, D-5. Add T-4 – T-6.
Check: `MetadataBoardModelTests` passes.

**STEP-6 — One page confirm for clear and Unknown**
Files: `MetadataBoardDialogs.swift`, `MetadataBoardView.swift` (`onConfirm`), `SourcePageMetadataView.swift`, `DraftMetadataBoardField.swift`, `SourcePageView.swift`, `SourcePageModel.swift`, `MetadataBoardModelTests.swift`, `SourcePageModelTests.swift`.
Do: D-6 and the renames in Deletes. Add T-7.
Check: the two suites pass; `rg -n 'metadataDialogs\.pendingDelete|\.confirmClear\(|\.askClear\(|isClearing|MetadataBoardDeleteItem' macos` finds nothing, and `rg -n 'MetadataBoardView\(' -A6 macos/App` shows `onConfirm:` at both call sites.

**STEP-7 — The menu button, the edge placement, the mark items**
Files: `PVMenuButton.swift` *(new)*, `PVContextMenu.swift` (`PVContextMenuPlacement.origin`, `PVContextMenuPanel.defaultWidth`), `PVHelpIcon.swift`, `PVConfirm.swift` (`PVConfirmTone.removesText`), `CitationComposerViewerPane.swift`, `PVValueMarkMenu.swift` *(new)*, `macos/App/DesignSystem/README.md`, `.agents/skills/add-ui-component/SKILL.md`, `PVActionMenu.swift` (header comment), `macos/ProvenenciaTests/PVValueMarkMenuTests.swift` *(new)*, `macos/ProvenenciaTests/PVContextMenuTests.swift`. Skill: `add-ui-component`.
Do: D-1, D-2, D-11, the kit guidance row, with a `#Preview` of `PVMenuButton` at both edges. `clearMenuButton` becomes one `PVMenuButton`; `PVHelpIcon.toggle` calls the shared origin. Add T-8, T-9.
Check: the project builds; T-8 and T-9 pass; `scripts/check-guidance-names.py` passes; the composer's Clear menu and a help icon's card open where they did.

**STEP-8 — Every place reads a marked value**
Files: `MetadataBoardView.swift` (`MetadataValueText`), `MetadataDetailsColumn.swift`.
Do: D-8, VM-10, the spoken labels.
Check: the project builds with no Swift warning; manual check step 4's Artifact row.

**STEP-9 — Every row carries the control**
Files: `MetadataBoardFocus.swift` *(new)*, `MetadataBoardView.swift`. Skill: `add-ui-component`.
Do: first check the map: if S15-73 has landed, use its `MetadataBoardFocus` (D-9). Then `MetadataBoardRowMenu`, D-3's follow-ups, D-9, D-10, D-12 and the macOS table's rows, from the agreed board's frames; delete `MetadataBoardSuggestionDismiss`, `MetadataBoardSuggestionTrailing` and `dismissMetadataSuggestionLabel`. Add T-10.
Check: the project builds with no Swift warning; manual check steps 1, 2, 7 and 8.

**STEP-10 — Version and docs**
Files: `VERSION`, `core/version.go`, `MARKETING_VERSION` in `macos/Provenencia.xcodeproj/project.pbxproj`; `docs/deployment-plan/spike-15/completed.md`, `deployment-plan.md` (map row), this plan (status, Landed note), `design/S15-D22-value-mark-control.md` → `design/archive/`, `design/README.md`.
Do: the minor bump in the header; the Definition of done's docs lines.
Check: `scripts/check-pr.sh` prints `check-pr: PASS`.

Commits: one per behavior. The subject is one full imperative sentence that says what changed for the researcher, ending in a period, like the rest of `git log` ("Restore list scroll after the sort is applied."). No WIP commits.

## 8. Tests

| ID | Layer | File · test | Case: input → expected | Covers |
| --- | --- | --- | --- | --- |
| T-1 | Go | `api/ffi/handlers/metadata_test.go` `TestMetadataValueMarks` subtest "a marked value carries its printed form" *(new, placed before "a board entry's field carries the field's unknown text")*; `TestGetDraftMetadataBoard` subtest "a draft value settles and prints" *(new)* | unknown on `m.extra` (no unknown text) → `display_text` ""; `UpdateMetadataField` gives `m.suggested` "n.p.", unknown on it → "n.p."; supplied "Topeka" → "[Topeka]"; plain "Topeka" → "". Draft board: Provider "FamilySearch" + unknown → mark nil, `display_text` ""; Provider "" + unknown → mark unknown; "Topeka" + supplied → supplied, "[Topeka]" | D-7, D-8 |
| T-2 | Swift | `MetadataRequirementMappingTests.swift` `aBoardEntryCarriesItsDisplayText` *(new)*; `MetadataDisplayText.shown` cases | wire `display_text` "[Topeka]" → `displayText == "[Topeka]"`; `shown(displayText: "", valueText: "", mark: .unknown)` → "Unknown"; `("n.p.", "", .unknown)` → "n.p."; `("", "Topeka", .supplied)` → "Topeka"; `("", "FamilySearch", .unknown)` → "FamilySearch" | D-8 |
| T-3 | Swift | `MetadataDraftHostTests.swift` `aReReadCopiesWhatTheEngineSettles` *(new)* | a draft unknown row set to "FamilySearch" with `.unknown`; the scripted re-read answers it unmarked with an `openHref` → the row's mark nil, `openHref` copied, `draft` sends no mark; a reply supplied with `displayText` "[Topeka]" → copied; a reply without the row → nothing changes; a reply after `markSaved` → nothing copied; a local `set` of a supplied row blanks its `displayText` until the reply | AC-3.1, D-7, D-8 |
| T-4 | Swift | `MetadataBoardModelTests.swift` `unknownWritesAnEmptyValue` *(new)* | live host (`confirmsClear` true): an empty row with typed text → `.wrote`, calls `[.clearFailure, .set(id, "", .unknown), .didWrite]`, typed flag gone; saved "Wichita" → `.confirm`, no call; then `markUnknown` → `.set(id, "", .unknown)`; the same rows with `confirmsClear` false → `.wrote` at once; a throwing `set` → `.failed`, typed flag kept; a choice while `savingFieldID` is set → `.unchanged`, no call | AC-1.1 – AC-1.4, D-5 |
| T-5 | Swift | `MetadataBoardModelTests.swift` `suppliedWaitsForText` *(new)* | an empty row: `.supplied` → `.waits`, no call, `shownValueMark == .supplied`; `save` with "Ashby Press" → `.set(id, "Ashby Press", .supplied)`, wait gone; `dropValueMarkDraft` → wait gone; an inherited and an unknown row: `.supplied` → `.waits`, `editingFieldID == id`; `cancelEdit` → wait gone, no call; a field gone from the board after `resetDrafts` → wait gone; `hasUnconfirmedInput` false while only waiting | AC-2.3 – AC-2.5, D-4 |
| T-6 | Swift | `MetadataBoardModelTests.swift` `suppliedAndRemoveMarkWrite` *(new)* | saved "Topeka": `.supplied` → `.set("Topeka", .supplied)`; supplied row: nil → `.set("Topeka", nil)`; unknown row: nil → `.clear(id)` and no `.confirm`; an unknown row is in `saved`, not `suggested`; a choice equal to the shown mark → `.unchanged`, no call | AC-1.5, AC-2.1, AC-2.2, D-3 |
| T-7 | Swift | `MetadataBoardModelTests.swift` `clearConfirmTargetsItsBoard` (renamed calls) and `markUnknownConfirmWritesOnConfirm` *(new)* | `ask(.markUnknown, on:, fieldID:)` → `pending.action == .markUnknown`, `valueText == "Wichita"`; `confirm()` → `.set(id, "", .unknown)`, `pending == nil`; a throwing write keeps `pending`; `ask` for a field with no saved value → `pending == nil` | AC-1.2, D-6 |
| T-8 | Swift | `PVValueMarkMenuTests.swift` `itemsFollowTheShownMark` *(new)* | `items(shown: nil, identifierPrefix: "p.f", …)` → titles (`L10n.string($0.title)`) Mark unknown, Mark supplied, both enabled, identifiers `p.f.valueMark.unknown`, `p.f.valueMark.supplied`; `.unknown` → Mark unknown disabled, Remove mark (`p.f.valueMark.remove`) present; `.supplied` → Mark supplied disabled, Remove mark present; each item's `action` hands its mark to `onChoose` (Remove → nil) | D-2, D-11 |
| T-9 | Swift | `PVContextMenuTests.swift` `originBelowATriggerOnEachEdge` *(new)* | trigger 22 × 22, panel 180, gap 0: `.leading` → (0, 22); `.trailing` → (−158, 22); `PVHelpIcon`'s 260 card at its icon frame → the origin it used before | D-1 |
| T-10 | Swift | `MetadataBoardModelTests.swift` `rowMenuDismissFollowsTheRow` *(new)* | the board's row-menu items for a used empty row end in Dismiss suggestion (`<prefix>.edition.dismiss`) calling `dismissSuggestion`; a needed row's have none; an inherited needed row's have none | AC-1.8, D-2 |

Must stay green: everything `scripts/check-pr.sh` runs. Most likely to break: `MetadataDraftHostParityTests` (D-7 touches the re-read), `SourcePageModelTests` (the confirm rename), `MetadataDraftHostTests.writesReReadTheRequirements`, the composer's tests if any read `clearMenu`.

## 9. Definition of done

```
- [ ] Every AC in §2 is true: test name or manual check line for each
- [ ] Every T-# in §8 exists and passes
- [ ] scripts/check-pr.sh prints check-pr: PASS (gofmt, go vet, go test, Xcode tests with no Swift warning, catalog and plan-doc checks)
- [ ] No Out line was implemented; no code outside §4 / §6 was refactored
- [ ] New user-facing copy is in L10n + Localizable.xcstrings; no stale strings left
- [ ] Sweep: each renamed or deleted name in § 6 Deletes `rg`'d by its old, qualified name across `.agents/`, `.cursor/rules/`, `docs/*.md` and `L10n.swift` with no hit left (landed plans under `docs/deployment-plan/` are records and stay); `scripts/check-guidance-names.py` passes (check-pr runs it)
- [ ] Every row of **Rules this plan bends** has the user's answer, and its rule is updated
- [ ] UI matches the brief inventory; no new kit primitive unless the brief marks it New
- [ ] Version bump as the header says (VERSION, core/version.go, MARKETING_VERSION together) — or none
- [ ] This plan: Status → Landed in #N (date); a Landed note lists every difference from the plan
- [ ] deployment-plan.md: map row status; completed.md: one short paragraph of what shipped
- [ ] Brief moved to design/archive/ and design/README.md updated (if gated)
- [ ] Domain doc updated if a rule in docs/*.md changed: none expected
- [ ] PR description: what shipped, AC evidence, deviations, manual check
```

## 10. Manual check

1. Open a project with a Source **History of Calder County** of type Book (Author "Ashby, Ruth"; Place of publication and Publisher empty and flagged). On its page, ⋯ → Mark unknown on Place of publication: it reads "n.p." in italic, its dot goes (AC-1.1).
2. Edit Place of publication to "Wichita" and save; ⋯ → Mark unknown: the confirm opens; Keep value; again, Mark unknown: "n.p." (AC-1.2). ⋯ → Mark supplied: the edit opens with "Supplied when saved"; save "Topeka": the row reads "[Topeka]" (AC-2.5, AC-2.1). Remove mark: "Topeka" (AC-2.2).
3. Open the Book type's page, Preview against History of Calder County: the long form reads "Topeka"; mark it supplied: "[Topeka]"; mark it unknown: "n.p.".
4. Open an Artifact of a census Source (Line "14"), Edit: ⋯ → Mark unknown on URL (no confirm): "Unknown" italic (AC-1.3); Cancel the sheet: nothing saved. Again, and Save: the Source page's Artifact row reads URL "Unknown" (AC-3.2). With the Source holding Jurisdiction "Calder County", ⋯ → Mark unknown on the Artifact's inherited Jurisdiction: a saved row with "Overrides Source: Calder County" (AC-1.7).
5. In an Artifact sheet, mark Provider unknown, edit it to "FamilySearch" and save the row: it reads "FamilySearch" with no mark before the sheet's Save (AC-3.1).
6. In the citation composer of a Kansas Reports Citation, open its metadata sheet: Page → Unknown reads "unpaginated", no dot; Save; the provenance sheet's citation reads "unpaginated" (AC-1.6).
7. On Edition, ⋯ → Dismiss suggestion: the row goes; Publisher's ⋯ has no Dismiss suggestion (AC-1.8). Keyboard and VoiceOver on step 1: Tab to the "⋯", Space, ↓, Return; focus stays on the control after the row moves to the saved list; VoiceOver reads "Place of publication, unknown: n.p." and the control "More for Place of publication" (AC-3.3, AC-3.4).
8. On Publisher, ⋯ → Mark supplied: the input has focus with "Supplied when saved" (AC-2.3); Escape drops it (AC-2.4). Widen the window across 1600pt with a menu open and a wait held: both survive.
9. In the composer, the Clear menu opens below its button with its two items, as before.

## 11. Risks and stop conditions

| Risk | Mitigation |
| --- | --- |
| Focus does not survive a row moving into `PVReorderableList` | D-9's board-held focus; manual check step 7 |
| A control per row is heavy on a 30-row board | The board made it one 22pt icon-only button (`.sm`) that also replaces the ✕ |
| The copied settled values fight a write in flight | `copySettled` runs only on a current reply (the generation token), as requirements do; T-3's stale case |

**Stop and report if:**

- T-1 shows `GetDraftMetadataBoard` answering an unknown mark beside text, or no display text for a marked draft value (D-7 then needs a store change, which is Out).
- `PVMenuButton` cannot keep `clearMenuButton`'s anchor and keyboard behaviour.
- The `focus:` handle cannot hold focus on the control after its row moves between the suggestions and the saved list.
- S15-73, S15-51 or S15-66 has landed and changed `MetadataBoardSuggestionRow`, `MetadataBoardInheritedRow`, `savedRow` or `MetadataBoardView`'s parameters so a § 4 row is untrue.
- A board host other than `SourcePageMetadataView` and `DraftMetadataBoardField` builds a `MetadataBoardView`, or a place other than `MetadataValueText` and `MetadataDetailsColumn` draws a metadata value's text.

## 12. Open questions

None.

## 13. PR

**Title:** S15-41 — A metadata row can be marked unknown or supplied
**Body:** objective in one sentence; what shipped against US-1 – US-3; AC evidence; deviations from the plan; manual check; `Plan: docs/deployment-plan/spike-15/prs/S15-41-metadata-row-marks.md`.
