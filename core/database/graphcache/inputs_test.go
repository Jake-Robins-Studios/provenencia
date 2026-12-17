package graphcache_test

import (
	"bytes"
	"slices"
	"testing"

	"github.com/Jake-Robins-Studios/provenencia/core/database/dbtest"
	"github.com/Jake-Robins-Studios/provenencia/core/database/graphcache"
	"github.com/Jake-Robins-Studios/provenencia/core/database/graphcache/graphcachetest"
	"github.com/Jake-Robins-Studios/provenencia/core/hops"
	"github.com/Jake-Robins-Studios/provenencia/core/vocabkey"
)

func keyOf(id []byte, bridge, endpoint string) graphcache.InputKey {
	return graphcache.InputKey{ID: id, Bridge: bridge, Endpoint: endpoint}
}

func sameKeys(t *testing.T, what string, got, want []graphcache.InputKey) {
	t.Helper()
	graphcache.SortInputKeys(want)
	if !slices.EqualFunc(got, want, graphcache.InputKey.Equal) {
		t.Fatalf("%s: got %+v, want %+v", what, got, want)
	}
}

func TestInputScope(t *testing.T) {
	c := graphcachetest.OpenCatalog(t)
	canon := graphcachetest.NewCanon(t, c)
	person, other := canon.Person(), canon.Person()
	birth := canon.Event(vocabkey.EventBirth)
	subject := canon.Join(person, birth, "subject")
	witness := canon.Join(other, birth, "witness")
	canon.Commit(person, other, birth, subject, witness)
	g := c.Graph()
	missing := bytes.Repeat([]byte{0xee}, 16)

	t.Run("the recorder hears Add", func(t *testing.T) {
		var heard []graphcache.InputKey
		g.SetInputRecorderForTest(func(k graphcache.InputKey) { heard = append(heard, k) })
		defer g.SetInputRecorderForTest(nil)
		k := keyOf(other, "", "")
		g.Inputs(person).Add(k)
		g.NoInputs().Add(k)
		if len(heard) != 2 || !heard[0].Equal(k) || !heard[1].Equal(k) {
			t.Fatalf("heard %+v, want the key twice", heard)
		}
		heard = nil
		if _, err := g.Inputs(person).Node(other); err != nil {
			t.Fatal(err)
		}
		if len(heard) != 1 {
			t.Fatalf("Node was heard %d times, want once", len(heard))
		}
	})
	t.Run("Node records the node's values", func(t *testing.T) {
		in := g.Inputs(person)
		if _, err := in.Node(other); err != nil {
			t.Fatal(err)
		}
		sameKeys(t, "other", in.Keys(), []graphcache.InputKey{keyOf(other, "", "")})
	})
	t.Run("Node of self records nothing", func(t *testing.T) {
		in := g.Inputs(person)
		if _, err := in.Node(person); err != nil {
			t.Fatal(err)
		}
		sameKeys(t, "self", in.Keys(), nil)
	})
	t.Run("Node of a missing id records it", func(t *testing.T) {
		in := g.Inputs(person)
		n, err := in.Node(missing)
		if err != nil || n != nil {
			t.Fatalf("node %v err %v", n, err)
		}
		sameKeys(t, "missing", in.Keys(), []graphcache.InputKey{keyOf(missing, "", "")})
	})
	t.Run("Follow records the bridge end and each association", func(t *testing.T) {
		in := g.Inputs(birth)
		links, err := in.Follow(person, hops.EventsOfSubject)
		if err != nil || len(links) != 1 {
			t.Fatalf("links %+v err %v", links, err)
		}
		sameKeys(t, "follow", in.Keys(), []graphcache.InputKey{
			keyOf(person, "participation", "person"), keyOf(subject, "", ""),
		})
	})
	t.Run("Follow of the dependent's own bridge end is kept", func(t *testing.T) {
		in := g.Inputs(person)
		if _, err := in.Follow(person, hops.EventsOfSubject); err != nil {
			t.Fatal(err)
		}
		sameKeys(t, "own end", in.Keys(), []graphcache.InputKey{
			keyOf(person, "participation", "person"), keyOf(subject, "", ""),
		})
	})
	t.Run("a filtered-out link is covered by the bridge end", func(t *testing.T) {
		in := g.Inputs(birth)
		links, err := in.Follow(other, hops.EventsOfSubject)
		if err != nil || len(links) != 0 {
			t.Fatalf("links %+v err %v", links, err)
		}
		sameKeys(t, "witness", in.Keys(), []graphcache.InputKey{keyOf(other, "participation", "person")})
	})
	t.Run("Nodes and NoInputs record nothing", func(t *testing.T) {
		in := g.Inputs(person)
		if err := in.Nodes([][]byte{other, birth}); err != nil {
			t.Fatal(err)
		}
		sameKeys(t, "nodes", in.Keys(), nil)
		none := g.NoInputs()
		if _, err := none.Node(other); err != nil {
			t.Fatal(err)
		}
		if _, err := none.Follow(person, hops.EventsOfSubject); err != nil {
			t.Fatal(err)
		}
		none.Add(keyOf(other, "", ""))
		sameKeys(t, "no inputs", none.Keys(), nil)
	})
	t.Run("Inputs(nil) keeps self keys", func(t *testing.T) {
		in := g.Inputs(nil)
		if _, err := in.Node(person); err != nil {
			t.Fatal(err)
		}
		sameKeys(t, "nil dependent", in.Keys(), []graphcache.InputKey{keyOf(person, "", "")})
	})
	t.Run("the recorder hears Node and Follow and no node values from Follow", func(t *testing.T) {
		rg := graphcache.Over(dbtest.MustDB(t, c))
		var heard []graphcache.InputKey
		rg.SetInputRecorderForTest(func(k graphcache.InputKey) { heard = append(heard, k) })
		if _, err := rg.Follow(person, hops.EventsOfSubject); err != nil {
			t.Fatal(err)
		}
		sameKeys(t, "follow", heard, []graphcache.InputKey{
			keyOf(person, "participation", "person"), keyOf(subject, "", ""),
		})
		heard = nil
		if _, err := rg.Node(person); err != nil {
			t.Fatal(err)
		}
		sameKeys(t, "node", heard, []graphcache.InputKey{keyOf(person, "", "")})
	})
}

