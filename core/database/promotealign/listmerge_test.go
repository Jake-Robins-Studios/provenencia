package promotealign_test

import (
	"fmt"
	"reflect"
	"sort"
	"testing"
	"time"

	"github.com/Jake-Robins-Studios/provenencia/core/database"
	"github.com/Jake-Robins-Studios/provenencia/core/database/artifacts"
	"github.com/Jake-Robins-Studios/provenencia/core/database/citations"
	"github.com/Jake-Robins-Studios/provenencia/core/database/conclusionsummaries"
	"github.com/Jake-Robins-Studios/provenencia/core/database/conclusionsummaries/conclusionsummariestest"
	"github.com/Jake-Robins-Studios/provenencia/core/database/databasetest"
	"github.com/Jake-Robins-Studios/provenencia/core/database/effects"
	"github.com/Jake-Robins-Studios/provenencia/core/database/observations"
	"github.com/Jake-Robins-Studios/provenencia/core/database/promote"
	"github.com/Jake-Robins-Studios/provenencia/core/database/rowchange"
	"github.com/Jake-Robins-Studios/provenencia/core/database/subjects"
	"github.com/Jake-Robins-Studios/provenencia/core/namevalue/namevaluetest"
	"github.com/Jake-Robins-Studios/provenencia/core/propertymeta"
	"github.com/Jake-Robins-Studios/provenencia/core/vocabkey"
	"github.com/Jake-Robins-Studios/provenencia/core/writes"
)

// decided: S16-26 D-13. The filtered list reads of one write take about
// 1.3 ms at most at 4,000 persons (three kinds then; S17-09 reads a fourth).
// The ceiling is 30 ms to leave room for a loaded machine (a parallel package
// run read 23-29 ms), and it still catches a slip to a whole compose at its
// upper range (28-73 ms).
const ceilingListRowsOfWrite = 30 * time.Millisecond

// decided: S18-27 D-10 (user, 2026-12-04). W4 and W5 re-read the city's events
// (129 and 65.9 ms worst of three alone at a place of 2,000 events, S18-41): 250
// ms, where a whole compose is about 390 ms.
const ceilingListRowsAtCity = 250 * time.Millisecond

// decided: W2 re-reads the city's events too, 40.7 ms worst of three alone at a
// place of 2,000 events (S18-41), 72.9 ms in the full suite's load. 150 ms is
// above twice the loaded figure (user, 2026-12-05). S18-40Q brings it back to
// ceilingListRowsOfWrite and deletes this constant.
const ceilingListRowsAtBusyPlace = 150 * time.Millisecond

// lists is every listed kind's rows, by kind, read whole.
type lists map[string][]conclusionsummaries.Row

func readLists(t testing.TB, c *database.Catalog) lists {
	t.Helper()
	l := lists{}
	for _, kind := range conclusionsummariestest.Kinds {
		rows, err := conclusionsummaries.List(c, kind, nil)
		must(t, err)
		l[kind] = rows
	}
	return l
}

// readListsOf is the filtered reads of ids and how long they took. No ids would
// list every row, so a write that named none fails here.
func readListsOf(t testing.TB, c *database.Catalog, ids [][]byte) (lists, time.Duration) {
	t.Helper()
	if len(ids) == 0 {
		t.Fatal("a filtered read of no ids lists every row")
	}
	l := lists{}
	d := databasetest.Since(func() {
		for _, kind := range conclusionsummariestest.Kinds {
			rows, err := conclusionsummaries.List(c, kind, ids)
			must(t, err)
			l[kind] = rows
		}
	})
	return l, d
}

// rowCount is the rows of every kind.
func (l lists) rowCount() int {
	n := 0
	for _, rows := range l {
		n += len(rows)
	}
	return n
}

// mergeRows is what the app does with a re-read: drop the touched ids and the
// returned ones, then put each returned row where its key falls.
func mergeRows(rows []conclusionsummaries.Row, ids [][]byte, fresh []conclusionsummaries.Row) []conclusionsummaries.Row {
	drop := map[string]bool{}
	for _, id := range ids {
		drop[string(id)] = true
	}
	for _, r := range fresh {
		drop[string(r.EntityID())] = true
	}
	var out []conclusionsummaries.Row
	for _, r := range rows {
		if !drop[string(r.EntityID())] {
			out = append(out, r)
		}
	}
	for _, r := range fresh {
		i := sort.Search(len(out), func(i int) bool { return r.RowListKey().Less(out[i].RowListKey()) })
		out = append(out, r)
		copy(out[i+1:], out[i:])
		out[i] = r
	}
	return out
}

