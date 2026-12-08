package promotealign_test

import (
	"bytes"
	"encoding/json"
	"errors"
	"fmt"
	"reflect"
	"slices"
	"strings"
	"testing"

	"github.com/Jake-Robins-Studios/provenencia/core/database"
	"github.com/Jake-Robins-Studios/provenencia/core/database/artifacts"
	"github.com/Jake-Robins-Studios/provenencia/core/database/databasetest"
	"github.com/Jake-Robins-Studios/provenencia/core/database/effects"
	"github.com/Jake-Robins-Studios/provenencia/core/database/evidencegraphs"
	"github.com/Jake-Robins-Studios/provenencia/core/database/evidencegraphs/evidencegraphstest"
	"github.com/Jake-Robins-Studios/provenencia/core/database/evidencelayer"
	"github.com/Jake-Robins-Studios/provenencia/core/database/evidencelayer/evidencelayertest"
	"github.com/Jake-Robins-Studios/provenencia/core/database/graphcache"
	"github.com/Jake-Robins-Studios/provenencia/core/database/graphcache/graphcachetest"
	"github.com/Jake-Robins-Studios/provenencia/core/database/graphfill"
	"github.com/Jake-Robins-Studios/provenencia/core/database/namealiases"
	"github.com/Jake-Robins-Studios/provenencia/core/database/nameformats"
	"github.com/Jake-Robins-Studios/provenencia/core/database/observations"
	"github.com/Jake-Robins-Studios/provenencia/core/database/observations/observationstest"
	"github.com/Jake-Robins-Studios/provenencia/core/database/promote"
	"github.com/Jake-Robins-Studios/provenencia/core/database/promotealign"
	"github.com/Jake-Robins-Studios/provenencia/core/database/rowchange"
	"github.com/Jake-Robins-Studios/provenencia/core/database/sources"
	"github.com/Jake-Robins-Studios/provenencia/core/database/subjects"
	"github.com/Jake-Robins-Studios/provenencia/core/datevalue/datevaluetest"
	"github.com/Jake-Robins-Studios/provenencia/core/graphalign"
	"github.com/Jake-Robins-Studios/provenencia/core/namevalue/namevaluetest"
	"github.com/Jake-Robins-Studios/provenencia/core/propertymeta"
	"github.com/Jake-Robins-Studios/provenencia/core/valuecompare"
	"github.com/Jake-Robins-Studios/provenencia/core/vocabkey"
	"github.com/Jake-Robins-Studios/provenencia/core/writes"
)

// warmFixture files a person with a dated birth on the fixture's Source and
// holds an incoming record of the same on another Source.
type warmFixture struct {
	f                         *fixture
	srcB                      sources.Source
	artB                      artifacts.Artifact
	member, memberBirth       subjects.Subject
	bPerson, bBirth           subjects.Subject
	personHandle, birthHandle []byte
}

func newWarmFixture(t *testing.T) *warmFixture {
	t.Helper()
	f := newFixture(t)
	member, memberBirth, ph, bh := f.filedBirth(f.source, f.artifact, "John Smith", 1817, nil, nil)
	srcB, artB := f.NewSource("Obituary")
	bPerson := f.Person(srcB, artB, "John Smith")
	bBirth := f.DatedBirth(srcB, artB, 1817)
	f.Participation(srcB, artB, bPerson, bBirth, "subject")
	return &warmFixture{f: f, srcB: srcB, artB: artB, member: member, memberBirth: memberBirth, bPerson: bPerson, bBirth: bBirth, personHandle: ph, birthHandle: bh}
}

// T-18 (AC-4.2): a second Propose on one Source, with no commit between,
// issues no query through the graph and one SELECT (MAX(revision)). The first
// built the shortlist index.
func TestProposeWarmIssuesNoQuery(t *testing.T) {
	w := newWarmFixture(t)
	cold := w.f.propose(w.f.Graph(w.srcB), nil)
	n := 0
	w.f.c.Graph().SetQueryCounterForTest(func() { n++ })
	selects := databasetest.CountSelects(t, w.f.c)
	warm := w.f.propose(w.f.Graph(w.srcB), nil)
	if n != 0 {
		t.Fatalf("the second Propose issued %d graph queries", n)
	}
	if selects.N() != 1 {
		t.Fatalf("the second Propose issued %d SELECTs, want 1 (MAX(revision))", selects.N())
	}
	if !reflect.DeepEqual(cold, warm) {
		t.Fatalf("warm Propose differs from cold:\ncold %+v\nwarm %+v", cold, warm)
	}
}

// T-19 (AC-4.3): after a commit that changes a member, a title or a handle,
// Propose follows it: the warm output is a fresh read's.
func TestMemoFollowsCommit(t *testing.T) {
	// compare warms the caches, applies the commit, and checks that the
	// output changed, and equals what a cold graph reads.
	compare := func(t *testing.T, w *warmFixture, commit func()) {
		t.Helper()
		beforeP := w.f.propose(w.f.Graph(w.srcB), nil)
		commit()
		warmP, _, warmPErr := promotealign.Propose(w.f.c, w.f.Graph(w.srcB), nil, nil)
		w.f.c.Graph().Drop()
		freshP, _, freshPErr := promotealign.Propose(w.f.c, w.f.Graph(w.srcB), nil, nil)
		if !sameErr(warmPErr, freshPErr) {
			t.Fatalf("errors differ: warm %v, fresh %v", warmPErr, freshPErr)
		}
		if !reflect.DeepEqual(warmP, freshP) {
			t.Errorf("warm Propose follows the commit wrongly:\nwarm  %+v\nfresh %+v", warmP, freshP)
		}
		if reflect.DeepEqual(beforeP, freshP) && freshPErr == nil {
			t.Errorf("the commit changed nothing the test can see")
		}
	}

	t.Run("a member's Observation edited", func(t *testing.T) {
		w := newWarmFixture(t)
		compare(t, w, func() { w.renameMember(t, "Jon Smyth") })
	})

	t.Run("a handle merged", func(t *testing.T) {
		w := newWarmFixture(t)
		compare(t, w, func() {
			w.mergePerson(t)
		})
	})
}

