# S20-12 — Record places come from the kind list

**Status:** Draft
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

The People, Events, Places and Organizations lists and record pages are wired today by about fifteen hand-kept entries per kind across eight Swift files. This PR makes each of those a single entry built from `EvidencePrimaryKind.allCases`: one list place and one detail place, parameterized by kind, whose facts come from the kind's `PrimaryKindDescriptor`. A fifth kind then costs a descriptor arm and its pages, and the compiler names every arm it still lacks.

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
| AC-2.1 | A stored entry `{"section":"persons","entityId":"per-1","ref":"PER-1"}` | It decodes equal to `.conclusionDetail(.person, entityId: "per-1", ref: "PER-1", title: nil)` and resolves to place `.conclusionDetail(.person)` |
| AC-2.2 | Stored entries `{"section":"events"}`, `{"section":"places","entityId":"plc-1"}`, `{"section":"organizations","entityId":"org-1"}` | They resolve to `.conclusionList(.event)`, `.conclusionDetail(.place)` and `.conclusionDetail(.organization)` |
| AC-2.3 | A location built in code is encoded and decoded | The JSON's `section` is the same string as today (`persons`, `events`, `places`, `organizations`) |

**US-3.** As a contributor adding a primary kind, I give the kind a descriptor arm and its two pages, and no place, presentation, query key or location needs a new case.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-3.1 | `rg "personDetail\|eventDetail\|placeDetail\|organizationDetail\|personsList\|eventsList\|placesList\|organizationsList" macos/App` | No hit |
| AC-3.2 | For each kind, its descriptor's `section` | Each kind has its own section, and `section.primaryKind` reads back that kind |

## 3. Scope

| In | Covered by |
| --- | --- |
| `PrimaryKindDescriptor` gains `section` and `pageSections`; `WorkspaceSection.primaryKind` reads them | STEP-1, AC-3.2 |
| `PrimaryKindCopy` gains `goneNotice`; `L10n.Conclusions.goneNotice(section:)` reads it | STEP-1, AC-1.4 |
| `ConclusionPageSection.offered(by:)` reads the descriptor | STEP-1, AC-1.3 |
| `CatalogQueryKey.Kind.conclusionList(EvidencePrimaryKind)` and one `conclusionList(project:kind:)` factory replace the four list kinds | STEP-2 |
| `WorkspaceLocation.conclusionDetail(_:entityId:ref:title:pageSection:)` replaces the four detail builders | STEP-3, AC-2.1–2.3 |
| `PlaceID` and `WorkspacePresentationID` `.conclusionList(kind)` / `.conclusionDetail(kind)`; the registry's eight specs built from `allCases` | STEP-4, AC-1.1–1.3, AC-2.2 |
| The destination host mounts the kind's list and page through one file of kind arms | STEP-5, AC-1.1, AC-1.2 |
| Callers and tests move to the new names | STEP-6, AC-3.1 |
| `add-seeded-vocabulary`, `add-workspace-place`, `add-workspace-location` and the descriptor's comment say so | STEP-7 |

| Out | Home |
| --- | --- |
| Pages waiting for a Wide frame | [`docs/ideas/wide-layout.md`](../../../ideas/wide-layout.md) |
| `WorkspaceSection`'s four Conclude cases and their `label` / `glyph` / `isListRoot` arms: the section ids are stored in history and sent by the engine | not planned |
| `ConclusionListKind.identifierRoot` and the detail views' `pageIdentifier` strings | not planned (page parts stay on the page types, per the map) |
| The list summaries in Go | S20-13 |
| The event title rule | S20-14 |
| A guard test for Go per-kind tables | S20-17Q |
| `add-seeded-vocabulary`'s Go rows (`LayerMatch`, shortlist, connect rules) | S20-15Q, S20-17Q |

## 4. Current state

