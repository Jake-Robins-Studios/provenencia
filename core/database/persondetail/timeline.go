package persondetail

import (
	"bytes"

	"github.com/Jake-Robins-Studios/provenencia/core/database"
	"github.com/Jake-Robins-Studios/provenencia/core/database/canonicalentities"
	"github.com/Jake-Robins-Studios/provenencia/core/database/conclusionsummaries"
	"github.com/Jake-Robins-Studios/provenencia/core/database/graphcache"
	"github.com/Jake-Robins-Studios/provenencia/core/hops"
	"github.com/Jake-Robins-Studios/provenencia/core/valuecompare"
	"github.com/Jake-Robins-Studios/provenencia/core/vocabkey"
)

// PersonEvent is one event a person took part in directly or an organization
// of theirs did: the person's roles on it (none on a row only an organization
// reached), the other canonical participants (most important role first), and its
// span on the line of years, nil when it is undated, and the person's age on
// it, nil when no age can be told. Via is the person's organizations the row
// was reached through, in Affiliations order; it is empty on a row no
// organization reached.
type PersonEvent struct {
	Event        []byte
	Roles        []conclusionsummaries.Term
	Participants []conclusionsummaries.EventParticipant
	Span         *conclusionsummaries.TimelineSpan
	Age          *conclusionsummaries.AgeRange
	Via          [][]byte
}

// Timeline is the Timeline section's read: the person's events in the
// Timeline's order (date order, then lifelineTypes.order's moves) and where the
// birth and death markers go.
type Timeline struct {
	Events       []PersonEvent
	Birth, Death LifeMarker
}

