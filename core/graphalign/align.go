package graphalign

import (
	"bytes"
	"container/heap"
	"iter"
	"slices"
	"sort"

	"github.com/Jake-Robins-Studios/provenencia/core/kinship"
	"github.com/Jake-Robins-Studios/provenencia/core/segmentcompare"
	"github.com/Jake-Robins-Studios/provenencia/core/subjectcompare"
	"github.com/Jake-Robins-Studios/provenencia/core/vocabkey"
)

// Align proposes a handle or nothing for every primary Subject on layer,
// holding fixed pairs as anchors. It is the layer 6 procedure: fixed pairs are
// placed; each Subject's candidates (CanonView.Candidates, plus the handles a
// placed pair's links nominate) enter one best-first queue; a placed pair
// re-scores only its neighbors; and when the queue empties, only the pairs
// whose neighbors moved are settled again.
func Align(layer Layer, canon CanonView, fixed []Fixed, cfg Config) Proposal {
	return run(layer, canon, fixed, cfg).proposal()
}

// run is the procedure up to the proposal, so a test can read the state it ends
// on.
func run(layer Layer, canon CanonView, fixed []Fixed, cfg Config) *state {
	st := newState(layer, canon, fixed, cfg)
	st.anchor()
	st.seed()
	st.walk()
	st.settle()
	st.rescoreAll()
	return st
}

type state struct {
	cfg   Config
	layer Layer
	canon CanonView
	metas subjectcompare.Metas

	subjects map[string]*Subject
	// undirected neighbors on the layer: subjectID → its neighbors in ref, id
	// order, each with the links it shares with the Subject
	layerAdj map[string][]neighborLinks

	// placed maps subjectID → handleID for fixed and accepted pairs
	placed   map[string][]byte
	fixedSet map[string]bool
	// owner maps handleID → subjectID (one-to-one within the layer)
	owner map[string]string
	// held New or Skip decisions: never placed, never walked through
	held map[string]Target
	// subjectID → subjectID that took a handle this one cleared the bar for
	lostTo map[string]string

	// pairs remembers the subject compare of a layer Subject and a handle for
	// the length of one Align: values do not change during a run, and the same
	// pair is compared by its own score and by every neighbor's segments.
	pairs map[string]map[string]subjectcompare.Result

	// cands are each Subject's candidates by handle, with their latest score
	cands map[string]map[string]*cand
	queue candHeap

	// dirty are the placed Subjects whose neighbors changed since the last
	// settle round, with the first reason and neighbor each got
	dirty map[string]mark
	// releasedFrom is the handle settling last released each Subject from, and
	// move why
	releasedFrom map[string][]byte
	move         map[string]Move
}

// An adjLink is one end's view of an edge: the neighbor and the bridge's key
// read from this end, with how the kinship patterns imply the link.
type adjLink struct {
	neighbor []byte
	key      vocabkey.BridgeKey
	kinship.Recording
}

// neighborLinks are the links one Subject shares with one neighbor, in key
// order.
type neighborLinks struct {
	neighbor []byte
	links    []adjLink
}

// A cand is one Subject's candidate handle and its latest score. Every
// re-score replaces the earlier one, so a score never outlives its neighbors.
type cand struct {
	handleID []byte
	ref      string
	score    float64
	// via is the placed neighbor whose link nominated this handle, the layer
	// link's key and the least bridge Subject that records the link (nil
	// BridgeSubjectID for a link only kinship implies)
	via     *Via
	version int
}

// A mark is why a placed Subject is dirty.
type mark struct {
	reason   Reason
	neighbor []byte
}

func newState(layer Layer, canon CanonView, fixed []Fixed, cfg Config) *state {
	st := &state{
		cfg:          cfg,
		layer:        layer,
		canon:        canon,
		metas:        layer.Metas,
		subjects:     map[string]*Subject{},
		layerAdj:     map[string][]neighborLinks{},
		placed:       map[string][]byte{},
		fixedSet:     map[string]bool{},
		owner:        map[string]string{},
		held:         map[string]Target{},
		lostTo:       map[string]string{},
		pairs:        map[string]map[string]subjectcompare.Result{},
		cands:        map[string]map[string]*cand{},
		dirty:        map[string]mark{},
		releasedFrom: map[string][]byte{},
		move:         map[string]Move{},
	}
	for i := range layer.Subjects {
		s := &layer.Subjects[i]
		st.subjects[string(s.ID)] = s
	}
	st.groupLinks()
	for _, f := range fixed {
		sk, hk := string(f.SubjectID), string(f.HandleID)
		if _, ok := st.subjects[sk]; !ok {
			continue
		}
		if f.Target == TargetNew || f.Target == TargetSkip {
			st.held[sk] = f.Target
			continue
		}
		if st.canon.Handle(f.HandleID) == nil {
			continue
		}
		st.placed[sk] = append([]byte(nil), f.HandleID...)
		st.fixedSet[sk] = true
		st.owner[hk] = sk
	}
	return st
}

