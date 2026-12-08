package conclusionsummaries

import (
	"bytes"
	"encoding/binary"
	"maps"
	"strings"

	"github.com/Jake-Robins-Studios/provenencia/core/apperr"
	"github.com/Jake-Robins-Studios/provenencia/core/conclusiontitle"
	"github.com/Jake-Robins-Studios/provenencia/core/database"
	"github.com/Jake-Robins-Studios/provenencia/core/database/canonicalentities"
	"github.com/Jake-Robins-Studios/provenencia/core/database/effects"
	"github.com/Jake-Robins-Studios/provenencia/core/database/gallery"
	"github.com/Jake-Robins-Studios/provenencia/core/database/graphcache"
	"github.com/Jake-Robins-Studios/provenencia/core/database/nameformats"
	"github.com/Jake-Robins-Studios/provenencia/core/datevalue"
	"github.com/Jake-Robins-Studios/provenencia/core/hops"
	"github.com/Jake-Robins-Studios/provenencia/core/matchregistry"
	"github.com/Jake-Robins-Studios/provenencia/core/namevalue"
	"github.com/Jake-Robins-Studios/provenencia/core/valuecodec"
	"github.com/Jake-Robins-Studios/provenencia/core/valuecompare"
	"github.com/Jake-Robins-Studios/provenencia/core/vocabkey"
	"github.com/Jake-Robins-Studios/provenencia/core/workcount"
)

// PlaceGraphsBuilt counts the place graphs buildPlaceGraph builds. Tests only
// read it.
var PlaceGraphsBuilt = workcount.New("place graphs built")

// vocab is the label map a summary resolves at read time. Term and Property
// labels and "today" are not stored on the row, so a rename or a new day does
// not throw the row away.
type vocab struct {
	propID map[string][]byte
	// propLabel is each product Property's catalog label, keyed by Property key.
	propLabel map[string]string
	termLabel map[string]string
	// termOrigin is each term's origin: a key names a product term only with the product's.
	termOrigin map[string]string
	typeID     map[string][]byte
}

func vocabulary(g *graphcache.Graph) (vocab, error) {
	if v, ok := g.Labels(); ok {
		if got, is := v.(vocab); is {
			return got, nil
		}
	}
	loaded, err := loadVocab(g)
	if err != nil {
		return vocab{}, err
	}
	g.SetLabels(loaded)
	return loaded, nil
}

// loadVocab is the label map of the graph's vocabulary, which holds the one
// read of the catalog's labels.
func loadVocab(g *graphcache.Graph) (vocab, error) {
	v, err := g.Vocabulary()
	if err != nil {
		return vocab{}, err
	}
	return labelsOf(v), nil
}

// labelsOf projects a vocabulary into the label map: the product's Properties
// and subject types, and every term.
func labelsOf(v graphcache.Vocabulary) vocab {
	out := vocab{
		propID:     map[string][]byte{},
		propLabel:  map[string]string{},
		termLabel:  map[string]string{},
		termOrigin: map[string]string{},
		typeID:     map[string][]byte{},
	}
	for _, p := range v.Properties {
		if p.Origin == vocabkey.OriginProvenencia {
			out.propID[p.Key] = append([]byte(nil), p.ID...)
			out.propLabel[p.Key] = p.Label
		}
	}
	for _, t := range v.Terms {
		out.termLabel[string(t.ID)] = t.Label
		out.termOrigin[string(t.ID)] = t.Origin
	}
	for _, t := range v.Types {
		if t.Origin == vocabkey.OriginProvenencia {
			out.typeID[t.Key] = append([]byte(nil), t.ID...)
		}
	}
	return out
}

// TermLabeler returns a function that builds the summary-wire Term of a term
// id and key, with its label and origin filled as every summary term is. It
// reports false when the id is not a term of the catalog's vocabulary.
func TermLabeler(c *database.Catalog) (func(id []byte, key string) (Term, bool), error) {
	v, err := vocabulary(c.Graph())
	if err != nil {
		return nil, err
	}
	return func(id []byte, key string) (Term, bool) {
		t, ok := v.term(id, key)
		if !ok {
			return Term{}, false
		}
		return *v.finishTerm(&t), true
	}, nil
}

// term is the unfinished Term of a term id and key, and whether the id is a
// term of the vocabulary. It is the one known-term rule of every role read.
func (v vocab) term(id []byte, key string) (Term, bool) {
	if _, ok := v.termLabel[string(id)]; !ok {
		return Term{}, false
	}
	return Term{ID: id, Key: key}, true
}

func (v vocab) prop(key string) []byte { return v.propID[key] }

// propLabelOf is the catalog label of the product Property with key.
func (v vocab) propLabelOf(key string) string { return v.propLabel[key] }

// finishTerm returns a copy of t with its label and origin filled from the
// vocabulary; it never writes through t, which may be a stored row's.
func (v vocab) finishTerm(t *Term) *Term {
	if t == nil {
		return nil
	}
	out := *t
	out.Label = v.termLabel[string(out.ID)]
	out.Origin = v.termOrigin[string(out.ID)]
	return &out
}

// finishFacts fills the read-time labels of a term-valued Property's facts.
func (v vocab) finishFacts(f TermFacts, propertyKey string) TermFacts {
	f.Term = v.finishTerm(f.Term)
	f.PropertyLabel = v.propLabelOf(propertyKey)
	return f
}

// follow reads a hop through a scope, so a row's inputs record it. A nil scope
// follows nothing.
func follow(in *graphcache.InputScope, id []byte, hop hops.Hop) ([]graphcache.Link, error) {
	if in == nil {
		return nil, nil
	}
	return in.Follow(id, hop)
}

func keptName(n *graphcache.Node, propID []byte) (*namevalue.Value, int, error) {
	rows := n.Kept(propID)
	row, ok := graphcache.Rank1(rows)
	if !ok || !conclusiontitle.Names(len(row.Name) > 0, "") {
		return nil, len(rows), nil
	}
	name, err := valuecodec.UnmarshalName(row.Name)
	if err != nil {
		return nil, 0, err
	}
	return &name, len(rows), nil
}

func keptText(n *graphcache.Node, propID []byte) (string, int) {
	rows := n.Kept(propID)
	row, ok := graphcache.Rank1(rows)
	if !ok || !row.HasText || !conclusiontitle.Names(false, row.Text) {
		return "", len(rows)
	}
	return conclusiontitle.Label(row.Text), len(rows)
}

func keptTerm(n *graphcache.Node, propID []byte) (id []byte, key string, nkept int) {
	rows := n.Kept(propID)
	row, ok := graphcache.Rank1(rows)
	if !ok || row.TermKey == "" {
		return nil, "", len(rows)
	}
	return append([]byte(nil), row.TermID...), row.TermKey, len(rows)
}

// keptTermFacts is the rank-1 kept term of a Property and the kept count.
func keptTermFacts(n *graphcache.Node, propID []byte) TermFacts {
	id, key, count := keptTerm(n, propID)
	f := TermFacts{Count: count}
	if key != "" {
		f.Term = &Term{ID: id, Key: key}
	}
	return f
}

