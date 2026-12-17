package conclusiondetails_test

import (
	"bytes"
	"errors"
	"fmt"
	"reflect"
	"slices"
	"strings"
	"testing"

	"github.com/Jake-Robins-Studios/provenencia/core/autoreconcile"
	"github.com/Jake-Robins-Studios/provenencia/core/database"
	"github.com/Jake-Robins-Studios/provenencia/core/database/artifacts"
	"github.com/Jake-Robins-Studios/provenencia/core/database/artifacts/artifactstest"
	"github.com/Jake-Robins-Studios/provenencia/core/database/canonicalentities"
	"github.com/Jake-Robins-Studios/provenencia/core/database/citations"
	"github.com/Jake-Robins-Studios/provenencia/core/database/conclusiondetails"
	"github.com/Jake-Robins-Studios/provenencia/core/database/conclusionsummaries"
	"github.com/Jake-Robins-Studios/provenencia/core/database/databasetest"
	"github.com/Jake-Robins-Studios/provenencia/core/database/evidencegraphs"
	"github.com/Jake-Robins-Studios/provenencia/core/database/evidencegraphs/evidencegraphstest"
	"github.com/Jake-Robins-Studios/provenencia/core/database/evidencelayer/evidencelayertest"
	"github.com/Jake-Robins-Studios/provenencia/core/database/metadatafields"
	"github.com/Jake-Robins-Studios/provenencia/core/database/observations"
	"github.com/Jake-Robins-Studios/provenencia/core/database/observations/observationstest"
	"github.com/Jake-Robins-Studios/provenencia/core/database/promote"
	"github.com/Jake-Robins-Studios/provenencia/core/database/promote/promotetest"
	"github.com/Jake-Robins-Studios/provenencia/core/database/properties"
	"github.com/Jake-Robins-Studios/provenencia/core/database/properties/propertiestest"
	"github.com/Jake-Robins-Studios/provenencia/core/database/rowchange"
	"github.com/Jake-Robins-Studios/provenencia/core/database/sourcecredibility"
	"github.com/Jake-Robins-Studios/provenencia/core/database/sourcecredibilitygrades"
	"github.com/Jake-Robins-Studios/provenencia/core/database/sourcecredibilitygrades/sourcecredibilitygradestest"
	"github.com/Jake-Robins-Studios/provenencia/core/database/sourcemetadata"
	"github.com/Jake-Robins-Studios/provenencia/core/database/sources"
	"github.com/Jake-Robins-Studios/provenencia/core/database/sourcevocab/sourcevocabtest"
	"github.com/Jake-Robins-Studios/provenencia/core/database/subjects"
	"github.com/Jake-Robins-Studios/provenencia/core/database/subjects/subjectstest"
	"github.com/Jake-Robins-Studios/provenencia/core/database/subjecttypes"
	"github.com/Jake-Robins-Studios/provenencia/core/datevalue"
	"github.com/Jake-Robins-Studios/provenencia/core/datevalue/datevaluetest"
	"github.com/Jake-Robins-Studios/provenencia/core/namevalue"
	"github.com/Jake-Robins-Studios/provenencia/core/perftest"
	"github.com/Jake-Robins-Studios/provenencia/core/propertymeta"
	"github.com/Jake-Robins-Studios/provenencia/core/vocabkey"
	"github.com/Jake-Robins-Studios/provenencia/core/writes"
)

var userID = evidencelayertest.UserID

const locator = evidencelayertest.Locator

type fixture struct {
	*evidencelayertest.Records
	arts   map[string]artifacts.Artifact
	person subjecttypes.Type
	name   properties.Property
	sex    properties.Property
	date   properties.Property
	asOf   properties.Property
}

func must(t testing.TB, err error) {
	t.Helper()
	if err != nil {
		t.Fatal(err)
	}
}

func newFixture(t *testing.T) *fixture {
	t.Helper()
	r := evidencelayertest.New(t)
	c := r.C
	must(t, sourcecredibilitygradestest.Install(c))
	f := &fixture{Records: r, arts: map[string]artifacts.Artifact{}}
	var err error
	f.person, err = subjecttypes.Lookup(c, "person", vocabkey.OriginProvenencia)
	must(t, err)
	f.name, err = properties.Lookup(c, "name", vocabkey.OriginProvenencia)
	must(t, err)
	f.sex, err = properties.Lookup(c, "sex_at_birth", vocabkey.OriginProvenencia)
	must(t, err)
	f.date, err = properties.Lookup(c, "date", vocabkey.OriginProvenencia)
	must(t, err)
	f.asOf, err = properties.Lookup(c, "as_of", vocabkey.OriginProvenencia)
	must(t, err)
	return f
}

// source is another Source, with its Artifact kept for cite.
func (f *fixture) source(title string) sources.Source {
	f.T.Helper()
	src, art := f.NewSource(title)
	f.arts[string(src.ID)] = art
	return src
}

func (f *fixture) personOn(src sources.Source) subjects.Subject {
	f.T.Helper()
	return f.subjectOn(src, "person")
}

func (f *fixture) subjectOn(src sources.Source, kind string) subjects.Subject {
	f.T.Helper()
	ty, err := subjecttypes.Lookup(f.C, kind, vocabkey.OriginProvenencia)
	must(f.T, err)
	graph := evidencegraphstest.SoleGraph(f.T, f.C, src.ID).ID
	return subjectstest.OfType(f.T, f.C, userID, graph, ty.ID, "")
}

// name files a name Observation from "type=value|…" parts (or "form:…").
func (f *fixture) cite(s subjects.Subject, in observations.Input) observations.Observation {
	f.T.Helper()
	res, _, err := observationstest.Cite(f.C, userID, s.GraphID, f.arts[string(s.SourceID)].ID, locator, []observations.Input{in}...)
	must(f.T, err)
	return res.Observations[0]
}

func (f *fixture) nameIn(s subjects.Subject, spec string) observations.Input {
	v := &namevalue.Value{}
	if form, ok := strings.CutPrefix(spec, "form:"); ok {
		v.Form = form
	} else {
		var words []string
		for i, item := range strings.Split(spec, "|") {
			typ, val, _ := strings.Cut(item, "=")
			v.Parts = append(v.Parts, namevalue.Part{Idx: i, Type: typ, Value: val})
			words = append(words, val)
		}
		v.Form = strings.Join(words, " ")
	}
	return observations.Input{SubjectID: s.ID, PropertyID: f.name.ID, Name: v}
}

func (f *fixture) promote(s subjects.Subject, onto []byte) []byte {
	f.T.Helper()
	res := promotetest.Save(f.T, f.C, userID, promote.Input{SubjectID: s.ID, EntityID: onto})
	return res.Entity.ID
}

func (f *fixture) detail(h []byte) conclusiondetails.Detail {
	f.T.Helper()
	d, err := conclusiondetails.ForEntity(f.C, h, f.C.Graph().NoPageInputs())
	must(f.T, err)
	return d
}

func field(d conclusiondetails.Detail, key string) conclusiondetails.Field {
	for _, f := range d.Fields {
		if f.PropertyKey == key {
			return f
		}
	}
	panic("no field " + key)
}

func outcomeOf(f conclusiondetails.Field, obsID []byte) conclusiondetails.Outcome {
	for _, o := range f.Outcomes {
		if bytes.Equal(o.ObservationID, obsID) {
			return o
		}
	}
	panic("no outcome")
}

