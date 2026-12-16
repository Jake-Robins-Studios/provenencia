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
**Review:** [`S19-28-composer-page-of-graph.review.md`](S19-28-composer-page-of-graph.review.md) — Fits with changes; Not ready → fixed (round 1 of 2)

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
| Location transforms; composer locations drop `subjectId`; one title field | STEP-2, AC-2.4 |
| Opening Subject through the commit hook | STEP-5, AC-3.1–3.3 |
| Composer follows its location; Done and Save through `goAfterSave` | STEP-6, AC-1.2–1.6 |
| Crumb and Back menu row "Citations" (CG-2, CG-3, CG-W1) | STEP-7, AC-2.1–2.3 |
| Go `projectCitation` and `Graph` | STEP-8 |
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
| Composer view | `Features/CitationComposer/CitationComposerView.swift` init (16–34), Done (221–223), load-failed Back (183) | Owns its model as `@State`; Done is plain `go(to: graphLocation())` |
| Composer model | `Features/CitationComposer/CitationComposerModel.swift` `entry` (38; uses 68, 69, 109, 145–148, 158, 267), `selectedArtifactID` setter (102–115), `onCitationChange` (159–163), `prepare()` (261–314), `selectCitation` (320), `requestStep` (335), `saveCitation` (348–361), `graphLocation()` (511–513) | Reads the frozen entry and writes the location back through `followArtifact` and `followCitation`: the same fact in two places |
| Graph root | `Features/EvidenceGraph/EvidenceGraphView.swift` `EvidenceGraphView` (9–92), `EvidenceGraphContent` (96–361) | Root holds model, prepare, gone notice, the two-handle progress gate and the crosshair cursor |
| Opening Subject | `Features/EvidenceGraph/EvidenceGraphModel.swift` `openingSubjectID` (249), `openingFocus` (252), `init(…openingSubjectID:…)` (260), `takeOpeningSubject()` (328–345); `Features/EvidenceGraph/EvidenceGraphDocument.swift` 167 | Applied once in `prepare()`; focus set once |
| Commit hook | `Features/Workspace/WorkspaceNavigation.swift` `WorkspaceArrivalKind` (18–23), `connect(to:)` (118–125), `replaceCurrent` (262–269, commits `.push`), `followCitation` (301–306); `Features/Workspace/Session/WorkspaceSession.swift` `EvidenceGraphViewMemory` (7–9), `selectFromComposer` (157–168) | An in-place rewrite commits as a push; the hook knows composer locations only |
| Locations | `Features/Workspace/WorkspaceLocation.swift` `title` doc (59), `composer(for:)` (230–240, passes `subjectId`, `ref: subjectRef`), `citationComposer(…)` (254–276) | Built from scratch; Subject carried |
| Builders | `Features/EvidenceGraph/EvidenceGraphLocations.swift` `citationLocation` (32–41); `Features/Sources/SourceGraphFormModel.swift` `composerLocation(artifactID:)` (121–129); `Features/Sources/SourcesListNavigation.swift` `canvasLocation` (62–80); `Features/Promote/PromoteModel.swift` 41; `Platform/FakeStore.swift` 3082 | Graph builders pass the Source's name as `title` and `sourceTitle` |
| Labels | `Features/Workspace/WorkspaceLocationLabels.swift` `graphSourceLabel` line 87, `surfaceLabel` (115–131) | Composer reads `sourceTitle`, graph reads `title`; "Citation for %@" when titled |
| Crumbs | `Features/Workspace/WorkspaceToolbar.swift` `breadcrumbItems` 192–223; graph crumb 209 | Builds a fresh graph location with `title:` only |
| Strings | `Platform/L10n.swift` `CitationComposer.breadcrumbCitationFor` (4383), `breadcrumbCitations` (4391) | `citationComposer.breadcrumb.citationFor` goes |
| Rows | `Features/Workspace/Session/EvidenceGraphSnapshot.swift` `EvidenceGraphRows.positions` (136), `build(rows:…)` 277, `build(graphId:subjects:positions:…)` 309–320, `placed(at:)` 249–264; `Features/Workspace/Session/CatalogQueryRegistry.swift` `.evidenceGraph` load 362–378 | Rows decide which cards exist and their fallback cell |
| Go | `core/database/deleteimpact/projectors.go` `projectCitation` (148–197); `core/workspacelocation/workspacelocation.go` `Graph` (50–66) | Location carries the first Observation's Subject; `Graph` puts the Source's name in `Title` and `SourceTitle` |
| Tests | `CitationComposerModelTests` (`makeModel` 198, `entryKeepsTheCitationOnly`, `oldHistoryOpensWithoutLegacyCode`, `editAndNewShareOneIdentity`, `entryNeedsTheGraph`, `selectingAnArtifactRewritesTheLocationInPlace`); `PlaceRegistryTests` (`artifactOnlyComposerLocationIsTheComposer`, `unparsableComposerLocationsAreNotTheComposer`, `graphPlaceListsTheShownArtifactsCitations`, `queryKeysMatchDesignTable`); `WorkspaceDestinationHostTests` (`presentationCitationComposer`, `presentationCitationJumpComposer`); `WorkspaceNavigationTests` (`correctingGraphSource`, `followCitationWritesOnlyItsOwnEntry`); `WorkspaceToolbarBreadcrumbTests` (`citationComposerCrumbsNameSourceAndGraph`, `composerWithNoTitleReadsCitations`, `graphCrumbsFallBackWithoutNames`, `composerAndPromoteLabelsCarryTheSurface`); `PersonDetailTests.aSourceOpensTheRecordsCitationInTheComposer`; `EvidenceGraphModelTests.openingSubjectIsSelected` and `makeModel(store:openingSubjectID:)`; `EvidenceGraphKeyRoutingHostedTests` (builds `EvidenceGraphView(model:)`); `CatalogQueryRegistryTests` 356–402 (asserts `positions`); `EvidenceGraphSnapshotTests` 184–195 (unplaced dropped); `WorkspaceSessionTests.placedSnapshotTakesTheKeysCellElseTheReadOne`; 29 `EvidenceGraphRows(` constructors in 7 test files, 19 of them through the private `EvidenceGraphModelTests.graphRows` (140); Go `impact_test.go` `TestLocationsNameTheirGraph` | Assert the removed shapes |

