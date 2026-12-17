package handlers

import (
	"maps"
	"slices"
	"strings"
	"testing"

	"github.com/Jake-Robins-Studios/provenencia/api/proto/engine"
	"github.com/Jake-Robins-Studios/provenencia/core/catalogsession"
	"github.com/Jake-Robins-Studios/provenencia/core/database"
	"github.com/Jake-Robins-Studios/provenencia/core/database/artifacts"
	"github.com/Jake-Robins-Studios/provenencia/core/database/artifacts/artifactstest"
	"github.com/Jake-Robins-Studios/provenencia/core/database/canonicalentities"
	"github.com/Jake-Robins-Studios/provenencia/core/database/conclusionsummaries"
	"github.com/Jake-Robins-Studios/provenencia/core/database/conclusionsummaries/conclusionsummariestest"
	"github.com/Jake-Robins-Studios/provenencia/core/database/evidencegraphs/evidencegraphstest"
	"github.com/Jake-Robins-Studios/provenencia/core/database/observations"
	"github.com/Jake-Robins-Studios/provenencia/core/database/observations/observationstest"
	"github.com/Jake-Robins-Studios/provenencia/core/database/promote"
	"github.com/Jake-Robins-Studios/provenencia/core/database/promote/promotetest"
	"github.com/Jake-Robins-Studios/provenencia/core/database/properties"
	"github.com/Jake-Robins-Studios/provenencia/core/database/propertyterms"
	"github.com/Jake-Robins-Studios/provenencia/core/database/rowchange"
	"github.com/Jake-Robins-Studios/provenencia/core/database/subjects/subjectstest"
	"github.com/Jake-Robins-Studios/provenencia/core/database/subjecttypes"
	"github.com/Jake-Robins-Studios/provenencia/core/datevalue"
	"github.com/Jake-Robins-Studios/provenencia/core/datevalue/datevaluetest"
	"github.com/Jake-Robins-Studios/provenencia/core/depictionvalue/depictionvaluetest"
	"github.com/Jake-Robins-Studios/provenencia/core/eventtitle"
	"github.com/Jake-Robins-Studios/provenencia/core/namevalue"
	"github.com/Jake-Robins-Studios/provenencia/core/namevalue/namevaluetest"
	"github.com/Jake-Robins-Studios/provenencia/core/propertymeta"
	"github.com/Jake-Robins-Studios/provenencia/core/valuecompare"
	"github.com/Jake-Robins-Studios/provenencia/core/vocabkey"
	"github.com/Jake-Robins-Studios/provenencia/core/vocabkey/vocabkeytest"
	"github.com/Jake-Robins-Studios/provenencia/core/workspacelocation"
	"github.com/Jake-Robins-Studios/provenencia/core/writes"
	"github.com/google/uuid"
	"google.golang.org/protobuf/proto"
)

// namedPerson promotes a person Subject with two disagreeing name
// Observations and returns the project dir and the handle ref.
func namedPerson(t *testing.T) (dir, handleRef string) {
	t.Helper()
	dir, userIDStr, subjectIDStr := promotableSubject(t)
	subjectID, userID := uuid.MustParse(subjectIDStr), uuid.MustParse(userIDStr)
	if err := withProjectCatalog(dir, func(c *database.Catalog) error {
		name, err := properties.Lookup(c, "name", vocabkey.OriginProvenencia)
		if err != nil {
			return err
		}
		var sourceID, graphID []byte
		db, err := c.DB()
		if err != nil {
			return err
		}
		if err := db.QueryRow(`SELECT source_id, graph_id FROM subjects WHERE id = ?`, subjectID[:]).Scan(&sourceID, &graphID); err != nil {
			return err
		}
		art, err := artifactstest.Create(c, userID[:], artifacts.CreateInput{SourceID: sourceID, Label: "Scan"})
		if err != nil {
			return err
		}
		_, _, err = observationstest.Cite(c, userID[:], graphID, art.ID, depictionvaluetest.Locator, []observations.Input{
			{SubjectID: subjectID[:], PropertyID: name.ID, Name: &namevalue.Value{Form: "James Robins", Parts: []namevalue.Part{
				{Idx: 0, Value: "James", Type: namevalue.PartTypeGiven}, {Idx: 1, Value: "Robins", Type: namevalue.PartTypeSurname},
			}}},
			{SubjectID: subjectID[:], PropertyID: name.ID, Name: namevaluetest.Western("Kenneth Robins")},
		}...)
		return err
	}); err != nil {
		t.Fatal(err)
	}
	return dir, promoteInDir(t, dir, userIDStr, subjectIDStr, "").Entity.Ref
}

