# Ship log — S19-06 The Citations control

**Plan:** [`S19-06-citations-control.md`](S19-06-citations-control.md) · **Branch:** `s19-06-citations-control` · **PR:** #1223
**State:** ready

## Round 0 — implement
Head `4e2e2ff23`. Lint PASS. Report: deviations in the plan's Landed note (0.77.0; `listedCitationsHandle` reads the cache only, `warmShownCitations()` starts the read; new test for `defaultPendingArtifactID`; kit `.sm` buttons with a 28pt switcher row; first four commits do not build alone). Extra: `graphCameras` → `graphViews` in the Spike 20 map (S20-11). Risk flagged: manual check 2 must confirm `replaceCurrent` with `artifactId` does not remount the graph.

## Round 1 — review
Gate (beside review): PASS (no perf). Reviewers: CON, MNT, UX, SEC+PRF (route-reviewers: all RUN).

| ID | Lens | Severity | Title | Decision | Evidence / reason |
| --- | --- | --- | --- | --- | --- |
| CON-1 (+PRF outside-lens) | CON | major | Add property on a Citation: an Artifact switch in the composer changes `identityKey` and remounts the composer | To user → Fix now → F-1 | user, 2026-12-10: option 1, leave the Citation out of `.addProperty`'s `identityKey` (supersedes D-4's identity clause; the entry goes in S19-16). The user also had the idea of the Citation editor as a section of the graph parked in `docs/ideas/citation-editor-in-evidence-graph.md` (commit `80559a8d8`). Verified: `identityKey` includes `citationID` (CitationComposerEntry.swift:126); `selectedArtifactID` setter's `adjust` clears `citationId` when `activeCitationID == nil` (CitationComposerModel.swift:218). Fix contradicts D-4 |
| UX-1 | UX | major | Control height ignores the canvas; on a short window it covers the notices, the header and its own Hide button | Fix now → F-2 | verified: `citationRows` height from row count only (EvidenceGraphCitationsControl.swift:194-198); overlay unclipped (EvidenceGraphView.swift:273). Breaks CC-1 |
| MNT-1 | MNT | minor | Model still named `EvidenceGraphArtifactModel` / `model.artifact` | Fix now → F-3 | user, 2026-12-10: rename now. Supersedes the plan's Codebase-fit "Extended" row |
| MNT-2 | MNT | minor | `listedCitations` and the `fileOpenError` setter used only by tests | Fix now → F-4 | verified by grep; file this PR changes |
| PRF-1 | PRF | minor | Content body and header observe selection, so each click reruns the canvas pane | Fix now → F-5 | verified: overlay condition and `onChange` read `model.artifact` in `canvasPane`; plan §6 Scale says no card redraws |
| CON-2 | CON | minor | No test for Add property on a missing Citation | Fix now → F-6 | Reach row 1, T-9 |
| UX-2 | UX | minor | Selected Citation can be scrolled out of view on return | Fix now → F-7 | no scroll position in the file |
| UX-3 | UX | minor | Switcher's VoiceOver name "Artifact file"; Open on a fileless Artifact reads "Open  in its app" | Fix now → F-8 | small copy fix, new key |
| UX-4 | UX | minor | Collapsed with no Citations shows nothing | Fix now → F-9 | compact branch empty |
| UX-5 | UX | minor | Hide/Show Citations drops VoiceOver focus | Fix now → F-10 | swaps the tree; no focus move |
| UX-6 | UX | minor | Expanded rows have no tooltip; VoiceOver reads the whole transcription | Fix now → F-11 | `.help(Text(verbatim: ""))`; `spokenLabel` joins `transcription` |

Nits (logged): `MNT-3 · EvidenceGraphArtifactModel.swift:57 · warm() says "files row"` · `MNT-4 · EvidenceGraphCitationsControl.swift:257 · empty .help on expanded rows` · `MNT-5 · EvidenceGraphCitationsTests.swift:27 · defaults() copies WorkspaceModelTests.makeDefaults()` · `UX-7 · EvidenceGraphCitationsControl.swift:320,324 · joiners built in the view; use a format string` · `UX-8 · :172-183 · skeleton silent to VoiceOver` · `UX-9 · plan §10 · no step hovers the disabled Open's tooltip`

### Fix plan 1
Head `80559a8d8`. Order: majors, then minors. Calls made in review are in the PR body.