// citeName cites a second name on bPerson, an edit to Source B's graph
// that changes the values of a Subject a proposal ranked.
func (w *warmFixture) citeName(t *testing.T) {
	t.Helper()
	w.f.Cite(w.artB, w.bPerson, observations.Input{
		PropertyID: w.f.Prop("name").ID, Name: namevaluetest.Western("Johnny Smith"),
	})
}

// mergePerson merges the person's handle into another promoted person's and
// tells the graph.
func (w *warmFixture) mergePerson(t *testing.T) {
	t.Helper()
	other := w.f.Person(w.f.source, w.f.artifact, "Somebody Else")
	into := w.f.promote(other).Entity.ID
	db, err := w.f.c.DB()
	if err != nil {
		t.Fatal(err)
	}
	if _, err := db.Exec(`UPDATE canonical_entities SET merged_into_id = ? WHERE id = ?`, into, w.personHandle); err != nil {
		t.Fatal(err)
	}
	if err := w.f.c.Graph().OnCommit(effects.Commit{
		Activity: effects.Activity{Revision: 1 << 40}, Effects: effects.Set{Handles: [][]byte{w.personHandle}},
	}); err != nil {
		t.Fatal(err)
	}
}

// renameMember edits the member's name Observation to name.
func (w *warmFixture) renameMember(t *testing.T, name string) {
	t.Helper()
	listed, err := observationstest.ListBySubject(w.f.c, w.member.ID)
	if err != nil {
		t.Fatal(err)
	}
	for _, l := range listed {
		if l.PropertyID == nil || string(l.PropertyID) != string(w.f.Prop("name").ID) {
			continue
		}
		_, err := writes.Call(w.f.c, writes.Op{Action: "update_observation", UserID: userID}, func(tx *database.Tx) (observations.Observation, []rowchange.Change, error) {
			return observations.Update(tx, userID, observations.Input{
				ID: l.ID, SubjectID: w.member.ID, PropertyID: l.PropertyID, Name: namevaluetest.Western(name),
			})
		})
		if err != nil {
			t.Fatal(err)
		}
		return
	}
	t.Fatal("the member has no name Observation")
}

func sameErr(a, b error) bool {
	if a == nil || b == nil {
		return a == nil && b == nil
	}
	return errors.Is(a, promote.ErrInvalid) == errors.Is(b, promote.ErrInvalid)
}

// T-19 (D-21): a memoized layer and member values are never changed by a
// reader: Propose leaves them as they were stored.
func TestMemoIsNotMutated(t *testing.T) {
	w := newWarmFixture(t)
	w.f.propose(w.f.Graph(w.srcB), nil)
	first := w.snapshot(t)
	if len(first.Subjects) == 0 {
		t.Fatalf("nothing was memoized: %+v", first)
	}
	before := memoJSON(t, w)
	for i := 0; i < 2; i++ {
		w.f.propose(w.f.Graph(w.srcB), []graphalign.Fixed{{SubjectID: w.bPerson.ID, HandleID: w.personHandle}})
		if after := memoJSON(t, w); after != before {
			t.Fatalf("a read changed the memo:\nbefore %s\nafter  %s", before, after)
		}
		// The same layer, not a rebuilt copy.
		again := w.snapshot(t)
		if &again.Subjects[0] != &first.Subjects[0] {
			t.Fatal("the layer was rebuilt, not read from the memo")
		}
	}
}

// T-3 (AC-1.1): Propose holds the layer in the Layers entry, and
// evidencelayer.Load reads that layer with no query; a second Load shares it.
func TestLoadSharesPromotesMemo(t *testing.T) {
	w := newWarmFixture(t)
	graph := w.f.Graph(w.srcB)
	w.f.propose(graph, nil)
	stored, ok := evidencelayer.Layers.Peek(w.f.c.Graph(), graph)
	if !ok || len(stored.Subjects) == 0 {
		t.Fatalf("Propose held no layer with Subjects: %v, %v", stored, ok)
	}
	n := 0
	w.f.c.Graph().SetQueryCounterForTest(func() { n++ })
	got, err := evidencelayer.Load(w.f.c.Graph(), graph)
	if err != nil {
		t.Fatal(err)
	}
	if n != 0 {
		t.Fatalf("Load issued %d graph queries after a Propose", n)
	}
	if &got.Subjects[0] != &stored.Subjects[0] {
		t.Fatal("Load built its own layer, not the one Propose held")
	}
	again, err := evidencelayer.Load(w.f.c.Graph(), graph)
	if err != nil {
		t.Fatal(err)
	}
	if &again.Subjects[0] != &got.Subjects[0] {
		t.Fatal("a second Load did not share the held layer")
	}
}

// entriesWorld is two incoming graphs, each proposed, so the Layers and
// candidates entries hold both.
type entriesWorld struct {
	w    *warmFixture
	a, b []byte
	artB artifacts.Artifact
}

func newEntriesWorld(t *testing.T) entriesWorld {
	t.Helper()
	w := newWarmFixture(t)
	srcC, artC := w.f.NewSource("Register")
	w.f.Person(srcC, artC, "Mary Jones")
	e := entriesWorld{w: w, a: w.f.Graph(w.srcB), b: w.f.Graph(srcC), artB: w.artB}
	w.f.propose(e.a, nil)
	w.f.propose(e.b, nil)
	for _, id := range [][]byte{e.a, e.b} {
		if !e.layer(id) || !e.candidates(id) {
			t.Fatalf("after Propose graph %x holds layer %v, candidates %v", id, e.layer(id), e.candidates(id))
		}
	}
	return e
}

func (e entriesWorld) layer(id []byte) bool {
	_, ok := evidencelayer.Layers.Peek(e.w.f.c.Graph(), id)
	return ok
}

func (e entriesWorld) candidates(id []byte) bool {
	return promotealign.CandidatesHeldForTest(e.w.f.c.Graph(), id)
}