| Area | Where | Today |
| --- | --- | --- |
| Kind descriptor | `macos/App/Features/Workspace/Session/PrimaryKindDescriptor.swift` `PrimaryKindDescriptor`, `EvidencePrimaryKind.descriptor` | Holds copy and the naming Property only; its comment lists four edits for a new kind, a stale checklist |
| Section → kind | `macos/App/Features/Workspace/WorkspaceSection.swift` `primaryKind` | A hand switch; the reverse map (kind → section) is in four `WorkspaceLocation` builders |
| Page sections | `macos/App/Features/Workspace/ConclusionPageSection.swift:48` `offered(by:)` | `section.primaryKind == .person ? allCases : []` (L14) |
| Gone notice | `macos/App/Platform/L10n.swift:10871` `L10n.Conclusions.goneNotice(section:)` | Switches on `.persons`, defaults to `L10n.Errors.conclusionDetailsNotFound` (L14). Read at `ConclusionPageSectionHost.swift:161` and `ConclusionDetailPage.swift:349` |
| Kind copy | `L10n.swift:105` `L10n.PrimaryKindCopy` | No gone line |
| Place ids | `macos/App/Features/Workspace/Session/PlaceID.swift`, `macos/App/Features/Workspace/Session/WorkspacePresentationID.swift` | Eight per-kind cases each; synthesized `CaseIterable` |
| Registry | `Session/PlaceRegistry.swift:174–248` `specs` | Eight hand specs; only `.personDetail` adds `openPageSection?.reads(…)`, which is empty for the other kinds |
| Host | `Features/Workspace/WorkspaceDestinationHost.swift:116–139` `destination(for:)`, `:153` `destinationKind(for:)`, `:176` `WorkspaceDestinationKind` | Eight arms and four mirror arms; `destinationKind` is read only by `WorkspaceDestinationHostTests` |
| Query keys | `Session/CatalogQueryKey.swift:67–70` `Kind`, `:163–169` factories; `Session/CatalogQueryRegistry.swift:566–573` descriptor arms; `:111` `CatalogQueryDescriptor.conclusionList(kind:row:primaryKind:)` | Four kinds, four factories, four arms naming each row type |
| List kinds | `Features/Conclusions/ConclusionListPage.swift:41` `ConclusionListKind` (`Row: CatalogListRow & Equatable`, `key(project:)`); `PersonsListView.swift`, `EventsListView.swift`, `PlacesListView.swift`, `OrganizationsListView.swift` | Each declares its own `key(project:)` and a `*ListView` typealias the host alone uses; each `location(_:)` calls its kind's builder |
| Locations | `Features/Workspace/WorkspaceLocation.swift:228–246` | `personDetail`, `eventDetail`, `placeDetail`, `organizationDetail`; only the first takes `pageSection` |
| Other app callers | `ReconciledValueRowModel.swift:276, :285`; `PlaceRelationshipRow.swift:51`; `PersonSourcesSection.swift:559`; `PersonDetailNoticePreviews.swift:44` | Call the per-kind builders |
| Detail views | `PersonDetailView`, `EventDetailView`, `PlaceDetailView`, `OrganizationDetailView` | Each `init(session:entityId:userID:)`; unchanged by this PR |
| Tests | `PlaceRegistryTests` (`registryCoversAllPlaceIDs` :266, detail key tests :320–386, identity :434); `WorkspaceDestinationHostTests` (:115–130, :150–172); `CatalogQueryRegistryTests` (`everyKindHasOneDescriptor` :589); `PersonDetailTests.eachKindSuppliesItsGoneLine` :70; `WorkspaceNavigationTests.sectionsOfferedPerKind` :1416; `WorkspaceSidebarSectionsTests.sectionGlyphsMatchTheBoard` :84; about 100 call sites of the per-kind builders and 30 of the list key factories across `ProvenenciaTests` | Name the per-kind cases |

**Precedent.** `CatalogQueryKey.usedBy(project:kind:)` is one query kind for every vocabulary kind; copy its factory shape. `ConclusionListKind.title` already reads `primaryKind.descriptor.copy.sectionTitle`; copy that read for every new kind fact.

## 5. Decisions

