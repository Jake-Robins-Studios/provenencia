package conclusionsummaries

import (
	"bytes"
	"testing"

	"github.com/Jake-Robins-Studios/provenencia/core/database/graphcache"
	"github.com/Jake-Robins-Studios/provenencia/core/datevalue"
	"github.com/Jake-Robins-Studios/provenencia/core/valuecompare"
)

func ip(v int) *int { return &v }

func ymd(y int, m, d *int) datevalue.Value {
	return datevalue.Value{
		Kind: datevalue.KindPoint, Calendar: "gregorian",
		StartYear: ip(y), StartMonth: m, StartDay: d,
	}
}

func qualified(qual string, y int, m, d *int) datevalue.Value {
	v := ymd(y, m, d)
	v.Qualifier = qual
	return v
}

func between(y1 int, m1, d1 *int, y2 int, m2, d2 *int) datevalue.Value {
	return datevalue.Value{
		Kind: datevalue.KindRange, Calendar: "gregorian",
		StartYear: ip(y1), StartMonth: m1, StartDay: d1,
		EndYear: ip(y2), EndMonth: m2, EndDay: d2,
	}
}

func ptrDate(d datevalue.Value) *datevalue.Value { return &d }

func mustWindow(t *testing.T, d datevalue.Value) valuecompare.Window {
	t.Helper()
	w, ok := valuecompare.DateWindow(d)
	if !ok {
		t.Fatalf("no window for %+v", d)
	}
	return w
}

// span is the dating of a start and an end alone (a place link, or a Place
// with no as-of).
func span(start, end *datevalue.Value) valuecompare.Dating {
	return valuecompare.DatingOf(nil, start, end, nil)
}

func yearPtr(y int) *datevalue.Value { return ptrDate(ymd(y, nil, nil)) }

func TestPeriodWindowAndLinkMembership(t *testing.T) {
	uc := PeriodWindow(span(yearPtr(1791), yearPtr(1841)), 0)
	pc := PeriodWindow(span(yearPtr(1841), yearPtr(1867)), 0)
	ontario := PeriodWindow(span(yearPtr(1867), nil), 0)
	always := PeriodWindow(span(nil, nil), 0)
	if !always.Overlaps(uc) || !valuecompare.Always().Overlaps(always) {
		t.Fatal("undated place always holds")
	}
	overlap, ok := always.Intersect(uc)
	if !ok || overlap.Lo == nil || *overlap.Lo != *uc.Lo || overlap.Hi == nil || *overlap.Hi != *uc.Hi {
		t.Fatalf("always ∩ uc = %+v ok=%v", overlap, ok)
	}
	// Undated Toronto→UC holds on UC's period when Toronto has no period.
	mem, ok := linkMembership(valuecompare.Dating{}, always, uc)
	if !ok || !mustWindow(t, ymd(1820, nil, nil)).Overlaps(mem) {
		t.Fatalf("1820 in undated UC membership %+v ok=%v", mem, ok)
	}
	if mustWindow(t, ymd(1850, nil, nil)).Overlaps(mem) {
		t.Fatal("1850 should miss UC membership")
	}
	// Dated Ireland⊂UK until 1922: both places continue.
	ireland := always
	uk := always
	dated, ok := linkMembership(span(nil, yearPtr(1922)), ireland, uk)
	if !ok {
		t.Fatal("dated membership")
	}
	if !mustWindow(t, ymd(1900, nil, nil)).Overlaps(dated) {
		t.Fatal("1900 should hold in Ireland⊂UK until 1922")
	}
	if mustWindow(t, ymd(1923, nil, nil)).Overlaps(dated) {
		t.Fatal("1923 should miss Ireland⊂UK until 1922")
	}
	// About 1841 overlaps both UC and PC undated memberships.
	abt := mustWindow(t, qualified(datevalue.QualifierABT, 1841, nil, nil))
	ucMem, _ := linkMembership(valuecompare.Dating{}, always, uc)
	pcMem, _ := linkMembership(valuecompare.Dating{}, always, pc)
	if !abt.Overlaps(ucMem) || !abt.Overlaps(pcMem) {
		t.Fatalf("about 1841 should hold in both UC and PC")
	}
	// Range straddling UC→PC is ambiguous on each.
	straddle := mustWindow(t, between(1840, nil, nil, 1842, nil, nil))
	if !(straddle.Overlaps(ucMem) && !ucMem.Contains(straddle)) {
		t.Fatal("1840–1842 vs UC should overlap without being inside")
	}
	if !(straddle.Overlaps(pcMem) && !pcMem.Contains(straddle)) {
		t.Fatal("1840–1842 vs PC should overlap without being inside")
	}
	ontMem, _ := linkMembership(valuecompare.Dating{}, always, ontario)
	if !mustWindow(t, ymd(1950, nil, nil)).Overlaps(ontMem) {
		t.Fatal("1950 should hold in Ontario")
	}
}

