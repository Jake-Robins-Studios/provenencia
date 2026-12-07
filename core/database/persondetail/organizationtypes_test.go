package persondetail

import (
	"bytes"
	"testing"

	"github.com/Jake-Robins-Studios/provenencia/core/database/canonicalentities"
	"github.com/Jake-Robins-Studios/provenencia/core/database/conclusionsummaries"
	"github.com/Jake-Robins-Studios/provenencia/core/valuecompare"
	"github.com/Jake-Robins-Studios/provenencia/core/vocabkey"
)

func orgOf(id byte, typeOrigin, typeKey string) conclusionsummaries.OrganizationSummary {
	o := conclusionsummaries.OrganizationSummary{Entity: canonicalentities.Entity{ID: []byte{id}}}
	if typeKey != "" {
		o.Type.Term = &conclusionsummaries.Term{Key: typeKey, Origin: typeOrigin}
	}
	return o
}

func TestOrganizationTypes(t *testing.T) {
	fake := organizationTypes{"club": {block: BlockHouseholds}, "school": {}}
	product, researcher := vocabkey.OriginProvenencia, vocabkey.OriginUser
	cases := []struct {
		name string
		reg  organizationTypes
		org  conclusionsummaries.OrganizationSummary
		want AffiliationBlock
	}{
		{"product club", fake, orgOf(1, product, "club"), BlockHouseholds},
		{"researcher club", fake, orgOf(2, researcher, "club"), BlockAffiliations},
		{"no type", fake, orgOf(3, "", ""), BlockAffiliations},
		{"rule with no block", fake, orgOf(4, product, "school"), BlockAffiliations},
		{"empty registry", organizationTypes{}, orgOf(5, product, "club"), BlockAffiliations},
		{"the household entry", orgTypes, orgOf(6, product, "household"), BlockHouseholds},
	}
	for _, tc := range cases {
		t.Run(tc.name, func(t *testing.T) {
			rows := tc.reg.affiliationRows([]Affiliation{{Organization: tc.org}})
			if len(rows) != 1 || rows[0].Block != tc.want {
				t.Errorf("rows = %+v, want one row in block %d", rows, tc.want)
			}
		})
	}
}

func TestByOrganization(t *testing.T) {
	asOf := valuecompare.Dating{Kind: valuecompare.DatingAsOf}
	a, b, c := orgOf(1, "", ""), orgOf(2, "", ""), orgOf(3, "", "")
	in := []Affiliation{
		{Association: canonicalentities.Entity{ID: []byte{1}}, Organization: a, Dating: asOf},
		{Association: canonicalentities.Entity{ID: []byte{2}}, Organization: b, Dating: asOf},
		{Association: canonicalentities.Entity{ID: []byte{3}}, Organization: a},
		{Association: canonicalentities.Entity{ID: []byte{4}}, Organization: c},
	}
	rows := byOrganization(in)
	if len(rows) != 3 || !bytes.Equal(rows[0].Organization.Entity.ID, a.Entity.ID) ||
		!bytes.Equal(rows[1].Organization.Entity.ID, b.Entity.ID) || !bytes.Equal(rows[2].Organization.Entity.ID, c.Entity.ID) {
		t.Fatalf("rows = %+v, want A, B, C", rows)
	}
	if len(rows[0].Memberships) != 2 || len(rows[1].Memberships) != 1 || len(rows[2].Memberships) != 1 {
		t.Errorf("memberships = %d, %d, %d, want 2, 1, 1", len(rows[0].Memberships), len(rows[1].Memberships), len(rows[2].Memberships))
	}
	ids := func(r AffiliationRow) (got []byte) {
		for _, m := range r.Memberships {
			got = append(got, m.Association.ID...)
		}
		return got
	}
	if !bytes.Equal(ids(rows[0]), []byte{1, 3}) || !bytes.Equal(ids(rows[1]), []byte{2}) || !bytes.Equal(ids(rows[2]), []byte{4}) {
		t.Errorf("membership ids = %v, %v, %v, want [1 3], [2], [4]", ids(rows[0]), ids(rows[1]), ids(rows[2]))
	}
	if rows[0].Block != 0 {
		t.Errorf("row A block = %d, want none", rows[0].Block)
	}
	if got := byOrganization(nil); got != nil {
		t.Errorf("no entries = %v, want nil", got)
	}
}
