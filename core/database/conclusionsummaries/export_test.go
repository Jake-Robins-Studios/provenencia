package conclusionsummaries

import (
	"github.com/Jake-Robins-Studios/provenencia/core/conclusiontitle"
	"github.com/Jake-Robins-Studios/provenencia/core/database"
	"github.com/Jake-Robins-Studios/provenencia/core/database/graphcache"
	"github.com/Jake-Robins-Studios/provenencia/core/database/nameformats"
	"github.com/Jake-Robins-Studios/provenencia/core/datevalue"
	"github.com/Jake-Robins-Studios/provenencia/core/vocabkey"
)

func countList(c *database.Catalog, list func(*database.Catalog) error) (int, error) {
	n := 0
	c.Graph().SetQueryCounterForTest(func() { n++ })
	defer c.Graph().SetQueryCounterForTest(nil)
	err := list(c)
	return n, err
}

// ListQueryCount lists the kind's rows and reports how many graph queries it took.
func ListQueryCount(c *database.Catalog, kind string) (int, error) {
	return countList(c, func(c *database.Catalog) error {
		_, err := List(c, kind, nil)
		return err
	})
}

// PlacesByIDs returns the summaries of the given unmerged Places in list order.
func PlacesByIDs(c *database.Catalog, ids [][]byte) ([]PlaceSummary, error) {
	return typedRows[PlaceSummary](readByIDs(c, vocabkey.Place, ids))
}

// SortPersons, SortPlaces and SortEvents apply the list orders to rows;
// PlaceListKey and EventListKey are the keys they sort by.
var (
	PlaceListKey = placeListKey
	EventListKey = eventListKey
)

// SortPersons applies the Persons list order to rows under the name profile.
func SortPersons(rows []PersonSummary, profile nameformats.Profile) {
	conclusiontitle.SortByKey(rows, func(h PersonSummary) ListKey { return personListKey(h, profile) })
}

// SortPlaces applies the Places list order to rows.
func SortPlaces(rows []PlaceSummary) { conclusiontitle.SortByKey(rows, placeListKey) }

// SortEvents applies the Events list order to rows.
func SortEvents(rows []EventSummary) { conclusiontitle.SortByKey(rows, eventListKey) }

// DateListKey is a date's list key: a nil date is undated.
func DateListKey(v *datevalue.Value, ref string) ListKey { return dateKeyOf(v, ref).listKey() }

// SetInputKeyCapForTest lowers the per-call input key cap and returns the
// function that restores it.
func SetInputKeyCapForTest(n int) (restore func()) {
	old := inputKeyCap
	inputKeyCap = n
	return func() { inputKeyCap = old }
}

// HeldPlaceEntryForTest reports whether g holds an entry for the place.
func HeldPlaceEntryForTest(g *graphcache.Graph, id []byte) bool {
	_, ok := placeEntries.k.Peek(g, id)
	return ok
}

// PlaceEntryForTest returns whether the chain entry for the place is held and
// found, and the keys it is dropped by (the keys a summary row records for it).
func PlaceEntryForTest(g *graphcache.Graph, id []byte) (held, found bool, inputs []graphcache.InputKey) {
	e, ok := placeEntries.k.Peek(g, id)
	return ok, e.found, placeInputs(id, entryHops)
}

// PlacePageForTest returns whether the page entry for the place is held and the
// keys it is dropped by.
func PlacePageForTest(g *graphcache.Graph, id []byte) (held bool, inputs []graphcache.InputKey) {
	_, ok := placePages.k.Peek(g, id)
	return ok, placeInputs(id, pageHops)
}

// SetPlaceEntryCapForTest lowers the place entries g holds to n.
func SetPlaceEntryCapForTest(g *graphcache.Graph, n int) { placeEntries.k.SetCapForTest(g, n) }

// CorruptPlaceEntryForTest replaces the held entry's names so it no longer
// matches a fresh load.
func CorruptPlaceEntryForTest(g *graphcache.Graph, id []byte) {
	e, ok := placeEntries.k.Peek(g, id)
	if !ok {
		return
	}
	e.shell.Names = []string{"corrupt"}
	placeEntries.k.Set(g, id, e)
}

// FillPlaceEntriesForTest holds the entries of ids on g, as a chain read does.
func FillPlaceEntriesForTest(g *graphcache.Graph, ids ...[]byte) error {
	v, err := vocabulary(g)
	if err != nil {
		return err
	}
	_, err = placeEntries.of(g, v, ids)
	return err
}

// FillPlacePagesForTest holds the pages of ids on g, as the place page does.
func FillPlacePagesForTest(g *graphcache.Graph, ids ...[]byte) error {
	v, err := vocabulary(g)
	if err != nil {
		return err
	}
	_, err = placePages.of(g, v, ids)
	return err
}

// PlaceSuccessionForTest returns whether the succession entry for the place is
// held and the keys it is dropped by.
func PlaceSuccessionForTest(g *graphcache.Graph, id []byte) (held bool, inputs []graphcache.InputKey) {
	_, ok := placeSuccessions.k.Peek(g, id)
	return ok, placeInputs(id, succHops)
}

// FillPlaceSuccessionsForTest holds the succession entries of ids on g, as a
// succession read does.
func FillPlaceSuccessionsForTest(g *graphcache.Graph, ids ...[]byte) error {
	v, err := vocabulary(g)
	if err != nil {
		return err
	}
	_, err = placeSuccessions.of(g, v, ids)
	return err
}

// LabelMap is the label map a graph holds, as its fields.
type LabelMap struct {
	PropID                        map[string][]byte
	PropLabel, TermLabel, TermOrg map[string]string
	TypeID                        map[string][]byte
}

// LabelMapForTest loads the label map g holds, as a summary read does.
func LabelMapForTest(g *graphcache.Graph) (LabelMap, error) {
	v, err := vocabulary(g)
	if err != nil {
		return LabelMap{}, err
	}
	return LabelMap{v.propID, v.propLabel, v.termLabel, v.termOrigin, v.typeID}, nil
}

// CorruptLabelsForTest stores a label map on g with one term label changed.
func CorruptLabelsForTest(g *graphcache.Graph) error {
	v, err := loadVocab(g)
	if err != nil {
		return err
	}
	for id := range v.termLabel {
		v.termLabel[id] = "Changed"
		break
	}
	g.SetLabels(v)
	return nil
}
