package canonlinks

import (
	"bytes"
	"encoding/binary"
	"fmt"
	"reflect"
	"slices"

	"github.com/Jake-Robins-Studios/provenencia/core/database/graphcache"
	"github.com/Jake-Robins-Studios/provenencia/core/hops"
	"github.com/Jake-Robins-Studios/provenencia/core/kinship"
	"github.com/Jake-Robins-Studios/provenencia/core/matchregistry"
	"github.com/Jake-Robins-Studios/provenencia/core/segmentcompare"
	"github.com/Jake-Robins-Studios/provenencia/core/vocabkey"
)

// pivotKind says what a cached result is a result of.
type pivotKind int

const (
	// pivotEvent is what one event implies: the event patterns over the
	// event's participation links.
	pivotEvent pivotKind = iota + 1
	// pivotChain is what one person implies as the parent between: the
	// parent-of-parent chain over their relationship links and the births
	// they stand in.
	pivotChain
)

// pivotResult is one stored result. Results are shared and read-only.
type pivotResult struct {
	kind  pivotKind
	rules kinship.Rules
	links []kinship.Implied
	// inputs are the keys the derivation read, once each, sorted.
	inputs []graphcache.InputKey
	// events are the event results a chain was built from, sorted, once each.
	events [][]byte
}

// maxKeys caps each kinship entry: a crafted catalog cannot grow one past it,
// and past it the least recently used key leaves and is derived again on read.
const maxKeys = 65_536

// pivots holds what each event, or each person as the parent between, implies.
// A result records the keys its derivation read (Inputs), so a commit drops it
// through the graph cache's input index whatever nodes are loaded: an event's
// own values and its participation links, a person's own values and their
// relationship and participation links. A chain also names the event results
// it was built from (BuiltFrom), and leaves with any of them.
var pivots graphcache.Keyed[pivotResult]

func init() {
	pivots = graphcache.RegisterKeyed(graphcache.KeyedEntry[pivotResult]{
		Name:        "canonlinks.kinship",
		DerivedFrom: []graphcache.Source{graphcache.Vocabulary{}},
		Inputs:      func(_ []byte, r pivotResult) []graphcache.InputKey { return r.inputs },
		BuiltFrom:   func(_ []byte, r pivotResult) [][]byte { return r.events },
		Check:       check,
		Cap:         maxKeys,
	})
}

// check rebuilds a stored result from the cached nodes and the event results
// held, and compares the whole result: links, inputs and the events a chain
// names.
func check(g *graphcache.Graph, id []byte, res pivotResult) error {
	// The check must not load: it reads only nodes already cached.
	d, err := newDeriver(g, res.rules, cachedNodes(g))
	if err != nil {
		return err
	}
	rec := &recording{complete: true}
	d = d.scoped(rec)
	var links []kinship.Implied
	switch res.kind {
	case pivotEvent:
		links, err = d.eventLinks(id)
	case pivotChain:
		links, err = d.chainLinks(id, func(e []byte) ([]kinship.Implied, error) {
			held, ok := pivots.Held(g, e)
			if !ok || held.kind != pivotEvent {
				return nil, fmt.Errorf("canonlinks: stored result %x reads event %x, which is not held as an event result", id, e)
			}
			rec.events = append(rec.events, e)
			return held.links, nil
		})
	default:
		err = fmt.Errorf("canonlinks: stored result %x has kind %d", id, res.kind)
	}
	if err != nil {
		return err
	}
	if !reflect.DeepEqual(res, rec.result(res.kind, res.rules, links)) {
		return fmt.Errorf("canonlinks: stored result %x does not match a fresh derivation", id)
	}
	return nil
}

// recording is what one pivot's derivation read: the input keys, and for a
// chain the event results it names.
type recording struct {
	keys   []graphcache.InputKey
	events [][]byte
	// complete is false once an event read is not held as an event result.
	complete bool
}

// result is the pivotResult of a derivation that read this recording: the keys
// once each and the events sorted, once each.
func (r *recording) result(kind pivotKind, rules kinship.Rules, links []kinship.Implied) pivotResult {
	events := slices.Clone(r.events)
	slices.SortFunc(events, bytes.Compare)
	events = slices.CompactFunc(events, bytes.Equal)
	return pivotResult{kind: kind, rules: rules, links: links, inputs: graphcache.UniqueInputKeys(r.keys), events: events}
}

