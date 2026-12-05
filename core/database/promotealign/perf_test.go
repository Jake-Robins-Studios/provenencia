package promotealign_test

import (
	"encoding/binary"
	"fmt"
	"math/rand/v2"
	"reflect"
	"runtime"
	"strings"
	"testing"
	"time"

	"github.com/Jake-Robins-Studios/provenencia/core/catalogsession"
	"github.com/Jake-Robins-Studios/provenencia/core/catalogsession/catalogsessiontest"
	"github.com/Jake-Robins-Studios/provenencia/core/database"
	"github.com/Jake-Robins-Studios/provenencia/core/database/artifacts"
	"github.com/Jake-Robins-Studios/provenencia/core/database/artifacts/artifactstest"
	"github.com/Jake-Robins-Studios/provenencia/core/database/canonicalentities"
	"github.com/Jake-Robins-Studios/provenencia/core/database/canonicalentities/canonicalentitiestest"
	"github.com/Jake-Robins-Studios/provenencia/core/database/conclusionsummaries"
	"github.com/Jake-Robins-Studios/provenencia/core/database/conclusionsummaries/conclusionsummariestest"
	"github.com/Jake-Robins-Studios/provenencia/core/database/databasetest"
	"github.com/Jake-Robins-Studios/provenencia/core/database/effects"
	"github.com/Jake-Robins-Studios/provenencia/core/database/graphcache"
	"github.com/Jake-Robins-Studios/provenencia/core/database/graphcache/graphcachetest"
	"github.com/Jake-Robins-Studios/provenencia/core/database/namealiases"
	"github.com/Jake-Robins-Studios/provenencia/core/database/nameformats"
	"github.com/Jake-Robins-Studios/provenencia/core/database/observations"
	"github.com/Jake-Robins-Studios/provenencia/core/database/promotealign"
	"github.com/Jake-Robins-Studios/provenencia/core/database/rowchange"
	"github.com/Jake-Robins-Studios/provenencia/core/database/searchindex"
	"github.com/Jake-Robins-Studios/provenencia/core/database/sources"
	"github.com/Jake-Robins-Studios/provenencia/core/database/subjects"
	"github.com/Jake-Robins-Studios/provenencia/core/datevalue/datevaluetest"
	"github.com/Jake-Robins-Studios/provenencia/core/graphalign"
	"github.com/Jake-Robins-Studios/provenencia/core/vocabkey"
	"github.com/Jake-Robins-Studios/provenencia/core/writes"
)

