package handlers

import (
	"errors"
	"path/filepath"
	"reflect"
	"slices"
	"strings"
	"testing"

	"github.com/google/uuid"
	"google.golang.org/protobuf/proto"
	"google.golang.org/protobuf/reflect/protodesc"
	"google.golang.org/protobuf/reflect/protoreflect"
	"google.golang.org/protobuf/reflect/protoregistry"
	"google.golang.org/protobuf/types/descriptorpb"

	"github.com/Jake-Robins-Studios/provenencia/api/proto/engine"
	"github.com/Jake-Robins-Studios/provenencia/core/apperr"
	"github.com/Jake-Robins-Studios/provenencia/core/catalogsession"
	"github.com/Jake-Robins-Studios/provenencia/core/database/dbtest"
	"github.com/Jake-Robins-Studios/provenencia/core/database/effects"
	"github.com/Jake-Robins-Studios/provenencia/core/database/sources"
	"github.com/Jake-Robins-Studios/provenencia/core/depictionvalue/depictionvaluetest"
	"github.com/Jake-Robins-Studios/provenencia/core/writes"
)

func TestWriteEffectsProto(t *testing.T) {
	newID := func() ([]byte, string) {
		u, err := uuid.NewV7()
		if err != nil {
			t.Fatal(err)
		}
		return u[:], u.String()
	}
	a, aStr := newID()
	b, bStr := newID()

	tests := []struct {
		name           string
		res            writes.Result
		handles        []string
		summaryHandles []string
		handleScopes   []string
		deleted        []*engine.WriteEffectsDeleted
		revision       int64
		revisionAt     string
	}{
		{name: "empty set"},
		{
			name:         "the write's activity and its handle scopes",
			res:          writes.Result{Revision: 42, At: "2026-10-15T16:00:00Z", Effects: effects.Set{HandleScopes: [][]byte{a}}},
			handleScopes: []string{aStr},
			revision:     42,
			revisionAt:   "2026-10-15T16:00:00Z",
		},
		{
			name:           "handles and summary deps stay apart",
			res:            writes.Result{Effects: effects.Set{Handles: [][]byte{a}, SummaryDeps: [][]byte{b}}},
			handles:        []string{aStr},
			summaryHandles: []string{bStr},
		},
		{
			name:    "deleted handles",
			res:     writes.Result{Effects: effects.Set{Deleted: []effects.DeletedIDs{{Entity: "canonical_entity", IDs: [][]byte{a}}}}},
			deleted: []*engine.WriteEffectsDeleted{{Entity: "canonical_entity", Ids: []string{aStr}}},
		},
	}
	for _, tt := range tests {
		t.Run(tt.name, func(t *testing.T) {
			got := writeEffectsProto(tt.res)
			if !reflect.DeepEqual(got.GetHandles(), tt.handles) {
				t.Fatalf("Handles = %v, want %v", got.GetHandles(), tt.handles)
			}
			if !reflect.DeepEqual(got.GetSummaryHandles(), tt.summaryHandles) {
				t.Fatalf("SummaryHandles = %v, want %v", got.GetSummaryHandles(), tt.summaryHandles)
			}
			if !reflect.DeepEqual(got.GetHandleScopes(), tt.handleScopes) {
				t.Fatalf("HandleScopes = %v, want %v", got.GetHandleScopes(), tt.handleScopes)
			}
			if len(got.GetDeleted()) != len(tt.deleted) {
				t.Fatalf("Deleted = %v, want %v", got.GetDeleted(), tt.deleted)
			}
			for i, d := range tt.deleted {
				if g := got.GetDeleted()[i]; g.GetEntity() != d.GetEntity() || !reflect.DeepEqual(g.GetIds(), d.GetIds()) {
					t.Fatalf("Deleted = %v, want %v", got.GetDeleted(), tt.deleted)
				}
			}
			if got.GetRevision() != tt.revision || got.GetRevisionAt() != tt.revisionAt {
				t.Fatalf("Revision = %d %q, want %d %q", got.GetRevision(), got.GetRevisionAt(), tt.revision, tt.revisionAt)
			}
		})
	}
}

func TestWriteEffectsProtoLists(t *testing.T) {
	got := writeEffectsProto(writes.Result{Effects: effects.Set{
		Lists: []effects.List{effects.ListPropertyVocabulary, effects.ListPropertyUsage},
	}})
	if want := []string{"property_vocabulary", "property_usage"}; !reflect.DeepEqual(got.GetLists(), want) {
		t.Fatalf("Lists = %v, want %v", got.GetLists(), want)
	}
	if got := writeEffectsProto(writes.Result{}); got.GetLists() != nil {
		t.Fatalf("empty set Lists = %v", got.GetLists())
	}
}

