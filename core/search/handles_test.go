package search

import (
	"context"
	"fmt"
	"sort"
	"strings"
	"testing"

	"github.com/Jake-Robins-Studios/provenencia/core/database"
	"github.com/Jake-Robins-Studios/provenencia/core/database/canonicalentities/canonicalentitiestest"
	"github.com/Jake-Robins-Studios/provenencia/core/database/conclusionsummaries"
	"github.com/Jake-Robins-Studios/provenencia/core/database/evidencelayer/evidencelayertest"
	"github.com/Jake-Robins-Studios/provenencia/core/database/observations"
	"github.com/Jake-Robins-Studios/provenencia/core/database/observations/observationstest"
	"github.com/Jake-Robins-Studios/provenencia/core/database/promote"
	"github.com/Jake-Robins-Studios/provenencia/core/database/promote/promotetest"
	"github.com/Jake-Robins-Studios/provenencia/core/database/rowchange"
	"github.com/Jake-Robins-Studios/provenencia/core/database/searchindex"
	"github.com/Jake-Robins-Studios/provenencia/core/database/subjectpositions"
	"github.com/Jake-Robins-Studios/provenencia/core/database/subjects"
	"github.com/Jake-Robins-Studios/provenencia/core/database/subjects/subjectstest"
	"github.com/Jake-Robins-Studios/provenencia/core/datevalue/datevaluetest"
	"github.com/Jake-Robins-Studios/provenencia/core/namevalue/namevaluetest"
	"github.com/Jake-Robins-Studios/provenencia/core/propertymeta"
	"github.com/Jake-Robins-Studios/provenencia/core/vocabkey/vocabkeytest"
	"github.com/Jake-Robins-Studios/provenencia/core/workspacelocation"
	"github.com/Jake-Robins-Studios/provenencia/core/writes"
)

type handleFixture struct {
	*evidencelayertest.Records
	user     []byte
	source   []byte
	artifact []byte
	graph    []byte // the Source's one Evidence graph
}

func newHandleFixture(t *testing.T) *handleFixture {
	t.Helper()
	r := evidencelayertest.New(t)
	return &handleFixture{Records: r, user: evidencelayertest.UserID, source: r.Source.ID, artifact: r.Artifact.ID, graph: r.Graph(r.Source)}
}

// subject creates a Subject of kind with the given Observations.
func (f *handleFixture) subject(kind string, in func(s subjects.Subject) []observations.Input) subjects.Subject {
	f.T.Helper()
	s := subjectstest.On(f.T, f.C, f.user, f.graph, kind, "")
	if in != nil {
		obs := in(s)
		if _, _, err := observationstest.Cite(f.C, f.user, f.graph, f.artifact, evidencelayertest.Locator, obs...); err != nil {
			f.T.Fatal(err)
		}
	}
	return s
}

func (f *handleFixture) person(forms ...string) subjects.Subject {
	return f.subject("person", func(s subjects.Subject) []observations.Input {
		var in []observations.Input
		for _, form := range forms {
			in = append(in, observations.Input{SubjectID: s.ID, PropertyID: f.Prop("name").ID, Name: namevaluetest.Western(form)})
		}
		return in
	})
}

// place creates a place Subject with one toponym Observation per form.
func (f *handleFixture) place(toponyms ...string) subjects.Subject {
	return f.subject("place", func(s subjects.Subject) []observations.Input {
		var in []observations.Input
		for _, name := range toponyms {
			in = append(in, observations.Input{SubjectID: s.ID, PropertyID: f.Prop("toponym").ID, Scalar: propertymeta.TextScalar(name)})
		}
		return in
	})
}

// organization creates an organization Subject with one organization_name
// Observation per name.
func (f *handleFixture) organization(names ...string) subjects.Subject {
	return f.subject("organization", func(s subjects.Subject) []observations.Input {
		var in []observations.Input
		for _, name := range names {
			in = append(in, observations.Input{SubjectID: s.ID, PropertyID: f.Prop("organization_name").ID, Scalar: propertymeta.TextScalar(name)})
		}
		return in
	})
}

func (f *handleFixture) promote(s subjects.Subject, onto []byte) promote.Result {
	f.T.Helper()
	return promotetest.Save(f.T, f.C, f.user, promote.Input{SubjectID: s.ID, EntityID: onto})
}

func (f *handleFixture) search(text string, kinds ...string) []Hit {
	f.T.Helper()
	hits, err := DefaultEngine().Search(context.Background(), f.C, Query{Text: text, Kinds: kinds})
	if err != nil {
		f.T.Fatal(err)
	}
	return hits
}

func refsOf(hits []Hit) string {
	var out []string
	for _, h := range hits {
		out = append(out, h.Kind+":"+h.Ref)
	}
	sort.Strings(out)
	return fmt.Sprint(out)
}