// nodeSource is the one load policy of a derivation: node reads one person's
// node, and load makes a set of nodes available to it.
type nodeSource struct {
	node func([]byte) (*graphcache.Node, error)
	load func([][]byte) error
}

// loadingNodes reads nodes from the graph, loading what is missing.
func loadingNodes(g *graphcache.Graph) nodeSource {
	return nodeSource{node: g.Node, load: g.Nodes}
}

// cachedNodes reads only nodes already cached, for a check, which must not
// load: a node that is not cached is an error, and a load does nothing.
func cachedNodes(g *graphcache.Graph) nodeSource {
	return nodeSource{
		node: func(id []byte) (*graphcache.Node, error) {
			n, ok := g.Cached(id)
			if !ok {
				return nil, fmt.Errorf("canonlinks: %x is not cached", id)
			}
			return n, nil
		},
		load: func([][]byte) error { return nil },
	}
}

// deriver derives one pivot's links from graph nodes, read through src.
type deriver struct {
	g             *graphcache.Graph
	src           nodeSource
	rules         kinship.Rules
	terms         segmentcompare.Terms
	eventTypeProp []byte
	personType    []byte
	// rec, when set, hears the keys the pivot's own reads record.
	rec *recording
}

// scoped is a copy of d that records into rec.
func (d *deriver) scoped(rec *recording) *deriver {
	c := *d
	c.rec = rec
	return &c
}

// pivotNode reads the pivot's node, recording its own values first: a node that
// does not exist yet is an input, so its creation drops the result.
func (d *deriver) pivotNode(id []byte) (*graphcache.Node, error) {
	if d.rec != nil {
		d.rec.keys = append(d.rec.keys, graphcache.NodeKey(id))
	}
	return d.src.node(id)
}

// follow returns n's links along h, and records the keys of that read.
func (d *deriver) follow(n *graphcache.Node, h hops.Hop) ([]graphcache.Link, error) {
	links, err := n.Follow(h)
	if err == nil && d.rec != nil {
		d.rec.keys = append(d.rec.keys, graphcache.FollowKeys(n.ID, h, links)...)
	}
	return links, err
}

func newDeriver(g *graphcache.Graph, rules kinship.Rules, src nodeSource) (*deriver, error) {
	terms, err := LoadTerms(g)
	if err != nil {
		return nil, err
	}
	v, err := g.Vocabulary()
	if err != nil {
		return nil, err
	}
	return &deriver{
		g: g, src: src, rules: rules, terms: terms,
		eventTypeProp: v.PropertyID(vocabkey.PropertyEventType, vocabkey.OriginProvenencia),
		personType:    v.TypeIDsByKey()[string(vocabkey.Person)],
	}, nil
}

// edge reads one link of n as an edge that stands for that link alone. It
// reads the neighbor when the neighbor is an event, which is where the event
// type may be; ok is false for an unregistered bridge or a neighbor that is no
// node.
func (d *deriver) edge(n *graphcache.Node, l graphcache.Link) (kinship.Edge, bool, error) {
	var nb *graphcache.Node
	if l.NeighborTypeKey == vocabkey.Event {
		var err error
		nb, err = d.src.node(l.Neighbor)
		if err != nil || nb == nil {
			return kinship.Edge{}, false, err
		}
	}
	from, to, keyFrom, keyTo, ok := d.edgeOf(n, l, nb)
	if !ok {
		return kinship.Edge{}, false, nil
	}
	return kinship.Edge{A: from, B: to, KeyA: keyFrom, KeyB: keyTo, Associations: [][]byte{l.Association}}, true, nil
}

// filedEdges reads each link filed on n that edge reads, in n.Links order.
func (d *deriver) filedEdges(n *graphcache.Node) ([]kinship.Edge, error) {
	return d.edgesOf(n, n.Links, "")
}