func TestWriteEffectsProtoReads(t *testing.T) {
	g1 := uuid.Must(uuid.NewV7())
	g2 := uuid.Must(uuid.NewV7())
	got := writeEffectsProto(writes.Result{Effects: effects.Set{
		EvidenceGraphs: [][]byte{g1[:]},
		Reads: []effects.ReadIDs{
			{Read: effects.ReadCitations, IDs: [][]byte{g1[:]}},
			{Read: effects.ReadEvidenceGraphProgress, IDs: [][]byte{g1[:], g2[:]}},
		},
	}})
	if len(got.GetReads()) != 2 {
		t.Fatalf("Reads = %v", got.GetReads())
	}
	if r := got.GetReads()[0]; r.GetRead() != "citations" || !reflect.DeepEqual(r.GetIds(), []string{g1.String()}) {
		t.Fatalf("Reads[0] = %v", r)
	}
	if r := got.GetReads()[1]; r.GetRead() != "evidence_graph_progress" || !reflect.DeepEqual(r.GetIds(), []string{g1.String(), g2.String()}) {
		t.Fatalf("Reads[1] = %v", r)
	}
	if want := []string{g1.String()}; !reflect.DeepEqual(got.GetEvidenceGraphs(), want) {
		t.Fatalf("EvidenceGraphs = %v, want %v", got.GetEvidenceGraphs(), want)
	}
	if got := writeEffectsProto(writes.Result{}); got.GetReads() != nil {
		t.Fatalf("empty set Reads = %v", got.GetReads())
	}
}

// TestRetiredFieldsStayReserved pins the wire fields this PR retired: an old
// client's bytes must not decode into a field with another meaning.
func TestRetiredFieldsStayReserved(t *testing.T) {
	effectsDesc := (&engine.WriteEffects{}).ProtoReflect().Descriptor()
	if !effectsDesc.ReservedNames().Has("citation_sources") || !effectsDesc.ReservedRanges().Has(11) {
		t.Error("WriteEffects.citation_sources (11) is not reserved")
	}
	if effectsDesc.Fields().ByName("citation_sources") != nil || effectsDesc.Fields().ByNumber(11) != nil {
		t.Error("WriteEffects still declares field 11")
	}
	progressDesc := (&engine.EvidenceGraphProgress{}).ProtoReflect().Descriptor()
	if !progressDesc.ReservedNames().Has("source_id") || !progressDesc.ReservedRanges().Has(1) {
		t.Error("EvidenceGraphProgress.source_id (1) is not reserved")
	}
	if progressDesc.Fields().ByName("source_id") != nil {
		t.Error("EvidenceGraphProgress still declares source_id")
	}
	applyDesc := (&engine.ApplyPromoteGraphAlignmentResponse{}).ProtoReflect().Descriptor()
	for _, n := range []protoreflect.Name{"revision", "written"} {
		if !applyDesc.ReservedNames().Has(n) || applyDesc.Fields().ByName(n) != nil {
			t.Errorf("ApplyPromoteGraphAlignmentResponse.%s is not reserved", n)
		}
	}
	for _, n := range []protoreflect.FieldNumber{1, 2} {
		if !applyDesc.ReservedRanges().Has(n) || applyDesc.Fields().ByNumber(n) != nil {
			t.Errorf("ApplyPromoteGraphAlignmentResponse field %d is not reserved", n)
		}
	}
	methodDesc := engine.Method(0).Descriptor()
	if !methodDesc.ReservedRanges().Has(85) || !methodDesc.ReservedNames().Has("METHOD_PROMOTE_SUBJECT") ||
		methodDesc.Values().ByNumber(85) != nil {
		t.Error("METHOD_PROMOTE_SUBJECT (85) is not reserved")
	}
	for num, name := range map[protoreflect.EnumNumber]protoreflect.Name{
		5: "METHOD_REMOVE_INSTALL_IDENTITY", 41: "METHOD_ENSURE_FILE_THUMBNAIL", 45: "METHOD_LIST_SUBJECT_TYPES",
		51: "METHOD_CLEAR_SUBJECT_POSITION", 53: "METHOD_LIST_PROPERTIES", 57: "METHOD_LIST_SUBJECT_TYPE_PROPERTIES",
		60: "METHOD_LIST_PLACEABLE_SUBJECT_TYPES", 61: "METHOD_GET_SUBJECT_TYPE_PRESENTATION",
	} {
		if !methodDesc.ReservedRanges().Has(num) || !methodDesc.ReservedNames().Has(name) || methodDesc.Values().ByNumber(num) != nil {
			t.Errorf("%s (%d) is not reserved", name, num)
		}
	}
	navDesc := (&engine.GetWorkspaceNavCountsResponse{}).ProtoReflect().Descriptor()
	for _, n := range []protoreflect.Name{"source_types", "metadata_fields", "persons", "events", "places"} {
		if !navDesc.ReservedNames().Has(n) || navDesc.Fields().ByName(n) != nil {
			t.Errorf("GetWorkspaceNavCountsResponse.%s is not reserved", n)
		}
	}
	for _, n := range []protoreflect.FieldNumber{2, 3, 5, 6, 7} {
		if !navDesc.ReservedRanges().Has(n) || navDesc.Fields().ByNumber(n) != nil {
			t.Errorf("GetWorkspaceNavCountsResponse field %d is not reserved", n)
		}
	}
	for _, name := range []string{"AssignTypeFieldRequest", "RemoveTypeFieldRequest"} {
		d := engine.File_engine_proto.Messages().ByName(protoreflect.Name(name))
		if d == nil || !d.ReservedNames().Has("user_id") || !d.ReservedRanges().Has(2) || d.Fields().ByName("user_id") != nil {
			t.Errorf("%s.user_id (2) is not reserved", name)
		}
	}
}

