package promotealign_test

import (
	"bytes"
	"database/sql"
	"fmt"
	"math"
	"math/rand/v2"
	"runtime"
	"sort"
	"strings"
	"testing"
	"time"

	"github.com/Jake-Robins-Studios/provenencia/core/database"
	"github.com/Jake-Robins-Studios/provenencia/core/database/autoreconciler"
	"github.com/Jake-Robins-Studios/provenencia/core/database/canonlinks"
	"github.com/Jake-Robins-Studios/provenencia/core/database/conclusionsummaries"
	"github.com/Jake-Robins-Studios/provenencia/core/database/conclusionsummaries/conclusionsummariestest"
	"github.com/Jake-Robins-Studios/provenencia/core/database/databasetest"
	"github.com/Jake-Robins-Studios/provenencia/core/database/datevalues"
	"github.com/Jake-Robins-Studios/provenencia/core/database/evidencegraphs"
	"github.com/Jake-Robins-Studios/provenencia/core/database/evidencegraphs/evidencegraphstest"
	"github.com/Jake-Robins-Studios/provenencia/core/database/graphcache"
	"github.com/Jake-Robins-Studios/provenencia/core/database/graphcache/graphcachetest"
	"github.com/Jake-Robins-Studios/provenencia/core/database/graphfill"
	"github.com/Jake-Robins-Studios/provenencia/core/database/namealiases"
	"github.com/Jake-Robins-Studios/provenencia/core/database/nameformats"
	"github.com/Jake-Robins-Studios/provenencia/core/database/namevalues"
	"github.com/Jake-Robins-Studios/provenencia/core/database/promotealign"
	"github.com/Jake-Robins-Studios/provenencia/core/database/sources"
	"github.com/Jake-Robins-Studios/provenencia/core/datevalue"
	"github.com/Jake-Robins-Studios/provenencia/core/datevalue/datevaluetest"
	"github.com/Jake-Robins-Studios/provenencia/core/namevalue"
	"github.com/Jake-Robins-Studios/provenencia/core/namevalue/namevaluetest"
	"github.com/Jake-Robins-Studios/provenencia/core/vocabkey"
)

// catalogShape is the catalog bulkCanon writes. City event i is the birth of
// person i when i < Persons, else the death of person i % Persons; city events
// go round-robin over the cities. Town event j is a death of a random person at a
// random town. With Dates, person i is born in 1780 + Rand.IntN(120) and dies
// 20 + Rand.IntN(60) years later, and each event's date comes from fixtureDate.
// Every tenth city and town event also files a second participation, a witness
// or an informant by turns (D-9), and the Subjects go onto graphs of
// bulkGraphSize (100), each with its own Citation (D-8).
type catalogShape struct {
	Persons, Cities, CityEvents, Towns, TownEvents int
	// Households is how many named household organizations bulkCanon writes.
	// Household i (0 <= i < Households) has organization_name "<last word of
	// person (6i mod Persons)'s name> household", organization_type household,
	// and a Membership (role member) from each of persons (6i + j) mod Persons
	// for j from 0 to 5. Households overlap in members past Persons/6.
	Households int
	// HouseholdMembers, when above 6, gives household 0 that many Memberships
	// in all: the six above and one more from each of persons 6 to
	// HouseholdMembers-1 (mod Persons), so one organization has a large fan-out.
	HouseholdMembers int
	Name             func(i int) string
	Rand             *rand.Rand
	Dates            bool
	// AsOfShare is the share of town deaths whose date is written on the as_of
	// Property instead of date. Each is chosen from a stream of its own, so the
	// catalog at 0 is the catalog without the field, byte for byte.
	AsOfShare float64
	// TreeGenerations, when above 0, adds a parent tree of 2^TreeGenerations - 1
	// persons whose root is named TreeRoot: person n has parents 2n and 2n+1,
	// each as a filed parent relationship, and each couple has a marriage with
	// two subject participations. Generations 12 is the tree BenchmarkDerive
	// reads: 8,190 parent links.
	TreeGenerations int
	TreeRoot        string
}

