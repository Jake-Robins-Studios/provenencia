package handlers

import (
	"bytes"
	"errors"
	"slices"
	"testing"

	"github.com/Jake-Robins-Studios/provenencia/api/proto/engine"
	"github.com/Jake-Robins-Studios/provenencia/core/database/evidencegraphs"
	"github.com/Jake-Robins-Studios/provenencia/core/depictionvalue/depictionvaluetest"
	"google.golang.org/protobuf/proto"
)

// graphFixture is citationFixture plus a second Artifact on the same Source, a
// Citation on the first Artifact with one Observation on the place Subject, and
// the Source's Default graph.
type graphFixture struct {
	dir, userID, typeID    string
	sourceID, page1, page2 string
	subjectID              string
	defaultGraphID         string
	citationID             string // the Citation on page1
}

func newGraphFixture(t *testing.T) graphFixture {
	t.Helper()
	dir, userID, sourceID, page1, subjectID, toponymID := citationFixture(t)
	f := graphFixture{dir: dir, userID: userID, sourceID: sourceID, page1: page1, subjectID: subjectID}
	f.page2 = f.createArtifact(t, sourceID, "Page 2", nil)
	var cit engine.CreateCitationWithObservationsResponse
	mustRPC(t, CreateCitationWithObservations, &engine.CreateCitationWithObservationsRequest{
		ProjectDir: dir, UserId: userID, ArtifactId: page1, GraphId: graphLinking(t, dir, page1), LocatorJson: depictionvaluetest.Locator,
		Observations: []*engine.ObservationDraft{{SubjectId: subjectID, PropertyId: toponymID, ValueText: "Boston"}},
	}, &cit)
	f.citationID = cit.GetCitation().GetId()
	graphs := f.graphsOf(t, sourceID)
	if len(graphs) != 1 {
		t.Fatalf("graphs %+v", graphs)
	}
	f.defaultGraphID = graphs[0].GetId()
	var types engine.ListSourceTypesResponse
	mustRPC(t, ListSourceTypes, &engine.ListSourceTypesRequest{ProjectDir: dir}, &types)
	f.typeID = types.Types[0].GetId()
	f.clearBoardSuggestions(t)
	return f
}

// clearBoardSuggestions detaches every field the Source's seeded type
// suggests, so the boards these tests read start with no suggested rows. The
// product seed suggests copy and item fields; the tests here are about the
// rows they add themselves.
func (f graphFixture) clearBoardSuggestions(t *testing.T) {
	t.Helper()
	var ws engine.GetSourceWorkspaceResponse
	mustRPC(t, GetSourceWorkspace, &engine.GetSourceWorkspaceRequest{ProjectDir: f.dir, SourceId: f.sourceID}, &ws)
	typeID := ws.GetSource().GetSourceTypeId()
	for _, s := range listSuggestions(t, f.dir, typeID) {
		mustRPC(t, RemoveTypeField, &engine.RemoveTypeFieldRequest{
			ProjectDir: f.dir, TypeId: typeID, FieldId: s.GetField().GetId(),
		}, &engine.RemoveTypeFieldResponse{})
	}
}

// createArtifact sends links as given: nil is absent, the default (every graph).
func (f graphFixture) createArtifact(t *testing.T, sourceID, label string, links *engine.GraphLinks) string {
	t.Helper()
	return f.createArtifactResp(t, sourceID, label, links).GetArtifact().GetId()
}

func (f graphFixture) createArtifactResp(t *testing.T, sourceID, label string, links *engine.GraphLinks) *engine.CreateArtifactResponse {
	t.Helper()
	var art engine.CreateArtifactResponse
	mustRPC(t, CreateArtifact, &engine.CreateArtifactRequest{
		ProjectDir: f.dir, UserId: f.userID, SourceId: sourceID, Label: label, GraphLinks: links,
	}, &art)
	return &art
}

// otherSource makes a second Source with one Artifact and returns both ids.
func (f graphFixture) otherSource(t *testing.T) (sourceID, artifactID string) {
	t.Helper()
	var created engine.CreateSourceResponse
	mustRPC(t, CreateSource, &engine.CreateSourceRequest{
		ProjectDir: f.dir, UserId: f.userID, SourceTypeId: f.typeID, Title: "Parish register",
	}, &created)
	sourceID = created.GetSource().GetId()
	return sourceID, f.createArtifact(t, sourceID, "Page 9", nil)
}