func TestForEntity(t *testing.T) {
	f := newFixture(t)
	register, census, bible := f.source("Register"), f.source("Census"), f.source("Bible")
	a, b, c := f.personOn(register), f.personOn(census), f.personOn(bible)
	initial := f.cite(a, f.nameIn(a, "given=J.|surname=Robins"))
	full := f.cite(b, f.nameIn(b, "given=James|surname=Robins"))
	misspelt := f.cite(c, f.nameIn(c, "given=James|surname=Robbins"))
	bare := f.cite(a, f.nameIn(a, "form:James Robins"))
	h := f.promote(a, nil)
	f.promote(b, h)
	f.promote(c, h)

	d := f.detail(h)
	if !bytes.Equal(d.Entity.ID, h) || d.MemberCount != 3 {
		t.Fatalf("entity %+v, %d members", d.Entity, d.MemberCount)
	}
	name := field(d, "name")
	if name.State != autoreconcile.StateMerged || name.ValueType != propertymeta.ValueTypeName || name.Label == "" {
		t.Fatalf("name field %+v", name)
	}
	if len(name.Values) != 2 || !name.Values[0].Displayed() || name.Values[0].Support != 2 ||
		name.Values[0].Value.Name.Form != "James Robins" || name.Values[1].Reason != "outvoted" {
		t.Fatalf("name values %+v", name.Values)
	}

	if o := outcomeOf(name, initial.ID); o.Reason != "folded" || o.ValueRank != 1 || o.SourceTitle != "Register" ||
		o.Recorded.Name == nil || o.Recorded.Name.Form != "J. Robins" || o.ObservationRef == "" || o.SubjectRef == "" {
		t.Fatalf("folded outcome %+v", o)
	}
	if o := outcomeOf(name, full.ID); o.Reason != "kept" || o.ValueRank != 1 || o.SourceTitle != "Census" ||
		len(o.ArtifactID) != 16 || o.Vote != (autoreconcile.Vote{}) {
		t.Fatalf("kept outcome %+v", o)
	}
	// Robins from the Register and the Census beat the Bible's Robbins.
	if o := outcomeOf(name, misspelt.ID); o.Reason != "outvoted" || o.ValueRank != 2 || o.Vote != (autoreconcile.Vote{Support: 2, Of: 3}) {
		t.Fatalf("outvoted outcome %+v", o)
	}
	if o := outcomeOf(name, bare.ID); o.Reason != "no_evidence" || o.ValueRank != 0 || o.Recorded.Name == nil || o.Recorded.Name.Form != "James Robins" {
		t.Fatalf("no-evidence outcome %+v", o)
	}
	// Outcomes are ordered by the value they count under; no value last.
	if last := name.Outcomes[len(name.Outcomes)-1]; last.ValueRank != 0 {
		t.Fatalf("outcome order %+v", name.Outcomes)
	}

	// Only Properties the records speak to: sex at birth is bound to Person
	// but nobody recorded it, so it isn't read.
	if len(d.Fields) != 1 || d.Fields[0].PropertyKey != "name" {
		t.Fatalf("fields %+v", d.Fields)
	}
}

// The citation line's parts come with each outcome: the Artifact and Citation
// labels, the Citation locator's file page and the Citation's own Page value.
func TestForEntityCitationParts(t *testing.T) {
	f := newFixture(t)
	must(t, sourcevocabtest.Install(f.C))
	src := f.source("Register of Baptisms")
	art, err := artifactstest.Create(f.C, userID, artifacts.CreateInput{SourceID: src.ID, Label: "Vol. 3"})
	must(t, err)
	a := f.personOn(src)
	res, err := writes.Call(f.C, writes.Op{Action: "create_citation_with_observations", UserID: userID}, func(tx *database.Tx) (citations.CreateResult, []rowchange.Change, error) {
		return citations.CreateWithObservations(tx, userID, citations.CreateInput{
			GraphID: a.GraphID, ArtifactID: art.ID, Label: "Baptism of Ada",
			LocatorJSON: `{"version":1,"selectors":[{"type":"page","artifact_page":37}]}`,
		}, []observations.Input{f.nameIn(a, "given=Ada|surname=Lovelace")})
	})
	must(t, err)
	h := f.promote(a, nil)
	o := outcomeOf(field(f.detail(h), "name"), res.Observations[0].ID)
	if o.ArtifactLabel != "Vol. 3" || o.CitationLabel != "Baptism of Ada" || o.ArtifactPage != 37 || o.PageLabel != "" {
		t.Fatalf("citation parts %+v", o)
	}

	page, err := metadatafields.Lookup(f.C, vocabkey.FieldPage, vocabkey.OriginProvenencia)
	must(t, err)
	owner := sourcemetadata.Owner{Level: vocabkey.LevelCitation, ID: res.Citation.ID}
	f.Run("update_metadata", func(tx *database.Tx) ([]rowchange.Change, error) {
		_, ch, err := sourcemetadata.Set(tx, userID, owner, sourcemetadata.Input{FieldID: page.ID, ValueText: "23"})
		return ch, err
	})
	o = outcomeOf(field(f.detail(h), "name"), res.Observations[0].ID)
	if o.PageLabel != "23" {
		t.Fatalf("own Page: page label %q, want 23", o.PageLabel)
	}

	// With the page field gone no page is read. The seeded formats read the
	// field, so they are emptied first; the field's value is released with it.
	f.Run("delete_metadata_field", func(tx *database.Tx) ([]rowchange.Change, error) {
		if _, err := tx.Exec(`UPDATE source_types SET citation_full = NULL, citation_short = NULL, citation_list = NULL`); err != nil {
			return nil, err
		}
		cleared, err := sourcemetadata.Clear(tx, userID, owner, page.ID)
		if err != nil {
			return nil, err
		}
		deleted, err := metadatafields.Delete(tx, userID, page.ID)
		return append(cleared, deleted...), err
	})
	o = outcomeOf(field(f.detail(h), "name"), res.Observations[0].ID)
	if o.PageLabel != "" {
		t.Fatalf("after the page field is deleted: page label %q, want none", o.PageLabel)
	}
}

// TestForEntityAfterCitationEdit: a Citation's label, page and uncertainty
// reach the record, and the records tier passes Verify after the edit.
func TestForEntityAfterCitationEdit(t *testing.T) {
	t.Setenv("PROVENENCIA_GRAPH_VERIFY", "1")
	f := newFixture(t)
	src := f.source("Register of Baptisms")
	a := f.personOn(src)
	in := f.nameIn(a, "given=Ada|surname=Lovelace")
	res, err := writes.Call(f.C, writes.Op{Action: "create_citation_with_observations", UserID: userID}, func(tx *database.Tx) (citations.CreateResult, []rowchange.Change, error) {
		return citations.CreateWithObservations(tx, userID, citations.CreateInput{
			GraphID: a.GraphID, ArtifactID: f.arts[string(src.ID)].ID, Label: "Baptism of Ada",
			LocatorJSON: `{"version":1,"selectors":[{"type":"page","artifact_page":37}]}`,
		}, []observations.Input{in})
	})
	must(t, err)
	h := f.promote(a, nil)
	obsID := res.Observations[0].ID
	o := outcomeOf(field(f.detail(h), "name"), obsID)
	if o.CitationLabel != "Baptism of Ada" || o.ArtifactPage != 37 || o.Provenance.Uncertain {
		t.Fatalf("before: %+v", o)
	}
	f.Run("update_citation", func(tx *database.Tx) ([]rowchange.Change, error) {
		_, ch, err := citations.Update(tx, userID, res.Citation.ID, citations.CitationFieldsInput{
			Label: "Baptism of Ada Lovelace", TranscriptionUncertain: true,
			LocatorJSON: `{"version":1,"selectors":[{"type":"page","artifact_page":38}]}`,
		})
		return ch, err
	})
	o = outcomeOf(field(f.detail(h), "name"), obsID)
	if o.CitationLabel != "Baptism of Ada Lovelace" || o.ArtifactPage != 38 || !o.Provenance.Uncertain {
		t.Fatalf("after: %+v", o)
	}
}

// Go decides which displayed value each record counts under: kept and folded
// records of a displayed value, and no other.
func TestForEntityGroupsOutcomesByShownValue(t *testing.T) {
	f := newFixture(t)
	register, census, bible := f.source("Register"), f.source("Census"), f.source("Bible")
	a, b, c := f.personOn(register), f.personOn(census), f.personOn(bible)
	initial := f.cite(a, f.nameIn(a, "given=J.|surname=Robins"))
	full := f.cite(b, f.nameIn(b, "given=James|surname=Robins"))
	misspelt := f.cite(c, f.nameIn(c, "given=James|surname=Robbins"))
	bare := f.cite(a, f.nameIn(a, "form:James Robins"))
	h := f.promote(a, nil)
	f.promote(b, h)
	f.promote(c, h)

	name := field(f.detail(h), "name")
	for _, want := range []struct {
		id        []byte
		reason    string
		groupRank int
	}{{initial.ID, "folded", 1}, {full.ID, "kept", 1}, {misspelt.ID, "outvoted", 0}, {bare.ID, "no_evidence", 0}} {
		if o := outcomeOf(name, want.id); o.Reason != want.reason || o.GroupRank != want.groupRank {
			t.Fatalf("outcome %+v, want %s under %d", o, want.reason, want.groupRank)
		}
	}
	if len(name.Outcomes) != 4 {
		t.Fatalf("outcomes %+v", name.Outcomes)
	}
	// Kept and folded by Observation id, then the outvoted, then no evidence.
	first, second := initial.ID, full.ID
	if bytes.Compare(first, second) > 0 {
		first, second = second, first
	}
	for i, id := range [][]byte{first, second, misspelt.ID, bare.ID} {
		if !bytes.Equal(name.Outcomes[i].ObservationID, id) {
			t.Fatalf("outcome %d is %+v", i, name.Outcomes[i])
		}
	}
}