func (l lists) merged(ids [][]byte, fresh lists) lists {
	out := lists{}
	for kind, rows := range l {
		out[kind] = mergeRows(rows, ids, fresh[kind])
	}
	return out
}

// runWrite runs one write as the app does and returns what it reported.
func runWrite[T any](t testing.TB, c *database.Catalog, action string, fn func(tx *database.Tx) (T, []rowchange.Change, error)) effects.Set {
	t.Helper()
	_, res, err := writes.Run(c, writes.Op{Action: action, UserID: userID}, fn)
	must(t, err)
	return res.Effects
}

// listWrite is one of D-13's writes: setup commits, which are not measured,
// then the one commit whose effects name the rows to re-read.
type listWrite struct {
	name  string
	setup func()
	write func() effects.Set
	// ceiling is the filtered reads' budget.
	ceiling time.Duration
}

// listWrites are the writes of S16-26 D-13 and S17-09's W6. They run in order on
// one fixture: W3 cites on the Person W1 promoted.
func listWrites(t testing.TB, lf *largeFixture) []listWrite {
	nameProp := lf.Prop("name").ID
	promoteOf := func(s subjects.Subject) func() effects.Set {
		return func() effects.Set { return promoteSubject(t, lf.c, s) }
	}
	var person, birth, capital, household subjects.Subject
	return []listWrite{
		{"W1 promote a person",
			func() { person = lf.Person(lf.other, lf.otherA, "Zed Newperson") },
			func() effects.Set { return promoteOf(person)() }, ceilingListRowsOfWrite},
		{"W2 promote a located birth",
			func() {
				birth = lf.Birth(lf.onePlace, lf.pageArt)
				q := lf.Person(lf.onePlace, lf.pageArt, "Yan Born")
				lf.Participation(lf.onePlace, lf.pageArt, q, birth, "subject")
				lf.Locate(lf.onePlace, lf.pageArt, birth, lf.citySubject)
			},
			func() effects.Set { return promoteOf(birth)() }, ceilingListRowsAtBusyPlace},
		{"W3 cite a name on a person",
			func() {},
			func() effects.Set {
				return runWrite(t, lf.c, "create_citation_with_observations", func(tx *database.Tx) (citations.CreateResult, []rowchange.Change, error) {
					return citations.CreateWithObservations(tx, userID,
						citations.CreateInput{ArtifactID: lf.otherA.ID, GraphID: person.GraphID, LocatorJSON: locator},
						[]observations.Input{{SubjectID: person.ID, PropertyID: nameProp, Name: namevaluetest.Western("Aaron Newperson")}})
				})
			}, ceilingListRowsOfWrite},
		{"W4 promote a place under the city",
			func() {
				capital = lf.Place(lf.onePlace, lf.pageArt, "Capital")
				lf.PlaceRel(lf.onePlace, lf.pageArt, lf.citySubject, capital, "part_of")
			},
			func() effects.Set { return promoteOf(capital)() }, ceilingListRowsAtCity},
		{"W5 cite a toponym on the city",
			func() {},
			func() effects.Set {
				return citeToponym(t, lf.c, lf.pageArt, lf.citySubject, "Aardvark City")
			}, ceilingListRowsAtCity},
		{"W6 promote a household",
			func() { household = lf.Organization(lf.other, lf.otherA, "", "Aardvark household", "household") },
			func() effects.Set { return promoteOf(household)() }, ceilingListRowsOfWrite},
	}
}

// promoteSubject promotes s as the app does and returns what the write reported.
func promoteSubject(t testing.TB, c *database.Catalog, s subjects.Subject) effects.Set {
	t.Helper()
	return runWrite(t, c, "promote_subject", func(tx *database.Tx) (promote.Result, []rowchange.Change, error) {
		return promote.Save(tx, userID, promote.Input{SubjectID: s.ID})
	})
}

// promoteInto promotes s into the canonical entity entityID and returns what
// the write reported.
func promoteInto(t testing.TB, c *database.Catalog, s subjects.Subject, entityID []byte) effects.Set {
	t.Helper()
	return runWrite(t, c, "promote_subject", func(tx *database.Tx) (promote.Result, []rowchange.Change, error) {
		return promote.Save(tx, userID, promote.Input{SubjectID: s.ID, EntityID: entityID})
	})
}

