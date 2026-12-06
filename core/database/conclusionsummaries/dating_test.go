package conclusionsummaries_test

import (
	"reflect"
	"testing"

	"github.com/Jake-Robins-Studios/provenencia/core/database/conclusionsummaries"
	"github.com/Jake-Robins-Studios/provenencia/core/database/graphcache/graphcachetest"
	"github.com/Jake-Robins-Studios/provenencia/core/database/subjectvocab"
	"github.com/Jake-Robins-Studios/provenencia/core/datevalue"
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

func TestDatingWindow(t *testing.T) {
	day := func(v *datevalue.Value) valuecompare.Window {
		w, ok := valuecompare.DateWindow(*v)
		if !ok {
			t.Fatalf("no window for %+v", v)
		}
		return w
	}
	occ := func(v *datevalue.Value) valuecompare.Dating {
		return valuecompare.Dating{Kind: valuecompare.DatingOccurrence, Low: v}
	}
	year := datevaluetest.YMD
	span1917 := valuecompare.Dating{Kind: valuecompare.DatingSpan, Low: year(1917, 0, 0), High: year(1919, 0, 0)}
	bounds := func(lo, hi *datevalue.Value) valuecompare.Window {
		return valuecompare.Window{Lo: day(lo).Lo, Hi: day(hi).Hi}
	}
	cases := []struct {
		name  string
		d     valuecompare.Dating
		units int
		ok    bool
		want  valuecompare.Window
	}{
		{"none", valuecompare.Dating{}, 1, false, valuecompare.Window{}},
		{"occurrence", occ(year(1917, 0, 0)), 1, true, day(year(1917, 0, 0))},
		{"about widens", occ(datevaluetest.About(1904, 0, 0)), 1, true, bounds(year(1903, 0, 0), year(1905, 0, 0))},
		{"span", span1917, 1, true, bounds(year(1917, 0, 0), year(1919, 0, 0))},
		{"as-of alone", valuecompare.Dating{Kind: valuecompare.DatingAsOf, Low: year(1901, 0, 0), OpenLow: true, OpenHigh: true}, 1, true, day(year(1901, 0, 0))},
		{"start before alone", occ(datevaluetest.Before(1900, 0, 0)), 1, true, valuecompare.Window{Hi: day(year(1900, 0, 0)).Hi}},
		{"low unplaceable borrows high", valuecompare.Dating{Kind: valuecompare.DatingSpan, Low: datevaluetest.Phrase("a long time ago"), High: year(1919, 0, 0)}, 1, true, day(year(1919, 0, 0))},
		{"year outside the window", occ(year(99999, 0, 0)), 1, false, valuecompare.Window{}},
		{"about month widens", occ(datevaluetest.About(1904, 6, 0)), 1, true, bounds(year(1904, 5, 0), year(1904, 7, 0))},
		{"about day widens", occ(datevaluetest.About(1904, 6, 12)), 1, true, bounds(year(1904, 6, 11), year(1904, 6, 13))},
	}
	for _, tc := range cases {
		t.Run(tc.name, func(t *testing.T) {
			got, ok := conclusionsummaries.DatingWindow(tc.d, tc.units)
			if ok != tc.ok || (ok && !reflect.DeepEqual(got, tc.want)) {
				t.Errorf("DatingWindow = %+v, %v; want %+v, %v", got, ok, tc.want, tc.ok)
			}
			// At 0 units each date reads as written.
			zero, zeroOK := conclusionsummaries.DatingWindow(tc.d, 0)
			want, wantOK := writtenWindow(tc.d)
			wantOK = wantOK && tc.ok // a year outside the placeable range has no place
			if zeroOK != wantOK || (zeroOK && !reflect.DeepEqual(zero, want)) {
				t.Errorf("at 0 units %+v, %v; want %+v, %v", zero, zeroOK, want, wantOK)
			}
		})
	}
}

// writtenWindow is the window of d with each date read as written, built from
// valuecompare.DateEnds alone: Low's first end to High's last end, an open end
// leaving that side open, a side with no date or no place borrowing the other's.
func writtenWindow(d valuecompare.Dating) (valuecompare.Window, bool) {
	place := func(v *datevalue.Value) (first, last valuecompare.DateEnd, ok bool) {
		if v == nil {
			return first, last, false
		}
		return valuecompare.DateEnds(*v)
	}
	lowFirst, lowLast, lowOK := place(d.Low)
	highFirst, highLast, highOK := place(d.High)
	switch {
	case !lowOK && !highOK:
		return valuecompare.Window{}, false
	case !lowOK:
		lowFirst = highFirst
	case !highOK:
		highLast = lowLast
	}
	return valuecompare.EndsWindow(lowFirst, highLast), true
}
