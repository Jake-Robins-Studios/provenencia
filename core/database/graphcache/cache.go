package graphcache

import (
	"fmt"
	"slices"

	"github.com/Jake-Robins-Studios/provenencia/core/database/catalogmodel"
	"github.com/Jake-Robins-Studios/provenencia/core/database/effects"
)

// The registry of derived caches. An owner registers one typed handle per
// cache, from init, and reads and writes only through it. The graph never
// imports the owner. A cache is either keyed (one value per node id, filled by
// the reader) or whole (one value, built lazily or stored by the owner). Each
// entry says what a commit does to it (Apply), what it is derived from
// (DerivedFrom), how long it lives (Lifetime), how Verify checks it (Check)
// and, for a keyed entry, how many keys it may hold (Cap). For a keyed entry
// derived from a whole entry, it also says how a change that entry reports with
// Patched narrows it (Narrow). A keyed value composed from other keys of its own
// entry names them (BuiltFrom) and leaves with any of them; a Check that reads
// another held value of its entry reads it through Keyed.Held, which counts no
// use.

// Lifetime says how long an entry's value lives.
type Lifetime int

const (
	// LifeGraph entries live with the graph's nodes: Drop empties them.
	LifeGraph Lifetime = iota
	// LifeCatalog entries live with the catalog connection: Drop leaves them, except an
	// entry derived from a catalog-wide list (OnList), which Drop empties.
	LifeCatalog
)

// String is the lifetime as the cache doc names it: "graph" or "catalog".
func (l Lifetime) String() string {
	if l == LifeCatalog {
		return "catalog"
	}
	return "graph"
}

// Source is what an entry can be derived from: a catalog-wide list (OnList;
// Vocabulary{} is the property_vocabulary list), or a Whole handle registered
// earlier.
type Source interface{ source() int }

// listSource is the negative id a catalog-wide list reports as a Source:
// -1 - i for l = effects.Lists[i]. It panics on a list not in effects.Lists.
func listSource(l effects.List) int {
	i := slices.Index(effects.Lists, l)
	if i < 0 {
		panic("graphcache: " + string(l) + " is not a catalog-wide list")
	}
	return -1 - i
}

type listOf effects.List

func (l listOf) source() int { return listSource(effects.List(l)) }

// OnList makes a catalog-wide list a Source: an entry derived from it is
// emptied by a commit that carries the list, and by Drop. Vocabulary{} is the
// only spelling of the property_vocabulary list, so OnList panics on it.
func OnList(l effects.List) Source {
	if l == effects.ListPropertyVocabulary {
		panic("graphcache: use Vocabulary{} for the " + string(l) + " list")
	}
	listSource(l)
	return listOf(l)
}

// source makes Vocabulary{} a Source: an entry derived from it is emptied by a
// vocabulary commit.
func (Vocabulary) source() int { return listSource(effects.ListPropertyVocabulary) }

// KeyedEntry registers a cache with one value of type T per 16-byte id (a
// handle's, or a graph's for entries whose Apply is DropNamedGraphs or
// DropDeletedGraphs).
type KeyedEntry[T any] struct {
	Name string
	// Apply runs after a commit's reload when the entry holds data. roots are
	// the handles the commit reloaded or touched (nil when it names none).
	// Required unless the entry declares Inputs.
	Apply func(g *Graph, k Keyed[T], roots [][]byte, set effects.Set) error
	// Inputs lists the keys value v of key id was built from, in InputScope's
	// sense: {h} is h's values (an association's included) and {h, bridge} the
	// links h has on that bridge. A commit that moves one of them drops the
	// key before Apply runs. A moved input is a written handle, an end of a
	// committed association at its bridge, an old or new end of any link the
	// write changed (Set.LinkEnds, so a removed or re-pointed link moves its
	// old ends too), or a merged handle's neighbour at the link's bridge. A
	// value's own keys are matched without the index. Optional.
	Inputs func(id []byte, v T) []InputKey
	// BuiltFrom lists the keys of this entry that value v of key id was
	// composed from. Whenever one of them leaves (a moved input, Drop,
	// eviction) or its value is replaced (Set, Update), the keys built from it
	// leave too, transitively. A value that names a key not held is not stored
	// (Get still returns it); a name equal to the value's own key is ignored.
	// Optional, with Apply or Inputs.
	BuiltFrom func(id []byte, v T) [][]byte
	// DerivedFrom lists what a change empties this entry for: a whole entry, the
	// vocabulary, or a catalog-wide list (OnList).
	DerivedFrom []Source
	// Check rebuilds one stored value and compares it. Nil: Verify skips.
	Check func(g *Graph, id []byte, stored T) error
	// Cap is the most keys held; past it the least recently used leaves.
	// Required, > 0.
	Cap int
	// Narrow runs, when the entry holds data, for a change a whole entry it is
	// derived from reports with Patched; it updates only what the change
	// reaches. Nil: Patched empties the entry, as Set does. Needs a whole entry
	// in DerivedFrom.
	Narrow func(g *Graph, k Keyed[T], change any)
}