// PersonEvents is the Timeline section's read: every canonical event the
// person took part in, in any role, and every canonical event of an
// organization they were a member of while it took part (membershipWindow, an
// undated event always passing), in the Timeline's order (event date order,
// then lifelineTypes.order's moves), each with its span on
// the line of years, the birth and death markers (the header's birth and death
// when they are among the events, else placed after or before a dated event), and the
// summary of every event and participant it names. An unknown or merged handle, or one
// that is no Person, is conclusiondetails.ErrNotFound.
//
// An event the person took part in keeps their roles; when an organization's
// membership window reaches it, it also gains Via and the members as below. A
// row the person did not take part in has no roles. Via lists each organization
// whose membership window passes, once, in Affiliations order. Besides the
// event's own other participants a row lists, last, the other members of
// those organizations whose type lists its members (a household) and whose
// membership window overlaps the event, each once, with the membership's role.
//
// It records on in the person, its participation links, every event they reach
// and every other participant on the event rows, whether or not it shows them,
// and the memberships, organizations, their participations and events: a
// provisional event or participant turning canonical must reach the read.
func PersonEvents(c *database.Catalog, entityID []byte, in *graphcache.PageInputs) (Timeline, conclusionsummaries.Summaries, error) {
	none := conclusionsummaries.Summaries{}
	if _, err := personNode(c, entityID, in); err != nil {
		return Timeline{}, none, err
	}
	g := c.Graph()
	v, err := g.Vocabulary()
	if err != nil {
		return Timeline{}, none, err
	}
	types := v.TypeIDsByKey()
	personType, eventType := types[vocabkey.Person], types[vocabkey.Event]
	label, err := conclusionsummaries.TermLabeler(c)
	if err != nil {
		return Timeline{}, none, err
	}
	// The window needs the person's birth and death before the events are read.
	meRows, err := conclusionsummaries.PersonsByIDs(c, [][]byte{entityID})
	if err != nil {
		return Timeline{}, none, err
	}
	var me conclusionsummaries.PersonSummary
	haveMe := len(meRows) > 0
	if haveMe {
		me = meRows[0]
	}
	links, err := in.Follow(entityID, hops.EventsOfParticipant)
	if err != nil {
		return Timeline{}, none, err
	}
	ids := make([][]byte, len(links))
	for i, l := range links {
		ids[i] = l.Neighbor
	}
	eventIDs := database.UniqueBlobIDs(ids)
	if err := in.Nodes(eventIDs); err != nil {
		return Timeline{}, none, err
	}
	own := make(map[string]bool, len(eventIDs))
	var events [][]byte
	for _, id := range eventIDs {
		own[string(id)] = true
		if e, _ := in.Cached(id); e.Canonical(eventType) {
			events = append(events, id)
		}
	}
	affiliations, err := Affiliations(c, entityID, in)
	if err != nil {
		return Timeline{}, none, err
	}
	orgs := byOrganization(affiliations)
	viaIDs, via, viaMembers, viaRows, err := orgEvents(c, in, orgs, own, entityID, me, label, types)
	if err != nil {
		return Timeline{}, none, err
	}
	events = append(events, viaIDs...)
	eventRows, err := conclusionsummaries.EventsByIDs(c, events)
	if err != nil {
		return Timeline{}, none, err
	}
	// The other participants come from the event rows, read in one load.
	var others [][]byte
	for _, h := range eventRows {
		for _, p := range h.Participants {
			if !bytes.Equal(p.ID, entityID) {
				others = append(others, p.ID)
			}
		}
	}
	if err := in.Nodes(others); err != nil {
		return Timeline{}, none, err
	}
	canonicalPerson := func(id []byte) bool {
		p, _ := in.Cached(id)
		return p.Canonical(personType)
	}
	// Roles are labelled on copies: the stored row's slices stay as composed.
	labelled := func(roles []conclusionsummaries.Term) []conclusionsummaries.Term {
		var out []conclusionsummaries.Term
		for _, r := range roles {
			if t, ok := label(r.ID, r.Key); ok {
				out = append(out, t)
			}
		}
		return out
	}
	rows := make([]PersonEvent, 0, len(eventRows))
	var people [][]byte
	// A via row's members who took part directly are already listed with their own roles.
	members := map[string][]conclusionsummaries.EventParticipant{}
	memberIDs := map[string]bool{}
	for _, h := range eventRows {
		row := PersonEvent{Event: h.Entity.ID, Via: via[string(h.Entity.ID)]}
		for _, p := range h.Participants {
			if bytes.Equal(p.ID, entityID) {
				row.Roles = labelled(p.Roles)
				continue
			}
			if !canonicalPerson(p.ID) {
				continue
			}
			people = append(people, p.ID)
			row.Participants = append(row.Participants, conclusionsummaries.EventParticipant{ID: p.ID, Roles: labelled(p.Roles)})
		}
		direct := make(map[string]bool, len(row.Participants))
		for _, p := range row.Participants {
			direct[string(p.ID)] = true
		}
		for _, m := range viaMembers[string(row.Event)] {
			if !direct[string(m.ID)] {
				memberIDs[string(m.ID)] = true
				members[string(row.Event)] = append(members[string(row.Event)], m)
			}
		}
		rows = append(rows, row)
	}
	personRows, err := conclusionsummaries.PersonsByIDs(c, people)
	if err != nil {
		return Timeline{}, none, err
	}
	// The members' summaries are the ones orgMembers read; a member who is also a
	// direct participant of another row is already in personRows. The joined rows
	// are put back in Persons-list order, which index ranks participants by.
	read := make(map[string]bool, len(personRows))
	for _, p := range personRows {
		read[string(p.Entity.ID)] = true
	}
	personRows = personRows[:len(personRows):len(personRows)]
	for _, p := range viaRows {
		if !read[string(p.Entity.ID)] && memberIDs[string(p.Entity.ID)] {
			read[string(p.Entity.ID)] = true
			personRows = append(personRows, p)
		}
	}
	if err := conclusionsummaries.SortByPersonsList(c, personRows); err != nil {
		return Timeline{}, none, err
	}
	index := make(map[string]int, len(personRows))
	for i, p := range personRows {
		index[string(p.Entity.ID)] = i
	}
	orgRows := viaOrganizations(orgs, via)
	summaries := conclusionsummaries.NewSummaries(
		conclusionsummaries.RowsOf(append(personRows[:len(personRows):len(personRows)], meRows...)),
		conclusionsummaries.RowsOf(eventRows), conclusionsummaries.RowsOf(orgRows))

	rows = dropUnreadEvents(rows, summaries)
	placedBirth, hasBirth := conclusionsummaries.PlaceBirth(me.Birth.Date)
	days := map[string]valuecompare.Window{}
	for i := range rows {
		h, _ := summaries.Event(rows[i].Event)
		placing := conclusionsummaries.EventSpanAndAge(h, placedBirth, hasBirth)
		if placing.Dated {
			rows[i].Span = &placing.Span
			days[string(rows[i].Event)] = placing.Days
		}
		if placing.Aged {
			rows[i].Age = &placing.Age
		}
	}
	// Direct participants first, then the members, each in the row's participant order.
	for i := range rows {
		sortParticipants(rows[i].Participants, index)
		m := members[string(rows[i].Event)]
		sortParticipants(m, index)
		rows[i].Participants = append(rows[i].Participants, m...)
	}

	var birth, death []byte
	if haveMe {
		birth, death = recorded(rows, me.Birth.Event), recorded(rows, me.Death.Event)
	}
	typeOf := func(event []byte) vocabkey.EventType {
		if h, ok := summaries.Event(event); ok {
			return vocabkey.EventType(h.Type.Term.ProductKey())
		}
		return ""
	}
	daysOf := func(id []byte) (valuecompare.Window, bool) { w, ok := days[string(id)]; return w, ok }
	return lifeline.timeline(rows, typeOf, daysOf, birth, death), summaries, nil
}