func keptDateAt(n *graphcache.Node, propID []byte) (*datevalue.Value, int, error) {
	rows := n.Kept(propID)
	row, ok := graphcache.Rank1(rows)
	if !ok {
		return nil, len(rows), nil
	}
	date, err := unmarshalDate(row.Date)
	if err != nil || date == nil {
		return nil, len(rows), err
	}
	return date, len(rows), nil
}

// keptDates is every kept value of a date Property, in rank order: the
// samples of a period. A value that does not decode is skipped. The values are
// read once per compose.
func keptDates(n *graphcache.Node, propID []byte) []datevalue.Value {
	var out []datevalue.Value
	for _, row := range n.Kept(propID) {
		if date, err := unmarshalDate(row.Date); err == nil && date != nil {
			out = append(out, *date)
		}
	}
	return out
}

// eventLead and eventPeriod are the four Property keys an Event's dating reads:
// the lead date, and the start, end and as-of samples of its period.
var eventLead, eventPeriod = matchregistry.Default().Subject.EventPeriod()

var datingPropertiesByKind = func() map[valuecompare.DatingKind][]DatingProperty {
	occurrence := DatingProperty{eventLead, DatingRoleOccurrence}
	start := DatingProperty{eventPeriod.Start, DatingRoleStart}
	end := DatingProperty{eventPeriod.End, DatingRoleEnd}
	asOf := DatingProperty{eventPeriod.Samples, DatingRoleAsOf}
	return map[valuecompare.DatingKind][]DatingProperty{
		valuecompare.DatingOccurrence: {occurrence},
		valuecompare.DatingSpan:       {start, end},
		valuecompare.DatingAsOf:       {start, asOf, end},
		valuecompare.DatingNone:       {occurrence, start, end, asOf},
	}
}()

// datingProperties are the Properties behind a dating of the kind, from the
// event period registry: a shared slice, read only.
func datingProperties(kind valuecompare.DatingKind) []DatingProperty {
	return datingPropertiesByKind[kind]
}

// keptTexts is the kept texts of a Property in rank order, trimmed, leaving out
// a value with no text: the names of a kind titled by them.
func keptTexts(n *graphcache.Node, propID []byte) []string {
	var names []string
	for _, row := range n.Kept(propID) {
		if row.HasText && conclusiontitle.Names(false, row.Text) {
			names = append(names, conclusiontitle.Label(row.Text))
		}
	}
	return names
}

// SortByPersonsList puts rows in Persons-list order, as PersonsByIDs returns them:
// for a caller that joins rows from more than one read.
func SortByPersonsList(c *database.Catalog, rows []PersonSummary) error {
	key, err := personKeyer(c)
	if err != nil {
		return err
	}
	sortByKey(rows, key)
	return nil
}

// personKeyer keys a Person row by the catalog's name profile, loaded once.
func personKeyer(c *database.Catalog) (func(PersonSummary) ListKey, error) {
	loaded, err := nameformats.LoadFor(c.Graph())
	if err != nil {
		return nil, err
	}
	return func(h PersonSummary) ListKey { return personListKey(h, loaded.Profile) }, nil
}

// handleActivity is a handle's newest canonical_entity revision, from the
// display cache's last-activity map. The lists fill it onto the rows they
// return, after composing; the finished rows never hold it, because a note edit
// moves the scope without dropping the cached row, and search composes the same
// rows over a throwaway graph during a write.
func handleActivity(c *database.Catalog, id []byte) (effects.Activity, error) {
	return c.Graph().Activity(effects.ScopeCanonicalEntity, id)
}

// Row is one kind's summary: a PersonSummary, EventSummary, PlaceSummary or
// OrganizationSummary.
// Summaries holds rows by kind so a caller that does not care which kind it
// has reads it without a type switch.
type Row interface {
	// PrimaryKind is the primary kind the row summarizes. (PlaceSummary already
	// has a Kind field, so the method cannot be called Kind.)
	PrimaryKind() string
	// LeadPicture is the image File of the picture the row leads with, or nil.
	LeadPicture() []byte
	// EntityID is the raw id of the entity the row summarizes.
	EntityID() []byte
	// TitleSource is where the row's handle takes its title from: its name,
	// else its working label, else its ref.
	TitleSource() conclusiontitle.Source
	// RowListKey is the key the row's list sorts by: ListKey, filled by List.
	RowListKey() ListKey
	isRow()
}

// kindReader is a kind's read of its summaries, and its check that a stored row
// still matches a fresh one.
type kindReader struct {
	// read composes the rows of the wanted unmerged entities of the kind, in
	// list order, with the inputs each was composed from.
	read func(g *graphcache.Graph, ids [][]byte, store bool, rec *inputBudget) ([]Row, map[string][]graphcache.InputKey, error)
	// check returns an error when stored, a row of the kind, does not match a
	// fresh row for id.
	check func(g *graphcache.Graph, v vocab, id []byte, row Row) error
	// list reads the unmerged entities of the kind among ids (every one when
	// there are none) in list order, each with its ListKey and Updated.
	list func(c *database.Catalog, ids [][]byte) ([]Row, error)
}

// kindRead composes one kind's summaries: persons, events, places and
// organizations share this signature. all reads every unmerged entity of the
// kind, else the unmerged ones among ids; the rows come back in list order.
type kindRead[H Row] func(g *graphcache.Graph, ids [][]byte, all, store bool, rec *inputBudget) ([]H, map[string][]graphcache.InputKey, error)

// listRow is a summary row that takes its list-only fields: withList returns
// the row with its ListKey and Updated set.
type listRow[H Row] interface {
	Row
	withList(ListKey, effects.Activity) H
}

// readerOf is the kindReader of a kind's read, with its check and its list
// fields: keyer gives the function that keys a row (it may read the catalog
// once); the row's withList puts its ListKey and Updated onto it.
func readerOf[H listRow[H]](read kindRead[H], check func(g *graphcache.Graph, v vocab, id []byte, row Row) error, keyer func(c *database.Catalog) (func(H) ListKey, error)) kindReader {
	return kindReader{
		read: func(g *graphcache.Graph, ids [][]byte, store bool, rec *inputBudget) ([]Row, map[string][]graphcache.InputKey, error) {
			out, inputs, err := read(g, ids, false, store, rec)
			return RowsOf(out), inputs, err
		},
		check: check,
		list:  listOf(read, keyer),
	}
}

// listOf is a kind's list read: the rows of all, or of the unmerged ids, with
// the list-only fields filled after composing.
func listOf[H listRow[H]](read kindRead[H], keyer func(c *database.Catalog) (func(H) ListKey, error)) func(c *database.Catalog, ids [][]byte) ([]Row, error) {
	return func(c *database.Catalog, ids [][]byte) ([]Row, error) {
		rows, _, err := read(c.Graph(), ids, len(ids) == 0, true, nil)
		if err != nil || len(rows) == 0 {
			return nil, err
		}
		key, err := keyer(c)
		if err != nil {
			return nil, err
		}
		for i, h := range rows {
			updated, err := handleActivity(c, h.EntityID())
			if err != nil {
				return nil, err
			}
			rows[i] = h.withList(key(h), updated)
		}
		return RowsOf(rows), nil
	}
}

