package persondetail_test

import (
	"fmt"
	"testing"
	"time"

	"github.com/Jake-Robins-Studios/provenencia/core/catalogsession/catalogsessiontest"
	"github.com/Jake-Robins-Studios/provenencia/core/database/persondetail"
	"github.com/Jake-Robins-Studios/provenencia/core/perftest"
	"github.com/Jake-Robins-Studios/provenencia/core/vocabkey"
)

// TestTimelinePerf reads the Timeline of a person with 20 memberships, one
// organization holding 300 events (76 inside the person's life) and 500 members
// whose windows reach every one, and 19 holding
// 15 events each that fall before it: 42.2 ms cold, 20.9 ms warm (2026-12-07).
const (
	budgetTimelineCold = 110 * time.Millisecond
	budgetTimelineWarm = 60 * time.Millisecond
)

func TestTimelinePerf(t *testing.T) {
	w := newKinWorld(t)
	pat := w.person("Pat")
	residence := vocabkey.EventType("residence")
	var heavy []byte
	w.k.Bulk(func() {
		w.lived(pat, 1895, 1970)
		heavy = w.org("Heavy")
		w.memberOf(pat, heavy, nil)
		for i := 0; i < 300; i++ {
			w.orgEvent(heavy, fmt.Sprintf("H%d", i), residence, on(1800+i))
		}
		// Members with no life dates: their windows reach every event.
		for i := 0; i < 500; i++ {
			w.memberOf(w.person(fmt.Sprintf("M%d", i)), heavy, nil)
		}
		for o := 0; o < 19; o++ {
			org := w.org(fmt.Sprintf("Small %d", o))
			w.memberOf(pat, org, nil)
			for i := 0; i < 15; i++ {
				w.orgEvent(org, fmt.Sprintf("S%d.%d", o, i), residence, on(1880+i))
			}
		}
	})
	w.k.Commit()
	read := func() int {
		tl, _, err := persondetail.PersonEvents(w.c, pat, w.c.Graph().PageInputs())
		if err != nil {
			t.Fatal(err)
		}
		via := 0
		for _, r := range tl.Events {
			if len(r.Via) > 0 {
				via++
			}
		}
		return via
	}
	t.Run("fixture", func(t *testing.T) {
		if via := read(); via != 76 {
			t.Fatalf("%d via rows, want 76", via)
		}
	})
	t.Run("cold", func(t *testing.T) {
		perftest.Within(t, "cold timeline read at 20 memberships", budgetTimelineCold,
			perftest.Timed{Setup: catalogsessiontest.ColdStart(t, w.c), Run: func() { read() }})
	})
	t.Run("warm", func(t *testing.T) {
		perftest.Within(t, "warm timeline read at 20 memberships", budgetTimelineWarm, perftest.Timed{Run: func() { read() }, Warm: true})
	})
}
