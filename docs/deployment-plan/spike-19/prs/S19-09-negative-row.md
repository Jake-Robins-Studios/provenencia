# S19-09 — A negative row

**Status:** Landed in #1242 (2026-12-11)
**Spike / slice:** Spike 19 · Slice 3 — Entry on the cards
**Map row:** [`../deployment-plan.md`](../deployment-plan.md#pr-map)
**Brief:** [S19-D3](../design/S19-D3-card.md), board agreed 2026-12-10. Ships CD-18, CD-19 and CD-A2
**Board:** the Evidence graph board, https://claude.ai/artifact/VTZV29RdLdoNapYLDiEEZd, canvas "Evidence graph canvas", section "Spike 19 · S19-D3", frame `cd-8` ("Polarity — Negative"); the board's file "S19-D3 board decisions.md", line **Negative**. Frame `cd-8` in words: § 6 macOS
**Depends on:** S19-08 ([#1238](https://github.com/Jake-Robins-Studios/provenencia/pull/1238)), landed; S19-D3 (board)
**Blocks:** S19-16
**Branch:** `s19-09-negative-row`
**Version bump:** minor — a new action on the card: recording a negative Observation ([`docs/versioning.md`](../../../versioning.md))
**Skills to load:** [`add-ui-component`](../../../../.agents/skills/add-ui-component/SKILL.md), [`add-swift-test`](../../../../.agents/skills/add-swift-test/SKILL.md), [`add-localized-string`](../../../../.agents/skills/add-localized-string/SKILL.md)
**Rules that bind:** `.cursor/rules/macos-client.mdc`, `.cursor/rules/swift-tests.mdc`, `.cursor/rules/design-system-layers.mdc`, `.cursor/rules/macos-l10n.mdc`
**Context:** [feature §3](../evidence-entry-on-cards.md#the-rows-key-flow); [canvas kit README](../../../../macos/App/Features/GraphCanvas/Kit/README.md); [S19-08's plan](S19-08-add-property-on-card.md) (its **Landed** note); working rules "The row's key flow…", "The canvas form is hand-built AppKit…", "The canvas controls are bespoke where the card needs them", "One brief covers the whole card"
**Planned:** 2026-12-11 against `main` @ `6f23428`
**Landed:** `main` was 0.79.1, so the bump is 0.79.1 to 0.80.0. `GraphCanvasCheckboxStyle.standard` is a computed `static var` (`NSFont` is not `Sendable`, and a stored static warns). `EvidenceCardEntryController.offersNegative` reads `draft.opened`, so typing does not re-run what draws from `liveOpenRow`. The live row adds or removes the checkbox when the card's layout slot arrives (`syncCheckbox`), since the layout follows the step after the control is built. The gallery's Checkbox section has a fourth, focused checkbox. T-6 chooses Role with `controller.choose` as the other hosted tests do, not by binding it to the Person. User round 1 (2026-12-11), by the user's decision that the open row is a form: Return submits from any field (the property, the value, Negative), and a Return on a highlighted term or yes or no takes it and then saves; Tab and Shift-Tab move property, value, Negative and never save, and Tab on a highlighted term fills the field and moves on; a click on a list row only fills. The value step's property is a Tab stop and stays editable (another Property keeps a typed text or number of the same editor kind, else clears; Negative resets). It supersedes AC-1.3 to AC-1.7's key steps as edited above, S19-08's "a pick saves" (`chooseTerm` and `chooseBoolean` no longer save) and the kit README's "does not share … Tab picking". The property field is a kit picker in a new `.label` input style (bare text on the name line, the kit's ring, no underline) over the card's name line; it shows the name as typed in the row-label font, not upper-cased and not letter-spaced as the card paints a saved row's, and the card no longer paints the title in the value step. `GraphCanvasInputTextField` opts out of the system AutoFill panel and text correction (the empty panel on first focus after launch).
**Review:** [`S19-09-negative-row.review.md`](S19-09-negative-row.review.md) — Fits with changes, Ready with changes, 2 rounds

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

A researcher records on the card that the record says something is not so: a miniature "Negative" checkbox on the open row's name line saves the row as a negative Observation. A saved negative row reads "NOT Miner", the word in a bordered pill, negative by more than colour (S19-D3 `cd-8`). The canvas kit's switch, which nothing uses, becomes this checkbox (user, 2026-12-11).

**Why now.** Dogfood bar 5's second half; S19-16 removes the composer's authoring, the only place a negative is entered today.

**What stays.** The composer's Negative until S19-16. A yes-or-no row has none (Go: a boolean is not negatable). Promote and the Conclusion pages already read negatives ("not Miner").

## 2. User stories

**US-1.** As a researcher, I mark a row negative while I type it, so the card records what the record denies.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-1.1 | John Hale, Add property, Occupation (text), Return | Value step; "NEGATIVE" checkbox at the right of the name line, unchecked; row still 56 pt |
| AC-1.2 | Property step | No checkbox |
| AC-1.3 | "Miner" typed, click Negative, Return | The click checks it and the value field keeps the cursor; Return writes one Observation (Occupation = Miner, polarity negative); fresh row, property step |
| AC-1.4 | "Miner" typed, Tab | Negative has focus, its ring shows, with Keyboard navigation off or on (user, 2026-12-11); Space checks it; Return saves negative; Tab instead goes to the property field, and the next Tab to the value field, "Miner" kept (user round 1, 2026-12-11) |
| AC-1.5 | Negative focused, Escape | Property step, Property kept, as Escape in the value field does |
| AC-1.6 | A term Property, Negative checked, "Farm", Return on Farmer | Saved as negative Farmer (Return on the highlighted Farmer takes it and saves; Tab takes it and moves to Negative; a click on it only fills, user round 1, 2026-12-11) |
| AC-1.7 | Can read (boolean) value step | No checkbox; Tab goes to the property field and back (user round 1, 2026-12-11) |
| AC-1.8 | After AC-1.3's save | The fresh row's next value step shows Negative unchecked |
| AC-1.9 | Negative checked, Escape to the property step, Return on the same Property | Negative still checked. Picking another Property instead → unchecked |
| AC-1.10 | Negative checked, value empty | Return on Negative does nothing; leaving the graph asks nothing |
| AC-1.11 | Return on a checked Negative | While "Saving" shows, the checkbox is hidden and the value field has the cursor |
| AC-1.12 | A save fails with Negative checked | The error shows; Negative is still checked |

**US-2.** As a researcher, a negative saved row reads as negative without colour.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-2.1 | The card after AC-1.3 | Row "OCCUPATION" over a bordered "NOT" pill, then "Miner" in the positive row's font and colour |
| AC-2.2 | VoiceOver on that row | "Occupation, Negated, Miner" (CD-A2) |
| AC-2.3 | VoiceOver on the checkbox | "Negative, checkbox, not checked", then "checked" after Space; help "The record says this is not so" |
| AC-2.4 | Promote John Hale; open the Person | The Occupation field's provenance reads "not Miner" (existing) |

## 3. Scope

| In | Covered by |
| --- | --- |
| The kit's switch becomes a checkbox that always takes Tab (user, 2026-12-11) | STEP-1 |
| The negative saved row's pill (CD-19, CD-A2) | STEP-2, AC-2.1, AC-2.2 |
| The open row's Negative slot | STEP-3 |
| The controller's polarity | STEP-4, AC-1.3, AC-1.8 – AC-1.10, AC-1.12 |
| Strings | STEP-5 |
| The checkbox on the live row (CD-18, CD-A2) | STEP-6, AC-1.1 – AC-1.7, AC-1.11, AC-2.3 |

| Out | Home |
| --- | --- |
| Editing a saved row, its polarity included (CD-20) | S19-10 |
| Negative on a bridge's open row (CD-24) | S19-15 |
| Removing the composer's Negative checkbox and its strings | S19-16 |
| Conflict marks beyond the pill | not planned (map: "Not this PR") |
| The cards' focus model and its reading of Keyboard navigation | S19-18 |

## 4. Current state

App paths are under `macos/App/` unless shown whole; tests under `macos/ProvenenciaTests/`.

| Area | Where | Today |
| --- | --- | --- |
| Kit switch | `Features/GraphCanvas/Kit/GraphCanvasToggle.swift` `GraphCanvasToggleLayout`, `GraphCanvasToggleState`; `GraphCanvasToggleView.swift` `GraphCanvasToggleView` | A switch, subrole `.switch`, focus only with `keyboardNavigation`, look fixed in the kit; no caller but the gallery and tests |
| Keyboard navigation | `Features/GraphCanvas/Kit/GraphCanvasLiveContentView.swift` `keyboardNavigation`; kit README (`GraphCanvasLiveContentView` row, Reuse contract's last bullet) | Read only by the switch |
| Design system | `DesignSystem/Components/Switch/PVSwitch.swift` doc of `trackSize` | Names the kit's toggle |
| Gallery | `Features/GraphCanvas/Kit/Gallery/GraphCanvasKitGallery.swift` `section("Toggle")`, `GraphCanvasKitGalleryToggles`, `GraphCanvasKitGalleryTogglesView` | Draws the switch |
| Layer doc | `docs/design-system-layers.md` (line 65, "a toggle") | Names the switch |
| Saved row | `Features/EvidenceGraph/EvidenceCardPartLayouts.swift` `EvidenceCardRowLayout.init(observation:width:paddingX:orders:)` (`negatedTag` sized with `PVMicroCaps`, `isNegated`), `EvidenceCardFonts.value(negated:)`, `.field` | No border on the tag; the negative value italic |
| Row paint | `Features/EvidenceGraph/EvidenceCardView.swift` `paintRows` | Tag and value in `PVColor.danger`, value italic; `kern: 0.7` literal with `rowLabel` here and in `paintOpenRow` and `competing(count:)` (5 places) |
| Open row layout | `EvidenceCardPartLayouts.swift` `EvidenceCardOpenRowLayout.init(step:width:paddingX:)` (`title`, `field`, `errorIcon` y 21, `status`); `EvidenceSubjectCardLayout.swift` line 81 builds it; `EvidenceCardLayout.swift` `EvidenceCardShape.openRowFrames` (only caller `EvidenceCardView.placeLive`) | No Negative slot |
| Open row model | `Features/EvidenceGraph/EvidenceCardOpenRow.swift` `EvidenceCardOpenRow` | No `offersNegative` |
| Controller | `Features/EvidenceGraph/EvidenceCardEntryController.swift` `liveOpenRow`, `choose(propertyID:)` (calls the shared `ObservationRowValues.setProperty`, which leaves polarity) | Polarity is never set |
| Live row | `Features/EvidenceGraph/EvidenceCardLiveRowView.swift` `place(row:field:)`, `rebuild()`, `tearDown()`; `EvidenceCardView.placeLive()` | One stop, the step's control |
| Polarity rule | `Features/Catalog/ObservationEntry/ObservationVocabulary.swift` `offersNegative(propertyID:)`; `ObservationRowValues.observation(property:vocabulary:)`, `valueDiffers(from:)` | Nothing wrong: saves a negative only where offered; polarity is not typed work |
| Tests | `GraphCanvasToggleTests`, `GraphCanvasToggleHostedTests` (its rig's `keyboardNavigation:` and `click` on `layout.track`), `EvidenceCardPartLayoutTests` (`rowHeightFollowsItsValue` line 36 asserts the `space2` gap, `aRowIsSpokenOneWay`, `openRowIsOneHeightInEveryStep`), `EvidenceSubjectCardLayoutTests.openRowTakesAddPropertysPlace` (memberwise `EvidenceCardOpenRow`), `EvidenceCardLayoutTests.negatedRowHeightCountsTheTag`, `EvidenceCardEntryControllerTests`, `EvidenceCardLiveRowHostedTests` | Pin the switch, the tag gap and the one-stop row |

**Precedent.** `e3e4d97` (S19-08) added the flat input, drawer list and message panel to the kit, each with a host-passed style, a gallery section, a README row and hosted tests. Copy that shape. The composer's Negative (`CitationComposerAuthoringBox.swift`: `offersNegative`, then `values.polarity`) is the polarity precedent. A saved write is read back as `FakeStore.observationsByGraph[graphID]` (`appendFakeObservations` stores `polarity`).

## 5. Decisions

| ID | Decision | Why | Rejected |
| --- | --- | --- | --- |
| D-1 | The switch is replaced: the kit's toggle becomes `GraphCanvasCheckbox{Layout,State,View}` with a host-passed `GraphCanvasCheckboxStyle` (Codebase fit); the switch look goes (user, 2026-12-11). Click, Space, Return and Escape behave as the switch's did; a click flips without taking focus; the whole view (box and label) is the click target. | Nothing uses the switch (user) | Both in the kit |
| D-2 | The checkbox takes focus whenever enabled, whatever Keyboard navigation says (user, 2026-12-11); `keyboardNavigation` goes. S19-18's focus model reads Keyboard navigation itself. | Tab goes value, Negative, value | Following macOS |
| D-3 | `GraphCanvasCheckboxStyle.standard` (kit, `static let`) is `cd-8`'s look: box 12 pt, radius 3, gap 5; edge `PVColor.textSecondary`; checked fill and edge `PVColor.accent`, `PVSymbol.check` 9 pt centred in `PVColor.accentForeground`; label `PVFont.nsMono(size: 9)`, kern 0.7, uppercased, `PVColor.textSecondary`. The card passes `EvidenceCardOpenRowLayout.negativeStyle` (`static var`): `.standard` with its label font and kern set to `EvidenceCardFonts.rowLabel` and `rowLabelKern`; the layout and the live view both read it. The kit rings the box. Role `.checkBox`, no subrole, value 0 or 1, label the text passed, help from the host. | Working rule "The canvas controls are bespoke" (look passed in by the card); `cd-8` | Look fixed in the kit |
| D-4 | `offersNegative` is `step == .value && vocabulary.offersNegative(propertyID:)`, the composer's rule unchanged. | One rule | A card-only check on `.choice` |
| D-5 | `EvidenceCardOpenRowLayout.init(step:offersNegative: Bool = false, width:paddingX:)` adds `negative: CGRect?` (the checkbox view's frame, ring margin included) when `offersNegative`: the box's top at `labelY` (10), the label's end at `width - 12` (a literal, `negativeTrailing`), so the frame spans y 7 – 25. The title ends 8 pt before the frame; without it the title keeps `fieldWidth`. `errorIcon` moves to y 26 in every step. | No added height (`cd-8`) | — |
| D-6 | `EvidenceCardOpenRow.offersNegative: Bool = false`. The checked state is not in the card model: the draft holds it; `rebuild()` reads `controller.isNegative` and `onChange` calls `setNegative(_:)`. | A flip repaints no card | Polarity in the card model |
| D-7 | `choose(propertyID:)` with a Property other than the draft's sets the polarity positive before `setProperty`; the same Property, `back()` and a failed save keep it; a fresh row starts positive. In the controller, not `ObservationRowValues.setProperty` (user, 2026-12-11: card only). | AC-1.8, AC-1.9, AC-1.12 | The shared rule: changes the composer |
| D-8 | Value step stops are `[control, checkbox]` while it shows. The checkbox's `onCommand` goes to `controller.handle(_:)`: Return saves when the value is complete, else nothing; Escape goes back. A term or yes-or-no pick still saves at once. | One key flow per step | Return on Negative picking the list's highlight |
| D-9 | While saving, the checkbox is `isHidden`, `isEnabled = false` and out of `stops`, and `focusControl()` runs when it had focus. `place(_:)` reads `isSaving` from `liveOpenRow`; `stepChanged()` after the save rebuilds it from the draft. | "Saving" paints where it was | A dimmed checkbox beside "Saving" |
| D-10 | The negative saved row's pill: `negatedTag` stays an `EvidenceCardTextSlot` whose rect is the pill, at x `leading`, y `valueY + 1`, height 15, width text width + 10, the text in `EvidenceCardFonts.negatedTag` (`PVFont.nsMono(size: 9, weight: PVFontWeight.semibold)`, `cd-8`'s 9 pt mono 600) at kern 0.72; the text in `rect.insetBy(dx: 5, dy: 2)`; `PVColor.danger` text and a 1 pt `strokeRound` radius 3; the value at the pill's maxX + 6, in the positive row's font and colour. Tag text `negatedPrefix`'s `localizedUppercase`, as today. | CD-19, `cd-8` | Keeping the italic danger value |
| D-11 | New `L10n.EvidenceGraph` keys for the checkbox (Strings); the composer keeps its own until S19-16. | S19-08's New term precedent | Card reading `L10n.CitationComposer` |

**Rules this plan bends.**

| Rule | Bent by | User's answer | Updated in |
| --- | --- | --- | --- |
| Kit README Reuse contract: a control that Tab skips by default takes focus only with Keyboard navigation on | D-2 | Always takes Tab (2026-12-11) | STEP-1 |
| S19-D3 inventory: Negative checkbox, status New, home beside `GraphCanvasToggleView` | D-1 | Get rid of the switch (2026-12-11) | STEP-7 |
| [Feature §7](../evidence-entry-on-cards.md#7-keyboard-and-voiceover): "With it off, Tab reaches only text fields" | D-2 | Always takes Tab (2026-12-11) | Updated with this plan, with "toggle" → "checkbox" in the feature doc and the map |

The working rule "The canvas's focus model owns the cards" (Keyboard navigation follows `NSApp.isFullKeyboardAccessEnabled`) is about Tab between cards (S19-18); the feature doc now says a row's own controls are the exception.

## 6. Design

### Codebase fit

| New *(this PR adds)* | Kind | Closest existing | Why not reuse or extend it |
| --- | --- | --- | --- |
| `GraphCanvasCheckboxLayout`, `GraphCanvasCheckboxState`, `Features/GraphCanvas/Kit/GraphCanvasCheckbox.swift` *(new)* | renamed from the toggle's (`git mv`) | the switch | Layout `init(label: String, style:)`: `size`, `box`, `labelRect`, `ring`; state as today |
| `GraphCanvasCheckboxStyle` *(new)*, same file, with `.standard` | struct (`var` members): box size, radius, gap, edge, checked fill, check colour, label font, kern, uppercased, label colour | `GraphCanvasPickerListStyle.standard`, `GraphCanvasDrawerStyle` | The kit's `*Style` shape |
| `GraphCanvasCheckboxView`, `Features/GraphCanvas/Kit/GraphCanvasCheckboxView.swift` *(new)* | renamed from `GraphCanvasToggleView` | the switch view | `init(isOn:label:style:accessibilityHelp:)`; `onChange`, `onCommand`, `isOn`, `isEnabled` as today |
| `GraphCanvasKitGalleryCheckboxes`, `GraphCanvasKitGalleryCheckboxesView` | renamed gallery types | the toggles section | Off, on, disabled, focused |
| `EvidenceCardOpenRowLayout.negative`, `.negativeStyle`, `.negativeTrailing`; `EvidenceCardOpenRow.offersNegative` | properties | `status`, `isSaving` | — |
| `EvidenceCardFonts.negatedTag`, `.rowLabelKern`; `value` becomes a property | fonts, constant | `value(negated:)`, the five `0.7` literals | The five literals move onto `rowLabelKern` |
| `EvidenceCardShape.openRow` (`.bridge` → nil) | property, replaces `openRowFrames` | `EvidenceCardPlaced.frame(_:)` | `EvidenceCardLiveRowView.place(_ open: EvidenceCardPlaced<EvidenceCardOpenRowLayout>)` reads each slot's frame; S19-15 adds a slot, not a parameter |
| `EvidenceCardEntryController.setNegative(_ on: Bool)`, `offersNegative: Bool`, `isNegative: Bool` (reads `draft.value?.polarity`) | funcs | `setText(_:number:)` | — |
| `GraphCanvasCheckboxTests`, `GraphCanvasCheckboxHostedTests` | renamed tests | — | — |

**Builds on.** S19-08's open row, `PVInlineDraft`, `liveOpenRow`, `stepChanged()`; `ObservationVocabulary.offersNegative`; `ObservationRowValues.observation` (it already saves polarity); `PVPainter.strokeRound`.
**Deletes.** The switch look (track and thumb paint, `thumb(isOn:)`, subrole `.switch`), the `GraphCanvasToggle*` and `GraphCanvasKitGalleryToggles*` names, `PVSwitch`'s "which the canvas kit's toggle reads too" (its statics stay: `PVSwitch` reads them). `GraphCanvasLiveContentView.keyboardNavigation` and its README text. `EvidenceCardFonts.value(negated:)`'s parameter, the italic danger value and the row's `PVMicroCaps` use. `openRowFrames`. Tests `thumbMovesWithValue` and `noFocusWithoutKeyboardNavigation`.
**Next adds.** S19-10 starts the draft from a saved row (`ObservationRowValues(saved:)` carries polarity), so its checkbox opens checked; it decides whether a polarity change is typed work. S19-15 adds `negative` to the bridge's open row with the same style.

### Reach

| New path or state | Destination | Checked: resets on the new id · handles a missing referent · shows the state |
| --- | --- | --- |
| A negative from the card | `ObservationEntryModel.addObservations` | The composer's write and rule |
| A negative row on every card and bridge | `paintRows` | D-10 |
| A Property deleted with Negative checked | controller | S19-08 D-5 closes the row |

### Scale

None — one Observation per save, as S19-08; a flip repaints the checkbox only (D-6).

### Edges

- **Assumptions.** The key loop over `stops`: two cycle, one stays (T-6).
- **Neighbors.** Text, integer and term rows offer Negative; boolean does not when value-type rules are loaded (T-5). With no rules loaded `offersNegative` is true for every type and a boolean row shows Negative, as the composer does today.
- **Removed inputs.** Negative is the draft's; closing the row drops it.
- **Real data.** The PR body lists the seeded Person, Event, Place and Organization Properties a row offers with Negative, from `core/database/subjectvocab` and `core/propertymeta`'s `Negatable`.
- **Untrusted size.** None — no list read.

### Schema

None — no catalog change.

### Go core

None — polarity is stored today.

### FFI

None — existing write.

### macOS

| Building block | Component | Home | Notes |
| --- | --- | --- | --- |
| Negative checkbox | Canvas kit | `GraphCanvasCheckboxView` | D-1 – D-3 |
| Open row's Negative slot | Snowflake | `EvidenceCardOpenRowLayout`, `EvidenceCardLiveRowView` | D-5, D-8, D-9 |
| Negative saved row | Snowflake | `EvidenceCardRowLayout`, `paintRows` | D-10 |

**Frame `cd-8` in words.** (1) Off: Occupation's value step, "Farmer" typed; at the right of the "OCCUPATION" name line an empty 12 pt box and "NEGATIVE" in 9 pt mono caps; row 56 pt. (2) Negative on: the box filled in accent with a white check. (3) A negative saved row: "OCCUPATION / Farmer" then "OCCUPATION / [NOT] Miner", the pill in madder with a 1 pt madder edge, "Miner" plain. VO: "Negative, checkbox, not checked." / "checked." / "Occupation, Negated, Miner."

### Strings

New, `L10n.EvidenceGraph`, each with a catalog comment: `rowNegative` (`evidenceGraph.row.negative`) = "Negative", drawn and spoken; `rowNegativeHelp` (`evidenceGraph.row.negativeHelp`) = "The record says this is not so". Kept: `negatedPrefix` ("Not"), its comment now "Pill before a negative Observation value on a card row"; `negatedAccessibility` ("Negated").

## 7. Steps

**STEP-1 — The kit's checkbox**
Files: `Features/GraphCanvas/Kit/GraphCanvasToggle.swift` → `GraphCanvasCheckbox.swift`, `GraphCanvasToggleView.swift` → `GraphCanvasCheckboxView.swift` (`git mv`), `GraphCanvasLiveContentView.swift`, `Features/GraphCanvas/Kit/Gallery/GraphCanvasKitGallery.swift` (section "Checkbox"), `Features/GraphCanvas/Kit/README.md` (the two rows, the `GraphCanvasLiveContentView` row, the Reuse contract bullet: every kit control takes Tab when enabled), `DesignSystem/Components/Switch/PVSwitch.swift` (comment), `docs/design-system-layers.md` ("a checkbox"), `GraphCanvasToggleTests.swift` → `GraphCanvasCheckboxTests.swift`, `GraphCanvasToggleHostedTests.swift` → `GraphCanvasCheckboxHostedTests.swift`. Skill: `add-ui-component`, `add-swift-test`.
Do: D-1, D-2, the kit half of D-3; the gallery and kit tests use `.standard`. The hosted rig drops `keyboardNavigation:`; `click` aims at the box's centre.
Check: T-1, T-2 pass; the gallery shows the checkbox, light and dark.

**STEP-2 — A negative saved row**
Files: `Features/EvidenceGraph/EvidenceCardPartLayouts.swift`, `EvidenceCardView.swift`, `EvidenceCardPartLayoutTests.swift`. Skill: `add-swift-test`.
Do: D-10; `EvidenceCardFonts` per Codebase fit (`field` stays, equal to `value`); the five `kern: 0.7` literals read `rowLabelKern`; `rowHeightFollowsItsValue` line 36 asserts the 6 pt gap.
Check: T-3 and `negatedRowHeightCountsTheTag` pass.

**STEP-3 — The open row's slot**
Files: `EvidenceCardOpenRow.swift`, `EvidenceCardPartLayouts.swift`, `EvidenceSubjectCardLayout.swift`, `EvidenceCardLayout.swift`, `EvidenceCardView.swift` (`placeLive`), `EvidenceCardLiveRowView.swift` (`place(_:)` only), `EvidenceCardPartLayoutTests.swift`.
Do: D-3's `negativeStyle`, D-5, D-6, `openRow` (Codebase fit).
Check: T-4 passes.

**STEP-4 — The controller's polarity**
Files: `EvidenceCardEntryController.swift`, `EvidenceCardEntryControllerTests.swift`.
Do: D-4, D-6, D-7; `liveOpenRow` sets `offersNegative`; `setNegative` is ignored while saving.
Check: T-5 passes.

**STEP-5 — Strings**
Files: `L10n.swift` (under `macos/App/Platform/`), `macos/App/Resources/Localizable.xcstrings`. Skill: `add-localized-string`.
Do: Strings.
Check: `scripts/lint.sh` prints `lint: PASS`.

**STEP-6 — The checkbox on the live row**
Files: `EvidenceCardLiveRowView.swift`, `EvidenceCardLiveRowHostedTests.swift`. Skill: `add-swift-test`.
Do: D-8, D-9; label `rowNegative`, help `rowNegativeHelp`, style `negativeStyle`; `tearDown()` removes it and empties `stops`. `keyFlow`'s "Tab stays" lines (105–107, Occupation) become: Tab → the checkbox has the cursor, Tab → the field again.
Check: T-6 passes; AC-1.1 – AC-1.5 in the app.

**STEP-7 — Version and docs**
Files: `VERSION`, `core/version.go`, `MARKETING_VERSION` in `macos/Provenencia.xcodeproj/project.pbxproj` (0.79.0 → 0.80.0, together); `docs/deployment-plan/spike-19/completed.md`; `deployment-plan.md` (map row); this plan (status); `design/S19-D3-card.md` (§2.1 rows "Polarity switch" → "Negative checkbox" and "Negative row tag" → the pill; CD-18 "a small checkbox"; CD-A2 "Negative, checkbox"; `cd-8` row; inventory row "Negative checkbox": Extend, `GraphCanvasCheckboxView`, the switch replaced); `design/README.md`.
Do: per the Definition of done. Plans and logs under `docs/deployment-plan/spike-19/prs/` keep the old names: they are history.
Check: `python3 scripts/check-plan-docs.py` on changed docs reports no errors.

Commits: one per behavior. The subject is one full imperative sentence that says what changed for the researcher, ending in a period, like the rest of `git log` ("Restore list scroll after the sort is applied."). No WIP commits.

## 8. Tests

| ID | Layer | File · test | Case: input → expected | Covers |
| --- | --- | --- | --- | --- |
| T-1 | Swift | `GraphCanvasCheckboxTests` `layoutHoldsBoxAndLabel` *(new)*, `flipRefusedWhenDisabled` | "Negative", the card's style → box 12 × 12 at (3, 3); label starts at box maxX + 5; `size` = box + gap + label width + 2 × 3 wide, 18 high; ring around the box | D-1, D-3 |
| T-2 | Swift | `GraphCanvasCheckboxHostedTests`: `clickFlips`, `releaseOutsideDoesNotFlip`, `codeSetIsSilent`, `spaceFlipsWhenFocused`, `spaceFlipsOnceWithCapsLockAndIgnoresRepeats`, `returnAndEscapeAreCommands`, `disabledRefusesFocus`, `tabMovesOn`, `accessibilityReadsAndPresses`; `takesFocusWithoutKeyboardNavigation` *(new, replaces `noFocusWithoutKeyboardNavigation`)*; `clickOnTheLabelFlips` *(new)* | As before on the checkbox; Tab focuses it with no reading of Keyboard navigation; a click on the label flips; role `.checkBox`, no subrole, value 0/1, label "Negative", help read | D-1, D-2, AC-2.3 |
| T-3 | Swift | `EvidenceCardPartLayoutTests` `aNegativeRowHasAPillBeforeAPlainValue` *(new)* | Negative "Miner" → `negatedTag.rect` at (`leading`, 26), height 15; value x = its maxX + 6; positive row → no tag, value at `leading` | D-10, AC-2.1 |
| T-4 | Swift | `EvidenceCardPartLayoutTests` `negativeSitsOnTheNameLine` *(new)* | Value step, `offersNegative` → `negative` minY 7, maxY 25, maxX = width − `negativeTrailing` + 3; title maxX = `negative.minX` − 8; `errorIcon.minY` 26 > `negative.maxY`; property step, or not offered → nil; height 56 | D-5, AC-1.1, AC-1.2 |
| T-5 | Swift | `EvidenceCardEntryControllerTests` `negativeIsSavedAndResets` *(new)* | Occupation, "Miner", `setNegative(true)`, submit → `store.observationsByGraph` holds it with polarity negative; fresh row `isNegative` false; Can read → `offersNegative` false; check, `back()`, same Property → negative; another Property → positive; Negative, no value → `draft` not dirty; store throws → error, still negative | D-4, D-7, AC-1.3, AC-1.7 – AC-1.10, AC-1.12 |
| T-6 | Swift | `EvidenceCardLiveRowHostedTests` `negativeKeyFlow` *(new)* | Hosted: Occupation, "Miner", Tab → checkbox first responder; Space → on; Return → one write, negative in `observationsByGraph`, fresh picker has the cursor; again "Miner", Tab, Tab → field, "Miner" kept; Tab, Escape → property step; Role bound to the Person (appended to `store.subjectTypePropertiesByType["type-person"]`, as the harness binds Age; its term is the fixture's `entryWitnessTerm`), click Negative (field keeps the cursor), "wit", Return → negative Witness; Can read → no checkbox, `stops` one; held save from the checkbox → checkbox hidden, field has the cursor | D-8, D-9, AC-1.3 – AC-1.7, AC-1.11 |

Must stay green: all of `scripts/gate.sh`. Likeliest to break: `EvidenceCardLiveRowHostedTests` (`keyFlow`, changed in STEP-6), `EvidenceCardLayoutTests`, `EvidenceCardPartLayoutTests`, `EvidenceSubjectCardLayoutTests`.

## 9. Definition of done

```
- [ ] Every AC in §2 is true: test name or manual check line for each
- [ ] Every T-# in §8 exists and passes
- [ ] scripts/lint.sh prints lint: PASS before the implementer reports; the orchestrator's gate.sh --no-perf run, beside review, prints gate: PASS (no perf) (gofmt, go vet, go test, go-verify, Xcode tests with no Swift warning, catalog and plan-doc checks); the orchestrator's one full run on the head merged with main prints gate: PASS (go-perf runs when the branch changes `api/`, `core/` (`core/version.go` aside), `go.mod`, `go.sum`, or the scripts the perf run goes through (`scripts/perf.sh`, `scripts/perf-report.py`, `scripts/test.sh`, `scripts/lib/checks.sh`))
- [ ] No Out line was implemented; no code outside §4 / §6 was refactored
- [ ] New user-facing copy is in L10n + Localizable.xcstrings; no stale strings left
- [ ] Sweep: each renamed or deleted name (`GraphCanvasToggleView`, `GraphCanvasToggleLayout`, `GraphCanvasToggleState`, `GraphCanvasKitGalleryToggles`, `keyboardNavigation`, `EvidenceCardFonts.value(negated:)`, `openRowFrames`) `rg`'d by its old, qualified name across `.agents/`, `.cursor/rules/`, `docs/*.md`, `docs/deployment-plan/spike-19/*.md` (not `prs/`), `macos/` and `L10n.swift` with no hit left; `rg -i toggle` over `Features/GraphCanvas/Kit/` and `docs/design-system-layers.md` finds only Swift's `.toggle()`; `scripts/check-guidance-names.py` passes (lint.sh runs it)
- [ ] Every row of **Rules this plan bends** has the user's answer, and its rule is updated (kit README, STEP-1; brief inventory, STEP-7; feature §7, already)
- [ ] UI matches the brief inventory; no new kit primitive unless the brief marks it New
- [ ] Version bump as the header says (VERSION, core/version.go, MARKETING_VERSION together): 0.80.0
- [ ] This plan: Status → Landed in #N (date); a Landed note lists every difference from the plan
- [ ] deployment-plan.md: map row status; spike-19/completed.md: one short paragraph of what shipped
- [ ] Brief stays in spike-19/design/ (it gates later PRs); design/README.md notes S19-09 shipped
- [ ] Domain doc updated: canvas kit README (checkbox, Tab rule), docs/design-system-layers.md
- [ ] PR description: what shipped, AC evidence, deviations, manual check, the Edges Real-data list
```

## 10. Manual check

On the dogfood project's 110-Subject Source, light and dark, at Regular and Wide:

1. The open row matches `cd-8` (1) and (2); AC-1.1, AC-1.2, AC-1.7.
2. AC-1.3, then AC-2.1 matches `cd-8` (3); AC-2.2 with VoiceOver.
3. With Keyboard navigation off, then on: AC-1.4, AC-1.5; AC-2.3 with VoiceOver.
4. AC-1.6 on Occupation, AC-1.8, AC-1.9, AC-1.10, AC-1.11.
5. Bar 5's second half: AC-2.4.
6. Window → Canvas Kit Gallery: the Checkbox section, light and dark.

## 11. Risks and stop conditions

| Risk | Mitigation |
| --- | --- |
| The checkbox overlaps the title, error icon or "Saving" | D-5, D-9, T-4 |

**Stop and report if:**

- `GraphCanvasToggleView` has a caller outside the gallery, its tests and the README.
- At 264 pt the title left of the checkbox is under 100 pt wide.
- `ObservationRowValues.observation` no longer writes `polarity`.
- Frame `cd-8` and an AC disagree.

## 12. Open questions

None.

## 13. PR

**Title:** S19-09 — A negative row
**Body:** objective in one sentence; what shipped against each US; AC evidence; deviations from the plan; manual check; `Plan: docs/deployment-plan/spike-19/prs/S19-09-negative-row.md`.