// The budgets of S11-21 D-1. They assume go test runs packages in parallel on
// four cores, as scripts/check-pr.sh and CI do. The warm figure was raised from
// 250 ms by the user on 2026-10-26 when the fixture gained the 12-generation
// tree and matching read kinship links (S11-39), then from 350 ms to 375 ms by
// the user on 2026-11-05, when the CI runner measured 350.57 ms (S14-32) and
// S14-20 had measured 360 ms as a best of five. The after-commit figure was
// raised from 1.5 s by the user on 2026-11-01: the CI runner measured 1.6–2.05 s
// where a Mac measures 0.6 s (S13-02, S13-03). The warm figure was raised again
// from 375 ms to 500 ms by the user on 2026-11-13, when the CI runner measured
// 383 ms (S16-13; 1.25 times that is 479 ms), and again from 500 ms to 950 ms
// by the user on 2026-11-13, because S16-16 composes each walked person's
// kinship at every call instead of reading a stored answer (see
// docs/ideas/promote-ranking.md#memoise-a-persons-composed-kinship): the CI
// figure 383 ms times the worst ratio seen (1.96) times 1.25 headroom. Lowered to
// 150 ms by S16-22 (2026-11-15), when Promote stopped walking the component: 25 ms
// measured at 4,000 persons on a 4-core Xeon; 150 ms keeps six times headroom and
// fails the walk (170 ms on the same machine). Warm history: 250, 350, 375, 500,
// 950, 150 ms. A proposal that creeps toward 150 ms is a real slowdown to
// investigate, not a reason to raise it.
const (
	budgetWarmOnOpen  = 2500 * time.Millisecond
	budgetCold        = 2500 * time.Millisecond
	budgetWarm        = 150 * time.Millisecond
	budgetAfterCommit = 2500 * time.Millisecond
	// budgetOnePlaceCold and budgetOnePlaceWarm: a proposal whose Source files
	// its births at one place of 2,000 events (S18-41), 391 ms cold and 304 ms
	// warm, worst of three alone. The ceilings leave about 2.5 times that for the
	// full suite's load.
	//
	// decided: 1 s cold and 750 ms warm (user, 2026-12-05, S18-41). The warm
	// figure is over budgetWarm because the proposal reads the place's 2,000
	// events; S18-42 brings it under budgetWarm.
	budgetOnePlaceCold = 1 * time.Second
	budgetOnePlaceWarm = 750 * time.Millisecond
	// budgetJoinOntoCity: joining a second "City" toponym onto the city moves no
	// shown value, so only the city's document is reprojected, not its 2,000
	// events and their people. B-10 measured 6.06 s before S14-21.
	budgetJoinOntoCity = 1 * time.Second
	// budgetLocateAtCity: filing a location between a new event and the city
	// moves no row of the city's other 2,000 events, so none is reprojected.
	// S14-33 measured 3.2 s before it walked from the event alone.
	//
	// decided: raised from 500 ms to 1 s at a place of 2,000 events (user,
	// 2026-12-05, S18-41): the filled input index makes a location at the city
	// reach the city's events, 635 ms worst of three alone. S18-40Q brings it
	// back under 500 ms.
	budgetLocateAtCity = 1 * time.Second
	// budgetUnpromoteAtCity and budgetDeleteLocationAtCity: unpromoting a
	// located event, and deleting the Subject of one event's location, touch
	// the same rows as filing one location at the city: one event, one
	// association, and the city reported but not reprojected (S14-42).
	//
	// decided: raised from 500 ms to 900 ms and 750 ms at a place of 2,000
	// events (user, 2026-12-05, S18-41), as budgetLocateAtCity is: 586 ms and
	// 472 ms worst of three alone. S18-40Q brings them back under 500 ms.
	budgetUnpromoteAtCity      = 900 * time.Millisecond
	budgetDeleteLocationAtCity = 750 * time.Millisecond
	// budgetSetLabelAtCity: a research label edit reprojects every row that reads
	// the handle (S18-27 F-0), so at a place of 2,000 events it reaches them and
	// their people, 1,282 ms worst of three alone.
	//
	// decided: a guard at a busy place, where labels are rare (user,
	// 2026-12-05, S18-41); a label goes on a niche place, which
	// budgetSetLabelAtNichePlace holds to 500 ms.
	budgetSetLabelAtCity = 2 * time.Second
	// budgetSetLabelAtNichePlace: the same edit at a place of 30 located events,
	// where a researcher puts a label (a family farm); the old 500 ms ceiling
	// (user, 2026-12-05, S18-41, D-14).
	budgetSetLabelAtNichePlace = 500 * time.Millisecond
	// budgetPromoteIntoCountry, budgetPromoteNewNameIntoCountry,
	// budgetPromoteUnderCountry and budgetObservationOnCountry: at 16,000
	// persons, where the country holds 78% of the located events (S18-41 D-17),
	// promoting a new card named as the country is into it, promoting a card
	// with a name new to the country into it, promoting a town filed part_of
	// it, and adding a toponym observation to a card already promoted into it.
	// Measured alone, worst of three: 66 ms touching 1 row; 15.6 s touching
	// 40,282 rows; 728 ms touching 2,525 rows; 17.2 s touching 40,285 rows. A
	// name new to the country re-reads every row under it. The ceilings are 2.5
	// times those, rounded up to 100 ms. They are not targets: promoting into
	// the country is the frequent write (user, 2026-12-05), and what to do
	// about a write at the top of the tree is the user's call from these
	// figures.
	budgetPromoteIntoCountry        = 200 * time.Millisecond
	budgetPromoteNewNameIntoCountry = 38900 * time.Millisecond
	budgetPromoteUnderCountry       = 1900 * time.Millisecond
	budgetObservationOnCountry      = 43100 * time.Millisecond
	// budgetSecondPartOfAtCity: a second record's part_of from the city joins
	// the association already filed, which moves no row, so the city's 2,000
	// events are not reprojected. S14-33 measured 2.75 s before the walk
	// followed only the associations that moved.
	budgetSecondPartOfAtCity = 500 * time.Millisecond
	// budgetClearPortraitAtCity: the city has no portrait, so the clear is a
	// no-op that commits nothing. The budget holds the write's one-shot graph
	// loading the city's node, with its 2,000 location links (S16-11).
	budgetClearPortraitAtCity = 500 * time.Millisecond
	// budgetComposeAll: composing every person and every event row once, warm.
	// S14-40 measured 220 ms before the rows recorded their inputs; 600 ms
	// allows the recording plus a slow runner (CI measured 507–517 ms on
	// S15-33, about 180 ms locally) and fails a per-row place graph, which
	// costs four times as much. The CI runner measured 679 ms on S16-13; 1.25
	// times that is 849 ms, raised to 900 ms by the user on 2026-11-13, which
	// still fails a per-row place graph at about four times the cost. History:
	// 600 ms to 900 ms. This budget has now been raised for the CI runner: a
	// compose that creeps toward it again is a real slowdown to investigate,
	// not a reason to raise it again.
	budgetComposeAll = 900 * time.Millisecond
	// decided: S16-20 D-12. A commit patches the match index by re-profiling
	// its roots and the people at root events: an event with 500 participants
	// is 501 profiles, and a father of 2,000 births is one profile reading 2,000
	// life events. Profiles cost about 7 us each, so these are a few
	// milliseconds; the ceiling catches only a quadratic slip.
	ceilingEditEventOf500   = 250 * time.Millisecond
	ceilingEditFatherOf2000 = 250 * time.Millisecond
	// decided: S16-32 D-8. A commit that moves a key scans every held Subject's
	// lookup keys once. The tested shape is 63 graphs of 100 Subjects and one of
	// 10,000, 7 keys each: about 5 ms at the planning machine's rate (64 graphs
	// of 10,000 would be about 200 ms). The ceiling catches a slip to a scan per
	// moved key.
	ceilingForgetCandidates = 100 * time.Millisecond
)

// largeFixture is a realistic large catalog (realisticShape) and the Sources the
// budgets run on.
type largeFixture struct {
	*fixture
	// a is Source A: 100 primary Subjects, none located.
	a sources.Source
	// onePlace is the Source whose 30 births are all located at one place, the
	// city (a project of 4,000 persons holds about 600 more events there).
	onePlace sources.Source
	// pageArt is the artifact the one-place Source's births are cited on.
	pageArt artifacts.Artifact
	other   sources.Source
	otherA  artifacts.Artifact
	// city is the city's handle id and citySubject the Subject it was made from.
	city        []byte
	citySubject subjects.Subject
	// country is the handle id of the project's top place, nil when the shape
	// has no place besides the city.
	country []byte
	// names is the fixture's name stream, after the catalog's names.
	names *zipfNames
	// surname is the last word of person 0's name, which household 0 is named
	// for (catalogShape.Organizations).
	surname string
}