// WholeEntry registers a cache with one value of type T.
type WholeEntry[T any] struct {
	Name string
	// Build makes the value on the first Get. Nil: the owner calls Set.
	Build func(g *Graph) (T, error)
	// Apply runs after a commit's reload when the entry holds a value. Nil:
	// commits leave it.
	Apply       func(g *Graph, w Whole[T], roots [][]byte, set effects.Set) error
	DerivedFrom []Source
	Lifetime    Lifetime
	// Check rebuilds the stored value and compares it. Nil: Verify skips.
	Check func(g *Graph, stored T) error
}

// Keyed is the handle of a registered keyed entry.
type Keyed[T any] struct{ id int }

// Whole is the handle of a registered whole entry.
type Whole[T any] struct{ id int }

func (w Whole[T]) source() int { return w.id }

type entry struct {
	name  string
	whole bool
	life  Lifetime
	from  []int
	cap   int
	build any
	apply func(g *Graph, roots [][]byte, set effects.Set) error
	// inputs is the typed Inputs func of a keyed entry, nil without one.
	inputs any
	// builtFrom is the typed BuiltFrom of a keyed entry, nil without one.
	builtFrom any
	// dropMoved drops the keys whose declared inputs moved.
	dropMoved func(g *Graph, moved []InputKey)
	check     func(g *Graph) error
	// narrow is the typed Narrow of a keyed entry, nil without one.
	narrow func(g *Graph, change any)
	held   func(g *Graph) bool
	count  func(g *Graph) int
}

// registry holds every entry in registration order. An entry's id is its
// index plus one, so a zero handle names nothing.
var registry []*entry

func register(e *entry, from []Source) int {
	if e.name == "" {
		panic("graphcache: an entry needs a Name")
	}
	for _, r := range registry {
		if r.name == e.name {
			panic("graphcache: entry " + e.name + " is registered twice")
		}
	}
	for _, s := range from {
		if s == nil {
			panic("graphcache: entry " + e.name + " is derived from nil")
		}
		id := s.source()
		if id < 0 {
			if id == listSource(effects.ListPropertyVocabulary) && e.life == LifeCatalog {
				panic("graphcache: catalog entry " + e.name + " cannot derive from the vocabulary")
			}
			e.from = append(e.from, id)
			continue
		}
		if id < 1 || id > len(registry) {
			panic("graphcache: entry " + e.name + " is derived from an unregistered entry")
		}
		if e.life == LifeCatalog && registry[id-1].life == LifeGraph {
			panic("graphcache: catalog entry " + e.name + " cannot derive from graph entry " + registry[id-1].name)
		}
		e.from = append(e.from, id)
	}
	registry = append(registry, e)
	return len(registry)
}

