# Ship log — S18-05 Sheets and the Metadata fields page join the list

**Plan:** [`S18-05-sheets-join-the-list.md`](S18-05-sheets-join-the-list.md) · **Branch:** `s18-05-sheets-join-the-list` · **PR:** #1101
**State:** ready

## Round 0 — implement
Head `088bef8c0`. Gate PASS (orchestrator run; implementer's first run failed xcode-test, fixed). Report deviations: three `WorkspaceNavigationTests` (`leaveCheckHoldsAndResumes`, `goAfterSaveOnlyFromThePage`, `leaveCheckCancelKeepsPlace`) now answer through the reply handed to the entry (`ReplyBox`), separate commit; `SourceMoveModelTests.aMoveReturnsItsTargetAndKeepsVisibleKeys` asserts the target and kept `visibleKeys` in place of the origin page going stale; `MetadataModel.isDirty` kept as a one-line read of `draft.isDirty`; `PVSheetCloseRule.outcome` keeps `leave:`/`onKeepEditing:` defaulted, `sheetCloseOutcomesForALeave` added; stale `confirmingDiscard` doc comment fixed in `PVDiscardGate.swift`. Not verified without the app: `\.pvUnsavedWork` reaching sheet content and `onDisappear` firing once after the sheet goes (manual checks 4, 7).

## Round 1 — review
Reviewers: CON, MNT, UX, SEC+PRF (route-reviewers: all RUN).

| ID | Lens | Severity | Title | Decision | Evidence / reason |
| --- | --- | --- | --- | --- | --- |
| CON-1 | CON | major | Add type navigates with `go(to:)` from inside its save while the sheet is up, overriding a held leave | Fix now → F-1 | verified: `SourceTypeAddDialog.swift:29-33` calls `navigation.go` in `onConfirm`, which the changed `item:` overload now runs before `item` clears. The Out line's premise ("they navigate nowhere") is false for this caller. `EvidenceGraphView.swift:176-187` (create, composer hand-off) is the same shape on the `isPresented:` overload; folded in |
| UX-1 | UX | major | Keep editing on a sheet's question rebuilds `content()`, so the metadata board's typed text (view `@State`) is lost; every leave now reaches this | Fix now → F-2 | verified: `PVSheetChrome.sheetBody` swaps `content()` for `PVConfirmContent` with `if/else` (was the same on main, line 52, but only a content close reached it); `MetadataBoardView.swift:433,630` hold `@State draft`. AC-1.1 and AC-1.8 promise Keep editing returns the form with its text |
| MNT-1 | MNT | major | `PVSheetCloseRule.outcome` carries a second ladder picked by `leave:`; `perform` takes two Bools for three causes; `gate.hold` split between rule and state | Fix now → F-3 | verified in `PVSheet.swift`. Small and reversible; D-2's substance (one state, one gate, a leave run through the rule) kept. Calls made in review |
| MNT-2 | MNT | major | `PVFormDialogContent` init and the `isPresented:` overload each copied for `onSave` | Fix now → F-4 | verified: two inits with 11 shared assignments, two overload bodies. Same-pass cleanup |
| MNT-3 | MNT | minor | Chrome keeps `innerEditOpen` in its own `@State` and in `PVSheetCloseState` | Fix now → F-3 | file this PR changes |
| MNT-4 | MNT | minor | Four (six with F-1) sites read `currentLocation` then call `goAfterSave(from:to:)` | Fix now → F-5 | same-pass cleanup: this PR added the copies |
| MNT-5 | MNT | minor | `MetadataModel` finds the saved field two ways; `form` hand-writes `binding(else:)` | Fix now → F-6 | file this PR changes |
| PRF-1 | PRF | minor | Move now revalidates the origin Source page just before leaving it (one extra page read per Move) | To user → accepted by the user (2026-12-02) | verified: `apply(_:)` keeps `visibleKeys`; the fix reopens D-7. Recommendation: accept |

Nits (logged): `MNT-6 · PVSheet.swift · PVSheetClose.init afterSave default serves only the key's defaultValue` · `MNT-7 · WorkspaceNavigation.swift:236-249 · take-and-clear of heldGuardReply repeated` · `MNT-8 · PVInlineDraft.swift:3-4 · doc line past width` · `UX-2 · Localizable.xcstrings:6359 · "this metadata field" could name the field` · `CON-2 · SourceCopyDialog.swift:32 · from read one Task hop after the press`

### Fix plan 1

**F-1 — Saves that navigate from a form dialog go through `onSave`** (from CON-1)
Files: `macos/App/Features/SourceTypes/SourceTypeAddDialog.swift`, `macos/App/Features/EvidenceGraph/EvidenceGraphView.swift`, `macos/App/DesignSystem/README.md`, `docs/deployment-plan/spike-18/completed.md`, plan Landed note.
Do: Add type presents through `pvFormDialog(item:…onSave:)` as `SourceTypeCopyDialog` does: capture the page, `guard let created = await current.create() else { return nil }`, return a step that calls `goAfterSave` to the new type's page (through F-5's helper). The evidence graph's create/edit dialog moves to the `isPresented:` `onSave` form: edit returns `nil`-on-failure / no-op step as today; create returns a step that goes to the composer hand-off location through `goAfterSave` (F-5), or selects the subject when there is none. Behavior otherwise unchanged. Add "Add type" (and the evidence graph create) to the README sentence and completed.md; the plan's Landed note records that the Out line "they navigate nowhere" was wrong for these two.
Check: `rg -n "navigation\.go\(" macos/App/Features/SourceTypes/SourceTypeAddDialog.swift macos/App/Features/EvidenceGraph/EvidenceGraphView.swift` prints only the delete-impact `onNavigate` line; scripts/check-pr.sh PASS.

