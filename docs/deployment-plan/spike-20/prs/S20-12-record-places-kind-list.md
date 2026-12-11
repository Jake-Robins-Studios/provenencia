# S20-12 — Record places come from the kind list

**Status:** Landed in #1244 (2026-12-11)
**Landed:** Base `0726527`. `CatalogQueryPatch.swift` changed under D-2 though no Step lists it. T-3's coverage loop is the exhaustive `location(for:)` switch in `PlaceRegistryTests`. Two host tests that asserted only `destinationKind` were deleted. `CatalogQueryDescriptor.conclusionList(list:)` takes no `kind:` argument; it derives its key kind from `List.primaryKind`. `registryPresentationsAreKnown` was folded into `registryCoversEveryPresentation`, and the duplicated `presentation` expectations in `PlaceRegistryTests` were removed.
**Spike / slice:** Spike 20 · Slice 6 — Kinds are data
**Map row:** [`../deployment-plan.md`](../deployment-plan.md#pr-map)
**Brief:** — (no chrome change: every list, page, crumb and notice reads and looks as it does today)
**Board:** —
**Depends on:** —
**Blocks:** —
**Branch:** `s20-12-record-places-kind-list`
**Version bump:** patch — a behavior-preserving rework of shipped navigation ([`docs/versioning.md`](../../../versioning.md))
**Skills to load:** [`add-workspace-place`](../../../../.agents/skills/add-workspace-place/SKILL.md), [`add-workspace-location`](../../../../.agents/skills/add-workspace-location/SKILL.md), [`add-seeded-vocabulary`](../../../../.agents/skills/add-seeded-vocabulary/SKILL.md) ("Adding a primary kind" only), [`add-localized-string`](../../../../.agents/skills/add-localized-string/SKILL.md), [`add-swift-test`](../../../../.agents/skills/add-swift-test/SKILL.md)
**Rules that bind:** `.cursor/rules/macos-l10n.mdc`, `.cursor/rules/swift-tests.mdc`, `.cursor/rules/macos-client.mdc`
**Context:** audit [M12 (a) and L14](../app-audit.md#m12--a-kind-is-still-a-hand-kept-entry-in-three-places); working rule "(Batch 6) These PRs change how kinds are listed, not what the app does"; the map's [S20-12 scope entry](../deployment-plan.md#s20-12--record-places-come-from-the-kind-list); Spike 17's rule "Organization is a fourth primary kind, and kinds are data" ([decisions](../../archive/spike-17/README.md#decisions))
**Planned:** 2026-12-10 against `main` @ `df1464f`
**Review:** [`S20-12-record-places-kind-list.review.md`](S20-12-record-places-kind-list.review.md) — Fits with changes / Ready with changes, 2 rounds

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

The People, Events, Places and Organizations lists and record pages are wired today by about fifteen hand-kept entries per kind across eight Swift files. This PR makes each of them one entry built from `EvidencePrimaryKind.allCases`: one list place and one detail place, parameterized by kind, whose facts come from the kind's `PrimaryKindDescriptor`. On the way it retires the second place enum (`PlaceID`) and the host's test mirror, so a place has one identity. A fifth kind then costs a descriptor arm and its pages, and the compiler names every arm it still lacks.

**Why now.** Batch 6 of Spike 20 (audit M12 (a), L14): the fourth kind cost about forty hand edits, and a missed one is a page that does not open.

**What stays.** Every list, page, crumb, Back/Forward row, gone notice and restored history entry reads and behaves as today. The stored form of a location does not change: a history file written before this PR restores to the same page.

## 2. User stories

**US-1.** As a researcher, when I open, leave and come back to any of the four kinds' lists and record pages, the app behaves exactly as before.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-1.1 | The sidebar's People, Events, Places or Organizations row is clicked | That kind's list opens, under the same accessibility id as today (`workspace.destination.persons`, `…events`, `…places`, `…organizations`) |
| AC-1.2 | A row in any of the four lists is clicked | That record's page opens (`workspace.destination.personDetail`, `…eventDetail`, `…placeDetail`, `…organizationDetail`), with the same crumbs and history row |
| AC-1.3 | A Person page's Family section is open, then Timeline | The place warms `personFamily`, then `personEvents`, as today; an Event, Place or Organization page warms only `conclusionDetail` |
| AC-1.4 | The page's record is deleted while it is shown | A Person page says "This person no longer exists. They may have been merged into another person."; an Event, Place or Organization page says the text of `L10n.Errors.conclusionDetailsNotFound` |

**US-2.** As a researcher, when I relaunch after this update, my navigation history restores as it was saved.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-2.1 | A stored entry `{"section":"persons","entityId":"per-1","ref":"PER-1"}` | It decodes equal to `.conclusionDetail(.person, entityId: "per-1", ref: "PER-1", title: nil)` and resolves to presentation `.conclusionDetail(.person)` |
| AC-2.2 | Stored entries `{"section":"events"}`, `{"section":"places","entityId":"plc-1"}`, `{"section":"organizations","entityId":"org-1"}` | They resolve to `.conclusionList(.event)`, `.conclusionDetail(.place)` and `.conclusionDetail(.organization)` |
| AC-2.3 | A location built in code is encoded | The JSON's `section` is the same string as today (`persons`, `events`, `places`, `organizations`) |

**US-3.** As a contributor adding a primary kind, I give the kind a descriptor arm and its pages, and no place, presentation, query key or location needs a new case.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-3.1 | The old-names search in STEP-3's Check runs over `macos/App` | No hit (85 at the planning base) (test names and labels under `macos/ProvenenciaTests` may keep the old words) |
| AC-3.2 | For each kind, its descriptor's `section`, and its list type's kind | Each kind has its own section; `section.primaryKind` and `listKind.primaryKind` read back that kind |

## 3. Scope

| In | Covered by |
| --- | --- |
| `PrimaryKindDescriptor` gains `section` and `pageSections`; `WorkspaceSection.primaryKind` and `ConclusionPageSection.offered(by:)` read them | STEP-1, AC-1.3, AC-3.2 |
| `PrimaryKindCopy` gains an optional `goneNotice`; `L10n.Conclusions.goneNotice(section:)` reads it | STEP-1, AC-1.4 |
| `CatalogConclusionRow` names its kind; `ConclusionListKind.primaryKind` follows its row; one file maps a kind to its list type and detail page | STEP-2, AC-3.2 |
| `CatalogQueryKey.Kind` splits into `.fixed(Fixed)` and `.conclusionList(EvidencePrimaryKind)`; one `conclusionList(project:kind:)` factory | STEP-3, AC-1.1 |
| `WorkspaceLocation.conclusionDetail(_:entityId:ref:title:pageSection:)` replaces the four detail builders | STEP-3, AC-2.1–2.3 |
| `PlaceID` goes; `WorkspacePresentationID` is the place's identity, with `.conclusionList(kind)` / `.conclusionDetail(kind)`; the registry's eight specs built from `allCases` | STEP-3, AC-1.1–1.3, AC-2.2 |
| The host mounts the kind's list and page; `WorkspaceDestinationKind` and `destinationKind(for:)` go | STEP-3, AC-1.1, AC-1.2 |
| App callers and tests move to the new names | STEP-3, AC-3.1 |
| The kind checklist, `add-workspace-place`, `add-workspace-location` and the comments this PR makes false; the version bump | STEP-4 |

| Out | Home |
| --- | --- |
| Pages waiting for a Wide frame | [`docs/ideas/wide-layout.md`](../../../ideas/wide-layout.md) |
| `WorkspaceSection`'s four Conclude cases and their `label` / `glyph` / `isListRoot` arms: the section ids are stored in history and sent by the engine | not planned |
| `ConclusionListKind.identifierRoot` and the detail views' `pageIdentifier` strings | not planned (page parts stay on the page types, per the map) |
| The list summaries in Go | S20-13 |
| The event title rule | S20-14 |
| A guard test for Go per-kind tables | S20-17Q |
| `add-seeded-vocabulary`'s Go rows (`LayerMatch`, shortlist, connect rules) | S20-15Q, S20-17Q |
| A Conclusion list dropping a deleted handle (`deletedRows`) | S20-26 |

## 4. Current state

| Area | Where | Today |
| --- | --- | --- |
| Kind descriptor | `macos/App/Features/Workspace/Session/PrimaryKindDescriptor.swift` `PrimaryKindDescriptor`, `EvidencePrimaryKind.descriptor` | Copy and the naming Property only; its comment (and `L10n.swift:102` on `PrimaryKindCopy`) restates a four-item kind checklist |
| Section → kind | `macos/App/Features/Workspace/WorkspaceSection.swift` `primaryKind` | A hand switch; the reverse map is in four `WorkspaceLocation` builders |
| Page sections | `macos/App/Features/Workspace/ConclusionPageSection.swift:48` `offered(by:)` | `section.primaryKind == .person ? allCases : []` (L14) |
| Gone notice | `macos/App/Platform/L10n.swift:10871` `L10n.Conclusions.goneNotice(section:)` | Switches on `.persons`, defaults to `L10n.Errors.conclusionDetailsNotFound` (L14). Read at `ConclusionPageSectionHost.swift:161` and `ConclusionDetailPage.swift:349` |
| Place ids | `macos/App/Features/Workspace/Session/PlaceID.swift`, `macos/App/Features/Workspace/Session/WorkspacePresentationID.swift`, `ResolvedPlace.swift` `placeID` | Two 17-case enums, 1:1 in every spec (only `sourceDetail`/`sourcePage` and `sourceTypesDetail`/`sourceTypePage` differ in name). `PlaceID`'s readers are `WorkspaceSession.swift:357` (a debug print) and tests |
| Registry | `Session/PlaceRegistry.swift:174–248` `specs`, `:268` `allPlaceIDs()` | Eight hand specs; only `.personDetail` adds `openPageSection?.reads(…)`, empty for the other kinds |
| Host | `Features/Workspace/WorkspaceDestinationHost.swift:116–139` `destination(for:)`; `:153` `destinationKind(for:)`, `:176` `WorkspaceDestinationKind` | Eight arms, and a hand mirror read only by `WorkspaceDestinationHostTests` and `PlaceRegistryTests.swift:308` |
| Query keys | `Session/CatalogQueryKey.swift:50–76` `Kind` (synthesized `CaseIterable`), `:163–169` factories; `Session/CatalogQueryRegistry.swift:150` `invalidations(by:)` walks `Kind.allCases`; `:111` `CatalogQueryDescriptor.conclusionList(kind:row:primaryKind:)`; `:174` `Kind.descriptor`, arms `:566–573` | Four list kinds, four factories, four arms naming each row type |
| Rows | `Session/CatalogListMerge.swift:12` `CatalogConclusionRow` and its four conformances | No kind |
| List kinds | `Features/Conclusions/ConclusionListPage.swift:41` `ConclusionListKind` (`Row: CatalogListRow & Equatable`, `key(project:)`, `primaryKind`); `PersonsListView.swift`, `EventsListView.swift`, `PlacesListView.swift`, `OrganizationsListView.swift` | Each declares `key(project:)`, `primaryKind`, and a `*ListView` typealias only the host uses; each `location(_:)` calls its kind's builder |
| Locations | `Features/Workspace/WorkspaceLocation.swift:228–246` | `personDetail`, `eventDetail`, `placeDetail`, `organizationDetail`; only the first takes `pageSection` |
| Other app callers | `ReconciledValueRowModel.swift:276, :285`; `PlaceRelationshipRow.swift:51`; `PersonSourcesSection.swift:559`; `PersonDetailNoticePreviews.swift:44` | Call the per-kind builders |
| Detail views | `PersonDetailView`, `EventDetailView`, `PlaceDetailView`, `OrganizationDetailView` | Each `init(session:entityId:userID:)`; unchanged by this PR |
| Tests | `PlaceRegistryTests` (`registryCoversAllPlaceIDs` :266, keys :320–388, identity :434); `WorkspaceDestinationHostTests` (:30–172); `CatalogQueryRegistryTests` (`everyKindHasOneDescriptor` :589, `noDescriptorFollowsCounts` :2000; about 30 `Kind` case references); `.placeID` reads in `PlaceRegistryTests`, `PersonsListTests`, `PlacesListTests`, `OrganizationsListTests`; `PersonDetailTests.eachKindSuppliesItsGoneLine` :70; `WorkspaceNavigationTests.sectionsOfferedPerKind` :1416; about 190 old-name hits across `macos/ProvenenciaTests` | Name the per-kind cases and `placeID` |

**Precedent.** `CatalogQueryKey.usedBy(project:kind:)` is one query factory for every vocabulary kind; copy its shape. `ConclusionListKind.title` reads `primaryKind.descriptor.copy.sectionTitle`; copy that read for every new kind fact.

## 5. Decisions

| ID | Decision | Why | Rejected |
| --- | --- | --- | --- |
| D-1 | `CatalogQueryKey.Kind` becomes `case fixed(Fixed)` and `case conclusionList(EvidencePrimaryKind)`, where `Fixed` is a nested payload-free `CaseIterable` enum of today's 22 other kinds. `allCases` is `Fixed.allCases.map(Kind.fixed) + EvidencePrimaryKind.allCases.map(Kind.conclusionList)` | Both halves stay compiler-listed, so no kind drops out of `invalidations(by:)` | A hand `allCases` (a silent miss); one payload-free list kind with the kind as an id, as `usedBy` — the four lists cache four row types and a descriptor has one |
| D-2 | Today's `Kind.descriptor` switch moves unchanged to `Kind.Fixed.descriptor`, each `kind: self` becoming `kind: .fixed(self)`; `Kind.descriptor` is two arms. Every other `.sourcesList`-style `Kind` reference in app and tests becomes `.fixed(.sourcesList)` | Smallest change to 22 arms | — |
| D-3 | `PlaceID` and `ResolvedPlace.placeID` go. `WorkspacePresentationID` is the place's identity and loses `CaseIterable`; `PlaceRegistry.allPresentations()` *(new)* returns the specs' presentations, in spec order. Its per-kind cases become `.conclusionList(EvidencePrimaryKind)` and `.conclusionDetail(EvidencePrimaryKind)` | Two 1:1 enums are one identity; the registry is the list | Keeping both enums with hand `allCases` |
| D-4 | `WorkspaceDestinationKind` and `destinationKind(for:)` go | A hand mirror that only tests read; tests assert the presentation | — |
| D-5 | `WorkspaceSection` keeps its four Conclude cases. The descriptor holds `section`; `WorkspaceSection.primaryKind` is `EvidencePrimaryKind.allCases.first { $0.descriptor.section == self }` | The section ids are stored in history and sent by the engine (`core/workspacelocation`) | A `.conclusion(kind)` section — breaks `String` raw values and stored entries |
| D-6 | Descriptor facts are plain values: `section`, and `pageSections` (Person: `ConclusionPageSection.allCases`; the rest `[]`). `offered(by:)` is `section.primaryKind?.descriptor.pageSections ?? []` | Working rule (Batch 6): place facts go on `PrimaryKindDescriptor` | — |
| D-7 | `PrimaryKindCopy.goneNotice: LocalizedStringResource?`: Person holds the `conclusions.person.gone` resource with key, default value and comment unchanged; the other three nil. `goneNotice(section:)` keeps its signature and returns `section.primaryKind?.descriptor.copy.goneNotice ?? L10n.Errors.conclusionDetailsNotFound` | The generic line lives in one place; no string or catalog change | — |
| D-8 | `CatalogConclusionRow` gains `static var primaryKind: EvidencePrimaryKind`; each of the four conformances states its kind. `ConclusionListKind.Row` tightens to `CatalogConclusionRow`, and `primaryKind` and `key(project:)` stop being requirements: an extension returns `Row.primaryKind` and `.conclusionList(project: project, kind: primaryKind)` | A list cannot disagree with its row; the key follows from the kind | — |
| D-9 | `Features/Conclusions/ConclusionKindPages.swift` *(new)* holds the kind → page-type map: an `EvidencePrimaryKind` extension with an exhaustive `listKind: any ConclusionListKind.Type` (`switch self`), `@MainActor listPage(session:) -> AnyView`, which passes `listKind` to a private generic `static func page<List: ConclusionListKind>(_: List.Type, session: WorkspaceSession) -> AnyView` in the same file, and an exhaustive `@MainActor @ViewBuilder detailPage(session:entityId:userID:)` | Swift needs a static type per page; an exhaustive switch fails to compile on a new kind, as `descriptor` does. Kept off the `Sendable` descriptor | A stored metatype on the descriptor; a new per-kind protocol (Batch 6 rule); a second switch naming the four list views |
| D-10 | The query registry's `.conclusionList(let kind)` arm opens `kind.listKind` through `CatalogQueryDescriptor.conclusionList(kind:list:)`, which reads `List.Row` and `List.primaryKind` | One kind → type map, not a second one in Session | A kind → row arm in Session (two maps that can disagree) |
| D-11 | The detail spec warms `[.conclusionDetail] + openPageSection reads` for every kind | The other kinds offer no section, so their keys are unchanged (AC-1.3) | A per-kind branch |
| D-12 | Order of `.conclusion*` specs: the fixed specs, then for each kind (in `allCases` order) its list spec, then its detail spec — `EvidencePrimaryKind.allCases.flatMap(conclusionSpecs)` | Today's order | — |
| D-13 | Tests change only by the STEP-3 substitutions and the edits the compiler then asks for of the same kind (a `Kind` case into `.fixed(…)`, a `placeID` into `presentation`). Test function names and string labels keep their words | The PR changes names, not behavior | — |

**Rules this plan bends.**

| Rule | Bent by | User's answer | Updated in |
| --- | --- | --- | --- |
| `.cursor/rules/macos-client.mdc:20`: "`WorkspaceSection.primaryKind` is the one map from a Conclude section to its kind. Outside them, only per-kind summary content and `PVKindColorSet` switch on the kinds" | D-5 moves the map onto the descriptor; D-9 adds `ConclusionKindPages.swift` | Rewrite the rule: the descriptor (copy, section, page sections) and `ConclusionKindPages.swift` (list type, record page) are the only per-kind lists, besides summary content and `PVKindColorSet` (user, 2026-12-10) | STEP-4 |

## 6. Design

### Codebase fit

| New *(this PR adds)* | Kind | Closest existing | Why not reuse or extend it |
| --- | --- | --- | --- |
| `PrimaryKindDescriptor.section`, `.pageSections` *(new)* | field | `PrimaryKindDescriptor.namingPropertyKey` | Extends it |
| `L10n.PrimaryKindCopy.goneNotice` *(new)* | field | `PrimaryKindCopy.researchLabelSubtitle` | Extends it |
| `CatalogConclusionRow.primaryKind` *(new)* | requirement | `ConclusionListKind.primaryKind` | Moves the fact to the row the list already names |
| `CatalogQueryKey.Kind.Fixed` *(new)*, `Kind.fixed(_)`, `Kind.conclusionList(_)` *(new)* | type, cases | the 26 flat cases | D-1 |
| `CatalogQueryKey.conclusionList(project:kind:)` *(new)* | factory | `usedBy(project:kind:)` | Replaces the four list factories |
| `CatalogQueryDescriptor.conclusionList(kind:list:)` | func | `conclusionList(kind:row:primaryKind:)` | The same function, its row and kind read from `List` |
| `WorkspacePresentationID.conclusionList(_)`, `.conclusionDetail(_)` *(new)* | case | its eight per-kind cases | Replace them |
| `PlaceRegistry.allPresentations()` *(new)*, `conclusionSpecs(_:)` *(new, private)* | func | `allPlaceIDs()`; the eight specs | Replace them |
| `WorkspaceLocation.conclusionDetail(_:entityId:ref:title:pageSection:)` *(new)* | func | `personDetail(entityId:ref:title:pageSection:)` | Replaces the four |
| `Features/Conclusions/ConclusionKindPages.swift` *(new)* | file | `PrimaryKindDescriptor.swift` `descriptor` | D-9 |

**Builds on.** `PrimaryKindDescriptor`; `ConclusionListKind`; the `usedBy` factory shape; `PlaceRegistry`'s spec list.
**Deletes.** `PlaceID.swift`, `ResolvedPlace.placeID`, `Spec.id`, `allPlaceIDs()`; `WorkspacePresentationID`'s eight per-kind cases and its `CaseIterable`; `WorkspaceDestinationKind` and `destinationKind(for:)`; the four list `Kind` cases, their four factories and four descriptor arms; `conclusionList(kind:row:primaryKind:)`; the eight specs; the host's eight arms; the four `WorkspaceLocation` detail builders; the four `key(project:)` and `primaryKind` implementations and both requirements; the typealiases `PersonsListView`, `EventsListView`, `PlacesListView`, `OrganizationsListView`; the switches in `goneNotice(section:)` and `WorkspaceSection.primaryKind`.
**Next adds.** A fifth kind: an `EvidencePrimaryKind` case, a `PrimaryKindCopy` static, a descriptor arm, a `PVKindColorSet` case, a `WorkspaceSection` case, a row conformance with its kind, a `ConclusionListKind`, a detail view, two arms in `ConclusionKindPages.swift`. A new place: one `WorkspacePresentationID` case and one spec. S20-26 adds `deletedRows(_:of: .handle)` once, in `conclusionList(kind:list:)`.

### Reach

None — no new path into existing code, no new state reachable: every location maps to the same view and keys as before.

### Scale

None — no write, list or loop changes. `WorkspaceSection.primaryKind` searches four kinds.

### Edges

- **Assumptions.** `PlaceRegistry.resolve` takes the first spec by priority; the new specs keep 10 (list) and 20 (detail) and match on `section` and `entityId` as before (T-1). `primaryKind` assumes each kind's section is distinct (T-6). `listKind` assumes each arm names its own kind's list (T-6). `WorkspacePresentationID` as identity assumes no two specs share a presentation (T-3).
- **Neighbors.** A Source, Source type, Metadata or Properties location resolves to the same presentation as before (`PlaceRegistryTests` table, renamed). A Conclude location with an empty `entityId` is a list root (`nilIfEmpty`), as today.
- **Removed inputs.** None — no input is decided or deleted by this PR.
- **Real data.** None — no table or seed drives a rule.
- **Untrusted size.** None — history entries decode through the same `WorkspaceLocation.init(from:)`.

### Schema

None — no catalog change.

### Go core

No engine code changes. `api/ffi/swift_vocabulary_test.go`'s "card naming keys" subtest reads each descriptor static with `descriptorStatic`, which must read the new arguments: the statics are written `PrimaryKindDescriptor(copy: .person, namingPropertyKey: SeededPropertyKey.name, section: .persons, pageSections: ConclusionPageSection.allCases)` (the other three: `pageSections: []`). The regex captures the `section` case, and a "kind sections" subtest *(new)* asserts it equals `workspacelocation.ConclusionSection(kind)` for every `vocabkey.PrimaryKinds()` (the four Conclude cases' raw values are their names). This pins the Swift kind → section map to Go's `sectionByKind`, as `.cursor/rules/macos-client.mdc` asks of a Swift copy of a Go fact.

### FFI

None —

### macOS

```swift
// CatalogQueryKey
enum Kind: Hashable, Sendable, CaseIterable {
    case fixed(Fixed)
    case conclusionList(EvidencePrimaryKind)
    enum Fixed: Hashable, Sendable, CaseIterable { case sourcesList, sourceTypesList /* today's other 22, same order */ }
    static var allCases: [Kind] { Fixed.allCases.map(Kind.fixed) + EvidencePrimaryKind.allCases.map(Kind.conclusionList) }
}
static func conclusionList(project: ProjectKey, kind: EvidencePrimaryKind) -> CatalogQueryKey  // ids: []

// CatalogQueryDescriptor
static func conclusionList<List: ConclusionListKind>(kind: CatalogQueryKey.Kind, list: List.Type) -> CatalogQueryDescriptor

// WorkspaceLocation: WorkspaceLocation(section: kind.descriptor.section, entityId:, pageSection:, ref:, title:)
static func conclusionDetail(_ kind: EvidencePrimaryKind, entityId: String, ref: String, title: String?,
                             pageSection: ConclusionPageSection? = nil) -> WorkspaceLocation

// PlaceRegistry.conclusionSpecs(kind): two Specs
//   list:   presentation .conclusionList(kind), priority 10,
//           matches { $0.section == kind.descriptor.section && $0.entityId == nil },
//           queryKeys [.conclusionList(project:, kind:)], viewIdentity nil
//   detail: presentation .conclusionDetail(kind), priority 20,
//           matches { $0.section == kind.descriptor.section && $0.entityId != nil },
//           queryKeys as today's .personDetail spec, viewIdentity { $0.entityId }

// WorkspaceDestinationHost.destination(for:)
case .conclusionList(let kind):
    kind.listPage(session: session)
        .accessibilityIdentifier("workspace.destination.\(kind.descriptor.section.rawValue)")
case .conclusionDetail(let kind):
    kind.detailPage(session: session, entityId: navigation.currentLocation.entityId ?? "", userID: userID)
        .accessibilityIdentifier("workspace.destination.\(kind.rawValue)Detail")
```

The debug print at `WorkspaceSession.swift:357` prints `place.presentation`. No view changes; states, accessibility and copy are as today.

### Strings

None — no key added or removed. `conclusions.person.gone` moves from `goneNotice(section:)` to `PrimaryKindCopy.person` with its key, default value and comment unchanged, so `Localizable.xcstrings` does not change.

## 7. Steps

**STEP-1 — Kind facts on the descriptor**
Files: `PrimaryKindDescriptor.swift`, `WorkspaceSection.swift`, `ConclusionPageSection.swift`, `L10n.swift` (`PrimaryKindCopy`: `goneNotice` after `researchLabelSubtitle` in the field list and each static; `goneNotice(section:)`), `PrimaryKindDescriptorTests.swift`, `WorkspaceNavigationTests.swift`, `PersonDetailTests.swift`, `api/ffi/swift_vocabulary_test.go` (§6 Go core). Skill: `add-localized-string`.
Do: D-5, D-6, D-7. The descriptor's stored fields, in order: `copy`, `namingPropertyKey`, `section`, `pageSections`. `goneNotice` stays out of `PrimaryKindDescriptorTests.fields` (optional, and three kinds hold nil). Add T-6's section half, T-7, T-8.
Check: `scripts/test.sh swift -only-testing:ProvenenciaTests/PrimaryKindDescriptorTests -only-testing:ProvenenciaTests/PersonDetailTests -only-testing:ProvenenciaTests/WorkspaceNavigationTests -only-testing:ProvenenciaTests/WorkspaceSidebarSectionsTests` passes; `scripts/test.sh go ./api/ffi/...` passes (T-10).

**STEP-2 — A row names its kind; the kind → page map**
Files: `CatalogListMerge.swift`, `ConclusionListPage.swift`, the four `*ListView.swift`, `ConclusionKindPages.swift` *(new)*, `PrimaryKindDescriptorTests.swift`.
Do: D-8 (keep `key(project:)` as a requirement until STEP-3; drop only the `primaryKind` requirement and the four declarations), D-9. Additive: nothing calls the new file yet. Add T-6's list half.
Check: `scripts/test.sh swift -only-testing:ProvenenciaTests/PrimaryKindDescriptorTests -only-testing:ProvenenciaTests/PersonsListTests -only-testing:ProvenenciaTests/OrganizationsListTests` passes with no Swift warning.

**STEP-3 — Places, keys and locations from the kind list (app and tests together)**
Files: `CatalogQueryKey.swift`, `CatalogQueryRegistry.swift`, `WorkspaceLocation.swift`, `PlaceID.swift` (deleted), `WorkspacePresentationID.swift`, `ResolvedPlace.swift`, `PlaceRegistry.swift`, `WorkspaceDestinationHost.swift`, `WorkspaceSession.swift:357`, `ConclusionListPage.swift`, the four `*ListView.swift`, the app callers in §4, and every test file that names an old name. Skills: `add-workspace-place`, `add-workspace-location`, `add-swift-test`.
Do, in one step, because each half breaks the other's build:
1. D-1, D-2, D-10, and D-8's `key(project:)` extension.
2. `conclusionDetail(_:…)`; the four builders deleted; the list kinds' `location(_:orders:)` pass `primaryKind`; the app callers move.
3. D-3, D-4, D-11, D-12; the host as in §6; the four typealiases deleted.
4. Tests, from the repo root, then the compiler-led edits of D-13 (`sourceDetail` → `sourcePage`, `sourceTypesDetail` → `sourceTypePage` where a `placeID` was compared):

```bash
for k in person:persons event:events place:places organization:organizations; do
  one=${k%%:*}; list=${k##*:}List
  perl -0pi -e "s/\.${one}Detail\((\s*)entityId:/'.conclusionDetail(' . (\$1 eq '' ? '.${one}, ' : \"\$1.${one},\$1\") . 'entityId:'/ge;
                s/\.${list}\(project: ((?:[^()]|\([^()]*\))*)\)/.conclusionList(project: \$1, kind: .${one})/g;
                s/\.${one}Detail\b(?!\()/.conclusionDetail(.${one})/g;
                s/\.${list}\b(?!\()/.conclusionList(.${one})/g" $(rg -l "${one}Detail|${list}" macos/ProvenenciaTests)
done
perl -pi -e 's/\.placeID\b/.presentation/g; s/allPlaceIDs\(\)/allPresentations()/g; s/registryCoversAllPlaceIDs/registryCoversEveryPresentation/g' $(rg -l '\.placeID\b|allPlaceIDs' macos/ProvenenciaTests)
```

A bare `.personsList` (and its siblings) becomes `.conclusionList(.person)`, which is right for both a `Kind` and a presentation, as the two cases share their spelling. `CitationComposerModelTests`' local `placeID` constant is not touched. Then rewrite `registryCoversEveryPresentation` (T-3) and the host tests' per-kind lines (T-4) as loops over `EvidencePrimaryKind.allCases`, delete the `destinationKind` assertions, and add T-1, T-5, T-9.
Check: this prints no hit (85 at the planning base), and `scripts/test.sh swift` passes with no Swift warning:

```bash
rg 'personDetail|eventDetail|placeDetail|organizationDetail|personsList|eventsList|placesList|organizationsList|PlaceID' macos/App
```

**STEP-4 — Docs and version**
Files: `.agents/skills/add-seeded-vocabulary/SKILL.md` ("Adding a primary kind", the "A Conclusion list (Swift)" row); `.agents/skills/add-workspace-place/SKILL.md` (Checklist :36–38, §2 :83–96, §3 `Kind` line, :91, :183, :205); `.agents/skills/add-workspace-location/SKILL.md` (:66–70, :120); `.cursor/rules/macos-client.mdc` (:20, per **Rules this plan bends**); the doc comments of `PrimaryKindDescriptor`, `L10n.PrimaryKindCopy` (`L10n.swift:102`), `CatalogQueryKey` (:3–5), `ConclusionListKind`, the four `*ListView.swift` headers, `ConclusionPageSection.offered(by:)`, `WorkspaceSection.primaryKind`; `VERSION`, `core/version.go`, `MARKETING_VERSION` (Debug and Release); `docs/deployment-plan/spike-20/completed.md`; `docs/deployment-plan/spike-20/deployment-plan.md` (map row); this plan (status).
Do: the Swift row of "Adding a primary kind" reads: "A primary kind in Swift: an `EvidencePrimaryKind` case; a `L10n.PrimaryKindCopy` static; a `PrimaryKindDescriptor` arm (copy, `section`, `pageSections`); a `PVKindColorSet` case; a `WorkspaceSection` case; a `CatalogConclusionRow` conformance naming its kind; a `ConclusionListKind`; a detail view; its two arms in `ConclusionKindPages.swift`. Places, presentations, list keys and locations follow from `allCases`." The descriptor's and `PrimaryKindCopy`'s comments and `add-workspace-place` :183 link to that row instead of restating it. `add-workspace-place` names the test `registryCoversEveryPresentation` and teaches one place identity (`WorkspacePresentationID` + spec) and `Kind.Fixed`; :91 and `add-workspace-location` :120 say "the `.conclusionDetail` spec" and "the kind's `pageSections`". Each comment listed states what is now true.
Check: `scripts/lint.sh` prints `lint: PASS`; `scripts/test.sh go ./core/...` passes (the version check).

Commits: one per step. The subject is one full imperative sentence ending in a period, like "Build the record places from the kind list."

## 8. Tests

| ID | Layer | File · test | Case: input → expected | Covers |
| --- | --- | --- | --- | --- |
| T-1 | Swift | `PlaceRegistryTests` `conclusionPlacesComeFromTheKindList` *(new)* | For each kind: `.sectionRoot(kind.descriptor.section)` → `.conclusionList(kind)`, keys `[.conclusionList(project:, kind:)]`, identity nil; `.conclusionDetail(kind, entityId: "e1", ref: "R-1", title: nil)` → `.conclusionDetail(kind)`, keys `[.conclusionDetail(project:, entityId: "e1")]`, identity `"e1"` | AC-1.1, AC-1.2, D-11 |
| T-2 | Swift | `PlaceRegistryTests` Person section key tests (:329–370), substituted | Family → `conclusionDetail` + `personFamily`; Sources → + `personClaims`, `personRecordLinks`, `sourceTypesList` | AC-1.3 |
| T-3 | Swift | `PlaceRegistryTests.registryCoversAllPlaceIDs`, renamed `registryCoversEveryPresentation` | Its `switch` keeps the fixed presentations' locations; a loop adds both places of each kind; each location resolves to its presentation; `allPresentations()` has no duplicate and contains `.conclusionList(k)` and `.conclusionDetail(k)` for every kind | D-3, D-12 |
| T-4 | Swift | `WorkspaceDestinationHostTests` (:115–172) | For each kind the list root and detail resolve to `.conclusionList(kind)` / `.conclusionDetail(kind)`; `registry.allPresentations().count == 17` | AC-1.1, AC-1.2 |
| T-5 | Swift | `CatalogQueryRegistryTests.conclusionListKeysNameTheirKind` *(new)* | For each kind: `.conclusionList(project:, kind:)` has kind `.conclusionList(kind)` and no ids, `Kind.allCases` contains it, its descriptor's `kind` equals it; `Kind.allCases.count == Kind.Fixed.allCases.count + EvidencePrimaryKind.allCases.count` | D-1, D-10 |
| T-6 | Swift | `PrimaryKindDescriptorTests.eachKindHasItsOwnSectionAndList` *(new)* | For each kind `kind.descriptor.section.primaryKind == kind` and `kind.listKind.primaryKind == kind`; the four sections are distinct; `.sources`, `.sourceTypes`, `.metadata`, `.properties` have nil | AC-3.2, D-5, D-8 |
| T-7 | Swift | `PersonDetailTests.eachKindSuppliesItsGoneLine` | Adds `.organizations` → `conclusionDetailsNotFound`; Person line unchanged | AC-1.4, D-7 |
| T-8 | Swift | `WorkspaceNavigationTests.sectionsOfferedPerKind` | `.organizations` joins the empty list | D-6 |
| T-9 | Swift | `WorkspaceNavigationTests.storedRecordLocationsKeepTheirPlace` *(new)* | The four JSON entries of AC-2.1 and AC-2.2, written as literals → equal locations and presentations; each kind's `.conclusionDetail` encodes `section` as `persons` / `events` / `places` / `organizations` | AC-2.1, AC-2.2, AC-2.3 |
| T-10 | Go | `api/ffi/swift_vocabulary_test.go` `TestSwiftVocabularyMatchesGo` "card naming keys" (regex widened) and "kind sections" *(new)* | Swift `section: .persons` for `person` (and the other three) → equals `workspacelocation.ConclusionSection`; a static the regex cannot read fails | AC-3.2, D-5 |

Must stay green: everything `scripts/gate.sh` runs. Most likely to break: `WorkspaceSessionTests`, `CatalogListMergeTests`, `CatalogQueryRegistryTests` and `WorkspaceToolbarBreadcrumbTests` (substituted call sites).

## 9. Definition of done

```
- [ ] Every AC in §2 is true: test name or manual check line for each
- [ ] Every T-# in §8 exists and passes
- [ ] scripts/lint.sh prints lint: PASS before the implementer reports; the orchestrator's gate.sh --no-perf run, beside review, prints gate: PASS (no perf) (gofmt, go vet, go test, go-verify, Xcode tests with no Swift warning, catalog and plan-doc checks); the orchestrator's one full run on the head merged with main prints gate: PASS (go-perf runs when the branch changes `api/`, `core/` (`core/version.go` aside), `go.mod`, `go.sum`, or the scripts the perf run goes through (`scripts/perf.sh`, `scripts/perf-report.py`, `scripts/test.sh`, `scripts/lib/checks.sh`))
- [ ] No Out line was implemented; no code outside §4 / §6 was refactored
- [ ] New user-facing copy is in L10n + Localizable.xcstrings; no stale strings left (this PR adds none; the catalog is unchanged)
- [ ] Sweep: each renamed or deleted name `rg`'d by its old, qualified name across `.agents/`, `.cursor/rules/`, `docs/*.md` and `L10n.swift` with no hit left (`PlaceID` and `.placeID` as whole words, `allPlaceIDs`, `registryCoversAllPlaceIDs`, `WorkspaceDestinationKind`, `destinationKind`, `WorkspaceLocation.personDetail` and its three siblings, `CatalogQueryKey.personsList` and its three siblings, `PersonsListView` and its three siblings, the `.personDetail` spec); `scripts/check-guidance-names.py` passes (lint.sh runs it)
- [ ] STEP-3's old-names rg prints no hit under macos/App
- [ ] `rg "WorkspaceSection.primaryKind|ConclusionListKind.primaryKind" .cursor/rules .agents docs/*.md`: every hit says what is now true
- [ ] Every row of **Rules this plan bends** has the user's answer, and its rule is updated (none)
- [ ] UI matches the brief inventory; no new kit primitive unless the brief marks it New (no brief: no chrome change)
- [ ] Version bump: patch (VERSION, core/version.go, MARKETING_VERSION together), in STEP-4
- [ ] This plan: Status → Landed in #N (date); a Landed note lists every difference from the plan
- [ ] deployment-plan.md: map row status; completed.md: one short paragraph of what shipped
- [ ] Brief moved to spike-N/design/archive/ and spike-N/design/README.md updated (if gated) — not gated
- [ ] Domain doc updated if a rule in docs/*.md changed: none; the skills in STEP-4 are updated
- [ ] PR description: what shipped, AC evidence, deviations, manual check
```

## 10. Manual check

On a project with at least one Person (with a Family), an Event, a Place and an Organization:

1. Click People, Events, Places and Organizations in the sidebar in turn: each list shows as before. Open one record from each: each page shows as before, with the same crumbs.
2. On the Person page, open Family, then Timeline, then Sources. Press Back three times: the Person page returns to Timeline, Family, then Vitals.
3. Open the Back menu: each row reads as before.
4. Quit and relaunch: the app reopens on the last page, and Back walks the same entries.
5. Open an Organization page, delete its last record on the graph so the Organization goes, then return to the page with Back: the page leaves with the notice it gave before this PR.
6. AC-3.1: run STEP-3's old-names `rg` from the repo root: it prints no hit.

## 11. Risks and stop conditions

| Risk | Mitigation |
| --- | --- |
| Opening `any ConclusionListKind.Type` warns or fails under strict concurrency in Swift 5 mode | Stop condition below |
| A substituted test hides a behavior change | D-13: a test that needs more than the substitutions and the compiler-led edits is a Stop condition |

**Stop and report if:**

- Opening `kind.listKind` in `CatalogQueryDescriptor.conclusionList(kind:list:)` or `listPage(session:)` does not compile, or compiles with a Swift warning (D-9, D-10).
- A test needs a change other than D-13's to pass.
- A location of any kind resolves to a different presentation, view identity or key list than at the planning base.
- `Localizable.xcstrings` changes when the project builds (D-7).
- Two specs share a presentation (T-3).

## 12. Open questions

None.

## 13. PR

**Title:** S20-12 — Record places come from the kind list
**Body:** objective in one sentence; what shipped against each US; AC evidence; deviations from the plan; manual check; `Plan: docs/deployment-plan/spike-20/prs/S20-12-record-places-kind-list.md`.
