# S19-06 — The Citations control

**Status:** Landed in #1223 (2026-12-10)
**Spike / slice:** Spike 19 · Slice 2 — The Citations control
**Map row:** [`../deployment-plan.md`](../deployment-plan.md#pr-map)
**Brief:** [S19-D1](../design/archive/S19-D1-citations-control.md), board agreed 2026-12-10
**Board:** [Evidence graph board](https://claude.ai/artifact/VTZV29RdLdoNapYLDiEEZd), section "Spike 19 · S19-D1", frames `cc-1a`, `cc-1b`, `cc-2`, `cc-3`, `cc-4`; its decisions are on the brief's **Board** line and in §6 macOS
**Depends on:** S19-01 (landed [#1193](https://github.com/Jake-Robins-Studios/provenencia/pull/1193)), S19-24Q (landed [#1218](https://github.com/Jake-Robins-Studios/provenencia/pull/1218)), S19-D1
**Blocks:** S19-07, S19-08, S19-19
**Branch:** `s19-06-citations-control`
**Version bump:** minor — a new control on the Evidence graph ([`docs/versioning.md`](../../../versioning.md))
**Skills to load:** [`add-ui-component`](../../../../.agents/skills/add-ui-component/SKILL.md), [`add-workspace-place`](../../../../.agents/skills/add-workspace-place/SKILL.md), [`add-workspace-location`](../../../../.agents/skills/add-workspace-location/SKILL.md), [`add-localized-string`](../../../../.agents/skills/add-localized-string/SKILL.md), [`add-swift-test`](../../../../.agents/skills/add-swift-test/SKILL.md)
**Rules that bind:** `.cursor/rules/swift-tests.mdc` (FakeStore re-implements no list order)
**Context:** [feature §2](../evidence-entry-on-cards.md#2-the-citations-control); working rules "The Citations control floats over the canvas…", "The selected Citation is UI state…", "Citations are listed oldest first"; [`macos-client-patterns.md` § 9](../../../macos-client-patterns.md#9-window-widths-regular-and-wide)
**Planned:** 2026-12-09 against `main` @ `b1a2baf`
**Review:** [`S19-06-citations-control.review.md`](S19-06-citations-control.review.md) — Fits with changes, round 2; board agreed 2026-12-10
**Landed:** differences from the plan. The version is 0.77.0, the next minor over `main` (0.76.6). `EvidenceGraphCitationsModel.listedCitationsHandle` only reads the session's cache; the read starts in `warmShownCitations()`, which the view's `.onChange(of: shownArtifactID, initial: true)` calls beside `followShownArtifact(in:)`, so no load starts while a view updates. `readCitationsAgain()` is Try again's reread. `defaultPendingArtifactID` had no tests of its own, so none moved; `defaultIDIsTheMostCitedThenTheCoverThenTheFirstWithAFile` pins the rule. The control's buttons and select are the kit's `.sm` size, as the inventory says; the switcher row is 28pt high. The first four commits do not build alone (the model, composer and location changes interlock). The row's own accessibility identifier is `evidenceGraph.citations.citation.<ref>`. The model is `EvidenceGraphCitationsModel` (renamed from `EvidenceGraphArtifactModel`) and the graph model's property is `citations`; the "Extended" row of Codebase fit is superseded (user, 2026-12-10). D-4's clause that an Add property entry's `identityKey` includes the Citation is superseded (user, 2026-12-10): the key is Source, graph and Subject, because an Artifact switch in the composer clears the Citation from the location and must not remount it. After hand-off (user, 2026-12-10): the control sits at the top right and the canvas notices at the bottom right under it, the list giving way to the notices band below; every button in the control is the 28pt outline button (`PVButton` secondary `.md`, icon-only) and the switcher is `.md`, as the board's "every button is 28pt" asks.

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

A floating Citations control on the Evidence graph holds the Artifact switcher and Open (moved from the header) and the shown Artifact's Citations, oldest first, with one selected. The selection is remembered per graph and per Artifact while the app is open, so Back, the composer's Done and any link back to the graph find it. The control collapses, and stays collapsed on every graph after a relaunch. Until S19-08 puts entry on the card, a card's Add property opens the Citation composer on the selected Citation.

**Why now.** Every row PR in slice 3 writes onto the selected Citation; this PR gives them one to read ([feature](../evidence-entry-on-cards.md#what-dogfooding-showed)).

**What stays.** The header's title, Source title, count, Promote all and Jump; the add-card toolbar; the canvas notices and the legend; the cards; Connect and the pencil still go to the composer.

## 2. User stories

**US-1.** As a researcher on a Source with two Artifacts, I switch Artifacts in the control and see that Artifact's Citations in the order they were made.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-1.1 | The list read returns CIT-B then CIT-A | The control lists CIT-B, then CIT-A |
| AC-1.2 | The graph links Page 23 (file) and Notes (no file); Next Artifact | Notes is shown with its Citations; Open is disabled; Next is disabled at the end |
| AC-1.3 | The graph links no Artifact | No control; the No Artifact callout shows as today |
| AC-1.4 | The header | Has no Artifact select and no Open |

**US-2.** As a researcher, I select a Citation and the graph keeps it while I work.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-2.1 | Page 23 has one Citation, first visit | It is selected |
| AC-2.2 | Page 23 has three, first visit | None is selected |
| AC-2.3 | Select CIT-A on Page 23, switch to Notes, switch back | CIT-A is selected |
| AC-2.4 | Select CIT-A, open the Sources list, then Back | Page 23 is shown with CIT-A selected |
| AC-2.5 | Select CIT-A; card's Add property; composer's Done | Page 23 is shown with CIT-A selected |
| AC-2.6 | CIT-A selected, then deleted elsewhere; one Citation left | The one left is selected |
| AC-2.7 | Click the selected Citation | It stays selected; nothing navigates |

**US-3.** As a researcher, I add a property to a card from the selected Citation.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-3.1 | CIT-A selected; card's Add property (row, or the VoiceOver action) | The composer opens on CIT-A with the New observation dialog for that card's Subject |
| AC-3.2 | No Citation selected, Page 23 shown; Add property | The composer opens on Page 23 with a new Citation (user, 2026-12-09) |

**US-4.** As a researcher on a small screen, I collapse the control and it stays collapsed.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-4.1 | Collapse; open another graph | It is collapsed there too |
| AC-4.2 | Collapse; quit and relaunch | It is collapsed |
| AC-4.3 | Collapsed, click a compact Citation button | That Citation is selected |

## 3. Scope

| In | Covered by |
| --- | --- |
| The control, floating, on the card surface (CC-1, CC-W1) | STEP-6, AC-1.4 |
| Header loses the file controls (CC-2) | STEP-6, AC-1.4 |
| Artifact switcher over every linked Artifact, step buttons, Open (CC-3, CC-4, CC-11) | STEP-1, STEP-3, STEP-6, AC-1.2, AC-1.3 |
| The Citations as listed, selected look, empty, loading, failed, scroll past 8 (CC-5 – CC-9) | STEP-2, STEP-6, AC-1.1 |
| Selection memory per graph and Artifact in the session (D-1, D-2) | STEP-2, STEP-3, AC-2.1 – AC-2.7 |
| Collapse, kept app-wide after quit (CC-10, D-6) | STEP-3, STEP-6, AC-4.1 – AC-4.3 |
| The shown Artifact's list is a visible key of the graph place (D-3) | STEP-4 |
| Add property opens the composer on the selected Citation (D-4, D-5) | STEP-5, AC-3.1, AC-3.2 |
| One text rule for a listed Citation (D-8) | STEP-2 |
| The files row's members in Artifact words (D-7) | STEP-1 |

| Out | Home |
| --- | --- |
| New Citation, a Citation's context menu, the composer selecting a made or saved Citation on return | S19-07 |
| "A Citation is needed first" on Add property | S19-07 / S19-08 |
| Connect and placing a card citing the selected Citation | S19-15, S19-21 |
| Focus sections, ⌃Tab, arrows and a Citation step rule in the control, its focus ring | S19-19 |
| Show / Hide Citations and Next / Previous Citation menu items | S19-22 |
| The selection restored after a relaunch; `WorkspaceRevisit`'s scroll ids | not planned for the selection (user, 2026-12-09); scroll ids S19-17 |
| One Artifact menu row shared by the control and the composer's switcher | S19-17 |
| The composer's Citation picker order (`CitationComposerAuthoring.stepperOrder`) | To user (review log) |
| An ordered `FakeStore.listCitationsByArtifact` | not planned: the engine owns the order (`swift-tests.mdc`) |
| The add-card toolbar on `PVCard` | not planned |

## 4. Current state

| Area | Where | Today |
| --- | --- | --- |
| Header | `macos/App/Features/EvidenceGraph/EvidenceGraphHeader.swift` `EvidenceGraphHeader.actionCluster` | Holds `EvidenceGraphArtifactPicker`; CC-2 removes it |
| Picker | `EvidenceGraphArtifactPicker.swift` `EvidenceGraphArtifactPicker`, `EvidenceGraphFileMenuRow` | Sized for the header (`iconOnly`); the menu row assumes a file |
| Files rules | `EvidenceGraphFiles.swift` `EvidenceGraphFiles.fileBearing`, `.initialID`, `.kindToken`, `.Row` | Only Artifacts with an openable file; S19-01's plan left the rename to Artifact words to this PR. `initialID` picks the cover, else the first |
| Default Artifact | `CitationComposerModel.swift` `defaultPendingArtifactID(…)` (line 1289), called from `prepare()` (line 515) | The composer's rule for the same choice: the most-cited, then the cover on a tie, then the first with a file, then the first |
| Artifact write-back | `CitationComposerModel.swift` `followArtifactInLocation(_:)` (line 224); `PlaceRegistry.swift` `.sourceCitationComposer` `queryKeys` (line 65) | The composer writes its Artifact into its entry with `replaceCurrent`, and its place names that Artifact's `.citationsByArtifact` |
| Files model | `EvidenceGraphCitationsModel.swift` `fileRows`, `selectedFileArtifactID`, `resolvedFileArtifactID`, `resolvedRow`, `selectFile`, `openSelectedFile`, `fileOpenError` | The shown Artifact is mount state; no Citations, no selection, no collapse |
| Model init | `EvidenceGraphModel.swift` `EvidenceGraphModel.init`, `locations` | No `UserDefaults`; `locations` has no Artifact or Citation |
| Canvas floats | `EvidenceGraphView.swift` `EvidenceGraphContent.canvasPane` | `EvidenceGraphPalette` and `EvidenceGraphCanvasNotices` at the top; the legend at the bottom left |
| Notices | `EvidenceGraphCanvasNotices.swift` `canvasNotice` | `.fileOpenFailed` checks `resolvedFileArtifactID == selectedFileArtifactID` |
| Add property | `EvidenceGraphLocations.swift` `composerLocation(for:)`; callers `EvidenceGraphModel+CardActions.swift` `performCardAction`, `EvidenceCanvasCard.swift` `namedActions` | No Artifact, no Citation |
| Composer entry | `macos/App/Features/CitationComposer/CitationComposerEntry.swift` | A location with `citationId` parses as `.edit`; `.addProperty` has four fields; `citationID` is nil for it; `identityKey` has no Citation |
| Composer prepare | `CitationComposerModel.swift` `prepare()` (the subject-missing guard near line 466), the entry context near line 270, `applyEntryFocus()` (near line 1191) | Loads `entry.citationID` when set; each binds `.addProperty`'s four fields by position; `.addProperty` then calls `beginPropertyDraft` |
| Location | `macos/App/Features/Workspace/WorkspaceLocation.swift` `WorkspaceLocation` (`artifactId` comment, `promoteAll`, the memberwise `init(…)`, `CodingKeys`, `init(from:)`, `encode(to:)`, `==`, `citationComposer(…)`) | No entry kind |
| Graph place | `macos/App/Features/Workspace/Session/PlaceRegistry.swift` `.sourceGraph` `queryKeys` | No `.citationsByArtifact` |
| Session | `macos/App/Features/Workspace/Session/WorkspaceSession.swift` `graphCameras`, `graphCamera(for:)`, `setGraphCamera(_:for:)` | Per-graph camera for the session |
| Citation words | `CitationComposerEvidenceColumn.swift` `CitationStepMenuRow` (lines 540–544 split, trim, drop and join with " — "); `CitationComposerModel+Authoring.swift` `citationStepLabel(for:)`; `CitationComposerAuthoring.preview`, `CitationPreview`, `collapsed(_:)` (line 450, called only from `preview`) | Each turns a listed Citation into words; `preview` has no production caller |
| Tests | `macos/ProvenenciaTests/EvidenceGraphModelTests.swift` `fileRowsAreTheGraphsLinkedArtifacts` (line 1320), the files-model tests at lines 2490–2620 (`fileModel(…)`), the notice test at line 1314; `CitationComposerModelTests` `addPropertyEntryOpensTheObservationWithThatSubject`, lines 2436–2438; `PlaceRegistryTests`; `WorkspaceModelTests` | Cover today's names |

**Precedent.** `CitationComposerModel.followArtifactInLocation` and the composer place's keys (D-3, moved to a shared home); `graphCameras` (D-1); `WorkspaceModel` with `pv.sidebarCollapsed` and injected `UserDefaults` (D-6); `promoteAll`'s legacy decode (D-4).

## 5. Decisions

| ID | Decision | Why | Rejected |
| --- | --- | --- | --- |
| D-1 | The selection lives in `WorkspaceSession`, per graph, in one `EvidenceGraphViewMemory` beside the camera (Codebase fit). The model holds the observed copy and writes through | Done is a push; session memory covers Back, Done and links (user, 2026-12-09) | `WorkspaceRevisit` — a push starts clean |
| D-2 | The model's rules are §6 **Model rules**; `resolvedID` is pure | Working rule "The selected Citation is UI state" | — |
| D-3 | One write-back for both places: `WorkspaceNavigation.followArtifact(_:surface:graphID:adjust:)` *(new)* and `CatalogQueryKey.shownArtifactCitationKeys(project:location:)` *(new)*. The composer moves onto both; the graph calls them (§6 **Following the Artifact**). The graph never reads `artifactId` | A visible key refreshes after writes; one rule instead of a copy per place (round 2, M2-1) | `session.query` on a hidden key — goes stale; a second private copy in the graph |
| D-4 | `WorkspaceLocation.composerEntry: CitationComposerEntryKind?` *(new)*, a `String` enum with one case `addProperty`; identity; legacy decodes nil. `CitationComposerEntry.init?(location:)` switches on it first. `.addProperty` gains `citationID: String?`, which `citationID` returns and `identityKey` includes | A Citation plus a Subject already means "open the Citation" (`composer(for:focusingObservation: false)`); S19-07's "new Citation" entry becomes a second case, not a second Bool | A `Bool` per entry |
| D-5 | `composerLocation(for:)` sets `composerEntry: .addProperty`, the shown Artifact, and the selected Citation when one resolves | AC-3.1, AC-3.2 | — |
| D-6 | Collapse is one `UserDefaults` bool, `pv.evidenceGraph.citationsCollapsed`, on `EvidenceGraphCitationsModel`, which takes `defaults: UserDefaults` (default `.standard`) through `EvidenceGraphModel.init` | Every graph, after quit (user, 2026-12-09) | A session flag |
| D-7 | The switcher lists every Artifact the graph links (`session.linkedArtifacts`); Open is disabled on one with no openable file. The files names become Artifact names (§6 **Renames**). The row is `{ artifact: CatalogArtifact, isCover: Bool }` with `openableRelPath` computed | A fileless Artifact carries Citations, and the composer lists it; S19-01 left the rename here | `fileBearing` — hides those Citations |
| D-8 | `CitationLineDisplay.listed(_:)` *(new)* is the one text rule for a listed Citation, joined text included; `CitationStepMenuRow`, `citationStepLabel(for:)` and the control read its fields and join nothing. The control's empty line is `L10n.CitationComposer.noTranscriptionLine` | One home for a Citation's words (`CitationLineDisplay`'s own doc) | A third copy in the graph |
| D-9 | The client never sorts the list; AC-1.1 is tested with a cached list value | The engine owns the order (S19-24Q; `swift-tests.mdc`) | Ordering the fake |
| D-10 | One default-Artifact rule: `EvidenceGraphArtifacts.defaultID(…)` *(new)* is `CitationComposerModel.defaultPendingArtifactID` moved (the most-cited, then the cover on a tie, then the first with a file, then the first) and replaces `initialID`. `shownArtifactID`'s fallback and the composer's `prepare()` call it | Add property and Connect from one graph open on the same Artifact (round 2, M2-2). Which rule is To user; the plan uses the composer's, which opens on an Artifact with Citations | Two rules (cover-first in the graph, most-cited in the composer) |

**Rules this plan bends.** Working rule "What a place remembers on Back has one shape" bound S19-06 to settle `WorkspaceRevisit`, and "The selected Citation is UI state" said the selection survives Back through it. D-1 keeps the selection in the session instead, and the shape moves to S19-17 (user, 2026-12-09). The map's rules and scope entries were updated with this plan.

## 6. Design

### Codebase fit

| New *(this PR adds)* | Kind | Closest existing | Why not reuse or extend it |
| --- | --- | --- | --- |
| `EvidenceGraphCitations.swift` *(new)*: `struct EvidenceGraphCitationMemory: Equatable, Sendable { var artifactID: String?; var citationByArtifact: [String: String] }`, `enum EvidenceGraphCitations { static func resolvedID(remembered: String?, listed: [CatalogListedCitation]?) -> String? }` | file, types | `EvidenceGraphArtifacts` | The Citation side, pure, beside it |
| `struct EvidenceGraphViewMemory { var camera: GraphCanvasCamera?; var citations = EvidenceGraphCitationMemory() }` *(new)*; `graphCameras` becomes `graphViews: [String: EvidenceGraphViewMemory]`; `graphCitations(for:)`, `setGraphCitations(_:for:)` *(new)* beside the camera's pair | type, members | `graphCameras` | One per-graph store; the next memory is a field |
| `CitationLineDisplay.listed(_:) -> ListedText` *(new)*, `struct ListedText { var ref: String; var label: String; var transcription: String; var firstLine: String? }` (label trimmed; the transcription's lines trimmed, empty ones dropped, joined with " — "; `firstLine` the first kept line) | func, type | `CitationStepMenuRow.body`, `citationStepLabel(for:)`, `CitationComposerAuthoring.collapsed` | They move onto it; `collapsed` is its body. `CitationLineDisplay`'s type doc names both lines |
| `EvidenceGraphCitationsControl.swift` *(new)* `EvidenceGraphCitationsControl`, holding the moved `EvidenceGraphArtifactMenuRow` | view | `EvidenceGraphArtifactPicker` | Snowflake (brief inventory); the picker is deleted |
| `WorkspaceNavigation.followArtifact(_ id: String?, surface: SourceSurface, graphID: String, adjust: (inout WorkspaceLocation) -> Void = { _ in })` *(new)*; `CatalogQueryKey.shownArtifactCitationKeys(project:location:) -> [CatalogQueryKey]` *(new)*, beside `placedEvidenceGraphKeys` | funcs | `CitationComposerModel.followArtifactInLocation`, `.sourceCitationComposer`'s `artifactId` lines | They move here; the composer passes its Citation-clearing step as `adjust` |
| `EvidenceGraphArtifacts.defaultID(in rows: [Row], citationCounts: [String: Int], selectedID: String?) -> String?` *(new)* | func | `CitationComposerModel.defaultPendingArtifactID`, `EvidenceGraphFiles.initialID` | D-10: both go; the composer maps its `CatalogArtifact`s to rows with the cover flag |
| `EvidenceGraphCitationsModel` members *(new)*: `listedCitationsHandle`, `selectedCitationID`, `selectCitation(_:)`, `stepArtifact(by:)`, `isCollapsed`, `toggleCollapsed()`, `followShownArtifact(in:)` | members | `EvidenceGraphCitationsModel` | Renamed from `EvidenceGraphArtifactModel` (user, 2026-12-10) |
| `WorkspaceLocation.composerEntry`, `CitationComposerEntryKind` *(new)* | key, enum | `promoteAll` | D-4 |
| `EvidenceGraphLocations.shownArtifactID`, `.selectedCitationID` *(new)* | fields | `EvidenceGraphLocations.canCite` | Same struct |
| `L10n.EvidenceGraph` keys (Strings) *(new)* | keys | `L10n.EvidenceGraph.openFile` | Same namespace |
| `EvidenceGraphCitationsTests.swift` *(new)* | tests | `EvidenceGraphModelTests` | That file is 2,600 lines |

**Renames** (D-7). `EvidenceGraphFiles` → `EvidenceGraphArtifacts`; `fileBearing` → `linked(_:coverArtifactID:)`, which makes every linked Artifact a row; `Row` → `{ artifact: CatalogArtifact, isCover: Bool }` with computed `openableRelPath: String?` (nil for no file, an empty `fileID`, or a blank `relPath`) — its copied fields go; `initialID` → gone (D-10); `fileRows` → `artifactRows`; `selectedFileArtifactID` (stored) → gone, the memory's `artifactID`; `resolvedFileArtifactID` → `shownArtifactID` ("" with no rows); `resolvedRow` → `shownRow`; `selectFile` → `selectArtifact`; `openSelectedFile` → `openShownFile`; `EvidenceGraphFileMenuRow` → `EvidenceGraphArtifactMenuRow`; `fileOpenError` stays, stored with its Artifact and read as nil when another Artifact is shown, so `canvasNotice`'s `.fileOpenFailed` reads only `fileOpenError`. `EvidenceGraphModel.artifact`'s doc comment says "the Artifacts row".

**Builds on.** `PlaceRegistry` visible keys and `replaceCurrent` ([`add-workspace-place`](../../../../.agents/skills/add-workspace-place/SKILL.md)); the `citationsByArtifact` key; `PVCard`, `PVSectionHeader`, `PVSelect`, `PVIconButton`, `PVButton`, `PVSkeletonBar`, `PVRetryCallout.readNotice`; `CachedThumbnail`'s `fallbackMark` with `PVFileTypeGlyph.key(mediaType: nil, originalFilename: nil)`, the composer's `artifactMark` rule.
**Deletes.** `EvidenceGraphArtifactPicker.swift`; the header's picker branch (`actionCluster` keeps only `headerButtons`); `CitationComposerAuthoring.preview`, `CitationPreview`, `collapsed(_:)` (its rule moves into `listed`), and their test lines; `CitationComposerModel.followArtifactInLocation` and `defaultPendingArtifactID`; `.sourceCitationComposer`'s inline `artifactId` key lines; the names in Renames.
**Next adds.** S19-07: New Citation and the context menu in the control, a `CitationComposerEntryKind.newCitation` case, and the memory set on return. S19-08 reads `selectedCitationID`. S19-16 deletes the `addProperty` case. S19-19 adds a Citation step rule to `EvidenceGraphCitations` for arrows; S19-22's Next / Previous Citation and Show / Hide Citations use it and `toggleCollapsed()`. S19-17 shares `EvidenceGraphArtifactMenuRow` with the composer (a file move: the row already holds a `CatalogArtifact`). S19-15's Connect onto the selected Citation passes the shown Artifact as D-5 does. A place that shows one Artifact's Citations calls `followArtifact` and `shownArtifactCitationKeys`.

### Model rules

| Member | Rule |
| --- | --- |
| `memory` | An observed `EvidenceGraphCitationMemory`, seeded in `init` from `session.graphCitations(for: graphID)`. Every write sets `memory`, then `session.setGraphCitations(memory, for: graphID)` |
| `shownArtifactID` | The memory's `artifactID` when listed in `artifactRows`; else `EvidenceGraphArtifacts.defaultID(in: artifactRows, citationCounts:, selectedID: nil)` with the counts the model already reads (`citationCountsKey`); "" with no rows. Display only: the fallback is not written to the memory |
| `selectArtifact(_:)`, `stepArtifact(by:)` | Do nothing when `shownArtifactID` is "". Write the memory's `artifactID` and clear `fileOpenError`. `stepArtifact` moves from `shownArtifactID`'s index by ±1 and does nothing past an end or with fewer than two rows |
| `selectedCitationID` | `resolvedID(remembered: citationByArtifact[shownArtifactID], listed: listedCitationsHandle?.value)`: the remembered one when listed; else the only one when exactly one is listed; else nil. With no list value yet, the remembered one. nil when `shownArtifactID` is "" |
| `selectCitation(_:)` | Does nothing when `shownArtifactID` is "". Writes `citationByArtifact[shownArtifactID]` and `artifactID`. Selecting the selected one changes nothing. No deselect. The memory is never cleared |
| `fileOpenError` | Stored with the `shownArtifactID` it was set on; read as nil while another Artifact is shown |
| `openShownFile()` | Does nothing without the shown row's `openableRelPath`; writes no memory |
| `listedCitationsHandle` | `session.query(.citationsByArtifact(…, graphId, shownArtifactID))`; nil when "" |

### Following the Artifact

`WorkspaceNavigation.followArtifact(_:surface:graphID:adjust:)` holds the composer's guard, moved: only when `currentLocation.sourceSurface == surface` and its `graphId` is `graphID`; "" writes nil; equal does nothing; otherwise it sets `artifactId`, runs `adjust`, and calls `replaceCurrent(with:)`. The composer calls it with `.citationComposer` and its step that clears `citationId` and `observationId` when no Citation is active. `EvidenceGraphCitationsHost` runs `.onChange(of: citations.shownArtifactID, initial: true)` → `citations.followShownArtifact(in: navigation)`, which skips while `artifactRows` is empty (the rows have not loaded, so "" is not yet an answer) and otherwise calls it with `.graph`. Both place specs append `CatalogQueryKey.shownArtifactCitationKeys(project:location:)`, which returns `.citationsByArtifact` for a non-empty `artifactId` and nothing otherwise. A link that arrives without an `artifactId` (the composer's `graphLocation()`) is a different entry and pushes as today. `WorkspaceLocation.artifactId`'s comment becomes: "The Artifact a composer or graph entry shows; the composer and the graph write it back with `replaceCurrent` so `PlaceRegistry` names its Citation list."

### Reach

| New path or state | Destination | Checked |
| --- | --- | --- |
| `.addProperty` with a Citation | `CitationComposerModel.prepare` | Loads it as `.edit` does; a missing one shows the "citation missing" gate (T-9) |
| Graph entry with `artifactId` (Back, relaunch) | `.sourceGraph`; `viewIdentity` | No remount (T-7); on Back to an entry whose `artifactId` differs from the session, that list loads once before the session's Artifact replaces it |
| A remembered Artifact unlinked or deleted | `shownArtifactID` | Falls back (T-3) |

### Scale

At the map's Scale (110 Subjects, about 5 Citations on one Artifact): one `citationsByArtifact` list per shown Artifact, already invalidated by `citations` and `citation_boards` reads; a switch loads one list; selection writes no catalog and touches no graph key, so no card redraws.

### Edges

- **Assumptions.** The engine lists oldest first; the client keeps that order (T-5).
- **Neighbors.** `resolvedID` at 0, 1, 2 listed and with a remembered id listed, unlisted, or unread (T-1).
- **Removed inputs.** A remembered Artifact or Citation that goes falls back by the same rules (T-1, T-3).
- **Real data.** None — no table-driven rule.
- **Untrusted size.** Many Citations scroll inside the control (CC-9).

### Schema

None — no catalog change.

### Go core

None — the engine already lists oldest first.

### FFI

None —

### macOS

Against the board's frames `cc-1a`–`cc-4` (the brief's **Board** line). Expanded: `PVCard` 336pt wide, 8pt padding, the toolbar's float shadow, top-right 20pt in from both canvas edges at Regular and Wide (`EvidenceGraphCitationsHost`, an overlay on `canvasPane`), with the canvas notices at the bottom right under it (user, 2026-12-10, after hand-off; the board drew it bottom-right with the notices at the top right); a `PVSectionHeader` "Citations" (34pt) with Hide Citations; a 28pt switcher row (select, Previous and Next, Open); Citation rows of 56pt with one hairline between them, 8 before the list scrolls, the control at most 568pt and ending at its last row. Collapsed: 184pt, at most 472pt; one 28pt row with the icon-only select, icon-only Open and Show Citations, then a 48pt two-line button per Citation. Every button is 28pt tall. The Artifact menu keeps `PVSelect`'s own placement: it is a window of its own above the app window, opens from the trigger's leading edge and is moved left only to stay on screen. The board's left-opening menu worked around its web page clipping the menu; the app does not clip it (user, 2026-12-10: use the built-in placement, judge it in the manual check). No `PVSelect` change.

| Building block | Component | Home | Notes |
| --- | --- | --- | --- |
| Surface | `PVCard` (shadow) | `EvidenceGraphCitationsControl.swift` | CC-1 |
| Artifact switcher | `PVSelect` + `EvidenceGraphArtifactMenuRow` | same file | CC-3; every row is listed; a fileless row passes an empty `relPath` and `fallbackMark: PVFileTypeGlyph.key(mediaType: nil, originalFilename: nil)` to `CachedThumbnail`, as the composer's row draws, and drops the file line |
| Previous / Next | `PVIconButton` `.chevronBack`, `.chevronForward` | same | Hidden with one Artifact |
| Open | `PVButton` secondary `.sm` `.externalLink`, `loading:` | same | Disabled while the shown row has no `openableRelPath` |
| Citation row | plain `Button`, 56pt, two lines from `CitationLineDisplay.listed`: ref (mono) then label; `transcription`, else `noTranscriptionLine`; a leading check gutter held open on every row | same | Selected: `PVColor.surfaceSelected` fill and the check; `.isSelected` trait |
| Compact Citation | the Citation row's compact form: plain `Button`, 48pt, ref (mono) over the label or italic `citationNoLabel`, ellipsis | same | Selected: the fill alone, no check; `.help` ref and label |
| Compact switcher and Open | `PVSelect` `icon: .layers`, `iconOnly`, same menu; `PVButton` secondary `.sm` `iconOnly` `.externalLink` | same | Collapsed only |
| Collapse | `PVIconButton` `.chevronForward` (Hide), `.chevronBack` (Show) | same | The control collapses toward the right edge |
| Failed read | `PVRetryCallout.readNotice(…, compact: true)` | same | Retry rereads the key |
| Loading | `PVSkeletonBar` | same | While the handle has no value and reads |

Accessibility: the control is a `.contain` group labelled "Citations"; a row reads ref, label, transcription and "selected". Identifiers, all under `evidenceGraph.citations`: the control itself, `.artifactSelect`, `.openFile`, `.previousArtifact`, `.nextArtifact`, `.collapse`, `.expand`, `.citation.<ref>`. `evidenceGraph.header.fileSelect` and `evidenceGraph.header.openFile` go.

### Strings

New, under `L10n.EvidenceGraph`: `citationsTitle` "Citations"; `hideCitations` "Hide Citations"; `showCitations` "Show Citations"; `previousArtifact` "Previous Artifact"; `nextArtifact` "Next Artifact"; `noFileToOpen` "This Artifact has no file to open."; `noCitations` "No Citations on this Artifact yet."; `citationsReadFailedTitle` "Citations could not be read"; `citationNoLabel` "No label" (the collapsed row of a Citation without a label). Moved with the same text: the xcstrings keys of `artifactFile`, `openFile`, `openFileHelp`, `openFileAccessibility` and `fileMeta` go from `evidenceGraph.header.*` to `evidenceGraph.citations.*`. The Swift constants keep their names except `artifactFile`, which becomes `citationsArtifact`. Reused: `L10n.CitationComposer.noTranscriptionLine`; Try again is `PVRetryCallout`'s own.

## 7. Steps

**STEP-1 — Every linked Artifact, in Artifact words**
Files: `EvidenceGraphFiles.swift` (renamed `EvidenceGraphArtifacts.swift`), `EvidenceGraphCitationsModel.swift`, `EvidenceGraphArtifactPicker.swift`, `EvidenceGraphCanvasNotices.swift`, `EvidenceGraphHeader.swift`, `EvidenceGraphModelTests.swift`.
Do: D-7, D-10 and §6 Renames. Until STEP-6 the header's picker lists every row and disables Open on one with no `openableRelPath`. Move `defaultPendingArtifactID`'s tests onto `defaultID`. Rewrite the tests at lines 1314, 1320 (T-2) and 2484–2620: `fileBearingListKeepsCoverAndDropsFileless` (line 2484) becomes `linkedListsEveryArtifact`, where "Loose note", "No file id" and "Blank path" are rows with a nil `openableRelPath`; in the test near line 2540 the fileless "Loose note" becomes a third row.
Check: `scripts/test.sh swift -only-testing:ProvenenciaTests/EvidenceGraphModelTests` and `-only-testing:ProvenenciaTests/CitationComposerModelTests` pass.

**STEP-2 — Citation words and the memory**
Files: `CitationLineDisplay.swift`, `CitationComposerEvidenceColumn.swift`, `CitationComposerModel+Authoring.swift`, `CitationComposerAuthoring.swift`, `EvidenceGraphCitations.swift` *(new)*, `WorkspaceSession.swift`, `EvidenceGraphCitationsTests.swift` *(new)*, `CitationComposerModelTests.swift`.
Do: D-8 (and the Deletes for `preview`, `CitationPreview`, `collapsed`); the memory types and `graphViews` (D-1).
Check: T-1, T-4; `CitationComposerModelTests` pass.

**STEP-3 — The model**
Files: `EvidenceGraphCitationsModel.swift`, `EvidenceGraphModel.swift`.
Do: §6 Model rules; D-6.
Check: T-3, T-5, T-6.

**STEP-4 — The list is a visible key**
Files: `WorkspaceNavigation.swift`, `CatalogQueryKey.swift`, `PlaceRegistry.swift`, `CitationComposerModel.swift`, `EvidenceGraphView.swift`, `EvidenceGraphCitationsModel.swift`, `WorkspaceLocation.swift` (the comment). Skill: `add-workspace-place`.
Do: D-3 and §6 Following the Artifact.
Check: T-7, T-8; `CitationComposerModelTests` pass.

**STEP-5 — Add property on the selected Citation**
Files: `WorkspaceLocation.swift`, `CitationComposerEntry.swift`, `CitationComposerModel.swift`, `EvidenceGraphLocations.swift`, `EvidenceGraphModel.swift`. Skill: `add-workspace-location`.
Do: D-4 (`composerEntry:` goes after `connectBridgeTypeKey:` in `citationComposer(…)` and the memberwise `init(…)`, defaulting to nil, and in `CodingKeys`, `init(from:)`, `encode(to:)` and `==`), D-5. `.addProperty` gains a fifth field, so its three positional binds in `CitationComposerModel.swift` change: the entry context near line 270, `applyEntryFocus()` near line 1191, and the subject-missing guard near line 466 (`entry.citationID` is now non-nil there for a Citation).
Check: T-9, T-10.

**STEP-6 — The control, and the header**
Files: `EvidenceGraphCitationsControl.swift` *(new)*, `EvidenceGraphView.swift`, `EvidenceGraphHeader.swift`; delete `EvidenceGraphArtifactPicker.swift`. Skill: `add-ui-component`.
Do: §6 macOS, against the board's frames.
Check: the app builds; manual check 1–7 at Regular and Wide against frames `cc-1a`–`cc-4`.

**STEP-7 — Strings**
Files: `L10n.swift`, `Localizable.xcstrings`. Skill: `add-localized-string`.
Do: §6 Strings.
Check: `scripts/lint.sh` prints `lint: PASS`.

**STEP-8 — Docs**
Files: `docs/deployment-plan/spike-19/completed.md`, `docs/deployment-plan/spike-19/deployment-plan.md` (map row), this plan (status), the brief → the spike's design archive (create `spike-19/design/archive`), `docs/deployment-plan/spike-19/design/README.md`, `docs/catalog-caches.md` (the graph place's keys; the session's per-graph view memory).
Do: per the Definition of done.
Check: `python3 scripts/check-plan-docs.py` on the changed docs reports no errors.

Commits: one per behavior. The subject is one full imperative sentence that says what changed for the researcher, ending in a period. No WIP commits.

## 8. Tests

| ID | Layer | File · test | Case: input → expected | Covers |
| --- | --- | --- | --- | --- |
| T-1 | Swift | `EvidenceGraphCitationsTests` `resolvedIDFollowsTheRule` *(new)* | (nil, []) → nil; (nil, [a]) → a; (nil, [a,b]) → nil; ("b", [a,b]) → b; ("x", [a]) → a; ("x", [a,b]) → nil; ("b", nil) → b | AC-2.1, AC-2.2, AC-2.6, D-2 |
| T-2 | Swift | `EvidenceGraphModelTests` `artifactRowsAreEveryLinkedArtifact` (was `fileRowsAreTheGraphsLinkedArtifacts`) | links P1 (file), P2 (no file), P3 (blank path) → three rows; P2's and P3's `openableRelPath == nil`; `openShownFile()` on P2 opens nothing | AC-1.2, D-7 |
| T-3 | Swift | `EvidenceGraphCitationsTests` `shownArtifactComesFromMemoryElseTheDefault` *(new)* | memory "P2" linked → P2; memory "gone" with counts P1 1, P2 3 → P2; a tie with the cover → cover; no rows → "" and `selectCitation` writes nothing; `stepArtifact(by: 1)` at the end → unchanged | AC-1.2, AC-2.3, D-10 |
| T-4 | Swift | `EvidenceGraphCitationsTests` `listedTextTrimsAndDropsEmptyLines` *(new)* | label "  Hale " → "Hale"; transcription "a\n\n b " → "a — b", `firstLine` "a"; empty → "", `firstLine` nil | D-8 |
| T-5 | Swift | `EvidenceGraphCitationsTests` `selectionIsKeptPerArtifactAcrossModels` *(new)* | list value [B, A] seeded with `session.setQueryValue` → rows [B, A]; select A on P1, switch P2, back → A; a new model on the same session → P1, A; select A again → unchanged | AC-1.1, AC-2.3, AC-2.4, AC-2.5, AC-2.7, D-9 |
| T-6 | Swift | `EvidenceGraphCitationsTests` `collapseIsKeptInDefaults` *(new)* | toggle on a model with a test suite's defaults; a second model on them reads collapsed | AC-4.1, AC-4.2 |
| T-7 | Swift | `PlaceRegistryTests` `graphPlaceListsTheShownArtifactsCitations` *(new)* | graph location with `artifactId` "P1" → keys hold `.citationsByArtifact(…, "P1")`; without → none; `viewIdentity` equal with and without, with and without `subjectId` | D-3 |
| T-8 | Swift | `EvidenceGraphCitationsTests` `followArtifactWritesOnlyItsOwnEntry` *(new)* | `followArtifact` on this graph's entry → `artifactId` written; another place or graph current → unchanged; "" → nil; `adjust` runs only on a write; the graph model with no rows yet → no write | D-3 |
| T-9 | Swift | `CitationComposerModelTests` `addPropertyEntryOnACitationLoadsItAndOpensTheDialog` *(new)* | `.addProperty` with "cit-1" → active Citation cit-1, `.property` authoring for the Subject | AC-3.1 |
| T-10 | Swift | `EvidenceGraphCitationsTests` `addPropertyLocationCarriesTheSelection` *(new)* | selected cit-1 → `citationId` cit-1, `composerEntry == .addProperty`, parses `.addProperty(citationID: "cit-1")`; none → `artifactId` shown, no `citationId`; JSON without the key → nil and today's parse | AC-3.1, AC-3.2, D-4, D-5 |

Must stay green: everything `scripts/gate.sh` runs. Most likely to break: `EvidenceGraphModelTests`, `CitationComposerModelTests`, `PlaceRegistryTests`.

## 9. Definition of done

```
- [ ] Every AC in §2 is true: test name or manual check line for each
- [ ] Every T-# in §8 exists and passes
- [ ] scripts/lint.sh prints lint: PASS before the implementer reports; the orchestrator's gate.sh --no-perf run, beside review, prints gate: PASS (no perf) (gofmt, go vet, go test, go-verify, Xcode tests with no Swift warning, catalog and plan-doc checks); the orchestrator's one full run on the head merged with main prints gate: PASS (go-perf runs when the branch changes `api/`, `core/` (`core/version.go` aside), `go.mod`, `go.sum`, or the scripts the perf run goes through (`scripts/perf.sh`, `scripts/perf-report.py`, `scripts/test.sh`, `scripts/lib/checks.sh`))
- [ ] No Out line was implemented; no code outside §4 / §6 was refactored
- [ ] New user-facing copy is in L10n + Localizable.xcstrings; no stale strings left
- [ ] Sweep: each renamed or deleted name `rg`'d by its old, qualified name across `.agents/`, `.cursor/rules/`, `docs/*.md` and `L10n.swift` with no hit left (§6 Renames, `EvidenceGraphArtifactPicker`, `CitationPreview`, `graphCameras` (also in `docs/deployment-plan/spike-20/deployment-plan.md`, S20-11's Ships and Changes), `followArtifactInLocation`, `defaultPendingArtifactID`, `EvidenceGraphFiles.initialID`, `evidenceGraph.header.artifactFile`, `evidenceGraph.header.openFile`, `evidenceGraph.header.fileMeta`); `scripts/check-guidance-names.py` passes (lint.sh runs it)
- [ ] Every row of **Rules this plan bends** has the user's answer, and its rule is updated
- [ ] UI matches the brief inventory; no new kit primitive unless the brief marks it New
- [ ] Version bump as the header says (VERSION, core/version.go, MARKETING_VERSION together) — or none
- [ ] This plan: Status → Landed in #N (date); a Landed note lists every difference from the plan
- [ ] deployment-plan.md: map row status; completed.md: one short paragraph of what shipped
- [ ] Brief moved to spike-19/design/archive/ and spike-19/design/README.md updated
- [ ] Domain doc updated: docs/catalog-caches.md (graph place keys, the session's per-graph view memory)
- [ ] PR description: what shipped, AC evidence, deviations, manual check
```

## 10. Manual check

Use a Source with two Artifacts on one graph (a page image and one with no file), three Citations on the image made in a known order, and one on the other.

1. Open the graph at Regular and at Wide. The header has no select or Open; the control floats where the board puts it and covers no toolbar, notice or legend; at Wide it keeps its size (AC-1.4). A graph that links no Artifact shows no control and the No Artifact callout (AC-1.3). Short window: the window at its minimum height (460pt), 8 Citations on the shown Artifact, expanded then collapsed: the notices slot and the header stay clear and Hide Citations stays reachable. At that height with 8 Citations expanded, press Open on an Artifact whose file is missing: the callout shows at the bottom right and stays readable below the control. Every button in the control (switcher, Previous, Next, Open, Hide and Show Citations) is the same 28pt outline button.
2. The image's Citations are in the order they were made; none is selected. Click the second: it reads selected; nothing else happens. Step to the other Artifact: its one Citation is selected and Open is disabled. Step back: the second is still selected. With more than 8 Citations, select the last, go to the composer and back: it is in view. Collapsed on an Artifact with no Citations, the note says so.
3. Add property on a card: the composer opens on the selected Citation with the dialog for that Subject. Done: the graph shows the same Artifact and Citation. Sources list, then Back: the same.
4. With several Citations and none selected, Add property opens the composer on the shown Artifact with a new Citation.
5. Open the Artifact menu with the window away from the screen's right edge, then against it: it is not cut off either way; it opens downward from the top-right corner.
6. Collapse; open another graph: collapsed; click a compact Citation: selected (AC-4.3). Quit and relaunch: still collapsed.
7. VoiceOver: the control reads as "Citations"; a row reads its ref, label, the transcription's first line and "selected"; the switcher reads "Artifact"; Hide Citations then Show Citations keeps VoiceOver on the button that replaced the one pressed.

## 11. Risks and stop conditions

| Risk | Mitigation |
| --- | --- |
| `replaceCurrent` on the graph disturbs the page | The graph has no `pvRemembersScroll`; T-7 checks no remount |
| The composer's draft on a loaded Citation saves a new Citation | T-9 asserts the active Citation |
| The control covers a notice at the narrowest window | Manual check 1 at 1102pt |

**Stop and report if:**

- The agreed board draws a New Citation button, a context menu or a card change.
- `replaceCurrent` with an `artifactId` remounts `EvidenceGraphView` (the camera or the selection resets in manual check 2).
- `CitationComposerModel.prepare` cannot load a Citation for `.addProperty` without changing `.edit`'s path.
- Moving `CitationStepMenuRow` or `citationStepLabel(for:)` onto `CitationLineDisplay.listed` changes what a composer test expects.
- The board's collapsed shape needs a control the kit has no piece for.

## 12. Open questions

None.

## 13. PR

**Title:** S19-06 — The Citations control
**Body:** objective in one sentence; what shipped against each US; AC evidence; deviations from the plan; manual check; `Plan: docs/deployment-plan/spike-19/prs/S19-06-citations-control.md`.