func TestHandleSearch(t *testing.T) {
	f := newHandleFixture(t)
	james := f.promote(f.person("James Robins", "Kenneth Robins"), nil)
	f.promote(f.person("Mary Smith"), nil)

	t.Run("the omnibar default includes handles", func(t *testing.T) {
		hits := f.search("Robins")
		if refsOf(hits) != fmt.Sprint([]string{"person:" + james.Entity.Ref}) {
			t.Fatalf("got %s", refsOf(hits))
		}
	})

	t.Run("by rank-1 name, with location and member count", func(t *testing.T) {
		hits := f.search("James Robins", KindPerson)
		if len(hits) != 1 || hits[0].Ref != james.Entity.Ref || hits[0].Title != "James Kenneth Robins" {
			t.Fatalf("got %+v", hits)
		}
		loc := hits[0].Location
		if loc.Section != workspacelocation.Persons || loc.EntityID != uuidString(james.Entity.ID) || loc.Ref != james.Entity.Ref {
			t.Fatalf("location %+v", loc)
		}
		if hits[0].MemberCount != 1 {
			t.Fatalf("members %d", hits[0].MemberCount)
		}
	})

	t.Run("by another name cluster", func(t *testing.T) {
		if hits := f.search("Kenneth", KindPerson); refsOf(hits) != fmt.Sprint([]string{"person:" + james.Entity.Ref}) {
			t.Fatalf("got %s", refsOf(hits))
		}
	})

	t.Run("by ref", func(t *testing.T) {
		hits := f.search(james.Entity.Ref, KindPerson)
		if len(hits) == 0 || hits[0].Ref != james.Entity.Ref || hits[0].MatchReason != "ref" {
			t.Fatalf("got %+v", hits)
		}
	})

	t.Run("a join raises the member count and adds its names", func(t *testing.T) {
		f.promote(f.person("J. Robbins"), james.Entity.ID)
		hits := f.search("Robbins", KindPerson)
		if len(hits) != 1 || hits[0].Ref != james.Entity.Ref || hits[0].MemberCount != 2 {
			t.Fatalf("got %+v", hits)
		}
	})

	t.Run("unknown kinds return nothing", func(t *testing.T) {
		if hits := f.search("Robins", "nope"); len(hits) != 0 {
			t.Fatalf("got %s", refsOf(hits))
		}
	})
}

// A name outvoted by the other records isn't displayed, but it stays a
// cached value, so search still finds the handle by it (S9-13).
func TestHandleSearchFindsOutvotedNames(t *testing.T) {
	f := newHandleFixture(t)
	thomas := f.promote(f.person("Thomas Lee", "thomas lee", "Thommas Lee"), nil)
	if hits := f.search("Thommas", KindPerson); refsOf(hits) != fmt.Sprint([]string{"person:" + thomas.Entity.Ref}) {
		t.Fatalf("got %s", refsOf(hits))
	}
}

func TestHandleSearchFollowsEdits(t *testing.T) {
	f := newHandleFixture(t)
	s := f.subject("person", func(s subjects.Subject) []observations.Input {
		return []observations.Input{{SubjectID: s.ID, PropertyID: f.Prop("name").ID, Name: namevaluetest.Western("Ada Byron")}}
	})
	ada := f.promote(s, nil)
	obs, err := observationstest.ListBySubject(f.C, s.ID)
	if err != nil || len(obs) != 1 {
		t.Fatalf("%v %d", err, len(obs))
	}
	nameID := f.Prop("name").ID
	if _, err := writes.Call(f.C, writes.Op{Action: "update_observation", UserID: f.user}, func(tx *database.Tx) (observations.Observation, []rowchange.Change, error) {
		return observations.Update(tx, f.user, observations.Input{
			ID: obs[0].ID, SubjectID: s.ID, PropertyID: nameID, Name: namevaluetest.Western("Ada Lovelace"),
		})
	}); err != nil {
		t.Fatal(err)
	}
	if hits := f.search("Lovelace", KindPerson); len(hits) != 1 || hits[0].Ref != ada.Entity.Ref {
		t.Fatalf("new name: %s", refsOf(hits))
	}
	if hits := f.search("Byron", KindPerson); len(hits) != 0 {
		t.Fatalf("old name still found: %s", refsOf(hits))
	}
}

// locatedBirth creates a person from forms, a birth Event (1817) and a place
// with toponym, their three positions, and the participation and location
// bridges. It stops before promote and fileBridges.
func (f *handleFixture) locatedBirth(toponym string, forms ...string) (person, event, place subjects.Subject) {
	f.T.Helper()
	t := f.T
	person = f.person(forms...)
	birth := f.Term("event_type", "birth")
	event = f.subject("event", func(s subjects.Subject) []observations.Input {
		return []observations.Input{
			{SubjectID: s.ID, PropertyID: f.Prop("event_type").ID, ValueTermID: birth.ID},
			{SubjectID: s.ID, PropertyID: f.Prop("date").ID, Date: datevaluetest.YMD(1817, 0, 0)},
		}
	})
	place = f.place(toponym)
	for i, s := range []subjects.Subject{person, event, place} {
		if _, err := writes.Call(f.C, writes.Op{}, func(tx *database.Tx) (subjectpositions.Position, []rowchange.Change, error) {
			return subjectpositions.Set(tx, s.ID, int64(i), 0)
		}); err != nil {
			t.Fatal(err)
		}
	}
	f.Participation(f.Source, f.Artifact, person, event, "subject")
	f.Locate(f.Source, f.Artifact, event, place)
	return person, event, place
}

