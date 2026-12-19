package persondetail_test

import (
	"bytes"
	"errors"
	"fmt"
	"reflect"
	"sort"
	"strings"
	"testing"

	"github.com/Jake-Robins-Studios/provenencia/core/database/canonicalentities"
	"github.com/Jake-Robins-Studios/provenencia/core/database/conclusiondetails"
	"github.com/Jake-Robins-Studios/provenencia/core/database/conclusionsummaries"
	"github.com/Jake-Robins-Studios/provenencia/core/database/graphcache"
	"github.com/Jake-Robins-Studios/provenencia/core/database/persondetail"
	"github.com/Jake-Robins-Studios/provenencia/core/datevalue"
	"github.com/Jake-Robins-Studios/provenencia/core/datevalue/datevaluetest"
	"github.com/Jake-Robins-Studios/provenencia/core/hops"
	"github.com/Jake-Robins-Studios/provenencia/core/vocabkey"
)

// event adds an event of the type, names it for the failure messages and gives
// it a date when year is not zero.
func (w *kinWorld) event(name string, typ vocabkey.EventType, year int) []byte {
	id := w.k.Event(typ)
	w.names[string(id)] = name
	if year != 0 {
		w.k.Date(id, vocabkey.PropertyDate, *datevaluetest.YMD(year, 0, 0))
	}
	return id
}

// byRef orders ids by the ref of the entity they name, as the graph does for
// ties: refs compare as strings, so creation order is not their order.
func (w *kinWorld) byRef(ids ...[]byte) [][]byte {
	w.t.Helper()
	ref := func(id []byte) string {
		n, err := w.c.Graph().Node(id)
		if err != nil || n == nil {
			w.t.Fatalf("no node %x: %v", id, err)
		}
		return strings.ToLower(n.Ref)
	}
	out := append([][]byte(nil), ids...)
	sort.SliceStable(out, func(i, j int) bool { return ref(out[i]) < ref(out[j]) })
	return out
}

func keys(ts []conclusionsummaries.Term) string {
	var ks []string
	for _, t := range ts {
		ks = append(ks, t.Key)
	}
	return strings.Join(ks, "+")
}

// line writes a row as Event(roles;Person:roles,...).
func (w *kinWorld) line(r persondetail.PersonEvent) string {
	var ps []string
	for _, p := range r.Participants {
		ps = append(ps, w.name(p.ID)+":"+keys(p.Roles))
	}
	return fmt.Sprintf("%s(%s;%s)", w.name(r.Event), keys(r.Roles), strings.Join(ps, ","))
}

func (w *kinWorld) events(id []byte) ([]persondetail.PersonEvent, conclusionsummaries.Summaries) {
	w.t.Helper()
	t, summaries := w.timeline(id)
	return t.Events, summaries
}

// eventOn is event with any date value (nil for none).
func (w *kinWorld) eventOn(name string, typ vocabkey.EventType, d *datevalue.Value) []byte {
	id := w.k.Event(typ)
	w.names[string(id)] = name
	if d != nil {
		w.k.Date(id, vocabkey.PropertyDate, *d)
	}
	return id
}

func (w *kinWorld) timeline(id []byte) (persondetail.Timeline, conclusionsummaries.Summaries) {
	w.t.Helper()
	tl, summaries, err := persondetail.PersonEvents(w.c, id, w.c.Graph().PageInputs())
	if err != nil {
		w.t.Fatal(err)
	}
	rows := tl.Events
	for _, r := range rows {
		if _, ok := summaries.Event(r.Event); !ok {
			w.t.Errorf("no summary for event %s", w.name(r.Event))
		}
		for _, p := range r.Participants {
			if _, ok := summaries.Person(p.ID); !ok {
				w.t.Errorf("no summary for participant %s", w.name(p.ID))
			}
		}
	}
	return tl, summaries
}

func (w *kinWorld) expectEvents(id []byte, want ...string) []persondetail.PersonEvent {
	w.t.Helper()
	rows, _ := w.events(id)
	var got []string
	for _, r := range rows {
		got = append(got, w.line(r))
	}
	if !reflect.DeepEqual(got, append([]string(nil), want...)) && (len(got) != 0 || len(want) != 0) {
		w.t.Fatalf("events of %s:\n got %v\nwant %v", w.name(id), got, want)
	}
	return rows
}

// ids names events and their ids for an expected order.
func (w *kinWorld) order(ids ...[]byte) []string {
	var out []string
	for _, id := range ids {
		out = append(out, w.name(id))
	}
	return out
}

func eventOrder(w *kinWorld, rows []persondetail.PersonEvent) []string {
	var out []string
	for _, r := range rows {
		out = append(out, w.name(r.Event))
	}
	return out
}