// benchShape is the catalog the reported benchmarks run on: 20k persons and 30k
// events over 5 cities, undated (events 20,000 and up are second births of
// persons 0-9,999, written as deaths).
func benchShape() catalogShape {
	return catalogShape{
		Persons: 20000, Cities: 5, CityEvents: 30000, Name: benchName,
		Rand: rand.New(rand.NewPCG(1, 2)),
	}
}

// largeShape is the catalog TestLargeSourceBudgets runs on (4,000 persons) and
// BenchmarkCacheSizes grows to 16,000: persons persons, one
// city of 6,000 events, 50 towns of 2,000 events, Zipf names, dated, and a
// parent tree of 12 generations whose root is named treeRoot, so a proposal
// that reaches it runs the kinship patterns over about 8,000 parent links.
func largeShape(r *rand.Rand, names *zipfNames, treeRoot string, persons int) catalogShape {
	return catalogShape{
		Persons: persons, Cities: 1, CityEvents: 6000, Towns: 50, TownEvents: 2000,
		Name: func(int) string { return names.next() }, Rand: r, Dates: true,
		TreeGenerations: 12, TreeRoot: treeRoot,
	}
}

// benchRef is a canonical entity ref the fixture writes. The "U" cannot appear
// in a ref core/ref mints (its alphabet leaves out I, L, O and U), so a fixture
// ref never equals a ref the test mints at random.
func benchRef(prefix string, n int) string {
	return prefix + "-U" + fmt.Sprintf("%05d", n)
}

// letters is the lowercase base 26 of k: a for 0, ba for 26.
func letters(k int) string {
	if k == 0 {
		return "a"
	}
	var b []byte
	for ; k > 0; k /= 26 {
		b = append(b, byte('a'+k%26))
	}
	for i, j := 0, len(b)-1; i < j; i, j = i+1, j-1 {
		b[i], b[j] = b[j], b[i]
	}
	return string(b)
}

// fixtureDate is a date in or near year: one in twenty is BEF, one AFT, one
// absent (nil), the rest a day in the year.
func fixtureDate(r *rand.Rand, year int) *datevalue.Value {
	switch r.IntN(20) {
	case 0:
		return datevaluetest.Before(year, 0, 0)
	case 1:
		return datevaluetest.After(year, 0, 0)
	case 2:
		return nil
	}
	return datevaluetest.YMD(year, 1+r.IntN(12), 1+r.IntN(28))
}

// zipfNames draws "Giv<letters> Sur<letters>" names: a given name from 200
// ranks (exponent 0.9) and a surname from 3,000 (exponent 0.7), so the top
// given name keys about 13% of the catalog and the top surname about 3%.
type zipfNames struct {
	r       *rand.Rand
	given   []float64
	surname []float64
}

func newZipfNames(r *rand.Rand) *zipfNames {
	return &zipfNames{r: r, given: cumulativeZipf(200, 0.9), surname: cumulativeZipf(3000, 0.7)}
}

// cumulativeZipf is the cumulative normalized weights 1/k^s for k = 1..n.
func cumulativeZipf(n int, s float64) []float64 {
	out := make([]float64, n)
	sum := 0.0
	for k := 1; k <= n; k++ {
		sum += 1 / math.Pow(float64(k), s)
		out[k-1] = sum
	}
	for i := range out {
		out[i] /= sum
	}
	return out
}

func (z *zipfNames) draw(cum []float64) int {
	return min(sort.SearchFloat64s(cum, z.r.Float64()), len(cum)-1)
}

func (z *zipfNames) next() string {
	g := z.draw(z.given)
	sn := z.draw(z.surname)
	return "Giv" + letters(g) + " " + "Sur" + letters(sn)
}

// benchName is the name of person i: a given name from a pool of 200 and a
// surname from a pool of 2000, so a probe shares a word with a few dozen.
func benchName(i int) string {
	return fmt.Sprintf("Given%d Surname%d", i%200, i%2000)
}