func TestSummarySearchFindsTheListTitle(t *testing.T) {
	f := newHandleFixture(t)
	person, event, place := f.locatedBirth("York", "James Robins", "Kenneth Robins")
	promoted := f.promote(person, nil)
	f.promote(event, nil)
	f.promote(place, nil)
	f.fileBridges()

	if hits := f.search("Kenneth Robins", KindPerson); len(hits) != 1 || hits[0].Ref != promoted.Entity.Ref {
		t.Fatalf("alternate name: %s", refsOf(hits))
	}
	if hits := f.search(promoted.Entity.Ref, KindPerson); len(hits) != 1 || hits[0].MatchReason != "ref" {
		t.Fatalf("ref: %+v", hits)
	}
	if hits := f.search("James", KindEvent); len(hits) != 1 || hits[0].Title != "Birth of James Kenneth Robins" {
		t.Fatalf("event title: %+v", hits)
	}
	if hits := f.search("York", KindPlace); len(hits) != 1 {
		t.Fatalf("place: %s", refsOf(hits))
	}

	obs, err := observationstest.ListBySubject(f.C, person.ID)
	if err != nil {
		t.Fatal(err)
	}
	var jamesObs observations.Listed
	for _, o := range obs {
		if o.ValueNameForm == "James Robins" || o.Text == "James Robins" {
			jamesObs = o
			break
		}
	}
	if len(jamesObs.ID) != 16 {
		t.Fatalf("james observation missing: %+v", obs)
	}
	nameID := f.Prop("name").ID
	if _, err := writes.Call(f.C, writes.Op{Action: "update_observation", UserID: f.user}, func(tx *database.Tx) (observations.Observation, []rowchange.Change, error) {
		return observations.Update(tx, f.user, observations.Input{
			ID: jamesObs.ID, SubjectID: person.ID, PropertyID: nameID,
			Name: namevaluetest.Western("John Robins"),
		})
	}); err != nil {
		t.Fatal(err)
	}
	if hits := f.search("John", KindEvent); len(hits) != 1 || hits[0].Title != "Birth of John Kenneth Robins" {
		t.Fatalf("after edit: %+v", hits)
	}
	if hits := f.search("James", KindEvent); len(hits) != 0 {
		t.Fatalf("old name still titles the event: %+v", hits)
	}
}

func (f *handleFixture) fileBridges() {
	f.T.Helper()
	db, err := f.C.DB()
	if err != nil {
		f.T.Fatal(err)
	}
	var rev int64
	if err := db.QueryRow(`SELECT COALESCE(MAX(revision), 0) FROM audit_transactions`).Scan(&rev); err != nil {
		f.T.Fatal(err)
	}
	if _, err := writes.RunChanges(f.C, writes.Op{Action: "promote_batch", UserID: f.user}, func(tx *database.Tx) ([]rowchange.Change, error) {
		return promote.SaveBatch(tx, f.user, promote.Batch{GraphID: f.graph, SeenRevision: rev})
	}); err != nil {
		f.T.Fatal(err)
	}
}

func TestAlternateToponymIsMatchContext(t *testing.T) {
	f := newHandleFixture(t)
	place := f.promote(f.place("Montréal", "Montreal"), nil)
	hits := f.search("Montreal", KindPlace)
	if len(hits) != 1 || hits[0].Ref != place.Entity.Ref || hits[0].Title != "Montréal" {
		t.Fatalf("title %+v", hits)
	}
	if hits[0].MatchReason != "title" || hits[0].MatchSnippet != "" {
		t.Fatalf("a toponym that reads like the title is a title hit: %+v", hits[0])
	}

	g := newHandleFixture(t)
	other := g.promote(g.place("Montréal", "Ville-Marie"), nil)
	hits = g.search("Ville Marie", KindPlace)
	if len(hits) != 1 || hits[0].Ref != other.Entity.Ref || hits[0].Title != "Montréal" {
		t.Fatalf("title %+v", hits)
	}
	if hits[0].MatchReason != "place" || hits[0].MatchSnippet != "Ville-Marie" {
		t.Fatalf("context %+v", hits[0])
	}
}

func TestHandleSearchEventsAndPlaces(t *testing.T) {
	f := newHandleFixture(t)
	birth := f.Term("event_type", "birth")
	event := f.promote(f.subject("event", func(s subjects.Subject) []observations.Input {
		return []observations.Input{
			{SubjectID: s.ID, PropertyID: f.Prop("event_type").ID, ValueTermID: birth.ID},
			{SubjectID: s.ID, PropertyID: f.Prop("date").ID, Date: datevaluetest.YMD(1817, 5, 0)},
		}
	}), nil)
	place := f.promote(f.place("York, Upper Canada"), nil)
	f.promote(f.person("York Smith"), nil)

	if hits := f.search("Birth", KindEvent); len(hits) != 1 || hits[0].Ref != event.Entity.Ref || hits[0].Title != "Unspecified birth" {
		t.Fatalf("event by type: %+v", hits)
	}
	if hits := f.search("1817", KindEvent); len(hits) != 1 || hits[0].Location.Section != workspacelocation.Events {
		t.Fatalf("event by year: %+v", hits)
	}
	if hits := f.search("York", KindPlace); refsOf(hits) != fmt.Sprint([]string{"place:" + place.Entity.Ref}) {
		t.Fatalf("place only: %s", refsOf(hits))
	}
	if hits := f.search("York", KindPlace, KindPerson); len(hits) != 2 {
		t.Fatalf("both kinds: %s", refsOf(hits))
	}
}

func TestHandleWithoutValuesIsFoundByRef(t *testing.T) {
	f := newHandleFixture(t)
	bare := f.promote(f.person(), nil)
	hits := f.search(bare.Entity.Ref, KindPerson)
	if len(hits) != 1 || hits[0].Title != bare.Entity.Ref {
		t.Fatalf("got %+v", hits)
	}
}

