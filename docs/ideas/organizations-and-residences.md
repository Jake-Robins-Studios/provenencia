# Organizations, households and residences

**Status:** idea, likely the next spike (user, 2026-11-29). Organizations and the residence model are coupled and ship together. This file merges `organizations.md` (2026-10-25, descoped from S11-48) and `place-types-and-households.md` (2026-11-28). The decisions below are from discussions on 2026-11-28 and 2026-11-29 unless marked otherwise. Working labels for unnamed people, places and households are in [`handle-labels.md`](handle-labels.md).

## The model in brief

- **An organization is a Subject type**, beside `person`, `event` and `place`. A **household is a type of organization**: the people living under one roof. It is not a family. Family is kinship, which already exists.
- **People belong to an organization through a membership**: a person-to-organization link with a role (head, wife, son, boarder, member, private, employee, …) and its own dates. Clubs, lodges, the military, employers and legislatures all use it. Employment is a membership, not an event.
- **Memberships are open-ended records.** Only households have rules; every other membership is evidence the app records and shows, nothing more.
- **Organizations reach places only through typed events**, as people do. A household at a house is a `residence` event with the household as participant. There is no bare organization-to-place link.
- **Places are physical.** A Place is a building, a farm, a town. A seeded **`place_type`** says which, and a seeded **`address`** holds a street address or lot.
- **A person may also have their own residence events,** and often will: a phone book, an obituary, someone living alone. Several entry shapes are valid. One derived reader answers "where did this person live, and with whom", whichever shape the evidence came in.
- **The Conclusion layer joins the points into spans.** Identity Claims merge records of one residence, and Reconciliation Claims hold the concluded start and end.

## Organizations

Many records name a body a person belonged to, served or passed through: a parish or congregation, an employer, a school, a regiment or ship's company, a lodge (Orange Lodge, Masons, Oddfellows), a union, a benevolent society, a household. Today that body can only be a `remark`, a researcher text Property, or a term (S11-48's religion). None of those gives it a record of its own. There's no place for its history (founding, what it was part of, what it merged into), no way to say two records mean the same body ("St. Patrick's, Ottawa" in a baptism and a marriage), and no query from the body's side (everyone baptized at St. Patrick's, everyone in the 48th Highlanders).

**Shape:**

- **Properties.** A name (text, multiple, like `toponym`), a period (`start_date` / `end_date`, as on a Place), an `organization_type` term (household, congregation, regiment, employer, school, lodge, …), and any Property the researcher adds.
- **Structure like places.** Organizations have the same shape as places: a period, "part of" (parish → diocese → church; company → battalion → regiment) and "succeeded by" (Methodist Church of Canada → United Church of Canada, 1925). An `organization_relationship` bridge copies `place_relationship` and its `part_of` / `succeeded_by` terms.
- **People link through a membership with a graded role.** The role says how strong the link is: `affiliated` (a census says so), `member`, `baptized`, `communicant`, `employee`, `student`, `soldier`, `clergy`, `officer`, and for a household `head`, `wife`, `husband`, `son`, `daughter`, `boarder`, `lodger`, `servant`. The Source decides the role, so "R.C." on a census never claims membership. Whether the person practised is a Conclusion the researcher argues. A membership carries `start_date`, `end_date` and `as_of`, as an event does.

### Organizations reach places only through typed events (decided)

An organization-to-place link is ambiguous. "The Air Force, connected to Trenton" could mean a base, a headquarters or a theatre of operations. The model already answers this for people: `connectrules` refuses `person ↔ place` (`productRefusals` in `core/connectrules/connectrules.go`), so a person reaches a place through an event and its Location. Organizations follow the same rule, with no organization-to-place bridge. The event type says what the connection means: `stationed` or `headquartered` for the Air Force, `met at` for a congregation at a church building, `residence` for a household at a house.

This also answers the old "building or body" question: the congregation is the organization, and the church building is a Place it reached through events.

### Organizations participate in events (decided)

An event's participant may be an organization as well as a person: the household resided at a house, the regiment fought at Vimy, the company opened a mill, the congregation built a church. These are the organization's own events, at the organization's level. An individual's employment or enlistment is a membership, not an event with the organization as participant (decided, 2026-11-29). It's new infrastructure, but there's nothing semantically wrong with it. It's registry data in `connectrules`: either the participation bridge's person endpoint also accepts an organization, or organizations get a participation bridge of their own (open question 1).