func TestListConclusionSummaries(t *testing.T) {
	runRPC(t, ListConclusionSummaries, []rpcTest{
		{name: "bad proto", raw: []byte{0xff}, wantErr: true},
		{
			name: "person empty project lists nothing",
			reqFn: func(t *testing.T) proto.Message {
				dir, _, _, _ := subjectFixture(t)
				return &engine.ListConclusionSummariesRequest{Kind: vocabkey.Person, ProjectDir: dir}
			},
			want:  &engine.ListConclusionSummariesResponse{},
			exact: true,
		},
		{
			name: "person promoted Person carries its auto-reconciled name and value count",
			reqFn: func(t *testing.T) proto.Message {
				dir, _ := namedPerson(t)
				return &engine.ListConclusionSummariesRequest{Kind: vocabkey.Person, ProjectDir: dir}
			},
			after: func(t *testing.T, out []byte, _ proto.Message) {
				var resp engine.ListConclusionSummariesResponse
				if err := proto.Unmarshal(out, &resp); err != nil {
					t.Fatal(err)
				}
				if len(personRows(resp.Summaries)) != 1 {
					t.Fatalf("%+v", personRows(resp.Summaries))
				}
				h := personRows(resp.Summaries)[0]
				// James Robins + Kenneth Robins reconcile into one name (S9-13b).
				if !strings.HasPrefix(h.Entity.GetRef(), "PER-") || h.GetNameValueCount() != 1 {
					t.Fatalf("%+v", h)
				}
				if h.GetUpdatedRevision() <= 0 || h.GetUpdatedAt() == "" {
					t.Fatalf("updated %d %q", h.GetUpdatedRevision(), h.GetUpdatedAt())
				}
				if h.GetPictureImageRelPath() != "" {
					t.Fatalf("picture path %q on a person without one", h.GetPictureImageRelPath())
				}
				n := h.GetName()
				if n.GetForm() != "James Kenneth Robins" || len(n.GetParts()) != 3 || n.GetParts()[2].GetType() != namevalue.PartTypeSurname {
					t.Fatalf("name %+v", n)
				}
			},
		},
		{
			name: "person every row carries a list key in list order",
			reqFn: func(t *testing.T) proto.Message {
				dir, _ := namedPerson(t)
				return &engine.ListConclusionSummariesRequest{Kind: vocabkey.Person, ProjectDir: dir}
			},
			after: func(t *testing.T, out []byte, _ proto.Message) {
				var resp engine.ListConclusionSummariesResponse
				if err := proto.Unmarshal(out, &resp); err != nil {
					t.Fatal(err)
				}
				if len(personRows(resp.Summaries)) == 0 {
					t.Fatal("no rows")
				}
				for i, h := range personRows(resp.Summaries) {
					if h.GetListKey().GetRef() == "" || strings.ToLower(h.GetEntity().GetRef()) != h.GetListKey().GetRef() {
						t.Fatalf("row %d: list key %+v", i, h.GetListKey())
					}
					if i > 0 && !listKeyBefore(personRows(resp.Summaries)[i-1].GetListKey(), h.GetListKey()) {
						t.Fatalf("keys do not increase at row %d", i)
					}
				}
			},
		},
		{
			name: "person filtered to one person",
			reqFn: func(t *testing.T) proto.Message {
				dir, id := namedPersonID(t)
				return &engine.ListConclusionSummariesRequest{Kind: vocabkey.Person, ProjectDir: dir, EntityIds: []string{id, uuid.Must(uuid.NewV7()).String()}}
			},
			after: func(t *testing.T, out []byte, req proto.Message) {
				var resp engine.ListConclusionSummariesResponse
				if err := proto.Unmarshal(out, &resp); err != nil {
					t.Fatal(err)
				}
				if len(personRows(resp.Summaries)) != 1 {
					t.Fatalf("%+v", personRows(resp.Summaries))
				}
				dir := req.(*engine.ListConclusionSummariesRequest).GetProjectDir()
				raw, err := ListConclusionSummaries(marshalProto(t, &engine.ListConclusionSummariesRequest{Kind: vocabkey.Person, ProjectDir: dir}))
				if err != nil {
					t.Fatal(err)
				}
				var wholeResp engine.ListConclusionSummariesResponse
				if err := proto.Unmarshal(raw, &wholeResp); err != nil {
					t.Fatal(err)
				}
				all := personRows(wholeResp.Summaries)
				if len(all) != 1 || !proto.Equal(all[0], personRows(resp.Summaries)[0]) || personRows(resp.Summaries)[0].GetListKey().GetRef() == "" {
					t.Fatalf("filtered %+v, whole %+v", personRows(resp.Summaries), all)
				}
			},
		},
		{
			name: "person a malformed id is an error",
			reqFn: func(t *testing.T) proto.Message {
				dir, _ := namedPerson(t)
				return &engine.ListConclusionSummariesRequest{Kind: vocabkey.Person, ProjectDir: dir, EntityIds: []string{"not-an-id"}}
			},
			wantErr: true,
		},
		{
			name: "person a Person with a likeness carries its image path",
			reqFn: func(t *testing.T) proto.Message {
				dir, userID, _, artifactID, personID, likenessID := likenessFixture(t)
				saveLikeness(t, dir, userID, artifactID, personID, likenessID, writeCrop(t, 300, 200, 128))
				promoteInDir(t, dir, userID, personID, "")
				return &engine.ListConclusionSummariesRequest{Kind: vocabkey.Person, ProjectDir: dir}
			},
			after: func(t *testing.T, out []byte, _ proto.Message) {
				var resp engine.ListConclusionSummariesResponse
				if err := proto.Unmarshal(out, &resp); err != nil {
					t.Fatal(err)
				}
				if len(personRows(resp.Summaries)) != 1 {
					t.Fatalf("%+v", personRows(resp.Summaries))
				}
				if p := personRows(resp.Summaries)[0].GetPictureImageRelPath(); !objectPathPattern.MatchString(p) || !strings.HasSuffix(p, ".png") {
					t.Fatalf("picture path %q", p)
				}
			},
		},
		{
			name: "event empty project lists nothing",
			reqFn: func(t *testing.T) proto.Message {
				dir, _, _, _ := subjectFixture(t)
				return &engine.ListConclusionSummariesRequest{Kind: vocabkey.Event, ProjectDir: dir}
			},
			want:  &engine.ListConclusionSummariesResponse{},
			exact: true,
		},
		{
			name: "event promoted Event carries its name, type, and date",
			reqFn: func(t *testing.T) proto.Message {
				dir, _ := citedEvent(t)
				return &engine.ListConclusionSummariesRequest{Kind: vocabkey.Event, ProjectDir: dir}
			},
			after: func(t *testing.T, out []byte, _ proto.Message) {
				var resp engine.ListConclusionSummariesResponse
				if err := proto.Unmarshal(out, &resp); err != nil {
					t.Fatal(err)
				}
				if len(eventRows(resp.Summaries)) != 1 {
					t.Fatalf("%+v", eventRows(resp.Summaries))
				}
				h := eventRows(resp.Summaries)[0]
				if !strings.HasPrefix(h.Entity.GetRef(), "EVT-") || h.GetEventName() != "The Great Fire" || h.GetEventNameCount() != 1 {
					t.Fatalf("%+v", h)
				}
				if h.GetUpdatedRevision() <= 0 || h.GetUpdatedAt() == "" {
					t.Fatalf("updated %d %q", h.GetUpdatedRevision(), h.GetUpdatedAt())
				}
				if h.GetEventType().GetKey() != "birth" || h.GetEventType().GetLabel() != "Birth" {
					t.Fatalf("type %v", h.GetEventType())
				}
				if d := h.GetDating(); d.GetKind() != engine.DatingKind_DATING_KIND_OCCURRENCE || d.GetLow().GetStartYear() != 1849 || d.GetHigh() != nil || d.GetOpenLow() || d.GetOpenHigh() {
					t.Fatalf("dating %v", d)
				}
			},
		},
		{
			name: "event filtered to one event",
			reqFn: func(t *testing.T) proto.Message {
				dir, _ := citedEvent(t)
				all := eventRows(listedConclusions(t, &engine.ListConclusionSummariesRequest{Kind: vocabkey.Event, ProjectDir: dir}))
				return &engine.ListConclusionSummariesRequest{Kind: vocabkey.Event, ProjectDir: dir, EntityIds: []string{all[0].GetEntity().GetId(), uuid.Must(uuid.NewV7()).String()}}
			},
			after: func(t *testing.T, out []byte, req proto.Message) {
				var resp engine.ListConclusionSummariesResponse
				if err := proto.Unmarshal(out, &resp); err != nil {
					t.Fatal(err)
				}
				whole := eventRows(listedConclusions(t, &engine.ListConclusionSummariesRequest{Kind: vocabkey.Event, ProjectDir: req.(*engine.ListConclusionSummariesRequest).GetProjectDir()}))
				if len(eventRows(resp.Summaries)) != 1 || len(whole) != 1 || !proto.Equal(whole[0], eventRows(resp.Summaries)[0]) || eventRows(resp.Summaries)[0].GetListKey().GetLast() || len(eventRows(resp.Summaries)[0].GetListKey().GetPrimary()) != 8 {
					t.Fatalf("filtered %+v, whole %+v", eventRows(resp.Summaries), whole)
				}
			},
		},
		{
			name: "place empty project lists nothing",
			reqFn: func(t *testing.T) proto.Message {
				dir, _, _, _ := subjectFixture(t)
				return &engine.ListConclusionSummariesRequest{Kind: vocabkey.Place, ProjectDir: dir}
			},
			want:  &engine.ListConclusionSummariesResponse{},
			exact: true,
		},
		{
			name: "place promoted Place carries every kept toponym",
			reqFn: func(t *testing.T) proto.Message {
				dir, _ := citedPlace(t)
				return &engine.ListConclusionSummariesRequest{Kind: vocabkey.Place, ProjectDir: dir}
			},
			after: func(t *testing.T, out []byte, _ proto.Message) {
				var resp engine.ListConclusionSummariesResponse
				if err := proto.Unmarshal(out, &resp); err != nil {
					t.Fatal(err)
				}
				if len(placeRows(resp.Summaries)) != 1 || len(placeRows(resp.Summaries)[0].GetNames()) != 2 ||
					placeRows(resp.Summaries)[0].GetNames()[0] != "York" || placeRows(resp.Summaries)[0].GetNames()[1] != "Toronto" ||
					placeRows(resp.Summaries)[0].GetKind() != "" || len(placeRows(resp.Summaries)[0].GetParents()) != 0 ||
					placeRows(resp.Summaries)[0].GetDating().GetKind() != engine.DatingKind_DATING_KIND_UNSPECIFIED ||
					len(placeRows(resp.Summaries)[0].GetDatingProperties()) != 3 {
					t.Fatalf("%+v", placeRows(resp.Summaries))
				}
				if h := placeRows(resp.Summaries)[0]; h.GetUpdatedRevision() <= 0 || h.GetUpdatedAt() == "" {
					t.Fatalf("updated %d %q", h.GetUpdatedRevision(), h.GetUpdatedAt())
				}
			},
		},
		{
			name: "place filtered to one place",
			reqFn: func(t *testing.T) proto.Message {
				dir, _ := citedPlace(t)
				all := placeRows(listedConclusions(t, &engine.ListConclusionSummariesRequest{Kind: vocabkey.Place, ProjectDir: dir}))
				return &engine.ListConclusionSummariesRequest{Kind: vocabkey.Place, ProjectDir: dir, EntityIds: []string{all[0].GetEntity().GetId(), uuid.Must(uuid.NewV7()).String()}}
			},
			after: func(t *testing.T, out []byte, req proto.Message) {
				var resp engine.ListConclusionSummariesResponse
				if err := proto.Unmarshal(out, &resp); err != nil {
					t.Fatal(err)
				}
				whole := placeRows(listedConclusions(t, &engine.ListConclusionSummariesRequest{Kind: vocabkey.Place, ProjectDir: req.(*engine.ListConclusionSummariesRequest).GetProjectDir()}))
				if len(placeRows(resp.Summaries)) != 1 || len(whole) != 1 || !proto.Equal(whole[0], placeRows(resp.Summaries)[0]) || len(placeRows(resp.Summaries)[0].GetListKey().GetPrimary()) == 0 {
					t.Fatalf("filtered %+v, whole %+v", placeRows(resp.Summaries), whole)
				}
			},
		},
		{
			name: "organization lists nothing in an empty project",
			reqFn: func(t *testing.T) proto.Message {
				dir, _, _, _ := subjectFixture(t)
				return &engine.ListConclusionSummariesRequest{Kind: vocabkey.Organization, ProjectDir: dir}
			},
			want:  &engine.ListConclusionSummariesResponse{},
			exact: true,
		},
		{
			name: "organization carries its names, type and list key",
			reqFn: func(t *testing.T) proto.Message {
				dir, _ := citedOrganization(t)
				return &engine.ListConclusionSummariesRequest{Kind: vocabkey.Organization, ProjectDir: dir}
			},
			after: func(t *testing.T, out []byte, _ proto.Message) {
				var resp engine.ListConclusionSummariesResponse
				if err := proto.Unmarshal(out, &resp); err != nil {
					t.Fatal(err)
				}
				rows := organizationRows(resp.Summaries)
				if len(rows) != 1 || !slices.Equal(rows[0].GetNames(), []string{"Smith", "Smith family"}) || rows[0].GetType().GetTerm().GetKey() != "household" {
					t.Fatalf("%+v", resp.Summaries)
				}
				if h := rows[0]; h.GetUpdatedRevision() <= 0 || h.GetUpdatedAt() == "" || h.GetListKey().GetRef() == "" || len(h.GetListKey().GetPrimary()) == 0 {
					t.Fatalf("list fields %+v", h)
				}
			},
		},
		{
			name: "organization filtered to one organization",
			reqFn: func(t *testing.T) proto.Message {
				dir, id := citedOrganization(t)
				return &engine.ListConclusionSummariesRequest{Kind: vocabkey.Organization, ProjectDir: dir, EntityIds: []string{id, uuid.Must(uuid.NewV7()).String()}}
			},
			after: func(t *testing.T, out []byte, req proto.Message) {
				var resp engine.ListConclusionSummariesResponse
				if err := proto.Unmarshal(out, &resp); err != nil {
					t.Fatal(err)
				}
				whole := listedConclusions(t, &engine.ListConclusionSummariesRequest{Kind: vocabkey.Organization, ProjectDir: req.(*engine.ListConclusionSummariesRequest).GetProjectDir()})
				if len(resp.Summaries) != 1 || len(whole) != 1 || !proto.Equal(whole[0], resp.Summaries[0]) {
					t.Fatalf("filtered %+v, whole %+v", resp.Summaries, whole)
				}
			},
		},
		{
			name: "an unknown kind is an internal error",
			reqFn: func(t *testing.T) proto.Message {
				dir, _, _, _ := subjectFixture(t)
				return &engine.ListConclusionSummariesRequest{Kind: "widget", ProjectDir: dir}
			},
			wantErr: true,
		},
	})
}