func (f graphFixture) list(t *testing.T) []*engine.EvidenceGraph {
	t.Helper()
	var resp engine.ListEvidenceGraphsResponse
	mustRPC(t, ListEvidenceGraphs, &engine.ListEvidenceGraphsRequest{ProjectDir: f.dir}, &resp)
	return resp.GetGraphs()
}

func (f graphFixture) graphsOf(t *testing.T, sourceID string) []*engine.EvidenceGraph {
	t.Helper()
	var resp engine.ListEvidenceGraphsResponse
	mustRPC(t, ListEvidenceGraphs, &engine.ListEvidenceGraphsRequest{ProjectDir: f.dir, SourceId: sourceID}, &resp)
	return resp.GetGraphs()
}

func (f graphFixture) graph(t *testing.T, id string) *engine.EvidenceGraph {
	t.Helper()
	for _, g := range f.list(t) {
		if g.GetId() == id {
			return g
		}
	}
	return nil
}

func (f graphFixture) createGraph(t *testing.T, name string, artifactIDs ...string) *engine.CreateEvidenceGraphResponse {
	t.Helper()
	var resp engine.CreateEvidenceGraphResponse
	mustRPC(t, CreateEvidenceGraph, &engine.CreateEvidenceGraphRequest{
		ProjectDir: f.dir, UserId: f.userID, SourceId: f.sourceID, Name: name, ArtifactIds: artifactIDs,
	}, &resp)
	return &resp
}

// assertGraphEffects checks a graph, link or Artifact write reported the
// graph list read for sourceID and no catalog-wide list.
func assertGraphEffects(t *testing.T, effects *engine.WriteEffects, sourceID string) {
	t.Helper()
	var read *engine.WriteEffectsRead
	for _, r := range effects.GetReads() {
		if r.GetRead() == "evidence_graphs" {
			read = r
		}
	}
	if read == nil || !slices.Equal(read.GetIds(), []string{sourceID}) ||
		slices.Contains(effects.GetLists(), "evidence_graphs") || effects.GetRevision() <= 0 {
		t.Fatalf("effects %+v, want evidence_graphs read for %s", effects, sourceID)
	}
}

func mustParseID(t *testing.T, s string) []byte {
	t.Helper()
	id, err := parseID(s)
	if err != nil {
		t.Fatal(err)
	}
	return id
}

func TestListEvidenceGraphs(t *testing.T) {
	t.Run("bad proto", func(t *testing.T) {
		if _, err := ListEvidenceGraphs([]byte{0xff}); err == nil {
			t.Fatal("expected error")
		}
	})
	f := newGraphFixture(t)
	f.createGraph(t, "Smith", f.page1)
	otherID, _ := f.otherSource(t)

	graphs := f.list(t)
	var names []string
	for _, g := range graphs {
		names = append(names, g.GetName())
		if g.GetRef() == "" || g.GetSourceId() == "" || len(g.GetArtifactIds()) == 0 {
			t.Fatalf("graph %+v", g)
		}
	}
	// The project is listed Sources by id, each in list order (D-4).
	want := []string{"Default", "Smith", "Default"}
	a, b := mustParseID(t, f.sourceID), mustParseID(t, otherID)
	if bytes.Compare(b, a) < 0 {
		want = []string{"Default", "Default", "Smith"}
	}
	if !slices.Equal(names, want) {
		t.Fatalf("names %v, want %v", names, want)
	}
	ga := f.graphsOf(t, f.sourceID)
	if len(ga) != 2 || ga[0].GetName() != "Default" || ga[1].GetName() != "Smith" ||
		!slices.Equal(ga[1].GetArtifactIds(), []string{f.page1}) || len(ga[0].GetArtifactIds()) != 2 {
		t.Fatalf("source A graphs %+v", ga)
	}
}

