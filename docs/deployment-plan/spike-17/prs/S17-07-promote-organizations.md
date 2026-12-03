# S17-07 — Promote organizations

**Status:** Landed in [#1127](https://github.com/Jake-Robins-Studios/provenencia/pull/1127) (2026-12-03)
**Landed:** The version went 0.66.2 → 0.67.0. T-4 measured cold 37.6 ms and warm 9.5 ms. `largeFixture` gained a `names` field so T-4 names its persons from the fixture's stream. T-6's named person is sorted with `nameOrders = .givenSurname` and read by its text. `placeRelationships` became a call of a new `handlesOfType(key)`. Otherwise the code matches the plan.
**Spike / slice:** Spike 17 · Slice 4 — Organizations as Conclusions
**Map row:** [`../deployment-plan.md`](../deployment-plan.md#pr-map)
**Brief:** [S17-D3](../design/archive/S17-D3-promote-organizations.md) (Promote page), board agreed 2026-12-03
**Board:** the Promote board [GpPt9dr1dvjtqdCYmZNAFj](https://claude.ai/artifact/GpPt9dr1dvjtqdCYmZNAFj), frames `po-1a`, `po-1b`, `po-2`, `po-3` (agreed 2026-12-03; `po-2` also shows PO-4, `po-3` also PO-4). The implementer runs locally and opens it
**Depends on:** S17-04 (landed [#1110](https://github.com/Jake-Robins-Studios/provenencia/pull/1110)), S18-22 (landed [#1121](https://github.com/Jake-Robins-Studios/provenencia/pull/1121)), S17-D3
**Blocks:** S17-08
**Branch:** `s17-07-promote-organizations`
**Version bump:** minor — organizations promote and match ([`docs/versioning.md`](../../../versioning.md)); the next minor after `main`'s version (0.66.0 → 0.67.0 at planning)
**Skills to load:** [`add-match-rule`](../../../../.agents/skills/add-match-rule/SKILL.md), [`add-localized-string`](../../../../.agents/skills/add-localized-string/SKILL.md), [`add-swift-test`](../../../../.agents/skills/add-swift-test/SKILL.md)
**Rules that bind:** `.cursor/rules/go-tests.mdc`, `.cursor/rules/match-rules.mdc`, `.cursor/rules/macos-client.mdc`, `.cursor/rules/macos-l10n.mdc`, `.cursor/rules/swift-tests.mdc`
**Context:** working rule "Organizations promote like places" ([map](../deployment-plan.md#conclusions-and-pages)); [organizations.md § Promote](../organizations.md#promote); [`matching-model.md`](../../../matching-model.md) knob inventory
**Planned:** 2026-12-03 against `main` @ `0e69e75`
**Review:** [`S17-07-promote-organizations.review.md`](S17-07-promote-organizations.review.md) — Fits with changes / Ready with changes, 2 rounds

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

A researcher promotes a census household. The 1901 Smith household becomes an organization (`ORG-…`), and its memberships and its residence participation file with it. On the 1911 census graph, Promote drafts that graph's Smith household onto the same organization, either because the Organization names agree or because two of its members promote onto the same people, so the two records merge. The Promote page shows an Organizations section with the existing row anatomy (S17-D3).

**Why now.** It is bar outcome 3's first step; the Organization page (S17-08) opens what this PR promotes.

**What stays.** Person, event and place matching scores, except that a person who shares a household with a placed household now gains that membership's link evidence (Edges). The Promote filing path, the row anatomy and every existing copy except the Map the rest hint. A promoted organization has no summary, location or search document until S17-08 and S17-10.

## 2. User stories

**US-1.** As a researcher, I promote a household and it merges with the same household from another census.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-1.1 | 1901 graph: four persons, organization "the Smith household" (label, no name, type Household), four Memberships (role member), an Organization participation to Residence, 1901; propose on a catalog with no organizations | The organization's row targets New; its five bridges promote on Done. After Done the catalog holds one `ORG-` handle and four `MBR-` association handles |
| AC-1.2 | 1911 graph after AC-1.1: the same four persons, each drafted onto its 1901 person by name, and an unnamed household of type Household with Memberships from two of them | The household's row targets the 1901 `ORG-` handle (score 3.25, medium) |
| AC-1.3 | As AC-1.2, with one shared member | Not placed; the 1901 handle is its one alternative (1.875) |
| AC-1.4 | As AC-1.2, with no Organization type on the 1911 household | Targets the 1901 handle (2.75, weak) |
| AC-1.5 | Two graphs, no shared members: organizations named "Royal Air Force" on both, no type | The second targets the first's handle (3, medium) |
| AC-1.6 | Names agree ("Smith"), types differ (Household and Company) | Not placed (0) |
| AC-1.7 | "Smith household" (1901) and "Jones household" (1911), both Household, no shared member | Not placed; the 1901 handle is an alternative (1.55) |
| AC-1.8 | As AC-1.2, with types Household and Military | Not placed (−0.25) |

**US-2.** As a researcher, the Promote page shows my organizations like my places.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-2.1 | A proposal with an organization row | An "Organizations" section after Places, with the board's rows (PO-1, PO-2) |
| AC-2.2 | A row whose target or alternative is a handle the engine sends with no summary | The ref shows once, with no title line, in the target, menu entry and anchor row (PO-4) |
| AC-2.3 | Map the rest | Hint "Adds a row for every other person, event, place and organization on this Evidence graph" (PO-6) |

**US-3.** As a contributor, organization is built for the match layer.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-3.1 | `vocabkeytest.Built(LayerMatch)` | `person, event, place, organization` |
| AC-3.2 | `TestLoadCoversEveryConnectRule` | Holds both organization bridges |
| AC-3.3 | A proposal on a census graph (6 members, a household, 6 Memberships, a residence) in a catalog of 4,000 persons and 2,000 named households | Warm within `budgetWarm`, cold within `budgetCold` |

## 3. Scope

| In | Covered by |
| --- | --- |
| Organization weights and shortlist (D-1 – D-3) | STEP-2, AC-3.1, AC-1.5 – AC-1.7 |
| Evidence layer reads organization links (D-4) | STEP-1, STEP-2, AC-3.2 |
| Household merge through members (D-5) | STEP-3, AC-1.1, AC-1.2, AC-1.3, AC-1.4, AC-1.8 |
| Budget at the map's Scale (D-6) | STEP-4, AC-3.3 |
| Promote page: ref once, Map the rest hint (PO-1 – PO-6, PO-W1) | STEP-5, STEP-6, AC-2.1 – AC-2.3 |
| Docs | STEP-7 |

| Out | Home |
| --- | --- |
| Organization summaries, wire, location; Open from a promoted card or footer (known gap: Open does nothing, user 2026-12-03) | S17-08 |
| Find another record finding organizations (known gap: it says no matches) | S17-10 |
| The label field on a row | S17-15 |
| Matching on a Subject's or handle's label (labels are not evidence, [working-labels.md](../working-labels.md)) | not planned |
| A per-kind accept bar for organizations (user, 2026-12-03: the existing bar holds) | not planned |

## 4. Current state

| Area | Where | Today |
| --- | --- | --- |
| Weights | `core/matchregistry/subject.go` `defaultSubject` | Person, event, place; organization is skipped by `evidencelayer.build` (152) and `graphalign` `seed` (`align.go:195`) |
| Shortlist | `core/matchregistry/alignment.go` `defaultAlignment` `Shortlist.Words` | Person `name`, place `toponym` |
| Layer list | `core/vocabkey/vocabkeytest/vocabkeytest.go` `Unbuilt` | Organization lacks `LayerMatch` |
| Guards | `core/matchregistry/subject_test.go` `TestWeightsAreBuilt`; `registry_test.go` `TestShortlistSection`; `core/graphalign/candidates_test.go` `TestUnkeyedEvidenceStaysUnderTheWeakBand`; `core/database/subjectvocab` `TestSubjectSectionMatchesSeed`; `core/matchregistry/inventory_test.go` `TestKnobInventoryMatchesRegistry` | Pass for three kinds |
| Fixture metas | `core/subjectcompare/subjectcomparetest/subjectcomparetest.go` `Metas` | No organization properties |
| Evidence layer | `core/database/evidencelayer/evidencelayer.go` `links` (223); `evidencelayer_test.go` `TestLoadCoversEveryConnectRule` | Generic; the test's fixture has no organization and filters bridges by `Built(LayerMatch)` |
| Test records | `core/database/evidencelayer/evidencelayertest/evidencelayertest.go` `Place`, `Participation`, `PlaceRel` | No organization helpers |
| Canon index | `core/database/promotealign/index.go` `buildMatchIndex` (74) | Already profiles organization handles; files no keys. Comments at 32–33, 42–43 and 72 say "person, event and place" |
| Budgets | `core/database/promotealign/perf_test.go` `newLargeFixtureAsOf`, `TestLargeSourceBudgets`, `budgetWarm`, `budgetCold`; `bench_test.go` `catalogShape`, `bulkCanon` | No organizations |
| Promote rows | `macos/App/Features/Promote/PromoteFlow.swift` `sections(kinds:)` (241), `item(id:ref:summary:orders:)` (581); `PromoteModel.swift` `subjectFacts` (424) | Kind-generic. A handle with no summary is titled by its ref, so its ref shows twice |
| Promote view | `macos/App/Features/Promote/PromoteView.swift` option label (308), `PromoteTargetMenuRow` (393), `PromoteAnchorRow` (485) | Each draws title and ref |
| Copy | `macos/App/Platform/L10n.swift` `L10n.Promote.mapRestHint` (1677), `mapRest` comment (1547) | Name three kinds |
| Fake | `macos/App/Platform/FakeStore.swift` `buildPromoteProposal` (2071) | Already proposes organization rows |
| Swift tests | `macos/ProvenenciaTests/PromoteFlowTests.swift` `sectionsFollowTheKinds`; `PromoteModelTests.swift` | No organization case |

**Precedent.** Place's entries in `subject.go` and `alignment.go` (toponym, S11-24) are the shape: one text lead, weighted and keyed by words. Copy their source-comment style. `evidencelayertest.PlaceRel` is the helper shape for the two bridges.

## 5. Decisions

| ID | Decision | Why | Rejected |
| --- | --- | --- | --- |
| D-1 | `Weights.organization`: `organization_name` {Agree 3, Conflict 3}, carried from `place.toponym`; `organization_type` {Agree 0.5, Conflict 3} | Name and type, per the working rule; a researcher's own types may overlap ("club", "charity"), so a type conflict costs what a name conflict does, not event type's 20 | Conflict 20 — a mistyped type would forbid a merge |
| D-2 | `Shortlist.Words.organization`: `organization_name`; no `Dated` entry | A name alone reaches medium, so it needs a key (`TestUnkeyedEvidenceStaysUnderTheWeakBand`); type 0.5 stays unkeyed | Keying type — every household would meet every other |
| D-3 | `Unbuilt["organization"]` drops `LayerMatch`; no other layer | The layer list's rule ([map](../deployment-plan.md#kinds-and-vocabulary)) | — |
| D-4 | No change to `evidencelayer`, `segmentcompare`, `promotealign` or `graphalign` code; both bridges score as `Other` links (`OtherSupport` 0.75) | All read `connectrules` generically | Membership `One` keys — a person may belong to many organizations |
| D-5 | An unnamed household merges through its members by the existing numbers; no new knob (user, 2026-12-03). It is reached by `graphalign` `place` (`align.go` ~317): placing a person nominates the canon neighbors of its handle through corresponding membership links. Each shared member earns 1.375 (link support and neighbor credit), so two place it (`AcceptBar` 2, `align.go:423`) and one only offers it; the planning spike measured every AC-1 score | Labels are not evidence | A per-kind bar; label matching (Out) |
| D-6 | Existing budgets keep their catalog: households are built only for `TestHouseholdBudgets` | Map Scale: 2,000 organizations; "household" is a word key every named household shares | Adding households to `largeShape` — moves every budget |
| D-7 | Promote's handle titles are `PVTitleSource?`, nil when the handle is titled by its ref or sends no summary, read through `ConclusionSummaryDisplay.namedTitle` (the anchor through `namedTitle(membership:orders:)`, the card footer's rule, moved there); a nil title draws the ref alone | The engine owns the title rule; one "ref shown alone" rule for every kind, which S17-08's summaries and S17-15's labels then fill with no Promote change | An empty-string title; `if kind == .organization` |
| D-8 | No Open path on Promote, and the footer keeps its Open target that does nothing until S17-08 (user, 2026-12-03) | S17-08 adds the location | Hiding Open — footer chrome on every kind |

**Rules this plan bends.** None.

## 6. Design

### Codebase fit

| New *(this PR adds)* | Kind | Closest existing | Why not reuse or extend it |
| --- | --- | --- | --- |
| `matchregistry` organization entries (D-1, D-2) | registry rows | Place's | Extends the registry |
| `evidencelayertest.Organization(src, art, label, name, typ string)` (through `Labelled`), `Membership(src, art, person, org subjects.Subject, role string)`, `OrganizationParticipation(src, art, org, event subjects.Subject)` *(new)* | test helpers | `Place`, `Participation`, `PlaceRel` | An empty `label`, `name` or `typ` sets or cites nothing; "unnamed" in §2 means no name and no label, except AC-1.1's label. Observations: `Membership` cites `person`, `organization` and `membership_role` (term `role`), `OrganizationParticipation` cites `organization` and `event`, as `Participation` does. The bridges and the four existing bridge helpers (`Participation`, `Locate`, `PlaceRel`, `Relationship`) each become one call of a private `bridge(art, key string, from, to subjects.Subject, obs ...observations.Input) subjects.Subject` *(new)*, which holds today's `run(r, "create_cited_bridge", …)` body |
| `subjectcomparetest.Metas` rows for `organization_name` (text, multiple), `organization_type` (term, single) | fixture rows | `toponym`, `event_type` | Extends it; `TestSubjectSectionMatchesSeed` pins them |
| `catalogShape.Households` *(new)*, organization rows in `bulkCanon` | bench field | `Towns`, `TownEvents` | Extends the shape. Household `i` (0 ≤ i < Households): `organization_name` "<last word of person (6i mod Persons)'s name> household", `organization_type` household, Memberships (role member) from persons `(6i + j) mod Persons` for j from 0 to 5. The organization handle is written as `bulkCanon` writes a place handle, each Membership as it writes a participation association, with the organization types' ids looked up as it looks up `place` and `participation`. Households overlap in members past 4,000 persons, which the budget does not read |
| `largeOptions{AsOfShare float64; Households int}` *(new)* and `newLargeFixtureWith(t, persons int, o largeOptions)` *(new)*, replacing `newLargeFixtureAsOf`; `newLargeFixture(t, persons)` stays as `newLargeFixtureWith(t, persons, largeOptions{})`, and `bench_test.go`'s as-of caller passes `largeOptions{AsOfShare: …}` | test helper | `newLargeFixtureAsOf` | One builder; the next knob is a field |
| `ConclusionSummaryDisplay.namedTitle(_:style:orders:)` gains `style: NameDisplayStyle = .natural` | param | `titleSource(_:style:locale:orders:)` | The menu's sorted form |
| `ConclusionSummaryDisplay.namedTitle(membership:orders:)`, moved from `EvidenceSubjectCard.membershipTitle(_:orders:)` unchanged; its callers (`EvidenceSubjectCard` 313, `EvidenceCardView` 561, `EvidenceGraphModel` 978, `EvidenceSubjectCardFooterTests`, `EvidenceGraphModelTests` 2328) and Promote's anchor call it | moved func | `EvidenceSubjectCard.membershipTitle` | One owner of a membership's title for the graph and Promote |

**Builds on.** `add-match-rule` ("Add a Subject property or pair", "Add a shortlist key"); `vocabkeytest.Unbuilt`; S18-22's memo, which keeps organization rankings as it keeps others.
**Deletes.** Text this PR makes false, reworded kind-agnostically ("every primary kind"): `core/database/promotealign/index.go` comments (32–33, 42–43, 72); `docs/catalog-caches.md` (the `promotealign.matchindex` row); `docs/promote-graph-alignment.md` (the match index and open-time warm bullets); `docs/matching.md` line 5; `.agents/skills/use-catalog-session/SKILL.md` (the open-time warms); `L10n.Promote.mapRest`'s comment and `PromoteFlow.Alternative`'s comment. The three-kind lists in `core/database/promotealign/memo_test.go` (556, and `AssertKindsLoaded(t, c, "person", "event", "place")` at 566 and 882; the comment at 541) and `bench_test.go` (613) read `vocabkey.PrimaryKinds()`. `newLargeFixtureAsOf` (replaced). `EvidenceSubjectCard.membershipTitle` (moved). Every `Text(verbatim: …title)` of a handle in `PromoteView` (replaced by D-7's draw). `TestLoadCoversEveryConnectRule`'s `Built(LayerMatch)` filter stays (it is the general rule).
**Next adds.** S17-08 adds organization summaries, wire and location: named organizations then get titles through D-7 with no change here, and the footer's Open works. S17-10 makes Find return organizations.

### Reach

| New path or state | Destination | Checked: resets on the new id · handles a missing referent · shows the state |
| --- | --- | --- |
| Organization rows in a proposal | `PromoteFlow.sections`, `makeRow` | Kind-generic (read in planning); FakeStore already sends them |
| An organization handle as a target or alternative with no summary | `PromoteFlow.item`, `PromoteView` | D-7 |
| Membership and organization participation connections resolve on the page | `core/database/promotealign/connections.go` `pageEnds` | Today they wait "not on this page"; now they promote with their ends |
| A new `ORG-` handle | `conclusionsummaries`, `workspacelocation`, `searchindex`, `deleteimpact.projectCanonicalEntity` | Each skips a kind with no entry; delete impact falls back to the Sources section (read in planning). Unpromote of an organization works through the generic path |

### Scale

At the map's Scale: a Source with 60 household graphs of 6 members; 2,000 households in the catalog. Each proposal reads one graph: 6 persons, 1 household, 6 Memberships, 1 residence. A named household's lookup key "household" is shared by up to 2,000 handles; `TieCap` 20 and `TopK` 5 bound the candidates scored. AC-3.3 measures it (D-6). Promote's writes are unchanged; the match index's apply re-profiles an organization root like a place's.

### Edges

- **Assumptions.** `graphalign` assumes one kind per candidate (`h.Kind != s.Kind` skip) and a weighted, keyed lead; both hold (T-1, T-2). `evidencelayer.build` builds non-event kinds with `life[id]`, nil for an organization: no lifespan.
- **Neighbors.** A person who shares a placed household earns the membership's link evidence, as a person sharing a placed event does: AC-1.2 also checks the persons keep their 1901 targets. Two residences at different dates do not merge through their shared household: the date conflict (3) outweighs one link (T-3). One shared member, a shared name word ("household") and a type conflict each sit under the bar: AC-1.3, AC-1.7, AC-1.8.
- **Removed inputs.** A household whose members are skipped or unset earns nothing from them (AC-1.3's case with one); unpromoting a member leaves the household's handle and its other memberships (generic unpromote).
- **Real data.** The shipped seed has 9 organization types and the one membership role; no seeded rule reads a type, so the run over the table is the 9 × 9 agree/conflict grid: only equal keys agree (T-2).
- **Untrusted size.** An organization with many names: `Text.MaxWords` 64 and `TieCap` 20 bound it as for toponyms. A household with 500 Memberships: segment scoring is linear in corresponding links, as for an event with 500 participants (`ceilingEditEventOf500`).

### Schema

None — no catalog change.

### Go core

| Package | Change |
| --- | --- |
| `core/matchregistry` | D-1, D-2 |
| `core/vocabkey/vocabkeytest` | D-3 |
| `core/subjectcompare/subjectcomparetest` | `Metas` rows |
| `core/database/evidencelayer/evidencelayertest` | Three helpers (Codebase fit) |
| `core/database/promotealign` | Comments (Deletes); tests §8 |

### FFI

None — the wire already sends organization rows with `Kind` and a nil summary.

### macOS

| Building block | Component | Home | Notes |
| --- | --- | --- | --- |
| Section, rows, kind tile, subrows | as today | `PromoteView.swift` | No change; the section appears from the rows |
| Handle titles | `PVTitleText` (`.row`) | `PromoteView.swift` `targetOptions` (308), `PromoteTargetMenuRow` (393), `PromoteAnchorRow` (485) | D-7. `Alternative.title`, `Anchor.title` and `Target.handle(id:ref:title:)` become `PVTitleSource?`; `item` fills it with `summary.flatMap { namedTitle($0, style: .sorted, orders:) }`; `PromoteModel.subjectFacts` with `ConclusionSummaryDisplay.namedTitle(membership:orders:)`. With a title: the title line draws `PVTitleText(title, style: .row)` with today's `.font(…)` and color on that line (italic for `.label`), over the existing ref line. With nil: the title line is omitted and the existing ref line (the menu's "ref · subtitle") is the only line; the option label is the ref. A label reaches a title only through a summary's `.label` title source |

States: as every section. Accessibility: a nil title's option label is the ref alone. Every `title:` literal on `Target.handle`, `Anchor` and `Alternative` in `PromoteFlowTests` and `PromoteModelTests` becomes a `PVTitleSource` (`.name("…")`); an expectation that pinned a ref as the title (`PromoteFlowTests.swift` line 213) expects nil. The moved `namedTitle(membership:)` keeps `membershipTitleReadsTheSummary`'s cases.

### Strings

`L10n.Promote.mapRestHint` = "Adds a row for every other person, event, place and organization on this Evidence graph". `mapRest`'s comment: "Adds every other Subject of a primary kind; argument is how many". No new key.

## 7. Steps

**STEP-1 — Organization test records**
Files: `core/database/evidencelayer/evidencelayertest/evidencelayertest.go`, `core/database/evidencelayer/evidencelayer_test.go`.
Do: `bridge` and the three helpers (Codebase fit); T-7's fixture. Before STEP-2 the organization links are still skipped and excluded, so the test passes unchanged.
Check: `CGO_ENABLED=1 go test -tags fts5 ./core/database/evidencelayer/...` passes.

**STEP-2 — Weights and shortlist**
Files: `core/matchregistry/subject.go`, `alignment.go`, `core/vocabkey/vocabkeytest/vocabkeytest.go`, `core/subjectcompare/subjectcomparetest/subjectcomparetest.go`, `core/subjectcompare/subjectcompare_test.go`, `docs/matching-model.md`. Skill: `add-match-rule`.
Do: D-1 – D-3; `Metas` rows; T-1, T-2; four inventory rows after `place.toponym`'s; the `alignment.Shortlist.Words` row's value reads "person `name`, place `toponym`, organization `organization_name`".
Check: the `add-match-rule` Check command passes; `CGO_ENABLED=1 go test -tags fts5 ./core/database/subjectvocab/ ./core/database/evidencelayer/...` passes (T-7 now holds both organization bridges).

**STEP-3 — Households merge**
Files: `core/database/promotealign/promotealign_test.go`, `index.go`, `memo_test.go`, and the Deletes docs.
Do: T-3; the Deletes text and lists.
Check: `CGO_ENABLED=1 go test -tags fts5 ./core/database/promotealign/ -run 'TestOrganization'` passes.

**STEP-4 — Budget at scale**
Files: `bench_test.go`, `perf_test.go`.
Do: D-6; T-4.
Check: `CGO_ENABLED=1 go test -tags fts5 ./core/database/promotealign/ -run 'TestHouseholdBudgets|TestLargeSourceBudgets|TestSameGraphBudgets'` passes; log the warm and cold times for the PR body.

**STEP-5 — Ref once on Promote**
Files: `macos/App/Platform/ConclusionSummaryDisplay.swift`, `PromoteFlow.swift`, `PromoteModel.swift`, `PromoteView.swift`, `EvidenceSubjectCard.swift`, `EvidenceCardView.swift`, `EvidenceGraphModel.swift`, `macos/ProvenenciaTests/PromoteFlowTests.swift`, `PromoteModelTests.swift` (659–660 pin `String` titles), `EvidenceSubjectCardFooterTests.swift`, `EvidenceGraphModelTests.swift`. Skill: `add-swift-test`.
Do: D-7; T-5, T-6.
Check: `xcodebuild test` passes `PromoteFlowTests` and `PromoteModelTests`.

**STEP-6 — Copy**
Files: `macos/App/Platform/L10n.swift`, `Localizable.xcstrings`, `PromoteFlow.swift` (`Alternative`'s comment). Skill: `add-localized-string`.
Do: §6 Strings.
Check: `scripts/check-pr.sh` passes.

**STEP-7 — Docs**
Files: `docs/deployment-plan/spike-17/completed.md`, `deployment-plan.md` (map row), this plan (status), the brief → `design/archive/`, `design/README.md`, `organizations.md` § Promote.
Do: the version bump (header); per the Definition of done; § Promote gains: "An unnamed household merges through its members: two shared members place it, one only offers it, and a type conflict stops it (user, 2026-12-03)."
Check: `python3 scripts/check-plan-docs.py` on the changed docs reports no errors.

Commits: one per behavior. The subject is one full imperative sentence that says what changed for the researcher, ending in a period, like the rest of `git log` ("Restore list scroll after the sort is applied."). No WIP commits.

## 8. Tests

| ID | Layer | File · test | Case: input → expected | Covers |
| --- | --- | --- | --- | --- |
| T-1 | Go | `core/matchregistry/subject_test.go` `TestWeightsAreBuilt`; `registry_test.go` `TestShortlistSection`; `core/graphalign/candidates_test.go` `TestUnkeyedEvidenceStaysUnderTheWeakBand` | Unchanged tests, now covering organization → pass | AC-3.1, D-1 – D-3 |
| T-2 | Go | `core/subjectcompare/subjectcompare_test.go` `TestCompare` rows, written as the place `toponym` rows | Organization: same name → +3; same type → +0.5; type household vs company → −3; name only on one side → 0 | AC-1.5, AC-1.6, D-1 |
| T-3 | Go | `core/database/promotealign/promotealign_test.go` `TestOrganizationsPromote` *(new)*. AC-1.1 is its own subtest: propose the 1901 graph, then Done with every Subject on New (a `doneNew(graphID, rev, subjects...)` *(new)* beside `done`, with `promote.TargetNew`), then counts by type key as `placeRelationships` counts: `organization` 1, `organization_membership` 4, `organization_participation` 1. The other rows, table-driven: a fresh fixture; that AC-1.1 setup (the residence dated 1901, `EventOn` with a 1901 date); a second Source for 1911; `p := f.propose(f.Graph(src1911), nil)`; asserts `rowFor(p, household)`'s `Target`, `HandleID` and `Score` to 0.01, and the alternative's handle for AC-1.3 and AC-1.7 | AC-1.2 – AC-1.8 each a row; AC-1.2 also: the four persons target their 1901 handles; the two-residence row is AC-1.2's graph plus a residence dated 1911 with an Organization participation from the 1911 household: it does not target the 1901 residence | AC-1.1, AC-1.2, AC-1.3, AC-1.4, AC-1.5, AC-1.6, AC-1.7, AC-1.8, D-4, D-5 |
| T-7 | Go | `core/database/evidencelayer/evidencelayer_test.go` `TestLoadCoversEveryConnectRule` | The fixture with an organization, a Membership and an Organization participation → links of every unrefused bridge, both organization bridges included | AC-3.2, D-4 |
| T-4 | Go | `core/database/promotealign/perf_test.go` `TestHouseholdBudgets` *(new)* | `newLargeFixtureWith(t, 4000, largeOptions{Households: 2000})`; a new Source "Census 1901" whose graph holds six persons named from the fixture's name stream with the surname of household 0, an organization named as household 0 (type household), six Memberships and a residence with an Organization participation → `f.propose(graph, nil)` cold (`catalogsessiontest.Cold`) ≤ `budgetCold` and warm (`databasetest.Fastest`) ≤ `budgetWarm`, measured as `TestLargeSourceBudgets` measures them; the household's row has a target or at least one alternative (its "household" key meets up to `TieCap` handles). No target assertion: names repeat in the stream | AC-3.3, D-6 |
| T-5 | Swift | `PromoteFlowTests` `organizationRowsHaveTheirSection` *(new)* | Rows of kinds person, organization → sections `["person", "organization"]`, organization titled "Organizations" | AC-2.1 |
| T-6 | Swift | `PromoteFlowTests` `aHandleTitledByItsRefHasNoTitle` *(new)* | An organization alternative with `summary: nil`, ref `ORG-5HS2K` → `title == nil`; a person alternative whose summary's title source is `.ref` → nil; a person named "John Smith" → `.name("Smith, John")` | AC-2.2, D-7 |

AC-2.3 is checked by the manual check. Must stay green: everything `scripts/check-pr.sh` runs. Most likely to break: `promotealign` person ranking tests (a membership now counts), `TestKnobInventoryMatchesRegistry`, `TestSubjectSectionMatchesSeed`.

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
- [ ] Domain doc updated if a rule in docs/*.md changed: docs/matching-model.md inventory; organizations.md § Promote
- [ ] PR description: what shipped, AC evidence, T-4's times, the known gaps (Open, Find), deviations, manual check
```

## 10. Manual check

1. A new catalog. On a 1901 census Source graph: Ellen, John, Mary and Ann Smith, each with a name; an organization labelled "the Smith household", type Household; four Memberships (member, as of 31 Mar 1901); Residence, 1901, with an Organization participation. Promote from the household card: an Organizations section after Places (`po-1a`), five subrows "Promotes on Done"; the Map the rest hint names organizations. Done. The card footer shows `ORG-…`.
2. A 1911 Source graph with the same four people and an unnamed Household with Memberships from Ellen and John. Promote: the household is drafted onto the 1901 `ORG-…`, shown once, with "via Ellen Smith → PER-… (Member)" (`po-2`). Open the menu: the ref appears once. Done; the memberships file.
3. Reopen Promote on the 1901 graph: an anchor row "promoted earlier" with the ref once (`po-3`).
4. At Wide: the page as `po-1b`.

## 11. Risks and stop conditions

| Risk | Mitigation |
| --- | --- |
| A person ranking test moves because memberships now count | Expected only where a fixture holds an organization; none does today |
| The households budget fails | It is evidence for D-2 |

**Stop and report if:**

- An AC-1 row places otherwise than §2 says, or scores more than 0.01 away: the numbers no longer give D-5's rule.
- T-4 misses `budgetWarm` or `budgetCold`.
- An existing test outside §8 changes its result.
- The board draws a title for a promoted organization, an Open action on Promote, or an organization-only row piece.
- A Swift change beyond D-7 and §6 Strings is needed for the section to show.

## 12. Open questions

None.

## 13. PR

**Title:** S17-07 — Promote organizations
**Body:** objective in one sentence; what shipped against each US; AC evidence; T-4's warm and cold times; the known gaps (Open until S17-08, Find until S17-10); deviations from the plan; manual check; `Plan: docs/deployment-plan/spike-17/prs/S17-07-promote-organizations.md`.