// casesOf is the wire cases of one kind among rows.
func casesOf[T any](rows []*engine.ConclusionSummary, get func(*engine.ConclusionSummary) T) []T {
	var out []T
	for _, r := range rows {
		out = append(out, get(r))
	}
	return out
}

func personRows(rows []*engine.ConclusionSummary) []*engine.PersonSummary {
	return casesOf(rows, (*engine.ConclusionSummary).GetPerson)
}

func eventRows(rows []*engine.ConclusionSummary) []*engine.EventSummary {
	return casesOf(rows, (*engine.ConclusionSummary).GetEvent)
}

func placeRows(rows []*engine.ConclusionSummary) []*engine.PlaceSummary {
	return casesOf(rows, (*engine.ConclusionSummary).GetPlace)
}

func organizationRows(rows []*engine.ConclusionSummary) []*engine.OrganizationSummary {
	return casesOf(rows, (*engine.ConclusionSummary).GetOrganization)
}

// listedConclusions is the rows ListConclusionSummaries returns for req.
func listedConclusions(t *testing.T, req *engine.ListConclusionSummariesRequest) []*engine.ConclusionSummary {
	t.Helper()
	raw, err := ListConclusionSummaries(marshalProto(t, req))
	if err != nil {
		t.Fatal(err)
	}
	var resp engine.ListConclusionSummariesResponse
	if err := proto.Unmarshal(raw, &resp); err != nil {
		t.Fatal(err)
	}
	return resp.Summaries
}

