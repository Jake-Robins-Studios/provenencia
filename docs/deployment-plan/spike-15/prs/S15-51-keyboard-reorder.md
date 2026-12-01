# S15-51 — Board rows reorder by keyboard and VoiceOver

**Status:** Draft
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

A researcher who uses the keyboard or VoiceOver can reorder a metadata board's saved rows. Tab reaches each saved row's grip; ⌥↑ / ⌥↓ moves the row one place and focus stays on it; VoiceOver offers Move up and Move down and says where the row went ("Provider, 1 of 3"). Every board gets it at once, because the kit's `PVReorderableList` does the work and every board draws `MetadataBoardView`. From the S15-09 review (UX-4), parked in [`keyboard-reorder.md`](../keyboard-reorder.md) and pulled in 2026-11-17.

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
| AC-3.2 | Same, the second write fails | The screen shows the first write's reply (B A C D), the third write is never sent, the failure shows once |

## 3. Scope

| In | Covered by |
| --- | --- |
| `PVReorderHandle` focusable, with the kit focus ring; ⌥↑ / ⌥↓ on the focused handle; focus stays on the moved row | STEP-2, AC-1.1, AC-1.2, AC-1.5 |
| Move up and Move down accessibility actions, hidden at the ends; the handle names its row | STEP-2, AC-2.1, AC-2.3 |
| Announcement "<label>, n of m" through `AccessibilityAnnouncement` | STEP-1, STEP-2, AC-2.2 |
| `PVReorderableList` takes each row's `label`; every move goes through its `onMove` | STEP-2 |
| `MetadataBoardModel.moveSaved` queues reorder writes, one per move, in order | STEP-3, AC-1.3, AC-3.1, AC-3.2 |
| Strings in `L10n.DesignSystem` | STEP-1 |
| Kit docs: `add-ui-component` inventory line and the DesignSystem README row | STEP-4 |

| Out | Home |
| --- | --- |
| A highlight on the moved row | not planned (refused, user 2026-11-17) |
| Batching held arrows into one write | not planned (rule "Reorder by keyboard in the kit") |
| Moving the name editor's part rows onto the kit list | [`keyboard-reorder.md`](../keyboard-reorder.md) "Stays later" |
| Reordering suggestions | [`keyboard-reorder.md`](../keyboard-reorder.md) "Stays later" |
| Announcing a drag | not planned (a drag is seen; today it says nothing) |
| Ordering a reorder against a `set`, `clear` or dismiss in flight on the same board | not planned (unchanged from today; the queue orders reorder writes only) |
| The handle's place in a form's listed Tab order (`PVFieldFocus(_:equals:in:)`) | not planned (S15-50 landed form Tab order; the grip is a plain Tab stop) |

## 4. Current state