// RegisterKeyed registers a keyed entry. Owners call it from init.
func RegisterKeyed[T any](e KeyedEntry[T]) Keyed[T] {
	if e.Cap <= 0 {
		panic("graphcache: keyed entry " + e.Name + " needs a Cap")
	}
	if e.Apply == nil && e.Inputs == nil {
		panic("graphcache: keyed entry " + e.Name + " needs an Apply or Inputs")
	}
	if e.Narrow != nil {
		fromWhole := false
		for _, s := range e.DerivedFrom {
			if s != nil && s.source() > 0 {
				fromWhole = true
			}
		}
		if !fromWhole {
			panic("graphcache: keyed entry " + e.Name + " declares Narrow with no whole entry in DerivedFrom")
		}
	}
	info := &entry{name: e.Name, life: LifeGraph, cap: e.Cap}
	if e.Inputs != nil {
		info.inputs = e.Inputs
	}
	if e.BuiltFrom != nil {
		info.builtFrom = e.BuiltFrom
	}
	k := Keyed[T]{id: register(info, e.DerivedFrom)}
	if e.Apply != nil {
		info.apply = func(g *Graph, roots [][]byte, set effects.Set) error {
			return e.Apply(g, k, roots, set)
		}
	}
	if e.Inputs != nil {
		info.dropMoved = func(g *Graph, moved []InputKey) { k.dropMoved(g, moved) }
	}
	if e.Narrow != nil {
		info.narrow = func(g *Graph, change any) { e.Narrow(g, k, change) }
	}
	info.held = func(g *Graph) bool { return k.data(g).len() > 0 }
	info.count = func(g *Graph) int { return k.data(g).len() }
	if e.Check != nil {
		// A Check reads the stored values without counting a use.
		info.check = func(g *Graph) error {
			kv := k.data(g)
			if kv == nil {
				return nil
			}
			for key, it := range kv.items {
				if err := e.Check(g, []byte(key), it.v); err != nil {
					return err
				}
			}
			return nil
		}
	}
	return k
}

// RegisterWhole registers a whole entry. Owners call it from init.
func RegisterWhole[T any](e WholeEntry[T]) Whole[T] {
	info := &entry{name: e.Name, whole: true, life: e.Lifetime}
	w := Whole[T]{id: register(info, e.DerivedFrom)}
	if e.Build != nil {
		info.build = e.Build
	}
	if e.Apply != nil {
		info.apply = func(g *Graph, roots [][]byte, set effects.Set) error {
			return e.Apply(g, w, roots, set)
		}
	}
	info.held = func(g *Graph) bool { _, ok := w.held(g); return ok }
	if e.Check != nil {
		info.check = func(g *Graph) error {
			if v, ok := w.held(g); ok {
				return e.Check(g, v)
			}
			return nil
		}
	}
	return w
}

// EntryInfo is what the registry holds about an entry that a doc names.
type EntryInfo struct {
	Name string
	// Whole is true for a whole entry, which has no Cap.
	Whole    bool
	Lifetime Lifetime
	// Cap is a keyed entry's Cap; 0 for a whole entry.
	Cap int
}

// Entries returns every registered entry in registration order.
func Entries() []EntryInfo {
	out := make([]EntryInfo, len(registry))
	for i, e := range registry {
		out[i] = EntryInfo{Name: e.name, Whole: e.whole, Lifetime: e.life, Cap: e.cap}
	}
	return out
}

// KeyCounts returns the keys each keyed entry holds, by Name.
func (g *Graph) KeyCounts() map[string]int {
	out := map[string]int{}
	if g == nil {
		return out
	}
	for _, e := range registry {
		if !e.whole {
			out[e.name] = e.count(g)
		}
	}
	return out
}

// --- keyed handle ---

type keyedValues[T any] struct {
	items       map[string]*keyedItem[T]
	front, back *keyedItem[T]
	// inputsOf, with the two maps below, is the input index of an entry that
	// declares Inputs: each held key's (ID, Bridge) index keys, and for each
	// index key the held keys that name it. An input whose ID is the held key
	// itself is an own key and is not indexed: a commit finds it by probing items.
	inputsOf func(id []byte, v T) []InputKey
	inputs   map[string][]string
	byInput  map[string]map[string]bool
	// from, with the two maps below, is the built-from index of an entry that
	// declares BuiltFrom: the keys each held key was built from, and for each
	// key the held keys built from it.
	from    func(id []byte, v T) [][]byte
	sources map[string][]string
	builtOn map[string]map[string]bool
}

// inputIndexKey is the index key of an input: Endpoint is not matched.
func inputIndexKey(k InputKey) string { return string(k.ID) + "\x00" + k.Bridge }

// index records the inputs of the value held under key, replacing any before.
func (kv *keyedValues[T]) index(key string, v T) {
	if kv.inputsOf == nil {
		return
	}
	kv.unindex(key)
	seen := map[string]bool{}
	var names []string
	for _, in := range kv.inputsOf([]byte(key), v) {
		if string(in.ID) == key {
			continue
		}
		n := inputIndexKey(in)
		if seen[n] {
			continue
		}
		seen[n] = true
		names = append(names, n)
		if kv.byInput[n] == nil {
			kv.byInput[n] = map[string]bool{}
		}
		kv.byInput[n][key] = true
	}
	if len(names) > 0 {
		kv.inputs[key] = names
	}
}