// A Place's period reads its as-ofs: an as-of bounds a side no start or end
// closes, and a start or end it falls outside gives way to it.
func TestPeriodWindowReadsAsOfs(t *testing.T) {
	asOf := func(years ...int) []datevalue.Value {
		var out []datevalue.Value
		for _, y := range years {
			out = append(out, ymd(y, nil, nil))
		}
		return out
	}
	first := func(y int) *int { w := mustWindow(t, ymd(y, nil, nil)); return w.Lo }
	last := func(y int) *int { w := mustWindow(t, ymd(y, nil, nil)); return w.Hi }
	phrase := ptrDate(datevalue.Value{Kind: datevalue.KindPoint, Phrase: "in the spring"})
	cases := []struct {
		name   string
		d      valuecompare.Dating
		lo, hi *int
	}{
		{"as-of only", valuecompare.DatingOf(nil, nil, nil, asOf(1850)), nil, nil},
		{"start later than the as-of", valuecompare.DatingOf(nil, yearPtr(1860), nil, asOf(1850)), nil, nil},
		{"start before the as-of", valuecompare.DatingOf(nil, yearPtr(1801), nil, asOf(1871)), first(1801), nil},
		{"as-of before the end", valuecompare.DatingOf(nil, nil, yearPtr(1901), asOf(1850)), nil, last(1901)},
		{"end before the as-of", valuecompare.DatingOf(nil, nil, yearPtr(1900), asOf(1950)), nil, nil},
		{"phrase start, end 1900", valuecompare.DatingOf(nil, phrase, yearPtr(1900), nil), nil, last(1900)},
		{"start and end", valuecompare.DatingOf(nil, yearPtr(1834), yearPtr(1867), nil), first(1834), last(1867)},
		{"no dating", valuecompare.Dating{}, nil, nil},
	}
	for _, tc := range cases {
		t.Run(tc.name, func(t *testing.T) {
			w := PeriodWindow(tc.d, 0)
			eq := func(side string, got, want *int) {
				if (got == nil) != (want == nil) || (got != nil && *got != *want) {
					t.Errorf("%s = %v, want %v", side, got, want)
				}
			}
			eq("low", w.Lo, tc.lo)
			eq("high", w.Hi, tc.hi)
		})
	}
}

func TestChainQueryDateReadsTheDating(t *testing.T) {
	today := ymd(2026, ip(12), ip(16))
	end1900 := yearPtr(1900)
	got := chainQueryDate(PlaceSummary{Dating: span(nil, end1900)}, today)
	if got.StartYear == nil || *got.StartYear != 1900 {
		t.Errorf("end 1900 reads at %+v, want 1900", got)
	}
	asOf := valuecompare.DatingOf(nil, nil, end1900, []datevalue.Value{ymd(1950, nil, nil)})
	if got := chainQueryDate(PlaceSummary{Dating: asOf}, today); got.StartYear == nil || *got.StartYear != 2026 {
		t.Errorf("end 1900 outlived by an as-of 1950 reads at %+v, want today", got)
	}
	if got := chainQueryDate(PlaceSummary{}, today); *got.StartYear != 2026 {
		t.Errorf("no period reads at %+v, want today", got)
	}
}

func TestMembershipDatesByDay(t *testing.T) {
	day := func(y, m, d int) *datevalue.Value { return ptrDate(ymd(y, ip(m), ip(d))) }
	march, sept := day(1850, 3, 1), day(1850, 9, 1)
	oct31, jul1 := day(1867, 10, 31), day(1867, 7, 1)
	for _, c := range []struct {
		name     string
		from, to PlaceSummary
	}{
		{"part first", PlaceSummary{Dating: span(march, oct31)}, PlaceSummary{Dating: span(sept, jul1)}},
		{"whole first", PlaceSummary{Dating: span(sept, jul1)}, PlaceSummary{Dating: span(march, oct31)}},
	} {
		t.Run(c.name, func(t *testing.T) {
			start, end := membershipDates(placeLink{}, c.from, c.to)
			if start != sept || end != jul1 {
				t.Fatalf("got %+v %+v want %+v %+v", start, end, sept, jul1)
			}
		})
	}
}

