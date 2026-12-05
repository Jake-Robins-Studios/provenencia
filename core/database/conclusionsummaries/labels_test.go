package conclusionsummaries_test

import (
	"reflect"
	"strings"
	"testing"

	"github.com/Jake-Robins-Studios/provenencia/core/database/conclusionsummaries"
	"github.com/Jake-Robins-Studios/provenencia/core/database/graphcache/graphcachetest"
	"github.com/Jake-Robins-Studios/provenencia/core/vocabkey"
)

// TestLabelsCheck: Verify compares the stored label map with the catalog's
// labels, and the map the graph's vocabulary projects equals what the label
// selects read.
func TestLabelsCheck(t *testing.T) {
	c := graphcachetest.OpenCatalog(t)
	db, err := c.DB()
	must(t, err)
	g := c.Graph()
	got, err := conclusionsummaries.LabelMapForTest(g)
	must(t, err)
	if err := g.Verify(); err != nil {
		t.Fatalf("labels just loaded: %v", err)
	}

	want := conclusionsummaries.LabelMap{
		PropID: map[string][]byte{}, PropLabel: map[string]string{},
		TermLabel: map[string]string{}, TermOrg: map[string]string{}, TypeID: map[string][]byte{},
	}
	rows, err := db.Query(`SELECT id, key, label FROM properties WHERE origin = ?`, vocabkey.OriginProvenencia)
	must(t, err)
	for rows.Next() {
		var id []byte
		var key, label string
		must(t, rows.Scan(&id, &key, &label))
		want.PropID[key], want.PropLabel[key] = id, label
	}
	must(t, rows.Close())
	rows, err = db.Query(`SELECT id, label, origin FROM property_terms`)
	must(t, err)
	for rows.Next() {
		var id []byte
		var label, origin string
		must(t, rows.Scan(&id, &label, &origin))
		want.TermLabel[string(id)], want.TermOrg[string(id)] = label, origin
	}
	must(t, rows.Close())
	rows, err = db.Query(`SELECT id, key FROM subject_types WHERE origin = ?`, vocabkey.OriginProvenencia)
	must(t, err)
	for rows.Next() {
		var id []byte
		var key string
		must(t, rows.Scan(&id, &key))
		want.TypeID[key] = id
	}
	must(t, rows.Close())
	if len(want.TermLabel) == 0 || len(want.PropLabel) == 0 {
		t.Fatal("the seeded catalog holds no vocabulary")
	}
	if !reflect.DeepEqual(got, want) {
		t.Fatal("the label map differs from the label selects")
	}

	must(t, conclusionsummaries.CorruptLabelsForTest(g))
	if err := g.Verify(); err == nil || !strings.Contains(err.Error(), "labels") {
		t.Fatalf("Verify = %v, want an error naming the labels", err)
	}
}