func TestListEvidenceGraphsSourceID(t *testing.T) {
	f := newGraphFixture(t)
	srcB, pageB := f.otherSource(t)
	t.Run("one Source", func(t *testing.T) {
		got := f.graphsOf(t, srcB)
		if len(got) != 1 || !slices.Equal(got[0].GetArtifactIds(), []string{pageB}) {
			t.Fatalf("graphs %+v", got)
		}
	})
	t.Run("every Source", func(t *testing.T) {
		if got := f.list(t); len(got) != 2 {
			t.Fatalf("graphs %+v", got)
		}
	})
	t.Run("bad source id", func(t *testing.T) {
		err := rpc(t, ListEvidenceGraphs, &engine.ListEvidenceGraphsRequest{ProjectDir: f.dir, SourceId: "x"},
			&engine.ListEvidenceGraphsResponse{})
		if !errors.Is(err, errInvalidID) {
			t.Fatalf("err %v, want errInvalidID", err)
		}
	})
}

func TestCreateEvidenceGraph(t *testing.T) {
	f := newGraphFixture(t)
	t.Run("creates and lists a graph", func(t *testing.T) {
		var resp engine.CreateEvidenceGraphResponse
		mustRPC(t, CreateEvidenceGraph, &engine.CreateEvidenceGraphRequest{
			ProjectDir: f.dir, UserId: f.userID, SourceId: f.sourceID,
			Name: " Jones ", Description: "Household 12", ArtifactIds: []string{f.page1},
		}, &resp)
		g := resp.GetGraph()
		if len(g.GetRef()) < 4 || g.GetRef()[:4] != "GPH-" || g.GetName() != "Jones" ||
			g.GetDescription() != "Household 12" || !slices.Equal(g.GetArtifactIds(), []string{f.page1}) {
			t.Fatalf("graph %+v", g)
		}
		assertGraphEffects(t, resp.GetEffects(), f.sourceID)
		if listed := f.graph(t, g.GetId()); listed == nil || listed.GetName() != "Jones" {
			t.Fatalf("listed %+v", listed)
		}
	})
	t.Run("saves a metadata draft with the graph", func(t *testing.T) {
		line := newUserField(t, f.dir, f.userID, "Line")
		var resp engine.CreateEvidenceGraphResponse
		mustRPC(t, CreateEvidenceGraph, &engine.CreateEvidenceGraphRequest{
			ProjectDir: f.dir, UserId: f.userID, SourceId: f.sourceID, Name: "Smith", ArtifactIds: []string{f.page1},
			Metadata: draftOf(line, "14"),
		}, &resp)
		types := latestRevisionTypes(t, f.dir)
		if n := len(types); n < 3 || types[n-2] != "evidence_graph_metadata create" || types[n-1] != "evidence_graph_metadata_layout create" {
			t.Fatalf("changes %v, want the graph's, then its value and layout creates", types)
		}
		board := boardEntries(t, f.dir, &engine.MetadataOwner{Level: "graph", Id: resp.GetGraph().GetId()})
		if board = withoutFormatRows(board); len(board) != 1 || board[0].GetValueText() != "14" {
			t.Fatalf("board %+v", board)
		}
	})
	t.Run("answers its board", func(t *testing.T) {
		line := newUserField(t, f.dir, f.userID, "Dwelling")
		var resp engine.CreateEvidenceGraphResponse
		mustRPC(t, CreateEvidenceGraph, &engine.CreateEvidenceGraphRequest{
			ProjectDir: f.dir, UserId: f.userID, SourceId: f.sourceID, Name: "Brown", ArtifactIds: []string{f.page1},
			Metadata: draftOf(line, "112"),
		}, &resp)
		if got := metadataByField(resp.GetMetadata(), line); got == nil || got.GetValueText() != "112" {
			t.Fatalf("reply metadata %+v", resp.GetMetadata())
		}
	})
	_, foreign := f.otherSource(t)
	before := len(f.list(t))
	for name, ids := range map[string][]string{"no artifacts": nil, "another source's artifact": {foreign}} {
		t.Run(name, func(t *testing.T) {
			err := rpc(t, CreateEvidenceGraph, &engine.CreateEvidenceGraphRequest{
				ProjectDir: f.dir, UserId: f.userID, SourceId: f.sourceID, Name: "Bad", ArtifactIds: ids,
			}, &engine.CreateEvidenceGraphResponse{})
			if !errors.Is(err, evidencegraphs.ErrInvalid) {
				t.Fatalf("got %v", err)
			}
			if len(f.list(t)) != before {
				t.Fatal("a graph was added")
			}
		})
	}
	t.Run("bad user id", func(t *testing.T) {
		err := rpc(t, CreateEvidenceGraph, &engine.CreateEvidenceGraphRequest{
			ProjectDir: f.dir, UserId: "nope", SourceId: f.sourceID, Name: "X", ArtifactIds: []string{f.page1},
		}, &engine.CreateEvidenceGraphResponse{})
		if err == nil {
			t.Fatal("expected error")
		}
	})
}

