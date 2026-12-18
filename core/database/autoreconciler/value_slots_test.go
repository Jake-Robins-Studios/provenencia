package autoreconciler_test

import (
	"bytes"
	"slices"
	"testing"

	"github.com/Jake-Robins-Studios/provenencia/core/database/conclusiondetails"
	"github.com/Jake-Robins-Studios/provenencia/core/database/evidencegraphs/evidencegraphstest"
	"github.com/Jake-Robins-Studios/provenencia/core/database/evidencelayer"
	"github.com/Jake-Robins-Studios/provenencia/core/database/graphcache"
	"github.com/Jake-Robins-Studios/provenencia/core/database/graphfill"
	"github.com/Jake-Robins-Studios/provenencia/core/database/properties"
	"github.com/Jake-Robins-Studios/provenencia/core/database/properties/propertiestest"
	"github.com/Jake-Robins-Studios/provenencia/core/propertymeta"
	"github.com/Jake-Robins-Studios/provenencia/core/valuecodec"
	"github.com/Jake-Robins-Studios/provenencia/core/vocabkey"
)

// slotCase is one value type recorded on a fresh fixture: the record's
// Observation id, the handle it reconciles to and the Property it is on.
type slotCase struct {
	observationID []byte
	handle        []byte
	propertyID    []byte
}

// slotCases records one value of each type. Every type in
// propertymeta.ValueTypes() needs a case here.
var slotCases = map[string]func(t *testing.T, f *fixture) slotCase{
	propertymeta.ValueTypeText: func(t *testing.T, f *fixture) slotCase {
		p := f.subject("place")
		obs := f.cite(textIn(p, f.props["toponym"], "York"))
		return slotCase{obs[0].ID, f.promote(p), f.props["toponym"].ID}
	},
	propertymeta.ValueTypeInteger: func(t *testing.T, f *fixture) slotCase {
		p := f.subject("person")
		obs := f.cite(intIn(p, f.props["age"], 42))
		return slotCase{obs[0].ID, f.promote(p), f.props["age"].ID}
	},
	propertymeta.ValueTypeBoolean: func(t *testing.T, f *fixture) slotCase {
		id, err := propertiestest.Upsert(f.C, properties.Property{Key: "literate", Origin: vocabkey.OriginUser, Label: "Literate", ValueType: propertymeta.ValueTypeBoolean})
		must(t, err)
		f.bind("person", id)
		p := f.subject("person")
		obs := f.cite(boolIn(p, properties.Property{ID: id, Key: "literate", ValueType: propertymeta.ValueTypeBoolean}, true))
		return slotCase{obs[0].ID, f.promote(p), id}
	},
	propertymeta.ValueTypeDate: func(t *testing.T, f *fixture) slotCase {
		e := f.subject("event")
		obs := f.cite(termIn(e, f.props["event_type"], f.terms["birth"]), dateIn(e, f.props["date"], 1885, nil, nil))
		return slotCase{obs[1].ID, f.promote(e), f.props["date"].ID}
	},
	propertymeta.ValueTypeName: func(t *testing.T, f *fixture) slotCase {
		p := f.subject("person")
		obs := f.cite(nameIn(p, f.props["name"], "given=James|surname=Robins"))
		return slotCase{obs[0].ID, f.promote(p), f.props["name"].ID}
	},
	propertymeta.ValueTypeTerm: func(t *testing.T, f *fixture) slotCase {
		p := f.subject("person")
		obs := f.cite(termIn(p, f.props["sex_at_birth"], f.terms["female"]))
		return slotCase{obs[0].ID, f.promote(p), f.props["sex_at_birth"].ID}
	},
	propertymeta.ValueTypeSubject: func(t *testing.T, f *fixture) slotCase {
		james, _, _, _ := f.jamesAndBirth()
		graphID := evidencegraphstest.SoleGraph(t, f.C, f.Source.ID).ID
		eg, err := graphfill.EvidenceGraph(f.C.Graph(), graphID)
		must(t, err)
		person := f.Prop("person").ID
		for _, o := range eg.Observations {
			if bytes.Equal(o.PropertyID, person) && bytes.Equal(o.ValueSubjectID, james.ID) {
				return slotCase{o.ID, associationOf(f, "participation"), person}
			}
		}
		t.Fatal("no participation record holds James as its person")
		return slotCase{}
	},
	propertymeta.ValueTypeDepiction: func(t *testing.T, f *fixture) slotCase {
		p := f.subject("person")
		obs := f.citeOn(f.photo(f.Source), f.likenessIn(p, 100))
		return slotCase{obs[0].ID, f.promote(p), f.props["likeness"].ID}
	},
}