| Area | Where | Today |
| --- | --- | --- |
| Handle | `macos/App/DesignSystem/Components/ReorderableList/PVReorderableList.swift` `PVReorderHandle` | Cursor and label only ("Drag to reorder"); not focusable, no keys, no actions |
| List | same file, `PVReorderableList` | `List` + `ForEach.onMove(perform:)`; knows nothing of a row's label or its neighbours |
| Board view | `macos/App/Features/MetadataBoard/MetadataBoardView.swift` `body` (`PVReorderableList(…)` call), `savedRow` (`PVReorderHandle()`) | `onMove` wraps `board.moveSaved` in a `Task`, so a second key press would read the order before the first move applied |
| Board model | `macos/App/Features/MetadataBoard/MetadataBoardModel.swift` `moveSaved(from:to:)` | Async: optimistic move, write, reply or revert. A second call can start while the first write runs; the first reply then sets the earlier order and a failure reverts over the later move |
| Live host | `macos/App/Features/Sources/SourcePageMetadataHost.swift` `reorder(fieldIDs:)`, `didWrite` | The only live board (the Source page); `didWrite` patches the workspace and applies `.wroteMetadataBoard` |
| Draft host | `macos/App/Features/MetadataBoard/MetadataDraftHost.swift` `reorder(fieldIDs:)` | Local reorder, no store call; used by the Artifact sheet (add and edit), the graph form, the composer and Copy Source |
| Name editor | `macos/App/Features/Names/NameValueEditorForm.swift` `moveAndAnnounce(at:by:)`, the part rows' `.keyboardShortcut(.upArrow, modifiers: .option)` | The app's existing ⌥↑ / ⌥↓ and its announcement; its shortcut is window-scoped |
| Focusable kit glyph | `macos/App/DesignSystem/Components/HelpIcon/PVHelpIcon.swift` `body` | `.pvFocusRing(…)`, `.focusable()`, `.focusEffectDisabled()`, `.onKeyPress` |
| Focus handle | `macos/App/DesignSystem/Components/Input/PVFieldFocus.swift` `PVFieldFocus.init(_:equals:in:)`, `View.pvFieldFocus(_:returnAction:alwaysFocusable:)` | Focusable without Full Keyboard Access, bound to a host `FocusState` |
| Announce | `macos/App/Platform/AccessibilityAnnouncement.swift` `post(_:priority:)` | Posts one VoiceOver announcement |
| Strings | `macos/App/Platform/L10n.swift` `L10n.DesignSystem.reorderHandle` | "Drag to reorder" |
| Tests | `macos/ProvenenciaTests/MetadataBoardModelTests.swift` `reorderFailureRevertsAndShowsFailure`, `goneOwnerWritesNoState`, `reorderKeepsAnEmptyUnsuggestedHead`; `TestMetadataBoardHost` (holds only `set` and `clear`) | Cover one move at a time |

**Precedent.** `NameValueEditorForm.moveAndAnnounce` is the shortcut and the announcement to match: move, then post the new position. `PVHelpIcon` is the focusable kit glyph to copy (focus ring, `focusEffectDisabled`, `onKeyPress`). `MetadataBoardView.moveFocus(_:)` re-asserts focus on the next main-queue turn after rows rebuild; copy that. Do not copy the name editor's `.keyboardShortcut`: it is window-wide.

## 5. Decisions

| ID | Decision | Why | Rejected |
| --- | --- | --- | --- |
| D-1 | The list builds each row's `PVReorderRowMoves` and hands it to the row through the environment key `pvReorderRowMoves`; `PVReorderHandle` reads it. The feature passes only `label:` | Design doc: the feature passes nothing extra; every list gets it | Board-side key handling — one board only, two move paths |
| D-2 | A one-place move is `PVReorderMove.offsets(index:delta:count:)`: up `(IndexSet(i), i − 1)`, down `(IndexSet(i), i + 2)`, nil at an end; the list calls `onMove` with it | `onMove`'s destination counts before removal; pure and testable | — |
| D-3 | The list holds `@FocusState focusedHandle: Item.ID?`; each handle takes `PVFieldFocus($focusedHandle, equals: item.id)` through `pvFieldFocus`, with `.focusEffectDisabled()` and `.pvFocusRing(_, cornerRadius: PVRadius.sm)` as `PVHelpIcon` does. After a move the list sets `focusedHandle` to the moved id on the next main-queue turn | Kit focus pattern; the row may rebuild | The platform default ring — the kit draws its own everywhere |
| D-4 | Keys: `.onKeyPress(keys: [.upArrow, .downArrow], phases: .down)` on the handle, acting only when `press.modifiers == .option`; at an end it returns `.handled` and does nothing; any other press is `.ignored` | Rule: bound to the focused handle, not window-wide | `.keyboardShortcut` — fires from any row |
| D-5 | The handle is one accessibility element: label `L10n.DesignSystem.reorderHandleNamed(label:)` ("Reorder Provider"), actions Move up / Move down through `.accessibilityActions { }`, each present only when its move is not nil. With no `PVReorderRowMoves` (outside a list) the handle is as today | VoiceOver needs the row's name on the element that moves it | Actions on the whole row — the row is several elements |
| D-6 | After a keyboard or VoiceOver move the list posts `L10n.DesignSystem.reorderMoved(label:position:count:)` through `AccessibilityAnnouncement.post`; a drag posts nothing | As `moveAndAnnounce`; `pvAnnounce` skips a repeated text | — |
| D-7 | `moveSaved(from:to:)` becomes synchronous: it applies the move to `host.entries` at once and queues its write behind the board's previous reorder write; it returns the write's `Task<Void, Never>` (`@discardableResult`) | The next key press must count from the moved order; rule: a move's write waits for the previous one | Async move — a second press reads the old order |
| D-8 | A reorder reply runs `host.didWrite(effects)`; its rows replace `host.entries` (then `syncDrafts()`) only when no later move is queued | The newest move owns the screen | Applying every reply — flickers back to an older order |
| D-9 | A failed reorder write sets `host.entries` to the last successful reorder reply since the queue was last empty (else the rows before its first move), drops the moves queued after it unsent, and reports once; the next move starts a new queue | One revert, to what the store holds | Sending later writes after a failure — they rest on an order the store refused |
| D-10 | `MetadataBoardView` passes `label: { $0.field.label }` and calls `board.moveSaved(from:to:)` directly in `onMove` | Feature passes only the label | — |
| D-11 | Draft boards use the same queue; `MetadataDraftHost.reorder` is unchanged | One move path | A draft-only branch |

