package promotealign_test

import (
	"bytes"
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

// catalogShape is the catalog bulkCanon writes, in the shape of the dogfood
// project (S18-41): per person about 1.54 events, 1 place and 10/13 of an
// organization.
//
// Persons are born in Generations generations of the same size, oldest first,
// the person born in the generation after the first having filed parents with
// probability 0.75 (the last person's pedigree is complete); a couple of one
// generation that has a child has a marriage. A person has a birth, and a death
// with probability DeathShare. Places holds regions and towns besides the
// promoted City: a region for every fifty persons, each town part_of a region, the
// City part_of the first. An event is located with probability LocatedShare, at
// a place drawn by Zipf over the towns with the City first. Organizations are
// four households in five, named for a person's surname, the rest five other
// types. With Dates, each event's date comes from fixtureDate. Every tenth
// event also files a second participation, a witness or an informant by turns,
// and the Subjects go onto graphs of bulkGraphSize (100), each with its own
// Citation.
type catalogShape struct {
	Persons int
	// Generations is how many generations the persons are born in; 0 files no
	// parent, no couple and no marriage.
	Generations int
	// Places is how many places besides the City: min(Places, Persons/50) of them
	// are regions, the rest towns.
	Places, Organizations    int
	LocatedShare, DeathShare float64
	// HouseholdMembers, when above 4, gives organization 0 (a household) that many
	// Memberships in all: its four and one more from each of persons 4 to
	// HouseholdMembers-1 (mod Persons), so one organization has a large fan-out.
	HouseholdMembers int
	Name             func(i int) string
	Rand             *rand.Rand
	Dates            bool
	// AsOfShare is the share of deaths whose date is written on the as_of
	// Property instead of date. Each is chosen from a stream of its own, so the
	// catalog at 0 is the catalog without the field, byte for byte.
	AsOfShare float64
	// TreeRoot, when set, is the name of the last person, the youngest of the
	// last generation, whose pedigree is complete: a proposal that reaches it runs
	// the kinship patterns up Generations generations.
	TreeRoot string
}

// realisticShape is the catalog the timing tests run on: persons persons, the
// dogfood project's shape (D-1 to D-4), dated, with the last person named
// treeRoot.
func realisticShape(r *rand.Rand, name func(int) string, treeRoot string, persons int) catalogShape {
	return catalogShape{
		Persons: persons, Generations: 10, Places: persons - 1, Organizations: persons * 10 / 13,
		LocatedShare: 0.8, DeathShare: 0.2, Name: name, Rand: r, Dates: true, TreeRoot: treeRoot,
	}
}

// benchShape is the catalog the reported benchmarks run on: 20k persons, undated.
func benchShape() catalogShape {
	s := realisticShape(rand.New(rand.NewPCG(1, 2)), benchName, "", 20000)
	s.Dates = false
	return s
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

// bulkGraphSize is how many Subjects bulkCanon puts on one Evidence graph: the
// map's Scale.
const bulkGraphSize = 100

// bulkWriter files the handles bulkCanon makes as a write leaves them: each
// has the Subject of its own id, an accepted identity claim, and one
// Observation per value, on graphs of bulkGraphSize Subjects in write order,
// each with its own Citation. Ids and refs come from counters; the vocabulary
// is the app's own cache of it.
type bulkWriter struct {
	tb    testing.TB
	seed  *evidencegraphstest.ScaleSeed
	vocab graphcache.Vocabulary
	// types, props and terms are the provenencia vocabulary by key; terms by
	// "property/term".
	types map[string][]byte
	props map[string][]byte
	terms map[string][]byte
	// city is the promoted City handle and citySubject its Subject; every
	// other handle's Subject has the handle's id.
	city, citySubject []byte
	// ids is every handle written, which bulkCanon recomputes at the end.
	ids [][]byte
	// entities counts the handles written; refs counts them by ref prefix.
	entities                        int
	refs                            map[string]int
	subjects, graphs, claims, valID int
}

// prop is the id of the provenencia property with this key.
func (w *bulkWriter) prop(key string) []byte {
	w.tb.Helper()
	id, ok := w.props[key]
	if !ok {
		if id = w.vocab.PropertyID(key, vocabkey.OriginProvenencia); id == nil {
			w.tb.Fatalf("the catalog has no property %q", key)
		}
		w.props[key] = id
	}
	return id
}

// termOf is the id of the provenencia term with this key of the property.
func (w *bulkWriter) termOf(propKey, termKey string) []byte {
	w.tb.Helper()
	id, ok := w.terms[propKey+"/"+termKey]
	if !ok {
		for _, t := range w.vocab.Terms {
			if t.PropertyKey == propKey && t.Key == termKey && t.Origin == vocabkey.OriginProvenencia {
				id = t.ID
			}
		}
		if id == nil {
			w.tb.Fatalf("the catalog has no term %q of property %q", termKey, propKey)
		}
		w.terms[propKey+"/"+termKey] = id
	}
	return id
}

// entity files a handle of the subject type with its Subject and accepted claim
// and returns its id. The ref is refPrefix's next number.
func (w *bulkWriter) entity(typeKey, refPrefix string) []byte {
	w.tb.Helper()
	typeID, ok := w.types[typeKey]
	if !ok {
		w.tb.Fatalf("the catalog has no subject type %q", typeKey)
	}
	w.entities++
	id := databasetest.BenchID(0xB0, w.entities)
	ref := benchRef(refPrefix, w.refs[refPrefix])
	w.refs[refPrefix]++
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
	return id
}

// assoc files an association handle as Canon.Link does: ends maps each endpoint
// property key (person, event, place) to the handle it joins, written in key
// order; termProp and termKey are the disambiguating term (role,
// relationship_type), or empty for none.
func (w *bulkWriter) assoc(typeKey, refPrefix string, ends map[string][]byte, termProp, termKey string) []byte {
	w.tb.Helper()
	id := w.entity(typeKey, refPrefix)
	keys := make([]string, 0, len(ends))
	for k := range ends {
		keys = append(keys, k)
	}
	sort.Strings(keys)
	for _, k := range keys {
		w.link(id, w.prop(k), ends[k])
	}
	if termProp != "" {
		w.term(id, w.prop(termProp), w.termOf(termProp, termKey))
	}
	return id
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
// outcomes and the search inputs are the ones the reconcile writes. Every draw
// is from shape.Rand, in the order of S18-41 §6, except the as-of choice. It
// logs the project's figures.
func bulkCanon(tb testing.TB, c *database.Catalog, city []byte, shape catalogShape) {
	tb.Helper()
	db, err := c.DB()
	must(tb, err)
	var citySubject []byte
	must(tb, db.QueryRow(`SELECT subject_id FROM identity_claims WHERE entity_id = ? AND status = 'accepted'`, city).Scan(&citySubject))
	// The seed opens the catalog's one connection's transaction, so the
	// vocabulary is read before it.
	vocab, err := c.Graph().Vocabulary()
	must(tb, err)
	seed := evidencegraphstest.NewScaleSeed(tb, c)
	seed.Source(1)
	w := &bulkWriter{
		tb: tb, seed: seed, vocab: vocab, types: vocab.TypeIDsByKey(), props: map[string][]byte{},
		terms: map[string][]byte{}, city: city, citySubject: citySubject, refs: map[string]int{},
	}

	r := shape.Rand
	p, g := shape.Persons, shape.Generations
	generation := func(i int) int {
		if g == 0 {
			return 0
		}
		return i * g / p
	}

	// Places: regions, then towns each part_of a region, then the City.
	regions := min(shape.Places, max(1, p/50))
	places := make([][]byte, 1+shape.Places-regions)
	places[0] = city
	regionIDs := make([][]byte, regions)
	for k := range regionIDs {
		regionIDs[k] = w.entity("place", "PLC")
		w.text(regionIDs[k], w.prop("toponym"), "Region"+letters(k))
	}
	for k := 1; k < len(places); k++ {
		places[k] = w.entity("place", "PLC")
		w.text(places[k], w.prop("toponym"), "Town"+letters(k-1))
	}
	for k := 1; k < len(places); k++ {
		w.assoc("place_relationship", "PRL", map[string][]byte{"from": places[k], "to": regionIDs[(k-1)%regions]}, "place_relationship_type", "part_of")
	}
	if regions > 0 {
		w.assoc("place_relationship", "PRL", map[string][]byte{"from": city, "to": regionIDs[0]}, "place_relationship_type", "part_of")
	}

	// Persons, then their death years.
	persons := make([][]byte, p)
	surnames := make([]string, p)
	birthYear := make([]int, p)
	for i := range persons {
		persons[i] = w.entity("person", "PER")
		full := shape.Name(i)
		if i == p-1 && shape.TreeRoot != "" {
			full = shape.TreeRoot
		}
		surnames[i] = full[strings.LastIndex(full, " ")+1:]
		w.name(persons[i], w.prop("name"), *namevaluetest.Western(full))
		birthYear[i] = 1700 + 25*generation(i) + r.IntN(25)
	}
	deathYear := make([]int, p)
	for i := range deathYear {
		deathYear[i] = birthYear[i] + 20 + r.IntN(60)
	}

	couples, hasChild, parentsOf := bulkFamilies(w, persons, g, r)

	// Events: each person's birth and death, then the couples' marriages.
	cum := cumulativeZipf(len(places), 1.0)
	zipf := &zipfNames{r: r}
	located := make([]int, len(places))
	events := 0
	event := func(typeKey, dateProp string, year int, who ...int) {
		ev := w.entity("event", "EVT")
		w.term(ev, w.prop("event_type"), w.termOf("event_type", typeKey))
		if shape.Dates {
			if d := fixtureDate(r, year); d != nil {
				w.date(ev, w.prop(dateProp), *d)
			}
		}
		for _, who := range who {
			w.assoc("participation", "PAR", map[string][]byte{"person": persons[who], "event": ev}, "role", "subject")
		}
		if events%10 == 9 {
			role := "witness"
			if (events/10)%2 == 1 {
				role = "informant"
			}
			w.assoc("participation", "PAR", map[string][]byte{"person": persons[(who[0]+1)%p], "event": ev}, "role", role)
		}
		if r.Float64() < shape.LocatedShare {
			k := zipf.draw(cum)
			located[k]++
			w.assoc("location", "LOC", map[string][]byte{"event": ev, "place": places[k]}, "", "")
		}
		events++
	}
	asOf := rand.New(rand.NewPCG(3, 4))
	for i := range persons {
		event("birth", "date", birthYear[i], i)
		if r.Float64() < shape.DeathShare {
			dateProp := "date"
			if asOf.Float64() < shape.AsOfShare {
				dateProp = "as_of"
			}
			event("death", dateProp, deathYear[i], i)
		}
	}
	for k, cp := range couples {
		if hasChild[k] {
			event("marriage", "date", birthYear[cp[0]]+25, cp[0], cp[1])
		}
	}

	// Organizations: four households in five, the rest of five other types.
	otherTypes := []string{"religious", "company", "school", "military", "club"}
	member := func(person int, org []byte) {
		w.assoc("organization_membership", "MBR", map[string][]byte{"person": persons[person%p], "organization": org}, "membership_role", "member")
	}
	var firstOrg []byte
	for i := 0; i < shape.Organizations; i++ {
		org := w.entity("organization", "ORG")
		if i == 0 {
			firstOrg = org
		}
		if i%5 != 4 {
			w.text(org, w.prop("organization_name"), surnames[4*i%p]+" household")
			w.term(org, w.prop("organization_type"), w.termOf("organization_type", "household"))
			for j := 0; j < 4; j++ {
				member(4*i+j, org)
			}
			continue
		}
		w.text(org, w.prop("organization_name"), "Org"+letters(i))
		w.term(org, w.prop("organization_type"), w.termOf("organization_type", otherTypes[i/5%len(otherTypes)]))
		for j := 0; j < 3; j++ {
			member(r.IntN(p), org)
		}
	}
	for j := 4; firstOrg != nil && j < shape.HouseholdMembers; j++ {
		member(j, firstOrg)
	}

	locatedAll, busiestOther := 0, 0
	for k, n := range located {
		locatedAll += n
		if k > 0 {
			busiestOther = max(busiestOther, n)
		}
	}
	var depth func(i int) int
	depth = func(i int) int {
		if parentsOf[i] < 0 {
			return 1
		}
		return 1 + max(depth(couples[parentsOf[i]][0]), depth(couples[parentsOf[i]][1]))
	}
	tb.Logf("project: %d persons, %d events, %d places, %d organizations; %d events located, %d at the city, %d at the busiest other place; deepest filed pedigree %d generations",
		p, events, len(places)+regions, shape.Organizations, locatedAll, located[0], busiestOther, depth(p-1))

	if _, err := autoreconciler.RecomputeReported(seed.Tx(), w.ids, nil); err != nil {
		tb.Fatal(err)
	}
	seed.Commit()
}

// bulkFamilies files the parent relationships of persons born in g generations
// (see catalogShape) and returns the couples (pairs of person indexes), which
// of them have a child, and each person's parents' couple (-1 for none).
func bulkFamilies(w *bulkWriter, persons [][]byte, g int, r *rand.Rand) (couples [][2]int, hasChild []bool, parentsOf []int) {
	p := len(persons)
	parentsOf = make([]int, p)
	for i := range parentsOf {
		parentsOf[i] = -1
	}
	if g == 0 {
		return nil, nil, parentsOf
	}
	// Generation n is persons first[n] up to first[n+1]; its couples are its
	// persons two by two from the first, and the last odd one has no spouse.
	first := make([]int, g+1)
	for n := range first {
		first[n] = sort.Search(p, func(i int) bool { return i*g/p >= n })
	}
	byGeneration := make([][]int, g)
	for n := 0; n < g; n++ {
		for i := first[n]; i+1 < first[n+1]; i += 2 {
			byGeneration[n] = append(byGeneration[n], len(couples))
			couples = append(couples, [2]int{i, i + 1})
		}
	}
	hasChild = make([]bool, len(couples))
	forced := make([]bool, p)
	forced[p-1] = true
	for n := g - 1; n >= 1; n-- {
		for i := first[n]; i < first[n+1]; i++ {
			draw := r.Float64()
			if (draw >= 0.75 && !forced[i]) || len(byGeneration[n-1]) == 0 {
				continue
			}
			k := byGeneration[n-1][r.IntN(len(byGeneration[n-1]))]
			parentsOf[i], hasChild[k] = k, true
			for _, parent := range couples[k] {
				forced[parent] = forced[parent] || forced[i]
				w.assoc("relationship", "REL", map[string][]byte{"person": persons[parent], "related_to": persons[i]}, "relationship_type", "parent")
			}
		}
	}
	return couples, hasChild, parentsOf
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
