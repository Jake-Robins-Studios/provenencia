# Review — S17-02 App kind colors from the engine

**Verdict:** pending — Ready with changes
**Rounds:** 1. **Reviewers:** maintainability (opus), executability (sonnet)

## To user
- None yet.

## Writer's own calls
- D-2: the band becomes a presentation token on the wire (`band_token = 15`), not a name Swift derives from the chip token.
- D-3: the never-set `edge_from_token` / `edge_to_token` fields are deleted and reserved.
- D-4: a missing or unknown token draws neutral per role (ink `textPrimary`, tint `surfaceSunken`, line `borderDefault`, chip `surfaceCard`, band `surfaceSunken`).
- D-9: the Evidence graph shows its progress view until the subject vocabulary has loaded; a failed read draws neutral kind colors.
- `CatalogConnectRule.productMatrix` leaves the scope entry (it carries no color); S17-04 updates it with the organization bridges. Map scope entry changed to match.

## Round 1

### X-1 · blocker · T-6 "no presentations" expectation contradicts D-8's source
`typesInPaletteOrder` sorts loaded types with no presentation by key (event, person, place); only a missing snapshot gives the `allCases` order. How the test injects presentations is unsaid.
**Answer:** Fixed — T-6 names `FakeStore.subjectTypesByProject` and `subjectTypePresentations`, expects `[.place, .person, .event]` after `prepare()` and `[.person, .event, .place]` before it (no snapshot).

### X-2 · major · T-4 relationship case conflicts with D-5's bridge ink
**Answer:** Fixed — AC-1.2 and T-4 say relationship (bridge) keeps `textMuted` ink with person tint, line, chip and band; source (reification) is all person.

### X-3 · major · The test presentation helper's new shape is unspecified
**Answer:** Fixed — Codebase fit adds `CatalogSubjectTypePresentation.fixture(_:role:sort:family:)` in `CatalogFixtures.swift`, replacing the private `PropertiesModelTests` helper; STEP-2 names it.

### X-4 · major · STEP-2 and STEP-3 edit Swift with no Swift check
**Answer:** Fixed — both checks add `xcodebuild build-for-testing`.

### X-5 · major · No stop condition for missing proto tooling
**Answer:** Fixed — §11 stops on a generator that cannot run; no hand-edited generated files.

### X-6 · minor · `completed.md` path is ambiguous
**Answer:** Fixed — STEP-6 names `docs/deployment-plan/spike-17/completed.md`.

### X-7 · minor · Small choices left open
**Answer:** Fixed — `neutral` is `static let` on the struct; D-5 states `ink` returns `textPrimary` for nil; D-6 names the `presentations[kind.rawValue]` lookup; D-7 names `kindMark`; T-4 compares through `PVPainter.color(_:in:)`; T-2 strips the `Chip` suffix; T-7 queries `propertiesKey` first. A palette test for a type missing from the snapshot is not added: D-8's append is covered by the no-snapshot case.

### X-8 · minor · New test file registration
**Answer:** Declined — `ProvenenciaTests` is a synchronized Xcode folder (`PBXFileSystemSynchronizedBuildFileExceptionSet`), and `check-guidance-names.py` already checks membership exceptions; `xcodebuild test` fails if the file is not built.

## Cost
Plan: 3,671 words at round 1, 3,890 after the executability answers (check-plan-docs info line).

| Round | Reviewer | Model | Tokens |
| --- | --- | --- | --- |
| 1 | maintainability | opus | pending |
| 1 | executability | sonnet | 119k |