// relationshipEdges reads each relationship link of n that edge reads, in
// n.Links order: the links that are kin. A recording hears the relationship
// links at each end of n, which are the links read.
func (d *deriver) relationshipEdges(n *graphcache.Node) ([]kinship.Edge, error) {
	if d.rec != nil {
		for _, h := range []hops.Hop{hops.RelatedFromPerson, hops.RelatedToPerson} {
			if _, err := d.follow(n, h); err != nil {
				return nil, err
			}
		}
	}
	return d.edgesOf(n, n.Links, vocabkey.BridgeRelationship)
}

// edgesOf reads each of links, filed on n, that edge reads, in order, of the
// bridge type key; an empty key is every bridge.
func (d *deriver) edgesOf(n *graphcache.Node, links []graphcache.Link, bridge string) ([]kinship.Edge, error) {
	var out []kinship.Edge
	for _, l := range links {
		if bridge != "" && l.BridgeTypeKey != bridge {
			continue
		}
		e, ok, err := d.edge(n, l)
		if err != nil {
			return nil, err
		}
		if ok {
			out = append(out, e)
		}
	}
	return out, nil
}

// kinEdges is n's parent links for a canon read: each relationship link filed
// on n, then the edge of each birth link in atEnd (n's event links).
func (d *deriver) kinEdges(n *graphcache.Node, atEnd []kinship.Implied) ([]kinship.Edge, error) {
	edges, err := d.relationshipEdges(n)
	if err != nil {
		return nil, err
	}
	for _, imp := range atEnd {
		if imp.Pattern == kinship.PatternBirthParents {
			edges = append(edges, imp.Edge)
		}
	}
	return edges, nil
}

// parentEdges is n's parent links for a canon read: the links of the events n
// stands in (atEnd), then n's kin edges. event gives an event's links.
func (d *deriver) parentEdges(n *graphcache.Node, event func([]byte) ([]kinship.Implied, error)) (atEnd []kinship.Implied, edges []kinship.Edge, err error) {
	atEnd, err = d.eventLinksAt(n, event)
	if err != nil {
		return nil, nil, err
	}
	edges, err = d.kinEdges(n, atEnd)
	if err != nil {
		return nil, nil, err
	}
	return atEnd, edges, nil
}

// eventLinks is what the event patterns imply over one event's participation
// links, the only links of an event the patterns read.
func (d *deriver) eventLinks(id []byte) ([]kinship.Implied, error) {
	n, err := d.pivotNode(id)
	if err != nil || n == nil {
		return nil, err
	}
	links, err := d.follow(n, hops.ParticipantsOfEvent)
	if err != nil {
		return nil, err
	}
	edges, err := d.edgesOf(n, links, "")
	if err != nil {
		return nil, err
	}
	// Derive also chains parents among the event's own links; a chain is a
	// person's result, not an event's.
	var out []kinship.Implied
	for _, imp := range kinship.Derive(edges, d.terms, d.rules) {
		if imp.Event != nil {
			out = append(out, imp)
		}
	}
	return out, nil
}

// eventLinksAt returns the links of each event n stands in, each event once,
// that have n as an end. eventResult gives one event's links.
func (d *deriver) eventLinksAt(n *graphcache.Node, eventResult func([]byte) ([]kinship.Implied, error)) ([]kinship.Implied, error) {
	var out []kinship.Implied
	seen := map[string]bool{}
	stands, err := d.follow(n, hops.EventsOfParticipant)
	if err != nil {
		return nil, err
	}
	for _, l := range stands {
		if seen[string(l.Neighbor)] {
			continue
		}
		seen[string(l.Neighbor)] = true
		links, err := eventResult(l.Neighbor)
		if err != nil {
			return nil, err
		}
		for _, imp := range links {
			if bytes.Equal(imp.A, n.ID) || bytes.Equal(imp.B, n.ID) {
				out = append(out, imp)
			}
		}
	}
	return out, nil
}

// chainLinks is what the parent-of-parent chain implies with one person as the
// parent between. It reads the person's relationship links and the birth links
// with the person at an end from the results of the events they stand in.
func (d *deriver) chainLinks(id []byte, eventResult func([]byte) ([]kinship.Implied, error)) ([]kinship.Implied, error) {
	n, err := d.pivotNode(id)
	if err != nil || n == nil {
		return nil, err
	}
	_, edges, err := d.parentEdges(n, eventResult)
	if err != nil {
		return nil, err
	}
	return kinship.Derive(edges, d.terms, d.rules), nil
}

