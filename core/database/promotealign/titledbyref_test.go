package promotealign_test

import (
	"bytes"
	"testing"

	"github.com/Jake-Robins-Studios/provenencia/core/database"
	"github.com/Jake-Robins-Studios/provenencia/core/database/canonicalentities"
	"github.com/Jake-Robins-Studios/provenencia/core/database/conclusionsummaries"
	"github.com/Jake-Robins-Studios/provenencia/core/database/promotealign"
	"github.com/Jake-Robins-Studios/provenencia/core/database/rowchange"
	"github.com/Jake-Robins-Studios/provenencia/core/graphalign"
	"github.com/Jake-Robins-Studios/provenencia/core/writes"
)

func TestTitledByRefRows(t *testing.T) {
	f := newFixture(t)
	bare := f.promote(f.Bare(f.source, "person"))
	labelled := f.promote(f.Bare(f.source, "person"))
	_, err := writes.RunChanges(f.c, writes.Op{Action: "set_label", UserID: userID}, func(tx *database.Tx) ([]rowchange.Change, error) {
		return canonicalentities.SetLabel(tx, userID, labelled.Entity.ID, "Mother of James")
	})
	must(t, err)

	srcB, artB := f.NewSource("Baptism")
	nameless := f.Bare(srcB, "person")
	named := f.Person(srcB, artB, "Mary Smith")
	anchor := f.promote(f.Person(srcB, artB, "James Smith"))

	titledByRef := func(fixed ...graphalign.Fixed) map[string]promotealign.TitledByRef {
		t.Helper()
		prop := f.propose(f.Graph(srcB), fixed)
		var w conclusionsummaries.Want
		for _, r := range prop.Rows {
			for _, id := range r.HandleIDs() {
				w.Add(r.Kind, id)
			}
		}
		summaries, err := conclusionsummaries.ByIDs(f.c, w)
		must(t, err)
		out, err := promotealign.TitledByRefRows(f.c, f.Graph(srcB), prop, summaries)
		must(t, err)
		return out
	}
	has := func(ids [][]byte, id []byte) bool {
		for _, got := range ids {
			if bytes.Equal(got, id) {
				return true
			}
		}
		return false
	}

	got := titledByRef()
	if !got[string(nameless.ID)].New {
		t.Errorf("a nameless person: New false")
	}
	if g := got[string(named.ID)]; g.New || len(g.Handles) != 0 {
		t.Errorf("a named person: %+v", g)
	}
	if _, ok := got[string(anchor.Claim.SubjectID)]; ok {
		t.Errorf("an anchor row has an entry")
	}

	onBare := titledByRef(graphalign.Fixed{SubjectID: nameless.ID, HandleID: bare.Entity.ID})
	if g := onBare[string(nameless.ID)]; !g.New || !has(g.Handles, bare.Entity.ID) {
		t.Errorf("fixed onto a ref-titled handle: %+v", g)
	}
	onLabelled := titledByRef(graphalign.Fixed{SubjectID: nameless.ID, HandleID: labelled.Entity.ID})
	if g := onLabelled[string(nameless.ID)]; !g.New || has(g.Handles, labelled.Entity.ID) {
		t.Errorf("fixed onto a labelled handle: %+v", g)
	}
}

// A nameless row whose proposal offers a ref-titled handle as an alternative
// (not placed or fixed on it) still reports that handle.
func TestTitledByRefRowsAlternative(t *testing.T) {
	f := newFixture(t)
	mother := f.Person(f.source, f.artifact, "Mary Smith")
	son := f.SexOnly(f.source, f.artifact, "male")
	f.Relationship(f.source, f.artifact, mother, son, "parent")
	hMary := f.promote(mother).Entity.ID
	hSon := f.promote(son).Entity.ID

	src, art := f.NewSource("Baptism")
	mother2 := f.Person(src, art, "Mary Smith")
	son2 := f.SexOnly(src, art, "male")
	f.Relationship(src, art, mother2, son2, "parent")

	prop := f.propose(f.Graph(src), []graphalign.Fixed{{SubjectID: mother2.ID, HandleID: hMary}})
	row := rowFor(prop, son2.ID)
	if row.Target == graphalign.TargetHandle || len(row.Alternatives) == 0 || !bytes.Equal(row.Alternatives[0].HandleID, hSon) {
		t.Fatalf("row %+v, want no placement and the son's handle as an alternative", row)
	}
	var w conclusionsummaries.Want
	for _, r := range prop.Rows {
		for _, id := range r.HandleIDs() {
			w.Add(r.Kind, id)
		}
	}
	summaries, err := conclusionsummaries.ByIDs(f.c, w)
	must(t, err)
	got, err := promotealign.TitledByRefRows(f.c, f.Graph(src), prop, summaries)
	must(t, err)
	g := got[string(son2.ID)]
	if !g.New || len(g.Handles) != 1 || !bytes.Equal(g.Handles[0], hSon) {
		t.Fatalf("row %+v, want New and the son's handle", g)
	}
}

// An event is named by its event name alone (user, 2026-12-05): a typed event
// with no name, and the typed event handle it would join, both offer a research
// label, though a type composes their titles. A labelled event handle does not.
func TestTitledByRefRowsEvent(t *testing.T) {
	f := newFixture(t)
	typed := f.promote(f.Birth(f.source, f.artifact)).Entity.ID
	labelled := f.promote(f.Bare(f.source, "event")).Entity.ID
	_, err := writes.RunChanges(f.c, writes.Op{Action: "set_label", UserID: userID}, func(tx *database.Tx) ([]rowchange.Change, error) {
		return canonicalentities.SetLabel(tx, userID, labelled, "the christening")
	})
	must(t, err)

	src, art := f.NewSource("Baptism")
	birth := f.Birth(src, art)
	titledByRef := func(handle []byte) promotealign.TitledByRef {
		t.Helper()
		prop := f.propose(f.Graph(src), []graphalign.Fixed{{SubjectID: birth.ID, HandleID: handle}})
		var w conclusionsummaries.Want
		for _, r := range prop.Rows {
			for _, id := range r.HandleIDs() {
				w.Add(r.Kind, id)
			}
		}
		summaries, err := conclusionsummaries.ByIDs(f.c, w)
		must(t, err)
		got, err := promotealign.TitledByRefRows(f.c, f.Graph(src), prop, summaries)
		must(t, err)
		return got[string(birth.ID)]
	}
	if g := titledByRef(typed); !g.New || len(g.Handles) != 1 || !bytes.Equal(g.Handles[0], typed) {
		t.Errorf("a typed event fixed onto a typed event handle: %+v, want New and that handle", g)
	}
	if g := titledByRef(labelled); !g.New || len(g.Handles) != 0 {
		t.Errorf("a typed event fixed onto a labelled event handle: %+v, want New and no handle", g)
	}
}
