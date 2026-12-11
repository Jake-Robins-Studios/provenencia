# S19-08 — Add property on the card

**Status:** Landed in #1238 (2026-12-10)
**Spike / slice:** Spike 19 · Slice 3 — Entry on the cards
**Map row:** [`../deployment-plan.md`](../deployment-plan.md#pr-map)
**Brief:** [S19-D3](../design/S19-D3-card.md), board agreed 2026-12-10. Ships CD-1 – CD-17, CD-W1 and CD-A1, per the brief's **Board** line
**Board:** the brief's **Board** line (sizes, looks, the user's changes). Open the board at https://claude.ai/artifact/VTZV29RdLdoNapYLDiEEZd, canvas "Evidence graph canvas", section "Spike 19 · S19-D3", frames `cd-1a` – `cd-7`
**Depends on:** S19-02 ([#1196](https://github.com/Jake-Robins-Studios/provenencia/pull/1196)), S19-04 ([#1205](https://github.com/Jake-Robins-Studios/provenencia/pull/1205)), S19-05 ([#1210](https://github.com/Jake-Robins-Studios/provenencia/pull/1210)), S19-06 ([#1223](https://github.com/Jake-Robins-Studios/provenencia/pull/1223)), S19-23 ([#1215](https://github.com/Jake-Robins-Studios/provenencia/pull/1215)), all landed; S19-D3 (board)
**Blocks:** S19-09, S19-10, S19-11, S19-12, S19-13, S19-15, S19-18
**Branch:** `s19-08-add-property-on-card`
**Version bump:** minor — a new workflow: typing Observations on the cards ([`docs/versioning.md`](../../../versioning.md))
**Skills to load:** [`add-ui-component`](../../../../.agents/skills/add-ui-component/SKILL.md), [`add-swift-test`](../../../../.agents/skills/add-swift-test/SKILL.md), [`add-localized-string`](../../../../.agents/skills/add-localized-string/SKILL.md)
**Rules that bind:** `.cursor/rules/macos-client.mdc`, `.cursor/rules/swift-tests.mdc`, `.cursor/rules/design-system-layers.mdc`, `.cursor/rules/macos-l10n.mdc`
**Context:** [feature §3, §3a, §8](../evidence-entry-on-cards.md#3-entry-on-the-subject-card); [canvas kit README](../../../../macos/App/Features/GraphCanvas/Kit/README.md); [GraphCanvas README](../../../../macos/App/Features/GraphCanvas/README.md#a-live-item); [unsaved-work rules](../../../macos-client-patterns.md#workspace-session--place-registry-spike-4); working rules "The selected Citation is UI state…", "The open row's draft is a `PVInlineDraft`", "The row's key flow…", "The canvas form is hand-built AppKit…", "Refactor before building", "An Observation write patches its graph…", "The canvas controls are bespoke…", "No Property is made from the card; a term is", "The canvas picker's list floats…"
**Planned:** 2026-12-10 against `main` @ `ac675ca`
**Landed:** The conflict note reuses the existing `conflictOneOf` string, "one of 2 values", with no new string. The D-19 capture was not taken by the implementer; it is a manual check. `EvidenceCardLayoutTests` measures drawn height at alpha 0.7 (the corrected shadow darkens the bottom row), and the promoted footer is always 36 pt: its name is one line, cut with an ellipsis (user, 2026-12-10, replacing the brief's two lines then clamp). The composer's `CustomTermDraft` wraps `ObservationNewTermDraft`, and its callers read `.term`. The row's field keeps the cursor during a save and the controller ignores its keys (D-20); the start of a save and the saved row are spoken. Add property on another card mid-save opens it when the save ends. The canvas's keys (Return, Space, Escape, the arrows) reach the canvas document view as first responder, not a page-level key handler; a live row's field holds the cursor and gets its keys first, and the canvas takes first responder back when the row closes. A term Property's picker fills when its terms load. Promote, the open handle, a bridge's Edit Citation and a cited row's edit leave the open row to the unsaved-work check. The row's Delete of the pencil and badge supersedes any brief line that keeps them.
**Review:** [`S19-08-add-property-on-card.review.md`](S19-08-add-property-on-card.review.md) — Fits with changes, Ready with changes. Over the size limit (13 steps, about 6,050 words) with the user's agreement to keep one PR (2026-12-10)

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

A researcher types Observations into a Subject card: Add property, "occ", Enter on Occupation, "Farmer", Enter. The row saves onto the Citation selected in the Citations control; a fresh row opens on the same card. The card is redrawn from S19-D3: shadows fall downward, colours match at rest and live. Text and whole numbers are typed; terms and yes-or-no are picked from the row's list (user, 2026-12-10). A term's list ends with New term…, which adds a term from a small sheet.

**Why now.** Dogfood bar 3; every Spike 19 card PR (S19-09 to S19-18) builds on this card and its live row.

**What stays.** Bridge cards' Add property opens the composer until S19-15; a saved row's click opens its edit until S19-10. Name, date and picture Properties are off the card until S19-11 and S19-12 (user, 2026-12-10); the composer's New observation dialog still adds them.

## 2. User stories

**US-1.** As a researcher, I type a property into a Subject card so that I never leave the graph.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-1.1 | John Hale (Person), `CIT-7K2QM` selected; click Add property | The row becomes the property picker, cursor in it; no list until typing |
| AC-1.2 | Type "occ" | The floating list highlights Occupation, unused Properties first; Name, Birth date and Likeness never listed |
| AC-1.3 | Return | Title reads "Occupation"; cursor in the value field (a term picker) |
| AC-1.4 | Type "Farm", Return on Farmer | One Observation (Occupation = Farmer) on `CIT-7K2QM`; the card shows the saved row; a fresh open row, property step, has the cursor; graph patched, not reloaded |
| AC-1.5 | Age, "42", Return | Saved as the whole number 42 |
| AC-1.6 | Residence, "  Hale farm ", Return | Saved as "Hale farm" |
| AC-1.7 | Can read (a boolean Property made on the Properties page), "y", Return | The list shows Yes and No, nothing highlighted until typed; saved as Yes. "n", Return saves No; Return with nothing highlighted writes nothing |
| AC-1.8 | After AC-1.4 | `CIT-7K2QM`'s Observation count in the Citations control rises by one |
| AC-1.9 | Row open, select `CIT-9PW4D` in the control, Return on a value | Written on `CIT-9PW4D` |

**US-2.** As a researcher, I back out of or abandon a row without ceremony.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-2.1 | Residence's value step, "Hale" typed, Escape | Property step, picker reads "Residence", list closed; Return goes back to the value step, value empty. A term query is cleared by the first Escape, as the kit does |
| AC-2.2 | Property step, nothing typed, Escape | Row closes; card shows Add property |
| AC-2.3 | Property step, "occ" typed, Escape | Query clears, list closes; a second Escape closes the row |
| AC-2.4 | Any step, click empty canvas or another card | Row closes, typed text gone, no question |
| AC-2.5 | Residence "Hale farm" typed, click Promote all, Back, a sidebar item or the composer's Open | "Discard changes?" names "Residence on John Hale"; Keep editing returns to the row, cursor in its field; Discard leaves. An unpicked term query is not typed work |
| AC-2.6 | Property chosen, value empty, leave the graph | No question |
| AC-2.7 | Tab in either step | Cursor stays in the row's field |

**US-3.** As a researcher, a row that cannot save tells me why and keeps what I typed.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-3.1 | Age, "forty", Return | No write; the row shows the error mark and danger rules, "Enter a whole number for the integer value." in the floating panel under it; row height unchanged; VoiceOver speaks it; "forty" stays |
| AC-3.2 | The store refuses the write | The panel shows `L10n.Errors.message(for:)`, spoken; the value stays; Return retries |
| AC-3.3 | Return on an empty text or number value | No write; row stays |
| AC-3.4 | The card is deleted from another window, row open | Row closes with the card; no write |

**US-4.** As a researcher, I add a missing term from the row.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-4.1 | Occupation's value step, "Cooper" typed, Return on New term… | Sheet "New term for Occupation" opens, Term field holding "Cooper" |
| AC-4.2 | Add term | Term created; sheet closes; the row's picker reads "Cooper", chosen, cursor in it; Return saves the row |
| AC-4.3 | Cancel or Escape | Sheet closes; picker still reads "Cooper", nothing chosen |
| AC-4.4 | Term field blank | Add term is off |

**US-5.** As a researcher, Add property always has a Citation to cite.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-5.1 | Open a graph; its shown Artifact has `CIT-7K2QM` and `CIT-9PW4D`, none remembered | `CIT-7K2QM` (first listed) is selected (user, 2026-12-10) |
| AC-5.2 | The shown Artifact has no Citations | Add property reads "Add a Citation to add properties"; a click runs New Citation |
| AC-5.3 | A graph with no Artifact | Add property unavailable, as today; No Artifact notice shows |

## 3. Scope

| In | Covered by |
| --- | --- |
| A Citation is always selected while the shown Artifact lists one (user, 2026-12-10) | STEP-1, AC-5.1 |
| Downward shadows; cached images in live views' colour space (CD-17) | STEP-2 |
| A live item repaints in place from a new model | STEP-3 |
| The kit picker's pinned last option | STEP-4 |
| S19-D3 card at rest (CD-1 – CD-7, CD-14 – CD-16, CD-W1); Add property's three states | STEP-5 |
| The open row's state, layout and paint (CD-8 – CD-11, CD-13) | STEP-6 |
| The card offers only row-typed Properties; term rules shared with the composer | STEP-7 |
| Entry controller: draft, key flow, save, fresh row, errors | STEP-8 |
| Live row on the canvas; Add property opens it | STEP-9 |
| New term… and its sheet (CD-12) | STEP-10 |
| The open row in the unsaved-work check | STEP-11 |
| VoiceOver for every row state (CD-A1) | STEP-12 |

| Out | Home |
| --- | --- |
| Row polarity; how a negative row reads (CD-18, CD-19) | S19-09 |
| Inline edit of a saved row (double-click, the menu's Edit); the row's click to the composer's edit (CD-20) | S19-10 |
| Name, date and structured values in a sheet (CD-21) | S19-11 |
| Pictures | S19-12 |
| The row's context menu (CD-22) | S19-13 |
| Bridge cards' new look and inline rows (CD-23, CD-24) | S19-15 |
| Tab between cards, Return into a card (CD-25) | S19-18 |
| Arrows move a card (CD-26) | S19-20 |
| Remove the composer's `addProperty` entry | S19-16 |

## 4. Current state

| Area | Where | Today |
| --- | --- | --- |
| Selection rule | `macos/App/Features/EvidenceGraph/EvidenceGraphCitations.swift` `EvidenceGraphCitations.resolvedID(remembered:listed:)` | Nothing remembered, two or more listed → nil; should be the first listed |
| Add property | `EvidenceGraphModel+CardActions.swift` `performCardAction(subjectID:actionID:)`; `EvidenceCanvasCard.swift` `EvidenceCanvasCardContent.namedActions(for:)`; `EvidenceGraphLocations.composerLocation(for:)` | Each maps Add property, Edit and edit-property to the composer's `addProperty` entry, on both card kinds |
| Availability | `canCite` in `EvidenceCanvasCard.State`, `EvidenceGraphDocument` `hitTargets(…canCite:)`, `EvidenceSubjectCard`/`EvidenceBridgeCard` `actionTargets(for:canCite:layout:)`, `addPropertyActionName(canCite:)`, `EvidenceCardView.paintAdd` | One Bool ("the graph links an Artifact"); blind to an Artifact with no Citations |
| Card layout | `EvidenceSubjectCardLayout.swift`, `EvidenceBridgeCardLayout.swift`: private `stack(rows:add:)`, `restacked(rows:add:)` (test callers only: `EvidenceSubjectCardLayoutTests`, `EvidenceBridgeCardLayoutTests`); `EvidenceCardPartLayouts.swift` | Add slot takes only `EvidenceCardAddRowLayout`; old look |
| Paint | `EvidenceCardView.swift` `paintSubject`, `paintAdd`, `paintFooter`, `cardShadow` | Old look |
| Layout record | `EvidenceCanvasCardContent.cardView(for:)` → `EvidenceCardLayoutStore.record(_:for:)` | Recorded only when a view is built |
| Shadow | `macos/App/DesignSystem/Components/Painter/PVPainter.swift` `fillRound(_:radius:_:shadow:)` | Passes `shadow.y` to `NSShadow.shadowOffset` unchanged; casts upward in the flipped canvas |
| Cached image | `macos/App/Features/GraphCanvas/GraphCanvasItemView.swift` `renderImage(scale:)`, `updateLayer()` `PaintKey` | Bitmap untagged `.deviceRGB`; key holds only size and appearance |
| Live item | `GraphCanvasItemLayer.swift` `update(_:)`, `leave(_:)`; `GraphCanvasItemView` `builtContentSize` (`let`), `liveContentSize(height:built:)`, `hostLive(_:)` (final) | Live view never rebuilt; pushed model held until live ends; never shrinks below built size; leaving resizes to `builtContentSize` if the held model equals the built one |
| Picker | `macos/App/Features/GraphCanvas/Kit/GraphCanvasPickerView.swift` `options`, `refilter(for:)`, `onCommand`; `GraphCanvasPicker.swift` `GraphCanvasPickerState.escape()` | All options filtered; Escape clears the query first, reports `.cancel` only when empty; Return with nothing highlighted picks nothing |
| Entry model | `macos/App/Features/Catalog/ObservationEntry/`: `ObservationEntryModel` (`init(store:session:userID:graphID:)`, `addObservations(_:citationID:)`, `addTerm(propertyID:label:)`, `warmTerms(for:)`); `ObservationVocabulary.propertyOptions(forSubjectID:capabilities:used:)`; `ObservationRowValues`; `ObservationValueInput` (`apply` does not trim) | Composer-only; `addObservations` already applies `.wroteEvidenceGraph`; nothing says how a row edits each value type |
| Term rules | `CitationComposerModel.swift` `CustomTermDraft`, `customTermDialogIsDirty`, `confirmCustomTerm()`; `CitationComposerView.swift` `.pvFormDialog` (lines 100–118) | Trim, empty refusal and save live in the composer |
| Sheet | `EvidenceGraphSheet.swift` (`.create`, `.edit`, `form`); `EvidenceGraphModel+Sheets.swift` | The graph's one presented sheet |
| Draft | `macos/App/DesignSystem/Components/InlineEdit/PVInlineDraft.swift` | `saved` nil reads closed; `cancel` no-ops while saving; `unsavedEntry(label:)` |
| Count | `CatalogQueryRegistry.swift` `.citationsByArtifact`; `core/database/effects/registry.go` `"observations"` reads `ReadCitations` | Nothing wrong: a write reloads the Citation list, so the count follows |
| Tests | `EvidenceGraphCitationsTests` (`resolvedIDFollowsTheRule`, `aSessionWriteReachesAMountedControl`, `selectionIsKeptPerArtifactAcrossModels`), `EvidenceCardPartLayoutTests`, `EvidenceCardLayoutTests`, `EvidenceSubjectCardLayoutTests`, `EvidenceBridgeCardLayoutTests`, `EvidenceSubjectCardFooterTests`, `EvidenceGraphModelTests`, `GraphCanvasEdgeGeometryTests`, `GraphCanvasLiveItemHostedTests`, `GraphCanvasPickerHostedTests`, `ObservationEntryModelTests`, `CitationComposerModelTests` | Pin the old rule, layouts, `canCite`, custom-term draft |

**Precedent.** Live item: `GraphCanvasKitGalleryModel` in `macos/App/Features/GraphCanvas/Kit/Gallery/GraphCanvasKitGalleryCanvas.swift` (S19-03, #1200): `refresh()` pushes items, sets `items.live`, then publishes hit targets; copy that order. Save: `CitationComposerModel+Authoring.swift` `addObservation(_:)` through `observationEntry.addObservations`. Draft: `SourceIdentitySection.swift` (a `PVInlineDraft` in a section model, `.kept(error:)` with the error's message). Sheet case with its draft: `EvidenceGraphSheet.edit`.

## 5. Decisions

| ID | Decision | Why | Rejected |
| --- | --- | --- | --- |
| D-1 | `resolvedID` returns the remembered Citation if listed, else the first listed, else nil (user, 2026-12-10). | No unselected state while Citations exist | — |
| D-2 | `GraphCanvasItemView.adoptLive(model: any Equatable) -> Bool` (default `false`). `true` means it repainted and called `adopt(contentSize:)`, setting `builtContentSize` (now `private(set) var`); the layer records the model in `models[id]` and sizes it: a live card grows and shrinks, and live exit finds the model current. An adopting host sets `GraphCanvasLive.height` nil. | One source of an item's size | Re-entering live per change: loses focus |
| D-3 | The open row is card content; the painter draws `EvidenceCanvasCard.State.openRow: EvidenceCardOpenRow?` (deeper tint, 2 pt focus rules, title, error icon and danger rules, saving dimmed), 56 pt in every step. The live view holds the step's kit control (flat style) and the kit's message panel, floating the error under the row. `didHostLive()` (default empty) runs at the end of `hostLive`; `EvidenceCardView`'s override and its `adoptLive` frame the control at the open-row field and call `focus(stopAt: 0)` after each step change, save and closed sheet. Field size: `GraphCanvasInputLayout(width:font:).size`. | Painted and live read one layout (feature §8) | The live view painting the row's chrome |
| D-4 | Both kinds store `add: EvidenceCardPlaced<EvidenceCardAddSlot>` (`.add(EvidenceCardAddRowLayout)`, `.open(EvidenceCardOpenRowLayout)`); `stack` and `restacked` take the slot. `.open` takes Add property's place: a live card has no Add property band. | S19-02 named `restacked` as this slot; S19-15 uses it | A subject-only open-row stack |
| D-5 | Draft: `PVInlineDraft<ObservationRowValues>`. `saved(opened)` is `ObservationRowValues(subjectID:propertyID: opened.propertyID)` while the Subject is in the graph snapshot and that `propertyID` is empty or in the vocabulary, else nil; `choose(propertyID:)` calls `draft.begin(with:)`. `differs` is `ObservationRowValues.valueDiffers(from:)`: trimmed text, trimmed integer text, `valueTermID`, `valueBoolean != nil`. | A Property alone or unpicked query isn't typed work | Comparing the Property too |
| D-6 | `EvidenceCardEntryController` (`@MainActor @Observable`) owns the draft, step and live row view. `EvidenceGraphModel` builds it in `init` as `entry`, with an `ObservationEntryModel` from its `store`, `session`, `userID`, `graphID`. No canvas, no layout store, no location building. | The one store-talking card piece (feature §8) | The row in `EvidenceGraphModel` (split by concern, S19-01) |
| D-7 | `EvidenceCardRowStep` (`property`, `value`) with a pure `move(for: GraphCanvasControlCommand, hasProperty: Bool, hasValue: Bool) -> EvidenceCardRowMove` (`close`, `back`, `forward`, `save`, `none`), cases per T-6. The kit picker reports `.submit` through `onCommand` when Return picks nothing (STEP-4). | Escape's clear-first rule stays the kit's | Dropping AC-2.1's Return |
| D-8 | Picking a term or yes-or-no saves at once; Return saves a text or number field. A yes-or-no is the term picker with options Yes and No (`InterpretationValueKinds.booleanText`), no `pinnedOption`, nothing chosen until picked (user, 2026-12-10). | One Enter per value (feature §3) | A switch defaulting off: Return records No |
| D-9 | `submit()` reads `citations.selectedCitationID` at call time; with none, no write and the row's error is `addPropertyNeedsCitation`. It writes `values.trimmedValue()`; refusals show `ObservationEntryRefusal.message`, a thrown write `L10n.Errors.message(for:)`. | AC-1.9, AC-3.1, AC-3.2 | Trimming in `apply`: changes the composer |
| D-10 | After a save, a fresh draft on the same Subject, property step; the saved row appears through S19-23's patch and D-2. | AC-1.4 | — |
| D-11 | Value-step Escape returns to the property step, Property kept: picker shows its label, list closed. | AC-2.1 | — |
| D-12 | The row closes when `EvidenceGraphModel.selection` becomes anything but the open Subject alone, when `tool` is set, and before `performCardAction` runs any action but Add property on the open card. A press or drag on the live card keeps it open. Mid-save it closes after the save, no fresh row. Add property on another card closes this row, opens that one. | One rule for click-off, marquee, rotor, toggle select | One rule per pointer callback |
| D-13 | `ObservationValueEditor` (`text`, `number`, `term`, `choice`, `sheet`; `init?(_: PropertyValueType)`, `.subject` → nil) says how a row edits a value. `rowPropertyOptions(forSubjectID:used:)` lists Properties whose editor is not `.sheet` (user, 2026-12-10); `used` is the Subject's Observations' property ids in the graph snapshot; capabilities all false. A chosen term Property calls `warmTerms(for:)`. | One per-type table | Filtering in the controller |
| D-14 | New term… is the term picker's `pinnedOption`: never filtered, always last, shown when nothing matches. Picking it calls `model.beginNewTerm()`, which sets `sheet = .newTerm(entry.beginNewTerm())`, the query as its label. The graph's one `.pvFormDialog` branches on `.newTerm`: title `newTermTitle`, confirm `newTermConfirm`, `isRunning` and `confirmDisabled` from the draft, body `EvidenceGraphNewTermForm`; `cancelSheet` sets `sheet = nil`; save runs `model.confirmNewTerm()` (D-15), handing the term to `entry.finishNewTerm(_:)`. | Working rule "No Property is made from the card; a term is" | A second sheet enum beside `EvidenceGraphSheet` |
| D-15 | `ObservationNewTermDraft` holds `propertyID`, `label`, `error`, `isSaving`, `isDirty`, `canConfirm`, and pure mutating `beginConfirm() -> String?` (trims, refuses empty, sets `isSaving`, clears `error`) and `fail(_:)`. Each host writes the draft back into its sheet case (an enum case's struct cannot publish from async), awaits `addTerm`, then writes the result, as `confirmCustomTerm()` does. The composer's `CustomTermDraft` keeps `applyToEdit`, holds one, and its dialog keeps its words until S19-16. | Working rule "One Observation entry model, not a copy" | A card-only draft |
| D-16 | `EvidenceAddPropertyAvailability` (`ready`, `needsCitation`, `unavailable`) replaces `canCite` on the card (Deletes). `needsCitation` (Artifact listed, Citation list loaded and empty) runs `model.locations.newCitationLocation()`; a list not loaded or failed reads `ready`, and a save refuses (D-9). The model keeps `canCite` for the palette, tools and notices; `EvidenceGraphDocument`'s `onChange(of: model.canCite)` follows the availability. | CD-7, AC-5.2, AC-5.3 | A second Bool beside `canCite` |
| D-17 | `namedActions(for:)` keeps only the names; it runs `model.performCardAction(subjectID:actionID:)` and goes to its result: nil after opening the row on a subject card, the composer location on a bridge. | One action table for pointer and VoiceOver | Branching in both |
| D-18 | `cardView(for:)` hands the view a `record` closure over `EvidenceCardLayoutStore`, called when built and when it adopts. After `items.update`, `pushItems` sets `items.live` from `entry.liveSubjectID` and `entry.liveView` (`height: nil`); `liveSubjectID` is nil once the draft reads closed, so a gone Subject ends live on the next push (AC-3.4). | One recording path, rest or live | `entry.place` recording from the controller |
| D-19 | Shadow: `fillRound` negates `shadow.y` in a flipped context. Colour: `renderImage` retags the empty bitmap with `window?.colorSpace ?? .sRGB` before `cacheDisplay`; `PaintKey` adds `colorSpace.cgColorSpace?.name`. | Follow-ups from S11-21 | — |
| D-20 | The step's control is the live row's only stop; disabled while saving, keys doing nothing. The error is spoken with `AccessibilityAnnouncement.post(_:priority: .high)`. | AC-2.7, AC-3.1 | — |

**Rules this plan bends.** The working rule "The selected Citation is UI state…" said "else its only Citation, else none"; the user changed it to the first listed (2026-12-10); the map and feature §2 already say so. STEP-1 updates `EvidenceGraphCitations`' doc.

## 6. Design

### Codebase fit

| New *(this PR adds)* | Kind | Closest existing | Why not reuse or extend it |
| --- | --- | --- | --- |
| `adoptLive(model:)`, `adopt(contentSize:)`, `didHostLive()` on `GraphCanvasItemView` | funcs | `GraphCanvasItemLayer.leave(_:)`'s rebuild | Defaults keep other items as is |
| `GraphCanvasPickerView.pinnedOption: PVComboBoxOption?` | property | `options` | Content-agnostic (kit README, Reuse contract); S19-15 reuses it |
| `GraphCanvasInputStyle` (`.boxed`, today's; `.flat`: no box or ring, a 1 pt underline), on `GraphCanvasInputLayout` and `GraphCanvasInputView` | enum | the input's `chrome` and `ring` | The host draws the focus mark |
| `GraphCanvasPickerListStyle`, on `GraphCanvasPickerView` and `GraphCanvasPickerListView` | struct: fill, edge colour, inset, open top edge, highlight bar; `.standard` is today's | the list's fixed `PVColor`s | Colours come from the host |
| `GraphCanvasMessagePanel` *(new)*, `Kit/GraphCanvasMessagePanel.swift` | view in a `PVPopupWindowHost`, anchored under a view; `message: String?` (nil hides), a style like the list's | the picker's floating list | Floats so the row keeps its height |
| `ObservationValueEditor` *(new)*, `ObservationEntry/ObservationValueEditor.swift` | enum | `ObservationVocabulary.isOffered(valueType:capabilities:)` | That says what is authorable; this, how a row edits it |
| `ObservationVocabulary.rowPropertyOptions(forSubjectID:used:)` | func | `propertyOptions(forSubjectID:capabilities:used:)` | Calls it, then filters by editor |
| `ObservationRowValues.valueDiffers(from:)`, `trimmedValue()` | funcs | `ObservationValueInput.isComplete` (trims) | S19-10 reuses both |
| `ObservationNewTermDraft` *(new)*, `ObservationEntry/ObservationNewTermDraft.swift` | struct | `CitationComposerModel.CustomTermDraft` | Its rules move here (D-15) |
| `EvidenceGraphSheet.newTerm(ObservationNewTermDraft)` | case | `.edit` | — |
| `EvidenceGraphNewTermForm` *(new)*, `EvidenceGraph/EvidenceGraphNewTermForm.swift` | view | `EvidenceGraphCreateForm` | One field |
| `EvidenceAddPropertyAvailability`, `EvidenceCanvasCard.swift` | enum | `canCite` | Replaces it on the card |
| `EvidenceCardAddSlot`, `EvidenceCardOpenRowLayout`, `EvidenceCardPartLayouts.swift` | enum, struct (`rect`, `title`, `field`, `errorIcon`) | `EvidenceCardAddRowLayout` | The Add slot's second shape |
| `EvidenceCardRowStep`, `EvidenceCardRowMove`, `EvidenceCardOpenRow` *(new)*, `EvidenceGraph/EvidenceCardOpenRow.swift` | enums; struct (`step`, `propertyLabel`, `editor`, `error`, `isSaving`) | `GraphCanvasPickerState` | The card's flow |
| `EvidenceCardEntryController` *(new)*, `EvidenceGraph/EvidenceCardEntryController.swift` | class | `GraphCanvasKitGalleryModel`, `CitationComposerModel+Authoring` | The gallery has no store |
| `EvidenceCardLiveRowView` *(new)*, `EvidenceGraph/EvidenceCardLiveRowView.swift` | `GraphCanvasLiveContentView` subclass | `GraphCanvasLiveContentView` | Holds the step's control |

Controller API: `open(subjectID:)`, `close()`, `choose(propertyID:)`, `chooseTerm(id:)`, `back()`, `submit() async`, `beginNewTerm(label:)`, `finishNewTerm(_:)`, `openRow(for:) -> EvidenceCardOpenRow?`, `liveSubjectID`, `liveView`, `draft`.

**Builds on.** S19-02's part layouts and `restacked`; canvas kit; S19-05's `ObservationEntryModel` and `ObservationRowValues`; S19-23's patch (inside `addObservations`); `PVInlineDraft`; `.pvUnsavedWork`; `PVFormDialog`.

**Deletes.** `EvidenceCardView`'s `let card`, `shape`, `layout` become `private(set) var`. The row's pencil (`EvidenceCardRowLayout.pencil` and its paint; the row stays the composer edit's click target until S19-10). The kind mark's badge on every card (`EvidenceCardHeaderLayout.badge`, the check and `circleDashed` paint in `paintHeader`) (user, 2026-12-10). `canCite` from `EvidenceCanvasCard.State` and the four card signatures under Current state (D-16). `namedActions`' own action mapping (D-17). The composer's own trim, empty guard and `customTermDialogIsDirty` body (D-15).

**Next adds.** S19-09: polarity toggle, a second value-step stop. S19-10: a row slot (`EvidenceCardRowSlot`, saved or open) in `stack`; the draft begins from a saved row (`ObservationRowValues(saved:)`). S19-11, S19-12: `ObservationValueEditor.sheet`'s sheets as `EvidenceGraphSheet` cases. S19-15: `.open` on the bridge, `entry.open`. S19-18: reads `EvidenceAddPropertyAvailability` in the card's focus model.

### Reach

| New path or state | Destination | Checked: resets on the new id · handles a missing referent · shows the state |
| --- | --- | --- |
| A live subject card's model changes | `GraphCanvasItemLayer.update` | D-2 |
| The open row's Subject deleted | the controller | D-5, D-18 (AC-3.4) |
| The chosen Property deleted on the Properties page | the controller | D-5: row closes |
| The chosen term deleted | the save | Store refuses; error shown (AC-3.2) |
| The selected Citation deleted, row open | the save | D-1; D-9 when none |
| The graph unmounts, row open | `.pvUnsavedWork` | AC-2.5; the model goes with the view |

### Scale

At the map's Scale (110 Subjects, about 5 Citations) a save writes one Observation, patches one card (S19-23), reloads one Citation list (≤ 5 rows). D-2 repaints one card per model change. `rowPropertyOptions` scans one type's bindings (tens) per keystroke.

### Edges

- **Assumptions.** The layer's "never rebuilt, leave returns to `builtContentSize`" holds through D-2 (T-3); `PVInlineDraft`'s "`saved` nil is gone" through D-5.
- **Neighbors.** Used Properties are offered after unused (AC-1.2). Only spaces is empty (AC-3.3). Integer " 042 " saves 42; "4.2" is refused. A yes-or-no is typed work only once picked, and a pick saves (D-8).
- **Removed inputs.** The shown Artifact's last Citation deleted: D-1 gives nil, Add property turns `needsCitation`, a save refuses (D-9).
- **Real data.** `ObservationValueEditor.init?` switches over every `PropertyValueType`, no default. The PR body lists the seeded Person, Event, Place and Organization Properties offered, from `core/database/subjectvocab`'s registry.
- **Untrusted size.** None — catalog lists only.

### Schema

None — no catalog change.

### Go core

None — no engine change.

### FFI

None — existing writes only.

### macOS

| Building block | Component | Home | Notes |
| --- | --- | --- | --- |
| Card at rest | Snowflake | `EvidenceCardView`, part layouts | Frames `cd-1a`, `cd-6`, `cd-7` |
| Open row chrome | Snowflake | `EvidenceCardView.paintOpenRow` *(new)* | D-3; `cd-2` – `cd-4` |
| Property picker | Canvas kit | `GraphCanvasPickerView` | `rowPropertyOptions` |
| Text and number | Canvas kit | `GraphCanvasInputView`, `.flat` | — |
| Error message | Canvas kit | `GraphCanvasMessagePanel` | Drawer style, danger colours |
| Term | Canvas kit | `GraphCanvasPickerView` + `pinnedOption`, the drawer style | D-14 |
| Yes or no | Canvas kit | `GraphCanvasPickerView` | D-8 |
| New term sheet | Recipe | `.pvFormDialog` with `PVField` + `PVInput` | `cd-5`; identifier prefix `evidenceGraph.newTerm` |

The bridge card's paint path stays as is. `EvidenceGraphRowMarksLegend` changes only to match CD-5. Accessibility: brief CD-A1.

### Strings

New, all `L10n.EvidenceGraph`, each with a catalog comment: `addPropertyNeedsCitation` (`evidenceGraph.subject.addPropertyNeedsCitation`) = "Add a Citation to add properties"; `evidenceGraph.row.*`: `rowPropertyPlaceholder` = "Property", `rowNoPropertyMatches` = "No property matches", `rowValuePlaceholder` = "Value", `rowNumberPlaceholder` = "Number", `rowTermPlaceholder` = "Term", `rowNewTerm` = "New term…", `rowSaving` = "Saving", `rowPropertyAccessibility(subject:)` = "Add property to %@", `rowUnsavedLabel(property:subject:)` = "%1$@ on %2$@"; `evidenceGraph.newTerm.*`: `newTermTitle(property:)` = "New term for %@", `newTermField` = "Term", `newTermConfirm` = "Add term". Changed: `addProperty`'s comment ("opens a row on the card"). Kept: `addPropertyUnavailable`; value and refusal messages, where `ObservationValueInput` and `ObservationEntryRefusal` read them.

## 7. Steps

**STEP-1 — Always a selected Citation**
Files: `EvidenceGraphCitations.swift`, `EvidenceGraphCitationsTests.swift`. Skill: `add-swift-test`.
Do: D-1, its doc comment, the three tests' expectations.
Check: `scripts/test.sh swift -only-testing:ProvenenciaTests/EvidenceGraphCitationsTests` passes.

**STEP-2 — Paint fixes**
Files: `PVPainter.swift`, `GraphCanvasItemView.swift`.
Do: D-19. Prove direction and colour with a throwaway capture, deleted before commit.
Check: build; the capture in the PR body.

**STEP-3 — A live item adopts a new model**
Files: `GraphCanvasItemView.swift`, `GraphCanvasItemLayer.swift`, `macos/App/Features/GraphCanvas/README.md` ("A live item"), `GraphCanvasLiveItemHostedTests.swift`. Skill: `add-swift-test`.
Do: D-2, D-3's `didHostLive`.
Check: T-3 passes.

**STEP-4 — The kit pieces from the board**
Files: `GraphCanvasPickerView.swift`, `GraphCanvasPickerListView.swift`, `macos/App/Features/GraphCanvas/Kit/README.md`, `GraphCanvasPickerHostedTests.swift`.
Do: D-14's `pinnedOption` (`refilter` appends it after the matches; spoken as a list row); D-7's `.submit`; `GraphCanvasInputStyle`, `GraphCanvasPickerListStyle`, `GraphCanvasMessagePanel`, each in the kit Gallery and README. Defaults keep current callers unchanged.
Check: T-4 passes.

**STEP-5 — The card from the board**
Files: `EvidenceSubjectCardLayout.swift`, `EvidenceBridgeCardLayout.swift`, `EvidenceCardPartLayouts.swift`, `EvidenceCardView.swift`, `EvidenceCanvasCard.swift`, `EvidenceSubjectCard.swift`, `EvidenceBridgeCard.swift`, `EvidenceGraphDocument.swift`, `EvidenceGraphRowMarksLegend.swift`, and the layout, footer, model and edge tests under Current state. Skill: `add-ui-component`.
Do: paint the board's card at rest (CD-1 – CD-7, CD-14 – CD-16) with the Board line's sizes and looks; keep the uncited look (dashed border, kind chip) in the new language; the pencil and badge Deletes; D-4; D-16.
Check: layout tests pass; the app shows `cd-1a` and `cd-6`.

**STEP-6 — The open row's state, layout and paint**
Files: `EvidenceCardOpenRow.swift` *(new)*, `EvidenceCardPartLayouts.swift`, `EvidenceSubjectCardLayout.swift`, `EvidenceCardView.swift`, `EvidenceCanvasCard.swift`, `EvidenceCardRowStepTests.swift` *(new)*.
Do: D-3, D-7, D-18's `record`. One private `EvidenceCardView.apply(card:)`, called by `init` and `adoptLive`, sets shape, layout, accessibility label, selected state, actions (from an `actions(for:)` closure `cardView(for:)` passes beside `record`) and likeness loads. `adoptLive` returns `true` for a subject card. Paint the open row per `cd-2` – `cd-4`, light and dark.
Check: T-5, T-6 pass; a throwaway hard-coded open row matches the frames, removed before commit.

**STEP-7 — Value editors and the shared term draft**
Files: `ObservationValueEditor.swift` *(new)*, `ObservationVocabulary.swift`, `ObservationRowValues.swift`, `ObservationNewTermDraft.swift` *(new)*, `CitationComposerModel.swift`, `CitationComposerView.swift`, `ObservationEntryModelTests.swift`, `ObservationNewTermDraftTests.swift` *(new)*, `CitationComposerModelTests.swift`.
Do: D-13, D-15; `valueDiffers` and `trimmedValue` (D-5, D-9).
Check: T-7, T-8, `CitationComposerModelTests` pass.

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
Do: Strings; each state's spoken text (CD-A1).
Check: `scripts/lint.sh` prints `lint: PASS`.

**STEP-13 — Docs**
Files: `completed.md`, `deployment-plan.md` (map row), this plan (status), `docs/macos-client-patterns.md` (the unsaved-work paragraph names the card's open row), the canvas kit README.
Do: per the Definition of done.
Check: `python3 scripts/check-plan-docs.py` on changed docs reports no errors.

Commits: one per behavior. The subject is one full imperative sentence that says what changed for the researcher, ending in a period, like the rest of `git log` ("Restore list scroll after the sort is applied."). No WIP commits.

## 8. Tests

| ID | Layer | File · test | Case: input → expected | Covers |
| --- | --- | --- | --- | --- |
| T-1 | Swift | `EvidenceGraphCitationsTests` `resolvedIDFollowsTheRule` | nil, [a, b] → a; "x", [a, b] → a; nil, [] → nil; "b", nil → "b" | AC-5.1, D-1 |
| T-2 | Swift | `EvidenceGraphCitationsTests` `selectionIsKeptPerArtifactAcrossModels`, `aSessionWriteReachesAMountedControl` | First listed where nil was | AC-5.1 |
| T-3 | Swift | `GraphCanvasLiveItemHostedTests` `adoptingViewRepaintsAndKeepsFocus`, `adoptedSizeGrowsAndShrinks`, `leavingAfterAdoptKeepsTheNewSize`, `nonAdoptingViewIsHeld` *(new)* | Field first responder, push a changed model → same view, new model, still first responder; taller then shorter → content follows; leave → no rebuild, adopted size kept; default view → held until live ends | D-2 |
| T-4 | Swift | `GraphCanvasPickerHostedTests` `pinnedOptionIsLastAndNeverFiltered`, `returnWithNoPickReportsSubmit`; `GraphCanvasMessagePanelHostedTests` `panelFollowsItsAnchor` *(new)*; `GraphCanvasInputTests` `flatStyleHasNoRing` *(new)* | Options [Farmer, Cooper], pinned "New term…", "zz" → only the pinned row, Return picks it; list closed, Return → `.submit`; panel message → under its anchor, nil → hidden; `.flat` → no ring, text spans the width | D-14, D-7, D-3 |
| T-5 | Swift | `EvidenceCardPartLayoutTests` `openRowTakesAddPropertysPlace` *(new)*; `EvidenceBridgeCardLayoutTests` `openSlotTakesTheAddPlace` *(new)* | 2 rows + `.open` → open row at the Add row's origin, no Add row, footer below; bridge likewise | D-4, CD-2 |
| T-6 | Swift | `EvidenceCardRowStepTests` `moves` *(new)* | property: `.cancel` → close; `.submit` → forward with a kept Property, else none. value: `.cancel` → back; `.submit` → save with a value, else none | D-7, AC-2.1, AC-2.2 |
| T-7 | Swift | `ObservationEntryModelTests` `rowEditorsAndOptions` *(new)* | text, integer, term, boolean → text, number, term, choice; name, date, depiction → sheet; subject → nil; `rowPropertyOptions` omits Name, Birth date, Likeness | D-13, AC-1.2 |
| T-8 | Swift | `ObservationNewTermDraftTests` `confirmRules` *(new)* | "  " → cannot confirm, `beginConfirm` nil; " Cooper " → "Cooper", `isSaving` true, `canConfirm` false; `fail` → error set, label kept, not saving | D-15, AC-4.4 |
| T-9 | Swift | `EvidenceCardEntryControllerTests` `savesOnTheSelectedCitationAndOpensAFreshRow` *(new)* | Occupation, Farmer → FakeStore wrote one draft on the selected Citation; fresh draft, property step; selection changed before submit → the new Citation | AC-1.4, AC-1.9, D-9, D-10 |
| T-10 | Swift | same, `valueKinds` *(new)* | "42" → 42; "  Hale farm " → "Hale farm"; pick Yes → true; pick No → false | AC-1.5, AC-1.6, AC-1.7 |
| T-11 | Swift | same, `refusalsKeepTheRow` *(new)* | "forty" → no write, `.invalidInteger`'s message, text kept; FakeStore throws → error, value kept, retry saves; no Citation → `addPropertyNeedsCitation`, no write | AC-3.1, AC-3.2, D-9 |
| T-12 | Swift | same, `propertyAloneIsNotDirty` *(new)* | Property chosen → not dirty, open; term or yes-or-no query, no pick → not dirty; value typed → dirty; empty text Return → no write | AC-2.6, AC-3.3, D-5 |
| T-13 | Swift | same, `goneSubjectOrPropertyClosesTheRow` *(new)* | Subject gone from snapshot → `liveSubjectID` nil; Property gone from vocabulary → closed | AC-3.4, D-5, D-18 |
| T-14 | Swift | same, `selectionClosesTheRow` *(new)* | Select another id, deselect, marquee, arm a tool → closed; select the open id → open; close mid-save → closed after it, no fresh row | AC-2.4, D-12 |
| T-15 | Swift | `EvidenceCardLiveRowHostedTests` `keyFlow` *(new)* | Hosted: "occ", Return, "Farm", Return → one write, fresh picker first responder; Tab stays; "occ", Escape → query cleared, Escape → closed; Residence, "Hale", Escape, Return → value step, empty; New term… confirmed, Return → saved; after a save the card's accessibility label names the saved row; boolean Property, "y", Return → Yes saved; Return, nothing highlighted → no write | AC-1.1, AC-1.2, AC-1.3, AC-1.4, AC-2.1, AC-2.2, AC-2.3, AC-2.7, AC-1.7, AC-4.2 |
| T-16 | Swift | `EvidenceCardEntryControllerTests` `newTermIsChosen` *(new)* | "Cooper", New term… → `sheet` is `.newTerm` with "Cooper"; confirm → `createPropertyTerm` called, row's term is the new id; cancel → no term | AC-4.1, AC-4.2, AC-4.3 |
| T-17 | Swift | same, `unsavedEntryNamesTheRow` *(new)* | Value typed → `.dirty`, label "Residence on John Hale"; discard closes | AC-2.5 |

Must stay green: all of `scripts/gate.sh`. Likeliest to break: layout tests, `EvidenceGraphCitationsTests`, `GraphCanvasLiveItemHostedTests`, `CitationComposerModelTests`.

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

1. Cards match the board (`cd-1a`, `cd-1b`, `cd-6`, `cd-7`); shadows fall below; no row pencil or kind-mark badge; a card with no Observations keeps the dashed border and chip, in the new look.
2. Bar 3: AC-1.1 – AC-1.4 by keyboard; the graph does not reload. Then AC-1.6, AC-1.7 (Can read made first on the Properties page), AC-2.2, AC-2.3, AC-2.4, AC-3.3.
3. AC-1.8 on each save.
4. AC-3.1: Age "forty"; VoiceOver speaks the error.
5. Occupation, "Cooper", New term…: AC-4.4, AC-4.2, AC-4.3.
6. AC-2.5 through Back.
7. AC-5.2; AC-5.3.
8. AC-5.1.

## 11. Risks and stop conditions

| Risk | Mitigation |
| --- | --- |
| The field editor loses first responder on repaint | T-3; D-2 keeps the view object |
| Live layout and painted card disagree after a save | D-18 |

**Stop and report if:**

- The live card's 56 pt open row cannot hold the kit control at the board's size.
- `adoptLive` cannot keep first responder across a repaint (T-3 fails with the view kept).
- `ObservationEntryModel.addObservations` no longer applies `.wroteEvidenceGraph`.
- A board frame and an AC disagree.

## 12. Open questions

None.

## 13. PR

**Title:** S19-08 — Add property on the card
**Body:** objective in one sentence; what shipped against each US; AC evidence; deviations from the plan; manual check; `Plan: docs/deployment-plan/spike-19/prs/S19-08-add-property-on-card.md`.