func TestPersonEvents(t *testing.T) {
	t.Run("AC-1.1", func(t *testing.T) {
		w := newKinWorld(t)
		pat, sam, kid, ned := w.person("Pat"), w.person("Sam"), w.person("Kid"), w.person("Ned")
		b1 := w.event("B1", vocabkey.EventBirth, 1820)
		w.k.Join(pat, b1, "subject")
		m := w.event("M", vocabkey.EventMarriage, 1845)
		w.k.Join(pat, m, "subject")
		w.k.Join(sam, m, "subject")
		c := w.event("C", vocabkey.EventType("residence"), 1851)
		w.k.Join(pat, c, "subject")
		w.k.Join(kid, c, "subject")
		u := w.event("U", vocabkey.EventBurial, 1890)
		w.k.Join(ned, u, "subject")
		w.k.Join(pat, u, "witness")
		rows := w.expectEvents(pat, "B1(subject;)", "M(subject;Sam:subject)", "C(subject;Kid:subject)", "U(witness;Ned:subject)")
		if rows[3].Roles[0].Label != "Witness" {
			t.Fatalf("role label %q", rows[3].Roles[0].Label)
		}
	})
	t.Run("AC-1.2", func(t *testing.T) {
		w := newKinWorld(t)
		pat, sam, kid := w.person("Pat"), w.person("Sam"), w.person("Kid")
		w.k.Parent(pat, kid)
		b2 := w.event("B2", vocabkey.EventBirth, 1850)
		w.k.Join(kid, b2, "subject")
		w.k.Join(sam, b2, "mother")
		w.expectEvents(pat)
	})
	t.Run("AC-1.3", func(t *testing.T) {
		w := newKinWorld(t)
		pat, sam, kid := w.person("Pat"), w.person("Sam"), w.person("Kid")
		b2 := w.event("B2", vocabkey.EventBirth, 1850)
		kj := w.k.Join(kid, b2, "subject")
		w.k.Join(pat, b2, "father")
		sj := w.k.Join(sam, b2, "mother")
		names := map[string]string{string(kj): "Kid:subject", string(sj): "Sam:mother"}
		var want []string
		for _, id := range w.byRef(kj, sj) {
			want = append(want, names[string(id)])
		}
		w.expectEvents(pat, "B2(father;"+strings.Join(want, ",")+")")
	})
	t.Run("AC-1.4", func(t *testing.T) {
		w := newKinWorld(t)
		pat := w.person("Pat")
		b1 := w.event("B1", vocabkey.EventBirth, 1820)
		r := w.event("R", vocabkey.EventType("residence"), 0)
		tr := w.event("T", vocabkey.EventType("travel"), 0)
		w.k.Date(tr, vocabkey.PropertyStartDate, *datevaluetest.YMD(1860, 0, 0))
		v := w.event("V", vocabkey.EventType("migration"), 0)
		w.k.Date(v, vocabkey.PropertyEndDate, *datevaluetest.YMD(1870, 0, 0))
		for _, e := range [][]byte{r, v, tr, b1} {
			w.k.Join(pat, e, "subject")
		}
		rows, _ := w.events(pat)
		// An end-only event sorts at its end, open before it.
		want := append(w.order(b1, tr, v), w.order(r)...)
		if got := eventOrder(w, rows); !reflect.DeepEqual(got, want) {
			t.Fatalf("order %v, want %v", got, want)
		}
		dated := map[string]bool{"B1": true, "T": true, "R": false, "V": true}
		for _, row := range rows {
			if (row.Span != nil) != dated[w.name(row.Event)] {
				t.Errorf("%s dated = %v", w.name(row.Event), row.Span != nil)
			}
		}
	})
	t.Run("AC-1.5", func(t *testing.T) {
		w := newKinWorld(t)
		pat := w.person("Pat")
		var undated, dated [][]byte
		for i := 0; i < 2; i++ {
			e := w.event(fmt.Sprintf("U%d", i), vocabkey.EventType("residence"), 0)
			undated = append(undated, e)
			w.k.Join(pat, e, "subject")
			d := w.event(fmt.Sprintf("D%d", i), vocabkey.EventType("residence"), 1850)
			dated = append(dated, d)
			w.k.Join(pat, d, "subject")
		}
		rows, _ := w.events(pat)
		want := append(w.order(w.byRef(dated...)...), w.order(w.byRef(undated...)...)...)
		if got := eventOrder(w, rows); !reflect.DeepEqual(got, want) {
			t.Fatalf("order %v, want %v", got, want)
		}
	})
	t.Run("AC-1.6", func(t *testing.T) {
		w := newKinWorld(t)
		pat := w.person("Pat")
		c := w.event("C", vocabkey.EventType("residence"), 1851)
		sj := w.k.Join(pat, c, "subject")
		ij := w.k.Join(pat, c, "informant")
		w.k.Join(pat, c, "subject")
		names := map[string]string{string(sj): "subject", string(ij): "informant"}
		var want []string
		for _, id := range w.byRef(sj, ij) {
			want = append(want, names[string(id)])
		}
		// A third link repeats subject at the end of the link order.
		rows := w.expectEvents(pat, "C("+strings.Join(want, "+")+";)")
		if len(rows) != 1 {
			t.Fatalf("%d rows", len(rows))
		}
	})
	t.Run("AC-1.7", func(t *testing.T) {
		w := newKinWorld(t)
		pat := w.person("Pat")
		c := w.event("C", vocabkey.EventType("residence"), 1851)
		w.k.Link("participation", map[string][]byte{"person": pat, "event": c}, "", "")
		w.expectEvents(pat, "C(;)")
	})
	t.Run("AC-1.8", func(t *testing.T) {
		w := newKinWorld(t)
		pat, kid, ann, bea := w.person("Pat"), w.person("Kid"), w.person("Ann"), w.person("Bea")
		c := w.event("C", vocabkey.EventType("residence"), 1851)
		for _, p := range [][]byte{pat, kid, ann} {
			w.k.Join(p, c, "subject")
		}
		w.k.Provisional(kid)
		w.k.Merge(ann, bea)
		w.k.Commit(kid, ann, bea)
		w.expectEvents(pat, "C(subject;)")
	})
	t.Run("AC-1.9", func(t *testing.T) {
		w := newKinWorld(t)
		pat := w.person("Pat")
		e1 := w.event("E1", vocabkey.EventType("residence"), 1851)
		e2 := w.event("E2", vocabkey.EventType("residence"), 1852)
		e3 := w.event("E3", vocabkey.EventType("residence"), 1853)
		b1 := w.event("B1", vocabkey.EventBirth, 1820)
		for _, e := range [][]byte{e1, e2, b1} {
			w.k.Join(pat, e, "subject")
		}
		w.k.Provisional(e1)
		w.k.Merge(e2, e3)
		w.k.Commit(e1, e2, e3)
		w.expectEvents(pat, "B1(subject;)")
	})
	t.Run("AC-1.10", func(t *testing.T) {
		w := newKinWorld(t)
		pat, bea := w.person("Pat"), w.person("Bea")
		b1 := w.event("B1", vocabkey.EventBirth, 1820)
		w.k.Join(pat, b1, "subject")
		w.k.Merge(bea, pat)
		w.k.Commit(bea, pat)
		for name, id := range map[string][]byte{
			"unknown":   bytes.Repeat([]byte{0x7e}, 16),
			"event":     b1,
			"merged":    bea,
			"malformed": {1, 2, 3},
		} {
			if _, _, err := persondetail.PersonEvents(w.c, id, w.c.Graph().NoPageInputs()); !errors.Is(err, conclusiondetails.ErrNotFound) {
				t.Errorf("%s: err = %v", name, err)
			}
		}
	})
	t.Run("AC-1.11", func(t *testing.T) {
		w := newKinWorld(t)
		pat := w.person("Pat")
		w.expectEvents(pat)
	})
	t.Run("AC-1.12", func(t *testing.T) {
		w := newKinWorld(t)
		pat := w.person("Pat")
		b1 := w.event("B1", vocabkey.EventBirth, 1820)
		w.k.Join(pat, b1, "subject")
		w.k.Provisional(pat)
		w.k.Commit(pat)
		w.expectEvents(pat, "B1(subject;)")
	})
	t.Run("age", func(t *testing.T) {
		w := newKinWorld(t)
		pat := w.person("Pat")
		b := w.eventOn("B", vocabkey.EventBirth, datevaluetest.YMD(1817, 3, 12))
		m := w.eventOn("M", vocabkey.EventMarriage, datevaluetest.YMD(1844, 6, 4))
		u := w.eventOn("U", vocabkey.EventType("residence"), nil)
		for _, e := range [][]byte{b, m, u} {
			w.k.Join(pat, e, "subject")
		}
		rows, _ := w.events(pat)
		want := map[string]*conclusionsummaries.AgeRange{"B": {Lo: 0, Hi: 0}, "M": {Lo: 27, Hi: 27}, "U": nil}
		for _, r := range rows {
			got, name := r.Age, w.name(r.Event)
			if !reflect.DeepEqual(got, want[name]) {
				t.Errorf("%s age = %+v, want %+v", name, got, want[name])
			}
		}
	})
	t.Run("age with no birth", func(t *testing.T) {
		w := newKinWorld(t)
		pat := w.person("Pat")
		m := w.eventOn("M", vocabkey.EventMarriage, datevaluetest.YMD(1844, 6, 4))
		w.k.Join(pat, m, "subject")
		rows, _ := w.events(pat)
		if len(rows) != 1 || rows[0].Age != nil {
			t.Errorf("rows %+v", rows)
		}
	})
}

// org adds an organization titled by its name.
func (w *kinWorld) org(name string) []byte {
	id := w.k.Organization(name)
	w.names[string(id)] = name
	return id
}

// typedOrg adds a canonical organization with a product organization_type term.
func (w *kinWorld) typedOrg(name string, typ vocabkey.OrganizationType) []byte {
	id := w.org(name)
	w.k.Term(id, vocabkey.PropertyOrganizationType, string(typ))
	return id
}

// household adds a canonical organization of the product's household type.
func (w *kinWorld) household(name string) []byte {
	return w.typedOrg(name, vocabkey.OrganizationHousehold)
}

