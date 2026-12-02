# S17-17 — App kind descriptors

**Status:** Draft
**Spike / slice:** Spike 17 · Slice 1 — Kinds as data
**Map row:** [`../deployment-plan.md`](../deployment-plan.md#pr-map)
**Brief:** — (no chrome change: every string, mark and section reads as before; only where each is looked up moves)
**Board:** —
**Depends on:** S18-01 (landed [#1075](https://github.com/Jake-Robins-Studios/provenencia/pull/1075)), S17-02 (landed [#1085](https://github.com/Jake-Robins-Studios/provenencia/pull/1085))
**Blocks:** S17-04
**Branch:** `s17-17-app-kind-descriptors`
**Version bump:** patch — a Swift refactor with no new feature ([`docs/versioning.md`](../../../versioning.md)); 0.63.7 → 0.63.8
**Skills to load:** [`add-localized-string`](../../../../.agents/skills/add-localized-string/SKILL.md), [`add-swift-test`](../../../../.agents/skills/add-swift-test/SKILL.md), [`add-searchable-kind`](../../../../.agents/skills/add-searchable-kind/SKILL.md) (the Swift hit rows only)
**Rules that bind:** `.cursor/rules/macos-client.mdc`, `.cursor/rules/macos-l10n.mdc`, `.cursor/rules/swift-tests.mdc`, `.cursor/rules/go-tests.mdc`
**Context:** working rule "Organization is a fourth primary kind, and kinds are data" ([map](../deployment-plan.md#kinds-and-vocabulary)); [`add-localized-string` § Whole phrases](../../../../.agents/skills/add-localized-string/SKILL.md#whole-phrases)
**Planned:** 2026-12-02 against `main` @ `b055f69`
**Review:** — (not reviewed yet)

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

Each primary kind's copy and wiring in the Mac app become one descriptor, read through one exhaustive switch on `EvidencePrimaryKind`. The roughly twenty person/event/place switches in the graph, Promote, Unpromote, search and `L10n` read it instead. Promote's sections follow the engine's palette order, as the graph palette does. A bridge type the engine seeds that Swift does not know fails a Go test instead of vanishing from the graph.

**Why now.** S17-04 makes organization a primary kind. With this PR it adds one `EvidencePrimaryKind` case, one `PrimaryKindCopy` value and one descriptor arm, and the compiler names nothing else.

**What stays.** Every string reads as today: catalog keys, values and comments are unchanged. `EvidencePrimaryKind` stays the typed type key, pinned to Go by the "primary kinds" parity row. Per-kind content that really differs stays per kind: the summary types and their `GoStore` mapping, event titles and dating on graph cards, the bridge copy and the composer's bridge wording.

## 2. User stories

**US-1.** As a researcher, every kind reads exactly as before.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-1.1 | The graph palette, armed hint, create and edit sheets, card footer and its VoiceOver action, for each primary kind | Same text as on `main` (manual check 1–2) |
| AC-1.2 | Promote with person, event and place rows; the seeded `PaletteSort` (person 0, event 1, place 2) | Sections People, Events, Places in that order; New, search placeholder, no-matches and duplicate copy as on `main` |
| AC-1.3 | Unpromote on a person, an event and a place | The keep, delete and check-failed messages as on `main` |
| AC-1.4 | Omnibar hits for a person, an event, a place, a Source | Kind labels and fallback marks as on `main` |

**US-2.** As a contributor, a primary kind's copy and wiring are one entry.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-2.1 | Each kind's `descriptor.copy` | Every field's catalog key names that kind (`promote.new.event` for `.event`), and no two kinds share a key |
| AC-2.2 | Palette order place 0, person 1, event 2; rows of all three kinds | Promote sections place, person, event |
| AC-2.3 | Palette order names only person and place; rows of all three kinds | Sections person, place, then event |
| AC-2.4 | `subjectvocab` seeds a bridge type with no `EvidenceBridgeKind` case | `TestSwiftVocabularyMatchesGo` "bridge kinds" fails |
| AC-2.5 | `rg -n "case \.person:" macos/App --glob '!**/Generated/**'` | Hits only `PrimaryKindDescriptor.swift` and `PVColor.swift` |

## 3. Scope

| In | Covered by |
| --- | --- |
| `L10n.PrimaryKindCopy`, `PrimaryKindDescriptor` and `EvidencePrimaryKind.descriptor` | STEP-1, AC-2.1 |
| Graph, Promote, Unpromote and search copy read the descriptor; the per-kind statics and wrappers go | STEP-1, STEP-2, AC-1.1, AC-1.3, AC-1.4 |
| Marks from `PVMarkKey(subjectTypeKey:)` for primary and bridge kinds | STEP-1, AC-1.4 |
| Card naming, edge noun and open-handle wiring read the descriptor | STEP-2, AC-1.1 |
| Promote sections in palette order through one shared rule | STEP-3, AC-1.2, AC-2.2, AC-2.3 |
| Search hits read the descriptor; `CatalogSearchKind.init(_:)` goes | STEP-4, AC-1.4 |
| "bridge kinds" parity row | STEP-5, AC-2.4 |
| Docs and guidance | STEP-6 |

| Out | Home |
| --- | --- |
| The organization kind, its copy and its descriptor | S17-04 |
| Bridge copy: `editDialogTitle`'s bridge arm, `ConnectionSentenceRegistry`, the composer's bridge switches | S17-04 adds its two bridges there |
| `GoStore.mapConclusionSummary`, `ConclusionSummaryDisplay` and `CatalogConclusionSummary` switches | Not planned: per-kind summary content (working rule) |
| Event title and dating checks (`kind == .event`) in `EvidenceGraphSnapshot` and `EvidenceBridgeEdgeSummary` | Not planned: per-kind content |
| Workspace sections, sidebar and lists | S17-09 |
| `CitationComposerAuthoring.typeRank` reading palette order | Not planned: it ranks by `allCases`, which has no per-kind switch |
| `ConnectionSentenceRegistry.kind(bridgeTypeKey:)`'s participation fallback | Not planned: the parity row makes it unreachable for seeded types |

## 4. Current state

| Area | Where | Today |
| --- | --- | --- |
| Kinds | `macos/App/Features/Workspace/Session/EvidenceGraphSnapshot.swift` `EvidencePrimaryKind`, `EvidenceBridgeKind` (lines 4–16) | Bare enums; only the primary one is pinned to Go |
| Marks | `Features/EvidenceGraph/EvidenceCanvasInputMode.swift` `EvidencePrimaryKind.markKey`, `EvidenceBridgeKind.markKey` (53–72) | Hand switches; `PVGlyphTests.evidenceKindsAgreeWithTheSubjectRule` already pins them to `PVMarkKey(subjectTypeKey:)` |
| Graph copy | `Features/EvidenceGraph/EvidenceGraphModel.swift` `createDialogTitle()` (1225), `editDialogTitle()` (1236), `createDialogTitle(for:)` (1262), `bridgeCreateTitle(for:)` (1270), `toolName(for:)` (1287), `armedHint(for:)` (1295), `defaultLabel(for:)` (1343) | Per-kind switches; `createDialogTitle(for:)` and `bridgeCreateTitle(for:)` have no caller |
| Open handle | `EvidenceGraphModel.openHandle(subjectID:)` (953) | Switch on `membership.kind` strings; person title from `membershipTitle`, event and place from `placed.displayName` |
| Graph copy callers | `EvidenceGraphPalette.swift:45`, `EvidenceGraphView.swift:266`, `:451`, `EvidenceGraphModel.swift:638`, `:1214`, `:1307`, `:1338`; `EvidenceCardView.swift:559` `openHandlePage(kind:)`; `EvidenceSubjectCard.swift:314` | Call the wrappers above |
| Card naming | `EvidenceGraphSnapshot.swift` `namingValue(for:orders:)` (89) | Switch on `(kind, propertyKey)`: person `name`, place `toponym` |
| Edge noun | `Features/Catalog/Connect/EvidenceBridgeEdgeSummary.swift` `identityPropertyKey(for:)` (76) | Exhaustive switch: name, event_type, toponym |
| Palette order | `EvidenceGraphModel.paletteKinds` (340) | The rule lives only here |
| Promote | `Features/Promote/PromoteView.swift` private `Section`, `sections`, `kindSection` (199–232); `PromoteAlignmentRow` 345, 481, 516 | Three hand-listed sections; per-kind `L10n` calls |
| Promote copy | `Platform/L10n.swift` `L10n.Promote.kindPerson/Event/Place` (1388), `duplicateBody(_:)` (1539), `newOption(_:)` (1551), `searchPlaceholder(_:)` (1560), `searchNoMatches(_:query:)` (1572) | Per-kind statics and switches |
| Graph copy | `L10n.EvidenceGraph.toolPerson…` (1616), `armedHint…` (1652), `add…Title` (1676), `edit…Title` (1706), `defaultLabel…` (2023), `openHandlePage(kind:)` (1808), `openHandleAccessibility(kind:ref:)` (1831), `addRelationshipTitle`, `addParticipationTitle`, `addLocationTitle`, `addPlaceRelationshipTitle` (2083–2104) | Per-kind statics and switches; the four bridge add titles are read only by the dead `bridgeCreateTitle` |
| Unpromote copy | `L10n.Unpromote.confirmMessage(kind:)` (9676), `confirmPreflightFailed(kind:)` (9701), `confirmMessageDeletes(kind:handle:)` (9726) | Per-kind switches |
| Search | `Platform/CatalogSearchKind.swift` `init(_ kind: EvidencePrimaryKind)`; `Features/Catalog/Search/CatalogSearchHitPresentation.swift` `kindLabel(for:)`, `fallbackMark(for:)`, `leadThumbnail(for:)`; `L10n.Workspace.omnibarKindPerson/Event/Place` (1281) | `init(_:)` has no caller; the presentation switches list the three kinds |
| Parity | `api/ffi/swift_vocabulary_test.go` `TestSwiftVocabularyMatchesGo`, `sectionCase` (434), `swiftGraphKinds` (55) | No row for `EvidenceBridgeKind` |
| Tests | `EvidenceGraphModelTests.paletteKindsFollowTheEngine` (259), `promotedEventOpensItsPage` (2222) and the person case above it; `EvidenceGraphSnapshotTests.displayNameUsesEachKindsNamingProperty` (473); `CatalogSearchTests` (321–326, and its `omnibarKindPerson` use); `L10nResolutionTests`; `UnpromoteFlowTests`; `PVGlyphTests` | Cover today's behavior |

**Precedent.** `CatalogQueryKey.Kind.descriptor` (`Features/Workspace/Session/CatalogQueryRegistry.swift:140`): one exhaustive switch returns each case's descriptor, so a new case does not compile without its arm. `PVKindColorSet.colors` (S17-02) is the same shape for colors.

## 5. Decisions

| ID | Decision | Why | Rejected |
| --- | --- | --- | --- |
| D-1 | `EvidencePrimaryKind` stays the enum. `PrimaryKindDescriptor` holds a kind's copy and wiring; `EvidencePrimaryKind.descriptor` is one exhaustive switch returning a static per kind, as `CatalogQueryKey.Kind.descriptor` | The compiler names the one arm a new kind needs; the parity row keeps reading the enum's cases | A string-keyed struct or dictionary: loses exhaustiveness and needs a completeness test |
| D-2 | Per-kind copy is one `L10n.PrimaryKindCopy` value per kind in `L10n.swift`, built from the existing resources with keys, values and comments unchanged; whole phrases stay one key per kind | `add-localized-string`: copy lives in `L10n`, sentences are not spliced | Resources in feature code; one format with a kind argument |
| D-3 | An `L10n` function that returns `String` keeps its signature and reads `kind.descriptor.copy`. A per-kind static, and a function or model wrapper that only returns one of them, goes; callers read the copy field | One home per string; the formatters still need `L10n.format` | Keeping thin wrappers |
| D-4 | `markKey` on both enums is `PVMarkKey(subjectTypeKey: rawValue) ?? .fallback` | Same rule as Properties; the "subject marks" parity row and `PVGlyphTests` pin it | A mark field on the descriptor |
| D-5 | `CatalogSearchKind.primaryKind` reads `EvidencePrimaryKind(rawValue:)`. `kindLabel`, `fallbackMark` and `leadThumbnail` answer a primary kind from its descriptor first; their switches name only the non-primary kinds and end in `default` | A primary kind becomes searchable (S17-10) with no presentation arm | An arm listing person, event, place |
| D-6 | `EvidencePrimaryKind.inPaletteOrder(_:)` is the one order rule (today's `paletteKinds` body); the graph palette and Promote call it. Promote reads the session's warm Properties handle without awaiting, so its load still never waits on it | One rule; S17-02 D-6 keeps Promote's load free of the Properties read | A second order in Promote |
| D-7 | Promote's sections are `PromoteSection.sections(rows:anchors:kinds:)`: one per kind in `kinds`, then any other kind with rows in `allCases` order; a kind with no rows and no anchors is dropped; the id is the type key | A kind the palette omits still shows its rows | Dropping rows of an unlisted kind |
| D-8 | `openHandle` takes the page section from `descriptor.detailSection` (nil: no page, returns nil) and titles every kind `membershipTitle(…)?.text ?? placed.displayName(orders:)` | One title rule for all kinds, the one the card footer already shows | A per-kind title branch |
| D-9 | Card naming reads `descriptor.namingPropertyKey` (person `name`, place `toponym`, event nil) through `ObservationValueDisplay.string`; the edge noun reads `descriptor.nounPropertyKey` | Removes two switches; `ObservationValueDisplay.string` returns a text toponym trimmed, as today | — |
| D-10 | A "bridge kinds" parity row pins `EvidenceBridgeKind` to `subjectvocab.AllTypes()` with `Role == subjectvocab.RoleBridge`, read with `sectionCase` | A bridge type Swift lacks fails a test instead of its cards vanishing in `EvidenceGraphSnapshot.build` | A runtime fallback kind |

**Rules this plan bends.** None.

## 6. Design

### Codebase fit

| New *(this PR adds)* | Kind | Closest existing | Why not reuse or extend it |
| --- | --- | --- | --- |
| `L10n.PrimaryKindCopy` *(new)*, statics `person`, `event`, `place` | struct | The per-kind statics it replaces | Groups them by kind instead of by screen |
| `PrimaryKindDescriptor` *(new)*, file `Features/Workspace/Session/PrimaryKindDescriptor.swift` *(new)* | struct + file | `CatalogQueryDescriptor` | Same shape for kinds |
| `EvidencePrimaryKind.descriptor` *(new)* | property | `CatalogQueryKey.Kind.descriptor` | — |
| `EvidencePrimaryKind.inPaletteOrder(_:)` *(new, moved)* | static func | `EvidenceGraphModel.paletteKinds` | Moved so Promote reads it |
| `PromoteSection` *(new, replaces the private `Section`)*, file `Features/Promote/PromoteSection.swift` *(new)* | struct + static func | `PromoteView.Section`, `sections`, `kindSection` | Out of the view so a test reaches it |
| `CatalogSearchKind.primaryKind` *(new)* | property | `CatalogSearchHit.searchKind` | — |
| `PrimaryKindDescriptorTests`, `PromoteSectionTests` *(new files)* | tests | `KindColorsTests` | — |

```swift
// L10n.swift
struct PrimaryKindCopy: Sendable {
    let promoteSection, promoteNew, promoteSearchPlaceholder, promoteSearchNoMatches, promoteDuplicateBody: LocalizedStringResource
    let graphTool, graphArmedHint, graphAddTitle, graphEditTitle, graphDefaultLabel: LocalizedStringResource
    let openPage, openAccessibility: LocalizedStringResource
    let unpromoteKeeps, unpromoteCheckFailed, unpromoteDeletes: LocalizedStringResource
    let searchHit: LocalizedStringResource
}

// PrimaryKindDescriptor.swift
struct PrimaryKindDescriptor: Sendable {
    let copy: L10n.PrimaryKindCopy
    let detailSection: WorkspaceSection?   // nil while the kind has no page
    let namingPropertyKey: String?        // the card's naming Observation
    let nounPropertyKey: String           // the bridge edge summary's noun
}
```

Field ← today's resource: `promoteSection` ← `L10n.Promote.kindPerson`; `promoteNew` ← `newOption`; `promoteSearchPlaceholder` ← `searchPlaceholder`; `promoteSearchNoMatches` and `promoteDuplicateBody` ← the resources inside `searchNoMatches` and `duplicateBody`; `graphTool` ← `toolPerson`; `graphArmedHint` ← `armedHintPerson`; `graphAddTitle` ← `addPersonTitle`; `graphEditTitle` ← `editPersonTitle`; `graphDefaultLabel` ← `defaultLabelPerson`; `openPage` ← `openHandlePage`; `openAccessibility` ← inside `openHandleAccessibility`; `unpromoteKeeps`, `unpromoteCheckFailed`, `unpromoteDeletes` ← inside `confirmMessage`, `confirmPreflightFailed`, `confirmMessageDeletes`; `searchHit` ← `L10n.Workspace.omnibarKindPerson`. Event and place likewise.

`createDialogTitle()` with nothing armed and `editDialogTitle()` with nothing editing keep their person fallback as `EvidencePrimaryKind.person.descriptor.copy.graphAddTitle` / `.graphEditTitle`.

**Builds on.** `CatalogQueryKey.Kind.descriptor`, `PVMarkKey(subjectTypeKey:)`, the "primary kinds" and "subject marks" parity rows, `PropertiesSnapshot.placeableTypesInPaletteOrder`.
**Deletes.** `L10n.Promote.kindPerson/Event/Place`, `newOption(_:)`, `searchPlaceholder(_:)`; `L10n.EvidenceGraph.toolPerson/Event/Place`, `armedHintPerson/Event/Place`, `addPersonTitle/Event/Place`, `editPersonTitle/Event/Place`, `defaultLabelPerson/Event/Place`, `openHandlePage(kind:)`; `L10n.Workspace.omnibarKindPerson/Event/Place` (each moves into `PrimaryKindCopy`). `EvidenceGraphModel.createDialogTitle(for:)` and `bridgeCreateTitle(for:)` (no caller), `toolName(for:)`, `armedHint(for:)`, `defaultLabel(for:)`; `L10n.EvidenceGraph.addRelationshipTitle`, `addParticipationTitle`, `addLocationTitle`, `addPlaceRelationshipTitle` and their four `Localizable.xcstrings` entries (`evidenceGraph.create.relationshipTitle` and siblings: their last reader goes). `EvidenceBridgeEdgeSummary.identityPropertyKey(for:)`; `PromoteView`'s private `Section`, `sections`, `kindSection`; `CatalogSearchKind.init(_:)`.
**Next adds.** S17-04: one `EvidencePrimaryKind` case, one `PrimaryKindCopy` static, one descriptor arm (`detailSection` nil until S17-08 or S17-09 give it a page), its `PVKindColorSet` case; its bridges join the "bridge kinds" row. S17-10: `case organization` in `CatalogSearchKind` reads the descriptor with no presentation arm.

### Reach

None — no new path into existing code. `openHandle` returns the same section and entity; only the carried title can differ for an event or place handle, and only until its page loads its own.

### Scale

None — copy lookups are a switch. `PromoteSection.sections` filters a page's rows once per kind (four kinds, a graph's rows).

### Edges

- **Assumptions.** `inPaletteOrder` dedups a kind listed twice (S17-02 Landed note): unchanged, `paletteKindsFollowTheEngine` holds it. Promote assumed three kinds in a fixed order; D-7 keeps every kind with rows (T-2).
- **Neighbors.** No snapshot, or one naming no primary kind: `allCases` order, as today (T-2, T-3). A snapshot naming only some kinds: the rest follow (AC-2.3). A Source hit and a `nil` kind keep the Source label (T-4).
- **Removed inputs.** None — no rule drops or decides an input.
- **Real data.** The seed: three primary kinds, all placeable at `PaletteSort` 0–2 (sections person, event, place); four bridge types (the parity row's want).
- **Untrusted size.** None — type keys are compiled.

### Schema

None.

### Go core

None — only the parity test (FFI below).

### FFI

`api/ffi/swift_vocabulary_test.go`: a `bridgeTypeKeys()` *(new)* helper (sorted keys of `subjectvocab.AllTypes()` with `Role == subjectvocab.RoleBridge`) and a row `name: "bridge kinds", path: swiftGraphKinds, enum: "EvidenceBridgeKind", re: sectionCase`. No proto change.

### macOS

| Building block | Component | Home | Notes |
| --- | --- | --- | --- |
| Promote sections | `PVSectionHeader` (unchanged) | `PromoteView.swift` | `ForEach` over `PromoteSection.sections(…, kinds: model.sectionKinds)`; `PromoteModel.sectionKinds` *(new)* is `EvidencePrimaryKind.inPaletteOrder` of the session's Properties handle value |
| Every other view | unchanged | existing files | Reads the descriptor |

### Strings

No catalog key changes, except the four dead bridge add titles removed (Deletes). Every per-kind resource moves into `L10n.PrimaryKindCopy` with its key, value and comment as they are.

## 7. Steps

**STEP-1 — Descriptor and copy**
Files: `L10n.swift`, `PrimaryKindDescriptor.swift` *(new)*, `EvidenceCanvasInputMode.swift`, `EvidenceGraphModel.swift`, `EvidenceGraphPalette.swift`, `EvidenceGraphView.swift`, `EvidenceCardView.swift`, `PromoteView.swift`, `CatalogSearchHitPresentation.swift` (label only), `Localizable.xcstrings`, `CatalogSearchTests.swift`, `PrimaryKindDescriptorTests.swift` *(new)*. Skill: `add-localized-string`.
Do: D-1 to D-4; move every resource the Codebase fit table maps into `PrimaryKindCopy`; rewire every caller in §4; the Deletes for copy.
Check: `python3 scripts/check-localizable-xcstrings.py` passes; `xcodebuild test -project macos/Provenencia.xcodeproj -scheme Provenencia -destination 'platform=macOS' CODE_SIGNING_ALLOWED=NO -only-testing:ProvenenciaTests/PrimaryKindDescriptorTests -only-testing:ProvenenciaTests/L10nResolutionTests -only-testing:ProvenenciaTests/UnpromoteFlowTests -only-testing:ProvenenciaTests/PVGlyphTests -only-testing:ProvenenciaTests/CatalogSearchTests` passes.

**STEP-2 — Graph wiring**
Files: `EvidenceGraphModel.swift` (`openHandle`), `EvidenceGraphSnapshot.swift` (`namingValue`), `EvidenceBridgeEdgeSummary.swift`. Skill: `add-swift-test`.
Do: D-8, D-9.
Check: `-only-testing:ProvenenciaTests/EvidenceGraphModelTests -only-testing:ProvenenciaTests/EvidenceGraphSnapshotTests -only-testing:ProvenenciaTests/EvidenceBridgeEdgeSummaryTests` passes.

**STEP-3 — Promote sections in palette order**
Files: `PrimaryKindDescriptor.swift` (`inPaletteOrder`), `EvidenceGraphModel.swift` (`paletteKinds` calls it), `PromoteSection.swift` *(new)*, `PromoteModel.swift` (`sectionKinds`), `PromoteView.swift`, `PromoteSectionTests.swift` *(new)*.
Do: D-6, D-7.
Check: `-only-testing:ProvenenciaTests/PromoteSectionTests -only-testing:ProvenenciaTests/PromoteModelTests -only-testing:ProvenenciaTests/EvidenceGraphModelTests` passes.

**STEP-4 — Search hits**
Files: `CatalogSearchKind.swift`, `CatalogSearchHitPresentation.swift`, `CatalogSearchTests.swift`. Skill: `add-searchable-kind` (Swift rows).
Do: D-5; delete `CatalogSearchKind.init(_:)`.
Check: `-only-testing:ProvenenciaTests/CatalogSearchTests` passes.

**STEP-5 — Bridge kinds pinned**
Files: `api/ffi/swift_vocabulary_test.go`.
Do: D-10.
Check: `CGO_ENABLED=1 go test -tags fts5 ./api/ffi/ -run TestSwiftVocabularyMatchesGo` passes; with `case location` removed from `EvidenceBridgeKind` locally, it fails naming `location` (revert after).

**STEP-6 — Docs and version**
Files:
- `.cursor/rules/macos-client.mdc:20`: after the parity sentence, add "A primary kind's copy and wiring are its `PrimaryKindDescriptor` (`EvidencePrimaryKind.descriptor`, one exhaustive switch); no other switch lists the kinds."
- `.agents/skills/add-seeded-vocabulary/SKILL.md:65`: "a new primary kind needs a `PVKindColorSet` case, a `PrimaryKindDescriptor` arm and an `L10n.PrimaryKindCopy` beside its `EvidencePrimaryKind` case; a new bridge, an `EvidenceBridgeKind` case (the \"bridge kinds\" parity row)."
- `.agents/skills/add-searchable-kind/SKILL.md:34`: "the compiler then asks for nothing: a primary kind's label and mark come from its `PrimaryKindDescriptor`; any other kind adds a `kindLabel` and `leadThumbnail` arm."
- `VERSION`, `core/version.go`, `MARKETING_VERSION`: 0.63.8.
- `completed.md`, the map row, this plan: per the Definition of done.
Check: `scripts/check-pr.sh` prints `check-pr: PASS`.

Commits: one per behavior. The subject is one full imperative sentence that says what changed for the researcher, ending in a period, like the rest of `git log` ("Restore list scroll after the sort is applied."). No WIP commits.

## 8. Tests

| ID | Layer | File · test | Case: input → expected | Covers |
| --- | --- | --- | --- | --- |
| T-1 | Swift | `PrimaryKindDescriptorTests.swift` `eachKindsCopyNamesItsKind` *(new)* | For every `PrimaryKindCopy` field (a key-path list in the test) and every kind: `key.lowercased()` contains `kind.rawValue`; the three keys per field differ; `L10n.string` is non-empty | AC-2.1, D-2 |
| T-2 | Swift | `PromoteSectionTests.swift` `sectionsFollowTheKinds` *(new)* | One working row per kind, one person anchor. Kinds `[.place, .person, .event]` → ids `["place", "person", "event"]`, titles `kind.descriptor.copy.promoteSection`, person meta `sectionCountPromoted(rows: 2, promoted: 1)`. Kinds `[.person, .place]` → `["person", "place", "event"]`. No event rows → no event section | AC-1.2, AC-2.2, AC-2.3, D-7 |
| T-3 | Swift | `EvidenceGraphModelTests.paletteKindsFollowTheEngine` (kept) | As today, through `inPaletteOrder` | D-6 |
| T-4 | Swift | `CatalogSearchTests` `primaryHitsReadTheirDescriptor` *(new)*; `aConclusionHitWithAPictureLeadsWithIt` (kept) | For each kind: `kindLabel(for: CatalogSearchKind(rawValue: kind.rawValue)).key == kind.descriptor.copy.searchHit.key`, `fallbackMark == kind.markKey`; `.source` and `nil` → `L10n.Workspace.omnibarKindSource` | AC-1.4, D-5 |
| T-5 | Swift | `EvidenceGraphModelTests` `promotedEventOpensItsPage` and the person case above it (kept) | Same sections, ids and titles | AC-1.1, D-8 |
| T-6 | Swift | `EvidenceGraphSnapshotTests.displayNameUsesEachKindsNamingProperty`, `displayNameSkipsDeniedAndBlankValues` (kept); `EvidenceBridgeEdgeSummaryTests` (kept) | As today | D-9 |
| T-7 | Swift | `PVGlyphTests.evidenceKindsAgreeWithTheSubjectRule`, `L10nResolutionTests`, `UnpromoteFlowTests` (kept) | As today | AC-1.3, D-3, D-4 |
| T-8 | Go | `swift_vocabulary_test.go` `TestSwiftVocabularyMatchesGo` "bridge kinds" *(new row)* | Swift cases `place_relationship`, `relationship`, `participation`, `location` == Go's bridge keys | AC-2.4, D-10 |

Must stay green: everything `scripts/check-pr.sh` runs. Most likely to break: `EvidenceGraphModelTests`, `CatalogSearchTests`, `L10nResolutionTests`, `TestSwiftVocabularyMatchesGo`, `check-localizable-xcstrings.py`.

## 9. Definition of done

```
- [ ] Every AC in §2 is true: test name or manual check line for each
- [ ] Every T-# in §8 exists and passes
- [ ] scripts/check-pr.sh prints check-pr: PASS (gofmt, go vet, go test, Xcode tests with no Swift warning, catalog and plan-doc checks)
- [ ] No Out line was implemented; no code outside §4 / §6 was refactored
- [ ] No user-facing copy changed; the four dead catalog entries are gone
- [ ] Sweep: each deleted name in §6 Deletes rg'd qualified (L10n.Promote.newOption, L10n.EvidenceGraph.toolPerson, omnibarKindPerson, identityPropertyKey, bridgeCreateTitle, CatalogSearchKind(…) init) across .agents/, .cursor/rules/, docs/*.md, macos/ with no hit left; AC-2.5's rg as stated; scripts/check-guidance-names.py passes
- [ ] Version bump: 0.63.8 in VERSION, core/version.go, MARKETING_VERSION together
- [ ] This plan: Status → Landed in #N (date); a Landed note lists every difference from the plan
- [ ] deployment-plan.md: map row status; completed.md: one short paragraph of what shipped
- [ ] STEP-6 guidance lines updated
- [ ] PR description: what shipped, AC evidence, deviations, manual check
```

## 10. Manual check

1. Open a graph with person, event and place cards. Hover each palette tool, arm it (the hint), place a card (sheet title and default label), edit it (sheet title). Text matches `main`.
2. Promote one card of each kind; each card's footer reads its handle's title and VoiceOver says "Open person …", "Open event …", "Open place …". Click the footer: the right page opens.
3. Open Promote all: People, Events, Places in that order; New, Find another record (placeholder, a query with no match) read per kind as on `main`.
4. Unpromote one of each kind: the confirm message matches `main`.
5. Omnibar: search a person, an event and a place; each row's kind label and fallback mark match `main`.
6. Run AC-2.5's `rg`: it hits only the two files named there.

## 11. Risks and stop conditions

| Risk | Mitigation |
| --- | --- |
| A string moves to the wrong kind or field | T-1; manual check 1–5 against `main` |

**Stop and report if:**

- `check-localizable-xcstrings.py` reports a key change other than the four deleted entries.
- A switch on `EvidencePrimaryKind` or a person/event/place `case` list exists outside §4 and the Out rows (AC-2.5's `rg`).
- `PromoteModelTests` needs `load()` to await the Properties read to pass.
- The "bridge kinds" row cannot read `EvidenceBridgeKind` with `sectionCase`.

## 12. Open questions

None.

## 13. PR

**Title:** S17-17 — App kind descriptors
**Body:** objective in one sentence; what shipped against each US; AC evidence; deviations from the plan; manual check; `Plan: docs/deployment-plan/spike-17/prs/S17-17-app-kind-descriptors.md`.