// locatedBirths files n births on the one-place Source, each promoted and
// located at place, and returns the events and the locations.
func (lf *largeFixture) locatedBirths(place subjects.Subject, n int) (events, locations []subjects.Subject) {
	for i := 0; i < n; i++ {
		e := lf.Birth(lf.onePlace, lf.pageArt)
		lf.promote(e)
		events = append(events, e)
		locations = append(locations, lf.Locate(lf.onePlace, lf.pageArt, e, place))
	}
	return events, locations
}

func newLargeFixture(t testing.TB, persons int) *largeFixture {
	return newLargeFixtureWith(t, persons, largeOptions{})
}

// largeOptions are what newLargeFixtureWith adds to newLargeFixture's catalog.
type largeOptions struct {
	// AsOfShare is the share of the catalog's deaths and of Source A's
	// deaths whose date is written on the as_of Property instead of date. Each is
	// chosen from a stream of its own, so at 0 the fixture is newLargeFixture's.
	AsOfShare float64
	// HouseholdMembers is how many Memberships household 0 holds
	// (catalogShape.HouseholdMembers).
	HouseholdMembers int
	// Shape edits the catalog's shape; nil changes nothing.
	Shape func(catalogShape) catalogShape
}

// projectPersons is the persons of a timing project asked to hold n: n, or 500
// in verify mode, where every commit compares each loaded cache with the
// catalog, so a commit costs the loaded handles and no budget is checked
// (S18-41 D-5).
func projectPersons(n int) int {
	if graphcache.VerifyMode() {
		return 500
	}
	return n
}

// newLargeFixtureWith is newLargeFixture with the options.
func newLargeFixtureWith(t testing.TB, persons int, o largeOptions) *largeFixture {
	t.Helper()
	persons = projectPersons(persons)
	f := newFixture(t)
	must(t, nameformats.Install(f.c))
	must(t, namealiases.Install(f.c))
	must(t, catalogsession.WarmOnOpen(f.c))

	placeSrc, placeArt := f.NewSource("Births at one place")
	city := f.Place(placeSrc, placeArt, "City")
	cityID := f.promote(city).Entity.ID

	r := rand.New(rand.NewPCG(1, 2))
	names := newZipfNames(r)

	filed := make([]string, 20)
	for n := 1; n <= 20; n++ {
		filed[n-1] = names.next()
		src, art := f.NewSource("Census " + letters(n))
		f.filedBirth(src, art, filed[n-1], 1850+n, nil, nil)
	}

	shape := realisticShape(r, func(int) string { return names.next() }, filed[0], persons)
	shape.AsOfShare = o.AsOfShare
	shape.HouseholdMembers = o.HouseholdMembers
	if o.Shape != nil {
		shape = o.Shape(shape)
	}
	var surname string
	name := shape.Name
	shape.Name = func(i int) string {
		full := name(i)
		if i == 0 {
			surname = full[strings.LastIndex(full, " ")+1:]
		}
		return full
	}
	country := bulkCanon(t, f.c, cityID, shape)

	// Source A: 40 persons, 40 births and 20 deaths, none located.
	asOf := rand.New(rand.NewPCG(3, 4))
	filedOn := func(name string, birthYear, deathYear int) {
		p := f.Person(f.source, f.artifact, name)
		b := f.EventOn(f.source, f.artifact, "birth", fixtureDate(r, birthYear))
		f.Participation(f.source, f.artifact, p, b, "subject")
		if deathYear != 0 {
			when := fixtureDate(r, deathYear)
			var d subjects.Subject
			if asOf.Float64() < o.AsOfShare && when != nil {
				d = f.Bare(f.source, "event")
				f.Cite(f.artifact, d,
					observations.Input{PropertyID: f.Prop("event_type").ID, ValueTermID: f.Term("event_type", "death").ID},
					observations.Input{PropertyID: f.Prop("as_of").ID, Date: when})
			} else {
				d = f.EventOn(f.source, f.artifact, "death", when)
			}
			f.Participation(f.source, f.artifact, p, d, "subject")
		}
	}
	for n := 1; n <= 20; n++ {
		filedOn(filed[n-1], 1850+n, 1900+n)
	}
	for i := 0; i < 20; i++ {
		filedOn(names.next(), 1800+r.IntN(100), 0)
	}

	// The one-place Source: 30 births at the city, on an artifact of its own.
	pageArt, err := artifactstest.Create(f.c, userID, artifacts.CreateInput{SourceID: placeSrc.ID, Label: "Page"})
	must(t, err)
	for i := 0; i < 30; i++ {
		p := f.Person(placeSrc, pageArt, names.next())
		b := f.EventOn(placeSrc, pageArt, "birth", fixtureDate(r, 1800+r.IntN(100)))
		f.Participation(placeSrc, pageArt, p, b, "subject")
		f.Locate(placeSrc, pageArt, b, city)
	}

	otherSrc, otherArt := f.NewSource("Other")
	return &largeFixture{fixture: f, a: f.source, onePlace: placeSrc, pageArt: pageArt, other: otherSrc, otherA: otherArt, city: cityID, citySubject: city, country: country, names: names, surname: surname}
}

// warmProposal is how long a warm proposal of Source A takes: the figure
// TestLargeSourceBudgets gates and BenchmarkLargeSourcePropose reports.
func (lf *largeFixture) warmProposal() time.Duration {
	g := lf.Graph(lf.a)
	return databasetest.Warm(func() { lf.propose(g, nil) })
}

// proposalAfterCommit is how long a proposal of Source A takes right after a
// handle commit (a Person added to the other Source). n counts the people
// added, so a name is never repeated across calls.
func (lf *largeFixture) proposalAfterCommit(n *int) time.Duration {
	g := lf.Graph(lf.a)
	commit := func() {
		*n++
		lf.promote(lf.Person(lf.other, lf.otherA, "Added "+letters(*n)+" Person"))
	}
	return databasetest.Collected(3, commit, func() { lf.propose(g, nil) })
}

