# Ship log — S19-13 Delete from a row's context menu

**Plan:** [`S19-13-row-context-menu.md`](S19-13-row-context-menu.md) · **Branch:** `s19-13-row-context-menu` · **PR:** #1268
**State:** ready

## Round 0 — implement
Head `4fc3416a8`. lint PASS. Report deviations (recorded in the plan's Landed note): version 0.83.1 → 0.84.0 (main was at 0.83.1); added `EvidenceGraphModel.performRowMenuAction` (no-op when the row left its card, D-11); `openRowMenu` opens nothing when the card does not hold the row; targeted ring is a 2 pt round stroke inset 2 pt, radius 3; `EvidenceRowMenu` is `@MainActor`; `State.targetedActionID` defaults to nil; STEP-6 README rows rode STEP-1's commit.

## Round 1 — review
Gate (beside review): PASS (no perf) at `4fc3416a8`. Reviewers: CON, MNT, UX, SEC+PRF (route-reviewers: all four RUN). SEC+PRF: no findings.

| ID | Lens | Severity | Title | Decision | Evidence / reason |
| --- | --- | --- | --- | --- | --- |
| MNT-1 | MNT | blocker | Row action ids get a second hand-copied prefix parser; S19-14 adds a third | Fix now → F-1 | verified: `EvidenceSubjectCard.swift:26-31` and `38-43` differ only in the prefix; `performCardAction` `default:` probes each in turn. Same-pass cleanup |
| CON-1 | CON | major | Control-click guard in `GraphCanvasDocumentView.mouseDown` and the `rightMouseDown` → `reportSecondaryClick` path have no test; AC-1.2 / D-1 unproven | Fix now → F-2 | verified: no test in the diff calls `GraphCanvasDocumentView.mouseDown`/`rightMouseDown`; T-1 calls `pointer.secondaryClick` directly |
| UX-1 | UX | minor | With a row menu open, right-click or Control-click on another row closes the menu and opens nothing | Fix now → F-3 | traced: one shared `model.rowMenu`; the popup's queued close runs after `openRowMenu` set B, and `rowMenuState.set` clears it. Small, agreed (each other `.pvRightClickMenu` moves to the new row), reversible |
| MNT-2 | MNT | minor | `composerLocation(forObservationID:subjectID:)` keeps its own primary-or-bridge row lookup beside `savedRow` (D-12) | Fix now → F-4 | verified: `EvidenceGraphLocations.swift:90-109` searches `bridge.observations`, sentence rows included. Small-fix rule: D-12 settles it |
| UX-2 | UX | minor | Row menu "Delete" lacks the "…" every other Delete-with-confirm item has | Fix now → F-5 (call made in review) | verified: "Delete Citation…", "Delete bridge…", "Delete observation…", "Delete Source…" in `L10n.swift`; plan's key row said "Delete" (not a Decision or AC). Listed under Calls made in review |
| CON-2 | CON | nit | Landed note misses that a Control-click no longer places in Place mode or picks in Connect mode | Fix now → F-6 (rides along; file changed by this PR) | plan Landed note |

Nits (logged): `MNT-3 · EvidenceGraphView.swift rowMenuItems · third copy of "run card action then navigation.go(to:)" (EvidenceGraphDocument.swift:257, EvidenceCanvasCard.swift:131)` · `MNT-4 · EvidenceCardEntryController.swift:93-98 · savedObservation looks up primary(id:) twice`

### Fix plan 1

**F-1 — Declare the row actions once** (from MNT-1)
Files: `macos/App/Features/EvidenceGraph/EvidenceSubjectCard.swift`, `EvidenceGraphModel+CardActions.swift`, callers of `editPropertyActionID` / `deletePropertyActionID` (`EvidenceBridgeCard.actionTargets`, `EvidenceRowMenu`, `EvidenceCardView.paintRows`, tests).
Do: one `enum EvidenceRowAction: String { case edit = "editProperty", delete = "deleteProperty" }` with `actionID(observationID:)` and `static func parse(_:) -> (action: EvidenceRowAction, observationID: String)?` (nil on no prefix or empty id). Delete both `observationID(from…PropertyAction:)` parsers; keep the builders as thin wrappers or move callers onto the enum. `performCardAction`'s `default:` parses once and switches on the action. Same ids on the wire as today. Supersedes nothing in the plan; note it in the Landed note.
Check: `grep -rn 'hasPrefix(prefix)\|"editProperty\.\|"deleteProperty\.' macos/App` prints only the enum; existing edit/delete tests pass; scripts/lint.sh PASS.

**F-2 — Test the document view's Control-click and right-click paths** (from CON-1)
Files: `macos/ProvenenciaTests/GraphCanvasLiveItemHostedTests.swift` (its `rig()`).
Failing test first: prove each test fails with the guard removed (temporarily delete the `isContextClick` early return in `GraphCanvasDocumentView.mouseDown`, see red, restore).
Do: `controlClickReportsAndNeverPresses` — Control-modified leftMouseDown/leftMouseUp through `rig.document.mouseDown/mouseUp` over item "b": one report with itemID "b", no `onSelect`, document not first responder (the CON-1 sketch; set the hit frame from the item view's frame if the content origin is not zero). A second test sends `.rightMouseDown` through `rightMouseDown(with:)`: one report, `viewPoint` equals the scroll view's top-left point for that event.
Check: both pass; scripts/lint.sh PASS.

**F-3 — A right-click or Control-click on another row moves the open row menu there** (from UX-1)
Files: `macos/App/Features/EvidenceGraph/EvidenceGraphView.swift` (`rowMenuState`), `EvidenceGraphModel+CardActions.swift` (`openRowMenu`), and if needed `macos/App/DesignSystem/Components/ContextMenu/PVActionMenu.swift` (pass a `PVPopupOptions` through, as `WorkspaceToolbar.swift:289` does for `.pvContextMenu`).
Failing test first: a model-level or hosted test: row A's menu open, the popup's close for A arriving after `openRowMenu` for B, B's menu stays open. Cover both right-click and Control-click (Control-click's close comes on the release).
Do: make the close that the popup sends for menu A unable to clear menu B — e.g. `rowMenuState` captures the presented menu and its `set` clears only when `model.rowMenu` is still that menu, or the model drops a close whose menu identity is stale. Do not add a second popup watcher. A right-click or Control-click on empty canvas or a non-row still closes the menu.
Check: test passes; existing row-menu tests pass; scripts/lint.sh PASS. Add a Manual check line to the plan's §10 and the PR body: right-click row A, then row B, and B's menu is open.

**F-4 — `composerLocation(forObservationID:subjectID:)` goes through `savedRow`** (from MNT-2)
Files: `macos/App/Features/EvidenceGraph/EvidenceGraphLocations.swift`, `macos/ProvenenciaTests/EvidenceGraphModelTests.swift` (~1875-1891).
Do: look the row up with `snapshot?.savedRow(observationID, onCard: subjectID)` and build one location from it. Move the `obs-edge` row-edit assertions onto a bridge extra row (or onto `composerLocationForBridgeCitation`).
Check: `rg 'observations.first\(where' macos/App/Features/EvidenceGraph/EvidenceGraphLocations.swift` no longer prints the two lookups; tests pass; scripts/lint.sh PASS.

**F-5 — The row menu's Delete reads "Delete…"** (from UX-2)
Files: `macos/App/Platform/L10n.swift` (`rowMenuDelete`), `Localizable.xcstrings` (`evidenceGraph.rowMenu.delete`), the plan's Codebase fit key row and any test asserting the title.
Do: value "Delete…". Skill: `add-localized-string`.
Check: scripts/lint.sh PASS.

**F-6 — Landed note records the Control-click change** (from CON-2)
Files: the plan's Landed note.
Do: one clause: a Control-click no longer places in Place mode or picks in Connect mode, since it never reaches `pointer.mouseDown`. Also record F-1 (row actions enum) and F-5 ("Delete…").
Check: scripts/lint.sh PASS.

## Round 1 — fix
Head `98a3ed1f2`. lint PASS; `EvidenceGraphModelTests`, `GraphCanvasLiveItemHostedTests`, `EvidenceCardLiveRowHostedTests` pass (131). F-1 to F-6 done. F-2: `controlClickReportsAndNeverPresses` red with the guard removed; the right-click test has no guard to remove. F-3: no red run; the test calls `closeRowMenu(_:)` directly, so whether the popup's stale close uses the binding built for menu A is not proven by a test: manual check 8 covers it. F-4: `obs-edge` row-edit assertions replaced by `aBridgeExtraRowEditGoesToTheComposer`. Two commits (`73c3184b7`, `165684fd9`) lack the Co-Authored-By trailer; already pushed, left as is.
Minors read by the orchestrator: UX-1 (F-3) **Resolved**, pending manual check 8 · MNT-2 (F-4) **Resolved** · UX-2 (F-5) **Resolved** · CON-2 (F-6) **Resolved**.

## Round 2 — review
Gate: none beside it (step 8 runs the full gate). Reviewers: CON (CON-1), MNT (MNT-1). Scope `4fc3416a8...98a3ed1f2`.

CON: CON-1 **Resolved** (`controlClickReportsAndNeverPresses` fails without the guard; `rightClickReportsAtTheScrollViewPoint` covers `rightMouseDown`). No new blockers. Note on F-3: `PVPopupWatcherView`'s queued close reads its current `close` property, so if SwiftUI re-renders between `openRowMenu(B)` and the close, the binding is B's and B closes; `aStaleRowMenuCloseLeavesTheNewMenuOpen` does not reach that order. Manual check 8 is the proof.
MNT: MNT-1 **Resolved** (one `EvidenceRowAction` enum builds and parses). No new blockers.

Nits (logged): `MNT-5 · EvidenceSubjectCard.swift:14 · parse walks a hand-written case list; CaseIterable` · `MNT-6 · GraphCanvasEdgeGeometryTests.swift:115,676 · hard-coded "editProperty." prefix`

No Fix plan 2.

## Result
Full gate PASS at `98a3ed1f2` (perf SKIP: only `core/version.go` under core) · open: none · follow-ups: none · to user: — · watch: manual check 8 (row A → row B right-click) confirms F-3

## Cost
Plan: 4,933 words (check-plan-docs info line).

| Round | Agent | Model | Tokens |
| --- | --- | --- | --- |
| 0 | implementer | default | 219k |
| 1 | CON | opus | 95k |
| 1 | MNT | opus | 84k |
| 1 | UX | opus | 98k |
| 1 | SEC+PRF | opus | 70k |
| 1 | implementer | default | 123k |
| 2 | CON | opus | 49k |
| 2 | MNT | opus | 41k |