// groupLinks fills layerAdj: each Subject's neighbors in ref, id order (a
// neighbor off the layer has an empty ref), each with its links in key order,
// so nothing Align decides depends on the order of layer.Bridges.
func (st *state) groupLinks() {
	byNeighbor := map[string]map[string][]adjLink{}
	for _, b := range st.layer.Bridges {
		for _, end := range [][]byte{b.A, b.B} {
			other, key, _ := b.From(end)
			m := byNeighbor[string(end)]
			if m == nil {
				m = map[string][]adjLink{}
				byNeighbor[string(end)] = m
			}
			m[string(other)] = append(m[string(other)], adjLink{neighbor: other, key: key, Recording: b.Recording})
		}
	}
	refOf := func(id []byte) string {
		if s := st.subjects[string(id)]; s != nil {
			return s.Ref
		}
		return ""
	}
	for sk, m := range byNeighbor {
		groups := make([]neighborLinks, 0, len(m))
		for nk, links := range m {
			sort.SliceStable(links, func(i, j int) bool {
				if ki, kj := links[i].key.String(), links[j].key.String(); ki != kj {
					return ki < kj
				}
				return bytes.Compare(links[i].bridge(), links[j].bridge()) < 0
			})
			groups = append(groups, neighborLinks{neighbor: []byte(nk), links: links})
		}
		sort.Slice(groups, func(i, j int) bool {
			return refIDLess(refOf(groups[i].neighbor), groups[i].neighbor, refOf(groups[j].neighbor), groups[j].neighbor)
		})
		st.layerAdj[sk] = groups
	}
}

// refIDLess orders by ref, then id.
func refIDLess(refA string, idA []byte, refB string, idB []byte) bool {
	if refA != refB {
		return refA < refB
	}
	return bytes.Compare(idA, idB) < 0
}

// sortedSubjects is the layer in a stable order (ref, then id) so nothing
// Align decides depends on map iteration.
func (st *state) sortedSubjects() []*Subject {
	subs := make([]*Subject, 0, len(st.subjects))
	for _, s := range st.subjects {
		subs = append(subs, s)
	}
	sort.SliceStable(subs, func(i, j int) bool {
		return refIDLess(subs[i].Ref, subs[i].ID, subs[j].Ref, subs[j].ID)
	})
	return subs
}

// anchor scores each fixed pair's handle as the Subject's first candidate,
// then places every fixed pair in order. The final re-score reads the mapping
// the run ends on, so the answer does not depend on the order.
func (st *state) anchor() {
	for _, s := range st.sortedSubjects() {
		sk := string(s.ID)
		if !st.fixedSet[sk] {
			continue
		}
		st.candidate(sk, st.canon.Handle(st.placed[sk]))
	}
	for _, s := range st.sortedSubjects() {
		sk := string(s.ID)
		if st.fixedSet[sk] {
			st.place(sk, st.placed[sk])
		}
	}
}

// seed gives every Subject neither placed nor held the candidates the loader
// listed for it, each queued. A listed handle a placed neighbor already
// nominated was scored then, and is queued as it stands.
func (st *state) seed() {
	for _, s := range st.sortedSubjects() {
		sk := string(s.ID)
		if _, ok := st.placed[sk]; ok {
			continue
		}
		if _, ok := st.held[sk]; ok {
			continue
		}
		if _, ok := st.cfg.Subject.Weights[vocabkey.SubjectType(s.Kind)]; !ok {
			continue
		}
		for _, hid := range st.canon.Candidates(s.ID) {
			h := st.canon.Handle(hid)
			if h == nil || h.Kind != s.Kind {
				continue
			}
			if c := st.cands[sk][string(hid)]; c != nil {
				st.push(sk, c)
				continue
			}
			st.push(sk, st.candidate(sk, h))
		}
	}
}

