# S17-04 — Organizations on the Evidence graph

**Status:** Landed in [#1110](https://github.com/Jake-Robins-Studios/provenencia/pull/1110) (2026-12-02)
**Landed:** The version went 0.63.17 → 0.64.0, since `main` had passed the planned 0.63.15. The imagesets are under `macos/App/Resources/Assets.xcassets/Marks`. `TermMember` is a `vocabkey.BridgeTerm`. Tests outside §4 and §8 changed because organization is now primary and placeable: `conclusionsummariestest.Kinds` reads `Built(LayerSummaries)`, the `GetPropertiesWorkspace` placeable count is 4, `CatalogSearchTests.primaryHitsReadTheirDescriptor` skips a kind search does not register until S17-10, `EvidenceGraphModelTests` palette tests and `makeStore` hold an organization type, and `EvidenceBridgeEdgeSummaryTests.everyBridgeKindReadsItsTermFromTheSeededProperty` lists both bridges. The composer titles a pair's ends in pick order, so the T-9 rows read that order. STEP-5's old catalog was built from a `git archive` of `a6f2686`, not a worktree. Everything else is as planned.
**Spike / slice:** Spike 17 · Slice 3 — Organizations on the Evidence graph
**Map row:** [`../deployment-plan.md`](../deployment-plan.md#pr-map)
**Brief:** [S17-D2](../design/archive/S17-D2-organizations-on-the-graph.md) (Evidence graph), board agreed 2026-12-02. The Citation composer has no brief: its wording follows participation's pattern (user, 2026-12-02)
**Board:** the design system [7AZ8cscWF3f5Wz7gQ39cMe](https://claude.ai/artifact/7AZ8cscWF3f5Wz7gQ39cMe): the three marks as Xcode imagesets at `project/swift/Assets.xcassets/Marks/provenencia_subject_organization{,_membership,_participation}.imageset`; and the Evidence graph [VTZV29RdLdoNapYLDiEEZd](https://claude.ai/artifact/VTZV29RdLdoNapYLDiEEZd), page "Organizations", frames `og-1` to `og-6`. The board labels its requirements OG-M1–M3 (marks, OG-2), OG-G1 and OG-S1 (card, OG-1), OG-P1–P2 (OG-3), OG-B1–B3 and OG-E1 (bridges and sentences, OG-4–OG-6), OG-C1 (OG-8), OG-R1–R2 (OG-7), OG-W1. The implementer runs locally and opens them
**Depends on:** S17-01 (landed [#1073](https://github.com/Jake-Robins-Studios/provenencia/pull/1073)), S17-16 (landed [#1080](https://github.com/Jake-Robins-Studios/provenencia/pull/1080)), S17-17 (landed [#1094](https://github.com/Jake-Robins-Studios/provenencia/pull/1094)), S17-03 (landed [#1098](https://github.com/Jake-Robins-Studios/provenencia/pull/1098)), S17-18 (landed [#1105](https://github.com/Jake-Robins-Studios/provenencia/pull/1105)), S17-D2 (agreed 2026-12-02)
**Blocks:** S17-07
**Branch:** `s17-04-organizations-on-the-graph`
**Version bump:** minor — a new Subject kind and two bridges in new catalogs ([`docs/versioning.md`](../../../versioning.md)); the next minor after `main`'s version (0.63.15 → 0.64.0 at planning)
**Skills to load:** [`add-seeded-vocabulary`](../../../../.agents/skills/add-seeded-vocabulary/SKILL.md), [`add-ui-component`](../../../../.agents/skills/add-ui-component/SKILL.md), [`add-localized-string`](../../../../.agents/skills/add-localized-string/SKILL.md), [`add-swift-test`](../../../../.agents/skills/add-swift-test/SKILL.md)
**Rules that bind:** `.cursor/rules/go-tests.mdc`, `.cursor/rules/macos-client.mdc`, `.cursor/rules/macos-l10n.mdc`, `.cursor/rules/swift-tests.mdc`
**Context:** working rules "Organization is a fourth primary kind, and kinds are data", "Seed changes reach new catalogs only, with a dogfood script", "The organization has two Properties", "Membership is `organization_membership`", "Organization participation is `organization_participation`", "Bridges borrow a kind's color" ([map](../deployment-plan.md#kinds-and-vocabulary)); [organizations.md § Data model](../organizations.md#data-model)
**Planned:** 2026-12-02 against `main` @ `72c3a5b` (first drafted at `a6f2686`; refreshed after S17-18 landed)
**Review:** [`S17-04-organizations-on-the-graph.review.md`](S17-04-organizations-on-the-graph.review.md) — round 1 Fits with changes / Not ready; round 2 Fits / Ready with changes; answered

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

A researcher records a census household on an Evidence graph: an organization card of type Household, a Membership from each person with its role and date entered in the Citation composer, and an Organization participation to the residence event. New catalogs seed the `organization` kind, its two Properties and terms, the two bridges, and the refusal of organization ↔ place. The organization draws as a fourth kind in its own color and mark; each bridge is one S17-18 descriptor entry. A one-off script brings the dogfood project up to date.

**Why now.** It is the first organization PR; Promote (S17-07) and every later organization PR build on the seeded kind.

**What stays.** Person, event and place, their copy and colors; the four existing bridges. Promote does not yet see organizations: `evidencelayer` and `graphalign` skip a kind with no `matchregistry` weights until S17-07.

## 2. User stories

**US-1.** As a researcher, I put a household on a census graph and connect its members and its residence.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-1.1 | A new catalog's graph palette | Tools Person, Event, Place, Organization in that order; Organization's hint and sheets read OG-3 |
| AC-1.2 | An organization card with Organization type Household, label "Smith household", no name | Header "Smith household", type line "Organization · COR-…" (a Subject shows its candidate prefix, as the place reads `CPL-…`; the board's `ORG-5HS2K` on unpromoted cards is sample data, `ORG-` is the promoted handle's), plum set, organization mark, a row Organization type: Household |
| AC-1.3 | Connect Ellen Smith → Smith household; the composer reads "Ellen Smith belonged to Smith household as [role]"; pick Member, add As of 31 Mar 1901, save | A Membership card between them: "Ellen Smith was a member of Smith household"; spokes person ink and organization ink; an As of row |
| AC-1.4 | A Membership with a researcher-added role Sergeant; an uncited Membership card | "John Smith belonged to Royal Air Force as sergeant"; the uncited card's phrase "Belonged to" |
| AC-1.5 | Connect Smith household → Residence, 1901; save | "Smith household took part in Residence, 1901" |
| AC-1.6 | Connect Smith household → 12 Mill Lane, Leeds (either way) on the graph; pick the same pair in the composer; Connect John Smith → 12 Mill Lane on the graph | Both surfaces: "An organization and a place have no bridge" / "Bridge Smith household to an event held at 12 Mill Lane, Leeds." The person/place toast reads the composer's person/place copy |
| AC-1.7 | An organization with Organization name "Royal Air Force" and no label, named in an edge sentence; one with two names | "Royal Air Force"; the first name in card row order |

**US-2.** As a contributor, organization is one more entry in each registry.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-2.1 | `vocabkey.PrimaryKinds()` | `person, event, place, organization`; `TitleProperty("organization")` is `organization_name` |
| AC-2.2 | `subjectvocab.AllTypes()` in PaletteSort order | person, event, place, organization, relationship, participation, location, place_relationship, organization_membership, organization_participation, source |
| AC-2.3 | `Connect(person, organization)`, `Connect(organization, event)`, `Connect(organization, place)` | `organization_membership` with disambiguation `membership_role`; `organization_participation` with none; refused |
| AC-2.4 | Bindings after Install | organization: `organization_name` 0, `organization_type` 1, locked. organization_membership: `person` 0, `organization` 1, `membership_role` 2, `date` 3, `start_date` 4, `end_date` 5, `as_of` 6, locked. organization_participation: `organization` 0, `event` 1 |
| AC-2.5 | `TestSwiftVocabularyMatchesGo` | Passes with the new kind, bridges, marks, naming key and `SeededMembershipRoleTerm` |

**US-3.** As the dogfood user, my one project gets the new vocabulary.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-3.1 | The script, run on a catalog made by the code at `a6f2686` | The new rows exist; a second run writes no revision |
| AC-3.2 | A catalog with an edited seeded label, or a type holding a D-2 prefix | The script lists each and exits 1 without writing; `-force` passes label and description differences, never a prefix collision |

## 3. Scope

| In | Covered by |
| --- | --- |
| Seed and connect rules (D-1 to D-6) | STEP-1, AC-2.1–2.4 |
| Three marks (OG-2) | STEP-2 |
| The kind: case, descriptor, copy, color set (OG-1, OG-3, OG-8) | STEP-3, AC-1.1, AC-1.2, AC-1.7 |
| The bridges: cases, descriptor entries, graph and composer wording, refusals (OG-4 – OG-7) | STEP-4, AC-1.3–1.6, AC-2.5 |
| Fixtures follow Go | STEP-4 |
| Dogfood script (D-8) | STEP-5, AC-3.1, AC-3.2 |
| Docs | STEP-6 |

| Out | Home |
| --- | --- |
| Organizations on Promote: `matchregistry` weights, `evidencelayer` fixtures | S17-07 |
| Organization page, list, nav count, search, wire summaries | S17-08, S17-09, S17-10 |
| Delete-impact location for an organization handle (falls back to Sources) | S17-08, which adds its location |
| `FakeStore.isConnectionFacet` hand list | Not planned: a fake; no test reads `membership_role` through it |
| A promoted organization card's footer (drawn on `og-6`; the footer is every kind's, so nothing is built for it) | S17-07 and its brief S17-D3 |
| The board's bridge edit sheet (subtitle, a required Label defaulting to the phrase): the app keeps today's sheet | Not planned: [`ideas/evidence-graph-followups.md`](../../../ideas/evidence-graph-followups.md#drop-the-bridge-edit-sheet) drops the bridge edit sheet instead (user, 2026-12-02) |
| `SeededOrganizationTypeTerm` in Swift | S17-13, which reads `household` |

## 4. Current state

| Area | Where | Today |
| --- | --- | --- |
| Kind list | `core/vocabkey/vocabkey.go` `kindFacts`, kind, `Bridge*`, `Property*`, `BridgeTerm` consts | Three kinds, four bridges |
| Layers | `core/vocabkey/vocabkeytest/vocabkeytest.go` `Unbuilt`, `Layer*` | Empty; no match layer |
| Match weights | `core/matchregistry/subject.go` `Subject.Weights`; read by `core/database/evidencelayer/evidencelayer.go` `build` (152) | Person, event, place; no `Built` guard |
| Connect | `core/connectrules/connectrules.go` `productBridges`, `productRefusals`, `Disambiguation*` | Four bridges |
| Seed | `core/database/subjectvocab/registry.go` `seedTypes`, `seedProperties`, `seedBindings`, `seedTerms` | No organization |
| Go tests | `core/vocabkey/vocabkey_test.go` `TestPrimaryKinds`, `TestKindFactsArePrimaryKinds`; `core/connectrules/connectrules_test.go` `TestBridgeAuthoredOnce`; `core/database/subjectvocab/subjectvocab_test.go` `TestAllTypesPaletteSortFollowsBoardOrder`; `core/database/subjectvocab/vocabkey_test.go` `TestVocabKeysMatchSeed`; `core/database/subjectvocab/segment_section_test.go`; `core/segmentcompare/segmentcomparetest/terms.go` `Terms`; `core/database/evidencelayer/evidencelayer_test.go` `TestLoadCoversEveryConnectRule` | Pin today's lists |
| Parity | `api/ffi/swift_vocabulary_test.go` `TestSwiftVocabularyMatchesGo`, `seededTermEnums` (734) | Three kinds, four bridges |
| Swift kinds | `macos/App/Features/Workspace/Session/EvidenceGraphSnapshot.swift` `EvidencePrimaryKind`, `EvidenceBridgeKind`; `Features/Workspace/Session/PrimaryKindDescriptor.swift`; `Platform/L10n.swift` `L10n.PrimaryKindCopy` (105) | No organization |
| Colors | `DesignSystem/Tokens/PVColor.swift` `subjectOrganization*` (182), `PVKindColorSet` (218) | Tokens unused |
| Marks | `DesignSystem/Recipes/Marks/PVMark.swift` `PVMarkKey`, `accessibilityName`; `L10n.DesignSystem.markSubject*`; `Resources/Assets.xcassets/Marks/provenencia_subject_*.imageset` | Eight subject marks |
| Vocabulary | `Platform/ConclusionVocabulary.swift` `SeededPropertyKey` (178), `Seeded*Term`; `L10n.PropertyTerm.resource` (2495) | No organization keys |
| Bridge wiring | `macos/App/Features/Catalog/Connect/BridgeKindDescriptor.swift` `BridgeKindDescriptor` statics, `EvidenceBridgeKind.descriptor`; `Platform/L10n.swift` `L10n.BridgeKindCopy` (173); `Features/CitationComposer/BridgeComposerWording.swift` statics; `ConnectionSentenceRegistry.sentences` | One entry per bridge (S17-18); four bridges |
| Refusals | `Features/Catalog/Connect/ConnectRefusalCopy.swift` `rows`, `copy(fromTypeKey:fromLabel:toTypeKey:toLabel:)`; `EvidenceGraphModel.completeConnectPair` toast (689) reading `L10n.EvidenceGraph.connectInvalidPairTitle`/`Body` (2277, 2289) | The graph shows one body for every pair; the composer reads the table, whose fallback is the composer's `refusedPairTitle`/`Body` |
| Fixtures | `Platform/GenealogyStore.swift` `CatalogConnectRule.productMatrix` (1273); `Platform/FakeStore.swift` `syntheticPresentation` (2726) | Hand mirrors of Go, read by the fake and tests |
| Swift tests | `KindColorsTests.typeKeysWithoutASetAreNeutral` (lists organization); `PVGlyphTests`; `ConnectionSentenceRegistryTests`; `EvidenceBridgeEdgeSummaryTests`; `PrimaryKindDescriptorTests` | Pin today's kinds |
| Docs | `docs/seeded-vocabulary.md` §3.1–3.3, terms §3.4–3.11; `docs/catalog-refs.md` (63); `docs/conclusion-layer-data-model.md` (39, 225, 242) | No organization |

**Precedent.** `dc643565c` (S9-38) added `place_relationship`: a `productBridges` entry, seed rows, an imageset, a `PVMarkKey` case, an `EvidenceBridgeKind` case, sentence copy. Copy its shape, not its migration. S17-17 added the kind slots this PR fills; S17-18 the bridge slots.

## 5. Decisions

| ID | Decision | Why | Rejected |
| --- | --- | --- | --- |
| D-1 | `organization` is a root, placeable type at PaletteSort 3; bridges follow at 4–9 in AC-2.2 order; source 10. `kindFacts` gains `{Organization, PropertyOrganizationName}` last | Palette and Promote sections read PaletteSort | Organization after the bridges |
| D-2 | Prefixes `ORG`/`COR`, `MBR`/`CMB`, `OPT`/`COP` | No collision with the 16 seeded or 6 reserved | — |
| D-3 | Terms (user, 2026-12-02): `organization_type` Military, Household, Company, Government, Religious, Club or society, School (keys `military`, `household`, `company`, `government`, `religious`, `club`, `school`), in that order, no descriptions; `membership_role` Member (`member`). Researcher-extendable | Working rules | Census roles (refused) |
| D-4 | `organization_membership`: endpoints `person`, `organization`; `Disambiguation: DisambiguationMembershipRole`; pairs both ways. `organization_participation`: endpoints `organization`, `event`; none; both ways. `productRefusals` gains organization↔place both ways | Working rules; role on the key through `KeysOnType` | — |
| D-5 | Membership dates bind in `seedBindings` at 3–6, locked | `place_relationship` precedent | — |
| D-6 | `vocabkeytest.LayerMatch` *(new)* for `matchregistry` `Subject.Weights`, with a guard test; `Unbuilt["organization"]` holds all five layers. `TestLoadCoversEveryConnectRule` wants the bridges whose every endpoint `TypeKey` is in `Built(LayerMatch)` | One list of what a kind lacks; S17-07 removes the entry and the test then requires both bridges | A weights check inside the test |
| D-7 | Each bridge is one S17-18 `BridgeKindDescriptor` (its `L10n.BridgeKindCopy`, sentence entry and composer wording) with the values in §6 Strings, plus a Member `Sentence` with its own phrase. Ends follow the rule: membership A person, B organization; organization participation A organization, B event | S17-18's slots | — |
| D-11 | The graph's refusal toast reads `ConnectRefusalCopy` for the pair (user, 2026-12-02), with the two cards' labels; `connectInvalidPairTitle`/`Body` go. The table gains an organization/place row. `copy` gains `fallbackMessage: LocalizedStringResource = L10n.CitationComposer.refusedPairBody`; the graph passes `L10n.EvidenceGraph.connectRefusedPairBody` (board og-5, user, 2026-12-02), and both keep `refusedPairTitle` | One refusal wording per pair on both surfaces; "esc" applies only on the graph | A graph body listing pairs |
| D-8 | The dogfood script, below | Install is idempotent and audited; it rewrites seed labels, so the user sees that first | Raw SQL (no audit or effects) |
| D-9 | Swift names only what it reads: `SeededPropertyKey.organizationName`, `.membershipRole`; `SeededMembershipRoleTerm.member`, listed in `seededTermEnums` | Parity pins what Swift names | Constants for every new key |
| D-10 | Organization's Promote, open, unpromote and search copy follows place's with "organization" | `PrimaryKindCopy` needs every field; S17-07 to S17-10 read them | Placeholders |

**D-8, the script.** `bin/reseed-organizations/main.go` *(new, gitignored, never committed; source and command in the PR body)*. `go run ./bin/reseed-organizations -project <dir> [-force]`. It builds the registry's rows by creating a scratch catalog in a temporary folder with `database.Create` and `subjectvocabtest.Install`, then opens the project with `database.Open(dir)` and compares `provenencia` rows by key. Before writing it prints one line per finding: `label <table> <key> "<project>" → "<registry>"` (and `description …`) for each `subject_types`, `properties` and `property_terms` row in both catalogs whose label or description differs, and `prefix <type key> <prefix>` for each `subject_types` row other than the seeded `organization`, `organization_membership` and `organization_participation` that holds a D-2 prefix. Rows only the registry has are not findings. Any `prefix` line, or any `label`/`description` line without `-force`, exits 1 with nothing written. Otherwise it runs `subjectvocab.Install` on the project through `writes.RunChanges` with `ActionInstall`, as `subjectvocabtest.Install` does, and prints `installed: <n> changes`. It passes `gofmt` and `go vet` (check-pr vets `./...`).

**Rules this plan bends.** Spike rule "A brief covers one view": the Citation composer changes with no brief → wording follows participation's pattern → user, 2026-12-02 ("I don't want to make a brief for it") → the map's rule carries the exception (planning commit).

## 6. Design

### Codebase fit

| New *(this PR adds)* | Kind | Closest existing | Why not reuse or extend it |
| --- | --- | --- | --- |
| `vocabkey.Organization`, `PropertyOrganizationName`, `PropertyOrganizationType`, `PropertyOrganization`, `BridgeOrganizationMembership`, `BridgeOrganizationParticipation`, `TermMember` *(new)* | consts | Their siblings | Read by name |
| `connectrules.DisambiguationMembershipRole` *(new)*, the one constant for `membership_role` | const | `DisambiguationPlaceRelationshipType` | — |
| `vocabkeytest.LayerMatch`, `matchregistry` `TestWeightsAreBuilt` *(new)* | const, test | `LayerSearch`, `TestSectionByKindIsBuilt` | Same guard |
| `EvidencePrimaryKind.organization`; `EvidenceBridgeKind.organizationMembership = "organization_membership"`, `.organizationParticipation = "organization_participation"` *(new)* | cases | — | Pinned to Go |
| `PrimaryKindDescriptor.organization`, `L10n.PrimaryKindCopy.organization`, `PVKindColorSet.organization` *(new)* | entries | The place entries | S17-17, S17-02 slots |
| Two S17-18 bridge descriptor entries, one Member sentence, one refusal row *(new)* | entries | Participation's, location's | S17-18 slots |
| `PVMarkKey.subjectOrganization`, `.subjectOrganizationMembership`, `.subjectOrganizationParticipation`, three imagesets *(new)* | cases, assets | The eight subject marks | — |
| `SeededPropertyKey.organizationName`, `.membershipRole`; `SeededMembershipRoleTerm` *(new)* | keys, enum | `SeededPlaceRelationshipTypeTerm` | — |

**Builds on.** `add-seeded-vocabulary`; `connectrules`; `Unbuilt`; S17-17's descriptor; S17-02's color sets; S17-18's bridge descriptor; the mark pack.
**Deletes.** `"organization"` in `KindColorsTests.typeKeysWithoutASetAreNeutral`; `TestPrimaryKinds`'s "organization is not primary" check; S17-03's "no kind reads them yet" comment in `PVColor.swift`.
**Next adds.** S17-07 removes `LayerMatch` from `Unbuilt["organization"]`; S17-08–S17-10 one layer each; S17-13 adds `SeededOrganizationTypeTerm`.

### Reach

| New path or state | Destination | Checked |
| --- | --- | --- |
| An organization Subject on a graph | `evidencelayer.build`, `graphalign`, `conclusionsummaries`, `searchindex`, `workspace_counts`, `promotealign` index | Skipped or held with no postings: no weights, no layer entry. Loops over `PrimaryKinds()` skip a kind with no reader (read in planning) |
| An organization handle | `deleteimpact.projectCanonicalEntity` | Unreachable: nothing proposes an organization until S17-07 |
| A membership with no role | `connect` create; filing | Refused at create (`connect.go` needs a term); `DecisionIncomplete` at Done |
| New edge and term Properties on bridge cards | Card rows | Read from the engine's rules (S17-18) |

### Scale

None — registry rows and one more palette tool; no new read or loop.

### Edges

- **Assumptions.** `subjectvocab.Connect` takes the first rule per pair; every new pair is unique (T-3). `connectrules.Edge` is scoped by bridge type, so `person` on three bridges does not collide (T-3).
- **Neighbors.** person→event stays `participation`; event→organization is `organization_participation`; organization↔organization refuses by default (T-3).
- **Removed inputs.** None — no rule decides or drops an input.
- **Real data.** 11 types; 8 new terms; 3 prefix pairs against the 22 in use and the dogfood catalog (D-8).
- **Untrusted size.** None — compiled tables.

### Schema

None — Install rows only.

### Go core

| Package | Change |
| --- | --- |
| `core/vocabkey`, `vocabkeytest` | D-1, D-6 |
| `core/connectrules` | D-4 |
| `core/database/subjectvocab/registry.go` | The rows below, D-3, D-5 |
| `core/segmentcompare/segmentcomparetest` | `Terms()` gains `BridgeOrganizationMembership: {TermMember: {}}` |
| `core/matchregistry` | `TestWeightsAreBuilt`: `Subject.Weights` keys equal `Built(LayerMatch)` |

| Seed row | Label | Description | Value |
| --- | --- | --- | --- |
| type `organization` | Organization | A body people belonged to: a household, a regiment, an employer, a congregation, a club or a school. | root, placeable, 3, `ORG`/`COR`, `subjectType.organization`, `subject_organization` |
| type `organization_membership` | Membership | Association between a person and an organization they belonged to, with a role and dates. | bridge, citation at create, 8, `MBR`/`CMB`, `subjectType.organization_membership`, `subject_organization_membership` |
| type `organization_participation` | Organization participation | Association between an organization and an event it took part in. | bridge, citation at create, 9, `OPT`/`COP`, `subjectType.organization_participation`, `subject_organization_participation` |
| `organization_name` | Organization name | Name of an organization as a record gives it. Not a personal NameValue. More than one value is allowed. | text, multiple |
| `organization_type` | Organization type | Kind of organization (household, military, and so on). Product term vocabulary; add your own terms. | term |
| `organization` | Organization | Target hint: organization | subject |
| `membership_role` | Membership role | The person's role in the organization (member, or one you add). Product term vocabulary; add your own terms. | term |

### FFI

None — `ListConnectRules` and `GetPropertiesWorkspace` carry the new rows. `swift_vocabulary_test.go` `seededTermEnums` gains `{"SeededMembershipRoleTerm", "membership_role"}`.

### macOS

| Building block | Component | Home | Notes |
| --- | --- | --- | --- |
| Organization card, palette, sheets | Subject card, palette tool, `PVFormDialog` | Unchanged views | Read the kind's set, mark, copy |
| Color set | `PVKindColorSet.organization` | `PVColor.swift` | `subjectOrganization*` |
| Marks | `PVMarkKey` | `PVMark.swift`; `Assets.xcassets/Marks/provenencia_subject_organization{,_membership,_participation}.imageset` | SVGs from `og-1`, `Contents.json` as `provenencia_subject_place_relationship`'s |
| Bridge wording | S17-18 descriptor | Its home | Strings below |

### Strings

New, in `L10n` and `Localizable.xcstrings`. Swift names follow each key's existing sibling (`bridgeSummaryParticipation…` → `bridgeSummaryOrganizationMembership…`).

| Key | Value |
| --- | --- |
| `promote.page.kind.organization`, `promote.new.organization`, `promote.search.placeholder.organization`, `promote.search.noMatches.organization`, `promote.warning.duplicateBody.organization` | Organizations · New Organization · Search organizations · No organizations match “%@” · These may be the same organization. Combine them on the Evidence graph, or pick another target for one row. |
| `evidenceGraph.palette.organization`, `evidenceGraph.armed.hintOrganization`, `evidenceGraph.create.organizationTitle`, `evidenceGraph.edit.organizationTitle`, `evidenceGraph.create.defaultLabelOrganization` | Add organization · Click the grid to place an organization · Add organization · Edit organization · New organization |
| `evidenceGraph.subject.openHandlePage.organization`, `evidenceGraph.subject.openHandleAccessibility.organization` | Open organization page · Open organization %@ |
| `unpromote.confirmMessage.organization`, `unpromote.confirmPreflightFailed.organization`, `unpromote.confirmMessageDeletes.organization` | This promotion is removed. The cards stay on the graph, and the organization stays. · The check for whether this organization is deleted could not run. Confirming may still delete this organization. The cards stay on the graph. · %@ has no other records, so this organization is deleted. The cards stay on the graph. |
| `workspace.omnibar.kind.organization` | Organization |
| `evidenceGraph.edit.organizationMembershipTitle`, `evidenceGraph.edit.organizationParticipationTitle` | Edit membership · Edit organization participation |
| `evidenceGraph.bridge.summary.organizationMembership` (person, role, organization), `…Fallback`, `…RoleOnly`, `…Bare` | %1$@ belonged to %3$@ as %2$@ · %1$@ belonged to %2$@ · Belonged as %@ · Belonged to |
| `evidenceGraph.bridge.sentence.organizationMembershipMember` (person, organization), `…organizationMembershipMemberPhrase` | %1$@ was a member of %2$@ · Member of |
| `evidenceGraph.bridge.summary.organizationParticipation`, `…Bare` | %1$@ took part in %2$@ · Took part in |
| `designSystem.mark.subjectOrganization`, `…OrganizationMembership`, `…OrganizationParticipation` | Organization subject · Membership bridge · Organization participation bridge |
| `propertyTerm.membership_role.member` | Member |
| `citationComposer.bridgeKindOrganizationMembership`, `…pairPersonOrganization`, `…memberEnd`, `…organizationEnd`, `…bridgeBelongedTo`, `…belongs` | Membership · Person and organization · Member · Organization · belonged to · Belongs |
| `citationComposer.bridgeKindOrganizationParticipation`, `…pairOrganizationEvent` (one string, as `pairEventPlace`) | Organization participation · "Organization and event · nothing further to pick" |
| `citationComposer.organizationPlaceTitle`, `…organizationPlaceBody` (organization, place) | An organization and a place have no bridge · Bridge %1$@ to an event held at %2$@. |

`evidenceGraph.connectRefusedPairBody` *(new)*: Pick a different second subject, or press esc to cancel.

Removed: `evidenceGraph.connectInvalidPairTitle`, `evidenceGraph.connectInvalidPairBody` (D-11). This copy matches the agreed board.

Composer wording, on participation's pattern (reused keys in brackets):

| Field | Membership | Organization participation |
| --- | --- | --- |
| `BridgeKindCopy`: edit title, kind, pair hint, placeholder | `editOrganizationMembershipTitle`, Membership, Person and organization, [`termPlaceholderRole`] | `editOrganizationParticipationTitle`, Organization participation, Organization and event · nothing further to pick, [`termPlaceholderRelationship`] |
| End titles (A, B), swappable | Member, Organization; no | Organization, [`eventEnd`]; no |
| Sentence pieces | person, belonged to, organization, [`bridgeAs`], term | organization, [`bridgeTookPartIn`], [`bridgeTheEvent`] event |
| Listed line, from A's side | [`roleIn`] role, else Belongs; organization | [`takesPart`]; event |
| Listed line, from B's side | role, else Belongs; person | [`takesPart`]; organization |
| Reading sentence | The registry's with the role; nil with no role, as participation's | The registry's |

## 7. Steps

**STEP-1 — Seed the kind and the bridges**
Files: `vocabkey.go`, `vocabkeytest.go`, `connectrules.go`, `registry.go`, `segmentcomparetest/terms.go`, a `matchregistry` test, the Go tests in §4. Skill: `add-seeded-vocabulary`.
Do: D-1 to D-6; the seed rows.
Check: `CGO_ENABLED=1 go test -tags fts5 ./core/...` passes. The `./api/ffi` parity test stays red until STEP-4.

**STEP-2 — Marks**
Files: three imagesets, `PVMark.swift`, `L10n.swift`, `Localizable.xcstrings`, `PVGlyphTests.swift`. Skill: `add-ui-component`.
Do: OG-2; copy the three imagesets (SVG and `Contents.json`) from the design system's `project/swift/Assets.xcassets/Marks/` as they are (`stroke="currentColor"`, template rendering). Marks land before the cases, so `evidenceKindsAgreeWithTheSubjectRule` holds at each step.
Check: `xcodebuild test -project macos/Provenencia.xcodeproj -scheme Provenencia -destination 'platform=macOS' CODE_SIGNING_ALLOWED=NO -only-testing:ProvenenciaTests/PVGlyphTests` passes.

**STEP-3 — The organization kind**
Files: `EvidenceGraphSnapshot.swift`, `ConclusionVocabulary.swift`, `PrimaryKindDescriptor.swift`, `L10n.swift`, `Localizable.xcstrings`, `PVColor.swift`, `KindColorsTests.swift`, `EvidenceGraphSnapshotTests.swift`, `FakeStore.swift` (`syntheticPresentation` in AC-2.2's order). Skill: `add-localized-string`.
Do: the case, `organizationName`, D-10, the color set.
Check: the same command with `KindColorsTests`, `PrimaryKindDescriptorTests`, `EvidenceGraphSnapshotTests`, `PVGlyphTests`, `PromoteModelTests`, `CatalogSearchTests` passes.

**STEP-4 — The two bridges**
Files: `EvidenceGraphSnapshot.swift`, `ConclusionVocabulary.swift`, `BridgeKindDescriptor.swift`, `BridgeComposerWording.swift`, `ConnectRefusalCopy.swift`, `ConnectionSentenceRegistry.swift`, `EvidenceGraphModel.swift`, `GenealogyStore.swift` (`productMatrix`: both directions of each bridge with its edges and disambiguation, organization↔place refused), `L10n.swift` (the Strings, and the `(membershipRole, member)` case in `L10n.PropertyTerm.resource`), `Localizable.xcstrings`, `BridgeKindDescriptorTests.swift`, `ConnectionSentenceRegistryTests.swift`, `EvidenceGraphModelTests.swift`, `swift_vocabulary_test.go`.
Do: the two cases and descriptor entries, D-7, D-9, D-11, the Strings, the fixture rows.
Check: Xcode tests for `BridgeKindDescriptorTests`, `ConnectionSentenceRegistryTests`, `EvidenceBridgeEdgeSummaryTests`, `EvidenceGraphModelTests`, `ConnectEndpointBindingTests`, `CitationComposerModelTests` pass; `CGO_ENABLED=1 go test -tags fts5 ./api/ffi/ -run TestSwiftVocabularyMatchesGo` passes.

**STEP-5 — Dogfood script**
Files: `bin/reseed-organizations/main.go` *(new, gitignored)*.
Do: D-8. For AC-3.1, make an old catalog with a throwaway program in `git worktree add <tmp> a6f2686`: `database.Create`, then `subjectvocabtest.Install`. Copy it twice; in one, change a seeded term's label with `sqlite3`; in the other, set a researcher type's prefix to `ORG`.
Check: the four runs (clean, second run, edited label, `ORG`) print as AC-3 says; outputs go in the PR body.

**STEP-6 — Docs and version**
Files: `docs/seeded-vocabulary.md` (§3.1–3.3 rows; §3.12 `organization_type` and §3.13 `membership_role` *(new)*); `docs/catalog-refs.md` (63); `docs/conclusion-layer-data-model.md` (39, 225, 242: add organization); `VERSION`, `core/version.go`, `MARKETING_VERSION`; `completed.md`, the map row, this plan; the brief to `design/archive/`.
Check: `scripts/check-pr.sh` prints `check-pr: PASS`.

Commits: one per behavior. The subject is one full imperative sentence that says what changed for the researcher, ending in a period, like the rest of `git log` ("Restore list scroll after the sort is applied."). No WIP commits.

## 8. Tests

The seed's rows are covered by `TestInstallMatchesRegistry`; no test restates them (`add-seeded-vocabulary`).

| ID | Layer | File · test | Case: input → expected | Covers |
| --- | --- | --- | --- | --- |
| T-1 | Go | `TestPrimaryKinds`, `TestKindFactsArePrimaryKinds` (updated) | Four kinds; organization → `organization_name` | AC-2.1 |
| T-2 | Go | `TestAllTypesPaletteSortFollowsBoardOrder`, `TestVocabKeysMatchSeed` (new consts listed), `TestTitlePropertiesAreBound`, `TestInstallMatchesRegistry` | AC-2.2 order; consts seeded; title bound; bindings as registered | AC-2.2, AC-2.4, D-1, D-5 |
| T-3 | Go | `connectrules_test.go` `TestOrganizationBridges` *(new, table)*; `TestBridgeAuthoredOnce` (6) | person↔organization → membership, `membership_role`; organization↔event → organization participation; organization↔place refused; organization↔organization refused; person→event participation; `Edge("organization_membership","organization")` = organization | AC-2.3, D-4 |
| T-4 | Go | `TestWeightsAreBuilt` *(new)*; `TestLoadCoversEveryConnectRule` (D-6); `TestSegmentSectionMatchesSeed` | Weights keys = `Built(LayerMatch)`; want excludes the two bridges | D-6 |
| T-5 | Go | `TestSwiftVocabularyMatchesGo` | Passes | AC-2.5, D-9 |
| T-6 | Swift | `KindColorsTests` (updated), `PrimaryKindDescriptorTests` (kept) | Organization → `subjectOrganization*`; its 16 keys name it | AC-1.2, D-10 |
| T-7 | Swift | `PVGlyphTests` (three rows) | `organization` → `subjectOrganization`; the bridges likewise | AC-1.2 |
| T-8 | Swift | `ConnectionSentenceRegistryTests` `organizationBridgeWording` *(new)* | AC-1.3–1.5 sentences and phrases from slots | AC-1.3, AC-1.4, AC-1.5, D-7 |
| T-9 | Swift | `BridgeKindDescriptorTests` (S17-18), two rows each in `copyKeepsTodaysResources`, `composerOrientsLikeTheSave` and `refusalsKeepTodaysCopy` | Pieces, end titles, listed lines, placeholder per the composer table; organization + place either order → the organization/place row | AC-1.3, AC-1.6, D-7, D-11 |
| T-11 | Swift | `EvidenceGraphModelTests` `refusedConnectReadsThePairsCopy` *(new; replaces the `connectInvalidPairBody` assert in `personPlaceConnectToastsAndKeepsOrigin`)* | Connect household → place → toast title and body from the organization/place row with both labels; person → place → the person/place row; household → a second organization → "No bridge joins this pair" / "Pick a different second subject, or press esc to cancel." | AC-1.6, D-11 |
| T-10 | Swift | `EvidenceGraphSnapshotTests` `organizationCardIsNamedByItsName` *(new)* | Name "Royal Air Force" → `displayName` "Royal Air Force"; no name, label "Smith household" → the label | AC-1.7 |

Must stay green: everything `scripts/check-pr.sh` runs. Most likely to break: `TestSwiftVocabularyMatchesGo`, `check-localizable-xcstrings.py`, `CitationComposerModelTests`.

## 9. Definition of done

```
- [ ] Every AC in §2 is true: test name or manual check line for each
- [ ] Every T-# in §8 exists and passes
- [ ] scripts/check-pr.sh prints check-pr: PASS (gofmt, go vet, go test, Xcode tests with no Swift warning, catalog and plan-doc checks)
- [ ] No Out line was implemented; no code outside §4 / §6 was refactored
- [ ] New user-facing copy is in L10n + Localizable.xcstrings; no stale strings left
- [ ] Sweep: each renamed or deleted name `rg`'d by its old, qualified name across `.agents/`, `.cursor/rules/`, `docs/*.md` and `L10n.swift` with no hit left; `scripts/check-guidance-names.py` passes (check-pr runs it)
- [ ] Every row of **Rules this plan bends** has the user's answer, and its rule is updated
- [ ] UI matches the brief inventory; no new kit primitive unless the brief marks it New
- [ ] Version bump as the header says (VERSION, core/version.go, MARKETING_VERSION together) — or none
- [ ] This plan: Status → Landed in #N (date); a Landed note lists every difference from the plan
- [ ] deployment-plan.md: map row status; completed.md: one short paragraph of what shipped
- [ ] Brief moved to design/archive/ and design/README.md updated (if gated)
- [ ] Domain doc updated if a rule in docs/*.md changed: seeded-vocabulary.md, catalog-refs.md, conclusion-layer-data-model.md
- [ ] The dogfood script's source, command and STEP-5 outputs are in the PR body; the script is not committed
- [ ] PR description: what shipped, AC evidence, deviations, manual check
```

## 10. Manual check

On a new project:

1. AC-1.1, AC-1.2: the palette has Organization fourth. Place one, label it "Smith household", cite Organization type Household. Compare with `og-2a`, `og-3`, `og-6`, and `og-2b` at Wide, light and dark.
2. AC-1.3: add four people; Connect each to the household; in the composer pick Member and As of 31 Mar 1901; save. Each card reads "… was a member of Smith household" (`og-4`).
3. AC-1.5: add Residence, 1901 and 12 Mill Lane, Leeds; Connect the household to the event, the event to the place.
4. AC-1.6: Connect the household to the place on the graph (toast, `og-5`), then pick the pair in the composer.
5. AC-1.4, AC-1.7: add "Royal Air Force" with its Organization name; add a role Sergeant on the Properties page; a Membership from John with it.
6. Properties page: an Organization strip in plum with its mark; the two bridges neutral.
7. AC-3.1, AC-3.2: run the dogfood script on a copy of the dogfood project; open it; repeat step 1.

## 11. Risks and stop conditions

| Risk | Mitigation |
| --- | --- |
| A seed label edited in the dogfood project is overwritten | D-8 lists it first |

**Stop and report if:**

- A field in the composer table has no slot in `BridgeKindDescriptor`, `L10n.BridgeKindCopy` or `BridgeComposerWording`.
- The board links or the three mark SVGs are not available to you.
- A test outside §4 and §8 fails because organization is primary.
- Any D-2 prefix is in use in a new catalog or the dogfood copy.
- The board draws the type in the card header, colors a bridge card, or changes the edge rule.
- The board's graph copy differs from §6 Strings in meaning, not only wording.

## 12. Open questions

None.

## 13. PR

**Title:** S17-04 — Organizations on the Evidence graph
**Body:** objective in one sentence; what shipped against each US; AC evidence; the dogfood script, its command and its STEP-5 output; deviations from the plan; manual check; `Plan: docs/deployment-plan/spike-17/prs/S17-04-organizations-on-the-graph.md`.
