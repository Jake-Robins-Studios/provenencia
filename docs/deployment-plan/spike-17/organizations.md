# Organizations and households

**Status:** design for Spike 17. PR order is in the [map](deployment-plan.md). This file was `docs/ideas/organizations-and-residences.md`, rewritten as the spike's design after the scoping talk with the user on 2026-12-01. What the spike leaves out went back to [`ideas/organizations-later.md`](../../ideas/organizations-later.md). Working labels have their own doc: [`working-labels.md`](working-labels.md).

## The problem

Many records name a body a person belonged to, served or passed through: a regiment, an employer, a congregation, a lodge, a school, a household. Today that body can only be a `remark`, a researcher text Property or a term. None of these gives it a record of its own, and nothing can say that two records mean the same body or list what the body took part in.

Households are the case that matters most. A census lists people living together. The app has no subject for "the people under this roof", so it can't say who lived with whom.

## The model in brief

- **An organization is a fourth primary Subject type,** beside `person`, `event` and `place`. It is promoted, listed, searched and opened like the other three.
- **A person belongs to an organization through a membership,** a bridge with a role and dates. Employment, military service, a congregation and a household all use it.
- **An organization takes part in an event through organization participation,** a bridge of its own with no Properties.
- **Organizations reach places only through events,** as people do. A household at a house is a `residence` event with the household as participant. No organization-to-place bridge exists; `connectrules` refuses the pair.
- **A household is an organization of type `household`.** Its members are the people living under one roof. It is not a family; family is kinship.
- **Events reach a member's Timeline through a membership window.** The household residence is the case this is built for. Everything else gets the same simple rule and nothing more.

## Data model

### The organization

| Property | Value type | Notes |
| --- | --- | --- |
| `organization_name` | text, multiple | Locked. A name as a record gives it. `name` is a personal NameValue and does not fit. Like `toponym` on a place. |
| `organization_type` | term | Locked, since the household rule reads it. Seeded: `military`, `household`, `company`, `government`, `religious`, `club` (club or society), `school`, `medical`, `charity` (charity or nonprofit). Researchers add their own. Labels: Military, Household, Company, Government, Religious, Club or society, School (user, 2026-12-02), Medical, Charity or nonprofit (user, 2026-12-03). |

There is no period (`start_date`, `end_date`), no `part_of` and no `succeeded_by`. An organization exists, and people are members of it. Structure is in [`organizations-later.md`](../../ideas/organizations-later.md).

### Membership: person to organization

- **Endpoints:** `person` and a new `organization` endpoint property.
- **`membership_role`:** a term property of its own, so its terms don't mix with participation's `role` terms. The seed is `member` alone (user, 2026-12-02). Researchers add their own.
  - **No census household roles.** Head, wife, son, boarder and lodger aren't seeded. A household member is a `member`; who is whose wife or son is kinship (user, 2026-12-01).
- **Dates:** `date`, `start_date`, `end_date` and `as_of`, the event's four date Properties, bound and locked. `place_relationship` already binds dates on a bridge.
- **The role is part of the association key.** `membership_role` is a non-`role` disambiguation, so `connectrules` filing keeps it on the key (`core/connectrules/filing.go`).
  - A private who became a sergeant is two memberships, one per role.
  - Two records of the same role in the same organization merge at Promote, and their dates reconcile.
  - The UI may smooth a run of roles into one line later.

### Organization participation: organization to event

Endpoints `organization` and `event`, with no Properties and no disambiguation. It is not the person `participation` bridge with a second endpoint kind. The two are told apart in the data and in the copy.

### Names in code

The bare word "membership" already means a Subject's place in a Conclusion handle (Identity Claims; `identityclaims/membership.go`; `SubjectMembership` on the wire). The bridge types are therefore keyed `organization_membership` and `organization_participation`. Their labels are "Membership" and "Organization participation". On the Person page the memberships are "Affiliations", a block on Vitals with one row per organization; household memberships show in a "Households" block beside it (S17-21).

## The membership window

The Timeline is event-focused: it lists events relevant to the person. Today those are events the person takes part in directly. Spike 17 adds the events an organization they belonged to took part in.

The dates in real records are thin. An obituary says "John joined the Air Force after college and served overseas". The rule is a first-order guess that leans toward showing an event. A researcher narrows it later with Reconciliation Claims on the membership's dates.

**A membership's window** is the membership's dating, `valuecompare.DatingOf` unchanged ([`structured-date-model.md`](../../structured-date-model.md)). A side the dating leaves open is closed by the person's life:

| Side | From |
| --- | --- |
| Low | the membership's dating, else the person's birth, else open |
| High | the membership's dating, else the person's death, else open |