// unindex forgets the inputs of key.
func (kv *keyedValues[T]) unindex(key string) {
	for _, n := range kv.inputs[key] {
		delete(kv.byInput[n], key)
		if len(kv.byInput[n]) == 0 {
			delete(kv.byInput, n)
		}
	}
	delete(kv.inputs, key)
}

// builtFromOf returns the distinct keys v, held under key, was built from, never
// key itself, and whether every one of them is held.
func (kv *keyedValues[T]) builtFromOf(key string, v T) (names []string, ok bool) {
	if kv.from == nil {
		return nil, true
	}
	seen := map[string]bool{key: true}
	for _, id := range kv.from([]byte(key), v) {
		n := string(id)
		if seen[n] {
			continue
		}
		seen[n] = true
		if _, held := kv.items[n]; !held {
			return nil, false
		}
		names = append(names, n)
	}
	return names, true
}

// build records the keys key was built from, replacing any before.
func (kv *keyedValues[T]) build(key string, names []string) {
	if kv.from == nil {
		return
	}
	kv.unbuild(key)
	for _, n := range names {
		if kv.builtOn[n] == nil {
			kv.builtOn[n] = map[string]bool{}
		}
		kv.builtOn[n][key] = true
	}
	kv.sources[key] = names
}

// unbuild forgets the keys key was built from.
func (kv *keyedValues[T]) unbuild(key string) {
	for _, n := range kv.sources[key] {
		delete(kv.builtOn[n], key)
		if len(kv.builtOn[n]) == 0 {
			delete(kv.builtOn, n)
		}
	}
	delete(kv.sources, key)
}

// dropBuiltOn removes every held key built from key, and those built from
// them. It copies the dependents before it removes any.
func (kv *keyedValues[T]) dropBuiltOn(key string) {
	var deps []string
	for d := range kv.builtOn[key] {
		deps = append(deps, d)
	}
	delete(kv.builtOn, key)
	for _, d := range deps {
		if it, ok := kv.items[d]; ok {
			kv.remove(it)
		}
	}
}

// remove forgets the item, its inputs and the keys built from it.
func (kv *keyedValues[T]) remove(it *keyedItem[T]) {
	kv.unlink(it)
	delete(kv.items, it.key)
	kv.unindex(it.key)
	kv.unbuild(it.key)
	kv.dropBuiltOn(it.key)
}

// replace puts v in the place of its old value: the keys built from the old value leave, and v
// is kept only if every key it names is held; otherwise the item leaves too.
// It reports whether v is held.
func (kv *keyedValues[T]) replace(it *keyedItem[T], v T) bool {
	kv.dropBuiltOn(it.key)
	names, ok := kv.builtFromOf(it.key, v)
	if !ok {
		kv.remove(it)
		return false
	}
	it.v = v
	kv.index(it.key, v)
	kv.build(it.key, names)
	return true
}

type keyedItem[T any] struct {
	key        string
	v          T
	prev, next *keyedItem[T]
}

func (kv *keyedValues[T]) len() int {
	if kv == nil {
		return 0
	}
	return len(kv.items)
}

func (kv *keyedValues[T]) unlink(it *keyedItem[T]) {
	if it.prev != nil {
		it.prev.next = it.next
	} else {
		kv.front = it.next
	}
	if it.next != nil {
		it.next.prev = it.prev
	} else {
		kv.back = it.prev
	}
	it.prev, it.next = nil, nil
}

func (kv *keyedValues[T]) pushFront(it *keyedItem[T]) {
	it.next = kv.front
	if kv.front != nil {
		kv.front.prev = it
	}
	kv.front = it
	if kv.back == nil {
		kv.back = it
	}
}

func (kv *keyedValues[T]) touch(it *keyedItem[T]) {
	if kv.front == it {
		return
	}
	kv.unlink(it)
	kv.pushFront(it)
}

func (k Keyed[T]) data(g *Graph) *keyedValues[T] {
	kv, _ := g.entries[k.id].(*keyedValues[T])
	return kv
}

// capOf is the most keys the entry holds on g: its Cap, or the test override.
func (k Keyed[T]) capOf(g *Graph) int {
	if n, ok := g.capsForTest[k.id]; ok {
		return n
	}
	return registry[k.id-1].cap
}

