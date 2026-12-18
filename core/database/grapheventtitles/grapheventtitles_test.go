package grapheventtitles_test

import (
	"fmt"
	"reflect"
	"slices"
	"testing"

	"github.com/Jake-Robins-Studios/provenencia/core/database/evidencegraphs/evidencegraphstest"
	"github.com/Jake-Robins-Studios/provenencia/core/database/subjects/subjectstest"
	"github.com/Jake-Robins-Studios/provenencia/core/datevalue/datevaluetest"
	"github.com/Jake-Robins-Studios/provenencia/core/propertymeta"
	"github.com/Jake-Robins-Studios/provenencia/core/valuecodec"
	"github.com/Jake-Robins-Studios/provenencia/core/valuecompare"
	"github.com/Jake-Robins-Studios/provenencia/core/vocabkey"

	"github.com/Jake-Robins-Studios/provenencia/core/database"
	"github.com/Jake-Robins-Studios/provenencia/core/database/artifacts/artifactstest"
	"github.com/Jake-Robins-Studios/provenencia/core/database/evidencelayer/evidencelayertest"
	"github.com/Jake-Robins-Studios/provenencia/core/database/graphcache"
	"github.com/Jake-Robins-Studios/provenencia/core/database/grapheventtitles"
	"github.com/Jake-Robins-Studios/provenencia/core/database/graphfill"
	"github.com/Jake-Robins-Studios/provenencia/core/database/observations"
	"github.com/Jake-Robins-Studios/provenencia/core/database/properties"
	"github.com/Jake-Robins-Studios/provenencia/core/database/propertyterms"
	"github.com/Jake-Robins-Studios/provenencia/core/database/rowchange"
	"github.com/Jake-Robins-Studios/provenencia/core/database/subjects"
	"github.com/Jake-Robins-Studios/provenencia/core/eventtitle"
	"github.com/Jake-Robins-Studios/provenencia/core/namevalue/namevaluetest"
	"github.com/Jake-Robins-Studios/provenencia/core/writes"
)

var userID = evidencelayertest.UserID

func must(t *testing.T, err error) {
	t.Helper()
	if err != nil {
		t.Fatal(err)
	}
}

type fixture struct {
	*evidencelayertest.Records
}

func newFixture(t *testing.T) *fixture {
	t.Helper()
	return &fixture{evidencelayertest.New(t)}
}

// subject is a Subject of the kind on the fixture's Source, labelled, with the
// Observations cited on its Artifact.
func (f *fixture) subject(kind, label string, in ...observations.Input) subjects.Subject {
	f.T.Helper()
	s := f.Labelled(f.Source, kind, label)
	if len(in) > 0 {
		f.Cite(f.Artifact, s, in...)
	}
	return s
}

func (f *fixture) eventType(key string) observations.Input {
	return observations.Input{PropertyID: f.Prop("event_type").ID, ValueTermID: f.Term("event_type", key).ID}
}