func TestUpdateEvidenceGraph(t *testing.T) {
	f := newGraphFixture(t)
	created := f.createGraph(t, "Jones", f.page1)
	id := created.GetGraph().GetId()

	t.Run("renames and relinks", func(t *testing.T) {
		var resp engine.UpdateEvidenceGraphResponse
		mustRPC(t, UpdateEvidenceGraph, &engine.UpdateEvidenceGraphRequest{
			ProjectDir: f.dir, UserId: f.userID, GraphId: id, Name: "Jones family", ArtifactIds: []string{f.page2},
		}, &resp)
		assertGraphEffects(t, resp.GetEffects(), f.sourceID)
		if resp.GetEffects().GetRevision() != created.GetEffects().GetRevision()+1 {
			t.Fatalf("revision %d after %d", resp.GetEffects().GetRevision(), created.GetEffects().GetRevision())
		}
		g := f.graph(t, id)
		if g.GetName() != "Jones family" || !slices.Equal(g.GetArtifactIds(), []string{f.page2}) {
			t.Fatalf("graph %+v", g)
		}
	})
	t.Run("metadata: absent changes nothing, present replaces", func(t *testing.T) {
		line := newUserField(t, f.dir, f.userID, "Line")
		owner := &engine.MetadataOwner{Level: "graph", Id: id}
		mustRPC(t, SetMetadata, &engine.SetMetadataRequest{
			ProjectDir: f.dir, UserId: f.userID, Owner: owner, FieldId: line, ValueText: "14",
		}, &engine.SetMetadataResponse{})
		held := func() int {
			n := 0
			for _, e := range boardEntries(t, f.dir, owner) {
				if e.GetHasValue() {
					n++
				}
			}
			return n
		}
		mustRPC(t, UpdateEvidenceGraph, &engine.UpdateEvidenceGraphRequest{
			ProjectDir: f.dir, UserId: f.userID, GraphId: id, Name: "Jones family",
		}, &engine.UpdateEvidenceGraphResponse{})
		if held() != 1 {
			t.Fatalf("an update without metadata changed the values: %d held", held())
		}
		mustRPC(t, UpdateEvidenceGraph, &engine.UpdateEvidenceGraphRequest{
			ProjectDir: f.dir, UserId: f.userID, GraphId: id, Name: "Jones family",
			Metadata: &engine.MetadataDraft{},
		}, &engine.UpdateEvidenceGraphResponse{})
		if held() != 0 {
			t.Fatalf("an empty draft left %d values", held())
		}
	})
	t.Run("answers its board", func(t *testing.T) {
		field := newUserField(t, f.dir, f.userID, "Family")
		var resp engine.UpdateEvidenceGraphResponse
		mustRPC(t, UpdateEvidenceGraph, &engine.UpdateEvidenceGraphRequest{
			ProjectDir: f.dir, UserId: f.userID, GraphId: id, Name: "Jones family",
			Metadata: draftOf(field, "7"),
		}, &resp)
		if got := metadataByField(resp.GetMetadata(), field); got == nil || got.GetValueText() != "7" {
			t.Fatalf("reply metadata %+v", resp.GetMetadata())
		}
	})
	t.Run("no draft answers the stored board", func(t *testing.T) {
		var resp engine.UpdateEvidenceGraphResponse
		mustRPC(t, UpdateEvidenceGraph, &engine.UpdateEvidenceGraphRequest{
			ProjectDir: f.dir, UserId: f.userID, GraphId: id, Name: "Jones family",
		}, &resp)
		stored := boardEntries(t, f.dir, &engine.MetadataOwner{Level: "graph", Id: id})
		if len(stored) == 0 || !proto.Equal(&engine.MetadataBoard{Entries: stored}, &engine.MetadataBoard{Entries: resp.GetMetadata()}) {
			t.Fatalf("reply %+v, stored %+v", resp.GetMetadata(), stored)
		}
	})
	t.Run("a graph's Citations keep their Artifact linked", func(t *testing.T) {
		err := rpc(t, UpdateEvidenceGraph, &engine.UpdateEvidenceGraphRequest{
			ProjectDir: f.dir, UserId: f.userID, GraphId: f.defaultGraphID, Name: "Household", ArtifactIds: []string{f.page2},
		}, &engine.UpdateEvidenceGraphResponse{})
		if !errors.Is(err, evidencegraphs.ErrArtifactInUse) {
			t.Fatalf("got %v", err)
		}
		g := f.graph(t, f.defaultGraphID)
		if g.GetName() != "Default" || len(g.GetArtifactIds()) != 2 {
			t.Fatalf("graph changed: %+v", g)
		}
	})
}