// missingEffects returns one message per audited write, a message named
// ...Request with a user_id field, whose ...Response has no WriteEffects
// field.
func missingEffects(file protoreflect.FileDescriptor) []string {
	messages := map[string]protoreflect.MessageDescriptor{}
	for i := 0; i < file.Messages().Len(); i++ {
		m := file.Messages().Get(i)
		messages[string(m.Name())] = m
	}
	effectsName := (&engine.WriteEffects{}).ProtoReflect().Descriptor().FullName()
	hasEffects := func(m protoreflect.MessageDescriptor) bool {
		for i := 0; i < m.Fields().Len(); i++ {
			if f := m.Fields().Get(i); f.Message() != nil && f.Message().FullName() == effectsName {
				return true
			}
		}
		return false
	}
	var out []string
	for name, m := range messages {
		if !strings.HasSuffix(name, "Request") || m.Fields().ByName("user_id") == nil {
			continue
		}
		resp, ok := messages[strings.TrimSuffix(name, "Request")+"Response"]
		switch {
		case !ok:
			out = append(out, name+" has no response message")
		case !hasEffects(resp):
			out = append(out, name+" returns no WriteEffects")
		}
	}
	slices.Sort(out)
	return out
}

// TestEveryAuditedWriteReturnsEffects holds every request with a user_id to a
// response that carries WriteEffects, so a write cannot drop what it touched
// and leave the app to guess. No write is excused.
func TestEveryAuditedWriteReturnsEffects(t *testing.T) {
	if got := missingEffects(engine.File_engine_proto); len(got) != 0 {
		t.Fatalf("audited writes without effects:\n%s", strings.Join(got, "\n"))
	}

	// The check itself, on a small file: XRequest{user_id} with a bare XResponse
	// fails, one with WriteEffects passes.
	fixture := func(t *testing.T, withEffects bool) protoreflect.FileDescriptor {
		t.Helper()
		str := descriptorpb.FieldDescriptorProto_TYPE_STRING.Enum()
		msg := descriptorpb.FieldDescriptorProto_TYPE_MESSAGE.Enum()
		opt := descriptorpb.FieldDescriptorProto_LABEL_OPTIONAL.Enum()
		response := &descriptorpb.DescriptorProto{Name: proto.String("XResponse")}
		if withEffects {
			response.Field = []*descriptorpb.FieldDescriptorProto{{
				Name: proto.String("effects"), Number: proto.Int32(1), Type: msg, Label: opt,
				TypeName: proto.String("." + string(engine.File_engine_proto.Package()) + ".WriteEffects"),
			}}
		}
		fd, err := protodesc.NewFile(&descriptorpb.FileDescriptorProto{
			Name:       proto.String("fixture.proto"),
			Package:    proto.String("fixture"),
			Syntax:     proto.String("proto3"),
			Dependency: []string{engine.File_engine_proto.Path()},
			MessageType: []*descriptorpb.DescriptorProto{
				{Name: proto.String("XRequest"), Field: []*descriptorpb.FieldDescriptorProto{
					{Name: proto.String("user_id"), Number: proto.Int32(1), Type: str, Label: opt},
				}},
				response,
			},
		}, protoregistry.GlobalFiles)
		if err != nil {
			t.Fatal(err)
		}
		return fd
	}
	t.Run("a response without effects fails naming the request", func(t *testing.T) {
		got := missingEffects(fixture(t, false))
		if len(got) != 1 || !strings.HasPrefix(got[0], "XRequest") {
			t.Fatalf("got %v", got)
		}
	})
	t.Run("a response with effects passes", func(t *testing.T) {
		if got := missingEffects(fixture(t, true)); len(got) != 0 {
			t.Fatalf("got %v", got)
		}
	})
}