// orgEvents reads the events the person's organizations took part in that the
// person's membership windows reach. For each organization in rows' order it
// follows the canonical participations (canonicalLinks) and keeps an event that is undated or overlaps any window of the person's
// memberships in that organization (an event is read at its widest), one the
// person took part in themselves (own) included. It returns the passing event
// ids in first-seen order, own events left out (they are already read); for
// each passing event, own or not, the organizations it passed through, once
// each, in rows' order, and the other members of those organizations whose type
// lists its members (organizationRule.ListsMembers) and whose membership window
// overlaps the event (or any, for an undated event), as participants with the
// membership's role (orgMembers); and those members' summaries, once each. A candidate is read from its node, not composed.
func orgEvents(c *database.Catalog, in *graphcache.PageInputs, rows []AffiliationRow, own map[string]bool, self []byte, me conclusionsummaries.PersonSummary,
	label func(id []byte, key string) (conclusionsummaries.Term, bool), types map[string][]byte) ([][]byte, map[string][][]byte, map[string][]conclusionsummaries.EventParticipant, []conclusionsummaries.PersonSummary, error) {
	participationType, eventType := types[vocabkey.BridgeOrganizationParticipation], types[vocabkey.Event]
	membershipType, personType := types[vocabkey.BridgeOrganizationMembership], types[vocabkey.Person]
	windows := make(map[string][]valuecompare.Window, len(rows))
	for _, r := range rows {
		id := string(r.Organization.Entity.ID)
		for _, m := range r.Memberships {
			windows[id] = append(windows[id], membershipWindow(m.Dating, me))
		}
	}
	units := aboutUnits()
	type placed struct {
		w  valuecompare.Window
		ok bool
	}
	days := map[string]placed{}
	var ids [][]byte
	via := map[string][][]byte{}
	people := map[string][]conclusionsummaries.EventParticipant{}
	membersOf := map[string][]orgMember{}
	// Where each member sits in an event's participants, for the merge across organizations.
	at := map[string]map[string]int{}
	var members []conclusionsummaries.PersonSummary
	listed := map[string]bool{}
	for _, r := range rows {
		org := r.Organization.Entity.ID
		links, err := canonicalLinks(in, org, hops.EventsOfOrganization, participationType, eventType)
		if err != nil {
			return nil, nil, nil, nil, err
		}
		for _, l := range links {
			d, seen := days[string(l.Neighbor)]
			if !seen {
				n, _ := in.Cached(l.Neighbor)
				dating, err := conclusionsummaries.HandleDating(c, n, vocabkey.Event)
				if err != nil {
					return nil, nil, nil, nil, err
				}
				d.w, d.ok = conclusionsummaries.DatingWindow(dating, units)
				days[string(l.Neighbor)] = d
			}
			passes := !d.ok
			for _, w := range windows[string(org)] {
				if passes {
					break
				}
				passes = w.Overlaps(d.w)
			}
			if !passes {
				continue
			}
			if len(via[string(l.Neighbor)]) == 0 && !own[string(l.Neighbor)] {
				ids = append(ids, l.Neighbor)
			}
			if got := via[string(l.Neighbor)]; len(got) == 0 || !bytes.Equal(got[len(got)-1], org) {
				via[string(l.Neighbor)] = append(got, org)
				if !orgTypes.rule(r.Organization).ListsMembers() {
					continue
				}
				// The organization's other members whose window reaches the event, as its participants.
				if _, read := membersOf[string(org)]; !read {
					ms, err := orgMembers(c, in, org, self, membershipType, personType, label)
					if err != nil {
						return nil, nil, nil, nil, err
					}
					membersOf[string(org)] = ms
					for _, m := range ms {
						if !listed[string(m.Person.Entity.ID)] {
							listed[string(m.Person.Entity.ID)] = true
							members = append(members, m.Person)
						}
					}
				}
				if at[string(l.Neighbor)] == nil {
					at[string(l.Neighbor)] = map[string]int{}
				}
				for _, m := range membersOf[string(org)] {
					people[string(l.Neighbor)] = addMember(people[string(l.Neighbor)], at[string(l.Neighbor)], m, d.w, d.ok)
				}
			}
		}
	}
	return ids, via, people, members, nil
}