// A handle's type term is match text, so "Smith household" reads every word of
// the household; it is never the match line, which the type line already shows.
func TestHandleSearchFindsTheType(t *testing.T) {
	f := newHandleFixture(t)
	household := f.Term("organization_type", "household")
	smith := f.promote(f.subject("organization", func(s subjects.Subject) []observations.Input {
		return []observations.Input{
			{SubjectID: s.ID, PropertyID: f.Prop("organization_name").ID, Scalar: propertymeta.TextScalar("Smith")},
			{SubjectID: s.ID, PropertyID: f.Prop("organization_type").ID, ValueTermID: household.ID},
		}
	}), nil)
	birth := f.Term("event_type", "birth")
	arrival := f.promote(f.subject("event", func(s subjects.Subject) []observations.Input {
		return []observations.Input{
			{SubjectID: s.ID, PropertyID: f.Prop("event_name").ID, Scalar: propertymeta.TextScalar("Arrival of the heir")},
			{SubjectID: s.ID, PropertyID: f.Prop("event_type").ID, ValueTermID: birth.ID},
		}
	}), nil)

	t.Run("an organization's type", func(t *testing.T) {
		hits := f.search("household", KindOrganization)
		if len(hits) != 1 || hits[0].Ref != smith.Entity.Ref || hits[0].MatchSnippet != "" {
			t.Fatalf("got %+v", hits)
		}
	})

	t.Run("an event's type when its recorded name titles it", func(t *testing.T) {
		hits := f.search("birth", KindEvent)
		if len(hits) != 1 || hits[0].Ref != arrival.Entity.Ref || hits[0].Title != "Arrival of the heir" || hits[0].MatchSnippet != "" {
			t.Fatalf("got %+v", hits)
		}
	})
}

// A ref's prefix is not match text: "org" names no organization by its ORG-
// ref, while the ref's token still matches.
func TestHandleSearchSkipsTheRefPrefix(t *testing.T) {
	f := newHandleFixture(t)
	jones := f.promote(f.organization("Jones"), nil)
	robins := f.promote(f.person("Robins"), nil)

	for _, query := range []string{"Robins org", "Robins or"} {
		t.Run(query, func(t *testing.T) {
			for _, h := range f.search(query) {
				if h.Ref == jones.Entity.Ref {
					t.Fatalf("found %s by its ref prefix: %+v", h.Ref, h)
				}
			}
		})
	}

	t.Run("the token still matches", func(t *testing.T) {
		_, token, _ := strings.Cut(robins.Entity.Ref, "-")
		hits := f.search(token, KindPerson)
		if len(hits) != 1 || hits[0].Ref != robins.Entity.Ref {
			t.Fatalf("got %+v", hits)
		}
	})
}

// A kind word beside another word sorts that kind's hits first, and it is also
// text, held only where a word starts. It never finds a record by itself, and
// it drops no hit.
func TestHandleSearchReadsTheKindWord(t *testing.T) {
	f := newHandleFixture(t)
	household := f.promote(f.organization("Robins"), nil)
	person := f.promote(f.person("Robins"), nil)
	other := f.promote(f.organization("Jones"), nil)

	for _, query := range []string{"Robins organization", "Robins org", "Robins orga"} {
		t.Run(query, func(t *testing.T) {
			hits := f.search(query)
			if len(hits) != 2 || hits[0].Ref != household.Entity.Ref || hits[1].Ref != person.Entity.Ref {
				t.Fatalf("got %+v", hits)
			}
			if hits[0].MatchSnippet != "" {
				t.Fatalf("match line %q", hits[0].MatchSnippet)
			}
		})
	}

	t.Run("beside another word it is also text", func(t *testing.T) {
		orgreave := f.promote(f.place("Orgreave"), nil)
		hits := f.search("Robins org")
		if len(hits) != 3 || hits[0].Ref != household.Entity.Ref || hits[1].Ref != person.Entity.Ref || hits[2].Ref != orgreave.Entity.Ref {
			t.Fatalf("want the organization, the person, Orgreave: %+v", hits)
		}
		if hits := f.search("Orgreave"); len(hits) != 1 || hits[0].Ref != orgreave.Entity.Ref {
			t.Fatalf("alone: %+v", hits)
		}
	})

	t.Run("a name that starts like a kind word is found first", func(t *testing.T) {
		even := f.promote(f.person("Even Hansen"), nil)
		ada := f.promote(f.person("Ada Hansen"), nil)
		hits := f.search("Even Hansen")
		if len(hits) < 2 || hits[0].Ref != even.Entity.Ref || hits[1].Ref != ada.Entity.Ref {
			t.Fatalf("Even Hansen: %+v", hits)
		}
		mary := f.promote(f.person("Mary Place"), nil)
		smith := f.promote(f.person("Mary Smith"), nil)
		hits = f.search("Mary Place")
		if len(hits) < 2 || hits[0].Ref != mary.Entity.Ref || hits[1].Ref != smith.Entity.Ref {
			t.Fatalf("Mary Place: %+v", hits)
		}
	})

	t.Run("a kind word is held at a word start, not inside a word", func(t *testing.T) {
		smithOrg := f.promote(f.organization("Smith"), nil)
		george := f.promote(f.person("George Smith"), nil)
		adaSmith := f.promote(f.person("Ada Smith"), nil)
		hits := f.search("org smith")
		if len(hits) < 3 || hits[0].Ref != smithOrg.Entity.Ref {
			t.Fatalf("want the organization first: %+v", hits)
		}
		ranks := map[string]rankKey{}
		for _, h := range hits {
			ranks[h.Ref] = h.rank
		}
		if ranks[george.Entity.Ref].share != 0.5 || ranks[george.Entity.Ref].share != ranks[adaSmith.Entity.Ref].share {
			t.Fatalf("org inside George holds a word: George %+v, Ada %+v", ranks[george.Entity.Ref], ranks[adaSmith.Entity.Ref])
		}
	})

	t.Run("without the kind word, the person's priority leads", func(t *testing.T) {
		hits := f.search("Robins")
		if len(hits) != 2 || hits[0].Ref != person.Entity.Ref {
			t.Fatalf("got %+v", hits)
		}
	})

	t.Run("a short start of a kind word is only text", func(t *testing.T) {
		hits := f.search("Robins or")
		if len(hits) == 0 || hits[0].Ref != person.Entity.Ref {
			t.Fatalf("got %+v", hits)
		}
	})

	t.Run("the kind word alone finds no record by its kind", func(t *testing.T) {
		// AC-2.5: names no kind; searched as plain text.
		for _, h := range f.search("organization") {
			if h.Ref == other.Entity.Ref || h.Ref == household.Entity.Ref {
				t.Fatalf("found %s by its kind", h.Ref)
			}
		}
	})

	t.Run("a title match outranks the named kind's other name", func(t *testing.T) {
		f := newHandleFixture(t)
		person := f.promote(f.person("Robins"), nil)
		farm := f.promote(f.organization("Jones", "Robins Farm"), nil)
		hits := f.search("Robins org")
		if len(hits) != 2 || hits[0].Ref != person.Entity.Ref || hits[1].Ref != farm.Entity.Ref {
			t.Fatalf("got %+v", hits)
		}
	})
}