**F-2 — The sheet's content stays mounted while its question is up** (from UX-1)
Files: `macos/App/DesignSystem/Components/Panel/PVSheet.swift`; plan §10 manual check 4.
Do: In `PVSheetChrome.sheetBody`, keep `content()` in the tree while `state.isConfirmingDiscard`: the confirm shows at its own size exactly as today (no layout change), and the content beneath it is `.hidden()`, zero-sized (`.frame(width: 0, height: 0).clipped()` or equivalent), `.allowsHitTesting(false)` and `.accessibilityHidden(true)`, so its `@State` survives Keep editing. The content keeps the same view identity in both states (no `if/else` around it). Add to manual check 4: Keep editing on the metadata row's question, and the typed text is still in the row.
Stop condition: if the content cannot stay mounted without changing the sheet's drawn size or keeping keyboard focus in a hidden field, stop and report; do not change the sheet's layout.
Check: scripts/check-pr.sh PASS.

**F-3 — One close cause in the sheet's close rule; one owner for held steps and `innerEditOpen`** (from MNT-1, MNT-3)
Files: `macos/App/DesignSystem/Components/Panel/PVSheet.swift`, `macos/ProvenenciaTests/PVDiscardGateTests.swift`, `macos/ProvenenciaTests/PVSheetCloseStateTests.swift`.
Do: Replace `honoringInnerEdit:` and `leave:` with one cause enum (`.dismiss` for Escape/outside click, `.content` for a content close, `.leave`) passed to `PVSheetCloseRule.outcome` and `PVSheetCloseState.perform`; one `switch` decides how each cause treats an inner edit and a running save. The rule returns only the `Outcome`; `PVSheetCloseState` does every `gate.hold`, keyed on the outcome (including `.closeThenRun`, `closeSaved` and `ask`). Drop `PVSheetChrome`'s `@State innerEditOpen`: expose `private(set) var innerEditOpen` on the state and read it for the Escape shortcut. Update `sheetCloseOutcomes` / `sheetCloseOutcomesForALeave` to assert outcomes per cause and `PVSheetCloseStateTests` to assert what is held; same cases, same expectations.
Check: `rg -n "honoringInnerEdit|leave: (true|false)" macos` prints nothing; tests pass; scripts/check-pr.sh PASS.

