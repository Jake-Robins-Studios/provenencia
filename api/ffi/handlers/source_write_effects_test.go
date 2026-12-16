package handlers

import (
	"testing"

	"github.com/Jake-Robins-Studios/provenencia/api/proto/engine"
	"github.com/Jake-Robins-Studios/provenencia/core/database"
	"github.com/Jake-Robins-Studios/provenencia/core/depictionvalue/depictionvaluetest"
	"google.golang.org/protobuf/proto"
)

// filedSubject creates a place Subject on a Source and promotes it, so the
// Source has a Subject filed to a handle. With observed, the Subject also has
// an Observation, which is what makes the Source's credibility part of the
// handle's value (and keeps the Subject from being deleted). It returns the
// Source, the Subject, and the handle (canonical entity) ids.
func filedSubject(t *testing.T, observed bool) (dir, userID, sourceID, subjectID, handleID string) {
	t.Helper()
	dir, userID, sourceID, artifactID, subjectID, propID := citationFixture(t)
	if observed {
		if _, err := CreateCitationWithObservations(marshalProto(t, &engine.CreateCitationWithObservationsRequest{
			ProjectDir: dir, UserId: userID, ArtifactId: artifactID, GraphId: graphLinking(t, dir, artifactID), LocatorJson: depictionvaluetest.Locator,
			Observations: []*engine.ObservationDraft{{SubjectId: subjectID, PropertyId: propID, ValueText: "Boston"}},
		})); err != nil {
			t.Fatal(err)
		}
	}
	promoted := promoteInDir(t, dir, userID, subjectID, "")
	return dir, userID, sourceID, subjectID, database.UUIDString(promoted.Entity.ID)
}

// TestSourceWritesReturnEffects: a Source-page or graph write tells the app
// what it touched, so no blanket trigger has to guess (S10-22 D-22).
func TestSourceWritesReturnEffects(t *testing.T) {
	tests := []struct {
		name        string
		run         func(t *testing.T) (effects *engine.WriteEffects, dir, sourceID, handleID string)
		wantHandles bool // the filed handle is in effects.handles
		wantGraphs  bool // the Source's graph changed (effects.evidence_graphs); a note moves only its activity
	}{
		{
			name: "a note on a Source reports the Source and no handle",
			run: func(t *testing.T) (*engine.WriteEffects, string, string, string) {
				dir, userID, sourceID, _, handleID := filedSubject(t, false)
				out, err := AddSourceNote(marshalProto(t, &engine.AddSourceNoteRequest{
					ProjectDir: dir, UserId: userID, SourceId: sourceID, Body: "seen at the archive",
				}))
				if err != nil {
					t.Fatal(err)
				}
				var resp engine.AddSourceNoteResponse
				if err := proto.Unmarshal(out, &resp); err != nil {
					t.Fatal(err)
				}
				return resp.GetEffects(), dir, sourceID, handleID
			},
		},
		{
			name: "a credibility change reports the handles filed from the Source",
			run: func(t *testing.T) (*engine.WriteEffects, string, string, string) {
				dir, userID, sourceID, _, handleID := filedSubject(t, true)
				gout, err := ListSourceCredibilityGrades(marshalProto(t, &engine.ListSourceCredibilityGradesRequest{ProjectDir: dir}))
				if err != nil {
					t.Fatal(err)
				}
				var grades engine.ListSourceCredibilityGradesResponse
				if err := proto.Unmarshal(gout, &grades); err != nil {
					t.Fatal(err)
				}
				out, err := UpsertSourceCredibilityAssessment(marshalProto(t, &engine.UpsertSourceCredibilityAssessmentRequest{
					ProjectDir: dir, UserId: userID, SourceId: sourceID, GradeId: grades.Grades[2].GetId(), Argument: "firsthand",
				}))
				if err != nil {
					t.Fatal(err)
				}
				var resp engine.UpsertSourceCredibilityAssessmentResponse
				if err := proto.Unmarshal(out, &resp); err != nil {
					t.Fatal(err)
				}
				return resp.GetEffects(), dir, sourceID, handleID
			},
			wantHandles: true,
		},
		{
			name: "deleting a filed Subject reports its handle and Source",
			run: func(t *testing.T) (*engine.WriteEffects, string, string, string) {
				dir, userID, sourceID, subjectID, handleID := filedSubject(t, false)
				out, err := DeleteSubject(marshalProto(t, &engine.DeleteSubjectRequest{
					ProjectDir: dir, UserId: userID, SubjectId: subjectID,
				}))
				if err != nil {
					t.Fatal(err)
				}
				var resp engine.DeleteSubjectResponse
				if err := proto.Unmarshal(out, &resp); err != nil {
					t.Fatal(err)
				}
				return resp.GetEffects(), dir, sourceID, handleID
			},
			wantHandles: true,
			wantGraphs:  true,
		},
	}
	for _, tt := range tests {
		t.Run(tt.name, func(t *testing.T) {
			eff, dir, sourceID, handleID := tt.run(t)
			if eff.GetRevision() <= 0 || eff.GetRevisionAt() == "" {
				t.Fatalf("activity = %d %q", eff.GetRevision(), eff.GetRevisionAt())
			}
			if !contains(eff.GetSourceScopes(), sourceID) {
				t.Fatalf("source_scopes = %v, want %s", eff.GetSourceScopes(), sourceID)
			}
			graphID := soleGraphID(t, dir, sourceID)
			if got := contains(eff.GetEvidenceGraphs(), graphID); got != tt.wantGraphs {
				t.Fatalf("evidence_graphs = %v, graph %s in it = %v, want %v", eff.GetEvidenceGraphs(), graphID, got, tt.wantGraphs)
			}
			if got := contains(eff.GetHandles(), handleID); got != tt.wantHandles {
				t.Fatalf("handles = %v, handle %s in handles = %v, want %v", eff.GetHandles(), handleID, got, tt.wantHandles)
			}
		})
	}
}