**Precedent.** `.conclusionDetail` (`PlaceRegistry.swift` 180–190) is one Spec whose open page follows `currentLocation.openPageSection` and whose keys follow the page: copy that shape. S18-10 split the positions key from the rows (`placedEvidenceGraphSnapshot`); this finishes it. `EvidenceCardEntryController.revealRequest` (an `Int` bumped per request, observed in `EvidenceGraphDocument.swift` 172) is the request idiom. S19-30's `moveInPlace` is the held in-place move kept as is.

## 5. Decisions

| ID | Decision | Why | Rejected |
| --- | --- | --- | --- |
| D-1 | `.sourceGraph` Spec matches `.graph` and `.citationComposer` (Source and graph set); identity `sourceId#graphId`; keys add `sourceTypesList`, `metadataFieldsList` when the surface is the composer | Working rule "a page of the graph"; `.conclusionDetail` precedent | A composer Spec at a shared identity — two presentations remount |
| D-2 | A composer location naming neither Citation nor Artifact shows the composer, which picks the Artifact as `prepare()` does | No parse left to fail closed | No presentation — a blank pane |
| D-3 | `EvidenceGraphView` stays the place root (model, `prepare`, gone notice) and shows `EvidenceGraphContent` or `CitationComposerView` by `navigation.currentLocation.sourceSurface`. The root has no progress gate | Working rule "never remounts" | A wrapper view |
| D-4 | The crosshair cursor's `.onChange` and `onDisappear` move to `EvidenceGraphContent`; its `onDisappear` also disarms the cite tools | The cards page owns its tools; leaving the cards ends them, as leaving the graph does today | The tool armed under the composer |
| D-5 | `WorkspaceArrivalKind.inPlace` *(new)*: `replaceCurrent` commits with it. `apply` treats it as `.push` | The hook must tell an in-place rewrite from a move | A counter on the navigation — a second commit signal beside `onLocationCommit` |
| D-6 | `selectFromComposer(_:)` becomes `applyGraphLocation(_:kind:)`. Composer locations: as today. A `.graph` location committed with any kind but `.inPlace`: a `subjectId` sets `openSubjectID` and bumps `openRequest` in `EvidenceGraphViewMemory`; no `subjectId` clears `openSubjectID` | One hook in `connect(to:)` (working rule, selected Citation); an Artifact switch on the cards (`followArtifact`, in place) must not reselect | — |
| D-7 | `EvidenceGraphModel` observes `openRequest`; once `prepare()` has ended it selects and centres `openSubjectID`, then clears it. Centring: `focusPoint: CGPoint?` with `focusRequest: Int`, as `revealRequest` does | Opening intent applied by the mounted graph; held until ready | — |
| D-8 | Transforms in Codebase fit keep section, Source, graph, `sourceTitle`; the composer transform sets the Citation and Artifact and clears `subjectId`; the cards transform clears `citationId` and `subjectId` and keeps `artifactId`. They are called on graph-surface locations only. Every composer location is built through the composer transform; `.citationComposer(…)` goes | Working rule "two transforms" | — |
| D-9 | Graph and composer locations carry the Source's name in `sourceTitle` only: graph builders stop passing `title`; `graphSourceLabel` reads `sourceTitle` on every graph surface; Go `Graph` leaves `Title` empty and moves its ref fallback into `SourceTitle` | Promote's `title` is its Subject; one field for one fact | Keeping both fields in step |
| D-10 | The composer view's `.onChange(of: navigation.currentLocation)` calls `model.follow(location:)` for a composer location of its graph. `follow` is the only loader: a Citation → load it (a failure → `.loadFailed`, as `prepare()`); no Citation and an Artifact → a new Citation on it; neither → the default Artifact, as `prepare()`. It runs through `startIdentitySwitch`, so a newer call wins. A location equal to what is open does nothing | Working rule "the location is the truth while the composer shows" | Remounting per Citation — loses the in-place switch |
| D-11 | One writer: a Citation or Artifact switch in the composer is `moveInPlace { replaceCurrent(current.showingComposer(…)) }` with the Citation `requestSelectArtifact` picks today; a created Citation is written the same way without asking. The model stops calling `followArtifact` and `followCitation`. The model takes `sourceID`, `graphID` and the opening location | Rubric Q9: one writer per fact | Model and location both writing |
| D-12 | Done and load-failed Back: `goAfterSave(from: current, to: current.showingCards())`. Save: with `page = current.followingCitation(id)`, `goAfterSave(from: page, to: page.showingCards())` | Working rule "Done and Save push the graph through `goAfterSave`" | — |
| D-13 | `surfaceLabel` returns "Citations" for every composer location; `breadcrumbCitations` stays where it is | Working rule "crumb reads 'Citations'"; S19-33Q leaves crumb keys | — |
| D-14 | Go `projectCitation`: the first query adds `src.ref`; the location is `workspacelocation.Graph(…)` with surface, Citation and Artifact set; no Subject on it. The Subject query stays for the listed title only (user, 2026-12-16). The not-found branch is unchanged | Matches the Swift transform; the row keeps naming its Subject | Dropping the query |
| D-15 | Rows carry no cells: `EvidenceGraphRows.positions` and its read go; content builds every typed Subject's card at (0, 0), a placeholder only `placed(at:)` replaces; `placed(at:)` keeps only cards the positions key holds (user, 2026-12-16: in this PR) | One source for which cards are on the canvas | Membership in content — a move would rebuild content and text |
| D-16 | `WorkspaceSession.evidenceGraphIsRead(graphID:)` *(new)*, beside `placedEvidenceGraphSnapshot` and from `EvidenceGraphSnapshotKeys`: every key holds a value or has failed. `EvidenceGraphContent` shows the progress until it is true; a failure shows the existing read-error callout | AC-4.2; the cards' loading is the cards'; the composer does not wait on cells | A model property listing keys again |
| D-17 | Tests seed through `seedEvidenceGraph(_ session: WorkspaceSession, graphID: String, rows: EvidenceGraphRows, cells: [String: CatalogGridCell])` *(new)*, which sets `.evidenceGraph` and `.evidenceGraphPositions`; `EvidenceGraphModelTests.graphRows` loses `positions:` | Tests stop teaching that rows carry cells | — |

