# S19-07 — New, Edit and Delete Citation from the control

**Status:** Landed in #1228 (2026-12-10)
**Spike / slice:** Spike 19 · Slice 2 — The Citations control
**Map row:** [`../deployment-plan.md`](../deployment-plan.md#pr-map)
**Brief:** [S19-D2](../design/archive/S19-D2-citations-new-menu-count.md), board agreed 2026-12-10
**Board:** the Evidence graph board, https://claude.ai/artifact/VTZV29RdLdoNapYLDiEEZd, canvas "Evidence graph canvas", section "Spike 19 · S19-D2", frames `cn-1a` (Regular, expanded), `cn-1b` (Wide), `cn-1c` (beside the notices and legend), `cn-2` (Regular, collapsed), `cn-3` (the context menu, expanded and collapsed), `cn-4` (states); its notes are the board's file "S19-D2 board decisions". Agreed 2026-12-10. Decisions: New Citation, expanded, sits in the header's actions left of Hide Citations, a secondary small `PVButton` with `.plus` and its label; collapsed, an icon-only 36 × 28 outline button (`barButton`) in the top row after Open, so the top row is switcher, Open, New Citation, Show Citations. The count, expanded, is a muted caption trailing the ref line in the composer's words ("No observations" faint); the label truncates first and the row stays 56pt. Collapsed, the number alone, trailing and vertically centred, 0 faint; hover help adds the words. The context menu is the kit's right-click menu (`.pvRightClickMenu`) on each row and compact button, Edit Citation then Delete Citation…; the right-clicked row takes only the hover fill. No ⋯ button. The board draws the control bottom-right with the notices top-right, from S19-D1's original frames; the app's corner wins (S19-06's manual check, user 2026-12-10: control top-right, notices bottom-right under it): S19-07 does not move the control.
**Depends on:** S19-06 (landed [#1223](https://github.com/Jake-Robins-Studios/provenencia/pull/1223)), S19-D2
**Blocks:** S19-22, S19-28, S19-31Q
**Branch:** `s19-07-new-edit-delete-citation`
**Version bump:** none — no catalog, FFI or format change ([`docs/versioning.md`](../../../versioning.md))
**Skills to load:** [`add-ui-component`](../../../../.agents/skills/add-ui-component/SKILL.md), [`add-localized-string`](../../../../.agents/skills/add-localized-string/SKILL.md), [`add-swift-test`](../../../../.agents/skills/add-swift-test/SKILL.md), [`add-workspace-location`](../../../../.agents/skills/add-workspace-location/SKILL.md), [`add-workspace-place`](../../../../.agents/skills/add-workspace-place/SKILL.md)
**Rules that bind:** `.cursor/rules/swift-tests.mdc`
**Context:** [feature §2](../evidence-entry-on-cards.md#2-the-citations-control); [the composer as a page of the graph](../composer-in-graph.md); working rules "The Citations control floats over the canvas…", "The selected Citation is UI state…" (with its amendment: the location is the truth while the composer shows), "Every move between the cards and the composer is a history entry"
**Planned:** 2026-12-10 against `main` @ `d9def04` (after S20-19)
**Landed:** differences from the plan. The right-click menu has no heading: `pvRightClickMenu(title:)` takes a localized resource and the row's ref is a runtime value, and D-8 allows no kit change. `CitationComposerModel.saveCitation()` builds the page it expects with `WorkspaceLocation.followingCitation`, the one transform `followCitation` also uses (an update leaves the Observation focus alone). `ListedText.observationWords` is computed from `observationCount`, not stored. The DoD's `docs/navigation-history.md` does not exist (the doc is archived under spike-3 and does not mention the composer); the rule is recorded in `docs/catalog-caches.md`. `CitationComposerModel` sets `context.onCitationChange` at the end of `init`, after every stored property. Review calls added after the plan: a Save that returns to the graph posts a success toast naming the Citation (`L10n.CitationComposer.savedToast`) and stays on the composer, with no leave dialog, while an Observation draft is open; a Citation or Subject delete confirmed on the graph posts a success toast naming its ref. The kinds Swift sends to GetDeleteImpact are `DeleteImpactKind`, pinned to Go by `TestSwiftDeleteImpactKindsAreDeleteImpactKinds`.
**Review:** [`S19-07-new-edit-delete-citation.review.md`](S19-07-new-edit-delete-citation.review.md) — Ready with changes after round 2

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

The Citations control (S19-06) lists the shown Artifact's Citations and selects one. A researcher still makes a Citation through a card's Add property, and edits or deletes one only in the composer. This PR adds **New Citation** to the control, a right-click menu on each Citation with **Edit Citation** and **Delete Citation…** for the Citation clicked, and each Citation's **Observation count**. The composer writes the Citation it shows into its history entry, and that entry selects it on the graph: Save, Back and the composer's own Citation picker all leave the graph on the Citation the researcher last saw.

**Why now.** Bar 2 ("a new Citation is ready to use") and slice 2's Check. The selection becomes location state now, not in S19-28 (user, 2026-12-10), so S19-28 only folds the composer into the graph's page.

**What stays.** The control's place, size, rows, selection rule and collapse (S19-06). The composer's layout and its Add property and Connect entries. A card's Add property.

## 2. User stories

**US-1.** As a researcher, I start a Citation from the control and come back to the graph with it selected.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-1.1 | Page 23 shown, `CIT-9PW4D` selected; click New Citation | The composer opens on a blank Citation on Page 23; nothing is created yet |
| AC-1.2 | In it, type a transcription and Save | The Citation is created, the app shows the graph, and the new Citation is selected in the control, last in the list |
| AC-1.3 | Click New Citation, then Back without saving | The graph shows `CIT-9PW4D` still selected; no Citation was created |
| AC-1.4 | The control is collapsed | New Citation is still one click (CN-2) |
| AC-1.5 | The shown Artifact has no Citations | The control shows the note and New Citation (CN-3) |
| AC-1.6 | After AC-1.2, Back | The composer on the new Citation, its fields filled in; Back again → the graph |

**US-2.** As a researcher, I edit or delete a Citation from its right-click menu.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-2.1 | `CIT-9PW4D` selected; right-click `CIT-3XF8N` | A menu at the pointer: Edit Citation, then Delete Citation… (CN-6); `CIT-9PW4D` stays selected |
| AC-2.2 | Choose Edit Citation | The composer opens on `CIT-3XF8N`, its fields filled in; Back → the graph with `CIT-3XF8N` selected |
| AC-2.3 | Change its label, Save | The graph shows, `CIT-3XF8N` selected, its row with the new label |
| AC-2.4 | Edit, switch to `CIT-7K2QM` in the composer's Citation picker, then Back | The graph shows `CIT-7K2QM` selected |
| AC-2.5 | Edit, switch the composer to Enumerator's notes, then Back | The graph shows Enumerator's notes, and its Citation as the composer left it |
| AC-2.6 | Delete Citation… on an unselected Citation with 3 Observations | The graph's DeleteImpact sheet lists what goes with it; Delete removes it; the list has one row fewer and the cards lose its rows |
| AC-2.7 | Delete the selected Citation of three; then of two | None is selected; with one left, that one is selected. Deleting an unselected one leaves the selection |
| AC-2.8 | Collapsed; right-click a compact button | The same menu, for that Citation (CN-6) |
| AC-2.9 | VoiceOver on a row | Its actions list Edit Citation and Delete Citation… |

**US-3.** As a researcher, I see how much each Citation backs.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-3.1 | `CIT-7K2QM` cites 12 Observations, `CIT-3XF8N` none | Expanded rows read "12 observations" and "No observations" (CN-4); collapsed buttons show "12" and "0" (CN-5) |
| AC-3.2 | Add property on a card saves a row citing `CIT-9PW4D` | Its count goes up by one without reopening the graph |
| AC-3.3 | VoiceOver on a row | Its label reads the count words after the Citation's label (brief § 2.1) |

## 3. Scope

| In | Covered by |
| --- | --- |
| New Citation, expanded and collapsed (CN-1, CN-2, CN-3) | STEP-6, AC-1.1, AC-1.4, AC-1.5 |
| The new-Citation location: a composer location with an Artifact and nothing else | STEP-3, AC-1.1, AC-1.3 |
| The composer writes its open Citation into its entry; one hook selects it on the graph; the session holds the only copy | STEP-1, STEP-2, STEP-4, AC-1.2, AC-1.6, AC-2.3–2.5 |
| Save returns to the graph from the control's entries; crumb "Citations" | STEP-5, AC-1.2, AC-2.3 |
| The right-click menu, Edit Citation and Delete Citation… (CN-6, CN-7) | STEP-6, STEP-7, AC-2.1–2.9 |
| The Observation count (CN-4, CN-5) | STEP-6, AC-3.1–3.3 |
| Wide (CN-W1), nothing else changes (CN-8) | STEP-6, manual check |

| Out | Home |
| --- | --- |
| The composer as a page of the graph; one view identity of Source and graph | S19-28 |
| The composer's layout and two columns | S19-17 |
| New Citation in a Graph menu, with a shortcut | S19-22 |
| Focus and Tab for the control's buttons | S19-19 |
| A card's Add property pointing at New Citation when none is selected | S19-08 |
| Save returning to the graph from Add property, Connect and a Subject's Edit | S19-28 |
| The graph form's "Open in citation composer" link opening the Artifact's Citation, not a blank one | S19-31Q |
| A ⋯ menu button on the control | not planned: the row's right-click menu is the one place (user, 2026-12-10) |
| The composer's own Delete (`CitationComposerModel.askDeleteCitation`) going through the graph's flow | S19-28 |

## 4. Current state

| Area | Where | Today |
| --- | --- | --- |
| Control | `macos/App/Features/EvidenceGraph/EvidenceGraphCitationsControl.swift` `EvidenceGraphCitationsHost`, `EvidenceGraphCitationsControl` (`expanded`, `barButton`), `EvidenceGraphCitationRow` | Lists and selects; no New Citation, no menu, no count |
| Control model | `EvidenceGraphCitationsModel.swift` `memory`, `selectArtifact(_:)`, `selectCitation(_:)`, private `write(_:)` | Holds a second copy of the session's memory, read once at init: a write elsewhere is not seen while it is mounted |
| Memory | `EvidenceGraphCitations.swift` `EvidenceGraphCitationMemory`; `WorkspaceSession.swift` `EvidenceGraphViewMemory.citations`, `graphViews` (`@ObservationIgnored`), `graphCitations(for:)`, `setGraphCitations(_:for:)` | Not observed: no view re-reads it on a change |
| Commit hook | `WorkspaceNavigation.swift` `connect(to:)` → `onLocationCommit` → `session.apply(location:)`, `session.applyHistoryState(_:kind:)` | Runs on every push, replace and history move; nothing reads a composer location into the graph |
| Follow | `WorkspaceNavigation.followArtifact(_:surface:graphID:adjust:)` | Writes the Artifact into the current entry in place; no Citation counterpart |
| Entry | `macos/App/Features/CitationComposer/CitationComposerEntry.swift` `init(location:)`, `identityKey` | A location with a Citation and no Subject parses as `.edit` with `subjectID` "" (reconciler and delete-impact links); one with only an Artifact fails. The Citation is checked before Connect, and the fallback `.addProperty` carries no `composerEntry`, so a location whose Citation is written or cleared changes kind (Connect → `.edit`, pencil `.edit` → `.addProperty`, bridge new-cite `.addProperty` → `.edit`) and its key: writing the open Citation into the entry would remount it |
| Place | `macos/App/Features/Workspace/Session/PlaceRegistry.swift` `.sourceCitationComposer` `matches` | Needs a Subject, a Connect prefill or a Citation. The graph form's link (`SourceGraphFormModel.composerLocation(artifactID:)`) names only an Artifact and matches nothing |
| Composer prepare | `CitationComposerModel.swift` `prepare()` (line 456) | No Citation and no Subject → `.subjectMissing` |
| Composer's open Citation | `CitationComposerContext.swift` `citationID` (written by `createCitationIfNeeded` and `CitationComposerModel.activeCitationID`); `CitationComposerModel.selectedArtifactID`'s setter calls `followArtifact` and clears `citationId` when no Citation is open | The open Citation never reaches the location |
| Composer Save | `CitationFieldsDraft.saveCitation()`; button in `CitationComposerEvidenceColumn.swift` (`citationComposer.saveCitation`) | Saves and stays |
| Breadcrumb | `WorkspaceLocationLabels.swift` `surfaceLabel(for:)` → `L10n.CitationComposer.breadcrumbCitationFor(scope:)` | "Citation for …" with no title |
| Graph delete | `EvidenceGraphModel+CardActions.swift` `beginDelete(subjectID:)`, `confirmPendingImpact()`; sheet in `EvidenceGraphView.swift` | One `DeleteImpactFlow`; confirm always deletes a Subject, through `session.saving { }` with `catch is CatalogSavedWithoutRow {}` (S20-19) |
| Row text | `macos/App/Platform/CitationLineDisplay.swift` `ListedText`, `listed(_:)` | The one text rule of a listed Citation; no count |
| Effects | `core/database/effects/registry.go` `"citations"`; `.citationsByArtifact` | A Citation create, edit or delete refreshes the control's list, the counts and the graph's rows |
| Tests | `macos/ProvenenciaTests/EvidenceGraphCitationsTests.swift`, `CitationComposerModelTests.swift`, `EvidenceGraphModelTests.swift`, `PlaceRegistryTests.swift`, `WorkspaceNavigationTests.swift`, `WorkspaceToolbarBreadcrumbTests.swift` | |

**Precedent.** The Source page cover's right-click menu: `SourcePageIdentityHeader.coverThumbnail` (`.pvRightClickMenu`), with items built by a pure function as `SourcePageMenu.items(offersListEntry:isBuilding:actions:)` does. `followArtifact` is the in-place write the Citation copies. A card's Delete (`beginDelete(subjectID:)`) is the Citation's Delete with another kind; `CitationComposerModel.askDeleteCitation()` builds the same target.

## 5. Decisions

| ID | Decision | Why | Rejected |
| --- | --- | --- | --- |
| D-1 | A composer location with an Artifact and no Subject, Citation or Connect prefill is the **new-Citation entry**: `CitationComposerEntry.newCitation` and a `PlaceRegistry` match. No new `CitationComposerEntryKind`; nothing new is persisted | The location already says it; the graph form's link opens a blank Citation (user, 2026-12-10) | A persisted `newCitation` kind |
| D-2 | The composer writes its open Citation into its entry in place: `CitationComposerContext.citationID` reports each change, and the model calls `navigation.followCitation` | One path covers create, load, picker, Artifact switch | Writing on Save only: misses Back and the picker |
| D-3 | One hook, `WorkspaceSession.selectFromComposer(_:)`, runs in `onLocationCommit` beside `applyHistoryState`: a composer location naming a graph and an Artifact applies `showing(artifactID:)`, and with a Citation too, `selecting(citationID:artifactID:)` | The location is the truth while the composer shows (map working rule) | The composer writing the graph's memory itself |
| D-4 | The session holds the only copy of the Citation memory, observed; the control model reads it and writes through `selecting` and `showing` | Two holders drift (`memory` read once at init) | Keeping `memory` and syncing it |
| D-5 | `init(location:)` parses `.connect` first whenever the Connect prefill is present. `.addProperty`, `.edit` and `.newCitation` share one key, `"\(sourceID)-cite-\(graphID)-\(subjectID)"`; `.connect` keeps its own. The mounted model's frozen `entry` keeps its kind | D-2 rewrites the entry, which can change its parsed kind; it must not remount | Keeping per-kind keys and pushing on each change |
| D-6 | Save goes to the graph when the entry has no Subject and is not Connect (`savesBackToGraph`); `CitationComposerModel.saveCitation()` reads `page` before the save, awaits it, then builds `expected = page` with `citationId = context.citationID` and `observationId` nil (what `followCitation` wrote) and calls `navigation.goAfterSave(from: expected, to: graphLocation())`. It returns `true` only with no `error` and a Citation id; a create whose reply was lost shows S20-19's error and stays | The control's entries; S19-28 makes it universal. `goAfterSave` is the window's rule for a save's own move | `go(to:)` after the await |
| D-7 | A composer location with no title reads "Citations" in the crumb; the control's locations carry no title or ref | S19-28's word (user, 2026-12-10) | "Citation for CIT-…" |
| D-8 | Each row (expanded and compact) carries `.pvRightClickMenu` with items from a pure `CitationsMenu.items(citationID:actions:)`, flat; the actions take the row's id; right-click does not select | The click names the Citation (user, 2026-12-10); the recipe gives VoiceOver actions; no kit change | A ⋯ `PVMenuButton` on the selection |
| D-9 | `EvidenceGraphModel` owns the actions: `newCitationLocation()`, `editCitationLocation(_ citationID:)`, `beginDeleteCitation(_ citationID:)`; Edit does not select first: the composer's location selects it (D-3); the host passes closures; the control stays free of navigation and the store | Testable on the model | Logic in the host's closures |
| D-10 | `confirmPendingImpact()` dispatches on `GraphDeleteKind(target.kind)` *(new, private enum: `subject`, `citation`)*; an unknown kind deletes nothing. The Citation branch calls `store.deleteCitation` through `session.saving { }` and catches `CatalogSavedWithoutRow` as the Subject branch does (S20-19) | One sheet per page, typed | String compares |
| D-11 | The count lives in `CitationLineDisplay.ListedText` (`observationCount`, `observationWords` from `citationStepperCount(count:)`); expanded, a muted mono caption trailing the ref line; collapsed, the number as `Text(verbatim:)` | One text rule for listed Citations; the composer's caption style | `PVBadge` |

**Rules this plan bends.** None.

## 6. Design

### Codebase fit

| New *(this PR adds)* | Kind | Closest existing | Why not reuse or extend it |
| --- | --- | --- | --- |
| `EvidenceGraphCitationMemory.selecting(citationID:artifactID:) -> Self`, `showing(artifactID:) -> Self` *(new)* | pure funcs | `selectCitation(_:)`'s and `selectArtifact(_:)`'s bodies | Moved so the hook and the model share them |
| `WorkspaceSession.graphCitationMemory` *(new, observed, `private(set)`)*; `selectFromComposer(_:)` *(new)* | stored dict, method | `graphViews` (camera stays there, ignored) | Observed apart from the camera, which writes on every pan |
| `WorkspaceNavigation.followCitation(_:surface:graphID:)` *(new)* | method | `followArtifact` | Same guard; sets `citationId`, clears `observationId` when it changes |
| `CitationComposerContext.onCitationChange` *(new)* | closure | — | `citationID`'s `didSet` calls it |
| `CitationComposerEntry.newCitation(sourceID:graphID:artifactID:)` *(new)*, `savesBackToGraph` *(new)* | case, property | `.addProperty` | Extends the enum |
| `CitationComposerModel.saveCitation()` *(new)* | method | `CitationFieldsDraft.saveCitation()` (now returns `Bool`) | Adds the move after a save |
| `EvidenceGraphModel.newCitationLocation()`, `editCitationLocation(_:)` *(new)* | funcs | `composerLocation(for:…)` | Those need a Subject |
| `EvidenceGraphModel.beginDeleteCitation(_:)` *(new)* | method | `beginDelete(subjectID:)` | Another kind on the same flow |
| `CitationsMenu` *(new)* in `EvidenceGraphCitationsControl.swift` | enum, pure | `SourcePageMenu` | Its own items |
| L10n keys, § Strings *(new)* | keys | `L10n.EvidenceGraph` | The control's namespace |

**Builds on.** `.pvRightClickMenu`, `DeleteImpactFlow`, `goAfterSave`, `followArtifact`'s guard, the `citations` effect read.
**Deletes.** `EvidenceGraphCitationsModel.write(_:)` and its stored `memory` (now a computed read of the session); `EvidenceGraphViewMemory.citations`; `selectCitation`'s and `selectArtifact`'s inline rules.
**Next adds.** S19-22's Graph menu item calls `newCitationLocation()`. S19-28 moves the composer under `.sourceGraph`'s identity and drops `savesBackToGraph`. S19-31Q gives the graph form's link a Citation.

### Reach

| New path or state | Destination | Checked |
| --- | --- | --- |
| The graph form's link (Artifact only) | now `.newCitation`: a blank Citation | Agreed (user, 2026-12-10) |
| A reconciler or delete-impact link with no Subject | `.edit` with subject "": now also saves back to the graph and shares D-5's key | Both are Citation links; T-8 |
| A reconciler or delete-impact link with no title | the crumb now reads "Citations" (D-7) | Deliberate: the composer's word |
| A composer location on history restore naming an Artifact and a Citation | `selectFromComposer` reselects it | Location is the truth; T-4 |
| The new-Citation entry with a Source with no Artifacts | `noArtifactGate` as today | — |
| Edit on a Citation deleted meanwhile | `prepare()` `.loadFailed` "citationMissing" | As today |
| Delete of the selected Citation | `resolvedID` | Falls to the only one or none (AC-2.7) |

### Scale

About 5 Citations on one Artifact, 110 Subjects. A create, edit or delete is one write whose effects revalidate one Artifact's Citation list, the counts and the rows, as a composer save does today. A commit hook is one dictionary compare; the memory is written only when it changes, so observing it invalidates the control on a selection, never on a pan.

### Edges

| Input | Through | Holds |
| --- | --- | --- |
| A composer location pushed while a composer with the same Source, graph and Subject shows | D-5's key: no remount; the frozen entry does not reload | No such push exists today (links come from the graph, the reconciler and delete-impact sheets, none shown inside the composer with a same-Subject row). Stop condition if one is found |
| An Artifact switch in the composer with no Citation open | `followArtifact` clears `citationId`; the location becomes a new-Citation location | Same key, no remount; T-6 |
| `selectFromComposer` on an Add property entry | Its `citationId` is the graph's selection at entry, or the one created | Reselects the same; harmless |

### Schema · Go core · FFI

None — Swift only.

### macOS

| Building block | Component | Home | Notes |
| --- | --- | --- | --- |
| New Citation | `PVButton` secondary `.md`, `.plus`; through `barButton` when icon-only | `EvidenceGraphCitationsControl` | Placement and label: board `cn-1a`, `cn-2` |
| Context menu | `.pvRightClickMenu(title:accessibilityIdentifier:items:)`, items `CitationsMenu.items` | on `EvidenceGraphCitationRow`, expanded and compact | Title: the row's ref. Identifiers `evidenceGraph.citations.menu`, `.menu.edit`, `.menu.delete` |
| Count, expanded | muted caption, faint at 0 | `EvidenceGraphCitationRow.lines`, ref line trailing; the label truncates first | Inside 56pt |
| Count, collapsed | the number, faint at 0 | `EvidenceGraphCitationRow.compactLines`, trailing, vertically centred | Inside 48pt; help adds the words |
| Delete impact | existing sheet | `EvidenceGraphView` | Kind `"citation"`; ref `citation.ref`; title `CitationLineDisplay.listed(row).label`, or `untitledCitation` when empty |

VoiceOver: a row's label adds `observationWords` after the label (AC-3.3).

### Strings

| Key *(new)* | Value |
| --- | --- |
| `L10n.EvidenceGraph.newCitation` | New Citation |
| `L10n.EvidenceGraph.editCitation` | Edit Citation |
| `L10n.EvidenceGraph.deleteCitation` | Delete Citation… |
| `L10n.CitationComposer.breadcrumbCitations` | Citations |

Reused: `L10n.CitationComposer.citationStepperCount(count:)`, `L10n.CitationComposer.untitledCitation`.

## 7. Steps

**STEP-1 — The session holds the only Citation memory.**
Files: `EvidenceGraphCitations.swift`, `EvidenceGraphCitationsModel.swift`, `WorkspaceSession.swift`. Skills: `add-workspace-place`, `add-swift-test`.
Do: D-4; `selecting`, `showing`, `graphCitationMemory` (Codebase fit). `memory` becomes `session.graphCitations(for: graphID)`; `selectArtifact`/`selectCitation` call `setGraphCitations(memory.showing/selecting…)`.
Check: T-1, T-2; existing `EvidenceGraphCitationsTests` and `EvidenceGraphModelTests` pass unchanged.

**STEP-2 — The commit hook.**
Files: `WorkspaceSession.swift`, `WorkspaceNavigation.swift` (`connect(to:)`).
Do: D-3.
Check: T-3, T-4.

**STEP-3 — The new-Citation entry and its identity.**
Files: `CitationComposerEntry.swift`, `PlaceRegistry.swift`, `CitationComposerModel.swift` (`init`: `context.artifactID` from the entry; `prepare()` line 456 skips `.newCitation`). Skills: `add-workspace-location`, `add-workspace-place`.
Do: D-1, D-5. `PlaceRegistry` `matches` adds a location `CitationComposerEntry(location:)` reads as `isNewCitation` *(new property)*.
Check: T-5, T-6, T-7, T-8.

**STEP-4 — The composer writes its open Citation.**
Files: `WorkspaceNavigation.swift`, `CitationComposerContext.swift`, `CitationComposerModel.swift`.
Do: D-2; `followCitation`; the model sets `context.onCitationChange` in `init`.
Check: T-9, T-10.

**STEP-5 — Save returns to the graph; the crumb.**
Files: `CitationFieldsDraft.swift`, `CitationComposerModel.swift`, `CitationComposerEvidenceColumn.swift` (Save calls `model.saveCitation()`), `WorkspaceLocationLabels.swift`, `L10n.swift`, `Localizable.xcstrings`. Skill: `add-localized-string`.
Do: D-6, D-7.
Check: T-11.

**STEP-6 — New Citation, the menu and the count in the control.**
Files: `EvidenceGraphCitationsControl.swift`, `EvidenceGraphModel.swift` (`newCitationLocation()`, `editCitationLocation()`, beside `locations`), `EvidenceGraphModel+CardActions.swift` (`beginDeleteCitation()` with D-10's dispatch, so the closure compiles), `CitationLineDisplay.swift`, `L10n.swift`, `Localizable.xcstrings`. Skills: `add-ui-component`, `add-localized-string`.
Do: the board's frames; D-8, D-9, D-11. The host's closures: new → `navigation.go(to:)` with `newCitationLocation()`; edit → with `editCitationLocation(id)`; delete → `Task { await model.beginDeleteCitation(id) }`, `id` the row's.
Check: T-12, T-13, T-14; the app builds; the control matches `cn-1a`, `cn-2`, `cn-3`.

**STEP-7 — Delete Citation… confirmed.**
Files: `EvidenceGraphModel+CardActions.swift`.
Do: check D-10's confirm path end to end in tests.
Check: T-15, T-16.

**STEP-8 — Docs.**
Files: `completed.md`, `deployment-plan.md` (map row), this plan, `design/S19-D2-…` → `design/archive/`, `design/README.md`, `docs/catalog-caches.md` (beside `followArtifact`: `followCitation`, and the composer selecting its Citation on the graph).
Check: `python3 scripts/check-plan-docs.py` on the changed docs reports no errors.

Commits: one per behavior. The subject is one full imperative sentence that says what changed for the researcher, ending in a period, like the rest of `git log` ("Restore list scroll after the sort is applied."). No WIP commits.

## 8. Tests

| ID | Layer | File · test | Case: input → expected | Covers |
| --- | --- | --- | --- | --- |
| T-1 | Swift | `EvidenceGraphCitationsTests` `selectingSetsTheArtifactAndItsCitation` *(new)* | A shown, B→x; `selecting(citationID: "y", artifactID: "B")` → shows B, B→y, A's entry kept; `showing("A")` keeps the dict | D-4 |
| T-2 | Swift | `EvidenceGraphCitationsTests` `aSessionWriteReachesAMountedControl` *(new)* | model mounted; `setGraphCitations` elsewhere → `selectedCitationID` follows | D-4 |
| T-3 | Swift | `WorkspaceNavigationTests` `composerLocationSelectsItsCitationOnTheGraph` *(new)* | push a composer location (graph g, Artifact B, Citation y) → shows B, B→y; Artifact C only → shows C, dict unchanged; neither → unchanged | D-3, AC-1.3, AC-2.5 |
| T-4 | Swift | `WorkspaceNavigationTests` `backToAComposerEntryReselectsItsCitation` *(new)* | composer y → graph → select z → Back → memory B→y | D-3, AC-1.6 |
| T-5 | Swift | `CitationComposerModelTests` `artifactOnlyLocationIsANewCitation` *(new)* | Artifact only → `.newCitation`, `savesBackToGraph`; with a Citation → `.edit` subject "", `savesBackToGraph`; `.addProperty` → false; Connect → false | D-1, D-6 |
| T-6 | Swift | `CitationComposerModelTests` `editAndNewShareOneIdentity` *(new)* | new, then with `citationId` y, then `observationId` → one key; Connect plus `citationId` still parses `.connect`; pencil `.edit(X, c)` with the Citation removed keeps its key; fallback `.addProperty(X)` with a Citation added keeps its key; another Subject → differs | D-5 |
| T-7 | Swift | `PlaceRegistryTests` `artifactOnlyComposerLocationIsTheComposer` *(new)* | → `.sourceCitationComposer`; no Artifact, no Subject → no match | D-1 |
| T-8 | Swift | `CitationComposerModelTests` `newCitationOpensBlankOnItsArtifact` *(new)* | two Artifacts, entry on the second → `.compose`, `selectedArtifactID` second, `activeCitationID` nil | AC-1.1 |
| T-9 | Swift | `CitationComposerModelTests` `creatingACitationWritesItIntoTheEntry` *(new)* | new entry, save → `navigation.currentLocation.citationId` is the new id; history count unchanged | D-2, AC-1.2 |
| T-10 | Swift | `CitationComposerModelTests` `pickerSwitchWritesTheEntry` *(new)* | `.edit` on c1, picker to c2 → location `citationId` c2, `observationId` nil | D-2, AC-2.4 |
| T-11 | Swift | `CitationComposerModelTests` `saveReturnsToTheGraphOnlyFromTheControlsEntries` *(new)*; `WorkspaceToolbarBreadcrumbTests` `composerWithNoTitleReadsCitations` *(new)* | new save (a create, no other move) → current is the graph and Back is the composer on the new Citation; `.addProperty` save → still the composer; crumb leaf "Citations" | D-6, D-7, AC-1.2 |
| T-12 | Swift | `EvidenceGraphCitationsTests` `newAndEditLocations` *(new)* | `newCitationLocation()` names the shown Artifact, no Subject, title or ref; `editCitationLocation("y")` names y too and leaves the selection; no Artifact → nil | AC-1.1, AC-2.2 |
| T-13 | Swift | `EvidenceGraphCitationsTests` `menuItems` *(new)* | `CitationsMenu.items(citationID: "y", actions:)` → Edit Citation, Delete Citation…, in order, each calling its action with y | AC-2.1, AC-2.9 |
| T-14 | Swift | `EvidenceGraphCitationsTests` `listedTextCountsObservations` *(new)* | count 12 → "12 observations"; 0 → "No observations" | AC-3.1, AC-3.3 |
| T-15 | Swift | `EvidenceGraphModelTests` `beginDeleteCitationPresentsItsImpact` *(new)* | x selected, `beginDeleteCitation("y")`, fake impact allowed → request kind `"citation"`, id y, ref `citation.ref`, title its label or `untitledCitation`; selection still x | AC-2.6 |
| T-16 | Swift | `EvidenceGraphModelTests` `confirmDeletesTheCitationNotASubject` *(new)* | confirm → `FakeStore` deleted y; no Subject deleted | D-10, AC-2.7 |

Must stay green: everything `scripts/gate.sh` runs. Most likely to break: `CitationComposerModelTests` (entry parse, `prepare`, `identityKey`), `PlaceRegistryTests`, `EvidenceGraphCitationsTests` (`memory`).

## 9. Definition of done

```
- [ ] Every AC in §2 is true: test name or manual check line for each
- [ ] Every T-# in §8 exists and passes
- [ ] scripts/lint.sh prints lint: PASS before the implementer reports; the orchestrator's gate.sh --no-perf run, beside review, prints gate: PASS (no perf) (gofmt, go vet, go test, go-verify, Xcode tests with no Swift warning, catalog and plan-doc checks); the orchestrator's one full run on the head merged with main prints gate: PASS (go-perf runs when the branch changes `api/`, `core/` (`core/version.go` aside), `go.mod`, `go.sum`, or the scripts the perf run goes through (`scripts/perf.sh`, `scripts/perf-report.py`, `scripts/test.sh`, `scripts/lib/checks.sh`))
- [ ] No Out line was implemented; no code outside §4 / §6 was refactored
- [ ] New user-facing copy is in L10n + Localizable.xcstrings; no stale strings left
- [ ] Sweep: each renamed or deleted name `rg`'d by its old, qualified name across `.agents/`, `.cursor/rules/`, `docs/*.md` and `L10n.swift` with no hit left; `scripts/check-guidance-names.py` passes (lint.sh runs it)
- [ ] Every row of **Rules this plan bends** has the user's answer, and its rule is updated
- [ ] UI matches the brief inventory; no new kit primitive unless the brief marks it New
- [ ] Version bump as the header says (VERSION, core/version.go, MARKETING_VERSION together) — or none
- [ ] This plan: Status → Landed in #N (date); a Landed note lists every difference from the plan
- [ ] deployment-plan.md: map row status; completed.md: one short paragraph of what shipped
- [ ] Brief moved to spike-N/design/archive/ and spike-N/design/README.md updated (if gated)
- [ ] Domain doc updated if a rule in docs/*.md changed: docs/navigation-history.md (a composer entry carries its open Citation)
- [ ] PR description: what shipped, AC evidence, deviations, manual check
```

## 10. Manual check

On the dogfood Source's graph with two Artifacts, at Regular and Wide:

1. New Citation on Page 23 → the composer on a blank Citation, crumb "Citations"; type a transcription, Save → the graph, the new Citation selected and last; a card's Add property cites it with no other dialog (bar 2; AC-1.1, AC-1.2). Back → the composer on it; Back → the graph (AC-1.6). On Enumerator's notes before it has a Citation: the note and New Citation (AC-1.5).
2. New Citation, Back → the earlier Citation still selected (AC-1.3).
3. Right-click an unselected Citation → Edit Citation, Delete Citation…; the selection stays (AC-2.1). Edit → that Citation open; Back → it is selected (AC-2.2). Edit again, change its label, Save → the graph shows the new label, selected (AC-2.3). Edit, pick another Citation, Back → that one selected (AC-2.4). Edit, switch Artifact, Back → that Artifact shown (AC-2.5).
4. Delete Citation… on a Citation with Observations → its impact; confirm → gone from the list and the cards (AC-2.6). Delete the selected one of three → none selected; of two → the other selected; an unselected one → the selection stays (AC-2.7).
5. Collapse: New Citation works and right-click on a compact button gives the same menu; each button shows its count (AC-1.4, AC-2.8, AC-3.1).
6. Counts match the composer's Citation list (AC-3.1); add a property on a card and the count rises (AC-3.2).
7. VoiceOver: a row reads its count and offers Edit Citation and Delete Citation… as actions (AC-3.3, AC-2.9).
8. The graph form's "Open in citation composer" link opens a blank Citation on that Artifact (D-1).

## 11. Risks and stop conditions

| Risk | Mitigation |
| --- | --- |
| Observing the Citation memory redraws the canvas on a selection | It lives apart from the camera; the canvas does not read it. Stop if a selection rebuilds the cards (Instruments or a `derivedReads` count) |
| `goAfterSave` sees the leave guard holding and drops the move | T-11 |
| A right-click menu inside the control's scroll view opens at the wrong place | `.pvRightClickMenu` shares the row's coordinates; checked in the manual check; stop if it cannot
| A create rewrites the entry during the save, so `goAfterSave`'s page compare fails | D-6's `expected` page; T-11's create case |

**Stop and report if:**

- A path pushes a composer location while the composer shows on the same Source, graph and Subject (D-5 Edges).
- `prepare()` cannot open the new-Citation entry without changing the Add property or Connect paths.
- `followCitation` on a create pushes a history entry, or the composer remounts on it (T-9 fails on history count or a fresh model).
- A Citation delete's effects do not refresh the control's list (T-16 passes but the row stays in the app).
- The board's frames and CN-1 – CN-8 disagree.

## 12. Open questions

None.

## 13. PR

**Title:** S19-07 — New, Edit and Delete Citation from the control
**Body:** objective in one sentence; what shipped against each US; AC evidence; deviations from the plan; manual check; `Plan: docs/deployment-plan/spike-19/prs/S19-07-new-edit-delete-citation.md`.