func TestDeleteEvidenceGraph(t *testing.T) {
	del := func(f graphFixture, id string) (*engine.DeleteEvidenceGraphResponse, error) {
		var resp engine.DeleteEvidenceGraphResponse
		err := rpc(t, DeleteEvidenceGraph, &engine.DeleteEvidenceGraphRequest{ProjectDir: f.dir, UserId: f.userID, GraphId: id}, &resp)
		return &resp, err
	}
	t.Run("a Source's only graph stays", func(t *testing.T) {
		f := newGraphFixture(t)
		if _, err := del(f, f.defaultGraphID); !errors.Is(err, evidencegraphs.ErrLastGraph) {
			t.Fatalf("got %v", err)
		}
	})
	t.Run("a graph with Subjects stays", func(t *testing.T) {
		f := newGraphFixture(t)
		f.createGraph(t, "Jones", f.page1)
		if _, err := del(f, f.defaultGraphID); !errors.Is(err, evidencegraphs.ErrInUse) {
			t.Fatalf("got %v", err)
		}
	})
	t.Run("an empty graph is deleted", func(t *testing.T) {
		f := newGraphFixture(t)
		id := f.createGraph(t, "Jones", f.page1).GetGraph().GetId()
		resp, err := del(f, id)
		if err != nil {
			t.Fatal(err)
		}
		assertGraphEffects(t, resp.GetEffects(), f.sourceID)
		if got := deletedIDs(resp.GetEffects(), "evidence_graph"); len(got) != 1 || got[0] != id {
			t.Fatalf("deleted evidence_graph = %v, want [%s]", got, id)
		}
		if f.graph(t, id) != nil {
			t.Fatal("graph still listed")
		}
	})
}

// TestDeleteSourceReportsItsGraphs is AC-2.2: a Source delete names each of its
// Evidence graphs beside the Source.
func TestDeleteSourceReportsItsGraphs(t *testing.T) {
	f := newGraphFixture(t)
	var created engine.CreateSourceResponse
	mustRPC(t, CreateSource, &engine.CreateSourceRequest{
		ProjectDir: f.dir, UserId: f.userID, SourceTypeId: f.typeID, Title: "Parish register",
	}, &created)
	sourceID := created.GetSource().GetId()
	f.sourceID = sourceID
	artifactID := f.createArtifact(t, sourceID, "Page 9", nil)
	second := f.createGraph(t, "Jones", artifactID).GetGraph().GetId()
	mustRPC(t, DeleteArtifact, &engine.DeleteArtifactRequest{
		ProjectDir: f.dir, UserId: f.userID, ArtifactId: artifactID,
	}, &engine.DeleteArtifactResponse{})
	want := []string{second}
	for _, g := range f.graphsOf(t, sourceID) {
		if g.GetId() != second {
			want = append(want, g.GetId())
		}
	}
	if len(want) != 2 {
		t.Fatalf("graphs of the Source = %v, want its default graph and one more", want)
	}
	var resp engine.DeleteSourceResponse
	mustRPC(t, DeleteSource, &engine.DeleteSourceRequest{ProjectDir: f.dir, UserId: f.userID, SourceId: sourceID}, &resp)
	got := deletedIDs(resp.GetEffects(), "evidence_graph")
	slices.Sort(got)
	slices.Sort(want)
	if !slices.Equal(got, want) {
		t.Fatalf("deleted evidence_graph = %v, want %v", got, want)
	}
	if src := deletedIDs(resp.GetEffects(), "source"); len(src) != 1 || src[0] != sourceID {
		t.Fatalf("deleted source = %v, want [%s]", src, sourceID)
	}
}