// ErrUnknownKind is a list read of a kind with no summary reader. Swift sends a
// typed primary kind, so it is a programming error.
var ErrUnknownKind = apperr.New(apperr.CodeInternalUnknown, apperr.KindInternal)

// List reads the unmerged entities of kind among ids (every one when there are
// none) in list order, each row with its ListKey and Updated.
func List(c *database.Catalog, kind string, ids [][]byte) ([]Row, error) {
	reader, ok := readerByKind[kind]
	if !ok {
		return nil, ErrUnknownKind
	}
	return reader.list(c, ids)
}

// keyerOf is a keyer of a kind whose list key needs no catalog read.
func keyerOf[H Row](key func(H) ListKey) func(*database.Catalog) (func(H) ListKey, error) {
	return func(*database.Catalog) (func(H) ListKey, error) { return key, nil }
}

// readerByKind holds the summary reader of each primary kind. TestReaderByKindIsBuilt
// holds its keys to the kinds with a summaries layer.
var readerByKind = map[string]kindReader{
	vocabkey.Person:       readerOf(persons, checkFinished(persons, finishPerson), personKeyer),
	vocabkey.Event:        readerOf(events, checkFinished(events, finishEvent), keyerOf(eventListKey)),
	vocabkey.Place:        readerOf(places, checkPlace, keyerOf(placeListKey)),
	vocabkey.Organization: readerOf(organizations, checkFinished(organizations, finishOrganization), keyerOf(organizationListKey)),
}

// RowsOf is rows as Rows, for NewSummaries.
func RowsOf[H Row](rows []H) []Row {
	out := make([]Row, len(rows))
	for i, r := range rows {
		out[i] = r
	}
	return out
}

// Summaries is the summaries ByIDs read: each kind's rows, found by the
// entity's raw id.
type Summaries struct {
	rows map[string]map[string]Row
	// inputs are the keys each composed row was read from, by the entity's
	// raw id. Only RowsForSearch fills them.
	inputs map[string][]graphcache.InputKey
}

// Inputs are the handles, links and associations the row with id was composed
// from, without the row's own values. A row that was not composed has none.
func (h Summaries) Inputs(id []byte) []graphcache.InputKey {
	return h.inputs[string(id)]
}

// Row is the summary of the entity of kind with id, or false when it was not
// read. An id is looked up under the kind the caller names.
func (h Summaries) Row(kind string, id []byte) (Row, bool) {
	r, ok := h.rows[kind][string(id)]
	return r, ok
}

// RowOf is the summary of the entity with id as the kind H summarizes, or
// false when it was not read. The kind is the one H's zero value names.
func RowOf[H Row](h Summaries, id []byte) (H, bool) {
	var zero H
	r, ok := h.Row(zero.PrimaryKind(), id)
	if !ok {
		return zero, false
	}
	v, ok := r.(H)
	return v, ok
}

// Person is the summary of the Person with id, or false when it was not read.
func (h Summaries) Person(id []byte) (PersonSummary, bool) { return RowOf[PersonSummary](h, id) }

// Event is the summary of the Event with id, or false when it was not read.
func (h Summaries) Event(id []byte) (EventSummary, bool) { return RowOf[EventSummary](h, id) }

// Place is the summary of the Place with id, or false when it was not read.
func (h Summaries) Place(id []byte) (PlaceSummary, bool) { return RowOf[PlaceSummary](h, id) }

// PictureImageFileIDs is the image File of every summary that leads with a
// picture, for one files.RelPaths call.
func (h Summaries) PictureImageFileIDs() [][]byte {
	var out [][]byte
	for _, kind := range vocabkey.PrimaryKinds() {
		for _, r := range h.rows[kind] {
			if pic := r.LeadPicture(); len(pic) > 0 {
				out = append(out, pic)
			}
		}
	}
	return out
}

// Want is the entities a read asks for, by kind.
type Want struct {
	ids map[string][][]byte
}

// Add keeps a 16-byte id of a kind that has a summary reader and ignores any
// other kind or id.
func (w *Want) Add(kind string, id []byte) {
	if len(id) != 16 {
		return
	}
	if _, ok := readerByKind[kind]; !ok {
		return
	}
	if w.ids == nil {
		w.ids = map[string][][]byte{}
	}
	w.ids[kind] = append(w.ids[kind], id)
}

// IDs returns the ids asked for of kind, in the order they were added.
func (w Want) IDs(kind string) [][]byte { return w.ids[kind] }

// NewSummaries indexes the given rows by the entity's raw id; build each list
// with RowsOf.
func NewSummaries(lists ...[]Row) Summaries {
	out := Summaries{rows: map[string]map[string]Row{}}
	for _, rows := range lists {
		out.add(rows)
	}
	return out
}

// ByIDs reads the summaries of the wanted unmerged entities, each kind in one
// call. A kind with no ids is not read. An id that is unknown, merged, or of
// another kind is absent from its kind's summaries.
func ByIDs(c *database.Catalog, w Want) (Summaries, error) {
	out := Summaries{rows: map[string]map[string]Row{}}
	for _, kind := range vocabkey.PrimaryKinds() {
		rows, err := readByIDs(c, kind, w.IDs(kind))
		if err != nil {
			return Summaries{}, err
		}
		out.add(rows)
	}
	return out, nil
}

// readByIDs reads the summaries of the unmerged entities of kind among ids, in
// list order, and stores them. No ids, or a kind with no reader, reads nothing.
func readByIDs(c *database.Catalog, kind string, ids [][]byte) ([]Row, error) {
	reader, ok := readerByKind[kind]
	if !ok || len(database.UniqueBlobIDs(ids)) == 0 {
		return nil, nil
	}
	rows, _, err := reader.read(c.Graph(), ids, true, nil)
	return rows, err
}

// typedRows converts rows read for one kind back to that kind's summary type.
func typedRows[H Row](rows []Row, err error) ([]H, error) {
	if err != nil || rows == nil {
		return nil, err
	}
	out := make([]H, len(rows))
	for i, r := range rows {
		out[i] = r.(H)
	}
	return out, nil
}

// add indexes rows by kind and the entity's raw id.
func (h *Summaries) add(rows []Row) {
	for _, r := range rows {
		m := h.rows[r.PrimaryKind()]
		if m == nil {
			m = make(map[string]Row, len(rows))
			h.rows[r.PrimaryKind()] = m
		}
		m[string(r.EntityID())] = r
	}
}

// PersonsByIDs returns the summaries of the given unmerged Persons in list
// order. Unknown, merged, and non-Person ids are absent.
func PersonsByIDs(c *database.Catalog, ids [][]byte) ([]PersonSummary, error) {
	return typedRows[PersonSummary](readByIDs(c, vocabkey.Person, ids))
}

