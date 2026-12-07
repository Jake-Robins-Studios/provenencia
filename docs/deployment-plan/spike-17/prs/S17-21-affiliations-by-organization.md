# S17-21 — Affiliations by organization; Households block

**Status:** Landed in [#1180](https://github.com/Jake-Robins-Studios/provenencia/pull/1180) (2026-12-06)
**Spike / slice:** Spike 17 · Slice 5 — Organizations on the Person page
**Map row:** [`../deployment-plan.md`](../deployment-plan.md#pr-map)
**Brief:** [S17-D11](../design/archive/S17-D11-affiliations-by-organization.md), board agreed 2026-12-06
**Board:** the Person board [N9V52ewQjxeNvh3Az3YkXQ](https://claude.ai/artifact/N9V52ewQjxeNvh3Az3YkXQ), file `Person Detail - Vitals`, frames `ab-1a`, `ab-1b`, `ab-2`, `ab-3`, `ab-4` and `af-4` (row states), agreed 2026-12-06; the implementer runs locally and opens it, as for S17-11 and S17-12
**Depends on:** S17-11 (landed [#1167](https://github.com/Jake-Robins-Studios/provenencia/pull/1167)), S17-D11 (board agreed 2026-12-06)
**Blocks:** S17-13
**Branch:** `s17-21-affiliations-by-organization`
**Version bump:** minor — the Person page's Vitals changes for the researcher and the `Affiliation` wire message changes shape ([`docs/versioning.md`](../../../versioning.md)); `main` is 0.74.0 at planning, STEP-4 bumps it to 0.75.0
**Skills to load:** [`add-ffi-handler`](../../../../.agents/skills/add-ffi-handler/SKILL.md), [`add-ui-component`](../../../../.agents/skills/add-ui-component/SKILL.md), [`add-localized-string`](../../../../.agents/skills/add-localized-string/SKILL.md), [`add-swift-test`](../../../../.agents/skills/add-swift-test/SKILL.md), [`add-workspace-location`](../../../../.agents/skills/add-workspace-location/SKILL.md) (the Back stop moves to the organization)
**Rules that bind:** `.cursor/rules/go-tests.mdc`
**Context:** [organizations.md § Households](../organizations.md#households); working rules "Affiliations is a block on the Person page's Vitals section" (one row per organization, the grouping is display only, households are a block of their own), "Every organization obeys the simple rule; households are a registry exception" (this PR adds the registry), "Organization is a fourth primary kind, and kinds are data" (the block reaches Swift as an enum mapped onto descriptors)
**Planned:** 2026-12-06 against `main` @ `221e719`
**Review:** [`S17-21-affiliations-by-organization.review.md`](S17-21-affiliations-by-organization.review.md) — Fits / Ready with changes, every finding applied; 2 rounds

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

## Landed

- `main` was 0.74.2 at implementation, not 0.74.0; the minor bump is 0.74.2 to 0.75.0.
- `PersonAffiliationRowModel` gains a computed `textLines` (the type line when not empty, then `lines`), which the row draws; the plan's macOS table named the same list inline.

## 1. Objective

A soldier who was a Private and then a Sergeant in one regiment shows the regiment once, with a line per role and its dates. A person's census households move out of Affiliations into a **Households** block of their own, above Affiliations on Vitals, so the households read apart from the parish, the regiment and the employer. Which block an organization goes in is decided by a new organization type registry in the engine, with one entry (`household`); every other type, a researcher-added one included, stays under Affiliations.

**Why now.** It is bar outcome 4's "once, with each role" and "Households have a block of their own" (user, 2026-12-06). S17-13 hangs its household line on the registry and the household row this PR adds.

**What stays.** `persondetail.Affiliations` stays the one membership walk, one entry per membership, which the Timeline's via rows read. The Promote rule (a change of role is a new membership). The detail read stays one RPC and one query key. The row's mark, title, chevron, focus and button. The Vitals rows and every other section.

## 2. User stories

**US-1.** As a researcher, I see each organization a person belonged to once, with every role and its dates.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-1.1 | John is a `Private` in "Royal Air Force" (type military) 1917–1918 and a `Sergeant` in it 1918–1919 | One Affiliations row "Royal Air Force", type line "Military", lines "Private · 1917–1918" then "Sergeant · 1918–1919"; the header count is "1" |
| AC-1.2 | Mary: org A memberships as of 1911 and as of 1899; org B as of 1901; org C undated | Rows A, B, C; A's lines are 1899 then 1911 |
| AC-1.3 | One organization: an undated membership `Treasurer` and a `Member` as of 1905 | One row, placed by 1905; lines "Member · as of 1905", then "Treasurer" |
| AC-1.4 | An organization titled by its ref, with no type, and one membership with no role and no dating | The row shows the ref in mono and nothing under it |
| AC-1.5 | Two organizations whose earliest memberships share a date, "Zeta Club" and "Alpha Club" | Alpha Club, then Zeta Club |

**US-2.** As a researcher, I see a person's households apart from their other affiliations.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-2.1 | Mary is a `member` as of 1911 of "the Smith household" (research label), seeded type household, and a `member` of "St Mary's Church" (type religious) | Vitals rows, then "Households" (count "1") with "the Smith household" in italic and the line "Member · as of 1911" and no type line, then "Affiliations" (count "1") with "St Mary's Church", type line "Religious", line "Member" |
| AC-2.2 | A person whose only membership is in a household | Households block; no Affiliations header |
| AC-2.3 | An organization whose type is a researcher-added term keyed `household` | Its row is under Affiliations, with its type line |
| AC-2.4 | An organization with no type | Under Affiliations |
| AC-2.5 | A person with no membership | Neither header; Vitals as today |
| AC-2.6 | With Mary's page open, the church is retyped to household on its graph and promoted | The detail read reloads and the church row moves to Households |

**US-3.** As a researcher, I open an organization from either block and come back to it.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-3.1 | Click (or Return on) a row in either block | That organization's page opens |
| AC-3.2 | Back from it | Vitals shows; the keyboard is on that organization's row, in its block |

**US-4.** As the engine, I decide each row's block, and the app draws what it is sent.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-4.1 | A test registry that gives a fake type `club` the Households block | A `club` organization's row has the Households block; with an empty registry every row has the Affiliations block |
| AC-4.2 | Every block the engine has | Maps to a wire value that is not UNSPECIFIED |
| AC-4.3 | Every wire block value but UNSPECIFIED | Maps to a Swift block; UNSPECIFIED and an unrecognized value map to none |
| AC-4.4 | A person with 20 memberships, second open | No record table read, 0 graph queries |

## 3. Scope

| In | Covered by |
| --- | --- |
| The organization type registry and its `household` entry; `vocabkey.OrganizationHousehold` | STEP-1, AC-2.1, AC-2.3, AC-2.4, AC-4.1 |
| Grouping memberships into one row per organization, with its block (AB-3, AB-5); the Timeline reads the same grouping | STEP-1, AC-1.1 – AC-1.5 |
| The `Affiliation` wire message regrouped; `AffiliationBlock` enum | STEP-2, AC-4.2 |
| Swift model, wire mapping, block descriptors | STEP-3, AC-4.3 |
| Households and Affiliations blocks, row with type line and membership lines (AB-1, AB-2, AB-4, AB-6, AB-W1) | STEP-3, AC-2.1, AC-2.2, AC-2.5 |
| The Back stop is the organization (AB-7) | STEP-3, AC-3.1, AC-3.2 |
| Version, docs | STEP-4, STEP-5 |

| Out | Home |
| --- | --- |
| The household line ("Also in this household") and the co-members capability | S17-13 |
| A different bridge or a household role: the data stays `organization_membership`, role `member` | not planned (working rule) |
| Merging a run of roles into one line | [organizations-later](../../../ideas/organizations-later.md) |
| A fold on rows or lines | not planned (map Scale: 20 memberships) |
| Households or Affiliations on another page; members on the Organization page | [organizations-later](../../../ideas/organizations-later.md) (members) / not planned |
| Swift preview or FakeStore seeding of affiliations | not planned (none exists today) |

## 4. Current state

| Area | Where | Today |
| --- | --- | --- |
| Membership walk | `core/database/persondetail/affiliations.go` `Affiliation`, `Affiliations` | One entry per membership, in date order (earliest dating, undated last; ties by the Organizations list's title order, then association ref). Stays as it is; this PR groups its output |
| Timeline reader | `core/database/persondetail/timeline.go` `PersonEvents` (calls `Affiliations`), `orgEvents`, `viaOrganizations` | `orgEvents` groups the affiliations by organization in first-appearance order by hand (`orgs`, `windows`); `viaOrganizations` walks them again for each organization once. A second copy of the grouping this PR needs |
| Org type | `conclusionsummaries.OrganizationSummary.Type` (`TermFacts`, `.Term *Term`); `Term.ProductKey()` in `core/database/conclusionsummaries/events.go` | The kept type's key, "" for a researcher term or none |
| Term keys | `core/vocabkey/vocabkey.go` (`EventType`, `Role`, `BridgeTerm` typed keys); `core/database/subjectvocab/vocabkey_test.go` seeded-term table | No organization type key |
| Seed | `core/database/subjectvocab/registry.go` `organization_type` `household` | Seeded |
| Detail handler | `api/ffi/handlers/conclusion_summaries.go` `summaryByKind[vocabkey.Person].prepare` | Calls `persondetail.Affiliations`, maps it with `affiliationsProto` |
| Mapper | `api/ffi/handlers/conclusion_detail.go` `affiliationsProto`; `derivedRowKinds` map | One wire row per membership. `derivedRowKinds` is the enum-map precedent |
| Wire | `api/proto/engine.proto` `ConclusionDetail.affiliations = 10`, `message Affiliation` (fields 1–4) | Per membership. `MetadataWorkspaceEntry`'s `reserved 3, 8;` is the precedent for retiring fields |
| Swift model | `macos/App/Platform/GenealogyStore.swift` `CatalogAffiliation`; `macos/App/Platform/GoStore.swift` `mapAffiliation`, `CatalogDerivedRowKind.init?(wire:)` / `wire` | Per membership. `CatalogDerivedRowKind` is the Swift enum-map precedent, and `compactMap(Self.mapDerivedRow)` drops an unmapped row |
| Content | `macos/App/Features/Conclusions/PersonDetailContent.swift` `affiliations` | `[PersonAffiliationRowModel]`, one per membership |
| Block and row | `macos/App/Features/Conclusions/PersonAffiliationsSection.swift` `PersonAffiliationsSection`, `PersonAffiliationRow`, `PersonAffiliationRowModel` | One block titled "Affiliations"; row `id` is the association id; one `facts` line |
| Vitals | `macos/App/Features/Conclusions/PersonDetailView.swift` `PersonDetailSections` `.vitals` | Draws `PersonAffiliationsSection(rows:)` once |
| Copy | `macos/App/Platform/L10n.swift` `L10n.Conclusions.affiliationsSection`, `affiliationsCount(_:)` | "Affiliations"; the count is named for and commented as memberships |
| Section precedent | `macos/App/Features/Conclusions/PlaceRelationshipRow.swift` `ConclusionDetailSection`, `ConclusionDetailRelationshipSection` | A titled list of related rows drawn once per section, each with its own `@FocusState` and `conclusionAnchorRestore([.related])` |
| Tests | `core/database/persondetail/affiliations_test.go` `TestAffiliations`, `TestAffiliationsRecordInputs`; `api/ffi/handlers/conclusion_detail_test.go` `TestGetConclusionDetailAffiliations`, `TestGetConclusionDetailAffiliationsWarm`, `affiliationsWorld`; `api/ffi/handlers/provenance_records_test.go` `TestDerivedRowKindsCoverEveryLifeRow`; `macos/ProvenenciaTests/PersonDetailTests.swift` `affiliation(...)`, `affiliationRowsWordTypeRoleAndDating`, `affiliationRowOpensTheOrganization` | The two handler tests and the two Swift tests read the per-membership wire and change |

**Precedent.** `lifelineTypes` in `core/database/persondetail/lifeline.go` for the registry (an unexported type, one package var, tests pass a fake). `derivedRowKinds` + `TestDerivedRowKindsCoverEveryLifeRow` for the Go enum map and its parity test; `CatalogDerivedRowKind(wire:)` for Swift. `PrimaryKindDescriptor` (`macos/App/Features/Workspace/Session/PrimaryKindDescriptor.swift`) for the block descriptor. `ConclusionDetailRelationshipSection` for one view drawn per block. S17-11 ([#1167](https://github.com/Jake-Robins-Studios/provenencia/pull/1167)) for everything else in the row.

## 5. Decisions

| ID | Decision | Why | Rejected |
| --- | --- | --- | --- |
| D-1 | The registry lives in `persondetail`, keyed by `vocabkey.OrganizationType`, looked up through `Term.ProductKey()` of the organization's kept type; it has one lookup, `rule`, returning a whole `organizationRule` | Working rule; a researcher term keyed `household` is not the product's (AC-2.3); a later capability is a field, not another lookup | A `household` check in the handler or Swift; one method per capability |
| D-2 | No entry, no type, or a rule with no block reads as `BlockAffiliations`, in `organizationRule.Block()` | Working rule's default; S17-13 may register a capability without a block | A fallback in Swift |
| D-3 | One grouping, `byOrganization`: first-appearance order, memberships in the order given. `AffiliationRows` and `orgEvents` both use it | `Affiliations`' order already gives AB-3 and AB-5; `orgEvents` holds the same grouping by hand today | A new comparator; a second grouping beside `orgEvents`' |
| D-4 | The handler calls `persondetail.AffiliationRows` alone and maps it | Working rule: the handler only maps | Grouping in the handler |
| D-5 | The wire regroups `Affiliation` in place: fields 1, 3, 4 reserved, the memberships in a new message | Field 10 and the message name stay; the dylib and app ship together | A second `ConclusionDetail` field beside the old one |
| D-6 | A Go row's memberships are `Affiliation` values; each carries the row's organization, the same value from one read | No near-copy type in Go; the wire drops the repeat | A Go `AffiliationMembership` type |
| D-7 | Swift's block enum lists households first; its case order is the draw order. An unmapped wire block drops its row | Households above Affiliations (user, 2026-12-06); as `mapDerivedRow` drops an unknown kind | Order sent by the engine |
| D-8 | The block descriptor carries the heading and `showsType`, and the row model reads the descriptor; Households hides the type line (user, 2026-12-06). No view reads an organization type | Working rule: Swift draws what it is sent | A type check in the row; a Bool parameter |
| D-9 | The row's id is the organization id | Working rule: the stop is the organization; an organization sits in one block | The first membership's association id |
| D-10 | One view per block, as `ConclusionDetailRelationshipSection` is drawn per Place section | Ids are disjoint across blocks, so each block's restore resolves only its own | One view with two headers |
| D-11 | One count key for both blocks, renamed for what it counts: organization rows | One "%lld" string; "affiliations" would misname the Households count | A second count key |

**Rules this plan bends.** None.

## 6. Design

### Codebase fit

| New *(this PR adds)* | Kind | Closest existing | Why not reuse or extend it |
| --- | --- | --- | --- |
| `vocabkey.OrganizationType` *(new)* string type, `OrganizationHousehold OrganizationType = "household"` *(new)* | const | `vocabkey.EventType`, `EventBurial` | Same shape for the organization_type term |
| `core/database/persondetail/organizationtypes.go` *(new)*: `type AffiliationBlock int` with `BlockAffiliations`, `BlockHouseholds` (iota + 1), `var AffiliationBlocks = []AffiliationBlock{BlockAffiliations, BlockHouseholds}`; `type organizationRule struct{ block AffiliationBlock }` with `func (r organizationRule) Block() AffiliationBlock` (zero → `BlockAffiliations`); `type organizationTypes map[vocabkey.OrganizationType]organizationRule`; `var orgTypes = organizationTypes{vocabkey.OrganizationHousehold: {block: BlockHouseholds}}`; `func (t organizationTypes) rule(org conclusionsummaries.OrganizationSummary) organizationRule` = `t[vocabkey.OrganizationType(org.Type.Term.ProductKey())]` (the zero rule on a miss; no entry is keyed "") | registry | `lifelineTypes` | Keyed by organization type, not event-and-role |
| `persondetail.AffiliationRow` *(new)* `{ Organization conclusionsummaries.OrganizationSummary; Block AffiliationBlock; Memberships []Affiliation }`, in `affiliations.go` | type | `Affiliation` | One organization's row (D-6) |
| `byOrganization(affiliations []Affiliation) []AffiliationRow` *(new)*, in `affiliations.go` | func | `orgEvents`' `orgs`/`windows` loop | Moves that loop to one owner: rows in first-appearance order, `Organization` from the first entry, `Block` unset (its doc comment says only `AffiliationRows` sets it); nil for no entries |
| `persondetail.AffiliationRows(c *database.Catalog, entityID []byte, in *graphcache.PageInputs) ([]AffiliationRow, error)` *(new)*, in `affiliations.go`, and unexported `organizationTypes.affiliationRows(affiliations []Affiliation) []AffiliationRow` it calls with `orgTypes` | func | `Affiliations` | `Affiliations`, `byOrganization`, then `Block = t.rule(row.Organization).Block()` per row. Tests call `affiliationRows` on a fake registry |
| `AffiliationBlock` enum, `AffiliationMembership` message *(new)*; `Affiliation` regrouped | proto | `DerivedRowKind`, `DerivedRow` | Sketch under FFI |
| `affiliationBlocks map[persondetail.AffiliationBlock]engine.AffiliationBlock` *(new)*; `affiliationsProto` takes `[]persondetail.AffiliationRow` | Go | `derivedRowKinds`, `derivedRowsProto` | Same pattern |
| `CatalogAffiliationBlock` *(new)* `enum: String, CaseIterable, Sendable { case households, affiliations }`, `init?(wire:)` and `wire` in `GoStore.swift`; `CatalogAffiliationMembership` *(new)* `{ association, role, dating }` (the three fields `CatalogAffiliation` has today); `CatalogAffiliation` becomes `{ organization; block: CatalogAffiliationBlock; memberships: [CatalogAffiliationMembership] }`; `mapAffiliation` returns `CatalogAffiliation?` | Swift | `CatalogDerivedRowKind`, `mapDerivedRow` | Same pattern |
| `PersonAffiliationBlockDescriptor` *(new)* `{ title: LocalizedStringResource; showsType: Bool }`, `extension CatalogAffiliationBlock { var descriptor }` (one arm per case), in `PersonAffiliationsSection.swift` | Swift | `PrimaryKindDescriptor` | A block's copy and row options |
| `PersonAffiliationBlockModel` *(new)* `{ block: CatalogAffiliationBlock; rows: [PersonAffiliationRowModel] }`, `Identifiable` by `block`; `PersonDetailContent.affiliationBlocks` replaces `affiliations` | Swift | `ConclusionDetailSection` | That model carries Place copy (aside, empty text, omitted count); here the title is the descriptor's |
| `PersonAffiliationRowModel`: `facts` replaced by `typeLine: String` and `lines: [String]`; `init(_ affiliation: CatalogAffiliation, descriptor: PersonAffiliationBlockDescriptor, locale: Locale = .autoupdatingCurrent)` | Swift | itself | Row shape changes |
| `L10n.Conclusions.householdsSection` *(new)*; `affiliationsCount(_:)` renamed `organizationRowsCount(_:)` | key | `affiliationsSection`, `picturesCount` | The second heading; the count names what it counts |

**Builds on.** `persondetail.Affiliations` (unchanged), `ConclusionDetailRelationshipSection`'s per-section shape, the `lifelineTypes` registry shape, the `derivedRowKinds` and `CatalogDerivedRowKind` enum maps, `PrimaryKindDescriptor`, S17-11's row and `factsJoin`.
**Deletes.** `orgEvents`' hand grouping (`orgs`, the `windows` build loop) and `viaOrganizations`' walk over `[]Affiliation` (both read `byOrganization`'s rows); `PersonAffiliationRowModel.facts`; `PersonDetailContent.affiliations`; the per-membership fields of `CatalogAffiliation` (moved to `CatalogAffiliationMembership`); `affiliationsProto`'s per-membership body; wire fields `Affiliation.association`, `role`, `dating` (reserved).
**Next adds.** S17-13 adds `coMembers bool` to `organizationRule`, read off the same `rule` lookup, sets it on the `household` entry, computes a row's windows from its `Memberships`, adds an optional co-members field to `AffiliationRow` and to the wire `Affiliation`, and a line in `PersonAffiliationRow` drawn when present. A later type exception (institutions) is one map entry.

### Reach

| New path or state | Destination | Checked: resets on the new id · handles a missing referent · shows the state |
| --- | --- | --- |
| Back to Vitals with a `.related` anchor holding an organization id | `PersonAffiliationsSection` `conclusionAnchorRestore([.related])`, once per block | Each block resolves ids among its rows; an id in neither (the org merged or the membership gone) leaves the page at its top. An anchor written by S17-11 (an association id) resolves to nil the same way |
| An organization retyped between blocks while the page is open | `PersonDetailSections` `.vitals` | The detail read reloads (the org node is recorded); the row is drawn in its new block |

### Scale

At the map's Scale (a person with 20 memberships): the walk is S17-11's, unchanged; the grouping is one pass over 20 entries with a map by organization id; the Timeline does the same work it does today, through `byOrganization`. No write changes; the recorded inputs are `Affiliations`' own (T-4).

### Edges

- **Assumptions.** `Affiliations` returns rows sorted by dating, stable over title order (`SortByDating` is stable); D-3 relies on it, T-2 pins it with the AC-1.2 and AC-1.3 data. The Timeline's `orgEvents` already relied on first-appearance order; moving it onto `byOrganization` keeps that order (the timeline tests pin it). An organization appears in one block: the block is a function of the organization alone.
- **Neighbors.** Product `household` → Households; researcher term keyed `household` → Affiliations; no type → Affiliations; an organization with two kept types → its rank-1 type, as `OrganizationSummary.Type` holds (T-1, T-2).
- **Removed inputs.** A merged or provisional organization or association: no entry from `Affiliations`, so no row and no line. A retyped organization moves block on reload (T-2 retype case).
- **Real data.** The seed has nine organization types; only `household` has an entry, so eight seeded types and every researcher type fall to Affiliations.
- **Untrusted size.** Memberships per person are bounded only by records; grouping is linear in them.

### Schema

None — no catalog change.

### Go core

| Package | Change |
| --- | --- |
| `core/vocabkey` | `OrganizationType`, `OrganizationHousehold` |
| `core/database/subjectvocab` | `vocabkey_test.go` seeded-term table gains `{vocabkey.PropertyOrganizationType, string(vocabkey.OrganizationHousehold)}` |
| `core/database/persondetail` | `organizationtypes.go` *(new)*; `AffiliationRow`, `byOrganization`, `AffiliationRows` in `affiliations.go`, per Codebase fit. `timeline.go`: `PersonEvents` passes `byOrganization(affiliations)` to `orgEvents`, which takes `[]AffiliationRow` and builds a row's windows with `membershipWindow` over `row.Memberships`; `viaOrganizations` takes the rows and returns `row.Organization` for each named one, in row order |

Errors: none new.

### FFI

`api/proto/engine.proto`:

```proto
// Affiliation is one organization a Person belongs to (S17-21): the
// organization, the Vitals block its row goes in, and the person's
// memberships in it, in date order.
message Affiliation {
  reserved 1, 3, 4;
  reserved "association", "role", "dating";
  OrganizationSummary organization = 2;
  AffiliationBlock block = 5;
  repeated AffiliationMembership memberships = 6;
}

// AffiliationMembership is one membership: its association handle, the
// person's role and its dating.
message AffiliationMembership {
  CanonicalEntity association = 1;
  ConclusionTerm role = 2;   // absent when the membership has no role
  EventDating dating = 3;    // kind UNSPECIFIED when undated
}

// AffiliationBlock is the Person page Vitals block an Affiliation's row goes in.
enum AffiliationBlock {
  AFFILIATION_BLOCK_UNSPECIFIED = 0;
  AFFILIATION_BLOCK_AFFILIATIONS = 1;
  AFFILIATION_BLOCK_HOUSEHOLDS = 2;
}
```

`ConclusionDetail.affiliations`' comment becomes "a Person's organizations, one per organization, in date order of their earliest membership". The Person `prepare` calls `persondetail.AffiliationRows` and sets `out.Affiliations = affiliationsProto(rows)`. Regenerate with `./scripts/generate-proto.sh`.

### macOS

The frames in words, for an implementer without the board: Vitals rows; then the Households block (header "Households", count in its meta), then the Affiliations block (header "Affiliations", count), each only when it has rows, spaced by the page's `VStack`. A row: 32pt organization thumbnail, title (`PVTitleText`), under it the type line (Affiliations only, omitted when empty), then one line per membership ("Private · 1917–1918"), all lines the S17-11 facts-line style; a chevron; the whole row a button. Wide: one column at the Regular measure, centered.

| Building block | Component | Home | Notes |
| --- | --- | --- | --- |
| Vitals | `PersonDetailSections` `.vitals` | `PersonDetailView.swift` | `ForEach(content.affiliationBlocks) { PersonAffiliationsSection(block: $0) }` after `ConclusionDetailRowsSection` |
| Block | `PersonAffiliationsSection(block:)` | `PersonAffiliationsSection.swift` | Header title `block.block.descriptor.title`, meta `L10n.Conclusions.organizationRowsCount(rows.count)`; accessibility label the title; its own `@FocusState` and `conclusionAnchorRestore([.related])` over its rows' ids |
| Row | `PersonAffiliationRow` | same file | S17-11's row; `ForEach` of `ConclusionListTextLine` over `[typeLine]` (when not empty) + `lines`, enumerated for ids; identifier `persons.detail.affiliation.<organization id>`; Back stop `ConclusionSectionAnchor(part: .related, id: model.id)` |
| Row model | `PersonAffiliationRowModel(_:descriptor:locale:)` | same file | `id` = `affiliation.organization.entity.id`; `title`, `location` as today; `typeLine` = `OrganizationTypeDisplay.line` when `descriptor.showsType`, else ""; each line = `L10n.DesignSystem.factsJoin([role, dating])` worded as today, empty lines dropped; `accessibilityLabel` = `L10n.DesignSystem.spokenJoin([title.spokenText, typeLine] + spokenLines) ?? title.spokenText`, where each spoken line is `L10n.DesignSystem.spokenJoin([role, dating])`, never the " · " line |
| Content | `PersonDetailContent.affiliationBlocks` | `PersonDetailContent.swift` | `CatalogAffiliationBlock.allCases.compactMap { block in` the detail's affiliations with `.block == block`, in the engine's order, each `PersonAffiliationRowModel($0, descriptor: block.descriptor, locale:)`; nil when none `}` |

States: loading, error and refreshing are the page's. No membership → no block.

### Strings

L10n keys *(new)*: `L10n.Conclusions.householdsSection` = "Households" (`conclusions.detail.households`). Renamed: `L10n.Conclusions.affiliationsCount` / `conclusions.detail.affiliationsCount` → `organizationRowsCount` / `conclusions.detail.organizationRowsCount`, "%lld", comment "rows in an Affiliations or Households block on a Person page; argument is organization count". Removed: none.

## 7. Steps

**STEP-1 — Registry and grouping**
Files: `core/vocabkey/vocabkey.go`, `core/database/subjectvocab/vocabkey_test.go`, `core/database/persondetail/organizationtypes.go` *(new)*, `organizationtypes_test.go` *(new)*, `affiliations.go`, `affiliations_test.go`, `timeline.go`.
Do: per Go core; in `affiliations_test.go` add `affWorld.rows()` beside `read()`, calling `persondetail.AffiliationRows`.
Check: `CGO_ENABLED=1 go test -tags fts5 ./core/vocabkey/... ./core/database/subjectvocab/... ./core/database/persondetail/...` passes (T-1, T-2, T-3, and the unchanged timeline tests).

**STEP-2 — Wire**
Files: `api/proto/engine.proto`, `api/proto/engine/engine.pb.go` and `macos/App/Platform/Generated/engine.pb.swift` (both regenerated), `api/ffi/handlers/conclusion_summaries.go`, `api/ffi/handlers/conclusion_detail.go`, `api/ffi/handlers/conclusion_detail_test.go`. Skill: `add-ffi-handler`.
Do: per FFI; `./scripts/generate-proto.sh`. If `protoc`, `protoc-gen-go` or `protoc-gen-swift` is missing, stop and report.
Check: `CGO_ENABLED=1 go test -tags fts5 ./api/...` passes (T-4, T-5, T-6). The Swift target does not build again until STEP-3 ends.

**STEP-3 — Swift: model, content and blocks**
Files: `macos/App/Platform/GenealogyStore.swift`, `macos/App/Platform/GoStore.swift`, `PersonDetailContent.swift`, `PersonAffiliationsSection.swift`, `PersonDetailView.swift`, `L10n.swift`, `Localizable.xcstrings`, `macos/ProvenenciaTests/PersonDetailTests.swift`. Skills: `add-localized-string`, `add-swift-test`, `add-ui-component`, `add-workspace-location`.
Do: the Swift rows of Codebase fit and macOS, with `affiliations: resp.affiliations.compactMap(Self.mapAffiliation)`; the test helper `affiliation(...)` builds the new `CatalogAffiliation` (organization, block, memberships).
Check: `xcodebuild test -project macos/Provenencia.xcodeproj -scheme Provenencia -destination 'platform=macOS' -only-testing:ProvenenciaTests/PersonDetailTests` passes (T-7, T-8, T-9); the app shows `ab-1a`, and Back from an organization opened from either block puts the keyboard on its row.

**STEP-4 — Version and whole check**
Files: `VERSION`, `core/version.go`, the four `MARKETING_VERSION` lines in `macos/Provenencia.xcodeproj/project.pbxproj`.
Do: 0.74.0 → 0.75.0; `scripts/check-pr.sh`; the manual check.
Check: `check-pr: PASS`.

**STEP-5 — Docs**
Files: `docs/deployment-plan/spike-17/completed.md`, `deployment-plan.md` (map row), this plan (status, Landed note), `design/S17-D11-affiliations-by-organization.md` → `design/archive/`, `design/README.md`; `docs/macos-client-patterns.md` (in § One sectioned detail page, "Vitals ends with the Affiliations block, one row per membership drawn from the detail read, with no section or query key of its own" → "Vitals ends with the Households and Affiliations blocks, one row per organization drawn from the detail read, with no section or query key of their own"); `.agents/skills/add-workspace-location/SKILL.md` ("Person affiliations" → "Person affiliations and households"); doc comments: `ConclusionSectionAnchor.Part.related` → "A related handle's row: a Place's relationships, and a Person's Households and Affiliations rows under Vitals."; `CatalogConclusionDetail.affiliations` → "A Person's organizations, one per organization, each with its Vitals block (S17-21). Empty for every other kind."; `PersonAffiliationsSection` → "A Households or Affiliations block under a Person's Vitals rows (S17-21, board S17-D11): one row per organization, in the engine's order. Nothing draws when the block has no rows."
Do: per the Definition of done; the `completed.md` paragraph follows S17-11's.
Check: `python3 scripts/check-plan-docs.py` on the changed plan docs passes; `scripts/check-guidance-names.py` passes.

Commits: one per behavior. The subject is one full imperative sentence that says what changed for the researcher, ending in a period, like the rest of `git log` ("Restore list scroll after the sort is applied."). No WIP commits.

## 8. Tests

| ID | Layer | File · test | Case: input → expected | Covers |
| --- | --- | --- | --- | --- |
| T-1 | Go | `core/database/persondetail/organizationtypes_test.go` `TestOrganizationTypes` *(new)* and `TestByOrganization` *(new)*, package `persondetail`, `Affiliation` values built in the test; a product term has `Origin: vocabkey.OriginProvenencia`, a researcher term `vocabkey.OriginUser` | registry `organizationTypes{"club": {block: BlockHouseholds}, "school": {}}` through `affiliationRows`: product `club` → Households; researcher term keyed `club` → Affiliations; nil type → Affiliations; `school` (rule, no block) → Affiliations; empty registry → all Affiliations. `byOrganization`: entries A(1899), B(1901), A(1911), C(undated) → rows A[1899, 1911], B, C; no entries → nil | AC-1.2, AC-4.1, D-2, D-3 |
| T-2 | Go | `core/database/persondetail/affiliations_test.go` `TestAffiliationRows` *(new)*, on `newAffWorld` with `w.rows()`, `k.Term(org, "organization_type", …)`, `UserTerm`, `Retype`; the second role built as `TestAffiliations`' "two roles in one organization" case does | seeded household → Households; researcher `household` → Affiliations; Private 1917 + Sergeant 1918 in one org → one row, two memberships in order; undated + 1905 in one org → 1905 first; same earliest date "Zeta Club", "Alpha Club" → Alpha first; retype the church to household, `Commit`, read again → Households (the reload itself rests on `TestAffiliationsRecordInputs`, which holds the organization's key in the inputs); no membership → empty | AC-1.1, AC-1.3, AC-1.5, AC-2.1, AC-2.3, AC-2.4, AC-2.6 |
| T-3 | Go | `core/database/subjectvocab/vocabkey_test.go` (seeded-term table) | `organization_type`/`household` is seeded | D-1 |
| T-4 | Go | `api/ffi/handlers/conclusion_detail_test.go` `TestGetConclusionDetailAffiliations` (changed) | one row: organization, block AFFILIATIONS, one membership with an association id, role `member`, `as_of`; Event, Place, Organization → empty | AC-2.4 |
| T-5 | Go | same file `TestAffiliationBlocksCoverEveryBlock` *(new)*, as `TestDerivedRowKindsCoverEveryLifeRow` | every `persondetail.AffiliationBlocks` entry maps to a value other than UNSPECIFIED, and no two to the same | AC-4.2 |
| T-6 | Go | same file `TestGetConclusionDetailAffiliationsWarm` (unchanged assertions) | 20 orgs × 1 membership, second read → 20 rows, no record table read, 0 graph queries | AC-4.4 |
| T-7 | Swift | `macos/ProvenenciaTests/PersonDetailTests.swift` `affiliationBlocksGroupRowsByEngineBlock` (replaces `affiliationRowsWordTypeRoleAndDating`) | a households row (label title, member as of 1911) and two affiliations rows (RAF: military, Private 1917–1918, Sergeant 1918–1919; a ref-titled org, one bare membership) → blocks [households, affiliations]; household row `typeLine` "" and lines ["Member · as of 1911"]; RAF `typeLine` "Military", lines in order; ref row title `.ref`, no lines; accessibility label "Royal Air Force, Military, Private, 1917–1918, Sergeant, 1918–1919"; no affiliations → `[]`; only a household → one block | AC-1.1, AC-1.4, AC-2.1, AC-2.2, AC-2.5, D-7, D-8 |
| T-8 | Swift | same file `affiliationRowOpensTheOrganization` (changed) | `id` is the organization id; `location` is `.organizationDetail` of it | AC-3.1, D-9 |
| T-9 | Swift | same file `affiliationBlockWireMapsEveryBlock` *(new)* | every `Provenencia_Engine_V1_AffiliationBlock.allCases` but `.unspecified` → a block whose `wire` is that value; `.unspecified`, `.UNRECOGNIZED(9)` → nil | AC-4.3 |

Must stay green: everything `scripts/check-pr.sh` runs; most likely to break: `persondetail` timeline tests (`orgEvents` moves onto `byOrganization`), `TestGetConclusionDetail*`, `PersonDetailTests`.

## 9. Definition of done

```
- [ ] Every AC in §2 is true: test name or manual check line for each
- [ ] Every T-# in §8 exists and passes
- [ ] scripts/check-pr.sh prints check-pr: PASS (gofmt, go vet, go test, Xcode tests with no Swift warning, catalog and plan-doc checks)
- [ ] No Out line was implemented; no code outside §4 / §6 was refactored
- [ ] New user-facing copy is in L10n + Localizable.xcstrings; no stale strings left
- [ ] Sweep: each renamed or deleted name `rg`'d by its old, qualified name across `.agents/`, `.cursor/rules/`, `docs/*.md` and `L10n.swift` with no hit left (`PersonDetailContent.affiliations`, `PersonAffiliationRowModel.facts`, `affiliationsCount`, "one row per membership" in `docs/macos-client-patterns.md`); `scripts/check-guidance-names.py` passes (check-pr runs it)
- [ ] Every row of **Rules this plan bends** has the user's answer, and its rule is updated
- [ ] UI matches the brief inventory; no new kit primitive unless the brief marks it New
- [ ] Version bump as the header says (VERSION, core/version.go, MARKETING_VERSION together)
- [ ] This plan: Status → Landed in #N (date); a Landed note lists every difference from the plan
- [ ] deployment-plan.md: map row status; completed.md: one short paragraph of what shipped
- [ ] Brief moved to design/archive/ and design/README.md updated
- [ ] Domain doc updated if a rule in docs/*.md changed: macos-client-patterns.md (STEP-5)
- [ ] PR description: what shipped, AC evidence, deviations, manual check
```

## 10. Manual check

1. On the dogfood project, open a Smith child who is a member of "the Smith household" (household) as of 1901 and of a church. Vitals ends with "Households" (1): "the Smith household", "Member · as of 1901", no type line; then "Affiliations" (1): the church, "Religious", "Member". (AC-2.1)
2. On a graph, give one person two memberships in one organization, `Private` 1917–1918 and `Sergeant` 1918–1919; promote. One row, two lines, Private first; count "1". (AC-1.1)
3. Click a household row, then Back: the keyboard is on it. Same from an Affiliations row. (AC-3.1, AC-3.2)
4. Retype the church to household on its graph and promote, with the page open: the church moves to Households. (AC-2.6)
5. Open a person with no membership: Vitals as before. (AC-2.5)
6. Widen past 1600pt: one column, centered. (AB-W1)

## 11. Risks and stop conditions

| Risk | Mitigation |
| --- | --- |
| A second sort in the grouping disturbs `Affiliations`' order | D-3; T-1 and T-2 pin first-appearance order |
| The Timeline's via rows change when `orgEvents` moves onto `byOrganization` | The timeline tests stay green unchanged |

**Stop and report if:**

- `Affiliations` no longer returns rows sorted by dating with title-order ties (D-3 depends on it).
- A timeline test needs a changed expectation after `orgEvents` moves onto `byOrganization`.
- `OrganizationSummary.Type.Term` is not the rank-1 kept type, or `ProductKey()` is not "" for a researcher term.
- The agreed board draws something this plan does not: a fold, a household line, side-by-side blocks at Wide, a type line in Households, or a block order other than Households then Affiliations.
- The warm detail read's tests fail and the cause is this PR.

## 12. Open questions

None.

## 13. PR

**Title:** S17-21 — Affiliations by organization; Households block
**Body:** objective in one sentence; what shipped against each US; AC evidence; deviations from the plan; manual check; `Plan: docs/deployment-plan/spike-17/prs/S17-21-affiliations-by-organization.md`.
