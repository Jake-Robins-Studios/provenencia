# S15-41 — A metadata row can be marked unknown or supplied

**Status:** Blocked — on board S15-D22
**Spike / slice:** Spike 15 · Slice 9 — Needed fields, unknown and supplied values
**Map row:** [`../deployment-plan.md`](../deployment-plan.md#pr-map)
**Brief:** [S15-D22](../design/S15-D22-value-mark-control.md), board not agreed yet
**Board:** not drawn yet. When agreed, the brief's **Board** line names the frames on the design system's [MetadataBoard template](https://claude.ai/artifact/7AZ8cscWF3f5Wz7gQ39cMe), [Source Detail](https://claude.ai/artifact/443NPNYmGErAmxgV1fBsFK) and [Citation Composer](https://claude.ai/artifact/3GSFQZjqdQjL8v2rpgMiDc); the implementer opens the links (user, 2026-11-29)
**Depends on:** S15-37 (landed #879), S15-39 (landed [#1035](https://github.com/Jake-Robins-Studios/provenencia/pull/1035)), S15-56 (landed #982), S16-61 (landed [#886](https://github.com/Jake-Robins-Studios/provenencia/pull/886)), S16-76 (landed #1032), S15-D22
**Blocks:** S15-42
**Branch:** `s15-41-metadata-row-marks`
**Version bump:** minor, 0.56.0 (today's `VERSION`) → **0.57.0** (or the next minor after `main`'s `VERSION` when you rebase): a researcher can mark any metadata value unknown or supplied ([`docs/versioning.md`](../../../versioning.md))
**Skills to load:** [`add-ui-component`](../../../../.agents/skills/add-ui-component/SKILL.md), [`add-localized-string`](../../../../.agents/skills/add-localized-string/SKILL.md), [`add-swift-test`](../../../../.agents/skills/add-swift-test/SKILL.md), [`add-ffi-handler`](../../../../.agents/skills/add-ffi-handler/SKILL.md) (one handler test only)
**Rules that bind:** `.cursor/rules/macos-client.mdc`, `.cursor/rules/swift-tests.mdc`, `.cursor/rules/go-tests.mdc`
**Context:** working rules "A value can be marked unknown or supplied", "Boards flag needed fields; the engine decides the rows", "One metadata board", "A board shows what its owner inherits", "Return on a suggestion moves to the next suggestion" (its `MetadataBoardFocus`); [`evidence-explained-citation-map.md` § 6.10](../evidence-explained-citation-map.md); Spike 16 rule "Swift carries the marks it reads" and [`S16-76-drafts-carry-marks.md`](../../spike-16/prs/S16-76-drafts-carry-marks.md) (D-8: no settling in Swift)
**Planned:** 2026-11-29 against `main` @ `a5c38b7`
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

A researcher can mark any metadata value **Unknown** (the record does not give it) or **Supplied** (taken from elsewhere), on every board: the Source page, the Artifact sheet, the graph form and the Citation metadata sheet. An unknown value answers its field, so a needed field the record lacks stops being flagged, and the citation prints the field's unknown text ("n.p.", "unpaginated"); a supplied value prints in square brackets. The engine has stored, settled and printed both marks since S15-37 and S16-76; this PR gives them a control.

**Why now.** Bar 11 of the spike: a book with no place of publication is flagged on every board (S15-39) with no way to say the record does not give it.

**What stays.** The engine (no Go change beyond one test), which rows a board holds and their order, the status dots and legend, the saved rows' edit, reorder and trash, the Add field row, the sheets' layouts.

## 2. User stories

**US-1.** As a researcher, when a record does not give a field, I mark it unknown on its board, so its citation prints "n.p." and the field is no longer flagged.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-1.1 | Source page of a Book Source, Place of publication empty and flagged; Mark → Unknown | One `set(fieldID: "publication_place", valueText: "", mark: .unknown)`; the row is a saved row reading "n.p." in italic; no status dot |
| AC-1.2 | The same row holds "Wichita"; Mark → Unknown | The confirm opens ("Mark Place of publication unknown?"); Keep value writes nothing; Mark unknown writes `set("", .unknown)` |
| AC-1.3 | An Artifact sheet (draft board), URL holds "https://x.test"; Mark → Unknown | No confirm; the draft holds URL with `valueText: ""`, `mark: .unknown`; the row reads "Unknown" in italic (URL has no unknown text) |
| AC-1.4 | An empty suggested row with "Topek" typed and not saved; Mark → Unknown | The typed text is dropped; one `set("", .unknown)`; nothing asks |
| AC-1.5 | An unknown row; Mark → Remove mark | One `clear(fieldID:)`, no confirm; the row is an empty suggestion with its dot back |
| AC-1.6 | A Kansas Reports Citation's metadata sheet; Page → Unknown | Page reads "unpaginated", no dot |
| AC-1.7 | An inherited row ("Calder County", From Source) on an Artifact sheet; Mark → Unknown | The draft holds the Artifact's own Jurisdiction, unknown; the row is a saved row with "Overrides Source: Calder County" |

**US-2.** As a researcher, when I took a value from elsewhere, I mark it supplied, so its citation prints it in square brackets.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-2.1 | Source page, Place of publication holds "Topeka"; Mark → Supplied | One `set("Topeka", .supplied)`; the row reads the board's supplied reading |
| AC-2.2 | A supplied row; Mark → Remove mark | One `set("Topeka", nil)`; the text stays |
| AC-2.3 | An empty suggested Publisher row; Mark → Supplied, type "Ashby Press", Save | Nothing is written until Save; "Supplied when saved" under the input while it waits; Save writes `set("Ashby Press", .supplied)` |
| AC-2.4 | AC-2.3's waiting mark; Escape, or Mark → Unknown | The waiting mark goes (Escape) or Unknown is written (Unknown); no Supplied is ever sent |
| AC-2.5 | An unknown row; Mark → Supplied | The row's inline edit opens, empty, with "Supplied when saved"; Save with "Topeka" writes `set("Topeka", .supplied)`; Cancel writes nothing and the row stays unknown |

**US-3.** As a researcher, a marked value reads the same wherever it is shown, and the board never shows a mark the engine would drop.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-3.1 | A draft board's unknown row is edited to "FamilySearch" and saved into the draft | Once the draft board's re-read answers, the row's mark is nil (the engine's settled mark), and the next draft sends no mark for it |
| AC-3.2 | The Source page's Artifact row whose Artifact holds URL unknown and Provider "Ancestry" supplied | Its details read URL "Unknown" (italic) and Provider with the board's supplied reading |
| AC-3.3 | VoiceOver on AC-1.1's row and AC-2.1's row | "Place of publication, unknown: n.p."; "Place of publication, supplied: Topeka"; the control reads "Mark Place of publication" |
| AC-3.4 | A row's control, from the keyboard | Tab reaches it; Space opens the menu; ↓ Return chooses; after a choice that writes, focus is on that field's control again, also when the row moved between the suggestions and the saved list |

## 3. Scope

| In | Covered by |
| --- | --- |
| VM-1: the control on every row (saved, empty, inherited), its menu and enablement | STEP-5, STEP-6, D-1, D-2, AC-3.4 |
| VM-2, VM-3: Unknown on a row with no text; over text, with the page's confirm | STEP-3, STEP-4, AC-1.1 – AC-1.4, AC-1.7 |
| VM-4, VM-5: how an unknown and a supplied row read | STEP-1, STEP-6, D-8, D-9, AC-1.1, AC-2.1 |
| VM-6: a Supplied mark that waits for text | STEP-3, STEP-6, D-4, AC-2.3 – AC-2.5 |
| VM-7: Remove mark | STEP-3, AC-1.5, AC-2.2 |
| VM-8: every board, the Citation's Page included | STEP-6, AC-1.6, manual check |
| VM-9: VoiceOver | STEP-6, STEP-7, AC-3.3 |
| VM-10: the Source page's Artifact and graph rows read marked values | STEP-6, AC-3.2 |
| VM-W1: nothing moves at Wide; state survives a resize | STEP-6, manual check |
| A draft row shows the engine's settled mark (map scope "Also (S16-76 review, UX-1)") | STEP-2, D-7, AC-3.1 |
| The field's unknown text reaches Swift | STEP-1, D-8 |

| Out | Home |
| --- | --- |
| The Source date's No date and Supplied, the header's flag | S15-42 |
| Editing a field's unknown text | S15-46 |
| A mark on the Add field row | not planned (brief § 2.2: an added value is a saved row, which has the control) |
| The Copy Source sheet's board | S16-75 |
| The ⓘ, Return moving to the next suggestion | S15-73 |
| Any engine change to marks or their settling | not planned (S16-76 owns it) |

## 4. Current state

| Area | Where | Today |
| --- | --- | --- |
| Board view | `macos/App/Features/MetadataBoard/MetadataBoardView.swift` `MetadataBoardView`, `savedRow`, `MetadataBoardSuggestionRow`, `MetadataBoardInheritedRow`, `MetadataBoardTextEditor`, `MetadataValueText`, `MetadataBoardCaption`, `CatalogInheritedMetadataValue.shownText` | No row offers a mark. `MetadataValueText(entry:)` draws `entry.valueText`, so an unknown value draws an empty line. `onClear: (String) -> Void` is the board's one confirm hook |
| Board model | `macos/App/Features/MetadataBoard/MetadataBoardModel.swift` `MetadataBoardModel.save`, `requestClear`, `clear`, `cancelEdit`, `resetDrafts`, `hasUnconfirmedInput` | `save` sends `entry.mark` and refuses empty text, so nothing can write an unknown value or change a mark |
| Host protocol | `macos/App/Features/MetadataBoard/MetadataBoardHost.swift` `MetadataBoardHost.set(fieldID:valueText:mark:)`, `confirmsClear` | Already takes a mark (S16-76) |
| Draft host | `macos/App/Features/MetadataBoard/MetadataDraftHost.swift` `set`, `applySet`, `copyRequirements` | Stores the mark it is handed unsettled; `copyRequirements` copies only `requirement` from the re-read, so a draft row keeps Unknown beside text until Save |
| Page confirm | `macos/App/Features/MetadataBoard/MetadataBoardDialogs.swift` `MetadataBoardDeleteItem`, `MetadataBoardDialogs` (`pendingDelete`, `isClearing`, `askClear`, `confirmClear`); `macos/App/Features/Sources/SourcePageView.swift` its `.pvConfirm(item:)`; `macos/App/Features/Sources/SourcePageModel.swift` (`metadataDialogs.pendingDelete` in its idle check) | One confirm, for clear only |
| Board hosts | `macos/App/Features/Sources/SourcePageMetadataView.swift` (live, `requestClear` then `askClear`), `macos/App/Features/MetadataBoard/DraftMetadataBoardField.swift` (draft, clears at once), used by `ArtifactSheet.swift`, `SourceGraphFormDialog.swift`, `macos/App/Features/CitationComposer/CitationMetadataSheet.swift` | Each passes its own `onClear` |
| Read-only details | `macos/App/Features/Sources/MetadataDetailsColumn.swift` `MetadataDetailsColumn` | Draws `MetadataValueText(entry:)`; its spoken label is `"\(label), \(valueText)"`, empty for an unknown value |
| Field model | `macos/App/Platform/GenealogyStore.swift` `CatalogMetadataField`; `macos/App/Platform/GoStore.swift` `mapMetadataField` | No `unknownText`, though the wire `MetadataField.unknown_text` carries it on every board entry (`api/ffi/handlers/source_defs.go` `metadataFieldProto`) |
| Engine | `api/ffi/handlers/metadata_test.go` `TestMetadataValueMarks`, `TestMetadataDraftMarks`, `TestGetDraftMetadataBoard` | Live writes and `Apply` settle (an unknown with text stores the text unmarked); the board entry's field carries `unknown_text`. No test pins that `GetDraftMetadataBoard` answers the settled mark for a draft value, which D-7 relies on |
| Kit | `macos/App/DesignSystem/Components/Button/PVButton.swift` (`focus:`, `iconOnly:`), `macos/App/DesignSystem/Components/ContextMenu/PVActionMenu.swift` `.pvActionMenu`, `PVActionMenuItem`; `macos/App/DesignSystem/Components/Badge/PVBadge.swift` | Every piece the control needs exists |
| Copy | `macos/App/Platform/L10n.swift` `L10n.Sources.metadataInheritedUnknown` ("Unknown"), `metadataRequirementName`, `metadataInheritedAccessibility`, `deleteMetadataConfirm*` | "Unknown" exists for an inherited value only |
| Tests | `macos/ProvenenciaTests/MetadataBoardModelTests.swift` (`TestMetadataBoardHost`, `saveSendsTheHeldMark`, `clearConfirmTargetsItsBoard`, `liveBoardAsksBeforeClearing`), `MetadataDraftHostTests.swift` (`draftCarriesEachRowsMark`, `writesReReadTheRequirements`), `MetadataRequirementMappingTests.swift`, `SourcePageModelTests.swift` (uses `metadataDialogs.confirmClear` and `pendingDelete`), `CatalogFixtures.swift` `catalogMetadataField` | Cover today's marks as carried, not chosen |

**Precedent.** The composer's Clear menu, `CitationComposerViewerPane.clearMenuButton`: a small `PVButton` with `.pvActionMenu` and a `[PVActionMenuItem]` built per draw. Copy that shape for the control. The clear confirm (`requestClear` answering whether to confirm, `MetadataBoardDialogs.askClear`, `confirmClear`) is the shape for the Unknown-over-text confirm. S15-39 (#1035) is the last change to every board row: copy how it threads one value through the three row kinds.

## 5. Decisions

| ID | Decision | Why | Rejected |
| --- | --- | --- | --- |
| D-1 | The control is the recipe `PVValueMarkMenu` (Codebase fit): a ghost small `PVButton` with `.pvActionMenu`, taking the shown mark, the field's name, a `PVFieldFocus?` and `onChoose: (CatalogValueMark?) -> Void`. It decides only which items are enabled; it writes nothing | One control for the board and S15-42's date dialog (rule "One control"); its second call site is known, so it is a recipe now, not a snowflake moved later | A segmented control (← → writes a mark per keypress on the Source page); `PVSelect` (a value field on 30 rows); a home in `Features/Sources/` (the map's text predates the board's move to `Features/MetadataBoard/`, and S15-42 is in another feature) |
| D-2 | The menu offers **Unknown** and **Supplied** on every row, and **Remove mark** when the shown mark is not nil; the item for the shown mark is disabled (user, 2026-11-29) | The user chose both always | Offering only the mark that fits the row's text |
| D-3 | `MetadataBoardModel` owns what a choice does, per the table in § 6 macOS: `requestMark(_:fieldID:) async -> Bool` (true: the caller confirms, nothing written) and `markUnknown(fieldID:) async -> Bool` | The board model already owns every write and the clear's request-then-confirm; the view only reports the choice | Writes in the view or the recipe |
| D-4 | A Supplied chosen on a row with no own text waits in `MetadataBoardModel.suppliedWaiting` (a set of field ids) and opens the row's text entry; `save(fieldID:)` sends `.supplied` for a waiting field, else the row's mark. It goes on a save, `cancelEdit`, Escape in the suggestion row, an Unknown or Remove mark, a dismiss, and in `resetDrafts` for every field that is not an empty row with no inherited value. A waiting mark alone is not unconfirmed input: a sheet's Save drops it | The user chose "nothing until text is saved"; supplied needs text, so the mark rides the row's own Save | Writing a supplied mark with no text (the engine would drop it) |
| D-5 | Unknown over text: saved text on a host whose `confirmsClear` is true asks the confirm first; on a draft host it writes at once. Text typed and not saved is dropped with no confirm, as Escape drops it | The trash's rule: a live write that removes text asks, a draft change is undone by the sheet's Cancel | A confirm for unsaved typing |
| D-6 | The page's one metadata confirm covers both removals: `MetadataBoardDialogs` holds a `MetadataBoardConfirmItem` with an `action` (`.clear`, `.markUnknown`), and `MetadataBoardView` takes `onConfirm: ((MetadataBoardConfirmItem.Action, String) -> Void)?` in place of `onClear`; the board runs `requestClear` and `requestMark` itself and calls `onConfirm` only when they answer true. A draft board passes nil | One confirm per page, as the brief's inventory says; no second hook beside `onClear` | A second `pvConfirm` and `askMarkUnknown` beside the clear's |
| D-7 | A draft row shows the engine's settled mark: `MetadataDraftHost` copies, from each re-read, the mark of every row that has a value in both, with its requirement (user, 2026-11-29). Swift never settles a mark | The engine settles every draft it reads (`ListDraftWorkspace` → `normalizeDraftTx`); S16-76 D-8 refused a Swift `Settle` | The board's save dropping Unknown when it sends text; an unknown row with no text edit |
| D-8 | An unknown value reads its field's unknown text, or "Unknown" when the field has none, in italic secondary, through `MetadataValueText(entry:)`, so the board's saved row and `MetadataDetailsColumn` read it alike. `CatalogMetadataField` gains `unknownText`, mapped from the wire. The word "Unknown" is one string for an own and an inherited value | The wire already carries the text; one reading for every place that draws a value (VM-4, VM-10) | The engine sending a display text for own values (a wire change for a string Swift can choose) |
| D-9 | A supplied value reads the board's pick for VM-5, the same in `MetadataValueText(entry:)` everywhere: a `PVBadge("Supplied", tone: .neutral, subtle: true)` after the text, or the text in square brackets. Until the board is agreed this plan assumes the Badge | The brief leaves Badge or brackets to the board | — |
| D-10 | The board holds one `@FocusState` of `MetadataBoardFocus` *(new, in `MetadataBoardFocus.swift`)* with `case mark(String)`; each row's control takes `PVFieldFocus($focus, equals: .mark(fieldID))` with no Tab order. After a choice that writes, the view sets `focus = .mark(fieldID)`; after a Supplied that waits, the row's text entry takes focus. If S15-73 has landed, add `.mark(String)` to its enum instead | A write can move the row between the suggestions and the saved list, which rebuilds its control; the map names this key | A focus state per row (lost on the move) |
| D-11 | An inherited row's shown mark is its waiting Supplied, else nil: the inherited value's mark is the Source's and is read in its text as today. Unknown on it writes this owner's own unknown value; Remove mark is offered only while a Supplied waits | The control edits this owner's value | Showing the Source's mark as the row's |
| D-12 | No Go code changes. One handler test pins the draft read's settling that D-7 relies on (§ 8) | The engine is complete (S15-37, S16-76) | — |

**Rules this plan bends.** None.

## 6. Design

### Codebase fit

| New *(this PR adds)* | Kind | Closest existing | Why not reuse or extend it |
| --- | --- | --- | --- |
| `macos/App/DesignSystem/Recipes/ValueMark/PVValueMarkMenu.swift` `PVValueMarkMenu` *(new)* | recipe | `CitationComposerViewerPane.clearMenuButton` (Button + `.pvActionMenu`) | That is one screen's menu; this is the Provenencia mark choice shared by two features. It composes the same kit pieces |
| `L10n.ValueMark` *(new)* with `button`, `buttonLabel(field:)`, `unknown`, `supplied`, `remove` | key namespace | `L10n.PublishedDate` for `PVPublishedDate` | A recipe's copy lives in its own namespace, as `PublishedDate`'s does |
| `macos/App/Features/MetadataBoard/MetadataBoardFocus.swift` `MetadataBoardFocus` *(new)* | type | the map rule's `MetadataBoardFocus` (S15-73, not landed) | This PR is first to need it; S15-73 adds `.value` |
| `MetadataBoardModel.suppliedWaiting`, `shownMark(fieldID:)`, `requestMark(_:fieldID:)`, `markUnknown(fieldID:)` *(new)* | model members | `requestClear`, `clear`, `typedFieldIDs` | Extends the model that owns every write |
| `MetadataBoardConfirmItem` *(renamed from `MetadataBoardDeleteItem`, gains `action`, `valueText`)* | type | `MetadataBoardDeleteItem` | Extended, so the page keeps one confirm |
| `CatalogMetadataField.unknownText` *(new)* | field | wire `MetadataField.unknown_text` | Maps what the wire carries |
| `CatalogMetadataEntry.shownText`, `CatalogMetadataEntry.spokenValue` *(new, in `MetadataBoardView.swift`, beside `CatalogInheritedMetadataValue.shownText`)* | extensions | `CatalogInheritedMetadataValue.shownText` | The own value's twin of the inherited one |
| `L10n.Sources.metadataUnknownValue` *(renamed from `metadataInheritedUnknown`)*, `metadataSuppliedWaiting`, `metadataMarkedValueAccessibility(field:mark:value:)`, `metadataSupplied`, `markMetadataUnknownConfirmTitle(label:)`, `markMetadataUnknownConfirmMessage(value:)`, `markMetadataUnknownConfirm`, `markMetadataUnknownKeep` *(new)* | keys | `deleteMetadataConfirm*` | New copy; the rename makes the one "Unknown" serve both readings |

**Builds on.** `MetadataBoardHost.set(fieldID:valueText:mark:)` and the engine's settling (S16-76); the board's request-then-confirm clear; `MetadataDraftHost`'s re-read (S15-39); `.pvActionMenu`; rule "One metadata board".
**Deletes.** `MetadataBoardView.onClear` (replaced by `onConfirm`); `MetadataBoardDialogs.pendingDelete`, `isClearing`, `confirmClear` (renamed `pending`, `isRunning`, `confirm`); `MetadataDraftHost.copyRequirements` (renamed `copySettled`, now copying the mark too); `L10n.Sources.metadataInheritedUnknown` and its catalog key `sources.page.metadataInheritedUnknown` (renamed).
**Next adds.** S15-42 places `PVValueMarkMenu` in the date dialog and adds an `unknownTitle` parameter for "No date"; S15-46's Metadata page reads `CatalogMetadataField.unknownText`; S15-73 adds `.value(String)` to `MetadataBoardFocus`.

### Reach

| New path or state | Destination | Checked: resets on the new id · handles a missing referent · shows the state |
| --- | --- | --- |
| An own value marked unknown, with no text, now common | `MetadataValueText(entry:)` on the board and in `MetadataDetailsColumn`; the saved row's inline edit (opens empty, Save disabled until text) | Reads D-8's text; the edit's `save` guard refuses empty text as today |
| An unknown value on a url field | `MetadataValueText` link branch | `openHref` is empty for empty text, so it draws as text |
| An unknown row cleared by Remove mark | `MetadataBoardModel.clear` → the row returns empty or leaves (`MetadataDraftHost.isEmptyRow`, the live board's reply) | As the trash, with no confirm |
| A waiting Supplied when the row's field leaves the board (a type change re-read) | `resetDrafts` | D-4 drops it |
| The Citation metadata sheet's Page unknown | `CitationMetadataSheet` (draft board) and the composer's count of values | Counts as a value, as any saved row |

### Scale

At the map's Scale (a board of up to 30 rows): one control per row holds one menu state; the menu's items are built when it draws. Each choice is one write (live) or one draft re-read (draft), as a row's Save is today. No new list or loop.

### Edges

- **Assumptions.** `saved` is `entries.filter(\.hasValue)`, so an unknown value (`hasValue` true, text empty) sorts with the saved rows and is reorderable: T-6 holds it. `MetadataDraftHost.shown` compares the mark, so a mark change makes the draft changed and a settled copy back to the opened mark makes it unchanged: T-3.
- **Neighbors.** A needed field marked unknown loses its dot (it has a value); a chain head marked unknown meets its chain (the engine's annotation): T-3's re-read case. A supplied value with text: the edit keeps the mark on Save (`saveSendsTheHeldMark`). A row with typed text and Unknown chosen: AC-1.4.
- **Removed inputs.** A field's unknown text changed elsewhere reads anew on the board's next read. A waiting Supplied is dropped with its row (D-4).
- **Real data.** None — the seeded unknown texts are three (`publication_place`, `publisher`: "n.p."; `page`: "unpaginated", `core/database/sourcevocab/registry_fields.go`); every other field reads "Unknown".
- **Untrusted size.** None — the unknown text is the researcher's own field setting; the board's value text wraps as any value.

### Schema

None — no catalog change.

### Go core

None — no change; § 8 adds one handler test.

### FFI

None — the wire already carries `MetadataField.unknown_text`, `MetadataWorkspaceEntry.mark` and `SetMetadataRequest.mark`.

### macOS

| Building block | Component | Home | Notes |
| --- | --- | --- | --- |
| Unknown and Supplied control | `PVValueMarkMenu` *(new)*: `PVButton(L10n.ValueMark.button, variant: .ghost, size: .sm, focus:)` + `.pvActionMenu` | `macos/App/DesignSystem/Recipes/ValueMark/PVValueMarkMenu.swift` | Items in D-2's order; spoken label `L10n.ValueMark.buttonLabel(field:)`; identifiers `<prefix>.mark`, `<prefix>.mark.unknown`, `.supplied`, `.remove` |
| Saved row | `MetadataBoardView.savedRow` | `MetadataBoardView.swift` | The control beside the trash; value through `MetadataValueText(entry:)` |
| Empty suggestion row | `MetadataBoardSuggestionRow` | same | The control beside the ✕ or its space; "Supplied when saved" (`MetadataBoardCaption`) under the input while waiting; the input takes focus when the wait starts; Escape drops the wait |
| Inherited row | `MetadataBoardInheritedRow` | same | The control in `restingTrailing` beside the ✕; a waiting Supplied opens the override edit with the caption |
| Value text | `MetadataValueText(entry:)` | same | D-8 and D-9; `accessibilityLabel(entry.spokenValue)` when marked |
| Read-only details | `MetadataDetailsColumn` | `macos/App/Features/Sources/MetadataDetailsColumn.swift` | Its row's spoken label reads `entry.spokenValue` |
| Confirm | `.pvConfirm(item:)` | `SourcePageView.swift` over `MetadataBoardDialogs.pending` | Copy by `action`; identifier prefix `sources.page.metadata.delete` for `.clear`, `sources.page.metadata.markUnknown` for `.markUnknown` |

What a choice does (`requestMark`; "write" is `host.set` through the model, then the view re-claims `.mark(fieldID)`):

| Row | Unknown | Supplied | Remove mark |
| --- | --- | --- | --- |
| Empty, no inherited value | `markUnknown` (typed text dropped) | wait (D-4); the input takes focus | drop the wait |
| Inherited, no own value | `markUnknown` (an own value) | wait; `beginEdit` | drop the wait; `cancelEdit` |
| Saved with text, no mark | `confirmsClear` → answer true; else `markUnknown` | write `set(text, .supplied)` | — (not offered) |
| Saved with text, supplied | as the row above | — (disabled) | write `set(text, nil)` |
| Saved, unknown | — (disabled) | wait; `beginEdit` | `clear(fieldID:)` |
| Any saved row in edit | `cancelEdit`, then as its stored state | wait; the edit stays open | `cancelEdit`, then as its stored state |

`markUnknown(fieldID:)` drops the wait and the field's typed flag, writes `set(fieldID, "", .unknown)`, and ends an edit of that field, as `save` does; true when written. `shownMark(fieldID:)` is `.supplied` for a waiting field, else the field's own `mark`.

States: an unknown row reads D-8; a supplied row D-9; a waiting Supplied the caption. A write failure shows where the host shows failures, as today. Accessibility: AC-3.3, AC-3.4.

### Strings

L10n keys *(new)* — the board may refine the English; copy what it shows:

| Key | English |
| --- | --- |
| `L10n.ValueMark.button` (`valueMark.button`) | "Mark" |
| `L10n.ValueMark.buttonLabel(field:)` (`valueMark.buttonLabel`) | "Mark %@" |
| `L10n.ValueMark.unknown` / `.supplied` / `.remove` | "Unknown" / "Supplied" / "Remove mark" |
| `L10n.Sources.metadataSupplied` | "Supplied" (the Badge) |
| `L10n.Sources.metadataSuppliedWaiting` | "Supplied when saved" |
| `L10n.Sources.metadataMarkedValueAccessibility(field:mark:value:)` | "%1$@, unknown: %2$@" / "%1$@, supplied: %2$@" (two keys, `sources.page.metadataUnknownAccessibility`, `sources.page.metadataSuppliedAccessibility`) |
| `L10n.Sources.markMetadataUnknownConfirmTitle(label:)` | "Mark %@ unknown?" |
| `L10n.Sources.markMetadataUnknownConfirmMessage(value:)` | "Its value “%@” is removed." |
| `L10n.Sources.markMetadataUnknownConfirm` / `markMetadataUnknownKeep` | "Mark unknown" / "Keep value" |

Renamed: `L10n.Sources.metadataInheritedUnknown` → `metadataUnknownValue` (key `sources.page.metadataUnknownValue`, "Unknown", comment widened to an own value). Removed: none.

## 7. Steps

**STEP-1 — The field's unknown text reaches Swift**
Files: `macos/App/Platform/GenealogyStore.swift` `CatalogMetadataField`, `macos/App/Platform/GoStore.swift` `mapMetadataField`, `macos/ProvenenciaTests/CatalogFixtures.swift` `catalogMetadataField` (an `unknownText` parameter, default ""), `macos/ProvenenciaTests/MetadataRequirementMappingTests.swift`, `api/ffi/handlers/metadata_test.go`. Skills: `add-swift-test`, `add-ffi-handler`.
Do: add `var unknownText: String = ""` and map it (D-8). Add T-1 and T-2.
Check: `CGO_ENABLED=1 go test -tags fts5 ./api/ffi/handlers/ -run 'TestGetDraftMetadataBoard'` passes; T-1 passes in `xcodebuild test`.

**STEP-2 — A draft row takes the engine's settled mark**
Files: `macos/App/Features/MetadataBoard/MetadataDraftHost.swift`, `macos/ProvenenciaTests/MetadataDraftHostTests.swift`.
Do: rename `copyRequirements` to `copySettled` and copy the reply's mark onto each row that has a value in both (D-7). Add T-3.
Check: `MetadataDraftHostTests` and `MetadataDraftHostParityTests` pass.

**STEP-3 — The board model chooses a mark**
Files: `macos/App/Features/MetadataBoard/MetadataBoardModel.swift`, `macos/ProvenenciaTests/MetadataBoardModelTests.swift`.
Do: add the members in Codebase fit with § 6 macOS's table and D-4's lifecycle; `save` sends the waiting Supplied. Add T-4 – T-7.
Check: `MetadataBoardModelTests` passes.

**STEP-4 — One page confirm for clear and Unknown**
Files: `MetadataBoardDialogs.swift`, `MetadataBoardView.swift` (`onConfirm`), `SourcePageMetadataView.swift`, `DraftMetadataBoardField.swift`, `SourcePageView.swift`, `SourcePageModel.swift`, `MetadataBoardModelTests.swift`, `SourcePageModelTests.swift`.
Do: D-6; the board calls `requestClear` and `requestMark` itself and `onConfirm` when they answer true; `MetadataBoardDialogs.ask(_:on:fieldID:)` replaces `askClear`; `confirm()` runs `clear` or `markUnknown` by action. Rename per Deletes. Add T-8.
Check: the two suites pass; `rg -n 'pendingDelete|confirmClear|isClearing|MetadataBoardDeleteItem|onClear:' macos/App/Features/MetadataBoard macos/App/Features/Sources macos/ProvenenciaTests/MetadataBoardModelTests.swift macos/ProvenenciaTests/SourcePageModelTests.swift` finds only `SourceNotesSection`'s own `pendingDelete` and its tests.

**STEP-5 — The control**
Files: `macos/App/DesignSystem/Recipes/ValueMark/PVValueMarkMenu.swift` *(new)*, `macos/App/Platform/L10n.swift` (`L10n.ValueMark`), `macos/App/Resources/Localizable.xcstrings`. Skills: `add-ui-component`, `add-localized-string`.
Do: D-1, D-2, with a `#Preview` of an unmarked, an unknown and a supplied control. Add T-9.
Check: the project builds; T-9 passes.

**STEP-6 — Every row carries the control and reads its mark**
Files: `MetadataBoardFocus.swift` *(new)*, `MetadataBoardView.swift`, `MetadataDetailsColumn.swift`. Skill: `add-ui-component`.
Do: the macOS table and D-8 – D-11, from the agreed board's frames.
Check: the project builds with no Swift warning; the manual check's steps 1 – 3 on the Source page.

**STEP-7 — Copy**
Files: `macos/App/Platform/L10n.swift`, `macos/App/Resources/Localizable.xcstrings`. Skill: `add-localized-string`.
Do: § 6 Strings, the rename included.
Check: `rg -n 'metadataInheritedUnknown' macos` finds nothing.

**STEP-8 — Version**
Files: `VERSION`, `core/version.go`, `MARKETING_VERSION` in `macos/Provenencia.xcodeproj/project.pbxproj`.
Do: the minor bump in the header.
Check: `scripts/check-pr.sh` prints `check-pr: PASS`.

**STEP-9 — Docs**
Files: `completed.md`, `deployment-plan.md` (map row), this plan (status, Landed note), `design/S15-D22-value-mark-control.md` → `design/archive/`, `design/README.md`.
Do: per the Definition of done.
Check: `python3 scripts/check-plan-docs.py docs/deployment-plan/spike-15/prs/S15-41-metadata-row-marks.md` reports no errors.

Commits: one per behavior. The subject is one full imperative sentence that says what changed for the researcher, ending in a period, like the rest of `git log` ("Restore list scroll after the sort is applied."). No WIP commits.

## 8. Tests

| ID | Layer | File · test | Case: input → expected | Covers |
| --- | --- | --- | --- | --- |
| T-1 | Swift | `MetadataRequirementMappingTests.swift` `aBoardEntryCarriesItsFieldsUnknownText` *(new)* | a wire entry whose field has `unknown_text` "n.p." → `field.unknownText == "n.p."`; none → "" | D-8 |
| T-2 | Go | `api/ffi/handlers/metadata_test.go` `TestGetDraftMetadataBoard` subtest "a draft value settles its mark" *(new)* | draft Provider `"FamilySearch"` + unknown → entry text "FamilySearch", mark nil; draft Provider `""` + supplied → `has_value` false or mark nil as the read answers today, recorded; draft `""` + unknown → mark unknown | D-7, D-12 |
| T-3 | Swift | `MetadataDraftHostTests.swift` `aReReadCopiesTheSettledMark` *(new)* | a draft unknown row set to "FamilySearch" with `.unknown`; the scripted re-read answers it unmarked → the row's mark is nil, `draft` sends nil; a reply that does not hold the row → the mark stays; a stale reply (after `markSaved`) → nothing copied | AC-3.1, D-7 |
| T-4 | Swift | `MetadataBoardModelTests.swift` `unknownWritesAnEmptyValue` *(new)* | a fake live host: an empty suggestion with typed text → `requestMark(.unknown)` answers false, calls `[.clearFailure, .set(id, "", .unknown), .didWrite]`, typed flag gone; a saved "Wichita" row → answers true, no call; then `markUnknown` → `.set(id, "", .unknown)`; the same rows on a host with `confirmsClear` false → written at once | AC-1.1, AC-1.2, AC-1.3, AC-1.4, D-5 |
| T-5 | Swift | `MetadataBoardModelTests.swift` `suppliedWaitsForText` *(new)* | an empty row: `.supplied` → no call, `shownMark == .supplied`; `save` with "Ashby Press" → `.set(id, "Ashby Press", .supplied)` and the wait gone; an inherited row and an unknown row: `.supplied` → `editingFieldID == id`; `cancelEdit` → wait gone, no call; `resetDrafts` after a reply that gives the waiting field a value → wait gone; `hasUnconfirmedInput` stays false while only waiting | AC-2.3, AC-2.4, AC-2.5, D-4 |
| T-6 | Swift | `MetadataBoardModelTests.swift` `removeMarkAndSuppliedWrites` *(new)* | saved "Topeka": `.supplied` → `.set("Topeka", .supplied)`; supplied row: `nil` → `.set("Topeka", nil)`; unknown row: `nil` → `.clear(id)` with no confirm; an unknown row is in `saved`, not `suggested` | AC-1.5, AC-2.1, AC-2.2 |
| T-7 | Swift | `MetadataBoardModelTests.swift` `aChoiceOnARowInEditEndsTheEdit` *(new)* | saved row in edit with typed text: `.unknown` on a draft host → edit ended, `.set("", .unknown)`; `.supplied` → the edit stays, the wait set | D-3 (§ 6 table's last row) |
| T-8 | Swift | `MetadataBoardModelTests.swift` `clearConfirmTargetsItsBoard` (renamed calls) and `markUnknownConfirmWritesOnConfirm` *(new)* | `ask(.markUnknown, on:, fieldID:)` → `pending.action == .markUnknown`, `valueText == "Wichita"`; `confirm()` → `.set(id, "", .unknown)`, `pending == nil`; a failing write keeps `pending` | AC-1.2, D-6 |
| T-9 | Swift | `macos/ProvenenciaTests/PVValueMarkMenuTests.swift` `itemsFollowTheShownMark` *(new)* | the items for nil → Unknown, Supplied enabled, no Remove; `.unknown` → Unknown disabled, Remove present; `.supplied` → Supplied disabled, Remove present (through a static `items(for:)` the view draws) | D-2 |

Must stay green: everything `scripts/check-pr.sh` runs. Most likely to break: `MetadataDraftHostParityTests` (D-7 touches the re-read), `SourcePageModelTests` (the confirm rename), `MetadataDraftHostTests.writesReReadTheRequirements`.

## 9. Definition of done

```
- [ ] Every AC in §2 is true: test name or manual check line for each
- [ ] Every T-# in §8 exists and passes
- [ ] scripts/check-pr.sh prints check-pr: PASS (gofmt, go vet, go test, Xcode tests with no Swift warning, catalog and plan-doc checks)
- [ ] No Out line was implemented; no code outside §4 / §6 was refactored
- [ ] New user-facing copy is in L10n + Localizable.xcstrings; no stale strings left
- [ ] Sweep: each renamed or deleted name `rg`'d by its old, qualified name across `.agents/`, `.cursor/rules/`, `docs/*.md` and `L10n.swift` with no hit left (`MetadataBoardDeleteItem`, `MetadataBoardDialogs.pendingDelete`, `confirmClear`, `isClearing`, `copyRequirements`, `metadataInheritedUnknown`, `MetadataBoardView` `onClear`); `scripts/check-guidance-names.py` passes (check-pr runs it)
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

1. Open a project with a Source **History of Calder County** of type Book (Author "Ashby, Ruth"; Place of publication and Publisher empty and flagged). On its page, Mark → Unknown on Place of publication: it reads "n.p." in italic, its dot goes (AC-1.1).
2. Type "Wichita" into Place of publication's edit and save; Mark → Unknown: the confirm opens; Keep value; then Mark unknown: "n.p." again. Mark → Supplied: the edit opens with "Supplied when saved"; save "Topeka": the row reads supplied.
3. Open the Book type's page, Preview against History of Calder County: the long form reads "[Topeka]", and after Place of publication is marked unknown again, "n.p.".
4. Open an Artifact of a census Source (Line "14"), Edit: Mark → Unknown on URL (no confirm): "Unknown" italic; Cancel the sheet: nothing saved. Again, Save: the Source page's Artifact row reads URL "Unknown" (AC-3.2). With the Source holding Jurisdiction "Calder County", Mark → Unknown on the Artifact's inherited Jurisdiction: a saved row with "Overrides Source: Calder County" (AC-1.7).
5. In an Artifact sheet, mark Provider unknown, then edit it to "FamilySearch" and save the row: the control shows no mark before the sheet's Save.
6. In the citation composer of a Kansas Reports Citation, open its metadata sheet: Page → Unknown reads "unpaginated", no dot; Save; the provenance sheet's citation reads "unpaginated" (AC-1.6).
7. Keyboard and VoiceOver on step 1: Tab to the control, Space, ↓, Return; focus stays on the control after the row moves to the saved list; VoiceOver reads "Place of publication, unknown: n.p." and the control "Mark Place of publication" (AC-3.3, AC-3.4).
8. Widen the window across 1600pt with a menu open and a Supplied waiting: both survive.

## 11. Risks and stop conditions

| Risk | Mitigation |
| --- | --- |
| Focus does not survive a row moving into `PVReorderableList` | D-10's board-held focus; manual check step 7 |
| A control per row is heavy on a 30-row board | The board decides its place and weight; the plan copies the agreed frames |
| The copied settled mark fights a write in flight | `copySettled` runs only on a current reply (the generation token), as requirements do; T-3's stale case |

**Stop and report if:**

- T-2 shows `GetDraftMetadataBoard` answering an unknown mark beside text (D-7 then needs an engine change, which is Out).
- The agreed board draws the control somewhere that needs a kit piece other than `PVButton` + `.pvActionMenu`, or a new kit component.
- `PVButton`'s `focus:` handle cannot hold focus on the control after its row moves between the suggestions and the saved list.
- S15-73, S15-51 or S15-66 has landed and changed `MetadataBoardSuggestionRow`, `MetadataBoardInheritedRow`, `savedRow` or `MetadataBoardView`'s parameters so a § 4 row is untrue.
- Some board host other than `SourcePageMetadataView` and `DraftMetadataBoardField` builds a `MetadataBoardView`.
- A place other than `MetadataValueText` and `MetadataDetailsColumn` draws a metadata value's text for the researcher.

## 12. Open questions

- The board's choices: the control's place in the row and its weight, the Badge or square brackets for a supplied value (D-9), and any copy change. Recommended: as the brief's VM-1 and VM-5 propose. Answered when S15-D22 is agreed; then this plan is refreshed and goes to Planned.

## 13. PR

**Title:** S15-41 — A metadata row can be marked unknown or supplied
**Body:** objective in one sentence; what shipped against US-1 – US-3; AC evidence; deviations from the plan; manual check; `Plan: docs/deployment-plan/spike-15/prs/S15-41-metadata-row-marks.md`.
