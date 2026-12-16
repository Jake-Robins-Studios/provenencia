# S19-15 — Connect onto the selected Citation

**Status:** Landed in #1282 (2026-12-16)
**Spike / slice:** Spike 19 · Slice 3 — Entry on the cards
**Map row:** [`../deployment-plan.md`](../deployment-plan.md#pr-map)
**Brief:** [S19-D7](../design/archive/S19-D7-connect-sheet.md) (the Connect sheet, the sentence menu's Edit, the toasts), board agreed 2026-12-16; [S19-D3](../design/S19-D3-card.md) CD-23, CD-24 (the connection card), board agreed 2026-12-10
**Board:** the Evidence graph board, https://claude.ai/artifact/VTZV29RdLdoNapYLDiEEZd: canvas "Evidence graph canvas", section "Spike 19 · S19-D3", frame `cd-12` (the connection card at rest and with its open row); file `Sheets`, section "Connect", frames `cn-1a` – `cn-5`. The implementer opens the link; it decided a 440 pt sheet at both widths, New term… under a hairline with a plus mark, and the subtitle reading the typed word while New term shows
**Depends on:** S19-08 ([#1238](https://github.com/Jake-Robins-Studios/provenencia/pull/1238)), S19-10 ([#1246](https://github.com/Jake-Robins-Studios/provenencia/pull/1246)), S19-11 ([#1252](https://github.com/Jake-Robins-Studios/provenencia/pull/1252)), S19-14 ([#1275](https://github.com/Jake-Robins-Studios/provenencia/pull/1275)), all landed; S19-D7 (board agreed 2026-12-16)
**Blocks:** S19-16, S19-21
**Branch:** `s19-15-connect-onto-citation`
**Version bump:** minor — Connect saves on the graph, a connection's role can be changed there, and a connection card takes rows in place ([`docs/versioning.md`](../../../versioning.md))
**Skills to load:** [`add-ui-component`](../../../../.agents/skills/add-ui-component/SKILL.md), [`add-localized-string`](../../../../.agents/skills/add-localized-string/SKILL.md), [`add-swift-test`](../../../../.agents/skills/add-swift-test/SKILL.md)
**Rules that bind:** `.cursor/rules/macos-client.mdc`, `.cursor/rules/swift-tests.mdc`, `.cursor/rules/design-system-layers.mdc`
**Context:** [feature §5](../evidence-entry-on-cards.md#5-connections); [S19-14](S19-14-move-to-citation.md) and [S19-10](S19-10-edit-saved-row.md) (their **Landed** notes); [canvas kit README](../../../../macos/App/Features/GraphCanvas/Kit/README.md); working rules "Connect stays arm-and-click and writes onto the selected Citation", "A row's context menu holds Edit, Delete and Move to Citation…", "One Observation entry model, not a copy", "An Observation write patches its graph", "One brief covers the whole card"
**Planned:** 2026-12-12 against `main` @ `fb33712`
**Review:** [review log](S19-15-connect-onto-citation.review.md) — Fits with changes; Ready with changes (2 rounds)
**Landed:** `main` was 0.85.2, so the bump is 0.85.2 to 0.86.0. Differences from the plan: `ObservationBridgeTermRow.make` takes `saved: (id: String, ref: String)?`, not a `CatalogObservation?` (`CatalogObservation` has no convenient initializer), and the type is not Equatable, so T-10 compares the draft's fields; `EvidenceConnectDraft` also holds `endpointAID` and `endpointBID` (the sentence's reading order) for the subtitle; two L10n keys beyond the list, `connectNewTermSpoken` (the pinned row's VoiceOver reading) and `connectFailedTitle` (a failed no-term write); `EvidenceGraphSheet.copy` takes a `sentence:` closure; `PVComboBoxMatch` gained the pure `Pick`, `pick` and `tabTakes` so T-13 needs no view; the no-term, refused-pair and Citation-less tests build on `editableModel()` (a shown Artifact with a selected Citation), because `citeAvailability` is now checked before the pair, and `BridgeKindDescriptorTests` seeds the term Properties its vocabularies now need. Review round 1 changed three more things: the sheet's Citation line is `CitationLineDisplay.closedLabel` (now also taking a `CatalogCitation`), as the Move sheet reads it, so a Citation with no description reads its first transcription line, not the bare ref (this supersedes the Design "Citation line" bullet); `EvidenceBridgeEdgeSummary.cardLabel` is the one rule for a card's label (a connection's is its sentence), which a connection card's Value sheet and the open row's spoken name both read; and Return on a selected connection opens its sentence's Edit, passing through when the rule has no term.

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

A researcher connects two cards without leaving the graph. Connect writes the connection onto the selected Citation; a type with a term (a Role, a Relationship type) asks for it first in a small sheet whose list ends in New term…, typed in the same sheet. The new card shows selected and Connect disarms. The term is changed from the sentence's menu, Edit. A connection card takes extra rows in place, as a Subject card does; its Edit button, description sheet and citation pencil go (S19-D3 CD-23). From feature §5 and the user's answers of 2026-12-12.

**Why now.** Connect is the last way onto the graph through the composer, and S19-16 removes the composer's `connect` entry, today the only role edit.

**What stays.** Arm-and-click and Escape; the refused-pair toast; the engine's halfway placement; the composer's bridge dialog until S19-16; the uncited connection card's look.

## 2. User stories

**US-1.** As a researcher, I connect two cards and the connection cites the selected Citation, asked only for what its type needs.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-1.1 | Connect armed, CIT-7K2QM selected; click an Event, then a Place (location: no term) | No sheet; one connection is written on CIT-7K2QM; Connect disarms; the new card is selected; toast "Connection saved", body "‹sentence› · ‹ref›" (CN-1) |
| AC-1.2 | Click a Person, then an Event (participation, term Role) | The Connect sheet opens: title "New connection", subtitle the sentence with no term, Role field focused and empty, the Citation line, Connect off (CN-2) |
| AC-1.3 | In AC-1.2's sheet choose Father, then Connect | One connection with its Role row Father, on CIT-7K2QM; as AC-1.1 after (CN-3) |
| AC-1.4 | Choose New term…, type "Godparent", Connect | The term Godparent is added to Role, then the connection is written with it (CN-4) |
| AC-1.5 | AC-1.4 where the term saves and the connection write fails | The sheet stays, Godparent chosen in the list, the New term field gone, the engine's message in a danger Callout (CN-5) |
| AC-1.6 | Cancel or Escape on the sheet | It closes; Connect stays armed with the first card picked. With text in New term, "Discard changes?" asks first (CN-6) |
| AC-1.7 | The shown Artifact has no Citations; pick two cards | Nothing written, no sheet; danger toast "No Citation to cite"; Connect stays armed with the first pick (CN-8) |
| AC-1.8 | Pick a Person, then a Place | Today's refused-pair toast; the first pick kept (unchanged) |

**US-2.** As a researcher, I change a saved connection's role from its sentence.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-2.1 | Right-click a participation card's sentence | Menu: Edit, Move to Citation… (CN-7) |
| AC-2.2 | Right-click a location card's sentence (no term) | Menu: Move to Citation… alone |
| AC-2.3 | Edit; Witness is chosen; choose Father; Save | Sheet "Edit connection", Save off until the term changes; the term row is updated in place (same id and ref); the sentence reads father; no toast |
| AC-2.4 | Edit on a connection with no term row | Save adds one term row on the Citation of the sentence's first row |

**US-3.** As a researcher, a connection card works like a Subject card for its extra rows.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-3.1 | Add property on a marriage card | The open row opens on the card in its property step; Date is offered; Relationship type, Person and Related to are not; Return, a date's sheet, Return saves a Date row on the selected Citation and a fresh row opens (CD-24) |
| AC-3.2 | Double-click (or the row menu's Edit on) a marriage's Date row | It opens in place, as on a Subject card (S19-10); no composer location is returned |
| AC-3.3 | A connection card at rest | Type line with ref, the sentence over the full body width, extra rows, Add property; no Edit icon, no citation pencil (CD-23) |
| AC-3.4 | VoiceOver on a connection card | Actions: Add property, Delete; no Edit, no Edit Citation |

## 3. Scope

| In | Covered by |
| --- | --- |
| Connect writes onto the selected Citation; a term sheet when the type has a term (CN-1 – CN-3, CN-8) | STEP-4, STEP-5, AC-1.1 – AC-1.3, AC-1.7 |
| New term… pinned last in the sheet's term list, typed in the sheet (CN-4, CN-5) | STEP-2, STEP-3, STEP-5, AC-1.4, AC-1.5 |
| Cancel keeps Connect armed with its first pick (CN-6) | STEP-5, AC-1.6 |
| Edit on the sentence's menu changes the term (CN-7) | STEP-6, US-2 |
| The connection card redrawn: no Edit icon, no citation pencil, sentence full width (CD-23) | STEP-7, AC-3.3, AC-3.4 |
| Extra rows on a connection card through the open row, added and edited (CD-24) | STEP-8, STEP-9, US-3 |
| A bridge's term Property is not offered as an extra row, on the card and in the composer | STEP-1, AC-3.1 |
| The bridge edit sheet and its strings removed; the composer handoff removed | STEP-4, STEP-7 |
| CN-W1: the sheet keeps its width at Wide | STEP-5, manual check 2 |

| Out | Home |
| --- | --- |
| A graph patch for a connection write (`addBridge` makes a Subject, so it reloads) | not planned: as placing a card does (D-10) |
| Changing a connection's ends | not planned: delete and connect again (S19-D7 § 2.2) |
| Removing the composer's `connect` entry, `CitationBridgeDraft`, `CitationConnections` and the location's connect fields | S19-16 |
| The keyboard Connect picker | S19-21 |
| VoiceOver actions for the sentence's menu | S19-19 |
| A lock flag for term vocabularies (hiding New term… on Place relationship type) | not planned: the engine's refusal shows (Edges) |
| Editing an uncited connection card's stored label (its sheet goes) | not planned: old data only; delete and connect again |

## 4. Current state

| Area | Where | Today |
| --- | --- | --- |
| Connect pick | `macos/App/Features/EvidenceGraph/EvidenceGraphModel+Tools.swift` `completeConnectPair`, `consumeComposerHandoff` | Checks the pair against the model's own `connectRules`, then sets `pendingComposerHandoff` to the composer's connect location; nothing is written on the graph |
| Handoff readers | `EvidenceGraphDocument.swift` `pointer.onConnectPick`; `EvidenceGraphView.swift` `saveSheet` (`.create` case) | Navigate to the handoff |
| Graph model | `EvidenceGraphModel.swift` `pendingComposerHandoff`, `connectRules` | Only `completeConnectPair` reads `connectRules`; `connectRulesError` stays (toggle, prepare) |
| Locations | `EvidenceGraphLocations.swift` `connectComposerLocation`, `composerLocationForBridgeCitation`, `composerLocation(for:)` | Each has one app caller this PR removes |
| Shared bridge rules | `macos/App/Features/Catalog/ObservationEntry/ObservationBridge.swift` `ObservationBridgePair.resolve`, `ObservationBridgeValues.write`; `ObservationEntryModel.addBridge`, `addTerm` | The graph does not use them; `resolve` returns `.ready(rule, nil)` when the rule's term Property is not loaded |
| New term rules | `ObservationNewTermDraft.swift`; `EvidenceGraphNewTermForm.swift` (its field); `EvidenceGraphModel+Sheets.swift` `confirmNewTerm` | One draft for the card's sheet and the composer; its field is private to the form |
| Cite rule | `EvidenceGraphModel.swift` `addPropertyAvailability`; `EvidenceCanvasCard.swift` `EvidenceAddPropertyAvailability` | Named for Add property alone |
| Refusal words | `macos/App/Features/Catalog/Connect/ConnectRefusalCopy.swift` `copy(fromTypeKey:…)`; `CitationComposerAuthoring.swift` | The composer maps `ObservationBridgeRefusal` to words itself |
| Composer role write | `macos/App/Features/CitationComposer/CitationConnections.swift` `performCommitRole` | Builds `ObservationRowValues` for the term row, updates or adds it; the only role edit |
| Offered Properties | `ObservationVocabulary.swift` `listedProperties` | Excludes a bridge type's edge keys but not its term key, so a second Role row is offered |
| Sheets | `EvidenceGraphSheet.swift` `CardKind`, `.edit`, `isBridge`, `fields`, `badgeKind`, `copy`, `canConfirm`, `width`, `identifierPrefix` | `.edit(_, .bridge, _)` is the bridge sheet; `canConfirm`, `width`, `identifierPrefix` are `if case` chains a new case falls through |
| Sheet actions | `EvidenceGraphModel+Sheets.swift` `beginEdit` (bridge branch), `confirmEdit` (`.bridge` stored label), `cancelSheet` | Bridge sheet paths |
| Presenter | `EvidenceGraphView.swift` `.pvFormDialog` body switch, `saveSheet` | One case per sheet |
| Card actions | `EvidenceGraphModel+CardActions.swift` `performCardAction`, `addProperty`, `openRowMenu`, `hasSentence` | Bridge Edit opens the sheet; Edit Citation goes to the composer; Add property and a row edit on a bridge go to the composer |
| Sentence menu | `EvidenceRowMenu.swift` `items(target:run:)` | `.sentence`: Move to Citation… alone |
| Bridge card | `EvidenceBridgeCard.swift` `editActionID`, `editCitationActionID`, `actionTargets`; `EvidenceBridgeCardLayout.swift` `editCitationIcon`, `editCitationHit`, `rows`, `add`, body width `- 20` | No open row slot; pencil and Edit hits |
| Header | `EvidenceCardPartLayouts.swift` `EvidenceCardHeaderLayout` `editIcon`, `editHit`; `EvidenceCardView.swift` `paintHeader` | Every header has and paints the Edit icon |
| Card view | `EvidenceCardView.swift` `paintBridge`, `adoptLive` (`!next.isBridge`) | Paints the pencil; a bridge never goes live |
| Shape | `EvidenceCardLayout.swift` `EvidenceCardShape.init`, `.openRow` | A bridge gets no open row |
| VoiceOver | `EvidenceCanvasCard.swift` `namedActions` (`.bridge`) | Edit, Edit Citation, Add property, Delete |
| Open row | `EvidenceCardEntryController.swift` `init` (`saved:`), `savedObservation` (static and instance), `propertyOptions`, `subjectKind`, `subjectLabel`, `start(of:)`, `submit` fresh-row branch; `EvidenceGraphSnapshot.savedRow` | Every check is `snapshot()?.primary(id:)`; `savedRow` already knows a bridge's rows |
| Live row | `EvidenceCardLiveRowView.swift` `init`; `macos/App/DesignSystem/Tokens/PVColor.swift` `PVKindColors` | Style from `controller.subjectKind`; `paintBridge` hard-codes its colors |
| Reveal | `EvidenceGraphDocument.swift` `revealOpenRow` | Primary cards only (`EvidenceSubjectCard.edgeFrame`) |
| Sentence words | `macos/App/Features/Catalog/Connect/EvidenceBridgeEdgeSummary.swift` `sentence(for:in:orders:…)`, `termObservation` (private) | Only a placed bridge can be worded |
| Combo box | `macos/App/DesignSystem/Components/ComboBox/PVComboBox.swift` `PVComboBoxMatch.filter`, `commit`; `macos/App/Features/GraphCanvas/Kit/GraphCanvasPicker.swift` `GraphCanvasPickerState.pick`; `GraphCanvasPickerView.swift` `refilter` | No pinned row; the canvas picker's is an action that keeps the typed text |
| Test store | `macos/App/Platform/FakeStore.swift` `createCitedBridge` | No error hook |
| Strings | `macos/App/Platform/L10n.swift` `BridgeKindCopy.editTitle`, `EvidenceGraph.editRelationshipTitle` … `editOrganizationParticipationTitle`, `editCitationAccessibility` | Bridge sheet and pencil only |
| Sheet and kind tests | `macos/ProvenenciaTests/EvidenceGraphSheetTests.swift` (`.fields`, `isBridge`, `.edit(…, .bridge …)`); `BridgeKindDescriptorTests.swift` (`editRelationshipTitle`, `copy.editTitle`) | Pin the bridge sheet's fields and titles |
| Tests | `EvidenceGraphModelTests.swift`, `EvidenceBridgeCardLayoutTests.swift`, `GraphCanvasEdgeGeometryTests.swift`, `EvidenceCardPartLayoutTests.swift`: the tests §8 replaces or deletes | Pin today's handoff, sheet and pencil |

**Precedent.** S19-14 ([#1275](https://github.com/Jake-Robins-Studios/provenencia/pull/1275)): a sheet case holding its draft (`.moveRow(EvidenceMoveDraft)`), its form (`EvidenceGraphMoveForm`), the model's `beginMove…` / `chooseMove…` / `cancelMove` / `confirmMove` written back around the save, and the sentence menu. Copy that shape for `.connect`. S19-10 ([#1246](https://github.com/Jake-Robins-Studios/provenencia/pull/1246)): the open row in a saved row's slot (`EvidenceCardRowSlot.open`). S19-08: the canvas picker's `pinnedOption` New term… row.

## 5. Decisions

| ID | Decision | Why | Rejected |
| --- | --- | --- | --- |
| D-1 | One PR, over the size budget (user, 2026-12-12) | The user's call | Splitting the extra rows off |
| D-2 | `ObservationBridgePair.resolve` decides the pair, returning `.incomplete` when the rule's term Property is not loaded; `ConnectRefusalCopy.copy(for:)` words `.refused` | Working rule "One Observation entry model"; no connection saves without its term | The model's own `connectRules` |
| D-3 | The sheet asks for the rule's term alone; no rule asks for anything else | `CatalogConnectRule` carries one `disambiguation` | A generic "required properties" form |
| D-4 | After a save Connect disarms and the new bridge is selected (user, 2026-12-12); Cancel or Escape keeps Connect armed with its first pick | Cancel mirrors a refused pair | Staying armed after save |
| D-5 | New term… is the term `PVComboBox`'s pinned row; it shows a New term field in the same sheet, seeded with the typed text (user, 2026-12-12). Connect adds the term, then writes the connection with it | No nested sheet | A second sheet; a separate button |
| D-6 | The pinned row follows the canvas kit's rules (`GraphCanvasPickerState.pick`): always listed; an action never written to `selection`; Tab skips it; Return (even as the only row) or a click hands `onPinned` the typed query. The box then shows its selection's label or placeholder, as on Escape | One meaning for one concept in both pickers | Committing it like a row |
| D-7 | Connect reads `citeAvailability`: `.needsCitation` → danger toast, pick kept. The write cites `citations.selectedCitationID`; nil writes nothing, as `submitAdd` | One cite rule; navigating to New Citation would lose the pick | A second "no Citation" check |
| D-8 | The draft is `EvidenceConnectDraft` in `EvidenceGraphSheet.connect`; it reuses `ObservationBridgeValues` and `ObservationNewTermDraft` | Precedent S19-14; the new-term and bridge rules stay in one place | Model properties beside the sheet |
| D-9 | Edit is in the sentence menu only when the bridge's rule has a term (user, 2026-12-12: the card's title menu). It edits the term row the sentence reads, else adds one (STEP-6) | The card's Edit button goes | Edit always shown, off for no term |
| D-10 | A connection write keeps `addBridge`'s effects reload; no Subject patch | One reload per click, as `confirmCreate` | A Subject patch (Go, proto, Swift) |
| D-11 | One builder of a bridge's term row, `ObservationBridgeTermRow` (Codebase fit); callers write with `updateObservation` / `addObservations` | One home; the write API stays primitive | A throwing write that also returns a refusal |
| D-12 | `listedProperties` excludes the bridge rule's `sentencePropertyKeys` (edges and term) | A second term row would sit outside the sentence | Edges only |
| D-13 | The open row on a bridge is the Subject card's open row whole; its colors are `PVKindColors.bridge`, read by the painter and the live row | CD-24 "the same open row"; one token home | Colors on the view or the controller |
| D-14 | `CardKind` goes; `.edit` carries `EvidencePrimaryKind`; `fields` goes (the form reads `primaryFields`) | One case left | A one-case enum |
| D-15 | The subtitle is the sentence the card would read, recomputed through the split `EvidenceBridgeEdgeSummary.sentence` from the chosen term, or from the typed word (no key) while New term shows (`cn-2` state 2) | One wording home | `BridgeComposerWording` (leaves in S19-16) |
| D-16 | The sheet is dirty only while the New term field holds text | A list pick is one click to redo (CN-6) | Dirty on any term |
| D-17 | `canConfirm(row:)`, `width` and `identifierPrefix` become exhaustive switches with no `default`, as `isRunning` and `isDirty` are; `.connect` gets an arm in each | The next case must not compile with a silent default | A draft protocol (half the cases cannot conform) |

**Rules this plan bends.** Working rule "A row's context menu holds Edit, Delete and Move to Citation…" gave the sentence Move to Citation… alone → the card's Edit button goes, so Edit (the term) joins the sentence's menu → user, 2026-12-12 → rule updated in the map in the planning commit. Working rule "Connect stays arm-and-click…" gains the term-only sheet, New term in the sheet, disarm-and-select and the sentence's Edit (user, 2026-12-12), same commit.

## 6. Design

### Codebase fit

| New *(this PR adds)* | Kind | Closest existing | Why not reuse or extend it |
| --- | --- | --- | --- |
| `EvidenceConnectDraft` *(new)*, `EvidenceConnectDraft.swift` | type | `EvidenceMoveDraft` | Different fields (sketch below) |
| `EvidenceGraphConnectForm` *(new)* | view | `EvidenceGraphMoveForm` | Different fields; same shape |
| `ObservationNewTermField` *(new)*, a `PVField` + `PVInput` on `Binding<ObservationNewTermDraft>` with `label:` and `placeholder:`, focus and error included | view | the field in `EvidenceGraphNewTermForm` | Extracted: the card's sheet and the Connect sheet both use it |
| `EvidenceGraphSheet.connect(EvidenceConnectDraft)`, `connectDraft` | case, accessor | `.moveRow`, `moveDraft` | Extends the enum |
| `EvidenceGraphModel+Connect.swift` *(new)*: `completeConnectPair(originID:targetID:) async`, `beginEditConnection(subjectID:) async`, `chooseConnectTerm(_ termID: String)`, `beginConnectNewTerm(typed: String)`, `cancelConnect()`, `confirmConnect() async -> Bool` | extension | `+Sheets` Move section | `+Tools` keeps arming; `+Sheets` is long |
| `ObservationBridgeTermRow` *(new)* in `ObservationBridge.swift`: `enum { case update(CatalogObservation), add(CatalogObservationDraft) }`, `static func make(bridgeID:termProperty:termID:citationID:saved: CatalogObservation?, vocabulary:) -> Result<Self, ObservationEntryRefusal>` (an update carries `citationID`, as `performCommitRole` sets it); `ObservationBridgeValues.write` builds its term draft through `.add`'s path, `subjectID` empty | type | `performCommitRole`'s body; the inline term draft in `ObservationBridgeValues.write` | Moved out; both callers write it |
| `PVComboBox` `pinnedOption: PVComboBoxOption? = nil`, `onPinned: ((String) -> Void)? = nil` *(new)* | parameters | `GraphCanvasPickerView.pinnedOption` | Same concept, kit layer |
| `PVComboBoxMatch.filter(_:query:pinned:)` *(new overload)* | static func | `filter(_:query:)`, `GraphCanvasPickerView.refilter` | One row builder for both pickers |
| `EvidenceBridgeEdgeSummary.sentence(kind: EvidenceBridgeKind, endpointAID: String?, endpointBID: String?, term: String?, termKey: String?, in: EvidenceGraphSnapshot, orders:) -> String` *(new)* | func | `sentence(for:in:…)` | Split out: nouns and the event type are read from the snapshot inside, as today; `sentence(for:)` passes its term row's display and product key. The sheet passes the chosen term's label and its key when `CatalogOrigin.isProduct(term.origin)`, else nil |
| `EvidenceGraphSnapshot.cardObservations(id:) -> [CatalogObservation]?` *(new)* | func | `savedRow(_:onCard:)` | A primary's `observations` or a bridge's `extraObservations`; nil for no card; `savedRow` reads it |
| `EvidenceBridgeEdgeSummary.termObservation(for: EvidenceGraphPlacedBridge) -> CatalogObservation?` | visibility | the private `termObservation(key:in:)` | Internal; `termKey`, `termDisplay` and `beginEditConnection` read the row the sentence shows |
| `EvidenceCardRowSlot.placing(rows: [EvidenceCardRowLayout], open: EvidenceCardOpenRow?, openLayout: EvidenceCardOpenRowLayout?, add: EvidenceCardAddSlot) -> (slots: [EvidenceCardRowSlot], add: EvidenceCardAddSlot?)` *(new)* | static func | the slot block in `EvidenceSubjectCardLayout.init` | Moved so both layouts call it |
| `PVKindColors.bridge` *(new)* | token | `PVKindColors.neutral` | The literals in `paintBridge` move here |
| `EvidenceCardEntryController.onBridge: Bool` *(new)* | property | `subjectKind` | The live row picks `.bridge` colors from it |
| `EvidenceCiteAvailability`, `EvidenceGraphModel.citeAvailability` | rename | `EvidenceAddPropertyAvailability`, `addPropertyAvailability` | One rule, two readers |
| `ConnectRefusalCopy.copy(for: ObservationBridgeRefusal, fallbackMessage:)` *(new)* | func | `CitationComposerAuthoring`'s refusal switch | Both hosts call it |
| `EvidenceRowMenu.Target.sentence(editsTerm: Bool)` | case change | `.sentence` | Carries what the menu lists |
| `EvidenceBridgeCard.editTermActionID = "editTerm"` *(new)* | id | `moveSentenceActionID` | The menu runs it; no hit carries it |
| FakeStore `createCitedBridgeError` *(new)* | test hook | `createPropertyTermError` | T-4 |

**Deletes.** `pendingComposerHandoff`, `consumeComposerHandoff` and both readers; `EvidenceGraphModel.connectRules`; `handleConnectPick(subjectID:kind:label:)` (the id-only overload stays) and `completeConnectPair`'s `targetKind:`/`targetLabel:`; `EvidenceGraphLocations.connectComposerLocation`, `composerLocationForBridgeCitation`, `composerLocation(for:)`; `EvidenceGraphSheet.CardKind`, `isBridge`, `fields`, `canConfirm`'s label guard on `fields`, the bridge arms of `copy`, `badgeKind`, `beginEdit`, `confirmEdit`; `EvidenceBridgeCard.editActionID`, `editCitationActionID` and their hits, paint and VoiceOver actions; `EvidenceBridgeCardLayout.editCitationIcon`, `editCitationHit`; `EvidenceCardEntryController.savedObservation` (both; callers read `snapshot.savedRow`); `CitationConnections.performCommitRole`'s row building; `BridgeKindCopy.editTitle`; L10n `EvidenceGraph.editRelationshipTitle`, `editParticipationTitle`, `editLocationTitle`, `editPlaceRelationshipTitle`, `editOrganizationMembershipTitle`, `editOrganizationParticipationTitle`, `editCitationAccessibility` and their catalog entries; the tests in §8. The composer's `.connect` entry and the location's connect fields lose their producer; S19-16 deletes them.

**Next adds.** S19-16 deletes `CitationConnections` and a caller of `ConnectRefusalCopy.copy(for:)`, no copy. S19-21's keyboard picker calls `completeConnectPair(originID:targetID:)` with ids alone. A new bridge kind with a term gets the sheet and Edit with no code.

### Reach

| New path or state | Destination | Checked |
| --- | --- | --- |
| A bridge as the open row's card | `EvidenceCardEntryController`, `EvidenceCardLiveRowView`, `EvidenceCardView.adoptLive`, `revealOpenRow` | STEP-9's reads; a bridge deleted under its open row closes it (`cardObservations` nil) |
| A bridge whose rule has not loaded | open row, sentence menu | Add property opens (no sentence Property offered: `listedProperties` reads the rules); no sentence menu (`hasSentence`) |
| An uncited bridge | Add property | Opens as on an uncited Subject card |
| The sheet open while the graph reloads | `EvidenceConnectDraft` | Holds ids; `confirmConnect` re-resolves; `.incomplete` keeps the sheet with `connectEndGone` |
| A connection card clicked while Connect is armed | `handleConnectPick(subjectID:)` | Does nothing, as today (`primary(id:)` only) |
| A second click while a no-term write runs | `handleConnectPick` | Its `!isSaving` guard returns |

### Scale

At the map's Scale (110 Subjects on one graph): a connection write reloads the graph's lists once, as placing a card does (D-10); the term edit and extra rows patch. The term list is one Property's terms (tens).

### Edges

- **Assumptions.** The open row assumed a primary card's kind, label, rows and frame; a bridge supplies `onBridge`, its sentence, `extraObservations` and `EvidenceBridgeCard.contentFrame` (T-12).
- **Neighbors.** Event–Place saves at once, Person–Event asks, Person–Place and the same card twice refuse (T-1, T-2, T-6); a bridge's Date is offered, its Role not (T-11); a location's sentence has no Edit (T-9).
- **Removed inputs.** An end deleted while the sheet shows: `connectEndGone`, sheet open (T-5). A term deleted meanwhile: the engine's error shows in the Callout.
- **Real data.** Over `CatalogConnectRule.productMatrix`: 10 connecting rules; a term on participation, relationship, place relationship, organization membership (both directions) = sheet; location and organization participation = no sheet. Place relationship type is product-locked: New term… is offered and the engine's `propertyterms.ErrLocked` message shows, as on the card's term row.
- **Untrusted size.** None — no list read from outside data.

### Schema

None — no catalog change.

### Go core

None — `createCitedBridge`, `addObservationsToCitation`, `updateObservation` and `createPropertyTerm` serve as they are.

### FFI

None — no method changes.

### macOS

| Building block | Component | Home | Notes |
| --- | --- | --- | --- |
| The Connect sheet | `PVFormDialog` via the graph's `.pvFormDialog` | `EvidenceGraphConnectForm` | Width 440 at both widths (`cn-1a`, `cn-1b`, CN-W1); title, subtitle, buttons from `EvidenceGraphSheet.copy` |
| Term field | `PVField` + `PVComboBox` with `pinnedOption` New term… | the form | Label = the term Property's label; focused on open; options `vocabulary.termComboOptionsByPropertyID[termProperty.id]`; `onPinned` → `beginConnectNewTerm(typed:)` |
| New term field | `ObservationNewTermField` | the form | Under the term field while `draft.newTerm != nil`; focused when it appears. The combo box keeps its last term or its placeholder |
| Citation line | `PVField`'s help text under the term field | the form | `draft.citationLine` after "Cites" |
| Connection card | `EvidenceCardView.paintBridge`, `EvidenceBridgeCardLayout` | — | `cd-12`: no Edit, no pencil, sentence `width - 2 * paddingX`, open row in the add slot or a row's slot |

**The sheet** is `cn-1a` and `cn-2`'s six states; a danger Callout (`draft.error`) sits above Cancel and Connect (Save when editing). The pinned row sits under a hairline with a plus mark in the gutter and reads to VoiceOver as "New term, action"; the canvas picker's pinned row keeps its look.

**`EvidenceConnectDraft`** (sketch):

```swift
struct EvidenceConnectDraft: Equatable {
    enum Mode: Equatable { case new; case edit(bridgeID: String, termRow: CatalogObservation?) }
    let mode: Mode
    var values: ObservationBridgeValues          // ends in pick order (new) or the bridge's (edit); termID
    let bridgeKind: EvidenceBridgeKind?          // EvidenceBridgeKind(rawValue: rule.bridgeTypeKey); nil: empty subtitle, toast body the ref
    let termProperty: CatalogProperty
    let citationID: String
    let citationLine: String                     // fixed at open
    let ref: String                              // edit: the bridge's ref; new: "" until written
    let baselineTermID: String                   // "" for new
    var newTerm: ObservationNewTermDraft?        // nil: the field is hidden
    var error: String?
    var isSaving = false
    // canConfirm: !isSaving && (newTerm?.canConfirm ?? (!values.termID.isEmpty && values.termID != baselineTermID))
    // isDirty: newTerm?.isDirty ?? false
}
```

The flow (`+Connect`):

- **Pick.** `handleConnectPick(subjectID:)` → `completeConnectPair(originID:targetID:)`. `citeAvailability == .needsCitation` → danger toast, pick kept. `resolve`: `.incomplete` nothing; `.refused` toast, pick kept; `.ready(rule, nil)` → the no-term write; `.ready(rule, termProperty?)` → `entry.close()`, `warmTerms(for:)`, the sheet. The Citation is `citations.selectedCitationID`; nil → nothing.
- **No-term write.** `isSaving = true`; `ObservationBridgeValues(endA:endB:).write(vocabulary:)`; `entry.entry.addBridge(_:citationID:)`. Success: `tool = nil`, `selectSubject(id: bridge.id)` (the selection takes an id before the reload lands), toast with `EvidenceBridgeEdgeSummary.sentence(kind:…)` (the saved term, if any) and `bridge.ref`. Failure: danger toast with the engine's message, pick kept. `isSaving = false` either way.
- **Citation line.** `rowCitation(id:)` (as `openMove`), then `L10n.CitationMenuRow.citationClosed(ref, description)`, or the ref alone when the description is blank.
- **New term.** `beginConnectNewTerm(typed:)` sets `newTerm = ObservationNewTermDraft(propertyID: termProperty.id, label: typed)`. `chooseConnectTerm` sets `values.termID` and `newTerm = nil`.
- **Confirm.** With `newTerm`: `beginConfirm()`, write back, `entry.entry.addTerm`; failure → `newTerm.fail`. Then `values.termID = term.id`, `newTerm = nil`, write back; then the bridge write (new) or `ObservationBridgeTermRow.make` + `updateObservation` / `addObservations` (edit). Failure after the term saved: `error` set, term chosen, field gone (CN-5). Success: `sheet = nil`; new → as the no-term write; edit → no toast.
- **Write-back.** After each await, the draft is written back only `if case .connect = sheet`, as `confirmNewTerm` guards; a sheet closed meanwhile is left closed.
- **Cancel.** `cancelSheet` (`.connect`) → `cancelConnect()`: `sheet = nil`; `tool` stays `.connect(origin: values.endA)` for new; `tool` is not set, so its `didSet` does not touch the open row (closed at open). `PVFormDialog` asks first through `isDirty`.

### Strings

L10n keys *(new)*, `L10n.EvidenceGraph`: `connectNewTitle` = "New connection"; `connectEditTitle` = "Edit connection"; `connectConfirm` = "Connect"; `connectTermPlaceholder` = "Choose a term"; `connectNewTermField` = "New term"; `connectNewTermPlaceholder` = "Type the new term"; `connectCites(citation:)` = "Cites %@"; `toastConnectionSavedTitle` = "Connection saved"; `toastConnectionSavedBody(sentence:ref:)` = "%1$@ · %2$@"; `connectNeedsCitationTitle` = "No Citation to cite"; `connectNeedsCitationBody` = "Add a Citation in the Citations control, then connect."; `connectEndGone` = "One of these cards is no longer on the graph.". Reused, comments widened: `rowNewTerm` (the pinned row), `rowMenuEdit` (the sentence's Edit), `editConfirm` (Save), `createCancel`. Removed: under Deletes. Old scope copy: none.

## 7. Steps

**STEP-1 — Shared rules**
Files: `ObservationBridge.swift`, `CitationConnections.swift`, `ObservationVocabulary.swift`, `EvidenceBridgeEdgeSummary.swift`, `ConnectRefusalCopy.swift`, `CitationComposerAuthoring.swift`, `FakeStore.swift`. Skill: `add-swift-test`.
Do: D-2's `resolve` change; `ObservationBridgeTermRow` and `performCommitRole` on it (D-11); D-12; the `sentence` split (D-15); `ConnectRefusalCopy.copy(for:)` and the composer on it; `createCitedBridgeError`.
Check: `scripts/test.sh swift -only-testing:ProvenenciaTests/ObservationEntryModelTests -only-testing:ProvenenciaTests/CitationComposerModelTests` passes with T-10, T-11.

**STEP-2 — The combo box's pinned row**
Files: `PVComboBox.swift` (with `PVComboBoxMatch`), `GraphCanvasPickerView.swift`, `PVComboBoxTests.swift`. Skill: `add-ui-component`.
Do: D-6; `GraphCanvasPickerView.refilter` builds its rows with `filter(_:query:pinned:)`.
Check: T-13 and the canvas picker tests pass; every other `PVComboBox` caller unchanged (nil default).

**STEP-3 — Exhaustive sheet switches; the shared New term field**
Files: `EvidenceGraphSheet.swift`, `ObservationNewTermField.swift` *(new)*, `EvidenceGraphNewTermForm.swift`.
Do: D-17; `ObservationNewTermField` out of `EvidenceGraphNewTermForm`.
Check: `scripts/test.sh swift -only-testing:ProvenenciaTests/EvidenceGraphModelTests` green, unchanged.

**STEP-4 — Connect writes on the graph**
Files: `EvidenceGraphModel+Connect.swift` *(new)*, `EvidenceGraphModel+Tools.swift`, `EvidenceGraphModel.swift`, `EvidenceCanvasCard.swift`, `EvidenceSubjectCard.swift`, `EvidenceBridgeCard.swift`, `EvidenceCardView.swift`, `EvidenceGraphModel+CardActions.swift` (the renamed availability's readers), `EvidenceGraphDocument.swift`, `EvidenceGraphView.swift`, `EvidenceGraphLocations.swift`, `L10n.swift`, `Localizable.xcstrings`. Skill: `add-localized-string`.
Do: the Pick and No-term write flows; D-7's rename; delete the handoff (Deletes). The term branch (`.ready` with a term Property) returns, keeping the pick, until STEP-5 opens the sheet there.
Check: T-1, T-6, T-7 pass.

**STEP-5 — The Connect sheet**
Files: `EvidenceConnectDraft.swift` *(new)*, `EvidenceGraphConnectForm.swift` *(new)*, `EvidenceGraphSheet.swift` (every switch), `EvidenceGraphView.swift`, `EvidenceGraphModel+Connect.swift`, `EvidenceGraphModel+Sheets.swift` (`cancelSheet`). Skills: `add-ui-component`, `add-localized-string`.
Do: the term branch of Pick; the Citation line, New term, Confirm and Cancel flows; D-15, D-16.
Check: T-2 – T-5 pass.

**STEP-6 — Edit on the sentence**
Files: `EvidenceRowMenu.swift`, `EvidenceGraphModel+CardActions.swift`, `EvidenceGraphModel+Connect.swift`, `EvidenceBridgeCard.swift`.
Do: D-9; `beginEditConnection` reads `termObservation(for:)`, and with none the Citation of `EvidenceCitedPropertyMarks.sentenceObservations(of:).first`, as `beginMoveSentence`; it keeps `beginMoveSentence`'s guard (a bridge with sentence rows); `openRowMenu` builds `.sentence(editsTerm: bridge.rule?.termPropertyKey != nil)`; `performCardAction` runs `editTermActionID` to `beginEditConnection`.
Check: T-8, T-9 pass.

**STEP-7 — The card without Edit and the pencil; the bridge sheet goes**
Files: `EvidenceBridgeCard.swift`, `EvidenceBridgeCardLayout.swift`, `EvidenceCardPartLayouts.swift` (`editIcon`/`editHit` optional, nil for a bridge header), `EvidenceCardView.swift`, `EvidenceCanvasCard.swift`, `EvidenceGraphSheet.swift`, `EvidenceGraphModel+Sheets.swift`, `EvidenceGraphModel+CardActions.swift`, `EvidenceGraphCreateForm.swift`, `L10n.swift`, `Localizable.xcstrings`, `EvidenceGraphSheetTests.swift`, `BridgeKindDescriptorTests.swift`. Skill: `add-localized-string`.
Do: CD-23; D-14; Deletes for these files; those two test files as §8 says.
Check: T-14, T-15 pass; `rg "editCitationActionID|CardKind|editRelationshipTitle" macos` finds nothing.

**STEP-8 — The bridge layout takes the open row**
Files: `EvidenceBridgeCardLayout.swift`, `EvidenceSubjectCardLayout.swift`, `EvidenceCardPartLayouts.swift` (`placing`), `EvidenceCardLayout.swift` (`EvidenceCardShape`), `PVColor.swift` (`PVKindColors.bridge`), `EvidenceCardView.swift` (`paintBridge`, `paintRows`).
Do: the bridge layout takes `openRow:`, holds `slots` and an optional `add` through `placing`; an uncited bridge always has its add slot, as an uncited Subject card; `rows` stays a computed read; `EvidenceCardShape.openRow` reads it; `restacked` and the hit map read `slots`; D-13's colors.
Check: T-16 passes; `EvidenceSubjectCardLayoutTests` unchanged and green.

**STEP-9 — The open row on a bridge**
Files: `EvidenceGraphSnapshot.swift`, `EvidenceCardEntryController.swift`, `EvidenceCardPictureSheet.swift`, `EvidenceCardLiveRowView.swift`, `EvidenceCardView.swift` (`adoptLive`), `EvidenceGraphDocument.swift` (`revealOpenRow`: `EvidenceBridgeCard.contentFrame` for a bridge), `EvidenceGraphModel+CardActions.swift` (`addProperty`, row edit), `EvidenceBridgeCard.swift` (targets).
Do: `cardObservations` and `savedRow` on it; every primary-only check in the controller reads it; `propertyOptions` reads the card's type key (a bridge's `subject.typeKey`); `subjectLabel` is the bridge's sentence; `onBridge`; Add property and a row edit on a bridge open the row.
Check: T-12 passes; manual check 5.

**STEP-10 — Tests that pinned the old paths; docs**
Files: the tests in §4 and §8; `completed.md`, `deployment-plan.md`, this plan, `design/S19-D7-connect-sheet.md` → `design/archive/`, `design/README.md`, `S19-D3-card.md` Board line, `macos/App/DesignSystem/README.md` (ComboBox row: the pinned row), `macos/App/Features/GraphCanvas/Kit/README.md` (what the picker shares), `evidence-entry-on-cards.md` §5.
Do: rewrite or delete per §8; the DoD's docs lines.
Check: `scripts/lint.sh` prints `lint: PASS`.

Commits: one per behavior. The subject is one full imperative sentence that says what changed for the researcher, ending in a period ("Write a connection onto the selected Citation from the graph."). No WIP commits.

## 8. Tests

FakeStore's `connectRules` and Role terms (Father, Witness) already serve `EvidenceGraphModelTests`; T-4 sets `createCitedBridgeError`.

| ID | Layer | File · test | Case: input → expected | Covers |
| --- | --- | --- | --- | --- |
| T-1 | Swift | `EvidenceGraphModelTests` `aConnectionWithNoTermSavesAtOnce` *(new, replaces `eventPlaceConnectSkipsSheetAndHandsOffComposer`)* | Event, Place, CIT selected → one `createCitedBridge` on it; `sheet == nil`; `tool == nil`; selection = new id; success toast with the bridge's ref; a second pick during the write writes nothing | AC-1.1, D-4 |
| T-2 | Swift | `aConnectionWithATermOpensTheSheet` *(new, replaces `connectExcludesPlacingAndPickCreatesBridge`'s handoff half)* | Person, Event → `.connect` draft, `termProperty.key == "role"`, nothing written | AC-1.2, D-3 |
| T-3 | Swift | `theSheetSavesTheChosenTerm` *(new)* | choose Father, `confirmConnect` → bridge with role row Father on the Citation; sheet closed; disarmed. Person–Person with Spouse: the sheet's subtitle equals the saved card's sentence | AC-1.3, D-15 |
| T-4 | Swift | `aNewTermIsAddedThenConnected` *(new)* | `beginConnectNewTerm(typed: "Godparent")`, confirm → `createPropertyTerm` then `createCitedBridge` with its id; `createCitedBridgeError` set → sheet open, `values.termID` = new term, `newTerm == nil`, error set | AC-1.4, AC-1.5 |
| T-5 | Swift | `cancelKeepsTheFirstPick` *(new)* | cancel → `tool == .connect(origin: first)`; New term text → `isDirty`; an end removed then confirm → `connectEndGone` | AC-1.6, D-16 |
| T-6 | Swift | `personPlaceConnectToastsAndKeepsOrigin`, `refusedConnectReadsThePairsCopy` (kept) | unchanged | AC-1.8, D-2 |
| T-7 | Swift | `noCitationRefusesTheConnection` *(new)* | empty Citation list → danger toast, nothing written, origin kept | AC-1.7, D-7 |
| T-8 | Swift | `editConnectionUpdatesTheTermRow` *(new)* | `beginEditConnection`, `canConfirm` false until changed; Father → `updateObservation` with the row's id and ref; no term row → one added on the sentence's Citation | AC-2.3, AC-2.4 |
| T-9 | Swift | `sentenceMenuListsEditOnlyWithATerm` *(new, extends `sentenceMenuOpensOnACitedBridge`)* | participation → items Edit, Move; location → Move alone | AC-2.1, AC-2.2 |
| T-10 | Swift | `ObservationEntryModelTests` `bridgeTermRowUpdatesOrAdds` *(new)* | saved row → `.update` keeping id and ref; none → `.add`, equal to `write`'s term draft but its `subjectID`; a term Property missing from the vocabulary → `resolve` is `.incomplete` | D-2, D-11 |
| T-11 | Swift | `ObservationEntryModelTests` `aBridgeOffersNoSentenceProperty` *(new)* | relationship bridge → no `relationship_type`, `person`, `related_to`; Date offered | AC-3.1, D-12 |
| T-12 | Swift | `EvidenceGraphModelTests` `aBridgeRowOpensInPlace` *(new, replaces `aBridgeExtraRowEditGoesToTheComposer`)* | Add property on a bridge → `liveSubjectID` = bridge, nil location; save writes on the selected Citation; a row's edit opens `.edit` | AC-3.1, AC-3.2 |
| T-13 | Swift | `PVComboBoxTests` `aPinnedRowIsLastAndNeverFiltered` *(new)* | options [Father, Mother], pinned New term…: query "zz" → [New term…]; "fa" → [Father, New term…]; running it → `onPinned("fa")`, `selection` untouched; Tab skips it | D-6 |
| T-14 | Swift | `EvidenceBridgeCardLayoutTests` `aConnectionCardHasNoEditOrPencil` *(new, replaces `citedBridgeRowsAndCitationIcon`)* | hit map lacks `edit`, `editCitation`; header `editHit == nil`; body width `width - 2 * paddingX` | AC-3.3 |
| T-15 | Swift | `EvidenceGraphModelTests` `aBridgesVoiceOverActions` *(new)* | `namedActions` for a bridge → Add property, Delete | AC-3.4 |
| T-16 | Swift | `EvidenceBridgeCardLayoutTests` `openRowTakesTheAddOrTheRowsSlot` *(new)* | open add → `openRow` at the add's origin; open edit of a row → in that row's slot, `add == nil` | AC-3.1, AC-3.2, D-13 |

Deleted with their code: `bridgeEditSendsStoredLabelUnchanged`, `bridgeCitationEditOpensExistingCitation`, `editCitationStaysOnTheConnection` (its sentence and extra-row assertions move into T-12), `citedBridgeCitationEditSitsBelowSubjectEdit`, `bridgeOmitsCitationEditWhenCannotCite`. In `EvidenceGraphSheetTests` the bridge-sheet cases go and the primary cases read `primaryFields`; in `BridgeKindDescriptorTests` the `editTitle` assertions go, the other kind copy stays. `uncitedBridgeHasQuietAdd`, `headerActionHitsCenterOnTrailingIcons` and `headerHoldsTheTitleItPaints` follow the optional `editHit`. The tests of `composerLocation(for:)` go with it, and the bridge cases of `composerLocation(forObservationID:)` become T-12 cases (`rg "composerLocation\(for" macos/ProvenenciaTests` lists both).

Must stay green: everything `scripts/gate.sh` runs. Most likely to break: `EvidenceGraphModelTests`, `CitationComposerModelTests` (D-11, D-12), `EvidenceSubjectCardLayoutTests` (STEP-8), the canvas picker tests (STEP-2).

## 9. Definition of done

```
- [ ] Every AC in §2 is true: test name or manual check line for each
- [ ] Every T-# in §8 exists and passes
- [ ] scripts/lint.sh prints lint: PASS before the implementer reports; the orchestrator's gate.sh --no-perf run, beside review, prints gate: PASS (no perf) (gofmt, go vet, go test, go-verify, Xcode tests with no Swift warning, catalog and plan-doc checks); the orchestrator's one full run on the head merged with main prints gate: PASS (go-perf runs when the branch changes `api/`, `core/` (`core/version.go` aside), `go.mod`, `go.sum`, or the scripts the perf run goes through (`scripts/perf.sh`, `scripts/perf-report.py`, `scripts/test.sh`, `scripts/lib/checks.sh`))
- [ ] No Out line was implemented; no code outside §4 / §6 was refactored
- [ ] New user-facing copy is in L10n + Localizable.xcstrings; no stale strings left
- [ ] Sweep: each renamed or deleted name `rg`'d by its old, qualified name across `.agents/`, `.cursor/rules/`, `docs/*.md` and `L10n.swift` with no hit left; `scripts/check-guidance-names.py` passes (lint.sh runs it)
- [ ] Every row of **Rules this plan bends** has the user's answer, and its rule is updated
- [ ] UI matches the brief inventory; no new kit primitive unless the brief marks it New
- [ ] Version bump as the header says (VERSION, core/version.go, MARKETING_VERSION together) — or none
- [ ] This plan: Status → Landed in #N (date); a Landed note lists every difference from the plan
- [ ] deployment-plan.md: map row status; completed.md: one short paragraph of what shipped
- [ ] Brief moved to spike-19/design/archive/ and spike-19/design/README.md updated (if gated); S19-D3's Board line says CD-23, CD-24 shipped
- [ ] Domain doc updated if a rule in docs/*.md changed: feature §5 in evidence-entry-on-cards.md says the sentence's Edit changes the term
- [ ] PR description: what shipped, AC evidence, deviations, manual check
```

## 10. Manual check

On the 110-Subject Source, a graph with an Artifact and CIT-7K2QM selected; at Regular and Wide.

1. Arm Connect; click an Event, then a Place. The card appears halfway, selected, Connect off, toast "Connection saved", as fast as placing a card (else stop: D-10).
2. Arm Connect; click a Person, then an Event. The sheet looks as `cn-1a` (Wide `cn-1b`: same width, centred). Type "fa": Father highlighted, New term… last, under a hairline with its plus mark. Return. The card reads "… participated as father at …".
3. Again: type "Godp", run New term…: the field shows "Godp"; finish "Godparent", Connect. Then on the Properties page, Role lists Godparent.
4. Escape the sheet: Connect still armed, first card still marked; click another Event: the sheet opens for that pair.
5. On a marriage card: Add property → Date → its sheet → Save; a fresh row opens on the card; the card grows and its edges follow. Double-click the Date row: it opens in place.
6. Right-click the participation sentence: Edit, Move to Citation…; Edit → Witness to Father → Save: the sentence changes. Right-click a location sentence: Move to Citation… alone.
7. Switch to "Family Bible, flyleaf" (no Citations); connect two cards: "No Citation to cite".
8. The connection card has no pencil and no Edit icon, as `cd-12`; VoiceOver lists Add property and Delete. Light and dark.

## 11. Risks and stop conditions

| Risk | Mitigation |
| --- | --- |
| The live row host assumes a Subject card's geometry | STEP-9 reads only `shape.openRow`; T-12, manual check 5 |
| A pinned row changes other `PVComboBox` callers | nil default; T-13 |

**Stop and report if:**

- `EvidenceCardEntryController` needs a bridge's `EvidencePrimaryKind` anywhere `onBridge`, the bridge's type key and its sentence cannot replace.
- `createCitedBridge` with an empty locator and a Citation id refuses on the graph (it is the composer's path today).
- `PVComboBox`'s Return or highlight rules cannot take a pinned row without changing an existing caller's behavior, or the canvas picker's tests change when it builds rows through `filter(_:query:pinned:)`.

## 12. Open questions

None.

## 13. PR

**Title:** S19-15 — Connect onto the selected Citation
**Body:** objective in one sentence; what shipped against US-1 – US-3; AC evidence; deviations from the plan; manual check; `Plan: docs/deployment-plan/spike-19/prs/S19-15-connect-onto-citation.md`.
