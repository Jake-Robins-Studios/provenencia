package conclusionsummaries

import (
	"github.com/Jake-Robins-Studios/provenencia/core/apperr"
	"github.com/Jake-Robins-Studios/provenencia/core/conclusiontitle"
	"github.com/Jake-Robins-Studios/provenencia/core/database"
	"github.com/Jake-Robins-Studios/provenencia/core/database/canonicalentities"
	"github.com/Jake-Robins-Studios/provenencia/core/database/effects"
	"github.com/Jake-Robins-Studios/provenencia/core/database/graphcache"
	"github.com/Jake-Robins-Studios/provenencia/core/vocabkey"
)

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
	// OwnTitleSource is the title source when only the handle's own values
	// count: its name, else its working label, else its ref. It differs from
	// TitleSource for an Event, whose title may be composed from its type,
	// people or place; only its recorded name names it (user, 2026-12-05).
	OwnTitleSource() conclusiontitle.Source
	// RowListKey is the key the row's list sorts by: ListKey, filled by List.
	RowListKey() ListKey
	isRow()
}

// kindReader is a kind's read of its summaries, and its check that a stored row
// still matches a fresh one.
type kindReader struct {
	// kind is the primary kind of the rows, from the row type's PrimaryKind.
	// TestReaderByKindIsBuilt holds it to the kind's key in readerByKind.
	kind string
	// read composes the rows of the wanted unmerged entities of the kind, in
	// list order, with the inputs each was composed from.
	read func(g *graphcache.Graph, ids [][]byte, store bool, rec *inputBudget) ([]Row, map[string][]graphcache.InputKey, error)
	// check returns an error when stored, a row of the kind, does not match a
	// fresh row for id.
	check checkFunc
	// list reads the unmerged entities of the kind among ids (every one when
	// there are none) in list order, each with its ListKey and Updated.
	list func(c *database.Catalog, ids [][]byte) ([]Row, error)
}

// kindRead composes one kind's summaries: every kind shares this signature. all
// reads every unmerged entity of the kind, else the unmerged ones among ids; the
// rows come back in list order.
type kindRead[H Row] func(g *graphcache.Graph, ids [][]byte, all, store bool, rec *inputBudget) ([]H, map[string][]graphcache.InputKey, error)

// composeKind is a kind's compose: the rows of nodes (the kind's unmerged
// entities), in no order, with the inputs each was composed from.
type composeKind[H Row] func(g *graphcache.Graph, v vocab, nodes []*graphcache.Node, store bool, rec *inputBudget) ([]H, map[string][]graphcache.InputKey, error)

// keyer gives the function that keys a kind's row for its list. It may read the
// graph once.
type keyer[H Row] func(g *graphcache.Graph) (func(H) ListKey, error)

// checkFunc is a kind's check: an error when stored, a row of the kind, does not
// match a fresh row for id.
type checkFunc func(g *graphcache.Graph, v vocab, id []byte, row Row) error

// rowPtr is a pointer to a summary row that takes its list-only fields: setList
// sets its ListKey and Updated, which the row holds in its RowHead.
type rowPtr[H any] interface {
	*H
	setList(ListKey, effects.Activity)
}

// readKind is the read of every kind: no graph reads nothing; else the kind's
// nodes (all, or the unmerged ones among ids) go through its compose, and the
// rows come back in the order its list key gives.
func readKind[H Row](compose composeKind[H], key keyer[H]) kindRead[H] {
	var zero H
	kind := zero.PrimaryKind()
	return func(g *graphcache.Graph, ids [][]byte, all, store bool, rec *inputBudget) ([]H, map[string][]graphcache.InputKey, error) {
		if g == nil {
			return nil, nil, nil
		}
		v, err := vocabulary(g)
		if err != nil {
			return nil, nil, err
		}
		nodes, err := nodesOf(g, v.typeID[kind], ids, all)
		if err != nil {
			return nil, nil, err
		}
		out, inputs, err := compose(g, v, nodes, store, rec)
		if err != nil {
			return nil, nil, err
		}
		k, err := key(g)
		if err != nil {
			return nil, nil, err
		}
		conclusiontitle.SortByKey(out, k)
		return out, inputs, nil
	}
}

// readerOf is the kindReader of a kind: its compose, the keyer of its list key,
// and the builder of its check from the kind's read. The kind comes from the row
// type; the row's setList puts its ListKey and Updated onto it.
func readerOf[H Row, P rowPtr[H]](compose composeKind[H], key keyer[H], check func(kindRead[H]) checkFunc) kindReader {
	var zero H
	read := readKind(compose, key)
	return kindReader{
		kind: zero.PrimaryKind(),
		read: func(g *graphcache.Graph, ids [][]byte, store bool, rec *inputBudget) ([]Row, map[string][]graphcache.InputKey, error) {
			out, inputs, err := read(g, ids, false, store, rec)
			return RowsOf(out), inputs, err
		},
		check: check(read),
		list:  listOf[H, P](read, key),
	}
}

// listOf is a kind's list read: the rows of all, or of the unmerged ids, with
// the list-only fields filled after composing.
func listOf[H Row, P rowPtr[H]](read kindRead[H], key keyer[H]) func(c *database.Catalog, ids [][]byte) ([]Row, error) {
	return func(c *database.Catalog, ids [][]byte) ([]Row, error) {
		rows, _, err := read(c.Graph(), ids, len(ids) == 0, true, nil)
		if err != nil || len(rows) == 0 {
			return nil, err
		}
		k, err := key(c.Graph())
		if err != nil {
			return nil, err
		}
		for i, h := range rows {
			updated, err := handleActivity(c, h.EntityID())
			if err != nil {
				return nil, err
			}
			P(&rows[i]).setList(k(h), updated)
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

// keyerOf is a keyer of a kind whose list key needs no graph read.
func keyerOf[H Row](key func(H) ListKey) keyer[H] {
	return func(*graphcache.Graph) (func(H) ListKey, error) { return key, nil }
}

// readerByKind holds the summary reader of each primary kind: one entry names
// its compose, its list key and its check. TestReaderByKindIsBuilt holds its
// keys to the kinds with a summaries layer, and to each row type's PrimaryKind.
var readerByKind = map[string]kindReader{
	vocabkey.Person:       readerOf(composePersons, personKeyer, checkFinished(finishPerson)),
	vocabkey.Event:        readerOf(composeEvents, keyerOf(eventListKey), checkFinished(finishEvent)),
	vocabkey.Place:        readerOf(composePlaces, keyerOf(placeListKey), checkPlace),
	vocabkey.Organization: readerOf(composeOrganizations, keyerOf(organizationListKey), checkFinished(finishOrganization)),
}

// RowHead is what every summary row holds and answers the same way: the entity,
// and the fields only a list read fills. A summary embeds it.
type RowHead struct {
	Entity canonicalentities.Entity
	// Updated is the handle's latest canonical_entity revision and its time.
	// Filled by List only; zero means none.
	Updated effects.Activity
	// ListKey is the key the row's list sorts by. The list reads fill it onto
	// the rows they return, after composing; the finished rows never hold it.
	ListKey ListKey
}

// EntityID is the raw id of the entity the row summarizes.
func (h RowHead) EntityID() []byte { return h.Entity.ID }

// RowListKey is the row's ListKey.
func (h RowHead) RowListKey() ListKey { return h.ListKey }

// setList sets the row's list-only fields.
func (h *RowHead) setList(key ListKey, updated effects.Activity) {
	h.ListKey, h.Updated = key, updated
}

func (RowHead) isRow() {}