// Reader reads the links the kinship patterns imply, from one cached result
// per pivot. A pivot is an event, or the parent between in a chain.
type Reader struct {
	g *graphcache.Graph
	d *deriver
}

// NewReader loads the catalog's bridge terms and event type property once. It
// reads with the registry's kinship rules.
func NewReader(g *graphcache.Graph) (*Reader, error) {
	d, err := newDeriver(g, matchregistry.Default().Kinship, loadingNodes(g))
	if err != nil {
		return nil, err
	}
	return &Reader{g: g, d: d}, nil
}

// pivot returns the stored result of kind for id, deriving it when there is
// none, and whether that result is held. It stores a derived result only when
// its recording is complete: a chain that read an event result not held as an
// event result is returned and not stored. An id held under the other kind is
// derived again and not stored: one handle is both an event and, as a parent
// between, a person.
func (r *Reader) pivot(kind pivotKind, id []byte, derive func(*deriver) ([]kinship.Implied, error)) (res pivotResult, held bool, err error) {
	if h, ok := pivots.Peek(r.g, id); ok && h.kind == kind {
		return h, true, nil
	} else if ok {
		res, _, err = r.derive(kind, derive)
		return res, false, err
	}
	res, complete, err := r.derive(kind, derive)
	if err != nil || !complete {
		return res, false, err
	}
	pivots.Set(r.g, id, res)
	_, held = pivots.Held(r.g, id)
	return res, held, nil
}

// derive runs derive through a scoped deriver and returns the result with what
// it recorded, and whether the recording is complete.
func (r *Reader) derive(kind pivotKind, derive func(*deriver) ([]kinship.Implied, error)) (pivotResult, bool, error) {
	rec := &recording{complete: true}
	links, err := derive(r.d.scoped(rec))
	return rec.result(kind, r.d.rules, links), rec.complete, err
}

// event returns the links of the event result of id.
func (r *Reader) event(id []byte) ([]kinship.Implied, error) {
	res, _, err := r.pivot(pivotEvent, id, func(d *deriver) ([]kinship.Implied, error) { return d.eventLinks(id) })
	return res.links, err
}

// chain returns the links of the chain result of id. The result names each
// event result it read; one that is not held as an event result leaves it
// unstored.
func (r *Reader) chain(id []byte) ([]kinship.Implied, error) {
	res, _, err := r.pivot(pivotChain, id, func(d *deriver) ([]kinship.Implied, error) {
		return d.chainLinks(id, func(e []byte) ([]kinship.Implied, error) {
			res, held, err := r.pivot(pivotEvent, e, func(d *deriver) ([]kinship.Implied, error) { return d.eventLinks(e) })
			if held {
				d.rec.events = append(d.rec.events, e)
			} else {
				d.rec.complete = false
			}
			return res.links, err
		})
	})
	return res.links, err
}

// For returns every spouse, parent and grandparent link the patterns imply
// with id as an end: the links of each event id stands in, then the chain links
// through each parent and child of id. It composes the answer from the pivot
// results at each call and stores none; the slice is the caller's to read and
// must not be changed, since its links are the pivots'. Links from different
// pivots differ in Event or Through, so none is repeated. An id that is no node
// has no links.
func (r *Reader) For(id []byte) ([]kinship.Implied, error) {
	steps, err := r.d.loadSteps([][]byte{id}, r.event, r.g.NoPageInputs())
	if err != nil || len(steps) == 0 {
		return nil, err
	}
	return r.d.forLinks(steps[0], r.chain)
}

// Options are what Relationships returns beyond the person's recorded and
// For-implied links. Siblings adds the siblings a shared parent implies.
type Options struct{ Siblings bool }

