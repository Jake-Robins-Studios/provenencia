# S19-09 — A negative row

**Status:** Draft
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

A researcher records that the record says something is not so, straight on the card: in the open row's value step a miniature "Negative" checkbox sits at the right of the property's name line; checked, the row saves as a negative Observation. A saved negative row reads "NOT Miner", the word in a bordered pill before the value, so it is negative by more than colour (S19-D3 `cd-8`). The canvas kit's switch, which nothing uses, becomes this checkbox (user, 2026-12-11).

**Why now.** Dogfood bar 5's second half; S19-16 removes the composer's authoring, the only place a negative is entered today.

**What stays.** The composer's Negative checkbox and its words until S19-16. The yes-or-no row has no Negative (Go's rule: a boolean is not negatable). Promote and the Conclusion pages already read negatives ("records disagree", "not Miner"); nothing changes there.

## 2. User stories

**US-1.** As a researcher, I mark a row negative while I type it, so the card records what the record denies.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-1.1 | John Hale, Add property, Occupation (text), Return | Value step; "Negative" checkbox at the right of the name line, unchecked; row still 56 pt |
| AC-1.2 | Property step | No checkbox |
| AC-1.3 | "Miner" typed, click Negative, Return | One Observation (Occupation = Miner, polarity negative); fresh row, property step |
| AC-1.4 | "Miner" typed, Tab | Negative has focus, its ring shows, with Keyboard navigation off or on (user, 2026-12-11); Space checks it; Return saves negative; Tab again returns to the value field, "Miner" kept |
| AC-1.5 | Negative focused, Escape | Property step, Property kept, as Escape in the value field does |
| AC-1.6 | A term Property (Occupation as a term), Negative checked, "Farm", Return on Farmer | Saved as negative Farmer |
| AC-1.7 | Can read (boolean) value step | No checkbox; Tab stays in the picker |
| AC-1.8 | After AC-1.3's save | The fresh row's next value step shows Negative unchecked |
| AC-1.9 | Negative checked, Escape to the property step, Return on the same Property | Negative still checked. Picking another Property instead → unchecked |
| AC-1.10 | Negative checked, value empty, leave the graph | No question (Negative alone is not typed work) |
| AC-1.11 | Return on a checked Negative mid-save | Checkbox hidden while "Saving" shows; the cursor goes to the value field; nothing else happens |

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
| The controller's polarity | STEP-4, AC-1.3, AC-1.8 – AC-1.10 |
| The checkbox on the live row (CD-18, CD-A2) | STEP-5, AC-1.1 – AC-1.7, AC-1.11, AC-2.3 |
| Strings | STEP-6 |

| Out | Home |
| --- | --- |
| Editing a saved row, its polarity included (CD-20) | S19-10 |
| Negative on a bridge's open row (CD-24) | S19-15 |
| Removing the composer's Negative checkbox and its strings | S19-16 |
| Conflict marks beyond the pill | not planned (map: "Not this PR") |
| The cards' focus model and its reading of Keyboard navigation | S19-18 |

## 4. Current state