// SetCapForTest overrides the entry's Cap for g, evicting at once down to it.
// The override survives Drop and Clear and applies to data created later; n <= 0
// restores the Cap. Tests only.
func (k Keyed[T]) SetCapForTest(g *Graph, n int) {
	if g == nil {
		return
	}
	if n <= 0 {
		delete(g.capsForTest, k.id)
		return
	}
	if g.capsForTest == nil {
		g.capsForTest = map[int]int{}
	}
	g.capsForTest[k.id] = n
	if kv := k.data(g); kv != nil {
		for len(kv.items) > n {
			kv.evict()
		}
	}
}

// evict removes the least recently used key.
func (kv *keyedValues[T]) evict() {
	kv.remove(kv.back)
}

// hit returns the value held for id and counts a use. A key that is not 16
// bytes is never held.
func (k Keyed[T]) hit(g *Graph, id []byte) (T, bool) {
	var zero T
	kv := k.data(g)
	if kv == nil || len(id) != 16 {
		return zero, false
	}
	it, ok := kv.items[string(id)]
	if !ok {
		return zero, false
	}
	kv.touch(it)
	return it.v, true
}

// store keeps v under id as the most recently used key, evicting the least
// recently used one when a new key arrives at the Cap. A value that names a key
// the entry does not hold, once the eviction is done, is not kept: a held value
// never outlives a key it was built from. Replacing a held value drops the keys
// built from the old one. It reports whether v is held.
func (k Keyed[T]) store(g *Graph, id []byte, v T) bool {
	if g == nil || len(id) != 16 {
		return false
	}
	kv := k.data(g)
	if kv == nil {
		kv = &keyedValues[T]{items: map[string]*keyedItem[T]{}}
		if fn, ok := registry[k.id-1].inputs.(func(id []byte, v T) []InputKey); ok {
			kv.inputsOf = fn
			kv.inputs = map[string][]string{}
			kv.byInput = map[string]map[string]bool{}
		}
		if fn, ok := registry[k.id-1].builtFrom.(func(id []byte, v T) [][]byte); ok {
			kv.from = fn
			kv.sources = map[string][]string{}
			kv.builtOn = map[string]map[string]bool{}
		}
		if g.entries == nil {
			g.entries = map[int]any{}
		}
		g.entries[k.id] = kv
	}
	if it, ok := kv.items[string(id)]; ok {
		if !kv.replace(it, v) {
			return false
		}
		kv.touch(it)
		return true
	}
	for len(kv.items) >= k.capOf(g) {
		kv.evict()
	}
	key := string(id) // one copy, shared by the map and the item
	names, ok := kv.builtFromOf(key, v)
	if !ok {
		return false
	}
	it := &keyedItem[T]{key: key, v: v}
	kv.items[key] = it
	kv.pushFront(it)
	kv.index(key, v)
	kv.build(key, names)
	return true
}

// Get returns the value held for id, else calls fill, stores its result and
// returns it. A hit and a store count as a use of the key; a new key at the
// Cap evicts the least recently used one. A fill error is returned and nothing
// is stored. A value that BuiltFrom refuses is returned and not stored. A nil
// graph returns the zero value.
func (k Keyed[T]) Get(g *Graph, id []byte, fill func() (T, error)) (T, error) {
	var zero T
	if g == nil {
		return zero, nil
	}
	if v, ok := k.hit(g, id); ok {
		return v, nil
	}
	v, err := fill()
	if err != nil {
		return zero, err
	}
	k.store(g, id, v)
	return v, nil
}

// GetMany returns the values for ids, calling fill once with every id not held
// and storing what it returns for those ids. Held ids count as a use first, in
// ids order, then the fill's values are stored in the order of the missing ids;
// a key the fill returns that was not asked for is neither stored nor
// returned. The map holds each id that has a value, even one a later store
// evicted. A fill error is returned and nothing is stored.
func (k Keyed[T]) GetMany(g *Graph, ids [][]byte, fill func(missing [][]byte) (map[string]T, error)) (map[string]T, error) {
	out := map[string]T{}
	if g == nil {
		return out, nil
	}
	var missing [][]byte
	asked := map[string]bool{}
	for _, id := range ids {
		if v, ok := k.hit(g, id); ok {
			out[string(id)] = v
			continue
		}
		if !asked[string(id)] {
			asked[string(id)] = true
			missing = append(missing, id)
		}
	}
	if len(missing) == 0 {
		return out, nil
	}
	filled, err := fill(missing)
	if err != nil {
		return nil, err
	}
	for _, id := range missing {
		v, ok := filled[string(id)]
		if !ok {
			continue
		}
		k.store(g, id, v)
		out[string(id)] = v
	}
	return out, nil
}