// A field appears once a record speaks to it, in the kind's binding order.
func TestForEntityFieldsFollowTheRecords(t *testing.T) {
	f := newFixture(t)
	a, b := f.personOn(f.source("Register")), f.personOn(f.source("Census"))
	f.cite(a, observations.Input{SubjectID: a.ID, PropertyID: f.sex.ID, ValueTermID: f.Term("sex_at_birth", "male").ID})
	f.cite(a, f.nameIn(a, "given=James|surname=Robins"))
	h := f.promote(a, nil)
	if d := f.detail(h); len(d.Fields) != 2 || d.Fields[0].PropertyKey != "name" || d.Fields[1].PropertyKey != "sex_at_birth" {
		t.Fatalf("binding order %+v", d.Fields)
	}

	// Another Person with no sex recorded has no sex field.
	f.cite(b, f.nameIn(b, "given=James|surname=Robins"))
	g := f.promote(b, nil)
	if d := f.detail(g); len(d.Fields) != 1 {
		t.Fatalf("no sex recorded: %+v", d.Fields)
	}
}

// The Person page lists likenesses apart from its fields, earliest first.
func TestForEntityPictures(t *testing.T) {
	f := newFixture(t)
	register, census := f.source("Register"), f.source("Census")
	a, b := f.personOn(register), f.personOn(census)
	f.cite(a, f.nameIn(a, "given=James|surname=Robins"))
	oa := observationstest.SaveLikeness(t, f.C, userID, register.ID, a.ID, 100)
	ob := observationstest.SaveLikeness(t, f.C, userID, census.ID, b.ID, 200)
	h := f.promote(a, nil)
	f.promote(b, h)
	d := f.detail(h)
	if len(d.Fields) != 1 || d.Fields[0].PropertyKey != "name" {
		t.Fatalf("fields %+v", d.Fields)
	}
	if len(d.Pictures) != 2 {
		t.Fatalf("pictures %+v", d.Pictures)
	}
	first := d.Pictures[0]
	if first.Record.SourceTitle != "Register" || !bytes.Equal(first.Record.ObservationID, oa.ID) ||
		!bytes.Equal(first.Record.CitationID, oa.CitationID) || len(first.ImageFileID) != 16 {
		t.Fatalf("first %+v", first)
	}
	if !bytes.Equal(d.Pictures[1].Record.ObservationID, ob.ID) || d.Pictures[1].Record.SourceTitle != "Census" {
		t.Fatalf("second %+v", d.Pictures[1])
	}
	// The lead record carries the region as stored and the Artifact's File.
	db, err := f.C.DB()
	must(t, err)
	var region string
	must(t, db.QueryRow(`SELECT dv.region_json FROM observations o
		JOIN depiction_values dv ON dv.id = o.value_depiction_id WHERE o.id = ?`, oa.ID).Scan(&region))
	art, err := artifacts.Get(f.C, first.Record.ArtifactID)
	must(t, err)
	if dep := first.Record.Recorded.Depiction; dep == nil || region == "" || dep.RegionJSON != region {
		t.Fatalf("recorded depiction %+v, want region %q", dep, region)
	}
	if len(art.FileID) != 16 || !bytes.Equal(first.Record.ArtifactFileID, art.FileID) {
		t.Fatalf("artifact file %x, want %x", first.Record.ArtifactFileID, art.FileID)
	}
	for _, o := range d.Fields[0].Outcomes {
		if o.Recorded.Depiction != nil {
			t.Fatalf("a name outcome carries a depiction: %+v", o.Recorded.Depiction)
		}
	}
	if d.Pictures[0].Preferred || d.Pictures[1].Preferred {
		t.Fatalf("preferred before a choice: %+v", d.Pictures)
	}
	if !d.Pictures[0].Leads || d.Pictures[1].Leads {
		t.Fatalf("leads before a choice: %+v", d.Pictures)
	}
	_, err = writes.RunChanges(f.C, writes.Op{Action: "set_preferred_likeness", UserID: userID}, func(tx *database.Tx) ([]rowchange.Change, error) {
		return canonicalentities.SetPreferredLikeness(tx, userID, h, ob.ID)
	})
	must(t, err)
	d = f.detail(h)
	if len(d.Pictures) != 2 || d.Pictures[0].Preferred || !d.Pictures[1].Preferred {
		t.Fatalf("after choosing B: %+v", d.Pictures)
	}
	if d.Pictures[0].Leads || !d.Pictures[1].Leads {
		t.Fatalf("leads after choosing B: %+v", d.Pictures)
	}

	only := newFixture(t)
	n := only.personOn(only.source("Register"))
	only.cite(n, only.nameIn(n, "given=Ann"))
	if got := only.detail(only.promote(n, nil)); len(got.Pictures) != 0 {
		t.Fatalf("pictures %+v", got.Pictures)
	}
}

func TestForEntityPlacePictures(t *testing.T) {
	f := newFixture(t)
	src := f.source("Map")
	s := f.subjectOn(src, "place")
	o := observationstest.SaveDepiction(t, f.C, userID, src.ID, s.ID, vocabkey.PropertyPlacePicture, 100)
	h := f.promote(s, nil)
	d := f.detail(h)
	if len(d.Pictures) != 1 || !bytes.Equal(d.Pictures[0].Record.ObservationID, o.ID) {
		t.Fatalf("pictures %+v", d.Pictures)
	}
}

// A negative of the same picture is not a gallery record, so no tile opens it.
func TestForEntityPicturesSkipNegatives(t *testing.T) {
	f := newFixture(t)
	album, census, register := f.source("Album"), f.source("Census"), f.source("Register")
	sn, sb, sa := f.personOn(album), f.personOn(census), f.personOn(register)
	n := observationstest.SaveNegativeLikeness(t, f.C, userID, album.ID, sn.ID, 100)
	b := observationstest.SaveLikeness(t, f.C, userID, census.ID, sb.ID, 200)
	observationstest.SaveLikeness(t, f.C, userID, register.ID, sa.ID, 100)
	h := f.promote(sa, nil)
	f.promote(sb, h)
	f.promote(sn, h)
	d := f.detail(h)
	if len(d.Pictures) != 2 {
		t.Fatalf("pictures %+v", d.Pictures)
	}
	if first := d.Pictures[0]; !bytes.Equal(first.Record.ObservationID, b.ID) || first.Record.Reason != "kept" {
		t.Fatalf("first %+v", first)
	}
	for _, l := range d.Pictures {
		if bytes.Equal(l.Record.ObservationID, n.ID) {
			t.Fatalf("negative opens from a tile: %+v", l)
		}
	}
}

// A likeness whose image File is not a PNG is neither listed nor the lead.
func TestForEntityLikenessNeedsAPNG(t *testing.T) {
	f := newFixture(t)
	src := f.source("Register")
	a := f.personOn(src)
	oa := observationstest.SaveLikeness(t, f.C, userID, src.ID, a.ID, 100)
	h := f.promote(a, nil)
	db, err := f.C.DB()
	must(t, err)
	var image []byte
	must(t, db.QueryRow(`SELECT dv.image_file_id FROM observations o
		JOIN depiction_values dv ON dv.id = o.value_depiction_id WHERE o.id = ?`, oa.ID).Scan(&image))
	_, err = db.Exec(`UPDATE files SET media_type = 'image/jpeg' WHERE id = ?`, image)
	must(t, err)
	// The read refuses it: no rebuild, only a fresh graph load.
	f.C.Graph().Drop()
	if d := f.detail(h); len(d.Pictures) != 0 {
		t.Fatalf("pictures %+v", d.Pictures)
	}
	f.C.Graph().Drop()
	rows, err := conclusionsummaries.PersonsByIDs(f.C, [][]byte{h})
	must(t, err)
	if len(rows) != 1 || rows[0].PictureImageFileID != nil {
		t.Fatalf("summary leads with %x", rows[0].PictureImageFileID)
	}
}

