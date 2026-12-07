# Deployment plan — Spike 17

Spike 17 adds organizations as a fourth Conclusion kind, households as the one organization type with a rule, and working labels on Conclusion handles. It pulls in the organizations-and-residences and handle-labels ideas, moved here and rewritten with the user on 2026-12-01 as [`organizations.md`](organizations.md) and [`working-labels.md`](working-labels.md). The event-title-label-priority idea joined `working-labels.md` on 2026-12-04. Their leftovers went to [`ideas/organizations-later.md`](../../ideas/organizations-later.md). One note, one PR, unless two edit the same part of one view or the same comparer. Feature PRs are vertical slices with something to see in the app.

**A brief covers one view.** A PR that adds, changes or removes chrome waits on a brief for each view it touches; a removal is gated too. Briefs and PR plans are written just before the PR ([`add-design-brief`](../../../.agents/skills/add-design-brief/SKILL.md), [`plan-pr`](../../../.agents/skills/plan-pr/SKILL.md)). Only a PR whose views look the same before and after is not gated. One exception: S17-04's Citation composer wording follows participation's pattern with no brief (user, 2026-12-02).

## Status

**Open.** Per-PR status is the [PR map](#pr-map).

> **Goal of this spike:** a researcher records the organizations people belonged to, households first, and sees them on the Person page and the Timeline. Every Conclusion handle can carry a working label.

## Goal (dogfood bar)

**By spike close**, each of these is true on the dogfood project:

1. **The four kinds read apart.** Person, event, place and organization cards on an Evidence graph each have their own color. The colors stay distinct under protanopia, deuteranopia and tritanopia; person and place no longer read as the same blue-green. The colors are design-system tokens, not feature-code exceptions.
2. **A census household goes in as a household.** On a 1901 census graph, the researcher adds "the Smith household" (type household), connects four people to it by Membership (role member, as of the census day), and connects it by Organization participation to a residence event at the dwelling's Place.
3. **Organizations are Conclusions.** The household promotes like a place. The 1911 census's Smith household is offered as the same household and merges at Promote. It appears in the Organizations list and in omnibar search, and opens on a placeholder Organization page with its Properties and the provenance sheet.
4. **The Person page shows affiliations and households.** On Vitals, below its rows, Affiliations lists each organization the person belongs to, once, with each role and its dates. Households have a block of their own beside it, and a household's row says who else was in it: "Also in this household: Mary (as of 1901), John (as of 1911)".
5. **The Timeline shows an organization's events.** A child born in 1905 who is a household member as of 1911 shows the household's 1911 residence, marked via the household, and not its 1901 residence. John, a member of the Air Force with no dates, born 1895 and died 1970, shows WWI and WWII.
6. **Unnamed things have working labels.** A researcher types "the Smith household" or "Mother of James" as a working label on any Conclusion page, and the italic label titles it in lists and search. Promote offers the field on a row whose handle would otherwise be titled by its ref. A labelled Event is titled by its label before the generated "Birth of James Smith", while Evidence graph cards title as before.
7. **New catalogs seed the new vocabulary.** A new catalog has `organization`, both bridges, the seeded organization types and membership roles, no `census` event type, and the reworded `occupation`. The dogfood project got the same from the one-off scripts.

**Scale.**

- A census Source with 60 household graphs of about 6 members each.
- A household of 12 members across 60 years, with 10 residence events.
- A person with 20 memberships.
- One organization with 500 members and 300 events (the Air Force case; rare).
- 2,000 organizations in a catalog, mostly households from several census years.

The Timeline's organization rows compare at most 20 windows × 300 events per person. The household line reads one household's members, at most 12. The Organizations list and the search index hold up to 2,000 organizations.

## Where the notes went

| Dogfood note or idea | PR | Brief |
| --- | --- | --- |
| Organizations: the type, its name and type Properties | S17-04 | S17-D2 |
| Membership and organization participation bridges | S17-04 | S17-D2 |
| Four kind colors, colorblind-safe, in the design system (user, 2026-12-01) | S17-02, S17-03 | S17-D1 |
| Kinds as data: one engine kind registry, one title rule, Swift kind descriptors (map review K-1, K-2) | S17-01, S17-16, S17-17, S17-18 | — |
| Organizations promote; households merge | S17-07 | S17-D3 |
| Organization page placeholder | S17-08 | S17-D4 |
| Organizations list | S17-09 | S17-D5 |
| Organizations in search | S17-10 | — |
| Search ranks without word rarity: shorter fields still rank first, title over description (user, 2026-12-04, from S17-10's manual check) | S17-20 | — |
| Affiliations on the Person page (user, 2026-12-01) | S17-11 | S17-D6 |
| Affiliations: one row per organization, households in their own block (user, 2026-12-06) | S17-21 | S17-D11 |
| Organization events on the Timeline (user, 2026-12-01) | S17-12 | S17-D7 |
| Where and with whom: the household line | S17-13 | S17-D8 |
| Dropping the `census` event type; rewording `occupation` (employment is a membership) | S17-06 | — |
| Working label editor | S17-14 | S17-D9 |
| Working label prompt on Promote | S17-15 | S17-D10 |
| Event titles: the research label before the generated title ([idea](working-labels.md#event-titles-the-label-before-the-generated-title), user 2026-12-03) | S17-19 | — |

**Back in the ideas folder** — [`ideas/organizations-later.md`](../../ideas/organizations-later.md):

- organization period, `part_of` and `succeeded_by`
- members on the Organization page
- graded roles and elected office
- institutions
- household entry shortcuts
- the Reconciliation Claim entry screen
- life bounds beyond the window
- same-source date guidance
- `place_type` and `address`

## Working rules

These are the calls for this spike. PR plans treat them as binding. The design behind them is in [`organizations.md`](organizations.md) and [`working-labels.md`](working-labels.md).

### Kinds and vocabulary

- **Organization is a fourth primary kind, and kinds are data.** No PR adds a fourth case to a person/event/place switch.
  - In Go, `vocabkey.PrimaryKinds` is the one declared kind list; `IsPrimaryKind` reads it. Each layer that varies by kind reads one table keyed by kind, never a `switch`: workspace location, summaries, search text, the FFI summary and detail (S17-01). Each table has a guard test against `vocabkeytest.Built(layer)`, so a kind can be primary before every layer is built for it, and the PR that builds a layer adds its entry. Plain facts about a kind (S17-16's title Property) join the declared list in `vocabkey`.
  - **The engine owns the title rule.** The kind registry declares each kind's title Property (person `name`, place `toponym`, event through `eventtitle`, organization `organization_name`). The engine sends a summary's title source (name, label or ref) and a Promote row's "titled by its ref" flag. Swift draws what it is sent ([`macos-client-patterns.md`](../../macos-client-patterns.md)). Binds S17-16 (the rule and the title source) and S17-15 (the flag).
  - In Swift, a kind's colors are the `PVKindColorSet` for its type key; the engine sends no color (user, 2026-12-01). A Swift test keeps the sets equal to `EvidencePrimaryKind`, which the parity test pins to Go. A type key with no set draws neutral, never person. The palette order (`PaletteSort`) comes from the engine's `CatalogSubjectTypePresentation`; the mark from `PVMarkKey(subjectTypeKey:)` (S17-02).
  - In Swift, a kind's copy and wiring are one descriptor keyed by type key, read by every former switch on `EvidencePrimaryKind`: Promote's sections and strings, open and delete copy, the graph's add, tool and hint copy, search hit presentation (S17-17).
  - Per-kind content stays per kind where it really differs: a kind's summary fields and its page body.
  - Binds S17-01, S17-02, S17-16, S17-17, then every organization PR.
- **Seed changes reach new catalogs only, with a dogfood script.** Install seeds the new types, Properties, bindings and terms; no migration inserts seed rows ([`seeded-vocabulary.md`](../../seeded-vocabulary.md)). Every PR that changes the seed hands the user a one-off script that brings the one dogfood project up to date (standing rule, user, 2026-12-01). Binds S17-04, S17-06.
- **The organization has two Properties.**
  - `organization_name`: text, multiple, locked.
  - `organization_type`: term, locked. Seeded `military`, `household`, `company`, `government`, `religious`, `club`, `school`, `medical`, `charity`; researchers add their own. Labels: Military, Household, Company, Government, Religious, Club or society, School (user, 2026-12-02), Medical, Charity or nonprofit (user, 2026-12-03).
  - There is no period, no `part_of` and no `succeeded_by` (refused for this spike, user, 2026-12-01; [later](../../ideas/organizations-later.md)). Binds S17-04.
- **Membership is `organization_membership`, person to organization.**
  - Its role is `membership_role`, a term property of its own. The seed is `member` alone (user, 2026-12-02); researchers add their own. No census household roles: a household member is a `member` (user, 2026-12-01).
  - It binds `date`, `start_date`, `end_date` and `as_of`, locked.
  - The role is on the association key. A change of role is a new membership, and the same role merges at Promote (user, 2026-12-01).
  - The label is "Membership". The key avoids the bare word, which already means a Subject's place in a Conclusion handle. Binds S17-04.
- **Organization participation is `organization_participation`, organization to event, with no Properties.** It is a bridge of its own, not person participation with a second endpoint kind. `connectrules` refuses organization ↔ place. Binds S17-04.
- **Bridges borrow a kind's color.** A bridge has no color of its own: its card is neutral, and each spoke takes the ink of the primary card it leaves, as participation's do today. A Membership's spokes are person and organization ink; an Organization participation's are organization and event ink. Binds S17-03, S17-04.
- **Four kind colors are drawn as a set.** The brief may replace all three current pigments.
  - Each pair must stay apart under the three common color-vision deficiencies. The brief gives the designer the simulation check, and the PR records the pair distances.
  - The floor, for every pair of kinds in light and dark, normal vision and each simulation: ink and line ΔE00 ≥ 12, tint and band ΔE00 ≥ 5, and ink ≥ 4.5:1 on its own tint, chip and band. The board proves it, and the PR rechecks the transcribed values once; no test stays in the codebase, since the values are chosen once (user, 2026-12-02).
  - **Swift owns the colors, keyed by type key** (user, 2026-12-01). The engine sends no color. Each primary kind's set (`person`, `event`, `place`, later `organization`) and its five roles (ink, tint, line, chip, band) live in `PVColor` as `PVKindColorSet`; any other type key draws neutral. The test of the boundary: a theme the researcher picks in the app changes Swift only, never Go.
  - The feature-code string switches in `EvidenceSubjectKindStyle` and `SubjectTypeChrome` go, and so does the person fallback.
  - Binds S17-02, S17-03.
- **The `census` event type is dropped from the seed, and `occupation` is reworded.**
  - Existing catalogs keep the census term and its events.
  - The new `occupation` wording is "a job held for a span is a membership in the employer".
  - `employment` leaves [`seeded-vocabulary.md`](../../seeded-vocabulary.md) §3.4's horizon list.
  - Binds S17-06.

### Conclusions and pages

- **Organizations promote like places.** Identity Claims file the handle, and the bridges file onto association handles through the existing generic path. Matching gets the smallest `matchregistry` entry that works: name and type. Merging two households is an ordinary Promote. Labels are not evidence: an unnamed household merges through its members, by the existing segment and accept numbers: two shared members place it, one only offers it, and a type conflict stops it (user, 2026-12-03). Until S17-08 a promoted organization has no summary or location: Promote shows its ref alone, and Open on its card does nothing (user, 2026-12-03). Binds S17-07.
- **The Organization page is a placeholder.** It shows its Properties and the provenance sheet, like the Place and Event pages, and nothing else. There is no members list (user, 2026-12-01). Binds S17-08.
- **Affiliations is a block on the Person page's Vitals section, below its rows, filled by the person detail read.** It is no `ConclusionPageSection` case and has no query key of its own: it draws from the detail read Vitals already uses, so it follows that read's invalidation. A person with no membership shows no Affiliations block (user, 2026-12-05). Binds S17-11, S17-13, S17-21.
  - **One row per organization** (user, 2026-12-06). Its title, mark and type, then one facts line per membership: the role and that membership's dating, in date order. S17-11 shipped one row per membership; S17-21 groups them.
  - **The grouping is display only.** The role stays on the association key, so a change of role is still a new membership and the Promote rule is unchanged. `persondetail.Affiliations` stays the one walk, one entry per membership, which S17-12's window and S17-13's co-members read; a `persondetail` function beside the registry groups its rows by organization and assigns each its block; the FFI handler only maps. Rows are ordered by their earliest membership dating, undated last. A row's stop for Back is the organization, not an association.
  - **Households are a block of their own on Vitals**, beside Affiliations, drawn from the same read, with the same row (user, 2026-12-06). A household is a kind of membership with its own place on the page, not a different bridge: the data stays `organization_membership`. Which block a row goes in is the organization type registry's call (next section): the engine sends each row with its block, a proto enum (`AffiliationBlock`), and Swift maps the enum exhaustively onto one descriptor per block for its heading. There is no fallback block: UNSPECIFIED fails a parity test, as kinds do. A person with no household shows no Households block. Households sit above Affiliations, in one column at both widths; a household row shows no type line, which the block's Swift descriptor says, never a type check (user, 2026-12-06). Binds S17-21.

### The Timeline and households

- **An organization's event reaches a member's Timeline through the membership window.** The full rule is in [organizations.md § The membership window](organizations.md#the-membership-window).
  - The window is `valuecompare.DatingOf` of the membership, unchanged. A side it leaves open is closed by the person's birth, else death, else stays open.
  - The event passes when its dating, read at its widest, overlaps the window. An undated event passes and goes to the undated group.
  - The person's own participation in the same event wins, and the event shows once.
  - The row names the organization it came through. It is derived on read and never stored.
  - **One owner.** S17-12 adds one window function in `persondetail`. It takes the membership's `DatingOf`, with open sides closed from the life dating the Timeline already reads (`conclusionsummaries.lifeDating`), and is tested with `valuecompare.Window.Overlaps`. S17-13 calls it; nothing else computes a window.
  - The rule is the same for every organization type, with no flag.
  - Households are the case this is built for. Other organizations get exactly this and nothing more: the easiest behavior (user, 2026-12-01).
  - Binds S17-12.
- **Every organization obeys the simple rule; households are a registry exception.** Membership rows, the window and the Timeline are one code path for every organization type, and none of them names a type.
  - Type-specific behavior lives in one registry keyed by the `organization_type` term (`vocabkey` constants), the way `persondetail`'s `lifelineTypes` keys event types and `eventtitle` keys the couple rule.
  - A type with no entry, including every researcher-added type, gets the default: nothing extra, and its rows in Affiliations. Spike 17 registers one entry, `household`, with two capabilities: its own Vitals block (S17-21, which adds the registry) and list co-members (S17-13).
  - Nothing outside the registry compares a type to `household`.
  - **The app never decides an exception.** The engine sends the capability's result as optional data on the Affiliations row, and Swift draws the household line whenever that data is present. No Swift view switches on an organization type, in the same way kinds reach Swift as descriptors and the engine sends title sources.
  - A test registers a fake type with each capability and sees its block or its line, and a researcher-added type sees neither.
  - Co-members attach to the organization row, not to one membership: one line per household row, listing members whose windows overlap any of this person's windows in it.
  - Binds S17-21 (the registry, the household entry and its block), S17-13 (the co-members capability and its optional field on the row).
- **The household line reads the same windows.** For a membership in a household, the engine lists the household's other members whose windows overlap this person's, each with their own membership dating. The wording says what the evidence says ("Also in this household"), never "lived with". A person's own residence events stay theirs: they are not claimed onto the household's residence. Binds S17-13.

### Working labels

- **A working label is one audited write for every kind.** One `canonicalentities.SetLabel`, shaped like `SetPreferredLikeness`, sharing `InsertTx`'s trim through one helper (`conclusiontitle.Label`, S17-16). One FFI handler and one dialog opened from the shared Conclusion page header. The write's effects reach the graph cache and the search index. Promote passes a new handle's label through the existing `CreateInput.Label` and calls `SetLabel` for an existing one, in the same batch. Binds S17-14, S17-15.
- **The app calls a handle's label a research label.** Copy, L10n keys and the RPC say "research label"; the Evidence graph card's label keeps "working label" (user, 2026-12-03). These docs keep "working label" as the feature's name. Binds S17-14, S17-15.
- **Promote's label prompt reads the title Property.** A row shows the field unless its record has its kind's title Property (from the kind registry) or a research label. An Event is named by `event_name` alone: a title composed from its type, people or place does not hide the field (user, 2026-12-05). There is no per-kind branch. The label is written in the Promote batch at Done. Binds S17-15.
- **A research label and a card label are separate inputs to the title rule.** The research label (`canonical_entities.label`) and the Evidence graph card label (`subjects.label`) are different data. Both can title something, but each layer passes only its own to the one rule. The Evidence graph never reads a research label, and the Conclusion side (pages, lists, Promote, search, delete impact) never reads a card label (user, 2026-12-04). On the Conclusion side an Event is titled by recorded name, research label, generated title, then ref: the same name-label-ref rule as every kind, with the generated title before the ref. The graph's order stays as it is. Binds S17-19.

### Refused and parked

- **No Reconciliation Claim entry screen.** Entering a concluded value with an argument is a separate feature ([later](../../ideas/organizations-later.md#concluded-values-entering-reconciliation-claims)). The working-label editor is the only Conclusion-page writer this spike adds (user, 2026-12-01).
- **No "passes to members" flag, and no census household roles.** Both refused (user, 2026-12-01).
- **No `place_type`, `address`, household entry shortcuts, institutions, or "may follow death" flag.** Parked in [`organizations-later.md`](../../ideas/organizations-later.md).

## PR map

| PR | Title | Slice | Scope | Brief | Depends on | Plan | Status |
| --- | --- | --- | --- | --- | --- | --- | --- |
| S17-01 | Engine kind registry | 1 | One kind registry for summaries, search, location, counts and the FFI summary and detail handlers. No visible change | — | — | [plan](prs/S17-01-engine-kind-registry.md) | Landed #1073 |
| S17-16 | Engine-owned title rule | 1 | Kind registry declares each kind's title Property; the engine sends each summary's title source; Swift title displays read it. Promote anchors, card footers and delete-impact rows title handles as the lists do | — | S17-01 | [plan](prs/S17-16-engine-title-rule.md) | Landed #1080 |
| S17-02 | Kind colors keyed by type | 1 | `PVKindColorSet` owns each primary kind's colors, keyed by type key; the engine sends no color; a parity test against the kind list; palettes by `PaletteSort`; no person fallback. No visible change but the Source strip's ink | — | — | [plan](prs/S17-02-app-kind-colors.md) | Landed #1085 |
| S17-17 | App kind descriptors | 1 | One Swift descriptor per kind for copy, Promote sections and search presentation, replacing the `EvidencePrimaryKind` switches. No visible change | — | S18-01 | [plan](prs/S17-17-app-kind-descriptors.md) | Landed #1094 |
| S17-03 | Four kind colors | 2 | New person, event, place and organization color sets, colorblind-safe, as design-system tokens | S17-D1 | S17-02, S17-D1 | [plan](prs/S17-03-four-kind-colors.md) | Landed #1098 |
| S17-18 | Bridge kind descriptors | 3 | One Swift descriptor per bridge kind for its sentence, edit title and composer wording; refusal copy per refused pair; bridge cards read the engine's connect rules. No visible change | — | — | [plan](prs/S17-18-bridge-kind-descriptors.md) | Landed #1105 |
| S17-04 | Organizations on the Evidence graph | 3 | Seed organization, membership and organization participation; create and connect them on a graph and in the composer | S17-D2 | S17-01, S17-03, S17-16, S17-17, S17-18, S17-D2 | [plan](prs/S17-04-organizations-on-the-graph.md) | Landed #1110 |
| S17-06 | Drop the census event type; reword occupation | 3 | `census` leaves the event-type seed, its Swift constant and label; fixtures move. `occupation`'s description steers a job to a membership in the employer. One dogfood script | — | — | [plan](prs/S17-06-drop-census-event-type.md) | Landed #1115 |
| S17-07 | Promote organizations | 4 | Organizations promote and match on name and type; households merge across records | S17-D3 | S17-04, S17-D3, S18-22 | [plan](prs/S17-07-promote-organizations.md) | Landed [#1127](https://github.com/Jake-Robins-Studios/provenencia/pull/1127) |
| S17-08 | Organization page | 4 | Placeholder Conclusion page: Properties and the provenance sheet; opened from the graph; Promote titles a promoted organization | S17-D4 | S17-07, S17-D4 | [plan](prs/S17-08-organization-page.md) | Landed [#1134](https://github.com/Jake-Robins-Studios/provenencia/pull/1134) |
| S17-09 | Organizations list | 4 | Sidebar section, count and list of organizations, rows open the page; one list RPC for every Conclude kind. Stacked on S17-08's branch | S17-D5 | S17-08, S17-D5 | [plan](prs/S17-09-organizations-list.md) | Landed [#1135](https://github.com/Jake-Robins-Studios/provenencia/pull/1135) |
| S17-10 | Organizations in search | 4 | Organizations are a searchable kind; a hit opens the Organization page | — | S17-08 | [plan](prs/S17-10-organizations-in-search.md) | Landed [#1141](https://github.com/Jake-Robins-Studios/provenencia/pull/1141) |
| S17-20 | Search ranks without word rarity | 4 | Hits rank by the share of words matched, the field role, kind priority and the section, then how much of the matched field the words cover; BM25 leaves the score. Every search reorders | — | S17-10 | [plan](prs/S17-20-search-without-word-rarity.md) | Landed [#1145](https://github.com/Jake-Robins-Studios/provenencia/pull/1145) |
| S17-14 | Working label editor | 6 | Edit a handle's label on every Conclusion page; one audited write | S17-D9 | S17-D9 | [plan](prs/S17-14-working-label-editor.md) | Landed #1122 |
| S17-15 | Working label on Promote | 6 | A row whose record has no name or research label offers a label field, written at Done | S17-D10 | S17-14, S17-16, S17-19, S17-D10, S18-04 | [plan](prs/S17-15-promote-label-field.md) | Landed #1158 |
| S17-19 | Event titles: research label first | 6 | On the Conclusion side an Event's research label titles it before the generated title; the graph's card titles stay as they are | — | S17-14, S17-16 | [plan](prs/S17-19-event-titles-research-label-first.md) | Landed #1153 |
| S17-11 | Affiliations on the Person page | 5 | Block on Vitals below its rows: each membership's organization, type, role and dates; none when the person has no membership | S17-D6 | S17-08, S17-D6 | [plan](prs/S17-11-person-affiliations.md) | Landed [#1167](https://github.com/Jake-Robins-Studios/provenencia/pull/1167) |
| S17-21 | Affiliations by organization; Households block | 5 | One Affiliations row per organization, a facts line per role; household memberships move to a Households block on Vitals, chosen by a new organization type registry | S17-D11 | S17-11, S17-D11 | [plan](prs/S17-21-affiliations-by-organization.md) | Landed [#1180](https://github.com/Jake-Robins-Studios/provenencia/pull/1180) |
| S17-12 | Organization events on the Timeline | 5 | Events reached through memberships by the window rule, marked via the organization | S17-D7 | S17-11, S17-D7 | [plan](prs/S17-12-organization-events-on-the-timeline.md) | Landed [#1176](https://github.com/Jake-Robins-Studios/provenencia/pull/1176) |
| S17-13 | Also in this household | 5 | A household row lists the other members whose windows overlap | S17-D8 | S17-12, S17-21, S20-08, S17-D8 | — | Scoped |
| S17-99 | Spike close / docs | — | The ship logs' follow-ups triaged, [`archive-docs`](../../../.agents/skills/archive-docs/SKILL.md) | — | all, S20-15Q | — | Scoped |

## Design track

| Brief | View | Gates | Notes |
| --- | --- | --- | --- |
| S17-D1 | Evidence graph cards and edges, Properties strips, Promote kind tile | **S17-03** | Four kind color sets drawn together; colorblind simulation; light and dark |
| S17-D2 | Evidence graph: organization card, marks for organization and both bridges, connect sentences | **S17-04** | The card names its type in its Organization type row; bridges borrow colors per the rule |
| S17-D3 | Promote page: the organizations section | **S17-07** | The existing row anatomy |
| S17-D4 | Organization page | **S17-08** | Copies the Place page's placeholder shape |
| S17-D5 | Organizations list and sidebar entry | **S17-09** | Copies the Places list |
| S17-D6 | Person page: Affiliations section | **S17-11** | A block on Vitals, below its rows |
| S17-D11 | Person page Vitals: Affiliations by organization and the Households block | **S17-21** | Iterates on S17-D6's board |
| S17-D7 | Person page Timeline: a row reached through an organization | **S17-12** | The "via" mark |
| S17-D12 | Person page Timeline: a span's row at its start, a research label in italic, a via row's members | **S17-12** (user round) | Iterates on S17-D7's board (user, 2026-12-06) |
| S17-D8 | Person page Households: the household line | **S17-13** | Iterates on S17-D11's board |
| S17-D9 | Conclusion page header: research label slot and dialog | **S17-14** | Agreed 2026-12-03 |
| S17-D10 | Promote page: the label field on a row | **S17-15** | Iterates on S17-D3's board |

## Slices

**✎ = design brief**, just before the PR it gates. **Check** = what you can verify in the app when the slice lands.

**Slice 6 runs before slice 5** (user, 2026-12-04): working labels and Promote finish before the Person page work. The slices keep their numbers, which landed plans and briefs already cite. Within slice 6, S17-19 comes first (no brief), while S17-D10 is drawn for S17-15.

```text
SLICE 1 — Kinds as data
  S17-01  Engine kind registry
  S17-16  Engine-owned title rule
  S17-02  Kind colors keyed by type
  S17-17  App kind descriptors
  Check: the app looks and behaves as before; the kind lists in Go and Swift are each one registry, and titles come from the engine

SLICE 2 — Kind colors
  ✎ S17-D1 ──▶ S17-03  Four kind colors
  Check: person, event and place cards read apart, also in a colorblind simulation

SLICE 3 — Organizations on the Evidence graph
  S17-18  Bridge kind descriptors
  ✎ S17-D2 ──▶ S17-04  Organizations on the Evidence graph
  S17-06  Drop the census event type; reword occupation
  Check: a 1901 census graph holds a household, four memberships and its residence; new catalogs have no census event type

SLICE 4 — Organizations as Conclusions
  ✎ S17-D3 ──▶ S17-07  Promote organizations
  ✎ S17-D4 ──▶ S17-08  Organization page
  ✎ S17-D5 ──▶ S17-09  Organizations list
  S17-10  Organizations in search
  S17-20  Search ranks without word rarity
  Check: the 1901 and 1911 households merge at Promote, list, search and open on their page; "Robins org" lists the Robins organizations, then the other Robins titles, with no record matched on a rare word alone

SLICE 6 — Working labels
  ✎ S17-D9  ──▶ S17-14  Working label editor
  ✎ S17-D10 ──▶ S17-15  Working label on Promote
  S17-19  Event titles: research label first
  Check: bar outcome 6

SLICE 5 — Organizations on the Person page
  ✎ S17-D6 ──▶ S17-11  Affiliations on the Person page
  ✎ S17-D11 ──▶ S17-21  Affiliations by organization; Households block
  ✎ S17-D7 ──▶ S17-12  Organization events on the Timeline
  ✎ S17-D8 ──▶ S17-13  Also in this household
  Check: bar outcomes 4 and 5 on the Smith household and an Air Force membership

S17-99 — Spike close / docs
```

**What can run in parallel:**

- Slice 6 runs after slice 4 and before slice 5; neither slice depends on the other, so the order is a choice, not a dependency. S17-14 landed before S17-08, so the Organization page has the editor from the shared header.
- S17-06 can ship at any time.
- S17-21 can run beside S17-12: S17-12 changes how `Affiliations` walks, S17-21 groups its rows and draws them; the second to land rebases. S17-13 waits for both.
- S17-01 → S17-16 and S17-02, S17-17 are two parallel tracks.
- S17-10 can run beside S17-09.
- S17-20 runs after S17-10 and beside any other slice.
- S17-15 after S17-19: its titled-by-ref flag reads the Event title inputs as S17-19 splits them (plan review, 2026-12-04).

**Spike 18 is open beside this one.** These PRs change the same code as a Spike 18 PR, and the map names the order in both maps:
- S17-17 after S18-01, because both reshape `PromoteModel` and `PromoteView`.
- S17-07 after S18-22, because both change `promotealign`'s candidates.
- S17-15 after S18-04, because both change Promote's Done.
- S18-25 after S17-01, because both change `searchindex` `handles.go` and `add-searchable-kind`.
- S17-20 and S18-21Q both change `FTSSearcher.Search` in `core/search/fts.go`; neither needs the other, and the second to land rebases.
- S18-38 after S17-02 and S17-16, because both change what `FakeStore` composes: kind presentation and titles.

**Spike 20 is open beside this one** ([map](../spike-20/deployment-plan.md)), named in both maps:
- S17-13 after S20-08: its co-member line shows each member's dating in `PersonAffiliationsSection.swift`, with the one-sided wording S20-08 adds.
- S17-99 after S20-15Q, which moves the membership window and the organization type registry from this folder into the conclusion layer document before the folder is archived.

### Dependencies at a glance

```text
S17-01 ──▶ S17-16 ───────────┐
S17-17 ─────────────────────┤
S17-18 ─────────────────────┤
S17-02 ──▶ S17-03 ──────────┴──▶ S17-04 ──▶ S17-07 ──▶ S17-08 ──▶ S17-09
                                              ├──▶ S17-10 ──▶ S17-20
                                              └──▶ S17-11 ──▶ S17-12 ──▶ S17-13
                                                         └──▶ S17-21 ──────┘
S17-14 ──▶ S17-15 (also after S17-16 and S17-19)
S17-14 ──▶ S17-19 (also after S17-16)
S17-06: none
S20-08 ──▶ S17-13
S20-15Q ──▶ S17-99
```

---

## PR scopes

Input to [`plan-pr`](../../../.agents/skills/plan-pr/SKILL.md).

### Slice 1 — Kinds as data

#### S17-01 — Engine kind registry

**Ships.**
- `vocabkey.PrimaryKinds` stays the declared list (the seed reads vocabkey, not the reverse) and `IsPrimaryKind` becomes `slices.Contains` over it. The existing parity tests keep guarding it.
- Each place that switches on person/event/place reads one kind registry, so a fourth kind is one registration:
  - `conclusionsummaries` (`Want`, `Add`, the display check, list order)
  - search (`searchindex` `matchText`, `core/search` kinds, `locationFor`)
  - `workspacelocation`
  - the nav counts response, as a list by kind
  - the FFI handlers `conclusionSummaryProto` and `attachSummary`

**Not this PR.** Any organization (S17-04). The title rule (S17-16). Swift (S17-02, S17-17).
**Check.** Backend-only: the Go suite and the Swift suite pass unchanged. Every list, count, search hit and page opens as before. Each kind table has a guard test holding its keys to `vocabkey.PrimaryKinds()`, so adding a kind there names every table that still lacks it.
**Context.** Working rule "Organization is a fourth primary kind, and kinds are data".
- Updates [`add-searchable-kind`](../../../.agents/skills/add-searchable-kind/SKILL.md) and [`add-workspace-place`](../../../.agents/skills/add-workspace-place/SKILL.md) where they say to add a case.
- If the plan runs past about 10 steps, split summaries and FFI from search and location.

#### S17-16 — Engine-owned title rule

**Ships.**
- The kind registry declares each kind's title Property: person `name`, place `toponym`, event `event_name` (the naming matrix's first row).
- Summaries send their title source (name, label or ref), chosen by one engine rule.
- `PersonTitleDisplay`, `PlaceTitleDisplay` and `EventTitleDisplay` draw what they are sent. The Go copies (`placeTitle`, `personSortKey`, `matchText`) read the one rule.
- Three places that titled a handle with less than the rule now read its summary (user, 2026-12-01): Promote's anchor rows (was `membership.name?.form ?? membership.entity.ref`), the membership line on a graph card (persons only), and delete-impact rows for a handle (label or ref).

**Not this PR.** The Promote label field and the per-row "titled by its ref" flag (S17-15; the flag moved there, user 2026-12-01).
**Check.** Lists, pages and search read as before. A promoted place card and Promote's anchor row show the place's toponym; a delete-impact row shows a person's name. A test builds each kind's handle from its declared title Property and sees its title source.
**Context.** Working rule "The engine owns the title rule"; map review K-2. Updates [`macos-client-patterns.md`](../../macos-client-patterns.md) where it names who chooses a title.

#### S17-02 — Kind colors keyed by type

**Ships.**
- The presentation carries no color: the per-role tokens go (the unused edge tokens too), with nothing in their place (user, 2026-12-01).
- `PVKindColorSet` in `PVColor` holds each primary kind's five roles, band included, keyed by type key. The string switches in `EvidenceSubjectKindStyle` and `SubjectTypeChrome` go, and so does their person fallback. Source's Properties strip draws neutral ink (user, 2026-12-01).
- A Swift test keeps `PVKindColorSet` equal to `EvidencePrimaryKind`.
- The graph palette and the citation composer offer the engine's placeable types in `PaletteSort` order, by one rule.
- `FakeStore`'s `syntheticPresentation` follows. `CatalogConnectRule.productMatrix` carries no color; S17-04 updates it with the organization bridges.

**Not this PR.** New colors (S17-03). Copy and wiring per kind (S17-17).
**Check.** Every graph, Properties strip and Promote tile looks as before, except the Source strip's ink. A primary kind with no Swift set fails the parity test.
**Context.** Working rules "kinds are data" and "Four kind colors are drawn as a set".
- Updates [`design-system-layers.md`](../../design-system-layers.md) and the kit [`README.md`](../../../macos/App/DesignSystem/README.md) on where kind colors live.
- Updates `.cursor/rules/macos-client.mdc` where it describes the closed kind enum.

#### S17-17 — App kind descriptors

**Ships.**
- One Swift descriptor per primary kind, keyed by type key. It holds:
  - the kind's copy: Promote's new, search, no-matches and duplicate strings; open and delete-confirm; the graph's add, edit, tool, hint and default label
  - its mark
  - its Promote section
  - its search hit presentation
- Every switch on `EvidencePrimaryKind` reads it: `L10n` Promote, open-handle and Unpromote functions; `EvidenceGraphModel`; `CatalogSearchHitPresentation`; `CatalogSearchKind`. The summary mappings (`GoStore`, `ConclusionSummaryDisplay`) stay per kind: summary fields really differ.
- `PromoteView`'s sections iterate the descriptors in `PaletteSort` order.
- The membership reply carries the engine's location, so opening a handle from a graph card reads no Swift kind → section table; the card naming key is pinned to `vocabkey.TitleProperty`.
- `EvidencePrimaryKind` and `EvidenceBridgeKind` no longer hide a type the engine sends: a "bridge kinds" parity row pins the bridge enum as the primary one is pinned.
- If the descriptor list replaces `EvidencePrimaryKind.allCases`, S17-02's `KindColorsTests.everyPrimaryKindHasASet` anchors on it.

**Not this PR.** Colors (S17-02). Workspace sections and lists (S17-09).
**Check.** No visible change: Promote, the graph's tools and dialogs, search hits and delete confirms read as before. A test with palette order place, person, event sees Promote's sections in that order; a new kind compiles only with its descriptor arm.
**Context.** Working rule "kinds are data"; map review K-1. Updates `.cursor/rules/macos-client.mdc` and [`add-workspace-place`](../../../.agents/skills/add-workspace-place/SKILL.md) if they teach the enum switches. Split colors-adjacent mark work from copy if the plan runs past about 10 steps.

### Slice 2 — Kind colors

#### S17-03 — Four kind colors

**Ships.**
- Person, event, place and organization color sets from S17-D1 (ink, tint, line, chip, band; light and dark) as `PVColor` tokens.
- Organization's tokens are ready for S17-04, which adds `case organization` to `PVKindColorSet` with the kind (S17-02's test fails a primary kind with no set).

**Not this PR.** The organization type itself (S17-04).
**Check.** On a graph with a person, an event and a place, the three cards and their edges read apart, also in macOS's color filters for protanopia, deuteranopia and tritanopia. The PR body lists the pair distances.
**Context.** Working rule "Four kind colors are drawn as a set"; S17-D1. The design project's `tokens/colors.css` is the source, per the kit README.

### Slice 3 — Organizations on the Evidence graph

#### S17-18 — Bridge kind descriptors

**Ships.** The bridge counterpart of S17-17, before S17-04 adds two bridges (plan review of S17-04, user 2026-12-02). No visible change.
- One `BridgeKindDescriptor` per `EvidenceBridgeKind`, behind one exhaustive switch, read by every switch on a bridge kind or its type key: `ConnectionSentenceRegistry`'s kind entry (its term Property optional, so location names none), `EvidenceGraphModel.editDialogTitle`, and the composer's `kindChrome`, `endTitles`, `listedLine`, `readingSentence`, `termPlaceholder`, `pieces` and `ConnectionTermCopy.label`. The composer orients ends through `ConnectEndpointBinding`, as it saves them, so no arm compares `"person"` or `"event"` literals.
- Refusal copy is one table keyed by the refused pair, read by the composer's `resolvePair`.
- Bridge cards decide their sentence Properties from the engine's connect rules the snapshot already holds; `CatalogConnectRule.productMatrix` is read only by `FakeStore` and tests.

**Not this PR.** Any new bridge (S17-04). New copy.
**Check.** The graph's bridge cards, edit sheets and the composer's connection rows read as on `main` for all four bridges.
**Context.** Working rule "Organization is a fourth primary kind, and kinds are data"; S17-17's plan as the precedent; the composer switches S17-04's plan review listed.

#### S17-04 — Organizations on the Evidence graph

**Ships.**
- The seed gains:
  - the `organization` type (with prefixes, presentation and mark)
  - `organization_name`, `organization_type` and their terms
  - the `organization` endpoint property
  - `organization_membership`, with `membership_role` and its terms and the four dates
  - `organization_participation`
- `vocabkey` gains `Organization` in `PrimaryKinds`, with `organization_name` as its title Property (S17-16), and `vocabkeytest.Unbuilt` lists its four layers (S17-01). `PVKindColorSet` gains `case organization` from S17-03's tokens (S17-02). The Swift descriptor (S17-17) gains one organization entry.
- `connectrules` gains both bridges and refuses organization ↔ place.
- On a graph, a researcher creates an organization card and connects a person by Membership and an event by Organization participation. The card is named by `organization_name`, else its label.
- The Citation composer, where a connection's role and dates are entered, gives both bridges S17-18 descriptor entries worded on participation's pattern. No brief for the composer (user, 2026-12-02).
- The dogfood script ships with the PR.

**Not this PR.** Promote (S17-07). Household-specific behavior (S17-13).
**Check.** On a 1901 census graph, add "Smith" (type household). Connect four people by Membership (role member, as of the census day). Connect the household by Organization participation to a residence event at a Place. Connecting the household straight to a Place is refused.
**Context.** Working rules on the organization, Membership and Organization participation; [organizations.md § Data model](organizations.md#data-model).
- Updates [`seeded-vocabulary.md`](../../seeded-vocabulary.md) §3.1–3.4, [`catalog-refs.md`](../../catalog-refs.md), and the prose kind lists in [`conclusion-layer-data-model.md`](../../conclusion-layer-data-model.md) §5.3 and §6.
- Uses [`add-seeded-vocabulary`](../../../.agents/skills/add-seeded-vocabulary/SKILL.md).

#### S17-06 — Drop the census event type; reword occupation

**Ships.**
- `census` leaves the event-type seed and `SeededEventTypeTerm.census` in `ConclusionVocabulary.swift`.
- `L10n` has an event-type census entry: the `SeededEventTypeTerm.census` case in `L10n.swift`'s term switch, `eventTypeCensus`, and `propertyTerm.event_type.census` in `Localizable.xcstrings`. The plan decides whether it goes or stays for catalogs that keep the term (see **Check**).
- The `event_type` and `start_date` descriptions in the registry stop citing census ("birth, census, …", "census day range").
- `occupation`'s description in the registry and [`seeded-vocabulary.md`](../../seeded-vocabulary.md) §3.2 says a job held for a span is a membership in the employer. Today it says "an employment event", which steers researchers to a type that will never be seeded.
- §3.4 drops the `census` row, and `employment` leaves its horizon list.
- Census fixtures in Swift tests (`PersonTimelineLifelineTests`, `PersonTimelineContentTests`) move to another event type.
- Existing catalogs keep the term. One dogfood script updates the three descriptions (`event_type`, `start_date`, `occupation`).

**Check.** A new catalog offers no Census event type, and the Properties page's description of Occupation reads the new wording. The dogfood project's census events still show as before.
**Context.** Working rule "The `census` event type is dropped from the seed, and `occupation` is reworded"; [organizations.md § Households](organizations.md#households) on what a census becomes. Folds in the former S17-05Q (user, 2026-12-02).

### Slice 4 — Organizations as Conclusions

#### S17-07 — Promote organizations

**Ships.**
- Organizations promote: Identity Claims onto a new or an existing organization handle, with both bridges filed onto association handles.
- `matchregistry` gains organization entries for name and type, so `evidencelayer` and `promotealign` rank organization candidates.
- The Promote page has an organizations section.

**Not this PR.** The Organization page (S17-08). The label field on a row (S17-15).
**Check.** Promote the 1901 Smith household. On the 1911 census graph, Promote offers the existing household for its Smith household; choosing it merges them, and the memberships file. Promote with up to 60 household graphs on one Source stays as fast as with people.
**Context.** Working rule "Organizations promote like places".
- [`conclusion-layer-data-model.md`](../../conclusion-layer-data-model.md) §5.3–5.4.
- [`add-match-rule`](../../../.agents/skills/add-match-rule/SKILL.md) and the [`matching-model.md`](../../matching-model.md) knob inventory.

#### S17-08 — Organization page

**Ships.**
- A placeholder Organization Conclusion page on the shared detail shell: its Properties and the provenance sheet.
- Its title comes from the engine's title rule (S17-16), with no `OrganizationTitleDisplay` of its own.
- The engine entries for organization in the location, summaries and wire layers, with the `ConclusionSummary` `oneof` case; `vocabkeytest.Unbuilt` drops those three layers.
- A workspace location, opened from a promoted card on the graph. Promote has no Open (S17-07 D-8); its rows title a promoted organization from the new summary.
- The `organizations` section and its detail place; the list place waits for S17-09, stacked on this PR (user, 2026-12-03).
- Conclude sections read their kind's descriptor (`WorkspaceSection.primaryKind`), and the kind readers share one generic constructor, so organization is one entry in each.

**Not this PR.** The list (S17-09). Members (later).
**Check.** Open the promoted Smith household from its graph card. The page shows its name, type and each value's provenance sheet. Back returns to the graph.
**Context.** Working rule "The Organization page is a placeholder"; [`add-workspace-location`](../../../.agents/skills/add-workspace-location/SKILL.md). The Place page is the model.

#### S17-09 — Organizations list

**Ships.**
- An Organizations section in the sidebar's Conclude group, with its count.
- A native list of organization summaries (title, type) on the shared list page. Rows open the Organization page.
- One list call for every Conclude kind, `ListConclusionSummaries` by kind, in place of the Persons, Events and Places list RPCs, with one store method and one cache entry shape: the Organizations list and every later kind's add no call of their own (user, 2026-12-03).

**Not this PR.** Search (S17-10).
**Check.** The sidebar shows Organizations with a count. The list shows the Smith household and the Air Force, and a row opens its page. A new organization promoted elsewhere appears without a reload. The list loads and merges at 2,000 organizations as the Places list does.
**Context.** Working rule "kinds are data" (S17-01 left the summary slot); [`add-workspace-place`](../../../.agents/skills/add-workspace-place/SKILL.md).

#### S17-10 — Organizations in search

**Ships.** Organizations are a searchable kind: their names and labels are indexed, and a hit opens the Organization page. The search layer gets its `matcherByKind` entry and `handle(…)` registration; `vocabkeytest.Unbuilt` is empty again. The hit row is the existing anatomy with S17-D2's mark.
**Check.** Typing "Smith" in the omnibar lists the household with its mark; Return opens its page. Indexing adds one document per organization handle, 2,000 at scale.
**Context.** [`add-searchable-kind`](../../../.agents/skills/add-searchable-kind/SKILL.md), as S17-01 leaves it.

#### S17-20 — Search ranks without word rarity

**Ships.**
- BM25 leaves the hit score in `core/search/fts.go`: FTS still finds candidates, and its rank no longer multiplies the field score, so a rare word ("org" in "example.org") no longer outweighs a common surname in a title. Word rarity works against a family-history catalog, whose most searched name is its most common one (user, 2026-12-04).
- Shortness stays: within a field role, a hit ranks higher the more of the matched field the query's words cover ("Robins" covers all of "Robins", a third of "Robins Family Bible"), measured per field from the text the scorer already holds. It never lifts a lower field role over a higher one: title over other names over descriptors over body.
- Order: the share of the query's words matched, the field role, kind priority and the section boost (with a kind word's sort), shortness, then kind and title, so ties are stable.
- The plan lists the ranking tests whose expected order changes on purpose and checks a set of dogfood queries ("Robins", "Robins org", "James Robins", a source title, a metadata field label) before and after.

**Not this PR.** Splitting the secondary column into other names and descriptors with their own weights (raised in S17-10's manual check, not scheduled). Fuzzy matching's Jaro–Winkler gate.
**Check.** "Robins org" lists the Robins organizations, then the other records with Robins in the title, shorter titles first, and no record that matched only on a rare word. A metadata field matched in its description ranks below every title match on the same words.
**Context.** S17-10's ship log, user rounds 2 and 3; [`archive/spike-3/omnibar-search.md`](../archive/spike-3/omnibar-search.md) (ranking); `core/search/registry.go` `scoreFields`, `ScoreMix`.

### Slice 6 — Working labels

#### S17-14 — Working label editor

**Ships.**
- `canonicalentities.SetLabel`, an audited update shaped like `SetPreferredLikeness` and sharing `InsertTx`'s trim through one helper. Its effects reach the graph cache and the search index.
- One FFI handler.
- A research label slot in the shared Conclusion page header's right column, above the ref, so every kind gets it. It shows on every page, whatever titles it (user, 2026-12-03). Adding and editing open the kit's FormDialog; the header has no inline editor (board S17-D9, agreed 2026-12-03).
- The ref shows in the header's right column on every page, including a page titled by its ref (user, 2026-12-03).

**Not this PR.** The Promote prompt (S17-15). Merge's label choice (later).
**Check.** Type "Mother of James" on a nameless Person page. The page, the Persons list and the omnibar show it in italic. Clearing it brings the ref back.
**Context.** Working rule "A working label is one audited write for every kind"; [`working-labels.md`](working-labels.md); [`add-audit-scope`](../../../.agents/skills/add-audit-scope/SKILL.md), [`add-ffi-handler`](../../../.agents/skills/add-ffi-handler/SKILL.md).

#### S17-15 — Working label on Promote

**Ships.** The engine flags each Promote row and target whose handle would have neither its kind's title Property nor a research label (moved here from S17-16, user 2026-12-01; an Event's composed title does not count, user 2026-12-05). A flagged row shows a label field. Its copy names the missing title Property. The label rides in the Promote batch and is written at Done, in the same revision: a new handle's label through `CreateInput.Label`, an existing handle's through `SetLabel`. Cancel writes nothing.
**Check.** Promote a new household with no recorded name. Type "the Smith household" and press Done. The new handle is titled by the label. A named person's row shows no field.
**Context.** Working rule "Promote's label prompt reads the title Property"; [working-labels.md § One rule](working-labels.md#one-rule-not-one-per-kind).

#### S17-19 — Event titles: research label first

**Ships.**
- `eventtitle.Parts` holds the research label and the card label as two inputs. `conclusionsummaries` (`eventTitle`) fills only the research label; `grapheventtitles` fills only the card label.
- `eventtitle.Choose` tries the research label second, after the recorded name, and the card label where the label is tried today, after the subjects. Every Conclusion surface follows through the Event summary: the Event page, the Events list, Promote's rows and search. Swift draws the plan it is sent, so `EventTitleDisplay` has no order to change.
- The plan weighs the longer-term shape: `conclusiontitle` owning "name, else label, else the kind's generated fallback, else ref", with Events declaring the matrix as their fallback in the kind registry (S17-16), so a later kind with a generated title (a household from its members) needs no new branch. Against the generic-infrastructure preference.

**Not this PR.** The Promote label prompt (S17-15; its "titled by its ref" condition is unchanged). A subtitle for the generated title. Search's secondary line.
**Check.** On an Event page for "Birth of James Smith", add the research label "James's baptism?". The page, the Events list, the omnibar and Promote's anchor row show it in italic. Clearing it brings "Birth of James Smith" back. On the Evidence graph the same event's card still reads "Birth of James Smith", and a card with a card label and no subjects still shows the card label. Backend-only test: `eventtitle_test.go` covers both orders.
**Context.** Working rule "A research label and a card label are separate inputs to the title rule"; [working-labels.md § Event titles](working-labels.md#event-titles-the-label-before-the-generated-title). Tests to update: `core/eventtitle/eventtitle_test.go`, the summaries tests, `EventTitleDisplayTests`, `EventDetailTests`. Updates [`macos-client-patterns.md`](../../macos-client-patterns.md) only if it states the Event order. The omnibar draws a label-titled hit in italic from S17-10 (its search row reads the title source), so the omnibar step needs no Swift change here.

### Slice 5 — Organizations on the Person page

#### S17-11 — Affiliations on the Person page

**Ships.**
- An Affiliations block on the Vitals section, below its rows, drawn from the person detail read, with no query key of its own and no `ConclusionPageSection` case. A person with no membership shows none.
- One row per membership: the organization's title, mark and type, the role, and the membership's dating, sent by the engine (`persondetail`). A row opens the organization.
- Re-sized (2026-12-05): a Vitals block, not a page section, and the row adds the organization's type (user, while planning).
- A hop named by role, `OrganizationsOfMember`, in `core/hops`.

**Not this PR.** The household line (S17-13). Timeline rows (S17-12).
**Check.** Each of the Smith children shows "the Smith household" with "Household · Member · as of 1901". A person with 20 memberships shows 20 rows in date order.
**Context.** Working rule "Affiliations is a Person page section under Vitals"; `ConclusionPageSection`.

#### S17-21 — Affiliations by organization; Households block

**Ships.**
- A `persondetail` function groups `Affiliations`' rows by organization: one row per organization with its memberships (role and dating each), in date order, and its block; `Affiliations` itself stays one entry per membership. The wire shape: `Affiliation { organization, block, repeated AffiliationMembership memberships { association, role, dating } }`, mapped by the handler with no logic. Swift draws one facts line per membership under the title. A row's Back stop is the organization.
- The organization type registry, keyed by the `organization_type` term (`vocabkey` constants), with an empty default and one `household` entry whose capability is its own block. Swift maps the `AffiliationBlock` enum exhaustively onto a descriptor per block and draws the Households and Affiliations blocks from them; no view names a type.
- Docs it updates: [`macos-client-patterns.md`](../../macos-client-patterns.md) on the Vitals Affiliations block; [`add-workspace-location`](../../../.agents/skills/add-workspace-location/SKILL.md)'s related handles (Households, the anchor now the organization); [organizations.md](organizations.md) on where memberships show.

**Not this PR.** The household line (S17-13). A different bridge or a role for households: the data stays `organization_membership` with role `member`.
**Check.** A soldier who was a Private then a Sergeant in one regiment shows one regiment row with two facts lines. Each Smith child shows "the Smith household" under Households, not Affiliations; a person with only a household shows no Affiliations block. A researcher-added type's rows stay under Affiliations. A person with 20 memberships opens no slower than today.
**Context.** Working rules "Affiliations is a block on the Person page's Vitals section" and "Every organization obeys the simple rule; households are a registry exception"; `core/database/persondetail/affiliations.go`; `core/database/persondetail/lifeline.go` `lifelineTypes` as the registry pattern; `macos/App/Features/Conclusions/PersonAffiliationsSection.swift`; [organizations.md § Households](organizations.md#households).

#### S17-12 — Organization events on the Timeline

**Ships.**
- One window function in `persondetail`: the membership's `DatingOf`, open sides closed from `conclusionsummaries.lifeDating`, tested with `valuecompare.Window.Overlaps`.
- `persondetail`'s Timeline adds events reached through memberships by that window. The hop is `EventsOfOrganization` in `core/hops`.
- Undated events go to the undated group. A person's own participation wins.
- A row reached this way names its organization.

**Not this PR.** Life bounds beyond the window ([later](../../ideas/organizations-later.md#life-bounds-beyond-the-membership-window)).
**Check.** Bar outcome 5. A person with 20 memberships in an organization with 300 events opens no slower than today.
**Context.** Working rule "An organization's event reaches a member's Timeline through the membership window"; [organizations.md § The membership window](organizations.md#the-membership-window); [`structured-date-model.md`](../../structured-date-model.md) on dating.

#### S17-13 — Also in this household

**Ships.** A second capability on S17-21's `household` registry entry: co-members. For a row whose type has it, the engine lists the organization's other members whose windows overlap this person's, each with their own dating. It uses S17-12's window function, through `MembersOfOrganization`, on the person detail read, and fills the row's optional co-members data. Swift draws the line when the data is present and checks no type. Whether it needs a registered cache entry is the plan's call, against "no Go cache for a view that is one query".
**Check.** Bar outcome 4: the 1905 child's row in the Households block lists the members whose windows reach theirs.
Re-scoped (2026-12-06): the registry and the household entry move to S17-21; the line draws in the Households block.
**Context.** Working rules "Every organization obeys the simple rule; households are a registry exception" and "The household line reads the same windows"; `core/database/persondetail/lifeline.go` `lifelineTypes` as the pattern; [organizations.md § Households](organizations.md#households); [`catalog-caches.md`](../../catalog-caches.md) if it caches.