func TestForEvidenceGraph(t *testing.T) {
	f := newFixture(t)
	name := func(form string) observations.Input {
		return observations.Input{PropertyID: f.Prop("name").ID, Name: namevaluetest.Western(form)}
	}
	text := func(key, v string) observations.Input {
		return observations.Input{PropertyID: f.Prop(key).ID, Scalar: propertymeta.TextScalar(v)}
	}
	james := f.subject("person", "James", name("James Robins"))
	mary := f.subject("person", "Mary", name("Mary Smith"))
	nobody := f.subject("person", "the infant")
	witness := f.subject("person", "Webb", name("Witness Webb"))
	york := f.subject("place", "the town", text("toponym", "York"))

	baptism := f.subject("event", "Baptism", f.eventType("baptism"))
	f.Participation(f.Source, f.Artifact, james, baptism, "subject")
	f.Participation(f.Source, f.Artifact, witness, baptism, "witness")
	f.Locate(f.Source, f.Artifact, baptism, york)
	marriage := f.subject("event", "", f.eventType("marriage"))
	f.Participation(f.Source, f.Artifact, james, marriage, "subject")
	f.Participation(f.Source, f.Artifact, mary, marriage, "subject")
	birth := f.subject("event", "", f.eventType("birth"))
	f.Participation(f.Source, f.Artifact, nobody, birth, "subject")
	eventTypeID := f.Prop("event_type").ID
	fireTerm, _, err := writes.Run(f.C, writes.Op{Action: "create_property_term", UserID: userID},
		func(tx *database.Tx) (propertyterms.Term, []rowchange.Change, error) {
			return propertyterms.Create(tx, userID, eventTypeID, "Fire", "")
		})
	must(t, err)
	fire := f.subject("event", "", observations.Input{PropertyID: f.Prop("event_type").ID, ValueTermID: fireTerm.ID})
	f.Locate(f.Source, f.Artifact, fire, york)
	named := f.subject("event", "Grandpa's fire", text(vocabkey.PropertyEventName, "The Great Fire"))
	labelled := f.subject("event", "Grandpa's house fire")
	typed := f.subject("event", "", f.eventType("death"))

	titles := titlesFromStored(t, f)
	byID := map[string]eventtitle.Plan{}
	for _, title := range titles {
		byID[string(title.SubjectID)] = title.Plan
	}
	if len(titles) != 7 {
		t.Fatalf("titled %d events, want 7 (people and places are not titled)", len(titles))
	}

	subjectForms := func(p eventtitle.Plan) []string {
		var out []string
		for _, s := range p.Parts.Subjects {
			switch {
			case s.Name != nil:
				out = append(out, s.Name.Form)
			default:
				out = append(out, s.Text)
			}
		}
		return out
	}
	tests := []struct {
		name     string
		event    subjects.Subject
		rule     eventtitle.Rule
		subjects []string
		place    string
	}{
		{name: "the subject wins over the label; a witness is not a subject", event: baptism, rule: eventtitle.RuleOne, subjects: []string{"James Robins"}, place: "York"},
		{name: "two subjects of a marriage", event: marriage, rule: eventtitle.RuleCouple, subjects: []string{"James Robins", "Mary Smith"}},
		{name: "an unnamed subject stays unnamed", event: birth, rule: eventtitle.RuleOne, subjects: []string{""}},
		{name: "type at place", event: fire, rule: eventtitle.RuleTypeAtPlace, place: "York"},
		{name: "a recorded name wins", event: named, rule: eventtitle.RuleRecordedName},
		{name: "the label", event: labelled, rule: eventtitle.RuleLabel},
		{name: "type only", event: typed, rule: eventtitle.RuleType},
	}
	for _, tt := range tests {
		t.Run(tt.name, func(t *testing.T) {
			plan, ok := byID[string(tt.event.ID)]
			if !ok {
				t.Fatal("not titled")
			}
			if plan.Rule != tt.rule || plan.Parts.Place != tt.place {
				t.Fatalf("rule %s place %q", plan.Rule, plan.Parts.Place)
			}
			if got := subjectForms(plan); !sameSet(got, tt.subjects) {
				t.Fatalf("subjects %q, want %q", got, tt.subjects)
			}
		})
	}
	if p := byID[string(named.ID)].Parts; p.RecordedName != "The Great Fire" {
		t.Fatalf("recorded name %q", p.RecordedName)
	}
	if p := byID[string(fire.ID)].Parts; p.TypeKey != fireTerm.Key || p.TypeLabel != "Fire" || p.TypeOrigin != fireTerm.Origin {
		t.Fatalf("type %+v", p)
	}

	// Subject order is by participation ref, so et al. always names the same
	// person, read after read.
	t.Run("subjects are in participation-ref order, every time", func(t *testing.T) {
		db, err := f.C.DB()
		must(t, err)
		var refs []string
		rows, err := db.Query(`SELECT s.ref FROM subjects s
			JOIN observations o ON o.subject_id = s.id AND o.value_subject_id = ?
			JOIN subject_types st ON st.id = s.subject_type_id AND st.key = 'participation'
			ORDER BY s.ref`, marriage.ID)
		must(t, err)
		for rows.Next() {
			var r string
			must(t, rows.Scan(&r))
			refs = append(refs, r)
		}
		must(t, rows.Err())
		_ = rows.Close()
		var want []string
		for _, r := range refs {
			for _, pair := range []struct {
				person subjects.Subject
				form   string
			}{{james, "James Robins"}, {mary, "Mary Smith"}} {
				var n int
				must(t, db.QueryRow(`SELECT COUNT(*) FROM observations o JOIN subjects b ON b.id = o.subject_id
					WHERE b.ref = ? AND o.value_subject_id = ?`, r, pair.person.ID).Scan(&n))
				if n > 0 {
					want = append(want, pair.form)
				}
			}
		}
		for i := 0; i < 3; i++ {
			again := titlesFromStored(t, f)
			for _, title := range again {
				if string(title.SubjectID) != string(marriage.ID) {
					continue
				}
				if got := subjectForms(title.Plan); len(got) != 2 || got[0] != want[0] || got[1] != want[1] {
					t.Fatalf("read %d: %q, want %q", i, got, want)
				}
			}
		}
	})

	t.Run("one Event on each graph titles only its own graph's", func(t *testing.T) {
		f := newFixture(t)
		f.subject("event", "Default event")
		_, jones, _ := artifactstest.Split(t, f.C, userID, f.Source.ID, "Jones")
		jonesEvent := subjectstest.On(t, f.C, userID, jones.ID, "event", "Jones event")
		eg, err := graphfill.EvidenceGraph(f.C.Graph(), jones.ID)
		must(t, err)
		got := grapheventtitles.FromVocabulary(eg, graphcache.Vocabulary{})
		if len(got) != 1 || string(got[0].SubjectID) != string(jonesEvent.ID) {
			t.Fatalf("titles %+v, want one for %x", got, jonesEvent.ID)
		}
	})

	t.Run("each Event Subject is dated from its Observations (S16-42 AC-1.7)", func(t *testing.T) {
		f := newFixture(t)
		dated := func(key string, y, m, d int) observations.Input {
			return observations.Input{PropertyID: f.Prop(key).ID, Date: datevaluetest.YMD(y, m, d)}
		}
		residence := f.subject("event", "Residence", f.eventType("residence"), dated("as_of", 1990, 1, 10), dated("as_of", 2015, 2, 10))
		fire := f.subject("event", "Fire", dated("date", 1849, 0, 0))
		none := f.subject("event", "Nothing")
		got := map[string]valuecompare.Dating{}
		for _, title := range titlesFromStored(t, f) {
			got[string(title.SubjectID)] = title.Dating
		}
		if d := got[string(residence.ID)]; d.Kind != valuecompare.DatingAsOf || *d.Low.StartYear != 1990 || *d.High.StartYear != 2015 || !d.OpenLow || !d.OpenHigh {
			t.Errorf("residence dating %+v", d)
		}
		if d := got[string(fire.ID)]; d.Kind != valuecompare.DatingOccurrence || *d.Low.StartYear != 1849 {
			t.Errorf("fire dating %+v", d)
		}
		if d := got[string(none.ID)]; d.Kind != valuecompare.DatingNone {
			t.Errorf("undated dating %+v", d)
		}
	})

	t.Run("an empty Source has no titles", func(t *testing.T) {
		got := grapheventtitles.FromVocabulary(graphcache.EvidenceGraph{}, graphcache.Vocabulary{})
		if len(got) != 0 {
			t.Fatalf("titled %d", len(got))
		}
	})
}