// TestNameRulesDropTheirEntries: a write that reports a name alias table or a
// name format profile, and a commit that carries name_rules, empty the alias
// index, the name format, the match index and what derives from them; a
// vocabulary commit leaves the name entries and a Structure commit alone does
// too.
func TestNameRulesDropTheirEntries(t *testing.T) {
	rulesSet := effects.Set{Lists: []effects.List{effects.ListNameRules}}
	commitSet := func(set effects.Set) func(t *testing.T, e entriesWorld) {
		return func(t *testing.T, e entriesWorld) {
			t.Helper()
			if err := e.w.f.c.Graph().OnCommit(effects.Commit{Activity: effects.Activity{Revision: 1 << 40}, Effects: set}); err != nil {
				t.Fatal(err)
			}
		}
	}
	tests := []struct {
		name      string
		step      func(t *testing.T, e entriesWorld)
		wantRules bool // the alias index and name format are held afterwards
		wantIndex bool // the match index is held afterwards
	}{
		{"an alias member write", func(t *testing.T, e entriesWorld) {
			t.Helper()
			// The fixture catalog is not seeded: install the product rows the write edits.
			if err := namealiases.Install(e.w.f.c); err != nil {
				t.Fatal(err)
			}
			var tableID []byte
			_, err := writes.RunChanges(e.w.f.c, writes.Op{Action: "edit_name_aliases", UserID: userID}, func(tx *database.Tx) ([]rowchange.Change, error) {
				if err := tx.QueryRow(`SELECT id FROM name_alias_tables WHERE key = 'abbreviations' AND origin = 'provenencia'`).Scan(&tableID); err != nil {
					return nil, err
				}
				if _, err := tx.Exec(`INSERT INTO name_alias_members (table_id, set_idx, token) VALUES (?, 99, 'plugh')`, tableID); err != nil {
					return nil, err
				}
				return []rowchange.Change{{EntityType: "name_alias_table", EntityID: tableID, Action: rowchange.ActionUpdate,
					Fields: map[string]rowchange.FieldDiff{"members": {Old: nil, New: "plugh"}}}}, nil
			})
			if err != nil {
				t.Fatal(err)
			}
		}, false, false},
		{"a name format label write", func(t *testing.T, e entriesWorld) {
			t.Helper()
			if err := nameformats.Install(e.w.f.c); err != nil {
				t.Fatal(err)
			}
			_, err := writes.RunChanges(e.w.f.c, writes.Op{Action: "edit_name_format", UserID: userID}, func(tx *database.Tx) ([]rowchange.Change, error) {
				loaded, err := nameformats.Load(tx)
				if err != nil {
					return nil, err
				}
				id := loaded.Profile.ID
				var old string
				if err := tx.QueryRow(`SELECT label FROM name_format_profiles WHERE id = ?`, id).Scan(&old); err != nil {
					return nil, err
				}
				if _, err := tx.Exec(`UPDATE name_format_profiles SET label = 'Edited' WHERE id = ?`, id); err != nil {
					return nil, err
				}
				return []rowchange.Change{*rowchange.Updated("name_format_profile", id, map[string]any{"label": old}, map[string]any{"label": "Edited"})}, nil
			})
			if err != nil {
				t.Fatal(err)
			}
		}, false, false},
		{"a vocabulary commit", commitSet(effects.Set{Lists: []effects.List{effects.ListPropertyVocabulary}}), true, false},
		{"a Structure commit with name rules", commitSet(effects.Set{Structure: true, Lists: rulesSet.Lists}), false, false},
		{"a Structure commit alone", commitSet(effects.Set{Structure: true}), true, false},
	}
	for _, tt := range tests {
		t.Run(tt.name, func(t *testing.T) {
			e := newEntriesWorld(t)
			g := e.w.f.c.Graph()
			held := func() (aliases, format, index bool) {
				_, aliases = namealiases.Index.Peek(g)
				_, format = nameformats.Default.Peek(g)
				_, index = promotealign.MatchIndex.Peek(g)
				return
			}
			if a, f, i := held(); !a || !f || !i {
				t.Fatalf("before the step: alias index %v, name format %v, match index %v, want all held", a, f, i)
			}
			tt.step(t, e)
			a, f, i := held()
			if a != tt.wantRules || f != tt.wantRules || i != tt.wantIndex {
				t.Errorf("alias index %v, name format %v, match index %v, want %v, %v, %v", a, f, i, tt.wantRules, tt.wantRules, tt.wantIndex)
			}
			if !tt.wantRules {
				counts := g.KeyCounts()
				if counts["evidencelayer.layers"] != 0 || counts["promotealign.candidates"] != 0 {
					t.Errorf("held %d layers and %d candidates, want none", counts["evidencelayer.layers"], counts["promotealign.candidates"])
				}
			}
		})
	}
}