// sameGraphBudget times a proposal of Source A right after save, a save to
// Source A's own graph, and the proposal right after that one, when the memo is
// warm again. The two are taken in pairs, five times, and each is the fastest of
// its five: load on a busy runner then lands on both sides of the ratio at the
// same moments, as it would not if the warm figure were taken before any save and
// the after-save figure later.
func (lf *largeFixture) sameGraphBudget(save func()) (warm, after time.Duration) {
	g := lf.Graph(lf.a)
	propose := func() { lf.propose(g, nil) }
	propose()
	warm, after = time.Duration(1<<62), time.Duration(1<<62)
	for i := 0; i < 5; i++ {
		save()
		runtime.GC()
		after = min(after, databasetest.Since(propose))
		runtime.GC()
		warm = min(warm, databasetest.Since(propose))
	}
	return warm, after
}

// promoteSave is a save to Source A's own graph that promotes a Subject added to
// it (its name no other Subject shares, so no other Subject re-ranks). n counts
// the people added, so a name is never repeated across calls.
func (lf *largeFixture) promoteSave(n *int) func() {
	g := lf.Graph(lf.a)
	return func() {
		*n++
		s := lf.Person(lf.a, lf.artifact, "Lone "+letters(*n)+" Person")
		lf.propose(g, nil)
		lf.promote(s)
	}
}

// addSave is a save to Source A's own graph that adds a Subject after the graph
// was proposed.
func (lf *largeFixture) addSave(n *int) func() {
	g := lf.Graph(lf.a)
	return func() {
		*n++
		lf.propose(g, nil)
		lf.Person(lf.a, lf.artifact, "Lone "+letters(*n)+" Added")
	}
}

// TestSameGraphBudgets holds a proposal right after a save to the proposed
// graph itself to 1.75 times a warm one at 4,000 and 16,000 persons (S18-22
// AC-1.5, AC-1.6): the memo keeps each Subject's ranking, so only a Subject that
// is new or changed ranks again.
func TestSameGraphBudgets(t *testing.T) {
	for _, persons := range []int{4000, 16000} {
		t.Run(fmt.Sprintf("persons=%d", persons), func(t *testing.T) {
			lf := newLargeFixture(t, persons)
			n := 0
			warm, after := lf.sameGraphBudget(lf.promoteSave(&n))
			databasetest.WithinBudget(t, "proposal after a promote on its graph, against 1.75 times a warm one", after, warm*7/4)
			warm, after = lf.sameGraphBudget(lf.addSave(&n))
			databasetest.WithinBudget(t, "proposal after a Subject added to its graph, against 1.75 times a warm one", after, warm*7/4)
		})
	}
}

// TestHouseholdBudgets holds a census graph of a household to the budgets in a
// catalog of about 230 named households (4,000 persons), whose word "household"
// every one of them shares, and again when the household it meets holds 500 Memberships, the
// map's largest organization (S17-07 D-2, D-6): TieCap and TopK bound the
// candidates kept (every household handle is compared).
func TestHouseholdBudgets(t *testing.T) {
	for _, c := range []struct {
		name string
		opts largeOptions
	}{
		{"the project's households", largeOptions{}},
		{"a household of 500 members, the map's Scale", largeOptions{HouseholdMembers: 500}},
	} {
		t.Run(c.name, func(t *testing.T) {
			lf := newLargeFixtureWith(t, 4000, c.opts)
			f := lf.fixture
			household := lf.surname + " household"

			src, art := f.NewSource("Census 1901")
			var members []subjects.Subject
			for range 6 {
				given := strings.Fields(lf.names.next())[0]
				members = append(members, f.Person(src, art, given+" "+lf.surname))
			}
			org := f.Organization(src, art, "", household, "household")
			for _, m := range members {
				f.Membership(src, art, m, org, "member")
			}
			residence := f.DatedOn(src, art, "residence", 1901, 0, 0)
			f.OrganizationParticipation(src, art, org, residence)
			graph := f.Graph(src)
			propose := func() graphalign.Proposal { return f.propose(graph, nil) }

			t.Run("cold", func(t *testing.T) {
				d := catalogsessiontest.Cold(t, f.c, 2, func() { propose() })
				databasetest.WithinBudget(t, "cold household proposal", d, budgetCold)
			})
			t.Run("warm", func(t *testing.T) {
				propose()
				d := databasetest.Fastest(3, func() time.Duration { return databasetest.Since(func() { propose() }) })
				databasetest.WithinBudget(t, "warm household proposal", d, budgetWarm)
				t.Logf("household proposal: warm %v (budget %v)", d, budgetWarm)
			})
			t.Run("the household meets the catalog's", func(t *testing.T) {
				row := rowFor(propose(), org.ID)
				if row.Target != graphalign.TargetHandle && len(row.Alternatives) == 0 {
					t.Fatalf("household row %+v has no target and no alternative", row)
				}
			})
		})
	}
}

