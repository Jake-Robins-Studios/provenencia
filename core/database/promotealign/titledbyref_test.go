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
			w.Add(r.Kind, r.HandleID)
			for _, a := range r.Alternatives {
				w.Add(r.Kind, a.HandleID)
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
