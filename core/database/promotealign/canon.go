package promotealign

import (
	"fmt"
	"reflect"

	"github.com/Jake-Robins-Studios/provenencia/core/database/canonlinks"
	"github.com/Jake-Robins-Studios/provenencia/core/database/graphcache"
	"github.com/Jake-Robins-Studios/provenencia/core/database/graphfill"
	"github.com/Jake-Robins-Studios/provenencia/core/database/valuerules"
	"github.com/Jake-Robins-Studios/provenencia/core/graphalign"
	"github.com/Jake-Robins-Studios/provenencia/core/kinship"
	"github.com/Jake-Robins-Studios/provenencia/core/subjectcompare"
	"github.com/Jake-Robins-Studios/provenencia/core/vocabkey"
	"github.com/Jake-Robins-Studios/provenencia/core/workcount"
)

// CandidateKeysChecked counts the held lookup keys forgetCandidates checks
// against a commit's moved keys. Tests only read it.
var CandidateKeysChecked = workcount.New("candidate keys checked")

// candidatesMemo is the ranking of each Subject of the graph's Evidence graph
// that a proposal ranked, kept with the values it was ranked from. Candidates
// depend on the Subject's values, the handles' profiles and the shortlist index,
// which the match index holds, so the entry is derived from it. A stored memo is
// never changed.
type candidatesMemo struct {
	bySubject map[string]rankedSubject
}

// rankedSubject is one ranked Subject: its kind and values (the live layer's
// map, never changed: a proposal ranks the Subject again when they differ), the
// shortlist lookup keys the ranking read (a commit that moves one of them
// forgets the Subject), and the candidate handle ids, in order ([][]byte{} for
// none).
type rankedSubject struct {
	kind   vocabkey.SubjectType
	values subjectcompare.Values
	keys   []string // Index.LookupKeys
	ids    [][]byte
}

// candidates holds each Evidence graph's candidatesMemo, keyed by graph id. It
// is emptied when the match index is dropped (a vocabulary, alias or name format
// change, or Drop); a commit that changes a handle forgets, through Narrow, the
// Subjects whose lookup keys meet a key that handle was filed under; a deleted
// graph (Set.Deleted) takes its memo with it. A write that only names a graph
// drops nothing: the next proposal ranks again each Subject that is missing or
// whose kind or values differ. It is registered in index.go's init, after the
// match index.
var candidates graphcache.Keyed[candidatesMemo]

// canonView is the canon one proposal reads, one handle at a time (S16-22): a
// handle's profile from the match index, its links from the canonlinks.Reader
// over the graph cache's nodes and kinship pivots, and each unfixed Subject's
// candidates from the candidates entry. It lives for one proposal and holds no
// answer past it. A read error is held in err and serves nothing after it;
// Propose returns it.
type canonView struct {
	m       *matchIndex
	reader  *canonlinks.Reader
	ranked  map[string][][]byte
	handles map[string]*graphalign.Handle
	links   map[string][]kinship.Link
	err     error
}

// newCanonView ranks the candidates of each layer Subject that is not fixed
// (loadCandidatesMemo) and opens the link reader. evidencelayer.Load keeps only
// Subjects of a kind the rules weigh, and Align's seed checks again.
func newCanonView(g *graphcache.Graph, graphID []byte, m *matchIndex, layer graphalign.Layer, fixed []graphalign.Fixed, cfg graphalign.Config) (*canonView, error) {
	todo := unfixed(layer, fixed)
	ranked := map[string][][]byte{}
	if len(todo) > 0 {
		known, err := loadCandidatesMemo(g, graphID, m, layer, todo, cfg)
		if err != nil {
			return nil, err
		}
		for _, s := range todo {
			if r, ok := known[string(s.ID)]; ok && len(r.ids) > 0 {
				ranked[string(s.ID)] = r.ids
			}
		}
	}
	reader, err := canonlinks.NewReader(g)
	if err != nil {
		return nil, err
	}
	return &canonView{
		m: m, reader: reader, ranked: ranked,
		handles: map[string]*graphalign.Handle{},
		links:   map[string][]kinship.Link{},
	}, nil
}

