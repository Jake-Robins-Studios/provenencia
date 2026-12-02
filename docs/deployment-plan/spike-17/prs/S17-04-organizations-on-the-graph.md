# S17-04 — Organizations on the Evidence graph

**Status:** Blocked — on board S17-D2
**Spike / slice:** Spike 17 · Slice 3 — Organizations on the Evidence graph
**Map row:** [`../deployment-plan.md`](../deployment-plan.md#pr-map)
**Brief:** [S17-D2](../design/S17-D2-organizations-on-the-graph.md), board not agreed yet
**Board:** Claude Design links the user gives when the board is agreed (user, 2026-12-02): the design system (the three mark SVGs, `og-1`) and the Evidence graph (`og-2a` to `og-6`). The implementer runs locally and opens them
**Depends on:** S17-01 (landed [#1073](https://github.com/Jake-Robins-Studios/provenencia/pull/1073)), S17-16 (landed [#1080](https://github.com/Jake-Robins-Studios/provenencia/pull/1080)), S17-17 (landed [#1094](https://github.com/Jake-Robins-Studios/provenencia/pull/1094)), S17-03 (landed [#1098](https://github.com/Jake-Robins-Studios/provenencia/pull/1098)), S17-D2
**Blocks:** S17-07
**Branch:** `s17-04-organizations-on-the-graph`
**Version bump:** minor — a new Subject kind and two bridges in new catalogs ([`docs/versioning.md`](../../../versioning.md)); 0.63.13 → 0.64.0, or the next minor if `main` has moved
**Skills to load:** [`add-seeded-vocabulary`](../../../../.agents/skills/add-seeded-vocabulary/SKILL.md), [`add-ui-component`](../../../../.agents/skills/add-ui-component/SKILL.md), [`add-localized-string`](../../../../.agents/skills/add-localized-string/SKILL.md), [`add-swift-test`](../../../../.agents/skills/add-swift-test/SKILL.md)
**Rules that bind:** `.cursor/rules/go-tests.mdc`, `.cursor/rules/macos-client.mdc`, `.cursor/rules/macos-l10n.mdc`, `.cursor/rules/swift-tests.mdc`
**Context:** working rules "Organization is a fourth primary kind, and kinds are data", "Seed changes reach new catalogs only, with a dogfood script", "The organization has two Properties", "Membership is `organization_membership`", "Organization participation is `organization_participation`", "Bridges borrow a kind's color" ([map](../deployment-plan.md#kinds-and-vocabulary)); [organizations.md § Data model](../organizations.md#data-model)
**Planned:** 2026-12-02 against `main` @ `a6f2686`
**Review:** [`S17-04-organizations-on-the-graph.review.md`](S17-04-organizations-on-the-graph.review.md) — not reviewed yet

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

A researcher records a census household on an Evidence graph: an organization card of type Household, a Membership from each person, and an Organization participation to the residence event. New catalogs seed the `organization` kind, its two Properties and terms, the two bridges, and the refusal of organization ↔ place. The organization draws as a fourth kind in its own color and mark, through the registries Slice 1 built. A one-off script brings the dogfood project up to date.

**Why now.** It is the first organization PR; Promote (S17-07) and every later organization PR build on the seeded kind.

**What stays.** Person, event and place, their copy and colors. The Citation composer's connection rows: the two new bridges read through its generic arms (user, 2026-12-02). Promote does not yet see organizations: `evidencelayer` skips a kind with no `matchregistry` weights until S17-07.

## 2. User stories

**US-1.** As a researcher, I put a household on a census graph and connect its members and its residence.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-1.1 | A new catalog's graph palette | Tools Person, Event, Place, Organization in that order; Organization's hint and sheets read OG-3 |
| AC-1.2 | An organization card with Organization type Household, label "Smith household", no name | Header "Smith household", type line "Organization · ORG-…", plum set, organization mark, a row Organization type: Household |
| AC-1.3 | Connect Ellen Smith → Smith household; in the composer pick role Member, add As of 31 Mar 1901, save | A Membership card between them: "Ellen Smith was a member of Smith household"; spokes person ink and organization ink; an As of row |
| AC-1.4 | A Membership from John Smith to Royal Air Force with a researcher-added role Sergeant; a Membership card with no role Observation (uncited) | "John Smith belonged to Royal Air Force as sergeant"; the uncited card's phrase "Belonged to" |
| AC-1.5 | Connect Smith household → Residence, 1901, save | "Smith household took part in Residence, 1901" |
| AC-1.6 | Connect Smith household → 12 Mill Lane, Leeds (either way) | Refusal toast with OG-7's body; nothing opens |
| AC-1.7 | An organization card with Organization name "Royal Air Force" and no label, named in an edge sentence | "Royal Air Force" |

**US-2.** As a contributor, organization is one more entry in each registry.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-2.1 | `vocabkey.PrimaryKinds()` | `person, event, place, organization`; `TitleProperty("organization")` is `organization_name` |
| AC-2.2 | `subjectvocab.AllTypes()` in PaletteSort order | person, event, place, organization, relationship, participation, location, place_relationship, organization_membership, organization_participation, source |
| AC-2.3 | Install, then `Connect(person, organization)`, `Connect(organization, event)`, `Connect(organization, place)` | `organization_membership` with disambiguation `membership_role`; `organization_participation` with none; refused |
| AC-2.4 | Bindings after Install | organization: `organization_name` 0, `organization_type` 1, both locked. organization_membership: `person` 0, `organization` 1, `membership_role` 2, `date` 3, `start_date` 4, `end_date` 5, `as_of` 6, all locked. organization_participation: `organization` 0, `event` 1 |
| AC-2.5 | `TestSwiftVocabularyMatchesGo` | Passes with the new kind, bridges, marks, naming key and `SeededMembershipRoleTerm` |

**US-3.** As the dogfood user, my one project gets the new vocabulary.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-3.1 | The PR body's script, run on a copy of a catalog made at `main` @ `a6f2686` | The new types, Properties, terms and bindings exist; a second run writes no revision |
| AC-3.2 | A catalog where a seeded row's label was edited, or a type uses `ORG`, `COR`, `MBR`, `CMB`, `OPT` or `COP` | The script lists each and writes nothing unless run with `-force` (prefix collisions refuse even then) |

## 3. Scope

| In | Covered by |
| --- | --- |
| Seed: type, Properties, terms, bindings, two bridges, refusal (D-1 to D-4) | STEP-1, AC-2.1–2.4 |
| Three marks (OG-2) | STEP-2 |
| The kind: case, descriptor, copy, color set (OG-1, OG-3, OG-8, OG-9) | STEP-3, AC-1.1, AC-1.2, AC-1.7 |
| The bridges: cases, sentences, edit titles, refusal copy, parity (OG-4 – OG-7) | STEP-4, AC-1.3–1.6, AC-2.5 |
| Fakes follow the matrix | STEP-5 |
| Dogfood script (D-8) | STEP-6, AC-3.1, AC-3.2 |
| Docs | STEP-7 |

| Out | Home |
| --- | --- |
| Organizations on Promote: `matchregistry` weights, `evidencelayer` fixtures | S17-07 |
| Organization page, list, nav count, search, wire summaries (the four `Unbuilt` layers) | S17-08, S17-09, S17-10 |
| Composer wording for the two bridges (`CitationComposerAuthoring` `kindChrome`, `endTitles`, `listedLine`, `readingSentence`, `refusedCopy`; `CitationComposerAuthoringBox` `termPlaceholder`, `pieces`; `ConnectionTermCopy.label`) | [`ideas/organizations-later.md`](../../../ideas/organizations-later.md#composer-wording-for-organization-bridges) |
| Delete-impact location for an organization handle (falls back to Sources) | S17-08, which adds its location |
| `FakeStore.isConnectionFacet` hand list | Not planned: a fake; no test reads the new keys through it |
| Household-specific behavior | S17-13 |
| `SeededOrganizationTypeTerm` in Swift | S17-13, which reads `household` |

## 4. Current state

| Area | Where | Today |
| --- | --- | --- |
| Kind list | `core/vocabkey/vocabkey.go` `kindFacts`, `Person`/`Event`/`Place`, `Bridge*`, `Property*`, `BridgeTerm` consts | Three kinds, four bridges |
| Layers | `core/vocabkey/vocabkeytest/vocabkeytest.go` `Unbuilt` | Empty |
| Connect | `core/connectrules/connectrules.go` `productBridges`, `productRefusals`, `Disambiguation*` | Four bridges; refusals person↔place, event↔event |
| Seed | `core/database/subjectvocab/registry.go` `seedTypes`, `seedProperties`, `seedBindings`, `seedTerms`, `Disambiguation*` mirror | No organization; place_relationship dates bound at 3, 4 after `BridgeBindings` |
| Go tests | `core/vocabkey/vocabkey_test.go` `TestPrimaryKinds` (asserts organization is not primary), `TestKindFactsArePrimaryKinds`; `core/connectrules/connectrules_test.go` `TestBridgeAuthoredOnce` (`len != 4`); `core/database/subjectvocab/subjectvocab_test.go` `TestAllTypesPaletteSortFollowsBoardOrder` (8 keys); `core/database/subjectvocab/vocabkey_test.go` `TestVocabKeysMatchSeed` hand lists; `core/database/subjectvocab/segment_section_test.go` `TestSegmentSectionMatchesSeed`; `core/segmentcompare/segmentcomparetest/terms.go` `Terms`; `core/database/evidencelayer/evidencelayer_test.go` `TestLoadCoversEveryConnectRule` (wants every bridge type) | Each pins today's lists |
| Parity | `api/ffi/swift_vocabulary_test.go` `TestSwiftVocabularyMatchesGo`: rows "primary kinds", "bridge kinds", "subject marks", subtest "card naming keys", `seededTermEnums` (734) | Three kinds, four bridges |
| Swift kinds | `macos/App/Features/Workspace/Session/EvidenceGraphSnapshot.swift` `EvidencePrimaryKind`, `EvidenceBridgeKind`; `Features/Workspace/Session/PrimaryKindDescriptor.swift`; `Platform/L10n.swift` `L10n.PrimaryKindCopy` (106) | No organization |
| Colors | `DesignSystem/Tokens/PVColor.swift` `subjectOrganization*` (182), `PVKindColorSet` (218) | Tokens unused; no case |
| Marks | `DesignSystem/Recipes/Marks/PVMark.swift` `PVMarkKey` subject cases, `accessibilityName` (exhaustive); `L10n.DesignSystem.markSubject*` (742); `Resources/Assets.xcassets/Marks/provenencia_subject_*.imageset` | Eight subject marks |
| Vocabulary | `Platform/ConclusionVocabulary.swift` `SeededPropertyKey` (178), `Seeded*Term` enums (216); `L10n.PropertyTerm.resource` (2441) | No organization keys |
| Sentences | `Features/Catalog/Connect/ConnectionSentenceRegistry.swift` `entries`, `sentences`; `entry(_:)` traps on a missing kind | Four entries |
| Edit titles | `Features/EvidenceGraph/EvidenceGraphModel.swift` `editDialogTitle` (1210, exhaustive over `EvidenceBridgeKind`) | Four arms |
| Refusal | `L10n.EvidenceGraph.connectInvalidPairBody` (2238) | Lists the allowed pairs in prose; no organization, no place↔place |
| Fakes | `Platform/GenealogyStore.swift` `CatalogConnectRule.productMatrix` (1273, read by `FakeStore` and by `EvidenceCitedPropertyMarks` 86–108); `Platform/FakeStore.swift` `syntheticPresentation` (2722) | Hand mirror of Go; unknown key is a root at sort 99 |
| Swift tests | `macos/ProvenenciaTests/KindColorsTests.swift` `typeKeysWithoutASetAreNeutral` (lists organization); `PVGlyphTests`; `ConnectionSentenceRegistryTests` `everyKindHasAnEntry`, `eachKindEntryKeepsTodaysWording`; `EvidenceBridgeEdgeSummaryTests.everyBridgeKindReadsItsTermFromTheSeededProperty`; `PrimaryKindDescriptorTests` | Pin today's kinds |
| Docs | `docs/seeded-vocabulary.md` §3.1–3.4 (180–424); `docs/catalog-refs.md` (63); `docs/conclusion-layer-data-model.md` §5.3 (223), §6 | No organization |

**Precedent.** `dc643565c` (S9-38) added `place_relationship`: a `productBridges` entry, seed rows, a mark imageset, a `PVMarkKey` case, an `EvidenceBridgeKind` case, sentence copy. Copy its shape; do not copy its migration (seeds are Install-only now). `EvidenceBridgeKind.location`'s `KindEntry` is the precedent for a bridge with no term.

## 5. Decisions

| ID | Decision | Why | Rejected |
| --- | --- | --- | --- |
| D-1 | `organization` is a root, placeable type at PaletteSort 3; bridges follow at 4–9 in AC-2.2 order; source 10. `kindFacts` gains `{Organization, PropertyOrganizationName}` last | Palette and Promote sections read PaletteSort | Organization after the bridges |
| D-2 | Prefixes: `ORG`/`COR`, `MBR`/`CMB`, `OPT`/`COP` | None collide with the seed or the reserved set | — |
| D-3 | Terms (user, 2026-12-02): `organization_type` Military, Household, Company, Government, Religious, Club or society, School (keys `military`, `household`, `company`, `government`, `religious`, `club`, `school`); `membership_role` Member (`member`). Both researcher-extendable, not product-only | Working rule | Seeded census roles (refused) |
| D-4 | `organization_membership` endpoints `person`, `organization`, `Disambiguation: DisambiguationMembershipRole` *(new)*, pairs both ways. `organization_participation` endpoints `organization`, `event`, none, pairs both ways. `productRefusals` gains organization↔place both ways | Working rules; role on the key through `KeysOnType` | Organization endpoint on `participation` (refused by the map) |
| D-5 | Membership dates bind in `seedBindings` at 3–6, locked | `place_relationship` precedent | — |
| D-6 | `TestLoadCoversEveryConnectRule` wants the bridges whose every endpoint type has `matchregistry.Default().Subject.Weights`; S17-07's weights then require organization links there | The test names what the layer reads; it tightens itself | `Unbuilt` layer for the evidence layer (a fifth guard for one test) |
| D-7 | Organization participation's `KindEntry` uses `termProperty: SeededPropertyKey.role`, `namesTerm: false`, as location's does. Membership's uses `SeededPropertyKey.membershipRole`, `namesTerm: true`, plus one `Sentence` for `SeededMembershipRoleTerm.member` with its own phrase | Location precedent; no optional-term refactor in this PR | Making `termProperty` optional |
| D-8 | The dogfood script is a one-off Go `main` under the gitignored `bin/reseed-organizations/` *(new)* (S15-63's `bin/reseed-source-vocab` precedent), never committed; its source and command go in the PR body. It opens the project with `database.Open`, first lists each `provenencia` type, Property or term whose label or description differs from the registry and each `subject_types` row holding a D-2 prefix, and stops if any is found; `-force` passes label differences only. Then it runs `subjectvocab.Install` through `writes.RunChanges` with `ActionInstall`, as `subjectvocabtest.Install` does | Install is idempotent and audited; it overwrites seed labels and resets seed binding order, so the user sees that first | Raw SQL (no audit, effects or search) |
| D-9 | Swift reads only what it names: `SeededPropertyKey.organizationName`, `.membershipRole`; `SeededMembershipRoleTerm.member` *(new)*, listed in `seededTermEnums` with a `L10n.PropertyTerm` wording | Parity pins what Swift names | Swift constants for every new key |
| D-10 | Copy is the brief's (OG-3, OG-6, OG-7, Strings below). Organization's Promote, open, unpromote and search copy follows place's wording with "organization" | `PrimaryKindCopy` needs every field; S17-07 to S17-10 read them | Placeholder strings |

**Rules this plan bends.** None.

## 6. Design

### Codebase fit

| New *(this PR adds)* | Kind | Closest existing | Why not reuse or extend it |
| --- | --- | --- | --- |
| `vocabkey.Organization`, `PropertyOrganizationName`, `PropertyOrganizationType`, `PropertyOrganization`, `PropertyMembershipRole`, `BridgeOrganizationMembership`, `BridgeOrganizationParticipation`, `TermMember BridgeTerm` *(new)* | consts | Their siblings | Code and tests read them by name |
| `connectrules.DisambiguationMembershipRole` and its `subjectvocab` mirror *(new)* | const | `DisambiguationPlaceRelationshipType` | — |
| `EvidencePrimaryKind.organization`, `EvidenceBridgeKind.organizationMembership = "organization_membership"`, `.organizationParticipation = "organization_participation"` *(new)* | cases | — | Pinned to Go |
| `PrimaryKindDescriptor.organization`, `L10n.PrimaryKindCopy.organization`, `PVKindColorSet.organization` *(new)* | statics, case | The place entries | The S17-17 and S17-02 slots |
| `PVMarkKey.subjectOrganization`, `.subjectOrganizationMembership`, `.subjectOrganizationParticipation`, three imagesets, `L10n.DesignSystem.markSubjectOrganization…` *(new)* | cases, assets, keys | The eight subject marks | — |
| `SeededPropertyKey.organizationName`, `.membershipRole`; `SeededMembershipRoleTerm` *(new)* | keys, enum | `SeededPlaceRelationshipTypeTerm` | — |
| Two `KindEntry` rows, one `Sentence` *(new)* | registry rows | `.placeRelationship`, `.location` entries | The registry's slot |

**Builds on.** `add-seeded-vocabulary` (registry rows, Install-only); `connectrules` registry; S17-01's `Unbuilt`; S17-17's descriptor; S17-02's color sets; the mark pack.
**Deletes.** `KindColorsTests.typeKeysWithoutASetAreNeutral`'s `"organization"` entry. `TestPrimaryKinds`'s "organization is not primary" check.
**Next adds.** S17-07: organization `matchregistry` weights; `TestLoadCoversEveryConnectRule` then requires both bridges (D-6). S17-08–S17-10: each removes one layer from `Unbuilt["organization"]`. S17-13: `SeededOrganizationTypeTerm.household`. Composer wording: one arm per switch in the idea file's list.

### Reach

| New path or state | Destination | Checked |
| --- | --- | --- |
| An organization Subject on a graph | `evidencelayer.build`, `conclusionsummaries`, `searchindex`, `workspace_counts` | Skipped: no weights, no layer entry (`Unbuilt`) |
| An organization handle (Done files a claim the researcher could not make through Promote yet) | `deleteimpact.projectCanonicalEntity` | Unreachable in this PR: nothing proposes an organization |
| A membership with no `membership_role` | `connectrules` filing | `DecisionIncomplete`, by the map's key rule; `connect.Create` refuses it without a term, so the composer requires one |
| The two bridges in the composer | `CitationComposerAuthoring` default arms | Generic "Connection" chrome, no reading sentence; saves role and dates (user, 2026-12-02) |
| The new edge and term Properties on bridge cards | `EvidenceCitedPropertyMarks` via `productMatrix` | Kept out of extra rows by STEP-5 |

### Scale

None — registry rows and one more palette tool; no new read or loop.

### Edges

- **Assumptions.** `connectrules.Connect` takes the first rule per pair: every new pair is unique (T-3). `Edge` is scoped by bridge type, so `person` on three bridges does not collide (T-3). `KeysOnType` keys membership on its role (map rule).
- **Neighbors.** person→event stays `participation`; event→organization is `organization_participation`, not `location` (T-3). organization↔organization refuses by default (T-3).
- **Removed inputs.** None — no rule decides or drops an input.
- **Real data.** AC-2.2's 11 types; 7 + 1 new terms; 3 new prefixes checked against the 22 in use and the dogfood catalog (D-8).
- **Untrusted size.** None — compiled tables.

### Schema

None — Install rows only; no migration.

### Go core

| Package | Change |
| --- | --- |
| `core/vocabkey` | D-1 row and the consts in Codebase fit |
| `core/vocabkey/vocabkeytest` | `Unbuilt = map[string][]string{vocabkey.Organization: {LayerLocation, LayerSummaries, LayerSearch, LayerWire}}` |
| `core/connectrules` | D-4 |
| `core/database/subjectvocab/registry.go` | Types, Properties, bindings, terms below |
| `core/segmentcompare/segmentcomparetest` | `Terms()` gains `BridgeOrganizationMembership: {TermMember: {}}` |

| Seed row | Label | Description | Value |
| --- | --- | --- | --- |
| type `organization` | Organization | A body people belonged to: a household, a regiment, an employer, a congregation, a club or a school. | root, placeable, 3, `ORG`/`COR` |
| type `organization_membership` | Membership | Association between a person and an organization they belonged to, with a role and dates. | bridge, citation at create, 8, `MBR`/`CMB` |
| type `organization_participation` | Organization participation | Association between an organization and an event it took part in. | bridge, citation at create, 9, `OPT`/`COP` |
| `organization_name` | Organization name | Name of an organization as a record gives it. Not a personal NameValue. More than one value is allowed. | text, multiple |
| `organization_type` | Organization type | Kind of organization (household, military, …). Product term vocabulary; add your own terms. | term |
| `organization` | Organization | Target hint: organization | subject |
| `membership_role` | Membership role | The person's role in the organization (member, …). Product term vocabulary; add your own terms. | term |

Presentation: `subjectType.<key>`, `subject_<key>`.

### FFI

None — `ListConnectRules` and `GetPropertiesWorkspace` carry the new rows; disambiguation is a free string.

`api/ffi/swift_vocabulary_test.go`: `seededTermEnums` gains `{"SeededMembershipRoleTerm", "membership_role"}`.

### macOS

From the brief's inventory.

| Building block | Component | Home | Notes |
| --- | --- | --- | --- |
| Organization card | Subject card | `EvidenceCardView.swift` | No change: reads the kind's set, mark, copy |
| Color set | `PVKindColorSet.organization` | `PVColor.swift` | `subjectOrganization*` tokens |
| Marks | `PVMarkKey` | `PVMark.swift`, `Assets.xcassets/Marks/provenencia_subject_organization{,_membership,_participation}.imageset` | SVGs from `og-1`; `Contents.json` as `provenencia_subject_place_relationship`'s |
| Sentences | `ConnectionSentenceRegistry` | `ConnectionSentenceRegistry.swift`, `L10n.EvidenceGraph` | D-7 |
| Edit titles | `editDialogTitle` | `EvidenceGraphModel.swift` | Two arms |
| Refusal | Toast | `L10n.EvidenceGraph.connectInvalidPairBody` | Value only |

States: as every card's (OG-1). Accessibility: mark names (OG-2); `deleteAccessibility(kind:)` speaks the raw key as for every kind today.

### Strings

New, in `L10n` and `Localizable.xcstrings`:

| Key | Value |
| --- | --- |
| `PrimaryKindCopy.organization` (16 keys, S17-17 patterns with `organization`) | Organizations; New Organization; Search organizations; No organizations match “%@”; These may be the same organization. Combine them on the Evidence graph, or pick another target for one row.; Add organization; Click the grid to place an organization; Add organization; Edit organization; New organization; Open organization page; Open organization %@; This promotion is removed. The cards stay on the graph, and the organization stays.; The check for whether this organization is deleted could not run. Confirming may still delete this organization. The cards stay on the graph.; %@ has no other records, so this organization is deleted. The cards stay on the graph.; Organization |
| `evidenceGraph.edit.organizationMembershipTitle`, `…organizationParticipationTitle` | Edit membership; Edit organization participation |
| `evidenceGraph.bridge.summary.organizationMembership` (person, role, organization) | %1$@ belonged to %3$@ as %2$@ |
| `…organizationMembershipFallback`, `…organizationMembershipRoleOnly`, `…organizationMembershipBare` | %1$@ belonged to %2$@; Belonged as %@; Belonged to |
| `evidenceGraph.bridge.sentence.membershipMember`, `…membershipMemberPhrase` | %1$@ was a member of %2$@; Member of |
| `evidenceGraph.bridge.summary.organizationParticipation`, `…organizationParticipationBare` | %1$@ took part in %2$@; Took part in |
| `designSystem.mark.subjectOrganization`, `…subjectOrganizationMembership`, `…subjectOrganizationParticipation` | Organization subject; Membership bridge; Organization participation bridge |
| `propertyTerm.membershipRole.member` | Member |

Changed: `evidenceGraph.connectInvalidPairBody` → OG-7's body. Where the board's agreed copy differs, the board wins; record it in the Landed note.

## 7. Steps

**STEP-1 — Seed the kind and the bridges**
Files: `vocabkey.go`, `vocabkeytest.go`, `connectrules.go`, `registry.go`, `core/segmentcompare/segmentcomparetest/terms.go`, and the Go tests in §4. Skill: `add-seeded-vocabulary`.
Do: D-1 to D-6; the Go core tables.
Check: `CGO_ENABLED=1 go test -tags fts5 ./core/...` passes.

**STEP-2 — Marks**
Files: three imagesets, `PVMark.swift`, `L10n.swift`, `Localizable.xcstrings`, `PVGlyphTests.swift`. Skill: `add-ui-component`.
Do: OG-2; SVGs exported from the design system, `stroke="currentColor"`, no baked color. The marks land before the enum cases, so `evidenceKindsAgreeWithTheSubjectRule` holds at every step.
Check: `xcodebuild test -project macos/Provenencia.xcodeproj -scheme Provenencia -destination 'platform=macOS' CODE_SIGNING_ALLOWED=NO -only-testing:ProvenenciaTests/PVGlyphTests` passes.

**STEP-3 — The organization kind**
Files: `EvidenceGraphSnapshot.swift` (`EvidencePrimaryKind`), `ConclusionVocabulary.swift` (`organizationName`), `PrimaryKindDescriptor.swift`, `L10n.swift`, `Localizable.xcstrings`, `PVColor.swift`, `KindColorsTests.swift`, `EvidenceGraphSnapshotTests.swift`. Skill: `add-localized-string`.
Do: the case; D-10; `PVKindColorSet.organization` reads the five tokens; delete S17-03's "no kind reads them yet" comment; `KindColorsTests` gains organization's block and drops it from the neutral list.
Check: the same command with `-only-testing:ProvenenciaTests/KindColorsTests -only-testing:ProvenenciaTests/PrimaryKindDescriptorTests -only-testing:ProvenenciaTests/EvidenceGraphSnapshotTests -only-testing:ProvenenciaTests/PVGlyphTests` passes.

**STEP-4 — The two bridges**
Files: `EvidenceGraphSnapshot.swift` (`EvidenceBridgeKind`), `ConclusionVocabulary.swift` (`membershipRole`, `SeededMembershipRoleTerm`), `ConnectionSentenceRegistry.swift`, `EvidenceGraphModel.swift`, `L10n.swift`, `Localizable.xcstrings`, `ConnectionSentenceRegistryTests.swift`, `EvidenceBridgeEdgeSummaryTests.swift`, `swift_vocabulary_test.go`.
Do: the two cases with their `editDialogTitle` arms, D-7, D-9, the Strings table and the refusal body.
Check: `-only-testing:ProvenenciaTests/ConnectionSentenceRegistryTests -only-testing:ProvenenciaTests/EvidenceBridgeEdgeSummaryTests -only-testing:ProvenenciaTests/PVGlyphTests` pass; `CGO_ENABLED=1 go test -tags fts5 ./api/ffi/ -run TestSwiftVocabularyMatchesGo` passes.

**STEP-5 — Fakes follow Go**
Files: `GenealogyStore.swift` (`productMatrix`: both directions of each bridge with their edges and disambiguation, organization↔place refused), `FakeStore.swift` (`syntheticPresentation`: organization root at 3, the two bridges at 8, 9, the rest renumbered as AC-2.2).
Check: `-only-testing:ProvenenciaTests/EvidenceGraphSnapshotTests -only-testing:ProvenenciaTests/ConnectEndpointBindingTests` pass.

**STEP-6 — Dogfood script**
Files: `bin/reseed-organizations/main.go` *(new, gitignored)*.
Do: D-8. Run it on a copy of a catalog created at `a6f2686` (AC-3.1), and on one with an edited seed label and one with an `ORG` type (AC-3.2).
Check: outputs pasted into the PR body.

**STEP-7 — Docs and version**
Files: `docs/seeded-vocabulary.md` §3.1–3.4; `docs/catalog-refs.md` (63: add `ORG`, `MBR`, `OPT` and `COR`, `CMB`, `COP`); `docs/conclusion-layer-data-model.md` §5.3 and §6 kind lists; `VERSION`, `core/version.go`, `MARKETING_VERSION`; `completed.md`, the map row, this plan; `design/` (brief to archive).
Check: `scripts/check-pr.sh` prints `check-pr: PASS`.

Commits: one per behavior. The subject is one full imperative sentence that says what changed for the researcher, ending in a period, like the rest of `git log` ("Restore list scroll after the sort is applied."). No WIP commits.

## 8. Tests

| ID | Layer | File · test | Case: input → expected | Covers |
| --- | --- | --- | --- | --- |
| T-1 | Go | `vocabkey_test.go` `TestPrimaryKinds`, `TestKindFactsArePrimaryKinds` (updated) | Four kinds; organization → `organization_name` | AC-2.1 |
| T-2 | Go | `subjectvocab_test.go` `TestAllTypesPaletteSortFollowsBoardOrder` (updated), `TestInstallMatchesRegistry`; `core/database/subjectvocab/vocabkey_test.go` `TestVocabKeysMatchSeed` (new consts in its lists), `TestTitlePropertiesAreBound` | AC-2.2 order; every new const seeded; title bound | AC-2.2, D-1 |
| T-3 | Go | `connectrules_test.go` `TestOrganizationBridges` *(new, table)*; `TestBridgeAuthoredOnce` (6) | person→organization, organization→person → membership, disambiguation `membership_role`; organization↔event → organization participation, none; organization↔place refused; organization↔organization refused; person→event still participation; `Edge("organization_membership","organization")` = organization | AC-2.3, D-4 |
| T-4 | Go | `subjectvocab_test.go` `TestOrganizationBindings` *(new)* | Install → AC-2.4 rows, sort orders and locks | AC-2.4, D-5 |
| T-5 | Go | `segment_section_test.go`, `evidencelayer_test.go` `TestLoadCoversEveryConnectRule` (D-6) | Pass; want excludes the two new bridges | D-6 |
| T-6 | Go | `TestSwiftVocabularyMatchesGo` | Passes | AC-2.5, D-9 |
| T-7 | Swift | `KindColorsTests` (updated), `PrimaryKindDescriptorTests` (kept) | Organization resolves to `subjectOrganization*`; its 16 keys name it | AC-1.2, D-10 |
| T-8 | Swift | `PVGlyphTests` (three rows added) | `organization` → `subjectOrganization`, the bridges likewise | AC-1.2 |
| T-9 | Swift | `ConnectionSentenceRegistryTests` `organizationBridgeWording` *(new)* | AC-1.3, AC-1.4, AC-1.5 sentences and phrases from slots | AC-1.3–1.5, D-7 |
| T-10 | Swift | `EvidenceBridgeEdgeSummaryTests.everyBridgeKindReadsItsTermFromTheSeededProperty` (two entries) | membership → `membership_role`; organization participation → `role` | D-7 |
| T-11 | Swift | `EvidenceGraphSnapshotTests` `organizationCardIsNamedByItsName` *(new)* | Organization Subject with `organization_name` "Royal Air Force" → `displayName` "Royal Air Force"; none and label "Smith household" → the label | AC-1.7 |

Must stay green: everything `scripts/check-pr.sh` runs. Most likely to break: `TestSwiftVocabularyMatchesGo`, `TestInstallRecordsOneRevision`, `check-localizable-xcstrings.py`, `CitationComposerModelTests` (reads `productMatrix`).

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
- [ ] The dogfood script's source, command and AC-3 outputs are in the PR body; the script is not committed
- [ ] PR description: what shipped, AC evidence, deviations, manual check
```

## 10. Manual check

On a new project:

1. AC-1.1, AC-1.2: open a graph; the palette has Organization fourth. Place one, label it "Smith household", cite Organization type Household. Compare with `og-2a`, `og-3`, `og-6` at Regular and Wide (`og-2b`), light and dark.
2. AC-1.3: add four people; Connect each to the household, pick Member and As of 31 Mar 1901 in the composer, save. Each Membership card reads "… was a member of Smith household"; compare with `og-4`.
3. AC-1.5: add Residence, 1901 and 12 Mill Lane, Leeds; Connect the household to the event and the event to the place. "Smith household took part in Residence, 1901".
4. AC-1.6: Connect the household to the place: the toast reads OG-7 (`og-5`).
5. AC-1.4, AC-1.7: add "Royal Air Force" (Organization name), a role Sergeant on the Properties page, a Membership from John with it.
6. Properties page: Organization strip in plum with its mark; the two bridges neutral.
7. AC-3.1, AC-3.2: run the dogfood script on a copy of the dogfood project; open it; repeat step 1. Run it again: no new revision. Run it on a copy with an edited seed label: it lists the row and writes nothing.

## 11. Risks and stop conditions

| Risk | Mitigation |
| --- | --- |
| A seed label edited in the dogfood project is overwritten | D-8 lists it first |
| The composer cannot save a Membership | Manual check 2; stop condition |

**Stop and report if:**

- The composer cannot save a Membership with a role and an As of date through its generic rows.
- A test outside §4 and §8 fails because organization is primary (a loop over `PrimaryKinds()` that does not skip a kind with no entry).
- Any D-2 prefix is in use in a new catalog or the dogfood copy.
- The board draws the type in the card header, colors a bridge card, or changes the edge rule (the brief's non-goals).
- The board's agreed copy differs from §6 Strings in meaning, not only wording.

## 12. Open questions

None.

## 13. PR

**Title:** S17-04 — Organizations on the Evidence graph
**Body:** objective in one sentence; what shipped against each US; AC evidence; the dogfood script, its command and its AC-3 output; deviations from the plan; manual check; `Plan: docs/deployment-plan/spike-17/prs/S17-04-organizations-on-the-graph.md`.