func TestHandleSearchFindsOrganizations(t *testing.T) {
	f := newHandleFixture(t)
	smith := f.promote(f.organization("Smith", "Smith family"), nil)
	mary := f.promote(f.person("Mary Smith"), nil)
	bare := f.promote(f.organization(), nil)
	canonicalentitiestest.SetLabel(t, f.C, f.user, bare.Entity.ID, "the Brown household")

	t.Run("the omnibar default lists it beside the people", func(t *testing.T) {
		hits := f.search("Smith")
		if refsOf(hits) != fmt.Sprint([]string{"organization:" + smith.Entity.Ref, "person:" + mary.Entity.Ref}) {
			t.Fatalf("got %s", refsOf(hits))
		}
	})

	t.Run("one hit with its location and member count", func(t *testing.T) {
		hits := f.search("Smith", KindOrganization)
		if len(hits) != 1 || hits[0].Ref != smith.Entity.Ref || hits[0].Title != "Smith" {
			t.Fatalf("got %+v", hits)
		}
		loc := hits[0].Location
		if loc.Section != workspacelocation.Organizations || loc.EntityID != uuidString(smith.Entity.ID) || loc.Ref != smith.Entity.Ref {
			t.Fatalf("location %+v", loc)
		}
		if hits[0].MemberCount != 1 {
			t.Fatalf("members %d", hits[0].MemberCount)
		}
	})

	t.Run("another name is a name match", func(t *testing.T) {
		// "Smith family" also reads the title, so the match line comes from the
		// word only the alternate has.
		hits := f.search("family", KindOrganization)
		if len(hits) != 1 || hits[0].Ref != smith.Entity.Ref || hits[0].MatchReason != "name" || hits[0].MatchSnippet != "Smith family" {
			t.Fatalf("got %+v", hits)
		}
	})

	t.Run("a label-only organization is titled by its label", func(t *testing.T) {
		hits := f.search("Brown", KindOrganization)
		if len(hits) != 1 || hits[0].Ref != bare.Entity.Ref || hits[0].Title != "the Brown household" {
			t.Fatalf("got %+v", hits)
		}
	})

	t.Run("by ref", func(t *testing.T) {
		hits := f.search(smith.Entity.Ref, KindOrganization)
		if len(hits) == 0 || hits[0].Ref != smith.Entity.Ref || hits[0].MatchReason != "ref" {
			t.Fatalf("got %+v", hits)
		}
	})

	t.Run("a merged organization leaves the index", func(t *testing.T) {
		later := f.promote(f.organization("Smith"), nil)
		db, err := f.C.DB()
		if err != nil {
			t.Fatal(err)
		}
		if got := len(f.search("Smith", KindOrganization)); got != 2 {
			t.Fatalf("%d hits before the merge, want 2", got)
		}
		if _, err := db.Exec(`UPDATE canonical_entities SET merged_into_id = ? WHERE id = ?`, smith.Entity.ID, later.Entity.ID); err != nil {
			t.Fatal(err)
		}
		if err := searchindex.ReprojectHandles(db, [][]byte{later.Entity.ID}); err != nil {
			t.Fatal(err)
		}
		if hits := f.search("Smith", KindOrganization); refsOf(hits) != fmt.Sprint([]string{"organization:" + smith.Entity.Ref}) {
			t.Fatalf("got %s", refsOf(hits))
		}
	})
}

func TestRebuildIndexesHandles(t *testing.T) {
	f := newHandleFixture(t)
	james := f.promote(f.person("James Robins"), nil)
	smith := f.promote(f.organization("Smith"), nil)
	db, err := f.C.DB()
	if err != nil {
		t.Fatal(err)
	}
	if err := searchindex.ClearAll(db); err != nil {
		t.Fatal(err)
	}
	if err := searchindex.SetProjectionVersion(db, 13); err != nil {
		t.Fatal(err)
	}
	if err := searchindex.EnsureCatalog(f.C); err != nil {
		t.Fatal(err)
	}
	if hits := f.search("Robins", KindPerson); len(hits) != 1 || hits[0].Ref != james.Entity.Ref {
		t.Fatalf("got %s", refsOf(hits))
	}
	if hits := f.search("Smith", KindOrganization); len(hits) != 1 || hits[0].Ref != smith.Entity.Ref {
		t.Fatalf("organization: %s", refsOf(hits))
	}
	if v, err := searchindex.ProjectionVersionStored(db); err != nil || v != searchindex.ProjectionVersion {
		t.Fatalf("projection version %d, err %v, want %d", v, err, searchindex.ProjectionVersion)
	}
}

