# S15-42 — The Source date can be unknown, supplied or flagged

**Status:** Blocked — on board S15-D23
**Spike / slice:** Spike 15 · Slice 9 — Needed fields, unknown and supplied values
**Map row:** [`../deployment-plan.md`](../deployment-plan.md#pr-map)
**Brief:** [S15-D23](../design/S15-D23-source-date-marks.md), board not agreed yet
**Board:** — (filled in when the board is agreed: the Source Detail board, page *Source page* header and date dialog, page *Dialogs* sections "Add Source" and "Copy Source")
**Depends on:** S15-43 (landed #900), S15-38 (landed #910), S15-41 (landed [#1045](https://github.com/Jake-Robins-Studios/provenencia/pull/1045)), S16-76 (landed #1032), S16-73 (landed #1019), S16-74 (landed #1038), S15-D23
**Blocks:** —
**Branch:** `s15-42-source-date-marks`
**Version bump:** minor, 0.58.0 → **0.59.0** (or the next minor after `main`'s `VERSION` when you rebase): a researcher can mark a Source's date unknown or supplied, and sees a needed date flagged ([`docs/versioning.md`](../../../versioning.md))
**Skills to load:** [`add-ffi-handler`](../../../../.agents/skills/add-ffi-handler/SKILL.md), [`add-date-value`](../../../../.agents/skills/add-date-value/SKILL.md), [`add-ui-component`](../../../../.agents/skills/add-ui-component/SKILL.md), [`add-localized-string`](../../../../.agents/skills/add-localized-string/SKILL.md), [`add-swift-test`](../../../../.agents/skills/add-swift-test/SKILL.md)
**Rules that bind:** `.cursor/rules/macos-client.mdc`, `.cursor/rules/swift-tests.mdc` (fixtures set `dateDisplayText`; Swift never computes it), `.cursor/rules/go-tests.mdc`
**Context:** map scope entry [S15-42](../deployment-plan.md#s15-42--the-source-date-can-be-unknown-supplied-or-flagged); working rules "A value can be marked unknown or supplied", "Boards flag needed fields; the engine decides the rows"; the S15-41 plan's D-1 and D-8 ([`S15-41-metadata-row-marks.md`](S15-41-metadata-row-marks.md)); [`../source-provenance-date.md`](../source-provenance-date.md); [`evidence-explained-citation-map.md` § 6.10](../evidence-explained-citation-map.md)
**Planned:** 2026-11-30 against `main` @ `b2aadc7`
**Review:** [`S15-42-source-date-marks.review.md`](S15-42-source-date-marks.review.md) — Fits with changes — Not ready (blocked on the board), one round; every finding Fixed; round 2 after the board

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

A researcher can say that a Source's record gives no date (**No date**, cited "n.d.") or that its date was taken from elsewhere (**Supplied**, cited in square brackets), in the Source date dialog and in the Add and Copy Source sheets. The Source page header reads a marked date as the citation prints it, and flags an undated Source whose type's citations need the date.

**Why now.** S15-43 stores the date's mark and sends it, S15-38 sends the date's requirement on the workspace read, S15-41 built the mark choice, and S16-73 / S16-74 put the date in both sheets with the mark carried. Nothing sets the mark yet, so bar 11's date half cannot be done.

**What stays.** The shared date form, Clear date, the dialog's copy and width, the sheets' other fields, the boards, and the Sources list's and Person page's Published column (an unknown date reads "Undated" there).

## 2. User stories

**US-1.** As a researcher, when a record gives no date, I mark its Source's date No date so that its citations print "n.d." and the date is not flagged.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-1.1 | The date dialog on an undated Correspondence Source; Mark → No date; Save | The Source is saved with no date and `dateMark == .unknown`; the header reads "n.d." in italic with the pencil; no flag |
| AC-1.2 | The dialog on a Source dated 1880; No date | The form empties; caption "Marked no date: the record gives none."; Clear date gone; Save sends no date and `.unknown` |
| AC-1.3 | After No date, type Year 1881 | The caption goes and the menu shows no mark; Save sends 1881 with the held `.unknown`, which the engine settles to a plain date |
| AC-1.4 | The dialog opened on an unknown Source; Mark → Remove mark; Save | The Source is undated and unmarked; the header shows the flag again when the type needs the date |

**US-2.** As a researcher, when I date a record from its postmark, I mark the date Supplied so that its citations print it in brackets.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-2.1 | The dialog on a Source dated 12 Mar 1880; Mark supplied; Save | Saved with `.supplied`; the header reads "[12 March 1880]" (the engine's text); VoiceOver "Published date, supplied: [12 March 1880]" |
| AC-2.2 | The dialog on an undated Source; Mark supplied | Year focused; caption "Supplied when saved"; Save disabled until the form holds a valid date; then Save sends the date with `.supplied` |
| AC-2.3 | The dialog opened on a supplied Source | The date, caption "Marked supplied: the date is not on the record.", the menu's Mark supplied disabled, Remove mark offered |
| AC-2.4 | Supplied chosen, then Clear date | The mark is nil; the clears caption alone shows |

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
| AC-4.1 | Add Source; date 1880; Mark supplied; Create | `createSource` sends `dateMark == .supplied` |
| AC-4.2 | Copy Source of an unknown original | The date field shows the empty form with the No date caption; Copy sends `.unknown` |
| AC-4.3 | Add Source; Tab from the date form | Focus goes Year … Mark, then Clear date when there is a date |

## 3. Scope

| In | Covered by |
| --- | --- |
| DM-1 the Mark control under the date form, in the dialog and both sheets | STEP-4, STEP-5, STEP-7 |
| DM-2 – DM-6 the draft rules and captions | STEP-3, STEP-5, STEP-6, STEP-7 |
| DM-7 the header reads a marked date as printed; Go sends the printed date | STEP-1, STEP-2, STEP-8 |
| DM-8, DM-9 the header's flag, following saves and type changes | STEP-2, STEP-3, STEP-8 |
| DM-W1 nothing moves at Wide | STEP-8 (manual check) |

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
| Precedent in Go | `api/ffi/handlers/metadata.go` (line 375) | `DisplayText` = `citationformat.Display(…)` only when the value has a mark |
| Workspace read | `api/ffi/handlers/sources.go` `GetSourceWorkspace` (line 125) | Sends `DateRequirement`; Swift drops it |
| Swift Source | `macos/App/Platform/GenealogyStore.swift` `CatalogSource.dateMark` | No printed text |
| Swift workspace | `GenealogyStore.swift` `CatalogSourceWorkspace` | No `dateRequirement` |
| Store write | `GenealogyStore.swift` `setSourceDate(projectDir:userID:sourceID:date:)`; `GoStore.setSourceDate`; `FakeStore.setSourceDate` (sets `dateMark = nil`) | Sends no mark, so every date save clears a stored mark (S15-43 D-6) |
| Mapping | `macos/App/Platform/GoStore.swift` `mapSource`, `getSourceWorkspace`, `mapCitationRequirement` | `mapCitationRequirement` exists (S15-39) |
| Mark kinds | `macos/App/Features/MetadataBoard/MetadataBoardMarkKind.swift` `MetadataBoardMarkKind`, `CatalogMetadataEntry.boardMarkKind`, `dotStyle`; `L10n.Sources.metadataMarkName`, `metadataRequirementName(field:kind:)` | The kind rule lives on the entry, in a feature folder that `Platform/L10n.swift` already reaches into |
| Requirement rule | `GenealogyStore.swift` `CatalogCitationRequirement.mark(hasValue:)` | The one mark rule |
| Printed-text rule | `macos/App/Platform/MetadataDisplayText.swift` `MetadataDisplayText.shown(displayText:valueText:mark:)` | Engine text, else "Unknown", else the value |
| Date text | `macos/App/Platform/SourceDateText.swift` `SourceDateText.line` | Unmarked only; an unknown Source reads as undated |
| Mark recipe | `macos/App/DesignSystem/Recipes/ValueMark/PVValueMarkMenu.swift` `PVValueMarkMenu.items(shown:identifierPrefix:onChoose:)` | Unknown item titled "Mark unknown" only |
| Menu button | `macos/App/DesignSystem/Components/ContextMenu/PVMenuButton.swift` `PVMenuButton` | Kit; takes `focus:`, `menuEdge:` |
| Date block | `macos/App/Features/Sources/SourceDateEditor.swift` `SourceDateEditor` | Form + Clear date; the dialog and both sheets draw it |
| Dialog | `Features/Sources/SourceDateDialog.swift` `SourceDateForm`; `Features/Sources/SourceDateFormModel.swift` `SourceDateFormModel` (`initial`, `draft`, `clears`, `isDirty`, `canSave`, `clear()`, `save()`) | No mark |
| Dialog opener | `Features/Sources/SourceIdentitySection.swift` `openDate()` | Passes `source.date` only |
| Header | `Features/Sources/SourcePageIdentityHeader.swift` `sourceDate`, `metaRow` (focus hand-back reads `model.source?.date == nil`) | No mark, no flag |
| Sheets | `Features/Sources/SourceFields.swift` `SourceFields` (Tab `order`, `clearDate()`); `Features/Sources/SourcesModel.swift` `SourcesModel.Draft.dateMark` ("Swift never edits it"); `Features/Sources/SourceCopyModel.swift` (prefills `dateMark`) | The mark is carried, not editable |
| Tests | `macos/ProvenenciaTests/SourcePageModelTests.swift` `dateFormSetsChangesAndClears`, `fakeStoreSetsDateAndPublic`; `SourcesModelTests.swift` (line 247); `PVValueMarkMenuTests.swift`; `MetadataRequirementMappingTests.swift`; `api/ffi/handlers/sources_test.go` `TestSetSourceDate`; `core/citationformat/render_test.go` `TestDisplay` | |

**Precedent.** S15-41 (#1045): `display_text` from Go only when marked, read through `MetadataDisplayText.shown`, and `PVValueMarkMenu` in a `PVMenuButton`. Copy its Go gating and its Swift reading; do not copy its board row menu (`MetadataBoardRowMenu`) or its live-write confirm: the date's writes are drafts.

## 5. Decisions

| ID | Decision | Why | Rejected |
| --- | --- | --- | --- |
| D-1 | The header reads a marked date from the engine: `Source.date_display_text` (19) is `citationformat.DisplayBuiltin(SourceDate, sources.CitationDate(s))` when `s.DateMark` is set, else empty (user, 2026-11-30) | S15-41 D-8: one printing rule, in Go; Swift never adds brackets | Swift brackets around `SourceDateText.line`; the header's line plus a word |
| D-2 | `DisplayBuiltin(t Target, v Value) string` takes a built-in target, sets `v.UnknownText` from its row and calls `Display` | The built-in table owns "n.d." | `UnknownText` set in `CitationDateOf` (a second home for "n.d."); a fallback for field targets (no caller) |
| D-3 | `setSourceDate` gains `mark: CatalogValueMark?` with no default; every caller passes one | One write for date and mark (S15-43 D-4); no caller can forget it | A second store method for the mark |
| D-4 | Every date-draft rule is a pure function in `SourceDateMarks` (Codebase fit): choosing a mark, clearing, the mark the draft shows, and the one caption; the dialog model and `SourcesModel.Draft` call it; `SourceDateEditor` draws the caption the host passes | Two hosts, one rule, one caption slot | The rule in the editor's `onChange`; a draft type replacing `Draft.date` (churns every `draft.date` call site) |
| D-5 | The draft holds the mark the researcher chose and sends it; the engine settles it (working rule "(Batch 8) Swift carries the marks it reads"). No date empties the date; Clear date empties the date and drops the mark (both are the researcher's choices). A No date held under a typed date shows as no mark (`shown`), display only. Clear date shows while the draft is not blank, in the dialog as in the sheets. Supplied on a blank date focuses Year; a sheet's Create is not disabled by it (DM-4) | DM-2 – DM-4; Swift decides no mark from typed text | Dropping `.unknown` from the draft when a date is typed (a Swift copy of `valuemark.Settle`) |
| D-6 | Dialog: `canSave` = not saving and either a non-blank valid date, or a blank draft whose `shown` mark is not `.supplied` and that differs from the opening (`clears`, or `shown` ≠ `initialMark`); `isDirty` also compares `shown` with `initialMark`; Save sends date nil whenever the draft is blank, and the held mark | A waiting Supplied cannot save an empty date in the dialog | Saving an empty supplied date (the engine drops the mark silently) |
| D-7 | The control is `PVMenuButton` ghost `.sm`, title "Mark", `menuEdge: .leading`, leading in the Clear date row; items `PVValueMarkMenu.items(…, unknownTitle: L10n.Sources.sourceDateMarkUnknown)` | Brief inventory; S15-41 named the `unknownTitle` slot | The boards' icon-only "⋮" |
| D-8 | The kind rule moves to Platform: `MetadataBoardMarkKind` and `CatalogCitationRequirement.markKind(hasValue:)` *(new)* in `macos/App/Platform/MetadataBoardMarkKind.swift`; `boardMarkKind` calls it; `dotStyle` and `boardChainHint` stay in the feature file. The header draws only `.required` and `.possiblyRequired` | One kind rule for boards, header and the sheets' later flag, beside `mark(hasValue:)` | A header-only rule; Badge; renaming the kind now (churn) |
| D-9 | "Has a value" for the date is `SourceDateText.line(date) != nil || dateMark == .unknown` (`SourceDateText.answered`), reading the stored, settled Source as boards read `has_value`; the header branches on `shown(s) != nil`, which agrees with it | Unknown answers the need (working rule) | `date != nil`; a proto bool for one Swift expression |
| D-10 | The header's pencil shows for an answered date; the focus hand-back after the dialog uses `answered` too | An unknown date is a value to edit | — |
| D-11 | `FakeStore.setSourceDate` stores the mark as sent; tests set `dateDisplayText` (without it an unknown date reads "Unknown", as on the boards) and `dateRequirementBySource` (read by `getSourceWorkspace`) as fixtures | `.cursor/rules/swift-tests.mdc` | Settling in the fake |

**Rules this plan bends.** None.

## 6. Design

### Codebase fit

| New *(this PR adds)* | Kind | Closest existing | Why not reuse or extend it |
| --- | --- | --- | --- |
| `citationformat.DisplayBuiltin(t Target, v Value) string` *(new)*, `render.go` | func | `Display` | Extends it: reads the built-in's row, then calls it |
| `Source.date_display_text = 19` *(new)*, `engine.proto` | proto field | `MetadataWorkspaceEntry.display_text` | Same meaning on the Source |
| `CatalogSource.dateDisplayText: String = ""` *(new)* | field | `CatalogMetadataEntry.displayText` | — |
| `CatalogSourceWorkspace.dateRequirement: CatalogCitationRequirement? = nil` *(new)* | field | `CatalogMetadataEntry.requirement` | — |
| `macos/App/Platform/MetadataBoardMarkKind.swift` *(new)*: the enum moved, and `CatalogCitationRequirement.markKind(hasValue:) -> MetadataBoardMarkKind?` *(new)* | func | `CatalogMetadataEntry.boardMarkKind` | Its body moves here; `boardMarkKind` calls it |
| `SourceDateMarks` *(new)*, `macos/App/Platform/SourceDateMarks.swift`: `enum Caption { case clears, unknown, supplied, suppliedWaiting }`; `static func choose(_ chosen: CatalogValueMark?, date: inout DateValueDraft, mark: inout CatalogValueMark?)` (`.unknown` also empties the date); `static func clear(date: inout DateValueDraft, mark: inout CatalogValueMark?)`; `static func shown(mark: CatalogValueMark?, date: DateValueDraft) -> CatalogValueMark?` (nil for `.unknown` over a non-blank date); `static func caption(mark: CatalogValueMark?, date: DateValueDraft, clears: Bool) -> Caption?` | enum | `SourceDateText` (read-only text) | Draft rules, not display |
| `SourceDateText.answered(_ s: CatalogSource) -> Bool`, `shown(_ s: CatalogSource) -> String?` (`MetadataDisplayText.shown` over `dateDisplayText`, `line(s.date) ?? ""`, `dateMark`; nil when empty), `spokenHeader(_ s: CatalogSource) -> String?` *(new)*; `MetadataDisplayText.spoken(field:displayText:valueText:mark:)` *(new overload; the entry form calls it)* | funcs | `SourceDateText.line`, `MetadataDisplayText.spoken(field:entry:)` | Extends the one date-text home and the one spoken rule |
| `PVValueMarkMenu.items(…, unknownTitle: LocalizedStringResource = L10n.ValueMark.unknown, …)` *(new param)* | param | — | S15-41's named slot |
| `SourceDateEditor` params `mark: CatalogValueMark?`, `onChooseMark: (@MainActor (CatalogValueMark?) -> Void)?`, `markFocus: PVFieldFocus?` *(new)* | params | `onClear`, `clearFocus` | Same shape |
| `SourceDateFormModel.mark`, `initialMark`, `chooseMark(_:)` *(new)*; `init(context:initial:initialMark:)` | members | `clears`, `clear()` | — |
| `SourcesModel.Draft.chooseDateMark(_:)`, `clearDate()` *(new)*, each calling `SourceDateMarks` | members | `SourceFields.clearDate()` | The rule leaves the view; the view only claims focus |
| `SourceIdentitySection.dateFlag: MetadataBoardMarkKind?` *(new)* | computed | `typeLabel` | Reads workspace and source |
| `FakeStore.dateRequirementBySource: [String: CatalogCitationRequirement]` *(new)* | test seam | `notesBySource`, `credibilityBySource` | Same pattern |
| `macos/ProvenenciaTests/SourceDateMarksTests.swift` *(new)* | tests | `MetadataDisplayTextTests.swift` | New type |

**Builds on.** S15-41's `PVValueMarkMenu` and `PVMenuButton`; S15-39's `mapCitationRequirement`, `PVStatusDot`, `MetadataBoardMarkKind` and `metadataRequirementName`; `MetadataDisplayText` and `metadataMarkedValueAccessibility`.
**Deletes.** `SourcesModel.Draft.dateMark`'s comment "Swift never edits it" (rewritten). `CatalogMetadataEntry.boardMarkKind`'s switch body (moved). The body of `SourceFields.clearDate()` but its focus claim. The dialog's own clears `PVCallout` in `SourceDateForm` (the editor draws `Caption.clears`). Nothing else becomes dead.
**Next adds.** The sheets' flag reads `GetDraftMetadataBoardResponse.date_requirement` and calls `markKind(hasValue:)`; the Sources list can read `SourceDateText.shown`; S15-75 moves the form's strings without touching this PR's `sourceDate*` keys.

### Reach

| New path or state | Destination | Checked |
| --- | --- | --- |
| An unknown Source opening the date dialog | `SourceDateFormModel` with `initial == nil`, `initialMark == .unknown` | No Clear date (nothing to clear); Remove mark is the way back to undated |
| An unknown or supplied Source in the header | `SourcePageIdentityHeader.sourceDate` | Pencil branch; fake fixtures without `dateDisplayText` read "Unknown" / the plain line |
| A Copy of an unknown original | `SourceFields` → `SourceDateEditor` | Blank form, caption, no Clear date |

### Scale

`date_display_text` is one `Display` call per marked Source on every Source read, the Sources list included (thousands of Sources): a string build, no query. No new read, write, cache key or invalidation: the header reads the workspace already loaded, and a type change already re-reads it (`CatalogQueryRegistry` `.changedSourceType`).

### Edges

- **Assumptions.** `MetadataDisplayText.shown` assumes an empty engine text means unmarked or a fake; the header falls back to the line, as boards do.
- **Neighbors.** Undated and unmarked → flag when needed; unknown → "n.d.", no flag; supplied with date → brackets; a supplied mark sent with no date is settled to none by the engine (T-2).
- **Removed inputs.** Clear date drops the mark (D-5); a type change re-reads the requirement.
- **Real data.** Seeded formats read `{source.date:full}` 19 times and `{source.date:year}` 14 times in `core/database/sourcevocab/registry.go`, never in a chain, so `.possiblyRequired` occurs only in a researcher's format. A metadata write does not re-read the date's requirement, so a researcher's chain `{source.date|meta.x}` keeps a stale flag until the page re-reads (Out).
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

| Building block | Component | Home | Notes |
| --- | --- | --- | --- |
| Mark control | `PVMenuButton` | `SourceDateEditor` | D-7; identifier `<prefix>.mark` on the editor's prefix (`sources.page.sourceDate.mark`, `sources.add.date.mark`); no focus handle in the dialog (the key loop reaches it); after a choice focus returns to it as `PVMenuButton` does; items `<prefix>.valueMark.unknown`, `.supplied`, `.remove`; spoken label `L10n.Sources.sourceDateMarkLabel` via `.accessibilityLabel` |
| Clear date row | `HStack` | `SourceDateEditor` | Drawn while `onChooseMark` or `onClear` is set: Mark leading, `Spacer`, Clear date trailing |
| Mark caption | `PVCallout(compact: true, announces: true)` | `SourceDateEditor`, under the row | `caption:` *(new param)* the host passes from `SourceDateMarks.caption` (the dialog with `clears`, the sheets with `false`); identifier `<prefix>.caption`; the dialog's `sources.page.sourceDate.clearsCaption` identifier is kept for `.clears` |
| Waiting focus | `yearFocus?.focus()` | `SourceDateEditor` | After Supplied on a blank date |
| Header date | `Text` | `SourcePageIdentityHeader.sourceDate` | `SourceDateText.shown`; `PVColor.textSecondary` as today, italic for `.unknown`; the label `spokenHeader` = `metadataMarkedValueAccessibility(field: L10n.string(sourceDateDialogTitle), …)` ("Published date, unknown: n.d.") for a marked date, else today's |
| Header flag | `PVStatusDot` 20pt square | before the Add button | `.help(sourceDateNeededHelp)`, `accessibilityHidden`; the button's label `metadataRequirementName(field: L10n.string(sourceDateAdd), kind:)` ("Add published date, required for citation") |
| Sheets | `SourceFields` | Tab `order`: `.description, .date, .dateMark` then `.clearDate` when there is a date | `onChooseMark: { draft.chooseDateMark($0) }`; `clearDate()` calls `draft.clearDate()` and claims `.date` |

States: the dialog's refused save keeps the mark; a deleted Source closes it as today. Accessibility: § 2.1 of the brief.

### Strings

New, in `L10n.Sources` (the date's own copy), `Localizable.xcstrings` too:

| Key | Symbol | Value |
| --- | --- | --- |
| `sources.page.sourceDate.mark` | `sourceDateMark` | "Mark" |
| `sources.page.sourceDate.markLabel` | `sourceDateMarkLabel` | "Mark published date" |
| `sources.page.sourceDate.markUnknown` | `sourceDateMarkUnknown` | "No date" |
| `sources.page.sourceDate.unknownCaption` | `sourceDateUnknownCaption` | "Marked no date: the record gives none." |
| `sources.page.sourceDate.suppliedCaption` | `sourceDateSuppliedCaption` | "Marked supplied: the date is not on the record." |
| `sources.page.sourceDate.neededHelp` | `sourceDateNeededHelp` | "Needed for this type's citations" |

Reused: `L10n.ValueMark.supplied`, `.remove`; `L10n.Sources.metadataSuppliedWaiting` ("Supplied when saved"); `metadataMarkedValueAccessibility(field:mark:value:)`; `metadataRequirementName(field:kind:)`; `sourceDateDialogTitle`, `sourceDateAdd`, `sourceDateClearsCaption`. The board's copy wins where it differs.

## 7. Steps

**STEP-1 — Go prints the marked date.**
Files: `core/citationformat/render.go`, `render_test.go`, `api/proto/engine.proto`, `api/ffi/handlers/sources.go`, `sources_test.go`, the generated `api/proto/engine/*.pb.go` and `macos/App/Platform/Generated/engine.pb.swift`. Skill: `add-ffi-handler`. Work on a macOS host with Xcode and `protoc` (every step's check needs one of them).
Do: D-1, D-2; T-1, T-2.
Check: `./scripts/generate-proto.sh`; `CGO_ENABLED=1 go test -tags fts5 ./core/citationformat/ ./api/ffi/handlers/` passes.

**STEP-2 — Swift carries the printed date, the requirement and the mark.**
Files: `GenealogyStore.swift`, `GoStore.swift` (`mapSource`, `getSourceWorkspace`, `setSourceDate` sets `req.mark = mark.wire` when non-nil), `FakeStore.swift`, the five test call sites (`SourcesModelTests` 247, 254; `SourcePageModelTests` 2887, 2897, 2902). Skill: `add-swift-test`.
Do: D-3, D-11.
Check: `xcodebuild test -project macos/Provenencia.xcodeproj -scheme Provenencia -destination 'platform=macOS' -only-testing:ProvenenciaTests/SourcePageModelTests` passes.

**STEP-3 — The rules and their copy.**
Files: `L10n.swift`, `Localizable.xcstrings` (Strings), `Platform/SourceDateMarks.swift` *(new)*, `Platform/SourceDateText.swift`, `Platform/MetadataDisplayText.swift`, `Platform/MetadataBoardMarkKind.swift` *(new)*, `Features/MetadataBoard/MetadataBoardMarkKind.swift`, `ProvenenciaTests/SourceDateMarksTests.swift` *(new)*, `MetadataRequirementMappingTests.swift`.
Do: Strings; D-4, D-8, D-9; T-3, T-4, T-5. Skill: `add-localized-string`.
Check: those suites pass.

**STEP-4 — The recipe names Unknown per value.**
Files: `PVValueMarkMenu.swift`, `PVValueMarkMenuTests.swift`. Skill: `add-ui-component`.
Do: `unknownTitle`; T-6.
Check: `PVValueMarkMenuTests` passes.

**STEP-5 — The date block draws the control and caption.**
Files: `SourceDateEditor.swift`, `SourceDateDialog.swift` (`clearAction` per D-5).
Do: macOS rows "Mark control" – "Waiting focus".
Check: the app builds; `#Preview`s of `SourceFields` render.

**STEP-6 — The dialog holds the mark.**
Files: `SourceDateFormModel.swift`, `SourceDateDialog.swift`, `SourceIdentitySection.swift` (`openDate` passes `source.dateMark`), `SourcePageModelTests.swift`.
Do: D-5, D-6; T-7.
Check: `SourcePageModelTests` passes.

**STEP-7 — The sheets edit the mark.**
Files: `SourcesModel.swift`, `SourceFields.swift`, `SourcesModelTests.swift`, `SourceCopyModelTests.swift`.
Do: macOS row "Sheets"; T-8, T-9.
Check: `SourcesModelTests`, `SourceCopyModelTests` pass.

**STEP-8 — The header reads and flags.**
Files: `SourcePageIdentityHeader.swift`, `SourceIdentitySection.swift`, `SourcePageModelTests.swift`.
Do: D-8 – D-10; header rows; T-10.
Check: `SourcePageModelTests` passes; manual check 1–3.

**STEP-9 — Version.**
Files: `VERSION`, `core/version.go`, `MARKETING_VERSION` in `macos/Provenencia.xcodeproj/project.pbxproj`.
Check: `scripts/check-pr.sh` prints `check-pr: PASS`.

**STEP-10 — Docs**
Files: `docs/deployment-plan/spike-15/completed.md`, `deployment-plan.md` (map row), this plan (status), `design/S15-D23-source-date-marks.md` → `design/archive/`, `design/README.md`, `.agents/skills/add-date-value/SKILL.md` (the dialog and sheets set the mark), `macos/App/DesignSystem/README.md` (ValueMark row: `unknownTitle`).
Do: per the Definition of done.
Check: `python3 scripts/check-plan-docs.py` on the changed docs reports no errors.

Commits: one per behavior. The subject is one full imperative sentence that says what changed for the researcher, ending in a period ("Mark a Source's date No date or Supplied."). No WIP commits.

## 8. Tests

| ID | Layer | File · test | Case: input → expected | Covers |
| --- | --- | --- | --- | --- |
| T-1 | Go | `core/citationformat/render_test.go` `TestDisplayBuiltin` *(new)* | `SourceDate` + 12 Mar 1880 supplied → "[12 March 1880]"; `SourceDate` unknown → "n.d."; `SourceTitle` unknown → "" | D-2 |
| T-2 | Go | `api/ffi/handlers/sources_test.go` `TestSetSourceDate` subtests *(new)* | supplied 1880-03-12 → `DateDisplayText` "[12 March 1880]"; unknown, no date → "n.d."; plain date → ""; supplied with no date → no mark, "" | D-1, AC-1.1, AC-2.1 |
| T-3 | Swift | `SourceDateMarksTests` `chooseClearShown` *(new)* | `choose(.unknown)` on 1880 → blank, `.unknown`; `choose(.supplied)` on 1880 → 1880, `.supplied`; `clear` → blank, nil; `shown(.unknown, 1881)` → nil, `shown(.supplied, blank)` → `.supplied` | D-4, D-5, AC-1.3 |
| T-4 | Swift | `SourceDateMarksTests` `captions` *(new)* | clears → `.clears`; unknown/blank → `.unknown`; supplied/1880 → `.supplied`; supplied/blank → `.suppliedWaiting`; unknown/1881 → nil; nil → nil | D-5, AC-1.2 |
| T-5 | Swift | `SourceDateMarksTests` `headerText` *(new)*; `MetadataRequirementMappingTests` | `shown` with `dateDisplayText` "n.d." and `.unknown` → "n.d."; `answered` for unknown → true; `spokenHeader` supplied → "Published date, supplied: [12 March 1880]"; `markKind(hasValue:)` equals `boardMarkKind` for every existing case | D-8, D-9, AC-2.1 |
| T-6 | Swift | `PVValueMarkMenuTests` `unknownTitleNamesTheItem` *(new)* | `unknownTitle: sourceDateMarkUnknown` → first title "No date" | D-7 |
| T-7 | Swift | `SourcePageModelTests` `dateFormMarks` *(new)* | AC-1.1, AC-1.2, AC-1.3, AC-1.4, AC-2.2, AC-2.3, AC-2.4 on the fake: the store's Source after each save; `canSave`/`isDirty` per D-6 | AC-1.1, AC-1.2, AC-1.4, AC-2.2, AC-2.3, AC-2.4, D-6 |
| T-8 | Swift | `SourcesModelTests` `draftDateMark` *(new)* | `chooseDateMark(.unknown)` on 1880 → blank, `.unknown`; then Year 1881 → `sent.dateMark == .unknown` (held; the engine settles); `clearDate()` → nil | AC-4.1, D-5 |
| T-9 | Swift | `SourceCopyModelTests` `copyKeepsUnknownDate` *(new)* | original `.unknown` → draft blank, `.unknown`; copy sends it | AC-4.2 |
| T-10 | Swift | `SourcePageModelTests` `dateFlagFollowsRequirement` *(new)* | needed/no alternatives/undated → `.required`; one alternative → `.possiblyRequired`; `metElsewhere`, used, nil, dated, unknown → nil; the fake's requirement changed, then `saveType()` to another type → the re-read workspace's flag | AC-3.1, AC-3.2, AC-3.3, AC-3.4 |

Must stay green: everything `scripts/check-pr.sh` runs. Most likely to break: `MetadataRequirementMappingTests`, `SourcePageModelTests` date tests, `PVValueMarkMenuTests`.

## 9. Definition of done

```
- [ ] Every AC in §2 is true: test name or manual check line for each
- [ ] Every T-# in §8 exists and passes
- [ ] scripts/check-pr.sh prints check-pr: PASS (gofmt, go vet, go test, Xcode tests with no Swift warning, catalog and plan-doc checks)
- [ ] No Out line was implemented; no code outside §4 / §6 was refactored
- [ ] New user-facing copy is in L10n + Localizable.xcstrings; no stale strings left
- [ ] Sweep: each renamed or deleted name `rg`'d by its old, qualified name across `.agents/`, `.cursor/rules/`, `docs/*.md` and `L10n.swift` with no hit left; `scripts/check-guidance-names.py` passes (check-pr runs it)
- [ ] Every row of **Rules this plan bends** has the user's answer, and its rule is updated
- [ ] UI matches the brief inventory; no new kit primitive
- [ ] Version bump as the header says (VERSION, core/version.go, MARKETING_VERSION together)
- [ ] This plan: Status → Landed in #N (date); a Landed note lists every difference from the plan
- [ ] deployment-plan.md: map row status; completed.md: one short paragraph of what shipped
- [ ] Brief moved to design/archive/ and design/README.md updated
- [ ] Domain doc: `docs/deployment-plan/spike-15/source-provenance-date.md` says the date can be marked in the dialog and both sheets; `add-date-value` and `macos/App/DesignSystem/README.md` updated; `rg "goes back unchanged|never edits it"` across `.agents/`, `.cursor/rules/`, `docs/` finds no stale Source-date line
- [ ] PR description: what shipped, AC evidence, deviations, manual check
```

## 10. Manual check

1. A Correspondence Source, undated: the header shows the red dot before "Add published date"; hover reads "Needed for this type's citations"; VoiceOver reads "Add published date, required for citation". (AC-3.1)
2. Open the dialog, type 12 Mar 1880, Mark → Mark supplied, Save: the header reads "[12 March 1880]". Make a Citation on it and open the provenance sheet: it cites "[12 March 1880]". (AC-2.1, bar 11)
3. Reopen, Mark → No date, Save: the header reads "n.d." in italic, no dot; the citation prints "n.d.". (AC-1.1, AC-1.2)
4. Reopen, Remove mark, Save: the dot is back. (AC-1.4)
5. Change the type to Book: the dot goes. (AC-3.3, AC-3.4)
6. Add Source with a date, Mark supplied, Create; Copy Source of the No date Source: the copy's field shows the caption. Tab through the date field. (AC-4.1 – AC-4.3)
7. Widen the window past 1600pt with the menu open: nothing moves. (DM-W1)

## 11. Risks and stop conditions

| Risk | Mitigation |
| --- | --- |
| The header changes date style between unmarked ("12 Mar 1880") and supplied ("[12 March 1880]") | The user chose the printed form (D-1); the board shows both |
| `PVMenuButton`'s item action runs after the menu closes, so `yearFocus?.focus()` races the button's own focus | Claim focus after the action; stop if it does not land |

**Stop and report if:**

- `sourceProto` is not the one mapping for every Source reply.
- `.accessibilityLabel` on `PVMenuButton` does not reach its button.
- `PVValueMarkMenu` or `MetadataBoardMarkKind` changed shape on `main`.
- The agreed board places the control or the flag where § 6 macOS cannot draw it with the inventory's components.
- A seeded format chains `{source.date}` with another option on `main`.

## 12. Open questions

None.

## 13. PR

**Title:** S15-42 — The Source date can be unknown, supplied or flagged
**Body:** objective in one sentence; what shipped against each US; AC evidence; deviations from the plan; manual check; `Plan: docs/deployment-plan/spike-15/prs/S15-42-source-date-marks.md`.