// AC-4.1, AC-4.2, AC-4.3, AC-4.8: the Layers and candidates entries empty on
// a vocabulary commit and a name format change, drop only a deleted graph's
// candidates (a write that names a graph drops its layer alone), and pass
// Verify after a proposal and after an unproposed edit.
func TestEntriesFollowSignals(t *testing.T) {
	none := func(t *testing.T, e entriesWorld) {
		t.Helper()
		counts := e.w.f.c.Graph().KeyCounts()
		if counts["evidencelayer.layers"] != 0 || counts["promotealign.candidates"] != 0 {
			t.Fatalf("held %d layers and %d candidates, want none", counts["evidencelayer.layers"], counts["promotealign.candidates"])
		}
	}
	t.Run("a vocabulary commit", func(t *testing.T) {
		e := newEntriesWorld(t)
		if err := e.w.f.c.Graph().OnCommit(effects.Commit{
			Activity: effects.Activity{Revision: 1 << 40}, Effects: effects.Set{Lists: []effects.List{effects.ListPropertyVocabulary}},
		}); err != nil {
			t.Fatal(err)
		}
		none(t, e)
	})
	t.Run("a name rules commit", func(t *testing.T) {
		e := newEntriesWorld(t)
		if err := e.w.f.c.Graph().OnCommit(effects.Commit{
			Activity: effects.Activity{Revision: 1 << 40}, Effects: effects.Set{Lists: []effects.List{effects.ListNameRules}},
		}); err != nil {
			t.Fatal(err)
		}
		none(t, e)
	})
	t.Run("a write that names a graph", func(t *testing.T) {
		e := newEntriesWorld(t)
		e.w.citeName(t)
		if e.layer(e.a) {
			t.Error("the written graph kept its layer")
		}
		if !e.candidates(e.a) {
			t.Error("the written graph lost its candidates")
		}
		if !e.layer(e.b) || !e.candidates(e.b) {
			t.Errorf("the other graph lost layer %v, candidates %v", e.layer(e.b), e.candidates(e.b))
		}
	})
	t.Run("a graph delete", func(t *testing.T) {
		e := newEntriesWorld(t)
		g := e.w.f.c.Graph()
		c := evidencegraphstest.Create(t, e.w.f.c, evidencelayertest.UserID, e.w.srcB.ID, "Empty", e.artB.ID)
		promotealign.HoldCandidatesForTest(g, c.ID, 1, 1)
		if !e.candidates(c.ID) {
			t.Fatal("setup: the new graph holds no candidates")
		}
		e.w.f.Run("delete_evidence_graph", func(tx *database.Tx) ([]rowchange.Change, error) {
			return evidencegraphs.Delete(tx, evidencelayertest.UserID, c.ID)
		})
		if e.candidates(c.ID) {
			t.Error("the deleted graph kept its candidates")
		}
		if !e.candidates(e.a) || !e.candidates(e.b) {
			t.Errorf("the other graphs lost candidates: a %v, b %v", e.candidates(e.a), e.candidates(e.b))
		}
	})
	t.Run("Verify after an unproposed edit", func(t *testing.T) {
		t.Setenv("PROVENENCIA_GRAPH_VERIFY", "1")
		e := newEntriesWorld(t)
		// Each Cite is a commit, so Verify runs after it: a held ranking for a
		// Subject whose values changed is legal until the next proposal.
		e.w.citeName(t)
	})
	t.Run("Verify after a proposal", func(t *testing.T) {
		t.Setenv("PROVENENCIA_GRAPH_VERIFY", "1")
		e := newEntriesWorld(t)
		if err := e.w.f.c.Graph().OnCommit(effects.Commit{
			Activity: effects.Activity{Revision: 2000}, Effects: effects.Set{SourceScopes: [][]byte{e.w.f.source.ID}},
		}); err != nil {
			t.Fatalf("Verify after a proposal: %v", err)
		}
	})
	t.Run("Verify of candidates held for no Evidence graph", func(t *testing.T) {
		e := newEntriesWorld(t)
		g := e.w.f.c.Graph()
		missing := bytes.Repeat([]byte{0xee}, 16)
		promotealign.HoldCandidatesForTest(g, missing, 1, 1)
		err := g.Verify()
		if err == nil || !strings.Contains(err.Error(), "which is no Evidence graph") {
			t.Fatalf("Verify = %v, want the no Evidence graph error", err)
		}
	})
}

// AC-1.1 to AC-1.4: a proposal after a write that names its graph ranks only
// the Subjects that are new or whose values changed, and equals one on a
// dropped graph.
func TestCandidatesKeepRankingsAcrossSaves(t *testing.T) {
	tests := []struct {
		name string
		// write makes the save and returns the Subjects a proposal then ranks.
		write func(t *testing.T, w *warmFixture, lone subjects.Subject) []subjects.Subject
	}{
		{"a promote of a Subject no other shares a name with", func(t *testing.T, w *warmFixture, lone subjects.Subject) []subjects.Subject {
			w.f.promote(lone)
			return nil
		}},
		{"a name cited", func(t *testing.T, w *warmFixture, _ subjects.Subject) []subjects.Subject {
			w.citeName(t)
			return []subjects.Subject{w.bPerson}
		}},
		{"a Subject added", func(t *testing.T, w *warmFixture, _ subjects.Subject) []subjects.Subject {
			return []subjects.Subject{w.f.Person(w.srcB, w.artB, "Mary Quux")}
		}},
		{"a name cited on a fixed Subject", func(t *testing.T, w *warmFixture, _ subjects.Subject) []subjects.Subject {
			skip := []graphalign.Fixed{{SubjectID: w.bPerson.ID, Target: graphalign.TargetSkip}}
			graph := w.f.Graph(w.srcB)
			w.f.propose(graph, skip)
			w.citeName(t)
			w.f.propose(graph, skip)
			if promotealign.HeldSubjectsForTest(w.f.c.Graph(), graph)[string(w.bPerson.ID)] {
				t.Error("the memo holds the fixed Subject")
			}
			return []subjects.Subject{w.bPerson}
		}},
	}
	for _, tc := range tests {
		t.Run(tc.name, func(t *testing.T) {
			w := newWarmFixture(t)
			lone := w.f.Person(w.srcB, w.artB, "Lone A Person")
			graph := w.f.Graph(w.srcB)
			w.f.propose(graph, nil)
			var want [][]byte
			for _, s := range tc.write(t, w, lone) {
				want = append(want, s.ID)
			}
			slices.SortFunc(want, bytes.Compare)
			got, err := promotealign.ToRankForTest(w.f.c, graph)
			if err != nil {
				t.Fatal(err)
			}
			if !slices.EqualFunc(got, want, bytes.Equal) {
				t.Fatalf("a proposal would rank %x, want %x", got, want)
			}
			warm := w.f.propose(graph, nil)
			w.f.c.Graph().Drop()
			fresh := w.f.propose(graph, nil)
			if !reflect.DeepEqual(warm, fresh) {
				t.Errorf("the proposal after the write differs from one on a dropped graph:\nwarm  %+v\nfresh %+v", warm, fresh)
			}
		})
	}
}