// unfixed is the layer's Subjects that no fixed entry names, in layer order.
func unfixed(layer graphalign.Layer, fixed []graphalign.Fixed) []graphalign.Subject {
	fixedSubjects := map[string]bool{}
	for _, f := range fixed {
		fixedSubjects[string(f.SubjectID)] = true
	}
	var todo []graphalign.Subject
	for _, s := range layer.Subjects {
		if !fixedSubjects[string(s.ID)] {
			todo = append(todo, s)
		}
	}
	return todo
}

// Handle is the match index's profile of an unmerged primary handle, nil for
// any other id. Align reads a handle by pointer and never writes it.
func (v *canonView) Handle(id []byte) *graphalign.Handle {
	if h, ok := v.handles[string(id)]; ok {
		return h
	}
	s, ok := v.m.handles[string(id)]
	if !ok {
		return nil
	}
	h := s
	v.handles[string(id)] = &h
	return &h
}

// Links is every link at the handle id whose far end is a handle, in
// canonlinks.Reader.Links order, read once per proposal. An id the match index
// does not hold has none. Once a read has failed it serves nothing.
func (v *canonView) Links(id []byte) []kinship.Link {
	if v.err != nil {
		return nil
	}
	if ls, ok := v.links[string(id)]; ok {
		return ls
	}
	if _, ok := v.m.handles[string(id)]; !ok {
		return nil
	}
	all, err := v.reader.Links(id)
	if err != nil {
		v.err = err
		return nil
	}
	kept := []kinship.Link{}
	for _, l := range all {
		if other, _, ok := l.From(id); ok {
			if _, held := v.m.handles[string(other)]; held {
				kept = append(kept, l)
			}
		}
	}
	v.links[string(id)] = kept
	return kept
}

// Candidates is the Subject's ranked candidate handle ids.
func (v *canonView) Candidates(subjectID []byte) [][]byte { return v.ranked[string(subjectID)] }

// loadCandidatesMemo is the ranked candidate ids of each Subject in todo:
// graphalign.Candidates over the handles the match index offers it, held in
// the candidates entry with the values it ranked. A commit forgets only the
// Subjects whose lookup keys it moved (forgetCandidates); a dropped match index
// empties the entry. It reads the stored memo and ranks only the Subjects of
// todo it lacks or holds under another kind or values (toRank). It stores a new
// map over the layer's Subjects and returns it, never changing the stored one:
// a todo Subject keeps or gets its entry, a fixed Subject keeps its held entry
// only while its kind and values are the layer's (it is never ranked here), and
// a Subject the layer lacks is left out. It does not run with no todo Subject,
// so a graph whose Subjects are all fixed keeps its memo as it was.
func loadCandidatesMemo(g *graphcache.Graph, graphID []byte, m *matchIndex, layer graphalign.Layer, todo []graphalign.Subject, cfg graphalign.Config) (map[string]rankedSubject, error) {
	var known map[string]rankedSubject
	if memo, ok := candidates.Peek(g, graphID); ok {
		known = memo.bySubject
	}
	ranked := rankCandidates(m, layer.Metas, toRank(known, todo), cfg)
	stored := make(map[string]rankedSubject, len(layer.Subjects))
	for _, s := range layer.Subjects {
		id := string(s.ID)
		if r, ok := ranked[id]; ok {
			stored[id] = r
		} else if r, ok := known[id]; ok && sameRanked(r, s) {
			r.values = s.Values
			stored[id] = r
		}
	}
	candidates.Set(g, graphID, candidatesMemo{bySubject: stored})
	return stored, nil
}

// toRank is the Subjects of todo to rank: those known holds no entry for, or
// holds one that sameRanked refuses, in todo order.
func toRank(known map[string]rankedSubject, todo []graphalign.Subject) []graphalign.Subject {
	var out []graphalign.Subject
	for _, s := range todo {
		if r, ok := known[string(s.ID)]; !ok || !sameRanked(r, s) {
			out = append(out, s)
		}
	}
	return out
}