func persons(g *graphcache.Graph, ids [][]byte, all, store bool, rec *inputBudget) ([]PersonSummary, map[string][]graphcache.InputKey, error) {
	if g == nil {
		return nil, nil, nil
	}
	v, err := vocabulary(g)
	if err != nil {
		return nil, nil, err
	}
	nodes, err := nodesOf(g, v.typeID[vocabkey.Person], ids, all)
	if err != nil {
		return nil, nil, err
	}
	out, inputs, err := composePersons(g, v, nodes, store, rec)
	if err != nil {
		return nil, nil, err
	}
	loaded, err := nameformats.LoadFor(g)
	if err != nil {
		return nil, nil, err
	}
	sortPersons(out, loaded.Profile)
	return out, inputs, nil
}

// EventsByIDs returns the summaries of the given unmerged Events in list order.
func EventsByIDs(c *database.Catalog, ids [][]byte) ([]EventSummary, error) {
	return typedRows[EventSummary](readByIDs(c, vocabkey.Event, ids))
}

// RowsForSearch composes the wanted summaries on one graph. Search
// reprojection calls this so a mixed batch does not open a graph per kind.
func RowsForSearch(g *graphcache.Graph, w Want) (Summaries, error) {
	out := Summaries{rows: map[string]map[string]Row{}}
	inputs := map[string][]graphcache.InputKey{}
	rec := &inputBudget{}
	for _, kind := range vocabkey.PrimaryKinds() {
		reader, ok := readerByKind[kind]
		ids := w.IDs(kind)
		if !ok || len(ids) == 0 {
			continue
		}
		rows, more, err := reader.read(g, ids, false, rec)
		if err != nil {
			return Summaries{}, err
		}
		out.add(rows)
		maps.Copy(inputs, more)
	}
	if !rec.over {
		out.inputs = inputs
	}
	return out, nil
}

func events(g *graphcache.Graph, ids [][]byte, all, store bool, rec *inputBudget) ([]EventSummary, map[string][]graphcache.InputKey, error) {
	if g == nil {
		return nil, nil, nil
	}
	v, err := vocabulary(g)
	if err != nil {
		return nil, nil, err
	}
	nodes, err := nodesOf(g, v.typeID[vocabkey.Event], ids, all)
	if err != nil {
		return nil, nil, err
	}
	out, inputs, err := composeEvents(g, v, nodes, store, rec)
	if err != nil {
		return nil, nil, err
	}
	sortEvents(out)
	return out, inputs, nil
}

// PlacesByIDs returns the summaries of the given unmerged Places in list order.
func PlacesByIDs(c *database.Catalog, ids [][]byte) ([]PlaceSummary, error) {
	return typedRows[PlaceSummary](readByIDs(c, vocabkey.Place, ids))
}

func places(g *graphcache.Graph, ids [][]byte, all, store bool, rec *inputBudget) ([]PlaceSummary, map[string][]graphcache.InputKey, error) {
	if g == nil {
		return nil, nil, nil
	}
	v, err := vocabulary(g)
	if err != nil {
		return nil, nil, err
	}
	nodes, err := nodesOf(g, v.typeID[vocabkey.Place], ids, all)
	if err != nil {
		return nil, nil, err
	}
	out, inputs, err := composePlaces(g, v, nodes, store, rec)
	if err != nil {
		return nil, nil, err
	}
	sortPlaces(out)
	return out, inputs, nil
}

func nodesOf(g *graphcache.Graph, typeID []byte, ids [][]byte, all bool) ([]*graphcache.Node, error) {
	if all {
		return g.Kind(typeID)
	}
	ids = database.UniqueBlobIDs(ids)
	if err := g.Nodes(ids); err != nil {
		return nil, err
	}
	var out []*graphcache.Node
	for _, id := range ids {
		n, err := g.Node(id)
		if err != nil {
			return nil, err
		}
		if !n.Is(typeID) {
			continue
		}
		out = append(out, n)
	}
	return out, nil
}

// needed returns the nodes with no stored H display row when store is on, else
// all of them: the ones a compose must build fresh.
func needed[H any](g *graphcache.Graph, nodes []*graphcache.Node, store bool) []*graphcache.Node {
	if !store {
		return nodes
	}
	var need []*graphcache.Node
	for _, n := range nodes {
		if row, ok := g.Display(n.ID); ok {
			if _, is := row.(H); is {
				continue
			}
		}
		need = append(need, n)
	}
	return need
}

// displayed returns one H per node in order: the fresh row, else the stored
// one, each through finish (a stored row is composed but not finished).
func displayed[H any](g *graphcache.Graph, nodes []*graphcache.Node, fresh map[string]H, finish func(H) H) []H {
	out := make([]H, 0, len(nodes))
	for _, n := range nodes {
		h, ok := fresh[string(n.ID)]
		if !ok {
			row, _ := g.Display(n.ID)
			h = row.(H)
		}
		out = append(out, finish(h))
	}
	return out
}

func composePersons(g *graphcache.Graph, v vocab, nodes []*graphcache.Node, store bool, rec *inputBudget) ([]PersonSummary, map[string][]graphcache.InputKey, error) {
	var need [][]byte
	var eventIDs [][]byte
	byID := map[string]*graphcache.Node{}
	for _, n := range nodes {
		byID[string(n.ID)] = n
	}
	scopes := map[string]*graphcache.InputScope{}
	collect := g.NoInputs()
	for _, n := range needed[PersonSummary](g, nodes, store) {
		need = append(need, n.ID)
		scopes[string(n.ID)] = rec.scope(g, n.ID)
		links, err := follow(collect, n.ID, hops.EventsOfSubject)
		if err != nil {
			return nil, nil, err
		}
		for _, l := range links {
			eventIDs = append(eventIDs, l.Neighbor)
		}
	}
	if err := g.Nodes(eventIDs); err != nil {
		return nil, nil, err
	}
	// A person's places are those of its birth and death events only. Each
	// pick's locations are read once, through its person's scope, and then
	// voted: the places are folded first, and the associations of the events
	// whose places conflict load in one call.
	type life struct{ births, deaths []lifePick }
	lives := map[string]life{}
	var seeds [][]byte
	for _, id := range need {
		births, deaths, err := lifePicks(scopes[string(id)], v, byID[string(id)])
		if err != nil {
			return nil, nil, err
		}
		for _, picks := range [][]lifePick{births, deaths} {
			for i := range picks {
				if picks[i].locations, err = eventLocations(scopes[string(id)], picks[i].event.ID); err != nil {
					return nil, nil, err
				}
				seeds = append(seeds, neighborsOf(picks[i].locations)...)
			}
		}
		lives[string(id)] = life{births, deaths}
	}
	pg, err := buildPlaceGraph(g, v, seeds)
	if err != nil {
		return nil, nil, err
	}
	var assocs [][]byte
	for _, l := range lives {
		for _, picks := range [][]lifePick{l.births, l.deaths} {
			for i := range picks {
				picks[i].prep = prepareVote(pg, picks[i].date, picks[i].locations)
				assocs = append(assocs, picks[i].prep.assocs...)
			}
		}
	}
	if err := g.Nodes(assocs); err != nil {
		return nil, nil, err
	}
	needNodes := make([]*graphcache.Node, len(need))
	for i, id := range need {
		needNodes[i] = byID[string(id)]
	}
	leads, err := leadPictures(g, needNodes)
	if err != nil {
		return nil, nil, err
	}
	fresh := map[string]PersonSummary{}
	inputs := map[string][]graphcache.InputKey{}
	for _, id := range need {
		in, l := scopes[string(id)], lives[string(id)]
		h, seeds, err := onePerson(v, byID[string(id)], in, leads[string(id)], l.births, l.deaths)
		if err != nil {
			return nil, nil, err
		}
		rec.addClosure(in, pg, seeds)
		rec.keep(inputs, id, in)
		fresh[string(id)] = h
		if store {
			g.SetDisplay(id, h)
		}
	}
	return displayed(g, nodes, fresh, func(h PersonSummary) PersonSummary { return finishPerson(v, h) }), inputs, nil
}