func TestRebuildIndexesSummaryInputs(t *testing.T) {
	f := newHandleFixture(t)
	f.promote(f.person("James Robins"), nil)
	db, err := f.C.DB()
	if err != nil {
		t.Fatal(err)
	}
	if err := searchindex.ClearAll(db); err != nil {
		t.Fatal(err)
	}
	if err := searchindex.SetProjectionVersion(db, 10); err != nil {
		t.Fatal(err)
	}
	if err := searchindex.EnsureCatalog(f.C); err != nil {
		t.Fatal(err)
	}
	// A person row records at least its EventsOfSubject end, links or not.
	var n int
	if err := db.QueryRow(`SELECT COUNT(*) FROM catalog_search_inputs`).Scan(&n); err != nil || n == 0 {
		t.Fatalf("the rebuild wrote %d input rows, err %v", n, err)
	}
	if v, err := searchindex.ProjectionVersionStored(db); err != nil || v != searchindex.ProjectionVersion {
		t.Fatalf("projection version %d, err %v, want %d", v, err, searchindex.ProjectionVersion)
	}
}

// TestRankOrdersKeyByKey: each key outranks every key after it, whatever their
// values.
func TestRankOrdersKeyByKey(t *testing.T) {
	m := func(share float64, role FieldRole, cover float64) fieldMatch {
		return fieldMatch{share: share, role: role, cover: cover}
	}
	tests := []struct {
		name          string
		better, worse rankKey
	}{
		{"share over role", rankKey{fieldMatch: m(1, RoleBody, 1)}, rankKey{fieldMatch: m(0.5, RoleTitle, 1)}},
		{"role over a kind word", rankKey{fieldMatch: m(1, RoleTitle, 1)}, rankKey{fieldMatch: m(1, RoleOtherName, 1), named: true}},
		{"a kind word over the section", rankKey{fieldMatch: m(1, RoleTitle, 1), named: true}, rankKey{fieldMatch: m(1, RoleTitle, 1), section: true}},
		{"the section over priority", rankKey{fieldMatch: m(1, RoleTitle, 1), section: true}, rankKey{fieldMatch: m(1, RoleTitle, 1), priority: 4}},
		{"priority over cover", rankKey{fieldMatch: m(1, RoleTitle, 0.1), priority: 4}, rankKey{fieldMatch: m(1, RoleTitle, 1), priority: 1}},
		{"cover", rankKey{fieldMatch: m(1, RoleTitle, 0.6)}, rankKey{fieldMatch: m(1, RoleTitle, 0.5)}},
	}
	for _, tt := range tests {
		t.Run(tt.name, func(t *testing.T) {
			if !tt.better.less(tt.worse) || tt.worse.less(tt.better) {
				t.Fatalf("%+v should rank ahead of %+v", tt.better, tt.worse)
			}
		})
	}

	t.Run("equal ranks sort by the kind's priority", func(t *testing.T) {
		var hits []Hit
		for _, kind := range []string{KindSourceType, KindSource, KindPlace, KindOrganization, KindEvent, KindPerson, KindEvidenceGraph} {
			spec, _ := kindSpec(kind)
			hits = append(hits, Hit{Kind: kind, Title: "Robins", rank: rankKey{fieldMatch: m(1, RoleTitle, 1), priority: spec.Priority}})
		}
		sortHits(hits, len(hits))
		want := []string{KindPerson, KindEvent, KindOrganization, KindPlace, KindSource, KindEvidenceGraph, KindSourceType}
		if got := kindsOf(hits); fmt.Sprint(got) != fmt.Sprint(want) {
			t.Fatalf("got %v, want %v", got, want)
		}
	})

	t.Run("equal ranks of one kind sort by title as the lists do, then ref", func(t *testing.T) {
		rank := rankKey{fieldMatch: m(1, RoleTitle, 1)}
		hit := func(title, ref string) Hit {
			return Hit{Kind: KindSource, Title: title, Ref: ref, rank: rank, titleKey: conclusionsummaries.TitleListKey(title, ref)}
		}
		hits := []Hit{hit("Zoe Robins", "SRC-1"), hit("Robins", "SRC-9"), hit("émile Robins", "SRC-2"), hit("Robins", "SRC-3")}
		sortHits(hits, len(hits))
		var got []string
		for _, h := range hits {
			got = append(got, h.Title+" "+h.Ref)
		}
		want := []string{"émile Robins SRC-2", "Robins SRC-3", "Robins SRC-9", "Zoe Robins SRC-1"}
		if fmt.Sprint(got) != fmt.Sprint(want) {
			t.Fatalf("got %v, want %v", got, want)
		}
	})

	t.Run("equal ranks with no ref sort by id", func(t *testing.T) {
		rank := rankKey{fieldMatch: m(1, RoleTitle, 1)}
		hit := func(id string) Hit {
			return Hit{Kind: KindSourceType, ID: id, Title: "Book", rank: rank, titleKey: conclusionsummaries.TitleListKey("Book", "")}
		}
		for _, in := range [][]Hit{{hit("a"), hit("b")}, {hit("b"), hit("a")}} {
			sortHits(in, len(in))
			if in[0].ID != "a" || in[1].ID != "b" {
				t.Fatalf("got %s %s, want a b", in[0].ID, in[1].ID)
			}
		}
	})
}

func kindsOf(hits []Hit) []string {
	out := make([]string, len(hits))
	for i, h := range hits {
		out[i] = h.Kind
	}
	return out
}

