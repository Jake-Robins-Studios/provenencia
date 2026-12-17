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
	kept, err := canonicalLinks(in, entityID, hops.OrganizationsOfMember, membershipType, organizationType)
	if err != nil {
		return nil, err
	}
	orgIDs := make([][]byte, len(kept))
	for i, l := range kept {
		orgIDs[i] = l.Neighbor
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
			dating, err := conclusionsummaries.HandleDating(c, a, vocabkey.BridgeOrganizationMembership)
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

// AffiliationRow is one organization a person belongs to, with the Vitals block
// its row goes in and the person's memberships in it, in date order. Every
// membership carries the row's Organization.
type AffiliationRow struct {
	Organization conclusionsummaries.OrganizationSummary
	Block        AffiliationBlock
	Memberships  []Affiliation
}

// byOrganization groups affiliations by organization, in the order each
// organization first appears, its memberships in the order given. Block is
// left unset: only AffiliationRows sets it. It is nil for no entries.
func byOrganization(affiliations []Affiliation) []AffiliationRow {
	var rows []AffiliationRow
	at := map[string]int{}
	for _, a := range affiliations {
		id := string(a.Organization.Entity.ID)
		i, seen := at[id]
		if !seen {
			i = len(rows)
			at[id] = i
			rows = append(rows, AffiliationRow{Organization: a.Organization})
		}
		rows[i].Memberships = append(rows[i].Memberships, a)
	}
	return rows
}

// AffiliationRows is Affiliations grouped by organization, in the date order of
// each organization's earliest membership, each row with its block from the
// organization type registry. It records what Affiliations does.
func AffiliationRows(c *database.Catalog, entityID []byte, in *graphcache.PageInputs) ([]AffiliationRow, error) {
	affiliations, err := Affiliations(c, entityID, in)
	if err != nil {
		return nil, err
	}
	return orgTypes.affiliationRows(affiliations), nil
}

// affiliationRows groups affiliations and sets each row's block from t.
func (t organizationTypes) affiliationRows(affiliations []Affiliation) []AffiliationRow {
	rows := byOrganization(affiliations)
	for i := range rows {
		rows[i].Block = t.rule(rows[i].Organization).Block()
	}
	return rows
}
