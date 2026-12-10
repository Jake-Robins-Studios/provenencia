# Review — S19-06 The Citations control (and brief S19-D1)

**Verdict:** Fits with changes — board S19-D1 agreed 2026-12-10; the plan copies its decisions (8 rows, the collapsed list, "No label"); the board's left-opening menu is not taken, as the app's menu is not clipped (user, 2026-12-10)
**Rounds:** 2. **Reviewers:** maintainability (opus), executability (sonnet)

## To user

- **Which PR makes the composer's Citation picker list oldest first?** Working rule "Citations are listed oldest first" covers "the composer's pickers included", but `CitationComposerAuthoring.stepperOrder` still sorts by page and position (S19-24Q's completed note says so). After S19-06 the control and the composer show one Artifact's Citations in two orders. Recommendation: S19-17, which rebuilds the composer's columns and its Citation picker; add it to S19-17's scope entry.
- **Add property with no Citation selected opens the composer on the shown Artifact** (today it opens with no Artifact and the composer picks one). A small change from "as today", which you chose on 2026-12-09; it keeps the composer on the Artifact the researcher is looking at. Veto if you want today's exact behavior.
- **Which Artifact a graph opens on, and the composer with it (D-10).** Today the graph's file menu opens on the cover, and the composer opens on the most-cited Artifact (the cover on a tie). With the Citations control the two must agree, so the plan moves the composer's rule into one shared rule and the graph uses it: a graph with no remembered Artifact shows the one with the most Citations. Recommendation: the most-cited rule, because the control then opens on an Artifact with Citations to pick. The alternative is cover first in both.

## Writer's own calls

- The switcher lists every linked Artifact, a fileless one with Open disabled (D-7); the feature said "file-bearing".
- The graph mirrors its shown Artifact into its history entry only so the Citation list is a visible key (D-3); the session is the source of truth.
- `WorkspaceLocation.composerEntry` is an enum of composer entry kinds, not a Bool (D-4).
- Citation words come from one `CitationLineDisplay.listed`, and the control's empty line reuses "No transcription yet" (D-8; brief copy changed from "No transcription").
- Round 2: the composer's Artifact write-back and its place's Citation-list key move to shared homes, and the composer moves onto them (D-3, M2-1). The Artifact row becomes `{ artifact, isCover }`, so S19-17's shared menu row is a file move. A pure step rule shared with S19-19's Citation step was not taken: S19-19 plans its own and can lift `stepArtifact`'s.

## Round 1

### X-1 · blocker · STEP-6 cannot be built: the board is not drawn
**Answer:** Declined for this round — the plan's status is `Blocked — on board S19-D1`, as plan-pr requires for a brief written but not agreed. The **Board** line now says the plan copies the board's decisions into §6 macOS before it is Planned.

### X-2 · blocker · D-5 contradicts AC-3.2 on whether the Artifact is passed
**Answer:** Fixed — D-5 always passes the shown Artifact; AC-3.2 and manual check 4 say so. To user as a small change from today.

### X-3 · major · Files-model API not mapped to new names
**Answer:** Fixed — §6 **Renames** maps every member; `fileOpenError` is stored with its Artifact so `canvasNotice` reads only it.

### X-4 · major · An existing test would flip silently
**Answer:** Fixed — STEP-1 names the tests at lines 1314, 1320, 2490–2620 and says "Loose note" becomes a third row.

### X-5 · major · `replaceCurrent` has no spec
**Answer:** Fixed — §6 **Following the Artifact**: the hook, the composer's guard, "" → nil, no-op when equal, and links without an `artifactId`. T-8 tests it.

### X-6 · major · The model's write-through underspecified
**Answer:** Fixed — §6 **Model rules** table.

### X-7 · major · `.addProperty(citationID:)` consumers
**Answer:** Fixed — D-4 states the `citationID` accessor and `identityKey`; STEP-5 names where `composerEntry` goes in the location.

### X-8 · major · FakeStore ordering misses seeding paths
**Answer:** Fixed by M-2: the fake is not touched.

### X-9 · minor · Paths and symbols
**Answer:** Fixed — full paths in STEP-8; accessibility identifiers named; `L10n.EvidenceGraph.citationsArtifact` named; `fileSelect` dropped from the sweep.

### X-10 · minor · Other open choices
**Answer:** Fixed — `graphViews` keyed by graph id; `actionCluster` keeps only `headerButtons`; loading is "no value and reading"; T-7 covers `viewIdentity` with `subjectId`. The compact button's content stays the board's call.

### X-11 · Current state rows
**Answer:** No change — all true.

### X-12 · blocker · The brief leaves choices to the board
**Answer:** Fixed in part — the brief's Handoff now requires the board to record the corner, width, row heights, selected look, collapsed shape and the compact switcher and Open. The choices stay the board's (feature §2: "The collapsed shape is the designer's call").

### X-13 · minor · Wide
**Answer:** No change.

### X-14 · minor · Brief and plan scope
**Answer:** Declined — the menu's Citation count already comes from `citationCounts`; the armed Connect banner sits in the same slot as the Place banner drawn in `cc-2`.