// finishPerson fills the read-time labels of a stored person row.
func finishPerson(v vocab, h PersonSummary) PersonSummary {
	h.Gender = v.finishFacts(h.Gender, vocabkey.PropertyGender)
	h.SexAtBirth = v.finishFacts(h.SexAtBirth, vocabkey.PropertySexAtBirth)
	return h
}

// leadPictures returns each node's leading gallery image File id, keyed by
// string(entity id). A node with no gallery picture is absent.
func leadPictures(g *graphcache.Graph, nodes []*graphcache.Node) (map[string][]byte, error) {
	v, err := g.Vocabulary()
	if err != nil {
		return nil, err
	}
	props := gallery.PropertyIDs(v)
	out := map[string][]byte{}
	for _, n := range nodes {
		if l, ok := gallery.Lead(gallery.Of(n, props)); ok {
			out[string(n.ID)] = l.ImageFileID
		}
	}
	return out, nil
}

// onePerson composes a person's row, and returns the places its birth and
// death events are located at, which the caller records the closure of.
func onePerson(v vocab, n *graphcache.Node, in *graphcache.InputScope, lead []byte, births, deaths []lifePick) (PersonSummary, [][]byte, error) {
	h := PersonSummary{Entity: canonicalentities.FromNode(n), PictureImageFileID: lead}
	name, count, err := keptName(n, v.prop(vocabkey.PropertyName))
	if err != nil {
		return PersonSummary{}, nil, err
	}
	h.Name, h.NameValueCount = name, count
	h.Gender = keptTermFacts(n, v.prop(vocabkey.PropertyGender))
	h.SexAtBirth = keptTermFacts(n, v.prop(vocabkey.PropertySexAtBirth))
	var birthSeeds, deathSeeds [][]byte
	if h.Birth, birthSeeds, err = lifeFacts(in, v, births); err != nil {
		return PersonSummary{}, nil, err
	}
	if h.Death, deathSeeds, err = lifeFacts(in, v, deaths); err != nil {
		return PersonSummary{}, nil, err
	}
	return h, append(birthSeeds, deathSeeds...), nil
}

type lifePick struct {
	event *graphcache.Node
	date  *datevalue.Value
	// dateProp is the Property the date was read from (lifeDate).
	dateProp []byte
	count    int
	// key is the pick's place in date order.
	key dateKey
	// locations are the event's location links (eventLocations) and prep the
	// first half of its place vote; composePersons fills both.
	locations []graphcache.Link
	prep      placePrep
}

// lifePicks returns the person's canonical birth and death events (the
// product's own types), in the
// order the person's links give them. It loads the events at once, so its
// graph queries do not grow with their number.
func lifePicks(in *graphcache.InputScope, v vocab, n *graphcache.Node) (births, deaths []lifePick, err error) {
	lifeLinks, err := follow(in, n.ID, hops.EventsOfSubject)
	if err != nil {
		return nil, nil, err
	}
	eventIDs := make([][]byte, 0, len(lifeLinks))
	for _, l := range lifeLinks {
		eventIDs = append(eventIDs, l.Neighbor)
	}
	if err := in.Nodes(eventIDs); err != nil {
		return nil, nil, err
	}
	for _, l := range lifeLinks {
		ev, err := in.Node(l.Neighbor)
		if err != nil {
			return nil, nil, err
		}
		if ev == nil {
			continue
		}
		// A provisional-only event is not the person's birth or death.
		if !ev.Canonical(v.typeID[vocabkey.Event]) {
			continue
		}
		typeID, kept, _ := keptTerm(ev, v.prop(vocabkey.PropertyEventType))
		key := v.finishTerm(&Term{ID: typeID, Key: kept}).ProductKey()
		if key != string(vocabkey.EventBirth) && key != string(vocabkey.EventDeath) {
			continue
		}
		item, err := lifeFrom(v, ev)
		if err != nil {
			return nil, nil, err
		}
		if key == string(vocabkey.EventBirth) {
			births = append(births, item)
		} else {
			deaths = append(deaths, item)
		}
	}
	return births, deaths, nil
}

func lifeFrom(v vocab, ev *graphcache.Node) (lifePick, error) {
	dating, dateCount, propID, err := lifeDate(v, ev)
	if err != nil {
		return lifePick{}, err
	}
	return lifePick{
		event: ev, date: dating.value, dateProp: propID, count: dateCount,
		key: dating.key.withRef(ev.Ref),
	}, nil
}

// lifeDate reads a birth or death Event's date through lifeDating: the kept
// date, else the kept start date, whichever has a place, with its place. An
// as-of never dates a birth or a death. propID is the Property read; the date
// Property when neither has a value.
func lifeDate(v vocab, ev *graphcache.Node) (dating eventDated, count int, propID []byte, err error) {
	propID = v.prop(string(eventLead))
	date, count, err := keptDateAt(ev, propID)
	if err != nil {
		return eventDated{}, 0, propID, err
	}
	start := v.prop(string(eventPeriod.Start))
	startDate, startCount, err := keptDateAt(ev, start)
	if err != nil {
		return eventDated{}, 0, propID, err
	}
	dating = lifeDating(date, startDate)
	if dating.value != nil && dating.isStart {
		return dating, startCount, start, nil
	}
	return dating, count, propID, nil
}

