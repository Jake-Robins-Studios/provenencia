package conclusionsummaries

import (
	"fmt"
	"reflect"

	"github.com/Jake-Robins-Studios/provenencia/core/database/graphcache"
	"github.com/Jake-Robins-Studios/provenencia/core/hops"
	"github.com/Jake-Robins-Studios/provenencia/core/valuecompare"
	"github.com/Jake-Robins-Studios/provenencia/core/vocabkey"
)

// maxPlaceEntries caps the place entries one graph holds. It matches the other
// per-handle entries (canonlinks.maxKeys) and holds every place of a real
// catalog; only a crafted catalog reaches it.
const maxPlaceEntries = 65536

// placeEntry is what a chain read needs of one place: its shell, its period,
// and the part_of links where it is the part, with their decoded dates. The
// fill reads only the place's values and its place_relationship links, and
// only those links' associations: never the events and other links a city
// carries, and never the dates of a child's or a succession link. Values are
// shared and read only.
type placeEntry struct {
	found    bool
	shell    PlaceSummary
	period   valuecompare.Window
	partFrom []placeLink // this place is the part: part id → wholes
}

// placePage is what only the place page and its parts question read of one
// place: the links where it is the whole, with their decoded dates. A chain
// read never builds one, so a bad date on a child link fails that place's page
// and nothing else. Values are shared and read only.
type placePage struct {
	partTo []placeLink // this place is the whole: whole id → parts
}

// placeSuccession is what the succession questions read of one place: the
// links where it is the predecessor and the successor, with their decoded
// dates. It holds no part link, so a place with thousands of parts reads its
// successors without reading them, and a bad part date fails only its page.
// Values are shared and read only.
type placeSuccession struct {
	succFrom []placeLink // this place is the predecessor
	succTo   []placeLink // this place is the successor
}

// placeKeyed is one keyed place entry: its registration, its fill and its
// reader.
type placeKeyed[T any] struct {
	k    graphcache.Keyed[T]
	fill func(g *graphcache.Graph, v vocab, ids [][]byte) (map[string]T, error)
}

// registerPlaceKeyed registers a place entry named name, derived from the
// vocabulary, dropped through the keys placeInputs declares for its id and the
// hops it follows, checked by rebuilding it through fill. noun names the entry
// in the check's error.
func registerPlaceKeyed[T any](name, noun string, fill func(*graphcache.Graph, vocab, [][]byte) (map[string]T, error), hopList []hops.Hop) placeKeyed[T] {
	return placeKeyed[T]{
		fill: fill,
		k: graphcache.RegisterKeyed(graphcache.KeyedEntry[T]{
			Name:        name,
			DerivedFrom: []graphcache.Source{graphcache.Vocabulary{}},
			Inputs:      func(id []byte, _ T) []graphcache.InputKey { return placeInputs(id, hopList) },
			Check: func(g *graphcache.Graph, id []byte, stored T) error {
				v, err := vocabulary(g)
				if err != nil {
					return err
				}
				fresh, err := fill(g, v, [][]byte{id})
				if err != nil {
					return err
				}
				if !reflect.DeepEqual(fresh[string(id)], stored) {
					return fmt.Errorf("conclusionsummaries: stored %s %x does not match a fresh load", noun, id)
				}
				return nil
			},
			Cap: maxPlaceEntries,
		}),
	}
}

// of returns the entry of each place in ids, keyed by raw id, filling those not
// held in one fill a frontier at a time. An id that is not 16 bytes has none.
func (p placeKeyed[T]) of(g *graphcache.Graph, v vocab, ids [][]byte) (map[string]T, error) {
	return p.k.GetMany(g, ids, func(missing [][]byte) (map[string]T, error) {
		return p.fill(g, v, missing)
	})
}

// placeEntries holds one placeEntry per place id, placePages one placePage and
// placeSuccessions one placeSuccession. A commit drops an entry through its
// Inputs, so a write that touches neither a place nor its links leaves it.
var (
	placeEntries     placeKeyed[placeEntry]
	placePages       placeKeyed[placePage]
	placeSuccessions placeKeyed[placeSuccession]
)

