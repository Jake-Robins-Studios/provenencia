# S20-49 — A dropdown's click does not move the focus

**Status:** Landed in #1347 (2026-12-19)
**Landed:** built on `ac7af5710`. Differs from the plan in review round 1 F-1: `PVPopupOptions.swallowsOtherKeys` (`PVSelect` passes it), so an open select swallows the keys it does not take (a new `PVPopupInput.otherKey` and `PVPopupDecision.swallow`; Tab and ⌘/⌃ shortcuts pass). Also `import SwiftUI` in `PVSelectSession.swift`, for `PVSelectKey.init?(_ key: KeyEquivalent)`.
**Spike / slice:** Spike 20 · Batch 28 — A dropdown's click does not move the focus
**Map row:** [`../deployment-plan.md`](../deployment-plan.md#pr-map)
**Brief:** — (no chrome change: the trigger and the menu draw as today; only focus and key routing change)
**Board:** —
**Depends on:** —
**Blocks:** —
**Branch:** `s20-49-select-focus`
**Version bump:** patch — a behaviour fix in a kit control ([`docs/versioning.md`](../../../versioning.md))
**Skills to load:** [`add-ui-component`](../../../../.agents/skills/add-ui-component/SKILL.md), [`add-swift-test`](../../../../.agents/skills/add-swift-test/SKILL.md)
**Rules that bind:** `.cursor/rules/macos-client.mdc`, `.cursor/rules/design-system-layers.mdc`, `.cursor/rules/swift-tests.mdc`
**Context:** working rules "(Batch 28) The dropdown keeps the kit's menu", "(Batch 28) A click opens a dropdown without moving the focus, and an open menu takes the keys"; `macos/App/DesignSystem/README.md` "The Select contract"; [`docs/deployment-plan/spike-19/keyboard-regions.md`](../../spike-19/keyboard-regions.md)
**Planned:** 2026-12-19 against `main` @ `1ef222ecc`
**Review:** [`S20-49-select-focus.review.md`](S20-49-select-focus.review.md) — Fits with changes, Ready with changes; 2 rounds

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

A click on a dropdown (`PVSelect`) opens its menu and moves the keyboard focus nowhere, as a click on a Mac popup button does. While the menu is open it takes its keys from the popup's event watcher, whatever holds the focus. A keyboard user who Tabbed to a dropdown keeps the focus on it through a pick, an Escape and a reopen. When Promote's record search closes, its row's target menu takes the focus back through `FocusClaim`.

**Why now.** The user's report (2026-12-19): picking a target low on a long Promote page jumps the page to the first row. A focus log traced it: after a launch, the click on Brother 2's menu made the window's root view the first responder and focused nothing; the next click, on Sister 1's menu, ended with SwiftUI focusing row 1's target menu (the page's first stop, `page/0`), which scrolled the page and closed Sister 1's menu. In another run the focus left a Tabbed-to menu about 60 ms after it closed. Every one of the 11 `PVSelect` call sites has the same code path.

**What stays.** The trigger's and the menu's look, rich rows, placement, the closed-trigger keys, VoiceOver's reads, and every other popup (`PVComboBox`, `PVPopupList`, action and right-click menus).

## 2. User stories

**US-1.** As a researcher using the mouse, when I click a dropdown and pick an option, nothing else on the page moves, so I keep my place.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-1.1 | Fresh launch; Promote on a graph whose rows overflow; scroll to the last rows; click a row's target menu | The menu opens and stays open; the page does not scroll; no focus ring appears |
| AC-1.2 | AC-1.1, then click an option | The row takes that target; the page does not scroll; no focus ring appears |
| AC-1.3 | A `PVInput` holds the focus; click a dropdown elsewhere, pick | The input keeps the focus; its text is unchanged |

**US-2.** As a keyboard user, when I Tab to a dropdown and use its menu, the focus stays on that dropdown.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-2.1 | Tab to a row's target menu; Space; ↓; Return | The row takes the next option; the ring stays on that menu |
| AC-2.2 | AC-2.1, then Space | The menu opens again |
| AC-2.3 | Menu open; Escape | The menu closes, the value is the one it had when it opened, the ring stays |
| AC-2.4 | Promote, a row near the end: choose Find another record… in its target menu, type, pick a hit with the mouse; again, closing with Escape | Each time the ring is on that row's target menu and the page has not moved |