// datesOf files each date under its property key on the entity.
func (w *kinWorld) datesOf(id []byte, dates map[string]datevalue.Value) {
	keys := make([]string, 0, len(dates))
	for k := range dates {
		keys = append(keys, k)
	}
	sort.Strings(keys)
	for _, k := range keys {
		w.k.Date(id, k, dates[k])
	}
}

// memberOf files the person as a member of the organization, dated by the
// property keys of dates (date, start_date, end_date, as_of).
func (w *kinWorld) memberOf(person, org []byte, dates map[string]datevalue.Value) []byte {
	m := w.k.Membership(person, org, "member")
	w.datesOf(m, dates)
	return m
}

// orgEvent adds an event the organization took part in.
func (w *kinWorld) orgEvent(org []byte, name string, typ vocabkey.EventType, dates map[string]datevalue.Value) []byte {
	id := w.k.Event(typ)
	w.names[string(id)] = name
	w.datesOf(id, dates)
	w.k.OrganizationParticipation(org, id)
	return id
}

// viaLine writes a row as Event or Event[Org,Org] for a via row.
func (w *kinWorld) viaLine(r persondetail.PersonEvent) string {
	if len(r.Via) == 0 {
		return w.name(r.Event)
	}
	var orgs []string
	for _, o := range r.Via {
		orgs = append(orgs, w.name(o))
	}
	return w.name(r.Event) + "[" + strings.Join(orgs, ",") + "]"
}

func (w *kinWorld) viaLines(id []byte) []string {
	w.t.Helper()
	rows, _ := w.events(id)
	var out []string
	for _, r := range rows {
		out = append(out, w.viaLine(r))
	}
	return out
}

func on(year int) map[string]datevalue.Value {
	return map[string]datevalue.Value{vocabkey.PropertyDate: *datevaluetest.YMD(year, 0, 0)}
}

func asOf(year int) map[string]datevalue.Value {
	return map[string]datevalue.Value{vocabkey.PropertyAsOf: *datevaluetest.YMD(year, 0, 0)}
}

func between(from, to int) map[string]datevalue.Value {
	return map[string]datevalue.Value{
		vocabkey.PropertyStartDate: *datevaluetest.YMD(from, 0, 0),
		vocabkey.PropertyEndDate:   *datevaluetest.YMD(to, 0, 0),
	}
}

// lived gives the person a dated birth, and a dated death when death is not zero.
func (w *kinWorld) lived(p []byte, born, died int) {
	b := w.event("Birth", vocabkey.EventBirth, born)
	w.k.Join(p, b, "subject")
	if died != 0 {
		d := w.event("Death", vocabkey.EventDeath, died)
		w.k.Join(p, d, "subject")
	}
}

// viaPeople writes every row's participants as Name:roles, in order.
func (w *kinWorld) viaPeople(id []byte) []string {
	w.t.Helper()
	var out []string
	rows, _ := w.events(id)
	for _, r := range rows {
		for _, p := range r.Participants {
			out = append(out, w.name(p.ID)+":"+keys(p.Roles))
		}
	}
	return out
}