// BenchmarkProposeColdCity times a cold proposal against a catalog of about
// 20k persons, 30k events, and a few cities, and reports the heap afterward.
func BenchmarkProposeColdCity(b *testing.B) {
	f := newFixture(b)
	city := f.Place(f.source, f.artifact, "City")
	cityID := f.promote(city).Entity.ID
	f.Person(f.source, f.artifact, benchName(7))
	bulkCanon(b, f.c, cityID, benchShape())

	b.ResetTimer()
	var heap float64
	for i := 0; i < b.N; i++ {
		f.c.Graph().Drop()
		runtime.GC()
		_, _, err := promotealign.Propose(f.c, f.Graph(f.source), nil, nil)
		must(b, err)
		heap = databasetest.LiveHeap()
	}
	b.ReportMetric(heap, "heap-B")
}

// BenchmarkProposeWarmCity times a repeat proposal on BenchmarkProposeColdCity's
// catalog, with no drop between, and reports the heap afterward. The Source
// holds one unfixed named person, so each proposal looks up the shortlist index
// and the first one builds it. Reported, not gated.
func BenchmarkProposeWarmCity(b *testing.B) {
	f := newFixture(b)
	city := f.Place(f.source, f.artifact, "City")
	cityID := f.promote(city).Entity.ID
	f.Person(f.source, f.artifact, benchName(7))
	bulkCanon(b, f.c, cityID, benchShape())
	_, _, err := promotealign.Propose(f.c, f.Graph(f.source), nil, nil)
	must(b, err)

	b.ResetTimer()
	for i := 0; i < b.N; i++ {
		_, _, err := promotealign.Propose(f.c, f.Graph(f.source), nil, nil)
		must(b, err)
	}
	b.StopTimer()
	b.ReportMetric(databasetest.LiveHeap(), "heap-B")
}

// BenchmarkProposeAfterCommit times a proposal that follows a handle commit,
// so each one rebuilds the shortlist index. Reported, not gated.
func BenchmarkProposeAfterCommit(b *testing.B) {
	f := newFixture(b)
	city := f.Place(f.source, f.artifact, "City")
	cityID := f.promote(city).Entity.ID
	f.Person(f.source, f.artifact, benchName(7))
	bulkCanon(b, f.c, cityID, benchShape())

	b.ResetTimer()
	for i := 0; i < b.N; i++ {
		b.StopTimer()
		f.promote(f.Person(f.source, f.artifact, fmt.Sprintf("Added%d Person", i)))
		b.StartTimer()
		_, _, err := promotealign.Propose(f.c, f.Graph(f.source), nil, nil)
		must(b, err)
	}
}

// idOf is the id of the provenencia row with this key in a vocabulary table.
func idOf(db *sql.DB, table, key string) ([]byte, error) {
	var id []byte
	err := db.QueryRow(`SELECT id FROM `+table+` WHERE key = ? AND origin = 'provenencia'`, key).Scan(&id)
	return append([]byte(nil), id...), err
}

// termOf is the id of a provenencia property's term with this key.
func termOf(db *sql.DB, property, key string) ([]byte, error) {
	var id []byte
	err := db.QueryRow(`SELECT t.id FROM property_terms t JOIN properties p ON p.id = t.property_id
		WHERE p.key = ? AND p.origin = 'provenencia' AND t.key = ?`, property, key).Scan(&id)
	return append([]byte(nil), id...), err
}

// householdOrgBase is the id offset of household 0's organization.
const householdOrgBase = 5000000

// bulkGraphSize is how many Subjects bulkCanon puts on one Evidence graph: the
// map's Scale.
const bulkGraphSize = 100

