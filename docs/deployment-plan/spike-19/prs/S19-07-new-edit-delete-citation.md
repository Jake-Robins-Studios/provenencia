# S19-07 — New, Edit and Delete Citation from the control

**Status:** Blocked — on board S19-D2
**Spike / slice:** Spike 19 · Slice 2 — The Citations control
**Map row:** [`../deployment-plan.md`](../deployment-plan.md#pr-map)
**Brief:** [S19-D2](../design/S19-D2-citations-new-menu-count.md), board not yet agreed
**Board:** the Evidence graph board, https://claude.ai/artifact/VTZV29RdLdoNapYLDiEEZd, section "Spike 19 · S19-D2", frames `cn-1a`, `cn-1b`, `cn-2`, `cn-3`, `cn-4` — filled in when the board is agreed
**Depends on:** S19-06 (landed [#1223](https://github.com/Jake-Robins-Studios/provenencia/pull/1223)), S19-D2
**Blocks:** S19-22, S19-28
**Branch:** `s19-07-new-edit-delete-citation`
**Version bump:** none — no catalog, FFI or format change ([`docs/versioning.md`](../../../versioning.md))
**Skills to load:** [`add-ui-component`](../../../../.agents/skills/add-ui-component/SKILL.md), [`add-localized-string`](../../../../.agents/skills/add-localized-string/SKILL.md), [`add-swift-test`](../../../../.agents/skills/add-swift-test/SKILL.md), [`add-workspace-location`](../../../../.agents/skills/add-workspace-location/SKILL.md), [`add-workspace-place`](../../../../.agents/skills/add-workspace-place/SKILL.md)
**Rules that bind:** `.cursor/rules/swift-tests.mdc`
**Context:** [feature §2](../evidence-entry-on-cards.md#2-the-citations-control); [the composer as a page of the graph](../composer-in-graph.md); working rules "The Citations control floats over the canvas…", "The selected Citation is UI state…", "Every move between the cards and the composer is a history entry"
**Planned:** 2026-12-10 against `main` @ `4fd2dc6`
**Review:** [`S19-07-new-edit-delete-citation.review.md`](S19-07-new-edit-delete-citation.review.md) — see the log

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

The Citations control (S19-06) lists the shown Artifact's Citations and selects one. A researcher still has to go through a card's Add property to make a Citation, and through the composer to edit or delete one. This PR adds **New Citation** to the control, a Citation's right-click menu with **Edit** and **Delete…**, and each Citation's **Observation count**. A Citation saved or opened in the composer is selected on the graph when the researcher returns.

**Why now.** Bar 2 ("a new Citation is ready to use") and slice 2's Check. S19-28 later folds the composer into the graph; this PR keeps the composer a place of its own and adds one temporary entry (user, 2026-12-10).

**What stays.** The control's place, size, rows, selection rule and collapse (S19-06). The composer's layout and its other entries. A card's Add property.

## 2. User stories

**US-1.** As a researcher, I start a Citation from the control and come back to the graph with it selected.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-1.1 | Page 23 shown, `CIT-9PW4D` selected; click New Citation | The composer opens on a blank Citation on Page 23; nothing is created yet |
| AC-1.2 | In it, type a transcription and Save | The Citation is created, the app shows the graph, and the new Citation is selected in the control, last in the list |
| AC-1.3 | Click New Citation, then Back without saving | The graph shows `CIT-9PW4D` still selected; no Citation was created |
| AC-1.4 | The control is collapsed | New Citation is still one click (CN-2) |
| AC-1.5 | The shown Artifact has no Citations | The control shows the note and New Citation (CN-3) |

**US-2.** As a researcher, I edit or delete a Citation from its menu.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-2.1 | Right-click `CIT-3XF8N` (not selected) | A menu with Edit, then Delete… in its own section, at the pointer; the selection does not change |
| AC-2.2 | Choose Edit | `CIT-3XF8N` is selected, and the composer opens on it with its fields filled in |
| AC-2.3 | Change its label, Save | The graph shows, `CIT-3XF8N` selected, its row with the new label |
| AC-2.4 | Open Edit, switch to `CIT-7K2QM` in the composer's Citation picker, then Back | The graph shows `CIT-7K2QM` selected |
| AC-2.5 | Choose Delete… on a Citation with 3 Observations | The graph's DeleteImpact sheet lists what goes with it; Delete removes it; the list has one row fewer and the cards lose its rows |
| AC-2.6 | Delete the selected Citation of three; then of two | None is selected; with one left, that one is selected |
| AC-2.7 | VoiceOver on a Citation row | Its actions list Edit and Delete… |

**US-3.** As a researcher, I see how much each Citation backs.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-3.1 | `CIT-7K2QM` cites 12 Observations, `CIT-3XF8N` none | Expanded rows read "12 observations" and "No observations" (CN-4); collapsed buttons show "12" and "0" (CN-5) |
| AC-3.2 | Add property on a card saves a row citing `CIT-9PW4D` | Its count goes up by one without reopening the graph |

## 3. Scope

| In | Covered by |
| --- | --- |
| New Citation, expanded and collapsed (CN-1, CN-2, CN-3) | STEP-5, AC-1.1, AC-1.4, AC-1.5 |
| The composer's `newCitation` entry; Save returns to the graph | STEP-3, STEP-4, AC-1.1–1.3 |
| The composer selects its open Citation on the graph | STEP-1, STEP-2, AC-1.2, AC-2.3, AC-2.4 |
| The context menu, Edit and Delete… (CN-6, CN-7) | STEP-5, STEP-6, AC-2.1–2.7 |
| The Observation count (CN-4, CN-5) | STEP-5, AC-3.1, AC-3.2 |
| Wide (CN-W1), nothing else changes (CN-8) | STEP-5, manual check |

| Out | Home |
| --- | --- |
| The composer as a page of the graph; its crumb "Citations" for every entry | S19-28 |
| The composer's layout and two columns | S19-17 |
| New Citation in a Graph menu, with a shortcut | S19-22 |
| Focus and Tab for the control's buttons | S19-19 |
| A card's Add property pointing at New Citation when none is selected | S19-08 |
| Save returning to the graph from the composer's other entries | S19-28 |

## 4. Current state

| Area | Where | Today |
| --- | --- | --- |
| Control | `macos/App/Features/EvidenceGraph/EvidenceGraphCitationsControl.swift` `EvidenceGraphCitationsHost`, `EvidenceGraphCitationsControl`, `EvidenceGraphCitationRow` | Lists and selects; no New Citation, no menu, no count |
| Control model | `EvidenceGraphCitationsModel.swift` `selectCitation(_:)`, private `write(_:)` | The only writer of the graph's Citation memory; holds its own copy (`memory`), read from the session at init |
| Memory | `EvidenceGraphCitations.swift` `EvidenceGraphCitationMemory`; `WorkspaceSession.setGraphCitations(_:for:)` | Per graph: shown Artifact and the Citation per Artifact |
| Listed Citation | `macos/App/Platform/GenealogyStore.swift` `CatalogListedCitation.observationCount` | Already read; the composer shows it (`CitationComposerEvidenceColumn.swift`, `L10n.CitationComposer.citationStepperCount(count:)`) |
| Locations | `EvidenceGraphLocations.swift` `composerLocation(for:…)` | Every composer location names a Subject; none for a Citation alone or a new one |
| Entry | `macos/App/Features/CitationComposer/CitationComposerEntry.swift` `CitationComposerEntry.init(location:)`; `WorkspaceLocation.swift` `CitationComposerEntryKind` (only `.addProperty`) | A location with a Citation and no Subject parses as `.edit` with `subjectID` "" (the provenance link's shape); one with neither fails |
| Place | `macos/App/Features/Workspace/Session/PlaceRegistry.swift` `.sourceCitationComposer` `matches` | Needs a Subject, a Connect prefill or a Citation |
| Composer prepare | `CitationComposerModel.swift` `prepare()` | No Citation and no Subject → `.subjectMissing`, which goes back to the graph |
| Composer Artifact | `CitationComposerModel.init` | `context.artifactID` set from `.edit` and `.addProperty` only |
| Composer's open Citation | `CitationComposerContext.swift` `citationID` (written by `createCitationIfNeeded` and `CitationComposerModel.activeCitationID`) | Never written to the graph's memory: back on the graph the old selection shows |
| Composer Save | `CitationFieldsDraft.swift` `saveCitation()`; button in `CitationComposerEvidenceColumn.swift` | Saves and stays |
| Breadcrumb | `WorkspaceLocationLabels.swift` `surfaceLabel(for:)`, `scope(of:)` | "Citation for …" with no title or ref |
| Graph delete | `EvidenceGraphModel+CardActions.swift` `beginDelete(subjectID:)`, `confirmPendingImpact()`; sheet in `EvidenceGraphView.swift` | One `DeleteImpactFlow`; confirm always deletes a Subject |
| Effects | `core/database/effects/registry.go` `"citations"`; `CatalogQueryRegistry.swift` `.citationsByArtifact` refreshes | A Citation create, edit or delete reads `citations` for its graph: the control's list, the counts and the graph rows refresh with no extra call |
| Tests | `macos/ProvenenciaTests/EvidenceGraphCitationsTests.swift`, `CitationComposerModelTests.swift`, `EvidenceGraphModelTests.swift` (`beginDelete…`), `PlaceRegistryTests.swift` | |

**Precedent.** A card's Delete (`EvidenceGraphModel.beginDelete(subjectID:)`) is the Citation's Delete with another kind; the composer's `confirmPendingImpact` already deletes a Citation (`store.deleteCitation`). `.pvRightClickMenu` on `SourcePageIdentityHeader` is the menu.

## 5. Decisions

| ID | Decision | Why | Rejected |
| --- | --- | --- | --- |
| D-1 | One temporary entry kind, `newCitation`, carrying the shown Artifact; Edit opens `.citationComposer(citationId:artifactId:)` with no Subject, parsed as `.edit` as the provenance link is | S19-28 removes the entry; one temporary case is less to delete | An `editCitation` kind — the `.edit` parse already covers it |
| D-2 | The composer's open Citation is written to the graph's memory by one hook: `CitationComposerContext.citationID`'s setter, when it becomes non-empty and `artifactID` is set | One writer path covers create, load, switch, Done and Back | Writing on Save and Done only — misses Back and the picker |
| D-3 | The memory's change rule is one pure function on `EvidenceGraphCitationMemory` that the control model and the composer hook both call | Two writers, one rule | Each writer setting fields by hand |
| D-4 | Save goes to the graph only when the entry has no Subject and is not Connect (`savesBackToGraph`, documented as temporary) | Those are the control's entries; S19-28 makes it universal | Every entry — changes the Add property flow S19-16 removes |
| D-5 | The navigation after Save is `navigation.goAfterSave(from:to:)` with the page read when Save is pressed | The window's rule for a save's own navigation | `go(to:)` — runs after the researcher has moved on |
| D-6 | A composer location with no title and no ref reads "Citations" in the crumb; Edit's location carries the Citation's ref | S19-28's word for the composer (user, 2026-12-10); "Citation for …" reads broken | A "New citation" title — S19-28 drops it |
| D-7 | Delete… uses the graph's one `DeleteImpactFlow`; `confirmPendingImpact()` dispatches on `target.kind` (`"subject"`, `"citation"`) and applies the effects with `session.apply` | One sheet per page; effects already refresh the list, counts and rows | A second flow on the control |
| D-8 | The menu is `.pvRightClickMenu` with two `PVActionMenuItem` sections; right-click does not select; Edit selects, then navigates | Kit recipe gives the VoiceOver actions (CN-6) | SwiftUI `.contextMenu` |
| D-9 | The control takes three closures from the host (new, edit, delete) and stays free of navigation and the store | The control reads and writes only its model today | Passing `WorkspaceNavigation` into the control |
| D-10 | The count words are `L10n.CitationComposer.citationStepperCount(count:)`; collapsed, the number is `Text(verbatim:)` with the words in help and VoiceOver | Existing copy (CN-4, CN-5) | A new plural key |

**Rules this plan bends.** None.

## 6. Design

### Codebase fit

| New *(this PR adds)* | Kind | Closest existing | Why not reuse or extend it |
| --- | --- | --- | --- |
| `CitationComposerEntryKind.newCitation` *(new)* | case | `.addProperty` | Extends the enum |
| `CitationComposerEntry.newCitation(sourceID:graphID:artifactID:)` *(new)*, `savesBackToGraph` *(new)* | case, property | `.addProperty` | Extends the enum |
| `EvidenceGraphCitationMemory.selecting(citationID:artifactID:)` *(new)* | pure func | `EvidenceGraphCitationsModel.selectCitation(_:)`'s body | Moves that body so two writers share it |
| `WorkspaceSession.selectGraphCitation(_:artifactID:graphID:)` *(new)* | method | `setGraphCitations(_:for:)` | Thin: reads, applies `selecting`, writes |
| `EvidenceGraphLocations.newCitationLocation()`, `citationLocation(citationID:ref:)` *(new)* | funcs | `composerLocation(for:…)` | Those need a Subject |
| `EvidenceGraphModel.beginDeleteCitation(_:)` *(new)* | method | `beginDelete(subjectID:)` | Another kind on the same flow |
| L10n keys, § Strings *(new)* | keys | `L10n.EvidenceGraph` citations keys | Same namespace as the control |

**Builds on.** `DeleteImpactFlow`, `.pvRightClickMenu`, `goAfterSave`, the `citations` effect read.
**Deletes.** `EvidenceGraphCitationsModel.selectCitation(_:)`'s inline rule (moved to `selecting`).
**Next adds.** S19-22's New Citation menu item calls the host's new-Citation closure. S19-28 removes `newCitation`, `savesBackToGraph` and D-2's hook in favour of the location.

### Reach

| New path or state | Destination | Checked |
| --- | --- | --- |
| A composer location with no Subject and no Citation (`newCitation`) | `PlaceRegistry` `.sourceCitationComposer`, `CitationComposerModel.prepare()` | Both accept it (STEP-3); a Source with no Artifacts shows `noArtifactGate` as today |
| Edit's location with no Subject | `prepare()`, `applyEntryFocus()` | Already reached by the provenance link |
| Delete of the selected Citation | `EvidenceGraphCitations.resolvedID` | Falls to the only one or none (AC-2.6) |
| Edit on a Citation deleted meanwhile | `prepare()` `.loadFailed` "citationMissing" | Shown as today |

### Scale

At the map's Scale (about 5 Citations on one Artifact, 110 Subjects): a create, edit or delete is one write; its effects revalidate one Artifact's Citation list, the graph's counts and its rows, as a composer save does today. The memory write is one dictionary entry. Rows render the count from the listed value; no new read.

### Edges

None — no rule, comparison or algorithm changes; the selection rule (`resolvedID`) is unchanged.

### Schema · Go core · FFI

None — Swift only.

### macOS

| Building block | Component | Home | Notes |
| --- | --- | --- | --- |
| New Citation | `PVButton` secondary `.md`, `.plus`, through `barButton` when icon-only | `EvidenceGraphCitationsControl` | Placement, label or icon-only: board `cn-1a`, `cn-2` |
| Count, expanded | `PVBadge` (neutral) or muted caption, per board | `EvidenceGraphCitationRow.lines` | Inside 56pt |
| Count, collapsed | the number, per board | `EvidenceGraphCitationRow.compactLines` | Inside 48pt and 184pt |
| Menu | `.pvRightClickMenu(accessibilityIdentifier:items:)` | on each `EvidenceGraphCitationRow` | Identifiers `evidenceGraph.citations.menu.edit`, `.delete` |
| Delete impact | existing sheet | `EvidenceGraphView` | Kind `"citation"`, ref and the transcription's start as title (as `askDeleteCitation` builds it) |

States: New Citation shows in every state with a shown Artifact (CN-1, CN-3). VoiceOver: a row's label adds the count words after the label (§2.1 of the brief); actions Edit and Delete….

### Strings

| Key *(new)* | Value |
| --- | --- |
| `L10n.EvidenceGraph.newCitation` | New Citation |
| `L10n.EvidenceGraph.editCitation` | Edit |
| `L10n.EvidenceGraph.deleteCitation` | Delete… |
| `L10n.CitationComposer.breadcrumbCitations` | Citations |

Reused: `L10n.CitationComposer.citationStepperCount(count:)`, `L10n.CitationComposer.untitledCitation`.

## 7. Steps

**STEP-1 — One rule for the selection memory.**
Files: `EvidenceGraphCitations.swift`, `EvidenceGraphCitationsModel.swift`, `WorkspaceSession.swift`.
Do: add `selecting` and `selectGraphCitation` (Codebase fit); `selectCitation(_:)` uses `selecting`.
Check: T-1, T-2; existing `EvidenceGraphCitationsTests` pass.

**STEP-2 — The composer selects its open Citation on the graph.**
Files: `CitationComposerContext.swift`. Skill: `add-swift-test`.
Do: D-2's hook calls `session.selectGraphCitation` with `graphID`.
Check: T-3, T-4.

**STEP-3 — The `newCitation` entry.**
Files: `WorkspaceLocation.swift`, `CitationComposerEntry.swift`, `CitationComposerModel.swift` (`init`: `context.artifactID = entry.artifactID` for it; `prepare()`: not `.subjectMissing`; `applyEntryFocus()`: nothing), `PlaceRegistry.swift` (`matches` takes `composerEntry == .newCitation`). Skills: `add-workspace-location`, `add-workspace-place`.
Do: as D-1; `identityKey` `"\(sourceID)-new-\(graphID)"`; mark the case and `savesBackToGraph` "temporary: S19-28".
Check: T-5, T-6, T-7.

**STEP-4 — Save returns to the graph; the crumb.**
Files: `CitationFieldsDraft.swift` (`saveCitation()` returns whether it saved), `CitationComposerEvidenceColumn.swift` (the Save button), `WorkspaceLocationLabels.swift`, `L10n.swift`, `Localizable.xcstrings`. Skill: `add-localized-string`.
Do: D-4, D-5, D-6.
Check: T-8, T-9.

**STEP-5 — New Citation, the count and the menu in the control.**
Files: `EvidenceGraphCitationsControl.swift`, `EvidenceGraphLocations.swift`, `L10n.swift`, `Localizable.xcstrings`. Skills: `add-ui-component`, `add-localized-string`.
Do: the board's frames; D-8, D-9, D-10. The host builds the closures: new → `navigation.go(to: model.locations.newCitationLocation())`; edit → `model.citations.selectCitation(id)`, then `navigation.go(to: model.locations.citationLocation(…))`; delete → `Task { await model.beginDeleteCitation(listed) }`.
Check: T-10, T-11; the app builds; the control matches `cn-1a`, `cn-2`, `cn-3`.

**STEP-6 — Delete….**
Files: `EvidenceGraphModel+CardActions.swift`.
Do: D-7.
Check: T-12, T-13.

**STEP-7 — Docs.**
Files: `completed.md`, `deployment-plan.md` (map row), this plan, `design/S19-D2-…` → `design/archive/`, `design/README.md`.
Do: per the Definition of done.
Check: `python3 scripts/check-plan-docs.py` on the changed docs reports no errors.

Commits: one per behavior. The subject is one full imperative sentence that says what changed for the researcher, ending in a period, like the rest of `git log` ("Restore list scroll after the sort is applied."). No WIP commits.

## 8. Tests

| ID | Layer | File · test | Case: input → expected | Covers |
| --- | --- | --- | --- | --- |
| T-1 | Swift | `EvidenceGraphCitationsTests` `selectingSetsTheArtifactAndItsCitation` *(new)* | memory on A with B→x; `selecting("y", on: "B")` → shows B, B→y, A's entry kept | D-3 |
| T-2 | Swift | `EvidenceGraphCitationsTests` `sessionSelectionReachesANewControlModel` *(new)* | `selectGraphCitation` then a new `EvidenceGraphCitationsModel` → its `selectedCitationID` is it | AC-1.2 |
| T-3 | Swift | `CitationComposerModelTests` `savingANewCitationSelectsItOnTheGraph` *(new)* | `newCitation` entry, save → `session.graphCitations(for:)` names the new id on its Artifact | AC-1.2, D-2 |
| T-4 | Swift | `CitationComposerModelTests` `switchingCitationSelectsItOnTheGraph` *(new)*; `backingOutOfANewCitationKeepsTheSelection` *(new)* | picker to `c2` → memory `c2`; new entry, no save → memory unchanged | AC-2.4, AC-1.3 |
| T-5 | Swift | `CitationComposerModelTests` `newCitationEntryParsesAndRoundTrips` *(new)* | location with `composerEntry: .newCitation`, Artifact, no Subject → `.newCitation`; `savesBackToGraph` true; `.addProperty` false | D-1, D-4 |
| T-6 | Swift | `CitationComposerModelTests` `newCitationOpensBlankOnItsArtifact` *(new)* | two Artifacts, entry on the second → `.compose`, `selectedArtifactID` second, `activeCitationID` nil | AC-1.1 |
| T-7 | Swift | `PlaceRegistryTests` `newCitationLocationIsTheComposer` *(new)* | → `.sourceCitationComposer` | AC-1.1 |
| T-8 | Swift | `CitationComposerModelTests` `saveReturnsToTheGraphOnlyFromTheControlsEntries` *(new)* | `newCitation` save → current location is the graph; `.addProperty` save → still the composer | D-4, D-5 |
| T-9 | Swift | `WorkspaceToolbarBreadcrumbTests` `composerWithNoScopeReadsCitations` *(new)* | composer location with no title or ref → leaf "Citations"; Edit's location → "Citation for CIT-…" | D-6 |
| T-10 | Swift | `EvidenceGraphCitationsTests` `newAndCitationLocations` *(new)* | graph with an Artifact → `newCitationLocation()` names it and `.newCitation`; `citationLocation` names the Citation and its ref, no Subject; no Artifact → nil | AC-1.1, AC-2.2 |
| T-11 | Swift | `EvidenceGraphCitationsTests` `editSelectsBeforeNavigating` *(new)* | the host's edit closure on an unselected id → selection is it before the location is built | AC-2.2 |
| T-12 | Swift | `EvidenceGraphModelTests` `beginDeleteCitationPresentsItsImpact` *(new)* | fake impact allowed → request kind `"citation"`, ref and title | AC-2.5 |
| T-13 | Swift | `EvidenceGraphModelTests` `confirmDeletesTheCitationNotASubject` *(new)* | confirm → `FakeStore` deleted the Citation; no Subject deleted | D-7 |

Must stay green: everything `scripts/gate.sh` runs. Most likely to break: `CitationComposerModelTests` (entry parse, `prepare`), `PlaceRegistryTests`.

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
- [ ] Domain doc updated if a rule in docs/*.md changed: none expected
- [ ] PR description: what shipped, AC evidence, deviations, manual check
```

## 10. Manual check

On the dogfood Source's graph with two Artifacts, at Regular and Wide:

1. New Citation on Page 23 → the composer on a blank Citation; type a transcription, Save → the graph, the new Citation selected and last; a card's Add property cites it with no other dialog (bar 2; AC-1.1, AC-1.2). On Enumerator's notes before it has a Citation: the note and New Citation (AC-1.5).
2. New Citation, Back → the earlier Citation still selected (AC-1.3).
3. Right-click an unselected Citation → Edit and Delete; the selection stays (AC-2.1). Edit → it is selected and open (AC-2.2); change the label, Save → the graph shows the new label, selected (AC-2.3).
4. Delete on a Citation with Observations → its impact; confirm → gone from the list and the cards (AC-2.5). Delete the selected one of three → none selected; of two → the other selected (AC-2.6).
5. Collapse: New Citation and the menu still work; each button shows its count (AC-1.4, AC-3.1).
6. Counts match the composer's Citation list (AC-3.1); add a property on a card and the count rises (AC-3.2).
7. VoiceOver: a row reads its count and offers Edit and Delete as actions (AC-2.7).

## 11. Risks and stop conditions

| Risk | Mitigation |
| --- | --- |
| A right-click menu inside the control's scroll view opens at the wrong place | `.pvRightClickMenu` shares the row's coordinates; check in the manual check, stop if it cannot |
| `goAfterSave` sees the leave guard holding and drops the navigation | T-8 |

**Stop and report if:**

- `CitationComposerEntry.init(location:)` no longer parses a Citation without a Subject as `.edit`.
- `prepare()` cannot open a `newCitation` entry without changing the Add property or Connect paths.
- A Citation delete's effects do not refresh the control's list (T-13 passes but the row stays in the app).
- The board's frames and CN-1 – CN-8 disagree.

## 12. Open questions

- **The board.** S19-D2 is not drawn. Recommended: draw it on the Evidence graph board; the plan moves to `Planned` once you agree it, with the frames recorded on the **Board** line.

## 13. PR

**Title:** S19-07 — New, Edit and Delete Citation from the control
**Body:** objective in one sentence; what shipped against each US; AC evidence; deviations from the plan; manual check; `Plan: docs/deployment-plan/spike-19/prs/S19-07-new-edit-delete-citation.md`.