**F-1 — Add property's identity leaves out the Citation** (from CON-1)
Files: `macos/App/Features/CitationComposer/CitationComposerEntry.swift`, `macos/ProvenenciaTests/CitationComposerModelTests.swift`.
Failing test first: `switchingArtifactsFromAnAddPropertyOnACitationKeepsTheComposerMounted` — CON-1's test as given in its finding (a `.addProperty` location with `citationId: "cit-1"`; `activeCitationID = nil`; `selectedArtifactID = "art-1"`; the parsed entry's `identityKey` is unchanged).
Do: `.addProperty`'s `identityKey` is `"\(sourceID)-add-\(graphID)-\(subjectID)"`; the doc comment says why (Add property is always pushed from the graph, so two entries never meet without a fresh mount). Update T-10 if it pins the key. Landed note: D-4's "`identityKey` includes" clause is superseded (user, 2026-12-10).
Check: the test passes; scripts/lint.sh PASS.

**F-2 — The control fits the canvas's height** (from UX-1)
Files: `EvidenceGraphCitationsControl.swift`, `EvidenceGraphView.swift`, plan §10.
Do: read the canvas pane's height (`onGeometryChange` on `canvasPane`, as the view already measures elsewhere if it does; else a `GeometryReader` in the overlay) and pass the control a `maxListHeight`: the height minus the control's own chrome, the `PVSpacing.space7` inset and the top float band that holds the palette and notices. `citationRows` uses `min(natural, maxListHeight)` (never below one row) for both forms; the `ScrollView` already scrolls. Put the arithmetic in a static func on the control with a unit test (`listHeightNeverPassesTheRoomLeft`: 8 rows at 330pt of canvas → capped; 2 rows → natural; tiny canvas → one row). Add a short-window step to the plan's §10 Manual check 1: window at its minimum height (460pt), 8 Citations, expanded then collapsed: the notices slot and the header stay clear, Hide Citations stays reachable.
Check: the test passes; scripts/lint.sh PASS.