// AC-2.2: the memo holds nothing for a Subject that is deleted.
func TestCandidatesForgetDeletedSubjects(t *testing.T) {
	w := newWarmFixture(t)
	gone := w.f.Bare(w.srcB, "person")
	graph := w.f.Graph(w.srcB)
	w.f.propose(graph, nil)
	g := w.f.c.Graph()
	if !promotealign.HeldSubjectsForTest(g, graph)[string(gone.ID)] {
		t.Fatal("setup: the first proposal did not rank the bare Subject")
	}
	w.f.Run("delete_subject", func(tx *database.Tx) ([]rowchange.Change, error) {
		return subjects.Delete(tx, userID, gone.ID)
	})
	w.f.propose(graph, nil)
	held := promotealign.HeldSubjectsForTest(g, graph)
	if held[string(gone.ID)] {
		t.Error("the memo still holds the deleted Subject")
	}
	if !held[string(w.bPerson.ID)] || !held[string(w.bBirth.ID)] {
		t.Errorf("the memo lost a Subject that remains: %v", held)
	}
}

// AC-4.9: Verify reads the entries without counting a use, so a commit with
// Verify on leaves every entry's use order as one with Verify off: the key
// that leaves next is the same.
func TestVerifyLeavesEntriesAlone(t *testing.T) {
	for _, verify := range []string{"1", "0"} {
		t.Run("verify="+verify, func(t *testing.T) {
			t.Setenv("PROVENENCIA_GRAPH_VERIFY", verify)
			e := newEntriesWorld(t)
			g := e.w.f.c.Graph()
			// Six graphs, so a Check that touched keys in map order would
			// leave a least recently used only one time in six.
			ids := [][]byte{e.a, e.b}
			for i := 0; i < 4; i++ {
				src, art := e.w.f.NewSource(fmt.Sprintf("Extra %d", i))
				e.w.f.Person(src, art, "Mary Jones")
				id := e.w.f.Graph(src)
				e.w.f.propose(id, nil)
				ids = append(ids, id)
			}
			// A fresh read of every graph's records and loaded graph, in order, so a is the least recently used of each entry.
			for _, id := range ids {
				if _, err := graphfill.EvidenceGraph(g, id); err != nil {
					t.Fatal(err)
				}
			}
			if _, err := graphfill.RecordsOf(g, ids, g.NoPageInputs()); err != nil {
				t.Fatal(err)
			}
			for _, id := range ids {
				graphfill.Records.Peek(g, id)
				if _, err := evidencelayer.Load(g, id); err != nil {
					t.Fatal(err)
				}
				if !e.candidates(id) {
					t.Fatalf("graph %x holds no candidates", id)
				}
			}
			// Full caps on every entry, then a commit naming none of the graphs.
			graphfill.Graphs.SetCapForTest(g, len(ids))
			graphfill.Records.SetCapForTest(g, len(ids))
			evidencelayer.Layers.SetCapForTest(g, len(ids))
			promotealign.SetCandidatesCapForTest(g, len(ids))
			t.Cleanup(func() {
				graphfill.Graphs.SetCapForTest(g, 0)
				graphfill.Records.SetCapForTest(g, 0)
				evidencelayer.Layers.SetCapForTest(g, 0)
				promotealign.SetCandidatesCapForTest(g, 0)
			})
			if err := g.OnCommit(effects.Commit{
				Activity: effects.Activity{Revision: 3000}, Effects: effects.Set{SourceScopes: [][]byte{e.w.f.source.ID}},
			}); err != nil {
				t.Fatal(err)
			}
			// Another key arrives at each full entry: a, the least recently
			// used, leaves and the rest stay.
			c := bytes.Repeat([]byte{9}, 16)
			evidencelayer.Layers.Set(g, c, evidencelayer.Layer{})
			graphfill.Graphs.Set(g, c, graphcache.EvidenceGraph{})
			graphfill.Records.Set(g, c, nil)
			promotealign.HoldCandidatesForTest(g, c, 0, 0)
			for name, got := range map[string][2]bool{
				"graphs":     held(ids, func(id []byte) bool { return peekGraph(g, id) }),
				"records":    held(ids, func(id []byte) bool { return peekRecords(g, id) }),
				"layers":     held(ids, e.layer),
				"candidates": held(ids, e.candidates),
			} {
				if got[0] || !got[1] {
					t.Errorf("%s: a held %v, the rest held %v, want a evicted and the rest held", name, got[0], got[1])
				}
			}
		})
	}
}

// held is whether the first id is held, and whether all the others are.
func held(ids [][]byte, has func([]byte) bool) [2]bool {
	rest := true
	for _, id := range ids[1:] {
		rest = rest && has(id)
	}
	return [2]bool{has(ids[0]), rest}
}

func peekGraph(g *graphcache.Graph, id []byte) bool {
	_, ok := graphfill.PeekEvidenceGraph(g, id)
	return ok
}

func peekRecords(g *graphcache.Graph, id []byte) bool {
	_, ok := graphfill.Records.Peek(g, id)
	return ok
}

// snapshot is the layer of the incoming Source's graph, as the memo holds it
// once a Propose has run.
func (w *warmFixture) snapshot(t *testing.T) evidencelayer.Layer {
	t.Helper()
	return w.f.Layer(w.f.Graph(w.srcB))
}

func memoJSON(t *testing.T, w *warmFixture) string {
	t.Helper()
	snap := w.snapshot(t)
	b, err := json.Marshal(snap)
	if err != nil {
		t.Fatal(err)
	}
	return string(b)
}