// candidate returns the Subject's candidate for h, scored now; it is created
// on first use.
func (st *state) candidate(sk string, h *Handle) *cand {
	m := st.cands[sk]
	if m == nil {
		m = map[string]*cand{}
		st.cands[sk] = m
	}
	c := m[string(h.ID)]
	if c == nil {
		c = &cand{handleID: append([]byte(nil), h.ID...), ref: h.Ref}
		m[string(h.ID)] = c
	}
	st.score(sk, h, c)
	return c
}

// score replaces c's score with the pair's score against the mapping as it
// stands, and bumps its version.
func (st *state) score(sk string, h *Handle, c *cand) {
	s := st.subjects[sk]
	r := st.pair(s, h)
	links := st.segments(s.ID, h, r.Evidence, st.placedOf)
	var edge float64
	for _, l := range links {
		edge += l.Evidence
	}
	sc := ScoreCandidate(r, edge)
	c.score = sc.Score
	c.version++
}

// rescore re-scores every candidate of sk, pushing each when push is true.
func (st *state) rescore(sk string, push bool) {
	for _, c := range st.sortedCands(sk) {
		st.score(sk, st.canon.Handle(c.handleID), c)
		if push {
			st.push(sk, c)
		}
	}
}

func (st *state) push(sk string, c *cand) {
	heap.Push(&st.queue, queueItem{
		subjectID: []byte(sk),
		handleID:  append([]byte(nil), c.handleID...),
		ref:       c.ref,
		score:     c.score,
		version:   c.version,
	})
}

// sortedCands lists a Subject's candidates best first: score, then ref, then
// handle id.
func (st *state) sortedCands(sk string) []*cand {
	out := make([]*cand, 0, len(st.cands[sk]))
	for _, c := range st.cands[sk] {
		out = append(out, c)
	}
	sort.SliceStable(out, func(i, j int) bool {
		if out[i].score != out[j].score {
			return out[i].score > out[j].score
		}
		if out[i].ref != out[j].ref {
			return out[i].ref < out[j].ref
		}
		return bytes.Compare(out[i].handleID, out[j].handleID) < 0
	})
	return out
}

func (st *state) placedOf(subjectID []byte) ([]byte, bool) {
	h, ok := st.placed[string(subjectID)]
	return h, ok
}

// markDirty queues a placed Subject for the settle pass. A fixed Subject is
// never marked, and the first mark of a round wins (D-7).
func (st *state) markDirty(nk string, m mark) {
	if st.fixedSet[nk] {
		return
	}
	if _, ok := st.dirty[nk]; !ok {
		st.dirty[nk] = m
	}
}

// corresponding is the canon links of hid that correspond to link, leaving out
// a pair that stands for one fact both sides record through the same kinship
// pattern, once the walk has paired the event or middle parent it passes
// through.
func (st *state) corresponding(link adjLink, hid []byte) []adjLink {
	var out []adjLink
	for _, l := range st.canon.Links(hid) {
		other, key, ok := l.From(hid)
		if !ok {
			continue
		}
		ce := adjLink{neighbor: other, key: key, Recording: l.Recording}
		if segmentcompare.Corresponds(link.key, ce.key) &&
			!kinship.CountedOnce(link.Recording, ce.Recording, st.placedOf) {
			out = append(out, ce)
		}
	}
	return out
}

// place puts s on h and tells its neighbors. Each neighbor of s on the layer
// (not held) is nominated once, over every link s shares with it: of the canon
// neighbors of h through a corresponding link of any of them, the most similar
// TopK plus ties, at most TieCap, of the layer neighbor's kind that are not yet
// its candidates become candidates of that neighbor, at any similarity, ranked
// as Candidates ranks (keepTop). A handle two links reach is nominated by the
// first of them, in key order, which a nominated candidate names (via). A neighbor that is already placed (and not fixed) is then
// marked dirty once; one that is not placed has every candidate re-scored and
// queued once.
func (st *state) place(sk string, hid []byte) {
	st.placed[sk] = append([]byte(nil), hid...)
	st.owner[string(hid)] = sk
	reason := ReasonNeighborPlaced
	if from, ok := st.releasedFrom[sk]; ok && !bytes.Equal(from, hid) {
		reason = ReasonNeighborMoved
	}
	s := st.subjects[sk]
	for ns, ng := range st.liveNeighbors(sk) {
		nk := string(ng.neighbor)
		_, nPlaced := st.placed[nk]
		var fresh []scored
		seen := map[string]bool{}
		owning := map[string]adjLink{}
		for _, link := range ng.links {
			for _, ce := range st.corresponding(link, hid) {
				g := st.canon.Handle(ce.neighbor)
				if g == nil || g.Kind != ns.Kind || seen[string(g.ID)] {
					continue
				}
				seen[string(g.ID)] = true
				if c := st.cands[nk][string(g.ID)]; c != nil {
					if st.fixedSet[nk] && c.via == nil {
						st.nominate(c, s.ID, link)
					}
					continue
				}
				owning[string(g.ID)] = link
				r := st.pair(ns, g)
				fresh = append(fresh, scored{h: *g, evidence: r.Evidence, similarity: r.Similarity})
			}
		}
		for _, h := range keepTop(fresh, st.cfg.Alignment) {
			// An unplaced neighbor is re-scored below, with the rest.
			c := st.candidate(nk, st.canon.Handle(h.ID))
			st.nominate(c, s.ID, owning[string(h.ID)])
		}
		if st.fixedSet[nk] {
			continue
		}
		if nPlaced {
			st.markDirty(nk, mark{reason: reason, neighbor: s.ID})
		} else {
			st.rescore(nk, true)
		}
	}
}