func init() {
	placeEntries = registerPlaceKeyed("conclusionsummaries.places", "place entry", fillPlaceEntries, entryHops)
	placePages = registerPlaceKeyed("conclusionsummaries.placePages", "place page", fillPlacePages, pageHops)
	placeSuccessions = registerPlaceKeyed("conclusionsummaries.placeSuccessions", "place succession", fillPlaceSuccessions, succHops)
}

// followedPlace is a narrow node of each place in ids (values and
// place_relationship links) with the links each of hopList follows, and the
// decoded link of each, oriented from part or predecessor to whole or
// successor. A place with no entity row has no node.
type followedPlace struct {
	n        *graphcache.Node
	links    [][]graphcache.Link // one list per hop, in hopList order
	oriented [][]placeLink
}

func followPlaces(g *graphcache.Graph, v vocab, ids [][]byte, hopList ...hops.Hop) (map[string]*followedPlace, error) {
	nodes, err := g.NodesOnBridges(ids, "place_relationship")
	if err != nil {
		return nil, err
	}
	have := map[string]*followedPlace{}
	var assocIDs [][]byte
	for _, id := range ids {
		n := nodes[string(id)]
		if n == nil {
			continue
		}
		f := &followedPlace{n: n, links: make([][]graphcache.Link, len(hopList)), oriented: make([][]placeLink, len(hopList))}
		for i, h := range hopList {
			links, err := n.Follow(h)
			if err != nil {
				return nil, err
			}
			for _, l := range links {
				f.links[i] = append(f.links[i], l)
				assocIDs = append(assocIDs, l.Association)
			}
		}
		have[string(id)] = f
	}
	assocs, err := g.NodesOnBridges(assocIDs)
	if err != nil {
		return nil, err
	}
	for id, f := range have {
		for i, links := range f.links {
			for _, l := range links {
				pl, err := orientPlaceLink(v, []byte(id), l, assocs)
				if err != nil {
					return nil, err
				}
				f.oriented[i] = append(f.oriented[i], pl)
			}
		}
	}
	return have, nil
}

// fillPlaceEntries reads the entries of ids with a narrow load: the places'
// values and the place_relationship links where each is the part, then those
// links' association values. A place with no entity row gets a found-false
// entry whose only input is its own values, so a commit that creates it drops
// the entry.
func fillPlaceEntries(g *graphcache.Graph, v vocab, ids [][]byte) (map[string]placeEntry, error) {
	have, err := followPlaces(g, v, ids, entryHops...)
	if err != nil {
		return nil, err
	}
	out := make(map[string]placeEntry, len(ids))
	for _, id := range ids {
		id = append([]byte(nil), id...)
		f := have[string(id)]
		if f == nil {
			out[string(id)] = placeEntry{}
			continue
		}
		shell, err := placeShell(f.n, v)
		if err != nil {
			return nil, err
		}
		e := placeEntry{found: true, shell: shell, period: PeriodWindow(shell.Dating, 0)}
		e.partFrom = f.oriented[0]
		out[string(id)] = e
	}
	return out, nil
}

// fillPlacePages reads the pages of ids the way fillPlaceEntries reads
// entries, over the links where each place is the whole. Its inputs come from
// the links it followed.
func fillPlacePages(g *graphcache.Graph, v vocab, ids [][]byte) (map[string]placePage, error) {
	have, err := followPlaces(g, v, ids, pageHops...)
	if err != nil {
		return nil, err
	}
	out := make(map[string]placePage, len(ids))
	for _, id := range ids {
		id = append([]byte(nil), id...)
		f := have[string(id)]
		if f == nil {
			out[string(id)] = placePage{}
			continue
		}
		out[string(id)] = placePage{partTo: f.oriented[0]}
	}
	return out, nil
}