**Rules this plan bends.**

| Rule | Bent by | Answer | Updated in |
| --- | --- | --- | --- |
| `add-workspace-place` line 93: "do not rebind a model in place on an id change" | D-7, D-10 | Working rule "Opening, switching or closing the composer never remounts the graph" (user, 2026-12-10) | STEP-9: a place with pages follows `currentLocation` for its pages' ids, citing `.conclusionDetail`; its identity names only what remounts |

## 6. Design

### Codebase fit

| New *(this PR adds)* | Kind | Closest existing | Why not reuse or extend it |
| --- | --- | --- | --- |
| `WorkspaceLocation.showingComposer(citationID:artifactID:)` *(new)* | func | `followingCitation(_:)` | Changes the Citation only, not the surface |
| `WorkspaceLocation.showingCards()` *(new)* | func | `CitationComposerModel.graphLocation()` | Drops the entry's fields; goes |
| `WorkspaceArrivalKind.inPlace` *(new)* | case | `.push` | `replaceCurrent` is not a move |
| `WorkspaceSession.applyGraphLocation(_:kind:)` | func (renamed) | `selectFromComposer(_:)` | Widened to graph locations |
| `EvidenceGraphViewMemory.openSubjectID`, `.openRequest` *(new)* | fields | `camera` | Same per-graph memory |
| `EvidenceGraphModel.focusPoint`, `.focusRequest` *(new)* | properties | `openingFocus`, `revealRequest` | Recentre per request |
| `CitationComposerModel.follow(location:)` *(new)* | func | `selectCitationAndLoad` | Becomes its caller's only path |
| `WorkspaceSession.evidenceGraphIsRead(graphID:)` *(new)* | func | `placedEvidenceGraphSnapshot(graphID:)` | Same keys, a readiness answer |
| `seedEvidenceGraph(_:graphID:rows:cells:)` *(new, tests)* | helper | `CatalogFixtures.swift` | Lives there |