### Participation passes to members only where the registry says so (decided)

If three people are members and the organization takes part in an event, did all three take part? Sometimes. A household's residence: yes. The Air Force stationed at a base: no, not every airman was there.

- **The rule is a flag on the event type** (or the role), something like "participation passes to members". `residence` has it; `stationed` and `headquartered` don't. A researcher's own event type can opt in. It's a column on `property_terms` like `directed` and `neutral`, through [`add-catalog-migration`](../../.agents/skills/add-catalog-migration/SKILL.md).
- **Passed-through participations are derived and shown as implied,** like the spouses and parents `core/kinship` derives from marriages and births. They are never stored as if a record said them.
- **Dates.** Pass the participation to every member, and show each member's own membership dates beside it. There's no overlap test, because most dates are single `as_of` days that never prove an overlap. When both the membership and the event have closed dates, narrow to where they meet; never widen. The life bounds below still apply.

## Memberships are open-ended records (decided, 2026-11-29)

Organizations are limitless, and so are the ways people relate to them. The model doesn't try to capture them all. It's an open system the researcher extends however they want: "here's evidence this person was affiliated with this organization, at this time, in this role." The app records it and shows it as a line on the person's and the organization's pages, and that's all.

- **No inferred logic, except for households.** The household is the one organization type the app reasons about, to derive shared residence. For every other type, nothing is passed to members, rolled up or matched on.
- **No membership up the `part_of` chain.** Membership in B Company doesn't imply membership in the regiment. Record what the evidence says. `part_of` and `succeeded_by` between organizations describe the organizations, not their members.
- **Organization types and roles are open term vocabularies.** A small seed; researchers add their own. No rule keys on an organization type except `household`, so there's no type-driven role scoping to build. A picker may later order roles by what's been used with that type, but nothing restricts them.
- **A membership carries a role and dates.** `start_date`, `end_date` and `as_of`, as an event does. Anything else a record gives (a Masonic degree, a service number, a constituency) is a Property the researcher adds.
- **A change of role can be a new membership.** A private who became a sergeant can be two memberships, each with its own dates, since a record usually attests one role at one time. That's a convention for the user docs, not a rule.
- **Little UI.** Memberships appear on the Person page and the Organization page. There are no dedicated views beyond the organization's own list and detail.

### Employment is a membership (decided, 2026-11-29)

An employment is a membership in the employer, in a role (`employee`, `clerk`, `foreman`, `owner`, `partner`). The `employment` event type isn't seeded and won't be: an employment event on its own adds nothing, and a trade or skill is already the person's `occupation` Property. An event with a company as participant is a company-level event (it opened a mill, it merged), never an individual's job.

- **Drop the employment idea.** [`properties-and-terms.md`](properties-and-terms.md) "Seed an Employment event type" is withdrawn, and `employment` leaves the [`seeded-vocabulary.md`](../seeded-vocabulary.md) §3.4 horizon list when this ships.
- **Reword `occupation`.** Its description (`subjectvocab` registry and [`seeded-vocabulary.md`](../seeded-vocabulary.md) §3.2) says "a job held at a place for a span is an employment event". It becomes "a job held for a span is a membership in the employer". The Properties page copy that steers employment to an event changes with it.

### Elected office is a membership

A member of parliament is a member of the House of Commons, in the role `member`, dated for the term served. Offices within a body (Speaker, minister, mayor, reeve, churchwarden, Worshipful Master) are roles in the organization that holds them. Party is a separate membership in the party, since seat and party change independently. The constituency, if the researcher wants it, is a Property they add to the membership. An election can be recorded as an event with the person as a `candidate`. Nothing here is seeded beyond the organization types and a few roles.

## Households

A household is an `organization` with `organization_type` = `household`, the one organization type with rules attached. Membership roles cover family members, boarders and servants alike. Whether "lived together" includes the boarders is a view's choice, made by role.