// TestLargeSourceBudgets holds Promote to the times of S11-21 D-1 on a catalog
// of 4,000 persons and 6,200 events (the city holds 600), so a change that
// makes it slow fails here instead of in a dogfood session. Subtests share one
// fixture and run in order.
func TestLargeSourceBudgets(t *testing.T) {
	lf := newLargeFixture(t, 4000)
	f := lf.fixture
	aGraph := f.Graph(lf.a)
	propose := func() graphalign.Proposal { return f.propose(aGraph, nil) }
	t.Run("fixture", func(t *testing.T) {
		p := propose()
		var handles, strong int
		for _, r := range p.Rows {
			if r.Target == graphalign.TargetHandle {
				handles++
			}
			if r.Assessment == graphalign.AssessStrong {
				strong++
			}
		}
		t.Logf("rows %d, handle rows %d, strong rows %d", len(p.Rows), handles, strong)
		if len(p.Rows) != 100 || handles < 40 {
			t.Fatalf("Source A has %d rows, %d with a handle; want 100 and at least 40", len(p.Rows), handles)
		}
	})

	// The fixture is a catalog the app could have written: every loaded cache
	// agrees with it, and it files non-subject roles (S16-19 CON-5).
	t.Run("fixture verifies", func(t *testing.T) {
		g := f.c.Graph()
		for _, kind := range vocabkey.PrimaryKinds() {
			_, err := g.Kind(graphcachetest.SubjectTypeID(t, f.c, kind))
			must(t, err)
		}
		if err := g.Verify(); err != nil {
			t.Fatal(err)
		}
		db, err := f.c.DB()
		must(t, err)
		for _, role := range []string{"witness", "informant"} {
			var n int
			must(t, db.QueryRow(`SELECT COUNT(*) FROM observations o
				JOIN property_terms t ON t.id = o.value_term_id
				JOIN properties p ON p.id = o.property_id
				WHERE p.key = 'role' AND p.origin = 'provenencia' AND t.key = ?`, role).Scan(&n))
			t.Logf("%s participations: %d", role, n)
			if n == 0 {
				t.Errorf("the fixture files no %s participation", role)
			}
		}
	})

	// What the open spinner covers: the alias index, name format, shortlist
	// kinds and name index.
	t.Run("warm at open", func(t *testing.T) {
		d := databasetest.Fastest(2, func() time.Duration {
			f.c.Graph().Drop()
			return databasetest.Since(func() { must(t, catalogsession.WarmOnOpen(f.c)) })
		})
		databasetest.WithinBudget(t, "warm at open", d, budgetWarmOnOpen)
	})

	// The first proposal after an open.
	t.Run("cold", func(t *testing.T) {
		d := catalogsessiontest.Cold(t, f.c, 2, func() { propose() })
		databasetest.WithinBudget(t, "cold proposal", d, budgetCold)
	})

	// A warm proposal reads the links of the handles Align asks for (S16-22),
	// about 18 MB of short-lived allocations.
	t.Run("warm", func(t *testing.T) {
		databasetest.WithinBudget(t, "warm proposal", lf.warmProposal(), budgetWarm)
	})

	t.Run("memo matches a fresh run", func(t *testing.T) {
		propose()
		warm := propose()
		f.c.Graph().Drop()
		if fresh := propose(); !reflect.DeepEqual(warm, fresh) {
			t.Fatal("the warm proposal differs from a proposal on a dropped graph")
		}
	})

	t.Run("after a handle commit", func(t *testing.T) {
		n := 0
		warm := lf.warmProposal()
		after := lf.proposalAfterCommit(&n)
		databasetest.WithinBudget(t, "proposal after a handle commit", after, budgetAfterCommit)
		// decided: bar 10 (deployment-plan.md), moved to S16-32 by the user on 2026-11-13;
		// 1.5 → 1.75 for the Blacksmith CI runners (user, 2026-11-20)
		databasetest.WithinBudget(t, "proposal after a handle commit, against 1.75 times a warm one", after, warm*7/4)
	})

	t.Run("at 16,000 persons", func(t *testing.T) {
		warm4 := lf.warmProposal()
		big := newLargeFixture(t, 16000)
		warm := big.warmProposal()
		n := 0
		after := big.proposalAfterCommit(&n)
		t.Logf("warm proposal at 16,000 persons %v (4,000: %v), after a handle commit %v", warm, warm4, after)
		databasetest.WithinBudget(t, "warm proposal at 16,000 persons", warm, budgetWarm)
		// decided: 2 → 2.5 times the 4,000 figure (user, 2026-12-05): the full package
		// run read 2.32 times, the test alone 1.42 times; the 16,000 figure drifts with
		// what ran before it.
		databasetest.WithinBudget(t, "warm proposal at 16,000 persons, against 2.5 times the one at 4,000", warm, 5*warm4/2)
		databasetest.WithinBudget(t, "proposal after a handle commit at 16,000 persons, against 1.75 times a warm one", after, warm*7/4)

		// Writes at the top of the tree: a write under the country can reach
		// most of the project (S18-41 D-17).
		countrySubject := big.Place(big.other, big.otherA, "Country")
		big.join(countrySubject, big.country)
		t.Run("promote a card into the country", func(t *testing.T) {
			var set effects.Set
			d := databasetest.Fastest(3, func() time.Duration {
				card := big.Place(big.other, big.otherA, "Country")
				return databasetest.Since(func() { set = promoteInto(t, big.c, card, big.country) })
			})
			t.Logf("promote a card into the country: %v, %d rows touched", d, len(touchedIDs(set)))
			databasetest.WithinBudget(t, "promote a card into the country", d, budgetPromoteIntoCountry)
		})
		t.Run("promote a card with a new name into the country", func(t *testing.T) {
			var set effects.Set
			n := 0
			d := databasetest.Fastest(3, func() time.Duration {
				n++
				card := big.Place(big.other, big.otherA, "Old Country "+letters(n))
				return databasetest.Since(func() { set = promoteInto(t, big.c, card, big.country) })
			})
			t.Logf("promote a card with a new name into the country: %v, %d rows touched", d, len(touchedIDs(set)))
			databasetest.WithinBudget(t, "promote a card with a new name into the country", d, budgetPromoteNewNameIntoCountry)
		})
		t.Run("promote a town under the country", func(t *testing.T) {
			var set effects.Set
			n := 0
			d := databasetest.Fastest(3, func() time.Duration {
				n++
				town := big.Place(big.other, big.otherA, "Town "+letters(n))
				big.PlaceRel(big.other, big.otherA, town, countrySubject, "part_of")
				return databasetest.Since(func() { set = promoteSubject(t, big.c, town) })
			})
			t.Logf("promote a town under the country: %v, %d rows touched", d, len(touchedIDs(set)))
			databasetest.WithinBudget(t, "promote a town under the country", d, budgetPromoteUnderCountry)
		})
		t.Run("add an observation to a card promoted into the country", func(t *testing.T) {
			var set effects.Set
			n := 0
			d := databasetest.Fastest(3, func() time.Duration {
				n++
				return databasetest.Since(func() { set = citeToponym(t, big.c, big.otherA, countrySubject, "Country "+letters(n)) })
			})
			t.Logf("add an observation to a card promoted into the country: %v, %d rows touched", d, len(touchedIDs(set)))
			databasetest.WithinBudget(t, "add an observation to a card promoted into the country", d, budgetObservationOnCountry)
		})
	})

	t.Run("the view reads the Source's neighbourhood", func(t *testing.T) {
		links, err := promotealign.ViewLinksForTest(f.c, aGraph)
		must(t, err)
		t.Logf("the view read the links of %d handles", len(links))
		if len(links) >= 1500 {
			t.Fatalf("the view read the links of %d handles, want fewer than 1,500", len(links))
		}
		g := f.c.Graph()
		for id, ls := range links {
			for _, l := range ls {
				b, _, ok := l.From([]byte(id))
				if !ok {
					t.Fatalf("a link served for %x has no end there", id)
				}
				if _, held := promotealign.HandleForTest(g, b); !held {
					t.Fatalf("a link served for %x ends at %x, which is no handle", id, b)
				}
				far, ok := links[string(b)]
				if !ok {
					continue
				}
				found := false
				for _, back := range far {
					if reflect.DeepEqual(back.Edge.A, l.Edge.A) && reflect.DeepEqual(back.Edge.B, l.Edge.B) &&
						back.KeyA == l.KeyA && back.KeyB == l.KeyB && reflect.DeepEqual(back.Recording, l.Recording) {
						found = true
						break
					}
				}
				if !found {
					t.Fatalf("the link %x - %x read from %x is not the link served at %x", l.A, l.B, id, b)
				}
			}
		}
	})

	t.Run("compose every summary", func(t *testing.T) {
		g := f.c.Graph()
		db, err := f.c.DB()
		must(t, err)
		w := conclusionsummariestest.Want(map[string][][]byte{
			vocabkey.Person: conclusionsummariestest.HandleIDs(t, db, vocabkey.Person),
			vocabkey.Event:  conclusionsummariestest.HandleIDs(t, db, vocabkey.Event),
		})
		_, err = conclusionsummaries.RowsForSearch(g, w)
		must(t, err)
		d := databasetest.Fastest(3, func() time.Duration {
			return databasetest.Since(func() {
				_, err := conclusionsummaries.RowsForSearch(g, w)
				must(t, err)
			})
		})
		databasetest.WithinBudget(t, "compose every person and event row", d, budgetComposeAll)
	})

	handles := func(t *testing.T, limit int) map[string][][]byte {
		db, err := f.c.DB()
		must(t, err)
		ids := map[string][][]byte{}
		for _, kind := range conclusionsummariestest.Kinds {
			all := conclusionsummariestest.HandleIDs(t, db, kind)
			if limit > 0 && len(all) > limit {
				all = all[:limit]
			}
			ids[kind] = all
		}
		return ids
	}

	t.Run("inputs match isolated composition", func(t *testing.T) {
		db, err := f.c.DB()
		must(t, err)
		stats := conclusionsummariestest.CheckMatchIsolated(t, db, handles(t, 0))
		for _, kind := range conclusionsummariestest.Kinds {
			s := stats[kind]
			t.Logf("%s: %d rows, %d keys, median %d, max %d", kind, s.Rows, s.Keys, s.Median(), s.Max)
		}
		// The cap on keys one call records (conclusionsummaries
		// maxInputKeysPerCall) is set from the largest 500-row call here.
		t.Logf("largest keys in one 500-row call, by kind: %v", conclusionsummariestest.LargestBatch(t, db, handles(t, 0), 500))
	})

	t.Run("search inputs and reindex", func(t *testing.T) {
		db, err := f.c.DB()
		must(t, err)
		count := func() int {
			var n int
			must(t, db.QueryRow(`SELECT COUNT(*) FROM catalog_search_inputs`).Scan(&n))
			return n
		}
		before := count()
		t.Logf("catalog_search_inputs rows before the reindex: %d", before)
		if before == 0 {
			t.Fatal("the fixture's search inputs are empty")
		}
		var ids [][]byte
		for _, kind := range conclusionsummariestest.Kinds {
			ids = append(ids, handles(t, 0)[kind]...)
		}
		d := databasetest.Since(func() { must(t, searchindex.ReprojectHandles(db, ids)) })
		t.Logf("reindex of %d handles: %v", len(ids), d)
		if after := count(); after != before {
			t.Errorf("catalog_search_inputs rows after the reindex: %d, before %d", after, before)
		}
		t.Logf("catalog_search_inputs rows after the reindex: %d", count())
	})

	t.Run("set a research label on a niche place", func(t *testing.T) {
		farm := f.Place(lf.onePlace, lf.pageArt, "Farm")
		farmID := f.promote(farm).Entity.ID
		lf.locatedBirths(farm, 30)
		n := 0
		d := databasetest.Fastest(3, func() time.Duration {
			n++
			return databasetest.Since(func() {
				canonicalentitiestest.SetLabel(t, f.c, userID, farmID, "Farm "+letters(n))
			})
		})
		t.Logf("set a research label on a niche place of 30 located events: %v", d)
		databasetest.WithinBudget(t, "set a research label on a niche place", d, budgetSetLabelAtNichePlace)
	})
}