**Builds on.** `PlaceRegistry` (one Spec, two pages, as `.conclusionDetail`); `onLocationCommit` and its session hook; `placedEvidenceGraphSnapshot`; S19-30's `moveInPlace` and asked entry.
**Deletes.** `CitationComposerEntry.swift`; `WorkspacePresentationID.sourceCitationComposer`; the `.sourceCitationComposer` Spec and host arm; `WorkspaceLocation.citationComposer(…)`; `WorkspaceNavigation.followCitation` (last caller goes) and its test `followCitationWritesOnlyItsOwnEntry`; `CitationComposerModel.entry`, `graphLocation()`, its `followArtifact` and `followCitation` calls; `EvidenceGraphModel.openingSubjectID`, `openingFocus`, `takeOpeningSubject()`, the `openingSubjectID:` parameters of `EvidenceGraphModel.init`, `EvidenceGraphView.init` and the test `makeModel`; the root's two-handle gate; `L10n.CitationComposer.breadcrumbCitationFor` and its xcstrings key; `EvidenceGraphRows.positions`, its `listSubjectPositions` read and `build(graphId:…)`'s `positions:`; `title:` on graph builders; the carried-title split at `graphSourceLabel` 87; stale docs at `WorkspaceLocation.swift` 59, `WorkspaceNavigation.swift` 300, `workspacelocation.go` `Graph`; the tests in §4 that assert removed shapes.
**Next adds.** S19-31Q writes its Artifact through `showingCards()`; S19-17 adds columns inside the composer page; S19-22's Graph menu reads focused values the cards page alone publishes.

### Reach

