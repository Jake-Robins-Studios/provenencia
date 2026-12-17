package handlers

import (
	"bytes"
	"errors"
	"fmt"
	"slices"
	"strings"
	"testing"

	"github.com/Jake-Robins-Studios/provenencia/api/proto/engine"
	"github.com/Jake-Robins-Studios/provenencia/core/apperr"
	"github.com/Jake-Robins-Studios/provenencia/core/autoreconcile"
	"github.com/Jake-Robins-Studios/provenencia/core/catalogsession"
	"github.com/Jake-Robins-Studios/provenencia/core/database"
	"github.com/Jake-Robins-Studios/provenencia/core/database/canonicalentities"
	"github.com/Jake-Robins-Studios/provenencia/core/database/conclusiondetails"
	"github.com/Jake-Robins-Studios/provenencia/core/database/databasetest"
	"github.com/Jake-Robins-Studios/provenencia/core/database/graphcache/graphcachetest"
	"github.com/Jake-Robins-Studios/provenencia/core/database/persondetail"
	"github.com/Jake-Robins-Studios/provenencia/core/database/promote"
	"github.com/Jake-Robins-Studios/provenencia/core/database/rowchange"
	"github.com/Jake-Robins-Studios/provenencia/core/database/subjecttypes"
	"github.com/Jake-Robins-Studios/provenencia/core/datevalue"
	"github.com/Jake-Robins-Studios/provenencia/core/datevalue/datevaluetest"
	"github.com/Jake-Robins-Studios/provenencia/core/depictionvalue"
	"github.com/Jake-Robins-Studios/provenencia/core/depictionvalue/depictionvaluetest"
	"github.com/Jake-Robins-Studios/provenencia/core/namevalue"
	"github.com/Jake-Robins-Studios/provenencia/core/namevalue/namevaluetest"
	"github.com/Jake-Robins-Studios/provenencia/core/onboarding"
	"github.com/Jake-Robins-Studios/provenencia/core/search"
	"github.com/Jake-Robins-Studios/provenencia/core/vocabkey"
	"github.com/Jake-Robins-Studios/provenencia/core/workspacelocation"
	"github.com/Jake-Robins-Studios/provenencia/core/writes"
	"github.com/google/uuid"
	"google.golang.org/protobuf/proto"
)

// personEntityID returns the id of the handle namedPerson promoted.
func personEntityID(t *testing.T, dir, ref string) string {
	t.Helper()
	var id string
	if err := withProjectCatalog(dir, func(c *database.Catalog) error {
		db, err := c.DB()
		if err != nil {
			return err
		}
		var raw []byte
		if err := db.QueryRow(`SELECT id FROM canonical_entities WHERE ref = ?`, ref).Scan(&raw); err != nil {
			return err
		}
		id = database.UUIDString(raw)
		return nil
	}); err != nil {
		t.Fatal(err)
	}
	return id
}

func TestGetConclusionDetail(t *testing.T) {
	t.Cleanup(func() { _ = catalogsession.CloseAll() })
	notFound := func(t *testing.T, err error) {
		t.Helper()
		var ae *apperr.Error
		if !errors.As(err, &ae) || ae.Code() != apperr.CodeConclusionDetailsNotFound {
			t.Fatalf("err = %v, want %s", err, apperr.CodeConclusionDetailsNotFound)
		}
	}
	runRPC(t, GetConclusionDetail, []rpcTest{
		{name: "bad proto", raw: []byte{0xff}, wantErr: true},
		{
			name: "Person carries its fields, values and record counts, not records",
			reqFn: func(t *testing.T) proto.Message {
				dir, ref := namedPerson(t)
				return &engine.GetConclusionDetailRequest{ProjectDir: dir, EntityId: personEntityID(t, dir, ref)}
			},
			after: func(t *testing.T, out []byte, req proto.Message) {
				var d engine.ConclusionDetail
				if err := proto.Unmarshal(out, &d); err != nil {
					t.Fatal(err)
				}
				var name *engine.ConclusionField
				for _, f := range d.Fields {
					if f.GetPropertyKey() == "name" {
						name = f
					}
				}
				if d.Entity.GetRef() == "" || name == nil || d.GetMemberCount() != 1 {
					t.Fatalf("%+v", &d)
				}
				// James Robins + Kenneth Robins: one name, from one Source, so single.
				if name.GetState() != "single" || len(name.Values) != 1 || name.Values[0].GetReason() != "kept" ||
					name.Values[0].GetValue().GetName().GetForm() != "James Kenneth Robins" {
					t.Fatalf("name %+v", name)
				}
				// The detail sends counts, not records.
				if len(name.Outcomes) != 0 {
					t.Fatalf("outcomes %+v", name.Outcomes)
				}
				if name.GetRecordCounts().GetRecords() != 2 || name.GetRecordCounts().GetSources() != 1 {
					t.Fatalf("record counts %+v", name.GetRecordCounts())
				}
				// The sheet's read of the same field has the records, and the detail's inputs still
				// name the graphs and Sources of exactly those records.
				var sheet engine.GetProvenanceRecordsResponse
				mustRPC(t, GetProvenanceRecords, &engine.GetProvenanceRecordsRequest{
					ProjectDir: req.(*engine.GetConclusionDetailRequest).GetProjectDir(),
					Row:        provenanceFields(d.Entity.GetId(), name.GetPropertyId()),
				}, &sheet)
				if len(sheet.GetOwners()) != 1 || len(sheet.GetOwners()[0].GetField().GetOutcomes()) != 2 {
					t.Fatalf("sheet %+v", &sheet)
				}
				var graphs, srcs []string
				for _, o := range sheet.GetOwners()[0].GetField().GetOutcomes() {
					graphs, srcs = append(graphs, o.GetGraphId()), append(srcs, o.GetSourceId())
					if o.GetValueRank() != 1 || o.GetObservationRef() == "" || o.GetSubjectRef() == "" ||
						o.GetSourceId() == "" || o.GetCitationId() == "" || o.GetArtifactId() == "" || o.GetRecorded().GetName() == nil ||
						o.GetVoteSupport() != 0 || o.GetVoteTotal() != 0 ||
						o.GetDeniedByObservationId() != "" {
						t.Fatalf("outcome %+v", o)
					}
				}
				wantInputs(t, d.GetInputs(), []string{d.Entity.GetId()}, graphs, srcs)
			},
		},
		{
			name: "unknown handle is not found",
			reqFn: func(t *testing.T) proto.Message {
				dir, _, _, _ := subjectFixture(t)
				return &engine.GetConclusionDetailRequest{ProjectDir: dir, EntityId: "00000000-0000-0000-0000-000000000001"}
			},
			wantErr:   true,
			wantErrIs: conclusiondetails.ErrNotFound,
		},
	})
	t.Run("unknown handle is coded", func(t *testing.T) {
		dir, _, _, _ := subjectFixture(t)
		_, err := GetConclusionDetail(marshalProto(t, &engine.GetConclusionDetailRequest{ProjectDir: dir, EntityId: "00000000-0000-0000-0000-000000000001"}))
		notFound(t, err)
	})
	t.Run("malformed id is coded", func(t *testing.T) {
		dir, _, _, _ := subjectFixture(t)
		_, err := GetConclusionDetail(marshalProto(t, &engine.GetConclusionDetailRequest{ProjectDir: dir, EntityId: "nope"}))
		notFound(t, err)
	})
}

