# Review — S20-12 Record places come from the kind list

**Verdict:** pending round 2
**Rounds:** 1 so far. **Reviewers:** maintainability (opus), executability (sonnet)

## To user
- None.

## Writer's own calls
- `PlaceID` is deleted and `WorkspacePresentationID` becomes the place's identity (D-3), inside this PR rather than as a preparatory PR: the two enums are 1:1 in every spec, and merging them removes a hand `allCases` this PR would otherwise add.
- `CatalogQueryKey.Kind` nests its 22 other kinds in `Kind.Fixed` (D-1, D-2), touching every descriptor arm by one token, so `allCases` stays compiler-listed.
- The kind → list-type map lives on the view side (`ConclusionKindPages.swift`) and the query registry opens it (D-9, D-10), rather than a second kind → row arm in Session.
- The gone notice of Event, Place and Organization stays the generic line (nil in the copy), as today.

## Round 1

### M-1 · blocker · Hand-written `CatalogQueryKey.Kind.allCases` is an unguarded list on the invalidation path
`invalidations(by:)` walks `Kind.allCases`; a fixed kind missing from a hand list would compile and silently skip invalidation, and every guard test reads the same list. Better shape: a nested payload-free `Fixed: CaseIterable`.
**Answer:** Fixed — D-1, D-2; §6 macOS sketch; T-5 counts `Fixed.allCases` plus the kinds; STEP-4 updates the `CatalogQueryKey` comment and `add-workspace-place` §3.

### M-2 · blocker · Three parallel enums hold one place identity
`PlaceID` and `WorkspacePresentationID` are 1:1 in every spec; `PlaceID` is read by a debug print and tests; `WorkspaceDestinationKind` is a hand mirror only tests read.
**Answer:** Fixed — D-3 (PlaceID and `placeID` go; presentation is the identity; no `CaseIterable`; `allPresentations()`), D-4 (mirror goes); STEP-4 rewrites `add-workspace-place`'s checklist and §2.

### M-3 · major · Kind → list map and list → kind can disagree untested
**Answer:** Fixed — D-8 makes the list's kind its row's; T-6 asserts `kind.listKind.primaryKind == kind`; Edges lists it.

### M-4 · major · STEP-7 misses comments this PR makes false, and the new row drops two entries
**Answer:** Fixed — STEP-4 lists each comment; the row names the `PrimaryKindCopy` static and the `PVKindColorSet` case.

### M-5 · minor · The generic gone line is stored in four places
**Answer:** Fixed — D-7: `goneNotice` is optional; nil reads the one fallback.

### M-6 · minor · The cache layer reads a SwiftUI feature map to learn its row type
**Answer:** Fixed in part — D-8 puts the kind on the row, so the row type is the source of truth. Declined the kind → row arm in Session: it would be a second kind → type map beside `listKind`, two lists that can disagree; the registry opens the one map (D-10).

### M-7 · minor · Next adds omits S20-26
**Answer:** Fixed — Next adds and Out name S20-26 (`deletedRows` goes once into `conclusionList(kind:list:)`); the map's shared-files line names `CatalogQueryRegistry.swift`'s `conclusionList` for S20-12 and S20-26.

### X-1 · blocker · STEP-2 and STEP-4 leave the app uncompilable
**Answer:** Fixed — steps reordered: STEP-1 and STEP-2 are additive and build; STEP-3 changes app and tests together, with one full-suite check.

### X-2 · blocker · The `rg` cannot print no hit with the listed substitutions
**Answer:** Fixed — AC-3.1 is scoped to `macos/App` (as the map's Check) and adds `PlaceID`; D-13 lets test names and labels keep their words; STEP-3 gives a perl script that handles multi-line builder calls, factories with nested parentheses, and bare place cases in every test file (dry-run on a copy of the tests left no old name).

### X-3 · major · `allCases` order stated two ways
**Answer:** Fixed — D-12 (spec order, `flatMap`); presentations lose `allCases`; D-1 states `Kind.allCases` order.

### X-4 · major · Host rewrite under-specified
**Answer:** Fixed — §6 macOS gives both host arms and the spec bodies. No fallback is planned for implicit existential opening: the Stop condition sends it back to planning.

### X-5 · major · Edits implied but not stated
**Answer:** Fixed — D-6 gives `offered(by:)`'s body; STEP-1 places `goneNotice` after `researchLabelSubtitle`; §6 gives `conclusionSpecs`.

### X-6 · major · Version bump and docs have no step
**Answer:** Fixed — STEP-4 does the bump with full paths and a Go check.

### X-7 · minor · Tests not fully specified
**Answer:** Fixed — T-3 says the fixed `switch` stays and a loop adds the kinds; T-2 is substituted.

### X-8 · minor · Checks could not run on Linux
**Answer:** Declined — the implementer runs on the Mac (`scripts/test.sh swift`), as every Swift PR in this spike.

Map drift noted by the executability reviewer: the map's shared-files line listed `WorkspaceLocationLabels.swift` for S20-12, which this plan does not touch. **Fixed** in the map.

## Cost
Plan: 4,087 words at round 1, 4,369 after the fixes (check-plan-docs info line).

| Round | Reviewer | Model | Tokens |
| --- | --- | --- | --- |
| 1 | maintainability | opus | 172k |
| 1 | executability | sonnet | 131k |
