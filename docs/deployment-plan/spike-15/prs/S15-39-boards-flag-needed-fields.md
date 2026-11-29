# S15-39 — Metadata boards flag needed fields

**Status:** Landed in [#1035](https://github.com/Jake-Robins-Studios/provenencia/pull/1035) (2026-11-29)
**Spike / slice:** Spike 15 · Slice 9 — Needed fields, unknown and supplied values
**Map row:** [`../deployment-plan.md`](../deployment-plan.md#pr-map)
**Brief:** [S15-D20](../design/archive/S15-D20-boards-flag-needed-fields.md), board agreed 2026-11-28
**Board:** agreed 2026-11-28 (user). The row is the design system's [MetadataBoard template](https://claude.ai/artifact/7AZ8cscWF3f5Wz7gQ39cMe) (its file templates/metadata-board/MetadataBoard.dc.html, presets `need-census`, `need-chain`, `need-sheet`, `need-cite`, spec note "Needed and used (S15-D20)"), drawn into [Source Detail](https://claude.ai/artifact/443NPNYmGErAmxgV1fBsFK) (page *Source page*, section "S15-D20 · Needed and used": `d20-1a`, `d20-1b`, `d20-2`, `d20-3`, `d20-4`, `d20-10`; page *Artifacts*: `d20-5`, `d20-6`, `d20-7`; page *Evidence graphs*: `d20-8a`, `d20-8b`) and [Citation Composer](https://claude.ai/artifact/3GSFQZjqdQjL8v2rpgMiDc) (frame `D20-9`). The implementer can open the links; § 6 macOS says what they draw
**Depends on:** S15-38 (landed #910), S15-34 (landed [#819](https://github.com/Jake-Robins-Studios/provenencia/pull/819)), S15-11 (landed [#834](https://github.com/Jake-Robins-Studios/provenencia/pull/834)), S15-56 (landed #982), S16-61 (landed [#886](https://github.com/Jake-Robins-Studios/provenencia/pull/886)), S15-74 (landed [#1031](https://github.com/Jake-Robins-Studios/provenencia/pull/1031)), S15-D20
**Blocks:** S15-40, S15-41, S15-66
**Branch:** `s15-39-boards-flag-needed-fields`
**Version bump:** minor, 0.54.1 (today's `VERSION`) → **0.55.0** (or the next minor after `main`'s `VERSION` when you rebase): every board shows what the citation needs ([`docs/versioning.md`](../../../versioning.md))
**Skills to load:** [`add-ui-component`](../../../../.agents/skills/add-ui-component/SKILL.md), [`add-localized-string`](../../../../.agents/skills/add-localized-string/SKILL.md), [`add-swift-test`](../../../../.agents/skills/add-swift-test/SKILL.md)
**Rules that bind:** `.cursor/rules/macos-client.mdc` (the draft-board scenario file is the record of the rules `MetadataDraftHost` mirrors), `.cursor/rules/swift-tests.mdc`
**Context:** working rules "A format's fields are needed or used", "Boards flag needed fields; the engine decides the rows", "One metadata board", "A board shows what its owner inherits"; [`evidence-explained-citation-map.md` § 6.10](../evidence-explained-citation-map.md); S15-38's plan [`S15-38-board-requirements.md`](S15-38-board-requirements.md) (D-8, D-12, D-17)
**Planned:** 2026-11-28; refreshed 2026-11-29 against `main` @ `0678ce7` (S15-74 landed)
**Review:** [`S15-39-boards-flag-needed-fields.review.md`](S15-39-boards-flag-needed-fields.review.md) — Fits with changes — Ready with changes, two rounds (round 2 after S15-74 landed, 2026-11-29); every blocker Fixed; nothing open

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

- `MetadataDraftHost.annotate` is a settable property, not an init parameter (D-10): the Artifact sheet's owner closure reads the sheet's own `created`, which cannot be captured before the sheet is built, so every sheet and test assigns it once after building the host (round 1).
- `PVHelpIcon` takes `label` and `help` as `PVCopy` (user, 2026-11-29, round 1), as `PVIconButton` does, not D-11's `help: String`; it has one init, the icon's, because the dot no longer goes through it.
- A draft board's `set` builds the change on copies and assigns it once the read returns (round 1), so a suggestion row keeps its typed text while it is read, a refusal of its value rethrows whatever wrote meanwhile, and a `set` that another write overlapped ends with one read of the current draft; `CoreInvokeError.refusedMetadataFieldID` and `isMetadataRefusal` are the one reading of a `sourcemetadata.invalid` refusal.
- `MetadataBoardLabel` takes one `markKind: MetadataBoardMarkKind?` in place of `mark` and `requirement` as two parameters (§ 6 macOS); `MetadataBoardMark` is gone. `MetadataBoardMarkKind.dotStyle` picks the dot, `L10n.Sources.metadataMarkName(_:)` the name, and `CatalogMetadataEntry.boardChainHint` the possibly required input's hint.
- `GenealogyStore.draftBoardAnnotator` is `@MainActor` (its closure captures the `@MainActor` owner closure).
- `SourcePageContext.draftParents` (STEP-5) holds the `[source]` parents both Add forms and the sheets' re-reads share.
- `PVHelpIconTests` is deleted (round 8): it was added for the dot's frames and its one remaining test checks icon behavior that predates the PR. The kit list entry is in `macos/App/DesignSystem/README.md` (the table), and `PVStatusDot` is named in `docs/design-system-layers.md`'s kit examples.
- The Artifact sheet's T-7 reaches "an Artifact create whose first Save failed later" through a refused file (the Artifact is made, the file refused).
- D-11 and AC-3.4 changed (user, 2026-11-29): four plain marks (required, possibly required, covered, optional) with no tooltip, hover, click or focus, and a legend under "Suggested by this type" that says what each means; the dot is hidden from VoiceOver, and the input's spoken name and chain hint say the kind. The same change replaces AC-3.1 and AC-3.2's spoken text, D-7's `mark: CitationMark?` (now `kind: MetadataBoardMarkKind?`), T-5's strings and manual check 7's Tab-to-the-dot step.
- The manual check (section 10) was not run by the implementer; the dot's placement against a wrapped name and the quiet dot's contrast in both themes were not seen.
- The dot has no `dotTopOffset` and is not an overlay (round 3): `MetadataBoardLabel` is an `HStack(alignment: .firstTextBaseline, spacing: 0)` of a `leadingInset`-wide slot and the name, and the dot's `.firstTextBaseline` guide puts its centre at the name font's x-height middle, so it sits level with a one-line name and on a wrapped name's first line. The slot shifts the dot left by half the card's side inset (`MetadataBoardSuggestionCardMetrics.horizontalPadding`, 12pt, which the card now pads with), so its centre is 16pt from the dashed edge and 16pt from the name.

## 1. Objective

Every board entry already carries what its Source type's citation formats ask of it (S15-38: needed, used or none; met elsewhere; the chain's other options), and no board draws it. After this PR the shared board row draws it: an empty needed field that nothing answers carries a status dot in the label gutter and offers no dismiss (a solid dot, or a ring when another field of its chain would also answer it); an empty used field, or a needed one met elsewhere, carries a small quiet dot; a row with a value carries none. Each dot explains itself on hover, and from the keyboard: Tab reaches it, Space opens the explanation (user, 2026-11-28). Every board gets it at once, because every board is `MetadataBoardView`: the Source page, the Artifact sheet (edit and add), the graph form (edit and add) and the composer's Citation metadata sheet. `MetadataDraftHost` learns the one rule it mirrors (a needed field cannot be dismissed), so the draft-board scenario file loses its `needed` divergence, and after each change it asks the engine for the board's requirements against its draft (S15-74), so a sheet's marks follow what is typed before its Save.

**Why now.** S15-38 sends the annotation on every read and write reply and S15-56 made the Citation's printed page a board row, so one Swift change flags every board, the page included. Until it lands the ✕ on an empty needed suggestion fails with "This metadata change can't be saved." (accepted by the user until S15-39, 2026-11-19; S15-38 ship log CON-1).

**What stays.** Which entries a board holds and their order (the engine's), the "Suggested by this type" heading, every write and RPC, the drafts the sheets send, saved rows, the inherited row's value, caption and override, the Add field row. No Go, proto or schema change: S15-74 shipped the draft read.

## 2. User stories

**US-1.** As a researcher, an empty field the citation needs is flagged on whichever board I am looking at, so I fill it before I cite.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-1.1 | A census Source with no Jurisdiction; open the Source page | Jurisdiction shows the solid needed dot and no ✕; hovering it, or Tab to it and Space, shows "Needed for the citation." (NF-1) |
| AC-1.2 | A Book Source with no Author | Author shows the solid dot; Author for sorting the ring dot, whose explanation reads "Needed for the citation. Or fill in Author." (NF-1, NF-2) |
| AC-1.3 | AC-1.2, then save Author "Ashby, Ruth" | Author is a saved row with no dot; Author for sorting shows the quiet dot, explained "Needed for the citation. Another field already answers it.", and no ✕ (NF-3, NF-5) |
| AC-1.4 | AC-1.1, then save "Calder County" in Jurisdiction | A saved row, no mark; trash it (confirm) → flagged again (NF-5) |
| AC-1.5 | A census Source with no Jurisdiction; open an Artifact's sheet, Add an Artifact, open a graph's form | Jurisdiction flagged on each (NF-6) |
| AC-1.6 | A Court report Citation with no Page; open its Citation metadata sheet | Page shows the ring dot ("… Or fill in Pages."); type "112" in Pages and press its row's ✓ → Page shows the quiet dot, before the sheet's Save; trash Pages → the ring again (NF-2, NF-5, D-10) |
| AC-1.7 | A census Artifact's sheet; type "not a link" in URL and press its row's ✓ | The row stays open for edit with the engine's URL message, before the sheet's Save; fix it to `https://example.org/x`, ✓ → a saved row, marks follow again (D-12) |

**US-2.** As a researcher, a field the citation only uses is marked quietly and can still be dismissed, so the flags I see are the ones that matter.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-2.1 | A census Artifact with no URL; open its sheet | URL shows the quiet dot ("Used in the citation if filled.") with its ✕ (NF-3) |
| AC-2.2 | AC-2.1; dismiss URL; Save | The row goes, the sheet saves, no error |
| AC-2.3 | The census Source holds Jurisdiction "Calder County"; open an Artifact's sheet | Jurisdiction is the inherited row ("Calder County", "From Source") with the quiet dot ("Needed for the citation. The Source's value answers it.") and no ✕ (NF-4) |
| AC-2.4 | AC-2.3; override Jurisdiction "Ottawa County", row Save | A saved row, no dot; its trash → the inherited row with the quiet dot again (NF-4) |
| AC-2.5 | Any row with a value | No mark, whatever its field's need (NF-5) |

**US-3.** As a keyboard or VoiceOver user, a marked row says so.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-3.1 | Focus AC-1.1's Jurisdiction input | Reads "Jurisdiction, needed for citation" (NF-7) |
| AC-3.2 | Focus AC-1.2's Author for sorting input | Reads "Author for sorting, needed for citation", hint "Or fill in Author" (NF-7) |
| AC-3.4 | AC-1.1, keyboard only: Tab from Creator's row | Focus lands on Jurisdiction's dot (focus ring); Space opens its card "Needed for the citation."; Space or Escape closes it, focus stays on the dot; the next Tab reaches the input. VoiceOver reads the dot as "Needed for citation", a button, with the card's text as its hint (D-11) |
| AC-3.3 | Focus AC-2.3's inherited value | Reads "Jurisdiction, used in citation, Inherited from Source: Calder County" (NF-7) |

## 3. Scope

| In | Covered by |
| --- | --- |
| `entry.requirement` mapped into Swift on every board read and write reply | STEP-1, T-1 |
| The mark rule: needed (flag), used (quiet), none; met elsewhere | STEP-2, T-2, AC-1.3 |
| A draft board's requirements re-read against its draft after each change; a refused value stays on its row | STEP-4, STEP-5, T-6, T-7, AC-1.6, AC-1.7 |
| NF-1, NF-2, NF-3: the three dots and their explanations on the suggestion row | STEP-7, STEP-8, AC-1.1, AC-1.2, AC-2.1 |
| NF-4: the dot on the inherited row; no ✕ on a needed one | STEP-8, AC-2.3, AC-2.4 |
| No ✕ on any needed row; `MetadataDraftHost` refuses dismissing a needed field | STEP-3, STEP-8, T-3 |
| NF-5: filling clears the mark; clearing brings it back | STEP-2, STEP-4, STEP-8, T-2, T-6, AC-1.4 |
| NF-6: every board (Source page, Artifact sheet edit and add, graph form edit and add, Citation metadata sheet) | STEP-8, manual check |
| NF-7: spoken names and the hint | STEP-6, STEP-8, T-5, AC-3.1 – AC-3.3 |
| NF-W1: nothing moves at Wide | Manual check 8 |
| The draft-board scenario file's `needed` divergence and the parity test's skip go | STEP-3, T-4 |
| Copy | STEP-6 |
| The status dot in the kit, opened from the keyboard through `PVHelpIcon` | STEP-7, AC-3.4 (manual check 7) |

| Out | Home |
| --- | --- |
| The Artifacts list's mark for a missing needed field | S15-40 |
| The Unknown and Supplied control; an unknown row answering a needed field on screen | S15-41 |
| The Source date's flag (`dateRequirement` in Swift) | S15-42 (maps it with this PR's `mapCitationRequirement` and draws it with `CatalogCitationRequirement.mark(hasValue:)`) |
| The ⓘ and its board hint helper | S15-73 (the rule "Board tooltips open from the keyboard" binds it: its ⓘ goes through `PVHelpIcon` too) |
| The list-below hint and Move to Source | S15-66 |
| The Copy Source sheet's board | S16-75 (it reaches this row through S16-77's requirements) |
| A needed-rows heading or re-sorting | not planned (brief § 2.2) |
| The draft read's Go, proto and store signature | S15-74 |

## 4. Current state

| Area | Where | Today |
| --- | --- | --- |
| Wire | `api/proto/engine.proto` `MetadataWorkspaceEntry.requirement`, `CitationRequirement`, `CitationRequirementOption`, `CitationNeed` | Sent on every entry since S15-38; nothing to change |
| Swift entry | `macos/App/Platform/GenealogyStore.swift` `CatalogMetadataEntry` | No requirement field (S15-38 D-12) |
| Swift option | `GenealogyStore.swift` `CatalogCitationOption` | One option of a chain; used by the format editor's missing line only |
| Mapping | `macos/App/Platform/GoStore.swift` `mapMetadataEntry`; `renderCitationPreview` maps `CitationRequirementOption` inline in a `compactMap` closure | Every board read (`getSourceWorkspace`, `getMetadataBoard`, `getDraftMetadataBoard`) and write reply goes through `mapMetadataEntry`; it drops `requirement`. The option mapping cannot be reused |
| Board model | `macos/App/Features/MetadataBoard/MetadataBoardModel.swift` `MetadataBoardModel.suggested`, `save(fieldID:)`, `add(fieldID:valueText:)` (both through `applySet`), `clear(fieldID:)`, `dismissSuggestion(fieldID:)`, `showRefusal(_:)` | No notion of need. `showRefusal` lands a `sourcemetadata.invalid` on the row `params[0]` names (opens it for edit with the message) unless another row holds typed text; the three sheets call it when their Save is refused |
| Board view | `macos/App/Features/MetadataBoard/MetadataBoardView.swift` `MetadataBoardSuggestionRow`, `MetadataBoardInheritedRow`, `MetadataBoardSuggestionDismiss`, `MetadataBoardLabel`, `MetadataBoardCaption` | Both empty-row kinds always draw the ✕; a needed field's ✕ fails on the Source page (`sourcemetadata.DismissSuggestion` refuses it) and is silently dismissed in a sheet |
| Draft host | `macos/App/Features/MetadataBoard/MetadataDraftHost.swift` `dismissSuggestion(fieldID:)` | Dismisses any empty suggestion or head, needed included |
| Hosts | `SourcePageMetadataHost` (live); `MetadataDraftHost(entries:fields:)` in `ArtifactSheetModel.init` (edit and create), `SourceGraphFormModel.init` (create and edit), `CitationMetadataSheetModel.init` (a saved Citation only) | All draw through `MetadataBoardView` (directly or `DraftMetadataBoardField`); add mode opens on `SourcePageContext.readDraftBoardForAdd(level:)` (parents `[source]`), edit mode on the owner's live rows (`SourcePageContext.metadataRows(for:)`; the composer's `listedCitation(id)?.metadata`). A sheet's write replaces the rows through `MetadataBoardModel.markSaved(_:on:)`. A draft host's entries keep the requirements of the read that opened them, whatever is typed since |
| Draft read | `GenealogyStore.getDraftMetadataBoard(projectDir:parents:level:owner:metadata:)` (S15-74); its two callers, `SourcePageContext.readDraftBoardForAdd(level:)` and `CitationComposerModel.refreshDraftMetadata()`, pass `owner: nil, metadata: nil`. `FakeStore`: `draftMetadataBoardCalls` records `(parents, level, owner, metadata)`, `draftMetadataBoardEntries` answers by `draftBoardKey(parents:owner:level:)`, `draftMetadataBoardError` throws, `draftMetadataBoardHold` holds the reply | Lays the draft over the owner's stored values and layout and annotates every entry against the result; the entries carry the draft's values. A draft value `Apply` refuses refuses the whole read with `sourcemetadata.invalid`, `params[0]` the field id (S15-74 ship log UX-1). Nothing calls it with a draft yet |
| Help icon | `macos/App/DesignSystem/Components/HelpIcon/PVHelpIcon.swift` `PVHelpIcon` | Tab reaches it; Space or a click opens its `help` in a card (`pvContextMenu`), Escape or a click outside closes it; hover shows the same text; VoiceOver reads it as a button with the text as hint. Draws only a `PVSymbol` |
| Status dot | `macos/App/DesignSystem/Components/Tag/PVTag.swift` | Draws a leading `Circle()` inline; no kit dot exists |
| Missing line copy | `macos/App/Platform/L10n.swift` `L10n.CitationFormats.missing(_:)` with an inner `name(_:)` | Names an option (field label or `builtinName`); the inner function is not reusable |
| Scenario file | `core/database/sourcemetadata/testdata/draft_board_scenarios.json` | `"needed": ["document_number"]`; scenario "dismissing an empty needed suggestion is refused" carries `"known_divergence": "needed"`; `_note` names the divergence |
| Tests | `macos/ProvenenciaTests/MetadataDraftHostParityTests.swift` `compared(_:divergence:)` `case "needed"`, `scenariosMatchTheEngine` (`divergence != "needed"` guard); `MetadataBoardModelTests.swift`; `MetadataDraftHostTests.swift` `dismissOnlyEmptySuggestions`; `CatalogFixtures.swift` `catalogMetadataEntry(...)` | The parity test skips the needed scenario's board and draft; the fixture has no requirement parameter |
| Go | `core/database/sourcemetadata/sourcemetadata_test.go` `TestDraftBoardScenarios` | Ignores `known_divergence` except `order`; unchanged by this PR |

