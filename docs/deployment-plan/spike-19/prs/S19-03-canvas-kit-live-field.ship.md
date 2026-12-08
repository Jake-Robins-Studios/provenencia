# Ship log — S19-03 Canvas kit: live-item host, field and focus ring

**Plan:** [`S19-03-canvas-kit-live-field.md`](S19-03-canvas-kit-live-field.md) · **Branch:** `s19-03-canvas-kit-live-field` · **PR:** #1200
**State:** ready

## Round 0 — implement
Head `06abc00e2`. Gate PASS (orchestrator run). Report deviations: version 0.75.5 not 0.75.4 (main moved; four `MARKETING_VERSION` lines); `GraphCanvasLiveContentView` not `final` (gallery subclasses it); one-stop loop leaves `nextKeyView` nil; gallery model wires pointer directly instead of `.onChange`; disabled-input test does not assert `makeFirstResponder`'s return; Status form `Landed in #1200 (2026-12-07)`; one extra doc-comment fix on `GraphCanvasItem`.

## Round 1 — review
Reviewers: CON, MNT, UX, SEC+PRF (route-reviewers: all RUN). SEC+PRF: no findings.

| ID | Lens | Severity | Title | Decision | Evidence / reason |
| --- | --- | --- | --- | --- | --- |
| UX-1, CON-2 | UX, CON | major | One-stop live content: Tab ends editing, ring disappears while the caret stays; one stop's `nextKeyView` is nil, not itself as D-9's "last → 0" loop says | Fix now → F-1 | UX probe shows `textDidEndEditing` fires with no new `becomeFirstResponder`; `closeLoop` guard read at head. Fix round runs the one-stop test red first |
| MNT-1 | MNT | major | `leave(_:)` repeats `update`'s rebuild steps | Fix now → F-2 | verified: `GraphCanvasItemLayer.swift` `update` changed-model branch and `leave` both remove, insert, set `views`/`models`, `place` |
| MNT-2 | MNT | minor | Live sizing expression twice (`applyLive`, `enter`) | Fix now → F-3 | verified: identical `resizeContent(to: liveContentSize(…))` calls |
| MNT-3 | MNT | minor | Canvas input copies `PVInputChrome.borderColor`; text inset 8 vs design system's 10 | Fix now → F-4 | verified: `GraphCanvasInputView.swift:98`, `GraphCanvasInput.swift:34`, `PVInput.swift:9,62`. Same-pass cleanup; D-11 settles the inset |
| MNT-4, MNT-8 | MNT | minor | Key char/code pairs repeated at every `pressKey` call; three test files build the same `GraphCanvasInputView` | Fix now → F-5 | same-pass cleanup: this PR adds the copies |
| CON-1 | CON | minor | A → B → A test checks only rebuild count, not the rest of AC-1.4 | Fix now → F-6 | verified: `liveABAIsNotRebuilt` asserts identity and count only |
| MNT-7 | MNT | nit | Skill and design-system doc say "live-item host" lives in `Kit/` | Fix now → F-7 | stale doc lines this PR adds; host is in `GraphCanvas/` (D-1) |
| UX-2 | UX | nit | Kit README does not say what one-stop Tab does | Fix now → F-1 | documents F-1's behavior |

Nits (logged): `MNT-5 · GraphCanvasItemView.swift:281 · frameSize(for:) made internal, no outside caller` · `MNT-6 · GraphCanvasInput.swift:37 · ringMargin repeats GraphCanvasFocusRing.width` · `CON-3 · GraphCanvasLiveItemHostedTests.swift:98 · responder! force-unwrap`

### Fix plan 1
**F-1 — A one-stop live content keeps focus and its ring on Tab** (from UX-1, CON-2, UX-2)
Files: `GraphCanvas/Kit/GraphCanvasInputView.swift`, `GraphCanvas/Kit/GraphCanvasLiveContentView.swift`, `GraphCanvas/Kit/README.md`, `macos/ProvenenciaTests/GraphCanvasLiveContentHostedTests.swift`. Skill: `add-swift-test`.
Failing test first: `GraphCanvasLiveContentHostedTests.tabWithOneStopStaysInTheContent` — one input in the content view, focus stop 0, `pressKey` Tab; expect the first responder is still the input's field editor, the input's `state.isFocused` and `state.showsRing` are true.
Do: `closeLoop` closes a single stop on itself (`stops[0].nextKeyView = stops[0]`), per D-9's "last → 0"; drop the Landed-note line that recorded the nil. In `GraphCanvasInputTextField.textDidEndEditing`, after `super`, report `onFocusChange?(currentEditor() != nil)` instead of `false`. Kit README: one sentence saying Tab on a one-stop card stays in its field.
Check: the test passes; T-7 still passes.