func TestForEntityEvidence(t *testing.T) {
	f := newFixture(t)
	register, census, gazette := f.source("Register"), f.source("Census"), f.source("Gazette")
	g, err := sourcecredibilitygrades.Lookup(f.C, "low_trust", vocabkey.OriginProvenencia)
	must(t, err)
	p6in2 := sourcecredibility.UpsertInput{SourceID: register.ID, CredibilityGradeID: g.ID}
	p6act1 := "create_source_credibility_assessment"
	if _, p6look3 := sourcecredibility.GetBySource(f.C, p6in2.SourceID); p6look3 == nil {
		p6act1 = "update_source_credibility_assessment"
	}
	_, err = writes.Call(f.C, writes.Op{Action: p6act1, UserID: userID}, func(tx *database.Tx) (sourcecredibility.Assessment, []rowchange.Change, error) {
		return sourcecredibility.Upsert(tx, userID, p6in2)
	})
	must(t, err)
	hg, err := sourcecredibilitygrades.Lookup(f.C, "high_trust", vocabkey.OriginProvenencia)
	must(t, err)
	p6in5 := sourcecredibility.UpsertInput{SourceID: gazette.ID, CredibilityGradeID: hg.ID}
	p6act4 := "create_source_credibility_assessment"
	if _, p6look6 := sourcecredibility.GetBySource(f.C, p6in5.SourceID); p6look6 == nil {
		p6act4 = "update_source_credibility_assessment"
	}
	_, err = writes.Call(f.C, writes.Op{Action: p6act4, UserID: userID}, func(tx *database.Tx) (sourcecredibility.Assessment, []rowchange.Change, error) {
		return sourcecredibility.Upsert(tx, userID, p6in5)
	})
	must(t, err)

	a, b, c := f.personOn(register), f.personOn(census), f.personOn(gazette)
	weak := f.cite(a, f.nameIn(a, "given=Jake|surname=Robins"))
	f.cite(b, f.nameIn(b, "given=James|surname=Robins"))
	denied := f.cite(b, f.nameIn(b, "given=James|surname=Robbins"))
	neg := f.nameIn(c, "given=James|surname=Robbins")
	neg.Polarity = observations.PolarityNegative
	negative := f.cite(c, neg)
	d := f.personOn(census)
	uncertainRes, err := writes.Call(f.C, writes.Op{Action: "create_citation_with_observations", UserID: userID}, func(tx *database.Tx) (citations.CreateResult, []rowchange.Change, error) {
		return citations.CreateWithObservations(tx, userID, citations.CreateInput{
			GraphID: d.GraphID, ArtifactID: f.arts[string(d.SourceID)].ID, LocatorJSON: locator, TranscriptionUncertain: true,
		}, []observations.Input{f.nameIn(d, "given=James|surname=Robins")})
	})
	must(t, err)
	uncertain := uncertainRes.Observations[0]
	h := f.promote(a, nil)
	f.promote(b, h)
	f.promote(c, h)
	f.promote(d, h)

	name := field(f.detail(h), "name")
	// Provenance is the auto-reconciler's own view: weak from the Source alone,
	// or uncertain under a standard Source.
	if o := outcomeOf(name, weak.ID); o.Reason != "weak" || o.CredibilityKey != "low_trust" ||
		o.Provenance != (autoreconcile.Provenance{Credibility: -1, Uncertain: false}) {
		t.Fatalf("weak outcome %+v", o)
	}
	if o := outcomeOf(name, uncertain.ID); o.CredibilityKey != "" ||
		o.Provenance != (autoreconcile.Provenance{Credibility: 0, Uncertain: true}) {
		t.Fatalf("uncertain outcome %+v", o)
	}
	// An outcome names the Evidence graph of its Observation's Subject.
	if o := outcomeOf(name, weak.ID); !bytes.Equal(o.GraphID, evidencegraphstest.SoleGraph(t, f.C, register.ID).ID) {
		t.Fatalf("outcome graph %x, want the Register's graph", o.GraphID)
	}
	if o := outcomeOf(name, denied.ID); o.Reason != "denied" || !bytes.Equal(o.DeniedBy, negative.ID) {
		t.Fatalf("denied outcome %+v", o)
	}
	if o := outcomeOf(name, denied.ID); o.DeniedBySourceTitle != "Gazette" || o.DeniedAValue {
		t.Fatalf("denied outcome's denial facts %+v", o)
	}
	if o := outcomeOf(name, negative.ID); !o.DeniedAValue || o.DeniedBySourceTitle != "" {
		t.Fatalf("negative outcome's denial facts %+v", o)
	}
	if o := outcomeOf(name, negative.ID); o.Reason != "against" || o.CredibilityKey != "high_trust" || o.Provenance.Credibility <= 0 {
		t.Fatalf("negative outcome %+v", o)
	}
	var against int
	for _, v := range name.Values {
		against += v.Against
	}
	if against != 1 {
		t.Fatalf("against %+v", name.Values)
	}
}

func TestForEntityNotFound(t *testing.T) {
	f := newFixture(t)
	for _, id := range [][]byte{nil, []byte("short"), bytes.Repeat([]byte{9}, 16)} {
		if _, err := conclusiondetails.ForEntity(f.C, id, f.C.Graph().NoPageInputs()); !errors.Is(err, conclusiondetails.ErrNotFound) {
			t.Fatalf("%x: %v", id, err)
		}
	}
	a := f.personOn(f.source("Register"))
	h := f.promote(a, nil)
	other := f.promote(f.personOn(f.source("Census")), nil)
	db, err := f.C.DB()
	must(t, err)
	_, err = db.Exec(`UPDATE canonical_entities SET merged_into_id = ? WHERE id = ?`, other, h)
	must(t, err)
	// The update skipped the write path, so the open graph still has the old node.
	f.C.Graph().Drop()
	if _, err := conclusiondetails.ForEntity(f.C, h, f.C.Graph().NoPageInputs()); !errors.Is(err, conclusiondetails.ErrNotFound) {
		t.Fatalf("merged: %v", err)
	}
}

func TestForEntityQueryCountIsConstant(t *testing.T) {
	f := newFixture(t)
	small := f.personOn(f.source("Register"))
	f.cite(small, f.nameIn(small, "given=Ann|surname=Lee"))
	hs := f.promote(small, nil)

	big := f.personOn(f.source("Census"))
	for i := 0; i < 12; i++ {
		f.cite(big, f.nameIn(big, fmt.Sprintf("given=Name%d|surname=Lee", i)))
	}
	f.cite(big, observations.Input{SubjectID: big.ID, PropertyID: f.sex.ID, ValueTermID: f.Term("sex_at_birth", "male").ID})
	hb := f.promote(big, nil)

	g := f.C.Graph()
	g.Drop()
	if _, err := g.Vocabulary(); err != nil {
		t.Fatal(err)
	}
	// The records build on the first read; the count compares two warm reads.
	if _, err := sources.RecordsOf(g); err != nil {
		t.Fatal(err)
	}
	var n int
	g.SetQueryCounterForTest(func() { n++ })
	smallIn := f.C.Graph().PageInputs()
	_, err := conclusiondetails.ForEntity(f.C, hs, smallIn)
	must(t, err)
	smallN := n
	n = 0
	_, err = conclusiondetails.ForEntity(f.C, hb, f.C.Graph().PageInputs())
	must(t, err)
	if smallN == 0 || smallN != n {
		t.Fatalf("graph queries: %d for a small Person, %d for a big one", smallN, n)
	}
	selects := databasetest.CountSelects(t, f.C)
	warmIn := f.C.Graph().PageInputs()
	for _, h := range [][]byte{hs, hb} {
		in := f.C.Graph().PageInputs()
		if bytes.Equal(h, hs) {
			in = warmIn
		}
		_, err = conclusiondetails.ForEntity(f.C, h, in)
		must(t, err)
	}
	if selects.N() != 0 {
		t.Fatalf("a second read prepared %d SELECTs", selects.N())
	}
	h1, g1, s1 := smallIn.Lists()
	h2, g2, s2 := warmIn.Lists()
	if !reflect.DeepEqual(h1, h2) || !reflect.DeepEqual(g1, g2) || !reflect.DeepEqual(s1, s2) {
		t.Fatalf("the warm read's inputs differ from the first's:\n%x\n%x", h1, h2)
	}
}