- **Boundaries are the researcher's judgment.** A household is a mushy idea, and the app doesn't prescribe it. Most often it's one chapter of a family: a couple marries and sets up house, the children arrive and leave, the empty nesters downsize and that's a new household. The tools: start a household, end a membership, start a new one, and optionally link the old and new households with `succeeded_by`.
- **A household that moves stays one household.** It gets a new residence event at the new Place.
- **Living alone needs no household.** A person's own residence event covers it. A household of one is allowed, never required.
- **A household's name is a working label.** It rarely has a recorded name. "The Smith household" is the researcher's working label on the Conclusion handle ([`handle-labels.md`](handle-labels.md)), not a cited name.
- **Institutions are a later case.** A workhouse, asylum, prison, barracks, school or boarding house is an organization whose residents are members (`inmate`, `patient`, `pupil`, `resident`). Descoped for now.

## Residences

### Entry shapes (decided: all of them)

The evidence is all over the map, and so is how researchers work, so the model allows several shapes and doesn't force one.

| Shape | When the evidence looks like | Cards on the Evidence graph |
| --- | --- | --- |
| A person's own residence | a phone book, an obituary, someone living alone | person, participation, event, location, place |
| A shared residence event | a record that states several people lived somewhere together and arrived and left together | each person and participation, one event, location, place |
| A household | a census household, or the researcher's conclusion that these people were one household | each person and membership, household, participation, event, location, place |

Bridges draw as smaller cards, so every card counts. By number of people:

| People | Own residences | Household |
| --- | --- | --- |
| 1 | 5 | 7 |
| 2 | 9 | 9 |
| 3 | 13 | 11 |
| 6 | 25 | 17 |

From three people up, a household is less to build: each extra person costs two cards (the person and their membership) against four. Entry shortcuts (below) cut it further.

### Merging residences at Promote (decided)

- **One person's residences across records merge.** Three phone books listing John at 12 Mill Street are three residence events, each with an `as_of`. Promote claims them onto one canonical residence (Identity Claims), and under the S16 as-of rules two as-ofs never conflict ([`event-as-of.md`](../deployment-plan/spike-16/event-as-of.md)). The researcher concludes the span with Reconciliation Claims on `start_date` and `end_date`: a synthesized value, the three `as_of` Observations pinned as exhibit, and an `argument` ("listed at this address in three consecutive directories"). The Conclusion model already allows a synthesized concluded value ([`conclusion-layer-data-model.md`](../conclusion-layer-data-model.md) §7). What's missing is the screen for entering concluded values. This scenario is an acceptance test for that work.
- **Merging different people's residences asserts that they arrived and left together.** Merged residences have one start and one end, so different dates read as a conflict. That's right when it's true. When people come and go, use a household: each member's membership carries their own dates.
- **Connections no record states can still exist at the Conclusion layer.** A canonical Participation with no members, whose ends are Reconciliations ([`conclusion-layer-data-model.md`](../conclusion-layer-data-model.md) §7.3), records "I conclude Mary was part of this" with an argument and pins, without inventing evidence.

### Where a person lived, and with whom: one derived fact (decided)

It's computed once, held in the graph cache, and read by every view: the timeline, and the Person, event, Place and organization pages. No view groups residences itself.

- **It reads every shape:** a person's own residence events, shared residence events, and households' residences passed to their members.
- **It's a registered graph cache entry** ([`catalog-caches.md`](../catalog-caches.md)) beside `canonlinks.kinship`. It's updated by the commit's roots (a residence, Location, Place, membership or organization changes) and `DerivedFrom` the vocabulary, since the pass-to-members flag lives on a term. The PR adds its row to `catalog-caches.md` and its fill to `BenchmarkCacheSizes`, as `TestCacheDocListsEveryEntry` requires.
- **The pivot is the residence event,** which `Pattern.PivotKind` (`core/kinship/patterns.go`) already supports. It isn't a family relationship, so it's probably a reader beside kinship, not a kinship pattern. [`kinship-view.md`](kinship-view.md) lists "census households" under other patterns.
- **Wording says what the evidence says,** with each member's own dates as context: "Also in this household: Mary (as of 1990), John (as of 2015)", not "Lived with Mary". Copy goes through [`add-localized-string`](../../.agents/skills/add-localized-string/SKILL.md).

### Life bounds apply to every event (decided)

A dated birth and death cap every other event in a person's life: no one takes part in anything before they were born or after they died. It's not a residence rule.

