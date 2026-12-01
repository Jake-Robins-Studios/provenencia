# S17-02 — App kind colors from the engine

**Status:** Landed in [#1085](https://github.com/Jake-Robins-Studios/provenencia/pull/1085) (2026-12-01)
**Spike / slice:** Spike 17 · Slice 1 — Kinds as data
**Map row:** [`../deployment-plan.md`](../deployment-plan.md#pr-map)
**Brief:** — (no chrome change: every card, edge, strip, palette tool and Promote tile draws the same colors from the same `PVColor` values; only where the choice of colors comes from changes)
**Board:** —
**Depends on:** —
**Blocks:** S17-03, S18-38
**Branch:** `s17-02-app-kind-colors`
**Version bump:** patch — a refactor with no new feature; the subject type presentation reply changes shape, and the app and the dylib ship together ([`docs/versioning.md`](../../../versioning.md))
**Skills to load:** [`add-seeded-vocabulary`](../../../../.agents/skills/add-seeded-vocabulary/SKILL.md), [`add-ffi-handler`](../../../../.agents/skills/add-ffi-handler/SKILL.md), [`add-ui-component`](../../../../.agents/skills/add-ui-component/SKILL.md), [`add-swift-test`](../../../../.agents/skills/add-swift-test/SKILL.md)
**Rules that bind:** `.cursor/rules/go-tests.mdc`, `.cursor/rules/macos-client.mdc`, `.cursor/rules/swift-tests.mdc`, `.cursor/rules/design-system-layers.mdc`
**Context:** working rules "Organization is a fourth primary kind, and kinds are data" and "Four kind colors are drawn as a set" ([map](../deployment-plan.md#kinds-and-vocabulary)); [`seeded-vocabulary.md`](../../../seeded-vocabulary.md) (presentation is compiled, not stored); [`design-system-layers.md`](../../../design-system-layers.md)
**Planned:** 2026-12-01 against `main` @ `4dd5dd8`
**Review:** [`S17-02-app-kind-colors.review.md`](S17-02-app-kind-colors.review.md) — Fits / Ready with changes, answered; 2 rounds
**Landed:** STEP-2 to STEP-5 are one commit, because the Swift target does not build between them. `EvidenceGraphModel.colors(for:)` is the one kind-to-colors lookup for the palette and the create form (D-8); the edge layer and rubber band keep `presentations` (D-7). The graph view gates on the fields handle's `reading`, so a retry behind a failed read keeps the graph mounted instead of spinning (D-11). `FakeStore` gained `getPropertiesWorkspaceHold`.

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

The engine names each kind's color set ("person", "event", "place"); Swift's design system owns each set and its five roles (ink, tint, line, chip, band). The string switches that guessed colors from a type key, and their fall back to person, go. A Go parity test fails when the engine can name a set Swift cannot draw. The Evidence graph palette offers the engine's placeable kinds in `PaletteSort` order, by the same rule the citation composer uses.

**Why now.** S17-03 redraws the sets and declares organization's; S17-04 points the organization type at it. With this PR each is a set entry, not a new `case` in feature code.

**What stays.** Every color value: `PVColor.subjectPerson*` and its siblings keep their names and values (S17-03 changes them). `EvidencePrimaryKind` and its copy switches stay (S17-17).

## 2. User stories

**US-1.** As a researcher, when I open an Evidence graph, the Properties page or Promote, every kind is drawn in the colors it had before this PR.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-1.1 | Person, event and place presentations from the seed | Ink, tint, line, chip and band equal `PVColor.subjectPerson*`, `subjectEvent*`, `subjectPlace*` as before |
| AC-1.2 | Relationship (bridge) and source (reification), color set `person` in the seed | A card or tile draws the person set; the Properties strip ink is `textMuted` for relationship and person ink for source, as today |
| AC-1.3 | Graph palette with the seeded `PaletteSort` (person 0, event 1, place 2) | Tools read Person, Event, Place, as today |
| AC-1.4 | A graph opens while the subject vocabulary is still loading | The graph shows its progress view, then cards in their kind colors; no card is drawn uncolored first |

**US-2.** As the engine, the kind registry says which set a kind uses; Swift never guesses one.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-2.1 | A presentation is nil, or its color set is `organization` (unknown to this build) | All five roles draw `PVKindColors.neutral`, never a person color |
| AC-2.2 | `colorSets` in `registry.go` gains `organization` with no Swift case | `TestSwiftVocabularyMatchesGo/subject_color_sets` fails, naming both lists |
| AC-2.3 | A seed type names a set not in `colorSets` (`persn`) | `subjectvocab` test fails |
| AC-2.4 | Seed `PaletteSort` place 0, person 1, event 2 (test fixture) | Palette tools read Place, Person, Event |
| AC-2.5 | `ListPropertiesWorkspace` for a new catalog | Person's presentation has `color_set` `person`; fields 4–9 are gone from `SubjectTypePresentation` |

## 3. Scope

| In | Covered by |
| --- | --- |
| `color_set` replaces the six per-role token fields in the registry, the wire and `CatalogSubjectTypePresentation` | STEP-1, STEP-2, AC-2.5 |
| `colorSets` declared list in Go, with a seed guard | STEP-1, AC-2.3 |
| `PVKindColorSet` and `PVKindColors` in the design system | STEP-3, AC-1.1, AC-2.1 |
| Parity row "subject color sets" | STEP-3, AC-2.2 |
| One resolver, `PropertiesTypeChrome.colors(presentation:)`; `EvidenceSubjectKindStyle` goes | STEP-4, AC-1.2, AC-2.1 |
| Edges, rubber band and Promote tile pass a presentation; Promote awaits the vocabulary | STEP-4, AC-1.1 |
| `PropertiesSnapshot.placeableTypesInPaletteOrder` and `presentation(forKey:)`; palette and composer read them | STEP-5, AC-1.3, AC-2.4 |
| Graph waits for the vocabulary | STEP-5, AC-1.4 |
| `FakeStore.syntheticPresentation` follows the seed (set by family, none for an unknown key) | STEP-2 |
| Docs and the map's working rules | STEP-6 |

| Out | Home |
| --- | --- |
| New color values; organization's set | S17-03 |
| Organization's seed row naming its set; bridges borrowing a set | S17-04 |
| Per-kind copy, marks, Promote sections (they read `placeableTypesInPaletteOrder`) | S17-17 |
| `CatalogConnectRule.productMatrix` (carries no color) | S17-04 adds the organization bridges to it, as its doc comment requires |
| `FakeStore` reading a Go-written presentation fixture | S18-38 |

## 4. Current state

| Area | Where | Today |
| --- | --- | --- |
| Registry | `core/database/subjectvocab/registry.go` `presentation`, `seedTypes` | Ink, tint, chip, line tokens per type, one family each; `EdgeFromToken`/`EdgeToToken` declared, never set; no band |
| Registry type | `core/database/subjectvocab/subjectvocab.go` `Presentation`, `typeInfoFromSeed` | Same fields, copied through |
| Wire | `api/proto/engine.proto` `SubjectTypePresentation` | `ink_token = 4` … `line_token = 7`, `edge_from_token = 8`, `edge_to_token = 9` |
| Handler | `api/ffi/handlers/subject_defs.go` `subjectTypePresentationProto` | Copies the fields above |
| Swift model | `macos/App/Platform/GenealogyStore.swift` `CatalogSubjectTypePresentation` | `inkToken` … `edgeToToken` |
| Swift map | `macos/App/Platform/GoStore.swift` `mapSubjectTypePresentation` | Maps them |
| Fake | `macos/App/Platform/FakeStore.swift` `syntheticPresentation(typeKey:)` | Builds tokens from a type-key switch; unknown keys get person tokens |
| Card style | `macos/App/Features/EvidenceGraph/EvidenceSubjectKindStyle.swift` `EvidenceSubjectKindStyle` (`forKind`, `resolve(typeKey:presentation:)`, `band`, `color`) | String switches on token names, then type key, default person |
| Strip ink | `macos/App/Features/Catalog/SubjectTypeChrome.swift` `PropertiesTypeChrome.ink(typeKey:presentation:)` | Switch on ink token, then type key |
| Tokens | `macos/App/DesignSystem/Tokens/PVColor.swift` `subject{Person,Event,Place}{Ink,Tint,Line,Chip,Band}` | 15 statics; nothing groups them by set |
| Style users | `EvidenceCardView.swift` (lines 139, 334, 545), `EvidenceGraphPalette.swift` `kindTool`, `EvidenceGraphView.swift` `EvidenceGraphCreateForm` (386, 405) | Take `EvidenceSubjectKindStyle` |
| Edges | `EvidenceGraphEdgeLayer.swift` `strokePrimaryToBridge`, `EvidenceGraphConnectRubberBand`, `EvidenceGraphEdgesHost`; built in `EvidenceGraphView.swift` (~817, ~830) | `forKind(kind)`: no presentation |
| Promote tile | `macos/App/Features/Promote/PromoteView.swift` `PromoteKindTile`, `PromoteAlignmentRow.kindMark` | `forKind(kind)` |
| Promote load | `macos/App/Features/Promote/PromoteModel.swift` `load()`, `warmSourceKeys()`, `propertiesKey` | Rows built without awaiting the properties snapshot |
| Palette | `macos/App/Features/EvidenceGraph/EvidenceGraphPalette.swift` `body` | `ForEach(EvidencePrimaryKind.allCases)` |
| Composer kinds | `macos/App/Features/CitationComposer/CitationComposerVocabulary.swift` (~line 110) | `typesInPaletteOrder` filtered by `presentationsByKey[…]?.placeable` inline |
| Snapshot | `macos/App/Features/Properties/PropertiesSnapshot.swift` `typesInPaletteOrder`, `presentation(for:)` | Sort exists; lookup by type only |
| Graph model | `EvidenceGraphModel.swift` `presentationByKind`, `presentation(for:)`, `fieldsSnapshot` | Feeds cards, palette, create form |
| Graph gate | `EvidenceGraphView.swift` `EvidenceGraphView.body` | Draws content once both handles exist, even while the fields read loads |
| Strip callers | `PropertiesView.swift` lines 170, 581, 933 | `ink(typeKey:presentation:)` |
| Tests | `api/ffi/swift_vocabulary_test.go` `TestSwiftVocabularyMatchesGo` ("subject marks" row); `subjectvocab_test.go` "registry presentation and connect rules"; `subject_defs_test.go` `TestGetPropertiesWorkspace`; `PropertiesModelTests.swift` private `presentation(_:role:sort:)` (line 129) | No color check |

**Precedent.** The "subject marks" parity row pins a design-system enum (`PVMarkKey`) to a registry list; copy its row shape. Unlike the mark (built from the type key in `PVMarkKey(subjectTypeKey:)`), the color set is read from the name the engine sends. The declared Go list beside the seed copies `vocabkey.PrimaryKinds` (declared list, seed checked against it).

## 5. Decisions

| ID | Decision | Why | Rejected |
| --- | --- | --- | --- |
| D-1 | The engine names a kind's color set; Swift owns the set's five roles and values, so a theme changes Swift only (user, 2026-12-01). `color_set = 15` on the wire; proto fields 4–9 and their names reserved | One fact, one field, as `icon_symbol` | Five per-role token names — they always agree, and each set added fights five fields |
| D-2 | `subjectvocab` declares `colorSets` (`person`, `event`, `place`), read through `ColorSets()`. Every seed row's `ColorSet` is in it | A set can be declared before a kind uses it (S17-03 before S17-04) | Deriving the list from `seedTypes` — S17-03 could not add organization |
| D-3 | Seed sets: person, relationship, source → `person`; event, participation → `event`; place, location, place_relationship → `place` | Today's tokens per type | — |
| D-4 | `PVKindColors` is the five-role struct (`ink`, `tint`, `line`, `chip`, `band`) with `static let neutral` (ink `textPrimary`, tint `surfaceSunken`, line `borderDefault`, chip `surfaceCard`, band `surfaceSunken`). `PVKindColorSet: String, CaseIterable` has one bare `case` per set and `var colors: PVKindColors` built from the existing statics. Both live in `PVColor.swift`, top level | The design system owns the set; neutral is "no set", never person | A per-role token enum — 15 names for 3 facts |
| D-5 | `PropertiesTypeChrome.colors(presentation:) -> PVKindColors` is the one resolver: `PVKindColorSet(rawValue: presentation?.colorSet ?? "")?.colors ?? .neutral`. `ink(presentation:)` drops `typeKey:`: bridge → `textMuted`, else `colors(presentation:).ink` | One home, already shared by Properties, graph and composer | Keeping the resolver in `Features/EvidenceGraph/` — Promote and Properties would reach into it |
| D-6 | `EvidenceSubjectKindStyle` and its file are deleted; its users take `PVKindColors` from `colors(presentation:)` | It becomes a second name for `PVKindColors` | A typealias — two names for one type |
| D-7 | `EvidenceGraphEdgeLayer`, `EvidenceGraphEdgesHost` and `EvidenceGraphConnectRubberBand` take `presentations: [String: CatalogSubjectTypePresentation]`, passed `model.presentationByKind` as a `let` with no default; each looks up `presentations[kind.rawValue]` | The graph model already holds them | Presentations on `EvidenceGraphSnapshot` — a graph read does not own vocabulary |
| D-8 | `PropertiesSnapshot.presentation(forKey:)` *(new)* is the one lookup; `presentation(for:)`, `EvidenceGraphModel.presentation(for:)` and `PromoteModel.presentation(for:)` *(new)* call it; the Promote one reads `session.queryHandle(propertiesKey)?.value` as `EvidenceGraphModel.fieldsSnapshot` does, and nil draws neutral. `PromoteKindTile` takes `presentation:`; `PromoteAlignmentRow.kindMark` passes `model.presentation(for: row.kind.rawValue)` | One lookup | — |
| D-9 | `PromoteModel.warmSourceKeys()` becomes `warmPageKeys()` and also awaits `propertiesKey`; its doc comment names the three keys | Rows exist only after `load()`, so tiles never draw without a set | — |
| D-10 | `PropertiesSnapshot.placeableTypesInPaletteOrder` *(new)* is `typesInPaletteOrder` filtered on the engine's `placeable`. The composer reads it. `EvidenceGraphModel.paletteKinds` *(new)* is that list through `compactMap { EvidencePrimaryKind(rawValue: $0.key) }`; with no snapshot, or a snapshot with no placeable type (a test that seeds none), `EvidencePrimaryKind.allCases` | One engine rule decides what a palette offers, for the composer, the graph and S17-17's Promote sections | A graph-only order rule — a third rule beside the composer's and `placeableTypes` |
| D-11 | `EvidenceGraphView.body` shows its `ProgressView` while `fieldsHandle.read.isLoading`. A failed fields read shows the graph with neutral kind colors and the `allCases` palette | No card draws neutral in a normal load; a failed read never spins | Gating each card — edges and cards would load out of step |
| D-12 | `FakeStore.syntheticPresentation` sets `colorSet` by D-3's families and `""` for any other key | The fake draws an unknown key neutral, as the app does | A Go-written fixture — S18-38 |
| D-13 | Parity row "subject color sets": `subjectvocab.ColorSets()` against `PVKindColorSet`'s cases, exact | A set Swift lacks, or a dead Swift set, fails | — |

**Rules this plan bends.** None. The working rules were reworded for D-1 with the user (2026-12-01) in the planning commit.

## 6. Design

### Codebase fit

| New *(this PR adds)* | Kind | Closest existing | Why not reuse or extend it |
| --- | --- | --- | --- |
| `colorSets`, `ColorSets()` *(new)* | Go list + func | `vocabkey.PrimaryKinds` | Same shape; presentation lives in `subjectvocab` |
| `presentation.ColorSet`, `Presentation.ColorSet` *(new)* | field | `IconSymbol` | Replaces six token fields |
| `SubjectTypePresentation.color_set = 15` *(new)* | proto field | `icon_symbol = 3` | — |
| `CatalogSubjectTypePresentation.colorSet` *(new)* | field | `iconSymbol` | — |
| `PVKindColors` *(new)* | struct | `EvidenceSubjectKindStyle` | Same shape, moved to the design system; the old type is deleted |
| `PVKindColorSet` *(new)* | enum | `PVMarkKey` | — |
| `PropertiesTypeChrome.colors(presentation:)` *(new)* | func | `PropertiesTypeChrome.ink` | `ink` now reads it |
| `PropertiesSnapshot.presentation(forKey:)` *(new)* | func | `presentation(for:)` | Takes a key; the old one calls it |
| `PropertiesSnapshot.placeableTypesInPaletteOrder` *(new)* | property | composer's inline filter | Moved, not copied |
| `EvidenceGraphModel.paletteKinds` *(new)* | property | `placeableTypes` | That one includes bridges for type ids |
| `PromoteModel.presentation(for:)` *(new)* | func | `EvidenceGraphModel.presentation(for:)` | Different model; both call D-8's lookup |
| `catalogSubjectTypePresentation(_ key: String, role: String, sort: Int, colorSet: String = "")` *(new)*, a free function in `macos/ProvenenciaTests/CatalogFixtures.swift` like `catalogArtifact(...)` | test helper | private `PropertiesModelTests.presentation(_:role:sort:)` | Replaces it, with the same values for the other fields (`l10nKey: "subjectType.<key>"`, `iconSymbol: key`, `placeable: role == "root"`, `requiresCitationAtCreate: role == "bridge"`, `label: key`); three test files need it |
| `macos/ProvenenciaTests/KindColorsTests.swift` *(new)* | test file | `PropertiesModelTests.swift` | Design-system type, not Properties |

**Builds on.** `subjectvocab` presentation (S7-09), `PVMarkKey`'s one-name precedent, `TestSwiftVocabularyMatchesGo` rows, `add-seeded-vocabulary` (compiled presentation: no migration, no dogfood script).
**Deletes.** `EvidenceSubjectKindStyle.swift` (type, `forKind`, `resolve`, `band`, `color`, `TokenRole`); the switches and `typeKey:` in `PropertiesTypeChrome.ink`; `InkToken`, `TintToken`, `ChipToken`, `LineToken`, `EdgeFromToken`, `EdgeToToken` in `registry.go`, `subjectvocab.go`, `subject_defs.go`, `engine.proto` (reserved), `CatalogSubjectTypePresentation`, `GoStore`, `FakeStore`; the composer's inline `placeable` filter; the person default in `syntheticPresentation`; the private `PropertiesModelTests.presentation` helper; `warmSourceKeys` (renamed).
**Next adds.** S17-03: new values in `PVColor`, `organization` in `colorSets` and one `PVKindColorSet` case, caught together by the parity row. S17-04: the organization seed row with `ColorSet: "organization"`; bridges name the set they borrow. S17-17: Promote sections iterate `placeableTypesInPaletteOrder`.

### Reach

| New path or state | Destination | Checked: resets on the new id · handles a missing referent · shows the state |
| --- | --- | --- |
| Presentation with an unknown or empty set | `PropertiesTypeChrome.colors` | `neutral` (D-4); T-4 |
| Fields read loading on graph open | `EvidenceGraphView.body` | Progress view (D-11) |
| Fields read failed on graph open | `EvidenceGraphContent` | Neutral colors, `allCases` palette; existing toasts unchanged |

### Scale

None — each draw replaces a string switch with one enum init; no list, write or cache changes.

### Edges

- **Assumptions.** Every seeded set resolves: T-1, T-2. The five roles of a set come from one family: holds by construction (`PVKindColorSet.colors`).
- **Neighbors.** Relationship and source keep person colors from their own set (T-4); bridges keep `textMuted` strip ink (T-5). The composer offers the same types after the filter moves (T-6).
- **Removed inputs.** None — presentation is compiled, never deleted.
- **Real data.** Over `seedTypes`: 8 types, 3 sets (person 3 types, event 2, place 3), all declared and resolved.
- **Untrusted size.** None — the set name comes from the compiled registry.

### Schema

None — presentation is compiled in `subjectvocab`, not a catalog table.

### Go core

| Package | Change |
| --- | --- |
| `core/database/subjectvocab` | `colorSets`, `ColorSets()` *(new)*; `presentation.ColorSet` / `Presentation.ColorSet` *(new)* replace the six token fields (D-1–D-3) |

### FFI

`api/proto/engine.proto` `SubjectTypePresentation`: `string color_set = 15;` *(new)*; `reserved 4 to 9; reserved "ink_token", "tint_token", "chip_token", "line_token", "edge_from_token", "edge_to_token";`. Handler `subjectTypePresentationProto` sets `ColorSet`. Regenerate with `./scripts/generate-proto.sh`.

### macOS

| Building block | Component | Home | Notes |
| --- | --- | --- | --- |
| Kind color set | `PVKindColorSet`, `PVKindColors` | `macos/App/DesignSystem/Tokens/PVColor.swift` | Top level after `PVColor`; `PVKindColorSet`'s cases one bare `case` per line (the parity reader) |
| Resolver | `PropertiesTypeChrome.colors`, `.ink` | `Features/Catalog/SubjectTypeChrome.swift` | D-5 |
| Cards, palette, create form, edges, rubber band | `PVKindColors` | existing files | D-6, D-7 |
| Promote tile | `PromoteKindTile` | `PromoteView.swift` | D-8 |
| Palette | `EvidenceGraphPalette` | existing file | `ForEach(model.paletteKinds)` (D-10) |

States: loading and failed D-11; unknown set D-4.

### Strings

None — no copy changes.

## 7. Steps

**STEP-1 — Color set in the registry**
Files: `core/database/subjectvocab/registry.go`, `subjectvocab.go`, `subjectvocab_test.go`. Skill: `add-seeded-vocabulary`.
Do: D-1–D-3 in Go. Extend the "registry presentation and connect rules" case per T-2.
Check: `CGO_ENABLED=1 go test -tags fts5 ./core/database/subjectvocab/` passes.

**STEP-2 — Wire and Swift model**
Files: `api/proto/engine.proto`, `api/ffi/handlers/subject_defs.go`, `subject_defs_test.go`, generated `engine.pb.go` and `engine.pb.swift`, `GenealogyStore.swift`, `GoStore.swift`, `FakeStore.swift`, `CatalogFixtures.swift`, `PropertiesModelTests.swift` (fixture replaces the private helper). Skill: `add-ffi-handler`.
Do: §6 FFI; `colorSet` on `CatalogSubjectTypePresentation`, mapped in `mapSubjectTypePresentation`; D-12.
Check: `./scripts/generate-proto.sh` clean; `CGO_ENABLED=1 go test -tags fts5 ./api/...` passes (T-3). The Swift target does not build again until STEP-4: removing the token fields breaks their two readers, which STEP-4 replaces. STEP-2 to STEP-4 land as one commit.

**STEP-3 — Design-system set and parity row**
Files: `PVColor.swift`, `api/ffi/swift_vocabulary_test.go`. Skill: `add-ui-component`.
Do: D-4, D-13. Add `swiftColors = "../../macos/App/DesignSystem/Tokens/PVColor.swift"` and the row `name: "subject color sets", enum: "PVKindColorSet", re: rawCase, want: subjectvocab.ColorSets()` (sorted).
Check: `go test -tags fts5 ./api/ffi/ -run TestSwiftVocabularyMatchesGo` passes; adding `organization` to `colorSets` locally fails it (AC-2.2), then revert.

**STEP-4 — One resolver; every caller passes a presentation**
Files: `SubjectTypeChrome.swift`, `EvidenceSubjectKindStyle.swift` (deleted), `PropertiesView.swift`, `EvidenceCardView.swift`, `EvidenceGraphView.swift`, `EvidenceGraphPalette.swift`, `EvidenceGraphEdgeLayer.swift`, `PromoteView.swift`, `PromoteModel.swift`, `PropertiesSnapshot.swift`, `EvidenceGraphModel.swift`, `KindColorsTests.swift` *(new)*, `PropertiesModelTests.swift`, `PromoteModelTests.swift`. Skill: `add-swift-test`.
Do: D-5, then the graph callers (D-6, D-7), then Promote (D-8, D-9).
Check: `rg -n "EvidenceSubjectKindStyle|forKind|inkToken|chipToken|edgeFromToken" macos/App macos/ProvenenciaTests` has no hit outside generated code; `xcodebuild build-for-testing -project macos/Provenencia.xcodeproj -scheme Provenencia -destination 'platform=macOS' CODE_SIGNING_ALLOWED=NO` succeeds; T-4, T-5, T-7 pass.

**STEP-5 — Palette rule and graph gate**
Files: `PropertiesSnapshot.swift`, `CitationComposerVocabulary.swift`, `EvidenceGraphModel.swift`, `EvidenceGraphPalette.swift`, `EvidenceGraphView.swift`, `PropertiesModelTests.swift`, `EvidenceGraphModelTests.swift`.
Do: D-10, D-11.
Check: T-6, T-8 pass; `xcodebuild test` passes.

**STEP-6 — Docs**
Files: `deployment-plan.md` (map row status), `macos/App/DesignSystem/README.md` (token file map row for `PVColor.swift`: `PVKindColorSet` and `PVKindColors`), `docs/design-system-layers.md` (one sentence in the `DesignSystem/Tokens/` table row, line ~113: a kind's colors are a `PVKindColorSet` the engine names), `.cursor/rules/macos-client.mdc` (add `PVKindColorSet` to the enums pinned beside their owner), `.agents/skills/add-seeded-vocabulary/SKILL.md` (after "Capabilities and presentation tokens stay in the compiled `subjectvocab`": a type names a color set from `colorSets`; a new set needs a `PVKindColorSet` case in the same PR), `docs/deployment-plan/spike-17/completed.md`, this plan.
Do: per the Definition of done.
Check: links resolve; `scripts/check-pr.sh` prints `check-pr: PASS`.

Commits: one per behavior. The subject is one full imperative sentence that says what changed for the researcher, ending in a period, like the rest of `git log` ("Restore list scroll after the sort is applied."). No WIP commits.

## 8. Tests

| ID | Layer | File · test | Case: input → expected | Covers |
| --- | --- | --- | --- | --- |
| T-1 | Go | `api/ffi/swift_vocabulary_test.go` `TestSwiftVocabularyMatchesGo/subject_color_sets` *(new row)* | `ColorSets()` vs `PVKindColorSet` cases → equal (`event, person, place`) | AC-2.2, D-13 |
| T-2 | Go | `subjectvocab_test.go` "registry presentation and connect rules" | Every `AllTypes()` entry's `ColorSet` is non-empty and in `ColorSets()`; `ColorSets()` has no duplicate; each `vocabkey.PrimaryKinds()` kind's seed type names its own key as its set (organization can never ship drawn as person) | AC-2.3, D-2 |
| T-3 | Go | `api/ffi/handlers/subject_defs_test.go` `TestGetPropertiesWorkspace` | Person group presentation → `GetColorSet() == "person"`; participation → `"event"` | AC-2.5, D-3 |
| T-4 | Swift | `KindColorsTests.swift` *(new)* `eachSetResolvesItsStatics`, `unknownSetIsNeutral`, `bridgeAndSourceReadTheirOwnSet` | `.person.colors` → the five `subjectPerson*` statics (likewise event, place); fixture `colorSet: "organization"` and nil → `.neutral`; relationship and source fixtures with `person` → person colors. Compare through `PVPainter.color(_:in:)` in aqua and darkAqua, as `PropertiesModelTests` does (~line 603) | AC-1.1, AC-1.2, AC-2.1, D-4, D-5 |
| T-5 | Swift | `PropertiesModelTests.swift` `typeInkReadsTheColorSet` *(new)* | Bridge with `person` → `textMuted`; place → `subjectPlaceInk`; nil → `textPrimary` | AC-1.2, D-5 |
| T-6 | Swift | `PropertiesModelTests.swift` `placeableTypesInPaletteOrderFiltersOnPlaceable` *(new)* | Fixtures person (root, 1), relationship (bridge, 3), place (root, 0) → `["place", "person"]` | D-10 |
| T-7 | Swift | `PromoteModelTests.swift` `presentationReadsTheVocabulary` *(new)* | Fake event type seeded; the test queries `propertiesKey` as it queries the sources keys (the view's `.task` does this in the app), then `load()` → `presentation(for: "event")?.colorSet == "event"` | D-8, D-9, D-12 |
| T-8 | Swift | `EvidenceGraphModelTests.swift` `paletteKindsFollowTheEngine` *(new)* | `FakeStore.subjectTypesByProject` person, event, place with `subjectTypePresentations` fixtures place 0, person 1, event 2, after `prepare()` → `[.place, .person, .event]`; before `prepare()` (no snapshot) → `[.person, .event, .place]`; `PropertiesSnapshot.empty` set on the fields key → `[.person, .event, .place]` | AC-1.3, AC-2.4, D-10 |

Must stay green: everything `scripts/check-pr.sh` runs. Most likely to break: `CitationComposerModelTests`, `EvidenceGraphModelTests`, `PropertiesModelTests`, `PromoteModelTests`, `TestSwiftVocabularyMatchesGo`.

## 9. Definition of done

```
- [ ] Every AC in §2 is true: test name or manual check line for each
- [ ] Every T-# in §8 exists and passes
- [ ] scripts/check-pr.sh prints check-pr: PASS (gofmt, go vet, go test, Xcode tests with no Swift warning, catalog and plan-doc checks)
- [ ] No Out line was implemented; no code outside §4 / §6 was refactored
- [ ] No user-facing copy changed
- [ ] Sweep: EvidenceSubjectKindStyle, forKind, warmSourceKeys, inkToken, tintToken, chipToken, lineToken, edgeFromToken, edgeToToken and their Go/proto spellings `rg`'d across `.agents/`, `.cursor/rules/`, `docs/*.md`, `macos/`, `api/`, `core/` with no hit outside generated code and the proto `reserved` lines; `scripts/check-guidance-names.py` passes
- [ ] UI looks as before: no new kit primitive
- [ ] Version bump: patch (VERSION, core/version.go, MARKETING_VERSION together)
- [ ] This plan: Status → Landed in #N (date); a Landed note lists every difference from the plan
- [ ] deployment-plan.md: map row status; completed.md: one short paragraph of what shipped
- [ ] Docs in STEP-6 updated
- [ ] PR description: what shipped, AC evidence, deviations, manual check
```

## 10. Manual check

1. On `main`, open the dogfood project's busiest Evidence graph with person, event and place cards and all four bridge kinds; screenshot it in light and dark appearance. Repeat on the branch: cards, footer bands, edges and the selected-edge lift match (AC-1.1, AC-1.2).
2. Arm Connect from a person card: the rubber band starts in the person ink.
3. The palette reads Person, Event, Place, each mark in its kind ink (AC-1.3).
4. Open Properties: strips' type ink matches `main`; bridge strips are muted; Source reads in person ink.
5. Open Promote from that graph: each row's kind tile matches `main`.
6. In the citation composer, the "new subject" options list the same types in the same order as `main`.
7. Quit and relaunch straight onto the graph (restored location): a progress view, then colored cards; no uncolored card flashes (AC-1.4).

## 11. Risks and stop conditions

| Risk | Mitigation |
| --- | --- |
| A kind color drawn from a site this plan does not name | STEP-4's `rg` check; manual check 1–5 against `main` screenshots |
| D-11 slows graph open | `PlaceRegistry` warms the fields read with the graph; the gate waits only on a cold load |

**Stop and report if:**

- `rg -n "subject(Person|Event|Place)(Ink|Tint|Line|Chip|Band)" macos/App` finds a use outside `PVColor.swift` that §4 does not list.
- `./scripts/generate-proto.sh` cannot run (protoc or a plugin missing). Do not hand-edit `engine.pb.go` or `engine.pb.swift`.
- `fieldsHandle.read` cannot tell loading from failed for `PropertiesSnapshot`, so D-11 would spin on a failed read.
- A screenshot in manual check 1–6 differs from `main`.

## 12. Open questions

None.

## 13. PR

**Title:** S17-02 — App kind colors from the engine
**Body:** objective in one sentence; what shipped against each US; AC evidence; deviations from the plan; manual check; `Plan: docs/deployment-plan/spike-17/prs/S17-02-app-kind-colors.md`.