| ID | Decision | Why | Rejected |
| --- | --- | --- | --- |
| D-1 | `PlaceID`, `WorkspacePresentationID` and `CatalogQueryKey.Kind` each replace their per-kind cases with a case that carries an `EvidencePrimaryKind`, and write `allCases` by hand: the fixed cases in declaration order, then `EvidencePrimaryKind.allCases.map(…)` | The map's shape; Swift synthesizes `CaseIterable` only without payloads | One payload-free `conclusionList` query kind with the kind as an id, as `usedBy` does — the four lists cache four row types, and a descriptor has one |
| D-2 | `WorkspaceSection` keeps its four Conclude cases. The descriptor holds `section`; `WorkspaceSection.primaryKind` becomes `EvidencePrimaryKind.allCases.first { $0.descriptor.section == self }` | The section ids are stored in history and sent by the engine (`core/workspacelocation`); one map, held by the descriptor | A `.conclusion(kind)` section — breaks `String` raw values and every stored entry |
| D-3 | Kind facts on the descriptor are plain values: `section: WorkspaceSection`, `pageSections: [ConclusionPageSection]` (Person: `ConclusionPageSection.allCases`; the rest `[]`), and `copy.goneNotice` | Working rule (Batch 6): place facts go on `PrimaryKindDescriptor` | — |
| D-4 | The link from a kind to its page types is one file, `Features/Conclusions/ConclusionKindPages.swift` *(new)*: an `EvidencePrimaryKind` extension with an exhaustive `listKind: any ConclusionListKind.Type` and an exhaustive `@MainActor @ViewBuilder detailPage(session:entityId:userID:)` | Swift needs a static type per page; an exhaustive switch fails to compile on a new kind, as `descriptor` does. Kept off the `Sendable` descriptor so it stays plain data | A stored metatype on the descriptor (a concurrency warning risk under strict concurrency); a new per-kind protocol (barred by the Batch 6 rule) |
| D-5 | The query registry's `.conclusionList(let kind)` arm opens `kind.listKind` through `CatalogQueryDescriptor.conclusionList(kind:list:)`, which takes `List.Row` and `List.primaryKind`. `ConclusionListKind.Row` tightens to `CatalogConclusionRow` | The list type already names its row; no second kind → row map | A `switch` on kind in the registry — a second copy of D-4's map |
| D-6 | The host mounts a list through `EvidencePrimaryKind.listPage(session:) -> AnyView` *(new, in the D-4 file)*, which opens `listKind`; a detail through `detailPage`. Accessibility ids: `"workspace.destination.\(kind.descriptor.section.rawValue)"` and `"workspace.destination.\(kind.rawValue)Detail"` | One `AnyView` at the destination root, which already resets on `viewIdentity`; the ids read as today (AC-1.1, AC-1.2) | A second exhaustive switch naming the four list views — a copy of `listKind` |
| D-7 | `ConclusionListKind.key(project:)` stops being a requirement: an extension returns `.conclusionList(project: project, kind: primaryKind)` | The key follows from `primaryKind` | — |
| D-8 | The detail spec warms `[.conclusionDetail] + openPageSection reads` for every kind | The other kinds offer no section, so their keys are unchanged (AC-1.3) | A per-kind branch |
| D-9 | `goneNotice(section:)` keeps its signature and returns `section.primaryKind?.descriptor.copy.goneNotice ?? L10n.Errors.conclusionDetailsNotFound`. Person's copy holds the existing `conclusions.person.gone` resource with its key, default value and comment unchanged; the other three hold `L10n.Errors.conclusionDetailsNotFound` | No string or catalog change; the two callers stay | — |
| D-10 | `WorkspaceDestinationKind`'s four Conclude cases become `.conclusion(EvidencePrimaryKind)` | It mirrors the host for tests; kept, not widened | Deleting it — out of this PR's job |
| D-11 | Test call sites move by text substitution (STEP-6), with no other test edits | The PR changes names, not behavior: a test that needs more than a rename is a Stop condition | — |

**Rules this plan bends.** None.

## 6. Design

### Codebase fit

| New *(this PR adds)* | Kind | Closest existing | Why not reuse or extend it |
| --- | --- | --- | --- |
| `PrimaryKindDescriptor.section`, `.pageSections` *(new)* | field | `PrimaryKindDescriptor.namingPropertyKey` | Extends it |
| `L10n.PrimaryKindCopy.goneNotice` *(new)* | field | `PrimaryKindCopy.researchLabelSubtitle` | Extends it; the resources exist |
| `PlaceID.conclusionList(_)`, `.conclusionDetail(_)` *(new)* | case | the eight per-kind `PlaceID` cases | Replace them |
| `WorkspacePresentationID.conclusionList(_)`, `.conclusionDetail(_)` *(new)* | case | the eight per-kind `WorkspacePresentationID` cases | Replace them |
| `CatalogQueryKey.Kind.conclusionList(_)` *(new)* and `CatalogQueryKey.conclusionList(project:kind:)` *(new)* | case, factory | the four list kinds; `usedBy(project:kind:)` | Replace the four; shaped as `usedBy` |
| `CatalogQueryDescriptor.conclusionList(kind:list:)` | func | `conclusionList(kind:row:primaryKind:)` | The same function with its two type parameters read from `List` |
| `WorkspaceLocation.conclusionDetail(_:entityId:ref:title:pageSection:)` *(new)* | func | `personDetail(entityId:ref:title:pageSection:)` | Replaces the four |
| `PlaceRegistry` `conclusionSpecs(_:)` *(new, private)* | func | the eight specs | Builds the two specs of one kind |
| `Features/Conclusions/ConclusionKindPages.swift` *(new)*: `EvidencePrimaryKind.listKind`, `.listPage(session:)`, `.detailPage(session:entityId:userID:)` | file | `PrimaryKindDescriptor.swift` `descriptor` | D-4 |
| `WorkspaceDestinationKind.conclusion(_)` *(new)* | case | its four cases | Replaces them |

