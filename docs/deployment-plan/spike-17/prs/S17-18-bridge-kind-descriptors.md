# S17-18 — Bridge kind descriptors

**Status:** Draft
**Spike / slice:** Spike 17 · Slice 3 — Organizations on the Evidence graph
**Map row:** [`../deployment-plan.md`](../deployment-plan.md#pr-map)
**Brief:** — (no chrome change: every bridge's copy, sentence and composer row reads as on `main`; only where each is looked up moves)
**Board:** —
**Depends on:** —
**Blocks:** S17-04
**Branch:** `s17-18-bridge-kind-descriptors`
**Version bump:** patch — a refactor with no new feature ([`docs/versioning.md`](../../../versioning.md)); the next patch after `main`'s version (0.63.13 → 0.63.14 at planning)
**Skills to load:** [`add-localized-string`](../../../../.agents/skills/add-localized-string/SKILL.md), [`add-swift-test`](../../../../.agents/skills/add-swift-test/SKILL.md), [`add-ui-component`](../../../../.agents/skills/add-ui-component/SKILL.md)
**Rules that bind:** `.cursor/rules/macos-client.mdc`, `.cursor/rules/macos-l10n.mdc`, `.cursor/rules/swift-tests.mdc`
**Context:** working rule "Organization is a fourth primary kind, and kinds are data" ([map](../deployment-plan.md#kinds-and-vocabulary)); [S17-17](S17-17-app-kind-descriptors.md), the kind counterpart; S17-04's plan, which adds two bridges through this
**Planned:** 2026-12-02 against `main` @ `a6f2686`
**Review:** [`S17-18-bridge-kind-descriptors.review.md`](S17-18-bridge-kind-descriptors.review.md) — not reviewed yet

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

Each bridge kind's wiring in the Mac app becomes one descriptor behind one exhaustive switch: its connect sentence, its graph edit title and its Citation composer wording. The composer orients a bridge's two ends by the engine's connect rule, not by comparing `"person"` or `"event"` literals. Which Observations are a bridge card's sentence, and which Property holds its term, come from the engine's connect rules the snapshot already holds, not from a Swift copy of them. Refusal copy is one table keyed by the refused pair.

**Why now.** S17-04 adds two bridges. With this PR each is one descriptor entry, and the parked `organization_relationship` ([`ideas/organizations-later.md`](../../../ideas/organizations-later.md)) is one more.

**What stays.** Every string, sentence, phrase, end title and composer row for the four bridges. `EvidenceBridgeKind`, pinned to Go. The per-term composer wording `CitationComposerAuthoring.termWording`, pinned to Go. `ConnectionSentenceRegistry.sentences` (the per-term rows).

## 2. User stories

**US-1.** As a researcher, every bridge reads exactly as before.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-1.1 | A graph with a relationship, a participation, a location and a place relationship, cited and uncited | Card sentences, phrases, extra rows and edit sheet titles as on `main` (manual check 1) |
| AC-1.2 | The composer with each of the four pairs, both pick orders, with and without a term | Kind label, pair hint, end titles, swap, sentence pieces, term placeholder, reading sentence and listed lines as on `main` |
| AC-1.3 | The composer with person + place, two events, and a pair with no rule | Refusal title and body as on `main` |
| AC-1.4 | A location bridge with a researcher's `role` Observation | It shows as an extra row; the sentence is unchanged |

**US-2.** As a contributor, a bridge kind is one entry, and the engine's connect rules are not restated.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-2.1 | `EvidenceBridgeKind` gains a case | The build fails at `EvidenceBridgeKind.descriptor` until it has an entry |
| AC-2.2 | A bridge type key with no `EvidenceBridgeKind` case (a plugin's) in the composer | The generic wording: "Connection", ends A and B, names only, no reading sentence, as `main`'s default arms |
| AC-2.3 | A rule `event → place` with edges `[event, place]`, picked place first | End titles Place, Event; sentence "The {event} took place at {place}" (orientation from the rule's edges) |
| AC-2.4 | `rg 'typeKey == "(person|event|place)"' macos/App/Features/CitationComposer` | No hit |
| AC-2.5 | `rg 'CatalogConnectRule.productMatrix' macos/App` | Only `GenealogyStore.swift` (its declaration) and `FakeStore.swift` |

## 3. Scope

| In | Covered by |
| --- | --- |
| `BridgeKindDescriptor`, its sentence entry and edit title (D-1, D-2) | STEP-1, AC-1.1, AC-2.1 |
| Bridge card keys from the engine's rules (D-3) | STEP-2, AC-1.1, AC-1.4, AC-2.5 |
| Composer wording in the descriptor, oriented by the rule (D-4, D-5) | STEP-3, AC-1.2, AC-2.2–2.4 |
| Refusal table (D-6) | STEP-4, AC-1.3 |
| Docs and guidance | STEP-5 |

| Out | Home |
| --- | --- |
| The organization bridges' entries | S17-04 |
| `ConnectionRow.isLocation` and `accessibilityLabel` (no reader in `macos/App`) | Not planned: dead code outside this PR's path; S17-99 triage |
| `ConnectionSentenceRegistry.kind(bridgeTypeKey:)`'s participation fallback | Not planned: unreachable once pinned (S17-17) |
| `L10n.EvidenceGraph.connectInvalidPairBody`, the graph's one refusal body | S17-04, which rewords it |
| `FakeStore.isConnectionFacet` | Not planned: a fake |

## 4. Current state

| Area | Where | Today |
| --- | --- | --- |
| Kinds | `macos/App/Features/Workspace/Session/EvidenceGraphSnapshot.swift` `EvidenceBridgeKind` (11), `EvidenceGraphPlacedBridge` (103), `build` (222), `citedEndpoints` (311) | `build` already finds each bridge's rule by `bridgeTypeKey` for its endpoints |
| Sentences | `Features/Catalog/Connect/ConnectionSentenceRegistry.swift` `KindEntry` (18), `entries` (55), `entry(_:)` (153, `preconditionFailure`), `termProperty(for:)` (183) | A hand list of four; `termProperty` restates each rule's disambiguation (location says `role`) |
| Edge summary | `Features/Catalog/Connect/EvidenceBridgeEdgeSummary.swift` `termObservation(kind:in:)` (168) | Reads `termProperty(for:)` |
| Edit title | `Features/EvidenceGraph/EvidenceGraphModel.swift` `editDialogTitle()` (1210) | Exhaustive switch over `EvidenceBridgeKind` |
| Card rows | `Features/EvidenceGraph/EvidenceCitedPropertyMarks.swift` `extraObservations(in:rules:)`, `sentencePropertyKeys(rules:)` (86–108), defaulting to `CatalogConnectRule.productMatrix`; callers `EvidenceBridgeCard.extraObservations(for:)` (88), `graphHasConflict` (81) | Production reads a hand Swift copy of Go's matrix; the key set is the union over every bridge |
| Composer | `Features/CitationComposer/CitationComposerAuthoring.swift` `readyBridge` (466), `kindChrome` (502), `endTitles` (537), `listedLine` (604), `readingSentence` (654), `refusedCopy` (704); `CitationComposerAuthoringBox.swift` `termPlaceholder` (707), `pieces` (718), `Piece` (780) | String switches on `rule.bridgeTypeKey` with `default:` arms; ends found by `typeKey == "person"` literals |
| Term label | `Features/CitationComposer/CitationConnections.swift` `ConnectionTermCopy.label(disambiguationKey:)` (4), `ConnectionRow.termFieldLabel` (57) | Switch on the disambiguation key |
| Fixture | `Platform/GenealogyStore.swift` `CatalogConnectRule.productMatrix` (1273); `Platform/FakeStore.swift` `connectRules` (234) | Read by production through the defaults above |
| Tests | `macos/ProvenenciaTests/ConnectionSentenceRegistryTests.swift` `everyKindHasAnEntry` (201), `eachKindEntryKeepsTodaysWording`; `EvidenceBridgeEdgeSummaryTests.everyBridgeKindReadsItsTermFromTheSeededProperty` (270); `EvidenceCitedPropertyMarksTests` (237); `CitationComposerModelTests` (1269–1293 and the pair tests); `EvidenceBridgeEdgeSummaryTests`, `EvidenceCardLayoutTests`, `EvidenceGraphPlacementTests`, `EvidenceSubjectCardFooterTests`, `GraphCanvasEdgeGeometryTests` (construct `EvidenceGraphPlacedBridge` directly) | Cover today's behavior |

**Precedent.** S17-17 ([#1094](https://github.com/Jake-Robins-Studios/provenencia/pull/1094)): `PrimaryKindDescriptor` and `EvidencePrimaryKind.descriptor`, one static per kind behind one exhaustive switch. Copy that shape. `EvidenceGraphSnapshot.citedEndpoints` is how a bridge's rule is found from its kind.

## 5. Decisions

| ID | Decision | Why | Rejected |
| --- | --- | --- | --- |
| D-1 | `BridgeKindDescriptor` *(new)* holds `sentence: ConnectionSentenceRegistry.KindEntry`, `editTitle: LocalizedStringResource` and `composer: BridgeComposerWording`. `EvidenceBridgeKind.descriptor` is one exhaustive switch over four statics | S17-17's shape; the compiler names a new kind's arm | A dictionary keyed by type key |
| D-2 | `KindEntry` loses `kind` and `termProperty`; `ConnectionSentenceRegistry.entries`, `entry(_:)`'s trap and `termProperty(for:)` go; `entry(kind)` is `kind.descriptor.sentence` | One home per bridge; the term Property is the engine's (D-3) | Keeping the list beside the descriptor |
| D-3 | `EvidenceGraphPlacedBridge.connectionKeys: BridgeConnectionKeys` *(new)*: `termPropertyKey: String?` (the rule's disambiguation, nil for `none` or empty) and `sentencePropertyKeys: Set<String>` (the rule's edge keys and its disambiguation). `BridgeConnectionKeys.init(kind:rules:)` reads the first non-refused rule for the kind, as `citedEndpoints` does; no rule → nil and empty. `build` sets it; the memberwise init has no default | The engine owns which Properties are the sentence (`macos-client.mdc`) | A parity test on `productMatrix` |
| D-4 | `BridgeComposerWording` *(new)* holds the composer fields in Codebase fit. Each field's closure body is today's arm for that kind, reading `BridgeEnds` instead of `"person"`/`"event"`/`"place"` checks. `BridgeComposerWording.generic` is today's `default:` arms; a type key with no `EvidenceBridgeKind` case reads it | One entry per bridge; plugin bridges keep today's fallback | — |
| D-5 | `BridgeEnds` *(new)* orients a picked pair by the rule: `a` is the subject whose `typeKey` equals `rule.edges[0].endpointTypeKey`, `b` the other; when both ends share a type, `a` is the first picked | The rule's edge order is Go's endpoint order; same-type bridges keep pick order, as today | Endpoint types restated in the descriptor |
| D-6 | `ConnectRefusalCopy` *(new)*: rows keyed by an unordered pair of type keys, each a title and a body closure over the two labels in the row's order; person/place and event/event are today's copy; any other pair reads `refusedPairTitle`/`Body`. `refusedCopy` reads it | One table per refused pair; S17-04 adds a row | Refusal reasons in Go (no reason codes exist there) |
| D-7 | `CatalogConnectRule.productMatrix` stays in `GenealogyStore.swift` as the fake's and the tests' fixture; its doc comment says so; `extraObservations` and `sentencePropertyKeys` lose their defaults | The fake holds data (`swift-tests.mdc`) | Moving it to the test target (`FakeStore` is in the app target) |

**Rules this plan bends.** None.

## 6. Design

### Codebase fit

| New *(this PR adds)* | Kind | Closest existing | Why not reuse or extend it |
| --- | --- | --- | --- |
| `BridgeKindDescriptor` and `EvidenceBridgeKind.descriptor` in `Features/Workspace/Session/BridgeKindDescriptor.swift` *(new)* | struct, property, file | `PrimaryKindDescriptor.swift` | The bridge counterpart, beside it |
| `BridgeComposerWording`, `BridgeEnds`, `BridgeTermContext` in `Features/CitationComposer/BridgeComposerWording.swift` *(new)* | structs | The composer's private statics | The arms move here |
| `ConnectRefusalCopy` in `Features/CitationComposer/ConnectRefusalCopy.swift` *(new)* | enum | `refusedCopy`'s `if`s | — |
| `BridgeConnectionKeys` *(new)*, beside `EvidenceGraphPlacedBridge` | struct | `citedEndpoints` | Same rule lookup |
| `BridgeKindDescriptorTests.swift` *(new)* | tests | `PrimaryKindDescriptorTests` | — |

```swift
// BridgeKindDescriptor.swift
struct BridgeKindDescriptor: Sendable {
    let sentence: ConnectionSentenceRegistry.KindEntry
    let editTitle: LocalizedStringResource
    let composer: BridgeComposerWording
    static let relationship = BridgeKindDescriptor(…)   // one per kind, one line each to the statics below
}

// BridgeComposerWording.swift
struct BridgeEnds { let a, b: CitationComposerModel.GraphSubjectOption
    init(from: GraphSubjectOption, to: GraphSubjectOption, rule: CatalogConnectRule) }
struct BridgeTermContext { let term: CatalogPropertyTerm?; let property: CatalogProperty?; let vocabulary: CitationComposerVocabulary }
struct BridgeComposerWording: Sendable {
    let kindLabel: LocalizedStringResource
    let pairHint: LocalizedStringResource?                 // nil: empty, as default
    let termLabel: LocalizedStringResource                 // ConnectionTermCopy's value
    let termPlaceholder: LocalizedStringResource
    let endTitles: @Sendable (BridgeEnds, BridgeTermContext) -> (a: String, b: String, canSwap: Bool)
    let pieces: @Sendable (BridgeEnds) -> [CitationComposerAuthoringBox.Piece]   // before sentence(_:) numbers slots
    let listedLine: @Sendable (BridgeEnds, BridgeTermContext, _ viewingA: Bool) -> (label: String, value: String)
    let readingSentence: @Sendable (BridgeEnds, BridgeTermContext) -> String?
    static let generic: BridgeComposerWording
    static func of(bridgeTypeKey: String) -> BridgeComposerWording   // EvidenceBridgeKind(rawValue:)?.descriptor.composer ?? .generic
}
```

`endTitles` returns titles in A/B order of the picked subjects; `readyBridge` maps them back to the pick order, as each arm does today. `ConnectionRow.termFieldLabel` reads `BridgeComposerWording.of(bridgeTypeKey:).termLabel` when the row has a term Property, else `connectionNoRole`.

**Builds on.** S17-17's descriptor; `EvidenceGraphSnapshot.build`'s rules; the sentence registry's `KindEntry`.
**Deletes.** `ConnectionSentenceRegistry.entries`, `termProperty(for:)`, `entry(_:)`'s `preconditionFailure`, `KindEntry.kind`, `KindEntry.termProperty`; `EvidenceGraphModel.editDialogTitle`'s switch body (it returns `descriptor.editTitle`); `CitationComposerAuthoring.kindChrome`, `endTitles`, `listedLine`, `readingSentence` and `refusedCopy`'s `if`s; `CitationComposerAuthoringBox.termPlaceholder`'s and `pieces`' switches; `ConnectionTermCopy`; the `productMatrix` defaults of `extraObservations` and `sentencePropertyKeys`; `ConnectionSentenceRegistryTests.everyKindHasAnEntry` (the compiler holds it).
**Next adds.** S17-04: two descriptor statics and arms, a Member `Sentence`, an organization/place refusal row. `organization_relationship`: one more of each.

### Reach

| New path or state | Destination | Checked |
| --- | --- | --- |
| A bridge with no non-refused rule in the snapshot's rules (rules not loaded yet) | Card rows, edge summary | Empty keys: every Observation is an extra row and no term is read, until rules load. The graph loads rules with its rows (`EvidenceGraphModel.connectRules`); T-3 pins the empty case |
| A plugin bridge in the composer | `BridgeComposerWording.generic` | Today's default arms (AC-2.2) |

### Scale

None — one rule lookup per placed bridge in `build`, as `citedEndpoints` already does.

### Edges

- **Assumptions.** A kind has one non-refused rule set with one edge order in both directions (Go `Rule.Endpoints` is shared by a bridge's pairs; T-4 with `productMatrix`).
- **Neighbors.** Location's term: today `role`, now none; a `role` Observation on a location moves from hidden to an extra row (AC-1.4). Today's key set is the union of every bridge's; per-bridge sets show a Property that belongs to another bridge as an extra row. A seeded graph has no such Observation; T-3 holds both.
- **Removed inputs.** None.
- **Real data.** Four bridges, eight rules, three refused pairs.
- **Untrusted size.** None.

### Schema

None.

### Go core

None.

### FFI

None — `ListConnectRules` already sends edges in endpoint order.

### macOS

None beyond Codebase fit — no view changes what it draws.

### Strings

None — no key changes.

## 7. Steps

**STEP-1 — The descriptor and the sentence entry**
Files: `BridgeKindDescriptor.swift` *(new)*, `ConnectionSentenceRegistry.swift`, `EvidenceGraphModel.swift`, `ConnectionSentenceRegistryTests.swift`, `BridgeKindDescriptorTests.swift` *(new)*. Skill: `add-swift-test`.
Do: D-1, D-2 (the composer field holds `.generic` until STEP-3).
Check: `xcodebuild test -project macos/Provenencia.xcodeproj -scheme Provenencia -destination 'platform=macOS' CODE_SIGNING_ALLOWED=NO -only-testing:ProvenenciaTests/ConnectionSentenceRegistryTests -only-testing:ProvenenciaTests/BridgeKindDescriptorTests -only-testing:ProvenenciaTests/EvidenceGraphModelTests` passes.

**STEP-2 — Card keys from the engine's rules**
Files: `EvidenceGraphSnapshot.swift`, `EvidenceBridgeEdgeSummary.swift`, `EvidenceCitedPropertyMarks.swift`, `EvidenceBridgeCard.swift`, `GenealogyStore.swift` (doc comment), the six test files in §4 that construct placed bridges (pass `BridgeConnectionKeys(kind:rules: CatalogConnectRule.productMatrix)`), `EvidenceCitedPropertyMarksTests.swift`, `EvidenceBridgeEdgeSummaryTests.swift`.
Do: D-3, D-7. `termObservation` reads `placed.connectionKeys.termPropertyKey`; `extraObservations(for:)` reads `sentencePropertyKeys`.
Check: the same command with `EvidenceBridgeEdgeSummaryTests`, `EvidenceCitedPropertyMarksTests`, `EvidenceGraphSnapshotTests`, `GraphCanvasEdgeGeometryTests`, `EvidenceCardLayoutTests` passes; AC-2.5's `rg`.

**STEP-3 — Composer wording**
Files: `BridgeComposerWording.swift` *(new)*, `BridgeKindDescriptor.swift`, `CitationComposerAuthoring.swift`, `CitationComposerAuthoringBox.swift`, `CitationConnections.swift`, `BridgeKindDescriptorTests.swift`.
Do: D-4, D-5. Move each arm's body into its kind's static; keep each `L10n` resource it reads.
Check: `CitationComposerModelTests`, `BridgeKindDescriptorTests` pass; AC-2.4's `rg`.

**STEP-4 — Refusal table**
Files: `ConnectRefusalCopy.swift` *(new)*, `CitationComposerAuthoring.swift`, `BridgeKindDescriptorTests.swift`.
Do: D-6.
Check: `CitationComposerModelTests` passes.

**STEP-5 — Docs and version**
Files:
- `.cursor/rules/macos-client.mdc`: after S17-17's descriptor sentence, add "A bridge kind's sentence, edit title and composer wording are its `BridgeKindDescriptor`; which Observations are a bridge's sentence and term come from the engine's connect rules."
- `.agents/skills/add-seeded-vocabulary/SKILL.md:65`: "a new bridge, an `EvidenceBridgeKind` case (the \"bridge kinds\" parity row) and a `BridgeKindDescriptor`; a new refused pair with its own copy, a `ConnectRefusalCopy` row."
- `VERSION`, `core/version.go`, `MARKETING_VERSION`; `completed.md`, the map row, this plan.
Check: `scripts/check-pr.sh` prints `check-pr: PASS`.

Commits: one per behavior. The subject is one full imperative sentence that says what changed for the researcher, ending in a period, like the rest of `git log` ("Restore list scroll after the sort is applied."). No WIP commits.

## 8. Tests

| ID | Layer | File · test | Case: input → expected | Covers |
| --- | --- | --- | --- | --- |
| T-1 | Swift | `ConnectionSentenceRegistryTests.eachKindEntryKeepsTodaysWording`, the sentence tests (kept, reading `descriptor.sentence`) | As today | AC-1.1, D-2 |
| T-2 | Swift | `BridgeKindDescriptorTests` `editTitlesKeepTodaysCopy` *(new)* | Each kind's `editTitle.key` is today's (`evidenceGraph.edit.relationshipTitle` and its three siblings) | AC-1.1, D-1 |
| T-3 | Swift | `EvidenceGraphSnapshotTests` `bridgeKeysComeFromTheRules` *(new)* | Rules with a participation `role` → term `role`, sentence keys `person`, `event`, `role`; location → term nil, `event`, `place`; no rules → nil, empty; a location with a `role` Observation → one extra row | AC-1.4, D-3 |
| T-4 | Swift | `EvidenceBridgeEdgeSummaryTests.everyBridgeKindReadsItsTermFromTheSeededProperty` (updated) | Through `BridgeConnectionKeys(kind:rules: productMatrix)`: relationship `relationship_type`, participation `role`, location nil, place relationship `place_relationship_type` | D-3 |
| T-5 | Swift | `BridgeKindDescriptorTests` `composerOrientsByTheRule` *(new)* | Location, place picked first → ends Place, Event; pieces "The", event, "took place at", place. Participation, event first → Event, Participant; not swappable | AC-2.3, D-5 |
| T-6 | Swift | `BridgeKindDescriptorTests` `unknownBridgeReadsGeneric` *(new)* | `of(bridgeTypeKey: "plugin_link")` → `bridgeKindOther`, no hint, ends `endA`/`endB`, names only, nil reading | AC-2.2, D-4 |
| T-7 | Swift | `CitationComposerModelTests` (kept; 1269–1293 read `termFieldLabel`) | As today | AC-1.2, AC-1.3 |
| T-8 | Swift | `BridgeKindDescriptorTests` `refusalsKeepTodaysCopy` *(new)* | person + place either order → `personPlaceTitle`, body with person and place in that order; two events → `twoEvents*`; person + person refused by a test rule → `refusedPair*` | AC-1.3, D-6 |

Must stay green: everything `scripts/check-pr.sh` runs. Most likely to break: `CitationComposerModelTests`, `GraphCanvasEdgeGeometryTests`, `EvidenceCitedPropertyMarksTests`.

## 9. Definition of done

```
- [ ] Every AC in §2 is true: test name or manual check line for each
- [ ] Every T-# in §8 exists and passes
- [ ] scripts/check-pr.sh prints check-pr: PASS (gofmt, go vet, go test, Xcode tests with no Swift warning, catalog and plan-doc checks)
- [ ] No Out line was implemented; no code outside §4 / §6 was refactored
- [ ] No user-facing copy changed; no catalog key added or removed
- [ ] Sweep: each deleted name in §6 Deletes rg'd qualified (ConnectionTermCopy, ConnectionSentenceRegistry.entries, termProperty(for:), kindChrome, refusedCopy) across .agents/, .cursor/rules/, docs/*.md and macos/ with no hit left; scripts/check-guidance-names.py passes
- [ ] AC-2.4 and AC-2.5 rg checks
- [ ] Version bump as the header says (VERSION, core/version.go, MARKETING_VERSION together)
- [ ] This plan: Status → Landed in #N (date); a Landed note lists every difference from the plan
- [ ] deployment-plan.md: map row status; completed.md: one short paragraph of what shipped
- [ ] STEP-5 guidance lines updated
- [ ] PR description: what shipped, AC evidence, deviations, manual check
```

## 10. Manual check

1. AC-1.1: open a graph with one bridge of each kind, cited (with a term) and uncited. Card sentences, phrases and extra rows match `main`; open each bridge's edit sheet: titles match.
2. AC-1.2: in the composer, pick each pair in both orders, with and without a term; save one of each. Labels, hints, end titles, pieces, placeholders and listed lines match `main`.
3. AC-1.3: pick person + place and two events: the refusal copy matches `main`.
4. AC-2.1: add a scratch `EvidenceBridgeKind` case locally; the build fails at `EvidenceBridgeKind.descriptor`. Revert.
5. AC-2.4, AC-2.5: run both `rg` commands; record the output in the PR body.

## 11. Risks and stop conditions

| Risk | Mitigation |
| --- | --- |
| A composer string lands on the wrong end | T-5, T-7, manual check 2 |

**Stop and report if:**

- An arm reads state a `BridgeEnds` and `BridgeTermContext` do not carry.
- `CitationComposerAuthoringBox.Piece` cannot be named from `BridgeComposerWording.swift` without moving it.
- A test outside §4 asserts on a bridge's term or extra rows through the `productMatrix` default.
- `ListConnectRules` sends a bridge's edges in a different order in its two directions.

## 12. Open questions

None.

## 13. PR

**Title:** S17-18 — Bridge kind descriptors
**Body:** objective in one sentence; what shipped against each US; AC evidence; deviations from the plan; manual check; `Plan: docs/deployment-plan/spike-17/prs/S17-18-bridge-kind-descriptors.md`.