func TestConclusionValueProtoCoversEveryKind(t *testing.T) {
	year := 1890
	term := []byte{0: 1, 15: 2}
	cases := []struct {
		name  string
		in    conclusiondetails.Value
		check func(*engine.ConclusionValue) bool
	}{
		{"empty", conclusiondetails.Value{}, func(v *engine.ConclusionValue) bool { return v.GetKind() == nil }},
		{"text", conclusiondetails.Value{Text: "farmer", HasText: true}, func(v *engine.ConclusionValue) bool { return v.GetText() == "farmer" }},
		{"empty text", conclusiondetails.Value{HasText: true}, func(v *engine.ConclusionValue) bool {
			_, ok := v.GetKind().(*engine.ConclusionValue_Text)
			return ok
		}},
		{"integer", conclusiondetails.Value{Integer: 7, HasInteger: true}, func(v *engine.ConclusionValue) bool { return v.GetInteger() == 7 }},
		{"zero integer", conclusiondetails.Value{HasInteger: true}, func(v *engine.ConclusionValue) bool {
			_, ok := v.GetKind().(*engine.ConclusionValue_Integer)
			return ok
		}},
		{"boolean true", conclusiondetails.Value{Boolean: true, HasBoolean: true}, func(v *engine.ConclusionValue) bool {
			_, ok := v.GetKind().(*engine.ConclusionValue_Boolean)
			return ok && v.GetBoolean()
		}},
		{"boolean false is a value, not an empty one", conclusiondetails.Value{HasBoolean: true}, func(v *engine.ConclusionValue) bool {
			_, ok := v.GetKind().(*engine.ConclusionValue_Boolean)
			return ok && !v.GetBoolean()
		}},
		{"term", conclusiondetails.Value{TermID: term, TermKey: "male", TermLabel: "Male", TermOrigin: "user"}, func(v *engine.ConclusionValue) bool {
			tm := v.GetTerm()
			return tm.GetId() == database.UUIDString(term) && tm.GetKey() == "male" && tm.GetLabel() == "Male" && tm.GetOrigin() == "user"
		}},
		{"term without an id", conclusiondetails.Value{TermKey: "male", TermLabel: "Male"}, func(v *engine.ConclusionValue) bool {
			tm := v.GetTerm()
			return tm != nil && tm.GetId() == "" && tm.GetKey() == "male" && tm.GetLabel() == "Male"
		}},
		{"date", conclusiondetails.Value{Date: &datevalue.Value{Kind: "point", Calendar: "gregorian", StartYear: &year}}, func(v *engine.ConclusionValue) bool {
			return v.GetDate().GetStartYear() == 1890
		}},
		{"name", conclusiondetails.Value{Name: namevaluetest.Western("Kenneth Robins")}, func(v *engine.ConclusionValue) bool {
			n := v.GetName()
			return len(n.GetParts()) == 2 && n.GetParts()[1].GetType() == namevalue.PartTypeSurname
		}},
	}
	for _, tc := range cases {
		t.Run(tc.name, func(t *testing.T) {
			v := conclusionValueProto(tc.in, "")
			// Round-trip through the wire, as Swift receives it.
			b, err := proto.Marshal(v)
			if err != nil {
				t.Fatal(err)
			}
			var got engine.ConclusionValue
			if err := proto.Unmarshal(b, &got); err != nil {
				t.Fatal(err)
			}
			if !tc.check(&got) {
				t.Fatalf("%+v", &got)
			}
		})
	}
}

// A likeness's value is its Depiction, before any other case, with the crop's
// path passed in.
func TestConclusionValueProtoDepiction(t *testing.T) {
	v := conclusionValueProto(conclusiondetails.Value{Text: "ignored", HasText: true, Depiction: &depictionvalue.Value{RegionJSON: `{"version":1}`}}, "objects/x.png")
	b, err := proto.Marshal(v)
	if err != nil {
		t.Fatal(err)
	}
	var got engine.ConclusionValue
	if err := proto.Unmarshal(b, &got); err != nil {
		t.Fatal(err)
	}
	if got.GetDepiction().GetImageRelPath() != "objects/x.png" || got.GetDepiction().GetRegionJson() != `{"version":1}` || got.GetText() != "" {
		t.Fatalf("%+v", &got)
	}
}

