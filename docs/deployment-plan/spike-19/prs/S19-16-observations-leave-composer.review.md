# Review — S19-16 Observations leave the composer

**Verdict:** (round 2 pending)
**Rounds:** 1 so far. **Reviewers:** maintainability (opus), executability (sonnet)

## To user
- None.

## Writer's own calls
- The plan was split: S19-16 is the Swift removal the brief gates; the Observation links, the Go and proto location fields and CON-1's check are S19-35 (user, 2026-12-16, chose the split).
- `CitationComposerEntry` keeps `.edit` and `.newCitation`; a restored location with a Subject only parses to nil and falls to the Source page (D-1).
- `CitationComposerEntryKind`, `composerEntry` and the Swift Connect prefill fields go here; proto and Go fields wait for S19-35 (D-4, D-5).
- The card's Edit no longer falls back to the composer; a refused open does nothing (D-6).
- The composer drops its graph wait and graph, fields and connect-rules warms (D-7).
- The composer-only depiction tests are ported to `DepictionDrawingTests` (D-13).
- The Go guard's surviving subtest is renamed for named-sentence terms (D-14).
- Version bump minor.

## Round 1

### X-1 · blocker · The plan cannot be implemented before S19-D8 is agreed
**Answer:** Declined as a plan defect — that is the plan's status (`Blocked — on board S19-D8`), as plan-pr step 3 prescribes. D-15 now names one binding place for Done (see M-2), and the brief draws it.

### X-2 · blocker · `EvidenceGraphPictureSheetTests.swift:63` reads a moved key; the `wholeFileTitle` test is not ported
**Answer:** Fixed — STEP-5 Files list the line; T-16 ports `wholeFileTitleFollowsTheFile` onto `DepictionDrawingInput`.

### X-3 · major · Old-to-new key table
**Answer:** Fixed — §6 Strings carries the table with catalog keys.

### X-4 · major · Which step deletes the caption keys
**Answer:** Fixed — D-10: STEP-5 deletes the five caption keys with `.text`; STEP-5's check runs `L10nResolutionTests`.

### X-5 · major · `fetchOpenCitation` failure path
**Answer:** Fixed — D-7 says the failure path is unchanged and `FetchedCitation` is the Citation alone.

### X-6 · major · `saveCitation()` rewrite
**Answer:** Fixed — D-3: keep the body, drop only `entry.savesBackToGraph`; the `shouldHoldLeave` guard stays for a running transcription or a changed metadata sheet.

### X-7 · major · T-4 fixture
**Answer:** Fixed — T-4 names the fixture and the refusal branch (no such row).

### X-8 · major · Test edits as line numbers only
**Answer:** Fixed — STEP-1 gives the rule (incidental field dropped; tests of the removed thing deleted; the legacy-decode JSON test kept) and names each.

### X-9 · minor · Docs paths
**Answer:** Fixed — STEP-9 uses full paths.

### X-10 · minor · Stale STEP-8 reference; the rewrite in one go
**Answer:** Fixed — STEP-4 orders the rewrite in four builds.

### X-11 · minor · AC-3.2 has no test
**Answer:** Fixed — T-3 adds the `projectObservation`-shaped location's identity key; the manual check step 6 stays.

### Temptations
**Answer:** Fixed — D-6 says no toast or announcement; `SourceGraphFormModel.composerLocation(artifactID:)` and `WorkspaceLocation.composer(for:)` are named as staying.

### M-1 · blocker · D-9 re-homes the page-position order against "Citations are listed oldest first"
**Answer:** Fixed — D-9: the pickers and the Artifact switch read `listedCitations` (Go's order); `stepperOrder`, `position(of:)`, `orderedCitations` and their test go; AC-1.4 and T-17 added; no new file.

### M-2 · major · Done's Regular spot scrolls inside `panelForm`
**Answer:** Fixed — D-15: the `PVSectionHeader` "Citation" moves out of the layout switch, pinned above the form at both widths, Done its action. The brief's CO-4, §4.1, `co-1a` and inventory say the same.

### M-3 · major · Dead members in kept files
**Answer:** Fixed — Deletes names them; STEP-4 sweeps every member the deleted code read; STEP-2 drops `ConnectRefusalCopy`'s default.

### M-4 · major · Docs and skills made untrue
**Answer:** Fixed — STEP-9 lists them; the DoD's domain-doc line points at STEP-7 and STEP-9.

### M-5 · minor · Scale claims a saving that does not happen
**Answer:** Fixed — §6 Scale.

### M-6 · minor · Done and `goAfterSave`
**Answer:** Fixed — D-15's Why: S19-28 rewires Done.

### M-7 · minor · Facts stated twice
**Answer:** Fixed — Strings keeps the table and the old-scope line; §8's paragraph keeps only what D-16 does not say.

## Cost
Plan: 4,882 words at round 1, 5,214 after round 1's answers (check-plan-docs info line).

| Round | Reviewer | Model | Tokens |
| --- | --- | --- | --- |
| 1 | maintainability | opus | 220k |
| 1 | executability | sonnet | 133k |