**Builds on.** `PrimaryKindDescriptor` and `EvidencePrimaryKind.descriptor`; `ConclusionListKind`; the `usedBy` key shape; `PlaceRegistry`'s spec list.
**Deletes.** The eight per-kind `PlaceID` and `WorkspacePresentationID` cases; the four `CatalogQueryKey.Kind` list cases, their four factories and four descriptor arms; `CatalogQueryDescriptor.conclusionList(kind:row:primaryKind:)`; the eight specs; the host's eight arms and four mirror arms; `WorkspaceLocation.personDetail`, `.eventDetail`, `.placeDetail`, `.organizationDetail`; the four `key(project:)` implementations and the requirement; the typealiases `PersonsListView`, `EventsListView`, `PlacesListView`, `OrganizationsListView` (the host was their one reader); the `switch` in `goneNotice(section:)`; the `switch` in `WorkspaceSection.primaryKind`; `WorkspaceDestinationKind`'s four Conclude cases.
**Next adds.** A fifth kind: an `EvidencePrimaryKind` case, a descriptor arm (copy, section, page sections), a `WorkspaceSection` case, a `ConclusionListKind`, a detail view, and two arms in `ConclusionKindPages.swift`. S20-15Q's table rewrite builds on STEP-7's row.

### Reach

None — no new path into existing code, no new state reachable: every location maps to the same view and keys as before.

### Scale

None — no write, list or loop changes. `WorkspaceSection.primaryKind` searches four kinds.

### Edges

- **Assumptions.** `PlaceRegistry.resolve` takes the first spec by priority; the new specs keep 10 (list) and 20 (detail) and match on `section` and `entityId` exactly as before (T-1, T-2). `primaryKind` assumes each kind's section is distinct (T-6). The hand-written `allCases` assume every fixed case is listed: T-3 holds `PlaceID.allCases` to the registry, and T-5 holds `CatalogQueryKey.Kind.allCases` to the descriptors.
- **Neighbors.** A Source, Source type, Metadata or Properties location resolves as before (`PlaceRegistryTests` cases unchanged). A Conclude location with an empty `entityId` is a list root (`nilIfEmpty`), as today.
- **Removed inputs.** None — no input is decided or deleted by this PR.
- **Real data.** None — no table or seed drives a rule.
- **Untrusted size.** None — history entries decode through the same `WorkspaceLocation.init(from:)`.

### Schema

None — no catalog change.

### Go core

None — Swift only.

### FFI

None —

### macOS

Sketches (exact signatures; bodies follow the precedent named):

```swift
// PrimaryKindDescriptor
let section: WorkspaceSection
let pageSections: [ConclusionPageSection]

// CatalogQueryKey
enum Kind: Hashable, Sendable, CaseIterable { …; case conclusionList(EvidencePrimaryKind); … static var allCases: [Kind] { … } }
static func conclusionList(project: ProjectKey, kind: EvidencePrimaryKind) -> CatalogQueryKey  // ids: []

// CatalogQueryDescriptor
static func conclusionList<List: ConclusionListKind>(kind: CatalogQueryKey.Kind, list: List.Type) -> CatalogQueryDescriptor

// WorkspaceLocation
static func conclusionDetail(_ kind: EvidencePrimaryKind, entityId: String, ref: String, title: String?,
                             pageSection: ConclusionPageSection? = nil) -> WorkspaceLocation

// ConclusionKindPages.swift (new)
extension EvidencePrimaryKind {
    var listKind: any ConclusionListKind.Type        // one arm per kind: PersonsList.self, …
    @MainActor func listPage(session: WorkspaceSession) -> AnyView
    @MainActor @ViewBuilder func detailPage(session: WorkspaceSession, entityId: String, userID: String) -> some View
}
```