The life dates follow the existing rule: a birth or a death is dated by its kept `date`, else its `start_date`, never an as-of.

**An organization's event reaches a member's Timeline when:**

1. the organization takes part in the event through organization participation,
2. the person is a member of that organization,
3. and the event's dating overlaps the window, reading each date at its widest. An undated event always passes; it goes to the Timeline's undated group (the easiest behavior; user, 2026-12-01).

**It shows once.** If the person also takes part in the event directly, it is one row: their own roles, with the organization's "via" mark and its members when a membership window reaches it. Several memberships in one organization pass the event if any window passes. A row reached through an organization is marked with the organization ("via Royal Air Force"). It is derived when the page is read and never stored as if a record said it.

**Examples:**

- John, born 1895, died 1970, a member of the Air Force with no dates. His window is 1895–1970, so WWI, WWII and Korea show. An Air Force event in 1990 doesn't.
- The same membership with `start_date` 1917 and `end_date` 1919: only WWI.
- A household's residences as of 1901 and 1911, and a child born in 1905 who is a member as of 1911. The 1911 residence shows. The 1901 residence is before the child's birth, so it doesn't.

**What it replaces.** The earlier idea had a "passes to members" flag on event types, and no overlap test. Both are refused: the window does the filtering, for every organization type.

## Households

A household is the one organization type with a rule of its own: the Person page says who else lived in it.

**How the exception is built.**
- Every organization type gets the simple rule: membership rows, the window and the Timeline, with no type named anywhere in them.
- Behavior that belongs to a type is an entry in one registry keyed by the `organization_type` term, like `lifelineTypes` for event types. `household` is the only entry and has two capabilities: its own block on the Person page's Vitals, beside Affiliations, and co-members (user, 2026-12-06). Any other type, including one a researcher adds, gets the default: its rows under Affiliations.
- The engine sends the capability's result as optional data on the row, and Swift draws it when present. No view checks for `household`.
- A later exception, say institutions, is another entry, not another branch.

- **"Also in this household".** On the Person page, the household line lists the other members whose windows overlap this person's, each with their own membership dates. The wording says what the evidence says: "Also in this household: Mary (as of 1901), John (as of 1911)", not "Lived with Mary". The engine computes it; Swift only shows it.
- **Boundaries are the researcher's call.** Start a household, end a membership, start another. A household that moves stays one household and gets a new residence event.
- **Living alone needs no household.** A person's own residence event covers it.
- **A person's own residence stays their own.** A phone book's "John at 12 Mill Street" isn't evidence of the household's residence. Promote doesn't claim one onto the other; the Timeline lists both.
- **Its name is a working label.** "The Smith household" is the Conclusion handle's label ([`working-labels.md`](working-labels.md)), never a cited `organization_name`.

### Entry shapes

All three stay valid. The household is the least work from three people up.

| Shape | When the evidence looks like | Cards on the Evidence graph |
| --- | --- | --- |
| A person's own residence | a phone book, an obituary, someone living alone | person, participation, event, location, place |
| A shared residence event | a record that several people arrived and left together | each person and participation, one event, location, place |
| A household | a census household, or the researcher's conclusion | each person and membership, household, organization participation, event, location, place |

**The census.** A census household is a household, a membership per person (`as_of` the census day), and a `residence` event with the household as participant, at the dwelling's Place. There's no census event, so the `census` event-type term is dropped from the seed. Existing catalogs keep the term and its events.

## Promote

Organizations promote like places: Identity Claims onto a new or existing handle, and the bridges file onto association handles. Merging two records of one household is an ordinary Promote. Matching needs a small entry for organizations in `matchregistry`: the name and the type. Anything finer waits for real data. An unnamed household merges through its members: two shared members place it, one only offers it, and a type conflict stops it (user, 2026-12-03).

## Vocabulary changes that ride along

- **The `census` event type is dropped** from the seed and from [`seeded-vocabulary.md`](../../seeded-vocabulary.md) §3.4. Census fixtures in Swift tests move to another event type.
- **`occupation` is reworded.** "A job held at a place for a span is an employment event" becomes "a job held for a span is a membership in the employer". The registry and §3.2 change, and so does any Properties copy that steers employment to an event.
- **Seeds reach new catalogs only.** Each seed change ships a one-off script for the dogfood project (standing rule, user, 2026-12-01).

## What stays later

These are in [`organizations-later.md`](../../ideas/organizations-later.md):

- the organization's period, `part_of` and `succeeded_by`
- `place_type` and `address`
- household entry shortcuts
- institutions
- the "may follow death" flag and life bounds outside the window
- the screen for entering Reconciliation Claims
- a members list on the Organization page
