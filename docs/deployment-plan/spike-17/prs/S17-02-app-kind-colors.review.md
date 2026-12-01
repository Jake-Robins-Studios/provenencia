# Review — S17-02 App kind colors from the engine

**Verdict:** Fits — Ready with changes (round 1: Reshape, answered by the user)
**Rounds:** 2. **Reviewers:** maintainability (opus), executability (sonnet)

## To user
- **M-2 (Reshape): one color set name per kind instead of five role tokens.** Answered (user, 2026-12-01): the engine names the entity's set; the overall color and its five variations belong to Swift. The test of the boundary: a theme picked in the app changes Swift only. Working rules "kinds are data" and "Four kind colors are drawn as a set" reworded in the map.

## Writer's own calls
- D-1: proto fields 4–9 (four role tokens and the never-set edge tokens) are reserved, replaced by `color_set = 15`.
- D-4: an unknown or missing set draws `PVKindColors.neutral` (ink `textPrimary`, tint `surfaceSunken`, line `borderDefault`, chip `surfaceCard`, band `surfaceSunken`).
- D-11: the Evidence graph shows its progress view until the subject vocabulary has loaded; a failed read draws neutral kind colors.
- `CatalogConnectRule.productMatrix` leaves the scope entry (it carries no color); S17-04 updates it with the organization bridges. Map scope entry changed to match.

## Round 1

The executability answers (X-#) cite the plan before the M-2 reshape; IDs and the band, token-family and per-role items in them are superseded by the reshaped D-1 to D-13 and T-1 to T-8.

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

### M-1 · blocker · The exact-set parity row breaks S17-03's planned order
S17-03 declares organization's colors before S17-04 seeds a type that uses them; an exact set derived from `seedTypes` would fail.
**Answer:** Fixed — D-2 declares `colorSets` in `subjectvocab`, separate from the seed; T-2 checks each seed row against it; T-1 pins it exactly to `PVKindColorSet`.

### M-2 · major (Reshape) · Five role tokens per type carry one fact
**Answer:** To user → accepted (2026-12-01). D-1, D-4, D-13 rewritten: `color_set` on the wire, `PVKindColorSet` / `PVKindColors` in `PVColor.swift`, 3 parity entries. The band field, T-2's family check and the per-role unknown state are gone.

### M-3 · blocker · `paletteKinds` adds a third palette rule
**Answer:** Fixed — D-10: `PropertiesSnapshot.placeableTypesInPaletteOrder` filters on the engine's `placeable`; the composer and `paletteKinds` read it; the `placeable` Out line is gone. T-6 added.

### M-4 · major · The resolver lives in one feature; neutral ink twice
**Answer:** Fixed — D-5, D-6: `PropertiesTypeChrome.colors(presentation:)` in `SubjectTypeChrome.swift` is the one resolver, `ink` reads it, `EvidenceSubjectKindStyle` is deleted.

### M-5 · minor · `PromoteModel.presentation(for:)` copies a lookup
**Answer:** Fixed — D-8: `PropertiesSnapshot.presentation(forKey:)` is the one lookup.

### M-6 · minor · `PVColor.subjectKind(_:)` only forwards
**Answer:** Fixed — gone with the reshape; callers use `PVKindColorSet(rawValue:)` inside the resolver.

### M-7 · nit · `warmSourceKeys()` would also wait for properties
**Answer:** Fixed — D-9 renames it `warmPageKeys()`.

## Round 2

### X-1 · major · The Promote tile has no stated way to read the vocabulary
**Answer:** Fixed — D-8 names `session.queryHandle(propertiesKey)?.value`, as `EvidenceGraphModel.fieldsSnapshot`; nil draws neutral.

### X-2 · major · Palette with an empty or bare snapshot is unspecified
**Answer:** Fixed — D-10: no snapshot, or one with no placeable type, gives `allCases`; T-8 adds the `PropertiesSnapshot.empty` case.

### X-3 · minor · Fixture's other fields
**Answer:** Fixed — Codebase fit row lists them, copied from the helper it replaces.

### X-4 · minor · STEP-4 is large
**Answer:** Fixed — STEP-4 orders the work resolver, graph callers, Promote. The single build check stays: the model change and its readers cannot build apart.

### X-5 · minor · Edge and rubber-band signatures
**Answer:** Fixed — D-7: `let`, no default.

### X-6 · minor · Map row scope is stale
**Answer:** Fixed — the map row now reads the color-set design, in the planning commit.

### X-7 · nit · Documentation anchors
**Answer:** Fixed — STEP-6 points at the `DesignSystem/Tokens/` table row (line ~113 of `design-system-layers.md`).

### Maintainability round 2 · verdict Fits, no new blocker
Notes below blocker, answered:
- Each primary kind's own set is unguarded. **Fixed** — T-2 checks every `vocabkey.PrimaryKinds()` kind's seed type names its own key as its set.
- "Placeable" means two things in `EvidenceGraphModel` (private `placeableTypes`). **Declined** — a rename of code this PR does not otherwise change; S17-17 reshapes that model.
- Fixture shape differs from `CatalogFixtures.swift`'s free functions. **Fixed** — `catalogSubjectTypePresentation(...)`.
- The icon precedent is weaker than stated (`PVMarkKey(subjectTypeKey:)` ignores `iconSymbol`). **Fixed** — §4 Precedent reworded. The icon itself is older debt outside this PR.

## Cost
Plan: 3,671 words at round 1, about 4,000 at the verdict (check-plan-docs info line).

| Round | Reviewer | Model | Tokens |
| --- | --- | --- | --- |
| 1 | maintainability | opus | 140k |
| 1 | executability | sonnet | 119k |
| 2 | maintainability | opus | 161k |
| 2 | executability | sonnet | 130k |