func contains(ids []string, id string) bool {
	for _, got := range ids {
		if got == id {
			return true
		}
	}
	return false
}

// TestUpdateAndCoverReturnEffects: a rename or a cover change reports the
// Source, and no graph (the Source records hold its words), and never a
// sidebar recount.
func TestUpdateAndCoverReturnEffects(t *testing.T) {
	t.Run("a rename reports the Source, no graph and no counts", func(t *testing.T) {
		dir, userID, sourceID, _, _ := filedSubject(t, false)
		var listed engine.ListSourcesResponse
		mustRPC(t, ListSources, &engine.ListSourcesRequest{ProjectDir: dir}, &listed)
		var typeID string
		for _, src := range listed.GetSources() {
			if src.GetId() == sourceID {
				typeID = src.GetSourceTypeId()
			}
		}
		var resp engine.UpdateSourceResponse
		mustRPC(t, UpdateSource, &engine.UpdateSourceRequest{
			ProjectDir: dir, UserId: userID, SourceId: sourceID,
			SourceTypeId: typeID, Title: "Renamed",
		}, &resp)
		eff := resp.GetEffects()
		if !contains(eff.GetSourceScopes(), sourceID) {
			t.Fatalf("source_scopes = %v, want %s", eff.GetSourceScopes(), sourceID)
		}
		if len(eff.GetEvidenceGraphs()) != 0 {
			t.Fatalf("evidence_graphs = %v, a rename names no graph", eff.GetEvidenceGraphs())
		}
		if contains(eff.GetLists(), "counts") {
			t.Fatalf("lists = %v, a rename moved the counts", eff.GetLists())
		}
		if readHas(eff, "source_boards", sourceID) {
			t.Fatalf("reads = %v, a rename names no source_boards", eff.GetReads())
		}
	})
	t.Run("a type change reports the Source's boards", func(t *testing.T) {
		dir, userID, sourceID, _, _ := filedSubject(t, false)
		var ty engine.CreateSourceTypeResponse
		mustRPC(t, CreateSourceType, &engine.CreateSourceTypeRequest{ProjectDir: dir, UserId: userID, Label: "Register"}, &ty)
		var resp engine.UpdateSourceResponse
		mustRPC(t, UpdateSource, &engine.UpdateSourceRequest{
			ProjectDir: dir, UserId: userID, SourceId: sourceID,
			SourceTypeId: ty.GetType().GetId(), Title: "Census",
		}, &resp)
		eff := resp.GetEffects()
		if !readHas(eff, "source_boards", sourceID) {
			t.Fatalf("reads = %v, want source_boards for %s", eff.GetReads(), sourceID)
		}
		if !readHas(eff, "citation_boards", soleGraphID(t, dir, sourceID)) {
			t.Fatalf("reads = %v, want citation_boards for the Source's graph", eff.GetReads())
		}
	})
	t.Run("an artifact cover and a revert to the type icon report the Source only", func(t *testing.T) {
		f := sourceWithPNG(t)
		for _, req := range []*engine.SetSourceCoverRequest{
			{ProjectDir: f.dir, UserId: f.userID, SourceId: f.sourceID, CoverMode: "artifact", PrimaryArtifactId: f.artifactID},
			{ProjectDir: f.dir, UserId: f.userID, SourceId: f.sourceID, CoverMode: "type_icon"},
		} {
			var resp engine.SetSourceCoverResponse
			mustRPC(t, SetSourceCover, req, &resp)
			eff := resp.GetEffects()
			if !contains(eff.GetSourceScopes(), f.sourceID) {
				t.Fatalf("%s: source_scopes = %v, want %s", req.GetCoverMode(), eff.GetSourceScopes(), f.sourceID)
			}
			if len(eff.GetEvidenceGraphs()) != 0 {
				t.Fatalf("%s: evidence_graphs = %v, want none", req.GetCoverMode(), eff.GetEvidenceGraphs())
			}
			if contains(eff.GetLists(), "counts") {
				t.Fatalf("%s: lists = %v, a cover change moved the counts", req.GetCoverMode(), eff.GetLists())
			}
		}
	})
}

