# Organizations, households and places: later

**Status:** idea, not scheduled. These are the parts of the 2026-11-28/29 organizations and residences idea that Spike 17 left out, scoped with the user on 2026-12-01. What shipped is in [`conclusion-layer-data-model.md`](../conclusion-layer-data-model.md#9-organizations-and-households) and the Spike 17 [decisions](../deployment-plan/archive/spike-17/README.md#decisions). Several items below were decided in the original discussion. They are kept here so they aren't argued again, not because they are scheduled.

## Organization structure (parked, 2026-12-01)

- **A period.** `start_date` and `end_date` on an organization, as on a Place.
- **Part of and succeeded by.** An `organization_relationship` bridge that copies `place_relationship` and its `part_of` / `succeeded_by` terms:
  - parish → diocese → church
  - company → battalion → regiment
  - Methodist Church of Canada → United Church of Canada, 1925
  - an old household → a new one after a move or a marriage
- **No membership up the chain.** Membership in B Company doesn't imply membership in the regiment. `part_of` and `succeeded_by` describe the organizations, not their members (decided, 2026-11-29).
- **A members list on the Organization page.** Spike 17's page is a placeholder: Properties and the provenance sheet (user, 2026-12-01). A members list, the organization's events, and roles ordered by what's been used with that type come with a later enhancement.
- **Graded roles.** Roles that say how strong the link is: `affiliated` (a census says so), `baptized`, `communicant`, `student`, `soldier`. The Source decides the role, so "R.C." on a census never claims membership. Spike 17 seeds one role, `member`; a researcher adds the rest.
- **Elected office is a membership.** An MP is a `member` of the House of Commons, dated for the term. Offices within a body (Speaker, mayor, churchwarden) are roles in the organization that holds them. A party is a separate membership. The constituency is a researcher's Property on the membership.
- **Institutions.** A workhouse, asylum, prison, barracks, school or boarding house is an organization whose residents are members (`inmate`, `patient`, `pupil`, `resident`). It needs rules like a household's.

## Household entry shortcuts

A household is still several moves on the Evidence graph. The patterns in [`evidence-graph-structure-shortcuts.md`](evidence-graph-structure-shortcuts.md) fit:

- **Add a household:** pick the Place, the date and the members. One action places the household, memberships, residence event, organization participation and location.
- **Add a member** on a household card.
- **A census household from one dialog,** with the census Source's `dwelling_number` and `family_number` as context.

Each needs a Claude Design brief.

## Concluded values: entering Reconciliation Claims

The Conclusion model already allows a synthesized concluded value: a Reconciliation Claim with exhibits and an argument ([`conclusion-layer-data-model.md`](../conclusion-layer-data-model.md) §7). No screen enters one. The user confirmed on 2026-12-01 that it is not part of Spike 17's working-label editor.

Acceptance scenarios:

- **One person's residences across records.** Three phone books list John at 12 Mill Street, giving three residence events, each with an `as_of`. Promote claims them onto one residence. The researcher concludes `start_date` and `end_date`, pins the three `as_of` Observations as exhibit, and writes an argument ("listed at this address in three consecutive directories").
- **A membership's span.** Concluding a membership's start and end narrows Spike 17's membership window on its own.
- **A connection no record states.** A canonical participation with no members, whose ends are Reconciliations (§7.3).

Merging different people's residences asserts that they arrived and left together. When people come and go, use a household.

## Life bounds beyond the membership window

Spike 17 closes a membership window's open sides with the person's birth and death. The general rule was also decided (2026-11-29): a dated birth and death cap every event in a life.

- **Matching already has the registry.** `subject.Lifespans.person.lifespan.Starts` and `Ends` ([`matching-model.md`](../matching-model.md)). A display or validation cap reuses them without `SlackYears`.
- **Events that may follow death are marked in the registry,** as a flag on the event type: funeral, burial, probate, memorial, exhumation. Today that's implied only by funeral being absent from `Ends`.
- **Open questions.** Where a cap shows: a warning, or hiding a row. Whether a closed membership date counts toward a person's derived lifespan, as a closed `as_of` does.

## Guidance: same-source dates (for user docs)

When one record gives a person's death and their residence, the residence's `end_date` is the death date, not an `as_of`. Likewise a birth and a residence on one record give the residence a `start_date`. The composer could later suggest this when a residence and a birth or death are cited from the same Source.

## Places: `place_type` and `address`

These don't depend on households and could ship in an odds-and-ends spike.

### `place_type` (decided, 2026-11-28)

1. **A seeded term Property `place_type` on `place`,** named to match `event_type` and `place_relationship_type`.
2. **What it's for:** a place's size for roll-ups ("events in Upper Canada"), maps, search filters, the gazetteer ([`place-gazetteer-service.md`](place-gazetteer-service.md)) and matching.
3. **It's optional.** A Place with no type stays valid.
4. **It's a locked binding on `place`** ([`seeded-vocabulary.md`](../seeded-vocabulary.md) §3.3).
5. **A change of type is a new Place,** linked with `succeeded_by`.
6. **Matching gets a knob,** `subject.Weights.place.place_type`. An untyped place compares as unknown.
7. **New catalogs only,** with a one-off script for the dogfood project.

Open questions:

- The seeded list: country, state, province, region, county, township, city, town, village, parish, and `dwelling` for a house or farmstead.
- Whether town and city, or village and parish, conflict or compare as unknown in matching.

### `address` (decided, 2026-11-28)

A seeded `address` text Property on `place`, bound and not locked: "12 Mill Street", "Lot 7, Concession 3". A census's `dwelling_number` identifies the Place, and its `family_number` the household.

Open questions:

- One value, or multiple for a renumbered house or a renamed street.
- Plain text, or parts (number, street, lot, concession).
- A matching knob beside `toponym`.

## A census household's answers

None of these are seeded. A researcher creates them as their own Properties.

| A census question about | 1931 examples | Where it goes |
| --- | --- | --- |
| The household | has a radio | a Property on the household |
| The dwelling | class of house, building material, rooms | a Property on the Place |
| The household's occupancy | owned or rented, rent, value of the home | a Property on the residence event |
| A person | age, birthplace, occupation | the person, their birth event |

## A membership window whose start is after its end (audit L2)

From the [2026-12-07 app-wide audit](../deployment-plan/spike-20/app-audit.md), parked 2026-12-07. Spike 17 closes a membership's open sides with the person's birth and death (`membershipWindow` in `core/database/persondetail/window.go`). When the membership is recorded after the death, or before the birth, the closed window has its start after its end. The overlap tests in `timeline.go:301` and `members.go:91` call `Window.Overlaps`, which compares the two ends separately, so an organization's event that spans the whole inverted window still counts as inside it and reaches the person's Timeline.

Fix shape: `membershipWindow` reports an inverted window as empty, or both readers call `Window.Intersect` (`core/valuecompare/datewindow.go`), which already answers "empty" for one. The function's comment says contradictory life dates overlap nothing; that is the behavior to make true. Failing subtest, written against the window tests: "a membership after the death reaches nothing". Pull this in with [life bounds](#life-bounds-beyond-the-membership-window).

## Tests Spike 17 did not write (audit L16)

From the [2026-12-07 app-wide audit](../deployment-plan/spike-20/app-audit.md), parked 2026-12-07. No Go test drives `CreateCitedBridge` through a Membership or an Organization participation, or through the refusals those bridges have (a membership between two persons, a participation from a person). The bridges are covered where they are read (`TestLoadCoversEveryConnectRule`, `TestOrganizationsPromote`), not where the composer writes them. Add rows to the cited-bridge handler tests when that handler is next changed. The missing timing budgets are in [`performance-tests.md`](performance-tests.md).

## A name alone auto-selects an organization (audit M1)

From the [2026-12-07 app-wide audit](../deployment-plan/spike-20/app-audit.md), left as it is by the user on 2026-12-07 ("leave it for now"). On the Promote page, an organization card whose cited name matches an organization already in the project gets that organization auto-selected as its target, with no member in common. The name agrees at 3, over the accept bar of 2 (`core/matchregistry/subject.go:27`; S17-07's AC-1.5). A card for "St Mary's Church" in Bristol gets the project's "St Mary's Church" in Leeds, and Done joins the two unless the researcher changes the row.

A person and a place are auto-selected on a name alone too, but a person's dates and a place's parent can contradict the name. An organization has only its type. A membership is a link an organization has many of, so members that differ say nothing ([edge comparisons](../promote-graph-alignment.md)). A household is not affected: its name is a research label, which Promote does not compare, so it is auto-selected only through shared members.

Two changes were weighed:

- **A name alone is only a suggestion.** The name agrees below the accept bar, and the organization is auto-selected when something else agrees, such as one shared member (1.375). The audit's recommendation. It costs one pick each time an organization recurs with no member in common.
- **Members can veto.** A membership whose person is matched to someone outside the other organization counts against the pair. Wrong for a regiment or an employer, whose records list different people.

Reopen this if dogfood joins two organizations of one name by mistake. The rows that hold today's numbers are AC-1.5 to AC-1.7 in `TestOrganizationsPromote`.

## Refused

- **A "passes to members" flag on event types** (2026-12-01). Spike 17's membership window filters an organization's events for every type.
- **Census household roles** (head, wife, son, boarder, lodger) as seeded membership roles (2026-12-01). Households have no official roles; family roles are kinship.
- **Descoped 2026-11-29:**
  - denominations as organizations versus terms
  - term hierarchy
  - a shared organization as matching evidence
  - a gazetteer for organizations

## Alternatives considered (2026-11-28/29)

- **A household as a logical Place.** It stored a group of people as a Place and ended the household whenever it moved.
- **A shared residence event with dated participations.** It gave two answers to "when did John live there".
- **A dated person-to-place link instead of residence events.** It reversed the `person ↔ place` refusal and needed every date reader taught a new shape.
- **A census event as the household stand-in.** It never merges with the same people's residences.