func TestOrganizationsAndLabelsInTitles(t *testing.T) {
	f := newFixture(t)
	toponym := func(v string) observations.Input {
		return observations.Input{PropertyID: f.Prop("toponym").ID, Scalar: propertymeta.TextScalar(v)}
	}
	residence := func() subjects.Subject { return f.subject("event", "", f.eventType("residence")) }
	byEvent := func(titles []grapheventtitles.Title, e subjects.Subject) eventtitle.Plan {
		for _, title := range titles {
			if string(title.SubjectID) == string(e.ID) {
				return title.Plan
			}
		}
		t.Fatal("not titled")
		return eventtitle.Plan{}
	}

	labelled := f.Organization(f.Source, f.Artifact, "the Smith household", "", "")
	named := f.Organization(f.Source, f.Artifact, "the firm", "Acme", "")
	other := f.Organization(f.Source, f.Artifact, "", "Bolt", "")
	byLabel := residence()
	f.OrganizationParticipation(f.Source, f.Artifact, labelled, byLabel)
	byName := residence()
	f.OrganizationParticipation(f.Source, f.Artifact, named, byName)
	pair := residence()
	f.OrganizationParticipation(f.Source, f.Artifact, other, pair)
	f.OrganizationParticipation(f.Source, f.Artifact, named, pair)

	home := f.subject("place", "the home")
	york := f.subject("place", "", toponym("York"))
	atHome := residence()
	f.Locate(f.Source, f.Artifact, atHome, home)
	bare := f.subject("place", "")
	atBare := residence()
	f.Locate(f.Source, f.Artifact, atBare, bare)
	both := residence()
	f.Locate(f.Source, f.Artifact, both, home)
	f.Locate(f.Source, f.Artifact, both, york)
	// The dogfood case: an organization with a label takes part in a residence at a labelled home.
	dogfood := residence()
	f.Locate(f.Source, f.Artifact, dogfood, home)
	f.OrganizationParticipation(f.Source, f.Artifact, labelled, dogfood)

	titles := titlesFromStored(t, f)
	texts := func(p eventtitle.Plan) []string {
		var out []string
		for _, s := range p.Parts.Subjects {
			out = append(out, s.Text)
		}
		return out
	}
	if p := byEvent(titles, byLabel); p.Rule != eventtitle.RuleOne || !sameSet(texts(p), []string{"the Smith household"}) {
		t.Fatalf("a label stands in for a missing name: rule %s subjects %v", p.Rule, texts(p))
	}
	if p := byEvent(titles, byName); p.Rule != eventtitle.RuleOne || !sameSet(texts(p), []string{"Acme"}) {
		t.Fatalf("a kept name wins over the label: rule %s subjects %v", p.Rule, texts(p))
	}
	if p := byEvent(titles, pair); p.Rule != eventtitle.RuleCouple || fmt.Sprint(texts(p)) != "[Acme Bolt]" {
		t.Fatalf("two organizations in name order: rule %s subjects %v", p.Rule, texts(p))
	}
	if p := byEvent(titles, atHome); p.Rule != eventtitle.RuleTypeAtPlace || p.Parts.Place != "the home" {
		t.Fatalf("a place's label stands in for a missing toponym: rule %s place %q", p.Rule, p.Parts.Place)
	}
	if p := byEvent(titles, atBare); p.Rule != eventtitle.RuleType {
		t.Fatalf("a place with neither is skipped: rule %s place %q", p.Rule, p.Parts.Place)
	}
	// Labelled and named places are equal candidates: the first by place ref titles.
	wantBoth := "York"
	if home.Ref < york.Ref {
		wantBoth = "the home"
	}
	if p := byEvent(titles, both); p.Rule != eventtitle.RuleTypeAtPlace || p.Parts.Place != wantBoth {
		t.Fatalf("an event at a labelled and a named place: rule %s place %q, want %q", p.Rule, p.Parts.Place, wantBoth)
	}
	if p := byEvent(titles, dogfood); p.Rule != eventtitle.RuleOne || !sameSet(texts(p), []string{"the Smith household"}) {
		t.Fatalf("an organization wins over a labelled place: rule %s subjects %v", p.Rule, texts(p))
	}
}

