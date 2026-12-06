package conclusionsummaries_test

import (
	"testing"

	"github.com/Jake-Robins-Studios/provenencia/core/database/conclusionsummaries"
	"github.com/Jake-Robins-Studios/provenencia/core/database/graphcache/graphcachetest"
	"github.com/Jake-Robins-Studios/provenencia/core/database/subjectvocab"
	"github.com/Jake-Robins-Studios/provenencia/core/datevalue/datevaluetest"
	"github.com/Jake-Robins-Studios/provenencia/core/matchregistry"
	"github.com/Jake-Robins-Studios/provenencia/core/valuecompare"
	"github.com/Jake-Robins-Studios/provenencia/core/vocabkey"
)

// A membership's dating reads off its handle as an event's does.
func TestHandleDatingReadsAMembership(t *testing.T) {
	c := graphcachetest.OpenCatalog(t)
	k := graphcachetest.NewCanon(t, c)
	person, org := k.Person(), k.Entity("organization")
	dated := k.Membership(person, org, "member")
	k.Date(dated, "as_of", *datevaluetest.YMD(1911, 0, 0))
	undated := k.Membership(person, org, "member")
	k.Commit(person, org, dated, undated)

	n, err := c.Graph().Node(dated)
	if err != nil {
		t.Fatal(err)
	}
	got, err := conclusionsummaries.HandleDating(c, n)
	if err != nil {
		t.Fatal(err)
	}
	if got.Kind != valuecompare.DatingAsOf {
		t.Errorf("dating kind = %v, want DatingAsOf", got.Kind)
	}
	n, err = c.Graph().Node(undated)
	if err != nil {
		t.Fatal(err)
	}
	if got, err = conclusionsummaries.HandleDating(c, n); err != nil || got.Kind != valuecompare.DatingNone {
		t.Errorf("undated membership = %v, %v; want no dating", got.Kind, err)
	}
}

func TestSortByDating(t *testing.T) {
	type row struct {
		name string
		at   valuecompare.Dating
	}
	year := func(y int) valuecompare.Dating {
		return valuecompare.Dating{Kind: valuecompare.DatingOccurrence, Low: datevaluetest.YMD(y, 0, 0)}
	}
	rows := []row{{"none", valuecompare.Dating{}}, {"b1911", year(1911)}, {"a1901", year(1901)}, {"c1911", year(1911)}, {"d1911", year(1911)}}
	conclusionsummaries.SortByDating(rows, func(r row) valuecompare.Dating { return r.at })
	var got string
	for _, r := range rows {
		got += r.name + " "
	}
	if want := "a1901 b1911 c1911 d1911 none "; got != want {
		t.Errorf("order = %q, want %q", got, want)
	}
}

// HandleDating reads a membership by the four keys an event's dating reads, so
// the registry must bind every one of them to the membership type.
func TestMembershipBindsTheEventPeriodKeys(t *testing.T) {
	lead, p := matchregistry.Default().Subject.EventPeriod()
	bound := map[string]bool{}
	for _, b := range subjectvocab.BindingsForType(vocabkey.BridgeOrganizationMembership) {
		bound[b.PropertyKey] = true
	}
	for _, key := range []vocabkey.PropertyKey{lead, p.Start, p.End, p.Samples} {
		if !bound[string(key)] {
			t.Errorf("organization_membership does not bind %q", key)
		}
	}
}