// fillPlaceSuccessions reads the succession entries of ids the way
// fillPlacePages reads pages, over the links where each place is the
// predecessor and the successor.
func fillPlaceSuccessions(g *graphcache.Graph, v vocab, ids [][]byte) (map[string]placeSuccession, error) {
	have, err := followPlaces(g, v, ids, succHops...)
	if err != nil {
		return nil, err
	}
	out := make(map[string]placeSuccession, len(ids))
	for _, id := range ids {
		id = append([]byte(nil), id...)
		f := have[string(id)]
		if f == nil {
			out[string(id)] = placeSuccession{}
			continue
		}
		out[string(id)] = placeSuccession{succFrom: f.oriented[0], succTo: f.oriented[1]}
	}
	return out, nil
}

// The hops each place entry follows: the places each place is part of (the
// chain entry), the places each place is the whole of (the page) and the
// predecessors and successors (the succession entry).
var (
	entryHops = []hops.Hop{hops.ParentsOfPlace}
	pageHops  = []hops.Hop{hops.PartsOfPlace}
	succHops  = []hops.Hop{hops.SuccessorsOfPlace, hops.PredecessorsOfPlace}
)

// placeInputs is the one inputs rule of the place entries: the place's node and
// the link list of each hop, from the id alone. A link change moves its ends'
// list keys, so no association is recorded.
func placeInputs(id []byte, hopList []hops.Hop) []graphcache.InputKey {
	keys := []graphcache.InputKey{graphcache.NodeKey(id)}
	for _, h := range hopList {
		keys = append(keys, graphcache.BridgeKey(id, h))
	}
	return graphcache.UniqueInputKeys(keys)
}

// orientPlaceLink makes the link l of place id a placeLink, from its part or
// predecessor to its whole or successor, with the dating of its association.
func orientPlaceLink(v vocab, id []byte, l graphcache.Link, assocs map[string]*graphcache.Node) (placeLink, error) {
	from, to := id, l.Neighbor
	if !l.FromEnd {
		from, to = l.Neighbor, id
	}
	assoc := assocs[string(l.Association)]
	if assoc == nil {
		return placeLink{}, fmt.Errorf("conclusionsummaries: association %x is missing", l.Association)
	}
	d, err := datingOf(assoc, v, linkKeys)
	if err != nil {
		return placeLink{}, err
	}
	return placeLink{
		from: append([]byte(nil), from...), to: append([]byte(nil), to...),
		association: append([]byte(nil), l.Association...), dating: d,
	}, nil
}

// FiledPlaceLinks returns, for each place in ids, the places its filed links of
// term lead to, from the part to the whole (part_of) or from the predecessor to
// the successor (succeeded_by), each list in link order with a repeated end kept
// once. A place with no entity row, or no link, is absent from the answer. It
// reads the chain entries for part_of and the succession entries for
// succeeded_by, and no date but the ones those entries decode. Any other term is
// an error.
func FiledPlaceLinks(g *graphcache.Graph, term vocabkey.BridgeTerm, ids [][]byte) (map[string][][]byte, error) {
	v, err := vocabulary(g)
	if err != nil {
		return nil, err
	}
	links := map[string][]placeLink{}
	switch term {
	case vocabkey.TermPartOf:
		entries, err := placeEntries.of(g, v, ids)
		if err != nil {
			return nil, err
		}
		for id, e := range entries {
			links[id] = e.partFrom
		}
	case vocabkey.TermSucceededBy:
		successions, err := placeSuccessions.of(g, v, ids)
		if err != nil {
			return nil, err
		}
		for id, s := range successions {
			links[id] = s.succFrom
		}
	default:
		return nil, fmt.Errorf("conclusionsummaries: no filed place links of term %q", term)
	}
	out := make(map[string][][]byte, len(links))
	for id, ls := range links {
		seen := map[string]bool{}
		for _, l := range ls {
			if seen[string(l.to)] {
				continue
			}
			seen[string(l.to)] = true
			out[id] = append(out[id], l.to)
		}
	}
	return out, nil
}