func TestReconcilerOutcomeProtoCarriesVoteAndArtifact(t *testing.T) {
	artifact := []byte{0: 9, 15: 9}
	outcome := conclusiondetails.Outcome{
		Reason: "outvoted", ArtifactID: artifact, Vote: autoreconcile.Vote{Support: 2, Of: 3},
		ArtifactLabel: "Vol. 3", CitationLabel: "Baptism of Ada", ArtifactPage: 37, PageLabel: "23", GroupRank: 2,
		ValueRank: 1,
	}
	o := reconcilerOutcomeProto(outcome, "")
	if o.GetArtifactId() != database.UUIDString(artifact) || o.GetVoteSupport() != 2 || o.GetVoteTotal() != 3 || o.GetValueRank() != 1 {
		t.Fatalf("%+v", o)
	}
	if o.GetArtifactLabel() != "Vol. 3" || o.GetCitationLabel() != "Baptism of Ada" || o.GetArtifactPage() != 37 ||
		o.GetPageLabel() != "23" || o.GetGroupRank() != 2 {
		t.Fatalf("citation parts %+v", o)
	}
	pooled := conclusionFieldProto(conclusiondetails.Field{Values: []conclusiondetails.ReconciledValue{{Rank: 1, PooledSupport: 2}}})
	if pooled.GetValues()[0].GetPooledSupport() != 2 {
		t.Fatalf("pooled support %+v", pooled)
	}
	got := conclusionDetailProto(conclusiondetails.Detail{
		MemberCount: 4,
		Fields:      []conclusiondetails.Field{{Outcomes: []conclusiondetails.Outcome{outcome}}},
	})
	if got.GetMemberCount() != 4 || len(got.Fields[0].Outcomes) != 0 {
		t.Fatalf("%+v", got)
	}
}

// A page reads its handle's summary with its detail: one load, one error.
func TestGetConclusionDetailCarriesItsSummary(t *testing.T) {
	t.Cleanup(func() { _ = catalogsession.CloseAll() })
	tests := []struct {
		name    string
		fixture func(t *testing.T) (dir, id string)
		check   func(t *testing.T, d *engine.ConclusionDetail, id string)
	}{
		{
			name:    "a Person carries the Person summary",
			fixture: namedPersonID,
			check: func(t *testing.T, d *engine.ConclusionDetail, id string) {
				if h := d.GetSummary().GetPerson(); h.GetEntity().GetId() != id || h.GetName().GetForm() == "" {
					t.Fatalf("person summary %+v", h)
				}
			},
		},
		{
			name:    "an Event carries the Event summary and its title",
			fixture: citedEvent,
			check: func(t *testing.T, d *engine.ConclusionDetail, id string) {
				h := d.GetSummary().GetEvent()
				if h.GetEntity().GetId() != id || h.GetTitle().GetRule() != engine.EventTitleRule_EVENT_TITLE_RULE_RECORDED_NAME {
					t.Fatalf("event summary %+v", h)
				}
			},
		},
		{
			name:    "a Place carries the Place summary",
			fixture: citedPlace,
			check: func(t *testing.T, d *engine.ConclusionDetail, id string) {
				if h := d.GetSummary().GetPlace(); h.GetEntity().GetId() != id || len(h.GetNames()) == 0 {
					t.Fatalf("place summary %+v", h)
				}
			},
		},
	}
	for _, tt := range tests {
		t.Run(tt.name, func(t *testing.T) {
			dir, id := tt.fixture(t)
			out, err := GetConclusionDetail(marshalProto(t, &engine.GetConclusionDetailRequest{ProjectDir: dir, EntityId: id}))
			if err != nil {
				t.Fatal(err)
			}
			var d engine.ConclusionDetail
			if err := proto.Unmarshal(out, &d); err != nil {
				t.Fatal(err)
			}
			tt.check(t, &d, id)
			wantInputs(t, d.GetInputs(), []string{id}, nil, nil)
			if d.GetSummary().GetPerson() == nil && len(d.GetDerivedRows()) != 0 {
				t.Fatalf("derived rows on a non-Person: %+v", d.GetDerivedRows())
			}
		})
	}
}

func TestGetConclusionDetailOrganization(t *testing.T) {
	t.Cleanup(func() { _ = catalogsession.CloseAll() })
	dir, id := citedOrganization(t)
	var d engine.ConclusionDetail
	mustRPC(t, GetConclusionDetail, &engine.GetConclusionDetailRequest{ProjectDir: dir, EntityId: id}, &d)
	h := d.GetSummary().GetOrganization()
	if h.GetEntity().GetId() != id || !slices.Equal(h.GetNames(), []string{"Smith", "Smith family"}) ||
		h.GetType().GetTerm().GetKey() != "household" || h.GetType().GetTerm().GetLabel() != "Household" ||
		h.GetTitleSource() != engine.ConclusionTitleSource_CONCLUSION_TITLE_SOURCE_NAME {
		t.Fatalf("organization summary %+v", h)
	}
}

func TestGetConclusionDetailListsPictures(t *testing.T) {
	t.Cleanup(func() { _ = catalogsession.CloseAll() })
	dir, userID, _, artifactID, personID, likenessID := likenessFixture(t)
	saveLikeness(t, dir, userID, artifactID, personID, likenessID, writeCrop(t, 300, 200, 100))
	saveLikeness(t, dir, userID, artifactID, personID, likenessID, writeCrop(t, 300, 200, 200))
	promoted := promoteInDir(t, dir, userID, personID, "")
	out, err := GetConclusionDetail(marshalProto(t, &engine.GetConclusionDetailRequest{ProjectDir: dir, EntityId: database.UUIDString(promoted.Entity.ID)}))
	if err != nil {
		t.Fatal(err)
	}
	var d engine.ConclusionDetail
	if err := proto.Unmarshal(out, &d); err != nil {
		t.Fatal(err)
	}
	if len(d.GetPictures()) != 2 {
		t.Fatalf("pictures %+v", d.GetPictures())
	}
	for _, l := range d.GetPictures() {
		if !strings.HasPrefix(l.GetImageRelPath(), "objects/") || l.GetRecord().GetCitationId() == "" || l.GetRecord().GetSourceTitle() == "" {
			t.Fatalf("picture %+v", l)
		}
	}
	if d.GetPictures()[0].GetRecord().GetObservationId() >= d.GetPictures()[1].GetRecord().GetObservationId() {
		t.Fatalf("not earliest first: %+v", d.GetPictures())
	}
	if got := d.GetSummary().GetPerson().GetPictureImageRelPath(); got == "" || got != d.GetPictures()[0].GetImageRelPath() {
		t.Fatalf("person lead %q, first tile %q", got, d.GetPictures()[0].GetImageRelPath())
	}
}