// TestForEntityAfterSourceEdit: a Source rename, an Artifact relabel and a
// credibility change reach the record through its Source record.
func TestForEntityAfterSourceEdit(t *testing.T) {
	f := newFixture(t)
	src := f.source("Register")
	low, err := sourcecredibilitygrades.Lookup(f.C, "low_trust", vocabkey.OriginProvenencia)
	must(t, err)
	high, err := sourcecredibilitygrades.Lookup(f.C, "high_trust", vocabkey.OriginProvenencia)
	must(t, err)
	grade := func(id []byte) {
		f.Run("set_source_credibility", func(tx *database.Tx) ([]rowchange.Change, error) {
			_, ch, err := sourcecredibility.Upsert(tx, userID, sourcecredibility.UpsertInput{SourceID: src.ID, CredibilityGradeID: id})
			return ch, err
		})
	}
	art := f.arts[string(src.ID)]
	art.Label = "Page 1"
	f.Run("update_artifact", func(tx *database.Tx) ([]rowchange.Change, error) {
		return artifacts.Update(tx, userID, art, evidencegraphs.GraphLinks{})
	})
	grade(low.ID)
	a := f.personOn(src)
	obs := f.cite(a, f.nameIn(a, "given=Ann|surname=Lee"))
	h := f.promote(a, nil)

	o := outcomeOf(field(f.detail(h), "name"), obs.ID)
	if o.SourceTitle != "Register" || o.ArtifactLabel != "Page 1" || o.CredibilityKey != "low_trust" || o.Provenance.Credibility >= 0 {
		t.Fatalf("before: %+v", o)
	}

	src.Title = "Parish register"
	f.Run("update_source", func(tx *database.Tx) ([]rowchange.Change, error) {
		return sources.Update(tx, userID, src)
	})
	art.Label = "Folio 1"
	f.Run("update_artifact", func(tx *database.Tx) ([]rowchange.Change, error) {
		return artifacts.Update(tx, userID, art, evidencegraphs.GraphLinks{})
	})
	grade(high.ID)

	o = outcomeOf(field(f.detail(h), "name"), obs.ID)
	if o.SourceTitle != "Parish register" || o.ArtifactLabel != "Folio 1" || o.CredibilityKey != "high_trust" || o.Provenance.Credibility <= 0 {
		t.Fatalf("after: %+v", o)
	}
}

func TestDetailReusesStoredValues(t *testing.T) {
	f := newFixture(t)
	a := f.personOn(f.source("Register"))
	obs := f.cite(a, f.nameIn(a, "given=Ann|surname=Lee"))
	h := f.promote(a, nil)
	g := f.C.Graph()
	g.Drop()
	first := f.detail(h)
	if len(field(first, "name").Outcomes) == 0 || !bytes.Equal(field(first, "name").Outcomes[0].ObservationID, obs.ID) {
		t.Fatalf("why %+v", field(first, "name").Outcomes)
	}
	second := f.detail(h)
	name := field(second, "name")
	if len(name.Values) != 1 || name.Values[0].Value.Name == nil || name.Values[0].Value.Name.Form != "Ann Lee" {
		t.Fatalf("values %+v", name.Values)
	}
	if len(name.Outcomes) == 0 || !bytes.Equal(name.Outcomes[0].ObservationID, obs.ID) || name.Outcomes[0].SourceTitle != "Register" {
		t.Fatalf("why %+v", name.Outcomes)
	}
}

func TestDetailValuesFollowAnEdit(t *testing.T) {
	f := newFixture(t)
	a := f.personOn(f.source("Register"))
	obs := f.cite(a, f.nameIn(a, "given=Ann|surname=Lee"))
	h := f.promote(a, nil)
	before := field(f.detail(h), "name")
	if len(before.Values) != 1 || before.Values[0].Value.Name == nil || before.Values[0].Value.Name.Form != "Ann Lee" {
		t.Fatalf("before %+v", before.Values)
	}
	in := f.nameIn(a, "given=Anne|surname=Lee")
	in.ID = obs.ID
	_, err := writes.Call(f.C, writes.Op{Action: "update_observation", UserID: userID}, func(tx *database.Tx) (observations.Observation, []rowchange.Change, error) {
		return observations.Update(tx, userID, in)
	})
	must(t, err)
	after := field(f.detail(h), "name")
	if len(after.Values) != 1 || after.Values[0].Value.Name == nil || after.Values[0].Value.Name.Form != "Anne Lee" {
		t.Fatalf("after %+v", after.Values)
	}
	if len(after.Outcomes) == 0 || after.Outcomes[0].Recorded.Name == nil || after.Outcomes[0].Recorded.Name.Form != "Anne Lee" {
		t.Fatalf("why %+v", after.Outcomes)
	}
}

func (f *fixture) dateIn(s subjects.Subject, year int) observations.Input {
	return observations.Input{SubjectID: s.ID, PropertyID: f.date.ID, Date: datevaluetest.YMD(year, 0, 0)}
}

func (f *fixture) asOfIn(s subjects.Subject, d *datevalue.Value) observations.Input {
	return observations.Input{SubjectID: s.ID, PropertyID: f.asOf.ID, Date: d}
}

// A multiple date field sends its values in date order; rank stays the wire's.
func TestForEntityMultipleDatesInDateOrder(t *testing.T) {
	tests := []struct {
		name    string
		dates   []*datevalue.Value // one Source each, in order
		wantYrs []int              // start years of the values, in order; 0 = no date
	}{
		{"two sources on 2015, one on 1990", []*datevalue.Value{datevaluetest.YMD(2015, 0, 0), datevaluetest.YMD(2015, 0, 0), datevaluetest.YMD(1990, 0, 0)}, []int{1990, 2015}},
		{"range sorts by its first day", []*datevalue.Value{datevaluetest.YMD(1990, 0, 0), datevaluetest.Between(1950, 0, 0, 1955, 0, 0)}, []int{1950, 1990}},
		{"a qualified date sorts at its point", []*datevalue.Value{datevaluetest.After(1960, 0, 0), datevaluetest.YMD(1950, 0, 0)}, []int{1950, 1960}},
	}
	for _, tt := range tests {
		t.Run(tt.name, func(t *testing.T) {
			f := newFixture(t)
			var subs []subjects.Subject
			for i, d := range tt.dates {
				s := f.subjectOn(f.source(fmt.Sprintf("Source %d", i)), "event")
				f.cite(s, f.asOfIn(s, d))
				subs = append(subs, s)
			}
			h := f.promote(subs[0], nil)
			for _, s := range subs[1:] {
				f.promote(s, h)
			}
			fld := field(f.detail(h), "as_of")
			var got []int
			for _, v := range fld.Values {
				y := 0
				if v.Value.Date != nil && v.Value.Date.StartYear != nil {
					y = *v.Value.Date.StartYear
				}
				got = append(got, y)
			}
			if !slices.Equal(got, tt.wantYrs) {
				t.Fatalf("value years %v, want %v (%+v)", got, tt.wantYrs, fld.Values)
			}
			// Outcomes follow the values' order.
			var seen []int
			for _, o := range fld.Outcomes {
				for i, v := range fld.Values {
					if v.Rank == o.ValueRank {
						seen = append(seen, i)
					}
				}
			}
			if !slices.IsSorted(seen) {
				t.Fatalf("outcome value positions %v not in value order", seen)
			}
		})
	}

	t.Run("support rank is kept on a reordered value", func(t *testing.T) {
		f := newFixture(t)
		a, b, c := f.subjectOn(f.source("A"), "event"), f.subjectOn(f.source("B"), "event"), f.subjectOn(f.source("C"), "event")
		f.cite(a, f.asOfIn(a, datevaluetest.YMD(2015, 0, 0)))
		f.cite(b, f.asOfIn(b, datevaluetest.YMD(2015, 0, 0)))
		f.cite(c, f.asOfIn(c, datevaluetest.YMD(1990, 0, 0)))
		h := f.promote(a, nil)
		f.promote(b, h)
		f.promote(c, h)
		fld := field(f.detail(h), "as_of")
		if len(fld.Values) != 2 || fld.Values[0].Rank != 2 || fld.Values[1].Rank != 1 ||
			fld.Values[0].Support != 1 || fld.Values[1].Support != 2 {
			t.Fatalf("values %+v", fld.Values)
		}
		if len(fld.Outcomes) != 3 || fld.Outcomes[0].ValueRank != 2 || fld.Outcomes[1].ValueRank != 1 || fld.Outcomes[2].ValueRank != 1 ||
			fld.Outcomes[0].GroupRank != 2 || fld.Outcomes[1].GroupRank != 1 {
			t.Fatalf("outcomes %+v", fld.Outcomes)
		}
	})

	t.Run("a single-valued date field keeps rank order", func(t *testing.T) {
		f := newFixture(t)
		a, b, c := f.subjectOn(f.source("A"), "event"), f.subjectOn(f.source("B"), "event"), f.subjectOn(f.source("C"), "event")
		f.cite(a, f.dateIn(a, 1849))
		f.cite(b, f.dateIn(b, 1849))
		f.cite(c, f.dateIn(c, 1817))
		h := f.promote(a, nil)
		f.promote(b, h)
		f.promote(c, h)
		fld := field(f.detail(h), "date")
		if len(fld.Values) != 2 || fld.Values[0].Rank != 1 || *fld.Values[0].Value.Date.StartYear != 1849 || fld.Values[1].Rank != 2 || *fld.Values[1].Value.Date.StartYear != 1817 {
			t.Fatalf("values %+v", fld.Values)
		}
	})
}

