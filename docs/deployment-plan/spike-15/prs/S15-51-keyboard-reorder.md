# S15-51 — Board rows reorder by keyboard and VoiceOver

**Status:** Landed in [#1065](https://github.com/Jake-Robins-Studios/provenencia/pull/1065) (2026-11-30)
**Spike / slice:** Spike 15 · Slice 10 — Board keyboard and field help
**Map row:** [`../deployment-plan.md`](../deployment-plan.md#pr-map)
**Brief:** — (no chrome change: the only new pixels are the kit's focus ring on a focused handle, and there is no highlight; user, 2026-11-17)
**Board:** —
**Depends on:** —
**Blocks:** —
**Branch:** `s15-51-keyboard-reorder`
**Version bump:** minor, 0.63.0 (today's `VERSION`) → **0.64.0** (or the next minor after `main`'s `VERSION` when you rebase): a board's saved rows can now be reordered from the keyboard and VoiceOver, a new capability; `VERSION`, `core/version.go` and every `MARKETING_VERSION` line in `macos/Provenencia.xcodeproj/project.pbxproj` ([`docs/versioning.md`](../../../versioning.md))
**Skills to load:** [`add-ui-component`](../../../../.agents/skills/add-ui-component/SKILL.md), [`add-localized-string`](../../../../.agents/skills/add-localized-string/SKILL.md), [`add-swift-test`](../../../../.agents/skills/add-swift-test/SKILL.md)
**Rules that bind:** `.cursor/rules/macos-client.mdc`, `.cursor/rules/swift-tests.mdc`
**Context:** map scope entry [S15-51](../deployment-plan.md#s15-51--board-rows-reorder-by-keyboard-and-voiceover); design [`keyboard-reorder.md`](../keyboard-reorder.md); working rule "Reorder by keyboard in the kit, with the name editor's shortcut"
**Planned:** 2026-12-01 against `main` @ `04fb54b`
**Review:** [`S15-51-keyboard-reorder.review.md`](S15-51-keyboard-reorder.review.md) — Fits with changes — Ready with changes, two rounds; nothing open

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

## Landed

- The handle's focus ring wraps its own 20-point frame; D-3's `.padding` is left out, because it would change the row layout the board places the grip in.
- The PR's manual-check steps 1 to 6 (Tab reaching the grip inside the `List`, Option-arrows reaching the handle before the `List`, focus kept after a move, VoiceOver) were not run by the implementer; the stop conditions in section 11 rest on them.

## 1. Objective

A researcher who uses the keyboard or VoiceOver can reorder a metadata board's saved rows. Tab reaches each saved row's grip; ⌥↑ / ⌥↓ moves the row one place and focus stays on it; VoiceOver offers Move up and Move down and says where the row went ("Provider, 1 of 3"). Every board gets it at once, because the kit's `PVReorderableList` does the work and every board draws `MetadataBoardView`.

**Why now.** Saved-row order is drag-only on every board, so a keyboard or VoiceOver researcher cannot change it at all.

**What stays.** Dragging works as today and says nothing. The board model keeps one move path (`moveSaved`). Suggestions do not reorder. The name editor keeps its own move buttons. Nothing on the board looks different except the focus ring on a focused grip.

## 2. User stories

**US-1.** As a researcher at the keyboard, when a saved row's grip is focused, I press ⌥↑ / ⌥↓ to move the row one place, so that I can order a board without a pointer.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-1.1 | Source page Metadata with saved rows Provider, Film, Item; Tab until Provider's grip is focused; ⌥↓ | Order is Film, Provider, Item; Provider's grip still has the focus ring |
| AC-1.2 | Same board, Provider's grip focused at the top; ⌥↑ | Nothing moves, no write, no announcement |
| AC-1.3 | Provider first of four on a live board; ⌥↓ three times quickly; leave and reopen the Source | Provider is fourth, on screen at once and after reopening |
| AC-1.4 | Artifact sheet in add mode (a draft board), two saved rows; ⌥↓ on the first | The rows swap; nothing is written until Save; Save stores the new order |
| AC-1.5 | Focus in a suggestion's input or in a saved row's open edit; ⌥↓ | The board does not move a row (the text field keeps the key) |

**US-2.** As a VoiceOver user, on a saved row's grip, I use the Move up and Move down actions and hear the row's new place, so that I know the move happened.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-2.1 | VoiceOver on Provider's grip, first of three | Actions offer Move down only; the grip reads "Reorder Provider" |
| AC-2.2 | Run Move down | Provider is second; VoiceOver says "Provider, 2 of 3" |
| AC-2.3 | Item's grip, last of three | Actions offer Move up only |

**US-3.** As the board, when moves come faster than writes, each write starts after the previous one ends, so that a reply or a revert never undoes a later move.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-3.1 | Live board A, B, C, D; three moves of A down while the first write is still in flight | The store receives three reorder writes in order (B A C D; B C A D; B C D A); the screen shows B C D A throughout the replies and after |
| AC-3.2 | Same, the second write fails | The screen and the host's cached rows show the first write's reply (B A C D), the third write is never sent, the failure shows once |
| AC-3.3 | Draft board A, B, C; two moves of A down with the first write not yet run | The screen never shows B A C after B C A appeared |

## 3. Scope

| In | Covered by |
| --- | --- |
| `PVReorderHandle` focusable, with the kit focus ring; ⌥↑ / ⌥↓ on the focused handle; focus stays on the moved row | STEP-3, AC-1.1, AC-1.2, AC-1.5 |
| Move up and Move down accessibility actions, hidden at the ends; the handle names its row | STEP-3, AC-2.1, AC-2.3 |
| Announcement "<label>, n of m" through `AccessibilityAnnouncement` | STEP-1, STEP-3, AC-2.2 |
| `PVReorderableList` takes each row's `label`; every move goes through its `onMove` | STEP-3 |
| `OrderedWrites`, the Platform queue for optimistic writes in order | STEP-2 |
| `MetadataBoardModel.moveSaved` queues reorder writes, one per move, in order | STEP-4, AC-1.3, AC-3.1 – AC-3.3 |
| Strings in `L10n.DesignSystem`; the unused "Drag to reorder" goes | STEP-1 |
| Kit docs: `add-ui-component` checklist line, the DesignSystem README row, the list's doc comments | STEP-3, STEP-5 |

| Out | Home |
| --- | --- |
| A highlight on the moved row | not planned (refused, user 2026-11-17) |
| Batching held arrows into one write | not planned (rule "Reorder by keyboard in the kit") |
| Moving the name editor's part rows onto the kit list | [`keyboard-reorder.md`](../keyboard-reorder.md) "Stays later" |
| Reordering suggestions | [`keyboard-reorder.md`](../keyboard-reorder.md) "Stays later" |
| Moving `EvidenceGraphModel`'s position writes onto `OrderedWrites` | not planned (a group drag writes and reverts per subject; `OrderedWrites` serves one whole value) |
| The list drawing the grip itself | not planned (the row's padding places the grip; moving it changes the layout) |
| Announcing a drag | not planned (a drag is seen; today it says nothing) |
| Ordering a reorder against a `set`, `clear` or dismiss in flight on the same board | not planned (unchanged from today; the queue orders reorder writes only) |
| The handle's place in a form's listed Tab order (`PVFieldFocus(_:equals:in:)`) | not planned (S15-50 landed form Tab order; the grip is a plain Tab stop) |

## 4. Current state

| Area | Where | Today |
| --- | --- | --- |
| Handle | `macos/App/DesignSystem/Components/ReorderableList/PVReorderableList.swift` `PVReorderHandle` | Cursor and label only ("Drag to reorder"); not focusable, no keys, no actions; doc comment says "Cursor only" |
| List | same file, `PVReorderableList` | `List` + `ForEach.onMove(perform:)`; knows nothing of a row's label or neighbours; doc comment says drag only |
| Board view | `macos/App/Features/MetadataBoard/MetadataBoardView.swift` `body` (`PVReorderableList(…)` call), `savedRow` (`PVReorderHandle()`, the only one drawn) | `onMove` wraps `board.moveSaved` in a `Task`, so a second key press would read the order before the first move applied |
| Board model | `macos/App/Features/MetadataBoard/MetadataBoardModel.swift` `moveSaved(from:to:)` | Async: optimistic move, write, reply or revert. A second call can start while the first write runs; the first reply then sets the earlier order and a failure reverts over the later move |
| Host protocol | `macos/App/Features/MetadataBoard/MetadataBoardHost.swift` `didWrite(_:)` | "Applies a write's effects once the board has patched `entries`" |
| Live host | `macos/App/Features/Sources/SourcePageMetadataHost.swift` `didWrite` | The only live board; patches the session cache with its current `entries` (`SourcePageContext.applySavedMetadata`) |
| Draft host | `macos/App/Features/MetadataBoard/MetadataDraftHost.swift` `reorder(fieldIDs:)` | Sets its own `entries` to the sent order when the write runs; used by the Artifact sheet, the graph form, the composer and Copy Source |
| Newest-call queue | `macos/App/Platform/LatestCall.swift` `LatestCall` | Cancels the pending call; only the newest applies; `settle()` for tests. Wrong for writes, which must all run |
| Graph positions | `macos/App/Features/EvidenceGraph/EvidenceGraphModel.swift` `persistPositions`, `persistPositionOrRevert`, `confirmedPositions` | The same optimistic-writes-in-order shape, hand-rolled |
| List keys | `macos/App/DesignSystem/Components/List/PVList.swift` `PVListKeyboard.moveIndex(for:option:index:count:…)` | "The one list of movement keys"; there ⌥↑ / ⌥↓ jump to an end |
| Name editor | `macos/App/Features/Names/NameValueEditorForm.swift` `moveAndAnnounce(at:by:)` | The app's ⌥↑ / ⌥↓ and its announcement; its `.keyboardShortcut` is window-wide |
| Focusable kit glyph | `macos/App/DesignSystem/Components/HelpIcon/PVHelpIcon.swift` `body` | `pvFocusRing`, `focusable`, `focusEffectDisabled`, `onKeyPress`, `accessibilityElement` |
| Focus handle | `macos/App/DesignSystem/Components/Input/PVFieldFocus.swift` `PVFieldFocus.init(_:equals:in:)`, `View.pvFieldFocus(_:returnAction:alwaysFocusable:)` | Focusable without Full Keyboard Access, bound to a host `FocusState` |
| Strings | `macos/App/Platform/L10n.swift` `L10n.DesignSystem.reorderHandle` | "Drag to reorder" |
| Tests calling `moveSaved` | `MetadataBoardModelTests.swift` (`reorderFailureRevertsAndShowsFailure`, `goneOwnerWritesNoState`, `reorderKeepsAnEmptyUnsuggestedHead`), `MetadataDraftHostTests.swift` (2 calls), `MetadataDraftHostParityTests.swift` (1), `SourcePageModelTests.swift` (3), all under `macos/ProvenenciaTests/` | Each `await`s `moveSaved` |
| Test host | `MetadataBoardModelTests.swift` `TestMetadataBoardHost` | Holds only `set` and `clear`; one `reorderError` for every call |

**Precedent.** `NameValueEditorForm.moveAndAnnounce`: move, then post the new position. `PVHelpIcon`: the focusable kit glyph. `MetadataBoardView.moveFocus(_:)`: re-assert focus on the next main-queue turn. `SourceMoveModel.settleReads()` over `LatestCall.settle()`: the test hook. Do not copy the name editor's `.keyboardShortcut`.

## 5. Decisions

| ID | Decision | Why | Rejected |
| --- | --- | --- | --- |
| D-1 | The list builds each row's `PVReorderRowMoves` in a private `moves(for:)` (index by `items.firstIndex`, count `items.count`) and applies it as `.environment(\.pvReorderRowMoves, …)` on `row(item)` before `.listRowInsets`; `PVReorderHandle` reads it. `MetadataBoardView` passes `label: { $0.field.label }` and calls `board.moveSaved` directly | The feature passes nothing else; the row keeps placing its grip | The list drawing the grip — changes the row layout |
| D-2 | Two `PVListKeyboard` functions. `reorderDelta(for:modifiers:) -> Int?`: −1 for ↑, +1 for ↓, when the modifiers hold `.option` and none of shift, control, command; else nil. `reorderOffsets(index:delta:count:) -> (IndexSet, Int)?`: up `(IndexSet(i), i − 1)`, down `(IndexSet(i), i + 2)`, nil at an end. `moves(for:)` builds `moveUp` / `moveDown` from `reorderOffsets`, nil at an end | One home for list keys; the key test and the end test stay apart; `onMove` counts before removal; numeric-pad and function bits do not block | Strict `== .option` |
| D-3 | Focus: the list holds `@FocusState focusedHandle: Item.ID?`; the handle's chain is glyph → `.padding` → `.pvFocusRing(moves.focus.isActive(), cornerRadius: PVRadius.sm)` → `.pvFieldFocus(moves.focus)` → `.focusEffectDisabled()` → `.onKeyPress` → accessibility. After a move `moves(for:)` sets `focusedHandle` to the moved id on the next main-queue turn | `PVHelpIcon`'s order; the row may rebuild | — |
| D-4 | `.onKeyPress(keys: [.upArrow, .downArrow], phases: .down)` on the handle: `reorderDelta` nil → `.ignored`; else it runs `moveUp` or `moveDown` when not nil and returns `.handled` (at an end nothing happens) | Rule: bound to the focused handle | `.keyboardShortcut` — window-wide |
| D-5 | The handle is `.accessibilityElement()` with label `reorderHandleNamed(label:)` and `.accessibilityActions { }` holding a Move up and a Move down button, each only when its move exists; no trait. With no `PVReorderRowMoves` the grip is `.accessibilityHidden(true)` and not focusable | VoiceOver needs the row's name on the element that moves it | Keeping "Drag to reorder" — no caller would use it |
| D-6 | After a keyboard or VoiceOver move, `moves(for:)` posts `reorderMoved(label:position:count:)` through `AccessibilityAnnouncement.post`, before the write ends; a drag posts nothing. A failed write's page message speaks the rest | As `moveAndAnnounce`; `pvAnnounce` skips a repeated text | — |
| D-7 | `@MainActor final class OrderedWrites<Value>` (Platform, beside `LatestCall`), for one whole value written again and again: `enqueue(_ work: @escaping @MainActor () async throws -> Value, onReply: @escaping @MainActor (Value, _ isNewest: Bool) -> Void, onFailure: @escaping @MainActor (Error, _ lastSuccess: Value?) -> Void)` always starts its work on a new `Task`, after the previous write ended; newest means nothing is queued after it; after a failure the writes queued behind it never run, and `lastSuccess` is the last reply since the queue was idle; `isIdle`; `settle()` returns once idle. Its doc comment says it serves whole-value writes | One mechanism for optimistic writes in order; the Properties-page reorder reuses it. Inside, each write's `Task` awaits the previous one's `value`, the plain Swift chain | Private queue state in the model; an `AsyncStream` consumer — a long-lived task to cancel |
| D-8 | The model holds `@ObservationIgnored private let reorders = OrderedWrites<([CatalogMetadataEntry], CatalogWriteEffects)>()`, `reorderBase` and `newestOrder` (both `[CatalogMetadataEntry]`). `moveSaved(from:to:)` is synchronous, as SwiftUI's `onMove` expects (user, 2026-12-01: idiomatic Swift): when `reorders.isIdle` it sets `reorderBase` to `host.entries`; it applies the move, sets `newestOrder` and `host.entries` to it, calls `host.clearFailure()`, and enqueues `host.reorder` with its field ids. `settleReorders()` awaits `reorders.settle()` | The next key press must count from the moved order | Async move — a second press reads the old order |
| D-9 | A reply: when newest, `host.entries` = its rows, `syncDrafts()`, then `host.didWrite(effects)`; when not newest, `host.entries` is set back to `newestOrder` (a draft host's `reorder` set its own) and no `didWrite` runs | `didWrite` runs only once `entries` holds a reply, as the protocol says, so the cache never gets an unwritten order | `didWrite` per reply — caches an order nothing wrote |
| D-10 | A failure: `host.entries` = `lastSuccess`'s rows then `host.didWrite` with its effects, or `reorderBase` with no `didWrite` when there was none; then `report(error)` | The page and the cache show what the store holds | — |
| D-11 | Draft boards use the same queue; `MetadataDraftHost` is unchanged | One move path | A draft-only branch |

**Rules this plan bends.** None.

## 6. Design

### Codebase fit

| New *(this PR adds)* | Kind | Closest existing | Why not reuse or extend it |
| --- | --- | --- | --- |
| `macos/App/Platform/OrderedWrites.swift` `OrderedWrites<Value>` *(new)*: `enqueue(_:onReply:onFailure:)`, `isIdle`, `settle()` | type | `LatestCall` | `LatestCall` cancels the older call; reorder writes must all run, in order |
| `PVReorderRowMoves` *(new)*: `label: String`, `focus: PVFieldFocus`, `moveUp`, `moveDown: (@MainActor () -> Void)?` | type, in `PVReorderableList.swift` | `PVFieldFocus` | Holds one, plus the moves and label |
| `EnvironmentValues.pvReorderRowMoves` *(new)* | environment key | `\.pvFieldLabel` | Same pattern |
| `PVListKeyboard.reorderDelta(for:modifiers:)`, `reorderOffsets(index:delta:count:)` *(new)* | funcs | `PVListKeyboard.moveIndex` | That moves a selection; these move a row |
| `PVReorderableList.init(items:label:freezesHeight:onMove:row:)` | `label:` required | — | Extends the one list |
| `L10n.DesignSystem.reorderHandleNamed(label:)`, `reorderMoveUp`, `reorderMoveDown`, `reorderMoved(label:position:count:)` *(new)* | keys | `L10n.NameValue.partMoveUpLabel`, `partMoved` | Those name a name part; the kit owns its copy |
| `MetadataBoardModel.settleReorders()` *(new)* | test hook | `SourceMoveModel.settleReads()` | Same shape |
| `OrderedWritesTests.swift` *(new)* | tests | `LatestCallTests.swift` (its `Gate`) | Copy the `Gate` shape; a different type |

**Builds on.** `PVFieldFocus`, `pvFocusRing`, `AccessibilityAnnouncement`, `PVListKeyboard`, `LatestCall`'s settle pattern; `MetadataBoardHost` unchanged.
**Deletes.** `moveSaved`'s local `previous` revert; the `Task { await board.moveSaved … }` wrapper; `L10n.DesignSystem.reorderHandle` and `designSystem.reorder.handle` in `Localizable.xcstrings`.
**Next adds.** The Properties page reorder ([`properties-and-terms.md`](../../../ideas/properties-and-terms.md)) holds an `OrderedWrites`; any ordered kit list gets keyboard and VoiceOver moves by passing `label:`.

### Reach

| New path or state | Destination | Checked |
| --- | --- | --- |
| Several reorder writes queued on one board | `moveSaved` → host `reorder` | D-9, D-10; T-4 – T-8 |
| A move while a row's edit is open | `editingFieldID` stays; the row keeps its identity, as with a drag | Manual check step 5 |
| A reload (`resetIfChanged`) while writes are queued | `host.entries` takes the cache; the next reply applies per D-9 | — (as a drag today) |

### Scale

At the map's Scale (a live board of a few dozen saved rows; key repeat about 30 presses a second): one `ReorderMetadata` write per press on the Source page, run one at a time; one `didWrite` cache patch when the queue's newest reply lands, not one per write. Each press does one `Array.move` over the saved rows; `moves(for:)` finds a row's index with one scan of `items` per row. Draft boards write nothing.

### Edges

- **Assumptions.** `onMove`'s destination counts before removal (D-2; T-1). Field ids are unique per board. Each queued write sends the full order its move produced, as a drag does.
- **Neighbors.** Top up and bottom down: nil (T-1). One row: both nil. ⌥ with shift: nil. One move with an idle queue: as today's `moveSaved` (T-9).
- **Removed inputs.** A row cleared or added while writes are queued: the queued writes keep their sent order; the next reply carries the store's rows. Unchanged from today.
- **Real data.** None — no table or seed drives the rule.
- **Untrusted size.** None — the rows are the app's own.

### Schema

None — no catalog change.

### Go core

None — Swift only.

### FFI

None — the existing reorder write.

### macOS

| Building block | Component | Home | Notes |
| --- | --- | --- | --- |
| Focusable grip | `PVReorderHandle` | `PVReorderableList.swift` | D-3 – D-5 |
| Row moves, focus, announcement | `PVReorderableList` | same | D-1, D-2, D-6 |
| Write queue | `OrderedWrites` | `macos/App/Platform/` | D-7 |
| Board | `MetadataBoardView`, `MetadataBoardModel` | `Features/MetadataBoard/` | D-1, D-8 – D-11 |

States: no saved rows — no list. One row — no actions. The grip is a Tab stop without Full Keyboard Access (`pvFieldFocus`).

### Strings

| Swift | Key | English |
| --- | --- | --- |
| `reorderHandleNamed(label:)` *(new)* | `designSystem.reorder.handleNamed` | "Reorder %@" |
| `reorderMoveUp` *(new)* | `designSystem.reorder.moveUp` | "Move up" |
| `reorderMoveDown` *(new)* | `designSystem.reorder.moveDown` | "Move down" |
| `reorderMoved(label:position:count:)` *(new)* | `designSystem.reorder.moved` | "%1$@, %2$lld of %3$lld" |

Removed: `reorderHandle` (`designSystem.reorder.handle`, "Drag to reorder").

## 7. Steps

**STEP-1 — Reorder keys and strings**
Files: `macos/App/DesignSystem/Components/List/PVList.swift`, `macos/App/Platform/L10n.swift`, `macos/App/Resources/Localizable.xcstrings`, `macos/ProvenenciaTests/PVListTests.swift`, `macos/ProvenenciaTests/PVReorderStringsTests.swift` *(new)*. Skills: `add-localized-string`, `add-swift-test`.
Do: D-2; the four new strings (`reorderHandle` goes in STEP-3).
Check: T-1, T-2 pass; `python3 scripts/check-localizable-xcstrings.py` passes.

**STEP-2 — `OrderedWrites`**
Files: `macos/App/Platform/OrderedWrites.swift` *(new)*, `macos/ProvenenciaTests/OrderedWritesTests.swift` *(new)*.
Do: D-7. Tests hold a write's work on a `Gate` as `LatestCallTests` does.
Check: T-3 passes.

**STEP-3 — The list hands each row its moves; the handle takes focus, keys and actions**
Files: `PVReorderableList.swift`, `MetadataBoardView.swift`, `L10n.swift`, `Localizable.xcstrings`. Skill: `add-ui-component`.
Do: D-1's `label:`, D-3 – D-6 (the direct `moveSaved` call lands in STEP-4); rewrite both doc comments in `PVReorderableList.swift` for keyboard and VoiceOver moves and `label:`; delete `reorderHandle`.
Check: the app builds; manual check steps 1 and 4.

**STEP-4 — Queue a board's reorder writes**
Files: `MetadataBoardModel.swift`, `MetadataBoardView.swift`, and under `macos/ProvenenciaTests/`: `MetadataBoardModelTests.swift`, `MetadataDraftHostTests.swift`, `MetadataDraftHostParityTests.swift`, `SourcePageModelTests.swift`.
Do: D-8 – D-11; drop the `Task` wrapper. Every test call `await x.moveSaved(…)` becomes `x.moveSaved(…)` then `await x.settleReorders()`. `TestMetadataBoardHost` gains `holdsReorders: Bool` (each `reorder` parks after recording), `heldReorder() async` (returns once a `reorder` is parked, at once if one is) and `releaseReorder()` (resumes the parked one) and `reorderFailsOnCall: Int?` (the nth reorder throws `boom`); its `reorder` answers `entries.reordered(by: fieldIDs)`.
Check: T-4 – T-9 pass; the four test files build with no warning.

**STEP-5 — Kit docs**
Files: `.agents/skills/add-ui-component/SKILL.md` (Checklist line: "A reorderable list is `PVReorderableList` with `label:`; its rows get ⌥↑ / ⌥↓, Move up and Move down and the announcement; no row draws its own move keys"), `macos/App/DesignSystem/README.md` (ReorderableList row: keyboard and VoiceOver moves, `label:`), `docs/macos-client-patterns.md` (beside the `LatestCall` line: "Optimistic writes that must all land, in order, newest owning the screen (a reorder), hold an `OrderedWrites` (Platform).").
Check: `python3 scripts/check-guidance-names.py` passes.

**STEP-6 — Docs**
Files: `completed.md`, `deployment-plan.md` (map row), this plan (status), [`keyboard-reorder.md`](../keyboard-reorder.md) status line; `VERSION`, `core/version.go`, every `MARKETING_VERSION` in `macos/Provenencia.xcodeproj/project.pbxproj` to the header's version (one minor above `main`'s `VERSION` at rebase).
Do: per the Definition of done.
Check: links resolve; `rg -n '0\.63\.0' VERSION core/version.go macos/Provenencia.xcodeproj/project.pbxproj` finds nothing.

Commits: one per behavior ("Move a board row with Option-arrow keys and VoiceOver actions." and "Send a board's reorder writes one after another so a reply never undoes a later move.").

## 8. Tests

| ID | Layer | File · test | Case: input → expected | Covers |
| --- | --- | --- | --- | --- |
| T-1 | Swift | `PVListTests.swift` `optionArrowsGiveReorderMoves` *(new)* | `reorderDelta`: (↓, ⌥) → 1; (↑, ⌥) → −1; (↓, none) → nil; (↓, ⌥⇧) → nil; (↓, ⌥ + numeric pad) → 1; (←, ⌥) → nil. `reorderOffsets`: (0, +1, 3) → ({0}, 2); (2, −1, 3) → ({2}, 1); (0, −1, 3) → nil; (2, +1, 3) → nil; (0, +1, 1) → nil | D-2, AC-1.2 |
| T-2 | Swift | `PVReorderStringsTests.swift` `movedAnnouncementNamesThePlace` *(new)* | `reorderMoved(label: "Provider", position: 2, count: 3)` → "Provider, 2 of 3"; `reorderHandleNamed(label: "Provider")` → "Reorder Provider" | AC-2.1, AC-2.2 |
| T-3 | Swift | `OrderedWritesTests.swift` *(new)*: `runsInOrder`, `onlyTheLastIsNewest`, `failureDropsTheRestAndGivesTheLastSuccess`, `idleAgainAfterFailure` | three held writes → run 1, 2, 3, each after the last; newest only for 3; 2 fails → 3 never runs, `lastSuccess` is 1's value; a new write after it starts with `lastSuccess` nil | D-7 |
| T-4 | Swift | `MetadataBoardModelTests.swift` `quickMovesWriteInOrder` *(new)* | A B C D, reorders held; three moves of A down → entries B C D A at once; after each `heldReorder()`, `releaseReorder()` → calls B A C D, B C A D, B C D A; entries B C D A after every reply; one `didWrite`, with `entriesAtDidWrite` B C D A | AC-1.3, AC-3.1, D-8, D-9 |
| T-5 | Swift | `MetadataBoardModelTests.swift` `failedMoveRevertsToTheLastReply` *(new)* | A B C D, three moves, `reorderFailsOnCall: 2` → entries B A C D; two reorder calls; one `didWrite` with B A C D; one `showFailure` | AC-3.2, D-10 |
| T-6 | Swift | `MetadataBoardModelTests.swift` `firstFailureRevertsToTheBase` *(new)* | A B C, two moves, `reorderFailsOnCall: 1` → entries A B C; one reorder call; no `didWrite` | D-10 |
| T-7 | Swift | `MetadataDraftHostTests.swift` `draftMovesNeverShowAnOlderOrder` *(new)* | `MetadataDraftHost` A B C; two moves of A down; after each reply entries are B C A; `isChanged` true | AC-1.4, AC-3.3, D-9, D-11 |
| T-8 | Swift | `MetadataBoardModelTests.swift` `aMoveAfterAFailureStartsAgain` *(new)* | after T-5's failure, one move → written from the reverted rows; entries match its reply | D-7, D-8 |
| T-9 | Swift | the existing tests in STEP-4's files | unchanged cases, awaiting `settleReorders()` | D-8 |

Must stay green: everything `scripts/check-pr.sh` runs. Most likely to break: `MetadataBoardModelTests`, `MetadataDraftHostParityTests`, `SourcePageModelTests`.

## 9. Definition of done

```
- [ ] Every AC in §2 is true: test name or manual check line for each
- [ ] Every T-# in §8 exists and passes
- [ ] scripts/check-pr.sh prints check-pr: PASS (gofmt, go vet, go test, Xcode tests with no Swift warning, catalog and plan-doc checks)
- [ ] No Out line was implemented; no code outside §4 / §6 was refactored
- [ ] New user-facing copy is in L10n + Localizable.xcstrings; no stale strings left
- [ ] Sweep: each renamed or deleted name `rg`'d by its old, qualified name across `.agents/`, `.cursor/rules/`, `docs/*.md` and `L10n.swift` with no hit left (`reorderHandle`, `designSystem.reorder.handle`); `scripts/check-guidance-names.py` passes (check-pr runs it)
- [ ] Every row of **Rules this plan bends** has the user's answer, and its rule is updated (none)
- [ ] UI matches the brief inventory (n/a, no brief); no new kit primitive
- [ ] Version bump as the header says (VERSION, core/version.go, MARKETING_VERSION together)
- [ ] This plan: Status → Landed in #N (date); a Landed note lists every difference from the plan
- [ ] deployment-plan.md: map row status; completed.md: one short paragraph of what shipped
- [ ] keyboard-reorder.md status says landed in #N
- [ ] PR description: what shipped, AC evidence, deviations, manual check
```

## 10. Manual check

1. Open a Source with three saved metadata rows (Provider, Film, Item). Tab to Provider's grip: the focus ring shows. ⌥↓: Provider is second and its grip keeps focus (AC-1.1). ⌥↑ twice: it is first, the second press does nothing (AC-1.2).
2. ⌥↓ three times quickly on a four-row board; go to Sources and back: the row is fourth (AC-1.3).
3. Artifact sheet in add mode and the Evidence graph form: two saved rows; ⌥↓ swaps them; Cancel restores; Save keeps the order (AC-1.4).
4. VoiceOver on: on the first row's grip it reads "Reorder Provider"; the actions rotor offers Move down only (AC-2.1); Move down → "Provider, 2 of 3" (AC-2.2). On the last row only Move up (AC-2.3).
5. Click Provider's value to edit, then Tab to its grip and ⌥↓: the row moves with its edit open, as a drag does. In a suggestion's input, and inside the open edit, ⌥↓ moves no row (AC-1.5).
6. Drag a row: it moves and nothing is announced.

## 11. Risks and stop conditions

| Risk | Mitigation |
| --- | --- |
| `List` (an `NSTableView`) keeps Tab from reaching a focusable view in its rows | Stop condition below |
| A rebuilt row drops focus after the move | D-3 re-asserts it on the next main-queue turn |

**Stop and report if:**

- Tab cannot reach a handle inside `PVReorderableList`'s `List` with `pvFieldFocus` (manual check step 1 fails).
- `List` takes ⌥↑ / ⌥↓ before the focused handle's `onKeyPress` sees it, or before a focused text field in a row does (AC-1.5).
- Focus cannot be kept on the moved row's handle with D-3.
- D-9 or D-10 cannot hold without changing `MetadataBoardHost` or `MetadataDraftHost`.

## 12. Open questions

None.

## 13. PR

**Title:** S15-51 — Board rows reorder by keyboard and VoiceOver
**Body:** objective in one sentence; what shipped against each US; AC evidence; deviations from the plan; manual check; `Plan: docs/deployment-plan/spike-15/prs/S15-51-keyboard-reorder.md`.