| New path or state | Destination | Checked |
| --- | --- | --- |
| Composer and cards in one mount | `EvidenceGraphView` | The cards page's asked entry leaves with it; the composer's joins (S19-30) |
| Another Citation of the same graph from a delete-impact row in the composer, or Back and Forward between composer entries | `CitationComposerModel.follow(location:)` | Loads it; the leave check asked before the move |
| A graph location with a `subjectId` while the graph is mounted, Back to one included | `EvidenceGraphModel` via `openRequest` | An id the graph lacks selects nothing; an in-place rewrite never requests |
| A composer opened cold from a Person link | `CitationComposerView` | Waits on its own keys only (D-16) |
| A gone graph while the composer shows | the root's `leavesForSectionRoot` | One notice for both pages |

### Scale

At the map's Scale (110 Subjects; 500 Artifacts): the graph's model and snapshots stay in memory while the composer shows and nothing is drawn behind it. Done reads nothing. A rows reload drops its `listSubjectPositions` read. `placed(at:)` stays one pass with a dictionary lookup per card.

### Edges

- **Assumptions.** `placed(at:)` readers assume every card has a real cell; D-15 keeps that by dropping cards without one (T-12).
- **Neighbors.** A card in the positions key but not the rows: absent (T-12). A new Subject shows once both reads hold it.
- **Removed inputs.** Content readers (`PromoteModel`, `UnpromoteFlow`, `ObservationEntryModel.vocabulary`, `EvidenceGraphModel.displayText`) now see unplaced Subjects. The app places every Subject it creates (`EvidenceGraphModel+Sheets` passes a cell; Connect sets one), so only data the app did not write changes (T-13).
- **Other writers.** `openRequest` changes on commits only; `followArtifact` on the cards commits `.inPlace` (T-6).
- **Real data, Untrusted size.** None — no table-driven rule, no new list from outside data.

### Schema

None — no catalog change.

### Go core

| Package | Change |
| --- | --- |
| `core/database/deleteimpact` | `projectCitation` per D-14 |
| `core/workspacelocation` | `Graph` per D-9; comment: a citationComposer location is a page of its graph |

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

**STEP-1 — Cells come from the positions key alone**
Files: `EvidenceGraphSnapshot.swift`, `CatalogQueryRegistry.swift`, `WorkspaceSession+EvidenceGraphs.swift`, `EvidenceGraphView.swift` (the gate moves to `EvidenceGraphContent`), `macos/ProvenenciaTests/CatalogFixtures.swift`, every test file in §4 that builds `EvidenceGraphRows(`.
Do: D-15, D-16, D-17.
Check: `scripts/test.sh swift` passes.

**STEP-2 — The two transforms and one title field**
Files: `WorkspaceLocation.swift`, `EvidenceGraphLocations.swift`, `SourceGraphFormModel.swift`, `SourcesListNavigation.swift`, `PromoteModel.swift`, `WorkspaceToolbar.swift` (209), `FakeStore.swift`. Skill: `add-workspace-location`.
Do: D-8, D-9 (Swift half). `composer(for:)` is `.evidenceGraph(sourceId:graphId:sourceTitle: outcome.sourceTitle).showingComposer(…)`; FakeStore 3082 builds as Go's `projectCitation` does.
Check: T-1, T-2 pass.

**STEP-3 — One graph place**
Files: `PlaceRegistry.swift`, `WorkspacePresentationID.swift`, `WorkspaceDestinationHost.swift`. Skill: `add-workspace-place`.
Do: D-1, D-2; the host's `.sourceGraph` arm passes no Subject.
Check: T-3, T-4 pass.

**STEP-4 — The root shows a page**
Files: `EvidenceGraphView.swift`, `CitationComposerView.swift`.
Do: D-3, D-4. The composer page gets `sourceID`, `graphID` and the current location from the root.
Check: T-15 passes.

**STEP-5 — The opening Subject through the commit hook**
Files: `WorkspaceNavigation.swift`, `WorkspaceSession.swift`, `EvidenceGraphModel.swift`, `EvidenceGraphDocument.swift`.
Do: D-5, D-6, D-7.
Check: T-5, T-6 pass.

