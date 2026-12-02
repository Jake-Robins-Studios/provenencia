# S17-02 — Kind colors keyed by type

**Status:** Landed in [#1085](https://github.com/Jake-Robins-Studios/provenencia/pull/1085) (2026-12-01)
**Landed:** The graph's duplicate type keys keep the first type instead of trapping, and `paletteKinds` lists each kind once. The graph's private `placeableTypes` is `primaryAndBridgeTypes`, since it holds the primary and bridge types, not the engine's placeable ones. The test helper `colorKey` moved from `CatalogFixtures.swift` to a new `ColorFixtures.swift`, and `PVListTests` reads colors through it. Otherwise no differences.
**Spike / slice:** Spike 17 · Slice 1 — Kinds as data
**Map row:** [`../deployment-plan.md`](../deployment-plan.md#pr-map)
**Brief:** — (no chrome change except one color: the Source strip's type name on the Properties page draws neutral ink, user 2026-12-01; no layout)
**Board:** —
**Depends on:** —
**Blocks:** S17-03, S18-38
**Branch:** `s17-02-app-kind-colors`
**Version bump:** patch — a refactor with no new feature; the subject type presentation reply loses its color fields, and the app and the dylib ship together ([`docs/versioning.md`](../../../versioning.md)). The branch already bumped to 0.63.7; keep it
**Skills to load:** [`add-seeded-vocabulary`](../../../../.agents/skills/add-seeded-vocabulary/SKILL.md), [`add-ffi-handler`](../../../../.agents/skills/add-ffi-handler/SKILL.md), [`add-ui-component`](../../../../.agents/skills/add-ui-component/SKILL.md), [`add-swift-test`](../../../../.agents/skills/add-swift-test/SKILL.md)
**Rules that bind:** `.cursor/rules/go-tests.mdc`, `.cursor/rules/macos-client.mdc`, `.cursor/rules/swift-tests.mdc`, `.cursor/rules/design-system-layers.mdc`
**Context:** working rules "Organization is a fourth primary kind, and kinds are data" and "Four kind colors are drawn as a set" ([map](../deployment-plan.md#kinds-and-vocabulary)); [`seeded-vocabulary.md`](../../../seeded-vocabulary.md) (presentation is compiled, not stored); [`design-system-layers.md`](../../../design-system-layers.md)
**Planned:** 2026-12-01 (re-plan) against branch `s17-02-app-kind-colors` @ `7d7eca649` (draft #1085), cut from `main` @ `05b8affe3`. The branch holds the first plan's code; this plan says what changes from it
**Review:** [`S17-02-app-kind-colors.review.md`](S17-02-app-kind-colors.review.md) — re-plan: Fits — Ready with changes, answered; 2 rounds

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

Swift's design system owns one color set per primary kind (person, event, place), keyed by the subject type key the engine already sends on every card, row and type. The engine sends no color information. Any type key without a set draws neutral, never person. A Swift test fails when `PVKindColorSet` and `EvidencePrimaryKind` (Swift's one spelling of the engine's kinds, pinned to Go) differ. The Evidence graph palette offers the engine's placeable kinds in `PaletteSort` order, by the same rule the citation composer uses.

**Why now.** S17-03 redraws the sets and adds organization's tokens; S17-04 makes organization primary and adds its set. With this PR each is one `PVKindColorSet` case, not a case in feature code or a field on the wire.

**What stays.** Every primary kind's color values: `PVColor.subjectPerson*` and its siblings keep their names and values (S17-03 changes them). Bridges draw as today: graph edges fade from the primary's ink to neutral, Properties strips are muted. `EvidencePrimaryKind` and its copy switches stay (S17-17).

**What the branch already has.** The first plan's code is on the branch (§4). This plan keeps its design-system types, its palette rule and its shared test helper, and takes out the engine-named color set, the waits it needed and the presentation plumbing that only fed colors.

## 2. User stories

**US-1.** As a researcher, every kind is drawn in the colors it had before, except the Source strip on the Properties page.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-1.1 | Person, event and place cards, edges, rubber band, palette tools, create form and Promote tiles | Ink, tint, line, chip and band equal `PVColor.subjectPerson*`, `subjectEvent*`, `subjectPlace*`, as on `main` |
| AC-1.2 | Properties strips | Bridges (relationship, participation, location, place relationship) `textMuted`; person, event, place their kind ink; Source `textPrimary` (user, 2026-12-01) |
| AC-1.3 | Graph palette with the seeded `PaletteSort` (person 0, event 1, place 2) | Tools read Person, Event, Place, as today |
| AC-1.4 | A graph opens | Cards draw in their kind colors from the first frame; the graph shows no progress view for the Properties read. Manual check 7 only: the condition lives in a view body no unit test reaches |

**US-2.** As the app, a type key names its colors; nothing else does.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-2.1 | Type key `source`, `relationship`, `organization` or `""` | All five roles draw `PVKindColors.neutral` |
| AC-2.2 | `EvidencePrimaryKind` gains a case with no `PVKindColorSet` case (S17-04 adding organization) | `KindColorsTests.everyPrimaryKindHasASet` fails |
| AC-2.3 | Seed `PaletteSort` place 0, person 1, event 2 (test fixture) | Palette tools read Place, Person, Event |
| AC-2.4 | `GetPropertiesWorkspace` | `SubjectTypePresentation` has no color field: fields 4–9 reserved, no field 15 |

## 3. Scope

| In | Covered by |
| --- | --- |
| The engine sends no color: `ColorSet`, `colorSets`, `ColorSets()`, proto field 15 and the "subject color sets" parity row go | STEP-1, AC-2.4 |
| `PVKindColors(typeKey:)` in the design system is the one lookup; every caller passes the kind's type key | STEP-2, AC-1.1, AC-1.2, AC-2.1 |
| Swift test pinning `PVKindColorSet` to `EvidencePrimaryKind` | STEP-2, AC-2.2 |
| The waits and plumbing the engine-named set needed go: graph gate, Promote's Properties await, the fake hold, card and Promote presentations | STEP-2, AC-1.4 |
| Palette rule (`placeableTypesInPaletteOrder`, `paletteKinds`) kept as built | STEP-2, AC-1.3, AC-2.3 |
| Docs and the map | STEP-3 |

| Out | Home |
| --- | --- |
| New color values; organization's tokens | S17-03 |
| The `organization` case in `PVKindColorSet` | S17-04, with the kind (written into its scope entry by this plan) |
| Per-kind copy, marks, Promote sections | S17-17 |
| A notice when the Properties read fails on graph open | Not planned: the graph's colors no longer read it |
| `FakeStore` reading a Go-written presentation fixture | S18-38 |

## 4. Current state

At the branch head. Rows marked **main** say what `main` had where the branch changed it.

| Area | Where | Today on the branch | Wrong for this plan |
| --- | --- | --- | --- |
| Registry | `core/database/subjectvocab/registry.go` `colorSets`, `ColorSets()`, `presentation.ColorSet`; `subjectvocab.go` `Presentation.ColorSet` (line 89–93), `typeInfoFromSeed` | Each seed type names a set | Goes |
| Registry test | `subjectvocab_test.go` "registry presentation and connect rules" (~line 95–115) | Checks every `ColorSet` is declared and each primary kind names its own | Goes |
| Wire | `api/proto/engine.proto` `SubjectTypePresentation` | `reserved 4 to 9` and names; `string color_set = 15` | Field 15 goes. It never reached `main`, so it is not reserved |
| Handler | `api/ffi/handlers/subject_defs.go` `subjectTypePresentationProto` (line 315); `subject_defs_test.go` (~line 160–172) | Sets and checks `ColorSet` | Goes |
| Parity | `api/ffi/swift_vocabulary_test.go` row "subject color sets" (line 611), `swiftColors` (line 55) | `PVKindColorSet` vs `subjectvocab.ColorSets()` | Both go (D-3) |
| Swift model | `GenealogyStore.swift` `CatalogSubjectTypePresentation.colorSet` (line 1242); `GoStore.swift` `mapSubjectTypePresentation` (line 2730) | Carries the set | Goes |
| Fake | `FakeStore.swift` `syntheticPresentation` (~line 2733); `getPropertiesWorkspaceHold` (lines 364, 3149) | Sets `colorSet` by family; a hold for one test | Both go. **main** had token fields here |
| Design system | `macos/App/DesignSystem/Tokens/PVColor.swift` `PVKindColors`, `neutral`, `PVKindColorSet` (~line 182–235) | Comments say the engine names the set | Gains `init(typeKey:)`; comments reworded |
| Resolver | `Features/Catalog/SubjectTypeChrome.swift` `PropertiesTypeChrome.colors(presentation:)`, `ink(presentation:)`; callers `PropertiesView.swift` 170, 581, 933 | Reads `presentation.colorSet` | `colors` goes; `ink` takes `typeKey:` again (**main**: `ink(typeKey:presentation:)`) |
| Cards | `EvidenceCanvasCard.swift` `Placed.subject(_, CatalogSubjectTypePresentation?)`, `ghost(_:presentation:)` (line 34–39); `EvidenceCardView.swift` `subject(_:presentation:card:painter:)` (100–139); `EvidenceGraphView.swift` 1031, 1060 | The presentation reaches the card only to pick colors; every other match binds it `_` | Plumbing goes; colors from `placed.kind.rawValue` |
| Graph | `EvidenceGraphEdgeLayer.swift` `presentations` (lines 14, 78, 135, 153, 173); `EvidenceGraphView.swift` 818, 831; `EvidenceGraphModel.swift` `presentationByKind` (103), `presentation(for:)` (343), `colors(for:)` (349); callers `EvidenceGraphPalette.swift:43`, `EvidenceGraphView.swift` 390, 406 | Colors through presentations | All become `PVKindColors(typeKey: kind.rawValue)` |
| Graph gate | `EvidenceGraphView.swift` `EvidenceGraphView.body` (~line 54–59) | Waits on `fieldsHandle.hasValue \|\| reading.noticeError` | **main**: draws once both handles exist. Back to `main` |
| Promote | `PromoteView.swift` `PromoteKindTile.presentation` (655), `kindMark` (338); `PromoteModel.swift` `presentation(for:)` (109), `warmPageKeys()` (455) | Tile reads a presentation; load awaits Properties | **main**: `PromoteModel.swift` identical to the target. Back to `main` |
| Snapshot | `PropertiesSnapshot.swift` `presentation(for:)`, `presentation(forKey:)`, `placeableTypesInPaletteOrder` (~40–52) | `forKey` serves the two deleted lookups | `forKey` goes; `presentation(for:)` back to `main`'s body; `placeableTypesInPaletteOrder` stays |
| Tests | `KindColorsTests.swift` (helper `presentation(_:role:colorSet:)` line 28); `PropertiesModelTests.swift` `typeInkReadsTheColorSet` (212); `PromoteModelTests.swift` `presentationReadsTheVocabulary` (~88), `theRowsWaitForTheVocabulary` (~105); `EvidenceGraphModelTests.swift` `paletteKindsFollowTheEngine` (~237), `.subject(placed, nil)` (2003); `EvidenceCardLayoutTests.swift` `.subject(p, nil)` (73, 208, 251, 273, 291), `.ghost(p, presentation: nil)` (249, 271, 284); `CatalogFixtures.swift` `catalogSubjectTypePresentation(colorSet:)` (132), `colorKey` | Built on `colorSet` and the plumbing | §8 |

**Precedent.** `PVMarkKey.init?(subjectTypeKey:)` (`macos/App/DesignSystem/Recipes/Marks/PVMark.swift:79`) draws a kind's mark from its type key on the design-system type itself; `PVKindColors(typeKey:)` follows it. `PromoteModel.swift` and `PropertiesSnapshot.presentation(for:)` return to `git show 05b8affe3:<path>`.

## 5. Decisions

| ID | Decision | Why | Rejected |
| --- | --- | --- | --- |
| D-1 | The engine sends no color information. `SubjectTypePresentation` keeps `reserved 4 to 9` and their names and drops `color_set`; `subjectvocab` has no color field or list (user, 2026-12-01) | The type key already says which kind; every type is compiled | An engine-named set |
| D-2 | `PVKindColorSet`'s raw values are primary kind type keys. `PVKindColors.init(typeKey: String)` *(new)*, in an `extension PVKindColors` below `PVKindColorSet` in `PVColor.swift` (the struct keeps its memberwise init), is `PVKindColorSet(rawValue: typeKey)?.colors ?? .neutral`, the one lookup; callers holding an `EvidencePrimaryKind` pass `kind.rawValue` | Design-system lookup on the design-system type, as `PVMarkKey(subjectTypeKey:)` | A Catalog feature helper; a wrapper on `EvidencePrimaryKind` |
| D-3 | `PVKindColorSet` is a design-system table keyed by type key, not wire vocabulary: no Go parity row. T-1 pins its raw values to `EvidencePrimaryKind`, which the "primary kinds" row already pins to `vocabkey.PrimaryKinds()` | One Swift spelling of the kinds, guarded once against Go | A second Go row with its own layer constant |
| D-4 | `PropertiesTypeChrome.ink(typeKey:presentation:)`, `main`'s signature: bridge role → `textMuted`; otherwise `PVKindColors(typeKey: typeKey).ink`. Its three `PropertiesView` callers pass `type.key`. Source draws `textPrimary` (user, 2026-12-01) | Only kinds have sets; colors never wait on a presentation | Reading the key off the presentation; a Source → person entry |
| D-5 | Every kind-colored graph and Promote view takes colors from its kind's type key. The presentations that only fed colors go (Deletes) | The type key is on each card, endpoint and row | — |
| D-6 | `PromoteModel.swift` returns to `main`'s file | Promote no longer needs the Properties read | — |
| D-7 | `EvidenceGraphView.body` returns to `main`'s condition: content once both handles exist | Colors no longer wait on the fields read; the palette shows `allCases` (the seed's order) until it lands | Keeping the gate |
| D-8 | Keep the palette rule as built: `placeableTypesInPaletteOrder`, `paletteKinds`, the composer reading it | Palette order is the engine's `PaletteSort`, still on the wire | — |
| D-9 | `catalogSubjectTypePresentation` drops `colorSet`; `colorKey` stays the one test color helper | Fixture follows the model | — |

**Rules this plan bends.** None. The map's working rules "kinds are data" and "Four kind colors are drawn as a set" are reworded in this planning commit (user, 2026-12-01); `.cursor/rules/macos-client.mdc` drops `PVKindColorSet` from its wire-vocabulary list (D-3).

## 6. Design

### Codebase fit

| New *(this PR adds)* | Kind | Closest existing | Why not reuse or extend it |
| --- | --- | --- | --- |
| `PVKindColors.init(typeKey:)` *(new)* | init | `PVMarkKey.init?(subjectTypeKey:)` | Same shape for colors |
| `KindColorsTests.everyPrimaryKindHasASet` *(new)* | test | "primary kinds" parity row | Pins the table to the one spelling, not to Go again |

**Builds on.** `PVKindColors`, `PVKindColorSet`, `placeableTypesInPaletteOrder`, `paletteKinds`, `colorKey` (all on the branch).
**Deletes.** Relative to the branch: `ColorSet`, `colorSets`, `ColorSets()`, `color_set = 15`, the "subject color sets" row and `swiftColors`, `CatalogSubjectTypePresentation.colorSet`, its `GoStore` mapping and `FakeStore` switch, `getPropertiesWorkspaceHold`, `PropertiesTypeChrome.colors(presentation:)`, `EvidenceGraphModel.colors(for:)`, `presentation(for:)` and `presentationByKind`, the edge layer's three `presentations`, `EvidenceCanvasCard.Placed.subject`'s presentation value and `ghost`'s `presentation:`, `EvidenceCardView.subject`'s `presentation:`, `PromoteKindTile.presentation`, `PromoteModel.presentation(for:)`, `warmPageKeys`, `PropertiesSnapshot.presentation(forKey:)`, the graph gate, the fixture's `colorSet`, `KindColorsTests.presentation(_:role:colorSet:)`, the tests §8 deletes. Relative to `main`, the PR also deletes the six token fields, `EvidenceSubjectKindStyle.swift` and the token switches (the branch already did).
**Next adds.** S17-03: new values and organization's tokens in `PVColor`. S17-04: `case organization` in `PVKindColorSet` beside the `EvidencePrimaryKind` case, which T-1 then requires. S17-17: Promote sections iterate `placeableTypesInPaletteOrder`.

### Reach

| New path or state | Destination | Checked |
| --- | --- | --- |
| Type key without a set | `PVKindColors(typeKey:)` | `neutral`; T-2 |
| Graph open before the Properties read lands | `EvidenceGraphContent` | Kind colors draw; palette `allCases`; T-4, manual 7 |

### Scale

None — each draw is one enum init; no list, write or cache changes.

### Edges

- **Assumptions.** Every primary kind has a set: T-1. Bridges never reach a color lookup on the graph: edges take the primary endpoint's kind (`strokePrimaryToBridge`).
- **Neighbors.** Source's strip changes from person ink to `textPrimary` (T-3, manual 4). Bridges stay `textMuted` (T-3).
- **Real data.** Over `seedTypes`: 8 types; person, event, place resolve; the other five draw neutral and only Source's strip shows it.
- **Untrusted size.** None — type keys are compiled.

### Schema

None.

### Go core

| Package | Change |
| --- | --- |
| `core/database/subjectvocab` | D-1 deletions; `Presentation` comment (line 89) reads "design-system names (icon) for kind chrome" |

### FFI

`api/proto/engine.proto`: drop `string color_set = 15;`. Handler stops setting it. Regenerate with `./scripts/generate-proto.sh`.

### macOS

| Building block | Component | Home | Notes |
| --- | --- | --- | --- |
| Kind color sets | `PVKindColorSet`, `PVKindColors`, `init(typeKey:)` | `PVColor.swift` | Comments: `neutral` is "drawn for a type key with no set"; `PVKindColorSet` is "a primary kind's colors, one bare `case` per kind, spelled as its type key; `KindColorsTests` keeps the cases equal to `EvidencePrimaryKind`" |
| Strip ink | `PropertiesTypeChrome.ink(typeKey:presentation:)` | `SubjectTypeChrome.swift` | D-4 |
| Every kind-colored view | callers in §4 | existing files | D-5 |

### Strings

None — no copy changes.

## 7. Steps

**STEP-1 — Engine sends no color**
Files: `registry.go`, `subjectvocab.go`, `subjectvocab_test.go`, `engine.proto`, generated `engine.pb.go` and `engine.pb.swift`, `subject_defs.go`, `subject_defs_test.go`, `swift_vocabulary_test.go`. Skills: `add-seeded-vocabulary`, `add-ffi-handler`.
Do: D-1; delete the parity row and `swiftColors` (D-3).
Check: `./scripts/generate-proto.sh` clean; `CGO_ENABLED=1 go test -tags fts5 ./core/... ./api/...` passes. The Swift target does not build until STEP-2; STEP-1 and STEP-2 land as one commit.

**STEP-2 — Swift reads colors from the type key**
Files: `GenealogyStore.swift`, `GoStore.swift`, `FakeStore.swift`, `PVColor.swift`, `SubjectTypeChrome.swift`, `EvidenceCanvasCard.swift`, `EvidenceCardView.swift`, `EvidenceGraphEdgeLayer.swift`, `EvidenceGraphView.swift`, `EvidenceGraphModel.swift`, `EvidenceGraphPalette.swift`, `PromoteView.swift`, `PromoteModel.swift`, `PropertiesSnapshot.swift`, `CatalogFixtures.swift`, `KindColorsTests.swift`, `PropertiesModelTests.swift`, `PromoteModelTests.swift`, `EvidenceGraphModelTests.swift`, `EvidenceCardLayoutTests.swift`. Skills: `add-ui-component`, `add-swift-test`.
Do: D-2, D-4 to D-9; the Deletes in §6; the comments in §6 macOS.
Check:
- `rg -n "colorSet|ColorSets|colors\(presentation:|colors\(for:|presentationByKind|presentation\(forKey:|warmPageKeys|getPropertiesWorkspaceHold|ghost\(.*presentation" macos/App macos/ProvenenciaTests --glob '!**/Generated/**'` prints nothing.
- `git diff 05b8affe3 -- macos/App/Features/Promote/PromoteModel.swift` is empty.
- `xcodebuild test -project macos/Provenencia.xcodeproj -scheme Provenencia -destination 'platform=macOS' CODE_SIGNING_ALLOWED=NO -only-testing:ProvenenciaTests/KindColorsTests -only-testing:ProvenenciaTests/PropertiesModelTests -only-testing:ProvenenciaTests/EvidenceGraphModelTests -only-testing:ProvenenciaTests/EvidenceCardLayoutTests -only-testing:ProvenenciaTests/PromoteModelTests` passes.

**STEP-3 — Docs**
Files and lines:
- `macos/App/DesignSystem/README.md:34`: "`PVKindColorSet` (a primary kind's colors, keyed by its type key) and `PVKindColors` (its five roles)".
- `docs/design-system-layers.md:113`: "a kind's colors are the `PVKindColorSet` for its type key".
- `macos/App/DesignSystem/Recipes/Marks/MARKS.md:55`: "(the kind's `PVKindColorSet`, by type key)".
- `.agents/skills/add-seeded-vocabulary/SKILL.md:64–66`: "Capabilities and presentation (icon, palette order) stay in the compiled `subjectvocab` registry (not SQL columns). Colors are Swift's: a new primary kind needs a `PVKindColorSet` case beside its `EvidencePrimaryKind` case". Keep the following `seedBindings` sentence.
- `core/database/subjectvocab/subjectvocab.go:7`: "presentation (icon, palette order)".
- `.cursor/rules/macos-client.mdc:20`: remove `PVKindColorSet` from the "sit beside their owner" list.
- `docs/deployment-plan/spike-17/completed.md`, this plan, the map row status: per the Definition of done.
Check: `scripts/check-pr.sh` prints `check-pr: PASS`.

Commits: one per behavior. The subject is one full imperative sentence that says what changed for the researcher, ending in a period, like the rest of `git log` ("Restore list scroll after the sort is applied."). No WIP commits.

## 8. Tests

| ID | Layer | File · test | Case: input → expected | Covers |
| --- | --- | --- | --- | --- |
| T-1 | Swift | `KindColorsTests.swift` `everyPrimaryKindHasASet` *(new)* | `Set(PVKindColorSet.allCases.map(\.rawValue)) == Set(EvidencePrimaryKind.allCases.map(\.rawValue))` | AC-2.2, D-3 |
| T-2 | Swift | `KindColorsTests.swift` `eachKindResolvesItsStatics` *(renames `eachSetResolvesItsStatics`)*, `typeKeysWithoutASetAreNeutral` *(replaces `unknownSetIsNeutral`)* | `PVKindColors(typeKey: "person")` → the five `subjectPerson*` (event, place likewise); `"source"`, `"relationship"`, `"organization"`, `""` → `.neutral`. Through `colorKey`, aqua and darkAqua | AC-1.1, AC-2.1, D-2 |
| T-3 | Swift | `PropertiesModelTests.swift` `typeInkReadsTheKind` *(renames `typeInkReadsTheColorSet`)* | `ink(typeKey:presentation:)`: relationship bridge → `textMuted`; place → `subjectPlaceInk`; `"source"` with `catalogSubjectTypePresentation("source", role: "reification", sort: 7)` → `textPrimary`; `"person"` with nil → `subjectPersonInk`; `""` with nil → `textPrimary`; aqua and darkAqua | AC-1.2, D-4 |
| T-4 | Swift | `EvidenceGraphModelTests.swift` `paletteKindsFollowTheEngine` (kept, fixtures without `colorSet`) | As on the branch: place 0, person 1, event 2 → `[.place, .person, .event]`; no snapshot → `allCases` | AC-1.3, AC-2.3, D-7, D-8 |
| T-5 | Go | `subject_defs_test.go` `TestGetPropertiesWorkspace` (color assertions removed) | Passes; the generated type has no `GetColorSet` | AC-2.4 |

**Deleted:** `bridgeAndSourceReadTheirOwnSet`, `presentationReadsTheVocabulary`, `theRowsWaitForTheVocabulary`, the `subjectvocab_test.go` color-set checks. `placeableTypesInPaletteOrderFiltersOnPlaceable` stays.

Must stay green: everything `scripts/check-pr.sh` runs. Most likely to break: `EvidenceGraphModelTests`, `EvidenceCardLayoutTests`, `PropertiesModelTests`, `PromoteModelTests`, `TestSwiftVocabularyMatchesGo`.

## 9. Definition of done

```
- [ ] Every AC in §2 is true: test name or manual check line for each
- [ ] Every T-# in §8 exists and passes; the deleted tests are gone
- [ ] scripts/check-pr.sh prints check-pr: PASS (gofmt, go vet, go test, Xcode tests with no Swift warning, catalog and plan-doc checks)
- [ ] No Out line was implemented; no code outside §4 / §6 was refactored
- [ ] No user-facing copy changed
- [ ] Sweep: colorSet, color_set, ColorSets, "color set" in Go and Swift comments only (prose in docs about S17-03's palette keeps the words), colors(presentation:, presentationByKind, presentation(forKey:, warmPageKeys, getPropertiesWorkspaceHold rg'd across .agents/, .cursor/rules/, docs/*.md, docs/deployment-plan/spike-17/*.md (except this plan and its logs), macos/, api/, core/ with no hit outside generated code; scripts/check-guidance-names.py passes
- [ ] UI looks as before except the Source strip ink: no new kit primitive
- [ ] Version bump: patch, already on the branch (0.63.7)
- [ ] This plan: Status → Landed in #N (date); a Landed note lists every difference from the plan
- [ ] deployment-plan.md: map row status; completed.md: one short paragraph of what shipped
- [ ] Docs in STEP-3 updated
- [ ] PR description rewritten for this plan: what shipped, AC evidence, deviations, manual check
```

## 10. Manual check

1. On `main`, open the dogfood project's busiest Evidence graph with person, event and place cards and all four bridge kinds; screenshot it in light and dark appearance. Repeat on the branch: card washes, borders, chips, footer bands, edge gradients and the selected-edge lift show the same hues side by side (AC-1.1).
2. Arm Connect from a person card: the rubber band starts in the person ink.
3. The palette reads Person, Event, Place, each mark in its kind ink (AC-1.3).
4. Open Properties: person, event and place strips match `main`; bridge strips are muted; the Source strip's type name is in the primary text color, not person ink (AC-1.2).
5. Open Promote from that graph: each row's kind tile matches `main`.
6. In the citation composer, the "new subject" options list the same types in the same order as `main`.
7. Quit and relaunch straight onto the graph: cards appear in their kind colors, with no progress view before them (AC-1.4).

## 11. Risks and stop conditions

| Risk | Mitigation |
| --- | --- |
| A kind color drawn from a site this plan does not name | STEP-2's `rg`; manual check 1–5 against `main` screenshots |

**Stop and report if:**

- `rg -n "subject(Person|Event|Place)(Ink|Tint|Line|Chip|Band)" macos/App` finds a use outside `PVColor.swift`.
- `./scripts/generate-proto.sh` cannot run. Do not hand-edit `engine.pb.go` or `engine.pb.swift`.
- A caller in §4 holds no type key or `EvidencePrimaryKind` to pass to `PVKindColors(typeKey:)`.
- Removing the card's presentation value leaves a reader the §4 Cards row does not name.
- A screenshot in manual check 1–6 differs from `main` other than the Source strip.

## 12. Open questions

None.

## 13. PR

**Title:** S17-02 — Kind colors keyed by type (existing draft #1085; retitle it)
**Body:** objective in one sentence; what shipped against each US; AC evidence; deviations from the plan; manual check; `Plan: docs/deployment-plan/spike-17/prs/S17-02-app-kind-colors.md`.
