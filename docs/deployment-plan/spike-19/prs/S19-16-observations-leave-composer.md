# S19-16 — Observations leave the composer

**Status:** Landed in #1291 (2026-12-16)
**Spike / slice:** Spike 19 · Slice 4 — The Citation editor
**Map row:** [`../deployment-plan.md`](../deployment-plan.md#pr-map)
**Brief:** [S19-D8](../design/archive/S19-D8-composer-without-observations.md), board agreed 2026-12-16
**Board:** The composer's board, https://claude.ai/artifact/3GSFQZjqdQjL8v2rpgMiDc, file `Citation Composer`, section "S19-D8 · The composer without Observations", frames `co1a` (Regular, CIT-7K2QM open), `co1b` (Wide), `co2` (Regular, new Citation: no Delete) and `co3` (Regular, the Citation menu with each Citation's count). The implementer opens the link. The viewer sits beside the 440 pt Citation column at both widths; Done is the pinned Citation header's action; the metadata sheet and viewer frames below are carried over unchanged
**Depends on:** S19-09 ([#1242](https://github.com/Jake-Robins-Studios/provenencia/pull/1242)), S19-10 ([#1246](https://github.com/Jake-Robins-Studios/provenencia/pull/1246)), S19-11 ([#1252](https://github.com/Jake-Robins-Studios/provenencia/pull/1252)), S19-12 ([#1263](https://github.com/Jake-Robins-Studios/provenencia/pull/1263)), S19-13 ([#1268](https://github.com/Jake-Robins-Studios/provenencia/pull/1268)), S19-15 ([#1282](https://github.com/Jake-Robins-Studios/provenencia/pull/1282)), all landed; S19-D8 (board agreed 2026-12-16)
**Blocks:** S19-35, S19-30
**Branch:** `s19-16-observations-leave-composer`
**Version bump:** minor — the composer stops entering Observations and every Save returns to the graph, a change in what the app does ([`docs/versioning.md`](../../../versioning.md))
**Skills to load:** [`add-ui-component`](../../../../.agents/skills/add-ui-component/SKILL.md), [`add-localized-string`](../../../../.agents/skills/add-localized-string/SKILL.md), [`add-swift-test`](../../../../.agents/skills/add-swift-test/SKILL.md), [`add-workspace-location`](../../../../.agents/skills/add-workspace-location/SKILL.md), [`add-seeded-vocabulary`](../../../../.agents/skills/add-seeded-vocabulary/SKILL.md) (its Swift-step paragraph)
**Rules that bind:** `.cursor/rules/macos-client.mdc`, `.cursor/rules/swift-tests.mdc`, `.cursor/rules/design-system-layers.mdc`, `.cursor/rules/go-tests.mdc`
**Context:** [feature §1](../evidence-entry-on-cards.md#1-split-the-composers-two-jobs), [§6](../evidence-entry-on-cards.md#6-the-citation-editor); [links](../composer-in-graph.md#links-from-elsewhere); working rules "Observations are entered on the cards; the composer edits only the Citation", "One Observation entry model, not a copy", "Every move … is a history entry"; [S19-12](S19-12-picture-sheet.md) and [S19-32](S19-32-picture-drawing-model.md) **Landed** notes
**Planned:** 2026-12-16 against `main` @ `18b01fc`
**Landed:** `main` was 0.86.2, so the bump is 0.86.2 to 0.87.0. Differences from the plan: a card Edit whose Properties list failed to load posts a danger toast titled "Can't edit this row" with the graph's own load-error message (`EvidenceGraphModel.fieldsError`, key `evidenceGraph.editUnavailableTitle`; a user call on D-6, 2026-12-16; an Edit on a Property the loaded list does not know stays silent); the leave dialog names a running transcription (`unsavedSummary(citationDirty:transcribing:)`, key `citationComposer.unsavedTranscribingPart`); `L10n.BridgeKindCopy`, `BridgeKindDescriptor.copy` and the 15 `L10n.CitationComposer` keys they alone read (`bridgeKind*` but `bridgeKindOther`, `pair*`, `termPlaceholder*`) are deleted with their catalog entries (review round 1); `EvidenceGraphPlacement.maxCell(on:)` stays with test readers only, as the plan says; the composer's remaining locations that named only a Subject now match no place, so `PlaceRegistryTests`, `WorkspaceDestinationHostTests` and `WorkspaceNavigationTests` build their composer locations with an Artifact, and `PlaceRegistryTests.queryKeysMatchDesignTable` lists the Artifact's `citationsByArtifact` key the composer's place warms; `EvidenceGraphModelTests` gained a private `seedSharedCitationRows` helper for T-4; 131 `L10n.CitationComposer` members and their catalog keys were removed (the plan's step 8 rule, computed to a fixpoint), including the five `depictionCaption*` keys, and `SourcePageModelTests` and `L10nPluralTests` lost their reads of `observationsCount` and `pairPickBoth`.
**Review:** [`S19-16-observations-leave-composer.review.md`](S19-16-observations-leave-composer.review.md) — Fits with changes; Ready with changes (2 rounds)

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

The Citation composer stops entering Observations. Its Observations column, the New observation and Edit observation dialogs, the Add term and New subject dialogs and picture drawing go; the viewer takes the column's room, the stacked Regular layout goes (the viewer sits beside the Citation column at every width) and Done moves (S19-D8; user, 2026-12-16). The composer opens on a Citation or a new Citation only, and every Save returns to the graph with the Citation selected (user, 2026-12-16).

**Why now.** Slice 3 moved every Observation task onto the cards: Add property (S19-08), negatives (S19-09), Edit (S19-10), value sheets (S19-11), pictures (S19-12), Delete (S19-13), Move (S19-14) and Connect (S19-15). Two paths to the same write are one too many, and S19-30 and S19-28 rebuild the composer on the smaller model.

**What stays.** The viewer and its strip; the pickers; label, metadata and Edit metadata; transcription, Auto Transcribe and Paste from selection; description; Delete and Save citation; the no-Artifact and load-failed pages; the composer's own leave guard (S19-30 replaces it); its `PlaceRegistry` Spec (S19-28). Observation links keep opening the composer, now on the Citation alone, until S19-35 points them at the graph.

## 2. User stories

**US-1.** As a researcher, when I open a Citation in the composer, I see its Artifact and its fields and nothing for Observations, so the page has one job.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-1.1 | CIT-7K2QM with 3 Observations opened from the Citations control's Edit | The page shows the viewer and the Citation column at both widths; no Observations column, Add observation, New observation or Edit observation |
| AC-1.2 | The same at Regular and at Wide | Done shows in the pinned Citation header without scrolling (CO-4) |
| AC-1.4 | An Artifact with CIT-4PX7D (page 3, made second) and CIT-9AB1C (page 1, made first) | The Citation picker lists CIT-9AB1C first; switching to that Artifact opens the Citation last selected on it, else CIT-9AB1C |
| AC-1.3 | Any region tool on the strip | It draws the Citation's region; no drawing band ever shows |

**US-2.** As a researcher, when I save a Citation, I return to the graph with it selected, however I opened the composer.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-2.1 | A Person page's provenance Citation link → composer → change the label → Save citation | Toast "Saved CIT-…"; the graph shows with that Citation selected; Back reopens the composer on it |
| AC-2.2 | The Citations control's New Citation → type a transcription → Save citation | The same, on the new Citation |
| AC-2.3 | Save citation fails (store error) | The error shows; the composer stays |
| AC-2.4 | Save citation while Auto Transcribe runs | The Citation saves; the composer stays, with no toast, as today |

**US-3.** As a researcher, when a link names an Observation, it still reaches a page that works.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-3.1 | A provenance sheet's Observation link | The composer on that Observation's Citation, nothing focused; Save returns to the graph |
| AC-3.2 | Delete Citation… on CIT-7K2QM, then a click on one of its Observation rows in the Impact sheet | The composer stays on CIT-7K2QM (the row's Citation is the open one) |
| AC-3.3 | A history entry saved before this PR naming the `addProperty` entry or a Connect prefill, restored | No legacy code: the decoder skips the removed keys; a location with a Citation opens it, one with only an Artifact opens a new Citation there, one with neither matches no place and shows an empty pane, as an unparsable composer location does today (`PlaceRegistryTests.unparsableComposerLocationsAreNotTheComposer`) |

**US-4.** As a researcher, when Edit on a card's row cannot open (a row whose Property the app no longer knows), nothing happens rather than a composer that cannot edit it.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-4.1 | Edit on a row the snapshot no longer has (`entry.open(.edit…)` refuses) | Returns nil; no navigation, toast or announcement; the Subject stays selected, as today |

## 3. Scope

| In | Covered by |
| --- | --- |
| CO-1, CO-5: Observations column, its dialogs, the drawing band and every model member only they use go | STEP-2, STEP-3, STEP-4, AC-1.1, AC-1.3 |
| CO-2, CO-3, CO-W1: the viewer then the 440 pt Citation column at every width; the stacked layout goes | STEP-3, AC-1.1 |
| CO-4: Done in its new place | STEP-3, AC-1.2 |
| The pickers list oldest first (working rule) | STEP-2, AC-1.4 |
| `CitationComposerEntry` keeps `.edit` and `.newCitation` only; every Save returns to the graph | STEP-1, STEP-2, AC-2.*, AC-3.3 |
| `CitationComposerEntryKind`, `WorkspaceLocation.composerEntry`, the Swift `connect*` fields and `isConnectPrefill` go | STEP-1, AC-3.3 |
| The card's Edit fallback to the composer goes | STEP-1, AC-4.1 |
| The six depiction keys the picture sheet reads move to `L10n.Depiction` | STEP-5 |
| The composer-only depiction tests are ported to `DepictionDrawingTests` | STEP-5 |
| Shared code only the composer read goes (Deletes) | STEP-6, STEP-7 |
| `L10n.CitationComposer` keys with no reader left go | STEP-8 |

| Out | Home |
| --- | --- |
| Observation links opening the graph with the Subject's card selected; `observationId`, `composer(for:focusingObservation:)`, the Go `Location` fields, proto fields 10, 12–14, `projectObservation`, the gallery tile, CON-1's check | S19-35 |
| The two-column Citation editor | S19-17 (S19-D9) |
| The composer as a page of the graph; `PlaceRegistry`'s composer Spec and its query keys; `EvidenceGraphRows.positions` | S19-28 |
| The composer's leave guard and `unsavedSummary`'s replacement | S19-30 |
| Moving card-read `L10n.CitationComposer` keys to `L10n.EvidenceGraph` | S19-33Q |
| Authoring a negative picture (Go still allows one) | not planned (S19-12 D-10) |
| `docs/catalog-caches.md`'s `DepictionDrawing.previewMemo` row | stays: the picture sheet hosts the memo |

## 4. Current state

| Area | Where | Today |
| --- | --- | --- |
| Entry | `macos/App/Features/CitationComposer/CitationComposerEntry.swift` `CitationComposerEntry` | Four cases; `subjectID`, `observationID`, `isConnect`, `connect*` accessors, `savesBackToGraph`, an `identityKey` per Subject; `init?(location:)` parses `composerEntry`, `isConnectPrefill` and a bare Subject into removed cases |
| Location | `macos/App/Features/Workspace/WorkspaceLocation.swift` `CitationComposerEntryKind`, `composerEntry`, `connectFromSubjectId`, `connectToSubjectId`, `connectBridgeTypeKey`, `isConnectPrefill`, `citationComposer(…)`, `CodingKeys`, `==` | Fields only the removed entries read |
| Proto mapping | `macos/App/Platform/GoStore.swift` (location mapping, ~2501–2529) | Maps the proto `connect_*` fields into the Swift fields |
| Card fallback | `macos/App/Features/EvidenceGraph/EvidenceGraphModel+CardActions.swift` `performCardAction` (`.row` default case) | Falls back to `locations.composerLocation(forObservationID:subjectID:)` when `entry.open(.edit…)` refuses |
| Graph locations | `macos/App/Features/EvidenceGraph/EvidenceGraphLocations.swift` `composerLocation(for:citationID:observationID:artifactID:composerEntry:)`, `composerLocation(forObservationID:subjectID:)` | Only the fallback calls them |
| Model | `CitationComposerModel.swift` | Phase `.subjectMissing`; `NewSubjectDraft`, `CustomTermDraft`, the `ComposerBase`/`ComposerPresented` dialog stack, `observationRows`, `connections`, `authoring`, `editSession`, `depiction`, `landingColumn`, `subjectLabel`/`subjectTypeKey`/`subjectTypeID`, `subjectOptions`, `newSubjectPrefix`, `beginNewSubject`, `confirmNewSubject`, `applyEntryFocus`, `applyGroupedLines`, `graphHandle`, `isGraphReloading`; `prepare()` checks the Subject and warms terms; `saveCitation()` returns only on `savesBackToGraph` and holds on `shouldHoldLeave`; `fetchOpenCitation` waits on the graph for Observations; `warmCatalogHandles` warms graph, fields and connect rules; `unsavedSummary` counts Observation drafts |
| Model extensions | `CitationComposerModel+Authoring.swift`, `CitationComposerModel+Depiction.swift` | Authoring and drawing; `+Authoring` also holds `orderedCitations`, `citationsMeta`, `citationStepLabel`, which the Citation column reads; `+Depiction` holds the viewer bindings `viewerRegion`, `viewerRegionTools`, `viewerArmedRegionTool`, `isDrawingRegion`, `commitViewerRegion` |
| Context | `CitationComposerContext.swift` | `observationEntry`, `fieldsSnapshot`, `graphSnapshot`, `waitForGraph()` |
| View | `CitationComposerView.swift` `composeSplit`, dialogs | The split ends in `CitationComposerObservationsColumn` (520 pt), which holds Done (`citationComposer.done`); four `pvFormDialog`s for Observation, edit, custom term and new subject |
| Viewer pane | `CitationComposerViewerPane.swift` | Binds the `+Depiction` members; `drawingBand` |
| Form | `CitationComposerEvidenceColumn.swift` | `PVSectionHeader` "Citation" with `citationsMeta`; `panelForm` pickers row; `CitationStepMenu` |
| Whole files only removed code uses | `CitationComposerAuthoring.swift` (also `stepperOrder` and its private `position(of:)`), `CitationComposerAuthoringBox.swift`, `CitationComposerSubjectGroups.swift`, `CitationObservationRows.swift`, `CitationConnections.swift`, `BridgeComposerWording.swift` | — |
| Depiction copy | `macos/App/Features/Catalog/ObservationEntry/DepictionDrawing.swift` `DepictionCaptionState.text`, `isWarning`, `DepictionDrawingInput.wholeFileTitle`; `EvidenceCardPictureSheet.swift` `notice(for:)`; `EvidenceGraphPictureForm.swift:94`; `EvidenceCardEntryController.swift:606` | Read `L10n.CitationComposer.depiction*`; `.text` and `isWarning` are read only by `CitationComposerAuthoringBox` |
| Shared, composer-only | `ObservationVocabulary.swift` `subjectComboOptions`, `isEdge(subjectID:propertyID:)`; `Features/Catalog/Connect/EvidenceGraphPlacement.swift` `composerSlot`; `BridgeKindDescriptor` field `composer`; `WorkspaceSession+Derived.swift` `.citationSubjectOptions` | Only removed code reads them |
| Go guard | `api/ffi/swift_vocabulary_test.go` `swiftCitationComposerAuthoring`, `composerWordedTermEnums`, subtests "every composer-worded term has composer wording" and "… has a connection sentence" | The first reads `CitationComposerAuthoring.termWording` |
| Docs | `docs/macos-client-patterns.md` lines 28, 90, 153; `.agents/skills/add-seeded-vocabulary/SKILL.md:81` | Name the composer's Observations, its Observation writes, its observation-draft hold, `termWording` |
| Tests | `CitationComposerModelTests.swift` (118), `CitationComposerDepictionTests.swift` (48), `BridgeKindDescriptorTests.swift`, `EvidenceGraphPlacementTests.swift`, `EvidenceGraphModelTests.swift` (660, 1007, 1705, 3817), `EvidenceGraphCitationsTests.swift` (391–409), `PlaceRegistryTests.swift` (57, 473–508), `EvidenceGraphSnapshotTests.swift` (417–430), `WorkspaceNavigationTests.swift` (797), `WorkspaceDestinationHostTests.swift` (75) | Name removed cases, fields or members |

**Precedent.** S19-32 and S19-05 moved the rules out; this PR removes the last callers, as S19-14 removed the bridge edit sheet: delete the files, then `rg` every removed name.

## 5. Decisions

| ID | Decision | Why | Rejected |
| --- | --- | --- | --- |
| D-1 | `CitationComposerEntry` is `.edit(sourceID:graphID:citationID:artifactID:)` and `.newCitation(sourceID:graphID:artifactID:)`. Parse: a non-empty `citationId` → `.edit`; else a non-empty `artifactId` → `.newCitation`; else nil. `subjectId` and `observationId` are ignored | Working rule "the composer edits only the Citation"; old history still parses (AC-3.3) | Refusing a location with a Subject — breaks restored history and S19-35's interim links |
| D-2 | `identityKey` is `"\(sourceID)-cite-\(graphID)-"` for both cases | Edit and New already share a key so `followCitation` never remounts; the Subject is gone from it | Keying on the Citation — remounts on every picker switch |
| D-3 | Every successful Save returns to the graph (user, 2026-12-16): `saveCitation()` keeps its body and drops only the `entry.savesBackToGraph` guard; its `shouldHoldLeave` guard stays, now holding for a running transcription or a changed metadata sheet | No entry is left that stays | Keeping Save-and-stay for provenance links — the user chose one rule |
| D-4 | `CitationComposerEntryKind` and `WorkspaceLocation.composerEntry` go; the decoder ignores the old key | `.addProperty` was its only case | Keeping a one-case enum for S19-28 |
| D-5 | The Swift `connectFromSubjectId`, `connectToSubjectId`, `connectBridgeTypeKey`, `isConnectPrefill` and their `GoStore` mapping go here; the proto and Go fields stay for S19-35 | Swift-only PR; Go never fills them | Removing proto fields here — S19-35 owns the wire |
| D-6 | When `entry.open(.edit…)` refuses, `performCardAction` returns nil, with no toast or announcement. Both `EvidenceGraphLocations.composerLocation` functions go | The composer can no longer edit the row; the refusal happens only for a row or Property the app does not know | Opening the composer on the row's Citation — a page that cannot do what was asked |
| D-7 | The composer drops the graph: `context.observationEntry`, `fieldsSnapshot`, `graphSnapshot`, `waitForGraph()` go; `fetchOpenCitation` returns the cached Citation, else `store.getCitation`'s, with no wait, and `FetchedCitation` becomes the Citation alone; a missing Citation still throws into `prepare()`'s load-failed branch, as today; `warmCatalogHandles` drops the graph, fields and connect-rules handles and their ready checks | No remaining reader; `PlaceRegistry` still lists the graph keys (S19-28) | Keeping the graph wait for S19-28 — it would wait for nothing |
| D-8 | `viewerArmedRegionTool` moves into `CitationComposerModel.swift` (get: `armedRegionTool`; set: nil calls `disarmRegionTool()`, a tool closes Find and arms), and `isDrawingRegion` with it as `armedRegionTool != nil`. The pane passes `ArtifactRegionTool.allCases`, `model.locator.region` and `{ model.setRegion($0) }` inline; `onDisarmRegionTool` stays; `viewerRegion`, `viewerRegionTools`, `commitViewerRegion` go | Picture drawing was the only other client | — |
| D-9 | The pickers and the Artifact switch read `listedCitations` in Go's order (oldest first); `stepperOrder`, `position(of:)` and `orderedCitations` go, and the switch opens `EvidenceGraphCitations.resolvedID(remembered: session.graphCitations(for: graphID).citationByArtifact[id], listed: listedCitations)`. `citationsMeta` and `citationStepLabel` move into `CitationComposerModel.swift` beside `listedCitations` | Working rule "Citations are listed oldest first" (the composer's pickers included); one rule for which Citation an Artifact opens (working rule on the selected Citation) | Moving the page-position sort to a new file — keeps a second order the rule forbids |
| D-10 | The six depiction keys move to `L10n.Depiction` per the table under Strings, text and translations unchanged. `DepictionCaptionState.text` and `isWarning` go, and with them, in STEP-5, the five caption keys only `.text` read (`depictionCaptionEmpty`, `Box`, `Redrawn`, `NeedsPage`, `Hidden`) | The map's scope entry; S19-33Q excludes them | — |
| D-11 | Every `L10n.CitationComposer` key with no reader after STEP-7 goes from `L10n.swift` and `Localizable.xcstrings`; a key a card still reads stays for S19-33Q | No dead strings | Moving card-read keys here — S19-33Q's job |
| D-12 | `unsavedSummary` reads `L10n.CitationComposer.unsavedSummary(citationDirty:)`; the Observation and connection clauses go | Nothing else can be unsaved | — |
| D-13 | The composer-only depiction rules a lost test pinned are ported to `DepictionDrawingTests` before `CitationComposerDepictionTests.swift` is deleted (§8 T-6 – T-14) | The rules live in `DepictionDrawing`, which the picture sheet hosts | Deleting them with the file — 10 rules lose their only test |
| D-14 | In `swift_vocabulary_test.go`, the composer-wording subtest and `swiftCitationComposerAuthoring` go; `composerWordedTermEnums` becomes `namedTermSentenceEnums` for the surviving sentence subtest, renamed "every named-sentence term has a connection sentence" | The rule now lives only in `ConnectionSentenceRegistry` | Dropping both — loses the sentence guard |
| D-15 | Done is `PVButton(L10n.CitationComposer.done, variant: .primary, size: .sm)`, identifier `citationComposer.done`, the `actions:` of the `.side` column's pinned `PVSectionHeader` "Citation" (meta `citationsMeta`, none when nil). The no-Artifact and load-failed pages keep their own Back and show no Done. It keeps today's `navigation.go(to: model.graphLocation())` | CO-4; one call site, never scrolled away; S19-28 rewires Done through `goAfterSave` (the history-entry working rule) | — |
| D-16 | A test of the composer that opens through a removed entry is rewritten onto `.edit` or `.newCitation`; a test whose subject is an Observation row, a connection, a removed dialog, a custom term, a new Subject or the Subject is deleted (§8) | One rule for 118 tests | — |
| D-17 | The `.side` column is the composer's only layout (user, 2026-12-16): `CitationComposerColumnLayout`, `panelForm` and `CitationFormFocus.order(_:)` go, the Tab order is `[.label, .transcription]`; `formLayoutFollowsWidthClassAndTabOrder` becomes `formTabOrder` asserting that order | Working rule "The Citation editor keeps two columns beside the viewer at every width"; S19-17 adds the board column beside it | Keeping the stack for S19-17 — the layout would change twice |

**Rules this plan bends.** None.

## 6. Design

### Codebase fit

| New *(this PR adds)* | Kind | Closest existing | Why not reuse or extend it |
| --- | --- | --- | --- |
| `L10n.Depiction.cannotCut`, `cutFailed`, `useWholePage`, `useWholePhoto`, `useCitationRegion`, `renderFailed` *(moved)* | keys | `L10n.Depiction` (S19-12) | Reused; keys move, none is new |

**Builds on.** `DepictionDrawing` (S19-32), `ObservationEntryModel` (S19-05), `WorkspaceNavigation.goAfterSave`, `PVSectionHeader(actions:)`.

**Deletes.**
- Files: `CitationComposerAuthoring.swift`, `CitationComposerAuthoringBox.swift`, `CitationComposerModel+Authoring.swift`, `CitationComposerModel+Depiction.swift`, `CitationComposerSubjectGroups.swift`, `CitationObservationRows.swift`, `CitationConnections.swift`, `BridgeComposerWording.swift`, `macos/ProvenenciaTests/CitationComposerDepictionTests.swift`.
- Model and context members in §4's Model and Context rows, `CitationComposerEntry`'s cases and accessors in D-1 – D-3, the `.subjectMissing` phase and its view branch, the viewer pane's `drawingBand`, every `isDrawingDepiction` guard (`CitationComposerModel.swift`, `+Metadata.swift:52`, the viewer pane).
- Location: `CitationComposerEntryKind`, `composerEntry`, the three `connect*` fields, `isConnectPrefill`, their `CodingKeys`, `==` terms, builder parameters and `GoStore` mapping.
- `EvidenceGraphLocations.composerLocation(for:…)`, `composerLocation(forObservationID:subjectID:)`.
- `ObservationVocabulary.subjectComboOptions`, `isEdge(subjectID:propertyID:)`; `EvidenceGraphPlacement.composerSlot` and its tests in `EvidenceGraphPlacementTests`; `BridgeKindDescriptor.composer` and its tests' composer cases; `DerivedValueID.citationSubjectOptions`.
- `DepictionCaptionState.text`, `isWarning`; the `citationComposer.depictionCaption*` keys only `.text` read.
- `stepperOrder`, `position(of:)`, `orderedCitations` and `CitationComposerModelTests.stepperOrderMatchesPosition` (D-9).
- Members left with no reader in kept files: `EvidenceGraphPlacement` `placedCells`, `rowInColumn`, `horizontalStep`, `verticalStep`, `minCell`, `minGridX`, `minGridY` and the no-argument `maxCell` (with its tests); the stored `ObservationVocabulary.graphSubjects` with its `.empty` and memberwise entries (a local in `make` builds `subjectsByID`; `Subject` and `subjectsByID` stay, read by `ObservationBridge` and `EvidenceGraphModel+Connect`); the model's `graphKey`, `fieldsKey`, `connectRulesKey`, `vocabulary`, `graphSubjects`, `observations`, `catalogProperty(id:)`, `termOptions(for:)`; the context's `graphKey`, `fieldsKey`; the `fallbackMessage` default value of both `ConnectRefusalCopy.copy` functions (lines 44 and 63; the graph's caller already passes one, and `refusedPairBody` stays for `ObservationEntryRefusal`); the `wordingCase` comment in `swift_vocabulary_test.go` naming composer wording.
- `ObservationEntryModel.warmTerms()` (the no-argument overload; the cards call `warmTerms(for:)`); `CitationComposerContext.citationCreateWaiters` and its join in `ensureCitationID`, whose concurrent callers were the Observation writes; `FakeStore.createCitationDelayNanoseconds`, read only by the deleted `concurrentFirstWritesShareOneCitation`.
- Every type declared only in a deleted file and read nowhere else.
- `CitationComposerColumnLayout`, `panelForm`, `CitationFormFocus.order(_:)` (D-17).
- Docs lines in STEP-9.

**Next adds.** S19-35 drops `observationId` and the proto fields; S19-30 replaces `WorkspaceLeaveGuard` on a model with one kind of unsaved work; S19-28 replaces `CitationComposerEntry` with the graph's surface; S19-17 splits the Citation column.

### Reach

| New path or state | Destination | Checked |
| --- | --- | --- |
| A location with a Subject and an Artifact, no Citation (old `addProperty` history) | `.newCitation` on that Artifact | Resets on the new id: `identityKey` is per graph; missing referent: an Artifact not linked to the graph opens a new Citation (`unlinkedEntryArtifactOpensANewCitation`) |
| A location with only a Subject (old history) | No Spec matches: an empty pane, as today for an unparsable composer location; no in-app link builds one | T-2 |
| A provenance Observation link | `.edit` on its Citation | Missing Citation: the load-failed page, as today (`missingCitationShowsNeutralLoadFailed`) |

### Scale

None — no write, list or loop is added. The composer no longer waits on the graph (D-7); the place still warms it until S19-28.

### Edges

- **Assumptions.** `WorkspaceNavigation.followCitation`/`followArtifact` rewrite the location in place and rely on Edit and New sharing a key (D-2): T-3.
- **Neighbors.** Citation + Artifact → `.edit`; Artifact only → `.newCitation`; Citation + Subject + Observation → `.edit`, the Observation ignored; nothing → nil (T-1, T-2).
- **Removed inputs.** A Connect prefill in a restored location loses its pair; its Citation, if any, still opens (T-2).
- **Real data.** None — no table-driven rule.
- **Untrusted size.** None — no list read from foreign data.

### Schema

None — no catalog change.

### Go core

None — only the test in STEP-7.

### FFI

None — the proto keeps its fields until S19-35; `GoStore` stops reading four of them.

### macOS

From the brief's inventory; frames as the board's Board line records.

| Building block | Component | Home | Notes |
| --- | --- | --- | --- |
| Composer split | `HStack` | `CitationComposerView.composeSplit` | Ends at the evidence column; no 520 pt column |
| Both widths | viewer + 440 pt form | `CitationComposerEvidenceColumn` (the `.side` body) | Viewer takes the remaining width (CO-2, CO-3); D-17 |
| Done | `PVButton` primary small | per D-15 | One Done |
| Viewer | `ArtifactViewerPanel` | `CitationComposerViewerPane` | D-8 bindings; no band |

States: no Artifact, load failed unchanged; there is no Subject-missing state. Accessibility: Done keeps `citationComposer.done` and its label "Done"; the VoiceOver order follows the brief's placement.

### Strings

Moved (D-10):

| Old `L10n.CitationComposer` | New `L10n.Depiction` | Catalog key |
| --- | --- | --- |
| `depictionCaptionCannotCut` | `cannotCut` | `depiction.cannotCut` |
| `depictionCaptionCutFailed` | `cutFailed` | `depiction.cutFailed` |
| `depictionUseWholePage` | `useWholePage` | `depiction.useWholePage` |
| `depictionUseWholePhoto` | `useWholePhoto` | `depiction.useWholePhoto` |
| `depictionUseCitationRegion` | `useCitationRegion` | `depiction.useCitationRegion` |
| `depictionRenderFailed` | `renderFailed` | `depiction.renderFailed` |

Copy naming the old scope: none left in the app after D-11; the docs in STEP-9.

## 7. Steps

**STEP-1 — The entry, the location and the card's fallback**
Files: `CitationComposerEntry.swift`, `WorkspaceLocation.swift`, `GoStore.swift`, `EvidenceGraphLocations.swift`, `EvidenceGraphModel+CardActions.swift`; tests in §4's Tests row except the composer and depiction files. Skill: `add-workspace-location`.
Do: D-1, D-2, D-4, D-5, D-6. Keep the accessors `sourceID`, `graphID`, `citationID`, `artifactID`, `isNewCitation`. Tests naming a removed field or function: where the field is incidental (`PlaceRegistryTests:57`, `WorkspaceNavigationTests:797`, `WorkspaceDestinationHostTests:75`), drop it; a test of the removed field or function itself is deleted (`PlaceRegistryTests` 473–508's Connect and composer-entry round trips, `EvidenceGraphCitationsTests:391–409`, the test at `EvidenceGraphModelTests` 1640–1711, whose setup moves into a private helper `seedSharedCitationRows(_:)` for T-4), and the `composerLocation` assertions alone go at `EvidenceGraphModelTests` 660, 1007 and 3817; `EvidenceGraphSnapshotTests` `legacyConnectKeysDecodeAndAreIgnored` keeps its JSON and asserts the keys decode without error and the surface stays `.citationComposer` (the legacy-decode case). `SourceGraphFormModel.composerLocation(artifactID:)` and `WorkspaceLocation.composer(for:)` are other functions and stay. STEP-1 to STEP-4 are one build unit: the targets compile again only at STEP-4's end.
Check: none of its own; STEP-4's check covers it.

**STEP-2 — The model keeps the Citation only**
Files: `CitationComposerModel.swift`, `+Metadata.swift`, `CitationComposerContext.swift`, `ConnectRefusalCopy.swift`.
Do: D-3, D-7, D-8, D-9, D-12. Remove §4's Model members; `prepare()` warms, loads the Citation or resets, checks the Artifact.
Check: STEP-4's.

**STEP-3 — The view**
Files: `CitationComposerView.swift`, `CitationComposerViewerPane.swift`, `CitationComposerEvidenceColumn.swift`. Skill: `add-ui-component`.
Do: CO-1 – CO-5, CO-W1 per §6 macOS, D-15 and D-17; remove the four Observation `pvFormDialog`s, the Subject-missing branch and `drawingBand`.
Check: STEP-4's; after it, the manual check's steps 1–3.

**STEP-4 — Delete the files**
Files: §6 Deletes, Files.
Do: first port T-6 – T-14 and T-16 into `DepictionDrawingTests` against the old key names (STEP-5 renames them), then delete the files; `rg` each type they declared and each member the deleted code read, in the files that stay, and remove what Deletes names.
Do also: the D-16 rewrite of `CitationComposerModelTests`, in this order, building after each: delete the Observation, connection, dialog, custom-term and new-Subject tests; rewrite the fixture (§8); rewrite the kept tests; add T-1 – T-3, T-5.
Check: the app and test targets build; `scripts/test.sh swift -only-testing:ProvenenciaTests/CitationComposerModelTests -only-testing:ProvenenciaTests/EvidenceGraphModelTests -only-testing:ProvenenciaTests/EvidenceGraphCitationsTests -only-testing:ProvenenciaTests/PlaceRegistryTests -only-testing:ProvenenciaTests/EvidenceGraphSnapshotTests -only-testing:ProvenenciaTests/WorkspaceNavigationTests -only-testing:ProvenenciaTests/WorkspaceDestinationHostTests -only-testing:ProvenenciaTests/DepictionDrawingTests` passes (T-1 – T-14, T-16, T-17).

**STEP-5 — Depiction strings and tests**
Files: `L10n.swift`, `Localizable.xcstrings`, `DepictionDrawing.swift`, `EvidenceCardPictureSheet.swift`, `EvidenceGraphPictureForm.swift`, `EvidenceCardEntryController.swift`, `EvidenceCardEntryControllerTests.swift:430`, `EvidenceGraphPictureSheetTests.swift:63`, `DepictionDrawingTests.swift`. Skill: `add-localized-string`.
Do: D-10, the ported tests reading the new names.
Check: `scripts/test.sh swift -only-testing:ProvenenciaTests/DepictionDrawingTests -only-testing:ProvenenciaTests/L10nResolutionTests` passes.

**STEP-6 — Shared code only the composer read**
Files: `ObservationVocabulary.swift`, `EvidenceGraphPlacement.swift`, `EvidenceGraphPlacementTests.swift`, `BridgeKindDescriptor.swift`, `BridgeKindDescriptorTests.swift`, `WorkspaceSession+Derived.swift`.
Do: the Deletes in that list. Keep each `BridgeKindDescriptorTests` case that asserts a surviving type.
Check: `scripts/test.sh swift -only-testing:ProvenenciaTests/BridgeKindDescriptorTests -only-testing:ProvenenciaTests/EvidenceGraphPlacementTests` passes.

**STEP-7 — The Go vocabulary guard**
Files: `api/ffi/swift_vocabulary_test.go`, `.agents/skills/add-seeded-vocabulary/SKILL.md`. Skill: `add-seeded-vocabulary`.
Do: D-14. Rewrite the skill's sentence: a term of a property in `namedTermSentenceEnums` needs a `ConnectionSentenceRegistry.sentences` row made by `namedTermSentence`; the `termWording` case goes.
Check: `scripts/test.sh go ./api/ffi` passes.

**STEP-8 — Strings with no reader**
Files: `L10n.swift`, `Localizable.xcstrings`.
Do: D-11. For each `L10n.CitationComposer` member, `rg` its name in `macos/`; remove it and its catalog key when nothing reads it.
Check: `scripts/test.sh swift -only-testing:ProvenenciaTests/L10nResolutionTests` passes.

**STEP-9 — Docs and version**
Files: `docs/macos-client-patterns.md` (line 28: "Citation place: Artifact, locator, the Citation's fields"; line 90: the Observation writes now apply from the cards, `EvidenceCardEntryController`; line 153: the bridge holds when citation fields or the metadata sheet are dirty), `docs/catalog-caches.md:71` (the picture sheet is the memo's host), `docs/interpretation-layer-data-model.md` 622 and 653 (custom terms from the card's New term sheet), `.agents/skills/add-depiction-value/SKILL.md:14` (the picture sheet is the one host), `.agents/skills/add-workspace-place/SKILL.md` 62 and 185 (the card's Observation writes), `.cursor/rules/macos-client.mdc:20` (a bridge kind's copy and sentence, no composer wording), `VERSION`, `core/version.go`, `MARKETING_VERSION`, `docs/deployment-plan/spike-19/completed.md`, `docs/deployment-plan/spike-19/deployment-plan.md` (map row), this plan, the brief → `docs/deployment-plan/spike-19/design/archive/`, `docs/deployment-plan/spike-19/design/README.md`.
Do: per the Definition of done.
Check: `scripts/lint.sh` prints lint: PASS.

Commits: one per behavior. The subject is one full imperative sentence that says what changed for the researcher, ending in a period, like the rest of `git log` ("Restore list scroll after the sort is applied."). No WIP commits.

## 8. Tests

`CitationComposerModelTests` follows D-16; the delete tests (`citationWithRowsNoticesAndDoesNotDelete`, `connectionOnlyCitationNoticesEdges`) seed their Observations in the store, and `leaveGuardHoldsDirty…` and `menusDisabled…` drop their Observation and connection halves. `stepperListsOnlyThisGraphsCitations` expects Go's order. The fixture `makeModel` opens `.newCitation` by default and `.edit` with a `citationID`; the `connectFrom:`/`subjectID` parameters go.

| ID | Layer | File · test | Case: input → expected | Covers |
| --- | --- | --- | --- | --- |
| T-1 | Swift | `CitationComposerModelTests` `entryKeepsTheCitationOnly` *(new)* | Citation + Subject + Observation → `.edit` on the Citation; Artifact + Subject → `.newCitation`; Subject only → nil; nothing → nil | D-1, AC-3.3 |
| T-2 | Swift | same, `oldHistoryOpensWithoutLegacyCode` *(new)* | A location decoded from JSON with `composerEntry: "addProperty"` and `connectFromSubjectId`: `CitationComposerEntry` parses a Citation to `.edit` and an Artifact only to `.newCitation` (the decode itself is `legacyConnectKeysDecodeAndAreIgnored`'s) | D-4, D-5, AC-3.3 |
| T-3 | Swift | `editAndNewShareOneIdentity` (rewritten) | `.edit` and `.newCitation` on one graph → equal `identityKey`, no Subject in it; a `projectObservation`-shaped location (Subject, Citation, Observation) on the open Citation → the same key | D-2, AC-3.2 |
| T-4 | Swift | `EvidenceGraphModelTests` `editThatCannotOpenGoesNowhere` *(new)* | On the fixture at 1695, `performCardAction` with `editPropertyActionID(observationID: "obs-gone")` on `s1` (no such row: `start(of:)` refuses) → nil; `entry.editingObservationID == nil` | D-6, AC-4.1 |
| T-17 | Swift | `CitationComposerModelTests` `pickersListOldestFirst` *(new)* | Two Citations on one Artifact, the later-made on an earlier page → `listedCitations` order kept in the picker; an Artifact switch opens the Citation remembered for it, else the first listed | D-9, AC-1.4 |
| T-5 | Swift | `CitationComposerModelTests` `saveReturnsToTheGraphFromEveryEntry` (replaces `saveReturnsToTheGraphOnlyFromTheControlsEntries`) | `.edit` from a provenance-style location, change the label, save → current location is the graph, toast present, Back → composer on the Citation; a failed save → stays | D-3, AC-2.1, AC-2.2, AC-2.3, AC-2.4 |
| T-6 | Swift | `DepictionDrawingTests` `hiddenRegionAsksForARedrawUntilACommit` *(new)* | A loaded draft with `regionHidden` → `captionState == .hidden`; `commit(region)` → draft's `regionHidden` false | D-13 |
| T-7 | Swift | same, `captionStateOrder` *(new)* | No region → `.empty`; a box → `.box`; a redrawn edit → `.redrawn` | D-13 |
| T-8 | Swift | same, `previewIsCutAfterACommit` *(new)* | After `commit`, `previewState == .cutting`; after `renderPreview()` → `.cut` | D-13 |
| T-9 | Swift | same, `savedPixelsAreThePreviewPixels` *(new)* | On `loadedDrawing`: `withSaveInput` hands `perform` a PNG whose pixels are the memo's cut; the file exists inside `perform` and not after (from `savingSendsAPNGAndDeletesIt` at the planning base) | D-13 |
| T-10 | Swift | same, `staleCutIsNotStored` *(new)* | A cut for an older key finishing after a new commit → not in `previewMemo` for the new key | D-13 |
| T-11 | Swift | same, `editWithNoSavedImageDoesNotCut` *(new)* | An edit whose saved image path is empty and region unchanged → `previewState == .none` | D-13 |
| T-12 | Swift | same, `failedCutBlocksSaveAndRetries` *(new)* | A failing cut → `.failed`, `captionState == .cutFailed`, `imageBlocksSave`; commit an equal region → `pendingCutKey` set again | D-13 |
| T-13 | Swift | same, `savedPreviewBecomesUnsavedOnACommit` *(new)* | `.saved(relPath:)` then `commit` → not `.saved` | D-13 |
| T-14 | Swift | same, `wrongPageCommitsNoDraft` *(new)* | Input on the wrong page → `commit(region).draft == nil` | D-13 |
| T-16 | Swift | same, `wholeFileTitleFollowsTheFile` *(ported)* | `DepictionDrawingInput` for a PDF → `L10n.Depiction.useWholePage`; for an image → `useWholePhoto` | D-10, D-13 |
| T-15 | Go | `api/ffi/swift_vocabulary_test.go` `TestSwiftVocabularyMatchesGo` "every named-sentence term has a connection sentence" | `place_relationship_type` terms each have a `namedTermSentence` row | D-14 |

Must stay green: everything `scripts/gate.sh` runs. Most likely to break: `CitationComposerModelTests`, `PlaceRegistryTests`, `WorkspaceNavigationTests`, `EvidenceGraphModelTests`, `L10nResolutionTests`, `BridgeKindDescriptorTests`.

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
- [ ] Brief moved to spike-N/design/archive/ and spike-N/design/README.md updated (if gated)
- [ ] Domain doc updated if a rule in docs/*.md changed: every file STEP-9 and STEP-7 name
- [ ] PR description: what shipped, AC evidence, deviations, manual check
```

## 10. Manual check

Use the dogfood project's Ross Township parish register (or any Source with an Artifact whose Citation has Observations).

1. On the graph, the Citations control → Edit a Citation with Observations. Regular window: the viewer, then the Citation column at the right edge; Done in the pinned Citation header; no Observations anywhere (AC-1.1, AC-1.2).
2. Widen past 1600 pt: viewer, then the 440 pt Citation column at the right edge; Done visible; no gap where the column was (CO-3, CO-W1).
3. Arm the rectangle, ellipse and freeform tools in turn; each draws the Citation's region; no band (AC-1.3).
4. Change the label → Save citation: toast, graph with the Citation selected; Back → composer (AC-2.2 shape).
5. A Person page → a provenance record → Citation link → change the label → Save citation: the graph with it selected (AC-2.1). The Observation link opens the composer on the Citation (AC-3.1).
6. In the composer, Delete Citation… on a Citation with Observations; click one of its rows in the sheet: the composer stays on the same Citation (AC-3.2).
7. On a card, Edit a row, a picture row and a connection: each opens on the card, never the composer.

## 11. Risks and stop conditions

| Risk | Mitigation |
| --- | --- |
| A rule loses its only test with the deleted files | D-13, D-16; Stop conditions |

**Stop and report if:**

- A file or member named in §4 or Deletes has a reader outside the composer and the deleted files (other than the tests in §4).
- `PlaceRegistry`'s composer Spec or `WorkspaceDestinationHost` must change for D-1 to build.
- A ported test (T-6 – T-14) cannot be written against `DepictionDrawing`'s public members without changing them.
- The agreed board places Done other than D-15 says, or adds anything beyond CO-1 – CO-5.
- `L10nResolutionTests` fails on a key a card reads after STEP-8.

## 12. Open questions

None.

## 13. PR

**Title:** S19-16 — Observations leave the composer
**Body:** objective in one sentence; what shipped against each US; AC evidence; deviations from the plan; manual check; `Plan: docs/deployment-plan/spike-19/prs/S19-16-observations-leave-composer.md`.