func namedPersonID(t *testing.T) (dir, id string) {
	t.Helper()
	dir, ref := namedPerson(t)
	for _, h := range personRows(listedConclusions(t, &engine.ListConclusionSummariesRequest{Kind: vocabkey.Person, ProjectDir: dir})) {
		if h.GetEntity().GetRef() == ref {
			return dir, h.GetEntity().GetId()
		}
	}
	t.Fatalf("no summary for %s", ref)
	return "", ""
}

// citedEvent promotes an event with a recorded name, a birth type, and a date.
func citedEvent(t *testing.T) (dir, entityID string) {
	t.Helper()
	dir, user, sourceID, _ := subjectFixture(t)
	userID, err := uuid.Parse(user)
	if err != nil {
		t.Fatal(err)
	}
	source, err := uuid.Parse(sourceID)
	if err != nil {
		t.Fatal(err)
	}
	var subjectID []byte
	if err := withProjectCatalog(dir, func(c *database.Catalog) error {
		graph := evidencegraphstest.SoleGraph(t, c, source[:]).ID
		s := subjectstest.On(t, c, userID[:], graph, "event", "")
		subjectID = s.ID
		name, err := properties.Lookup(c, "event_name", vocabkey.OriginProvenencia)
		if err != nil {
			return err
		}
		eventType, err := properties.Lookup(c, "event_type", vocabkey.OriginProvenencia)
		if err != nil {
			return err
		}
		term, err := propertyterms.Lookup(c, eventType.ID, "birth", vocabkey.OriginProvenencia)
		if err != nil {
			return err
		}
		dateProp, err := properties.Lookup(c, "date", vocabkey.OriginProvenencia)
		if err != nil {
			return err
		}
		art, err := artifactstest.Create(c, userID[:], artifacts.CreateInput{SourceID: source[:], Label: "Scan"})
		if err != nil {
			return err
		}
		_, _, err = observationstest.Cite(c, userID[:], s.GraphID, art.ID, depictionvaluetest.Locator, []observations.Input{
			{SubjectID: s.ID, PropertyID: name.ID, Scalar: propertymeta.TextScalar("The Great Fire")},
			{SubjectID: s.ID, PropertyID: eventType.ID, ValueTermID: term.ID},
			{SubjectID: s.ID, PropertyID: dateProp.ID, Date: datevaluetest.YMD(1849, 0, 0)},
		}...)
		if err != nil {
			return err
		}
		p := promotetest.Save(t, c, userID[:], promote.Input{SubjectID: subjectID})
		entityID = database.UUIDString(p.Entity.ID)
		return nil
	}); err != nil {
		t.Fatal(err)
	}
	return dir, entityID
}

// citedPlace promotes a Place named York and Toronto.
func citedPlace(t *testing.T) (dir, entityID string) {
	t.Helper()
	dir, user, sourceID, _ := subjectFixture(t)
	userID, err := uuid.Parse(user)
	if err != nil {
		t.Fatal(err)
	}
	source, err := uuid.Parse(sourceID)
	if err != nil {
		t.Fatal(err)
	}
	if err := withProjectCatalog(dir, func(c *database.Catalog) error {
		graph := evidencegraphstest.SoleGraph(t, c, source[:]).ID
		s := subjectstest.On(t, c, userID[:], graph, "place", "")
		toponym, err := properties.Lookup(c, "toponym", vocabkey.OriginProvenencia)
		if err != nil {
			return err
		}
		art, err := artifactstest.Create(c, userID[:], artifacts.CreateInput{SourceID: source[:], Label: "Scan"})
		if err != nil {
			return err
		}
		_, _, err = observationstest.Cite(c, userID[:], s.GraphID, art.ID, depictionvaluetest.Locator, []observations.Input{
			{SubjectID: s.ID, PropertyID: toponym.ID, Scalar: propertymeta.TextScalar("York")},
			{SubjectID: s.ID, PropertyID: toponym.ID, Scalar: propertymeta.TextScalar("Toronto")},
		}...)
		if err != nil {
			return err
		}
		p := promotetest.Save(t, c, userID[:], promote.Input{SubjectID: s.ID})
		entityID = database.UUIDString(p.Entity.ID)
		return nil
	}); err != nil {
		t.Fatal(err)
	}
	return dir, entityID
}

// citedOrganization promotes an organization named Smith and Smith family of
// type household.
func citedOrganization(t *testing.T) (dir, entityID string) {
	t.Helper()
	dir, user, sourceID, _ := subjectFixture(t)
	userID, err := uuid.Parse(user)
	if err != nil {
		t.Fatal(err)
	}
	source, err := uuid.Parse(sourceID)
	if err != nil {
		t.Fatal(err)
	}
	if err := withProjectCatalog(dir, func(c *database.Catalog) error {
		graph := evidencegraphstest.SoleGraph(t, c, source[:]).ID
		s := subjectstest.On(t, c, userID[:], graph, "organization", "")
		name, err := properties.Lookup(c, "organization_name", vocabkey.OriginProvenencia)
		if err != nil {
			return err
		}
		typ, err := properties.Lookup(c, "organization_type", vocabkey.OriginProvenencia)
		if err != nil {
			return err
		}
		household, err := propertyterms.Lookup(c, typ.ID, "household", vocabkey.OriginProvenencia)
		if err != nil {
			return err
		}
		art, err := artifactstest.Create(c, userID[:], artifacts.CreateInput{SourceID: source[:], Label: "Scan"})
		if err != nil {
			return err
		}
		_, _, err = observationstest.Cite(c, userID[:], s.GraphID, art.ID, depictionvaluetest.Locator, []observations.Input{
			{SubjectID: s.ID, PropertyID: name.ID, Scalar: propertymeta.TextScalar("Smith")},
			{SubjectID: s.ID, PropertyID: name.ID, Scalar: propertymeta.TextScalar("Smith family")},
			{SubjectID: s.ID, PropertyID: typ.ID, ValueTermID: household.ID},
		}...)
		if err != nil {
			return err
		}
		p := promotetest.Save(t, c, userID[:], promote.Input{SubjectID: s.ID})
		entityID = database.UUIDString(p.Entity.ID)
		return nil
	}); err != nil {
		t.Fatal(err)
	}
	return dir, entityID
}

