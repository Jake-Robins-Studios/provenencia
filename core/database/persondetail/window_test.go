package persondetail_test

import (
	"testing"

	"github.com/Jake-Robins-Studios/provenencia/core/database/conclusionsummaries"
	"github.com/Jake-Robins-Studios/provenencia/core/database/persondetail"
	"github.com/Jake-Robins-Studios/provenencia/core/datevalue"
	"github.com/Jake-Robins-Studios/provenencia/core/datevalue/datevaluetest"
	"github.com/Jake-Robins-Studios/provenencia/core/valuecompare"
)

func TestMembershipWindow(t *testing.T) {
	y := func(n int) *datevalue.Value { return datevaluetest.YMD(n, 0, 0) }
	// day is the first or last day of year n.
	first := func(n int) int { w, _ := valuecompare.DateWindow(*y(n)); return *w.Lo }
	last := func(n int) int { w, _ := valuecompare.DateWindow(*y(n)); return *w.Hi }
	asOf := func(n int) valuecompare.Dating {
		return valuecompare.Dating{Kind: valuecompare.DatingAsOf, Low: y(n), OpenLow: true, OpenHigh: true}
	}
	life := func(birth, death *datevalue.Value) conclusionsummaries.PersonSummary {
		var me conclusionsummaries.PersonSummary
		me.Birth.Date, me.Death.Date = birth, death
		return me
	}
	span := func(lo, hi *datevalue.Value) valuecompare.Dating {
		return valuecompare.Dating{Kind: valuecompare.DatingSpan, Low: lo, High: hi}
	}
	type bound struct {
		set bool
		day int
	}
	lo, hi := func(n int) bound { return bound{true, first(n)} }, func(n int) bound { return bound{true, last(n)} }
	open := bound{}
	cases := []struct {
		name   string
		d      valuecompare.Dating
		me     conclusionsummaries.PersonSummary
		lo, hi bound
	}{
		{"as-of from birth, no death", asOf(1911), life(y(1905), nil), lo(1905), open},
		{"as-of from birth to death", asOf(1911), life(y(1905), y(1970)), lo(1905), hi(1970)},
		{"undated is the life", valuecompare.Dating{}, life(y(1895), y(1970)), lo(1895), hi(1970)},
		{"undated, no life", valuecompare.Dating{}, life(nil, nil), open, open},
		{"occurrence", valuecompare.Dating{Kind: valuecompare.DatingOccurrence, Low: y(1917)}, life(y(1895), y(1970)), lo(1917), hi(1917)},
		{"start and end", span(y(1917), y(1919)), life(y(1895), y(1970)), lo(1917), hi(1919)},
		{"start alone takes death", valuecompare.Dating{Kind: valuecompare.DatingSpan, Low: y(1917), OpenHigh: true}, life(y(1895), y(1970)), lo(1917), hi(1970)},
		{"birth before leaves low open", valuecompare.Dating{}, life(datevaluetest.Before(1900, 0, 0), nil), open, open},
		{"start before, no birth", valuecompare.Dating{Kind: valuecompare.DatingSpan, Low: datevaluetest.Before(1900, 0, 0), OpenHigh: true}, life(nil, nil), open, open},
		{"end alone takes birth", valuecompare.Dating{Kind: valuecompare.DatingSpan, High: y(1919), OpenLow: true}, life(y(1895), nil), lo(1895), hi(1919)},
		{"death alone", valuecompare.Dating{}, life(nil, y(1970)), open, hi(1970)},
		{"a start of only words takes the birth", valuecompare.DatingOf(nil, datevaluetest.Phrase("in the spring"), y(1870), nil), life(y(1840), nil), lo(1840), hi(1870)},
		{"an end of only words takes the death", valuecompare.DatingOf(nil, y(1865), datevaluetest.Phrase("in the fall"), nil), life(y(1840), y(1890)), lo(1865), hi(1890)},
	}
	for _, tc := range cases {
		t.Run(tc.name, func(t *testing.T) {
			w := persondetail.MembershipWindow(tc.d, tc.me)
			check := func(side string, got *int, want bound) {
				switch {
				case !want.set && got != nil:
					t.Errorf("%s = %d, want open", side, *got)
				case want.set && (got == nil || *got != want.day):
					t.Errorf("%s = %v, want %d", side, got, want.day)
				}
			}
			check("low", w.Lo, tc.lo)
			check("high", w.Hi, tc.hi)
			if tc.lo.set {
				inside := valuecompare.Window{Lo: &tc.lo.day, Hi: &tc.lo.day}
				before := tc.lo.day - 1
				if !w.Overlaps(inside) || w.Overlaps(valuecompare.Window{Lo: &before, Hi: &before}) {
					t.Errorf("window %+v: low edge not exact", w)
				}
			}
			if tc.hi.set {
				inside := valuecompare.Window{Lo: &tc.hi.day, Hi: &tc.hi.day}
				after := tc.hi.day + 1
				if !w.Overlaps(inside) || w.Overlaps(valuecompare.Window{Lo: &after, Hi: &after}) {
					t.Errorf("window %+v: high edge not exact", w)
				}
			}
		})
	}
	t.Run("contradictory life dates overlap nothing", func(t *testing.T) {
		w := persondetail.MembershipWindow(asOf(1911), life(y(1915), y(1909)))
		d := first(1912)
		if w.Overlaps(valuecompare.Window{Lo: &d, Hi: &d}) {
			t.Errorf("window %+v overlaps 1912", w)
		}
	})
}