// A crafted event with 10,000 as-ofs still reads in date order, and the read
// stays cheap.
func TestForEntityManyAsOfsPerf(t *testing.T) {
	f := newFixture(t)
	s := f.subjectOn(f.source("Directory"), "event")
	var ins []observations.Input
	for i := 0; i < 10000; i++ {
		ins = append(ins, f.asOfIn(s, datevaluetest.YMD(1100+(i*7919)%900, 0, 0)))
	}
	res, _, err := observationstest.Cite(f.C, userID, s.GraphID, f.arts[string(s.SourceID)].ID, locator, ins...)
	must(t, err)
	if len(res.Observations) != 10000 {
		t.Fatalf("filed %d", len(res.Observations))
	}
	h := f.promote(s, nil)
	var d conclusiondetails.Detail
	perftest.Measure(t, "ForEntity with 10,000 as-ofs", perftest.Timed{Run: func() { d = f.detail(h) }})
	fld := field(d, "as_of")
	if len(fld.Values) != 900 {
		t.Fatalf("%d values", len(fld.Values))
	}
	for i := 1; i < len(fld.Values); i++ {
		if *fld.Values[i-1].Value.Date.StartYear >= *fld.Values[i].Value.Date.StartYear {
			t.Fatalf("value %d out of date order", i)
		}
	}
}

func TestFieldsOf(t *testing.T) {
	f := newFixture(t)
	register, census, bible := f.source("Register"), f.source("Census"), f.source("Bible")
	a, b := f.subjectOn(register, "event"), f.subjectOn(census, "event")
	c := f.subjectOn(bible, "event")
	f.cite(a, f.dateIn(a, 1817))
	f.cite(b, f.dateIn(b, 1817))
	f.cite(c, f.dateIn(c, 1818))
	first := f.promote(a, nil)
	f.promote(b, first)
	second := f.promote(c, nil)
	merged := f.promote(f.subjectOn(f.source("Other"), "event"), nil)
	db, err := f.C.DB()
	must(t, err)
	_, err = db.Exec(`UPDATE canonical_entities SET merged_into_id = ? WHERE id = ?`, first, merged)
	must(t, err)
	f.C.Graph().Drop()

	tests := []struct {
		name  string
		ids   [][]byte
		check func(t *testing.T, got map[string][]conclusiondetails.Field)
	}{
		{"a repeat and a merged id add no entity", [][]byte{first, second, first, merged}, func(t *testing.T, got map[string][]conclusiondetails.Field) {
			if len(got) != 2 {
				t.Fatalf("entities %d, want 2 (a repeat and a merged id add none)", len(got))
			}
			one := got[string(first)]
			if len(one) != 1 || one[0].PropertyKey != "date" || len(one[0].Outcomes) != 2 || len(one[0].Values) != 1 ||
				one[0].State != autoreconcile.StateMerged || one[0].Values[0].Support != 2 {
				t.Fatalf("first event %+v", one)
			}
			two := got[string(second)]
			if len(two) != 1 || len(two[0].Outcomes) != 1 || two[0].State != autoreconcile.StateSingle {
				t.Fatalf("second event %+v", two)
			}
			if _, ok := got[string(merged)]; ok {
				t.Fatal("merged id composed")
			}
		}},
		{"one node matches ForEntity", [][]byte{first}, func(t *testing.T, got map[string][]conclusiondetails.Field) {
			d := f.detail(first)
			if !reflect.DeepEqual(got[string(first)], d.Fields) {
				t.Fatalf("one-node fieldsOf %+v\nForEntity %+v", got[string(first)], d.Fields)
			}
		}},
	}
	for _, tc := range tests {
		t.Run(tc.name, func(t *testing.T) {
			got, err := conclusiondetails.FieldsOf(f.C, tc.ids, nil)
			must(t, err)
			tc.check(t, got)
		})
	}
}

// TestFieldsOfOnly: only names the Properties composed, per handle.
func TestFieldsOfOnly(t *testing.T) {
	t.Run("one of three Properties", func(t *testing.T) {
		f := newFixture(t)
		literate, err := propertiestest.Upsert(f.C, properties.Property{Key: "literate", Origin: vocabkey.OriginUser, Label: "Literate", ValueType: propertymeta.ValueTypeBoolean})
		must(t, err)
		db, err := f.C.DB()
		must(t, err)
		_, err = db.Exec(`INSERT INTO subject_type_properties (subject_type_id, property_id, sort_order) VALUES (?, ?, 98)`, f.person.ID, literate)
		must(t, err)
		a := f.personOn(f.source("Register"))
		f.cite(a, f.nameIn(a, "given=Ann|surname=Lee"))
		f.cite(a, observations.Input{SubjectID: a.ID, PropertyID: f.sex.ID, ValueTermID: f.Term("sex_at_birth", "female").ID})
		f.cite(a, observations.Input{SubjectID: a.ID, PropertyID: literate, Scalar: propertymeta.BooleanScalar(true)})
		h := f.promote(a, nil)
		all, err := conclusiondetails.FieldsOf(f.C, [][]byte{h}, nil)
		must(t, err)
		if len(all[string(h)]) != 3 {
			t.Fatalf("every field %+v, want 3", all[string(h)])
		}
		got, err := conclusiondetails.FieldsOf(f.C, [][]byte{h}, map[string]map[string]bool{string(h): {string(f.sex.ID): true}})
		must(t, err)
		if fs := got[string(h)]; len(fs) != 1 || fs[0].PropertyKey != "sex_at_birth" {
			t.Fatalf("only sex_at_birth: %+v", fs)
		}
	})

	t.Run("a place end reads as its Place's toponym", func(t *testing.T) {
		f := newFixture(t)
		h, _ := f.birthAt(f.source("Register"), text("York"))
		owners := f.placeRows(h)
		if len(owners) != 1 {
			t.Fatalf("owners %+v", owners)
		}
		id, prop := owners[0].Entity.ID, owners[0].Field.PropertyID
		got, err := conclusiondetails.FieldsOf(f.C, [][]byte{id}, map[string]map[string]bool{string(id): {string(prop): true}})
		must(t, err)
		fs := got[string(id)]
		if len(fs) != 1 || !bytes.Equal(fs[0].PropertyID, prop) || len(fs[0].Outcomes) != 1 || fs[0].Outcomes[0].Recorded.Text != "York" {
			t.Fatalf("only the place end: %+v", fs)
		}
	})
}

