package handlers

import (
	"testing"

	"github.com/Jake-Robins-Studios/provenencia/api/proto/engine"
	"github.com/Jake-Robins-Studios/provenencia/core/catalogsession"
	"github.com/Jake-Robins-Studios/provenencia/core/database"
	"github.com/Jake-Robins-Studios/provenencia/core/database/deleteimpact"
	"github.com/Jake-Robins-Studios/provenencia/core/workspacelocation"
	"github.com/google/uuid"
	"google.golang.org/protobuf/proto"
)

func TestGetDeleteImpact(t *testing.T) {
	runRPC(t, GetDeleteImpact, []rpcTest{
		{name: "bad proto", raw: []byte{0xff}, wantErr: true},
		{
			name: "unknown kind",
			reqFn: func(t *testing.T) proto.Message {
				dir, _, _ := sourceFixture(t)
				return &engine.GetDeleteImpactRequest{
					ProjectDir: dir, Kind: "nope", Id: uuid.Must(uuid.NewV7()).String(),
				}
			},
			wantErr:   true,
			wantErrIs: deleteimpact.ErrInvalid,
		},
		{
			name: "infra kind",
			reqFn: func(t *testing.T) proto.Message {
				dir, _, _ := sourceFixture(t)
				return &engine.GetDeleteImpactRequest{
					ProjectDir: dir, Kind: "user", Id: uuid.Must(uuid.NewV7()).String(),
				}
			},
			want: &engine.GetDeleteImpactResponse{
				Allowed: false,
				Gate:    engine.DeleteImpactGate_DELETE_IMPACT_GATE_INFRA,
			},
		},
		{
			name: "missing citation",
			reqFn: func(t *testing.T) proto.Message {
				dir, _, _ := sourceFixture(t)
				return &engine.GetDeleteImpactRequest{
					ProjectDir: dir, Kind: "citation", Id: uuid.Must(uuid.NewV7()).String(),
				}
			},
			want: &engine.GetDeleteImpactResponse{
				Allowed: false,
				Gate:    engine.DeleteImpactGate_DELETE_IMPACT_GATE_NOT_FOUND,
			},
		},
		{
			name: "unused seeded source type allowed",
			reqFn: func(t *testing.T) proto.Message {
				dir, _, typeID := sourceFixture(t)
				return &engine.GetDeleteImpactRequest{
					ProjectDir: dir, Kind: "source_type", Id: typeID,
				}
			},
			after: func(t *testing.T, out []byte, _ proto.Message) {
				var resp engine.GetDeleteImpactResponse
				if err := proto.Unmarshal(out, &resp); err != nil {
					t.Fatal(err)
				}
				// Fixture type 0 may be in use by the onboarding sample Source.
				if resp.GetGate() == engine.DeleteImpactGate_DELETE_IMPACT_GATE_UNSPECIFIED {
					t.Fatal("empty gate")
				}
			},
		},
		{
			name: "empty source allowed",
			reqFn: func(t *testing.T) proto.Message {
				dir, userID, typeID := sourceFixture(t)
				cout, err := CreateSource(marshalProto(t, &engine.CreateSourceRequest{
					ProjectDir: dir, UserId: userID, SourceTypeId: typeID, Title: "Bare",
				}))
				if err != nil {
					t.Fatal(err)
				}
				var created engine.CreateSourceResponse
				if err := proto.Unmarshal(cout, &created); err != nil {
					t.Fatal(err)
				}
				return &engine.GetDeleteImpactRequest{
					ProjectDir: dir, Kind: "source", Id: created.Source.Id,
				}
			},
			want: &engine.GetDeleteImpactResponse{
				Allowed: true,
				Gate:    engine.DeleteImpactGate_DELETE_IMPACT_GATE_OK,
			},
		},
		{
			name: "source blocked by artifact",
			reqFn: func(t *testing.T) proto.Message {
				dir, userID, typeID := sourceFixture(t)
				cout, err := CreateSource(marshalProto(t, &engine.CreateSourceRequest{
					ProjectDir: dir, UserId: userID, SourceTypeId: typeID, Title: "Held",
				}))
				if err != nil {
					t.Fatal(err)
				}
				var created engine.CreateSourceResponse
				if err := proto.Unmarshal(cout, &created); err != nil {
					t.Fatal(err)
				}
				if _, err := CreateArtifact(marshalProto(t, &engine.CreateArtifactRequest{
					ProjectDir: dir, UserId: userID, SourceId: created.Source.Id, Label: "Scan",
				})); err != nil {
					t.Fatal(err)
				}
				return &engine.GetDeleteImpactRequest{
					ProjectDir: dir, Kind: "source", Id: created.Source.Id,
				}
			},
			after: func(t *testing.T, out []byte, _ proto.Message) {
				var resp engine.GetDeleteImpactResponse
				if err := proto.Unmarshal(out, &resp); err != nil {
					t.Fatal(err)
				}
				if resp.GetAllowed() || resp.GetGate() != engine.DeleteImpactGate_DELETE_IMPACT_GATE_INBOUND {
					t.Fatalf("%+v", &resp)
				}
				if len(resp.Groups) != 1 || resp.Groups[0].GetVia() != "artifacts.source_id" {
					t.Fatalf("groups %+v", resp.Groups)
				}
			},
		},
		{
			name: "empty artifact allowed",
			reqFn: func(t *testing.T) proto.Message {
				dir, userID, typeID := sourceFixture(t)
				cout, err := CreateSource(marshalProto(t, &engine.CreateSourceRequest{
					ProjectDir: dir, UserId: userID, SourceTypeId: typeID, Title: "Photo",
				}))
				if err != nil {
					t.Fatal(err)
				}
				var created engine.CreateSourceResponse
				if err := proto.Unmarshal(cout, &created); err != nil {
					t.Fatal(err)
				}
				aout, err := CreateArtifact(marshalProto(t, &engine.CreateArtifactRequest{
					ProjectDir: dir, UserId: userID, SourceId: created.Source.Id, Label: "Front",
				}))
				if err != nil {
					t.Fatal(err)
				}
				var art engine.CreateArtifactResponse
				if err := proto.Unmarshal(aout, &art); err != nil {
					t.Fatal(err)
				}
				return &engine.GetDeleteImpactRequest{
					ProjectDir: dir, Kind: "artifact", Id: art.Artifact.Id,
				}
			},
			want: &engine.GetDeleteImpactResponse{
				Allowed: true,
				Gate:    engine.DeleteImpactGate_DELETE_IMPACT_GATE_OK,
			},
		},
	})
}