func TestWorkspaceNavCountsConclusionHandles(t *testing.T) {
	dir, _ := namedPerson(t)
	t.Cleanup(func() { _ = catalogsession.CloseAll() })
	// One event and two place handles, minted directly: the count is of
	// handles, whatever their members.
	if err := withProjectCatalog(dir, func(c *database.Catalog) error {
		db, err := c.DB()
		if err != nil {
			return err
		}
		var userID []byte
		if err := db.QueryRow(`SELECT id FROM users LIMIT 1`).Scan(&userID); err != nil {
			return err
		}
		for _, key := range []string{"event", "place", "place"} {
			st, err := subjecttypes.Lookup(c, key, vocabkey.OriginProvenencia)
			if err != nil {
				return err
			}
			if _, err := writes.Call(c, writes.Op{Action: "create_canonical_entity", UserID: userID}, func(tx *database.Tx) (canonicalentities.Entity, []rowchange.Change, error) {
				return canonicalentities.Create(tx, userID, canonicalentities.CreateInput{SubjectTypeID: st.ID})
			}); err != nil {
				return err
			}
		}
		return nil
	}); err != nil {
		t.Fatal(err)
	}
	out, err := GetWorkspaceNavCounts(marshalProto(t, &engine.GetWorkspaceNavCountsRequest{ProjectDir: dir}))
	if err != nil {
		t.Fatal(err)
	}
	var resp engine.GetWorkspaceNavCountsResponse
	if err := proto.Unmarshal(out, &resp); err != nil {
		t.Fatal(err)
	}
	if want := conclusionCounts(1, 1, 2, 0); !slices.EqualFunc(resp.GetConclusions(), want, func(a, b *engine.ConclusionCount) bool { return proto.Equal(a, b) }) {
		t.Fatalf("conclusions %v, want %v", resp.GetConclusions(), want)
	}
}

// membershipsIn lists the memberships of the sole Evidence graph of the project's
// first Subject.
func membershipsIn(t *testing.T, dir string) []*engine.SubjectMembership {
	t.Helper()
	var sourceID string
	if err := withProjectCatalog(dir, func(c *database.Catalog) error {
		db, err := c.DB()
		if err != nil {
			return err
		}
		var id []byte
		if err := db.QueryRow(`SELECT source_id FROM subjects LIMIT 1`).Scan(&id); err != nil {
			return err
		}
		sourceID = database.UUIDString(id)
		return nil
	}); err != nil {
		t.Fatal(err)
	}
	var resp engine.ListSubjectMembershipsResponse
	mustRPC(t, ListSubjectMemberships, &engine.ListSubjectMembershipsRequest{ProjectDir: dir, GraphId: soleGraphID(t, dir, sourceID)}, &resp)
	return resp.Memberships
}

func TestListSubjectMembershipsCarrySummaries(t *testing.T) {
	t.Cleanup(func() { _ = catalogsession.CloseAll() })
	t.Run("person", func(t *testing.T) {
		dir, ref := namedPerson(t)
		got := membershipsIn(t, dir)
		if len(got) != 1 || got[0].Entity.GetRef() != ref {
			t.Fatalf("%+v", got)
		}
		wantLocation(t, got[0], workspacelocation.Persons)
		person := got[0].GetSummary().GetPerson()
		if person.GetName().GetForm() != "James Kenneth Robins" || person.GetTitleSource() != engine.ConclusionTitleSource_CONCLUSION_TITLE_SOURCE_NAME {
			t.Fatalf("summary %+v", got[0].GetSummary())
		}
		// The membership's summary is the list row's.
		list := personRows(listedConclusions(t, &engine.ListConclusionSummariesRequest{Kind: vocabkey.Person, ProjectDir: dir}))
		if len(list) != 1 || !proto.Equal(list[0].GetName(), person.GetName()) ||
			list[0].GetTitleSource() != person.GetTitleSource() {
			t.Fatalf("list row %+v, membership %+v", list, person)
		}
	})
	t.Run("event", func(t *testing.T) {
		dir, _ := citedEvent(t)
		got := membershipsIn(t, dir)
		if len(got) != 1 || got[0].GetSummary().GetEvent().GetTitle().GetRecordedName() != "The Great Fire" ||
			got[0].GetSummary().GetEvent().GetTitleSource() != engine.ConclusionTitleSource_CONCLUSION_TITLE_SOURCE_NAME {
			t.Fatalf("%+v", got)
		}
		wantLocation(t, got[0], workspacelocation.Events)
	})
	t.Run("place", func(t *testing.T) {
		dir, _ := citedPlace(t)
		got := membershipsIn(t, dir)
		if len(got) != 1 || got[0].GetSummary().GetPlace().GetNames()[0] != "York" ||
			got[0].GetSummary().GetPlace().GetTitleSource() != engine.ConclusionTitleSource_CONCLUSION_TITLE_SOURCE_NAME {
			t.Fatalf("%+v", got)
		}
		wantLocation(t, got[0], workspacelocation.Places)
	})
	t.Run("organization", func(t *testing.T) {
		dir, _ := citedOrganization(t)
		got := membershipsIn(t, dir)
		if len(got) != 1 || got[0].GetSummary().GetOrganization().GetNames()[0] != "Smith" ||
			got[0].GetSummary().GetOrganization().GetTitleSource() != engine.ConclusionTitleSource_CONCLUSION_TITLE_SOURCE_NAME {
			t.Fatalf("%+v", got)
		}
		wantLocation(t, got[0], workspacelocation.Organizations)
	})
}

// wantLocation checks a membership carries its handle's page: the section and
// the entity's id and ref.
func wantLocation(t *testing.T, m *engine.SubjectMembership, section string) {
	t.Helper()
	loc := m.GetLocation()
	if loc.GetSection() != section || loc.GetEntityId() != m.GetEntity().GetId() || loc.GetRef() != m.GetEntity().GetRef() {
		t.Fatalf("location %+v, want section %q for entity %+v", loc, section, m.GetEntity())
	}
}

// titleSourceOf reads title_source off the kind's message of a ConclusionSummary
// by field name.
func titleSourceOf(t *testing.T, s *engine.ConclusionSummary) engine.ConclusionTitleSource {
	t.Helper()
	r := s.ProtoReflect()
	fd := r.WhichOneof(r.Descriptor().Oneofs().ByName("kind"))
	if fd == nil {
		t.Fatal("summary has no kind")
	}
	inner := r.Get(fd).Message()
	field := inner.Descriptor().Fields().ByName("title_source")
	if field == nil {
		t.Fatalf("%s has no title_source", fd.Name())
	}
	return engine.ConclusionTitleSource(inner.Get(field).Enum())
}