**F-4 — One form-dialog content init and one `isPresented:` body** (from MNT-2)
Files: `macos/App/DesignSystem/Components/FormDialog/PVFormDialog.swift`.
Do: `PVFormDialogContent` stores one `private let confirm: Confirm`, `enum Confirm { case action(() -> Void); case save(@MainActor () async -> (@MainActor () -> Void)?) }`, with one designated init; the `onConfirm:` and `onSave:` inits wrap their closure. The two `isPresented:` overloads forward to one shared private body that takes `Confirm`. Synchronous `onConfirm` callers keep their timing.
Check: `rg -n "PVFormDialogContent\(" macos/App` shows one construction site per overload family plus previews; no `onConfirm = {}` placeholder; scripts/check-pr.sh PASS.

**F-5 — One helper for "go after this save, from here"** (from MNT-4)
Files: `macos/App/Features/Workspace/WorkspaceNavigation.swift`, `SourcesListView.swift`, `SourceCopyDialog.swift`, `SourceMoveDialog.swift`, `MetadataDetailPane.swift`, `SourceTypeCopyDialog.swift`, F-1's two sites, `.agents/skills/add-workspace-location/SKILL.md`.
Do: Add a `WorkspaceNavigation` method that captures `currentLocation` now and returns `@MainActor (WorkspaceLocation) -> Void` calling `goAfterSave(from: captured, to:)`. Move every capture-then-`goAfterSave` site onto it; name it in the skill line this PR added.
Check: `rg -n "goAfterSave\(from:" macos/App` prints only the helper's own call (and tests); scripts/check-pr.sh PASS.

**F-6 — `MetadataModel` reads the fields one way and binds through `binding(else:)`** (from MNT-5)
Files: `macos/App/Features/Metadata/MetadataModel.swift`, `MetadataDetailPane.swift`.
Do: Add `static func fields(in session:)` and use it in both `fields` and the draft's `saved` closure. The pane binds `model.draft.binding(else: model.savedForm)`; `form` stays as a read-only property for `draftKey` and `canSubmit`.
Check: `MetadataModelTests` pass unchanged; scripts/check-pr.sh PASS.

## Round 1 — fix
Head `689d06a97`. Gate PASS (orchestrator run). F-1 to F-6 done (`71feb4a61` F-2+F-3, `16aab2e49` F-6, `689d06a97` F-1+F-4+F-5). Deviations: F-2 hides content with zero size, `opacity(0)`, `.disabled`, no hit testing, accessibility hidden (not `.hidden()`), unverified in the app, manual check 4 gained the typed-text step; F-5 helper `goAfterSaveFromHere()`, `PromoteModel.swift:411` and `SourceTypePageModel.swift:266` keep explicit `goAfterSave(from:)` (stored locations, not capture-then-go), `SourceTypeCopyDialog` unchanged (reads no page); F-6 keeps `form`'s setter (tests assign it), pane binds `draft.binding(else: savedForm)`; F-4 `PVPanelFormDialogTests.confirmAndCancelCallbacksFire` unwraps `.action`; F-3 rule tests assert outcomes per cause, gate assertions left to `PVSheetCloseStateTests`; F-1 evidence graph's save is a private `saveSheet()`.

## Round 2 — review
Reviewers: CON (CON-1), UX (UX-1), MNT (MNT-1, MNT-2). Not sent: SEC+PRF (minor only). Scope `088bef8c0...689d06a97`.

Round-1 findings: CON-1 Resolved · UX-1 Resolved (but see UX-3) · MNT-1 Resolved · MNT-2 Resolved. Minors read by the reviewer and orchestrator: MNT-3 Resolved (chrome `@State` gone, shortcut reads `state.innerEditOpen`) · MNT-4 Resolved (`goAfterSaveFromHere()`; `PromoteModel.swift:411`, `SourceTypePageModel.swift:266` pass stored locations) · MNT-5 Resolved (`fields(in:)`, pane binds `binding(else:)`; setter kept for tests).

| ID | Lens | Severity | Title | Decision | Evidence / reason |
| --- | --- | --- | --- | --- | --- |
| UX-3, CON-3 | UX, CON | blocker | Escape does nothing on the sheet's question while an inner edit is open | Fix now → F-7 | verified: `PVSheet.swift:63` binds `.keyboardShortcut(state.innerEditOpen ? nil : .cancelAction)`; F-2 keeps the content mounted, so `.pvSheetInnerEdit(true)` stays reported under the question; the inner Cancel is under `.disabled(asking)`; `PVConfirmContent` binds no `.cancelAction`. `PVSheetDismiss.action` already exempts the question (`innerEditOpen && !isConfirmingDiscard`) |