// Every value type's value reaches every reader that holds a value's slots: the
// graph node, the truth the cache is verified against, the Evidence graph's
// records and the details page. A reader that drops a slot fails here by name.
func TestEveryValueTypeReachesEveryReader(t *testing.T) {
	var have []string
	for vt := range slotCases {
		have = append(have, vt)
	}
	slices.Sort(have)
	want := propertymeta.ValueTypes()
	slices.Sort(want)
	if !slices.Equal(have, want) {
		for _, vt := range want {
			if !slices.Contains(have, vt) {
				t.Errorf("value type %q has no case", vt)
			}
		}
		t.Fatalf("cases %v, value types %v", have, want)
	}

	for _, vt := range want {
		t.Run(vt, func(t *testing.T) {
			f := newFixture(t)
			c := slotCases[vt](t, f)
			carries := func(reader string, s propertymeta.Scalar, slots propertymeta.Slots) {
				t.Helper()
				if !propertymeta.Carries(vt, s, slots) {
					t.Errorf("%s value does not carry its %s: %+v %+v", reader, vt, s, slots)
				}
			}

			// 1. The node's rank-1 row, decoded two ways.
			g := f.C.Graph()
			node, err := g.Node(c.handle)
			must(t, err)
			vocab, err := g.Vocabulary()
			must(t, err)
			row, ok := graphcache.Rank1(node.Values[string(c.propertyID)])
			if !ok {
				t.Fatalf("node has no rank-1 %s value", vt)
			}
			slots, err := valuecodec.DecodeSlots(row.StoredSlots)
			must(t, err)
			carries("node", row.Scalar, slots)
			decoded, err := evidencelayer.Decode(row.Scalar, row.StoredSlots, vocab.TermsByID())
			must(t, err)
			carries("node through evidencelayer.Decode", decoded.Scalar, decoded.Slots)

			// 2. The truth the cache is verified against.
			must(t, g.Verify())

			// 3. The Evidence graph's record.
			graphID := evidencegraphstest.SoleGraph(t, f.C, f.Source.ID).ID
			eg, err := graphfill.EvidenceGraph(g, graphID)
			must(t, err)
			found := false
			for _, o := range eg.Observations {
				if !bytes.Equal(o.ID, c.observationID) {
					continue
				}
				found = true
				if vt == propertymeta.ValueTypeSubject {
					if len(o.ValueSubjectID) == 0 || len(o.EntityID) != 0 {
						t.Errorf("record of a subject: ValueSubjectID %x, EntityID %x; want the first set and the second empty", o.ValueSubjectID, o.EntityID)
					}
					continue
				}
				recorded, err := valuecodec.DecodeSlots(o.StoredSlots)
				must(t, err)
				carries("record", o.Scalar, recorded)
			}
			if !found {
				t.Fatalf("the Evidence graph has no record %x", c.observationID)
			}

			// 4. The details page (a subject value has no field on it).
			if vt == propertymeta.ValueTypeSubject {
				return
			}
			d, err := conclusiondetails.ForEntity(f.C, c.handle, g.NoPageInputs())
			must(t, err)
			if vt == propertymeta.ValueTypeDepiction {
				if len(d.Pictures) == 0 {
					t.Fatal("details have no picture")
				}
				r := d.Pictures[0].Record.Recorded
				carries("details picture", r.Scalar, r.Slots)
				return
			}
			for _, fld := range d.Fields {
				if !bytes.Equal(fld.PropertyID, c.propertyID) {
					continue
				}
				if len(fld.Values) == 0 || len(fld.Outcomes) == 0 {
					t.Fatalf("details field has %d values and %d outcomes", len(fld.Values), len(fld.Outcomes))
				}
				v, r := fld.Values[0].Value, fld.Outcomes[0].Recorded
				carries("details value", v.Scalar, v.Slots)
				carries("details record", r.Scalar, r.Slots)
				return
			}
			t.Fatalf("details have no field for the %s Property", vt)
		})
	}
}
