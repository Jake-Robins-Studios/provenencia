package persondetail_test

import (
	"testing"
	"time"

	"github.com/Jake-Robins-Studios/provenencia/core/catalogsession/catalogsessiontest"
	"github.com/Jake-Robins-Studios/provenencia/core/database/conclusiondetails"
	"github.com/Jake-Robins-Studios/provenencia/core/perftest"
)

// Budgets of S16-30 D-13, on a person in 80 Evidence graphs (past the 64 the
// loaded-graph store keeps): the detail read composes a record from the node's
// outcome row, the graph's Subject record and the Source record. 13.4 ms cold,
// 0.13 ms warm (2026-12-07).
const (
	budgetDetailCold = 40 * time.Millisecond
	budgetDetailWarm = 10 * time.Millisecond
)

func TestDetailPerf(t *testing.T) {
	f := newFixture(t)
	son := households(f, 80)
	read := func() conclusiondetails.Detail {
		d, err := conclusiondetails.ForEntity(f.C, son, f.C.Graph().PageInputs())
		if err != nil {
			f.T.Fatal(err)
		}
		return d
	}

	t.Run("fixture", func(t *testing.T) {
		for _, fld := range read().Fields {
			if fld.PropertyKey == "name" {
				if len(fld.Outcomes) != 80 {
					t.Fatalf("%d name outcomes, want 80", len(fld.Outcomes))
				}
				return
			}
		}
		t.Fatal("no name field")
	})

	t.Run("cold", func(t *testing.T) {
		perftest.Within(t, "cold detail read at 80 graphs", budgetDetailCold,
			perftest.Timed{Setup: catalogsessiontest.ColdStart(t, f.C), Run: func() { read() }})
	})

	t.Run("warm", func(t *testing.T) {
		perftest.Within(t, "warm detail read at 80 graphs", budgetDetailWarm, perftest.Timed{Run: func() { read() }, Warm: true})
	})
}