// nominate records that the placed Subject via nominated c through link.
func (st *state) nominate(c *cand, via []byte, link adjLink) {
	c.via = &Via{
		NeighborSubjectID: bytes.Clone(via),
		BridgeSubjectID:   bytes.Clone(link.bridge()),
		Key:               link.key,
	}
}

// release takes sk off its handle: it remembers where it was and why it
// moved, marks its placed neighbors dirty, and re-scores and queues every
// candidate of sk and of its unplaced neighbors.
func (st *state) release(sk string, why mark) {
	hid := st.placed[sk]
	delete(st.placed, sk)
	if st.owner[string(hid)] == sk {
		delete(st.owner, string(hid))
	}
	st.releasedFrom[sk] = hid
	st.move[sk] = Move{Reason: why.reason, NeighborSubjectID: why.neighbor}
	st.rescore(sk, true)
	for _, ng := range st.liveNeighbors(sk) {
		nk := string(ng.neighbor)
		if _, ok := st.placed[nk]; ok {
			st.markDirty(nk, mark{reason: ReasonNeighborReleased, neighbor: []byte(sk)})
			continue
		}
		st.rescore(nk, true)
	}
}

// walk pops the queue best first and places the pairs that clear the accept
// bar and the one-to-one rule.
func (st *state) walk() {
	for st.queue.Len() > 0 {
		item := heap.Pop(&st.queue).(queueItem)
		sk, hk := string(item.subjectID), string(item.handleID)
		c := st.cands[sk][hk]
		if c == nil || c.version != item.version {
			continue
		}
		if _, ok := st.placed[sk]; ok {
			continue
		}
		if _, ok := st.held[sk]; ok {
			continue
		}
		if c.score < st.cfg.Alignment.AcceptBar {
			continue
		}
		if st.lostContest(sk, hk) {
			continue
		}
		st.place(sk, item.handleID)
	}
}

// settle re-scores only the pairs whose neighbors moved, until none are
// dirty or SettleRounds run out. A pair is released when it falls under the
// accept bar or a free rival leads it by SettleMargin; the released Subjects
// then walk again.
func (st *state) settle() {
	for range st.cfg.Alignment.SettleRounds {
		if len(st.dirty) == 0 {
			return
		}
		marks := st.dirty
		st.dirty = map[string]mark{}
		for _, s := range st.sortedSubjects() {
			sk := string(s.ID)
			why, ok := marks[sk]
			if !ok {
				continue
			}
			hid, ok := st.placed[sk]
			if !ok || st.fixedSet[sk] {
				continue
			}
			st.rescore(sk, false)
			cur := st.cands[sk][string(hid)]
			release := cur == nil || cur.score < st.cfg.Alignment.AcceptBar
			if !release {
				for _, c := range st.sortedCands(sk) {
					if _, taken := st.owner[string(c.handleID)]; taken {
						continue
					}
					if c.score > cur.score+st.cfg.Alignment.SettleMargin {
						release = true
					}
					break
				}
			}
			if release {
				st.release(sk, why)
			}
		}
		st.walk()
	}
}

// rescoreAll scores every candidate of every Subject once more, without
// moving anything, so rows read the mapping they end on.
func (st *state) rescoreAll() {
	for _, s := range st.sortedSubjects() {
		sk := string(s.ID)
		if _, held := st.held[sk]; held {
			continue
		}
		st.rescore(sk, false)
	}
}