// Two organizations read in name order on the card, whatever their refs or the
// order they were linked: the graph ref and the record's ref are unrelated.
func TestOrganizationsReadInNameOrder(t *testing.T) {
	f := newFixture(t)
	bolt := f.Organization(f.Source, f.Artifact, "", "Bolt", "")
	acme := f.Organization(f.Source, f.Artifact, "", "acme", "")
	db, err := f.C.DB()
	must(t, err)
	for id, ref := range map[*subjects.Subject]string{&bolt: "COR-0A1B2", &acme: "COR-7XY4Z"} {
		_, err := db.Exec(`UPDATE subjects SET ref = ? WHERE id = ?`, ref, id.ID)
		must(t, err)
	}
	event := f.subject("event", "", f.eventType("residence"))
	f.OrganizationParticipation(f.Source, f.Artifact, bolt, event)
	f.OrganizationParticipation(f.Source, f.Artifact, acme, event)
	for _, title := range titlesFromStored(t, f) {
		if string(title.SubjectID) != string(event.ID) {
			continue
		}
		var got []string
		for _, s := range title.Plan.Parts.Subjects {
			got = append(got, s.Text)
		}
		if title.Plan.Rule != eventtitle.RuleCouple || fmt.Sprint(got) != "[acme Bolt]" {
			t.Fatalf("rule %s subjects %v, want acme then Bolt", title.Plan.Rule, got)
		}
		return
	}
	t.Fatal("event not titled")
}