`PlaceID.allCases` and `WorkspacePresentationID.allCases` keep today's order: the fixed cases, then for each kind its list case and its detail case. No view changes; states, accessibility and copy are as today.

### Strings

None — no key added or removed. `conclusions.person.gone` moves from `goneNotice(section:)` to `PrimaryKindCopy.person` with its key, default value and comment unchanged, so `Localizable.xcstrings` does not change.

## 7. Steps

**STEP-1 — Kind facts on the descriptor**
Files: `PrimaryKindDescriptor.swift`, `WorkspaceSection.swift`, `ConclusionPageSection.swift`, `L10n.swift` (`PrimaryKindCopy`, `goneNotice(section:)`), `PrimaryKindDescriptorTests.swift`, `WorkspaceNavigationTests.swift`, `PersonDetailTests.swift`. Skill: `add-localized-string`.
Do: D-2, D-3, D-9. Keep `goneNotice` out of `PrimaryKindDescriptorTests.fields` (three kinds share one resource). Add T-6, T-7, T-8.
Check: `scripts/test.sh swift -only-testing:ProvenenciaTests/PrimaryKindDescriptorTests -only-testing:ProvenenciaTests/PersonDetailTests -only-testing:ProvenenciaTests/WorkspaceNavigationTests -only-testing:ProvenenciaTests/WorkspaceSidebarSectionsTests` passes.

**STEP-2 — One query kind for the four lists**
Files: `CatalogQueryKey.swift`, `CatalogQueryRegistry.swift`, `ConclusionListPage.swift`, the four `*ListView.swift`, `CatalogQueryRegistryTests.swift`. Skill: `add-workspace-place`.
Do: D-1 for `Kind`, D-5, D-7. Add T-5.
Check: the project builds; `scripts/test.sh swift -only-testing:ProvenenciaTests/CatalogQueryRegistryTests` passes after the list-key renames in that file.

**STEP-3 — One detail location builder**
Files: `WorkspaceLocation.swift`, the four `*ListView.swift` (`location(_:orders:)` passes `primaryKind`), `ReconciledValueRowModel.swift`, `PlaceRelationshipRow.swift`, `PersonSourcesSection.swift`, `PersonDetailNoticePreviews.swift`. Skill: `add-workspace-location`.
Do: add `conclusionDetail(_:…)` as `WorkspaceLocation(section: kind.descriptor.section, entityId:, pageSection:, ref:, title:)`; delete the four builders; move the app callers.
Check: the app target builds.

**STEP-4 — Places and presentations from the kind list**
Files: `PlaceID.swift`, `WorkspacePresentationID.swift`, `PlaceRegistry.swift`. Skill: `add-workspace-place`.
Do: D-1 for both enums, D-8; `specs` is the fixed specs `+ EvidencePrimaryKind.allCases.flatMap(Self.conclusionSpecs)`.
Check: the app target builds.

**STEP-5 — The host mounts the kind's pages**
Files: `ConclusionKindPages.swift` *(new)*, `WorkspaceDestinationHost.swift`, the four `*ListView.swift` (typealias deleted).
Do: D-4, D-6, D-10.
Check: the app target builds with no warning.

**STEP-6 — Tests move to the new names**
Files: every file under `macos/ProvenenciaTests` that names an old builder, key factory, place or presentation. Skill: `add-swift-test`.
Do: D-11. Substitutions: `.personDetail(entityId:` → `.conclusionDetail(.person, entityId:` (and `event`, `place`, `organization`); `CatalogQueryKey.personsList(project: X)` and `.personsList(project: X)` → `.conclusionList(project: X, kind: .person)` (and the other three); place and presentation cases `.personsList` / `.personDetail` → `.conclusionList(.person)` / `.conclusionDetail(.person)` in `PlaceRegistryTests` and `WorkspaceDestinationHostTests`. Rewrite `registryCoversAllPlaceIDs`' switch and `WorkspaceDestinationHostTests` :115–130 as loops over `EvidencePrimaryKind.allCases` (T-3, T-4). Add T-1, T-2.
Check: `rg "personDetail|eventDetail|placeDetail|organizationDetail|personsList|eventsList|placesList|organizationsList" macos` prints no hit (AC-3.1); `scripts/test.sh swift` passes.