// TestSimilarTitlesRankThePersonAheadOfTheSource: titles that hold the word
// whole rank by kind priority, so a person's longer title still leads.
func TestSimilarTitlesRankThePersonAheadOfTheSource(t *testing.T) {
	f := newHandleFixture(t)
	person := f.promote(f.person("James Robins"), nil)
	place := f.promote(f.place("Robins"), nil)
	typeID := seedType(t, f.C, "Census", "")
	src := addSource(t, f.C, f.user, typeID, "Robins parish", "", "")
	hits := f.search("Robins")
	var got []string
	for _, h := range hits {
		got = append(got, h.ID)
	}
	want := []string{uuidString(person.Entity.ID), uuidString(place.Entity.ID), uuidString(src.ID)}
	if fmt.Sprint(got) != fmt.Sprint(want) {
		t.Fatalf("want the person, the place, then the source: %+v", hits)
	}
}

// TestATitleHoldingEveryWordOutranksTheSection: a record whose title holds
// every word outranks one whose title holds only some, even in the other's
// section (USR-1: "robins doug" from the Sources list).
func TestATitleHoldingEveryWordOutranksTheSection(t *testing.T) {
	f := newHandleFixture(t)
	person := f.promote(f.person("Doug Robins"), nil)
	typeID := seedType(t, f.C, "Photograph", "")
	photo := addSource(t, f.C, f.user, typeID, "Robins Family Photo", "Doug at the wedding", "")
	hits, err := DefaultEngine().Search(context.Background(), f.C, Query{
		Text:     "robins doug",
		Location: workspacelocation.Location{Section: workspacelocation.Sources},
	})
	if err != nil {
		t.Fatal(err)
	}
	var got []string
	for _, h := range hits {
		got = append(got, h.ID)
	}
	want := []string{uuidString(person.Entity.ID), uuidString(photo.ID)}
	if fmt.Sprint(got) != fmt.Sprint(want) {
		t.Fatalf("want the person, then the photo: %+v", hits)
	}
	if hits[1].MatchReason != "description" {
		t.Fatalf("photo match reason %q, want description", hits[1].MatchReason)
	}
}

// TestDogfoodQueriesRank: the order of one researcher's records for the queries
// they type, titles first and the kind's priority within a title.
func TestDogfoodQueriesRank(t *testing.T) {
	f := newHandleFixture(t)
	james := f.promote(f.person("James Robins"), nil)
	mary := f.promote(f.person("Mary Robins"), nil)
	org := f.promote(f.organization("Robins"), nil)
	typeID := seedType(t, f.C, "Book", "")
	bible := addSource(t, f.C, f.user, typeID, "Robins Family Bible", "", "")
	letters := addSource(t, f.C, f.user, typeID, "Letters to James", "From the Robins line", "")
	homepage, err := runFieldCreate(f.C, "Homepage", "text", "the family website, such as example.org")
	if err != nil {
		t.Fatal(err)
	}
	names := map[string]string{
		uuidString(james.Entity.ID): "James Robins",
		uuidString(mary.Entity.ID):  "Mary Robins",
		uuidString(org.Entity.ID):   "Robins (organization)",
		uuidString(bible.ID):        "Robins Family Bible",
		uuidString(letters.ID):      "Letters to James",
		uuidString(homepage.ID):     "Homepage",
	}
	tests := []struct {
		query string
		want  []string
	}{
		{"Robins", []string{"Mary Robins", "James Robins", "Robins (organization)", "Robins Family Bible", "Letters to James"}},
		{"Robins org", []string{"Robins (organization)", "Mary Robins", "James Robins", "Robins Family Bible", "Letters to James", "Homepage"}},
		{"James Robins", []string{"James Robins", "Letters to James", "Mary Robins", "Robins (organization)", "Robins Family Bible"}},
		{"Robins Family Bible", []string{"Robins Family Bible", "Mary Robins", "James Robins", "Robins (organization)", "Letters to James", "Homepage"}},
		{"Homepage", []string{"Homepage"}},
		{"example", []string{"Homepage"}},
	}
	for _, tt := range tests {
		t.Run(tt.query, func(t *testing.T) {
			var got []string
			for _, h := range f.search(tt.query) {
				if name, ok := names[h.ID]; ok {
					got = append(got, name)
				}
			}
			if fmt.Sprint(got) != fmt.Sprint(tt.want) {
				t.Fatalf("got %v, want %v", got, tt.want)
			}
		})
	}
}

func TestMergedHandleLeavesTheIndex(t *testing.T) {
	f := newHandleFixture(t)
	a := f.promote(f.person("James Robins"), nil)
	b := f.promote(f.person("James Robins"), nil)
	db, err := f.C.DB()
	if err != nil {
		t.Fatal(err)
	}
	if _, err := db.Exec(`UPDATE canonical_entities SET merged_into_id = ? WHERE id = ?`, a.Entity.ID, b.Entity.ID); err != nil {
		t.Fatal(err)
	}
	if err := searchindex.ReprojectHandles(db, [][]byte{b.Entity.ID}); err != nil {
		t.Fatal(err)
	}
	if hits := f.search("Robins", KindPerson); refsOf(hits) != fmt.Sprint([]string{"person:" + a.Entity.Ref}) {
		t.Fatalf("got %s", refsOf(hits))
	}
}

// TestHandleKindsArePrimaryKinds keeps the registry's Handle flags in step with
// the primary kinds in vocabkey, the one list the rest of the app reads.
func TestHandleKindsArePrimaryKinds(t *testing.T) {
	var got []string
	for _, s := range Registry {
		if s.Handle {
			got = append(got, s.Kind)
		}
	}
	want := vocabkeytest.Built(vocabkeytest.LayerSearch)
	sort.Strings(got)
	sort.Strings(want)
	if fmt.Sprint(got) != fmt.Sprint(want) {
		t.Fatalf("Handle kinds = %v, want Built(LayerSearch) = %v", got, want)
	}
}