// busyPlaceEvents is the persons of the busy-place project, one birth at the
// City each: the City at the map's Scale holds about 2,090 events (S18-41 D-6).
const busyPlaceEvents = 2000

// busyPlace is the edit of a realistic shape that leaves only the City: every
// event a birth, filed at the City, with no pedigree, other place or
// organization.
func busyPlace(s catalogShape) catalogShape {
	s.Generations, s.Places, s.Organizations = 0, 0, 0
	s.DeathShare, s.LocatedShare = 0, 1
	return s
}

// TestBusyPlaceBudgets holds what a write or a proposal costs at one busy place
// to its ceilings, on a project that holds only that place at the map's Scale
// (busyPlaceEvents events), so a change that makes cost at a place grow with its
// events fails here. Subtests share one fixture and run in order.
func TestBusyPlaceBudgets(t *testing.T) {
	lf := newLargeFixtureWith(t, busyPlaceEvents, largeOptions{Shape: busyPlace})
	f := lf.fixture
	onePlaceGraph := f.Graph(lf.onePlace)
	proposeOnePlace := func() { f.propose(onePlaceGraph, nil) }

	t.Run("births at one place cold", func(t *testing.T) {
		d := catalogsessiontest.Cold(t, f.c, 2, proposeOnePlace)
		databasetest.WithinBudget(t, "cold proposal on the one-place Source", d, budgetOnePlaceCold)
	})

	t.Run("births at one place warm", func(t *testing.T) {
		proposeOnePlace()
		d := databasetest.Fastest(3, func() time.Duration { return databasetest.Since(proposeOnePlace) })
		databasetest.WithinBudget(t, "warm proposal on the one-place Source", d, budgetOnePlaceWarm)
	})

	t.Run("join a place onto the city", func(t *testing.T) {
		var joining []subjects.Subject
		for i := 0; i < 3; i++ {
			joining = append(joining, f.Place(lf.other, lf.otherA, "City"))
		}
		i := 0
		d := databasetest.Fastest(3, func() time.Duration {
			s := joining[i]
			i++
			return databasetest.Since(func() { f.join(s, lf.city) })
		})
		databasetest.WithinBudget(t, "join a place onto the city", d, budgetJoinOntoCity)
	})

	t.Run("locate an event at the city", func(t *testing.T) {
		var events []subjects.Subject
		for i := 0; i < 3; i++ {
			e := f.Birth(lf.onePlace, lf.pageArt)
			f.promote(e)
			events = append(events, e)
		}
		i := 0
		d := databasetest.Fastest(3, func() time.Duration {
			e := events[i]
			i++
			return databasetest.Since(func() { f.Locate(lf.onePlace, lf.pageArt, e, lf.citySubject) })
		})
		databasetest.WithinBudget(t, "file one location at the city", d, budgetLocateAtCity)
	})
	t.Run("unpromote an event at the city", func(t *testing.T) {
		events, _ := lf.locatedBirths(lf.citySubject, 3)
		i := 0
		d := databasetest.Fastest(3, func() time.Duration {
			e := events[i]
			i++
			return databasetest.Since(func() {
				f.unpromote(t, e)
			})
		})
		t.Logf("unpromote one located event at the city: %v", d)
		databasetest.WithinBudget(t, "unpromote one event at the city", d, budgetUnpromoteAtCity)
	})

	t.Run("delete a location at the city", func(t *testing.T) {
		_, locations := lf.locatedBirths(lf.citySubject, 3)
		i := 0
		d := databasetest.Fastest(3, func() time.Duration {
			loc := locations[i]
			i++
			return databasetest.Since(func() {
				_, err := writes.RunChanges(f.c, writes.Op{Action: "delete_subject", UserID: userID}, func(tx *database.Tx) ([]rowchange.Change, error) {
					return subjects.Delete(tx, userID, loc.ID)
				})
				must(t, err)
			})
		})
		t.Logf("delete one location at the city: %v", d)
		databasetest.WithinBudget(t, "delete one location at the city", d, budgetDeleteLocationAtCity)
	})

	t.Run("second part_of from the city", func(t *testing.T) {
		region := f.Place(lf.other, lf.otherA, "Region")
		regionID := f.promote(region).Entity.ID
		// The first part_of mints the association; it moves rows and is not timed.
		first := f.Place(lf.other, lf.otherA, "City")
		f.join(first, lf.city)
		firstPartOf := databasetest.Since(func() { f.PlaceRel(lf.other, lf.otherA, first, region, "part_of") })
		t.Logf("first part_of from the city (untimed by the budget): %v", firstPartOf)
		type pair struct{ from, to subjects.Subject }
		var pairs []pair
		for i := 0; i < 3; i++ {
			from := f.Place(lf.other, lf.otherA, "City")
			f.join(from, lf.city)
			to := f.Place(lf.other, lf.otherA, "Region")
			f.join(to, regionID)
			pairs = append(pairs, pair{from, to})
		}
		i := 0
		d := databasetest.Fastest(3, func() time.Duration {
			p := pairs[i]
			i++
			return databasetest.Since(func() { f.PlaceRel(lf.other, lf.otherA, p.from, p.to, "part_of") })
		})
		databasetest.WithinBudget(t, "file a second part_of from the city", d, budgetSecondPartOfAtCity)
	})

	t.Run("clear the portrait at the city", func(t *testing.T) {
		d := databasetest.Fastest(3, func() time.Duration {
			return databasetest.Since(func() {
				_, err := writes.RunChanges(f.c, writes.Op{Action: "set_preferred_likeness", UserID: userID}, func(tx *database.Tx) ([]rowchange.Change, error) {
					return canonicalentities.SetPreferredLikeness(tx, userID, lf.city, nil)
				})
				must(t, err)
			})
		})
		databasetest.WithinBudget(t, "clear the portrait at the city", d, budgetClearPortraitAtCity)
	})

	t.Run("set a research label on the city", func(t *testing.T) {
		n := 0
		d := databasetest.Fastest(3, func() time.Duration {
			n++
			return databasetest.Since(func() {
				canonicalentitiestest.SetLabel(t, f.c, userID, lf.city, "City "+letters(n))
			})
		})
		t.Logf("set a research label on the city: %v", d)
		databasetest.WithinBudget(t, "set a research label on the city", d, budgetSetLabelAtCity)
	})
}

