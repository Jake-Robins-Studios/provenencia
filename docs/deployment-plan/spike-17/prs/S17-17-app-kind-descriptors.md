# S17-17 — App kind descriptors

**Status:** Draft
**Spike / slice:** Spike 17 · Slice 1 — Kinds as data
**Map row:** [`../deployment-plan.md`](../deployment-plan.md#pr-map)
**Brief:** — (no chrome change: every string, mark and section reads as before; only where each is looked up moves)
**Board:** —
**Depends on:** S18-01 (landed [#1075](https://github.com/Jake-Robins-Studios/provenencia/pull/1075)), S17-02 (landed [#1085](https://github.com/Jake-Robins-Studios/provenencia/pull/1085))
**Blocks:** S17-04
**Branch:** `s17-17-app-kind-descriptors`
**Version bump:** patch — a refactor with no new feature; the membership reply gains a field, and the app and the dylib ship together ([`docs/versioning.md`](../../../versioning.md)); 0.63.7 → 0.63.8
**Skills to load:** [`add-localized-string`](../../../../.agents/skills/add-localized-string/SKILL.md), [`add-ffi-handler`](../../../../.agents/skills/add-ffi-handler/SKILL.md), [`add-swift-test`](../../../../.agents/skills/add-swift-test/SKILL.md), [`add-searchable-kind`](../../../../.agents/skills/add-searchable-kind/SKILL.md) (the Swift hit rows only)
**Rules that bind:** `.cursor/rules/macos-client.mdc`, `.cursor/rules/macos-l10n.mdc`, `.cursor/rules/swift-tests.mdc`, `.cursor/rules/go-tests.mdc`, `.cursor/rules/ffi-handlers.mdc`
**Context:** working rules "Organization is a fourth primary kind, and kinds are data" and "The engine owns the title rule" ([map](../deployment-plan.md#kinds-and-vocabulary)); [`add-localized-string` § Whole phrases](../../../../.agents/skills/add-localized-string/SKILL.md#whole-phrases)
**Planned:** 2026-12-02 against `main` @ `b055f69`
**Review:** [`S17-17-app-kind-descriptors.review.md`](S17-17-app-kind-descriptors.review.md) — Fits with changes / Ready with changes; 1 round; one To user item open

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

Each primary kind's copy and wiring in the Mac app become one descriptor, read through one exhaustive switch on `EvidencePrimaryKind`. The roughly twenty person/event/place switches in the graph, Promote, Unpromote, search and `L10n` read it instead. What the engine already decides per kind (a handle's page, a kind's title Property) is sent by the engine or pinned to it, not restated. Promote's sections follow the engine's palette order, as the graph palette does. A bridge type the engine registers that Swift does not know fails a Go test instead of vanishing from the graph.

**Why now.** S17-04 makes organization a primary kind. With this PR it adds one `EvidencePrimaryKind` case, one `PrimaryKindCopy` value and one descriptor, and the compiler and the parity test name nothing else.

**What stays.** Every string reads as today: catalog keys, values and comments are unchanged. `EvidencePrimaryKind` stays the typed type key, pinned to Go by the "primary kinds" parity row. Per-kind content that really differs stays per kind: the summary types and their `GoStore` mapping, event titles, event types and dating on graph cards, the bridge copy and the composer's bridge wording.

## 2. User stories

**US-1.** As a researcher, every kind reads exactly as before.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-1.1 | The graph palette, armed hint, create and edit sheets, card footer and its VoiceOver action, for each primary kind | Same text as on `main` (manual check 1–2) |
| AC-1.2 | Promote with person, event and place rows; the seeded `PaletteSort` (person 0, event 1, place 2) | Sections People, Events, Places in that order; New, search placeholder, no-matches and duplicate copy as on `main` |
| AC-1.3 | Unpromote on a person, an event and a place | The keep, delete and check-failed messages as on `main` |
| AC-1.4 | Omnibar hits for a person, an event, a place, a Source | Kind labels and fallback marks as on `main` |
| AC-1.5 | A promoted card's footer is clicked | The handle's page opens: section and entity from the engine's location; title the handle's name or label, else the card's name |

**US-2.** As a contributor, a primary kind's copy and wiring are one entry, and what the engine declares is not restated.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-2.1 | Each kind's `descriptor.copy` | Every field's catalog key names that kind (`promote.new.event` for `.event`), and no two kinds share a key |
| AC-2.2 | Palette order place 0, person 1, event 2; rows of all three kinds | Promote sections place, person, event |
| AC-2.3 | Palette order names only person and place; rows of all three kinds | Sections person, place, then event |
| AC-2.4 | `connectrules` registers a bridge type with no `EvidenceBridgeKind` case | `TestSwiftVocabularyMatchesGo` "bridge kinds" fails |
| AC-2.5 | A descriptor's `namingPropertyKey` differs from `vocabkey.TitleProperty` for its kind (event: nil) | `TestSwiftVocabularyMatchesGo` "card naming keys" fails |
| AC-2.6 | `ListSubjectMemberships` for a person, an event and a place membership | Each carries `location` with section `persons`, `events`, `places`, the entity id and ref |

## 3. Scope

| In | Covered by |
| --- | --- |
| `L10n.PrimaryKindCopy`, `PrimaryKindDescriptor`, `EvidencePrimaryKind.descriptor` | STEP-2, AC-2.1 |
| Graph, Promote, Unpromote and search copy read the descriptor; the per-kind statics and wrappers go | STEP-2, STEP-4, AC-1.1, AC-1.3, AC-1.4 |
| Marks from `PVMarkKey(subjectTypeKey:)` for primary and bridge kinds | STEP-2, AC-1.4 |
| Promote sections in palette order through one shared rule | STEP-2, AC-1.2, AC-2.2, AC-2.3 |
| The membership carries the engine's location; `openHandle` reads it | STEP-1, STEP-3, AC-1.5, AC-2.6 |
| Card naming and edge noun read `namingPropertyKey`, pinned to `vocabkey.TitleProperty` | STEP-3, STEP-5, AC-2.5 |
| Search hits read the descriptor; `CatalogSearchKind.init(_:)` goes | STEP-4, AC-1.4 |
| "bridge kinds" and "card naming keys" parity rows | STEP-5, AC-2.4, AC-2.5 |
| Docs and guidance | STEP-6 |

| Out | Home |
| --- | --- |
| The organization kind, its copy and its descriptor | S17-04 |
| Bridge copy: `editDialogTitle`'s bridge arm, `ConnectionSentenceRegistry`, the composer's bridge switches | S17-04 adds its two bridges there |
| `GoStore.mapConclusionSummary`, `ConclusionSummaryDisplay` and `CatalogConclusionSummary` switches | Not planned: per-kind summary content (working rule) |
| Event title, event type and dating checks (`kind == .event`) in `EvidenceGraphSnapshot` and `EvidenceBridgeEdgeSummary` | Not planned: per-kind content |
| Workspace sections, sidebar and lists | S17-09 |
| `CitationComposerAuthoring.typeRank` reading palette order | Not planned: it ranks by `allCases`, which has no per-kind switch |
| `ConnectionSentenceRegistry.kind(bridgeTypeKey:)`'s participation fallback | Not planned: the "bridge kinds" row makes it unreachable for registered types |
| The composer's new-subject option splicing the raw type key (`L10n.CitationComposer.newSubject(typeKey:)`) | [international names](../../../ideas/international-names.md), logged by STEP-6: a future `PrimaryKindCopy` field; it changes copy |
| `FakeStore` composing locations like Go | S18-38 |

## 4. Current state

| Area | Where | Today |
| --- | --- | --- |
| Kinds | `macos/App/Features/Workspace/Session/EvidenceGraphSnapshot.swift` `EvidencePrimaryKind`, `EvidenceBridgeKind` (lines 4–16) | Bare enums; only the primary one is pinned to Go |
| Marks | `Features/EvidenceGraph/EvidenceCanvasInputMode.swift` `EvidencePrimaryKind.markKey`, `EvidenceBridgeKind.markKey` (53–72) | Hand switches; `PVGlyphTests.evidenceKindsAgreeWithTheSubjectRule` already pins them to `PVMarkKey(subjectTypeKey:)` |
| Graph copy | `Features/EvidenceGraph/EvidenceGraphModel.swift` `createDialogTitle()` (1225), `editDialogTitle()` (1236), `createDialogTitle(for:)` (1262), `bridgeCreateTitle(for:)` (1270), `toolName(for:)` (1287), `armedHint(for:)` (1295), `defaultLabel(for:)` (1343) | Per-kind switches; `createDialogTitle(for:)` and `bridgeCreateTitle(for:)` have no caller |
| Graph copy callers | `EvidenceGraphPalette.swift:45`, `EvidenceGraphView.swift:266`, `:451`, `EvidenceGraphModel.swift:638`, `:1214`, `:1307`, `:1338`; `EvidenceCardView.swift:559` `openHandlePage(kind:)`; `EvidenceSubjectCard.swift:314` | Call the wrappers above |
| Open handle | `EvidenceGraphModel.openHandle(subjectID:)` (953) | Switch on `membership.kind` strings repeats Go's `workspacelocation.sectionByKind`; person title from `membershipTitle`, event and place from `placed.displayName` |
| Membership | `api/proto/engine.proto` `SubjectMembership` (1537, fields 1–4, 6; 5 reserved); `api/ffi/handlers/promote.go` `ListSubjectMemberships` (~107); `GoStore.swift` `listSubjectMemberships` (1381); `GenealogyStore.swift` `CatalogSubjectMembership` (360); `FakeStore.swift` membership (1941) | No location; delete impact and search hits already carry one (`locationToProto`, `search_catalog.go:72`; `GoStore.mapWorkspaceLocationFromProto`, 2457) |
| Engine location | `core/workspacelocation/conclusion.go` `Conclusion(typeKey, entityID, ref, title)` | The one kind → section table, guarded by `TestSectionByKindIsBuilt` |
| Card naming | `EvidenceGraphSnapshot.swift` `namingValue(for:orders:)` (89) | Switch on `(kind, propertyKey)`: person `name`, place `toponym`; restates `vocabkey.TitleProperty` with no guard |
| Edge noun | `Features/Catalog/Connect/EvidenceBridgeEdgeSummary.swift` `identityPropertyKey(for:)` (76), read by `identityObservation(on:)`, `noun`, `eventTypeKey(of:)`, `eventTypeObservation` | Exhaustive switch: name, event_type, toponym |
| Palette order | `EvidenceGraphModel.paletteKinds` (340); `Features/Properties/PropertiesSnapshot.swift` `placeableTypesInPaletteOrder` (42) | The kind rule lives only in the graph model |
| Promote | `Features/Promote/PromoteView.swift` private `Section`, `sections`, `kindSection` (199–232); `PromoteAlignmentRow` 345, 481, 516; `PromoteFlow.swift` `visibleRows` (222), `mappedRest` (204) | Three hand-listed sections built in the view |
| Promote copy | `Platform/L10n.swift` `L10n.Promote.kindPerson/Event/Place` (1388), `duplicateBody(_:)` (1539), `newOption(_:)` (1551), `searchPlaceholder(_:)` (1560), `searchNoMatches(_:query:)` (1572) | Per-kind statics and switches |
| Graph copy | `L10n.EvidenceGraph.toolPerson…` (1616), `armedHint…` (1652), `add…Title` (1676), `edit…Title` (1706), `defaultLabel…` (2023), `openHandlePage(kind:)` (1808), `openHandleAccessibility(kind:ref:)` (1831), `addRelationshipTitle`, `addParticipationTitle`, `addLocationTitle`, `addPlaceRelationshipTitle` (2083–2104) | Per-kind statics and switches; the four bridge add titles are read only by the dead `bridgeCreateTitle` |
| Unpromote copy | `L10n.Unpromote.confirmMessage(kind:)` (9676), `confirmPreflightFailed(kind:)` (9701), `confirmMessageDeletes(kind:handle:)` (9726) | Per-kind switches |
| Search | `Platform/CatalogSearchKind.swift` `init(_ kind: EvidencePrimaryKind)`; `Features/Catalog/Search/CatalogSearchHitPresentation.swift` `kindLabel(for:)`, `fallbackMark(for:)`, `leadThumbnail(for:)`; `L10n.Workspace.omnibarKindPerson/Event/Place` (1281) | `init(_:)` has no caller; the presentation switches give each kind its own arm |
| Parity | `api/ffi/swift_vocabulary_test.go` `TestSwiftVocabularyMatchesGo`, `sectionCase` (434), `swiftGraphKinds` (55), `matches` (404) | No row for `EvidenceBridgeKind` or the card naming keys; `connectrules.BridgeTypeKeys()` (`core/connectrules/connectrules.go:319`) is the bridge list other tests use |
| Guidance | `.agents/skills/add-localized-string/SKILL.md:153` | Names `L10n.Promote.newOption(_:)` as its Whole-phrases example |
| Tests | `EvidenceGraphModelTests.paletteKindsFollowTheEngine` (259), `promotedEventOpensItsPage` (2222) and the person case above it; `EvidenceGraphSnapshotTests.displayNameUsesEachKindsNamingProperty` (473); `CatalogSearchTests` (321–326); `PromoteFlowTests`; `L10nResolutionTests`; `UnpromoteFlowTests`; `PVGlyphTests`; `api/ffi/handlers` membership tests (`rg -n ListSubjectMemberships api/ffi/handlers/*_test.go`) | Cover today's behavior |

**Precedent.** `CatalogQueryKey.Kind.descriptor` (`Features/Workspace/Session/CatalogQueryRegistry.swift:140`): one exhaustive switch returns each case's descriptor, so a new case does not compile without its arm. The delete-impact listed row (`api/ffi/handlers/delete_impact.go:92`, `locationToProto`) is how a handle reply carries the engine's location.

## 5. Decisions

| ID | Decision | Why | Rejected |
| --- | --- | --- | --- |
| D-1 | `EvidencePrimaryKind` stays the enum. `EvidencePrimaryKind.descriptor` is one exhaustive switch returning `PrimaryKindDescriptor.person`, `.event` or `.place`, as `CatalogQueryKey.Kind.descriptor` | The compiler names the one arm a new kind needs; the parity rows keep reading the enum | A string-keyed struct or dictionary: loses exhaustiveness |
| D-2 | Per-kind copy is one `L10n.PrimaryKindCopy` value per kind in `L10n.swift`, built from the existing resources with keys, values and comments unchanged | `add-localized-string`: copy lives in `L10n`, whole phrases stay one key per kind | Resources in feature code |
| D-3 | An `L10n` function that returns `String` keeps its signature and formats the copy field (`searchNoMatches(kind, query:)` is `L10n.format(kind.descriptor.copy.promoteSearchNoMatches, query)`). A per-kind static, and a function or model wrapper that only returns one, goes; callers read the field | One home per string | Thin wrappers |
| D-4 | `markKey` on both enums is `PVMarkKey(subjectTypeKey: rawValue) ?? .fallback` | The "subject marks" row and `PVGlyphTests` pin it | A mark field on the descriptor |
| D-5 | `CatalogSearchKind.primaryKind: EvidencePrimaryKind?` *(new)* is `EvidencePrimaryKind(rawValue: rawValue)`. The presentation switches stay exhaustive; the person, event and place cases share one arm that reads the descriptor (label `copy.searchHit`; mark and thumbnail `primaryKind.markKey`). **To user** (§12) | Keeps the compiler prompt `add-searchable-kind` teaches | A `default` arm: a new non-primary kind compiles silently |
| D-6 | `PropertiesSnapshot.primaryKindsInPaletteOrder(_ snapshot: PropertiesSnapshot?) -> [EvidencePrimaryKind]` *(new, static)* is today's `paletteKinds` body: placeable types in palette order, deduped, `allCases` when nil or none. `paletteKinds` and `PromoteModel.sectionKinds` *(new)* call it; `sectionKinds` reads `session.queryHandle(propertiesKey)?.value`, never awaiting | One order rule beside its siblings; Promote's load stays free of the Properties read (S17-02 D-6) | A second order in Promote |
| D-7 | `PromoteFlow.sections(kinds:) -> [PromoteFlow.Section]` *(new)* replaces the view's private builder: working rows are `visibleRows` without anchors, anchors are `rows.filter(\.anchor)` when `mappedRest`; one section per kind in `kinds`, then any other kind with rows in `allCases` order; empty kinds dropped. `Section` keeps `id` (the type key), `title`, `meta`, `rows`, `anchors` | The flow already owns the inputs; a kind the palette omits still shows its rows | Dropping rows of an unlisted kind |
| D-8 | `SubjectMembership` gains `WorkspaceLocation location = 7`, set from `workspacelocation.Conclusion(m.Kind, id, ref, "")` when it returns ok. `openHandle` returns that location with `title` set to `membershipTitle(…)?.text ?? placed.displayName(orders:)`, or nil when the membership has none | The engine owns kind → section; one title rule for every kind, the one the card footer shows | A section field on the descriptor; a per-kind title branch |
| D-9 | `PrimaryKindDescriptor.namingPropertyKey` (person `SeededPropertyKey.name`, place `.toponym`, event nil) is the one Swift spelling of a card's naming Property. Card naming reads it through `ObservationValueDisplay.string`; the edge noun reads it for non-events, and its event-only paths read `SeededPropertyKey.eventType` directly | One field, pinned to `vocabkey.TitleProperty` (D-10); event is titled by Go's `eventtitle` | Two property-key fields |
| D-10 | Two parity rows: "bridge kinds" pins `EvidenceBridgeKind` to `sorted(connectrules.BridgeTypeKeys()...)` with `sectionCase`; "card naming keys" pins each descriptor's `namingPropertyKey` to `vocabkey.TitleProperty(kind)` for every primary kind but `vocabkey.Event`, which must be nil | A Swift restatement of a Go list is pinned (`macos-client.mdc`) | A runtime fallback; a helper over `subjectvocab` |

**Rules this plan bends.** None, pending the answer to §12.

## 6. Design

### Codebase fit

| New *(this PR adds)* | Kind | Closest existing | Why not reuse or extend it |
| --- | --- | --- | --- |
| `L10n.PrimaryKindCopy` *(new)*, statics `person`, `event`, `place` | struct | The per-kind statics it replaces | Groups them by kind instead of by screen |
| `PrimaryKindDescriptor` *(new)*, statics `person`, `event`, `place`, file `Features/Workspace/Session/PrimaryKindDescriptor.swift` *(new)* | struct + file | `CatalogQueryDescriptor` | Same shape for kinds |
| `EvidencePrimaryKind.descriptor` *(new)* | property | `CatalogQueryKey.Kind.descriptor` | — |
| `PropertiesSnapshot.primaryKindsInPaletteOrder(_:)` *(new, moved)* | static func | `EvidenceGraphModel.paletteKinds` | Moved beside `placeableTypesInPaletteOrder` |
| `PromoteFlow.Section`, `PromoteFlow.sections(kinds:)` *(new, moved)*; `PromoteModel.sectionKinds` *(new)* | struct, func, property | `PromoteView.Section`, `sections`, `kindSection` | Out of the view so `PromoteFlowTests` reaches it |
| `CatalogSearchKind.primaryKind` *(new)* | property | `CatalogSearchHit.searchKind` | — |
| `SubjectMembership.location` *(new, field 7)*; `CatalogSubjectMembership.location: WorkspaceLocation?` *(new)* | proto field, Swift field | `CatalogDeleteImpactListed.location` | Same plumbing |
| `PrimaryKindDescriptorTests.swift` *(new)* | tests | `KindColorsTests` | — |

```swift
// L10n.swift
struct PrimaryKindCopy: Sendable {
    let promoteSection, promoteNew, promoteSearchPlaceholder, promoteSearchNoMatches, promoteDuplicateBody: LocalizedStringResource
    let graphTool, graphArmedHint, graphAddTitle, graphEditTitle, graphDefaultLabel: LocalizedStringResource
    let openPage, openAccessibility: LocalizedStringResource
    let unpromoteKeeps, unpromoteCheckFailed, unpromoteDeletes: LocalizedStringResource
    let searchHit: LocalizedStringResource
}

// PrimaryKindDescriptor.swift — the statics are written one per line in this form; the parity row reads it.
struct PrimaryKindDescriptor: Sendable {
    let copy: L10n.PrimaryKindCopy
    let namingPropertyKey: String?   // nil: Go titles the card (event)
    static let person = PrimaryKindDescriptor(copy: .person, namingPropertyKey: SeededPropertyKey.name)
    static let event = PrimaryKindDescriptor(copy: .event, namingPropertyKey: nil)
    static let place = PrimaryKindDescriptor(copy: .place, namingPropertyKey: SeededPropertyKey.toponym)
}
```

Field ← today's resource: `promoteSection` ← `L10n.Promote.kindPerson`; `promoteNew` ← `newOption`; `promoteSearchPlaceholder` ← `searchPlaceholder`; `promoteSearchNoMatches`, `promoteDuplicateBody` ← the resources inside `searchNoMatches`, `duplicateBody`; `graphTool` ← `toolPerson`; `graphArmedHint` ← `armedHintPerson`; `graphAddTitle` ← `addPersonTitle`; `graphEditTitle` ← `editPersonTitle`; `graphDefaultLabel` ← `defaultLabelPerson`; `openPage` ← `openHandlePage`; `openAccessibility` ← inside `openHandleAccessibility`; `unpromoteKeeps`, `unpromoteCheckFailed`, `unpromoteDeletes` ← inside `confirmMessage`, `confirmPreflightFailed`, `confirmMessageDeletes`; `searchHit` ← `L10n.Workspace.omnibarKindPerson`. Event and place likewise.

`createDialogTitle()` with nothing armed and `editDialogTitle()` with nothing editing keep their person fallback as `EvidencePrimaryKind.person.descriptor.copy.graphAddTitle` / `.graphEditTitle`.

**Builds on.** `CatalogQueryKey.Kind.descriptor`, `workspacelocation.Conclusion`, `locationToProto`, `GoStore.mapWorkspaceLocationFromProto`, `PVMarkKey(subjectTypeKey:)`, `connectrules.BridgeTypeKeys()`, `vocabkey.TitleProperty`, the parity test.
**Deletes.** `L10n.Promote.kindPerson/Event/Place`, `newOption(_:)`, `searchPlaceholder(_:)`; `L10n.EvidenceGraph.toolPerson/Event/Place`, `armedHintPerson/Event/Place`, `addPersonTitle/Event/Place`, `editPersonTitle/Event/Place`, `defaultLabelPerson/Event/Place`, `openHandlePage(kind:)`; `L10n.Workspace.omnibarKindPerson/Event/Place` (each moves into `PrimaryKindCopy`). `EvidenceGraphModel.createDialogTitle(for:)`, `bridgeCreateTitle(for:)`, `toolName(for:)`, `armedHint(for:)`, `defaultLabel(for:)`; `L10n.EvidenceGraph.addRelationshipTitle`, `addParticipationTitle`, `addLocationTitle`, `addPlaceRelationshipTitle` and their four `Localizable.xcstrings` entries (`evidenceGraph.create.relationshipTitle` and siblings). `EvidenceBridgeEdgeSummary.identityPropertyKey(for:)`; `openHandle`'s kind switch; `PromoteView`'s private `Section`, `sections`, `kindSection`; `CatalogSearchKind.init(_:)`.
**Next adds.** S17-04: one `EvidencePrimaryKind` case, one `PrimaryKindCopy` static, one descriptor (`namingPropertyKey` for `organization_name`, which the "card naming keys" row checks), its `PVKindColorSet` case; its bridges join the "bridge kinds" row when registered in `connectrules`. S17-08: its `sectionByKind` entry gives organization memberships a location, and `openHandle` opens the page with no Swift change. S17-10: `case organization` in `CatalogSearchKind`, added to the shared primary arm (D-5).

### Reach

| New path or state | Destination | Checked |
| --- | --- | --- |
| A membership with no location (a kind with no section) | `openHandle` | Returns nil, as for an unpromoted card; the footer stays inert. T-6 |
| An event or place handle with a name or label | `openHandle` | Carries the handle's title, as the footer shows it; the page titles itself on load. T-6 |

### Scale

None — copy lookups are a switch; one `Conclusion` lookup per membership row; `PromoteFlow.sections` filters a page's rows once per kind.

### Edges

- **Assumptions.** `primaryKindsInPaletteOrder` dedups a kind listed twice (S17-02 Landed note): `paletteKindsFollowTheEngine` holds it. Promote assumed three kinds in a fixed order; D-7 keeps every kind with rows (T-2).
- **Neighbors.** No snapshot, or one naming no primary kind: `allCases` (T-2, T-3). A snapshot naming only some kinds: the rest follow (AC-2.3). A Source hit and a `nil` kind keep the Source label (T-4). An event whose Go title is empty keeps its event-type noun on an edge (T-7).
- **Removed inputs.** None — no rule drops or decides an input.
- **Real data.** The seed: three primary kinds, placeable at `PaletteSort` 0–2; four bridges in `connectrules`; title Properties person `name`, place `toponym`.
- **Untrusted size.** None — type keys are compiled.

### Schema

None.

### Go core

None — `workspacelocation.Conclusion` is called as is.

### FFI

`api/proto/engine.proto` `SubjectMembership`: `WorkspaceLocation location = 7;` *(new)*, comment "the handle's page; absent for a kind with no page". `api/ffi/handlers/promote.go` `ListSubjectMemberships`: set `Location: locationToProto(loc)` when `workspacelocation.Conclusion(m.Kind, database.UUIDString(m.Entity.ID), m.Entity.Ref, "")` is ok. Regenerate with `./scripts/generate-proto.sh`.

`api/ffi/swift_vocabulary_test.go`: row `{name: "bridge kinds", path: swiftGraphKinds, enum: "EvidenceBridgeKind", re: sectionCase, want: sorted(connectrules.BridgeTypeKeys()...)}`; subtest "card naming keys" *(new)* reads `PrimaryKindDescriptor.swift` with `static let (\w+) = PrimaryKindDescriptor\(copy: \.\w+, namingPropertyKey: (?:SeededPropertyKey\.(\w+)|nil)\)`, resolves each member through `SeededPropertyKey`'s `static let` lines, and compares kind → key with `vocabkey.TitleProperty` for every `vocabkey.PrimaryKinds()` kind, `vocabkey.Event` expecting none.

### macOS

| Building block | Component | Home | Notes |
| --- | --- | --- | --- |
| Promote sections | `PVSectionHeader` (unchanged) | `PromoteView.swift` | `ForEach(model.flow.sections(kinds: model.sectionKinds))` |
| Membership location | `CatalogSubjectMembership.location` | `GenealogyStore.swift`, `GoStore.swift` (`m.hasLocation ? mapWorkspaceLocationFromProto(m.location) : nil`), `FakeStore.swift` | `FakeStore` sets it from one private `conclusionSections` table it already spells in `workspaceNavCounts` (1801), which then reads the table too |
| Every other view | unchanged | existing files | Reads the descriptor |

### Strings

No catalog key changes, except the four dead bridge add titles removed (Deletes). Every per-kind resource moves into `L10n.PrimaryKindCopy` with its key, value and comment as they are.

## 7. Steps

**STEP-1 — The membership carries its location**
Files: `engine.proto`, generated `engine.pb.go` and `engine.pb.swift`, `promote.go`, its handler test, `GenealogyStore.swift`, `GoStore.swift`, `FakeStore.swift`. Skill: `add-ffi-handler`.
Do: D-8's wire half.
Check: `./scripts/generate-proto.sh` clean; `CGO_ENABLED=1 go test -tags fts5 ./api/...` passes with T-8.

**STEP-2 — Descriptor, copy and Promote sections**
Files: `L10n.swift`, `PrimaryKindDescriptor.swift` *(new)*, `EvidenceCanvasInputMode.swift`, `EvidenceGraphModel.swift`, `EvidenceGraphPalette.swift`, `EvidenceGraphView.swift`, `EvidenceCardView.swift`, `PropertiesSnapshot.swift`, `PromoteFlow.swift`, `PromoteModel.swift`, `PromoteView.swift`, `CatalogSearchHitPresentation.swift` (label only), `Localizable.xcstrings`, `CatalogSearchTests.swift`, `PromoteFlowTests.swift`, `PrimaryKindDescriptorTests.swift` *(new)*. Skill: `add-localized-string`.
Do: D-1 to D-4, D-6, D-7; the copy Deletes.
Check: `python3 scripts/check-localizable-xcstrings.py` passes; `xcodebuild test -project macos/Provenencia.xcodeproj -scheme Provenencia -destination 'platform=macOS' CODE_SIGNING_ALLOWED=NO -only-testing:ProvenenciaTests/PrimaryKindDescriptorTests -only-testing:ProvenenciaTests/PromoteFlowTests -only-testing:ProvenenciaTests/PromoteModelTests -only-testing:ProvenenciaTests/L10nResolutionTests -only-testing:ProvenenciaTests/UnpromoteFlowTests -only-testing:ProvenenciaTests/PVGlyphTests -only-testing:ProvenenciaTests/CatalogSearchTests -only-testing:ProvenenciaTests/EvidenceGraphModelTests` passes.

**STEP-3 — Graph wiring**
Files: `EvidenceGraphModel.swift` (`openHandle`), `EvidenceGraphSnapshot.swift` (`namingValue`), `EvidenceBridgeEdgeSummary.swift`, `EvidenceGraphModelTests.swift`. Skill: `add-swift-test`.
Do: D-8's Swift half, D-9.
Check: `-only-testing:ProvenenciaTests/EvidenceGraphModelTests -only-testing:ProvenenciaTests/EvidenceGraphSnapshotTests -only-testing:ProvenenciaTests/EvidenceBridgeEdgeSummaryTests` passes.

**STEP-4 — Search hits**
Files: `CatalogSearchKind.swift`, `CatalogSearchHitPresentation.swift`, `CatalogSearchTests.swift`. Skill: `add-searchable-kind` (Swift rows).
Do: D-5; delete `CatalogSearchKind.init(_:)`.
Check: `-only-testing:ProvenenciaTests/CatalogSearchTests` passes.

**STEP-5 — Parity rows**
Files: `api/ffi/swift_vocabulary_test.go`.
Do: D-10.
Check: `CGO_ENABLED=1 go test -tags fts5 ./api/ffi/ -run TestSwiftVocabularyMatchesGo` passes. Locally, removing `case location` from `EvidenceBridgeKind` fails "bridge kinds", and `namingPropertyKey: SeededPropertyKey.name` on `place` fails "card naming keys" (revert both).

**STEP-6 — Docs and version**
Files:
- `.cursor/rules/macos-client.mdc:20`: after the parity sentence, add "A primary kind's copy and wiring are its `PrimaryKindDescriptor` (`EvidencePrimaryKind.descriptor`, one exhaustive switch). Outside it, only per-kind summary content and `PVKindColorSet` switch on the kinds; a kind's page comes from the engine's location."
- `.agents/skills/add-seeded-vocabulary/SKILL.md:65`: "a new primary kind needs a `PVKindColorSet` case, an `L10n.PrimaryKindCopy` and a `PrimaryKindDescriptor` beside its `EvidencePrimaryKind` case; a new bridge, an `EvidenceBridgeKind` case (the \"bridge kinds\" parity row)."
- `.agents/skills/add-searchable-kind/SKILL.md:34`: "the compiler then asks for its `kindLabel` and `leadThumbnail` arm; a primary kind joins the shared arm that reads its `PrimaryKindDescriptor`."
- `.agents/skills/add-localized-string/SKILL.md:153`: the example reads "the Promote menu's new-record option is `promote.new.person`, `.event` and `.place` (`L10n.PrimaryKindCopy.promoteNew`), each a whole phrase".
- `docs/ideas/international-names.md`: a line for `L10n.CitationComposer.newSubject(typeKey:)` splicing the raw type key, to become a `PrimaryKindCopy` field.
- `VERSION`, `core/version.go`, `MARKETING_VERSION`: 0.63.8.
- `completed.md`, the map row, this plan: per the Definition of done.
Check: `scripts/check-pr.sh` prints `check-pr: PASS`.

Commits: one per behavior. The subject is one full imperative sentence that says what changed for the researcher, ending in a period, like the rest of `git log` ("Restore list scroll after the sort is applied."). No WIP commits.

## 8. Tests

| ID | Layer | File · test | Case: input → expected | Covers |
| --- | --- | --- | --- | --- |
| T-1 | Swift | `PrimaryKindDescriptorTests.swift` `eachKindsCopyNamesItsKind` *(new)* | For every `PrimaryKindCopy` field (a key-path list in the test) and every kind: `key.lowercased()` contains `kind.rawValue`; the three keys per field differ; `L10n.string` is non-empty | AC-2.1, D-2 |
| T-2 | Swift | `PromoteFlowTests` `sectionsFollowTheKinds` *(new)* | `mappedRest` true; one working row per kind, one person anchor. Kinds `[.place, .person, .event]` → ids `["place", "person", "event"]`, titles `copy.promoteSection`, person meta `sectionCountPromoted(rows: 2, promoted: 1)`. Kinds `[.person, .place]` → `["person", "place", "event"]`. No event rows → no event section | AC-1.2, AC-2.2, AC-2.3, D-7 |
| T-3 | Swift | `EvidenceGraphModelTests.paletteKindsFollowTheEngine` (kept) | As today, through `primaryKindsInPaletteOrder` | D-6 |
| T-4 | Swift | `CatalogSearchTests` `primaryHitsReadTheirDescriptor` *(new)*; `aConclusionHitWithAPictureLeadsWithIt` (kept) | For each kind, with `CatalogSearchHit.fixture(kind: kind.rawValue, location: .sectionRoot(.persons))`: `kindLabel(for: hit.searchKind).key == kind.descriptor.copy.searchHit.key`, `fallbackMark(for: hit) == kind.markKey`; `.source` and `nil` → `omnibarKindSource` | AC-1.4, D-5 |
| T-5 | Swift | `EvidenceGraphModelTests` `promotedEventOpensItsPage` and the person case above it (kept) | Same sections, ids and titles (the fake's event and place memberships carry no summary, so the card name) | AC-1.5, D-8 |
| T-6 | Swift | `EvidenceGraphModelTests` `openHandleReadsTheEngineLocation` *(new)* | Event membership whose summary is titled by label "The Great Fire" → location `.events`, title "The Great Fire"; membership with `location` nil → `openHandle` nil | AC-1.5, D-8 |
| T-7 | Swift | `EvidenceGraphSnapshotTests.displayNameUsesEachKindsNamingProperty`, `displayNameSkipsDeniedAndBlankValues`; `EvidenceBridgeEdgeSummaryTests` (kept) | As today | D-9 |
| T-8 | Go | `api/ffi/handlers` `ListSubjectMemberships` test (extended) | Person, event, place memberships → `location.section` `persons`, `events`, `places`; entity id and ref match | AC-2.6, D-8 |
| T-9 | Go | `TestSwiftVocabularyMatchesGo` "bridge kinds" *(new row)*, "card naming keys" *(new subtest)* | Swift equals Go | AC-2.4, AC-2.5, D-10 |
| T-10 | Swift | `PVGlyphTests.evidenceKindsAgreeWithTheSubjectRule`, `L10nResolutionTests`, `UnpromoteFlowTests` (kept) | As today | AC-1.3, D-3, D-4 |

Must stay green: everything `scripts/check-pr.sh` runs. Most likely to break: `EvidenceGraphModelTests`, `CatalogSearchTests`, `L10nResolutionTests`, `TestSwiftVocabularyMatchesGo`, `check-localizable-xcstrings.py`.

## 9. Definition of done

```
- [ ] Every AC in §2 is true: test name or manual check line for each
- [ ] Every T-# in §8 exists and passes
- [ ] scripts/check-pr.sh prints check-pr: PASS (gofmt, go vet, go test, Xcode tests with no Swift warning, catalog and plan-doc checks)
- [ ] No Out line was implemented; no code outside §4 / §6 was refactored
- [ ] No user-facing copy changed; the four dead catalog entries are gone
- [ ] Sweep: each deleted name in §6 Deletes rg'd qualified (L10n.Promote.newOption, L10n.EvidenceGraph.toolPerson, omnibarKindPerson, identityPropertyKey, bridgeCreateTitle, CatalogSearchKind init) across .agents/, .cursor/rules/, docs/*.md, macos/ with no hit left; scripts/check-guidance-names.py passes
- [ ] rg -n "case \.person:" macos/App --glob '!**/Generated/**' hits only PrimaryKindDescriptor.swift and PVColor.swift
- [ ] Version bump: 0.63.8 in VERSION, core/version.go, MARKETING_VERSION together
- [ ] This plan: Status → Landed in #N (date); a Landed note lists every difference from the plan
- [ ] deployment-plan.md: map row status; completed.md: one short paragraph of what shipped
- [ ] STEP-6 guidance lines updated
- [ ] PR description: what shipped, AC evidence, deviations, manual check
```

## 10. Manual check

1. AC-1.1: open a graph with person, event and place cards. Hover each palette tool, arm it (the hint), place a card (sheet title and default label), edit it (sheet title). Text matches `main`.
2. Promote one card of each kind; each footer reads its handle's title and VoiceOver says "Open person …", "Open event …", "Open place …". Click each footer: the right page opens.
3. Open Promote all: People, Events, Places in that order; New and Find another record (placeholder, a query with no match) read per kind as on `main`.
4. Unpromote one of each kind: the confirm message matches `main`.
5. Omnibar: search a person, an event and a place; each row's kind label and fallback mark match `main`.

## 11. Risks and stop conditions

| Risk | Mitigation |
| --- | --- |
| A string moves to the wrong kind or field | T-1; manual check 1–5 against `main` |

**Stop and report if:**

- `check-localizable-xcstrings.py` reports a key change other than the four deleted entries.
- A switch on `EvidencePrimaryKind` or a person/event/place `case` list exists outside §4 and the Out rows.
- `PromoteModelTests` needs `load()` to await the Properties read to pass.
- `./scripts/generate-proto.sh` cannot run. Do not hand-edit generated files.
- The "card naming keys" subtest cannot read the descriptor statics in the form §6 gives.

## 12. Open questions

- **Search presentation arm (D-5).** The working rule says no PR adds a fourth case to a person/event/place switch. Keeping `kindLabel` and `leadThumbnail` exhaustive means S17-10 adds `.organization` to a shared arm (`case .person, .event, .place:`) that holds no per-kind logic. The alternative ends the switches in `default`, which bends `add-searchable-kind`'s "the compiler then asks". Recommendation: the shared exhaustive arm.

## 13. PR

**Title:** S17-17 — App kind descriptors
**Body:** objective in one sentence; what shipped against each US; AC evidence; deviations from the plan; manual check; `Plan: docs/deployment-plan/spike-17/prs/S17-17-app-kind-descriptors.md`.
