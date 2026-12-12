# S19-13 — Delete from a row's context menu

**Status:** Landed in #1268 (2026-12-11)
**Spike / slice:** Spike 19 · Slice 3 — Entry on the cards
**Map row:** [`../deployment-plan.md`](../deployment-plan.md#pr-map)
**Brief:** [S19-D3](../design/S19-D3-card.md), board agreed 2026-12-10. Ships CD-22 on property rows only (D-2)
**Board:** the Evidence graph board, https://claude.ai/artifact/VTZV29RdLdoNapYLDiEEZd, canvas "Evidence graph canvas", section "Spike 19 · S19-D3", frame `cd-11` ("Delete a saved row"), panels 1 and 2; the board's file "S19-D3 board decisions.md", line **Row menu**. Panels 3 and 4 (the bridge's sentence) are not built (D-2). Frame `cd-11` in words: § 6 macOS
**Depends on:** S19-08 ([#1238](https://github.com/Jake-Robins-Studios/provenencia/pull/1238)), S19-10 ([#1246](https://github.com/Jake-Robins-Studios/provenencia/pull/1246)), landed; S19-D3 (board)
**Blocks:** S19-14, S19-16
**Branch:** `s19-13-row-context-menu`
**Version bump:** minor — a new action on the card: deleting a saved row ([`docs/versioning.md`](../../../versioning.md))
**Skills to load:** [`add-ui-component`](../../../../.agents/skills/add-ui-component/SKILL.md), [`add-localized-string`](../../../../.agents/skills/add-localized-string/SKILL.md), [`add-swift-test`](../../../../.agents/skills/add-swift-test/SKILL.md)
**Rules that bind:** `.cursor/rules/macos-client.mdc`, `.cursor/rules/swift-tests.mdc`, `.cursor/rules/design-system-layers.mdc`
**Context:** [feature §3, the row's context menu](../evidence-entry-on-cards.md#the-rows-context-menu); [canvas README, input mapping](../../../../macos/App/Features/GraphCanvas/README.md#input-mapping); [S19-07](S19-07-new-edit-delete-citation.md) and [S19-10](S19-10-edit-saved-row.md) (their **Landed** notes); working rules "A row's context menu holds Edit, Delete and Move to Citation…", "An Observation write patches its graph", "One brief covers the whole card"
**Planned:** 2026-12-11 against `main` @ `a1defa1`
**Review:** [`S19-13-row-context-menu.review.md`](S19-13-row-context-menu.review.md) — Fits with changes · Ready with changes, 1 round

**Landed:** `main` was 0.83.1, so the bump is 0.83.1 to 0.84.0. Differences from the plan: `EvidenceGraphModel.performRowMenuAction(subjectID:observationID:actionID:)` runs a menu item and does nothing when the row has left its card (D-11), so the view's `run` calls it instead of `performCardAction`; `openRowMenu` also opens nothing for a row the card does not hold; the targeted ring is `strokeRound` on the row inset by 2 pt (radius 3, width 2); `EvidenceRowMenu` is `@MainActor` (its ids come from main-actor statics); `GraphCanvasCoordinates.topLeftPoint(_:in:flipped:)` is the scroll view's top-left seam; a Control-click no longer places in Place mode or picks in Connect mode, since it never reaches `pointer.mouseDown`; a row's Edit and Delete ids are declared once in `EvidenceRowAction` (its `parse` replaces the two prefix parsers); the menu's Delete reads "Delete…", as every Delete that asks first; a close the popup sends for a menu opened before cannot drop a newer one (`closeRowMenu(_:)`); the canvas README, the pointer controller's header comment, the `PVActionMenu.swift` header and `add-ui-component` were edited with the code.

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

A researcher right-clicks (or Control-clicks) a saved property row on a card and gets the kit's action menu at the pointer: **Edit** above **Delete**. Edit opens the row as a double-click does (S19-10). Delete asks the engine for the Observation's Delete Impact and shows the kit's confirm, which names what goes with it (its notes, a portrait it sets); confirming deletes the Observation, the card drops the row without reloading the graph, and a toast names its ref. A failed delete shows its error, unlike the composer's silent failure (Spike 18's audit M11). While the menu is open the row reads as targeted.

**Why now.** Dogfood bar 6's first half. S19-16 removes the composer's Observation delete, today the only way to delete a row.

**What stays.** The card's own Edit and Delete icons, and a bridge card's sentence, which gets no menu (user, 2026-12-11). Double-click to edit. The composer's Observation delete until S19-16.

## 2. User stories

**US-1.** As a researcher, when I right-click a saved row, I get Edit and Delete for that row so that I can fix or remove it where I read it.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-1.1 | Right-click the Occupation row of John Henry Hale's card | The action menu opens at the pointer with Edit, then Delete; the row shows the kind's chip fill and a 2 pt inset ring; the selection does not change |
| AC-1.2 | Control-click the same row | The same menu opens; the card is not selected by the click |
| AC-1.3 | Right-click a card's header, its Add property row, its footer, empty canvas, or a bridge card's sentence | No menu opens |
| AC-1.4 | Right-click an extra property row on a bridge card (Date on a marriage) | The menu opens with Edit and Delete |
| AC-1.5 | Choose Edit on a text row | The row opens in place in its value step, exactly as a double-click opens it, the card selected as a double-click selects it; on a name row its sheet opens; on a bridge's extra row the composer opens on it, as a double-click does until S19-15 |
| AC-1.6 | Press Escape, or click elsewhere, with the menu open | The menu closes; nothing changes; the row is no longer targeted |
| AC-1.7 | Place or Connect is armed, and the researcher right-clicks a row | No menu opens |

**US-2.** As a researcher, when I choose Delete, I see what goes with the row before it goes, so that I don't lose notes or a portrait by surprise.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-2.1 | Delete on Occupation, Farmer (OBS-4K8TD), nothing else points at it | The Delete Impact confirm opens: "Delete observation OBS-4K8TD?", titled "Occupation, Farmer" |
| AC-2.2 | Confirm it | `DeleteObservation` runs once; the row leaves the card with no graph reload; the Citation's Observation count in the Citations control drops by one; a success toast "Observation deleted" reads "OBS-4K8TD was deleted." |
| AC-2.3 | Delete on a likeness row that is a person's portrait | The confirm lists the portrait under what goes with it, as the engine reports it |
| AC-2.4 | Cancel the confirm | Nothing is deleted; no toast |
| AC-2.5 | The Impact read fails | The canvas notice shows the error; no confirm opens |
| AC-2.6 | The delete itself fails after Confirm | The confirm stays open with the error in it; the row stays |
| AC-2.7 | A row is open with typed text on the same card, and the researcher chooses Delete on another row | The open row closes with no question, then the confirm opens |

## 3. Scope

| In | Covered by |
| --- | --- |
| Right-click and Control-click reported by the canvas kit with the item and action under the pointer (CD-22) | STEP-1, AC-1.2, AC-1.3, AC-1.7 |
| The row menu: Edit, Delete, at the pointer, on Subject card rows and bridge extra rows (CD-22) | STEP-2, STEP-4, AC-1.1, AC-1.4, AC-1.6 |
| The targeted row's paint (CD-22) | STEP-3, AC-1.1 |
| Edit runs the row's existing edit action | STEP-2, AC-1.5 |
| Delete through Delete Impact, `DeleteObservation`, the patch, the toast, and the error (CD-22) | STEP-5, AC-2.1–2.7 |
| Docs: canvas README, feature §3, the working rule's words | STEP-6 |

| Out | Home |
| --- | --- |
| Move to Citation… in the menu | S19-14 |
| A menu on the bridge's sentence (board frames `cd-11` panels 3–4) | not planned (user, 2026-12-11: the bridge card's own Edit and Delete act on it) |
| A menu on a card's header, footer or the empty canvas | not planned |
| Opening the row menu from the keyboard; ⌘⌫ on a focused row | S19-18 (focused row), S19-22 (Delete) |
| A row's Edit and Delete as VoiceOver actions on the row | S19-19 (rows become the card's children) |
| Removing the composer's Observation delete | S19-16 |

## 4. Current state

| Area | Where | Today |
| --- | --- | --- |
| Canvas mouse | `macos/App/Features/GraphCanvas/GraphCanvasDocumentView.swift` `mouseDown(with:)` | No `rightMouseDown`; a Control-click is an ordinary click that selects |
| Pointer policy | `macos/App/Features/GraphCanvas/GraphCanvasPointerController.swift` `mouseDown`/`mouseUp`, `onItemAction` | Reports clicks and double-clicks on action targets; nothing for a secondary click |
| Row targets | `macos/App/Features/EvidenceGraph/EvidenceSubjectCard.swift` `actionTargets`, `editPropertyActionID`, `observationID(fromEditPropertyAction:)`; `EvidenceBridgeCard.actionTargets` | Each saved row is an `editProperty.<id>` band with `.doubleClick`; a bridge's extra rows too; the sentence has no row target |
| Pointer wiring | `macos/App/Features/EvidenceGraph/EvidenceGraphDocument.swift` `pointer.onItemAction`, `cards` (`state(_:)`) | Builds each card's `State` from hover and press; no menu state |
| Card state | `macos/App/Features/EvidenceGraph/EvidenceCanvasCard.swift` `EvidenceCanvasCard.State` | `hoveredActionID`, `pressedActionID`; no targeted row |
| Row paint | `macos/App/Features/EvidenceGraph/EvidenceCardView.swift` `paintRows(_:observations:tint:chip:ink:hovered:projectDir:cardinalityByKey:painter:)` | Hover is chip fill plus a 2 pt leading bar in ink; no targeted look |
| Card actions | `macos/App/Features/EvidenceGraph/EvidenceGraphModel+CardActions.swift` `performCardAction`, `beginDelete(subjectID:)`, `beginDeleteCitation`, `confirmPendingImpact` | The one card action table; `beginDelete` and `beginDeleteCitation` each paste the `getDeleteImpact` closure; the `.subject` and `.citation` cases each paste the `CatalogSavedWithoutRow` catch and the toast; no `.observation` case |
| Observation write | `macos/App/Features/Catalog/ObservationEntry/ObservationEntryModel.swift` `deleteObservation(id:)`; reached as `model.entry.entry` | Deletes and applies the effects with `.wroteEvidenceGraph(…, writes: [])`, so the row drops by patch; no graph caller |
| Row lookup | `macos/App/Features/EvidenceGraph/EvidenceCardEntryController.swift` private `static savedObservation(_:subjectID:in:)` and `savedObservation(_:subjectID:)`; `EvidenceCitedPropertyMarks.extraObservations(of:)` | The card's row lookup reads a primary card's rows only; a bridge's rows are found nowhere by id |
| Row words | `macos/App/Features/EvidenceGraph/EvidenceCardPartLayouts.swift` `EvidenceCardRowLayout.spoken(for:orders:)` | "Occupation, Farmer": the Impact title |
| Graph view | `macos/App/Features/EvidenceGraph/EvidenceGraphView.swift` `canvasPane`, `.pvDeleteImpact(flow: model.deleteImpact…)` | One Delete Impact sheet for the graph; failures before it opens show through `EvidenceGraphCanvasNotices` (`.deleteError`) |
| Kit menu | `macos/App/DesignSystem/Components/ContextMenu/PVActionMenu.swift` `.pvActionMenu(_:heading:width:accessibilityIdentifier:items:)`, `PVActionMenuItem`; `PVContextMenu.swift` `PVContextMenuState`, `PVContextMenuItem` (an enabled item dismisses the menu, then runs its action), `PVRightClickCatcherView.hitTest`/`mouseDown` | The menu on a view whose local coordinates match `state.origin`; the Control-click rule is written inline in the catcher |
| Engine | `core/database/observations/write.go` `Delete`; `core/database/deleteimpact` `GateEdgeLocked` | Impact and delete exist; an edge Observation is refused |
| Tests | `macos/ProvenenciaTests/GraphCanvasPointerHitTestingTests.swift`, `EvidenceGraphModelTests.swift` (`beginDeleteCitationPresentsItsImpact`, `confirmDeletesTheCitationNotASubject`) | Pointer and model precedents |

**Precedent.** S19-07 ([#1228](https://github.com/Jake-Robins-Studios/provenencia/pull/1228)) for the menu items and the Impact (tests T-15, T-16 in `EvidenceGraphModelTests`). S19-10 (#1246) added `.doubleClick` to `GraphCanvasActionTrigger` and its README row; copy that for the secondary click.

## 5. Decisions

| ID | Decision | Why | Rejected |
| --- | --- | --- | --- |
| D-1 | The canvas kit reports a secondary click (right-click, or a click that `PVRightClickCatcherView.isContextClick` calls one) through one new pointer callback with the topmost item, the action under the point, and the point in the scroll view's top-left coordinates. It fires only in `.idle` and `.selecting` with no gesture in progress. A Control-click returns from `mouseDown` before `makeFirstResponder`, `setShiftHeld` and `pointer.mouseDown`, so it never selects, presses or takes the keys; the `mouseUp` that follows finds no gesture. No enclosing scroll view: no report | The kit stays content-agnostic; the host decides what a menu is (kit README, Reuse contract) | A SwiftUI `.pvRightClickMenu` over the canvas — `hitTest` returns the document view, so it never sees the click |
| D-2 | A menu opens only on a saved row: an `editProperty.<id>` action on a Subject card or a bridge's extra row. The bridge's sentence, header, footer and empty canvas open none (user, 2026-12-11) | The menu acts on properties; a bridge has its own Edit and Delete | A sentence target with a blocked notice (board panels 3–4) |
| D-3 | The row being edited in place (`entry.editingObservationID`) opens no menu | Its band is the live row, not a saved row | — |
| D-4 | The open menu is model state, `EvidenceGraphModel.rowMenu`; `EvidenceGraphView` presents it with `.pvActionMenu` on the `GraphCanvasScrollView` it holds, through a `Binding<PVContextMenuState>` whose set clears `rowMenu` when not presented. The kit dismisses before it runs an item, so the targeted row clears as the item runs | One action-menu recipe; the menu floats in a panel over the canvas | An `NSMenu` (the board: the Citation menu's look); a kit change |
| D-5 | The menu's items are action ids run through `performCardAction`: Edit is `editPropertyActionID(observationID:)`, Delete the new `deletePropertyActionID(observationID:)`. `EvidenceRowMenu.items(subjectID:observationID:run:)` builds Edit then Delete, each calling `run(actionID)`; no heading (S19-07 Landed) | The card's one action table (`namedActions` comment); S19-14, S19-19 and S19-22 each add an id and a case | Menu closures calling model methods beside the table |
| D-6 | Edit is the existing row-edit case: it does what a double-click on that row does (S19-10 D-2) | One action, three ways in | A second edit path |
| D-7 | The `deleteProperty` case runs `entry.close()` (no question, as the card's Delete) and `Task { await beginDeleteObservation(observationID, subjectID:) }`. It asks Impact for `.observation` with the Observation's ref and `EvidenceCardRowLayout.spoken(for:orders:)` as title; a row no longer on its card does nothing. No card row is an edge Observation (a bridge's sentence keys are filtered out of its rows); an engine refusal would show as `PVDeleteImpact`'s gate notice | The row's own words; the engine owns the refusal | A title of the ref alone (the composer's) |
| D-8 | Confirming runs `entry.entry.deleteObservation(id:)` in a new `.observation` case of `confirmPendingImpact`, then the toast `toastObservationDeletedTitle` with `toastDeletedBody(ref:)` | The shared write and its declared patch (working rule "An Observation write patches its graph"); the toast as Subject and Citation deletes (S19-07 Landed) | `store.deleteObservation` directly — skips the patch |
| D-9 | Failures use what the graph has: an Impact read error is the canvas's `.deleteError` notice; a delete error stays in the open confirm (`DeleteImpactFlow.error`) | Already wired; meets M11 | A new error surface |
| D-10 | The targeted row paints the kind's chip fill and a 2 pt inset ring in kind ink, over hover; the card's `State.targetedActionID` holds the row's action id, set only on the menu's card | The board (line **Row menu**); one card repaints; one kind of key with hover | A view overlay over the canvas |
| D-11 | An item whose row has left its card meanwhile does nothing; the menu closes only as the kit's menus do | No action on a gone row | Watching the snapshot to close it — a second path for a rare case |
| D-12 | A card's saved row is found by one lookup, `EvidenceGraphSnapshot.savedRow(_:onCard:)`: a primary's rows or a bridge's extra rows. `EvidenceCardEntryController`'s lookup calls it and keeps its primary-only scope | One answer to "which rows does a card hold" | A second lookup on the model |
| D-13 | The graph model's three Impact asks share one private `askDeleteImpact(kind:id:ref:title:)`; its three confirm cases share one private `finishDelete(toast:ref:write:)` holding the `CatalogSavedWithoutRow` catch and the toast | The third copy of each | A `DeleteImpactFlow` overload for every feature (outside this PR's files) |

**Rules this plan bends.** The working rule "A row's context menu holds Edit, Delete and Move to Citation…" now says the menu is on saved property rows only and a bridge's sentence has none (user, 2026-12-11); the map carries it already. The brief's inventory line "Delete only on this board" is superseded by the board's **Row menu** line (Edit above Delete), which the map's scope entry already follows.

## 6. Design

### Codebase fit

| New *(this PR adds)* | Kind | Closest existing | Why not reuse or extend it |
| --- | --- | --- | --- |
| `GraphCanvasSecondaryClick` *(new)*, in `GraphCanvasHitTarget.swift`: `itemID: String?`, `actionID: String?`, `viewPoint: CGPoint` | type | `onItemAction`'s `(String, String)` | Needs the point and a click off any action |
| `GraphCanvasPointerController.onSecondaryClick` *(new)*, `secondaryClick(gridPoint:viewPoint:)` *(new)* | func | `mouseDown`/`mouseUp` | No drag or click count; through `pendingClick` it would select |
| `GraphCanvasDocumentView.rightMouseDown(with:)` *(new)* | override | `ArtifactRegionOverlay.rightMouseDown` | The document view owns the mouse |
| `PVRightClickCatcherView.isContextClick(_ event: NSEvent) -> Bool` *(new)*, static | func | the catcher's inline checks | One rule for both callers; the catcher uses it |
| `GraphCanvasCoordinates.topLeftPoint(_:in:flipped:)` *(new)*: `CGPoint` in a view of `CGSize`, flipping y when not flipped | func | `GraphCanvasCoordinates.viewPoint(fromDocumentPoint:camera:)` | That one maps document space; this is the scroll view's own frame for SwiftUI |
| `EvidenceSubjectCard.deletePropertyActionID(observationID:)`, `observationID(fromDeletePropertyAction:)` *(new)* | func | the `editProperty` pair | Same pattern, prefix `deleteProperty.`; no hit target uses it |
| `EvidenceRowMenu` *(new)*, `Features/EvidenceGraph/EvidenceRowMenu.swift`: `subjectID`, `observationID`, `origin: CGPoint`; `static func items(subjectID:observationID:run: (String) -> Void) -> [PVActionMenuItem]`; `func targetedActionID(onCard cardID: String) -> String?` | type | `CitationsMenu` | A row's menu and its open state |
| `EvidenceGraphModel.rowMenu: EvidenceRowMenu?`, `openRowMenu(_: GraphCanvasSecondaryClick)` *(new)* | var, func | `pendingImpact` | Menu state beside the sheet state |
| `EvidenceGraphModel.beginDeleteObservation(_:subjectID:)`, private `askDeleteImpact(kind:id:ref:title:)`, private `finishDelete(toast:ref:write:)` *(new)* | func | `beginDeleteCitation`, the `.citation` case | D-13 |
| `EvidenceGraphSnapshot.savedRow(_:onCard:)` *(new)* | func | `EvidenceCardEntryController`'s private static `savedObservation(_:subjectID:in:)` | D-12; the static calls it |
| `EvidenceCanvasCard.State.targetedActionID: String?` *(new)* | field | `hoveredActionID` | Another look and lifetime than hover |
| Keys `evidenceGraph.rowMenu.edit` = "Edit" (`L10n.EvidenceGraph.rowMenuEdit`), `evidenceGraph.rowMenu.delete` = "Delete…" (`rowMenuDelete`), `evidenceGraph.toast.observationDeletedTitle` = "Observation deleted" (`toastObservationDeletedTitle`) *(new)* | key | `editCitation`, `deleteCitation`, `toastCitationDeletedTitle` | Their words name a Citation |

**Builds on.** `.pvActionMenu`, `DeleteImpactFlow` and `.pvDeleteImpact`, `ObservationEntryModel.deleteObservation`, `performCardAction`, the S19-23 graph patch.
**Deletes.** None — nothing becomes dead.
**Next adds.** S19-14 adds a `moveProperty` id, its `performCardAction` case and its item. S19-19 lists `EvidenceRowMenu.items` as each row element's VoiceOver actions. S19-22's ⌘⌫ runs `deletePropertyActionID` on the focused row; S19-18's focused row opens the menu. S19-16 deletes `L10n.CitationComposer.deleteObservation` with the composer's delete.

### Reach

| New path or state | Destination | Checked: resets on the new id · handles a missing referent · shows the state |
| --- | --- | --- |
| Delete Impact for `.observation` from the graph | `.pvDeleteImpact` in `EvidenceGraphView`; `PVDeleteImpact` already titles kind `observation` | Its rows navigate through `onNavigate`; an Observation row in it opens the composer until S19-16, as for a Subject's Impact |
| `confirmPendingImpact` `.observation` | `ObservationEntryModel.deleteObservation` | The patch drops the row; an Observation the Promote footer or the edited row held is gone (D-7 closes the row first) |
| `rowMenu` while its row is deleted elsewhere | D-11 | Its items do nothing; T-9 |
| `savedRow(_:onCard:)` on a bridge | its extra rows | A sentence key's Observation is not found; T-14 |

### Scale

At the map's Scale (the 110-Subject Source): opening or closing the menu changes one card's `State`, so one card view rebuilds (`GraphCanvasItemLayer` compares models). A delete invalidates what the `observations` effect names: the graph by patch (no reload) and `ReadCitations` for the count, as a composer delete does today.

### Edges

- **Assumptions.** `topmostTarget` picks the card drawn on top; `action(at:in:)` the last action containing the point. A row band is never under another action except the bridge pencil, which wins and opens no menu (D-2). T-1, T-2.
- **Neighbors.** A double-click still edits (T-3); a plain click still selects; a Shift-click still toggles. Right-click on the live card's other rows opens the menu (AC-2.7); on its open row, no menu (D-3, T-5).
- **Removed inputs.** A deleted row's notes and portrait go with it; the engine reports them (AC-2.3). A deleted last row makes the card uncited, as the composer's delete does.
- **Real data.** None — no table-driven rule.
- **Untrusted size.** None — the menu has two items.

### Schema

None — no catalog change.

### Go core

None — `Delete` and Impact exist.

### FFI

None — `DeleteObservation` and `GetDeleteImpact` exist.

### macOS

| Building block | Component | Home | Notes |
| --- | --- | --- | --- |
| Row menu (CD-22) | `.pvActionMenu` (`PVContextMenuPanel`, `PVActionMenuRows`) | `EvidenceGraphView.canvasPane`, on `GraphCanvasScrollView` | Width default; accessibility id `evidenceGraph.rowMenu`, items `evidenceGraph.rowMenu.edit`, `evidenceGraph.rowMenu.delete` |
| Targeted row (CD-22) | painted | `EvidenceCardView.paintRows` | D-10 |
| Delete confirm (CD-22) | `PVDeleteImpact` | existing `.pvDeleteImpact` | Prefix `evidenceGraph.deleteImpact` |
| Toast | `session.toasts` | existing | D-8 |

Frame `cd-11` in words. Panel 1: John Henry Hale's card at rest (Name, Occupation, Residence); the Occupation row filled with the Person chip colour inside a 2 pt kind-ink ring inset from the row's edges; beside the pointer, the kit's action menu with Edit, then Delete, no heading, no divider, Delete in the ordinary text colour. Panel 2: the kit's Delete Impact confirm, "Delete observation OBS-4K8TD?", with the title line "Occupation, Farmer" and the destructive Delete button.

States: none listed (the menu always has both items enabled); error per D-9. Accessibility: the menu panel is the kit's (VoiceOver reads its rows); the row's own VoiceOver actions are S19-19's.

### Strings

L10n keys *(new)*: the three in Codebase fit. The comment of `L10n.EvidenceGraph.toastDeletedBody(ref:)` becomes "Toast body after a Citation, Subject or Observation is deleted from the Evidence graph; argument is its ref".

## 7. Steps

**STEP-1 — The kit reports a secondary click**
Files: `DesignSystem/Components/ContextMenu/PVContextMenu.swift` (`isContextClick`, the catcher uses it), `GraphCanvasHitTarget.swift`, `GraphCanvasCoordinates.swift`, `GraphCanvasPointerController.swift`, `GraphCanvasDocumentView.swift` (all under `macos/App/`).
Do: D-1. `viewPoint` is `GraphCanvasCoordinates.topLeftPoint(scroll.convert(event.locationInWindow, from: nil), in: scroll.bounds.size, flipped: scroll.isFlipped)` with `scroll = enclosingScrollView`.
Check: T-1, T-2, T-3, T-13; `scripts/test.sh swift -only-testing:ProvenenciaTests/GraphCanvasPointerHitTestingTests` passes.

**STEP-2 — One row lookup, the delete id and the menu's state**
Files: `Features/Workspace/Session/EvidenceGraphSnapshot.swift`, `EvidenceCardEntryController.swift`, `EvidenceSubjectCard.swift`, `EvidenceRowMenu.swift` *(new)*, `EvidenceGraphModel.swift`, `EvidenceGraphModel+CardActions.swift`, `EvidenceGraphDocument.swift` (wire `pointer.onSecondaryClick` to `model.openRowMenu`), `L10n.swift`, `Localizable.xcstrings`. Skill: `add-localized-string`.
Do: D-2, D-3, D-5, D-6, D-12. `openRowMenu` sets `rowMenu` for a saved-row click and clears it for any other.
Check: T-4 to T-7, T-14.

**STEP-3 — The targeted row**
Files: `EvidenceCanvasCard.swift`, `EvidenceGraphDocument.swift` (`state(_:)` sets `targetedActionID` from `model.rowMenu?.targetedActionID(onCard:)`), `EvidenceCardView.swift`. Skill: `add-ui-component`.
Do: D-10.
Check: T-8; the app shows the targeted row per frame `cd-11` panel 1.

**STEP-4 — Present the menu**
Files: `EvidenceGraphView.swift`.
Do: D-4. `run` calls `model.performCardAction(subjectID:actionID:)` and `navigation.go(to:)` on a returned location, as `pointer.onItemAction` does.
Check: right-click a row in the app; the menu opens at the pointer at two zooms; Escape closes it.

**STEP-5 — Delete**
Files: `EvidenceGraphModel+CardActions.swift`, `L10n.swift`, `Localizable.xcstrings`.
Do: D-7, D-8, D-9, D-13 (move `beginDelete(subjectID:)`, `beginDeleteCitation` and both confirm cases onto the helpers).
Check: T-9 to T-12; `beginDeleteCitationPresentsItsImpact` and `confirmDeletesTheCitationNotASubject` still pass.

**STEP-6 — Docs**
Files: `macos/App/Features/GraphCanvas/README.md` (Input mapping: a secondary-click row; Coordinate seams: the scroll view's top-left space `onSecondaryClick` reports), the header comment of `GraphCanvasPointerController.swift` (points are grid space except `viewPoint`), the header comment of `PVActionMenu.swift` (an AppKit host may report the click and present `.pvActionMenu` over its own state), `.agents/skills/add-ui-component/SKILL.md` (the action-menu line, the same note), `docs/deployment-plan/spike-19/evidence-entry-on-cards.md` §3 "The row's context menu" (Edit opens the row inline; Delete has no edge-row notice, since no card row is an edge Observation), `completed.md`, `deployment-plan.md` (map row), this plan (status), `design/README.md` (S19-13 shipped CD-22).
Do: per the Definition of done.
Check: links resolve; `scripts/lint.sh` prints lint: PASS.

Commits: one per behavior. The subject is one full imperative sentence that says what changed for the researcher, ending in a period, like the rest of `git log`. No WIP commits.

## 8. Tests

| ID | Layer | File · test | Case: input → expected | Covers |
| --- | --- | --- | --- | --- |
| T-1 | Swift | `GraphCanvasPointerHitTestingTests.swift` `secondaryClickReportsTheItemAndAction` *(new)* | idle; secondary click inside an item's action → one report with item, action and view point; on an item outside actions → item, nil action; on empty canvas → nil, nil; `onSelect` never called | D-1, AC-1.3 |
| T-2 | Swift | same · `secondaryClickIsIgnoredWhileArmedOrDragging` *(new)* | `.placing`, `.connecting`, mid item drag → no report | D-1, AC-1.7 |
| T-3 | Swift | same · `secondaryClickLeavesDoubleClickWorking` *(new)* | after a secondary click, a double-click on a `.doubleClick` action runs `onItemAction` once | D-1 |
| T-4 | Swift | `EvidenceGraphModelTests.swift` `rowMenuOpensOnlyOnASavedRow` *(new)* | a row action → `rowMenu` with subject, observation, origin; header Edit, Add property, a bridge's `editCitation`, nil action → nil, and an open menu clears | D-2, AC-1.1, AC-1.3, AC-1.4 |
| T-5 | Swift | same · `rowMenuSkipsTheRowBeingEdited` *(new)* | row open for edit on obs A → secondary click on A gives nil; on obs B gives B | D-3, AC-2.7 |
| T-6 | Swift | same · `rowMenuItemsAreEditThenDelete` *(new)* | `EvidenceRowMenu.items` → titles Edit, Delete; running each calls `run` with `editPropertyActionID` then `deletePropertyActionID` of the row | D-5 |
| T-7 | Swift | same · `rowMenuEditDoesWhatADoubleClickDoes` *(new)* | Edit's id on a text row → `entry.editingObservationID` is the row; on a name row → its sheet shows; on a bridge's extra row → the composer location for it | D-6, AC-1.5 |
| T-8 | Swift | same · `rowMenuTargetsOneCard` *(new)* | `EvidenceRowMenu(subjectID: "s1", observationID: "a", …).targetedActionID(onCard:)` → the row's edit id for "s1", nil for "s2" | D-10 |
| T-9 | Swift | same · `beginDeleteObservationPresentsItsImpact` *(new)* | → `pendingImpact` kind `observation`, its id, ref, title "Occupation, Farmer"; a bridge's extra row works; a gone row presents nothing | D-7, AC-2.1, AC-1.4 |
| T-10 | Swift | same · `confirmDeletesTheObservation` *(new)* | `store.nextWriteEffects` carries the deleted id; confirm → `deleteObservation id=…` once, no `deleteSubject`, the row gone from the cached graph, one success toast with the ref | D-8, AC-2.2 |
| T-11 | Swift | same · `deleteObservationFailuresAreShown` *(new)* | Impact read throws → `canvasNotice` `.deleteError`; delete throws after confirm → `pendingImpact` kept, `deleteImpact.error` set, row kept | D-9, AC-2.5, AC-2.6 |
| T-12 | Swift | same · `deletePropertyClosesTheOpenRow` *(new)* | open row with typed text on s1, `performCardAction` with another row's delete id → the row closed, no question, `pendingImpact` set | D-7, AC-2.7 |
| T-13 | Swift | `GraphCanvasCoordinatesTests.swift` `topLeftPointFlipsAnUnflippedView` *(new)* | (10, 30) in 100×200, not flipped → (10, 170); flipped → (10, 30) | D-1 |
| T-14 | Swift | `EvidenceGraphSnapshotTests.swift` `savedRowFindsPrimaryAndBridgeExtraRows` *(new)* | a primary's row → found; a marriage's Date → found; its sentence's edge Observation → nil; another card's row → nil | D-12 |

The targeted look itself is a manual check. AC-1.6, AC-2.3 and AC-2.4 are manual checks (the kit's popup and Delete Impact recipe have their own tests).

Must stay green: everything `scripts/gate.sh` runs. Most likely to break: `GraphCanvasPointerHitTestingTests`, `EvidenceGraphModelTests`, `EvidenceGraphKeyRoutingHostedTests`.

## 9. Definition of done

```
- [ ] Every AC in §2 is true: test name or manual check line for each
- [ ] Every T-# in §8 exists and passes
- [ ] scripts/lint.sh prints lint: PASS before the implementer reports; the orchestrator's gate.sh --no-perf run, beside review, prints gate: PASS (no perf) (gofmt, go vet, go test, go-verify, Xcode tests with no Swift warning, catalog and plan-doc checks); the orchestrator's one full run on the head merged with main prints gate: PASS (go-perf runs when the branch changes `api/`, `core/` (`core/version.go` aside), `go.mod`, `go.sum`, or the scripts the perf run goes through (`scripts/perf.sh`, `scripts/perf-report.py`, `scripts/test.sh`, `scripts/lib/checks.sh`))
- [ ] No Out line was implemented; no code outside §4 / §6 was refactored
- [ ] New user-facing copy is in L10n + Localizable.xcstrings; no stale strings left
- [ ] Sweep: each renamed or deleted name `rg`'d by its old, qualified name across `.agents/`, `.cursor/rules/`, `docs/*.md` and `L10n.swift` with no hit left; `scripts/check-guidance-names.py` passes (lint.sh runs it)
- [ ] UI matches the brief inventory and frame cd-11 panels 1–2; no new kit primitive
- [ ] Version bump minor (VERSION, core/version.go, MARKETING_VERSION together)
- [ ] This plan: Status → Landed in #N (date); a Landed note lists every difference from the plan
- [ ] deployment-plan.md: map row status; completed.md: one short paragraph of what shipped
- [ ] Brief stays in spike-19/design/ (it gates later PRs); design/README.md notes S19-13 shipped CD-22
- [ ] Docs updated per STEP-6: canvas README, two header comments, add-ui-component, feature §3
- [ ] PR description: what shipped, AC evidence, deviations, manual check
```

## 10. Manual check

Use the 110-Subject Source's graph, at Regular and at Wide, light and dark.

1. Right-click a text row on a Person card: the menu opens at the pointer with Edit, then Delete; the row shows the Person chip fill and the 2 pt inset ring, as frame `cd-11` panel 1; the selection does not change. Escape closes it and the row returns to rest (AC-1.1, AC-1.6).
2. Control-click the same row: the same menu (AC-1.2). Right-click the header, Add property, the footer, empty canvas and a bridge's sentence: no menu (AC-1.3).
3. Edit: the row opens in place. On a date row, Edit opens its sheet (AC-1.5).
4. Delete on a plain row: the confirm reads "Delete observation OBS-…?" with "Occupation, Farmer"; Cancel leaves it (AC-2.4); Delete removes the row with no reload flash, the Citations control's count drops, a toast names the ref (AC-2.1, AC-2.2).
5. Delete on a likeness row set as a person's portrait: the confirm lists the portrait (AC-2.3).
6. Right-click a marriage bridge's Date row: Edit and Delete; Delete works (AC-1.4).
7. Arm Place, right-click a row: no menu (AC-1.7).
8. With row A's menu open, right-click row B (and Control-click row B): B's menu is open at the pointer.

## 11. Risks and stop conditions

| Risk | Mitigation |
| --- | --- |
| The menu opens away from the pointer when the scroll view is not flipped | STEP-1 converts once to the scroll view's top-left coordinates; manual check 1 at two zooms |
| A Control-click also selects the card | T-1 asserts no `onSelect` |
| `PVActionMenu`'s popup steals the canvas's first responder and an open row's keys | D-7 closes the row before Delete; the menu only opens on a click |

**Stop and report if:**

- `.pvActionMenu` cannot present at a point on `GraphCanvasScrollView` without a change to `PVContextMenu` (D-4).
- `ObservationEntryModel.deleteObservation` does not drop the row from the cached graph when the effects carry its id (T-10).
- `PVDeleteImpact` cannot show a target of kind `observation` with a title.
- A saved row's band is under an action other than the bridge pencil, so `action(at:in:)` does not return the row.

## 12. Open questions

None.

## 13. PR

**Title:** S19-13 — Delete from a row's context menu
**Body:** objective in one sentence; what shipped against each US; AC evidence; deviations from the plan; manual check; `Plan: docs/deployment-plan/spike-19/prs/S19-13-row-context-menu.md`.