| Area | Where | Today |
| --- | --- | --- |
| Kit switch | `macos/App/Features/GraphCanvas/Kit/GraphCanvasToggle.swift` `GraphCanvasToggleLayout`, `GraphCanvasToggleState`; `GraphCanvasToggleView.swift` `GraphCanvasToggleView` | A `PVSwitch`-sized switch, subrole `.switch`; takes focus only when `keyboardNavigation` is on. No caller but the gallery and tests |
| Keyboard navigation | `Features/GraphCanvas/Kit/GraphCanvasLiveContentView.swift` `keyboardNavigation`; kit README "Reuse contract" last bullet | Read only by the switch |
| Gallery | `Features/GraphCanvas/Kit/Gallery/GraphCanvasKitGallery.swift` `GraphCanvasKitGalleryToggles`, `GraphCanvasKitGalleryTogglesView` | Draws the switch |
| Saved row | `Features/EvidenceGraph/EvidenceCardPartLayouts.swift` `EvidenceCardRowLayout.init(observation:width:paddingX:orders:)` (`negatedTag`, `isNegated`), `EvidenceCardFonts.value(negated:)`, `.field` | Micro-caps "NOT" with no border; negative value italic |
| Row paint | `Features/EvidenceGraph/EvidenceCardView.swift` `paintRows` | Paints the tag and the value in `PVColor.danger`, italic |
| Open row layout | `EvidenceCardPartLayouts.swift` `EvidenceCardOpenRowLayout` (`title`, `field`, `errorIcon`, `status`); `EvidenceSubjectCardLayout.swift` builds it from `EvidenceCardOpenRow.step`; `EvidenceCardLayout.swift` `openRowFrames` | No Negative slot; the error icon (y 21) would touch a checkbox on the name line |
| Open row model | `Features/EvidenceGraph/EvidenceCardOpenRow.swift` `EvidenceCardOpenRow` | No polarity |
| Controller | `Features/EvidenceGraph/EvidenceCardEntryController.swift` `liveOpenRow`, `choose(propertyID:)`, `back()`, `submit()` | Polarity is never set; `ObservationRowValues.polarity` stays positive |
| Live row | `Features/EvidenceGraph/EvidenceCardLiveRowView.swift` `place(row:field:)`, `rebuild()`, `tearDown()`; `EvidenceCardView.placeLive()` | One stop, the step's control |
| Polarity rule | `Features/Catalog/ObservationEntry/ObservationVocabulary.swift` `offersNegative(propertyID:)`; `ObservationRowValues.observation(property:vocabulary:)` | Nothing wrong: saves a negative only where offered |
| Composer words | `L10n.CitationComposer.negativeLabel`, `.negativeDescription` | Leave with S19-16 |
| Tests | `GraphCanvasToggleTests`, `GraphCanvasToggleHostedTests`, `EvidenceCardLayoutTests.negatedRowHeightCountsTheTag`, `EvidenceCardPartLayoutTests` (`aRowIsSpokenOneWay`, `openRowIsOneHeightInEveryStep`), `EvidenceCardEntryControllerTests`, `EvidenceCardLiveRowHostedTests` | Pin the switch and the one-stop row |

App paths are under `macos/App/` unless shown whole; tests under `macos/ProvenenciaTests/`.

**Precedent.** `e3e4d97` (S19-08) added the flat input, drawer list and message panel to the kit: style passed in by the host, a gallery section, a README row, hosted tests. Copy that shape. The composer's Negative (`CitationComposerAuthoringBox.swift`, `offersNegative` then `values.polarity`) is the polarity precedent.

## 5. Decisions

| ID | Decision | Why | Rejected |
| --- | --- | --- | --- |
| D-1 | The switch is replaced, not kept beside: the kit's toggle becomes `GraphCanvasCheckbox{Layout,State,View}` (Codebase fit), its switch look deleted (user, 2026-12-11). Click, Space, Return and Escape behave as the switch's did. | Nothing uses the switch (user) | Both pieces in the kit |
| D-2 | The checkbox takes focus whenever enabled, without asking Keyboard navigation (user, 2026-12-11). `keyboardNavigation` goes (Deletes); S19-18's focus model reads Keyboard navigation itself. | Tab goes value, Negative, value | Follow macOS's Keyboard navigation |
| D-3 | The checkbox draws its host's label; the host passes `GraphCanvasCheckboxLabel` (text, font, kern, uppercased) and the accessibility help. Look from `cd-8`: 12 pt box, radius 3, 1 pt `PVColor.textSecondary` edge; checked: `PVColor.accent` fill and edge, `PVSymbol.check` 9 pt in `PVColor.surfaceCard`; 5 pt gap; label `PVColor.textSecondary`; the kit ring around the box. Accessibility role `.checkBox`, no subrole, value 0 or 1. Disabled draws at half opacity. | Kit has no Evidence types | — |
| D-4 | The open row shows Negative only in the value step and only when `offersNegative(propertyID:)`; the yes-or-no row never has it (Go rule). | The composer's rule, one home | A card-only list of types |
| D-5 | `EvidenceCardOpenRowLayout` gains `negative: CGRect?`: the checkbox's frame, right edge at `width - paddingX`, top `labelY - GraphCanvasFocusRing.width`, size from `GraphCanvasCheckboxLayout`. With it the title ends 8 pt before it. `errorIcon` moves to y 24 in every step, so it clears the box. | No added height (board) | — |
| D-6 | `EvidenceCardOpenRow.offersNegative: Bool` feeds the layout. The checked state is not in it: the checkbox view holds it and the draft's `polarity`, so a flip repaints no card. | As the typed value, kept out of the card model | Polarity in the card model |
| D-7 | `setNegative(_:)` writes `draft.current.polarity`; ignored while saving. `choose(propertyID:)` with a different Property sets it positive; the same Property (AC-1.9) and `back()` keep it; a fresh row starts positive. | AC-1.8, AC-1.9 | Changing `ObservationRowValues.setProperty`: changes the composer |
| D-8 | `valueDiffers` does not compare polarity. | Negative without a value saves nothing (AC-1.10) | — |
| D-9 | Value step stops are `[control, checkbox]`. The checkbox's `onCommand` goes to `controller.handle(_:)`: Return saves when the value is complete, Escape goes back. A term or yes-or-no pick still saves at once, so Negative is set before the pick (AC-1.6). | One key flow per step | Return on Negative picking the list's highlight |
| D-10 | While saving, the checkbox is hidden and disabled, and `focusControl()` runs if it had focus; `place` reads `isSaving` from `liveOpenRow`. After the save, `stepChanged()` rebuilds it. | "Saving" is painted in its place (S19-08 board) | A dimmed checkbox beside "Saving" |
| D-11 | A negative saved row: the "NOT" pill (9 pt mono semibold, kern 0.72, `PVColor.danger` text and 1 pt edge, radius 3, 4 pt side and 2 pt top padding), 6 pt before the value. The value is the positive row's font and colour (`cd-8`: "The word is the cue, not the colour"). `EvidenceCardFonts.value(negated:)` becomes one `value` font. Bridge rows share the row layout and get it too. | CD-19 | Keeping the italic danger value |
| D-12 | New `L10n.EvidenceGraph` keys for the checkbox (Strings); the composer's keys stay its own until S19-16 deletes them. | S19-08's New term precedent | Reading `L10n.CitationComposer` from the card |