**US-3.** As a researcher who opened a menu with the mouse, the keyboard works in it.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-3.1 | Open with a click; ↓ ↓ Return | The option two below the committed one is committed; the menu closes |
| AC-3.2 | Open with a click on a Date editor's month menu (—, January … December) set to —; type `J` `J` | The highlight walks January, then June; nothing is committed |
| AC-3.3 | Open with a click while a `PVInput` holds the focus; type `a` | The input's text is unchanged; the highlight moves to the first option starting with A |
| AC-3.4 | Open with a click; Escape | The menu closes with the value it had when it opened |
| AC-3.5 | Open with a click inside a sheet; Return, then a second Return | The first commits the highlight and closes the menu; the sheet's default button does not run on the first |

**US-4.** As a VoiceOver user, the dropdown reads as before.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-4.1 | VoiceOver on; open a dropdown; ↓ | VoiceOver reads the highlighted option, as before this PR |

## 3. Scope

| In | Covered by |
| --- | --- |
| `PVSelect` writes no focus when its menu opens or toggles | STEP-2, AC-1.1, AC-1.2, AC-1.3 |
| The open menu's keys reach `PVSelectSession` through `.pvPopup`'s watcher | STEP-1, STEP-2, AC-3.1–AC-3.5 |
| `.pvPopup`'s watcher maps Space | STEP-1, AC-2.1 (Space commits in an open menu) |
| Promote's record-search hand-back claims the focus through `FocusClaim` | STEP-3, AC-2.4 |
| Kit README "The Select contract" and the Select row; `PVPopupOptions` and `pvContextMenu` comments | STEP-4 |