// Nothing reads the order the Observations arrive in: the same titles, datings
// and named Subjects come from the graph in reverse.
func TestTitlesDoNotReadObservationOrder(t *testing.T) {
	f := newFixture(t)
	toponym := func(v, polarity string) observations.Input {
		return observations.Input{PropertyID: f.Prop("toponym").ID, Scalar: propertymeta.TextScalar(v), Polarity: polarity}
	}
	dated := func(y int) observations.Input {
		return observations.Input{PropertyID: f.Prop("date").ID, Date: datevaluetest.YMD(y, 0, 0)}
	}
	york := f.subject("place", "", toponym("Yorke", observations.PolarityNegative), toponym("York", observations.PolarityPositive), toponym("Eboracum", observations.PolarityPositive))
	event := f.subject("event", "", f.eventType("residence"), dated(1849), dated(1850), dated(1851))
	f.Locate(f.Source, f.Artifact, event, york)

	eg, err := graphfill.EvidenceGraph(f.C.Graph(), evidencegraphstest.SoleGraph(t, f.C, f.Source.ID).ID)
	must(t, err)
	v, err := f.C.Graph().Vocabulary()
	must(t, err)
	reversed := eg
	reversed.Observations = slices.Clone(eg.Observations)
	slices.Reverse(reversed.Observations)

	got, again := grapheventtitles.FromVocabulary(eg, v), grapheventtitles.FromVocabulary(reversed, v)
	if !reflect.DeepEqual(got, again) {
		t.Fatalf("titles differ with the Observations reversed:\n%+v\n%+v", got, again)
	}
	if !reflect.DeepEqual(grapheventtitles.NamedSubjects(eg, v), grapheventtitles.NamedSubjects(reversed, v)) {
		t.Fatal("named Subjects differ with the Observations reversed")
	}
	// The place reads as its lowest-ref positive toponym, the date as its
	// lowest-ref date.
	var wantPlace string
	var lowest *graphcache.EvidenceObservation
	for i, o := range eg.Observations {
		if string(o.SubjectID) == string(york.ID) && o.Polarity == observations.PolarityPositive && (lowest == nil || observations.RefBefore(o.Ref, lowest.Ref)) {
			lowest, wantPlace = &eg.Observations[i], o.Text
		}
	}
	if len(got) != 1 || got[0].Plan.Parts.Place != wantPlace {
		t.Fatalf("place %+v, want %q", got, wantPlace)
	}
	var wantYear int
	lowest = nil
	for i, o := range eg.Observations {
		if string(o.SubjectID) == string(event.ID) && len(o.Date) > 0 && (lowest == nil || observations.RefBefore(o.Ref, lowest.Ref)) {
			lowest = &eg.Observations[i]
		}
	}
	d, err := valuecodec.UnmarshalDate(lowest.Date)
	must(t, err)
	wantYear = *d.StartYear
	if got[0].Dating.Low == nil || *got[0].Dating.Low.StartYear != wantYear {
		t.Fatalf("dating %+v, want year %d", got[0].Dating, wantYear)
	}
}

// A negative toponym never titles a place, even when its ref is the lowest:
// polarity is read before the ref.
func TestNegativeToponymWithLowestRefDoesNotTitle(t *testing.T) {
	f := newFixture(t)
	toponym := func(v, polarity string) observations.Input {
		return observations.Input{PropertyID: f.Prop("toponym").ID, Scalar: propertymeta.TextScalar(v), Polarity: polarity}
	}
	place := f.subject("place", "", toponym("Yorke", observations.PolarityNegative), toponym("York", observations.PolarityPositive))
	event := f.subject("event", "", f.eventType("residence"))
	f.Locate(f.Source, f.Artifact, event, place)
	db, err := f.C.DB()
	must(t, err)
	for text, ref := range map[string]string{"Yorke": "OBS-00001", "York": "OBS-00002"} {
		_, err := db.Exec(`UPDATE observations SET ref = ? WHERE value_text = ?`, ref, text)
		must(t, err)
	}
	eg, err := graphfill.EvidenceGraph(f.C.Graph(), evidencegraphstest.SoleGraph(t, f.C, f.Source.ID).ID)
	must(t, err)
	v, err := f.C.Graph().Vocabulary()
	must(t, err)
	got := grapheventtitles.FromVocabulary(eg, v)
	if len(got) != 1 || got[0].Plan.Parts.Place != "York" {
		t.Fatalf("place %+v, want York", got)
	}
	if !grapheventtitles.NamedSubjects(eg, v)[string(place.ID)] {
		t.Fatal("the place is not a named Subject")
	}
}