func TestPersonEventsViaOrganization(t *testing.T) {
	residence := vocabkey.EventType("residence")
	war := vocabkey.EventType("travel")
	t.Run("AC-1.1 a membership as of a year reaches from birth", func(t *testing.T) {
		w := newKinWorld(t)
		mary, h := w.person("Mary"), w.org("H")
		w.lived(mary, 1905, 0)
		w.memberOf(mary, h, asOf(1911))
		w.orgEvent(h, "R1901", residence, on(1901))
		w.orgEvent(h, "R1911", residence, on(1911))
		if got, want := w.viaLines(mary), []string{"Birth", "R1911[H]"}; !reflect.DeepEqual(got, want) {
			t.Fatalf("got %v, want %v", got, want)
		}
	})
	t.Run("AC-1.2 an undated membership is the whole life", func(t *testing.T) {
		w := newKinWorld(t)
		john, af := w.person("John"), w.org("Air Force")
		w.lived(john, 1895, 1970)
		w.memberOf(john, af, nil)
		w.orgEvent(af, "WWI", war, between(1914, 1918))
		w.orgEvent(af, "WWII", war, between(1939, 1945))
		w.orgEvent(af, "E1990", residence, on(1990))
		want := []string{"Birth", "WWI[Air Force]", "WWII[Air Force]", "Death"}
		if got := w.viaLines(john); !reflect.DeepEqual(got, want) {
			t.Fatalf("got %v, want %v", got, want)
		}
	})
	t.Run("AC-1.3 a dated membership reaches only its window", func(t *testing.T) {
		w := newKinWorld(t)
		john, af := w.person("John"), w.org("Air Force")
		w.lived(john, 1895, 1970)
		w.memberOf(john, af, between(1917, 1919))
		w.orgEvent(af, "WWI", war, between(1914, 1918))
		w.orgEvent(af, "WWII", war, between(1939, 1945))
		if got, want := w.viaLines(john), []string{"Birth", "WWI[Air Force]", "Death"}; !reflect.DeepEqual(got, want) {
			t.Fatalf("got %v, want %v", got, want)
		}
	})
	t.Run("AC-1.4 an own event an organization reaches keeps the roles and gains the via and members", func(t *testing.T) {
		w := newKinWorld(t)
		mary, john, anne, h := w.person("Mary"), w.person("John"), w.person("Anne"), w.household("H")
		w.lived(mary, 1905, 0)
		w.memberOf(mary, h, asOf(1911))
		w.memberOf(john, h, nil)
		w.memberOf(anne, h, nil)
		r := w.orgEvent(h, "R1911", residence, on(1911))
		w.k.Join(mary, r, "subject")
		w.k.Join(john, r, "witness")
		rows, _ := w.events(mary)
		if len(rows) != 2 || !bytes.Equal(rows[1].Event, r) || keys(rows[1].Roles) != "subject" || len(rows[1].Via) != 1 || !bytes.Equal(rows[1].Via[0], h) {
			t.Fatalf("rows %+v", rows)
		}
		if got, want := w.viaPeople(mary), []string{"John:witness", "Anne:member"}; !reflect.DeepEqual(got, want) {
			t.Fatalf("got %v, want %v", got, want)
		}
	})
	t.Run("AC-1.4 an own event the window does not reach has no via and no members", func(t *testing.T) {
		w := newKinWorld(t)
		mary, john, h := w.person("Mary"), w.person("John"), w.org("H")
		w.memberOf(mary, h, between(1900, 1920))
		w.memberOf(john, h, nil)
		r := w.orgEvent(h, "R1930", residence, on(1930))
		w.k.Join(mary, r, "subject")
		rows, _ := w.events(mary)
		if len(rows) != 1 || keys(rows[0].Roles) != "subject" || len(rows[0].Via) != 0 || len(rows[0].Participants) != 0 {
			t.Fatalf("rows %+v", rows)
		}
	})
	t.Run("an own event no organization took part in is unchanged", func(t *testing.T) {
		w := newKinWorld(t)
		mary, h := w.person("Mary"), w.org("H")
		w.memberOf(mary, h, nil)
		r := w.event("R1911", residence, 1911)
		w.k.Join(mary, r, "subject")
		rows, _ := w.events(mary)
		if len(rows) != 1 || keys(rows[0].Roles) != "subject" || len(rows[0].Via) != 0 || len(rows[0].Participants) != 0 {
			t.Fatalf("rows %+v", rows)
		}
	})
	t.Run("AC-1.5 each organization once, in Affiliations order", func(t *testing.T) {
		w := newKinWorld(t)
		mary, h, c := w.person("Mary"), w.org("Alpha household"), w.org("Beta church")
		w.memberOf(mary, c, asOf(1911))
		w.memberOf(mary, h, asOf(1911))
		r := w.orgEvent(h, "R1911", residence, on(1911))
		w.k.OrganizationParticipation(c, r)
		if got, want := w.viaLines(mary), []string{"R1911[Alpha household,Beta church]"}; !reflect.DeepEqual(got, want) {
			t.Fatalf("got %v, want %v", got, want)
		}
	})
	t.Run("AC-1.6 an undated event always passes", func(t *testing.T) {
		w := newKinWorld(t)
		mary, h := w.person("Mary"), w.org("H")
		w.memberOf(mary, h, between(1910, 1912))
		w.orgEvent(h, "U", residence, nil)
		if got, want := w.viaLines(mary), []string{"U[H]"}; !reflect.DeepEqual(got, want) {
			t.Fatalf("got %v, want %v", got, want)
		}
	})
	t.Run("AC-1.7 two memberships in one organization list it once", func(t *testing.T) {
		w := newKinWorld(t)
		mary, h := w.person("Mary"), w.org("H")
		w.lived(mary, 1905, 0)
		w.memberOf(mary, h, asOf(1911))
		w.memberOf(mary, h, map[string]datevalue.Value{vocabkey.PropertyEndDate: *datevaluetest.YMD(1900, 0, 0)})
		w.orgEvent(h, "R1911", residence, on(1911))
		if got, want := w.viaLines(mary), []string{"Birth", "R1911[H]"}; !reflect.DeepEqual(got, want) {
			t.Fatalf("got %v, want %v", got, want)
		}
	})
	t.Run("a via row lists the organization's other members at the time", func(t *testing.T) {
		w := newKinWorld(t)
		w.userTerm("membership_role", "lodger", "Lodger")
		mary, john, anne, bob, h := w.person("Mary"), w.person("John"), w.person("Anne"), w.person("Bob"), w.household("H")
		w.lived(mary, 1905, 0)
		w.memberOf(mary, h, asOf(1911))
		w.memberOf(john, h, asOf(1911))
		w.k.Membership(anne, h, "lodger")
		w.datesOf(w.k.Membership(bob, h, "member"), between(1920, 1930))
		w.orgEvent(h, "R1911", residence, on(1911))
		got := w.viaPeople(mary)
		if want := []string{"Anne:lodger", "John:member"}; !reflect.DeepEqual(got, want) {
			t.Fatalf("got %v, want %v", got, want)
		}
	})
	t.Run("only a household lists its other members", func(t *testing.T) {
		cases := []struct {
			name string
			org  func(w *kinWorld) []byte
			want []string
		}{
			{"military", func(w *kinWorld) []byte { return w.typedOrg("RCAF", "military") }, []string{"Bob:witness"}},
			{"no type", func(w *kinWorld) []byte { return w.org("RCAF") }, []string{"Bob:witness"}},
			{"household", func(w *kinWorld) []byte { return w.household("RCAF") }, []string{"Bob:witness", "Carl:member", "Ed:member"}},
		}
		for _, tc := range cases {
			t.Run(tc.name, func(t *testing.T) {
				w := newKinWorld(t)
				john, carl, ed, anne, bob := w.person("John"), w.person("Carl"), w.person("Ed"), w.person("Anne"), w.person("Bob")
				rcaf := tc.org(w)
				w.lived(john, 1895, 1970)
				w.lived(carl, 1900, 1980)
				w.lived(anne, 1950, 0)
				for _, p := range [][]byte{john, carl, ed, anne} {
					w.memberOf(p, rcaf, nil)
				}
				wwii := w.orgEvent(rcaf, "WWII", war, between(1939, 1945))
				w.k.Join(bob, wwii, "witness")
				if got := w.viaPeople(john); !reflect.DeepEqual(got, tc.want) {
					t.Fatalf("got %v, want %v", got, tc.want)
				}
			})
		}
	})
	t.Run("a member who also took part keeps their direct roles, once", func(t *testing.T) {
		w := newKinWorld(t)
		mary, john, h := w.person("Mary"), w.person("John"), w.household("H")
		w.lived(mary, 1905, 0)
		w.memberOf(mary, h, asOf(1911))
		w.memberOf(john, h, nil)
		r := w.orgEvent(h, "R1911", residence, on(1911))
		w.k.Join(john, r, "witness")
		if got, want := w.viaPeople(mary), []string{"John:witness"}; !reflect.DeepEqual(got, want) {
			t.Fatalf("got %v, want %v", got, want)
		}
	})
	t.Run("a row via two organizations lists each member once, direct participants first", func(t *testing.T) {
		w := newKinWorld(t)
		mary, anne, john, zed, a, b := w.person("Mary"), w.person("Anne"), w.person("John"), w.person("Zed"), w.household("Alpha"), w.household("Beta")
		w.lived(mary, 1905, 0)
		w.memberOf(mary, a, asOf(1911))
		w.memberOf(mary, b, asOf(1911))
		w.memberOf(anne, a, nil)
		w.memberOf(anne, b, nil)
		w.memberOf(john, b, nil)
		r := w.orgEvent(a, "R1911", residence, on(1911))
		w.k.OrganizationParticipation(b, r)
		w.k.Join(zed, r, "witness")
		if got, want := w.viaPeople(mary), []string{"Zed:witness", "Anne:member", "John:member"}; !reflect.DeepEqual(got, want) {
			t.Fatalf("got %v, want %v", got, want)
		}
	})
	t.Run("members of one role list in Persons-list order, not filing order", func(t *testing.T) {
		w := newKinWorld(t)
		mary, zoe, bob, anne, h := w.person("Mary"), w.person("Zoe"), w.person("Bob"), w.person("Anne"), w.household("H")
		w.lived(mary, 1905, 0)
		w.memberOf(mary, h, asOf(1911))
		w.memberOf(zoe, h, nil)
		w.memberOf(bob, h, nil)
		w.memberOf(anne, h, nil)
		// Zoe is also a direct participant of another row, so the plain read holds her too.
		own := w.event("O1906", residence, 1906)
		w.k.Join(mary, own, "subject")
		w.k.Join(zoe, own, "witness")
		w.orgEvent(h, "R1911", residence, on(1911))
		tl, _ := w.timeline(mary)
		var got []string
		for _, r := range tl.Events {
			if len(r.Via) == 0 {
				continue
			}
			for _, p := range r.Participants {
				got = append(got, w.name(p.ID))
			}
		}
		// The test people have no names, so the Persons list orders them by ref.
		listed, err := conclusionsummaries.PersonsByIDs(w.c, [][]byte{zoe, bob, anne})
		if err != nil {
			t.Fatal(err)
		}
		var want []string
		for _, p := range listed {
			want = append(want, w.name(p.Entity.ID))
		}
		if !reflect.DeepEqual(got, want) {
			t.Fatalf("got %v, want %v", got, want)
		}
	})
	t.Run("an about date is read at its widest and drawn as written", func(t *testing.T) {
		w := newKinWorld(t)
		mary, h := w.person("Mary"), w.org("H")
		w.lived(mary, 1905, 0)
		w.memberOf(mary, h, asOf(1911))
		w.orgEvent(h, "R1904", residence, map[string]datevalue.Value{vocabkey.PropertyDate: *datevaluetest.About(1904, 0, 0)})
		tl, _ := w.timeline(mary)
		if got, want := eventOrder(w, tl.Events), []string{"R1904", "Birth"}; !reflect.DeepEqual(got, want) {
			t.Fatalf("order %v, want %v", got, want)
		}
		if tl.Events[0].Span == nil || tl.Events[0].Span.From < 1903.9 || tl.Events[0].Span.From > 1904.1 {
			t.Fatalf("span %+v", tl.Events[0].Span)
		}
	})
	t.Run("via rows sort with the person's own", func(t *testing.T) {
		w := newKinWorld(t)
		mary, h := w.person("Mary"), w.org("H")
		w.memberOf(mary, h, nil)
		for _, y := range []int{1910, 1930} {
			e := w.event(fmt.Sprintf("O%d", y), residence, y)
			w.k.Join(mary, e, "subject")
		}
		w.orgEvent(h, "V1905", residence, on(1905))
		w.orgEvent(h, "V1920", residence, on(1920))
		if got, want := eventOrder(w, mustRows(w.events(mary))), []string{"V1905", "O1910", "V1920", "O1930"}; !reflect.DeepEqual(got, want) {
			t.Fatalf("order %v, want %v", got, want)
		}
	})
	t.Run("a provisional organization has no via rows", func(t *testing.T) {
		w := newKinWorld(t)
		mary, h := w.person("Mary"), w.org("H")
		w.memberOf(mary, h, nil)
		w.orgEvent(h, "R", residence, on(1911))
		w.k.Provisional(h)
		w.k.Commit(h)
		w.expectEvents(mary)
	})
	t.Run("a provisional participation has no row", func(t *testing.T) {
		w := newKinWorld(t)
		mary, h := w.person("Mary"), w.org("H")
		w.memberOf(mary, h, nil)
		r := w.orgEvent(h, "R", residence, on(1911))
		p := w.k.OrganizationParticipation(h, w.event("Q", residence, 1912))
		w.k.Provisional(p)
		w.k.Commit(p)
		if got, want := w.viaLines(mary), []string{"R[H]"}; !reflect.DeepEqual(got, want) {
			t.Fatalf("got %v, want %v (%x)", got, want, r)
		}
	})
	t.Run("a merged organization has no via rows", func(t *testing.T) {
		w := newKinWorld(t)
		mary, h, into := w.person("Mary"), w.org("H"), w.org("Into")
		w.memberOf(mary, h, nil)
		w.orgEvent(h, "R", residence, on(1911))
		w.k.Merge(h, into)
		w.k.Commit(h, into)
		w.expectEvents(mary)
	})
	t.Run("a via row alone is a timeline and places no markers", func(t *testing.T) {
		w := newKinWorld(t)
		mary, h := w.person("Mary"), w.org("H")
		w.memberOf(mary, h, nil)
		w.orgEvent(h, "R", residence, on(1911))
		tl, _ := w.timeline(mary)
		if len(tl.Events) != 1 || tl.Birth.Event != nil || tl.Death.Event != nil {
			t.Fatalf("timeline %+v", tl)
		}
	})
	t.Run("AC-1.8 row anatomy", func(t *testing.T) {
		w := newKinWorld(t)
		mary, anne, h := w.person("Mary"), w.person("Anne"), w.org("H")
		w.lived(mary, 1905, 0)
		w.memberOf(mary, h, asOf(1911))
		r := w.orgEvent(h, "R1911", residence, on(1911))
		w.k.Join(anne, r, "subject")
		rows, _ := w.events(mary)
		var row persondetail.PersonEvent
		for _, x := range rows {
			if bytes.Equal(x.Event, r) {
				row = x
			}
		}
		if len(row.Roles) != 0 || len(row.Participants) != 1 || !bytes.Equal(row.Participants[0].ID, anne) ||
			row.Age == nil || row.Age.Lo != 5 || row.Age.Hi != 6 || row.Span == nil {
			t.Fatalf("row %+v", row)
		}
	})
}