- **Matching already has the registry.** `subject.Lifespans.person.lifespan.Starts` (birth, as subject) and `Ends` (death or burial, as subject) in [`matching-model.md`](../matching-model.md). Matching pads the window by `SlackYears` so only egregious lifespans conflict. A display or validation cap reuses the same Starts and Ends with no slack.
- **Events that may follow death are marked in the registry,** as a flag on the event type ("may follow the subject's death"): funeral, burial, probate, memorial, exhumation. Today that's implied only by funeral being absent from `Ends`.
- **Passed-through participations obey it.** A son born in 1885 never shows at a residence his household held from 1870.

### Guidance: same-source dates (decided, for user docs)

When one record gives a person's death and their residence, the residence's `end_date` is the death date, not an `as_of`: the record says the residence ended then. Likewise a birth and a residence on one record give the residence a `start_date`. This belongs in training material and user docs. Later, the composer could suggest it when a residence and a birth or death are cited from the same Source.

## Places

### `place_type` (decided)

1. **A seeded term Property `place_type` on `place`,** named to match `event_type`, `relationship_type` and `place_relationship_type`.
2. **What it's for.** It gives a place its size for roll-ups ("events in Upper Canada"), maps, search filters, the gazetteer ([`place-gazetteer-service.md`](place-gazetteer-service.md)) and matching. It no longer carries a household meaning.
3. **It's optional.** A Place with no type stays valid everywhere, as today.
4. **It's a locked binding on `place`** ([`seeded-vocabulary.md`](../seeded-vocabulary.md) §3.3), since matching and the screens read it. Add a §3.x terms table.
5. **A change of type is a new Place.** When a township becomes a city, enter a new Place and link the two with `succeeded_by`. A Place has one type for its whole period, so a `mixed` type means records disagree, never that the place changed.
6. **Matching gets a knob,** `subject.Weights.place.place_type`, through [`add-match-rule`](../../.agents/skills/add-match-rule/SKILL.md) and the knob inventory. An untyped place compares as unknown against any type.
7. **No backfill.** Install seeds it only into catalogs created after it ships ([`add-seeded-vocabulary`](../../.agents/skills/add-seeded-vocabulary/SKILL.md)). The dogfood catalog gets it from a one-off script written with the implementation.

### `address` (decided)

A seeded `address` Property on `place`: free text (`ValueTypeText`), bound and not locked, since no rule keys into it. It holds the street address or lot a record gives ("12 Mill Street", "Lot 7, Concession 3"). A census's `dwelling_number` identifies the Place, and its `family_number` the household.

## The census

**The `census` event-type term is dropped** (decided). Census-specific data came from household-level questions, such as the 1931 Canadian census asking whether the household had a radio. The household model gives each answer a subject to belong to, which a census event never did. The census is already a Source type, whose metadata holds the enumeration date, `dwelling_number` and `family_number` (`core/database/sourcevocab/registry.go`).

**What a census becomes on the Evidence graph:** the census Source; a household; each member with a membership (role from "relationship to head", `as_of` the census day); and a residence event with the household as participant, `as_of` the census day, located at the dwelling's Place. There's no census event. The census confirms the model: it numbers dwellings and families separately, so two families in one house are two households at one Place.

| A census question about | 1931 examples | Where it goes |
| --- | --- | --- |
| The household | has a radio | a Property on the household |
| The dwelling | class of house, building material, rooms | a Property on the Place |
| The household's occupancy | owned or rented, monthly rent, value of the home | a Property on the residence event |
| A person | age, birthplace, occupation, relationship to head | the person, their birth event, their membership role |

None of these are seeded now. A researcher creates them as their own Properties when a record makes one worth keeping.

**Dropping the term.** The term has no special-case code beyond its seed and localized label (`SeededEventTypeTerm.census` in `macos/App/Platform/ConclusionVocabulary.swift`, its `L10n` entry, `subjectvocab` `seedTerms`). Drop it from the seed, and from [`seeded-vocabulary.md`](../seeded-vocabulary.md) §3.4, through [`add-seeded-vocabulary`](../../.agents/skills/add-seeded-vocabulary/SKILL.md). Existing catalogs keep the term and its events. Census event fixtures in Swift tests (`PersonTimelineLifelineTests`) move to another event type.

## Entry shortcuts

Even with fewer cards than per-person residences, a household is several moves. The patterns in [`evidence-graph-structure-shortcuts.md`](evidence-graph-structure-shortcuts.md) fit:

- **Add a household:** pick the Place, the date and the members with their roles, and one action places the household, memberships, residence event, participation and location.
- **Add a member** on a household card.
- **A census household from one dialog:** the same, with the census Source's dwelling and family numbers as context.

Each needs a Claude Design brief at planning ([`add-design-brief`](../../.agents/skills/add-design-brief/SKILL.md)).

## Open questions

1. **Organization participation's shape.** Whether the participation bridge's person endpoint also accepts an organization, or organizations get their own participation bridge. Both are `connectrules` registry data.
2. **A person's residence beside their household's.** When a phone book says "John at 12 Mill Street" and the researcher has concluded John was in the Smith household living there: is John's residence evidence of the household's residence (an Identity Claim onto it), or a separate fact the derived view lines up?
3. **Memberships and lifespan.** Whether a closed membership date counts toward a person's derived lifespan, as a closed `as_of` does.
4. **The seeded `place_type` list.** country, state, province, region, county, township, city, town, village, parish, and a term for a house or farmstead (`dwelling`).
5. **Neighbouring place types in matching.** Whether town and city, or village and parish, conflict or compare as unknown.
6. **`address` cardinality, structure and matching.** One value, or *multiple* (like `toponym`) for a renumbered house or a renamed street. Plain text, or parts (number, street, lot, concession). A knob beside `subject.Weights.place.toponym`.
7. **The seeded lists.** A small starting set of organization types (household, congregation, lodge, club, regiment, company, school, legislature, party) and roles. Researchers extend both.

**Descoped** (2026-11-29, from the 2026-10-25 idea): denominations as organizations versus terms, term hierarchy (Wesleyan Methodist under Methodist), a shared organization as matching evidence, and a gazetteer-style service for organizations. They all assume the app reasons about organizations, which it won't, beyond households.

## Alternatives considered

- **A household as a logical Place** (2026-11-28, replaced 2026-11-29). A `household` term on `place_type`, flagged so everyone with a residence there is one household. It stored a group of people as a Place, bent the "one geographic feature" convention, and ended the household whenever it moved.
- **A shared residence event with dated participations.** One event whose span is the household's, with each person's participation carrying its own dates. It gives two answers to "when did John live there", so every date reader would need a rule for which wins. An undated participation would inherit the household's span, showing a child living there before they were born. Most evidence (single `as_of` days about one person) also belongs on the person, not on a household span. The household model separates the two questions instead: when the household lived there, and when John was a member.
- **A dated person-to-place link instead of residence events.** Three cards instead of five, and physical places. But it doesn't solve living together. It reverses the `person ↔ place` refusal, needs a type term that competes with events for the same facts, and requires teaching dated links to every reader built for event dates (timeline, as-of bounds, lifespan, ordering, event matching).
- **Proven date overlap at a physical place.** Group residences at a building only when their spans overlap. Most residence dates are single `as_of` days, which almost never prove an overlap, so it would rarely group anyone.
- **A census event as the household stand-in.** It works for one snapshot, but a `census` event never merges with the same people's residences, because the event types differ. A `residence` event with an `as_of`, or a household, does both.
- **Grouping at the exact Place, or at a Place with nothing `part_of` it.** Honest but useless at a town, and a town would stop counting the moment one street was entered under it.

## What it would touch

- **Seed:** `subjectvocab` types, Properties, bindings and terms; `connectrules` for the membership, `organization_relationship` and organization participation; new ref prefixes ([`seeded-vocabulary.md`](../seeded-vocabulary.md) §3.1); drop `census`; reword `occupation`.
- **Migrations:** the pass-to-members and may-follow-death term flags.
- **Go:** the derived "where and with whom" reader and its cache entry; life bounds as a shared rule; the `place_type` matching knob.
- **Swift:** a `subject_organization` mark and asset, an Organizations list and detail as a workspace place, memberships on the Person page, composer support, and the household entry shortcuts ([`add-workspace-place`](../../.agents/skills/add-workspace-place/SKILL.md), [`add-ui-component`](../../.agents/skills/add-ui-component/SKILL.md)), each behind a design brief.
- **Conclusions:** an Organization canonical entity and its reconciliation, like Place.

## Order

`place_type` and `address` can land first, since nothing depends on households. Working labels ([`handle-labels.md`](handle-labels.md)) are independent. Organizations, memberships, organization participation and the derived reader ship together, with dropping the `census` term and rewording `occupation`.
