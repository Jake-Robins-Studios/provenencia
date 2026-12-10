// Package evidencelayertest builds catalogs whose Sources hold people, events,
// places and the bridges between them, for tests of the Evidence layer and the
// packages that read it.
package evidencelayertest

import (
	"database/sql"
	"errors"
	"testing"

	"github.com/Jake-Robins-Studios/provenencia/core/database"
	"github.com/Jake-Robins-Studios/provenencia/core/database/artifacts"
	"github.com/Jake-Robins-Studios/provenencia/core/database/artifacts/artifactstest"
	"github.com/Jake-Robins-Studios/provenencia/core/database/citations"
	"github.com/Jake-Robins-Studios/provenencia/core/database/connect"
	"github.com/Jake-Robins-Studios/provenencia/core/database/effects"
	"github.com/Jake-Robins-Studios/provenencia/core/database/evidencegraphs/evidencegraphstest"
	"github.com/Jake-Robins-Studios/provenencia/core/database/evidencelayer"
	_ "github.com/Jake-Robins-Studios/provenencia/core/database/graphfill"
	"github.com/Jake-Robins-Studios/provenencia/core/database/observations"
	"github.com/Jake-Robins-Studios/provenencia/core/database/properties"
	"github.com/Jake-Robins-Studios/provenencia/core/database/propertyterms"
	"github.com/Jake-Robins-Studios/provenencia/core/database/rowchange"
	"github.com/Jake-Robins-Studios/provenencia/core/database/sources"
	"github.com/Jake-Robins-Studios/provenencia/core/database/sourcetypes"
	"github.com/Jake-Robins-Studios/provenencia/core/database/sourcetypes/sourcetypestest"
	"github.com/Jake-Robins-Studios/provenencia/core/database/subjectpositions"
	"github.com/Jake-Robins-Studios/provenencia/core/database/subjects"
	"github.com/Jake-Robins-Studios/provenencia/core/database/subjects/subjectstest"
	"github.com/Jake-Robins-Studios/provenencia/core/database/subjectvocab/subjectvocabtest"
	"github.com/Jake-Robins-Studios/provenencia/core/database/users"
	"github.com/Jake-Robins-Studios/provenencia/core/datevalue"
	"github.com/Jake-Robins-Studios/provenencia/core/datevalue/datevaluetest"
	"github.com/Jake-Robins-Studios/provenencia/core/depictionvalue/depictionvaluetest"
	"github.com/Jake-Robins-Studios/provenencia/core/namevalue/namevaluetest"
	"github.com/Jake-Robins-Studios/provenencia/core/propertymeta"
	"github.com/Jake-Robins-Studios/provenencia/core/ref"
	"github.com/Jake-Robins-Studios/provenencia/core/vocabkey"
	"github.com/Jake-Robins-Studios/provenencia/core/writes"
)

// UserID is the user every Records catalog is created for.
var UserID = []byte{1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16}

// Locator is the citation locator every Records citation uses.
const Locator = depictionvaluetest.Locator

// Records is a catalog with one Source and its Artifact, and the builders for
// the Subjects, Observations and bridges cited on any Source in it.
type Records struct {
	T        testing.TB
	C        *database.Catalog
	Source   sources.Source
	Artifact artifacts.Artifact
	// Reported is the SummaryDeps of the last write a Records helper made.
	Reported [][]byte
	// Effects is everything the last write a Records helper made reported: the
	// Handles it moved as well as the SummaryDeps in Reported.
	Effects effects.Set
	y       int64
}

// run is writes.Run with the action, recording the write's SummaryDeps in
// r.Reported and its Effects in r.Effects.
func run[T any](r *Records, action string, fn func(tx *database.Tx) (T, []rowchange.Change, error)) T {
	r.T.Helper()
	v, res, err := writes.Run(r.C, writes.Op{Action: action, UserID: UserID}, fn)
	Must(r.T, err)
	r.Reported = res.Effects.SummaryDeps
	r.Effects = res.Effects
	return v
}

// Run makes one write of the action through writes.RunChanges, as the app does, and
// returns the handles it reported as moved (Result.Effects.SummaryDeps).
func (r *Records) Run(action string, fn func(tx *database.Tx) ([]rowchange.Change, error)) [][]byte {
	r.T.Helper()
	res, err := writes.RunChanges(r.C, writes.Op{Action: action, UserID: UserID}, fn)
	Must(r.T, err)
	r.Reported = res.Effects.SummaryDeps
	r.Effects = res.Effects
	return r.Reported
}