**STEP-6 — The composer follows its location**
Files: `CitationComposerModel.swift`, `CitationComposerContext.swift`, `CitationComposerView.swift`; delete `CitationComposerEntry.swift`.
Do: D-10, D-11, D-12; delete `followCitation`.
Check: T-7, T-8, T-9 pass; `rg 'CitationComposerEntry|followCitation' macos` finds nothing.

**STEP-7 — "Citations"**
Files: `WorkspaceLocationLabels.swift`, `WorkspaceToolbar.swift`, `L10n.swift`, `Localizable.xcstrings`. Skill: `add-localized-string`.
Do: D-9 (labels), D-13; the graph crumb's action off the canvas is `goTo(location.showingCards())`.
Check: T-10 passes.

**STEP-8 — Go**
Files: `core/database/deleteimpact/projectors.go`, `impact_test.go`, `core/workspacelocation/workspacelocation.go` and its tests, `api/proto/engine.proto` (comments).
Do: D-9 (Go half), D-14.
Check: `scripts/test.sh go ./core/database/deleteimpact ./core/workspacelocation` passes (T-11).

**STEP-9 — Docs**
Files: `.agents/skills/add-workspace-place/SKILL.md` (line 93, per **Rules this plan bends**), `.agents/skills/add-workspace-location/SKILL.md` (line 59: the transforms; §4: the opening intent through `applyGraphLocation`), `docs/macos-client-patterns.md` (lines 17, 26, 28, 94), `evidence-entry-on-cards.md` §6, `completed.md`, the map row, this plan, `design/` (brief to archive).
Do: per the Definition of done.
Check: `scripts/lint.sh` prints `lint: PASS`.

Commits: one per behavior. The subject is one full imperative sentence that says what changed for the researcher, ending in a period, like the rest of `git log` ("Restore list scroll after the sort is applied."). No WIP commits.

## 8. Tests

