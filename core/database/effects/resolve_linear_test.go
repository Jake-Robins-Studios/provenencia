package effects_test

import (
	"encoding/binary"
	"testing"

	"github.com/Jake-Robins-Studios/provenencia/core/database"
	"github.com/Jake-Robins-Studios/provenencia/core/database/effects"
	"github.com/Jake-Robins-Studios/provenencia/core/database/rowchange"
)

// TestResolveCascadeDeleteIsLinear pins that a delete of N Observations costs
// work proportional to N: four times the changes allocate about four times, not
// sixteen times. Allocations are the deterministic count of the work, so no
// clock decides it.
func TestResolveCascadeDeleteIsLinear(t *testing.T) {
	c, err := database.Create(t.TempDir(), "t.provenencia")
	if err != nil {
		t.Fatal(err)
	}
	t.Cleanup(func() { _ = c.Close() })
	db, err := c.DB()
	if err != nil {
		t.Fatal(err)
	}
	tx, err := db.Begin()
	if err != nil {
		t.Fatal(err)
	}
	defer func() { _ = tx.Rollback() }()

	deletes := func(n int) []rowchange.Change {
		out := make([]rowchange.Change, n)
		for i := range out {
			id := make([]byte, 16)
			binary.BigEndian.PutUint32(id, uint32(i+1))
			out[i] = rowchange.Deleted("observation", id, map[string]any{"value_text": "a"})
		}
		return out
	}
	allocs := func(n int) float64 {
		changes := deletes(n)
		return testing.AllocsPerRun(1, func() {
			set, err := effects.Resolve(tx, changes)
			if err != nil {
				t.Fatal(err)
			}
			if len(set.Deleted) != 1 || len(set.Deleted[0].IDs) != n {
				t.Fatalf("Deleted = %v, want %d Observation ids", set.Deleted, n)
			}
		})
	}
	small, large := allocs(500), allocs(2000)
	if ratio := large / small; ratio > 6 {
		t.Errorf("allocations for 4x the deletes = %.1fx (%.0f to %.0f), want about 4x", ratio, small, large)
	}
}
