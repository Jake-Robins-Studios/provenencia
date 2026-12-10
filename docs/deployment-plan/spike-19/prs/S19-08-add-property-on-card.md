# S19-08 — Add property on the card

**Status:** Blocked — on board S19-D3
**Spike / slice:** Spike 19 · Slice 3 — Entry on the cards
**Map row:** [`../deployment-plan.md`](../deployment-plan.md#pr-map)
**Brief:** [S19-D3](../design/S19-D3-card.md), board not drawn yet. This PR ships CD-1 – CD-17, CD-W1 and CD-A1
**Board:** — (recorded on the brief's **Board** line when agreed: the Evidence graph board, canvas "Evidence graph canvas", section "Spike 19 · S19-D3")
**Depends on:** S19-02 ([#1196](https://github.com/Jake-Robins-Studios/provenencia/pull/1196)), S19-04 ([#1205](https://github.com/Jake-Robins-Studios/provenencia/pull/1205)), S19-05 ([#1210](https://github.com/Jake-Robins-Studios/provenencia/pull/1210)), S19-06 ([#1223](https://github.com/Jake-Robins-Studios/provenencia/pull/1223)), S19-23 ([#1215](https://github.com/Jake-Robins-Studios/provenencia/pull/1215)), all landed; S19-D3 (board)
**Blocks:** S19-09, S19-10, S19-11, S19-12, S19-13, S19-15, S19-18
**Branch:** `s19-08-add-property-on-card`
**Version bump:** minor — a researcher types Observations on the cards, a new workflow ([`docs/versioning.md`](../../../versioning.md))
**Skills to load:** [`add-ui-component`](../../../../.agents/skills/add-ui-component/SKILL.md), [`add-swift-test`](../../../../.agents/skills/add-swift-test/SKILL.md), [`add-localized-string`](../../../../.agents/skills/add-localized-string/SKILL.md)
**Rules that bind:** `.cursor/rules/macos-client.mdc`, `.cursor/rules/swift-tests.mdc`, `.cursor/rules/design-system-layers.mdc`, `.cursor/rules/macos-l10n.mdc`
**Context:** [feature §3, §3a, §8](../evidence-entry-on-cards.md#3-entry-on-the-subject-card); [canvas kit README](../../../../macos/App/Features/GraphCanvas/Kit/README.md); [GraphCanvas README](../../../../macos/App/Features/GraphCanvas/README.md#a-live-item); [unsaved-work rules](../../../macos-client-patterns.md#workspace-session--place-registry-spike-4); working rules "The selected Citation is UI state…", "The open row's draft is a `PVInlineDraft`", "The row's key flow…", "The canvas form is hand-built AppKit…", "Refactor before building", "An Observation write patches its graph…", "The canvas controls are bespoke…", "No Property is made from the card; a term is", "The canvas picker's list floats…"
**Planned:** 2026-12-10 against `main` @ `1af1acf`
**Review:** [`S19-08-add-property-on-card.review.md`](S19-08-add-property-on-card.review.md) — Fits with changes, Ready with changes. Over the size limit (13 steps, about 6,550 words) with the user's agreement to keep one PR (2026-12-10)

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

A researcher types Observations straight into a Subject card: Add property, type "occ", Enter on Occupation, type "Farmer", Enter. The row saves onto the Citation selected in the Citations control and a fresh Add property row opens on the same card. The card is redrawn from S19-D3, with shadows that fall downward and the same colours at rest and live. Text and whole number values are typed in the row, terms and yes-or-no picked from its list (user, 2026-12-10); a term's list ends with New term…, which adds a term from a small sheet.

**Why now.** Dogfood bar 3. Every Spike 19 card PR (S19-09 to S19-18) builds on this card and its live row.

**What stays.** Bridge cards keep today's Add property (it opens the composer) until S19-15. A saved row's click still opens the composer's edit until S19-10. Name, date and picture Properties are not offered on the card until S19-11 and S19-12 (user, 2026-12-10); the composer's New observation dialog still adds them.

## 2. User stories

**US-1.** As a researcher, when I add a property on a Subject card, I type it in the card so that I never leave the graph.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-1.1 | John Hale (Person), `CIT-7K2QM` selected; click Add property | The row becomes the property picker with the cursor in it; no list shows until something is typed |
| AC-1.2 | Type "occ" | The floating list shows Occupation highlighted, unused Properties before used ones; Name, Birth date and Likeness are never listed |
| AC-1.3 | Return | The row's title reads "Occupation"; the value field (a term picker) has the cursor |
| AC-1.4 | Type "Farm", Return on Farmer | One Observation (Occupation = Farmer) is written on `CIT-7K2QM`; the card shows the saved row; a fresh open row in its property step has the cursor; the graph is patched, not reloaded |
| AC-1.5 | Age, type "42", Return | Saved as the whole number 42 |
| AC-1.6 | Residence, type "  Hale farm ", Return | Saved as "Hale farm" |
| AC-1.7 | Can read (a boolean Property made on the Properties page); type "y", Return | The list shows Yes and No, nothing highlighted until typed; saved as Yes. "n", Return saves No; Return with nothing highlighted writes nothing |
| AC-1.8 | After AC-1.4 | `CIT-7K2QM`'s Observation count in the Citations control reads one more |
| AC-1.9 | Select `CIT-9PW4D` in the control while the row is open, then Return on a value | The Observation is written on `CIT-9PW4D` |

**US-2.** As a researcher, I back out or abandon a row without ceremony.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-2.1 | Residence's value step, "Hale" typed, Escape | Property step, the picker filled with "Residence", the list closed; Return goes back to the value step with an empty value. A term's typed query is cleared by the first Escape, as the kit does |
| AC-2.2 | Property step, nothing typed, Escape | The row closes; the card shows Add property |
| AC-2.3 | Property step, "occ" typed, Escape | The query clears and the list closes; a second Escape closes the row |
| AC-2.4 | Any step, click empty canvas or another card | The row closes; what was typed is gone; no question |
| AC-2.5 | Residence "Hale farm" typed, click Promote all, Back, a sidebar item or the composer's Open | "Discard changes?" names "Residence on John Hale"; Keep editing returns to the row with the cursor in its field; Discard leaves. A term query not picked is not typed work |
| AC-2.6 | Property chosen, value empty, leave the graph | No question |
| AC-2.7 | Tab in either step | The cursor stays in the row's one field |

**US-3.** As a researcher, a row that cannot save tells me why and keeps what I typed.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-3.1 | Age, "forty", Return | No write; the row shows the error mark and "Enter a whole number for the integer value."; VoiceOver speaks it; "forty" stays |
| AC-3.2 | The store refuses the write | The row shows the error's message (`L10n.Errors.message(for:)`) beside the mark, spoken; the value stays; Return retries |
| AC-3.3 | Return on an empty text or number value | Nothing is written; the row stays as it is |
| AC-3.4 | The card is deleted from another window while its row is open | The row closes with the card; no write |

**US-4.** As a researcher, I add a missing term from the row.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-4.1 | Occupation's value step, "Cooper" typed, Return on New term… | The sheet "New term for Occupation" opens, its Term field holding "Cooper" |
| AC-4.2 | Add term | The term is created; the sheet closes; the row's term picker reads "Cooper", chosen, cursor in it; Return saves the row |
| AC-4.3 | Cancel, or Escape | The sheet closes; the row's picker still reads "Cooper", nothing chosen |
| AC-4.4 | Term field blank | Add term is off |

**US-5.** As a researcher, Add property always has a Citation to cite.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-5.1 | Open a graph whose shown Artifact has `CIT-7K2QM` and `CIT-9PW4D`, none remembered | `CIT-7K2QM` (first listed) is selected (user, 2026-12-10) |
| AC-5.2 | The shown Artifact has no Citations | Add property reads "Add a Citation to add properties"; clicking it runs New Citation |
| AC-5.3 | A graph with no Artifact | Add property is unavailable, as today, and the No Artifact notice shows |

## 3. Scope

| In | Covered by |
| --- | --- |
| A Citation is always selected while the shown Artifact lists one (user, 2026-12-10) | STEP-1, AC-5.1 |
| Shadows fall downward; cached images in the live views' colour space (CD-17) | STEP-2 |
| A live item takes a new model and repaints in place | STEP-3 |
| The kit picker's pinned last option | STEP-4 |
| The card from S19-D3 at rest (CD-1 – CD-7, CD-14 – CD-16, CD-W1); Add property's three states | STEP-5 |
| The open row's state, layout and paint (CD-8 – CD-11, CD-13) | STEP-6 |
| The card offers only Properties typed in the row; the term rules shared with the composer | STEP-7 |
| The entry controller: draft, key flow, save, fresh row, errors | STEP-8 |
| The live row on the canvas; Add property opens it | STEP-9 |
| New term… and its sheet (CD-12) | STEP-10 |
| The open row joins the unsaved-work check | STEP-11 |
| VoiceOver for every row state (CD-A1) | STEP-12 |

| Out | Home |
| --- | --- |
| Polarity on the row; how a negative row reads (CD-18, CD-19) | S19-09 |
| Editing a saved row inline; removing the row pencil's composer path (CD-20) | S19-10 |
| Name, date and structured values in a sheet (CD-21) | S19-11 |
| Pictures | S19-12 |
| The row's context menu (CD-22) | S19-13 |
| Bridge cards' new look and inline rows (CD-23, CD-24) | S19-15 |
| Tab between cards, Return into a card (CD-25) | S19-18 |
| Arrows move a card (CD-26) | S19-20 |
| Removing the composer's `addProperty` entry | S19-16 |

## 4. Current state

| Area | Where | Today |
| --- | --- | --- |
| Selection rule | `macos/App/Features/EvidenceGraph/EvidenceGraphCitations.swift` `EvidenceGraphCitations.resolvedID(remembered:listed:)` | Nothing remembered and two or more listed → nil; the user wants the first listed |
| Add property | `EvidenceGraphModel+CardActions.swift` `performCardAction(subjectID:actionID:)`; `EvidenceCanvasCard.swift` `EvidenceCanvasCardContent.namedActions(for:)`; `EvidenceGraphLocations.composerLocation(for:)` | Both map Add property, Edit and edit-property on their own, to the composer's `addProperty` entry for subject and bridge cards alike |
| Availability | `canCite` in `EvidenceCanvasCard.State`, `EvidenceGraphDocument` `hitTargets(…canCite:)`, `EvidenceSubjectCard`/`EvidenceBridgeCard` `actionTargets(for:canCite:layout:)`, `addPropertyActionName(canCite:)`, `EvidenceCardView.paintAdd` | One Bool: "the graph links an Artifact"; nothing knows the shown Artifact has no Citations |
| Card layout | `EvidenceSubjectCardLayout.swift`, `EvidenceBridgeCardLayout.swift`: private `stack(rows:add:)` and `restacked(rows:add:)` (test callers only: `EvidenceSubjectCardLayoutTests`, `EvidenceBridgeCardLayoutTests`); `EvidenceCardPartLayouts.swift` | The Add slot takes only an `EvidenceCardAddRowLayout`; today's look |
| Paint | `EvidenceCardView.swift` `paintSubject`, `paintAdd`, `paintFooter`, `cardShadow` | Today's look; `card`, `shape`, `layout` are `let` |
| Layout record | `EvidenceCanvasCardContent.cardView(for:)` → `EvidenceCardLayoutStore.record(_:for:)` | Recorded when a view is built, only |
| Shadow | `macos/App/DesignSystem/Components/Painter/PVPainter.swift` `fillRound(_:radius:_:shadow:)` | Passes `shadow.y` to `NSShadow.shadowOffset` as is; in the flipped canvas it casts upward |
| Cached image | `macos/App/Features/GraphCanvas/GraphCanvasItemView.swift` `renderImage(scale:)`, `updateLayer()` `PaintKey` | Bitmap is untagged `.deviceRGB`; the key holds size and appearance only |
| Live item | `GraphCanvasItemLayer.swift` `update(_:)`, `leave(_:)`; `GraphCanvasItemView` `builtContentSize` (`let`), `liveContentSize(height:built:)`, `hostLive(_:)` (final) | A live view is never rebuilt; a pushed model is held until live ends; a live item never shrinks below its built size; leaving resizes to `builtContentSize` when the held model equals the built one |
| Picker | `macos/App/Features/GraphCanvas/Kit/GraphCanvasPickerView.swift` `options`, `refilter(for:)`, `onCommand`; `GraphCanvasPicker.swift` `GraphCanvasPickerState.escape()` | Every option is filtered; Escape clears the query first and reports `.cancel` only with nothing left; Return with nothing highlighted picks nothing |
| Entry model | `macos/App/Features/Catalog/ObservationEntry/`: `ObservationEntryModel` (`init(store:session:userID:graphID:)`, `addObservations(_:citationID:)`, `addTerm(propertyID:label:)`, `warmTerms(for:)`); `ObservationVocabulary.propertyOptions(forSubjectID:capabilities:used:)`; `ObservationRowValues`; `ObservationValueInput` (`apply` does not trim) | Hosted by the composer only; `addObservations` already applies `.wroteEvidenceGraph`; nothing says how a row edits each value type |
| Term rules | `CitationComposerModel.swift` `CustomTermDraft`, `customTermDialogIsDirty`, `confirmCustomTerm()`; `CitationComposerView.swift` `.pvFormDialog` (lines 100–118) | The trim, empty refusal and save live in the composer |
| Sheet | `EvidenceGraphSheet.swift` (`.create`, `.edit`, `form`); `EvidenceGraphModel+Sheets.swift` | The graph's one presented sheet |
| Draft | `macos/App/DesignSystem/Components/InlineEdit/PVInlineDraft.swift` | `saved` nil reads as closed; `cancel` is a no-op while saving; `unsavedEntry(label:)` |
| Count | `CatalogQueryRegistry.swift` `.citationsByArtifact`; `core/database/effects/registry.go` `"observations"` reads `ReadCitations` | An Observation write reloads the shown Artifact's Citation list, so the count follows with no change |
| Tests | `EvidenceGraphCitationsTests` (`resolvedIDFollowsTheRule`, `aSessionWriteReachesAMountedControl`, `selectionIsKeptPerArtifactAcrossModels`), `EvidenceCardPartLayoutTests`, `EvidenceCardLayoutTests`, `EvidenceSubjectCardLayoutTests`, `EvidenceBridgeCardLayoutTests`, `EvidenceSubjectCardFooterTests`, `EvidenceGraphModelTests`, `GraphCanvasEdgeGeometryTests`, `GraphCanvasLiveItemHostedTests`, `GraphCanvasPickerHostedTests`, `ObservationEntryModelTests`, `CitationComposerModelTests` | Pin today's rule, layouts, `canCite` and the custom-term draft |

**Precedent.** The live item: `GraphCanvasKitGalleryModel` in `macos/App/Features/GraphCanvas/Kit/Gallery/GraphCanvasKitGalleryCanvas.swift` (S19-03, #1200): `refresh()` pushes items, then sets `items.live`, then publishes hit targets; copy that order. The save: `CitationComposerModel+Authoring.swift` `addObservation(_:)` through `observationEntry.addObservations`. The draft: `SourceIdentitySection.swift` (a `PVInlineDraft` in a section model, `.kept(error:)` with the error's message). A sheet case with its draft: `EvidenceGraphSheet.edit`.

## 5. Decisions

| ID | Decision | Why | Rejected |
| --- | --- | --- | --- |
| D-1 | `resolvedID` returns the remembered Citation when listed, else the first listed, else nil (user, 2026-12-10). | No unselected state while Citations exist | — |
| D-2 | `GraphCanvasItemView.adoptLive(model: any Equatable) -> Bool` (default `false`). On `true` the view has repainted from the model and called `adopt(contentSize:)`, which sets `builtContentSize` (now `private(set) var`); the layer records the model in `models[id]` and sizes it, so a live card grows and shrinks and live exit finds the model current. An adopting host sets `GraphCanvasLive.height` nil. | One source of an item's size; the layer owns item views | Leave and re-enter live per change: loses focus |
| D-3 | The open row is card content: `EvidenceCanvasCard.State.openRow: EvidenceCardOpenRow?` is what the painter draws; the live view holds only the kit control. `GraphCanvasItemView.didHostLive()` *(new, default empty)* runs at the end of `hostLive`; `EvidenceCardView` overrides it, and in `adoptLive` too, frames the control at its layout's open-row field and calls `focus(stopAt: 0)` after each step change, save and closed sheet. The field rect's size is the kit control's own (`GraphCanvasInputLayout(width:font:).size`). | Painted and live read one layout (feature §8) | The live view painting the row's chrome |
| D-4 | Both kinds store `add: EvidenceCardPlaced<EvidenceCardAddSlot>` (`.add(EvidenceCardAddRowLayout)`, `.open(EvidenceCardOpenRowLayout)`), and their `stack` and `restacked` take the slot; `.open` has no Add property band. The open row takes Add property's place, so a live card shows no Add property. | S19-02 named `restacked` as this slot; S19-15 uses it on the bridge | A subject-only open-row stack |
| D-5 | The draft is `PVInlineDraft<ObservationRowValues>`. `saved(opened)` is `ObservationRowValues(subjectID:propertyID: opened.propertyID)` while the Subject is in the graph snapshot and that `propertyID` is empty or in the vocabulary, else nil; `choose(propertyID:)` calls `draft.begin(with:)`. `differs` is `ObservationRowValues.valueDiffers(from:)`: trimmed text, trimmed integer text, `valueTermID`, `valueBoolean != nil`. | A Property alone or an unpicked query is not typed work (AC-2.5, AC-2.6); a gone Subject or Property closes the row | Comparing the Property too |
| D-6 | `EvidenceCardEntryController` (`@MainActor @Observable`) owns the draft, the step and the live row view. `EvidenceGraphModel` holds it as `entry`, built in its `init` with an `ObservationEntryModel` from the model's `store`, `session`, `userID`, `graphID`. It holds no canvas or layout store and builds no location. | The card controller is the one store-talking piece (feature §8) | The row in `EvidenceGraphModel`: split by concern (S19-01) |
| D-7 | `EvidenceCardRowStep` (`property`, `value`) with a pure `move(for: GraphCanvasControlCommand, hasProperty: Bool, hasValue: Bool) -> EvidenceCardRowMove` (`close`, `back`, `forward`, `save`, `none`): property `.cancel` → close; property `.submit` → forward when a Property is kept, else none; value `.cancel` → back; value `.submit` → save when it has a value, else none. The kit picker reports `.submit` through `onCommand` when Return picks nothing (STEP-4); it still clears a query itself on Escape. | Escape's clear-first rule stays the kit's; Return on a kept Property or a chosen term reaches the row | Dropping AC-2.1's Return |
| D-8 | Picking a term or a yes-or-no saves at once; Return on a text or number field saves. A yes-or-no is the term picker with two options, Yes and No (`InterpretationValueKinds.booleanText`), no `pinnedOption`, nothing chosen until picked (user, 2026-12-10). | One Enter per value (feature §3); Enter alone never records a No | A switch defaulting off: Return alone records No |
| D-9 | `submit()` reads `citations.selectedCitationID` when called; with none it writes nothing and the row's error is `addPropertyNeedsCitation`. It writes `values.trimmedValue()`; refusals show `ObservationEntryRefusal.message`, a thrown write `L10n.Errors.message(for:)`. | AC-1.9, AC-3.1, AC-3.2; the composer keeps its untrimmed `apply` | Trimming in `apply`: changes the composer |
| D-10 | After a save the controller begins a fresh draft on the same Subject in the property step; the saved row appears through S19-23's patch and D-2. | AC-1.4 | — |
| D-11 | Escape in the value step returns to the property step with the Property kept: the picker's text is its label, list closed. | AC-2.1 | — |
| D-12 | The row closes when `EvidenceGraphModel.selection` becomes anything but the open Subject alone, when a tool is armed (`tool` set), and before `performCardAction` runs any action other than Add property on the open card. A press or drag on the live card keeps it. During a save it closes once the save ends, with no fresh row. Add property on another card closes this row, then opens that one. | One rule for click-off, marquee, rotor and toggle select | One rule per pointer callback |
| D-13 | `ObservationValueEditor` (`text`, `number`, `term`, `choice`, `sheet`) with `init?(_: PropertyValueType)` (`.subject` → nil) says how a row edits a value. `ObservationVocabulary.rowPropertyOptions(forSubjectID:used:)` lists the Properties whose editor is not `.sheet` (user, 2026-12-10); `used` is the Subject's Observations' property ids in the graph snapshot; capabilities are all false. Choosing a term Property calls `warmTerms(for:)`. | One per-type table, read by the filter and the live view; S19-11 and S19-12 fill in `.sheet` | Filtering in the controller |
| D-14 | New term… is the term picker's `pinnedOption` *(new kit slot)*: never filtered, always last, shown when nothing matches. Picking it calls `model.beginNewTerm()`, which sets `sheet = .newTerm(entry.beginNewTerm())` with the query as its label. The graph's one `.pvFormDialog` branches on `.newTerm`: title `newTermTitle`, confirm `newTermConfirm`, `isRunning` and `confirmDisabled` from the draft, body `EvidenceGraphNewTermForm` *(new: `PVField` + `PVInput`)*; `cancelSheet` sets `sheet = nil`; save runs `model.confirmNewTerm()` (D-15), which hands the term to `entry.finishNewTerm(_:)`. A closed sheet returns focus to the row's picker. | Working rule "No Property is made from the card; a term is"; one presented sheet per graph | A second sheet enum beside `EvidenceGraphSheet` |
| D-15 | `ObservationNewTermDraft` *(new)* in `ObservationEntry/` holds `propertyID`, `label`, `error`, `isSaving`, `isDirty`, `canConfirm`, and pure mutating `beginConfirm() -> String?` (trims, refuses empty, sets `isSaving`, clears `error`) and `fail(_:)`. Each host writes the draft back into its sheet case, awaits `addTerm`, then writes the result, as `confirmCustomTerm()` does. The composer's `CustomTermDraft` keeps `applyToEdit` and holds one; its dialog keeps its words until S19-16. | Working rule "One Observation entry model, not a copy"; a struct in an enum case cannot publish from an async method | A card-only draft |
| D-16 | `EvidenceAddPropertyAvailability` (`ready`, `needsCitation`, `unavailable`) replaces `canCite` in `State` and the four signatures under Current state. `needsCitation` (Artifact listed, its Citation list loaded and empty) runs `model.locations.newCitationLocation()`; a list not loaded or failed reads `ready`, and a save then refuses (D-9). The model keeps `canCite` for tools and notices; `EvidenceGraphDocument`'s `onChange(of: model.canCite)` follows the availability. | CD-7, AC-5.2, AC-5.3; no impossible pair | A second Bool beside `canCite` |
| D-17 | `namedActions(for:)` runs `model.performCardAction(subjectID:actionID:)` and goes to its result; it keeps only the names. Add property on a subject card returns nil after opening the row; on a bridge it returns the composer location. | One action table for pointer and VoiceOver | Branching in both |
| D-18 | `cardView(for:)` hands the view a `record` closure over `EvidenceCardLayoutStore`; the view calls it when built and when it adopts. `pushItems` sets `items.live` from `entry.liveSubjectID` and `entry.liveView` (`height: nil`) after `items.update`; `liveSubjectID` is nil once the draft reads closed, so a gone Subject ends live on the next push (AC-3.4). | One recording path, rest or live | `entry.place` recording from the controller |
| D-19 | Shadow: `fillRound` negates `shadow.y` when the current context is flipped. Colour: `renderImage` retags the empty bitmap with `window?.colorSpace ?? .sRGB` before `cacheDisplay`; `PaintKey` adds `colorSpace.cgColorSpace?.name`. | Follow-ups from S11-21 | — |
| D-20 | The step's one control is the live row's only stop (AC-2.7). While saving the control is disabled and keys do nothing. The error is spoken with `AccessibilityAnnouncement.post(_:priority: .high)`. | AC-2.7, AC-3.1 | — |

**Rules this plan bends.** The working rule "The selected Citation is UI state…" said "else its only Citation, else none"; the user changed it to the first listed (2026-12-10), and the map and feature §2 already say so. STEP-1 updates `EvidenceGraphCitations`' doc.

## 6. Design

### Codebase fit

| New *(this PR adds)* | Kind | Closest existing | Why not reuse or extend it |
| --- | --- | --- | --- |
| `adoptLive(model:)`, `adopt(contentSize:)`, `didHostLive()` on `GraphCanvasItemView` *(new)* | funcs | `GraphCanvasItemLayer.leave(_:)`'s rebuild | Extends the live path; defaults keep every other item as today |
| `GraphCanvasPickerView.pinnedOption: PVComboBoxOption?` *(new)* | property | `options` | Content-agnostic (kit README, Reuse contract); S19-15's term reuses it |
| `ObservationValueEditor` *(new)*, `ObservationEntry/ObservationValueEditor.swift` | enum | `ObservationVocabulary.isOffered(valueType:capabilities:)` | That says what can be authored at all; this says how a row edits it |
| `ObservationVocabulary.rowPropertyOptions(forSubjectID:used:)` *(new)* | func | `propertyOptions(forSubjectID:capabilities:used:)` | Calls it, then filters by editor |
| `ObservationRowValues.valueDiffers(from:)`, `trimmedValue()` *(new)* | funcs | `ObservationValueInput.isComplete` (trims) | The row's rules live on the row; S19-10 reuses both |
| `ObservationNewTermDraft` *(new)*, `ObservationEntry/ObservationNewTermDraft.swift` | struct | `CitationComposerModel.CustomTermDraft` | Moves its rules out; the composer holds one |
| `EvidenceGraphSheet.newTerm(ObservationNewTermDraft)` *(new)* | case | `.edit` | — |
| `EvidenceGraphNewTermForm` *(new)*, `EvidenceGraph/EvidenceGraphNewTermForm.swift` | view | `EvidenceGraphCreateForm` | One field; the create form's fields do not apply |
| `EvidenceAddPropertyAvailability` *(new)*, `EvidenceCanvasCard.swift` | enum | `canCite` | Replaces it on the card |
| `EvidenceCardAddSlot` *(new)*, `EvidenceCardOpenRowLayout` *(new)*, `EvidenceCardPartLayouts.swift` | enum, struct (`rect`, `title`, `field`, `errorIcon`, `errorText`) | `EvidenceCardAddRowLayout` | The Add position's second shape |
| `EvidenceCardRowStep`, `EvidenceCardRowMove`, `EvidenceCardOpenRow` *(new)*, `EvidenceGraph/EvidenceCardOpenRow.swift` | enums; struct (`step`, `propertyLabel`, `editor`, `error`, `isSaving`) | `GraphCanvasPickerState` | The row's flow and paint input are the card's |
| `EvidenceCardEntryController` *(new)*, `EvidenceGraph/EvidenceCardEntryController.swift` | class | `GraphCanvasKitGalleryModel`, `CitationComposerModel+Authoring` | The card's controller; the gallery has no store |
| `EvidenceCardLiveRowView` *(new)*, `EvidenceGraph/EvidenceCardLiveRowView.swift` | `GraphCanvasLiveContentView` subclass | `GraphCanvasLiveContentView` | Holds the step's one control |
| L10n keys *(new)*, see Strings | key | `L10n.EvidenceGraph` | Same namespace |
| `EvidenceCardEntryControllerTests`, `EvidenceCardRowStepTests`, `EvidenceCardLiveRowHostedTests`, `ObservationNewTermDraftTests` *(new)* | tests | `EvidenceGraphCitationsTests`, `GraphCanvasPickerHostedTests` | — |

Controller API: `open(subjectID:)`, `close()`, `choose(propertyID:)`, `chooseTerm(id:)`, `back()`, `submit() async`, `beginNewTerm(label:)`, `finishNewTerm(_:)`, `openRow(for:) -> EvidenceCardOpenRow?`, `liveSubjectID`, `liveView`, `draft`.

**Builds on.** S19-02's part layouts and `restacked`; the canvas kit; S19-05's `ObservationEntryModel` and `ObservationRowValues`; S19-23's patch (inside `addObservations`); `PVInlineDraft`; `.pvUnsavedWork`; `PVFormDialog`.

**Deletes.** `EvidenceCardView`'s `let card`, `shape`, `layout` become `private(set) var`. `canCite` leaves `EvidenceCanvasCard.State` and the card signatures (D-16). `namedActions`' own action mapping (D-17). The composer's own trim, empty guard and `customTermDialogIsDirty` body (D-15).

**Next adds.** S19-09 adds the polarity toggle as a second stop in the value step. S19-10 adds a row slot (`EvidenceCardRowSlot`, saved or open) to `stack` and begins the draft from a saved row (`ObservationRowValues(saved:)`). S19-11 and S19-12 give `ObservationValueEditor.sheet` its sheets as `EvidenceGraphSheet` cases. S19-15 passes `.open` on the bridge and calls `entry.open`. S19-18 reads `EvidenceAddPropertyAvailability` in the card's focus model.

### Reach

| New path or state | Destination | Checked: resets on the new id · handles a missing referent · shows the state |
| --- | --- | --- |
| A live subject card whose model changes | `GraphCanvasItemLayer.update` | D-2; other items unaffected |
| The open row's Subject deleted (another window too) | the controller | D-5, D-18: live ends on the next push (AC-3.4) |
| The chosen Property deleted on the Properties page | the controller | D-5: the row closes |
| The chosen term deleted | the save | The store refuses; the row shows the error (AC-3.2) |
| The selected Citation deleted while the row is open | the save | D-1 picks the first listed; D-9 when none |
| The graph unmounts with a row open | `.pvUnsavedWork` | AC-2.5; the model goes with the view |

### Scale

At the map's Scale (110 Subjects, about 5 Citations): a save writes one Observation, patches one card (S19-23) and reloads one Artifact's Citation list (≤ 5 rows). D-2 repaints one card per model change. `rowPropertyOptions` runs once per keystroke over one type's bindings (tens).

### Edges

- **Assumptions.** The layer assumes a live view is never rebuilt and that leaving returns it to `builtContentSize`; D-2 keeps the view object and moves the built size with the model (T-3). `PVInlineDraft` assumes `saved` nil means gone (D-5).
- **Neighbors.** A Property already used is still offered, after unused ones (AC-1.2). A text of only spaces is empty (AC-3.3). The integer " 042 " saves 42; "4.2" is refused. A yes-or-no is typed work only once Yes or No is picked, and a pick saves at once.
- **Removed inputs.** The shown Artifact's last Citation deleted: D-1 gives nil; Add property turns `needsCitation`; an open row's save refuses (D-9).
- **Real data.** `ObservationValueEditor.init?` switches over every `PropertyValueType` with no default. The PR lists the seeded Person, Event, Place and Organization Properties the card offers, read from `core/database/subjectvocab`'s registry.
- **Untrusted size.** None — every list is the catalog's own.

### Schema

None — no catalog change.

### Go core

None — no engine change.

### FFI

None — existing writes only.

### macOS

| Building block | Component | Home | Notes |
| --- | --- | --- | --- |
| Card at rest | Snowflake | `EvidenceCardView`, part layouts | The board's frames `cd-1a`, `cd-6`, `cd-7` |
| Open row chrome | Snowflake | `EvidenceCardView.paintOpenRow` *(new)* | Title, error mark and message, saving, per `cd-2` – `cd-4` |
| Property picker | Canvas kit | `GraphCanvasPickerView` | `rowPropertyOptions`; empty line "No property matches" |
| Text and number | Canvas kit | `GraphCanvasInputView` | Placeholders "Value", "Number" |
| Term | Canvas kit | `GraphCanvasPickerView` + `pinnedOption` | The Property's terms, then New term… |
| Yes or no | Canvas kit | `GraphCanvasPickerView` | Options Yes and No (`booleanText`); no New term… |
| New term sheet | Recipe | `.pvFormDialog` with `PVField` + `PVInput` | `cd-5`; identifier prefix `evidenceGraph.newTerm` |

Out of this PR's paint: the bridge card keeps today's look (its paint path is left as is); `EvidenceGraphRowMarksLegend` changes only to match CD-5; the palette and tools keep `model.canCite`. Accessibility: brief CD-A1.

### Strings

New, all `L10n.EvidenceGraph`, each with a catalog comment: `addPropertyNeedsCitation` (`evidenceGraph.subject.addPropertyNeedsCitation`) = "Add a Citation to add properties"; `evidenceGraph.row.*`: `rowPropertyPlaceholder` = "Property", `rowNoPropertyMatches` = "No property matches", `rowValuePlaceholder` = "Value", `rowNumberPlaceholder` = "Number", `rowTermPlaceholder` = "Term", `rowNewTerm` = "New term…", `rowSaving` = "Saving", `rowPropertyAccessibility(subject:)` = "Add property to %@", `rowUnsavedLabel(property:subject:)` = "%1$@ on %2$@"; `evidenceGraph.newTerm.*`: `newTermTitle(property:)` = "New term for %@", `newTermField` = "Term", `newTermConfirm` = "Add term". Changed: `addProperty`'s comment ("opens a row on the card"). Kept: `addPropertyUnavailable`; value and refusal messages stay where `ObservationValueInput` and `ObservationEntryRefusal` read them.

## 7. Steps

**STEP-1 — Always a selected Citation**
Files: `EvidenceGraphCitations.swift`, `EvidenceGraphCitationsTests.swift`. Skill: `add-swift-test`.
Do: D-1; its doc comment; the three tests' expectations.
Check: `scripts/test.sh swift -only-testing:ProvenenciaTests/EvidenceGraphCitationsTests` passes.

**STEP-2 — Paint fixes**
Files: `PVPainter.swift`, `GraphCanvasItemView.swift`.
Do: D-19. Prove direction and colour with a throwaway capture; delete it before commit.
Check: build; the capture in the PR body.

**STEP-3 — A live item adopts a new model**
Files: `GraphCanvasItemView.swift`, `GraphCanvasItemLayer.swift`, `macos/App/Features/GraphCanvas/README.md` ("A live item"), `GraphCanvasLiveItemHostedTests.swift`. Skill: `add-swift-test`.
Do: D-2, D-3's `didHostLive`.
Check: T-3 passes.

**STEP-4 — The kit picker's pinned option**
Files: `GraphCanvasPickerView.swift`, `GraphCanvasPickerListView.swift`, `macos/App/Features/GraphCanvas/Kit/README.md`, `GraphCanvasPickerHostedTests.swift`.
Do: D-14's `pinnedOption`: appended after the matches by `refilter`, never filtered, spoken as a list row; `onCommand` also reports `.submit` when Return picks nothing (D-7).
Check: T-4 passes.

**STEP-5 — The card from the board**
Files: `EvidenceSubjectCardLayout.swift`, `EvidenceBridgeCardLayout.swift`, `EvidenceCardPartLayouts.swift`, `EvidenceCardView.swift`, `EvidenceCanvasCard.swift`, `EvidenceSubjectCard.swift`, `EvidenceBridgeCard.swift`, `EvidenceGraphDocument.swift`, `EvidenceGraphRowMarksLegend.swift`, and the layout, footer, model and edge tests under Current state. Skill: `add-ui-component`.
Do: paint the board's card at rest (CD-1 – CD-7, CD-14 – CD-16) with the Board line's sizes; D-4's slot; D-16.
Check: the layout tests pass; the app shows `cd-1a` and `cd-6`.

**STEP-6 — The open row's state, layout and paint**
Files: `EvidenceCardOpenRow.swift` *(new)*, `EvidenceCardPartLayouts.swift`, `EvidenceSubjectCardLayout.swift`, `EvidenceCardView.swift`, `EvidenceCanvasCard.swift`, `EvidenceCardRowStepTests.swift` *(new)*.
Do: D-3, D-7, D-18's `record`; one private `EvidenceCardView.apply(card:)`, called by `init` and `adoptLive`, sets shape, layout, accessibility label, selected state, actions (from an `actions(for:)` closure `cardView(for:)` passes beside `record`) and likeness loads; `adoptLive` returns `true` for a subject card; paint the open row per `cd-2` – `cd-4`, light and dark.
Check: T-5, T-6 pass; a throwaway hard-coded open row matches the frames, removed before commit.

**STEP-7 — Value editors and the shared term draft**
Files: `ObservationValueEditor.swift` *(new)*, `ObservationVocabulary.swift`, `ObservationRowValues.swift`, `ObservationNewTermDraft.swift` *(new)*, `CitationComposerModel.swift`, `CitationComposerView.swift`, `ObservationEntryModelTests.swift`, `ObservationNewTermDraftTests.swift` *(new)*, `CitationComposerModelTests.swift`.
Do: D-13, D-15; `valueDiffers` and `trimmedValue` (D-5, D-9).
Check: T-7, T-8 pass; `CitationComposerModelTests` passes.

**STEP-8 — The entry controller**
Files: `EvidenceCardEntryController.swift` *(new)*, `EvidenceGraphModel.swift`, `EvidenceGraphModel+Selection.swift`, `EvidenceGraphModel+Tools.swift`, `EvidenceCardEntryControllerTests.swift` *(new)*. Skill: `add-swift-test`.
Do: D-5, D-6, D-8 – D-12, the controller API in Codebase fit.
Check: T-9 – T-14 pass.

**STEP-9 — The live row on the canvas**
Files: `EvidenceCardLiveRowView.swift` *(new)*, `EvidenceCardEntryController.swift`, `EvidenceGraphDocument.swift`, `EvidenceGraphModel+CardActions.swift`, `EvidenceCanvasCard.swift`, `EvidenceCardLiveRowHostedTests.swift` *(new)*.
Do: D-17, D-18, D-20; the cards carry `openRow`.
Check: T-15 passes; AC-1.1, AC-1.2, AC-1.3, AC-1.4 in the app.

**STEP-10 — New term**
Files: `EvidenceGraphSheet.swift`, `EvidenceGraphModel+Sheets.swift`, `EvidenceGraphView.swift`, `EvidenceGraphNewTermForm.swift` *(new)*, `EvidenceCardEntryController.swift`.
Do: D-14.
Check: T-16 passes; AC-4.1, AC-4.2, AC-4.3, AC-4.4 in the app.

**STEP-11 — Unsaved work**
Files: `EvidenceGraphView.swift` (`EvidenceGraphContent`), `EvidenceCardEntryController.swift`.
Do: `.pvUnsavedWork(.asked(entry.draft.unsavedEntry(label:)))` with `rowUnsavedLabel`; `draft.showRequest` refocuses the field.
Check: T-17 passes; AC-2.5 in the app.

**STEP-12 — Strings and VoiceOver**
Files: `L10n.swift`, `Localizable.xcstrings`, `EvidenceCardLiveRowView.swift`, `EvidenceCardView.swift`. Skill: `add-localized-string`.
Do: Strings; each state's spoken text per CD-A1.
Check: `scripts/lint.sh` prints `lint: PASS`.

**STEP-13 — Docs**
Files: `completed.md`, `deployment-plan.md` (map row), this plan (status), `docs/macos-client-patterns.md` (the unsaved-work paragraph names the card's open row), the canvas kit README.
Do: per the Definition of done.
Check: `python3 scripts/check-plan-docs.py` on the changed docs reports no errors.

Commits: one per behavior. The subject is one full imperative sentence that says what changed for the researcher, ending in a period, like the rest of `git log` ("Restore list scroll after the sort is applied."). No WIP commits.

## 8. Tests

| ID | Layer | File · test | Case: input → expected | Covers |
| --- | --- | --- | --- | --- |
| T-1 | Swift | `EvidenceGraphCitationsTests` `resolvedIDFollowsTheRule` | nil, [a, b] → a; "x", [a, b] → a; nil, [] → nil; "b", nil → "b" | AC-5.1, D-1 |
| T-2 | Swift | `EvidenceGraphCitationsTests` `selectionIsKeptPerArtifactAcrossModels`, `aSessionWriteReachesAMountedControl` | First listed where nil was | AC-5.1 |
| T-3 | Swift | `GraphCanvasLiveItemHostedTests` `adoptingViewRepaintsAndKeepsFocus`, `adoptedSizeGrowsAndShrinks`, `leavingAfterAdoptKeepsTheNewSize`, `nonAdoptingViewIsHeld` *(new)* | Field first responder, push a changed model → same view, new model, field still first responder; taller then shorter model → content follows both; leave → no rebuild, adopted size kept; default view → held until live ends | D-2 |
| T-4 | Swift | `GraphCanvasPickerHostedTests` `pinnedOptionIsLastAndNeverFiltered`, `returnWithNoPickReportsSubmit` *(new)* | Options [Farmer, Cooper], pinned "New term…", type "zz" → list shows only the pinned row; Return picks it; list closed, Return → `.submit` | D-14 |
| T-5 | Swift | `EvidenceCardPartLayoutTests` `openRowTakesAddPropertysPlace` *(new)*; `EvidenceBridgeCardLayoutTests` `openSlotTakesTheAddPlace` *(new)* | Card with 2 rows + `.open` → open row at the Add row's origin, no Add row, footer under it; bridge likewise | D-4, CD-2 |
| T-6 | Swift | `EvidenceCardRowStepTests` `moves` *(new)* | property `.cancel` → close; property `.submit` with a kept Property → forward, without → none; value `.cancel` → back; value `.submit` with a value → save, without → none | D-7, AC-2.1, AC-2.2 |
| T-7 | Swift | `ObservationEntryModelTests` `rowEditorsAndOptions` *(new)* | text, integer, term, boolean → text, number, term, choice; name, date, depiction → sheet; subject → nil; `rowPropertyOptions` omits Name, Birth date, Likeness | D-13, AC-1.2 |
| T-8 | Swift | `ObservationNewTermDraftTests` `confirmRules` *(new)* | "  " → cannot confirm, `beginConfirm` nil; " Cooper " → "Cooper", `isSaving` true, `canConfirm` false; `fail` → error set, label kept, not saving | D-15, AC-4.4 |
| T-9 | Swift | `EvidenceCardEntryControllerTests` `savesOnTheSelectedCitationAndOpensAFreshRow` *(new)* | Occupation, Farmer → FakeStore wrote one draft on the selected Citation; a fresh draft in the property step; selection changed before submit → the new Citation | AC-1.4, AC-1.9, D-9, D-10 |
| T-10 | Swift | same, `valueKinds` *(new)* | "42" → 42; "  Hale farm " → "Hale farm"; pick Yes → true; pick No → false | AC-1.5, AC-1.6, AC-1.7 |
| T-11 | Swift | same, `refusalsKeepTheRow` *(new)* | "forty" → no write, error `.invalidInteger`'s message, text kept; FakeStore throws → error, value kept, retry saves; no Citation → `addPropertyNeedsCitation`, no write | AC-3.1, AC-3.2, D-9 |
| T-12 | Swift | same, `propertyAloneIsNotDirty` *(new)* | Property chosen → not dirty and still open; term or yes-or-no query typed, nothing picked → not dirty; value typed → dirty; empty text Return → no write | AC-2.6, AC-3.3, D-5 |
| T-13 | Swift | same, `goneSubjectOrPropertyClosesTheRow` *(new)* | Subject removed from the snapshot → `liveSubjectID` nil; Property removed from the vocabulary → closed | AC-3.4, D-5, D-18 |
| T-14 | Swift | same, `selectionClosesTheRow` *(new)* | Select another id, deselect, marquee, arm a tool → closed; select the open id → open; close during a save → closed after it, no fresh row | AC-2.4, D-12 |
| T-15 | Swift | `EvidenceCardLiveRowHostedTests` `keyFlow` *(new)* | Hosted: type "occ", Return, type "Farm", Return → one write, fresh picker is first responder; Tab stays; "occ", Escape → query cleared; Escape again → closed; Residence, "Hale", Escape, Return → value step, empty; New term… confirmed, Return → saved; the card's accessibility label names the saved row after a save; a boolean Property, "y", Return → Yes saved; Return with nothing highlighted → no write | AC-1.1, AC-1.2, AC-1.3, AC-1.4, AC-2.1, AC-2.2, AC-2.3, AC-2.7, AC-1.7, AC-4.2 |
| T-16 | Swift | `EvidenceCardEntryControllerTests` `newTermIsChosen` *(new)* | "Cooper", pick New term… → `sheet` is `.newTerm` with "Cooper"; confirm → `createPropertyTerm` called, row's term is the new id; cancel → no term | AC-4.1, AC-4.2, AC-4.3 |
| T-17 | Swift | same, `unsavedEntryNamesTheRow` *(new)* | Value typed → entry `.dirty`, label "Residence on John Hale"; discard closes | AC-2.5 |

Must stay green: everything `scripts/gate.sh` runs. Most likely to break: the layout tests, `EvidenceGraphCitationsTests`, `GraphCanvasLiveItemHostedTests`, `CitationComposerModelTests`.

## 9. Definition of done

```
- [ ] Every AC in §2 is true: test name or manual check line for each
- [ ] Every T-# in §8 exists and passes
- [ ] scripts/lint.sh prints lint: PASS before the implementer reports; the orchestrator's gate.sh --no-perf run, beside review, prints gate: PASS (no perf) (gofmt, go vet, go test, go-verify, Xcode tests with no Swift warning, catalog and plan-doc checks); the orchestrator's one full run on the head merged with main prints gate: PASS (go-perf runs when the branch changes `api/`, `core/` (`core/version.go` aside), `go.mod`, `go.sum`, or the scripts the perf run goes through (`scripts/perf.sh`, `scripts/perf-report.py`, `scripts/test.sh`, `scripts/lib/checks.sh`))
- [ ] No Out line was implemented; no code outside §4 / §6 was refactored
- [ ] New user-facing copy is in L10n + Localizable.xcstrings; no stale strings left
- [ ] Sweep: each renamed or deleted name `rg`'d by its old, qualified name across `.agents/`, `.cursor/rules/`, `docs/*.md` and `L10n.swift` with no hit left; `scripts/check-guidance-names.py` passes (lint.sh runs it)
- [ ] Every row of **Rules this plan bends** has the user's answer, and its rule is updated (the code doc, STEP-1)
- [ ] UI matches the brief inventory; no new kit primitive unless the brief marks it New
- [ ] Version bump as the header says (VERSION, core/version.go, MARKETING_VERSION together) — or none
- [ ] This plan: Status → Landed in #N (date); a Landed note lists every difference from the plan
- [ ] deployment-plan.md: map row status; completed.md: one short paragraph of what shipped
- [ ] Brief stays in spike-19/design/ (it gates later PRs); design/README.md notes S19-08 shipped
- [ ] Domain doc updated if a rule in docs/*.md changed: macos-client-patterns.md (unsaved work), GraphCanvas README (adoptLive), canvas kit README (pinnedOption)
- [ ] PR description: what shipped, AC evidence, deviations, manual check, the D-19 capture, the Edges Real-data list
```

## 10. Manual check

On the dogfood project's 110-Subject Source, at Regular and Wide, light and dark:

1. The cards match the board (`cd-1a`, `cd-1b`, `cd-6`, `cd-7`); shadows fall below the cards.
2. Bar 3: Add property → "occ" → Enter (the title reads Occupation, AC-1.3) → "Farmer" → Enter; the row saves and a fresh row opens. Residence "  Hale farm " saves trimmed (AC-1.6); Can read (made first as a boolean Property on the Properties page): "y", Enter saves Yes; Enter with nothing highlighted writes nothing (AC-1.7). Escape steps back; Escape with a query clears it, a second closes the row (AC-2.2, AC-2.3); a click off closes and drops the text (AC-2.4); Return on an empty value writes nothing (AC-3.3). The graph does not reload.
3. The selected Citation's count in the Citations control rises by one per save (AC-1.8).
4. Age "forty" shows the error and VoiceOver speaks it.
5. Occupation → "Cooper" → New term…: Add term is off with Term blank (AC-4.4); Add term → the row reads Cooper, Return saves it (AC-4.2); Cancel leaves "Cooper" typed and nothing chosen (AC-4.3).
6. Residence "Hale farm" typed, then Back: "Discard changes?" names the row (AC-2.5).
7. A Source with an Artifact and no Citations: Add property reads "Add a Citation to add properties" and runs New Citation (AC-5.2). A graph with no Artifact shows Add property unavailable and the No Artifact notice (AC-5.3).
8. A graph with two Citations and none remembered selects the first.

## 11. Risks and stop conditions

| Risk | Mitigation |
| --- | --- |
| The field editor loses first responder when the card repaints | T-3 holds it; D-2 keeps the view object |
| The live layout and the painted card disagree after a save | D-18: one recording path |

**Stop and report if:**

- The board's live card cannot share the rest card's layout and the brief's Board line does not say how it changes.
- `adoptLive` cannot keep first responder across a repaint (T-3 fails with the view kept).
- `ObservationEntryModel.addObservations` no longer applies `.wroteEvidenceGraph`.
- A board frame and an AC disagree.

## 12. Open questions

None. The board decides the look; the plan moves to `Planned` when it is agreed.

## 13. PR

**Title:** S19-08 — Add property on the card
**Body:** objective in one sentence; what shipped against each US; AC evidence; deviations from the plan; manual check; `Plan: docs/deployment-plan/spike-19/prs/S19-08-add-property-on-card.md`.
