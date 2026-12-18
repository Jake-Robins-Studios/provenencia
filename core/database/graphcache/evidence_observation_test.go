package graphcache_test

import (
	"bytes"
	"testing"

	"github.com/Jake-Robins-Studios/provenencia/core/database/graphcache"
	"github.com/Jake-Robins-Studios/provenencia/core/propertymeta"
)

// A record with a depiction decodes to slots carrying the depiction's id and
// region, not only its image File id.
func TestEvidenceObservationSlotsCarryDepiction(t *testing.T) {
	o := graphcache.EvidenceObservation{
		DepictionID:     []byte{1},
		DepictionRegion: `{"x":1}`,
		StoredSlots:     propertymeta.StoredSlots{ImageFileID: []byte{9}},
	}
	o.ImageFileID = []byte{9}
	slots, err := o.Slots()
	if err != nil {
		t.Fatal(err)
	}
	d := slots.Depiction
	if d == nil || !bytes.Equal(d.ID, []byte{1}) || d.RegionJSON != `{"x":1}` || !bytes.Equal(d.ImageFileID, []byte{9}) {
		t.Fatalf("Depiction = %+v", d)
	}
}