func TestSummaryProtosCarryTitleSource(t *testing.T) {
	t.Cleanup(func() { _ = catalogsession.CloseAll() })
	fixtures := map[string]func(*testing.T) (string, string){
		vocabkey.Person:       namedPersonID,
		vocabkey.Event:        citedEvent,
		vocabkey.Place:        citedPlace,
		vocabkey.Organization: citedOrganization,
	}
	for _, kind := range vocabkeytest.Built(vocabkeytest.LayerWire) {
		fixture, ok := fixtures[kind]
		if !ok {
			t.Errorf("kind %q has no fixture here", kind)
			continue
		}
		t.Run(kind, func(t *testing.T) {
			dir, id := fixture(t)
			entity := uuid.MustParse(id)
			var got *engine.ConclusionSummary
			var chained *engine.ChainedPlace
			if err := withProjectCatalog(dir, func(c *database.Catalog) error {
				s, err := conclusionsummaries.ByIDs(c, conclusionsummariestest.Want(map[string][][]byte{kind: {entity[:]}}))
				if err != nil {
					return err
				}
				got = conclusionSummaryProto(s, kind, entity[:], nil)
				if p, ok := s.Place(entity[:]); ok {
					chained = chainedPlaceProto(conclusionsummaries.ChainedPlace{Entity: p.Entity, Names: p.Names})
				}
				return nil
			}); err != nil {
				t.Fatal(err)
			}
			if got == nil {
				t.Fatal("no summary")
			}
			if src := titleSourceOf(t, got); src != engine.ConclusionTitleSource_CONCLUSION_TITLE_SOURCE_NAME {
				t.Errorf("title_source = %v, want NAME", src)
			}
			if kind == vocabkey.Place && chained.GetTitleSource() != engine.ConclusionTitleSource_CONCLUSION_TITLE_SOURCE_NAME {
				t.Errorf("chained place title_source = %v", chained.GetTitleSource())
			}
		})
	}
}

func TestLifeFactsProtoCarriesIdentities(t *testing.T) {
	event := canonicalentities.Entity{ID: mustUUIDBytes(t), Ref: "EVT-1"}
	place := canonicalentities.Entity{ID: mustUUIDBytes(t), Ref: "PLC-1", Label: "York"}
	tests := []struct {
		name      string
		in        conclusionsummaries.LifeFacts
		wantEvent string
		wantPlace string
	}{
		{name: "no event linked", in: conclusionsummaries.LifeFacts{}},
		{
			name: "event and place",
			in: conclusionsummaries.LifeFacts{
				Event:  &event,
				Places: []conclusionsummaries.ChainedPlace{{Entity: place, Names: []string{"York"}}},
			},
			wantEvent: "EVT-1",
			wantPlace: "PLC-1",
		},
	}
	for _, tt := range tests {
		t.Run(tt.name, func(t *testing.T) {
			got := lifeFactsProto(tt.in)
			if got.GetEvent().GetRef() != tt.wantEvent {
				t.Fatalf("event %+v", got.GetEvent())
			}
			if tt.wantEvent != "" && got.GetEvent().GetId() != database.UUIDString(event.ID) {
				t.Fatalf("event id %q", got.GetEvent().GetId())
			}
			var placeRef string
			if len(got.GetPlaces()) > 0 {
				placeRef = got.GetPlaces()[0].GetEntity().GetRef()
			}
			if placeRef != tt.wantPlace {
				t.Fatalf("place %+v", got.GetPlaces())
			}
		})
	}
}

func TestSummaryProtosCarryTerms(t *testing.T) {
	termID := mustUUIDBytes(t)
	t.Run("person", func(t *testing.T) {
		got := personSummaryProto(conclusionsummaries.PersonSummary{
			Gender: conclusionsummaries.TermFacts{
				Term:  &conclusionsummaries.Term{ID: termID, Key: "woman", Origin: "provenencia", Label: "Woman"},
				Count: 1, PropertyLabel: "Gender",
			},
		}, nil)
		g := got.GetGender()
		if g.GetTerm().GetId() != database.UUIDString(termID) || g.GetTerm().GetKey() != "woman" || g.GetTerm().GetLabel() != "Woman" || g.GetTerm().GetOrigin() != "provenencia" || g.GetCount() != 1 || g.GetPropertyLabel() != "Gender" {
			t.Fatalf("gender %+v", g)
		}
		if got.GetSexAtBirth() == nil || got.GetSexAtBirth().GetTerm() != nil || got.GetSexAtBirth().GetCount() != 0 {
			t.Fatalf("sex at birth %+v", got.GetSexAtBirth())
		}
	})
	t.Run("event type", func(t *testing.T) {
		got := eventSummaryProto(conclusionsummaries.EventSummary{Type: conclusionsummaries.TermFacts{
			Term:  &conclusionsummaries.Term{ID: termID, Key: "birth", Origin: "provenencia", Label: "Birth"},
			Count: 2,
		}}, nil)
		if et := got.GetEventType(); et.GetKey() != "birth" || et.GetLabel() != "Birth" || et.GetOrigin() != "provenencia" || got.GetEventTypeCount() != 2 {
			t.Fatalf("event type %+v count %d", et, got.GetEventTypeCount())
		}
		if bare := eventSummaryProto(conclusionsummaries.EventSummary{}, nil); bare.GetEventType() != nil {
			t.Fatalf("event type %+v", bare.GetEventType())
		}
	})
}

func mustUUIDBytes(t *testing.T) []byte {
	t.Helper()
	id := uuid.Must(uuid.NewV7())
	return id[:]
}

func eventSourceID(t *testing.T, dir string) string {
	t.Helper()
	var sourceID string
	if err := withProjectCatalog(dir, func(c *database.Catalog) error {
		db, err := c.DB()
		if err != nil {
			return err
		}
		var id []byte
		if err := db.QueryRow(`SELECT s.source_id FROM subjects s
			JOIN subject_types st ON st.id = s.subject_type_id AND st.key = 'event' LIMIT 1`).Scan(&id); err != nil {
			return err
		}
		sourceID = database.UUIDString(id)
		return nil
	}); err != nil {
		t.Fatal(err)
	}
	return sourceID
}