// A yes/no field reads through the detail with false kept distinct from absent,
// both in the reconciled values and in each record's own outcome.
func TestForEntityBoolean(t *testing.T) {
	tests := []struct {
		name      string
		answers   []bool
		wantState autoreconcile.State
		wantShown []bool // the displayed values, in rank order
	}{
		{"agree true", []bool{true, true}, autoreconcile.StateMerged, []bool{true}},
		{"agree false", []bool{false, false}, autoreconcile.StateMerged, []bool{false}},
		{"disagree", []bool{true, false}, autoreconcile.StateMixed, []bool{true, false}},
	}
	for _, tt := range tests {
		t.Run(tt.name, func(t *testing.T) {
			f := newFixture(t)
			id, err := propertiestest.Upsert(f.C, properties.Property{Key: "literate", Origin: vocabkey.OriginUser, Label: "Literate", ValueType: propertymeta.ValueTypeBoolean})
			must(t, err)
			db, err := f.C.DB()
			must(t, err)
			_, err = db.Exec(`INSERT INTO subject_type_properties (subject_type_id, property_id, sort_order) VALUES (?, ?, 98)`, f.person.ID, id)
			must(t, err)

			var people []subjects.Subject
			var cited []observations.Observation
			for i, answer := range tt.answers {
				p := f.personOn(f.source(fmt.Sprintf("Source %d", i)))
				people = append(people, p)
				cited = append(cited, f.cite(p, observations.Input{SubjectID: p.ID, PropertyID: id, Scalar: propertymeta.BooleanScalar(answer)}))
			}
			h := f.promote(people[0], nil)
			for _, p := range people[1:] {
				f.promote(p, h)
			}

			got := field(f.detail(h), "literate")
			if got.State != tt.wantState {
				t.Fatalf("state %q, want %q", got.State, tt.wantState)
			}
			var shown []bool
			for _, v := range got.Values {
				if !v.Displayed() {
					continue
				}
				if !v.Value.HasBoolean || v.Value.HasInteger || v.Value.HasText {
					t.Fatalf("displayed value %+v is not a boolean", v.Value)
				}
				shown = append(shown, v.Value.Boolean)
			}
			if !reflect.DeepEqual(shown, tt.wantShown) {
				t.Fatalf("displayed %v, want %v", shown, tt.wantShown)
			}
			for i, answer := range tt.answers {
				o := outcomeOf(got, cited[i].ID)
				if !o.Recorded.HasBoolean || o.Recorded.Boolean != answer {
					t.Fatalf("outcome %d recorded %+v, want boolean %v", i, o.Recorded.Scalar, answer)
				}
			}
		})
	}
}

// holdsIDs fails naming each id of want that list lacks, or each id of list
// that want does not name when exact.
func holdsIDs(t *testing.T, what string, list [][]byte, exact bool, want ...[]byte) {
	t.Helper()
	have := map[string]bool{}
	for _, id := range list {
		have[string(id)] = true
	}
	wanted := map[string]bool{}
	for _, id := range want {
		wanted[string(id)] = true
		if !have[string(id)] {
			t.Errorf("%s lacks %x (has %x)", what, id, list)
		}
	}
	if exact {
		for _, id := range list {
			if !wanted[string(id)] {
				t.Errorf("%s holds %x, which was not asked for", what, id)
			}
		}
	}
}

// TestForEntityRecordsInputs: the detail records its handle, the graphs and
// Sources of the records it shows, and records nothing on NoPageInputs.
func TestForEntityRecordsInputs(t *testing.T) {
	t.Run("a Person with records on two graphs of two Sources", func(t *testing.T) {
		f := newFixture(t)
		baptisms, burials := f.source("Baptisms"), f.source("Burials")
		a, b := f.personOn(baptisms), f.personOn(burials)
		f.cite(a, f.nameIn(a, "given=Ada|surname=Lee"))
		f.cite(b, f.nameIn(b, "given=Ada|surname=Lee"))
		h := f.promote(a, nil)
		f.promote(b, h)
		in := f.C.Graph().PageInputs()
		d, err := conclusiondetails.ForEntity(f.C, h, in)
		must(t, err)
		handles, graphs, srcs := in.Lists()
		holdsIDs(t, "handles", handles, true, h)
		holdsIDs(t, "graphs", graphs, true, a.GraphID, b.GraphID)
		holdsIDs(t, "sources", srcs, true, baptisms.ID, burials.ID)
		none, err := conclusiondetails.ForEntity(f.C, h, f.C.Graph().NoPageInputs())
		must(t, err)
		if !reflect.DeepEqual(d, none) {
			t.Fatalf("the detail differs with a NoPageInputs recorder")
		}
	})
	t.Run("an Event", func(t *testing.T) {
		f := newFixture(t)
		src := f.source("Register")
		person, _ := f.birthAt(src, text("York"))
		event := f.datedBirth(person, src, 1820)
		in := f.C.Graph().PageInputs()
		_, err := conclusiondetails.ForEntity(f.C, event, in)
		must(t, err)
		handles, graphs, srcs := in.Lists()
		holdsIDs(t, "handles", handles, true, event)
		holdsIDs(t, "graphs", graphs, true, evidencegraphstest.SoleGraph(t, f.C, src.ID).ID)
		holdsIDs(t, "sources", srcs, true, src.ID)
	})
}

func valueOf(rank, support int, reason string) conclusiondetails.ReconciledValue {
	return conclusiondetails.ReconciledValue{Rank: rank, Support: support, Reason: reason}
}

// TestRecordCounts: a field's record and Source counts follow the rule the
// rows state: none shown 0, one shown its Support, several the distinct Sources
// counted under them or else the summed Support.
func TestRecordCounts(t *testing.T) {
	kept := string(autoreconcile.ReasonKept)
	folded := string(autoreconcile.ReasonFolded)
	counted := func(source string, group int) conclusiondetails.Outcome {
		return conclusiondetails.Outcome{Reason: kept, SourceID: []byte(source), GroupRank: group, ValueRank: group}
	}
	for _, tc := range []struct {
		name string
		f    conclusiondetails.Field
		want conclusiondetails.FieldRecordCounts
	}{
		{"no displayed value", conclusiondetails.Field{
			Values:   []conclusiondetails.ReconciledValue{valueOf(1, 2, "weak")},
			Outcomes: []conclusiondetails.Outcome{{Reason: "weak"}},
		}, conclusiondetails.FieldRecordCounts{Records: 1}},
		{"one displayed, support 2", conclusiondetails.Field{
			Values:   []conclusiondetails.ReconciledValue{valueOf(1, 2, kept)},
			Outcomes: []conclusiondetails.Outcome{counted("a", 1), {Reason: folded, SourceID: []byte("b"), GroupRank: 1}},
		}, conclusiondetails.FieldRecordCounts{Records: 2, Sources: 2}},
		{"two displayed, counted from sources A, A, B", conclusiondetails.Field{
			Values:   []conclusiondetails.ReconciledValue{valueOf(1, 2, kept), valueOf(2, 1, kept)},
			Outcomes: []conclusiondetails.Outcome{counted("a", 1), counted("a", 1), counted("b", 2)},
		}, conclusiondetails.FieldRecordCounts{Records: 3, Sources: 2}},
		{"two displayed, nothing counted", conclusiondetails.Field{
			Values:   []conclusiondetails.ReconciledValue{valueOf(1, 3, kept), valueOf(2, 1, kept)},
			Outcomes: []conclusiondetails.Outcome{{Reason: "weak"}},
		}, conclusiondetails.FieldRecordCounts{Records: 1, Sources: 4}},
	} {
		t.Run(tc.name, func(t *testing.T) {
			if got := conclusiondetails.RecordCountsOf(tc.f); got != tc.want {
				t.Fatalf("counts %+v, want %+v", got, tc.want)
			}
		})
	}
}

