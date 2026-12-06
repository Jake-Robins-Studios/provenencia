package persondetail_test

import (
	"bytes"
	"strings"
	"testing"

	"github.com/Jake-Robins-Studios/provenencia/core/conclusiontitle"
	"github.com/Jake-Robins-Studios/provenencia/core/database"
	"github.com/Jake-Robins-Studios/provenencia/core/database/graphcache"
	"github.com/Jake-Robins-Studios/provenencia/core/database/graphcache/graphcachetest"
	"github.com/Jake-Robins-Studios/provenencia/core/database/persondetail"
	"github.com/Jake-Robins-Studios/provenencia/core/datevalue/datevaluetest"
	"github.com/Jake-Robins-Studios/provenencia/core/valuecompare"
	"github.com/Jake-Robins-Studios/provenencia/core/vocabkey"
)

// affWorld is a catalog with one person, Mary, and the organizations and
// memberships a case files for her.
type affWorld struct {
	t    *testing.T
	c    *database.Catalog
	k    *graphcachetest.Canon
	mary []byte
}

func newAffWorld(t *testing.T) *affWorld {
	t.Helper()
	c := graphcachetest.OpenCatalog(t)
	k := graphcachetest.NewCanon(t, c)
	return &affWorld{t: t, c: c, k: k, mary: k.Person()}
}

// org adds an organization titled by its name.
func (w *affWorld) org(name string) []byte {
	id := w.k.Entity("organization")
	w.k.Text(id, "organization_name", name)
	return id
}

// member files Mary as a member of org, as of year (0 for undated).
func (w *affWorld) member(org []byte, year int) []byte {
	m := w.k.Membership(w.mary, org, "member")
	if year != 0 {
		w.k.Date(m, vocabkey.PropertyAsOf, *datevaluetest.YMD(year, 0, 0))
	}
	return m
}

func (w *affWorld) read() ([]persondetail.Affiliation, *graphcache.PageInputs) {
	w.t.Helper()
	w.k.Commit()
	in := w.c.Graph().PageInputs()
	rows, err := persondetail.Affiliations(w.c, w.mary, in)
	if err != nil {
		w.t.Fatal(err)
	}
	return rows, in
}

func titles(rows []persondetail.Affiliation) string {
	var out []string
	for _, r := range rows {
		out = append(out, r.Organization.Names[0])
	}
	return strings.Join(out, ",")
}