**F-2 — One rebuild helper in the item layer** (from MNT-1)
Files: `GraphCanvas/GraphCanvasItemLayer.swift`.
Do: add a private `rebuild(_ item: GraphCanvasItem, replacing old: GraphCanvasItemView) -> GraphCanvasItemView` that removes `old`, inserts `item.makeView()` at its stack position, and records `views` and `models`. Call it from `update`'s changed-model branch and from `leave`; `leave` keeps `place` and `settlePreview` beside the call.
Check: `grep -n "removeFromSuperview" GraphCanvasItemLayer.swift` shows the rebuild only in the helper (plus `update`'s removal of dropped ids); `GraphCanvasItemLayerTests` pass.

**F-3 — One live-sizing helper** (from MNT-2)
Files: `GraphCanvas/GraphCanvasItemLayer.swift`.
Do: private `sizeLive(_ live: GraphCanvasLive, view: GraphCanvasItemView)` holding the `resizeContent(to: liveContentSize(height:built:))` call; `enter` and `applyLive`'s height branch call it.
Check: `grep -c "liveContentSize(" GraphCanvasItemLayer.swift` prints 1.

**F-4 — The canvas input takes its border rule and inset from `PVInputChrome`** (from MNT-3)
Files: `DesignSystem/Components/Input/PVInput.swift`, `GraphCanvas/Kit/GraphCanvasInputView.swift`, `GraphCanvas/Kit/GraphCanvasInput.swift`.
Do: make the border rule `static func borderColor(focused: Bool, invalid: Bool) -> Color` on `PVInputChrome`; its instance property calls it; `GraphCanvasInputView.draw` calls it with `invalid: false`. Set `GraphCanvasInputLayout.paddingX = PVInputChrome.horizontalInset` (D-11: the design system's input look).
Check: `grep -rn "borderFocus : PVColor.borderDefault" macos/App` prints only the static func's line; build and tests pass.

**F-5 — Named test keys and one canvas-input fixture** (from MNT-4, MNT-8)
Files: `macos/ProvenenciaTests/HostedWindow.swift`, `GraphCanvasInputHostedTests.swift`, `GraphCanvasLiveContentHostedTests.swift`, `GraphCanvasLiveItemHostedTests.swift`, `ConclusionAnchorRestoreTests.swift`.
Do: add `enum TestKey { case return, tab, shiftTab, escape }` holding characters, key code and modifiers, and `pressKey(_ key: TestKey, in:)` beside the raw overload (keep the raw one for `SourcesOutlineHostedTests`' arrow map). Move every Return, Tab, Shift-Tab and Escape call onto it. Add one test-side `makeCanvasInput(label:width:)` that the three canvas hosted-test files use instead of their copies.
Check: `grep -rnE 'keyCode: (36|48|53)' macos/ProvenenciaTests` prints only `TestKey`'s lines; tests pass.

**F-6 — Finish the A → B → A assertions** (from CON-1)
Files: `macos/ProvenenciaTests/GraphCanvasItemLayerTests.swift`.
Failing test first: none expected to fail; this closes AC-1.4's gap.
Do: in `liveABAIsNotRebuilt`, also assert `first.subviews.isEmpty` and `first.contentSize == CGSize(width: 100, height: 80)`; have `SizedView` count paints and assert the count rose after `updateLayer()`.
Check: test passes.

**F-7 — Name the live content view, not the host, in the docs** (from MNT-7)
Files: `.agents/skills/add-ui-component/SKILL.md`, `docs/design-system-layers.md`.
Do: "the live-item host" → "the live content view" where these lines place it in `Kit/`.
Check: `rg "live-item host" .agents docs/design-system-layers.md` finds no `Kit/` placement; scripts/check-pr.sh PASS.

## Round 1 — fix
Head `1fe5a090a`. Gate PASS (orchestrator run). F-1 to F-7 done; F-1's one-stop test ran red first. Deviations: `rebuild` takes the stack; F-3's grep also hits a doc comment; `PVInputChrome.horizontalInset` made `nonisolated`. Open from F-4: `PVTextArea.swift:39` and `PVSelect.swift:414` still hold the same border expression (the same-pass cleanup covers every copy; my fix plan's grep missed them) → Fix plan 2.

## Round 2 — review
Reviewers: CON, MNT, UX (each had a Fix-now major in round 1). SEC+PRF not re-sent (no findings).
Resolved: UX-1/CON-2 (CON, UX), UX-2 (UX), MNT-1 (MNT). Orchestrator read the fix commits: MNT-2 Resolved (`sizeLive`, one call), MNT-3 Resolved for the canvas input (`PVInputChrome.borderColor`, `paddingX = horizontalInset`) but two design-system copies remain, MNT-4/8 Resolved (`TestKey`, `makeCanvasInput`), MNT-7 Resolved, CON-1 Not resolved in full (CON: the repaint check passes even without `invalidatePaint`, since the view never painted before).
No new blockers.

| ID | Lens | Severity | Title | Decision | Evidence / reason |
| --- | --- | --- | --- | --- | --- |
| MNT-3 (rest) | MNT | minor | `PVTextArea.swift:39`, `PVSelect.swift:414` still copy the border rule | Fix now → F-8 | grep at `1fe5a090a`; same-pass cleanup covers every copy |
| CON-4 | CON | minor | F-1's `currentEditor() != nil` runs on multi-stop Tab too; no test checks the ring leaves the old stop (AC-2.3) | Fix now → F-9 | small test addition; a red result there would be a blocker |
| CON-1 (rest) | CON | minor | Repaint assertion is vacuous | Fix now → F-10 | `GraphCanvasItemView.swift` `updateLayer` paints when `image == nil` |

### Fix plan 2
**F-8 — The remaining border-rule copies call `PVInputChrome.borderColor`** (from MNT-3)
Files: `DesignSystem/Components/TextArea/PVTextArea.swift`, `DesignSystem/Components/Select/PVSelect.swift`.
Do: replace both `if isInvalid { return PVColor.danger }; return isFocused ? PVColor.borderFocus : PVColor.borderDefault` bodies with `PVInputChrome.borderColor(focused: isFocused, invalid: isInvalid)`.
Check: `grep -rn "borderFocus : PVColor.borderDefault" macos/App` prints only `PVInput.swift`'s line; scripts/check-pr.sh PASS.

**F-9 — Multi-stop Tab moves the ring** (from CON-4)
Files: `macos/ProvenenciaTests/GraphCanvasLiveContentHostedTests.swift`.
Failing test first: in `tabCyclesTheStopsAndWraps`, after the first Tab, `#expect(!rig.inputs[0].state.showsRing && rig.inputs[1].state.showsRing)` and `#expect(!rig.inputs[0].state.isFocused)`. If it fails, stop and report: do not change the fix.
Check: test passes.

**F-10 — A real repaint check for A → B → A** (from CON-1)
Files: `macos/ProvenenciaTests/GraphCanvasItemLayerTests.swift`.
Do: in `liveABAIsNotRebuilt`, call `first.updateLayer()` once before `layer.live = nil` and record `paints`; after leaving, call `updateLayer()` again and assert `paints` rose.
Check: test passes; scripts/check-pr.sh PASS.

## Round 2 — fix
Head `7c5f7df4d`. Gate PASS (orchestrator run, `origin/main` unchanged since the branch was cut). F-8, F-9, F-10 done; F-9's assertions passed first time (the F-1 fix needed no change). `grep -rn "borderFocus : PVColor.borderDefault" macos/App` prints only `PVInput.swift`.

## Result
Gate PASS · open: none · follow-ups: none · to user: —

## User round 1 — quick fix
Batch: USR-1 (user, 2026-12-07). Path chosen by the user: quick fix.

| ID | Note | Decision |
| --- | --- | --- |
| USR-1 | Live Test item opened with two inputs; Return from the first added a third at the bottom and the caret skipped the empty second. A card never opens with two fields, so build it that way | Fixed in `db3a81c73`: gallery opens with one input; Return inserts below the input it was pressed in and focuses it; inputs restacked and relabelled in tab order. Plan manual check 2 and Landed note updated. No test reaches the Debug-only gallery; manual check 2 covers it |

Gate PASS at `db3a81c73`.

## Cost
Plan: 5,797 words (check-plan-docs info line).

| Round | Agent | Model | Tokens |
| --- | --- | --- | --- |
| 0 | implementer | sonnet | 225k |
| 1 | CON | opus | 102k |
| 1 | MNT | opus | 104k |
| 1 | UX | opus | 71k |
| 1 | SEC+PRF | opus | 64k |
| 1 | implementer (fix) | sonnet | 101k |
| 2 | CON | opus | 50k |
| 2 | MNT | opus | 41k |
| 2 | UX | opus | 31k |
| 2 | implementer (fix) | sonnet | 71k |
| U1 | orchestrator (quick fix) | — | — |
| | **Total** | | **860k** |