// TestDenialFacts: a negative that eliminated a value says so, and a denied
// record names its denier's Source when the denier is in the field.
func TestDenialFacts(t *testing.T) {
	denied := string(autoreconcile.ReasonDenied)
	f := conclusiondetails.Field{Outcomes: []conclusiondetails.Outcome{
		{ObservationID: []byte("neg"), Reason: "against", SourceTitle: "Gazette"},
		{ObservationID: []byte("lone"), Reason: "against", SourceTitle: "Nobody"},
		{ObservationID: []byte("hit"), Reason: denied, DeniedBy: []byte("neg"), SourceTitle: "Register"},
		{ObservationID: []byte("gone"), Reason: denied, DeniedBy: []byte("dropped"), SourceTitle: "Census"},
		{ObservationID: []byte("kept"), Reason: string(autoreconcile.ReasonKept), SourceTitle: "Census"},
	}}
	got := map[string]conclusiondetails.Outcome{}
	for _, o := range conclusiondetails.DenialFactsOf(f) {
		got[string(o.ObservationID)] = o
	}
	for _, tc := range []struct {
		id     string
		denied bool
		title  string
	}{
		{"neg", true, ""}, {"lone", false, ""}, {"hit", false, "Gazette"}, {"gone", false, ""}, {"kept", false, ""},
	} {
		if o := got[tc.id]; o.DeniedAValue != tc.denied || o.DeniedBySourceTitle != tc.title {
			t.Errorf("%s: denied-a-value %v, denier %q; want %v, %q", tc.id, o.DeniedAValue, o.DeniedBySourceTitle, tc.denied, tc.title)
		}
	}
}

// TestForEntityRecordCounts: the counts the detail read carries.
func TestForEntityRecordCounts(t *testing.T) {
	t.Run("one Source with two names", func(t *testing.T) {
		f := newFixture(t)
		src := f.source("Register")
		p := f.personOn(src)
		f.cite(p, f.nameIn(p, "given=James|surname=Robins"))
		f.cite(p, f.nameIn(p, "given=Kenneth|surname=Robins"))
		h := f.promote(p, nil)
		if got := field(f.detail(h), "name").RecordCounts; got != (conclusiondetails.FieldRecordCounts{Records: 2, Sources: 1}) {
			t.Fatalf("counts %+v", got)
		}
	})
	t.Run("two Sources with the same name", func(t *testing.T) {
		f := newFixture(t)
		a, b := f.personOn(f.source("Register")), f.personOn(f.source("Census"))
		f.cite(a, f.nameIn(a, "given=James|surname=Robins"))
		f.cite(b, f.nameIn(b, "given=James|surname=Robins"))
		h := f.promote(a, nil)
		f.promote(b, h)
		if got := field(f.detail(h), "name").RecordCounts; got != (conclusiondetails.FieldRecordCounts{Records: 2, Sources: 2}) {
			t.Fatalf("counts %+v", got)
		}
	})
}

// TestFieldRecords: the fields the pairs name, with their records, and what
// they leave out.
func TestFieldRecords(t *testing.T) {
	t.Run("one pair is the detail's field", func(t *testing.T) {
		f := newFixture(t)
		register := f.source("Register")
		p := f.personOn(register)
		f.cite(p, f.nameIn(p, "given=James|surname=Robins"))
		f.cite(p, f.nameIn(p, "given=Ann|surname=Lee"))
		h := f.promote(p, nil)
		in := f.C.Graph().PageInputs()
		got, err := conclusiondetails.FieldRecords(f.C, []conclusiondetails.Pair{{OwnerID: h, PropertyID: f.name.ID}}, in)
		must(t, err)
		if len(got) != 1 || !bytes.Equal(got[0].Entity.ID, h) || got[0].Event != nil || got[0].Place != nil ||
			!reflect.DeepEqual(got[0].Field, field(f.detail(h), "name")) {
			t.Fatalf("owners %+v", got)
		}
		handles, graphs, srcs := in.Lists()
		holdsIDs(t, "handles", handles, true, h)
		holdsIDs(t, "graphs", graphs, true, p.GraphID)
		holdsIDs(t, "sources", srcs, true, register.ID)
	})
	t.Run("a Property with no records is left out", func(t *testing.T) {
		f := newFixture(t)
		s := f.subjectOn(f.source("Directory"), "event")
		f.cite(s, f.asOfIn(s, datevaluetest.YMD(1820, 0, 0)))
		h := f.promote(s, nil)
		got, err := conclusiondetails.FieldRecords(f.C, []conclusiondetails.Pair{{h, f.asOf.ID}, {h, f.date.ID}}, f.C.Graph().NoPageInputs())
		must(t, err)
		if len(got) != 1 || got[0].Field.PropertyKey != "as_of" {
			t.Fatalf("owners %+v", got)
		}
	})
	t.Run("a repeat is one, in first-request order", func(t *testing.T) {
		f := newFixture(t)
		p := f.personOn(f.source("Register"))
		f.cite(p, f.nameIn(p, "given=Ann|surname=Lee"))
		f.cite(p, observations.Input{SubjectID: p.ID, PropertyID: f.sex.ID, ValueTermID: f.Term("sex_at_birth", "female").ID})
		h := f.promote(p, nil)
		got, err := conclusiondetails.FieldRecords(f.C, []conclusiondetails.Pair{{h, f.sex.ID}, {h, f.name.ID}, {h, f.sex.ID}}, f.C.Graph().NoPageInputs())
		must(t, err)
		if len(got) != 2 || got[0].Field.PropertyKey != "sex_at_birth" || got[1].Field.PropertyKey != "name" {
			t.Fatalf("owners %+v", got)
		}
	})
	t.Run("an unknown owner, a merged owner, no pairs", func(t *testing.T) {
		f := newFixture(t)
		first := f.promote(f.personOn(f.source("Register")), nil)
		other := f.personOn(f.source("Census"))
		f.cite(other, f.nameIn(other, "given=Ann|surname=Lee"))
		merged := f.promote(other, nil)
		db, err := f.C.DB()
		must(t, err)
		_, err = db.Exec(`UPDATE canonical_entities SET merged_into_id = ? WHERE id = ?`, first, merged)
		must(t, err)
		f.C.Graph().Drop()
		unknown := bytes.Repeat([]byte{7}, 16)
		got, err := conclusiondetails.FieldRecords(f.C, []conclusiondetails.Pair{{unknown, f.name.ID}, {merged, f.name.ID}, {[]byte("short"), f.name.ID}}, f.C.Graph().NoPageInputs())
		must(t, err)
		if len(got) != 0 {
			t.Fatalf("owners %+v", got)
		}
		in := f.C.Graph().PageInputs()
		got, err = conclusiondetails.FieldRecords(f.C, nil, in)
		must(t, err)
		handles, graphs, srcs := in.Lists()
		if got != nil || len(handles)+len(graphs)+len(srcs) != 0 {
			t.Fatalf("no pairs read %+v %x %x %x", got, handles, graphs, srcs)
		}
	})
}

// TestFieldRecordsMatchesTheDetail: every field the sheet read gives is the
// detail's, counts and denial facts included.
func TestFieldRecordsMatchesTheDetail(t *testing.T) {
	f := newFixture(t)
	baptisms, burials := f.source("Baptisms"), f.source("Burials")
	a, b := f.personOn(baptisms), f.personOn(burials)
	f.cite(a, f.nameIn(a, "given=Ada|surname=Lee"))
	f.cite(a, observations.Input{SubjectID: a.ID, PropertyID: f.sex.ID, ValueTermID: f.Term("sex_at_birth", "female").ID})
	f.cite(b, f.nameIn(b, "given=Ada|surname=Lee"))
	f.cite(b, f.nameIn(b, "given=Ada|surname=Lea"))
	neg := f.nameIn(b, "given=Ada|surname=Lea")
	neg.Polarity = observations.PolarityNegative
	f.cite(b, neg)
	h := f.promote(a, nil)
	f.promote(b, h)
	d := f.detail(h)
	if len(d.Fields) < 2 {
		t.Fatalf("fields %+v", d.Fields)
	}
	var pairs []conclusiondetails.Pair
	for _, fld := range d.Fields {
		pairs = append(pairs, conclusiondetails.Pair{OwnerID: h, PropertyID: fld.PropertyID})
	}
	got, err := conclusiondetails.FieldRecords(f.C, pairs, f.C.Graph().NoPageInputs())
	must(t, err)
	if len(got) != len(d.Fields) {
		t.Fatalf("%d owners, want %d", len(got), len(d.Fields))
	}
	for i, o := range got {
		if !reflect.DeepEqual(o.Field, d.Fields[i]) {
			t.Fatalf("field %s:\nsheet  %+v\ndetail %+v", d.Fields[i].PropertyKey, o.Field, d.Fields[i])
		}
	}
}