// AC-2.1, AC-2.2: Warm builds a profile for every unmerged handle of a primary
// kind, and a proposal reads them without changing the entry or a Subject in it.
func TestMatchIndexHoldsEveryHandle(t *testing.T) {
	w := newWarmFixture(t)
	w.f.promote(w.f.Place(w.f.source, w.f.artifact, "Springfield"))
	c := w.f.c
	g := c.Graph()
	g.Drop()
	if _, ok := promotealign.MatchIndex.Peek(g); ok {
		t.Fatal("a dropped graph holds a match index")
	}
	if err := promotealign.Warm(c); err != nil {
		t.Fatal(err)
	}
	want := 0
	for _, kind := range vocabkey.PrimaryKinds() {
		nodes, err := g.Kind(graphcachetest.SubjectTypeID(t, c, kind))
		if err != nil {
			t.Fatal(err)
		}
		want += len(nodes)
	}
	if got := promotealign.HandlesHeldForTest(g); want == 0 || got != want {
		t.Fatalf("the match index holds %d handles, want the %d unmerged handles of a primary kind", got, want)
	}
	graphcachetest.AssertKindsLoaded(t, c, vocabkey.PrimaryKinds()...)
	person, ok := promotealign.HandleForTest(g, w.personHandle)
	if !ok || len(person.Values[vocabkey.PropertyLifespan]) == 0 {
		t.Errorf("the person's held profile has no lifespan: %+v (held %v)", person, ok)
	}
	before, _ := promotealign.MatchIndex.Peek(g)
	for i := 0; i < 2; i++ {
		w.f.propose(w.f.Graph(w.srcB), nil)
	}
	if after, _ := promotealign.MatchIndex.Peek(g); after != before {
		t.Error("a proposal replaced the match index")
	}
	t.Setenv("PROVENENCIA_GRAPH_VERIFY", "1")
	if err := g.Verify(); err != nil {
		t.Errorf("Verify after two proposals: %v", err)
	}
}

// unpromote deletes the handle of a promoted Subject.
func (f *fixture) unpromote(t *testing.T, s subjects.Subject) {
	t.Helper()
	_, err := writes.RunChanges(f.c, writes.Op{Action: "unpromote_subject", UserID: userID}, func(tx *database.Tx) ([]rowchange.Change, error) {
		return promote.Unpromote(tx, userID, s.ID)
	})
	if err != nil {
		t.Fatal(err)
	}
}

// AC-1.1, AC-1.2, AC-1.3: a commit patches the match index instead of dropping
// it. After each write the index is held, Verify finds it equal to a fresh
// build, and the next proposal equals one on a dropped graph.
func TestMatchIndexFollowsCommits(t *testing.T) {
	t.Setenv("PROVENENCIA_GRAPH_VERIFY", "1")
	tests := []struct {
		name  string
		write func(t *testing.T, w *warmFixture)
	}{
		{"a new filed person", func(t *testing.T, w *warmFixture) {
			srcC, artC := w.f.NewSource("Parish register")
			w.f.filedBirth(srcC, artC, "Jane Doe", 1820, nil, nil)
		}},
		{"a name edited", func(t *testing.T, w *warmFixture) {
			g := w.f.c.Graph()
			before, ok := promotealign.HandleForTest(g, w.personHandle)
			if !ok {
				t.Fatal("the person handle is not held")
			}
			w.renameMember(t, "Jon Smyth")
			after, ok := promotealign.HandleForTest(g, w.personHandle)
			if !ok || reflect.DeepEqual(before.Values, after.Values) {
				t.Fatalf("the held profile did not change: before %+v, after %+v (held %v)", before.Values, after.Values, ok)
			}
			found := false
			for _, id := range promotealign.IndexedForTest(g, "person", after.Values) {
				found = found || bytes.Equal(id, w.personHandle)
			}
			if !found {
				t.Error("a Lookup with the new profile's values does not return the handle")
			}
		}},
		{"an event date edited", func(t *testing.T, w *warmFixture) {
			w.f.Cite(w.f.artifact, w.memberBirth, observations.Input{
				PropertyID: w.f.Prop("date").ID, Date: datevaluetest.YMD(1818, 0, 0),
			})
		}},
		{"a participation added", func(t *testing.T, w *warmFixture) {
			d := w.f.DatedOn(w.f.source, w.f.artifact, "death", 1880, 0, 0)
			w.f.Participation(w.f.source, w.f.artifact, w.member, d, "subject")
			w.f.promote(d)
		}},
		{"a handle merged", func(t *testing.T, w *warmFixture) {
			w.mergePerson(t)
			if _, ok := promotealign.HandleForTest(w.f.c.Graph(), w.personHandle); ok {
				t.Error("the merged handle is still held")
			}
		}},
		{"a Subject unpromoted", func(t *testing.T, w *warmFixture) {
			w.f.unpromote(t, w.member)
			if _, ok := promotealign.HandleForTest(w.f.c.Graph(), w.personHandle); ok {
				t.Error("the deleted handle is still held")
			}
		}},
		{"a place renamed", func(t *testing.T, w *warmFixture) {
			place := w.f.Place(w.f.source, w.f.artifact, "Springfield")
			w.f.promote(place)
			w.f.Cite(w.f.artifact, place, observations.Input{
				PropertyID: w.f.Prop("toponym").ID, Scalar: propertymeta.TextScalar("Shelbyville"),
			})
		}},
		{"an event deleted", func(t *testing.T, w *warmFixture) {
			w.f.unpromote(t, w.memberBirth)
			if _, ok := promotealign.HandleForTest(w.f.c.Graph(), w.birthHandle); ok {
				t.Error("the deleted event handle is still held")
			}
		}},
	}
	for _, tc := range tests {
		t.Run(tc.name, func(t *testing.T) {
			w := newWarmFixture(t)
			c := w.f.c
			g := c.Graph()
			g.Drop()
			if err := promotealign.Warm(c); err != nil {
				t.Fatal(err)
			}
			tc.write(t, w)
			if !stored(g) {
				t.Fatal("the write emptied the match index")
			}
			if err := g.Verify(); err != nil {
				t.Fatalf("Verify after the write: %v", err)
			}
			warm := w.f.propose(w.f.Graph(w.srcB), nil)
			g.Drop()
			fresh := w.f.propose(w.f.Graph(w.srcB), nil)
			if !reflect.DeepEqual(warm, fresh) {
				t.Errorf("the proposal after the write differs from one on a dropped graph:\nwarm  %+v\nfresh %+v", warm, fresh)
			}
		})
	}

	t.Run("a commit that changes no profile", func(t *testing.T) {
		w := newWarmFixture(t)
		g := w.f.c.Graph()
		graphB := w.f.Graph(w.srcB)
		w.f.propose(graphB, nil)
		before, _ := promotealign.MatchIndex.Peek(g)
		if !promotealign.CandidatesHeldForTest(g, graphB) {
			t.Fatal("setup: the proposal held no candidates")
		}
		if err := g.OnCommit(effects.Commit{
			Activity: effects.Activity{Revision: 1 << 41}, Effects: effects.Set{Handles: [][]byte{w.personHandle}},
		}); err != nil {
			t.Fatal(err)
		}
		if after, _ := promotealign.MatchIndex.Peek(g); after != before {
			t.Error("a commit that changed nothing replaced the match index")
		}
		if !promotealign.CandidatesHeldForTest(g, graphB) {
			t.Error("a commit that changed no profile emptied the candidates")
		}
		if !promotealign.HeldSubjectsForTest(g, graphB)[string(w.bPerson.ID)] {
			t.Error("a commit that changed no profile forgot a Subject")
		}
	})
}