// lifeFacts composes a birth or a death from the person's events of that kind:
// the earliest event's date and places, and the owners behind them. Every
// event's places are voted at its own date, and the places the events are
// located at are returned for the caller to record the closure of.
//
// Owners are one date owner per event, then for each event every location link
// once: the links to the places it shows first (in place order, then link
// order), then every other link in link order, each with what the vote did to
// it. All up to maxLifeOwners in all, in date order.
func lifeFacts(in *graphcache.InputScope, v vocab, picks []lifePick) (LifeFacts, [][]byte, error) {
	if len(picks) == 0 {
		return LifeFacts{}, nil, nil
	}
	sorted := append([]lifePick(nil), picks...)
	sortByDateKey(sorted, func(p lifePick) dateKey { return p.key })
	lead := sorted[0]
	facts := LifeFacts{EventCount: len(picks), Date: lead.date, DateCount: lead.count}
	ev := canonicalentities.FromNode(lead.event)
	facts.Event = &ev
	placeProp := v.prop(hops.PlacesOfEvent.To())
	var seeds [][]byte
	dated := map[string]bool{}
	listed := map[string]bool{}
	owned := 0
	for i, pick := range sorted {
		locations := pick.locations
		seeds = append(seeds, neighborsOf(locations)...)
		vote, err := finishVote(in, v, pick.prep)
		if err != nil {
			return LifeFacts{}, nil, err
		}
		if i == 0 {
			facts.Places = vote.places
		}
		if !dated[string(pick.event.ID)] && owned < maxLifeOwners {
			dated[string(pick.event.ID)] = true
			owned++
			facts.Owners.Dates = append(facts.Owners.Dates, FieldOwner{ID: pick.event.ID, PropertyID: pick.dateProp})
		}
		// A link is listed under the first group that names it: its place's
		// group among the shown places, else the rest.
		for _, p := range vote.places {
			for _, l := range locations {
				if bytes.Equal(l.Neighbor, p.Entity.ID) {
					owned = listOwner(&facts.Owners, vote, l, placeProp, listed, owned)
				}
			}
		}
		for _, l := range locations {
			owned = listOwner(&facts.Owners, vote, l, placeProp, listed, owned)
		}
	}
	return facts, seeds, nil
}

// listOwner files the link as a place owner when it has a verdict, is not
// listed yet and there is room, and returns the owner count.
func listOwner(owners *LifeOwners, vote placeVote, l graphcache.Link, placeProp []byte, listed map[string]bool, owned int) int {
	owner, ok := vote.links[string(l.Association)]
	if !ok || owned >= maxLifeOwners || listed[string(l.Association)] {
		return owned
	}
	listed[string(l.Association)] = true
	owner.PropertyID = placeProp
	owners.Places = append(owners.Places, owner)
	return owned + 1
}

// maxLifeOwners is the most owners (date and place together) one life row keeps;
// the rest are dropped, in date order and then link order.
// decided: user, 2026-11-08 (Spike 16 rule "Crafted fan-out is capped, not engineered"): a real life row has one to three events with one to three places each
const maxLifeOwners = 64

// maxEventPlaces is the most places one event names to the page; the rest are
// not read.
// decided: user, 2026-11-08 (Spike 16 rule "Crafted fan-out is capped, not engineered"): a real event names one to three places
const maxEventPlaces = 20

// eventOrganizations is the hop from an event to the organizations that take
// part in it.
var eventOrganizations = hops.EventsOfOrganization.Reverse()

// eventLocations follows an event's locations through in and keeps the first
// maxLifeOwners links, in link order, and of those every link whose place is
// among the first maxEventPlaces distinct places (by Link.Neighbor, whether or
// not that place's node loads later). It is the one read of an event's places:
// the place graph, the vote and the life owners all agree on it.
func eventLocations(in *graphcache.InputScope, eventID []byte) ([]graphcache.Link, error) {
	links, err := follow(in, eventID, hops.PlacesOfEvent)
	if err != nil {
		return nil, err
	}
	if len(links) > maxLifeOwners {
		links = links[:maxLifeOwners]
	}
	places := map[string]bool{}
	kept := links[:0:0]
	for _, l := range links {
		if !places[string(l.Neighbor)] {
			if len(places) >= maxEventPlaces {
				continue
			}
			places[string(l.Neighbor)] = true
		}
		kept = append(kept, l)
	}
	return kept, nil
}

func neighborsOf(links []graphcache.Link) [][]byte {
	out := make([][]byte, len(links))
	for i, l := range links {
		out[i] = l.Neighbor
	}
	return out
}

func composeEvents(g *graphcache.Graph, v vocab, nodes []*graphcache.Node, store bool, rec *inputBudget) ([]EventSummary, map[string][]graphcache.InputKey, error) {
	need := needed[EventSummary](g, nodes, store)
	var neighborIDs, placeIDs [][]byte
	scopes := map[string]*graphcache.InputScope{}
	locationsOf := map[string][]graphcache.Link{}
	collect := g.NoInputs()
	for _, n := range need {
		scopes[string(n.ID)] = rec.scope(g, n.ID)
		subjects, err := follow(collect, n.ID, hops.SubjectsOfEvent)
		if err != nil {
			return nil, nil, err
		}
		for _, l := range subjects {
			neighborIDs = append(neighborIDs, l.Neighbor)
		}
		orgs, err := follow(collect, n.ID, eventOrganizations)
		if err != nil {
			return nil, nil, err
		}
		for _, l := range orgs {
			neighborIDs = append(neighborIDs, l.Neighbor)
		}
		locations, err := eventLocations(scopes[string(n.ID)], n.ID)
		if err != nil {
			return nil, nil, err
		}
		locationsOf[string(n.ID)] = locations
		placeIDs = append(placeIDs, neighborsOf(locations)...)
	}
	if err := g.Nodes(neighborIDs); err != nil {
		return nil, nil, err
	}
	pg, err := buildPlaceGraph(g, v, placeIDs)
	if err != nil {
		return nil, nil, err
	}
	leads, err := leadPictures(g, need)
	if err != nil {
		return nil, nil, err
	}
	// Fold each event's places at its date; the associations of the events
	// whose places conflict load in one call.
	datings := map[string]valuecompare.Dating{}
	preps := map[string]placePrep{}
	var assocs [][]byte
	for _, n := range need {
		dating, err := eventDating(n, v)
		if err != nil {
			return nil, nil, err
		}
		prep := prepareVote(pg, eventFoldDate(dating), locationsOf[string(n.ID)])
		datings[string(n.ID)], preps[string(n.ID)] = dating, prep
		assocs = append(assocs, prep.assocs...)
	}
	if err := g.Nodes(assocs); err != nil {
		return nil, nil, err
	}
	fresh := map[string]EventSummary{}
	inputs := map[string][]graphcache.InputKey{}
	for _, n := range need {
		in := scopes[string(n.ID)]
		locations := locationsOf[string(n.ID)]
		h, err := oneEvent(in, v, n, datings[string(n.ID)], preps[string(n.ID)])
		if err != nil {
			return nil, nil, err
		}
		rec.addClosure(in, pg, neighborsOf(locations))
		rec.keep(inputs, n.ID, in)
		h.PictureImageFileID = leads[string(n.ID)]
		fresh[string(n.ID)] = h
		if store {
			g.SetDisplay(n.ID, h)
		}
	}
	return displayed(g, nodes, fresh, func(h EventSummary) EventSummary { return finishEvent(v, h) }), inputs, nil
}

// eventDating is the dating of an Event from its kept dates.
func eventDating(n *graphcache.Node, v vocab) (valuecompare.Dating, error) {
	date, _, err := keptDateAt(n, v.prop(string(eventLead)))
	if err != nil {
		return valuecompare.Dating{}, err
	}
	start, _, err := keptDateAt(n, v.prop(string(eventPeriod.Start)))
	if err != nil {
		return valuecompare.Dating{}, err
	}
	end, _, err := keptDateAt(n, v.prop(string(eventPeriod.End)))
	if err != nil {
		return valuecompare.Dating{}, err
	}
	return valuecompare.DatingOf(date, start, end, keptDates(n, v.prop(string(eventPeriod.Samples)))), nil
}