func TestEventTitlesUseOneRule(t *testing.T) {
	t.Run("an Event summary carries its chosen title", func(t *testing.T) {
		dir, _ := citedEvent(t)
		t.Cleanup(func() { _ = catalogsession.CloseAll() })
		title := eventRows(listedConclusions(t, &engine.ListConclusionSummariesRequest{Kind: vocabkey.Event, ProjectDir: dir}))[0].GetTitle()
		if title.GetRule() != engine.EventTitleRule_EVENT_TITLE_RULE_RECORDED_NAME || title.GetRecordedName() != "The Great Fire" ||
			title.GetTypeKey() != "birth" || !strings.HasPrefix(title.GetRef(), "EVT-") {
			t.Fatalf("%+v", title)
		}
	})
	runRPC(t, ListEvidenceGraphEventTitles, []rpcTest{
		{name: "bad proto", raw: []byte{0xff}, wantErr: true},
		{
			name: "bad source id",
			reqFn: func(t *testing.T) proto.Message {
				dir, _, _, _ := subjectFixture(t)
				return &engine.ListEvidenceGraphEventTitlesRequest{ProjectDir: dir, GraphId: "nope"}
			},
			wantErr: true,
		},
		{
			name: "the Source's Event card is titled by the same rule",
			reqFn: func(t *testing.T) proto.Message {
				dir, _ := citedEvent(t)
				return &engine.ListEvidenceGraphEventTitlesRequest{ProjectDir: dir, GraphId: soleGraphID(t, dir, eventSourceID(t, dir))}
			},
			after: func(t *testing.T, out []byte, _ proto.Message) {
				var resp engine.ListEvidenceGraphEventTitlesResponse
				if err := proto.Unmarshal(out, &resp); err != nil {
					t.Fatal(err)
				}
				if len(resp.Titles) != 1 || resp.Titles[0].GetSubjectId() == "" {
					t.Fatalf("%+v", resp.Titles)
				}
				title := resp.Titles[0].GetTitle()
				if title.GetRule() != engine.EventTitleRule_EVENT_TITLE_RULE_RECORDED_NAME || title.GetRecordedName() != "The Great Fire" {
					t.Fatalf("%+v", title)
				}
			},
		},
	})
}

// A user event type keyed like a product one crosses with its origin, so the
// app never reads it as the product's.
func TestEventTitleProtoCarriesTheTypeOrigin(t *testing.T) {
	got := eventTitleProto(eventtitle.Choose(eventtitle.Facts{Own: eventtitle.Own{TypeKey: "birth", TypeOrigin: "user", TypeLabel: "Arrival"}}))
	if got.GetTypeKey() != "birth" || got.GetTypeOrigin() != "user" {
		t.Fatalf("type = %q (%q)", got.GetTypeKey(), got.GetTypeOrigin())
	}
}

// The wire label is the label that titled: a recorded name leaves it empty.
func TestEventTitleProtoCarriesTheLabelThatTitled(t *testing.T) {
	people := []eventtitle.Named{{Ref: "PER-1"}}
	got := eventTitleProto(eventtitle.Choose(eventtitle.Facts{Own: eventtitle.Own{ResearchLabel: "James's baptism?"}, People: people}))
	if got.GetRule() != engine.EventTitleRule_EVENT_TITLE_RULE_LABEL || got.GetLabel() != "James's baptism?" {
		t.Fatalf("rule %s label %q", got.GetRule(), got.GetLabel())
	}
	named := eventTitleProto(eventtitle.Choose(eventtitle.Facts{Own: eventtitle.Own{RecordedName: "The Great Fire", ResearchLabel: "James's baptism?"}, People: people}))
	if named.GetLabel() != "" {
		t.Fatalf("recorded-name title carried label %q", named.GetLabel())
	}
}

// A person's name and an organization's text each cross as the subject's own
// field: no name for an organization, no text for a person.
func TestEventTitleProtoCarriesSubjects(t *testing.T) {
	org := eventTitleProto(eventtitle.Choose(eventtitle.Facts{
		Own:           eventtitle.Own{TypeKey: "residence"},
		Organizations: []eventtitle.Named{{Ref: "ORG-1", Names: []string{"Acme"}}, {Ref: "ORG-2", Names: []string{"Bolt"}}},
	}))
	if org.GetRule() != engine.EventTitleRule_EVENT_TITLE_RULE_COUPLE || len(org.GetSubjects()) != 2 ||
		org.GetSubjects()[0].GetText() != "Acme" || org.GetSubjects()[0].GetName() != nil {
		t.Fatalf("organizations: %+v", org)
	}
	person := eventTitleProto(eventtitle.Choose(eventtitle.Facts{
		People: []eventtitle.Named{{Ref: "PER-1", Name: &namevalue.Value{Form: "James"}}},
	}))
	if person.GetRule() != engine.EventTitleRule_EVENT_TITLE_RULE_ONE || len(person.GetSubjects()) != 1 ||
		person.GetSubjects()[0].GetName() == nil || person.GetSubjects()[0].GetText() != "" {
		t.Fatalf("person: %+v", person)
	}
}

// listKeyBefore is whether a sorts before b on the wire.
func listKeyBefore(a, b *engine.ListKey) bool {
	return conclusionsummaries.ListKey{Last: a.GetLast(), Primary: a.GetPrimary(), Ref: a.GetRef()}.
		Less(conclusionsummaries.ListKey{Last: b.GetLast(), Primary: b.GetPrimary(), Ref: b.GetRef()})
}

// A Place carries its dating and the Properties behind it, and a related place
// its dating: the span of a part_of link, or the other place's as-of.
func TestPlaceDatingOnTheWire(t *testing.T) {
	ymd := func(y int) *datevalue.Value { return datevaluetest.YMD(y, 0, 0) }
	h := conclusionsummaries.PlaceSummary{
		Dating: valuecompare.DatingOf(nil, ymd(1860), nil, []datevalue.Value{*ymd(1850), *ymd(1871)}),
		DatingProperties: []conclusionsummaries.DatingProperty{
			{Key: vocabkey.PropertyStartDate, Role: conclusionsummaries.DatingRoleStart},
			{Key: vocabkey.PropertyAsOf, Role: conclusionsummaries.DatingRoleAsOf},
			{Key: vocabkey.PropertyEndDate, Role: conclusionsummaries.DatingRoleEnd},
		},
		PartOf: []conclusionsummaries.PlaceRelationship{{
			Title: "Kingdom of Hanover", Kind: conclusionsummaries.RelPartOf,
			Dating: valuecompare.DatingOf(nil, ymd(1814), ymd(1866), nil),
		}},
		Predecessors: []conclusionsummaries.PlaceRelationship{{
			Title: "Old Lilienthal", Kind: conclusionsummaries.RelPredecessor,
			Dating: valuecompare.DatingOf(nil, nil, nil, []datevalue.Value{*ymd(1820)}),
		}},
	}
	got := placeSummaryProto(h, nil)
	if d := got.GetDating(); d.GetKind() != engine.DatingKind_DATING_KIND_AS_OF || d.GetLow().GetStartYear() != 1850 ||
		d.GetHigh().GetStartYear() != 1871 || !d.GetOpenLow() || !d.GetOpenHigh() {
		t.Errorf("place dating %+v", d)
	}
	var roles []engine.DatingRole
	for _, p := range got.GetDatingProperties() {
		roles = append(roles, p.GetRole())
	}
	if want := []engine.DatingRole{engine.DatingRole_DATING_ROLE_START, engine.DatingRole_DATING_ROLE_AS_OF, engine.DatingRole_DATING_ROLE_END}; !slices.Equal(roles, want) {
		t.Errorf("dating properties %v, want %v", roles, want)
	}
	if d := got.GetPartOf()[0].GetDating(); d.GetKind() != engine.DatingKind_DATING_KIND_SPAN || d.GetLow().GetStartYear() != 1814 || d.GetHigh().GetStartYear() != 1866 {
		t.Errorf("part_of dating %+v", d)
	}
	if d := got.GetPredecessors()[0].GetDating(); d.GetKind() != engine.DatingKind_DATING_KIND_AS_OF || d.GetLow().GetStartYear() != 1820 {
		t.Errorf("predecessor dating %+v", d)
	}
}

