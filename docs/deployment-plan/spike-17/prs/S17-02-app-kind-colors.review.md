# Review — S17-02 Kind colors keyed by type

**Verdict (re-plan):** Fits — Ready with changes (round 2), all answered
**Re-plan rounds:** see "Re-plan" below. First plan: Fits — Ready with changes (round 1 Reshape answered by the user), 2 rounds; superseded by the re-plan (user, 2026-12-01)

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

## Re-plan (2026-12-01)

The user stopped the shipped first plan after hand-off: every subject type is compiled and the card already carries its type key, so the engine need not send any color. Decision (user, 2026-12-01): Swift owns the color sets keyed by type key; no color on the wire; Source's Properties strip draws neutral (user picked from neutral or person ink). Ship log: `S17-02-app-kind-colors.ship.md`.

### To user
None — both product calls (no engine color; Source neutral) were answered before writing.

### Writer's own calls
- D-2: the lookup is `PVKindColors.init(typeKey:)` in `PVColor.swift`, on the design-system type, as `PVMarkKey.init?(subjectTypeKey:)` is.
- D-3: `PVKindColorSet` is a design-system table, not wire vocabulary; it is pinned by a Swift test to `EvidencePrimaryKind` (already pinned to Go), and drops out of `macos-client.mdc`'s wire-vocabulary list.
- D-5: the card's and Promote tile's presentation plumbing goes, with `PropertiesSnapshot.presentation(forKey:)`.
- D-6, D-7: Promote's load and the graph gate return to `main`.
- Proto field 15 is dropped, not reserved: it never reached `main`.

### Re-plan round 1

**M-1 / X-1 · blocker · Map rule "Four kind colors are drawn as a set" still said the engine names the set.** **Answer:** Fixed — map line 94 reworded ("Swift owns the colors, keyed by type key"); DoD sweep widened to `docs/deployment-plan/spike-17/*.md`.

**M-2 · blocker · `PVKindColorSet` would spell the primary kinds a second time against `macos-client.mdc` "spelled once".** **Answer:** Fixed — D-3: `PVKindColorSet` is a design-system table keyed by type key (like `PVMarkKey`), not wire vocabulary; no Go row; T-1 pins it to `EvidencePrimaryKind`; STEP-3 removes it from the rule's list. Not a bend: the rule governs wire vocabulary, and the one Swift spelling stays `EvidencePrimaryKind`.

**M-3 / X-3 · major · The card's `presentation` value becomes dead (and needlessly changes every card's Equatable model when the Properties read lands).** **Answer:** Fixed — D-5 and Deletes remove `Placed.subject`'s value, `ghost(_:presentation:)`, `EvidenceCardView.subject`'s parameter, `EvidenceGraphModel.presentation(for:)` and `PropertiesSnapshot.presentation(forKey:)`; §4 Cards row and STEP-2 name the test call sites.

**M-4 · major · Resolver in a Properties-named feature enum, unlike its precedent.** **Answer:** Fixed — D-2 puts `init(typeKey:)` on `PVKindColors`; `PropertiesTypeChrome` keeps only `ink` (bridge rule).

**M-5 · minor · `LayerColors` has no staging user.** **Answer:** Fixed — dropped with the Go row (D-3).

**M-6 · minor · Leftover helper and `subjectvocab.go:89` comment.** **Answer:** Fixed — Deletes names `KindColorsTests.presentation(_:role:colorSet:)`; §6 Go core gives the line-89 comment; sweep covers "color set" in comments.

**M-7 / X-2 · major · Plan header said Landed.** **Answer:** Fixed — Status `Draft`, then `Planned` at the verdict.

**X-4 · major · AC-1.4 has no automated test.** **Answer:** Fixed — AC-1.4 says manual check 7 only, with the reason.

**X-5 · minor · Replacement call sites for `colors(for:)` unnamed.** **Answer:** Fixed — §4 Graph row lists them and their new form.

**X-6 · minor · Parity row details.** **Answer:** Fixed by removal — no Go row (D-3).

**X-7 · minor · Swift check command, `rg` glob, Promote diff check.** **Answer:** Fixed — STEP-2 gives the `xcodebuild -only-testing` command, `--glob '!**/Generated/**'`, and "diff is empty".

**X-8 · minor · Test helper, `PVColor` comments, no-op rule line, "still gone" wording.** **Answer:** Fixed — §6 macOS gives the comment text; STEP-3's rule line now removes the entry; Deletes says what the PR deletes relative to `main`.

**X-9 · minor · Manual checks not runnable in a dry run.** **Answer:** Fixed in part — check 1 names what to compare; the checks stay manual (the user runs app checks).

### Re-plan round 2

Both reviewers confirmed every round-1 answer against the code. No new blocker.

**X-1 · minor · `init(typeKey:)` in the struct body would remove the memberwise init.** **Answer:** Fixed — D-2 puts it in an `extension PVKindColors`.

**X-2 · minor · STEP-3's SKILL.md text dropped the `seedBindings` sentence.** **Answer:** Fixed — STEP-3 keeps it.

**X-3 · minor · Sweep ambiguous against map prose about S17-03's palette.** **Answer:** Fixed — DoD sweeps "color set" in Go and Swift comments only.

**N-1 · minor · `ink` read the key off the presentation.** **Answer:** Fixed — D-4 keeps `main`'s `ink(typeKey:presentation:)`; callers pass `type.key`; T-3 adds `"person"` with nil → person ink.

**N-2 · minor · Map line 76 said the mark comes from the engine; no view reads `iconSymbol`.** **Answer:** Fixed — the line now says the mark comes from `PVMarkKey(subjectTypeKey:)`.

**N-3 · nit · T-1 anchors on `EvidencePrimaryKind.allCases`, which S17-17 may open.** **Answer:** Fixed — S17-17's scope entry says T-1 anchors on its descriptor list if it replaces the enum.

**M-2 precedent note (round 2):** `PVMarkKey` keeps its own Go row while `PVKindColorSet` is pinned through `EvidencePrimaryKind`. Logged as the writer's call above; drift still fails a test.

## Cost
Re-plan: 3,270 words at round 1, 3,459 at the verdict (check-plan-docs info line).
Plan: 3,671 words at round 1, about 4,000 at the verdict (check-plan-docs info line).

| Round | Reviewer | Model | Tokens |
| --- | --- | --- | --- |
| 1 | maintainability | opus | 140k |
| 1 | executability | sonnet | 119k |
| 2 | maintainability | opus | 161k |
| 2 | executability | sonnet | 130k |
| R1 | maintainability (re-plan) | opus | 130k |
| R1 | executability (re-plan) | sonnet | 109k |
| R2 | maintainability (re-plan) | opus | 132k |
| R2 | executability (re-plan) | sonnet | 105k |