// supports reports whether neighbor, as placed now, reaches handleID through
// a canon edge that corresponds to its layer link with subjectID.
func (st *state) supports(subjectID, handleID, neighbor []byte) bool {
	g, ok := st.placed[string(neighbor)]
	if !ok {
		return false
	}
	for _, link := range st.linksBetween(subjectID, neighbor) {
		for _, ce := range st.corresponding(link, handleID) {
			if bytes.Equal(ce.neighbor, g) {
				return true
			}
		}
	}
	return false
}

// liveNeighbors is each layer neighbor of the Subject that is on the layer and
// not held, with the links they share, in ref, id order.
func (st *state) liveNeighbors(sk string) iter.Seq2[*Subject, neighborLinks] {
	return func(yield func(*Subject, neighborLinks) bool) {
		for _, ng := range st.layerAdj[sk] {
			ns := st.subjects[string(ng.neighbor)]
			if ns == nil {
				continue
			}
			if _, held := st.held[string(ng.neighbor)]; held {
				continue
			}
			if !yield(ns, ng) {
				return
			}
		}
	}
}

// links is every layer link of the Subject, neighbor by neighbor.
func (st *state) links(subjectID []byte) iter.Seq[adjLink] {
	return func(yield func(adjLink) bool) {
		for _, ng := range st.layerAdj[string(subjectID)] {
			for _, l := range ng.links {
				if !yield(l) {
					return
				}
			}
		}
	}
}

// linksBetween is the layer links two Subjects share, in key order.
func (st *state) linksBetween(subjectID, neighbor []byte) []adjLink {
	for _, ng := range st.layerAdj[string(subjectID)] {
		if bytes.Equal(ng.neighbor, neighbor) {
			return ng.links
		}
	}
	return nil
}

// viaOf is the neighbor that nominated c, with the layer link's key and the
// bridge that records it, while it still supports the pair; nil otherwise.
func (st *state) viaOf(sk string, c *cand) *Via {
	if c.via != nil && st.supports([]byte(sk), c.handleID, c.via.NeighborSubjectID) {
		return c.via
	}
	return nil
}

// bridge is the least bridge Subject that records l, so the one a row names
// does not depend on the order the bridges were added; nil when only kinship
// implies the link.
func (l adjLink) bridge() []byte {
	if len(l.Bridges) == 0 {
		return nil
	}
	return slices.MinFunc(l.Bridges, bytes.Compare)
}

// pair is subject compare of layer Subject s and handle h, computed once for
// the run.
func (st *state) pair(s *Subject, h *Handle) subjectcompare.Result {
	if r, ok := st.pairs[string(s.ID)][string(h.ID)]; ok {
		return r
	}
	r := st.evaluate(s.Kind, s.Values, h.Values)
	byHandle := st.pairs[string(s.ID)]
	if byHandle == nil {
		byHandle = map[string]subjectcompare.Result{}
		st.pairs[string(s.ID)] = byHandle
	}
	byHandle[string(h.ID)] = r
	return r
}

func (st *state) evaluate(kind string, a, b subjectcompare.Values) subjectcompare.Result {
	return subjectcompare.Compare(vocabkey.SubjectType(kind), a, b, st.metas, st.cfg.Subject, st.cfg.Value)
}

// segments is the one placement rule: what each layer neighbor of subjectID
// adds to the pair with h, whose own evidence is own: one result for each
// layer neighbor, the best of its links (the first in key order on a tie).
// placedOf says where a layer neighbor is placed. A neighbor placed on the
// canon neighbor of a corresponding link is compared together; one placed
// elsewhere, apart on the first corresponding link; one not placed yet,
// unplaced on each corresponding link whose canon neighbor no Subject holds,
// keeping the result with the most evidence. A held neighbor, or a link with
// no corresponding canon link, has no result.
func (st *state) segments(subjectID []byte, h *Handle, own float64, placedOf func(subjectID []byte) ([]byte, bool)) []segmentcompare.Result {
	var out []segmentcompare.Result
	for ns, ng := range st.liveNeighbors(string(subjectID)) {
		var best *segmentcompare.Result
		for _, link := range ng.links {
			r, ok := st.linkSegment(link, ns, h, own, placedOf)
			if ok && (best == nil || r.Evidence > best.Evidence) {
				best = &r
			}
		}
		if best != nil {
			out = append(out, *best)
		}
	}
	return out
}

