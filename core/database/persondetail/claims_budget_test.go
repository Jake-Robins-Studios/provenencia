package persondetail_test

import (
	"testing"
	"time"

	"github.com/Jake-Robins-Studios/provenencia/core/catalogsession/catalogsessiontest"
	"github.com/Jake-Robins-Studios/provenencia/core/perftest"
)

// Budgets of S16-13 D-15, on a person in 80 Evidence graphs (past the 64 the
// loaded-graph store keeps): the claims read composes from cached records, so
// a cold read fills each graph's records once and a warm read is lookups. 14.2
// ms cold, 0.17 ms warm (2026-12-07).
const (
	budgetClaimsCold = 40 * time.Millisecond
	budgetClaimsWarm = 10 * time.Millisecond
)

func TestClaimsPerf(t *testing.T) {
	f := newFixture(t)
	son := households(f, 80)
	read := func() { f.claims(son) }

	t.Run("fixture", func(t *testing.T) {
		groups := f.claims(son)
		if len(groups) != 80 {
			t.Fatalf("%d groups, want 80", len(groups))
		}
		for _, g := range groups {
			if len(g.Claims) != 1 {
				t.Fatalf("group %q has %d claims, want 1", g.Source.Title, len(g.Claims))
			}
		}
	})

	t.Run("cold", func(t *testing.T) {
		perftest.Within(t, "cold claims read at 80 graphs", budgetClaimsCold,
			perftest.Timed{Setup: catalogsessiontest.ColdStart(t, f.C), Run: read})
	})

	t.Run("warm", func(t *testing.T) {
		perftest.Within(t, "warm claims read at 80 graphs", budgetClaimsWarm, perftest.Timed{Run: read, Warm: true})
	})
}
