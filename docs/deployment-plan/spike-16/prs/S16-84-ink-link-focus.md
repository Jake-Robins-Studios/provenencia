# S16-84 — A kit link takes the field focus handle

**Status:** Draft
**Spike / slice:** Spike 16 · Slice 9a — The date form
**Map row:** [`../deployment-plan.md`](../deployment-plan.md#pr-map)
**Brief:** — (no chrome change: every view draws the same; only how a host hands a link its focus changes)
**Board:** —
**Depends on:** S16-83 (landed [#1027](https://github.com/Jake-Robins-Studios/provenencia/pull/1027))
**Blocks:** —
**Branch:** `s16-84-ink-link-focus`
**Version bump:** none — a kit refactor with no change a researcher can see, no wire and no catalog change ([`docs/versioning.md`](../../../versioning.md))
**Skills to load:** [`add-ui-component`](../../../../.agents/skills/add-ui-component/SKILL.md), [`add-swift-test`](../../../../.agents/skills/add-swift-test/SKILL.md)
**Rules that bind:** `docs/design-system-layers.md`; `macos/App/DesignSystem/README.md` (Field focus, InkLink, Button, SegmentedControl rows)
**Context:** working rule "(Batch 9) A kit button takes the field focus handle"; S16-83 ship log MNT-3 ([`S16-83-date-form-condensed.ship.md`](S16-83-date-form-condensed.ship.md)); S15-42 plan D-7 ([`../../spike-15/prs/S15-42-source-date-marks.md`](../../spike-15/prs/S15-42-source-date-marks.md)), which names the same shared modifier
**Planned:** 2026-11-30 against `main` @ `679f845`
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

The kit has one way to put a host's focus handle on a control. Today `PVButton` and `PVSegmentedControl` each compose the handle by hand (`focus.apply`, `PVFieldTabClaim`, and for the button the two Return rules), and `PVInkLink` takes no handle at all, so its two hosts focus it from outside: the provenance row through `citationFocus.apply(AnyView(link))`, the Person page's Sources section through a bare `.focused(…)`. This PR adds one kit modifier, `pvFieldFocus(_:returnAction:)`, moves the two kit controls and the record links diagram's node onto it, gives `PVInkLink` a `focus:` parameter, and moves both link hosts onto it. It is the S16-83 review's MNT-3 follow-up.

**Why now.** S16-83 made the button the second hand-built copy; S15-42 (planned) would add a third for `PVCheckbox`. Its plan already names this modifier (D-7) and says S16-84 becomes one call.

**What stays.** What a researcher sees and every key's effect: the provenance sheet's Tab order, Return on a focused citation opens the Citation and not Done, Show more moves the keyboard to the first revealed citation, and the Person page's Source title link opens the Source on Return. A link stays a Tab stop only with Full Keyboard Access, as every other link in those views is.

## 2. User stories

**US-1.** As a researcher in the provenance sheet, when I reach a citation link from the keyboard, Tab, Shift-Tab and Return behave as they did before this PR.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-1.1 | Full Keyboard Access on; a value's provenance sheet with more than 50 records; Tab through the table | Focus walks the citation links, their Copy buttons, Source and Observation links and Show more in the same order as on `main` |
| AC-1.2 | Focus on a citation link; press Return | The Citation opens; the sheet's Done does not fire |
| AC-1.3 | Focus on Show more; press Return | The next page shows, and focus lands on the first revealed citation link (its focus ring shows) |

**US-2.** As a researcher on a Person page, when I focus a Source title in the Sources section and press Return, the Source opens as before.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-2.1 | Full Keyboard Access on; Person page with Sources; Tab to a Source title; Return | The Source opens at its title anchor, as on `main` |
| AC-2.2 | Full Keyboard Access on; Person page record links diagram; Tab to a node; Return | The Evidence graph opens, as on `main` |

**US-3.** As a contributor, a kit control takes a host's focus handle through one modifier.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-3.1 | `rg -n 'focus\.apply\(|\.apply\(AnyView' macos/App --glob '!**/PVFieldFocus.swift'` | No hit |
| AC-3.2 | `rg -n 'PVFieldTabClaim\(' macos/App` | Hits only in `PVFieldFocus.swift` and `PVInput.swift` |
| AC-3.3 | The date form (S16-83) in the Source date dialog: Tab from Kind, Shift-Tab from Year, Return on the focused Calendar and phrase… link | As on `main`: Year; the qualifier; the link toggles and Done does not fire |

## 3. Scope

| In | Covered by |
| --- | --- |
| `View.pvFieldFocus(_:returnAction:)` in `PVFieldFocus.swift` | STEP-1, AC-3.1 |
| `PVButton` and `PVSegmentedControl` move onto it | STEP-1, AC-3.2, AC-3.3 |
| `PVInkLink(ink:focus:action:label:)` | STEP-2 |
| `PVProvenanceRecordRow` passes `citationFocus` to the link; the `apply(AnyView…)` branch goes | STEP-3, AC-1.1 – AC-1.3 |
| `PersonSourcesSection`'s Source title passes a handle; its bare `.focused` goes | STEP-3, AC-2.1 |
| `CircularLinkDiagram`'s node takes its handle through the modifier | STEP-3, AC-3.1, AC-2.2 |
| README rows, `PVInkLink` doc, `add-ui-component` Tab line; S15-42's plan points at the modifier | STEP-4 |

| Out | Home |
| --- | --- |
| `PVCheckbox(focus:)` | S15-42 (its STEP-4 becomes one `pvFieldFocus` call) |
| `PVShowMoreRow` taking a `PVFieldFocus` or reporting its own `pvSheetTakesReturn` | not planned: it takes the host's `FocusState` binding by design |
| Other link-like controls (`PVButton(variant: .link)` hosts with no handle) | not planned |
| The diagram node's own Return rule onto `returnAction` | not planned (D-8) |
| The provenance sheet's Tab order; citation links as Tab stops without Full Keyboard Access | not planned (D-2) |
| The other bare `.focused` calls in `PersonSourcesSection` (graph, unpromote) | not planned: they are not kit links |

## 4. Current state

| Area | Where | Today |
| --- | --- | --- |
| Focus handle | `macos/App/DesignSystem/Components/Input/PVFieldFocus.swift` `PVFieldFocus`, `PVFieldTabClaim`, `PVFieldFocusModifier` | The handle and the Tab claim; no modifier composes them with the Return rules |
| Button | `macos/App/DesignSystem/Components/Button/PVButton.swift` `PVButton.focused(_:)` (private) | Hand-builds `focus.apply(AnyView(button.focusable().modifier(PVFieldTabClaim…).pvActivatesOnReturn(when: focus.isActive(), action).pvSheetTakesReturn(focus.isActive())))` |
| Segmented control | `macos/App/DesignSystem/Components/Chip/PVSegmentedControl.swift` `segment(_:)` | Hand-builds `focus.apply(AnyView(chip.focusable().modifier(PVFieldTabClaim…).onKeyPress(…)…))`; no Return rule |
| Link | `macos/App/DesignSystem/Components/InkLink/PVInkLink.swift` `PVInkLink` | No `focus:`; always `.pvActivatesOnReturn(when: true, action)` |
| Provenance row | `macos/App/DesignSystem/Recipes/ProvenanceSheet/PVProvenanceRecordRow.swift` `citationLink` | `citationFocus.apply(AnyView(link))` when a handle is given; no Tab claim, no `pvSheetTakesReturn` of its own |
| Provenance table | `…/ProvenanceSheet/PVProvenanceRecordTable.swift` `body` | Builds `PVFieldFocus($focus, equals: .citation(position))` (no order, so no neighbours); `.pvSheetTakesReturn(focus != nil)` covers citations and `.showMore` |
| Person Sources | `macos/App/Features/Conclusions/PersonSourcesSection.swift` `title` (row view, `focused: FocusState<PersonSourcesFocus?>.Binding`) | `PVInkLink(…).focused(focused, equals: .title(sourceID: row.id))` |
| Record links node | `macos/App/Features/Conclusions/CircularLinkDiagram/CircularLinkDiagram.swift` node view `body` | `focus.map { $0.apply(AnyView(button)) }`; its own `pvActivatesOnReturn(when: node.isEnabled)`; every caller's handle has no neighbours |
| Return rules | `…/ReturnActivation/PVReturnActivation.swift` `pvActivatesOnReturn(when:_:)`; `…/Panel/PVSheet.swift` `pvSheetTakesReturn(_:)` (`PVSheetReturnTakenKey` reduces with `||`) | Unchanged by this PR |
| Tests | `macos/ProvenenciaTests/PVFieldFocusTests.swift`, `PVSegmentedControlTests.swift`, `ProvenanceSheetTests.swift` | Cover the handle's pure parts; no test reaches a view modifier |

**Precedent.** S16-83 ([#1027](https://github.com/Jake-Robins-Studios/provenencia/pull/1027)) moved `PVInputTabClaim` out of `PVInput.swift` into `PVFieldFocus.swift` as `PVFieldTabClaim` unchanged; copy that move-don't-rewrite shape. S15-42's D-7 names the modifier and its `returnAction` rule; this PR uses that exact name and signature.

## 5. Decisions

| ID | Decision | Why | Rejected |
| --- | --- | --- | --- |
| D-1 | One modifier, `pvFieldFocus(_:returnAction:)` (Codebase fit): it applies the handle and `PVFieldTabClaim`; with a `returnAction` it adds `pvActivatesOnReturn(when: focus.isActive(), …)` and `pvSheetTakesReturn(focus.isActive())` | S15-42 D-7's name and rule; one composition for every kit control | A second copy in `PVInkLink`, as the scope entry forbids |
| D-2 | The modifier does not call `.focusable()`. `PVButton` and `PVSegmentedControl` keep calling it before the modifier; `PVInkLink` does not, so a link stays a Tab stop only with Full Keyboard Access | The provenance sheet's Tab order stays as today (scope entry Check); its Show more, Copy and Source links are FKA-only too | `.focusable()` inside: every citation link would become a stop without FKA while its neighbours are not |
| D-3 | `PVInkLink` gains `var focus: PVFieldFocus? = nil` between `ink` and `action`, so the memberwise init is `PVInkLink(ink:focus:action:label:)` and every caller compiles. With a handle the link calls `pvFieldFocus(focus, returnAction: action)` instead of its own `pvActivatesOnReturn(when: true, …)`; with none it is unchanged | One Return rule per link, not two stacked | Keeping both Return handlers (the inner one shadows the outer) |
| D-4 | `PVSegmentedControl`'s focus target becomes `chip(item).focusable().onKeyPress(…Space, ←, →…).pvFieldFocus(focus)`, no `returnAction` | Its Return stays the sheet's, as today; Tab claim and key handlers take different keys, so their order does not matter | Leaving it hand-built: a copy S15-42 would remove anyway |
| D-5 | `PVProvenanceRecordTable` keeps `.pvSheetTakesReturn(focus != nil)`; its comment says it is for Show more, which reports nothing of its own | The preference reduces with `||`, so the link's report and the table's agree; Show more still needs the table's | Dropping it: Return on Show more would also fire Done |
| D-6 | `PersonSourcesSection`'s title passes `PVFieldFocus(focused, equals: .title(sourceID: row.id))` | No `PVInkLink` host focuses it from outside; same binding and value, so the same focus | Leaving the bare `.focused` (a third way); out of a sheet the link's `pvSheetTakesReturn` is read by nothing |
| D-8 | `CircularLinkDiagram`'s node becomes `focus.map { button.pvFieldFocus($0) } ?? AnyView(button)`, no `returnAction` | It keeps its own enabled-only Return; with no neighbours the Tab claim adds nothing | Passing `returnAction`: Return would fire on a disabled node |
| D-7 | No new test (§8) | The change is view composition; S16-83's F-1 found no test seam for a view preference or key handler | A UI test target: the repo has none |

**Rules this plan bends.** None. Working rule "A kit button takes the field focus handle" stays true for `PVButton`; D-2 does not extend its "with or without Full Keyboard Access" to links, which the rule does not name.

## 6. Design

### Codebase fit

| New *(this PR adds)* | Kind | Closest existing | Why not reuse or extend it |
| --- | --- | --- | --- |
| `View.pvFieldFocus(_ focus: PVFieldFocus, returnAction: (() -> Void)? = nil) -> AnyView` *(new)*, `PVFieldFocus.swift` | modifier (extension func) | `PVButton.focused(_:)`, `PVSegmentedControl.segment` focus branch, `PVFieldFocusModifier` | The first two are the copies it replaces; `PVFieldFocusModifier` is "host else own focus" for fields with an own `FocusState` and takes no Tab claim or Return |
| `PVInkLink.focus` *(new property)* | param | `PVButton(focus:)` | Extends the kit's one handle to links |

Searched: `rg -n 'focus\.apply|PVFieldTabClaim|pvSheetTakesReturn|pvActivatesOnReturn\(when' macos/App`.

Sketch (the body is the button's today, lifted):

```swift
extension View {
    /// A host's focus handle on a kit control: the handle's binding and its Tab
    /// claim; with `returnAction`, Return activates the control while focused and
    /// a kit sheet's Confirm or Done gives Return up. The control calls
    /// `.focusable()` itself where it is a Tab stop without Full Keyboard Access.
    func pvFieldFocus(_ focus: PVFieldFocus, returnAction: (() -> Void)? = nil) -> AnyView
}
```

**Builds on.** `PVFieldFocus`, `PVFieldTabClaim`, `pvActivatesOnReturn(when:_:)`, `pvSheetTakesReturn(_:)`; `add-ui-component` layering (the modifier is design-system layer).
**Deletes.** `PVButton.focused(_:)` (its body becomes one `pvFieldFocus` call inline in `body`); the hand-built `focus.apply(AnyView(chip(item)…))` in `PVSegmentedControl.segment`; `PVProvenanceRecordRow.citationLink`'s `if let citationFocus … apply(AnyView(link))` branch; `PersonSourcesSection`'s `.focused(focused, equals: .title(sourceID: row.id))`; `CircularLinkDiagram`'s `$0.apply(AnyView(button))`; the README InkLink row's "leaves `.focused` and its identifiers to the caller" (identifiers stay the caller's).
**Next adds.** S15-42's `PVCheckbox(focus:)` is `.focusable().pvFieldFocus(focus)`; any later kit control that takes a handle is one call.

### Reach

None — no new path or state: each host passes the binding and value it uses today.

### Scale

None — no write, list or loop changes. The provenance table builds one handle per drawn row today; that does not change.

### Edges

- **Assumptions.** `onKeyPress` reaches a handler only when the view it is on, or a descendant, has focus; the modifier sits outside `.focusable()` and the `Button`, as `PVButton`'s does today. `PVSheetReturnTakenKey` reduces with `||`, so a link reporting `false` never clears the table's `true` (D-5).
- **Neighbors.** A link with no handle (`nil`): body unchanged, Return through its own `pvActivatesOnReturn(when: true…)`. After this PR that path is `ConclusionPictureViewer.record`'s `PVProvenanceRecordRow` (no `citationFocus`, unchanged: §10 step 6) and the `#Preview`s. A handle with no neighbours (both hosts): the Tab claim adds nothing, so Tab stays the key loop's (AC-1.1). A handle with neighbours: Tab claims as `PVButton` does (no caller yet).
- **Removed inputs.** None — no data.
- **Real data.** None — no table, seed or configuration.
- **Untrusted size.** None — no data read.

### Schema

None — no catalog change.

### Go core

None — Swift only.

### FFI

None —

### macOS

| Building block | Component | Home | Notes |
| --- | --- | --- | --- |
| Focus composition | `pvFieldFocus` *(new)* | `macos/App/DesignSystem/Components/Input/PVFieldFocus.swift` | D-1, D-2 |
| Link with a handle | `PVInkLink(ink:focus:action:label:)` | `…/Components/InkLink/PVInkLink.swift` | D-3. `body` builds the styled `Button` once as `let link`, then `if let focus { link.pvFieldFocus(focus, returnAction: action) } else { link.pvActivatesOnReturn(when: true, action) }`; `#Preview` unchanged |
| Button | `PVButton` | `…/Components/Button/PVButton.swift` | `let control = if let focus { button.focusable().pvFieldFocus(focus, returnAction: action) } else { AnyView(button) }`; the `iconOnly` / `flushLeading` branch after it is unchanged |
| Segmented focus target | `PVSegmentedControl.segment` | `…/Components/Chip/PVSegmentedControl.swift` | D-4 |
| Citation link | `PVProvenanceRecordRow.citationLink` | `…/Recipes/ProvenanceSheet/PVProvenanceRecordRow.swift` | `PVInkLink(ink: …, focus: citationFocus, action: …)`; the accessibility label and identifier stay after it; `citationLink` may stop being `@ViewBuilder` |
| Source title link | `PersonSourcesSection` row `title` | `macos/App/Features/Conclusions/PersonSourcesSection.swift` | D-6 |
| Diagram node | node view `body` | `macos/App/Features/Conclusions/CircularLinkDiagram/CircularLinkDiagram.swift` | D-8 |

States: unchanged. Accessibility: labels, identifiers and focus rings unchanged.

### Strings

None — no copy.

## 7. Steps

**STEP-1 — One focus modifier; the button and the segmented control use it.**
Files: `PVFieldFocus.swift`, `PVButton.swift`, `PVSegmentedControl.swift`. Skill: `add-ui-component`.
Do: D-1, D-2, D-4 and the Button row of macOS. Update `PVFieldFocus`'s and `PVFieldTabClaim`'s doc comments to name `pvFieldFocus` as the way a control takes a handle, and `PVButton`'s doc paragraph on `focus` to say the same.
Check: the app builds; `PVFieldFocusTests` and `PVSegmentedControlTests` pass (`xcodebuild test` as `scripts/check-pr.sh` runs it).

**STEP-2 — The link takes a handle.**
Files: `PVInkLink.swift`. Skill: `add-ui-component`.
Do: D-3. Rewrite the doc comment: Return activates it; a host hands it focus through `focus:` (Tab claim, Return, and inside a kit sheet Return taken from Confirm and Done); it stays a Tab stop only with Full Keyboard Access; its caller names it and sets identifiers.
Check: the app builds with no caller changed.

**STEP-3 — Both hosts pass their handle.**
Files: `PVProvenanceRecordRow.swift`, `PVProvenanceRecordTable.swift` (comment only, D-5), `PersonSourcesSection.swift`, `CircularLinkDiagram.swift`.
Do: macOS rows Citation link, Source title link and Diagram node; D-5, D-6, D-8.
Check: AC-3.1 and AC-3.2 commands; `ProvenanceSheetTests` pass.

**STEP-4 — Docs**
Files: `macos/App/DesignSystem/README.md` (Field focus row: `PVInkLink` among the takers and `pvFieldFocus` as the one composition; InkLink row: takes the handle, drop "leaves `.focused`"; Button and SegmentedControl rows if they describe the hand-built wrap), `.agents/skills/add-ui-component/SKILL.md` (the "When Tab must move from a field that claims Tab" line lists `PVInkLink`, and says a new control takes a handle through `pvFieldFocus`), `docs/deployment-plan/spike-15/prs/S15-42-source-date-marks.md` (D-7, Codebase fit, Deletes, STEP-4: `pvFieldFocus` landed in S16-84; only `PVCheckbox` is left), `docs/deployment-plan/spike-16/completed.md`, `docs/deployment-plan/spike-16/deployment-plan.md` (S16-84 map row), this plan (status).
Do: per the Definition of done.
Check: `python3 scripts/check-plan-docs.py docs/deployment-plan/spike-15/prs/S15-42-source-date-marks.md` reports no errors; links resolve.

Commits: one per step. Subjects: "Give kit controls one way to take a host's focus handle.", "Let a kit link take the field focus handle.", "Hand the provenance and Person page links their focus through the link.", "Record S16-84 in the kit docs and the plans."

## 8. Tests

None new (D-7). Every AC is a command (AC-3.1, AC-3.2) or a §10 line.

Must stay green: everything `scripts/check-pr.sh` runs; most at risk: `PVFieldFocusTests`, `PVSegmentedControlTests`, `ProvenanceSheetTests`, and the S16-83 date form tests (`DateValue*Tests`).

## 9. Definition of done

```
- [ ] Every AC in §2 is true: the command output or manual check line for each
- [ ] scripts/check-pr.sh prints check-pr: PASS (gofmt, go vet, go test, Xcode tests with no Swift warning, catalog and plan-doc checks)
- [ ] No Out line was implemented; no code outside §4 / §6 was refactored
- [ ] No new user-facing copy
- [ ] Sweep: rg -n 'PVButton\.focused|leaves .\.focused' .agents .cursor/rules docs/*.md macos/App/DesignSystem/README.md docs/deployment-plan/spike-15/prs/S15-42-source-date-marks.md has no hit; `scripts/check-guidance-names.py` passes (check-pr runs it)
- [ ] UI unchanged: no new kit primitive beyond the modifier
- [ ] Version: none
- [ ] This plan: Status → Landed in #N (date); a Landed note lists every difference from the plan
- [ ] deployment-plan.md: map row status; completed.md: one short paragraph of what shipped
- [ ] S15-42's plan points at pvFieldFocus (STEP-4)
- [ ] PR description: what shipped, AC evidence, deviations, manual check
```

## 10. Manual check

The implementer cannot run this from a Linux or agent session; it reports the AC-3.1 and AC-3.2 command output and the green suites, and the user runs §10 before merge, as for S16-83. Turn on Full Keyboard Access (System Settings → Keyboard → Keyboard navigation). Run once on `main` and once on the branch, and compare.

1. Open a Person with a value backed by more than 50 records (the S11-21 large fixture, or any value whose provenance sheet shows Show more). Open its provenance sheet. Tab through the first records: note the order (AC-1.1).
2. Tab to a citation link; press Return. The Citation opens and the sheet does not close through Done (AC-1.2).
3. Reopen the sheet; Tab to Show more; press Return. The next page shows and the first new citation link has the focus ring; press Return: its Citation opens (AC-1.3).
4. On the Person page, Tab to a Source title in the Sources section; press Return. The Source opens (AC-2.1). Tab to a node of the record links diagram; press Return. Its Evidence graph opens (AC-2.2).
5. Open a Source's date dialog. Tab from Kind lands on Year; Shift-Tab from Year lands on the qualifier; Tab to Calendar and phrase…, press Return: it toggles and the dialog stays open (AC-3.3).
6. Open a picture in the Person page's picture viewer; Tab to its record's citation link; press Return. The Citation opens, as on `main`.

## 11. Risks and stop conditions

| Risk | Mitigation |
| --- | --- |
| The segmented control's Space or arrows stop working after the reorder (D-4) | `PVSegmentedControlTests`; §10 step 5 |
| `pvFieldFocus` returns `AnyView` and costs the provenance table at scale | `apply` already wrapped each handled control in `AnyView`; only a link with a handle now returns one |

**Stop and report if:**

- `pvFieldFocus` already exists on `main` (S15-42 landed first): this plan needs a refresh.
- On `main`, `PVButton.focused(_:)` or the `PVSegmentedControl` focus branch is not the composition §4 quotes.
- §10 steps 1–5 differ between `main` and the branch, or a key does nothing on the branch that worked on `main`.
- Return on a focused citation link fires Done on the branch.

## 12. Open questions

None.

## 13. PR

**Title:** S16-84 — A kit link takes the field focus handle
**Body:** objective in one sentence; what shipped against each US; AC evidence; deviations from the plan; manual check; `Plan: docs/deployment-plan/spike-16/prs/S16-84-ink-link-focus.md`.