// sameRanked reports whether the ranking r was made from the Subject's kind and
// values, the only parts of a Subject that ranking reads.
func sameRanked(r rankedSubject, s graphalign.Subject) bool {
	return string(r.kind) == s.Kind && reflect.DeepEqual(r.values, s.Values)
}

// forgetCandidates is the Narrow of candidates: after a commit that changed
// handles it forgets every Subject with a lookup key among the moved keys the
// match index reports, in its kind. The Subject is ranked again by
// loadCandidatesMemo on its graph's next proposal. A change that is not the
// match index's moved keys clears the entry; no moved key forgets nothing. A
// stored memo is never changed: one that loses a Subject is replaced by a copy.
func forgetCandidates(g *graphcache.Graph, k graphcache.Keyed[candidatesMemo], change any) {
	moved, ok := change.(map[movedKey]bool)
	if !ok {
		k.Clear(g)
		return
	}
	if len(moved) == 0 {
		return
	}
	k.Update(g, func(_ []byte, memo candidatesMemo) candidatesMemo {
		meets := func(r rankedSubject) bool {
			for _, key := range r.keys {
				CandidateKeysChecked.Add(1)
				if moved[movedKey{r.kind, key}] {
					return true
				}
			}
			return false
		}
		hit := false
		for _, r := range memo.bySubject {
			if meets(r) {
				hit = true
				break
			}
		}
		if !hit {
			return memo
		}
		kept := make(map[string]rankedSubject, len(memo.bySubject))
		for id, r := range memo.bySubject {
			if !meets(r) {
				kept[id] = r
			}
		}
		return candidatesMemo{bySubject: kept}
	})
}

// rankCandidates is the ranked candidate ids of each Subject: the handles the
// shortlist index offers it, ordered by graphalign.Candidates, with the kind,
// values and lookup keys it read. Every Subject has an entry, an empty list for none.
func rankCandidates(m *matchIndex, metas subjectcompare.Metas, subjects []graphalign.Subject, cfg graphalign.Config) map[string]rankedSubject {
	out := make(map[string]rankedSubject, len(subjects))
	for _, s := range subjects {
		kind := vocabkey.SubjectType(s.Kind)
		keys := m.shortlist.LookupKeys(kind, s.Values)
		ranked := [][]byte{}
		for _, h := range graphalign.Candidates(s.Kind, s.Values, seedHandles(m, kind, keys), metas, cfg) {
			ranked = append(ranked, h.ID)
		}
		out[string(s.ID)] = rankedSubject{kind: kind, values: s.Values, keys: keys, ids: ranked}
	}
	return out
}

// checkCandidates ranks each held Subject again from the values it was ranked
// from, with fresh handles and configuration, storing nothing, and compares. A
// held Subject that has since changed or been deleted is legal until the graph's
// next proposal replaces it, so the check does not read the graph's Subjects.
func checkCandidates(g *graphcache.Graph, graphID []byte, stored candidatesMemo) error {
	m, err := matchIndexOf(g)
	if err != nil {
		return err
	}
	if eg, err := graphfill.LoadEvidenceGraph(g, graphID); err != nil {
		return err
	} else if !eg.Found {
		return fmt.Errorf("promotealign: candidates are held for %x, which is no Evidence graph", graphID)
	}
	cfg, _, err := loadConfig(g)
	if err != nil {
		return err
	}
	metas, err := valuerules.Metas(g)
	if err != nil {
		return err
	}
	subjects := make([]graphalign.Subject, 0, len(stored.bySubject))
	for id, r := range stored.bySubject {
		subjects = append(subjects, graphalign.Subject{ID: []byte(id), Kind: string(r.kind), Values: r.values})
	}
	if !reflect.DeepEqual(rankCandidates(m, metas, subjects, cfg), stored.bySubject) {
		return fmt.Errorf("promotealign: the stored candidates of %x do not match a fresh ranking", graphID)
	}
	return nil
}
