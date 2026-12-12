# S19-15 — Connect onto the selected Citation

**Status:** Blocked — on board S19-D7
**Spike / slice:** Spike 19 · Slice 3 — Entry on the cards
**Map row:** [`../deployment-plan.md`](../deployment-plan.md#pr-map)
**Brief:** [S19-D7](../design/S19-D7-connect-sheet.md) (the Connect sheet, the sentence menu's Edit, the toasts), not drawn yet; [S19-D3](../design/S19-D3-card.md) CD-23, CD-24 (the connection card), board agreed 2026-12-10
**Board:** the Evidence graph board, https://claude.ai/artifact/VTZV29RdLdoNapYLDiEEZd: canvas "Evidence graph canvas", section "Spike 19 · S19-D3", frame `cd-12` (the connection card at rest and with its open row); file `Sheets`, section "Connect", frames `cn-1a` – `cn-5` once drawn. § 6 macOS describes each in words
**Depends on:** S19-08 ([#1238](https://github.com/Jake-Robins-Studios/provenencia/pull/1238)), S19-10 ([#1246](https://github.com/Jake-Robins-Studios/provenencia/pull/1246)), S19-11 ([#1252](https://github.com/Jake-Robins-Studios/provenencia/pull/1252)), S19-14 ([#1275](https://github.com/Jake-Robins-Studios/provenencia/pull/1275)), all landed; S19-D7 (board)
**Blocks:** S19-16, S19-21
**Branch:** `s19-15-connect-onto-citation`
**Version bump:** minor — Connect saves on the graph, a connection's role can be changed there, and a connection card takes rows in place ([`docs/versioning.md`](../../../versioning.md))
**Skills to load:** [`add-ui-component`](../../../../.agents/skills/add-ui-component/SKILL.md), [`add-localized-string`](../../../../.agents/skills/add-localized-string/SKILL.md), [`add-swift-test`](../../../../.agents/skills/add-swift-test/SKILL.md)
**Rules that bind:** `.cursor/rules/macos-client.mdc`, `.cursor/rules/swift-tests.mdc`, `.cursor/rules/design-system-layers.mdc`
**Context:** [feature §5](../evidence-entry-on-cards.md#5-connections); [S19-14](S19-14-move-to-citation.md) and [S19-10](S19-10-edit-saved-row.md) (their **Landed** notes); [canvas kit README](../../../../macos/App/Features/GraphCanvas/Kit/README.md); working rules "Connect stays arm-and-click and writes onto the selected Citation", "A row's context menu holds Edit, Delete and Move to Citation…", "One Observation entry model, not a copy", "An Observation write patches its graph", "One brief covers the whole card"
**Planned:** 2026-12-12 against `main` @ `fb33712`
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

A researcher connects two cards without leaving the graph. Connect, armed, writes the connection onto the Citation selected in the Citations control; a type that needs its term (a Role, a Relationship type) asks for it first in a small Connect sheet, whose term list ends in New term… with the new term typed in the same sheet. The new card shows selected and Connect disarms. A connection's role is changed from its sentence's menu, Edit. A connection card takes extra rows (a Date on a marriage) added and edited in place, as a Subject card does. The connection card's Edit button, its description sheet and its citation pencil go (S19-D3 CD-23). From feature §5 and the user's answers of 2026-12-12.

**Why now.** Slice 3 puts entry on the cards; Connect is the last way onto the graph that still goes through the composer, and S19-16 removes the composer's `connect` entry and its observations column, which today hold the only role edit.

**What stays.** Arm-and-click and Escape. The refused-pair toast (`ConnectRefusalCopy`). Where the engine places the new card (halfway). The composer's own bridge dialog and connection rows, until S19-16. The uncited connection card's look (old data can still hold one).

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
| Connect writes onto the selected Citation; a term sheet when the type has a term (CN-1 – CN-3, CN-8) | STEP-3, STEP-4, AC-1.1 – AC-1.3, AC-1.7 |
| New term… pinned last in the sheet's term list, typed in the sheet (CN-4, CN-5) | STEP-2, STEP-4, AC-1.4, AC-1.5 |
| Cancel keeps Connect armed with its first pick (CN-6) | STEP-4, AC-1.6 |
| Edit on the sentence's menu changes the term (CN-7) | STEP-5, US-2 |
| The connection card redrawn: no Edit icon, no citation pencil, sentence full width (CD-23) | STEP-6, AC-3.3, AC-3.4 |
| Extra rows on a connection card through the open row, added and edited (CD-24) | STEP-7, STEP-8, US-3 |
| A bridge's term Property is not offered as an extra row, on the card and in the composer | STEP-7, AC-3.1 |
| The bridge edit sheet and its strings removed; the composer handoff removed | STEP-6, STEP-9 |
| CN-W1: the sheet keeps its width at Wide | STEP-4, manual check 7 |

| Out | Home |
| --- | --- |
| A graph patch for a connection write (`addBridge` makes a Subject, so it reloads) | not planned: as placing a card does (D-10) |
| Changing a connection's ends | not planned: delete and connect again (S19-D7 § 2.2) |
| Removing the composer's `connect` entry, `CitationBridgeDraft`, `CitationConnections` and the location's connect fields | S19-16 |
| The keyboard Connect picker | S19-21 |
| VoiceOver actions for the sentence's menu | S19-19 |
| A lock flag for term vocabularies (hiding New term… on Place relationship type) | not planned: the engine's refusal shows (Edges) |

## 4. Current state

| Area | Where | Today |
| --- | --- | --- |
| Connect pick | `macos/App/Features/EvidenceGraph/EvidenceGraphModel+Tools.swift` `completeConnectPair`, `consumeComposerHandoff` | Checks the pair against the model's own `connectRules`, then sets `pendingComposerHandoff` to the composer's connect location; nothing is written on the graph |
| Handoff readers | `EvidenceGraphDocument.swift` `pointer.onConnectPick`; `EvidenceGraphView.swift` `saveSheet` (`.create` case) | Navigate to the handoff |
| Graph model | `EvidenceGraphModel.swift` `pendingComposerHandoff`, `connectRules` | Only `completeConnectPair` reads `connectRules`; `connectRulesError` stays (toggle, prepare) |
| Locations | `EvidenceGraphLocations.swift` `connectComposerLocation`, `composerLocationForBridgeCitation`, `composerLocation(for:)` | Each has one app caller this PR removes |
| Shared bridge rules | `macos/App/Features/Catalog/ObservationEntry/ObservationBridge.swift` `ObservationBridgePair.resolve`, `ObservationBridgeValues.write`; `ObservationEntryModel.addBridge`, `addTerm` | Ready; the graph does not use them |
| Composer role write | `macos/App/Features/CitationComposer/CitationConnections.swift` `performCommitRole` | Builds `ObservationRowValues` for the term row, updates or adds it; the only role edit |
| Offered Properties | `ObservationVocabulary.swift` `listedProperties` | Excludes a bridge type's edge keys but not its term key, so a second Role row is offered |
| Sheets | `EvidenceGraphSheet.swift` `CardKind`, `.edit`, `isBridge`, `fields`, `badgeKind`, `copy`, `width` | `.edit(_, .bridge, _)` is the description-only bridge sheet |
| Sheet actions | `EvidenceGraphModel+Sheets.swift` `beginEdit` (bridge branch), `confirmEdit` (`.bridge` stored label), `cancelSheet` | Bridge sheet paths |
| Presenter | `EvidenceGraphView.swift` `.pvFormDialog` body switch, `saveSheet` | One case per sheet |
| Card actions | `EvidenceGraphModel+CardActions.swift` `performCardAction`, `addProperty`, `openRowMenu`, `hasSentence` | Bridge Edit opens the sheet; Edit Citation goes to the composer; Add property and a row edit on a bridge go to the composer |
| Sentence menu | `EvidenceRowMenu.swift` `items(target:run:)` | `.sentence`: Move to Citation… alone |
| Bridge card | `EvidenceBridgeCard.swift` `editActionID`, `editCitationActionID`, `actionTargets`; `EvidenceBridgeCardLayout.swift` `editCitationIcon`, `editCitationHit`, `rows`, `add`, body width `- 20` | No open row slot; pencil and Edit hits |
| Header | `EvidenceCardPartLayouts.swift` `EvidenceCardHeaderLayout` `editIcon`, `editHit`; `EvidenceCardView.swift` `paintHeader` | Every header has and paints the Edit icon |
| Card view | `EvidenceCardView.swift` `paintBridge`, `adoptLive` (`!next.isBridge`) | Paints the pencil; a bridge never goes live |
| Shape | `EvidenceCardLayout.swift` `EvidenceCardShape.init`, `.openRow` | A bridge gets no open row |
| VoiceOver | `EvidenceCanvasCard.swift` `namedActions` (`.bridge`) | Edit, Edit Citation, Add property, Delete |
| Open row | `EvidenceCardEntryController.swift` `init` (`saved:`), `savedObservation`, `propertyOptions`, `subjectKind`, `subjectLabel`, `start(of:)`, `submit` fresh-row branch | Every check is `snapshot()?.primary(id:)` |
| Live row | `EvidenceCardLiveRowView.swift` `init` | Style from `controller.subjectKind` |
| Reveal | `EvidenceGraphDocument.swift` `revealOpenRow` | Primary cards only |
| Sentence words | `macos/App/Features/Catalog/Connect/EvidenceBridgeEdgeSummary.swift` `sentence(for:in:orders:…)`, `termObservation` (private) | Only a placed bridge can be worded |
| Combo box | `macos/App/DesignSystem/Components/ComboBox/PVComboBox.swift` | No pinned row; `GraphCanvasPickerView.pinnedOption` has one |
| Strings | `macos/App/Platform/L10n.swift` `BridgeKindCopy.editTitle`, `EvidenceGraph.editRelationshipTitle` … `editOrganizationParticipationTitle`, `editCitationAccessibility` | Bridge sheet and pencil only |
| Tests | `macos/ProvenenciaTests/EvidenceGraphModelTests.swift` `connectExcludesPlacingAndPickCreatesBridge`, `eventPlaceConnectSkipsSheetAndHandsOffComposer`, `bridgeEditSendsStoredLabelUnchanged`, `bridgeCitationEditOpensExistingCitation`, `aBridgeExtraRowEditGoesToTheComposer`, `editCitationStaysOnTheConnection`, `sentenceMenuOpensOnACitedBridge`; `EvidenceBridgeCardLayoutTests.swift` `citedBridgeRowsAndCitationIcon`, `uncitedBridgeHasQuietAdd`; `GraphCanvasEdgeGeometryTests.swift` `citedBridgeCitationEditSitsBelowSubjectEdit`, `bridgeOmitsCitationEditWhenCannotCite`, `headerActionHitsCenterOnTrailingIcons`; `EvidenceCardPartLayoutTests.swift` `headerHoldsTheTitleItPaints` | Pin today's handoff, sheet and pencil |

**Precedent.** S19-14 ([#1275](https://github.com/Jake-Robins-Studios/provenencia/pull/1275)): a sheet case holding its draft (`.moveRow(EvidenceMoveDraft)`), its form (`EvidenceGraphMoveForm`), the model's `beginMove…` / `chooseMove…` / `cancelMove` / `confirmMove` written back around the save, and the sentence menu. Copy that shape for `.connect`. S19-10 ([#1246](https://github.com/Jake-Robins-Studios/provenencia/pull/1246)): the open row in a saved row's slot (`EvidenceCardRowSlot.open`). S19-08: the canvas picker's `pinnedOption` New term… row.

## 5. Decisions

| ID | Decision | Why | Rejected |
| --- | --- | --- | --- |
| D-1 | One PR, over the size budget (user, 2026-12-12) | The user's call | Splitting the extra rows off |
| D-2 | The pair is resolved by `ObservationBridgePair.resolve` on `entry.entry.vocabulary`; `.refused` words through `ConnectRefusalCopy` with `connectRefusedPairBody` as today; `.incomplete` does nothing and keeps the pick | Working rule "One Observation entry model"; S19-05 left this to S19-15 | The model's own `connectRules` read |
| D-3 | The sheet asks for the rule's term alone (`termProperty`); no rule asks for anything else | `CatalogConnectRule` carries one `disambiguation`; feature §5's "required property" has no case in the rules | A generic "required properties" form |
| D-4 | After a save Connect disarms and the new bridge is selected (user, 2026-12-12); Cancel or Escape on the sheet keeps Connect armed with its first pick | The user's call; Cancel mirrors a refused pair | Staying armed after save |
| D-5 | New term… is the term `PVComboBox`'s pinned last row; choosing it shows a New term field in the same sheet (user, 2026-12-12). Connect adds the term (`addTerm`), then writes the connection with it | No nested sheet; the card's list ends the same way | A second sheet; a separate button |
| D-6 | `PVComboBox` gains `pinnedOption: PVComboBoxOption?`: listed last after any filter, never filtered, highlightable, committed like a row, as `GraphCanvasPickerView.matches` builds it | The pinned row belongs to the kit, which the canvas picker already has; a sentinel option would be filtered away | A sentinel in `options` |
| D-7 | No selected Citation (`citations.selectedCitationID` nil) at the second pick: nothing written, danger toast, the first pick kept | A connection always cites; Add property's `.needsCitation` navigation would lose the pick | Navigating to New Citation |
| D-8 | The sheet's draft is `EvidenceConnectDraft` in `EvidenceGraphSheet.connect`, written back around the save as `.moveRow` is | Precedent S19-14 | Model properties beside the sheet |
| D-9 | Edit on the sentence is in the sentence menu only when the bridge's rule has a term (user, 2026-12-12); it edits the first term row, as the sentence reads it (`EvidenceBridgeEdgeSummary.termObservation`), else adds one on the Citation of the sentence's first row | The card's Edit button goes; nothing else to edit | Edit always shown, off for no term |
| D-10 | A connection write keeps `addBridge`'s effects reload; no `CatalogEvidenceGraphWrite` Subject case | One reload per deliberate click, as placing a card (`confirmCreate`) does; the working rule binds Observation writes, and the term edit and extra rows do patch | A Subject patch (Go, proto, Swift) |
| D-11 | The term-row write moves to `ObservationEntryModel.writeBridgeTerm` *(new)*; `CitationConnections.performCommitRole` calls it | One home, not a copy, for the graph and the composer | A third copy in the graph model |
| D-12 | `listedProperties` excludes the bridge rule's `sentencePropertyKeys` (edges and term) | A second term row would sit outside the sentence; Edit changes the term | Edges only |
| D-13 | The open row on a bridge reuses the Subject card's open row whole; the bridge's colors come from one `EvidenceCardView.bridgeColors` *(new)* both the painter and `EvidenceCardLiveRowView` read | CD-24 "the same open row"; one source for the look | Neutral `PVKindColors` |
| D-14 | `EvidenceGraphSheet.CardKind` goes; `.edit` carries `EvidencePrimaryKind`; `fields` is always `primaryFields` | One case left | Keeping a one-case enum |
| D-15 | The sheet's subtitle is the sentence the card would read, recomputed from the chosen term through `EvidenceBridgeEdgeSummary.sentence(kind:endpointAID:endpointBID:term:termKey:in:orders:)` *(new)*, which `sentence(for:…)` calls | One wording home; the composer's `BridgeComposerWording` leaves in S19-16 | Composer wording |
| D-16 | The sheet is dirty only while the New term field holds text | A list pick is one click to redo (CN-6) | Dirty on any term |

**Rules this plan bends.** Working rule "A row's context menu holds Edit, Delete and Move to Citation…" says the sentence's menu has Move to Citation… alone and no Edit → the card's Edit button goes, so Edit (the term) joins the sentence's menu → user, 2026-12-12 → the rule is updated in the map with this plan (planning commit). Working rule "Connect stays arm-and-click…" gains the term-only sheet, New term in the sheet, disarm-and-select after save and the sentence's Edit (user, 2026-12-12), same commit.

## 6. Design

### Codebase fit

| New *(this PR adds)* | Kind | Closest existing | Why not reuse or extend it |
| --- | --- | --- | --- |
| `EvidenceConnectDraft` *(new)*, `EvidenceConnectDraft.swift` | type | `EvidenceMoveDraft` | Different fields: ends, rule, term, new term text, mode |
| `EvidenceGraphConnectForm` *(new)*, `EvidenceGraphConnectForm.swift` | view | `EvidenceGraphMoveForm` | Different fields; same shape |
| `EvidenceGraphSheet.connect(EvidenceConnectDraft)`, `connectDraft` | case, accessor | `.moveRow`, `moveDraft` | Extends the enum |
| `EvidenceGraphModel+Connect.swift` *(new)*: `completeConnectPair` (moved), `beginEditConnection(subjectID:)`, `chooseConnectTerm(_:)`, `beginConnectNewTerm(label:)`, `cancelConnect()`, `confirmConnect()` | extension | `+Sheets` Move section | `+Tools` keeps arming; `+Sheets` is already long |
| `ObservationEntryModel.writeBridgeTerm(bridgeID:termProperty:termID:saved:citationID:)` *(new)* | func | `CitationConnections.performCommitRole` | Moves its body; returns `Result<CatalogObservation, ObservationEntryRefusal>` |
| `PVComboBox.pinnedOption` *(new)* | parameter | `GraphCanvasPickerView.pinnedOption` | Same concept, kit layer |
| `EvidenceBridgeEdgeSummary.sentence(kind:endpointAID:endpointBID:term:termKey:in:orders:)` *(new)* | func | `sentence(for:in:…)` | Split out of it; `termObservation` made internal |
| `EvidenceGraphSnapshot.cardObservations(id:)` *(new)* | func | `primary(id:)`, `bridge(id:)`, `savedRow` | The open row's one scope: a primary's `observations`, a bridge's `extraObservations` |
| `EvidenceCardRowSlot.placing(rows:open:addRow:)` *(new)* | static func | the slot block in `EvidenceSubjectCardLayout.init` | Moved so both layouts call it |
| `EvidenceCardView.bridgeColors` *(new)* | static | the literals in `paintBridge` | One source for painter and live row |
| `EvidenceCardEntryController.cardColors` *(new)* | property | `subjectKind` | Replaces it: a bridge has no `EvidencePrimaryKind` |
| `EvidenceRowMenu.Target.sentence(editsTerm: Bool)` | case change | `.sentence` | Carries what the menu lists |
| `EvidenceBridgeCard.editTermActionID = "editTerm"` *(new)* | id | `moveSentenceActionID` | No hit target carries it: the menu runs it |
| L10n keys (Strings) | keys | `EvidenceGraph.move*` | New copy |

**Builds on.** S19-05's `ObservationBridgePair` / `ObservationBridgeValues` / `addBridge` / `addTerm`; S19-14's sheet and menu shape; S19-10's open-row slot; the graph's one `pvFormDialog`; `session.toasts`.

**Deletes.** `pendingComposerHandoff`, `consumeComposerHandoff` and both readers; `EvidenceGraphModel.connectRules`; `EvidenceGraphLocations.connectComposerLocation`, `composerLocationForBridgeCitation`, `composerLocation(for:)`; `EvidenceGraphSheet.CardKind`, `isBridge`, the bridge arms of `copy`, `badgeKind`, `fields`, `beginEdit`, `confirmEdit`; `EvidenceBridgeCard.editActionID`, `editCitationActionID` and their hits, paint and VoiceOver actions; `EvidenceBridgeCardLayout.editCitationIcon`, `editCitationHit`; `BridgeKindCopy.editTitle`; L10n `EvidenceGraph.editRelationshipTitle`, `editParticipationTitle`, `editLocationTitle`, `editPlaceRelationshipTitle`, `editOrganizationMembershipTitle`, `editOrganizationParticipationTitle`, `editCitationAccessibility` and their catalog entries; `EvidenceCardEntryController.subjectKind`; the tests that pin these (§8). The composer's `.connect` entry and the location's connect fields lose their producer; S19-16 deletes them (working rule).

**Next adds.** S19-16 deletes `CitationConnections` with no role write left in it. S19-21's keyboard picker calls `completeConnectPair`. A new bridge kind with a term gets the sheet and Edit with no code.

### Reach

| New path or state | Destination | Checked |
| --- | --- | --- |
| A bridge as the open row's card | `EvidenceCardEntryController`, `EvidenceCardLiveRowView`, `EvidenceCardView.adoptLive`, `revealOpenRow` | Every `primary(id:)` read becomes `cardObservations(id:)` or a bridge-aware read (STEP-8); a bridge deleted while its row is open closes it, as a Subject's does (`saved:` returns nil) |
| A bridge whose rule has not loaded | open row, sentence menu | `extraObservations` and `sentenceObservations` are empty: Add property still opens (no sentence Property offered: `listedProperties` reads the rules); no sentence menu (`hasSentence`) |
| An uncited bridge (no Observations) | Add property | Opens the row as an uncited Subject card does; after a save the card is cited with no sentence rows and reads the kind's fallback sentence |
| The sheet open when the graph's data reloads | `EvidenceConnectDraft` | Holds ids; `confirmConnect` re-resolves the pair; an end gone (`.incomplete`) keeps the sheet open with `connectEndGone` |

### Scale

At the map's Scale (110 Subjects on one graph): a connection write reloads the graph's lists once, as placing a card does today (D-10); the term edit and extra rows patch. The term list is one Property's terms (tens). `propertyOptions` on a bridge filters one type's Properties.

### Edges

- **Assumptions.** The open row assumed a primary card: its kind (drawer color), label (spoken name), saved rows (`observations`). A bridge supplies colors (D-13), its sentence as label, and `extraObservations` as rows; T-12 holds the open row on a bridge end to end.
- **Neighbors.** Event–Place saves at once; Person–Event asks (T-1, T-2). Person–Place refuses as today (T-6). A bridge's Date row is offered, its Role is not, on the card and in the composer's property mode (T-11). A location's sentence menu has no Edit (T-9).
- **Removed inputs.** An end deleted while the sheet shows: `confirmConnect` gets `.incomplete` and shows the refusal message, sheet open (T-5). A term deleted meanwhile: the write's engine error shows.
- **Real data.** Over `CatalogConnectRule.productMatrix`: 10 connecting rules; term on participation, relationship, place relationship, organization membership (both directions) = sheet; location and organization participation = no sheet. Place relationship type is product-locked: New term… is offered and the engine refuses with its message (`propertyterms.ErrLocked`), as the card's term row does.
- **Untrusted size.** None — no list read from outside data.

### Schema

None — no catalog change.

### Go core

None — `createCitedBridge`, `addObservationsToCitation`, `updateObservation` and `createPropertyTerm` serve as they are.

### FFI

None —.

### macOS

| Building block | Component | Home | Notes |
| --- | --- | --- | --- |
| The Connect sheet | `PVFormDialog` via the graph's `.pvFormDialog` | `EvidenceGraphConnectForm` *(new)* | Width 480 at both widths unless the board says otherwise (CN-W1); title, subtitle and buttons from `EvidenceGraphSheet.copy` |
| Term field | `PVField` + `PVComboBox` with `pinnedOption` New term… | the form | Label = the term Property's label; focused on open; options from `vocabulary.termComboOptionsByPropertyID` |
| New term field | `PVField` + `PVInput` | the form | Under the term field while `draft.newTermLabel != nil`; focused when it appears; seeded with the typed text |
| Citation line | `PVField`'s help text under the term field | the form | `CitationLineDisplay.closedLabel` of the draft's Citation, after "Cites" |
| Failed save | `PVCallout` danger | the form | `draft.error` |
| Toasts | `session.toasts` | `confirmConnect`, `completeConnectPair` | success / danger |
| Sentence menu | `.pvActionMenu` | `EvidenceRowMenu.items` | Edit first when `editsTerm` |
| Connection card | `EvidenceCardView.paintBridge`, `EvidenceBridgeCardLayout` | — | `cd-12`: no Edit, no pencil, sentence full width (`width - 2 * paddingX`), open row in the add slot or a row's slot |

**The sheet in words** (until `cn-*` is drawn): a form sheet, title then subtitle (the sentence) at the top; one labeled combo box; under it, when New term… is chosen, a labeled text field; a muted line "Cites CIT-… · label"; a danger callout above the buttons on failure; Cancel and Connect (Save when editing) at the bottom right. Connect is off until a term is chosen or the New term field holds a word.

**`EvidenceConnectDraft`** (sketch):

```swift
struct EvidenceConnectDraft: Equatable {
    enum Mode: Equatable { case new; case edit(bridgeID: String, termRow: CatalogObservation?) }
    let mode: Mode
    let endA: String, endB: String          // pick order (new) or the bridge's endpoints (edit)
    let bridgeKind: EvidenceBridgeKind?
    let termProperty: CatalogProperty
    let citationID: String
    let baselineTermID: String              // "" for new
    var termID: String
    var newTermLabel: String?               // nil: the field is hidden
    var error: String?
    var isSaving = false
    var canConfirm: Bool                    // !isSaving && (newTermLabel non-blank || (!termID.isEmpty && termID != baselineTermID))
    var isDirty: Bool                       // newTermLabel non-blank
}
```

States: no term list loaded yet → the combo box lists only New term… until `warmTerms(for:)` returns. Accessibility: the subtitle is the sheet's spoken subtitle; the toasts are announced by the toast host.

### Strings

L10n keys *(new)*, `L10n.EvidenceGraph`: `connectNewTitle` = "New connection"; `connectEditTitle` = "Edit connection"; `connectConfirm` = "Connect"; `connectTermPlaceholder` = "Choose a term"; `connectNewTerm` = "New term…"; `connectNewTermField` = "New term"; `connectNewTermPlaceholder` = "Type the new term"; `connectCites(citation:)` = "Cites %@"; `toastConnectionSavedTitle` = "Connection saved"; `toastConnectionSavedBody(sentence:ref:)` = "%1$@ · %2$@"; `connectNeedsCitationTitle` = "No Citation to cite"; `connectNeedsCitationBody` = "Add a Citation in the Citations control, then connect."; `connectEndGone` = "One of these cards is no longer on the graph."; `rowMenuEditConnection` = "Edit". Save uses `editConfirm`, Cancel `createCancel`. Removed: listed under Deletes. Old scope copy: none — Connect's armed hints already speak of picking two cards.

## 7. Steps

**STEP-1 — Shared rules: term write, offered Properties, sentence words**
Files: `ObservationEntryModel.swift`, `CitationConnections.swift`, `ObservationVocabulary.swift`, `EvidenceBridgeEdgeSummary.swift`. Skill: `add-swift-test`.
Do: D-11 (`writeBridgeTerm`, `performCommitRole` calls it); D-12; D-15 (split `sentence`, `termObservation` internal).
Check: `scripts/test.sh swift -only-testing:ProvenenciaTests/ObservationEntryModelTests -only-testing:ProvenenciaTests/CitationComposerModelTests` passes with T-10, T-11.

**STEP-2 — The combo box's pinned row**
Files: `PVComboBox.swift`, its tests. Skill: `add-ui-component`.
Do: D-6.
Check: T-13 passes; every other `PVComboBox` caller unchanged (nil default).

**STEP-3 — Connect writes on the graph**
Files: `EvidenceGraphModel+Connect.swift` *(new)*, `EvidenceGraphModel+Tools.swift`, `EvidenceGraphModel.swift`, `EvidenceGraphDocument.swift`, `EvidenceGraphView.swift`, `EvidenceGraphLocations.swift`. Skill: `add-localized-string`.
Do: move `completeConnectPair` and rewrite per D-2, D-3, D-7; no term → write and save (D-4); delete the handoff (Deletes).
Check: T-1, T-6, T-7 pass.

**STEP-4 — The Connect sheet**
Files: `EvidenceConnectDraft.swift` *(new)*, `EvidenceGraphConnectForm.swift` *(new)*, `EvidenceGraphSheet.swift`, `EvidenceGraphView.swift`, `EvidenceGraphModel+Connect.swift`, `EvidenceGraphModel+Sheets.swift` (`cancelSheet`). Skills: `add-ui-component`, `add-localized-string`.
Do: D-5, D-8, D-15, D-16; `warmTerms(for:)` on open; `confirmConnect` adds the term first when `newTermLabel` is set, then writes; on failure after the term saved, `termID` is the new term and `newTermLabel` nil.
Check: T-2 – T-5 pass.

**STEP-5 — Edit on the sentence**
Files: `EvidenceRowMenu.swift`, `EvidenceGraphModel+CardActions.swift`, `EvidenceGraphModel+Connect.swift`, `EvidenceBridgeCard.swift`.
Do: D-9; `openRowMenu` builds `.sentence(editsTerm:)`; `performCardAction` runs `editTermActionID` to `beginEditConnection`; `confirmConnect` in `.edit` calls `writeBridgeTerm`.
Check: T-8, T-9 pass.

**STEP-6 — The card without Edit and the pencil; the bridge sheet goes**
Files: `EvidenceBridgeCard.swift`, `EvidenceBridgeCardLayout.swift`, `EvidenceCardPartLayouts.swift` (`editIcon`/`editHit` optional, nil for a bridge header), `EvidenceCardView.swift`, `EvidenceCanvasCard.swift`, `EvidenceGraphSheet.swift`, `EvidenceGraphModel+Sheets.swift`, `EvidenceGraphModel+CardActions.swift`, `L10n.swift`, `Localizable.xcstrings`. Skill: `add-localized-string`.
Do: CD-23; D-14; Deletes for these files.
Check: T-14, T-15 pass; `rg "editCitationActionID|CardKind|editRelationshipTitle" macos` finds nothing.

**STEP-7 — The bridge layout takes the open row**
Files: `EvidenceBridgeCardLayout.swift`, `EvidenceSubjectCardLayout.swift`, `EvidenceCardPartLayouts.swift` (`EvidenceCardRowSlot.placing`), `EvidenceCardLayout.swift` (`EvidenceCardShape`).
Do: the bridge layout takes `openRow:` and holds `slots` and an optional `add` as the Subject layout does, both through `placing`; `rows` stays a computed read; `EvidenceCardShape.openRow` reads it.
Check: T-16 passes; `EvidenceSubjectCardLayoutTests` unchanged and green.

**STEP-8 — The open row on a bridge**
Files: `EvidenceGraphSnapshot.swift` (`cardObservations`), `EvidenceCardEntryController.swift`, `EvidenceCardLiveRowView.swift`, `EvidenceCardView.swift` (`adoptLive`, `bridgeColors`), `EvidenceGraphDocument.swift` (`revealOpenRow`), `EvidenceGraphModel+CardActions.swift` (`addProperty`, row edit), `EvidenceBridgeCard.swift` (targets).
Do: D-13; every primary-only check reads `cardObservations(id:)`; `subjectLabel` is the bridge's sentence; Add property and a row edit on a bridge open the row.
Check: T-12 passes; manual check 5.

**STEP-9 — Tests that pinned the old paths**
Files: the tests in §4. Do: rewrite or delete per §8. Check: `scripts/lint.sh` prints `lint: PASS`.

**STEP-10 — Docs**
Files: `completed.md`, `deployment-plan.md` (map row), this plan (status), `design/S19-D7-connect-sheet.md` → `design/archive/`, `design/README.md`, `S19-D3-card.md` Board line (CD-23, CD-24 shipped), `macos/App/Features/GraphCanvas/Kit/README.md` if it lists `PVComboBox`'s rows.
Do: per the Definition of done.
Check: `python3 scripts/check-plan-docs.py` on the changed docs passes.

Commits: one per behavior. The subject is one full imperative sentence that says what changed for the researcher, ending in a period ("Write a connection onto the selected Citation from the graph."). No WIP commits.

## 8. Tests

| ID | Layer | File · test | Case: input → expected | Covers |
| --- | --- | --- | --- | --- |
| T-1 | Swift | `EvidenceGraphModelTests` `aConnectionWithNoTermSavesAtOnce` *(new, replaces `eventPlaceConnectSkipsSheetAndHandsOffComposer`)* | Event, Place, CIT selected → one `createCitedBridge` on it; `sheet == nil`; `tool == nil`; selection = new id; success toast | AC-1.1, D-4 |
| T-2 | Swift | `aConnectionWithATermOpensTheSheet` *(new, replaces `connectExcludesPlacingAndPickCreatesBridge`'s handoff half)* | Person, Event → `.connect` draft, `termProperty.key == "role"`, nothing written | AC-1.2, D-3 |
| T-3 | Swift | `theSheetSavesTheChosenTerm` *(new)* | choose Father, `confirmConnect` → bridge with role row Father on the Citation; sheet closed; disarmed | AC-1.3 |
| T-4 | Swift | `aNewTermIsAddedThenConnected` *(new)* | `beginConnectNewTerm("Godparent")`, confirm → `createPropertyTerm` then `createCitedBridge` with its id; FakeStore fails the bridge → sheet open, `termID` = new term, `newTermLabel == nil`, error set | AC-1.4, AC-1.5 |
| T-5 | Swift | `cancelKeepsTheFirstPick` *(new)* | cancel → `tool == .connect(origin: first)`; draft with New term text → `isDirty`; an end removed then confirm → `connectEndGone` error | AC-1.6, D-16 |
| T-6 | Swift | `personPlaceConnectToastsAndKeepsOrigin`, `refusedConnectReadsThePairsCopy` (kept) | unchanged | AC-1.8 |
| T-7 | Swift | `noCitationRefusesTheConnection` *(new)* | empty Citation list → danger toast, nothing written, origin kept | AC-1.7, D-7 |
| T-8 | Swift | `editConnectionUpdatesTheTermRow` *(new)* | `beginEditConnection`, `canConfirm` false until changed; Father → `updateObservation` with the row's id and ref; no term row → one added on the sentence's Citation | AC-2.3, AC-2.4 |
| T-9 | Swift | `sentenceMenuListsEditOnlyWithATerm` *(new, extends `sentenceMenuOpensOnACitedBridge`)* | participation → `.sentence(editsTerm: true)`, items Edit, Move; location → Move alone | AC-2.1, AC-2.2 |
| T-10 | Swift | `ObservationEntryModelTests` `writeBridgeTermUpdatesOrAdds` *(new)* | saved row → update keeps id; none → add on the Citation | D-11 |
| T-11 | Swift | `ObservationEntryModelTests` `aBridgeOffersNoSentenceProperty` *(new)* | relationship bridge → no `relationship_type`, `person`, `related_to`; Date offered | AC-3.1, D-12 |
| T-12 | Swift | `EvidenceGraphModelTests` `aBridgeRowOpensInPlace` *(new, replaces `aBridgeExtraRowEditGoesToTheComposer`)* | Add property on a bridge → `liveSubjectID` = bridge, nil location; save writes on the selected Citation; a row's edit opens `.edit` | AC-3.1, AC-3.2 |
| T-13 | Swift | `PVComboBoxTests` `aPinnedRowIsLastAndNeverFiltered` *(new)* | options [Father, Mother], pinned New term…, query "zz" → [New term…]; query "fa" → [Father, New term…] | D-6 |
| T-14 | Swift | `EvidenceBridgeCardLayoutTests` `aConnectionCardHasNoEditOrPencil` *(new, replaces `citedBridgeRowsAndCitationIcon`)* | hit map lacks `edit`, `editCitation`; header `editHit == nil`; body width `width - 2 * paddingX` | AC-3.3 |
| T-15 | Swift | `EvidenceGraphModelTests` `aBridgesVoiceOverActions` *(new)* | `namedActions` for a bridge → Add property, Delete | AC-3.4 |
| T-16 | Swift | `EvidenceBridgeCardLayoutTests` `openRowTakesTheAddOrTheRowsSlot` *(new)* | open add → `openRow` at the add's origin; open edit of a row → in that row's slot, `add == nil` | AC-3.1, AC-3.2, D-13 |

Deleted with their code: `bridgeEditSendsStoredLabelUnchanged`, `bridgeCitationEditOpensExistingCitation`, `editCitationStaysOnTheConnection` (its sentence and extra rows assertions move into T-12), `citedBridgeCitationEditSitsBelowSubjectEdit`, `bridgeOmitsCitationEditWhenCannotCite`. `uncitedBridgeHasQuietAdd`, `headerActionHitsCenterOnTrailingIcons` and `headerHoldsTheTitleItPaints` follow the optional `editHit`. Tests of `composerLocation(for:)` in `EvidenceGraphCitationsTests` and `EvidenceGraphModelTests` (lines 399–411, 660, 1104, 1810, 1878) go with it.

Must stay green: everything `scripts/gate.sh` runs. Most likely to break: `EvidenceGraphModelTests`, `CitationComposerModelTests` (D-11, D-12), `EvidenceSubjectCardLayoutTests` (STEP-7).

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

1. Arm Connect; click an Event, then a Place. The card appears halfway, selected, Connect off, toast "Connection saved". The time to the card is like placing a card.
2. Arm Connect; click a Person, then an Event. The sheet looks as `cn-1a` (Wide `cn-1b`: same width, centred). Type "fa": Father highlighted, New term… last. Return. The card reads "… participated as father at …".
3. Again with New term…, "Godparent". Then on the Properties page, Role lists Godparent.
4. Escape the sheet: Connect still armed, first card still marked; click another Event: the sheet opens for that pair.
5. On a marriage card: Add property → Date → its sheet → Save; a fresh row opens on the card; the card grows and its edges follow. Double-click the Date row: it opens in place.
6. Right-click the participation sentence: Edit, Move to Citation…; Edit → Witness to Father → Save: the sentence changes. Right-click a location sentence: Move to Citation… alone.
7. Switch to "Family Bible, flyleaf" (no Citations); connect two cards: "No Citation to cite".
8. The connection card has no pencil and no Edit icon, as `cd-12`; VoiceOver lists Add property and Delete. Light and dark.

## 11. Risks and stop conditions

| Risk | Mitigation |
| --- | --- |
| The live row host assumes a Subject card's geometry (`GraphCanvasLive` sizes from the card) | STEP-8 reads only `shape.openRow`; T-12 and manual check 5 |
| A pinned row breaks Return-passes-on in other `PVComboBox` callers | nil default; T-13; the combo box tests stay green |
| The reload after a connection is slow at 110 Subjects | Manual check 1 against placing a card |

**Stop and report if:**

- `EvidenceCardEntryController` needs a bridge's `EvidencePrimaryKind` anywhere `cardColors` and the sentence label cannot replace.
- `createCitedBridge` with an empty locator and a Citation id refuses on the graph (it is the composer's path today).
- The S19-D7 board draws a second sheet for New term, a Citation selector, or a field besides the term: that contradicts D-3, D-5.
- Connecting at 110 Subjects takes visibly longer than placing a card (D-10's premise).
- `PVComboBox`'s Return or highlight rules cannot take a pinned row without changing an existing caller's behavior.

## 12. Open questions

None.

## 13. PR

**Title:** S19-15 — Connect onto the selected Citation
**Body:** objective in one sentence; what shipped against US-1 – US-3; AC evidence; deviations from the plan; manual check; `Plan: docs/deployment-plan/spike-19/prs/S19-15-connect-onto-citation.md`.