// TestDeleteEvidenceGraphReleasesCitationMetadata is AC-4.2: deleting a graph
// releases the values of the Citations made in it.
func TestDeleteEvidenceGraphReleasesCitationMetadata(t *testing.T) {
	m := newMetadataOwners(t)
	empty := m.createGraph(t, "Empty", m.page2).GetGraph().GetId()
	var cit engine.CreateCitationWithObservationsResponse
	mustRPC(t, CreateCitationWithObservations, &engine.CreateCitationWithObservationsRequest{
		ProjectDir: m.dir, UserId: m.userID, ArtifactId: m.page2, GraphId: empty, LocatorJson: depictionvaluetest.Locator,
		Metadata: draftOf(m.suggested, "FamilySearch"),
	}, &cit)
	if countCatalogRows(t, m.dir, "citation_metadata") != 1 {
		t.Fatal("the Citation's value was not saved")
	}
	var resp engine.DeleteEvidenceGraphResponse
	mustRPC(t, DeleteEvidenceGraph, &engine.DeleteEvidenceGraphRequest{ProjectDir: m.dir, UserId: m.userID, GraphId: empty}, &resp)
	if !slices.Contains(latestRevisionTypes(t, m.dir), "citation_metadata delete") {
		t.Fatalf("changes %v, want a citation_metadata delete", latestRevisionTypes(t, m.dir))
	}
	if !slices.Contains(resp.GetEffects().GetSourceScopes(), m.sourceID) {
		t.Fatalf("source_scopes %v, want %s", resp.GetEffects().GetSourceScopes(), m.sourceID)
	}
	if countCatalogRows(t, m.dir, "citation_metadata") != 0 {
		t.Fatal("citation_metadata rows remain")
	}
}

