package persondetail

import (
	"sort"

	"github.com/Jake-Robins-Studios/provenencia/core/database"
	"github.com/Jake-Robins-Studios/provenencia/core/database/canonicalentities"
	"github.com/Jake-Robins-Studios/provenencia/core/database/conclusionsummaries"
	"github.com/Jake-Robins-Studios/provenencia/core/database/graphcache"
	"github.com/Jake-Robins-Studios/provenencia/core/hops"
	"github.com/Jake-Robins-Studios/provenencia/core/valuecompare"
	"github.com/Jake-Robins-Studios/provenencia/core/vocabkey"
)

// Affiliation is one membership of a person: the membership's association
// handle, the organization it joins, the person's role in it (nil when it has
// none) and its dating (the zero Dating when it is undated).
type Affiliation struct {
	Association  canonicalentities.Entity
	Organization conclusionsummaries.OrganizationSummary
	Role         *conclusionsummaries.Term
	Dating       valuecompare.Dating
}

// Affiliations is the one walk of a person's memberships: every membership
// whose association and organization are canonical, one row per association
// (two roles in one organization are two memberships), in date order: earliest
// dating first, undated last, and rows with the same dating in the Organizations
// list's title order, then by association ref.
//
// The role is the link's disambiguation term, labelled as an event role is; a
// term the vocabulary lacks leaves the role nil and the row stays. A row whose
// organization summary was not read is dropped (a node dropped mid-read: the
// next read is right). A membership onto a merged organization has no row: the
// graph loads no link to a merged handle, so it shows once the merge has
// re-filed it onto the survivor.
//
// It records on in the person, its membership links, every association and
// every organization, whether or not it shows them: a provisional end turning
// canonical must reach the read. A nil catalog or graph reads as no rows.
func Affiliations(c *database.Catalog, entityID []byte, in *graphcache.PageInputs) ([]Affiliation, error) {
	if c == nil || c.Graph() == nil {
		return nil, nil
	}
	if _, err := personNode(c, entityID, in); err != nil {
		return nil, err
	}
	g := c.Graph()
	v, err := g.Vocabulary()
	if err != nil {
		return nil, err
	}
	types := v.TypeIDsByKey()
	membershipType, organizationType := types[vocabkey.BridgeOrganizationMembership], types[vocabkey.Organization]
	label, err := conclusionsummaries.TermLabeler(c)
	if err != nil {
		return nil, err
	}
	links, err := in.Follow(entityID, hops.OrganizationsOfMember)
	if err != nil {
		return nil, err
	}
	ids := make([][]byte, 0, 2*len(links))
	for _, l := range links {
		ids = append(ids, l.Association, l.Neighbor)
	}
	if err := in.Nodes(database.UniqueBlobIDs(ids)); err != nil {
		return nil, err
	}
	var kept []graphcache.Link
	var orgIDs [][]byte
	for _, l := range links {
		a, _ := in.Cached(l.Association)
		o, _ := in.Cached(l.Neighbor)
		if a == nil || o == nil || !a.Canonical(membershipType) || !o.Canonical(organizationType) {
			continue
		}
		kept = append(kept, l)
		orgIDs = append(orgIDs, l.Neighbor)
	}
	orgs, err := conclusionsummaries.OrganizationsByIDs(c, database.UniqueBlobIDs(orgIDs))
	if err != nil {
		return nil, err
	}
	// Rows lie in the Organizations list's order, then by association ref;
	// the stable date sort then keeps that order among equal datings.
	byOrg := make(map[string][]graphcache.Link, len(orgs))
	for _, l := range kept {
		byOrg[string(l.Neighbor)] = append(byOrg[string(l.Neighbor)], l)
	}
	var rows []Affiliation
	for _, org := range orgs {
		own := byOrg[string(org.Entity.ID)]
		sort.SliceStable(own, func(i, j int) bool { return own[i].AssociationRef < own[j].AssociationRef })
		for _, l := range own {
			a, _ := in.Cached(l.Association)
			dating, err := conclusionsummaries.HandleDating(c, a)
			if err != nil {
				return nil, err
			}
			row := Affiliation{Association: canonicalentities.FromNode(a), Organization: org, Dating: dating}
			if len(l.TermID) > 0 {
				if t, ok := label(l.TermID, l.TermKey); ok {
					row.Role = &t
				}
			}
			rows = append(rows, row)
		}
	}
	conclusionsummaries.SortByDating(rows, func(r Affiliation) valuecompare.Dating { return r.Dating })
	return rows, nil
}
