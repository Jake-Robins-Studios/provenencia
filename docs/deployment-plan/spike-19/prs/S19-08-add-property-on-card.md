# S19-08 — Add property on the card

**Status:** Blocked — on board S19-D3
**Spike / slice:** Spike 19 · Slice 3 — Entry on the cards
**Map row:** [`../deployment-plan.md`](../deployment-plan.md#pr-map)
**Brief:** [S19-D3](../design/S19-D3-card.md), board not drawn yet. This PR ships CD-1 – CD-17 and CD-W1
**Board:** — (recorded on the brief's **Board** line when agreed: the Evidence graph board, canvas "Evidence graph canvas", section "Spike 19 · S19-D3")
**Depends on:** S19-02 ([#1196](https://github.com/Jake-Robins-Studios/provenencia/pull/1196)), S19-04 ([#1205](https://github.com/Jake-Robins-Studios/provenencia/pull/1205)), S19-05 ([#1210](https://github.com/Jake-Robins-Studios/provenencia/pull/1210)), S19-06 ([#1223](https://github.com/Jake-Robins-Studios/provenencia/pull/1223)), S19-23 ([#1215](https://github.com/Jake-Robins-Studios/provenencia/pull/1215)), all landed; S19-D3 (board)
**Blocks:** S19-09, S19-10, S19-11, S19-12, S19-13, S19-15, S19-18
**Branch:** `s19-08-add-property-on-card`
**Version bump:** minor — a researcher types Observations on the cards, a new workflow ([`docs/versioning.md`](../../../versioning.md))
**Skills to load:** [`add-ui-component`](../../../../.agents/skills/add-ui-component/SKILL.md), [`add-swift-test`](../../../../.agents/skills/add-swift-test/SKILL.md), [`add-localized-string`](../../../../.agents/skills/add-localized-string/SKILL.md)
**Rules that bind:** `.cursor/rules/macos-client.mdc`, `.cursor/rules/swift-tests.mdc`, `.cursor/rules/design-system-layers.mdc`, `.cursor/rules/macos-l10n.mdc`
**Context:** [feature §3, §3a, §8](../evidence-entry-on-cards.md#3-entry-on-the-subject-card); [canvas kit README](../../../../macos/App/Features/GraphCanvas/Kit/README.md); [GraphCanvas README](../../../../macos/App/Features/GraphCanvas/README.md#a-live-item); [unsaved-work rules](../../../macos-client-patterns.md#workspace-session--place-registry-spike-4); working rules "The selected Citation is UI state…", "The open row's draft is a `PVInlineDraft`", "The row's key flow…", "The canvas form is hand-built AppKit…", "Refactor before building", "An Observation write patches its graph…", "The canvas controls are bespoke…", "No Property is made from the card; a term is", "The canvas picker's list floats…"
**Planned:** 2026-12-10 against `main` @ `1af1acf`
**Review:** [`S19-08-add-property-on-card.review.md`](S19-08-add-property-on-card.review.md) — — (not reviewed yet). Over the size limit (13 steps, about 5,500 words) with the user's agreement to keep one PR (2026-12-10)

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

A researcher types Observations straight into a Subject card: Add property, type "occ", Enter on Occupation, type "Farmer", Enter. The row saves onto the Citation selected in the Citations control and a fresh Add property row opens on the same card. The card is redrawn from S19-D3, with shadows that fall downward and the same colours at rest and live. Text, whole number, term and yes-or-no values are typed in the row; a term's list ends with New term…, which adds a term from a small sheet.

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
| AC-1.7 | Can read, Space, Return | Saved as yes; Return with the switch off saves no |
| AC-1.8 | After AC-1.4 | `CIT-7K2QM`'s Observation count in the Citations control reads one more |
| AC-1.9 | Select `CIT-9PW4D` in the control while the row is open, then Return on a value | The Observation is written on `CIT-9PW4D` |

**US-2.** As a researcher, I back out or abandon a row without ceremony.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-2.1 | Value step, "Far" typed, Escape | Property step, the picker filled with "Occupation", the list closed; Return picks Occupation again with an empty value |
| AC-2.2 | Property step, nothing typed, Escape | The row closes; the card shows Add property |
| AC-2.3 | Property step, "occ" typed, Escape | The query clears and the list closes; a second Escape closes the row |
| AC-2.4 | Any step, click empty canvas or another card | The row closes; what was typed is gone; no question |
| AC-2.5 | Value "Far" typed, click Promote all, Back, a sidebar item or the composer's Open | "Discard changes?" names "Occupation on John Hale"; Keep editing returns to the row with the cursor in its field; Discard leaves |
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
| The card from S19-D3 at rest (CD-1 – CD-7, CD-14 – CD-16, CD-W1) | STEP-4 |
| The open row's state and layout (CD-8 – CD-11, CD-13) | STEP-5, STEP-6 |
| The card offers only Properties typed in the row | STEP-7 |
| The entry controller: draft, key flow, save, fresh row, errors | STEP-8 |
| The live row on the canvas; Add property opens it | STEP-9 |
| New term… and its sheet (CD-12) | STEP-10 |
| The open row joins the unsaved-work check | STEP-11 |
| VoiceOver for every row state (brief § 4.9) | STEP-12 |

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
| Add property | `EvidenceGraphModel+CardActions.swift` `performCardAction(subjectID:actionID:)`, `EvidenceGraphLocations.composerLocation(for:)` | `addPropertyActionID` opens the composer's `addProperty` entry, for subject and bridge cards alike; nil Citation opens a blank new Citation |
| Card state | `EvidenceCanvasCard.swift` `EvidenceCanvasCard.State`, `EvidenceCanvasCardContent.namedActions(for:)` | `canCite` is "the graph links an Artifact"; nothing knows the shown Artifact has no Citations; the VoiceOver Add property action opens the composer |
| Card layout | `EvidenceSubjectCardLayout.swift` `EvidenceSubjectCardLayout`, `restacked(rows:add:)` (no caller); `EvidenceCardPartLayouts.swift` | Today's look; no open-row part |
| Paint | `EvidenceCardView.swift` `paintSubject`, `paintAdd`, `paintFooter`, `cardShadow` | Today's look; `card`, `shape`, `layout` are `let` |
| Shadow | `macos/App/DesignSystem/Components/Painter/PVPainter.swift` `fillRound(_:radius:_:shadow:)` | Passes `shadow.y` to `NSShadow.shadowOffset` as is; in the flipped canvas it casts upward |
| Cached image | `macos/App/Features/GraphCanvas/GraphCanvasItemView.swift` `renderImage(scale:)`, `updateLayer()` `PaintKey` | Bitmap is untagged `.deviceRGB`; the key holds size and appearance only |
| Live item | `macos/App/Features/GraphCanvas/GraphCanvasItemLayer.swift` `update(_:)`, `applyLive(replacing:)`, `leave(_:)` | A live item's view is never rebuilt; a pushed model is held until live ends, so a live card cannot show a saved row or a taller open row |
| Document | `EvidenceGraphDocument.swift` `EvidenceGraphDocumentBody.pushItems(_:)`, `wirePointer()`, `cards` | Pushes cards and records layouts through `EvidenceCanvasCardContent.cardView(for:)` at build only; `onDeselect` clears selection |
| Entry model | `macos/App/Features/Catalog/ObservationEntry/ObservationEntryModel.swift` `addObservations(_:citationID:)`, `addTerm(propertyID:label:)`; `ObservationVocabulary.propertyOptions(forSubjectID:capabilities:used:)`; `ObservationRowValues`; `ObservationValueInput` | Hosted by the composer only (`CitationComposerContext.observationEntry`); `addObservations` already applies `.wroteEvidenceGraph`; nothing says which value types a row can take |
| Draft | `macos/App/DesignSystem/Components/InlineEdit/PVInlineDraft.swift` | `saved` nil reads as closed; `unsavedEntry(label:)` |
| Term sheet | `CitationComposerView.swift` (`.pvFormDialog`, lines 100–118), `CitationComposerModel.CustomTermDraft`, `confirmCustomTerm()` | The composer's own sheet; not reusable as a view |
| Count | `CatalogQueryRegistry.swift` `.citationsByArtifact`; `core/database/effects/registry.go` `"observations"` reads `ReadCitations` | An Observation write reloads the shown Artifact's Citation list, so the count follows with no change |
| Tests | `macos/ProvenenciaTests/EvidenceGraphCitationsTests.swift` (`resolvedIDFollowsTheRule`, `aSessionWriteReachesAMountedControl`, `selectionIsKeptPerArtifactAcrossModels`), `EvidenceCardPartLayoutTests.swift`, `EvidenceCardLayoutTests.swift`, `GraphCanvasLiveItemHostedTests.swift`, `GraphCanvasPickerHostedTests.swift`, `ObservationEntryModelTests.swift` | Pin today's rule and layouts |

**Precedent.** The live item: `GraphCanvasKitGalleryModel` in `macos/App/Features/GraphCanvas/Kit/Gallery/GraphCanvasKitGalleryCanvas.swift` (S19-03, #1200): `refresh()` pushes items, then sets `items.live`, then publishes hit targets; copy that order. The save: `CitationComposerModel+Authoring.swift` `addObservation(_:)` through `observationEntry.addObservations`. The draft: `SourceIdentitySection.swift` (a `PVInlineDraft` in a section model, `.kept(error:)` with the error's message). The term sheet: the composer's `.pvFormDialog` above.

## 5. Decisions

| ID | Decision | Why | Rejected |
| --- | --- | --- | --- |
| D-1 | `resolvedID` returns the remembered Citation when listed, else the first listed, else nil (user, 2026-12-10). | No unselected state while Citations exist | — |
| D-2 | A live item's view takes a new model in place: `GraphCanvasItemLayer.update` offers a changed model to `GraphCanvasItemView.adoptLive(model:)`; `true` repaints in place, keeping the live content and first responder; `false` holds it as today. | A save and a step change must repaint the live card; the layer owns item views | Leave and re-enter live per change — loses focus and breaks the kit's contract |
| D-3 | The open row is card content: `EvidenceCanvasCard.State.openRow` carries what the painter draws (title, error, saving); the live content holds only the kit control, framed at the layout's field rect. | Painted and live read one layout (feature §8) | The live view painting the row's chrome — two painters for one row |
| D-4 | The open row takes Add property's place in the stack; the card shows no Add property row while live. | CD-9 | — |
| D-5 | The draft is `PVInlineDraft<ObservationRowValues>` whose `saved` is the empty row for the open Subject (`ObservationRowValues(subjectID:)`) while that Subject is on the graph, else nil; `differs` compares `valueFields` only, text trimmed. | A property alone is not typed work (AC-2.6); a gone card closes the draft (AC-3.4) | Comparing the Property too — asks on leave with nothing typed |
| D-6 | `EvidenceCardEntryController` owns the open row: the draft, the step, the row's sheet and the live controls. `EvidenceGraphModel` holds it as `entry`, built with its own `ObservationEntryModel`. It never builds a location: New Citation goes through the model. | The card controller is the one store-talking piece (feature §8) | Putting the row in `EvidenceGraphModel` — the model is being split by concern (S19-01) |
| D-7 | The step is `EvidenceCardRowStep` (property, value) with a pure `move(for: GraphCanvasControlCommand, queryIsEmpty:)`. Saving and the error are the draft's. | Working rule "The open row's draft…" | — |
| D-8 | Return on a term in the list picks it and saves at once; Return on a text, number or yes-or-no field saves. Space flips the switch. | One Enter per value (feature §3) | Pick, then a second Return |
| D-9 | A save cites `citations.selectedCitationID` read when Return is pressed; with none it writes nothing and the row's error is `addPropertyNeedsCitation`. | AC-1.9 | Fixing the Citation when the row opens |
| D-10 | After a save the controller begins a fresh draft on the same Subject in the property step; the saved row appears through S19-23's patch and D-2. | AC-1.4 | — |
| D-11 | Escape in the value step returns to the property step with the Property kept: the picker shows the Property's label as its text, list closed. | AC-2.1 | — |
| D-12 | The row closes on the pointer's `onDeselect` and on `onSelect` of another id; a press on the live card's own painted parts keeps it open. | Click-off discards (working rule) | — |
| D-13 | The card offers a Property when `ObservationValueEntry(valueType:)` is `.typedInRow` (text, integer, term, boolean). | User, 2026-12-10: name, date and picture wait for S19-11 and S19-12; they add `.sheet` handling | Filtering in the controller — S19-11 needs the same rule |
| D-14 | New term… is the term list's last option, never filtered out. Picking it opens `EvidenceCardEntrySheet.newTerm`, presented by `EvidenceGraphContent` with `.pvFormDialog`; Add term calls `ObservationEntryModel.addTerm` and sets the row's term. | Working rule "No Property is made from the card; a term is"; the row owns its sheets (S19-11 and S19-12 add cases) | A case on `EvidenceGraphSheet` — that enum is the card forms' |
| D-15 | Add property is one target in three states: ready (a Citation selected) opens the row; `addPropertyNeedsCitation` (shown Artifact lists none) runs `model.newCitationLocation()`; unavailable (no Artifact) has no target. `State` gains `hasCitation`. | CD-7, AC-5.2 | — |
| D-16 | The live card's layout is recorded by `EvidenceGraphDocumentBody.pushItems` through `entry.place(card:items:layouts:)`, which sets `items.live` with the layout's height and frames the controls. | Edges and hits follow the recorded layout | Recording from the view — the view does not know the store |
| D-17 | Shadow: `fillRound` negates `shadow.y` when the current context is flipped. Colour: `renderImage` retags the empty bitmap with `window?.colorSpace ?? .sRGB` before `cacheDisplay`, and `PaintKey` adds the colour space's name. | Follow-ups from S11-21 | — |
| D-18 | The row's error is spoken with `AccessibilityAnnouncement.post(_:priority: .high)` when it is set. | AppKit canvas, no SwiftUI view to announce | — |

**Rules this plan bends.** The working rule "The selected Citation is UI state…" says "else its only Citation, else none"; the user changed it to the first listed (2026-12-10). The map's rule, feature §2 and `EvidenceGraphCitations`' doc are updated in this plan's own PR (the map) and STEP-1 (the code doc).

## 6. Design

### Codebase fit

| New *(this PR adds)* | Kind | Closest existing | Why not reuse or extend it |
| --- | --- | --- | --- |
| `GraphCanvasItemView.adoptLive(model:) -> Bool` *(new)* | func | `GraphCanvasItemLayer.leave(_:)`'s rebuild | Extends the layer's live path; default `false` keeps every other item as today |
| `ObservationValueEntry` *(new)*, `ObservationValueInput.swift` | enum `.typedInRow`, `.sheet`; `init(valueType: String)` | `ObservationVocabulary.isOffered(valueType:capabilities:)` | That rule says what can be authored at all; this says where |
| `EvidenceCardRowStep` *(new)*, `EvidenceGraph/EvidenceCardOpenRow.swift` | enum + pure `move` | `GraphCanvasPickerState` | The kit is content-agnostic; the row's flow is the card's |
| `EvidenceCardOpenRow` *(new)*, same file | struct: `step`, `propertyLabel: String?`, `valueType: PropertyValueType?`, `error: String?`, `isSaving` | `EvidenceCardRowLayout` | Paint input for the row, not geometry |
| `EvidenceCardOpenRowLayout` *(new)*, `EvidenceCardPartLayouts.swift` | struct: `rect`, `title`, `field`, `errorIcon`, `errorText` | `EvidenceCardRowLayout`, `EvidenceCardAddRowLayout` | A third part; the stack places it as it places the others |
| `EvidenceCardEntryController` *(new)*, `EvidenceGraph/EvidenceCardEntryController.swift` | `@MainActor @Observable` class | `GraphCanvasKitGalleryModel`, `CitationComposerModel+Authoring` | The card's controller (feature §8); the gallery has no store |
| `EvidenceCardLiveRowView` *(new)*, `EvidenceGraph/EvidenceCardLiveRowView.swift` | `GraphCanvasLiveContentView` subclass | `GraphCanvasLiveContentView` | Holds the one control for the step; the kit view holds none |
| `EvidenceCardEntrySheet` *(new)*, `EvidenceCardNewTermDraft` *(new)*, in the controller's file | enum `.newTerm(EvidenceCardNewTermDraft)`; struct `propertyID`, `propertyLabel`, `label` | `CitationComposerModel.CustomTermDraft` | The composer's goes in S19-16 |
| `EvidenceCanvasCard.State.openRow`, `.hasCitation` *(new)* | fields | `State.canCite` | — |
| L10n keys *(new)*, see Strings | key | `L10n.EvidenceGraph` | Same namespace |
| `EvidenceCardEntryControllerTests.swift`, `EvidenceCardLiveRowHostedTests.swift` *(new)* | tests | `EvidenceGraphCitationsTests`, `GraphCanvasPickerHostedTests` | — |

**Builds on.** S19-02's part layouts and `restacked`; the canvas kit (`GraphCanvasPickerView`, `GraphCanvasInputView`, `GraphCanvasToggleView`, `GraphCanvasLiveContentView`); S19-05's `ObservationEntryModel` and `ObservationRowValues`; S19-23's patch (inside `addObservations`); `PVInlineDraft`; `.pvUnsavedWork`; `PVFormDialog`.

**Deletes.** `EvidenceCardView`'s `let card`, `shape`, `layout` become `private(set) var` (D-2). `EvidenceSubjectCardLayout.restacked(rows:add:)` is replaced by the open-row stack (D-4) if the board's layout leaves it unused; remove it then. The subject branch of `performCardAction`'s `addPropertyActionID` case and the subject card's VoiceOver Add property action stop calling `composerLocation(for:)`; bridges still call it.

**Next adds.** S19-09 adds the polarity toggle as a second stop in the value step. S19-10 begins the draft from a saved row (`ObservationRowValues(saved:)`). S19-11 and S19-12 route `.sheet` to new `EvidenceCardEntrySheet` cases. S19-15 makes a bridge's Add property call `entry.open`. S19-18 puts Add property in the card's focus model.

### Reach

| New path or state | Destination | Checked: resets on the new id · handles a missing referent · shows the state |
| --- | --- | --- |
| A live subject card whose model changes | `GraphCanvasItemLayer.update` | D-2; other items unaffected |
| An open row whose Subject is deleted | the controller | D-5: `saved` nil closes the draft; the controller ends live (AC-3.4) |
| A selected Citation deleted while the row is open | the save | D-1 picks the first listed; D-9 when none |
| The graph unmounts with a row open | `.pvUnsavedWork` | AC-2.5; the model goes with the view |

### Scale

At the map's Scale (110 Subjects, about 5 Citations): a save writes one Observation, patches one card (S19-23) and reloads one Artifact's Citation list (≤ 5 rows). D-2 repaints one card per model change. `propertyOptions` runs once per keystroke over one type's bindings (tens).

### Edges

- **Assumptions.** `GraphCanvasItemLayer` assumes a live view is never rebuilt; D-2 keeps the same view object, so that holds (T-3). `PVInlineDraft` assumes `saved` nil means gone (D-5).
- **Neighbors.** A Property already used is still offered, after unused ones (AC-1.2). A text of only spaces is empty (AC-3.3). The integer "042" saves 42; "4.2" is refused (`ObservationValueInput.apply`).
- **Removed inputs.** The shown Artifact's last Citation deleted: D-1 gives nil; Add property turns to `addPropertyNeedsCitation`; an open row's save refuses (D-9).
- **Real data.** Run `ObservationValueEntry` over the seeded Properties (`core/database/subjectvocab`): every Person, Event, Place and Organization Property with a text, integer, term or boolean value is offered; record the list in the PR.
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
| Property picker | Canvas kit | `GraphCanvasPickerView` | Options from D-13, labels the Property labels; empty line "No property matches" |
| Text and number | Canvas kit | `GraphCanvasInputView` | Placeholders "Value", "Number" |
| Term | Canvas kit | `GraphCanvasPickerView` | Options the Property's terms then New term… |
| Yes or no | Canvas kit | `GraphCanvasToggleView` | Accessibility label the Property's label |
| New term sheet | Recipe | `.pvFormDialog` with `PVField` + `PVInput` | `cd-5`; identifier prefix `evidenceGraph.newTerm` |

States: empty card ready; no Citations (`addPropertyNeedsCitation`); no Artifact (unavailable); saving; error. Accessibility: brief § 4.9.

### Strings

L10n keys *(new)*, all `L10n.EvidenceGraph`: `addPropertyNeedsCitation` = "Add a Citation to add properties"; `rowPropertyPlaceholder` = "Property"; `rowNoPropertyMatches` = "No property matches"; `rowValuePlaceholder` = "Value"; `rowNumberPlaceholder` = "Number"; `rowTermPlaceholder` = "Term"; `rowNewTerm` = "New term…"; `newTermTitle(property:)` = "New term for %@"; `newTermField` = "Term"; `newTermConfirm` = "Add term"; `rowSaving` = "Saving"; `rowUnsavedLabel(property:subject:)` = "%1$@ on %2$@". Changed: `addProperty`'s comment ("opens a row on the card"). Kept: `addPropertyUnavailable` (no Artifact). The integer error is `ObservationValueInput.message(for: .invalidInteger)`.

## 7. Steps

**STEP-1 — Always a selected Citation**
Files: `EvidenceGraphCitations.swift`, `EvidenceGraphCitationsTests.swift`. Skill: `add-swift-test`.
Do: D-1; its doc comment; update the three tests' expectations.
Check: `scripts/test.sh swift -only-testing:ProvenenciaTests/EvidenceGraphCitationsTests` passes.

**STEP-2 — Paint fixes**
Files: `PVPainter.swift`, `GraphCanvasItemView.swift`.
Do: D-17. Prove direction and colour with a throwaway capture on a P3 display; delete it before commit.
Check: build; the capture in the PR body.

**STEP-3 — A live item adopts a new model**
Files: `GraphCanvasItemView.swift`, `GraphCanvasItemLayer.swift`, `macos/App/Features/GraphCanvas/README.md` (the "A live item" paragraph and the table row), `GraphCanvasLiveItemHostedTests.swift`. Skill: `add-swift-test`.
Do: D-2. `update` calls `adoptLive` when the live item's model differs; on `true` it stores the model and resizes per `live.height`.
Check: T-3 passes.

**STEP-4 — The card from the board**
Files: `EvidenceSubjectCardLayout.swift`, `EvidenceCardPartLayouts.swift`, `EvidenceCardView.swift`, `EvidenceCanvasCard.swift`, `EvidenceSubjectCard.swift`, `EvidenceGraphDocument.swift`, `EvidenceGraphRowMarksLegend.swift`, `EvidenceCardPartLayoutTests.swift`, `EvidenceCardLayoutTests.swift`. Skill: `add-ui-component`.
Do: paint the board's card at rest (CD-1 – CD-7, CD-14 – CD-16) with the Board line's sizes; `State.hasCitation` from `citations.listedCitationsHandle` (unknown list → true); D-15's three Add property states. Update layout tests to the new geometry.
Check: the part layout tests pass; the app shows `cd-1a`.

**STEP-5 — The open row's state and layout**
Files: `EvidenceCardOpenRow.swift` *(new)*, `EvidenceCardPartLayouts.swift`, `EvidenceSubjectCardLayout.swift`, `EvidenceCardView.swift`, `EvidenceCanvasCard.swift`.
Do: D-3, D-4, D-7; `EvidenceCardView.adoptLive` rebuilds shape and layout from an `EvidenceCanvasCard` and returns `true` for a subject card.
Check: T-4, T-5 pass.

**STEP-6 — The open row's paint**
Files: `EvidenceCardView.swift`.
Do: paint the open row's title, error mark and message, and saving per `cd-2` – `cd-4`, in light and dark.
Check: the app with a hard-coded open row (removed before commit) matches the frames.

**STEP-7 — What the card offers**
Files: `ObservationValueInput.swift`, `ObservationEntryModelTests.swift`.
Do: D-13.
Check: T-6 passes.

**STEP-8 — The entry controller**
Files: `EvidenceCardEntryController.swift` *(new)*, `EvidenceGraphModel.swift`, `EvidenceCardEntryControllerTests.swift` *(new)*. Skill: `add-swift-test`.
Do: D-5 – D-11; `open(subjectID:)`, `close()`, `choose(propertyID:)`, `back()`, `submit() async`, `openRow(for:) -> EvidenceCardOpenRow?`. A failed `apply` keeps the draft with the message (`.kept(error:)`); a thrown write keeps it with `L10n.Errors.message(for:)`.
Check: T-7 – T-12 pass.

**STEP-9 — The live row on the canvas**
Files: `EvidenceCardLiveRowView.swift` *(new)*, `EvidenceCardEntryController.swift`, `EvidenceGraphDocument.swift`, `EvidenceGraphModel+CardActions.swift`, `EvidenceCanvasCard.swift`, `EvidenceCardLiveRowHostedTests.swift` *(new)*.
Do: D-12, D-16; the cards carry `openRow`; `performCardAction`'s `addPropertyActionID` opens the row for a subject card and keeps the composer for a bridge; the VoiceOver action does the same.
Check: T-13 passes; AC-1.1, AC-1.2, AC-1.3, AC-1.4 in the app.

**STEP-10 — New term**
Files: `EvidenceCardEntryController.swift`, `EvidenceGraphView.swift`.
Do: D-14.
Check: T-14 passes; AC-4.1, AC-4.2, AC-4.3, AC-4.4 in the app.

**STEP-11 — Unsaved work**
Files: `EvidenceGraphView.swift` (`EvidenceGraphContent`), `EvidenceCardEntryController.swift`.
Do: `.pvUnsavedWork(.asked(entry.draft.unsavedEntry(label:)))` with `rowUnsavedLabel`; `draft.showRequest` refocuses the field.
Check: T-15 passes; AC-2.5 in the app.

**STEP-12 — Strings and VoiceOver**
Files: `L10n.swift`, `Localizable.xcstrings`, `EvidenceCardLiveRowView.swift`, `EvidenceCardEntryController.swift`. Skill: `add-localized-string`.
Do: Strings; D-18; each state's label per brief § 4.9.
Check: `scripts/lint.sh` prints `lint: PASS`.

**STEP-13 — Docs**
Files: `completed.md`, `deployment-plan.md` (map row), this plan (status), `docs/macos-client-patterns.md` (the unsaved-work paragraph names the card's open row), the canvas kit README (the card composes the kit), `evidence-entry-on-cards.md` §2 (D-1).
Do: per the Definition of done.
Check: `python3 scripts/check-plan-docs.py` on the changed docs reports no errors.

Commits: one per behavior. The subject is one full imperative sentence that says what changed for the researcher, ending in a period, like the rest of `git log` ("Restore list scroll after the sort is applied."). No WIP commits.

## 8. Tests

| ID | Layer | File · test | Case: input → expected | Covers |
| --- | --- | --- | --- | --- |
| T-1 | Swift | `EvidenceGraphCitationsTests` `resolvedIDFollowsTheRule` | nil, [a, b] → a; "x", [a, b] → a; nil, [] → nil; "b", nil → "b" | AC-5.1, D-1 |
| T-2 | Swift | `EvidenceGraphCitationsTests` `selectionIsKeptPerArtifactAcrossModels`, `aSessionWriteReachesAMountedControl` | First listed where nil was | AC-5.1 |
| T-3 | Swift | `GraphCanvasLiveItemHostedTests` `adoptingViewRepaintsAndKeepsFocus` *(new)*, `nonAdoptingViewIsHeld` *(new)* | Live item, field first responder, push changed model → same view, new model painted, field still first responder; default view → held until live ends | D-2 |
| T-4 | Swift | `EvidenceCardPartLayoutTests` `openRowTakesAddPropertysPlace` *(new)* | Card with 2 rows + open row → open row at the Add row's origin, no Add row, footer under it; height grows by the open row minus the Add row | D-4, CD-2 |
| T-5 | Swift | `EvidenceCardPartLayoutTests` `openRowStepRule` *(new)* | property, Escape, empty → close; property, Escape, query → clear; value, Escape → back; value, Return → save | D-7, AC-2.1, AC-2.2, AC-2.3 |
| T-6 | Swift | `ObservationEntryModelTests` `valueEntrySplitsRowFromSheet` *(new)* | text, integer, term, boolean → typedInRow; name, date, depiction → sheet | D-13, AC-1.2 |
| T-7 | Swift | `EvidenceCardEntryControllerTests` `savesOnTheSelectedCitationAndOpensAFreshRow` *(new)* | Occupation, Farmer, submit → FakeStore wrote one draft on the selected Citation; draft begun again, property step | AC-1.4, AC-1.9, D-9, D-10 |
| T-8 | Swift | same, `valueKinds` *(new)* | "42" → 42; "  Hale farm " → "Hale farm"; switch on → true | AC-1.5, AC-1.6, AC-1.7 |
| T-9 | Swift | same, `badIntegerKeepsTheRow` *(new)* | "forty" → no write; error is `.invalidInteger`'s message; text kept | AC-3.1 |
| T-10 | Swift | same, `failedWriteKeepsTheRow` *(new)* | FakeStore throws → error set; value kept; retry saves | AC-3.2 |
| T-11 | Swift | same, `propertyAloneIsNotDirty` *(new)* | Property chosen → not dirty; value typed → dirty | AC-2.6, D-5 |
| T-12 | Swift | same, `goneSubjectClosesTheRow` *(new)*, `noCitationRefuses` *(new)* | Subject removed from the snapshot → closed; no Citation → error, no write | AC-3.4, D-9 |
| T-13 | Swift | `EvidenceCardLiveRowHostedTests` `keyFlow` *(new)* | Hosted: type "occ", Return, type "Farm", Return → one write, fresh picker is first responder; Tab stays; Escape steps | AC-1.1, AC-1.2, AC-1.3, AC-1.4, AC-2.1, AC-2.2, AC-2.3, AC-2.7 |
| T-14 | Swift | `EvidenceCardEntryControllerTests` `newTermIsChosen` *(new)* | New term "Cooper", confirm → `createPropertyTerm` called; row's term is the new id | AC-4.1, AC-4.2, AC-4.3 |
| T-15 | Swift | same, `unsavedEntryNamesTheRow` *(new)* | Value typed → entry `.dirty`, label "Occupation on John Hale"; discard closes | AC-2.5 |

Must stay green: everything `scripts/gate.sh` runs. Most likely to break: `EvidenceCardPartLayoutTests`, `EvidenceCardLayoutTests`, `EvidenceGraphCitationsTests`, `GraphCanvasLiveItemHostedTests`.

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
- [ ] Brief stays in spike-19/design/ (it gates later PRs); design/README.md notes S19-08 shipped
- [ ] Domain doc updated if a rule in docs/*.md changed: macos-client-patterns.md (unsaved work), GraphCanvas README (adoptLive)
- [ ] PR description: what shipped, AC evidence, deviations, manual check, the D-17 capture, the Edges Real-data list
```

## 10. Manual check

On the dogfood project's 110-Subject Source, at Regular and Wide, light and dark:

1. The cards match the board (`cd-1a`, `cd-1b`, `cd-6`, `cd-7`); shadows fall below the cards.
2. Bar 3: Add property → "occ" → Enter (the title reads Occupation, AC-1.3) → "Farmer" → Enter; the row saves and a fresh row opens. Residence "  Hale farm " saves trimmed (AC-1.6); Can read with Space saves Yes (AC-1.7). Escape steps back; Escape with a query clears it, a second closes the row (AC-2.2, AC-2.3); a click off closes and drops the text (AC-2.4); Return on an empty value writes nothing (AC-3.3). The graph does not reload.
3. The selected Citation's count in the Citations control rises by one per save (AC-1.8).
4. Age "forty" shows the error and VoiceOver speaks it.
5. Occupation → "Cooper" → New term…: Add term is off with Term blank (AC-4.4); Add term → the row reads Cooper, Return saves it (AC-4.2); Cancel leaves "Cooper" typed and nothing chosen (AC-4.3).
6. A value typed, then Back: "Discard changes?" names the row.
7. A Source with an Artifact and no Citations: Add property reads "Add a Citation to add properties" and runs New Citation (AC-5.2). A graph with no Artifact shows Add property unavailable and the No Artifact notice (AC-5.3).
8. A graph with two Citations and none remembered selects the first.

## 11. Risks and stop conditions

| Risk | Mitigation |
| --- | --- |
| The field editor loses first responder when the card repaints | T-3 holds it; D-2 keeps the view object |
| The live layout and the painted card disagree after a save | D-16: one recording path |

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
