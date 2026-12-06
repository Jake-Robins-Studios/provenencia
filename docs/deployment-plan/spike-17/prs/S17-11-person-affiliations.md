# S17-11 — Affiliations on the Person page

**Status:** Landed in [#1167](https://github.com/Jake-Robins-Studios/provenencia/pull/1167) (2026-12-05)
**Spike / slice:** Spike 17 · Slice 5 — Organizations on the Person page
**Map row:** [`../deployment-plan.md`](../deployment-plan.md#pr-map)
**Brief:** [S17-D6](../design/archive/S17-D6-person-affiliations.md), board agreed 2026-12-05
**Board:** the Person board [N9V52ewQjxeNvh3Az3YkXQ](https://claude.ai/artifact/N9V52ewQjxeNvh3Az3YkXQ), file `Person Detail - Vitals`, frames `af-1a`, `af-1b`, `af-2`, `af-3`, `af-4` (row states); agreed 2026-12-05. The implementer runs locally and opens it
**Depends on:** S17-08 (landed [#1134](https://github.com/Jake-Robins-Studios/provenencia/pull/1134)), S17-D6 (board agreed 2026-12-05)
**Blocks:** S17-12, S17-13
**Branch:** `s17-11-person-affiliations`
**Version bump:** minor — a new researcher-facing block on the Person page and an additive proto field ([`docs/versioning.md`](../../../versioning.md)); the next minor after `main`'s (0.72.0 → 0.73.0 at planning)
**Skills to load:** [`add-ffi-handler`](../../../../.agents/skills/add-ffi-handler/SKILL.md), [`add-ui-component`](../../../../.agents/skills/add-ui-component/SKILL.md), [`add-localized-string`](../../../../.agents/skills/add-localized-string/SKILL.md), [`add-swift-test`](../../../../.agents/skills/add-swift-test/SKILL.md), [`add-workspace-location`](../../../../.agents/skills/add-workspace-location/SKILL.md) (Back to a row)
**Rules that bind:** `.cursor/rules/go-tests.mdc`
**Context:** [organizations.md § Membership](../organizations.md#membership-person-to-organization); working rules "Affiliations is a block on the Person page's Vitals section", "Every organization obeys the simple rule; households are a registry exception" (this PR's row leaves the slot), "Organization is a fourth primary kind, and kinds are data"
**Planned:** 2026-12-05 against `main` @ `673afbc`
**Review:** [`S17-11-person-affiliations.review.md`](S17-11-person-affiliations.review.md) — Fits / Ready with changes, round-2 changes applied; 2 rounds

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

- The gap above the block is the page's own spacing between sections (`PVSpacing.space9`, 36pt), not the 40pt `space10` the brief names: the plan said the block takes no modifier of its own, and the page's `VStack` spaces it.
- `Canon.Text` and the plan's `observe` helper needed `observe`'s value parameter widened from `[]byte` to `any`, since a text value is a string column.
- The `factsJoin` move shares the Swift commit with the Affiliations block; `L10n.Conclusions.affiliationsCount` and `designSystem.factsJoin` are the two new catalog keys beside `conclusions.detail.affiliations`.
- The Person `prepare` reads `Affiliations` after the derived rows; no other call site reads it yet.
- Review folded the two existing catalog " · " joins onto `factsJoin` (a same-pass cleanup; supersedes the Codebase fit row that named only the three `joined(separator:)` copies): `PVDatePlaceLine.text` and the provenance sheet summary now call it, and `L10n.Conclusions.lineJoin` / `conclusions.line.join` and `L10n.ProvenanceSheet.summaryJoin` / `provenanceSheet.summaryJoin` are deleted.
- `PersonAffiliationRowModel` lives in `PersonAffiliationsSection.swift` beside its row, as `PlaceRelationshipRow.swift` keeps its model. The block is a named VoiceOver group, and each row's help text is its full spoken label.

## 1. Objective

A researcher who connects a person to a household, a regiment or an employer sees it on the person's page. The Vitals section gains an **Affiliations** block below its rows: one row per membership, with the organization's title, mark and type, the person's role and the membership's dates, in date order. A row opens the Organization page. A person with no membership looks as today.

**Why now.** It is bar outcome 4's first half, and S17-12 (the window) and S17-13 (the household line) build on its read and row.

**What stays.** The Person page header, the section switcher and its five sections, the Vitals rows. The detail read stays one RPC and one query key. No other page changes.

## 2. User stories

**US-1.** As a researcher, when I open a person who belongs to organizations, I see each membership under Vitals, so that I know what they belonged to and when.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-1.1 | Mary is a `member` of an organization titled by the research label "the Smith household", type household, `as_of` 1911 | Vitals shows, below its rows, the header "Affiliations" (count "1") and one row: "the Smith household" in italic, "Household · Member · as of 1911" |
| AC-1.2 | Mary's memberships: org A as of 1911, org B as of 1901, org C undated | Rows B, A, C |
| AC-1.3 | Two memberships with the same earliest date, in "Zeta Club" and "Alpha Club" | Alpha Club, then Zeta Club |
| AC-1.4 | John is a Private in the Royal Air Force 1917–1918 and a Sergeant in it 1918–1919 (two memberships) | Two rows, Private first |
| AC-1.5 | A membership in an organization titled by its ref, with no type, role or dates | The row shows the ref in mono and no facts line |
| AC-1.6 | A person with no membership | No Affiliations header and no rows; Vitals is unchanged |
| AC-1.7 | A person with 20 memberships | 20 rows, no fold |

**US-2.** As a researcher, I open an organization from a person's Affiliations and come back to where I was.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-2.1 | Click (or Return on) a row | The Organization page of that organization opens |
| AC-2.2 | Back from that Organization page | The Person page's Vitals shows; the keyboard is on the row it was opened from |

**US-3.** As the engine, I send what the row shows, and the page follows it.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-3.1 | The membership's `as_of` changes, or the organization's research label changes, while the Person page is open | The detail read reloads (its recorded inputs include the membership and the organization) and the row shows the new value |
| AC-3.2 | A membership whose organization end is provisional, or merged into another | No row for the provisional one; the merged one shows as the organization it merged into, once |
| AC-3.3 | The detail of an Event, Place or Organization | `affiliations` is empty |

## 3. Scope

| In | Covered by |
| --- | --- |
| Engine read of a person's memberships: organization summary, role, dating, date order (AF-2, AF-3, AF-4) | STEP-1, STEP-2, AC-1.2, AC-1.3, AC-1.4, AC-1.5, AC-3.1, AC-3.2 |
| `affiliations` on `ConclusionDetail`, filled for a Person only | STEP-3, AC-3.3 |
| Swift model and mapping, FakeStore seeding | STEP-4 |
| Affiliations block on Vitals: header and count, rows, hidden when empty (AF-1, AF-5, AF-W1) | STEP-5, STEP-6, AC-1.1, AC-1.6, AC-1.7 |
| Row opens the Organization page; Back returns the keyboard to it (AF-6) | STEP-6, AC-2.1, AC-2.2 |
| `L10n.DesignSystem.factsJoin` and its three existing call sites | STEP-5 |
| Docs | STEP-8 |

| Out | Home |
| --- | --- |
| The household line and the organization type registry | S17-13 |
| Organization events on the Timeline, the membership window | S17-12 |
| Adding or editing a membership from the Person page | not planned |
| Affiliations on the Event, Place or Organization page; members on the Organization page | [organizations-later](../../../ideas/organizations-later.md) (members) / not planned |
| One shared related-handle row for Place relationships and Affiliations | not planned (the Place row's look would change; it needs its own brief) |
| Smoothing a run of roles into one line | [organizations-later](../../../ideas/organizations-later.md) |

## 4. Current state

| Area | Where | Today |
| --- | --- | --- |
| Hops | `core/hops/hops.go` product `var` block | No hop crosses `organization_membership` |
| Dating read | `core/database/conclusionsummaries/compose.go` `eventDating(n, v)` | Reads date, start_date, end_date, as_of off a node into `valuecompare.Dating`; unexported, so `persondetail` cannot date a membership |
| Date order | `core/database/conclusionsummaries/order.go` `SortByTitle`, `SortByBirth`; `compose.go` `placeDating` | The package's sort owners; none orders by a dating |
| Org summaries | `core/database/conclusionsummaries/organizations.go` `OrganizationsByIDs`, `OrganizationSummary` | Ready: entity, names, type, title source, in list (title) order; `ListKey` is zero on this read |
| Person page reads | `core/database/persondetail/timeline.go` `PersonEvents` | The precedent walk: `in.Follow` a hop, `in.Nodes` + `in.Cached(..).Canonical(type)`, labels terms with `conclusionsummaries.TermLabeler`, drops unread rows (`dropUnreadEvents`) |
| Detail handler | `api/ffi/handlers/conclusion_summaries.go` `summaryByKind[vocabkey.Person].prepare` | Adds the Person's `derived_rows`; nothing about memberships |
| Proto | `api/proto/engine.proto` `ConclusionDetail` (fields 1–4, 7–9) | No affiliations; `EventDating`, `OrganizationSummary`, `ConclusionTerm` exist and map in `GoStore` |
| Swift model | `macos/App/Platform/GenealogyStore.swift` `CatalogConclusionDetail`; `macos/App/Platform/GoStore.swift` `getConclusionDetail`, `mapOrganizationSummary`, `mapEventDating`, `mapConclusionTerm` | No affiliations |
| Person page | `macos/App/Features/Conclusions/PersonDetailView.swift` `PersonDetailSections` `.vitals` | Draws `ConclusionDetailRowsSection` alone |
| Person content | `macos/App/Features/Conclusions/PersonDetailContent.swift` `PersonDetailContent` | No affiliation rows |
| Related row | `macos/App/Features/Conclusions/PlaceRelationshipRow.swift` `PlaceRelationshipRow`, `ConclusionDetailRelationshipSection` | The nearest row and section: a button that opens a related handle, anchors on `.related`, no thumbnail; Place-typed |
| Org wording | `macos/App/Features/Conclusions/OrganizationsListView.swift` `OrganizationsList.titleSource`, `.location`; `macos/App/Platform/OrganizationTypeDisplay.swift` `line` | Title, location and type line of an organization |
| Role wording | `macos/App/Platform/PropertyTermDisplay.swift` `PropertyTermDisplay.name(_:propertyKey:)`; `SeededPropertyKey.membershipRole` | Names a term value |
| Dating wording | `macos/App/Platform/DateRowDisplay.swift` `DateRowDisplay.line(dating:)` | "as of 1901", "1917–1919" |
| Test world | `core/database/graphcache/graphcachetest` `Canon.Link`, `Entity`, `Term`, `UserTerm`, `Date`, `Merge`, `Provisional` | Builds canonical handles; no membership helper |
| Tests | `api/ffi/handlers/conclusion_detail_test.go` `TestGetConclusionDetailCarriesItsSummary`, `TestGetConclusionDetailWarmReadsNoRecordSQL`; `macos/ProvenenciaTests/PersonDetailTests.swift` | Cover the detail read and Person content |

**Precedent.** `persondetail.PersonEvents` is the walk to copy (hop, canonical check, term labels, drop unread). `AttachPlaceRelationships` in the Place `prepare` is the precedent for adding a kind's related handles to the detail read. `PlaceRelationshipRow` is the row to copy for button, focus, `.related` anchor and accessibility; do not copy its `Text(verbatim:)` title (use `PVTitleText`).

## 5. Decisions

| ID | Decision | Why | Rejected |
| --- | --- | --- | --- |
| D-1 | Affiliations is a block on Vitals below `ConclusionDetailRowsSection`, hidden when empty; no `ConclusionPageSection` case (user, 2026-12-05) | Working rule, as reworded | A switcher segment |
| D-2 | The read is `persondetail.Affiliations`, called from the Person `prepare` in `summaryByKind` | Working rule: the detail read, no query key; `persondetail` owns Person page reads | A new RPC and query key; a field on `PersonSummary` (lists would pay for it) |
| D-3 | Every `organization_membership` link is a row, whatever its role; one row per membership handle | A role is on the association key: two roles are two memberships ([organizations.md](../organizations.md#membership-person-to-organization)) | Folding roles per organization |
| D-4 | A row needs a canonical membership handle and a canonical organization end whose summary was read; otherwise it is dropped. The read follows only unmerged ends (`graphcache` loads no link to a merged handle), so a membership onto a merged organization shows once Promote's merge has re-filed it onto the survivor, and no row before | As `PersonEvents` treats events | Resolving `merged_into_id` in the read |
| D-5 | Order: the rows are laid out in `OrganizationsByIDs` order (the Organizations list's title order), then by association ref within one organization, then sorted stably by `conclusionsummaries.SortByDating` (earliest low end first, undated last) | Date order has one owner in `order.go`, beside `SortByBirth`; equal datings keep title order | Building a comparator in `persondetail` |
| D-6 | The role is the link's disambiguation term, labelled with `TermLabeler`; a term the labeler rejects, or none, gives a nil role and the row stays | As `PersonEvents` labels roles; a row without a role is still a membership | Dropping the row |
| D-7 | The wire reuses `OrganizationSummary`, `ConclusionTerm` and `EventDating` | Swift already maps and words all three | New per-field wire types |
| D-8 | Swift words the row from the summary: title `OrganizationsList.titleSource`, location `OrganizationsList.location`, type `OrganizationTypeDisplay.line` (name or ""), role `PropertyTermDisplay.name(_:propertyKey: SeededPropertyKey.membershipRole)`, dating `DateRowDisplay.line(dating:)` (the `CatalogEventDating` overload; no dating → ""), joined by `L10n.DesignSystem.factsJoin` | The org wording has one home; the engine sends no copy | A Swift title rule |
| D-9 | The row is `PersonAffiliationRow`, feature-private, in `PersonAffiliationsSection.swift` beside its section, as `PlaceRelationshipRow.swift` holds its row and section; anchor part `.related` | Named for its one job; S17-13 adds its line there | A generic-looking shared row with one caller; moving the Place row (its look changes) |
| D-10 | S17-13's household line is not stubbed: no proto field, no Swift property | No dead field | An empty co-members field now |
| D-11 | No cap on rows | Map Scale: at most 20 memberships per person | A fold |
| D-12 | `persondetail.Affiliations` is the one membership walk: S17-12's Timeline rows and S17-13's household line call it | One owner for which memberships count, as the map's window rule has one owner | A second `Follow(OrganizationsOfMember)` in the Timeline read |

**Rules this plan bends.** None. The working rule "Affiliations is a Person page section under Vitals" was reworded by the user on 2026-12-05 in the map before this plan.

## 6. Design

### Codebase fit

| New *(this PR adds)* | Kind | Closest existing | Why not reuse or extend it |
| --- | --- | --- | --- |
| `hops.OrganizationsOfMember` *(new)* = `MustHop("organization_membership", "person", "organization", nil)`, literals as its neighbors | var | `hops.EventsOfParticipant` | Extends the hop vocabulary, as the map named |
| `conclusionsummaries.HandleDating(c *database.Catalog, n *graphcache.Node) (valuecompare.Dating, error)` *(new)* | func | `eventDating` (unexported, unchanged) | Exports it: loads the vocab with `vocabulary(c.Graph())` and calls `eventDating`. Its comment says it reads any handle that binds `EventPeriod()`'s four Properties |
| `conclusionsummaries.SortByDating[T any](rows []T, dating func(T) valuecompare.Dating)` *(new)* in `order.go` | func | `SortByBirth` | Same shape: `sortByDateKey` on `placeDating(d).key` with no ref, stable |
| `persondetail.Affiliation` *(new)* `{ Association canonicalentities.Entity; Organization conclusionsummaries.OrganizationSummary; Role *conclusionsummaries.Term; Dating valuecompare.Dating }` | type | `persondetail.PersonEvent` | A membership row is its own shape |
| `persondetail.Affiliations(c *database.Catalog, entityID []byte, in *graphcache.PageInputs) ([]Affiliation, error)` *(new)*, file `core/database/persondetail/affiliations.go` *(new)* | func | `PersonEvents` | Copies its walk |
| `Affiliation` message *(new)*, `ConclusionDetail.affiliations = 10` *(new)* | proto | `PlaceRelationship` | That one is Place-shaped (title string, start/end) |
| `affiliationsProto` *(new)* in `api/ffi/handlers/conclusion_detail.go` | func | `derivedRowsProto` (same file) | Same shape |
| `CatalogAffiliation` *(new)* `{ association: CatalogCanonicalEntity; organization: CatalogOrganizationSummary; role: CatalogConclusionValue?; dating: CatalogEventDating }`, `CatalogConclusionDetail.affiliations` *(new)*, `GoStore.mapAffiliation` *(new)* | Swift | `CatalogDerivedRow`, `mapDerivedRow` | Same pattern |
| `PersonAffiliationRowModel` *(new)* `{ id: String; title: PVTitleSource; facts: String; accessibilityLabel: String; location: WorkspaceLocation }`, `PersonDetailContent.affiliations` *(new)* | Swift | `ConclusionDetailRelationship` | Pure model, so a test reaches it |
| `PersonAffiliationsSection`, `PersonAffiliationRow` *(new)* in `macos/App/Features/Conclusions/PersonAffiliationsSection.swift` *(new)* | views | `ConclusionDetailRelationshipSection`, `PlaceRelationshipRow` (`PlaceRelationshipRow.swift`) | Place-typed; D-9 |
| `L10n.DesignSystem.factsJoin(_ parts: [String]) -> String` *(new)* | func | `L10n.DesignSystem.spokenJoin(_ parts:)` | Drops empty parts and joins with " · " through the catalog (`designSystem.factsJoin`, "%1$@ · %2$@"); the three existing `joined(separator: " · ")` copies move onto it |
| `graphcachetest.Canon.Membership(person, org []byte, role string) []byte` *(new)* = `k.Link(vocabkey.BridgeOrganizationMembership, map[string][]byte{"person": person, "organization": org}, "membership_role", role)` | test helper | `Canon.Location`, `Canon.Join` | One-liner over `Canon.Link` |
| `graphcachetest.Canon.Text(entity []byte, propKey, text string)` *(new)*, `Canon.Label(entity []byte, label string)` *(new)* | test helpers | `Canon.Date`, `Canon.Term` | No Canon helper files a text value or sets a research label today. `Text` is `observe(entity, propKey, "value_text", …)`; `Label` updates `canonical_entities.label` with `k.exec` and adds the id to the pending commit |

**Builds on.** The hop vocabulary, the `summaryByKind` prepare hook, `TermLabeler`, `OrganizationsByIDs`, the event dating read, `order.go`'s sort owners, the Organizations list's wording, `DateRowDisplay`, `.related` anchors, `PVSectionHeader`'s `meta:`.
**Deletes.** The hand-written `joined(separator: " · ")` in `L10n.Promote.doneSummary` (`L10n.swift`), `SourcePageArtifactRow.swift` (both, the drawn `shown` and the `.help` `all`) and `CitationComposerEvidenceColumn.swift` `locatorText` (each becomes `factsJoin`; the text drawn is unchanged). `NameValueDraft.swift` `storedPartsLine` stays: a token line for storage display, not a facts line.
**Next adds.** S17-12 calls `Affiliations` for the memberships and their `Dating` (D-12) and adds `EventsOfOrganization`; its "via" rows sort with `SortByDating`. S17-13 adds an optional co-members field to the `Affiliation` message, filled from the type registry, and a line in `PersonAffiliationRow` under the facts line.

### Reach

| New path or state | Destination | Checked: resets on the new id · handles a missing referent · shows the state |
| --- | --- | --- |
| Person page → Organization page from a row | `WorkspaceLocation.organizationDetail` (S17-08) | Opens by id; a gone organization shows the page's "no longer exists" notice (S17-08 OP-5) |
| Back to the Person page with a `.related` anchor | `PersonAffiliationsSection` `conclusionAnchorRestore([.related])` | The stop is a `String`, the association id; an id no longer drawn resolves to nil and leaves the page at its top |
| A Person with memberships | `PersonDetailSections.vitals` | New rows; none → today's Vitals |

### Scale

At the map's Scale (a person with 20 memberships): one `in.Follow`, one `in.Nodes` batch of the 20 associations and 20 organizations, one `OrganizationsByIDs` of 20. Warm, the detail read stays free of record SQL and graph queries (T-4). No write changes; the detail read's recorded inputs grow by the links, associations and organizations, so a membership or organization edit reloads only Person pages that show it.

### Edges

- **Assumptions.** `in.Follow` returns one link per association; two roles in one organization are two associations (D-3, AC-1.4). `HandleDating` relies on `organization_membership` binding `EventPeriod()`'s four keys (`core/database/subjectvocab/registry.go`); T-5 pins it.
- **Neighbors.** A participation (person–event) is not a membership: no row. Another person's membership: no row. An organization with two kept types: the rank-1 type, as the list shows.
- **Removed inputs.** A provisional association or organization → no row. A merged organization → no row until re-filed (D-4). A deleted membership → no link, no row.
- **Real data.** Seeded roles: `member` only; a researcher-added role shows its catalog label (T-1).
- **Untrusted size.** Memberships per person are bounded only by records; the read is linear in them with no inner loop over another list.

### Schema

None — no catalog change.

### Go core

| Package | Change |
| --- | --- |
| `core/hops` | `OrganizationsOfMember` |
| `core/database/conclusionsummaries` | `HandleDating`, `SortByDating` |
| `core/database/persondetail` | `Affiliations`: `in.Follow(entityID, hops.OrganizationsOfMember)`; `in.Nodes` of the associations and organization ends; keep a link whose `in.Cached(l.Association)` is canonical of type `organization_membership` and whose `in.Cached(l.Neighbor)` is canonical of type `organization` (both recorded on `in`); `HandleDating(c, association node)`; role per D-6; `OrganizationsByIDs` of the unique ends; drop a row whose organization was not read; order per D-5. A nil catalog or graph returns nil |
| `core/database/graphcache/graphcachetest` | `Canon.Membership` |

Errors: none new; a read error returns.

### FFI

`api/proto/engine.proto`:

```proto
// Affiliation is one membership of a Person (S17-11): the membership's
// association handle, its organization, its role and its dating.
message Affiliation {
  CanonicalEntity association = 1;
  OrganizationSummary organization = 2;
  ConclusionTerm role = 3;   // absent when the membership has no role
  EventDating dating = 4;    // kind UNSPECIFIED when undated
}
// in ConclusionDetail:
  // affiliations are a Person's memberships, in date order. Empty for every other kind.
  repeated Affiliation affiliations = 10;
```

The Person `prepare` sets `out.Affiliations = affiliationsProto(rows)`, which uses `organizationSummaryProto`, `termProto`, `eventDatingProto`. Regenerate with `./scripts/generate-proto.sh`.

### macOS

The board's frames, in words for an implementer without it: Vitals rows, then, `PVSpacing.space10` (40pt) below them, a section header "Affiliations" with the count in its meta, then rows. A row: the organization mark in a 32pt `PVThumbnail` on its neutral fill, as the Organizations list draws it, the title (`PVTitleText`), under it the facts line ("Household · Member · as of 1911"), a chevron at the right; the whole row a button. Wide: the same column at its Regular measure, centered.

| Building block | Component | Home | Notes |
| --- | --- | --- | --- |
| Block | `PersonAffiliationsSection` | `PersonAffiliationsSection.swift` *(new)* | `PVSectionHeader(title: L10n.Conclusions.affiliationsSection, meta: L10n.Conclusions.affiliationsCount(n))`, as `ConclusionGallerySection` shows its count; nothing when no rows; `@FocusState var focused: String?`; `conclusionAnchorRestore([.related], isReady: true, focus: $focused)` resolving an anchor id among the rows' ids |
| Row | `PersonAffiliationRow` | same file | Built as `PlaceRelationshipRow`: Button, `PVFocusRingButtonStyle`, `.id`, `.focused`, `pvActivatesOnReturn`, `navigation.go(to: model.location, from: ConclusionSectionAnchor(part: .related, id: model.id))`; identifier `persons.detail.affiliation.<association id>` |
| Thumbnail | `PVThumbnail` | kit | `ConclusionListRow.thumbnail(mark: .subjectOrganization)` |
| Title | `PVTitleText` | kit | The model's `title` |
| Facts line | `ConclusionListTextLine(text:italic: false)` | `ConclusionListRow.swift` | Omitted when empty |
| Vitals | `PersonDetailSections` `.vitals` | `PersonDetailView.swift` | Returns the rows section and `PersonAffiliationsSection(rows: content.affiliations)` as siblings in the `@ViewBuilder` switch, which the page's `VStack` spaces, as `ConclusionDetailDefaultPageSections` does; no modifier of its own. The block's top padding is `PVSpacing.space10` (board `af-1a`); its measure is the Vitals column's |

Model: `PersonDetailContent.affiliations`, built in `init(detail:)` from `detail.affiliations` in the engine's order; `id` is the association id. Accessibility label: `L10n.DesignSystem.spokenJoin([title.spokenText, type, role, dating]) ?? title.spokenText`.

States: loading, error and refreshing are the page's. None → no block. 20 → 20 rows.

### Strings

L10n keys *(new)*: `L10n.Conclusions.affiliationsSection` = "Affiliations" (`conclusions.detail.affiliations`); `L10n.Conclusions.affiliationsCount(_:)` = "%lld" (`conclusions.detail.affiliationsCount`), as `picturesCount`; `L10n.DesignSystem.factsJoin` (Codebase fit). Removed: none.

## 7. Steps

**STEP-1 — Hop, dating read and date order**
Files: `core/hops/hops.go`, `core/database/conclusionsummaries/compose.go`, `order.go`, `dating_test.go` *(new)*.
Do: `OrganizationsOfMember`, `HandleDating`, `SortByDating`.
Check: `CGO_ENABLED=1 go test -tags fts5 ./core/hops/... ./core/database/conclusionsummaries/...` passes (T-5).

**STEP-2 — The read**
Files: `core/database/persondetail/affiliations.go` *(new)*, `affiliations_test.go` *(new)*, `core/database/graphcache/graphcachetest/graphcachetest.go` (`Canon.Membership`, `Text`, `Label`).
Do: `Affiliation`, `Affiliations` per Go core.
Check: `CGO_ENABLED=1 go test -tags fts5 ./core/database/persondetail/...` passes (T-1, T-2).

**STEP-3 — Wire**
Files: `api/proto/engine.proto`, generated code, `api/ffi/handlers/conclusion_summaries.go` (Person `prepare`), `api/ffi/handlers/conclusion_detail.go` (`affiliationsProto`), `api/ffi/handlers/conclusion_detail_test.go`. Skill: `add-ffi-handler`.
Do: message and field; `./scripts/generate-proto.sh`; the Person `prepare` fills it.
Check: `CGO_ENABLED=1 go test -tags fts5 ./api/...` passes (T-3, T-4).

**STEP-4 — Swift model**
Files: `macos/App/Platform/GenealogyStore.swift`, `GoStore.swift` (`getConclusionDetail`, `mapAffiliation`). `FakeStore.seededConclusionDetails` passes a seeded detail through as given, so it needs no change.
Do: `CatalogAffiliation`, the field, `mapAffiliation`.
Check: `xcodebuild test` builds.

**STEP-5 — Content model and copy**
Files: `PersonDetailContent.swift`, `L10n.swift`, `Localizable.xcstrings`, the three `factsJoin` call sites, `macos/ProvenenciaTests/PersonDetailTests.swift`. Skills: `add-localized-string`, `add-swift-test`.
Do: `PersonAffiliationRowModel`, `affiliations`, the keys, `factsJoin`.
Check: T-6, T-7, T-8 pass.

**STEP-6 — The block and row**
Files: `PersonAffiliationsSection.swift` *(new)*, `PersonDetailView.swift`. Skills: `add-ui-component`, `add-workspace-location`.
Do: per macOS.
Check: the app shows af-1a; Back from an opened organization puts the keyboard on its row.

**STEP-7 — Whole check**
Do: `scripts/check-pr.sh`; the manual check.
Check: `check-pr: PASS`.

**STEP-8 — Docs**
Files: `docs/deployment-plan/spike-17/completed.md`, `docs/deployment-plan/spike-17/deployment-plan.md` (map row), this plan (status, Landed note), `design/S17-D6-person-affiliations.md` → `design/archive/`, `docs/deployment-plan/spike-17/design/README.md`; `.agents/skills/add-workspace-location/SKILL.md` ("related places" → "related handles (Place relationships, Person affiliations)"), `docs/macos-client-patterns.md` (the Person page's Vitals carries Affiliations, drawn from the detail read); a doc comment on `ConclusionSectionAnchor.Part.related` saying the same.
Do: per the Definition of done.
Check: `python3 scripts/check-plan-docs.py` on the changed plan docs passes; `scripts/check-guidance-names.py` passes.

Commits: one per behavior. The subject is one full imperative sentence that says what changed for the researcher, ending in a period, like the rest of `git log` ("Restore list scroll after the sort is applied."). No WIP commits.

## 8. Tests

| ID | Layer | File · test | Case: input → expected | Covers |
| --- | --- | --- | --- | --- |
| T-1 | Go | `core/database/persondetail/affiliations_test.go` `TestAffiliations` *(new)*, table on a `graphcachetest.NewCanon` world (`Entity("organization")`, `Text(org, "organization_name", …)`, `Label`, `Term(org, "organization_type", …)`, `Membership`, `Date(assoc, "as_of", …)`, `UserTerm` for a researcher role, `Provisional`, `Merge`) | as-of 1911 / 1901 / undated → B, A, C; same date "Zeta Club", "Alpha Club" → Alpha first; two roles in one org → two rows; no type, role or date → zero values; researcher-added role → its label; participation only → none; another person's membership → none; provisional org or association → none; org merged into another → no row; no membership → empty | AC-1.2, AC-1.3, AC-1.4, AC-1.5, AC-1.6, AC-3.2, D-3, D-4, D-5, D-6 |
| T-2 | Go | same file `TestAffiliationsRecordInputs` *(new)* | after the read, `in`'s keys hold the association's and the organization's node keys, so an edit to the `as_of` or the org's label intersects them | AC-3.1 |
| T-3 | Go | `api/ffi/handlers/conclusion_detail_test.go` `TestGetConclusionDetailAffiliations` *(new)*, a project from `onboarding.Complete` with a `graphcachetest.NewCanon` world inside `catalogsession.Do`, as `TestListPersonEvents` builds one | Person with a membership → one `Affiliation`: organization summary, role `member`, `as_of` dating; the Event, Place and Organization of the same world → empty | AC-1.1, AC-3.3 |
| T-4 | Go | same file `TestGetConclusionDetailAffiliationsWarm` *(new)*, the counters of `TestGetConclusionDetailWarmReadsNoRecordSQL` | a Person with 20 memberships, second read → no record table read, 0 graph queries, 20 affiliations | AC-1.7 |
| T-5 | Go | `core/database/conclusionsummaries/dating_test.go` *(new)*, package `conclusionsummaries_test`, built with `graphcachetest.NewCanon` + `Membership` + `Date(assoc, "as_of", …)` + `Commit`, the node from `c.Graph().Node(id)` | that node → `DatingAsOf`; `SortByDating`: dated before undated, equal datings keep order; the `subjectvocab` registry binds every key of `matchregistry.Default().Subject.EventPeriod()` (lead, start, end, samples) to `organization_membership` | D-5 |
| T-6 | Swift | `macos/ProvenenciaTests/PersonDetailTests.swift` `affiliationRowsWordTypeRoleAndDating` *(new)* | label-titled household as of 1911 → italic title, "Household · Member · as of 1911"; no type, role or dating → empty facts; order kept as sent; none → `[]` | AC-1.1, AC-1.5, AC-1.6, D-8 |
| T-7 | Swift | same file `affiliationRowOpensTheOrganization` *(new)* | the row model's `location` is `.organizationDetail` of the org id | AC-2.1 |
| T-8 | Swift | `macos/ProvenenciaTests/L10nResolutionTests.swift` `factsJoinDropsEmptyParts` *(new)* | ["Household", "", "as of 1901"] → "Household · as of 1901"; [] → "" | D-8 |

Must stay green: everything `scripts/check-pr.sh` runs; most likely to break: `persondetail` budget tests, `TestGetConclusionDetail*`, `PersonDetailTests`, the Promote footer and Source artifact row tests (the `factsJoin` moves).

## 9. Definition of done

```
- [ ] Every AC in §2 is true: test name or manual check line for each
- [ ] Every T-# in §8 exists and passes
- [ ] scripts/check-pr.sh prints check-pr: PASS (gofmt, go vet, go test, Xcode tests with no Swift warning, catalog and plan-doc checks)
- [ ] No Out line was implemented; no code outside §4 / §6 was refactored
- [ ] New user-facing copy is in L10n + Localizable.xcstrings; no stale strings left
- [ ] Sweep: each renamed or deleted name `rg`'d by its old, qualified name across `.agents/`, `.cursor/rules/`, `docs/*.md` and `L10n.swift` with no hit left (`joined(separator: " · ")` in the four moved sites; "related places"); `scripts/check-guidance-names.py` passes (check-pr runs it)
- [ ] Every row of **Rules this plan bends** has the user's answer, and its rule is updated
- [ ] UI matches the brief inventory; no new kit primitive unless the brief marks it New
- [ ] Version bump as the header says (VERSION, core/version.go, MARKETING_VERSION together) — or none
- [ ] This plan: Status → Landed in #N (date); a Landed note lists every difference from the plan
- [ ] deployment-plan.md: map row status; completed.md: one short paragraph of what shipped
- [ ] Brief moved to design/archive/ and design/README.md updated (if gated)
- [ ] Domain doc updated if a rule in docs/*.md changed: none expected
- [ ] PR description: what shipped, AC evidence, deviations, manual check
```

## 10. Manual check

1. On the dogfood project, on a 1901 census graph, connect Mary to the Smith household (type household, research label "the Smith household") by a Membership, role member, as of 1901; promote. Open Mary. Vitals ends with "Affiliations" (1) and "the Smith household" · "Household · Member · as of 1901". (AC-1.1)
2. Add a second membership, as of 1911, in another household; promote. Two rows, 1901 first. (AC-1.2)
3. Click a row: the Organization page opens. Back: the keyboard is on that row. (AC-2.1, AC-2.2)
4. Change the 1901 membership's `as_of` to 1899 on the graph; the open Person page shows 1899 without a manual reload. (AC-3.1)
5. Open a person with no membership: Vitals as before. (AC-1.6)
6. Widen the window past 1600pt: the same column, centered. (AF-W1)

## 11. Risks and stop conditions

| Risk | Mitigation |
| --- | --- |
| The extra walk adds warm SQL to the detail read | T-4 at 20 memberships |
| A merged organization shows twice | T-1 merged case; rows key on the membership handle |

**Stop and report if:**

- `in.Follow` with `OrganizationsOfMember` returns no `TermKey` for a membership that has a role, so D-6 cannot read the role off the link.
- T-5 finds `organization_membership` does not bind all four of `EventPeriod()`'s keys.
- The agreed board draws something this plan does not (a switcher segment, an empty state, a fold, a household line).
- The detail read's warm-SQL tests fail and the cause is the new walk.

## 12. Open questions

None.

## 13. PR

**Title:** S17-11 — Affiliations on the Person page
**Body:** objective in one sentence; what shipped against each US; AC evidence; deviations from the plan; manual check; `Plan: docs/deployment-plan/spike-17/prs/S17-11-person-affiliations.md`.