// AC-1.1, AC-2.1 - AC-2.4: a commit that changes a handle forgets only the
// Subjects whose lookup keys meet a key that handle was filed under, before or
// after, and Verify finds every Subject left held equal to a fresh ranking.
func TestCandidatesFollowMovedKeys(t *testing.T) {
	t.Setenv("PROVENENCIA_GRAPH_VERIFY", "1")
	// held is what a Subject's state should be after the write: kept, forgotten,
	// or not asserted.
	type held int8
	const (
		kept held = iota
		forgotten
		either
	)
	tests := []struct {
		name                     string
		write                    func(t *testing.T, e entriesWorld) (newHandle []byte)
		bPerson, bBirth, cPerson held
		wantNewHandle            bool
	}{
		{"an unrelated person filed", func(t *testing.T, e entriesWorld) []byte {
			src, art := e.w.f.NewSource("Parish register")
			e.w.f.filedBirth(src, art, "Zebedee Quarrington", 1790, nil, nil)
			return nil
		}, kept, kept, kept, false},
		{"the member renamed", func(t *testing.T, e entriesWorld) []byte { e.w.renameMember(t, "Jon Smyth"); return nil },
			forgotten, kept, kept, false},
		{"the member's birth re-dated", func(t *testing.T, e entriesWorld) []byte {
			e.w.f.Cite(e.w.f.artifact, e.w.memberBirth, observations.Input{
				PropertyID: e.w.f.Prop("date").ID, Date: datevaluetest.YMD(1818, 0, 0),
			})
			return nil
		}, forgotten, forgotten, kept, false},
		{"a John Smith filed", func(t *testing.T, e entriesWorld) []byte {
			src, art := e.w.f.NewSource("Parish register")
			_, _, ph, _ := e.w.f.filedBirth(src, art, "John Smith", 1817, nil, nil)
			return ph
		}, forgotten, either, kept, true},
		{"the member merged", func(t *testing.T, e entriesWorld) []byte { e.w.mergePerson(t); return nil },
			forgotten, either, kept, false},
		{"the member unpromoted", func(t *testing.T, e entriesWorld) []byte { e.w.f.unpromote(t, e.w.member); return nil },
			forgotten, either, kept, false},
		{"an undated event filed", func(t *testing.T, e entriesWorld) []byte {
			src, art := e.w.f.NewSource("Parish register")
			e.w.f.promote(e.w.f.EventOn(src, art, "burial", nil))
			return nil
		}, kept, kept, kept, false},
	}
	for _, tc := range tests {
		t.Run(tc.name, func(t *testing.T) {
			e := newEntriesWorld(t)
			g := e.w.f.c.Graph()
			var cPerson string
			for id := range promotealign.HeldSubjectsForTest(g, e.b) {
				cPerson = id
			}
			if cPerson == "" {
				t.Fatal("setup: graph C holds no Subject")
			}
			newHandle := tc.write(t, e)
			heldB := promotealign.HeldSubjectsForTest(g, e.a)
			for _, c := range []struct {
				what string
				id   string
				want held
				got  bool
			}{
				{"B's person", string(e.w.bPerson.ID), tc.bPerson, heldB[string(e.w.bPerson.ID)]},
				{"B's birth", string(e.w.bBirth.ID), tc.bBirth, heldB[string(e.w.bBirth.ID)]},
				{"C's person", cPerson, tc.cPerson, promotealign.HeldSubjectsForTest(g, e.b)[cPerson]},
			} {
				if c.want != either && c.got != (c.want == kept) {
					t.Errorf("%s held = %v, want %v", c.what, c.got, c.want == kept)
				}
			}
			warm := e.w.f.propose(e.a, nil)
			g.Drop()
			fresh := e.w.f.propose(e.a, nil)
			if !reflect.DeepEqual(warm, fresh) {
				t.Errorf("the proposal after the write differs from one on a dropped graph:\nwarm  %+v\nfresh %+v", warm, fresh)
			}
			if tc.wantNewHandle {
				row := rowFor(fresh, e.w.bPerson.ID)
				found := row.Target == graphalign.TargetHandle && bytes.Equal(row.HandleID, newHandle)
				for _, a := range row.Alternatives {
					found = found || bytes.Equal(a.HandleID, newHandle)
				}
				if !found {
					t.Errorf("the new handle %x is neither the row's target nor an alternative: %+v", newHandle, row)
				}
			}
		})
	}
}