**STEP-7 — Docs**
Files: `.agents/skills/add-seeded-vocabulary/SKILL.md` ("Adding a primary kind" table, the "A Conclusion list (Swift)" row), `.agents/skills/add-workspace-place/SKILL.md` (:91, :183), `.agents/skills/add-workspace-location/SKILL.md` (:120), `PrimaryKindDescriptor.swift`'s doc comment, `completed.md`, `deployment-plan.md` (map row), this plan (status).
Do: the Swift row reads: "A primary kind in Swift: an `EvidencePrimaryKind` case; a `PrimaryKindDescriptor` arm (copy, `section`, `pageSections`); a `WorkspaceSection` case; a `ConclusionListKind` whose row conforms to `CatalogConclusionRow`; a detail view; its two arms in `ConclusionKindPages.swift`. Places, presentations, list keys and locations follow from `allCases`." `add-workspace-place` :183 and the descriptor's comment link to that row instead of restating it; :91 and `add-workspace-location` :120 say "the `.conclusionDetail` spec" and "the kind's `pageSections`".
Check: `scripts/lint.sh` prints `lint: PASS`.

Commits: one per behavior. The subject is one full imperative sentence ending in a period, like "Build the record places from the kind list."

## 8. Tests

| ID | Layer | File · test | Case: input → expected | Covers |
| --- | --- | --- | --- | --- |
| T-1 | Swift | `PlaceRegistryTests` `conclusionPlacesComeFromTheKindList` *(new)* | For each kind: `.sectionRoot(kind.descriptor.section)` → `.conclusionList(kind)`, keys `[.conclusionList(project:, kind:)]`, identity nil; `.conclusionDetail(kind, entityId: "e1", ref: "R-1", title: nil)` → `.conclusionDetail(kind)`, keys `[.conclusionDetail(project:, entityId: "e1")]`, identity `"e1"` | AC-1.1, AC-1.2, D-8 |
| T-2 | Swift | `PlaceRegistryTests` the Person section key tests (:330–370) renamed | Family → `conclusionDetail` + `personFamily`; Sources → + `personClaims`, `personRecordLinks`, `sourceTypesList` | AC-1.3 |
| T-3 | Swift | `PlaceRegistryTests.registryCoversAllPlaceIDs` | `Set(registry.allPlaceIDs()) == Set(PlaceID.allCases)`; each id resolves from a location built for it | D-1 |
| T-4 | Swift | `WorkspaceDestinationHostTests` (:115–172) | For each kind the list root and detail resolve to `.conclusionList(kind)` / `.conclusionDetail(kind)` and `destinationKind` is `.conclusion(kind)`; `WorkspacePresentationID.allCases.count == 17` | AC-1.1, AC-1.2, D-10 |
| T-5 | Swift | `CatalogQueryRegistryTests.conclusionListKeysNameTheirKind` *(new)* | For each kind: `.conclusionList(project:, kind:)` has kind `.conclusionList(kind)` and no ids, `CatalogQueryKey.Kind.allCases` contains it, and its descriptor's `kind` equals it; `everyKindHasOneDescriptor` still passes | D-1, D-5 |
| T-6 | Swift | `PrimaryKindDescriptorTests.eachKindHasItsOwnSection` *(new)* | For each kind `kind.descriptor.section.primaryKind == kind`; the four sections are distinct; `.sources`, `.sourceTypes`, `.metadata`, `.properties` have nil | AC-3.2, D-2 |
| T-7 | Swift | `PersonDetailTests.eachKindSuppliesItsGoneLine` | Adds `.organizations` → `conclusionDetailsNotFound`; Person line unchanged | AC-1.4, D-9 |
| T-8 | Swift | `WorkspaceNavigationTests.sectionsOfferedPerKind` | `.organizations` joins the empty list | D-3 |
| T-9 | Swift | `WorkspaceNavigationTests.storedRecordLocationsKeepTheirPlace` *(new)* | The four JSON entries of AC-2.1 and AC-2.2, written as literals → equal locations and places; each kind's `.conclusionDetail` encodes `section` as `persons` / `events` / `places` / `organizations` | AC-2.1, AC-2.2, AC-2.3 |

Must stay green: everything `scripts/gate.sh` runs. Most likely to break: `WorkspaceSessionTests`, `CatalogListMergeTests` and `WorkspaceToolbarBreadcrumbTests` (renamed call sites).