// indexSurvived fails the test when a commit dropped the match index instead of
// patching it.
func indexSurvived(t *testing.T, g *graphcache.Graph) {
	t.Helper()
	if _, ok := promotealign.MatchIndex.Peek(g); !ok {
		t.Fatal("the commit dropped the match index")
	}
}

// D-12 (rule "Apply states its fan-out"): the match index's Apply re-profiles
// what a commit reaches and no more. Crafted at bar 2's sizes: an event with
// 500 participants, and a person who is the father of 2,000 births.
func TestMatchIndexApplyFanOut(t *testing.T) {
	c := graphcachetest.OpenCatalog(t)
	must(t, nameformats.Install(c))
	must(t, namealiases.Install(c))
	k := graphcachetest.NewCanon(t, c)
	var marriage, father []byte
	k.Bulk(func() {
		marriage = k.Event(vocabkey.EventMarriage)
		for i := 0; i < 500; i++ {
			k.Join(k.Person(), marriage, "witness")
		}
		father = k.Person()
		for i := 0; i < 2000; i++ {
			k.Birth(k.Person(), father, nil)
		}
	})
	k.Commit(marriage, father)
	must(t, catalogsession.WarmOnOpen(c))
	g := c.Graph()
	if _, ok := promotealign.MatchIndex.Peek(g); !ok {
		t.Fatal("setup: WarmOnOpen built no match index")
	}

	t.Run("an event with 500 participants has its date edited", func(t *testing.T) {
		year := 1850
		d := databasetest.Fastest(3, func() time.Duration {
			year++
			k.Date(marriage, "date", *datevaluetest.YMD(year, 0, 0))
			d := databasetest.Since(func() { k.Commit(marriage) })
			indexSurvived(t, g)
			return d
		})
		t.Logf("edit the date of an event with 500 participants: %v", d)
		databasetest.WithinBudget(t, "edit an event with 500 participants", d, ceilingEditEventOf500)
		must(t, g.Verify())
	})

	t.Run("a father of 2,000 births has his gender retyped", func(t *testing.T) {
		terms := []string{vocabkey.GenderWoman, vocabkey.GenderMan, vocabkey.GenderWoman}
		i := 0
		d := databasetest.Fastest(3, func() time.Duration {
			k.Retype(father, "gender", terms[i])
			i++
			d := databasetest.Since(func() { k.Commit(father) })
			indexSurvived(t, g)
			return d
		})
		t.Logf("retype the gender of a father of 2,000 births: %v", d)
		databasetest.WithinBudget(t, "retype a father of 2,000 births", d, ceilingEditFatherOf2000)
		must(t, g.Verify())
	})
}

