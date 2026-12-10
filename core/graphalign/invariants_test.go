package graphalign_test

import (
	"bytes"
	"maps"
	"math/rand"
	"reflect"
	"slices"
	"testing"

	"github.com/Jake-Robins-Studios/provenencia/core/datevalue/datevaluetest"
	"github.com/Jake-Robins-Studios/provenencia/core/graphalign"
	"github.com/Jake-Robins-Studios/provenencia/core/kinship"
	"github.com/Jake-Robins-Studios/provenencia/core/matchregistry"
	"github.com/Jake-Robins-Studios/provenencia/core/propertycompare"
	"github.com/Jake-Robins-Studios/provenencia/core/propertycompare/propertycomparetest"
	"github.com/Jake-Robins-Studios/provenencia/core/vocabkey"
)

// sparseAnnAmes is TestSparseNameAndBirthDate's fixture: one look-alike per
// birth year, so the right handle is the one whose links line up.
func sparseAnnAmes() (graphalign.Layer, graphalign.Canon) {
	date := vocabkey.PropertyKey(vocabkey.PropertyDate)
	year := func(y int) propertycompare.Value { return propertycomparetest.Date(datevaluetest.YMD(y, 0, 0)) }
	et, birth := termProp("event_type", "birth")
	sig := partLink("subject", "birth")
	per, ev := id("s-person"), id("s-event")
	layer := graphalign.Layer{
		Subjects: []graphalign.Subject{
			{ID: per, Ref: "PER-S", Kind: "person", Values: nameVals("Ann", "Ames")},
			{ID: ev, Ref: "EVT-S", Kind: "event", Values: vals(et, birth, date, year(1817))},
		},
		Bridges: []kinship.Link{bridge(per, ev, sig)},
		Metas:   mergeMetas(nameMetas(), eventMetas()),
	}
	p1, e1, p2, e2 := id("h-person-1"), id("h-event-1"), id("h-person-2"), id("h-event-2")
	canon := graphalign.Canon{
		Handles: []graphalign.Handle{
			{ID: p1, Ref: "PER-1", Kind: "person", Values: nameVals("Ann", "Ames")},
			{ID: e1, Ref: "EVT-1", Kind: "event", Values: vals(et, birth, date, year(1817))},
			{ID: p2, Ref: "PER-2", Kind: "person", Values: nameVals("Ann", "Ames")},
			{ID: e2, Ref: "EVT-2", Kind: "event", Values: vals(et, birth, date, year(1830))},
		},
		Edges: []kinship.Link{edge(p1, e1, sig), edge(p2, e2, sig)},
	}
	return layer, canon
}

// twoBridgesOneEdge joins s-a and s-b by two bridges, parent and spouse, while
// the canon joins h-a and h-b by spouse only. s-a is fixed on h-a.
func twoBridgesOneEdge() (graphalign.Layer, graphalign.Canon) {
	a, b := id("s-a"), id("s-b")
	layer := graphalign.Layer{
		Subjects: []graphalign.Subject{
			{ID: a, Ref: "PER-A", Kind: "person", Values: nameVals("Ann", "Ames")},
			{ID: b, Ref: "PER-B", Kind: "person", Values: nameVals("Ann", "Ames")},
		},
		Bridges: []kinship.Link{bridge(a, b, relLink("parent")), bridge(a, b, relLink("spouse"))},
		Metas:   nameMetas(),
	}
	ha, hb := id("h-a"), id("h-b")
	canon := graphalign.Canon{
		Handles: []graphalign.Handle{
			{ID: ha, Ref: "PER-H", Kind: "person", Values: nameVals("Ann", "Ames")},
			{ID: hb, Ref: "PER-G", Kind: "person", Values: nameVals("Ann", "Ames")},
		},
		Edges: []kinship.Link{edge(ha, hb, relLink("spouse"))},
	}
	return layer, canon
}

var fixedA = []graphalign.Fixed{{SubjectID: id("s-a"), HandleID: id("h-a")}}

// twoBridgesTwoEdges is twoBridgesOneEdge with a canon that records both.
func twoBridgesTwoEdges() (graphalign.Layer, graphalign.Canon) {
	layer, canon := twoBridgesOneEdge()
	layer.Subjects[1].Values = nameVals("Bea", "Ames")
	canon.Handles[1].Values = nameVals("Bea", "Ames")
	canon.Edges = append(canon.Edges, edge(id("h-a"), id("h-b"), relLink("parent")))
	return layer, canon
}

// twoBridgesTwoHandles joins h-a to two handles, each by one of the layer's two
// bridges.
func twoBridgesTwoHandles() (graphalign.Layer, graphalign.Canon) {
	layer, canon := twoBridgesTwoEdges()
	ha, g1, g2 := id("h-a"), id("h-g1"), id("h-g2")
	canon.Handles = []graphalign.Handle{
		{ID: ha, Ref: "PER-H", Kind: "person", Values: nameVals("Ann", "Ames")},
		{ID: g1, Ref: "PER-G1", Kind: "person", Values: nameVals("Bea", "Ames")},
		{ID: g2, Ref: "PER-G2", Kind: "person", Values: nameVals("Zed", "Ward")},
	}
	canon.Edges = []kinship.Link{edge(ha, g1, relLink("spouse")), edge(ha, g2, relLink("parent"))}
	return layer, canon
}

