# S19-35 — Observation links open the graph

**Status:** Landed in #1295 (2026-12-16)
**Spike / slice:** Spike 19 · Slice 4 — The Citation editor
**Map row:** [`../deployment-plan.md`](../deployment-plan.md#pr-map)
**Brief:** — (no chrome change: a tooltip's words change and no view looks different)
**Board:** —
**Depends on:** S19-16 (landed [#1291](https://github.com/Jake-Robins-Studios/provenencia/pull/1291))
**Blocks:** —
**Branch:** `s19-35-observation-links-open-graph`
**Version bump:** minor — three links open a different page, a change in what the app does ([`docs/versioning.md`](../../../versioning.md))
**Skills to load:** [`add-workspace-location`](../../../../.agents/skills/add-workspace-location/SKILL.md), [`add-ffi-handler`](../../../../.agents/skills/add-ffi-handler/SKILL.md), [`add-catalog-delete`](../../../../.agents/skills/add-catalog-delete/SKILL.md) (its projector section), [`add-localized-string`](../../../../.agents/skills/add-localized-string/SKILL.md), [`add-swift-test`](../../../../.agents/skills/add-swift-test/SKILL.md)
**Rules that bind:** `.cursor/rules/macos-client.mdc`, `.cursor/rules/swift-tests.mdc`, `.cursor/rules/go-tests.mdc`
**Context:** working rule "Links land on the graph or the composer, never on an Observation in the composer"; [links from elsewhere](../composer-in-graph.md#links-from-elsewhere); [S19-16](S19-16-observations-leave-composer.md) **Landed** note; S19-07's known deficiency CON-1 ([ship log](S19-07-new-edit-delete-citation.ship.md))
**Planned:** 2026-12-16 against `main` @ `598275d`
**Landed:** `main` was 0.87.1, so the bump is 0.87.1 to 0.88.0. No difference from the plan except that `PVDeleteImpactTests` is not a suite: the Delete impact tests ran as `PVDeleteImpactCopyTests`, `PVDeleteImpactRequestTests`, `DeleteImpactFlowTests` and `PVDeleteImpactCascadeCopyTests`. T-3's "own copy of the `listed` closure" is superseded: both location tests call one package-level `listedOne` helper.
**Review:** [`S19-35-observation-links-open-graph.review.md`](S19-35-observation-links-open-graph.review.md) — Fits with changes; Ready with changes (2 rounds)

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

Every link that names an Observation opens the Evidence graph with that Observation's Subject card selected and in view: the provenance sheet's Observation link (on a Person, Event or Place page and in the likeness viewer), an Event's or Place's gallery picture, and an Observation row in a Delete impact sheet. Since S19-16 these links open the composer on the Observation's Citation, a page that no longer shows Observations. The location fields that only Observation links and the removed composer entries carried leave Swift, Go and the proto.

**Why now.** S19-16 removed the composer's Observations; the links still point at it. CON-1 (a Delete Citation… sheet in the composer linking to an Observation that the composer does not show) closes here.

**What stays.** Citation links (the provenance sheet's Citation link, a Delete impact Citation row) open the composer on the Citation, unchanged (S19-28 moves the composer under the graph). The Source link. The graph's own handling of an opening Subject (`EvidenceGraphModel.takeOpeningSubject`). The Observation link's label ("Observation OBS-…").

## 2. User stories

**US-1.** As a researcher, when I follow an Observation's link from a conclusion page, I land on the graph with that Subject's card selected, so I see the Observation where it is entered.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-1.1 | A Person page, Name row's provenance sheet, a record from "Register" on graph "Jones", Subject "Ann Jones" → its Observation link | The Jones graph shows, the Ann Jones card selected and centred |
| AC-1.2 | The same record → its Citation link | The composer on that Citation, as today |
| AC-1.3 | A Person's likeness viewer → its Observation link | The same as AC-1.1 for the likeness's Subject |
| AC-1.4 | An Event page's picture tile → click | The graph of the picture's Subject, its card selected |
| AC-1.5 | Hover an Event's or Place's picture tile | The tooltip reads "Open in Evidence graph"; VoiceOver reads the same hint |

**US-2.** As a researcher, when a Delete impact sheet lists an Observation, its row opens the graph with the Observation's Subject card selected.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-2.1 | The Citations control → right-click a Citation with Observations → Delete Citation… → click the row "Toponym: Leeds" | The sheet closes; the graph shows with the "Leeds" card selected |
| AC-2.2 | In the composer on that Citation → Delete Citation… → click the same row | The graph shows with the "Leeds" card selected (CON-1) |
| AC-2.3 | The row of an Observation deleted between the probe and the projection (Go gone-row branch) | The row's location is a graph surface with no graph and no Subject, `Ref` the Observation's ref, which the app opens as the Sources list, as a gone row does today |

**US-3.** As a contributor, the workspace location carries no field nothing reads.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-3.1 | The three `rg` commands in STEP-3's Check | No output from any |
| AC-3.2 | A history file entry `{"section":"sources","sourceId":"s","graphId":"g","citationId":"c","artifactId":"a","observationId":"o","sourceSurface":"citationComposer"}` | Decodes as the composer on Citation `c`; re-encoding writes no `observationId` |

## 3. Scope

| In | Covered by |
| --- | --- |
| Provenance sheet Observation link → graph with the Subject selected | STEP-2, AC-1.1, AC-1.3 |
| Gallery picture tile → graph with the Subject selected; tooltip "Open in Evidence graph" (user, 2026-12-16) | STEP-2, STEP-4, AC-1.4, AC-1.5 |
| Go `projectObservation` → graph location through `projectSubject`, gone row included | STEP-1, AC-2.1 – AC-2.3 |
| `FakeStore` Subject and Observation impact rows share one graph location builder; the `PVDeleteImpact` preview builds a graph location | STEP-2 |
| The location fields nothing reads go, in Swift, Go and the proto (Deletes) | STEP-3, AC-3.1, AC-3.2 |

| Out | Home |
| --- | --- |
| Citation links and the composer as a page of the graph | S19-28 |
| The Sources graph form's "Open in citation composer" link | S19-31Q |
| Selecting the Observation's Citation in the Citations control on arrival | not planned — the working rule names the card alone |
| A link to a graph location equal to the current entry reselecting its Subject (see Edges) | S19-28 (the mounted graph applies the opening Subject on each location change) |
| A Source ref on `ReconcilerOutcome` | not planned — the ref is a jump-menu cache (D-1) |

## 4. Current state

| Area | Where | Today |
| --- | --- | --- |
| Location type | `macos/App/Features/Workspace/WorkspaceLocation.swift` `WorkspaceLocation.observationId`, `CodingKeys`, `init`, `init(from:)`, `encode(to:)`, `==` | Carries and compares an Observation id nothing reads since S19-16 |
| Builders | same file, `composer(for:focusingObservation:)`, `citationComposer(…observationId:…)`, `provenance(_:_:)` | `.observation` builds a composer location with the Observation in focus |
| Transform | same file, `followingCitation(_:)` | Clears `observationId` on a Citation change |
| Graph builder | `macos/App/Features/Sources/SourcesListNavigation.swift` `canvasLocation(sourceId:sourceRef:sourceTitle:graphId:subjectId:)` | The graph-on-a-Subject builder; no overload for a reconciler outcome |
| Gallery tile | `macos/App/Features/Conclusions/ConclusionDetailGallery.swift` `ConclusionDetailPicture.location` | `.composer(for: outcome)`; Event and Place tiles open it (`ConclusionGallerySection.tileView`); a Person tile opens the likeness viewer, whose links go through `provenance(_:_:)` |
| Tooltip | `macos/App/Platform/L10n.swift` `L10n.Conclusions.pictureOpenTip` (`conclusions.picture.open`), `macos/App/Resources/Localizable.xcstrings` | "Open citation" |
| Proto mapping | `macos/App/Platform/GoStore.swift` `mapWorkspaceLocationToProto`, `mapWorkspaceLocationFromProto` | Map `observationId` |
| Fake | `macos/App/Platform/FakeStore.swift` `observationImpactGroup(via:observations:)`; the `subjects.source_id` group in `deleteImpact` | Observation rows are `citationComposer(…observationId:)`; Subject rows are `.evidenceGraph(…ref: subject.ref, title: subject.label)`, the Subject's ref on a graph location |
| Preview | `macos/App/DesignSystem/Recipes/DeleteImpact/PVDeleteImpact.swift` `PVDeleteImpactPreviewData.loc(_:)` | A composer location naming an Observation |
| Composer comment | `macos/App/Features/CitationComposer/CitationComposerModel.swift` `selectedArtifactID` setter | Comment names `observationId` |
| Go projector | `core/database/deleteimpact/projectors.go` `projectObservation` | Composer location with Subject, Citation, Observation; gone row a composer surface |
| Go projector | same file, `projectSubject` | Graph location (`workspacelocation.Graph`) with `SubjectID`; gone row a graph surface with `SubjectID` and `Ref`. Already what an Observation row needs |
| Go location | `core/workspacelocation/workspacelocation.go` `Location` | `ObservationID`, `ConnectFromSubjectID`, `ConnectToSubjectID`, `ConnectBridgeTypeKey` nothing sets but `projectObservation` |
| FFI mapping | `api/ffi/handlers/search_catalog.go` `locationFromProto`, `locationToProto` | Map the four fields |
| Proto | `api/proto/engine.proto` `message WorkspaceLocation` | Fields 10, 12, 13, 14 |
| Tests | `core/database/deleteimpact/impact_test.go` `TestLocationsNameTheirGraph` (row "Observation"), `TestImpactCitationAndSubject` ("citation with observations") | Expect `citationComposer` and an Observation id |
| Tests | `macos/ProvenenciaTests/ProvenanceSheetTests.swift` `linksReachTheirPlaces`; `PersonDetailTests.swift` `likenessesBecomeTilesEarliestFirst`; `WorkspaceNavigationTests.swift` `followCitationWritesOnlyItsOwnEntry`, `followingCitationIsOneTransform`, `everyFieldIsEncoded`, `goToCitationComposerRestoresObservationId`; `CitationComposerModelTests.swift` `entryKeepsTheCitationOnly`, `editAndNewShareOneIdentity`, `saveReturnsToTheGraphFromEveryEntry`, `selectingAnArtifactRewritesTheLocationInPlace`, `switchingArtifactsAwayFromAnEditedCitationClearsItsIds` | Build or expect `observationId` |

**Precedent.** Removed proto fields are reserved by number and name, as `CopySourceRequest`'s `reserved 6, 7, 10; reserved "copy_description", …` in `api/proto/engine.proto`. A graph-on-a-Subject location from read fields: `PersonSourcesContent` calling `SourcesListNavigation.canvasLocation(sourceId:…subjectId:)`.

## 5. Decisions

| ID | Decision | Why | Rejected |
| --- | --- | --- | --- |
| D-1 | Swift Observation links build `SourcesListNavigation.canvasLocation(for outcome:)` *(new)*, which calls `canvasLocation(sourceId:sourceRef:sourceTitle:graphId:subjectId:)` with `sourceRef: ""`; the enum's doc comment adds "and graph-on-a-Subject locations for links from elsewhere" | Working rule names this builder; the outcome carries no Source ref and `ref` is not identity | A builder on `WorkspaceLocation` — a second graph-on-a-Subject builder |
| D-2 | `projectObservation` calls `projectSubject(tx, subjectID, ref)` (the Observation's ref) and keeps its location, dropping its title; `projectSubject` is unchanged | Working rule: one graph-on-a-Subject builder; its gone branch is unreachable from a live Observation | A new helper both call — a forwarding wrapper |
| D-3 | `projectObservation` reads the property label, the value and `o.subject_id` only (its joins to `citations`, `artifacts`, `sources` and `subjects sub` go); its listed title stays "Property: value"; the location's `Ref` and `Title` name the Source, as every graph location's do | `workspacelocation.Graph`'s rule | The Subject's ref and label on a graph location |
| D-4 | `projectObservation`'s gone row is `Location{Section: Sources, SourceSurface: SurfaceGraph, Ref: ref}`, `projectSubject`'s gone shape without a Subject; `projectListed` fills its `Title` | No Subject is known for a gone Observation; with no graph the app opens the Sources list, as today | Keeping the composer surface |
| D-5 | Proto fields 10, 12, 13, 14 are removed and reserved by number and name | Precedent `CopySourceRequest`; a number is never reused | Leaving them unused |
| D-6 | `observationId` goes whole (Deletes); an old history entry's key is ignored by the decoder, as S19-16's connect keys are (`EvidenceGraphSnapshotTests.legacyConnectKeysDecodeAndAreIgnored`) | No legacy decode is written | Dropping the entry as unreadable — needs code that detects the old key |
| D-7 | `composer(for:)` keeps its name and serves the Citation link only; `provenance`'s `.citation` calls `composer(for: outcome)` | Map scope | Renaming it — churn in S19-28's file |
| D-8 | `pictureOpenTip` keeps its key; its value and comment change | Same button, same slot; the key names the action's place, not its words | A new key |
| D-9 | `FakeStore` gains a private `subjectGraphLocation(sourceID:subjectID:)` *(new)* returning `SourcesListNavigation.canvasLocation(sourceId:, sourceRef: "", sourceTitle: "", graphId: graphOfSubject(subjectID) ?? "", subjectId:)`; the Subject group and `observationImpactGroup` both call it | Mirrors Go's one builder; ref and title are not identity and no test reads them on these rows | Two shapes side by side |
| D-10 | `PVDeleteImpactPreviewData.loc(_:)` becomes `static let location = WorkspaceLocation.evidenceGraph(sourceId: "preview-source", graphId: "preview-graph")` | Its parameter named a removed field | — |

**Rules this plan bends.** Working rule "Every move between the cards and the composer is a history entry" said an old entry naming a removed field drops the history; D-6 and S19-16 ignore the key → the user chose ignoring it (2026-12-16) → the rule was reworded in this plan's own PR, so no Step changes it.

## 6. Design

### Codebase fit

| New *(this PR adds)* | Kind | Closest existing | Why not reuse or extend it |
| --- | --- | --- | --- |
| `SourcesListNavigation.canvasLocation(for outcome: CatalogReconcilerOutcome) -> WorkspaceLocation` *(new)* | func | `SourcesListNavigation.canvasLocation(for:graph:)` | It is that builder's overload, as `canvasLocation(for:graph:)` is; searched `evidenceGraph(` and `canvasLocation` |
| `FakeStore.subjectGraphLocation(sourceID:subjectID:)` *(new, private)* | func | `FakeStore.graphOfSubject` | Adds the Source and builder; searched `evidenceGraph(` in `FakeStore.swift` |
| `TestGoneRowsNameNoGraph` *(new)* | test | `TestLocationsNameTheirGraph` | That table asserts a live Source on every row; it reuses its setup |
| `anOldComposerEntryNamingAnObservationDecodes` *(new)* | test | `WorkspaceNavigationTests` decode tests (`decoded(_:)`) | Pins D-6 |

**Builds on.** `workspacelocation.Graph`; `SourcesListNavigation.canvasLocation`; `EvidenceGraphModel.takeOpeningSubject` (selects and centres the opening Subject, a bridge included; an absent id selects nothing); the `.sourceGraph` Spec's `viewIdentity`, which remounts on a new `subjectId`.
**Deletes.** `WorkspaceLocation.observationId`: property, coding key, initializer parameter, decode, encode and equality; `citationComposer(…observationId:)`'s parameter; `composer(for:)`'s `focusingObservation`; the clear in `followingCitation`; `GoStore`'s two mappings; `PVDeleteImpactPreviewData.loc(_:)`; Go `Location.ObservationID`, `ConnectFromSubjectID`, `ConnectToSubjectID`, `ConnectBridgeTypeKey` and their four lines in each of `locationFromProto` and `locationToProto`; proto fields 10, 12, 13, 14 and their generated code; `WorkspaceNavigationTests.goToCitationComposerRestoresObservationId`.
**Next adds.** S19-28 replaces `composer(for:)` with its composer transform; the Observation links already go through the graph builder it keeps.

### Reach

| New path or state | Destination | Checked: resets on the new id · handles a missing referent · shows the state |
| --- | --- | --- |
| Person / Event / Place page → graph with a Subject | `.sourceGraph` place, `EvidenceGraphView` | `viewIdentity` is `source#graph#subject`: a new Subject remounts · an id the graph does not hold selects nothing (`takeOpeningSubject`) · a deleted graph shows Spike 20's gone notice |
| Composer → graph (CON-1) | the same | Another presentation, so the graph mounts fresh |
| An outcome with an empty `graphID` | Source page (`normalizedSurface`) | A graph surface without a graph is the Source page, as today |

### Scale

At the map's Scale (a 110-Subject graph): a Delete impact group lists at most 20 rows; each Observation row now runs two primary-key lookups (its own row, then `subjectGraph`) where it ran one join. No write, cache key or list changes.

### Edges

- **Assumptions.** `observations.subject_id` is a non-null foreign key, so a live Observation always has a Subject for `projectSubject`; T-1 holds it.
- **Neighbors.** A Subject row (unchanged, T-1 row "Subject"); a Citation row (unchanged composer surface, T-1 rows "Citation with an Observation" and "Citation with no Observation"); an Observation on a bridge Subject (opens the graph with the bridge selected: `EvidenceGraphPlacedBridge.id` is its Subject's id, `takeOpeningSubject`'s bridge branch).
- **Removed inputs.** A gone Observation row (D-4, T-3); a gone Subject row (unchanged, T-3).
- **Coalesce.** A link whose location equals the current entry (on graph G opened on Subject S, an Observation row of S) coalesces in `WorkspaceNavigation.go(to:)` and reselects nothing, as a Subject row does today (Out → S19-28).
- **Old history.** Two adjacent restored entries that differed only in `observationId` now compare equal; Back steps through both. Accepted: no legacy decode (D-6).
- **Real data, untrusted size.** None — no table-driven rule; the listed rows are already capped at 20.

### Schema

None — no catalog change.

### Go core

| Package | Change |
| --- | --- |
| `core/database/deleteimpact` | `projectObservation` per D-2, D-3, D-4 |
| `core/workspacelocation` | The four fields leave `Location` |

### FFI

`api/proto/engine.proto` `WorkspaceLocation`: remove fields 10, 12, 13, 14; add `reserved 10, 12, 13, 14;` and `reserved "observation_id", "connect_from_subject_id", "connect_to_subject_id", "connect_bridge_type_key";`. Regenerate with `./scripts/generate-proto.sh`. `api/ffi/handlers/search_catalog.go` drops the four mappings. No method changes.

### macOS

| Building block | Component | Home | Notes |
| --- | --- | --- | --- |
| Observation link | `PVProvenanceRecordRow` (unchanged) | `WorkspaceLocation.provenance(_:_:)` | `.observation` → `SourcesListNavigation.canvasLocation(for: record.outcome)` |
| Gallery tile | `ConclusionGallerySection` (unchanged) | `ConclusionDetailPicture.location` | → `SourcesListNavigation.canvasLocation(for: outcome)`; doc comment says the graph |

States: none new. Accessibility: the tile's hint reads the new tooltip (`ConclusionGallerySection` uses `gallery.openTip` for both). Where the check runs: STEP-2 to STEP-4 need `protoc` with its Go and Swift plugins and Xcode, so they run on the macOS machine, as every Swift PR does; Go checks run anywhere.

### Strings

`L10n.Conclusions.pictureOpenTip` (`conclusions.picture.open`): "Open citation" → "Open in Evidence graph" (user, 2026-12-16); comment "Spoken hint of a picture tile's image button in an Event's or Place's gallery, and its tooltip; the button opens the Evidence graph with the picture's Subject selected". Same in `Localizable.xcstrings`. No other copy names the composer as an Observation's destination (`rg -i 'open citation' macos/App/Resources/Localizable.xcstrings` finds only this key; recheck in STEP-4).

## 7. Steps

**STEP-1 — Go: an Observation row opens its Subject's graph**
Files: `core/database/deleteimpact/projectors.go`, `impact_test.go`. Skill: `add-catalog-delete`.
Do: rewrite `projectObservation` (D-2, D-3, D-4). Update T-1 (and the comment above its table: "A graph location names the Source in Ref and Title, as the app's do; a composer location (a Citation's) names its scope Subject and carries the Source's title"), T-2; add T-3.
Check: `scripts/test.sh go ./core/database/deleteimpact` passes.
Commit: "Open an Observation's delete-impact row on its Subject's graph."

**STEP-2 — Swift: the links open the graph**
Files: `SourcesListNavigation.swift`, `WorkspaceLocation.swift` (`provenance(_:_:)` and its doc: "the Source page, the Citation in the composer, or the graph with the Observation's Subject selected"), `ConclusionDetailGallery.swift` (`ConclusionDetailPicture.location` and its doc), `FakeStore.swift`, `PVDeleteImpact.swift`; tests T-4, T-5. Skills: `add-workspace-location`, `add-swift-test`.
Do: D-1, D-9, D-10 (`PVDeleteImpactPreviewData.listed` reads `location`). `provenance`'s `.citation` keeps `composer(for: outcome, focusingObservation: false)` until STEP-3; D-9's Observation caller passes `observation.subjectID` and `owner?.sourceID ?? ""`. Before committing, `rg -n 'location\.(ref|title)' macos/ProvenenciaTests` lists no Delete impact test (today: `SourcesListNavigationTests`, `SourceTypesModelTests`, `WorkspaceNavigationTests` only).
Check: `scripts/test.sh swift -only-testing:ProvenenciaTests/ProvenanceSheetTests -only-testing:ProvenenciaTests/PersonDetailTests -only-testing:ProvenenciaTests/PVDeleteImpactTests` passes.
Commit: "Open an Observation's link on the graph with its Subject selected."

**STEP-3 — Go, proto and Swift: the unread location fields go**
Files: `core/workspacelocation/workspacelocation.go`, `api/proto/engine.proto`, `api/ffi/handlers/search_catalog.go`, the generated `api/proto/engine/engine.pb.go` and `macos/App/Platform/Generated/engine.pb.swift` (`./scripts/generate-proto.sh`; never hand-edited), `WorkspaceLocation.swift` (D-7; `composer(for:)`'s doc: "The citation composer on the Citation of a reconciler record. Back returns to the page that opened it."; `followingCitation`'s doc: "a changed one replaces the Citation"), `GoStore.swift`, `CitationComposerModel.swift` (comment: "clears the location's `citationId`"); tests T-6, T-7. Skills: `add-ffi-handler`, `add-workspace-location`.
Do: everything in **Deletes** but `loc(_:)` (STEP-2), with D-5, D-6. One commit: removing a proto field breaks `GoStore` until the Swift half lands.
Check: `scripts/test.sh go ./core/... ./api/...` and `scripts/test.sh swift -only-testing:ProvenenciaTests/WorkspaceNavigationTests -only-testing:ProvenenciaTests/CitationComposerModelTests -only-testing:ProvenenciaTests/SearchCatalogStoreTests` pass, and these print nothing:
`rg -n 'observationId|focusingObservation' macos/App --glob '!**/Generated/**'`
`rg -n 'ObservationID|ConnectFromSubjectID|ConnectToSubjectID|ConnectBridgeTypeKey' core/workspacelocation api/ffi/handlers/search_catalog.go`
`rg -n 'connect_from_subject_id|connect_to_subject_id|connect_bridge_type_key|observation_id = 10' api/proto/engine.proto` (the `reserved` names line is the only allowed hit: check it by eye)
Commit: "Drop the workspace location's Observation and Connect fields."

**STEP-4 — The gallery tooltip**
Files: `L10n.swift`, `Localizable.xcstrings`. Skill: `add-localized-string`.
Do: per Strings.
Check: `rg -n '"Open in Evidence graph"' macos/App/Resources/Localizable.xcstrings` prints one line; `rg -n 'Open citation' macos/App` prints nothing; `scripts/lint.sh` prints `lint: PASS`.

**STEP-5 — Docs and version**
Files: `VERSION`, `core/version.go`, `MARKETING_VERSION`; `docs/deployment-plan/spike-19/deployment-plan.md` (map row), `docs/deployment-plan/spike-19/completed.md`, this plan. `MARKETING_VERSION` is in `macos/Provenencia.xcodeproj/project.pbxproj` (Debug and Release); the next minor is read from `VERSION` on `main`.
Do: per the Definition of done.
Check: `python3 scripts/check-plan-docs.py docs/deployment-plan/spike-19/prs/S19-35-observation-links-open-graph.md` reports no errors.

Commits: one per behavior, subjects as named in each step, each one full imperative sentence ending in a period. No WIP commits.

## 8. Tests

| ID | Layer | File · test | Case: input → expected | Covers |
| --- | --- | --- | --- | --- |
| T-1 | Go | `core/database/deleteimpact/impact_test.go` `TestLocationsNameTheirGraph` | Row "Observation" becomes `{"Observation", KindObservation, cited.Observations[0].ID, cited.Observations[0].Ref, "graph", jones.ID, subject.ID, "Toponym: Leeds", src.Ref, "Register"}`; other rows unchanged | AC-2.1, D-2, D-3 |
| T-2 | Go | same, `TestImpactCitationAndSubject` "citation with observations" | The row's location: surface `graph`, Source `src`, `SubjectID == idString(place.ID)`, `GraphID != ""`, `CitationID == ""` (replaces the `ObservationID == ""` check) | AC-2.1 |
| T-3 | Go | same, `TestGoneRowsNameNoGraph` *(new)*: `TestLocationsNameTheirGraph`'s `testCatalog`, `db.Begin` and `listed` closure, with its own copy of the `listed` closure, table over `id[:]` of a `uuid.NewV7()` no row holds | Subject, ref "SUB-GONE" → listed title "SUB-GONE"; location surface `graph`, `SubjectID` the id, `GraphID` "", `Ref` and `Title` "SUB-GONE". Observation, ref "OBS-GONE" → listed title "OBS-GONE"; location surface `graph`, `SubjectID` "", `GraphID` "", `Ref` and `Title` "OBS-GONE" | AC-2.3, D-4 |
| T-4 | Swift | `macos/ProvenenciaTests/ProvenanceSheetTests.swift` `linksReachTheirPlaces` | `.observation` → `== SourcesListNavigation.canvasLocation(sourceId: "S1", sourceRef: "", sourceTitle: "Family Bible", graphId: "g-bible", subjectId: "sub-bible")`, surface `.graph`; `.citation` → surface `.citationComposer`, `citationId == "cit-bible"` | AC-1.1, AC-1.2, AC-1.3, D-1 |
| T-5 | Swift | `PersonDetailTests.swift` `likenessesBecomeTilesEarliestFirst` | First tile's location → surface `.graph`, `subjectId == "sub-a"`, `graphId == "g-a"`, `citationId == nil` | AC-1.4 |
| T-6 | Swift | `WorkspaceNavigationTests.swift` `anOldComposerEntryNamingAnObservationDecodes` *(new)* | AC-3.2's JSON through `decoded(_:)` → `== .citationComposer(sourceId: "s", graphId: "g", citationId: "c", artifactId: "a")`; `JSONEncoder().encode` then `JSONSerialization.jsonObject` as `[String: Any]` has no `"observationId"` key | AC-3.2, D-6 |
| T-7 | Swift | `WorkspaceNavigationTests` `everyFieldIsEncoded`, `followCitationWritesOnlyItsOwnEntry`, `followingCitationIsOneTransform`; `CitationComposerModelTests` `entryKeepsTheCitationOnly`, `editAndNewShareOneIdentity`, `saveReturnsToTheGraphFromEveryEntry`, `selectingAnArtifactRewritesTheLocationInPlace`, `switchingArtifactsAwayFromAnEditedCitationClearsItsIds` | Drop each `observationId:` argument and each `observationId` expectation; the Citation, Artifact and entry-count expectations stay as they are. At `CitationComposerModelTests.swift` lines 390 and 476 the comments read "A provenance Citation link: Subject and Citation." and "A provenance Citation link opens the Citation and saves back the same way." `goToCitationComposerRestoresObservationId` is deleted | AC-3.1 |

Must stay green: everything `scripts/gate.sh` runs. Most likely to break: `PVDeleteImpactTests` (reads the preview rows' locations), `SearchCatalogStoreTests` (proto mapping), `api/ffi/swift_vocabulary_test.go`.

## 9. Definition of done

```
- [ ] Every AC in §2 is true: test name or manual check line for each
- [ ] Every T-# in §8 exists and passes
- [ ] scripts/lint.sh prints lint: PASS before the implementer reports; the orchestrator's gate.sh --no-perf run, beside review, prints gate: PASS (no perf) (gofmt, go vet, go test, go-verify, Xcode tests with no Swift warning, catalog and plan-doc checks); the orchestrator's one full run on the head merged with main prints gate: PASS (perf.sh runs `go-perf` and `swift-perf` by what the branch changes (`scripts/perf.sh --help`))
- [ ] No Out line was implemented; no code outside §4 / §6 was refactored
- [ ] New user-facing copy is in L10n + Localizable.xcstrings; no stale strings left
- [ ] Sweep: each renamed or deleted name `rg`'d by its old, qualified name across `.agents/`, `.cursor/rules/`, `docs/*.md` and `L10n.swift` with no hit left (`observationId`, `focusingObservation`, `ConnectFromSubjectID`, `connect_bridge_type_key`); `scripts/check-guidance-names.py` passes (lint.sh runs it)
- [ ] Every row of **Rules this plan bends** has the user's answer, and its rule is updated
- [ ] Version bump as the header says (VERSION, core/version.go, MARKETING_VERSION together): the next minor over main
- [ ] This plan: Status → Landed in #N (date); a Landed note lists every difference from the plan
- [ ] deployment-plan.md: map row status; completed.md: one short paragraph of what shipped
- [ ] PR description: what shipped, AC evidence, deviations, manual check
```

## 10. Manual check

Use a project with a Source "Register", graph "Jones", a Place Subject "Leeds" with a Toponym Observation on a Citation, and a Person whose Name, likeness and an Event's picture come from that graph.

1. Person page → Name row → provenance sheet → Observation link: the Jones graph, the Subject's card selected and centred. Back: the Person page. Citation link: the composer on the Citation (AC-1.1, AC-1.2).
2. Person page → likeness tile → viewer → Observation link: the same (AC-1.3).
3. Event page → hover a picture tile: "Open in Evidence graph"; click: the graph with the picture's Subject selected (AC-1.4, AC-1.5).
4. Jones graph → Citations control → right-click the Citation → Delete Citation… → click "Toponym: Leeds": the graph with "Leeds" selected (AC-2.1).
5. The Citation's Edit → in the composer, Delete Citation… → click "Toponym: Leeds": the graph with "Leeds" selected; the composer does not stay (AC-2.2, CON-1).
6. Repeat 1 and 4 at Regular and at Wide.

## 11. Risks and stop conditions

| Risk | Mitigation |
| --- | --- |
| A Swift reader of `observationId` outside §4 | AC-3.1's `rg` before STEP-3's commit |
| S19-28 lands first and changes `WorkspaceLocation.swift` | Rebase; the map says whichever lands second rebases |
| S20-31 lands first and changes `ConclusionDetailGallery.swift` | Rebase; only `ConclusionDetailPicture.location` changes here |

**Stop and report if:**

- `projectObservation` or `projectSubject` no longer matches §4 (S19-28 or a Spike 20 PR changed it).
- A reader of `Location.ObservationID` or the connect fields exists outside `projectors.go` and `search_catalog.go`.
- `EvidenceGraphModel.takeOpeningSubject` does not select the card for a Subject id from a link (AC-1.1 fails with the location built as D-1 says).
- The `.sourceGraph` Spec's `viewIdentity` no longer includes `subjectId`.

## 12. Open questions

None.

## 13. PR

**Title:** S19-35 — Observation links open the graph
**Body:** objective in one sentence; what shipped against each US; AC evidence; deviations from the plan; manual check; `Plan: docs/deployment-plan/spike-19/prs/S19-35-observation-links-open-graph.md`.