func TestMembershipDatesByDayBranches(t *testing.T) {
	sept := ptrDate(ymd(1850, ip(9), ip(1)))
	spring := ptrDate(datevalue.Value{Kind: datevalue.KindPoint, Phrase: "spring"})
	before1850 := ptrDate(qualified(datevalue.QualifierBEF, 1850, nil, nil))
	y1840 := ptrDate(ymd(1840, nil, nil))
	after1867 := ptrDate(qualified(datevalue.QualifierAFT, 1867, nil, nil))
	jul1 := ptrDate(ymd(1867, ip(7), ip(1)))
	for _, c := range []struct {
		name       string
		a, b, want *datevalue.Value
		start      bool
	}{
		{"a phrase-only start never beats a readable one", spring, sept, sept, true},
		{"an open start loses to a set one", before1850, y1840, y1840, true},
		{"an open end loses to a set one", after1867, jul1, jul1, false},
	} {
		for _, swap := range []bool{false, true} {
			a, b := c.a, c.b
			if swap {
				a, b = b, a
			}
			t.Run(c.name, func(t *testing.T) {
				start, end := membershipDates(placeLink{}, PlaceSummary{Dating: span(a, a)}, PlaceSummary{Dating: span(b, b)})
				got := end
				if c.start {
					got = start
				}
				if got != c.want {
					t.Fatalf("swap=%v got %+v want %+v", swap, got, c.want)
				}
			})
		}
	}
	t.Run("a tie keeps the first", func(t *testing.T) {
		a, b := ptrDate(ymd(1850, nil, nil)), ptrDate(ymd(1850, nil, nil))
		start, end := membershipDates(placeLink{}, PlaceSummary{Dating: span(a, a)}, PlaceSummary{Dating: span(b, b)})
		if start != a || end != a {
			t.Fatalf("got %p %p want %p", start, end, a)
		}
	})
}

func TestRolesByNeighbor(t *testing.T) {
	id := func(n byte) []byte { return []byte{n} }
	link := func(neighbor, term byte) graphcache.Link {
		l := graphcache.Link{Neighbor: id(neighbor)}
		if term != 0 {
			l.TermID, l.TermKey = id(term), "t"
		}
		return l
	}
	label := func(termID []byte, key string) (Term, bool) {
		if bytes.Equal(termID, id(9)) {
			return Term{}, false
		}
		return Term{ID: termID, Key: key}, true
	}
	// A subject (1), A informant (2), A subject again (1), B no term, C a term
	// the labeller does not know (9), D a neighbor like any other.
	links := []graphcache.Link{link('A', 1), link('A', 2), link('A', 1), link('B', 0), link('C', 9), link('D', 1)}
	got := rolesByNeighbor(links, label)
	if len(got) != 4 {
		t.Fatalf("%d neighbors, want 4: %+v", len(got), got)
	}
	if !bytes.Equal(got[0].ID, id('A')) || len(got[0].Roles) != 2 ||
		!bytes.Equal(got[0].Roles[0].ID, id(1)) || !bytes.Equal(got[0].Roles[1].ID, id(2)) {
		t.Fatalf("A: %+v", got[0])
	}
	if !bytes.Equal(got[1].ID, id('B')) || len(got[1].Roles) != 0 {
		t.Fatalf("B: %+v", got[1])
	}
	if !bytes.Equal(got[2].ID, id('C')) || len(got[2].Roles) != 0 {
		t.Fatalf("C: %+v", got[2])
	}
	if !bytes.Equal(got[3].ID, id('D')) || len(got[3].Roles) != 1 || !bytes.Equal(got[3].Roles[0].ID, id(1)) {
		t.Fatalf("D: %+v", got[3])
	}
}

// TestRolesByNeighborManyLinks pins the contract for one neighbor reached by
// many links: each distinct role once, in first-seen order.
func TestRolesByNeighborManyLinks(t *testing.T) {
	id := func(n byte) []byte { return []byte{n} }
	label := func(termID []byte, key string) (Term, bool) {
		return Term{ID: termID, Key: key}, true
	}
	var links []graphcache.Link
	for i := 0; i < 50; i++ {
		for _, term := range []byte{3, 1, 2, 3, 1} {
			links = append(links, graphcache.Link{Neighbor: id('A'), TermID: id(term), TermKey: "t"})
		}
	}
	got := rolesByNeighbor(links, label)
	if len(got) != 1 || len(got[0].Roles) != 3 {
		t.Fatalf("got %+v", got)
	}
	for i, want := range []byte{3, 1, 2} {
		if !bytes.Equal(got[0].Roles[i].ID, id(want)) {
			t.Fatalf("role %d: %+v, want %d", i, got[0].Roles[i], want)
		}
	}
}

// TestClosureSizeCountsTheClosure: closureSize is len(closure) on a walk up
// three places, without building the keys.
func TestClosureSizeCountsTheClosure(t *testing.T) {
	id := func(b byte) []byte { return bytes.Repeat([]byte{b}, 16) }
	a, b, c := id(1), id(2), id(3)
	g := newPlaceGraph()
	g.places[string(a)] = placeEntry{found: true, partFrom: []placeLink{{from: a, to: b}}}
	g.places[string(b)] = placeEntry{found: true, partFrom: []placeLink{{from: b, to: c}}}
	g.places[string(c)] = placeEntry{found: true}
	seeds := [][]byte{a}
	if got, want := g.closureSize(seeds), len(g.closure(seeds)); got != want || want == 0 {
		t.Fatalf("closureSize = %d, len(closure) = %d", got, want)
	}
}