func TestDeleteSourceReturnsEffects(t *testing.T) {
	dir, userID, sourceID, _ := subjectFixture(t)
	graphID := soleGraphID(t, dir, sourceID)
	var resp engine.DeleteSourceResponse
	mustRPC(t, DeleteSource, &engine.DeleteSourceRequest{ProjectDir: dir, UserId: userID, SourceId: sourceID}, &resp)
	eff := resp.GetEffects()
	if !contains(eff.GetEvidenceGraphs(), graphID) {
		t.Fatalf("evidence_graphs = %v, want %s", eff.GetEvidenceGraphs(), graphID)
	}
	if !readHas(eff, "evidence_graphs", sourceID) {
		t.Fatalf("reads = %v, want evidence_graphs for %s", eff.GetReads(), sourceID)
	}
	if !contains(eff.GetLists(), "counts") {
		t.Fatalf("lists = %v, want counts", eff.GetLists())
	}
	if !contains(eff.GetLists(), "source_type_usage") {
		t.Fatalf("lists = %v, want source_type_usage", eff.GetLists())
	}
	if got := deletedIDs(eff, "source"); len(got) != 1 || got[0] != sourceID {
		t.Fatalf("deleted source = %v, want [%s]", got, sourceID)
	}
	if !readHas(eff, "source_holdings", sourceID) {
		t.Fatalf("reads = %v, want source_holdings for %s", eff.GetReads(), sourceID)
	}
}