// bulkWriter files the handles bulkCanon makes as a write leaves them: each
// has the Subject of its own id, an accepted identity claim, and one
// Observation per value, on graphs of bulkGraphSize Subjects in write order,
// each with its own Citation.
type bulkWriter struct {
	tb   testing.TB
	seed *evidencegraphstest.ScaleSeed
	// city is the promoted City handle and citySubject its Subject; every
	// other handle's Subject has the handle's id.
	city, citySubject []byte
	// ids is every handle written, which bulkCanon recomputes at the end.
	ids                             [][]byte
	subjects, graphs, claims, valID int
}

// entity files a handle with its Subject and accepted claim.
func (w *bulkWriter) entity(id, typeID []byte, ref string) {
	w.tb.Helper()
	w.seed.Exec(`INSERT INTO canonical_entities (id, subject_type_id, ref) VALUES (?, ?, ?)`, id, typeID, ref)
	if w.subjects%bulkGraphSize == 0 {
		w.graphs++
		w.seed.Graph(w.graphs, 1)
	}
	w.subjects++
	w.claims++
	w.seed.SubjectOf(id, "SUB-"+ref, typeID, databasetest.BenchID(3, w.graphs), databasetest.BenchID(1, 1))
	w.seed.Exec(`INSERT INTO identity_claims (id, subject_id, entity_id, subject_type_id, status) VALUES (?, ?, ?, ?, 'accepted')`,
		databasetest.BenchID(0xB1, w.claims), id, id, typeID)
	w.ids = append(w.ids, id)
}

// value files one Observation on the handle just filed, in the column of its
// value.
func (w *bulkWriter) value(id, property []byte, column string, v any) {
	w.tb.Helper()
	w.valID++
	w.seed.ObsOf(databasetest.BenchID(0xB2, w.valID), benchRef("OBS", w.valID), databasetest.BenchID(4, w.graphs), id, property, column, v)
}

func (w *bulkWriter) term(id, property, term []byte) { w.value(id, property, "value_term_id", term) }

func (w *bulkWriter) text(id, property []byte, s string) { w.value(id, property, "value_text", s) }

// link files an Observation naming the Subject of the handle end.
func (w *bulkWriter) link(id, property, end []byte) {
	w.tb.Helper()
	if bytes.Equal(end, w.city) {
		end = w.citySubject
	}
	w.value(id, property, "value_subject_id", end)
}

func (w *bulkWriter) name(id, property []byte, v namevalue.Value) {
	w.tb.Helper()
	nameID, _, err := namevalues.PutTx(w.seed.Tx(), nil, v)
	if err != nil {
		w.tb.Fatal(err)
	}
	w.value(id, property, "value_name_id", nameID)
}

func (w *bulkWriter) date(id, property []byte, v datevalue.Value) {
	w.tb.Helper()
	dateID, _, err := datevalues.PutTx(w.seed.Tx(), nil, v)
	if err != nil {
		w.tb.Fatal(err)
	}
	w.value(id, property, "value_date_id", dateID)
}

