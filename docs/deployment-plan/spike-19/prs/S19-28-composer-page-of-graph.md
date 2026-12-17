# S19-28 — The composer becomes a page of the graph

**Status:** Landed in #1302 (2026-12-16)
**Spike / slice:** Spike 19 · Slice 4 — The Citation editor
**Map row:** [`../deployment-plan.md`](../deployment-plan.md#pr-map)
**Brief:** [S19-D13](../design/archive/S19-D13-composer-joins-graph-board.md), board agreed (user, 2026-12-16)
**Board:** the Evidence graph board, https://claude.ai/artifact/VTZV29RdLdoNapYLDiEEZd, page "Citation composer": `cg-1a` and `cg-1b` are frames 1a and 1b (`co1a`, `co1b`) with the toolbar strip; `cg-2` is the frame labelled cg-2. The implementer opens the link
**Depends on:** S19-07 (landed [#1228](https://github.com/Jake-Robins-Studios/provenencia/pull/1228)), S19-30 (landed [#1298](https://github.com/Jake-Robins-Studios/provenencia/pull/1298)), S19-35 (landed [#1295](https://github.com/Jake-Robins-Studios/provenencia/pull/1295)), S19-D13 (agreed 2026-12-16)
**Blocks:** S19-31Q, S19-33Q, S19-17, S19-22
**Branch:** `s19-28-composer-page-of-graph`
**Version bump:** minor — the crumb, the Back menu row, Done's history and when the graph reloads all change ([`docs/versioning.md`](../../../versioning.md))
**Skills to load:** [`add-workspace-place`](../../../../.agents/skills/add-workspace-place/SKILL.md), [`add-workspace-location`](../../../../.agents/skills/add-workspace-location/SKILL.md), [`add-localized-string`](../../../../.agents/skills/add-localized-string/SKILL.md), [`add-swift-test`](../../../../.agents/skills/add-swift-test/SKILL.md), [`add-ui-component`](../../../../.agents/skills/add-ui-component/SKILL.md)
**Rules that bind:** `.cursor/rules/macos-client.mdc`, `.cursor/rules/swift-tests.mdc`, `.cursor/rules/go-tests.mdc`
**Context:** [composer-in-graph.md](../composer-in-graph.md); the map's working rules on the composer (settled 2026-12-10)
**Planned:** 2026-12-16 against `main` @ `1eddd4b`
**Review:** [`S19-28-composer-page-of-graph.review.md`](S19-28-composer-page-of-graph.review.md) — Ready with changes → fixed (round 3)
**Landed:** `main` was 0.90.0, so the bump is 0.90.0 to 0.91.0. Differences from the plan: (1) Go `projectListed` (not named) fills `Location.Title` with the listed title only when the location has no graph, so a graph location keeps an empty `title` (T-11). (2) The graph crumb off the cards is `location.showingCards()` for the composer only; a Promote page keeps the plain graph location, because `showingCards()` returns a Promote location unchanged. (3) `WorkspaceLocation.followingCitation(_:)` and `WorkspaceNavigation.followCitation` went as dead code, and their tests became `WorkspaceNavigationTests.followComposerWritesOnlyItsOwnEntry`. (4) `CitationComposerModelTests.oldHistoryOpensWithoutLegacyCode` and `unlistedCitationReadsFromTheStore` replace the `entryNeedsTheGraph` and entry tests, and `CitationComposerModelTests.anOvertakenSwitchWritesNothing` is T-9's overtaken-switch case on its own. (5) `CitationAutoTranscribeTests`, `EvidenceGraphModelTests`, `EvidenceCardEntryFixtures` and `WorkspaceSessionTests` changed only to build the new `CitationComposerModel` or to seed the graph keys through `seedEvidenceGraph`. (6) T-15's camera assertion waits for the remounted canvas to report its restored camera and, since a Subject request is served first, compares the remounted canvas's own viewport camera. (7) Round 1: `connect(to:)` replays the current entry's graph part once, so a relaunch restores its Subject request; a composer arrival (not an in-place write) clears the graph's Subject request, so a cold composer mount replays nothing and Done keeps the camera; `AnyQueryHandle.hasAnswered` and `WorkspaceSession.hasAnswered(_:)` give `evidenceGraphIsRead` its answer over `EvidenceGraphSnapshotKeys.all`; `followArtifact` lost `surface:` and `adjust:`; `CitationComposerModel.cancelIdentitySwitch()` runs on disappear; `prepare()` follows a location that moved during its first load.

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

The Citation composer becomes a page of the Evidence graph's place, beside the cards. Opening, switching and closing it never remounts or reloads the graph; Done returns to the cards at once, Citation selected, camera kept. The crumb and Back menu row read "Citations". Which cards are on the canvas, and where, comes from the positions key alone.

**Why now.** S19-30 moved the composer's unsaved work onto the leave check, so this PR only moves views ([design](../composer-in-graph.md#problem)).

**What stays.** The composer's content (S19-D8), its leave-check entry and held moves (S19-30), the Citation memory and its commit hook (S19-07), Go's surface value and proto, and the delete-impact Citation row's listed title.

## 2. User stories

**US-1.** As a researcher, Done after editing a Citation puts me back on the cards at once, where I was, that Citation selected.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-1.1 | Graph G, CIT-B not selected; Edit Citation on CIT-B | The composer on CIT-B fills the pane; the canvas is not drawn; the Citations control selects CIT-B |
| AC-1.2 | AC-1.1, then the composer's Citation menu to CIT-C | The entry is rewritten in place (Back count unchanged); CIT-C is selected |
| AC-1.3 | AC-1.2, then Done | History cards → composer(CIT-C) → cards; same model instance; no graph read; same pan and zoom; CIT-C selected |
| AC-1.4 | AC-1.3, then Back | The composer on CIT-C |
| AC-1.5 | Composer with an edited label; Done | The window's "Discard changes?"; Keep editing stays |
| AC-1.6 | New Citation; Save citation | Back from the cards reopens the saved Citation, not a blank one |

**US-2.** As a researcher, the toolbar tells me I am on the graph's Citations.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-2.1 | Composer on Source "Ross Township parish register", graph "Default" | Crumbs: Sources › Ross Township parish register › Default › Citations (CG-2) |
| AC-2.2 | Composer opened from a provenance Citation link of John Hale | The last crumb reads "Citations", not "Citation for John Hale" |
| AC-2.3 | Person John Hale → provenance Citation link → Done | The Back menu lists "Ross Township parish register · Default · Citations", then "John Hale" (CG-3); two Backs reach the Person page |
| AC-2.4 | The graph crumb on the composer | Shows the cards of the same graph, keeping the shown Artifact |

**US-3.** As a researcher, a link to a graph on a Subject selects it on the graph already open.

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
| One graph place with two pages; composer Spec, presentation and `CitationComposerEntry` go (CG-1, CG-4) | STEP-3, AC-1.1 |
| Location transforms; composer locations drop `subjectId`; one title field | STEP-2, AC-2.4 |
| Opening Subject through the commit hook | STEP-4, AC-3.1–3.3 |
| Composer follows its location; Done and Save through `goAfterSave` | STEP-5, AC-1.2–1.6 |
| Crumb and Back menu row "Citations" (CG-2, CG-3, CG-W1) | STEP-6, AC-2.1–2.3 |
| Go `projectCitation` and `Graph` | STEP-7 |
| `EvidenceGraphRows.positions` goes | STEP-1, AC-4.1, AC-4.2 |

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
| Composer view | `Features/CitationComposer/CitationComposerView.swift` init (16–34), Done (221–223), load-failed Back (183) | Owns its model as `@State`; Done is plain `go(to: graphLocation())` |
| Composer model | `Features/CitationComposer/CitationComposerModel.swift` `entry` (38), `selectedArtifactID` setter (102–115), `onCitationChange` wiring (156–159), `prepare()` (261–314), `requestStep` (335), `saveCitation` (348–361), `confirmPendingImpact` (374), `selectArtifactAndLoad` (597–620), `presentAfterIdentityChange` (705), `graphLocation()`; `CitationComposerContext.swift` `citationID`, `onCitationChange` (15–25) | Writes the location in steps (`followArtifact`, then `followCitation`) as the identity changes, while also reading the frozen entry |
| Graph root | `Features/EvidenceGraph/EvidenceGraphView.swift` `EvidenceGraphView` (9–92), `EvidenceGraphContent` (96–361) | Root holds model, prepare, gone notice, the two-handle progress check and the crosshair cursor |
| Opening Subject | `Features/EvidenceGraph/EvidenceGraphModel.swift` `openingSubjectID` (249), `openingFocus` (252), `takeOpeningSubject()` (328–345); `EvidenceGraphDocument.swift` 167 (`initial: true`) | Applied once in `prepare()` |
| Commit hook | `Features/Workspace/WorkspaceNavigation.swift` `WorkspaceArrivalKind` (18–23), `connect(to:)` (118–125), `replaceCurrent` (262–269, commits `.push`; callers: `WorkspaceDestinationHost.swift` 25, `fallbackToSectionRoot`, `followArtifact`, `followCitation`); `WorkspaceSession.swift` `graphViews` (`@ObservationIgnored`), `graphCitationMemory` (48), `selectFromComposer` (157–168) | An in-place rewrite commits as a push; the hook knows composer locations only |
| Locations | `Features/Workspace/WorkspaceLocation.swift` `title` doc (59), `composer(for:)` (230–240, passes `subjectId`, `ref: subjectRef`), `citationComposer(…)` (254–276) | Built from scratch; Subject carried |
| Builders | `EvidenceGraphLocations.swift` `citationLocation` (32–41); `SourceGraphFormModel.swift` `composerLocation(artifactID:)` (121–129); `SourcesListNavigation.swift` `canvasLocation` (62–80); `PromoteModel.swift` `graphLocation` (39–41); `Platform/FakeStore.swift` 3082 | Graph builders pass the Source's name as `title` and `sourceTitle` |
| Labels | `Features/Workspace/WorkspaceLocationLabels.swift` `graphSourceLabel` line 87, `surfaceLabel` (115–131) | Composer reads `sourceTitle`, graph reads `title`; "Citation for %@" when titled |
| Crumbs | `Features/Workspace/WorkspaceToolbar.swift` `breadcrumbItems` 192–223; graph crumb 209 | Builds a fresh graph location with `title:` only |
| Strings | `Platform/L10n.swift` `CitationComposer.breadcrumbCitationFor` (4383), `breadcrumbCitations` (4391) | `citationComposer.breadcrumb.citationFor` goes |
| Rows | `Features/Workspace/Session/EvidenceGraphSnapshot.swift` `EvidenceGraphRows.positions` (136), `build(rows:…)` 277, `build(graphId:subjects:positions:…)` 309–320, `placed(at:)` 249–264; `Features/Workspace/Session/CatalogQueryRegistry.swift` `.evidenceGraph` load 362–378 | Rows decide which cards exist and their fallback cell |
| Go | `core/database/deleteimpact/projectors.go` `projectCitation` (148–197), `Graph` callers 143, 269; `core/search/fts.go` `locationFor` 479; `core/workspacelocation/workspacelocation.go` `Graph` (50–66) | Location carries the first Observation's Subject; `Graph` puts the Source's name in `Title` and `SourceTitle` |
| Tests | `CitationComposerModelTests`, `PlaceRegistryTests`, `WorkspaceDestinationHostTests`, `WorkspaceNavigationTests`, `WorkspaceToolbarBreadcrumbTests`, `SourceGraphFormModelTests`, `PersonDetailTests` call `.citationComposer(…)` or `CitationComposerEntry`; `EvidenceGraphModelTests` (`openingSubjectIsSelected`, `makeModel(store:openingSubjectID:)`, `graphRows` 140); `EvidenceGraphKeyRoutingHostedTests`; `CatalogQueryRegistryTests` 356–402, `EvidenceGraphSnapshotTests` 184–195, `WorkspaceSessionTests.placedSnapshotTakesTheKeysCellElseTheReadOne` assert `positions`; `EvidenceGraphRows(` in 27 places over 6 test files; Go `impact_test.go` `TestLocationsNameTheirGraph`, `core/search/graphs_test.go` 81, 210 | Assert the removed shapes |

**Precedent.** `.conclusionDetail` (`PlaceRegistry.swift` 180–190) is one Spec whose open page follows `currentLocation.openPageSection` and whose keys follow the page: copy that shape. S18-10 split the positions key from the rows (`placedEvidenceGraphSnapshot`); this finishes it. S19-30's `moveInPlace` stays the held in-place move.

## 5. Decisions

| ID | Decision | Why | Rejected |
| --- | --- | --- | --- |
| D-1 | `.sourceGraph` Spec matches `.graph` and `.citationComposer` (Source and graph set); identity `sourceId#graphId`; keys add `sourceTypesList`, `metadataFieldsList` when the surface is the composer | Working rule "a page of the graph" | A composer Spec at a shared identity — two presentations remount |
| D-2 | A composer location naming neither Citation nor Artifact shows the composer on the Artifact `prepare()` picks | No parse left to fail closed | No presentation — a blank pane |
| D-3 | `EvidenceGraphView` stays the place root (model, `prepare`, gone notice) and shows `CitationComposerView` or the cards by `navigation.currentLocation.sourceSurface`. The two-handle check and the `workspace.destination.evidenceGraph` identifier wrap the cards only. `prepare` warms the graph's keys on a composer open too | Working rule "never remounts"; Done reads nothing (AC-1.3) | A wrapper view |
| D-4 | The crosshair cursor's `.onChange` and `onDisappear` move to `EvidenceGraphContent`; its `onDisappear` also disarms the cite tools | Leaving the cards ends their tools | The tool armed under the composer |
| D-5 | `WorkspaceArrivalKind.inPlace` *(new; named as `NavigationMoveKind.inPlace` on purpose)*. `replaceCurrent(with:kind:)` takes `kind`, default `.push`; `followArtifact` and `followComposer` pass `.inPlace`. The host's Source correction and `fallbackToSectionRoot` keep `.push`: they remount. `apply` treats `.inPlace` as `.push` | The hook must know whether the mount stays | A counter on the navigation — a second commit signal |
| D-6 | `selectFromComposer(_:)` becomes `applyGraphLocation(_:kind:)`. Composer locations: as today. A `.graph` location committed with any kind but `.inPlace` writes `graphOpenRequests[graphID]`: its `subjectId` (nil clears), and `request` +1 when one is set; `evictDeleted(by:)` drops it | One hook in `connect(to:)`; the camera's memory stays unobserved (S19-07) | Fields on `EvidenceGraphViewMemory` — nothing observes it |
| D-7 | The root's `.onChange(of: session.graphOpenRequest(for: graphID), initial: true)` calls `model.requestOpen(subjectID:)`, which selects it once `prepare()` has ended and sets `pendingFocus`; nil does nothing. `EvidenceGraphDocument` observes `pendingFocus` with `initial: true`, centres, then calls `clearPendingFocus()`, so a cards remount keeps the restored camera | Survives a cold open; AC-1.3 | A request count the document replays on remount |
| D-8 | Transforms in Codebase fit keep section, Source, graph, `sourceTitle`, `ref` (the Source's) and clear `pageSection`; the composer transform sets the Citation and Artifact and clears `subjectId`; the cards transform clears `citationId` and `subjectId` and keeps `artifactId`. They are called on `.graph` and `.citationComposer` locations, never Promote. Every composer location is built through the composer transform; `.citationComposer(…)` goes | Working rule "two transforms" | — |
| D-9 | Graph and composer locations carry the Source's name in `sourceTitle` only: graph builders (`PromoteModel.graphLocation` included) stop passing `title`; `graphSourceLabel` reads `sourceTitle` on every graph surface, Promote's `title` stays its Subject; Go `Graph` leaves `Title` empty, its ref fallback moving into `SourceTitle` | One field for one fact | Keeping both fields in step |
| D-10 | `follow(location:)` loads a composer location of its graph that the composer did not write (Back, Forward, a delete-impact row): the view's `.onChange(of: navigation.currentLocation)` calls it through `startIdentitySwitch`, so a newer call wins. What is open already does nothing. A Citation → load it (failure → `.loadFailed`); an Artifact only → a new Citation on it; neither → a new Citation on the shown Artifact. The model and view take `sourceID`, `graphID`, `opening: WorkspaceLocation` in place of `entry:`, from the root; `prepare()` stays the `.task`, reading `opening` | Working rule "the location is the truth while the composer shows" | Remounting per Citation |
| D-11 | The composer writes the location once per identity change, after it has resolved: `writeLocation()` *(new, private)* runs at the end of `prepare()` and `presentAfterIdentityChange()` (switches, loads, delete) and after a create in `saveCitation`, calling `navigation.followComposer(citationID:artifactID:graphID:)`. It does nothing when the task is cancelled. `onCitationChange` and the setter's `followArtifact` go; the new Artifact's Citations key turns visible at the write. After a delete of the open Citation the entry names its Artifact only | An Artifact switch knows its Citation only after an async read | Writing in steps — `follow` reads the Artifact-only step as a new Citation |
| D-12 | Done and load-failed Back: `goAfterSave(from: current, to: current.showingCards())`. Save: `writeLocation()`, then `goAfterSave(from: page.showingComposer(…saved ids), to: …showingCards())`, `page` read before the save. A Done pressed while the leave check holds does nothing; the question or the save decides | Working rule "Done and Save push the graph through `goAfterSave`" | — |
| D-13 | `surfaceLabel` returns "Citations" for every composer location; `breadcrumbCitations` stays where it is | Working rule "crumb reads 'Citations'" | — |
| D-14 | Go `projectCitation`: the first query adds `src.ref`; the location is `workspacelocation.Graph(…)` with surface, Citation and Artifact set; no Subject on it. The Subject query stays for the listed title only (user, 2026-12-16) | Matches the Swift transform | Dropping the query |
| D-15 | Rows carry no cells: `EvidenceGraphRows.positions` and its read go; content builds every typed Subject's card at (0, 0); `placed(at:)` keeps only cards the positions key holds (user, 2026-12-16: in this PR) | One source for which cards are on the canvas | Membership in content — a move rebuilds content |
| D-16 | `WorkspaceSession.evidenceGraphIsRead(graphID:)` *(new)*, from `EvidenceGraphSnapshotKeys`: every key holds a value or has failed. `EvidenceGraphContent` shows the progress until then; a failure shows the existing read-error callout | AC-4.2; the composer does not wait on cells | A model property listing keys again |
| D-17 | Tests seed both keys through `seedEvidenceGraph(_ session: WorkspaceSession, graphID: String, rows: EvidenceGraphRows, cells: [String: CatalogGridCell])` *(new)* | Tests stop teaching that rows carry cells | — |

**Rules this plan bends.**

| Rule | Bent by | Answer | Updated in |
| --- | --- | --- | --- |
| `add-workspace-place` line 93: "do not rebind a model in place on an id change" | D-7, D-10 | Working rule "Opening, switching or closing the composer never remounts the graph" (user, 2026-12-10) | STEP-8: a place with pages follows `currentLocation` for its pages' ids, citing `.conclusionDetail`; its identity names only what remounts |

## 6. Design

### Codebase fit

| New *(this PR adds)* | Kind | Closest existing | Why not reuse or extend it |
| --- | --- | --- | --- |
| `WorkspaceLocation.showingComposer(citationID:artifactID:)` *(new)* | func | `followingCitation(_:)` | Changes the Citation only, not the surface |
| `WorkspaceLocation.showingCards()` *(new)* | func | `CitationComposerModel.graphLocation()` | Goes |
| `WorkspaceArrivalKind.inPlace` *(new)*; `replaceCurrent(with:kind:)` | case, parameter | `.push` | `replaceCurrent` is not always a move |
| `WorkspaceSession.applyGraphLocation(_:kind:)` | func (renamed) | `selectFromComposer(_:)` | Widened to graph locations |
| `WorkspaceSession.graphOpenRequests` *(new, observed, `private(set)`)*, `graphOpenRequest(for:)` *(new)*, `EvidenceGraphOpenRequest { subjectID: String?, request: Int }` *(new)* | stored property | `graphCitationMemory` | Same shape beside it; `graphViews` is unobserved |
| `EvidenceGraphModel.requestOpen(subjectID:)`, `.pendingFocus: CGPoint?` *(new)* | func, property | `takeOpeningSubject()`, `openingFocus` | Applied per request, cleared once used |
| `CitationComposerModel.follow(location:)`, `writeLocation()` *(new)* | funcs | `selectCitationAndLoad`, `onCitationChange` | Read and write the location, once each |
| `WorkspaceNavigation.followComposer(citationID:artifactID:graphID:)` | func (renamed) | `followCitation` | Writes both ids; same guard |
| `WorkspaceSession.evidenceGraphIsRead(graphID:)` *(new)* | func | `placedEvidenceGraphSnapshot(graphID:)` | Same keys, a readiness answer |
| `seedEvidenceGraph(_:graphID:rows:cells:)` *(new, tests)* | helper | `CatalogFixtures.swift` | Lives there |

**Builds on.** The precedents above; `onLocationCommit` and its session hook.
**Deletes.** `CitationComposerEntry.swift`; `WorkspacePresentationID.sourceCitationComposer`; the `.sourceCitationComposer` Spec and host arm; `WorkspaceLocation.citationComposer(…)`; `CitationComposerContext.onCitationChange`; `CitationComposerModel.entry`, `graphLocation()`, the setter's `followArtifact` call; `EvidenceGraphModel.openingSubjectID`, `openingFocus`, `takeOpeningSubject()`, the `openingSubjectID:` parameters of `EvidenceGraphModel.init`, `EvidenceGraphView.init` and the test `makeModel`; `L10n.CitationComposer.breadcrumbCitationFor` and its xcstrings key; `EvidenceGraphRows.positions`, its `listSubjectPositions` read and `build(graphId:…)`'s `positions:`; `title:` on graph builders; the carried-title split at `graphSourceLabel` 87; stale docs at `WorkspaceLocation.swift` 59, `WorkspaceNavigation.swift` 300, `CatalogQueryKey.swift` 202–203, `WorkspaceSession+Derived.swift` 7, `workspacelocation.go` `Graph`; the tests in §4 that assert removed shapes.
**Next adds.** S19-31Q writes its Artifact through `showingCards()`; S19-17 adds columns inside the composer page; S19-22's Graph menu reads focused values the cards page alone publishes.

### Reach

| New path or state | Destination | Checked |
| --- | --- | --- |
| Composer and cards in one mount | `EvidenceGraphView` | The cards' asked entry leaves with them; the composer's joins (S19-30) |
| Back, Forward or a delete-impact row to another composer entry | `CitationComposerModel.follow(location:)` | Loads it; the leave check asked first |
| A graph location with a `subjectId`, Back to one included | `EvidenceGraphModel.requestOpen` | An id the graph lacks selects nothing; `.inPlace` never requests |
| A gone graph while the composer shows | the root's `leavesForSectionRoot` | One notice for both pages |

### Scale

At the map's Scale (110 Subjects; 500 Artifacts): the graph's model and snapshots stay in memory under the composer, drawn nothing. Done reads nothing. A rows reload drops a read. `placed(at:)` stays one pass with a lookup per card.

### Edges

- **Assumptions.** `placed(at:)` readers assume every card has a real cell; D-15 keeps that by dropping cards without one (T-12), and nothing reads `placed(at:)` before the positions key answers (D-16).
- **Neighbors.** A card in the positions key but not the rows: absent (T-12).
- **Removed inputs.** Content readers (`PromoteModel`, `UnpromoteFlow`, `ObservationEntryModel.vocabulary`, `EvidenceGraphModel.displayText`) now see unplaced Subjects; the app places every Subject it creates, so only data it did not write changes (T-13).
- **Other writers.** `graphOpenRequests` changes on commits only. `.inPlace` commits: `followArtifact` (cards) and `followComposer`; the host's Source correction remounts and requests again (T-6).
- **Real data, Untrusted size.** None — no table-driven rule, no new list from outside data.

### Schema

None — no catalog change.

### Go core

| Package | Change |
| --- | --- |
| `core/database/deleteimpact` | `projectCitation` per D-14 |
| `core/workspacelocation` | `Graph` per D-9 |

### FFI

None — the surface value and proto stay; `api/proto/engine.proto` comments 1382, 1387 say "a page of the graph".

### macOS

| Building block | Component | Home | Notes |
| --- | --- | --- | --- |
| Breadcrumbs | `PVBreadcrumbs` | `WorkspaceToolbar.breadcrumbItems` | Last crumb "Citations"; graph crumb `showingCards()` |
| Back and Forward menus | feature chrome | `WorkspaceToolbar.historyButton`, rows from `historyRowLabel` | "Ross Township parish register · Default · Citations" |
| Composer page | snowflake | `CitationComposerView` | In the graph's place, content unchanged |
| Cards page | snowflake | `EvidenceGraphContent` | Not drawn while the composer shows; owns its progress |

### Strings

Removed: `L10n.CitationComposer.breadcrumbCitationFor(scope:)` and `citationComposer.breadcrumb.citationFor`. `breadcrumbCitations`' comment says it is the composer's crumb.

## 7. Steps

Each step rewrites the tests that use what it changes, so `scripts/test.sh swift` builds at every check.

**STEP-1 — Cells come from the positions key alone**
Files: `EvidenceGraphSnapshot.swift`, `CatalogQueryRegistry.swift`, `WorkspaceSession+EvidenceGraphs.swift`, `EvidenceGraphView.swift` (`EvidenceGraphContent` gains the D-16 progress; the root's handle check stays until STEP-3), `macos/ProvenenciaTests/CatalogFixtures.swift`, the test files in §4 that build `EvidenceGraphRows(`.
Do: D-15, D-16, D-17.
Check: `scripts/test.sh swift` passes.

**STEP-2 — The two transforms and one title field**
Files: `WorkspaceLocation.swift`, `EvidenceGraphLocations.swift`, `SourceGraphFormModel.swift`, `SourcesListNavigation.swift`, `PromoteModel.swift`, `FakeStore.swift`, and every test in §4 that calls `.citationComposer(…)`. Skill: `add-workspace-location`.
Do: D-8, D-9 (Swift half). `composer(for:)` is `.evidenceGraph(sourceId:graphId:sourceTitle: outcome.sourceTitle).showingComposer(…)`; FakeStore 3082 builds as Go's `projectCitation` does.
Check: T-1, T-2 pass.

**STEP-3 — One graph place, two pages**
Files: `PlaceRegistry.swift`, `WorkspacePresentationID.swift`, `WorkspaceDestinationHost.swift`, `EvidenceGraphView.swift`, `CitationComposerView.swift`. Skill: `add-workspace-place`.
Do: D-1, D-2, D-3, D-4; the host's `.sourceGraph` arm passes no Subject. Until STEP-5 the root builds the composer page from `CitationComposerEntry(location:)`, as the host arm does today; the arm goes.
Check: T-3, T-4, T-15 pass.

**STEP-4 — The opening Subject through the commit hook**
Files: `WorkspaceNavigation.swift`, `WorkspaceSession.swift`, `EvidenceGraphModel.swift`, `EvidenceGraphView.swift`, `EvidenceGraphDocument.swift`.
Do: D-5, D-6, D-7; `followCitation` passes `.inPlace` until STEP-5 renames it.
Check: T-5, T-6 pass.

**STEP-5 — The composer follows its location**
Files: `CitationComposerModel.swift`, `CitationComposerContext.swift`, `CitationComposerView.swift`, `EvidenceGraphView.swift`, `WorkspaceNavigation.swift`; delete `CitationComposerEntry.swift`.
Do: D-10, D-11, D-12; `followCitation` becomes `followComposer`.
Check: T-7, T-8, T-9 pass; `rg 'CitationComposerEntry|followCitation|onCitationChange' macos` finds nothing.

**STEP-6 — "Citations"**
Files: `WorkspaceLocationLabels.swift`, `WorkspaceToolbar.swift`, `L10n.swift`, `Localizable.xcstrings`. Skill: `add-localized-string`.
Do: D-9 (labels), D-13; the graph crumb (`WorkspaceToolbar.swift` 209) off the canvas is `goTo(location.showingCards())`.
Check: T-10 passes.

**STEP-7 — Go**
Files: `core/database/deleteimpact/projectors.go`, `impact_test.go`, `core/workspacelocation/workspacelocation.go` and its tests, `core/search/graphs_test.go`, `api/proto/engine.proto` (comments).
Do: D-9 (Go half), D-14.
Check: `scripts/test.sh go ./core/database/deleteimpact ./core/workspacelocation ./core/search` passes (T-11).

**STEP-8 — Docs**
Files: `.agents/skills/add-workspace-place/SKILL.md` (line 93, per **Rules this plan bends**), `.agents/skills/add-workspace-location/SKILL.md` (line 59: the transforms; §4: the opening Subject through `applyGraphLocation`), `docs/macos-client-patterns.md` (lines 17, 26, 28, 94), `docs/catalog-caches.md` (66: `graphOpenRequests`, `applyGraphLocation`), `evidence-entry-on-cards.md` §6, `completed.md`, the map row, this plan, `design/` (brief to archive).
Do: per the Definition of done.
Check: `scripts/lint.sh` prints `lint: PASS`.

Commits: one per behavior. The subject is one full imperative sentence that says what changed for the researcher, ending in a period, like the rest of `git log` ("Restore list scroll after the sort is applied."). No WIP commits.

## 8. Tests

| ID | Layer | File · test | Case: input → expected | Covers |
| --- | --- | --- | --- | --- |
| T-1 | Swift | `WorkspaceNavigationTests.composerTransformsKeepTheGraph` *(new)* | Graph (sourceTitle, A1, S) → `showingComposer(CIT-1, A1)`: composer, CIT-1, no Subject, sourceTitle kept; then `showingCards()`: graph, A1, no Citation or Subject | D-8, AC-2.4 |
| T-2 | Swift | `PersonDetailTests.aSourceOpensTheRecordsCitationInTheComposer` (rewritten) | Provenance Citation link → composer, the Citation, no Subject, sourceTitle the Source's, no title | D-8, D-9 |
| T-3 | Swift | `PlaceRegistryTests.composerIsAPageOfTheGraph` *(new)*, replacing `artifactOnlyComposerLocationIsTheComposer`, `unparsableComposerLocationsAreNotTheComposer` | Composer (Citation; Artifact only; neither) → `.sourceGraph`, `src#g`; graph on S → `src#g` | D-1, D-2 |
| T-4 | Swift | `PlaceRegistryTests.queryKeysMatchDesignTable` (updated) | Composer surface adds `sourceTypesList`, `metadataFieldsList` | D-1 |
| T-5 | Swift | `EvidenceGraphModelTests.openRequestSelectsAndCentresEachTime` (replaces `openingSubjectIsSelected`) | `requestOpen` before prepare → applied after it; the same Subject twice → `pendingFocus` set each time; id not on the graph → nothing | D-7, AC-3.1, AC-3.2 |
| T-6 | Swift | `WorkspaceNavigationTests.onlyMovesRequestTheOpeningSubject` *(new)* | `go` to graph on S → `request` +1; `go` to it again (coalesced) → +1; `followArtifact` on that entry → unchanged; Source correction of that entry → +1; Back to it → +1 | D-5, D-6, AC-3.2 |
| T-7 | Swift | `CitationComposerModelTests.followIsTheOnlyLoader` *(new)* | On CIT-1: `follow` CIT-2 → loaded, nothing written; its own location → no load; Artifact only → new Citation; missing Citation → `.loadFailed` | D-10 |
| T-8 | Swift | `CitationComposerModelTests.doneGoesToTheCardsKeepingTheEntry` *(new)* | Done from composer(CIT-1, sourceTitle T) → pushes cards with T, Artifact kept; Back → composer(CIT-1) | D-12, AC-1.3, AC-1.4 |
| T-9 | Swift | `CitationComposerModelTests.switchAndCreateWriteOnceResolved` *(new)* | Citation menu to CIT-2 → one in-place write naming CIT-2; Artifact switch to A2 (remembered CIT-5) → one write naming A2 and CIT-5; delete of CIT-5 → entry A2, no Citation; a switch overtaken by a newer one → no write; new Citation saved as CIT-9 → entry CIT-9, then cards pushed | D-11, D-12, AC-1.2, AC-1.6 |
| T-10 | Swift | `WorkspaceToolbarBreadcrumbTests.composerCrumbReadsCitations` *(new)*, replacing `citationComposerCrumbsNameSourceAndGraph`, `composerWithNoTitleReadsCitations`; `graphCrumbsFallBackWithoutNames`, `composerAndPromoteLabelsCarryTheSurface` updated | Last crumb "Citations"; history row "Ross Township parish register · Default · Citations"; graph crumb → `showingCards()` | D-9, D-13, AC-2.1–2.3 |
| T-11 | Go | `impact_test.go` `TestLocationsNameTheirGraph` (all six rows: `locTitle` ""); `graphs_test.go` `jonesLocation` (no `Title`) and line 210 (`Location.SourceTitle`); `workspacelocation` `Graph` test | Citation with an Observation → SubjectID "", SourceTitle "Register", listed title "Leeds"; with none → the same location, listed title its ref; `Graph` with a blank Source title → SourceTitle the ref | D-9, D-14 |
| T-12 | Swift | `WorkspaceSessionTests.placedSnapshotKeepsOnlyCardsTheKeyHolds` (replaces `placedSnapshotTakesTheKeysCellElseTheReadOne`) | Rows s1, s2; key s1 (5,5), gone (9,9) → placed s1 at (5,5) only | D-15, AC-4.1 |
| T-13 | Swift | `EvidenceGraphSnapshotTests.contentHoldsUnplacedSubjects` (replaces the test at 184–195) | Rows s1, s2 → content has both | D-15 |
| T-14 | Swift | `WorkspaceSessionTests.graphIsReadOnceEveryKeyAnswers` *(new)* | Rows, fields and rules set, positions unset → false; positions set or failed → true | D-16, AC-4.2 |
| T-15 | Swift (hosted) | `EvidenceGraphKeyRoutingHostedTests.composerTakesTheCardsPlace` *(new)* | Hosted `EvidenceGraphView(model:)`: `navigation.go` to the composer → `workspace.destination.citationComposer`, no `GraphCanvasDocumentView`; to the cards → the document view, `graphCamera(for:)` unchanged | D-3, AC-1.1, AC-1.3 |

Must stay green: everything `scripts/gate.sh` runs; `PromoteModelTests` is the likeliest to break outside §4.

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

1. (AC-1.1, CG-2, CG-4) Two Citations on one Artifact, at Regular and Wide. Pan and zoom away from the origin; Edit Citation on the one not selected: the composer fills the pane, the crumb ends "Citations", no canvas behind it.
2. (AC-1.2, AC-1.3, AC-1.4) Switch Citation in the composer; Done: the cards at once, same pan and zoom, that Citation selected, no progress spinner. Back: the composer on it.
3. (AC-1.5) Edit the label, then Done: "Discard changes?".
4. (AC-1.6) New Citation, Save citation, then Back: the saved Citation, not a blank one.
5. (AC-2.2, AC-2.3) Person page → provenance Citation link → Done → open the Back menu: "… · Default · Citations", then the Person (CG-3). Two Backs reach the Person page.
6. (AC-3.3) Provenance Observation link → the graph, Subject selected; Edit Citation → Done → Back: no spinner at any step.
7. (D-4) Arm Place, then Edit Citation: the cursor is the arrow on the composer; Done: no tool armed.
8. (D-14) A delete sheet listing a Citation with no transcription still names its Subject.

## 11. Risks and stop conditions

| Risk | Mitigation |
| --- | --- |
| Removing the rows' cells hides a card whose cell has not been read | D-16; T-12, T-14 |
| An in-place rewrite reloads the composer or reselects a Subject | `follow` skips what is open (T-7); `.inPlace` never requests (T-6) |

**Stop and report if:**

- A composer identity change ends without `presentAfterIdentityChange()`, so `writeLocation()` would miss it (D-11).
- A reader of a graph or composer location's `title` turns up outside `WorkspaceLocationLabels` (D-9).
- A content reader in Edges breaks a test because it relied on placed-only Subjects.
- The board's frames and AC-2.1 or AC-2.3 disagree.

## 12. Open questions

None.

## 13. PR

**Title:** S19-28 — The composer becomes a page of the graph
**Body:** objective in one sentence; what shipped against each US; AC evidence; deviations from the plan; manual check; `Plan: docs/deployment-plan/spike-19/prs/S19-28-composer-page-of-graph.md`.