// HandleDating is the dating of any handle that binds EventPeriod()'s four
// Properties (date, start_date, end_date and as_of): an Event, or a
// membership. It is eventDating, read off a node a caller holds.
func HandleDating(c *database.Catalog, n *graphcache.Node) (valuecompare.Dating, error) {
	v, err := vocabulary(c.Graph())
	if err != nil {
		return valuecompare.Dating{}, err
	}
	return eventDating(n, v)
}

// oneEvent composes an Event's row. dating is eventDating's and prep the first
// half of its place vote, made at that dating's fold date.
func oneEvent(in *graphcache.InputScope, v vocab, n *graphcache.Node, dating valuecompare.Dating, prep placePrep) (EventSummary, error) {
	h := EventSummary{Entity: canonicalentities.FromNode(n)}
	h.EventName, h.EventNameCount = keptText(n, v.prop("event_name"))
	h.Type = keptTermFacts(n, v.prop(vocabkey.PropertyEventType))
	h.Dating = dating
	h.DatingProperties = datingProperties(h.Dating.Kind)
	vote, err := finishVote(in, v, prep)
	if err != nil {
		return EventSummary{}, err
	}
	h.Places = vote.places
	seen := map[string]bool{}
	subjectLinks, err := follow(in, n.ID, hops.SubjectsOfEvent)
	if err != nil {
		return EventSummary{}, err
	}
	for _, l := range subjectLinks {
		if seen[string(l.Neighbor)] {
			continue
		}
		seen[string(l.Neighbor)] = true
		person, err := in.Node(l.Neighbor)
		if err != nil {
			return EventSummary{}, err
		}
		if person == nil {
			continue
		}
		name, count, err := keptName(person, v.prop(vocabkey.PropertyName))
		if err != nil {
			return EventSummary{}, err
		}
		h.Subjects = append(h.Subjects, EventSubject{
			Entity: canonicalentities.FromNode(person), Name: name, NameValueCount: count,
		})
	}
	participantLinks, err := follow(in, n.ID, hops.ParticipantsOfEvent)
	if err != nil {
		return EventSummary{}, err
	}
	h.Participants = append(h.Participants, rolesByNeighbor(participantLinks, v.term)...)
	orgLinks, err := follow(in, n.ID, eventOrganizations)
	if err != nil {
		return EventSummary{}, err
	}
	seen = map[string]bool{}
	for _, l := range orgLinks {
		if seen[string(l.Neighbor)] {
			continue
		}
		seen[string(l.Neighbor)] = true
		org, err := in.Node(l.Neighbor)
		if err != nil {
			return EventSummary{}, err
		}
		if org == nil {
			continue
		}
		h.Organizations = append(h.Organizations, EventOrganization{
			Entity: canonicalentities.FromNode(org),
			Names:  keptTexts(org, v.prop(vocabkey.PropertyOrganizationName)),
		})
	}
	return h, nil
}

func finishEvent(v vocab, h EventSummary) EventSummary {
	h.Type = v.finishFacts(h.Type, vocabkey.PropertyEventType)
	h.Title = eventTitle(h)
	return h
}

type dateKey struct {
	// at is the date's place in date order (valuecompare.DateKeyOf).
	at  valuecompare.DateKey
	ok  bool
	ref string
}

// dateKeyOf is v's place in date order, with ref breaking ties.
func dateKeyOf(v *datevalue.Value, ref string) dateKey {
	p, ok := datePlace(v)
	return dateKey{at: p.at, ok: ok, ref: strings.ToLower(ref)}
}

// withRef is k with ref as its tie-break.
func (k dateKey) withRef(ref string) dateKey {
	k.ref = strings.ToLower(ref)
	return k
}

func sortEvents(rows []EventSummary) {
	sortByKey(rows, eventListKey)
}

// listKey is k as a ListKey: undated last; else the date's order integer with
// its sign flipped so it compares bytewise, then the ref.
func (k dateKey) listKey() ListKey {
	if !k.ok {
		return ListKey{Last: true, Ref: k.ref}
	}
	primary := binary.BigEndian.AppendUint64(nil, uint64(k.at.Int64())^(1<<63))
	return ListKey{Primary: primary, Ref: k.ref}
}

// eventListKey is an Event row's place in the Events list.
func eventListKey(h EventSummary) ListKey {
	return eventKeyOf(h).listKey()
}

// AgeRange is the whole years of age a person had on a day: Lo to Hi, equal
// when the dates leave no doubt. A side the dates leave open (a BEF or AFT
// birth or event) is flagged and its bound is 0: only the other side is known.
type AgeRange struct {
	Lo, Hi         int
	OpenLo, OpenHi bool
}

// TimelineSpan is where a date sits on a line of years: From to To, with the
// side the date leaves open flagged. A date open on one side (BEF, AFT, a range
// with one year) spans its known end, so it can be drawn there.
type TimelineSpan struct {
	From, To  float64
	OpenStart bool
	OpenEnd   bool
}

// placedDate is where a date sits: its place in date order, its span and the
// two ends they come from.
type placedDate struct {
	at          valuecompare.DateKey
	span        TimelineSpan
	first, last valuecompare.DateEnd
	// value is the date placed, for a caller that reads it another way.
	value *datevalue.Value
}

// datePlace is where a date sits: valuecompare.DateKeyOf's key and ends, and
// the span drawn from them. ok is false when v is nil or DateKeyOf is not ok.
func datePlace(v *datevalue.Value) (placedDate, bool) {
	if v == nil {
		return placedDate{}, false
	}
	at, first, last, ok := valuecompare.DateKeyOf(*v)
	if !ok {
		return placedDate{}, false
	}
	p := placedDate{at: at, first: first, last: last, value: v}
	switch at.Side {
	case -1:
		p.span = TimelineSpan{From: last.From, To: last.To, OpenStart: true}
	case 1:
		p.span = TimelineSpan{From: first.From, To: first.To, OpenEnd: true}
	default:
		p.span = TimelineSpan{From: first.From, To: last.To}
	}
	return p, true
}

// eventDated is the date a birth or a death is placed by, with its place.
type eventDated struct {
	value *datevalue.Value
	// isStart is true when value is the start date.
	isStart bool
	// key is value's order key with no ref; key.ok is false when value has no
	// place.
	key dateKey
}

// lifeDating chooses the date a birth or a death is placed by: date when it has
// a place, else start when it has one, else date if present, else start. It
// places each date once. An as-of is not read: it never dates a birth or a
// death.
func lifeDating(date, start *datevalue.Value) eventDated {
	if p, ok := datePlace(date); ok {
		return eventDated{value: date, key: dateKey{at: p.at, ok: true}}
	}
	if p, ok := datePlace(start); ok {
		return eventDated{value: start, isStart: true, key: dateKey{at: p.at, ok: true}}
	}
	if date != nil {
		return eventDated{value: date}
	}
	return eventDated{value: start, isStart: start != nil}
}