func mustRows(rows []persondetail.PersonEvent, _ conclusionsummaries.Summaries) []persondetail.PersonEvent {
	return rows
}

// located gives an event its own Place.
func (w *kinWorld) located(event []byte) {
	w.k.Location(event, w.k.Entity("place"))
}

// guest adds a co-participant of the event: a person with a dated birth at a
// Place.
func (w *kinWorld) guest(event []byte, name string, year int) {
	g := w.person(name)
	b, _ := w.k.Birth(g, nil, nil)
	w.k.Date(b, vocabkey.PropertyDate, *datevaluetest.YMD(year, 0, 0))
	w.located(b)
	w.k.Join(g, event, "subject")
}

func TestPersonEventsQueryCount(t *testing.T) {
	t.Run("AC-2.1", func(t *testing.T) {
		w := newKinWorld(t)
		pat, ned := w.person("Pat"), w.person("Ned")
		b1 := w.event("B1", vocabkey.EventBirth, 1820)
		w.k.Join(pat, b1, "subject")
		u := w.event("U", vocabkey.EventBurial, 1890)
		w.k.Join(ned, u, "subject")
		w.k.Join(pat, u, "witness")
		firstIn, secondIn := w.c.Graph().PageInputs(), w.c.Graph().PageInputs()
		firstTL, _, err := persondetail.PersonEvents(w.c, pat, firstIn)
		if err != nil {
			t.Fatal(err)
		}
		var queries int
		w.c.Graph().SetQueryCounterForTest(func() { queries++ })
		secondTL, _, err := persondetail.PersonEvents(w.c, pat, secondIn)
		if err != nil {
			t.Fatal(err)
		}
		first, second := firstTL.Events, secondTL.Events
		if queries != 0 {
			t.Fatalf("a second read issued %d graph queries", queries)
		}
		if len(first) != 2 || !reflect.DeepEqual(first, second) {
			t.Fatalf("second read differs:\n%v\n%v", first, second)
		}
		h1, g1, s1 := firstIn.Lists()
		h2, g2, s2 := secondIn.Lists()
		if !reflect.DeepEqual(h1, h2) || !reflect.DeepEqual(g1, g2) || !reflect.DeepEqual(s1, s2) {
			t.Fatalf("the warm read's inputs differ from the first's:\n%x\n%x", h1, h2)
		}
	})
	t.Run("AC-2.2", func(t *testing.T) {
		count := func(events, perEvent, residence int) int {
			w := newKinWorld(t)
			pat := w.person("Pat")
			for i := 0; i < events; i++ {
				e := w.event(fmt.Sprintf("E%d", i), vocabkey.EventType("residence"), 1800+i)
				w.k.Join(pat, e, "subject")
				w.located(e)
				n := perEvent
				if i == 0 {
					n = residence
				}
				for j := 0; j < n; j++ {
					w.guest(e, fmt.Sprintf("G%d.%d", i, j), 1750+j)
				}
			}
			var queries int
			w.c.Graph().SetQueryCounterForTest(func() { queries++ })
			rows, _ := w.events(pat)
			if len(rows) != events {
				t.Fatalf("%d rows, want %d", len(rows), events)
			}
			return queries
		}
		a, b := count(1, 1, 1), count(12, 3, 41)
		if a == 0 || a != b {
			t.Fatalf("queries: small timeline %d, large timeline %d", a, b)
		}
	})
	t.Run("organization events", func(t *testing.T) {
		count := func(events int) int {
			w := newKinWorld(t)
			pat, h := w.person("Pat"), w.org("H")
			w.lived(pat, 1895, 1970)
			w.memberOf(pat, h, nil)
			w.k.Bulk(func() {
				for i := 0; i < events; i++ {
					w.orgEvent(h, fmt.Sprintf("E%d", i), vocabkey.EventType("residence"), on(1880+i))
				}
			})
			w.k.Commit(h)
			var queries int
			w.c.Graph().SetQueryCounterForTest(func() { queries++ })
			rows, _ := w.events(pat)
			if events > 1 && len(rows) <= 2 {
				t.Fatalf("%d rows: no organization event shown", len(rows))
			}
			return queries
		}
		// Loads go in batches of sqlbatch.Size ids, so counts are equal within the
		// same number of batches: they grow with batches, never with events.
		a, b := count(1), count(100)
		if a == 0 || a != b {
			t.Fatalf("queries: one organization event %d, 100 events %d", a, b)
		}
		// 300 and 400 events each load their 2 ids apiece in two sqlbatch.Size batches.
		c3, c4 := count(300), count(400)
		if c3 == 0 || c3 != c4 {
			t.Fatalf("queries: 300 organization events %d, 400 events %d", c3, c4)
		}
	})
	t.Run("organization members", func(t *testing.T) {
		count := func(members int) int {
			w := newKinWorld(t)
			pat, h := w.person("Pat"), w.household("H")
			w.lived(pat, 1895, 1970)
			w.memberOf(pat, h, nil)
			w.k.Bulk(func() {
				for i := 0; i < members; i++ {
					w.memberOf(w.person(fmt.Sprintf("M%d", i)), h, nil)
				}
				w.orgEvent(h, "R", vocabkey.EventType("residence"), on(1900))
			})
			w.k.Commit(h)
			var queries int
			w.c.Graph().SetQueryCounterForTest(func() { queries++ })
			rows, _ := w.events(pat)
			shown := 0
			for _, r := range rows {
				if len(r.Via) > 0 {
					shown = len(r.Participants)
				}
			}
			if shown != members {
				t.Fatalf("the via row lists %d members, want %d", shown, members)
			}
			return queries
		}
		if a, b := count(1), count(40); a == 0 || a != b {
			t.Fatalf("queries: 1 member %d, 40 members %d", a, b)
		}
	})
	t.Run("AC-2.3", func(t *testing.T) {
		w := newKinWorld(t)
		pat := w.person("Pat")
		b1 := w.event("B1", vocabkey.EventBirth, 1820)
		w.k.Join(pat, b1, "subject")
		w.expectEvents(pat, "B1(subject;)")
		e := w.event("W", vocabkey.EventBurial, 1890)
		j := w.k.Join(pat, e, "witness")
		w.k.Commit(pat, e, j)
		w.expectEvents(pat, "B1(subject;)", "W(witness;)")
	})
}

