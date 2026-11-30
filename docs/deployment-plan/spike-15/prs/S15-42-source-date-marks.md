# S15-42 — The Source date can be unknown, supplied or flagged

**Status:** Landed in [#1052](https://github.com/Jake-Robins-Studios/provenencia/pull/1052) (2026-11-30)
**Spike / slice:** Spike 15 · Slice 9 — Needed fields, unknown and supplied values
**Map row:** [`../deployment-plan.md`](../deployment-plan.md#pr-map)
**Brief:** [S15-D23](../design/archive/S15-D23-source-date-marks.md), board agreed 2026-11-30
**Board:** agreed 2026-11-30 (user). [Source Detail](https://claude.ai/artifact/443NPNYmGErAmxgV1fBsFK): page *Source page*, section "Published date" (`d23-1a`, `d23-11`, `d23-10`, `d23-2`, `d23-3a`); page *Dialogs*, section "Source date" (`d23-4` – `d23-7`), "Add Source" (`d23-12`), "Copy Source" (`d23-9`). The implementer opens the link; § 6 macOS says what the frames draw. The *Dialogs* frame `add-open` still says "the Mark button under it": a stale note; `d23-12` is the design
**Depends on:** S15-43 (landed #900), S15-38 (landed #910), S15-41 (landed [#1045](https://github.com/Jake-Robins-Studios/provenencia/pull/1045)), S16-76 (landed #1032), S16-73 (landed #1019), S16-74 (landed #1038), S15-D23
**Blocks:** —
**Branch:** `s15-42-source-date-marks`
**Version bump:** minor, 0.58.0 → **0.59.0** (or the next minor after `main`'s `VERSION` when you rebase): a researcher can mark a Source's date unknown or supplied, and sees a needed date flagged ([`docs/versioning.md`](../../../versioning.md))
**Skills to load:** [`add-ffi-handler`](../../../../.agents/skills/add-ffi-handler/SKILL.md), [`add-date-value`](../../../../.agents/skills/add-date-value/SKILL.md), [`add-ui-component`](../../../../.agents/skills/add-ui-component/SKILL.md), [`add-localized-string`](../../../../.agents/skills/add-localized-string/SKILL.md), [`add-swift-test`](../../../../.agents/skills/add-swift-test/SKILL.md)
**Rules that bind:** `.cursor/rules/macos-client.mdc`, `.cursor/rules/swift-tests.mdc` (fixtures set `dateDisplayText`; Swift never computes it), `.cursor/rules/go-tests.mdc`
**Context:** map scope entry [S15-42](../deployment-plan.md#s15-42--the-source-date-can-be-unknown-supplied-or-flagged); working rules "A value can be marked unknown or supplied", "Boards flag needed fields; the engine decides the rows"; the S15-41 plan's D-1 and D-8 ([`S15-41-metadata-row-marks.md`](S15-41-metadata-row-marks.md)); [`../source-provenance-date.md`](../source-provenance-date.md); [`evidence-explained-citation-map.md` § 6.10](../evidence-explained-citation-map.md)
**Planned:** 2026-11-30 against `main` @ `b2aadc7`
**Review:** [`S15-42-source-date-marks.review.md`](S15-42-source-date-marks.review.md) — Fits with changes — Ready with changes, two rounds (round 2 after the board, 2026-11-30); every blocker Fixed; nothing open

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

- The moved kind rule's file is `macos/App/Platform/MetadataBoardMarkKind.swift`; the board's extensions (dot style, chain hint) are in `Features/MetadataBoard/MetadataBoardMarkKind+Board.swift`, since two files named `MetadataBoardMarkKind.swift` in one target fail the Xcode build ("Multiple commands produce ... MetadataBoardMarkKind.stringsdata"). The enum and `CatalogCitationRequirement.markKind(hasValue:)` are in the Platform file.
- `pvFieldFocus(_:returnAction:)`'s `returnAction` is a plain `() -> Void`, and `PVSegmentedControl` applies its Space and arrow key handlers outside the modifier, so the handle's `.focused` sits inside them (a key press reaches an ancestor's handler); behavior is the same.
- The dialog's Clear date claims the Year field, since the button now goes away when the form empties.
- Supersedes § 6 "Dialog focus" (review round 1, brief DM-1): the dialog's two boxes take focus handles as in the sheets, so Tab reaches them without Full Keyboard Access; an unknown Source's dialog opens with focus on the Unknown box.
- `SourceDateFormModel.init(context:initial:initialMark:)` gives `initialMark` a nil default, which only `openDate()` and the tests call.
- `pvFieldFocus` takes `alwaysFocusable` (default true) for S16-84's links.
- Version: 0.59.1 → 0.60.0 (`main` had moved to 0.59.1).
- T-8 awaits the workspace reload after `saveType()` (`followWorkspace`), so AC-3.4 has a test and manual check 5 only confirms it in the app.

## 1. Objective

A researcher can say that a Source's record gives no date (**Published date unknown**, cited "n.d.") or that its date was found outside the source (**Date from outside the source**, cited in square brackets), with two checkboxes above the date form in the Source date dialog and in the Add and Copy Source sheets. The Source page header reads a marked date as the citation prints it, and flags an undated Source whose type's citations need the date.

**Why now.** S15-43 stores the date's mark, S15-38 sends the date's requirement on the workspace read, and S16-73 / S16-74 put the date in both sheets with the mark carried. Nothing sets the mark yet, so bar 11's date half cannot be done.

**What stays.** The shared date form, Clear date, the dialog's frame, the sheets' other fields, the boards and their row menu, and the Sources list's and Person page's Published column.

## 2. User stories

**US-1.** As a researcher, when a record gives no date, I tick "Published date unknown" so that its citations print "n.d." and the date is not flagged.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-1.1 | The date dialog on an undated Correspondence Source; tick Published date unknown; Save | Saved with no date and `dateMark == .unknown`; the header reads "n.d." in italic with the pencil; no flag |
| AC-1.2 | The dialog on a Source dated 12 Mar 1880; tick Published date unknown | The form is disabled with 12 Mar 1880 still in it, and "Date from outside the source" is disabled; Save sends no date and `.unknown` |
| AC-1.3 | Then untick it | The form and the second box come back, 12 Mar 1880 in the form; Save would send the date with no mark |
| AC-1.4 | The dialog opened on an unknown Source; untick; Save | The Source is undated and unmarked; the header shows the flag again when the type needs the date |

**US-2.** As a researcher, when I date a record from its postmark, I tick "Date from outside the source" so that its citations print it in brackets.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-2.1 | The dialog on a Source dated 12 Mar 1880; tick Date from outside the source; Save | Saved with `.supplied`; the header reads "[12 March 1880]" (the engine's text); VoiceOver "Published date, supplied: [12 March 1880]" |
| AC-2.2 | The dialog on an undated Source; tick it | Its description reads "Enter the date below. Citations print it in [brackets]."; Save disabled until the form holds a valid date; then Save sends the date with `.supplied` |
| AC-2.3 | The dialog opened on a supplied Source | The box ticked, the date editable, Clear date on its row |
| AC-2.4 | Ticked, then Clear date | Both boxes unticked; Save sends no date and no mark |

**US-3.** As a researcher, I see that a Source's type needs a date I have not given.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-3.1 | An undated, unmarked Source whose workspace `dateRequirement` is needed with no alternatives | A solid red `PVStatusDot` before "Add published date"; hover "Needed for this type's citations"; the button speaks "Add published date, required for citation" |
| AC-3.2 | Needed with one alternative | The amber ring; spoken "…, possibly required for citation" |
| AC-3.3 | Needed and `metElsewhere`; or used; or no requirement; or dated; or unknown | No dot |
| AC-3.4 | Change the Source's type from Book to Correspondence on the page | The workspace re-reads and the dot appears without reopening the page |

**US-4.** As a researcher, I set the mark while I add or copy a Source.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-4.1 | Add Source; date 1880; tick Date from outside the source; Create | `createSource` sends 1880 with `.supplied` |
| AC-4.2 | Add Source; tick Date from outside the source with no date; Create | Created; the request sends no date with `.supplied`, which the engine settles to none (Create is not blocked) |
| AC-4.3 | Copy Source of an unknown original | Published date unknown ticked, the form disabled; Copy sends no date and `.unknown` |
| AC-4.4 | Add Source; Tab from Description | Published date unknown, Date from outside the source, Year …, then Clear date when there is a date |

## 3. Scope

| In | Covered by |
| --- | --- |
| DM-1 the two checkboxes above the date form, in the dialog and both sheets | STEP-4, STEP-5, STEP-7 |
| DM-2 – DM-6 the draft rules and the descriptions | STEP-3, STEP-5, STEP-6, STEP-7 |
| DM-7 the header reads a marked date as printed; Go sends the printed date | STEP-1, STEP-2, STEP-8 |
| DM-8, DM-9 the header's flag, following saves and type changes | STEP-2, STEP-3, STEP-8 |
| DM-W1 nothing moves at Wide | STEP-8 (manual check) |
| `PVCheckbox` takes the field focus handle, so the sheets' Tab order reaches the boxes | STEP-4 |
| The working rule "A value can be marked unknown or supplied" says the Source date uses two checkboxes (user, 2026-11-30) | STEP-10 |

| Out | Home |
| --- | --- |
| The shared date form's strings moving to `L10n.Dates` (the map's "Also") | S15-75 (user, 2026-11-30) |
| The empty-date flag on the Add and Copy sheets' date field | [`source-page-followups.md`](../../../ideas/source-page-followups.md) (user, 2026-11-30) |
| A marked date in the Sources list, the Person page's Sources section, or the Copy form's other reads of `SourceDateText.line` | [`source-page-followups.md`](../../../ideas/source-page-followups.md): `date_display_text` is already on every Source read |
| A header flag refreshed by a board edit to the date's alternative field | not planned: no seeded format offers one (Edges) |
| A citation preview | not planned (refused in this spike) |

## 4. Current state

| Area | Where | Today |
| --- | --- | --- |
| Printed form | `core/citationformat/render.go` `Display`, `shown`; `builtins.go` `LookupBuiltin`, `builtinRow`, `SourceDate` | `Display` takes `Value.UnknownText`; a built-in's unknown text ("n.d.") sits in its table row, which `Display` never reads |
| Source date value | `core/database/sources/sources.go` `CitationDate`, `CitationDateOf` | Date and settled mark, no unknown text |
| Source proto | `api/proto/engine.proto` `message Source` (fields 1–18, `date_mark = 17`) | No printed text for the date |
| Source mapping | `api/ffi/handlers/sources.go` `sourceProto` | Sends `DateMark`; every Source read and write reply goes through it |
| Precedent | `api/ffi/handlers/metadata.go` (near line 375); `GoStore.mapCitationRequirement` | `DisplayText` only when marked; the requirement mapper S15-39 built |
| Workspace read | `api/ffi/handlers/sources.go` `GetSourceWorkspace` (line 125) | Sends `DateRequirement`; Swift drops it |
| Swift Source | `macos/App/Platform/GenealogyStore.swift` `CatalogSource.dateMark` | No printed text |
| Swift workspace | `GenealogyStore.swift` `CatalogSourceWorkspace` | No `dateRequirement` |
| Store write | `GenealogyStore.swift` `setSourceDate(projectDir:userID:sourceID:date:)`; `GoStore.setSourceDate`; `FakeStore.setSourceDate` (sets `dateMark = nil`) | Sends no mark (the request has `mark = 5`), so every date save clears a stored mark (S15-43 D-6) |
| Mark kinds | `macos/App/Features/MetadataBoard/MetadataBoardMarkKind.swift` `MetadataBoardMarkKind`, `CatalogMetadataEntry.boardMarkKind`, `dotStyle`; `L10n.Sources.metadataRequirementName(field:kind:)` | The kind rule lives on the entry, in a feature folder that `Platform/L10n.swift` already reaches into |
| Printed-text rule | `macos/App/Platform/MetadataDisplayText.swift` `shown(displayText:valueText:mark:)`, `spoken(field:entry:)`; `L10n.Sources.metadataMarkedValueAccessibility(field:mark:value:)` | Engine text, else "Unknown", else the value |
| Date text | `macos/App/Platform/SourceDateText.swift` `SourceDateText.line` | Unmarked only; an unknown Source reads as undated |
| Checkbox | `macos/App/DesignSystem/Components/Checkbox/PVCheckbox.swift` `PVCheckbox(_:description:isChecked:isIndeterminate:isDisabled:)` | No focus handle, so a form's `PVFieldFocus` order cannot list it |
| Focus precedent | `macos/App/DesignSystem/Components/Button/PVButton.swift` `PVButton(…, focus:)`, `focused(_:)` (S16-83) | The kit's way for a control to take `PVFieldFocus`; `PVSegmentedControl.segment(_:)` repeats it |
| Date block | `macos/App/Features/Sources/SourceDateEditor.swift` `SourceDateEditor` | Form + Clear date; the dialog and both sheets draw it |
| Dialog | `Features/Sources/SourceDateDialog.swift` `SourceDateForm` (`clearAction`: shown when `initial != nil`); `Features/Sources/SourceDateFormModel.swift` `SourceDateFormModel` (`initial`, `draft`, `clears`, `isDirty`, `canSave`, `clear()`, `save()`) | No mark |
| Dialog opener | `Features/Sources/SourceIdentitySection.swift` `openDate()` | Passes `source.date` only |
| Header | `Features/Sources/SourcePageIdentityHeader.swift` `sourceDate`, `metaRow` (focus hand-back reads `model.source?.date == nil`) | No mark, no flag |
| Sheets | `Features/Sources/SourceFields.swift` `SourceFields` (Tab `order`, `clearDate()`); `Features/Sources/SourcesModel.swift` `SourcesModel.Draft.dateMark` ("Swift never edits it"), `sent`; `Features/Sources/SourceCopyModel.swift` (prefills `dateMark`) | The mark is carried, not editable |
| Tests | `macos/ProvenenciaTests/SourcePageModelTests.swift` `dateFormSetsChangesAndClears`, `fakeStoreSetsDateAndPublic`; `SourcesModelTests.swift`; `SourceCopyModelTests.swift`; `MetadataRequirementMappingTests.swift`; `api/ffi/handlers/sources_test.go` `TestSetSourceDate`; `core/citationformat/render_test.go` `TestDisplay` | |

**Precedent.** S15-41 (#1045): `display_text` from Go only when marked, read through `MetadataDisplayText.shown`. Copy its Go gating and its Swift reading. S16-83 gave `PVButton` its `focus:`; copy that for `PVCheckbox`.

## 5. Decisions

| ID | Decision | Why | Rejected |
| --- | --- | --- | --- |
| D-1 | The header reads a marked date from the engine: `Source.date_display_text` (19) is `citationformat.DisplayBuiltin(SourceDate, sources.CitationDate(s))` when `s.DateMark` is set, else empty (user, 2026-11-30) | S15-41 D-8: one printing rule, in Go; Swift never adds brackets | Swift brackets around `SourceDateText.line`; the header's line plus a word |
| D-2 | `DisplayBuiltin(t Target, v Value) string` takes a built-in target, sets `v.UnknownText` from its row and calls `Display` | The built-in table owns "n.d." | `UnknownText` set in `CitationDateOf` (a second home); a fallback for field targets (no caller) |
| D-3 | `setSourceDate` gains `mark: CatalogValueMark?` with no default; every caller passes one | One write for date and mark (S15-43 D-4) | A second store method for the mark |
| D-4 | The control is two `PVCheckbox`es in one group above the form, drawn by `SourceDateEditor` (board; user, 2026-11-30, amending the working rule's "One control"). The boards keep `PVValueMarkMenu` | One fact beside a whole form; the board | The Mark menu (`PVMenuButton` + `PVValueMarkMenu`) |
| D-5 | The draft holds the ticked mark and sends it; the engine settles it (Spike 16 rule "Swift carries the marks it reads"). Under Unknown (`formIsOff`) the typed date stays but the form and second box are disabled, and the date is neither sent nor validated, in the dialog and the sheets alike. Clear date empties the date and unticks both; it shows while the draft is not blank | DM-2 – DM-5; one rule for both hosts | Emptying the form on Unknown |
| D-6 | Dialog `canSave` = not saving and: `waitsForDate` → false; `formIsOff` → true; `clears`, or a blank draft whose mark differs from `initialMark` → true; else a non-blank valid date. `isDirty` adds `mark != initialMark`. A sheet's Create and Copy are not blocked by a waiting supplied box (DM-4) | The board's `dateDlgSaveBlocked` | Saving an empty supplied date from the dialog |
| D-7 | The focus wiring becomes one kit modifier, `pvFieldFocus` (Codebase fit), with the Return rules only when given a `returnAction`; `PVButton` and `PVSegmentedControl` move onto it unchanged; `PVCheckbox(focus:)` uses it without Return: Space toggles, Return stays the sheet's | The sheets' Tab order must list the boxes; a third copy is the extraction | Copying `PVButton.focused` (a third copy, and a box that takes Return) |
| D-8 | The kind rule moves to Platform as `CatalogCitationRequirement.markKind(hasValue:)` (nil where `mark(hasValue:)` is nil), with the enum, in `Platform/MetadataBoardMarkKind.swift` *(new)*; `boardMarkKind` calls it; `dotStyle` and `boardChainHint` stay in the feature file. The header draws only `.required` and `.possiblyRequired` | One kind rule for boards, header and the sheets' later flag | A header-only rule; Badge; a rename now |
| D-9 | "Has a value" for the date is `SourceDateText.line(date) != nil || dateMark == .unknown` (`SourceDateText.answered`), reading the stored, settled Source as boards read `has_value`; the header branches on `shown(s) != nil`, which agrees | Unknown answers the need | `date != nil`; a proto bool |
| D-10 | The header's pencil shows for an answered date; the focus hand-back after the dialog uses `answered` too | An unknown date is a value to edit | — |
| D-11 | `FakeStore.setSourceDate` stores the mark as sent; tests set `dateDisplayText` (without it an unknown date reads "Unknown") and `dateRequirementBySource` (read by `getSourceWorkspace`) as fixtures | `.cursor/rules/swift-tests.mdc` | Settling in the fake |
| D-12 | The first box reads "Published date unknown" (user, 2026-11-30); the rest of the copy is the board's (Strings) | "Published" is the date's one name (S15-04 D-14) | The board's "Publication date unknown" |

**Rules this plan bends.** Two working rules, both answered by the user and updated in their maps with this plan (STEP-10 checks them): Spike 16 "(Batch 8) Swift carries the marks it reads" said Add Source sends no mark (answer 2026-11-29: "Add sends none until this PR sets it"); Spike 15 "A value can be marked unknown or supplied" said S15-42 reuses `PVValueMarkMenu` (answer 2026-11-30: the Source date uses the board's two checkboxes).

## 6. Design

### Codebase fit

| New *(this PR adds)* | Kind | Closest existing | Why not reuse or extend it |
| --- | --- | --- | --- |
| `citationformat.DisplayBuiltin(t Target, v Value) string` *(new)*, `render.go` | func | `Display` | Extends it: reads the built-in's row, then calls it |
| `Source.date_display_text = 19` *(new)*, `engine.proto` | proto field | `MetadataWorkspaceEntry.display_text` | Same meaning on the Source |
| `CatalogSource.dateDisplayText: String = ""` *(new)* | field | `CatalogMetadataEntry.displayText` | — |
| `CatalogSourceWorkspace.dateRequirement: CatalogCitationRequirement? = nil` *(new)* | field | `CatalogMetadataEntry.requirement` | — |
| `macos/App/Platform/MetadataBoardMarkKind.swift` *(new)*: the enum moved, and `CatalogCitationRequirement.markKind(hasValue:) -> MetadataBoardMarkKind?` *(new)* | func | `CatalogMetadataEntry.boardMarkKind` | Its body moves here; `boardMarkKind` calls it |
| `View.pvFieldFocus(_:returnAction:)` *(new)*, `PVFieldFocus.swift`; `PVCheckbox(…, focus:)` *(new param)* | modifier, param | `PVButton.focused`, `PVSegmentedControl.segment` | The third copy is the extraction; S16-84 becomes one call |
| `SourceDateMarks` *(new)*, `macos/App/Platform/SourceDateMarks.swift`: `static func sentDate(_ date: DateValueDraft, mark: CatalogValueMark?) -> CatalogDateValueInput?` (nil for `.unknown`, else `date.value`); `static func waitsForDate(_ date: DateValueDraft, mark: CatalogValueMark?) -> Bool` (`.supplied` and blank); `static func formIsOff(_ mark: CatalogValueMark?) -> Bool` (`.unknown`: the form is disabled, not sent, not validated); `static func clear(date: inout DateValueDraft, mark: inout CatalogValueMark?)`; `static func ticked(_ box: CatalogValueMark, on: Bool) -> CatalogValueMark?` (on → the box's mark, off → nil), which both boxes' bindings call | enum | `SourceDateText` (read-only text) | Draft rules both hosts share |
| `SourceDateText.answered(_:)`, `shown(_:)` (`MetadataDisplayText.shown` over `dateDisplayText`, `line(s.date) ?? ""`, `dateMark`; nil when empty), `spokenHeader(_:)` *(new)*; `MetadataDisplayText.spoken(field:displayText:valueText:mark:)` *(new overload; the entry form calls it)* | funcs | `SourceDateText.line`, `MetadataDisplayText.spoken(field:entry:)` | Extends the date-text home and the one spoken rule |
| `SourceDateEditor` params `mark: Binding<CatalogValueMark?>?` (nil draws no boxes), `unknownFocus`, `suppliedFocus: PVFieldFocus?` *(new)* | params | `onClear`, `clearFocus` | Same shape |
| `SourceDateFormModel.mark`, `initialMark` *(new)*; `init(context:initial:initialMark:)` | members | `clears`, `clear()` | — |
| `SourcesModel.Draft.clearDate()` *(new)*; `sent` uses `SourceDateMarks.sentDate`; `validation` skips the date under `formIsOff` | members | `SourceFields.clearDate()` | The rule leaves the view; the view only claims focus |
| `SourceIdentitySection.dateFlag: MetadataBoardMarkKind?` *(new)* | computed | `typeLabel` | Reads workspace and source |
| `FakeStore.dateRequirementBySource: [String: CatalogCitationRequirement]` *(new)* | test seam | `notesBySource`, `credibilityBySource` | Same pattern |
| `macos/ProvenenciaTests/SourceDateMarksTests.swift` *(new)* | tests | `MetadataDisplayTextTests.swift` | New type |

**Builds on.** S15-39's `mapCitationRequirement`, `PVStatusDot`, `MetadataBoardMarkKind` and `metadataRequirementName`; S15-41's `MetadataDisplayText` and `metadataMarkedValueAccessibility`; S16-83's focus handle.
**Deletes.** `SourcesModel.Draft.dateMark`'s comment "Swift never edits it" and `SourceDateEditor`'s "marks control (No date, Supplied) joins it beside Clear date" (rewritten). The bodies of `PVButton.focused` and `PVSegmentedControl`'s focus wrap (moved to `pvFieldFocus`). `CatalogMetadataEntry.boardMarkKind`'s switch body (moved). The body of `SourceFields.clearDate()` but its focus claim. Nothing else becomes dead.
**Next adds.** S16-84's `PVInkLink(focus:)` is one `pvFieldFocus` call; the sheets' flag reads `GetDraftMetadataBoardResponse.date_requirement` and calls `markKind(hasValue:)`; the Sources list can read `SourceDateText.shown`; S16-84's `PVInkLink(focus:)` follows the same shape; S15-75 moves the form's strings without touching this PR's `sourceDate*` keys.

### Reach

Three new states, each checked: an unknown Source opening the dialog (`initialMark == .unknown`, `initial == nil`: first box ticked, form disabled; untick and Save leaves it undated); an unknown or supplied Source in the header (pencil branch; a fixture without `dateDisplayText` reads "Unknown"); a Copy of an unknown original (first box ticked, form disabled).

### Scale

`date_display_text` is one `Display` call per marked Source on every Source read, the Sources list included (thousands of Sources): a string build, no query. No new read, write, cache key or invalidation: the header reads the workspace already loaded, and a type change already re-reads it (`CatalogQueryRegistry` `.changedSourceType`).

### Edges

- **Assumptions.** `MetadataDisplayText.shown` treats empty engine text as unmarked or a fake; the header falls back to the line, as boards do.
- **Neighbors.** Undated and unmarked → flag when needed; unknown → "n.d.", no flag; supplied with date → brackets; supplied with no date (a sheet) → settled to none by the engine (T-2).
- **Removed inputs.** Clear date unticks both; a type change re-reads the requirement.
- **Real data.** Seeded formats read `{source.date:full}` 19 times and `{source.date:year}` 14 times in `core/database/sourcevocab/registry.go`, never in a chain, so `.possiblyRequired` occurs only in a researcher's format. A metadata write does not re-read the date's requirement, so a researcher's `{source.date|meta.x}` keeps a stale flag until the page re-reads (Out).
- **Untrusted size.** None — `Display` is capped at `MaxDisplayBytes`.

### Schema

None — S15-43 added the columns.

### Go core

| Package | Change |
| --- | --- |
| `core/citationformat` | `DisplayBuiltin` *(new)* (D-2), beside `Display` |

### FFI

`api/proto/engine.proto` `message Source`: `string date_display_text = 19;` with the comment "The date as a citation prints it when it has a mark ("n.d.", "[12 March 1880]"); empty for no mark." `sourceProto` sets it (D-1). Regenerate with `./scripts/generate-proto.sh`.

### macOS

The board's frames, in words:

| Building block | Component | Home | Notes |
| --- | --- | --- | --- |
| The two boxes | `PVCheckbox` ×2 in a `VStack(spacing: PVSpacing.space3)`, `.accessibilityElement(children: .contain)` labelled `sourceDateMarksGroup` | `SourceDateEditor`, above `DateValueEditorForm`, `PVSpacing.space6` below the group | Drawn when `mark` is set. Unknown: label `sourceDateUnknownLabel`, description `sourceDateUnknownDescription`; disabled only while a sheet saves (the host's `.disabled`). Supplied: label `sourceDateSuppliedLabel`, description `sourceDateSuppliedWaiting` when `waitsForDate`, else `sourceDateSuppliedDescription`; `isDisabled` while `.unknown`. Ticking one sets the mark, unticking sets nil. Identifiers `<prefix>.unknown`, `<prefix>.supplied` |
| Disabled form | `DateValueEditorForm` + Clear date `.disabled(mark == .unknown)` | `SourceDateEditor` | The typed date stays, dimmed by `.disabled` (d23-5) |
| Clear date | `PVButton` as today | `SourceDateEditor` | Shown while the draft is not blank (both hosts); its action calls the host's clear, which unticks both (D-5). The dialog's `clearAction` stops reading `initial` |
| Dialog focus | `FocusClaim` on `.year` on appear, only when the mark is not `.unknown` | `SourceDateForm` | The boxes take no handle in the dialog (the key loop reaches them); opened on an unknown Source nothing is claimed. Clear date's hand-off is today's |
| Header date | `Text` | `SourcePageIdentityHeader.sourceDate` | `SourceDateText.shown`; `PVColor.textSecondary` as today, italic for `.unknown` (d23-2), upright for supplied (d23-3a); `.help` the shown text; its label `spokenHeader` = `metadataMarkedValueAccessibility(field: L10n.string(sourceDateDialogTitle), …)` ("Published date, unknown: n.d.") for a marked date, else today's |
| Header flag | `PVStatusDot` (`markKind.dotStyle`) in a 14 × 20pt frame, `padding(.trailing, -2)` | in an `HStack(spacing: PVSpacing.space2)` with the Add button, dot first | `.help(sourceDateNeededHelp)`, `accessibilityHidden`; the button's label `metadataRequirementName(field: L10n.string(sourceDateAdd), kind:)` |
| Sheets | `SourceFields` | Tab `order`: `.description, .dateUnknown` while `formIsOff`; else `.description, .dateUnknown, .dateSupplied, .date`, then `.clearDate` when there is a date. A `#Preview` "Date unknown" with the box ticked over a typed date | `mark: $draft.dateMark`; `clearDate()` calls `draft.clearDate()` and claims `.date` |

States: the dialog's refused save keeps the mark; a deleted Source closes it as today. No Wide change (DM-W1).

### Strings

New, in `L10n.Sources` (the date's own copy), `Localizable.xcstrings` too:

| Key | Symbol | Value |
| --- | --- | --- |
| `sources.page.sourceDate.marksGroup` | `sourceDateMarksGroup` | "About this date" |
| `sources.page.sourceDate.unknownLabel` | `sourceDateUnknownLabel` | "Published date unknown" |
| `sources.page.sourceDate.unknownDescription` | `sourceDateUnknownDescription` | "The source gives no date. Citations print n.d." |
| `sources.page.sourceDate.suppliedLabel` | `sourceDateSuppliedLabel` | "Date from outside the source" |
| `sources.page.sourceDate.suppliedDescription` | `sourceDateSuppliedDescription` | "You found it elsewhere. Citations print it in [brackets]." |
| `sources.page.sourceDate.suppliedWaiting` | `sourceDateSuppliedWaiting` | "Enter the date below. Citations print it in [brackets]." |
| `sources.page.sourceDate.neededHelp` | `sourceDateNeededHelp` | "Needed for this type's citations" |

Reused: `metadataMarkedValueAccessibility(field:mark:value:)`, `metadataRequirementName(field:kind:)`, `sourceDateDialogTitle`, `sourceDateAdd`.

## 7. Steps

**STEP-1 — Go prints the marked date.**
Files: `core/citationformat/render.go`, `render_test.go`, `api/proto/engine.proto`, `api/ffi/handlers/sources.go`, `sources_test.go`, the generated `api/proto/engine/*.pb.go` and `macos/App/Platform/Generated/engine.pb.swift`. Skill: `add-ffi-handler`. Work on a macOS host with Xcode and `protoc` (every step's check needs one of them).
Do: D-1, D-2; T-1, T-2.
Check: `./scripts/generate-proto.sh`; `CGO_ENABLED=1 go test -tags fts5 ./core/citationformat/ ./api/ffi/handlers/` passes.

**STEP-2 — Swift carries the printed date, the requirement and the mark.**
Files: `GenealogyStore.swift`, `GoStore.swift` (`mapSource`, `getSourceWorkspace`, `setSourceDate` sets `req.mark = mark.wire` when non-nil), `FakeStore.swift`, the test call sites of `setSourceDate` (`SourcesModelTests`, `SourcePageModelTests`) and the stub conformer `OnboardingModelTests.swift` (line 406). Skill: `add-swift-test`.
Do: D-3, D-11.
Check: `xcodebuild test -project macos/Provenencia.xcodeproj -scheme Provenencia -destination 'platform=macOS' -only-testing:ProvenenciaTests/SourcePageModelTests` passes.

**STEP-3 — The rules and their copy.**
Files: `L10n.swift`, `Localizable.xcstrings` (Strings), `Platform/SourceDateMarks.swift` *(new)*, `Platform/SourceDateText.swift`, `Platform/MetadataDisplayText.swift`, `Platform/MetadataBoardMarkKind.swift` *(new)*, `Features/MetadataBoard/MetadataBoardMarkKind.swift`, `ProvenenciaTests/SourceDateMarksTests.swift` *(new)*, `MetadataRequirementMappingTests.swift`. Skill: `add-localized-string`.
Do: Strings; D-5's `SourceDateMarks`, D-8, D-9, D-12; T-3, T-4.
Check: those suites pass.

**STEP-4 — One focus modifier; the checkbox takes the handle.**
Files: `PVFieldFocus.swift` (the modifier; its doc lists `PVCheckbox` among kit fields), `PVButton.swift`, `PVSegmentedControl.swift`, `PVCheckbox.swift`, `macos/App/DesignSystem/README.md` (Checkbox and ValueMark rows: the Source date uses two checkboxes). Skill: `add-ui-component`.
Do: D-7.
Check: the app builds; every existing `PVCheckbox` call compiles unchanged; the PVButton and segmented-control focus tests in `ProvenenciaTests` pass.

**STEP-5 — The date block draws the boxes.**
Files: `SourceDateEditor.swift`, `SourceDateDialog.swift` (`clearAction`).
Do: macOS rows "The two boxes" – "Clear date".
Check: the app builds; the `#Preview`s of `SourceFields` render.

**STEP-6 — The dialog holds the mark.**
Files: `SourceDateFormModel.swift`, `SourceDateDialog.swift`, `SourceIdentitySection.swift` (`openDate` passes `source.dateMark`), `SourcePageModelTests.swift`.
Do: D-5, D-6; T-5.
Check: `SourcePageModelTests` passes.

**STEP-7 — The sheets edit the mark.**
Files: `SourcesModel.swift`, `SourceFields.swift`, `SourcesModelTests.swift`, `SourceCopyModelTests.swift`.
Do: macOS row "Sheets"; T-6, T-7.
Check: `SourcesModelTests`, `SourceCopyModelTests` pass.

**STEP-8 — The header reads and flags.**
Files: `SourcePageIdentityHeader.swift`, `SourceIdentitySection.swift`, `SourcePageModelTests.swift`.
Do: D-8 – D-10; header rows; T-8.
Check: `SourcePageModelTests` passes; manual check 1–3.

**STEP-9 — Version.**
Files: `VERSION`, `core/version.go`, `MARKETING_VERSION` in `macos/Provenencia.xcodeproj/project.pbxproj`.
Check: `scripts/check-pr.sh` prints `check-pr: PASS`.

**STEP-10 — Docs**
Files: `docs/deployment-plan/spike-15/completed.md`, `deployment-plan.md` (map row; the working rule reads as amended), this plan (status), `design/S15-D23-source-date-marks.md` → `design/archive/`, `design/README.md`, `.agents/skills/add-date-value/SKILL.md` (the dialog and sheets set the mark), `docs/deployment-plan/spike-15/source-provenance-date.md`.
Do: per the Definition of done.
Check: `python3 scripts/check-plan-docs.py` on the changed docs reports no errors.

Commits: one per behavior. The subject is one full imperative sentence that says what changed for the researcher, ending in a period ("Mark a Source's date unknown or found outside the source."). No WIP commits.

## 8. Tests

| ID | Layer | File · test | Case: input → expected | Covers |
| --- | --- | --- | --- | --- |
| T-1 | Go | `core/citationformat/render_test.go` `TestDisplayBuiltin` *(new)* | `SourceDate` + 12 Mar 1880 supplied → "[12 March 1880]"; `SourceDate` unknown → "n.d."; `SourceTitle` unknown → "" | D-2 |
| T-2 | Go | `api/ffi/handlers/sources_test.go` `TestSetSourceDate` subtests *(new)* | supplied 1880-03-12 → `DateDisplayText` "[12 March 1880]"; unknown, no date → "n.d."; plain date → ""; supplied with no date → no mark, "" | D-1, AC-1.1, AC-2.1, AC-4.2 |
| T-3 | Swift | `SourceDateMarksTests` `rules` *(new)* | `ticked(.unknown, on: true)` → `.unknown`, `on: false` → nil; `formIsOff(.unknown)` → true; `sentDate(1880, .unknown)` → nil; `sentDate(1880, .supplied)` → 1880; `waitsForDate(blank, .supplied)` → true, `(1880, .supplied)` → false; `clear` → blank, nil | D-5, AC-1.2, AC-2.4 |
| T-4 | Swift | `SourceDateMarksTests` `headerText` *(new)*; `MetadataRequirementMappingTests` | `shown` with `dateDisplayText` "n.d." and `.unknown` → "n.d."; `answered` for unknown → true; `spokenHeader` supplied → "Published date, supplied: [12 March 1880]"; `markKind(hasValue:)` equals `boardMarkKind` for every existing case | D-8, D-9, AC-2.1 |
| T-5 | Swift | `SourcePageModelTests` `dateFormMarks` *(new)* | AC-1.1, AC-1.2, AC-1.3, AC-1.4, AC-2.2, AC-2.3, AC-2.4 on the fake: the store's Source after each save; `canSave`/`isDirty` per D-6 | AC-1.1, AC-1.2, AC-1.3, AC-1.4, AC-2.2, AC-2.3, AC-2.4, D-6 |
| T-6 | Swift | `SourcesModelTests` `draftDateMark` *(new)* | 1880 + `.unknown` → `sent.date == nil`, `sent.dateMark == .unknown`; 1880 + `.supplied` → both sent; blank + `.supplied` → no date, `.supplied`; month 13 + `.unknown` → `validation.isValid`; `clearDate()` → blank, nil | AC-4.1, AC-4.2, D-5 |
| T-7 | Swift | `SourceCopyModelTests` `copyKeepsUnknownDate` *(new)* | original `.unknown` → draft `.unknown`; copy sends no date and `.unknown` | AC-4.3 |
| T-8 | Swift | `SourcePageModelTests` `dateFlagFollowsRequirement` *(new)* | needed/no alternatives/undated → `.required`; one alternative → `.possiblyRequired`; `metElsewhere`, used, nil, dated, unknown → nil; the fake's requirement set for the Source, then `saveType()` to another type and the workspace query's reload awaited → the re-read workspace's flag (if the suite has no way to await that reload, AC-3.4 rests on manual check 5; say so in the PR) | AC-3.1, AC-3.2, AC-3.3, AC-3.4 |

Must stay green: everything `scripts/check-pr.sh` runs. Most likely to break: `MetadataRequirementMappingTests`, the `SourcePageModelTests` date tests, anything building a `PVCheckbox`.

## 9. Definition of done

```
- [ ] Every AC in §2 is true: test name or manual check line for each
- [ ] Every T-# in §8 exists and passes
- [ ] scripts/check-pr.sh prints check-pr: PASS (gofmt, go vet, go test, Xcode tests with no Swift warning, catalog and plan-doc checks)
- [ ] No Out line was implemented; no code outside §4 / §6 was refactored
- [ ] New user-facing copy is in L10n + Localizable.xcstrings; no stale strings left
- [ ] Sweep: each renamed or deleted name `rg`'d by its old, qualified name across `.agents/`, `.cursor/rules/`, `docs/*.md` and `L10n.swift` with no hit left; `scripts/check-guidance-names.py` passes (check-pr runs it)
- [ ] Every row of **Rules this plan bends** has the user's answer, and its rule is updated
- [ ] UI matches the board and the brief inventory; no new kit primitive
- [ ] Version bump as the header says (VERSION, core/version.go, MARKETING_VERSION together)
- [ ] This plan: Status → Landed in #N (date); a Landed note lists every difference from the plan
- [ ] deployment-plan.md: map row status; completed.md: one short paragraph of what shipped
- [ ] Brief moved to design/archive/ and design/README.md updated
- [ ] Domain doc: `docs/deployment-plan/spike-15/source-provenance-date.md` says the date can be marked in the dialog and both sheets; `add-date-value` and `macos/App/DesignSystem/README.md` (Checkbox) updated; the working rule "A value can be marked unknown or supplied" reads as amended; `rg "go(es)? back unchanged|never edits it|S15-42 reuses it|Add Source sends no mark|reaches both sheets"` across `.agents/`, `.cursor/rules/`, `docs/` finds no stale Source-date line
- [ ] PR description: what shipped, AC evidence, deviations, manual check
```

## 10. Manual check

1. A Correspondence Source, undated: the red dot before "Add published date"; hover "Needed for this type's citations"; VoiceOver "Add published date, required for citation". (AC-3.1)
2. Open the dialog, type 12 Mar 1880, tick Date from outside the source, Save: the header reads "[12 March 1880]". Make a Citation on it and open the provenance sheet: it cites "[12 March 1880]". (AC-2.1, bar 11)
3. Reopen, tick Published date unknown: the form dims with the date in it. Save: the header reads "n.d." in italic, no dot; the citation prints "n.d.". (AC-1.1, AC-1.2)
4. Reopen, untick, Save: the dot is back. (AC-1.4)
5. Change the type to Book: the dot goes. (AC-3.3, AC-3.4)
6. Add Source with a date and the outside box ticked, Create; Copy Source of the unknown Source: its box is ticked and the form disabled, and Tab from Description stops on that box. Untick it: Tab goes through both boxes into Year. In the Source date dialog, Tab reaches both boxes, and on an unknown Source focus starts on the first box. (AC-4.1, AC-4.3, AC-4.4)
7. Widen the window past 1600pt with the dialog open and a box ticked: nothing moves. (DM-W1)

## 11. Risks and stop conditions

| Risk | Mitigation |
| --- | --- |
| The header changes date style between unmarked ("12 Mar 1880") and supplied ("[12 March 1880]") | The user chose the printed form (D-1); the board draws both |
| `.disabled` on the form does not dim the typed date | Stop: the board's d23-5 keeps it visible and dimmed |

**Stop and report if:**

- `sourceProto` is not the one mapping for every Source reply.
- `PVCheckbox` cannot take `focus:` without changing an existing call site.
- `MetadataBoardMarkKind` changed shape on `main`.
- A board frame and an AC disagree.
- A seeded format chains `{source.date}` with another option on `main`.

## 12. Open questions

None.

## 13. PR

**Title:** S15-42 — The Source date can be unknown, supplied or flagged
**Body:** objective in one sentence; what shipped against each US; AC evidence; deviations from the plan; manual check; `Plan: docs/deployment-plan/spike-15/prs/S15-42-source-date-marks.md`.