// A likeness drawn on a raster Artifact carries the Artifact's File as its
// whole file and its region as recorded.
func TestGetConclusionDetailPictureWholeFile(t *testing.T) {
	// The fixture cites page 1. The pdf row changes only the File's media type:
	// Go reads no PDF bytes.
	tests := []struct {
		name      string
		damage    string
		wantMedia string
		wantIDs   bool
		wantPage  uint32
	}{
		{name: "png", wantMedia: "image/png", wantIDs: true},
		{name: "pdf", damage: `UPDATE files SET media_type = 'application/pdf' WHERE id IN (SELECT file_id FROM artifacts)`, wantMedia: "application/pdf", wantPage: 1},
	}
	for _, tt := range tests {
		t.Run(tt.name, func(t *testing.T) {
			t.Cleanup(func() { _ = catalogsession.CloseAll() })
			dir, userID, _, artifactID, personID, likenessID := likenessFixture(t)
			saveLikeness(t, dir, userID, artifactID, personID, likenessID, writeCrop(t, 300, 200, 100))
			promoted := promoteInDir(t, dir, userID, personID, "")
			if tt.damage != "" {
				damageCatalog(t, dir, tt.damage)
			}
			d := conclusionDetail(t, dir, promoted.Entity.ID)
			if len(d.GetPictures()) != 1 {
				t.Fatalf("pictures %+v", d.GetPictures())
			}
			p := d.GetPictures()[0]
			whole := p.GetWholeFile()
			if !strings.HasPrefix(whole.GetRelPath(), "objects/") || whole.GetMediaType() != tt.wantMedia || (len(whole.GetTypeIdentifiers()) > 0) != tt.wantIDs {
				t.Fatalf("whole file %+v", whole)
			}
			if p.GetWholePage() != tt.wantPage {
				t.Fatalf("whole page %d, want %d", p.GetWholePage(), tt.wantPage)
			}
			dep := p.GetRecord().GetRecorded().GetDepiction()
			if dep.GetRegionJson() != likenessRegionJSON || dep.GetImageRelPath() != p.GetImageRelPath() || p.GetImageRelPath() == "" {
				t.Fatalf("recorded depiction %+v, crop %q", dep, p.GetImageRelPath())
			}
		})
	}
}

// A picture with no whole view is still listed, with its crop and no whole file.
func TestGetConclusionDetailPictureNoWholeFile(t *testing.T) {
	tests := []struct {
		name       string
		damage     string
		update     bool
		wantRegion string
	}{
		{name: "not an image", damage: `UPDATE files SET media_type = 'text/plain' WHERE id IN (SELECT file_id FROM artifacts)`, wantRegion: likenessRegionJSON},
		{name: "page changed", update: true, wantRegion: ""},
	}
	for _, tt := range tests {
		t.Run(tt.name, func(t *testing.T) {
			t.Cleanup(func() { _ = catalogsession.CloseAll() })
			dir, userID, _, artifactID, personID, likenessID := likenessFixture(t)
			saved := saveLikeness(t, dir, userID, artifactID, personID, likenessID, writeCrop(t, 300, 200, 100))
			promoted := promoteInDir(t, dir, userID, personID, "")
			if tt.damage != "" {
				damageCatalog(t, dir, tt.damage)
			}
			if tt.update {
				// Warm the graph first, so the read after the update is on the same open catalog.
				if before := conclusionDetail(t, dir, promoted.Entity.ID); before.GetPictures()[0].GetWholeFile() == nil {
					t.Fatal("no whole file before the page change")
				}
				mustRPC(t, UpdateCitation, &engine.UpdateCitationRequest{
					ProjectDir: dir, UserId: userID, CitationId: saved.Citation.GetId(),
					LocatorJson: `{"version":1,"selectors":[{"type":"page","artifact_page":2}]}`,
				}, &engine.UpdateCitationResponse{})
			}
			d := conclusionDetail(t, dir, promoted.Entity.ID)
			if len(d.GetPictures()) != 1 {
				t.Fatalf("pictures %+v", d.GetPictures())
			}
			p := d.GetPictures()[0]
			if p.GetWholeFile() != nil {
				t.Fatalf("whole file %+v", p.GetWholeFile())
			}
			if !strings.HasPrefix(p.GetImageRelPath(), "objects/") {
				t.Fatalf("crop path %q", p.GetImageRelPath())
			}
			if got := p.GetRecord().GetRecorded().GetDepiction().GetRegionJson(); got != tt.wantRegion {
				t.Fatalf("region %q, want %q", got, tt.wantRegion)
			}
		})
	}
}

// warmReadTables are the tables a warm open of a Conclusion page reads none of:
// its records, their Sources and vocabulary, and the reconciler's outcomes.
var warmReadTables = []string{
	"observations", "citations", "subjects", "date_values", "name_values", "property_terms", "subject_types",
	"identity_claims", "evidence_graphs", "sources", "artifacts", "auto_reconciler_outcomes",
}