// placedDating is where an event's dating sits: its place in date order, its
// span on a line of years, and the two ends the span and the age come from.
type placedDating struct {
	key         dateKey
	span        TimelineSpan
	first, last valuecompare.DateEnd
}

// placedSides places d's two sides: Low's and High's, a side with no date, or
// no place, borrowing the other's. ok is false when neither has a place.
func placedSides(d valuecompare.Dating) (low, high placedDate, ok bool) {
	low, lowOK := datePlace(d.Low)
	high, highOK := datePlace(d.High)
	if !lowOK && !highOK {
		return placedDate{}, placedDate{}, false
	}
	if !lowOK {
		low = high
	}
	if !highOK {
		high = low
	}
	return low, high, true
}

// placeDating places d: the order key is Low's (High's when Low has no place),
// the span runs from Low's From to High's To with a side open when d is open on
// it or the date there is, and first and last are Low's first end and High's
// last end. A side with no date, or no place, borrows the other's.
func placeDating(d valuecompare.Dating) placedDating {
	low, high, ok := placedSides(d)
	if !ok {
		return placedDating{}
	}
	key := low.at
	return placedDating{
		key: dateKey{at: key, ok: true},
		span: TimelineSpan{
			From: low.span.From, To: high.span.To,
			OpenStart: d.OpenLow || low.span.OpenStart,
			OpenEnd:   d.OpenHigh || high.span.OpenEnd,
		},
		first: low.first, last: high.last,
	}
}

func eventKeyOf(h EventSummary) dateKey {
	return placeDating(h.Dating).key.withRef(h.Entity.Ref)
}

// birthKeyOf is a person's place in birth order: the birth date when there is
// one, else the ref alone.
func birthKeyOf(h PersonSummary) dateKey {
	return dateKeyOf(h.Birth.Date, h.Entity.Ref)
}

func composePlaces(g *graphcache.Graph, v vocab, nodes []*graphcache.Node, store bool, rec *inputBudget) ([]PlaceSummary, map[string][]graphcache.InputKey, error) {
	need := needed[PlaceSummary](g, nodes, store)
	leads, err := leadPictures(g, need)
	if err != nil {
		return nil, nil, err
	}
	fresh := map[string]PlaceSummary{}
	for _, n := range need {
		h, err := placeShell(n, v)
		if err != nil {
			return nil, nil, err
		}
		h.PictureImageFileID = leads[string(n.ID)]
		fresh[string(n.ID)] = h
		if store {
			g.SetDisplay(n.ID, h)
		}
	}
	return finishPlaces(g, v, rec, displayed(g, nodes, fresh, func(h PlaceSummary) PlaceSummary { return h }))
}

func placeShell(n *graphcache.Node, v vocab) (PlaceSummary, error) {
	h := PlaceSummary{Entity: canonicalentities.FromNode(n), Names: keptTexts(n, v.prop(vocabkey.PropertyToponym))}
	var err error
	if h.StartDate, _, err = keptDateAt(n, v.prop(vocabkey.PropertyStartDate)); err != nil {
		return PlaceSummary{}, err
	}
	if h.EndDate, _, err = keptDateAt(n, v.prop(vocabkey.PropertyEndDate)); err != nil {
		return PlaceSummary{}, err
	}
	return h, nil
}

func finishPlaces(g *graphcache.Graph, v vocab, rec *inputBudget, summaries []PlaceSummary) ([]PlaceSummary, map[string][]graphcache.InputKey, error) {
	if len(summaries) == 0 {
		return nil, nil, nil
	}
	ids := make([][]byte, len(summaries))
	for i := range summaries {
		ids[i] = summaries[i].Entity.ID
	}
	pg, err := buildPlaceGraph(g, v, ids)
	if err != nil {
		return nil, nil, err
	}
	today := TodayDate()
	inputs := make(map[string][]graphcache.InputKey, len(summaries))
	for i := range summaries {
		id := summaries[i].Entity.ID
		at := chainQueryDate(summaries[i], today)
		summaries[i].Parents, summaries[i].ParentsAreCandidates = pg.ParentChain(id, &at)
		in := rec.scope(g, id)
		rec.addClosure(in, pg, [][]byte{id})
		rec.keep(inputs, id, in)
	}
	return summaries, inputs, nil
}

func buildPlaceGraph(g *graphcache.Graph, v vocab, seeds [][]byte) (*placeGraph, error) {
	PlaceGraphsBuilt.Add(1)
	pg := newPlaceGraph()
	seeds = database.UniqueBlobIDs(seeds)
	if len(seeds) == 0 {
		return pg, nil
	}
	frontier := append([][]byte(nil), seeds...)
	seen := map[string]bool{}
	for _, id := range seeds {
		seen[string(id)] = true
	}
	for round := 0; round < summaryChainDepth && len(frontier) > 0; round++ {
		entries, err := placeEntries.of(g, v, frontier)
		if err != nil {
			return nil, err
		}
		var next [][]byte
		for _, id := range frontier {
			e, ok := entries[string(id)]
			if !ok {
				continue
			}
			pg.places[string(id)] = e
			for _, l := range e.partFrom {
				if !seen[string(l.to)] {
					seen[string(l.to)] = true
					next = append(next, l.to)
				}
			}
		}
		frontier = next
	}
	return pg, nil
}

// placeStep reads the entry of id and of each place it links to, which is what
// the place page and the parts and succession questions need.
func placeStep(c *database.Catalog, id []byte) (*placeGraph, error) {
	pg := newPlaceGraph()
	if c == nil || c.Graph() == nil || len(id) != 16 {
		return pg, nil
	}
	g := c.Graph()
	v, err := vocabulary(g)
	if err != nil {
		return nil, err
	}
	pages, err := placePages.of(g, v, [][]byte{id})
	if err != nil {
		return nil, err
	}
	successions, err := placeSuccessions.of(g, v, [][]byte{id})
	if err != nil {
		return nil, err
	}
	page, ok := pages[string(id)]
	if !ok {
		return pg, nil
	}
	succession := successions[string(id)]
	pg.pages[string(id)] = page
	pg.successions[string(id)] = succession
	neighbors := [][]byte{id}
	for _, links := range [][]placeLink{page.partTo, succession.succFrom, succession.succTo} {
		for _, l := range links {
			neighbors = append(neighbors, l.from, l.to)
		}
	}
	own, err := placeEntries.of(g, v, [][]byte{id})
	if err != nil {
		return nil, err
	}
	for _, l := range own[string(id)].partFrom {
		neighbors = append(neighbors, l.to)
	}
	entries, err := placeEntries.of(g, v, neighbors)
	if err != nil {
		return nil, err
	}
	for k, e := range entries {
		pg.places[k] = e
	}
	return pg, nil
}

func assocDatesOf(v vocab, n *graphcache.Node) (assocDates, error) {
	start, _, err := keptDateAt(n, v.prop(vocabkey.PropertyStartDate))
	if err != nil {
		return assocDates{}, err
	}
	end, _, err := keptDateAt(n, v.prop(vocabkey.PropertyEndDate))
	if err != nil {
		return assocDates{}, err
	}
	return assocDates{start: start, end: end}, nil
}