// Held returns the value held for id and counts no use: for a Check, which
// reads other held values of its entry and must not reorder the least recently
// used key.
func (k Keyed[T]) Held(g *Graph, id []byte) (T, bool) {
	var zero T
	kv := k.data(g)
	if g == nil || kv == nil {
		return zero, false
	}
	it, ok := kv.items[string(id)]
	if !ok {
		return zero, false
	}
	return it.v, true
}

// Peek returns the value held for id and never fills. It counts as a use.
func (k Keyed[T]) Peek(g *Graph, id []byte) (T, bool) {
	if g == nil {
		var zero T
		return zero, false
	}
	return k.hit(g, id)
}

// Set stores v for id as the most recently used key. An id that is not 16
// bytes stores nothing, and neither does a value that names a key the entry
// does not hold (BuiltFrom).
func (k Keyed[T]) Set(g *Graph, id []byte, v T) { k.store(g, id, v) }

// Update replaces each held value with fn's result for it, from the most to
// the least recently used key, in place: it counts no use and keeps the use
// order. The keys built from a replaced value leave (BuiltFrom). fn must not
// read or write this entry. A nil graph or an entry that holds nothing does
// nothing.
func (k Keyed[T]) Update(g *Graph, fn func(id []byte, v T) T) {
	if g == nil {
		return
	}
	kv := k.data(g)
	if kv == nil {
		return
	}
	// Replacing a value can remove others, so walk a snapshot of the keys.
	keys := make([]string, 0, len(kv.items))
	for it := kv.front; it != nil; it = it.next {
		keys = append(keys, it.key)
	}
	for _, key := range keys {
		if it, ok := kv.items[key]; ok {
			kv.replace(it, fn([]byte(key), it.v))
		}
	}
}

// Drop forgets the values held for ids.
func (k Keyed[T]) Drop(g *Graph, ids [][]byte) {
	if g == nil {
		return
	}
	kv := k.data(g)
	if kv == nil {
		return
	}
	for _, id := range ids {
		if it, ok := kv.items[string(id)]; ok {
			kv.remove(it)
		}
	}
}

// dropMoved forgets every key with a declared input among moved.
func (k Keyed[T]) dropMoved(g *Graph, moved []InputKey) {
	kv := k.data(g)
	if kv == nil || kv.inputsOf == nil {
		return
	}
	var drop []string
	for _, m := range moved {
		for key := range kv.byInput[inputIndexKey(m)] {
			drop = append(drop, key)
		}
		// The moved key may be an own key of the value held under its ID.
		if it, ok := kv.items[string(m.ID)]; ok {
			want := inputIndexKey(m)
			for _, in := range kv.inputsOf(m.ID, it.v) {
				if inputIndexKey(in) == want {
					drop = append(drop, string(m.ID))
					break
				}
			}
		}
	}
	for _, key := range drop {
		if it, ok := kv.items[key]; ok {
			kv.remove(it)
		}
	}
}

// Clear forgets every value held.
func (k Keyed[T]) Clear(g *Graph) {
	if g == nil {
		return
	}
	delete(g.entries, k.id)
}

// DropNamedGraphs is the Apply of an entry keyed by Evidence graph: a commit
// drops the graphs its effects name (Set.EvidenceGraphs) and nothing else.
func DropNamedGraphs[T any](g *Graph, k Keyed[T], _ [][]byte, set effects.Set) error {
	k.Drop(g, set.EvidenceGraphs)
	return nil
}

// DropDeletedGraphs is the Apply of an entry keyed by Evidence graph that holds
// only what a Subject's values decide: a commit drops the graphs its effects
// report as deleted (Set.Deleted) and keeps one a write merely names.
func DropDeletedGraphs[T any](g *Graph, k Keyed[T], _ [][]byte, set effects.Set) error {
	k.Drop(g, set.DeletedOf(catalogmodel.KindEvidenceGraph))
	return nil
}

// --- whole handle ---