// A warm open composes the records and the gallery from the canonical node: it
// reads neither the reconciler's outcome rows nor the depiction values, and
// issues no graph query.
func TestGetConclusionDetailWarmReadsNoReconcilerOrGallerySQL(t *testing.T) {
	t.Cleanup(func() { _ = catalogsession.CloseAll() })
	dir, userID, _, artifactID, personID, likenessID := likenessFixture(t)
	saveLikeness(t, dir, userID, artifactID, personID, likenessID, writeCrop(t, 300, 200, 100))
	saveLikeness(t, dir, userID, artifactID, personID, likenessID, writeCrop(t, 300, 200, 200))
	promoted := promoteInDir(t, dir, userID, personID, "")
	req := marshalProto(t, &engine.GetConclusionDetailRequest{ProjectDir: dir, EntityId: database.UUIDString(promoted.Entity.ID)})
	if _, err := GetConclusionDetail(req); err != nil {
		t.Fatal(err)
	}
	var sel *databasetest.Selects
	var graphQueries int
	if err := catalogsession.Do(dir, func(c *database.Catalog) error {
		sel = databasetest.CountSelects(t, c)
		c.Graph().SetQueryCounterForTest(func() { graphQueries++ })
		return nil
	}); err != nil {
		t.Fatal(err)
	}
	out, err := GetConclusionDetail(req)
	if err != nil {
		t.Fatal(err)
	}
	var d engine.ConclusionDetail
	if err := proto.Unmarshal(out, &d); err != nil {
		t.Fatal(err)
	}
	if len(d.GetPictures()) != 2 {
		t.Fatalf("pictures %+v", d.GetPictures())
	}
	for _, p := range d.GetPictures() {
		if p.GetWholeFile().GetRelPath() == "" {
			t.Errorf("a warm picture has no whole file: %+v", p)
		}
	}
	for _, table := range append(slices.Clone(warmReadTables), "depiction_values") {
		if sel.Read(table) {
			t.Errorf("a warm open read %s", table)
		}
	}
	if graphQueries != 0 {
		t.Errorf("a warm open issued %d graph queries", graphQueries)
	}
}

// TestGetConclusionDetailWarmReadsNoRecordSQL: a second open of a Person with a
// provenance sheet, a birth and its date reads none of the record tables and
// issues no graph query, and answers the same bytes.
func TestGetConclusionDetailWarmReadsNoRecordSQL(t *testing.T) {
	t.Cleanup(func() { _ = catalogsession.CloseAll() })
	dir, person, _ := derivedRowsFixture(t)
	req := marshalProto(t, &engine.GetConclusionDetailRequest{ProjectDir: dir, EntityId: database.UUIDString(person.Entity.ID)})
	first, err := GetConclusionDetail(req)
	if err != nil {
		t.Fatal(err)
	}
	var sel *databasetest.Selects
	var graphQueries int
	if err := catalogsession.Do(dir, func(c *database.Catalog) error {
		sel = databasetest.CountSelects(t, c)
		c.Graph().SetQueryCounterForTest(func() { graphQueries++ })
		return nil
	}); err != nil {
		t.Fatal(err)
	}
	second, err := GetConclusionDetail(req)
	if err != nil {
		t.Fatal(err)
	}
	var d engine.ConclusionDetail
	if err := proto.Unmarshal(second, &d); err != nil {
		t.Fatal(err)
	}
	nameRecords := 0
	for _, f := range d.GetFields() {
		if f.GetPropertyKey() == "name" {
			nameRecords += int(f.GetRecordCounts().GetRecords())
		}
	}
	if nameRecords == 0 {
		t.Fatalf("no name records counted in %+v", d.GetFields())
	}
	for _, table := range warmReadTables {
		if sel.Read(table) {
			t.Errorf("a warm open read %s", table)
		}
	}
	if graphQueries != 0 {
		t.Errorf("a warm open issued %d graph queries", graphQueries)
	}
	if !bytes.Equal(first, second) {
		t.Error("the second read answers other bytes")
	}
}

// affiliationsWorld files n memberships for one person, each in its own
// organization titled "Org <i>", as of 1900+i, in a fresh project, and returns
// the project, the person, and an event, a place and the last organization of
// the same world.
func affiliationsWorld(t *testing.T, n int) (dir string, person, event, place, org []byte) {
	t.Helper()
	created, err := onboarding.Complete(t.TempDir(), t.TempDir(), "Jake", "Robins")
	if err != nil {
		t.Fatal(err)
	}
	dir = created.ProjectDir
	if err := catalogsession.Do(dir, func(c *database.Catalog) error {
		k := graphcachetest.NewCanon(t, c)
		person, event, place = k.Person(), k.Event(vocabkey.EventBirth), k.Entity("place")
		ids := [][]byte{person, event, place}
		for i := 0; i < n; i++ {
			org = k.Organization(fmt.Sprintf("Org %02d", i))
			m := k.Membership(person, org, "member")
			k.Date(m, vocabkey.PropertyAsOf, *datevaluetest.YMD(1900+i, 0, 0))
			ids = append(ids, org, m)
		}
		k.Commit(ids...)
		return nil
	}); err != nil {
		t.Fatal(err)
	}
	return dir, person, event, place, org
}

func conclusionDetail(t *testing.T, dir string, id []byte) *engine.ConclusionDetail {
	t.Helper()
	var d engine.ConclusionDetail
	mustRPC(t, GetConclusionDetail, &engine.GetConclusionDetailRequest{ProjectDir: dir, EntityId: database.UUIDString(id)}, &d)
	return &d
}