**Rules this plan bends.** None. Rule "One write per move, and a move waits for the board's previous reorder write" is met by D-7: the write waits; the row moves on screen at once.

## 6. Design

### Codebase fit

| New *(this PR adds)* | Kind | Closest existing | Why not reuse or extend it |
| --- | --- | --- | --- |
| `PVReorderRowMoves` *(new)*, in `PVReorderableList.swift` | type: `label: String`, `focus: PVFieldFocus`, `moveUp: (@MainActor () -> Void)?`, `moveDown: (@MainActor () -> Void)?` | `PVFieldFocus` (carries focus only) | Carries the focus plus the moves and label; holds a `PVFieldFocus`, does not copy it |
| `EnvironmentValues.pvReorderRowMoves` *(new)* | environment key | `\.pvFieldLabel` (`PVInput`) | Same pattern, a different value |
| `PVReorderMove.offsets(index:delta:count:)` *(new)* | func, `enum PVReorderMove` in `PVReorderableList.swift` | `Array.move(fromOffsets:toOffset:)` | That applies a move; this computes `onMove`'s arguments |
| `PVReorderableList.init(items:label:freezesHeight:onMove:row:)` | init gains `label: (Item) -> String` | — | Extends the one list |
| `L10n.DesignSystem.reorderHandleNamed(label:)`, `reorderMoveUp`, `reorderMoveDown`, `reorderMoved(label:position:count:)` *(new)* | keys | `L10n.NameValue.partMoveUpLabel`, `partMoved(position:of:)` | Those name a name part; the kit owns its own copy |
| `MetadataBoardModel` reorder queue state *(new, private)*: the tail task, the count of queued moves, the confirmed rows | model state | `moveSaved`'s local `previous` | Replaces it |
| `PVReorderMoveTests` *(new)* | test file | `PVFieldFocusTests` | — |