func (w Whole[T]) held(g *Graph) (T, bool) {
	var zero T
	if g == nil {
		return zero, false
	}
	v, ok := g.entries[w.id].(wholeValue[T])
	if !ok {
		return zero, false
	}
	return v.v, true
}

type wholeValue[T any] struct{ v T }

// Peek returns the held value and never builds one, as Keyed.Peek: false when
// the entry is empty, whatever its Build.
func (w Whole[T]) Peek(g *Graph) (T, bool) { return w.held(g) }

// Get returns the held value, else runs the entry's Build, stores and returns
// it. With no Build it returns false and the owner stores with Set. A first
// fill by Build empties no reader. On a write's graph (Over) a catalog entry
// builds through the transaction, once per graph; a graph entry is neither
// built nor stored, so ok is false and the owner composes without it.
func (w Whole[T]) Get(g *Graph) (T, bool, error) {
	var zero T
	if g == nil {
		return zero, false, nil
	}
	if v, ok := w.held(g); ok {
		return v, true, nil
	}
	e := registry[w.id-1]
	build, _ := e.build.(func(*Graph) (T, error))
	if build == nil || (g.alt != nil && e.life == LifeGraph) {
		return zero, false, nil
	}
	v, err := build(g)
	if err != nil {
		return zero, false, err
	}
	w.put(g, v)
	return v, true, nil
}

func (w Whole[T]) put(g *Graph, v T) {
	if g.entries == nil {
		g.entries = map[int]any{}
	}
	g.entries[w.id] = wholeValue[T]{v: v}
}

// Set stores v and empties every entry derived from this one. On a write's
// graph a graph-lifetime entry stores nothing.
func (w Whole[T]) Set(g *Graph, v T) {
	if g == nil || (g.alt != nil && registry[w.id-1].life == LifeGraph) {
		return
	}
	w.put(g, v)
	g.readers(w.id, nil, false)
}

// Patched reports that the held value was patched in place, and what changed.
// Each entry derived from this one, in registration order, is emptied with its
// own readers, except a held keyed entry that declares Narrow: that one runs it
// with change and keeps its values. It stores nothing; on a write's graph a
// graph-lifetime entry does nothing, as Set.
func (w Whole[T]) Patched(g *Graph, change any) {
	if g == nil || (g.alt != nil && registry[w.id-1].life == LifeGraph) {
		return
	}
	g.readers(w.id, change, true)
}

// Drop empties the entry and every entry derived from it.
func (w Whole[T]) Drop(g *Graph) {
	if g == nil {
		return
	}
	delete(g.entries, w.id)
	g.readers(w.id, nil, false)
}

// --- graph side ---

// readers empties every entry derived from src, then those derived from them.
// With narrow, a held entry that declares Narrow runs it with change instead of
// being emptied; a keyed entry is never a Source, so nothing further is walked
// from it. A slot derives only from earlier ones, so it ends.
func (g *Graph) readers(src int, change any, narrow bool) {
	for i, e := range registry {
		if !slices.Contains(e.from, src) {
			continue
		}
		if narrow && e.narrow != nil {
			if e.held(g) {
				e.narrow(g, change)
			}
			continue
		}
		delete(g.entries, i+1)
		g.readers(i+1, nil, false)
	}
}

// dropGraphEntries empties every graph-lifetime entry.
func (g *Graph) dropGraphEntries() {
	for i, e := range registry {
		if e.life == LifeGraph {
			delete(g.entries, i+1)
		}
	}
}

// applyEntries drops, in each held entry that declares Inputs, the keys whose
// inputs the commit moved, then runs each held entry's Apply, in registration
// order. The first error stops the loop.
func (g *Graph) applyEntries(roots [][]byte, set effects.Set, moved []InputKey) error {
	for _, e := range registry {
		if e.held == nil || !e.held(g) {
			continue
		}
		if e.dropMoved != nil {
			e.dropMoved(g, moved)
		}
		if e.apply == nil || !e.held(g) {
			continue
		}
		if err := e.apply(g, roots, set); err != nil {
			return err
		}
	}
	return nil
}

// verifyEntries runs each entry's Check over its stored values.
func (g *Graph) verifyEntries() error {
	for _, e := range registry {
		if e.check == nil {
			continue
		}
		if err := e.check(g); err != nil {
			return fmt.Errorf("graphcache: entry %s: %w", e.name, err)
		}
	}
	return nil
}