**F-3 — Rename the model to Citations words** (from MNT-1, user 2026-12-10, + MNT-3)
Files: `EvidenceGraphArtifactModel.swift` → `EvidenceGraphCitationsModel.swift` (`git mv`), every caller, the two test files, the Xcode project if it lists files.
Do: type `EvidenceGraphCitationsModel`; property `EvidenceGraphModel.citations` (was `artifact`); `EvidenceGraphCitationsControl`'s `artifact:` parameter becomes `citations:`. Sweep: `rg -n "EvidenceGraphArtifactModel|\.artifact\b" macos/ docs/ .agents/ .cursor/` — the only remaining hits may be `SourcePageArtifactRow`'s own `artifact`, other unrelated `artifact` properties, and archived/landed ship logs and plans of earlier PRs (S19-01's files); the S19 map, this plan's Codebase fit and Landed note, `docs/catalog-caches.md` and any skill or rule use the new name. MNT-3: `warm()`'s comment says "the Citations control" not "the files row". Landed note: the "Extended" row is superseded (user, 2026-12-10).
Check: the grep above prints only the allowed hits; scripts/lint.sh PASS.

**F-4 — One read path and one write path** (from MNT-2)
Files: `EvidenceGraphCitationsModel.swift`, `EvidenceGraphCitationsTests.swift`, `EvidenceGraphModelTests.swift`.
Do: delete `listedCitations`; T-5 reads `listedCitationsHandle?.value`. Make `fileOpenError` get-only; the two tests that set it (`EvidenceGraphModelTests.swift` near 1314 and 2585) reach the error through `openShownFile()` with the `openObject` stub, as `openShownFileReportsAMissingFileAndKeepsTheSelection` does. Remove the Landed note's `listedCitations` sentence.
Check: `rg -n "\.listedCitations\b|fileOpenError\s*=" macos/` prints only the composer's own `listedCitations`; tests pass; scripts/lint.sh PASS.

**F-5 — Only the control observes the selection** (from PRF-1)
Files: `EvidenceGraphView.swift`, `EvidenceGraphCitationsControl.swift` (or a small host view in it), `EvidenceGraphHeader.swift`, `EvidenceGraphLocations.swift`/`EvidenceGraphModel.swift` as needed.
Do: move the overlay's `artifactRows.isEmpty` check and the `.onChange(of: shownArtifactID, initial: true)` (with its `followShownArtifact(in:)` and `warmShownCitations()`) into a child view the overlay builds (e.g. `EvidenceGraphCitationsHost`), so `EvidenceGraphContent.body` reads no member of the Citations model. The header's Promote all enablement reads only what it needs (a `canPromoteAll` on the model or locations that does not build the composer location from the selected Citation), not the full `locations` value.
Check: `rg -n "model\.citations" macos/App/Features/EvidenceGraph/EvidenceGraphView.swift` prints only the line that passes the model to the host; scripts/lint.sh PASS.

**F-6 — Add property on a missing Citation shows the citation-missing gate** (from CON-2)
Files: `CitationComposerModelTests.swift`.
Failing test first (it may pass at once; that is fine, it pins the Reach row): T-9 gains `addPropertyEntryOnAMissingCitationShowsTheMissingGate` — `makeModel(store:, addPropertyOn: "gone")` → `phase == .loadFailed`, `loadFailureIsMissingCitation == true`.
Check: test passes.

**F-7 — The selected Citation is scrolled into view** (from UX-2)
Files: `EvidenceGraphCitationsControl.swift`.
Do: `citationRows` scrolls the selected row into view (`ScrollViewReader` + `scrollTo(selected, anchor: .center)`, or `.scrollPosition(id:)`) when the list appears and when the shown Artifact or the list changes. No animation on appear.
Check: scripts/lint.sh PASS; manual check 2 gains "with more than 8 Citations, select the last, go to the composer and back: it is in view".

**F-8 — Switcher and Open speak the right words** (from UX-3)
Files: `L10n.swift`, `Localizable.xcstrings`, `EvidenceGraphCitationsControl.swift`. Skill: `add-localized-string`.
Do: the switcher's accessibility name is a new key with the value "Artifact" (retire the old "Artifact file" key if nothing else reads it). When the shown Artifact has no file, Open's accessibility label is `L10n.EvidenceGraph.openFile` (the `.help` keeps `noFileToOpen`).
Check: scripts/lint.sh PASS (localizable).

**F-9 — Collapsed, no Citations says so** (from UX-4)
Files: `EvidenceGraphCitationsControl.swift`.
Do: the compact branch shows `L10n.EvidenceGraph.noCitations` as a caption that wraps within the compact width.
Check: scripts/lint.sh PASS; manual check covers it.

**F-10 — Hide and Show Citations keep VoiceOver focus** (from UX-5)
Files: `EvidenceGraphCitationsControl.swift`.
Do: an `@AccessibilityFocusState` on the control; after the toggle, focus moves to the replacement button (Show Citations after Hide, Hide Citations after Show).
Check: scripts/lint.sh PASS; plan §10 gains a VoiceOver step for it.

**F-11 — Expanded rows have a tooltip; VoiceOver reads the first line** (from UX-6, MNT-4, UX-7)
Files: `EvidenceGraphCitationsControl.swift`, `L10n.swift`, `Localizable.xcstrings`.
Do: expanded rows use the same `helpText` as compact rows (so no empty `.help`, MNT-4). `spokenLabel` speaks `ListedText.firstLine`, not the whole transcription. Build `helpText` (ref — label) from a localized format string (UX-7); the spoken label's parts are joined with a localized list format or a format string.
Check: scripts/lint.sh PASS.

## Round 1 — fix
Head `ada7728f3`. Lint PASS; the three touched Swift suites pass (199 tests). F-1 to F-11 done; F-1 red first; F-6's pin passed before any fix (kept as the Reach row's test). Deviations: F-2 to F-5 and F-7 to F-11 in one commit; the control takes `canvasHeight` and `listHeight(rows:compact:canvasHeight:)` holds the arithmetic (chrome and top-band figures are estimates, so manual check 1's short-window step confirms them); F-5's host is `EvidenceGraphCitationsHost`, a `GeometryReader` overlay (manual check: clicks on its empty area reach the canvas); `clearFileOpenError()` replaces the setter for arming a tool; new keys `evidenceGraph.citations.artifactSwitcher`, `evidenceGraph.citations.citationHelp`.

Read by the orchestrator (minor, no round 2): MNT-1 **Resolved** (type, file, property and docs renamed; grep clean). MNT-2 **Resolved** (`listedCitations` gone; `fileOpenError` get-only). PRF-1 **Resolved** (`EvidenceGraphContent` reads no Citations member; the header reads `EvidenceGraphModel.promoteAllLocation`, built without the Citations model).

## Round 2 — review
Gate: none beside it (step 8 runs the full gate). Reviewers: CON (CON-1), UX (UX-1). Scope `4e2e2ff23...ada7728f3`.

CON: CON-1 **Resolved** (`.addProperty` key has no Citation; the new test fails on the old key; only `PlaceRegistry.viewIdentity` reads the key). CON-2 **Resolved** (test at `CitationComposerModelTests.swift:282`). Noted, not a blocker: plan Design prose (§6, near line 186) still names `EvidenceGraphContent`'s `onChange` on `model.artifact` → rides F-12.
UX: UX-1 **Not resolved** (header and Hide fixed; notices slot not) → UX-10.

| ID | Lens | Severity | Title | Decision | Evidence / reason |
| --- | --- | --- | --- | --- | --- |
| UX-10 | UX | major | The fixed 72pt top band lets the capped control cover a notice taller than 60pt: the missing-file callout Open raises, the read-error callout's Read again | Fix now → F-12 | verified: `topBand = 72` constant (EvidenceGraphCitationsControl.swift:56); the notices `HStack` in `canvasPane` (EvidenceGraphView.swift:240-251) has no measured height; `PVCallout` is 16pt padding + title + wrapping message. Completes UX-1 (CC-1); small, agreed, reversible |

UX-2 to UX-6 (minor) read by the orchestrator: **Resolved** (scroll to the selected row, "Artifact" switcher name and Open label, compact no-Citations caption, `AccessibilityFocusState` on Hide/Show, expanded tooltip and first-line VoiceOver).

### Fix plan 2

**F-12 — The control gives way to the notices as they are drawn** (from UX-10, UX-1; plus the stale Design prose)
Files: `EvidenceGraphView.swift`, `EvidenceGraphCitationsControl.swift`, `EvidenceGraphCitationsTests.swift`, the plan (§6 Design prose near line 186, §10 Manual check 1).
Failing test first: extend `listHeightNeverPassesTheRoomLeft` (or add `listHeightGivesWayToATallNotice`): with the same canvas, a 120pt top band gives a shorter list than a 72pt one, and never below one row.
Do: measure the palette-and-notices `HStack`'s height in `canvasPane` with `.onGeometryChange(for: CGFloat.self) { $0.size.height }` (precedent: `ConclusionPinnedSideColumn.swift:35`, `PersonRecordLinksColumn.swift:52`), held in `@State` on `EvidenceGraphContent`, including its top padding. Pass it to `EvidenceGraphCitationsHost` (e.g. `topBand:`), which passes it to the control; `listHeight(rows:compact:canvasHeight:topBand:)` subtracts it plus a `PVSpacing.space5` gap instead of the 72pt constant (delete the constant). The content view observes only its own `@State` height, not the Citations model (PRF-1 stays fixed). Update the plan's Design prose that still names `EvidenceGraphContent`'s `onChange` on `model.artifact` to the host. §10 Manual check 1 gains: at minimum window height with 8 Citations expanded, press Open on an Artifact whose file is missing: the whole callout stays readable above the control.
Check: the test passes; `rg -n "topBand: CGFloat = 72" macos/` prints nothing; scripts/lint.sh PASS.

## Round 2 — fix
Head `89789d7e6`. Lint PASS; EvidenceGraphCitationsTests pass. F-12 done (`onGeometryChange` on the notices band → `topBand:`; the 72pt constant deleted). Deviation: the test and the fix landed together (the new signature did not compile before the fix, so there was no separate red run). Read by the orchestrator: UX-10 **Resolved**.

## Finish
Merged `origin/main` (docs only) → `3d194acdd`. Full gate: PASS (perf SKIP: no change under api/, core/, go.mod, go.sum or the perf scripts).

## Result
Gate PASS · open: none · follow-ups: the Citation editor as a section of the graph (`docs/ideas/citation-editor-in-evidence-graph.md`, placed by the user, 2026-12-10) · to user: CON-1 (answered: option 1), MNT-1 (answered: rename)

## User round 1 — quick fix
Batch: USR-1, USR-2, USR-3 (user, 2026-12-10). Path chosen by the user: quick fix.

| ID | Note | Decision |
| --- | --- | --- |
| USR-1 | The collapsed bar's switcher, Open and Show Citations are different heights and button types | Fixed in `2a43cc628`: every button in the control is `PVButton` secondary `.md` icon-only (28pt, outline), the switcher `.md`; expanded too (brief: "every button is 28pt") |
| USR-2 | Move the Citations control to the top right | Fixed in `815d7d09d` (overrides the board's bottom-right; brief Board line and plan Landed note record it) |
| USR-3 | Move all the canvas notices to the bottom right | Fixed in `815d7d09d`: notices under the control; the list gives way to the measured notices band (`noticesBand`) |

Gate PASS at `815d7d09d` (perf SKIP: no Go change).

## Cost
Plan: 5,585 words (check-plan-docs info line).

| Round | Agent | Model | Tokens |
| --- | --- | --- | --- |
| 0 | implementer | sonnet | 311k |
| 1 | CON | opus | 125k |
| 1 | MNT | opus | 121k |
| 1 | UX | opus | 96k |
| 1 | SEC+PRF | opus | 107k |
| 1 | implementer (fix) | sonnet | 163k |
| 2 | CON | opus | 55k |
| 2 | UX | opus | 53k |
| 2 | implementer (fix) | sonnet | 78k |
| U1 | orchestrator (quick fix) | — | — |
| | **Total** | | **1,109k** |