// Relationships returns each id's relationship links, recorded and implied, one
// per pair of ends and keys: each relationship link filed on the id, then For's
// links, then, with opts.Siblings, the siblings a shared parent implies, merged
// through one kinship.LinkSet. It loads what it reads in a fixed number of
// batches however many ids and relatives there are. An id that is no node has no
// entry. The caller owns each slice and its bytes. Nothing is filtered: a link to
// a merged person is returned, as For returns implied links to one. It records
// on in what loadSteps loads.
func (r *Reader) Relationships(ids [][]byte, opts Options, in *graphcache.PageInputs) (map[string][]kinship.Link, error) {
	steps, err := r.d.loadSteps(ids, r.event, in)
	if err != nil {
		return nil, err
	}
	var siblings map[string][]kinship.Implied
	if opts.Siblings {
		siblings, err = r.d.siblingsOf(steps, r.event)
		if err != nil {
			return nil, err
		}
	}
	out := make(map[string][]kinship.Link, len(steps))
	for _, s := range steps {
		edges, err := r.d.relationshipEdges(s.node)
		if err != nil {
			return nil, err
		}
		implied, err := r.d.forLinks(s, r.chain)
		if err != nil {
			return nil, err
		}
		out[string(s.node.ID)] = composeLinks(edges, implied, siblings[string(s.node.ID)])
	}
	return out, nil
}

// Links returns every link at id the canon reads: each link filed on id as an
// edge between its two ends with the key it has from each, then, when id is a
// person, For's links, merged through one kinship.LinkSet, in that order. An id
// that is no node has no links. Nothing is filtered: a link to a merged node is
// returned. The caller owns the slice.
func (r *Reader) Links(id []byte) ([]kinship.Link, error) {
	n, err := r.d.src.node(id)
	if err != nil || n == nil {
		return nil, err
	}
	var implied []kinship.Implied
	if n.Is(r.d.personType) {
		if implied, err = r.For(id); err != nil {
			return nil, err
		}
	}
	filed, err := r.d.filedEdges(n)
	if err != nil {
		return nil, err
	}
	return composeLinks(filed, implied), nil
}

// composeLinks is the one rule for a node's links: each filed edge, then each
// list of implied links in order, merged through one kinship.LinkSet.
func composeLinks(filed []kinship.Edge, implied ...[]kinship.Implied) []kinship.Link {
	set := kinship.NewLinkSet()
	for _, e := range filed {
		set.Add(kinship.Link{Edge: e})
	}
	for _, list := range implied {
		for _, imp := range list {
			set.AddImplied(imp)
		}
	}
	return set.Links()
}

// stepped is one id's node, the links of the events it stands in that have it
// at an end, its parent links for a canon read, and the people one parent step
// away over them.
type stepped struct {
	node   *graphcache.Node
	atEnd  []kinship.Implied
	edges  []kinship.Edge
	people [][]byte
}

// stepPeople returns the distinct people one parent step from id over edges,
// first-seen, never id: each edge's child when id is its parent, else its
// parent. An edge that is no parent step is skipped.
func stepPeople(id []byte, edges []kinship.Edge, terms segmentcompare.Terms) [][]byte {
	seen := map[string]bool{string(id): true}
	var people [][]byte
	add := func(person []byte) {
		if !seen[string(person)] {
			seen[string(person)] = true
			people = append(people, person)
		}
	}
	for _, e := range edges {
		parent, child, ok := kinship.ParentStep(e, terms)
		if !ok {
			continue
		}
		if bytes.Equal(parent, id) {
			add(child)
		} else {
			add(parent)
		}
	}
	return people
}