func TestGetConclusionDetailAffiliations(t *testing.T) {
	t.Cleanup(func() { _ = catalogsession.CloseAll() })
	dir, person, event, place, org := affiliationsWorld(t, 1)

	got := conclusionDetail(t, dir, person).GetAffiliations()
	if len(got) != 1 {
		t.Fatalf("%d affiliations, want 1: %+v", len(got), got)
	}
	a := got[0]
	if a.GetOrganization().GetEntity().GetId() != database.UUIDString(org) || a.GetOrganization().GetNames()[0] != "Org 00" {
		t.Errorf("organization = %+v", a.GetOrganization())
	}
	if a.GetBlock() != engine.AffiliationBlock_AFFILIATION_BLOCK_AFFILIATIONS {
		t.Errorf("block = %v, want affiliations", a.GetBlock())
	}
	if len(a.GetMemberships()) != 1 {
		t.Fatalf("%d memberships, want 1: %+v", len(a.GetMemberships()), a.GetMemberships())
	}
	m := a.GetMemberships()[0]
	if m.GetAssociation().GetId() == "" || m.GetRole().GetKey() != "member" {
		t.Errorf("association %q, role %+v", m.GetAssociation().GetId(), m.GetRole())
	}
	if m.GetDating().GetKind() != engine.EventDatingKind_EVENT_DATING_KIND_AS_OF {
		t.Errorf("dating = %+v, want as of", m.GetDating())
	}
	for name, id := range map[string][]byte{"event": event, "place": place, "organization": org} {
		if n := len(conclusionDetail(t, dir, id).GetAffiliations()); n != 0 {
			t.Errorf("%s detail has %d affiliations, want none", name, n)
		}
	}
}

// TestAffiliationBlocksCoverEveryBlock: every block the engine has maps to its
// own wire block.
func TestAffiliationBlocksCoverEveryBlock(t *testing.T) {
	assertWireCovers(t, persondetail.AffiliationBlocks, func(b persondetail.AffiliationBlock) engine.AffiliationBlock { return affiliationBlocks[b] },
		engine.AffiliationBlock_AFFILIATION_BLOCK_UNSPECIFIED, true)
}

func TestGetConclusionDetailAffiliationsWarm(t *testing.T) {
	t.Cleanup(func() { _ = catalogsession.CloseAll() })
	dir, person, _, _, _ := affiliationsWorld(t, 20)
	conclusionDetail(t, dir, person)
	var sel *databasetest.Selects
	var graphQueries int
	if err := catalogsession.Do(dir, func(c *database.Catalog) error {
		sel = databasetest.CountSelects(t, c)
		c.Graph().SetQueryCounterForTest(func() { graphQueries++ })
		return nil
	}); err != nil {
		t.Fatal(err)
	}
	d := conclusionDetail(t, dir, person)
	if n := len(d.GetAffiliations()); n != 20 {
		t.Errorf("%d affiliations, want 20", n)
	}
	for _, table := range warmReadTables {
		if sel.Read(table) {
			t.Errorf("a warm open read %s", table)
		}
	}
	if graphQueries != 0 {
		t.Errorf("a warm open issued %d graph queries", graphQueries)
	}
}

func TestGetConclusionDetailEventPictureLead(t *testing.T) {
	t.Cleanup(func() { _ = catalogsession.CloseAll() })
	dir, userID, _, artifactID, eventID, pictureID := depictionFixture(t, "event", "event_picture")
	saveLikeness(t, dir, userID, artifactID, eventID, pictureID, writeCrop(t, 300, 200, 100))
	saveLikeness(t, dir, userID, artifactID, eventID, pictureID, writeCrop(t, 300, 200, 200))
	promoted := promoteInDir(t, dir, userID, eventID, "")
	out, err := GetConclusionDetail(marshalProto(t, &engine.GetConclusionDetailRequest{ProjectDir: dir, EntityId: database.UUIDString(promoted.Entity.ID)}))
	if err != nil {
		t.Fatal(err)
	}
	var d engine.ConclusionDetail
	if err := proto.Unmarshal(out, &d); err != nil {
		t.Fatal(err)
	}
	var leadPath string
	for _, p := range d.GetPictures() {
		if p.GetLeads() {
			leadPath = p.GetImageRelPath()
			break
		}
	}
	if leadPath == "" {
		t.Fatalf("no leading picture among %+v", d.GetPictures())
	}
	if got := d.GetSummary().GetEvent().GetPictureImageRelPath(); got != leadPath {
		t.Fatalf("event lead %q, leading tile %q", got, leadPath)
	}
}