| ID | Layer | File · test | Case: input → expected | Covers |
| --- | --- | --- | --- | --- |
| T-1 | Swift | `WorkspaceNavigationTests.composerTransformsKeepTheGraph` *(new)* | Graph location (sourceTitle, Artifact A1, Subject S) → `showingComposer(CIT-1, A1)`: composer, CIT-1, no Subject, sourceTitle kept; `showingCards()`: graph, A1, no Citation or Subject | D-8, AC-2.4 |
| T-2 | Swift | `PersonDetailTests.aSourceOpensTheRecordsCitationInTheComposer` (rewritten) | Provenance Citation link → composer, the Citation, no Subject, sourceTitle the Source's, no title | D-8, D-9 |
| T-3 | Swift | `PlaceRegistryTests.composerIsAPageOfTheGraph` *(new)*, replacing `artifactOnlyComposerLocationIsTheComposer`, `unparsableComposerLocationsAreNotTheComposer` | Composer (Citation; Artifact only; neither) → `.sourceGraph`, `src#g`; graph on S → `src#g` | D-1, D-2 |
| T-4 | Swift | `PlaceRegistryTests.queryKeysMatchDesignTable` (updated) | Composer surface adds `sourceTypesList`, `metadataFieldsList` | D-1 |
| T-5 | Swift | `EvidenceGraphModelTests.openRequestSelectsAndCentresEachTime` (replaces `openingSubjectIsSelected`) | Request before prepare → applied after it; the same request twice → `focusRequest` +2; id not on the graph → nothing | D-7, AC-3.1, AC-3.2 |
| T-6 | Swift | `WorkspaceNavigationTests.onlyMovesRequestTheOpeningSubject` *(new)* | `go` to graph on S → `openRequest` +1; `go` to it again (coalesced) → +1; `followArtifact` on that entry → unchanged; Back to it → +1 | D-5, D-6, AC-3.2 |
| T-7 | Swift | `CitationComposerModelTests.followIsTheOnlyLoader` *(new)* | On CIT-1: `follow` CIT-2 → loaded, no `moveInPlace`; own location → no load; Artifact only → new Citation; missing Citation → `.loadFailed` | D-10 |
| T-8 | Swift | `CitationComposerModelTests.doneGoesToTheCardsKeepingTheEntry` *(new)* | Done from composer(CIT-1, sourceTitle T) → pushes cards with T, Artifact kept; Back → composer(CIT-1) | D-12, AC-1.3, AC-1.4 |
| T-9 | Swift | `CitationComposerModelTests.switchAndCreateWriteOnlyTheLocation` *(new)* | Citation menu to CIT-2 → one `replaceCurrent`, entry CIT-2; new Citation saved as CIT-9 → entry CIT-9, then cards pushed | D-11, D-12, AC-1.2, AC-1.6 |
| T-10 | Swift | `WorkspaceToolbarBreadcrumbTests.composerCrumbReadsCitations` *(new)*, replacing `citationComposerCrumbsNameSourceAndGraph`, `composerWithNoTitleReadsCitations`; `graphCrumbsFallBackWithoutNames`, `composerAndPromoteLabelsCarryTheSurface` updated | Composer → last crumb "Citations"; history row "Ross Township parish register · Default · Citations"; graph crumb → `showingCards()` | D-9, D-13, AC-2.1–2.3 |
| T-11 | Go | `impact_test.go` `TestLocationsNameTheirGraph` (rows 1155–1156); `workspacelocation` `Graph` test | With an Observation → SubjectID "", Title "", SourceTitle "Register", listed title "Leeds"; with none → the same location, listed title its ref; `Graph` with a blank Source title → SourceTitle the ref | D-9, D-14 |
| T-12 | Swift | `WorkspaceSessionTests.placedSnapshotKeepsOnlyCardsTheKeyHolds` (replaces `placedSnapshotTakesTheKeysCellElseTheReadOne`) | Rows s1, s2; key s1 (5,5), gone (9,9) → placed s1 at (5,5) only | D-15, AC-4.1 |
| T-13 | Swift | `EvidenceGraphSnapshotTests.contentHoldsUnplacedSubjects` (replaces the test at 184–195) | Rows s1, s2 → content has both | D-15 |
| T-14 | Swift | `WorkspaceSessionTests.graphIsReadOnceEveryKeyAnswers` *(new)* | Rows and fields set, positions unset → false; positions set or failed → true | D-16, AC-4.2 |
| T-15 | Swift (hosted) | `EvidenceGraphKeyRoutingHostedTests.composerTakesTheCardsPlace` *(new)* | Host `EvidenceGraphView(model:)`; go to composer → `workspace.destination.citationComposer` shown, no `GraphCanvasDocumentView`; go to cards → the document view again, `session.graphCamera` unchanged | D-3, AC-1.1, AC-1.3 |

Must stay green: everything `scripts/gate.sh` runs. Most likely to break: `EvidenceGraphModelTests`, `CitationComposerModelTests`, `WorkspaceNavigationTests`, `CatalogQueryRegistryTests`, `PromoteModelTests`.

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
8. (D-14) A delete sheet listing a Citation with no transcription still names its Subject.

## 11. Risks and stop conditions

| Risk | Mitigation |
| --- | --- |
| Removing the rows' cells hides a card whose cell has not been read | D-16; T-12, T-14 |
| An in-place rewrite reloads the composer or reselects a Subject | `follow` compares with what is open (T-7); `.inPlace` never requests (T-6) |
| S20-11 or S20-09Q change `PlaceRegistry`, `graphViews` or `EvidenceGraphView` first | Rebase; the map says whichever lands second rebases |

**Stop and report if:**

- `requestSelectArtifact` picks the new Artifact's Citation only after an async read, so D-11 cannot write it in one move.
- A reader of a graph or composer location's `title` turns up outside `WorkspaceLocationLabels` (D-9).
- A content reader in Edges breaks a test because it relied on placed-only Subjects.
- The board's frames and AC-2.1 or AC-2.3 disagree.

## 12. Open questions

None.

## 13. PR

**Title:** S19-28 — The composer becomes a page of the graph
**Body:** objective in one sentence; what shipped against each US; AC evidence; deviations from the plan; manual check; `Plan: docs/deployment-plan/spike-19/prs/S19-28-composer-page-of-graph.md`.