### M-1 · blocker · Citation row text is a second mechanism
**Answer:** Fixed — D-8: `CitationLineDisplay.listed` feeds `CitationStepMenuRow`, `citationStepLabel(for:)` and the control; `preview` and `CitationPreview` are deleted; the brief reuses "No transcription yet".

### M-2 · blocker · D-8 re-implements the engine's order in FakeStore
**Answer:** Fixed — D-9: the fake is not touched; AC-1.1 is tested with a cached list value (T-5). An Out row says why.

### M-3 · blocker · `composerAddsProperty: Bool`
**Answer:** Fixed — D-4: `composerEntry: CitationComposerEntryKind?`; S19-07's new-Citation entry is a case.

### M-4 · major · The deferred rename to Artifact words
**Answer:** Fixed — D-7 and §6 **Renames**; moved strings go to `evidenceGraph.citations.*`; the sweep lists the old names.

### M-5 · major · `Row.File` copies `CatalogFileRef`
**Answer:** Fixed — the row holds `CatalogFileRef?` and `openableRelPath`.

### M-6 · major · Two Artifact menu rows diverge on the no-file case
**Answer:** Fixed in part — the graph's fileless row uses `CachedThumbnail`'s fileless glyph like the composer's, so they agree; sharing one row is in S19-17's scope entry, since S19-17 rebuilds the composer's columns and S19-D9 redraws them.

### M-7 · minor · Two per-graph session dictionaries
**Answer:** Fixed — one `graphViews: [String: EvidenceGraphViewMemory]`.

### M-8 · minor · `artifactId`'s comment
**Answer:** Fixed — §6 **Following the Artifact** gives the new comment; Reach says the session wins and the extra read on Back is accepted.

### M-9 · minor · No slot for Next / Previous Citation; no reason against `PVList`
**Answer:** Fixed in part — Next adds names `EvidenceGraphCitations` as the step rule's home for S19-19 and S19-22; no step rule is written before its caller. The brief says why not `PVList`.

### M-10 · minor · Two orders for the same Citations
**Answer:** To user (above).

### M-11 · nit · D-9 repeated Codebase fit
**Answer:** Fixed — D-9 removed; the model is in Codebase fit only.

## Round 2

### X2-1 · blocker · STEP-1 leaves the header picker unspecified for fileless rows
**Answer:** Fixed — STEP-1: until STEP-6 the header picker lists every row and disables Open without an `openableRelPath`; `openShownFile` does nothing then (Model rules).

### X2-2 · major · Model write-through, `fileOpenError` and empty guards
**Answer:** Fixed — Model rules add `memory` (seeded from the session, written then the session), `fileOpenError` stored with its Artifact, `openShownFile` writes no memory, and the select members do nothing with "".

### X2-3 · major · `linked` and the line-2484 test
**Answer:** Fixed — Renames define the row and `openableRelPath`; STEP-1 rewrites `fileBearingListKeepsCoverAndDropsFileless` as `linkedListsEveryArtifact`; T-2 adds the blank-path case.

### X2-4 · minor · Following fires before rows load
**Answer:** Fixed — `followShownArtifact` skips while `artifactRows` is empty; T-8.

### X2-5 · minor · `.addProperty`'s positional binds
**Answer:** Fixed — STEP-5 names the three sites in `CitationComposerModel.swift`, and the memberwise `init(…)` (also M-review's X-7 note).

### X2-6 · minor · Strings move ambiguous
**Answer:** Fixed — the xcstrings keys move; the Swift constants keep their names except `citationsArtifact`.

### M-6 (recheck) · major · The fileless glyph does not match
**Answer:** Fixed — the fileless row passes `fallbackMark: PVFileTypeGlyph.key(mediaType: nil, originalFilename: nil)`, the composer's rule; Builds on corrected.

### M2-1 · blocker · Following the Artifact copies the composer's write-back
**Answer:** Fixed — D-3: `WorkspaceNavigation.followArtifact(…)` and `CatalogQueryKey.shownArtifactCitationKeys(…)`; the composer moves onto both; its private copies are deleted.

### M2-2 · blocker · A second default-Artifact rule
**Answer:** Fixed — D-10: one `EvidenceGraphArtifacts.defaultID`, moved from the composer, replaces `initialID`; the rule choice is To user.

### M2-3 · blocker · `ListedText` stops short of the join
**Answer:** Fixed — `ListedText` carries the joined `transcription` and `firstLine`; `collapsed` is deleted into it; T-4.

### Minor
**Answer:** `artifact`'s doc comment named in Renames; S20-11's `graphCameras` mentions added to the DoD sweep.

## Cost

Plan: 4,549 words at round 1; see the verdict's check-plan-docs line.

| Round | Reviewer | Model | Tokens |
| --- | --- | --- | --- |
| 1 | maintainability | opus | 145k |
| 1 | executability | sonnet | 90k |
| 2 | maintainability | opus | 164k |
| 2 | executability | sonnet | 83k |