func TestSetPreferredLikeness(t *testing.T) {
	t.Cleanup(func() { _ = catalogsession.CloseAll() })
	dir, userID, _, artifactID, personID, likenessID := likenessFixture(t)
	saveLikeness(t, dir, userID, artifactID, personID, likenessID, writeCrop(t, 300, 200, 100))
	b := saveLikeness(t, dir, userID, artifactID, personID, likenessID, writeCrop(t, 300, 200, 200)).GetObservations()[0].GetId()
	entity := database.UUIDString(promoteInDir(t, dir, userID, personID, "").Entity.ID)
	set := func(observationID string) (*engine.SetPreferredLikenessResponse, error) {
		out, err := SetPreferredLikeness(marshalProto(t, &engine.SetPreferredLikenessRequest{
			ProjectDir: dir, UserId: userID, EntityId: entity, ObservationId: observationID,
		}))
		if err != nil {
			return nil, err
		}
		var resp engine.SetPreferredLikenessResponse
		if err := proto.Unmarshal(out, &resp); err != nil {
			t.Fatal(err)
		}
		return &resp, nil
	}
	detail := func() *engine.ConclusionDetail {
		t.Helper()
		out, err := GetConclusionDetail(marshalProto(t, &engine.GetConclusionDetailRequest{ProjectDir: dir, EntityId: entity}))
		if err != nil {
			t.Fatal(err)
		}
		var d engine.ConclusionDetail
		if err := proto.Unmarshal(out, &d); err != nil {
			t.Fatal(err)
		}
		return &d
	}
	contains := func(ids []string, id string) bool {
		for _, x := range ids {
			if x == id {
				return true
			}
		}
		return false
	}

	resp, err := set(b)
	if err != nil {
		t.Fatal(err)
	}
	if !contains(resp.GetEffects().GetHandles(), entity) || !contains(resp.GetEffects().GetHandleScopes(), entity) {
		t.Fatalf("effects %+v", resp.GetEffects())
	}
	d := detail()
	if len(d.GetPictures()) != 2 || d.GetPictures()[0].GetPreferred() || !d.GetPictures()[1].GetPreferred() {
		t.Fatalf("pictures %+v", d.GetPictures())
	}
	if d.GetPictures()[0].GetLeads() || !d.GetPictures()[1].GetLeads() {
		t.Fatalf("leads after choosing B %+v", d.GetPictures())
	}
	if d.GetSummary().GetPerson().GetPictureImageRelPath() != d.GetPictures()[1].GetImageRelPath() {
		t.Fatalf("lead %q, second tile %q", d.GetSummary().GetPerson().GetPictureImageRelPath(), d.GetPictures()[1].GetImageRelPath())
	}

	resp, err = set(b)
	if err != nil {
		t.Fatal(err)
	}
	if resp.GetEffects().GetRevision() != 0 {
		t.Fatalf("repeat wrote revision %d", resp.GetEffects().GetRevision())
	}

	if _, err := set(""); err != nil {
		t.Fatal(err)
	}
	d = detail()
	if d.GetPictures()[0].GetPreferred() || d.GetPictures()[1].GetPreferred() ||
		d.GetSummary().GetPerson().GetPictureImageRelPath() != d.GetPictures()[0].GetImageRelPath() {
		t.Fatalf("after clear %+v", d)
	}
	if !d.GetPictures()[0].GetLeads() || d.GetPictures()[1].GetLeads() {
		t.Fatalf("leads after clear %+v", d.GetPictures())
	}

	fresh, err := uuid.NewV7()
	if err != nil {
		t.Fatal(err)
	}
	_, err = set(fresh.String())
	var ae *apperr.Error
	if !errors.As(err, &ae) || ae.Code() != apperr.CodeCanonicalEntitiesInvalid {
		t.Fatalf("err = %v, want %s", err, apperr.CodeCanonicalEntitiesInvalid)
	}

	if _, err := set(b); err != nil {
		t.Fatal(err)
	}
	if _, err := DeleteObservation(marshalProto(t, &engine.DeleteObservationRequest{ProjectDir: dir, UserId: userID, ObservationId: b})); err != nil {
		t.Fatal(err)
	}
	d = detail()
	if len(d.GetPictures()) != 1 || d.GetSummary().GetPerson().GetPictureImageRelPath() != d.GetPictures()[0].GetImageRelPath() || d.GetPictures()[0].GetPreferred() {
		t.Fatalf("after delete %+v", d)
	}
}

func TestSetResearchLabel(t *testing.T) {
	t.Cleanup(func() { _ = catalogsession.CloseAll() })
	dir, userID, _ := promotableSubject(t)
	user := uuid.MustParse(userID)
	// Bare handles: no member Subject, so no recorded name, toponym or
	// participant titles them.
	handle := func(key string) string {
		t.Helper()
		var id string
		if err := withProjectCatalog(dir, func(c *database.Catalog) error {
			st, err := subjecttypes.Lookup(c, key, vocabkey.OriginProvenencia)
			if err != nil {
				return err
			}
			e, err := writes.Call(c, writes.Op{Action: "create_canonical_entity", UserID: user[:]}, func(tx *database.Tx) (canonicalentities.Entity, []rowchange.Change, error) {
				return canonicalentities.Create(tx, user[:], canonicalentities.CreateInput{SubjectTypeID: st.ID})
			})
			id = database.UUIDString(e.ID)
			return err
		}); err != nil {
			t.Fatal(err)
		}
		return id
	}
	set := func(entity, label string) (*engine.SetResearchLabelResponse, error) {
		var resp engine.SetResearchLabelResponse
		return &resp, rpc(t, SetResearchLabel, &engine.SetResearchLabelRequest{ProjectDir: dir, UserId: userID, EntityId: entity, Label: label}, &resp)
	}
	detail := func(entity string) *engine.ConclusionDetail {
		t.Helper()
		var d engine.ConclusionDetail
		mustRPC(t, GetConclusionDetail, &engine.GetConclusionDetailRequest{ProjectDir: dir, EntityId: entity}, &d)
		return &d
	}
	contains := func(ids []string, id string) bool { return slices.Contains(ids, id) }

	person := handle(vocabkey.Person)
	resp, err := set(person, " Mother of James ")
	if err != nil {
		t.Fatal(err)
	}
	if !contains(resp.GetEffects().GetHandles(), person) || !contains(resp.GetEffects().GetHandleScopes(), person) {
		t.Fatalf("effects %+v", resp.GetEffects())
	}
	assertLatestAuditAction(t, dir, "set_research_label")
	d := detail(person)
	if d.GetEntity().GetLabel() != "Mother of James" || titleSourceOf(t, d.GetSummary()) != engine.ConclusionTitleSource_CONCLUSION_TITLE_SOURCE_LABEL {
		t.Fatalf("detail %+v", d)
	}
	var hits engine.SearchCatalogResponse
	mustRPC(t, SearchCatalog, &engine.SearchCatalogRequest{
		ProjectDir: dir, Query: "Mother", Location: &engine.WorkspaceLocation{Section: workspacelocation.Persons}, Kinds: []string{search.KindPerson},
	}, &hits)
	if len(hits.GetHits()) != 1 {
		t.Fatalf("hits %+v", hits.GetHits())
	}

	for _, key := range []string{vocabkey.Place, vocabkey.Event} {
		id := handle(key)
		if _, err := set(id, "the Smith homestead"); err != nil {
			t.Fatal(err)
		}
		if got := titleSourceOf(t, detail(id).GetSummary()); got != engine.ConclusionTitleSource_CONCLUSION_TITLE_SOURCE_LABEL {
			t.Fatalf("%s title source %v", key, got)
		}
	}

	resp, err = set(person, "Mother of James")
	if err != nil || resp.GetEffects().GetRevision() != 0 {
		t.Fatalf("repeat %v %+v", err, resp.GetEffects())
	}
	if _, err := set(person, ""); err != nil {
		t.Fatal(err)
	}
	if got := titleSourceOf(t, detail(person).GetSummary()); got != engine.ConclusionTitleSource_CONCLUSION_TITLE_SOURCE_REF {
		t.Fatalf("after clear %v", got)
	}

	fresh, err := uuid.NewV7()
	if err != nil {
		t.Fatal(err)
	}
	_, err = set(fresh.String(), "x")
	var ae *apperr.Error
	if !errors.As(err, &ae) || ae.Code() != apperr.CodeCanonicalEntitiesInvalid {
		t.Fatalf("err = %v, want %s", err, apperr.CodeCanonicalEntitiesInvalid)
	}
	if _, err := SetResearchLabel([]byte{0xff, 0xff, 0xff, 0xff}); err == nil {
		t.Fatal("bad proto accepted")
	}
}