// TestListSourcesByIDs: source_ids narrows the list to those Sources, with the
// same fields the whole list carries; an unknown id adds no row; none lists all.
func TestListSourcesByIDs(t *testing.T) {
	f := sourceWithPNG(t)
	var all engine.ListSourcesResponse
	mustRPC(t, ListSources, &engine.ListSourcesRequest{ProjectDir: f.dir}, &all)
	if len(all.GetSources()) != 1 {
		t.Fatalf("sources %+v", all.GetSources())
	}
	var one engine.ListSourcesResponse
	mustRPC(t, ListSources, &engine.ListSourcesRequest{
		ProjectDir: f.dir,
		SourceIds:  []string{f.sourceID, "01a2036e-5f77-776e-b05e-000000000009"},
	}, &one)
	if len(one.GetSources()) != 1 || one.GetSources()[0].GetId() != f.sourceID || !one.GetSources()[0].GetHasArtifact() {
		t.Fatalf("by ids %+v", one.GetSources())
	}
	var none engine.ListSourcesResponse
	mustRPC(t, ListSources, &engine.ListSourcesRequest{
		ProjectDir: f.dir, SourceIds: []string{"01a2036e-5f77-776e-b05e-000000000009"},
	}, &none)
	if len(none.GetSources()) != 0 {
		t.Fatalf("unknown id %+v", none.GetSources())
	}
}

// TestCreatesAndDeletesReportTheirRows: a created or copied Source reports its
// source_holdings read, and a deleted Artifact or note names its id, so the app
// patches its caches from the reply with no client mutation.
func TestCreatesAndDeletesReportTheirRows(t *testing.T) {
	f := sourceWithPNG(t)
	t.Run("CreateSource", func(t *testing.T) {
		var created engine.CreateSourceResponse
		typeID := seededTypeID(t, f.dir, "birth_certificate")
		mustRPC(t, CreateSource, &engine.CreateSourceRequest{
			ProjectDir: f.dir, UserId: f.userID, SourceTypeId: typeID, Title: "Deed",
		}, &created)
		if !readHas(created.GetEffects(), "source_holdings", created.GetSource().GetId()) {
			t.Fatalf("reads = %v, want source_holdings for %s", created.GetEffects().GetReads(), created.GetSource().GetId())
		}
	})
	t.Run("CopySource", func(t *testing.T) {
		var copied engine.CopySourceResponse
		mustRPC(t, CopySource, &engine.CopySourceRequest{
			ProjectDir: f.dir, UserId: f.userID, SourceId: f.sourceID, Title: "Copy of Scan",
			SourceTypeId: seededTypeID(t, f.dir, "birth_certificate"),
		}, &copied)
		if !readHas(copied.GetEffects(), "source_holdings", copied.GetSource().GetId()) {
			t.Fatalf("reads = %v, want source_holdings for %s", copied.GetEffects().GetReads(), copied.GetSource().GetId())
		}
	})
	t.Run("DeleteSourceNote", func(t *testing.T) {
		var added engine.AddSourceNoteResponse
		mustRPC(t, AddSourceNote, &engine.AddSourceNoteRequest{
			ProjectDir: f.dir, UserId: f.userID, SourceId: f.sourceID, Body: "seen",
		}, &added)
		var deleted engine.DeleteSourceNoteResponse
		mustRPC(t, DeleteSourceNote, &engine.DeleteSourceNoteRequest{
			ProjectDir: f.dir, UserId: f.userID, NoteId: added.GetNote().GetId(),
		}, &deleted)
		if got := deletedIDs(deleted.GetEffects(), "source_note"); len(got) != 1 || got[0] != added.GetNote().GetId() {
			t.Fatalf("deleted source_note = %v, want [%s]", got, added.GetNote().GetId())
		}
	})
	t.Run("DeleteArtifact", func(t *testing.T) {
		var deleted engine.DeleteArtifactResponse
		mustRPC(t, DeleteArtifact, &engine.DeleteArtifactRequest{
			ProjectDir: f.dir, UserId: f.userID, ArtifactId: f.artifactID,
		}, &deleted)
		if got := deletedIDs(deleted.GetEffects(), "artifact"); len(got) != 1 || got[0] != f.artifactID {
			t.Fatalf("deleted artifact = %v, want [%s]", got, f.artifactID)
		}
		if !readHas(deleted.GetEffects(), "source_holdings", f.sourceID) {
			t.Fatalf("reads = %v, want source_holdings for %s", deleted.GetEffects().GetReads(), f.sourceID)
		}
	})
}