func TestPersonEventsLifeline(t *testing.T) {
	type markers struct {
		birthEvent []byte
		birth      *persondetail.MarkerPlace
		deathEvent []byte
		death      *persondetail.MarkerPlace
	}
	before, after, samePlace := persondetail.MarkerBefore, persondetail.MarkerAfter, persondetail.SameMarkerPlace
	check := func(t *testing.T, w *kinWorld, pat []byte, want markers) persondetail.Timeline {
		t.Helper()
		tl, summaries := w.timeline(pat)
		for _, c := range []struct {
			name      string
			got, want []byte
		}{
			{"birth.event", tl.Birth.Event, want.birthEvent},
			{"death.event", tl.Death.Event, want.deathEvent},
		} {
			if !bytes.Equal(c.got, c.want) {
				t.Errorf("%s = %q, want %q", c.name, w.name(c.got), w.name(c.want))
			}
		}
		for name, c := range map[string]struct{ got, want *persondetail.MarkerPlace }{
			"birth": {tl.Birth.Place, want.birth}, "death": {tl.Death.Place, want.death},
		} {
			if !samePlace(c.got, c.want) {
				t.Errorf("%s place = %+v, want %+v", name, c.got, c.want)
			}
		}
		// The recorded markers are the header's.
		me, ok := summaries.Person(pat)
		if !ok {
			t.Fatal("no summary for the person")
		}
		for name, c := range map[string]struct {
			got  []byte
			pick *canonicalentities.Entity
		}{"birth": {tl.Birth.Event, me.Birth.Event}, "death": {tl.Death.Event, me.Death.Event}} {
			if len(c.got) > 0 && (c.pick == nil || !bytes.Equal(c.got, c.pick.ID)) {
				t.Errorf("%s marker is not the header's pick", name)
			}
		}
		return tl
	}
	t.Run("AC-2.1", func(t *testing.T) {
		w := newKinWorld(t)
		pat := w.person("Pat")
		b := w.event("B", vocabkey.EventBirth, 1820)
		c := w.event("C", vocabkey.EventType("residence"), 1851)
		d := w.event("D", vocabkey.EventDeath, 1888)
		u := w.event("U", vocabkey.EventBurial, 1890)
		for _, e := range [][]byte{b, c, d, u} {
			w.k.Join(pat, e, "subject")
		}
		check(t, w, pat, markers{birthEvent: b, deathEvent: d})
	})
	t.Run("AC-2.2", func(t *testing.T) {
		w := newKinWorld(t)
		pat := w.person("Pat")
		c := w.event("C", vocabkey.EventType("residence"), 1835)
		m := w.event("M", vocabkey.EventMarriage, 1840)
		w.k.Join(pat, c, "subject")
		w.k.Join(pat, m, "subject")
		check(t, w, pat, markers{birth: before(c), death: after(m)})
	})
	t.Run("AC-2.3", func(t *testing.T) {
		w := newKinWorld(t)
		pat := w.person("Pat")
		c := w.event("C", vocabkey.EventType("residence"), 1875)
		f := w.event("F", vocabkey.EventFuneral, 1880)
		w.k.Join(pat, c, "subject")
		w.k.Join(pat, f, "subject")
		check(t, w, pat, markers{birth: before(c), death: before(f)})
	})
	t.Run("AC-2.4", func(t *testing.T) {
		w := newKinWorld(t)
		pat := w.person("Pat")
		r := w.event("R", vocabkey.EventType("residence"), 0)
		w.k.Join(pat, r, "subject")
		check(t, w, pat, markers{})
	})
	t.Run("AC-2.5", func(t *testing.T) {
		w := newKinWorld(t)
		pat := w.person("Pat")
		b := w.event("B", vocabkey.EventBirth, 0)
		c := w.event("C", vocabkey.EventType("residence"), 1835)
		w.k.Join(pat, b, "subject")
		w.k.Join(pat, c, "subject")
		check(t, w, pat, markers{birthEvent: b, birth: before(c), death: after(c)})
	})
	t.Run("AC-2.6", func(t *testing.T) {
		w := newKinWorld(t)
		pat := w.person("Pat")
		b1 := w.event("B1", vocabkey.EventBirth, 1820)
		b2 := w.event("B2", vocabkey.EventBirth, 1822)
		w.k.Join(pat, b2, "subject")
		w.k.Join(pat, b1, "subject")
		check(t, w, pat, markers{birthEvent: b1, death: after(b2)})
	})
	t.Run("a researcher's burial term is not the product's", func(t *testing.T) {
		w := newKinWorld(t)
		pat := w.person("Pat")
		c := w.event("C", vocabkey.EventType("residence"), 1851)
		d := w.event("D", vocabkey.EventDeath, 0)
		u := w.k.Entity("event")
		w.names[string(u)] = "U"
		w.k.UserTerm(u, vocabkey.PropertyEventType, string(vocabkey.EventBurial))
		w.k.Date(u, vocabkey.PropertyDate, *datevaluetest.YMD(1890, 0, 0))
		w.k.CommitVocabulary()
		for _, e := range [][]byte{c, d, u} {
			w.k.Join(pat, e, "subject")
		}
		check(t, w, pat, markers{birth: before(c), deathEvent: d, death: after(u)})
	})
	t.Run("lead birth is an open-start date", func(t *testing.T) {
		w := newKinWorld(t)
		pat := w.person("Pat")
		beforeBirth := w.eventOn("Before", vocabkey.EventBirth, datevaluetest.Before(1820, 0, 0))
		later := w.event("Later", vocabkey.EventBirth, 1825)
		w.k.Join(pat, later, "subject")
		w.k.Join(pat, beforeBirth, "subject")
		tl := check(t, w, pat, markers{birthEvent: beforeBirth, death: after(later)})
		if tl.Events[0].Span == nil || !tl.Events[0].Span.OpenStart {
			t.Errorf("first row span %+v", tl.Events[0].Span)
		}
	})
	t.Run("provisional earlier birth and accepted later birth", func(t *testing.T) {
		w := newKinWorld(t)
		pat := w.person("Pat")
		early := w.event("Early", vocabkey.EventBirth, 1818)
		b := w.event("B", vocabkey.EventBirth, 1820)
		dEarly := w.event("DEarly", vocabkey.EventDeath, 1880)
		d := w.event("D", vocabkey.EventDeath, 1888)
		for _, e := range [][]byte{early, b, dEarly, d} {
			w.k.Join(pat, e, "subject")
		}
		w.k.Provisional(early)
		w.k.Provisional(dEarly)
		w.k.Commit(early, dEarly)
		check(t, w, pat, markers{birthEvent: b, deathEvent: d})
	})
	t.Run("AC-2.7", func(t *testing.T) {
		w := newKinWorld(t)
		pat, kid := w.person("Pat"), w.person("Kid")
		b := w.event("B", vocabkey.EventBirth, 1850)
		w.k.Join(kid, b, "subject")
		w.k.Join(pat, b, "witness")
		check(t, w, pat, markers{birth: before(b), death: after(b)})
	})
	t.Run("AC-2.8", func(t *testing.T) {
		w := newKinWorld(t)
		pat := w.person("Pat")
		d := w.event("D", vocabkey.EventDeath, 1888)
		c := w.event("C", vocabkey.EventType("residence"), 1890)
		w.k.Join(pat, d, "subject")
		w.k.Join(pat, c, "subject")
		tl := check(t, w, pat, markers{deathEvent: d, birth: before(d)})
		if tl.Events[1].Span == nil || tl.Events[1].Span.From != 1890 {
			t.Errorf("residence span %+v", tl.Events[1].Span)
		}
	})
	t.Run("as-ofs span the lifeline (S16-42 AC-2.2, AC-2.3)", func(t *testing.T) {
		w := newKinWorld(t)
		pat := w.person("Pat")
		b := w.eventOn("B", vocabkey.EventBirth, datevaluetest.YMD(1955, 0, 0))
		r := w.event("R", vocabkey.EventType("residence"), 0)
		w.k.Date(r, vocabkey.PropertyAsOf, *datevaluetest.YMD(1990, 0, 0))
		w.k.Date(r, vocabkey.PropertyAsOf, *datevaluetest.YMD(2015, 0, 0))
		s := w.event("S", vocabkey.EventType("residence"), 0)
		w.k.Date(s, vocabkey.PropertyStartDate, *datevaluetest.YMD(1985, 0, 0))
		w.k.Date(s, vocabkey.PropertyAsOf, *datevaluetest.YMD(1990, 0, 0))
		w.k.Date(s, vocabkey.PropertyAsOf, *datevaluetest.YMD(2015, 0, 0))
		for _, e := range [][]byte{b, r, s} {
			w.k.Join(pat, e, "subject")
		}
		rows, _ := w.events(pat)
		got := map[string]persondetail.PersonEvent{}
		for _, row := range rows {
			got[w.name(row.Event)] = row
		}
		if sp := got["R"].Span; sp == nil || sp.From != 1990 || sp.To != 2016 || !sp.OpenStart || !sp.OpenEnd {
			t.Errorf("R span %+v, want 1990 to 2016 open both sides", sp)
		}
		if a := got["R"].Age; a == nil || a.Lo != 34 || a.Hi != 60 {
			t.Errorf("R age %+v, want 34 to 60", a)
		}
		if sp := got["S"].Span; sp == nil || sp.From != 1985 || sp.To != 2016 || sp.OpenStart || !sp.OpenEnd {
			t.Errorf("S span %+v, want 1985 to 2016 open at the end", sp)
		}
	})
	t.Run("a span over the birth sorts after it (S16-42 AC-2.2)", func(t *testing.T) {
		for name, dates := range map[string][]struct {
			prop string
			year int
		}{
			"start and end": {{vocabkey.PropertyStartDate, 1950}, {vocabkey.PropertyEndDate, 1970}},
			"as-ofs":        {{vocabkey.PropertyAsOf, 1950}, {vocabkey.PropertyAsOf, 1970}},
		} {
			w := newKinWorld(t)
			pat := w.person("Pat")
			b := w.eventOn("B", vocabkey.EventBirth, datevaluetest.YMD(1955, 0, 0))
			r := w.event("R", vocabkey.EventType("residence"), 0)
			for _, d := range dates {
				w.k.Date(r, d.prop, *datevaluetest.YMD(d.year, 0, 0))
			}
			w.k.Join(pat, b, "subject")
			w.k.Join(pat, r, "subject")
			rows, _ := w.events(pat)
			// The span's Days cover 1950 to 1970, so the birth in 1955 sorts first.
			if got, want := eventOrder(w, rows), []string{"B", "R"}; !reflect.DeepEqual(got, want) {
				t.Errorf("%s: order %v, want %v", name, got, want)
			}
		}
	})
	t.Run("AC-2.9", func(t *testing.T) {
		w := newKinWorld(t)
		pat := w.person("Pat")
		b := w.event("B", vocabkey.EventBirth, 1820)
		c := w.event("C", vocabkey.EventType("residence"), 1851)
		w.k.Join(pat, b, "subject")
		w.k.Join(pat, c, "subject")
		w.k.Provisional(b)
		w.k.Commit(b)
		tl, summaries := w.timeline(pat)
		if len(tl.Birth.Event) != 0 || !samePlace(tl.Birth.Place, before(c)) {
			t.Fatalf("birth marker %+v, want a placeholder before the residence", tl.Birth)
		}
		if me, _ := summaries.Person(pat); me.Birth.Event != nil {
			t.Fatal("the header names the non-canonical birth")
		}
	})
	order := func(t *testing.T, w *kinWorld, tl persondetail.Timeline, want ...string) {
		t.Helper()
		if got := eventOrder(w, tl.Events); !reflect.DeepEqual(got, want) {
			t.Errorf("order %v, want %v", got, want)
		}
	}
	t.Run("AC-4.1 the dogfood case", func(t *testing.T) {
		w := newKinWorld(t)
		pat := w.person("Pat")
		d := w.eventOn("D", vocabkey.EventDeath, datevaluetest.YMD(2011, 3, 29))
		u := w.eventOn("U", vocabkey.EventBurial, datevaluetest.About(2011, 0, 0))
		f := w.eventOn("F", vocabkey.EventFuneral, datevaluetest.After(2011, 3, 29))
		for _, e := range [][]byte{d, u, f} {
			w.k.Join(pat, e, "subject")
		}
		tl := check(t, w, pat, markers{birth: before(d), deathEvent: d})
		order(t, w, tl, "D", "F", "U")
	})
	t.Run("AC-4.2 a burial before the death", func(t *testing.T) {
		w := newKinWorld(t)
		pat := w.person("Pat")
		d := w.eventOn("D", vocabkey.EventDeath, datevaluetest.YMD(2011, 3, 29))
		u := w.eventOn("U", vocabkey.EventBurial, datevaluetest.YMD(1990, 0, 0))
		w.k.Join(pat, d, "subject")
		w.k.Join(pat, u, "subject")
		tl := check(t, w, pat, markers{birth: before(u), deathEvent: d})
		order(t, w, tl, "U", "D")
	})
	t.Run("AC-4.4 no death", func(t *testing.T) {
		w := newKinWorld(t)
		pat := w.person("Pat")
		u := w.eventOn("U", vocabkey.EventBurial, datevaluetest.About(2011, 0, 0))
		f := w.eventOn("F", vocabkey.EventFuneral, datevaluetest.After(2011, 3, 29))
		w.k.Join(pat, u, "subject")
		w.k.Join(pat, f, "subject")
		tl := check(t, w, pat, markers{birth: before(f), death: before(f)})
		order(t, w, tl, "F", "U")
	})
	t.Run("AC-4.5 a baptism in the birth's year", func(t *testing.T) {
		w := newKinWorld(t)
		pat := w.person("Pat")
		b := w.eventOn("B", vocabkey.EventBirth, datevaluetest.YMD(1850, 3, 12))
		p := w.eventOn("P", vocabkey.EventType("baptism"), datevaluetest.YMD(1850, 0, 0))
		w.k.Join(pat, b, "subject")
		w.k.Join(pat, p, "subject")
		tl := check(t, w, pat, markers{birthEvent: b, death: after(p)})
		order(t, w, tl, "B", "P")
	})
	t.Run("AC-4.6 a witness's burial", func(t *testing.T) {
		w := newKinWorld(t)
		pat := w.person("Pat")
		d := w.eventOn("D", vocabkey.EventDeath, datevaluetest.YMD(2011, 3, 29))
		u := w.eventOn("U", vocabkey.EventBurial, datevaluetest.About(2011, 0, 0))
		w.k.Join(pat, d, "subject")
		w.k.Join(pat, u, "witness")
		tl := check(t, w, pat, markers{birth: before(u), deathEvent: d})
		order(t, w, tl, "U", "D")
	})
}

