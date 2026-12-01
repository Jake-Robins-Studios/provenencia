# S17-02 — App kind colors from the engine

**Status:** Draft
**Spike / slice:** Spike 17 · Slice 1 — Kinds as data
**Map row:** [`../deployment-plan.md`](../deployment-plan.md#pr-map)
**Brief:** — (no chrome change: every card, edge, strip, palette tool and Promote tile draws the same colors from the same `PVColor` values; only where the name of the color comes from changes)
**Board:** —
**Depends on:** —
**Blocks:** S17-03, S18-38
**Branch:** `s17-02-app-kind-colors`
**Version bump:** patch — a refactor with no new feature; the subject type presentation reply changes shape, and the app and the dylib ship together ([`docs/versioning.md`](../../../versioning.md))
**Skills to load:** [`add-seeded-vocabulary`](../../../../.agents/skills/add-seeded-vocabulary/SKILL.md), [`add-ffi-handler`](../../../../.agents/skills/add-ffi-handler/SKILL.md), [`add-ui-component`](../../../../.agents/skills/add-ui-component/SKILL.md), [`add-swift-test`](../../../../.agents/skills/add-swift-test/SKILL.md)
**Rules that bind:** `.cursor/rules/go-tests.mdc`, `.cursor/rules/macos-client.mdc`, `.cursor/rules/swift-tests.mdc`, `.cursor/rules/design-system-layers.mdc`
**Context:** working rules "Organization is a fourth primary kind, and kinds are data" and "Four kind colors are drawn as a set" ([map](../deployment-plan.md#kinds-and-vocabulary)); [`seeded-vocabulary.md`](../../../seeded-vocabulary.md) (presentation is compiled, not stored); [`design-system-layers.md`](../../../design-system-layers.md)
**Planned:** 2026-12-01 against `main` @ `4dd5dd8`
**Review:** [`S17-02-app-kind-colors.review.md`](S17-02-app-kind-colors.review.md) — round 1 in progress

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

Kind colors reach the app as data. The engine's subject type presentation names every color a kind draws, including the card footer band, and one design-system resolver turns each name into a `PVColor`. The string switches that guessed a color from a type key, and their fall back to person, go. A Go parity test fails when a seeded token name has no Swift color. The Evidence graph palette orders its kind tools by the engine's `PaletteSort`.

**Why now.** S17-03 replaces the three kind color sets and S17-04 adds a fourth kind. With this PR, each is a token change, not a new `case` in feature code.

**What stays.** Every color value. `PVColor.subjectPersonInk` and its siblings keep their names and values (S17-03 changes them). `EvidencePrimaryKind` and its copy switches stay (S17-17).

## 2. User stories

**US-1.** As a researcher, when I open an Evidence graph, the Properties page or Promote, every kind is drawn in the colors it had before this PR.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-1.1 | Person, event and place presentations from the seed | Ink, tint, line, chip and band equal `PVColor.subjectPerson*`, `subjectEvent*`, `subjectPlace*` as before |
| AC-1.2 | Relationship (role bridge) and source (role reification) presentations, person tokens in the seed | Relationship: tint, line, chip and band are the person colors, ink `textMuted` as today. Source: all five are the person colors |
| AC-1.3 | Graph palette with the seeded `PaletteSort` (person 0, event 1, place 2) | Tools read Person, Event, Place, as today |
| AC-1.4 | A graph opens while the subject vocabulary is still loading | The graph shows its progress view, then cards in their kind colors; no card is drawn uncolored first |

**US-2.** As the engine, the kind registry decides a kind's colors; Swift never guesses one.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-2.1 | A presentation is nil, or its `tintToken` is `subjectOrganizationTint` (unknown to this build) | That role draws the neutral color (D-4), never a person color |
| AC-2.2 | A seeded type's token is misspelled in `registry.go` (`subjectPersonTnt`) | `TestSwiftVocabularyMatchesGo/subject_color_tokens` fails, naming both sets |
| AC-2.3 | The seed's `PaletteSort` puts place first (test fixture: place 0, person 1, event 2) | Palette tools read Place, Person, Event |
| AC-2.4 | `ListPropertiesWorkspace` for a new catalog | Person's presentation has `band_token` `subjectPersonBand`; no presentation carries an edge token field |

## 3. Scope

| In | Covered by |
| --- | --- |
| `PVKindColorToken` resolves every engine color token name to its `PVColor` | STEP-3, AC-1.1, AC-2.1 |
| Band token in the registry, the wire and `CatalogSubjectTypePresentation` | STEP-1, STEP-2, AC-2.4 |
| Unused `edge_from_token` / `edge_to_token` removed | STEP-1, STEP-2, AC-2.4 |
| `EvidenceSubjectKindStyle` and `PropertiesTypeChrome.ink` read tokens only; neutral for a missing token | STEP-4, AC-1.2, AC-2.1 |
| Edge layer, rubber band and Promote kind tile pass a presentation | STEP-4, AC-1.1 |
| Graph palette ordered by `PaletteSort` | STEP-5, AC-1.3, AC-2.3 |
| Graph waits for the vocabulary; Promote awaits it before building rows | STEP-4, STEP-5, AC-1.4 |
| Parity row "subject color tokens" | STEP-3, AC-2.2 |
| `FakeStore.syntheticPresentation` follows the seed (band, no edge tokens, no person default) | STEP-2 |
| Docs: kit README, `design-system-layers.md`, `macos-client.mdc`, `add-seeded-vocabulary` | STEP-6 |

| Out | Home |
| --- | --- |
| New color values, the organization tokens, bridge color rules | S17-03, S17-04 |
| Per-kind copy, marks, Promote sections in `PaletteSort` order, replacing `EvidencePrimaryKind` | S17-17 |
| `CatalogConnectRule.productMatrix` (carries no color) | S17-04 adds the organization bridges to it, as its doc comment requires |
| `FakeStore` reading a Go-written presentation fixture | S18-38 |
| Filtering palette tools by `placeable` | S17-17 (the descriptor decides what the palette offers) |
| Moving `EvidenceSubjectKindStyle` out of `Features/EvidenceGraph/` | not planned |

## 4. Current state

| Area | Where | Today |
| --- | --- | --- |
| Registry | `core/database/subjectvocab/registry.go` `presentation`, `seedTypes` | Ink, tint, chip, line per type; no band; `EdgeFromToken`/`EdgeToToken` declared, never set |
| Registry type | `core/database/subjectvocab/subjectvocab.go` `Presentation`, `typeInfoFromSeed` | Same fields, copied through |
| Wire | `api/proto/engine.proto` `SubjectTypePresentation` (fields 1–14) | `edge_from_token = 8`, `edge_to_token = 9` always empty; no band |
| Handler | `api/ffi/handlers/subject_defs.go` `subjectTypePresentationProto` | Copies the fields above |
| Swift model | `macos/App/Platform/GenealogyStore.swift` `CatalogSubjectTypePresentation` | Has `edgeFromToken`, `edgeToToken`; no `bandToken` |
| Swift map | `macos/App/Platform/GoStore.swift` (presentation mapping near line 2730) | Maps the edge tokens |
| Fake | `macos/App/Platform/FakeStore.swift` `syntheticPresentation(typeKey:)` | Derives tokens from a type-key switch; unknown keys get person tokens |
| Card style | `macos/App/Features/EvidenceGraph/EvidenceSubjectKindStyle.swift` `forKind`, `resolve(typeKey:presentation:)`, `band(chipToken:fallbackTypeKey:)`, `color(token:fallbackTypeKey:role:)` | String switches on token names, then on type key, defaulting to person |
| Strip ink | `macos/App/Features/Catalog/SubjectTypeChrome.swift` `PropertiesTypeChrome.ink(typeKey:presentation:)` | Switch on ink token, then type key |
| Tokens | `macos/App/DesignSystem/Tokens/PVColor.swift` `subjectPerson*`, `subjectEvent*`, `subjectPlace*` (Ink, Tint, Line, Chip, Band) | 15 statics; nothing maps a token name to them |
| Edges | `macos/App/Features/EvidenceGraph/EvidenceGraphEdgeLayer.swift` `strokePrimaryToBridge`, `EvidenceGraphConnectRubberBand` | `forKind(primary.kind)`: no presentation, type-key fallback |
| Edge host | same file `EvidenceGraphEdgesHost`; `EvidenceGraphView.swift` `EvidenceGraphDocument` (line ~817) | Pass no presentations |
| Promote tile | `macos/App/Features/Promote/PromoteView.swift` `PromoteKindTile`, `PromoteAlignmentRow.kindMark` | `forKind(kind)` |
| Promote load | `macos/App/Features/Promote/PromoteModel.swift` `load()`, `warmSourceKeys()`, `propertiesKey` | Rows built without awaiting the properties snapshot |
| Palette | `macos/App/Features/EvidenceGraph/EvidenceGraphPalette.swift` `body` | `ForEach(EvidencePrimaryKind.allCases)` |
| Graph model | `macos/App/Features/EvidenceGraph/EvidenceGraphModel.swift` `presentationByKind`, `presentation(for:)`, `fieldsSnapshot` | Source of presentations for cards, palette, create form |
| Graph gate | `macos/App/Features/EvidenceGraph/EvidenceGraphView.swift` `EvidenceGraphView.body` | Draws content once both handles exist, even while the fields read is loading |
| Snapshot sort | `macos/App/Features/Properties/PropertiesSnapshot.swift` `typesInPaletteOrder` | Already sorts by `paletteSort`, key tie-break |
| Strip callers | `macos/App/Features/Properties/PropertiesView.swift` lines 170, 581, 933 | `PropertiesTypeChrome.ink(typeKey:presentation:)` |
| Tests | `api/ffi/swift_vocabulary_test.go` `TestSwiftVocabularyMatchesGo` ("subject marks" row); `core/database/subjectvocab/subjectvocab_test.go` "registry presentation and connect rules"; `api/ffi/handlers/subject_defs_test.go` `TestGetPropertiesWorkspace`; `macos/ProvenenciaTests/PropertiesModelTests.swift` `presentation(_:role:sort:)` helper (line 129) | No color token check |

**Precedent.** The "subject marks" row in `TestSwiftVocabularyMatchesGo` pins `PVMarkKey`'s `subject_*` raw values to every registry `IconSymbol`. Copy that shape: a Go helper collects the registry's token names, and the row reads a Swift enum's cases. Do not copy its `subjectMark` regexp; the token enum uses `rawCase`.

## 5. Decisions

| ID | Decision | Why | Rejected |
| --- | --- | --- | --- |
| D-1 | One top-level `enum PVKindColorToken: String, CaseIterable` in `PVColor.swift`, one bare `case` per token name, `var color: Color` returning the existing `PVColor` static. `PVColor.subjectKind(_ token: String) -> Color?` reads it | The design system owns token names; a bare-case enum is what the parity test reads | A dictionary in `PVColor` — no parity regexp reads it cleanly |
| D-2 | The band is a presentation token: `BandToken` in Go, `band_token = 15` on the wire, `bandToken` in Swift. Seed: each type's band is its chip family's band (`subjectPersonChip` → `subjectPersonBand`) | Working rule "Four kind colors": a Band token of its own | Keep deriving band from the chip token — a switch on token names |
| D-3 | Delete `EdgeFromToken`/`EdgeToToken` everywhere; `reserved 8, 9; reserved "edge_from_token", "edge_to_token";` in `SubjectTypePresentation` | Never seeded or read; the token contract is exactly what `PVKindColorToken` resolves | Keep them — dead fields S17-03 would have to explain |
| D-4 | A missing presentation or an unknown token draws neutral, per role: ink `textPrimary`, tint `surfaceSunken`, line `borderDefault`, chip `surfaceCard`, band `surfaceSunken` | Working rule: an unknown kind is never drawn as a person; `textPrimary` is today's unknown-type ink | A kind fallback by type key — the switch this PR removes |
| D-5 | `EvidenceSubjectKindStyle.resolve(_ presentation: CatalogSubjectTypePresentation?)` is the one entry; `forKind` and the `typeKey:` parameter go. `PropertiesTypeChrome.ink(presentation:)` drops `typeKey:`: bridge → `textMuted`, else the ink token, else `textPrimary` (nil included); `resolve` takes ink from it | A type key no longer decides a color | — |
| D-6 | `EvidenceGraphEdgeLayer`, `EvidenceGraphEdgesHost` and `EvidenceGraphConnectRubberBand` take `presentations: [String: CatalogSubjectTypePresentation]`, passed `model.presentationByKind`; each looks up `presentations[kind.rawValue]` | The graph model already holds them | Putting presentations on `EvidenceGraphSnapshot` — a graph read does not own vocabulary |
| D-7 | `PromoteModel.presentation(for typeKey: String)` reads `PropertiesSnapshot` through `session.queryHandle(propertiesKey)`, as `EvidenceGraphModel.presentation(for:)` does. `PromoteKindTile` takes `presentation:`; `PromoteAlignmentRow.kindMark` passes `model.presentation(for: row.kind.rawValue)`. `warmSourceKeys()` also awaits `propertiesKey` | Rows exist only after `load()`, so tiles never draw without tokens | — |
| D-8 | `EvidenceGraphModel.paletteKinds: [EvidencePrimaryKind]` is `fieldsSnapshot.typesInPaletteOrder` mapped through `EvidencePrimaryKind(rawValue:)`, then any `allCases` not yet listed, in enum order. The palette iterates it | Reuses the existing sort; the palette never loses a tool before the vocabulary loads | Sorting `allCases` with its own comparator — a second copy of `typesInPaletteOrder` |
| D-9 | `EvidenceGraphView.body` shows its `ProgressView` while `fieldsHandle.read.isLoading`. A failed fields read shows the graph, with neutral kind colors (D-4) | No card draws neutral during a normal load (AC-1.4); a failed read never spins forever | Gating each card — edges and cards would load out of step |
| D-10 | `FakeStore.syntheticPresentation` groups type keys by the seed's families (person, relationship, source → Person; event, participation → Event; place, location, place_relationship → Place) and gives any other key empty color tokens. It sets `bandToken` | The fake matches the seed and draws an unknown key neutral, as the app does | A Go-written fixture — S18-38's scope |
| D-11 | The parity row compares the sorted unique set of every seeded type's non-empty ink, tint, chip, line and band tokens with `PVKindColorToken`'s cases, exactly. Helper `subjectColorTokens()` *(new)* beside `subjectMarkSymbols()` | An exact set also fails on a Swift token no kind uses | Subset check — dead tokens linger |

**Rules this plan bends.** None.

## 6. Design

### Codebase fit

| New *(this PR adds)* | Kind | Closest existing | Why not reuse or extend it |
| --- | --- | --- | --- |
| `PVKindColorToken` *(new)* | type | `PVColor.subjectPerson*` statics; the switches in `EvidenceSubjectKindStyle` | It is the extension: names the statics without copying values |
| `PVColor.subjectKind(_:)` *(new)* | func | `PVColor.onSelection` (a `PVColor` func) | — |
| `static let neutral: EvidenceSubjectKindStyle` *(new)* | static | `PropertiesTypeChrome.ink`'s `textPrimary` default | Extends that default to all five roles |
| `presentation.BandToken`, `Presentation.BandToken` *(new)* | field | `ChipToken` | — |
| `SubjectTypePresentation.band_token = 15` *(new)* | proto field | `chip_token = 6` | — |
| `CatalogSubjectTypePresentation.bandToken` *(new)* | field | `chipToken` | — |
| `EvidenceGraphModel.paletteKinds` *(new)* | property | `PropertiesSnapshot.typesInPaletteOrder` | Reads it; adds only the kind mapping |
| `PromoteModel.presentation(for:)` *(new)* | func | `EvidenceGraphModel.presentation(for:)` | Different model; same two lines |
| `subjectColorTokens()` *(new)* | test helper | `subjectMarkSymbols()` | Different registry field |
| `macos/ProvenenciaTests/EvidenceSubjectKindStyleTests.swift` *(new)* | test file | `PropertiesModelTests.swift` | Style lives in EvidenceGraph, not Properties |
| `CatalogSubjectTypePresentation.fixture(_ key: String, role: String, sort: Int, family: String = "")` *(new)* in `macos/ProvenenciaTests/CatalogFixtures.swift` | test helper | private `PropertiesModelTests.presentation(_:role:sort:)` | Two test files need it; it replaces the private helper. A non-empty `family` (`"Person"`) sets all five tokens to `subject<family><Role>`; empty sets all five to `""` |

**Builds on.** `subjectvocab` presentation tokens (S7-09), `PropertiesSnapshot.presentationsByKey`, `TestSwiftVocabularyMatchesGo` rows, `add-seeded-vocabulary` (presentation is compiled, no migration, no dogfood script).
**Deletes.** `EvidenceSubjectKindStyle.forKind`, `TokenRole`, `band(chipToken:fallbackTypeKey:)`, `color(token:fallbackTypeKey:role:)`; the token and type-key switches in `PropertiesTypeChrome.ink`; `EdgeFromToken`/`EdgeToToken` in `registry.go`, `subjectvocab.go`, `subject_defs.go`, `engine.proto`, `CatalogSubjectTypePresentation`, `GoStore`, `FakeStore` and the `PropertiesModelTests` helper; the person default in `FakeStore.syntheticPresentation`.
**Next adds.** S17-03: new values behind the same 15 names, plus organization names — one `PVKindColorToken` case and one `PVColor` static per token, caught by the parity row. S17-04: an organization `seedTypes` entry with its tokens; no Swift switch.

### Reach

| New path or state | Destination | Checked: resets on the new id · handles a missing referent · shows the state |
| --- | --- | --- |
| A presentation with an unknown or empty token | `EvidenceSubjectKindStyle.resolve`, `PropertiesTypeChrome.ink` | Neutral per role (D-4); T-4 |
| Fields read loading on graph open | `EvidenceGraphView.body` | Progress view, as before the handles exist (D-9) |
| Fields read failed on graph open | `EvidenceGraphContent` | Draws with neutral kind colors; the existing graph error and toasts are unchanged |

### Scale

None — each draw replaces a string switch with one enum init; no list, write or cache changes.

### Edges

- **Assumptions.** Every seeded token name resolves: T-1. Each kind's five tokens are one family: T-2.
- **Neighbors.** Relationship and source carry person tokens in the seed and keep person colors from their own tokens (T-4, AC-1.2). Bridges keep `textMuted` ink on the Properties strip (T-5).
- **Removed inputs.** None — presentation is compiled, never deleted.
- **Real data.** Over the shipped `seedTypes`: 8 types, 3 families, 15 distinct token names (5 roles × 3), all resolved.
- **Untrusted size.** None — tokens come from the compiled registry.

### Schema

None — presentation is compiled in `subjectvocab`, not a catalog table.

### Go core

| Package | Change |
| --- | --- |
| `core/database/subjectvocab` | `presentation.BandToken`, `Presentation.BandToken` *(new)*, set for all 8 seed types; edge token fields deleted (D-2, D-3) |

### FFI

`api/proto/engine.proto` `SubjectTypePresentation`: `string band_token = 15;` *(new)*; `reserved 8, 9; reserved "edge_from_token", "edge_to_token";`. Handler `subjectTypePresentationProto` sets `BandToken`. Regenerate with `./scripts/generate-proto.sh`.

### macOS

| Building block | Component | Home | Notes |
| --- | --- | --- | --- |
| Token resolver | `PVKindColorToken` | `macos/App/DesignSystem/Tokens/PVColor.swift` | Top-level enum after `PVColor`; closing brace at column 0 (the parity reader needs it) |
| Kind style | `EvidenceSubjectKindStyle` | existing file | D-4, D-5 |
| Strip ink | `PropertiesTypeChrome.ink(presentation:)` | `Features/Catalog/SubjectTypeChrome.swift` | D-5 |
| Edges | `EvidenceGraphEdgeLayer`, `EvidenceGraphEdgesHost`, `EvidenceGraphConnectRubberBand` | existing file | D-6 |
| Promote tile | `PromoteKindTile` | `PromoteView.swift` | D-7 |
| Palette | `EvidenceGraphPalette` | existing file | `ForEach(model.paletteKinds)` (D-8) |

States: loading D-9; failed fields read D-9; unknown token D-4.

### Strings

None — no copy changes.

## 7. Steps

**STEP-1 — Band token in the registry; edge tokens out**
Files: `core/database/subjectvocab/registry.go`, `subjectvocab.go`, `subjectvocab_test.go`. Skill: `add-seeded-vocabulary`.
Do: D-2, D-3 in Go. Extend the "registry presentation and connect rules" case per T-2.
Check: `CGO_ENABLED=1 go test -tags fts5 ./core/database/subjectvocab/` passes.

**STEP-2 — Wire and Swift model**
Files: `api/proto/engine.proto`, `api/ffi/handlers/subject_defs.go`, `subject_defs_test.go`, generated `engine.pb.go` and `engine.pb.swift`, `GenealogyStore.swift`, `GoStore.swift`, `FakeStore.swift`, `CatalogFixtures.swift` and `PropertiesModelTests.swift` (the fixture helper replaces the private one). Skill: `add-ffi-handler`.
Do: §6 FFI; `bandToken` on `CatalogSubjectTypePresentation`, mapped in `GoStore`; D-10.
Check: `./scripts/generate-proto.sh` clean; `CGO_ENABLED=1 go test -tags fts5 ./api/...` passes (T-3); `xcodebuild build-for-testing -project macos/Provenencia.xcodeproj -scheme Provenencia -destination 'platform=macOS' CODE_SIGNING_ALLOWED=NO` succeeds.

**STEP-3 — Token resolver and parity row**
Files: `PVColor.swift`, `api/ffi/swift_vocabulary_test.go`. Skill: `add-ui-component`.
Do: D-1, D-11. Add `swiftColors = "../../macos/App/DesignSystem/Tokens/PVColor.swift"` and the row `name: "subject color tokens", enum: "PVKindColorToken", re: rawCase`.
Check: `go test -tags fts5 ./api/ffi/ -run TestSwiftVocabularyMatchesGo` passes; misspelling one seed token locally fails it (AC-2.2), then revert; `xcodebuild build-for-testing -project macos/Provenencia.xcodeproj -scheme Provenencia -destination 'platform=macOS' CODE_SIGNING_ALLOWED=NO` succeeds.

**STEP-4 — Styles read tokens only; every caller passes a presentation**
Files: `EvidenceSubjectKindStyle.swift`, `SubjectTypeChrome.swift`, `PropertiesView.swift`, `EvidenceCardView.swift`, `EvidenceGraphView.swift` (create form, edges host), `EvidenceGraphPalette.swift`, `EvidenceGraphEdgeLayer.swift`, `PromoteView.swift`, `PromoteModel.swift`, `EvidenceSubjectKindStyleTests.swift` *(new)*, `PropertiesModelTests.swift`, `PromoteModelTests.swift`. Skill: `add-swift-test`.
Do: D-4, D-5, D-6, D-7. Callers that already hold a presentation pass it.
Check: `rg -n "forKind|fallbackTypeKey" macos/App` has no hit; T-4, T-5, T-7 pass.

**STEP-5 — Palette order and graph gate**
Files: `EvidenceGraphModel.swift`, `EvidenceGraphPalette.swift`, `EvidenceGraphView.swift`, `EvidenceGraphModelTests.swift`.
Do: D-8, D-9.
Check: T-6 passes; `xcodebuild test` passes.

**STEP-6 — Docs**
Files: `macos/App/DesignSystem/README.md` (token file map row for `PVColor.swift`: `PVKindColorToken` resolves the engine's kind color token names), `docs/design-system-layers.md` (one sentence at the `DesignSystem/Tokens/` row: kind colors are tokens named by the engine, resolved by `PVKindColorToken`), `.cursor/rules/macos-client.mdc` (add `PVKindColorToken` to the enums pinned beside their owner), `.agents/skills/add-seeded-vocabulary/SKILL.md` (after "Capabilities and presentation tokens stay in the compiled `subjectvocab`": a new color token name needs a `PVKindColorToken` case and a `PVColor` static; the parity row fails otherwise), `docs/deployment-plan/spike-17/completed.md`, `deployment-plan.md` (map row), this plan.
Do: per the Definition of done.
Check: links resolve; `scripts/check-pr.sh` prints `check-pr: PASS`.

Commits: one per behavior. The subject is one full imperative sentence that says what changed for the researcher, ending in a period, like the rest of `git log` ("Restore list scroll after the sort is applied."). No WIP commits.

## 8. Tests

| ID | Layer | File · test | Case: input → expected | Covers |
| --- | --- | --- | --- | --- |
| T-1 | Go | `api/ffi/swift_vocabulary_test.go` `TestSwiftVocabularyMatchesGo/subject_color_tokens` *(new row)* | Seed tokens vs `PVKindColorToken` cases → equal sets (15) | AC-2.2, D-11 |
| T-2 | Go | `core/database/subjectvocab/subjectvocab_test.go` "registry presentation and connect rules" | Every `AllTypes()` entry → ink, tint, chip, line, band non-empty, and all five start with the chip token minus its `Chip` suffix (`subjectPerson`) | D-2 |
| T-3 | Go | `api/ffi/handlers/subject_defs_test.go` `TestGetPropertiesWorkspace` | Person group presentation → `GetBandToken() == "subjectPersonBand"` | AC-2.4 |
| T-4 | Swift | `EvidenceSubjectKindStyleTests.swift` *(new)* `seededTokensResolve`, `relationshipReadsItsOwnPersonTokens`, `missingPresentationIsNeutral`, `unknownTokenIsNeutralForThatRoleOnly` | Fixture person tokens → `PVColor.subjectPerson*` (band included); relationship fixture (role bridge, family Person) → person tint, line, chip, band and ink `textMuted`; source (reification, Person) → all five person; nil → `neutral`; tint `subjectOrganizationTint` → `surfaceSunken`, other roles resolved. Colors compare through `PVPainter.color(_:in:)` in aqua and darkAqua, as `PropertiesModelTests` does at line ~603 | AC-1.1, AC-1.2, AC-2.1, D-4 |
| T-5 | Swift | `PropertiesModelTests.swift` `typeInkReadsTokensOnly` *(new)* | Bridge → `textMuted`; place ink token → `subjectPlaceInk`; nil → `textPrimary` | AC-2.1, D-5 |
| T-6 | Swift | `EvidenceGraphModelTests.swift` `paletteKindsFollowPaletteSort` *(new)* | `FakeStore.subjectTypesByProject` person, event, place and `subjectTypePresentations` fixtures place 0, person 1, event 2, after `prepare()` → `[.place, .person, .event]`; before `prepare()` (no fields snapshot) → `[.person, .event, .place]` | AC-1.3, AC-2.3, D-8 |
| T-7 | Swift | `PromoteModelTests.swift` `presentationReadsTheVocabulary` *(new)* | Fake event type seeded; the test queries `propertiesKey` as it queries the sources keys (the view's `.task` does this in the app), then `load()` → `presentation(for: "event")?.bandToken == "subjectEventBand"` (FakeStore synthetic) | D-7, D-10 |

Must stay green: everything `scripts/check-pr.sh` runs. Most likely to break: `EvidenceGraphModelTests`, `PropertiesModelTests`, `PromoteModelTests`, `TestSwiftVocabularyMatchesGo`.

## 9. Definition of done

```
- [ ] Every AC in §2 is true: test name or manual check line for each
- [ ] Every T-# in §8 exists and passes
- [ ] scripts/check-pr.sh prints check-pr: PASS (gofmt, go vet, go test, Xcode tests with no Swift warning, catalog and plan-doc checks)
- [ ] No Out line was implemented; no code outside §4 / §6 was refactored
- [ ] New user-facing copy is in L10n + Localizable.xcstrings; no stale strings left (none expected)
- [ ] Sweep: `forKind`, `edgeFromToken`, `edgeToToken`, `EdgeFromToken`, `edge_from_token` `rg`'d across `.agents/`, `.cursor/rules/`, `docs/*.md`, `macos/`, `api/`, `core/` and `L10n.swift` with no hit left outside the proto `reserved` line; `scripts/check-guidance-names.py` passes (check-pr runs it)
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
4. Open Properties: the person, event and place strips' type ink matches `main`; bridge strips are muted; Source reads in person ink.
5. Open Promote from that graph: each row's kind tile matches `main`.
6. Quit and relaunch straight onto the graph (restored location): a progress view, then colored cards; no uncolored card flashes (AC-1.4).

## 11. Risks and stop conditions

| Risk | Mitigation |
| --- | --- |
| A kind color drawn from a site this plan does not name | STEP-4's `rg` check; manual check 1–5 against `main` screenshots |
| D-9 slows graph open | The fields read is warmed by `PlaceRegistry` with the graph; the gate waits only on a cold load |

**Stop and report if:**

- `rg -n "subject(Person|Event|Place)(Ink|Tint|Line|Chip|Band)" macos/App` finds a use outside `PVColor.swift`, `PVKindColorToken` and `FakeStore` that §4 does not list.
- `PVPainter` resolves a `PVKindColorToken` color differently from the `PVColor` static it names (T-4 compares them).
- A screenshot in manual check 1–5 differs from `main`.
- `./scripts/generate-proto.sh` cannot run (protoc or a plugin missing). Do not hand-edit `engine.pb.go` or `engine.pb.swift`.
- `fieldsHandle.read` cannot tell loading from failed for `PropertiesSnapshot`, so D-9 would spin on a failed read.

## 12. Open questions

None.

## 13. PR

**Title:** S17-02 — App kind colors from the engine
**Body:** objective in one sentence; what shipped against each US; AC evidence; deviations from the plan; manual check; `Plan: docs/deployment-plan/spike-17/prs/S17-02-app-kind-colors.md`.