// D-8 (rule "Apply states its fan-out"): the candidates' forget scans the held
// Subjects' lookup keys once per commit that moves a key. Crafted at bar 2's
// sizes: 63 graphs of 100 Subjects and one of 10,000, 7 keys each, and 20 moved
// keys, of which 10 meet Subjects of the large graph.
func TestCandidatesForgetFanOut(t *testing.T) {
	g := graphcachetest.OpenCatalog(t).Graph()
	promotealign.SetCandidatesCapForTest(g, 64)
	graphID := func(n int) []byte {
		id := make([]byte, 16)
		binary.BigEndian.PutUint32(id, uint32(n))
		return id
	}
	hold := func() {
		promotealign.HoldCandidatesForTest(g, graphID(0), 10000, 7)
		for n := 1; n < 64; n++ {
			promotealign.HoldCandidatesForTest(g, graphID(n), 100, 7)
		}
	}
	var moved []string
	for i := 0; i < 10; i++ {
		moved = append(moved, fmt.Sprintf("name|w:%x-%d-0", graphID(0)[:4], i), fmt.Sprintf("name|w:none-%d", i))
	}
	d := databasetest.Collected(3, hold, func() { promotealign.ForgetForTest(g, "person", moved) })
	t.Logf("forget 20 moved keys over 63 graphs of 100 Subjects and one of 10,000: %v", d)
	databasetest.WithinBudget(t, "forget candidates", d, ceilingForgetCandidates)
	large := promotealign.HeldSubjectsForTest(g, graphID(0))
	if len(large) != 9990 {
		t.Errorf("the large graph holds %d Subjects, want 9990", len(large))
	}
	for i := 0; i < 10; i++ {
		id := string(binary.BigEndian.AppendUint64(graphID(0)[:8], uint64(i)))
		if large[id] {
			t.Errorf("Subject %d of the large graph is still held", i)
		}
	}
	for n := 1; n < 64; n++ {
		if got := len(promotealign.HeldSubjectsForTest(g, graphID(n))); got != 100 {
			t.Errorf("graph %d holds %d Subjects, want 100", n, got)
		}
	}
}