func TestAssociationInputs(t *testing.T) {
	c := graphcachetest.OpenCatalog(t)
	canon := graphcachetest.NewCanon(t, c)
	person, other := canon.Person(), canon.Person()
	birth := canon.Event(vocabkey.EventBirth)
	subject := canon.Join(person, birth, "subject")
	moved := canon.Join(other, birth, "witness")
	canon.Commit(person, other, birth, subject, moved)
	g := c.Graph()
	got, err := g.AssociationInputs([][]byte{subject, person})
	if err != nil {
		t.Fatal(err)
	}
	if _, ok := got[string(person)]; ok || len(got) != 1 {
		t.Fatalf("a Person has no association inputs: %+v", got)
	}
	sameKeys(t, "participation", got[string(subject)], []graphcache.InputKey{
		keyOf(person, "participation", "person"), keyOf(birth, "participation", "event"),
	})

	// An end that is not rank 1 gives no key.
	db := dbtest.MustDB(t, c)
	if _, err := db.Exec(`UPDATE auto_reconciler_values SET rank = 2
		WHERE entity_id = ? AND value_entity_id = ?`, moved, other); err != nil {
		t.Fatal(err)
	}
	g.Drop()
	got, err = g.AssociationInputs([][]byte{moved})
	if err != nil {
		t.Fatal(err)
	}
	sameKeys(t, "rank 2 end", got[string(moved)], []graphcache.InputKey{keyOf(birth, "participation", "event")})
}

func idsEqual(got, want [][]byte) bool {
	return slices.EqualFunc(got, want, bytes.Equal)
}