func titlesFromStored(t *testing.T, f *fixture) []grapheventtitles.Title {
	t.Helper()
	eg, err := graphfill.EvidenceGraph(f.C.Graph(), evidencegraphstest.SoleGraph(t, f.C, f.Source.ID).ID)
	must(t, err)
	v, err := f.C.Graph().Vocabulary()
	must(t, err)
	return grapheventtitles.FromVocabulary(eg, v)
}

func sameSet(got, want []string) bool {
	if len(got) != len(want) {
		return false
	}
	seen := map[string]int{}
	for _, g := range got {
		seen[g]++
	}
	for _, w := range want {
		if seen[w] == 0 {
			return false
		}
		seen[w]--
	}
	return true
}

func TestNamedSubjects(t *testing.T) {
	f := newFixture(t)
	nameOf := func(form string) observations.Input {
		return observations.Input{PropertyID: f.Prop("name").ID, Name: namevaluetest.Western(form)}
	}
	cases := []struct {
		name string
		kind string
		make func() subjects.Subject
		want bool
	}{
		{"a named person", vocabkey.Person, func() subjects.Subject { return f.Person(f.Source, f.Artifact, "Mary Smith") }, true},
		{"a person with no Observation", vocabkey.Person, func() subjects.Subject { return f.Bare(f.Source, "person") }, false},
		{"a person with only a card label", vocabkey.Person, func() subjects.Subject { return f.Labelled(f.Source, "person", "the mother") }, false},
		{"a person whose name is cited negatively", vocabkey.Person, func() subjects.Subject {
			s := f.Bare(f.Source, "person")
			in := nameOf("Mary Smith")
			in.Polarity = observations.PolarityNegative
			f.Cite(f.Artifact, s, in)
			return s
		}, false},
		{"a place with a toponym", vocabkey.Place, func() subjects.Subject { return f.Place(f.Source, f.Artifact, "Leeds") }, true},
		{"a place whose toponym is cited negatively", vocabkey.Place, func() subjects.Subject {
			s := f.Bare(f.Source, "place")
			f.Cite(f.Artifact, s, observations.Input{PropertyID: f.Prop("toponym").ID, Scalar: propertymeta.TextScalar("Yorke"), Polarity: observations.PolarityNegative})
			return s
		}, false},
		{"a place with a negative toponym before a positive one", vocabkey.Place, func() subjects.Subject {
			s := f.Bare(f.Source, "place")
			f.Cite(f.Artifact, s, observations.Input{PropertyID: f.Prop("toponym").ID, Scalar: propertymeta.TextScalar("Yorke"), Polarity: observations.PolarityNegative},
				observations.Input{PropertyID: f.Prop("toponym").ID, Scalar: propertymeta.TextScalar("York")})
			return s
		}, true},
		{"a place with no toponym", vocabkey.Place, func() subjects.Subject { return f.Bare(f.Source, "place") }, false},
		{"an organization with only a card label", vocabkey.Organization, func() subjects.Subject {
			return f.Organization(f.Source, f.Artifact, "the Smith household", "", "household")
		}, false},
		{"an organization with an organization name", vocabkey.Organization, func() subjects.Subject {
			return f.Organization(f.Source, f.Artifact, "", "Smith household", "")
		}, true},
		{"an event with a name", vocabkey.Event, func() subjects.Subject {
			s := f.Bare(f.Source, "event")
			f.Cite(f.Artifact, s, observations.Input{PropertyID: f.Prop(vocabkey.PropertyEventName).ID, Scalar: propertymeta.TextScalar("The Great Fire")})
			return s
		}, true},
		// An event is named by its event name alone: a type, people or a place
		// compose a title, but Promote still offers a research label (user, 2026-12-05).
		{"an event with a type and no name", vocabkey.Event, func() subjects.Subject { return f.Birth(f.Source, f.Artifact) }, false},
		{"an event with only a card label", vocabkey.Event, func() subjects.Subject { return f.Labelled(f.Source, "event", "the fire") }, false},
		{"an event with nothing", vocabkey.Event, func() subjects.Subject { return f.Bare(f.Source, "event") }, false},
	}
	made := make([]subjects.Subject, len(cases))
	kinds := map[string]bool{}
	for i, tc := range cases {
		made[i] = tc.make()
		kinds[tc.kind] = true
	}
	for _, kind := range vocabkey.PrimaryKinds() {
		if !kinds[kind] {
			t.Errorf("no case for the primary kind %q", kind)
		}
	}
	eg, err := graphfill.EvidenceGraph(f.C.Graph(), evidencegraphstest.SoleGraph(t, f.C, f.Source.ID).ID)
	must(t, err)
	v, err := f.C.Graph().Vocabulary()
	must(t, err)
	named := grapheventtitles.NamedSubjects(eg, v)
	for i, tc := range cases {
		t.Run(tc.name, func(t *testing.T) {
			if got := named[string(made[i].ID)]; got != tc.want {
				t.Errorf("named = %v, want %v", got, tc.want)
			}
		})
	}
}