// derivedRowsFixture is a Person with a cited name who took part in an Event
// that is a birth on a date, both promoted.
func derivedRowsFixture(t *testing.T) (dir string, person, event promote.Result) {
	t.Helper()
	dir, userID, _, artifactID, personID, eventID, personProp, eventProp, roleProp, _ := connectFixture(t)

	termID := func(propertyID, key string) string {
		t.Helper()
		out, err := ListPropertyTerms(marshalProto(t, &engine.ListPropertyTermsRequest{ProjectDir: dir, PropertyId: propertyID}))
		if err != nil {
			t.Fatal(err)
		}
		var terms engine.ListPropertyTermsResponse
		if err := proto.Unmarshal(out, &terms); err != nil {
			t.Fatal(err)
		}
		for _, term := range terms.GetTerms() {
			if term.GetKey() == key {
				return term.GetId()
			}
		}
		t.Fatalf("no term %q", key)
		return ""
	}
	eventTypeProp := propertyIDByKey(t, dir, "event_type")
	dateProp := propertyIDByKey(t, dir, "date")

	if _, err := CreateCitedBridge(marshalProto(t, &engine.CreateCitedBridgeRequest{
		ProjectDir: dir, UserId: userID, FromSubjectId: personID, ToSubjectId: eventID,
		BridgeTypeKey: "participation", ArtifactId: artifactID, LocatorJson: depictionvaluetest.Locator,
		Observations: []*engine.ObservationDraft{
			{PropertyId: personProp, ValueSubjectId: personID},
			{PropertyId: eventProp, ValueSubjectId: eventID},
			{PropertyId: roleProp, ValueTermId: termID(roleProp, "subject")},
		},
	})); err != nil {
		t.Fatal(err)
	}
	day := func() *engine.DateValueInput {
		y, m, d := int32(1817), int32(5), int32(14)
		return &engine.DateValueInput{Kind: "point", Calendar: "gregorian", StartYear: &y, StartMonth: &m, StartDay: &d}
	}
	for i, drafts := range [][]*engine.ObservationDraft{
		{
			{SubjectId: eventID, PropertyId: eventTypeProp, ValueTermId: termID(eventTypeProp, "birth")},
			{SubjectId: eventID, PropertyId: dateProp, Date: day()},
		},
		{{SubjectId: eventID, PropertyId: dateProp, Date: day()}},
	} {
		if _, err := CreateCitationWithObservations(marshalProto(t, &engine.CreateCitationWithObservationsRequest{
			ProjectDir: dir, UserId: userID, ArtifactId: artifactID, GraphId: graphLinking(t, dir, artifactID), LocatorJson: depictionvaluetest.Locator, Observations: drafts,
		})); err != nil {
			t.Fatalf("citation %d: %v", i, err)
		}
	}
	if _, err := CreateCitationWithObservations(marshalProto(t, &engine.CreateCitationWithObservationsRequest{
		ProjectDir: dir, UserId: userID, ArtifactId: artifactID, GraphId: graphLinking(t, dir, artifactID), LocatorJson: depictionvaluetest.Locator,
		Observations: []*engine.ObservationDraft{{SubjectId: personID, PropertyId: propertyIDByKey(t, dir, "name"), Name: &engine.NameValueInput{Form: "Ada Lovelace"}}},
	})); err != nil {
		t.Fatalf("name citation: %v", err)
	}
	person = promoteInDir(t, dir, userID, personID, "")
	event = promoteInDir(t, dir, userID, eventID, "")
	return dir, person, event
}

func TestGetConclusionDetailCarriesDerivedRows(t *testing.T) {
	t.Cleanup(func() { _ = catalogsession.CloseAll() })
	dir, person, event := derivedRowsFixture(t)

	out, err := GetConclusionDetail(marshalProto(t, &engine.GetConclusionDetailRequest{ProjectDir: dir, EntityId: database.UUIDString(person.Entity.ID)}))
	if err != nil {
		t.Fatal(err)
	}
	var d engine.ConclusionDetail
	if err := proto.Unmarshal(out, &d); err != nil {
		t.Fatal(err)
	}
	rows := d.GetDerivedRows()
	if len(rows) != 1 || rows[0].GetKind() != engine.DerivedRowKind_DERIVED_ROW_KIND_BIRTH_DATE || len(rows[0].GetOwners()) != 1 {
		t.Fatalf("derived rows %+v", rows)
	}
	wantInputs(t, d.GetInputs(), []string{database.UUIDString(person.Entity.ID), database.UUIDString(event.Entity.ID)}, nil, nil)
	owner := rows[0].GetOwners()[0]
	if owner.GetEntity().GetId() != database.UUIDString(event.Entity.ID) || owner.GetEvent().GetEntity().GetId() != database.UUIDString(event.Entity.ID) {
		t.Fatalf("owner %+v", owner)
	}
	if owner.GetPlace() != nil {
		t.Fatalf("a date owner holds a Place: %+v", owner.GetPlace())
	}
	if owner.GetField().GetPropertyKey() != "date" || len(owner.GetField().GetOutcomes()) != 0 || owner.GetField().GetRecordCounts().GetRecords() != 2 {
		t.Fatalf("owner field %+v", owner.GetField())
	}
}