// bulkCanon writes the catalog of shape around the promoted City handle city,
// through a ScaleSeed: handles, Subjects, claims and Observations as a write
// leaves them, then one recompute of every handle, so the kept rows, the
// outcomes and the search inputs are the ones the reconcile writes.
func bulkCanon(tb testing.TB, c *database.Catalog, city []byte, shape catalogShape) {
	tb.Helper()
	db, err := c.DB()
	must(tb, err)
	var citySubject []byte
	must(tb, db.QueryRow(`SELECT subject_id FROM identity_claims WHERE entity_id = ? AND status = 'accepted'`, city).Scan(&citySubject))
	id := func(table, key string) []byte {
		tb.Helper()
		v, err := idOf(db, table, key)
		must(tb, err)
		return v
	}
	term := func(property, key string) []byte {
		tb.Helper()
		v, err := termOf(db, property, key)
		must(tb, err)
		return v
	}
	personT, eventT, placeT := id("subject_types", "person"), id("subject_types", "event"), id("subject_types", "place")
	partT, locT := id("subject_types", "participation"), id("subject_types", "location")
	personP, eventP, placeP := id("properties", "person"), id("properties", "event"), id("properties", "place")
	roleP, typeP, nameP := id("properties", "role"), id("properties", "event_type"), id("properties", "name")
	toponymP, dateP, asOfP := id("properties", "toponym"), id("properties", "date"), id("properties", "as_of")
	var orgT, membT, orgP, orgNameP, orgTypeP, membRoleP, householdTerm, memberTerm []byte
	if shape.Households > 0 {
		orgT, membT = id("subject_types", "organization"), id("subject_types", "organization_membership")
		orgP, orgNameP = id("properties", "organization"), id("properties", "organization_name")
		orgTypeP, membRoleP = id("properties", "organization_type"), id("properties", "membership_role")
		householdTerm, memberTerm = term("organization_type", "household"), term("membership_role", "member")
	}
	roleTerm, witnessTerm, informantTerm := term("role", "subject"), term("role", "witness"), term("role", "informant")
	birthTerm, deathTerm := term("event_type", "birth"), term("event_type", "death")
	var tree treeIDs
	if shape.TreeGenerations > 0 {
		tree = treeIDs{
			person: personT, event: eventT, participation: partT,
			personP: personP, eventP: eventP, roleP: roleP, typeP: typeP, nameP: nameP,
			subject:      roleTerm,
			relationship: id("subject_types", "relationship"), relatedP: id("properties", "related_to"),
			relTypeP: id("properties", "relationship_type"),
			marriage: term("event_type", "marriage"), parent: term("relationship_type", "parent"),
		}
	}

	// The seed opens the catalog's one connection's transaction, so every
	// vocabulary id above is read before it.
	seed := evidencegraphstest.NewScaleSeed(tb, c)
	seed.Source(1)
	w := &bulkWriter{tb: tb, seed: seed, city: city, citySubject: citySubject}

	r := shape.Rand
	cities := make([][]byte, shape.Cities)
	cities[0] = city
	for i := 1; i < shape.Cities; i++ {
		cities[i] = databasetest.BenchID(0xB0, i)
		w.entity(cities[i], placeT, benchRef("PLC", i))
	}
	towns := make([][]byte, shape.Towns)
	for k := range towns {
		towns[k] = databasetest.BenchID(0xB0, 900000+k)
		w.entity(towns[k], placeT, benchRef("PLC", 90000+k))
		w.text(towns[k], toponymP, "Town"+letters(k))
	}
	persons := make([][]byte, shape.Persons)
	surnames := make([]string, shape.Persons)
	birthYear := make([]int, shape.Persons)
	for i := 0; i < shape.Persons; i++ {
		persons[i] = databasetest.BenchID(0xB0, 100+i)
		w.entity(persons[i], personT, benchRef("PER", i))
		full := shape.Name(i)
		surnames[i] = full[strings.LastIndex(full, " ")+1:]
		w.name(persons[i], nameP, *namevaluetest.Western(full))
		if shape.Dates {
			birthYear[i] = 1780 + r.IntN(120)
		}
	}
	deathYear := make([]int, shape.Persons)
	if shape.Dates {
		for i := range deathYear {
			deathYear[i] = birthYear[i] + 20 + r.IntN(60)
		}
	}
	// event writes one event with its subject participation, its place and,
	// when it has one, its date. Every tenth event also files a second person
	// (the next one) as a witness or an informant, by turns: nothing is drawn
	// from r for it.
	event := func(eventID, partID, locID, n, refN, person int, place, typeTerm, dateProp []byte, d *datevalue.Value) {
		ev := databasetest.BenchID(0xB0, eventID+n)
		w.entity(ev, eventT, benchRef("EVT", refN))
		w.term(ev, typeP, typeTerm)
		if d != nil {
			w.date(ev, dateProp, *d)
		}
		part := func(id int, ref int, who int, role []byte) {
			pid := databasetest.BenchID(0xB0, id)
			w.entity(pid, partT, benchRef("PAR", ref))
			w.link(pid, personP, persons[who])
			w.link(pid, eventP, ev)
			w.term(pid, roleP, role)
		}
		part(partID+n, refN, person, roleTerm)
		if n%10 == 9 {
			role := witnessTerm
			if (n/10)%2 == 1 {
				role = informantTerm
			}
			part(partID+50000+n, refN+50000, (person+1)%shape.Persons, role)
		}
		loc := databasetest.BenchID(0xB0, locID+n)
		w.entity(loc, locT, benchRef("LOC", refN))
		w.link(loc, eventP, ev)
		w.link(loc, placeP, place)
	}
	dateFor := func(year int) *datevalue.Value {
		if !shape.Dates {
			return nil
		}
		return fixtureDate(r, year)
	}
	for i := 0; i < shape.CityEvents; i++ {
		p, term, year := i, birthTerm, 0
		if i < shape.Persons {
			year = birthYear[p]
		} else {
			p, term = i%shape.Persons, deathTerm
			year = deathYear[p]
		}
		event(100000, 200000, 400000, i, i, p, cities[i%shape.Cities], term, dateP, dateFor(year))
	}
	asOf := rand.New(rand.NewPCG(3, 4))
	for j := 0; j < shape.TownEvents; j++ {
		p := r.IntN(shape.Persons)
		k := r.IntN(shape.Towns)
		dateProp := dateP
		if asOf.Float64() < shape.AsOfShare {
			dateProp = asOfP
		}
		event(600000, 700000, 800000, j, 500000+j, p, towns[k], deathTerm, dateProp, dateFor(deathYear[p]))
	}
	member := func(n, person int, org []byte) {
		memb := databasetest.BenchID(0xB0, 6000000+n)
		w.entity(memb, membT, benchRef("MBR", n))
		w.link(memb, personP, persons[person%shape.Persons])
		w.link(memb, orgP, org)
		w.term(memb, membRoleP, memberTerm)
	}
	for i := 0; i < shape.Households; i++ {
		org := databasetest.BenchID(0xB0, householdOrgBase+i)
		w.entity(org, orgT, benchRef("ORG", i))
		w.text(org, orgNameP, surnames[6*i%shape.Persons]+" household")
		w.term(org, orgTypeP, householdTerm)
		for j := 0; j < 6; j++ {
			member(6*i+j, 6*i+j, org)
		}
	}
	// Household 0's extra Memberships take ids past every household's own.
	for j := 6; shape.Households > 0 && j < shape.HouseholdMembers; j++ {
		member(6*shape.Households+j, j, databasetest.BenchID(0xB0, householdOrgBase))
	}
	if shape.TreeGenerations > 0 {
		bulkTree(w, tree, shape)
	}
	if _, err := autoreconciler.RecomputeReported(seed.Tx(), w.ids, nil); err != nil {
		tb.Fatal(err)
	}
	seed.Commit()
}