// Must fails the test on err.
func Must(t testing.TB, err error) {
	t.Helper()
	if err != nil {
		t.Fatal(err)
	}
}

// New is a fresh catalog with the user, the seeded vocabulary, and one Source
// ("Register") with one Artifact ("Scan").
func New(t testing.TB) *Records {
	t.Helper()
	c, err := database.Create(t.TempDir(), "t.provenencia")
	Must(t, err)
	t.Cleanup(func() { _ = c.Close() })
	Must(t, subjectvocabtest.Install(c))
	return Open(t, c)
}

// Open is Records on a catalog that already exists, such as a project's; the
// catalog must hold the seeded vocabulary. It upserts UserID beside any user
// the catalog has, creates the Source ("Register") and its Artifact ("Scan"),
// and registers no close: the caller owns c.
func Open(t testing.TB, c *database.Catalog) *Records {
	t.Helper()
	r, err := ref.Mint(ref.PrefixUser)
	Must(t, err)
	Must(t, users.Upsert(c, UserID, "Tester", r))
	typeID, err := sourcetypestest.Upsert(c, sourcetypes.Type{Key: "book", Origin: vocabkey.OriginProvenencia, Label: "Book"})
	Must(t, err)
	src, _, err := writes.Run(c, writes.Op{Action: "create_source", UserID: UserID}, func(tx *database.Tx) (sources.Source, []rowchange.Change, error) {
		return sources.Create(tx, UserID, sources.CreateInput{SourceTypeID: typeID, Title: "Register"})
	})
	Must(t, err)
	art, err := artifactstest.Create(c, UserID, artifacts.CreateInput{SourceID: src.ID, Label: "Scan"})
	Must(t, err)
	return &Records{T: t, C: c, Source: src, Artifact: art}
}

// NewSource is another Source in the catalog, with one Artifact.
func (r *Records) NewSource(title string) (sources.Source, artifacts.Artifact) {
	r.T.Helper()
	typeID, err := sourcetypestest.Upsert(r.C, sourcetypes.Type{Key: "book", Origin: vocabkey.OriginProvenencia, Label: "Book"})
	Must(r.T, err)
	src, _, err := writes.Run(r.C, writes.Op{Action: "create_source", UserID: UserID}, func(tx *database.Tx) (sources.Source, []rowchange.Change, error) {
		return sources.Create(tx, UserID, sources.CreateInput{SourceTypeID: typeID, Title: title})
	})
	Must(r.T, err)
	art, err := artifactstest.Create(r.C, UserID, artifacts.CreateInput{SourceID: src.ID, Label: "Scan"})
	Must(r.T, err)
	return src, art
}

// Prop is the product Property with the key.
func (r *Records) Prop(key string) properties.Property {
	r.T.Helper()
	p, err := properties.Lookup(r.C, key, vocabkey.OriginProvenencia)
	Must(r.T, err)
	return p
}

// Term is the product term of the Property with the key, else the
// researcher's.
func (r *Records) Term(propKey, termKey string) propertyterms.Term {
	r.T.Helper()
	propID := r.Prop(propKey).ID
	t, err := propertyterms.Lookup(r.C, propID, termKey, vocabkey.OriginProvenencia)
	if errors.Is(err, sql.ErrNoRows) {
		t, err = propertyterms.Lookup(r.C, propID, termKey, vocabkey.OriginUser)
	}
	Must(r.T, err)
	return t
}

// UserTerm adds a researcher's own term with the label to the Property, as
// "Add custom term" does; its key is the label in kebab case.
func (r *Records) UserTerm(propKey, label string) propertyterms.Term {
	r.T.Helper()
	propID := r.Prop(propKey).ID
	t, _, err := writes.Run(r.C, writes.Op{Action: "create_property_term", UserID: UserID}, func(tx *database.Tx) (propertyterms.Term, []rowchange.Change, error) {
		return propertyterms.Create(tx, UserID, propID, label, "")
	})
	Must(r.T, err)
	return t
}

// Bare is a Subject of the kind on src's Evidence graph, with no Observation,
// placed below the last one.
func (r *Records) Bare(src sources.Source, kind string) subjects.Subject {
	r.T.Helper()
	return r.Labelled(src, kind, "")
}

// Labelled is Bare with a label.
func (r *Records) Labelled(src sources.Source, kind, label string) subjects.Subject {
	r.T.Helper()
	s := subjectstest.On(r.T, r.C, UserID, r.Graph(src), kind, label)
	_, err := writes.Call(r.C, writes.Op{}, func(tx *database.Tx) (subjectpositions.Position, []rowchange.Change, error) {
		return subjectpositions.Set(tx, s.ID, 0, r.y)
	})
	Must(r.T, err)
	r.y += 2
	return s
}