// TestPersonEventsReadsParticipantsFromRows checks that the Timeline takes each
// event's participants from the event rows it loads: it follows no event's
// participants, leaves a participant with no accepted member out, and labels
// copies of the roles, not the stored rows'.
func TestPersonEventsReadsParticipantsFromRows(t *testing.T) {
	w := newKinWorld(t)
	pat, ned, ghost := w.person("Pat"), w.person("Ned"), w.person("Ghost")
	u := w.event("U", vocabkey.EventBurial, 1890)
	w.k.Join(ned, u, "subject")
	w.k.Join(pat, u, "witness")
	w.k.Join(ghost, u, "witness")
	w.k.Provisional(ghost)
	w.k.Commit(ghost)

	// The first read stores the event rows; the second is the one measured.
	w.expectEvents(pat, "U(witness;Ned:subject)")
	g := w.c.Graph()
	var heard []graphcache.InputKey
	g.SetInputRecorderForTest(func(k graphcache.InputKey) { heard = append(heard, k) })
	defer g.SetInputRecorderForTest(nil)
	w.expectEvents(pat, "U(witness;Ned:subject)")
	for _, k := range heard {
		if k.Bridge == hops.ParticipantsOfEvent.Bridge() && k.Endpoint == hops.ParticipantsOfEvent.From() {
			t.Errorf("the Timeline followed the participants of event %x", k.ID)
		}
	}

	rows, err := conclusionsummaries.EventsByIDs(w.c, [][]byte{u})
	if err != nil || len(rows) != 1 {
		t.Fatalf("event rows %d, err %v", len(rows), err)
	}
	if len(rows[0].Participants) != 3 {
		t.Fatalf("the event row lists %d participants, want all 3", len(rows[0].Participants))
	}
	for _, p := range rows[0].Participants {
		for _, r := range p.Roles {
			if r.Label != "" {
				t.Errorf("the stored row's role %q was labelled %q by the Timeline", r.Key, r.Label)
			}
		}
	}
}