// treeIDs are the vocabulary ids bulkTree writes with. bulkCanon reads them
// before its transaction, because the catalog has one connection.
type treeIDs struct {
	person, event, participation, relationship []byte
	personP, eventP, roleP, relatedP, relTypeP []byte
	typeP, nameP                               []byte
	subject, marriage, parent                  []byte
}

// bulkTree writes shape's parent tree (see catalogShape.TreeGenerations). A
// person with parents also gets a marriage of the two, so a walk through the
// tree has the spouse and chain patterns to read as well as the filed links.
func bulkTree(w *bulkWriter, ids treeIDs, shape catalogShape) {
	n := 1<<shape.TreeGenerations - 1 // persons 1..n
	person := func(i int) []byte { return databasetest.BenchID(0xB0, 1000000+i) }
	for i := 1; i <= n; i++ {
		w.entity(person(i), ids.person, benchRef("PER", 100000+i))
		name := fmt.Sprintf("Tree%s Line%s", letters(i), letters(i%97))
		if i == 1 {
			name = shape.TreeRoot
		}
		w.name(person(i), ids.nameP, *namevaluetest.Western(name))
	}
	link := 0
	for i := 1; 2*i+1 <= n; i++ {
		ev := databasetest.BenchID(0xB0, 2000000+i)
		w.entity(ev, ids.event, benchRef("EVT", 100000+i))
		w.term(ev, ids.typeP, ids.marriage)
		for k, mate := range []int{2 * i, 2*i + 1} {
			part := databasetest.BenchID(0xB0, 3000000+2*i+k)
			w.entity(part, ids.participation, benchRef("PAR", 100000+2*i+k))
			w.link(part, ids.personP, person(mate))
			w.link(part, ids.eventP, ev)
			w.term(part, ids.roleP, ids.subject)
			link++
			rel := databasetest.BenchID(0xB0, 4000000+link)
			w.entity(rel, ids.relationship, benchRef("REL", 100000+link))
			w.link(rel, ids.personP, person(mate))
			w.link(rel, ids.relatedP, person(i))
			w.term(rel, ids.relTypeP, ids.parent)
		}
	}
}

