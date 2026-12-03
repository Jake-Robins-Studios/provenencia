# S17-07 — Promote organizations

**Status:** Blocked — on board S17-D3
**Spike / slice:** Spike 17 · Slice 4 — Organizations as Conclusions
**Map row:** [`../deployment-plan.md`](../deployment-plan.md#pr-map)
**Brief:** [S17-D3](../design/S17-D3-promote-organizations.md) (Promote page), board not yet agreed
**Board:** the Promote board [GpPt9dr1dvjtqdCYmZNAFj](https://claude.ai/artifact/GpPt9dr1dvjtqdCYmZNAFj), frames `po-1a`, `po-1b`, `po-2`, `po-3` (names confirmed at agreement). The implementer runs locally and opens it
**Depends on:** S17-04 (landed [#1110](https://github.com/Jake-Robins-Studios/provenencia/pull/1110)), S18-22 (landed [#1121](https://github.com/Jake-Robins-Studios/provenencia/pull/1121)), S17-D3
**Blocks:** S17-08
**Branch:** `s17-07-promote-organizations`
**Version bump:** minor — organizations promote and match ([`docs/versioning.md`](../../../versioning.md)); the next minor after `main`'s version (0.66.0 → 0.67.0 at planning)
**Skills to load:** [`add-match-rule`](../../../../.agents/skills/add-match-rule/SKILL.md), [`add-localized-string`](../../../../.agents/skills/add-localized-string/SKILL.md), [`add-swift-test`](../../../../.agents/skills/add-swift-test/SKILL.md)
**Rules that bind:** `.cursor/rules/go-tests.mdc`, `.cursor/rules/match-rules.mdc`, `.cursor/rules/macos-client.mdc`, `.cursor/rules/macos-l10n.mdc`, `.cursor/rules/swift-tests.mdc`
**Context:** working rule "Organizations promote like places" ([map](../deployment-plan.md#conclusions-and-pages)); [organizations.md § Promote](../organizations.md#promote); [`matching-model.md`](../../../matching-model.md) knob inventory
**Planned:** 2026-12-03 against `main` @ `0e69e75`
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

A researcher promotes a census household. The 1901 Smith household becomes an organization (`ORG-…`), and its memberships and its residence participation file with it. On the 1911 census graph, Promote drafts that graph's Smith household onto the same organization, either because the Organization names agree or because two of its members promote onto the same people, so the two records merge. The Promote page shows an Organizations section with the existing row anatomy (S17-D3).

**Why now.** It is bar outcome 3's first step; the Organization page (S17-08) opens what this PR promotes.

**What stays.** Person, event and place matching scores, except that a person who shares a household with a placed household now gains that membership's link evidence (Edges). The Promote filing path, the row anatomy and every existing copy except the Map the rest hint. A promoted organization has no summary, location or search document until S17-08 and S17-10.

## 2. User stories

**US-1.** As a researcher, I promote a household and it merges with the same household from another census.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-1.1 | 1901 graph: four persons, organization "the Smith household" (label, no name, type Household), four Memberships (role member), an Organization participation to Residence, 1901; propose on a catalog with no organizations | The organization's row targets New; its five bridges promote on Done. After Done the catalog holds one `ORG-` handle and four `MBR-` association handles |
| AC-1.2 | 1911 graph after AC-1.1: the same four persons, each drafted onto its 1901 person by name, and an unnamed household of type Household with Memberships from two of them | The household's row targets the 1901 `ORG-` handle |
| AC-1.3 | As AC-1.2, with one shared member | The household targets New (no handle reaches `AcceptBar`) |
| AC-1.4 | As AC-1.2, with three shared members and no Organization type on the 1911 household | Targets the 1901 handle |
| AC-1.5 | Two graphs, no shared members: organizations named "Royal Air Force" on both, no type | The second targets the first's handle |
| AC-1.6 | Names agree ("Smith"), types differ (Household and Company) | Not placed |
| AC-1.7 | A 1911 household whose Organization name differs from every handle's and that shares no member | Not placed and offered no alternative |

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
| Organization weights and shortlist (D-1 – D-3) | STEP-1, AC-3.1, AC-1.5 – AC-1.7 |
| Evidence layer reads organization links (D-4) | STEP-2, AC-3.2 |
| Household merge through members (D-5) | STEP-3, AC-1.1 – AC-1.4 |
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
| Stale "person, event, and place" in `L10n.Promote.mapRest`'s translator comment and `PromoteFlow.Alternative`'s comment | This PR (STEP-6) |
| `promotealign` `memo_test.go:556` and `bench_test.go:613` three-kind lists | not planned: fixtures with no organization |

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
| D-5 | An unnamed household merges through its members by the existing segment and accept numbers; no new knob (user, 2026-12-03) | Two shared members with a type match reach `AcceptBar` 2 | A per-kind bar; label matching (Out) |
| D-6 | The budget test builds 2,000 households in `bulkCanon` through a new `catalogShape.Households` field, set only by the new test, so existing budgets keep their catalog | Map Scale: 2,000 organizations; "household" is a word key every named household shares | Adding households to `largeShape` — moves every budget |
| D-7 | A handle with no summary has an empty title in `PromoteFlow` (`item`, `Anchor`); the three draw sites show the title line only when it is non-empty and never repeat the ref | PO-4; no kind check: the rule is "no summary" | `if kind == .organization` |
| D-8 | No Open path on Promote, and the footer keeps its Open target that does nothing until S17-08 (user, 2026-12-03) | S17-08 adds the location | Hiding Open — footer chrome on every kind |

**Rules this plan bends.** None.

## 6. Design

### Codebase fit

| New *(this PR adds)* | Kind | Closest existing | Why not reuse or extend it |
| --- | --- | --- | --- |
| `matchregistry` organization entries (D-1, D-2) | registry rows | Place's | Extends the registry |
| `evidencelayertest.Organization(src, art, name, typ string)`, `Membership(src, art, person, org subjects.Subject, role string)`, `OrganizationParticipation(src, art, org, event subjects.Subject)` *(new)* | test helpers | `Place`, `Participation`, `PlaceRel` | Same shape; an empty `name` or `typ` cites no such Observation |
| `subjectcomparetest.Metas` rows for `organization_name` (text, multiple), `organization_type` (term, single) | fixture rows | `toponym`, `event_type` | Extends it; `TestSubjectSectionMatchesSeed` pins them |
| `catalogShape.Households` *(new)*, organization rows in `bulkCanon` | bench field | `Towns`, `TownEvents` | Extends the shape |
| `newLargeFixtureShape(t, persons int, asOfShare float64, households int)` *(new)*; `newLargeFixtureAsOf` calls it with 0 | test helper | `newLargeFixtureAsOf` | One builder, one more knob |

**Builds on.** `add-match-rule` ("Add a Subject property or pair", "Add a shortlist key"); `vocabkeytest.Unbuilt`; S18-22's memo, which keeps organization rankings as it keeps others.
**Deletes.** The three-kind comments in `core/database/promotealign/index.go` (32–33, 42–43, 72), which become false; `TestLoadCoversEveryConnectRule`'s `Built(LayerMatch)` filter stays (it is the general rule).
**Next adds.** S17-08 adds organization summaries, wire and location: the menu and anchor rows then get titles through `item` with no change here, and the footer's Open works. S17-10 makes Find return organizations.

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
- **Neighbors.** A person who shares a placed household earns 0.75 per corresponding membership, as a person sharing a placed event does: AC-1.2 also checks the persons keep their 1901 targets. Two residences at different dates do not merge through their shared household: the date conflict (3) outweighs 0.75 (T-3).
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
| Menu entry, target cell, anchor row with no summary | `PVSelect`, `PromoteTargetMenuRow`, `PromoteAnchorRow` | `PromoteView.swift`, `PromoteFlow.swift`, `PromoteModel.swift` | D-7: the ref once, in mono |

States: as every section. Accessibility: the menu entry's label is the ref alone (no repeated ref).

### Strings

`L10n.Promote.mapRestHint` = "Adds a row for every other person, event, place and organization on this Evidence graph". `mapRest`'s comment: "Adds every other Subject of a primary kind; argument is how many". No new key.

## 7. Steps

**STEP-1 — Weights and shortlist**
Files: `core/matchregistry/subject.go`, `alignment.go`, `core/vocabkey/vocabkeytest/vocabkeytest.go`, `core/subjectcompare/subjectcomparetest/subjectcomparetest.go`, `core/subjectcompare/subjectcompare_test.go`, `docs/matching-model.md`. Skill: `add-match-rule`.
Do: D-1 – D-3; `Metas` rows; T-1, T-2; four inventory rows after `place.toponym`'s, and organization `organization_name` in `alignment.Shortlist.Words`' Start.
Check: the `add-match-rule` Check command passes; `CGO_ENABLED=1 go test -tags fts5 ./core/database/subjectvocab/` passes.

**STEP-2 — Evidence layer reads organization links**
Files: `evidencelayertest.go`, `evidencelayer_test.go`.
Do: the three helpers; T-7: `TestLoadCoversEveryConnectRule`'s fixture gains an organization, a Membership from ann and an Organization participation to the birth.
Check: `CGO_ENABLED=1 go test -tags fts5 ./core/database/evidencelayer/...` passes.

**STEP-3 — Households merge**
Files: `core/database/promotealign/promotealign_test.go`, `index.go` (comments).
Do: T-3; the Deletes comments.
Check: `CGO_ENABLED=1 go test -tags fts5 ./core/database/promotealign/ -run 'TestOrganization'` passes.

**STEP-4 — Budget at scale**
Files: `bench_test.go`, `perf_test.go`.
Do: D-6; T-4.
Check: `CGO_ENABLED=1 go test -tags fts5 ./core/database/promotealign/ -run 'TestHouseholdBudgets|TestLargeSourceBudgets|TestSameGraphBudgets'` passes; log the warm and cold times for the PR body.

**STEP-5 — Ref once on Promote**
Files: `PromoteFlow.swift`, `PromoteModel.swift`, `PromoteView.swift`, `macos/ProvenenciaTests/PromoteFlowTests.swift`. Skill: `add-swift-test`.
Do: D-7; T-5, T-6.
Check: `xcodebuild test` passes `PromoteFlowTests` and `PromoteModelTests`.

**STEP-6 — Copy**
Files: `macos/App/Platform/L10n.swift`, `Localizable.xcstrings`, `PromoteFlow.swift` (`Alternative`'s comment). Skill: `add-localized-string`.
Do: §6 Strings.
Check: `scripts/check-pr.sh` passes.

**STEP-7 — Docs**
Files: `completed.md`, `deployment-plan.md` (map row), this plan (status), the brief → `design/archive/`, `design/README.md`, `organizations.md` § Promote.
Do: per the Definition of done; § Promote gains: "An unnamed household merges through its members: two shared members with a matching type, or three without, reach the accept bar; one does not (user, 2026-12-03)."
Check: `python3 scripts/check-plan-docs.py` on the changed docs reports no errors.

Commits: one per behavior. The subject is one full imperative sentence that says what changed for the researcher, ending in a period, like the rest of `git log` ("Restore list scroll after the sort is applied."). No WIP commits.

## 8. Tests

| ID | Layer | File · test | Case: input → expected | Covers |
| --- | --- | --- | --- | --- |
| T-1 | Go | `core/matchregistry/subject_test.go` `TestWeightsAreBuilt`; `registry_test.go` `TestShortlistSection`; `core/graphalign/candidates_test.go` `TestUnkeyedEvidenceStaysUnderTheWeakBand` | Unchanged tests, now covering organization → pass | AC-3.1, D-1 – D-3 |
| T-2 | Go | `core/subjectcompare/subjectcompare_test.go` `TestCompare` rows | Organization: same name → +3; same type → +0.5; type household vs company → −3; name only on one side → 0 | AC-1.5, AC-1.6, D-1 |
| T-3 | Go | `core/database/promotealign/promotealign_test.go` `TestOrganizationsPromote` *(new)*, table-driven over real Done | AC-1.1 – AC-1.7 each a row; AC-1.2 also: the four persons target their 1901 handles; plus the two-residence row: the 1911 residence (1911) does not target the 1901 residence | AC-1.1, AC-1.2, AC-1.3, AC-1.4, AC-1.5, AC-1.6, AC-1.7, D-4, D-5 |
| T-7 | Go | `core/database/evidencelayer/evidencelayer_test.go` `TestLoadCoversEveryConnectRule` | The fixture with an organization, a Membership and an Organization participation → links of every unrefused bridge, both organization bridges included | AC-3.2, D-4 |
| T-4 | Go | `core/database/promotealign/perf_test.go` `TestHouseholdBudgets` *(new)* | 4,000 persons, 2,000 households named "<surname> household" of 6 members; a Source with one census graph (AC-3.3's shape) → warm ≤ `budgetWarm`, cold ≤ `budgetCold` | AC-3.3, D-6 |
| T-5 | Swift | `PromoteFlowTests` `organizationRowsHaveTheirSection` *(new)* | Rows of kinds person, organization → sections `["person", "organization"]`, organization titled "Organizations" | AC-2.1 |
| T-6 | Swift | `PromoteFlowTests` `aHandleWithNoSummaryShowsItsRefOnce` *(new)* | An alternative and an anchor with `summary: nil`, ref `ORG-5HS2K` → `title == ""`; the menu option's label is `"ORG-5HS2K"` | AC-2.2, D-7 |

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

- AC-1.2, AC-1.3 or AC-1.4 places otherwise than the table says: the segment numbers do not give D-5's rule.
- T-4 misses `budgetWarm` or `budgetCold`.
- An existing test outside §8 changes its result.
- The board draws a title for a promoted organization, an Open action on Promote, or an organization-only row piece.
- A Swift change beyond D-7 and §6 Strings is needed for the section to show.

## 12. Open questions

None.

## 13. PR

**Title:** S17-07 — Promote organizations
**Body:** objective in one sentence; what shipped against each US; AC evidence; T-4's warm and cold times; the known gaps (Open until S17-08, Find until S17-10); deviations from the plan; manual check; `Plan: docs/deployment-plan/spike-17/prs/S17-07-promote-organizations.md`.