**Builds on.** `PVFieldFocus` and `pvFieldFocus`; `pvFocusRing`; `AccessibilityAnnouncement`; the `MetadataBoardHost` protocol unchanged.
**Deletes.** `moveSaved`'s local `previous` revert and the `Task { await board.moveSaved … }` wrapper in `MetadataBoardView`. `L10n.DesignSystem.reorderHandle` stays: the handle outside a list still uses it.
**Next adds.** Any later ordered kit list (the name editor's parts, Next adds in [`keyboard-reorder.md`](../keyboard-reorder.md)) gets keyboard and VoiceOver moves by passing `label:`.

### Reach

| New path or state | Destination | Checked |
| --- | --- | --- |
| Several reorder writes queued on one board | `MetadataBoardModel.moveSaved` → host `reorder` | D-8, D-9; T-3 – T-5 |
| A move while a row's edit is open (focus left the edit for the grip) | `editingFieldID` stays; the row keeps its identity, as with a drag today | Manual check step 5 |
| A reload (`resetIfChanged`) while writes are queued | `host.entries` takes the cache; the newest reply then applies (D-8) | — (as a drag today) |

### Scale

At the map's Scale (a live board of a few dozen saved rows; key repeat about 30 presses a second): one `ReorderMetadata` write per press on the Source page, each patching the workspace through `didWrite` (`.wroteMetadataBoard`, no reload). Writes run one at a time, so a held key queues up to its press count; each is one small transaction. Each press does one `Array.move` over the saved rows. Draft boards write nothing.

### Edges

- **Assumptions.** `onMove`'s destination counts before removal (D-2; T-1). Field ids are unique per board, so `Item.ID` names a handle. Each queued write sends the full order its move produced, as the drag does today.
- **Neighbors.** Index 0 up and last down: nil, nothing happens (T-1, AC-1.2, AC-2.1, AC-2.3). A one-row board: both nil. One move with nothing queued: behaves as today's `moveSaved` (T-6).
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
| List moves, focus, announcement | `PVReorderableList` | same | D-1, D-2, D-6 |
| Board | `MetadataBoardView` | `Features/MetadataBoard/` | D-10 |
| Move queue | `MetadataBoardModel` | same | D-7 – D-9 |

States: empty board — no list, no change. One row — no actions. Accessibility: the grip is a Tab stop without Full Keyboard Access (`pvFieldFocus`).

### Strings

L10n keys *(new)*, in `L10n.DesignSystem` and `Localizable.xcstrings`:

| Swift | Key | English |
| --- | --- | --- |
| `reorderHandleNamed(label:)` | `designSystem.reorder.handleNamed` | "Reorder %@" |
| `reorderMoveUp` | `designSystem.reorder.moveUp` | "Move up" |
| `reorderMoveDown` | `designSystem.reorder.moveDown` | "Move down" |
| `reorderMoved(label:position:count:)` | `designSystem.reorder.moved` | "%1$@, %2$lld of %3$lld" |

Removed: none.

## 7. Steps

**STEP-1 — Move offsets and strings**
Files: `PVReorderableList.swift`, `macos/App/Platform/L10n.swift`, `macos/App/Resources/Localizable.xcstrings`, `macos/ProvenenciaTests/PVReorderMoveTests.swift` *(new)*. Skills: `add-localized-string`, `add-swift-test`.
Do: `PVReorderMove.offsets` (D-2); the four strings.
Check: T-1, T-2 pass; `python3 scripts/check-localizable-xcstrings.py` passes.

**STEP-2 — The list hands each row its moves; the handle takes focus, keys and actions**
Files: `PVReorderableList.swift`, `MetadataBoardView.swift`. Skill: `add-ui-component`.
Do: D-1, D-3 – D-6, D-10 (label only; `onMove` still wraps the `Task` until STEP-3).
Check: the app builds; manual check steps 1, 2 and 4.

**STEP-3 — Queue a board's reorder writes**
Files: `MetadataBoardModel.swift`, `MetadataBoardView.swift`, `MetadataBoardModelTests.swift`.
Do: D-7 – D-9, D-11; drop the `Task` wrapper; `TestMetadataBoardHost` holds `reorder` like `set` and `clear`, and answers `entries.reordered(by: fieldIDs)`; existing reorder tests await `.value`.
Check: T-3 – T-7 pass.

**STEP-4 — Kit docs**
Files: `.agents/skills/add-ui-component/SKILL.md` (kit inventory: a list row's keyboard and VoiceOver moves come from `PVReorderableList`'s `label:`), `macos/App/DesignSystem/README.md` (ReorderableList row: keyboard and VoiceOver moves).
Check: `python3 scripts/check-guidance-names.py` passes.

**STEP-5 — Docs**
Files: `completed.md`, `deployment-plan.md` (map row), this plan (status), [`keyboard-reorder.md`](../keyboard-reorder.md) status line.
Do: per the Definition of done.
Check: links resolve.

Commits: one per behavior ("Move a board row with Option-arrow keys and VoiceOver actions." and "Send a board's reorder writes one after another so a reply never undoes a later move.").

## 8. Tests

| ID | Layer | File · test | Case: input → expected | Covers |
| --- | --- | --- | --- | --- |
| T-1 | Swift | `PVReorderMoveTests.swift` `offsetsMoveOnePlace` *(new)* | (0, −1, 3) → nil; (0, +1, 3) → ({0}, 2); (2, −1, 3) → ({2}, 1); (2, +1, 3) → nil; (0, ±1, 1) → nil | D-2, AC-1.2 |
| T-2 | Swift | `PVReorderMoveTests.swift` `movedAnnouncementNamesThePlace` *(new)* | `reorderMoved(label: "Provider", position: 2, count: 3)` → "Provider, 2 of 3" | AC-2.2 |
| T-3 | Swift | `MetadataBoardModelTests.swift` `quickMovesWriteInOrder` *(new)* | A B C D, first write held; three moves of A down → entries B C D A at once; release → reorder calls B A C D, B C A D, B C D A in order; entries B C D A; three `didWrite` | AC-1.3, AC-3.1, D-7, D-8 |
| T-4 | Swift | `MetadataBoardModelTests.swift` `earlierReplyKeepsTheLaterMove` *(new)* | A B C, first write held, second move queued; release → after the first reply entries still show the second move's order | AC-3.1, D-8 |
| T-5 | Swift | `MetadataBoardModelTests.swift` `failedMoveRevertsToTheLastReply` *(new)* | A B C D, three moves, second write fails → entries B A C D; two reorder calls only; one `showFailure` | AC-3.2, D-9 |
| T-6 | Swift | `MetadataBoardModelTests.swift` `reorderFailureRevertsAndShowsFailure`, `goneOwnerWritesNoState`, `reorderKeepsAnEmptyUnsuggestedHead` | unchanged cases, awaiting `.value` | D-7 |
| T-7 | Swift | `MetadataBoardModelTests.swift` `draftBoardMovesInOrder` *(new)* | `MetadataDraftHost` A B C; two moves of A down → entries B C A; `isChanged` true | AC-1.4, D-11 |

Must stay green: everything `scripts/check-pr.sh` runs. Most likely to break: `MetadataBoardModelTests`, `MetadataDraftHostParityTests`.

## 9. Definition of done

```
- [ ] Every AC in §2 is true: test name or manual check line for each
- [ ] Every T-# in §8 exists and passes
- [ ] scripts/check-pr.sh prints check-pr: PASS (gofmt, go vet, go test, Xcode tests with no Swift warning, catalog and plan-doc checks)
- [ ] No Out line was implemented; no code outside §4 / §6 was refactored
- [ ] New user-facing copy is in L10n + Localizable.xcstrings; no stale strings left
- [ ] Sweep: each renamed or deleted name `rg`'d by its old, qualified name across `.agents/`, `.cursor/rules/`, `docs/*.md` and `L10n.swift` with no hit left; `scripts/check-guidance-names.py` passes (check-pr runs it)
- [ ] Every row of **Rules this plan bends** has the user's answer, and its rule is updated
- [ ] UI matches the brief inventory; no new kit primitive unless the brief marks it New
- [ ] Version bump as the header says (VERSION, core/version.go, MARKETING_VERSION together)
- [ ] This plan: Status → Landed in #N (date); a Landed note lists every difference from the plan
- [ ] deployment-plan.md: map row status; completed.md: one short paragraph of what shipped
- [ ] keyboard-reorder.md: status says landed in #N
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
- `List` takes ⌥↑ / ⌥↓ before the focused handle's `onKeyPress` sees it.
- Focus cannot be kept on the moved row's handle with D-3.
- `moveSaved` cannot be made synchronous without a change to `MetadataBoardHost`.

## 12. Open questions

None.

## 13. PR

**Title:** S15-51 — Board rows reorder by keyboard and VoiceOver
**Body:** objective in one sentence; what shipped against each US; AC evidence; deviations from the plan; manual check; `Plan: docs/deployment-plan/spike-15/prs/S15-51-keyboard-reorder.md`.