// twoRolesAtOneEvent joins s-p to s-e as a witness and as the subject, while
// the canon records only the subject. s-e is fixed on h-e.
func twoRolesAtOneEvent() (graphalign.Layer, graphalign.Canon) {
	p, e := id("s-p"), id("s-e")
	et, gathering := termProp("event_type", "gathering")
	witness, subject := bridge(p, e, partLink("witness", "gathering")), bridge(p, e, partLink("subject", "gathering"))
	witness.Bridges, subject.Bridges = [][]byte{id("br-witness")}, [][]byte{id("br-subject")}
	layer := graphalign.Layer{
		Subjects: []graphalign.Subject{
			{ID: p, Ref: "PER-P", Kind: "person", Values: nameVals("Ann", "Ames")},
			{ID: e, Ref: "EVT-E", Kind: "event", Values: vals(et, gathering)},
		},
		Bridges: []kinship.Link{witness, subject},
		Metas:   mergeMetas(nameMetas(), eventMetas()),
	}
	hp, hp2, he := id("h-p"), id("h-p2"), id("h-e")
	canon := graphalign.Canon{
		Handles: []graphalign.Handle{
			{ID: hp, Ref: "PER-H", Kind: "person", Values: nameVals("Ann", "Ames")},
			{ID: hp2, Ref: "PER-H2", Kind: "person", Values: nameVals("Ann", "Ames")},
			{ID: he, Ref: "EVT-H", Kind: "event", Values: vals(et, gathering)},
		},
		Edges: []kinship.Link{edge(hp, he, partLink("subject", "gathering"))},
	}
	return layer, canon
}

// tiedLookAlikeEvents is two new events whose subject role has two neighbor
// pairs that match equally, and whose witness role has the one pair of the
// first, so the pair the look-alike check keeps decides whether the two roles
// share it. The neighbors' refs run in opposite orders on the two events.
func tiedLookAlikeEvents() (graphalign.Layer, graphalign.Canon) {
	et, residence := termProp("event_type", "residence")
	subject, witness := partLink("subject", ""), partLink("witness", "")
	layer := graphalign.Layer{
		Subjects: []graphalign.Subject{
			{ID: id("e-a"), Ref: "EVT-A", Kind: "event", Values: vals(et, residence)},
			{ID: id("e-b"), Ref: "EVT-B", Kind: "event", Values: vals(et, residence)},
			{ID: id("p-1"), Ref: "PER-1", Kind: "person", Values: nameVals("John", "Smith")},
			{ID: id("p-2"), Ref: "PER-2", Kind: "person", Values: nameVals("Bob", "Jones")},
			{ID: id("p-3"), Ref: "PER-3", Kind: "person", Values: nameVals("Bob", "Jones")},
			{ID: id("p-4"), Ref: "PER-4", Kind: "person", Values: nameVals("John", "Smith")},
		},
		Bridges: []kinship.Link{
			bridge(id("p-1"), id("e-a"), subject),
			bridge(id("p-2"), id("e-a"), subject),
			bridge(id("p-3"), id("e-b"), subject),
			bridge(id("p-4"), id("e-b"), subject),
			bridge(id("p-1"), id("e-a"), witness),
			bridge(id("p-4"), id("e-b"), witness),
		},
		Metas: mergeMetas(nameMetas(), eventMetas()),
	}
	return layer, graphalign.Canon{}
}

var fixedE = []graphalign.Fixed{{SubjectID: id("s-e"), HandleID: id("h-e")}}

const (
	invariantSeed  = 1
	invariantCases = 50
)

// shuffledInputs is layer, canon and fixed with every list in a new order, each
// on its own: the layer's Subjects and Bridges, the canon's Handles and Edges,
// fixed, and each Subject's Candidates (listed first, as the loader lists them,
// from the order as given). It returns the canon as a view.
func shuffledInputs(rng *rand.Rand, layer graphalign.Layer, canon graphalign.Canon, fixed []graphalign.Fixed, cfg graphalign.Config) (graphalign.Layer, graphalign.CanonView, []graphalign.Fixed) {
	canon = withCandidates(layer, canon, cfg)
	shuffle := func(n int, swap func(i, j int)) { rng.Shuffle(n, swap) }
	layer.Subjects = slices.Clone(layer.Subjects)
	shuffle(len(layer.Subjects), func(i, j int) { layer.Subjects[i], layer.Subjects[j] = layer.Subjects[j], layer.Subjects[i] })
	layer.Bridges = slices.Clone(layer.Bridges)
	shuffle(len(layer.Bridges), func(i, j int) { layer.Bridges[i], layer.Bridges[j] = layer.Bridges[j], layer.Bridges[i] })
	canon.Handles = slices.Clone(canon.Handles)
	shuffle(len(canon.Handles), func(i, j int) { canon.Handles[i], canon.Handles[j] = canon.Handles[j], canon.Handles[i] })
	canon.Edges = slices.Clone(canon.Edges)
	shuffle(len(canon.Edges), func(i, j int) { canon.Edges[i], canon.Edges[j] = canon.Edges[j], canon.Edges[i] })
	fixed = slices.Clone(fixed)
	shuffle(len(fixed), func(i, j int) { fixed[i], fixed[j] = fixed[j], fixed[i] })
	listed := canon.Candidates
	canon.Candidates = map[string][][]byte{}
	for _, k := range slices.Sorted(maps.Keys(listed)) {
		ids := slices.Clone(listed[k])
		shuffle(len(ids), func(i, j int) { ids[i], ids[j] = ids[j], ids[i] })
		canon.Candidates[k] = ids
	}
	return layer, canon.View(), fixed
}