// BenchmarkCacheSizes reports what each Go cache holds on the heap at 4,000 and
// 16,000 persons, and how many keys each keyed entry holds. Reported, not
// gated: docs/catalog-caches.md records the figures. Each fill below measures
// the live heap after a GC before and after, so a number is that cache's own cost
// when it is the next to fill; the order is the order of the metrics.
func BenchmarkCacheSizes(b *testing.B) {
	for _, persons := range []int{4000, 16000} {
		b.Run(fmt.Sprintf("persons=%d", persons), func(b *testing.B) {
			lf := newLargeFixture(b, persons)
			f := lf.fixture
			c := f.c
			g := c.Graph()
			db, err := c.DB()
			must(b, err)
			g.Drop()
			// The alias index and name format live with the connection: Drop
			// leaves them, so drop them too to measure their fill.
			must(b, namealiases.Invalidate(c))
			must(b, nameformats.Invalidate(c))

			measure := func(metric string, fill func()) {
				b.ReportMetric(databasetest.HeapDelta(fill), metric+"-B")
			}
			start := time.Now()
			measure("nodes", func() {
				for _, kind := range vocabkey.PrimaryKinds() {
					_, err := g.Kind(graphcachetest.SubjectTypeID(b, c, kind))
					must(b, err)
				}
			})
			b.ReportMetric(float64(time.Since(start).Milliseconds()), "nodes-ms")
			measure("sourceRecords", func() { _, err := sources.RecordsOf(g); must(b, err) })
			measure("graphIndex", func() { _, err := evidencegraphs.IndexOf(g); must(b, err) })
			measure("aliasIndex", func() { must(b, namealiases.Warm(c)) })
			measure("nameFormat", func() { must(b, nameformats.Warm(c)) })
			measure("matchIndex", func() { must(b, promotealign.Warm(c)) })
			measure("evidence", func() { f.propose(f.Graph(f.source), nil) })
			measure("graphRecords", func() {
				idx, err := evidencegraphs.IndexOf(g)
				must(b, err)
				for _, gr := range idx.All() {
					_, err := graphfill.RecordsOf(g, [][]byte{gr.ID}, g.NoPageInputs())
					must(b, err)
				}
			})
			measure("kinship", func() {
				r, err := canonlinks.NewReader(g)
				must(b, err)
				_, err = r.Relationships(conclusionsummariestest.HandleIDs(b, db, vocabkey.Person), canonlinks.Options{Siblings: true}, g.NoPageInputs())
				must(b, err)
			})
			var places []conclusionsummaries.PlaceSummary
			measure("placeEntries", func() {
				places = conclusionsummariestest.ListOf[conclusionsummaries.PlaceSummary](b, c, vocabkey.Place, nil)
			})
			measure("placeSuccessions", func() {
				ids := make([][]byte, len(places))
				for i := range places {
					ids[i] = places[i].Entity.ID
				}
				_, err := conclusionsummaries.FiledPlaceLinks(g, vocabkey.TermSucceededBy, ids)
				must(b, err)
			})
			measure("placePages", func() {
				for i := range places {
					must(b, conclusionsummaries.AttachPlaceRelationships(c, &places[i], c.Graph().NoPageInputs()))
				}
			})
			start = time.Now()
			measure("displays", func() {
				_, err := conclusionsummaries.List(c, vocabkey.Person, nil)
				must(b, err)
				_, err = conclusionsummaries.List(c, vocabkey.Event, nil)
				must(b, err)
			})
			b.ReportMetric(float64(time.Since(start).Milliseconds()), "displays-ms")
			var handles float64
			must(b, db.QueryRow(`SELECT COUNT(*) FROM canonical_entities`).Scan(&handles))
			b.ReportMetric(handles, "handles")
			for name, n := range g.KeyCounts() {
				b.ReportMetric(float64(n), name+"-keys")
			}
		})
	}
}