func TestDatingPropertiesProto(t *testing.T) {
	d, st, en, as := "date", "start_date", "end_date", "as_of"
	type pr struct {
		key  string
		role engine.DatingRole
	}
	occ, start := engine.DatingRole_DATING_ROLE_OCCURRENCE, engine.DatingRole_DATING_ROLE_START
	end, asOf := engine.DatingRole_DATING_ROLE_END, engine.DatingRole_DATING_ROLE_AS_OF
	cases := []struct {
		name string
		in   []conclusionsummaries.DatingProperty
		want []pr
	}{
		{"an occurrence", []conclusionsummaries.DatingProperty{{Key: vocabkey.PropertyKey(d), Role: conclusionsummaries.DatingRoleOccurrence}}, []pr{{d, occ}}},
		{"a span", []conclusionsummaries.DatingProperty{{Key: vocabkey.PropertyKey(st), Role: conclusionsummaries.DatingRoleStart}, {Key: vocabkey.PropertyKey(en), Role: conclusionsummaries.DatingRoleEnd}}, []pr{{st, start}, {en, end}}},
		{"as-ofs", []conclusionsummaries.DatingProperty{{Key: vocabkey.PropertyKey(st), Role: conclusionsummaries.DatingRoleStart}, {Key: vocabkey.PropertyKey(as), Role: conclusionsummaries.DatingRoleAsOf}, {Key: vocabkey.PropertyKey(en), Role: conclusionsummaries.DatingRoleEnd}}, []pr{{st, start}, {as, asOf}, {en, end}}},
		{"undated", []conclusionsummaries.DatingProperty{{Key: vocabkey.PropertyKey(d), Role: conclusionsummaries.DatingRoleOccurrence}, {Key: vocabkey.PropertyKey(st), Role: conclusionsummaries.DatingRoleStart}, {Key: vocabkey.PropertyKey(en), Role: conclusionsummaries.DatingRoleEnd}, {Key: vocabkey.PropertyKey(as), Role: conclusionsummaries.DatingRoleAsOf}}, []pr{{d, occ}, {st, start}, {en, end}, {as, asOf}}},
	}
	for _, tc := range cases {
		t.Run(tc.name, func(t *testing.T) {
			got := eventSummaryProto(conclusionsummaries.EventSummary{DatingProperties: tc.in}, nil).GetDatingProperties()
			if len(got) != len(tc.want) {
				t.Fatalf("%d properties, want %d", len(got), len(tc.want))
			}
			for i, w := range tc.want {
				if got[i].GetPropertyKey() != w.key || got[i].GetRole() != w.role {
					t.Fatalf("property %d = %v, want %v", i, got[i], w)
				}
			}
		})
	}
}

func TestDatingProto(t *testing.T) {
	ymd := datevaluetest.YMD
	cases := []struct {
		name string
		in   valuecompare.Dating
		want engine.DatingKind
	}{
		{"none", valuecompare.Dating{}, engine.DatingKind_DATING_KIND_UNSPECIFIED},
		{"an occurrence", valuecompare.DatingOf(ymd(1849, 0, 0), nil, nil, nil), engine.DatingKind_DATING_KIND_OCCURRENCE},
		{"a span", valuecompare.DatingOf(nil, ymd(1985, 0, 0), ymd(2015, 0, 0), nil), engine.DatingKind_DATING_KIND_SPAN},
		{"as-ofs", valuecompare.DatingOf(nil, nil, nil, []datevalue.Value{*ymd(1990, 1, 10), *ymd(2015, 2, 10)}), engine.DatingKind_DATING_KIND_AS_OF},
	}
	for _, tc := range cases {
		t.Run(tc.name, func(t *testing.T) {
			got := datingProto(tc.in)
			if got.GetKind() != tc.want || (tc.in.Low == nil) != (got.GetLow() == nil) || (tc.in.High == nil) != (got.GetHigh() == nil) ||
				got.GetOpenLow() != tc.in.OpenLow || got.GetOpenHigh() != tc.in.OpenHigh {
				t.Fatalf("datingProto = %v, want kind %v of %+v", got, tc.want, tc.in)
			}
		})
	}
	as := datingProto(valuecompare.DatingOf(nil, nil, nil, []datevalue.Value{*ymd(1990, 1, 10), *ymd(2015, 2, 10)}))
	if as.GetLow().GetStartYear() != 1990 || as.GetHigh().GetStartYear() != 2015 || !as.GetOpenLow() || !as.GetOpenHigh() {
		t.Fatalf("as-of dating %v", as)
	}
}

// TestSummaryByKindIsBuilt holds summaryByKind to the primary kinds that have a
// wire layer.
func TestSummaryByKindIsBuilt(t *testing.T) {
	got := slices.Sorted(maps.Keys(summaryByKind))
	want := slices.Sorted(slices.Values(vocabkeytest.Built(vocabkeytest.LayerWire)))
	if !slices.Equal(got, want) {
		t.Fatalf("summaryByKind kinds = %v, want Built(LayerWire) = %v", got, want)
	}
	for kind, entry := range summaryByKind {
		if entry.wire == nil {
			t.Errorf("summaryByKind[%q] has no wire", kind)
		}
	}
}

func TestConclusionSummaryProtoMisses(t *testing.T) {
	id := mustUUIDBytes(t)
	place := conclusionsummaries.PlaceSummary{Entity: canonicalentities.Entity{ID: id}}
	s := conclusionsummaries.NewSummaries(conclusionsummaries.RowsOf([]conclusionsummaries.PlaceSummary{place}))
	if got := conclusionSummaryProto(s, vocabkey.Place, id, nil); got.GetPlace() == nil {
		t.Fatalf("a place id asked as place = %v, want the place", got)
	}
	for _, kind := range []string{vocabkey.BridgeParticipation, vocabkey.Person} {
		if got := conclusionSummaryProto(s, kind, id, nil); got != nil {
			t.Errorf("a place id asked as %q = %v, want nil", kind, got)
		}
	}
}