// deletedIDs is the ids an effects message reports as deleted for one entity.
func deletedIDs(e *engine.WriteEffects, entity string) []string {
	for _, d := range e.GetDeleted() {
		if d.GetEntity() == entity {
			return d.GetIds()
		}
	}
	return nil
}

// TestSavedWriteIsNeverReportedFailed faults each handler that reads after its
// write committed, once its write has landed, and expects the call to answer
// writes.saved_not_read with the write's revision, never the failure itself.
func TestSavedWriteIsNeverReportedFailed(t *testing.T) {
	t.Cleanup(func() { _ = catalogsession.CloseAll() })

	type call func() ([]byte, error)
	// source makes a Source and returns it with its project.
	source := func(t *testing.T) (dir, userID, typeID, sourceID string) {
		t.Helper()
		dir, userID, typeID = sourceFixture(t)
		var created engine.CreateSourceResponse
		mustRPC(t, CreateSource, &engine.CreateSourceRequest{
			ProjectDir: dir, UserId: userID, SourceTypeId: typeID, Title: "Register",
		}, &created)
		return dir, userID, typeID, created.Source.GetId()
	}
	rows := []struct {
		name   string
		action string
		setup  func(t *testing.T) (dir string, do call)
	}{
		{"CreateSource", "create_source", func(t *testing.T) (string, call) {
			dir, userID, typeID := sourceFixture(t)
			return dir, func() ([]byte, error) {
				return CreateSource(marshalProto(t, &engine.CreateSourceRequest{ProjectDir: dir, UserId: userID, SourceTypeId: typeID, Title: "Book"}))
			}
		}},
		{"UpdateSource", "update_source", func(t *testing.T) (string, call) {
			dir, userID, typeID, sourceID := source(t)
			return dir, func() ([]byte, error) {
				return UpdateSource(marshalProto(t, &engine.UpdateSourceRequest{ProjectDir: dir, UserId: userID, SourceId: sourceID, SourceTypeId: typeID, Title: "Renamed"}))
			}
		}},
		{"SetSourceDate", "set_source_date", func(t *testing.T) (string, call) {
			dir, userID, _, sourceID := source(t)
			return dir, func() ([]byte, error) {
				return SetSourceDate(marshalProto(t, &engine.SetSourceDateRequest{ProjectDir: dir, UserId: userID, SourceId: sourceID, Date: pointDate(1880, 0, 0)}))
			}
		}},
		{"SetSourcePublic", "set_source_public", func(t *testing.T) (string, call) {
			dir, userID, _, sourceID := source(t)
			return dir, func() ([]byte, error) {
				return SetSourcePublic(marshalProto(t, &engine.SetSourcePublicRequest{ProjectDir: dir, UserId: userID, SourceId: sourceID, IsPublic: false}))
			}
		}},
		{"AddSourceNote", "create_source_note", func(t *testing.T) (string, call) {
			dir, userID, _, sourceID := source(t)
			return dir, func() ([]byte, error) {
				return AddSourceNote(marshalProto(t, &engine.AddSourceNoteRequest{ProjectDir: dir, UserId: userID, SourceId: sourceID, Body: "A note"}))
			}
		}},
		{"UpdateSourceNote", "update_source_note", func(t *testing.T) (string, call) {
			dir, userID, _, sourceID := source(t)
			var added engine.AddSourceNoteResponse
			mustRPC(t, AddSourceNote, &engine.AddSourceNoteRequest{ProjectDir: dir, UserId: userID, SourceId: sourceID, Body: "A note"}, &added)
			return dir, func() ([]byte, error) {
				return UpdateSourceNote(marshalProto(t, &engine.UpdateSourceNoteRequest{ProjectDir: dir, UserId: userID, NoteId: added.GetNote().GetId(), Body: "Edited"}))
			}
		}},
		{"CopySource", "copy_source", func(t *testing.T) (string, call) {
			dir, userID, typeID, sourceA, artifactA, _ := copySourceFixture(t)
			return dir, func() ([]byte, error) {
				return CopySource(marshalProto(t, &engine.CopySourceRequest{
					ProjectDir: dir, UserId: userID, SourceId: sourceA, Title: "Copy", SourceTypeId: typeID, ArtifactIds: []string{artifactA},
				}))
			}
		}},
		{"SetSourceCover", "set_source_cover", func(t *testing.T) (string, call) {
			f := sourceWithPNG(t)
			// The Artifact's thumbnail is pending, so the call commits a
			// thumbnail batch before its own write.
			damageCatalog(t, f.dir, "DELETE FROM file_derivatives")
			return f.dir, func() ([]byte, error) {
				return SetSourceCover(marshalProto(t, &engine.SetSourceCoverRequest{
					ProjectDir: f.dir, UserId: f.userID, SourceId: f.sourceID, CoverMode: "artifact", PrimaryArtifactId: f.artifactID,
				}))
			}
		}},
		{"SetMetadata", "update_metadata", func(t *testing.T) (string, call) {
			req := metadataSetFixture(t, "text")
			req.ValueText = "Massachusetts"
			return req.GetProjectDir(), func() ([]byte, error) { return SetMetadata(marshalProto(t, req)) }
		}},
		{"ClearMetadata", "update_metadata", func(t *testing.T) (string, call) {
			set := metadataSetFixture(t, "text")
			set.ValueText = "Massachusetts"
			mustRPC(t, SetMetadata, set, &engine.SetMetadataResponse{})
			return set.GetProjectDir(), func() ([]byte, error) {
				return ClearMetadata(marshalProto(t, &engine.ClearMetadataRequest{
					ProjectDir: set.GetProjectDir(), UserId: set.GetUserId(), Owner: set.GetOwner(), FieldId: set.GetFieldId(),
				}))
			}
		}},
		{"DismissMetadataSuggestion", "dismiss_metadata_suggestion", func(t *testing.T) (string, call) {
			dir, userID, _, sourceID, fieldID := metadataSuggestionFixture(t)
			return dir, func() ([]byte, error) {
				return DismissMetadataSuggestion(marshalProto(t, &engine.DismissMetadataSuggestionRequest{
					ProjectDir: dir, UserId: userID, Owner: sourceOwnerProto(sourceID), FieldId: fieldID,
				}))
			}
		}},
		{"ReorderMetadata", "reorder_metadata", func(t *testing.T) (string, call) {
			dir, userID, _, sourceID, fieldID := metadataSuggestionFixture(t)
			return dir, func() ([]byte, error) {
				return ReorderMetadata(marshalProto(t, &engine.ReorderMetadataRequest{
					ProjectDir: dir, UserId: userID, Owner: sourceOwnerProto(sourceID), FieldIds: []string{fieldID},
				}))
			}
		}},
		{"UpsertSourceCredibilityAssessment", "create_source_credibility_assessment", func(t *testing.T) (string, call) {
			dir, userID, _, sourceID := source(t)
			var grades engine.ListSourceCredibilityGradesResponse
			mustRPC(t, ListSourceCredibilityGrades, &engine.ListSourceCredibilityGradesRequest{ProjectDir: dir}, &grades)
			return dir, func() ([]byte, error) {
				return UpsertSourceCredibilityAssessment(marshalProto(t, &engine.UpsertSourceCredibilityAssessmentRequest{
					ProjectDir: dir, UserId: userID, SourceId: sourceID, GradeId: grades.Grades[2].GetId(), Argument: "original",
				}))
			}
		}},
		{"CreateArtifact", "create_artifact", func(t *testing.T) (string, call) {
			dir, userID, _, sourceID := source(t)
			return dir, func() ([]byte, error) {
				return CreateArtifact(marshalProto(t, &engine.CreateArtifactRequest{ProjectDir: dir, UserId: userID, SourceId: sourceID, Label: "Scan"}))
			}
		}},
		{"UpdateArtifact", "update_artifact", func(t *testing.T) (string, call) {
			dir, userID, _, sourceID := source(t)
			var art engine.CreateArtifactResponse
			mustRPC(t, CreateArtifact, &engine.CreateArtifactRequest{ProjectDir: dir, UserId: userID, SourceId: sourceID, Label: "Scan"}, &art)
			return dir, func() ([]byte, error) {
				return UpdateArtifact(marshalProto(t, &engine.UpdateArtifactRequest{ProjectDir: dir, UserId: userID, ArtifactId: art.GetArtifact().GetId(), Label: "Edited"}))
			}
		}},
		{"IngestArtifactFile", "update_artifact", func(t *testing.T) (string, call) {
			dir, userID, _, sourceID := source(t)
			var art engine.CreateArtifactResponse
			mustRPC(t, CreateArtifact, &engine.CreateArtifactRequest{ProjectDir: dir, UserId: userID, SourceId: sourceID, Label: "Scan"}, &art)
			path := filepath.Join(t.TempDir(), "page.png")
			dbtest.WritePNG(t, path, 8, 8)
			return dir, func() ([]byte, error) {
				return IngestArtifactFile(marshalProto(t, &engine.IngestArtifactFileRequest{ProjectDir: dir, UserId: userID, ArtifactId: art.GetArtifact().GetId(), Path: path}))
			}
		}},
		{"CreateEvidenceGraph", "create_evidence_graph", func(t *testing.T) (string, call) {
			f := newGraphFixture(t)
			return f.dir, func() ([]byte, error) {
				return CreateEvidenceGraph(marshalProto(t, &engine.CreateEvidenceGraphRequest{
					ProjectDir: f.dir, UserId: f.userID, SourceId: f.sourceID, Name: "Second", ArtifactIds: []string{f.page2},
				}))
			}
		}},
		{"UpdateEvidenceGraph", "update_evidence_graph", func(t *testing.T) (string, call) {
			f := newGraphFixture(t)
			return f.dir, func() ([]byte, error) {
				return UpdateEvidenceGraph(marshalProto(t, &engine.UpdateEvidenceGraphRequest{
					ProjectDir: f.dir, UserId: f.userID, GraphId: f.defaultGraphID, Name: "Renamed",
				}))
			}
		}},
		{"CreateCitationWithObservations", "create_citation_with_observations", func(t *testing.T) (string, call) {
			dir, userID, _, artifactID, placeID, toponymID := citationFixture(t)
			return dir, func() ([]byte, error) {
				return CreateCitationWithObservations(marshalProto(t, &engine.CreateCitationWithObservationsRequest{
					ProjectDir: dir, UserId: userID, ArtifactId: artifactID, GraphId: graphLinking(t, dir, artifactID), LocatorJson: depictionvaluetest.Locator,
					Observations: []*engine.ObservationDraft{{SubjectId: placeID, PropertyId: toponymID, ValueText: "Boston"}},
				}))
			}
		}},
		{"UpdateCitation", "update_citation", func(t *testing.T) (string, call) {
			dir, userID, _, artifactID, placeID, toponymID := citationFixture(t)
			var created engine.CreateCitationWithObservationsResponse
			mustRPC(t, CreateCitationWithObservations, &engine.CreateCitationWithObservationsRequest{
				ProjectDir: dir, UserId: userID, ArtifactId: artifactID, GraphId: graphLinking(t, dir, artifactID), LocatorJson: depictionvaluetest.Locator,
				Observations: []*engine.ObservationDraft{{SubjectId: placeID, PropertyId: toponymID, ValueText: "Boston"}},
			}, &created)
			return dir, func() ([]byte, error) {
				return UpdateCitation(marshalProto(t, &engine.UpdateCitationRequest{
					ProjectDir: dir, UserId: userID, CitationId: created.GetCitation().GetId(), LocatorJson: depictionvaluetest.Locator, Label: "Edited",
				}))
			}
		}},
		{"AddObservationsToCitation", "add_observations", func(t *testing.T) (string, call) {
			dir, userID, _, artifactID, placeID, toponymID := citationFixture(t)
			var created engine.CreateCitationWithObservationsResponse
			mustRPC(t, CreateCitationWithObservations, &engine.CreateCitationWithObservationsRequest{
				ProjectDir: dir, UserId: userID, ArtifactId: artifactID, GraphId: graphLinking(t, dir, artifactID), LocatorJson: depictionvaluetest.Locator,
				Observations: []*engine.ObservationDraft{{SubjectId: placeID, PropertyId: toponymID, ValueText: "Boston"}},
			}, &created)
			return dir, func() ([]byte, error) {
				return AddObservationsToCitation(marshalProto(t, &engine.AddObservationsToCitationRequest{
					ProjectDir: dir, UserId: userID, CitationId: created.GetCitation().GetId(),
					Observations: []*engine.ObservationDraft{{SubjectId: placeID, PropertyId: toponymID, ValueText: "Salem"}},
				}))
			}
		}},
		{"UpdateObservation", "update_observation", func(t *testing.T) (string, call) {
			dir, userID, _, artifactID, placeID, toponymID := citationFixture(t)
			var created engine.CreateCitationWithObservationsResponse
			mustRPC(t, CreateCitationWithObservations, &engine.CreateCitationWithObservationsRequest{
				ProjectDir: dir, UserId: userID, ArtifactId: artifactID, GraphId: graphLinking(t, dir, artifactID), LocatorJson: depictionvaluetest.Locator,
				Observations: []*engine.ObservationDraft{{SubjectId: placeID, PropertyId: toponymID, ValueText: "Boston"}},
			}, &created)
			row := created.GetObservations()[0]
			row.ValueText = "Salem"
			return dir, func() ([]byte, error) {
				return UpdateObservation(marshalProto(t, &engine.UpdateObservationRequest{ProjectDir: dir, UserId: userID, Observation: row}))
			}
		}},
		{"MoveObservation", "move_observation", func(t *testing.T) (string, call) {
			dir, userID, _, artifactID, placeID, toponymID := citationFixture(t)
			graphID := graphLinking(t, dir, artifactID)
			var from, to engine.CreateCitationWithObservationsResponse
			mustRPC(t, CreateCitationWithObservations, &engine.CreateCitationWithObservationsRequest{
				ProjectDir: dir, UserId: userID, ArtifactId: artifactID, GraphId: graphID, LocatorJson: depictionvaluetest.Locator,
				Observations: []*engine.ObservationDraft{{SubjectId: placeID, PropertyId: toponymID, ValueText: "Boston"}},
			}, &from)
			mustRPC(t, CreateCitationWithObservations, &engine.CreateCitationWithObservationsRequest{
				ProjectDir: dir, UserId: userID, ArtifactId: artifactID, GraphId: graphID, LocatorJson: depictionvaluetest.Locator,
			}, &to)
			return dir, func() ([]byte, error) {
				return MoveObservation(marshalProto(t, &engine.MoveObservationRequest{
					ProjectDir: dir, UserId: userID,
					ObservationId: from.GetObservations()[0].GetId(), CitationId: to.GetCitation().GetId(),
				}))
			}
		}},
		{"CreateCitedBridge", "create_cited_bridge", func(t *testing.T) (string, call) {
			dir, userID, _, artifactID, personID, eventID, personProp, eventProp, roleProp, roleTerm := connectFixture(t)
			return dir, func() ([]byte, error) {
				return CreateCitedBridge(marshalProto(t, &engine.CreateCitedBridgeRequest{
					ProjectDir: dir, UserId: userID, FromSubjectId: personID, ToSubjectId: eventID, BridgeTypeKey: "participation",
					ArtifactId: artifactID, LocatorJson: depictionvaluetest.Locator,
					Observations: []*engine.ObservationDraft{
						{PropertyId: personProp, ValueSubjectId: personID},
						{PropertyId: eventProp, ValueSubjectId: eventID},
						{PropertyId: roleProp, ValueTermId: roleTerm},
					},
				}))
			}
		}},
		{"UpdateSourceType", "update_source_type", func(t *testing.T) (string, call) {
			dir, userID, _ := sourceFixture(t)
			var created engine.CreateSourceTypeResponse
			mustRPC(t, CreateSourceType, &engine.CreateSourceTypeRequest{ProjectDir: dir, UserId: userID, Label: "Deed"}, &created)
			return dir, func() ([]byte, error) {
				return UpdateSourceType(marshalProto(t, &engine.UpdateSourceTypeRequest{
					ProjectDir: dir, UserId: userID, TypeId: created.GetType().GetId(), Label: "Land deed", IconKey: created.GetType().GetIconKey(),
				}))
			}
		}},
		{"CopySourceType", "copy_source_type", func(t *testing.T) (string, call) {
			dir, userID, typeID := sourceFixture(t)
			return dir, func() ([]byte, error) {
				return CopySourceType(marshalProto(t, &engine.CopySourceTypeRequest{ProjectDir: dir, UserId: userID, TypeId: typeID, Label: "Copy of type"}))
			}
		}},
		{"UpdateMetadataField", "update_metadata_field", func(t *testing.T) (string, call) {
			dir, userID, _ := sourceFixture(t)
			fieldID := newField(t, dir, userID, "Catalogue URL", "url")
			return dir, func() ([]byte, error) {
				return UpdateMetadataField(marshalProto(t, &engine.UpdateMetadataFieldRequest{
					ProjectDir: dir, UserId: userID, FieldId: fieldID, Label: "Catalogue link", DataType: "url",
				}))
			}
		}},
		{"ReorderSubjectTypeProperties", "reorder_subject_type_properties", func(t *testing.T) (string, call) {
			dir, userID, _ := sourceFixture(t)
			personID := subjectTypeIDByKey(t, dir, "person")
			ids := bindingIDsForType(t, dir, personID)
			slices.Reverse(ids)
			return dir, func() ([]byte, error) {
				return ReorderSubjectTypeProperties(marshalProto(t, &engine.ReorderSubjectTypePropertiesRequest{
					ProjectDir: dir, UserId: userID, SubjectTypeId: personID, PropertyIds: ids,
				}))
			}
		}},
		{"UpdateSubject", "update_subject", func(t *testing.T) (string, call) {
			dir, userID, sourceID, typeID := subjectFixture(t)
			var created engine.CreateSubjectResponse
			mustRPC(t, CreateSubject, &engine.CreateSubjectRequest{
				ProjectDir: dir, UserId: userID, GraphId: soleGraphID(t, dir, sourceID), SubjectTypeId: typeID, Label: "Alice",
			}, &created)
			return dir, func() ([]byte, error) {
				return UpdateSubject(marshalProto(t, &engine.UpdateSubjectRequest{
					ProjectDir: dir, UserId: userID, SubjectId: created.GetSubject().GetId(), Label: "Alice B",
				}))
			}
		}},
	}
	if len(rows) != 29 {
		t.Fatalf("%d rows, want 29", len(rows))
	}
	fault := errors.New("the read that builds the reply failed")
	for _, row := range rows {
		t.Run(row.name, func(t *testing.T) {
			dir, do := row.setup(t)
			afterCommitFault = func() error { return fault }
			t.Cleanup(func() { afterCommitFault = nil })
			_, err := do()
			afterCommitFault = nil
			var saved *SavedNotReadError
			if !errors.As(err, &saved) {
				t.Fatalf("err = %v, want *SavedNotReadError", err)
			}
			if got := apperr.From(err).Code(); got != apperr.CodeWritesSavedNotRead {
				t.Fatalf("code = %q", got)
			}
			if want := latestRevision(t, dir); saved.Effects.GetRevision() != want {
				t.Fatalf("effects revision = %d, want the write's %d", saved.Effects.GetRevision(), want)
			}
			assertLatestAuditAction(t, dir, row.action)
		})
	}

	// A refusal after a pending thumbnail is the refusal, not "saved": the
	// fault fires only after an audited commit.
	t.Run("SetSourceCover refusal", func(t *testing.T) {
		f := sourceWithPNG(t)
		late := writeLateFailingJPEG(t)
		var art engine.CreateArtifactResponse
		mustRPC(t, CreateArtifact, &engine.CreateArtifactRequest{ProjectDir: f.dir, UserId: f.userID, SourceId: f.sourceID, Label: "Late"}, &art)
		mustRPC(t, IngestArtifactFile, &engine.IngestArtifactFileRequest{ProjectDir: f.dir, UserId: f.userID, ArtifactId: art.GetArtifact().GetId(), Path: late}, &engine.IngestArtifactFileResponse{})
		damageCatalog(t, f.dir, "DELETE FROM file_derivatives")
		afterCommitFault = func() error { return fault }
		t.Cleanup(func() { afterCommitFault = nil })
		_, err := SetSourceCover(marshalProto(t, &engine.SetSourceCoverRequest{
			ProjectDir: f.dir, UserId: f.userID, SourceId: f.sourceID, CoverMode: "artifact", PrimaryArtifactId: art.GetArtifact().GetId(),
		}))
		var saved *SavedNotReadError
		if errors.As(err, &saved) || !errors.Is(err, sources.ErrCoverNotImage) {
			t.Fatalf("err = %v, want the refusal %v", err, sources.ErrCoverNotImage)
		}
	})
}