// Cite records the Observations on the Subject, cited on art.
func (r *Records) Cite(art artifacts.Artifact, s subjects.Subject, in ...observations.Input) {
	r.T.Helper()
	for i := range in {
		in[i].SubjectID = s.ID
	}
	run(r, "create_citation_with_observations", func(tx *database.Tx) (citations.CreateResult, []rowchange.Change, error) {
		return citations.CreateWithObservations(tx, UserID, citations.CreateInput{ArtifactID: art.ID, GraphID: s.GraphID, LocatorJSON: Locator}, in)
	})
}

// Person is a person named name.
func (r *Records) Person(src sources.Source, art artifacts.Artifact, name string) subjects.Subject {
	r.T.Helper()
	s := r.Bare(src, "person")
	r.Cite(art, s, observations.Input{
		PropertyID: r.Prop("name").ID, Name: namevaluetest.Western(name),
	})
	return s
}

// Birth is an event cited as a birth, with no date.
func (r *Records) Birth(src sources.Source, art artifacts.Artifact) subjects.Subject {
	r.T.Helper()
	s := r.Bare(src, "event")
	r.Cite(art, s, observations.Input{
		PropertyID: r.Prop("event_type").ID, ValueTermID: r.Term("event_type", "birth").ID,
	})
	return s
}

// Place is a place with the toponym name.
func (r *Records) Place(src sources.Source, art artifacts.Artifact, name string) subjects.Subject {
	r.T.Helper()
	s := r.Bare(src, "place")
	r.Cite(art, s, observations.Input{
		PropertyID: r.Prop("toponym").ID, Scalar: propertymeta.TextScalar(name),
	})
	return s
}

// bridge cites the bridge Subject of the type key from from to to on art, with
// the Observations, and returns it.
func (r *Records) bridge(art artifacts.Artifact, key string, from, to subjects.Subject, obs ...observations.Input) subjects.Subject {
	r.T.Helper()
	res := run(r, "create_cited_bridge", func(tx *database.Tx) (connect.Result, []rowchange.Change, error) {
		return connect.CreateCitedBridge(tx, UserID, connect.CreateInput{
			FromSubjectID: from.ID, ToSubjectID: to.ID, BridgeTypeKey: key,
			Citation:     citations.CreateInput{ArtifactID: art.ID, LocatorJSON: Locator},
			Observations: obs,
		})
	})
	return res.Subject
}

// Participation cites person as taking part in event, in role, and returns the
// bridge Subject.
func (r *Records) Participation(src sources.Source, art artifacts.Artifact, person, event subjects.Subject, role string) subjects.Subject {
	r.T.Helper()
	return r.bridge(art, "participation", person, event,
		observations.Input{PropertyID: r.Prop("person").ID, ValueSubjectID: person.ID},
		observations.Input{PropertyID: r.Prop("event").ID, ValueSubjectID: event.ID},
		observations.Input{PropertyID: r.Prop("role").ID, ValueTermID: r.Term("role", role).ID})
}

// Locate cites event as taking place at place, and returns the bridge Subject.
func (r *Records) Locate(src sources.Source, art artifacts.Artifact, event, place subjects.Subject) subjects.Subject {
	r.T.Helper()
	return r.bridge(art, "location", event, place,
		observations.Input{PropertyID: r.Prop("event").ID, ValueSubjectID: event.ID},
		observations.Input{PropertyID: r.Prop("place").ID, ValueSubjectID: place.ID})
}

// PlaceRel cites from as a kind of place relationship to to.
func (r *Records) PlaceRel(src sources.Source, art artifacts.Artifact, from, to subjects.Subject, kind string) subjects.Subject {
	r.T.Helper()
	return r.bridge(art, "place_relationship", from, to,
		observations.Input{PropertyID: r.Prop("from").ID, ValueSubjectID: from.ID},
		observations.Input{PropertyID: r.Prop("to").ID, ValueSubjectID: to.ID},
		observations.Input{PropertyID: r.Prop("place_relationship_type").ID, ValueTermID: r.Term("place_relationship_type", kind).ID})
}

// Relationship cites "person is typ of related" on src.
func (r *Records) Relationship(src sources.Source, art artifacts.Artifact, person, related subjects.Subject, typ string) subjects.Subject {
	r.T.Helper()
	return r.bridge(art, "relationship", person, related,
		observations.Input{PropertyID: r.Prop("person").ID, ValueSubjectID: person.ID},
		observations.Input{PropertyID: r.Prop("related_to").ID, ValueSubjectID: related.ID},
		observations.Input{PropertyID: r.Prop("relationship_type").ID, ValueTermID: r.Term("relationship_type", typ).ID})
}