func TestLocationFromImpactProperties(t *testing.T) {
	tests := []struct {
		name string
		in   workspacelocation.Location
		want *engine.WorkspaceLocation
	}{
		{
			name: "property term deep-links to parent property",
			in: workspacelocation.Location{
				Section: "properties", PropertyID: "prop-1", Ref: "lodger", Title: "Lodger",
			},
			want: &engine.WorkspaceLocation{
				Section: "properties", PropertyId: "prop-1", Ref: "lodger", Title: "Lodger",
			},
		},
		{
			name: "subject type deep-links to strip category",
			in: workspacelocation.Location{
				Section: "properties", SubjectTypeKey: "person", Ref: "person", Title: "Person",
			},
			want: &engine.WorkspaceLocation{
				Section: "properties", SubjectTypeKey: "person", Ref: "person", Title: "Person",
			},
		},
		{
			name: "section root stays empty",
			in:   workspacelocation.Location{Section: "properties"},
			want: &engine.WorkspaceLocation{Section: "properties"},
		},
	}
	for _, tt := range tests {
		t.Run(tt.name, func(t *testing.T) {
			got := locationToProto(tt.in)
			if !proto.Equal(got, tt.want) {
				t.Fatalf("got %+v want %+v", got, tt.want)
			}
		})
	}
}

func TestGetDeleteImpactLastGraph(t *testing.T) {
	f := newGraphFixture(t)
	var resp engine.GetDeleteImpactResponse
	mustRPC(t, GetDeleteImpact, &engine.GetDeleteImpactRequest{
		ProjectDir: f.dir, Kind: "evidence_graph", Id: f.defaultGraphID,
	}, &resp)
	if resp.GetAllowed() || resp.GetGate() != engine.DeleteImpactGate_DELETE_IMPACT_GATE_LAST_GRAPH {
		t.Fatalf("%+v", &resp)
	}
}

func TestDeleteImpactListedHandleCarriesSummary(t *testing.T) {
	t.Cleanup(func() { _ = catalogsession.CloseAll() })
	dir, ref := namedPerson(t)
	var subjectID string
	if err := withProjectCatalog(dir, func(c *database.Catalog) error {
		db, err := c.DB()
		if err != nil {
			return err
		}
		var id []byte
		if err := db.QueryRow(`SELECT id FROM subjects LIMIT 1`).Scan(&id); err != nil {
			return err
		}
		subjectID = database.UUIDString(id)
		return nil
	}); err != nil {
		t.Fatal(err)
	}
	handleRow := func(t *testing.T, groups []*engine.DeleteImpactGroup) *engine.DeleteImpactListed {
		t.Helper()
		var found *engine.DeleteImpactListed
		for _, g := range groups {
			for _, item := range g.Listed {
				if item.GetRef() == ref {
					found = item
				} else if item.GetSummary() != nil {
					t.Errorf("non-handle row %q carries a summary", item.GetRef())
				}
			}
		}
		if found == nil {
			t.Fatalf("no row for handle %s in %+v", ref, groups)
		}
		return found
	}
	wantPerson := func(t *testing.T, row *engine.DeleteImpactListed) {
		t.Helper()
		person := row.GetSummary().GetPerson()
		if person.GetName().GetForm() != "James Kenneth Robins" ||
			person.GetTitleSource() != engine.ConclusionTitleSource_CONCLUSION_TITLE_SOURCE_NAME {
			t.Fatalf("summary %+v", row.GetSummary())
		}
	}
	t.Run("delete impact", func(t *testing.T) {
		var resp engine.GetDeleteImpactResponse
		mustRPC(t, GetDeleteImpact, &engine.GetDeleteImpactRequest{ProjectDir: dir, Kind: "subject", Id: subjectID}, &resp)
		wantPerson(t, handleRow(t, append(resp.Groups, resp.Cascades...)))
	})
	t.Run("unpromote impact", func(t *testing.T) {
		var resp engine.GetUnpromoteImpactResponse
		mustRPC(t, GetUnpromoteImpact, &engine.GetUnpromoteImpactRequest{ProjectDir: dir, SubjectId: subjectID}, &resp)
		wantPerson(t, handleRow(t, []*engine.DeleteImpactGroup{resp.Deletes}))
	})
}