// citeToponym cites the toponym text on place, on artifact art, as the app does
// and returns what the write reported.
func citeToponym(t testing.TB, c *database.Catalog, art artifacts.Artifact, place subjects.Subject, text string) effects.Set {
	t.Helper()
	vocab, err := c.Graph().Vocabulary()
	must(t, err)
	topProp := vocab.PropertyID("toponym", vocabkey.OriginProvenencia)
	return runWrite(t, c, "create_citation_with_observations", func(tx *database.Tx) (citations.CreateResult, []rowchange.Change, error) {
		return citations.CreateWithObservations(tx, userID,
			citations.CreateInput{ArtifactID: art.ID, GraphID: place.GraphID, LocatorJSON: locator},
			[]observations.Input{{SubjectID: place.ID, PropertyID: topProp, Scalar: propertymeta.TextScalar(text)}})
	})
}

// touchedIDs is the rows a write names: Handles and SummaryDeps (the app's
// touchedHandles).
func touchedIDs(set effects.Set) [][]byte {
	var ids [][]byte
	seen := map[string]bool{}
	for _, id := range append(append([][]byte(nil), set.Handles...), set.SummaryDeps...) {
		if len(id) != 0 && !seen[string(id)] {
			seen[string(id)] = true
			ids = append(ids, id)
		}
	}
	return ids
}

// TestListMergeMatchesReload holds S16-26 AC-2.1 and S17-09 AC-2.5: after each
// of six real writes on the realistic project (4,000 persons) and on the
// busy-place project (the City with 2,000 events), the lists read before it
// with the touched rows merged in equal the lists read after it, row for row and
// in order.
func TestListMergeMatchesReload(t *testing.T) {
	for _, c := range []struct {
		name string
		fix  func(t *testing.T) *largeFixture
	}{
		{"realistic", func(t *testing.T) *largeFixture { return newLargeFixture(t, 4000) }},
		{"busy place", func(t *testing.T) *largeFixture {
			return newLargeFixtureWith(t, busyPlaceEvents, largeOptions{Shape: busyPlace})
		}},
	} {
		t.Run(c.name, func(t *testing.T) {
			lf := c.fix(t)
			for _, w := range listWrites(t, lf) {
				w.setup()
				before := readLists(t, lf.c)
				set := w.write()
				ids := touchedIDs(set)
				if len(ids) == 0 {
					t.Fatalf("%s reported no handles", w.name)
				}
				fresh, took := readListsOf(t, lf.c, ids)
				if fresh.rowCount() == 0 {
					t.Errorf("%s: the filtered reads returned no row", w.name)
				}
				got := before.merged(ids, fresh)
				// A fresh read, not a cached one stale the same way as the merge.
				lf.c.Graph().Drop()
				after := readLists(t, lf.c)
				t.Logf("%s: %d ids, filtered reads %v", w.name, len(ids), took)
				for _, kind := range conclusionsummariestest.Kinds {
					if !reflect.DeepEqual(got[kind], after[kind]) {
						t.Errorf("%s: merged %s list differs from a reload (%d rows, want %d)", w.name, kind, len(got[kind]), len(after[kind]))
					}
				}
				databasetest.WithinBudget(t, w.name+": filtered list reads", took, w.ceiling)
			}
		})
	}
}

// BenchmarkListRowsOfWrite reports, at 4,000 and 16,000 persons, how long each
// whole list takes to read and how long the filtered reads of each write take
// (rows-us), so a merge can be set beside a reload. It runs its writes once
// whatever b.N.
func BenchmarkListRowsOfWrite(b *testing.B) {
	for _, persons := range []int{4000, 16000} {
		b.Run(fmt.Sprintf("persons=%d", persons), func(b *testing.B) {
			lf := newLargeFixture(b, persons)
			ms := func(f func()) float64 {
				return float64(databasetest.Fastest(3, func() time.Duration { return databasetest.Since(f) }).Microseconds()) / 1000
			}
			whole := lists{}
			b.ReportMetric(ms(func() { whole = readLists(b, lf.c) }), "all-ms")
			wholeMS := map[string]float64{}
			for _, kind := range conclusionsummariestest.Kinds {
				wholeMS[kind] = ms(func() { _, err := conclusionsummaries.List(lf.c, kind, nil); must(b, err) })
				b.ReportMetric(wholeMS[kind], kind+"-ms")
				b.Logf("%d %s rows; whole list %.1f ms", len(whole[kind]), kind, wholeMS[kind])
			}
			for i, w := range listWrites(b, lf) {
				w.setup()
				ids := touchedIDs(w.write())
				// The first read after the write, which composes the dropped rows.
				fresh, d := readListsOf(b, lf.c, ids)
				us := float64(d.Nanoseconds()) / 1000
				b.ReportMetric(us, fmt.Sprintf("w%d-rows-us", i+1))
				b.Logf("%s: %d ids, %d rows, filtered reads %.0f us (%.1f%% of the Persons list)", w.name, len(ids), fresh.rowCount(), us, us/10/wholeMS[vocabkey.Person])
			}
		})
	}
}
