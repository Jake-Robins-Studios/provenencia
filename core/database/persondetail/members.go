package persondetail

import (
	"bytes"
	"slices"

	"github.com/Jake-Robins-Studios/provenencia/core/database"
	"github.com/Jake-Robins-Studios/provenencia/core/database/conclusionsummaries"
	"github.com/Jake-Robins-Studios/provenencia/core/database/graphcache"
	"github.com/Jake-Robins-Studios/provenencia/core/hops"
	"github.com/Jake-Robins-Studios/provenencia/core/valuecompare"
	"github.com/Jake-Robins-Studios/provenencia/core/vocabkey"
)

// membership is one of a person's memberships in an organization: their role in
// it (nil when it has none) and the days it reaches for them (membershipWindow,
// the one window function).
type membership struct {
	Role   *conclusionsummaries.Term
	Window valuecompare.Window
}

// orgMember is another person's memberships in one organization, with the
// person's summary as orgMembers read it.
type orgMember struct {
	Person      conclusionsummaries.PersonSummary
	Memberships []membership
}

// orgMembers reads the canonical memberships of one organization, other than
// those of the person whose Timeline it is (self), one entry per person with a
// membership for each association (two roles are two memberships). It loads the
// memberships and persons in one read each and the members' summaries once, so
// its queries grow with sqlbatch.Size batches, never with members. A membership
// whose person has no summary (merged or dropped mid-read) is skipped.
func orgMembers(c *database.Catalog, in *graphcache.PageInputs, org, self, membershipType, personType []byte,
	label func(id []byte, key string) (conclusionsummaries.Term, bool)) ([]orgMember, error) {
	links, err := canonicalLinks(in, org, hops.MembersOfOrganization, membershipType, personType)
	if err != nil {
		return nil, err
	}
	var ids [][]byte
	for _, l := range links {
		if !bytes.Equal(l.Neighbor, self) {
			ids = append(ids, l.Neighbor)
		}
	}
	rows, err := conclusionsummaries.PersonsByIDs(c, database.UniqueBlobIDs(ids))
	if err != nil {
		return nil, err
	}
	summaries := make(map[string]conclusionsummaries.PersonSummary, len(rows))
	for _, r := range rows {
		summaries[string(r.Entity.ID)] = r
	}
	var out []orgMember
	at := map[string]int{}
	for _, l := range links {
		person, ok := summaries[string(l.Neighbor)]
		if !ok || bytes.Equal(l.Neighbor, self) {
			continue
		}
		a, _ := in.Cached(l.Association)
		dating, err := conclusionsummaries.HandleDating(c, a, vocabkey.BridgeOrganizationMembership)
		if err != nil {
			return nil, err
		}
		m := membership{Window: membershipWindow(dating, person)}
		if len(l.TermID) > 0 {
			if t, ok := label(l.TermID, l.TermKey); ok {
				m.Role = &t
			}
		}
		i, seen := at[string(l.Neighbor)]
		if !seen {
			i = len(out)
			at[string(l.Neighbor)] = i
			out = append(out, orgMember{Person: person})
		}
		out[i].Memberships = append(out[i].Memberships, m)
	}
	return out, nil
}

// addMember files a member on an event's participants for the memberships that
// reach the event (every one when the event is undated): a person already there
// (pos maps person id to position in ps) gains each role that is new to them,
// else is added with them.
func addMember(ps []conclusionsummaries.EventParticipant, pos map[string]int, m orgMember, event valuecompare.Window, dated bool) []conclusionsummaries.EventParticipant {
	id := m.Person.Entity.ID
	for _, ms := range m.Memberships {
		if dated && !ms.Window.Overlaps(event) {
			continue
		}
		i, there := pos[string(id)]
		if !there {
			i = len(ps)
			pos[string(id)] = i
			ps = append(ps, conclusionsummaries.EventParticipant{ID: id})
		}
		if ms.Role != nil && !slices.ContainsFunc(ps[i].Roles, func(r conclusionsummaries.Term) bool { return bytes.Equal(r.ID, ms.Role.ID) }) {
			ps[i].Roles = append(ps[i].Roles, *ms.Role)
		}
	}
	return ps
}