Nits (logged): `MNT-9 · MetadataDetailPane.swift:140-141 · doc comment still says typing writes model.form` · `MNT-10 · PVSheet.swift:81 · pushState reads state.innerEditOpen back into update`

### Fix plan 2

**F-7 — Escape answers the sheet's question over an open inner edit** (from UX-3, CON-3; MNT-9, MNT-10 ride along)
Files: `macos/App/DesignSystem/Components/Panel/PVSheet.swift`, `macos/App/DesignSystem/Components/Panel/PVSheetDismiss.swift` (or beside `PVSheetCloseRule`), `macos/ProvenenciaTests/PVDiscardGateTests.swift`, `macos/App/Features/Metadata/MetadataDetailPane.swift`, plan §10 manual check 4.
Failing test first: `escapeAnswersTheQuestionOverAnInnerEdit` — a pure static (e.g. `PVSheetDismiss.escapeShortcutActive(innerEditOpen:isConfirmingDiscard:)`) returns true for (true, true), false for (true, false), true for (false, false/true).
Do: Add that static, written from the same condition `PVSheetDismiss.action` uses, and bind the chrome's Escape button with it. `pushState()` stops passing `state.innerEditOpen` back into `update` (let `update` leave `innerEditOpen` alone unless given one). Fix MNT-9's stale doc comment. Manual check 4 gains: with the row in edit, ⌘[, then Escape → Keep editing, typed text still there, and say where focus lands.
Check: the test passes; scripts/check-pr.sh PASS.

## Round 2 — fix
Head `d2556dccb`. Gate PASS (orchestrator run). F-7 done: `PVSheetDismiss.escapeShortcutActive(innerEditOpen:isConfirmingDiscard:)` used by `action` and the chrome's Escape; `update`'s `innerEditOpen` is `Bool?` (nil keeps the stored value), so `pushState()` no longer reads it back (MNT-10); MNT-9 comment fixed; manual check 4 gained ⌘[ then Escape. Test `escapeAnswersTheQuestionOverAnInnerEdit` (red only as a build error before the static existed). Not reviewed again (cap).

## Result
Gate PASS at `d2556dccb` (main unmoved since `a6f26869d`) · open: none · follow-ups: none · to user: PRF-1 accepted by the user (2026-12-02)

## User round 1 — quick fix
Batch: USR-1, USR-2 (user, 2026-12-02). Path chosen by the user: quick fix.

| ID | Note | Decision |
| --- | --- | --- |
| USR-1 | Add Source open (typed or empty), ⌘Q beeps; Quit from the menu does nothing. Correct build (0.63.14). Diagnosis: macOS refuses `terminate:` while a sheet is attached, so `applicationShouldTerminate` is never reached; the check's own beep needs a held leave | User chose to accept macOS (B) over a custom Quit command (A). Docs only: AC-1.1, manual check 1, the D-4 bend note, Landed note, `completed.md`, `unsaved-work.md`, the map's rule and S18-05 scope, `macos-client-patterns.md`, DesignSystem README, add-workspace-location skill. Fixed in `a771b2693` |
| USR-2 | The window's red close button is greyed while a sheet is up | macOS behavior; same wording, same commit `a771b2693` |

Sign out with a sheet up closes the sheet and goes on, as planned. One commit for both notes: they share every edited line. Gate PASS at `a771b2693`.

## Cost
Plan: 5,360 words (check-plan-docs info line).

| Round | Agent | Model | Tokens |
| --- | --- | --- | --- |
| 0 | implementer | sonnet | 281k |
| 1 | CON | opus | 147k |
| 1 | MNT | opus | 104k |
| 1 | UX | opus | 104k |
| 1 | SEC+PRF | opus | 69k |
| 1 | implementer (fix) | sonnet | 134k |
| 2 | CON | opus | 76k |
| 2 | MNT | opus | 51k |
| 2 | UX | opus | 55k |
| 2 | implementer (fix) | sonnet | 78k |
| U1 | orchestrator (quick fix) | — | — |
| | **Total** | | **1,099k** |