// linkSegment is what one layer link adds to the pair with h, if it has a
// corresponding canon link to compare.
func (st *state) linkSegment(link adjLink, ns *Subject, h *Handle, own float64, placedOf func(subjectID []byte) ([]byte, bool)) (segmentcompare.Result, bool) {
	hid, isPlaced := placedOf(link.neighbor)
	if !isPlaced {
		var best *segmentcompare.Result
		for _, ce := range st.corresponding(link, h.ID) {
			nh := st.canon.Handle(ce.neighbor)
			if nh == nil || nh.Kind != ns.Kind {
				continue
			}
			if _, held := st.owner[string(ce.neighbor)]; held {
				continue
			}
			r := st.compareSegments(link, ns, ce, nh, segmentcompare.Unplaced, own)
			if best == nil || r.Evidence > best.Evidence {
				best = &r
			}
		}
		if best == nil {
			return segmentcompare.Result{}, false
		}
		return *best, true
	}
	var together, apart *adjLink
	cor := st.corresponding(link, h.ID)
	for i := range cor {
		ce := &cor[i]
		if bytes.Equal(ce.neighbor, hid) {
			together = ce
			break
		}
		if apart == nil {
			apart = ce
		}
	}
	placed, ce := segmentcompare.Together, together
	if ce == nil {
		placed, ce = segmentcompare.Apart, apart
	}
	if ce == nil {
		return segmentcompare.Result{}, false
	}
	nh := st.canon.Handle(ce.neighbor)
	if nh == nil {
		return segmentcompare.Result{}, false
	}
	return st.compareSegments(link, ns, *ce, nh, placed, own), true
}

// compareSegments is layer 5 on one layer link and one canon link.
func (st *state) compareSegments(l adjLink, ns *Subject, ce adjLink, nh *Handle, placed segmentcompare.Placement, own float64) segmentcompare.Result {
	return st.compare(l.key, ns.Kind, ns.Values, ce.key, nh.Kind, nh.Values, placed, own,
		func() subjectcompare.Result { return st.pair(ns, nh) })
}

// compare is the one call to layer 5: two segments, each a key, the neighbor's
// kind and its values. neighbor gives the neighbors' subject compare, so a
// caller with a memo of it can share the work.
func (st *state) compare(keyA vocabkey.BridgeKey, kindA string, valuesA subjectcompare.Values, keyB vocabkey.BridgeKey, kindB string, valuesB subjectcompare.Values, placed segmentcompare.Placement, own float64, neighbor func() subjectcompare.Result) segmentcompare.Result {
	return segmentcompare.CompareNeighbor(
		segmentcompare.Segment{Key: keyA, NeighborKind: vocabkey.SubjectType(kindA), Neighbor: valuesA},
		segmentcompare.Segment{Key: keyB, NeighborKind: vocabkey.SubjectType(kindB), Neighbor: valuesB},
		placed, own, neighbor, st.cfg.Segment)
}

// lostContest reports whether another Subject already holds the handle, and
// remembers the first such rival: a row that cleared the bar for a handle
// another row took may be that row's duplicate.
func (st *state) lostContest(sk, hk string) bool {
	owner, ok := st.owner[hk]
	if !ok || owner == sk {
		return false
	}
	if _, seen := st.lostTo[sk]; !seen {
		st.lostTo[sk] = owner
	}
	return true
}

// Priority queue of candidates (best score first; ties by ref, handle id,
// then subject id, so equal candidates pop in one order every run).
type queueItem struct {
	subjectID []byte
	handleID  []byte
	ref       string
	score     float64
	version   int // the candidate's version when this entry was pushed
	index     int
}

type candHeap []queueItem

func (h candHeap) Len() int { return len(h) }

func (h candHeap) Less(i, j int) bool {
	if h[i].score != h[j].score {
		return h[i].score > h[j].score
	}
	if h[i].ref != h[j].ref {
		return h[i].ref < h[j].ref
	}
	if c := bytes.Compare(h[i].handleID, h[j].handleID); c != 0 {
		return c < 0
	}
	return bytes.Compare(h[i].subjectID, h[j].subjectID) < 0
}

func (h candHeap) Swap(i, j int) {
	h[i], h[j] = h[j], h[i]
	h[i].index = i
	h[j].index = j
}

func (h *candHeap) Push(x any) {
	item := x.(queueItem)
	item.index = len(*h)
	*h = append(*h, item)
}

func (h *candHeap) Pop() any {
	old := *h
	n := len(old)
	item := old[n-1]
	old[n-1] = queueItem{}
	*h = old[:n-1]
	return item
}
