package persondetail

import (
	"bytes"

	"github.com/Jake-Robins-Studios/provenencia/core/database"
	"github.com/Jake-Robins-Studios/provenencia/core/database/conclusionsummaries"
	"github.com/Jake-Robins-Studios/provenencia/core/database/graphcache"
	"github.com/Jake-Robins-Studios/provenencia/core/hops"
	"github.com/Jake-Robins-Studios/provenencia/core/valuecompare"
)

// orgMember is one membership of another person in an organization: the person,
// their role in it (nil when it has none) and the days it reaches for them
// (membershipWindow, the one window function).
type orgMember struct {
	ID     []byte
	Role   *conclusionsummaries.Term
	Window valuecompare.Window
}

// orgMembers reads the canonical memberships of one organization, other than
// those of the person whose Timeline it is (self), one per association (two
// roles are two memberships). It loads the memberships and persons in one read
// each and the members' summaries once, so its queries grow with sqlbatch.Size
// batches, never with members. A membership whose person has no summary
// (merged or dropped mid-read) is skipped.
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
	for _, l := range links {
		person, ok := summaries[string(l.Neighbor)]
		if !ok || bytes.Equal(l.Neighbor, self) {
			continue
		}
		a, _ := in.Cached(l.Association)
		dating, err := conclusionsummaries.HandleDating(c, a)
		if err != nil {
			return nil, err
		}
		m := orgMember{ID: l.Neighbor, Window: membershipWindow(dating, person)}
		if len(l.TermID) > 0 {
			if t, ok := label(l.TermID, l.TermKey); ok {
				m.Role = &t
			}
		}
		out = append(out, m)
	}
	return out, nil
}

// addMember files a member's membership on an event's participants: a person
// already there gains the role if it is new to them, else is added with it.
func addMember(ps []conclusionsummaries.EventParticipant, m orgMember) []conclusionsummaries.EventParticipant {
	for i := range ps {
		if !bytes.Equal(ps[i].ID, m.ID) {
			continue
		}
		if m.Role != nil {
			for _, r := range ps[i].Roles {
				if bytes.Equal(r.ID, m.Role.ID) {
					return ps
				}
			}
			ps[i].Roles = append(ps[i].Roles, *m.Role)
		}
		return ps
	}
	p := conclusionsummaries.EventParticipant{ID: m.ID}
	if m.Role != nil {
		p.Roles = []conclusionsummaries.Term{*m.Role}
	}
	return append(ps, p)
}
