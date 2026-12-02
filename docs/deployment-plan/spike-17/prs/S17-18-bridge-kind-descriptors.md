# S17-18 — Bridge kind descriptors

**Status:** Landed in [#1105](https://github.com/Jake-Robins-Studios/provenencia/pull/1105) (2026-12-02)
**Landed:** The version went 0.63.14 → 0.63.15, since `main` had passed the planned 0.63.14. `Piece` is `CitationBridgeSentence.Piece`, named from `BridgeComposerWording` without a move. A person and place pair, and a pair of two events, with no loaded rule read their own refusal copy, since `match` gives a refused rule (D-7). `reasonRole` takes only `term:`: with `namesTerm` gone the kind decided nothing, so the `kind:` D-3 named was dropped (user, 2026-12-02). Everything else is as planned.
**Spike / slice:** Spike 17 · Slice 3 — Organizations on the Evidence graph
**Map row:** [`../deployment-plan.md`](../deployment-plan.md#pr-map)
**Brief:** — (no chrome change: every bridge's copy, sentence and composer row reads as on `main`; only where each is looked up moves)
**Board:** —
**Depends on:** —
**Blocks:** S17-04
**Branch:** `s17-18-bridge-kind-descriptors`
**Version bump:** patch — a refactor with no new feature ([`docs/versioning.md`](../../../versioning.md)); the next patch after `main`'s version (0.63.13 → 0.63.14 at planning)
**Skills to load:** [`add-localized-string`](../../../../.agents/skills/add-localized-string/SKILL.md), [`add-swift-test`](../../../../.agents/skills/add-swift-test/SKILL.md)
**Rules that bind:** `.cursor/rules/macos-client.mdc`, `.cursor/rules/macos-l10n.mdc`, `.cursor/rules/swift-tests.mdc`
**Context:** working rule "Organization is a fourth primary kind, and kinds are data" ([map](../deployment-plan.md#kinds-and-vocabulary)); [S17-17](S17-17-app-kind-descriptors.md), the kind counterpart; [S17-04](S17-04-organizations-on-the-graph.md), which adds two bridges through this
**Planned:** 2026-12-02 against `main` @ `a6f2686`
**Review:** [`S17-18-bridge-kind-descriptors.review.md`](S17-18-bridge-kind-descriptors.review.md) — round 1 Fits with changes / Not ready, round 2 Ready with changes; answered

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

Each bridge kind's wiring in the Mac app becomes one descriptor behind one exhaustive switch: its connect sentence, its copy and its Citation composer wording. The composer orients a bridge's ends the way it saves them, through `ConnectEndpointBinding`, not by comparing `"person"` literals. A bridge card's term and sentence Properties come from its engine connect rule, read once in the snapshot, not from a Swift copy of the matrix. Refusal copy is one table keyed by the refused pair, ready for the graph toast to read in S17-04 (user, 2026-12-02).

**Why now.** S17-04 adds two bridges; with this PR each is one descriptor entry, and the parked `organization_relationship` ([`ideas/organizations-later.md`](../../../ideas/organizations-later.md)) one more.

**What stays.** Every string, sentence, phrase, end title and composer row for the four bridges; the graph's refusal toast (S17-04 moves it onto the table). `EvidenceBridgeKind`, pinned to Go. `CitationComposerAuthoring.termWording` and `ConnectionSentenceRegistry.sentences`, the per-term rows.

## 2. User stories

**US-1.** As a researcher, every bridge reads exactly as before.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-1.1 | A graph with a relationship, a participation, a location and a place relationship, cited and uncited | Card sentences, phrases, extra rows and edit sheet titles as on `main` |
| AC-1.2 | The composer with each of the four pairs, both pick orders, with and without a term | Kind label, pair hint, end titles, swap, sentence pieces, term placeholder, reading sentence and listed lines as on `main` |
| AC-1.3 | The composer with person + place, two events, and a pair with no rule | Refusal title and body as on `main` |
| AC-1.4 | A location bridge with a researcher's `role` Observation | It shows as an extra row; the sentence is unchanged |
| AC-1.5 | A graph whose connect rules have not loaded | Bridge cards show no extra rows and no conflict mark until they load |

**US-2.** As a contributor, a bridge kind is one entry, and the engine's rules are read, not restated.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-2.1 | `EvidenceBridgeKind` gains a case | The build fails at `EvidenceBridgeKind.descriptor` until it has an entry |
| AC-2.2 | A bridge type key with no `EvidenceBridgeKind` case (a plugin's), in the composer and in Connect's pending title | `BridgeKindDescriptor.generic`: "Connection", ends A and B in pick order, names only, sentence "{A}, {B}" |
| AC-2.3 | Location picked place first | End titles Place, Event; pieces "The", event, "took place at", place |
| AC-2.4 | `rg '(typeKey|typeA) == "(person|event|place)"' macos/App/Features/CitationComposer` | No hit |
| AC-2.5 | `rg 'productMatrix' macos/App` | Only `GenealogyStore.swift` and `FakeStore.swift` |

## 3. Scope

| In | Covered by |
| --- | --- |
| The rule's facts on `CatalogConnectRule`; the placed bridge holds its rule (D-1) | STEP-1, AC-1.4, AC-1.5, AC-2.5 |
| `BridgeKindDescriptor`, `L10n.BridgeKindCopy`, the sentence entry (D-2, D-3, D-4) | STEP-2, AC-1.1, AC-2.1, AC-2.2 |
| Composer wording in the descriptor, oriented by `ConnectEndpointBinding` (D-5, D-6) | STEP-3, AC-1.2, AC-2.2–2.4 |
| Refusal table (D-7) | STEP-4, AC-1.3 |
| The composer row's unread accessibility code (D-8) | STEP-3 |
| Docs and guidance | STEP-5 |

| Out | Home |
| --- | --- |
| The organization bridges' entries; the graph toast reading the refusal table | S17-04 |
| `FakeStore.isConnectionFacet` | Not planned: a fake |

## 4. Current state

| Area | Where | Today |
| --- | --- | --- |
| Kinds | `macos/App/Features/Workspace/Session/EvidenceGraphSnapshot.swift` `EvidenceBridgeKind` (11), `EvidenceGraphPlacedBridge` (105), `build` (222), `citedEndpoints` (311) | `citedEndpoints` finds the bridge's rule by type key |
| Rule | `Platform/GenealogyStore.swift` `CatalogConnectRule`, `productMatrix` (1273), `match(from:to:in:)` (1342) | "The term Property is the disambiguation unless `none` or empty" is restated at `CitationComposerAuthoring.swift:462`, `CitationConnections.swift:204`, `EvidenceCitedPropertyMarks.swift:102`, `FakeStore.swift:2798`; "first non-refused rule of a type" at `citedEndpoints` and `CitationComposerVocabulary.connectRule(bridgeTypeKey:)` (208, read at `CitationConnections.swift:200, 263`, `CitationComposerAuthoring.swift:365`) |
| Card rows | `Features/EvidenceGraph/EvidenceCitedPropertyMarks.swift` `graphHasConflict` (72), `extraObservations(in:rules:)`, `sentencePropertyKeys(rules:)` (86–108); `EvidenceBridgeCard.extraObservations(for:)` (88) | Production reads `productMatrix` through defaults; keys are the union over every bridge |
| Sentences | `Features/Catalog/Connect/ConnectionSentenceRegistry.swift` `KindEntry` (18), `entries` (55), `entry(_:)` (153, traps), `kind(bridgeTypeKey:)` (178, falls back to participation), `termProperty(for:)` (183), `reasonRole` | A hand list of four; `termProperty` and `namesTerm` restate each rule |
| Edge summary | `Features/Catalog/Connect/EvidenceBridgeEdgeSummary.swift` `termObservation(kind:in:)`, `termKey`, `termDisplay` (168–199) | Read `termProperty(for:)` |
| Pending title | `Features/Catalog/Connect/ConnectEndpointBinding.swift` `bind` (13), `pendingSentence` (55) | `bind` is the one orientation rule the composer saves with (`CitationConnections.edgeDrafts`, 262) |
| Edit title | `Features/EvidenceGraph/EvidenceGraphModel.swift` `editDialogTitle()` (1210) | Exhaustive switch |
| Composer | `Features/CitationComposer/CitationComposerAuthoring.swift` `resolvePair` (282), `groups` (329), `readyBridge` (466), `kindChrome` (502), `relationshipName` (533), `endTitles` (537), `listedLine` (604), `readingSentence` (654), `refusedCopy` (704), `storedTerm` (732), `inverseTerm` (741); `CitationComposerAuthoringBox.swift` `termPlaceholder` (707), `pieces` (718), `Piece` (780) | `rule.bridgeTypeKey` string switches with `default:` arms; ends found by type-key literals |
| Row a11y | `Features/CitationComposer/CitationConnections.swift` `ConnectionTermCopy` (4), `ConnectionRow.isLocation` (39), `termFieldLabel` (57), `accessibilityLabel` (61), `statusSpoken` | No reader in `macos/App` |
| Tests | `ProvenenciaTests/ConnectionSentenceRegistryTests.swift` `rowsAreUnique`, `everyKindHasAnEntry` (201), `eachKindEntryKeepsTodaysWording` (208); `EvidenceBridgeEdgeSummaryTests.everyBridgeKindReadsItsTermFromTheSeededProperty` (270); `EvidenceCitedPropertyMarksTests` (237–239); `CitationComposerModelTests` (1269–1293, the pair tests); `ConnectEndpointBindingTests`; placed bridges built directly in `EvidenceBridgeEdgeSummaryTests`, `EvidenceCardLayoutTests`, `EvidenceGraphPlacementTests`, `EvidenceSubjectCardFooterTests`, `GraphCanvasEdgeGeometryTests` (16 sites) | Cover today's behavior |

**Precedent.** S17-17 ([#1094](https://github.com/Jake-Robins-Studios/provenencia/pull/1094)): `PrimaryKindDescriptor` with `L10n.PrimaryKindCopy`, one static per kind behind one exhaustive switch. Copy its shape.

## 5. Decisions

| ID | Decision | Why | Rejected |
| --- | --- | --- | --- |
| D-1 | `CatalogConnectRule` gains `termPropertyKey`, `sentencePropertyKeys` and `bridge(_:in:)` (Codebase fit); every copy in §4's Rule row reads them. `EvidenceGraphPlacedBridge.rule: CatalogConnectRule?` is set once in `build`; `citedEndpoints` reads it | One spelling of each rule fact, beside `match` | A keys struct on the placed bridge |
| D-2 | `BridgeKindDescriptor` *(new)* in `Features/Catalog/Connect/`: `copy: L10n.BridgeKindCopy`, `sentence: ConnectionSentenceRegistry.KindEntry`, `composer: BridgeComposerWording`. `EvidenceBridgeKind.descriptor` is one exhaustive switch; `BridgeKindDescriptor.of(bridgeTypeKey:)` returns it or `.generic` | S17-17's shape, beside the sentence registry | `Workspace/Session` (it holds composer types) |
| D-3 | `KindEntry` keeps `sentence`, `noTerm`, `phrase`; the term comes from the bridge's rule, and `reasonRole` lowercases whatever term the bridge has. `ConnectionSentenceRegistry.sentence`, `phrase`, `reasonRole` and `lookup` take `kind: EvidenceBridgeKind?`: the entry is `kind?.descriptor.sentence ?? BridgeKindDescriptor.generic.sentence`, and nil skips the per-term rows. `pendingSentence` passes `EvidenceBridgeKind(rawValue: rule.bridgeTypeKey)`, and keeps the phrase when `bind` is nil | A location's rule has no term, so `namesTerm` changes no result; call sites passing a kind compile unchanged | Keeping `namesTerm` |
| D-4 | `.generic`: `copy` is today's `default:` resources; sentence `bridgeEndsReading` ("{A}, {B}"), phrase `bridgeKindOther`; composer is today's default arms in pick order, and its `readingSentence` returns nil (the model already falls back to `bridgeEndsReading`) | One fallback for an unknown bridge in both paths | Participation wording on the graph |
| D-5 | `BridgeEnds(from:to:rule: CatalogConnectRule?)` *(new)* maps `ConnectEndpointBinding.bind`'s two `Bound` results back to the two options: `a` is edge 0's subject. No rule, `bind` nil, or a type with no descriptor → `a` is `from`. Saved rows build ends from the connection's from and to, with `CatalogConnectRule.bridge(connection.bridgeTypeKey, in: vocabulary.connectRules)` and the descriptor `of(bridgeTypeKey: connection.bridgeTypeKey)` | One orientation rule for wording and saving | A second rule from `edges[0]` |
| D-6 | Closures return text for `ends.a`, `ends.b`; `readyBridge` swaps `endTitles` when `ends.a.id != subjectA.id`. `relationshipName` and `inverseTerm` become `BridgeTermContext` methods; `storedTerm` stays in `CitationComposerAuthoring`, which builds the context. The box builds `BridgeEnds` only in a ready state; with a missing subject, `pieces` is empty | The arms move as they are | — |
| D-7 | `ConnectRefusalCopy` *(new)* in `Features/Catalog/Connect/`: rows keyed by `Set<EvidencePrimaryKind>`, each with `order: [EvidencePrimaryKind]`, `title` and `body((String, String)) -> String`. `copy(fromTypeKey:fromLabel:toTypeKey:toLabel:) -> (title: String, message: String)` maps each type key through `EvidencePrimaryKind(rawValue:)` and puts the label of the subject of kind `order[0]` first (same kinds: pick order); a nil kind or a pair with no row → `refusedPairTitle`/`Body`. The two-events body ignores its labels. `resolvePair` gets the rule from `CatalogConnectRule.match` (its no-rule branch goes) and reads the table when the rule is refused | One table per pair, typed; S17-04's graph toast and its organization row read it | Raw type-key strings |
| D-8 | `ConnectionRow.isLocation`, `termFieldLabel`, `accessibilityLabel`, `statusSpoken` and `ConnectionTermCopy` go, with the strings that lose their last reader (Deletes) | No reader; S17-04 would fill a field for them | A term label in the descriptor |
| D-9 | Every `@Sendable` closure takes `BridgeEnds` and `BridgeTermContext`, both `Sendable`; `GraphSubjectOption` and `CitationComposerVocabulary` are marked `Sendable` if the compiler asks (value types) | Strict concurrency is complete | — |

**Rules this plan bends.** None.

## 6. Design

### Codebase fit

| New *(this PR adds)* | Kind | Closest existing | Why not reuse or extend it |
| --- | --- | --- | --- |
| `CatalogConnectRule.termPropertyKey: String?`, `.sentencePropertyKeys: Set<String>`, `static func bridge(_ typeKey: String, in: [CatalogConnectRule]) -> CatalogConnectRule?` *(new)* | members | `CatalogConnectRule.match` | Extends it |
| `EvidenceGraphPlacedBridge.rule` *(new, no default)* | field | `citedEndpoints`' lookup | Found once |
| `Features/Catalog/Connect/BridgeKindDescriptor.swift` *(new)*: `BridgeKindDescriptor`, `EvidenceBridgeKind.descriptor` | struct, property | `PrimaryKindDescriptor.swift` | Bridge counterpart |
| `L10n.BridgeKindCopy` *(new)*: `editTitle`, `composerKind`, `composerPairHint?`, `composerTermPlaceholder` | struct | `L10n.PrimaryKindCopy` | Same grouping; resources unchanged |
| `Features/CitationComposer/BridgeComposerWording.swift` *(new)*: `BridgeComposerWording`, `BridgeEnds`, `BridgeTermContext` | structs | The composer's private statics | The arms move here |
| `Features/Catalog/Connect/ConnectRefusalCopy.swift` *(new)* | enum | `refusedCopy`'s `if`s | Shared with the graph in S17-04 |
| `ProvenenciaTests/BridgeKindDescriptorTests.swift` *(new)* | tests | `PrimaryKindDescriptorTests` | — |

```swift
struct BridgeComposerWording: Sendable {
    let endTitles: @Sendable (BridgeEnds, BridgeTermContext) -> (a: String, b: String, canSwap: Bool)
    let pieces: @Sendable (BridgeEnds) -> [CitationComposerAuthoringBox.Piece]   // before sentence(_:) numbers slots
    let listedLine: @Sendable (BridgeEnds, BridgeTermContext, _ viewingA: Bool) -> (label: String, value: String)
    let readingSentence: @Sendable (BridgeEnds, BridgeTermContext) -> String?
}
struct BridgeTermContext: Sendable { let term: CatalogPropertyTerm?; let property: CatalogProperty?; let vocabulary: CitationComposerVocabulary }
```

`BridgeKindCopy` per kind, from today's arms: relationship `editRelationshipTitle`, `bridgeKindRelationship`, `pairPersonPerson`, `termPlaceholderRelationship`; participation `editParticipationTitle`, `bridgeKindParticipation`, `pairPersonEvent`, `termPlaceholderRole`; location `editLocationTitle`, `bridgeKindLocation`, `pairEventPlace`, `termPlaceholderRelationship`; place relationship `editPlaceRelationshipTitle`, `bridgeKindPlace`, `pairPlacePlace`, `termPlaceholderRelation`; generic `editRelationshipTitle` (never shown: the edit sheet opens only on an `EvidenceBridgeKind`), `bridgeKindOther`, nil, `termPlaceholderRelationship`.

**Builds on.** S17-17's descriptor; `ConnectEndpointBinding.bind`; `CatalogConnectRule.match`.
**Deletes.** `ConnectionSentenceRegistry.entries`, `entry(_:)`'s trap, `kind(bridgeTypeKey:)`, `ConnectionSentenceRegistry.termProperty(for:)`, `KindEntry.kind`, `.termProperty`, `.namesTerm`; `EvidenceGraphModel.editDialogTitle`'s switch; `CitationComposerAuthoring.kindChrome`, `endTitles`, `listedLine`, `readingSentence`, `refusedCopy`, `relationshipName`, `inverseTerm`; `CitationComposerAuthoringBox.termPlaceholder`'s and `pieces`' switches; `CitationComposerVocabulary.connectRule(bridgeTypeKey:)`; `EvidenceCitedPropertyMarks.sentencePropertyKeys(rules:)` and `extraObservations(in:rules:)`; D-8's members and `ConnectionTermCopy`; the strings `connectionRelationship`, `connectionRole`, `connectionPlaceRelationship`, `connectionNoRole`, `connectionAccessibility`, `connectionAccessibilityLocation`, `rowStateNew`, `rowStateEdited`, `rowStateSaved`, `connectionSavedStatus` (each `rg`'d first: delete only those with no other reader); `ConnectionSentenceRegistryTests.everyKindHasAnEntry`; `CitationComposerModelTests` asserts on the deleted members (1269–1293). `CitationComposerAuthoring.termProperty(for:vocabulary:)` stays and reads `rule.termPropertyKey`.
**Next adds.** S17-04: two descriptor statics, a Member `Sentence`, an organization/place refusal row, and the graph toast reading `ConnectRefusalCopy`. `organization_relationship`: one more of each.

### Reach

| New path or state | Destination | Checked |
| --- | --- | --- |
| A placed bridge with no rule (rules not loaded, or a type with no rule) | Card rows, conflict mark, edge summary | `rule` nil → no extra rows, no conflict, no term, until rules load (AC-1.5, T-3); today the cold state already loses endpoints |
| A plugin bridge in Connect's pending title and the composer | `.generic` | AC-2.2, T-6 |

### Scale

None — one rule lookup per placed bridge in `build`, which `citedEndpoints` already did.

### Edges

- **Assumptions.** A bridge's rules share one edge order in both directions: `bind` and Go's `Rule.Endpoints` rely on it (`ConnectEndpointBindingTests`).
- **Neighbors.** Location's term: was `role` by a Swift copy, now none. A `role` Observation on a location moves from hidden to an extra row (AC-1.4); per-bridge keys show another bridge's Property as an extra row where the union hid it. No seeded graph holds either; T-3 pins both.
- **Removed inputs.** None.
- **Real data.** Four bridges, eight rules, three refused pairs.
- **Untrusted size.** None.

### Schema

None.

### Go core

None.

### FFI

None — `ListConnectRules` sends edges in endpoint order.

### macOS

None beyond Codebase fit — no view changes what it draws.

### Strings

No new or changed copy. Removed: the strings in Deletes with no other reader.

## 7. Steps

**STEP-1 — The rule's facts, read once**
Files: `GenealogyStore.swift`, `EvidenceGraphSnapshot.swift`, `EvidenceCitedPropertyMarks.swift`, `EvidenceBridgeCard.swift`, `EvidenceBridgeEdgeSummary.swift`, `CitationComposerAuthoring.swift` (462), `CitationConnections.swift` (200–205, 263), `CitationComposerVocabulary.swift`, `FakeStore.swift` (2798), the tests in §4 that build placed bridges (pass `rule: CatalogConnectRule.bridge(kind.rawValue, in: CatalogConnectRule.productMatrix)`), `EvidenceCitedPropertyMarksTests.swift`, `EvidenceBridgeEdgeSummaryTests.swift`, `EvidenceGraphSnapshotTests.swift`. Skill: `add-swift-test`.
Do: D-1; `FakeStore`'s `expectedKeys` is `rule.sentencePropertyKeys`. `termObservation`, `termKey`, `termDisplay` take `key: String?` from `placed.rule?.termPropertyKey`; `EvidenceCitedPropertyMarks.extraObservations(of: EvidenceGraphPlacedBridge)` *(new, replacing `extraObservations(in:rules:)`)* reads `placed.rule?.sentencePropertyKeys` and returns none when `rule` is nil; `EvidenceBridgeCard.extraObservations(for:)` and `graphHasConflict` call it.
Check: `xcodebuild test -project macos/Provenencia.xcodeproj -scheme Provenencia -destination 'platform=macOS' CODE_SIGNING_ALLOWED=NO -only-testing:ProvenenciaTests/EvidenceBridgeEdgeSummaryTests -only-testing:ProvenenciaTests/EvidenceCitedPropertyMarksTests -only-testing:ProvenenciaTests/EvidenceGraphSnapshotTests -only-testing:ProvenenciaTests/GraphCanvasEdgeGeometryTests -only-testing:ProvenenciaTests/CitationComposerModelTests` passes.

**STEP-2 — The descriptor and the sentence entry**
Files: `BridgeKindDescriptor.swift` *(new)*, `BridgeComposerWording.swift` *(new: the type, `BridgeEnds`, `BridgeTermContext`, and the statics holding today's arms are added in STEP-3; `.generic` now)*, `L10n.swift`, `ConnectionSentenceRegistry.swift`, `ConnectEndpointBinding.swift`, `EvidenceGraphModel.swift`, `ConnectionSentenceRegistryTests.swift`, `BridgeKindDescriptorTests.swift` *(new)*. Skill: `add-localized-string`.
Do: D-2, D-3, D-4, including `ConnectEndpointBinding.pendingSentence`'s call; each kind's `composer` is `.generic` until STEP-3; `rowsAreUnique` iterates `EvidenceBridgeKind.allCases` descriptors.
Check: the same command with `ConnectionSentenceRegistryTests`, `BridgeKindDescriptorTests`, `EvidenceGraphModelTests`, `ConnectEndpointBindingTests` passes.

**STEP-3 — Composer wording**
Files: `BridgeComposerWording.swift`, `BridgeKindDescriptor.swift`, `CitationComposerAuthoring.swift`, `CitationComposerAuthoringBox.swift`, `CitationConnections.swift`, `L10n.swift`, `Localizable.xcstrings`, `CitationComposerModelTests.swift`, `BridgeKindDescriptorTests.swift`.
Do: D-5, D-6, D-8, D-9. Move each arm's body into its kind's static.
Check: `CitationComposerModelTests`, `BridgeKindDescriptorTests` pass; `python3 scripts/check-localizable-xcstrings.py` passes; AC-2.4's `rg`.

**STEP-4 — Refusal table**
Files: `ConnectRefusalCopy.swift` *(new)*, `CitationComposerAuthoring.swift`, `BridgeKindDescriptorTests.swift`.
Do: D-7.
Check: `CitationComposerModelTests`, `BridgeKindDescriptorTests` pass.

**STEP-5 — Docs and version**
Files:
- `.cursor/rules/macos-client.mdc:20`: append "A bridge kind's copy, sentence and composer wording are its `BridgeKindDescriptor`; a bridge's term and sentence Properties are its engine rule's (`CatalogConnectRule`)."
- `.agents/skills/add-seeded-vocabulary/SKILL.md:65`: replace "a new bridge, an `EvidenceBridgeKind` case (the \"bridge kinds\" parity row)" with "a new bridge, an `EvidenceBridgeKind` case (the \"bridge kinds\" parity row) and a `BridgeKindDescriptor`; a refused pair with its own copy, a `ConnectRefusalCopy` row".
- `docs/deployment-plan/spike-17/deployment-plan.md` S17-18 entry: "The descriptor names its endpoint type keys…" becomes "The composer orients ends through `ConnectEndpointBinding`, as it saves them"; "becomes a test fixture" becomes "is read only by `FakeStore` and tests"; "read by the composer's `refusedCopy`" becomes "read by the composer's `resolvePair`".
- `VERSION`, `core/version.go`, `MARKETING_VERSION`; `completed.md`, the map row, this plan.
Check: `scripts/check-pr.sh` prints `check-pr: PASS`.

Commits: one per behavior. The subject is one full imperative sentence that says what changed for the researcher, ending in a period, like the rest of `git log` ("Restore list scroll after the sort is applied."). No WIP commits.

## 8. Tests

| ID | Layer | File · test | Case: input → expected | Covers |
| --- | --- | --- | --- | --- |
| T-1 | Swift | `ConnectionSentenceRegistryTests.eachKindEntryKeepsTodaysWording`, `rowsAreUnique` and the sentence tests (kept) | As today | AC-1.1, D-3 |
| T-2 | Swift | `BridgeKindDescriptorTests` `copyKeepsTodaysResources` *(new)* | Each kind's four `BridgeKindCopy` keys equal the resources in §6 | AC-1.1, AC-1.2, D-2 |
| T-3 | Swift | `EvidenceGraphSnapshotTests` `bridgesReadTheirRule` *(new)* | `build` with `productMatrix`: participation rule term `role`, keys `person`, `event`, `role`; location term nil; location with a `role` Observation → one extra row; `rules: []` → `rule` nil, no extras, `graphHasConflict` false | AC-1.4, AC-1.5, D-1 |
| T-4 | Swift | `EvidenceBridgeEdgeSummaryTests.everyBridgeKindReadsItsTermFromTheSeededProperty` (updated) | relationship `relationship_type`, participation `role`, location nil, place relationship `place_relationship_type` | D-1 |
| T-5 | Swift | `BridgeKindDescriptorTests` `composerOrientsLikeTheSave` *(new)* | Location place-first → ends Place, Event, pieces as AC-2.3; participation event-first → Event, Participant, no swap; relationship (same type) → pick order | AC-2.3, D-5, D-6 |
| T-6 | Swift | `BridgeKindDescriptorTests` `unknownBridgeReadsGeneric` *(new)* | `of(bridgeTypeKey: "plugin_link")` → `bridgeKindOther`, no hint, `endA`/`endB` in pick order, names only, sentence "A, B" | AC-2.2, D-4 |
| T-7 | Swift | `CitationComposerModelTests` (kept, minus D-8's asserts) | As today | AC-1.2, AC-1.3 |
| T-8 | Swift | `BridgeKindDescriptorTests` `refusalsKeepTodaysCopy` *(new)* | person + place either order → `personPlaceTitle`, body (person, place); two events → `twoEvents*`; person + person refused by a test rule → `refusedPair*` | AC-1.3, D-7 |

Must stay green: everything `scripts/check-pr.sh` runs. Most likely to break: `CitationComposerModelTests`, `GraphCanvasEdgeGeometryTests`, `check-localizable-xcstrings.py`.

## 9. Definition of done

```
- [ ] Every AC in §2 is true: test name or manual check line for each
- [ ] Every T-# in §8 exists and passes
- [ ] scripts/check-pr.sh prints check-pr: PASS (gofmt, go vet, go test, Xcode tests with no Swift warning, catalog and plan-doc checks)
- [ ] No Out line was implemented; no code outside §4 / §6 was refactored
- [ ] No user-facing copy changed; only the unread strings in Deletes removed
- [ ] Sweep: each name in §6 Deletes rg'd qualified across .agents/, .cursor/rules/, docs/*.md and macos/ with no hit left; scripts/check-guidance-names.py passes
- [ ] Version bump as the header says (VERSION, core/version.go, MARKETING_VERSION together)
- [ ] This plan: Status → Landed in #N (date); a Landed note lists every difference from the plan
- [ ] deployment-plan.md: map row status and the S17-18 entry; completed.md: one short paragraph of what shipped
- [ ] STEP-5 guidance lines updated
- [ ] PR description: what shipped, AC evidence, deviations, manual check
```

## 10. Manual check

1. AC-1.1: a graph with one bridge of each kind, cited with a term and uncited: sentences, phrases and extra rows match `main`; each edit sheet title matches.
2. AC-1.2: in the composer, pick each pair in both orders, with and without a term; save one of each. Labels, hints, end titles, pieces, placeholders and listed lines match `main`.
3. AC-1.3: pick person + place and two events in the composer: refusal copy matches `main`.
4. AC-1.5: open a graph with bridges right after launch: no extra rows flash in before the rules load.
5. AC-2.1: add a scratch `EvidenceBridgeKind` case; the build fails at `descriptor`. Revert.
6. AC-2.4, AC-2.5: run both `rg` commands; paste the output in the PR body.

## 11. Risks and stop conditions

| Risk | Mitigation |
| --- | --- |
| A composer string lands on the wrong end | T-5, T-7, manual check 2 |

**Stop and report if:**

- An arm reads state that `BridgeEnds` and `BridgeTermContext` do not carry.
- `CitationComposerAuthoringBox.Piece` cannot be named from `BridgeComposerWording.swift` without moving it.
- Marking `GraphSubjectOption` or `CitationComposerVocabulary` `Sendable` fails to compile.
- A string in Deletes has a reader outside the deleted members.
- `ConnectEndpointBinding.bind` returns nil for any of the eight product rules.

## 12. Open questions

None.

## 13. PR

**Title:** S17-18 — Bridge kind descriptors
**Body:** objective in one sentence; what shipped against each US; AC evidence; deviations from the plan; manual check; `Plan: docs/deployment-plan/spike-17/prs/S17-18-bridge-kind-descriptors.md`.
