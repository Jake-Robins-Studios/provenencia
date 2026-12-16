# S19-28 — The composer becomes a page of the graph

**Status:** Blocked — on board S19-D13
**Spike / slice:** Spike 19 · Slice 4 — The Citation editor
**Map row:** [`../deployment-plan.md`](../deployment-plan.md#pr-map)
**Brief:** [S19-D13](../design/S19-D13-composer-joins-graph-board.md), board not agreed
**Board:** the Evidence graph board, https://claude.ai/artifact/VTZV29RdLdoNapYLDiEEZd, page "Citation composer" (frames `cg-1a`, `cg-1b`, `cg-2` once drawn). The implementer opens the link
**Depends on:** S19-07 (landed [#1228](https://github.com/Jake-Robins-Studios/provenencia/pull/1228)), S19-30 (landed [#1298](https://github.com/Jake-Robins-Studios/provenencia/pull/1298)), S19-35 (landed [#1295](https://github.com/Jake-Robins-Studios/provenencia/pull/1295)), S19-D13
**Blocks:** S19-31Q, S19-33Q, S19-17, S19-22
**Branch:** `s19-28-composer-page-of-graph`
**Version bump:** minor — the crumb, the Back menu row, Done's history and when the graph reloads all change ([`docs/versioning.md`](../../../versioning.md))
**Skills to load:** [`add-workspace-place`](../../../../.agents/skills/add-workspace-place/SKILL.md), [`add-workspace-location`](../../../../.agents/skills/add-workspace-location/SKILL.md), [`add-localized-string`](../../../../.agents/skills/add-localized-string/SKILL.md), [`add-swift-test`](../../../../.agents/skills/add-swift-test/SKILL.md), [`add-ui-component`](../../../../.agents/skills/add-ui-component/SKILL.md)
**Rules that bind:** `.cursor/rules/macos-client.mdc`, `.cursor/rules/swift-tests.mdc`, `.cursor/rules/go-tests.mdc`
**Context:** [composer-in-graph.md](../composer-in-graph.md); working rules "The composer is a page of the Evidence graph", "Opening, switching or closing the composer never remounts the graph", "Every move between the cards and the composer is a history entry", "The composer's crumb reads 'Citations'", "The composer is a page to the keyboard and the Graph menu", "The selected Citation is UI state"
**Planned:** 2026-12-16 against `main` @ `1eddd4b`
**Review:** [`S19-28-composer-page-of-graph.review.md`](S19-28-composer-page-of-graph.review.md) — not reviewed yet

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

The Citation composer stops being a workspace place of its own and becomes a page of the Evidence graph: the graph's place shows its cards or the composer, by `sourceSurface`. Opening, switching and closing the composer never remounts or reloads the graph; Done returns to the cards at once, with the Citation selected and the camera where it was. The crumb and the Back menu row read "Citations". The graph's rows stop carrying cells: which cards are on the canvas, and where, comes from the positions key alone.

**Why now.** S19-16 left the composer editing one Citation of one graph; S19-30 moved its unsaved work onto the window's leave check, so this PR only moves views. Two copies of the shown Artifact and selected Citation, the composer's remount key and its reload on the way back go ([design](../composer-in-graph.md#problem)).

**What stays.** The composer's content (S19-D8), its leave-check entry and held in-place moves (S19-30), the session's Citation memory and its commit hook (S19-07), Go's surface value and proto, the Citation links, and the delete-impact Citation row's listed title.

## 2. User stories

**US-1.** As a researcher, when I edit a Citation from the Citations control and click Done, I am back on the cards at once, where I was, with that Citation selected.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-1.1 | Graph G, CIT-B not selected; Edit Citation on CIT-B | The composer on CIT-B fills the pane; the canvas is not drawn; the Citations control selects CIT-B |
| AC-1.2 | AC-1.1, then the composer's Citation menu to CIT-C | The entry is rewritten in place (Back count unchanged); CIT-C is selected |
| AC-1.3 | AC-1.2, then Done | History is cards → composer(CIT-C) → cards; same `EvidenceGraphModel` instance; no `.evidenceGraph` or positions read; same pan and zoom; CIT-C selected |
| AC-1.4 | AC-1.3, then Back | The composer on CIT-C |
| AC-1.5 | Composer with an edited label; Done | The window's "Discard changes?"; Keep editing stays |
| AC-1.6 | New Citation; Save citation | The entry is first rewritten to the new Citation, then the cards are pushed; Back reopens the saved Citation, not a blank one |

**US-2.** As a researcher, the toolbar tells me I am on the graph's Citations.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-2.1 | Composer on Source "Ross Township parish register", graph "Default" | Crumbs: Sources › Ross Township parish register › Default › Citations (CG-2) |
| AC-2.2 | Composer opened from a provenance Citation link of John Hale | The last crumb reads "Citations", not "Citation for John Hale" |
| AC-2.3 | Person John Hale → provenance Citation link → Done | The Back menu lists "Ross Township parish register · Default · Citations", then "John Hale" (CG-3); two Backs reach the Person page |
| AC-2.4 | The graph crumb on the composer | Shows the cards of the same graph, keeping the shown Artifact |

**US-3.** As a researcher, a link that opens a graph on a Subject selects that Subject on the graph already open.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-3.1 | Graph G open; a link to G on Subject S | S selected and centred; same model instance |
| AC-3.2 | Graph G open on S; the same link again (coalesced) | S reselected and recentred |
| AC-3.3 | Observation link to G on S; Edit Citation; Done; Back | No graph rebuild at any step |

**US-4.** As the engine, the graph's cards and cells have one source each.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-4.1 | Rows hold s1, s2; positions key holds s1 at (5,5) | The canvas shows s1 at (5,5) and no s2 |
| AC-4.2 | Positions key not read yet | The canvas waits (progress), never shows an empty graph |

## 3. Scope

| In | Covered by |
| --- | --- |
| One graph place with two pages; composer Spec, presentation and `CitationComposerEntry` go (CG-1, CG-4) | STEP-3, STEP-4, AC-1.1 |
| Location transforms; composer locations drop `subjectId`; carried-title split goes | STEP-2, AC-2.4 |
| Opening Subject applied on each commit | STEP-5, AC-3.1–3.3 |
| Composer follows its location; Done and Save through `goAfterSave` | STEP-6, AC-1.2–1.6 |
| Crumb and Back menu row "Citations" (CG-2, CG-3, CG-W1) | STEP-7, AC-2.1–2.3 |
| Go `projectCitation`: graph location, no Subject on the location | STEP-8 |
| `EvidenceGraphRows.positions` goes | STEP-1, AC-4.1–4.3 |

| Out | Home |
| --- | --- |
| The composer's two columns | S19-17 |
| Auto Transcribe's Cancel and limit | S19-29 |
| The Graph menu | S19-22 |
| The graph form's link and its words | S19-31Q |
| Moving the cards' strings out of `L10n.CitationComposer` | S19-33Q |
| Tab order and regions on the composer | S19-19 (unchanged: the composer is a page) |

## 4. Current state

| Area | Where | Today |
| --- | --- | --- |
| Registry | `Features/Workspace/Session/PlaceRegistry.swift` `.sourceCitationComposer` Spec (46–65), `.sourceGraph` Spec (66–89) | Two places; graph identity `sourceId#graphId#subjectId` remounts per Subject |
| Presentation | `Features/Workspace/Session/WorkspacePresentationID.swift` `case sourceCitationComposer` | Goes |
| Host | `Features/Workspace/WorkspaceDestinationHost.swift` `.sourceGraph` (57–69), `.sourceCitationComposer` (70–78) | Composer built from `CitationComposerEntry`; graph from `openingSubjectID:` |
| Entry | `Features/CitationComposer/CitationComposerEntry.swift` | Frozen arrival parse and `identityKey`; goes |
| Composer view | `Features/CitationComposer/CitationComposerView.swift` init (16–34); Done (221–223), load-failed Back (183) | Owns its model; Done is plain `go(to: graphLocation())` |
| Composer model | `Features/CitationComposer/CitationComposerModel.swift` `entry` (38; uses 68, 69, 109, 145–148, 158, 267), `saveCitation` (348–361), `graphLocation()` (511–513), `warmCatalogHandles` (743–757) | Reads the frozen entry; `graphLocation()` drops the entry's titles |
| Graph root | `Features/EvidenceGraph/EvidenceGraphView.swift` `EvidenceGraphView` (9–92), `EvidenceGraphContent` (96–361) | Root holds model, prepare, gone notice, crosshair cursor; content is the cards |
| Opening Subject | `Features/EvidenceGraph/EvidenceGraphModel.swift` `openingSubjectID` (249), `openingFocus` (252), `takeOpeningSubject()` (328–345); `EvidenceGraphDocument.swift` 167 | Applied once in `prepare()`; focus set once |
| Locations | `Features/Workspace/WorkspaceLocation.swift` `composer(for:)` (230–240, passes `subjectId`, `ref: subjectRef`), `citationComposer(…)` (254–276), `followingCitation` (302) | Built from scratch; Subject carried |
| Builders | `Features/EvidenceGraph/EvidenceGraphLocations.swift` `citationLocation` (32–41); `Features/Sources/SourceGraphFormModel.swift` `composerLocation(artifactID:)` (121–129); `Platform/FakeStore.swift` 3082 | Call `.citationComposer(…)` |
| Labels | `Features/Workspace/WorkspaceLocationLabels.swift` `graphSourceLabel` line 87, `surfaceLabel` (115–131) | Composer reads `sourceTitle`, graph reads `title`; "Citation for %@" when titled |
| Crumbs | `Features/Workspace/WorkspaceToolbar.swift` `breadcrumbItems` 192–223; graph crumb action 209 | Builds a fresh graph location with `title:` only |
| Navigation | `Features/Workspace/WorkspaceNavigation.swift` `apply` (355–381), `goAfterSave` (188), `connect(to:)` (118) | No signal for a coalesced commit |
| Strings | `Platform/L10n.swift` `CitationComposer.breadcrumbCitationFor` (4383), `breadcrumbCitations` (4391) | `citationComposer.breadcrumb.citationFor` goes |
| Rows | `Features/Workspace/Session/EvidenceGraphSnapshot.swift` `EvidenceGraphRows.positions` (136), `build(rows:…)` 277, `build(graphId:subjects:positions:…)` 309–320, `placed(at:)` 249–264; `Features/Workspace/Session/CatalogQueryRegistry.swift` `.evidenceGraph` load 362–378 | Rows decide which cards exist and their fallback cell; `placed(at:)` adds and drops none |
| Go | `core/database/deleteimpact/projectors.go` `projectCitation` (148–197) | Location carries the first Observation's Subject id, ref and label |
| Tests | `CitationComposerModelTests` (`makeModel` 198, `entryKeepsTheCitationOnly`, `oldHistoryOpensWithoutLegacyCode`, `editAndNewShareOneIdentity`, `entryNeedsTheGraph`, `selectingAnArtifactRewritesTheLocationInPlace`); `PlaceRegistryTests` (`artifactOnlyComposerLocationIsTheComposer`, `unparsableComposerLocationsAreNotTheComposer`, `graphPlaceListsTheShownArtifactsCitations`, `queryKeysMatchDesignTable`); `WorkspaceDestinationHostTests` (`presentationCitationComposer`, `presentationCitationJumpComposer`); `WorkspaceNavigationTests.correctingGraphSource`; `WorkspaceToolbarBreadcrumbTests` (`citationComposerCrumbsNameSourceAndGraph`, `composerWithNoTitleReadsCitations`, `graphCrumbsFallBackWithoutNames`, `composerAndPromoteLabelsCarryTheSurface`); `PersonDetailTests.aSourceOpensTheRecordsCitationInTheComposer`; `EvidenceGraphModelTests.openingSubjectIsSelected`; `WorkspaceSessionTests.placedSnapshotTakesTheKeysCellElseTheReadOne`; 36 `EvidenceGraphRows(positions:)` sites; Go `impact_test.go` `TestLocationsNameTheirGraph` | Assert the removed shapes |

**Precedent.** Promote's place (`PromoteEntry`, `.sourcePromote`) is the place shape this removes for the composer; do not copy it. S18-10 split the positions key from the rows (`placedEvidenceGraphSnapshot`); this finishes it. S19-30's `moveInPlace` is the in-place move kept as is.

## 5. Decisions

| ID | Decision | Why | Rejected |
| --- | --- | --- | --- |
| D-1 | `.sourceGraph` Spec matches `.graph` and `.citationComposer` (Source and graph set); identity `sourceId#graphId`; keys add `sourceTypesList`, `metadataFieldsList` when the surface is the composer | Working rule "a page of the graph" | A composer Spec at a shared identity — two presentations remount |
| D-2 | A composer location naming neither Citation nor Artifact shows the composer, which picks the Artifact as `prepare()` does today | No parse left to fail closed | Falling to no presentation — a blank pane |
| D-3 | `EvidenceGraphView` stays the place root (model, `prepare`, gone notice) and shows `EvidenceGraphContent` or `CitationComposerView` by `navigation.currentLocation.sourceSurface` | Working rule "never remounts" | A new wrapper view — one more layer for one switch |
| D-4 | The crosshair cursor modifiers move to `EvidenceGraphContent`; its `onDisappear` pops the cursor and disarms the cite tools | The cards page owns the tools; leaving the cards ends them, as leaving the graph does today | Keeping the tool armed under the composer |
| D-5 | `WorkspaceNavigation.commitCount` *(new)* counts every `apply`; the root's `.onChange(of: navigation.commitCount, initial: true)` hands the current location to the graph model and, on the composer page, the composer model | A coalesced `go(to:)` sets an equal location, which `onChange(of: currentLocation)` misses (AC-3.2) | `arrival` — an in-place rewrite bumps it too |
| D-6 | `EvidenceGraphModel.open(location:)` *(new)* replaces `takeOpeningSubject()`: a `.graph` location with a `subjectId` selects and centres it; before `prepare()` ends it is held and applied then | Opening intent applied by the mounted graph | — |
| D-7 | `openingFocus` becomes `focusRequest: EvidenceGraphFocusRequest?` *(new)*, a point and a serial, so each request recentres | Set-once cannot recentre (AC-3.2) | — |
| D-8 | Transforms in Codebase fit keep section, Source, graph, ref, title, sourceTitle; the composer transform clears `subjectId`; the cards transform clears `citationId` and `subjectId` and keeps `artifactId`. Every composer location is built through the composer transform; `.citationComposer(…)` goes | Working rule "two transforms"; map's 2026-12-16 addition | — |
| D-9 | `graphSourceLabel` reads `location.sourceTitle` on every graph surface; graph locations built with a title also pass `sourceTitle` (the crumb's at 209 included) | Promote's `title` is its Subject, so `title` cannot be the one field | Reading `title` |
| D-10 | The composer model drops `entry`: `init(sourceID:graphID:location:session:store:userID:)` takes the opening Citation and Artifact from `location`; `follow(location:)` *(new)* loads a location's Citation or Artifact when it differs from the open one, without asking (the leave check already asked) | The location is the truth while the composer shows | Remounting the composer per Citation — loses the in-place switch |
| D-11 | Done and load-failed Back: `goAfterSave(from: current, to: current.showingCards())`; Save: `goAfterSave(from: page.followingCitation(id), to: that.showingCards())`; `graphLocation()` goes | Working rule "Done and Save push the graph through `goAfterSave`" | — |
| D-12 | `surfaceLabel` returns "Citations" for every composer location; `breadcrumbCitations` stays where it is | Working rule "crumb reads 'Citations'"; S19-33Q leaves crumb keys | Moving the key — S19-33Q's |
| D-13 | Go `projectCitation` builds `workspacelocation.Graph(…)` (Source ref added to the first query), then sets surface, Citation and Artifact; no `SubjectID`, `Ref` or `Title` from the Subject. The Subject query stays, read only for the listed title (user, 2026-12-16) | Matches the Swift transform; the row keeps naming its Subject | Dropping the query — the row reads its ref |
| D-14 | Rows carry no cells: `EvidenceGraphRows.positions` and its read go; the content builds every typed Subject's card at (0, 0); `placed(at:)` keeps only cards the positions key holds, at its cell (user, 2026-12-16: in this PR) | One source for which cards are on the canvas | Membership in the content — a move would rebuild content and text |
| D-15 | `EvidenceGraphModel.cardsAreRead` *(new)*: the rows, the positions key and the fields all hold a value; `EvidenceGraphView` shows its progress until it is true | AC-4.2 | Gating on the rows alone — an empty canvas until the cells arrive |
| D-16 | Tests seed rows and cells through `seedEvidenceGraph(_:graphID:rows:cells:)` *(new)*; the `graphRows(positions:)` helper keeps its signature and seeds both | 36 sites, one change | Editing each site by hand |

**Rules this plan bends.** None.

## 6. Design

### Codebase fit

| New *(this PR adds)* | Kind | Closest existing | Why not reuse or extend it |
| --- | --- | --- | --- |
| `WorkspaceLocation.showingComposer(citationID:artifactID:)` *(new)* | func | `followingCitation(_:)` | It changes the Citation only, not the surface |
| `WorkspaceLocation.showingCards()` *(new)* | func | `CitationComposerModel.graphLocation()` | Drops the entry's fields; goes |
| `WorkspaceNavigation.commitCount` *(new)* | property | `arrival` | Bumps on in-place rewrites, not on coalesced ones (D-5) |
| `EvidenceGraphModel.open(location:)` *(new)* | func | `takeOpeningSubject()` | Renamed and widened; the old goes |
| `EvidenceGraphFocusRequest` *(new)* | struct | `openingFocus: CGPoint?` | Needs a serial (D-7) |
| `CitationComposerModel.follow(location:)` *(new)* | func | `selectCitationAndLoad`, `selectedArtifactID` setter | Called by both; adds no step of its own |
| `EvidenceGraphModel.cardsAreRead` *(new)* | property | `EvidenceGraphView`'s two-handle gate | Moves the gate onto the model so a test can read it |
| `seedEvidenceGraph(_:graphID:rows:cells:)` *(new, tests)* | helper | `CatalogFixtures.swift` | Lives there |

**Builds on.** `PlaceRegistry` (one Spec, two pages: [`add-workspace-place`](../../../../.agents/skills/add-workspace-place/SKILL.md)); `placedEvidenceGraphSnapshot`; S19-30's `moveInPlace` and asked entry; S19-07's `selectFromComposer` hook.
**Deletes.** `CitationComposerEntry.swift`; `WorkspacePresentationID.sourceCitationComposer`; the `.sourceCitationComposer` Spec and host arm; `WorkspaceLocation.citationComposer(…)`; `CitationComposerModel.entry`, `graphLocation()`; `EvidenceGraphModel.openingSubjectID`, `takeOpeningSubject()`, `openingFocus`; `L10n.CitationComposer.breadcrumbCitationFor` and its xcstrings key; `EvidenceGraphRows.positions` and its `listSubjectPositions` read; the `positions:` parameter of `EvidenceGraphSnapshot.build(graphId:…)`; the carried-title split at `graphSourceLabel` 87; stale docs at `CitationComposerEntry.swift` 47 and `WorkspaceNavigation.swift` 300 ("clears the Observation"); the tests in §4 that assert removed shapes.
**Next adds.** S19-17 adds columns inside the composer page; S19-22's Graph menu reads focused values the cards page alone publishes; S19-31Q builds its location with `showingCards()`.

### Reach

| New path or state | Destination | Checked |
| --- | --- | --- |
| Composer and cards in one mount | `EvidenceGraphView` | The cards page's asked entry leaves with it; the composer's joins (S19-30) |
| A delete-impact Citation row inside the composer to another Citation of the same graph | `CitationComposerModel.follow(location:)` | Loads it; the leave check asked first |
| Back or Forward between two composer entries | the same | As above |
| A graph location with a `subjectId` while the graph is mounted | `EvidenceGraphModel.open(location:)` | An id the graph lacks selects nothing |
| A gone graph while the composer shows | the root's `leavesForSectionRoot` | One notice for both pages |

### Scale

At the map's Scale (110 Subjects; 500 Artifacts): the graph's model and snapshots stay in memory while the composer shows and nothing is drawn behind it. Done reads nothing. A rows reload drops its `listSubjectPositions` read. `placed(at:)` stays one pass over the cards, with a dictionary lookup each.

### Edges

- **Assumptions.** `placed(at:)` readers assume every card has a cell; D-14 keeps that by dropping cards without one (T-12).
- **Neighbors.** A card in the positions key but not the rows: absent (T-12). A just-created Subject shows once both reads have it.
- **Removed inputs.** Content readers (`PromoteModel`, `UnpromoteFlow`, `ObservationEntryModel.vocabulary`, `EvidenceGraphModel.displayText`) now see unplaced Subjects. The app always places a Subject it creates (`EvidenceGraphModel+Sheets` passes a cell; Connect sets one), so only data the app did not write changes (T-13).
- **Real data.** None — no table-driven rule.
- **Untrusted size.** None — no new list from outside data.

### Schema

None — no catalog change.

### Go core

| Package | Change |
| --- | --- |
| `core/database/deleteimpact` | `projectCitation` per D-13 |
| `core/workspacelocation` | Comment: a citationComposer location is a page of its graph |

### FFI

None — the surface value and proto stay; `api/proto/engine.proto` comments 1382, 1387 say "a page of the graph".

### macOS

| Building block | Component | Home | Notes |
| --- | --- | --- | --- |
| Breadcrumbs | `PVBreadcrumbs` | `WorkspaceToolbar.breadcrumbItems` | Last crumb "Citations"; graph crumb `showingCards()` |
| Back and Forward menus | toolbar history menus | `WorkspaceLocationLabels.historyRowLabel` | "Ross Township parish register · Default · Citations" |
| Composer page | snowflake | `CitationComposerView` | In the graph's place, content unchanged |
| Cards page | snowflake | `EvidenceGraphContent` | Not drawn while the composer shows |

States: loading as today (the root's progress until rows, cells and fields are read); gone graph as today.

### Strings

Removed: `L10n.CitationComposer.breadcrumbCitationFor(scope:)` and `citationComposer.breadcrumb.citationFor`. `breadcrumbCitations`' comment says it is the composer's crumb.

## 7. Steps

**STEP-1 — Cells come from the positions key alone**
Files: `EvidenceGraphSnapshot.swift`, `CatalogQueryRegistry.swift`, `WorkspaceSession+EvidenceGraphs.swift` (doc), `EvidenceGraphView.swift` (gate), `macos/ProvenenciaTests/CatalogFixtures.swift` and the test sites in §4.
Do: D-14, D-15, D-16.
Check: `scripts/test.sh swift -only-testing:ProvenenciaTests/WorkspaceSessionTests -only-testing:ProvenenciaTests/EvidenceGraphModelTests -only-testing:ProvenenciaTests/EvidenceGraphSnapshotTests` passes.

**STEP-2 — The two transforms**
Files: `WorkspaceLocation.swift`, `EvidenceGraphLocations.swift`, `SourceGraphFormModel.swift`, `FakeStore.swift`. Skill: `add-workspace-location`.
Do: D-8; `composer(for:)` is `.evidenceGraph(sourceId:graphId:title: outcome.sourceTitle, sourceTitle: outcome.sourceTitle).showingComposer(…)`.
Check: T-1, T-2 pass.

**STEP-3 — One graph place**
Files: `PlaceRegistry.swift`, `WorkspacePresentationID.swift`, `WorkspaceDestinationHost.swift`. Skill: `add-workspace-place`.
Do: D-1, D-2; the host's `.sourceGraph` arm passes no `openingSubjectID`.
Check: T-3, T-4 pass.

**STEP-4 — The root shows a page**
Files: `EvidenceGraphView.swift`, `CitationComposerView.swift`.
Do: D-3, D-4. The composer page gets `sourceID`, `graphID` and the current location from the root.
Check: the app builds; a composer location shows the composer inside `workspace.destination.evidenceGraph`.

**STEP-5 — The opening Subject on each commit**
Files: `WorkspaceNavigation.swift`, `EvidenceGraphModel.swift`, `EvidenceGraphDocument.swift`, `EvidenceGraphView.swift`.
Do: D-5, D-6, D-7.
Check: T-5, T-6 pass.

**STEP-6 — The composer follows its location**
Files: `CitationComposerModel.swift`, `CitationComposerView.swift`; delete `CitationComposerEntry.swift`.
Do: D-10, D-11.
Check: T-7, T-8, T-9 pass; `rg CitationComposerEntry macos` finds nothing.

**STEP-7 — "Citations"**
Files: `WorkspaceLocationLabels.swift`, `WorkspaceToolbar.swift`, `L10n.swift`, `Localizable.xcstrings`. Skill: `add-localized-string`.
Do: D-9, D-12; the graph crumb's action is `goTo(location.showingCards())` off the canvas.
Check: T-10 passes.

**STEP-8 — Go's Citation row**
Files: `core/database/deleteimpact/projectors.go`, `impact_test.go`, `core/workspacelocation/workspacelocation.go`, `api/proto/engine.proto` (comments).
Do: D-13.
Check: `scripts/test.sh go ./core/database/deleteimpact` passes (T-11).

**STEP-9 — Docs**
Files: `.agents/skills/add-workspace-place/SKILL.md` (line 93; a place with pages; an opening intent applied on each commit), `.agents/skills/add-workspace-location/SKILL.md` (line 59: the transforms), `docs/macos-client-patterns.md` (lines 17, 26, 28, 94), `evidence-entry-on-cards.md` §6, `completed.md`, the map row, this plan, `design/` (brief to archive).
Do: per the Definition of done.
Check: `scripts/lint.sh` prints `lint: PASS`.

Commits: one per behavior. The subject is one full imperative sentence that says what changed for the researcher, ending in a period, like the rest of `git log` ("Restore list scroll after the sort is applied."). No WIP commits.

## 8. Tests

| ID | Layer | File · test | Case: input → expected | Covers |
| --- | --- | --- | --- | --- |
| T-1 | Swift | `WorkspaceNavigationTests.composerTransformsKeepTheGraph` *(new)* | Graph location (title, sourceTitle, Artifact, Subject) → `showingComposer(CIT-1, A1)` keeps all but drops Subject; `showingCards()` drops Citation and Subject, keeps Artifact | D-8, AC-2.4 |
| T-2 | Swift | `PersonDetailTests.aSourceOpensTheRecordsCitationInTheComposer` (rewritten) | Provenance Citation link → composer surface, Citation, no Subject, title = Source title | D-8 |
| T-3 | Swift | `PlaceRegistryTests.composerIsAPageOfTheGraph` *(new)*, replacing `artifactOnlyComposerLocationIsTheComposer` and `unparsableComposerLocationsAreNotTheComposer` | Composer locations (Citation; Artifact only; neither) → `.sourceGraph`, identity `src#g`; graph on S → `src#g` | D-1, D-2 |
| T-4 | Swift | `PlaceRegistryTests.queryKeysMatchDesignTable` (updated) | Composer surface adds `sourceTypesList`, `metadataFieldsList` | D-1 |
| T-5 | Swift | `EvidenceGraphModelTests.openingSubjectIsSelected` (rewritten as `openSelectsAndCentresEachTime`) | `open(location:)` before prepare → held, applied after; same location twice → two focus requests | D-6, D-7, AC-3.1, AC-3.2 |
| T-6 | Swift | `WorkspaceNavigationTests.coalescedGoCountsACommit` *(new)* | `go(to: current)` → `commitCount` +1 | D-5 |
| T-7 | Swift | `CitationComposerModelTests.followLoadsAnotherCitation` *(new)* | Model on CIT-1; `follow` composer(CIT-2) → CIT-2 loaded, no `moveInPlace`; `follow` its own location → no load | D-10 |
| T-8 | Swift | `CitationComposerModelTests.doneGoesToTheCardsKeepingTheEntry` *(new)* | Done from composer(CIT-1, title T) → pushes cards with title T, Artifact kept; Back → composer(CIT-1) | D-11, AC-1.3, AC-1.4 |
| T-9 | Swift | `CitationComposerModelTests.saveNewCitationRewritesThenPushes` *(new)* | New Citation saved as CIT-9 → entry rewritten to CIT-9, then cards pushed | D-11, AC-1.6 |
| T-10 | Swift | `WorkspaceToolbarBreadcrumbTests.composerCrumbReadsCitations` *(new)*, replacing `citationComposerCrumbsNameSourceAndGraph` and `composerWithNoTitleReadsCitations`; `graphCrumbsFallBackWithoutNames`, `composerAndPromoteLabelsCarryTheSurface` updated | Composer with or without title → last crumb "Citations"; history row "Ross Township parish register · Default · Citations"; graph crumb → `showingCards()` | D-9, D-12, AC-2.1–2.3 |
| T-11 | Go | `impact_test.go` `TestLocationsNameTheirGraph` (rows 1155–1156 updated) | Citation with an Observation → no SubjectID; Ref and Title the Source's; listed title still "Leeds" | D-13 |
| T-12 | Swift | `WorkspaceSessionTests.placedSnapshotKeepsOnlyCardsTheKeyHolds` (replaces `placedSnapshotTakesTheKeysCellElseTheReadOne`) | Rows s1, s2; key s1 (5,5), gone (9,9) → placed s1 at (5,5) only | D-14, AC-4.1 |
| T-13 | Swift | `EvidenceGraphSnapshotTests.contentHoldsUnplacedSubjects` *(new)* | Rows s1, s2 → content has both at (0,0) | D-14 |
| T-14 | Swift | `EvidenceGraphModelTests.cardsWaitForTheirCells` *(new)* | Rows and fields set, positions key unset → `cardsAreRead` false; positions set → true | D-15, AC-4.2 |

Must stay green: everything `scripts/gate.sh` runs. Most likely to break: `EvidenceGraphModelTests`, `CitationComposerModelTests`, `WorkspaceNavigationTests`, `PromoteModelTests`.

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
- [ ] Brief moved to spike-19/design/archive/ and spike-19/design/README.md updated (if gated)
- [ ] Domain doc updated if a rule in docs/*.md changed: macos-client-patterns.md (Features table, placed snapshot), evidence-entry-on-cards.md §6
- [ ] PR description: what shipped, AC evidence, deviations, manual check
```

## 10. Manual check

1. (AC-1.1, CG-2, CG-4) A Source with two Citations on one Artifact, at Regular and Wide. On the cards, pan and zoom away from the origin. Edit Citation on the one not selected: the composer fills the pane, the crumb ends "Citations" (CG-2); no canvas behind it (CG-4).
2. (AC-1.2, AC-1.3, AC-1.4) Switch Citation in the composer; Done: the cards at once, same pan and zoom, that Citation selected, no progress spinner. Back: the composer on it.
3. (AC-1.5) Edit the label, then Done: "Discard changes?".
4. (AC-1.6) New Citation, Save citation, then Back: the saved Citation, not a blank one.
5. (AC-2.2, AC-2.3) Person page → provenance Citation link → Done → open the Back menu: "… · Default · Citations", then the Person (CG-3). Two Backs reach the Person page.
6. (AC-3.3) Provenance Observation link → the graph, Subject selected; Edit Citation → Done → Back: no spinner at any step.
7. (D-4) Arm Place, then Edit Citation: the cursor is the arrow on the composer; Done: no tool armed.
8. (D-13) A delete sheet listing a Citation with no transcription still names its Subject.

## 11. Risks and stop conditions

| Risk | Mitigation |
| --- | --- |
| Removing the rows' cells hides a card whose cell has not been read | D-15 gate; T-12 |
| An in-place rewrite reloads the composer | `follow` compares with the open Citation and Artifact (T-7) |
| S20-11 or S20-09Q change `PlaceRegistry` or `EvidenceGraphView` first | Rebase; the map says whichever lands second rebases |

**Stop and report if:**

- The camera does not survive cards → composer → cards because `session.graphCamera` is written only when the graph unmounts.
- A graph location reaches `graphSourceLabel` with a `title` and no `sourceTitle` from a builder not named in Step 7.
- A content reader in Edges breaks a test because it relied on placed-only Subjects.
- The board's frames and AC-2.1 or AC-2.3 disagree.

## 12. Open questions

None.

## 13. PR

**Title:** S19-28 — The composer becomes a page of the graph
**Body:** objective in one sentence; what shipped against each US; AC evidence; deviations from the plan; manual check; `Plan: docs/deployment-plan/spike-19/prs/S19-28-composer-page-of-graph.md`.