| Out | Home |
| --- | --- |
| A native `NSPopUpButton` or `NSMenu` | not planned (Batch 28 working rule) |
| Tab while a menu is open (today it moves the focus and leaves the menu open) | not planned |
| `PVComboBox`, `PVPopupList` and the AppKit field list (`.popupList`) | not planned: their text field holds the focus and keys by design |
| The scroll a fallback focus causes on a marked stop | [#1340](https://github.com/Jake-Robins-Studios/provenencia/pull/1340) |
| Kit controls other than `PVSelect` that take focus on a click | not planned |

## 4. Current state

| Area | Where | Today |
| --- | --- | --- |
| Focus on open | `macos/App/DesignSystem/Components/Select/PVSelect.swift` `focusTrigger()`, called in `toggleMenu()` and in `.onChange(of: session.isOpen)` | Writes the host's `PVFieldFocus` (or `ownFocus`) as the menu opens; on a window with nothing focused it misses, and SwiftUI then focuses the page's first stop |
| Open menu's keys | `PVSelect.body` `.pvContextMenu(… options: PVPopupOptions(keysStayInField: true))`; `handleTriggerKey(_:)`; `handleMoveCommand(_:)` | Keys reach `PVSelectSession.handleKey` only through the focused trigger's `onKeyPress` / `onMoveCommand`; an unfocused open menu takes no keys |
| Context menu keys | `macos/App/DesignSystem/Components/ContextMenu/PVContextMenu.swift` `PVContextMenuPresenter.handleKey(_:)`, `pvContextMenu(_:keyboard:options:content:)` | Feeds the watcher's keys to `PVContextMenuKeyboard`; no way to hand them to a caller |
| Watcher | `macos/App/DesignSystem/Components/Popup/PVPopup.swift` `PVPopupDecision.decide`, `PVPopupInput.keyEquivalent`, `PVPopupWatcherView.arm()` | With `keysStayInField` false it watches `keyDown`, closes on Escape (consumed) and hands ↑/↓, Home/End, Return and letters to `onKey`; Space (key code 49) is not mapped |
| Session | `macos/App/DesignSystem/Components/Select/PVSelectSession.swift` `handleKey(_:now:)`, `PVSelectKey` | Open keys: move highlight, type-select highlight, Space/Return commit, Escape restore; right as is |
| Record-search hand-back | `macos/App/Features/Promote/PromoteView.swift` `PromoteAlignmentRow`, `.onChange(of: model.recordSearch?.subjectID)` | Writes `targetFocus = true` once, a turn after the search unmounts; at that moment nothing holds the focus, the state in which `PVSelect`'s own one-time write missed |
| Callers | `PVTable.swift`, `DateValueEditorForm.swift`, `NameValueEditorForm.swift`, `PromoteView.swift`, `EvidenceGraphMoveForm.swift`, `EvidenceGraphArtifactSelect.swift`, `SourcesListView.swift`, `SourceTypeFormatsSection.swift`, `CitationComposerEvidenceColumn.swift`, `MetadataDetailPane.swift`, `OnboardingOpenPicker.swift` | Unchanged by this PR |
| Tests | `macos/ProvenenciaTests/PVPopupTests.swift` `mapsKeys`, `decidesEveryRow`; `PVSelectSessionTests.swift`; `PVContextMenuTests.swift` | Cover the decision table, key mapping and session keys; nothing covers a caller's key handler |

**Precedent.** Action and right-click menus (`.pvRightClickMenu`, the history menu in `PVContextMenu.swift`) already take every key through the watcher with no focus on their anchor. Copy that route; the only difference is the handler, which feeds `PVSelectSession` instead of `PVContextMenuKeyboard`.

## 5. Decisions

| ID | Decision | Why | Rejected |
| --- | --- | --- | --- |
| D-1 | Remove `focusTrigger()` and both calls. A click opens the menu and writes no focus; keyboard opens come from an already focused trigger | Working rule (Batch 28); a Mac popup button takes no focus on a click | Writing focus through `FocusClaim` — still a programmatic write on a mouse flow |
| D-2 | `PVSelect` drops `keysStayInField`; `.pvContextMenu` gains `onKey` (Codebase fit), which when set takes the watcher's keys in place of `PVContextMenuKeyboard`. `keyboard` then carries only the rows' highlight: `presentMenu` builds it as `PVContextMenuKeyboard(itemCount: options.count, activeIndex: session.highlightIndex)`, with no titles | One key model for the select, `PVSelectSession`, which VoiceOver's reads and the trigger already use | Letting `PVContextMenuKeyboard` drive an open select — a second highlight that Return and Space would disagree with |
| D-3 | The presenter owns the deferral: `onKey` returns the work for a key it takes, or nil; the presenter checks `onKey` before its `keyboard` guard, answers `.handled` and runs the work in `DispatchQueue.main.async`, as its other branches do. `handleKey`'s `.move` and `.activate` branches take the same shape. `PVSelect`'s `onKey` returns nil while `isDisabled` or when `PVSelectKey(_:)` is nil, else `{ applySession { $0.handleKey(key) } }` | One place defers a write past the event monitor, as `handleKey` does today; a taken key never reaches a field focused elsewhere (AC-3.3) | Each caller deferring on its own — the next caller can forget |
| D-4 | `PVPopupInput.keyEquivalent` maps key code 49 to `.space` for every popup, and to nil with ⌘ or ⌃ held, as for letters | Space commits in an open select (the Select contract) | A select-only mapping — a second key table; `PVContextMenuKeyboard` returns `.ignore` for Space, so other menus pass it on as today |
| D-5 | `handleTriggerKey` calls `PVSelectKey(press.key)` for Home, End, Escape, Space and Return; its Tab, Shift-Tab, ⌘/⌃, ↑/↓ and character branches stay as they are (the character still comes from `press.characters`) | The named keys map once; the character branch keeps today's Shift handling | Mapping characters from `press.key` — it changes type-select with Shift held |
| D-6 | Escape stays the watcher's: it closes the popup, and `.onChange(of: menuState.isPresented)` restores through `dismissRestoring()`. `PVSelectKey(.escape)` serves the trigger route only | That path already runs for a click outside; `PVPopupDecision` closes on Escape before `onKey` | Sending Escape to `onKey` — it never arrives there |
| D-7 | The record-search hand-back calls `FocusClaim.claim($targetFocus, true)` in place of `DispatchQueue.main.async { targetFocus = true }` | `FocusClaim` is the kit's write for a control that may not be on screen yet; Batch 28 allows a page's own focus handle | Leaving the one-turn write — the same miss the log showed for `PVSelect` |

**Rules this plan bends.** None.

## 6. Design

### Codebase fit

| New *(this PR adds)* | Kind | Closest existing | Why not reuse or extend it |
| --- | --- | --- | --- |
| `pvContextMenu(_:keyboard:options:onKey:content:)`'s `onKey: ((KeyEquivalent) -> (@MainActor () -> Void)?)? = nil` *(new)*, stored on `PVContextMenuPresenter` | parameter | `pvPopup(isPresented:options:onKey:)` | Extends the presenter; `PVSelect` cannot attach a second `.pvPopup` (README: never a second watcher) |
| `PVSelectKey.init?(_ key: KeyEquivalent)` *(new)*, in an extension of `PVSelectKey` in `PVSelectSession.swift` | func | the switch in `PVSelect.handleTriggerKey` | Order: ↑/↓, Home, End, Space, Return, Escape, then `.character` when `PVTypeSelectMatcher.isTypeSelectCharacter(key.character)`; else nil |

**Builds on.** `.pvPopup`'s one watcher and `PVPopupDecision`; `PVSelectSession`; the action menus' key route.
**Deletes.** `PVSelect.focusTrigger()`; the `keysStayInField: true` argument in `PVSelect`; the named-key cases of `handleTriggerKey`'s switch; the titles `presentMenu` passed to `PVContextMenuKeyboard`; the one-turn focus write in `PromoteAlignmentRow`. `PVPopupOptions.keysStayInField` stays (`.popupList` uses it).
**Next adds.** A Tab rule for an open menu would be one `PVPopupDecision` row.

### Reach

| New path or state | Destination | Checked |
| --- | --- | --- |
| An open select with no focused trigger | `PVSelectSession` open keys | Session tests cover every open key; AC-3.1–AC-3.5 |
| An open select inside a sheet | sheet Return / Escape | The watcher consumes both before the sheet (AC-3.4, AC-3.5) |
| A select whose window has nothing focused | `PVRegionEntryPoint` landings | No write, so no fallback focus (AC-1.1) |

### Scale

None — no write, list or loop changes.

### Edges

- **Assumptions.** The watcher arms one main-queue turn after open; a key in that turn, the opening Space's auto-repeat included, reaches the focused trigger as today. The watcher maps ↑/↓ with Shift or Option held, as it does for action menus. A select that turns disabled while open closes through `syncOptions`. All unchanged.
- **Neighbors.** Closed keys on a focused trigger (↑/↓ commit, type-select commit, Space/Return open) do not change: T-3. Action menus with Space: `PVContextMenuKeyboard` ignores it and the event passes, as today: T-2. The decision table gains a `.key(.space)` input: T-6.
- **Removed inputs.** None — no input is decided, excluded or deleted.
- **Real data.** None — no table or seed drives this.
- **Untrusted size.** None — no list read from outside data.

### Schema

None — no catalog change.

### Go core

None — Swift only.

### FFI

None — no engine call.

### macOS

| Building block | Component | Home | Notes |
| --- | --- | --- | --- |
| Dropdown | `PVSelect` | `macos/App/DesignSystem/Components/Select/PVSelect.swift` | D-1, D-2, D-3, D-5 |
| Floating menu | `PVContextMenuPresenter` | `macos/App/DesignSystem/Components/ContextMenu/PVContextMenu.swift` | `onKey` (D-2) |
| Watcher keys | `PVPopupInput.keyEquivalent` | `macos/App/DesignSystem/Components/Popup/PVPopup.swift` | D-4 |
| Record-search hand-back | `PromoteAlignmentRow` | `macos/App/Features/Promote/PromoteView.swift` | D-7 |
| Key mapping | `PVSelectKey` | `macos/App/DesignSystem/Components/Select/PVSelectSession.swift` | Codebase fit |

States: unchanged. Accessibility: `accessibilityAdjustableAction` and the spoken value still read `PVSelectSession`.

### Strings

None — no copy changes.

## 7. Steps

**STEP-1 — Map Space and add the menu's key handler**
Files: `PVPopup.swift`, `PVContextMenu.swift`, `PVSelectSession.swift`, `PVPopupTests.swift`, `PVSelectSessionTests.swift`. Skill: `add-swift-test`.
Do: D-4; `onKey` and the presenter's deferral (D-2, D-3); `PVSelectKey(_:)`. Write T-1, T-2, T-4, T-6 first.
Check: `scripts/test.sh swift -only-testing:ProvenenciaTests/PVPopupTests -only-testing:ProvenenciaTests/PVSelectSessionTests -only-testing:ProvenenciaTests/PVContextMenuTests` passes.

**STEP-2 — The select stops writing focus and takes keys from the watcher**
Files: `PVSelect.swift`. Skill: `add-ui-component`.
Do: D-1, D-2 (drop `keysStayInField`, pass `onKey`), D-3, D-5, D-6.
Check: `scripts/test.sh swift` passes; `rg -n 'focusTrigger' macos` has no hit.

**STEP-3 — Promote's record search hands the focus back through `FocusClaim`**
Files: `macos/App/Features/Promote/PromoteView.swift`.
Do: D-7. Keep the comment above it.
Check: `scripts/test.sh swift` passes; `rg -n 'targetFocus = true' macos/App/Features/Promote` has no hit.

**STEP-4 — Version and docs**
Files: `VERSION`, `core/version.go`, `macos/Provenencia.xcodeproj/project.pbxproj`; `macos/App/DesignSystem/README.md`; comments in `PVPopup.swift` (`PVPopupOptions.keysStayInField`, `PVPopupInput.keyEquivalent`), `PVContextMenu.swift` (`pvContextMenu`), `PVActionMenu.swift` (line 17), `PVSelectSession.swift` (`PVSelectKey`); `docs/deployment-plan/spike-20/completed.md`, the map row, this plan.
Do: bump main's `VERSION` by one patch (0.99.1 → 0.99.2 at the planning base) in the three files. README Select row: "closes through `.pvPopup`; its open menu takes the keys through the watcher". README "The Select contract": add "A click opens the menu and moves no focus; the keyboard reaches the trigger by Tab, Next Region or a page's focus handle; closing the menu leaves the focus where it was"; the Open column's keys come from the watcher whatever holds the focus. Each comment says the same route. Then the Definition of done.
Check: `scripts/lint.sh` prints `lint: PASS`; `rg -n 'keys stay (in|with) its field|focused trigger forwards|passes .keysStayInField|keysStayInField.*PVSelect' macos .agents docs --glob '!docs/deployment-plan/**'` has no hit.

Commits: one per behaviour. The subject is one full imperative sentence that says what changed for the researcher, ending in a period.

## 8. Tests

| ID | Layer | File · test | Case: input → expected | Covers |
| --- | --- | --- | --- | --- |
| T-1 | Swift | `PVPopupTests.swift` `mapsKeys` | key code 49, `" "` → `.space`; with `.command` → nil; with `.control` → nil | D-4 |
| T-2 | Swift | `PVContextMenuTests.swift` `spaceIsIgnored` *(new)* | `PVContextMenuKeyboard(itemCount: 3, activeIndex: 0, itemTitles: ["Alpha", "Beta", "Gamma"])`, `.space` → `.ignore`, `activeIndex` 0 | D-4, Edges |
| T-3 | Swift | `PVSelectSessionTests.swift` (existing closed-key tests) | unchanged → pass | D-5, Edges |
| T-4 | Swift | `PVSelectSessionTests.swift` `mapsMenuKeys` *(new)* | `.upArrow` → `.up`, `.downArrow` → `.down`, `.home`, `.end`, `.space`, `.return`, `.escape`, `"a"` → `.character("a")`, `"-"` → nil, `.tab` → nil | D-3, D-5, AC-3.1 |
| T-6 | Swift | `PVPopupTests.swift` `decidesEveryRow` | `.key(.space)`, `keysStayInField` false → `.toPopup(.space)`; true → `.pass` | D-4 |

No hosted focus test: a test needs a key window, which S19-27 D-10 rules out. US-1, US-2, AC-3.2–AC-3.5 and US-4 are manual check lines.

Must stay green: everything `scripts/gate.sh` runs. Most likely to break: `PVPopupTests`, `PVContextMenuTests`, `PVSelectSessionTests`.

## 9. Definition of done

```
- [ ] Every AC in §2 is true: test name or manual check line for each
- [ ] Every T-# in §8 exists and passes
- [ ] scripts/lint.sh prints lint: PASS before the implementer reports; the orchestrator's gate.sh --no-perf run, beside review, prints gate: PASS (no perf) (gofmt, go vet, go test, go-verify, Xcode tests with no Swift warning, catalog and plan-doc checks); the orchestrator's one full run on the head merged with main prints gate: PASS (perf.sh runs `go-perf` and `swift-perf` by what the branch changes (`scripts/perf.sh --help`))
- [ ] No Out line was implemented; no code outside §4 / §6 was refactored
- [ ] New user-facing copy is in L10n + Localizable.xcstrings; no stale strings left
- [ ] Sweep: each renamed or deleted name `rg`'d by its old, qualified name across `.agents/`, `.cursor/rules/`, `docs/*.md` and `L10n.swift` with no hit left; `scripts/check-guidance-names.py` passes (lint.sh runs it)
- [ ] Every row of **Rules this plan bends** has the user's answer, and its rule is updated
- [ ] UI matches the brief inventory; no new kit primitive unless the brief marks it New
- [ ] Version bump as the header says (VERSION, core/version.go, MARKETING_VERSION together) — or none
- [ ] This plan: Status → Landed in #N (date); a Landed note lists every difference from the plan
- [ ] deployment-plan.md: map row status; completed.md: one short paragraph of what shipped
- [ ] Brief moved to spike-N/design/archive/ and spike-N/design/README.md updated (if gated)
- [ ] Domain doc updated if a rule in docs/*.md changed: none; the kit README's Select contract (STEP-4)
- [ ] PR description: what shipped, AC evidence, deviations, manual check
```

## 10. Manual check

Use the dogfood project's census graph with Rebecca, Brother 2 and Sister 1, Keyboard navigation on (System Settings › Keyboard).

1. Quit and relaunch. Open the graph's Promote page, scroll to the last rows, click Sister 1's target menu: it opens and stays open, the page does not move, no ring shows (AC-1.1). Click New Person: the row takes it, nothing moves (AC-1.2).
2. Click Brother 2's menu, then Sister 1's: each opens where it is; the page does not jump to the first row.
3. Click into a row's research label, then click another row's target menu and type `a`: the label's text is unchanged and the highlight moves (AC-1.3, AC-3.3). Pick with Return (AC-3.1). With a Promote research label focused, click a target dropdown and press Delete, ← and →: the label's text is unchanged.
4. Tab to a target menu; Space, ↓, Return: the ring stays (AC-2.1). Space: it reopens (AC-2.2). Escape: it closes, value restored, ring stays (AC-2.3).
5. On a row near the end, choose Find another record…, type, pick a hit with the mouse: the ring is on that row's target menu and the page has not moved. Again, closing the search with Escape: the same (AC-2.4).
6. Open a month menu in a Date editor with a click; type `J` `J`: January, then June highlighted (AC-3.2). Escape: closes unchanged (AC-3.4).
7. In a sheet with a dropdown (Move Citation), open the menu with a click and press Return: the menu commits and closes, the sheet stays open (AC-3.5).
8. VoiceOver on: open a dropdown, ↓: VoiceOver reads the option (AC-4.1).

## 11. Risks and stop conditions

| Risk | Mitigation |
| --- | --- |
| The focus still drops after a Tabbed-to menu closes (the 60 ms drop seen in the log) | Manual step 4; Stop condition below |
| A caller relied on the click focusing the trigger | Manual steps 1–8 cover Promote, Dates, a sheet and VoiceOver |

**Stop and report if:**

- Manual step 4 shows the ring leaving the menu after Escape or a pick: report it with the step; the drop is then not caused by the open-time write, and the menu panel's removal needs its own look.
- A key in an open menu reaches a focused field or a sheet's default button (manual steps 3 or 6).
- `PVContextMenuKeyboard.handle(.space)` returns anything but `.ignore` (T-2).
- A caller's code reads the select's focus to decide what a click does.

## 12. Open questions

None.

## 13. PR

**Title:** S20-49 — A dropdown's click does not move the focus
**Body:** objective in one sentence; what shipped against each US; AC evidence; deviations from the plan; manual check; `Plan: docs/deployment-plan/spike-20/prs/S20-49-select-focus.md`.