func TestGetEvidenceGraphUnlinkImpact(t *testing.T) {
	f := newGraphFixture(t)
	// page1 has a Citation with an Observation in Default (artifact_in_use).
	// solo's only Artifact is lone (last_artifact). needy has a Citation with no
	// Observation, made in Default (artifact_in_use).
	needy := f.createArtifact(t, f.sourceID, "Needy", &engine.GraphLinks{GraphIds: []string{f.defaultGraphID}})
	var needyCit engine.CreateCitationWithObservationsResponse
	mustRPC(t, CreateCitationWithObservations, &engine.CreateCitationWithObservationsRequest{
		ProjectDir: f.dir, UserId: f.userID, ArtifactId: needy, GraphId: graphLinking(t, f.dir, needy), LocatorJson: depictionvaluetest.Locator,
	}, &needyCit)
	lone := f.createArtifact(t, f.sourceID, "Lone", &engine.GraphLinks{GraphIds: []string{f.defaultGraphID}})
	solo := f.createGraph(t, "Solo", lone).GetGraph().GetId()
	pair := func(graph, artifact string) *engine.EvidenceGraphArtifactPair {
		return &engine.EvidenceGraphArtifactPair{GraphId: graph, ArtifactId: artifact}
	}

	var resp engine.GetEvidenceGraphUnlinkImpactResponse
	mustRPC(t, GetEvidenceGraphUnlinkImpact, &engine.GetEvidenceGraphUnlinkImpactRequest{
		ProjectDir: f.dir,
		Pairs: []*engine.EvidenceGraphArtifactPair{
			pair(f.defaultGraphID, f.page2), // allowed
			pair(f.defaultGraphID, f.page1),
			pair(solo, lone),
			pair(f.defaultGraphID, needy),
			pair(solo, f.page2), // not linked
		},
	}, &resp)
	if len(resp.GetBlocked()) != 3 {
		t.Fatalf("blocked %+v", resp.GetBlocked())
	}
	inUse, last, need := resp.GetBlocked()[0], resp.GetBlocked()[1], resp.GetBlocked()[2]

	if inUse.GetGraphId() != f.defaultGraphID || inUse.GetArtifactId() != f.page1 || inUse.GetReasonCode() != "evidencegraphs.artifact_in_use" ||
		inUse.GetCitationCount() != 1 {
		t.Fatalf("in use %+v", inUse)
	}
	if last.GetGraphId() != solo || last.GetArtifactId() != lone || last.GetReasonCode() != "evidencegraphs.last_artifact" || last.GetCitationCount() != 0 {
		t.Fatalf("last artifact %+v", last)
	}
	if need.GetGraphId() != f.defaultGraphID || need.GetArtifactId() != needy || need.GetReasonCode() != "evidencegraphs.artifact_in_use" ||
		need.GetCitationCount() != 1 {
		t.Fatalf("empty Citation in use %+v", need)
	}

	t.Run("bad proto", func(t *testing.T) {
		if _, err := GetEvidenceGraphUnlinkImpact([]byte{0xff}); err == nil {
			t.Fatal("expected error")
		}
	})
	t.Run("malformed id", func(t *testing.T) {
		for name, p := range map[string]*engine.EvidenceGraphArtifactPair{
			"graph":    pair("nope", f.page1),
			"artifact": pair(f.defaultGraphID, "nope"),
		} {
			err := rpc(t, GetEvidenceGraphUnlinkImpact, &engine.GetEvidenceGraphUnlinkImpactRequest{
				ProjectDir: f.dir, Pairs: []*engine.EvidenceGraphArtifactPair{p},
			}, &engine.GetEvidenceGraphUnlinkImpactResponse{})
			if !errors.Is(err, errInvalidID) {
				t.Fatalf("%s: got %v", name, err)
			}
		}
	})
	t.Run("unknown graph", func(t *testing.T) {
		err := rpc(t, GetEvidenceGraphUnlinkImpact, &engine.GetEvidenceGraphUnlinkImpactRequest{
			ProjectDir: f.dir, Pairs: []*engine.EvidenceGraphArtifactPair{pair(f.page1, f.page1)},
		}, &engine.GetEvidenceGraphUnlinkImpactResponse{})
		if !errors.Is(err, evidencegraphs.ErrInvalid) {
			t.Fatalf("got %v", err)
		}
	})
}

// soleGraphID is the id of a Source's one Evidence graph, read through the
// engine as the app does; the test fails if it has none or several.
func soleGraphID(t *testing.T, dir, sourceID string) string {
	t.Helper()
	var resp engine.ListEvidenceGraphsResponse
	mustRPC(t, ListEvidenceGraphs, &engine.ListEvidenceGraphsRequest{ProjectDir: dir}, &resp)
	var ids []string
	for _, g := range resp.GetGraphs() {
		if g.GetSourceId() == sourceID {
			ids = append(ids, g.GetId())
		}
	}
	if len(ids) != 1 {
		t.Fatalf("Source %s has %d graphs, want 1", sourceID, len(ids))
	}
	return ids[0]
}

// graphLinking is the id of the Evidence graph an Artifact is linked to; the
// test fails unless exactly one graph links it.
func graphLinking(t *testing.T, dir, artifactID string) string {
	t.Helper()
	var resp engine.ListEvidenceGraphsResponse
	mustRPC(t, ListEvidenceGraphs, &engine.ListEvidenceGraphsRequest{ProjectDir: dir}, &resp)
	var ids []string
	for _, g := range resp.GetGraphs() {
		if slices.Contains(g.GetArtifactIds(), artifactID) {
			ids = append(ids, g.GetId())
		}
	}
	if len(ids) != 1 {
		t.Fatalf("Artifact %s is on %d graphs, want 1", artifactID, len(ids))
	}
	return ids[0]
}
