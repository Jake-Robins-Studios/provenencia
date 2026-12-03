# Review — S17-08 Organization page and brief S17-D4

**Verdict:** Fits with changes — Ready with changes: every finding answered, no blocker open
**Rounds:** 2. **Reviewers:** maintainability (opus), executability (sonnet)

## To user
- None open. S17-09's list pipeline went to the user (S17-09's log, M-1): one list RPC for every kind, folded into S17-09 (user, 2026-12-03). This plan's Next adds says so.

## Writer's own calls
- M-1 is decided by the rules, not the user: `.cursor/rules/macos-client.mdc` (a kind's copy and wiring are its `PrimaryKindDescriptor`) and the map's working rule (no fourth case in a person/event/place switch). D-12 brings the Conclude section switches under them.
- D-6: `ConclusionDetailGallery.choose` becomes optional, so a kind with no pictures borrows no other kind's copy.
- D-7: a mixed type shows its rank-1 term on the line under the title; the Type row shows the mixed state. The brief's OP-2 and frame `op-4` say the same.
- D-2: Swift's kept-name helpers keep Place's trim, so the Place list and page do not change.
- STEP-5 may land with STEP-6 in one commit, or mount `EmptyView()` until the page exists.

## Round 1

### M-1 · blocker · Kind copy added outside `PrimaryKindDescriptor`, but "Rules this plan bends: None"
**Answer:** Fixed — D-12: `WorkspaceSection.primaryKind`; `PrimaryKindCopy` gains `sectionTitle` and `researchLabelSubtitle`; label, glyph, `isListRoot`, `offered`, the dialog and FakeStore's counts read them; `researchLabelSubtitle(section:)` and the per-section arms are deleted. The old D-12 (an interim glyph) is gone with it.

### M-2 · blocker · Fourth hand-written copy of the per-kind reader skeleton
**Answer:** Fixed — D-13: `readerOf[H Row]` builds every `readerByKind` entry and `checkFinished` is the check of Person, Event and Organization (Place keeps `checkPlace`). STEP-1 moves the three kinds first. The list trio is S17-09's (its M-1).

### M-3 · blocker · The "titled by its first kept name" rule copied in Go and drifting in Swift
**Answer:** Fixed — D-2: `keptNamesTitleSource`, `keptNamesTitle`, `keptNamesListKey` in Go and `KeptNames` in Swift, read by Place and Organization; `organizationTitle` and `organizationListKey` are not added.

### M-4 · major · The organization's type line is put together in three places
**Answer:** Fixed — D-7: `OrganizationTypeDisplay.line`, read by the page, `ConclusionSummaryDisplay.secondary` and S17-09's row.

### M-5 · major · Event's gallery copy and a dead picture field
**Answer:** Fixed — D-6: `ConclusionDetailGallery.none(fallbackMark:)` with `choose` nil; D-1 drops `PictureImageFileID` (`LeadPicture()` returns nil).

### M-6 · minor · `Summaries.Organization(id)` has no caller
**Answer:** Fixed — removed; Next adds gives it to S17-10 with its first caller.

### M-7 · minor · The brief's inventory names a Place-private type
**Answer:** Fixed — the brief's Type line row names `ConclusionDetailTextLine`.

### M-8 · nit · Temporary glyph and repeated text
Logged. The glyph went with M-1.

### X-1 · blocker · An existing Go test fails once organization is a Built summaries kind
**Answer:** Fixed — Current state "Tests that break"; STEP-1 adds `inputs_test.go`; T-9 adds a household to `buildInputsWorld`. `promotealign/perf_test.go` loops the Built kinds but only logs: named under "Most likely to break".

### X-2 · blocker · `GetWorkspaceNavCounts` breaks `conclusionCounts`
**Answer:** Fixed — STEP-2 gives `conclusionCounts` an `organizations` argument; T-10.

### X-3 · major · The header thumbnail's `withImage` and lead copy
**Answer:** Fixed — D-6 builds the thumbnail with the memberwise init; no `withImage` or lead copy.

### X-4 · major · "Mark with no colors" is ambiguous
**Answer:** Fixed — D-6: `colors` nil, as Place.

### X-5 · major · The type line on a mixed type
**Answer:** Fixed — D-7: the rank-1 term; T-8 checks it.

### X-6 · major · L10n symbol names and wiring choices
**Answer:** Fixed — the Strings table has a Symbol column; the research label subtitle is D-12's; `goneNotice` keeps its `default` (macOS Section row).

### X-7 · major · STEP-4 and STEP-5 specifics
**Answer:** Fixed — the shared line and row step now comes first (STEP-4); STEP-5 says how it lands before the page; D-8 keeps `namesRow` as a one-line call.

### X-8 · minor · Path and symbol details
**Answer:** Fixed — the `L10n.swift`, `WorkspaceDestinationHost.swift` and `completed.md` paths, and `PropertyTermDisplay.name(_:propertyKey:)`.

### X-9 · minor · Choices left to the implementer
**Answer:** Fixed — `fixture.organization(art, typ, names...)` and how T-1 makes label-only and bare handles; `SeededPropertyKey.organizationType` raw value; the stale `WorkspaceSection` comment is in Deletes. `PictureImageFileID` went with M-5; `organizationTitle` with M-3.

### X-10 · minor · Docs-step wording
**Answer:** Fixed — STEP-7 no longer names the two skills.

## Round 2

One fresh reviewer (sonnet) checked every round-1 answer against `main` @ `84c3947`: all hold. It built D-13's `readerOf` and `checkFinished` on a scratch copy of the package (`go vet` clean, the package's tests pass) and found every caller of the D-2 renames and of `choose`. No blocker.

### R2-1 · minor · STEP-1's file list misses a caller of a renamed function
**Answer:** Fixed — STEP-1 adds `placechains.go`.

### R2-2 · minor · Small choices D-6 and D-12 leave open
**Answer:** Fixed — D-6 gives `.none` the pictures section words; D-12 gives the dialog's fallback and the one arm naming the Conclude cases; T-9 names the `inputsWorld` field.

### R2-3 · minor · STEP-5's file list misses a test file
**Answer:** Fixed — STEP-5 adds `WorkspaceSidebarSectionsTests.swift`.

## Cost
Plan: 4,943 words at round 1, 5,330 after round 1's answers (check-plan-docs info line). The user's descriptor rule and the shared reader added D-12 and D-13.

| Round | Reviewer | Model | Tokens |
| --- | --- | --- | --- |
| 1 | maintainability | opus | 218k |
| 1 | executability | sonnet | 187k |
| 2 | maintainability + executability | sonnet | 172k |