## 9. Definition of done

```
- [ ] Every AC in §2 is true: test name or manual check line for each
- [ ] Every T-# in §8 exists and passes
- [ ] scripts/lint.sh prints lint: PASS before the implementer reports; the orchestrator's gate.sh --no-perf run, beside review, prints gate: PASS (no perf) (gofmt, go vet, go test, go-verify, Xcode tests with no Swift warning, catalog and plan-doc checks); the orchestrator's one full run on the head merged with main prints gate: PASS (go-perf runs when the branch changes `api/`, `core/` (`core/version.go` aside), `go.mod`, `go.sum`, or the scripts the perf run goes through (`scripts/perf.sh`, `scripts/perf-report.py`, `scripts/test.sh`, `scripts/lib/checks.sh`))
- [ ] No Out line was implemented; no code outside §4 / §6 was refactored
- [ ] New user-facing copy is in L10n + Localizable.xcstrings; no stale strings left (this PR adds none; the catalog is unchanged)
- [ ] Sweep: each renamed or deleted name `rg`'d by its old, qualified name across `.agents/`, `.cursor/rules/`, `docs/*.md` and `L10n.swift` with no hit left (`WorkspaceLocation.personDetail` and its three siblings, `CatalogQueryKey.personsList` and its three siblings, `PersonsListView` and its three siblings, `.personDetail` spec); `scripts/check-guidance-names.py` passes (lint.sh runs it)
- [ ] AC-3.1's rg prints no hit under macos/
- [ ] Every row of **Rules this plan bends** has the user's answer, and its rule is updated (none)
- [ ] UI matches the brief inventory; no new kit primitive unless the brief marks it New (no brief: no chrome change)
- [ ] Version bump: patch (VERSION, core/version.go, MARKETING_VERSION together)
- [ ] This plan: Status → Landed in #N (date); a Landed note lists every difference from the plan
- [ ] deployment-plan.md: map row status; completed.md: one short paragraph of what shipped
- [ ] Brief moved to spike-N/design/archive/ and spike-N/design/README.md updated (if gated) — not gated
- [ ] Domain doc updated if a rule in docs/*.md changed: none; the skills in STEP-7 are updated
- [ ] PR description: what shipped, AC evidence, deviations, manual check
```

## 10. Manual check

On a project with at least one Person (with a Family), an Event, a Place and an Organization:

1. Click People, Events, Places and Organizations in the sidebar in turn: each list shows as before. Open one record from each: each page shows as before, with the same crumbs.
2. On the Person page, open Family, then Timeline, then Sources. Press Back three times: the Person page returns to Timeline, Family, then Vitals, then the People list.
3. Open the Back menu: each row reads as before.
4. Quit and relaunch: the app reopens on the last page, and Back walks the same entries.
5. Open an Organization page, delete its last record on the graph so the Organization goes, then return to the page with Back: the page leaves with the notice it gave before this PR.
6. Run AC-3.1's `rg` from the repo root: it prints no hit.

## 11. Risks and stop conditions

| Risk | Mitigation |
| --- | --- |
| A fixed case added later to `CatalogQueryKey.Kind` and left out of the hand `allCases` gets no invalidation | T-5 and `everyKindHasOneDescriptor` read `allCases`; the `allCases` list sits directly under the cases with a one-line comment saying each case is listed there |
| Opening `any ConclusionListKind.Type` warns or fails under strict concurrency | Stop condition below |
| A renamed test hides a behavior change | D-11: a test that needs more than the substitution is a Stop condition |

**Stop and report if:**

- Opening `kind.listKind` in `CatalogQueryDescriptor.conclusionList(kind:list:)` or `listPage(session:)` does not compile, or compiles with a Swift warning (D-4, D-5, D-6).
- A test needs a change other than the STEP-6 substitutions to pass.
- A location of any kind resolves to a different place, view identity or key list than at the planning base.
- `Localizable.xcstrings` changes when the project builds (D-9).
- The four sections are not distinct, or one kind's section reads back another kind (T-6).

## 12. Open questions

None.

## 13. PR

**Title:** S20-12 — Record places come from the kind list
**Body:** objective in one sentence; what shipped against each US; AC evidence; deviations from the plan; manual check; `Plan: docs/deployment-plan/spike-20/prs/S20-12-record-places-kind-list.md`.