func TestAffiliations(t *testing.T) {
	t.Run("dated rows come in date order, undated last", func(t *testing.T) {
		w := newAffWorld(t)
		w.member(w.org("A"), 1911)
		w.member(w.org("B"), 1901)
		w.member(w.org("C"), 0)
		rows, _ := w.read()
		if got := titles(rows); got != "B,A,C" {
			t.Errorf("order = %s, want B,A,C", got)
		}
		if rows[0].Dating.Kind != valuecompare.DatingAsOf || rows[2].Dating.Kind != valuecompare.DatingNone {
			t.Errorf("datings = %v, %v", rows[0].Dating.Kind, rows[2].Dating.Kind)
		}
		if rows[0].Role == nil || rows[0].Role.Key != "member" || rows[0].Role.Label == "" {
			t.Errorf("role = %+v, want the labelled member term", rows[0].Role)
		}
	})
	t.Run("equal datings keep title order", func(t *testing.T) {
		w := newAffWorld(t)
		w.member(w.org("Zeta Club"), 1911)
		w.member(w.org("Alpha Club"), 1911)
		rows, _ := w.read()
		if got := titles(rows); got != "Alpha Club,Zeta Club" {
			t.Errorf("order = %s", got)
		}
	})
	t.Run("two roles in one organization are two rows", func(t *testing.T) {
		w := newAffWorld(t)
		raf := w.org("Royal Air Force")
		private := w.member(raf, 1917)
		sergeant := w.k.Link(vocabkey.BridgeOrganizationMembership, map[string][]byte{"person": w.mary, "organization": raf}, "", "")
		w.k.UserTerm(sergeant, "membership_role", "sergeant")
		w.k.Date(sergeant, vocabkey.PropertyAsOf, *datevaluetest.YMD(1918, 0, 0))
		w.k.CommitVocabulary()
		rows, _ := w.read()
		if len(rows) != 2 || !bytes.Equal(rows[0].Association.ID, private) || !bytes.Equal(rows[1].Association.ID, sergeant) {
			t.Fatalf("rows = %d, want the 1917 membership then the 1918 one", len(rows))
		}
		if rows[1].Role == nil || rows[1].Role.Key != "sergeant" || rows[1].Role.Label != "sergeant" {
			t.Errorf("researcher role = %+v, want its catalog label", rows[1].Role)
		}
	})
	t.Run("a bare membership has zero values", func(t *testing.T) {
		w := newAffWorld(t)
		org := w.k.Entity("organization")
		w.k.Link(vocabkey.BridgeOrganizationMembership, map[string][]byte{"person": w.mary, "organization": org}, "", "")
		rows, _ := w.read()
		if len(rows) != 1 {
			t.Fatalf("rows = %d, want 1", len(rows))
		}
		r := rows[0]
		if r.Role != nil || r.Dating.Kind != valuecompare.DatingNone || len(r.Organization.Names) != 0 || r.Organization.Type.Term != nil {
			t.Errorf("row = %+v, want no role, dating, name or type", r)
		}
	})
	t.Run("label-titled typed organization", func(t *testing.T) {
		w := newAffWorld(t)
		org := w.k.Entity("organization")
		w.k.Label(org, "the Smith household")
		w.k.Term(org, "organization_type", "household")
		w.member(org, 0)
		rows, _ := w.read()
		if len(rows) != 1 {
			t.Fatalf("rows = %d, want 1", len(rows))
		}
		o := rows[0].Organization
		if o.TitleSource() != conclusiontitle.SourceLabel || o.Entity.Label != "the Smith household" {
			t.Errorf("title source = %q, label = %q, want the label", o.TitleSource(), o.Entity.Label)
		}
		if o.Type.Term == nil || o.Type.Term.Key != "household" {
			t.Errorf("type = %+v, want household", o.Type)
		}
	})
	t.Run("a participation is no membership", func(t *testing.T) {
		w := newAffWorld(t)
		w.k.Join(w.mary, w.k.Event(vocabkey.EventBirth), "subject")
		if rows, _ := w.read(); len(rows) != 0 {
			t.Errorf("rows = %d, want 0", len(rows))
		}
	})
	t.Run("another person's membership is no row", func(t *testing.T) {
		w := newAffWorld(t)
		w.k.Membership(w.k.Person(), w.org("A"), "member")
		if rows, _ := w.read(); len(rows) != 0 {
			t.Errorf("rows = %d, want 0", len(rows))
		}
	})
	t.Run("a provisional organization or association is no row", func(t *testing.T) {
		w := newAffWorld(t)
		provOrg := w.org("P")
		w.member(provOrg, 1901)
		provAssoc := w.member(w.org("Q"), 1901)
		w.k.Provisional(provOrg)
		w.k.Provisional(provAssoc)
		w.member(w.org("Kept"), 1911)
		w.k.Commit(provOrg, provAssoc)
		rows, _ := w.read()
		if got := titles(rows); got != "Kept" {
			t.Errorf("rows = %q, want Kept", got)
		}
	})
	t.Run("a merged organization has no row", func(t *testing.T) {
		w := newAffWorld(t)
		gone, survivor := w.org("Gone"), w.org("Survivor")
		w.member(gone, 1901)
		w.k.Merge(gone, survivor)
		w.k.Commit(gone, survivor)
		if rows, _ := w.read(); len(rows) != 0 {
			t.Errorf("rows = %q, want none until the membership is re-filed", titles(rows))
		}
	})
	t.Run("a person with no membership has none", func(t *testing.T) {
		w := newAffWorld(t)
		if rows, _ := w.read(); len(rows) != 0 {
			t.Errorf("rows = %d, want 0", len(rows))
		}
	})
}

func TestAffiliationsRecordInputs(t *testing.T) {
	w := newAffWorld(t)
	org := w.org("A")
	m := w.member(org, 1901)
	_, in := w.read()
	handles, _, _ := in.Lists()
	has := func(id []byte) bool {
		for _, h := range handles {
			if bytes.Equal(h, id) {
				return true
			}
		}
		return false
	}
	if !has(m) || !has(org) || !has(w.mary) {
		t.Errorf("recorded handles miss the membership, the organization or the person: %x", handles)
	}
}