func TestPageInputs(t *testing.T) {
	c := graphcachetest.OpenCatalog(t)
	canon := graphcachetest.NewCanon(t, c)
	person, other := canon.Person(), canon.Person()
	birth := canon.Event(vocabkey.EventBirth)
	subject := canon.Join(person, birth, "subject")
	canon.Commit(person, other, birth, subject)
	g := c.Graph()
	graphA := bytes.Repeat([]byte{0xa1}, 16)
	graphB := bytes.Repeat([]byte{0xa0}, 16)
	srcA := bytes.Repeat([]byte{0xb1}, 16)
	short := []byte{1, 2, 3}
	sorted := func(ids ...[]byte) [][]byte {
		out := slices.Clone(ids)
		slices.SortFunc(out, bytes.Compare)
		return out
	}

	t.Run("handles are distinct and in byte order", func(t *testing.T) {
		in := g.PageInputs()
		in.AddHandles(other, person, other)
		in.AddKeys(keyOf(person, "participation", "person"), keyOf(birth, "", ""))
		handles, graphs, sources := in.Lists()
		if want := sorted(person, other, birth); !idsEqual(handles, want) {
			t.Fatalf("handles %x, want %x", handles, want)
		}
		if len(graphs) != 0 || len(sources) != 0 {
			t.Fatalf("graphs %x sources %x, want none", graphs, sources)
		}
	})
	t.Run("Node and Follow record the handle and the follow's associations", func(t *testing.T) {
		in := g.PageInputs()
		if _, err := in.Node(other); err != nil {
			t.Fatal(err)
		}
		links, err := in.Follow(person, hops.EventsOfSubject)
		if err != nil || len(links) != 1 {
			t.Fatalf("links %+v err %v", links, err)
		}
		handles, _, _ := in.Lists()
		if want := sorted(other, person, subject); !idsEqual(handles, want) {
			t.Fatalf("handles %x, want %x", handles, want)
		}
	})
	t.Run("Cached records the id and never loads", func(t *testing.T) {
		fresh := graphcache.Over(dbtest.MustDB(t, c))
		in := fresh.PageInputs()
		if n, ok := in.Cached(person); n != nil || ok {
			t.Fatalf("Cached loaded: %v %v", n, ok)
		}
		if _, ok := fresh.Cached(person); ok {
			t.Fatal("the node was loaded")
		}
		handles, _, _ := in.Lists()
		if !idsEqual(handles, [][]byte{person}) {
			t.Fatalf("handles %x, want the id", handles)
		}
	})
	t.Run("Nodes records nothing", func(t *testing.T) {
		in := g.PageInputs()
		if err := in.Nodes([][]byte{person, other}); err != nil {
			t.Fatal(err)
		}
		if handles, _, _ := in.Lists(); len(handles) != 0 {
			t.Fatalf("handles %x, want none", handles)
		}
	})
	t.Run("graphs and Sources are distinct, sorted and 16 bytes", func(t *testing.T) {
		in := g.PageInputs()
		in.AddEvidenceGraphs(graphA, graphB, graphA, short)
		in.AddSources(srcA, srcA)
		in.AddHandles(short)
		handles, graphs, sources := in.Lists()
		if want := sorted(graphA, graphB); !idsEqual(graphs, want) {
			t.Fatalf("graphs %x, want %x", graphs, want)
		}
		if !idsEqual(sources, [][]byte{srcA}) {
			t.Fatalf("sources %x, want one", sources)
		}
		if len(handles) != 0 {
			t.Fatalf("handles %x, want the short id dropped", handles)
		}
	})
	t.Run("a test recorder hears the adds", func(t *testing.T) {
		var heard []graphcache.InputKey
		g.SetInputRecorderForTest(func(k graphcache.InputKey) { heard = append(heard, k) })
		defer g.SetInputRecorderForTest(nil)
		g.PageInputs().AddHandles(person)
		g.NoPageInputs().AddHandles(person)
		if len(heard) != 1 {
			t.Fatalf("heard %d keys, want the recording one only", len(heard))
		}
	})
	t.Run("NoPageInputs reads and records nothing", func(t *testing.T) {
		in := g.NoPageInputs()
		n, err := in.Node(person)
		if err != nil || n == nil {
			t.Fatalf("Node %v err %v", n, err)
		}
		links, err := in.Follow(person, hops.EventsOfSubject)
		if err != nil || len(links) != 1 {
			t.Fatalf("links %+v err %v", links, err)
		}
		in.Cached(person)
		in.AddHandles(person)
		in.AddEvidenceGraphs(graphA)
		in.AddSources(srcA)
		handles, graphs, sources := in.Lists()
		if handles != nil || graphs != nil || sources != nil {
			t.Fatalf("recorded %x %x %x", handles, graphs, sources)
		}
		var nilGraph *graphcache.Graph
		none := nilGraph.NoPageInputs()
		if n, err := none.Node(person); n != nil || err != nil {
			t.Fatalf("nil graph Node %v err %v", n, err)
		}
	})
}

func TestCommitMovesLinkEnds(t *testing.T) {
	tests := []struct {
		name     string
		change   func(canon *graphcachetest.Canon, join, d []byte) []byte
		wantHeld bool
	}{
		{"removed", func(c *graphcachetest.Canon, join, _ []byte) []byte { c.Remove(join); return join }, false},
		{"re-pointed", func(c *graphcachetest.Canon, join, d []byte) []byte { c.Repoint(join, "person", d); return join }, false},
		{"edited", func(c *graphcachetest.Canon, join, _ []byte) []byte { c.Retype(join, "role", "witness"); return join }, false},
		{"unrelated", func(c *graphcachetest.Canon, _, d []byte) []byte { c.Label(d, "Dee"); return d }, true},
	}
	for _, tc := range tests {
		t.Run(tc.name, func(t *testing.T) {
			defer graphcache.SnapshotRegistryForTest()()
			c := graphcachetest.OpenCatalog(t)
			g := c.Graph()
			canon := graphcachetest.NewCanon(t, c)
			p, d, event := canon.Person(), canon.Person(), canon.Event(vocabkey.EventBirth)
			join := canon.Join(p, event, "subject")
			x := bytes.Repeat([]byte{0xb1}, 16)
			kv := graphcache.RegisterKeyed(graphcache.KeyedEntry[string]{
				Name: "t.linkends", Cap: 4,
				Inputs: func(id []byte, _ string) []graphcache.InputKey {
					return []graphcache.InputKey{keyOf(p, "participation", "person")}
				},
			})
			canon.Commit(p, d, event, join)
			kv.Set(g, x, "v")
			g.DropNodesForTest()
			canon.Commit(tc.change(canon, join, d))
			if _, held := kv.Peek(g, x); held != tc.wantHeld {
				t.Fatalf("held %v, want %v", held, tc.wantHeld)
			}
		})
	}
}