// TestPersonEventsFollowsParticipationWrites: the Timeline reads participants
// from the stored event row, so a participation written after the row was
// stored must show on the next read (S16-19 CON-2).
func TestPersonEventsFollowsParticipationWrites(t *testing.T) {
	t.Run("a new participant", func(t *testing.T) {
		w := newKinWorld(t)
		pat, ned, zed := w.person("Pat"), w.person("Ned"), w.person("Zed")
		u := w.event("U", vocabkey.EventBurial, 1890)
		w.k.Join(ned, u, "subject")
		w.k.Join(pat, u, "witness")
		w.k.Commit()
		w.expectEvents(pat, "U(witness;Ned:subject)")

		join := w.k.Join(zed, u, "witness")
		w.k.Commit(zed, u, join)
		w.expectEvents(pat, "U(witness;Ned:subject,Zed:witness)")
	})
	t.Run("a changed role", func(t *testing.T) {
		w := newKinWorld(t)
		pat, ned, zed := w.person("Pat"), w.person("Ned"), w.person("Zed")
		u := w.event("U", vocabkey.EventBurial, 1890)
		w.k.Join(ned, u, "subject")
		w.k.Join(pat, u, "witness")
		witness := w.k.Join(zed, u, "witness")
		w.k.Commit()
		w.expectEvents(pat, "U(witness;Ned:subject,Zed:witness)")

		w.k.Remove(witness)
		changed := w.k.Join(zed, u, "informant")
		w.k.Commit(zed, u, witness, changed)
		w.expectEvents(pat, "U(witness;Ned:subject,Zed:informant)")
	})
}

// TestPersonEventsRecordsInputs: the Timeline records the person, each
// participation association of the person, every event they reach and every
// other participant on those events, including a provisional one it does not
// show.
func TestPersonEventsRecordsInputs(t *testing.T) {
	w := newKinWorld(t)
	pat, kid, ned, ghost := w.person("Pat"), w.person("Kid"), w.person("Ned"), w.person("Ghost")
	cs := w.event("CS", vocabkey.EventType("residence"), 1851)
	u := w.event("U", vocabkey.EventBurial, 1890)
	w.k.Join(pat, cs, "subject")
	w.k.Join(kid, cs, "child")
	w.k.Join(ned, u, "subject")
	w.k.Join(pat, u, "witness")
	w.k.Join(ghost, u, "witness")
	w.k.Provisional(ghost)
	w.k.Commit(ghost)
	// An organization Pat belonged to as of 1911: its 1901 event is filtered out
	// and still recorded. The links stand as their ends, not as their ids.
	h := w.org("H")
	w.memberOf(pat, h, asOf(1911))
	r1901 := w.event("R1901", vocabkey.EventType("residence"), 1901)
	r1911 := w.event("R1911", vocabkey.EventType("residence"), 1911)
	w.k.OrganizationParticipation(h, r1901)
	w.k.OrganizationParticipation(h, r1911)

	in := w.c.Graph().PageInputs()
	_, _, err := persondetail.PersonEvents(w.c, pat, in)
	if err != nil {
		t.Fatal(err)
	}
	handles, graphs, srcs := in.Lists()
	holdsIDs(t, "handles", handles, false, pat, cs, u, kid, ned, ghost, h, r1901, r1911)
	if len(graphs) != 0 || len(srcs) != 0 {
		t.Errorf("graphs %x, sources %x: the Timeline shows no records", graphs, srcs)
	}
}