// S11-21 D-8 (AC-4.1, AC-4.2, AC-4.3): a Subject's remembered candidates never
// outlive the index or the Source edit they were ranked against: the next
// proposal equals one on a dropped graph.
func TestCandidatesMemoFollowsCommits(t *testing.T) {
	tests := []struct {
		name   string
		change func(w *warmFixture) (newHandle []byte)
	}{
		{"no commit", func(*warmFixture) []byte { return nil }},
		{"a handle commit", func(w *warmFixture) []byte {
			srcC, artC := w.f.NewSource("Parish register")
			_, _, ph, _ := w.f.filedBirth(srcC, artC, "John Smith", 1817, nil, nil)
			return ph
		}},
		{"a vocabulary commit", func(w *warmFixture) []byte {
			if err := w.f.c.Graph().OnCommit(effects.Commit{
				Activity: effects.Activity{Revision: 1 << 40}, Effects: effects.Set{Lists: []effects.List{effects.ListPropertyVocabulary}},
			}); err != nil {
				t.Fatal(err)
			}
			return nil
		}},
		{"a name rules commit", func(w *warmFixture) []byte {
			if err := w.f.c.Graph().OnCommit(effects.Commit{
				Activity: effects.Activity{Revision: 1 << 40}, Effects: effects.Set{Lists: []effects.List{effects.ListNameRules}},
			}); err != nil {
				t.Fatal(err)
			}
			return nil
		}},
		{"a Source edit", func(w *warmFixture) []byte {
			w.citeName(t)
			return nil
		}},
	}
	for _, tc := range tests {
		t.Run(tc.name, func(t *testing.T) {
			w := newWarmFixture(t)
			graph := w.f.Graph(w.srcB)
			w.f.propose(graph, nil)
			newHandle := tc.change(w)
			warm := w.f.propose(graph, nil)
			w.f.c.Graph().Drop()
			fresh := w.f.propose(graph, nil)
			if !reflect.DeepEqual(warm, fresh) {
				t.Fatalf("the proposal after the change differs from a fresh one:\nwarm  %+v\nfresh %+v", warm, fresh)
			}
			if newHandle == nil {
				return
			}
			row := rowFor(fresh, w.bPerson.ID)
			found := row.Target == graphalign.TargetHandle && bytes.Equal(row.HandleID, newHandle)
			for _, a := range row.Alternatives {
				found = found || bytes.Equal(a.HandleID, newHandle)
			}
			if !found {
				t.Errorf("the new handle %x is neither the row's target nor an alternative: %+v", newHandle, row)
			}
		})
	}
}

// T-2 (AC-1.2): Warm builds the match index, so a proposal on another Source
// builds no new one and loads no kind.
func TestWarmBuildsTheIndex(t *testing.T) {
	w := newWarmFixture(t)
	c := w.f.c
	g := c.Graph()
	g.Drop()
	if err := promotealign.Warm(c); err != nil {
		t.Fatal(err)
	}
	built, ok := promotealign.MatchIndex.Peek(g)
	if !ok {
		t.Fatal("Warm built no index")
	}
	graphcachetest.AssertKindsLoaded(t, c, vocabkey.PrimaryKinds()...)
	w.f.propose(w.f.Graph(w.srcB), nil)
	if after, _ := promotealign.MatchIndex.Peek(g); after != built {
		t.Error("a proposal rebuilt the index")
	}
}

// The match index drops as it is declared: a Source-only commit and a handle
// commit (which patches it) keep it; a vocabulary commit, a new alias index and
// Drop empty it.
func TestMatchIndexDrops(t *testing.T) {
	w := newWarmFixture(t)
	c := w.f.c
	g := c.Graph()
	warm := func() {
		t.Helper()
		g.Drop()
		if err := promotealign.Warm(c); err != nil {
			t.Fatal(err)
		}
		if !stored(g) {
			t.Fatal("Warm stored no match index")
		}
	}
	rev := int64(1000)
	commit := func(set effects.Set) {
		t.Helper()
		rev++
		if err := g.OnCommit(effects.Commit{Activity: effects.Activity{Revision: rev}, Effects: set}); err != nil {
			t.Fatal(err)
		}
	}
	warm()
	commit(effects.Set{SourceScopes: [][]byte{w.f.source.ID}})
	if !stored(g) {
		t.Error("a Source-only commit dropped the match index")
	}
	commit(effects.Set{Handles: [][]byte{w.personHandle}})
	if !stored(g) {
		t.Error("a handle commit dropped the match index")
	}
	warm()
	commit(effects.Set{Lists: []effects.List{effects.ListPropertyVocabulary}})
	if stored(g) {
		t.Error("a vocabulary commit left the match index")
	}
	warm()
	commit(effects.Set{Lists: []effects.List{effects.ListSourceVocabulary}})
	if !stored(g) {
		t.Error("a Source vocabulary commit dropped the match index")
	}
	namealiases.Index.Set(g, valuecompare.AliasIndex{})
	if stored(g) {
		t.Error("a new alias index left the match index")
	}
	warm()
	g.Drop()
	if stored(g) {
		t.Error("Drop left the match index")
	}
}

func stored(g *graphcache.Graph) bool {
	_, ok := promotealign.MatchIndex.Peek(g)
	return ok
}

// With PROVENENCIA_GRAPH_VERIFY=1 a commit rebuilds the stored shortlist index
// and profiles and compares them.
func TestVerifyChecksMatchIndex(t *testing.T) {
	t.Setenv("PROVENENCIA_GRAPH_VERIFY", "1")
	w := newWarmFixture(t)
	c := w.f.c
	g := c.Graph()
	w.f.propose(w.f.Graph(w.srcB), nil)
	if !stored(g) {
		t.Fatal("setup: no match index")
	}
	if err := g.OnCommit(effects.Commit{Activity: effects.Activity{Revision: 2000}, Effects: effects.Set{SourceScopes: [][]byte{w.f.source.ID}}}); err != nil {
		t.Fatalf("a fresh match index failed Verify: %v", err)
	}
	if err := promotealign.EmptyShortlistForTest(c); err != nil {
		t.Fatal(err)
	}
	err := g.OnCommit(effects.Commit{Activity: effects.Activity{Revision: 2001}, Effects: effects.Set{SourceScopes: [][]byte{w.f.source.ID}}})
	if err == nil || !strings.Contains(err.Error(), "promotealign.matchindex") {
		t.Fatalf("a shortlist lacking a handle: error = %v, want one naming promotealign.matchindex", err)
	}
}