// viaOrganizations is the organization summary of every organization a via row
// names, once each.
func viaOrganizations(rows []AffiliationRow, via map[string][][]byte) []conclusionsummaries.OrganizationSummary {
	named := map[string]bool{}
	for _, orgs := range via {
		for _, o := range orgs {
			named[string(o)] = true
		}
	}
	var out []conclusionsummaries.OrganizationSummary
	for _, r := range rows {
		if id := string(r.Organization.Entity.ID); named[id] {
			out = append(out, r.Organization)
		}
	}
	return out
}

// recorded is the id of pick when it is one of the timeline's rows, else nil:
// the header can name an event the timeline drops.
func recorded(rows []PersonEvent, pick *canonicalentities.Entity) []byte {
	if pick == nil {
		return nil
	}
	for _, r := range rows {
		if bytes.Equal(r.Event, pick.ID) {
			return r.Event
		}
	}
	return nil
}

// dropUnreadEvents drops each event whose summary was not read and each
// participant whose summary was not read (a node dropped mid-read: the next
// read is right, as dropUnread does). An event whose participants are all
// dropped stays. It neither orders nor sets Span or Age.
func dropUnreadEvents(events []PersonEvent, summaries conclusionsummaries.Summaries) []PersonEvent {
	var out []PersonEvent
	for _, e := range events {
		if _, ok := summaries.Event(e.Event); !ok {
			continue
		}
		var kept []conclusionsummaries.EventParticipant
		for _, p := range e.Participants {
			if _, ok := summaries.Person(p.ID); ok {
				kept = append(kept, p)
			}
		}
		e.Participants = kept
		out = append(out, e)
	}
	return out
}
