# S17-11 — review log

Plan: [`S17-11-person-affiliations.md`](S17-11-person-affiliations.md). Brief: [`S17-D6`](../design/S17-D6-person-affiliations.md). Skill: [`review-plan`](../../../../.agents/skills/review-plan/SKILL.md).

## Round 1

Lint: `check-plan-docs.py` clean before round 1 (one warning on the brief: the inventory's New row is a feature snowflake, not a kit primitive; it has no second call site and needs none).

### Executability (round 1) — verdict: Not ready

| ID | Severity | Finding | Answer |
| --- | --- | --- | --- |
| X-1 | blocker | A merged organization's links are not loaded (`graphcache/load.go` `linkLoadSQL` filters `merged_into_id IS NULL` on both ends), so "resolves to the survivor" has no mechanism | **Fixed.** D-4 and Edges: the read sees only unmerged ends; a membership whose organization was merged shows once the merge has re-filed it onto the survivor, and no row before. T-1's merged case: `Canon.Merge(org, survivor)` → no row for that link |
| X-2 | blocker | T-3 and T-4 have no handler fixture | **Fixed.** §8: T-3 and T-4 build the Person with `graphcachetest.NewCanon` inside `catalogsession.Do`, as `TestListPersonEvents` (`api/ffi/handlers/person_detail_test.go`) does; T-4 is a new test beside `TestGetConclusionDetailWarmReadsNoRecordSQL` |
| X-3 | major | `derivedRowsProto` lives in `conclusion_detail.go` | **Fixed.** `affiliationsProto` goes in `api/ffi/handlers/conclusion_detail.go` beside it; STEP-3 lists both files |
| X-4 | major | `Canon.Membership` and org setup unspecified | **Fixed.** Codebase fit gives the `Link` call; T-1 names `Canon.Entity`, `Canon.Term` (type), `Canon.Date(…, "as_of", …)`, and the label setter |
| X-5 | major | A role `TermLabeler` rejects | **Fixed.** D-6: the row is kept with a nil role. Swift names a role with `PropertyTermDisplay.name(_:propertyKey: SeededPropertyKey.membershipRole)` |
| X-6 | major | `DatingListKey` vs `eventKeyOf` types; T-5's file | **Fixed.** `eventKeyOf` keeps its type; `DatingListKey(d)` is `placeDating(d).key.listKey()` with no ref; T-5 is a new `core/database/conclusionsummaries/dating_test.go` |
| X-7 | major | `OrganizationSummary.ListKey` is zero from `OrganizationsByIDs`; ref tie-break precedes title | **Fixed.** D-5: order is `DatingListKey(dating)`, then `conclusionsummaries.OrganizationListKey(org)` *(new export of `organizationListKey`)*, then the membership ref |
| X-8 | major | Swift wording choices | **Fixed.** macOS names `DateRowDisplay.line(dating:)` (the `CatalogEventDating` overload; `.none` → ""), `OrganizationTypeDisplay.line` (type name or ""), `OrganizationsList.location`; the row model carries no mark (the section passes `.subjectOrganization`); the focus stop is `String` (the membership id) |
| X-9 | minor | `ConclusionDetailRelationshipSection` not found | **Declined.** It is in `macos/App/Features/Conclusions/PlaceRelationshipRow.swift:124` |
| X-10 | minor | Provisional membership; nil node; `Cached` records keys | **Fixed.** D-4: both the membership and the organization must be canonical; both are read through `in.Cached`, which records them (T-2) |
| X-11 | minor | Manual check needs the app | **Declined.** It is the reviewer's, run in the app |

X-6 and X-7 answers are superseded by M-1 below: `DatingListKey` is not added; `SortByDating` orders.

### Maintainability (round 1) — verdict: Fits with changes

| ID | Severity | Finding | Answer |
| --- | --- | --- | --- |
| M-1 | blocker | Order reads `OrganizationSummary.ListKey`, zero on `OrganizationsByIDs`; a comparator outside `order.go` | **Fixed.** D-5: rows laid out in `OrganizationsByIDs` (title) order, then association ref, then `conclusionsummaries.SortByDating` *(new, `order.go`)*. No `DatingListKey`; §4 Org summaries row corrected |
| M-2 | major | `ConclusionLinkRow` looks shared with one caller | **Fixed**, shape (a). D-9: `PersonAffiliationRow` in `PersonAffiliationsSection.swift`, no `mark:` parameter; brief inventory renamed to match |
| M-3 | major | Count as a bare `Text` in `aside:` | **Fixed.** `PVSectionHeader(meta: L10n.Conclusions.affiliationsCount(n))` as `ConclusionGallerySection`; brief AF-1 and inventory say "meta" |
| M-4 | major | S17-12 would re-walk memberships | **Fixed.** D-12 and Next adds: `Affiliations` is the one membership walk |
| M-5 | minor | Rename buys nothing; Event-period coupling untested | **Fixed.** `eventDating` keeps its name; `HandleDating` exports it; T-5 pins `organization_membership`'s four date bindings |
| M-6 | minor | `.related` guide text | **Fixed.** STEP-8 rewords the skill and `macos-client-patterns.md`, and documents `Part.related` |
| M-7 | minor | Another hand-rolled " · " join | **Fixed.** `L10n.DesignSystem.factsJoin` *(new)*; the three existing copies move onto it (Deletes, T-8) |
| M-8 | nit | Bare "membership" in names | **Fixed.** Go `Affiliation.Association`, proto `association = 1`, Swift `association` |
| M-9 | nit | Key namespace | **Fixed.** `conclusions.detail.affiliations`, `conclusions.detail.affiliationsCount` |
| M-10 | nit | D-2, D-7 restate design | **Fixed.** Trimmed to the choice and why |
| M-11 | nit | `HandleDating` takes the Graph | **Fixed.** Takes `*database.Catalog` like `TermLabeler` |

## Verdict

Round 1 had blockers (X-1, X-2, M-1), all Fixed in the plan's own sections; none needed the user. Round 2 (fresh reviewers on the revised plan and this log) follows.