func TestFoldedSpellingsFindPlaces(t *testing.T) {
	f := newHandleFixture(t)
	for _, tt := range []struct{ title, query string }{
		{"Ærøskøbing", "Aeroskobing"},
		{"Søby", "Soby"},
		{"Łask", "Lask"},
		{"Œuilly", "Oeuilly"},
		{"Straße", "Strasse"},
	} {
		place := f.promote(f.place(tt.title), nil)
		hits := f.search(tt.query, KindPlace)
		if len(hits) == 0 || hits[0].Ref != place.Entity.Ref || hits[0].MatchReason != "title" {
			t.Errorf("%q: want %s first as a title hit, got %+v", tt.query, tt.title, hits)
		}
	}

	t.Run("a deduped alternate keeps the place findable both ways", func(t *testing.T) {
		f := newHandleFixture(t)
		place := f.promote(f.place("Søby", "Soby"), nil)
		for _, q := range []string{"Soby", "Søby"} {
			if hits := f.search(q, KindPlace); len(hits) != 1 || hits[0].Ref != place.Entity.Ref {
				t.Errorf("%q: %+v", q, hits)
			}
		}
	})

	t.Run("a place written without the letter is found with it", func(t *testing.T) {
		f := newHandleFixture(t)
		place := f.promote(f.place("Soby"), nil)
		if hits := f.search("Søby", KindPlace); len(hits) != 1 || hits[0].Ref != place.Entity.Ref {
			t.Errorf("%+v", hits)
		}
	})
}

func TestNicknameFindsTheFormalName(t *testing.T) {
	t.Run("a folded nickname finds the person", func(t *testing.T) {
		f := newHandleFixture(t)
		thomas := f.promote(f.person("Tom Smith", "Thomas Smith"), nil)
		hits := f.search("Tom", KindPerson)
		if len(hits) != 1 || hits[0].Ref != thomas.Entity.Ref || hits[0].Title != "Thomas Tom Smith" ||
			hits[0].MatchReason != "title" || hits[0].MatchSnippet != "" {
			t.Fatalf("got %+v", hits)
		}
	})
	t.Run("a nickname no record spells finds the person", func(t *testing.T) {
		f := newHandleFixture(t)
		thomas := f.promote(f.person("Thomas Smith"), nil)
		if hits := f.search("Tommy", KindPerson); len(hits) != 1 || hits[0].Ref != thomas.Entity.Ref {
			t.Fatalf("got %+v", hits)
		}
	})
	t.Run("a tag word finds nothing", func(t *testing.T) {
		f := newHandleFixture(t)
		f.promote(f.person("Thomas Smith"), nil)
		for _, q := range []string{"Al", "Ali", "Alias"} {
			if hits := f.search(q, KindPerson); len(hits) != 0 {
				t.Fatalf("%q: got %+v", q, hits)
			}
		}
	})
	t.Run("an alternate's tag word finds nothing", func(t *testing.T) {
		f := newHandleFixture(t)
		f.promote(f.person("Tom Smith", "Thomas Smith"), nil)
		f.promote(f.place("York", "Yorke"), nil)
		if hits := f.search("Nam", KindPerson); len(hits) != 0 {
			t.Fatalf("Nam: got %+v", hits)
		}
		if hits := f.search("Topo", KindPlace); len(hits) != 0 {
			t.Fatalf("Topo: got %+v", hits)
		}
	})
	t.Run("a name that does not fold into it finds nothing", func(t *testing.T) {
		f := newHandleFixture(t)
		f.promote(f.person("William Smith"), nil)
		if hits := f.search("Robert", KindPerson); len(hits) != 0 {
			t.Fatalf("got %+v", hits)
		}
	})
}

func TestJoinReprojectsDependentsOnlyWhenTheRootMoves(t *testing.T) {
	f := newHandleFixture(t)
	person, event, place := f.locatedBirth("York", "James Robins")
	personH := f.promote(person, nil)
	eventH := f.promote(event, nil)
	placeH := f.promote(place, nil)
	f.fileBridges()

	db, err := f.C.DB()
	if err != nil {
		t.Fatal(err)
	}
	for _, h := range []struct {
		kind string
		id   []byte
		ref  string
	}{{KindPerson, personH.Entity.ID, personH.Entity.Ref}, {KindEvent, eventH.Entity.ID, eventH.Entity.Ref}} {
		if err := searchindex.Upsert(db, searchindex.Document{
			Kind: h.kind, EntityID: uuidString(h.id), DisplayRef: h.ref, Ref: h.ref, DisplayTitle: "stalemarker", Title: "stalemarker",
		}); err != nil {
			t.Fatal(err)
		}
	}
	found := func(text string) string {
		return refsOf(f.search(text, KindPerson, KindEvent))
	}
	both := fmt.Sprint([]string{"event:" + eventH.Entity.Ref, "person:" + personH.Entity.Ref})

	f.promote(f.place("York"), placeH.Entity.ID)
	if got := found("stalemarker"); got != both {
		t.Fatalf("a join that moves no shown value reprojected a dependent: %s", got)
	}

	f.promote(f.place("Eboracum"), placeH.Entity.ID)
	if got := found("stalemarker"); got != "[]" {
		t.Fatalf("marker survived a join that adds a toponym: %s", got)
	}
	if got := found("Eboracum"); got != both {
		t.Fatalf("Eboracum finds %s, want the Event and the Person", got)
	}
}
