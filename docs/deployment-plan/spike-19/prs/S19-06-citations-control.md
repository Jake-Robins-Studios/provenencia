# S19-06 — The Citations control

**Status:** Blocked — on board S19-D1
**Spike / slice:** Spike 19 · Slice 2 — The Citations control
**Map row:** [`../deployment-plan.md`](../deployment-plan.md#pr-map)
**Brief:** [S19-D1](../design/S19-D1-citations-control.md), board not agreed yet
**Board:** — (not drawn yet). When agreed, the brief's **Board** line names the Evidence graph board's page and frames; the implementer opens that link. Until then §6 macOS describes each frame in words
**Depends on:** S19-01 (landed [#1193](https://github.com/Jake-Robins-Studios/provenencia/pull/1193)), S19-24Q (landed [#1218](https://github.com/Jake-Robins-Studios/provenencia/pull/1218)), S19-D1
**Blocks:** S19-07, S19-08, S19-19
**Branch:** `s19-06-citations-control`
**Version bump:** minor — a new control on the Evidence graph ([`docs/versioning.md`](../../../versioning.md))
**Skills to load:** [`add-ui-component`](../../../../.agents/skills/add-ui-component/SKILL.md), [`add-workspace-place`](../../../../.agents/skills/add-workspace-place/SKILL.md), [`add-workspace-location`](../../../../.agents/skills/add-workspace-location/SKILL.md), [`add-localized-string`](../../../../.agents/skills/add-localized-string/SKILL.md), [`add-swift-test`](../../../../.agents/skills/add-swift-test/SKILL.md)
**Rules that bind:** —
**Context:** [feature §2](../evidence-entry-on-cards.md#2-the-citations-control); working rules "The Citations control floats over the canvas…", "The selected Citation is UI state…", "Citations are listed oldest first"; [`macos-client-patterns.md` § 9](../../../macos-client-patterns.md#9-window-widths-regular-and-wide)
**Planned:** 2026-12-09 against `main` @ `b1a2baf`
**Review:** [`S19-06-citations-control.review.md`](S19-06-citations-control.review.md)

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

A floating Citations control on the Evidence graph holds the Artifact switcher and Open (moved from the header) and the shown Artifact's Citations, oldest first, with one selected. The selection is remembered per graph and per Artifact for as long as the app is open, so Back, the composer's Done and any link back to the graph find it. The control collapses, and stays collapsed on every graph after a relaunch. Until S19-08 puts entry on the card, a card's Add property opens the Citation composer on the selected Citation.

**Why now.** Every row PR in slice 3 writes onto the selected Citation; this PR gives them one to read. Dogfood: few Citations, many Observations ([feature](../evidence-entry-on-cards.md#what-dogfooding-showed)).

**What stays.** The header's title, Source title, count, Promote all and Jump; the add-card toolbar; the canvas notices and the legend; the cards; Connect and the pencil still go to the composer as today.

## 2. User stories

**US-1.** As a researcher on a Source with two Artifacts, I switch Artifacts in the control and see that Artifact's Citations in the order they were made, so I learn where each sits.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-1.1 | Page 23 has CIT-B made before CIT-A | The control lists CIT-B, then CIT-A |
| AC-1.2 | The graph links Page 23 (file) and Notes (no file); Next Artifact | Notes is shown, its Citations listed; Open is disabled; Next is disabled at the end |
| AC-1.3 | The graph links no Artifact | No control; the No Artifact callout shows as today |
| AC-1.4 | The header | Has no Artifact select and no Open |

**US-2.** As a researcher, I select a Citation and the graph keeps it while I work.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-2.1 | Page 23 has one Citation, first visit | It is selected |
| AC-2.2 | Page 23 has three, first visit | None is selected |
| AC-2.3 | Select CIT-A on Page 23, switch to Notes, switch back | CIT-A is selected |
| AC-2.4 | Select CIT-A, open the Sources list, then Back | The graph shows Page 23 with CIT-A selected |
| AC-2.5 | Select CIT-A; card's Add property; composer's Done | The graph shows Page 23 with CIT-A selected |
| AC-2.6 | CIT-A selected, then deleted elsewhere (Page 23 now has one Citation left) | The one left is selected (AC-2.1's rule applies again) |
| AC-2.7 | Click the selected Citation | It stays selected; nothing navigates |

**US-3.** As a researcher, I add a property to a card from the selected Citation.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-3.1 | CIT-A selected; card's Add property (row, or the VoiceOver action) | The composer opens on CIT-A with the New observation dialog open for that card's Subject |
| AC-3.2 | No Citation selected; Add property | The composer opens on the shown Artifact with a new Citation, as today (user, 2026-12-09) |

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
| The Citations, oldest first, selected look, empty, loading, failed, scroll past 6 (CC-5 – CC-9) | STEP-2, STEP-6, AC-1.1 |
| Selection memory per graph and Artifact in the session (D-1, D-2) | STEP-2, STEP-3, AC-2.1 – AC-2.7 |
| Collapse, kept app-wide after quit (CC-10, D-6) | STEP-3, STEP-6, AC-4.1 – AC-4.3 |
| The shown Artifact's list is a visible key of the graph place (D-3) | STEP-4 |
| Add property opens the composer on the selected Citation (D-4, D-5) | STEP-5, AC-3.1, AC-3.2 |
| `FakeStore.listCitationsByArtifact` oldest first (D-8) | STEP-1, AC-1.1 |
| Strings, VoiceOver group and labels | STEP-6, STEP-7 |

| Out | Home |
| --- | --- |
| New Citation, a Citation's context menu, the composer selecting a made or saved Citation on return | S19-07 |
| "A Citation is needed first" on Add property | S19-07 / S19-08 |
| Connect and placing a card citing the selected Citation | S19-15, S19-21 |
| Focus sections, ⌃Tab, arrows in the control, its focus ring | S19-19 |
| Show / Hide Citations and Next / Previous Citation menu items and keys | S19-22 |
| Selection restored after a relaunch; `WorkspaceRevisit`'s per-place payload and scroll ids | not planned for the selection (user, 2026-12-09); the scroll ids move to S19-17 |
| Moving the add-card toolbar onto `PVCard` | not planned |

## 4. Current state

| Area | Where | Today |
| --- | --- | --- |
| Header | `macos/App/Features/EvidenceGraph/EvidenceGraphHeader.swift` `EvidenceGraphHeader.actionCluster` | Holds `EvidenceGraphArtifactPicker`; CC-2 removes it |
| Picker | `EvidenceGraphArtifactPicker.swift` `EvidenceGraphArtifactPicker`, `EvidenceGraphFileMenuRow` | The select and Open, sized for the header (`iconOnly`); the menu row assumes a file |
| Files rules | `EvidenceGraphFiles.swift` `EvidenceGraphFiles.fileBearing`, `.initialID`, `.Row` | Lists only Artifacts with an openable file: a fileless Artifact's Citations would be unreachable |
| Files model | `EvidenceGraphArtifactModel.swift` `EvidenceGraphArtifactModel` | `selectedFileArtifactID` is mount state: every visit starts on the cover; no Citations, no selection, no collapse |
| Model init | `EvidenceGraphModel.swift` `EvidenceGraphModel.init` | Builds the files model with no `UserDefaults` |
| Canvas floats | `EvidenceGraphView.swift` `EvidenceGraphContent.canvasPane` | An `HStack` of `EvidenceGraphPalette` and `EvidenceGraphCanvasNotices` at the top; the legend at the bottom left |
| Notices | `EvidenceGraphCanvasNotices.swift` `EvidenceGraphModel.canvasNotice` | `.fileOpenFailed` reads `artifact.fileOpenError` and `resolvedFileArtifactID`; stays |
| Add property | `EvidenceGraphLocations.swift` `composerLocation(for:)`; callers `EvidenceGraphModel+CardActions.swift` `performCardAction`, `EvidenceCanvasCard.swift` `namedActions` | Opens the composer with no Artifact and no Citation |
| Composer entry | `macos/App/Features/CitationComposer/CitationComposerEntry.swift` `CitationComposerEntry.init?(location:)`, `.addProperty` | A location with `citationId` parses as `.edit`; `.addProperty` has no Citation |
| Composer prepare | `CitationComposerModel.swift` `prepare()`, `applyEntryFocus()` | Loads `entry.citationID` when set, then `.addProperty` calls `beginPropertyDraft` |
| Location | `macos/App/Features/Workspace/WorkspaceLocation.swift` `WorkspaceLocation` (`promoteAll`, `CodingKeys`, `==`) | No way to say "add a property on this Citation" |
| Graph place | `macos/App/Features/Workspace/Session/PlaceRegistry.swift` `.sourceGraph` `queryKeys` | No `.citationsByArtifact` key; the composer place adds one from `location.artifactId` |
| Session memory | `macos/App/Features/Workspace/Session/WorkspaceSession.swift` `graphCameras`, `graphCamera(for:)` | Per-graph view state kept for the session; nothing for Citations |
| List key | `CatalogQueryKey.citationsByArtifact(project:graphId:artifactId:)`, `CatalogQueryRegistry` `.citationsByArtifact` | Exists; value `[CatalogListedCitation]` |
| Fake | `macos/App/Platform/FakeStore.swift` `listCitationsByArtifact` | Dictionary order; ids are random UUIDs |
| Preview text | `CitationComposerAuthoring.preview(transcription:description:)` | Collapses a transcription to one line |
| Tests | `macos/ProvenenciaTests/EvidenceGraphModelTests.swift` `fileRowsAreTheGraphsLinkedArtifacts`, the files-model tests near line 2490–2620; `CitationComposerModelTests` `addPropertyEntryOpensTheObservationWithThatSubject`; `PlaceRegistryTests`; `WorkspaceModelTests` | Cover today's files row and entries |

**Precedent.** The composer's Artifact switch (`CitationComposerModel.followArtifactInLocation`) writes the Artifact into the current entry with `navigation.replaceCurrent` so `PlaceRegistry` names its Citation list visible: copy it for D-3. `graphCameras` is the precedent for D-1. `WorkspaceModel` (`pv.sidebarCollapsed`, injected `UserDefaults`) is the precedent for D-6. `promoteAll` is the precedent for a `Bool` location key with a legacy decode of false (D-4).

## 5. Decisions

| ID | Decision | Why | Rejected |
| --- | --- | --- | --- |
| D-1 | The selection lives in `WorkspaceSession`, per graph: the shown Artifact and a Citation per Artifact (`EvidenceGraphCitationMemory`, Codebase fit), as `graphCameras` does. Not observed in the session; the model keeps the observed copy and writes through | The composer's Done is a push, a new visit; session memory covers Back, Done and links (user, 2026-12-09) | `WorkspaceRevisit` — a push starts clean, so Done would forget it |
| D-2 | Resolve rule (pure): the remembered Citation when listed; else the only one when exactly one is listed; else none. While the list has no value, the remembered one. A click remembers it; a click on the selected one changes nothing; there is no deselect | Working rule "The selected Citation is UI state" | Clearing the memory when the Citation goes — the next list says it |
| D-3 | The graph writes the shown Artifact into its entry's `artifactId` with `navigation.replaceCurrent`, and `.sourceGraph` `queryKeys` adds `.citationsByArtifact` for it. The graph reads the Artifact from the session, never from the location | Composer precedent: the list must be a visible key to refresh after writes | `session.query` on a hidden key — it goes stale on writes |
| D-4 | `WorkspaceLocation.composerAddsProperty: Bool` *(new)*, identity, legacy decode false. `CitationComposerEntry.init?(location:)` parses `.addProperty` first when it is true and `subjectId` is set; `.addProperty` carries `citationID: String?` | A location with `citationId` and a Subject already means "open the Citation" (`WorkspaceLocation.composer(for:focusingObservation: false)`) | Reading a nil `observationId` as Add property — breaks that link |
| D-5 | `composerLocation(for:)` passes the shown Artifact and, when one resolves, the selected Citation with `composerAddsProperty: true`; with none, the Artifact only, as today (user, 2026-12-09) | AC-3.1, AC-3.2 | — |
| D-6 | Collapse is one `UserDefaults` bool, `pv.evidenceGraph.citationsCollapsed`, on `EvidenceGraphArtifactModel`, which takes `defaults: UserDefaults` (default `.standard`) through `EvidenceGraphModel.init` | Every graph, kept after quit (user, 2026-12-09); `WorkspaceModel` precedent | A session flag — lost on quit |
| D-7 | The switcher lists every Artifact the graph links (`session.linkedArtifacts`), not only file-bearing ones; Open is disabled on one with no file | A fileless Artifact carries Citations; the composer lists all linked Artifacts | `fileBearing` — hides those Citations |
| D-8 | `FakeStore` keeps a creation counter per Citation and sorts `listCitationsByArtifact` by it | The fake's ids are random; the engine sorts by UUIDv7 id | Sorting by id in the fake |
| D-9 | The control is a SwiftUI view on `PVCard` in `canvasPane`, at the corner and size the board gives; it extends `EvidenceGraphArtifactModel` rather than adding a model | One model owns the Artifact shown; reuse beats new | A second model beside it |
| D-10 | Citation row text: line 1 is the ref then the label (`description`, trimmed) when it has one; line 2 is the collapsed transcription, else the label when line 1 shows only the ref, else "No transcription" | Brief CC-5 | `preview(transcription:description:)` alone — repeats the label |

**Rules this plan bends.** Working rule "What a place remembers on Back has one shape" binds S19-06 to settle `WorkspaceRevisit`'s payload and scroll ids, and "The selected Citation is UI state" says the selection survives Back through `WorkspaceRevisit`. D-1 keeps the selection in the session instead, so S19-06 adds nothing to `WorkspaceRevisit` and the shape moves to S19-17, its first user (user, 2026-12-09). The map's rules and scope entries were updated when this plan was written.

## 6. Design

### Codebase fit

| New *(this PR adds)* | Kind | Closest existing | Why not reuse or extend it |
| --- | --- | --- | --- |
| `EvidenceGraphCitations.swift` *(new)*: `struct EvidenceGraphCitationMemory: Equatable, Sendable { var artifactID: String?; var citationByArtifact: [String: String] }` and `enum EvidenceGraphCitations` with `static func resolvedID(remembered: String?, listed: [CatalogListedCitation]?) -> String?` and `static func rowText(_ listed: CatalogListedCitation) -> (title: String, detail: String, detailIsPlaceholder: Bool)` | file, types | `EvidenceGraphFiles` | Files rules are about Artifacts; this is the Citation side, kept pure beside it |
| `WorkspaceSession.evidenceGraphCitations(for:)` / `setEvidenceGraphCitations(_:for:)` *(new)* | func | `graphCamera(for:)` | Same shape, separate value |
| `EvidenceGraphCitationsControl.swift` *(new)* `EvidenceGraphCitationsControl` | view | `EvidenceGraphPalette`, `EvidenceGraphArtifactPicker` | Snowflake (brief inventory); the picker's select and menu row move into it |
| `EvidenceGraphArtifactModel` members *(new)*: `listedCitations`, `listedCitationsHandle`, `selectedCitationID`, `selectCitation(_:)`, `stepArtifact(by:)`, `isCollapsed`, `toggleCollapsed()`, `rows` | members | `EvidenceGraphArtifactModel` | Extended (D-9) |
| `EvidenceGraphFiles.linked(_:coverArtifactID:)` *(new, replaces `fileBearing`)*; `Row.file: File?` with `File { filename, relPath, mediaType, byteSize }` | func, type | `fileBearing` | Replaced (D-7) |
| `WorkspaceLocation.composerAddsProperty` *(new)* | key | `promoteAll` | Same pattern |
| `EvidenceGraphLocations.shownArtifactID`, `.selectedCitationID` *(new)*, filled by `EvidenceGraphModel.locations` | fields | `EvidenceGraphLocations.canCite` | Same struct; `composerLocation(for:)` reads them |
| `L10n.EvidenceGraph` keys in Strings *(new)* | keys | `L10n.EvidenceGraph.openFile` | Same namespace |
| `EvidenceGraphCitationsTests.swift` *(new)* | tests | `EvidenceGraphModelTests` | That file is 2,600 lines; the control's rules get their own |

**Builds on.** `PlaceRegistry` visible keys and `replaceCurrent` ([`add-workspace-place`](../../../../.agents/skills/add-workspace-place/SKILL.md)); the `citationsByArtifact` key; `PVCard`, `PVSelect`, `PVIconButton`, `PVButton`, `PVChip`, `PVRetryCallout.readNotice`.
**Deletes.** `EvidenceGraphArtifactPicker` (its select and `EvidenceGraphFileMenuRow` move into the control file); `EvidenceGraphFiles.fileBearing`; the header's `iconOnly` path for the picker (`actionCluster`'s picker branch); `selectedFileArtifactID` as mount-only state (it becomes the memory's `artifactID`); the strings `evidenceGraph.header.artifactFile` (renamed, Strings).
**Next adds.** S19-07 adds New Citation and the context menu to the control and sets the memory on return. S19-08 reads `selectedCitationID` for the card's row. S19-16 removes `composerAddsProperty` and `.addProperty` with the composer's authoring, and moves `preview` if `CitationComposerAuthoring` goes. S19-19 makes the control a focus section. S19-22's Show / Hide Citations calls `toggleCollapsed()`.

### Reach

| New path or state | Destination | Checked |
| --- | --- | --- |
| Composer opened with `.addProperty` and a Citation | `CitationComposerModel.prepare` | Loads it as `.edit` does; a missing Citation shows the existing "citation missing" gate (T-9) |
| Graph entry with `artifactId` (Back, relaunch) | `.sourceGraph` place; `viewIdentity` | `viewIdentity` ignores `artifactId`: no remount (T-8); the graph ignores the stored id |
| An Artifact unlinked or deleted while remembered | `resolvedArtifactID` | Falls back to the cover or first linked (T-3) |
| A graph with linked Artifacts but none with a file | Open | Disabled (AC-1.2) |

### Scale

At the map's Scale (110 Subjects, about 5 Citations on one Artifact): the control reads one `citationsByArtifact` list per shown Artifact, already invalidated by `citations` and `citation_boards` reads. A switch loads one list. The resolve rule is linear in the list. The selection change writes no catalog and touches no graph key, so no card redraws.

### Edges

- **Assumptions.** The list is oldest first from the engine (S19-24Q); the control does not sort. `resolvedID` returns an id only from `listed` or `remembered`.
- **Neighbors.** 0, 1, 2 listed with nothing remembered → nil, the one, nil; remembered and listed → it; remembered and not listed with 1 left → the one (T-1).
- **Removed inputs.** A remembered Artifact no longer linked → the cover, else the first (T-3).
- **Real data.** None — no table-driven rule.
- **Untrusted size.** A list of many Citations scrolls inside the control (CC-9); no cost per row beyond one text line.

### Schema

None — no catalog change.

### Go core

None — the engine already lists oldest first.

### FFI

None —

### macOS

Until the board is agreed, the frames in words (brief §5): the control on `PVCard` over the canvas, not covering the toolbar, the 360pt notice or the legend; switcher row (select 208pt as today, Previous and Next icon buttons, Open); up to 6 Citation rows, then scroll; collapsed: one strip with a compact button per Citation and the expand button. The board fixes the corner and the collapsed shape; the plan's code follows the board.

| Building block | Component | Home | Notes |
| --- | --- | --- | --- |
| Surface | `PVCard` (shadow) | `EvidenceGraphCitationsControl.swift` | CC-1 |
| Artifact switcher | `PVSelect` + `EvidenceGraphFileMenuRow` | same file | CC-3; the row hides the thumbnail and file line when `row.file == nil` |
| Previous / Next | `PVIconButton` `.chevronBack`, `.chevronForward` | same | Hidden with one Artifact |
| Open | `PVButton` secondary `.sm` `.externalLink`, `loading:` | same | Disabled with no file |
| Citation row | plain `Button`, two lines, selected look from the board | same | `.accessibilityAddTraits(.isSelected)` when selected |
| Compact Citation | `PVChip` selected, or the board's kit piece | same | `.help` ref and label |
| Collapse | `PVIconButton` | same | |
| Failed read | `PVRetryCallout.readNotice(…, compact: true)` | same | Retry rereads the key |
| Loading | `PVSkeletonBar` | same | One row high |

States: no linked Artifact → no control; no Citations → note; loading; failed; many → scroll. Accessibility: the control is a `.contain` group labelled "Citations"; a row reads ref, label, transcription start, and "selected".

### Strings

L10n keys *(new)* under `L10n.EvidenceGraph`: `citationsTitle` "Citations"; `hideCitations` "Hide Citations"; `showCitations` "Show Citations"; `previousArtifact` "Previous Artifact"; `nextArtifact` "Next Artifact"; `noFileToOpen` "This Artifact has no file to open."; `noCitations` "No Citations on this Artifact yet."; `noTranscription` "No transcription"; `citationsReadFailedTitle` "Citations could not be read". Renamed: `evidenceGraph.header.artifactFile` → `evidenceGraph.citations.artifact` ("Artifact", the switcher's VoiceOver label); `evidenceGraph.header.openFile*` and `fileMeta` keep their keys and text. Try again reuses `PVRetryCallout`'s own.

## 7. Steps

**STEP-1 — Every linked Artifact, and the fake's order**
Files: `EvidenceGraphFiles.swift`, `EvidenceGraphArtifactModel.swift`, `EvidenceGraphArtifactPicker.swift`, `FakeStore.swift`, tests.
Do: D-7 (`linked`, `Row.file`), the menu row's no-file case, Open disabled without a file; D-8.
Check: `scripts/test.sh swift -only-testing:ProvenenciaTests/EvidenceGraphModelTests` passes; T-2, T-3, T-10.

**STEP-2 — The memory and its rules**
Files: `EvidenceGraphCitations.swift` *(new)*, `WorkspaceSession.swift`, `EvidenceGraphCitationsTests.swift` *(new)*.
Do: the types in Codebase fit; D-1, D-2, D-10.
Check: T-1, T-4.

**STEP-3 — The model**
Files: `EvidenceGraphArtifactModel.swift`, `EvidenceGraphModel.swift`.
Do: read and write the memory (D-1); the shown Artifact from memory, else the cover, else the first; `stepArtifact(by:)`; the list handle for the shown Artifact; `selectedCitationID`; collapse (D-6). `selectFile` writes the memory.
Check: T-3, T-5, T-6.

**STEP-4 — The list is a visible key**
Files: `PlaceRegistry.swift`, `EvidenceGraphView.swift`. Skill: `add-workspace-place`.
Do: D-3: the view calls `navigation.replaceCurrent` when the resolved Artifact differs from the entry's `artifactId`.
Check: T-7, T-8.

**STEP-5 — Add property on the selected Citation**
Files: `WorkspaceLocation.swift`, `CitationComposerEntry.swift`, `CitationComposerModel.swift` (the `.addProperty` pattern matches), `EvidenceGraphLocations.swift`, `EvidenceGraphModel.swift` (its `locations`), tests. Skill: `add-workspace-location`.
Do: D-4, D-5.
Check: T-9, T-11.

**STEP-6 — The control, and the header**
Files: `EvidenceGraphCitationsControl.swift` *(new)*, `EvidenceGraphView.swift`, `EvidenceGraphHeader.swift`, delete `EvidenceGraphArtifactPicker.swift`. Skill: `add-ui-component`.
Do: the macOS table, against the board's frames.
Check: the app builds; manual check 1–5 at Regular and Wide.

**STEP-7 — Strings**
Files: `L10n.swift`, `Localizable.xcstrings`. Skill: `add-localized-string`.
Do: §6 Strings.
Check: `scripts/lint.sh` prints `lint: PASS`.

**STEP-8 — Docs**
Files: `completed.md`, `deployment-plan.md` (map row), this plan (status), `design/S19-D1-citations-control.md` → the spike's design archive, `design/README.md`, `docs/catalog-caches.md` (the graph place's keys, the session's Citation memory beside the camera).
Do: per the Definition of done.
Check: `python3 scripts/check-plan-docs.py` on the changed docs reports no errors.

Commits: one per behavior. The subject is one full imperative sentence that says what changed for the researcher, ending in a period. No WIP commits.

## 8. Tests

| ID | Layer | File · test | Case: input → expected | Covers |
| --- | --- | --- | --- | --- |
| T-1 | Swift | `EvidenceGraphCitationsTests` `resolvedIDFollowsTheRule` *(new)* | table: (nil, []) → nil; (nil, [a]) → a; (nil, [a,b]) → nil; ("b", [a,b]) → b; ("x", [a]) → a; ("x", [a,b]) → nil; ("b", nil) → b | AC-2.1, AC-2.2, AC-2.6, D-2 |
| T-2 | Swift | `EvidenceGraphModelTests` `fileRowsAreTheGraphsLinkedArtifacts` (renamed `artifactRowsAreEveryLinkedArtifact`) | links P1 (file), P2 (no file) → both rows; P2's `file == nil` | AC-1.2, D-7 |
| T-3 | Swift | `EvidenceGraphCitationsTests` `shownArtifactComesFromMemoryElseCover` *(new)* | memory "P2" linked → P2; memory "gone" → cover; no cover → first | AC-2.3, AC-2.4 |
| T-4 | Swift | `EvidenceGraphCitationsTests` `rowTextShowsLabelAndTranscription` *(new)* | label+transcription; ref only + transcription; label, no transcription → line 2 label; neither → `noTranscription` placeholder | D-10 |
| T-5 | Swift | `EvidenceGraphCitationsTests` `selectionIsKeptPerArtifactAcrossModels` *(new)* | select a on P1, switch P2, back to P1 → a; new model on the same session → P1, a | AC-2.3, AC-2.4, AC-2.5, AC-2.7 |
| T-6 | Swift | `EvidenceGraphCitationsTests` `collapseIsKeptInDefaults` *(new)* | toggle on a model with a test suite's defaults; a second model on those defaults reads collapsed | AC-4.1, AC-4.2 |
| T-7 | Swift | `PlaceRegistryTests` `graphPlaceListsTheShownArtifactsCitations` *(new)* | graph location with `artifactId` "P1" → keys contain `.citationsByArtifact(…, "P1")`; without → none | D-3 |
| T-8 | Swift | `PlaceRegistryTests` same test | `viewIdentity` equal with and without `artifactId` | D-3 |
| T-9 | Swift | `CitationComposerModelTests` `addPropertyEntryOnACitationLoadsItAndOpensTheDialog` *(new)* | `.addProperty` with "cit-1" → active Citation cit-1, `.property` authoring for the Subject | AC-3.1 |
| T-10 | Swift | `EvidenceGraphCitationsTests` `fakeListsCitationsOldestFirst` *(new)* | create B then A on one Artifact → [B, A] | AC-1.1, D-8 |
| T-11 | Swift | `EvidenceGraphCitationsTests` `addPropertyLocationCarriesTheSelection` *(new)* | selected cit-1 → `citationId` cit-1, `composerAddsProperty`, parses `.addProperty(citationID: "cit-1")`; none → no `citationId`, flag false; a JSON entry without the key decodes false | AC-3.1, AC-3.2, D-4 |

Must stay green: everything `scripts/gate.sh` runs. Most likely to break: `EvidenceGraphModelTests` (files row, notices), `CitationComposerModelTests` (entries), `PlaceRegistryTests`.

## 9. Definition of done

```
- [ ] Every AC in §2 is true: test name or manual check line for each
- [ ] Every T-# in §8 exists and passes
- [ ] scripts/lint.sh prints lint: PASS before the implementer reports; the orchestrator's gate.sh --no-perf run, beside review, prints gate: PASS (no perf) (gofmt, go vet, go test, go-verify, Xcode tests with no Swift warning, catalog and plan-doc checks); the orchestrator's one full run on the head merged with main prints gate: PASS (go-perf runs when the branch changes `api/`, `core/` (`core/version.go` aside), `go.mod`, `go.sum`, or the scripts the perf run goes through (`scripts/perf.sh`, `scripts/perf-report.py`, `scripts/test.sh`, `scripts/lib/checks.sh`))
- [ ] No Out line was implemented; no code outside §4 / §6 was refactored
- [ ] New user-facing copy is in L10n + Localizable.xcstrings; no stale strings left
- [ ] Sweep: each renamed or deleted name `rg`'d by its old, qualified name across `.agents/`, `.cursor/rules/`, `docs/*.md` and `L10n.swift` with no hit left (`EvidenceGraphArtifactPicker`, `fileBearing`, `evidenceGraph.header.artifactFile`, `evidenceGraph.header.fileSelect`); `scripts/check-guidance-names.py` passes (lint.sh runs it)
- [ ] Every row of **Rules this plan bends** has the user's answer, and its rule is updated
- [ ] UI matches the brief inventory; no new kit primitive unless the brief marks it New
- [ ] Version bump as the header says (VERSION, core/version.go, MARKETING_VERSION together) — or none
- [ ] This plan: Status → Landed in #N (date); a Landed note lists every difference from the plan
- [ ] deployment-plan.md: map row status; completed.md: one short paragraph of what shipped
- [ ] Brief moved to spike-19/design/archive/ and spike-19/design/README.md updated
- [ ] Domain doc updated: docs/catalog-caches.md (graph place keys, session Citation memory)
- [ ] PR description: what shipped, AC evidence, deviations, manual check
```

## 10. Manual check

Use a Source with two Artifacts on one graph (a page image and one with no file), three Citations on the image made in a known order, and one on the other.

1. Open the graph at Regular and at Wide. The header has no select or Open; the control floats where the board puts it and covers no toolbar, notice or legend; at Wide it keeps its size (AC-1.4). On a graph that links no Artifact there is no control and the No Artifact callout shows (AC-1.3).
2. The image's Citations are listed in the order they were made; none is selected. Click the second: it reads selected; nothing else happens. Step to the other Artifact: its one Citation is selected and Open is disabled. Step back: the second is still selected.
3. Add property on a card: the composer opens on the selected Citation with the dialog for that Subject. Press Done: the graph shows the same Artifact and Citation. Go to the Sources list and Back: the same.
4. On an Artifact with several Citations and none selected, Add property opens the composer on a new Citation as before.
5. Collapse; open another graph: collapsed; click a compact Citation: selected (AC-4.3). Quit and relaunch: still collapsed.
6. VoiceOver: the control reads as "Citations"; a row reads its ref, label, transcription and "selected".

## 11. Risks and stop conditions

| Risk | Mitigation |
| --- | --- |
| `replaceCurrent` on the graph bumps `arrival` and disturbs something on the page | The graph has no `pvRemembersScroll`; T-8 checks no remount |
| The composer's property draft on a loaded Citation saves a new Citation | T-9 asserts the active Citation; the composer already supports picking one before adding |
| The control covers a notice at the narrowest window | Manual check 1 at 1102pt |

**Stop and report if:**

- The agreed board draws a New Citation button, a context menu or a card change (S19-D2, S19-D3 territory).
- `replaceCurrent` with an `artifactId` remounts `EvidenceGraphView` (camera or selection resets in manual check 2).
- `CitationComposerModel.prepare` cannot load a Citation for `.addProperty` without changing `.edit`'s path.
- `CatalogListedCitation` lacks a field D-10 needs.
- The board's collapsed shape needs a control the kit has no piece for.

## 12. Open questions

None.

## 13. PR

**Title:** S19-06 — The Citations control
**Body:** objective in one sentence; what shipped against each US; AC evidence; deviations from the plan; manual check; `Plan: docs/deployment-plan/spike-19/prs/S19-06-citations-control.md`.