**Rules this plan bends.**

| Rule | Bent by | User's answer | Updated in |
| --- | --- | --- | --- |
| Kit README "Reuse contract": a control that Tab skips by default takes focus only with Keyboard navigation on | D-2 | Always takes Tab (2026-12-11) | STEP-1 |
| S19-D3 inventory: Negative checkbox, status New, home beside `GraphCanvasToggleView` | D-1 | Get rid of the switch (2026-12-11) | STEP-7 (brief's inventory row) |

The working rule "The canvas's focus model owns the cards" (Keyboard navigation follows `NSApp.isFullKeyboardAccessEnabled`) is about Tab between cards (S19-18), not a row's controls; it is not bent.

## 6. Design

### Codebase fit

| New *(this PR adds)* | Kind | Closest existing | Why not reuse or extend it |
| --- | --- | --- | --- |
| `GraphCanvasCheckboxLayout`, `GraphCanvasCheckboxState`, `Features/GraphCanvas/Kit/GraphCanvasCheckbox.swift` *(new)* | renamed from `GraphCanvasToggleLayout`, `GraphCanvasToggleState` (`git mv` of `GraphCanvasToggle.swift`) | the switch | It is the switch's replacement. Layout: `init(label: GraphCanvasCheckboxLabel)`, `size`, `box`, `labelRect`, `ring`; state as today |
| `GraphCanvasCheckboxView`, `Features/GraphCanvas/Kit/GraphCanvasCheckboxView.swift` *(new)* | renamed from `GraphCanvasToggleView` | the switch view | `init(isOn:label:accessibilityLabel:accessibilityHelp:)`; `onChange`, `onCommand`, `isOn`, `isEnabled` as today |
| `GraphCanvasCheckboxLabel` *(new)*, in `GraphCanvasCheckbox.swift` | struct: `text`, `font`, `kern`, `uppercased` | `GraphCanvasPickerListStyle` | The host's look, kit stays content-agnostic |
| `EvidenceCardOpenRowLayout.negative`, `EvidenceCardOpenRow.offersNegative` | properties | `status`, `isSaving` | — |
| `EvidenceCardRowLayout.negatedTag` as a pill rect, `EvidenceCardFonts.negatedTag` | property change, font | today's micro-caps tag | The pill adds padding and an edge |
| `EvidenceCardEntryController.setNegative(_:)`, `offersNegative`, `isNegative` | funcs | `setText(_:number:)` | — |
| `GraphCanvasCheckboxTests`, `GraphCanvasCheckboxHostedTests` | renamed from the toggle tests | — | — |

`openRowFrames` returns `(row, field, negative)`; `EvidenceCardLiveRowView.place(row:field:negative:)`.

**Builds on.** S19-08's open row, `PVInlineDraft`, `liveOpenRow`, `stepChanged()`; `ObservationVocabulary.offersNegative`; `ObservationRowValues.observation` (it already saves polarity).
**Deletes.** The switch look (`PVSwitch` track and thumb paint, `thumb(isOn:)`, subrole `.switch`) and the `GraphCanvasToggle*` names. `GraphCanvasLiveContentView.keyboardNavigation` and its README sentence. `EvidenceCardFonts.value(negated:)`'s parameter and the italic danger value paint. The toggle tests' switch geometry (`thumbMovesWithValue`) and `noFocusWithoutKeyboardNavigation`.
**Next adds.** S19-10 starts the draft from a saved row (`ObservationRowValues(saved:)` carries polarity) and builds the checkbox with `isOn` from it; it decides whether a polarity change counts as typed work. S19-15 puts the same slot on the bridge's open row.

### Reach

| New path or state | Destination | Checked: resets on the new id · handles a missing referent · shows the state |
| --- | --- | --- |
| A negative from the card | `ObservationEntryModel.addObservations` | Same write as the composer; a Property whose type stops offering negative saves positive (existing rule) |
| A negative row on every card and bridge | `paintRows` | D-11 |
| A Property deleted with Negative checked | controller | S19-08 D-5 closes the row |

### Scale

None — one Observation per save as S19-08; the checkbox repaints itself only (D-6).

### Edges

- **Assumptions.** The live row's key loop closes over `stops` (`GraphCanvasLiveContentView`); two stops cycle (T-6).
- **Neighbors.** Text, integer and term rows offer Negative; boolean does not; with no value-type rules loaded `offersNegative` is true, as the composer today, and Go rejects nothing (boolean negatives are stored). T-4 pins boolean with rules loaded.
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
| Open row's Negative slot | Snowflake | `EvidenceCardOpenRowLayout`, `EvidenceCardLiveRowView` | D-5, D-9, D-10 |
| Negative saved row | Snowflake | `EvidenceCardRowLayout`, `paintRows` | D-11 |

**Frame `cd-8` in words.** (1) Negative off: John Hale live, Occupation's value step, "Farmer" in the field; at the right of the "OCCUPATION" name line, 12 pt from the card's edge, top 10 pt, an empty 12 pt box and "NEGATIVE" in the 9 pt mono row-label caps; the row is 56 pt. (2) Negative on: the box filled in accent with a white check. (3) A negative saved row: "OCCUPATION / Farmer" then "OCCUPATION / [NOT] Miner", the pill in madder with a 1 pt madder edge, "Miner" plain. VO: "Negative, checkbox, not checked." / "checked." / "Occupation, Negated, Miner."

### Strings

New, `L10n.EvidenceGraph`, each with a catalog comment: `rowNegative` (`evidenceGraph.row.negative`) = "Negative"; `rowNegativeHelp` (`evidenceGraph.row.negativeHelp`) = "The record says this is not so". Kept: `negatedPrefix` ("Not"), `negatedAccessibility` ("Negated"); `negatedPrefix`'s comment becomes "Pill before a negative Observation value on a card row".

## 7. Steps

**STEP-1 — The kit's checkbox**
Files: `Features/GraphCanvas/Kit/GraphCanvasToggle.swift` → `GraphCanvasCheckbox.swift`, `GraphCanvasToggleView.swift` → `GraphCanvasCheckboxView.swift` (`git mv`), `GraphCanvasLiveContentView.swift`, `Features/GraphCanvas/Kit/Gallery/GraphCanvasKitGallery.swift` (section "Checkbox": off, on, disabled, a label), `Features/GraphCanvas/Kit/README.md` (rows and the Reuse contract bullet: every kit control takes Tab when enabled), `GraphCanvasToggleTests.swift` → `GraphCanvasCheckboxTests.swift`, `GraphCanvasToggleHostedTests.swift` → `GraphCanvasCheckboxHostedTests.swift`. Skill: `add-ui-component`, `add-swift-test`.
Do: D-1 – D-3; Deletes' kit lines.
Check: T-1, T-2 pass; the gallery shows the checkbox, light and dark.

**STEP-2 — A negative saved row**
Files: `EvidenceCardPartLayouts.swift`, `EvidenceCardView.swift` (`paintRows`), `EvidenceCardPartLayoutTests.swift`, `EvidenceCardLayoutTests.swift`.
Do: D-11.
Check: T-3 passes; `negatedRowHeightCountsTheTag` passes unchanged.

**STEP-3 — The open row's slot**
Files: `EvidenceCardOpenRow.swift`, `EvidenceCardPartLayouts.swift`, `EvidenceSubjectCardLayout.swift`, `EvidenceCardLayout.swift`, `EvidenceCardView.swift` (`placeLive`), `EvidenceCardPartLayoutTests.swift`.
Do: D-5, D-6.
Check: T-4 passes.

**STEP-4 — The controller's polarity**
Files: `EvidenceCardEntryController.swift`, `EvidenceCardEntryControllerTests.swift`.
Do: D-4, D-6, D-7, D-8.
Check: T-5 passes.

**STEP-5 — The checkbox on the live row**
Files: `EvidenceCardLiveRowView.swift`, `EvidenceCardLiveRowHostedTests.swift`.
Do: D-9, D-10; label `rowNegative` with `EvidenceCardFonts.rowLabel`, kern 0.7, uppercased; help `rowNegativeHelp`; `tearDown` removes it.
Check: T-6 passes; AC-1.1 – AC-1.5 in the app.

**STEP-6 — Strings**
Files: `macos/App/Platform/L10n.swift`, `macos/App/Resources/Localizable.xcstrings`. Skill: `add-localized-string`.
Do: Strings.
Check: `scripts/lint.sh` prints `lint: PASS`.

**STEP-7 — Docs**
Files: `completed.md`, `deployment-plan.md` (map row), this plan (status), `design/S19-D3-card.md` (inventory row "Negative checkbox": Extend, `GraphCanvasCheckboxView`, the switch replaced; CD-A2's "switch" → "checkbox"), `design/README.md`.
Do: per the Definition of done.
Check: `python3 scripts/check-plan-docs.py` on changed docs reports no errors.

Commits: one per behavior. The subject is one full imperative sentence that says what changed for the researcher, ending in a period, like the rest of `git log` ("Restore list scroll after the sort is applied."). No WIP commits.

## 8. Tests

| ID | Layer | File · test | Case: input → expected | Covers |
| --- | --- | --- | --- | --- |
| T-1 | Swift | `GraphCanvasCheckboxTests` `layoutHoldsBoxAndLabel` *(new)*, `flipRefusedWhenDisabled` | Label "Negative", 9 pt → box 12 × 12 at the ring margin, label 5 pt after it, `size` spans both; ring around the box; flip refused when disabled | D-3 |
| T-2 | Swift | `GraphCanvasCheckboxHostedTests`: the switch suite's tests on the checkbox; `takesFocusWithoutKeyboardNavigation` *(new, replaces `noFocusWithoutKeyboardNavigation`)*; `accessibilityReadsAndPresses` | Click, Space, Return, Escape as before; enabled → becomes first responder by Tab; role `.checkBox`, no subrole, value 0/1, help read | D-1, D-2, AC-2.3 |
| T-3 | Swift | `EvidenceCardPartLayoutTests` `aNegativeRowHasAPillBeforeAPlainValue` *(new)* | Negative "Miner" → `negatedTag` rect before the value, value x = pill maxX + 6; positive row → no tag, value at `leading` | D-11, AC-2.1 |
| T-4 | Swift | `EvidenceCardPartLayoutTests` `negativeSitsOnTheNameLine` *(new)* | Value step, `offersNegative` → `negative` right edge `width - paddingX`, title ends 8 pt before it, `errorIcon.minY` > box maxY; property step or not offered → nil; height 56 | D-5, AC-1.1, AC-1.2 |
| T-5 | Swift | `EvidenceCardEntryControllerTests` `negativeIsSavedAndResets` *(new)* | Occupation, "Miner", `setNegative(true)`, submit → FakeStore draft polarity negative; fresh row positive; Can read → `offersNegative` false; check, `back()`, same Property → still negative; another Property → positive; Negative with no value → not dirty | D-4, D-7, D-8, AC-1.3, AC-1.7 – AC-1.10 |
| T-6 | Swift | `EvidenceCardLiveRowHostedTests` `negativeKeyFlow` *(new)* | Hosted: Occupation, "Miner", Tab → checkbox first responder; Space → on; Return → one negative write, fresh picker has the cursor; again, Tab, Tab → field, "Miner" kept; Tab, Escape → property step; term row, click Negative, "Farm", Return → negative write; Can read → no checkbox; during a save from the checkbox → hidden, field has the cursor | D-9, D-10, AC-1.4 – AC-1.7, AC-1.11 |

Must stay green: all of `scripts/gate.sh`. Likeliest to break: `EvidenceCardLiveRowHostedTests` (`keyFlow`'s "Tab stays" now holds only where no checkbox shows), `EvidenceCardLayoutTests`, `EvidenceCardPartLayoutTests`.

## 9. Definition of done

```
- [ ] Every AC in §2 is true: test name or manual check line for each
- [ ] Every T-# in §8 exists and passes
- [ ] scripts/lint.sh prints lint: PASS before the implementer reports; the orchestrator's gate.sh --no-perf run, beside review, prints gate: PASS (no perf) (gofmt, go vet, go test, go-verify, Xcode tests with no Swift warning, catalog and plan-doc checks); the orchestrator's one full run on the head merged with main prints gate: PASS (go-perf runs when the branch changes `api/`, `core/` (`core/version.go` aside), `go.mod`, `go.sum`, or the scripts the perf run goes through (`scripts/perf.sh`, `scripts/perf-report.py`, `scripts/test.sh`, `scripts/lib/checks.sh`))
- [ ] No Out line was implemented; no code outside §4 / §6 was refactored
- [ ] New user-facing copy is in L10n + Localizable.xcstrings; no stale strings left
- [ ] Sweep: each renamed or deleted name (`GraphCanvasToggleView`, `GraphCanvasToggleLayout`, `GraphCanvasToggleState`, `keyboardNavigation`, `EvidenceCardFonts.value(negated:)`) `rg`'d by its old, qualified name across `.agents/`, `.cursor/rules/`, `docs/*.md` and `L10n.swift` with no hit left; `scripts/check-guidance-names.py` passes (lint.sh runs it)
- [ ] Every row of **Rules this plan bends** has the user's answer, and its rule is updated (kit README, STEP-1; brief inventory, STEP-7)
- [ ] UI matches the brief inventory; no new kit primitive unless the brief marks it New
- [ ] Version bump as the header says (VERSION, core/version.go, MARKETING_VERSION together)
- [ ] This plan: Status → Landed in #N (date); a Landed note lists every difference from the plan
- [ ] deployment-plan.md: map row status; completed.md: one short paragraph of what shipped
- [ ] Brief stays in spike-19/design/ (it gates later PRs); design/README.md notes S19-09 shipped
- [ ] Domain doc updated if a rule in docs/*.md changed: canvas kit README (checkbox, Tab rule)
- [ ] PR description: what shipped, AC evidence, deviations, manual check, the Edges Real-data list
```

## 10. Manual check

On the dogfood project's 110-Subject Source, light and dark, at Regular and Wide:

1. The open row matches `cd-8` (1) and (2); AC-1.1, AC-1.2, AC-1.7.
2. AC-1.3, then AC-2.1 matches `cd-8` (3); AC-2.2 with VoiceOver.
3. With Keyboard navigation off, then on: AC-1.4, AC-1.5; AC-2.3 with VoiceOver.
4. AC-1.6, AC-1.8, AC-1.9, AC-1.10.
5. Bar 5's second half: AC-2.4.
6. Window → Canvas Kit Gallery: the Checkbox section, light and dark.

## 11. Risks and stop conditions

| Risk | Mitigation |
| --- | --- |
| The checkbox overlaps the title, error icon or "Saving" | D-5, D-10, T-4 |
| A field editor's Tab skips a view AppKit thinks cannot be a key view | D-2, T-6 |

**Stop and report if:**

- `GraphCanvasToggleView` has a caller outside the gallery and its tests.
- The checkbox cannot fit the name line at 264 pt with "Occupation" as the title (title shorter than 80 pt).
- `ObservationRowValues.observation` no longer writes `polarity`.
- Frame `cd-8` and an AC disagree.

## 12. Open questions

None.

## 13. PR

**Title:** S19-09 — A negative row
**Body:** objective in one sentence; what shipped against each US; AC evidence; deviations from the plan; manual check; `Plan: docs/deployment-plan/spike-19/prs/S19-09-negative-row.md`.