// Organization is an organization with the label, cited as named name and of
// type typ; an empty label, name or typ sets or cites nothing.
func (r *Records) Organization(src sources.Source, art artifacts.Artifact, label, name, typ string) subjects.Subject {
	r.T.Helper()
	s := r.Labelled(src, "organization", label)
	var in []observations.Input
	if name != "" {
		in = append(in, observations.Input{PropertyID: r.Prop("organization_name").ID, Scalar: propertymeta.TextScalar(name)})
	}
	if typ != "" {
		in = append(in, observations.Input{PropertyID: r.Prop("organization_type").ID, ValueTermID: r.Term("organization_type", typ).ID})
	}
	if len(in) > 0 {
		r.Cite(art, s, in...)
	}
	return s
}

// Membership cites person as belonging to org in role, and returns the bridge
// Subject.
func (r *Records) Membership(src sources.Source, art artifacts.Artifact, person, org subjects.Subject, role string) subjects.Subject {
	r.T.Helper()
	return r.bridge(art, "organization_membership", person, org,
		observations.Input{PropertyID: r.Prop("person").ID, ValueSubjectID: person.ID},
		observations.Input{PropertyID: r.Prop("organization").ID, ValueSubjectID: org.ID},
		observations.Input{PropertyID: r.Prop("membership_role").ID, ValueTermID: r.Term("membership_role", role).ID})
}

// OrganizationParticipation cites org as taking part in event, and returns the
// bridge Subject.
func (r *Records) OrganizationParticipation(src sources.Source, art artifacts.Artifact, org, event subjects.Subject) subjects.Subject {
	r.T.Helper()
	return r.bridge(art, "organization_participation", org, event,
		observations.Input{PropertyID: r.Prop("organization").ID, ValueSubjectID: org.ID},
		observations.Input{PropertyID: r.Prop("event").ID, ValueSubjectID: event.ID})
}

// SexOnly is a person whose record gives no name, only a sex at birth.
func (r *Records) SexOnly(src sources.Source, art artifacts.Artifact, sex string) subjects.Subject {
	r.T.Helper()
	s := r.Bare(src, "person")
	r.Cite(art, s, observations.Input{
		PropertyID: r.Prop("sex_at_birth").ID, ValueTermID: r.Term("sex_at_birth", sex).ID,
	})
	return s
}

// Graph is the one Evidence graph of src. Call it outside a write closure.
func (r *Records) Graph(src sources.Source) []byte {
	r.T.Helper()
	return evidencegraphstest.SoleGraph(r.T, r.C, src.ID).ID
}

// Layer is the Evidence layer of the graph: the held one, or one built.
func (r *Records) Layer(graph []byte) evidencelayer.Layer {
	r.T.Helper()
	layer, err := evidencelayer.Load(r.C.Graph(), graph)
	Must(r.T, err)
	return layer
}

// DatedOn is an event cited as an event type on a date (m and d 0 for a year).
func (r *Records) DatedOn(src sources.Source, art artifacts.Artifact, eventType string, y, m, d int) subjects.Subject {
	r.T.Helper()
	return r.EventOn(src, art, eventType, datevaluetest.YMD(y, m, d))
}

// Marriage is a marriage event cited in src with a and b as its participants,
// each in role.
func (r *Records) Marriage(src sources.Source, art artifacts.Artifact, a, b subjects.Subject, role string) subjects.Subject {
	m := r.EventOn(src, art, "marriage", nil)
	r.Participation(src, art, a, m, role)
	r.Participation(src, art, b, m, role)
	return m
}

// EventOn is an event cited as an event type, on a date when d is not nil.
func (r *Records) EventOn(src sources.Source, art artifacts.Artifact, eventType string, d *datevalue.Value) subjects.Subject {
	r.T.Helper()
	s := r.Bare(src, "event")
	in := []observations.Input{{PropertyID: r.Prop("event_type").ID, ValueTermID: r.Term("event_type", eventType).ID}}
	if d != nil {
		in = append(in, observations.Input{PropertyID: r.Prop("date").ID, Date: d})
	}
	r.Cite(art, s, in...)
	return s
}

// DatedBirth is an event cited as a birth in a year.
func (r *Records) DatedBirth(src sources.Source, art artifacts.Artifact, y int) subjects.Subject {
	r.T.Helper()
	return r.DatedOn(src, art, "birth", y, 0, 0)
}