func sortedRows(p graphalign.Proposal) []graphalign.Row {
	rows := slices.Clone(p.Rows)
	slices.SortFunc(rows, func(a, b graphalign.Row) int { return bytes.Compare(a.SubjectID, b.SubjectID) })
	return rows
}

func TestAlignInvariants(t *testing.T) {
	cfg := matchregistry.Default().AlignConfig()
	fixtures := []struct {
		name  string
		build func() (graphalign.Layer, graphalign.Canon)
		fixed []graphalign.Fixed
	}{
		{"obituary", gracieObituary, []graphalign.Fixed{{SubjectID: id("s-gracie"), HandleID: id("h-gracie")}}},
		{"sparse name and birth", sparseAnnAmes, nil},
		{"part-of chain", partOfChain, nil},
		{"two bridges, one edge", twoBridgesOneEdge, fixedA},
		{"two bridges, two edges", twoBridgesTwoEdges, fixedA},
		{"two bridges, two handles", twoBridgesTwoHandles, fixedA},
		{"two roles at one event", twoRolesAtOneEvent, fixedE},
		{"tied look-alike events", tiedLookAlikeEvents, nil},
		{"marriage on both sides", func() (graphalign.Layer, graphalign.Canon) {
			return marriageFixture("marriage", "marriage", true)
		}, []graphalign.Fixed{{SubjectID: id("s-ann"), HandleID: id("h-ann")}}},
	}
	for _, fx := range fixtures {
		t.Run(fx.name, func(t *testing.T) {
			layer, canon := fx.build()
			base := alignWith(layer, canon, fx.fixed, cfg)

			// (a) the order of each input list does not matter.
			rng := rand.New(rand.NewSource(invariantSeed))
			for range invariantCases {
				sl, sv, sf := shuffledInputs(rng, layer, canon, fx.fixed, cfg)
				if got := graphalign.Align(sl, sv, sf, cfg); !reflect.DeepEqual(sortedRows(got), sortedRows(base)) {
					t.Fatalf("shuffled input differs:\n%+v\n%+v", sortedRows(got), sortedRows(base))
				}
			}

			if fx.name == "two bridges, two edges" {
				if via := rowBySubject(base, id("s-b")).Via; via == nil || via.Key.String() != "relationship·child·related_to" {
					t.Fatalf("s-b via %+v, want the least key, relationship·child·related_to", via)
				}
			}

			// (b) a second run is identical.
			if again := alignWith(layer, canon, fx.fixed, cfg); !reflect.DeepEqual(again, base) {
				t.Fatalf("second run differs:\n%+v\n%+v", again, base)
			}

			// (c) fixing a proposed handle row on its handle changes no other row.
			for _, row := range base.Rows {
				if row.Target != graphalign.TargetHandle || slices.ContainsFunc(fx.fixed, func(f graphalign.Fixed) bool { return bytes.Equal(f.SubjectID, row.SubjectID) }) {
					continue
				}
				fixed := append(slices.Clone(fx.fixed), graphalign.Fixed{SubjectID: row.SubjectID, HandleID: row.HandleID})
				after := alignWith(layer, canon, fixed, cfg)
				for _, other := range base.Rows {
					if bytes.Equal(other.SubjectID, row.SubjectID) {
						continue
					}
					got := rowBySubject(after, other.SubjectID)
					if got.Target != other.Target || !bytes.Equal(got.HandleID, other.HandleID) || got.Assessment != other.Assessment {
						t.Fatalf("fixing %s on %s moved %s: before %+v, after %+v", row.SubjectID, row.HandleID, other.SubjectID, other, got)
					}
				}
				// (d) the fixed row is what was fixed.
				if got := rowBySubject(after, row.SubjectID); got.Target != graphalign.TargetHandle || !bytes.Equal(got.HandleID, row.HandleID) {
					t.Fatalf("fixed row %s moved: %+v", row.SubjectID, got)
				}
			}
			for _, f := range fx.fixed {
				if got := rowBySubject(base, f.SubjectID); got.Target != graphalign.TargetHandle || !bytes.Equal(got.HandleID, f.HandleID) {
					t.Fatalf("fixed row %s moved: %+v", f.SubjectID, got)
				}
			}
		})
	}
}