**Precedent.** S15-64 ([#959](https://github.com/Jake-Robins-Studios/provenencia/pull/959)) added `CatalogMetadataEntry.inherited`: one field on the entry, one mapper beside `mapMetadataEntry` (`mapInheritedMetadataValue`), the fixture gained a defaulted parameter, and `MetadataBoardView` gained a row state drawn from it. Copy that shape. Do not copy its Go and effects work: there is none here.

## 5. Decisions

| ID | Decision | Why | Rejected |
| --- | --- | --- | --- |
| D-1 | The entry carries the wire's requirement whole (Codebase fit); nil is the wire's absence, and a need of `.unspecified` or an unknown case maps to nil | One annotation per entry, as the wire has it | Loose fields on the entry |
| D-2 | `mapMetadataEntry` sets `requirement` when `e.hasRequirement`; the preview's missing chains and the requirement map options through one `mapCitationOption`, which returns nil for a level this build does not know, as the closure does; `mapCitationRequirement` drops such an option with `compactMap` | Every board read and write reply already passes `mapMetadataEntry`, so one line reaches every board; one option mapper for the preview and the board | A second inline option mapping |
| D-3 | The mark rule is one pure function in Platform, `CatalogCitationRequirement.mark(hasValue:) -> CitationMark?`, and `CatalogMetadataEntry.citationMark` calls it: a value → nil; `.needed` and not `metElsewhere` → `.needed`; otherwise `.used` (user, 2026-11-28: a needed field met elsewhere draws the used mark). No requirement → nil. Swift reads nothing else: not the alternatives, not `inherited`, not other rows | The engine owns whether a chain is met (one head can head several chains; the wire flattens their options), so Swift copies none of it; S15-40's list and S15-42's date call the same function | A rule on `MetadataBoardModel` (S15-40's list and S15-42's date have no board); counting an alternative's value in Swift (can say Used where the engine says Needed) |
| D-4 | `CatalogMetadataEntry.isDismissible` (no value and not needed) is the one dismiss predicate: `MetadataBoardView`'s `ForEach(board.suggested)` passes `onDismiss: nil` when it is false, and each empty-row kind draws its ✕ only with a handler; `MetadataDraftHost.dismissSuggestion` returns its entries unchanged when it is false, as `sourcemetadata.DismissSuggestion` refuses a needed field (S15-38 D-8) | One rule on both sides; the scenario file pins it | Throwing from the draft host — nothing can reach it once the ✕ is gone, and the scenario's expected draft is null either way |
| D-5 | The mark is a status dot in a 24pt gutter left of the field name, as the board draws it (§ 6 macOS): `.needed` with no alternatives → a solid dot; `.needed` with alternatives (`entry.requirement?.alternatives` not empty) → a ring; `.used` → a small quiet dot. No Badge and no visible caption: the explanation is the dot's own help, rows stay one line tall (user, 2026-11-28: the meaning is learnt, hidden from view but always reachable) | The agreed board; the ring is read from the engine's alternatives, so Swift decides nothing (user, 2026-11-28: two needed looks accepted) | The brief's Badge and caption (taller rows) |
| D-11 | **The dot is reachable from the keyboard** (user, 2026-11-28: tooltips always open from the keyboard). The dot is drawn by `PVStatusDot` *(new kit component)* and made interactive by `PVHelpIcon`, which gains `init(dot: PVStatusDot.Style, label: LocalizedStringResource, help: String, cardEdge:)` beside its icon init. `PVHelpIcon`'s stored `help` becomes a `String` (the icon init resolves its resource with `L10n.string`; `Text(verbatim:)` draws it), and its frame and card origin come from the glyph: the icon's as today, a dot's 20pt square (the dot centred). Tab reaches it, Space or a click opens the card, Escape closes it, hover shows the same text, VoiceOver reads the label as a button with the text as hint: the keyboard and card code is shared with the icon init, unchanged. A dot is a tab stop before its row's input | One keyboard-and-tooltip mechanism in the kit (rule "Icon affordances always go into the kit", user, 2026-11-26); `PVHelpIcon` already does exactly this for an icon; the tips are built strings | A second focusable tooltip control beside `PVHelpIcon`; a hover-only `.help` (unreachable from the keyboard) |
| D-6 | The hint names each alternative by `L10n.CitationFormats.optionName(_:)` *(extracted from `missing`'s inner `name`)*, with no level, joined by `L10n.CitationFormats.missingJoin` (", or "), whose code comment and xcstrings comment widen to "joins a chain's options wherever they are listed". `optionName(_ option: CatalogCitationOption) -> String` is the field's label, else `builtinName`, else ""; `optionNames(_ chain: [CatalogCitationOption]) -> String` skips an empty name and a name already listed. `missing(_:)` calls `optionName`. The hint is drawn only when `optionNames` is not empty | A field option on a needed head is either read nearest-first (filled here, it answers) or a list-form Source field (shown only on the Source's own board), so a level adds nothing on the board; one naming function for the editor and the board | The editor's "on the Source" form — redundant on the Source page |
| D-7 | Spoken name: `L10n.Sources.metadataRequirementName(field: String, mark: CitationMark?)` *(new)* gives "Jurisdiction, needed for citation" / "URL, used in citation", or the field label alone for nil (`CitationMark` is a Platform type). It replaces `entry.field.label` as the suggestion row input's `accessibilityLabel` and as the `field` argument of `metadataInheritedAccessibility` on the inherited row. The chain hint is the suggestion row input's `accessibilityHint`. The Badge is `accessibilityHidden` | NF-7; the existing inherited label already starts with the field | A second inherited-row string |
| D-8 | The parity file keeps `"needed"` and loses the needed divergence (Deletes names the lines): from the `_note`, exactly the clause `'needed' (a needed field cannot be dismissed, … S15-39 removes this divergence)` with its joining comma. `MetadataDraftHostParityTests.File` gains `needed: [String]`, and each start row whose key is in it gets `requirement: CatalogCitationRequirement(need: .needed, metElsewhere: false, alternatives: [])`. The parity host has no re-read (`annotate` nil). Go's `TestDraftBoardScenarios` is unchanged | `.cursor/rules/macos-client.mdc`: the file is the record of the rules the draft host mirrors; S15-38 D-17 handed the divergence to this PR | A Swift-only test of the refusal — the engine and the host would drift with both green |
| D-9 | Rows keep the engine's order under today's heading; the Source page's empty state is unchanged | Rule "the engine decides the rows"; brief § 2.2 | Sorting needed rows first in Swift |
| D-10 | **A draft host's writes re-read its requirements.** `MetadataDraftHost.init(entries:fields:annotate:)` takes `annotate: Annotate? = nil`, `typealias Annotate = @MainActor (CatalogMetadataDraft?) async throws -> [CatalogMetadataEntry]` *(new, on the host)*; nil keeps today's behaviour. Its `set`, `clear` and `dismissSuggestion` (already `async throws` on `MetadataBoardHost`; today synchronous in the host) apply the change, then `await annotate(draft)` (`draft` nil when unchanged), copy the reply's `requirement` onto each entry of the same field id (a reply entry with none sets nil; a host entry absent from the reply keeps its own), and return the entries. Rows, order, values and `inherited` stay the draft's. `reorder` does not re-read. A later call wins: a host-side generation counter, bumped by every write and by `markSaved`, drops a reply that returns after either and returns the current entries (as `CitationComposerModel.draftMetadataReadID` drops a stale read). Failures: D-12. `MetadataBoardModel` and `MetadataBoardHost` do not change | The engine decides met-elsewhere against what is typed (user, 2026-11-28); the protocol's writes already "answer the owner's whole board", so the re-read is that answer and no second post-write hook exists | Replacing the rows from the reply (would undo typed order and dismissals); a `refreshRequirements` hook the model calls (a protocol method with one real conformer, and a second path for a refused value) |
| D-12 | **A refused value stays on its row** (user, 2026-11-29: show it on the row at once). When `set`'s re-read throws `sourcemetadata.invalid` whose `params[0]` is the field being set, the host puts its entries back as they were before the call and rethrows, so `MetadataBoardModel`'s existing `classifySetFailure` keeps the row (or the Add row) open with the engine's message, exactly as a live board's refused `set` does; the value never enters the draft. Any other re-read failure (I/O; a gone owner, which S15-74 also reports as `sourcemetadata.invalid` with another param) keeps the change and the previous requirements and returns normally; `clear` and `dismissSuggestion` never rethrow a re-read failure. The sheet's Save then reports a real failure as today | One refusal path for a row write on every board, live or draft | Placing it afterwards through `showRefusal` (the Add row would close on a refused value; silent when another row holds typed text) |

**Rules this plan bends.** None. The user's two answers of 2026-11-28 (a needed field met elsewhere draws the used mark with no ✕; the flag shows on every board the engine emits it on) were written into the rule "Boards flag needed fields; the engine decides the rows" and the S15-39 scope entry at planning; the implementer edits neither.

## 6. Design

### Codebase fit

| New *(this PR adds)* | Kind | Closest existing | Why not reuse or extend it |
| --- | --- | --- | --- |
| `CatalogCitationRequirement { need: CitationNeed; metElsewhere: Bool; alternatives: [CatalogCitationOption] }` *(new)* with `func mark(hasValue: Bool) -> CitationMark?`, beside `CatalogCitationOption` in `GenealogyStore.swift` | type | `CatalogCitationPreview.missing: [[CatalogCitationOption]]` | A missing chain has no need or met flag; reuses `CatalogCitationOption` for the options |
| `enum CitationNeed: Sendable, Equatable { case needed, used }` and `enum CitationMark: Sendable, Equatable { case needed, used }` *(new)*, in `macos/App/Platform/CitationFormatVocabulary.swift` | type | `CitationBuiltin`, `CitationForm` there; `Provenencia_Engine_V1_CitationNeed` (wire) | The file holds the citation vocabulary; app types do not expose generated enums. Mapped by `switch`, so no `swift_vocabulary_test.go` row |
| `CatalogMetadataEntry.requirement`, `isNeeded`, `isDismissible`, `citationMark` *(new)* | field, computed | `CatalogMetadataEntry.inherited` | Extends the entry |
| `GoStore.mapCitationRequirement(_:)`, `GoStore.mapCitationOption(_:)` *(new)* | func | `mapInheritedMetadataValue`; the closure in `renderCitationPreview` | Extracts the closure |
| `MetadataDraftHost.Annotate`, the `annotate` parameter and a generation counter *(new)* | typealias, init parameter | `MetadataDraftHost.set`/`clear`/`dismissSuggestion` | Extends the host's own writes |
| `GenealogyStore.draftBoardAnnotator(projectDir:level:owner:parents:) -> MetadataDraftHost.Annotate` *(new, protocol extension in `MetadataDraftHost.swift`)*; `owner: @escaping @MainActor () -> MetadataOwner?` is read at each call; it sends `parents` only when the owner is nil and `[]` with an owner (the engine refuses an owner with parents: `GetDraftMetadataBoardRequest.parents` "Empty with owner"; `sourcemetadata.ListDraftWorkspace`) | func | `SourcePageContext.readDraftBoardForAdd(level:)`, `CitationComposerModel.refreshDraftMetadata()` | One builder for every sheet's re-read, S16-75's Copy board included; each caller supplies only level, owner and parents |
| `L10n.Sources.metadataNeededDot`, `metadataUsedDot`, the four tips, `metadataNeededAlternatives(_:)`, `metadataRequirementName(field:mark:)` *(new)* | key | `L10n.Sources.metadataInheritedFrom`, `metadataInheritedAccessibility` | New copy beside the board's |
| `L10n.CitationFormats.optionName(_:)`, `optionNames(_:)` *(new, extracted)* | func | `L10n.CitationFormats.missing(_:)`'s inner `name` | Extracted so the editor and the board name options alike |
| `PVStatusDot` *(new)*, `macos/App/DesignSystem/Components/StatusDot/PVStatusDot.swift`: `enum Style { case solid(Color), ring(Color), quiet }`, drawing the board's sizes (solid and ring 10pt, the ring's line 2pt; quiet 6pt in `PVColor.textMuted`) | component | `PVTag`'s inline `Circle()` | No kit dot exists; domain-neutral styles taking a token colour (`PVBadgeTone.colors` is `fileprivate` to the badge), so a later status reuses it |
| `PVHelpIcon.init(dot:label:help:cardEdge:)` *(new)*; stored `help: String` | init | `PVHelpIcon.init(icon:label:help:cardEdge:)` | Extends the one focusable explainer (D-11) |
| `catalogMetadataEntry(..., requirement:)` parameter *(new)* in `CatalogFixtures.swift` | test helper | the same function's `inherited:` | Extends it |

**Builds on.** `PVHelpIcon`'s keyboard and card; `MetadataBoardView` as the one board (rule "One metadata board"); `mapMetadataEntry` as the one entry mapper; S15-74's draft read; the draft-board scenario file (`.cursor/rules/macos-client.mdc`); S15-64's row shape.
**Deletes.** The parity test's `case "needed"` and its `divergence != "needed"` guard; the scenario's `known_divergence: "needed"` and the `_note` sentence naming it; the inline option closure in `renderCitationPreview`; `missing(_:)`'s inner `name` function.
**Next adds.** S15-40 filters an Artifact's entries by `citationMark == .needed`. S15-42 maps `date_requirement` with `mapCitationRequirement` and calls `mark(hasValue:)` for the header. S15-41's unknown value is a value, so it clears the mark with no change here. S15-66 adds its hint as one more caption under the same row. S15-73's ⓘ is `PVHelpIcon(icon: .info, …)` in the same label column, and joins the chain hint with the description through its board hint helper. S16-75's Copy board passes `store.draftBoardAnnotator(…)` to its `MetadataDraftHost`, one call.

### Reach

| New path or state | Destination | Checked: resets on the new id · handles a missing referent · shows the state |
| --- | --- | --- |
| A needed row with no ✕ | `MetadataBoardSuggestionRow`, `MetadataBoardInheritedRow` | The row is still removed by a reload that drops it (`resetDrafts`); the Source page's refused dismiss can no longer be reached |
| A needed field the Source lacks, on every sheet of that Source | `ArtifactSheet`, `SourceGraphFormDialog`, `CitationMetadataSheet` | Flagged there too (user, 2026-11-28); filling it in a sheet saves with the sheet |
| A field added through Add field | `MetadataDraftHost.set` | Appended with `requirement` nil, then given the engine's by the same call's re-read (a needed or used head is always on the board already, so in practice none) |
| An entry whose wire need this build does not know | `mapCitationRequirement` | nil: no mark |
| A re-read that returns after the sheet closed, after a newer write, or after the sheet's write replaced the rows | `MetadataDraftHost` writes | Dropped by the generation (`markSaved` bumps it: the stored rows carry fresh requirements); a closed sheet's host is released with it |
| An Artifact create whose first Save made the Artifact and failed later (`ArtifactSheetModel.created` set) | the Artifact sheet's `owner` closure | Returns `created`'s owner, so the re-read is edit mode over what that Save stored |
| A re-read whose owner was deleted meanwhile | the draft read (S15-74) | Its error keeps the previous requirements; the sheet's own Save reports the gone owner as today |
| A draft holding a value `Apply` refuses (a url field's text that is no web address) | `MetadataDraftHost.set` (D-12) | The row stays open with the engine's message and the value does not enter the draft; the Add row likewise (T-6, AC-1.7) |

### Scale

`citationMark` is constant work per row. A sheet makes one draft read per row Save, Add, clear or dismiss, of one owner's board (up to 30 entries); S15-74 measured a draft read of 30 suggested, valued fields at about 0.4 ms. No cache key or invalidation changes: the re-read writes nothing.

### Edges

- **Assumptions.** The engine dedupes alternatives (`AppendOptions`) and `optionNames` skips repeats, so the hint lists each once (T-5). `metElsewhere` is set only on a needed head (wire comment); the rule reads it only there. An inherited value means the nearest level above holds the head, so the engine sets `metElsewhere` then (T-2's inherited case). The re-read matches by field id, one entry per field on a board (`MetadataBoardModel` keys drafts by it).
- **Neighbors.** Needed, empty, not met → flag (T-2). Needed, empty, met by the Source (inherited) → used (T-2, AC-2.3). Needed, empty, met by a later option → used (T-2, AC-1.3). Needed, with a value → nil (T-2). Used, empty → used, ✕ kept (T-2, AC-2.1). Used, dismissed → gone, as today (AC-2.2). None → nil, as today. A needed head dismissed in an earlier layout → the engine emits it; drawn flagged with no ✕ (the read's rule, S15-38).
- **Removed inputs.** Clearing a valued needed field on a live board → the reply re-annotates it (AC-1.4). Filling or clearing an alternative in a draft, stored before or not → the re-read sends the draft, so the head's mark follows (T-6, AC-1.6). A field dismissed in the draft → its value and layout row go with the draft, so the engine reads it as the Save will.
- **Real data.** The 29 seeded types' formats (a temporary `citationformat.Requirements` dump at the planning base): 22 types need one to three fields (census, the certificates, Record book, Case file and Statute Jurisdiction; Book Author and Author for sorting ← Author; Journal article and Broadcast also Published in; Court report Published in and Page ← Pages; Interview, Correspondence and Newspaper item also the Source date, S15-42); 7 need none (Passenger list, Border crossing, Family Bible, Photograph, Private papers, GEDCOM file, Map). Chains with alternatives: Author for sorting ← Author (list form, Source board only) and Page ← Pages (every board). Every type uses 4 – 20 fields, so the used mark sits on most empty suggestions (brief NF-3).
- **Untrusted size.** None — the entries come from the engine's board read, bounded by the board's rows.

### Schema

None — no catalog change.

### Go core

None — the engine already sends the annotation (S15-38), and S15-74 added the draft read. Only the scenario JSON's divergence line changes (D-8); `TestDraftBoardScenarios` runs unchanged.

### FFI

None — no proto change here; `engine.pb.swift` already holds `requirement`, and S15-74 added the request's owner and draft.

### macOS

From the agreed board (S15-D20, the MetadataBoard template's `markCol`) and D-5, D-11.

| Building block | Component | Home | Notes |
| --- | --- | --- | --- |
| Needed, nothing else answers | `PVHelpIcon(dot: .solid(PVColor.danger), label: L10n.Sources.metadataNeededDot, help: …needed tip)` | `MetadataBoardLabel` gutter | Board: solid red dot, 10pt |
| Needed, a chain field would also answer | `PVHelpIcon(dot: .ring(PVColor.warning), …, help: …needed-with-alternatives tip)` | the same | Board: yellow ring, 10pt, 2pt line |
| Used, or needed and answered | `PVHelpIcon(dot: .quiet, label: L10n.Sources.metadataUsedDot, help: …used or answered tip)` | the same | Board: small faded dot, 6pt. Colour `PVColor.textMuted` at full opacity, not the board's `text-faint` at 70% (about 2:1 in light mode; user, 2026-11-28: take the recommendation and check it at implementation) |
| Label column | `MetadataBoardLabel(…, mark: CitationMark? = nil, requirement:)` | `MetadataBoardView.swift` | The dot sits in the label's existing leading inset (`PVReorderHandle.width`, 20pt, where a saved row draws its reorder handle), centred, top-aligned with the name's first line, so the name and value columns stay where they are on every row; this is the board's gutter (it draws 24pt) mapped onto the column the board already has. A name that wraps keeps the dot on its first line (`d20-10`). nil (saved rows, unread fields) draws the inset empty. `MetadataBoardLabel` gains `nameHidden: Bool` (default false): the inherited row sets it and drops its `.accessibilityHidden(true)` on the whole label, so the name stays hidden and the dot is its own element |
| No ✕ | — | `MetadataBoardSuggestionRow` and `MetadataBoardInheritedRow` take `onDismiss: (() -> Void)?` and draw `MetadataBoardSuggestionDismiss` only when it is set (D-4); a 28pt spacer keeps the row's columns where they were | The inherited row's `restingTrailing` is the spacer then |
| Mark source | `entry.citationMark`, `entry.requirement` | read by both empty-row kinds | Saved rows draw none |

The explanation's text, chosen in the row from `citationMark` and `requirement` (display only; the engine decided which):

| Row | `help` |
| --- | --- |
| `.needed`, no alternatives | `metadataNeededTip` |
| `.needed`, alternatives | `metadataNeededTip` + " " + `metadataNeededAlternatives(optionNames(alternatives))` + ".": "Needed for the citation. Or fill in Author." (AC-1.2) |
| `.used`, requirement needed, `inherited` set | `metadataAnsweredByLevelTip(level: levelName(inherited.level))` |
| `.used`, requirement needed, no `inherited` | `metadataAnsweredTip` |
| `.used`, requirement used | `metadataUsedTip` |

States: an empty board as today; a board with every row marked draws them all; a saved row never shows a dot. Accessibility per D-7 and D-11: the dot is a button ("Needed for citation" / "Used in citation") with its explanation as hint, then the input with the spoken name. Identifiers `<prefix>.<fieldID>.needed` (solid and ring) and `<prefix>.<fieldID>.used`.

### Strings

L10n keys *(new)*, in `L10n.Sources` beside `metadataInheritedFrom`, each in `Localizable.xcstrings`:

| Key | English |
| --- | --- |
| `sources.page.metadataNeededDot` | "Needed for citation" (the dot's label; a `LocalizedStringResource`, as `metadataUsedDot`) |
| `sources.page.metadataUsedDot` | "Used in citation" (the dot's label) |
| `sources.page.metadataNeededTip` | "Needed for the citation." |
| `sources.page.metadataNeededAlternatives` | "Or fill in %@" (argument: the names, joined with ", or "); also the input's VoiceOver hint. It, `metadataAnsweredByLevelTip(level:)` and `metadataRequirementName(field:mark:)` are functions returning `String`; the four other tips are resources the row resolves with `L10n.string` |
| `sources.page.metadataAnsweredByLevelTip` | "Needed for the citation. The %@'s value answers it." (argument: the level's name) |
| `sources.page.metadataAnsweredTip` | "Needed for the citation. Another field already answers it." |
| `sources.page.metadataUsedTip` | "Used in the citation if filled." |
| `sources.page.metadataRequirementNeeded` | "%@, needed for citation" |
| `sources.page.metadataRequirementUsed` | "%@, used in citation" |

`metadataRequirementName(field:mark:)` picks the last two. The board's tooltip wording ("required to display the citation properly") is replaced by these, so the dot and VoiceOver say "needed" alike (user, 2026-11-28). Changed: none.

## 7. Steps

**STEP-1 — Carry the requirement into Swift**
Files: `macos/App/Platform/GenealogyStore.swift`, `macos/App/Platform/GoStore.swift`, `macos/ProvenenciaTests/CatalogFixtures.swift`, `macos/ProvenenciaTests/MetadataRequirementMappingTests.swift` *(new)*. Skill: `add-swift-test`.
Do: D-1, D-2; `CitationNeed` in `CitationFormatVocabulary.swift`. Make `mapMetadataEntry` and the two new mappers `static` (not `private`) so T-1 calls them, as `SourceMappingTests` calls its mappers. Add `requirement: CatalogCitationRequirement? = nil` to `catalogMetadataEntry`.
Check: T-1 passes; `xcodebuild test` builds with no warning.

**STEP-2 — The mark rule**
Files: `macos/App/Platform/GenealogyStore.swift`, `macos/App/Platform/CitationFormatVocabulary.swift`, `MetadataRequirementMappingTests.swift` (STEP-1's file).
Do: D-3; `isDismissible` (D-4).
Check: T-2 passes.

**STEP-3 — A needed field cannot be dismissed in a draft**
Files: `macos/App/Features/MetadataBoard/MetadataDraftHost.swift`, `core/database/sourcemetadata/testdata/draft_board_scenarios.json`, `macos/ProvenenciaTests/MetadataDraftHostParityTests.swift`, `macos/ProvenenciaTests/MetadataDraftHostTests.swift`.
Do: D-4, D-8.
Check: T-3, T-4 pass; `CGO_ENABLED=1 go test -tags fts5 ./core/database/sourcemetadata -run TestDraftBoardScenarios` passes.

**STEP-4 — A draft host's writes re-read its requirements**
Files: `macos/App/Features/MetadataBoard/MetadataDraftHost.swift`, `macos/ProvenenciaTests/MetadataDraftHostTests.swift`.
Do: D-10, D-12; `GenealogyStore.draftBoardAnnotator` (Codebase fit).
Check: T-6 passes; `MetadataDraftHostTests`, `MetadataBoardModelTests` and `MetadataDraftHostParityTests` stay green.

**STEP-5 — Each sheet passes its re-read**
Files: `macos/App/Features/Sources/ArtifactSheetModel.swift`, `SourceGraphFormModel.swift`, `SourcePageContext.swift` (`readDraftBoardForAdd`'s `[source]` parents become an internal `draftParents` the two sheets pass); `macos/App/Features/CitationComposer/CitationMetadataSheetModel.swift`; `macos/ProvenenciaTests/SourcePageModelTests.swift` (the Artifact sheet's tests sit there), `SourceGraphFormModelTests.swift`, `CitationComposerModelTests.swift`.
Do: each sheet builds its host with `annotate: context.store.draftBoardAnnotator(projectDir:level:owner:parents:)`: the Artifact sheet level `.artifact`, owner `{ created ?? the edited Artifact }`, parents `draftParents`; the graph form level `.graph`, owner the edited graph or nil, parents `draftParents`; the Citation sheet level `.citation`, owner the Citation, parents `[]` (it is edit only).
Check: T-7 passes.

**STEP-6 — Copy**
Files: `macos/App/Platform/L10n.swift`, `macos/App/Resources/Localizable.xcstrings`, `macos/ProvenenciaTests/L10nResolutionTests.swift`. Skill: `add-localized-string`.
Do: § 6 Strings; D-6 (`optionName`, `optionNames`, `missing` calling them).
Check: T-5 passes; `python3 scripts/check-localizable-xcstrings.py` passes; the format editor's missing line reads as before (its tests stay green).

**STEP-7 — The status dot in the kit**
Files: `macos/App/DesignSystem/Components/StatusDot/PVStatusDot.swift` *(new)*, `macos/App/DesignSystem/Components/HelpIcon/PVHelpIcon.swift`, `macos/ProvenenciaTests/PVHelpIconTests.swift` *(new)*, `docs/design-system-layers.md` (the kit list). Skill: `add-ui-component`.
Do: D-11; `#Preview`s for the three styles and a dot help icon (the project's synchronized groups pick the new file up).
Check: the previews draw; the icon `PVHelpIcon`s look and behave as before (the Source page Metadata header's).

**STEP-8 — Draw the marks on every board**
Files: `macos/App/Features/MetadataBoard/MetadataBoardView.swift`. Skill: `add-ui-component`.
Do: § 6 macOS; D-4, D-5, D-7, D-9, D-11.
Check: the app builds; manual check 1 – 7 against the board's frames.

**STEP-9 — Docs**
Files: `docs/deployment-plan/spike-15/completed.md`, `deployment-plan.md` (map row status), this plan (status), `design/S15-D20-boards-flag-needed-fields.md` → `design/archive/`, `design/README.md`, `docs/macos-client-patterns.md` (a draft board re-reads its requirements after each change).
Do: per the Definition of done.
Check: `python3 scripts/check-plan-docs.py` on the changed docs passes; links resolve.

**STEP-10 — Version**
Files: `VERSION`, `core/version.go`, `MARKETING_VERSION` in `macos/Provenencia.xcodeproj/project.pbxproj`.
Do: the next minor.
Check: `scripts/check-pr.sh` prints `check-pr: PASS`.

Commits: one per behavior. The subject is one full imperative sentence that says what changed for the researcher, ending in a period, like the rest of `git log` ("Flag an empty field the citation needs on every metadata board."). No WIP commits.

## 8. Tests

| ID | Layer | File · test | Case: input → expected | Covers |
| --- | --- | --- | --- | --- |
| T-1 | Swift | `MetadataRequirementMappingTests.swift` `mapsTheRequirement` *(new)* | Wire entry with need NEEDED, `met_elsewhere` true, alternatives [field `author` level "source", builtin "date" level "source"] → `requirement` {.needed, true, [option field author level .source, option builtin .sourceDate level .source]}; need USED → {.used, false, []}; no requirement → nil; need UNSPECIFIED → nil; `renderCitationPreview`'s missing chain mapping gives the same options (call `mapCitationOption` on the same wire option) | D-1, D-2 |
| T-2 | Swift | `MetadataRequirementMappingTests.swift` `markFollowsTheRequirement` *(new)*, a pure table | (needed, not met, no value) → `.needed`; (needed, met, no value) → `.used`; (needed, value) → nil; (used, no value) → `.used`; (used, value) → nil; nil requirement → nil; `isDismissible`: needed empty → false, used empty → true, a value → false | D-3, D-4, AC-1.3, AC-2.1, AC-2.3, AC-2.5 |
| T-3 | Swift | `MetadataDraftHostTests.swift` `dismissingANeededFieldChangesNothing` *(new)* | Entries built with `catalogMetadataEntry(…, suggested: true, requirement:)`, so `isEmptyRow` holds. Needed empty suggestion: `board.dismissSuggestion` → entries unchanged, `draft` nil, `isChanged` false; needed with `metElsewhere` and inherited → the same; used empty suggestion → removed and listed dismissed (as `dismissOnlyEmptySuggestions`) | D-4, AC-2.2 |
| T-4 | Swift | `MetadataDraftHostParityTests.swift` `scenariosMatchTheEngine` (changed) | Every scenario, "dismissing an empty needed suggestion is refused" included, compares board and draft with no needed skip | D-8 |
| T-5 | Swift | `L10nResolutionTests.swift` `boardRequirementCopy` *(new)* | `metadataAnsweredByLevelTip(level: "Source")` → "Needed for the citation. The Source's value answers it.";  `metadataRequirementName(field: "Jurisdiction", mark: .needed)` → "Jurisdiction, needed for citation"; `.used` → "URL, used in citation"; nil → "URL"; `metadataNeededAlternatives(L10n.CitationFormats.optionNames([Folio, Pages]))` → "Or fill in Folio, or Pages"; `optionNames` over [Pages, Pages, an option with neither field nor built-in] → "Pages"; `L10n.CitationFormats.missing` over a two-option chain reads as before | D-6, D-7, AC-3.1, AC-3.2 |
| T-6 | Swift | `MetadataDraftHostTests.swift` `writesReReadTheRequirements` *(new)* | Host with `annotate` returning Page `{.needed, metElsewhere: true}` once Pages is in the draft: `board.save` Pages → Page's `requirement.metElsewhere` true, its row, order and `inherited` unchanged, `annotate` got the draft holding Pages; clear Pages → `annotate` again, Page not met; a reply entry with no requirement → that entry's nil; a host entry absent from the reply → its requirement kept; two overlapping writes (a held `annotate`) → the later reply wins; `markSaved` while a call is held → the held reply is dropped; `annotate` throws an I/O error on a save → the value saved in the draft, requirements unchanged, no failure shown; `annotate` throws `sourcemetadata.invalid` with params[0] `url` on `board.save(fieldID: "url")` → `fieldErrorID == "url"`, the row still in edit, `host.draft` without the URL; the same through `board.confirmAddRow()` → `addRow.error` set and the Add row open; `reorder` → no call; `annotate` nil → no call | D-10, D-12, AC-1.6, AC-1.7 |
| T-7 | Swift | `SourceGraphFormModelTests.swift`, `SourcePageModelTests.swift` (Artifact sheet), `CitationComposerModelTests.swift` (the sheet opened through `requestEditMetadata()`) `…ReReadsRequirementsWithTheDraft` *(new)* | A row Save in each sheet → one more `FakeStore.draftMetadataBoardCalls` entry with the sheet's level and the host's `draft`; edit mode (Artifact sheet, graph form, Citation sheet): `owner` the edited owner and `parents == []`; add mode (Artifact sheet, graph form): `owner` nil and `parents` `[source]`; an Artifact create after its first Save made the Artifact: `owner` that Artifact, `parents == []` | D-10 |

Must stay green: everything `scripts/check-pr.sh` runs. Most likely to break: the `MetadataDraftHostTests` that call the host's `set`, `clear` and `dismissSuggestion` directly (they gain `try await`; `draftHostIsObservable`'s `fires` takes an async closure), `MetadataDraftHostParityTests`, the sheets' `draftMetadataBoardCalls` counts (a row Save now adds a call), `MetadataDraftHostTests` `dismissOnlyEmptySuggestions` and `anEmptyHeadTheReadReturnedClearsToEmptyAndDismisses` (their fixtures have no requirement, so they keep their behavior), the format editor's tests over `L10n.CitationFormats.missing`, `TestDraftBoardScenarios`.

## 9. Definition of done

```
- [ ] Every AC in §2 is true: test name or manual check line for each
- [ ] Every T-# in §8 exists and passes
- [ ] scripts/check-pr.sh prints check-pr: PASS (gofmt, go vet, go test, Xcode tests with no Swift warning, catalog and plan-doc checks)
- [ ] No Out line was implemented; no code outside §4 / §6 was refactored
- [ ] New user-facing copy is in L10n + Localizable.xcstrings; no stale strings left
- [ ] Sweep: each renamed or deleted name `rg`'d by its old, qualified name across `.agents/`, `.cursor/rules/`, `docs/*.md` and `L10n.swift` with no hit left; `scripts/check-guidance-names.py` passes (check-pr runs it); "hides it until S15-39" and "S15-39 removes this divergence" gone from the parity test and the scenario file
- [ ] Every row of **Rules this plan bends** has the user's answer, and its rule is updated (none)
- [ ] UI matches the agreed board; the one new kit component is `PVStatusDot` (D-11), listed in `docs/design-system-layers.md`
- [ ] Version bump as the header says (VERSION, core/version.go, MARKETING_VERSION together)
- [ ] This plan: Status → Landed in #N (date); a Landed note lists every difference from the plan
- [ ] deployment-plan.md: map row status; completed.md: one short paragraph of what shipped
- [ ] Brief moved to design/archive/ and design/README.md updated
- [ ] PR description: what shipped, AC evidence, deviations, manual check
```

## 10. Manual check

Use a new project (the seed's census, Book and Court report types). Make: Source "1880 census, Calder County" (Census) with Creator and Provider and no Jurisdiction, one Artifact, one graph and one Citation; Source "History of Calder County" (Book) with no Author; Source "Kansas Reports, vol. 12" (Court report) with Published in "Kansas Reports" and one Citation.

1. The census Source page: Jurisdiction flagged, no ✕; the other empty suggestions Used, each with ✕ (AC-1.1).
2. Save "Calder County" in Jurisdiction: a saved row, no mark. Trash it, confirm: flagged again. Save it again (AC-1.4).
3. The Book Source page: Author flagged; Author for sorting flagged with "Or fill in Author". Save Author "Ashby, Ruth": Author for sorting Used, no ✕ (AC-1.2, AC-1.3).
4. The census Artifact's sheet: Jurisdiction inherited with Used and no ✕; URL Used with ✕. Type "not a link" in URL, row ✓: the row stays open with the URL message; clear it (AC-1.7). Dismiss URL, Save: no error. Override Jurisdiction "Ottawa County", then trash it: Used again; Cancel (AC-1.7, AC-2.1 – AC-2.4).
5. Clear the census Source's Jurisdiction; open the Artifact sheet, Add an Artifact, the graph form and the Citation's metadata sheet: Jurisdiction flagged on each (AC-1.5).
6. The Kansas Reports Citation's metadata sheet: Page flagged with "Or fill in Pages"; type "112" in Pages, row Save: Page shows Used; trash Pages: flagged again; Cancel (AC-1.6).
7. Keyboard only on step 1's board: Tab to Jurisdiction's dot, Space opens "Needed for the citation.", Escape closes it, Tab moves on to the input (AC-3.4). Then VoiceOver on step 1's Jurisdiction input, step 3's Author for sorting input (before Author), and step 4's inherited Jurisdiction value (AC-3.1, AC-3.2, AC-3.3, AC-3.4).
8. Repeat steps 1 and 4 with the window at 2560pt: nothing moves; a typed value survives the resize (NF-W1).

## 11. Risks and stop conditions

| Risk | Mitigation |
| --- | --- |
| The quiet dot is too faint to see (board: `text-faint` at 70%, about 2:1) | `textMuted` at full opacity; check it against the card in both themes at implementation (user, 2026-11-28) |
| A long field name wraps in the 132pt column | Frame `d20-10`: the dot stays on the first line |
| A dot per empty row adds up to 30 tab stops on a board | Accepted (user, 2026-11-28); the dot comes before its input, so Tab order follows the row |
| Extracting `optionName` changes the format editor's missing line | T-5's `missing` case and the editor's tests |

**Stop and report if:**

- `PVHelpIcon` cannot draw a `PVStatusDot` without changing its icon callers' look or keyboard behaviour.
- A tab stop per marked row makes a board of 30 rows unusable from the keyboard in the manual check (then report; the user chose focusable dots).
- S15-73 has landed (its map row reads Landed): the chain hint joins its board hint helper (map scope "Context"), which this plan does not name.
- S15-41, S15-51 or S15-66 has landed and changed `MetadataBoardSuggestionRow`, `MetadataBoardInheritedRow` or `MetadataBoardLabel` so a § 4 row is untrue.
- `mapMetadataEntry` is not the only place a `MetadataWorkspaceEntry` becomes a `CatalogMetadataEntry`.
- The draft read's reply, for a draft holding an alternative's value, does not set `metElsewhere` on the head (then the overlay misses the draft, and S15-74 is wrong, not this plan).
- A board entry reaches Swift with `met_elsewhere` true on a used requirement.
- T-4 fails on a scenario other than the needed one.

## 12. Open questions

None.

## 13. PR

**Title:** S15-39 — Metadata boards flag needed fields
**Body:** objective in one sentence; what shipped against US-1 – US-3; AC evidence; deviations from the plan; manual check; `Plan: docs/deployment-plan/spike-15/prs/S15-39-boards-flag-needed-fields.md`.