// loadSteps loads, in four batches however many ids there are, the ids, their
// neighbors, the people one parent step from each, and those people's
// neighbors. It returns, per distinct id that is a node, its stepped; an id that
// is no node is skipped. event gives an event's links. A person that is linked
// but not cached is skipped by the caller that reads it. The two neighbor loads
// record on in each node they load around, its neighbors and their associations.
func (d *deriver) loadSteps(ids [][]byte, event func([]byte) ([]kinship.Implied, error), in *graphcache.PageInputs) ([]stepped, error) {
	var want [][]byte
	seen := map[string]bool{}
	for _, id := range ids {
		if !seen[string(id)] {
			seen[string(id)] = true
			want = append(want, id)
		}
	}
	if err := d.src.load(want); err != nil {
		return nil, err
	}
	var nodes []*graphcache.Node
	for _, id := range want {
		if n, ok := d.g.Cached(id); ok {
			nodes = append(nodes, n)
		}
	}
	if err := d.src.load(neighborsOf(nodes, in)); err != nil {
		return nil, err
	}
	out := make([]stepped, len(nodes))
	var allPeople [][]byte
	for i, n := range nodes {
		atEnd, edges, err := d.parentEdges(n, event)
		if err != nil {
			return nil, err
		}
		out[i] = stepped{node: n, atEnd: atEnd, edges: edges, people: stepPeople(n.ID, edges, d.terms)}
		allPeople = append(allPeople, out[i].people...)
	}
	if err := d.src.load(allPeople); err != nil {
		return nil, err
	}
	var peopleNodes []*graphcache.Node
	have := map[string]bool{}
	for _, q := range allPeople {
		if n, ok := d.g.Cached(q); ok && !have[string(q)] {
			have[string(q)] = true
			peopleNodes = append(peopleNodes, n)
		}
	}
	if err := d.src.load(neighborsOf(peopleNodes, in)); err != nil {
		return nil, err
	}
	return out, nil
}

// siblingsOf derives the siblings of each stepped node, from the steps loadSteps
// loaded. A node with no siblings has an empty answer. event gives an event's
// links. A parent that is linked but not cached is skipped.
func (d *deriver) siblingsOf(steps []stepped, event func([]byte) ([]kinship.Implied, error)) (map[string][]kinship.Implied, error) {
	parents := make([][][]byte, len(steps))
	edgesOfParent := map[string][]kinship.Edge{}
	for i, s := range steps {
		parents[i] = kinship.Parents(s.node.ID, s.edges, d.terms, d.rules)
		for _, q := range parents[i] {
			if _, done := edgesOfParent[string(q)]; done {
				continue
			}
			n, ok := d.g.Cached(q)
			if !ok {
				continue
			}
			_, es, err := d.parentEdges(n, event)
			if err != nil {
				return nil, err
			}
			edgesOfParent[string(q)] = es
		}
	}
	out := make(map[string][]kinship.Implied, len(steps))
	for i, s := range steps {
		all := slices.Clone(s.edges)
		read := map[string]bool{}
		for _, e := range all {
			read[edgeKey(e)] = true
		}
		for _, q := range parents[i] {
			for _, e := range edgesOfParent[string(q)] {
				if k := edgeKey(e); !read[k] {
					read[k] = true
					all = append(all, e)
				}
			}
		}
		out[string(s.node.ID)] = kinship.Siblings(s.node.ID, all, d.terms, d.rules)
	}
	return out, nil
}

// edgeKey names the link an edge was read from: its ends and associations, each
// length-prefixed so no two distinct links share a key. Two distinct links
// between the same people differ in their associations.
func edgeKey(e kinship.Edge) string {
	var key []byte
	part := func(b []byte) {
		key = binary.AppendUvarint(key, uint64(len(b)))
		key = append(key, b...)
	}
	part(e.A)
	part(e.B)
	for _, a := range e.Associations {
		part(a)
	}
	return string(key)
}

// neighborsOf names every neighbor of each node, and records on in each node,
// each neighbor and each link's association: what the derivation reads around
// the node.
func neighborsOf(nodes []*graphcache.Node, in *graphcache.PageInputs) [][]byte {
	var ids [][]byte
	for _, n := range nodes {
		in.AddHandles(n.ID)
		for _, l := range n.Links {
			ids = append(ids, l.Neighbor)
			in.AddHandles(l.Neighbor, l.Association)
		}
	}
	return ids
}

// forLinks is For's derivation over one stepped node: the links of the events
// it stands in, then the chain links with the node at an end through each person
// one parent step away. chain gives a person's chain links.
func (d *deriver) forLinks(s stepped, chain func([]byte) ([]kinship.Implied, error)) ([]kinship.Implied, error) {
	out := slices.Clone(s.atEnd)
	for _, m := range s.people {
		links, err := chain(m)
		if err != nil {
			return nil, err
		}
		for _, imp := range links {
			if bytes.Equal(imp.A, s.node.ID) || bytes.Equal(imp.B, s.node.ID) {
				out = append(out, imp)
			}
		}
	}
	return out, nil
}