// BenchmarkLargeSourcePropose reports Promote's proposal of Source A on the
// large fixture at 4,000 and 16,000 persons, with none and with 30% of the
// deaths (the town deaths in the catalog, Source A's own deaths) dated by an
// as-of instead of a date: warm, right after a handle commit, and right after a
// save to Source A's own graph (a promote, a Subject added). Reported, not
// gated: TestLargeSourceBudgets gates the figures at 4,000 persons. It ignores
// b.N, as BenchmarkCacheSizes does.
func BenchmarkLargeSourcePropose(b *testing.B) {
	for _, persons := range []int{4000, 16000} {
		for _, share := range []float64{0, 0.3} {
			b.Run(fmt.Sprintf("persons=%d/asof=%g", persons, share), func(b *testing.B) {
				lf := newLargeFixtureWith(b, persons, largeOptions{AsOfShare: share})
				ms := func(d time.Duration) float64 { return float64(d.Microseconds()) / 1000 }
				warm := lf.warmProposal()
				n := 0
				after := lf.proposalAfterCommit(&n)
				b.ReportMetric(ms(warm), "warm-ms")
				b.ReportMetric(ms(after), "after-commit-ms")
				_, promote := lf.sameGraphBudget(lf.promoteSave(&n))
				_, add := lf.sameGraphBudget(lf.addSave(&n))
				b.ReportMetric(ms(promote), "same-graph-promote-ms")
				b.ReportMetric(ms(add), "same-graph-add-ms")
				b.ReportMetric(float64(after)/float64(warm), "after-commit-x")
			})
		}
	}
}

// BenchmarkListPlaces reports the Places list at 4,000 and 16,000 persons: cold
// (right after Drop), warm (a second read), and a write's one-shot read of every
// place's row on graphcache.Over. Reported, not gated: the S16-18 plan records
// the figures before and after place entries. It ignores b.N, as
// BenchmarkCacheSizes does.
func BenchmarkListPlaces(b *testing.B) {
	for _, persons := range []int{4000, 16000} {
		b.Run(fmt.Sprintf("persons=%d", persons), func(b *testing.B) {
			lf := newLargeFixture(b, persons)
			c := lf.fixture.c
			db, err := c.DB()
			must(b, err)
			ms := func(d time.Duration) float64 { return float64(d.Microseconds()) / 1000 }
			list := func() time.Duration {
				return databasetest.Since(func() {
					_, err := conclusionsummaries.List(c, vocabkey.Place, nil)
					must(b, err)
				})
			}
			c.Graph().Drop()
			b.ReportMetric(ms(list()), "cold-ms")
			b.ReportMetric(ms(list()), "warm-ms")
			places := conclusionsummariestest.HandleIDs(b, db, vocabkey.Place)
			b.ReportMetric(ms(databasetest.Since(func() {
				_, err := conclusionsummaries.RowsForSearch(graphcache.Over(db), conclusionsummariestest.Want(map[string][][]byte{vocabkey.Place: places}))
				must(b, err)
			})), "write-ms")
		})
	}
}