// A researcher's own Property whose key matches a title Property's ("Toponym"
// is keyed toponym) is an ordinary field: it titles no card and names no
// Subject. Only the provenencia-origin title Property does (user, 2026-12-16).
func TestOnlyProvenenciaTitlePropertiesName(t *testing.T) {
	f := newFixture(t)
	db, err := f.C.DB()
	must(t, err)
	// userProp is a researcher's Property with the label, bound to the kind.
	userProp := func(label, valueType, kind string) properties.Property {
		p, _, err := writes.Run(f.C, writes.Op{Action: "create_property", UserID: userID}, func(tx *database.Tx) (properties.Property, []rowchange.Change, error) {
			return properties.Create(tx, userID, label, valueType, "", "")
		})
		must(t, err)
		_, err = db.Exec(`INSERT INTO subject_type_properties (subject_type_id, property_id, sort_order)
			SELECT id, ?, 98 FROM subject_types WHERE key = ? AND origin = ?`, p.ID, kind, vocabkey.OriginProvenencia)
		must(t, err)
		return p
	}
	userToponym := userProp("Toponym", propertymeta.ValueTypeText, vocabkey.Place)
	userName := userProp("Name", propertymeta.ValueTypeName, vocabkey.Person)
	if userToponym.Key != "toponym" || userName.Key != "name" {
		t.Fatalf("keys %q, %q; want toponym, name", userToponym.Key, userName.Key)
	}
	researcherPlace := f.subject("place", "", observations.Input{PropertyID: userToponym.ID, Scalar: propertymeta.TextScalar("Springfield")})
	builtinPlace := f.subject("place", "", observations.Input{PropertyID: f.Prop("toponym").ID, Scalar: propertymeta.TextScalar("York")})
	researcherPerson := f.subject("person", "", observations.Input{PropertyID: userName.ID, Name: namevaluetest.Western("Ann Field")})
	builtinPerson := f.subject("person", "", observations.Input{PropertyID: f.Prop("name").ID, Name: namevaluetest.Western("Mary Smith")})
	inResearcherPlace := f.subject("event", "", f.eventType("birth"))
	f.Locate(f.Source, f.Artifact, inResearcherPlace, researcherPlace)
	inBuiltinPlace := f.subject("event", "", f.eventType("birth"))
	f.Locate(f.Source, f.Artifact, inBuiltinPlace, builtinPlace)

	eg, err := graphfill.EvidenceGraph(f.C.Graph(), evidencegraphstest.SoleGraph(t, f.C, f.Source.ID).ID)
	must(t, err)
	v, err := f.C.Graph().Vocabulary()
	must(t, err)
	named := grapheventtitles.NamedSubjects(eg, v)
	for _, tc := range []struct {
		name string
		s    subjects.Subject
		want bool
	}{
		{"a place with a researcher's Toponym", researcherPlace, false},
		{"a place with the built-in toponym", builtinPlace, true},
		{"a person with a researcher's Name", researcherPerson, false},
		{"a person with the built-in name", builtinPerson, true},
	} {
		t.Run(tc.name, func(t *testing.T) {
			if got := named[string(tc.s.ID)]; got != tc.want {
				t.Errorf("named = %v, want %v", got, tc.want)
			}
		})
	}
	places := map[string]string{}
	for _, title := range grapheventtitles.FromVocabulary(eg, v) {
		places[string(title.SubjectID)] = title.Plan.Parts.Place
	}
	if got := places[string(inResearcherPlace.ID)]; got == "Springfield" {
		t.Errorf("the event in the researcher's place is titled by its Toponym %q", got)
	}
	if got := places[string(inBuiltinPlace.ID)]; got != "York" {
		t.Errorf("the event in the built-in place has place %q, want York", got)
	}
}
